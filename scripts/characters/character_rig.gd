class_name CharacterRig
extends Node3D
## Base commune à l'avatar et aux habitants : squelette, animations, visage vivant.

signal action_finished(action: String)
signal action_started(action: String)

const EXPRESSIONS := {
	# paupières (haut, bas), inclinaison, sourcils (hauteur, pente), sourire, bouche ouverte, joues, iris
	"neutre": {"lids": Vector2(1, 1), "slant": 0.0, "brow_y": 0.0, "brow_a": 0.0, "smile": 1.0, "open": 0.0, "blush": 0.0, "iris": 1.0},
	"content": {"lids": Vector2(1, 0.86), "slant": 0.0, "brow_y": 0.004, "brow_a": 0.0, "smile": 1.35, "open": 0.0, "blush": 0.12, "iris": 1.0},
	"rieur": {"lids": Vector2(0.52, -0.40), "slant": 0.0, "brow_y": 0.008, "brow_a": 0.0, "smile": 1.5, "open": 0.62, "blush": 0.28, "iris": 1.0},
	"surpris": {"lids": Vector2(1.12, 1.10), "slant": 0.0, "brow_y": 0.014, "brow_a": 0.0, "smile": 0.0, "open": 0.50, "blush": 0.0, "iris": 0.82},
	"triste": {"lids": Vector2(0.80, 1.0), "slant": 0.45, "brow_y": 0.004, "brow_a": -0.42, "smile": -0.85, "open": 0.0, "blush": 0.0, "iris": 1.0},
	"fache": {"lids": Vector2(0.78, 1.0), "slant": -0.42, "brow_y": -0.006, "brow_a": 0.48, "smile": -0.7, "open": 0.0, "blush": 0.1, "iris": 0.95},
	"reveur": {"lids": Vector2(0.52, 1.0), "slant": 0.10, "brow_y": 0.006, "brow_a": -0.10, "smile": 0.9, "open": 0.0, "blush": 0.10, "iris": 1.0},
	"dort": {"lids": Vector2(-0.50, 0.60), "slant": 0.0, "brow_y": -0.002, "brow_a": -0.08, "smile": 0.6, "open": 0.0, "blush": 0.10, "iris": 1.0},
	"pensif": {"lids": Vector2(0.86, 0.95), "slant": 0.0, "brow_y": 0.006, "brow_a": 0.12, "smile": -0.15, "open": 0.0, "blush": 0.0, "iris": 1.0},
	"gene": {"lids": Vector2(0.90, 0.90), "slant": 0.22, "brow_y": 0.008, "brow_a": -0.30, "smile": 0.55, "open": 0.0, "blush": 0.45, "iris": 1.0},
}

var skeleton: Skeleton3D
var anim: AnimationPlayer
var head_pivot: BoneAttachment3D
var face_mat: ShaderMaterial
var look_mod: HeadLook

var base_loop := "idle"
var expression := "neutre"
var talking := false
var base_lid := 1.0
var base_smile := 0.7
var base_blush := 0.4
var base_brow := Vector4(0.026, 0.0046, 0.0085, 0.0)
var base_brow_y := 0.262

var tool_id := ""                    ## outil tenu en main
var gilded := Callable()             ## dit si le joueur possède la version dorée d'un outil

var _tool: MeshInstance3D
var _action := ""
var _expr_left := 0.0
var _cur := {"lids": Vector2(1, 1), "slant": 0.0, "brow_y": 0.0, "brow_a": 0.0, "smile": 1.0, "open": 0.0, "blush": 0.0, "iris": 1.0}
var _blink_in := 2.0
var _blink := 0.0
var _talk_open := 0.0
var _talk_target := 0.0
var _talk_t := 0.0
var _rng := RandomNumberGenerator.new()


func setup_from(scene: PackedScene) -> void:
	## Récupère le squelette et les animations d'un modèle importé.
	var inst := scene.instantiate()
	add_child(inst)
	skeleton = inst.find_children("*", "Skeleton3D", true, false)[0]
	var players := inst.find_children("*", "AnimationPlayer", true, false)
	anim = players[0]
	anim.playback_default_blend_time = 0.18
	anim.animation_finished.connect(_on_animation_finished)
	head_pivot = BoneAttachment3D.new()
	head_pivot.name = "TeteFixe"
	skeleton.add_child(head_pivot)
	head_pivot.bone_name = "Head"
	look_mod = HeadLook.new()
	skeleton.add_child(look_mod)
	_rng.randomize()
	_blink_in = _rng.randf_range(0.8, 3.0)
	play_loop("idle", 0.0)


func surface_material(mi: MeshInstance3D, surface_name: String) -> int:
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m and m.resource_name == surface_name:
			return i
	return -1


# --- animations -----------------------------------------------------------------------------

func has_anim(n: String) -> bool:
	return anim and anim.has_animation(n)


func play_loop(n: String, blend := 0.2, speed := 1.0) -> void:
	base_loop = n
	if n in Musicien.GESTES:
		Musicien.teach(self)
	elif n in Gestes.TOUS:
		Gestes.teach(self)
	if _action == "" and has_anim(n):
		if anim.current_animation != n:
			anim.play(n, blend)
		anim.speed_scale = speed


const EN_COURANT := ["tir"]          ## ces gestes-là se font sans s'arrêter de courir


func on_the_run() -> bool:
	return _action in EN_COURANT


func play_action(n: String, blend := 0.12, rate := 1.0) -> void:
	## Joue une action unique puis revient à la boucle en cours.
	if n in Gestes.TOUS:
		Gestes.teach(self)
	if not has_anim(n):
		action_finished.emit(n)
		return
	_action = n
	anim.speed_scale = rate
	if anim.current_animation == n:
		anim.stop(true)                  # le même geste deux fois de suite : il repart du début
	anim.play(n, blend)
	action_started.emit(n)


func hold_pose(n: String, at: float) -> void:
	## Se fige au milieu d'un geste, pour une photo. « stop_action » rend la vie.
	if n in Gestes.TOUS:
		Gestes.teach(self)
	if not has_anim(n):
		return
	_action = "pose"
	anim.speed_scale = 1.0
	anim.play(n, 0.0)
	anim.seek(anim.get_animation(n).length * at, true)
	anim.pause()


func stop_action() -> void:
	if _action != "":
		_action = ""
		if has_anim(base_loop):
			anim.play(base_loop, 0.2)


func in_action() -> bool:
	return _action != ""


func _on_animation_finished(n: StringName) -> void:
	if String(n) == _action:
		_action = ""
		if has_anim(base_loop):
			anim.play(base_loop, 0.22)
		action_finished.emit(String(n))


# --- outil tenu -----------------------------------------------------------------------------

## inclinaison de l'outil dans la main, en degrés : [avant, côté], puis décalage
const HOLD := {
	"hache": [62.0, 0.0], "pioche": [62.0, 0.0], "marteau": [70.0, 0.0], "pelle": [20.0, 0.0], "arrosoir": [90.0, 0.0], "canne": [44.0, 0.0], "filet": [58.0, 0.0],
}


## Ces têtes d'outil sont dessinées de côté : on tourne le manche pour que la lame regarde devant.
const LAME := {"hache": -90.0, "pioche": -90.0, "marteau": -90.0}


static func grip(id: String) -> Basis:
	## La tenue ordinaire, bras le long du corps. Pendant un geste, c'est « Poignet » qui l'oriente.
	var h: Array = HOLD.get(id.trim_suffix("_or"), [70.0, 0.0])
	return Basis.from_euler(Vector3(deg_to_rad(h[0]), 0.0, deg_to_rad(h[1]))) * edge(id)


static func edge(id: String) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(float(LAME.get(id.trim_suffix("_or"), 0.0))))


func hold_tool(id: String) -> void:
	## Fait apparaître un outil dans la main droite ; « » le range. Un instrument de musique se tient à sa façon.
	if id in Musicien.TENUS or tool_id in Musicien.TENUS:
		if id == tool_id:
			return
		Musicien.equip(self, id)
		if id in Musicien.TENUS:
			if _tool:
				_tool.visible = false
			tool_id = id
			return
	if gilded.is_valid() and gilded.call(id):
		id += "_or"
	tool_id = id
	if id == "":
		if _tool:
			_tool.visible = false
		return
	if _tool == null:
		var hand := BoneAttachment3D.new()
		hand.name = "Main"
		skeleton.add_child(hand)
		hand.bone_name = "RightHand"
		_tool = MeshInstance3D.new()
		_tool.material_override = Modeles.objet()
		_tool.layers = 1 | 4
		hand.add_child(_tool)
		var wrist := Poignet.new()
		wrist.rig = self
		skeleton.add_child(wrist)
	_tool.mesh = Modeles.mesh("or" if id.ends_with("_or") else "outils", id)
	_tool.basis = grip(id)
	_tool.position = Vector3(-0.012, -0.045, 0.018)
	_tool.visible = true


# --- visage ---------------------------------------------------------------------------------

func set_expression(e: String, seconds := 0.0) -> void:
	if EXPRESSIONS.has(e):
		expression = e
		_expr_left = seconds


func set_talking(on: bool) -> void:
	talking = on
	if not on:
		_talk_target = 0.0


func look_toward(point: Vector3) -> void:
	look_mod.set_target(point)


func look_forward() -> void:
	look_mod.clear_target()


func _process(delta: float) -> void:
	if _expr_left > 0.0:
		_expr_left -= delta
		if _expr_left <= 0.0:
			expression = "neutre"
	_animate_face(delta)


func _animate_face(delta: float) -> void:
	if face_mat == null:
		return
	var e: Dictionary = EXPRESSIONS[expression]
	var k := 1.0 - exp(-delta * 13.0)
	for key in _cur:
		_cur[key] = lerp(_cur[key], e[key], k)
	# clignement naturel, parfois double
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 1.0
		_blink_in = 0.16 if _rng.randf() < 0.14 else _rng.randf_range(1.8, 5.2)
	_blink = move_toward(_blink, 0.0, delta / 0.15)
	var b := sin(clampf(_blink, 0.0, 1.0) * PI)
	# bouche qui parle
	if talking:
		_talk_t -= delta
		if _talk_t <= 0.0:
			_talk_t = _rng.randf_range(0.055, 0.12)
			_talk_target = _rng.randf_range(0.08, 0.72)
	_talk_open = lerpf(_talk_open, _talk_target, 1.0 - exp(-delta * 26.0))
	var lids: Vector2 = _cur["lids"]
	lids.x = minf(lids.x, maxf(base_lid, 0.0) if expression == "neutre" else 2.0)
	if lids.y > 0.2:
		lids = lids.lerp(Vector2(-0.50, 0.60), b)
	face_mat.set_shader_parameter("lids", lids)
	face_mat.set_shader_parameter("lid_slant", _cur["slant"])
	face_mat.set_shader_parameter("smile", base_smile * _cur["smile"])
	face_mat.set_shader_parameter("mouth_open", clampf(maxf(_cur["open"], _talk_open), 0.0, 1.0))
	face_mat.set_shader_parameter("blush_amount", clampf(base_blush + _cur["blush"], 0.0, 0.95))
	face_mat.set_shader_parameter("iris_scale", _iris_base() * _cur["iris"])
	face_mat.set_shader_parameter("brow", Vector4(base_brow.x, base_brow.y, base_brow.z, base_brow.w + _cur["brow_a"]))
	face_mat.set_shader_parameter("brow_pos", Vector2(_brow_x(), base_brow_y + _cur["brow_y"]))
	face_mat.set_shader_parameter("look", look_mod.eye_offset if look_mod else Vector2.ZERO)


func _iris_base() -> float:
	return 1.0


func _brow_x() -> float:
	return 0.088
