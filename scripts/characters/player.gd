class_name Player
extends Node3D
## Contrôle du personnage : joystick ou toucher, marche, course, saut, actions et assise.

signal arrived
signal stepped(surface: String, running: bool)
signal slid(begins: bool)            ## on file sur la glace ; « begins » : on vient de se laisser glisser
signal landed
signal water(entered: bool)
signal fell                          ## retombé du haut d'une falaise

const WALK_SPEED := 1.75
const RUN_SPEED := 4.3
const PERSONAL_SPACE := 0.46
const RADIUS := 0.22

var avatar: Avatar
var walk: WalkMap
var locked := false
var sitting := false
var dir := Vector2(0, 1)
var speed := 0.0
var stick := Vector2.ZERO            ## direction voulue dans le plan du monde, longueur 0..1
var slip := 0.0                      ## la glace sous les pieds : voir WalkMap.slick
var _pushes := false
var _frost := 0.0
var path := PackedVector2Array()
var jump_t := -1.0
var aloft := false                   ## en plein rebond : c'est le trampoline qui tient la hauteur
var neighbour: Node3D                ## habitant à ne pas traverser
var _squeeze := 0.0                  ## depuis combien de temps on pousse contre lui
var emote_loop := "":                ## geste en boucle (danse, réflexion) tant que le joueur ne bouge pas
	set(v):
		emote_loop = v
		emote_pace = 1.0
var emote_pace := 1.0                ## son allure : sur scène, elle suit la musique
var floored := false                 ## tombé assis, dans un jeu : il reste par terre jusqu'à ce que le jeu le relève
var ride: Monture                    ## véhicule sous ses pieds (ride.id vaut « » à pied)
var aboard: Monture                  ## le véhicule d'un ami qui nous emmène (voir Equipage) : c'est lui qui tient notre place

var pace := 1.0                      ## allure : un plat léger la relève, le ventre vide la baisse
var sway := 1.0                      ## ce qu'un jeu y change : la peinture des autres, un fanion à l'épaule
var over := {}                       ## saut lancé en cours : {a, p, y0, y, d, t, T}
var outside_ := true                 ## dehors, sur l'île
var can_swim := false                ## il a sa combinaison
var swimming := false
var diving := false                  ## sous l'eau : c'est la plongée qui tient la hauteur
var sail := Callable()               ## à bord du petit bateau : (d'où, mouvement) -> où l'on arrive (voir Navigation)

var _vel := Vector2.ZERO
var _phase := 0.0
var _y := 0.0
var _stuck := 0.0
var _path_i := 0
var _tries := 0
var _roll := 0.0                     ## vitesse du véhicule


func _ready() -> void:
	avatar = Avatar.new()
	avatar.lit = true
	add_child(avatar)
	ride = Monture.new()
	ride.avatar = avatar
	add_child(ride)


func mount(id: String, color := 0) -> void:
	emote_loop = ""
	avatar.stop_action()
	_roll = minf(speed, 3.0)
	ride.ride(id, color)


func dismount() -> void:
	over = {}
	if ride.id != "":
		_roll = 0.0
		ride.get_off()


func teleport(p: Vector2, face := Vector2.ZERO) -> void:
	if not p.is_finite():                # un endroit qui n'existe plus : mieux vaut ne pas bouger que se perdre
		return
	global_position = Vector3(p.x, walk.height(p.x, p.y), p.y)
	_y = global_position.y
	_vel = Vector2.ZERO
	aloft = false
	over = {}
	diving = false
	_wet(false)
	path = PackedVector2Array()
	if face != Vector2.ZERO:
		dir = face.normalized()
		rotation.y = atan2(dir.x, dir.y)


func place(p: Vector2) -> void:
	## Un petit pas décidé par une scène : ni saut de caméra, ni élan perdu.
	if not p.is_finite():
		return
	global_position = Vector3(p.x, walk.height(p.x, p.y), p.y)


func pos2() -> Vector2:
	return Vector2(global_position.x, global_position.z)


func face_toward(p: Vector3) -> void:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z)
	if d.length() > 0.05:
		dir = d.normalized()


func go_to(p: Vector2) -> bool:
	if can_swim and ride.id == "":
		# d'une rive à l'autre : tout droit si c'est possible ; sinon la rive la plus proche, puis à la nage
		if (swimming or walk.swimmable(p.x, p.y)) and walk.swim_clear(pos2(), p):
			follow(PackedVector2Array([p]))
			return true
		if walk.swimmable(p.x, p.y):
			var shore := walk.find_path(pos2(), p)
			if not shore.is_empty() and shore[-1].distance_to(p) < 14.0 and walk.swim_clear(shore[-1], p):
				shore.append(p)
				follow(shore)
				return true
	var pts := walk.find_path(pos2(), p)
	if can_swim and ride.id == "":
		var long := 0.0
		for k in pts.size():
			long += pts[k].distance_to(pts[k - 1] if k > 0 else pos2())
		if (pts.is_empty() or long > pos2().distance_to(p) * 1.25) and walk.swim_clear(pos2(), p):
			pts = PackedVector2Array([p])          # couper par la rivière est plus court
	if pts.is_empty():
		return false
	follow(pts)
	return true


func follow(pts: PackedVector2Array) -> void:
	## Suit un chemin déjà calculé.
	path = pts
	_path_i = 0
	_stuck = 0.0
	_tries = 0


func stop_path() -> void:
	path = PackedVector2Array()


func afloat(p: Vector2, face := Vector2.ZERO) -> void:
	## Directement à la surface de l'eau, sans éclaboussures : on remonte des profondeurs.
	teleport(p, face)
	swimming = true
	_y = walk.water_y(p.x, p.y) - 0.44
	global_position.y = _y


func _wet(on: bool) -> void:
	if swimming == on:
		return
	swimming = on
	jump_t = -1.0
	water.emit(on)


func hop(to: Vector2, y: float, high: float, time: float) -> void:
	## Un bond d'ici jusqu'à un endroit, à la hauteur voulue ; le corps suit, l'ombre reste au sol.
	aloft = true
	jump_t = -1.0
	var a := global_position
	avatar.play_action("jump", 0.06)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		if aloft:
			global_position = Vector3(lerpf(a.x, to.x, k), lerpf(a.y, y, k) + sin(k * PI) * high, lerpf(a.z, to.y, k)), 0.0, 1.0, time)
	await tw.finished


func jump() -> void:
	if jump_t < 0.0 and over.is_empty() and not locked and not sitting and not swimming and not floats():
		var l := ahead()
		if not l.is_empty():
			# une rivière à franchir ou une falaise à descendre : on s'élance
			_launch(l)
			Son.play("saut", -3.0, 1.12)
			return
		jump_t = 0.0
		if ride.id == "":
			avatar.play_action("jump", 0.06)
		Son.play("saut", -6.0)


func _launch(l: Dictionary) -> void:
	## Un saut vers un endroit précis : par-dessus l'eau, en bas d'une falaise, sur une terrasse, ou de la terrasse au sol.
	var up: float = l.get("elan", UP)
	var t: float = maxf(0.42, float(l.d) / maxf(_roll, 4.4)) if not l.has("chute") else (up + sqrt(up * up + 2.0 * FALL * float(l.chute))) / FALL
	over = l.merged({"a": pos2(), "y0": _y, "t": 0.0, "T": t})
	stop_path()
	if ride.id == "":
		avatar.play_action("jump", 0.06)


const UP := 3.4                      ## élan vers le haut et pesanteur d'un saut de falaise : plus doux que dans la vraie vie
const FALL := 11.0


func ahead() -> Dictionary:
	## Le grand saut possible d'ici : par-dessus la rivière en roulant, ou du haut d'une falaise. {} sinon.
	if not outside_ or sitting or swimming or floats() or not over.is_empty():
		return {}
	var up := walk.step_up(pos2(), dir)
	if not up.is_empty():
		return up
	if glides():
		var l := walk.leap(pos2(), dir, _roll)
		if not l.is_empty() and _comes_back(l):
			return l
	var low := walk.step_down(pos2(), dir)
	if not low.is_empty():
		return low
	var down := walk.plunge(pos2(), dir, can_swim)
	return down if _comes_back(down) else {}


const RETOUR := 26.0                 ## mètres à pied : au-delà, il faudrait « faire tout le tour »

func _comes_back(l: Dictionary) -> bool:
	## On ne saute pas là d'où l'on ne reviendrait pas. Au Monde des Nuages, le retour doit même être court : au pied des
	## falaises, les rebords se perdent dans les nuages et l'on n'y retrouve plus son chemin.
	if l.is_empty() or walk.data == null or walk.building:
		return true
	if walk.data.abyss():
		var back := walk.way_back(l.p, pos2())
		return l.has("eau") or back >= 0.0 and back < RETOUR
	# ailleurs, seul le pied d'une falaise sans issue est interdit, et seulement à qui ne sait ni nager ni franchir l'eau
	return not l.has("chute") or can_swim or glides() or l.has("eau") or walk.way_back(l.p, pos2()) >= 0.0


func girth() -> float:
	## La place que l'on prend : à pied ou à vélo, presque rien ; au volant, la largeur de l'engin.
	return maxf(RADIUS, float(ride.spec.get("large", 0.0))) if ride.id != "" else RADIUS


func hovers() -> bool:
	## Le nuage glisse au-dessus de l'eau comme de l'herbe.
	return ride.id in ["nuage", "dragon"]


func floats() -> bool:
	## À bord du petit bateau : c'est la mer qui le porte.
	return ride.id == "bateau"


func over_water() -> bool:
	## Porté par le nuage là où l'on n'a pas pied, et sans combinaison pour nager : on ne descend pas ici.
	return hovers() and not can_swim and walk.data != null and walk.swimmable(global_position.x, global_position.z) and walk.floor_at(global_position.x, global_position.z) < -100.0


func glides() -> bool:
	## Rollers et skateboard savent sauter les rivières.
	return ride.id in ["roller", "skateboard"]


func _fly(delta: float) -> void:
	## Le saut lancé : une belle courbe d'une rive à l'autre, sans pouvoir tomber à l'eau.
	over.t += delta
	var k := clampf(float(over.t) / float(over.T), 0.0, 1.0)
	var q: Vector2 = (over.a as Vector2).lerp(over.p, k)
	var before := pos2()
	var h := lerpf(over.y0, over.y, k) + sin(k * PI) * (0.42 + float(over.d) * 0.13)
	if over.has("chute"):
		h = maxf(float(over.y), float(over.y0) + float(over.get("elan", UP)) * float(over.t) - FALL * 0.5 * float(over.t) * float(over.t))
		if ride.id == "" and not avatar.in_action() and not over.has("elan"):
			avatar.play_loop("float", 0.2, 1.5)      # les bras battent l'air
	global_position = Vector3(q.x, h, q.y)
	speed = q.distance_to(before) / maxf(delta, 0.0001)
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-delta * 16.0))
	ride.air = k
	if k >= 1.0:
		_y = over.y
		var hard: bool = over.has("chute") and not over.has("eau") and not over.has("elan")
		var wet: bool = over.has("eau")
		over = {}
		ride.air = -1.0
		_vel = Vector2.ZERO if ride.id == "" else _vel
		if wet:
			dismount()
			_wet(true)
		else:
			Son.play("poser", -5.0, 1.2)
		if hard:
			Settings.vibrate(35)
			fell.emit()
		landed.emit()


func sit_at(p: Vector3, face: Vector2, ground := false) -> void:
	dismount()
	stop_path()
	emote_loop = ""
	sitting = true
	global_position = p
	_y = p.y
	dir = face.normalized()
	rotation.y = atan2(dir.x, dir.y)
	avatar.stop_action()
	avatar.play_loop("sit_ground" if ground else "sit", 0.25)


func lie_at(p: Vector3, yaw: float) -> void:
	## Allongé (lit, réveil sur l'herbe) : même verrou que l'assise.
	dismount()
	stop_path()
	emote_loop = ""
	sitting = true
	_vel = Vector2.ZERO
	global_position = p
	_y = p.y
	dir = Vector2(sin(yaw), cos(yaw))
	rotation.y = yaw
	avatar.stop_action()
	avatar.play_loop("sleep", 0.0)


func stand_up(p := Vector2.INF) -> void:
	sitting = false
	if p != Vector2.INF:
		global_position = Vector3(p.x, walk.height(p.x, p.y), p.y)
		_y = global_position.y
	avatar.play_loop("idle", 0.25)


func _process(delta: float) -> void:
	## Sous vingt images par seconde, deux petits pas au lieu d'un : sur un téléphone qui peine, on avance aussi vite qu'ailleurs, et l'on ne
	## traverse toujours aucun mur.
	delta = minf(delta, 0.1)
	if delta > 0.05:
		_advance(delta * 0.5)
		_advance(delta * 0.5)
	else:
		_advance(delta)


func _advance(delta: float) -> void:
	if aboard:
		_vel = Vector2.ZERO
		speed = aboard.speed
		dir = Vector2(sin(rotation.y), cos(rotation.y))
		RenderingServer.global_shader_parameter_set("player_pos", global_position)
		return
	if not over.is_empty():
		_fly(delta)
		ride.speed = speed
		ride.turning = 0.0
		if ride.id != "":
			ride.roll(delta)
		RenderingServer.global_shader_parameter_set("player_pos", global_position)
		return
	var want := Vector2.ZERO
	if not locked and not sitting:
		if stick.length() > 0.12:
			want = stick.limit_length(1.0)
			stop_path()
		elif path.size() > 0:
			want = _follow_path(delta)
	var target_v := Vector2.ZERO
	var rolling := ride.id != ""
	var was := dir
	if rolling:
		_drive(delta, want)
	else:
		if want != Vector2.ZERO:
			var k := want.length()
			var v := lerpf(WALK_SPEED * 0.55, WALK_SPEED, k / 0.62) if k < 0.62 else lerpf(WALK_SPEED, RUN_SPEED, (k - 0.62) / 0.38)
			target_v = want.normalized() * (v if not swimming else v * 0.58) * pace * sway
		var hold := 12.0 if want != Vector2.ZERO else 16.0
		if jump_t < 0.0:
			slip = walk.slick(global_position.x, global_position.z) if not (locked or sitting or swimming or hovers() or floats()) else 0.0
		if slip > 0.0:
			# sur la glace, l'élan vient doucement et il reste ; quand on suit un chemin touché du doigt, on se retient un peu
			hold *= pow((5.0 if path.size() > 0 else (2.3 if want != Vector2.ZERO else 1.2)) / hold, slip)
			_slide(delta, want != Vector2.ZERO)
		_vel = _vel.lerp(target_v, 1.0 - exp(-delta * hold))
	if _vel.length() < 0.03:
		_vel = Vector2.ZERO
	var before := pos2()
	if _vel != Vector2.ZERO:
		var p: Vector2
		if floats():
			p = sail.call(before, _vel * delta) if sail.is_valid() else before
		else:
			p = walk.slide(before, _vel * delta, girth() if path.is_empty() else RADIUS) if (not can_swim or rolling) and not hovers() else walk.swim(before, _vel * delta, RADIUS, swimming and not rolling)
		global_position.x = p.x
		global_position.z = p.y
		if want != Vector2.ZERO and path.is_empty() and jump_t < 0.0 and not aloft and not floats() and p.distance_to(before) < _vel.length() * delta * 0.5:
			# on pousse contre le vide : au bord d'une terrasse ou d'une rampe, on descend d'un petit saut, de n'importe quel côté
			var low := walk.step_down(before, want.normalized())
			if not low.is_empty():
				_launch(low)
				Son.play("saut", -9.0, 1.15)
				return
		if slip > 0.0 and p.distance_to(before) < _vel.length() * delta * 0.6:
			_vel = (p - before) / maxf(delta, 0.0001)      # contre un mur, la glissade s'arrête
		if path.size() > 0 and p.distance_to(before) < _vel.length() * delta * 0.2:
			_stuck += delta
			if _stuck > 0.5:
				_stuck = 0.0
				_detour(before)
		elif path.size() > 0:
			_stuck = maxf(0.0, _stuck - delta)
		if rolling:
			# contre un mur, on perd son élan ; de biais, on glisse le long
			_roll = minf(_roll, p.distance_to(before) / maxf(delta, 0.0001) + 0.5)
		else:
			dir = dir.slerp(_vel.normalized(), 1.0 - exp(-delta * 13.0)) if absf(dir.angle_to(_vel)) < 3.0 else dir.rotated(0.5)
	if not sitting and not rolling and not aloft:
		var q := pos2()
		_wet(can_swim and walk.swimmable(q.x, q.y) and (swimming or walk.floor_at(q.x, q.y) < -100.0))
	_keep_distance(delta)
	speed = pos2().distance_to(before) / maxf(delta, 0.0001)
	if not floats():
		Jeu.state.stats.steps += speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.y), 1.0 - exp(-delta * 16.0))
	_vertical(delta)
	if rolling:
		ride.speed = speed
		ride.turning = was.angle_to(dir) / maxf(delta, 0.0001)
		ride.roll(delta)
	else:
		_animate(delta)
	RenderingServer.global_shader_parameter_set("player_pos", global_position)


func _slide(delta: float, pushes: bool) -> void:
	## Sur la glace : un peu de givre derrière soi, et l'on se laisse porter dès que l'on ne pousse plus.
	Gestes.teach(avatar)
	if _pushes and not pushes and _vel.length() > 1.3:
		slid.emit(true)
	_pushes = pushes
	_frost -= delta
	if _frost <= 0.0 and _vel.length() > 1.6 and jump_t < 0.0:
		_frost = 0.14
		slid.emit(false)


func _drive(delta: float, want: Vector2) -> void:
	## Conduite : on accélère, on tourne en courbe, on continue sur sa lancée. Le sable et l'eau freinent.
	var s: Dictionary = ride.spec
	var ground := walk.surface(global_position.x, global_position.z)
	var grip: float = {"sable": 0.70, "eau": 0.48, "terre": 1.06, "pierre": 1.06, "bois": 1.0}.get(ground, 0.94) if not hovers() and not floats() else 1.0
	ride.pushing = want != Vector2.ZERO
	if want != Vector2.ZERO:
		var a := dir.angle_to(want)
		# à l'arrêt, on pivote presque sur place ; lancé, on décrit une courbe
		var rate := float(s.tour) * lerpf(2.6 if not floats() else 1.0, 1.0, clampf(_roll / float(s.v), 0.0, 1.0))
		dir = dir.rotated(clampf(a, -rate * delta, rate * delta))
		var goal := float(s.v) * grip * lerpf(0.32, 1.0, clampf((want.length() - 0.15) / 0.80, 0.0, 1.0)) * clampf(1.12 - absf(a) * 0.45, 0.20, 1.0) * minf(pace, 1.0)
		_roll = move_toward(_roll, goal, delta * (float(s.acc) if goal > _roll else float(s.frein) * 2.4))
	else:
		_roll = move_toward(_roll, 0.0, delta * float(s.frein))
	_vel = dir * _roll


func _keep_distance(delta: float) -> void:
	## Ne traverse pas l'habitant : on s'écarte doucement s'il est trop près. S'il barre un passage étroit, on finit par se faufiler.
	if neighbour == null or locked or sitting or swimming or not neighbour.is_visible_in_tree():
		_squeeze = 0.0
		return
	var d := pos2() - Vector2(neighbour.global_position.x, neighbour.global_position.z)
	var l := d.length()
	if l > PERSONAL_SPACE + 0.3:
		_squeeze = 0.0
	elif _vel.length() > 0.4:
		if l < PERSONAL_SPACE + 0.08 and _vel.dot(d) < 0.0:
			_squeeze += delta                # on pousse contre lui
	else:
		_squeeze = maxf(0.0, _squeeze - delta * 2.0)
	if l < PERSONAL_SPACE and _squeeze < 0.9:
		var away := d / l if l > 0.02 else dir.orthogonal()
		var p := walk.slide(pos2(), away * minf(PERSONAL_SPACE - l, maxf(_vel.length(), 1.6) * delta * 1.1), RADIUS)
		global_position.x = p.x
		global_position.z = p.y


func _detour(p: Vector2) -> void:
	## Coincé : on oublie la case devant et on cherche un autre chemin, trois fois au plus.
	var goal := path[path.size() - 1]
	if neighbour and is_instance_valid(neighbour) and p.distance_to(Vector2(neighbour.global_position.x, neighbour.global_position.z)) < PERSONAL_SPACE + 0.35 and _squeeze < 0.9:
		_squeeze = 0.9                       # ce n'est qu'un habitant : le chemin reste bon, on passe à côté de lui
		return
	_tries += 1
	walk.avoid(p, path[_path_i] - p if _path_i < path.size() else dir)
	var n := _tries
	if n > 3 or not go_to(goal):
		stop_path()
		arrived.emit()
	_tries = n


func _follow_path(_delta: float) -> Vector2:
	var p := pos2()
	var near := Vector2(0.14, 0.38) if ride.id == "" else Vector2(0.55, 0.95)
	while _path_i < path.size() and p.distance_to(path[_path_i]) < (near.x if _path_i == path.size() - 1 else near.y):
		_path_i += 1
	if _path_i >= path.size():
		stop_path()
		arrived.emit()
		return Vector2.ZERO
	var d := path[_path_i] - p
	var left := d.length()
	for i in range(_path_i, path.size() - 1):
		left += path[i].distance_to(path[i + 1])
	return d.normalized() * (0.60 if left < 1.6 else 0.92)


func _vertical(delta: float) -> void:
	if sitting or aloft or diving:
		return
	if floats():
		_y = lerpf(_y, IslandData.SEA_LEVEL, 1.0 - exp(-delta * 9.0))      # le roulis, lui, vient de la monture
		global_position.y = _y
		return
	if swimming:
		var w := walk.water_y(global_position.x, global_position.z)
		_y = lerpf(_y, w - (0.36 if speed > 0.18 else 0.44), 1.0 - exp(-delta * 9.0))
		global_position.y = _y + sin(Time.get_ticks_msec() * 0.0022) * 0.018
		return
	var g := walk.height(global_position.x, global_position.z) if not hovers() or walk.data == null else walk.swim_height(pos2(), false)
	_y = lerpf(_y, g, 1.0 - exp(-delta * (18.0 if not hovers() else 9.0)))
	var off := 0.0
	if jump_t >= 0.0:
		jump_t += delta
		var k := clampf((jump_t - 0.13) / 0.40, 0.0, 1.0)
		off = sin(k * PI) * 0.46
		ride.air = k if k > 0.0 and k < 1.0 else -1.0
		if k >= 1.0:
			jump_t = -1.0
			landed.emit()
	global_position.y = _y + off


func _animate(_delta: float) -> void:
	if sitting:
		return
	if floored:
		avatar.play_loop("sit_ground", 0.2)
		return
	if swimming:
		if speed > 0.18 and avatar.in_action():
			avatar.stop_action()
		if not avatar.in_action():
			avatar.play_loop("swim" if speed > 0.18 or diving else "float", 0.25, clampf(speed / 1.6, 0.7, 1.5) if speed > 0.18 else 1.0)
		return
	if speed > 0.18 and jump_t < 0.0:
		emote_loop = ""
		if avatar.on_the_run():
			return
		if avatar.in_action():
			avatar.stop_action()
		if slip > 0.3 and not _pushes and speed > 0.35 and avatar.has_anim("equilibre"):
			avatar.play_loop("equilibre", 0.18)      # l'élan continue tout seul : on tient debout comme on peut
			return
		if not walk.rinks.is_empty() and slip > 0.3 and avatar.has_anim("patine"):
			avatar.play_loop("patine", 0.2, clampf(speed / 3.4, 0.6, 1.4))
			return
		var running := speed > 2.6
		var n := "run" if running else "walk"
		var rate := speed / (RUN_SPEED * 0.94 if running else WALK_SPEED * 0.92)
		avatar.play_loop(n, 0.14, clampf(rate, 0.55, 1.35))
		var length := avatar.anim.current_animation_length
		if length > 0.0 and String(avatar.anim.current_animation) == n:
			var ph := fposmod(avatar.anim.current_animation_position / length * 2.0, 1.0)
			if ph < _phase:
				stepped.emit(walk.surface(global_position.x, global_position.z), running)
			_phase = ph
	elif not avatar.in_action():
		avatar.play_loop(emote_loop if emote_loop != "" else "idle", 0.2, emote_pace)

