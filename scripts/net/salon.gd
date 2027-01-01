class_name Salon
extends RefCounted
## Une partie privée : une île à plusieurs, fermée par un code. Elle n'appartient pas à un téléphone. Chacun de ceux qui y jouent
## en garde une copie entière, et le petit serveur aussi : l'un d'eux l'anime pour les autres, et s'il s'en va, un autre prend
## la suite. Personne n'y perd rien.
##
## Dans une partie (voir Jeu.new_state), certaines choses sont à l'île, les autres à chaque joueur : c'est ici que l'on trie.
## La fiche de la partie privée est rangée dans la partie elle-même, sous « salon » :
##   id     numéro de la partie, tiré au hasard, qui ne change jamais
##   code   ce qu'il faut taper pour entrer
##   par    prénom de celui qui l'a créée ; chef : son signe (voir mask)
##   gens   { signe : [prénom, droit, dernière venue] } ; bannis : signes de ceux qui ne peuvent plus entrer
##   rev    dernier enregistrement du serveur que cette copie connaît
##   tour   nombre de fois où l'île a changé d'animateur : en cas de doute, la plus avancée a raison
##   dits   ce que l'on a réussi depuis, et que les autres ne savent pas encore (voir Avancee.accept)
##   ordres ce que l'on a décidé pour l'île pendant qu'on était ailleurs (voir Ordres)

const LETTRES := "BCDFGHJKMNPQRSTVWXZ23456789"      ## ni voyelle, ni signe que l'on confond : un code ne forme jamais de mot
const LONG := 6
const PREFIXE := "_salon_"           ## parties rejointes ; celles que l'on a créées restent « _commune » et « _creatif »
const GARDEES := 12
const TAILLE_MAX := 6_000_000

## ce qui appartient à l'île, en entier
const TOUT := ["world", "reserve", "habitants", "musee", "missions", "objectifs", "quests", "succes", "collection", "seen_items", "outils", "recettes", "styles", "friends", "guide", "visiteurs", "liens", "trophees", "eclats"]
## ce qui, dans le calendrier, regarde toute l'île ; le reste (voyages, épreuves du jour) est à chacun
const DATES := ["artifice", "reussies"]
## ce que l'invité a de plus dans l'île qu'on lui montre, et qui n'en fait pas partie
const EN_PLUS := ["droit", "chez", "reserve", "habitants", "musee", "sol", "fentes", "fete", "saison", "meteo", "date", "etoiles", "marque", "fete_ici"]


# --- la fiche ---------------------------------------------------------------------------------------------------------------------

static func card() -> Dictionary:
	return Jeu.state.get("salon", {})


static func on() -> bool:
	## Vrai dans une partie privée, où que l'on soit (l'île, la grande ville, une île à ressources).
	return Jeu.multi() and not card().is_empty()


static func fresh_code() -> String:
	var b := Crypto.new().generate_random_bytes(LONG * 2)
	var out := ""
	for k in LONG:
		out += LETTRES[(b[k * 2] * 256 + b[k * 2 + 1]) % LETTRES.length()]
	return out


static func tidy_code(t: String) -> String:
	## Ce que le joueur a tapé, remis au propre : majuscules, sans espace ni tiret, et les signes que l'on confond sont remplacés.
	var out := ""
	for c in t.to_upper():
		var x: String = {"O": "Q", "0": "Q", "I": "J", "1": "J", "L": "J"}.get(c, c)
		if LETTRES.contains(x):
			out += x
	return out.left(LONG)


static func show_code(c: String) -> String:
	return c.left(3) + " " + c.substr(3) if c.length() == LONG else c


static func mask(moi: String) -> String:
	## Le signe d'un joueur dans une partie privée : on le reconnaît d'une fois sur l'autre, sans connaître son vrai numéro.
	return ("salon|" + moi).sha256_text().left(16) if moi != "" else ""


static func open_card() -> Dictionary:
	## La fiche de la partie ouverte ; une partie d'avant les codes durables en reçoit une.
	if not Jeu.multi():
		return {}
	if card().is_empty():
		Jeu.state["salon"] = {"id": Crypto.new().generate_random_bytes(8).hex_encode(), "code": fresh_code(), "par": String(Jeu.state.name), "chef": mask(Settings.me()), "gens": {}, "bannis": [], "rev": 0, "tour": 0, "seul": 0, "accueil": int(Settings.get_v("accueil_multi")), "dits": {}, "ordres": []}
	return card()


static func boss(who := "") -> bool:
	## Vrai pour celui qui a créé la partie : lui seul change le code, les droits, et ferme la porte à quelqu'un.
	return String(card().get("chef", "")) == mask(Settings.me() if who == "" else who)


static func public() -> Dictionary:
	## Ce que tous les joueurs de la partie savent d'elle.
	var c := card()
	return {"id": c.id, "code": c.code, "par": c.par, "chef": c.chef, "gens": c.gens, "bannis": c.bannis, "tour": int(c.tour), "rev": int(c.rev), "accueil": int(c.get("accueil", 3))}


static func hear_card(v: Variant) -> void:
	## La fiche, telle que la raconte celui qui anime. Notre journal et nos envies restent à nous.
	var d := clean_card(v)
	if d.is_empty():
		return
	var c: Dictionary = Jeu.state.get_or_add("salon", {"dits": {}, "ordres": []})
	c.merge(d, true)


static func clean_card(v: Variant) -> Dictionary:
	var d := Protocole.dict(v)
	var id := Protocole.text(d.get("id"), 16)
	var code := tidy_code(Protocole.text(d.get("code"), LONG))
	if id.length() != 16 or not id.is_valid_hex_number() or code.length() != LONG:
		return {}
	var out := {"id": id, "code": code, "par": Protocole.text(d.get("par"), Protocole.NOM_MAX), "chef": Protocole.text(d.get("chef"), 16), "gens": {}, "bannis": [], "rev": Protocole.num(d.get("rev"), 0, 1 << 40), "tour": Protocole.num(d.get("tour"), 0, 1 << 30), "accueil": Protocole.num(d.get("accueil"), 1, 3, 3)}
	if Filtre.refuse(out.par) != "":
		out.par = "un ami"
	for k in Protocole.dict(d.get("gens")):
		var g := Protocole.list(d.gens[k], 3)
		if k is String and k.length() == 16 and g.size() == 3 and out.gens.size() < 60:
			var nom := Protocole.text(g[0], Protocole.NOM_MAX)
			out.gens[k] = [nom if Filtre.refuse(nom) == "" else "Quelqu'un", Protocole.num(g[1], 1, 3, 3), Protocole.num(g[2], 0, 1 << 40)]
	for k in Protocole.list(d.get("bannis"), 60):
		if k is String and k.length() == 16:
			out.bannis.append(k)
	return out


static func right_of(moi: String) -> int:
	## Ce que ce joueur peut faire ici : tout, comme en solo, sauf si celui qui a créé la partie en a décidé autrement.
	var g: Array = card().get("gens", {}).get(mask(moi), [])
	return 3 if String(card().get("chef", "")) == mask(moi) else int(g[1]) if g.size() == 3 else int(card().get("accueil", 3))


static func note_guest(moi: String, nom: String, right: int) -> void:
	var g: Dictionary = card().get_or_add("gens", {})
	g[mask(moi)] = [nom, right, int(Time.get_unix_time_from_system())]
	while g.size() > 50:
		var old: String = g.keys()[0]
		for k: String in g:
			if int(g[k][2]) < int(g[old][2]):
				old = k
		g.erase(old)


# --- se trouver ---------------------------------------------------------------------------------------------------------------------

static func sign(id: String, lieu := "") -> String:
	## Ce que l'île annonce sur le Wi-Fi : ceux qui la connaissent déjà la reconnaissent, les autres n'en apprennent rien.
	return ("salon|%s|%s" % [id, lieu]).sha256_text().left(16) if id != "" else ""


static func room(code: String, lieu := "") -> String:
	## La porte de l'île sur le serveur : l'empreinte de son code. Sans le code, on ne sait même pas où frapper.
	return ("ile|%s|%s" % [code, lieu]).sha256_text().left(40)


# --- les parties gardées sur ce téléphone ----------------------------------------------------------------------------------------------

static func slots() -> Array:
	## Les fichiers des parties à plusieurs : les siennes, puis celles que l'on a rejointes.
	var out := []
	for s: String in ["_commune", "_creatif"]:
		if Jeu.slot_exists(s):
			out.append(s)
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("partie" + PREFIXE) and f.ends_with(".json"):
			out.append(f.trim_prefix("partie").trim_suffix(".json"))
	return out


static func slot_of(id: String) -> String:
	## Le fichier où cette partie est rangée ; un nouveau nom si l'on n'y est jamais venu.
	for s: String in slots():
		if Jeu.peek(s).get("salon", {}).get("id", "") == id:
			return s
	return PREFIXE + id.left(8)


static func by_code(code: String) -> String:
	for s: String in slots():
		if Jeu.peek(s).get("salon", {}).get("code", "") == code:
			return s
	return ""


static func mine() -> Array:
	## Ce que montre la liste : [{slot, ile, vue (dernier jour où on l'a ouverte), code, id, chef, par, vu, creatif}], la dernière jouée d'abord.
	var out := []
	for s: String in slots():
		var p := Jeu.peek(s)
		if p.is_empty():
			continue
		var c: Dictionary = p.salon
		out.append({"slot": s, "ile": p.ile, "vue": Clock.day_of(int(p.vu)), "code": String(c.get("code", "")), "id": String(c.get("id", "")), "chef": not s.begins_with(PREFIXE) and (c.is_empty() or c.get("chef", "") == mask(Settings.me())), "par": String(c.get("par", p.name)), "vu": int(p.vu), "creatif": p.creatif})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.vu > b.vu)
	return out


static func make_room() -> void:
	## Trop de parties rejointes : les plus anciennes, où l'on n'est pas revenu, laissent la place. Le serveur, lui, garde l'île.
	var l := mine().filter(func(p: Dictionary) -> bool: return String(p.slot).begins_with(PREFIXE) and p.slot != Jeu.slot)
	while l.size() >= GARDEES:
		Jeu.drop_slot(l.pop_back().slot)


# --- une île entière -------------------------------------------------------------------------------------------------------------------

static func land(w: Dictionary) -> Dictionary:
	## L'île que l'on a sous les yeux chez un ami, sans ce qui n'est là que pour la visite.
	var out := w.duplicate()
	for k: String in EN_PLUS:
		out.erase(k)
	var n := 1000
	for l: String in ["arbres", "buissons", "rochers", "fleurs", "poses", "batiments", "ponts", "reperes"]:
		for id: String in out.get(l, {}):
			if id.begins_with("n") and id.substr(1).is_valid_int():
				n = maxi(n, int(id.substr(1)) + 1)
	for p: String in out.maison.pieces:
		for id: String in out.maison.pieces[p].get("poses", {}):
			if id.begins_with("n") and id.substr(1).is_valid_int():
				n = maxi(n, int(id.substr(1)) + 1)
	out["n"] = maxi(n, int(out.get("n", 1000)))
	return out


static func whole() -> Dictionary:
	## La partie telle qu'il faut l'enregistrer. Chez un ami, ses affaires à soi et l'île de tous, au même instant : si celui qui
	## l'anime disparaît, il ne manque rien.
	if not Jeu.guest() or not Jeu.visite.has("chez"):
		return Jeu.state
	var s: Dictionary = Jeu.state.duplicate()
	s["world"] = land(Jeu.visite)
	if Jeu.visite.has("reserve"):
		s["reserve"] = Jeu.visite.reserve
	s["musee"] = Jeu.visite.get("musee", {})
	s["day"] = Clock.tour
	s["beat"] = Clock.beat
	return s


static func settle() -> void:
	## L'île de tous devient celle de ce téléphone : on s'en va avec sa copie, ou l'on prend la suite de celui qui l'animait.
	var s := whole()
	if is_same(s, Jeu.state):
		return
	Jeu.state = s
	Jeu.visite = {}


static func pack() -> Dictionary:
	## Ce qui appartient à l'île, et rien de ce qui appartient aux joueurs.
	var s := whole()
	var e := {}
	for k: String in TOUT:
		if s.has(k):
			e[k] = s[k]
	var stats := {}
	for k: String in s.stats:
		if not k in Avancee.PRIVE:
			stats[k] = s.stats[k]
	e["stats"] = stats
	var flags := {}
	for k: String in s.flags:
		if s.flags[k] and Avancee._shared_flag(k):
			flags[k] = true
	e["flags"] = flags
	e["roues"] = s.get("vehicules", {}).get("a", {})
	var dates := {}
	for k: String in DATES:
		if s.calendrier.has(k):
			dates[k] = s.calendrier[k]
	e["dates"] = dates
	e["plongee"] = s.outfits.has(Plongee.SUIT)
	return {"v": Jeu.VERSION, "jeu": Protocole.version(), "jour": Clock.tour, "souffle": Clock.beat, "etat": e, "salon": public()}


static func to_bytes(d: Dictionary) -> PackedByteArray:
	var raw := JSON.stringify(d).to_utf8_buffer()
	return raw.compress(FileAccess.COMPRESSION_DEFLATE)


static func from_bytes(b: PackedByteArray) -> Dictionary:
	## Une île reçue, ou {} si elle est abîmée. Rien n'y est encore vérifié : voir adopt.
	if b.size() < 20 or b.size() > TAILLE_MAX:
		return {}
	var raw := b.decompress_dynamic(TAILLE_MAX, FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty():
		return {}
	var j := JSON.new()
	if j.parse(raw.get_string_from_utf8()) != OK or not j.data is Dictionary:
		return {}
	var d: Dictionary = j.data
	if not d.get("etat") is Dictionary or not d.etat.get("world") is Dictionary or clean_card(d.get("salon")).is_empty():
		return {}
	return d


static func readable(d: Dictionary) -> bool:
	## Faux si l'île vient d'une version plus récente du jeu.
	return Protocole.num(d.get("v"), 0, 9999) <= Jeu.VERSION


static func adopt(d: Dictionary) -> void:
	## Range une île reçue dans la partie ouverte. Le sac, les piécettes, les vêtements, les lettres et les compagnons ne bougent
	## pas. Tout passe par les mêmes contrôles qu'un fichier de partie repris d'ailleurs (Jeu._migrate).
	var s: Dictionary = Jeu.state.duplicate()
	var e: Dictionary = d.etat
	for k: String in TOUT:
		if e.has(k):
			s[k] = e[k]
	var stats := {}
	for k: String in s.stats:
		if k in Avancee.PRIVE:
			stats[k] = s.stats[k]
	stats.merge(Protocole.dict(e.get("stats")))
	s["stats"] = stats
	var flags := {}
	for k: String in s.flags:
		if not Avancee._shared_flag(k):
			flags[k] = s.flags[k]
	for k in Protocole.dict(e.get("flags")):
		if k is String and Avancee._shared_flag(k):
			flags[k] = true
	s["flags"] = flags
	var wheels: Dictionary = s.get("vehicules", {"a": {}, "choix": ""}).duplicate()
	wheels["a"] = Protocole.dict(e.get("roues"))
	s["vehicules"] = wheels
	var dates: Dictionary = s.calendrier.duplicate()
	for k: String in DATES:
		dates.erase(k)
		if Protocole.dict(e.get("dates")).has(k):
			dates[k] = e.dates[k]
	s["calendrier"] = dates
	var clothes: Array = s.outfits.duplicate()
	clothes.erase(Plongee.SUIT)
	if Protocole.yes(e.get("plongee")):
		clothes.append(Plongee.SUIT)
	s["outfits"] = clothes
	s["day"] = Protocole.num(d.get("jour"), 1, 999999, 1)
	s["beat"] = Protocole.num(d.get("souffle"), 0, 1 << 40, 0)
	s["version"] = Protocole.num(d.get("v"), 1, Jeu.VERSION, Jeu.VERSION)
	for f: String in ["rencontre_aubin", "tutoriel"]:
		s.flags[f] = true
	Jeu.state = Jeu._migrate(s)
	hear_card(d.get("salon"))


# --- ce que l'invité doit savoir pour pouvoir prendre la suite ---------------------------------------------------------------------------

static func mirror() -> Dictionary:
	## Côté animation : l'état de l'île que les autres rustines ne racontent pas, morceau par morceau (seul ce qui change voyage).
	var s: Dictionary = Jeu.state
	var w: Dictionary = Jeu.monde
	var out := {"carte": public(), "visiteurs": Residents.store(), "projets": w.get("projets", {}), "travaux": w.maison.get("travaux", {}), "plan": int(w.get("plan", 0)), "ports": int(w.get("ports", 0)), "nord": int(w.get("nord", 0)), "large": int(w.get("large", 0)), "trophees": s.get("trophees", {}), "liens": s.get("liens", {})}
	if not Partage.party.is_empty():
		out["fete"] = Partage.party
	for k: String in DATES:
		if s.calendrier.has(k):
			out["d:" + k] = s.calendrier[k]
	for who: String in s.habitants:
		out["h:" + who] = s.habitants[who]
	return out


static func hear(k: String, v: Variant) -> void:
	## Côté invité : range ce que raconte celui qui anime (déjà remis au propre par « tidy »).
	var s: Dictionary = Jeu.state
	if k.begins_with("h:"):
		var who := k.substr(2)
		if v is Dictionary and Db.habitants.has(who):
			s.habitants[who] = v
		else:
			s.habitants.erase(who)
		return
	if k.begins_with("d:"):
		if k.substr(2) in DATES:
			if v == null:
				s.calendrier.erase(k.substr(2))
			else:
				s.calendrier[k.substr(2)] = v
		return
	match k:
		"carte":
			hear_card(v)
		"visiteurs":
			if v is Dictionary:
				var d := {"qui": "", "jour": 0, "prochain": 0, "vus": {}}
				d.merge(v, true)
				s["visiteurs"] = d
		"trophees", "liens":
			s[k] = v if v is Dictionary else {}
		"projets":
			Jeu.visite["projets"] = v if v is Dictionary else {}
		"travaux":
			if v is Dictionary and v.has("fin") and v.has("l"):
				Jeu.visite.maison["travaux"] = v
			else:
				Jeu.visite.maison.erase("travaux")
		"fete":
			if v is Dictionary:
				Jeu.visite["fete_ici"] = v
			else:
				Jeu.visite.erase("fete_ici")
		"plan", "ports", "nord", "large":
			Jeu.visite[k] = Protocole.num(v, 0, 99)


static func tidy(v: Variant, depth := 0) -> Variant:
	## Une valeur venue d'un autre téléphone : seulement des nombres, des textes, des listes et des dictionnaires, pas trop longs.
	match typeof(v):
		TYPE_NIL, TYPE_BOOL:
			return v
		TYPE_INT:
			return clampi(v, -(1 << 40), 1 << 40)
		TYPE_FLOAT:
			return clampf(v, -1.0e12, 1.0e12) if is_finite(v) else 0.0
		TYPE_STRING, TYPE_STRING_NAME:
			return String(v).left(400)
		TYPE_ARRAY:
			return (v as Array).slice(0, 200).map(func(x: Variant) -> Variant: return tidy(x, depth + 1)) if depth < 6 else []
		TYPE_DICTIONARY:
			var out := {}
			if depth < 6:
				for k in v:
					if (k is String or k is int) and out.size() < 400:
						out[String(k).left(60) if k is String else k] = tidy(v[k], depth + 1)
			return out
	return null


# --- journal : ce que les autres ne savent pas encore -----------------------------------------------------------------------------------

static func note(genre: String, k: String, n: int) -> void:
	## Loin de l'île, ou sans serveur pour la garder : on retient ce que l'on réussit, pour le raconter en revenant.
	if genre == "t" and k in Avancee.PRIVE or genre == "f" and not k.begins_with("rencontre_"):
		return
	var d: Dictionary = card().get_or_add("dits", {})
	var key := "%s:%s" % [genre, k]
	if genre in ["o", "f", "r", "c", "d", "z"]:
		d[key] = 1
	elif genre in ["m", "v"]:
		d[key] = maxi(int(d.get(key, 0)), n)
	else:
		d[key] = int(d.get(key, 0)) + n


static func told() -> Array:
	## Le journal, sous la forme que comprend Avancee.accept. Un nombre trop grand part en plusieurs fois.
	var out := []
	for key: String in card().get("dits", {}):
		var genre := key.get_slice(":", 0)
		var k := key.substr(genre.length() + 1)
		var n := int(card().dits[key])
		var most: int = {"t": 5000 if k == "songes_gagnes" else 60, "e": 200, "k": 20, "a": 14, "i": 40}.get(genre, 1 << 30)
		if genre == "m" and n == 2:
			out.append([genre, k, 1])        # rendu suppose accepté
		if n < 0 and genre == "i":
			out.append([genre, k, maxi(n, -99)])
		while n > 0 and out.size() < 800:
			out.append([genre, k, mini(n, most)])
			n -= most
	return out


static func forget_told() -> void:
	if on():
		card()["dits"] = {}
