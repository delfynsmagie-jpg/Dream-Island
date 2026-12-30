class_name Nuee
extends Node3D
## Trois minutes dans la grande cage : des ombres arrivent par vagues, on les fait éclater en étoiles. On ne perd jamais :
## sans cœurs, on reste assis quelques secondes, puis l'on repart.

signal ended
signal wave(n: int, text: String)
signal scored(n: int, at: Vector3)
signal hurt(left: int)

const DUREE := 180.0
const SORTES := {
	"goutte": {"pv": 1, "v": 1.6, "pts": 2, "r": 0.42, "h": 0.46, "mesh": "goutte", "k": 1.18},
	"cracheur": {"pv": 2, "v": 1.35, "pts": 4, "r": 0.45, "h": 0.52, "mesh": "goutte", "k": 1.30},
	"chauve": {"pv": 1, "v": 2.6, "pts": 3, "r": 0.40, "h": 1.10, "mesh": "chauve", "k": 1.25},
	"piquante": {"pv": 3, "v": 1.2, "pts": 4, "r": 0.48, "h": 0.46, "mesh": "piquante", "k": 1.12},
	"dodue": {"pv": 9, "v": 0.95, "pts": 12, "r": 0.74, "h": 0.95, "mesh": "dodue", "k": 1.0},
	"roi": {"pv": 55, "v": 0.85, "pts": 60, "r": 1.10, "h": 1.45, "mesh": "roi", "k": 1.0},
}
const VAGUES := [
	[0.0, "Première vague", {"goutte": 5}],
	[14.0, "Ça vole !", {"goutte": 5, "chauve": 2}],
	[30.0, "Celles-là crachent", {"goutte": 4, "chauve": 3, "cracheur": 2}],
	[48.0, "Attention, ça pique", {"piquante": 3, "goutte": 6}],
	[66.0, "Un gros dodu !", {"dodue": 1, "goutte": 5, "chauve": 3}],
	[84.0, "Toutes ensemble", {"cracheur": 4, "piquante": 3, "goutte": 4}],
	[102.0, "Nuage d'ailes", {"chauve": 8, "goutte": 5}],
	[118.0, "Deux gros dodus !", {"dodue": 2, "cracheur": 3, "goutte": 5}],
	[134.0, "Le Roi des Ombres !", {"roi": 1, "goutte": 4}],
	[152.0, "Dernière vague", {"goutte": 7, "chauve": 4, "piquante": 2}],
	[166.0, "Tout ce qui reste !", {"goutte": 9, "chauve": 3}],
]
const LOURDS := ["dodue", "roi", "baron"]
const FOULE := 20                    ## jamais plus d'ombres à la fois : l'image reste fluide
const COEURS := 5
const PORTEE := 9.5
const CADENCE := 0.26

var main: Main
var place: LieuSpecial
var running := false
var time := 0.0
var points := 0
var kills := 0
var combo := 0
var best := 0
var hearts := COEURS
var anew := 3                        ## cœurs que l'on a en se relevant
var charge := 0.0                    ## étoile géante : pleine à 1
var firing := false
var hard := 0.0
var foes: Array[Dictionary] = []
var down := 0.0                      ## temps qu'il reste assis, sonné

var _next := 0
var _queue: Array = []               ## [heure, sorte]
var _combo_t := 0.0
var _shoot_t := 0.0
var _safe := 0.0
var _kick := Vector2.ZERO
var _trickle := 3.0
var _shots: Array[Dictionary] = []
var _balls: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _lifes: Array[Dictionary] = []   ## cœurs à ramasser
var _asleep := {}                    ## corps d'ombres prêts à resservir : sorte -> liste
var _star_mat: ShaderMaterial
var _far_star: ArrayMesh             ## l'étoile des autres joueurs : la même, en bleu
var _wand: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func setup(m: Main, p: LieuSpecial) -> void:
	main = m
	place = p
	_rng.randomize()
	_star_mat = LieuSpecial.neon()
	_wand = _give_wand(main.player.avatar)


func _give_wand(who: CharacterRig) -> MeshInstance3D:
	## La baguette, dans la main droite.
	var hand := BoneAttachment3D.new()
	hand.name = "Baguette"
	who.skeleton.add_child(hand)
	hand.bone_name = "RightHand"
	var w := MeshInstance3D.new()
	w.mesh = Modeles.mesh("cage", "baguette")
	w.material_override = _star_mat
	w.layers = 1 | 4
	w.rotation_degrees = Vector3(70, 0, 0)
	w.position = Vector3(-0.012, -0.045, 0.018)
	hand.add_child(w)
	return w


func leave() -> void:
	for l: Array in _asleep.values() + [foes]:
		for f: Dictionary in l:
			for w: MeshInstance3D in f.wings:
				w.material_override = null   # la peau est commune au corps et aux ailes : on la détache avant de tout ranger
	if is_instance_valid(_wand):
		_wand.get_parent().queue_free()
	queue_free()


func go() -> void:
	running = true
	time = 0.0


func left() -> float:
	return maxf(0.0, DUREE - time)


func me() -> Vector2:
	return main.player.pos2() - Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)


# --- ce qu'un autre lieu change (voir OmbresManoir) -----------------------------------------------------------------------------

func hold_in(p: Vector2, r: float) -> Vector2:
	## Ramène un point dans le terrain.
	return p.limit_length(GrandeCage.RAYON - r)


func outside(p: Vector2, more: float) -> bool:
	return p.length() > GrandeCage.RAYON + more


func spot() -> Vector2:
	## Où une ombre peut sortir du sol : loin de nous.
	var at := Vector2.ZERO
	for k in 12:
		at = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(6.0, GrandeCage.RAYON - 1.2)
		if at.distance_to(me()) > 4.6 and at.distance_to(Vector2(GrandeCage.MACHINE.x, GrandeCage.MACHINE.z)) > 2.4:
			break
	return at


func prey(_p: Vector2) -> Vector2:
	## Celui que cette ombre poursuit.
	return me()


func shock(p: Vector2, reach: float) -> void:
	## Le sol tremble autour de ce point.
	if me().distance_to(p) < reach:
		_wound(p)


func other(_f: Dictionary, _way: Vector2, _d: float, _v: float) -> void:
	## Une ombre d'un genre nouveau : elle dit où elle va dans f.to.
	pass


func kinds() -> Dictionary:
	return SORTES


func aloft() -> bool:
	return main.player.jump_t >= 0.10 and main.player.jump_t < 0.52


func mult() -> float:
	return 1.0 + minf(combo, 20) * 0.03


# --- le joueur ------------------------------------------------------------------------------------------------------------------

func _target() -> Dictionary:
	## L'ombre la plus proche, de préférence devant soi.
	var p := me()
	var face := main.player.dir
	var best_ := {}
	var cost := 1e9
	for f in foes:
		if f.dead or f.born < 0.55:
			continue
		var d: Vector2 = f.p - p
		var l := d.length()
		if l > PORTEE:
			continue
		var c := l + (1.0 - face.dot(d / maxf(l, 0.01))) * 1.6
		if c < cost:
			cost = c
			best_ = f
	return best_


func _shoot(delta: float) -> void:
	_shoot_t -= delta
	if _shoot_t > 0.0 or down > 0.0:
		return
	var t := _target()
	if not firing and not (Settings.get_v("easy") and not t.is_empty()):
		return
	_shoot_t = CADENCE
	var from := _wand.global_position - Interieur.ORIGIN if is_instance_valid(_wand) else Vector3(me().x, 0.7, me().y)
	var dir := Vector3(main.player.dir.x, 0, main.player.dir.y)
	if not t.is_empty():
		var to := Vector3(t.p.x, float(t.y) + float(t.s.h) * 0.9, t.p.y)
		var lead: Vector2 = t.v * from.distance_to(to) / 15.0
		dir = (to + Vector3(lead.x, 0, lead.y) - from).normalized()
		if main.player.speed < 0.3:
			main.player.face_toward(Interieur.ORIGIN + to)
	Son.play("tir", -9.0, _rng.randf_range(0.94, 1.08))
	_star(from, dir, false)
	fired(from, dir)


func _star(from: Vector3, dir: Vector3, theirs: bool) -> void:
	## Une étoile part de la baguette. « theirs » : celle d'un autre joueur ; on la voit filer, c'est chez lui qu'elle compte.
	var s := _spare(_shots)
	if s.is_empty():
		s = {"node": _new_mesh("piste", "etoile_bonus", 0.42)}
		_shots.append(s)
	s.on = true
	s.p = from
	s.d = dir
	s.left = PORTEE + 3.0
	s.vue = theirs
	s.node.mesh = _far_star if theirs and _far_star else Modeles.mesh("piste", "etoile_bonus")
	s.node.visible = true
	s.node.position = from


static func blue(m: Mesh) -> ArrayMesh:
	## La même forme, le jaune devenu bleu.
	var out := ArrayMesh.new()
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for k in c.size():
			c[k] = Color(c[k].b, c[k].g, c[k].r, c[k].a)
		a[Mesh.ARRAY_COLOR] = c
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


func fired(_from: Vector3, _dir: Vector3) -> void:
	## À plusieurs, on le dit aux autres (voir OmbresManoir).
	pass


func nova() -> bool:
	## L'étoile géante : tout ce qui est autour vole en éclats ou recule.
	if not running or charge < 1.0 or down > 0.0:
		return false
	charge = 0.0
	Son.play("etoile_geante", -1.0)
	Settings.vibrate(45)
	var p := me()
	_ring(p, 5.6, 0.45, Color("#ffe58a"), true)
	main.fx.burst("etoile", Interieur.ORIGIN + Vector3(p.x, 0.9, p.y), 26)
	for f in foes:
		var d: Vector2 = f.p - p
		if not f.dead and d.length() < 5.6 + float(f.s.r):
			f.kick = d.normalized() * 9.0
			_hit(f, 5)
	for b in _balls:
		if b.on and Vector2(b.p.x, b.p.z).distance_to(p) < 6.5:
			b.on = false
			b.node.visible = false
	return true


func _wound(from: Vector2, high := false) -> void:
	if _safe > 0.0 or down > 0.0 or not running or aloft() and not high:
		return
	_safe = 1.25
	combo = 0
	hearts -= 1
	_kick = (me() - from).normalized() * 6.5
	Son.play("aie", -3.0)
	Settings.vibrate(60)
	main.player.avatar.set_expression("surpris", 1.2)
	main.fx.burst("etincelle", main.player.global_position + Vector3(0, 0.8, 0), 10)
	hurt.emit(hearts)
	if hearts <= 0:
		down = 3.2
		main.player.avatar.play_loop("sit_ground", 0.2)
		main.player.avatar.set_expression("pensif", 3.0)
		for f in foes:
			f.kick = (f.p - me()).normalized() * 8.0


# --- le temps qui passe -------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var h := minf(delta, 0.06)
	_rings_frame(h)
	if running:
		time += h
		_spawns(h)
		if time >= DUREE:
			_over()
	_combo_t -= h
	if _combo_t <= 0.0:
		combo = 0
	_safe = maxf(0.0, _safe - h)
	main.player.floored = down > 0.0
	if down > 0.0:
		down -= h
		if down <= 0.0:
			hearts = anew
			_safe = 2.0
			hurt.emit(hearts)
			main.player.avatar.play_loop("idle", 0.2)
			for f in foes:
				if f.p.distance_to(me()) < 3.5:
					f.kick = (f.p - me()).normalized() * 9.0
	if _kick.length() > 0.2:
		var q := main.player.walk.slide(main.player.pos2(), _kick * h, Player.RADIUS)
		main.player.global_position.x = q.x
		main.player.global_position.z = q.y
		_kick = _kick.lerp(Vector2.ZERO, 1.0 - exp(-h * 7.0))
	main.player.avatar.visible = _safe <= 0.0 or fmod(_safe, 0.22) < 0.15
	if running:
		_shoot(h)
	_fly(h)
	for f in foes:
		_live(f, h)
	_apart(h)
	for k in range(foes.size() - 1, -1, -1):
		if foes[k].dead and foes[k].gone <= 0.0:
			foes[k].node.visible = false
			(_asleep[foes[k].kind] as Array).append(foes[k])
			foes.remove_at(k)
	_hearts_frame(h)


func _spawns(h: float) -> void:
	while _next < VAGUES.size() and time >= VAGUES[_next][0]:
		var w: Array = VAGUES[_next]
		var at := time
		for kind: String in w[2]:
			var n := int(w[2][kind])
			if kind not in LOURDS:
				n = roundi(n * (1.0 + 0.35 * hard))
			for k in n:
				_queue.append([at, kind])
				at += 0.24
		_next += 1
		wave.emit(_next, w[1])
	while not _queue.is_empty() and _queue[0][0] <= time and _alive() < FOULE:
		_spawn(_queue.pop_front()[1])
	_trickle -= h
	if _trickle <= 0.0:
		_trickle = lerpf(2.6, 1.7, hard)
		if _alive() < 6 + int(4.0 * hard) and _queue.is_empty() and left() > 4.0:
			_spawn("goutte" if _rng.randf() < 0.75 else "chauve")


func _alive() -> int:
	return foes.filter(func(f: Dictionary) -> bool: return not f.dead).size()


func _spawn(kind: String, at := Vector2.INF) -> Dictionary:
	var s: Dictionary = kinds()[kind]
	if at == Vector2.INF:
		at = spot()
	var kept: Array = _asleep.get_or_add(kind, [])
	var g: Dictionary = kept.pop_back() if not kept.is_empty() else _build(kind, s)
	g.skin.set_shader_parameter("efface", 1.0)
	g.skin.set_shader_parameter("touche", 0.0)
	g.body.rotation = Vector3.ZERO
	g.node.rotation = Vector3.ZERO
	var pv := ceili(float(s.pv) * (1.0 + 0.5 * hard)) if kind in ["dodue", "roi", "piquante"] else int(s.pv)
	var f := {"kind": kind, "s": s, "node": g.node, "body": g.body, "skin": g.skin, "wings": g.wings, "pv": pv, "max": pv, "p": at, "v": Vector2.ZERO, "y": 0.0, "born": 0.0, "dead": false, "gone": 0.35, "kick": Vector2.ZERO, "flash": 0.0,
		"step": "", "t": _rng.randf_range(0.6, 2.0), "ph": _rng.randf() * TAU, "yaw": 0.0, "to": Vector2.ZERO, "n": 0}
	foes.append(f)
	f.node.position = Vector3(at.x, 0, at.y)
	f.node.scale = Vector3.ONE * 0.2
	f.node.visible = false
	_ring(at, float(s.r) + 0.55, 0.55, Color("#c79bff"))
	if kind == "roi":
		Son.play("ombre_grogne", 0.0, 0.6)
	return f


func _build(kind: String, s: Dictionary) -> Dictionary:
	## Le corps d'une ombre. Il resservira : rien n'est fabriqué ni jeté au milieu du combat.
	var node := Node3D.new()
	add_child(node)
	var body := MeshInstance3D.new()
	body.mesh = Modeles.mesh(s.get("file", "cage"), s.mesh)
	node.add_child(body)
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/ombre.gdshader")
	skin.set_shader_parameter("lisere", {"cracheur": Color("#ff8fb8"), "chauve": Color("#8fd8ff"), "piquante": Color("#ff9ed8"), "dodue": Color("#ffb08a"), "roi": Color("#ffd45e")}.get(kind, Color("#b88cff")))
	for i in body.mesh.get_surface_count():
		body.set_surface_override_material(i, skin if body.mesh.surface_get_material(i).resource_name == "ombre" else _star_mat)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var wings: Array[MeshInstance3D] = []
	if kind == "chauve":
		for side: float in [1.0, -1.0]:
			var w := MeshInstance3D.new()
			w.mesh = Modeles.mesh("cage", "aile")
			w.material_override = skin
			w.position = Vector3(0.19 * side, 0.05, -0.02)
			w.rotation.y = 0.0 if side > 0.0 else PI
			node.add_child(w)
			wings.append(w)
	return {"node": node, "body": body, "skin": skin, "wings": wings}


# --- les ombres --------------------------------------------------------------------------------------------------------------------

func _live(f: Dictionary, h: float) -> void:
	var node: Node3D = f.node
	if f.dead:
		f.gone -= h
		node.scale = Vector3.ONE * maxf(0.01, float(f.s.k) * (1.0 + (0.35 - f.gone) * 1.4))
		f.skin.set_shader_parameter("efface", clampf(1.0 - f.gone / 0.35, 0.0, 1.0))
		return
	f.born += h
	if f.born < 0.55:
		return
	var grow := clampf((f.born - 0.55) / 0.35, 0.0, 1.0)
	node.visible = true
	f.skin.set_shader_parameter("efface", 1.0 - grow)
	f.flash = maxf(0.0, f.flash - h * 6.0)
	f.skin.set_shader_parameter("touche", f.flash)
	f.ph += h
	f.t -= h
	var to := prey(f.p) - (f.p as Vector2)
	var d := to.length()
	var way := to / maxf(d, 0.01)
	var v := float(f.s.v) * (1.0 + 0.22 * hard)
	var want := Vector2.ZERO
	var y := 0.0
	var sq := Vector3.ONE
	if grow >= 1.0:
		match f.kind:
			"goutte":
				var hop := absf(sin(f.ph * 5.2))
				want = way * v * (0.35 + 1.1 * hop)
				y = hop * 0.20
				sq = Vector3(1.12 - 0.20 * hop, 0.86 + 0.24 * hop, 1.12 - 0.20 * hop)
			"cracheur":
				want = way.rotated(PI * 0.5) * v * 0.8 * (1.0 if fmod(f.ph, 7.0) < 3.5 else -1.0) + way * v * clampf((d - 5.8) * 0.7, -1.0, 1.0)
				y = absf(sin(f.ph * 4.0)) * 0.08
				if f.step == "vise":
					want = Vector2.ZERO
					sq = Vector3(1.0, 1.0, 1.0) * (1.0 + 0.22 * (1.0 - clampf(f.t / 0.5, 0.0, 1.0)))
					if f.t <= 0.0:
						_spit(f, way)
						f.step = ""
						f.t = _rng.randf_range(2.2, 3.6)
				elif f.t <= 0.0 and d < 9.0:
					f.step = "vise"
					f.t = 0.5
			"chauve":
				y = 0.75 + sin(f.ph * 2.4) * 0.16
				if f.step == "pique":
					want = f.to * v * 2.3
					y = lerpf(0.75, 0.30, sin(clampf(1.0 - f.t / 0.9, 0.0, 1.0) * PI))
					if f.t <= 0.0:
						f.step = ""
						f.t = _rng.randf_range(1.8, 3.4)
				else:
					want = (way.rotated(1.15 * (1.0 if int(f.ph * 0.4) % 2 == 0 else -1.0)) * 0.9 + way * clampf((d - 3.6) * 0.5, -0.6, 0.8)) * v
					if f.t <= 0.0 and d < 6.0:
						f.step = "pique"
						f.to = way
						f.t = 0.9
			"piquante":
				y = float(f.s.h)
				match f.step:
					"arme":
						node.rotation.z = sin(f.ph * 46.0) * 0.10
						if f.t <= 0.0:
							f.step = "fonce"
							f.t = 0.95
							Son.play("lancer", -8.0, 0.7)
					"fonce":
						want = f.to * 7.6
						if f.t <= 0.0:
							f.step = "repos"
							f.t = 1.15
					"repos":
						if f.t <= 0.0:
							f.step = ""
							f.t = _rng.randf_range(0.6, 1.4)
					_:
						want = way * v
						if f.t <= 0.0 and d < 7.5:
							f.step = "arme"
							f.to = way
							f.t = 0.65
			"dodue", "roi":
				_heavy(f, way, d, v)
				want = f.to
				y = absf(sin(f.ph * 3.0)) * 0.05 if want != Vector2.ZERO else 0.0
				if f.step == "leve":
					y = 0.35 * sin(clampf(1.0 - f.t / 0.85, 0.0, 1.0) * PI * 0.62)
					sq = Vector3(0.94, 1.08, 0.94)
			_:
				other(f, way, d, v)
				want = f.to
				y = 0.10 + 0.07 * sin(f.ph * 2.3)
	f.v = f.v.lerp(want, 1.0 - exp(-h * (4.0 if f.step != "fonce" else 14.0)))
	f.kick = f.kick.lerp(Vector2.ZERO, 1.0 - exp(-h * 6.0))
	f.p += (f.v + f.kick / (1.0 if f.kind not in LOURDS else 5.0)) * h
	var kept := hold_in(f.p, float(f.s.r) * 0.8)
	if not kept.is_equal_approx(f.p):
		f.p = kept
		if f.step == "fonce":
			f.t = minf(f.t, 0.05)
	f.y = lerpf(f.y, y, 1.0 - exp(-h * 14.0))
	var face: float = atan2(f.to.x, f.to.y) if f.step in ["arme", "fonce", "pique"] else atan2(way.x, way.y)
	f.yaw = lerp_angle(f.yaw, face, 1.0 - exp(-h * 9.0))
	node.position = Vector3(f.p.x, f.y, f.p.y)
	node.rotation.y = f.yaw
	node.scale = node.scale.lerp(sq * float(f.s.k) * lerpf(0.2, 1.0, grow) * (1.0 + 0.12 * f.flash), 1.0 - exp(-h * 20.0))
	if f.kind == "piquante":
		f.body.rotate_object_local(Vector3.RIGHT, h * f.v.length() * 2.2 if f.step == "fonce" else 0.0)
		if f.step == "":
			f.body.rotation = f.body.rotation.lerp(Vector3.ZERO, 1.0 - exp(-h * 6.0))
			node.rotation.z = 0.0
	for k in f.wings.size():
		f.wings[k].rotation.z = sin(f.ph * 15.0) * 0.65 * (1.0 if k == 0 else 1.0)
	# le contact
	if grow >= 1.0 and running and me().distance_to(f.p) < float(f.s.r) + 0.24 and (f.kind != "chauve" or f.y < 0.75):
		_wound(f.p, f.kind == "chauve")


func _heavy(f: Dictionary, way: Vector2, d: float, v: float) -> void:
	## Les lourds : ils marchent, lèvent le pied, et tout tremble autour. Le Roi appelle aussi les siens et lance trois boules.
	var reach := 2.6 if f.kind == "dodue" else 3.7
	match f.step:
		"leve":
			f.to = Vector2.ZERO
			if f.t <= 0.0:
				Son.play("eboulis" if ResourceLoader.exists("res://assets/audio/eboulis.ogg") else "chute", -4.0, 0.8)
				Settings.vibrate(25)
				main.fx.burst("poussiere", Interieur.ORIGIN + Vector3(f.p.x, 0.2, f.p.y), 16)
				shock(f.p, reach + 0.1)
				f.step = "repos"
				f.t = 1.2
		"repos":
			f.to = Vector2.ZERO
			if f.t <= 0.0:
				f.step = ""
				f.t = _rng.randf_range(0.8, 1.8)
		"vise":
			f.to = Vector2.ZERO
			if f.t <= 0.0:
				for a: float in [-0.32, 0.0, 0.32]:
					_spit(f, way.rotated(a))
				f.step = "repos"
				f.t = 0.8
		_:
			f.to = way * v if d > 1.2 else Vector2.ZERO
			if f.t <= 0.0:
				if d < reach - 0.4:
					f.step = "leve"
					f.t = 0.85
					_ring(f.p, reach, 0.85, Color("#ff7f8f"))
				elif f.kind == "roi":
					f.n += 1
					if f.n % 3 == 0 and _alive() < 14:
						Son.play("ombre_grogne", -3.0, 0.75)
						for k in 3:
							_spawn("goutte", hold_in(f.p as Vector2 + Vector2.from_angle(f.ph + k * TAU / 3.0) * 2.0, 1.0))
						f.t = 2.4
					else:
						f.step = "vise"
						f.t = 0.6
				else:
					f.t = 0.3


func _apart(h: float) -> void:
	## Les ombres ne se marchent pas dessus.
	for i in foes.size():
		var a := foes[i]
		if a.dead:
			continue
		for j in range(i + 1, foes.size()):
			var b := foes[j]
			if b.dead:
				continue
			var d: Vector2 = b.p - a.p
			var need := (float(a.s.r) + float(b.s.r)) * 0.92
			var l := d.length()
			if l < need and l > 0.001:
				var push := d / l * (need - l) * minf(1.0, h * 9.0)
				var ka := 0.5 if a.kind not in LOURDS else 0.08
				var kb := 0.5 if b.kind not in LOURDS else 0.08
				a.p -= push * ka
				b.p += push * kb


func _hit(f: Dictionary, n: int) -> void:
	f.pv -= n
	f.flash = 1.0
	if f.pv > 0:
		Son.play("tic", -12.0, 1.5)
		return
	f.dead = true
	if f.kind == "roi":
		Jeu.stat("rois")
	kills += 1
	combo += 1
	best = maxi(best, combo)
	_combo_t = 2.4
	var pts := roundi(float(f.s.pts) * mult())
	points += pts
	if charge < 1.0:
		charge = minf(1.0, charge + (1.0 / 16.0 if f.kind != "roi" else 1.0))
	var at := Interieur.ORIGIN + Vector3(f.p.x, float(f.y) + float(f.s.h), f.p.y)
	main.fx.burst("etoile", at, 9 if f.kind not in LOURDS else 26)
	Son.play("ombre_eclate", -5.0, _rng.randf_range(0.92, 1.12) if f.kind not in LOURDS else 0.7)
	scored.emit(pts, at)
	Settings.vibrate(8)
	if hearts < COEURS and (_rng.randf() < 0.07 or f.kind in LOURDS):
		_drop_heart(f.p)


# --- ce qui vole ----------------------------------------------------------------------------------------------------------------------

func _spare(l: Array[Dictionary]) -> Dictionary:
	for x in l:
		if not x.on:
			return x
	return {}


func _new_mesh(file: String, n: String, k: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh(file, n)
	mi.material_override = _star_mat
	mi.scale = Vector3.ONE * k
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _spit(f: Dictionary, way: Vector2) -> void:
	var b := _spare(_balls)
	if b.is_empty():
		b = {"node": _new_ball()}
		_balls.append(b)
	b.on = true
	b.p = Vector3(f.p.x, float(f.s.h) + 0.15, f.p.y) + Vector3(way.x, 0, way.y) * float(f.s.r)
	b.d = Vector3(way.x, 0, way.y)
	b.left = 3.2
	b.node.visible = true
	b.node.position = b.p
	Son.play("bouchon", -8.0, 0.7)


func _new_ball() -> MeshInstance3D:
	var mi := _new_mesh("cage", "boule_ombre", 1.0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ombre.gdshader")
	m.set_shader_parameter("lisere", Color("#ff8fb8"))
	mi.material_override = m
	return mi


func _fly(h: float) -> void:
	for s in _shots:
		if not s.on:
			continue
		var a: Vector3 = s.p
		s.p += s.d * 15.0 * h
		s.left -= 15.0 * h
		s.node.position = s.p
		s.node.rotation += Vector3(0, 11.0, 5.0) * h
		var gone: bool = s.left <= 0.0 or outside(Vector2(s.p.x, s.p.z), 0.6) or s.p.y < 0.05
		for f in foes:
			if gone or f.dead or f.born < 0.55:
				continue
			var c := Vector3(f.p.x, float(f.y) + float(f.s.h), f.p.y)
			var q := Geometry3D.get_closest_point_to_segment(c, a, s.p)
			if q.distance_to(c) < float(f.s.r) + 0.20:
				if not s.vue:
					f.kick += Vector2(s.d.x, s.d.z) * 2.6
					_hit(f, 1)
				main.fx.burst("etincelle", Interieur.ORIGIN + q, 5)
				gone = true
		if gone:
			s.on = false
			s.node.visible = false
	for b in _balls:
		if not b.on:
			continue
		b.p += b.d * (5.0 + 1.2 * hard) * h
		b.left -= h
		b.node.position = b.p + Vector3(0, sin(b.left * 9.0) * 0.05, 0)
		var p := Vector2(b.p.x, b.p.z)
		if p.distance_to(me()) < 0.42 and not aloft():
			_wound(p - Vector2(b.d.x, b.d.z), true)
			b.left = 0.0
		if b.left <= 0.0 or outside(p, 0.4):
			b.on = false
			b.node.visible = false


func _drop_heart(p: Vector2) -> void:
	var s := Sprite3D.new()
	s.texture = Style.icon("coeur")
	s.modulate = Color("#ff7f97")
	s.pixel_size = 0.0042
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.position = Vector3(p.x, 0.5, p.y)
	add_child(s)
	_lifes.append({"node": s, "p": p, "t": 9.0})


func _hearts_frame(h: float) -> void:
	for k in range(_lifes.size() - 1, -1, -1):
		var l := _lifes[k]
		l.t -= h
		l.node.position.y = 0.5 + sin(l.t * 4.0) * 0.07
		l.node.visible = l.t > 2.0 or fmod(l.t, 0.3) < 0.2
		var took: bool = l.p.distance_to(me()) < 0.75 and down <= 0.0
		if took and hearts < COEURS:
			hearts += 1
			hurt.emit(hearts)
			Son.play("coeur", -4.0)
			main.fx.burst("coeur", Interieur.ORIGIN + Vector3(l.p.x, 0.8, l.p.y), 7)
		if took or l.t <= 0.0:
			l.node.queue_free()
			_lifes.remove_at(k)


func _ring(p: Vector2, r: float, seconds: float, col: Color, out := false) -> void:
	## Cercle au sol : il se remplit pendant que quelque chose se prépare (ou s'élargit d'un coup).
	var g := _spare(_rings)
	if g.is_empty():
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2, 2)
		mi.mesh = pm
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/cercle.gdshader")
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		g = {"node": mi, "m": m}
		_rings.append(g)
	g.on = true
	g.r = r
	g.t = 0.0
	g.T = seconds
	g.out = out
	g.node.visible = true
	g.node.position = Vector3(p.x, 0.06, p.y)
	g.m.set_shader_parameter("couleur", col)


func _rings_frame(h: float) -> void:
	for g in _rings:
		if not g.on:
			continue
		g.t += h
		var k := clampf(g.t / g.T, 0.0, 1.0)
		g.node.scale = Vector3.ONE * float(g.r) * (sqrt(k) if g.out else 1.0)
		g.m.set_shader_parameter("avance", k if not g.out else 1.0 - k)
		if k >= 1.0:
			g.on = false
			g.node.visible = false


func _exit_tree() -> void:
	if is_instance_valid(main) and is_instance_valid(main.player):
		main.player.floored = false


func _over() -> void:
	## Le temps est écoulé : tout ce qui reste s'évanouit.
	running = false
	firing = false
	_queue.clear()
	for f in foes:
		if not f.dead:
			f.dead = true
			main.fx.burst("etoile", Interieur.ORIGIN + Vector3(f.p.x, 0.8, f.p.y), 8)
	for b in _balls:
		b.on = false
		b.node.visible = false
	main.player.avatar.visible = true
	down = 0.0
	main.player.floored = false
	Son.play("gong", -2.0)
	ended.emit()
