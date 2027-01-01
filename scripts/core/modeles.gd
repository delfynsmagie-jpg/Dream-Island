class_name Modeles
extends RefCounted
## Modèles 3D partagés : chaque fichier n'est ouvert qu'une fois, ses maillages sont rangés par nom.

static var _files := {}


static func path(file: String) -> String:
	return "res://assets/models/%s.glb" % file


static func all(file: String) -> Dictionary:
	if not _files.has(file):
		_keep(file, load(path(file)))
	return _files[file]


static func _keep(file: String, scene: PackedScene) -> void:
	var d := {}
	var inst: Node = scene.instantiate()
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		d[String(m.name)] = m.mesh
	inst.free()
	_files[file] = d


# --- au lancement : sur les autres cœurs ---------------------------------------------------------------------------------------

static func needed(w: Dictionary) -> Array:
	## Fichiers que cette île va demander tout de suite : on les ouvre d'avance, pendant que l'écran de chargement s'anime.
	var out := {}
	for f: String in ["arbres", "plantes", "fleurs", "decors", "creuse", "collection", "cultures", "vehicules", "mer", "conduite", "pieces", "props", "interieur", "maison", "maison_plus"]:
		out[f] = true
	for o: Dictionary in w.get("batiments", {}).values():
		out["bat_" + String(o.b)] = true
	var lists: Array = [w.get("poses", {})]
	lists.append(w.get("maison", {}).get("pieces", {}).get("salon", {}).get("poses", {}))
	for l: Dictionary in lists:
		for o: Dictionary in l.values():
			if Db.items.has(o.i) and Db.items[o.i].has("glb"):
				out[Db.items[o.i].glb] = true
	return out.keys().filter(func(f: String) -> bool: return not _files.has(f) and ResourceLoader.exists(path(f)))


static func fetch(files: Array, more: Array, told: Callable) -> void:
	## Ouvre ces modèles, et d'autres ressources, sur les autres cœurs. « told » reçoit l'avancée, de 0 à 1.
	var todo := {}
	for f: String in files:
		todo[path(f)] = f
	for p: String in more:
		if ResourceLoader.exists(p):
			todo[p] = ""
	var all_ := maxi(1, todo.size())
	for p: String in todo.keys():
		if ResourceLoader.load_threaded_request(p) != OK:
			todo.erase(p)                    # il s'ouvrira plus tard, à l'ancienne
	while not todo.is_empty():
		await Souffle.wait()
		for p: String in todo.keys():
			var st := ResourceLoader.load_threaded_get_status(p)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				var r := ResourceLoader.load_threaded_get(p)
				if todo[p] != "":
					_keep(todo[p], r)
				else:
					_others[p] = r           # gardée jusqu'à ce qu'on la demande
			todo.erase(p)
			if told.is_valid():
				told.call(1.0 - float(todo.size()) / all_)
			if Souffle.due():
				await Souffle.wait()


static var _others := {}


static func done_fetching() -> void:
	_others.clear()


static func mesh(file: String, n: String) -> Mesh:
	return all(file).get(n)


static func item(id: String) -> Mesh:
	## Maillage d'un objet du catalogue (sac, meuble, plante…).
	var it: Dictionary = Db.items.get(id, {})
	return mesh(it.glb, it.mesh) if not it.is_empty() else null


static func show(id: String, mat: Material = null) -> MeshInstance3D:
	## Nœud prêt à afficher : matière d'objet partout, ailes battantes pour les insectes.
	var mi := MeshInstance3D.new()
	mi.mesh = item(id)
	var m: Material = mat if mat else tinted(id, 0)
	for s in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(s)
		mi.set_surface_override_material(s, wing_material() if src and src.resource_name == "aile" else m)
	if Db.items.get(id, {}).has("dessin"):
		mi.add_child(Motifs.quad(id, 0, Motifs.code_now()))
	elif Db.items.get(id, {}).has("photo"):
		mi.add_child(Cadres.quad(id, ""))
	return mi


static var _wing: ShaderMaterial


static func wing_material() -> ShaderMaterial:
	if _wing == null:
		_wing = ShaderMaterial.new()
		_wing.shader = preload("res://shaders/aile.gdshader")
	return _wing


static func loaded(file: String) -> bool:
	return _files.has(file)


static var _lid: ShaderMaterial

static func masque_eau() -> ShaderMaterial:
	## Ce couvercle ne se voit pas : il interdit seulement à l'eau de se dessiner derrière lui (le fond d'une coque reste sec).
	if _lid == null:
		_lid = ShaderMaterial.new()
		_lid.shader = preload("res://shaders/masque_eau.gdshader")
		_lid.render_priority = -8
	return _lid


static func objet(params := {}) -> ShaderMaterial:
	## Matière simple d'un objet, avec ses teintes.
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/objet.gdshader")
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


static func tinted(id: String, v: int, glow := 0.0) -> ShaderMaterial:
	## Matière d'un meuble dans la couleur choisie.
	var m := objet({"lueur_jour": glow})
	var c := colors(id, v)
	for k in 3:
		m.set_shader_parameter(["teinte_a", "teinte_b", "teinte_c"][k], c[k])
	return m


static func colors(id: String, v: int) -> Array[Color]:
	var list: Array = Db.items[id].get("var", [])
	if list.is_empty():
		return [Color.WHITE, Color.WHITE, Color.WHITE]
	var c: Array = list[posmod(v, list.size())]
	return [Color(c[0]), Color(c[1]), Color(c[2])]


static func tinted_building(b: String, v: int) -> ShaderMaterial:
	## Matière d'un petit bâtiment (tente, chantier) dans la couleur choisie.
	var list: Array = Db.points[b]["var"]
	var c: Array = list[posmod(v, list.size())]
	return objet({"teinte_a": Color(c[0]), "teinte_b": Color(c[1]), "teinte_c": Color(c[2]), "lueur": Color("#ffcf7a")})
