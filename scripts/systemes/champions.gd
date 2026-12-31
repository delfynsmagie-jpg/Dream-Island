class_name Champions
extends JeuIle
## Le concours des compagnons, au Pré des champions : une course de haies, une épreuve de grâce, trois lancers de balle. Trois habitants
## présentent leur animal ; au bout, un podium, une cocarde, et le meilleur score de chaque compagnon reste dans son carnet.

const EPREUVES := ["course", "grace", "rapporte"]
const NOMS := {"course": "La course de haies", "grace": "La grâce", "rapporte": "Le lancer de balle"}
const TOUR := Vector2(7.4, 3.4)      ## l'ovale de la course : demi-axes de la corde
const COULOIR := 0.80
const HAIES := 8
const TOURS := 1.5
const VITE := 3.5
const GESTES := ["assis", "saut", "tourne", "couche"]
const DITS := {"assis": ["Assis", "bete_assise"], "saut": ["Saute", "bete_saute"], "tourne": ["Tourne", "bete_tourne"], "couche": ["Couché", "bete_couchee"]}
## qui se présente : habitant, espèce, robe, ventre, collier, nom de l'animal, adresse
const RIVAUX := [
	["kaki", "lapin", 17, 1, 5, "Boulette", 0.62], ["quasar", "chaton", 9, 1, 8, "Comète", 0.74], ["honore", "chiot", 4, 1, 1, "Gros-Loup", 0.55],
	["samare", "renardeau", 2, 1, 3, "Noisette", 0.80], ["clapotine", "chaton", 13, 1, 10, "Têtard", 0.66], ["boreal", "lapin", 15, 9, 2, "Igloo", 0.70],
]
const PLACES := [100, 70, 50, 35]    ## points selon la place, à chaque épreuve

var pre: LieuPre
var step := ""                       ## l'épreuve en cours
var todo: Array = []                 ## celles qui restent
var totals: Array = []               ## points de chacun ; le premier, c'est nous
var gang: Array = []                 ## [{b Bete, nom, qui, k adresse, s chemin, v, saut, ...}]
var results := {}                    ## épreuve -> [points de chacun]
var alone_ := false                  ## entraînement : une seule épreuve, sans classement

var _hurdles: MultiMeshInstance3D
var _fallen := {}
var _next := 0                       ## prochaine haie
var _boost := 0.0
var _trip := 0.0
var _hop := -1.0
var _clean := 0
var _seq: Array = []
var _show := -1.0                    ## on montre la suite : où l'on en est
var _at := 0
var _round := 0
var _good := 0
var _tries := 0
var _act_t := 0.0
var _act := ""
var _throw := 0
var _power := 0.0
var _dirp := 1.0
var _ball: Node3D
var _fly := {}
var _targets: Array = []
var _dist: Array = []
var _rest := 0.0
var _eye := Vector3.INF
var _spin := 0.0


static func open_() -> bool:
	return Jeu.open("concours_betes")


static func book() -> Dictionary:
	return Jeu.state.get_or_add("concours", {"n": 0, "or": 0, "record": 0, "jour": "", "payes": 0})


# --- y aller ------------------------------------------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	if who != Habitants.keeper(Compagnons.SHOP) or Jeu.in_town() or not open_() or Compagnons.all().is_empty():
		return []
	return [{"t": "Le concours des compagnons", "vers": "action:concours"}]


func dialogue(n: String) -> bool:
	if n != "concours":
		return false
	main.dialogue_panel(_panel(), "Il a de la prestance, ton compagnon. Et une puce, là, sur l'oreille. Tout ira bien.")
	return true


func _panel() -> ChoixPanel:
	var p := ChoixPanel.new("Le concours des compagnons", "Trois épreuves, trois habitants avec leur animal, et une cocarde pour le vainqueur.", Vector2(1080, 640))
	p.leaves = true
	var here := Compagnons.current()
	var ready: bool = not here.is_empty()
	var who: String = here.get("n", "")
	p.options = [
		["Le grand concours", "Avec %s : la course, la grâce et le lancer. Environ trois minutes" % who if ready else "Viens avec un compagnon qui te suit", "coupe", func() -> void: main.duel.ask("concours", start.bind(EPREUVES), "course,grace,rapporte"), ready, Style.CORAIL],
		["S'entraîner à la course", "Un tour et demi, huit haies", "saut", func() -> void: main.duel.ask("concours", start.bind(["course"]), "course"), ready, Style.MENTHE],
		["S'entraîner à la grâce", "Regarde, retiens, refais", "etoile", func() -> void: main.duel.ask("concours", start.bind(["grace"]), "grace"), ready, Style.LAVANDE],
		["S'entraîner au lancer", "Trois balles, et un compagnon qui court", "balle", func() -> void: main.duel.ask("concours", start.bind(["rapporte"]), "rapporte"), ready, Style.SOLEIL],
	]
	return p


func start(list: Array) -> void:
	await main._wait(0.25)
	while main.mode == Main.Mode.DIALOGUE or main.panel != null or main._busy:
		await main.get_tree().process_frame
	if main.inside and not main.room is LieuPre:
		await main._go_out("")
	if main.inside and not main.room is LieuPre:
		return
	if not main.inside:
		await main._go_in("pre")
	if not main.inside or not main.room is LieuPre:
		return
	pre = main.room
	todo = list.duplicate()
	alone_ = list.size() == 1
	_line_up()
	await _next_one()


func _tally() -> int:
	return int(totals[0]) + (score if running else 0)


func _line_up() -> void:
	## Nous, et trois rivaux tirés au sort.
	gang.clear()
	totals = [0, 0, 0, 0]
	results.clear()
	var p := Compagnons.current()
	gang.append({"nom": p.n, "qui": "", "k": 1.0, "e": Compagnons.kind_of(p) if Compagnons.stage(p) < 2 else p.e, "c": Compagnons.colors_of(p), "w": Compagnons.wears(p)})
	var l := RIVAUX.duplicate()
	l.shuffle()
	for r: Array in l.slice(0, 3):
		gang.append({"nom": r[5], "qui": r[0], "k": float(r[6]) + 0.02 * mini(int(book()["or"]), 8), "e": r[1], "c": Compagnons.colors_of({"p": r[2], "v": r[3], "c": r[4]}), "w": ["", ""]})
	pre.bench(["brume" if Db.habitants.has("brume") else "kaki", "neree", "aubin"])


func _next_one() -> void:
	if todo.is_empty():
		return
	step = todo.pop_front()
	limit = 0.0
	await play(step)


func _title() -> String:
	return NOMS.get(step, "Le concours")


func _cry() -> String:
	return {"course": "Partez !", "grace": "Regarde bien !", "rapporte": "Va chercher !"}.get(step, "C'est parti !")


func _music() -> String:
	return "musique_fete" if step == "grace" else "musique_course"


# --- le décor de chaque épreuve -----------------------------------------------------------------------------------------------------

func _w(p: Vector2, y := 0.0) -> Vector3:
	return LieuStade.C + Vector3(p.x, y, p.y)


func _stage() -> void:
	_eye = Vector3.INF
	ui.icon = {"course": "saut", "grace": "etoile", "rapporte": "balle"}[step]
	for g: Dictionary in gang:
		var b := Bete.make(g.e, g.c, 1.75)
		Atifer.dress(b, g.w)
		pre.add_child(b)
		g["b"] = b
		g["s"] = 0.0
		g["v"] = 0.0
		g["hop"] = -1.0
		g["next"] = 0
		g["trip"] = 0.0
		g["fin"] = -1.0
		g["p"] = Vector2.ZERO
	for h in pre.hurdles:
		h.visible = false
	main.player.teleport(pre.at_field(Vector2(0, 2.4) if step == "course" else (Vector2(-3.4, -0.6) if step == "grace" else Vector2(-8.6, 1.0))), Vector2(0, 1))
	main.player.avatar.play_loop("idle", 0.0)
	match step:
		"course":
			_set_race()
			ui.pad.add_key("saut", "saut", Style.CORAIL, 92, Vector2(134, 134), "Saute !")
		"grace":
			_set_grace()
		"rapporte":
			ui.pad.add_key("lance", "balle", Style.CORAIL, 92, Vector2(134, 134), "Lancer")
			_set_fetch()
	ui.pad.stick_off = true
	if not ui.pad.hit.is_connected(_hit):
		ui.pad.hit.connect(_hit)
	main.cam.pilot = _camera


func _strike() -> void:
	for g: Dictionary in gang:
		if is_instance_valid(g.get("b")):
			g.b.queue_free()
	if is_instance_valid(_hurdles):
		_hurdles.queue_free()
	for n in _targets:
		if is_instance_valid(n):
			n.queue_free()
	_targets.clear()
	if is_instance_valid(_ball):
		_ball.queue_free()
	if is_instance_valid(pre):
		for h in pre.hurdles:
			h.visible = true
	main.player.avatar.stop_action()


# --- la course ----------------------------------------------------------------------------------------------------------------------

static func track(a: float, lane: int) -> Vector2:
	## Un point de l'ovale : « a » en tours, « lane » de la corde vers l'extérieur.
	var r := TOUR + Vector2.ONE * COULOIR * lane
	return Vector2(cos(a * TAU + PI * 0.5) * -r.x, sin(a * TAU + PI * 0.5) * r.y)


static func hurdle_at(k: int) -> float:
	## Où est la haie k, en tours : jamais sur la ligne de départ.
	return (k + 0.75) / float(HAIES)


func _set_race() -> void:
	_next = 0
	_boost = 0.0
	_trip = 0.0
	_hop = -1.0
	_clean = 0
	_fallen.clear()
	_hurdles = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.mesh("lieu_stade", "haie")
	mm.instance_count = HAIES * 4
	_hurdles.multimesh = mm
	_hurdles.material_override = LieuSpecial.neon(pre.tints())
	_hurdles.custom_aabb = AABB(Vector3(-12, 0, -12), Vector3(24, 3, 20))
	pre.add_child(_hurdles)
	for k in HAIES:
		for l in 4:
			_stand(k, l, 0.0)
	for i in 4:
		gang[i].lane = i
		_run_at(gang[i], 0.0)


func _stand(k: int, lane: int, down: float) -> void:
	var a := hurdle_at(k)
	var p := track(a, lane)
	var d := (track(a + 0.004, lane) - p).normalized()
	var yaw := atan2(d.x, d.y)
	_hurdles.multimesh.set_instance_transform(k * 4 + lane, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, down * 1.45) * Basis.from_scale(Vector3(0.54, 1.05, 1.0)), _w(p)))


func _run_at(g: Dictionary, delta: float) -> void:
	## Pose un coureur sur la piste, et le fait sauter.
	var p := track(g.s, g.lane)
	var d := (track(g.s + 0.004, g.lane) - p).normalized()
	var b: Bete = g.b
	var y := 0.0
	if float(g.hop) >= 0.0:
		g.hop = float(g.hop) + delta / 0.52
		if float(g.hop) >= 1.0:
			g.hop = -1.0
		else:
			y = sin(float(g.hop) * PI) * 0.80
	b.position = _w(p, y)
	b.rotation.y = atan2(d.x, d.y)
	b.rotation.x = -0.35 * cos(float(g.hop) * PI) if float(g.hop) >= 0.0 else (0.22 if float(g.trip) > 0.0 else 0.0)
	b.speed = float(g.v) if float(g.hop) < 0.0 else 0.0


func _length(lane: int) -> float:
	var r := TOUR + Vector2.ONE * COULOIR * lane
	return PI * (3.0 * (r.x + r.y) - sqrt((3.0 * r.x + r.y) * (r.x + 3.0 * r.y)))


func _race(delta: float) -> void:
	for i in 4:
		var g: Dictionary = gang[i]
		g.trip = maxf(0.0, float(g.trip) - delta)
		var want := VITE * (0.40 if float(g.trip) > 0.0 else 1.0)
		if i == 0:
			_boost = maxf(0.0, _boost - delta)
			want *= 1.0 + (0.16 if _boost > 0.0 else 0.0)
		else:
			want *= 0.955 + 0.06 * float(g.k)
		if float(g.fin) >= 0.0:
			want = maxf(0.0, want * (1.0 - (t - float(g.fin)) * 0.8))
		g.v = lerpf(float(g.v), want, 1.0 - exp(-delta * 3.2))
		var had: float = g.s
		# les couloirs du dehors sont plus longs : on compte en tours, à la même allure pour tous
		g.s = had + float(g.v) * delta / _length(1)
		var h := hurdle_at(int(g.next) % HAIES) + floorf(float(int(g.next)) / HAIES)
		var gap := (h - float(g.s)) * _length(1)
		if i > 0 and float(g.hop) < 0.0 and gap < 0.92 and gap > 0.4 and not g.get("vu", -1) == g.next:
			g["vu"] = g.next
			if randf() < 0.42 + 0.55 * float(g.k):
				g.hop = 0.0
		if gap <= 0.12:
			var ok: bool = float(g.hop) > 0.10 and float(g.hop) < 0.92
			if not ok and float(g.fin) < 0.0:
				_knock(int(g.next), i, g)
			elif i == 0 and float(g.fin) < 0.0:
				_clean += 1
			g.next = int(g.next) + 1
		if float(g.fin) < 0.0 and float(g.s) >= TOURS:
			g.fin = t
			if i == 0:
				Son.play("bravo", -4.0)
				pre.joy = 1.0
				ui.big(["Premier !", "Deuxième !", "Troisième !", "Arrivé !"][gang.filter(func(o: Dictionary) -> bool: return float(o.fin) >= 0.0).size() - 1], Color("#ffe08a"), 1.3)
		_run_at(g, delta)
	var place := 1 + gang.slice(1).filter(func(o: Dictionary) -> bool: return float(o.s) > float(gang[0].s)).size()
	ui.line = "%s place  ·  %s" % [["Première", "Deuxième", "Troisième", "Quatrième"][place - 1], "tour %d sur 2" % mini(2, 1 + int(float(gang[0].s)))]
	score = _clean * 10
	if float(gang[0].fin) >= 0.0 and (t - float(gang[0].fin) > 2.6 or gang.all(func(o: Dictionary) -> bool: return float(o.fin) >= 0.0)):
		_done()


func _knock(k: int, lane: int, g: Dictionary) -> void:
	g.trip = 0.85
	_stand(k % HAIES, lane, 1.0)
	_fallen["%d:%d" % [k % HAIES, lane]] = true
	main.fx.burst("poussiere", pre.to_global(_w(track(hurdle_at(k % HAIES), lane), 0.3)), 6)
	if lane == 0:
		Son.play("chute", -6.0, 1.2)
		Settings.vibrate(40)
		ui.pop("Aïe !", (g.b as Bete).global_position + Vector3(0, 1.0, 0), Color("#ffb0a0"), 36)


func _jump() -> void:
	## Le bon moment, c'est juste avant la haie : trop tôt, on retombe dessus.
	var g: Dictionary = gang[0]
	if float(g.hop) >= 0.0 or float(g.trip) > 0.3 or float(g.fin) >= 0.0:
		return
	g.hop = 0.0
	Son.play("saut", -7.0, 1.2)
	var h := hurdle_at(int(g.next) % HAIES) + floorf(float(int(g.next)) / HAIES)
	var gap := (h - float(g.s)) * _length(1)
	if gap > 0.62 and gap < 1.12:
		_boost = 1.7
		Son.play("borne_ok", -8.0, 1.2)
		ui.pop("Parfait !", (g.b as Bete).global_position + Vector3(0, 1.1, 0), Color("#a8ffd0"), 38)
		main.fx.burst("etoile", (g.b as Bete).global_position + Vector3(0, 0.5, 0), 7)


# --- la grâce -----------------------------------------------------------------------------------------------------------------------

func _set_grace() -> void:
	_round = 0
	_good = 0
	_tries = 0
	_act = ""
	for i in 4:
		gang[i].b.position = LieuStade.C + (Vector3(-6.6, 0.07, -1.6) if i == 0 else Vector3(-1.6 + i * 1.7, 0, -3.4))
		gang[i].b.rotation.y = 0.0 if i == 0 else -0.5
	var spots := [Vector2(134, 134), Vector2(134, 268), Vector2(268, 134), Vector2(268, 268)]
	for k in 4:
		var id: String = GESTES[k]
		ui.pad.add_key(id, DITS[id][1], [Style.CORAIL, Style.CIEL, Style.MENTHE, Style.LAVANDE][k], 60, spots[k], DITS[id][0])
	_new_seq()


func _new_seq() -> void:
	_round += 1
	_seq.clear()
	for k in _round + 2:
		var c := GESTES.duplicate()
		if not _seq.is_empty():
			c.erase(_seq[-1])
		_seq.append(c[randi() % c.size()])
	_show = 0.0
	_at = 0
	for id: String in GESTES:
		ui.pad.keys[id].on = false


func _grace(delta: float) -> void:
	_act_t = maxf(0.0, _act_t - delta)
	_do_pose(gang[0].b, _act if _act_t > 0.0 else "", _act_t)
	for i in range(1, 4):
		(gang[i].b as Bete).look_at_point((gang[0].b as Bete).global_position)
	if _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			if _round >= 4:
				_done()
			else:
				_new_seq()
		return
	if _show >= 0.0:
		_show += delta / 0.72
		if _show >= _seq.size() + 0.4:
			_show = -1.0
			for id: String in GESTES:
				ui.pad.keys[id].on = true
			ui.big("À toi !", Color("#ffe08a"), 0.7)
		ui.line = "Regarde bien"
	else:
		ui.line = "À toi : %d sur %d" % [_at, _seq.size()]
	ui.paint = _paint_seq
	score = _good * 5


func _gesture(id: String) -> void:
	if _show >= 0.0 or _rest > 0.0 or _at >= _seq.size():
		return
	_act = id
	_act_t = 0.75
	_tries += 1
	if id == _seq[_at]:
		_good += 1
		Son.play("borne_ok", -7.0, 1.0 + 0.06 * _at)
		main.fx.burst("etoile", (gang[0].b as Bete).global_position + Vector3(0, 0.7, 0), 5)
		pre.joy = minf(1.0, pre.joy + 0.15)
	else:
		Son.play("borne_rate", -8.0)
		ui.pop("Oups !", (gang[0].b as Bete).global_position + Vector3(0, 1.0, 0), Color("#ffb0a0"), 36)
	if id == "saut":
		(gang[0].b as Bete).hop(1)
	_at += 1
	if _at >= _seq.size():
		_rest = 1.4
		for q: String in GESTES:
			ui.pad.keys[q].on = false


func _do_pose(b: Bete, id: String, left_: float) -> void:
	match id:
		"assis":
			b.pose = Bete.Pose.ASSIS
		"couche":
			b.pose = Bete.Pose.COUCHE
		_:
			b.pose = Bete.Pose.DEBOUT
	b.rotation.y = TAU * smoothstep(0.0, 1.0, 1.0 - left_ / 0.75) if id == "tourne" else 0.0


func _paint_seq(face: Control) -> void:
	## La suite à retenir : une image après l'autre, puis des ronds qui se remplissent.
	var c := Vector2(face.size.x * 0.5, face.size.y * 0.24)
	if _show >= 0.0:
		var k := int(_show)
		if k < _seq.size() and fmod(_show, 1.0) < 0.82:
			var id: String = _seq[k]
			var r := 78.0 * (0.86 + 0.14 * sin(minf(1.0, fmod(_show, 1.0) * 4.0) * PI * 0.5))
			face.draw_circle(c, r, Color(Style.CREME, 0.96))
			face.draw_texture_rect(Style.icon(DITS[id][1]), Rect2(c - Vector2.ONE * r * 0.62, Vector2.ONE * r * 1.24), false, [Style.CORAIL, Style.CIEL, Style.MENTHE, Style.LAVANDE][GESTES.find(id)])
	var w := 34.0
	for k in _seq.size():
		var p := c + Vector2((k - (_seq.size() - 1) * 0.5) * w, 104.0)
		face.draw_circle(p, 11.0, Color(Style.NUIT, 0.45))
		if _show < 0.0 and k < _at or _show >= 0.0 and k <= int(_show):
			face.draw_circle(p, 8.0, Color("#ffe08a"))


# --- le lancer ----------------------------------------------------------------------------------------------------------------------

func _set_fetch() -> void:
	_throw = 0
	_dist = []
	_fly = {}
	_ball = Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("lieu_stade", "ballon")
	m.material_override = LieuSpecial.neon(pre.tints())
	m.scale = Vector3.ONE * 0.20
	_ball.add_child(m)
	pre.add_child(_ball)
	for i in range(1, 4):
		gang[i].b.position = LieuStade.C + Vector3(-4.0 + i * 2.2, 0, -4.0)
		gang[i].b.rotation.y = 0.2
	for k in 3:
		var d := MeshInstance3D.new()
		var c := CylinderMesh.new()
		var r: float = [1.9, 1.25, 0.6][k]
		c.top_radius = r
		c.bottom_radius = r
		c.height = 0.012
		c.radial_segments = 40
		d.mesh = c
		var sm := StandardMaterial3D.new()
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.albedo_color = [Color("#fff4dd"), Color("#f2849a"), Color("#ffd84a")][k]
		d.material_override = sm
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pre.add_child(d)
		_targets.append(d)
	_new_throw()


func _new_throw() -> void:
	_throw += 1
	_power = 0.0
	_dirp = 1.0
	_fly = {}
	var far: float = [6.0, 10.5, 14.5][_throw - 1] + randf_range(-0.8, 0.8)
	for k in 3:
		_targets[k].position = _w(Vector2(-8.0 + far, 1.0), 0.012 + 0.008 * k)
	gang[0].p = Vector2(-7.7, 1.7)
	gang[0].b.position = _w(gang[0].p)
	gang[0].b.rotation.y = PI * 0.5
	_ball.position = _w(Vector2(-8.3, 1.0), 0.95)
	ui.pad.keys.lance.on = true


func _goal_x() -> float:
	return _targets[2].position.x - LieuStade.C.x


func _fetch(delta: float) -> void:
	var g: Dictionary = gang[0]
	var b: Bete = g.b
	ui.line = "Lancer %d sur 3" % _throw
	if _fly.is_empty():
		# la force monte et descend : on lâche au bon moment
		_power += _dirp * delta * (0.72 + 0.16 * _throw)
		if _power >= 1.0 or _power <= 0.0:
			_dirp = -_dirp
			_power = clampf(_power, 0.0, 1.0)
		ui.gauge = _power
		ui.gauge_col = Style.SOLEIL
		b.pose = Bete.Pose.ASSIS
		b.look_at_point(_ball.global_position)
		return
	ui.gauge = -1.0
	_fly.t = float(_fly.t) + delta
	var k := clampf(float(_fly.t) / 1.05, 0.0, 1.0)
	if _fly.step == "vol":
		var x := lerpf(-8.0, float(_fly.x), k)
		_ball.position = _w(Vector2(x, 1.0), 0.95 + sin(k * PI) * 2.6 - 0.83 * k)
		_ball.rotate_z(-delta * 9.0)
		if k >= 1.0:
			_fly.step = "sol"
			_land()
	b.pose = Bete.Pose.DEBOUT
	if _fly.step in ["vol", "sol"] and float(_fly.t) > 0.25:
		var to := Vector2(float(_fly.x), 1.0)
		var d := to - (g.p as Vector2)
		g.v = lerpf(float(g.v), 6.2, 1.0 - exp(-delta * 3.0))
		if d.length() < 0.25 and _fly.step == "sol":
			_fly.step = "retour"
			Son.play("prise", -7.0)
		elif d.length() > 0.1:
			g.p = (g.p as Vector2).move_toward(to, float(g.v) * delta)
			b.rotation.y = atan2(d.x, d.y)
	elif _fly.step == "retour":
		var to := Vector2(-7.7, 1.2)
		var d := to - (g.p as Vector2)
		g.p = (g.p as Vector2).move_toward(to, float(g.v) * delta)
		if d.length() > 0.05:
			b.rotation.y = atan2(d.x, d.y)
		_ball.position = b.position + b.basis.z.normalized() * 0.34 + Vector3(0, b.height() * 0.62, 0)
		if d.length() < 0.12:
			b.hop(1)
			main.fx.burst("coeur", b.global_position + Vector3(0, 0.8, 0), 5)
			_fly.step = "fini"
			_fly["w"] = t
	elif _fly.step == "fini":
		g.v = 0.0
		b.rotation.y = lerp_angle(b.rotation.y, PI * 0.5, 1.0 - exp(-delta * 6.0))
		if t - float(_fly.w) > 0.8:
			if _throw >= 3:
				_done()
			else:
				_new_throw()
	b.position = _w(g.p)
	b.speed = float(g.v)


func _launch() -> void:
	if not _fly.is_empty():
		return
	ui.pad.keys.lance.on = false
	main.player.face_toward(pre.to_global(_w(Vector2(0, 1.0))))
	main.player.avatar.play_action("wave")
	Son.play("lancer", -4.0)
	_fly = {"step": "vol", "t": 0.0, "x": -8.0 + 2.6 + _power * 14.2}


func _land() -> void:
	var gap := absf(float(_fly.x) - _goal_x())
	var pts := 40 if gap < 0.6 else (25 if gap < 1.25 else (12 if gap < 1.9 else 4))
	_dist.append(pts)
	score += pts
	Son.play("rebond", -6.0, 1.3)
	var at := pre.to_global(_w(Vector2(float(_fly.x), 1.0), 0.5))
	ui.pop(["En plein milieu !", "Presque !", "Pas mal", "Un peu loin"][[40, 25, 12, 4].find(pts)], at, Color("#a8ffd0") if pts >= 25 else Color("#ffe08a"), 38)
	if pts >= 25:
		main.fx.burst("etoile", at, 14)
		pre.joy = 1.0


# --- à chaque image -----------------------------------------------------------------------------------------------------------------

func _hit(id: String) -> void:
	if not running:
		return
	match step:
		"course":
			_jump()
		"grace":
			_gesture(id)
		"rapporte":
			_launch()


func world_tap(_s: Vector2, _g: Vector3) -> bool:
	return playing != ""


func _frame(delta: float) -> void:
	match step:
		"course":
			_race(delta)
		"grace":
			_grace(delta)
		"rapporte":
			_fetch(delta)


func _idle(_delta: float) -> void:
	for g: Dictionary in gang:
		if is_instance_valid(g.get("b")):
			g.b.speed = 0.0


func _camera(delta: float) -> Array:
	var look: Vector3
	var eye: Vector3
	var o := Interieur.ORIGIN
	match step:
		"course":
			var p := track(gang[0].s, 0) if not gang.is_empty() else Vector2.ZERO
			look = o + _w(Vector2(p.x * 0.92, p.y * 0.80), 0.35)
			eye = look + Vector3(0, 4.5, 5.6)
		"grace":
			look = o + LieuStade.C + Vector3(-5.9, 0.42, -1.7)
			eye = look + Vector3(0.5, 1.7, 3.9)
		_:
			var x: float = clampf((gang[0].p as Vector2).x * 0.5 + (_ball.position.x - LieuStade.C.x) * 0.5 if is_instance_valid(_ball) else -6.0, -6.2, 5.0)
			look = o + _w(Vector2(x + 1.6, 0.6), 0.4)
			eye = look + Vector3(-0.5, 3.6, 6.0)
	if _eye == Vector3.INF:
		_eye = eye
	_eye = _eye.lerp(eye, 1.0 - exp(-delta * 4.0))
	return [_eye, _eye + (look - eye), 45.0]


# --- compter ------------------------------------------------------------------------------------------------------------------------

func _done() -> void:
	if not running:
		return
	running = false
	ui.pad.frozen = true
	ui.paint = Callable()
	var pts := []
	match step:
		"course":
			var l := range(4)
			l.sort_custom(func(a: int, b: int) -> bool: return float(gang[a].s) - (100.0 - float(gang[a].fin) if float(gang[a].fin) >= 0.0 else 0.0) * -1.0 > float(gang[b].s) - (100.0 - float(gang[b].fin) if float(gang[b].fin) >= 0.0 else 0.0) * -1.0)
			pts = [0, 0, 0, 0]
			for k in 4:
				pts[l[k]] = PLACES[k]
			pts[0] = int(pts[0]) + _clean * 2
		"grace":
			pts = [roundi(100.0 * _good / maxf(1.0, _tries))]
			for i in range(1, 4):
				pts.append(clampi(roundi(100.0 * float(gang[i].k) + randf_range(-12.0, 10.0)), 20, 96))
		"rapporte":
			pts = [score]
			for i in range(1, 4):
				pts.append(clampi(roundi(110.0 * float(gang[i].k) + randf_range(-22.0, 14.0)), 16, 116))
	results[step] = pts
	for i in 4:
		totals[i] = int(totals[i]) + int(pts[i])
	Jeu.stat("epreuves_betes")
	var game := playing
	ui.big("%d points" % int(pts[0]), Color("#ffe08a"), 1.4)
	Son.play("succes", -4.0)
	await main._wait(1.7)
	if playing != game:
		return
	if alone_:
		await _result(game)
		return
	if todo.is_empty():
		await _podium()
		return
	# le classement, puis l'épreuve suivante
	var p := ClassementPanel.new("Après %s" % NOMS[step].to_lower(), _table(), "Épreuve suivante")
	main.layer.add_child(p)
	main.panel = p
	await p.closed
	main.panel = null
	if playing != game:
		return
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.3)
	_tidy()
	main._busy = false
	await _next_one()


func _table() -> Array:
	## [[nom, à qui, points, c'est nous ?], …], du premier au dernier.
	var l := range(4)
	l.sort_custom(func(a: int, b: int) -> bool: return int(totals[a]) > int(totals[b]))
	return l.map(func(i: int) -> Array: return [gang[i].nom, "avec toi" if i == 0 else "avec %s" % Db.habitants[gang[i].qui].nom, int(totals[i]), i == 0])


func _lines() -> Array:
	return [["patte", "%s s'est bien amusé" % gang[0].nom]]


func reward(game: String, points: int, l: Array) -> Dictionary:
	marks = {"course": [50, 80, 110], "grace": [40, 70, 95], "rapporte": [30, 65, 100]}[game]
	pay = [15, 25, 40]
	return super(game, int((results.get(game, [points]) as Array)[0]), l)


func _podium() -> void:
	## Le podium : les trois premiers montent, la cocarde tombe, et l'on compte.
	var b := book()
	var tab := _table()
	var place := 0
	for k in 4:
		if tab[k][3]:
			place = k
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.3)
	if playing == "":
		return
	var order := range(4)
	order.sort_custom(func(a: int, c: int) -> bool: return int(totals[a]) > int(totals[c]))
	if is_instance_valid(_hurdles):
		_hurdles.visible = false
	for n in _targets:
		n.visible = false
	if is_instance_valid(_ball):
		_ball.visible = false
	for k in 4:
		var x: Bete = gang[order[k]].b
		x.position = LieuStade.C + [Vector3(7.4, 0.63, -LieuStade.FZ + 1.3), Vector3(6.28, 0.43, -LieuStade.FZ + 1.3), Vector3(8.52, 0.29, -LieuStade.FZ + 1.3), Vector3(5.0, 0, -LieuStade.FZ + 2.0)][k]
		x.rotation = Vector3(0, -0.1, 0)
		x.pose = Bete.Pose.DEBOUT
		x.speed = 0.0
		x.look_away()
	main.player.teleport(pre.at_field(Vector2(6.2, -2.6)), Vector2(0.3, -1))
	var c := Interieur.ORIGIN + LieuStade.C + Vector3(7.2, 0.7, -LieuStade.FZ + 1.3)
	main.cam.pilot = func(_d: float) -> Array: return [c + Vector3(-1.2, 1.5, 5.2), c + Vector3(-0.2, 0.0, 0.0), 42.0]
	await main.voile.open(0.4)
	for k in [2, 1, 0]:
		(gang[order[k]].b as Bete).hop(2)
		Son.play("succes" if k > 0 else "bravo", -4.0)
		main.fx.burst("etoile" if k > 0 else "petale", (gang[order[k]].b as Bete).global_position + Vector3(0, 0.8, 0), 16)
		ui.big("%s : %s !" % [["Premier", "Deuxième", "Troisième"][k], gang[order[k]].nom], Color("#ffe08a"), 1.2)
		pre.joy = 1.0
		await main._wait(1.3)
		if playing == "":
			return
	if b.jour != Plaisirs.today():
		b.jour = Plaisirs.today()
		b.payes = 0
	b.payes = int(b.payes) + 1
	b.n = int(b.n) + 1
	var best: bool = int(totals[0]) > int(b.record)
	b.record = maxi(int(b.record), int(totals[0]))
	var coins: int = [220, 130, 80, 45][place]
	var l := [["coupe", "%s : %d points, %s" % [gang[0].nom, int(totals[0]), ["premier", "deuxième", "troisième", "quatrième"][place]]]]
	if int(b.payes) > 3:
		coins = roundi(coins * 0.3)
		l.append(["chrono", "Trois concours par jour bien payés. Ensuite, c'est pour l'honneur"])
	var prize: String = ["cocarde_or", "cocarde_argent", "cocarde_bronze", ""][place]
	if prize != "" and int(Jeu.state.get("cocardes", {}).get(prize, 0)) == 0:
		Jeu.state.get_or_add("cocardes", {})[prize] = 1
		Jeu.add_stock(prize, 1)
		l.append(["cadeau", "%s, rangée à la maison" % Db.item_name(prize)])
	if place == 0:
		b["or"] = int(b["or"]) + 1
		Jeu.stat("concours_gagnes")
	var pet := Compagnons.current()
	if not pet.is_empty():
		pet["a"] = int(pet.get("a", 0)) + 3
		l.append(["coeur", "%s est fier comme tout" % pet.n])
	Jeu.earn(coins)
	Jeu.stat("concours_betes")
	Jeu.gain(Jeu.share(0.03, 18))
	l = await main.duel.settle(int(totals[0])) + l
	if playing == "":
		return
	ui.visible = false
	var p := ConcertPanel.new({"nom": "Le concours des compagnons", "etoiles": 3 - place, "record": best and int(b.n) > 1, "part": clampf(int(totals[0]) / 330.0, 0.0, 1.0), "piecettes": coins, "lignes": l, "non": "Terminer"})
	var next := {"encore": false}
	p.again.connect(func() -> void: next.encore = true)
	main.layer.add_child(p)
	main.panel = p
	await p.closed
	main.panel = null
	main.save()
	main.goals.check_all()
	if playing == "":
		return
	if next.encore:
		_tidy()
		main._busy = false
		todo = EPREUVES.duplicate()
		_line_up()
		await _next_one()
		return
	await _home()


func room_left() -> void:
	if playing != "":
		_tidy()
		main._busy = false
	pre = null
