class_name Room
extends Node3D
## Intérieur de la maison : pièce ronde, mobilier, lumière douce, lit, dressing et porte.

const ORIGIN := Vector3(600, 0, 0)

var walk := RoomWalk.new()
var inter := Interactions.new()
var door := Vector2.ZERO
var bed := Vector3.ZERO
var bed_side := Vector2.ZERO
var wardrobe_front := Vector2.ZERO
var wardrobe_pos := Vector3.ZERO
var fitting_spot := Vector2.ZERO     ## endroit dégagé où l'on se voit en entier pour s'habiller

var _meshes := {}
var _window_mat: ShaderMaterial
var _lamp_mat: ShaderMaterial
var _lamp: OmniLight3D
var _wall_mat: ShaderMaterial
var _floor_mat: ShaderMaterial


func build() -> void:
	position = ORIGIN
	var inst: Node = load("res://assets/models/interieur.glb").instantiate()
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		_meshes[String(m.name)] = m.mesh
	inst.free()
	walk.origin = Vector2(ORIGIN.x, ORIGIN.z)
	_wall_mat = _shader({"plancher": false, "couleur_a": Color("#fbeedd"), "couleur_b": Color("#f8e3d3"), "motif": Color("#f3c98f")})
	_floor_mat = _shader({"plancher": true, "bois_a": Color("#dcaa7c"), "bois_b": Color("#c08a5e")})
	var piece := _put("piece", Vector3.ZERO, 0.0, null)
	for i in piece.mesh.get_surface_count():
		var sm := piece.mesh.surface_get_material(i)
		var n := sm.resource_name if sm else ""
		piece.set_surface_override_material(i, _wall_mat if n == "mur" else (_floor_mat if n == "plancher" else _objet({"lueur_jour": 0.0})))
	# mobilier
	var quilt := _objet({"teinte_a": Color("#8fa3ec")})
	_place("lit", Vector2(-1.42, -1.02), 18.0, quilt, [[0.0, -0.05, 0.62, 0.95]])
	var bed2 := local2(Vector2(-1.42, -1.02), deg_to_rad(18.0), 0.0, 0.02)
	bed = ORIGIN + Vector3(bed2.x, 0.0, bed2.y)
	bed_side = _w(local2(Vector2(-1.42, -1.02), deg_to_rad(18.0), 0.98, 0.45))
	inter.add(Interactable.make("lit", bed + Vector3(0, 0.4, 0), 1.45, "Dormir", "lit", {}, 1)).stand = bed_side
	_place("armoire", Vector2(1.18, -1.72), -26.0, _objet({"teinte_c": Color("#b9a5ee")}), [[0.0, 0.0, 0.60, 0.28]])
	var ar := local2(Vector2(1.18, -1.72), deg_to_rad(-26.0), 0.0, 0.85)
	wardrobe_pos = ORIGIN + Vector3(1.18, 0.0, -1.72)
	wardrobe_front = _w(ar)
	fitting_spot = _w(Vector2(-0.25, 0.15))
	inter.add(Interactable.make("armoire", ORIGIN + Vector3(1.08, 0.8, -1.52), 1.35, "S'habiller", "cintre", {}, 2)).stand = wardrobe_front
	_place("etagere", Vector2(2.13, -0.52), -78.0, null, [[0.0, 0.0, 0.52, 0.15]])
	_place("table", Vector2(1.12, 0.62), 0.0, null, [])
	walk.add_circle(ORIGIN.x + 1.12, ORIGIN.z + 0.62, 0.46)
	for s in [[0.52, 1.02, 128.0], [1.66, 1.00, -125.0]]:
		_place("tabouret", Vector2(s[0], s[1]), 0.0, null, [])
		walk.add_circle(ORIGIN.x + s[0], ORIGIN.z + s[1], 0.15)
		var face := (Vector2(1.12, 0.62) - Vector2(s[0], s[1])).normalized()
		inter.add(Interactable.make("assise", ORIGIN + Vector3(s[0], 0, s[1]), 0.85, "S'asseoir", "assis", {"face": face, "y": 0.035, "at": _w(Vector2(s[0], s[1])), "sol": false}, 0))
	_lamp_mat = _objet({"lueur": Color("#ffe2a0"), "lueur_jour": 0.35, "lueur_force": 1.0})
	_place("lampe", Vector2(-2.12, 0.28), 10.0, _lamp_mat, [])
	walk.add_circle(ORIGIN.x - 2.12, ORIGIN.z + 0.28, 0.18)
	_place("tapis", Vector2(-0.12, 0.42), 14.0, _objet({"teinte_a": Color("#9db2f0")}), [])
	_place("plante", Vector2(2.18, 0.62), 0.0, null, [])
	walk.add_circle(ORIGIN.x + 2.18, ORIGIN.z + 0.62, 0.22)
	_window_mat = _objet({"teinte_a": Color("#9db2f0"), "teinte_b": Color("#9db2f0"), "teinte_c": Color("#9db2f0"), "lueur": Color("#bfe2fb"), "lueur_jour": 1.0, "lueur_force": 1.0})
	_put("fenetre", Vector3(-0.10, 1.62, -2.37), 0.0, _window_mat)
	_put("rideaux", Vector3(-0.10, 1.62, -2.33), 0.0, _objet({"teinte_a": Color("#f4a7a0")}))
	_put("tableau", Vector3(-2.40, 1.62, -0.98), deg_to_rad(67.0), null)
	# paillasson et sortie
	door = _w(Vector2(-0.12, 1.42))
	inter.add(Interactable.make("sortie", ORIGIN + Vector3(-0.12, 0, 1.70), 0.95, "Sortir", "porte", {}, 1)).stand = door
	var mat := _put("tapis", Vector3(-0.12, 0.0, 1.62), 0.0, _objet({"teinte_a": Color("#e58a72")}))
	mat.scale = Vector3(0.46, 0.9, 0.24)
	# fond étoilé derrière la pièce
	var back := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(120, 80)
	back.mesh = q
	var bm := ShaderMaterial.new()
	bm.shader = preload("res://shaders/fond.gdshader")
	bm.render_priority = -10
	back.material_override = bm
	back.position = Vector3(0, 0, -26)
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(back)
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(-1.72, 1.25, 0.34)
	_lamp.light_color = Color("#ffd79a")
	_lamp.omni_range = 5.0
	_lamp.omni_attenuation = 1.1
	_lamp.light_energy = 0.0
	add_child(_lamp)
	walk.build_grid()


func bed_side_look() -> Vector3:
	return ORIGIN + Vector3(0.3, 0, 1.6)


func _w(p: Vector2) -> Vector2:
	return p + Vector2(ORIGIN.x, ORIGIN.z)


func local2(o: Vector2, yaw: float, x: float, z: float) -> Vector2:
	return o + Vector2(x * cos(yaw) + z * sin(yaw), -x * sin(yaw) + z * cos(yaw))


func _objet(params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = IslandWorld.SH_OBJET
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _shader(params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/interieur.gdshader")
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _put(mesh: String, p: Vector3, yaw: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[mesh]
	mi.position = p
	mi.rotation.y = yaw
	mi.name = mesh.capitalize()
	if mesh != "piece":
		mi.material_override = mat if mat else _objet()
	add_child(mi)
	return mi


func _place(mesh: String, p: Vector2, yaw_deg: float, mat: Material, boxes: Array) -> void:
	var yaw := deg_to_rad(yaw_deg)
	_put(mesh, Vector3(p.x, 0, p.y), yaw, mat)
	for b in boxes:
		var c := _w(local2(p, yaw, b[0], b[1]))
		walk.add_box(c.x, c.y, b[2], b[3], yaw)


func apply(night: float, sky: Color) -> void:
	## La fenêtre montre la couleur du ciel ; la lampe prend le relais le soir.
	_window_mat.set_shader_parameter("lueur", sky.lerp(Color("#fff6e0"), 0.25 * (1.0 - night)))
	_lamp_mat.set_shader_parameter("lueur_jour", lerpf(0.30, 1.0, night))
	_lamp.light_energy = lerpf(0.0, 1.5, night)
	_lamp.visible = night > 0.03
