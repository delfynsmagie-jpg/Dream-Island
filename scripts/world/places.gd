class_name Places
extends Node3D
## Lieux nés avec l'île : camp d'Aubin, pont d'origine, ponton, barque, grand quai du paquebot, belvédère et Pierre d'aube.
## Eux ne se déplacent pas : ce sont les repères de tout le monde.

const QUAY := Vector2(-27.5, 33.7)   ## milieu du grand quai de bois, au bord de la plage de l'ouest
const DECK := 1.05                   ## hauteur de son plancher
const STEPS := Vector2(-23.6, 26.5)  ## au pied de son escalier
const JETTY := 0.62                  ## hauteur du premier ponton
const HUT := Vector2(-5.5, 32.55)    ## maison du port, sur ses pilotis, collée au ponton et à la mer
## ce que les deux ports occupent : grand quai, escalier, maison du port
const ROOM := [Rect2(-35.3, 29.1, 15.6, 9.4), Rect2(-27.0, 26.7, 6.8, 2.6), Rect2(-8.2, 29.4, 5.5, 6.3)]

var world: IslandWorld
var walk: WalkMap
var inter: Interactions
var lights: Lumieres
var stone_mat: ShaderMaterial
var pier := Vector2.ZERO             ## début du ponton
var flame: Node3D

var _acts: Array[Interactable] = []
var _t := 0.0


func build(w: IslandWorld, wm: WalkMap, it: Interactions, l: Lumieres) -> void:
	world = w
	walk = wm
	inter = it
	lights = l
	_camp()
	_crossings()
	_quay()
	_lookout()
	add_shapes()


func put(mesh: String, p: Vector3, yaw := 0.0, mat: Material = null, s := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = mesh.capitalize().replace(" ", "")
	mi.mesh = Modeles.mesh("decors", mesh)
	mi.material_override = mat if mat else world.objet_mat
	mi.position = p
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	mi.layers = 1 | 2
	add_child(mi)
	return mi


func _open(mi: MeshInstance3D, width: float) -> void:
	## Décor assez grand pour cacher le joueur ou remplir l'écran : il laisse voir à travers.
	var m := Modeles.objet({"couloir": width})
	m.shader = preload("res://shaders/objet_traversant.gdshader")
	mi.material_override = m


func local2(origin: Vector2, yaw: float, x: float, z: float) -> Vector2:
	return origin + Vector2(x * cos(yaw) + z * sin(yaw), -x * sin(yaw) + z * cos(yaw))


func _act(i: Interactable) -> Interactable:
	_acts.append(i)
	return i


# --- décors ---------------------------------------------------------------------------------------

func _camp() -> void:
	var L: Dictionary = world.data.layout.camp
	var c := Vector2(L.x, L.z)
	var tent := c + Vector2(2.9, -2.6)
	_open(put("tente", world.ground_pos(tent.x, tent.y), deg_to_rad(-48.0)), 0.8)
	var fire := world.ground_pos(c.x, c.y)
	put("feu", fire, 0.4)
	flame = Node3D.new()
	flame.position = fire + Vector3(0, 0.05, 0)
	add_child(flame)
	flame.add_child(Poses.flame_node())
	lights.put("camp", fire + Vector3(0, 0.75, 0), Color("#ff9d4d"), 1.9, 6.2, 0.25, true)
	for a in [[-1.75, 0.5, 74.0], [0.6, 1.8, 198.0]]:
		var p := c + Vector2(a[0], a[1])
		put("rondin", world.ground_pos(p.x, p.y), deg_to_rad(a[2]))
		_seat(p, Vector2(c - p).normalized(), 0.105, "S'asseoir")
	var tl := c + Vector2(3.9, 1.9)
	_open(put("telescope", world.ground_pos(tl.x, tl.y), deg_to_rad(100.0)), 0.62)
	_act(Interactable.make("telescope", world.ground_pos(tl.x, tl.y), 1.25, "Observer", "oeil", {}, 1))
	var cr := tent + Vector2(-1.55, -1.15)
	put("caisse", world.ground_pos(cr.x, cr.y), 0.5)


func _crossings() -> void:
	var D := world.data
	var B: Dictionary = D.layout.pont
	put("pont", Vector3(B.x, 1.24, B.z), deg_to_rad(B.rot))
	var P: Dictionary = D.layout.ponton
	var py := JETTY
	var start := Vector2(P.x, 22.0)
	# le ponton part de la plage : on cherche où le sable descend sous le tablier
	while D.height(start.x, start.y) > py - 0.06 and start.y < 44.0:
		start.y += 0.25
	pier = start
	put("ponton", Vector3(start.x, py, start.y - 0.8), 0.0)
	var end := Vector3(start.x, py, start.y - 0.8 + 11.0)
	# la barque attend à l'ouest du ponton : à l'est, c'est la maison du port
	var boat := put("barque", Vector3(start.x - 2.05, 0.10, start.y + 6.6), deg_to_rad(-6.0))
	boat.set_meta("base", boat.position)
	boat.set_meta("cote", -1.0)
	boat.name = "Barque"
	_act(Interactable.make("barque", Vector3(start.x - 1.0, py, start.y + 6.6), 1.35, "La barque", "ancre", {}, 0))
	_act(Interactable.make("assise", end + Vector3(0, 0, -0.18), 0.95, "S'asseoir", "assis", {"face": Vector2(0, 1), "y": py, "sol": true, "bord": true}, 0))


func _quay() -> void:
	## Le grand quai : le paquebot, lui, appartient à la grande ville (voir Ville).
	var at := Vector3(QUAY.x, IslandData.SEA_LEVEL, QUAY.y)
	for far in 2:
		var mi := MeshInstance3D.new()
		mi.name = "GrandQuai" + ("Loin" if far else "")
		mi.mesh = Modeles.mesh("ville_decor", "quai_ile_loin" if far else "quai_ile")
		mi.material_override = world.objet_mat
		mi.position = at
		mi.layers = 1 | 2
		if far:
			mi.visibility_range_begin = 42.0
			mi.visibility_range_begin_margin = 1.5
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mi.visibility_range_end = 42.0
			mi.visibility_range_end_margin = 1.5
		add_child(mi)
	for k: Array in LAMPS:
		lights.put("quai%d" % int(k[0] * 10.0), at + Vector3(k[0] + 0.5, DECK + 2.7, k[1]), Color("#ffd9a0"), 1.3, 7.0)


func _seat(p: Vector2, face: Vector2, lift: float, label: String) -> void:
	var g := world.ground_pos(p.x, p.y)
	_act(Interactable.make("assise", g, 1.15, label, "assis", {"face": face, "y": g.y + lift, "at": p, "sol": false}, 0))


func _lookout() -> void:
	var L: Dictionary = world.data.layout.belvedere
	stone_mat = Modeles.objet({"lueur": Color("#ffc95a"), "lueur_force": 1.0})
	put("pierre_aube", world.ground_pos(L.x, L.z), 0.3, stone_mat)
	_act(Interactable.make("pierre", world.ground_pos(L.x, L.z), 2.15, "Toucher l'étoile", "etoile", {}, 1))
	lights.put("pierre", world.ground_pos(L.x, L.z) + Vector3(0, 1.3, 0), Color("#ffc9a0"), 0.0, 7.5)


const LAMPS := [[-7.05, 3.15], [0.35, -3.85], [7.05, 3.15]]      ## mâts à lanterne du grand quai


func _quay_shapes() -> void:
	## Plancher, escalier, et ce qui barre le passage. Mesures de tools/art/ville_batiments.py (quai_ile).
	var c := QUAY
	walk.add_floor(c.x, c.y, 7.5, 4.3, 0.0, func(_x: float, _z: float) -> float: return DECK)
	var foot := c.y - 6.5
	walk.add_floor(c.x + 3.9, c.y - 5.4, 3.0, 1.12, 0.0, func(x: float, z: float) -> float:
		return maxf(world.data.height(c.x + 3.9 + x, c.y - 5.4 + z), lerpf(0.36, DECK, clampf((c.y - 5.4 + z - foot) / 2.15, 0.0, 1.0))))
	for k: Array in LAMPS:
		walk.add_circle(c.x + k[0], c.y + k[1], 0.22)
	for x: float in [-6.4, -2.2, 6.0]:
		walk.add_circle(c.x + x, c.y + 3.88, 0.23)
	walk.add_circle(c.x - 0.35, c.y - 3.55, 0.36)
	for b: Array in [[6.55, -3.55, 0.40, 0.40, 8.0], [6.72, -2.72, 0.28, 0.28, -14.0], [4.30, 3.35, 0.62, 0.16, -22.0], [7.38, 0.0, 0.06, 4.2, 0.0], [-7.38, 2.5, 0.06, 1.6, 0.0], [0.34, -4.18, 0.46, 0.06, 0.0], [0.80, -5.4, 0.09, 1.15, 0.0], [7.0, -5.4, 0.09, 1.15, 0.0]]:
		walk.add_box(c.x + b[0], c.y + b[1], b[2], b[3], deg_to_rad(b[4]))
	for x: float in [0.38, 7.42]:
		walk.add_circle(c.x + x, c.y - 6.65, 0.22)


# --- obstacles, planchers et actions ------------------------------------------------------------------

func add_shapes() -> void:
	## (Ré)installe tout ce qui bloque ou porte : appelé à chaque chargement d'île.
	var D := world.data
	var home := D.id() == ""
	visible = home
	for i in _acts:
		inter.remove(i)
	if not home:
		return                           # une île rêvée a son propre ponton (voir Voyages)
	var L: Dictionary = D.layout.camp
	var c := Vector2(L.x, L.z)
	var tent := c + Vector2(2.9, -2.6)
	walk.add_box(tent.x, tent.y, 1.42, 1.30, deg_to_rad(-48.0))
	walk.add_circle(c.x, c.y, 0.52)
	for a in [[-1.75, 0.5, 74.0], [0.6, 1.8, 198.0]]:
		walk.add_box(c.x + a[0], c.y + a[1], 0.62, 0.17, deg_to_rad(a[2]))
	walk.add_circle(c.x + 3.9, c.y + 1.9, 0.36)
	walk.add_box(tent.x - 1.55, tent.y - 1.15, 0.27, 0.27, 0.5)
	# pont d'origine
	var B: Dictionary = D.layout.pont
	var by := 1.24
	var yaw := deg_to_rad(B.rot)
	var arc := func(x: float, _z: float) -> float: return by + 0.42 * (1.0 - pow(2.0 * x / 6.6, 2.0))
	walk.add_floor(B.x, B.z, 3.35, 0.86, yaw, arc)
	for s in [-1, 1]:
		var p := local2(Vector2(B.x, B.z), yaw, 0.0, 0.93 * s)
		walk.add_box(p.x, p.y, 3.05, 0.07, yaw)
	# ponton
	var py := JETTY
	walk.add_floor(pier.x, pier.y - 0.8 + 5.5, 1.02, 5.55, 0.0, func(_x: float, _z: float) -> float: return py)
	walk.add_box(pier.x - 0.62, pier.y - 0.8 + 7.6, 0.27, 0.27, deg_to_rad(14.0))
	walk.add_circle(pier.x - 0.66, pier.y + 8.8, 0.18)
	_quay_shapes()
	# belvédère
	var V: Dictionary = D.layout.belvedere
	walk.add_circle(V.x, V.z, 1.16)
	for i in 6:
		var a := i * PI / 3.0 + 0.4
		var p := local2(Vector2(V.x, V.z), 0.3, cos(a) * 1.72, sin(a) * 1.72)
		walk.add_circle(p.x, p.y, 0.16)
	for i in _acts:
		i.enabled = true
		inter.remove(i)
		i.enabled = true
		inter.add(i)


func keep_clear() -> Array:
	## Zones à garder libres autour des repères : [centre, rayon].
	var L := world.data.layout
	if world.data.town():
		return [[Vector2(L.depart[0], L.depart[1]), 3.0], [Vector2(L.esplanade[0], L.esplanade[1]), float(L.esplanade[2])]]
	if world.data.id() != "":
		return [[Vector2(L.depart[0], L.depart[1]), 2.6], [Vector2(L.secret[0], L.secret[1]), 1.4], [Vector2(L.stele[0], L.stele[1]), 1.8]]
	return [[Vector2(L.camp.x, L.camp.z), 3.2], [Vector2(L.belvedere.x, L.belvedere.z), 3.0], [Vector2(L.pont.x - 4.2, L.pont.z), 1.1], [Vector2(L.pont.x + 4.2, L.pont.z), 1.1], [Vector2(pier.x, pier.y - 1.4), 1.4], [Vector2(24.6, -1.8), 0.9], [STEPS + Vector2(-1.6, 0), 1.2], [STEPS + Vector2(1.6, 0), 1.2]]


func set_stone_awake(on: bool) -> void:
	stone_mat.set_shader_parameter("lueur_jour", 0.75 if on else 0.0)
	stone_mat.set_shader_parameter("lueur_force", 0.85 if on else 0.35)
	lights.set_energy("pierre", 2.6 if on else 0.0, 0.35 if on else 0.0)


func _process(delta: float) -> void:
	_t += delta
	if flame:
		flame.scale = Vector3(1.0 + sin(_t * 9.0) * 0.06, 1.0 + sin(_t * 12.7) * 0.10 + sin(_t * 7.3) * 0.06, 1.0 + cos(_t * 8.1) * 0.06)
		flame.rotation.y = _t * 1.7
	var boat := get_node_or_null("Barque")
	if boat:
		var b: Vector3 = boat.get_meta("base")
		boat.position = b + Vector3(0, sin(_t * 1.1) * 0.035, 0)
		boat.rotation = Vector3(sin(_t * 0.9) * 0.02, deg_to_rad(6.0), sin(_t * 1.3) * 0.03)
