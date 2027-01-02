class_name Voirie
extends RefCounted
## Les rues de l'île. Une règle, toujours vraie : on va de la place du village à la porte de chaque bâtiment sans quitter un
## chemin ou un pont. Quand un bâtiment est posé ou déplacé, son allée se trace toute seule jusqu'à la rue la plus proche,
## en contournant ce qui la gêne, et l'ancienne s'efface. « main » : le jeu, ou l'outil qui dessine le village.

const AUTO := 16                     ## ajouté au style d'un point tracé par le jeu : ce n'est pas l'œuvre du joueur, il suit son bâtiment
const PAVE := 1                      ## pavés ronds
const HALF := 0.80                   ## demi-largeur d'une allée
const ROOT := Vector2(-9.0, 2.4)     ## croisée des chemins, au milieu de la place
const DOOR := 1.0                    ## à cette distance d'une porte, le chemin y arrive


static func style(v: int) -> int:
	return v - AUTO if v >= AUTO else v


static func own(w: Dictionary) -> int:
	## Points de chemin peints par le joueur : ni les rues du village, ni les allées tracées par le jeu.
	var now: Dictionary = Db.village.chemins
	var old: Dictionary = Db.village_avant.chemins
	var n := 0
	for k: String in w.chemins:
		var v := int(w.chemins[k])
		if v < AUTO and v != Terrain.ERASER and int(now.get(k, -1)) != v and int(old.get(k, -1)) != v:
			n += 1
	return n


static func wanted() -> bool:
	## Sur une île créative, tout se trace à la main. Ailleurs, un réglage permet de s'en passer.
	return Settings.get_v("allees") and not Jeu.creative()


# --- réseau ---------------------------------------------------------------------------------------------------------------------

static func network(D: IslandData, w: Dictionary, root := ROOT) -> PackedByteArray:
	## 1 pour chaque point de chemin relié à la place, en passant les ponts. Tableau vide s'il n'y a aucun chemin.
	var seen := PackedByteArray()
	seen.resize(D.n * D.n)
	var first := _nearest(D, root, 24.0)
	if first < 0:
		return PackedByteArray()
	seen[first] = 1
	_follow(D, seen, PackedInt32Array([first]), _bridges(D, w))
	return seen


static func _join(D: IslandData, w: Dictionary, seen: PackedByteArray, keys: Array) -> void:
	## Une allée vient d'être tracée : le réseau s'agrandit d'elle, et de tout ce qu'elle relie. Inutile de tout suivre depuis la place.
	var n := D.n
	var todo := PackedInt32Array()
	for key: String in keys:
		var k := int(key.get_slice(",", 1)) * n + int(key.get_slice(",", 0))
		if seen[k] == 1 or D.zones[k] != IslandData.Zone.CHEMIN:
			continue
		for o: int in [1, -1, n, -n, n + 1, n - 1, 1 - n, -1 - n]:
			if seen[k + o] == 1:
				seen[k] = 1
				todo.append(k)
				break
	_follow(D, seen, todo, _bridges(D, w))


static func _follow(D: IslandData, seen: PackedByteArray, todo: PackedInt32Array, bridges: Array) -> void:
	## Suit les chemins de proche en proche, diagonales comprises, depuis ces points déjà marqués, et passe les ponts.
	## On avance par rangées entières : chaque point n'est lu que deux ou trois fois, au lieu de huit.
	var n := D.n
	var zones := D.zones
	while not todo.is_empty():
		while not todo.is_empty():
			var a := todo[todo.size() - 1]
			todo.remove_at(todo.size() - 1)
			var b := a
			while a > 0 and seen[a - 1] == 0 and zones[a - 1] == IslandData.Zone.CHEMIN:
				a -= 1
				seen[a] = 1
			while b < seen.size() - 1 and seen[b + 1] == 0 and zones[b + 1] == IslandData.Zone.CHEMIN:
				b += 1
				seen[b] = 1
			for o: int in [-n, n]:
				var on := false                # au milieu d'une rangée déjà notée : elle s'étendra toute seule
				for q in range(maxi(a + o - 1, 0), mini(b + o + 2, seen.size())):
					if seen[q] == 1 or zones[q] != IslandData.Zone.CHEMIN:
						on = false
					elif not on:
						on = true
						seen[q] = 1
						todo.append(q)
		for i in range(bridges.size() - 1, -1, -1):
			for side in 2:
				if not near(D, seen, bridges[i][side], 2.6):
					continue
				for q in _around(D, bridges[i][1 - side], 2.6):
					if seen[q] == 0 and D.zones[q] == IslandData.Zone.CHEMIN:
						seen[q] = 1
						todo.append(q)
				bridges.remove_at(i)
				break


static func _bridges(D: IslandData, w: Dictionary) -> Array:
	## Les deux bouts de chaque pont.
	var out := []
	if D.layout.has("pont") and not w.has("roues"):      # depuis la 0.27, le pont d'origine est un pont comme les autres
		var yaw := deg_to_rad(float(D.layout.pont.rot))
		var c := Vector2(D.layout.pont.x, D.layout.pont.z)
		var u := Vector2(cos(yaw), -sin(yaw))
		out.append([c - u * 3.6, c + u * 3.6])
	for o: Dictionary in w.ponts.values():
		var yaw := deg_to_rad(float(o.r))
		var c := Vector2(o.x, o.z)
		for u: Vector2 in [Vector2(cos(yaw), -sin(yaw)), Vector2(sin(yaw), cos(yaw))]:
			out.append([c - u * float(o.l) * 0.5, c + u * float(o.l) * 0.5])
	return out


static func _around(D: IslandData, p: Vector2, r: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var half := D.size * 0.5
	for i in range(maxi(0, floori((p.x - r + half) / D.step)), mini(D.n - 1, ceili((p.x + r + half) / D.step)) + 1):
		for j in range(maxi(0, floori((p.y - r + half) / D.step)), mini(D.n - 1, ceili((p.y + r + half) / D.step)) + 1):
			if Vector2(i * D.step - half, j * D.step - half).distance_squared_to(p) <= r * r:
				out.append(j * D.n + i)
	return out


static func _nearest(D: IslandData, p: Vector2, r: float) -> int:
	var best := -1
	var bd := INF
	for q in _around(D, p, r):
		if D.zones[q] == IslandData.Zone.CHEMIN:
			var d := pos(D, q).distance_squared_to(p)
			if d < bd:
				bd = d
				best = q
	return best


static func pos(D: IslandData, k: int) -> Vector2:
	@warning_ignore("integer_division")
	return Vector2(k % D.n, k / D.n) * D.step - Vector2(D.size, D.size) * 0.5


static func near(D: IslandData, net: PackedByteArray, p: Vector2, r := DOOR) -> bool:
	if net.is_empty():
		return false
	for q in _around(D, p, r):
		if net[q] == 1:
			return true
	return false


static func door_of(o: Dictionary) -> Vector2:
	if o.b == "grand_port":
		return Places.at("quai", Places.FOOT)      # son quai descend sur la plage par un escalier : le chemin arrive au pied
	if o.b == "port" and Batiments.at_sea(Vector2(o.x, o.z)):
		return Places.at("ponton", Vector2(0.0, -1.4))       # au début du ponton, qui passe devant sa porte
	if o.has("g"):
		return Vector2(o.g[0], o.g[1])   # un ouvrage sur la mer : au pied de sa passerelle
	var s := Batiments.threshold_of(o.b)
	return Batiments.local2(Vector2(o.x, o.z), deg_to_rad(float(o.r)), s.x, s.y)


static func lonely(D: IslandData, w: Dictionary) -> Array:
	## Bâtiments que les chemins n'atteignent pas.
	var net := network(D, w)
	return w.batiments.keys().filter(func(id: String) -> bool: return not near(D, net, door_of(w.batiments[id])))


# --- allées ---------------------------------------------------------------------------------------------------------------------

static func erase(te: Terrain, w: Dictionary, door: Vector2) -> Dictionary:
	## Efface l'allée tracée par le jeu qui partait de cette porte. Rend les anciennes valeurs.
	var D := te.data
	var old := {}
	var todo: Array[Vector2i] = []
	for q in _around(D, door, 1.3):
		@warning_ignore("integer_division")
		todo.append(Vector2i(q % D.n, q / D.n))
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		var key := "%d,%d" % [c.x, c.y]
		if int(w.chemins.get(key, -1)) < AUTO:
			continue
		old[key] = int(w.chemins[key])
		te.set_cell(key, -1)
		for o in Terrain.SIDES:
			todo.append(c + o)
	return old


static func link(main: Node, w: Dictionary, id: String, net: PackedByteArray) -> Dictionary:
	## Trace l'allée d'un bâtiment jusqu'à la rue la plus proche à pied. Rend {cases : anciennes valeurs, trace : points}.
	var D: IslandData = main.world.data
	var o: Dictionary = w.batiments[id]
	var door := door_of(o)
	var none := {"cases": {}, "trace": PackedVector2Array()}
	if net.is_empty() or near(D, net, door):
		return none
	# la rue la plus proche dans chaque direction ; parmi elles, le trajet à pied le plus court gagne
	var best := {}
	for k in net.size():
		if net[k] == 0:
			continue
		var p := pos(D, k)
		var d := p.distance_to(door)
		var s := posmod(roundi((p - door).angle() / TAU * 20.0), 20)
		if not best.has(s) or d < float(best[s][0]):
			best[s] = [d, p]
	var goals: Array = best.values()
	goals.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var way := PackedVector2Array()
	var least := INF
	main.walk.street_begin()
	for g: Array in goals:
		if float(g[0]) >= least:
			break                        # à vol d'oiseau, c'est déjà plus long
		var path: PackedVector2Array = main.walk.street(door, g[1])
		if path.is_empty() or path[-1].distance_to(g[1]) > 1.2:
			continue
		var l := 0.0
		var at := door
		for q in path:
			l += at.distance_to(q) + (0.0 if main.walk.paved(at, q) else WalkMap.DETOUR)      # une rue coupée par l'eau ne sert que s'il n'y a rien d'autre
			at = q
		if l < least:
			least = l
			way = path
			way.append(g[1])
	main.walk.street_end()
	if way.is_empty():
		return none
	# on sort droit devant la porte, puis on file vers la rue
	var yaw := deg_to_rad(float(o.r))
	var out := door + Vector2(sin(yaw), cos(yaw)) * 0.45
	var line := PackedVector2Array([door, out])
	line.append_array(way)
	var old := {}
	var trace := PackedVector2Array()
	for i in line.size() - 1:
		var steps := maxi(1, ceili(line[i].distance_to(line[i + 1]) / 0.25))
		for s in range(0 if i == 0 else 1, steps + 1):
			var p := line[i].lerp(line[i + 1], float(s) / steps)
			trace.append(p)
			for q in _around(D, p, HALF):
				if net[q] == 1 or D.zones[q] not in [IslandData.Zone.HERBE, IslandData.Zone.SABLE, IslandData.Zone.BERGE] or D.heights[q] < 0.2:
					continue
				var c := pos(D, q)
				@warning_ignore("integer_division")
				var key := "%d,%d" % [q % D.n, q / D.n]
				if old.has(key) or main.garden.covers(c.x, c.y) or main.batiments.covers(c.x, c.y, 0.05):
					continue
				old[key] = int(w.chemins.get(key, -1))
				main.terrain.set_cell(key, AUTO + PAVE)
	return {"cases": old, "trace": trace}


static func refresh(main: Node, w: Dictionary, moved := Vector2.INF) -> Dictionary:
	## Remet la règle en ordre : efface l'allée partie d'une ancienne porte, puis relie tous les bâtiments qui ne le sont pas.
	## Rend {cases, trace}, pour pouvoir annuler et dégager les fleurs.
	var all := {"cases": {}, "trace": PackedVector2Array()}
	if moved != Vector2.INF:
		all.cases = erase(main.terrain, w, moved)
		if not all.cases.is_empty():
			main.terrain.repaint_keys(all.cases.keys())
	var net := network(main.world.data, w)
	var ids: Array = w.batiments.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return door_of(w.batiments[a]).distance_squared_to(ROOT) < door_of(w.batiments[b]).distance_squared_to(ROOT))
	for id: String in ids:
		var r := link(main, w, id, net)
		if r.cases.is_empty():
			continue
		for k: String in r.cases:
			if not all.cases.has(k):
				all.cases[k] = r.cases[k]
		all.trace.append_array(r.trace)
		main.terrain.repaint_keys(r.cases.keys())
		_join(main.world.data, w, net, r.cases.keys())      # la nouvelle allée sert aussi aux suivantes
	return all
