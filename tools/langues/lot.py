#!/usr/bin/env python3
# Traduire par lots.
#
#	python3 tools/langues/lot.py voir DEBUT FIN            montre les phrases d'un lot (un repère toutes les dix)
#	python3 tools/langues/lot.py ranger en,es FICHIER      range un lot traduit : une ligne par phrase, « anglais||espagnol », mêmes repères
#	python3 tools/langues/lot.py manque en 40              ce qui n'est pas encore traduit
#	python3 tools/langues/lot.py verifier en               tous les trous de chaque phrase se retrouvent dans sa traduction
import json, os, re, sys, collections

R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
D = R + "/data/langues/"
TROU = re.compile(r"%[-+0-9.]*[sdfx]|\{[A-Za-z_]+\}")
LIBRE = re.compile(r"\{(\d)(~?)(?:\?[^}]*)?\}")
ACCORD = re.compile(r"\{(\d)~?\?")                       # « {1?|s} » : un mot qui s'accorde avec le nombre du trou 1


def lire(c):
    p = D + c + ".json"
    return json.load(open(p, encoding="utf-8")) if os.path.exists(p) else []


def ecrire(c, l):
    json.dump(l, open(D + c + ".json", "w", encoding="utf-8"), ensure_ascii=False, indent=0)


def plat(s):
    return s.replace("\\", "\\\\").replace("\n", "\\n").replace("\t", "\\t")


def relief(s):
    return re.sub(r"\\(.)", lambda m: {"n": "\n", "t": "\t"}.get(m[1], m[1]), s)


def faute(src, dst):
    """Ce qui ne va pas dans une traduction, ou rien."""
    a = [re.sub(r"[-+0-9.]", "", h) if h[0] == "%" else h for h in TROU.findall(src.replace("%%", ""))]
    b = [re.sub(r"[-+0-9.]", "", h) if h[0] == "%" else h for h in TROU.findall(dst.replace("%%", ""))]
    libres = [int(m[1]) for m in LIBRE.finditer(dst)]
    if libres:
        if any(int(m[1]) < len(a) and a[int(m[1])] not in ("%d", "%f") and a[int(m[1])][0] == "%" for m in ACCORD.finditer(dst)):
            return "accord avec un trou qui n'est pas un nombre"
        ecrits = {int(m[1]) for m in LIBRE.finditer(dst) if "?" not in m[0]}
        if not [h for h in b if h[0] == "%"] and [k for k, h in enumerate(a) if h == "%d" and k not in ecrits]:
            return "un nombre s'est perdu"
        return "" if max(libres) < len(a) and len([h for h in b if h[0] == "%"]) <= len([h for h in a if h[0] == "%"]) else "trou numéroté"
    if collections.Counter(b) != collections.Counter(a):
        return "trous %s au lieu de %s" % (b, a)
    if [h for h in a if h[0] == "%"] != [h for h in b if h[0] == "%"]:
        return "ordre des trous"
    return ""


def main():
    fr = lire("fr")
    cmd = sys.argv[1]
    if cmd == "voir":
        a, b = int(sys.argv[2]), min(len(fr), int(sys.argv[3]))
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import extraire
        vus = extraire.tout()[1]
        d = ""
        for i in range(a, b):
            if (i - a) % 10 == 0 or vus.get(fr[i], "") != d:
                n = vus.get(fr[i], "")
                print("#%d%s" % (i, " " + n if n != d else ""))
                d = n
            print(plat(fr[i]))
    elif cmd == "ranger":
        codes = sys.argv[2].split(",")
        L = {c: lire(c) for c in codes}
        for c in codes:
            L[c].extend([""] * (len(fr) - len(L[c])))
        i, n, soucis = -1, 0, []
        lignes = open(sys.argv[3], encoding="utf-8").read().split("\n")
        for ligne in lignes:
            if re.match(r"^#\d+", ligne):
                k = int(re.match(r"^#(\d+)", ligne)[1])
                if i >= 0 and i != k:
                    soucis.append("repère #%d atteint à la phrase %d (décalage %+d)" % (k, i, i - k))
                i = k
                continue
            if ligne == "":
                continue
            if i < 0 or i >= len(fr):
                soucis.append("hors du lot : " + ligne[:60])
                continue
            if ligne == "-":      # ne s'affiche jamais : reste sans traduction
                i += 1
                continue
            bouts = ligne.split("||")
            if len(bouts) != len(codes):
                soucis.append("#%d : %d langues au lieu de %d : %s" % (i, len(bouts), len(codes), ligne[:80]))
            else:
                for c, t in zip(codes, bouts):
                    t = relief(t)
                    f = faute(fr[i], t)
                    if f or t.strip() == "":
                        soucis.append("#%d %s : %s | %s -> %s" % (i, c, f or "vide", plat(fr[i])[:70], plat(t)[:70]))
                    if t.strip() != "":
                        L[c][i] = t
                n += 1
            i += 1
        # on ne range rien si un décalage a pu mélanger les phrases
        if any("décalage" in s for s in soucis):
            print("\n".join(soucis[:20]))
            print("RIEN N'EST RANGÉ")
            return
        for c in codes:
            ecrire(c, L[c])
        print(n, "phrases rangées jusqu'à", i, "; soucis :", len(soucis))
        print("\n".join(soucis[:30]))
    elif cmd == "manque":
        l = lire(sys.argv[2])
        l.extend([""] * (len(fr) - len(l)))
        # muets.txt : ce qui ne s'affiche jamais (codes, prénoms proposés, morceaux de phrases)
        muets = {relief(x) for x in open(R + "/tools/langues/muets.txt", encoding="utf-8").read().split("\n")}
        r = [i for i in range(len(fr)) if fr[i] != "" and l[i] == "" and fr[i] not in muets]
        print(len(r), "sur", len(fr))
        for i in r[:int(sys.argv[3]) if len(sys.argv) > 3 else 10]:
            print("#%d %s" % (i, plat(fr[i])))
    elif cmd == "verifier":
        l = lire(sys.argv[2])
        s = [(i, faute(fr[i], l[i])) for i in range(min(len(fr), len(l))) if l[i] != "" and faute(fr[i], l[i])]
        print(len(s), "soucis")
        for i, f in s[:40]:
            print("#%d %s : %s -> %s" % (i, f, plat(fr[i])[:80], plat(l[i])[:80]))


main()
