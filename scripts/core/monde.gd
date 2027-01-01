class_name Monde
extends RefCounted
## Contenu d'une île : ce qui pousse, ce qui est posé, ce qui a été construit.
## Uniquement des données simples : la même île peut être enregistrée, envoyée à un ami ou vérifiée par un serveur.

const PRIS := {"fleurs": {}, "rivage": [], "trouvailles": [], "champignons": [], "fruits": {}, "bois": {}, "rochers": {}, "buissons": {}, "fouilles": [], "trous": {}, "plongee": [], "grotte": {}}

## le seul objet présent au premier matin, avec la boîte aux lettres : sans lui, rien ne se fabrique
const ETABLI := ["etabli", -14.8, 0.0, 22.0]
## jusqu'à la 0.26, le jeu décorait l'île. Cette liste ne sert plus qu'à reconnaître ces objets-là dans une ancienne partie
const MOBILIER := [
	["lampadaire", -7.2, 3.9, 200.0], ["lampadaire", 3.6, 2.4, 170.0], ["lampadaire", 13.6, -0.6, 0.0], ["lampadaire", -11.4, 13.0, 90.0],
	["lampadaire", -10.6, 27.0, 90.0], ["lampadaire", -27.6, -9.0, 60.0],
	["banc", -1.4, 3.7, 186.0], ["banc", 1.6, -5.4, 156.0], ["banc", -12.9, 25.0, 25.0], ["banc", -16.4, -31.4, 238.0],
	["etabli", -14.8, 0.0, 22.0], ["panneau", -7.9, 4.9, 20.0], ["cloture", -19.6, 0.4, 100.0], ["cloture", -19.4, -1.0, 96.0], ["cloture", -18.7, 2.4, 40.0],
]
## le camp d'Aubin, à l'est du pont : lui aussi se déplace. Quand Aubin s'installe à la mairie, il nous le donne (voir lever_camp)
const CAMP := [["tente", 22.4, 0.4, 312.0], ["feu", 19.5, 3.0, 23.0], ["rondin", 17.75, 3.5, 74.0], ["rondin", 20.1, 4.8, 198.0], ["telescope", 23.4, 4.9, 100.0], ["caisse", 20.85, -0.75, 28.6]]
## pièce du premier matin : objet, x, z, angle, couleur, hauteur
const CHAMBRE := [
	["lit_reve", -1.42, -1.02, 18.0, 0, 0.0], ["armoire_reve", 1.18, -1.72, -26.0, 0, 0.0], ["etagere_reve", 2.13, -0.52, -78.0, 0, 0.0], ["table_reve", 1.12, 0.62, 0.0, 0, 0.0],
	["tabouret_reve", 0.52, 1.02, 128.0, 0, 0.0], ["tabouret_reve", 1.66, 1.00, -125.0, 0, 0.0], ["lampe_reve", -2.12, 0.28, 10.0, 0, 0.0],
	["tapis_reve", -0.12, 0.42, 14.0, 0, 0.0], ["plante_reve", 2.18, 0.62, 0.0, 0, 0.0], ["tableau_reve", -2.40, -0.98, 67.0, 0, 1.62],
]


static func vide(graine: int) -> Dictionary:
	return {
		"graine": graine, "n": 1000, "nom": "",
		"arbres": {}, "fleurs": {}, "buissons": {}, "rochers": {}, "poses": {}, "batiments": {}, "ponts": {}, "reperes": {},
		"chemins": {}, "relief": {}, "eau": {}, "champs": {}, "betes": {}, "annexes": {},
		"maison": {"niveau": 1, "pieces": {}},
		"pris": PRIS.duplicate(true),
	}


static func nouveau(graine: int, nu := false) -> Dictionary:
	## L'île du premier matin, telle qu'elle est sortie du rêve. « nu » : sans les magasins (pour les outils).
	var L: Dictionary = Db.ile
	var w := vide(graine)
	for i in L.arbres.size():
		var t: Dictionary = L.arbres[i]
		if t.t == "-":
			continue                     # place vide : l'élément a disparu quand l'île a grandi
		w.arbres["a%d" % i] = {"t": t.t, "x": t.x, "z": t.z, "r": t.r, "s": t.s}
	for i in L.buissons.size():
		var t: Dictionary = L.buissons[i]
		if t.t == "-":
			continue
		w.buissons["b%d" % i] = {"t": t.t, "x": t.x, "z": t.z, "r": t.r, "s": t.s}
	for i in L.rochers.size():
		var t: Dictionary = L.rochers[i]
		if t.t == "-":
			continue
		w.rochers["r%d" % i] = {"t": t.t, "x": t.x, "z": t.z, "r": t.r, "s": t.s}
	for i in L.fleurs.size():
		var f: Dictionary = L.fleurs[i]
		if f.t == "-":
			continue
		w.fleurs["f%d" % i] = {"t": f.t, "c": int(f.c), "x": f.x, "z": f.z}
	w["nu"] = 1                          # rien que la nature : décorer, c'est l'affaire du joueur (voir degarnir)
	w.poses[poser(w.poses, w, ETABLI[0], ETABLI[1], ETABLI[2], ETABLI[3])]["fixe"] = 1
	w.batiments["maison"] = {"b": "maison", "x": L.maison.x, "z": L.maison.z, "r": L.maison.rot, "j": 0}
	liberer(w)
	if not nu:
		_village(w)
	w["nord"] = 1                        # née avec les plaines du nord (voir elargir)
	w["cadre"] = 1                       # et dans le grand cadre de la 0.27, avec ses nouvelles terres (voir recadrer, etendre)
	w["large"] = 1
	roulettes(w)
	w.maison.pieces["salon"] = {"papier": 0, "sol": 0, "poses": {}}
	for m in CHAMBRE:
		poser(w.maison.pieces.salon.poses, w, m[0], m[1], m[2], m[3], m[4], m[5])
	return w


static func creative(graine: int) -> Dictionary:
	## Une île nue : le relief, l'eau, l'herbe, et rien d'autre. Tout reste à construire.
	var w := vide(graine)
	w["creatif"] = 1
	w["nu"] = 1
	w["libre"] = 1
	w["nord"] = 1
	w["cadre"] = 1
	w["large"] = 1
	roulettes(w)
	w["plan"] = Village.PLAN
	w["ports"] = 1
	w.batiments["grand_port"] = {"b": "grand_port", "x": Village.PLACES.grand_port[0], "z": Village.PLACES.grand_port[1], "r": 0.0, "v": 0, "j": 0}
	w["nom"] = "L'île créative"
	# les sentiers d'origine menaient à des maisons : ici, l'herbe les recouvre
	var n := int(Db.ile.n)
	var zones := FileAccess.get_file_as_bytes("res://data/ile_zones.bin")
	for k in zones.size():
		if zones[k] != IslandData.Zone.CHEMIN:
			continue
		for d in 25:                     # et leurs bords, sinon il en reste une trace
			var q := k + (d / 5 - 2) * n + d % 5 - 2
			if q >= 0 and q < zones.size() and zones[q] in [IslandData.Zone.CHEMIN, IslandData.Zone.HERBE]:
				w.chemins["%d,%d" % [q % n, q / n]] = Terrain.ERASER
	w.maison.pieces["salon"] = {"papier": 0, "sol": 0, "poses": {}}
	for m in CHAMBRE:
		poser(w.maison.pieces.salon.poses, w, m[0], m[1], m[2], m[3], m[4], m[5])
	return w


static func _village(w: Dictionary) -> void:
	## Magasins, lieux publics et chemins qui y mènent ; la verdure leur laisse la place (voir tools/dev/batir_village.gd).
	var V: Dictionary = Db.village
	for l: String in V.partis:
		for id: String in V.partis[l]:
			w[l].erase(id)
	for b: String in V.batiments:
		w.batiments[b] = {"b": b, "x": V.batiments[b][0], "z": V.batiments[b][1], "r": V.batiments[b][2], "v": 0, "j": 0}
	for k: String in V.chemins:
		w.chemins[k] = int(V.chemins[k])
	w["plan"] = Village.PLAN
	w["ports"] = 1                       # les deux ports sont au bord de l'eau (voir Village.harbours)


static func agrandir(w: Dictionary) -> void:
	## Une île d'avant l'agrandissement reçoit les arbres, fleurs et rochers des nouvelles plaines.
	var L: Dictionary = Db.ile
	for k: String in ["arbres", "buissons", "rochers", "fleurs"]:
		var tag := k.left(1)
		for i in L[k].size():
			var t: Dictionary = L[k][i]
			var id := "%s%d" % [tag, i]
			if t.t == "-":
				w[k].erase(id)               # il poussait sur l'ancienne plage
			elif i >= int(L.get("avant2", {}).get(k, 1 << 30)):
				continue                     # ce qui est venu plus tard : voir enrichir()
			elif i >= int(L.avant3[k]):
				continue                     # les plaines du nord : voir elargir()
			elif i >= int(L.avant[k]):
				w[k][id] = {"t": t.t, "c": int(t.c), "x": t.x, "z": t.z} if k == "fleurs" else {"t": t.t, "x": t.x, "z": t.z, "r": t.r, "s": t.s}
			elif k == "rochers" and i >= int(L.avant[k]) - 4 and w[k].has(id) and Vector2(w[k][id].x, w[k][id].z).distance_to(Vector2(t.x, t.z)) < 6.0:
				w[k][id].x = t.x
				w[k][id].z = t.z


static func enrichir(w: Dictionary) -> int:
	## Une île d'avant l'abondance (0.8.1) reçoit des arbres, des buissons et des rochers à casser, là où la place est libre :
	## rien ne pousse sur ce que le joueur a posé, bâti, tracé, cultivé ou remodelé. Rend le nombre de nouveaux venus.
	return _semer(w, Db.ile.avant2, Db.ile.avant3, ["arbres", "buissons", "rochers"])


static func elargir(w: Dictionary) -> int:
	## 0.25 : l'île a gagné deux plaines au nord. Une partie commencée y reçoit ses arbres, ses rochers et ses fleurs ; rien d'autre ne
	## bouge. Une île nue le reste. Rend le nombre de nouveaux venus.
	if w.has("nord"):
		return 0
	w["nord"] = 1
	return 0 if w.has("creatif") else _semer(w, Db.ile.avant3, Db.ile.avant4, ["arbres", "buissons", "rochers", "fleurs"])


const ANCIEN := 321                  ## points par côté du terrain, avant la 0.27


static func recadrer(w: Dictionary) -> void:
	## 0.27 : le terrain est dessiné dans un cadre plus large. Ce qui est rangé par case (chemins, falaises, eaux) change de numéro, pour
	## rester exactement à sa place dans le monde. À faire avant toute autre chose, et une seule fois.
	if w.has("cadre"):
		return
	w["cadre"] = 1
	var k := (int(Db.ile.n) - ANCIEN) / 2
	for l: String in ["chemins", "relief", "eau"]:
		if not w.get(l) is Dictionary:
			continue
		var out := {}
		for key: Variant in w[l]:
			var c: PackedStringArray = key.split(",") if key is String else PackedStringArray()
			if c.size() == 2 and c[0].is_valid_int() and c[1].is_valid_int():      # un numéro illisible ne mène nulle part
				out["%d,%d" % [int(c[0]) + k, int(c[1]) + k]] = w[l][key]
		w[l] = out


static func etendre(w: Dictionary) -> int:
	## 0.27 : une grande prairie derrière la falaise, un lac, et une bande de terre de plus à l'est et à l'ouest. Comme elargir : on y
	## sème ce qui y pousse, là où la place est libre. Rend le nombre de nouveaux venus.
	if w.has("large"):
		return 0
	w["large"] = 1
	return 0 if w.has("creatif") else _semer(w, Db.ile.avant4, {}, ["arbres", "buissons", "rochers", "fleurs"])


static func _semer(w: Dictionary, from: Dictionary, to: Dictionary, lists: Array) -> int:
	## Ajoute à cette île ce qui est venu plus tard dans le plan d'origine (du numéro « from » au numéro « to »), là où la place est libre.
	var L: Dictionary = Db.ile
	var busy := []                       # [x, z, rayon]
	for id: String in w.batiments:
		busy.append([w.batiments[id].x, w.batiments[id].z, 6.5])
	for id: String in w.ponts:
		busy.append([w.ponts[id].x, w.ponts[id].z, 4.0])
	for id: String in w.poses:
		busy.append([w.poses[id].x, w.poses[id].z, 1.5])
	for l: Array in [["arbres", 1.9], ["buissons", 1.3], ["rochers", 1.3], ["fleurs", 0.8]]:
		for id: String in w[l[0]]:
			busy.append([w[l[0]][id].x, w[l[0]][id].z, l[1]])
	for l: String in ["chemins", "relief", "eau"]:
		for k: String in w[l]:
			busy.append([float(k.get_slice(",", 0)) * float(L.pas) - float(L.taille) * 0.5, float(k.get_slice(",", 1)) * float(L.pas) - float(L.taille) * 0.5, 0.9])
	var n := 0
	for k: String in lists:
		for i in range(int(from[k]), int(to.get(k, L[k].size()))):
			var t: Dictionary = L[k][i]
			var id := "%s%d" % [k.left(1), i]
			if t.t == "-" or w[k].has(id) or busy.any(func(b: Array) -> bool: return Vector2(b[0], b[1]).distance_squared_to(Vector2(t.x, t.z)) < b[2] * b[2]):
				continue
			w[k][id] = {"t": t.t, "c": int(t.c), "x": t.x, "z": t.z} if k == "fleurs" else {"t": t.t, "x": t.x, "z": t.z, "r": t.r, "s": t.s}
			n += 1
	return n


static func parceller(w: Dictionary) -> int:
	## Les carrés bêchés d'avant la version 0.8.2 (« x,z ») deviennent des parcelles posées, plus grandes d'abord ; ce qui y
	## poussait continue de pousser. Rend le nombre de parcelles créées.
	var old := {}
	for k: String in w.champs.keys():
		if k.contains(","):
			old[Vector2i(int(k.get_slice(",", 0)), int(k.get_slice(",", 1)))] = w.champs[k]
			w.champs.erase(k)
	var n := 0
	for shape: Array in [["parcelle_4", 4, 4, 0.0], ["parcelle_3", 3, 3, 0.0], ["parcelle_2", 2, 2, 0.0], ["parcelle_rang", 4, 1, 0.0], ["parcelle_rang", 1, 4, 90.0], ["parcelle_1", 1, 1, 0.0]]:
		var cells: Array = old.keys()
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or a.y == b.y and a.x < b.x)
		for c: Vector2i in cells:
			var all := []
			for j in int(shape[2]):
				for i in int(shape[1]):
					all.append(c + Vector2i(i, j))
			if not all.all(func(q: Vector2i) -> bool: return old.has(q)):
				continue
			var mid := Vector2(c) + Vector2(int(shape[1]) - 1, int(shape[2]) - 1) * 0.5
			var id := poser(w.poses, w, shape[0], mid.x, mid.y, shape[3])
			for q: Vector2i in all:
				var rank := all.find(q) if shape[3] == 0.0 else 3 - all.find(q)      # tournée d'un quart : le rang se lit dans l'autre sens
				if not (old[q] as Dictionary).get("c", "") == "":
					w.champs["%s:%d" % [id, rank]] = old[q]
				old.erase(q)
			n += 1
	return n


static func liberer(w: Dictionary) -> void:
	## 0.14 : ce qui faisait corps avec l'île (le camp d'Aubin, la boîte aux lettres) devient du mobilier, que l'on déplace
	## comme le reste. Chaque chose apparaît exactement là où elle était.
	if w.has("libre"):
		return
	w["libre"] = 1
	for m: Array in CAMP:
		w.poses[poser(w.poses, w, m[0], m[1], m[2], m[3])]["fixe"] = 1
	boite(w)


static func degager(w: Dictionary) -> int:
	## Rien sur la passerelle d'un ouvrage posé sur l'eau : un rocher ou un buisson du rivage qui barrait le passage s'en va. Rend combien.
	var n := 0
	for o: Dictionary in w.get("batiments", {}).values():
		if not o.has("g") or not Db.points.has(o.b):
			continue
		var from := Batiments.local2(Vector2(o.x, o.z), deg_to_rad(o.r), float(Db.points[o.b].get("passerelle", 0.0)), float(Db.points[o.b].taille[1]))
		var to := Vector2(o.g[0], o.g[1])
		for k: String in ["rochers", "buissons", "arbres"]:
			for id: String in w.get(k, {}).keys():
				var at := Vector2(w[k][id].x, w[k][id].z)
				if at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to)) < 1.36:
					w[k].erase(id)
					n += 1
	return n


static func boite(w: Dictionary) -> String:
	## La boîte aux lettres, devant la maison. Rend son numéro, ou « » s'il n'y a pas encore de maison.
	for id: String in w.poses:
		if w.poses[id].i == "boite_lettres":
			return id
	for o: Dictionary in w.batiments.values():
		if o.b == "maison":
			var at := Batiments.local2(Vector2(o.x, o.z), deg_to_rad(o.r), 2.35, 3.55)
			var id := poser(w.poses, w, "boite_lettres", at.x, at.y, fposmod(float(o.r) - 20.0, 360.0))
			w.poses[id]["fixe"] = 1
			return id
	return ""


static func fixer(w: Dictionary) -> void:
	## Le mobilier d'origine, resté à sa place, est celui du village : on sait qu'il ne vient pas du joueur.
	for id: String in w.poses:
		var o: Dictionary = w.poses[id]
		if MOBILIER.any(func(m: Array) -> bool: return m[0] == o.i and Vector2(m[1], m[2]).distance_to(Vector2(o.x, o.z)) < 0.05):
			o["fixe"] = 1


static func roulettes(w: Dictionary) -> void:
	## 0.27 : tout se déplace. Le pont né avec l'île devient un pont comme les autres ; la cabane des visiteurs devient un repère, comme les
	## deux ports et la Pierre d'aube (voir Places).
	if w.has("roues"):
		return
	w["roues"] = 1
	var B: Dictionary = Db.ile.pont
	w.get_or_add("ponts", {})["pont0"] = {"s": Terrain.PONT_ORIGINE, "x": float(B.x), "z": float(B.z), "r": float(B.rot), "l": 6.6, "y": 1.24}
	var r: Dictionary = w.get_or_add("reperes", {})
	var c: Array = w.get("cabane", [])
	if c.size() == 3:
		r["cabane"] = {"x": float(c[0]), "z": float(c[1]), "r": float(c[2])}
	w.erase("cabane")


static func degarnir(w: Dictionary, reserve: Dictionary) -> int:
	## 0.27 : le joueur décore son île de A à Z. Le mobilier que le jeu avait mis (réverbères, bancs, bacs à fleurs, clôtures, fontaine…)
	## rejoint sa réserve s'il est encore à la place où le jeu l'avait posé. Ce que le joueur a déplacé reste : c'est lui qui l'a voulu là.
	## Rend le nombre d'objets rangés.
	if w.has("nu"):
		return 0
	w["nu"] = 1
	if w.has("creatif"):
		return 0
	var L: Dictionary = Db.read_json("res://data/decor_retire.json")
	var at := {}
	for m: Array in L.rues:
		at.get_or_add(m[0], []).append(Vector2(m[1], m[2]))
	return _reprendre(w, reserve, at)


static func lever_camp(w: Dictionary, reserve: Dictionary) -> int:
	## Aubin a son bureau : sa tente, son feu et ses rondins, s'ils n'ont pas bougé, vont dans la réserve du joueur.
	var at := {}
	for m: Array in CAMP:
		at.get_or_add(m[0], []).append(Vector2(m[1], m[2]))
	return _reprendre(w, reserve, at)


static func _reprendre(w: Dictionary, reserve: Dictionary, at: Dictionary) -> int:
	## Range dans la réserve les objets du jeu restés à ces places ; les autres deviennent ceux du joueur.
	var n := 0
	for id: String in w.poses.keys():
		if not w.poses.has(id):
			continue
		var o: Dictionary = w.poses[id]
		if int(o.get("fixe", 0)) != 1 or not at.has(o.i):
			continue
		if not at[o.i].any(func(p: Vector2) -> bool: return p.distance_to(Vector2(o.x, o.z)) < 0.06):
			o["fixe"] = 2                    # déplacé à la main
			continue
		for k: String in w.poses.keys():
			if k == id or String(w.poses[k].get("s", "")) == id:
				var item: String = w.poses[k].i
				reserve[item] = int(reserve.get(item, 0)) + 1
				w.poses.erase(k)
				n += 1
	return n


static func poser(liste: Dictionary, w: Dictionary, objet: String, x: float, z: float, r: float, v := 0, h := 0.0) -> String:
	## Ajoute un objet posé à une liste (dehors ou dans une pièce) et rend son numéro.
	var id := numero(w)
	var p := {"i": objet, "x": snappedf(x, 0.01), "z": snappedf(z, 0.01), "r": snappedf(r, 0.1)}
	if v != 0:
		p["v"] = v
	if h != 0.0:
		p["h"] = snappedf(h, 0.01)
	liste[id] = p
	return id


static func ponts_a_nous(w: Dictionary) -> int:
	## Les ponts que l'on a bâtis. Celui de la rivière, « pont0 », était là avant nous.
	return w.ponts.size() - (1 if w.ponts.has("pont0") else 0)


static func numero(w: Dictionary) -> String:
	## Numéro neuf. Chez un ami, il porte la marque du téléphone : deux joueurs ne donnent jamais le même.
	w.n = int(w.n) + 1
	return "%sn%d" % [w.get("marque", ""), w.n]


static func depuis_v1(old: Dictionary) -> Dictionary:
	## Convertit l'île du prototype : les listes de numéros deviennent des repères durables.
	var w := nouveau(int(old.get("seed", 1)))
	for i in old.get("flowers", []):
		w.pris.fleurs["f%d" % int(i)] = 1
	w.pris.rivage = old.get("shore", []).duplicate()
	w.pris.trouvailles = old.get("drops", []).duplicate()
	w.pris.champignons = old.get("mushrooms", []).duplicate()
	for k in old.get("fruits", {}):
		w.pris.fruits["a%s" % k] = 1
	return w


static func age(o: Dictionary, jour: int) -> int:
	## Âge en jours d'un arbre ou d'une plante ; 99 pour ce qui était là au premier matin.
	return maxi(0, jour - int(o.j)) if o.has("j") else 99


static func taille_arbre(o: Dictionary, jour: int) -> float:
	## Une pousse met trois jours à devenir un arbre.
	return [0.30, 0.52, 0.78, 1.0][clampi(age(o, jour), 0, 3)]
