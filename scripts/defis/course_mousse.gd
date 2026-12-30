class_name CourseMousse
extends PartieDefi
## Le Grand Parcours : courir, sauter de bloc en bloc, éviter ce qui tourne et ce qui balance. On tombe dans la mousse, jamais plus
## loin que la dernière étape. À l'arrivée, on sonne la cloche.

const POIDS := 11.5                  ## pesanteur, plus douce que la vraie
const SAUT := 4.7
const PAIE := [40, 80, 130]
const VUE := Vector3(0, 4.4, 6.5)

var lieu: LieuParcours
var pl: Player
var y := 0.0
var vy := 0.0
var ground := 0                      ## bloc sous les pieds, -1 : en l'air
var last := 0                        ## dernière étape atteinte (numéro dans trace.etapes)
var touched := 0                     ## dernier bloc touché, même un tremplin
var falls := 0
var finished := false
var robot := Callable()              ## pour les essais : rend [direction, sauter]

var _want := 0.0
var _late := 0.0                     ## on peut encore sauter juste après avoir quitté un bord
var _push := Vector2.ZERO
var _safe := 0.0
var _fly := {}
var _shade: MeshInstance3D


static func store() -> Dictionary:
	return Defis.mine().parcours


static func best(k: int) -> float:
	return float(store().temps.get(str(k), 0.0))


static func clock_text(s: float) -> String:
	return "%d min %02d" % [int(s) / 60, int(s) % 60] if s >= 60.0 else "%.1f s" % s


static func aims(k: int) -> Array:
	## Les temps à battre, trois étoiles puis deux. Un robot sans une faute met 26, 39 et 49 secondes.
	return [[34.0, 50.0], [50.0, 75.0], [64.0, 98.0]][k]


func _prepare(_d: Dictionary) -> void:
	lieu = place as LieuParcours
	pl = main.player
	lieu.draw_level(rank)
	lieu.lower_flags()
	lieu.t = 0.0
	lieu.move(0.0)
	limit = 3600.0
	word_y = 168.0
	add_pad("Glisse pour courir")
	pad.add_key("saut", "saut", Style.CIEL, 88, Vector2(132, 134), "Saute !")
	pad.hit.connect(func(_id: String) -> void: _want = 0.16)
	_shade = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.85, 0.85)
	_shade.mesh = pm
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(0.12, 0.08, 0.30, 0.60))
	g.gradient.set_color(1, Color(0.12, 0.08, 0.30, 0.0))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = g
	_shade.material_override = m
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	place.add_child(_shade)
	marks.append(_shade)
	lieu.sol.course = true
	lieu.sol.y = 0.0
	pl.aloft = true


func start_at() -> Array:
	return [Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z + LieuParcours.DEPART + 1.9), Vector2(0, -1)]


func _exit_tree() -> void:
	super()
	if is_instance_valid(lieu):
		lieu.sol.course = false
		lieu.lower_flags()
	pl.aloft = false
	pl.jump_t = -1.0


func may_move() -> bool:
	return _fly.is_empty() and not finished


func drive() -> Vector2:
	if robot.is_valid() and running and may_move():
		var r: Array = robot.call()
		if r[1]:
			_want = 0.05
		return r[0]
	return super()


func _turn(delta: float) -> void:
	if finished:
		return
	var n := maxi(1, ceili(delta / 0.034))
	for k in n:
		_step(delta / n)
		if finished:
			break
	_draw_shade()


func _step(h: float) -> void:
	pl.aloft = true                      # c'est le jeu qui tient sa hauteur, même une fois arrivé : sinon, il traverserait le dernier bloc
	lieu.move(h)
	_safe = maxf(0.0, _safe - h)
	_want = maxf(0.0, _want - h)
	if not _fly.is_empty():
		_back(h)
		return
	var sol := lieu.sol
	var p := rel()
	if ground >= 0:
		var b := sol.blocs[ground]
		var ride := Vector2(b.v.x, b.v.z) + Vector2(0, float(b.get("roule", 0.0)))
		p += ride * h                    # il nous emporte
		if b.g == "dalle" and float(b.t) < 0.0:
			b.t = 0.0
			Son.play("tic", -8.0, 0.8)
	for o: Dictionary in lieu.trace.objets:
		p += _feel(o, p, h)
	if _push.length() > 0.15:
		p = sol.slide(p + sol.origin, _push * h, Player.RADIUS) - sol.origin
		_push = _push.lerp(Vector2.ZERO, 1.0 - exp(-h * 5.0))
	pl.global_position.x = Interieur.ORIGIN.x + p.x
	pl.global_position.z = Interieur.ORIGIN.z + p.y
	# les pieds
	if ground >= 0:
		var g := sol.under(p, y + SolMousse.MARCHE)
		if g < 0:
			ground = -1
			_late = 0.12
			vy = 0.0
		else:
			ground = g
			y = move_toward(y, sol.top(g), h * 5.0)
			_reach(g)
	else:
		_late -= h
		vy -= POIDS * h
		var was := y
		y += vy * h
		if vy <= 0.0:
			var g := sol.under(p, was + 0.06)
			if g >= 0 and y <= sol.top(g):
				_land(g)
	if _want > 0.0 and (ground >= 0 or _late > 0.0) and not finished:
		_want = 0.0
		_late = 0.0
		ground = -1
		vy = SAUT
		pl.jump_t = 0.2
		pl.avatar.play_action("jump", 0.05)
		Son.play("saut", -6.0)
	if ground < 0 and pl.jump_t < 0.0 and vy < -1.5:
		pl.jump_t = 0.2                  # on tombe : plus de course dans le vide
	sol.y = y
	pl.global_position.y = Interieur.ORIGIN.y + y
	if y < LieuParcours.FOND + 0.2:
		_splash()


func _land(g: int) -> void:
	var b := lieu.sol.blocs[g]
	y = lieu.sol.top(g)
	touched = g
	if b.has("rebond"):
		vy = float(b.rebond)
		pl.avatar.play_action("jump", 0.05)
		pl.jump_t = 0.2
		Son.play("rebond", -2.0)
		main.fx.burst("etincelle", pl.global_position, 8)
		return
	vy = 0.0
	ground = g
	pl.jump_t = -1.0
	pl.avatar.stop_action()
	Son.step("herbe", false)
	_reach(g)


func _reach(g: int) -> void:
	var k: int = (lieu.trace.etapes as Array).find(g)
	if k > last:
		last = k
		lieu.raise_flag(g)
		Son.play("carillon", -5.0)
		say("Étape %d !" % k, 1.4, Color("#a8ffd0"))
		main.fx.burst("etoile", pl.global_position + Vector3(0, 1.0, 0), 10)
	if g == lieu.trace.fin and rel().y < float(lieu.sol.blocs[g].p.z) + 0.6:
		finished = true
		lieu.ring()
		pl.jump_t = -1.0
		Son.play("cloches", -2.0)
		over()


func _bump(way: Vector2, force: float, up: float) -> Vector2:
	if _safe > 0.0:
		return Vector2.ZERO
	_safe = 0.7
	_push = way * force
	vy = up
	ground = -1
	_late = 0.0
	pl.jump_t = 0.2
	pl.avatar.play_action("jump", 0.05)
	pl.avatar.set_expression("surpris", 1.0)
	Son.play("chute", -8.0, 1.5)
	Settings.vibrate(30)
	return Vector2.ZERO


func _feel(o: Dictionary, p: Vector2, h: float) -> Vector2:
	## Ce que cet obstacle nous fait : il nous bouscule, ou il nous pousse. Rend le déplacement.
	var at: Vector3 = o.p
	match o.k:
		"bras":
			var q := p - Vector2(at.x, at.z)
			if q.length() > LieuParcours.BRAS + 0.7 or y < at.y - 0.6:
				return Vector2.ZERO
			if q.length() < 0.58 and y < at.y + 0.9:
				return (q.normalized() if q.length() > 0.01 else Vector2(0, 1)) * (0.58 - q.length())
			if y - at.y < 0.46:
				for k in int(o.n):
					var a := lieu.t * float(o.v) + float(o.ph) + k * PI / int(o.n)
					var along := q.dot(Vector2(cos(a), -sin(a)))
					var way := Vector2(-sin(a), -cos(a))
					if absf(along) < LieuParcours.BRAS + 0.12 and absf(q.dot(way)) < 0.38:
						return _bump((way * signf(along * float(o.v)) + q.normalized() * 0.45).normalized(), 6.2, 2.7)
		"pendule":
			var a := LieuParcours.swing(o, lieu.t)
			var c := at + Vector3(sin(a), -cos(a), 0) * LieuParcours.CORDE
			if c.distance_to(Vector3(p.x, y + 0.55, p.y)) < 0.90:
				var dir := signf(cos(lieu.t * float(o.v) + float(o.ph)) * float(o.v))
				return _bump(Vector2(dir, 0.0) if absf(p.x - c.x) < 0.5 else Vector2(signf(p.x - c.x), 0.0), 5.6, 2.4)
		"boule":
			var c := LieuParcours.ball(o, lieu.t)
			if c.distance_to(Vector3(p.x, y + 0.45, p.y)) < 0.76:
				return _bump(Vector2(signf(p.x - c.x) * 0.4, 1.0).normalized(), 5.4, 2.6)
		"vent":
			if absf(p.y - at.z) < float(o.l) and y > at.y - 0.6 and y < at.y + 2.2:
				return Vector2(LieuParcours.gust(o, lieu.t) * h, 0.0)
	return Vector2.ZERO


func _splash() -> void:
	## Plouf, dans la mousse. Elle nous renvoie à la dernière étape.
	falls += 1
	_push = Vector2.ZERO
	vy = 0.0
	Son.play("rebond", -3.0, 0.62)
	Settings.vibrate(20)
	main.fx.burst("poussiere", pl.global_position + Vector3(0, 0.5, 0), 14)
	var b := lieu.sol.blocs[lieu.trace.etapes[last]]
	var to := Vector3(b.p.x, b.p.y, b.p.z if last > 0 else LieuParcours.DEPART + 1.4)
	_fly = {"a": pl.global_position - Interieur.ORIGIN, "b": to, "t": 0.0, "T": clampf((pl.global_position - Interieur.ORIGIN).distance_to(to) / 12.0, 0.75, 1.4)}
	pl.avatar.play_loop("float" if pl.avatar.anim.has_animation("float") else "idle", 0.2)
	pl.avatar.set_expression("rieur", 1.6)
	if falls in [1, 6, 14]:
		say({1: "Plouf ! On repart de l'étape", 6: "Encore ! Tu y es presque", 14: "La mousse t'aime bien"}[falls], 1.8, Color("#ffe08a"))


func _back(h: float) -> void:
	_fly.t = float(_fly.t) + h
	var k := clampf(float(_fly.t) / float(_fly.T), 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	var a: Vector3 = _fly.a
	var b: Vector3 = _fly.b
	var q := a.lerp(b, e) + Vector3(0, sin(k * PI) * 3.0, 0)
	pl.global_position = Interieur.ORIGIN + q
	y = q.y
	lieu.sol.y = y
	pl.jump_t = 0.2
	if k >= 1.0:
		_fly = {}
		_safe = 1.0
		y = b.y
		vy = 0.0
		ground = lieu.trace.etapes[last]
		touched = ground
		pl.jump_t = -1.0
		pl.dir = Vector2(0, -1)
		pl.avatar.play_loop("idle", 0.15)


func _draw_shade() -> void:
	var p := rel()
	var g := lieu.sol.under(p, y + 0.1)
	_shade.visible = ground < 0 and g >= 0
	if _shade.visible:
		_shade.position = Vector3(p.x, lieu.sol.top(g) + 0.02, p.y)


func camera(delta: float) -> Array:
	var p := pl.global_position
	var o := Interieur.ORIGIN
	var q := Vector3(o.x + (p.x - o.x) * 0.72, maxf(y, -0.6) * 0.8 + 0.2 * p.y, p.z)
	if _eye == Vector3.INF:
		_eye = q + VUE
	_eye = _eye.lerp(q + VUE, 1.0 - exp(-delta * 6.5))
	lieu.clear_view(p.z - o.z, delta)
	return [_eye, _eye + Vector3(0, -3.95, -7.4), 50.0]


func result() -> Dictionary:
	var a := aims(rank)
	var k := 3 if t <= a[0] else (2 if t <= a[1] else 1)
	return {"etoiles": k if finished else 0, "part": 1.0, "mot": clock_text(t), "lignes": [], "gagne": finished}


func _paint() -> void:
	## Le temps et les étapes se rangent dans le coin, à côté de la croix : le milieu de l'écran reste libre pour voir où l'on saute.
	var m := Style.safe_margins(self)
	var r := Rect2(m.x + 100.0, m.y + 8.0, 384.0, 70.0)
	draw_style_box(Style.box(Color(Style.CREME, 0.94), 32, 0, 6), r)
	_count(Vector2(r.position.x + 18.0, m.y + 43.0), "chrono", clock_text(t), Style.LAVANDE)
	_count(Vector2(r.position.x + 232.0, m.y + 43.0), "drapeau", "%d / %d" % [last, (lieu.trace.etapes as Array).size()], Style.CORAIL)
	if running and _word_t > 0.0:
		_text(Style.F_TITRE, _word, Vector2(r.get_center().x, r.end.y + 40.0), 32, Color(_word_col, clampf(_word_t * 3.0, 0.0, 1.0)))


func big_word() -> bool:
	return not running                   # le décompte s'écrit en grand ; pendant la course, les mots vont dans le coin


func tune() -> String:
	return "course"
