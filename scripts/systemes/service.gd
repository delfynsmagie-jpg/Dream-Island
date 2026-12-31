class_name Service
extends Node
## Le service à La Casserole d'Étoiles. Des clients entrent, s'installent et commandent ; on prend le bon plat au bar, et on le porte à la bonne table.
## Tout se joue du bout du doigt : toucher un plat, toucher un client. Les gestes se suivent dans l'ordre où on les a demandés.

signal served(at: Vector3, tip: int)
signal refused(at: Vector3)
signal lost(at: Vector3)
signal ended

enum Pas { ENTRE, REGARDE, ATTEND, MANGE, SORT }

const PLATS := ["pizza", "salade_composee", "soupe_courge", "gateau_etoile", "limonade"]
## apprenti, confirmé, maître : clients, durée, patience, plats à la carte, place sur le plateau
const RANGS := [[8, 88.0, 34.0, 3, 2], [12, 94.0, 29.0, 4, 3], [17, 100.0, 24.0, 5, 3]]
const FILE := 5                      ## gestes que l'on peut demander d'avance
const VITE := 1.35

var main: Main
var room: Interieur
var rank := 0
var clients: Array = []              ## {rig, inter, qui, plat, pas, t, max, chemin, k}
var tray: Array = []
var jobs: Array = []                 ## ["plat", id] ou ["client", fiche]
var t := 0.0
var running := false
var points := 0.0
var done := 0
var gone := 0
var came := 0
var tips := 0
var bar := Vector2.ZERO              ## où l'on prend les plats, dans le monde

var _rng := RandomNumberGenerator.new()
var _who: Array = []
var _next := 0.0
var _busy := 0.0
var _hidden: Array = []


func setup(m: Main, r: int) -> void:
	main = m
	room = m.room
	rank = r
	_rng.randomize()
	var o := Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	bar = room.walk.free_spot(o + Vector2(-1.55, -1.35))
	_who = Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.townie(w) and not Citadins.keeper(w))
	_who.shuffle()
	# les vrais clients laissent leur place le temps du service
	for v in main.folk.guests:
		if v.visible:
			_hidden.append(v)
			v.visible = false


func total() -> int:
	return RANGS[rank][0]


func duration() -> float:
	return RANGS[rank][1]


func patience() -> float:
	return float(RANGS[rank][2])


func tip_for(_c: Dictionary, q: float) -> int:
	return roundi(q * 4.0)


func menu() -> Array:
	return PLATS.slice(0, RANGS[rank][3])


func room_on_tray() -> int:
	return RANGS[rank][4]


func seats() -> Array:
	return room.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "assise" and i.data.has("at"))


func go() -> void:
	running = true
	_next = 0.2


func _exit_tree() -> void:
	for v in _hidden:
		if is_instance_valid(v):
			v.visible = true
	for c: Dictionary in clients:
		if is_instance_valid(c.rig):
			c.rig.queue_free()


# --- les clients ----------------------------------------------------------------------------------------------------------------------

func _enter() -> void:
	var used := clients.map(func(c: Dictionary) -> Interactable: return c.inter)
	var free := seats().filter(func(i: Interactable) -> bool: return i not in used)
	if free.is_empty() or _who.is_empty():
		return
	var i: Interactable = free[_rng.randi() % free.size()]
	var w: String = _who.pop_front()
	_who.append(w)
	var r := HabitantRig.new()
	main.add_child(r)
	r.build(Db.habitants[w])
	r.dress(Saison.of())
	var d := room.door
	r.global_position = Vector3(d.x, room.walk.height(d.x, d.y), d.y)
	var pts := room.walk.find_path(d, room.walk.free_spot(i.data.at))
	clients.append({"rig": r, "inter": i, "qui": w, "plat": menu()[_rng.randi() % menu().size()], "pas": Pas.ENTRE, "t": 0.0, "max": patience(), "chemin": pts, "k": 0})
	came += 1


func _walk(c: Dictionary, delta: float) -> bool:
	## Avance sur son chemin ; vrai une fois arrivé.
	var r: HabitantRig = c.rig
	var pts: PackedVector2Array = c.chemin
	if c.k >= pts.size():
		return true
	var p := Vector2(r.global_position.x, r.global_position.z)
	var d := pts[c.k] - p
	var step := 2.1 * delta
	if d.length() <= step:
		p = pts[c.k]
		c.k += 1
	else:
		p += d.normalized() * step
		r.rotation.y = lerp_angle(r.rotation.y, atan2(d.x, d.y), 1.0 - exp(-delta * 10.0))
	r.global_position = Vector3(p.x, room.walk.height(p.x, p.y), p.y)
	r.play_loop("walk", 0.15, 1.1)
	return c.k >= pts.size()


func _sit(c: Dictionary) -> void:
	var i: Interactable = c.inter
	var r: HabitantRig = c.rig
	r.global_position = Vector3(i.data.at.x, float(i.data.y), i.data.at.y)
	r.rotation.y = atan2(i.data.face.x, i.data.face.y)
	r.play_loop("sit", 0.15)


func head(c: Dictionary) -> Vector3:
	return (c.rig as Node3D).global_position + Vector3(0, 1.32, 0)


func _process(delta: float) -> void:
	if not running:
		return
	delta = minf(delta, 0.06)
	t += delta
	_next -= delta
	if _next <= 0.0 and came < total() and t < duration() - 14.0:
		_enter()
		_next = (duration() - 20.0) / total() * _rng.randf_range(0.7, 1.15)
	for k in range(clients.size() - 1, -1, -1):
		var c: Dictionary = clients[k]
		c.t += delta
		match c.pas:
			Pas.ENTRE:
				if _walk(c, delta):
					_sit(c)
					c.pas = Pas.REGARDE
					c.t = 0.0
			Pas.REGARDE:
				if c.t > 0.7:
					c.pas = Pas.ATTEND
					c.t = 0.0
					Son.play("tic", -8.0, 1.4)
			Pas.ATTEND:
				if c.t > c.max:
					gone += 1
					lost.emit(head(c))
					(c.rig as HabitantRig).set_expression("pensif", 5.0)
					_away(c)
			Pas.MANGE:
				if c.t > 5.0:
					_away(c)
			Pas.SORT:
				if _walk(c, delta):
					c.rig.queue_free()
					clients.remove_at(k)
	_work(delta)
	if t >= duration() or came >= total() and clients.all(func(c: Dictionary) -> bool: return c.pas == Pas.SORT or c.pas == Pas.MANGE):
		running = false
		ended.emit()


func _away(c: Dictionary) -> void:
	jobs = jobs.filter(func(j: Array) -> bool: return not (j[0] == "client" and is_same(j[1], c)))
	c.pas = Pas.SORT
	c.k = 0
	var at := room.walk.free_spot(c.inter.data.at)
	c.chemin = room.walk.find_path(at, room.door)


# --- le serveur -----------------------------------------------------------------------------------------------------------------------

func ask_dish(id: String) -> bool:
	## Prendre ce plat au bar, quand on y sera.
	var coming := jobs.filter(func(j: Array) -> bool: return j[0] == "plat").size()
	if not running or jobs.size() >= FILE or tray.size() + coming >= room_on_tray() + jobs.filter(func(j: Array) -> bool: return j[0] == "client").size():
		return false
	jobs.append(["plat", id])
	return true


func ask_client(c: Dictionary) -> bool:
	if not running or c.pas not in [Pas.ATTEND, Pas.REGARDE] or jobs.size() >= FILE or jobs.any(func(j: Array) -> bool: return j[0] == "client" and is_same(j[1], c)):
		return false
	jobs.append(["client", c])
	return true


func drop(k: int) -> void:
	## Repose un plat pris par erreur.
	if k < tray.size():
		tray.remove_at(k)
		Son.play("ui_fermer", -10.0)


func _spot_of(j: Array) -> Vector2:
	if j[0] == "plat":
		return bar
	return room.walk.free_spot(j[1].inter.data.at)


func _work(delta: float) -> void:
	var pl := main.player
	pl.pace = VITE
	_busy -= delta
	if _busy > 0.0 or jobs.is_empty():
		return
	var j: Array = jobs[0]
	var goal := _spot_of(j)
	if pl.pos2().distance_to(goal) > 0.42:
		if pl.path.is_empty() and not pl.go_to(goal):
			pl.teleport(goal)
		return
	pl.stop_path()
	jobs.pop_front()
	_busy = 0.22
	if j[0] == "plat":
		if tray.size() >= room_on_tray():
			return
		tray.append(j[1])
		pl.face_toward(Interieur.ORIGIN + Vector3(-3.0, 0, -2.4))
		pl.avatar.play_action("pickup")
		Son.play("prendre", -8.0, 1.1)
		return
	var c: Dictionary = j[1]
	if c.pas not in [Pas.ATTEND, Pas.REGARDE]:
		return
	pl.face_toward(c.rig.global_position)
	var k := tray.find(c.plat)
	if k < 0:
		refused.emit(head(c))
		Son.play("refus", -9.0)
		return
	tray.remove_at(k)
	var left := clampf(1.0 - c.t / c.max, 0.0, 1.0) if c.pas == Pas.ATTEND else 1.0
	var q := clampf(0.55 + left * 0.75, 0.0, 1.0)
	points += q
	done += 1
	var tip := tip_for(c, q)
	tips += tip
	c.pas = Pas.MANGE
	c.t = 0.0
	(c.rig as HabitantRig).set_expression("rieur", 5.0)
	(c.rig as HabitantRig).play_action("nod")
	pl.avatar.play_action("give")
	Son.play("songes", -7.0, 1.0 + 0.04 * (done % 6))
	served.emit(head(c), tip)


func score() -> float:
	return clampf(points / total(), 0.0, 1.0)


func lines() -> Array:
	var l := [["manger", "%d client%s servi%s sur %d" % [done, "s" if done > 1 else "", "s" if done > 1 else "", total()]], ["songe", "%d piécettes de pourboires" % tips]]
	if gone > 0:
		l.append(["chrono", "%d parti%s sans manger" % [gone, "s" if gone > 1 else ""]])
	return l
