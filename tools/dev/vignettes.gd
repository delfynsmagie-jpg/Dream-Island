extends Node3D
## Photographie chaque objet et chaque option d'apparence pour fabriquer les vignettes de l'interface.
## godot --path . res://tools/dev/vignettes.tscn

var vp: SubViewport
var cam: Camera3D
var root: Node3D
var n := 0


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(320, 320)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 28, 0)
	sun.light_energy = 0.95
	sun.light_color = Color(1, 0.96, 0.88)
	vp.add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	root = Node3D.new()
	vp.add_child(root)
	RenderingServer.global_shader_parameter_set("night", 0.0)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icons/objets"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icons/tenue"))
	await _items()
	await _wardrobe()
	await _faces()
	print("VIGNETTES ", n)
	get_tree().quit()


func _clear() -> void:
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()


func _shoot(path: String, size: float, at: Vector3, dir: Vector3, out := 160) -> void:
	cam.size = size
	cam.look_at_from_position(at + dir.normalized() * 3.0, at)
	for i in 3:
		await get_tree().process_frame
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(out, out, Image.INTERPOLATE_LANCZOS)
	im.save_png(ProjectSettings.globalize_path(path))
	n += 1


func _items() -> void:
	var meshes := {}
	for f in ["fleurs", "objets"]:
		var inst: Node = load("res://assets/models/%s.glb" % f).instantiate()
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			meshes[String(m.name)] = m.mesh
		inst.free()
	for id in Db.items:
		_clear()
		var it: Dictionary = Db.items[id]
		var mesh: Mesh = meshes[it.mesh]
		var bb := mesh.get_aabb()
		var node: GeometryInstance3D
		if it.mesh.begins_with("fleur_"):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = mesh
			mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3.ZERO))
			mm.set_instance_color(0, Color.WHITE)
			mm.set_instance_custom_data(0, Color({"tulipe": "#ff6f7d", "cosmos": "#ff9ccb", "jacinthe": "#8f8cf5", "marguerite": "#ffffff"}[id]))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/fleur.gdshader")
			mmi.material_override = m
			node = mmi
		else:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/objet.gdshader")
			mi.material_override = m
			mi.rotation_degrees = Vector3(12, 24, 0) if id != "coquillage_eventail" else Vector3(38, 10, 0)
			node = mi
		root.add_child(node)
		var s := bb.size.length() * (0.94 if not it.mesh.begins_with("fleur_") else 0.98)
		await _shoot("res://assets/icons/objets/%s.png" % id, s, bb.get_center(), Vector3(0.15, 0.55, 1.0))


func _wardrobe() -> void:
	_clear()
	var av := Avatar.new()
	root.add_child(av)
	var bodies := av.skeleton
	var frames := {"top": [0.44, 0.435], "bottom": [0.42, 0.21], "shoes": [0.24, 0.075], "neck": [0.40, 0.50], "bag": [0.46, 0.46]}
	av.play_loop("idle", 0.0)
	av.anim.play("idle")
	av.anim.seek(0.0, true)
	av.anim.pause()
	for it in Db.wardrobe["items"]:
		for c in bodies.get_children():
			if c is MeshInstance3D:
				c.visible = false
		for c in av.head_pivot.get_children():
			c.visible = false
		var y := 0.0
		var s := 0.5
		var dir := Vector3(0.22, 0.10, 1.0)
		if frames.has(it.slot):
			var mi: MeshInstance3D = bodies.get_node(NodePath(it.mesh))
			mi.visible = true
			mi.material_override = Avatar.cloth_material(it, 0)
			s = frames[it.slot][0]
			y = frames[it.slot][1]
			if it.id == "robe":
				s = 0.52
				y = 0.40
			if it.slot == "bag":
				dir = Vector3(0.55, 0.2, -1.0) if it.id == "sac_dos" else Vector3(0.8, 0.2, 1.0)
			if it.slot == "shoes":
				dir = Vector3(0.65, 0.45, 1.0)
		else:
			var mi := av._head_instance("vignette")
			mi.visible = true
			mi.mesh = Avatar._head_meshes[it.mesh]
			mi.material_override = Avatar.cloth_material(it, 0)
			var bb: AABB = mi.mesh.get_aabb()
			y = 0.607 + bb.get_center().y
			s = maxf(bb.size.x, bb.size.y) * 1.22
			if it.id == "couronne" or it.id == "noeud":
				dir = Vector3(0.2, 0.45, 1.0)
			var at := Vector3(bb.get_center().x, y, 0)
			if it.slot == "jewel":
				at = Vector3(0.236, y, 0.004)
				s = 0.085
				dir = Vector3(1.0, 0.1, 0.35)
			await _shoot("res://assets/icons/tenue/%s.png" % it.id, s, at, dir)
			mi.visible = false
			continue
		await _shoot("res://assets/icons/tenue/%s.png" % it.id, s, Vector3(0.0, y, 0), dir)
	_clear()


func _faces() -> void:
	var base := Avatar.default_look()
	base.merge({"hat": [], "top": ["tee", 0], "hair_color": 2, "skin": 2, "eye_color": 5}, true)
	var av := Avatar.new()
	av.look = base
	root.add_child(av)
	av.set_process(false)
	for c in av.skeleton.get_children():
		if c is MeshInstance3D:
			c.visible = false
	av.anim.seek(0.0, true)
	av.anim.pause()
	for i in Db.wardrobe.hair.size():
		var l := base.duplicate(true)
		l.hair = i
		av.apply_look(l)
		for c in av.skeleton.get_children():
			if c is MeshInstance3D:
				c.visible = false
		_still(av)
		await _shoot("res://assets/icons/tenue/hair_%s.png" % Db.wardrobe.hair[i].id, 0.74, Vector3(0, 0.80, 0), Vector3(0.30, 0.08, 1.0))
	base.hair = 9
	for part in [["eyes", 0.30, 0.80], ["brows", 0.30, 0.85], ["mouths", 0.24, 0.72], ["cheeks", 0.40, 0.75]]:
		var key: String = {"eyes": "eyes", "brows": "brows", "mouths": "mouth", "cheeks": "cheeks"}[part[0]]
		for i in Db.wardrobe[part[0]].size():
			var l := base.duplicate(true)
			l[key] = i
			av.apply_look(l)
			for c in av.skeleton.get_children():
				if c is MeshInstance3D:
					c.visible = false
			_still(av)
			await _shoot("res://assets/icons/tenue/%s_%s.png" % [key, Db.wardrobe[part[0]][i].id], part[1], Vector3(0, part[2], 0), Vector3(0, 0, 1.0), 128)


func _still(av: Avatar) -> void:
	av._blink_in = 99.0
	av._animate_face(5.0)
	av._blink_in = 99.0
