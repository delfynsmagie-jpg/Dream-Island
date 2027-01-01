class_name Palet
extends Foot
## Le palet : trois contre trois, sur la glace. Les règles sont celles du foot géant ; le palet, lui, ne quitte jamais la glace, file loin et rebondit
## fort, et nous, on ne s'arrête pas tout de suite.


class Disque extends BallonGeant:
	## Un palet : plat, lourd, et presque rien ne le freine.
	func _init(tints := {}) -> void:
		r = 0.36
		ball = MeshInstance3D.new()
		ball.mesh = Modeles.mesh("maison_patinoire", "palet")
		ball.material_override = LieuSpecial.neon(tints)
		add_child(ball)
		p = Vector3.ZERO

	func put(at: Vector2, _high := -1.0) -> void:
		p = Vector3(at.x, 0.0, at.y)
		v = Vector3.ZERO
		quiet = 0.0
		position = p

	func grounded() -> bool:
		return true

	func step(delta: float) -> int:
		v.y = 0.0
		var g := super(delta)
		p.y = 0.0
		position = p
		# sur la glace, presque rien ne freine
		v.x *= exp(delta * 0.30)
		v.z *= exp(delta * 0.30)
		ball.basis = Basis(Vector3.UP, ball.get_meta("tour", 0.0))
		ball.set_meta("tour", fposmod(float(ball.get_meta("tour", 0.0)) + delta * Vector2(v.x, v.z).length() * 0.8, TAU))
		return g


func _prepare(d: Dictionary) -> void:
	super(d)
	pad.keys.erase("lob")
	pad.keys.tir.tex = Style.icon("patin_glace")
	for c in pals:
		c.pace *= 1.08


func _make_ball(tints: Dictionary) -> BallonGeant:
	return Disque.new(tints)


func drive() -> Vector2:
	## Sur la glace, l'élan vient doucement, et il reste.
	var ice := stade as LieuPatinoire
	var want := super()
	var out := ice.glide(want if may_move() else Vector2.ZERO, minf(get_process_delta_time(), 0.1))
	ice.scratch(main.player.pos2(), main.player.dir, main.player.speed, main.fx, get_process_delta_time())
	return out if running and not held else Vector2.ZERO


func _kick(b: BallonGeant, way: Vector2, force: float, _up: float) -> void:
	super(b, way, force * 1.06, 0.0)
	b.p.y = 0.0


func tune() -> String:
	return "course" if phase == "jeu" else "ville_fete"
