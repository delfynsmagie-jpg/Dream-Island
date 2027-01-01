class_name Taches
extends Node3D
## Ombres douces au pied de chaque chose quand les vraies ombres sont coupées : rien ne flotte, même sur un petit téléphone.
## Ce qui ne bouge pas est dessiné dans une petite image que le sol consulte ; chaque personnage a sa propre tache.

const PX := 4.0                      ## points de l'image par mètre
var _span := 160.0                   ## côté du terrain, en mètres
const BORD := 0.42                   ## largeur du fondu, en mètres
const FORCE := 1.0

var main: Main
var on := false

var _im: Image
var _tex: ImageTexture
var _seen := -1                      ## version des obstacles déjà dessinée
var _wait := 0.0
var _stamps := {}                    ## forme -> petite image prête à poser
var _mm: MultiMesh


func setup(m: Main) -> void:
	main = m
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(1.15, 1.15)
	q.orientation = PlaneMesh.FACE_Y
	_mm.mesh = q
	_mm.instance_count = 32
	_mm.visible_instance_count = 0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.40, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = t
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = -2
	var node := MultiMeshInstance3D.new()
	node.multimesh = _mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-800, -20, -800), Vector3(1600, 60, 1600))
	add_child(node)
	visible = false


func turn(yes: bool) -> void:
	## Les vraies ombres prennent ou rendent leur place.
	on = yes
	visible = yes
	_seen = -1
	main.world.sol_mat.set_shader_parameter("taches_force", FORCE if yes else 0.0)
	if not yes:
		_im = null
		_tex = null
		_stamps.clear()
		main.world.sol_mat.set_shader_parameter("taches", null)


func _process(delta: float) -> void:
	if not on:
		return
	_people()
	_wait -= delta
	if _wait <= 0.0 and main.walk.version != _seen and not main.inside:
		_wait = 0.4
		_seen = main.walk.version
		draw_ground()


# --- ce qui ne bouge pas ------------------------------------------------------------------------------

func draw_ground() -> void:
	_span = main.data.size
	var n := int(_span * PX)
	if _im != null and _im.get_width() != n:
		_im = null                       # une autre île, plus grande ou plus petite
		_tex = null
	if _im == null:
		_im = Image.create(n, n, false, Image.FORMAT_LA8)
	_im.fill(Color.WHITE)
	for c: Vector3 in main.walk._circles:
		if c.z > 0.0:
			_stamp(Vector2(c.x, c.y), Vector2(c.z, c.z), 0.0, true, 0.62)
	for b: Dictionary in main.walk._boxes:
		if float(b.hw) > 0.0:
			_stamp(b.c, Vector2(b.hw, b.hd), b.rot, false, 0.62)
	# la couronne des arbres et la masse des buissons débordent largement du tronc
	for t: Dictionary in Jeu.monde.arbres.values():
		_stamp(Vector2(t.x, t.z), Vector2.ONE * (0.7 if t.t == "palmier" else 1.0) * float(t.s), 0.0, true, 0.46, 1.1)
	if _tex == null:
		_tex = ImageTexture.create_from_image(_im)
		main.world.sol_mat.set_shader_parameter("taches", _tex)
	else:
		_tex.update(_im)


func _stamp(at: Vector2, half: Vector2, rot: float, disc: bool, dark: float, fade := BORD) -> void:
	var h := half.snapped(Vector2(0.1, 0.1)).max(Vector2(0.1, 0.1))
	var a := 0.0 if disc else snappedf(wrapf(rot, 0.0, PI), PI / 24.0)
	var key := "%s|%s|%.2f|%.2f" % ["o" if disc else "b", h, a, dark]
	var s: Image = _stamps.get(key)
	if s == null:
		s = _make(h, a, disc, dark, fade)
		_stamps[key] = s
	var p := (at + Vector2.ONE * _span * 0.5) * PX - Vector2(s.get_size()) * 0.5
	_im.blend_rect(s, Rect2i(Vector2i.ZERO, s.get_size()), Vector2i(p.round()))


static func _make(h: Vector2, a: float, disc: bool, dark: float, fade: float) -> Image:
	## Rond ou rectangle tourné, noir au milieu et fondu sur les bords.
	var r := (h.x if disc else h.length()) + fade
	var n := maxi(2, ceili(r * 2.0 * PX))
	var im := Image.create(n, n, false, Image.FORMAT_LA8)
	for y in n:
		for x in n:
			var p := (Vector2(x + 0.5, y + 0.5) - Vector2.ONE * n * 0.5) / PX
			var d := 0.0
			if disc:
				d = p.length() - h.x
			else:
				var l := p.rotated(a).abs() - h
				d = l.max(Vector2.ZERO).length() + minf(maxf(l.x, l.y), 0.0)
			var k := dark * smoothstep(fade, -0.12, d)
			if minf(h.x, h.y) > 1.3:
				k *= lerpf(0.25, 1.0, smoothstep(-1.5, -0.3, d))      # sous une maison qui s'efface, l'herbe reste claire
			im.set_pixel(x, y, Color(0, 0, 0, k))
	return im


# --- les personnages --------------------------------------------------------------------------------------

func _people() -> void:
	var list: Array = [main.player]
	list.append_array(main._crowd())
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	var n := 0
	for who: Node3D in list:
		if n >= _mm.instance_count or not who.is_visible_in_tree() or who.get("aside") == true:
			continue
		var p := who.global_position
		if p.distance_squared_to(eye) > 1600.0:
			continue
		var y := 0.0
		var up := Vector3.UP
		if not main.inside:
			y = main.walk.height(p.x, p.z)
			if y < 0.02 and main.walk.floor_at(p.x, p.z) < -50.0:
				continue                     # les pieds dans l'eau
			if main.walk.floor_at(p.x, p.z) < -50.0:
				up = main.walk.data.normal(p.x, p.z)
		var high := clampf((p.y - y) / 1.6, 0.0, 1.0)
		var b := Basis(Quaternion(Vector3.UP, up)).scaled(Vector3.ONE * lerpf(1.0, 0.6, high))
		_mm.set_instance_transform(n, Transform3D(b, Vector3(p.x, y, p.z) + up * 0.035))
		_mm.set_instance_color(n, Color(0.07, 0.07, 0.20, 0.60 * (1.0 - high * 0.7)))
		_mm.set_instance_custom_data(n, Color.WHITE)
		n += 1
	_mm.visible_instance_count = n
