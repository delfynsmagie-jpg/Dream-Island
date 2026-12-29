class_name TrainNuages
extends Node3D
## Le train des nuages : une locomotive de coton et deux nacelles ouvertes. On y monte vraiment, puis il s'en va par le ciel.
## Repère : le bord du quai à y = 0, la voie le long de x, le départ vers +x. Au-delà du quai, la voie monte et tourne vers le large.

const FICHIER := "gare_ciel"
const VOITURES := [["loco", 3.62], ["wagon", 0.0], ["wagon", -3.55]]
const RAIL := -0.55                  ## la voie passe sous le bord du quai : le plancher des nacelles est à sa hauteur
const PLANCHER := 0.57
const SIEGE := Vector3(-0.98, 0.585, 0.0)          ## les pieds posés sur le plancher, assis sur la banquette

var large := -1.0                    ## de quel côté la voie s'éloigne : -1 vers le fond, 1 vers l'avant
var cars: Array[Node3D] = []
var gate: Node3D                     ## la petite porte de la nacelle où l'on monte
var _adv := 0.0
var _t := 0.0
var _puffs: CPUParticles3D
var _mats := {}


func build(side := -1.0) -> void:
	large = side
	_track()
	for c: Array in VOITURES:
		var n := Node3D.new()
		add_child(n)
		_mesh(c[0], n)
		cars.append(n)
	for k in 2:
		var h := _mesh("attelage", cars[k + 1])
		h.position = Vector3(1.80, 0, 0)
	gate = _mesh("portillon", cars[1])
	gate.position = Vector3(-0.42, 0.52, 0.72)
	gate.rotation.y = -1.9
	_smoke()
	_pose()


static func piece(n: String, to: Node3D) -> MeshInstance3D:
	## Une voiture seule, pour le décor.
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh(FICHIER, n)
	mi.layers = 1 | 2
	for i in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(i)
		mi.set_surface_override_material(i, Interieur.cotton() if sm and sm.resource_name == "nuage" else Modeles.objet({"lueur_jour": 0.70, "lueur_force": 0.95}))
	to.add_child(mi)
	return mi


func matter(n: String) -> Material:
	if not _mats.has(n):
		if n == "nuage":
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/nuage.gdshader")
			m.set_shader_parameter("souffle", 0.012)
			_mats[n] = m
		else:
			_mats[n] = Modeles.objet({"lueur_jour": 0.70, "lueur_force": 0.95})
	return _mats[n]


func _mesh(n: String, to: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh(FICHIER, n)
	mi.layers = 1 | 2
	for i in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(i)
		mi.set_surface_override_material(i, matter(sm.resource_name if sm else "objet"))
	to.add_child(mi)
	return mi


# --- la voie ------------------------------------------------------------------------------------------------------------------

func path(s: float) -> Vector3:
	## Un point de la voie, s mètres après le milieu du quai. Droite devant le quai, elle monte ensuite dans le ciel.
	var d := absf(s) - 9.5
	if d <= 0.0:
		return Vector3(s, RAIL, 0)
	var k := clampf(d / 64.0, 0.0, 1.0)
	var up := 25.0 if s > 0.0 else 12.0
	return Vector3(s - signf(s) * k * k * 7.0, RAIL + up * k * k * (3.0 - 2.0 * k), large * 19.0 * pow(k, 2.3))


func at(s: float) -> Transform3D:
	var p := path(s)
	var x := (path(s + 0.25) - path(s - 0.25)).normalized()
	var z := x.cross(Vector3.UP).normalized()
	return Transform3D(Basis(x, z.cross(x), z), p)


func _track() -> void:
	## Deux filets de lumière, posés sur des coussins de nuage.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 74
	for side: float in [-0.60, 0.60]:
		var first := 0 if side < 0.0 else (N + 1) * 4
		for k in N + 1:
			var tr := at(lerpf(-66.0, 73.0, float(k) / N))
			for c: Vector2 in [Vector2(-0.05, -0.05), Vector2(-0.05, 0.03), Vector2(0.05, 0.03), Vector2(0.05, -0.05)]:
				st.set_normal(tr.basis.y)
				st.add_vertex(tr * Vector3(0, c.y, side + c.x))
			if k < N:
				var a := first + k * 4
				for j in 3:
					for v: int in [a + j, a + j + 4, a + j + 1, a + j + 1, a + j + 4, a + j + 5]:
						st.add_index(v)
	var rails := MeshInstance3D.new()
	rails.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#ffedb0")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	rails.material_override = m
	rails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rails.layers = 1 | 2
	add_child(rails)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Modeles.mesh("nuages", "marche")
	var spots := []
	var s := -64.0
	while s < 72.0:
		spots.append(s)
		s += 1.9 if absf(s) < 14.0 else 2.8
	mm.instance_count = spots.size()
	for k in spots.size():
		var tr := at(spots[k])
		mm.set_instance_transform(k, tr.translated_local(Vector3(0, -0.24, 0)) * Transform3D(Basis(Vector3.UP, k * 1.7).scaled(Vector3(1.0, 0.9, 1.25) * (0.92 + 0.14 * sin(k * 2.3))), Vector3.ZERO))
	var beds := MultiMeshInstance3D.new()
	beds.multimesh = mm
	beds.material_override = matter("nuage")
	beds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beds.layers = 1 | 2
	add_child(beds)


func _smoke() -> void:
	## La cheminée souffle de petits nuages.
	_puffs = CPUParticles3D.new()
	_puffs.amount = 9
	_puffs.lifetime = 2.6
	_puffs.position = Vector3(1.05, 2.15, 0)
	_puffs.direction = Vector3(-0.35, 1, 0)
	_puffs.spread = 14.0
	_puffs.gravity = Vector3(0, 0.12, 0)
	_puffs.initial_velocity_min = 0.45
	_puffs.initial_velocity_max = 0.75
	_puffs.scale_amount_min = 0.55
	_puffs.scale_amount_max = 1.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0.25))
	c.add_point(Vector2(0.35, 1.0))
	c.add_point(Vector2(1, 0.0))
	_puffs.scale_amount_curve = c
	var ball := SphereMesh.new()
	ball.radius = 0.20
	ball.height = 0.34
	ball.radial_segments = 10
	ball.rings = 6
	_puffs.mesh = ball
	_puffs.material_override = matter("nuage")
	cars[0].add_child(_puffs)


# --- rouler -------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_pose()


func _pose() -> void:
	for k in cars.size():
		var tr := at(float(VOITURES[k][1]) + _adv)
		tr.origin.y += sin(_t * 1.6 + k * 1.3) * 0.018
		cars[k].transform = tr


func advance(d: float) -> void:
	_adv = d
	_pose()


func seat() -> Transform3D:
	## Où l'on est assis, dans la nacelle du milieu : l'endroit et le sens de la marche.
	return cars[1].global_transform * Transform3D(Basis.IDENTITY, SIEGE)


func step() -> Vector3:
	## Sur le quai, devant la petite porte.
	return global_transform * (path(0.0) + Vector3(0, -RAIL, 1.55))


func ride(main: Main, first := false, bye: HabitantRig = null) -> void:
	## Tout le départ : on s'avance, on saute dans la nacelle, la porte se referme, coup de sifflet, et le train monte dans le ciel.
	## La main reste au jeu d'un bout à l'autre ; celui qui appelle ferme ensuite le voile et change de carte.
	var pl := main.player
	main.wheels.step_off()
	main.hud.set_visible_hud(false)
	var from := step()
	if pl.pos2().distance_to(Vector2(from.x, from.z)) > 7.0:
		await main.voile.close(0.35)
		pl.teleport(Vector2(from.x, from.z) + Vector2(global_transform.basis.z.x, global_transform.basis.z.z) * 0.8, -Vector2(global_transform.basis.z.x, global_transform.basis.z.z))
		main.cam.snap()
		await main.voile.open(0.35)
	pl.locked = false
	pl.follow(PackedVector2Array([Vector2(from.x, from.z)]))
	var t0 := Time.get_ticks_msec()
	while not pl.path.is_empty() and Time.get_ticks_msec() - t0 < 2600:
		await main.get_tree().process_frame
	pl.stop_path()
	pl.locked = true
	var right := global_transform.basis.x
	var out := global_transform.basis.z * -signf(large)
	var eye := seat().origin + Vector3(0, 0.4, 0)
	main.cam.set_shot(eye + right * 3.1 + out * 5.0 + Vector3(0, 1.75, 0), eye + right * 0.55 + Vector3(0, 0.05, 0), 42.0)
	# un petit bond par-dessus le marchepied, et l'on s'assied dans le sens de la marche
	var mid := cars[1].global_transform * Vector3(0.0, PLANCHER, 0.1)
	pl.face_toward(mid)
	Son.play("saut", -6.0, 1.1)
	await pl.hop(Vector2(mid.x, mid.z), mid.y, 0.32, 0.46)
	pl.aloft = false
	var s := seat()
	pl.sit_at(s.origin, Vector2(s.basis.x.x, s.basis.x.z))
	pl.avatar.set_expression("rieur", 8.0)
	var shut := main.create_tween()
	shut.tween_property(gate, "rotation:y", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await shut.finished
	Son.play("declic", -5.0, 0.9)
	Son.play("train_ciel", -2.0)
	await main._wait(0.55)
	# le train s'ébranle : la caméra le regarde partir, puis s'envole à côté de lui
	var long := 6.4 if first else 5.2
	var go := create_tween()             # au train, pas au jeu : à l'arrivée le monde change, et l'animation s'arrête avec lui
	go.tween_method(func(k: float) -> void:
		advance(58.0 * k)
		var q := seat()
		pl.global_position = q.origin
		pl._y = q.origin.y
		pl.dir = Vector2(q.basis.x.x, q.basis.x.z).normalized()
		pl.rotation.y = atan2(pl.dir.x, pl.dir.y), 0.0, 1.0, long).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await main._wait(0.5)
	if is_instance_valid(bye):
		bye.set_expression("rieur")
		bye.play_action("wave")
	await main._wait(0.85)
	var clock := {"t": 0.0}
	var here := main.cam.cam.global_position
	var there := main.cam.cam.global_transform * Vector3(0, 0, -6.0)
	var fov := main.cam.cam.fov
	main.cam.pilot = func(delta: float) -> Array:
		clock.t += delta
		var k := smoothstep(0.0, 1.0, clampf(clock.t / 1.5, 0.0, 1.0))
		var q := seat()
		var goal := q.origin + q.basis.x * 3.6 + out * 4.2 + Vector3(0, 2.0, 0)
		return [here.lerp(goal, k), there.lerp(q.origin + q.basis.x * 0.7 + Vector3(0, 0.62, 0), k), lerpf(fov, 47.0, k)]
	await main._wait(long - 1.35 - 1.0)


func done(main: Main) -> void:
	## Le voile est fermé : tout reprend sa place.
	main.cam.pilot = Callable()
	main.cam.clear_shot(true)
	main.player.stand_up()
