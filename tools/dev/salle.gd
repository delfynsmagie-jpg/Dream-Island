extends Node3D
## Photographie une salle toute seule, sans lancer le jeu : bien plus vite que d'y aller à pied.
## xvfb-run … godot --path . --rendering-driver opengl3 --resolution 1280x576 res://tools/dev/salle.tscn -- lieu=chaises [dossier=/tmp/salles] [qualite=1]
##   [vues='[[x,y,z, vers x,y,z, angle], …]']   par défaut : l'arrivée, le jeu, et la salle entière
##   [pieces='[["chaise",x,y,z,degrés], …]']     des pièces du même fichier à poser
##   [gens='[[x,z,degrés], …]']                  des personnages, pour l'échelle

var opt := {"lieu": "chaises", "dossier": "/tmp/salles", "qualite": "1"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(opt.dossier)
	Settings.values.quality = int(opt.qualite)
	Settings.values.quality_auto = false
	Porte.web_off = true
	Jeu.state = Jeu.new_state()
	RenderingServer.global_shader_parameter_set("night", 0.0)
	var day := DayCycle.new()
	add_child(day)
	day.indoor = true
	for where: String in String(opt.lieu).split(","):
		var r: Interieur = LieuSpecial.create(where) if LieuSpecial.is_one(where) else Interieur.new()
		var who := Node3D.new()
		add_child(who)
		add_child(r)
		r.build(where, who)
		var mine_: bool = r is LieuSpecial
		if mine_:
			day.mood = r.mood()
		day.apply(14.0)
		var P := Interieur.ORIGIN
		for p: Array in JSON.parse_string(opt.get("pieces", "[]")):
			(r as LieuMaison).prop(p[0], Vector3(p[1], p[2], p[3]), deg_to_rad(p[4] if p.size() > 4 else 0.0))
		for g: Array in JSON.parse_string(opt.get("gens", "[[0,2.2,180]]")):
			var av := Avatar.new()
			av.look = Avatar.default_look()
			add_child(av)
			av.position = P + Vector3(g[0], 0, g[1])
			av.rotation.y = deg_to_rad(g[2])
			av.play_loop("idle", 0.0)
			who.position = av.position
		var cam := Camera3D.new()
		add_child(cam)
		cam.current = true
		var d := r.door - Vector2(P.x, P.z)
		var v: Array = r.view if mine_ else [5.0, 0.42]
		var all: Array = JSON.parse_string(opt.vues) if opt.has("vues") else [[d.x, 0.9 + sin(v[1]) * v[0], d.y + cos(v[1]) * v[0], d.x, 0.9, d.y, 46], [0, 7.7, 8.4, 0, 0.0, -0.5, 46], [-3.0, 7.5, -1.0, -3.0, 0, -2.6, 50]] if not mine_ else [[d.x, 0.9 + sin(v[1]) * v[0], d.y + cos(v[1]) * v[0], d.x, 0.9, d.y, 46], [0, 7.4, 8.2, 0, 0.3, -0.6, 46], [0, r.haut + 5.0, r.front + 9.0, 0, 0.5, -1.0, 50]]
		for k in all.size():
			var a: Array = all[k]
			cam.fov = a[6] if a.size() > 6 else 46.0
			cam.look_at_from_position(P + Vector3(a[0], a[1], a[2]), P + Vector3(a[3], a[4], a[5]))
			for i in 8:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [opt.dossier, where, k], 0.9)
			print("VUE %s %d" % [where, k])
		cam.queue_free()
		r.queue_free()
		await get_tree().process_frame
	get_tree().quit()
