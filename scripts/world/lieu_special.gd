class_name LieuSpecial
extends Interieur
## Un lieu à part, derrière un portail ou au bout d'un rayon : il a son ciel, sa lumière et ses règles. Ni maison, ni grotte.

const NOMS := {"piste": "La piste des rollers", "circuit_auto": "Le circuit des voitures", "circuit_moto": "Le circuit des motos", "cage": "La grande cage", "quai_ciel": "Le quai du ciel",
	"arene": "L'Arène Boum", "stade": "Le Stade", "pre": "Le Pré des champions", "manoir": "Le Manoir des Ombres", "parcours": "Le Grand Parcours",
	"musee_mer": "La galerie des poissons", "musee_serre": "La serre aux insectes", "aeroport": "L'aéroport", "galerie": "La Galerie des Merveilles",
	"abysses": "Les abysses", "temple": "Le temple englouti", "forge": "La Forge du volcan", "glacier": "Le Palais de glace", "fosse": "La grande fosse", "labyrinthe": "Le labyrinthe du jour",
	# les maisons de jeux de Belle-Étoile (voir Maisons)
	"bowling": "Le Bowling", "boule_neige": "La Boule à Neige", "piste_danse": "La Piste de danse", "cuisine_folle": "La Cuisine en Folie", "patinoire": "La Patinoire", "chaises": "Les Chaises Musicales", "minigolf": "Le Mini-Golf Fou",
	"podium_mode": "Le Podium", "chapeau_vole": "Qui a volé le chapeau ?", "mystere": "La Salle Mystère", "cafe_jeux": "Le Café des Jeux", "studio_photo": "Le Studio Photo", "hauts_forme": "Les Hauts-de-Forme", "grand_chantier": "Le Grand Chantier"}

var view := [8.6, 0.30]              ## distance et hauteur de la caméra en arrivant
var outdoors := false                ## en plein air, avec un décor tout autour : on tourne librement. Un bâtiment se regarde comme une maison
var hosts := {}                      ## ceux qui nous accueillent : nom -> HabitantRig


static func is_one(where: String) -> bool:
	return NOMS.has(where.get_slice(":", 0))


static func create(where: String) -> LieuSpecial:
	match where:
		"cage":
			return GrandeCage.new()
		"circuit_auto":
			return CircuitAuto.new()
		"circuit_moto":
			return CircuitMoto.new()
		"quai_ciel":
			return QuaiCiel.new()
		"arene":
			return LieuArene.new()
		"stade":
			return LieuStade.new()
		"pre":
			return LieuPre.new()
		"manoir":
			return LieuManoir.new()
		"parcours":
			return LieuParcours.new()
		"musee_mer", "musee_serre":
			return SalleMusee.new()
		"aeroport":
			return LieuAeroport.new()
		"galerie":
			return LieuGalerie.new()
		"abysses":
			return LieuAbysses.new()
		"temple":
			return LieuTemple.new()
		"forge":
			return LieuForge.new()
		"glacier":
			return LieuGlacier.new()
		"fosse":
			return LieuFosse.new()
		"labyrinthe":
			return LieuLabyrinthe.new()
	return LieuMaison.open(where) if Maisons.has(where) else PisteEtincelle.new() as LieuSpecial


func build(where: String, who: Node3D) -> void:
	lieu = where
	viewer = who
	position = ORIGIN
	plan = {"retour": "", "meubles": furniture()}
	editable = false
	lights = Lumieres.new()
	lights.count = 6
	lights.viewer = who
	lights.night = 1.0
	add_child(lights)
	_place()
	poses = Poses.new()
	add_child(poses)
	poses.position = -ORIGIN
	poses.setup(walk, inter, lights, self)
	poses.viewer = who
	poses.load_store(_store())
	_people()
	walk.build_grid()


func frame(cam: CameraRig) -> void:
	## Le regard, en arrivant ou en y revenant après une partie : dans un bâtiment, on tourne à gauche et à droite, jamais derrière soi.
	if outdoors:
		cam.open_air(view[0], view[1])
	else:
		cam.enter_room(ORIGIN, Vector2(rx, rz), true)
		cam.enter_hall(view[0], view[1], view[2] if view.size() > 2 else 0.0)


func furniture() -> Array:
	return []


func _place() -> void:
	## Le sol, le décor et les obstacles.
	pass


func _people() -> void:
	pass


func mood() -> Dictionary:
	return {}


func apply(_night: float, _sky: Color) -> void:
	pass                                 # ici, l'heure de l'île ne change rien


func open_spot() -> Vector2:
	return door


func arrival(_from: String) -> Array:
	return [door, Vector2(0, -1)]


func host(id: String, at: Vector3, yaw: float) -> HabitantRig:
	## Un personnage qui tient sa place : il nous suit des yeux.
	var rig := HabitantRig.new()
	add_child(rig)
	rig.build(Db.hotes[id])
	rig.position = at
	rig.rotation.y = yaw
	rig.play_loop("idle", 0.0)
	hosts[id] = rig
	walk.add_circle(ORIGIN.x + at.x, ORIGIN.z + at.z, 0.34)
	return rig


func show_mesh(file: String, n: String, at := Vector3.ZERO, yaw := 0.0, tints := {}, shade := true) -> MeshInstance3D:
	## Pose une pièce du décor ; ce qui brille garde sa couleur.
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = Modeles.mesh(file, n)
	mi.position = at
	mi.rotation.y = yaw
	mi.material_override = neon(tints)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func neon(tints := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/neon.gdshader")
	m.set_shader_parameter("lueur_jour", 1.0)
	for k in tints:
		m.set_shader_parameter(k, tints[k])
	return m


func dome(params: Dictionary) -> MeshInstance3D:
	## Le ciel du lieu, avec ses propres couleurs.
	var d := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 235.0
	sm.height = 470.0
	sm.radial_segments = 24
	sm.rings = 14
	d.mesh = sm
	d.layers = 1 << 9
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.extra_cull_margin = 1000.0
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ciel.gdshader")
	m.set_shader_parameter("nuages", preload("res://assets/textures/ciel.png"))
	for k in params:
		m.set_shader_parameter(k, params[k])
	d.material_override = m
	add_child(d)
	return d
