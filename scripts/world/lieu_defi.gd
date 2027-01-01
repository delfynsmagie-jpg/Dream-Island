class_name LieuDefi
extends LieuSpecial
## Une maison de défis de Belle-Étoile : un accueil et son hôte, une étagère de récompenses, une porte, et derrière, le jeu.

const TOUS := ["arene", "manoir", "parcours", "stade"]
const MODES := [["#f6c99a", "#ff8fb1"], ["#fff3e4", "#6fc7f0"], ["#b9a6e8", "#ffd166"], ["#f2a7b8", "#7fd9b4"], ["#c9d6ee", "#ff9e7a"], ["#d9b38c", "#8f7ee6"]]      ## pelage et habit des spectateurs
const MARCHE := 0.34                 ## derrière son comptoir, chacun monte sur une marche : on voit son visage, même celui d'un petit pingouin


var joy := 0.12                      ## le public : 0 assis, 1 en folie
var calm := 0.12                     ## ce qu'il redevient tout seul
var fans := []                       ## [groupe, rang, place, où il regarde, sa façon à lui]
var _cheer_t := 0.0


func crowd(seats: Array, at: Vector3, seed_: int) -> void:
	## Des spectateurs : [x, y, z, angle en degrés]. Ils sautillent quand il se passe quelque chose (voir joy).
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var all := {}
	var box := AABB()
	for s: Array in seats:
		var p := Vector3(s[0], s[1], s[2])
		box = AABB(p, Vector3.ZERO) if box.size == Vector3.ZERO and box.position == Vector3.ZERO else box.expand(p)
		all.get_or_add([rng.randi() % 3, rng.randi() % MODES.size()], []).append([p, deg_to_rad(float(s[3])), rng.randf()])
	for key: Array in all:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Modeles.mesh("piste", "fan_" + ["ours", "lapin", "chat"][key[0]])
		mm.instance_count = all[key].size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = neon({"teinte_a": Color(MODES[key[1]][0]), "teinte_b": Color(MODES[key[1]][1]), "lueur_jour": 0.0})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = box.grow(1.6)
		mi.position = at
		add_child(mi)
		for k in all[key].size():
			fans.append([mm, k] + all[key][k])


func cheer(delta: float) -> void:
	_cheer_t += delta
	for f: Array in fans:
		var ph: float = f[4]
		var hop := absf(sin(_cheer_t * (3.2 + ph * 2.2) + ph * 20.0)) * joy * 0.38
		(f[0] as MultiMesh).set_instance_transform(f[1], Transform3D(Basis.from_euler(Vector3(0, f[3] + sin(_cheer_t * 1.3 + ph * 9.0) * 0.16, sin(_cheer_t * 2.4 + ph * 12.0) * 0.10 * joy)), (f[2] as Vector3) + Vector3(0, hop, 0)))
	joy = move_toward(joy, calm, delta * 0.21)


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
