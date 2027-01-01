class_name Copain
extends Node3D
## Un habitant qui joue avec nous à la récré. C'est la partie qui le mène : il court, se cache, cherche ou porte un fanion.

const LARGE := 0.24                  ## place qu'il prend au sol

var main: Main
var sol: WalkMap
var who := ""
var nom := ""
var rig: HabitantRig
var team := -1
var at := Vector2.ZERO
var face := Vector2(0, 1)
var pace := 3.4                      ## mètres par seconde
var speed := 0.0
var frozen := 0.0                    ## il ne bouge plus : touché, surpris, en train de compter
var goal := Vector2.INF
var path := PackedVector2Array()
var words := ""
var words_left := 0.0
var job := {}                        ## ce que la partie retient sur lui

var _k := 0
var _hop := -1.0
var _high := 0.5
var _stuck := 0.0


static func make(m: Main, w: String, p: Vector2, f := Vector2(0, 1), home: Node3D = null, ground: WalkMap = null) -> Copain:
	## home et ground : dans une salle à part, le nœud où le poser et le sol où il marche.
	var c := Copain.new()
	c.main = m
	c.sol = ground if ground else m.walk
	c.who = w
	c.nom = Db.habitants[w].nom
	c.name = "Copain_" + w
	(home if home else m.world).add_child(c)
	c.rig = HabitantRig.new()
	c.add_child(c.rig)
	c.rig.build(Db.habitants[w])
	c.rig.dress(Saison.of())
	c.rig.set_expression("content", 600.0)
	c.put(p, f)
	return c


func put(p: Vector2, f := Vector2.ZERO) -> void:
	at = p
	if f != Vector2.ZERO:
		face = f.normalized()
	rotation.y = atan2(face.x, face.y)
	speed = 0.0
	stop()
	global_position = Vector3(p.x, sol.height(p.x, p.y), p.y)


func go(p: Vector2) -> bool:
	## Va là-bas par le bon chemin. Vrai s'il y en a un.
	if goal.distance_to(p) < 0.35 and not arrived():
		return true
	goal = p
	path = sol.find_path(at, p)
	_k = 0
	_stuck = 0.0
	return path.size() > 0


func stop() -> void:
	path = PackedVector2Array()
	goal = Vector2.INF
	_k = 0


func arrived() -> bool:
	return _k >= path.size()


func hop(high := 0.55) -> void:
	_hop = 0.0
	_high = high


func hopping() -> bool:
	return _hop >= 0.0


func say(t: String, seconds := 1.8) -> void:
	words = t
	words_left = seconds


func mood(e: String, seconds := 3.0) -> void:
	rig.set_expression(e, seconds)


func step(delta: float) -> void:
	## Avance sur son chemin.
	var before := at
	if frozen <= 0.0 and not arrived():
		var d := path[_k] - at
		var l := pace * delta
		if d.length() <= l:
			at = path[_k]
			_k += 1
		else:
			at += d.normalized() * l
			face = d.normalized()
	_settle(before, delta)


func steer(dir: Vector2, k: float, delta: float) -> void:
	## Avance tout droit dans cette direction, en glissant le long des obstacles.
	stop()
	var before := at
	if frozen <= 0.0 and dir.length() > 0.05:
		at = sol.slide(at, dir.normalized() * pace * k * delta, LARGE)
		face = dir.normalized()
	_settle(before, delta)


func follow(p: Vector2, delta: float) -> void:
	## Sur le téléphone de celui qui ne mène pas : on rejoint en douceur la place reçue.
	var before := at
	at = p if at.distance_to(p) > 3.0 else at.lerp(p, 1.0 - exp(-delta * 9.0))
	var d := p - before
	if d.length() > 0.06:
		face = d.normalized()
	_settle(before, delta)


func _settle(before: Vector2, delta: float) -> void:
	frozen = maxf(0.0, frozen - delta)
	words_left = maxf(0.0, words_left - delta)
	var v := at.distance_to(before) / maxf(delta, 0.001)
	speed = lerpf(speed, minf(v, 6.0), 1.0 - exp(-delta * 14.0))
	var y := sol.height(at.x, at.y)
	if _hop >= 0.0:
		_hop += delta / 0.46
		if _hop >= 1.0:
			_hop = -1.0
		else:
			y += sin(_hop * PI) * _high
	global_position = Vector3(at.x, y, at.y)
	rotation.y = lerp_angle(rotation.y, atan2(face.x, face.y), 1.0 - exp(-delta * 12.0))
	if rig.in_action() and (speed < 0.5 or rig.on_the_run()):
		return
	if speed > 0.35:
		if rig.in_action():
			rig.stop_action()
		var runs := speed > 2.3
		rig.play_loop("run" if runs else "walk", 0.14, clampf(speed / (4.0 if runs else 1.6), 0.6, 1.4))
	else:
		rig.play_loop("idle", 0.2)
