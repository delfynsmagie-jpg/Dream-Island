class_name Rustine
extends RefCounted
## Ce qui a changé sur une île, élément par élément. Les deux téléphones gardent une empreinte de chaque chose :
## seules les différences voyagent, quel que soit le système qui a modifié l'île (chantier, potager, nouveau jour…).
## Une rustine : { section : { clé : valeur, ou null si l'élément a disparu } }.

const LISTS := ["arbres", "buissons", "rochers", "fleurs", "poses", "batiments", "ponts", "reperes", "champs", "betes", "grotte", "annexes"]
const CELLS := ["chemins", "relief", "eau"]
const MARKS := ["fleurs", "fruits", "bois", "rochers", "buissons", "grotte"]     ## ramassage du jour : élément -> nombre
const SLOTS := ["rivage", "trouvailles", "champignons", "fouilles", "plongee"]    ## ramassage du jour : liste d'emplacements
const KINDS := {"arbres": ["pommier", "cerisier", "sapin", "palmier", "poirier", "oranger", "pecher", "citronnier"], "buissons": ["buisson", "buisson_baies", "buisson_fleuri"], "rochers": ["rocher1", "rocher2", "rocher3"]}
const SIZE_MAX := 24000              ## éléments dans une rustine

var _seen := {}                      ## section -> { clé -> empreinte }


# --- lecture de l'île par sections --------------------------------------------------------------------------------

static func names(w: Dictionary, marks := true) -> Array:
	## Sections d'une île. Les marques de ramassage peuvent être laissées de côté : l'hôte seul en décide.
	var out: Array = LISTS + CELLS + ["maison"]
	for k: String in w.maison.pieces:
		out.append("piece:" + k)
	if marks:
		for k: String in MARKS + SLOTS:
			out.append("pris:" + k)
	return out


static func view(w: Dictionary, section: String) -> Dictionary:
	## Contenu d'une section, toujours sous la forme { clé : valeur }.
	if w.has(section) and section != "maison":
		return w[section]
	if section == "maison":
		var out := {"niveau": int(w.maison.niveau)}
		for k: String in w.maison.pieces:
			out["papier:" + k] = int(w.maison.pieces[k].get("papier", 0))
			out["sol:" + k] = int(w.maison.pieces[k].get("sol", 0))
			if w.maison.pieces[k].has("dessin"):
				out["dessin:" + k] = String(w.maison.pieces[k].dessin)
		return out
	var tag := section.get_slice(":", 0)
	var k := section.get_slice(":", 1)
	if tag == "piece":
		return w.maison.pieces.get(k, {}).get("poses", {})
	if tag == "pris":
		var v = w.pris.get(k, {})
		if v is Dictionary:
			return v
		var out := {}
		for x in v:
			out[str(int(x))] = 1
		return out
	return {}


static func write(w: Dictionary, section: String, key: String, value: Variant) -> void:
	## Écrit un élément dans les données, sans rien afficher.
	if section == "maison":
		var tag := key.get_slice(":", 0)
		if tag == "niveau":
			w.maison.niveau = int(value)
			return
		var p: Dictionary = w.maison.pieces.get_or_add(key.get_slice(":", 1), {"papier": 0, "sol": 0, "poses": {}})
		if tag == "dessin":
			p["dessin"] = Motifs.clean(value)
			return
		p[tag] = int(value) if value != null else 0
		return
	var d: Dictionary
	if section.begins_with("piece:"):
		d = w.maison.pieces.get_or_add(section.get_slice(":", 1), {"papier": 0, "sol": 0, "poses": {}}).poses
	elif section.begins_with("pris:"):
		var k := section.get_slice(":", 1)
		var v = w.pris.get_or_add(k, [] if k in SLOTS else {})
		if v is Array:
			if value == null:
				v.erase(int(key))
			elif not v.has(int(key)):
				v.append(int(key))
			return
		d = v
	else:
		d = w.get_or_add(section, {})
	if value == null:
		d.erase(key)
	else:
		d[key] = value


# --- empreintes ---------------------------------------------------------------------------------------------------

func forget() -> void:
	_seen.clear()


func learn(sections: Array, read: Callable) -> void:
	## Tout est connu : la prochaine comparaison partira d'ici.
	scan(sections, read)


func scan(sections: Array, read: Callable) -> Dictionary:
	## Différences depuis la dernière fois. « read » rend le contenu d'une section.
	var out := {}
	for s: String in sections:
		var live: Dictionary = read.call(s)
		var known: Dictionary = _seen.get_or_add(s, {})
		var diff := {}
		for k in live:
			var h := hash(live[k])
			if known.get(k, null) != h:
				known[k] = h
				diff[k] = live[k]
		if known.size() > live.size():
			for k in known.keys():
				if not live.has(k):
					known.erase(k)
					diff[k] = null
		if not diff.is_empty():
			out[s] = diff
	return out


func note(section: String, key: String, value: Variant) -> void:
	## Cet élément vient de l'autre téléphone : inutile de le lui renvoyer.
	var known: Dictionary = _seen.get_or_add(section, {})
	if value == null:
		known.erase(key)
	else:
		known[key] = hash(value)


static func size(patch: Dictionary) -> int:
	var n := 0
	for s in patch:
		n += (patch[s] as Dictionary).size()
	return n


# --- vérification de ce qu'envoie un ami ------------------------------------------------------------------------------

static func clean(patch: Variant, free := false) -> Dictionary:
	## Ne garde que ce qui a la bonne forme : sections connues, clés courtes, objets et cases qui existent.
	var out := {}
	var left := SIZE_MAX
	for s in Protocole.dict(patch):
		if not s is String or not patch[s] is Dictionary:
			continue
		var d := {}
		for k in patch[s]:
			left -= 1
			if left < 0:
				return {}
			if not k is String or k.length() > 24:
				continue
			var v = patch[s][k]
			if v == null:
				if s != "maison":
					d[k] = null
				continue
			var good = record(s, k, v) if not (free and s in ["batiments", "ponts", "reperes"]) else host_record(s, k, v)
			if good != null:
				d[k] = good
		if not d.is_empty():
			out[s] = d
	return out


static func clean_host(patch: Variant) -> Dictionary:
	## Ce que l'hôte raconte de son île : toutes les sections, avec la même prudence sur la forme.
	var out := {}
	var left := SIZE_MAX * 6
	for s in Protocole.dict(patch):
		if not s is String or s.length() > 32 or not patch[s] is Dictionary:
			continue
		var d := {}
		for k in patch[s]:
			left -= 1
			if left < 0:
				return out
			if not k is String or k.length() > 40:
				continue
			var v = patch[s][k]
			var good = null
			if v != null:
				good = host_record(s, k, v)
				if good == null:
					continue
			d[k] = good
		if not d.is_empty():
			out[s] = d
	return out


static func _works(v: Dictionary, out: Dictionary) -> Dictionary:
	## Chantier en cours : quand il se termine et combien de temps il prend.
	if v.has("fin"):
		out["fin"] = Protocole.num(v.fin, 0, 1 << 31)
		out["dur"] = Protocole.num(v.get("dur"), 1, 86400, 60)
	return out


static func host_record(s: String, k: String, v: Variant) -> Variant:
	match s:
		"batiments":
			if not v is Dictionary or not v.get("b") is String or not Db.batiments.has(v.b) or not Db.points.has(v.b) and v.b != "maison":
				return null
			var b := {"b": String(v.b), "x": Protocole.real(v.get("x"), -80, 80), "z": Protocole.real(v.get("z"), -80, 80), "r": Protocole.real(v.get("r"), -720, 720), "j": Protocole.num(v.get("j"), 0, 999999)}
			if v.has("v"):
				b["v"] = Protocole.num(v.v, 0, 63)
			var g := Protocole.list(v.get("g"), 2)
			if g.size() == 2:
				b["g"] = [Protocole.real(g[0], -80, 80), Protocole.real(g[1], -80, 80)]      # pied de la passerelle d'un ouvrage en mer
			return _works(v, b)
		"ponts":
			if not v is Dictionary or not v.get("s") is String or not Terrain.is_bridge(v.s):
				return null
			return _works(v, {"s": String(v.s), "x": Protocole.real(v.get("x"), -80, 80), "z": Protocole.real(v.get("z"), -80, 80), "r": Protocole.real(v.get("r"), -720, 720), "l": Protocole.real(v.get("l"), 1, 30, 4), "y": Protocole.real(v.get("y"), -3, 20)})
		"reperes":
			if not v is Dictionary or not k in Places.REPERES:
				return null
			return {"x": Protocole.real(v.get("x"), -80, 80), "z": Protocole.real(v.get("z"), -80, 80), "r": Protocole.real(v.get("r"), -720, 720)}
		"maison":
			if k == "niveau":
				return Protocole.num(v, 1, 9, 1)
		"divers":
			return v if v is String or v is bool else null
		"etat":
			return Salon.tidy(v)
		"progres":
			return Avancee.clean(k, v)
		"reserve", "musee":
			return Protocole.num(v, 0, 999999) if Db.items.has(k) else null
		"habitants":
			if not v is Dictionary or not Db.habitants.has(k):
				return null
			var o := {"etat": v.etat if v.get("etat") in ["tente", "installe"] else ""}
			var t := Protocole.list(v.get("place"), 3)
			if t.size() == 3:
				o["place"] = [Protocole.real(t[0], -80, 80), Protocole.real(t[1], -80, 80), Protocole.real(t[2], -720, 720)]
			return o
		"sol":
			var a := Protocole.list(v, 4)
			var slot := k.split(":")
			if a.size() != 4 or not a[0] is String or not Db.items.has(a[0]) or not Db.items[a[0]].has("glb") or slot.size() != 2 or not slot[0] in SLOTS or not slot[1].is_valid_int():
				return null
			return [String(a[0]), Protocole.real(a[1], -80, 80), Protocole.real(a[2], -80, 80), Protocole.real(a[3], -10, 10)]
		"fentes":
			var a := Protocole.list(v, 3)
			if a.size() < 2 or not k.is_valid_int():
				return null
			var at := [Protocole.real(a[0], -80, 80), Protocole.real(a[1], -80, 80)]
			return at if a.size() == 2 else at + [1]
		"fete":
			return record("poses", k, v)
		"garage":
			return Protocole.num(v, 0, 31) if k in Garage.RANG else null
	if s.begins_with("pris:"):
		return Protocole.num(v, 0, 99, 1)
	if s.begins_with("piece:") and not Plans.PIECES.has(s.trim_prefix("piece:")):
		return null
	return record(s, k, v)


static func record(s: String, k: String, v: Variant) -> Variant:
	## Un élément remis au propre, ou rien s'il n'est pas recevable.
	if s in CELLS:
		var c := k.split(",")
		if c.size() != 2 or not c[0].is_valid_int() or not c[1].is_valid_int() or int(c[0]) < 0 or int(c[1]) < 0 or int(c[0]) > 320 or int(c[1]) > 320 or not (v is int or v is float):
			return null
		return Protocole.num(v, 0, 63) if s == "chemins" else Protocole.num(v, -900, 1500)
	if s == "maison" and k.begins_with("dessin:"):
		return Motifs.clean(v) if Plans.PIECES.has(k.get_slice(":", 1)) else null
	if s == "maison":
		return Protocole.num(v, 0, 63) if k.get_slice(":", 0) in ["papier", "sol"] and Plans.PIECES.has(k.get_slice(":", 1)) else null
	if s == "grotte":
		return Protocole.num(v, 0, 9) if k in ["p0", "p1", "p2"] or Cavernes.DOORS.has(k) or k in Cavernes.CHESTS.values() else null
	if s == "annexes":
		return Annexes.clean(k, v)
	if not v is Dictionary:
		return null
	if s == "champs":
		# « numéro de la parcelle:rang du plant »
		var c := k.split(":")
		if c.size() != 2 or c[0] == "" or c[0].length() > 20 or not c[0].is_valid_identifier() or not c[1].is_valid_int() or int(c[1]) < 0 or int(c[1]) > 63:
			return null
		var out := {}
		if v.has("c"):
			if not Db.cultures.has(v.c):
				return null
			out["c"] = String(v.c)
			out["g"] = Protocole.real(v.get("g"), 0.0, 99.0)
			out["j"] = Protocole.num(v.get("j"), 0, 999999)
		if v.has("e"):
			out["e"] = Protocole.num(v.e, 0, 999999)
		if v.has("h"):
			out["h"] = 1
		return out
	if s == "betes":
		# « numéro du bâtiment:rang de la bête »
		var c := k.split(":")
		if c.size() != 2 or c[0] == "" or c[0].length() > 20 or not c[0].is_valid_identifier() or not c[1].is_valid_int() or int(c[1]) < 0 or int(c[1]) > 9:
			return null
		return Ferme.clean(v)
	var o := {"x": snappedf(Protocole.real(v.get("x"), -80.0, 80.0), 0.01), "z": snappedf(Protocole.real(v.get("z"), -80.0, 80.0), 0.01)}
	match s:
		"arbres", "buissons", "rochers":
			if not v.get("t") in KINDS[s]:
				return null
			o = {"t": String(v.t), "x": o.x, "z": o.z, "r": snappedf(Protocole.real(v.get("r"), -720.0, 720.0), 0.1), "s": snappedf(Protocole.real(v.get("s"), 0.4, 1.6, 1.0), 0.01)}
			if v.has("j"):
				o["j"] = Protocole.num(v.j, 0, 999999)
			return o
		"fleurs":
			if not Db.fleurs.has(v.get("t")):
				return null
			o = {"t": String(v.t), "c": Protocole.num(v.get("c"), 0, Db.fleurs[v.t].couleurs.size() - 1), "x": o.x, "z": o.z}
			for f: String in ["p", "e", "r"]:
				if v.has(f):
					o[f] = Protocole.real(v[f], -720.0, 999999.0) if v[f] is float else Protocole.num(v[f], 0, 999999)
			return o
	if s == "poses" or s.begins_with("piece:"):
		if not v.get("i") is String or not Db.items.has(v.i) or Db.items[v.i].type != "meuble":
			return null
		o = {"i": String(v.i), "x": o.x, "z": o.z, "r": snappedf(Protocole.real(v.get("r"), -720.0, 720.0), 0.1)}
		if v.has("v"):
			o["v"] = Protocole.num(v.v, 0, 63)
		if v.has("h"):
			o["h"] = snappedf(Protocole.real(v.h, 0.0, 6.0), 0.01)
		if v.get("s") is String and String(v.s).length() < 24:
			o["s"] = String(v.s)
		if v.has("fixe") and s == "poses":
			o["fixe"] = Protocole.num(v.fixe, 1, 2, 1)
		if v.has("off"):
			o["off"] = bool(v.off)
		if v.has("b"):
			o["b"] = Protocole.num(v.b, 0, Poses.CANAUX.size() - 1)
		if v.has("pret") and s == "poses":
			o["pret"] = Protocole.num(v.pret, 1, 1 << 30, 1)      # objet prêté pendant un concours
		if v.has("txt"):
			o["txt"] = Protocole.text(v.txt, 80)
		if Db.items[v.i].has("dessin") and Motifs.clean(v.get("m")) != "":
			o["m"] = String(v.m)
		return o
	return null
