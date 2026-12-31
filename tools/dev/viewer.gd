extends Node3D
## Outil de contrôle visuel : photographie des modèles dans le vrai moteur (hors du jeu publié).
## godot --path . res://tools/dev/viewer.tscn -- <mode> <sortie.png> [options json]

var cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var mode := a[0] if a.size() > 0 else "avatars"
	var out := a[1] if a.size() > 1 else "/tmp/view.png"
	var opt: Dictionary = JSON.parse_string(a[2]) if a.size() > 2 else {}
	if mode not in ["ile", "piece", "batiments"]:
		_stage(opt)
	await call(mode, opt)
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	print("PHOTO ", out, " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


func _stage(opt: Dictionary) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(opt.get("bg", "#a9cdec"))
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, opt.get("sun", 32), 0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 12.0
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	add_child(sun)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(opt.get("floor", "#b9d99a"))
	gm.roughness = 1.0
	g.material_override = gm
	add_child(g)
	cam = Camera3D.new()
	cam.fov = opt.get("fov", 24)
	add_child(cam)
	get_viewport().msaa_3d = Viewport.MSAA_4X


func _aim(pos: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(pos, at)


func habitants(opt: Dictionary) -> void:
	## Des habitants côte à côte : {"ids": ["grisou"], "yaw": 0, "anim": "idle", "expr": "content", "saison": ""}
	var ids: Array = opt.get("ids", Db.habitants.keys())
	var gap: float = opt.get("gap", 0.80)
	for i in ids.size():
		var r := HabitantRig.new()
		add_child(r)
		r.build(Db.habitants[ids[i]])
		r.dress(opt.get("saison", ""))
		r.position.x = (i - (ids.size() - 1) * 0.5) * gap
		r.rotation_degrees.y = opt.get("yaw", 0.0)
		r.set_expression(opt.get("expr", "neutre"))
		r.play_loop(opt.get("anim", "idle"), 0.0)
		r.anim.seek(float(opt.get("t", 0.4)), true)
	var pitch := deg_to_rad(opt.get("cpitch", 7.0))
	var at := Vector3(opt.get("cx", 0.0), opt.get("ty", 0.62), 0)
	_aim(at + Vector3(0, sin(pitch), cos(pitch)) * opt.get("dist", 10.0), at)
	for i in 14:
		await get_tree().process_frame


func avatars(opt: Dictionary) -> void:
	var looks: Array = opt.get("looks", [{}])
	var gap: float = opt.get("gap", 0.72)
	for i in looks.size():
		var av := Avatar.new()
		var l := Avatar.default_look()
		l.merge(looks[i], true)
		av.look = l
		add_child(av)
		av.position.x = (i - (looks.size() - 1) * 0.5) * gap
		av.rotation_degrees.y = looks[i].get("yaw", opt.get("yaw", 0.0))
		av.set_expression(looks[i].get("expr", opt.get("expr", "neutre")))
		var an: String = looks[i].get("anim", opt.get("anim", "idle"))
		av.play_loop(an, 0.0)
		if looks[i].has("tool"):
			av.hold_tool(looks[i].tool)
		if av.has_anim(an):
			av.anim.play(an, 0.0)
			av.anim.seek(looks[i].get("t", opt.get("t", 0.4)), true)
			av.anim.pause()
	var h: float = opt.get("h", 0.60)
	var d: float = opt.get("d", 5.2)
	_aim(Vector3(opt.get("cx", 0.0), h + opt.get("up", 0.35), d), Vector3(opt.get("cx", 0.0), h, 0))
	for i in opt.get("frames", 40):
		await get_tree().process_frame


func montures(opt: Dictionary) -> void:
	## Avatars sur leurs véhicules : {"v": [["velo", "velo", t], …], "yaw": 30}. « avec » : quelqu'un derrière, "" un autre joueur, "grisou" un voisin.
	var list: Array = opt.get("v", [])
	var gap: float = opt.get("gap", 1.1)
	for i in list.size():
		var root := Node3D.new()
		add_child(root)
		root.position.x = (i - (list.size() - 1) * 0.5) * gap
		root.rotation_degrees.y = opt.get("yaw", 30.0)
		var av := Avatar.new()
		av.look = Avatar.default_look().merged(opt.get("look", {}), true)
		root.add_child(av)
		var m := Monture.new()
		m.avatar = av
		root.add_child(m)
		m.ride(list[i][0], int(opt.get("couleur", 0)))
		av.play_loop(list[i][1], 0.0)
		av.anim.play(list[i][1], 0.0)
		av.anim.seek(float(list[i][2]), true)
		av.anim.pause()
		if m._crank and list[i][1] == "velo":
			m._crank.rotation.x = float(list[i][2]) / av.anim.current_animation_length * TAU
		if opt.has("avec") and Monture.two(m.id):
			var g := Node3D.new()
			add_child(g)
			var who: CharacterRig
			if String(opt.avec) == "":
				who = Avatar.new()
				(who as Avatar).look = Avatar.default_look().merged(opt.get("look2", {"top": ["pull", 0], "hat": [], "hair": 3, "hair_color": 4}), true)
				g.add_child(who)
			else:
				who = HabitantRig.new()
				g.add_child(who)
				(who as HabitantRig).build(Db.habitants[opt.avec])
			m.carry(g, who)
			who.play_loop(m.spec.place2[3], 0.0)
			who.anim.play(m.spec.place2[3], 0.0)
			who.anim.seek(float(list[i][2]), true)
			who.anim.pause()
			if m._crank2:
				m._crank2.rotation.x = m._crank.rotation.x
			root.force_update_transform()
		m._pose(float(opt.get("lean", 0.0)))
	var pitch := deg_to_rad(opt.get("cpitch", 9.0))
	var at := Vector3(opt.get("cx", 0.0), opt.get("ty", 0.55), 0)
	_aim(at + Vector3(0, sin(pitch), cos(pitch)) * opt.get("dist", 9.0), at)
	for i in 12:
		await get_tree().process_frame


func aubin(opt: Dictionary) -> void:
	var views: Array = opt.get("views", [{}])
	var gap: float = opt.get("gap", 0.95)
	for i in views.size():
		var v: Dictionary = views[i]
		var h := HabitantRig.new()
		add_child(h)
		h.build(Db.habitants.aubin)
		h.position.x = (i - (views.size() - 1) * 0.5) * gap
		h.rotation_degrees.y = v.get("yaw", 0.0)
		h.set_expression(v.get("expr", "neutre"))
		var an: String = v.get("anim", "idle")
		h.play_loop(an, 0.0)
		h.anim.play(an, 0.0)
		h.anim.seek(v.get("t", 0.4), true)
		h.anim.pause()
	var hh: float = opt.get("h", 0.62)
	_aim(Vector3(opt.get("cx", 0.0), hh + opt.get("up", 0.3), opt.get("d", 5.0)), Vector3(opt.get("cx", 0.0), hh, 0))
	for i in 40:
		await get_tree().process_frame


func ile(opt: Dictionary) -> void:
	cam = Camera3D.new()
	cam.far = 280.0
	cam.fov = opt.get("fov", 45)
	add_child(cam)
	get_viewport().msaa_3d = Viewport.MSAA_4X if opt.get("msaa", true) else Viewport.MSAA_DISABLED
	var t0 := Time.get_ticks_msec()
	var day := DayCycle.new()
	add_child(day)
	var w := IslandWorld.new()
	add_child(w)
	w.build(IslandData.load_default(), day)
	var t1 := Time.get_ticks_msec()
	w.build_grass(opt.get("grass", 1.0))
	print("construction ", t1 - t0, " ms, herbe ", Time.get_ticks_msec() - t1, " ms")
	if opt.get("lieux", true):
		var wm := WalkMap.new()
		wm.setup(w.data)
		var pl := Places.new()
		w.add_child(pl)
		var li := Lumieres.new()
		w.add_child(li)
		pl.build(w, wm, Interactions.new(), li)
	day.apply(opt.get("hour", 10.0))
	var p: Array = opt.get("pos", [-9.6, 4.2])
	var g := w.ground_pos(p[0], p[1])
	RenderingServer.global_shader_parameter_set("player_pos", g)
	if opt.get("who", true):
		var av := Avatar.new()
		add_child(av)
		av.position = g
		av.rotation_degrees.y = opt.get("yaw", 200.0)
	var yaw := deg_to_rad(opt.get("cyaw", 20.0))
	var pitch := deg_to_rad(opt.get("cpitch", 28.0))
	var dist: float = opt.get("dist", 9.0)
	var at := g + Vector3(0, opt.get("ty", 0.9), 0)
	at += Vector3(cos(yaw), 0, -sin(yaw)) * float(opt.get("shift", 0.0))
	_aim(at + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist, at)
	for i in opt.get("frames", 12):
		await get_tree().process_frame


func modele(opt: Dictionary) -> void:
	## Montre un ou plusieurs modèles statiques : {"glb": "maison", "nodes": ["maison"], ...}
	var inst: Node3D = load("res://assets/models/%s.glb" % opt.glb).instantiate()
	add_child(inst)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/objet.gdshader")
	mat.set_shader_parameter("teinte_a", Color(opt.get("a", "#6f86dd")))
	mat.set_shader_parameter("teinte_b", Color(opt.get("b", "#fff0da")))
	mat.set_shader_parameter("teinte_c", Color(opt.get("c", "#4fa39a")))
	var x := 0.0
	var names: Array = opt.get("nodes", [])
	for m: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		m.visible = names.is_empty() or String(m.name) in names
		m.material_override = mat
		m.position.y += float(opt.get("haut", 0.0))
		if m.visible and opt.has("gap"):
			m.position.x = x
			x += opt.gap
	RenderingServer.global_shader_parameter_set("night", opt.get("night", 0.0))
	var yaw := deg_to_rad(opt.get("cyaw", 20.0))
	var pitch := deg_to_rad(opt.get("cpitch", 14.0))
	var at := Vector3(opt.get("cx", 0.0), opt.get("ty", 2.2), opt.get("cz", 0.0))
	_aim(at + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * opt.get("dist", 15.0), at)
	for i in 6:
		await get_tree().process_frame


func batiments(opt: Dictionary) -> void:
	## Montre des bâtiments côte à côte : {"ids": [...], "v": 0, "cyaw": 20}
	var pts: Dictionary = Db.read_json("res://data/batiments_points.json")
	cam = Camera3D.new()
	cam.fov = opt.get("fov", 30)
	add_child(cam)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var day := DayCycle.new()
	add_child(day)
	day.apply(opt.get("hour", 10.0))
	day.sun.directional_shadow_max_distance = 70.0
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	g.mesh = pm
	g.material_override = Modeles.objet({"teinte_a": Color.WHITE})
	pm.material = null
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("#7fae5c")
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.material_override = gm
	add_child(g)
	var ids: Array = opt.get("ids", [])
	var cols: int = opt.get("cols", 4)
	RenderingServer.global_shader_parameter_set("night", opt.get("night", 0.0))
	for i in ids.size():
		var c: Array = pts[ids[i]].var[int(opt.get("v", 0)) % pts[ids[i]].var.size()]
		var mat := Modeles.objet({"teinte_a": Color(c[0]), "teinte_b": Color(c[1]), "teinte_c": Color(c[2])})
		if ids[i] == "maison":
			# la maison et ses agrandissements, un niveau de plus à chaque exemplaire
			for n in ["maison"] + range(2, int(opt.get("niveau", 1 + i * 2)) + 1):
				var m := MeshInstance3D.new()
				m.mesh = Modeles.mesh("maison", "maison") if n is String else Modeles.mesh("maison_plus", "plus%d" % n)
				m.material_override = mat
				m.position = Vector3((i % cols) * float(opt.get("gap", 10.0)), 0, 0)
				add_child(m)
			continue
		for n in Modeles.all("bat_" + ids[i]):
			if n.ends_with("_ombre") or n.ends_with("_loin") != bool(opt.get("loin", false)) and Modeles.all("bat_" + ids[i]).has(ids[i] + "_loin"):
				continue
			var m := MeshInstance3D.new()
			m.mesh = Modeles.mesh("bat_" + ids[i], n)
			m.material_override = mat
			m.position = Vector3((i % cols) * float(opt.get("gap", 10.0)), 0, (i / cols) * -float(opt.get("gapz", 9.0)))
			if n == "helice":
				m.position += Vector3(0, pts.loisirs.helice[1], 0)
			if n == "train":
				m.position += Vector3(-1.0, 0, pts.gare.voie)
			add_child(m)
	var yaw := deg_to_rad(opt.get("cyaw", 20.0))
	var pitch := deg_to_rad(opt.get("cpitch", 14.0))
	var at := Vector3(opt.get("cx", 0.0), opt.get("ty", 2.2), opt.get("cz", 0.0))
	_aim(at + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * opt.get("dist", 15.0), at)
	for i in 6:
		await get_tree().process_frame


func piece(opt: Dictionary) -> void:
	## Une pièce de la maison ou un lieu public : {"lieu": "boutique", "hour": 10, "pos": [x, z]}
	cam = Camera3D.new()
	cam.fov = opt.get("fov", 42)
	add_child(cam)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var day := DayCycle.new()
	add_child(day)
	day.apply(opt.get("hour", 10.0))
	day.indoor = true
	if opt.has("niveau"):
		Jeu.state.world.maison.niveau = int(opt.niveau)
		for k in Plans.PIECES:
			Plans.open_piece(k)
	var av := Avatar.new()
	add_child(av)
	var p: Array = opt.get("pos", [-0.1, 0.5])
	av.position = Interieur.ORIGIN + Vector3(p[0], opt.get("y", 0.0), p[1])
	av.rotation_degrees.y = opt.get("yaw", 20.0)
	av.play_loop(opt.get("anim", "idle"), 0.0)
	var r := Interieur.new()
	add_child(r)
	r.build(opt.get("lieu", "maison:salon"), av)
	r.apply(day.night, day.sky_color)
	if r.plan.has("tenancier"):
		for id in Db.habitants:
			if Db.habitants[id].get("lieu", "") == r.lieu:
				var h := HabitantRig.new()
				add_child(h)
				h.build(Db.habitants[id])
				h.position = Interieur.ORIGIN + Vector3(r.plan.tenancier[0], 0, r.plan.tenancier[1])
				h.rotation_degrees.y = r.plan.tenancier[2]
				h.play_loop("idle", 0.0)
	var k := pow(r.rz / 2.53, 0.75)
	var at := Interieur.ORIGIN + Vector3(opt.get("cx", 0.0), opt.get("cy", 0.95), opt.get("cz", -0.25 * k))
	var yaw := deg_to_rad(opt.get("cyaw", 0.0))
	var pitch := deg_to_rad(opt.get("cpitch", 26.0))
	_aim(at + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * float(opt.get("dist", 7.2 * k)), at)
	for i in 30:
		await get_tree().process_frame


func betes(opt: Dictionary) -> void:
	## Compagnons et bêtes de la ferme : {"liste": [["chiot", ["#e0a060", "#fff3e0", "#e05a4e"], pose, vitesse, angle], …], "pas": 0.6, "temps": 1.0}
	var list: Array = opt.liste
	var gap: float = opt.get("pas", 0.6)
	var cols := int(opt.get("colonnes", list.size()))
	for i in list.size():
		var l: Array = list[i]
		var b := Bete.make(l[0], l[1])
		add_child(b)
		@warning_ignore("integer_division")
		b.position = Vector3((i % cols - (cols - 1) * 0.5) * gap, 0, -(i / cols) * gap * 1.5)
		b.rotation_degrees.y = l[4] if l.size() > 4 else 25.0
		b.pose = int(l[2]) if l.size() > 2 else 0
		b.speed = float(l[3]) if l.size() > 3 else 0.0
		b.eating = l.size() > 5 and l[5] == "mange"
		if l.size() > 5 and l[5] == "tondu":
			b.wool = 0.0
		if l.size() > 5 and l[5] == "joie":
			b.hop(3)
		if l.size() > 6:
			Atifer.dress(b, l[6])
	var yaw := deg_to_rad(opt.get("cyaw", 0.0))
	var pitch := deg_to_rad(opt.get("cpitch", 12.0))
	var at := Vector3(0, opt.get("ty", 0.22), opt.get("cz", 0.0))
	_aim(at + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * opt.get("dist", 4.0), at)
	var t := 0.0
	while t < float(opt.get("temps", 1.2)):
		await get_tree().process_frame
		t += get_process_delta_time()


func modeles(opt: Dictionary) -> void:
	## Tous les modèles d'un fichier, en rangées : {"fichier": "fetes", "cols": 8, "gap": 1.6}
	var all := Modeles.all(opt.get("fichier", "fetes"))
	var names: Array = opt.get("noms", all.keys())
	var cols: int = opt.get("cols", 8)
	var gap: float = opt.get("gap", 1.6)
	var tints := [["#5E8FE0", "#FFFDF6", "#F6C64B"], ["#E0453F", "#F6C64B", "#FFFDF6"], ["#3FA66A", "#FFFDF6", "#E0453F"], ["#F7A8C0", "#FBE08A", "#8CCBF0"], ["#A8DDA0", "#FFFDF6", "#C9B2F2"], ["#8CCBF0", "#F7A8C0", "#FFFDF6"]]
	for k in names.size():
		var mi := MeshInstance3D.new()
		mi.mesh = all[names[k]]
		var t: Array = tints[k % tints.size()]
		for s_ in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s_)
			mi.set_surface_override_material(s_, Modeles.wing_material() if src and src.resource_name == "aile" else Modeles.objet({"teinte_a": Color(t[0]), "teinte_b": Color(t[1]), "teinte_c": Color(t[2]), "lueur_jour": 0.7}))
		var bb := mi.mesh.get_aabb()
		var s := minf(1.0, 1.25 / maxf(maxf(bb.size.x, bb.size.y), 0.01)) * (2.6 if bb.size.length() < 0.7 else 1.0)
		mi.scale = Vector3.ONE * s
		add_child(mi)
		mi.position = Vector3((k % cols - (cols - 1) * 0.5) * gap, -bb.position.y * s + 0.02, (k / cols) * gap * 1.5)
		mi.rotation_degrees.y = opt.get("yaw", 20.0)
	var rows := ceili(float(names.size()) / cols)
	_aim(Vector3(0, 7.5, rows * gap * 1.5 + 11.0), Vector3(0, 0.4, (rows - 1) * gap * 0.75))


func ombres(opt: Dictionary) -> void:
	## Les pièces de la grande cage, avec leur vraie matière : {"noms": ["goutte", …], "gap": 1.2, "ty": 0.5, "dist": 8}
	RenderingServer.global_shader_parameter_set("amb_sky", Color("#8d86d8"))
	RenderingServer.global_shader_parameter_set("amb_ground", Color("#4a3f86"))
	var names: Array = opt.get("noms", ["goutte", "chauve", "piquante", "dodue", "roi"])
	for k in names.size():
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh("cage", names[k])
		for i in mi.mesh.get_surface_count():
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/ombre.gdshader") if mi.mesh.surface_get_material(i).resource_name == "ombre" else preload("res://shaders/neon.gdshader")
			m.set_shader_parameter("lueur_jour", 1.0)
			mi.set_surface_override_material(i, m)
		mi.position = Vector3((k - (names.size() - 1) * 0.5) * float(opt.get("gap", 1.6)), 0.5 if names[k] in ["chauve", "piquante", "aile"] else 0.0, 0)
		mi.rotation_degrees.y = opt.get("tourne", 0.0)
		add_child(mi)
	var at := Vector3(0, opt.get("ty", 0.8), 0)
	_aim(at + Vector3(sin(deg_to_rad(opt.get("cyaw", 14.0))), 0.22, cos(deg_to_rad(opt.get("cyaw", 14.0)))) * opt.get("dist", 13.0), at)
	for i in 6:
		await get_tree().process_frame
