class_name Regate
extends Node3D
## La régate de Maître Rébus : quatre petits bateaux, huit portes entre deux bouées, et une seule place qui compte.

const PORTES := [Vector2(24, 65), Vector2(42, 75), Vector2(62, 80), Vector2(82, 71), Vector2(72, 87), Vector2(44, 88), Vector2(14, 87), Vector2(-18, 84), Vector2(-40, 75), Vector2(-24, 63)]
const LARGE := 4.6                   ## demi-largeur d'une porte
const PASSE := 5.6                   ## à cette distance de son milieu, on est passé
const VITESSES := [6.10, 5.80, 5.45]   ## celles des trois autres
const COULEURS := [1, 2, 3]

var main: Main
var lost := 0                        ## régates déjà perdues : les autres ralentissent un peu
var gates: Array[Dictionary] = []    ## {p, a, n: [bouée, bouée]}
var racers: Array[Dictionary] = []   ## {moi, nom, n, p, a, v, k, fin, off}
var time := 0.0
var took := 0.0                      ## notre temps, une fois la ligne passée
var running := false
var ui: RegateUI
var _place := 0
var _eye := Vector3.INF
var _yaw := 0.0
var _stop := false
var _asked := false


func run() -> int:
	## Toute la régate, du départ au bilan. Rend la place, ou 0 si l'on a abandonné.
	main._busy = true
	main.mode = Main.Mode.CINEMATIQUE
	main.player.locked = true
	main.player.stop_path()
	main.hud.set_visible_hud(false)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	if main.inside:
		main._leave_room_now()
	_lay()
	_line_up()
	main.wheels.step_off()
	main.inter.only = ["rien"]
	var me: Dictionary = racers[0]
	main.player.teleport(me.p, Vector2(sin(me.a), cos(me.a)))
	main.player.global_position.y = 0.0
	main.player.mount(Navigation.ID, Vehicules.color_of(Navigation.ID))
	main.sea._moor()
	main.player.dir = Vector2(sin(me.a), cos(me.a))
	main.player.rotation.y = me.a
	_yaw = me.a
	ui = RegateUI.new()
	ui.race = self
	ui.quit.connect(_ask)
	main.layer.add_child(ui)
	main.layer.move_child(ui, main.hud.get_index() + 1)
	main.cam.pilot = _camera
	Son.music("musique_course", 0.6)
	await main.voile.open(0.45)
	for k in 3:
		if _stop:
			break
		ui.big(str(3 - k), Color("#ffe08a"), 0.7)
		Son.play("tic", -2.0, 0.9)
		await main._wait(0.75)
	if not _stop:
		ui.big("Partez !", Color("#a8ffb8"), 1.0)
		Son.play("corne", -8.0, 1.25)
		main.drive = _drive
		main.player.locked = false
		running = true
	while not _stop and _place == 0:
		await main.get_tree().process_frame
	running = false
	main.drive = Callable()
	main.player.stick = Vector2.ZERO
	if _place > 0:
		ui.big("Premier !" if _place == 1 else "%de place" % _place, Color("#ffe08a") if _place == 1 else Color("#bfe0ff"), 2.4)
		Son.play("bravo" if _place == 1 else "gong", -3.0)
		if _place == 1:
			main.fx.burst("confettis", main.player.global_position + Vector3(0, 1.6, 0), 50)
			Jeu.stat("regates_gagnees")
		await main._wait(2.2)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	_put_away()
	await main.voile.open(0.45)
	return _place


func stop() -> void:
	_stop = true


func _put_away() -> void:
	## On remet tout en place : le bateau au bord de l'îlot, et le joueur devant la porte.
	main.cam.pilot = Callable()
	main.drive = Callable()
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	for g in gates:
		for n: Node3D in g.n:
			n.queue_free()
	for r in racers:
		if not r.moi and is_instance_valid(r.n):
			r.n.queue_free()
	gates.clear()
	racers.clear()
	main.player.dismount()
	main.inter.only = []
	var P: Dictionary = Large.plan().ilots[Enigmes.LIEU]
	var o := Large.center(Enigmes.LIEU)
	if Navigation.owned():
		Navigation.store().ou = main.sea._berth(Enigmes.LIEU)
	main.sea._moor()
	main.player.locked = false
	main.player.teleport(o + Vector2(P.porte[0], float(P.porte[1]) + 0.4), Vector2(0, -1))
	main.cam.dist = CameraRig.WALK
	main.cam.yaw = 0.2
	main.cam.snap()
	main._busy = false
	main._start_controls()
	main.refresh_action()


# --- le parcours ------------------------------------------------------------------------------------------------------------------------

func _lay() -> void:
	for k in PORTES.size():
		var p: Vector2 = PORTES[k]
		for tries in 12:                 # un quai construit là ? on s'écarte vers le large
			if Navigation.deep(main.walk, p, 5.0):
				break
			p += Vector2(0, 1.5) if p.y < 88.0 else Vector2(3.0, -0.5)
		gates.append({"p": p, "a": 0.0, "n": []})
	for k in gates.size():
		var from: Vector2 = gates[k - 1].p if k > 0 else gates[0].p - Vector2(12, -2)
		var to: Vector2 = gates[k + 1].p if k + 1 < gates.size() else gates[k].p * 2.0 - from
		var d := ((gates[k].p as Vector2) - from).normalized() + (to - (gates[k].p as Vector2)).normalized()
		gates[k].a = atan2(d.x, d.y)
		var side := Vector2(cos(gates[k].a), -sin(gates[k].a))
		for s: float in [-1.0, 1.0]:
			var b := main.sea.decor.piece("bouee")
			var q: Vector2 = gates[k].p + side * s * LARGE
			b.position = Vector3(q.x, 0, q.y)
			b.scale = Vector3.ONE * 1.35
			gates[k].n.append(b)


func _line_up() -> void:
	## Quatre bateaux côte à côte, un peu avant la première porte.
	var a := float(gates[0].a)
	var back := Vector2(sin(a), cos(a))
	var side := Vector2(cos(a), -sin(a))
	var from: Vector2 = gates[0].p - back * 15.0
	var lanes := [1.4, -1.4, 4.2, -4.2]
	from = _free_line(from, back, side, lanes)
	var who: Array = Residents.ids().filter(func(w: String) -> bool: return main.folk.all.has(w) and Habitants.state(w) == "installe")
	who.shuffle()
	for k in 4:
		var p: Vector2 = from + side * float(lanes[k])
		if k == 0:
			racers.append({"moi": true, "nom": Jeu.state.name, "n": main.player, "p": p, "a": a, "v": 0.0, "k": 0, "fin": -1.0, "off": 0.0})
			continue
		var id: String = who[k - 1] if who.size() >= k else ["neree", "clapotine", "samare"][k - 1]
		var n := Node3D.new()
		add_child(n)
		var boat := Vehicules.model(Navigation.ID, COULEURS[k - 1] + (3 if COULEURS[k - 1] == Vehicules.color_of(Navigation.ID) else 0))
		n.add_child(boat)
		var rig := HabitantRig.new()
		boat.add_child(rig)
		rig.build(Db.habitants[id])
		var f: Dictionary = Db.vehicules[Navigation.ID]
		rig.position = Vector3(0, float(f.h), float(f.siege))
		rig.play_loop("sit", 0.0)
		n.position = Vector3(p.x, 0, p.y)
		n.rotation.y = a
		racers.append({"moi": false, "nom": Db.habitants[id].nom, "n": n, "p": p, "a": a, "v": 0.0, "k": 0, "fin": -1.0, "off": [0.0, 1.6, -1.6, 0.6][k], "vite": VITESSES[k - 1]})


func _free_line(from: Vector2, back: Vector2, side: Vector2, lanes: Array) -> Vector2:
	## Tous sur la même ligne, tous à flot, loin du sable et des quais, et la voie libre jusqu'à la première porte. On avance ou l'on se
	## décale autant qu'il le faut, et l'on ne se serre que s'il n'y a pas d'autre place.
	for room: float in [1.8, 1.2, 0.5]:
		for push: float in [0.0, 1.5, 3.0, 4.5, 6.0, 7.5, 9.0]:
			for slip: float in [0.0, 2.5, -2.5, 5.0, -5.0, 7.5, -7.5, 10.0, -10.0]:
				var c := from + back * push + side * slip
				if lanes.all(func(l: float) -> bool:
					var p := c + side * l
					return Navigation.deep(main.walk, p, room) and Navigation.deep(main.walk, p.lerp(gates[0].p, 0.35), room) and Navigation.deep(main.walk, p.lerp(gates[0].p, 0.7), room)):
					return c
	return from + back * 9.0


func done_of(r: Dictionary) -> float:
	## Ce qu'il a parcouru : les portes passées, puis ce qu'il reste jusqu'à la suivante.
	if r.fin >= 0.0:
		return 1000.0 - float(r.fin)
	return float(r.k) + 1.0 - clampf((gates[mini(int(r.k), gates.size() - 1)].p as Vector2).distance_to(r.p) / 40.0, 0.0, 0.99)


func order() -> Array:
	var l := racers.duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return done_of(a) > done_of(b))
	return l


func place_of(r: Dictionary) -> int:
	return order().find(r) + 1


func next_gate() -> Vector3:
	var k := int(racers[0].k)
	return Vector3(gates[k].p.x, 1.0, gates[k].p.y) if k < gates.size() else Vector3.INF


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var t := Time.get_ticks_msec() * 0.001
	for k in gates.size():
		var on := k == int(racers[0].k) if not racers.is_empty() else false
		for n: Node3D in gates[k].n:
			n.position.y = sin(t * 1.2 + k) * 0.05
			n.rotation.z = sin(t * 0.9 + k * 2.0) * 0.08
			n.scale = Vector3.ONE * (1.35 + (0.22 * (0.5 + 0.5 * sin(t * 6.0)) if on else 0.0))
	if racers.is_empty() or _asked:
		return
	racers[0].p = main.player.pos2()
	racers[0].a = main.player.rotation.y
	if running:
		time += delta
	for r in racers:
		if not r.moi:
			_row(r, delta, t)
		if running and int(r.k) < gates.size() and (gates[r.k].p as Vector2).distance_to(r.p) < PASSE:
			r.k = int(r.k) + 1
			if r.moi:
				Son.play("cloche_bouee", -4.0, pow(2.0, [0, 2, 4, 5, 7, 9, 11, 12, 14, 16][mini(int(r.k) - 1, 9)] / 12.0))
				Settings.vibrate(10)
				main.fx.burst("eau", main.player.global_position, 8)
			if int(r.k) >= gates.size():
				r.fin = time
				if r.moi:
					took = time
				if r.moi:
					_place = place_of(r)


func _row(r: Dictionary, delta: float, t: float) -> void:
	## Un rival : il vise la porte suivante, chacun un peu à sa façon.
	var k := mini(int(r.k), gates.size() - 1)
	var a := float(gates[k].a)
	var to: Vector2 = gates[k].p + Vector2(cos(a), -sin(a)) * float(r.off)
	if int(r.k) >= gates.size():
		to = (r.p as Vector2) + Vector2(sin(r.a), cos(r.a)) * 10.0
	var d: Vector2 = to - r.p
	var want := atan2(d.x, d.y)
	var off := absf(angle_difference(r.a, want))
	r.a = lerp_angle(r.a, want, 1.0 - exp(-delta * 2.1)) if running else r.a
	var gap: float = done_of(r) - done_of(racers[0])
	var pace := float(r.vite) - 0.17 * mini(lost, 10)
	pace *= 0.87 if gap > 0.8 else (0.94 if gap > 0.35 else (1.04 if gap < -0.6 else 1.0))      # la course reste serrée
	pace *= 1.0 - clampf(off, 0.0, 1.2) * 0.28
	r.v = move_toward(float(r.v), pace if running and r.fin < 0.0 else 0.0, delta * 2.4)
	var p: Vector2 = r.p + Vector2(sin(r.a), cos(r.a)) * float(r.v) * delta
	for o in racers:                     # deux bateaux ne se montent pas dessus
		if o != r and p.distance_to(o.p) < 2.1:
			p += (p - (o.p as Vector2)).normalized() * delta * 2.2
	if Navigation.deep(main.walk, p, 0.6):
		r.p = p
	else:
		r.p = r.p + Vector2(0, 1) * delta * 2.0
	var n: Node3D = r.n
	n.position = Vector3(r.p.x, sin(t * 1.3 + float(r.off)) * 0.03, r.p.y)
	n.rotation = Vector3(-clampf(float(r.v) / 6.5, 0.0, 1.0) * 0.07 + sin(t * 1.6 + float(r.off)) * 0.02, r.a, sin(t * 1.1 + float(r.off)) * 0.04)


func _drive() -> Vector2:
	## Le manche suit l'écran : en haut, tout droit devant.
	if not running or _asked or ui == null:
		return Vector2.ZERO
	var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	var s := k.limit_length(1.0) if k != Vector2.ZERO else ui.pad.stick
	var f := Vector2(sin(_yaw), cos(_yaw))
	return (Vector2(-f.y, f.x) * s.x - f * s.y).limit_length(1.0)


func _camera(delta: float) -> Array:
	var p := main.player.global_position
	_yaw = lerp_angle(_yaw, main.player.rotation.y, 1.0 - exp(-delta * 1.7))
	var f := Vector3(sin(_yaw), 0, cos(_yaw))
	var want := p - f * 7.4 + Vector3(0, 4.1, 0)
	_eye = want if _eye == Vector3.INF else _eye.lerp(want, 1.0 - exp(-delta * 9.0))
	return [_eye, p + f * 5.0 + Vector3(0, 0.4, 0), 50.0]


func _ask() -> void:
	if _asked or _stop or _place > 0:
		return
	_asked = true
	ui.pad.frozen = true
	var q := Question.new("Abandonner la régate ?", "Maître Rébus t'en proposera une autre quand tu voudras.", "Abandonner", "Continuer")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main.layer.add_child(q)
	main.panel = q
	await q.closed
	main.panel = null
	_asked = false
	if ui:
		ui.pad.frozen = false
	if said.ok:
		_stop = true
