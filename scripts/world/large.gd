class_name Large
extends Node3D
## La mer autour de l'île : ce que portent les cinq îlots, les huit bouées du tour, les bouteilles, les dauphins.
## Les îlots eux-mêmes sont dans le relief ; ici, on pose ce qui s'y trouve. Tout vient de tools/art/mer.py (data/mer.json, mer.glb).

const LUEUR := Color("#ffe9a8")
const LAMPE := 4.98                  ## hauteur de la lampe du phare
const SEEN := 78.0                   ## au-delà, on ne dessine plus les petites choses des îlots

static var _plan := {}

var main: Main
var palms := {}                      ## « 0 »… -> Node3D
var buoys: Array[Node3D] = []
var birds: Array[Dictionary] = []    ## macareux : {n, home, to, from, k, wait, yaw}
var bottles := {}                    ## numéro -> Node3D
var lit := false
var watching := 0.0                  ## Mamie Écaille a les yeux ouverts, encore tant de secondes
var head: Node3D

var _beam: MeshInstance3D
var _beam_mat: ShaderMaterial
var _lamp_mat: ShaderMaterial
var _force := 0.0
var _faces: Array[MeshInstance3D] = []
var _dolphins: Array[Dictionary] = []
var _t := 0.0


static func plan() -> Dictionary:
	if _plan.is_empty():
		_plan = Db.read_json("res://data/mer.json")
	return _plan


static func center(id: String) -> Vector2:
	var c: Dictionary = plan().ilots[id]
	return Vector2(c.x, c.z)


static func islet_at(p: Vector2, more := 0.0) -> String:
	## L'îlot où se trouve ce point, ou « ».
	for id: String in plan().ilots:
		if p.distance_to(center(id)) < float(plan().ilots[id].r) * 1.15 + more:
			return id
	return ""


# --- mise en place --------------------------------------------------------------------------------------------------------

func build(m: Main) -> void:
	main = m
	name = "Large"
	var P := plan()
	for id: String in P.ilots:
		var c: Dictionary = P.ilots[id]
		var o := center(id)
		for q: Array in c.poses:
			var at := o + Vector2(q[1], q[2])
			var n := piece(q[0])
			n.position = Vector3(at.x, 0.0 if q[0] == "tortue" else m.data.height(at.x, at.y), at.y)
			n.rotation.y = deg_to_rad(q[3])
			n.scale = Vector3.ONE * float(q[4])
			if q[0] != "phare":
				n.visibility_range_end = SEEN
		for q: Array in c.murs:
			if q.size() == 3:
				m.walk.add_circle(o.x + q[0], o.y + q[1], q[2])
			else:
				m.walk.add_box(o.x + q[0], o.y + q[1], q[2], q[3], deg_to_rad(q[4]))
	var o := center("palmiers")
	for k in P.ilots.palmiers.palmiers.size():
		var q: Array = P.ilots.palmiers.palmiers[k]
		var n := Node3D.new()
		add_child(n)
		n.position = m.world.ground_pos(o.x + q[0], o.y + q[1])
		n.rotation.y = deg_to_rad(q[2])
		n.scale = Vector3.ONE * float(q[3])
		m.world._plant(n, "palmier")
		m.walk.add_circle(n.position.x, n.position.z, 0.26 * float(q[3]))
		palms[str(k)] = n
	_lighthouse()
	_turtle()
	_puffins()
	for b: Array in P.bouees:
		var n := piece("bouee")
		n.position = Vector3(b[0], 0, b[1])
		buoys.append(n)


func piece(mesh: String, mat: Material = null, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = mesh.capitalize().replace(" ", "")
	mi.mesh = Modeles.mesh("mer", mesh)
	mi.material_override = mat if mat else main.world.objet_mat
	mi.layers = 1 | 2
	(parent if parent else self).add_child(mi)
	return mi


func _lighthouse() -> void:
	var c: Dictionary = plan().ilots.phare
	var q: Array = c.poses[0]
	var at := center("phare") + Vector2(q[1], q[2])
	var y := main.data.height(at.x, at.y)
	_lamp_mat = Modeles.objet({"lueur": LUEUR, "lueur_jour": 0.0, "lueur_force": 0.0})
	var l := piece("lampe", _lamp_mat)
	l.position = Vector3(at.x, y, at.y)
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = preload("res://shaders/faisceau.gdshader")
	_beam_mat.set_shader_parameter("force", 0.0)
	_beam = piece("faisceau", _beam_mat)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position = Vector3(at.x, y + LAMPE, at.y)
	main.lights.put("phare", _beam.position, LUEUR, 0.0, 16.0)


func shine(on: bool, now := false) -> void:
	## Le vieux phare s'allume, tout doucement, ou l'était déjà.
	lit = on
	if now:
		_force = 1.0 if on else 0.0


func _turtle() -> void:
	head = Node3D.new()
	add_child(head)
	var c: Array = plan().ilots.tortue.tete
	var o := center("tortue")
	head.position = Vector3(o.x + c[0], 0, o.y + c[1] + 2.3)      # elle tourne la tête autour du cou, pas du nez
	for n: String in ["tete_dort", "tete_veille"]:
		var mi := piece(n, null, head)
		mi.position = Vector3(0, 0, -2.3)
		mi.visibility_range_end = SEEN
		_faces.append(mi)
	_faces[1].visible = false


func _puffins() -> void:
	var o := center("macareux")
	var k := 0
	for q: Array in plan().ilots.macareux.nids:
		var at := main.world.ground_pos(o.x + q[0], o.y + q[1])
		var nest := piece("nid")
		nest.position = at + Vector3(0, -0.01, 0)
		nest.rotation.y = k * 1.7
		nest.visibility_range_end = 40.0
		var n := piece("macareux")
		n.position = at + Vector3(0, 0.03, 0)
		n.rotation.y = k * 2.1
		n.scale = Vector3.ONE * (1.05 + 0.07 * (k % 3))
		n.visibility_range_end = 48.0
		birds.append({"n": n, "home": Vector2(at.x, at.z), "from": Vector2(at.x, at.z), "to": Vector2(at.x, at.z), "k": 1.0, "wait": 1.0 + k * 0.9, "yaw": k * 2.1})
		k += 1


# --- à chaque image ---------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if main == null or not is_visible_in_tree():
		return
	delta = minf(delta, 0.05)
	_t += delta
	for k in buoys.size():
		var b := buoys[k]
		var ring := maxf(0.0, float(b.get_meta("sonne", 0.0)) - delta)
		b.set_meta("sonne", ring)
		b.position.y = sin(_t * 1.35 + k * 1.9) * 0.05
		b.rotation = Vector3(sin(_t * 1.1 + k) * 0.05 + sin(ring * 13.0) * 0.16 * ring, k * 0.8, cos(_t * 0.9 + k * 2.0) * 0.05)
	for k: Variant in bottles:
		var n: Node3D = bottles[k]
		n.position.y = 0.02 + sin(_t * 1.7 + float(k) * 2.3) * 0.045
		n.rotation.y += delta * 0.12
		n.rotation.z = sin(_t * 1.3 + float(k)) * 0.12
	# le phare
	_force = move_toward(_force, 1.0 if lit else 0.0, delta * 0.35)
	var dark := smoothstep(0.2, 0.7, main.day.night)
	_beam.visible = _force > 0.01 and dark > 0.01
	_beam.rotation.y += delta * 0.42
	_beam_mat.set_shader_parameter("force", _force)
	_lamp_mat.set_shader_parameter("lueur_jour", 0.55 * _force)
	_lamp_mat.set_shader_parameter("lueur_force", _force)
	main.lights.set_energy("phare", 2.4 * _force)
	# Mamie Écaille respire ; réveillée, elle regarde qui est là
	watching = maxf(0.0, watching - delta)
	_faces[0].visible = watching <= 0.0
	_faces[1].visible = watching > 0.0
	head.position.y = sin(_t * 0.55) * 0.06
	var want := 0.0
	if watching > 0.0:
		var d := main.player.global_position - head.global_position
		want = clampf(angle_difference(PI, atan2(d.x, d.z)), -0.95, 0.95)
	head.rotation.y = lerp_angle(head.rotation.y, want, 1.0 - exp(-delta * 2.2))
	if main.player.pos2().distance_to(center("macareux")) < 46.0:
		for b in birds:
			_hop(b, delta)
	for k in range(_dolphins.size() - 1, -1, -1):
		if not _leap(_dolphins[k], delta):
			_dolphins[k].n.queue_free()
			_dolphins.remove_at(k)


func ring(k: int) -> void:
	buoys[k].set_meta("sonne", 1.0)


func _hop(b: Dictionary, delta: float) -> void:
	## Un macareux : il regarde qui passe, sautille près de son nid, et s'écarte si l'on court.
	var n: Node3D = b.n
	if b.k < 1.0:
		b.k = minf(1.0, b.k + delta / 0.38)
		var q: Vector2 = (b.from as Vector2).lerp(b.to, b.k)
		n.position = Vector3(q.x, main.data.height(q.x, q.y) + 0.02 + sin(b.k * PI) * 0.30, q.y)
	else:
		b.wait -= delta
		var p := main.player.pos2()
		var at := Vector2(n.position.x, n.position.z)
		var near := at.distance_to(p)
		if near < 5.5:
			b.yaw = atan2(p.x - at.x, p.y - at.y)
		var scared := near < 2.0 and main.player.speed > 2.4
		if scared or b.wait <= 0.0:
			b.wait = randf_range(1.6, 5.0)
			var goal: Vector2 = at + (at - p).normalized() * 1.5 if scared else (b.home as Vector2) + Vector2.from_angle(randf() * TAU) * randf_range(0.2, 0.9)
			if near > 5.5:
				b.yaw = atan2(goal.x - at.x, goal.y - at.y)
			if not main.walk.blocked(goal, 0.2) and goal.distance_to(center("macareux")) < 5.6:
				b.from = at
				b.to = goal
				b.k = 0.0
				if near < 9.0 and randf() < (0.9 if scared else 0.3):
					Son.play("macareux", -11.0, randf_range(0.92, 1.12))
	n.rotation = Vector3(0, lerp_angle(n.rotation.y, float(b.yaw), 1.0 - exp(-delta * 6.0)), sin(_t * 2.1 + float(b.home.x)) * 0.05)


# --- les dauphins ----------------------------------------------------------------------------------------------------------------

func dolphins(p: Vector2, dir: Vector2) -> void:
	## Deux ou trois dauphins escortent le bateau quelques instants.
	for k in randi_range(2, 3):
		var side := (1.0 if k % 2 == 0 else -1.0) * (3.0 + 1.3 * k)
		var n := piece("dauphin")
		n.scale = Vector3.ONE * randf_range(0.92, 1.12)
		var s := {"n": n, "p": p - dir * (4.0 + k * 1.4) + dir.orthogonal() * side, "d": dir, "t": -0.35 * k, "v": 6.6 + 0.3 * k, "left": randi_range(4, 6), "up": false}
		n.visible = false
		_dolphins.append(s)


func escorted() -> bool:
	return not _dolphins.is_empty()


func _leap(s: Dictionary, delta: float) -> bool:
	const AIR := 1.05
	const UNDER := 0.62
	s.t += delta
	s.p += (s.d as Vector2) * float(s.v) * delta
	var n: Node3D = s.n
	var u := fposmod(float(s.t), AIR + UNDER) / AIR
	var up: bool = float(s.t) > 0.0 and u < 1.0 and Navigation.deep(main.walk, s.p, 0.6)
	if up != s.up:
		s.up = up
		main.fx.burst("eau", Vector3(s.p.x, 0.08, s.p.y), 10)
		if main.player.pos2().distance_to(s.p) < 16.0:
			Son.play("plouf" if randf() < 0.72 else "dauphin", -14.0, randf_range(1.0, 1.3))
		if not up:
			s.left -= 1
	n.visible = up
	if up:
		var y := sin(u * PI) * 1.25 - 0.30
		n.global_position = Vector3(s.p.x, y, s.p.y)
		n.rotation = Vector3(-cos(u * PI) * 0.95, atan2(s.d.x, s.d.y), 0)
	return int(s.left) > 0


# --- les bouteilles ---------------------------------------------------------------------------------------------------------------

func float_bottles(spots: Dictionary) -> void:
	for k: Variant in bottles.keys():
		if not spots.has(k):
			bottles[k].queue_free()
			bottles.erase(k)
	for k: Variant in spots:
		if not bottles.has(k):
			var n := piece("bouteille")
			n.scale = Vector3.ONE * 1.5
			n.position = Vector3(spots[k].x, 0, spots[k].y)
			n.visibility_range_end = 60.0
			bottles[k] = n
