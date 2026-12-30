#!/usr/bin/env python3
# Rassemble tous les textes du jeu qui peuvent s'afficher : ceux des données et ceux des scripts, avec leurs trous (%s, %d, {nom}…).
# Le jeu reste écrit en français ; à l'écran, Langue retrouve la phrase dans cette liste et montre sa traduction.
#
#	python3 tools/langues/extraire.py            met à jour data/langues/fr.json sans changer l'ordre des phrases déjà connues
#	python3 tools/langues/extraire.py --voir     compte seulement
import json, os, re, sys, glob, collections

R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LETTRE = re.compile(r"[A-Za-zÀ-ÿœŒ]")
JOLI = re.compile(r"[\sÀ-ÿœŒ’'!?…]")

# --- les données ---------------------------------------------------------------------------------------------------------------------
# fichiers qui ne parlent à personne (positions, formes, réglages) ou qui se lisent autrement
SANS = {"avant_toits", "village", "ile", "filtre", "serveur", "betes_points", "motifs"}
# ces champs portent un nom ou un code, pas une phrase
CLES_SANS = {"icone", "modele", "glb", "id", "son", "anim", "geste", "lieu", "chemin", "couleur", "couleurs", "zone", "forme", "type", "tex", "ref"}


def parle(s):
    return bool(LETTRE.search(s)) and (bool(JOLI.search(s)) or s[:1].isupper()) and not s.startswith(("res://", "user://", "http"))


def donnees():
    out = []
    for f in sorted(glob.glob(R + "/data/*.json")):
        nom = os.path.basename(f)[:-5]
        if nom in SANS:
            continue
        def walk(d, cle):
            if isinstance(d, dict):
                for k, v in d.items():
                    walk(v, k)
            elif isinstance(d, list):
                for v in d:
                    walk(v, cle)
            elif isinstance(d, str) and cle not in CLES_SANS:
                d = re.sub(r"(\|[a-z_0-9-]*)+$", "", d)      # « Bonjour !|content|wave » : l'humeur et le geste ne se lisent pas
                if parle(d):
                    out.append((d, nom))
        walk(json.load(open(f, encoding="utf-8")), "")
    return out


# os d'un squelette, morceaux d'un modèle, voies du son : des noms que personne ne lit
OS = re.compile(r"^[A-Z][a-z]+([A-Z][A-Za-z]*)+\d*$")
MUETTES = {"Chest", "Hips", "Head", "Spine", "Neck", "Master", "Racine", "Tete", "Yeux", "Queue1", "Queue2", "Laine", "Android", "Web", "iOS", "Linux", "Windows", "GET", "POST"}


def utile(s):
    return len(s) > 2 and not OS.match(s) and s not in MUETTES and not re.fullmatch(r"[a-z]+ %s", s)


# --- les scripts ---------------------------------------------------------------------------------------------------------------------
JETON = re.compile(r'''
    (?P<com>\#[^\n]*)
  | (?P<s3>[&^r]?"""(?:\\.|[^\\])*?""")
  | (?P<s>[&^r]?"(?:\\.|[^"\\\n])*"|[&^r]?'(?:\\.|[^'\\\n])*')
  | (?P<nl>\n)
  | (?P<nom>[A-Za-z_À-ÿ][A-Za-z_0-9À-ÿ]*)
  | (?P<num>\d[\d_.xXa-fA-FeE]*)
  | (?P<op>\+=|-=|\*\*|:=|==|!=|<=|>=|->|&&|\|\||[-+*/%=<>()\[\]{},.:!&|^~@$;?\\])
  | (?P<esp>[ \t\r]+)
''', re.X)
# ce qui suit ces appels n'est jamais lu par le joueur
MUETS = {"find_child", "get_node", "get_node_or_null", "has_node", "set_meta", "get_meta", "has_meta", "remove_meta", "print", "prints", "printerr", "push_warning",
         "push_error", "assert", "preload", "load", "is_in_group", "add_to_group", "set_shader_parameter", "begins_with", "ends_with", "trim_prefix", "trim_suffix",
         "get_nodes_in_group", "has_method", "has_signal", "play", "exists", "find_children", "is_action_pressed", "get_singleton", "has_singleton", "eval", "split"}


def decode(t):
    if t[:1] in "&^":
        return None
    brut = t[:1] == "r"
    if brut:
        t = t[1:]
    t = t[3:-3] if t.startswith('"""') else t[1:-1]
    if brut:
        return t
    return re.sub(r"\\(u[0-9a-fA-F]{4}|\n|.)", lambda m: {"n": "\n", "t": "\t", '"': '"', "'": "'", "\\": "\\", "\n": ""}.get(m[1], chr(int(m[1][1:], 16)) if m[1][0] == "u" and len(m[1]) == 5 else m[1]), t, flags=re.S)


def jetons(src):
    out, i = [], 0
    while i < len(src):
        m = JETON.match(src, i)
        if not m:
            i += 1
            continue
        k = m.lastgroup
        if k in ("s", "s3"):
            out.append(("S", m[0]))
        elif k == "nom":
            out.append(("N", m[0]))
        elif k == "num":
            out.append(("9", m[0]))
        elif k == "op":
            out.append(("O", m[0]))
        elif k == "nl":
            out.append(("L", "\n"))
        i = m.end()
    # les retours à la ligne ne comptent pas entre parenthèses, ni après un antislash
    net, p = [], 0
    for k, t in out:
        if k == "O" and t in "([{":
            p += 1
        elif k == "O" and t in ")]}":
            p = max(0, p - 1)
        if k == "L" and (p > 0 or (net and net[-1] == ("O", "\\"))):
            if net and net[-1] == ("O", "\\"):
                net.pop()
            continue
        net.append((k, t))
    return net


OUVRE, FERME = {"(": ")", "[": "]", "{": "}"}, {")": "(", "]": "[", "}": "{"}


def fin_bloc(T, i):
    p = 0
    while i < len(T):
        if T[i][0] == "O" and T[i][1] in OUVRE:
            p += 1
        elif T[i][0] == "O" and T[i][1] in FERME:
            p -= 1
            if p == 0:
                return i + 1
        i += 1
    return i


def operande(T, i):
    """L'opérande qui commence en i : (fin, morceau de phrase ou None). « "%d bois" % n » compte pour un seul opérande."""
    if i >= len(T):
        return i, None
    k, t = T[i]
    lit = None
    if k == "O" and t in "-!~":
        return operande(T, i + 1)
    if k == "N" and t in ("await", "not"):
        return operande(T, i + 1)
    if k == "S":
        lit = decode(t)
        i += 1
    elif k in "N9":
        i += 1
    elif k == "O" and t in OUVRE:
        i = fin_bloc(T, i)
    else:
        return i, None
    while i < len(T) and T[i][0] == "O" and T[i][1] in (".", "(", "["):
        if T[i][1] == ".":
            i += 2
            lit = None if not (i - 1 < len(T) and T[i - 1][1] in ("format", "strip_edges")) else lit
        else:
            i = fin_bloc(T, i)
    # produit, reste : on avale
    while i < len(T) and T[i][0] == "O" and T[i][1] in ("%", "*", "/"):
        i, _ = operande(T, i + 1)
    return i, lit


def script(f):
    T = jetons(open(f, encoding="utf-8").read())
    out, pris = [], set()
    # qui appelle ? pour chaque parenthèse ouverte, le nom juste devant
    appels, pile = {}, []
    for i, (k, t) in enumerate(T):
        if k == "O" and t in OUVRE:
            pile.append(T[i - 1][1] if t == "(" and i and T[i - 1][0] == "N" else "")
        elif k == "O" and t in FERME and pile:
            pile.pop()
        appels[i] = pile[-1] if pile else ""
    for i, (k, t) in enumerate(T):
        if k != "S" or i in pris:
            continue
        if appels[i] in MUETS or (i >= 2 and T[i - 1] in (("O", "="), ("O", ":=")) and T[i - 2] == ("N", "name")) or (i and T[i - 1] in (("N", "class_name"), ("N", "extends"))):
            continue
        # début de la chaîne « a + "b" + c » : on remonte tant que le jeton d'avant est un « + »
        debut = i
        while debut >= 2 and T[debut - 1] == ("O", "+"):
            j = debut - 2
            # remonter l'opérande précédent
            while True:
                if T[j][0] == "O" and T[j][1] in FERME:
                    p = 0
                    while j >= 0:
                        if T[j][0] == "O" and T[j][1] in FERME:
                            p += 1
                        elif T[j][0] == "O" and T[j][1] in OUVRE:
                            p -= 1
                            if p == 0:
                                break
                        j -= 1
                    if j >= 1 and T[j][1] in ("(", "[") and (T[j - 1][0] in "NS" or T[j - 1][1] in FERME) and T[j - 1][1] not in ("in", "if", "else", "and", "or", "not", "return"):
                        j -= 1
                        continue
                if j >= 2 and T[j - 1] in (("O", "."), ("O", "%"), ("O", "*"), ("O", "/")):
                    j -= 2
                    continue
                break
            debut = j
        morceaux, j, nus = [], debut, 0
        while True:
            j0 = j
            j, lit = operande(T, j)
            morceaux.append(lit)
            if lit is not None:
                pris.update(x for x in range(j0, j0 + 1))
            if j == j0 or j >= len(T) or T[j] != ("O", "+"):
                break
            j += 1
        if len(morceaux) == 1:
            s = decode(t)
        else:
            s = "".join("%s" if m is None else m for m in morceaux)
        if s and parle(re.sub(r"%[-+0-9.]*[sdfx]", "", s)) and LETTRE.search(re.sub(r"%[-+0-9.]*[sdfx]|\{[^}]*\}", "", s)):
            out.append((s, os.path.basename(f)[:-3]))
    return out


def tout():
    vus, liste = {}, []
    fs = sorted(glob.glob(R + "/scripts/**/*.gd", recursive=True))
    for f in fs:
        if os.path.basename(f) == "langue.gd":
            continue
        for s, d in script(f):
            s = re.sub(r"(\|[a-z_0-9%-]*)+$", "", s)
            if s not in vus and utile(s):
                vus[s] = "s:" + d
                liste.append(s)
    # les petits mots que rien ne distingue d'un code : plus.txt les cite un par un
    for s in open(R + "/tools/langues/plus.txt", encoding="utf-8").read().split("\n"):
        if s and s not in vus:
            vus[s] = "plus"
            liste.append(s)
    for s, d in donnees():
        if s not in vus and utile(s):
            vus[s] = "d:" + d
            liste.append(s)
    # une description faite de deux phrases déjà connues (« … on y reste une heure. Du bois solide… ») se recompose toute seule
    connus = set(liste)
    def double(s):
        return any(s[:m.start()] in connus and s[m.end():] in connus for m in re.finditer(r"(?<=[.!?…]) (?=[A-ZÀ-Ý])", s))
    liste = [s for s in liste if not double(s)]
    return liste, vus


def ecrire(liste):
    """Garde l'ordre des phrases déjà connues : les traductions se suivent par leur rang. Une phrase disparue laisse sa place vide."""
    d = R + "/data/langues/"
    os.makedirs(d, exist_ok=True)
    avant = json.load(open(d + "fr.json", encoding="utf-8")) if os.path.exists(d + "fr.json") else []
    autres = {f: json.load(open(f, encoding="utf-8")) for f in glob.glob(d + "??.json") if not f.endswith("fr.json")}
    garde = set(liste)
    libres = [i for i, s in enumerate(avant) if s not in garde]
    connus = {s: i for i, s in enumerate(avant) if s in garde}
    for s in liste:
        if s in connus:
            continue
        i = libres.pop(0) if libres else len(avant)
        if i == len(avant):
            avant.append(s)
        else:
            avant[i] = s
        connus[s] = i
        for l in autres.values():
            l.extend([""] * (len(avant) - len(l)))
            l[i] = ""
    for i in libres:
        avant[i] = ""
    json.dump(avant, open(d + "fr.json", "w", encoding="utf-8"), ensure_ascii=False, indent=0)
    for f, l in autres.items():
        l.extend([""] * (len(avant) - len(l)))
        json.dump(l, open(f, "w", encoding="utf-8"), ensure_ascii=False, indent=0)
    return avant


if __name__ == "__main__":
    liste, vus = tout()
    if "--voir" in sys.argv:
        n, c = collections.Counter(), collections.Counter()
        for s in liste:
            n[vus[s]] += 1
            c[vus[s]] += len(s)
        for k, v in c.most_common(int(sys.argv[sys.argv.index("--voir") + 1]) if len(sys.argv) > sys.argv.index("--voir") + 1 else 25):
            print("%-28s %5d %7d" % (k, n[k], v))
        print(len(liste), sum(map(len, liste)), "scripts :", sum(v for k, v in c.items() if k[0] == "s"), "données :", sum(v for k, v in c.items() if k[0] == "d"))
    else:
        avant = ecrire(liste)
        print(len(avant), "phrases")
