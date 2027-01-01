class_name Places
extends Node3D
## Lieux nés avec l'île : ponton, barque, grand quai du paquebot, belvédère et Pierre d'aube. Ce sont les repères de tout le monde, et ils
## se déplacent comme le reste (voir Chantier) : chacun est un bloc, posé à un endroit et tourné, et tout ce qui le touche se compte depuis
## lui. Le monde en garde la trace dans « reperes » : {quai, ponton, pierre, cabane} -> {x, z, r}. Un repère absent est là où l'île est née.
## Le long de la côte, « devant » (z positif) est le large.

const REPERES := ["quai", "ponton", "pierre", "cabane"]
const QUAY := Vector2(-27.5, 33.7)   ## milieu du grand quai de bois, au bord de la plage de l'ouest, sur une île neuve
const DECK := 1.05                   ## hauteur de son plancher
const JETTY := 0.62                  ## hauteur du premier ponton
const PIER := Vector2(-9.0, 28.0)    ## début du premier ponton, sur une île neuve
const HUT := Vector2(-5.5, 32.55)    ## maison du port, sur ses pilotis, collée au ponton et à la mer, sur une île neuve
## tout ce qui suit se compte depuis le repère
const FOOT := Vector2(3.9, -7.2)     ## au pied de l'escalier du grand quai
const OFFICE := Vector2(-4.1, -1.6)  ## l'embarcadère, sur le grand quai
const SHIP := Vector2(-1.0, 8.85)    ## le paquebot, à quai
const GANGWAY := Vector2(2.5, 4.25)  ## sa passerelle
const HUT_AT := Vector2(3.5, 4.55)   ## la maison du port, à côté du ponton
## ce que les deux ports occupent, à terre puis sur la mer : [repère, milieu, demi-tailles]
const LAND := [["quai", Vector2(0.0, 0.1), Vector2(7.8, 4.7)], ["quai", Vector2(3.9, -5.7), Vector2(3.4, 1.3)], ["ponton", Vector2(3.55, 4.55), Vector2(2.75, 3.15)], ["ponton", Vector2(0.0, 4.7), Vector2(1.15, 5.5)]]
const SEA := [["quai", Vector2(-0.5, 5.3), Vector2(14.0, 11.0)], ["ponton", Vector2(-1.0, 9.5), Vector2(5.4, 10.5)], ["", Vector2(0.6, 45.0), Vector2(4.6, 9.5)]]      ## le dernier : la plage où accoste la barque des visiteurs
const DEDANS := {"quai": "grand_port", "ponton": "port"}      ## le bâtiment qui fait bloc avec ce repère
## les mêmes, en rectangles, sur une île neuve
const ROOM := [Rect2(-35.3, 29.1, 15.6, 9.4), Rect2(-27.0, 26.7, 6.8, 2.6), Rect2(-8.2, 29.4, 5.5, 6.3)]

var world: IslandWorld
var walk: WalkMap
var inter: Interactions
var lights: Lumieres
var stone_mat: ShaderMaterial
var pier: Vector2:                   ## début du ponton
	get:
		return at("ponton")

var _acts: Array[Interactable] = []
var _own := {}                       ## repère -> {nœuds, obstacles, planchers, lumières, actions}
var _t := 0.0


# --- où se trouve chaque repère (sans affichage) ------------------------------------------------------------------------------------------

static func mark(id: String) -> Dictionary:
	## {x, z, r} du repère, tel que l'île le connaît.
	var o: Dictionary = Jeu.monde.get("reperes", {}).get(id, {})
	return o if not o.is_empty() else born(id)


static func born(id: String) -> Dictionary:
	## Là où l'île est née.
	match id:
		"":
			return {"x": 0.0, "z": 0.0, "r": 0.0}
		"quai":
			return {"x": QUAY.x, "z": QUAY.y, "r": 0.0}
		"ponton":
			return {"x": PIER.x, "z": PIER.y, "r": 0.0}
		"pierre":
			return {"x": Db.ile.belvedere.x, "z": Db.ile.belvedere.z, "r": 0.0}
	return {}


static func at(id: String, d := Vector2.ZERO) -> Vector2:
	## Un point compté depuis ce repère, sur l'île.
	return from(mark(id), d)


static func from(o: Dictionary, d: Vector2) -> Vector2:
	return Vector2(o.x, o.z) + d.rotated(-deg_to_rad(float(o.r)))


static func house_of(id: String, o: Dictionary) -> Dictionary:
	## Où se trouve le bâtiment qui fait bloc avec ce repère : {x, z, r}.
	var q := from(o, OFFICE if id == "quai" else HUT_AT)
	return {"x": snappedf(q.x, 0.01), "z": snappedf(q.y, 0.01), "r": snappedf(fposmod(float(o.r) + (0.0 if id == "quai" else 270.0), 360.0), 0.1)}


static func yaw(id: String) -> float:
	return deg_to_rad(float(mark(id).r))


static func moved(id: String) -> bool:
	## Vrai si le joueur l'a mis ailleurs.
	var o := mark(id)
	var b := born(id)
	return not b.is_empty() and (Vector2(o.x, o.z).distance_to(Vector2(b.x, b.z)) > 0.02 or absf(angle_difference(deg_to_rad(o.r), deg_to_rad(b.r))) > 0.01)


static func inside_of(zones: Array, p: Vector2, grow := 0.0, but := "") -> bool:
	## Ce point est-il dans l'une de ces zones (voir LAND et SEA) ?
	for z: Array in zones:
		if z[0] == but:
			continue
		var o := mark(z[0])
		var l := (p - Vector2(o.x, o.z)).rotated(deg_to_rad(float(o.r))) - (z[1] as Vector2)
		if absf(l.x) <= z[2].x + grow and absf(l.y) <= z[2].y + grow:
			return true
	return false


# --- les construire -------------------------------------------------------------------------------------------------------------------

func build(w: IslandWorld, wm: WalkMap, it: Interactions, l: Lumieres) -> void:
	world = w
	walk = wm
	inter = it
	lights = l
	stone_mat = Modeles.objet({"lueur": Color("#ffc95a"), "lueur_force": 1.0})
	add_shapes()


func own_of(id: String) -> Dictionary:
	return _own.get(id, {})


func put(mesh: String, p: Vector3, turn := 0.0, mat: Material = null, s := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = mesh.capitalize().replace(" ", "")
	mi.mesh = Modeles.mesh("decors", mesh)
	mi.material_override = mat if mat else world.objet_mat
	mi.position = p
	mi.rotation.y = turn
	mi.scale = Vector3.ONE * s
	mi.layers = 1 | 2
	add_child(mi)
	return mi


func local2(origin: Vector2, turn: float, x: float, z: float) -> Vector2:
	return origin + Vector2(x * cos(turn) + z * sin(turn), -x * sin(turn) + z * cos(turn))


const LAMPS := [[-7.05, 3.15], [0.35, -3.85], [7.05, 3.15]]      ## mâts à lanterne du grand quai


func put_mark(id: String) -> void:
	## Bâtit ce repère là où il se trouve : ses modèles, ses planchers, ce qui barre le passage, et ce que l'on peut y faire.
	take_mark(id)
	_own[id] = {"nodes": [], "shapes": [], "floors": [], "lights": [], "acts": []}
	match id:
		"quai":
			_quay(_own[id])
		"ponton":
			_jetty(_own[id])
		"pierre":
			_lookout(_own[id])


func take_mark(id: String) -> void:
	var r: Dictionary = _own.get(id, {})
	if r.is_empty():
		return
	for n: Node in r.nodes:
		n.queue_free()
	for k: int in r.shapes:
		walk.remove_shape(k)
	for f: Dictionary in r.floors:
		walk.remove_floor(f)
	for l: String in r.lights:
		lights.drop(l)
	for i: Interactable in r.acts:
		inter.remove(i)
		_acts.erase(i)
	_own.erase(id)


func _act(r: Dictionary, i: Interactable) -> Interactable:
	_acts.append(i)
	r.acts.append(i)
	inter.add(i)
	return i


func _circle(r: Dictionary, id: String, x: float, z: float, wide: float) -> void:
	var q := at(id, Vector2(x, z))
	r.shapes.append(walk.add_circle(q.x, q.y, wide))


func _box(r: Dictionary, id: String, x: float, z: float, hw: float, hd: float, turn := 0.0) -> void:
	var q := at(id, Vector2(x, z))
	r.shapes.append(walk.add_box(q.x, q.y, hw, hd, yaw(id) + deg_to_rad(turn)))


func _floor(r: Dictionary, id: String, x: float, z: float, hw: float, hd: float, y: Callable) -> void:
	var q := at(id, Vector2(x, z))
	r.floors.append(walk.add_floor(q.x, q.y, hw, hd, yaw(id), y))


func _jetty(r: Dictionary) -> void:
	## Le premier ponton : il part de la plage, et la barque des voyages l'attend à gauche. À droite, c'est la maison du port.
	var py := JETTY
	var turn := yaw("ponton")
	var spot := func(x: float, y: float, z: float) -> Vector3:
		var q := at("ponton", Vector2(x, z))
		return Vector3(q.x, y, q.y)
	r.nodes.append(put("ponton", spot.call(0.0, py, -0.8), turn))
	var boat := put("barque", spot.call(-2.05, 0.28, 6.6), turn + deg_to_rad(-6.0))
	boat.set_meta("base", boat.position)
	boat.set_meta("tourne", turn + deg_to_rad(6.0))
	_skiff = boat
	r.nodes.append(boat)
	var sea := Vector2(0, 1).rotated(-turn)
	_act(r, Interactable.make("barque", spot.call(-1.0, py, 6.6), 1.35, "La barque", "ancre", {}, 0))
	_act(r, Interactable.make("assise", spot.call(0.0, py, 10.02), 0.95, "S'asseoir", "assis", {"face": sea, "y": py, "sol": true, "bord": true}, 0))
	_floor(r, "ponton", 0.0, 4.7, 1.02, 5.55, func(_x: float, _z: float) -> float: return py)
	_box(r, "ponton", -0.62, 6.8, 0.27, 0.27, 14.0)
	_circle(r, "ponton", -0.66, 8.8, 0.18)


func _quay(r: Dictionary) -> void:
	## Le grand quai : le paquebot, lui, appartient à la grande ville (voir Ville). Mesures de tools/art/ville_batiments.py (quai_ile).
	var c := at("quai")
	var turn := yaw("quai")
	for far in 2:
		var mi := MeshInstance3D.new()
		mi.name = "GrandQuai" + ("Loin" if far else "")
		mi.mesh = Modeles.mesh("ville_decor", "quai_ile_loin" if far else "quai_ile")
		mi.material_override = world.objet_mat
		mi.position = Vector3(c.x, IslandData.SEA_LEVEL, c.y)
		mi.rotation.y = turn
		mi.layers = 1 | 2
		if far:
			mi.visibility_range_begin = 41.2      # les deux versions se recouvrent un peu : jamais un instant sans quai
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mi.visibility_range_end = 42.0
		add_child(mi)
		r.nodes.append(mi)
	for k: Array in LAMPS:
		var q := at("quai", Vector2(k[0] + 0.5, k[1]))
		var key := "quai%d" % int(k[0] * 10.0)
		lights.put(key, Vector3(q.x, IslandData.SEA_LEVEL + DECK + 2.7, q.y), Color("#ffd9a0"), 1.3, 7.0)
		r.lights.append(key)
		_circle(r, "quai", k[0], k[1], 0.22)
	_floor(r, "quai", 0.0, 0.0, 7.5, 4.3, func(_x: float, _z: float) -> float: return DECK)
	_floor(r, "quai", 3.9, -5.4, 3.0, 1.25, func(x: float, z: float) -> float:
		var q := at("quai", Vector2(3.9 + x, -5.4 + z))
		return maxf(world.data.height(q.x, q.y), lerpf(0.36, DECK, clampf((z + 1.1) / 2.15, 0.0, 1.0))))
	for x: float in [-6.4, -2.2, 6.0]:
		_circle(r, "quai", x, 3.88, 0.23)
	_circle(r, "quai", -0.35, -3.55, 0.36)
	for b: Array in [[6.55, -3.55, 0.40, 0.40, 8.0], [6.72, -2.72, 0.28, 0.28, -14.0], [4.30, 3.35, 0.62, 0.16, -22.0], [7.38, 0.0, 0.06, 4.2, 0.0], [-7.38, 2.5, 0.06, 1.6, 0.0], [0.34, -4.18, 0.46, 0.06, 0.0], [0.80, -5.4, 0.09, 1.15, 0.0], [7.0, -5.4, 0.09, 1.15, 0.0]]:
		_box(r, "quai", b[0], b[1], b[2], b[3], b[4])
	for x: float in [0.38, 7.42]:
		_circle(r, "quai", x, -6.65, 0.22)


func _lookout(r: Dictionary) -> void:
	## La Pierre d'aube, et le cercle de pierres autour d'elle.
	var c := at("pierre")
	var g := world.ground_pos(c.x, c.y)
	var turn := yaw("pierre") + 0.3
	r.nodes.append(put("pierre_aube", g, turn, stone_mat))
	_act(r, Interactable.make("pierre", g, 2.15, "Toucher l'étoile", "etoile", {}, 1))
	lights.put("pierre", g + Vector3(0, 1.3, 0), Color("#ffc9a0"), 2.6 if _awake else 0.0, 7.5)
	r.lights.append("pierre")
	r.shapes.append(walk.add_circle(c.x, c.y, 1.16))
	for i in 6:
		var a := i * PI / 3.0 + 0.4
		var p := local2(c, turn, cos(a) * 1.72, sin(a) * 1.72)
		r.shapes.append(walk.add_circle(p.x, p.y, 0.16))


# --- obstacles, planchers et actions ------------------------------------------------------------------

func add_shapes() -> void:
	## (Ré)installe les repères : appelé à chaque chargement d'île, quand la carte des obstacles vient d'être vidée.
	visible = world.data.id() == ""
	for id: String in _own.keys():
		_own[id].shapes.clear()              # la carte les a déjà oubliés, et leurs numéros servent peut-être à d'autres
		_own[id].floors.clear()
		take_mark(id)
	if visible:                              # une île rêvée a son propre ponton (voir Voyages)
		for id: String in ["ponton", "quai", "pierre"]:
			put_mark(id)


func keep_clear() -> Array:
	## Zones à garder libres autour des repères : [centre, rayon].
	var L := world.data.layout
	if world.data.town():
		return [[Vector2(L.depart[0], L.depart[1]), 3.0], [Vector2(L.esplanade[0], L.esplanade[1]), float(L.esplanade[2])]]
	if world.data.id() != "":
		return [[Vector2(L.depart[0], L.depart[1]), 2.6], [Vector2(L.secret[0], L.secret[1]), 1.4], [Vector2(L.stele[0], L.stele[1]), 1.8]]
	return clear_of("pierre") + clear_of("ponton") + clear_of("quai")


static func clear_of(id: String) -> Array:
	match id:
		"pierre":
			return [[at(id), 3.0]]
		"ponton":
			return [[at(id, Vector2(0, -1.4)), 1.4]]
		"quai":
			return [[at(id, FOOT + Vector2(-1.6, 0)), 1.2], [at(id, FOOT + Vector2(1.6, 0)), 1.2]]
	return []


var _awake := false
var _skiff: MeshInstance3D           ## la barque des voyages, qui se balance


func set_stone_awake(on: bool) -> void:
	_awake = on
	stone_mat.set_shader_parameter("lueur_jour", 0.75 if on else 0.0)
	stone_mat.set_shader_parameter("lueur_force", 0.85 if on else 0.35)
	lights.set_energy("pierre", 2.6 if on else 0.0, 0.35 if on else 0.0)


func _process(delta: float) -> void:
	_t += delta
	var boat := _skiff
	if is_instance_valid(boat):
		var b: Vector3 = boat.get_meta("base")
		boat.position = b + Vector3(0, sin(_t * 1.1) * 0.035, 0)
		boat.rotation = Vector3(sin(_t * 0.9) * 0.02, float(boat.get_meta("tourne")), sin(_t * 1.3) * 0.03)
