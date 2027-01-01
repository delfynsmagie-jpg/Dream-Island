class_name BatailleNeige
extends JeuMaison
## La bataille de boules de neige : les Rouges contre les Bleus, dans le globe. Trois boules reçues, et l'on devient bonhomme de neige ; on repart
## ensuite de son camp. On bâtit des murs, qui s'usent. La première équipe à trente touches gagne, ou celle qui mène à la fin du temps.
## Chacun lance ses propres boules ; celui qui mène dit qui est touché.

const NOMS := ["Les Rouges", "Les Bleus"]
const COULS := [Color("#f0705e"), Color("#4f8fe0")]
const TEMPS := 150.0
const BUT := 30
const VIES := 3
const GELE := 2.6                    ## le temps que l'on reste bonhomme de neige
const ABRI := 1.6                    ## et celui où l'on ne craint rien, en repartant
const PORTEE := 9.5
const VOL := 10.5                    ## vitesse d'une boule
const PESE := 9.0
const POCHE := 6                     ## boules en main, au plus
const MURS := 2                      ## murs debout par joueur
const SOLIDE := 4                    ## boules qu'arrête un mur
const RAYON := 8.9
const PAS_BOTS := [[2.3, 1.5, 0.30], [2.7, 1.05, 0.17], [3.1, 0.72, 0.08]]      ## allure, temps entre deux boules, écart de visée

var sides := {}                      ## clé -> équipe
var side := 0
var score := [0, 0]
var folk := {}                       ## clé -> {vies, gele, abri, froid, touches}
var balls := []                      ## boules en l'air : {n, p, v, de}
var walls := {}                      ## numéro -> {n, p, a, pv, de, forme}
var bag := POCHE
var clock := TEMPS
var _bag_t := 0.0
var _cool := 0.0
var _wall_id := 0
var _snow: CPUParticles3D
var _frozen := {}                    ## clé -> le bonhomme posé sur lui


func _prepare(d: Dictionary) -> void:
	full = maxi(8, crew.size() + crew.size() % 2)
	limit = 3600.0
	word_y = 184.0
	unit = "touche"
	add_pad("Glisse pour te déplacer")
	pad.add_key("tir", "neige", Style.CIEL, 90, Vector2(132, 134), "Lancer")
	pad.add_key("mur", "falaise", Color("#8fb4d8"), 62, Vector2(296, 92), "Mur")
	pad.add_key("saut", "saut", Style.LAVANDE, 54, Vector2(108, 300), "Sauter")
	pad.hit.connect(_on_key)
	# à deux ou trois amis, on est ensemble ; à partir de quatre, on se partage
	var n := [0, 0]
	for k in crew.size():
		var s := 0 if crew.size() <= 3 else k % 2
		sides[str(crew[k])] = s
		n[s] += 1
	for k in maxi(0, full - crew.size()):
		var s := 0 if n[0] < n[1] else (1 if n[1] < n[0] else k % 2)
		sides["b%d" % k] = s
		n[s] += 1
	side = sides[my_key()]
	_fill(d, func(k: int) -> Vector2: return _camp_spot(_key_of(k)))
	for key: String in keys():
		folk[key] = {"vies": VIES, "gele": 0.0, "abri": ABRI, "froid": randf_range(0.5, 2.0), "touches": 0, "but": Vector2.INF, "pense": 0.0}
		var b := body(key)
		if b:
			var x := ring(COULS[sides[key]], 0.50)
			b.add_child(x)
			marks.append(x)
	_flakes()
	place.joy = 0.4


func _key_of(k: int) -> String:
	return str(crew[k]) if k < crew.size() else "b%d" % (k - crew.size())


func tint(key: String) -> Color:
	return COULS[int(sides.get(key, 0))]


func _camp_spot(key: String) -> Vector2:
	var s: int = sides[key]
	var mates := sides.keys().filter(func(o: String) -> bool: return sides[o] == s)
	var k := mates.find(key)
	return Vector2((-6.9 if s == 0 else 6.9) + 0.5 * (k % 2) * (1 if s == 0 else -1), -1.6 + 0.8 * k - 0.4 * (mates.size() - 4))


func start_at() -> Array:
	return [place.to_world(_camp_spot(my_key())), Vector2(1 if side == 0 else -1, 0)]


func _flakes() -> void:
	## Il neige, mais seulement dedans.
	_snow = CPUParticles3D.new()
	_snow.amount = 90
	_snow.lifetime = 5.0
	_snow.preprocess = 5.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(8.0, 0.4, 8.0)
	_snow.position = Vector3(0, 6.6, 0)
	_snow.gravity = Vector3(0, -0.35, 0)
	_snow.direction = Vector3.DOWN
	_snow.spread = 30.0
	_snow.initial_velocity_min = 0.6
	_snow.initial_velocity_max = 1.1
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = preload("res://assets/textures/p_doux.png")
	q.material = m
	_snow.mesh = q
	place.add_child(_snow)
	marks.append(_snow)


func go() -> void:
	super()
	say("À l'attaque !", 1.3, Color("#ffe08a"))


# --- ce que je fais -----------------------------------------------------------------------------------------------------------------------

func mine() -> Dictionary:
	return folk[my_key()]


func may_move() -> bool:
	return float(mine().gele) <= 0.0


func _on_key(id: String) -> void:
	if not running or not may_move():
		return
	match id:
		"tir":
			shoot()
		"mur":
			build()
		"saut":
			main.player.jump()


func _target(p: Vector2, face: Vector2, s: int) -> String:
	## L'adversaire le plus proche devant soi.
	var best := ""
	var bd := 1e9
	for key: String in folk:
		if sides[key] == s or float(folk[key].gele) > 0.0:
			continue
		var d := at_of(key) - p
		if d.length() > PORTEE or d.length() < 0.2:
			continue
		var turn := face.dot(d.normalized())
		if turn < 0.35:
			continue
		var cost := d.length() * (1.9 - turn)
		if cost < bd:
			bd = cost
			best = key
	return best


func shoot() -> bool:
	if _cool > 0.0 or bag <= 0:
		if bag <= 0:
			say("Plus de boules ! Attends un peu", 0.9, Color("#c9e4ff"))
		return false
	_cool = 0.36
	bag -= 1
	var p := me_at()
	var face := main.player.dir
	var key := _target(p, face, side)
	var to := at_of(key) if key != "" else p + face * 6.5
	var v := _aim(p, to)
	main.player.dir = (to - p).normalized()
	main.player.avatar.play_action("throw" if main.player.avatar.has_anim("throw") else "tir", 0.05, 1.6)
	_ball(Vector3(p.x, 1.05, p.y), v, my_key())
	act({"a": "tir", "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)], "v": [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]})
	Settings.vibrate(12)
	return true


func _aim(p: Vector2, to: Vector2) -> Vector3:
	## La courbe qui arrive à hauteur du ventre, là-bas.
	var d := to - p
	var t_ := maxf(0.12, d.length() / VOL)
	return Vector3(d.x / t_, (0.62 - 1.05) / t_ + 0.5 * PESE * t_, d.y / t_)


func _ball(p: Vector3, v: Vector3, from: String) -> void:
	var n := put("boule", p, 0.0, {}, false)
	balls.append({"n": n, "p": p, "v": v, "de": from, "t": 0.0})
	Son.play("lancer", -8.0 if from == my_key() else -17.0, randf_range(1.1, 1.3))


func build() -> void:
	## Un mur de neige, juste devant soi.
	if bag < 3 or _cool > 0.0:
		say("Il faut trois boules pour un mur", 0.9, Color("#c9e4ff"))
		return
	var f := main.player.dir
	var p := me_at() + f * 1.05
	if p.length() > RAYON - 0.5 or place.walk.hit(place.to_world(p), Vector2(0.72, 0.16), atan2(f.x, f.y)) != WalkMap.NONE:
		say("Pas de place ici", 0.8, Color("#c9e4ff"))
		return
	bag -= 3
	_cool = 0.5
	_wall_id += 1
	act({"a": "mur", "i": _wall_id, "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)], "r": snappedf(atan2(f.x, f.y), 0.01)})


func _did(key: String, d: Dictionary) -> void:
	match Protocole.text(d.get("a"), 8):
		"tir":
			if key == my_key() or not folk.has(key) or float(folk[key].gele) > 0.0:
				return
			var p := Protocole.list(d.get("p"), 2)
			var v := Protocole.list(d.get("v"), 3)
			if p.size() != 2 or v.size() != 3:
				return
			var at := Vector2(Protocole.real(p[0], -10, 10), Protocole.real(p[1], -10, 10))
			var vel := Vector3(Protocole.real(v[0], -12, 12), Protocole.real(v[1], -8, 8), Protocole.real(v[2], -12, 12))
			if at.distance_to(at_of(key)) > 2.4 or Vector2(vel.x, vel.z).length() > VOL * 1.1:
				return                       # d'ici, sa boule ne pouvait pas partir de là
			_ball(Vector3(at.x, 1.05, at.y), vel, key)
			_throw_pose(key)
		"mur":
			var p := Protocole.list(d.get("p"), 2)
			if p.size() == 2 and folk.has(key):
				var at := Vector2(Protocole.real(p[0], -9, 9), Protocole.real(p[1], -9, 9))
				if key == my_key() or at.distance_to(at_of(key)) < 3.0:
					_wall("%s:%d" % [key, Protocole.num(d.get("i"), 0, 99999)], key, at, Protocole.real(d.get("r"), -7.0, 7.0))


func _throw_pose(key: String) -> void:
	var b := body(key)
	if b is Ami:
		(b as Ami).avatar.play_action("tir", 0.05, 1.6)
	elif b is Copain:
		(b as Copain).rig.play_action("tir", 0.05, 1.6)


func _wall(id: String, key: String, p: Vector2, a: float) -> void:
	var own := walls.keys().filter(func(k: String) -> bool: return walls[k].de == key)
	while own.size() >= MURS:
		_unwall(own.pop_front())
	var n := put("mur_neige", Vector3(p.x, 0, p.y), a)
	n.scale = Vector3(1, 0.1, 1)
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK)
	var w := place.to_world(p)
	walls[id] = {"n": n, "p": p, "a": a, "pv": SOLIDE, "de": key, "forme": place.walk.add_box(w.x, w.y, 0.75, 0.20, a)}
	Son.play("neige_pose" if ResourceLoader.exists("res://assets/audio/neige_pose.ogg") else "pas_herbe_1", -6.0, 0.7)
	burst("neige", Vector3(p.x, 0.4, p.y), 10)


func _unwall(id: String) -> void:
	if not walls.has(id):
		return
	var w: Dictionary = walls[id]
	burst("neige", Vector3(w.p.x, 0.5, w.p.y), 16)
	place.walk.remove_shape(w.forme)
	marks.erase(w.n)
	(w.n as Node3D).queue_free()
	walls.erase(id)


# --- le temps qui passe -------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	if bag < POCHE:
		_bag_t += delta * (1.6 if main.player.speed < 0.3 else 1.0)
		if _bag_t > 0.85:
			_bag_t = 0.0
			bag += 1
	pad.keys.tir.gauge = bag / float(POCHE)
	pad.keys.tir["assez"] = 1.0 / POCHE - 0.01
	pad.keys.mur.on = bag >= 3
	if pad.held("tir") and _cool <= 0.0 and bag > 0 and may_move():
		shoot()                          # le doigt posé : les boules partent l'une après l'autre
	if step_ != "fini":
		clock -= delta
	# personne ne sort du globe
	var q := me_at()
	if q.length() > RAYON:
		main.player.place(place.to_world(q.normalized() * RAYON))
	for key: String in folk:
		var x: Dictionary = folk[key]
		x.abri = maxf(0.0, float(x.abri) - delta)
		if float(x.gele) > 0.0:
			x.gele = float(x.gele) - delta
			if float(x.gele) <= 0.0:
				_thaw(key)
	_fly(delta)
	if boss:
		for k in pals.size():
			_think("b%d" % k, pals[k], delta)
		_apart(delta)
		_spread(delta)
		if step_ != "fini" and (score[0] >= BUT or score[1] >= BUT or clock <= 0.0):
			order("fini", {"s": score})
	else:
		for c in pals:
			if not _frozen.has("b%d" % pals.find(c)):
				c.follow(c.job.get("p", c.at), delta)
	place.joy = maxf(place.joy, 0.3)


func _fly(delta: float) -> void:
	var left_ := []
	for b: Dictionary in balls:
		var alive := true
		var n := maxi(1, ceili(delta / 0.016))
		for k in n:
			var dt := delta / n
			b.v.y -= PESE * dt
			b.p += b.v * dt
			var p2 := Vector2(b.p.x, b.p.z)
			if b.p.y <= 0.06 or p2.length() > 9.3:
				alive = false
			elif b.p.y < 0.95 and place.walk.touches(place.to_world(p2), 0.05) and _solid(p2, b):
				alive = false
			elif float(b.t) > 0.06:
				var who := _struck(b, p2)
				if who != "":
					alive = false
					if boss:
						_hit(who, b.de)
					else:
						_splash(at_of(who), 1.0)
			b.t = float(b.t) + dt
			if not alive:
				break
		if alive:
			(b.n as Node3D).position = b.p
			left_.append(b)
		else:
			burst("neige", b.p, 7)
			if b.p.distance_to(Vector3(me_at().x, 0.6, me_at().y)) < 6.0:
				Son.play("pas_herbe_2", -14.0, 1.5)
			marks.erase(b.n)
			(b.n as Node3D).queue_free()
	balls = left_


func _solid(p: Vector2, b: Dictionary) -> bool:
	## Un mur ou un obstacle arrête la boule ; un mur s'use.
	for id: String in walls.keys():
		var w: Dictionary = walls[id]
		var l: Vector2 = (p - w.p).rotated(float(w.a))
		if absf(l.x) < 0.82 and absf(l.y) < 0.28 and b.p.y < 0.82:
			w.pv = int(w.pv) - 1
			(w.n as Node3D).scale.y = 0.55 + 0.45 * float(w.pv) / SOLIDE
			if int(w.pv) <= 0:
				_unwall(id)
			return true
	return not walls.values().any(func(w: Dictionary) -> bool: return p.distance_to(w.p) < 0.95)


func _struck(b: Dictionary, p: Vector2) -> String:
	if b.p.y > 1.35:
		return ""
	for key: String in folk:
		if key == b.de or sides[key] == sides.get(b.de, -1) or float(folk[key].gele) > 0.0 or float(folk[key].abri) > 0.0:
			continue
		var jump := body(key).global_position.y if body(key) else 0.0
		if p.distance_to(at_of(key)) < 0.44 and b.p.y > jump - 0.05:
			return key
	return ""


func _hit(key: String, by: String) -> void:
	## Le meneur compte : une touche, une vie de moins, et peut-être un bonhomme.
	var x: Dictionary = folk[key]
	x.vies = int(x.vies) - 1
	give(by, 1)
	score[sides.get(by, 1 - int(sides[key]))] += 1
	var froze: bool = int(x.vies) <= 0
	if not alone():
		recess.tell({"e": "touche", "q": key, "de": by, "v": x.vies, "s": score, "n": points.get(by, 0)})
	_show_hit(key, by, froze)


func _splash(p: Vector2, y := 0.9) -> void:
	burst("neige", Vector3(p.x, y, p.y), 12)


func _show_hit(key: String, by: String, froze: bool) -> void:
	_splash(at_of(key))
	_fresh[by] = _clock
	if key == my_key():
		Settings.vibrate(45)
		Son.play("aie", -6.0, 1.2)
		main.player.avatar.set_expression("surpris", 1.2)
		if not froze:
			main.player.avatar.play_action("surprise", 0.05, 1.5)
	elif by == my_key():
		Son.play("prendre", -5.0, 1.25)
		_fresh[by] = _clock
	if froze:
		_freeze(key)


func _freeze(key: String) -> void:
	var x: Dictionary = folk[key]
	x.gele = GELE
	x.vies = VIES
	var p := at_of(key)
	var n := put("bonhomme", Vector3(p.x, 0, p.y), randf_range(-0.4, 0.4), {"teinte_a": COULS[sides[key]]})
	n.scale = Vector3.ONE * 0.2
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	_frozen[key] = n
	var b := body(key)
	if b:
		b.visible = false
	burst("neige", Vector3(p.x, 0.6, p.y), 20)
	Son.play("magie", -9.0, 1.4)
	if key == my_key():
		main.player.stop_path()
		say("Bonhomme de neige !", 1.6, Color("#c9e4ff"))


func _thaw(key: String) -> void:
	## Il repart de son camp.
	if _frozen.has(key):
		var n: Node3D = _frozen[key]
		burst("neige", Vector3(n.position.x, 0.6, n.position.z), 14)
		marks.erase(n)
		n.queue_free()
		_frozen.erase(key)
	var x: Dictionary = folk[key]
	x.abri = ABRI
	x.vies = VIES
	var b := body(key)
	if b:
		b.visible = true
	if key == my_key():
		var s := start_at()
		main.player.teleport(s[0], s[1])
		bag = POCHE
	elif bot(key) and boss:
		bot(key).put(place.to_world(_camp_spot(key)), Vector2(1 if sides[key] == 0 else -1, 0))


func _more(_from: int, chief: bool, d: Dictionary) -> void:
	match Protocole.text(d.get("e"), 12):
		"touche":
			if not chief or boss:
				return
			var key := Protocole.text(d.get("q"), 12)
			var by := Protocole.text(d.get("de"), 12)
			var s := Protocole.list(d.get("s"), 2)
			if not folk.has(key) or not folk.has(by) or s.size() != 2:
				return
			score = [Protocole.num(s[0], 0, 999), Protocole.num(s[1], 0, 999)]
			points[by] = Protocole.num(d.get("n"), 0, 999)
			folk[key].vies = Protocole.num(d.get("v"), -3, VIES)
			_show_hit(key, by, int(folk[key].vies) <= 0)
		"tir_b":
			var key := Protocole.text(d.get("k"), 6)
			if chief and not boss and bot(key):
				var p := Protocole.list(d.get("p"), 2)
				var v := Protocole.list(d.get("v"), 3)
				if p.size() == 2 and v.size() == 3:
					_ball(Vector3(Protocole.real(p[0], -10, 10), 1.05, Protocole.real(p[1], -10, 10)), Vector3(Protocole.real(v[0], -12, 12), Protocole.real(v[1], -8, 8), Protocole.real(v[2], -12, 12)), key)
					_throw_pose(key)
		"mur_b":
			var key := Protocole.text(d.get("k"), 6)
			var p := Protocole.list(d.get("p"), 2)
			if chief and not boss and bot(key) and p.size() == 2:
				_wall("%s:%d" % [key, Protocole.num(d.get("i"), 0, 99999)], key, Vector2(Protocole.real(p[0], -9, 9), Protocole.real(p[1], -9, 9)), Protocole.real(d.get("r"), -7.0, 7.0))


func _follow_boss(d: Dictionary) -> void:
	super(d)
	var left_ := TEMPS - Protocole.real(d.get("t"), 0.0, TEMPS)
	if absf(left_ - clock) > 1.5:
		clock = left_


# --- les habitants ------------------------------------------------------------------------------------------------------------------------

func _think(key: String, c: Copain, delta: float) -> void:
	var x: Dictionary = folk[key]
	if float(x.gele) > 0.0:
		return
	var k: Array = PAS_BOTS[rank]
	c.pace = k[0]
	var p := place.to_room(c.at)
	x.pense = float(x.pense) - delta
	x.froid = float(x.froid) - delta
	# il choisit une cible, tourne autour, se rapproche ou s'écarte
	var foe := ""
	var near := 1e9
	for o: String in folk:
		if sides[o] != sides[key] and float(folk[o].gele) <= 0.0 and at_of(o).x < 9000.0:
			var d := p.distance_to(at_of(o)) * (0.9 if o == my_key() else 1.0)
			if d < near:
				near = d
				foe = o
	if float(x.pense) <= 0.0:
		x.pense = randf_range(0.7, 1.6)
		if foe != "":
			var to := at_of(foe)
			var away := (p - to).normalized()
			x.but = (to + away.rotated(randf_range(-1.1, 1.1)) * randf_range(3.4, 5.8)).limit_length(RAYON - 0.9)
		else:
			x.but = Vector2.from_angle(randf() * TAU) * randf_range(1.0, 6.0)
		if randf() < 0.10 and foe != "" and near > 2.5 and walls.values().filter(func(w: Dictionary) -> bool: return w.de == key).is_empty():
			var f := (at_of(foe) - p).normalized()
			var at := p + f * 1.05
			if at.length() < RAYON - 0.6 and place.walk.hit(place.to_world(at), Vector2(0.72, 0.16), atan2(f.x, f.y)) == WalkMap.NONE:
				_wall_id += 1
				_wall("%s:%d" % [key, _wall_id], key, at, atan2(f.x, f.y))
				if not alone():
					recess.tell({"e": "mur_b", "k": key, "i": _wall_id, "p": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)], "r": snappedf(atan2(f.x, f.y), 0.01)})
	var d: Vector2 = (x.but as Vector2) - p if (x.but as Vector2) != Vector2.INF else Vector2.ZERO
	c.steer(d, clampf(d.length() * 1.4, 0.0, 1.0), delta)
	if foe != "" and near < PORTEE - 1.0 and float(x.froid) <= 0.0:
		x.froid = float(k[1]) * randf_range(0.8, 1.7)
		var to := at_of(foe) + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * float(k[2]) * near
		c.face = (to - p).normalized()
		var v := _aim(p, to)
		_ball(Vector3(p.x, 1.05, p.y), v, key)
		_throw_pose(key)
		if not alone():
			recess.tell({"e": "tir_b", "k": key, "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)], "v": [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]})


func _begin_step(n: String, d: Dictionary) -> void:
	if n == "fini":
		var s := Protocole.list(d.get("s"), 2)
		if s.size() == 2:
			score = [Protocole.num(s[0], 0, 999), Protocole.num(s[1], 0, 999)]
		for key: String in _frozen.keys():
			_thaw(key)
		over()


func left_by(id: int) -> void:
	var key := str(id)
	if _frozen.has(key):
		(_frozen[key] as Node3D).queue_free()
		_frozen.erase(key)
	folk.erase(key)
	sides.erase(key)
	super(id)


func _exit_tree() -> void:
	for id: String in walls.keys():
		if is_instance_valid(place):
			place.walk.remove_shape(walls[id].forme)
	walls.clear()
	if is_instance_valid(main) and is_instance_valid(main.player):
		main.player.visible = true
	super()


# --- la fin ---------------------------------------------------------------------------------------------------------------------------------

func cheers(c: Copain, res: Dictionary) -> bool:
	return (sides.get("b%d" % pals.find(c), 0) == side) == bool(res.gagne)


func result() -> Dictionary:
	var won: bool = score[side] > score[1 - side]
	var even: bool = score[side] == score[1 - side]
	var mine_n := int(points.get(my_key(), 0))
	var pts := float(PAIE[rank]) * (1.0 if won else (0.6 if even else 0.35)) + minf(12.0, mine_n * 0.8)
	var l := [["globe_neige", "%s : %d à %d" % ["Gagné" if won else ("Match nul" if even else "Perdu"), score[side], score[1 - side]]], ["neige", "%d touche%s à toi" % [mine_n, "s" if mine_n > 1 else ""]]]
	var top: String = ranking()[0]
	l.append(["couronne", "Meilleur lanceur : %s, %s" % [name_key(top), counted(int(points[top]), unit)]])
	if not alone():
		pts *= 1.3
		l.append(["amis", "Avec de vrais joueurs : un tiers de points en plus"])
	return {"etoiles": (3 if score[side] - score[1 - side] >= 6 else 2) if won else 1, "part": 1.0, "mot": "Victoire !" if won else ("Match nul" if even else "Belle bataille"), "lignes": l, "gagne": won, "points": roundi(pts)}


func camera(delta: float) -> Array:
	return follow_me(delta, 6.9, 7.4, Vector2(6.4, 5.4), 46.0)


func tune() -> String:
	return "hiver"


func _paint() -> void:
	var c := _plate(560.0)
	var hurry := clock < 15.0
	draw_arc(c, 30, -PI * 0.5, -PI * 0.5 + TAU * clampf(clock / TEMPS, 0.0, 1.0), 48, Style.CORAIL if hurry else Style.LAVANDE, 8.0, true)
	_text_in(Style.F_TITRE, str(maxi(0, ceili(clock))), c, 25, Style.NUIT)
	for k in 2:
		var x := c.x - 262.0 if k == 0 else c.x + 60.0
		draw_string(Style.F_FORT, Vector2(x, c.y - 6), Langue.t(NOMS[k]) + ("" if k != side else "  •"), HORIZONTAL_ALIGNMENT_CENTER, 130, 19, COULS[k].darkened(0.12))
		draw_string(Style.F_TITRE, Vector2(x + 138.0, c.y + 15), str(score[k]), HORIZONTAL_ALIGNMENT_CENTER, 60, 42, COULS[k])
		var bar := Rect2(x + 8.0, c.y + 8.0, 116.0, 12.0)
		draw_style_box(Style.box(Color(Style.NUIT, 0.13), 6, 0, 0), bar)
		draw_style_box(Style.box(COULS[k], 6, 0, 0), Rect2(bar.position, Vector2(maxf(12.0, bar.size.x * clampf(score[k] / float(BUT), 0.0, 1.0)), 12.0)))
	# mes trois vies, au-dessus de ma tête ; et le nom des autres
	for key: String in folk:
		var b := body(key)
		if b == null or not b.visible:
			continue
		var p := over_head(b.global_position + Vector3(0, 1.62, 0))
		if key != my_key():
			_text(Style.F_FORT, _short(name_key(key)), p, 18, COULS[sides[key]].lightened(0.45))
		for v in VIES:
			draw_circle(p + Vector2((v - 1) * 17.0, 16.0), 6.5, Color(0.16, 0.13, 0.32, 0.55), true, -1.0, true)
			if v < int(folk[key].vies):
				draw_circle(p + Vector2((v - 1) * 17.0, 16.0), 5.0, Color.WHITE, true, -1.0, true)
