class_name MissionVol
extends Node3D
## Un jeu dans les airs : les anneaux à traverser, les colis à lâcher, les ballons à éclater. L'appareil, lui, est tenu par Vol.

signal ended

const COLIS := 10
const CHUTE := 4.4                   ## un colis descend tout doucement, sous son parachute
const PORTE := 0.42                  ## et garde un peu de l'élan de l'avion
const BALLONS := 28
const COULEURS := ["#f0705e", "#5b9be0", "#6cc9ad", "#9484ea", "#f58fa8", "#ff9f4a"]

var vol: Vol
var kind := ""
var rank := 0
var t := 0.0
var time := 90.0                     ## durée ; pour les anneaux, le temps à battre
var running := false
var pts := 0
var total := 0
var target := Vector3.INF            ## où regarder : l'anneau suivant, le radeau le plus proche
var streak := 0

var rings: Array[Dictionary] = []
var next := 0
var missed := 0
var rafts: Array[Dictionary] = []
var parcels: Array[Dictionary] = []
var left := COLIS
var bulls := 0
var balls: Array[Dictionary] = []
var popped := 0
var golden := 0
var storms := 0
var _was := Vector3.ZERO
var _mark: MeshInstance3D
var _mats := {}
var _rng := RandomNumberGenerator.new()
var _shake := 0.0


func setup(v: Vol, k: String, r: int) -> void:
	vol = v
	kind = k
	rank = r
	name = "Mission"
	_rng.seed = hash("%s %d %d" % [k, r, Clock.civil()])      # le même parcours toute la journée : on peut battre son temps
	match kind:
		"anneaux":
			_lay_rings()
		"colis":
			_lay_rafts()
		"ballons":
			_blow_balloons()


func go() -> void:
	running = true
	_was = vol.pos


func _piece(n: String, a: Color, parent: Node3D = null, glow := 0.4) -> MeshInstance3D:
	var key := "%s %s" % [a.to_html(false), glow]
	if not _mats.has(key):
		_mats[key] = Modeles.objet({"teinte_a": a, "teinte_b": Color("#fff6e6"), "teinte_c": Color("#ffc94d"), "lueur_jour": glow})
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh("vol", n)
	mi.material_override = _mats[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(mi)
	return mi


const MILIEU := Batiments.MILIEU     ## de quoi faire le tour de l'île au-dessus de la mer
const TOUR := Vector2(107.0, 72.0)


func _loop(k: float, wide := 1.0) -> Vector2:
	## Un tour de l'île, en partant de l'aéroport et dans le sens de la piste. k : de 0 à 1.
	var c: Vector2 = vol.field()[0]
	var R := TOUR
	c -= MILIEU
	var from := atan2(c.y / R.y, c.x / R.x)
	var d := vol._along()
	var side := signf(Vector2(-sin(from) * R.x, cos(from) * R.y).dot(d))
	if side == 0.0:
		side = 1.0
	var a := from + side * k * TAU
	return MILIEU + Vector2(cos(a) * R.x, sin(a) * R.y) * wide


# --- les anneaux ------------------------------------------------------------------------------------------------------------------------

func _lay_rings() -> void:
	var n: int = [12, 16, 20][rank]
	var r: float = [3.7, 3.0, 2.45][rank]
	var wave: float = [0.05, 0.11, 0.16][rank]
	var phase := _rng.randf() * TAU
	var way := []
	for k in n:
		var u := lerpf(0.075, 0.955, float(k) / (n - 1))
		var p := _loop(u, 1.0 + wave * sin(k * 1.55 + phase))
		way.append(Vector3(p.x, 11.0 + [2.2, 3.6, 5.0][rank] * sin(k * 0.95 + phase), p.y))
	var long := vol.pos.distance_to(way[0])
	for k in n:
		var a: Vector3 = way[maxi(k - 1, 0)]
		var b: Vector3 = way[mini(k + 1, n - 1)]
		if k > 0:
			long += way[k].distance_to(way[k - 1])
		var h := atan2(b.x - a.x, b.z - a.z)
		var m := _piece("anneau", Color("#8cc4f4"))
		m.position = way[k]
		m.rotation.y = h
		m.scale = Vector3(r, r, r * 0.8)
		rings.append({"p": way[k], "a": h, "r": r, "n": m, "ok": false})
	total = n
	time = long / Vol.VITE.avion * [1.62, 1.40, 1.22][rank] + 4.0
	_paint_next()


func _paint_next() -> void:
	for k in rings.size():
		var m: MeshInstance3D = rings[k].n
		if k < next:
			m.visible = false
			continue
		var c := Color("#ffc94d") if k == next else (Color("#ffe6a8") if k == next + 1 else Color("#8cc4f4"))
		var key := "%s %s" % [c.to_html(false), 0.75 if k == next else 0.35]
		if not _mats.has(key):
			_mats[key] = Modeles.objet({"teinte_a": c, "teinte_b": Color.WHITE, "teinte_c": Color("#ffc94d"), "lueur_jour": 0.75 if k == next else 0.35})
		m.material_override = _mats[key]
		m.visible = k < next + 5
	target = rings[next].p if next < rings.size() else Vector3.INF


func _through() -> void:
	## L'avion vient-il de traverser l'anneau attendu ?
	if next >= rings.size():
		return
	var g: Dictionary = rings[next]
	var n := Vector3(sin(g.a), 0, cos(g.a))
	var a: float = (_was - g.p).dot(n)
	var b: float = (vol.pos + Vector3(0, 1.0, 0) - g.p).dot(n)
	if a < 0.0 and b >= 0.0:
		var q := _was.lerp(vol.pos + Vector3(0, 1.0, 0), a / (a - b))
		if q.distance_to(g.p) <= float(g.r) + 0.55:
			g.ok = true
			pts += 1
			streak += 1
			Son.play("anneau", -3.0, 1.0 + minf(streak, 12) * 0.035)
			Settings.vibrate(12)
			vol.main.fx.burst("etoile", g.p, 14)
			vol.gauge = minf(1.0, vol.gauge + 0.34)
			_advance()
		elif q.distance_to(g.p) < 26.0:
			_miss()
	elif b > 9.0 and next + 1 < rings.size() and vol.pos.distance_to(rings[next + 1].p) < vol.pos.distance_to(g.p):
		_miss()


func _miss() -> void:
	missed += 1
	streak = 0
	Son.play("rate", -6.0)
	vol.ui.big("Raté…", Color("#ffb0a0"), 0.7)
	_advance()


func _advance() -> void:
	next += 1
	_paint_next()
	if next >= rings.size():
		_finish()


# --- les colis -------------------------------------------------------------------------------------------------------------------------------

func _lay_rafts() -> void:
	var n: int = [6, 7, 8][rank]
	total = n
	time = [105.0, 100.0, 92.0][rank]
	for k in n:
		var p := Vector2.INF
		for tries in 30:
			var q := _loop(lerpf(0.15, 0.93, float(k) / (n - 1)) + _rng.randf_range(-0.02, 0.02) * (1 + tries * 0.2), _rng.randf_range(0.80, 1.04))
			if Navigation.deep(vol.main.walk, q, 3.4) and Large.islet_at(q, 5.0) == "" and q.distance_to(vol.field()[0]) > 20.0 and not Places.inside_of(Places.SEA, q):
				p = q
				break
		if p == Vector2.INF:
			continue
		var m := _piece("cible", Color(COULEURS[k % COULEURS.size()]))
		m.position = Vector3(p.x, 0.04, p.y)
		m.rotation.y = _rng.randf() * TAU
		m.scale = Vector3.ONE * [1.5, 1.3, 1.15][rank]
		rafts.append({"p": Vector3(p.x, 0.1, p.y), "n": m, "best": 0, "r": 2.6 * m.scale.x})
	total = rafts.size()
	left = total + 3
	_mark = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95
	tm.outer_radius = 1.2
	tm.rings = 28
	tm.ring_segments = 6
	_mark.mesh = tm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.no_depth_test = true
	_mark.material_override = sm
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mark)


func _fall_at() -> Vector3:
	## Où tomberait un colis lâché maintenant.
	var f := vol._fwd() * vol.v * PORTE
	var d := maxf(vol.pos.y - 0.4, 0.0) / CHUTE
	return Vector3(vol.pos.x + f.x * d, 0.14, vol.pos.z + f.z * d)


func drop() -> bool:
	if not running or left <= 0:
		return false
	left -= 1
	var n := _piece("colis", Color(COULEURS[left % COULEURS.size()]))
	n.position = vol.pos - Vector3(0, 0.4, 0)
	parcels.append({"n": n, "v": vol._fwd() * vol.v * PORTE - Vector3(0, CHUTE, 0), "t": 0.0, "to": _fall_at()})
	Son.play("lancer", -4.0)
	return true


func _post(delta: float) -> void:
	var at := _fall_at()
	_mark.position = at
	var on := 0
	var near := 1e9
	target = Vector3.INF
	for r in rafts:
		var d := Vector2(at.x - r.p.x, at.z - r.p.z).length()
		if d < float(r.r):
			on = 3 if d < float(r.r) * 0.38 else (2 if d < float(r.r) * 0.70 else 1)
		if int(r.best) == 0 and vol.pos.distance_to(r.p) < near and vol._fwd().dot((r.p as Vector3) - vol.pos) > -12.0:
			near = vol.pos.distance_to(r.p)
			target = r.p + Vector3(0, 2.5, 0)
	if target == Vector3.INF:
		for r in rafts:
			if int(r.best) == 0:
				target = r.p + Vector3(0, 2.5, 0)
	(_mark.material_override as StandardMaterial3D).albedo_color = [Color(1, 1, 1, 0.75), Color("#ffe08a"), Color("#a8ffb0"), Color("#5cff8a")][on]
	_mark.scale = Vector3.ONE * (1.0 + 0.10 * sin(t * 8.0)) * (1.25 if on == 3 else 1.0)
	for p: Dictionary in parcels.duplicate():
		p.t = float(p.t) + delta
		var n: MeshInstance3D = p.n
		n.position += (p.v as Vector3) * delta
		n.rotation = Vector3(sin(float(p.t) * 2.3) * 0.14, float(p.t) * 0.8, cos(float(p.t) * 1.9) * 0.12)
		if n.position.y > 0.42:
			continue
		parcels.erase(p)
		_delivered(n.position)
		n.queue_free()


func _delivered(at: Vector3) -> void:
	for r in rafts:
		var d := Vector2(at.x - r.p.x, at.z - r.p.z).length()
		if d > float(r.r):
			continue
		var s := 3 if d < float(r.r) * 0.38 else (2 if d < float(r.r) * 0.70 else 1)
		var plus := maxi(0, s - int(r.best))
		pts += plus
		bulls += 1 if s == 3 else 0
		r.best = maxi(int(r.best), s)
		Son.play("succes" if s == 3 else "poser", -4.0, 1.0 if s == 3 else 1.2)
		vol.main.fx.burst("etoile" if s == 3 else "poussiere", r.p, 16)
		vol.ui.big(["", "Livré !", "Bien visé !", "En plein centre !"][s], Color("#a8ffd0") if s == 3 else Color("#ffe08a"), 1.0)
		if rafts.all(func(x: Dictionary) -> bool: return int(x.best) > 0) and parcels.is_empty() and (left <= 0 or rafts.all(func(x: Dictionary) -> bool: return int(x.best) == 3)):
			_finish()
		return
	Son.play("plouf", -6.0)
	vol.main.fx.burst("eau", at, 12)
	vol.ui.big("Plouf !", Color("#9fdcff"), 0.8)


# --- les ballons --------------------------------------------------------------------------------------------------------------------------------

func _blow_balloons() -> void:
	time = 80.0
	total = [16, 26, 36][rank]
	for k in BALLONS:
		_balloon("or" if k % 9 == 4 else "")
	for k in [3, 5, 7][rank]:
		_balloon("gris")


func _balloon(sort: String, k := -1) -> void:
	var p := Vector3.INF
	for tries in 24:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(0.35, 1.0)
		var q := MILIEU + Vector2(cos(a) * 92.0, sin(a) * 68.0) * r
		var h := 0.0
		if maxf(absf(q.x), absf(q.y)) < vol.main.data.size * 0.5 - 1.0:
			h = maxf(0.0, vol.main.data.height(q.x, q.y))
		p = Vector3(q.x, (h + 9.6 if h > 0.05 else 4.0) + _rng.randf_range(0.0, 7.5), q.y)
		if p.distance_to(vol.pos) > 16.0 and not balls.any(func(b: Dictionary) -> bool: return b.on and (b.p as Vector3).distance_to(p) < 6.0) and Vector2(p.x, p.z).distance_to(vol.field()[0]) > 12.0:
			break
	var b := {"p": p, "k": sort, "on": true, "t": _rng.randf() * TAU, "back": 0.0}
	if k >= 0:
		b["n"] = balls[k].n
		balls[k] = b
	else:
		b["n"] = _piece("nuage_gris" if sort == "gris" else ("ballon_or" if sort == "or" else "ballon"), Color("#ffc63a") if sort == "or" else Color(COULEURS[_rng.randi() % COULEURS.size()]), null, 0.30)
		b.n.scale = Vector3.ONE * (1.7 if sort != "gris" else 1.35)
		balls.append(b)
	b.n.position = p
	b.n.visible = true


func _pop(delta: float) -> void:
	var reach: float = [2.7, 2.35, 2.05][rank]
	var c := vol.pos + Vector3(0, 1.0, 0)
	var near := 1e9
	target = Vector3.INF
	for k in balls.size():
		var b := balls[k]
		if not b.on:
			b.back = float(b.back) - delta
			if b.back <= 0.0:
				_balloon(b.k, k)
			continue
		b.t = float(b.t) + delta
		var q: Vector3 = b.p + Vector3(0, sin(float(b.t) * 1.1) * 0.5, 0)
		if b.k == "or":
			q += Vector3(cos(float(b.t) * 0.55), 0, sin(float(b.t) * 0.55)) * 3.5
		b.n.position = q
		if b.k == "gris":
			b.n.rotation.y = lerp_angle(b.n.rotation.y, atan2(c.x - q.x, c.z - q.z), 1.0 - exp(-delta * 2.0))
		else:
			b.n.rotation.y += delta * 0.4
		var d := Geometry3D.get_closest_point_to_segment(q, _was, c).distance_to(q)
		if d < reach + (0.4 if b.k == "gris" else 0.0):
			_touch(b, q)
		elif b.k != "gris":
			# plutôt devant soi : un avion ne fait pas demi-tour sur place
			var e := c.distance_to(q) * (0.6 if b.k == "or" else 1.0) * (1.6 - 0.9 * vol._fwd().dot((q - c).normalized()))
			if e < near:
				near = e
				target = q


func _touch(b: Dictionary, q: Vector3) -> void:
	b.on = false
	b.n.visible = false
	b.back = _rng.randf_range(4.0, 8.0)
	if b.k == "gris":
		storms += 1
		streak = 0
		pts = maxi(0, pts - 3)
		_shake = 0.6
		Son.play("tonnerre", -12.0, 1.4)
		vol.v *= 0.55
		vol.ui.big("Aïe, un orage ! -3", Color("#c3b8ff"), 0.9)
		return
	popped += 1
	streak += 1
	var gain := 5 if b.k == "or" else 1
	golden += 1 if b.k == "or" else 0
	pts += gain
	Son.play("ombre_eclate", -3.0, 1.15 + minf(streak, 14) * 0.03)
	Settings.vibrate(10)
	vol.main.fx.burst("confettis" if b.k == "or" else "etoile", q, 16)
	vol.gauge = minf(1.0, vol.gauge + 0.10)
	if b.k == "or":
		vol.ui.big("+5", Color("#ffe08a"), 0.8)


# --- à chaque image -------------------------------------------------------------------------------------------------------------------------------

func fly(delta: float) -> void:
	if not running:
		return
	t += delta
	match kind:
		"anneaux":
			_through()
		"colis":
			_post(delta)
		"ballons":
			_pop(delta)
	_was = vol.pos + Vector3(0, 1.0, 0)
	if running and kind != "anneaux" and t >= time or kind == "anneaux" and t >= time * 1.9:
		_finish()


func _process(delta: float) -> void:
	if kind == "anneaux" and next < rings.size():
		var m: MeshInstance3D = rings[next].n
		m.rotation.z += delta * 0.8
		var k := float(rings[next].r) * (1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.006))
		m.scale = Vector3(k, k, float(rings[next].r) * 0.8)


func _finish() -> void:
	if not running:
		return
	running = false
	target = Vector3.INF
	if _mark:
		_mark.visible = false
	ended.emit()


# --- le bilan -----------------------------------------------------------------------------------------------------------------------------------------

func tally() -> int:
	## Un seul nombre, pour comparer deux pilotes : le plus grand gagne.
	if kind != "anneaux":
		return pts
	return pts * 100 + (maxi(0, roundi((time * 2.0 - t) * 10.0)) if pts == total else 0)


func mark() -> float:
	return t if kind == "anneaux" else float(pts)


func stars() -> int:
	match kind:
		"anneaux":
			if pts == total and t <= time:
				return 3
			return 2 if pts >= ceili(total * 0.75) else (1 if pts >= ceili(total * 0.45) else 0)
		"colis":
			var k := float(pts) / maxf(1.0, total * 3.0)
			return 3 if k >= 0.80 else (2 if k >= 0.52 else (1 if k >= 0.24 else 0))
	return 3 if pts >= total else (2 if pts >= roundi(total * 0.62) else (1 if pts >= roundi(total * 0.30) else 0))


func score_text() -> String:
	match kind:
		"anneaux":
			return "%d/%d" % [pts, total]
		"colis":
			return "%d/%d" % [pts, total * 3]
	return str(pts)


func lines() -> Array:
	match kind:
		"anneaux":
			var l := [["eclat", "%d anneau%s sur %d" % [pts, "x" if pts > 1 else "", total]], ["chrono", "Ton temps : %s. À battre : %s" % [CourseMousse.clock_text(t), CourseMousse.clock_text(time)]]]
			if pts < total:
				l.append(["etoile", "Trois étoiles : tous les anneaux, dans le temps"])
			return l
		"colis":
			var done := rafts.filter(func(r: Dictionary) -> bool: return int(r.best) > 0).size()
			return [["cadeau", "%d radeau%s livré%s sur %d" % [done, "x" if done > 1 else "", "s" if done > 1 else "", total]], ["eclat", "%d en plein centre" % bulls]]
	var l := [["balle", "%d ballon%s éclaté%s" % [popped, "s" if popped > 1 else "", "s" if popped > 1 else ""]]]
	if golden > 0:
		l.append(["etoile", "%d ballon%s étoilé%s" % [golden, "s" if golden > 1 else "", "s" if golden > 1 else ""]])
	if storms > 0:
		l.append(["orage", "%d orage%s dans les ailes" % [storms, "s" if storms > 1 else ""]])
	l.append(["coupe", "Trois étoiles : %d points" % total] if pts < total else ["coupe", "%d points" % pts])
	return l
