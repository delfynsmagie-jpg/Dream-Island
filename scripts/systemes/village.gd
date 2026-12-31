class_name Village
extends RefCounted
## Les magasins et lieux publics existent dès le premier matin : on ne les construit pas, on les découvre.
## Sur une île neuve, leur place vient de data/village.json (tools/dev/batir_village.gd). Une partie commencée avant la
## 0.8.1 reçoit ceux qui lui manquent, au plus près de cette place, sans toucher à ce que le joueur a posé ou bâti.

## bâtiment -> [x, z, angle] voulus
const PLACES := {
	"mairie": [-2.5, -2.75, 0.0], "jardinerie": [-16.4, 8.7, 0.0], "boutique": [-4.4, 8.7, 0.0], "couture": [-16.6, 18.8, 0.0], "cafe": [-4.4, 18.8, 0.0],
	"port": [Places.HUT.x, Places.HUT.y, 270.0], "atelier": [-27.4, 0.0, 22.5], "salle_fetes": [28.6, 0.0, 0.0], "loisirs": [36.9, 0.0, 0.0], "garage": [45.0, -2.2, 0.0],
	"kiosque": [44.0, 6.0, 0.0], "musee": [25.6, 12.2, 0.0], "bibliotheque": [34.6, 12.9, 0.0], "gare": [14.0, -28.6, 0.0],
	"grand_port": [-31.6, 32.1, 0.0], "grotte": [-13.5, -13.1, 0.0], "pension": [-28.2, 12.4, 0.0],
	"galerie": [17.2, -3.4, 0.0],
}
const A_L_EAU := ["port", "grand_port"]      ## les deux ports sont bâtis sur l'eau : leur place ne se discute pas
const PLAN := 2                      ## numéro du plan du village ; « 1 » dans une partie commencée avant les rues, « 0 » : à ranger
const EN_PLACE := ["kiosque"]        ## celui-là est au milieu de sa place, sur les pavés
const VERT := {"arbres": 0.8, "buissons": 0.55, "rochers": 0.55, "fleurs": 0.1}      ## verdure et place qu'elle prend


static func missing(w: Dictionary) -> Array:
	var have := {}
	for id: String in w.batiments:
		have[w.batiments[id].b] = true
	return PLACES.keys().filter(func(b: String) -> bool: return not have.has(b))


static func in_the_way(w: Dictionary, b: String, c: Vector2, r: float) -> Array:
	## Verdure sous le bâtiment et devant sa porte : [[liste, numéro], …].
	var out := []
	var hf := Batiments.half_of(b) + Vector2(0.45, 0.45)
	var yaw := deg_to_rad(r)
	var s := Batiments.threshold_of(b)
	var d := Batiments.local2(c, yaw, s.x, s.y)
	for l: String in VERT:
		for id: String in w[l]:
			var o: Dictionary = w[l][id]
			var p := Vector2(o.x, o.z)
			if p.distance_squared_to(c) > 60.0:
				continue
			var q := (p - c).rotated(yaw)
			if absf(q.x) < hf.x + VERT[l] and absf(q.y) < hf.y + VERT[l] or p.distance_to(d) < 1.3 + VERT[l]:
				out.append([l, id])
	return out


static func on_path(D: IslandData, b: String, c: Vector2, r: float) -> bool:
	## Un magasin borde le chemin, il ne le barre pas.
	if b in EN_PLACE and c.distance_to(Vector2(PLACES[b][0], PLACES[b][1])) < 0.6:
		return false
	var hf := Batiments.half_of(b)
	for i in 5:
		for j in 5:
			var q := Batiments.local2(c, deg_to_rad(r), hf.x * (i - 2) * 0.5, hf.y * (j - 2) * 0.5)
			if D.zone(q.x, q.y) == IslandData.Zone.CHEMIN:
				return true
	return false


static func ranger(main: Main) -> int:
	## Une partie commencée avant les rues reçoit le nouveau plan : rues, places, magasins alignés, réverbères. Tout ce que le
	## joueur a posé, planté, cultivé, peint ou modelé reste où c'est, et les maisons aussi : rues et magasins s'arrangent autour.
	## Au moindre lieu devenu inaccessible, rien n'est changé. Rend le nombre de magasins déplacés, -1 si l'on a renoncé.
	var w: Dictionary = Jeu.state.world
	var V: Dictionary = Db.village
	var before := w.duplicate(true)
	var stock := Jeu.state.reserve.duplicate(true) as Dictionary
	var D := main.world.data
	var te := main.terrain
	# l'ancien plan s'efface, là où personne n'y a touché
	for k: String in Db.village_avant.chemins:
		if int(w.chemins.get(k, -1)) == int(Db.village_avant.chemins[k]):
			te.set_cell(k, -1)
	for k: String in w.chemins.keys():
		if int(w.chemins[k]) >= Voirie.AUTO:
			te.set_cell(k, -1)
	# les magasins se lèvent
	var old := {}
	for id: String in w.batiments.keys():
		if PLACES.has(w.batiments[id].b):
			old[id] = w.batiments[id]
			main.batiments.take_away(id)
			w.batiments.erase(id)
	# le mobilier d'origine aussi
	for id: String in w.poses.keys():
		var o: Dictionary = w.poses[id]
		if o.has("fixe") and o.i in ["lampadaire", "banc"] and float(o.z) > -12.0:
			main.outside.take_away(id)
			w.poses.erase(id)
	# les rues d'abord : elles contournent ce que le joueur a mis là
	for k: String in V.chemins:
		var v := int(V.chemins[k])
		var c := te._ij(k)
		var p := te.pos_of(c)
		if v >= Voirie.AUTO or w.chemins.has(k) or not te.can_pave(c) or main.garden.covers(p.x, p.y) or main.batiments.covers(p.x, p.y, 0.3) or mine(main, p):
			continue
		te.set_cell(k, v)
	te.repaint_all()
	_clear(main, w)
	# chaque magasin à sa place, ou au plus près
	var moved := 0
	for id: String in PLACES:
		var was: Array = old.keys().filter(func(k: String) -> bool: return old[k].b == id)
		if was.is_empty():
			continue
		var o: Dictionary = old[was[0]]
		if not _place(main, w, id):
			w.batiments[was[0]] = o
			main.batiments.put(was[0])
			continue
		var now: Dictionary = w.batiments[id]
		now["v"] = int(o.get("v", 0))
		main.batiments.refresh(id)
		if Vector2(now.x, now.z).distance_to(Vector2(o.x, o.z)) > 0.5:
			moved += 1
	main.walk.build_grid()
	Voirie.refresh(main, w)
	_clear(main, w)
	main.outside.reserved = main.batiments.reserved()
	for m: Array in V.mobilier:
		if main.outside.check(m[0], m[1], m[2], m[3]) == "":
			var id := Monde.poser(w.poses, w, m[0], m[1], m[2], m[3], int(m[4]))
			w.poses[id]["fixe"] = 1
			main.outside.put(id)
	main.walk.build_grid()
	w["plan"] = PLAN
	if main.chantier.blocked_place() != "" or missing(w) != missing(before):
		before["plan"] = PLAN
		before["a_faire"] = "relier"     # à défaut, chaque porte reçoit au moins son allée
		Jeu.state.world = before
		Jeu.state.reserve = stock
		return -1
	return moved


static func common(w: Dictionary) -> Dictionary:
	## Les meubles du village posés en ce moment : objet -> nombre.
	var out := {}
	for o: Dictionary in w.poses.values():
		if o.has("fixe"):
			out[o.i] = int(out.get(o.i, 0)) + 1
	return out


static func count_common(w: Dictionary) -> void:
	## Retient combien le village en possède. Le joueur les déplace et les range comme il veut, mais ils ne sont pas à vendre.
	var had: Dictionary = w.get_or_add("commun", {})
	var now := common(w)
	for item: String in now:
		had[item] = maxi(int(had.get(item, 0)), int(now[item]))


static func lent(w: Dictionary, item: String) -> int:
	## Ceux qui attendent dans la réserve qu'on leur trouve une place.
	var n := int((w.get("commun", {}) as Dictionary).get(item, 0))
	return maxi(0, n - int(common(w).get(item, 0))) if n > 0 else 0


static func astray() -> bool:
	## Un magasin au moins est loin de la place que le plan lui donne.
	var w: Dictionary = Jeu.state.world
	for o: Dictionary in w.batiments.values():
		var at: Array = Db.village.batiments.get(o.b, [])
		if not at.is_empty() and Vector2(o.x, o.z).distance_to(Vector2(at[0], at[1])) > 2.5:
			return true
	return false


static func relier(main: Main) -> void:
	## Personne ne bouge : chaque porte reçoit seulement son allée jusqu'à la rue la plus proche.
	main.walk.build_grid()
	Voirie.refresh(main, Jeu.state.world)
	_clear(main, Jeu.state.world)
	Jeu.state.world["plan"] = PLAN


static func mine(main: Main, p: Vector2) -> bool:
	## Le joueur a-t-il posé quelque chose ici, ou planté un arbre ?
	var w: Dictionary = Jeu.state.world
	for id: String in w.poses:
		var o: Dictionary = w.poses[id]
		var at := Vector2(o.x, o.z)
		if at.distance_squared_to(p) > 16.0 or Db.items[o.i].get("plat", false):
			continue
		var q := (p - at).rotated(deg_to_rad(float(o.r))).abs() - Poses.half_of(Db.items[o.i])
		if maxf(q.x, q.y) < 0.35:
			return true
	for l: String in ["arbres", "buissons", "fleurs"]:
		for id: String in w[l]:
			if (id.contains("n") or w[l][id].has("p")) and Vector2(w[l][id].x, w[l][id].z).distance_to(p) < (0.4 if l == "fleurs" else 0.75):
				return true
	return false


static func _clear(main: Main, w: Dictionary) -> void:
	## Ce qui poussait à l'état sauvage sur une rue rejoint la réserve : rien n'est perdu.
	var D := main.world.data
	for l: String in VERT:
		for id: String in w[l].keys():
			var t: Dictionary = w[l][id]
			if id.contains("n") or t.has("p"):
				continue
			var kind := Chantier._kind_of_list(l)
			var r := maxf(0.12, Nature.radius_of(kind, t)) * 0.8
			if D.height(t.x, t.z) <= 0.1:
				continue
			if _in_front(w, Vector2(t.x, t.z)) or [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)].any(func(q: Vector2) -> bool: return D.zone(t.x + q.x, t.z + q.y) == IslandData.Zone.CHEMIN):
				Jeu.add_stock(Chantier.item_of(kind, t), 1)
				main.nature.take_away(kind, id)
				w[l].erase(id)


static func _in_front(w: Dictionary, p: Vector2) -> bool:
	## La pension et la Galerie gardent leur façade dégagée : pas d'arbre sauvage devant la porte.
	for o: Dictionary in w.batiments.values():
		if o.b in ["pension", "galerie"]:
			var l := (p - Vector2(o.x, o.z)).rotated(deg_to_rad(float(o.r)))
			if absf(l.x) < 4.4 and l.y > 0.0 and l.y < Batiments.half_of(o.b).y + 5.2:
				return true
	return false


static func complete(main: Main) -> int:
	## Pose les magasins qui manquent et y installe leur commerçant. Rend le nombre de bâtiments ajoutés.
	var w: Dictionary = Jeu.state.world
	var n := 0
	for o: Dictionary in w.batiments.values():
		if PLACES.has(o.b):                  # un magasin encore en chantier dans une ancienne partie ouvre tout de suite
			o["j"] = 0
			o.erase("fin")
			o.erase("dur")
	for b: String in missing(w):
		if _place(main, w, b):
			n += 1
		else:
			push_warning("Aucune place libre pour : " + b)
	for who: String in ["aubin"] + Habitants.order():
		var b: String = Db.habitants[who].lieu
		if Habitants.state(who) != "installe" and w.batiments.values().any(func(o: Dictionary) -> bool: return o.b == b):
			Jeu.state.habitants[who] = {"etat": "installe", "jour": Clock.today()}
	return n


static func cave(main: Main) -> bool:
	## 0.13 : l'entrée de la grotte se montre au pied de la falaise, ou au plus près si la place est prise. Une île créative la
	## garde dans son catalogue : le joueur la pose où il veut.
	var w: Dictionary = Jeu.state.world
	if w.batiments.values().any(func(o: Dictionary) -> bool: return o.b == "grotte") or not _place(main, w, "grotte"):
		return false
	main.walk.build_grid()
	if Voirie.wanted():
		Voirie.refresh(main, w)
		_clear(main, w)
	return true


static func lodge(main: Main) -> Array:
	## 0.22 : les marchands ont une pension où rentrer le soir, et Opaline ouvre sa Galerie. Chacune se pose à sa place, ou au plus près
	## si elle est prise. Rend celles qui viennent d'arriver dans une partie déjà commencée.
	var w: Dictionary = Jeu.state.world
	var out := []
	if missing(w).size() <= 4:
		for b: String in ["pension", "galerie"]:
			if not w.batiments.values().any(func(o: Dictionary) -> bool: return o.b == b) and _place(main, w, b):
				out.append(b)
	if out.is_empty():
		return out
	main.walk.build_grid()
	if Voirie.wanted():
		Voirie.refresh(main, w)
		_clear(main, w)
	return out


static func follow_coast(main: Main) -> Array:
	## 0.25 : l'île a grandi au nord. L'aéroport ou le quai qui se retrouverait au sec suit la côte, et son allée va jusqu'à lui.
	## Rend ceux qui ont bougé.
	var w: Dictionary = Jeu.state.world
	var all := main.batiments.refloat()
	if all.is_empty():
		return []
	main.walk.build_grid()
	if Voirie.wanted():
		for m: Array in all:
			Voirie.erase(main.terrain, w, m[1])
		main.terrain.repaint_all()
		Voirie.refresh(main, w)
		_clear(main, w)
	return all.filter(func(m: Array) -> bool: return m[2]).map(func(m: Array) -> String: return m[0])


static func harbours(main: Main) -> int:
	## 0.10 : le grand quai et son paquebot arrivent sur la plage, et la maison du port vient se coller à l'eau. Une partie déjà
	## commencée garde tout : ce qui se trouvait juste là rejoint la réserve. Rend le nombre d'objets rangés.
	var w: Dictionary = Jeu.state.world
	if w.has("ports"):
		return 0
	w["ports"] = 1
	var n := _make_room(main, w)
	var doors := []
	for b: String in A_L_EAU:
		var v := 0
		var was := main.batiments.find(b)
		if b == "port" and Jeu.creative():
			continue                         # sur une île créative, le joueur a posé le sien où il voulait
		if was != "":
			var o: Dictionary = w.batiments[was]
			if Vector2(o.x, o.z).distance_to(Vector2(PLACES[b][0], PLACES[b][1])) < 0.1:
				continue
			doors.append(Voirie.door_of(o))
			v = int(o.get("v", 0))
			main.batiments.take_away(was)
			w.batiments.erase(was)
		_place(main, w, b)
		if v > 0:
			w.batiments[b]["v"] = v
			main.batiments.refresh(b)
	if Voirie.wanted():
		main.walk.build_grid()
		for d: Vector2 in doors:
			Voirie.erase(main.terrain, w, d)
		# la rue de la plage continue jusqu'à l'escalier du grand quai, là où la place est libre
		if int(w.get("plan", 0)) >= PLAN:
			for k: String in Db.village.chemins:
				var c := main.terrain._ij(k)
				var p := main.terrain.pos_of(c)
				var on := int(Db.village.chemins[k])
				if p.x < -25.8 or p.x > -20.0 or p.y < 21.5 or p.y > 28.0 or on >= Voirie.AUTO or w.chemins.has(k) or not main.terrain.can_pave(c) or main.garden.covers(p.x, p.y) or main.batiments.covers(p.x, p.y, 0.3) or mine(main, p):
					continue
				main.terrain.set_cell(k, on)
		main.terrain.repaint_all()
		Voirie.refresh(main, w)
		_clear(main, w)
	return n


static func _make_room(main: Main, w: Dictionary) -> int:
	## Libère la place des deux ports. Rien n'est perdu : meubles, plantes et rochers vont dans la réserve, une maison se pose
	## un peu plus loin. Rend le nombre d'objets que le joueur avait mis là.
	var n := 0
	var inside := func(x: float, z: float, r: float) -> bool:
		return Places.ROOM.any(func(q: Rect2) -> bool: return q.grow(r).has_point(Vector2(x, z)))
	for l: String in VERT:
		var kind := Chantier._kind_of_list(l)
		for id: String in w[l].keys():
			var t: Dictionary = w[l][id]
			if inside.call(t.x, t.z, 0.3):
				Jeu.add_stock(Chantier.item_of(kind, t), 1)
				main.nature.take_away(kind, id)
				w[l].erase(id)
				n += int(id.contains("n") or t.has("p"))
	for id: String in w.poses.keys():
		var o: Dictionary = w.poses[id]
		if Potager.is_plot(o.i) or not inside.call(o.x, o.z, Poses.half_of(Db.items[o.i]).length() * 0.8):
			continue
		main.outside.take_away(id)
		w.poses.erase(id)
		if not o.has("fixe"):
			Jeu.add_stock(o.i, 1)
			n += 1
	for id: String in w.batiments.keys():
		var o: Dictionary = w.batiments[id]
		var hf := Batiments.half_of(o.b)
		if o.b in A_L_EAU or not inside.call(o.x, o.z, maxf(hf.x, hf.y)):
			continue
		main.batiments.take_away(id)
		w.batiments.erase(id)
		var to := main.batiments.suggest(o.b, Vector2(o.x, o.z - 5.0), o.r)
		o.x = to.x
		o.z = to.y
		w.batiments[id] = o
		main.batiments.put(id)
	return n


static func _place(main: Main, w: Dictionary, b: String) -> bool:
	if b in A_L_EAU:
		w.batiments[b] = {"b": b, "x": PLACES[b][0], "z": PLACES[b][1], "r": PLACES[b][2], "v": 0, "j": 0}
		main.batiments.put(b)
		return true
	var at: Array = Db.village.batiments.get(b, PLACES[b])
	var ba := main.batiments
	for ring in 46:
		for k in (1 if ring == 0 else mini(10 + ring, 28)):
			var c := (Vector2(at[0], at[1]) + Vector2.from_angle(k * TAU / float(mini(10 + ring, 28))) * ring * 0.8).snapped(Vector2.ONE * Chantier.GRID_OUT)
			for turn: float in [0.0, 22.5, -22.5]:
				var r := fposmod(float(at[2]) + turn, 360.0)
				if on_path(main.world.data, b, c, r):
					continue
				var gone := in_the_way(w, b, c, r)
				if gone.size() > 7 or gone.any(func(g: Array) -> bool: return String(g[1]).contains("n")):
					continue                     # trop de verdure, ou une plante mise là par le joueur
				var kept := []
				for g: Array in gone:
					kept.append(w[g[0]][g[1]])
					main.nature.take_away(Chantier._kind_of_list(g[0]), g[1])
				if ba.check(b, c.x, c.y, r) != "" or main.garden.covers(c.x, c.y):
					for i in gone.size():
						main.nature.put(Chantier._kind_of_list(gone[i][0]), gone[i][1])
					continue
				for i in gone.size():
					# rien n'est perdu : ce qui poussait là rejoint la réserve
					Jeu.add_stock(Chantier.item_of(Chantier._kind_of_list(gone[i][0]), kept[i]), 1)
					w[gone[i][0]].erase(gone[i][1])
				w.batiments[b] = {"b": b, "x": snappedf(c.x, 0.01), "z": snappedf(c.y, 0.01), "r": r, "v": 0, "j": 0}
				ba.put(b)
				return true
	return false
