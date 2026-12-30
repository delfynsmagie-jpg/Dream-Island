class_name CameraRig
extends Node3D
## Caméra qui suit le joueur : rotation, plans de dialogue et d'essayage. Elle garde toujours la même distance ; le zoom ne sert
## qu'en mode photo et en mode construction. Rien ne s'ouvre devant elle : derrière une maison ou un arbre, le personnage est caché.
## C'est elle qui se redresse pour passer au-dessus des toits, au lieu de se retrouver dans les murs.

const PITCH_MIN := 0.10
const PITCH_MAX := 1.12
const WALK := 7.6                    ## distance du personnage en promenade, toujours la même
const DIST_MIN := 3.4                ## en mode construction, au plus près
const ABOVE := 1.13                  ## derrière un bâtiment, elle passe au-dessus du toit, sans regarder tout droit vers le bas
const AHEAD := 3.3                   ## mètres de vide qu'il lui faut devant elle : un toit ne remplit jamais l'image
const LEAST := 0.50                  ## contre un immeuble trop haut pour elle, au plus près : part de sa distance normale
const IN_DIST := 3.9                 ## dans une pièce : distance du personnage, pour une petite pièce et un écran large
const TURN := 0.62                   ## dans une pièce, on tourne la tête jusque-là, à gauche et à droite : jamais derrière soi
const LOW := 0.22                    ## et on ne regarde pas de plus bas que cela

var cam: Camera3D
var target: Node3D
var walk: WalkMap
var yaw := 0.35
var pitch := 0.42
var dist := WALK
var height_off := 0.78
var indoor := false                 ## pièce : angle limité, la caméra vise entre la pièce et le joueur
var room_center := Vector3.ZERO
var reduce := false                 ## réduit les mouvements (réglage de confort)
var airy := false                   ## lieu à part, en plein air
var ground := Callable()            ## (x, z) -> hauteur du sol de ce lieu à part, s'il a du relief : la caméra passe au-dessus
var _air_dist := WALK
var pilot := Callable()             ## une course, une grande cage : elles tiennent la caméra elles-mêmes, (delta) -> [d'où, vers où, angle]
var photo := false                  ## mode photo : on peut se baisser, s'approcher et tourner bien plus librement

var crowd := func() -> Array: return []      ## tous les personnages affichés, fournis par le jeu
var roofs := Callable()              ## (d'où, vers où, largeur) -> bâtiments que le regard frôle, fournis par le jeu (Batiments.along)

var far := 0.0                      ## distance dégagée trouvée par far_side()
var _stage := {}                    ## scène filmée par un plan imposé : {pos, faces, cast}
var _aside := false                 ## des passants se sont effacés pour ne pas la cacher
var _focus := Vector3.ZERO
var _yaw := 0.35
var _pitch := 0.42
var _dist := WALK
var _shot := {}                ## plan imposé (dialogue) : {pos, at, fov}
var _k := 0.0
var _fov := 42.0
var _lift := 0.0                    ## la caméra se redresse quand une falaise ou une butte cache le joueur
var _near := 1.0                    ## et s'approche si se redresser ne suffit pas
var _roof := [0.0, 1.0]             ## la même chose pour les toits : [redressement, part de la distance], recherché quelques fois par seconde
var _roof_in := 0


func _ready() -> void:
	cam = Camera3D.new()
	cam.near = 0.12
	cam.far = 280.0
	cam.fov = _fov
	cam.cull_mask = 0xFFFFF & ~(1 << 10)
	add_child(cam)
	cam.make_current()


func enter_room(center: Vector3, half := Vector2(2.75, 2.53), already := false) -> void:
	if not already:
		_saved = [yaw, pitch]
	indoor = true
	airy = false
	_hall = false
	_low = LOW
	room_center = center
	_room_half = half
	_room_k = pow(half.y / 2.53, 0.75)
	# dans une pièce, la caméra reste tout près du personnage : on est entré, on ne regarde pas une maquette
	_hold = clampf(0.34 - (half.y - 2.53) * 0.08, 0.16, 0.34)
	yaw = 0.0
	pitch = clampf(0.42 + (half.y - 2.53) * 0.045, 0.42, 0.54)       # les grandes salles ont des comptoirs et des vitrines : on regarde de plus haut
	# écran large : on s'approche ; écran presque carré : un peu de recul, sinon les côtés manquent
	_room_dist = IN_DIST * pow(half.y / 2.53, 0.30) * lerpf(1.18, 1.0, clampf((_aspect() - 1.4) / 0.6, 0.0, 1.0))
	dist = usual()


func usual() -> float:
	## La distance normale, ici : personne ne la règle, on y revient toujours.
	return minf(_room_dist, 9.0 * _room_k) if indoor else (_air_dist if airy else WALK)


func _aspect() -> float:
	var v := get_viewport().get_visible_rect().size
	return v.x / maxf(v.y, 1.0)


func _indoor_goal(p: Vector3) -> Vector3:
	## Vers le fond de la pièce, la caméra suit le personnage ; vers les côtés, elle s'arrête avant que l'image ne montre plus que l'autre côté du mur.
	var q := p.lerp(room_center + Vector3(0, 0.95, -0.25 * _room_k), _hold)
	var seen := dist * tan(deg_to_rad(_fov * 0.5)) * _aspect()       # moitié de la largeur visible autour du personnage
	var side := maxf(_room_half.x + 0.35 - seen, _room_half.x * 0.17)
	q.x = room_center.x + side * tanh((p.x - room_center.x) / side)
	# caméra tournée, au bord de la pièce : le personnage reste tout entier dans l'image
	var near := Vector3(sin(yaw), 0, cos(yaw))
	var across := Vector3(cos(yaw), 0, -sin(yaw))
	var off := p - q
	var ahead := minf(off.dot(near), dist * 0.23)
	q += near * (off.dot(near) - ahead)
	var lat := off.dot(across)
	var room_for := seen * (1.0 - ahead * cos(pitch) / dist) * 0.80     # plus il est près de la caméra, moins l'image est large autour de lui
	q += across * (lat - clampf(lat, -room_for, room_for))
	if _hall:
		# grande salle : contre un mur, c'est l'image qui glisse, la caméra ne passe pas derrière le mur
		var eye := q.x - room_center.x + sin(yaw) * cos(pitch) * dist
		q -= across * ((eye - clampf(eye, 0.35 - _room_half.x, _room_half.x - 0.35)) / across.x)
		lat = (p - q).dot(across)
		q += across * (lat - clampf(lat, -room_for * 1.12, room_for * 1.12))
	return q


func enter_hall(d: float, p: float) -> void:
	## Une grande salle (aéroport, Galerie, musée, manoir…) : on la voit d'un peu plus loin qu'une maison, mais avec le même regard,
	## à gauche, en face et à droite. Derrière soi, il n'y a rien à voir : c'est de là qu'on la regarde.
	yaw = 0.0
	pitch = p
	_hall = true
	_low = minf(LOW, p)
	_room_dist = d
	dist = usual()


func step_in() -> void:
	## En passant la porte, la caméra finit de s'approcher pendant que l'image s'ouvre.
	if not reduce:
		_dist = dist * 1.45
		_glide = 2.0
		_place(1.0)


func open_air(d := WALK, p := 0.40) -> void:
	## Un lieu à part, en plein air : on tourne comme sur l'île, mais son relief n'est pas celui de l'île.
	indoor = false
	airy = true
	ground = Callable()
	yaw = 0.0
	pitch = p
	_air_dist = d
	dist = d


func leave_room() -> void:
	indoor = false
	airy = false
	ground = Callable()
	pilot = Callable()
	dist = WALK
	if _saved.size() == 2:
		yaw = _saved[0]
		pitch = _saved[1]


var free := false                    ## mode construction : la caméra suit un point que l'on déplace au doigt
var _free_saved := []


func start_free(t: Node3D, in_room: bool) -> void:
	_free_saved = [target, yaw, pitch]
	free = true
	target = t
	pitch = 0.98 if not in_room else 0.80
	dist = 13.0 if not in_room else 7.4 * _room_k


func stop_free() -> void:
	if not free:
		return
	free = false
	target = _free_saved[0]
	yaw = _free_saved[1]
	pitch = _free_saved[2]
	dist = usual()


func pan(rel: Vector2, limit: Rect2) -> void:
	## Déplace le point suivi : le sol reste sous le doigt.
	var k := 2.0 * _dist * tan(deg_to_rad(_fov * 0.5)) / maxf(get_viewport().get_visible_rect().size.y, 1.0)
	var r := Vector2(cos(_yaw), -sin(_yaw))
	var f := Vector2(sin(_yaw), cos(_yaw))
	var p := Vector2(target.global_position.x, target.global_position.z) - r * rel.x * k - f * rel.y * k / maxf(sin(_pitch), 0.4)
	p = p.clamp(limit.position, limit.end)
	target.global_position = Vector3(p.x, walk.height(p.x, p.y) if not indoor else 0.0, p.y)


func _goal() -> Vector3:
	if free:
		# le catalogue couvre le bas de l'écran : on vise un peu plus près pour garder le sujet au milieu de ce qui reste
		return target.global_position + Vector3(0, 0.4, 0) + Vector3(sin(yaw), 0, cos(yaw)) * dist * 0.13
	var p := target.global_position + Vector3(0, height_off, 0)
	if photo:
		return p
	return _indoor_goal(p) if indoor else p


func snap() -> void:
	_focus = _goal()
	_yaw = yaw
	_pitch = pitch
	_dist = dist
	_place(1.0)


func rotate_by(dx: float, dy: float) -> void:
	yaw -= dx
	pitch = clampf(pitch + dy, PITCH_MIN if not photo else -0.45, PITCH_MAX if not photo else 1.40)
	if photo and indoor:
		yaw = clampf(yaw, -0.95, 0.95)
		pitch = clampf(pitch, 0.0, 1.20)
	elif indoor:
		yaw = clampf(yaw, -most(), most())
		pitch = clampf(pitch, _low, 0.95 if not free else 1.12)


func most() -> float:
	## Jusqu'où l'on tourne dans une pièce. Dans une grande salle, sur un écran presque carré, un peu moins : contre un mur, le personnage
	## doit rester dans l'image sans que la caméra passe derrière le mur.
	return minf(TURN, atan(0.90 * tan(deg_to_rad(_fov * 0.5)) * _aspect()) + 0.05) if _hall else TURN


func zoom_by(f: float) -> void:
	if photo:
		dist = clampf(dist * f, 1.25, 20.0 if not indoor else 9.0 * _room_k)
		return
	if free:
		dist = clampf(dist * f, 4.4 if indoor else DIST_MIN, 9.0 * _room_k if indoor else 24.0)
		_glide = 0.0


func sight(from: Vector3, to: Vector3) -> int:
	## Nombre d'obstacles entre une caméra posée en « from » et ce qu'elle regarde : 0 quand la vue est dégagée.
	var n := 0
	for k in 10:
		var q := from.lerp(to, k * 0.1)
		if walk.touches(Vector2(q.x, q.z), 0.26) or q.y < walk.height(q.x, q.z) + 0.12:
			n += 1
	return n


func open_side(at: Vector3, dir: Vector3, d: float, up: float) -> Vector3:
	## Direction la plus proche de « dir » d'où une caméra, à la distance d et à la hauteur up, voit bien ce qui est en « at ».
	var best := dir
	var least := 1e9
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
		var f := dir.rotated(Vector3.UP, turn)
		var c := sight(at + f * d + Vector3(0, up, 0), at + Vector3(0, 0.8, 0)) * 10.0 + absf(turn)
		if c < least:
			least = c
			best = f
	return best


func far_side(from: Vector3, dir: Vector3, reach := 60.0) -> Vector3:
	## Direction où le regard porte le plus loin depuis ce point, sur toute la largeur de l'image ; à égalité, la plus proche de « dir ».
	var best := dir
	var most := -1e9
	for k in 16:
		var turn := wrapf(k * TAU / 16.0, -PI, PI)
		var d := reach
		for side: float in [0.0, 0.24, -0.24]:
			d = minf(d, clear_way(from, dir.rotated(Vector3.UP, turn + side), d))
		if d - absf(turn) * 1.5 > most:
			most = d - absf(turn) * 1.5
			best = dir.rotated(Vector3.UP, turn)
			far = d
	return best


func clear_way(from: Vector3, f: Vector3, reach: float) -> float:
	## Distance que le regard parcourt dans une direction avant un mur, un tronc ou une falaise.
	var d := 0.8
	while d < reach:
		var q := from + f * d
		if walk.touches(Vector2(q.x, q.z), 0.25) or walk.height(q.x, q.z) > from.y - 0.25:
			return d
		d += 0.5 if d < 12.0 else 1.5
	return reach


func set_shot(pos: Vector3, at: Vector3, fov := 34.0) -> void:
	_shot = {"pos": pos, "at": at, "fov": fov}
	_stage = {}


func stage(faces: Array, cast: Array) -> void:
	## Le plan imposé montre ces endroits et ces personnages : tout passant qui les cache s'efface le temps du plan.
	_stage = {"pos": _shot.pos, "faces": faces, "cast": cast}


static func blocks(p: Vector3, eye: Vector3, faces: Array) -> bool:
	## Quelqu'un debout en p cache-t-il un de ces endroits, ou remplit-il l'image à lui seul ?
	var q := Vector2(p.x - eye.x, p.z - eye.z)
	if q.length() < 1.5 and absf(p.y - eye.y) < 2.5:
		return true
	for f: Vector3 in faces:
		var to := Vector2(f.x - eye.x, f.z - eye.z)
		var t := clampf(q.dot(to) / maxf(to.length_squared(), 0.01), 0.0, 1.0)
		if t < 0.9 and (q - to * t).length() < 0.6:
			return true
	return false


func _sweep() -> void:
	_aside = false
	for who: Node3D in crowd.call():
		who.aside = not _stage.is_empty() and not who in _stage.cast and blocks(who.global_position, _stage.pos, _stage.faces)
		_aside = _aside or who.aside


func clear_shot(now := false) -> void:
	_shot = {}
	if now:
		_k = 0.0


func shot_now() -> void:
	## Coupe franche vers le plan demandé (pendant un fondu).
	_k = 1.0


func _process(delta: float) -> void:
	if target == null:
		return
	if pilot.is_valid():
		var s: Array = pilot.call(delta)
		cam.global_transform = Transform3D(Basis.IDENTITY, s[0]).looking_at(s[1])
		cam.fov = s[2]
		return
	var k := 1.0 - exp(-delta * 9.0)
	_focus = _focus.lerp(_goal(), 1.0 - exp(-delta * 11.0))
	_yaw = lerp_angle(_yaw, yaw, k)
	_pitch = lerpf(_pitch, pitch, k)
	_dist = lerpf(_dist, dist, 1.0 - exp(-delta * (7.0 if _glide <= 0.0 else 1.9)))
	_glide -= delta
	var want := 0.0 if _shot.is_empty() else 1.0
	_k = move_toward(_k, want, delta * (1.9 if not reduce else 100.0))
	if _shot.is_empty() and _k < 0.35:
		_stage = {}
	if not _stage.is_empty() or _aside:
		_sweep()
	_place(delta)


func _free_part(p: float, d: float) -> float:
	## Part du regard, de 0 à 1, que le relief laisse libre entre le joueur et une caméra placée à cet angle.
	# le rayon part des genoux du joueur : c'est lui tout entier qu'on veut voir, pas seulement sa tête
	# en construction, il part de l'endroit visé : le point que l'on cadre est décalé et peut se trouver dans une falaise
	var a := _focus - Vector3(0, 0.45, 0) if not free else target.global_position + Vector3(0, 0.4, 0)
	var b := _focus + Vector3(sin(_yaw) * cos(p), sin(p), cos(_yaw) * cos(p)) * d
	for i in range(1, 15):
		var q := a.lerp(b, i / 14.0)
		if q.y < walk.data.height(q.x, q.z) + 0.08:
			return (i - 1) / 14.0
	return 1.0


func _see_over(delta: float) -> void:
	## Cherche le plus petit redressement qui laisse voir le joueur par-dessus le relief, puis y va en douceur.
	var need := 0.0
	var close := 1.0
	if walk and not indoor and not airy and not photo:
		var part := _free_part(_pitch, _dist)
		while part < 1.0 and _pitch + need < 1.34:
			need += 0.07
			part = _free_part(_pitch + need, _dist)
		if part < 1.0 and not free:          # en construction, on garde toujours la même distance
			close = clampf(part - 0.04, 0.24, 1.0)
	if delta >= 1.0 or _roof_in <= 0:
		_over_roofs(need)
		_roof_in = 4
	_roof_in -= 1
	need = maxf(need, _roof[0])
	close = minf(close, _roof[1])
	if delta >= 1.0:
		_lift = need
		_near = close
		return
	# elle monte vite, sans jamais basculer d'un coup, et redescend lentement : entre deux maisons, elle reste en l'air
	_lift = move_toward(_lift, lerpf(_lift, need, 1.0 - exp(-delta * (7.0 if need > _lift else 1.5))), delta * 2.6)
	_near = move_toward(_near, lerpf(_near, close, 1.0 - exp(-delta * (7.0 if close < _near else 1.5))), delta * 1.6)


func _over_roofs(least: float) -> void:
	## Le plus petit redressement qui sort la caméra des bâtiments et laisse un peu de vide devant elle. Le personnage, lui, reste caché
	## s'il est derrière. Contre un immeuble trop haut, elle reste du côté du joueur, contre le mur, et regarde de plus en plus d'en haut.
	_roof = [0.0, 1.0]
	if not roofs.is_valid() or indoor or airy or photo:
		return
	var list: Array = roofs.call(_focus, _focus + Vector3(sin(_yaw), 0, cos(_yaw)) * _dist, 1.4)
	if list.is_empty():
		return
	var from := _pitch + least
	if _clear_of(list, from, 1.0, AHEAD):
		return
	var p := from
	while p < ABOVE:
		p = minf(p + 0.08, ABOVE)
		if _clear_of(list, p, 1.0, AHEAD):
			_roof[0] = _finest(list, p - 0.08, p, 1.0, AHEAD) - _pitch
			return
	# tout contre un toit qu'elle survole, il peut rester sous elle ; en construction, on vise de haut et la distance ne change jamais
	if free or _clear_of(list, p, 1.0, 1.2):
		_roof[0] = p - _pitch
		return
	# trop haut pour elle : tout le regard doit passer devant le mur. Un peu plus d'en haut, un peu plus près, jamais l'un sans l'autre
	while true:
		var k := 1.0
		while k >= LEAST:
			if _clear_of(list, p, k, _dist * k - 1.1):
				_roof = [p - _pitch, k]
				return
			k -= 0.07
		if p >= 1.42:
			break
		p = minf(p + 0.06, 1.42)
	_roof = [p - _pitch, LEAST]


func _finest(list: Array, low: float, high: float, k: float, ahead: float) -> float:
	## Entre un angle qui bute et un angle dégagé, la limite au degré près : la caméra glisse au lieu d'avancer par crans.
	for i in 3:
		var mid := (low + high) * 0.5
		if _clear_of(list, mid, k, ahead):
			high = mid
		else:
			low = mid
	return high


func _clear_of(list: Array, p: float, k: float, ahead: float) -> bool:
	## À cet angle, la caméra est-elle hors des bâtiments, avec « ahead » mètres de vide devant elle ?
	var dir := Vector3(sin(_yaw) * cos(p), sin(p), cos(_yaw) * cos(p))
	for i in 8:
		var q := _focus + dir * (_dist * k - ahead * i / 7.0)
		for s: Dictionary in list:
			if Batiments.holds(s, q, 0.8 if i < 3 else 0.35, 0.5):
				return false
	return true


func _place(delta: float) -> void:
	_see_over(delta)
	var p := minf(_pitch + _lift, 1.42) if not photo else _pitch
	var dir := Vector3(sin(_yaw) * cos(p), sin(p), cos(_yaw) * cos(p))
	var d := _dist * _near
	var pos := _focus + dir * d
	if airy and ground.is_valid():
		for i in 9:
			if pos.y >= float(ground.call(pos.x, pos.z)) + 0.55:
				break
			d *= 0.87
			pos = _focus + dir * d
		pos.y = maxf(pos.y, float(ground.call(pos.x, pos.z)) + 0.5)
	elif walk and not indoor and not airy:
		# reste au-dessus du sol : on se rapproche si une falaise gêne
		var low := 0.45 if not photo else 0.14
		for i in 8:
			var need := walk.height(pos.x, pos.z) + low
			if pos.y >= need and pos.y > low + 0.05:
				break
			d *= 0.88 if not photo else 0.94
			pos = _focus + dir * d
		pos.y = maxf(pos.y, maxf(walk.height(pos.x, pos.z) + low - 0.05, low + 0.10))
	var tr := Transform3D(Basis.IDENTITY, pos).looking_at(_focus)
	var fov := _fov
	if _k > 0.0 and (not _shot.is_empty() or _k > 0.0):
		if not _shot.is_empty():
			_last = Transform3D(Basis.IDENTITY, _shot.pos).looking_at(_shot.at)
			_last_fov = _shot.fov
		var e := smoothstep(0.0, 1.0, _k)
		tr = tr.interpolate_with(_last, e)
		fov = lerpf(_fov, _last_fov, e)
	cam.global_transform = tr
	cam.fov = fov


var _saved := []
var _room_k := 1.0
var _room_half := Vector2(2.75, 2.53)
var _room_dist := 3.9
var _glide := 0.0                    ## la caméra s'approche doucement pendant ce temps-là
var _hold := 0.62
var _low := LOW
var _hall := false                   ## une grande salle : les murs sont loin, la caméra pourrait passer derrière
var _last := Transform3D()
var _last_fov := 34.0


func forward2() -> Vector2:
	var f := -cam.global_basis.z
	return Vector2(f.x, f.z).normalized()
