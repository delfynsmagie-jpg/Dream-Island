class_name BallonGeant
extends Node3D
## Un ballon plus grand que nous : il roule, il rebondit, il freine sur l'herbe. Sa place se compte depuis le milieu du terrain.

const R := 0.62
const PESE := 15.0
const VMAX := 16.0

var r := R                           ## son rayon ; le palet de la patinoire est plus petit
var p := Vector3(0, R, 0)
var v := Vector3.ZERO
var ouvert := true                   ## les buts laissent passer le ballon ; sinon, le terrain est fermé tout autour
var ball: MeshInstance3D
var quiet := 0.0                     ## depuis combien de temps il ne bouge plus

var _bang := 0.0


func _init(tints := {}) -> void:
	ball = MeshInstance3D.new()
	ball.mesh = Modeles.mesh("lieu_stade", "ballon")
	ball.material_override = LieuSpecial.neon(tints)
	add_child(ball)


func _ready() -> void:
	position = p


func put(at: Vector2, high := -1.0) -> void:
	p = Vector3(at.x, high if high >= 0.0 else r, at.y)
	v = Vector3.ZERO
	quiet = 0.0
	position = p


func at2() -> Vector2:
	return Vector2(p.x, p.z)


func grounded() -> bool:
	return p.y <= r + 0.02 and absf(v.y) < 0.6


func step(delta: float) -> int:
	## Un petit pas. Rend 1 si le ballon entre dans le but de droite, -1 dans celui de gauche, 0 sinon.
	_bang = maxf(0.0, _bang - delta)
	v.y -= PESE * delta
	p += v * delta
	var goal := 0
	if p.y < r:
		p.y = r
		if v.y < -1.6:
			_thud(-v.y)
			v.y = -v.y * 0.56
			v.x *= 0.90
			v.z *= 0.90
		else:
			v.y = 0.0
	var brake := 0.55 if grounded() else 0.10
	v.x *= exp(-delta * brake)
	v.z *= exp(-delta * brake)
	var lz := LieuStade.FZ - r + 0.10
	if absf(p.z) > lz:
		p.z = lz * signf(p.z)
		v.z = -absf(v.z) * signf(p.z) * 0.76
		_thud(absf(v.z))
	var lx := LieuStade.FX - r + 0.10
	if absf(p.x) > lx:
		var inside := ouvert and absf(p.z) < LieuStade.BUT - 0.18 and p.y < LieuStade.HAUT - 0.12
		if inside:
			if absf(p.x) > LieuStade.FX + r * 0.35:
				goal = int(signf(p.x))
			if absf(p.x) > LieuStade.FX + 0.72:
				p.x = (LieuStade.FX + 0.72) * signf(p.x)
				v *= 0.25                # le filet l'arrête
		else:
			p.x = lx * signf(p.x)
			v.x = -absf(v.x) * signf(p.x) * 0.76
			_thud(absf(v.x))
	if ouvert and p.y < LieuStade.HAUT + r:
		for sx: int in [-1, 1]:
			for sz: int in [-1, 1]:
				# les poteaux renvoient
				var d := Vector2(p.x - LieuStade.FX * sx, p.z - LieuStade.BUT * sz)
				var l := d.length()
				if l < r + 0.08 and l > 0.001:
					var n := d / l
					p.x += n.x * (r + 0.08 - l)
					p.z += n.y * (r + 0.08 - l)
					var k := v.x * n.x + v.z * n.y
					if k < 0.0:
						v.x -= 1.7 * k * n.x
						v.z -= 1.7 * k * n.y
						_thud(absf(k))
	var flat := Vector2(v.x, v.z)
	if flat.length() > VMAX:
		flat = flat.normalized() * VMAX
		v.x = flat.x
		v.z = flat.y
	quiet = quiet + delta if flat.length() < 0.35 else 0.0
	position = p
	if flat.length() > 0.01:
		ball.global_rotate(Vector3(flat.y, 0, -flat.x).normalized(), flat.length() / r * delta)
	return goal


func _thud(force: float) -> void:
	if force > 2.2 and _bang <= 0.0:
		_bang = 0.12
		Son.play("rebond", clampf(-16.0 + force * 1.3, -16.0, -4.0), randf_range(0.62, 0.74))


func push(from: Vector2, n: Vector2, speed: float) -> void:
	## Quelqu'un court dedans : le ballon part devant lui, jamais moins vite que lui.
	var d := r + 0.30 - Vector2(p.x - from.x, p.z - from.y).length()
	p.x += n.x * maxf(d, 0.0)
	p.z += n.y * maxf(d, 0.0)
	var k := v.x * n.x + v.z * n.y
	var want := speed + 1.1
	if k < want:
		v.x += n.x * (want - k)
		v.z += n.y * (want - k)
