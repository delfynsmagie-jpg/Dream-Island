class_name Grotte
extends Interieur
## Une salle de la grotte : la roche à la place des murs, des lumières qui viennent des cristaux, et le noir autour.
## Le décor fixe est dessiné par tools/art ; ce qui s'ouvre, se casse et se cueille appartient au système Cavernes.

const NAMES := ["seuil", "galerie", "lac", "cristaux", "nid", "secret_flair", "secret_echo", "secret_cascade"]

static var _roche: Texture2D

var salle := ""                      ## « seuil », « galerie »…
var fiche := {}
var rock: ShaderMaterial

var _sky: OmniLight3D


static func is_cave(where: String) -> bool:
	return where.begins_with("grotte:")


static func info(n: String) -> Dictionary:
	return Db.grotte.salles.get(n, {})


static func out_dir(e: Array) -> Vector2:
	## Vers où s'enfonce un passage, dans le plan.
	return Vector2(sin(deg_to_rad(e[2])), cos(deg_to_rad(e[2])))


func build(where: String, who: Node3D) -> void:
	lieu = where
	viewer = who
	position = ORIGIN
	salle = where.get_slice(":", 1)
	fiche = info(salle)
	plan = {"retour": ""}
	editable = false
	haut = fiche.haut
	rx = float(fiche.nx) * float(Db.grotte.pas) * 0.5 - 2.4
	rz = maxf(float(fiche.avant), -float(fiche.z0) - 2.6)
	front = float(fiche.sorties[""][1]) + 1.15 if fiche.sorties.has("") else 1000.0
	var w := GrotteWalk.new()
	w.origin = Vector2(ORIGIN.x, ORIGIN.z)
	w.load_room(salle, fiche, Db.grotte.pas)
	walk = w
	lights = Lumieres.new()
	lights.count = 6
	lights.viewer = who
	lights.night = 1.0
	add_child(lights)
	_shell()
	_back()
	for k in fiche.lumieres.size():
		var l: Array = fiche.lumieres[k]
		lights.put("salle%d" % k, ORIGIN + Vector3(l[0], l[1], l[2]), Color(l[3]), l[4], l[5], 1.0)
	_sky = OmniLight3D.new()
	_sky.omni_range = 9.0
	_sky.omni_attenuation = 0.8
	_sky.position = Vector3(0, 2.3, float(fiche.avant) + 0.7)
	add_child(_sky)
	poses = Poses.new()
	add_child(poses)
	poses.position = -ORIGIN
	poses.setup(walk, inter, lights, self)
	poses.viewer = who
	_ways()
	poses.load_store({})
	walk.build_grid()


func _shell() -> void:
	if _roche == null:
		_roche = load("res://assets/textures/roche.png")
	rock = ShaderMaterial.new()
	rock.shader = preload("res://shaders/grotte.gdshader")
	rock.set_shader_parameter("roche", _roche)
	rock.set_shader_parameter("veines", fiche.veines)
	for k: String in fiche.teintes:
		rock.set_shader_parameter(k, Color(fiche.teintes[k]))
	var mi := MeshInstance3D.new()
	mi.name = "Roche"
	mi.mesh = Modeles.mesh("grotte", "salle_" + salle)
	mi.material_override = rock
	add_child(mi)
	var d := MeshInstance3D.new()
	d.name = "Decor"
	d.mesh = Modeles.mesh("grotte_salles", "decor_" + salle)
	add_child(d)
	dress(d, Color.WHITE, Color.WHITE)


func dress(mi: MeshInstance3D, a := Color.WHITE, b := Color.WHITE) -> void:
	## Donne à un modèle de la grotte la roche d'ici, et leur lumière aux cristaux et aux champignons.
	for i in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(i)
		var m: Material
		match sm.resource_name if sm else "":
			"lumineux":
				m = glow(a, b, mi.mesh.get_aabb().size.y)
			"roche":
				m = rock
			"eau":
				m = water()
			_:
				m = Modeles.objet({"lueur_jour": 1.0})
		mi.set_surface_override_material(i, m)


static func glow(a := Color.WHITE, b := Color.WHITE, h := 0.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lumineux.gdshader")
	m.set_shader_parameter("teinte_a", a)
	m.set_shader_parameter("teinte_b", b)
	m.set_shader_parameter("degrade", 0.0 if a == b else 1.0)
	m.set_shader_parameter("hauteur", maxf(h, 0.01))
	return m


static func water() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lac_grotte.gdshader")
	m.set_shader_parameter("chute", 1.0)
	return m


func put(mesh: String, at: Vector3, yaw := 0.0, a := Color.WHITE, b := Color.WHITE, k := 1.0) -> MeshInstance3D:
	## Pose une pièce de la grotte, dans le repère de la salle.
	var mi := MeshInstance3D.new()
	mi.name = mesh
	mi.mesh = Modeles.mesh("grotte_decor", mesh)
	add_child(mi)
	mi.position = at
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * k
	dress(mi, a, b)
	return mi


func ground(x: float, z: float) -> float:
	## Hauteur du sol, dans le repère de la salle.
	return walk.height(ORIGIN.x + x, ORIGIN.z + z)


func spot(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, ground(x, z) + up, z)


func _back() -> void:
	var back := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(120, 120, 120)
	back.mesh = q
	var bm := ShaderMaterial.new()
	bm.shader = preload("res://shaders/fond_grotte.gdshader")
	bm.render_priority = -10
	back.material_override = bm
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(back)


func _ways() -> void:
	## L'entrée du vestibule. Les autres passages sont tenus par le système Cavernes, qui sait ce qui est ouvert.
	var way: Array = fiche.sorties.get("", fiche.sorties.values()[0])
	var o := out_dir(way)
	door = _w(Vector2(way[0], way[1]) - o * 0.55)
	if fiche.sorties.has(""):
		inter.add(Interactable.make("sortie", ORIGIN + spot(way[0], float(way[1]) + 0.45, 0.6), 1.05, "Sortir", "porte", {"vers": ""}, 1))
	poses.reserved = [[door, 0.42]]


func stand_at(e: Array) -> Vector2:
	## Où l'on se tient devant un passage.
	return _w(Vector2(e[0], e[1]) - out_dir(e) * 0.35)


func arrival(from: String) -> Array:
	var k := from.get_slice(":", 1) if is_cave(from) else ""
	var e: Array = fiche.sorties.get(k, fiche.sorties.values()[0])
	var o := out_dir(e)
	return [(walk as GrotteWalk).place_of(_w(Vector2(e[0], e[1]) - o * (0.55 if k != "" else 0.20))), -o]


func open_spot() -> Vector2:
	return (walk as GrotteWalk).place_of(_w(Vector2(0, 0.6)))


func contains(p: Vector2) -> bool:
	return walk.ground_ok(ORIGIN.x + p.x, ORIGIN.z + p.y)


func on_wall(_p: Vector2) -> bool:
	return false


func apply(night: float, sky: Color) -> void:
	## Dedans, il fait toujours nuit ; seule l'entrée laisse passer un peu de jour.
	lights.night = 1.0
	var k := float(fiche.jour)
	_sky.visible = k > 0.0
	_sky.light_color = Color("#fff0d0").lerp(sky, 0.25).lerp(Color("#8fa2ff"), night)
	_sky.light_energy = k * lerpf(3.4, 1.2, night)


func mood() -> Dictionary:
	## Couleurs de l'ombre dans cette salle, pour DayCycle.
	var a := Color(fiche.teintes.pierre_a)
	var c := Color(fiche.couleurs[1])
	var day := float(fiche.jour)
	return {"ciel": Color("#5c5890").lerp(a, 0.22).lerp(Color("#a9a2c8"), day * 0.7), "sol": Color("#352c56").lerp(a.darkened(0.6), 0.3).lerp(Color("#6d5f80"), day * 0.6), "bord": Color("#8fa8ff").lerp(c, 0.5), "soleil": Color("#8fa0ff").lerp(c, 0.35), "force": 0.16 + 0.12 * day, "fond": Color(0.055, 0.043, 0.105)}
