class_name Bestiole
extends Node3D
## Un animal de la ferme : il se promène autour de sa maison, broute ou picore, et rentre la nuit ou quand il pleut.
## Chaque téléphone le promène à sa façon : seuls son nom, sa robe et son humeur sont les mêmes pour tous.

var key := ""                        ## « numéro du bâtiment:rang »
var kind := ""
var bete: Bete
var walk: WalkMap
var inter: Interactable
var center := Vector2.ZERO           ## devant la maison
var door := Vector2.ZERO             ## là où il rentre
var reach := 3.0
var speed := 0.0
var dir := Vector2(0, 1)
var hold := 0.0
var inside := false                  ## rentré : on ne le voit plus (les poules), ou couché sous l'abri (les moutons)
var going_in := false

var _goal := Vector2.INF
var _wait := 0.0
var _late := 0.0
var _skip := 0.0
var _rng := RandomNumberGenerator.new()


func setup(k: String, species: String, colors: Array, size: float, w: WalkMap) -> void:
	key = k
	kind = species
	walk = w
	_rng.randomize()
	bete = Bete.make(species, colors, size)
	add_child(bete)
	_wait = _rng.randf_range(0.5, 5.0)
	dir = Vector2.from_angle(_rng.randf() * TAU)


func pos2() -> Vector2:
	return Vector2(global_position.x, global_position.z)


func place(p: Vector2) -> void:
	global_position = Vector3(p.x, walk.height(p.x, p.y), p.y)
	rotation.y = atan2(dir.x, dir.y)
	_goal = Vector2.INF


func scare(from: Vector2) -> void:
	## On lui court dessus : il s'écarte en battant des ailes.
	if hold > 0.0 or inside:
		return
	var away := (pos2() - from).normalized()
	for a: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var q := pos2() + away.rotated(a) * _rng.randf_range(1.0, 1.7)
		if _free(q):
			_goal = q
			break
	bete.joy = 1.0
	bete.pose = Bete.Pose.DEBOUT
	bete.eating = false
	_wait = 0.0
	_late = 0.0
	speed = 2.2


func _free(q: Vector2) -> bool:
	return not walk.blocked(q, 0.18) and absf(walk.height(q.x, q.y) - global_position.y) < 0.35 and _open(q)


func _open(q: Vector2) -> bool:
	var p := pos2()
	var n := maxi(1, ceili(p.distance_to(q) / 0.3))
	for k in range(1, n):
		var m := p.lerp(q, float(k) / n)
		if walk.blocked(m, 0.16):
			return false
	return true


func life(delta: float, home_time: bool, far: float) -> void:
	## Appelé par la ferme. « home_time » : il fait nuit, ou il pleut.
	_skip += delta
	if far > 24.0 and _skip < 0.12:
		return
	delta = minf(_skip, 0.25)
	_skip = 0.0
	hold = maxf(0.0, hold - delta)
	if hold > 0.0:
		speed = lerpf(speed, 0.0, 1.0 - exp(-delta * 10.0))
	elif home_time != inside:
		_change(home_time)
	if _goal != Vector2.INF and hold <= 0.0:
		_advance(delta)
	elif hold <= 0.0:
		speed = lerpf(speed, 0.0, 1.0 - exp(-delta * 8.0))
		if not inside:
			_wait -= delta
			if _wait <= 0.0:
				_choose()
	bete.speed = speed
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-delta * 7.0))
	inter.pos = global_position


func _change(home_time: bool) -> void:
	if home_time:
		if not going_in:
			going_in = true
			_goal = door
			_late = 0.0
			bete.pose = Bete.Pose.DEBOUT
			bete.eating = false
	else:
		inside = false
		going_in = false
		visible = true
		inter.enabled = true
		bete.pose = Bete.Pose.DEBOUT
		_wait = _rng.randf_range(0.5, 3.0)


func sleep_now() -> void:
	## Nuit ou pluie au moment du chargement : il est déjà rentré.
	place(door)
	_arrive_home()
	bete.settle()


func _arrive_home() -> void:
	inside = true
	going_in = false
	_goal = Vector2.INF
	speed = 0.0
	if bete.infos.has("deux"):
		visible = false                  # au chaud, derrière la porte ronde
		inter.enabled = false
	else:
		bete.pose = Bete.Pose.DORT


func _advance(delta: float) -> void:
	var p := pos2()
	var d := _goal - p
	var l := d.length()
	_late += delta
	if l < 0.12 or _late > 9.0:
		if going_in:
			if _late > 9.0:
				place(door)              # quelque chose bouche le passage : on ne le laisse pas dehors toute la nuit
			_arrive_home()
			return
		_goal = Vector2.INF
		_wait = _rng.randf_range(1.5, 6.5)
		_mood()
		return
	var cruise := (0.62 if bete.infos.has("deux") else 0.55) * (1.7 if going_in or bete.joy > 0.3 else 1.0)
	speed = lerpf(speed, cruise, 1.0 - exp(-delta * 5.0))
	dir = dir.lerp(d / l, 1.0 - exp(-delta * 6.0)).normalized()
	var n := p + d / l * minf(speed * delta, l)
	if not going_in and walk.blocked(n, 0.14):
		_goal = Vector2.INF
		_wait = 0.6
		return
	global_position = Vector3(n.x, lerpf(global_position.y, walk.height(n.x, n.y), 1.0 - exp(-delta * 14.0)), n.y)


func _choose() -> void:
	_late = 0.0
	bete.eating = false
	bete.pose = Bete.Pose.DEBOUT
	for t in 5:
		var q := center + Vector2.from_angle(_rng.randf() * TAU) * reach * sqrt(_rng.randf())
		if _free(q) and q.distance_to(pos2()) > 0.5:
			_goal = q
			return
	_wait = _rng.randf_range(1.0, 3.0)
	_mood()


func _mood() -> void:
	## Arrivé quelque part : il picore, regarde autour de lui, ou se pose un moment.
	var r := _rng.randf()
	if r < 0.52:
		bete.eating = true
	elif r < 0.70:
		bete.pose = Bete.Pose.COUCHE
		_wait += 4.0
