class_name Bete
extends Node3D
## Un petit animal : un seul maillage, une douzaine d'os, et des gestes calculés ici, sans animation enregistrée.
## Sert aux compagnons des joueurs et aux animaux de la ferme. Il ne décide de rien : son maître lui dit sa vitesse et sa pose.

enum Pose { DEBOUT, ASSIS, COUCHE, DORT }

const JOINTS := ["Racine", "Tete", "Yeux", "OreilleG", "OreilleD", "PatteAvG", "PatteAvD", "PatteArG", "PatteArD", "Queue1", "Queue2", "AileG", "AileD", "Laine", "Collier"]
const FAR := 15.0                    ## plus loin que ça de la caméra, on économise les gestes
const VERY_FAR := 34.0

static var _points := {}
static var _scenes := {}

var espece := ""
var infos := {}
var skeleton: Skeleton3D
var body: MeshInstance3D
var mat: ShaderMaterial
var speed := 0.0                     ## mètres par seconde : les pattes suivent
var pose := Pose.DEBOUT
var joy := 0.0                       ## 0 à 1 : la queue frétille, les ailes battent ; retombe toute seule
var eating := false
var fly := 0.0                       ## un grand dragon en vol : 0 au sol, 1 les pattes repliées et les ailes ouvertes
var wool := 1.0                      ## toison du mouton, 0 (tondu) à 1
var magic: Node3D                    ## ce qui vole autour d'une créature de la Galerie
var atours: Atours                   ## sa lumière, et ce qu'elle sème en marchant

var _b := {}                         ## os -> numéro
var _rest := {}                      ## os -> position de repos, par rapport à son parent
var _t := 0.0
var _phase := 0.0
var _sit := 0.0
var _lie := 0.0
var _sleep := 0.0
var _go := 0.0
var _back := 0.0
var _run := 0.0
var _eat := 0.0
var _turn := 0.0                     ## tête tournée, en radians
var _nod := 0.0
var _target := Vector3.INF
var _hop := -1.0                     ## saut de joie en cours, 0 à 1
var _hops := 0
var _blink := 0.0
var _blink_in := 2.0
var _skip := 0.0
var _rng := RandomNumberGenerator.new()


static func points() -> Dictionary:
	if _points.is_empty():
		_points = Db.read_json("res://data/betes_points.json")
	return _points


static func scene(kind: String) -> PackedScene:
	if not _scenes.has(kind):
		_scenes[kind] = load("res://assets/models/bete_%s.glb" % kind)
	return _scenes[kind]


static func make(kind: String, colors: Array, size := 1.0) -> Bete:
	## « colors » : pelage, ventre, collier (ou crête, corne, aile). Une troisième couleur vide enlève le collier.
	var b := Bete.new()
	b.build(kind)
	b.paint(colors)
	b.scale = Vector3.ONE * size
	return b


func build(kind: String) -> void:
	espece = kind
	infos = points()[kind]
	_rng.randomize()
	_t = _rng.randf() * 20.0
	_blink_in = _rng.randf_range(0.6, 4.0)
	var inst: Node = scene(kind).instantiate()
	add_child(inst)
	skeleton = inst.find_children("*", "Skeleton3D", true, false)[0]
	body = inst.find_children("*", "MeshInstance3D", true, false)[0]
	mat = Modeles.objet({"enveloppe": 0.40})
	body.material_override = mat
	body.layers = 1 | 4
	# les gestes sortent un peu de la boîte calculée à la fabrication
	body.extra_cull_margin = 0.4
	for n: String in JOINTS:
		var i := skeleton.find_bone(n)
		if i >= 0:
			_b[n] = i
			_rest[n] = skeleton.get_bone_rest(i).origin
	var f: Dictionary = Db.betes.especes.get(kind, {})
	if f.has("magie"):
		magic = Eclat.of_item(f.magie)
		add_child(magic)


func shine(lit := false) -> void:
	## Allume ce qu'une créature légendaire sème et éclaire autour d'elle. « lit » : une vraie lumière, pour le compagnon du joueur.
	var f: String = Db.betes.especes.get(espece, {}).get("atours", "")
	if f == "" or atours != null:
		return
	atours = Atours.new()
	atours.body = self
	atours.lit = lit
	add_child(atours)
	atours.wear([f])


func paint(colors: Array) -> void:
	for k in mini(3, colors.size()):
		if String(colors[k]) != "":
			mat.set_shader_parameter(["teinte_a", "teinte_b", "teinte_c"][k], Color(String(colors[k])))
	if _b.has("Collier"):
		var on: bool = colors.size() < 3 or String(colors[2]) != ""
		skeleton.set_bone_pose_scale(_b.Collier, Vector3.ONE if on else Vector3.ONE * 0.001)


func sway() -> float:
	## De combien son dos monte et descend en ce moment, à sa taille d'origine : son cavalier fait pareil.
	return _back


func height() -> float:
	return float(infos.h) * scale.y


func look_at_point(p: Vector3) -> void:
	_target = p


func look_away() -> void:
	_target = Vector3.INF


func hop(times := 1) -> void:
	## Petits sauts de joie.
	joy = 1.0
	if _hop < 0.0:
		_hop = 0.0
		_hops = times


func hopping() -> bool:
	return _hop >= 0.0


func settle() -> void:
	## Prend tout de suite sa pose, sans transition (chargement, téléportation).
	_sit = 1.0 if pose == Pose.ASSIS else 0.0
	_lie = 1.0 if pose >= Pose.COUCHE else 0.0
	_sleep = 1.0 if pose == Pose.DORT else 0.0
	_move(0.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_skip += delta
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(global_position) if cam else 0.0
	if far > FAR and _skip < (0.2 if far > VERY_FAR else 0.066):
		return
	_move(minf(_skip, 0.25))
	_skip = 0.0


func _rot(n: String, x: float, y := 0.0, z := 0.0) -> void:
	if _b.has(n):
		skeleton.set_bone_pose_rotation(_b[n], Quaternion.from_euler(Vector3(x, y, z)))


func _pos(n: String, d: Vector3) -> void:
	if _b.has(n):
		skeleton.set_bone_pose_position(_b[n], (_rest[n] as Vector3) + d)


func _move(delta: float) -> void:
	_t += delta
	var soft := 1.0 - exp(-delta * 9.0)
	_sit = lerpf(_sit, 1.0 if pose == Pose.ASSIS else 0.0, soft)
	_lie = lerpf(_lie, 1.0 if pose >= Pose.COUCHE else 0.0, soft * 0.8)
	_sleep = lerpf(_sleep, 1.0 if pose == Pose.DORT else 0.0, soft * 0.6)
	_go = lerpf(_go, clampf(speed / 0.7, 0.0, 1.0), soft)
	_run = lerpf(_run, clampf((speed - 1.7) / 1.4, 0.0, 1.0), soft)
	_eat = lerpf(_eat, 1.0 if eating else 0.0, soft)
	joy = move_toward(joy, 0.0, delta * 0.28)
	if _hop >= 0.0:
		_hop += delta / 0.34
		if _hop >= 1.0:
			_hops -= 1
			_hop = 0.0 if _hops > 0 else -1.0
	_look(delta)
	_eyes(delta)
	if infos.has("deux"):
		_two_legs(delta)
	elif infos.has("nage"):
		_swim(delta)
	else:
		_four_legs(delta)


func _look(delta: float) -> void:
	var yaw := 0.0
	var nod := 0.0
	if _target != Vector3.INF:
		var l := to_local(_target)
		if l.z > -0.6 * absf(l.x):
			yaw = clampf(atan2(l.x, maxf(l.z, 0.05)), -1.0, 1.0)
			nod = clampf(atan2(l.y - float(infos.h) * 0.75, Vector2(l.x, l.z).length() + 0.3), -0.35, 0.6)
	else:
		# il regarde un peu partout, à son rythme
		yaw = sin(_t * 0.37) * sin(_t * 0.23 + 1.0) * 0.55 * (1.0 - _go)
	var k := 1.0 - exp(-delta * 5.0)
	_turn = lerpf(_turn, yaw * (1.0 - _sleep), k)
	_nod = lerpf(_nod, nod * (1.0 - _sleep), k)


func _eyes(delta: float) -> void:
	if not _b.has("Yeux"):
		return
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 1.0
		_blink_in = 0.18 if _rng.randf() < 0.15 else _rng.randf_range(1.6, 5.0)
	_blink = move_toward(_blink, 0.0, delta / 0.17)
	var shut := maxf(sin(_blink * PI), _sleep)
	skeleton.set_bone_pose_scale(_b.Yeux, Vector3(1.0, lerpf(1.0, 0.10, shut), 1.0))


func _four_legs(delta: float) -> void:
	var hb: float = infos.hb
	var ry: float = infos.ry
	var lh: float = (_rest.PatteAvG as Vector3).y + hb
	var lz: float = (_rest.PatteAvG as Vector3).z
	var awake := (1.0 - maxf(_sit, _lie)) * (1.0 - fly)
	var bond: bool = infos.has("bond")
	# --- la marche : diagonale au pas, puis avant et arrière ensemble au galop (le lapin, lui, bondit toujours)
	_phase = fposmod(_phase + delta * (speed * (lerpf(9.0, 5.4, _run) / maxf(lh / 0.11, 0.6)) / scale.y + 0.0001), TAU)
	var run := 1.0 if bond else _run
	var amp := lerpf(0.62, 0.98, _run) * _go * awake
	var a := sin(_phase)
	var b := sin(_phase + PI)
	var fl := lerpf(a, sin(_phase), run) * amp
	var fr := lerpf(b, sin(_phase + 0.35), run) * amp
	var bl := lerpf(b, sin(_phase + 2.5), run) * amp
	var br := lerpf(a, sin(_phase + 2.7), run) * amp
	var lift := (absf(sin(_phase)) * 0.10 * (1.0 - run) + maxf(0.0, sin(_phase + 1.0)) * (0.60 if bond else 0.34) * run) * lh * _go * awake
	var pitch := sin(_phase + 0.5) * 0.16 * run * _go * awake
	# --- le saut de joie
	if _hop >= 0.0:
		lift += sin(_hop * PI) * 0.16
		pitch -= sin(_hop * TAU) * 0.22
	# --- assis : l'arrière descend, l'avant reste droit
	var th := lerpf(0.0, -0.56, _sit) + pitch
	var sit_y := lh - (lh - hb) * cos(0.56) - lz * sin(0.56)
	var breath := sin(_t * lerpf(2.6, 1.5, _sleep)) * 0.004 * (1.0 + _sleep)
	var y := lerpf(lerpf(hb, sit_y, _sit), ry + 0.014, _lie) + lift + breath * 0.5
	if fly > 0.0:
		y += sin(_t * 8.5 - 0.9) * 0.012 * fly
	_back = y - hb
	_pos("Racine", Vector3(0, _back, 0))
	_rot("Racine", th, 0.0, sin(_phase) * 0.05 * _go * (1.0 - run) + sin(_t * 17.0) * 0.05 * joy * (1.0 - _go))
	if _b.has("Racine"):
		skeleton.set_bone_pose_scale(_b.Racine, Vector3(1.0 - breath, 1.0 + breath * 2.0, 1.0 - breath))
	var fold := lerpf(0.0, -1.42, _lie) + 0.95 * fly
	_rot("PatteAvG", fl - th * _sit + fold, 0.0, 0.14 * _lie)
	_rot("PatteAvD", fr - th * _sit + fold, 0.0, -0.14 * _lie)
	var back := lerpf(-1.30 - th, 0.0, 1.0 - _sit) + fold * 0.96
	_rot("PatteArG", bl + back, 0.0, 0.26 * _sit + 0.20 * _lie)
	_rot("PatteArD", br + back, 0.0, -0.26 * _sit - 0.20 * _lie)
	# --- la tête : reste à peu près droite quand le corps penche, plonge pour manger, se pose pour dormir
	var munch := sin(_t * 11.0) * 0.10 * _eat
	_rot("Tete", -th * 0.80 - _nod + _eat * (0.72 + munch) + _sleep * 0.30 + sin(_t * 1.3) * 0.02, _turn, _turn * -0.12 + _sleep * 0.16)
	_pos("Tete", Vector3(0, -0.22 * hb * _lie * (0.55 + 0.45 * _sleep) - _eat * hb * 0.42 * awake, _eat * 0.035 + _lie * 0.02))
	# --- oreilles, queue, ailes, toison
	var flap := sin(_phase * 2.0) * 0.16 * _go + sin(_t * 1.9) * 0.03
	var drop := 0.30 * _run + 0.18 * _sleep
	_rot("OreilleG", -flap * 0.7 - drop, 0.0, flap * 0.6 - 0.10 * _sleep)
	_rot("OreilleD", -flap * 0.7 - drop, 0.0, -flap * 0.6 + 0.10 * _sleep)
	var wag := sin(_t * lerpf(3.2, 15.0, joy)) * lerpf(0.16, 0.55, joy) * (1.0 - _sleep)
	_rot("Queue1", 0.18 * sin(_t * 1.1) - th * 0.6 - _lie * 0.25, wag, 0.0)
	_rot("Queue2", 0.12 * sin(_t * 1.5 + 1.0), wag * 0.8, 0.0)
	if _b.has("AileG"):
		# un petit volette ; un grand prend l'air à pleins bras
		var big: bool = infos.has("grand")
		var most := maxf(maxf(joy, _run * 0.6), fly)
		var beat := sin(_t * lerpf(2.0, 26.0, maxf(joy, _run * 0.7))) * lerpf(0.10, 0.75, most) if not big else sin(_t * lerpf(1.6, 8.5, most)) * lerpf(0.05, 0.62, most) + 0.16 * fly
		var folded := 0.55 * (1.0 - maxf(maxf(joy, _run), fly))
		_rot("AileG", 0.0, folded * 0.8, beat - folded * 0.7)
		_rot("AileD", 0.0, -folded * 0.8, -beat + folded * 0.7)
	if _b.has("Laine"):
		skeleton.set_bone_pose_scale(_b.Laine, Vector3.ONE * lerpf(0.70, 1.0, wool))


func _swim(delta: float) -> void:
	## Le baleineau nage dans l'air : il ondule de la tête à la queue, et se pose sur le ventre pour dormir.
	var hb: float = infos.hb
	_phase = fposmod(_phase + delta * (lerpf(1.9, 8.2, clampf(speed / 3.2, 0.0, 1.0)) + joy * 4.0), TAU)
	var down := maxf(_sit * 0.34, _lie)
	var up := 1.0 - down
	var leap := sin(_hop * PI) * 0.30 if _hop >= 0.0 else 0.0
	var breath := sin(_t * lerpf(2.2, 1.3, _sleep)) * 0.012
	var y := lerpf(hb, float(infos.ry) + 0.012, down) + sin(_t * 1.35) * 0.034 * up - _eat * 0.17 * up + leap
	_pos("Racine", Vector3(sin(_t * 0.7) * 0.02 * up, y - hb, 0))
	# le saut de joie est un tonneau
	var roll := _hop * TAU if _hop >= 0.0 else sin(_t * 0.8) * 0.06 * up - _turn * 0.10
	_rot("Racine", sin(_phase + 0.4) * lerpf(0.03, 0.10, _go) * up + _eat * 0.42 * up - (cos(_hop * PI) * 0.40 if _hop >= 0.0 else 0.0), 0.0, roll)
	skeleton.set_bone_pose_scale(_b.Racine, Vector3(1.0 + breath, 1.0 + breath * 1.4, 1.0))
	_rot("Tete", -_nod * 0.45 + sin(_phase + 1.1) * 0.05 * up + sin(_t * 9.0) * 0.06 * _eat, _turn * 0.34, 0.0)
	var wave := lerpf(0.13, 0.36, maxf(_go, joy * 0.6)) * (1.0 - _sleep * 0.75)
	_rot("Queue1", sin(_phase - 0.8) * wave, sin(_t * 0.9) * 0.10 + sin(_t * 11.0) * 0.12 * joy, 0.0)
	_rot("Queue2", sin(_phase - 1.8) * wave * 1.5, 0.0, 0.0)
	var beat := sin(_phase * (2.0 if joy > 0.3 else 1.0)) * lerpf(0.16, 0.42, maxf(_go, joy))
	_rot("AileG", 0.0, 0.30 * _go, beat + 0.10 - 0.34 * down)
	_rot("AileD", 0.0, -0.30 * _go, -beat - 0.10 + 0.34 * down)


func _two_legs(delta: float) -> void:
	## Poule et poussin : deux pattes, et la tête qui avance par à-coups.
	var hb: float = (_rest.Racine as Vector3).y
	var lh: float = (_rest.PatteAvG as Vector3).y + hb
	_phase = fposmod(_phase + delta * speed * 0.95 / lh, TAU)
	var amp := 0.62 * _go
	var down := maxf(_sit, _lie)
	var hop_ := sin(_hop * PI) * 0.12 if _hop >= 0.0 else 0.0
	var breath := sin(_t * lerpf(3.0, 1.6, _sleep)) * 0.008
	_pos("Racine", Vector3(0, absf(sin(_phase)) * 0.012 * _go + hop_ - lh * 0.72 * down, 0))
	_rot("Racine", 0.62 * _eat * (1.0 - down), 0.0, sin(_phase) * 0.09 * _go)
	skeleton.set_bone_pose_scale(_b.Racine, Vector3(1.0 + breath, 1.0 - breath, 1.0 + breath))
	_rot("PatteAvG", sin(_phase) * amp - 1.25 * down - 0.62 * _eat * (1.0 - down))
	_rot("PatteAvD", -sin(_phase) * amp - 1.25 * down - 0.62 * _eat * (1.0 - down))
	# la tête reste en arrière, puis rattrape d'un coup
	var bob := (fposmod(_phase / PI, 1.0) - 0.5) * 2.0
	var peck := maxf(0.0, sin(_t * 7.0)) * _eat
	_pos("Tete", Vector3(0, -0.055 * _sleep, (bob * bob * bob) * 0.020 * _go + 0.03 * _eat))
	_rot("Tete", -_nod * 0.8 + 0.55 * peck + 0.10 * _eat + 0.35 * _sleep, _turn * 1.2, 0.0)
	_rot("Queue1", 0.10 * sin(_t * 1.4), sin(_t * lerpf(2.0, 14.0, joy)) * lerpf(0.04, 0.25, joy))
	var beat := absf(sin(_t * 19.0)) * maxf(joy, _run) * 1.1
	_rot("AileG", 0.0, 0.0, beat)
	_rot("AileD", 0.0, 0.0, -beat)
