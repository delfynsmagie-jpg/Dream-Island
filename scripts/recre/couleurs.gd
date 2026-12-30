class_name Couleurs
extends JeuEquipe
## La bataille des couleurs : on court, et la place se peint sous nos pieds. À la fin, l'équipe qui en a peint le plus gagne.
## Sauter éclabousse autour de soi ; un seau renversé colore tout un coin ; on patauge un peu dans la peinture des autres.

const N := 48                        ## la place, en cases d'un demi-mètre
const PAS := 0.5
const PINCEAU := 0.86
const SAUT := 1.75
const SEAU := 3.2
const REPOS := 2.2                   ## secondes entre deux éclaboussures
const RANGS := [{"eux": 3.0, "nous": 3.45, "saut": 0.25}, {"eux": 3.5, "nous": 3.4, "saut": 0.5}, {"eux": 3.95, "nous": 3.35, "saut": 0.8}]

var cells := PackedByteArray()       ## 0 rien, 1 Soleils, 2 Lunes, 255 hors du jeu
var counts: Array[int] = [0, 0]
var free_cells := 1
var ended_at := -1.0                 ## la jauge se remplit avant d'annoncer le vainqueur

var _fresh := PackedFloat32Array()   ## ce que l'on vient de peindre soi-même : l'autre téléphone ne le sait pas encore
var _pic: Image
var _tex: ImageTexture
var _dirty := true
var _paint_in := 0.0
var _bucket: Node3D
var _bucket_at := Vector2.INF
var _bucket_in := 7.0
var _jumped := false
var _rest := {}                      ## clé -> secondes avant la prochaine éclaboussure
var _send := 0.4


func _prepare(d: Dictionary) -> void:
	per_team = 4
	limit = 75.0
	super(d)


func _field(_d: Dictionary) -> void:
	cells.resize(N * N)
	_fresh.resize(N * N)
	_fresh.fill(-99.0)
	free_cells = 0
	for j in N:
		for i in N:
			var p := _spot(i, j)
			var ok := inside(p) and not main.walk.blocked(p, 0.02)
			cells[j * N + i] = 0 if ok else 255
			if ok:
				free_cells += 1
	_pic = Image.create_empty(N, N, false, Image.FORMAT_RG8)
	_tex = ImageTexture.create_from_image(_pic)
	var n := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(N, N) * PAS
	n.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/peinture.gdshader")
	m.set_shader_parameter("cases", _tex)
	m.set_shader_parameter("soleil", SOLEIL)
	m.set_shader_parameter("lune", LUNE)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.world.add_child(n)
	n.position = Vector3(C.x, main.walk.height(C.x, C.y + 6.0) + 0.045, C.y)
	marks.append(n)
	for c in pals:
		c.pace = float(RANGS[rank]["nous" if c.team == side else "eux"])
		c.job = {"t": 0.0}
		_rest["b%d" % pals.find(c)] = randf_range(2.0, 5.0)


func _spot(i: int, j: int) -> Vector2:
	return C + Vector2(i + 0.5 - N * 0.5, j + 0.5 - N * 0.5) * PAS


func at_cell(p: Vector2) -> int:
	var i := floori((p.x - C.x) / PAS + N * 0.5)
	var j := floori((p.y - C.y) / PAS + N * 0.5)
	return cells[j * N + i] if i >= 0 and j >= 0 and i < N and j < N else 255


func splash(p: Vector2, r: float, k: int, mine := false) -> int:
	## Peint un rond. Rend le nombre de cases gagnées.
	var got := 0
	var a := Vector2i(((p - C) / PAS + Vector2(N, N) * 0.5 - Vector2(r, r) / PAS).floor()).clamp(Vector2i.ZERO, Vector2i(N - 1, N - 1))
	var b := Vector2i(((p - C) / PAS + Vector2(N, N) * 0.5 + Vector2(r, r) / PAS).ceil()).clamp(Vector2i.ZERO, Vector2i(N - 1, N - 1))
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			var q := j * N + i
			var was := cells[q]
			if was == 255 or _spot(i, j).distance_to(p) > r:
				continue
			if mine:
				_fresh[q] = _clock
			if was == k + 1:
				continue
			if was > 0:
				counts[was - 1] -= 1
			cells[q] = k + 1
			counts[k] += 1
			got += 1
	if got > 0:
		_dirty = true
	return got


func part(k: int) -> float:
	return float(counts[k]) / maxi(1, free_cells)


func go() -> void:
	super()
	say("Peins toute la place !", 2.0, COULEURS[side])


# --- pendant le jeu ------------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	for q: String in _rest:
		_rest[q] = maxf(0.0, float(_rest[q]) - delta)
	# chez soi, on peint tout de suite, sans attendre l'avis de personne
	var me := main.player.pos2()
	if inside(me, -0.4):
		splash(me, PINCEAU, side, true)
	main.player.sway = 0.76 if at_cell(me) == 2 - side else 1.07 if at_cell(me) == side + 1 else 1.0
	var up := main.player.jump_t >= 0.0
	if _jumped and not up:
		_my_splash(me)
	_jumped = up
	if boss:
		for id: int in crew:
			if id != recess.me():
				splash(spot_of(id), PINCEAU, int(sides.get(id, 0)))
		for k in pals.size():
			_think(k, delta)
			splash(pals[k].at, PINCEAU * 0.92, pals[k].team)
		_apart(delta)
		_buckets(delta)
		_spread(delta)
		_send -= delta
		if _send <= 0.0 and not alone():
			_send = 0.6
			recess.tell({"e": "carte", "c": _pack()})
		if t >= limit:
			if not alone():
				recess.tell({"e": "fini", "c": _pack()})
			over()
	else:
		_drift(delta)
		for c in pals:
			splash(c.at, PINCEAU * 0.92, c.team, true)
	if _bucket and is_instance_valid(_bucket):
		_bucket.rotation.y += delta * 1.2
		_bucket.position.y = float(_bucket.get_meta("y")) + 0.10 * absf(sin(_clock * 3.2))
	_paint_in -= delta
	if _dirty and _paint_in <= 0.0:
		_paint_in = 0.07
		_dirty = false
		_show()


func over() -> void:
	main.player.sway = 1.0
	ended_at = _clock
	_show()
	super()


func _exit_tree() -> void:
	main.player.sway = 1.0
	super()


func _show() -> void:
	var b := PackedByteArray()
	b.resize(N * N * 2)
	for q in N * N:
		match cells[q]:
			1: b[q * 2] = 255
			2: b[q * 2 + 1] = 255
	_pic.set_data(N, N, false, Image.FORMAT_RG8, b)
	_tex.update(_pic)


func _my_splash(p: Vector2) -> void:
	## On retombe d'un saut : ça éclabousse.
	var key := str(recess.me())
	if float(_rest.get(key, 0.0)) > 0.0 or not inside(p, -0.4):
		return
	_rest[key] = REPOS
	splash(p, SAUT, side, true)
	_drops(p, side, 14)
	Son.play("plouf", -9.0, 1.5)
	Settings.vibrate(12)
	if not alone():
		recess.tell({"e": "saut", "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]})


func _drops(p: Vector2, k: int, n: int) -> void:
	## Des gouttes de la bonne couleur.
	var q := CPUParticles3D.new()
	q.one_shot = true
	q.explosiveness = 0.95
	q.amount = n
	q.lifetime = 0.55
	q.mesh = _drop_mesh(k)
	q.direction = Vector3.UP
	q.spread = 62.0
	q.initial_velocity_min = 1.6
	q.initial_velocity_max = 3.4
	q.gravity = Vector3(0, -9.0, 0)
	q.scale_amount_min = 0.5
	q.scale_amount_max = 1.2
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.world.add_child(q)
	q.position = Vector3(p.x, main.walk.height(p.x, p.y) + 0.1, p.y)
	q.emitting = true
	q.finished.connect(q.queue_free)


static var _balls: Array = [null, null]


static func _drop_mesh(k: int) -> Mesh:
	if _balls[k] == null:
		var s := SphereMesh.new()
		s.radius = 0.06
		s.height = 0.12
		s.radial_segments = 8
		s.rings = 4
		var m := StandardMaterial3D.new()
		m.albedo_color = COULEURS[k]
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.material = m
		_balls[k] = s
	return _balls[k]


# --- le seau ----------------------------------------------------------------------------------------------------------------------------------

func _buckets(delta: float) -> void:
	if _bucket_at == Vector2.INF:
		_bucket_in -= delta
		if _bucket_in <= 0.0 and left() > 5.0:
			_place_bucket(random_spot(1.2))
			if not alone():
				recess.tell({"e": "seau", "p": [snappedf(_bucket_at.x, 0.01), snappedf(_bucket_at.y, 0.01)]})
		return
	for b: Array in bodies():
		if (b[2] as Vector2).distance_to(_bucket_at) < 0.85:
			var p := _bucket_at
			_tip(p, b[1])
			if not alone():
				recess.tell({"e": "renverse", "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)], "k": b[1]})
			if b[0] == str(recess.me()):
				say("Splash !", 1.2, COULEURS[side])
				Settings.vibrate(30)
			return


func _place_bucket(p: Vector2) -> void:
	_bucket_at = p
	_bucket = thing("seau", p, 0.0)
	_bucket.scale = Vector3.ONE * 1.5
	_bucket.set_meta("y", _bucket.position.y)
	main.fx.burst("etincelle", _bucket.position + Vector3(0, 0.5, 0), 12)
	Son.play("tic", -7.0, 1.6)


func _tip(p: Vector2, k: int) -> void:
	_bucket_at = Vector2.INF
	_bucket_in = randf_range(7.0, 10.0)
	if _bucket and is_instance_valid(_bucket):
		marks.erase(_bucket)
		_bucket.queue_free()
	_bucket = null
	splash(p, SEAU, k, true)
	_drops(p, k, 34)
	Son.play("plouf", -4.0, 0.95)


# --- les habitants -----------------------------------------------------------------------------------------------------------------------------

func _think(k: int, delta: float) -> void:
	## Va peindre là où il y a le plus à gagner, pas trop loin. Un seau tout proche fait changer d'avis.
	var c := pals[k]
	c.job.t = float(c.job.t) - delta
	if _bucket_at != Vector2.INF and c.at.distance_to(_bucket_at) < 6.5 and c.goal.distance_to(_bucket_at) > 0.5 and not c.job.get("vise", false) and randf() < delta * (1.2 if c.team != side else 0.6) * (1.0 + rank):
		c.go(_bucket_at)
		c.job.vise = true
		c.job.t = 4.0
	if c.arrived() or float(c.job.t) <= 0.0:
		c.job.vise = false
		c.job.t = randf_range(2.6, 4.2)
		var best := c.at
		var bs := -1e9
		for n in 9:
			var p := random_spot()
			var s := _gain(p, c.team) - p.distance_to(c.at) * 0.55 + randf() * 2.5
			for o in pals:
				if o != c and o.team == c.team and o.goal != Vector2.INF and o.goal.distance_to(p) < 2.6:
					s -= 4.0
			if s > bs:
				bs = s
				best = p
		c.go(best)
	c.step(delta)
	var key := "b%d" % k
	if float(_rest[key]) <= 0.0 and not c.hopping():
		_rest[key] = REPOS + randf_range(0.6, 5.0)
		if randf() < float(RANGS[rank].saut) and _gain(c.at, c.team) > 4.0:
			c.hop(0.7)
			var tw := c.create_tween()
			tw.tween_interval(0.46)
			tw.tween_callback(func() -> void:
				if running:
					splash(c.at, SAUT * 0.9, c.team)
					_drops(c.at, c.team, 10))


func _gain(p: Vector2, k: int) -> float:
	## Ce qu'il y a à peindre autour de cet endroit : la couleur des autres compte double.
	var s := 0.0
	for n in 12:
		var v := at_cell(p + Vector2.from_angle(TAU * n / 12.0) * (0.7 if n % 2 == 0 else 1.5))
		s += 1.0 if v == 0 else 2.0 if v == 2 - k else 0.0
	return s


# --- à plusieurs ----------------------------------------------------------------------------------------------------------------------------------

func _pack() -> PackedByteArray:
	## Quatre cases par octet.
	var b := PackedByteArray()
	@warning_ignore("integer_division")
	b.resize(N * N / 4)
	for q in N * N:
		@warning_ignore("integer_division")
		b[q / 4] |= (cells[q] & 3) << ((q % 4) * 2)
	return b


func _unpack(b: PackedByteArray, last := false) -> void:
	## Ce que l'on vient de peindre soi-même reste à l'écran un instant, sauf à la fin : là, un seul compte est juste.
	@warning_ignore("integer_division")
	if b.size() != N * N / 4:
		return
	counts = [0, 0]
	for q in N * N:
		if cells[q] == 255:
			continue
		@warning_ignore("integer_division")
		var v := (b[q / 4] >> ((q % 4) * 2)) & 3
		if v < 3 and (last or _clock - _fresh[q] > 0.9):
			cells[q] = v
		if cells[q] > 0:
			counts[cells[q] - 1] += 1
	_dirty = true


func hears(from: int, d: Dictionary) -> void:
	var l := Protocole.list(d.get("p"), 2)
	var p := Vector2(Protocole.real(l[0], -80, 80), Protocole.real(l[1], -80, 80)) if l.size() == 2 else Vector2.INF
	match Protocole.text(d.get("e"), 12):
		"suite":
			if not boss:
				_follow_boss(d)
		"carte":
			if not boss and running and d.get("c") is PackedByteArray:
				_unpack(d.c)
		"saut":
			var key := str(from)
			if from in crew and p != Vector2.INF and p.distance_to(spot_of(from)) < 3.0 and float(_rest.get(key, 0.0)) <= 0.0:
				_rest[key] = REPOS * 0.8
				splash(p, SAUT, int(sides.get(from, 0)))
				_drops(p, int(sides.get(from, 0)), 14)
		"seau":
			if not boss and p != Vector2.INF:
				_place_bucket(p)
		"renverse":
			if not boss and p != Vector2.INF:
				_tip(p, Protocole.num(d.get("k"), 0, 1))
				if p.distance_to(main.player.pos2()) < 1.6:
					Settings.vibrate(30)
		"fini":
			if not boss and running:
				if d.get("c") is PackedByteArray:
					_unpack(d.c, true)
				over()


# --- le résultat -------------------------------------------------------------------------------------------------------------------------------------

func result() -> Dictionary:
	var a := part(side)
	var b := part(1 - side)
	var win := counts[side] > counts[1 - side]
	var n := 3 if win and a >= b * 1.35 else 2 if win else 1 if a >= b * 0.7 else 0
	var l := [["equipe", "%s gagnent" % EQUIPES[side if win else 1 - side]], ["pinceau", "%d %% de la place pour vous, %d %% pour eux" % [roundi(a * 100.0), roundi(b * 100.0)]]]
	return {"etoiles": n, "part": a, "mot": "de la place", "lignes": l, "gagne": win}


# --- affichage -----------------------------------------------------------------------------------------------------------------------------------------

func _paint() -> void:
	var w := minf(620.0, size.x * 0.42)
	var c := _plate(w)
	var bar := Rect2(c.x - w * 0.5 + 66, c.y - 13, w - 132, 26)
	var a := part(0)
	var b := part(1)
	if ended_at >= 0.0:
		# à la fin, les deux couleurs montent ensemble, puis l'une passe devant
		var k := clampf((_clock - ended_at) / 1.5, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		a *= k
		b *= k
	draw_style_box(Style.box(Color(Style.NUIT, 0.14), 13, 0, 0), bar)
	if a > 0.01:
		draw_style_box(Style.box(SOLEIL, 13, 0, 0), Rect2(bar.position, Vector2(maxf(26.0, bar.size.x * a), 26)))
	if b > 0.01:
		var l := maxf(26.0, bar.size.x * b)
		draw_style_box(Style.box(LUNE, 13, 0, 0), Rect2(Vector2(bar.end.x - l, bar.position.y), Vector2(l, 26)))
	_emblem(Vector2(c.x - w * 0.5 + 38, c.y), 0, 24.0)
	_emblem(Vector2(c.x + w * 0.5 - 38, c.y), 1, 24.0)
	var s := "%d %%" % roundi(a * 100.0)
	draw_string(Style.F_TITRE, Vector2(bar.position.x + 4, bar.position.y - 6), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.NUIT)
	s = "%d %%" % roundi(b * 100.0)
	draw_string(Style.F_TITRE, Vector2(bar.end.x - 4 - Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x, bar.position.y - 6), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.NUIT)
	if ended_at < 0.0:
		draw_circle(c, 39, Style.CREME, true, -1.0, true)
		_dial(c)
	elif _clock - ended_at > 1.6:
		var win := counts[0] > counts[1]
		say("%s gagnent !" % EQUIPES[0 if win else 1], 0.2, COULEURS[0 if win else 1])
	if _bucket_at != Vector2.INF:
		var far := _bucket_at.distance_to(main.player.pos2())
		if far > 2.2:
			_pointer(_bucket_at, Color.WHITE, "seau")
