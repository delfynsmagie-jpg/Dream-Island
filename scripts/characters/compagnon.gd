class_name Compagnon
extends Node3D
## Un compagnon qui suit quelqu'un : le joueur de ce téléphone, ou un ami. Il marche dans ses pas, s'assoit quand on
## s'arrête, s'endort quand on s'attarde. Chaque téléphone l'anime de son côté : rien ne circule sauf son allure.

enum Etat { SUIT, FLANE, VA, OCCUPE }

const SIZE := 1.2                    ## un peu plus grand que nature : on le voit bien sur un petit écran
const NEAR := 1.15                   ## distance à laquelle il s'arrête
const LOST := 9.5                    ## plus loin, il rejoint son maître d'un bond magique
const PROUE := Vector3(0, 0.13, 0.44)        ## sa place à bord du petit bateau
const CRUMB := 0.32                  ## un repère tous les trente centimètres : il passe où l'on est passé

signal arrived                       ## arrivé au point demandé par go_to()

var bete: Bete
var master: Node3D                   ## Player ou Ami
var walk: WalkMap
var fx: Effects
var mine := false
var big := 1.0                       ## un dragon qui grandit prend de la place : il se tient un peu plus loin
var state := Etat.SUIT
var speed := 0.0
var dir := Vector2(0, 1)
var hold := 0.0                      ## secondes pendant lesquelles il ne bouge pas (caresse, repas)
var bed := Vector2.INF               ## panier où dormir, quand il y en a un
var bed_y := 0.0
var bubble: Bulle

var _trail := PackedVector2Array()
var _goal := Vector2.INF
var _home := Vector2.INF             ## centre de sa promenade, s'il reste à la maison
var _path := PackedVector2Array()
var _pi := 0
var _still := 0.0                    ## depuis combien de temps son maître ne bouge plus
var _whim := 3.0
var _far := 0.0
var _jump := {}
var _speed_max := 2.0
var _crew := false                   ## à bord du petit bateau, assis à la proue
var _last := Vector2.INF
var _rng := RandomNumberGenerator.new()


static func make(kind: String, colors: Array, m: Node3D, w: WalkMap, e: Effects, own := false, big_ := 1.0) -> Compagnon:
	var c := Compagnon.new()
	c.master = m
	c.walk = w
	c.fx = e
	c.mine = own
	c.big = big_
	c.bete = Bete.make(kind, colors, SIZE * big_)
	c.add_child(c.bete)
	c.bete.shine(own)
	c.bubble = Bulle.new()
	c.bubble.position.y = c.bete.height() + 0.30
	c.add_child(c.bubble)
	c._rng.randomize()
	c._whim = c._rng.randf_range(2.0, 5.0)
	return c


func pos2() -> Vector2:
	return Vector2(global_position.x, global_position.z)


func _master2() -> Vector2:
	return Vector2(master.global_position.x, master.global_position.z)


func _master_dir() -> Vector2:
	return Vector2(sin(master.rotation.y), cos(master.rotation.y))


func floats() -> bool:
	## Le baleineau nage dans l'air : ni l'eau ni le vide ne l'arrêtent.
	return bete.infos.has("nage")


func _floor(p: Vector2) -> float:
	## Hauteur du sol sous ses pattes ; pour qui nage dans l'air, celle de l'eau quand il y en a.
	var y := walk.height(p.x, p.y)
	return maxf(y, walk.water_y(p.x, p.y)) if floats() and walk.data != null else y


func place(p: Vector2, face := Vector2.ZERO) -> void:
	## Pose l'animal ici, tout de suite.
	global_position = Vector3(p.x, _floor(p), p.y)
	if face != Vector2.ZERO:
		dir = face.normalized()
	rotation.y = atan2(dir.x, dir.y)
	_trail.clear()
	_path.clear()
	_jump.clear()
	_goal = Vector2.INF
	state = Etat.SUIT if _home == Vector2.INF else Etat.FLANE
	speed = 0.0


func live_at(center: Vector2) -> void:
	## Il reste à la maison : il se promène autour de ce point et ne suit personne.
	_home = center
	state = Etat.FLANE


func rejoin(magic := true) -> void:
	## Réapparaît tout près de son maître : après un voyage, une rivière, une falaise.
	var o := _master2()
	var back := -_master_dir()
	var best := Vector2.INF
	for a: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.2, -2.2, PI]:
		for r: float in [1.0, 0.75]:
			var q := o + back.rotated(a) * r
			if not walk.blocked(q, 0.15) and absf(walk.height(q.x, q.y) - master.global_position.y) < 0.6:
				best = q
				break
		if best != Vector2.INF:
			break
	if best == Vector2.INF:
		return                           # pas de place ici : il attend le prochain pas
	place(best, o - best)
	_far = 0.0
	if magic and is_visible_in_tree():
		fx.burst("etoile", global_position + Vector3(0, 0.25, 0), 6)
		bete.hop(1)


func go_to(p: Vector2) -> bool:
	## L'envoie à un endroit précis (balle, trouvaille). Vrai s'il sait y aller.
	var pts := walk.find_path(pos2(), p)
	if pts.is_empty():
		if pos2().distance_to(p) > 4.0:
			return false
		pts = PackedVector2Array([p])
	_path = pts
	_pi = 0
	_goal = p
	state = Etat.VA
	bete.pose = Bete.Pose.DEBOUT
	return true


func busy(on: bool) -> void:
	## Pendant une scène (il creuse, il mange), c'est le système qui le dirige.
	state = Etat.OCCUPE if on else (Etat.SUIT if _home == Vector2.INF else Etat.FLANE)
	_trail.clear()
	speed = 0.0


func _master_state() -> Dictionary:
	## {nage, assis, dort, roule, v}
	if master is Player:
		var p: Player = master
		return {"nage": p.swimming or p.diving, "assis": p.sitting, "dort": p.avatar.base_loop == "sleep", "v": p.speed, "air": not p.over.is_empty()}
	var a: Ami = master
	var pose: String = a.state.get("pose", "idle")
	return {"nage": pose in ["swim", "float"], "assis": int(a.state.get("etat", 0)) & Ami.Etat.ASSIS != 0, "dort": pose == "sleep", "v": a.speed, "air": false}


func _process(delta: float) -> void:
	## Comme son maître : deux petits pas si l'image a duré. Il ne reste jamais à la traîne sur un téléphone lent.
	delta = minf(delta, 0.1)
	if delta > 0.05:
		_advance(delta * 0.5)
		_advance(delta * 0.5)
	else:
		_advance(delta)


func _advance(delta: float) -> void:
	if walk == null or not is_instance_valid(master) or not is_visible_in_tree():
		return
	hold = maxf(0.0, hold - delta)
	if _home == Vector2.INF and state in [Etat.SUIT, Etat.VA]:
		var boat: Monture = master.ride
		if boat != null and boat.id == "bateau":
			_embark(boat, delta)
			return
		if _crew:
			_crew = false
			rejoin(false)                # on débarque ensemble
	if not _jump.is_empty():
		_fly(delta)
	elif state == Etat.VA:
		_travel(delta)
	elif state == Etat.OCCUPE:
		speed = lerpf(speed, 0.0, 1.0 - exp(-delta * 10.0))
	elif state == Etat.FLANE:
		_stroll(delta)
	else:
		_follow(delta)
	bete.speed = speed
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-delta * 9.0))


func _embark(boat: Monture, delta: float) -> void:
	## Son maître a pris la mer : il saute à bord et s'installe à l'avant, le nez au vent.
	if not _crew:
		_crew = true
		_trail.clear()
		_path.clear()
		_jump.clear()
		_goal = Vector2.INF
		state = Etat.SUIT
		_still = 0.0
		bete.look_away()
		bete.joy = 1.0
	_still += delta
	var m := boat.global_transform
	global_position = m * PROUE
	dir = Vector2(m.basis.z.x, m.basis.z.z).normalized()
	rotation.y = atan2(dir.x, dir.y)
	speed = 0.0
	bete.speed = 0.0
	bete.pose = Bete.Pose.ASSIS if _still < 60.0 else Bete.Pose.COUCHE


func _step(to: Vector2, v: float, delta: float) -> bool:
	## Un pas vers ce point. Vrai une fois arrivé.
	var p := pos2()
	var d := to - p
	var l := d.length()
	if l < 0.12:
		return true
	speed = lerpf(speed, v, 1.0 - exp(-delta * 7.0))
	dir = dir.lerp(d / l, 1.0 - exp(-delta * 11.0)).normalized()
	var n := p + d / l * minf(speed * delta, l)
	var y := _floor(n)
	global_position = Vector3(n.x, lerpf(global_position.y, y, 1.0 - exp(-delta * (5.0 if floats() else 16.0))), n.y)
	return l < 0.16


func _follow(delta: float) -> void:
	var o := _master2()
	var ms := _master_state()
	var p := pos2()
	var far := p.distance_to(o)
	if _last != Vector2.INF and _last.distance_to(o) > 5.0:
		rejoin()                         # téléporté : porte, voyage, réveil
		_last = o
		return
	_last = o
	if (ms.nage or ms.air) and not floats():
		# il ne sait pas nager : il attend au bord et ne quitte pas son maître des yeux
		_trail.clear()
		_rest(delta, Bete.Pose.ASSIS)
		bete.look_at_point(master.global_position + Vector3(0, 0.5, 0))
		return
	if _trail.is_empty() or _trail[-1].distance_to(o) > CRUMB:
		_trail.append(o)
		if _trail.size() > 90:
			_trail.remove_at(0)
	_still = _still + delta if float(ms.v) < 0.15 else 0.0
	if hold > 0.0:
		speed = lerpf(speed, 0.0, 1.0 - exp(-delta * 10.0))
		return
	# trop loin, ou de l'autre côté d'une falaise : il rejoint d'un coup
	var cliff := absf(master.global_position.y - global_position.y) > 1.3 and far < 3.5
	_far = _far + delta if far > LOST or cliff else 0.0
	if far > LOST * 1.7 or _far > 1.2:
		rejoin()
		return
	var near := NEAR * (1.0 + (big - 1.0) * 0.55)
	if far > near + (0.5 if _still > 0.4 else 0.15):
		_wake()
		# il coupe les virages quand rien ne gêne, sinon il suit la trace
		while _trail.size() > 1 and (p.distance_to(_trail[0]) < 0.30 or p.distance_to(_trail[1]) < p.distance_to(_trail[0])):
			_trail.remove_at(0)
		var to := _trail[0]
		if p.distance_to(to) > 0.75 and _gap(p, to):
			_leap(to)
			return
		_speed_max = maxf(1.0, float(ms.v) * 1.12 + 0.35)
		_step(to, clampf((far - near * 0.7) * 2.1, 0.7, _speed_max + clampf(far - 2.6, 0.0, 3.0)), delta)
		if p.distance_to(to) < 0.2 and _trail.size() > 1:
			_trail.remove_at(0)
		return
	_trail.clear()
	if ms.dort:
		_rest(delta, Bete.Pose.DORT)
	elif ms.assis:
		_rest(delta, Bete.Pose.COUCHE if _still < 25.0 else Bete.Pose.DORT)
	elif _still < 1.4:
		_rest(delta, Bete.Pose.DEBOUT)
		dir = dir.lerp((o - p).normalized(), 1.0 - exp(-delta * 3.0)).normalized()
	else:
		_idle(delta, o)


func _gap(a: Vector2, b: Vector2) -> bool:
	## Y a-t-il de l'eau ou un vide entre ces deux points ?
	if floats():
		return false
	var n := maxi(2, ceili(a.distance_to(b) / 0.2))
	for k in range(1, n):
		var q := a.lerp(b, float(k) / n)
		if not walk.ground_ok(q.x, q.y):
			return true
	return false


func _leap(to: Vector2) -> void:
	_jump = {"a": pos2(), "b": to, "ya": global_position.y, "yb": walk.height(to.x, to.y), "t": 0.0, "T": clampf(pos2().distance_to(to) / 5.0, 0.32, 1.1)}
	bete.joy = 1.0


func _fly(delta: float) -> void:
	_jump.t += delta / float(_jump.T)
	var k: float = minf(_jump.t, 1.0)
	var q: Vector2 = (_jump.a as Vector2).lerp(_jump.b, k)
	global_position = Vector3(q.x, lerpf(_jump.ya, _jump.yb, k) + sin(k * PI) * (0.35 + 0.12 * (_jump.a as Vector2).distance_to(_jump.b)), q.y)
	dir = ((_jump.b as Vector2) - (_jump.a as Vector2)).normalized()
	speed = 3.0
	if k >= 1.0:
		_jump.clear()
		fx.burst("poussiere", global_position, 3)


func _wake() -> void:
	if bete.pose != Bete.Pose.DEBOUT:
		bete.pose = Bete.Pose.DEBOUT
	bete.eating = false
	bete.look_away()


func _rest(delta: float, pose: Bete.Pose) -> void:
	speed = lerpf(speed, 0.0, 1.0 - exp(-delta * 9.0))
	bete.pose = pose


func _idle(delta: float, o: Vector2) -> void:
	## Son maître ne bouge plus : il s'occupe, puis se couche, puis s'endort.
	_whim -= delta
	speed = lerpf(speed, 0.0, 1.0 - exp(-delta * 9.0))
	if _still > 45.0:
		bete.pose = Bete.Pose.DORT
		return
	if _still > 18.0:
		bete.pose = Bete.Pose.COUCHE
		return
	if _whim > 0.0:
		return
	_whim = _rng.randf_range(2.6, 5.5)
	bete.eating = false
	var r := _rng.randf()
	if r < 0.42:
		bete.pose = Bete.Pose.ASSIS
		bete.look_at_point(master.global_position + Vector3(0, 0.9, 0))
	elif r < 0.62:
		bete.pose = Bete.Pose.DEBOUT
		bete.eating = true               # il renifle le sol
	elif r < 0.80:
		bete.pose = Bete.Pose.DEBOUT
		bete.look_away()
		var q := o + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.8, 1.5)
		if not walk.blocked(q, 0.18) and absf(walk.height(q.x, q.y) - global_position.y) < 0.3 and not _gap(pos2(), q):
			_goal = q
			_path = PackedVector2Array([q])
			_pi = 0
			state = Etat.VA
			_speed_max = 0.9
	else:
		bete.pose = Bete.Pose.DEBOUT
		bete.hop(2)


func _travel(delta: float) -> void:
	## Va où on l'a envoyé, puis le dit.
	if _pi >= _path.size():
		speed = lerpf(speed, 0.0, 1.0 - exp(-delta * 12.0))
		_goal = Vector2.INF
		state = Etat.SUIT if _home == Vector2.INF else Etat.FLANE
		_trail.clear()
		arrived.emit()
		return
	if _step(_path[_pi], _speed_max, delta):
		_pi += 1


func run_at(v: float) -> void:
	_speed_max = v


func _stroll(delta: float) -> void:
	## À la maison, sans maître à suivre : petite promenade, sieste, et dodo la nuit.
	if hold > 0.0:
		speed = lerpf(speed, 0.0, 1.0 - exp(-delta * 10.0))
		return
	var night := not Clock.is_between(7.0, 21.0)
	if night and bed != Vector2.INF:
		if pos2().distance_to(bed) > 0.9:
			if go_to(bed):
				_speed_max = 0.9
			return
		# le panier est un obstacle pour les autres : lui, il saute dedans
		if pos2().distance_to(bed) > 0.14:
			_step(bed, 0.8, delta)
		else:
			var k := 1.0 - exp(-delta * 8.0)
			global_position = global_position.lerp(Vector3(bed.x, bed_y, bed.y), k)
			_rest(delta, Bete.Pose.DORT)
		return
	speed = lerpf(speed, 0.0, 1.0 - exp(-delta * 9.0))
	_whim -= delta
	if _whim > 0.0:
		return
	_whim = _rng.randf_range(3.0, 9.0)
	bete.eating = false
	if night:
		bete.pose = Bete.Pose.DORT
		return
	var r := _rng.randf()
	if r < 0.45:
		var q := _home + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.4, 1.9)
		if not walk.blocked(q, 0.18) and go_to(q):
			_speed_max = _rng.randf_range(0.7, 1.2)
	elif r < 0.70:
		bete.pose = Bete.Pose.ASSIS
	elif r < 0.90:
		bete.pose = Bete.Pose.COUCHE
	else:
		bete.hop(1)
