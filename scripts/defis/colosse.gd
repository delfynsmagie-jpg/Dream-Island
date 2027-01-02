class_name Colosse
extends PartieStade
## Le Colosse du dimanche : un géant fait de tout ce qui traînait dans les vestiaires. À cinq, on lui tire des ballons géants dessus. Il tape
## du poing, il lance des pneus, il charge d'un bout à l'autre ; quand il s'assoit, étourdi, chaque ballon compte double.
## Chacun juge ses propres bobos ; le meneur mène le géant, les ballons et les habitants.

const EQUIPE := 5
const VIES := 6                      ## six demi-cœurs
const PVS := [90, 130, 185]
const PAIE := [45, 65, 95]
const LONG := 260.0
const ONDE := 7.4                    ## vitesse de l'onde de choc, et jusqu'où elle va
const LOIN := 8.6
const NOMS_COUPS := {"poing": "Le poing : écarte-toi, et saute !", "pneus": "Des pneus !", "charge": "Il charge : hors de la bande !"}

var pv := 1
var pv_max := 1
var at := Vector2(0, -3.2)           ## le géant, sur le terrain
var way := Vector2(0, 1)
var act_ := ""                       ## « », poing, pneus, charge, assis, colere, vaincu
var act_t := 0.0
var spot := Vector2.ZERO             ## ce qu'il vise
var stage_ := 0                      ## 0, 1 puis 2 : de plus en plus fâché
var lives := VIES
var down_t := 0.0                    ## assis, en attendant de se relever
var safe := 0.0
var hits := 0                        ## mes ballons qui ont touché
var falls := 0
var clock := LONG
var lost := false

var _body: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _skin: Array[ShaderMaterial] = []
var _next := 3.0
var _tired := 0                      ## coups reçus depuis la dernière fois qu'il s'est assis
var _waves: Array = []               ## ondes : {p, r, n, vu}
var _coups := []                     ## ses prochains coups : tous y passent, dans le désordre, avant de recommencer
var _tires: Array = []               ## pneus : {p, v, n, t}
var _shown := 1.0
var _flash := 0.0
var _mark: MeshInstance3D
var _band: MeshInstance3D
var _walk := 0.0
var _last := {}                      ## ballon -> dernier tireur
var _all_down := 0.0


static func when() -> Array:
	## Pour l'affiche : [ce qu'il faut lire, est-ce en ce moment, dans combien d'heures].
	if Defis.colosse_day():
		return ["En ce moment, encore %s" % Affiche.wait_text(24.0 - fposmod(Clock.hour, 24.0)), true, 0.0]
	var days := 7 - Clock.weekday()
	var wait := days * 24.0 - fposmod(Clock.hour, 24.0)
	return ["Dimanche", false, wait]


func _prepare(d: Dictionary) -> void:
	stade = place as LieuStade
	word_y = 190.0
	limit = 3600.0
	pv_max = PVS[rank]
	pv = pv_max
	add_pad("Glisse pour te déplacer")
	pad.add_key("tir", "foot", Style.CORAIL, 88, Vector2(130, 132), "Tirer")
	pad.add_key("saut", "saut", Style.CIEL, 62, Vector2(300, 96), "Sauter")
	add_sprint(Vector2(252, 262), 56.0)
	pad.hit.connect(_on_key)
	for id: int in crew:
		_add(str(id), 1, null, id, name_of(id))
	var who: Array = d.get("qui", [])
	for j in maxi(0, EQUIPE - crew.size()):
		if j >= who.size():
			break
		var c := Copain.make(main, who[j], stade.at_field(_post(crew.size() + j)), Vector2(0, -1), stade, stade.walk)
		c.team = 1
		c.pace = [3.0, 3.3, 3.6][rank]
		pals.append(c)
		_add("b%d" % j, 1, c, 0, c.nom)
		folk["b%d" % j]["vies"] = VIES
	for n in 3:
		new_ball(Vector2([-4.0, 0.0, 4.0][n], 2.2)).ouvert = false
	_build()
	for g in stade.goals:
		g.visible = false
	stade.joy = 0.6


func _post(j: int) -> Vector2:
	return [Vector2(0, 4.6), Vector2(-2.4, 4.4), Vector2(2.4, 4.4), Vector2(-4.8, 3.8), Vector2(4.8, 3.8)][j % 5]


func start_at() -> Array:
	return [stade.at_field(_post(maxi(0, crew.find(recess.me())))), Vector2(0, -1)]


func _part(n: String, to: Node3D, p: Vector3, flip := false) -> Node3D:
	var holder := Node3D.new()
	holder.position = p
	to.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh("lieu_stade", n)
	var m := LieuSpecial.neon({"teinte_a": Color("#7a66c2"), "teinte_b": Color("#ffb35c"), "teinte_c": Color("#ffd84a")})
	mi.material_override = m
	_skin.append(m)
	if flip:
		mi.scale.x = -1.0
	holder.add_child(mi)
	return holder


func _build() -> void:
	_body = Node3D.new()
	stade.add_child(_body)
	marks.append(_body)
	_part("colosse_corps", _body, Vector3.ZERO)
	_head = _part("colosse_tete", _body, Vector3(0, 3.02, 0.10))
	_arms = [_part("colosse_bras", _body, Vector3(1.10, 2.62, 0.05)), _part("colosse_bras", _body, Vector3(-1.10, 2.62, 0.05), true)]
	_mark = _disc(Color("#ff5a4e"))
	_band = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	_band.mesh = pm
	_band.material_override = _glow(Color("#ff5a4e"))
	_band.visible = false
	stade.add_child(_band)
	marks.append(_band)
	_settle(0.0)


func _glow(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(col, 0.42)
	return m


func _disc(col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 0.02
	c.radial_segments = 40
	mi.mesh = c
	mi.material_override = _glow(col)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	stade.add_child(mi)
	marks.append(mi)
	return mi


func _in(p: Vector2, y := 0.0) -> Vector3:
	## Du terrain vers le repère du stade.
	return LieuStade.C + Vector3(p.x, y, p.y)


func go() -> void:
	super()
	say("Le Colosse du dimanche !", 2.2, Color("#ffe08a"))
	Son.play("ombre_grogne", -2.0, 0.6)
	_shake = 1.0


func may_move() -> bool:
	return down_t <= 0.0 and act_ != "vaincu"


func aim(_key: String, b: BallonGeant, _face: Vector2) -> Vector2:
	return (at - b.at2()).normalized()       # on ne vise que lui


func kicked(key: String, b: BallonGeant) -> void:
	_last[b] = key


func _on_key(id: String) -> void:
	if not running or not may_move():
		return
	match id:
		"tir":
			shoot()
		"course":
			sprint()
		"saut":
			main.player.jump()


# --- le temps qui passe -------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	_breathe(delta)
	_shake = maxf(0.0, _shake - delta * 1.8)
	_flash = maxf(0.0, _flash - delta * 5.0)
	_shown = lerpf(_shown, float(pv) / pv_max, 1.0 - exp(-delta * 6.0))
	safe = maxf(0.0, safe - delta)
	clock -= delta
	if Input.is_key_pressed(KEY_SPACE):
		shoot()
	pad.keys.tir.on = may_move()
	pad.keys.saut.on = may_move()
	if act_ != "vaincu":
		_contacts(delta)
	var n := maxi(1, ceili(delta / 0.017))
	for b in balls:
		for k in n:
			b.step(delta / n)
			_bounce(b)
		if boss and b.quiet > 5.0 and (absf(b.p.z) > LieuStade.FZ - 1.3 or absf(b.p.x) > LieuStade.FX - 1.3):
			b.v = Vector3(-signf(b.p.x) * 3.0, 4.0, -signf(b.p.z) * 3.0)      # un ballon oublié dans un coin revient tout seul
	_giant(delta)
	_hazards(delta)
	_me(delta)
	if boss:
		for key: String in folk:
			if folk[key].pal:
				_think(key, folk[key], delta)
		_spread(delta, {"g": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), pv, snappedf(clock, 0.1)]})
		_check_end(delta)
	else:
		for c in pals:
			c.follow(c.job.get("p", c.at), delta)
	main.player.avatar.visible = safe <= 0.0 or down_t > 0.0 or fmod(safe, 0.18) < 0.12


func _me(delta: float) -> void:
	main.player.floored = down_t > 0.0
	if down_t <= 0.0:
		return
	down_t -= delta
	# un coéquipier à côté de nous nous relève plus vite
	var p := me_at()
	for key: String in folk:
		if key != str(recess.me()) and at_of(key).distance_to(p) < 1.3 and float(folk[key].assis) <= 0.0:
			down_t -= delta * 2.2
			break
	if down_t <= 0.0:
		down_t = 0.0
		lives = 4
		safe = 2.0
		mine().assis = 0.0
		main.player.avatar.play_loop("idle", 0.2)
		say("Debout !", 1.0, Color("#a8ffd0"))
		recess.tell({"e": "debout"})


func hurt(from: Vector2, force := 7.0) -> void:
	## Un bobo pour moi.
	if safe > 0.0 or down_t > 0.0 or act_ == "vaincu" or not running:
		return
	lives -= 1
	safe = 1.4
	Settings.vibrate(50)
	_shake = maxf(_shake, 0.7)
	Son.play("aie", -4.0)
	main.player.avatar.set_expression("surpris", 1.0)
	var d := (me_at() - from).normalized()
	var to := stade.at_field(me_at() + d * force * 0.12)
	if not main.player.walk.blocked(to, 0.2):
		main.player.global_position.x = to.x
		main.player.global_position.z = to.y
	main.fx.burst("etincelle", main.player.global_position + Vector3(0, 0.8, 0), 10)
	if lives <= 0:
		falls += 1
		down_t = 8.0
		mine().assis = 8.0
		main.player.stop_path()
		main.player.avatar.play_loop("sit_ground", 0.2)
		say("Assis ! Un coéquipier peut te relever", 2.0, Color("#ffe08a"))
		recess.tell({"e": "assis"})


func airborne() -> bool:
	return main.player.jump_t >= 0.10 and main.player.jump_t < 0.54


# --- le géant -----------------------------------------------------------------------------------------------------------------------

func _targets() -> Array:
	return folk.keys().filter(func(k: String) -> bool: return at_of(k).x < 9000.0 and float(folk[k].assis) <= 0.0)


func _giant(delta: float) -> void:
	act_t += delta
	match act_:
		"":
			if boss:
				_choose(delta)
			else:
				_step_to(_guess(), delta, 1.0)
		"poing":
			way = way.slerp((spot - at).normalized(), 1.0 - exp(-delta * 5.0)) if spot.distance_to(at) > 0.2 else way
			if act_t >= 1.15 and act_t - delta < 1.15:
				_slam()
			elif act_t > 1.9:
				act_ = ""
		"pneus":
			way = way.slerp((spot - at).normalized(), 1.0 - exp(-delta * 5.0)) if spot.distance_to(at) > 0.2 else way
			if act_t >= 0.95 and act_t - delta < 0.95:
				_throw()
			elif act_t > 1.6:
				act_ = ""
		"charge":
			if act_t > 1.15:
				var v := 11.5 * delta
				var d := spot - at
				if d.length() <= v or act_t > 3.6:
					at = spot
					_sit(3.4)
				else:
					at += d.normalized() * v
					way = d.normalized()
					if me_at().distance_to(at) < 1.55 and not airborne():
						hurt(at, 12.0)
					if fmod(act_t, 0.16) < delta:
						main.fx.burst("poussiere", stade.to_global(_in(at, 0.1)), 4)
		"assis":
			if act_t > spot.x:
				act_ = ""
				_next = 1.4
		"colere":
			if act_t > 1.8:
				act_ = ""
				_next = 0.5
	_settle(delta)


func _guess() -> Vector2:
	return _to if _to != Vector2.INF else at


var _to := Vector2.INF


func _step_to(p: Vector2, delta: float, speed: float) -> void:
	var d := p - at
	if d.length() > 0.08:
		way = way.slerp(d.normalized(), 1.0 - exp(-delta * 3.0)) if absf(way.angle_to(d)) < 3.0 else d.normalized()
		at += d.normalized() * minf(d.length(), speed * delta)
		_walk += delta * speed


func _choose(delta: float) -> void:
	## Il s'approche de quelqu'un, puis il fait un de ses coups.
	var l := _targets()
	if l.is_empty():
		return
	l.sort_custom(func(a: String, b: String) -> bool: return at_of(a).distance_squared_to(at) < at_of(b).distance_squared_to(at))
	var q := at_of(l[0])
	if q.distance_to(at) > 2.6:
		_step_to(Vector2(clampf(q.x, -7.5, 7.5), clampf(q.y, -4.2, 3.2)), delta, [1.0, 1.25, 1.5][stage_] + 0.15 * rank)
	else:
		way = way.slerp((q - at).normalized(), 1.0 - exp(-delta * 3.0)) if q.distance_to(at) > 0.1 else way
	_next -= delta
	if _next > 0.0:
		return
	if _coups.is_empty():
		_coups = ["poing", "pneus", "poing"] if stage_ == 0 else ["poing", "pneus", "charge", "poing"]
		_coups.shuffle()
	var pick: String = _coups.pop_back()
	var who := at_of(l[randi() % l.size()])
	if pick == "charge":
		# d'un bout à l'autre, à travers quelqu'un
		var d := (who - at).normalized() if who.distance_to(at) > 0.5 else Vector2(1, 0)
		var far := at
		while absf(far.x + d.x * 0.4) < LieuStade.FX - 1.5 and absf(far.y + d.y * 0.4) < LieuStade.FZ - 1.4:
			far += d * 0.4
		who = far
	_begin(pick, who)
	recess.tell({"e": "coup", "c": pick, "p": [snappedf(who.x, 0.01), snappedf(who.y, 0.01)], "a": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)]})
	_next = [3.3, 2.7, 2.1][stage_] - 0.25 * rank


func _begin(what: String, p: Vector2) -> void:
	act_ = what
	act_t = 0.0
	spot = p
	if NOMS_COUPS.has(what) and (falls > 0 or clock > LONG - 40.0):
		say(NOMS_COUPS[what], 1.3, Color("#ffb0a0"))
	Son.play("ombre_grogne", -8.0, 0.75 if what != "charge" else 0.6)


func _slam() -> void:
	## Le poing tombe : une grande tape, puis une onde qui court sur l'herbe.
	var p := spot
	_shake = 1.0
	Son.play("chute", -1.0, 0.6)
	Settings.vibrate(40)
	main.fx.burst("poussiere", stade.to_global(_in(p, 0.1)), 18)
	main.fx.burst("terre", stade.to_global(_in(p, 0.2)), 10)
	if me_at().distance_to(p) < 1.75:
		hurt(p, 9.0)
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.86
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 6
	m.mesh = t
	m.material_override = _glow(Color("#ffd84a"))
	m.position = _in(p, 0.10)
	stade.add_child(m)
	marks.append(m)
	_waves.append({"p": p, "r": 1.2, "n": m, "vu": false})
	if stage_ == 2:
		_later_wave(p)


func _later_wave(p: Vector2) -> void:
	await main._wait(0.55)
	if not is_inside_tree() or not running:
		return
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.86
	t.outer_radius = 1.0
	m.mesh = t
	m.material_override = _glow(Color("#ffb35c"))
	m.position = _in(p, 0.10)
	stade.add_child(m)
	marks.append(m)
	_waves.append({"p": p, "r": 1.2, "n": m, "vu": false})
	Son.play("chute", -5.0, 0.75)


func _throw() -> void:
	## Trois pneus qui roulent, en éventail. On passe entre, ou on saute.
	Son.play("lancer", -2.0, 0.7)
	var d := (spot - at).normalized() if spot.distance_to(at) > 0.2 else Vector2(0, 1)
	for a: float in ([-0.42, 0.0, 0.42] if stage_ < 2 else [-0.7, -0.35, 0.0, 0.35, 0.7]):
		var m := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.20
		t.outer_radius = 0.46
		m.mesh = t
		m.material_override = Modeles.objet({"teinte_a": Color("#4a4468"), "teinte_b": Color("#4a4468"), "teinte_c": Color("#4a4468")})
		(m.material_override as ShaderMaterial).set_shader_parameter("lueur_jour", 0.2)
		stade.add_child(m)
		marks.append(m)
		var v := d.rotated(a) * (5.6 + 0.5 * rank)
		m.rotation = Vector3(0, atan2(v.x, v.y), PI * 0.5)
		_tires.append({"p": at + d.rotated(a) * 1.6, "v": v, "n": m, "t": 0.0})


func _sit(seconds: float) -> void:
	act_ = "assis"
	act_t = 0.0
	spot = Vector2(seconds, 0)
	_tired = 0
	_shake = maxf(_shake, 0.6)
	Son.play("chute", -3.0, 0.7)
	say("Il est étourdi : tirez tous !", 1.8, Color("#a8ffd0"))


func _bounce(b: BallonGeant) -> void:
	## Un ballon contre le géant.
	if act_ == "vaincu":
		return
	var d := b.at2() - at
	var l := d.length()
	if l > BallonGeant.R + 0.95 or b.p.y > 3.9:
		return
	var n := d / maxf(l, 0.01)
	var into := -(b.v.x * n.x + b.v.z * n.y)
	b.p.x = at.x + n.x * (BallonGeant.R + 0.96)
	b.p.z = at.y + n.y * (BallonGeant.R + 0.96)
	if into <= 0.0:
		return
	b.v.x += n.x * into * 1.55
	b.v.z += n.y * into * 1.55
	b.v.y = maxf(b.v.y, 2.0 + into * 0.18)
	if into > 5.0:
		Son.play("rebond", -3.0, 0.62)
		_flash = 1.0
		main.fx.burst("etoile", b.global_position, 9)
		if boss:
			_struck(b, into)


func _struck(b: BallonGeant, force: float) -> void:
	var n := 2 if force > 8.5 else 1
	if act_ == "assis":
		n *= 2
	pv = maxi(0, pv - n)
	_tired += n
	var key: String = _last.get(b, "")
	recess.tell({"e": "touche", "c": pv, "n": n, "q": key})
	_show_struck(key, n)
	if pv <= 0:
		_fall()
	elif int(pv < pv_max * 0.66) + int(pv < pv_max * 0.33) > stage_:
		_angry(stage_ + 1)
		recess.tell({"e": "colere", "n": stage_})
	elif _tired >= 11 and act_ in ["", "poing", "pneus"]:
		_sit(3.6)
		recess.tell({"e": "etourdi"})


func _show_struck(key: String, n: int) -> void:
	_flash = 1.0
	stade.joy = minf(1.0, stade.joy + 0.08 * n)
	if key == str(recess.me()):
		hits += n
		Settings.vibrate(20)


func _angry(n: int) -> void:
	stage_ = n
	act_ = "colere"
	act_t = 0.0
	_shake = 1.0
	say(["", "« On ne joue plus ! »", "« Vous l'aurez voulu ! »"][n], 1.8, Color("#ffb0a0"))
	Son.play("ombre_grogne", 0.0, 0.5)


func _fall() -> void:
	act_ = "vaincu"
	act_t = 0.0
	_shake = 1.0
	stade.joy = 1.0
	recess.tell({"e": "vaincu"})
	Son.play("chute", 0.0, 0.5)
	say("Le Colosse s'écroule !", 2.4, Color("#ffe08a"))


func _settle(delta: float) -> void:
	## Pose le géant : il balance les bras en marchant, lève le poing, se penche pour charger, s'assoit quand il est étourdi.
	var p := _in(at)
	var sit := 0.0
	var lean := 0.0
	var arm := [sin(_walk * 3.2) * 0.35, -sin(_walk * 3.2) * 0.35]
	match act_:
		"poing":
			var k := smoothstep(0.0, 0.8, act_t) if act_t < 1.0 else 1.0 - smoothstep(1.0, 1.15, act_t) * 1.0
			arm = [-2.9 * k - (0.5 if act_t > 1.15 else 0.0), -2.9 * k - (0.5 if act_t > 1.15 else 0.0)]
			lean = -0.16 * k + (0.32 * (1.0 - smoothstep(1.15, 1.9, act_t)) if act_t > 1.15 else 0.0)
		"pneus":
			arm = [-2.4 * smoothstep(0.0, 0.7, act_t) if act_t < 0.95 else -2.4 + 3.2 * smoothstep(0.95, 1.12, act_t), 0.3]
		"charge":
			lean = 0.30
			arm = [0.9, 0.9]
			p.x += sin(act_t * 46.0) * 0.05 if act_t < 1.15 else 0.0
		"assis":
			sit = 1.0
			arm = [0.5, 0.5]
		"colere":
			arm = [-2.6 + sin(act_t * 22.0) * 0.3, -2.6 - sin(act_t * 22.0) * 0.3]
			p.y += absf(sin(act_t * 9.0)) * 0.16
		"vaincu":
			sit = 1.0
			lean = -1.2 * smoothstep(0.2, 1.1, act_t)
			arm = [1.2, 1.2]
	var soft := 1.0 - exp(-maxf(delta, 0.0001) * 12.0) if delta > 0.0 else 1.0
	_body.position = _body.position.lerp(p - Vector3(0, 0.42 * sit, 0), soft if delta > 0.0 else 1.0)
	_body.rotation = Vector3(lerp_angle(_body.rotation.x, lean, soft), lerp_angle(_body.rotation.y, atan2(way.x, way.y), soft), sin(_walk * 3.2) * 0.04 if act_ == "" else 0.0)
	for k in 2:
		_arms[k].rotation.x = lerp_angle(_arms[k].rotation.x, arm[k], soft)
		_arms[k].rotation.z = (0.16 if k == 0 else -0.16)
	_head.rotation = Vector3(0.34 * sit, sin(t * 6.0) * 0.32 if act_ == "assis" else sin(t * 1.1) * 0.14, sin(t * 5.0) * 0.12 if act_ == "assis" else 0.0)
	for m in _skin:
		m.set_shader_parameter("teinte_a", Color("#7a66c2").lerp(Color("#d9453f"), 0.38 * stage_).lerp(Color.WHITE, _flash * 0.7))
	# ce qu'il vise, sur l'herbe
	_mark.visible = act_ == "poing" and act_t < 1.15
	if _mark.visible:
		_mark.position = _in(spot, 0.05)
		_mark.scale = Vector3(1.75, 1, 1.75) * (0.4 + 0.6 * clampf(act_t / 0.5, 0.0, 1.0))
	_band.visible = act_ == "charge" and act_t < 1.25
	if _band.visible:
		var d := spot - at
		_band.position = _in(at + d * 0.5, 0.05)
		_band.rotation.y = atan2(d.x, d.y)
		_band.scale = Vector3(2.9, 1, d.length() + 1.4)
		(_band.material_override as StandardMaterial3D).albedo_color.a = 0.28 + 0.18 * sin(act_t * 18.0)


func _hazards(delta: float) -> void:
	var p := me_at()
	for i in range(_waves.size() - 1, -1, -1):
		var w: Dictionary = _waves[i]
		var was: float = w.r
		w.r += ONDE * delta
		var n: MeshInstance3D = w.n
		n.scale = Vector3(w.r, 0.9, w.r)
		(n.material_override as StandardMaterial3D).albedo_color.a = 0.62 * (1.0 - float(w.r) / LOIN)
		var d := p.distance_to(w.p)
		if d > was - 0.1 and d < float(w.r) + 0.25 and not airborne():
			hurt(w.p, 6.0)
		if w.r > LOIN:
			n.queue_free()
			_waves.remove_at(i)
	for i in range(_tires.size() - 1, -1, -1):
		var x: Dictionary = _tires[i]
		x.t += delta
		x.p += (x.v as Vector2) * delta
		var n: MeshInstance3D = x.n
		n.position = _in(x.p, 0.46 + absf(sin(x.t * 7.0)) * 0.10)
		n.rotate_object_local(Vector3.UP, delta * 11.0)
		if p.distance_to(x.p) < 0.72 and not airborne():
			hurt(x.p, 7.0)
		if absf(x.p.x) > LieuStade.FX - 0.2 or absf(x.p.y) > LieuStade.FZ - 0.2:
			main.fx.burst("poussiere", n.global_position, 6)
			n.queue_free()
			_tires.remove_at(i)


# --- les coéquipiers ----------------------------------------------------------------------------------------------------------------

func _think(key: String, x: Dictionary, delta: float) -> void:
	var c: Copain = x.pal
	var p := at_of(key)
	x.froid = maxf(0.0, float(x.froid) - delta)
	if float(x.assis) > 0.0:
		x.assis = float(x.assis) - delta * (3.2 if folk.keys().any(func(o: String) -> bool: return o != key and at_of(o).distance_to(p) < 1.3 and float(folk[o].assis) <= 0.0) else 1.0)
		c.frozen = 0.4
		c.rig.play_loop("sit_ground", 0.2)
		c.follow(c.at, delta)
		if float(x.assis) <= 0.0:
			x["vies"] = 4
			c.frozen = 0.0
			c.rig.play_loop("idle", 0.2)
		return
	# se protéger d'abord : le cercle, la bande, l'onde, les pneus. Les moins bons oublient parfois.
	var flee := Vector2.ZERO
	var sharp: float = [0.72, 0.62, 0.55][rank]
	if act_ == "poing" and act_t < 1.15 and p.distance_to(spot) < 2.4 and act_t > 1.0 - sharp:
		flee = (p - spot).normalized() if p.distance_to(spot) > 0.05 else Vector2(1, 0)
	elif act_ == "charge" and act_t < 2.4:
		var d := (spot - at).normalized()
		var off := (p - at).dot(d.orthogonal())
		if absf(off) < 2.0:
			flee = d.orthogonal() * (signf(off) if off != 0.0 else 1.0)
	for w: Dictionary in _waves:
		var gap := p.distance_to(w.p) - float(w.r)
		if gap > 0.1 and gap < 0.9 and not c.hopping() and randf() < sharp * delta * 14.0:
			c.hop(0.6)
		elif absf(gap) < 0.22 and not c.hopping():
			_pal_hurt(key, x)
	for q: Dictionary in _tires:
		if p.distance_to(q.p) < 1.6 and not c.hopping() and randf() < sharp * delta * 9.0:
			c.hop(0.6)
		elif p.distance_to(q.p) < 0.6 and not c.hopping():
			_pal_hurt(key, x)
	if act_ == "poing" and act_t >= 1.15 and act_t - delta < 1.15 and p.distance_to(spot) < 1.7 or act_ == "charge" and act_t > 1.15 and p.distance_to(at) < 1.4 and not c.hopping():
		_pal_hurt(key, x)
	if flee != Vector2.ZERO:
		c.steer(flee, 1.0, delta)
		return
	# relever quelqu'un, sinon aller au ballon et tirer
	for o: String in folk:
		if o != key and float(folk[o].assis) > 0.0 and at_of(o).distance_to(p) < 5.0:
			var d := at_of(o) - p
			c.steer(d, 1.0 if d.length() > 0.9 else 0.0, delta)
			return
	var mine_ := pals.find(c)
	var b := balls[mine_ % balls.size()]
	if nearest_ball(p).at2().distance_to(p) < 1.8:
		b = nearest_ball(p)
	var to := (at - b.at2()).normalized()
	var want := b.at2() - to * (BallonGeant.R + 0.55)
	c.steer(want - p, clampf(want.distance_to(p) * 1.6, 0.0, 1.0), delta)
	if p.distance_to(b.at2()) < PRES and b.p.y < 1.7 and float(x.froid) <= 0.0:
		x.envie = float(x.envie) - delta
		if float(x.envie) <= 0.0:
			x.envie = [1.5, 1.2, 1.0][rank] * randf_range(0.7, 1.4)
			x.froid = 0.8
			c.face = to
			c.rig.play_action("tir", 0.06, 1.35)
			_kick(b, to.rotated(randf_range(-0.16, 0.16)), TIR * 0.88, randf_range(2.4, 3.8))
			_last[b] = key


func _pal_hurt(key: String, x: Dictionary) -> void:
	if float(x.get("abri", -9.0)) > clock:
		return
	x["abri"] = clock - 1.4              # le temps descend : à l'abri jusque-là
	x["vies"] = int(x.get("vies", VIES)) - 1
	var c: Copain = x.pal
	c.mood("surpris", 0.8)
	main.fx.burst("etincelle", c.global_position + Vector3(0, 0.8, 0), 7)
	if int(x.vies) <= 0:
		x.assis = 9.0
		c.say(["Je vois des étoiles…", "Relève-moi !", "Ouille, mes coussinets"][randi() % 3], 2.0)
		recess.tell({"e": "assis", "q": key})


func _check_end(delta: float) -> void:
	if act_ == "vaincu":
		if act_t > 2.8:
			recess.tell({"e": "fini", "g": true})
			over()
		return
	_all_down = _all_down + delta if _targets().is_empty() else 0.0
	if _all_down > 1.2 or clock <= 0.0:
		lost = true
		recess.tell({"e": "fini", "g": false})
		over()


func hears(from: int, d: Dictionary) -> void:
	var chief: bool = from == crew[0]
	match Protocole.text(d.get("e"), 12):
		"pousse":
			_hear_push(from, d)
		"frappe":
			if chief:
				var i := Protocole.num(d.get("i"), 0, 9, -1)
				if i >= 0 and i < balls.size():
					_last[balls[i]] = str(from)
				Son.play("frappe", -6.0)
		"assis":
			var key := Protocole.text(d.get("q"), 12) if d.has("q") and chief else str(from)
			if folk.has(key):
				folk[key].assis = 9.0
		"debout":
			if folk.has(str(from)):
				folk[str(from)].assis = 0.0
		"suite":
			var g := Protocole.list(d.get("g"), 4)
			if chief and not boss and g.size() == 4:
				_to = Vector2(Protocole.real(g[0], -11, 11), Protocole.real(g[1], -7, 7))
				if act_ == "" and at.distance_to(_to) > 1.6:
					at = _to
				pv = Protocole.num(g[2], 0, pv_max)
				clock = Protocole.real(g[3], 0.0, LONG)
				_hear_all(d.get("b"))
		"coup":
			var p := Protocole.list(d.get("p"), 2)
			var a := Protocole.list(d.get("a"), 2)
			var what := Protocole.text(d.get("c"), 12)
			if chief and not boss and p.size() == 2 and a.size() == 2 and what in NOMS_COUPS:
				at = Vector2(Protocole.real(a[0], -11, 11), Protocole.real(a[1], -7, 7))
				_begin(what, Vector2(Protocole.real(p[0], -11, 11), Protocole.real(p[1], -7, 7)))
		"touche":
			if chief and not boss:
				pv = Protocole.num(d.get("c"), 0, pv_max)
				_show_struck(Protocole.text(d.get("q"), 12), Protocole.num(d.get("n"), 1, 4))
		"colere":
			if chief and not boss:
				_angry(Protocole.num(d.get("n"), 1, 2))
		"etourdi":
			if chief and not boss:
				_sit(3.6)
		"vaincu":
			if chief and not boss and act_ != "vaincu":
				_fall()
		"fini":
			if chief and not boss:
				lost = not Protocole.yes(d.get("g"))
				over()


func left_by(id: int) -> void:
	super(id)
	folk.erase(str(id))


# --- la fin -------------------------------------------------------------------------------------------------------------------------

func result() -> Dictionary:
	var won := not lost and pv <= 0
	var pts := float(PAIE[rank]) if won else 10.0 + 22.0 * (1.0 - float(pv) / pv_max)
	var l := [["couronne", "Le Colosse est tombé en %d s" % roundi(LONG - clock) if won else "Il lui restait %d %% de ses forces" % roundi(100.0 * pv / pv_max)]]
	if hits > 0:
		pts += minf(hits, 30.0) * 0.5
		l.append(["foot", "Tes ballons ont compté pour %d" % hits])
	if won and falls == 0:
		pts += 12.0
		l.append(["bouclier", "Jamais assis : +12 points"])
	if not alone():
		pts *= 1.3
		l.append(["amis", "Avec de vrais joueurs : un tiers de points en plus"])
	return {"etoiles": (3 if falls == 0 else 2) if won else (1 if pv < pv_max * 0.5 else 0), "part": 1.0, "mot": "Le Colosse est vaincu !" if won else "Il reviendra dimanche", "lignes": l, "gagne": won, "points": roundi(pts), "record": false}


func finish_scene(res: Dictionary) -> void:
	main.player.avatar.visible = true
	main.player.floored = false
	if down_t > 0.0:
		down_t = 0.0
		main.player.avatar.play_loop("idle", 0.2)
	stade.joy = 1.0
	super(res)


func _exit_tree() -> void:
	if is_instance_valid(stade):
		for g in stade.goals:
			g.visible = true
	if is_instance_valid(main) and is_instance_valid(main.player):
		main.player.avatar.visible = true
	super()


func camera(delta: float) -> Array:
	var me := me_at()
	var q := me.lerp(at, 0.34)
	var c := LieuStade.C + Interieur.ORIGIN
	var look := Vector3(c.x + clampf(q.x * 0.9, -7.0, 7.0), 0.8, c.z + clampf(q.y * 0.6, -2.4, 2.4))
	var eye := look + Vector3(0, 7.9, 9.4)
	if _eye == Vector3.INF:
		_eye = eye
	_eye = _eye.lerp(eye, 1.0 - exp(-delta * 4.2))
	var s := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.09 * _shake
	return [_eye + s, _eye + s + Vector3(0, -7.2, -9.4), 47.0]


# --- affichage ----------------------------------------------------------------------------------------------------------------------

func _tags() -> void:
	if down_t > 0.0:
		_text(Style.F_FORT, "Debout dans %d s" % ceili(down_t), over_head(main.player.global_position + Vector3(0, 1.3, 0)), 22, Color("#ffe08a"))
	for key: String in folk:
		if key == str(recess.me()):
			continue
		var q := at_of(key)
		if q.x > 9000.0:
			continue
		var p := stade.at_field(q)
		var o := over_head(Vector3(p.x, 1.50, p.y)) + Vector2(0, -6)
		_text(Style.F_FORT, folk[key].nom, o, 18, Color("#cfe3ff") if float(folk[key].assis) <= 0.0 else Color("#ffb0a0"))
		if float(folk[key].assis) > 0.0:
			_text(Style.F_FORT, "Relève-moi !", o + Vector2(0, -22), 17, Color("#ffe08a"))


func _paint() -> void:
	var m := Style.safe_margins(self)
	var w := minf(size.x * 0.46, 620.0)
	var r := Rect2((size.x - w) * 0.5, m.y + 34.0, w, 22.0)
	draw_style_box(Style.box(Color(0.16, 0.13, 0.32, 0.72), 18, 0, 0), r.grow_individual(12, 34, 12, 10))
	_text(Style.F_TITRE, "Le Colosse", Vector2(size.x * 0.5, m.y + 24.0), 24, Color("#ffe08a"))
	draw_style_box(Style.box(Color(1, 1, 1, 0.16), 11, 0, 0), r)
	if _shown > 0.01:
		draw_style_box(Style.box((Color("#a8ffd0") if act_ == "assis" else Color("#f0705e")).lerp(Color.WHITE, _flash * 0.6), 11, 0, 0), Rect2(r.position, Vector2(maxf(22.0, w * _shown), 22.0)))
	for k in [0.33, 0.66]:
		draw_line(Vector2(r.position.x + w * k, r.position.y + 3), Vector2(r.position.x + w * k, r.end.y - 3), Color(1, 1, 1, 0.55), 3.0)
	# mes cœurs, en haut à gauche, sous la croix
	for k in 3:
		var q := Vector2(m.x + 90.0 + 44.0 * k, m.y + 10.0)
		draw_texture_rect(Style.icon("coeur"), Rect2(q, Vector2(40, 40)), false, Color(0, 0, 0, 0.28))
		var full := clampf((lives - k * 2) * 0.5, 0.0, 1.0)
		if full > 0.0:
			draw_texture_rect_region(Style.icon("coeur"), Rect2(q, Vector2(40.0 * full, 40)), Rect2(0, 0, 128.0 * full, 128), Color("#ff7f97"))


func quit_text() -> String:
	return "Tu quittes le terrain, et ce combat ne rapporte rien. Le Colosse sera là toute la journée."


func tune() -> String:
	return "combat"
