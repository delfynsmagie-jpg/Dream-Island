class_name Dedale
extends RefCounted
## Le plan du labyrinthe du jour. Un même tirage (la date et la taille) donne partout le même plan : tous les joueurs de la ville cherchent
## dans les mêmes allées, jusqu'à minuit. Les portes sont posées sur le seul chemin qui mène au cœur : on ne peut pas les contourner.

## petit, moyen, grand : allées en largeur et en profondeur (impaires), longueur visée du chemin, portes, étoiles, part des culs-de-sac rouverts
const TAILLES := [
	{"w": 9, "h": 7, "long": 17, "portes": ["deux"], "etoiles": 5, "ouvre": 0.45},
	{"w": 13, "h": 9, "long": 30, "portes": ["deux", "cle"], "etoiles": 7, "ouvre": 0.32},
	{"w": 17, "h": 11, "long": 46, "portes": ["deux", "cle", "deux"], "etoiles": 9, "ouvre": 0.20},
]
const COTES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var w := 9
var h := 7
var start := Vector2i.ZERO           ## sous l'arche, au sud
var goal := Vector2i.ZERO            ## le cœur, et sa cloche
var way: Array[Vector2i] = []        ## le chemin le plus court
var gates: Array[Dictionary] = []    ## {a, b : les deux allées de part et d'autre, genre : « deux » ou « cle », dalles : [allée, allée], cle : allée}
var stars: Array[Vector2i] = []

var _open := {}                      ## passages : clé d'un bord -> vrai
var _g := RandomNumberGenerator.new()


static func of_day(day: String, rank: int) -> Dedale:
	## Parmi plusieurs tirages, celui dont le chemin a la longueur qui convient, et où tout trouve sa place : portes, dalles, clé, étoiles.
	var l := []
	for k in 14:
		var d := Dedale.new()
		d._draw("%s|%d|%d" % [day, rank, k], rank)
		l.append([absi(d.way.size() - int(TAILLES[rank].long)), k, d])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	for x: Array in l:
		if (x[2] as Dedale)._furnish(rank):
			return x[2]
	return l[0][2]


static func edge(a: Vector2i, b: Vector2i) -> Vector3i:
	## Le bord entre deux allées voisines, toujours nommé pareil : x, y, et 0 à l'est ou 1 au nord.
	var m := Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	return Vector3i(m.x, m.y, 0 if a.x != b.x else 1)


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < w and c.y < h


func linked(a: Vector2i, b: Vector2i) -> bool:
	return _open.has(edge(a, b))


func doors_of(c: Vector2i) -> Array[Vector2i]:
	## Les allées où l'on peut aller depuis celle-ci (les portes comptent comme des passages).
	var out: Array[Vector2i] = []
	for d in COTES:
		if inside(c + d) and linked(c, c + d):
			out.append(c + d)
	return out


func gate_between(a: Vector2i, b: Vector2i) -> int:
	for k in gates.size():
		if gates[k].a == a and gates[k].b == b or gates[k].a == b and gates[k].b == a:
			return k
	return -1


func route(from: Vector2i, to: Vector2i, shut: Array = []) -> Array[Vector2i]:
	## Le plus court chemin, sans passer par les portes fermées (leurs numéros). Vide s'il n'y en a pas.
	var was := {from: from}
	var line: Array[Vector2i] = [from]
	var k := 0
	while k < line.size():
		var c := line[k]
		k += 1
		if c == to:
			break
		for n in doors_of(c):
			if was.has(n) or not shut.is_empty() and gate_between(c, n) in shut:
				continue
			was[n] = c
			line.append(n)
	var out: Array[Vector2i] = []
	if not was.has(to):
		return out
	var c2 := to
	while c2 != from:
		out.push_front(c2)
		c2 = was[c2]
	out.push_front(from)
	return out


func reach(from: Vector2i, shut: Array, without := Vector2i(-1, -1)) -> Dictionary:
	## Toutes les allées où l'on arrive, portes fermées : allée -> pas. « without » : sans jamais passer par celle-là.
	var far := {from: 0}
	var line: Array[Vector2i] = [from]
	var k := 0
	while k < line.size():
		var c := line[k]
		k += 1
		for n in doors_of(c):
			if not far.has(n) and n != without and gate_between(c, n) not in shut:
				far[n] = int(far[c]) + 1
				line.append(n)
	return far


func _draw(seed_: String, rank: int) -> void:
	var t: Dictionary = TAILLES[rank]
	w = t.w
	h = t.h
	_g.seed = seed_.hash()
	start = Vector2i(w / 2, 0)
	goal = Vector2i(w / 2, h / 2)
	var seen := {start: true}
	var pile: Array[Vector2i] = [start]
	while not pile.is_empty():
		var c: Vector2i = pile.back()
		var l: Array[Vector2i] = []
		for d in COTES:
			if inside(c + d) and not seen.has(c + d):
				l.append(c + d)
		if l.is_empty():
			pile.pop_back()
			continue
		var n := l[_g.randi_range(0, l.size() - 1)]
		_open[edge(c, n)] = true
		seen[n] = true
		pile.append(n)
	way = route(start, goal)


func _furnish(rank: int) -> bool:
	## Pose les portes et ce qui les ouvre. Faux si ce plan-là est trop petit : on en prendra un autre.
	var t: Dictionary = TAILLES[rank]
	if way.size() < 11:
		return false
	# les portes, régulièrement le long du chemin
	var n: int = t.portes.size()
	var at := []
	for k in n:
		at.append(clampi(roundi((way.size() - 1) * (k + 1.0) / (n + 1.0)), 2 + k * 2, way.size() - 2))
	for k in n:
		gates.append({"a": way[at[k] - 1], "b": way[at[k]], "genre": t.portes[k], "dalles": [], "cle": Vector2i(-1, -1)})
	# ce qu'il faut pour ouvrir chacune se trouve juste avant elle
	var taken := {start: true, goal: true}
	for k in n:
		var from: Vector2i = start if k == 0 else gates[k - 1].b
		var shut := [k] if k == 0 else [k - 1, k]
		var zone := reach(from, shut)
		var by_gate := reach(gates[k].a, shut)
		var l := _quiet(zone, taken)
		if gates[k].genre == "cle":
			# la clé : au fond, loin de la porte
			if l.is_empty():
				return false
			l.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return int(by_gate[a]) > int(by_gate[b]) if by_gate[a] != by_gate[b] else _first(a, b))
			gates[k].cle = l[mini(_g.randi_range(0, 1), l.size() - 1)]
			taken[gates[k].cle] = true
			continue
		# deux dalles, chacune de son côté : à quelques pas de la porte, mais pas l'une contre l'autre
		var best := []
		var bs := -1e9
		for i in l.size():
			var steps := {}              # de celle-ci à toutes les autres : une seule recherche. Une par paire figeait l'image plusieurs secondes, certains jours
			for j in range(i + 1, l.size()):
				var far := int(by_gate[l[i]]) + int(by_gate[l[j]])
				if 14.0 - absf(far - 9.0) * 0.8 <= bs:
					continue                 # même très loin l'une de l'autre, ces deux-là ne feraient pas mieux
				if steps.is_empty():
					steps = reach(l[i], shut)
				var apart := int(steps.get(l[j], -1))
				var s := minf(apart, 7.0) * 2.0 - absf(far - 9.0) * 0.8 - (6.0 if apart < 3 else 0.0)
				if s > bs:
					bs = s
					best = [l[i], l[j]]
		if best.is_empty():
			return false
		gates[k].dalles = best
		taken[best[0]] = true
		taken[best[1]] = true
	# quelques culs-de-sac se rouvrent, sans jamais ouvrir un passage autour d'une porte
	var part := _parts()
	for c in _all():
		if doors_of(c).size() != 1 or taken.has(c) or _g.randf() >= float(t.ouvre):
			continue
		var l2: Array[Vector2i] = []
		for d in COTES:
			if inside(c + d) and not linked(c, c + d) and part[c + d] == part[c] and c + d != goal:
				l2.append(c + d)
		if not l2.is_empty():
			_open[edge(c, l2[_g.randi_range(0, l2.size() - 1)])] = true
	way = route(start, goal)
	# les étoiles : au fond des impasses d'abord, puis hors du chemin. Jamais derrière la cloche : en passant, on la sonnerait, et c'est fini
	var spots := _quiet(reach(start, [], goal), taken).filter(func(c: Vector2i) -> bool: return c not in way)
	for k in mini(int(t.etoiles), spots.size()):
		stars.append(spots[k])
		taken[spots[k]] = true
	return stars.size() >= 3


func _all() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in h:
		for x in w:
			out.append(Vector2i(x, y))
	return out


static func _first(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y if a.y != b.y else a.x < b.x


func _quiet(zone: Dictionary, taken: Dictionary) -> Array:
	## Les endroits tranquilles d'une zone, dans un ordre tiré au sort : les impasses d'abord, puis le reste, le chemin en dernier.
	var l := [[], [], []]
	for c in _all():
		if zone.has(c) and not taken.has(c):
			l[0 if doors_of(c).size() == 1 else 2 if c in way else 1].append(c)
	for q: Array in l:
		for k in range(q.size() - 1, 0, -1):
			var j := _g.randi_range(0, k)
			var x: Vector2i = q[k]
			q[k] = q[j]
			q[j] = x
	return l[0] + l[1] + l[2]


func _parts() -> Dictionary:
	## À quelle partie du labyrinthe appartient chaque allée, entre deux portes.
	var out := {}
	var all := range(gates.size())
	for k in gates.size() + 1:
		for c: Vector2i in reach(start if k == 0 else gates[k - 1].b, all):
			out[c] = k
	return out


func walls() -> Array[Vector3i]:
	## Toutes les haies, l'entrée mise à part : x, y, et 0 (à l'est) ou 1 (au nord). Les bords du jardin ont x = -1 ou y = -1.
	var out: Array[Vector3i] = []
	for y in h:
		for x in range(-1, w):
			if x < 0 or x == w - 1 or not _open.has(Vector3i(x, y, 0)):
				out.append(Vector3i(x, y, 0))
	for y in range(-1, h):
		for x in w:
			if y < 0 and x == start.x:
				continue
			if y < 0 or y == h - 1 or not _open.has(Vector3i(x, y, 1)):
				out.append(Vector3i(x, y, 1))
	return out
