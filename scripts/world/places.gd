class_name Places
extends Node3D
## Lieux de l'île : maison-bonnet, camp d'Aubin, pont, ponton, belvédère, lampadaires, bancs.
## Chaque lieu pose son décor, ses obstacles et ses interactions.

var world: IslandWorld
var walk: WalkMap
var inter: Interactions
var meshes := {}
var night_lights: Array[OmniLight3D] = []
var lamp_mats: Array[ShaderMaterial] = []
var house_mat: ShaderMaterial
var viewer: Node3D                   ## le joueur : la maison s'efface quand elle le cache
var house_at := Vector3.ZERO
var _house_fade := 0.0
var flame: Node3D
var flame_light: OmniLight3D
var stone_mat: ShaderMaterial
var stone_light: OmniLight3D
var house_door := Vector2.ZERO
var house_facing := Vector2.ZERO
var smoke: CPUParticles3D

var _t := 0.0


func build(w: IslandWorld, wm: WalkMap, it: Interactions) -> void:
	world = w
	walk = wm
	inter = it
	for f in ["maison", "decors"]:
		var inst: Node = load("res://assets/models/%s.glb" % f).instantiate()
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			meshes[String(m.name)] = m.mesh
		inst.free()
	_nature_obstacles()
	_house()
	_camp()
	_crossings()
	_lookout()
	_street_furniture()


func put(mesh: String, p: Vector3, yaw := 0.0, mat: Material = null, s := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = mesh.capitalize().replace(" ", "")
	mi.mesh = meshes[mesh]
	mi.material_override = mat if mat else world.objet_mat
	mi.position = p
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	mi.layers = 1 | 2
	add_child(mi)
	return mi


func _objet(params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = IslandWorld.SH_OBJET
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _light(p: Vector3, col: Color, energy: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = col
	l.omni_range = r
	l.omni_attenuation = 1.2
	l.light_energy = 0.0
	l.set_meta("e", energy)
	l.visible = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 26.0
	l.distance_fade_length = 6.0
	add_child(l)
	night_lights.append(l)
	return l


func local2(origin: Vector2, yaw: float, x: float, z: float) -> Vector2:
	return origin + Vector2(x * cos(yaw) + z * sin(yaw), -x * sin(yaw) + z * cos(yaw))


func _nature_obstacles() -> void:
	var L := world.data.layout
	for t in L.arbres:
		walk.add_circle(t.x, t.z, (0.30 if t.t != "palmier" else 0.26) * t.s)
	for r in L.rochers:
		if world.data.height(r.x, r.z) > -0.5:
			walk.add_circle(r.x, r.z, 0.50 * r.s)
	for b in L.buissons:
		walk.add_circle(b.x, b.z, 0.50 * b.s)


func _house() -> void:
	var L: Dictionary = world.data.layout.maison
	var c := Vector2(L.x, L.z)
	var yaw := deg_to_rad(L.rot)
	var y := world.data.height(c.x, c.y)
	house_mat = _objet({"teinte_a": Color("#5f74d6"), "teinte_b": Color("#fff0da"), "teinte_c": Color("#4a9c95"), "lueur": Color("#ffcf7a"), "lueur_force": 1.0})
	house_mat.shader = preload("res://shaders/objet_traversant.gdshader")
	house_at = Vector3(c.x, y, c.y)
	var house := put("maison", Vector3(c.x, y, c.y), yaw, house_mat)
	house.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	put("maison_ombre", Vector3(c.x, y, c.y), yaw).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	walk.add_box(c.x, c.y, 2.38, 2.10, yaw)
	house_facing = Vector2(sin(yaw), cos(yaw))
	house_door = local2(c, yaw, 0.0, 3.05)
	var d := local2(c, yaw, 0.0, 2.3)
	inter.add(Interactable.make("porte", Vector3(d.x, y + 0.6, d.y), 1.5, "Entrer", "porte", {}, 2)).stand = house_door
	# points lumineux
	var pts: Dictionary = Db.read_json("res://data/maison_points.json")
	var ln: Array = pts.lanterne
	var lp := local2(c, yaw, ln[0], ln[2])
	_light(Vector3(lp.x, y + ln[1] - 0.1, lp.y), Color("#ffd27a"), 1.5, 6.5)
	var fp := local2(c, yaw, 0.6, 3.0)
	_light(Vector3(fp.x, y + 1.3, fp.y), Color("#ffc873"), 1.15, 4.8)
	# fumée de la cheminée
	var sm: Array = pts.fumee
	var sp := local2(c, yaw, sm[0], sm[2])
	smoke = CPUParticles3D.new()
	smoke.position = Vector3(sp.x, y + sm[1], sp.y)
	smoke.amount = 9
	smoke.lifetime = 4.5
	smoke.preprocess = 4.0
	smoke.local_coords = false
	smoke.direction = Vector3(0.2, 1, 0.05)
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.10, 0.05, 0.03)
	smoke.initial_velocity_min = 0.30
	smoke.initial_velocity_max = 0.45
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.2
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(1, 1.0))
	smoke.scale_amount_curve = cv
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	smoke.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	var sm_mat := StandardMaterial3D.new()
	sm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm_mat.albedo_texture = load("res://assets/textures/p_doux.png")
	sm_mat.vertex_color_use_as_albedo = true
	sm_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = sm_mat
	smoke.mesh = q
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)
	# boîte aux lettres
	var mb := local2(c, yaw, 2.35, 3.55)
	put("boite_lettres", world.ground_pos(mb.x, mb.y), yaw - 0.35, _objet({"teinte_a": Color("#f08a7a")}))
	walk.add_circle(mb.x, mb.y, 0.20)
	inter.add(Interactable.make("lettre", world.ground_pos(mb.x, mb.y), 1.15, "Courrier", "lettre", {}, 1))


func _camp() -> void:
	var L: Dictionary = world.data.layout.camp
	var c := Vector2(L.x, L.z)
	var tent := c + Vector2(2.9, -2.6)
	var ty := deg_to_rad(-48.0)
	put("tente", world.ground_pos(tent.x, tent.y), ty)
	walk.add_box(tent.x, tent.y, 1.42, 1.30, ty)
	var fire := world.ground_pos(c.x, c.y)
	put("feu", fire, 0.4)
	walk.add_circle(c.x, c.y, 0.52)
	flame = Node3D.new()
	flame.position = fire + Vector3(0, 0.05, 0)
	add_child(flame)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.vertex_color_use_as_albedo = true
	fm.disable_fog = true
	var fi := MeshInstance3D.new()
	fi.mesh = meshes["flamme"]
	fi.material_override = fm
	fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.add_child(fi)
	flame_light = _light(fire + Vector3(0, 0.75, 0), Color("#ff9d4d"), 1.9, 6.2)
	for a in [[-1.75, 0.5, 74.0], [0.6, 1.8, 198.0]]:
		var p := c + Vector2(a[0], a[1])
		var yw := deg_to_rad(a[2])
		put("rondin", world.ground_pos(p.x, p.y), yw)
		walk.add_box(p.x, p.y, 0.62, 0.17, yw)
		_seat(p, Vector2(c - p).normalized(), 0.105, "S'asseoir")
	var tl := c + Vector2(3.9, 1.9)
	put("telescope", world.ground_pos(tl.x, tl.y), deg_to_rad(100.0))
	walk.add_circle(tl.x, tl.y, 0.36)
	inter.add(Interactable.make("telescope", world.ground_pos(tl.x, tl.y), 1.25, "Observer", "oeil", {}, 1))
	var cr := tent + Vector2(-1.55, -1.15)
	put("caisse", world.ground_pos(cr.x, cr.y), 0.5)
	walk.add_box(cr.x, cr.y, 0.27, 0.27, 0.5)


func _crossings() -> void:
	var D := world.data
	var B: Dictionary = D.layout.pont
	var by := 1.24
	var yaw := deg_to_rad(B.rot)
	put("pont", Vector3(B.x, by, B.z), yaw)
	var arc := func(x: float, _z: float) -> float: return by + 0.42 * (1.0 - pow(2.0 * x / 6.6, 2.0))
	walk.add_floor(B.x, B.z, 3.35, 0.86, yaw, arc)
	for s in [-1, 1]:
		var p := local2(Vector2(B.x, B.z), yaw, 0.0, 0.93 * s)
		walk.add_box(p.x, p.y, 3.05, 0.07, yaw)
	var P: Dictionary = D.layout.ponton
	var py := 0.62
	var start := Vector2(P.x, 22.0)
	# le ponton part de la plage : on cherche où le sable descend sous le tablier
	while D.height(start.x, start.y) > py - 0.06 and start.y < 44.0:
		start.y += 0.25
	put("ponton", Vector3(start.x, py, start.y - 0.8), 0.0)
	walk.add_floor(start.x, start.y - 0.8 + 5.5, 1.02, 5.55, 0.0, func(_x: float, _z: float) -> float: return py)
	var crate := Vector2(start.x - 0.62, start.y - 0.8 + 7.6)
	walk.add_box(crate.x, crate.y, 0.27, 0.27, deg_to_rad(14.0))
	walk.add_circle(start.x - 0.66, start.y + 8.8, 0.18)
	var end := Vector3(start.x, py, start.y - 0.8 + 11.0)
	var boat := put("barque", Vector3(start.x + 2.05, 0.10, start.y + 6.6), deg_to_rad(6.0))
	boat.set_meta("base", boat.position)
	boat.name = "Barque"
	inter.add(Interactable.make("barque", Vector3(start.x + 1.0, py, start.y + 6.6), 1.35, "La barque", "ancre", {}, 0))
	var sit := Interactable.make("assise", end + Vector3(0, 0, -0.18), 0.95, "S'asseoir", "assis", {"face": Vector2(0, 1), "y": py - 0.262 + 0.262, "sol": true, "bord": true}, 0)
	inter.add(sit)


func _seat(p: Vector2, face: Vector2, lift: float, label: String) -> void:
	var g := world.ground_pos(p.x, p.y)
	inter.add(Interactable.make("assise", g, 1.15, label, "assis", {"face": face, "y": g.y + lift, "at": p, "sol": false}, 0))


func _lookout() -> void:
	var L: Dictionary = world.data.layout.belvedere
	stone_mat = _objet({"lueur": Color("#ffc95a"), "lueur_force": 1.0})
	put("pierre_aube", world.ground_pos(L.x, L.z), 0.3, stone_mat)
	walk.add_circle(L.x, L.z, 1.16)
	for i in 6:
		var a := i * PI / 3.0 + 0.4
		var p := local2(Vector2(L.x, L.z), 0.3, cos(a) * 1.72, sin(a) * 1.72)
		walk.add_circle(p.x, p.y, 0.16)
	inter.add(Interactable.make("pierre", world.ground_pos(L.x, L.z), 2.15, "Toucher l'étoile", "etoile", {}, 1))
	stone_light = _light(world.ground_pos(L.x, L.z) + Vector3(0, 1.3, 0), Color("#ffc9a0"), 2.0, 7.5)


func _street_furniture() -> void:
	var D := world.data
	var lamp := _objet({"lueur": Color("#ffe3a0"), "lueur_force": 1.0})
	lamp_mats.append(lamp)
	for a in [[-7.2, 3.9, 200.0], [3.6, 2.4, 170.0], [13.6, -0.6, 0.0], [-11.4, 13.0, 90.0], [-10.6, 27.0, 90.0], [-27.6, -9.0, 60.0]]:
		var g := world.ground_pos(a[0], a[1])
		var yw := deg_to_rad(a[2])
		put("lampadaire", g, yw, lamp)
		walk.add_circle(a[0], a[1], 0.13)
		var off := Vector3(cos(yw), 0, -sin(yw)) * 0.53
		_light(g + off + Vector3(0, 1.72, 0), Color("#ffe0a0"), 1.25, 5.6)
	for a in [[-1.4, 3.7, 186.0], [1.6, -5.4, 156.0], [-12.9, 25.0, 25.0], [-16.4, -31.4, 238.0]]:
		var p := Vector2(a[0], a[1])
		var yw := deg_to_rad(a[2])
		put("banc", world.ground_pos(p.x, p.y), yw)
		walk.add_box(p.x, p.y, 0.68, 0.20, yw)
		_seat(p, Vector2(sin(yw), cos(yw)), 0.035, "S'asseoir")
	var s := Vector2(-7.9, 4.9)
	put("panneau", world.ground_pos(s.x, s.y), deg_to_rad(20.0))
	walk.add_circle(s.x, s.y, 0.14)
	inter.add(Interactable.make("panneau", world.ground_pos(s.x, s.y), 1.1, "Lire", "lire", {}, 0))
	# petite clôture autour des fleurs de la maison
	for a in [[-19.6, 0.4, 100.0], [-19.4, -1.0, 96.0], [-18.7, 2.4, 40.0]]:
		if D.zone(a[0], a[1]) == IslandData.Zone.HERBE:
			var yw := deg_to_rad(a[2])
			put("cloture", world.ground_pos(a[0], a[1]), yw)
			walk.add_box(a[0], a[1], 0.66, 0.06, yw)


func set_stone_awake(on: bool) -> void:
	stone_mat.set_shader_parameter("lueur_jour", 0.75 if on else 0.0)
	stone_mat.set_shader_parameter("lueur_force", 0.85 if on else 0.35)
	stone_light.set_meta("e", 2.6 if on else 0.0)
	stone_light.set_meta("always", on)


static func house_hides(center: Vector3, eye: Vector3, who: Vector3) -> float:
	## 0 à 1 : la maison est-elle entre la caméra et le joueur ? (volume arrondi, toit compris)
	var size := Vector3(3.0, 3.6, 2.8)
	var a := (eye - center - Vector3(0, 2.2, 0)) / size
	var b := (who + Vector3(0, 0.7, 0) - center - Vector3(0, 2.2, 0)) / size
	var to := b - a
	# le dernier mètre avant le joueur ne compte pas : longer un mur ne le fait pas disparaître
	var stop := maxf(1.0 - 1.0 / maxf(eye.distance_to(who), 1.0), 0.0)
	var t := clampf(-a.dot(to) / maxf(to.length_squared(), 0.001), 0.0, stop)
	return smoothstep(1.0, 0.86, (a + to * t).length())


func _fade_house(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or viewer == null or house_mat == null:
		return
	var want := house_hides(house_at, cam.global_position, viewer.global_position) if viewer.visible else 0.0
	var v := move_toward(_house_fade, want, delta * 3.5)
	if v != _house_fade:
		_house_fade = v
		house_mat.set_shader_parameter("effacement", v)


func _process(delta: float) -> void:
	_fade_house(delta)
	_t += delta
	var n := world.day.night
	for l in night_lights:
		var k: float = maxf(n, 0.35 if l.get_meta("always", false) else 0.0)
		if l == flame_light:
			k = maxf(n, 0.25) * (0.88 + 0.12 * sin(_t * 11.0) + 0.06 * sin(_t * 23.0))
		l.visible = k > 0.03
		l.light_energy = float(l.get_meta("e")) * k
	if flame:
		flame.scale = Vector3(1.0 + sin(_t * 9.0) * 0.06, 1.0 + sin(_t * 12.7) * 0.10 + sin(_t * 7.3) * 0.06, 1.0 + cos(_t * 8.1) * 0.06)
		flame.rotation.y = _t * 1.7
	var boat := get_node_or_null("Barque")
	if boat:
		var b: Vector3 = boat.get_meta("base")
		boat.position = b + Vector3(0, sin(_t * 1.1) * 0.035, 0)
		boat.rotation = Vector3(sin(_t * 0.9) * 0.02, deg_to_rad(6.0), sin(_t * 1.3) * 0.03)
