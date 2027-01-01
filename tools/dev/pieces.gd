extends Node3D
## Photographie quelques modèles posés sur un sol nu, à la lumière du jour : pour juger une façade sans lancer le jeu.
## … res://tools/dev/pieces.tscn -- pieces='[["froid/facade",x,y,z,degrés,échelle x], …]' vues='[[x,y,z, vers x,y,z, angle], …]' [nom=porte] [sol=#eef4fa] [heure=14] [gens=…]

var opt := {"dossier": "/tmp/salles", "nom": "piece", "qualite": "1", "sol": "#eef4fa", "heure": "14.0"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(opt.dossier)
	Settings.values.quality = int(opt.qualite)
	Settings.values.quality_auto = false
	Porte.web_off = true
	Jeu.state = Jeu.new_state()
	var day := DayCycle.new()
	add_child(day)
	day.apply(float(opt.heure))
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	g.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(opt.sol)
	g.material_override = sm
	add_child(g)
	for p: Array in JSON.parse_string(opt.get("pieces", "[]")):
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh(String(p[0]).get_slice("/", 0), String(p[0]).get_slice("/", 1))
		mi.material_override = LieuSpecial.neon() if String(p[0]).ends_with("vestibule") else Modeles.objet({"lueur_jour": 1.0})
		mi.position = Vector3(p[1], p[2], p[3])
		mi.rotation.y = deg_to_rad(p[4]) if p.size() > 4 else 0.0
		if p.size() > 5:
			mi.scale = Vector3(p[5], 1, 1)
		add_child(mi)
	for q: Array in JSON.parse_string(opt.get("gens", "[]")):
		var av := Avatar.new()
		av.look = Avatar.default_look()
		add_child(av)
		av.position = Vector3(q[0], 0, q[1])
		av.rotation.y = deg_to_rad(q[2])
		av.play_loop("idle", 0.0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var all: Array = JSON.parse_string(opt.vues)
	for k in all.size():
		var a: Array = all[k]
		cam.fov = a[6] if a.size() > 6 else 46.0
		cam.look_at_from_position(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]))
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [opt.dossier, opt.nom, k], 0.9)
		print("VUE %s %d" % [opt.nom, k])
	get_tree().quit()
