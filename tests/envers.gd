extends RefCounted
## Ce que l'on voit par l'envers. Une surface à une seule face ne se dessine pas de dos : on voit au travers. Ici, chaque matière du jeu est
## remplacée le temps d'une photo : l'endroit est noir, l'envers porte le numéro de son modèle. Tout ce qui n'est pas noir est un trou que
## le joueur peut voir. tools/dev/envers_lit.py lit les photos.

const B := 16                        ## niveaux par couleur : 4096 numéros
const PLEIN := """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 marque = vec3(0.0);
void fragment() {
	ALBEDO = FRONT_FACING ? vec3(0.0) : marque;
	// deux faces dos à dos, au même endroit : l'endroit passe devant, comme dans le jeu (profondeur inversée : plus loin, plus petit)
	DEPTH = FRONT_FACING ? FRAGCOORD.z : FRAGCOORD.z * 0.997;
}"""
const RIEN := """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
void fragment() { discard; }"""

var main: Main
var out := ""
var names := {}                      ## modèle -> numéro, dans la série en cours
var series := []                     ## les séries déjà pleines : il n'y a que 4 095 numéros, et bien plus de modèles d'un monde à l'autre
var shots := {}                      ## photo -> [d'où elle est prise, vers où, sa série]
var cam: Camera3D
var _was := []
var _mats := {}
var _full := Shader.new()
var _none := ShaderMaterial.new()


func _init(m: Main, dir: String) -> void:
	main = m
	out = dir
	DirAccess.make_dir_recursive_absolute(out)
	_full.code = PLEIN
	var s := Shader.new()
	s.code = RIEN
	_none.shader = s


static func kind(m: Material) -> int:
	## 0 : une seule face, 1 : les deux, 2 : transparent ou lumineux.
	if m is BaseMaterial3D:
		if m.transparency not in [BaseMaterial3D.TRANSPARENCY_DISABLED, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR] or m.blend_mode != BaseMaterial3D.BLEND_MODE_MIX:
			return 2
		return 1 if m.cull_mode == BaseMaterial3D.CULL_DISABLED else (2 if m.cull_mode == BaseMaterial3D.CULL_FRONT else 0)
	if m is ShaderMaterial and m.shader:
		var c: String = m.shader.code
		if c.contains("blend_add") or c.contains("blend_mix") or c.contains("cull_front") or c.contains("depth_draw_never"):
			return 2
		return 1 if c.contains("cull_disabled") else 0
	return 0


func _mark(k: int, mesh: Mesh, n: Node) -> Material:
	if k == 2:
		return _none
	var key := ""
	if k == 0:
		var from := mesh.resource_path.get_file() if mesh.resource_path != "" else ""
		key = "%s|%s|%s" % [from, mesh.resource_name, String(main.get_path_to(n)).replace("@", "")]
		var short := ""
		for c in key:
			short += "" if c in "0123456789" and key.length() > 90 else c
		key = short
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _full
		if k == 0:
			var id := names.size() + 1
			names[key] = id
			var v := Vector3(id % B, (id / B) % B, (id / B / B) % B) / (B - 1)
			var c := Color(v.x, v.y, v.z).srgb_to_linear()
			m.set_shader_parameter("marque", Vector3(c.r, c.g, c.b))
		_mats[key] = m
	return _mats[key]


func on() -> void:
	main.get_tree().paused = true        # plus rien ne bouge, et personne ne cherche sa matière d'origine
	if names.size() > 0:
		series.append(names)
		names = {}
		_mats = {}
	for g: GeometryInstance3D in main.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree():
			continue
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = g.mesh
		elif g is MultiMeshInstance3D and g.multimesh:
			mesh = g.multimesh.mesh
		if mesh == null:
			_was.append([g, "visible", g.visible])
			g.visible = false
			continue
		_was.append([g, "material_override", g.material_override])
		if g.material_overlay:
			_was.append([g, "material_overlay", g.material_overlay])
			g.material_overlay = null
		if g.material_override:
			g.material_override = _mark(kind(g.material_override), mesh, g)
		elif g is MultiMeshInstance3D:
			g.material_override = _mark(kind(mesh.surface_get_material(0)) if mesh.get_surface_count() > 0 else 0, mesh, g)
		else:
			var mi := g as MeshInstance3D
			for s in mesh.get_surface_count():
				_was.append([mi, s, mi.get_surface_override_material(s)])
				mi.set_surface_override_material(s, _mark(kind(mi.get_active_material(s)), mesh, g))
	if cam == null:
		cam = Camera3D.new()
		cam.environment = Environment.new()
		cam.environment.background_mode = Environment.BG_COLOR
		cam.environment.background_color = Color.BLACK
		cam.environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		cam.fov = 52.0
		cam.near = 0.1
		cam.far = 260.0
		main.add_child(cam)
	cam.make_current()
	for l: CanvasLayer in main.get_tree().root.find_children("*", "CanvasLayer", true, false):
		_was.append([l, "visible", l.visible])
		l.visible = false
	for c: Control in main.get_tree().root.find_children("*", "Control", true, false):
		if c.visible and not c.get_parent() is Control and not c.get_parent() is CanvasLayer:
			_was.append([c, "visible", true])
			c.visible = false


func off() -> void:
	_was.reverse()
	for w: Array in _was:
		if not is_instance_valid(w[0]):
			continue
		if w[1] is int:
			(w[0] as MeshInstance3D).set_surface_override_material(w[1], w[2])
		else:
			w[0].set(w[1], w[2])
	_was.clear()
	main.cam.cam.make_current()
	main.get_tree().paused = false


func snap(n: String, from: Vector3, to: Vector3) -> void:
	cam.look_at_from_position(from, to)
	await main.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := main.get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_NEAREST)
	shots[n] = [from.x, from.y, from.z, to.x, to.y, to.z, series.size()]
	im.save_png("%s/%s.png" % [out, n])


func finish() -> void:
	var w := FileAccess.open(out + "/noms.json", FileAccess.WRITE)
	w.store_string(JSON.stringify({"noms": series + [names], "photos": shots}))
	w.close()
