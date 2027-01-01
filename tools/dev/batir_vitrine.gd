extends Node
## Meuble « l'île terminée » : le village et ses rues (data/village.json), cinq maisons de villageois, un grand potager et du
## décor partout, en respectant les vraies règles de pose. Résultat : data/vitrine.json. À relancer après batir_village.
## godot --headless --path . res://tools/dev/batir_vitrine.tscn
## Avec « -- ferme », « -- grotte », « -- dessins » ou « -- suite », garde l'île telle qu'elle est et n'ajoute que cela (déjà là : ce n'est
## pas posé deux fois). À chaque version : tout nouveau bâtiment et tout nouvel objet d'extérieur entrent dans « suite » (essai t_vitrine_complete).

const PLAN := [
	["chez_caramel", 53.6, -1.2, 0.0, 0], ["chez_truffe", 60.4, -0.8, 0.0, 0], ["chez_praline", -44.0, 0.4, 0.0, 0], ["chez_sirius", -37.4, 2.6, 0.0, 0], ["chez_colvert", -51.6, 4.6, 45.0, 0],
]

var W := {}
var wm: WalkMap
var D: IslandData
var world: IslandWorld
var walk: WalkMap
var batiments: Batiments
var terrain: Terrain
var garden := Prairie.new()
var po: Poses
var ba: Batiments
var na: Nature
var te: Terrain
var rng := RandomNumberGenerator.new()


class Prairie:
	func covers(_x: float, _z: float) -> bool:
		return false


func _ready() -> void:
	rng.seed = 12
	Jeu.state = Jeu.new_state()
	Jeu.state.eclats = Jeu.threshold(30)
	Clock.tour = 40
	Jeu.state.world = Monde.nouveau(2026)
	Jeu.state.world.nom = "L'île terminée"
	if "ferme" in OS.get_cmdline_user_args():
		_read()
		_mount()
		wm.build_grid()
		_farm()
		_write()
		return
	if "suite" in OS.get_cmdline_user_args():
		_read()
		_mount()
		wm.build_grid()
		_works()
		wm.build_grid()
		_roads()
		_write()
		return
	if "dessins" in OS.get_cmdline_user_args():
		_read()
		_mount()
		wm.build_grid()
		_flags()
		_write()
		return
	if "grotte" in OS.get_cmdline_user_args():
		_read()
		_mount()
		wm.build_grid()
		_cave()
		_write()
		return
	_mount()
	for p in PLAN:
		_build(p)
	wm.build_grid()
	_roads()
	wm.build_grid()
	_garden()
	_decor()
	_flowerbeds()
	_house()
	_farm()
	_cave()
	_flags()
	_works()
	var w: Dictionary = Jeu.state.world
	print("VITRINE batiments=%d poses=%d fleurs=%d arbres=%d chemins=%d champs=%d" % [w.batiments.size(), w.poses.size(), w.fleurs.size(), w.arbres.size(), w.chemins.size(), w.champs.size()])
	wm.build_grid()
	for b in w.batiments:
		var o: Dictionary = w.batiments[b]
		var s := Batiments.threshold_of(o.b)
		var t := Batiments.local2(Vector2(o.x, o.z), deg_to_rad(o.r), s.x, s.y)
		if not wm.connected(ba.threshold("maison"), t):
			print("INACCESSIBLE ", b)
	_write()


func _read() -> void:
	Jeu.state.world = Db.read_json("res://data/vitrine.json")
	Jeu._whole_numbers(Jeu.state.world)
	Jeu.state.world["cadre"] = 1         # le fichier est dans le grand cadre de la 0.27


func _write() -> void:
	var f := FileAccess.open("res://data/vitrine.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(Jeu.state.world))
	f.close()
	get_tree().quit()


func _mount() -> void:
	var root := Node3D.new()
	add_child(root)
	var day := DayCycle.new()
	root.add_child(day)
	var w := IslandWorld.new()
	root.add_child(w)
	w.build(IslandData.load_default(), day)
	D = w.data
	wm = WalkMap.new()
	wm.setup(w.data)
	var it := Interactions.new()
	var li := Lumieres.new()
	w.add_child(li)
	te = Terrain.new()
	w.add_child(te)
	te.setup(w, wm, li)
	var pl := Places.new()
	w.add_child(pl)
	pl.build(w, wm, it, li)
	na = Nature.new()
	w.add_child(na)
	na.build(w, wm, it)
	ba = Batiments.new()
	w.add_child(ba)
	ba.setup(w, wm, it, li)
	po = Poses.new()
	w.add_child(po)
	po.setup(wm, it, li)
	te.load_world()
	na.load_world()
	ba.load_world()
	po.load_store(Jeu.monde.poses)
	po.reserved = ba.reserved() + pl.keep_clear()
	W = {"places": pl, "world": w}


func _reserve() -> void:
	po.reserved = ba.reserved() + W.places.keep_clear()


# --- bâtiments ----------------------------------------------------------------------------------------

func _build(p: Array) -> void:
	var b: String = p[0]
	for ring in 26:
		for k in (1 if ring == 0 else 16):
			for turn in [0.0, 22.5, -22.5]:
				var c := Vector2(p[1], p[2]) + Vector2.from_angle(k * TAU / 16.0) * ring * 0.4
				var gone := _clear_for(b, c, float(p[3]) + turn)
				if gone.size() <= (26 if c.y < -10.0 and absf(c.x) > 30.0 else 8) and ba.check(b, c.x, c.y, float(p[3]) + turn) == "":
					Jeu.monde.batiments[b] = {"b": b, "x": snappedf(c.x, 0.01), "z": snappedf(c.y, 0.01), "r": fposmod(float(p[3]) + turn, 360.0), "v": p[4], "j": 0}
					ba.put(b)
					_reserve()
					print("%s posé à %.1f m, %d éléments déplacés" % [b, c.distance_to(Vector2(p[1], p[2])), gone.size()])
					return
				_undo(gone)
	print("ECHEC ", b)


func _clear_for(b: String, c: Vector2, r: float) -> Array:
	## Retire la végétation et le mobilier sous le bâtiment et devant sa porte.
	var gone := []
	var hf := Batiments.half_of(b) + Vector2(0.55, 0.55)
	var yaw := deg_to_rad(r)
	var s := Batiments.threshold_of(b)
	var d := Batiments.local2(c, yaw, s.x, s.y)
	for l in [["arbres", "arbre", 0.8], ["buissons", "buisson", 0.55], ["rochers", "rocher", 0.55], ["fleurs", "fleur", 0.1]]:
		for id in Jeu.monde[l[0]].keys():
			var o: Dictionary = Jeu.monde[l[0]][id]
			var q := (Vector2(o.x, o.z) - c).rotated(yaw)
			if absf(q.x) < hf.x + l[2] and absf(q.y) < hf.y + l[2] or Vector2(o.x, o.z).distance_to(d) < 1.3 + l[2]:
				gone.append([l[0], l[1], id, o])
				na.take_away(l[1], id)
				Jeu.monde[l[0]].erase(id)
	for id in po.store.keys():
		var o: Dictionary = po.store[id]
		var q := (Vector2(o.x, o.z) - c).rotated(yaw)
		if absf(q.x) < hf.x + 0.5 and absf(q.y) < hf.y + 0.5 or Vector2(o.x, o.z).distance_to(d) < 1.5:
			gone.append(["poses", "", id, o])
			po.take_away(id)
			po.store.erase(id)
	return gone


func _undo(gone: Array) -> void:
	for g in gone:
		if g[0] == "poses":
			po.store[g[2]] = g[3]
			po.put(g[2])
		else:
			Jeu.monde[g[0]][g[2]] = g[3]
			na.put(g[1], g[2])


# --- chemins --------------------------------------------------------------------------------------------

func _roads() -> void:
	## Les rues viennent du plan du village ; les maisons des villageois reçoivent leur allée, comme en jeu.
	world = W.world
	walk = wm
	batiments = ba
	terrain = te
	var r := Voirie.refresh(self, Jeu.monde)
	for p: Vector2 in r.trace:
		_sweep(p, 0.95)
	for id: String in Voirie.lonely(D, Jeu.monde):
		print("SANS CHEMIN ", id)


func _sweep(p: Vector2, r: float) -> void:
	## Dégage les fleurs et l'herbe haute sur le tracé.
	for id in Jeu.monde.fleurs.keys():
		if Vector2(Jeu.monde.fleurs[id].x, Jeu.monde.fleurs[id].z).distance_to(p) < r:
			na.take_away("fleur", id)
			Jeu.monde.fleurs.erase(id)


# --- potager ---------------------------------------------------------------------------------------------

func _garden() -> void:
	## Derrière la jardinerie : quatre planches de légumes à tous les stades.
	var crops := ["tomate", "carotte", "salade", "fraise", "mais", "ble", "courge", "pomme_de_terre"]
	var n := 0
	for x in [-26, -25, -23, -22]:
		for z in range(4, 12):
			var p := Vector2(x, z)
			for l in [["arbres", "arbre", 1.0], ["buissons", "buisson", 1.1], ["rochers", "rocher", 1.1]]:
				for id in Jeu.monde[l[0]].keys():
					if Vector2(Jeu.monde[l[0]][id].x, Jeu.monde[l[0]][id].z).distance_to(p) < l[2]:
						na.take_away(l[1], id)
						Jeu.monde[l[0]].erase(id)
			if D.zone(p.x, p.y) != IslandData.Zone.HERBE or ba.covers(p.x, p.y, 0.75) or wm.hit(p, Vector2(0.46, 0.46), 0.0) != WalkMap.NONE or D.slope(p.x, p.y) > 0.5:
				continue
			_sweep(p, 0.85)
			var kind: String = crops[(z - 4 + (4 if x < -24 else 0)) % 8]
			var g: float = float(Db.cultures[kind].jours) * float([1.0, 1.0, 0.5, 0.0, 1.0][n % 5])
			Jeu.monde.champs["%d,%d" % [x, z]] = {"c": kind, "g": g, "j": 1, "e": 3}
			n += 1


# --- décor --------------------------------------------------------------------------------------------------

func _put(item: String, x: float, z: float, r: float, v := 0, slack := 1.6) -> bool:
	if _try_put(item, x, z, r, v, slack) or _try_put(item, x, z, r + 45.0, v, 4.0):
		return true
	print("SANS PLACE ", item, " ", snappedf(x, 0.1), " ", snappedf(z, 0.1))
	return false


func _try_put(item: String, x: float, z: float, r: float, v: int, slack: float) -> bool:
	for ring in int(slack / 0.25) + 1:
		for k in (1 if ring == 0 else 12):
			var c := Vector2(x, z) + Vector2.from_angle(k * TAU / 12.0) * ring * 0.25
			if _in_field(c):
				continue
			if po.check(item, c.x, c.y, r) == "" and not (D.zone(c.x, c.y) == IslandData.Zone.CHEMIN and not Db.items[item].get("plat", false)):
				_sweep(c, 0.6)
				var id := Monde.poser(Jeu.monde.poses, Jeu.monde, item, c.x, c.y, r, v)
				po.put(id)
				return true
	return false


func _in_field(c: Vector2) -> bool:
	for k in Jeu.monde.champs:
		if Vector2(float(k.get_slice(",", 0)), float(k.get_slice(",", 1))).distance_to(c) < 1.4:
			return true
	return false


func _around(b: String, items: Array) -> void:
	## Objets décrits dans le repère du bâtiment : [objet, x, z, angle, couleur].
	var o: Dictionary = Jeu.monde.batiments.get(b, {})
	if o.is_empty():
		return
	var yaw := deg_to_rad(o.r)
	for i in items:
		var p := Batiments.local2(Vector2(o.x, o.z), yaw, i[1], i[2])
		_put(i[0], p.x, p.y, fposmod(float(o.r) + float(i[3]), 360.0), int(i[4]) if i.size() > 4 else 0)


func _decor() -> void:
	_around("mairie", [["jardiniere", -1.9, 3.1, 0, 1], ["jardiniere", 1.9, 3.1, 0, 1], ["haie", -4.2, 1.5, 90], ["haie", -4.2, 0.4, 90], ["haie", 4.2, 1.5, 90], ["haie", 4.2, 0.4, 90], ["mat_drapeau", -5.6, 4.8, 0]])
	_around("boutique", [["caisse", 2.4, 2.9, 12], ["tonneau", -2.4, 2.9, 0], ["etal", 3.4, 4.4, -20, 1], ["lanterne_sol", -1.2, 3.2, 0], ["pancarte", -3.2, 3.6, 15], ["pot_fleurs", 1.4, 2.9, 0, 2], ["cabine_telephone", 4.8, 2.2, 0]])
	_around("cafe", [["table_mediterraneen", 2.4, 4.0, 0], ["chaise_mediterraneen", 1.6, 4.0, 90], ["chaise_mediterraneen", 3.2, 4.0, -90], ["table_mediterraneen", -2.6, 4.2, 0, 1], ["chaise_mediterraneen", -3.4, 4.2, 90, 1], ["chaise_mediterraneen", -1.8, 4.2, -90, 1], ["lampions", 0.0, 5.6, 0], ["corbeille_fruits", 3.8, 2.8, 0], ["barbecue", 4.0, 1.0, -30], ["velo_fleuri", 5.4, 3.2, 70], ["chariot_glaces", -5.6, 5.2, 30]])
	_around("jardinerie", [["brouette", 3.2, 3.4, 40], ["epouvantail", -4.6, 5.0, 0], ["puits", 4.2, 4.6, 0], ["jardiniere", -1.8, 3.0, 0, 2], ["pot_soleil", 1.4, 2.9, 0], ["arche_fleurie", 0.0, 4.6, 0], ["nichoir", -3.6, 3.2, 0], ["serre", -6.6, 3.4, 20], ["ruche", 6.4, 3.0, -20], ["botte_foin", 5.6, 6.4, 30], ["charrette", -6.4, 7.0, 60]])
	_around("couture", [["statue_lune", 3.0, 3.6, -20], ["pot_fleurs", 1.5, 3.0, 0, 1], ["pot_fleurs", -1.5, 3.0, 0, 3], ["canape_luxe", -3.4, 4.4, 40], ["borne_etoile", 2.0, 4.6, 0], ["borne_etoile", -2.0, 4.8, 0], ["buis_boules", 3.6, 2.6, 0], ["buis_boules", -3.6, 2.6, 0]])
	_around("port", [["tonneau", -2.3, 3.0, 0], ["caisse", -3.0, 3.4, 20], ["casiers", -6.2, 2.0, 20], ["ancre", -4.6, 3.4, 20]])
	_around("atelier", [["etabli", 3.0, 3.6, -15], ["table_souche", -3.0, 3.8, 0], ["tabouret_souche", -3.7, 3.4, 0], ["tabouret_souche", -2.3, 4.3, 0], ["brasero", 2.2, 5.2, 0], ["caisse", 3.8, 2.4, 30], ["totem", -4.2, 2.4, 20], ["reserve_buches", 5.4, 3.2, -30]])
	_around("bibliotheque", [["banc", 2.8, 4.0, -150], ["pergola", -3.4, 4.6, 20], ["fauteuil_nuage", -3.2, 4.4, 160], ["pile_livres", 1.6, 3.0, 0], ["bassin", 5.0, 2.4, 60], ["cabane_livres", -1.6, 3.4, 0]])
	_around("salle_fetes", [["lampions", -2.6, 5.0, 0], ["lampions", 2.6, 5.0, 0], ["gramophone", 2.6, 3.5, -20], ["cerf_volant", -4.4, 3.4, 20], ["table_fantaisie", 0.0, 7.2, 0], ["chaise_fantaisie", -1.0, 7.2, 90], ["chaise_fantaisie", 1.0, 7.2, -90], ["champignon_geant", -5.2, 5.6, 0, 1]])
	_around("loisirs", [["toboggan", 3.4, 4.6, 20], ["balancoire", -3.4, 5.2, -10], ["bac_sable", 3.6, 7.6, 0], ["cheval_bascule", -1.9, 3.6, 30], ["portillon", 0.0, 6.6, 0], ["trampoline", -6.4, 3.4, 0], ["tourniquet", 0.2, 8.6, 0], ["bascule", 6.4, 5.0, 20], ["but_foot", -6.2, 9.0, 40], ["panier_basket", 6.6, 9.0, -30], ["marelle", 1.8, 4.8, 10], ["quilles", -5.4, 12.0, 0], ["cible", 5.4, 2.6, -20]])
	_around("musee", [["statue_etoile", 3.6, 5.0, -30], ["statue_etoile", -3.6, 5.0, 30], ["globe", -2.4, 4.8, 0], ["statue_renard", 0.0, 7.6, 0]])
	_around("kiosque", [["banc", 3.6, 4.0, 200], ["banc", -3.6, 4.0, 160], ["moulin", 5.2, -2.0, -30], ["table_pique_nique", 8.0, 1.0, 20], ["nappe", 0.6, 6.2, 10], ["parasol", 1.6, 7.6, 0], ["hamac", 9.0, -3.4, 40], ["geode", -6.4, 4.6, 0], ["buis_lapin", 6.0, 6.0, 0]])
	_around("gare", [["banc", 3.2, 3.8, 190], ["borne_etoile", -1.6, 3.6, 0], ["borne_etoile", 1.6, 3.6, 0], ["statue_lune", -4.6, 3.4, 20], ["lampadaire", -2.8, 4.6, 0]])
	_around("garage", [["caisse", 2.9, 3.2, 14], ["borne_etoile", -1.7, 3.6, 0], ["borne_etoile", 1.7, 3.6, 0], ["lampadaire", 3.8, 4.4, 0], ["tonneau", -3.6, 2.6, 0], ["reverbere", -4.6, 4.4, 0]])
	_around("chez_caramel", [["cerf_volant", 2.8, 2.6, -20], ["banc", -2.6, 3.6, 150], ["niche", 4.0, 1.6, -20], ["poulailler", -4.4, 2.2, 30]])
	_around("chez_praline", [["jardiniere", 2.2, 2.8, 0, 2], ["pot_fleurs", -2.0, 2.8, 0, 1], ["arche_fleurie", 0.0, 4.4, 0], ["table_jardin", 3.8, 4.4, 0], ["chaise_jardin", 3.0, 4.4, 90], ["chaise_jardin", 4.6, 4.4, 270], ["treillis", -3.8, 2.8, 0]])
	_around("chez_truffe", [["statue_lune", 2.6, 3.0, -20], ["pot_soleil", -2.2, 2.8, 0], ["banc", 3.2, 4.6, 210], ["bain_nordique", -4.2, 3.4, 30]])
	_around("chez_sirius", [["telescope", 2.6, 2.8, 30], ["lanterne_sol", -1.6, 2.8, 0], ["lanterne_sol", 1.4, 3.6, 0], ["jardin_sable", 4.2, 4.0, 0], ["lanterne_pierre", -3.2, 3.4, 0], ["fontaine_bambou", 5.2, 2.0, 0]])
	_around("chez_colvert", [["bassin", 3.0, 3.2, 0], ["tonneau", -2.4, 2.4, 0], ["banc", -2.8, 4.0, 160], ["bain_oiseaux", 4.8, 4.6, 0], ["coffre_tresor", -4.4, 2.6, 20]])
	# plage
	for q in [["chaise_longue", 29.6, 27.4, 40.0, 0], ["parasol", 30.8, 26.4, 0.0, 1], ["chaise_longue", 31.4, 25.2, 60.0, 1], ["chaise_longue", -34.0, 16.0, 260.0, 2], ["parasol", -35.0, 14.6, 0.0, 2], ["feu", 24.0, 31.0, 0.0, 0], ["rondin", 22.6, 31.6, 70.0, 0], ["rondin", 25.2, 32.0, 290.0, 0],
			["phare", 34.0, 21.0, 0.0, 0], ["cabine_plage", 27.4, 25.6, 20.0, 0], ["cabine_plage", 26.0, 26.4, 20.0, 1], ["chateau_sable", 30.2, 29.4, 0.0, 0], ["ballon_plage", 28.6, 29.8, 0.0, 0], ["planche_surf", 28.2, 26.8, 30.0, 1],
			["tente_camping", 20.4, 30.2, 60.0, 0], ["voile_ombrage", -36.0, 18.6, 80.0, 0], ["piscine", -33.4, 19.4, 0.0, 1],
			["barque_fleurie", -14.6, 28.4, 30.0, 0], ["telescope", -17.4, 28.6, 200.0, 0], ["lampadaire", -12.0, 27.4, 0.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 4.0)
	# de belles parcelles au bout de la rue du Marché, serre comprise
	for q in [["parcelle_serre", -29.0, 14.0, 0.0], ["parcelle_noire", -25.4, 14.0, 0.0], ["parcelle_goutte", -25.4, 17.4, 0.0], ["parcelle_bac", -29.0, 17.6, 0.0]]:
		_put(q[0], q[1], q[2], q[3], 0, 4.0)


func _flowerbeds() -> void:
	## Massifs colorés, couleurs rares comprises.
	var kinds := Db.fleurs.keys()
	var beds := [Vector2(-7.9, -5.0), Vector2(-6.6, 12.0), Vector2(-12.2, 5.6), Vector2(-20.4, 3.6), Vector2(13.6, 5.8), Vector2(23.4, 7.6), Vector2(8.6, 9.6), Vector2(-22.0, 11.6), Vector2(23.0, -3.8), Vector2(8.0, -30.4), Vector2(23.6, 19.6), Vector2(-10.2, -28.0)]
	for b in beds.size():
		var t: String = kinds[b % kinds.size()]
		for k in 9:
			var p: Vector2 = beds[b] + Vector2((k % 3 - 1) * 0.55, (k / 3 - 1) * 0.55) + Vector2(rng.randf_range(-0.08, 0.08), rng.randf_range(-0.08, 0.08))
			if D.zone(p.x, p.y) != IslandData.Zone.HERBE or ba.covers(p.x, p.y, 0.4) or wm.hit(p, Vector2(0.15, 0.15), 0.0) != WalkMap.NONE or _in_field(p):
				continue
			var busy := false
			for f in Jeu.monde.fleurs.values():
				busy = busy or Vector2(f.x, f.z).distance_to(p) < 0.34
			if not busy:
				var id := Monde.numero(Jeu.monde)
				Jeu.monde.fleurs[id] = {"t": t, "c": (k * 2 + b) % 7, "x": snappedf(p.x, 0.01), "z": snappedf(p.y, 0.01), "p": 1}
				na.put("fleur", id)


func _farm() -> void:
	## Une petite ferme dans la prairie de l'ouest : poules, moutons, et une ruche de plus près des massifs.
	var w: Dictionary = Jeu.monde
	if not w.get("betes", {}).is_empty():
		print("FERME déjà là")
		return
	w["betes"] = {}
	Jeu.state.eclats = Jeu.threshold(30)
	for q in [["grand_poulailler", -46.5, 12.0, 20.0, 0], ["bergerie", -40.5, 13.5, -15.0, 2], ["ruche_bois", -22.0, 12.4, 0.0, 0], ["abreuvoir", -43.4, 15.4, 0.0, 0], ["botte_foin", -38.0, 15.8, 30.0, 0], ["botte_foin", -48.8, 14.2, 80.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 9.0)
	var names := {"poule": ["Mirabelle", "Paillette", "Georgette", "Plumette", "Suzon", "Cocotte"], "mouton": ["Pelote", "Bouclette", "Nuage"]}
	for id: String in Ferme.homes():
		var s := Ferme.species_of(id)
		if s == "abeille":
			w.betes["%s:0" % id] = {"e": "abeille", "c": 0, "n": "Les abeilles", "a": 0, "j": 1, "p": 3, "s": int(Ferme.home_info(w.poses[id].i).place)}
			continue
		for n in Ferme.room_left_in(id):
			var name_: String = names[s].pop_front() if not names[s].is_empty() else Ferme.fiche(s).noms[n]
			w.betes["%s:%d" % [id, n]] = {"e": s, "c": (n * 2 + w.betes.size()) % Ferme.fiche(s).robes.size(), "n": name_, "a": 45, "j": 1, "p": 2 if s == "poule" else 4, "m": 3}
	print("FERME %d bâtiments, %d bêtes" % [Ferme.homes().size(), w.betes.size()])


func _flags() -> void:
	## Quatre drapeaux à dessin là où l'on arrive, et un chevalet devant la mer.
	if Jeu.monde.poses.values().any(func(o: Dictionary) -> bool: return o.i == "drapeau_motif"):
		print("DRAPEAUX déjà là")
		return
	Jeu.state.eclats = Jeu.threshold(30)
	for q in [["drapeau_motif", -21.6, 25.0, 0.0, 0], ["drapeau_motif", -3.6, 24.6, 0.0, 1], ["drapeau_motif", -20.2, -2.2, 0.0, 2], ["drapeau_motif", -9.4, -3.6, 0.0, 3], ["chevalet", -9.2, 27.4, 200.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 6.0)


func _cave() -> void:
	## L'entrée de la grotte au pied de la falaise, un petit salon de champignons devant, et la statue qui regarde la mer.
	var w: Dictionary = Jeu.monde
	if w.batiments.has("grotte"):
		print("GROTTE déjà là")
		return
	Jeu.state.eclats = Jeu.threshold(30)
	var at: Array = Village.PLACES.grotte
	_build(["grotte", at[0], at[1], at[2], 0])
	wm.build_grid()
	_roads()
	wm.build_grid()
	_around("grotte", [["lampe_champi", -2.9, 3.1, 0, 0], ["lampe_champi", 2.9, 3.1, 0, 2], ["lanterne_cristal", -1.6, 3.9, 0], ["lanterne_cristal", 1.6, 3.9, 0], ["table_champi", 5.4, 4.6, 0], ["tabouret_champi", 4.5, 4.9, 70], ["tabouret_champi", 6.3, 4.9, -70, 1],
		["grappe_cristal", -4.6, 2.6, 20], ["geode_geante", -6.0, 4.2, 25], ["carillon_lune", 7.6, 2.8, -20], ["vasque_lune", -7.6, 6.0, 0], ["colonne_grotte", 4.0, 2.4, 0]])
	_put("statue_dragon", -14.5, 26.6, 0.0, 0, 6.0)


func _house() -> void:
	## Maison au dernier niveau, chaque pièce ouverte ; les meubles sont choisis par Vitrine au premier lancement.
	Jeu.monde.maison.niveau = 8
	for k: String in Plans.PIECES:
		if not Jeu.monde.maison.pieces.has(k):
			Plans.open_piece(k)


# --- la suite, de la 0.13 à aujourd'hui ----------------------------------------------------------------------------------------------------------------

func _works() -> void:
	## La Maison des marchands et la Galerie, l'aéroport et le quai des marchandises sur l'eau, puis un coin pour les objets de chaque nouveauté.
	var w: Dictionary = Jeu.monde
	Jeu.state.eclats = Jeu.threshold(30)
	for q: Array in [["pension", -27.5, 21.25, 0.0, 0], ["galerie", 17.2, -3.4, 0.0, 0]]:
		if not w.batiments.has(q[0]):
			_build(q)
	wm.build_grid()
	for q: Array in [["quai_cargo", Vector2(-60.0, 24.0)], ["aeroport", Vector2(52.0, 32.0)]]:
		_float_out(q[0], q[1])
	wm.build_grid()
	_set_down("remise", [Vector2(-38.0, 12.0), Vector2(-46.0, 14.0), Vector2(47.0, 12.0), Vector2(56.0, 14.0), Vector2(34.0, 24.0), Vector2(20.0, 30.0)])
	wm.build_grid()
	_north()
	_large()
	_roads()
	wm.build_grid()
	if w.poses.values().any(func(o: Dictionary) -> bool: return o.i == "arche_arc"):
		_newcomers()
		return
	# autour de la Galerie : ses meubles qui brillent et qui bougent
	_around("galerie", [["jardiniere_cygne", -2.0, 3.7, 0], ["jardiniere_cygne", 2.0, 3.7, 0], ["fontaine_etoiles", 6.0, 3.6, 0], ["arbre_lanternes", -5.8, 3.6, 0], ["canape_coquille", 5.4, 0.6, 300], ["table_rosace", 6.6, -1.4, 0],
		["chaise_papillon", 6.6, -2.6, 0], ["chaise_papillon", 7.8, -1.4, 270], ["lampe_meduse", 4.6, -1.8, 0], ["piano_aurore", -6.2, -0.8, 60], ["automate_lune", -4.9, 1.6, 20], ["bocal_galaxie", -4.4, -2.6, 0],
		["plante_cristal", 4.2, 2.4, 0], ["oeuf_dragon", -7.2, 1.8, 20], ["boule_ile", -4.0, 4.9, 0]])
	# près de la gare : un salon de nuages, la baleine et l'arbre de lumière devenu grand
	_around("gare", [["arche_arc", 0.0, 7.0, 0], ["lanterne_nuage", -2.6, 6.2, 0], ["lanterne_nuage", 2.6, 6.2, 0], ["fontaine_lumiere", -7.0, 6.0, 0], ["balancelle_nuage", 7.0, 5.4, 330], ["canape_nuage", -8.2, 1.6, 70], ["table_arc", -6.8, 1.8, 0],
		["fauteuil_nuee", -6.8, -0.2, 0], ["globe_nuages", -5.0, 3.6, 0], ["trone_soleil", -10.4, 4.0, 60], ["pouf_nuage", 5.6, 2.2, 0], ["pouf_nuage", 6.9, 1.4, 0, 1], ["lampe_soleil", 5.2, 0.4, 0], ["mobile_etoiles", 7.8, -1.0, 0],
		["statue_baleine", 10.4, 3.4, 330], ["arbre_lumiere", 11.4, -1.8, 0]])
	_around("grotte", [["arche_cristal", 0.0, 6.4, 0], ["bassin_lune", -9.6, 4.6, 0], ["fauteuil_cristal", 6.9, 5.4, 330]])
	# les coupes et les trophées, devant le musée et le magasin de véhicules
	_around("musee", [["trophee_musee", 0.0, 5.7, 0], ["trophee_poisson_3", -1.8, 5.5, 0], ["trophee_insecte_3", 1.8, 5.5, 0], ["trophee_fossile_3", 5.2, 3.2, 0]])
	_around("garage", [["coupe_rollers_1", 5.0, 2.5, 0], ["coupe_rollers_3", 5.9, 2.9, 0], ["coupe_rollers_2", 6.8, 2.5, 0], ["comete_5", -5.9, 2.8, 0]])
	# la scène du groupe, à côté du kiosque
	_around("kiosque", [["micro_scene", -7.0, 6.6, 0], ["guitare_etoile", -8.3, 6.2, 20], ["basse_lune", -5.7, 6.2, 340], ["ampli_etoile", -9.4, 5.2, 30], ["ampli_etoile", -4.6, 5.2, 330]])
	_around("cafe", [["four_pierre", 5.8, 1.4, 320]])
	_around("loisirs", [["trampoline", -7.0, 6.4, 0], ["bascule", 6.6, 5.6, 30]])
	_put("statue_or", 3.8, 2.6, 0.0, 0, 5.0)
	# le coin de la mer, sur la plage, à côté de la cabane des visiteurs
	for q: Array in [["rose_vents", 17.4, 32.8, 0.0, 0], ["girouette_macareux", 14.6, 33.6, 0.0, 0], ["carillon_verre", 20.2, 33.0, 20.0, 0], ["tabouret_tortue", 16.2, 34.9, 200.0, 0], ["tabouret_tortue", 18.6, 34.9, 160.0, 1],
			["pouf_macareux", 17.4, 35.9, 180.0, 0], ["lampe_verre", 14.8, 35.4, 0.0, 0], ["cloche_bord", 21.2, 34.8, 340.0, 0], ["maquette_bateau", 22.4, 33.2, 0.0, 0], ["veilleuse_phare", 13.4, 34.8, 0.0, 0],
			["table_tropical", 25.6, 32.2, 0.0, 0], ["chaise_tropical", 24.5, 32.2, 90.0, 0], ["chaise_tropical", 26.7, 32.2, 270.0, 0], ["lampe_tropical", 25.6, 30.8, 0.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 4.0)
	# la prairie de l'est : le coin des champions, et celui du Baron
	for q: Array in [["sac_frappe", 51.0, 9.6, 0.0, 0], ["gong_salon", 53.2, 9.0, 0.0, 0], ["ceinture_champion", 49.4, 10.4, 0.0, 0], ["gants_or", 52.2, 11.0, 0.0, 0],
			["trone_baron", 67.0, 12.0, 270.0, 0], ["armure_peluche", 66.4, 10.2, 270.0, 0], ["armure_peluche", 66.4, 13.8, 270.0, 0], ["chandelier_ombre", 65.0, 9.8, 0.0, 0], ["chandelier_ombre", 65.0, 14.2, 0.0, 0],
			["coffre_manoir", 64.6, 12.0, 270.0, 0], ["portrait_baron", 66.6, 15.6, 250.0, 0], ["fontaine_coeurs", 62.6, 7.0, 0.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 5.0)
	# des parcelles de toutes les tailles dans la prairie de l'ouest, derrière une clôture fleurie
	for q: Array in [["parcelle_1", -52.0, 21.0, 0.0, 0], ["parcelle_2", -49.4, 21.0, 0.0, 0], ["parcelle_rang", -46.4, 21.0, 0.0, 0], ["parcelle_3", -42.6, 21.4, 0.0, 0], ["parcelle_4", -37.8, 22.4, 0.0, 0], ["table_jardinier", -53.8, 22.6, 90.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 5.0)
	for k in 7:
		_try_put("cloture_fleurie", -53.4 + k * float(Db.items["cloture_fleurie"].taille[0]), 18.8, 0.0, 0, 0.5)
	for q: Array in [["muret", 55.8, -5.0], ["cloture_blanche", -47.0, -3.4], ["cloture_bambou", -36.6, -1.6], ["cloture_fer", 24.0, 18.4], ["cloture_corde", 31.6, 22.8]]:
		for k in 4:
			_try_put(q[0], float(q[1]) + k * float(Db.items[q[0]].taille[0]), q[2], 0.0, 0, 0.5)
	_put("rocher_moussu", -56.6, 1.0, 20.0, 0, 5.0)
	# au pied des deux passerelles
	for q: Array in [["aeroport", [["maquette_avion", -2.4, 1.6, 20], ["helice_bonheur", 2.4, 1.8, 0], ["globe_ciel", 3.8, 0.8, 0], ["banc", -3.8, 2.6, 180], ["lampadaire", 1.6, 3.4, 0]]],
			["quai_cargo", [["caisse", -2.2, 1.2, 12], ["caisse", -3.2, 1.8, 40], ["tonneau", 2.2, 1.2, 0], ["tonneau", 3.0, 1.9, 0], ["casiers", 3.6, 0.4, 20], ["lampadaire", -1.6, 3.2, 0]]]]:
		var o: Dictionary = w.batiments.get(q[0], {})
		if o.has("g"):
			for i: Array in q[1]:
				var at := Batiments.local2(Vector2(o.g[0], o.g[1]), deg_to_rad(o.r), i[1], i[2])
				_put(i[0], at.x, at.y, fposmod(float(o.r) + float(i[3]), 360.0), 0, 4.0)
	print("SUITE batiments=%d poses=%d objets=%d" % [w.batiments.size(), w.poses.size(), w.poses.values().reduce(func(a: Dictionary, o: Dictionary) -> Dictionary: return a.merged({o.i: 1}), {}).size()])


func _north() -> void:
	## 0.25 : les deux plaines du nord. À l'ouest, on s'amuse : skatepark, piscine, montgolfière, cabane. À l'est, on accueille : le
	## restaurant, l'écurie et la réserve.
	var w: Dictionary = Jeu.monde
	if Monde.elargir(w) > 0:
		for l: Array in [["arbres", "arbre"], ["buissons", "buisson"], ["rochers", "rocher"], ["fleurs", "fleur"]]:
			for id: String in w[l[0]]:
				na.put(l[1], id)
	wm.build_grid()
	for q: Array in [["skatepark", -44.5, -30.0, 0.0, 0], ["piscine", -56.5, -23.0, 0.0, 0], ["montgolfiere", -46.0, -17.6, 0.0, 0], ["cabane", -57.5, -12.5, 0.0, 0],
			["reserve", 56.0, -28.0, 0.0, 0], ["ecurie", 42.0, -29.0, 0.0, 0], ["restaurant", 40.0, -17.5, 0.0, 0]]:
		if not w.batiments.has(q[0]):
			_build(q)
			wm.build_grid()


func _large() -> void:
	## 0.27 : les terres neuves. Une promenade pavée passe derrière la falaise, du skatepark à la réserve ; le long du chemin : un verger, le lac et son
	## sentier, un terrain de foot, un champ de fleurs entre deux moulins, une clairière, un coin de plage et un jardin de sable. Deux sentiers mènent
	## aux côtes, à l'est et à l'ouest.
	var w: Dictionary = Jeu.monde
	if w.has("large"):
		return
	Monde.etendre(w)
	for l: Array in [["arbres", "arbre"], ["buissons", "buisson"], ["rochers", "rocher"], ["fleurs", "fleur"]]:
		for id: String in w[l[0]]:
			if int(id.substr(1)) >= int(Db.ile.avant4[l[0]]) and not id.contains("n"):
				na.put(l[1], id)
	_lane([Vector2(-37.6, -45.0), Vector2(-42.2, -51.5), Vector2(-42.0, -60.5), Vector2(-36.5, -66.2), Vector2(-26.0, -66.4), Vector2(-19.8, -60.5), Vector2(-19.6, -50.4)], 7, 0.62)      # le tour du lac
	_lane([Vector2(-37.6, -45.0), Vector2(-45.0, -43.6), Vector2(-51.6, -40.6)], 0, 0.6)
	_lane([Vector2(28.0, -50.5), Vector2(29.6, -58.0), Vector2(28.0, -65.0)], 0, 0.6)
	_lane([Vector2(39.5, -46.5), Vector2(45.0, -51.0), Vector2(50.0, -55.4)], 0, 0.6)
	_lane([Vector2(13.3, -52.4), Vector2(13.3, -55.4)], 0, 0.6)
	_lane([Vector2(61.2, 2.6), Vector2(66.4, -3.4), Vector2(74.0, -9.6), Vector2(84.6, -12.0)], 0, 0.6)
	_lane([Vector2(-58.0, -8.6), Vector2(-66.0, -9.0), Vector2(-74.0, -11.0), Vector2(-84.6, -12.0)], 0, 0.6)
	# la promenade en dernier : ses pavés passent par-dessus les sentiers
	_lane([Vector2(-41.8, -25.6), Vector2(-36.5, -29.5), Vector2(-35.0, -37.5), Vector2(-37.6, -45.0), Vector2(-30.5, -49.4), Vector2(-20.0, -50.2), Vector2(-8.0, -50.0), Vector2(4.0, -52.0), Vector2(16.0, -52.5), Vector2(28.0, -50.5),
		Vector2(39.5, -46.5), Vector2(48.0, -40.0), Vector2(49.4, -32.0), Vector2(48.8, -24.0), Vector2(50.0, -19.0)], Voirie.PAVE, 0.95)
	wm.build_grid()
	# le verger : cinq allées de fruits
	_glade(Rect2(-68.5, -46.0, 17.0, 12.0))
	for i in 5:
		for j in 3:
			_grow(["pommier", "poirier", "oranger", "pecher", "citronnier"][i], -66.2 + i * 3.3, -36.4 - j * 3.5)
	for q: Array in [["arche_fleurie", -51.4, -40.4, 90.0, 0], ["brouette", -50.2, -37.6, 40.0, 0], ["caisse", -50.4, -43.0, 12.0, 0], ["caisse", -49.6, -43.8, 50.0, 0], ["ruche_bois", -66.0, -46.6, 20.0, 0], ["botte_foin", -62.0, -46.8, 10.0, 0], ["bain_oiseaux", -56.6, -46.6, 0.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 3.0)
	# le lac
	for q: Array in [["banc", -34.6, -47.0, 180.0, 0], ["banc", -27.0, -47.4, 180.0, 0], ["pergola", -30.8, -45.6, 180.0, 0], ["lanterne_pierre", -40.6, -48.4, 0.0, 0], ["lanterne_pierre", -21.4, -52.2, 0.0, 0], ["barque_fleurie", -21.8, -56.6, 20.0, 0], ["table_pique_nique", -45.4, -55.0, 0.0, 0],
			["nappe", -45.2, -58.6, 15.0, 0], ["parasol", -46.6, -58.0, 0.0, 1], ["hamac", -16.6, -55.6, 90.0, 0], ["telescope", -38.2, -68.4, 0.0, 0], ["banc", -31.0, -68.2, 0.0, 0], ["arbre_lanternes", -16.4, -63.6, 0.0, 0], ["fontaine_bambou", -43.6, -47.6, 60.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 3.0)
	# le terrain de foot
	_glade(Rect2(-14.5, -67.0, 14.5, 12.5))
	for q: Array in [["but_foot", -13.4, -60.6, 90.0, 0], ["but_foot", -1.2, -60.6, 270.0, 0], ["banc_touche", -7.3, -54.6, 180.0, 0], ["drapeau_motif", -13.6, -66.2, 0.0, 1], ["drapeau_motif", -1.0, -66.2, 0.0, 2], ["panier_basket", -7.3, -66.8, 0.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 2.5)
	# le champ de fleurs, une couleur par rang, entre deux moulins
	_glade(Rect2(4.0, -64.0, 19.0, 8.4))
	var kinds: Array = Db.fleurs.keys()
	for j in 7:
		for i in 15:
			var f := Monde.numero(w)
			w.fleurs[f] = {"t": kinds[j % kinds.size()], "c": (j * 2 + 1) % (Db.fleurs[kinds[j % kinds.size()]].couleurs as Array).size(), "x": snappedf(7.4 + i * 0.84, 0.01), "z": snappedf(-56.6 - j * 0.86, 0.01), "p": 1}
			na.put("fleur", f)
	for q: Array in [["moulin", 5.4, -59.0, 20.0, 0], ["moulin", 21.2, -60.2, 340.0, 1], ["epouvantail", 13.3, -63.2, 0.0, 0], ["charrette", 21.6, -56.4, 60.0, 0], ["puits", 5.0, -55.8, 0.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 2.5)
	# la clairière, au milieu des sapins
	for q: Array in [["feu", 51.6, -58.4, 0.0, 0], ["rondin", 50.0, -58.6, 90.0, 0], ["rondin", 53.2, -58.2, 270.0, 0], ["rondin", 51.6, -60.0, 0.0, 0], ["tente_camping", 55.8, -60.8, 330.0, 0], ["champignon_geant", 45.4, -58.6, 0.0, 1], ["table_souche", 46.6, -55.4, 0.0, 0],
			["tabouret_souche", 45.8, -55.0, 0.0, 0], ["tabouret_souche", 47.5, -55.8, 0.0, 0], ["cabane_livres", 53.4, -54.6, 200.0, 0], ["totem", 47.6, -61.6, 20.0, 0], ["reserve_buches", 57.2, -56.2, 300.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 4.0)
	# la plage du nord
	for q: Array in [["chaise_longue", 23.6, -68.0, 180.0, 0], ["parasol", 25.0, -67.6, 0.0, 0], ["chaise_longue", 26.4, -68.0, 180.0, 1], ["voile_ombrage", 31.4, -67.6, 180.0, 0], ["cabine_plage", 34.8, -66.6, 180.0, 0], ["cabine_plage", 36.3, -66.5, 180.0, 1], ["chateau_sable", 28.6, -69.4, 0.0, 0],
			["phare", 20.6, -68.4, 180.0, 0], ["ancre", 18.6, -67.4, 20.0, 0], ["barbecue", 33.2, -63.6, 180.0, 0], ["girouette_macareux", 38.8, -67.6, 0.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 4.0)
	# le jardin de sable, au nord-est
	for q: Array in [["jardin_sable", 64.6, -44.0, 0.0, 0], ["lanterne_pierre", 62.8, -45.2, 0.0, 0], ["lanterne_pierre", 66.6, -42.6, 0.0, 0], ["fontaine_bambou", 61.6, -42.6, 30.0, 0], ["bassin", 68.6, -44.8, 0.0, 0], ["rocher_moussu", 66.4, -46.2, 20.0, 0], ["banc", 64.6, -41.0, 180.0, 0], ["buis_boules", 70.6, -42.6, 0.0, 0], ["statue_lune", 59.8, -45.0, 20.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 4.0)
	for k in 6:
		_try_put("cloture_bambou", 62.0 + k * float(Db.items["cloture_bambou"].taille[0]), -47.6, 0.0, 0, 0.5)
	# les deux côtes
	for q: Array in [["telescope", 86.4, -14.2, 90.0, 0], ["banc", 86.0, -10.2, 90.0, 0], ["table_pique_nique", 79.0, -14.6, 0.0, 0], ["parasol", 80.8, -15.4, 0.0, 2], ["velo_fleuri", 76.4, -7.6, 60.0, 0], ["rose_vents", 84.0, -17.6, 0.0, 0],
			["buis_lapin", -76.6, -14.0, 0.0, 0], ["buis_boules", -78.8, -14.6, 0.0, 0], ["buis_spirale", -81.0, -14.6, 0.0, 0], ["buis_lapin", -83.0, -14.0, 0.0, 0], ["statue_renard", -79.8, -17.4, 0.0, 0], ["banc", -86.0, -10.2, 270.0, 0], ["bain_oiseaux", -76.0, -8.0, 0.0, 0]]:
		_put(q[0], q[1], q[2], q[3], q[4], 3.0)
	for k in 6:
		_try_put("haie", -82.4 + k * float(Db.items["haie"].taille[0]), -19.6, 0.0, 0, 0.5)
	# des lampadaires tout le long
	for p: Vector2 in [Vector2(-33.4, -34.0), Vector2(-39.2, -42.0), Vector2(-24.0, -48.0), Vector2(-13.0, -48.2), Vector2(-1.0, -49.0), Vector2(9.0, -50.4), Vector2(21.0, -50.2), Vector2(33.0, -46.8), Vector2(43.4, -41.6), Vector2(51.4, -35.0), Vector2(51.0, -26.0), Vector2(70.0, -4.6), Vector2(81.0, -9.8), Vector2(-62.0, -7.0), Vector2(-71.0, -8.6), Vector2(-80.6, -10.0)]:
		_put("lampadaire", p.x, p.y, 0.0, 0, 2.5)
	wm.build_grid()
	print("TERRES NEUVES poses=%d arbres=%d fleurs=%d chemins=%d" % [w.poses.size(), w.arbres.size(), w.fleurs.size(), w.chemins.size()])


func _lane(points: Array, style: int, half: float) -> void:
	## Un chemin qui ondule d'un point à l'autre ; ce qui poussait dessus, ou juste au bord, s'en va.
	for i in points.size() - 1:
		var a: Vector2 = points[maxi(i - 1, 0)]
		var b: Vector2 = points[i]
		var c: Vector2 = points[i + 1]
		var d: Vector2 = points[mini(i + 2, points.size() - 1)]
		var n := ceili(b.distance_to(c) / 0.3)
		for s in n + 1:
			var p := b.cubic_interpolate(c, a, d, float(s) / n)
			te.paint(p, style, half)
			_sweep(p, half + 0.25)
			_uproot(func(q: Vector2, wide: float) -> bool: return q.distance_to(p) < half + wide)


func _glade(r: Rect2) -> void:
	## Une place nette : ni arbre, ni buisson, ni rocher, ni fleur sauvage.
	_uproot(func(q: Vector2, wide: float) -> bool: return r.grow(wide * 0.6).has_point(q))
	for id: String in Jeu.monde.fleurs.keys():
		if r.has_point(Vector2(Jeu.monde.fleurs[id].x, Jeu.monde.fleurs[id].z)):
			na.take_away("fleur", id)
			Jeu.monde.fleurs.erase(id)


func _uproot(there: Callable) -> void:
	for l: Array in [["arbres", "arbre", 0.9], ["buissons", "buisson", 0.7], ["rochers", "rocher", 0.7]]:
		for id: String in Jeu.monde[l[0]].keys():
			if there.call(Vector2(Jeu.monde[l[0]][id].x, Jeu.monde[l[0]][id].z), l[2]):
				na.take_away(l[1], id)
				Jeu.monde[l[0]].erase(id)


func _grow(kind: String, x: float, z: float) -> void:
	var id := Monde.numero(Jeu.monde)
	Jeu.monde.arbres[id] = {"t": kind, "x": snappedf(x, 0.01), "z": snappedf(z, 0.01), "r": float(rng.randi_range(0, 359)), "s": snappedf(rng.randf_range(0.92, 1.06), 0.01), "j": 1}
	na.put("arbre", id)


## des endroits dégagés où un nouvel objet trouve toujours sa place : la prairie de l'est, celle de l'ouest, la plage, les abords des boutiques
const PRES := [Vector2(64.0, -18.0), Vector2(-64.0, -30.0), Vector2(50.0, -14.0), Vector2(56.0, 14.0), Vector2(-46.0, 14.0), Vector2(20.0, 30.0), Vector2(47.0, 12.0), Vector2(-54.0, 12.0), Vector2(8.0, 30.0), Vector2(34.0, 24.0), Vector2(-20.0, 30.0)]


func _newcomers() -> void:
	## Tout objet d'extérieur que l'île n'a pas encore est posé tout seul : d'abord à l'endroit choisi pour lui, sinon dans un pré.
	var w: Dictionary = Jeu.monde
	if not w.poses.values().any(func(o: Dictionary) -> bool: return o.i == "lanterne_abysse"):
		# devant le port : ce que l'on fabrique avec les trésors des abysses
		_corner_of("lanterne_abysse", Vector2(-6.0, 32.0), [["lanterne_abysse", 0.0, 0.0, 0], ["statue_hippocampe", -1.7, 0.3, 0], ["statue_hippocampe", 1.7, 0.3, 0, 1]])
	# 0.25 : le coin du Volcan, le coin du Grand Froid, un passage secret avec son bouton, et le banc de touche près du but
	_corner_of("statue_salamandre", Vector2(64.0, -16.0), [["statue_salamandre", 0.0, 0.0, 0], ["torche_volcan", -1.7, 0.3, 0], ["torche_volcan", 1.7, 0.3, 0], ["cheminee_volcan", -3.5, 0.9, 25], ["table_obsidienne", 0.0, 2.9, 0], ["fauteuil_basalte", -1.7, 2.9, 90],
		["fauteuil_basalte", 1.7, 2.9, 270], ["relique_salamandre", 3.2, 1.1, 0]])
	_corner_of("igloo_jardin", Vector2(58.0, -14.0), [["igloo_jardin", 0.0, 0.0, 0], ["bonhomme_eternel", -2.6, 1.0, 20], ["table_banquise", 3.1, 1.2, 0], ["fauteuil_traineau", 3.1, 2.9, 180], ["relique_cloche", -2.5, 3.0, 0]])
	_corner_of("grand_portail", Vector2(50.0, -12.0), [["grand_portail", 0.0, 0.0, 0], ["haie_secrete", -2.1, 0.0, 0], ["haie_secrete", 2.1, 0.0, 0], ["gros_bouton", 1.9, 1.3, 0]])
	_corner_of("banc_touche", Vector2(32.0, 14.0), [["banc_touche", 0.0, 0.0, 0]])
	# 0.26 : l'arche de haie, et la cloche du labyrinthe au bout ; le petit char de la parade
	_corner_of("arche_haie", Vector2(-56.0, 10.0), [["arche_haie", 0.0, 1.6, 0], ["cloche_labyrinthe", 0.0, -1.4, 0], ["buis_spirale", -1.9, 1.6, 0], ["buis_spirale", 1.9, 1.6, 0], ["buis_boules", -1.7, -1.6, 0], ["buis_boules", 1.7, -1.6, 0]])
	_corner_of("char_parade", Vector2(34.0, 22.0), [["char_parade", 0.0, 0.0, 25]])
	for id: String in Vitrine.outdoors():
		if w.poses.values().any(func(o: Dictionary) -> bool: return o.i == id):
			continue
		for p: Vector2 in PRES:
			if _try_put(id, p.x, p.y, 0.0, 0, 7.0) or _try_put(id, p.x, p.y, 90.0, 0, 7.0):
				print("NOUVEAU ", id, " ", p)
				break
	print("SUITE batiments=%d poses=%d, sans place : %s" % [w.batiments.size(), w.poses.size(), Vitrine.outdoors().filter(func(id: String) -> bool: return not w.poses.values().any(func(o: Dictionary) -> bool: return o.i == id))])


func _corner_of(first: String, around: Vector2, items: Array) -> void:
	## Des objets qui vont ensemble : on cherche, au plus près, l'endroit où ils tiennent tous sans se serrer, et l'on peut en faire le tour.
	var w: Dictionary = Jeu.monde
	if w.poses.values().any(func(o: Dictionary) -> bool: return o.i == first):
		return
	for ring in 40:
		for k in (1 if ring == 0 else 16):
			for turn: float in [0.0, 45.0, 315.0, 90.0, 270.0, 180.0]:
				var c := around + Vector2.from_angle(k * TAU / 16.0) * ring * 0.5
				var spots := items.map(func(i: Array) -> Vector2: return Batiments.local2(c, deg_to_rad(turn), i[1], i[2]))
				var fine := true
				for n in items.size():
					var p: Vector2 = spots[n]
					var wide: float = Poses.half_of(Db.items[items[n][0]]).length()
					if _in_field(p) or po.check(items[n][0], p.x, p.y, fposmod(turn + float(items[n][3]), 360.0)) != "" or D.zone(p.x, p.y) != IslandData.Zone.HERBE or wm.touches(p, wide + 0.45):
						fine = false
						break
				if not fine:
					continue
				for n in items.size():
					_sweep(spots[n], 0.6)
					var id := Monde.poser(w.poses, w, items[n][0], spots[n].x, spots[n].y, fposmod(turn + float(items[n][3]), 360.0), int(items[n][4]) if items[n].size() > 4 else 0)
					po.put(id)
				wm.build_grid()
				print("COIN ", first, " ", c, " ", turn)
				return
	print("SANS COIN ", first)


func _set_down(b: String, spots: Array) -> void:
	## Un bâtiment à terre, à la première place libre qui a de l'espace devant sa porte.
	var w: Dictionary = Jeu.monde
	if w.batiments.has(b):
		return
	for p: Vector2 in spots:
		for r: float in [0.0, 45.0, 315.0, 90.0, 270.0]:
			var c := ba.suggest(b, p, r)
			var d := Batiments.local2(c, deg_to_rad(r), 0.0, Batiments.half_of(b).y + 2.6)
			if ba.check(b, c.x, c.y, r) == "" and c.distance_to(p) < 14.0 and not wm.touches(d, 1.2) and D.is_ground(d.x, d.y):
				w.batiments[b] = {"b": b, "x": c.x, "z": c.y, "r": r, "v": 0, "j": 0}
				ba.put(b)
				for f: String in w.fleurs.keys():        # comme en jeu : ce qui poussait dessous, ou collé au mur, s'en va
					if Vector2(w.fleurs[f].x, w.fleurs[f].z).distance_to(c) < Batiments.half_of(b).length() + 0.3:
						w.fleurs.erase(f)
				_reserve()
				print("%s posé en %s, tourné de %d" % [b, c, int(r)])
				return
	print("ECHEC ", b)


func _float_out(b: String, around: Vector2) -> void:
	## Un ouvrage sur l'eau, à la bonne place la plus proche de cet endroit, comme la mairie la propose.
	var w: Dictionary = Jeu.monde
	if w.batiments.has(b):
		return
	var o := ba.suggest_sea(b, around)
	if o.is_empty():
		print("ECHEC ", b)
		return
	var foot: Vector2 = ba.gangway(b, Vector2(o.x, o.z), deg_to_rad(o.r)).bout
	w.batiments[b] = {"b": b, "x": o.x, "z": o.z, "r": o.r, "v": 0, "j": 0, "g": [snappedf(foot.x, 0.1), snappedf(foot.y, 0.1)]}
	ba.put(b)
	_reserve()
	print("%s posé en %s, au pied : %s" % [b, Vector2(o.x, o.z), foot])
