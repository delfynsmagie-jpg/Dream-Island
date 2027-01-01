extends Node3D
## Photographie chaque objet et chaque option d'apparence pour fabriquer les vignettes de l'interface.
## godot --path . res://tools/dev/vignettes.tscn -- [objets,tenue,visages,meubles] [filtre]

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
	var a := OS.get_cmdline_user_args()
	var what: PackedStringArray = (a[0] if a.size() > 0 else "objets,tenue,visages,meubles").split(",")
	var only: String = a[1] if a.size() > 1 and a[1] != "neuf" else ""
	if "objets" in what:
		await _items(only)
	if "tenue" in what:
		await _wardrobe()
	if "visages" in what:
		await _faces(only)
	if "portraits" in what:
		await _portraits(only)
	if "meubles" in what:
		await _furniture(only)
	if "props" in what:
		await _props(only)
	if "batiments" in what:
		await _buildings(only)
	if "plants" in what:
		await _plants()
	if "vehicules" in what:
		await _vehicles(only)
	if "betes" in what:
		await _beasts(only)
	if "galerie" in what:
		await _gallery(only)
	if "cuisine" in what:
		await _pieces("maison_cuisine_folle", CuisineEnFolie.COULS.keys() + CuisineEnFolie.COULS.keys().map(func(k: String) -> String: return "coupe_" + k) + ["charbon", "assiette"], "cuisine")
	if "mystere" in what:
		await _pieces("maison_mystere", ChambreClose.SORTES, "mystere")
	if "fosse" in what:
		await _trench(only)
	print("VIGNETTES ", n)
	get_tree().quit()


const VUS_DE_HAUT := ["p_crabe", "p_ecrevisse", "p_homard", "p_sole", "p_raie", "p_axolotl", "p_pieuvre", "f_trilobite", "f_feuille_fossile", "f_poisson_fossile", "f_empreinte", "f_os_long"]


func _clear() -> void:
	for c in root.get_children():
		root.remove_child(c)
		c.queue_free()


var _plain := {}


func _studio(m: Material) -> void:
	## Lumière de studio : la même pour toutes les vignettes depuis le début, sans l'adoucissement du plein soleil en jeu.
	if not m is ShaderMaterial or not ["objet", "cloth", "dessin", "aile", "hair", "skin", "face"].any(func(n_: String) -> bool: return String(m.shader.resource_path).get_file().begins_with(n_)):
		return
	var from: Shader = m.shader
	if not _plain.has(from):
		var code := from.code
		for t in 4:
			for file: String in ["soft_light", "objet", "objet_lot", "efface", "dessin", "face"]:
				code = code.replace("#include \"res://shaders/%s.gdshaderinc\"" % file, FileAccess.get_file_as_string("res://shaders/%s.gdshaderinc" % file))
		var a := code.find("vec3 epaule(")
		var b := code.find("\n}\n", a)
		var sh := Shader.new()
		sh.code = code.substr(0, a) + "vec3 epaule(vec3 albedo, vec3 direct, bool directional) {\n\treturn direct;\n}\n" + code.substr(b + 3)
		_plain[from] = sh
	m.shader = _plain[from]


func _shoot(path: String, size: float, at: Vector3, dir: Vector3, out := 160) -> void:
	if "neuf" in OS.get_cmdline_user_args() and FileAccess.file_exists(path):
		return                           # on ne refait pas les vignettes déjà là
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		_studio(mi.material_override)
		for k in mi.get_surface_override_material_count():
			_studio(mi.get_surface_override_material(k))
	cam.size = size
	cam.look_at_from_position(at + dir.normalized() * 6.0, at)
	for i in 3:
		await get_tree().process_frame
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(out, out, Image.INTERPOLATE_LANCZOS)
	im.save_png(ProjectSettings.globalize_path(path) if path.begins_with("res://") else path)
	n += 1


func _items(only := "") -> void:
	for id in Db.items:
		var it: Dictionary = Db.items[id]
		if it.type == "meuble" or (only != "" and not String(id).contains(only) and it.type != only and it.glb != only):
			continue
		_clear()
		var mesh: Mesh = Modeles.item(id)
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
			mm.set_instance_custom_data(0, Color(it.get("couleur", {"tulipe": "#ff6f7d", "cosmos": "#ff9ccb", "jacinthe": "#8f8cf5", "marguerite": "#ffffff"}.get(id, "#ffffff"))))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/fleur.gdshader")
			mmi.material_override = m
			node = mmi
		else:
			var mi := Modeles.show(id)
			Modeles.wing_material().set_shader_parameter("ampleur", 0.0)
			mi.rotation_degrees = Vector3(12, 24, 0) if id != "coquillage_eventail" else Vector3(38, 10, 0)
			if it.type == "poisson":
				mi.rotation_degrees = Vector3(40, 28, 0) if String(id) in VUS_DE_HAUT else Vector3(8, -22, 0)
			elif it.type == "insecte":
				mi.rotation_degrees = Vector3(34, 34, 0) if it.vie in ["sol", "pluie"] else Vector3(56, 24, 0)
			elif it.type == "fossile":
				mi.rotation_degrees = Vector3(44, 24, 0) if String(id) in VUS_DE_HAUT else Vector3(10, 24, 0)
			node = mi
		root.add_child(node)
		var s := bb.size.length() * (0.94 if not it.mesh.begins_with("fleur_") else 0.98)
		# un objet penché vers l'appareil se cadre sur son vrai milieu, sinon la tête sort de l'image
		var mid: Vector3 = node.transform * bb.get_center() if it.type == "insecte" else bb.get_center()
		await _shoot("res://assets/icons/objets/%s.png" % id, s, mid, Vector3(0.15, 0.55, 1.0))


func _furniture(only: String) -> void:
	## Meubles et objets à poser : couleur d'origine, trois quarts, lumières allumées.
	for id in Db.items:
		var it: Dictionary = Db.items[id]
		if it.type != "meuble" or (only != "" and not String(id).contains(only) and it.cat != only and not String(it.glb).contains(only)):
			continue
		_clear()
		var mesh: Mesh = Modeles.item(id)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/objet.gdshader")
		var v: Array = it.var[0] if not it.var.is_empty() else ["#ffffff", "#ffffff", "#ffffff"]
		for k in 3:
			m.set_shader_parameter(["teinte_a", "teinte_b", "teinte_c"][k], Color(v[k]))
		m.set_shader_parameter("lueur_jour", 0.55 if it.has("lum") else 0.0)
		mi.material_override = m
		root.add_child(mi)
		if Potager.is_plot(id):
			# une parcelle se montre plantée
			Potager.dress(mi, id)
			var crops := ["salade", "carotte", "tomate", "fraise"]
			for k in Potager.size_of(id):
				var pl := MeshInstance3D.new()
				pl.mesh = Potager.mesh_of(crops[(k + k / int(it.parcelle.nx)) % 4], 1.0)
				pl.material_override = Modeles.objet({})
				pl.position = Potager.local_of(id, k) + Vector3(0, 0.04, 0)
				pl.scale = Vector3.ONE * 1.5
				mi.add_child(pl)
		if it.has("tourne"):
			var w := MeshInstance3D.new()
			w.mesh = Modeles.mesh(it.glb, it.tourne[0])
			w.material_override = m
			w.position = Vector3(it.tourne[1], it.tourne[2], it.tourne[3])
			w.rotation.z = 0.5
			root.add_child(w)
		var bb := mesh.get_aabb()
		for q: Array in it.get("magie", []):
			if q[0] == "bocal":
				var glass := Eclat.make("bocal", float(q[4]), Color(q[5]), Color(q[6]))
				glass.position = Vector3(q[1], q[2], q[3])
				root.add_child(glass)
				bb = bb.merge(AABB(glass.position - Vector3.ONE * float(q[4]), Vector3.ONE * 2.0 * float(q[4])))
		if it.has("dessin"):
			var art: String = Db.motifs.modeles[{"tapis_motif": 0, "tableau_motif": 6, "drapeau_motif": 1, "chevalet": 4}.get(id, 0)].d
			var q := Motifs.quad(id, 0, art)
			root.add_child(q)
			bb = bb.merge(q.transform * q.mesh.get_aabb())
		if it.has("tourne"):
			var half := Modeles.mesh(it.glb, it.tourne[0]).get_aabb().size.length() * 0.5
			bb = bb.merge(AABB(Vector3(it.tourne[1] - half * 0.9, it.tourne[2] - half * 0.9, it.tourne[3] - 0.1), Vector3(half * 1.8, half * 1.8, 0.2)) if id != "moulin" else AABB(Vector3(-0.72, 0.5, 0.4), Vector3(1.44, 1.44, 0.2)))
		var dir := Vector3(0.62, 0.52, 1.0)
		if it.lieu == "mur":
			dir = Vector3(0.22, 0.10, 1.0)
		elif it.get("plat", false):
			dir = Vector3(0.35, 1.1, 1.0)
		# cadrage : boîte englobante projetée sur l'écran
		var f := -dir.normalized()
		var r := f.cross(Vector3.UP).normalized()
		var u := r.cross(f)
		var lo := Vector2(INF, INF)
		var hi := -lo
		for k in 8:
			var c := bb.get_endpoint(k)
			var q := Vector2(c.dot(r), c.dot(u))
			lo = lo.min(q)
			hi = hi.max(q)
		var mid := (lo + hi) * 0.5
		var at := r * mid.x + u * mid.y
		await _shoot("res://assets/icons/objets/%s.png" % id, maxf(hi.x - lo.x, hi.y - lo.y) * 1.06, at, dir)


func _plants() -> void:
	## Planche de contrôle : chaque culture, jeune puis mûre, dans /tmp/plants.
	DirAccess.make_dir_recursive_absolute("/tmp/plants")
	for c: String in Db.cultures:
		for k: float in [0.5, 1.0]:
			_clear()
			for m: Mesh in [Potager.soil_mesh(), Potager.mesh_of(c, k)]:
				var mi := MeshInstance3D.new()
				mi.mesh = m
				mi.material_override = Potager.soil_material() if root.get_child_count() == 0 else Modeles.objet({})
				root.add_child(mi)
			await _shoot("/tmp/plants/%s_%d.png" % [c, int(k * 2)], 1.25, Vector3(0, 0.36, 0), Vector3(0.3, 0.62, 1.0), 200)


func _vehicles(only: String) -> void:
	## Chaque véhicule dans chaque couleur, pour la vitrine de Ventôse.
	for id: String in Db.vehicules:
		if only != "" and id != only:
			continue
		for c in Db.vehicules[id]["var"].size():
			_clear()
			var n := Vehicules.model(id, c)
			root.add_child(n)
			n.rotation.y = -0.95 if id != "roller" else -0.6
			var bb := AABB()
			for m: MeshInstance3D in n.get_children():
				var one: AABB = n.transform * m.transform * m.mesh.get_aabb()
				bb = one if bb.size == Vector3.ZERO else bb.merge(one)
			var wide := maxf(bb.size.x, bb.size.y) * 1.22
			if Db.vehicules[id].get("mer", false):
				# la boîte d'un long objet tourné est bien plus grande que lui : on mesure ses points
				var pts := (n.get_child(0) as MeshInstance3D).mesh.get_faces()
				var lo := 1e9
				var hi := -1e9
				for v in pts:
					var x := (n.transform * v).x
					lo = minf(lo, x)
					hi = maxf(hi, x)
				wide = (hi - lo) * 1.10
			elif Db.vehicules[id].get("air", false):
				wide = maxf(bb.size.x * 0.90, bb.size.y * 1.15)
			await _shoot("res://assets/icons/objets/veh_%s_%d.png" % [id, c], wide, bb.get_center(), Vector3(0.0, 0.42, 1.0), 176)


func _buildings(only: String) -> void:
	## Vignette de chaque bâtiment et de chaque pont, pour le mode construction.
	var pts: Dictionary = Db.points
	var list := []
	for b: String in Db.batiments:
		list.append(b)
	for b: String in list + Terrain.PONTS.keys():
		if only != "" and not b.contains(only):
			continue
		_clear()
		var bridge := Terrain.PONTS.has(b)
		var bb := AABB()
		var mat: ShaderMaterial
		if bridge:
			mat = Modeles.objet({"teinte_a": Color("#e58a72"), "teinte_b": Color("#b98a5e"), "teinte_c": Color("#ffe3a0"), "lueur_jour": 0.4})
		else:
			var c: Array = pts[b]["var"][0]
			mat = Modeles.objet({"teinte_a": Color(c[0]), "teinte_b": Color(c[1]), "teinte_c": Color(c[2]), "lueur_jour": 0.35})
		for m: String in ([b] if bridge else (["maison"] if b == "maison" else Modeles.all("bat_" + b))):
			if m.ends_with("_ombre"):
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = Modeles.mesh("terrain" if bridge else ("maison" if b == "maison" else "bat_" + b), m)
			mi.material_override = mat if m != "grotte_roche" else Batiments._cliff_rock()
			if m == "helice":
				mi.position = Vector3(0, pts.loisirs.helice[1], 0)
			elif m == "train":
				mi.position = Vector3(-1.0, 0, pts.gare.voie)
			root.add_child(mi)
			if m not in ["train"]:
				var one := mi.mesh.get_aabb()
				one.position += mi.position
				bb = one if bb.size == Vector3.ZERO else bb.merge(one)
		if not bridge and pts.get(b, {}).has("eau"):
			bb = bb.intersection(AABB(Vector3(-50, -0.8, -50), Vector3(100, 60, 100)))      # les pieux plongent : on ne montre que le dessus
		var dir := Vector3(0.42, 0.34, 1.0) if not bridge else Vector3(0.7, 0.62, 1.0)
		var f := -dir.normalized()
		var r := f.cross(Vector3.UP).normalized()
		var u := r.cross(f)
		var lo := Vector2(INF, INF)
		var hi := -lo
		for k in 8:
			var p := bb.get_endpoint(k)
			var q := Vector2(p.dot(r), p.dot(u))
			lo = lo.min(q)
			hi = hi.max(q)
		var mid := (lo + hi) * 0.5
		cam.far = 200.0
		cam.near = 0.1
		cam.size = maxf(hi.x - lo.x, hi.y - lo.y) * 0.96
		cam.look_at_from_position(r * mid.x + u * mid.y + dir.normalized() * 40.0, r * mid.x + u * mid.y)
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			_studio(mi.material_override)
		for i in 3:
			await get_tree().process_frame
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(176, 176, Image.INTERPOLATE_LANCZOS)
		im.save_png(ProjectSettings.globalize_path("res://assets/icons/objets/%s.png" % (b if bridge else "bat_" + b)))
		n += 1


func _props(only: String) -> void:
	## Aménagement des lieux publics, seulement pour le contrôle visuel : images dans /tmp/props.
	DirAccess.make_dir_recursive_absolute("/tmp/props")
	var all: Dictionary = Db.read_json("res://data/props.json").objets
	for id in all:
		if only != "" and not String(id).contains(only):
			continue
		_clear()
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh("props", id)
		mi.material_override = Modeles.objet({"teinte_a": Color("#e58a72"), "teinte_b": Color("#c79a6b"), "teinte_c": Color("#ffe3a0"), "lueur_jour": 0.4})
		root.add_child(mi)
		var bb := mi.mesh.get_aabb()
		await _shoot("/tmp/props/%s.png" % id, bb.size.length() * 0.92, bb.get_center(), Vector3(0.45, 0.42, 1.0))


func _pieces(file: String, names: Array, dir: String) -> void:
	## De petites images des pièces d'un jeu : les ingrédients de la cuisine, les choses à compter de la Chambre Close.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icons/" + dir))
	for id: String in names:
		_clear()
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh(file, id)
		mi.material_override = Modeles.objet({})
		root.add_child(mi)
		var bb := mi.mesh.get_aabb()
		await _shoot("res://assets/icons/%s/%s.png" % [dir, id], bb.size.length() * 0.90, bb.get_center(), Vector3(0.35, 0.55, 1.0))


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
	var only := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	for it in Db.wardrobe["items"]:
		# « genre » : seulement ce qui n'est que pour un homme ou que pour une femme
		if only == "genre" and not it.has("pour") or only not in ["", "genre"] and not Array(only.split(",")).any(func(w: String) -> bool: return String(it.id).contains(w)):
			continue
		av.look["corps"] = it.get("pour", "")
		if it.slot == "effet":
			continue                     # voir _gallery
		if it.slot == "coiffe":
			var l := Avatar.first_look(it.pour)
			l.merge({"hat": [], "hair_color": 1}, true)
			Avatar.don(l, it.id)
			var b := Avatar.new()
			b.look = l
			root.add_child(b)
			for c in b.skeleton.get_children():
				if c is MeshInstance3D:
					c.visible = false
			_still(b)
			await _shoot("res://assets/icons/tenue/%s.png" % it.id, 0.98 if it.pour == "f" else 0.86, Vector3(0, 0.80 if it.pour == "f" else 0.92, -0.10), Vector3(1.0 if it.pour == "h" else -0.55, 0.22, 0.62))
			b.free()
			continue
		for c in bodies.get_children():
			if c is MeshInstance3D:
				c.visible = false
		for c in av.head_pivot.get_children():
			c.visible = false
		var y := 0.0
		var s := 0.5
		var dir := Vector3(0.22, 0.10, 1.0)
		if frames.has(it.slot):
			if String(it.mesh).begins_with("dos_"):
				av._put_on_back(it, 0)
				for l in vp.get_children():
					if l is DirectionalLight3D:
						l.rotation_degrees.y = 208.0     # vu de dos : la lumière passe derrière aussi
				var wide: bool = it.mesh == "dos_ailes"
				var bb := AABB()
				for g: Node in [av._back] + av._back.find_children("*", "MeshInstance3D", true, false):
					if g is MeshInstance3D and g.mesh:
						var b2: AABB = g.global_transform * g.mesh.get_aabb()
						bb = b2 if bb.size == Vector3.ZERO else bb.merge(b2)
				# les ailes et les capes neuves débordent du cadre d'origine : on se règle sur leur vraie taille
				var big: bool = (it.get("nuee", false) or it.get("galerie", false)) and it.mesh != "dos_sac_coeur" and bb.size != Vector3.ZERO
				await _shoot("res://assets/icons/tenue/%s.png" % it.id, (0.70 if wide else 0.42) if not big else maxf(bb.size.x, bb.size.y) * 1.12, Vector3(0.0, 0.50 if wide else 0.47, 0) if not big else Vector3(bb.get_center().x, bb.get_center().y, 0), Vector3(-0.35, 0.18, -1.0))
				for l in vp.get_children():
					if l is DirectionalLight3D:
						l.rotation_degrees.y = 28.0
				av._back.visible = false
				continue
			var mi := av._garment(it.mesh)
			mi.visible = true
			mi.material_override = Avatar.cloth_material(it, 0)
			if it.id == Motifs.TEE:
				Motifs.wear(mi.material_override, {"motif": Db.motifs.modeles[0].d})
			s = frames[it.slot][0]
			y = frames[it.slot][1]
			if it.mesh == "top_robe":
				s = 0.52
				y = 0.40
			if it.mesh == "shoes_etoile":
				s = 0.31
				y = 0.10
			if it.mesh in ["top_pilote", "top_motard", "top_cristal_h", "top_phenix_h"]:
				s = 0.66
				y = 0.33
			if it.mesh in ["top_galaxie_f", "top_galaxie_h", "top_phenix_f", "top_cristal_f"]:
				s = 0.64
				y = 0.345
			if it.mesh in ["top_royal", "top_petales"]:
				s = 0.56
				y = 0.40
			if it.id == "combinaison":
				s = 0.66
				y = 0.33
			if it.slot == "bag":
				dir = Vector3(0.55, 0.2, -1.0) if it.mesh == "acc_sac_dos" and it.id not in ["sac_etoiles", "sac_coeurs"] else Vector3(0.8, 0.2, 1.0)
			if it.mesh in ["acc_cravate", "acc_papillon"]:
				s = 0.27 if it.mesh == "acc_cravate" else 0.15
				y = 0.462 if it.mesh == "acc_cravate" else 0.562
			if it.mesh == "top_veste":
				s = 0.48
				y = 0.415
			if it.slot == "shoes":
				dir = Vector3(0.65, 0.45, 1.0)
		elif String(it.mesh).begins_with("pads_"):
			av._put_pads(it, 0)
			await _shoot("res://assets/icons/tenue/%s.png" % it.id, 0.25, Vector3(0.0, 0.165, 0.04), Vector3(0.45, 0.25, 1.0))
			for p in av._pads:
				p.visible = false
			continue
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
			if it.mesh == "acc_monocle":
				at.z = 0.16
			av._glass_hat(it.get("verre", []))
			if it.slot == "jewel":
				if it.mesh == "acc_oreilles_elfe":
					at = Vector3(0.295, y, -0.02)
					s = 0.27
					dir = Vector3(0.25, 0.12, 1.0)
				elif it.mesh == "acc_cache_oreilles":
					at = Vector3(0.28, y + 0.004, -0.004)
					s = 0.20
					dir = Vector3(1.0, 0.12, 0.45)
				else:
					# une seule oreille, vue de côté
					at = Vector3(0.25, y, bb.get_center().z)
					s = maxf(maxf(bb.size.y, bb.size.z) * 1.30, 0.085)
					dir = Vector3(1.0, 0.1, 0.35 if s < 0.15 else 0.75)
			await _shoot("res://assets/icons/tenue/%s.png" % it.id, s, at, dir)
			mi.visible = false
			continue
		await _shoot("res://assets/icons/tenue/%s.png" % it.id, s, Vector3(0.0, y, 0), dir)
	_clear()


func _faces(only := "") -> void:
	## « cheveux » : seulement les coiffures. « corps » : le choix homme ou femme, et les barbes.
	if only in ["", "corps"]:
		await _bodies()
		if only == "corps":
			return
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
		# chaque coiffure remplit sa case : le cadre suit la tête et ses cheveux
		var dir := Vector3(0.42, 0.14, 1.0).normalized()
		var side := Vector3.UP.cross(dir).normalized()
		var up := dir.cross(side)
		var lo := Vector2(INF, INF)
		var hi := -lo
		for m: MeshInstance3D in av.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree() or m.mesh == null:
				continue
			for surf in m.mesh.get_surface_count():
				for v: Vector3 in m.mesh.surface_get_arrays(surf)[Mesh.ARRAY_VERTEX]:
					var p := m.global_transform * v
					var q := Vector2(p.dot(side), p.dot(up))
					lo = lo.min(q)
					hi = hi.max(q)
		var c := (lo + hi) * 0.5
		await _shoot("res://assets/icons/tenue/hair_%s.png" % Db.wardrobe.hair[i].id, maxf(hi.x - lo.x, hi.y - lo.y) * 1.05, side * c.x + up * c.y, dir, 192)
	if only == "cheveux":
		return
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


func _bodies() -> void:
	for c: String in Avatar.CORPS:
		_clear()
		var l := Avatar.first_look(c)
		l.merge({"h": {"hat": [], "top": ["chemise", 1], "bottom": ["jean", 1], "shoes": ["baskets", 3], "hair_color": 1, "skin": 1, "eye_color": 5},
			"f": {"hat": [], "top": ["robe", 0], "shoes": ["ballerines", 0], "hair_color": 3, "skin": 1, "eye_color": 3}}[c], true)
		var av := Avatar.new()
		av.look = l
		root.add_child(av)
		_still(av)
		await _shoot("res://assets/icons/tenue/corps_%s.png" % c, 1.16, Vector3(0, 0.535, 0), Vector3(0.10 if c == "h" else -0.10, 0.06, 1.0), 320)
	for i in Db.wardrobe.beards.size():
		_clear()
		var l := Avatar.first_look("h")
		l.merge({"hat": [], "hair_color": 1, "skin": 1, "barbe": i, "top": [], "bottom": [], "shoes": []}, true)
		var av := Avatar.new()
		av.look = l
		root.add_child(av)
		for c in av.skeleton.get_children():
			if c is MeshInstance3D:
				c.visible = false
		_still(av)
		await _shoot("res://assets/icons/tenue/barbe_%s.png" % Db.wardrobe.beards[i].id, 0.34, Vector3(0, 0.735, 0), Vector3(0, 0, 1.0), 128)
	_clear()


func _still(av: Avatar) -> void:
	av._blink_in = 99.0
	av._animate_face(5.0)
	av._blink_in = 99.0


func _portraits(only: String) -> void:
	## Médaillon de chaque habitant (carte, courrier, missions, niveaux).
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icons/portraits"))
	for who: String in Db.habitants:
		if only != "" and who != only:
			continue
		_clear()
		var r := HabitantRig.new()
		root.add_child(r)
		r.build(Db.habitants[who])
		r.set_expression("content")
		r.anim.seek(0.0, true)
		r.anim.pause()
		for i in 2:
			await get_tree().process_frame
		r.set_process(false)
		r._blink_in = 99.0
		r._animate_face(5.0)
		# cadrage sur la tête : l'os « Head » et ce qui dépasse au-dessus
		var h: Vector3 = r.head_pivot.global_position
		await _shoot("res://assets/icons/portraits/%s.png" % who, 0.86 * r.scale.y, h + Vector3(0, 0.235 * r.scale.y, 0), Vector3(0.16, 0.05, 1.0), 192)


func _gallery(only: String) -> void:
	## Un article de la Galerie sur son socle, devant la nuit de velours : une image entière, aux coins ronds.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icons/galerie"))
	const W := 219
	const H := 150
	for e: Node in vp.get_children():
		if e is DirectionalLight3D:
			e.light_energy = 1.05
	var env: Environment = (vp.get_children().filter(func(c: Node) -> bool: return c is WorldEnvironment)[0] as WorldEnvironment).environment
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e9e2ff")
	env.ambient_light_energy = 0.66
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 28.0
	Eclat.thin = 1.0
	for a: Dictionary in Galerie.all() + Galerie._men.filter(func(m: Dictionary) -> bool: return m.has("homme")):
		if only != "" and not String(a.get("image", a.id)).contains(only):
			continue
		Jeu.state.look["corps"] = "h" if a.has("image") else ""
		_clear()
		vp.size = Vector2i(W, H) * 3
		vp.transparent_bg = false
		var hue := Color(Galerie.rarity(a.id)[1])
		var back := Etalage.backdrop(cam, hue, float(W) / H)
		var s := Etalage.whole(a, {"skin": 2, "hair": 25 if a.has("image") else 3, "hair_color": 1, "eye_color": 3} if a.has("tenue") else {})
		s["marche"] = false
		root.add_child(s.n)
		if s.has("avatar"):
			(s.avatar as Avatar).apply_look((s.avatar as Avatar).look)
			(s.avatar as Avatar).set_expression("content")
			(s.avatar as Avatar).play_loop("idle", 0.0)
		if s.has("bete"):
			(s.bete as Bete).set_process(false)
			(s.bete as Bete)._t = 1.0
			(s.bete as Bete)._move(0.0)
		(s.n as Node3D).rotation.y = Etalage.facing(a) + (0.25 if a.has("piecettes") or a.has("objet") else 0.0)
		root.add_child(Etalage.podium(float(s.w), hue))
		Etalage.frame(s, a, cam, true)
		if Etalage.walks(a) and s.has("avatar"):
			# on marche vers l'appareil : ce que l'on sème se voit derrière
			(s.avatar as Avatar).play_loop("walk", 0.0)
			for k in 26:
				(s.n as Node3D).position = Vector3(-1.05 + 0.042 * k, 0, -1.25 + 0.05 * k)
				await get_tree().process_frame
			(s.n as Node3D).position = Vector3.ZERO
			(s.n as Node3D).rotation.y = 0.65
		else:
			await get_tree().create_timer(1.3).timeout
		for k in 3:
			await get_tree().process_frame
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(W, H, Image.INTERPOLATE_LANCZOS)
		for y in H:
			for x in W:
				var p := (Vector2(x + 0.5, y + 0.5) - Vector2(W, H) * 0.5).abs() - Vector2(W, H) * 0.5 + Vector2.ONE * 30.0
				var d := p.max(Vector2.ZERO).length() + minf(maxf(p.x, p.y), 0.0) - 30.0
				if d > -0.5:
					var c := im.get_pixel(x, y)
					c.a = clampf(0.5 - d, 0.0, 1.0)
					im.set_pixel(x, y, c)
		im.save_png(ProjectSettings.globalize_path("res://assets/icons/galerie/%s.png" % a.get("image", a.id)))
		n += 1
		back.free()
	# au dressing, un effet se montre par le milieu de la même image
	for a: Dictionary in Galerie.shelf("speciaux"):
		if not a.has("tenue") or only != "" and not String(a.id).contains(only):
			continue
		var im := Image.load_from_file(ProjectSettings.globalize_path("res://assets/icons/galerie/%s.png" % a.id)).get_region(Rect2i((W - H) / 2, 0, H, H))
		im.resize(160, 160, Image.INTERPOLATE_LANCZOS)
		for y in 160:
			for x in 160:
				var p := (Vector2(x + 0.5, y + 0.5) - Vector2.ONE * 80.0).abs() - Vector2.ONE * 44.0
				var d := p.max(Vector2.ZERO).length() + minf(maxf(p.x, p.y), 0.0) - 36.0
				var c := im.get_pixel(x, y)
				c.a = clampf(0.5 - d, 0.0, 1.0)
				im.set_pixel(x, y, c)
		im.save_png(ProjectSettings.globalize_path("res://assets/icons/tenue/%s.png" % a.tenue[0]))
		n += 1


func _beasts(only := "") -> void:
	## Compagnons (dans leurs couleurs habituelles) et bêtes de la ferme (une vignette par robe).
	var list := []
	for k: String in Db.betes.especes:
		var r: Array = Db.betes.especes[k].robe
		list.append([k, k, Compagnons.colors_of({"p": r[0], "v": r[1], "c": r[2]})])
	for k: String in ["poule", "mouton"]:
		for i in Db.betes.ferme[k].robes.size():
			list.append(["%s_%d" % [k, i], k, Ferme.colors_of({"e": k, "c": i})])
	list.append(["poussin", "poussin", Ferme.colors_of({"e": "poussin"})])
	list.append(["agneau", "mouton", Ferme.colors_of({"e": "mouton", "c": 0})])
	list.append(["poulain", "poulain", Ecurie.coat(0).slice(0, 2) + [""]])
	list.append(["poney", "poney", Ecurie.coat(0)])
	for k: String in ["dragonnet", "dragon_feu"]:
		var r: Array = Db.betes.especes[k].robe
		list.append([k + "_grand", k + "_grand", Compagnons.colors_of({"p": r[0], "v": r[1], "c": r[2]})])
	for k: String in Reserve.ESPECES:
		if not Db.betes.especes.has(k):
			list.append([k, k, Reserve.colors_of(k)])
	for l: Array in list:
		if only != "" and not String(l[0]).contains(only) and not (only == "galerie" and Db.betes.especes.get(l[0], {}).has("galerie")):
			continue
		_clear()
		var b := Bete.make(l[1], l[2])
		root.add_child(b)
		b.rotation_degrees.y = 32.0
		b.set_process(false)
		b.wool = 0.3 if l[0] == "agneau" else 1.0
		b._t = 1.0
		b._move(0.0)
		if b.magic:
			b.magic.visible = false          # une lumière qui s'ajoute n'a pas de contour : sur un fond vide, elle ferait des carrés noirs
		var h: float = b.infos.h
		var mid := h * 0.5
		var s := maxf(h, float(b.infos.long)) * 1.22
		if b.infos.has("nage") and Db.betes.especes.get(l[1], {}).has("galerie"):
			mid = float(b.infos.hb) - (0.07 if l[1] == "meduse" else 0.0)
			s = maxf(float(b.infos.long) * 1.12, 0.52 if l[1] == "meduse" else 0.44)
		await _shoot("res://assets/icons/objets/bete_%s.png" % l[0], s, Vector3(0, mid, 0), Vector3(0, 0.26, 1))
	await _atifer(only)
	_clear()
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("compagnie", "abeille")
	m.material_override = Modeles.objet()
	m.rotation_degrees.y = 34.0
	root.add_child(m)
	await _shoot("res://assets/icons/objets/bete_abeille.png", 0.135, Vector3(0, 0.008, 0.006), Vector3(0, 0.30, 1))


func _atifer(only := "") -> void:
	## Chapeaux seuls, capes sur le dos d'un chiot tout blanc.
	for id: String in Atifer.TOUS:
		if only != "" and not ("atifer_" + id).contains(only):
			continue
		_clear()
		if not Atifer.is_cape(id):
			var m := MeshInstance3D.new()
			m.mesh = Modeles.mesh("atifer", id)
			m.material_override = Modeles.objet({"lueur_jour": 0.35})
			m.rotation_degrees.y = 20.0
			root.add_child(m)
			var box := m.mesh.get_aabb()
			await _shoot("res://assets/icons/objets/atifer_%s.png" % id, maxf(maxf(box.size.x, box.size.z), box.size.y) * 1.24, Vector3(0, box.get_center().y, 0), Vector3(0, 0.34, 1))
			continue
		var b := Bete.make("chiot", ["#FFF6EA", "#FFFFFF", ""])
		Atifer.dress(b, ["", id])
		root.add_child(b)
		b.rotation_degrees.y = 128.0
		b.set_process(false)
		b._t = 1.0
		b._move(0.0)
		await _shoot("res://assets/icons/objets/atifer_%s.png" % id, float(b.infos.h) * 1.16, Vector3(0, float(b.infos.h) * 0.50, 0), Vector3(0, 0.55, 1))


func _trench(only := "") -> void:
	## Les bêtes de la grande fosse, pour le carnet des abysses.
	for e: String in LieuFosse.CORPS:
		if only != "" and not e.contains(only):
			continue
		_clear()
		var c: Array = LieuFosse.CORPS[e]
		var mesh := Modeles.mesh(c[0], c[1])
		var m := Modeles.objet({"lueur_jour": 0.55})
		var spots := [Vector3.ZERO]
		if e == "lanternes_nuee":
			spots = [Vector3(0, 0, 0), Vector3(0.42, 0.26, -0.2), Vector3(-0.40, 0.22, 0.1), Vector3(0.30, -0.28, 0.1), Vector3(-0.34, -0.24, -0.2)]
			m.set_shader_parameter("teinte_a", Color("#9af0ff"))
		var bb := AABB()
		for k in spots.size():
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = m
			mi.position = spots[k]
			root.add_child(mi)
			bb = mi.transform * mesh.get_aabb() if k == 0 else bb.merge(mi.transform * mesh.get_aabb())
		var dir: Vector3 = {"raie_lune": Vector3(0.6, 0.9, 0.6), "tortue_luth": Vector3(0.6, 0.6, 0.8), "meduse_reine": Vector3(1, 0.10, 0.15), "pieuvre_dumbo": Vector3(1, 0.15, 0.45), "crabe_geant": Vector3(1, 0.35, 0.35), "sourire": Vector3(1, 0.0, 0.05),
			"baudroie": Vector3(0.55, 0.1, 0.9), "nautile": Vector3(0.45, 0.1, 1.0), "requin_baleine": Vector3(0.7, 0.55, 0.7), "calmar_geant": Vector3(0.5, 0.35, 0.8), "cachalot": Vector3(0.75, 0.05, 0.75)}.get(e, Vector3(0.35, 0.15, 1.0))
		var f := -dir.normalized()
		var r := f.cross(Vector3.UP).normalized()
		var u := r.cross(f)
		var lo := Vector2(INF, INF)
		var hi := -lo
		for k in 8:
			var q := Vector2(bb.get_endpoint(k).dot(r), bb.get_endpoint(k).dot(u))
			lo = lo.min(q)
			hi = hi.max(q)
		var mid := (lo + hi) * 0.5
		cam.far = 60.0
		await _shoot("res://assets/icons/objets/fosse_%s.png" % e, maxf(hi.x - lo.x, hi.y - lo.y) * 1.02, r * mid.x + u * mid.y + f * (bb.get_center().dot(f) - 10.0), dir)
