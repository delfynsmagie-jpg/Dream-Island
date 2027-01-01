class_name LieuDefi
extends LieuSpecial
## Une maison de défis de Belle-Étoile : un accueil et son hôte, une étagère de récompenses, une porte, et derrière, le jeu.

const TOUS := ["arene", "manoir", "parcours", "stade"]
const MARCHE := 0.34                 ## derrière son comptoir, chacun monte sur une marche : on voit son visage, même celui d'un petit pingouin


func counter(at: Vector3, yaw: float, tints: Dictionary, who: String) -> void:
	show_mesh("defis", "comptoir", at, yaw, tints)
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	walk.add_box(P.x + at.x, P.y + at.z, 1.34, 0.42, yaw)
	var b := Basis(Vector3.UP, yaw)
	var step := MeshInstance3D.new()
	step.mesh = LieuParcours.shape(Vector3(0.66, MARCHE * 0.5, 0.36), Color("#a8744a"), 0.03)
	step.material_override = neon()
	step.position = at + b * Vector3(-0.30, MARCHE * 0.5, -0.82)
	step.rotation.y = yaw
	add_child(step)
	host(who, at + b * Vector3(-0.30, MARCHE, -0.82), yaw)
	var i := Interactable.make("hote", ORIGIN + at + b * Vector3(-0.2, 0.7, 0.5), 2.0, "Parler à %s" % Db.hotes[who].nom, "parler", {"who": who}, 3)
	var s := at + b * Vector3(-0.2, 0, 1.30)
	i.stand = P + Vector2(s.x, s.z)
	inter.add(i)


func prizes(at: Vector3, yaw: float, tints: Dictionary) -> void:
	show_mesh("defis", "etagere", at, yaw, tints)
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	walk.add_box(P.x + at.x, P.y + at.z, 1.14, 0.30, yaw)
	var b := Basis(Vector3.UP, yaw)
	var i := Interactable.make("etagere", ORIGIN + at + b * Vector3(0, 0.8, 0.45), 1.9, "Échanger mes points", "cadeau", {}, 2)
	var s := at + b * Vector3(0, 0, 1.15)
	i.stand = P + Vector2(s.x, s.z)
	inter.add(i)


func way_out(at: Vector3, text := "Retourner en ville", to := "") -> void:
	## La sortie : un paillasson clair et sa flèche, du côté de la caméra.
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.9, 1.0)
	m.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = Color("#6d5a9a")
	m.material_override = sm
	m.position = at + Vector3(0, 0.034, 0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var s := Sprite3D.new()
	s.texture = Style.icon("porte")
	s.pixel_size = 0.0052
	s.modulate = Color("#ffe08a")
	s.shaded = false
	s.axis = Vector3.AXIS_Y
	s.position = at + Vector3(0, 0.040, 0)
	add_child(s)
	var i := Interactable.make("sortie", ORIGIN + at + Vector3(0, 0.6, 0), 1.35, text, "porte", {"vers": to}, 1)
	inter.add(i)


func board(at: Vector3, yaw: float, text: String, px := 0.0052) -> Label3D:
	## Quelques mots écrits sur le décor.
	var l := Label3D.new()
	l.text = text
	l.font = Style.F_TITRE
	l.font_size = 64
	l.pixel_size = px
	l.outline_size = 14
	l.outline_modulate = Color("#3a2f63")
	l.modulate = Color("#fff4dd")
	l.shaded = false
	l.position = at
	l.rotation.y = yaw
	add_child(l)
	return l
