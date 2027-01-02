class_name Ami
extends Node3D
## Un ami sur la même île : son personnage, son véhicule et ses gestes, rejoués d'après ce qu'envoie son téléphone.

static var calm := 0.0               ## par internet, un silence veut dire « il n'a pas bougé » : écart normal entre deux états, sinon 0
static var late := 0.14              ## on montre le passé tout proche : les à-coups du Wi-Fi disparaissent
const JUMP := 4.0                    ## au-delà, ce n'est plus un pas mais un changement d'endroit

## ce que l'ami est en train de faire (champ « etat »)
enum Etat { POUSSE = 1, ASSIS = 2, OCCUPE = 4, CHANTIER = 8, LOIN = 16 }

var id := 0
var nom := ""
var look := {}
var avatar: Avatar
var ride: Monture
var inter: Interactable
var lieu := ""                       ## « » dehors, sinon la pièce où il se trouve
var state := {}
var speed := 0.0
var words := ""                      ## dernier message, affiché en bulle
var words_left := 0.0
var aside := false:                  ## il passait devant la caméra pendant un dialogue : on ne le voit plus, le temps du plan
	set(v):
		if v != aside:
			aside = v
			avatar.visible = not v
			ride.visible = not v

var slow := false                    ## il joue au bout d'internet : ses nouvelles arrivent moins souvent, on montre un passé plus lointain
var relayed := false                 ## ses nouvelles passent par celui qui anime la ville : elles attendent son prochain envoi
var aboard: Monture                  ## quelqu'un l'emmène : c'est le véhicule qui tient sa place (voir Equipage)
var _buf: Array = []                 ## [instant, place, angle]
var _t := 0.0
var _turn := 0.0
var _suit := 0                       ## il nage : on le voit en combinaison (1), et avec un casque et une bouteille au fond de la mer (2)
var _float: MeshInstance3D           ## il pêche : son bouchon, et le fil jusqu'à sa canne
var _wire: MeshInstance3D
var _bob_at := Vector3.INF
var _bob_t := 0.0


func setup(who: int, name_: String, l: Dictionary) -> void:
	id = who
	nom = name_
	look = l
	avatar = Avatar.new()
	add_child(avatar)
	avatar.apply_look(look)
	ride = Monture.new()
	ride.avatar = avatar
	ride.auto = true
	add_child(ride)
	inter = Interactable.make("ami", Vector3.ZERO, 1.7, nom, "amis", {"ami": who}, 1)
	inter.enabled = false
	visible = false


func wear(l: Dictionary) -> void:
	look = l
	_suit = 0
	avatar.apply_look(look)


func pos2() -> Vector2:
	return Vector2(global_position.x, global_position.z)


func last2() -> Vector2:
	## Là où il est vraiment : sa dernière place reçue. Celle que l'on voit (pos2) la rejoint un instant plus tard.
	return pos2() if _buf.is_empty() else Vector2(_buf[-1][1].x, _buf[-1][1].z)


static func world_pos(s: Dictionary) -> Vector3:
	## Les pièces sont toutes construites au même endroit, loin de l'île : la place est donnée par rapport à elles.
	return s.p + (Interieur.ORIGIN if s.lieu != "" else Vector3.ZERO)


func push(s: Dictionary, ago := 0.0) -> void:
	## Nouvel état reçu ; « ago » : son retard, quand on le connaît (voir Cadence).
	if s.is_empty():
		return
	var p := world_pos(s)
	if _buf.is_empty() or s.lieu != lieu or (_buf[-1][1] as Vector3).distance_to(p) > JUMP:
		_buf.clear()
		global_position = p
		rotation.y = s.a
	var at := _t - ago
	if not _buf.is_empty():
		at = maxf(at, float(_buf[-1][0]) + 0.001)
		var still := 0.2 if slow else calm
		if still > 0.0 and at - float(_buf[-1][0]) > still * 1.6:
			_buf.append([at - still, _buf[-1][1], _buf[-1][2]])      # il vient seulement de repartir : pas de glissade de rattrapage
	_buf.append([at, p, s.a])
	if _buf.size() > 14:
		_buf.pop_front()
	lieu = s.lieu
	if s.outil != avatar.tool_id:
		avatar.hold_tool(s.outil)
	if s.visage != avatar.expression:
		avatar.set_expression(s.visage)
	_mount(int(s.roule), int(s.teinte))
	state = s


var _sail: MeshInstance3D            ## il redescend en parachute


func _mount(k: int, color: int) -> void:
	if (k == Ballon.TOILE) != (_sail != null and _sail.visible):
		if _sail == null:
			_sail = MeshInstance3D.new()
			_sail.mesh = Modeles.mesh("domaines", "parachute")
			_sail.material_override = Modeles.objet({"teinte_a": Color("#ff8d78"), "teinte_b": Color("#fff6e4"), "teinte_c": Color("#ffd166")})
			add_child(_sail)
		_sail.visible = k == Ballon.TOILE
	var want: String = Db.vehicules.keys()[k - 1] if k > 0 and k <= Db.vehicules.size() else ""
	if want == ride.id and (want == "" or int(ride.get_meta("teinte", 0)) == color):
		return
	if want == "":
		ride.get_off()
	else:
		ride.set_meta("teinte", color)
		# le dragon d'un ami a les couleurs de son compagnon, si c'est bien lui qui le suit d'habitude
		var l: Array = look.get("compagnon", [])
		ride.coat = Compagnons.colors_of({"p": l[1], "v": l[2], "c": l[3]}) if want == "dragon" and l.size() == 7 and int(l[4]) == 2 else []
		ride.ride(want, color)


func cast_line(p: Vector2, y := 0.0) -> void:
	## Il a lancé sa ligne ici ; INF : il l'a rangée.
	if p == Vector2.INF:
		_bob_at = Vector3.INF
		if _float:
			_float.visible = false
			_wire.visible = false
		return
	if _float == null:
		_float = MeshInstance3D.new()
		_float.mesh = Modeles.mesh("outils", "bouchon")
		_float.material_override = Modeles.objet()
		_float.top_level = true
		add_child(_float)
		_wire = MeshInstance3D.new()
		_wire.mesh = ImmediateMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1, 1, 1, 0.85)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_wire.material_override = m
		_wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wire.top_level = true
		add_child(_wire)
	if _bob_at == Vector3.INF:
		_float.global_position = global_position + Vector3(0, 1.2, 0)
	_bob_at = Vector3(p.x, y, p.y)
	_bob_t = 60.0


func _draw_wire(delta: float) -> void:
	_bob_t -= delta
	var on := _bob_at != Vector3.INF and visible and avatar.visible and _bob_t > 0.0 and lieu == ""
	_float.visible = on
	_wire.visible = on
	if not on:
		return
	_float.global_position = _float.global_position.lerp(_bob_at + Vector3(0, sin(_t * 2.1) * 0.012, 0), 1.0 - exp(-delta * 8.0))
	var a := global_position + Vector3(0, 1.4, 0)
	var rod: MeshInstance3D = avatar._tool
	if rod != null and rod.mesh != null and avatar.tool_id == "canne":
		var bb := rod.mesh.get_aabb()
		a = rod.global_transform * Vector3(bb.get_center().x, bb.end.y, bb.get_center().z)
	var b := _float.global_position + Vector3(0, 0.05, 0)
	var im: ImmediateMesh = _wire.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for k in 9:
		var f := k / 8.0
		im.surface_add_vertex(a.lerp(b, f) - Vector3(0, sin(f * PI) * 0.22, 0))
	im.surface_end()
	_wire.global_transform = Transform3D()


var _fig: Array = []                 ## au skatepark, la figure qu'il fait en ce moment : [laquelle, depuis combien de secondes]


func gesture(n: String) -> void:
	if Skatepark.FIGURES.has(n):
		_fig = [n, 0.0]
		return
	if n == "merveille":
		avatar.wonder()
	elif avatar.has_anim(n) or n in Gestes.TOUS:
		avatar.play_action(n)


func say(t: String) -> void:
	words = t
	words_left = clampf(3.0 + t.length() * 0.07, 3.5, 9.0)


func _process(delta: float) -> void:
	_t += delta
	words_left = maxf(0.0, words_left - delta)
	if _float != null:
		_draw_wire(delta)
	if state.is_empty():
		return
	var before := global_position
	var was := rotation.y
	if is_instance_valid(aboard):
		inter.pos = global_position
		speed = aboard.speed
		avatar.visible = not aside
		avatar.anim.active = true
		return
	_follow()
	inter.pos = global_position
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length() / maxf(delta, 0.0001)
	speed = lerpf(speed, minf(moved, 9.0), 1.0 - exp(-delta * 9.0))
	_turn = lerpf(_turn, angle_difference(was, rotation.y) / maxf(delta, 0.0001), 1.0 - exp(-delta * 9.0))
	if visible:
		# au loin, il avance sans être animé, puis on ne le dessine plus : la ville reste fluide à douze
		var eye := get_viewport().get_camera_3d()
		var far := global_position.distance_to(eye.global_position) if eye else 0.0
		avatar.visible = far < 70.0 and not aside
		avatar.anim.active = far < 38.0
		if avatar.visible:
			_animate(delta)


func _follow() -> void:
	## Place et angle entre les deux derniers états connus autour de l'instant montré.
	var t := _t - (0.45 if slow else late) - ((0.2 if slow else calm) if relayed else 0.0)
	while _buf.size() > 2 and float(_buf[1][0]) <= t:
		_buf.pop_front()
	var a: Array = _buf[0]
	var b: Array = _buf[1] if _buf.size() > 1 else a
	var k := 0.0
	if float(b[0]) > float(a[0]):
		k = clampf((t - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.35)      # un peu d'avance si un état se fait attendre
	global_position = (a[1] as Vector3).lerp(b[1], k)
	rotation.y = lerp_angle(a[2], b[2], minf(k, 1.0))


func _animate(delta: float) -> void:
	var etat := int(state.etat)
	if ride.id != "":
		ride.speed = speed
		ride.turning = -_turn
		ride.pushing = etat & Etat.POUSSE != 0
		if not _fig.is_empty():
			_fig[1] += delta
			var k: float = _fig[1] / float(Skatepark.FIGURES[_fig[0]].t)
			ride.stunt = [_fig[0], k, 1.0] if k < 1.0 else []
			if k >= 1.0:
				_fig = []
		ride.roll(delta)
		return
	var pose: String = state.pose
	if etat & Etat.ASSIS or pose in ["sit", "sit_ground", "sleep"]:
		avatar.play_loop(pose, 0.2)
		return
	var wet: bool = pose in ["swim", "float"]
	var suit := 2 if lieu == "abysses" else int(wet)
	if suit != _suit:
		_suit = suit
		avatar.apply_look([look, Plongee.suit(look), Abysses.gear(look, true)][suit])
	if wet:
		avatar.play_loop(pose, 0.25)
		return
	if speed > 0.22:
		if avatar.on_the_run():
			return
		if avatar.in_action():
			avatar.stop_action()
		var run := speed > 2.6
		avatar.play_loop("run" if run else "walk", 0.14, clampf(speed / (Player.RUN_SPEED * 0.94 if run else Player.WALK_SPEED * 0.92), 0.55, 1.35))
	elif not avatar.in_action():
		avatar.play_loop("idle" if pose in ["walk", "run"] else pose, 0.2)
