class_name Modeles
extends RefCounted
## Modèles 3D partagés : chaque fichier n'est ouvert qu'une fois, ses maillages sont rangés par nom.

static var _files := {}


static func all(file: String) -> Dictionary:
	if not _files.has(file):
		var d := {}
		var inst: Node = (load("res://assets/models/%s.glb" % file) as PackedScene).instantiate()
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			d[String(m.name)] = m.mesh
		inst.free()
		_files[file] = d
	return _files[file]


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
	return mi


static var _wing: ShaderMaterial


static func wing_material() -> ShaderMaterial:
	if _wing == null:
		_wing = ShaderMaterial.new()
		_wing.shader = preload("res://shaders/aile.gdshader")
	return _wing


static func loaded(file: String) -> bool:
	return _files.has(file)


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
