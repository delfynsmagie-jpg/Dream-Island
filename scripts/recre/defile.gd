class_name Defile
extends Node3D
## Le cortège : les chars l'un derrière l'autre, sur le même chemin, à la même heure pour tout le monde. Il ne dépend que du temps « t » :
## ceux qui défilent et ceux qui regardent voient la même chose.

const PAS := 4.0                     ## d'un char au suivant
const VITE := 2.3                    ## mètres par seconde
const ELAN := 2.5                    ## secondes pour se mettre en route
const PLACE := JeuEquipe.C
const ANNEAU := 9.7                  ## on tourne autour de la fontaine à cette distance
## le public, par petits groupes : où ils se tiennent
const PUBLIC := [Vector2(-4.5, 35.8), Vector2(4.5, 25.6), Vector2(-11.5, 9.0), Vector2(4.6, -12.6), Vector2(20.4, -7.3), Vector2(34.3, 3.0), Vector2(28.9, 24.0), Vector2(19.0, 38.9), Vector2(8.6, 38.9)]

static var _line: Curve2D
static var _stops: Array = []

var main: Main
var floats: Array[Char] = []
var who: Array = []                  ## pour chaque char : {id} ou {habitant}
var t := -1.0
var fans: Array = []                 ## [lot, numéro, place, sens, phase, groupe]
var cheer := []                      ## l'entrain de chaque groupe, de 0 à 1

var _posts: Array[Node3D] = []


static func line() -> Curve2D:
	## Le quai, l'avenue, un demi-tour de la place, l'esplanade, puis la grande rue, et retour au quai.
	if _line:
		return _line
	var raw: Array[Vector2] = [Vector2(-50.0, 41.6), Vector2(0.0, 41.6), Vector2(0.0, 23.0)]
	for a in range(114, 271, 6):
		raw.append(PLACE + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * ANNEAU)
	raw.append_array([Vector2(1.9, -1.2), Vector2(2.9, -6.6), Vector2(5.6, -10.0), Vector2(12.0, -9.7), Vector2(31.6, -9.6), Vector2(31.6, 41.6), Vector2(2.0, 41.6)])
	_line = Curve2D.new()
	_line.bake_interval = 0.25
	for k in raw.size():
		var p := raw[k]
		if k == 0 or k == raw.size() - 1:
			_line.add_point(p)
			continue
		var a := raw[k - 1]
		var b := raw[k + 1]
		var turn := absf((p - a).angle_to(b - p))
		var r := minf(minf(p.distance_to(a), p.distance_to(b)) * 0.48, 2.9 if turn > 0.6 else 1.6)
		# un virage : on entre et l'on sort en arrondi
		var i := p + (a - p).normalized() * r
		var o := p + (b - p).normalized() * r
		_line.add_point(i, Vector2.ZERO, (p - i) * 0.56)
		_line.add_point(o, (p - o) * 0.56, Vector2.ZERO)
	return _line


static func depart() -> float:
	## Où attend le premier char, compté le long du chemin.
	return 47.6


static func stops() -> Array:
	## À quelle distance, le long du chemin, se trouve chaque groupe du public.
	if _stops.is_empty():
		for p: Vector2 in PUBLIC:
			_stops.append(line().get_closest_offset(p))
	return _stops


static func gone(x: float) -> float:
	## Le chemin fait depuis le départ : on démarre en douceur.
	if x <= 0.0:
		return 0.0
	return VITE * x * x / (2.0 * ELAN) if x < ELAN else VITE * (x - ELAN * 0.5)


static func lasts() -> float:
	## Jusqu'à ce que le premier soit revenu au quai.
	return (line().get_baked_length() - depart()) / VITE + ELAN * 0.5


func at(k: int, x: float) -> float:
	## La place du char k à l'instant x, le long du chemin.
	return minf(depart() - k * PAS + gone(x), line().get_baked_length() - k * PAS)


func spot(k: int, x: float) -> Transform2D:
	return line().sample_baked_with_rotation(clampf(at(k, x), 0.0, line().get_baked_length()), true)


func setup(m: Main, chars: Array) -> void:
	## chars : [{deco, look} ou {deco, habitant}, …] dans l'ordre du cortège.
	main = m
	name = "Defile"
	m.world.add_child(self)
	for c: Dictionary in chars:
		var f := Char.new()
		add_child(f)
		f.paint(c.deco)
		var rig: Node3D
		if c.has("look"):
			rig = Avatar.new()
			add_child(rig)
			(rig as Avatar).apply_look(c.look)
		else:
			rig = HabitantRig.new()
			add_child(rig)
			(rig as HabitantRig).build(Db.habitants[c.habitant])
			(rig as HabitantRig).dress(Saison.of())
			(rig as HabitantRig).set_expression("rieur", 600.0)
		remove_child(rig)
		f.seat(rig)
		floats.append(f)
		who.append(c)
	_crowd()
	show_at(0.0, 0.0)


func show_at(x: float, delta: float) -> void:
	## Tout le cortège, à cet instant.
	t = x
	var v := (gone(x) - gone(x - 0.1)) / 0.1 if x < lasts() else 0.0
	for k in floats.size():
		var tr := spot(k, x)
		var d := tr.x
		var f := floats[k]
		f.position = Vector3(tr.origin.x, main.walk.height(tr.origin.x, tr.origin.y), tr.origin.y)
		f.rotation.y = atan2(d.x, d.y)
		f.speed = v
		f.roll(delta)
	for g in cheer.size():
		var near := 0.0
		for k in floats.size():
			near = maxf(near, 1.0 - absf(at(k, x) - float(stops()[g])) / 9.0)
		cheer[g] = move_toward(float(cheer[g]), clampf(near * 1.6, 0.12, 1.0), delta * 1.4)
	for n: Array in fans:
		var ph: float = n[4]
		var joy: float = cheer[n[5]]
		var up := absf(sin(x * (3.2 + ph * 2.2) + ph * 20.0)) * joy * 0.34
		(n[0] as MultiMesh).set_instance_transform(n[1], Transform3D(Basis.from_euler(Vector3(0, float(n[3]) + sin(x * 1.3 + ph * 9.0) * 0.16, sin(x * 2.4 + ph * 12.0) * 0.10 * joy)).scaled(Vector3.ONE * 1.5), (n[2] as Vector3) + Vector3(0, up, 0)))


func _crowd() -> void:
	## Le public, derrière ses cordes de velours.
	const COLS := [["#f6c99a", "#ff8fb1"], ["#fff3e4", "#6fc7f0"], ["#b9a6e8", "#ffd166"], ["#f2a7b8", "#7fd9b4"], ["#c9d6ee", "#ff9e7a"]]
	var g := RandomNumberGenerator.new()
	g.seed = 26
	var all := {}
	var m := LieuSpecial.neon()
	for k in PUBLIC.size():
		cheer.append(0.12)
		var p: Vector2 = PUBLIC[k]
		var q := line().sample_baked(float(stops()[k]))
		var look := (q - p).normalized()
		var side := look.orthogonal()
		var post := MeshInstance3D.new()
		post.mesh = Modeles.mesh("parade", "barriere")
		post.material_override = m
		var b := p + look * 0.62
		post.position = Vector3(b.x, main.walk.height(b.x, b.y), b.y)
		post.rotation.y = atan2(look.x, look.y)
		add_child(post)
		_posts.append(post)
		for j in 5:
			var s := p + side * ((j - 2) * 0.62) - look * (0.30 * (j % 2))
			all.get_or_add([g.randi() % 3, g.randi() % COLS.size()], []).append([Vector3(s.x, main.walk.height(s.x, s.y), s.y), atan2(look.x, look.y), g.randf(), k])
	for key: Array in all:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Modeles.mesh("piste", "fan_" + ["ours", "lapin", "chat"][key[0]])
		mm.instance_count = all[key].size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = LieuSpecial.neon({"teinte_a": Color(COLS[key[1]][0]), "teinte_b": Color(COLS[key[1]][1]), "lueur_jour": 0.0})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 12, 120))
		add_child(mi)
		for k in all[key].size():
			fans.append([mm, k] + all[key][k])


func act_of(k: int, g: int) -> void:
	## Le char k klaxonne (0), lance ses confettis (1) ou salue (2).
	if k < 0 or k >= floats.size():
		return
	var f := floats[k]
	match g:
		0:
			var far := f.global_position.distance_to(main.cam.cam.global_position)
			Son.play(Char.KLAXONS[f.deco[5]][0], -4.0 - far * 0.45, 1.0)
			f.bounce()
			main.fx.burst("note", f.global_position + Vector3(0, 1.7, 0), 6)
		1:
			Son.play("tir", -9.0 - f.global_position.distance_to(main.cam.cam.global_position) * 0.4, 1.5)
			for s: int in [-1, 1]:
				main.fx.burst(Char.CONFETTIS[f.deco[6]][0], f.global_position + f.global_basis.x * 0.8 * s + Vector3(0, 1.6, 0), 14)
			main.fx.burst("confettis", f.global_position + Vector3(0, 2.1, 0), 22)
		2:
			f.salute()
			main.fx.burst("coeur", f.global_position + Vector3(0, 2.0, 0), 5)
