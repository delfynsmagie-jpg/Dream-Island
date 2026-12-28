extends Node3D
## Photographie les musiciens : godot res://tools/dev/musiciens.tscn -> /tmp/regard/*.png

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/regard")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#8f8fc8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#c8c4ff")
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 30, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.2, 4.9), Vector3(0, 0.62, 0))
	var rigs: Array[CharacterRig] = []
	var who := ["", "octave", "", "pistache", "ondine", "aubin"]
	var what := ["guitare", "basse", "flute", "batterie", "flute", "clavier"]
	for k in who.size():
		var r: CharacterRig
		if who[k] == "":
			r = Avatar.new()
			add_child(r)
			(r as Avatar).apply_look(Avatar.default_look())
		else:
			r = HabitantRig.new()
			add_child(r)
			(r as HabitantRig).build(Db.habitants[who[k]])
		r.position.x = (k - 2.5) * 0.98
		rigs.append(r)
		Musicien.play(r, what[k])
	for v in 4:
		for r in rigs:
			r.rotation.y = [0.0, 0.0, 0.8, -0.8][v]
			r.hold_pose(r.base_loop, [0.1, 0.4, 0.62, 0.85][v])
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/regard/%d.png" % v)
	get_tree().quit()
