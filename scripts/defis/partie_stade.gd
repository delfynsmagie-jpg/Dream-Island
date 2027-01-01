class_name PartieStade
extends PartieDefi
## Ce que le foot géant et le Colosse ont en commun : la pelouse, des ballons géants que tout le monde pousse, tire et suit. Le meneur les fait
## rouler ; les autres les font rouler aussi, pour que rien n'attende le réseau, et se recalent sur lui.

const COULS := [Color("#f0705e"), Color("#4f8fe0")]
const PRES := 1.65                   ## d'où l'on peut tirer
const TIR := 12.0
const SPRINT := 1.40                 ## « Courir » : on file plus vite que tout le monde…
const SOUFFLE := 3.0                 ## …pendant tant de secondes,
const REPOS := 4.5                   ## et il en faut tant pour reprendre son souffle
const ELAN := 0.34                   ## ce que la course ajoute à un tir

var stade: LieuStade
var balls: Array[BallonGeant] = []
var sides := {}                      ## joueur -> équipe
var side := 0
var folk := {}                       ## clé -> {k, pal, id, nom, body, froid, assis}
var robot := Callable()              ## pour les essais : à la place du doigt

var breath := 1.0                    ## le souffle qui me reste, de 0 à 1
var sprinting := false
var _wish := 0.0                     ## « Tirer » touché un peu trop tôt : le tir part dès que le ballon est à portée
var _wish_high := false
var _dust := 0.0
var _cool := 0.0
var _spread_t := 0.0
var _mute := 0.0                     ## je viens de tirer : je crois mes yeux plutôt que le réseau
var _say_push := 0.0
var _shake := 0.0


func _add(key: String, k: int, pal: Copain, id: int, nom: String) -> void:
	var body: Node3D = pal if pal else (main.player as Node3D if id == recess.me() else friend(id) as Node3D)
	folk[key] = {"k": k, "pal": pal, "id": id, "nom": nom, "body": body, "froid": 0.0, "assis": 0.0, "but": 0, "envie": randf_range(0.2, 0.9)}
	if body:
		var r := ring(COULS[k % 2], 0.50)
		body.add_child(r)
		marks.append(r)


func _center() -> Vector2:
	return stade.at_field(Vector2.ZERO)


func at_of(key: String) -> Vector2:
	## Place sur le terrain, comptée depuis son milieu. Loin de tout s'il n'est pas là.
	var x: Dictionary = folk[key]
	var p: Vector2 = x.pal.at if x.pal else spot_of(x.id)
	return stade.of_field(p) if p.x < 9000.0 else Vector2(9999, 9999)


func mine() -> Dictionary:
	return folk[str(recess.me())]


func me_at() -> Vector2:
	return stade.of_field(main.player.pos2())


func new_ball(at: Vector2, tints := {}) -> BallonGeant:
	var b := _make_ball(tints if not tints.is_empty() else stade.tints())
	var holder := Node3D.new()
	holder.position = LieuStade.C
	stade.add_child(holder)
	holder.add_child(b)
	b.put(at)
	balls.append(b)
	marks.append(holder)
	return b


func _make_ball(tints: Dictionary) -> BallonGeant:
	return BallonGeant.new(tints)


func nearest_ball(p: Vector2) -> BallonGeant:
	var best: BallonGeant = null
	for b in balls:
		if best == null or b.at2().distance_squared_to(p) < best.at2().distance_squared_to(p):
			best = b
	return best


func drive() -> Vector2:
	if robot.is_valid() and running and may_move():
		return robot.call()
	return super()


# --- courir -------------------------------------------------------------------------------------------------------------------------

func add_sprint(at: Vector2, r := 60.0) -> void:
	pad.add_key("course", "chaussures", Style.MENTHE, r, at, "Courir")
	pad.keys.course["assez"] = 0.22


func sprint() -> void:
	## On le touche une fois, et l'on file tant qu'il reste du souffle : l'autre pouce est libre pour tirer.
	if sprinting or breath < 0.22 or not running or not may_move():
		return
	sprinting = true
	Son.play("elan", -9.0, 1.25)
	Settings.vibrate(15)


func _breathe(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	_mute = maxf(0.0, _mute - delta)
	if sprinting:
		breath = maxf(0.0, breath - delta / SOUFFLE)
		if breath <= 0.0 or not may_move() or drive().length() < 0.2 or float(mine().assis) > 0.0:
			sprinting = false
		_dust -= delta
		if _dust <= 0.0 and main.player.speed > 3.0:
			_dust = 0.16
			main.fx.burst("poussiere", main.player.global_position + Vector3(0, 0.05, 0), 3)
	else:
		breath = minf(1.0, breath + delta / REPOS)
	main.player.sway = SPRINT if sprinting else 1.0
	if pad.keys.has("course"):
		pad.keys.course.gauge = breath
		pad.keys.course.on = may_move()
	if _wish > 0.0:
		_wish -= delta
		if _cool <= 0.0 and _in_reach(nearest_ball(me_at())):
			_wish = 0.0
			shoot(_wish_high)


func _in_reach(b: BallonGeant) -> bool:
	return b != null and b.p.y <= 2.0 and b.at2().distance_to(me_at()) <= PRES + main.player.speed * 0.05


# --- pousser et tirer ---------------------------------------------------------------------------------------------------------------

func _contacts(delta: float) -> void:
	## Je pousse les ballons que je touche ; chez le meneur, les habitants aussi.
	_say_push = maxf(0.0, _say_push - delta)
	for key: String in folk:
		var x: Dictionary = folk[key]
		var me: bool = key == str(recess.me())
		if not me and not (x.pal and boss) or float(x.assis) > 0.0:
			continue
		var p := at_of(key)
		var sp: float = main.player.speed if me else (x.pal as Copain).speed
		for i in balls.size():
			var b := balls[i]
			if b.p.y - b.r > 0.95:
				continue
			var d := b.at2() - p
			var l := d.length()
			if l < b.r + 0.30 and l > 0.001:
				var f: Vector2 = main.player.dir if me else (x.pal as Copain).face
				var n := (d / l).lerp(f, 0.35).normalized() if sp > 0.5 else d / l
				b.push(p, n, sp)
				if me:
					_mute = 0.22
					if not boss and _say_push <= 0.0:
						_say_push = 0.12
						_tell_ball(i)


func aim(_key: String, _b: BallonGeant, face: Vector2) -> Vector2:
	## Vers où part un tir : tout droit, sauf si le jeu a une meilleure idée.
	return face


func shoot(high := false) -> bool:
	## Mon tir, dans le ballon le plus proche.
	if _cool > 0.0 or not running or not may_move() or float(mine().assis) > 0.0:
		return false
	var b := nearest_ball(me_at())
	var pl := main.player
	pl.avatar.play_action("tir", 0.06, 1.35)
	if not _in_reach(b):
		_cool = 0.12
		_wish = 0.50
		_wish_high = high
		Son.play("lancer", -12.0, 0.9)
		return false
	_cool = 0.42
	_wish = 0.0
	var way := aim(str(recess.me()), b, pl.dir)
	pl.dir = way
	pl.rotation.y = atan2(way.x, way.y)
	_kick(b, way, (TIR if not high else TIR * 0.66) + pl.speed * ELAN, 3.4 if not high else 8.2)
	_mute = 0.30
	Settings.vibrate(25)
	if not boss:
		_tell_ball(balls.find(b), true)
	elif not alone():
		recess.tell({"e": "frappe", "i": balls.find(b)})
	kicked(str(recess.me()), b)
	return true


func kicked(_key: String, _b: BallonGeant) -> void:
	pass


func _kick(b: BallonGeant, way: Vector2, force: float, up: float) -> void:
	b.v = Vector3(way.x * force, up, way.y * force)
	b.p.y = maxf(b.p.y, b.r + 0.02)
	Son.play("frappe", -3.0, randf_range(0.92, 1.06))
	var at := b.global_position
	main.fx.burst("etoile", at, 5)


func _tell_ball(i: int, shot := false) -> void:
	var b := balls[i]
	recess.tell({"e": "pousse", "i": i, "f": shot, "p": [snappedf(b.p.x, 0.01), snappedf(b.p.y, 0.01), snappedf(b.p.z, 0.01)], "v": [snappedf(b.v.x, 0.01), snappedf(b.v.y, 0.01), snappedf(b.v.z, 0.01)]})


# --- le réseau ----------------------------------------------------------------------------------------------------------------------

func _spread(delta: float, more := {}) -> void:
	if alone() or not boss:
		return
	_spread_t -= delta
	if _spread_t > 0.0:
		return
	_spread_t = 0.10
	var b := PackedByteArray()
	b.resize(balls.size() * 12 + pals.size() * 4)
	var k := 0
	for x in balls:
		for f: float in [x.p.x, x.p.y, x.p.z, x.v.x, x.v.y, x.v.z]:
			b.encode_s16(k, clampi(roundi(f * 100.0), -32000, 32000))
			k += 2
	for c in pals:
		var q := stade.of_field(c.at)
		b.encode_s16(k, roundi(q.x * 100.0))
		b.encode_s16(k + 2, roundi(q.y * 100.0))
		k += 4
	recess.tell({"e": "suite", "b": b}.merged(more))


func _hear_all(b: Variant) -> void:
	## Où en sont les ballons et les habitants, chez le meneur.
	if boss or not b is PackedByteArray or b.size() != balls.size() * 12 + pals.size() * 4:
		return
	var k := 0
	for x in balls:
		var l := []
		for n in 6:
			l.append(b.decode_s16(k) / 100.0)
			k += 2
		if _mute > 0.0 and x == nearest_ball(me_at()):
			continue
		var to := Vector3(l[0], l[1], l[2])
		x.v = Vector3(l[3], l[4], l[5])
		x.p = to if x.p.distance_to(to) > 2.4 else x.p.lerp(to + x.v * 0.05, 0.38)
	for c in pals:
		c.job["p"] = stade.at_field(Vector2(b.decode_s16(k) / 100.0, b.decode_s16(k + 2) / 100.0))
		k += 4


func _hear_push(from: int, d: Dictionary) -> void:
	## Quelqu'un a touché un ballon, chez lui. Le meneur vérifie qu'il était bien à côté.
	var i := Protocole.num(d.get("i"), 0, 9, -1)
	var p := Protocole.list(d.get("p"), 3)
	var v := Protocole.list(d.get("v"), 3)
	if not boss or i < 0 or i >= balls.size() or p.size() != 3 or v.size() != 3 or not folk.has(str(from)):
		return
	var to := Vector3(Protocole.real(p[0], -12, 12), Protocole.real(p[1], 0.0, 6.0), Protocole.real(p[2], -8, 8))
	if at_of(str(from)).distance_to(Vector2(to.x, to.z)) > PRES + 1.6 or balls[i].p.distance_to(to) > 4.0:
		return
	var b := balls[i]
	b.p = b.p.lerp(to, 0.7)
	b.v = Vector3(Protocole.real(v[0], -16, 16), Protocole.real(v[1], -9, 9), Protocole.real(v[2], -16, 16))
	if Protocole.yes(d.get("f")):
		Son.play("frappe", -7.0)
		kicked(str(from), b)


func _exit_tree() -> void:
	if is_instance_valid(main) and is_instance_valid(main.player):
		main.player.avatar.stop_action()
		main.player.floored = false
		main.player.sway = 1.0
	super()


func camera(delta: float) -> Array:
	## Du bord du terrain, en hauteur : on suit le jeu, sans jamais perdre notre personnage.
	var me := me_at()
	var b := nearest_ball(me)
	var q := me
	if b:
		q = me.lerp(b.at2(), 0.36 if b.at2().distance_to(me) < 9.0 else 0.22)
	var c := LieuStade.C + Interieur.ORIGIN
	var look := Vector3(c.x + clampf(q.x * 0.86, -7.4, 7.4), 0.3, c.z + clampf(q.y * 0.55, -2.4, 2.2))
	var eye := look + Vector3(0, 7.6, 8.4)
	if _eye == Vector3.INF:
		_eye = eye
	_eye = _eye.lerp(eye, 1.0 - exp(-delta * 4.2))
	var s := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.06 * _shake
	return [_eye + s, _eye + s + Vector3(0, -7.3, -8.4), 46.0]
