class_name JeuEquipe
extends PartieRecre
## Deux équipes sur la place de l'Étoile, autour de la fontaine : les Soleils à l'ouest, les Lunes à l'est.
## Les places libres sont prises par des habitants. À plusieurs, celui qui a lancé la partie les fait bouger et compte les points.

const C := Vector2(0.0, 9.0)         ## le milieu de la place
const R := 11.3
const TROU := 3.35                   ## la fontaine
const CAMPS := [Vector2(-9.5, 9.0), Vector2(9.5, 9.0)]
const COULEURS := [SOLEIL, LUNE]

var sides := {}                      ## joueur -> équipe
var side := 0                        ## la mienne
var per_team := 4
var bibs: Array[Node3D] = []

var _tell := 0.0


func _prepare(d: Dictionary) -> void:
	for id: Variant in Protocole.dict(d.get("camps")):
		sides[int(id)] = clampi(int(d.camps[id]), 0, 1)
	for id: int in crew:
		if not sides.has(id):
			sides[id] = 0
	side = sides.get(recess.me(), 0)
	var who: Array = d.get("qui", [])
	var free := [per_team - _players(0).size(), per_team - _players(1).size()]
	if who.is_empty():
		who = recess.players(maxi(0, free[0]) + maxi(0, free[1]))
	var n := 0
	for k in 2:
		for j in maxi(0, free[k]):
			if n >= who.size():
				break
			var c := Copain.make(main, who[n], _start(k, _players(k).size() + j), Vector2(1 if k == 0 else -1, 0))
			c.team = k
			pals.append(c)
			_bib(c, k)
			n += 1
	for id: int in crew:
		var body: Node3D = main.player if id == recess.me() else friend(id)
		if body:
			_bib(body, sides[id])
	_field(d)


func _players(k: int) -> Array:
	return crew.filter(func(id: int) -> bool: return int(sides.get(id, 0)) == k)


func _field(_d: Dictionary) -> void:
	pass


func _start(k: int, j: int) -> Vector2:
	## La ligne de départ d'une équipe, devant son camp.
	var s := -1.0 if k == 0 else 1.0
	return C + Vector2(s * 9.3, [0.0, -1.7, 1.7, 3.3][j % 4])


func my_start() -> Array:
	return [_start(side, maxi(0, _players(side).find(recess.me()))), Vector2(1 if side == 0 else -1, 0)]


func _bib(body: Node3D, k: int) -> void:
	var r := ring(COULEURS[k], 0.52)
	body.add_child(r)
	bibs.append(r)


func _exit_tree() -> void:
	for b in bibs:
		if is_instance_valid(b):
			b.queue_free()
	bibs.clear()
	main.player.pace = 1.0
	super()


func inside(p: Vector2, pad := 0.0) -> bool:
	var l := p.distance_to(C)
	return l < R - pad and l > TROU + pad


func random_spot(pad := 0.6) -> Vector2:
	for k in 40:
		var p := C + Vector2.from_angle(randf() * TAU) * sqrt(randf_range((TROU + pad) * (TROU + pad), (R - pad) * (R - pad)))
		if not main.walk.blocked(p, 0.35):
			return p
	return C + Vector2(0, 6.4)


func bodies() -> Array:
	## Tout le monde : [clé, équipe, place, copain ou null].
	var l := []
	for id: int in crew:
		l.append([str(id), int(sides.get(id, 0)), spot_of(id), null])
	for k in pals.size():
		l.append(["b%d" % k, pals[k].team, pals[k].at, pals[k]])
	return l


func left_by(id: int) -> void:
	sides.erase(id)
	super(id)


# --- à plusieurs ------------------------------------------------------------------------------------------------------------------------

func _spread(delta: float, every := 0.17) -> bool:
	## Il est temps de dire aux autres où sont les habitants.
	if alone() or not boss:
		return false
	_tell -= delta
	if _tell > 0.0:
		return false
	_tell = every
	var b := PackedByteArray()
	b.resize(pals.size() * 4)
	for k in pals.size():
		b.encode_s16(k * 4, roundi(pals[k].at.x * 100.0))
		b.encode_s16(k * 4 + 2, roundi(pals[k].at.y * 100.0))
	recess.tell({"e": "suite", "t": snappedf(t, 0.1), "b": b})
	return true


func _follow_boss(d: Dictionary) -> void:
	t = Protocole.real(d.get("t"), 0.0, limit)
	var b: Variant = d.get("b")
	if b is PackedByteArray and b.size() == pals.size() * 4:
		for k in pals.size():
			pals[k].job["p"] = Vector2(b.decode_s16(k * 4) / 100.0, b.decode_s16(k * 4 + 2) / 100.0)


func _drift(delta: float) -> void:
	for c in pals:
		c.follow(c.job.get("p", c.at), delta)


func _apart(delta: float) -> void:
	## Les habitants ne se marchent pas dessus.
	for a in pals.size():
		for b in range(a + 1, pals.size()):
			var d := pals[a].at - pals[b].at
			var l := d.length()
			if l < 0.62 and l > 0.01:
				var push := d / l * (0.62 - l) * minf(1.0, delta * 6.0)
				pals[a].at = main.walk.slide(pals[a].at, push, Copain.LARGE)
				pals[b].at = main.walk.slide(pals[b].at, -push, Copain.LARGE)


# --- affichage --------------------------------------------------------------------------------------------------------------------------------

func _emblem(c: Vector2, k: int, r := 20.0) -> void:
	## Le petit signe d'une équipe : un soleil, ou un croissant.
	draw_circle(c, r, COULEURS[k], true, -1.0, true)
	if k == 0:
		for j in 8:
			var a := TAU * j / 8.0
			draw_line(c + Vector2.from_angle(a) * r * 0.58, c + Vector2.from_angle(a) * r * 0.82, Color.WHITE, r * 0.16, true)
		draw_circle(c, r * 0.40, Color.WHITE, true, -1.0, true)
	else:
		var pts := PackedVector2Array()
		for j in 19:
			pts.append(c + Vector2.from_angle(0.92 + (TAU - 1.84) * j / 18.0) * r * 0.66)
		for j in 15:
			pts.append(c + Vector2(r * 0.30, 0) + Vector2.from_angle(TAU - 1.36 - (TAU - 2.72) * j / 14.0) * r * 0.52)
		if not Geometry2D.triangulate_polygon(pts).is_empty():
			draw_colored_polygon(pts, Color.WHITE)
