extends Node3D
## Planche des poses : chaque animation à plusieurs instants, vue de face puis de trois quarts.
## godot --path . res://tools/dev/poses.tscn -- anims=wave,happy sortie=/tmp/poses.png [persos=aubin]

func _ready() -> void:
	var anims := PackedStringArray(["wave", "happy", "dance", "clap", "surprise", "think", "sit_ground", "sleep", "show", "stretch", "flute", "give"])
	var out := "/tmp/poses.png"
	var who := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("anims="):
			anims = a.trim_prefix("anims=").split(",")
		elif a.begins_with("sortie="):
			out = a.trim_prefix("sortie=")
		elif a.begins_with("persos="):
			who = a.trim_prefix("persos=")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#8fc6e8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	add_child(sun)
	var times := [0.15, 0.3, 0.45, 0.6, 0.75, 0.9]
	for r in anims.size():
		for c in times.size():
			var rig: CharacterRig
			if who == "":
				var av := Avatar.new()
				add_child(av)
				av.apply_look(Avatar.default_look().merged({"hat": []}, true))
				rig = av
			else:
				var hab := HabitantRig.new()
				add_child(hab)
				hab.build(Db.habitants[who])
				rig = hab
			rig.position = Vector3((c - 2.5) * 1.3, -r * 1.65, 0)
			rig.rotation_degrees.y = 18.0
			rig.hold_pose(anims[r], times[c])
			var l := Label3D.new()
			l.text = "%s %.2f" % [anims[r], times[c]]
			l.font_size = 26
			l.position = rig.position + Vector3(0, -0.12, 0.3)
			l.modulate = Color.BLACK
			add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = anims.size() * 1.65 + 0.3
	cam.position = Vector3(0, -(anims.size() - 1) * 1.65 * 0.5 + 0.68, 10)
	add_child(cam)
	for k in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
