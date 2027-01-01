class_name Service
extends Node
## Le service dans un restaurant. Des clients entrent, s'installent et commandent. On marche soi-même, et la caméra reste près de soi, comme
## partout ailleurs : au bar, le plateau se remplit tout seul des plats que l'on attend ; on s'approche du client, et il est servi. Aucun bouton.
## À La Casserole d'Étoiles, c'est Cumin qui cuisine ; dans son propre restaurant, on cuisine aussi (voir ServiceMaison).

signal served(at: Vector3, tip: int)
signal lost(at: Vector3)
signal said(text: String, at: Vector3, col: Color)
signal ended

enum Pas { ENTRE, REGARDE, ATTEND, MANGE, SORT }

const PLATS := ["pizza", "salade_composee", "soupe_courge", "gateau_etoile", "limonade"]
## apprenti, confirmé, maître : clients, durée, patience, plats à la carte, place sur le plateau
const RANGS := [[8, 100.0, 42.0, 3, 2], [12, 112.0, 37.0, 4, 3], [17, 124.0, 33.0, 5, 3]]
const VITE := 1.22
const AU_BAR := 1.15                 ## mètres : on est au bar
const AU_CLIENT := 1.25              ## et assez près de quelqu'un pour le servir
const PRIS := 0.26                   ## secondes entre deux plats que l'on prend, ou que l'on pose

var main: Main
var room: Interieur
var rank := 0
var clients: Array = []              ## {rig, inter, qui, plat, pas, t, max, chemin, k}
var tray: Array = []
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
var _hand := 0.0
var _hidden: Array = []
var _mains: Mains
var _dish: Node3D                    ## le plateau que l'on porte
var _plates: Array[MeshInstance3D] = []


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
	_mains = Mains.of(main.player.avatar)
	_dish = Node3D.new()
	main.player.add_child(_dish)
	_dish.visible = false
	var p := MeshInstance3D.new()
	p.mesh = Modeles.mesh("cuisine_resto", "plateau")
	p.material_override = Modeles.objet()
	p.scale = Vector3.ONE * 0.86
	_dish.add_child(p)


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
	if is_instance_valid(_dish):
		_dish.queue_free()
	if is_instance_valid(_mains):
		_mains.rest()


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


func waiting() -> Array:
	## Ceux qui ont commandé et n'ont pas encore leur plat, le premier arrivé d'abord.
	return clients.filter(func(c: Dictionary) -> bool: return c.pas in [Pas.ATTEND, Pas.REGARDE])


func _process(delta: float) -> void:
	if not running:
		_carry(delta)
		return
	delta = minf(delta, 0.06)
	t += delta
	_next -= delta
	if _next <= 0.0 and came < total() and t < duration() - patience() * 0.4:
		_enter()
		_next = (duration() - patience() * 0.6) / total() * _rng.randf_range(0.7, 1.15)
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
	_carry(delta)
	if t >= duration() or came >= total() and clients.all(func(c: Dictionary) -> bool: return c.pas == Pas.SORT or c.pas == Pas.MANGE):
		running = false
		ended.emit()


func _away(c: Dictionary) -> void:
	c.pas = Pas.SORT
	c.k = 0
	var at := room.walk.free_spot(c.inter.data.at)
	c.chemin = room.walk.find_path(at, room.door)


# --- le serveur -----------------------------------------------------------------------------------------------------------------------

func _work(delta: float) -> void:
	main.player.pace = VITE
	_hand -= delta
	if _hand > 0.0:
		return
	if not _serve():
		_fill()


func _serve() -> bool:
	## Le client le plus proche qui attend un plat du plateau : il est servi.
	var at := main.player.pos2()
	var best := {}
	var bd := AU_CLIENT
	for c: Dictionary in waiting():
		var d := at.distance_to(c.inter.data.at)
		if d < bd and c.plat in tray:
			bd = d
			best = c
	if best.is_empty():
		return false
	_give(best)
	return true


func _give(c: Dictionary) -> void:
	var pl := main.player
	_hand = PRIS
	tray.remove_at(tray.find(c.plat))
	_show_tray()
	var left := clampf(1.0 - c.t / c.max, 0.0, 1.0) if c.pas == Pas.ATTEND else 1.0
	var q := clampf(0.55 + left * 0.75, 0.0, 1.0) * _care(c.plat)
	points += minf(q, 1.0)
	done += 1
	var tip := tip_for(c, q)
	tips += tip
	c.pas = Pas.MANGE
	c.t = 0.0
	(c.rig as HabitantRig).set_expression("rieur", 5.0)
	(c.rig as HabitantRig).play_action("nod")
	_set_down(c)
	pl.avatar.set_expression("content", 1.5)
	Son.play("songes", -7.0, 1.0 + 0.04 * (done % 6))
	served.emit(head(c), tip)


func _care(_dish_: String) -> float:
	return 1.0                           ## le soin mis à cuisiner ce plat (voir ServiceMaison)


func _set_down(c: Dictionary) -> void:
	## Le plat arrive sur la table, devant le client, et s'en va avec lui.
	var i: Interactable = c.inter
	var at := Vector3(i.data.at.x, 0, i.data.at.y) + Vector3(i.data.face.x, 0, i.data.face.y).normalized() * 0.46
	var mi := _plate(c.plat, 0.21)
	room.add_child(mi)
	mi.global_position = _dish.global_position
	var top := Vector3(at.x, _table_top(at), at.z)
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", top, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(3.6)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(mi.queue_free)


func _table_top(at: Vector3) -> float:
	## Hauteur de la table qui est là.
	for id: String in room.poses.store:
		var o: Dictionary = room.poses.store[id]
		if String(o.i).begins_with("table"):
			var c := room.poses.transform_of(o).origin
			if Vector2(c.x - at.x, c.z - at.z).length() < 0.9:
				return c.y + float(Db.items[o.i].get("surface", Db.items[o.i].h))
	return Interieur.ORIGIN.y + 0.45


func missing() -> Array:
	## Les plats qu'il manque encore sur le plateau, le plus pressé d'abord.
	var have := tray.duplicate()
	var out := []
	for c: Dictionary in waiting():
		if c.plat in have:
			have.remove_at(have.find(c.plat))
		else:
			out.append(c.plat)
	return out


func _fill() -> void:
	## Au bar : ce que l'on attend vient sur le plateau, et ce que plus personne n'attend repart.
	if main.player.pos2().distance_to(bar) > AU_BAR:
		return
	var want := waiting().map(func(c: Dictionary) -> String: return c.plat)
	for d: String in tray:
		if tray.count(d) > want.count(d):
			tray.remove_at(tray.find(d))
			_hand = PRIS * 0.6
			_show_tray()
			Son.play("ui_fermer", -12.0)
			return
	var l := missing()
	if l.is_empty() or tray.size() >= room_on_tray():
		return
	_take(l[0])


func state_of(c: Dictionary) -> String:
	## Où en est la commande de ce client : « » ou « plateau » ; chez soi, il y a aussi la cuisine.
	var k := waiting().filter(func(o: Dictionary) -> bool: return o.plat == c.plat).map(func(o: Dictionary) -> String: return o.qui).find(c.qui)
	return "plateau" if k < tray.count(c.plat) else ""


func goal() -> Dictionary:
	## Où aller maintenant : {la: un endroit du monde, ic: un pictogramme}, ou rien.
	for c: Dictionary in waiting():
		if c.plat in tray:
			return {"la": head(c) + Vector3(0, 0.3, 0), "ic": "cloche"}
	if not missing().is_empty() and main.player.pos2().distance_to(bar) > AU_BAR:
		return {"la": Vector3(bar.x, Interieur.ORIGIN.y + 1.15, bar.y), "ic": "toque"}
	return {}


func _take(d: String) -> void:
	tray.append(d)
	_hand = PRIS
	_show_tray()
	Son.play("prendre", -8.0, 1.0 + 0.08 * tray.size())


# --- ce que l'on porte ----------------------------------------------------------------------------------------------------------------

static func _plate(d: String, wide: float) -> MeshInstance3D:
	## Un plat, en vrai, à la bonne taille.
	var mi := Modeles.show(d)
	var b := mi.mesh.get_aabb().size
	var k := wide / maxf(maxf(b.x, b.z), 0.01)
	mi.scale = Vector3.ONE * minf(k, 0.24 / maxf(b.y, 0.01))
	mi.set_meta("k", mi.scale.x)
	return mi


func _show_tray() -> void:
	for p in _plates:
		p.queue_free()
	_plates.clear()
	var n := tray.size()
	for i in n:
		var mi := _plate(tray[i], 0.20 if n == 1 else 0.155)
		_dish.add_child(mi)
		var a := i * TAU / maxi(n, 1) + (0.0 if n != 2 else PI * 0.5) + 0.3
		var r := 0.0 if n == 1 else (0.085 if n == 2 else 0.098)
		mi.position = Vector3(sin(a) * r, 0.012 - mi.mesh.get_aabb().position.y * mi.scale.y, cos(a) * r)
		mi.scale *= 0.3
		mi.create_tween().tween_property(mi, "scale", Vector3.ONE * float(mi.get_meta("k")), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_plates.append(mi)


func _carry(_delta: float) -> void:
	## Les deux mains sous le plateau, qui suit le pas.
	var on := not tray.is_empty()
	_dish.visible = on
	if not on:
		_idle_hands()
		return
	_dish.position = Vector3(0, 0.505 + sin(Time.get_ticks_msec() * 0.012) * 0.006 * clampf(main.player.speed, 0.0, 1.0), 0.245)
	var f := main.player.global_transform
	_mains.hold(f * Vector3(0.105, _dish.position.y - 0.012, 0.155), f * Vector3(-0.105, _dish.position.y - 0.012, 0.155))


func _idle_hands() -> void:
	_mains.rest()


func score() -> float:
	return clampf(points / total(), 0.0, 1.0)


func lines() -> Array:
	var l := [["manger", "%d client%s servi%s sur %d" % [done, "s" if done > 1 else "", "s" if done > 1 else "", total()]], ["songe", "%d piécettes de pourboires" % tips]]
	if gone > 0:
		l.append(["chrono", "%d parti%s sans manger" % [gone, "s" if gone > 1 else ""]])
	return l
