class_name GrandPrix
extends Node3D
## Une course de rollers : six patineurs, trois tours. Chacun est décrit par sa distance depuis le départ et son écart au milieu de la
## piste ; à l'intérieur d'un virage le chemin est vraiment plus court. L'image ne fait que suivre.

signal lap_done(n: int)
signal crossed(place: int)           ## le joueur passe la ligne d'arrivée
signal bumped(what: String)

const TOURS := 3
const V_MOI := 8.45                  ## vitesse du joueur, en mètres par seconde
const V_EUX := 7.72
const ELAN := 3.0                    ## le bouton d'accélération dure trois secondes
const REPOS := 10.0                  ## et se recharge en dix, plus vite en attrapant des étoiles
const BORD := 0.42                   ## demi-largeur d'un patineur
const SAUT := 0.62

var piste: PisteEtincelle
var racers: Array[Dictionary] = []
var me := {}
var steer := 0.0                     ## voulu par le joueur, de -1 (gauche) à 1 (droite)
var running := false
var time := 0.0
var stars := 0                       ## étoiles attrapées par le joueur
var help := false                    ## conduite aidée (réglage « simplifié »)
var hard := 0.0                      ## de 0 à 1 : les autres progressent avec nos victoires

var _long := 175.0
var _taken := {}                     ## étoile -> heure où elle revient
var _down := {}                      ## plot renversé -> heure où il se relève
var _cones: Array[Node3D] = []
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _fov := 50.0
var _back := 3.7
var _side := 0.0
var _high := 0.0
var _swing := 0.0                    ## après l'arrivée, la caméra passe devant
var _rng := RandomNumberGenerator.new()


func setup(p: PisteEtincelle, runners: Array) -> void:
	## runners : [{nom, fiche} ou {nom, look} pour le joueur], dans l'ordre de la grille.
	piste = p
	_long = PisteEtincelle.length()
	_rng.randomize()
	_cones = piste.cones
	for k in runners.size():
		_add(k, runners[k])
	_place_all(0.016)
	snap_camera()


func _add(k: int, d: Dictionary) -> void:
	var node := Node3D.new()
	add_child(node)
	var rig: CharacterRig
	if d.has("look"):
		rig = Avatar.new()
		node.add_child(rig)
		(rig as Avatar).apply_look(d.look)
	else:
		rig = HabitantRig.new()
		node.add_child(rig)
		(rig as HabitantRig).build(d.fiche)
	var ride := Monture.new()
	ride.avatar = rig
	node.add_child(ride)
	ride.ride("roller", int(d.get("couleur", k)))
	var r := {"nom": d.nom, "k": k, "node": node, "rig": rig, "ride": ride, "s": -1.6 - 1.25 * k, "u": [-1.5, 0.0, 1.5][k % 3] * (1.0 if k < 3 else 0.8) + (0.0 if k < 3 else 0.35), "v": 0.0, "vu": 0.0, "boost": 0.0, "energy": 0.0,
		"pad": 0.0, "trip": 0.0, "air": -1.0, "air_t": SAUT, "y0": 0.0, "h": 0.65, "lift": 0.0, "lap": 0, "end": -1.0, "place": 0, "moi": d.has("look"), "skill": float(d.get("force", 0.5)), "want": 0.0, "think": 0.0, "side": _rng.randf_range(-1.2, 1.2), "yaw": 0.0, "was": 0.0}
	racers.append(r)
	if r.moi:
		me = r


func go(good_start := false) -> void:
	running = true
	time = 0.0
	for r in racers:
		r.v = 1.5
		r.energy = 0.35 if r.moi else _rng.randf_range(0.1, 0.5)
	if good_start:
		me.pad = 1.3
		me.v = 5.0


func boost() -> bool:
	## Trois secondes d'élan.
	if not running or me.energy < 1.0 or me.end >= 0.0:
		return false
	me.boost = ELAN
	me.energy = 0.0
	Jeu.stat("elans")
	return true


func jump() -> bool:
	if not running or me.air >= 0.0 or me.trip > 0.0:
		return false
	_hop(me, 0.78, SAUT)
	return true


func _hop(r: Dictionary, h: float, t: float) -> void:
	r.air = 0.0
	r.air_t = t
	r.h = h
	r.y0 = r.lift


func place_of(r: Dictionary) -> int:
	if r.end >= 0.0:
		return r.place
	var n := 1
	for o in racers:
		if o != r and (o.end >= 0.0 or o.s > r.s):
			n += 1
	return n


func order() -> Array:
	var l := racers.duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return place_of(a) < place_of(b))
	return l


func lap_of(r: Dictionary) -> int:
	return clampi(int(floorf(maxf(r.s, 0.0) / _long)) + 1, 1, TOURS)


func _process(delta: float) -> void:
	var d := minf(delta, 0.05)
	var left := minf(delta, 0.25)
	# un téléphone qui peine garde la même course : on avance par petits pas
	while left > 0.0001:
		var h := minf(left, 1.0 / 45.0)
		_step(h)
		left -= h
	_place_all(d)


# --- la course ---------------------------------------------------------------------------------------------------------------

func _step(h: float) -> void:
	if running:
		time += h
	for r in racers:
		if running:
			_drive(r, h)
	if running:
		_bump(h)
	for i: int in _taken.keys():
		if time > _taken[i]:
			_taken.erase(i)
			if is_instance_valid(piste.stars[i]):
				piste.stars[i].visible = true
	for i: int in _down.keys():
		if time > _down[i]:
			_down.erase(i)
			_cones[i].visible = true


func _drive(r: Dictionary, h: float) -> void:
	var over: bool = r.end >= 0.0
	var k := PisteEtincelle.bend(r.s)
	var turn := 0.0
	if r.moi and not over:
		turn = steer
		if help:
			turn = clampf(steer + (_line(r, k) - r.u) * 0.22, -1.0, 1.0)
	else:
		turn = _think(r, k, h)
	for q: String in ["boost", "pad", "trip"]:
		r[q] = maxf(0.0, r[q] - h)
	if r.boost <= 0.0 and not over:
		r.energy = minf(1.0, r.energy + h / REPOS)
	# l'allure
	var top := V_MOI if r.moi else V_EUX * lerpf(0.955, 1.045, r.skill) * lerpf(1.0, 1.055, hard)
	if not r.moi:
		# les autres nous attendent un peu, ou s'accrochent : la course reste serrée
		var gap: float = me.s - r.s
		top *= 1.0 + clampf(gap / 60.0, -0.045, 0.060)
	if r.boost > 0.0:
		top *= 1.34
	if r.pad > 0.0:
		top *= 1.26
	if r.trip > 0.0:
		top *= 0.46
	if absf(r.u) > PisteEtincelle.data().large - BORD - 0.22:
		top *= 0.88                      # on frotte la bordure
	if over:
		top = lerpf(r.v, 4.2, 0.02)
	r.v = move_toward(r.v, top, h * (9.5 if r.v < top and (r.boost > 0.0 or r.pad > 0.0) else (4.6 if r.v < top else 6.5)))
	# de côté : on glisse, et un virage pousse vers l'extérieur
	var grip := 3.2 if r.air >= 0.0 else 9.0
	r.vu = lerpf(r.vu, turn * 4.6 * clampf(r.v / 5.0, 0.2, 1.0), 1.0 - exp(-h * grip))
	r.u += r.vu * h + k * r.v * r.v * 0.050 * h
	var lim := float(PisteEtincelle.data().large) - BORD
	if absf(r.u) > lim:
		r.u = clampf(r.u, -lim, lim)
		r.vu *= -0.25
	var from: float = r.s
	r.s += r.v / clampf(1.0 + k * r.u, 0.62, 1.55) * h
	_ground(r, h)
	if over:
		return
	_meet(r, from)
	var lap := int(floorf(r.s / _long))
	if lap > r.lap:
		r.lap = lap
		if lap >= TOURS:
			_finish(r)
		elif r.moi:
			lap_done.emit(lap + 1)


func _finish(r: Dictionary) -> void:
	var n := 1
	for o in racers:
		if o.end >= 0.0:
			n += 1
	r.place = n
	r.end = time
	r.boost = 0.0
	if r.moi:
		crossed.emit(n)


func close_ranks() -> void:
	## Le joueur est arrivé : les derniers reçoivent le temps qu'ils auraient fait.
	var rest := racers.filter(func(r: Dictionary) -> bool: return r.end < 0.0)
	rest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s > b.s)
	var n := racers.size() - rest.size()
	for r: Dictionary in rest:
		n += 1
		r.place = n
		r.end = time + maxf(0.2, (TOURS * _long - r.s) / maxf(V_EUX, 1.0))


func _ground(r: Dictionary, h: float) -> void:
	## Hauteur au-dessus de la piste : tremplins et sauts.
	var base := 0.0
	for p: Array in PisteEtincelle.data().rampes:
		var ds := _ahead(r.s, float(p[0]))        # distance qui reste jusqu'au milieu du tremplin
		if absf(ds) < 1.45 and absf(r.u - float(p[1])) < 1.45:
			var t := (1.45 - ds) / 2.9
			base = 0.62 * pow(clampf(t, 0.0, 1.0), 1.7)
			if t > 0.93 and r.air < 0.0 and r.v > 3.0:
				_hop(r, 0.95, 0.86)
				r.y0 = base
				r["envol"] = true
				if r.moi:
					bumped.emit("tremplin")
	if r.air >= 0.0:
		r.air += h / r.air_t
		var a: float = r.air
		r.lift = lerpf(r.y0, 0.0, a) + r.h * 4.0 * a * (1.0 - a)
		if a >= 1.0 or r.lift < base and a > 0.5:
			r.air = -1.0
			r.lift = base
			if r.get("envol", false):
				r.pad = maxf(r.pad, 0.75)      # bien retomber donne un petit élan
				r["envol"] = false
			if r.moi:
				bumped.emit("pose")
	else:
		r.lift = move_toward(r.lift, base, h * 6.0) if base < r.lift else base


func _ahead(s: float, target: float) -> float:
	return wrapf(target - s, -_long * 0.5, _long * 0.5)


func _meet(r: Dictionary, from: float) -> void:
	## Ce que l'on croise entre deux pas : plaques d'élan, plots, étoiles.
	var d := PisteEtincelle.data()
	for i in d.elans.size():
		var e: Array = d.elans[i]
		if r.lift < 0.25 and absf(_ahead(r.s, float(e[0]))) < 1.6 and absf(r.u - float(e[1])) < 1.15:
			if r.pad < 0.4 and r.moi:
				bumped.emit("elan")
				piste.pads[i].set_shader_parameter("eveil", 1.0)
				piste.create_tween().tween_property(piste.pads[i], "shader_parameter/eveil", 0.0, 0.5)
			r.pad = maxf(r.pad, 0.95)
	for i in d.plots.size():
		var c: Array = d.plots[i]
		if not _down.has(i) and _passed(from, r.s, float(c[0])) and absf(r.u - float(c[1])) < 0.56 and r.lift < 0.42:
			_down[i] = time + 9.0
			_cones[i].visible = false
			r.trip = 0.75
			r.rig.play_action("surprise") if r.rig.anim.has_animation("surprise") else null
			if r.moi:
				bumped.emit("plot")
	if not r.moi:
		return
	for i in d.etoiles.size():
		var c: Array = d.etoiles[i]
		if not _taken.has(i) and absf(_ahead(r.s, float(c[0]))) < 0.75 and absf(r.u - float(c[1])) < 0.85 and r.lift < 1.2:
			_taken[i] = time + 7.0
			piste.stars[i].visible = false
			stars += 1
			if r.boost <= 0.0:
				r.energy = minf(1.0, r.energy + 0.16)
			bumped.emit("etoile")


func _passed(a: float, b: float, target: float) -> bool:
	return _ahead(a, target) >= 0.0 and _ahead(b, target) < 0.0 and b - a < 5.0


func _bump(h: float) -> void:
	## Deux patineurs ne se traversent pas : ils s'écartent, et celui de derrière lève le pied.
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a := racers[i]
			var b := racers[j]
			var ds: float = b.s - a.s
			var du: float = b.u - a.u
			if absf(ds) > 1.05 or absf(du) > 0.86 or absf(a.lift - b.lift) > 0.7:
				continue
			var way := signf(du) if absf(du) > 0.02 else (1.0 if i % 2 else -1.0)
			var push := (0.86 - absf(du)) * 5.0 * h
			a.u -= way * push * (0.35 if a.moi else 1.0)
			b.u += way * push * (0.35 if b.moi else 1.0)
			var behind := a if ds > 0.0 else b
			if absf(du) < 0.45 and absf(ds) > 0.35:
				behind.v = minf(behind.v, (b if ds > 0.0 else a).v + 0.25)


func _line(r: Dictionary, k: float) -> float:
	## La bonne trajectoire : l'intérieur du virage qui vient, en évitant plots et bordures.
	var k2 := PisteEtincelle.bend(r.s + 9.0)
	var goal := clampf(-(k * 0.6 + k2) * 30.0, -2.3, 2.3) + float(r.side)
	for c: Array in PisteEtincelle.data().plots:
		var ds := _ahead(r.s, float(c[0]))
		if ds > 0.0 and ds < 8.0 and absf(goal - float(c[1])) < 0.95:
			goal = float(c[1]) + (1.1 if goal > float(c[1]) else -1.1)
	return clampf(goal, -2.9, 2.9)


func _think(r: Dictionary, k: float, h: float) -> float:
	## Les autres patineurs : trajectoire, dépassements, élans et petits sauts.
	r.think -= h
	if r.think <= 0.0:
		r.think = _rng.randf_range(0.20, 0.45)
		if _rng.randf() < 0.08:
			r.side = _rng.randf_range(-1.3, 1.3)
		var goal := _line(r, k)
		for e: Array in PisteEtincelle.data().elans:
			var ds := _ahead(r.s, float(e[0]))
			if ds > 1.0 and ds < 14.0 and _rng.randf() < 0.30 + 0.5 * r.skill:
				goal = float(e[1])
		for o in racers:
			if o != r and o.s > r.s and o.s - r.s < 3.4 and absf(o.u - goal) < 0.9 and o.v < r.v + 0.4:
				goal = o.u + (1.25 if goal >= o.u and o.u < 2.0 or o.u < -2.0 else -1.25)
		r.want = clampf(goal, -3.0, 3.0)
		if r.energy >= 1.0 and absf(k) < 0.035 and _rng.randf() < 0.10 + 0.14 * r.skill:
			r.boost = ELAN * 0.8
			r.energy = 0.0
	return clampf((r.want - r.u) * 0.9 - r.vu * 0.10, -1.0, 1.0)


# --- l'image ---------------------------------------------------------------------------------------------------------------------

func _place_all(delta: float) -> void:
	for r in racers:
		var p := PisteEtincelle.at(r.s, r.u, r.lift)
		var yaw := PisteEtincelle.heading(r.s) - clampf(r.vu / maxf(r.v, 3.0), -0.5, 0.5)
		r.node.position = p
		r.node.rotation.y = lerp_angle(r.node.rotation.y, yaw, 1.0 - exp(-delta * 12.0)) if r.was != 0.0 else yaw
		var ride: Monture = r.ride
		ride.speed = r.v
		ride.pushing = r.v > 0.6 and r.air < 0.0 and r.boost <= 0.0
		ride.turning = lerpf(ride.turning, angle_difference(yaw, r.was) / maxf(delta, 0.004) * 0.5 + r.vu * 0.28, 1.0 - exp(-delta * 9.0)) if r.was != 0.0 else 0.0
		ride.air = r.air
		r.was = yaw if yaw != 0.0 else 0.0001
		ride.roll(delta)


func eye(delta: float) -> Array:
	## La caméra court derrière le joueur ; après l'arrivée, elle passe devant lui.
	var ease_ := 1.0 - exp(-delta * 9.0)
	var fast := clampf((float(me.v) - 6.0) / 5.0, 0.0, 1.0)
	if me.end >= 0.0:
		_swing = move_toward(_swing, 1.0, delta * 0.8)
	_back = lerpf(_back, lerpf(3.7, 4.6, fast), 1.0 - exp(-delta * 2.6))
	_side = lerpf(_side, me.u, 1.0 - exp(-delta * 6.0))
	_high = lerpf(_high, me.lift, 1.0 - exp(-delta * 7.0))
	# le long de la piste, la caméra colle au patineur ; elle n'est souple que de côté et en hauteur
	var a := piste.to_global(PisteEtincelle.at(me.s - _back, _side * 0.80, 1.95 + _high * 0.35))
	var b := piste.to_global(PisteEtincelle.at(me.s + 3.4, _side * 0.88, 0.86 + _high * 0.5))
	if _swing > 0.0:
		var w := smoothstep(0.0, 1.0, _swing)
		a = a.lerp(piste.to_global(PisteEtincelle.at(me.s + 4.4, me.u - 1.6, 1.5)), w)
		b = b.lerp(piste.to_global(PisteEtincelle.at(me.s, me.u, 0.95 + me.lift)), w)
	_eye = a if _swing <= 0.0 else _eye.lerp(a, ease_)
	_look = b if _swing <= 0.0 else _look.lerp(b, 1.0 - exp(-delta * 13.0))
	_fov = lerpf(_fov, lerpf(50.0, 61.0, fast) if not Settings.get_v("reduce_motion") else 52.0, 1.0 - exp(-delta * 4.0))
	return [_eye, _look, _fov]


func snap_camera() -> void:
	_side = me.u
	_eye = piste.to_global(PisteEtincelle.at(me.s - _back, _side * 0.80, 1.95))
	_look = piste.to_global(PisteEtincelle.at(me.s + 3.4, _side * 0.88, 0.86))
	_fov = 50.0
