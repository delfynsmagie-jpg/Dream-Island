extends Node3D
## Vue des salles de la grotte, sans le jeu autour : godot --path . res://tools/dev/vue_grotte.tscn -- salles=seuil,lac dossier=/tmp/g [dist=8] [pitch=0.6]

func _ready() -> void:
	var names := ["seuil", "galerie", "lac", "cristaux", "nid", "secret_flair", "secret_echo", "secret_cascade"]
	var out := "/tmp/grotte"
	var dist := 0.0
	var pitch := 0.62
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"salles": names = Array(v.split(","))
			"dossier": out = v
			"dist": dist = float(v)
			"pitch": pitch = float(v)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.global_shader_parameter_set("amb_sky", Color("#6f6aa8"))
	RenderingServer.global_shader_parameter_set("amb_ground", Color("#3f3560"))
	RenderingServer.global_shader_parameter_set("rim_tint", Color("#8fa8ff"))
	RenderingServer.global_shader_parameter_set("night", 1.0)
	RenderingServer.global_shader_parameter_set("plein_soleil", 0.0)
	RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, 0, 0))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.055, 0.043, 0.105)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#8fa0ff")
	sun.light_energy = 0.25
	sun.rotation_degrees = Vector3(-55, 30, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 42.0
	add_child(cam)
	var pieces := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("pieces="):
			pieces = a.trim_prefix("pieces=")
	if pieces != "":
		await _pieces(pieces, out, cam)
		get_tree().quit()
		return
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/grotte/salles.json"))
	for n: String in names:
		var root := Node3D.new()
		add_child(root)
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh("grotte", "salle_" + n)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/grotte.gdshader")
		m.set_shader_parameter("roche", load("res://assets/textures/roche.png"))
		mi.material_override = m
		root.add_child(mi)
		for l: Array in [[Vector3(0, 1.6, 0.6), Color("#ffd9a0"), 1.5, 6.0], [Vector3(-3.6, 1.0, -1.6), Color("#7fe0ff"), 1.2, 5.0], [Vector3(3.8, 1.0, -1.4), Color("#d79bff"), 1.2, 5.0]]:
			var o := OmniLight3D.new()
			o.position = l[0]
			o.light_color = l[1]
			o.light_energy = l[2]
			o.omni_range = l[3]
			root.add_child(o)
		var box := CapsuleMesh.new()
		box.radius = 0.2
		box.height = 1.0
		var who := MeshInstance3D.new()
		who.mesh = box
		who.position = Vector3(0, 0.5, 0.6)
		root.add_child(who)
		var d: float = dist if dist > 0.0 else 2.0 + float(L[n].nx) * 0.25 * 0.78
		var at := Vector3(0, 0.6, float(L[n].avant) * -0.10)
		cam.look_at_from_position(at + Vector3(0, sin(pitch), cos(pitch)) * d, at)
		for k in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
		root.queue_free()
	get_tree().quit()


static func dress(mi: MeshInstance3D, a := Color.WHITE, b := Color.WHITE) -> void:
	## Pose les bonnes matières sur un modèle de la grotte, d'après le nom de ses surfaces.
	for i in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(i)
		var n := sm.resource_name if sm else ""
		var m := ShaderMaterial.new()
		match n:
			"lumineux":
				m.shader = load("res://shaders/lumineux.gdshader")
				m.set_shader_parameter("teinte_a", a)
				m.set_shader_parameter("teinte_b", b)
				m.set_shader_parameter("degrade", 1.0 if a != b else 0.0)
				m.set_shader_parameter("hauteur", mi.mesh.get_aabb().size.y)
			"roche":
				m.shader = load("res://shaders/grotte.gdshader")
				m.set_shader_parameter("roche", load("res://assets/textures/roche.png"))
			"eau":
				m.shader = load("res://shaders/cascade.gdshader")
			_:
				m = Modeles.objet({"lueur_jour": 1.0})
		mi.set_surface_override_material(i, m)


func _pieces(list: String, out: String, cam: Camera3D) -> void:
	var names := Array(list.split(","))
	var file := "grotte_decor"
	var shade := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fichier="):
			file = a.trim_prefix("fichier=")
		elif a.begins_with("jour="):
			shade = float(a.trim_prefix("jour="))
	if shade > 0.0:
		RenderingServer.global_shader_parameter_set("amb_sky", Color("#d9d3ee"))
		RenderingServer.global_shader_parameter_set("amb_ground", Color("#b2968a"))
		RenderingServer.global_shader_parameter_set("night", 1.0 - shade)
	var x := 0.0
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 12)
	floor_.mesh = pm
	floor_.material_override = Modeles.objet({"teinte_a": Color.WHITE})
	add_child(floor_)
	var pairs := [[Color("#3E7BE0"), Color("#A6ECFF")], [Color("#D8559C"), Color("#FFD0EA")], [Color("#7A4FD6"), Color("#E2C8FF")]]
	var wide := 0.0
	for k in names.size():
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh(file, names[k])
		var box: AABB = mi.mesh.get_aabb()
		var tinted: bool = String(names[k]).begins_with("cristal") or names[k] == "cloche"
		dress(mi, pairs[k % 3][0] if tinted else Color.WHITE, pairs[k % 3][1] if tinted else Color.WHITE)
		if file != "grotte_decor":
			var v: Array = Db.items[names[k]]["var"] if Db.items.has(names[k]) and not Db.items[names[k]].get("var", []).is_empty() else ["#ffffff", "#ffffff", "#ffffff"]
			if v[0] is Array:
				v = v[k % v.size()]
			if file.begins_with("bat_"):
				v = Db.points["grotte"]["var"][0]
			var lum: Array = Db.items[names[k]].get("lum", []) if Db.items.has(names[k]) else []
			if names[k] == "grotte":
				var rk := MeshInstance3D.new()
				rk.mesh = Modeles.mesh(file, "grotte_roche")
				var rm := ShaderMaterial.new()
				rm.shader = load("res://shaders/roche_dehors.gdshader")
				rm.set_shader_parameter("roche", load("res://assets/textures/roche.png"))
				rk.material_override = rm
				mi.add_child(rk)
			mi.material_override = Modeles.objet({"teinte_a": Color(v[0]), "teinte_b": Color(v[1]), "teinte_c": Color(v[2]), "lueur": Color(lum[5]) if not lum.is_empty() else Color("#ffcf7a"), "lueur_jour": 0.35})
		mi.position = Vector3(x - box.position.x, 0, 0)
		x += box.size.x + 0.25
		wide = maxf(wide, box.end.y)
		add_child(mi)
	var o := OmniLight3D.new()
	o.position = Vector3(x * 0.5, 2.2, 2.4)
	o.light_color = Color("#ffe6c0")
	o.light_energy = 2.0
	o.omni_range = 12.0
	add_child(o)
	var at := Vector3(x * 0.5 - 0.12, wide * 0.42, 0)
	cam.fov = 30.0
	cam.look_at_from_position(at + Vector3(0, 0.36, 1).normalized() * maxf(x * 0.86, wide * 2.4), at)
	for k in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/pieces_%s.png" % [out, names[0]])
