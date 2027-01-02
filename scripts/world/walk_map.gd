class_name WalkMap
extends RefCounted
## Carte des déplacements : relief praticable, obstacles ronds ou rectangulaires, planchers (pont, ponton)
## et recherche de chemin. Sans moteur physique : léger sur mobile et rejouable à l'identique sur un serveur.

const HASH := 4.0
const PONT := 8.0                        ## côté des carrés où sont rangés les planchers
const NONE := 1 << 40
const AVOID_MS := 6000
const SEA_FLOOR := -2.6                ## fond de mer le plus bas où l'on nage : au-delà, c'est le large

var data: IslandData
var version := 0                         ## change à chaque obstacle ajouté ou retiré
var floors: Array[Dictionary] = []       ## surfaces surélevées : {x, z, hw, hd, rot, y: Callable}
var _decks := {}                         ## les mêmes, rangées par carrés : une île finie en compte des dizaines, et on demande la hauteur sans arrêt

var _circles: Array[Vector3] = []        ## x, z, rayon
var _boxes: Array[Dictionary] = []
var _hash := {}
var _astar := AStar2D.new()
var _half := 0
var _width := 1
var _hs := PackedFloat32Array()
var _kind := PackedByteArray()          ## 0 bloqué, 1 simple, 2 sol à vérifier de près, 3 sol banal mais obstacle tout proche
var _avoided := {}                      ## cases écartées pour un moment : case -> heure où on les rouvre
var _soft := PackedByteArray()          ## 1 si le sol est banal ici (herbe, sable, chemin), qu'il y ait ou non un objet dessus
var building := false                   ## les chemins de l'île se calculent sur un autre cœur : aucun trajet en attendant
var _turn := 0                          ## numéro du dernier calcul demandé : un calcul dépassé est jeté
var _ways := {}                         ## retours déjà mesurés : case d'arrivée d'un saut -> [version, longueur, d'où l'on sautait]
var _late: Array[Rect2] = []            ## endroits retouchés pendant le calcul


var ways := {}                          ## allées plus étroites qu'une case, à travers un ouvrage : clef -> points que l'on relie l'un à l'autre
var _way_ids := {}                      ## clef -> [premier numéro dans le graphe, combien]
var _next := 0


var frozen := 0.0                       ## une salle toute en glace : 0, le pied tient ; 1, presque rien ne freine
var ponds: Array[Vector3] = []          ## les lacs gelés : x, z, rayon
var rinks: Array[Rect2] = []            ## les patinoires


func setup(d: IslandData) -> void:
	data = d


func slick(x: float, z: float) -> float:
	## La glace sous les pieds, de 0 à 1 : l'élan y vient doucement, et il y reste (voir Player).
	if frozen > 0.0:
		return frozen
	for c in ponds:
		if (x - c.x) * (x - c.x) + (z - c.y) * (z - c.y) < c.z * c.z:
			return 1.0
	for r in rinks:
		if r.has_point(Vector2(x, z)):
			return 1.0
	return 0.0


var soft := {}                       ## obstacles souples (décor des fêtes) : ils arrêtent les pas, pas la construction


func add_circle(x: float, z: float, r: float) -> int:
	version += 1
	_circles.append(Vector3(x, z, r))
	_register(x, z, r, _circles.size() - 1)
	return _circles.size() - 1


func add_box(x: float, z: float, hw: float, hd: float, rot := 0.0) -> int:
	version += 1
	_boxes.append({"c": Vector2(x, z), "hw": hw, "hd": hd, "rot": rot})
	_register(x, z, Vector2(hw, hd).length(), -_boxes.size())
	return -_boxes.size()


func remove_shape(id: int) -> void:
	## Retire un obstacle à partir du numéro rendu par add_circle ou add_box.
	version += 1
	if id >= 0:
		var c := _circles[id]
		if c.z >= 0.0:
			_unregister(c.x, c.y, c.z, id)
		_circles[id].z = -1.0
	else:
		var b := _boxes[-id - 1]
		if float(b.hw) >= 0.0:
			_unregister(b.c.x, b.c.y, Vector2(b.hw, b.hd).length(), id)
		b.hw = -1.0


func clear_shapes() -> void:
	## Oublie tous les obstacles et planchers (changement d'île ou de partie).
	version += 1
	soft.clear()
	_circles.clear()
	_boxes.clear()
	_hash.clear()
	floors.clear()
	_decks.clear()
	_ways.clear()
	ways.clear()
	ponds.clear()
	rinks.clear()
	frozen = 0.0
	raft = Vector3.ZERO


func _register(x: float, z: float, r: float, id: int) -> void:
	var pad := r + 0.6
	for i in range(floori((x - pad) / HASH), floori((x + pad) / HASH) + 1):
		for j in range(floori((z - pad) / HASH), floori((z + pad) / HASH) + 1):
			_hash.get_or_add(Vector2i(i, j), []).append(id)


func _unregister(x: float, z: float, r: float, id: int) -> void:
	## Un obstacle retiré quitte aussi le classement : sinon, à force de déplacer des choses, on en relisait de plus en plus pour rien.
	var pad := r + 0.6
	for i in range(floori((x - pad) / HASH), floori((x + pad) / HASH) + 1):
		for j in range(floori((z - pad) / HASH), floori((z + pad) / HASH) + 1):
			var l: Array = _hash.get(Vector2i(i, j), [])
			l.erase(id)


func add_floor(x: float, z: float, hw: float, hd: float, rot: float, y: Callable) -> Dictionary:
	var f := {"c": Vector2(x, z), "hw": hw, "hd": hd, "rot": rot, "y": y, "r": Vector2(hw, hd).length()}
	floors.append(f)
	for q in _squares(f):
		(_decks.get_or_add(q, []) as Array).append(f)
	return f


func remove_floor(f: Dictionary) -> void:
	floors.erase(f)
	for q in _squares(f):
		(_decks.get(q, []) as Array).erase(f)


static func _squares(f: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var lo := Vector2i((((f.c as Vector2) - Vector2(f.r, f.r)) / PONT).floor())
	var hi := Vector2i((((f.c as Vector2) + Vector2(f.r, f.r)) / PONT).floor())
	for i in range(lo.x, hi.x + 1):
		for j in range(lo.y, hi.y + 1):
			out.append(Vector2i(i, j))
	return out


func floor_at(x: float, z: float) -> float:
	## Hauteur d'un plancher à cet endroit, ou -INF s'il n'y en a pas.
	for f: Dictionary in _decks.get(Vector2i(floori(x / PONT), floori(z / PONT)), []):
		var c: Vector2 = f.c
		var r: float = f.r
		if absf(x - c.x) > r or absf(z - c.y) > r:
			continue
		var l := (Vector2(x, z) - c).rotated(f.rot)
		if absf(l.x) <= f.hw and absf(l.y) <= f.hd:
			return f.y.call(l.x, l.y)
	return -INF


func height(x: float, z: float) -> float:
	return maxf(data.height(x, z), floor_at(x, z))


func surface(x: float, z: float) -> String:
	if floor_at(x, z) > data.height(x, z):
		return "bois"
	if data.town() and data.street(x, z) >= 0:
		return "pierre"
	match data.zone(x, z):
		IslandData.Zone.SABLE, IslandData.Zone.BERGE:
			return "sable"
		IslandData.Zone.CHEMIN:
			return "terre"
		IslandData.Zone.EAU:
			return "eau"
		IslandData.Zone.ROCHE:
			return "pierre"
	return "herbe"


static func boxes_touch(ca: Vector2, a: Vector2, ra: float, cb: Vector2, b: Vector2, rb: float) -> bool:
	## Deux rectangles tournés se recouvrent-ils ? (centre, demi-tailles, angle)
	var axes := [Vector2(cos(ra), -sin(ra)), Vector2(sin(ra), cos(ra)), Vector2(cos(rb), -sin(rb)), Vector2(sin(rb), cos(rb))]
	var d := cb - ca
	for n: Vector2 in axes:
		var pa: float = a.x * absf(axes[0].dot(n)) + a.y * absf(axes[1].dot(n))
		var pb: float = b.x * absf(axes[2].dot(n)) + b.y * absf(axes[3].dot(n))
		if absf(d.dot(n)) >= pa + pb:
			return false
	return true


func hit(c: Vector2, half: Vector2, rot: float, ignore := {}) -> int:
	## Premier obstacle que toucherait un rectangle posé ici, ou NONE.
	var r := half.length()
	var seen := {}
	for i in range(floori((c.x - r) / HASH), floori((c.x + r) / HASH) + 1):
		for j in range(floori((c.y - r) / HASH), floori((c.y + r) / HASH) + 1):
			for id in _hash.get(Vector2i(i, j), []):
				if seen.has(id) or ignore.has(id) or soft.has(id):
					continue
				seen[id] = true
				if id >= 0:
					var k := _circles[id]
					if k.z <= 0.0:
						continue
					var l: Vector2 = (Vector2(k.x, k.y) - c).rotated(rot)
					var q := Vector2(clampf(l.x, -half.x, half.x), clampf(l.y, -half.y, half.y))
					if l.distance_to(q) < k.z:
						return id
				else:
					var b := _boxes[-id - 1]
					if b.hw > 0.0 and boxes_touch(c, half, rot, b.c, Vector2(b.hw, b.hd), b.rot):
						return id
	return NONE


func ground_ok(x: float, z: float) -> bool:
	return _plain(x, z) or floor_at(x, z) > -100.0 or data.is_ground(x, z)


func _plain(x: float, z: float) -> bool:
	## Terrain banal, sûr d'après les quatre cases voisines : ni eau, ni roche, ni pente. Évite presque tous les calculs fins.
	var i := floori(x)
	var j := floori(z)
	if i < -_half or j < -_half or i >= _half or j >= _half:
		return false
	var a := _id(i, j)
	var c := a + _width
	if _soft[a] == 0 or _soft[a + 1] == 0 or _soft[c] == 0 or _soft[c + 1] == 0:
		return false
	return absf(_hs[a] - _hs[c + 1]) < 0.55 and absf(_hs[a + 1] - _hs[c]) < 0.55 and _hs[a] + _hs[c + 1] > 0.3


func touches(p: Vector2, r: float) -> bool:
	## Vrai si un disque posé ici mord sur un obstacle, à deux centimètres près.
	for id: int in _hash.get(Vector2i(floori(p.x / HASH), floori(p.y / HASH)), []):
		if id >= 0:
			var c := _circles[id]
			if c.z > 0.0 and Vector2(c.x, c.y).distance_squared_to(p) < (c.z + r - 0.02) * (c.z + r - 0.02):
				return true
		else:
			var b := _boxes[-id - 1]
			var hw: float = b.hw
			if hw < 0.0:
				continue
			var l := (p - (b.c as Vector2)).rotated(b.rot)
			if Vector2(maxf(absf(l.x) - hw, 0.0), maxf(absf(l.y) - float(b.hd), 0.0)).length_squared() < (r - 0.02) * (r - 0.02):
				return true
	return false


func push_out(p: Vector2, r: float) -> Vector2:
	## Repousse un disque hors des obstacles proches.
	for it in 2:
		var cell := Vector2i(floori(p.x / HASH), floori(p.y / HASH))
		for id in _hash.get(cell, []):
			if id >= 0:
				var c := _circles[id]
				if c.z <= 0.0:
					continue
				var d := p - Vector2(c.x, c.y)
				var m := c.z + r
				var l := d.length()
				if l < m:
					p = Vector2(c.x, c.y) + (d / l if l > 0.001 else Vector2.RIGHT) * m
			else:
				var b := _boxes[-id - 1]
				if b.hw < 0.0:
					continue
				var l: Vector2 = (p - b.c).rotated(b.rot)
				var q := Vector2(clampf(l.x, -b.hw, b.hw), clampf(l.y, -b.hd, b.hd))
				var d: Vector2 = l - q
				var dl: float = d.length()
				if dl >= r:
					continue
				if dl > 0.0005:
					l = q + d / dl * r
				else:
					# déjà à l'intérieur : sortie par le côté le plus proche
					var ex: float = b.hw - absf(l.x)
					var ez: float = b.hd - absf(l.y)
					if ex < ez:
						l.x = (1.0 if l.x >= 0.0 else -1.0) * (b.hw + r)
					else:
						l.y = (1.0 if l.y >= 0.0 else -1.0) * (b.hd + r)
				p = b.c + l.rotated(-b.rot)
	return p


func blocked(p: Vector2, r: float) -> bool:
	return touches(p, r) or not ground_ok(p.x, p.y)


func water_y(x: float, z: float) -> float:
	## Niveau de l'eau à cet endroit : rivière, lac, ou la mer.
	var w := data.level(x, z)
	return w if w > IslandData.SEC else IslandData.SEA_LEVEL


func depth(x: float, z: float) -> float:
	return water_y(x, z) - data.height(x, z)


func calm(x: float, z: float) -> bool:
	## Une cascade n'est pas une piscine : au bord du bassin, le sol y est bien plus bas que l'eau.
	var w := data.level(x, z)
	if w <= IslandData.SEC:
		return true
	for o: Vector2 in [Vector2(0.55, 0), Vector2(-0.55, 0), Vector2(0, 0.55), Vector2(0, -0.55)]:
		if absf(data.level(x + o.x, z + o.y) - w) > 0.22 and data.height(x + o.x, z + o.y) < w - 0.45:
			return false
	return true


var raft := Vector3.ZERO              ## x, z, rayon : autour de son bateau arrêté au large, on nage aussi en eau profonde


func swimmable(x: float, z: float) -> bool:
	## Assez d'eau pour nager ; en mer, on ne s'éloigne pas trop de la côte, ni de son bateau.
	return by_shore(x, z) or by_boat(x, z)


func by_boat(x: float, z: float) -> bool:
	return raft.z > 0.0 and data != null and Vector2(x - raft.x, z - raft.y).length() < raft.z and data.level(x, z) <= IslandData.SEC and depth(x, z) > 0.30


func by_shore(x: float, z: float) -> bool:
	## La même question, sans compter le bateau : elle a la même réponse sur tous les téléphones.
	if data == null:
		return false                     # dans une maison, il n'y a pas d'eau
	if data.abyss() and data.level(x, z) <= IslandData.SEC:
		return false                     # la mer de nuages ne porte personne
	var lim := data.size * 0.5 - 3.0
	return absf(x) < lim and absf(z) < lim and depth(x, z) > 0.30 and data.height(x, z) > SEA_FLOOR and calm(x, z)


func _swim_ok(x: float, z: float) -> bool:
	## Où peut aller un nageur : l'eau, le sol, et la berge en pente qui les sépare. Dans les nuages, seul le lac a des berges : le reste est le vide.
	if ground_ok(x, z) or swimmable(x, z):
		return true
	if data.abyss() and data.level(x, z) <= IslandData.SEC:
		return false
	return depth(x, z) > -0.75 and data.zone(x, z) in [IslandData.Zone.EAU, IslandData.Zone.BERGE] and calm(x, z)


func swim(from: Vector2, motion: Vector2, r: float, wet: bool) -> Vector2:
	## Comme slide(), pour qui sait nager. « wet » : déjà dans l'eau, on passe alors sous les ponts.
	if data == null:
		return slide(from, motion, r)
	for a in [0.0, 0.45, -0.45, 0.9, -0.9, 1.3, -1.3]:
		var t := from + motion.rotated(a) * cos(a)
		if not (wet and floor_at(t.x, t.y) > -100.0 and swimmable(t.x, t.y)):
			t = push_out(t, r)
		if _swim_ok(t.x, t.y) and absf(swim_height(t, wet) - swim_height(from, wet)) < 0.42:
			return t
	return from


func swim_height(p: Vector2, wet: bool) -> float:
	var g := data.height(p.x, p.y)
	if swimmable(p.x, p.y) and (wet or floor_at(p.x, p.y) < -100.0):
		return water_y(p.x, p.y)
	return maxf(g, floor_at(p.x, p.y)) if not wet or floor_at(p.x, p.y) < water_y(p.x, p.y) + 0.45 else maxf(g, water_y(p.x, p.y) - 0.2)


func swim_clear(a: Vector2, b: Vector2) -> bool:
	## Peut-on aller tout droit de l'un à l'autre, à pied ou à la nage ?
	if data == null:
		return false
	var n := ceili(a.distance_to(b) / 0.2)
	var h := swim_height(a, swimmable(a.x, a.y))
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		var y := swim_height(p, swimmable(p.x, p.y))
		if not _swim_ok(p.x, p.y) or touches(p, 0.2) or absf(y - h) > 0.5:
			return false
		h = y
	return true


const LEAP_MAX := 6.6                 ## la plus longue rivière que l'on franchit d'un bond, à pleine vitesse


func leap(from: Vector2, dir: Vector2, v: float) -> Dictionary:
	## Un saut lancé : {p, y, d} de l'atterrissage au-delà d'un obstacle d'eau, ou {} s'il n'y a rien à franchir ou pas assez d'élan.
	if data == null or v < 1.6 or dir == Vector2.ZERO:
		return {}
	var y0 := height(from.x, from.y)
	var gap := false                     # a-t-on déjà quitté la terre ferme ?
	var top := y0
	var d := 0.25
	while d <= minf(LEAP_MAX, v * 1.25):
		var q := from + dir * d
		var firm := ground_ok(q.x, q.y) and depth(q.x, q.y) < 0.12
		top = maxf(top, data.height(q.x, q.y))
		if top > y0 + 0.75:
			return {}                    # une falaise en face
		if not firm:
			if touches(q, 0.12) and depth(q.x, q.y) < 0.12:
				return {}
			gap = true
		elif not gap:
			if d > 1.5 or blocked(q, 0.12):
				return {}                # encore trop loin du bord, ou un arbre devant
		elif not blocked(q, 0.24):
			var y := height(q.x, q.y)
			if y > y0 + 0.6 or y < y0 - 1.6:
				return {}
			return {"p": q, "y": y, "d": d}
		d += 0.15
	return {}


func plunge(from: Vector2, dir: Vector2, swims: bool) -> Dictionary:
	## Sauter du haut d'une falaise : {p, y, d, chute} de l'atterrissage en contrebas, ou {} si l'on n'est pas au bord.
	if data == null or dir == Vector2.ZERO:
		return {}
	var y0 := height(from.x, from.y)
	var edge := -1.0                     # distance à laquelle le sol se dérobe
	var d := 0.2
	while d <= 5.0:
		var q := from + dir * d
		var g := data.height(q.x, q.y)
		if g > y0 + 0.35:
			return {}
		if edge < 0.0:
			if g < y0 - 0.5:
				edge = d
			elif d > 1.5 or touches(q, 0.1):
				return {}                # pas encore au bord, ou quelque chose devant
		if edge > 0.0:
			if ground_ok(q.x, q.y) and depth(q.x, q.y) < 0.12 and not blocked(q, 0.24):
				var y := height(q.x, q.y)
				return {"p": q, "y": y, "d": d, "chute": y0 - y} if y0 - y > 0.8 else {}
			if swims and swimmable(q.x, q.y) and not touches(q, 0.24) and swimmable(q.x + dir.x * 0.3, q.y + dir.y * 0.3):
				var y := water_y(q.x, q.y)
				return {"p": q, "y": y - 0.4, "d": d, "chute": y0 - y, "eau": true} if y0 - y > 0.8 else {}
		d += 0.15
	return {}


const DESCEND := 1.4                 ## du haut d'une terrasse, d'une scène ou d'une rampe, on saute en bas sans y penser
const GRIMPE := 0.80                 ## et d'un bond, on monte sur ce qui n'est pas plus haut que cela


func step_down(from: Vector2, dir: Vector2) -> Dictionary:
	## Au bord d'un plancher (la terrasse de la piscine, une scène, une rampe) : {p, y, d, chute} de l'endroit où l'on se pose en bas. {} si l'on
	## n'est pas au bord, si c'est trop haut, ou s'il n'y a pas la place.
	if data == null or dir == Vector2.ZERO or data.abyss():
		return {}
	var y0 := height(from.x, from.y)
	if floor_at(from.x, from.y) < y0 - 0.02:
		return {}                        # par terre : les falaises ont leur propre saut (voir plunge)
	var d := 0.10
	while d <= 1.5:
		var q := from + dir * d
		var y := height(q.x, q.y)
		if y > y0 + 0.30 or y < y0 - DESCEND:
			return {}
		if y < y0 - 0.28:
			if ground_ok(q.x, q.y) and depth(q.x, q.y) < 0.12 and not blocked(q, 0.23):
				return {"p": q, "y": y, "d": d, "chute": y0 - y, "elan": 1.7}
		elif d > 0.55 or touches(q, 0.10):
			return {}                    # le bord est encore loin, ou quelque chose est posé devant
		d += 0.08
	return {}


func step_up(from: Vector2, dir: Vector2) -> Dictionary:
	## Un bond pour monter : sur une terrasse, une bosse du skatepark, une scène. {p, y, d}, ou {} s'il n'y a rien à grimper devant soi.
	if data == null or dir == Vector2.ZERO:
		return {}
	var y0 := height(from.x, from.y)
	var d := 0.15
	while d <= 1.25:
		var q := from + dir * d
		var y := height(q.x, q.y)
		if y > y0 + GRIMPE:
			return {}
		if y > y0 + 0.28 and floor_at(q.x, q.y) > y - 0.02:
			if not blocked(q, 0.20):
				return {"p": q, "y": y, "d": d, "marche": true}
		elif touches(q, 0.10):
			return {}
		d += 0.10
	return {}


func slide(from: Vector2, motion: Vector2, r: float) -> Vector2:
	## Avance en glissant le long des obstacles, de l'eau et des falaises.
	var to := push_out(from + motion, r)
	if ground_ok(to.x, to.y) and _step_ok(from, to):
		return to
	# essaie de glisser : on tourne progressivement la direction de chaque côté
	for a in [0.45, -0.45, 0.9, -0.9, 1.3, -1.3]:
		var t := push_out(from + motion.rotated(a) * cos(a), r)
		if ground_ok(t.x, t.y) and _step_ok(from, t):
			return t
	return from


func _step_ok(a: Vector2, b: Vector2) -> bool:
	return absf(height(b.x, b.y) - height(a.x, a.y)) < maxf(0.30, a.distance_to(b) * 1.35)


# --- recherche de chemin ----------------------------------------------------------------------

func _id(i: int, j: int) -> int:
	return (i + _half) * _width + j + _half


static var _jobs := {}               ## calculs en cours sur l'autre cœur


static func settle() -> void:
	## On quitte le jeu pendant un chargement : le calcul se termine avant que l'île ne disparaisse sous lui.
	for task: int in _jobs:
		WorkerThreadPool.wait_for_task_completion(task)
	_jobs.clear()


func build_aside(keep_old := false) -> void:
	## Même calcul que build_grid(), sur un autre cœur, sans figer l'image. Il travaille sur des copies : pendant ce temps,
	## les habitants, les amis et les objets posés peuvent interroger ou changer la carte sans que deux cœurs se partagent
	## la même mémoire (c'était la cause d'arrêts brutaux, très rares, au chargement d'une île).
	## keep_old : l'île est la même, seuls ses objets ont changé. L'ancienne carte sert encore, le temps que la nouvelle soit prête.
	_turn += 1
	var mine := _turn
	var twin := WalkMap.new()
	twin.data = data.frozen()
	twin._circles = _circles.duplicate()
	twin._boxes = _boxes.duplicate(true)
	twin._hash = _hash.duplicate(true)
	twin.floors = floors.duplicate()
	twin._decks = _decks.duplicate(true)
	twin.ways = ways.duplicate()
	if not keep_old or _width <= 1:
		_blank()
	_late.clear()
	building = true
	var task := WorkerThreadPool.add_task(twin.build_grid, true, "Chemins de l'île")
	_jobs[task] = true
	while _jobs.has(task) and not WorkerThreadPool.is_task_completed(task):
		await (Engine.get_main_loop() as SceneTree).process_frame
	if not _jobs.erase(task):
		return                             # on quitte le jeu
	WorkerThreadPool.wait_for_task_completion(task)
	if mine != _turn:
		return                             # une autre île a été chargée entre-temps
	_half = twin._half
	_width = twin._width
	_astar = twin._astar
	_hs = twin._hs
	_kind = twin._kind
	_soft = twin._soft
	_way_ids = twin._way_ids
	_next = twin._next
	building = false
	for l in _late:
		rebuild_box(l)
	_late.clear()
	for key: String in _way_ids.keys() + ways.keys():      # ce qui a été bâti ou enlevé pendant le calcul
		if not ways.has(key):
			_lift(key)
		elif not _way_ids.has(key):
			_lay(key)


func _blank() -> void:
	## Carte vide, aux dimensions de l'île : aucune case libre, donc aucun trajet.
	_half = data.reach()
	_width = _half * 2 + 1
	_astar = AStar2D.new()
	_hs = PackedFloat32Array()
	_hs.resize(_width * _width)
	_kind = PackedByteArray()
	_kind.resize(_width * _width)
	_soft = PackedByteArray()
	_soft.resize(_width * _width)
	_way_ids.clear()
	_next = 0


func build_grid() -> void:
	## Graphe des déplacements, une case par mètre. Chaque liaison est vérifiée : on ne traverse ni
	## rambarde, ni clôture, ni marche trop haute, même quand l'obstacle est plus fin qu'une case.
	_blank()
	_astar.reserve_space(_width * _width)
	for i in range(-_half, _half + 1):
		for j in range(-_half, _half + 1):
			_make_node(i, j)
	for i in range(-_half, _half + 1):
		for j in range(-_half, _half + 1):
			_link_node(i, j)
	for key: String in ways:
		_lay(key)


# --- les allées étroites ------------------------------------------------------------------------------------------------------

func add_way(key: String, pts: PackedVector2Array) -> void:
	## Une allée dont on connaît le milieu, entre deux obstacles : le graphe d'une case par mètre pourrait la manquer selon
	## l'orientation de l'ouvrage. On la suit alors pas à pas.
	remove_way(key)
	var fine := PackedVector2Array([pts[0]])
	for k in range(1, pts.size()):
		var n := maxi(1, ceili(pts[k - 1].distance_to(pts[k]) / 0.8))
		for m in range(1, n + 1):
			fine.append(pts[k - 1].lerp(pts[k], float(m) / n))
	ways[key] = fine
	if _width > 1 and not building:
		_lay(key)


func remove_way(key: String) -> void:
	ways.erase(key)
	_lift(key)


func _lift(key: String) -> void:
	if not _way_ids.has(key) or building:
		return
	for k in int(_way_ids[key][1]):
		if _astar.has_point(int(_way_ids[key][0]) + k):
			_astar.remove_point(int(_way_ids[key][0]) + k)
	_way_ids.erase(key)


func _lay(key: String) -> void:
	_lift(key)
	var pts: PackedVector2Array = ways[key]
	var first := _width * _width + _next
	_next += pts.size()
	_way_ids[key] = [first, pts.size()]
	for k in pts.size():
		var p := pts[k]
		_astar.add_point(first + k, p, 1.0)
		var h := height(p.x, p.y)
		if k > 0 and _edge_ok(p, pts[k - 1], h):
			_astar.connect_points(first + k, first + k - 1)
		var c := Vector2i(p.round())
		for i in range(c.x - 1, c.x + 2):
			for j in range(c.y - 1, c.y + 2):
				if maxi(absi(i), absi(j)) <= _half and _astar.has_point(_id(i, j)) and _edge_ok(p, Vector2(i, j), h):
					_astar.connect_points(first + k, _id(i, j))


func rebuild_area(center: Vector2, radius: float) -> void:
	## Recalcule les cases autour d'un endroit qui vient de changer (objet posé, retiré, sol modifié).
	rebuild_box(Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0))


func rebuild_box(box: Rect2) -> void:
	## La même chose, pour un rectangle : une longue rivière étroite ne demande pas de refaire un grand carré.
	if _width <= 1:
		return
	if building:
		_late.append(box)
		return
	var a := Vector2i(box.position.floor()) - Vector2i.ONE
	var b := Vector2i(box.end.ceil()) + Vector2i.ONE
	a = a.clamp(Vector2i(-_half, -_half), Vector2i(_half, _half))
	b = b.clamp(Vector2i(-_half, -_half), Vector2i(_half, _half))
	for i in range(a.x, b.x + 1):
		for j in range(a.y, b.y + 1):
			var id := _id(i, j)
			if _astar.has_point(id):
				_astar.remove_point(id)
			_kind[id] = 0
			_make_node(i, j)
	for i in range(maxi(a.x - 1, -_half), mini(b.x + 1, _half) + 1):
		for j in range(maxi(a.y - 1, -_half), mini(b.y + 1, _half) + 1):
			_link_node(i, j)
	for key: String in ways:
		if Array(ways[key]).any(box.grow(3.0).has_point):
			_lay(key)


func _make_node(i: int, j: int) -> void:
	var p := Vector2(i, j)
	var id := _id(i, j)
	_soft[id] = 0
	var fl := floor_at(p.x, p.y)
	if fl <= -100.0 and not _plain(p.x, p.y) and not data.is_ground(p.x, p.y):
		return
	var h := maxf(data.height(p.x, p.y), fl)
	var zone := data.zone(p.x, p.y)
	_hs[id] = h
	if fl < -100.0 and zone in [IslandData.Zone.HERBE, IslandData.Zone.SABLE, IslandData.Zone.CHEMIN]:
		_soft[id] = 1
	if touches(p, 0.24):
		return
	var w := 1.25
	if h < 0.02:
		w = 3.0
	elif zone == IslandData.Zone.CHEMIN or fl > -100.0:
		w = 1.0
	_astar.add_point(id, p, w)
	var fine: bool = fl > -100.0 or zone in [IslandData.Zone.EAU, IslandData.Zone.BERGE, IslandData.Zone.ROCHE]
	_kind[id] = 2 if fine else (3 if touches(p, 1.5) else 1)


func _link_node(i: int, j: int) -> void:
	var a := _id(i, j)
	if _kind[a] == 0:
		return
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
		var x: int = i + d.x
		var z: int = j + d.y
		if absi(x) > _half or absi(z) > _half:
			continue
		var b := _id(x, z)
		if _kind[b] == 0 or absf(_hs[a] - _hs[b]) > 1.25 or _astar.are_points_connected(a, b):
			continue
		if _kind[a] == 2 or _kind[b] == 2:
			if not _edge_ok(Vector2(i, j), Vector2(x, z), _hs[a]):
				continue               # vérifié pas à pas : un pont en biais se traverse
		elif (_kind[a] == 3 or _kind[b] == 3) and not _way_ok(Vector2(i, j), Vector2(x, z)):
			continue
		_astar.connect_points(a, b)


func connected(a: Vector2, b: Vector2) -> bool:
	## Vrai si l'on peut aller à pied d'un endroit à l'autre.
	var s := nearest_free(a)
	var e := nearest_free(b)
	if s.x > 9000 or e.x > 9000:
		return false
	return not _astar.get_id_path(_id(s.x, s.y), _id(e.x, e.y)).is_empty()


func path_length(a: Vector2, b: Vector2) -> float:
	## Longueur du chemin à pied, en mètres ; -1 s'il n'y en a pas.
	var s := nearest_free(a)
	var e := nearest_free(b)
	if s.x > 9000 or e.x > 9000:
		return -1.0
	var pts := _astar.get_point_path(_id(s.x, s.y), _id(e.x, e.y))
	if pts.is_empty():
		return -1.0
	var l := 0.0
	for i in range(1, pts.size()):
		l += pts[i - 1].distance_to(pts[i])
	return l


func way_back(from: Vector2, to: Vector2) -> float:
	## Combien de mètres à pied pour revenir de l'endroit où l'on s'apprête à sauter ; -1 si l'on n'en revient pas.
	## Mesuré une fois par endroit : on le demande à chaque instant, au bord d'une falaise.
	var k := Vector2i(from.round())
	var w: Array = _ways.get(k, [-1, 0.0, Vector2.INF])
	if w[0] != version or to.distance_to(w[2]) > 3.0:
		w = [version, path_length(from, to), to]
		_ways[k] = w
	return w[1]


func _way_ok(a: Vector2, b: Vector2) -> bool:
	## Entre deux cases voisines au sol banal : aucun obstacle, même fin, sur le trajet.
	return not touches(a.lerp(b, 0.5), 0.23) and not touches(a.lerp(b, 0.25), 0.23) and not touches(a.lerp(b, 0.75), 0.23)


func _edge_ok(a: Vector2, b: Vector2, h: float) -> bool:
	var step := a.distance_to(b) * 0.2
	for k: float in [0.2, 0.4, 0.6, 0.8, 1.0]:
		var p := a.lerp(b, k)
		if touches(p, 0.23):
			return false
		var fl := floor_at(p.x, p.y)      # la même chose que « blocked » et « height », en ne cherchant le plancher qu'une fois
		if fl <= -100.0 and not _plain(p.x, p.y) and not data.is_ground(p.x, p.y):
			return false
		var n := maxf(data.height(p.x, p.y), fl)
		if absf(n - h) > maxf(0.27, step * 1.3):
			return false
		h = n
	return true


func nearest_free(p: Vector2) -> Vector2i:
	## Case libre la plus proche ; de préférence une case que l'on peut rejoindre tout droit.
	var c := Vector2i(p.round())
	var best := Vector2i(9999, 9999)
	var bd := 1e9
	var free := not blocked(p, 0.2)        # au milieu d'un arbre ou d'un banc, on prend simplement la plus proche
	for r in 7:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r:
					continue
				var q := c + Vector2i(i, j)
				if maxi(absi(q.x), absi(q.y)) > _half or not _astar.has_point(_id(q.x, q.y)):
					continue
				var d := Vector2(q).distance_to(p)
				if d >= bd:
					continue
				if free and d < 2.2 and not _edge_ok(p, Vector2(q), height(p.x, p.y)):
					d += 3.0
				if d < bd:
					bd = d
					best = q
		if bd < float(r):
			break
	return best


func find_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	if not _avoided.is_empty():
		_forgive()
	var s := nearest_free(a)
	var e := nearest_free(b)
	if s.x > 9000 or e.x > 9000:
		return PackedVector2Array()
	var pts := _astar.get_point_path(_id(s.x, s.y), _id(e.x, e.y), true)
	if pts.is_empty():
		return pts
	# simplifie : de tournant en tournant, on file tout droit tant que la voie est libre
	var out := PackedVector2Array()
	var end := pts.size() - 1
	var cur := a
	var i := 0
	while true:
		if pts[end].distance_to(cur) < 18.0 and _clear(cur, pts[end]):
			out.append(pts[end])
			break
		var j := i
		var k := i
		while k < end:
			k += 1
			while k < end and pts[k + 1] - pts[k] == pts[k] - pts[k - 1]:
				k += 1
			if _clear(cur, pts[k]):
				j = k
				continue
			while k - j > 1:                 # le plus loin possible avant l'angle caché
				@warning_ignore("integer_division")
				var m := (j + k) / 2
				if _clear(cur, pts[m]):
					j = m
				else:
					k = m
			break
		out.append(pts[j])
		if j >= end:
			break
		cur = pts[j]
		i = j + 1
	# les derniers pas, plus fins qu'une case : jusqu'au but, ou au plus près s'il est encombré
	var last := out[-1]
	if last.distance_to(b) < 1.8:
		var q := _advance(last, b)
		if q.distance_to(last) > 0.05:
			if _clear(out[-2] if out.size() > 1 else a, q):
				out[-1] = q
			else:
				out.append(q)
	return out


# --- le tracé d'une rue ---------------------------------------------------------------------------------------------------------------

const DETOUR := 40.0                 ## une case d'eau ou de roche coûte à une rue autant que quarante mètres de détour

var _costly := PackedInt32Array()


func street_begin() -> void:
	## Le temps de tracer une rue, l'eau et la roche se contournent : un chemin ne s'y voit pas. Les ponts et les quais restent des passages.
	_costly.clear()
	for id in _kind.size():
		if _kind[id] != 2 or not _astar.has_point(id):
			continue
		@warning_ignore("integer_division")
		var p := Vector2(id / _width - _half, id % _width - _half)
		if data.zone(p.x, p.y) in [IslandData.Zone.EAU, IslandData.Zone.ROCHE] and floor_at(p.x, p.y) < -100.0:
			_astar.set_point_weight_scale(id, DETOUR)
			_costly.append(id)


func street_end() -> void:
	for id in _costly:
		if _astar.has_point(id):
			@warning_ignore("integer_division")
			var p := Vector2(id / _width - _half, id % _width - _half)
			_astar.set_point_weight_scale(id, 3.0 if data.height(p.x, p.y) < 0.02 else 1.25)
	_costly.clear()


func street(a: Vector2, b: Vector2) -> PackedVector2Array:
	## De « a » à « b » à pied, par où une rue peut se dessiner (entre street_begin et street_end). Vide s'il n'y a pas de chemin du tout.
	var s := nearest_free(a)
	var e := nearest_free(b)
	if s.x > 9000 or e.x > 9000:
		return PackedVector2Array()
	var pts := _astar.get_point_path(_id(s.x, s.y), _id(e.x, e.y), true)
	var out := PackedVector2Array()
	var cur := a
	var i := 0
	while i < pts.size():
		var j := i
		while j + 1 < pts.size() and _clear(cur, pts[j + 1]) and paved(cur, pts[j + 1]):
			j += 1
		out.append(pts[j])
		cur = pts[j]
		i = j + 1
	return out


func paved(a: Vector2, b: Vector2) -> bool:
	## Une rue se verrait-elle tout du long, en ligne droite ?
	var n := maxi(1, ceili(a.distance_to(b) / 0.5))
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		if data.zone(p.x, p.y) in [IslandData.Zone.EAU, IslandData.Zone.ROCHE] and floor_at(p.x, p.y) < -100.0:
			return false
	return true


func _advance(a: Vector2, b: Vector2) -> Vector2:
	## Va tout droit de « a » vers « b » et s'arrête juste avant le premier obstacle.
	var n := ceili(a.distance_to(b) / 0.12)
	var at := a
	var h := height(a.x, a.y)
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		var y := height(p.x, p.y)
		if blocked(p, 0.225) or absf(y - h) > 0.27:
			break
		h = y
		at = p
	return at


func same_level(a: Vector2, p: Vector2) -> bool:
	## Vrai si « p » se touche depuis « a » sans grimper : pas de l'autre côté d'une falaise. Ce qui est dans l'eau se touche de la rive.
	return not ground_ok(p.x, p.y) or absf(height(a.x, a.y) - height(p.x, p.y)) < 1.2


func approach(from: Vector2, p: Vector2, r: float) -> PackedVector2Array:
	## Chemin vers un endroit d'où la chose placée en « p » est vraiment à portée, du côté d'où l'on vient si possible.
	## Vide si aucun endroit ne convient : une chose serrée entre deux arbres se prend par le côté resté libre.
	var d := from - p
	var way := d.normalized() if d.length() > 0.01 else Vector2(0, 1)
	var tries := 0
	for f: float in [0.70, 0.80, 0.56]:
		for k in 16:
			@warning_ignore("integer_division")
			var q := p + way.rotated((k + 1) / 2 * (1 if k % 2 else -1) * TAU / 16.0) * r * f
			if blocked(q, 0.225) or not same_level(q, p):
				continue
			var pts := find_path(from, q)
			if pts.size() > 0 and pts[-1].distance_to(q) < 0.2:
				return pts
			tries += 1
			if tries >= 10:
				return PackedVector2Array()
	return PackedVector2Array()


func avoid(p: Vector2, dir: Vector2) -> void:
	## Le joueur est resté coincé ici : on écarte la case visée pour les prochains trajets.
	var q := Vector2i((p + dir.normalized() * 0.7).round())
	if maxi(absi(q.x), absi(q.y)) <= _half and _astar.has_point(_id(q.x, q.y)):
		_astar.set_point_disabled(_id(q.x, q.y), true)
		_avoided[_id(q.x, q.y)] = Time.get_ticks_msec() + AVOID_MS


func _forgive() -> void:
	## Une case écartée redevient praticable au bout d'un moment : ce qui gênait (un habitant, souvent) est reparti.
	for id: int in _avoided.keys():
		if Time.get_ticks_msec() > int(_avoided[id]):
			_avoided.erase(id)
			if _astar.has_point(id):
				_astar.set_point_disabled(id, false)


func _clear(a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.42))
	var prev := INF                          # hauteur du pas précédent, inconnue tant que le terrain est banal
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		if touches(p, 0.26):
			return false
		if _plain(p.x, p.y):
			prev = INF
			continue
		if prev == INF:
			var o := a.lerp(b, float(k - 1) / n)
			prev = height(o.x, o.y)
		for f: float in [0.5, 0.0]:          # près de l'eau ou des falaises, on regarde deux fois plus souvent
			var q := a.lerp(b, (k - f) / n)
			if not ground_ok(q.x, q.y):
				return false
			var h := height(q.x, q.y)
			if absf(h - prev) > 0.27 or h < -0.05:
				return false
			prev = h
	return true
