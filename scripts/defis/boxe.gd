class_name Boxe
extends PartieDefi
## L'arène : un contre un ou deux contre deux, avec des gants de mousse. Première équipe à deux manches.
## Chacun juge ses propres coups ; celui qui reçoit compte sa vie. Le meneur fait boxer les habitants et compte les manches.

const VIE := 12                      ## douze demi-cœurs
const MANCHES := 2
const LONG := 60.0
const PORTEE := 1.55
const COULS := [Color("#e0574e"), Color("#4f8fe0")]
const NOMS := ["Les Rouges", "Les Bleus"]
const PAIE := [14, 20, 28]

var arena: LieuArene
var sides := {}                      ## joueur -> équipe
var side := 0
var team := 1                        ## combattants par équipe
var f := {}                          ## clé -> {k, pv, safe, down, kick, pal, id, nom, gants, jauge, serie, serie_t, arme, attente, shown}
var score := [0, 0]
var bout := 0                        ## numéro de la manche
var phase := ""                      ## « garde », « combat », « pause »
var clock := LONG
var clean := true                    ## je n'ai pas pris un seul coup
var robot := Callable()

var _cool := 0.0
var _hand := 0
var _spread_t := 0.0
var _wait := 0.0
var _boum := 0.0
var _shake := 0.0


func _prepare(d: Dictionary) -> void:
	arena = place as LieuArene
	team = 1 if kind == "boxe1" else 2
	word_y = 190.0
	limit = 3600.0
	for id: Variant in Protocole.dict(d.get("camps")):
		sides[int(id)] = clampi(int(d.camps[id]), 0, 1)
	side = int(sides.get(recess.me(), 0))
	add_pad("Glisse pour bouger")
	pad.add_key("coup", "gant", Style.CORAIL, 88, Vector2(130, 132), "Boxe !")
	pad.add_key("boum", "etoile", Style.SOLEIL.darkened(0.04), 58, Vector2(300, 90), "Grand Boum")
	pad.add_key("saut", "saut", Style.CIEL, 54, Vector2(104, 290), "Esquive")
	pad.hit.connect(_on_key)
	var who: Array = d.get("qui", [])
	var n := 0
	for k in 2:
		var real: Array = crew.filter(func(id: int) -> bool: return int(sides.get(id, 0)) == k)
		for id: int in real:
			_add(str(id), k, null, id, name_of(id))
		for j in maxi(0, team - real.size()):
			if n >= who.size():
				break
			var c := Copain.make(main, who[n], _post(k, real.size() + j), Vector2(1 if k == 0 else -1, 0), arena, arena.walk)
			c.team = k
			c.pace = [2.5, 3.0, 3.5][rank]
			pals.append(c)
			_add("b%d" % n, k, c, 0, c.nom)
			n += 1
	arena.joy = 0.6


func _add(key: String, k: int, pal: Copain, id: int, nom: String) -> void:
	var body: Node3D = pal if pal else (main.player as Node3D if id == recess.me() else friend(id) as Node3D)
	f[key] = {"k": k, "pv": VIE, "safe": 0.0, "down": false, "kick": Vector2.ZERO, "pal": pal, "id": id, "nom": nom, "body": body, "gants": null, "jauge": 0.0,
		"serie": 0, "serie_t": 0.0, "arme": -1.0, "attente": randf_range(0.8, 1.6), "shown": float(VIE), "flash": 0.0, "tour": 1.0 if randf() < 0.5 else -1.0}
	if body:
		f[key].gants = Gants.wear(body, COULS[k])
		var r := ring(COULS[k], 0.50)
		body.add_child(r)
		marks.append(r)


func _exit_tree() -> void:
	for key: String in f:
		if is_instance_valid(f[key].gants):
			f[key].gants.queue_free()
	if is_instance_valid(main.player):
		main.player.avatar.stop_action()
	super()


func _post(k: int, j: int) -> Vector2:
	## La place de départ, dans son camp.
	var c := Vector2(Interieur.ORIGIN.x + LieuArene.C.x, Interieur.ORIGIN.z + LieuArene.C.z)
	return c + Vector2(3.4 if k == 0 else -3.4, [0.0, 1.7][j % 2] - (0.85 if team > 1 else 0.0))


func start_at() -> Array:
	return [_post(side, _rank_in(recess.me())), Vector2(-1 if side == 0 else 1, 0)]


func _rank_in(id: int) -> int:
	return maxi(0, crew.filter(func(x: int) -> bool: return int(sides.get(x, 0)) == int(sides.get(id, 0))).find(id))


func go() -> void:
	super()
	_new_round()


func mine() -> Dictionary:
	return f[str(recess.me())]


func at_of(key: String) -> Vector2:
	var x: Dictionary = f[key]
	return x.pal.at if x.pal else spot_of(x.id)


func may_move() -> bool:
	return phase == "combat" and not mine().down and _boum <= 0.0


func drive() -> Vector2:
	if robot.is_valid() and running and may_move():
		return robot.call()
	return super()


func paused() -> bool:
	return held and alone()


# --- les manches -----------------------------------------------------------------------------------------------------------------------

func _new_round() -> void:
	bout += 1
	phase = "combat"
	clock = LONG
	for key: String in f:
		var x: Dictionary = f[key]
		x.pv = VIE
		x.safe = 0.8
		x.kick = Vector2.ZERO
		x.serie = 0
		x.arme = -1.0
		x.attente = randf_range(0.7, 1.5)
		if x.gants:
			x.gants.tired = false
		if x.down:
			x.down = false
			_rise(x)
	if bout > 1:
		var at := start_at()
		main.player.teleport(at[0], at[1])
		for n in pals.size():
			var c := pals[n]
			var j := pals.slice(0, n).filter(func(o: Copain) -> bool: return o.team == c.team).size() + crew.filter(func(id: int) -> bool: return int(sides.get(id, 0)) == c.team).size()
			c.put(_post(c.team, j), Vector2(-1 if c.team == 0 else 1, 0))
	say("Manche %d" % bout, 1.3, Color("#ffe08a"))
	arena.ding()


func _rise(x: Dictionary) -> void:
	if x.pal:
		x.pal.rig.play_loop("idle", 0.2)
		x.pal.frozen = 0.0
	elif x.id == recess.me():
		main.player.avatar.play_loop("idle", 0.2)


func _judge() -> void:
	## Le meneur regarde si la manche est finie.
	var left := [0, 0]
	for x: Dictionary in f.values():
		left[x.k] += maxi(0, int(x.pv))
	var won := -1
	if left[0] <= 0 or left[1] <= 0:
		won = 1 if left[0] <= 0 else 0
	elif clock <= 0.0:
		won = -1 if left[0] == left[1] else (0 if left[0] > left[1] else 1)
		if won < 0:
			clock = 12.0                 # égalité : on se départage
			say("Égalité ! Encore un peu", 1.6, Color("#ffe08a"))
			return
	else:
		return
	score[won] += 1
	recess.tell({"e": "manche", "g": won, "s": score})
	_round_over(won)


func _round_over(won: int) -> void:
	phase = "pause"
	_wait = 2.6
	arena.joy = 1.0
	arena.ding()
	Son.play("bravo" if won == side else "gong", -5.0)
	say("Manche gagnée !" if won == side else "Manche perdue", 2.2, COULS[won].lightened(0.35))
	for x: Dictionary in f.values():
		if x.k == won and not x.down:
			if x.pal:
				x.pal.hop(0.5)
				x.pal.mood("rieur", 2.4)
			elif x.id == recess.me():
				main.player.avatar.play_action("happy")


# --- le temps qui passe ---------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	_shake = maxf(0.0, _shake - delta * 2.0)
	for key: String in f:
		var x: Dictionary = f[key]
		x.safe = maxf(0.0, float(x.safe) - delta)
		x.serie_t = float(x.serie_t) - delta
		x.flash = maxf(0.0, float(x.flash) - delta * 4.0)
		x.shown = lerpf(x.shown, maxf(0.0, x.pv), 1.0 - exp(-delta * 8.0))
		if float(x.serie_t) <= 0.0:
			x.serie = 0
		if (x.kick as Vector2).length() > 0.2:
			_shove(key, x, delta)
	var me: Dictionary = mine()
	main.player.floored = me.down
	pad.keys.boum.gauge = clampf(float(me.jauge), 0.0, 1.0)
	pad.keys.boum.on = float(me.jauge) >= 1.0 and not me.down
	pad.keys.coup.on = not me.down
	pad.keys.saut.on = not me.down
	# touché, on clignote un court instant, gants compris. Pas au coup de gong : tout le monde est à l'abri, et l'on doit se voir
	main.player.avatar.visible = float(me.safe) <= 0.0 or me.down or clock > LONG - 0.9 or fmod(float(me.safe), 0.18) < 0.12
	if is_instance_valid(me.gants):
		me.gants.visible = main.player.avatar.visible
	if phase == "pause":
		_wait -= delta
		if boss and _wait <= 0.0:
			if maxi(score[0], score[1]) >= MANCHES:
				recess.tell({"e": "fini", "s": score})
				over()
			else:
				recess.tell({"e": "reprise"})
				_new_round()
		_rest(delta)
		return
	clock -= delta
	_keep_inside()
	if _boum > 0.0:
		_boum -= delta
		if me.gants:
			me.gants.big = 1.0 - clampf(_boum / 0.32, 0.0, 1.0)
		if _boum <= 0.0:
			_blast()
	if pad.held("coup") or Input.is_key_pressed(KEY_SPACE):
		strike()
	if boss:
		for key: String in f:
			if f[key].pal:
				_think(key, f[key], delta)
		_spread(delta)
		_judge()
	else:
		for c in pals:
			c.follow(c.job.get("p", c.at), delta)


func _rest(delta: float) -> void:
	for c in pals:
		if boss:
			c.step(delta)
		else:
			c.follow(c.job.get("p", c.at), delta)
	if boss:
		_spread(delta)


func _center() -> Vector2:
	return Vector2(Interieur.ORIGIN.x + LieuArene.C.x, Interieur.ORIGIN.z + LieuArene.C.z)


func _keep_inside() -> void:
	var d := main.player.pos2() - _center()
	if d.length() > LieuArene.R:
		d = d.normalized() * LieuArene.R
		main.player.global_position.x = _center().x + d.x
		main.player.global_position.z = _center().y + d.y


func _shove(key: String, x: Dictionary, delta: float) -> void:
	## Le coup reçu nous fait glisser. Les cordes renvoient.
	if x.pal == null and x.id != recess.me() or x.pal and not boss:
		return
	var p := at_of(key) + (x.kick as Vector2) * delta
	var d := p - _center()
	if d.length() > LieuArene.R:
		var n := d.normalized()
		p = _center() + n * LieuArene.R
		x.kick = (x.kick as Vector2).bounce(n) * 0.7
	if x.pal:
		x.pal.at = p
	else:
		main.player.global_position.x = p.x
		main.player.global_position.z = p.y
	x.kick = (x.kick as Vector2).lerp(Vector2.ZERO, 1.0 - exp(-delta * 5.0))


# --- mes coups --------------------------------------------------------------------------------------------------------------------------------

func _on_key(id: String) -> void:
	if not running or phase != "combat" or mine().down:
		return
	match id:
		"coup":
			strike()
		"saut":
			if _boum <= 0.0:
				main.player.jump()
		"boum":
			boum()


func foes_of(k: int) -> Array:
	return f.keys().filter(func(key: String) -> bool: return f[key].k != k and not f[key].down)


func nearest(p: Vector2, k: int) -> String:
	var best := ""
	var bd := 1e9
	for key: String in foes_of(k):
		var d := at_of(key).distance_to(p)
		if d < bd:
			bd = d
			best = key
	return best


func strike() -> void:
	var me := mine()
	if _cool > 0.0 or me.down or _boum > 0.0 or phase != "combat" or not is_instance_valid(me.gants):
		return                           # les gants viennent d'être rangés : l'autre joueur est parti, la partie se referme
	var pl := main.player
	var p := pl.pos2()
	var to := nearest(p, side)
	if to != "" and at_of(to).distance_to(p) < 2.8:
		var d := (at_of(to) - p).normalized()
		pl.dir = d
		pl.rotation.y = atan2(d.x, d.y)
		if at_of(to).distance_to(p) > 1.0:
			me.kick = (me.kick as Vector2) + d * 2.2      # un petit pas en avant
	var third := int(me.serie) >= 2
	_cool = 0.34 if not third else 0.55
	_hand += 1
	me.gants.punch(_hand, third)
	Son.play("lancer", -8.0, 0.85 if third else 1.15)
	recess.tell({"e": "coup", "h": _hand % 2, "f": third})
	if to == "" or at_of(to).distance_to(p) > PORTEE:
		me.serie = 0
		return
	me.serie = 0 if third else int(me.serie) + 1
	me.serie_t = 1.1
	_hit(str(recess.me()), to, 2 if third else 1, 7.5 if third else 3.2)


func boum() -> void:
	var me := mine()
	if float(me.jauge) < 1.0 or me.down or phase != "combat" or _boum > 0.0:
		if float(me.jauge) < 1.0:
			Son.play("refus", -14.0)
		return
	me.jauge = 0.0
	_boum = 0.32
	Son.play("etoile_geante", -1.0)
	recess.tell({"e": "boum"})


func _blast() -> void:
	var me := mine()
	me.gants.big = 0.0
	me.gants.punch(0, true)
	me.gants.punch(1, true)
	var p := main.player.pos2()
	Settings.vibrate(50)
	_shake = 1.0
	main.fx.burst("etoile", main.player.global_position + Vector3(0, 0.8, 0), 24)
	for key: String in foes_of(side):
		if at_of(key).distance_to(p) < 2.9:
			_hit(str(recess.me()), key, 4, 10.0)


func _hit(from: String, to: String, n: int, force: float) -> void:
	## Ce coup a touché. Celui qui le reçoit décide : il a pu sauter, ou se relever à peine.
	var way := (at_of(to) - at_of(from)).normalized()
	var x: Dictionary = f[to]
	if f[from].k == side and from == str(recess.me()):
		mine().jauge = minf(1.0, float(mine().jauge) + 0.11 * n)
	if x.pal and boss or x.id == recess.me() and not x.pal:
		_take(to, n, way * force)
	else:
		recess.tell({"e": "touche", "q": to, "n": n, "v": [snappedf(way.x * force, 0.1), snappedf(way.y * force, 0.1)]})


func _take(key: String, n: int, v: Vector2) -> void:
	var x: Dictionary = f[key]
	if phase != "combat" or x.down or float(x.safe) > 0.0:
		return
	if x.pal and x.pal.hopping() or not x.pal and main.player.jump_t >= 0.08 and main.player.jump_t < 0.54:
		if not x.pal:
			say("Esquivé !", 0.7, Color("#a8ffd0"))
		return
	x.pv = maxi(0, int(x.pv) - n)
	x.safe = 0.42
	x.kick = v
	x.jauge = minf(1.0, float(x.jauge) + 0.07 * n)
	x.arme = -1.0
	if key == str(recess.me()):
		clean = false
	recess.tell({"e": "vie", "q": key, "c": x.pv, "n": n})
	_show_hit(key, n)


func _show_hit(key: String, n: int) -> void:
	var x: Dictionary = f[key]
	x.flash = 1.0
	var p := at_of(key)
	if p.x > 9000.0:
		return
	var at := Vector3(p.x, 0.75, p.y)
	main.fx.burst("etincelle" if n < 2 else "etoile", at, 7 if n < 2 else 14)
	Son.play("rebond", -4.0 if n < 2 else -1.0, randf_range(0.95, 1.15) if n < 2 else 0.75)
	arena.joy = minf(1.0, arena.joy + 0.10 * n)
	if x.pal:
		x.pal.mood("surpris", 0.7)
	elif x.id == recess.me():
		main.player.avatar.set_expression("surpris", 0.8)
		Settings.vibrate(35)
	if int(x.pv) <= 0 and not x.down:
		_fall(key, x)


func _fall(key: String, x: Dictionary) -> void:
	x.down = true
	x.kick = (x.kick as Vector2) * 1.2
	if x.gants:
		x.gants.tired = true
	Son.play("chute", -5.0)
	if x.pal:
		x.pal.stop()
		x.pal.frozen = 99.0
		x.pal.rig.play_loop("sit_ground", 0.2)
		x.pal.say(["Je vois des étoiles", "Boum, dit le derrière", "Bien joué !", "Je me repose un peu"][randi() % 4], 1.8)
	elif x.id == recess.me():
		main.player.stop_path()
		main.player.avatar.play_loop("sit_ground", 0.2)
		main.player.avatar.set_expression("pensif", 3.0)
	if key == str(recess.me()) and team > 1 and not foes_of(1 - side).is_empty():
		say("Assis ! Ton équipe continue", 1.8, Color("#ffe08a"))


# --- les habitants ------------------------------------------------------------------------------------------------------------------------------

func _think(key: String, x: Dictionary, delta: float) -> void:
	var c: Copain = x.pal
	if x.down:
		c.frozen = 9.0
		c.rig.play_loop("sit_ground", 0.2)
		c.follow(c.at, delta)
		return
	x.attente = float(x.attente) - delta
	var to := nearest(c.at, x.k)
	if to == "":
		c.step(delta)
		return
	var d := at_of(to) - c.at
	var l := d.length()
	var way := d / maxf(l, 0.01)
	if float(x.arme) >= 0.0:
		# il arme son coup : on le voit venir
		x.arme = float(x.arme) - delta
		if x.gants:
			x.gants.arm(1.0)
		c.steer(way, 0.05, delta)
		if float(x.arme) < 0.0:
			if x.gants:
				x.gants.arm(0.0)
			var third := int(x.serie) >= 2
			x.serie = 0 if third else int(x.serie) + 1
			x.serie_t = 2.4
			_hand += 1
			if x.gants:
				x.gants.punch(_hand, third)
			recess.tell({"e": "coup", "q": key, "h": _hand % 2, "f": third})
			Son.play("lancer", -11.0, 1.0)
			if l < PORTEE + 0.05:
				_hit(key, to, 2 if third else 1, 6.5 if third else 3.0)
			x.attente = [1.25, 0.80, 0.50][rank] * randf_range(0.8, 1.4)
		return
	# il voit partir un coup, et saute parfois
	if to == str(recess.me()) and _cool > 0.30 and l < 1.7 and not c.hopping() and randf() < [0.02, 0.05, 0.10][rank]:
		c.hop(0.5)
	if float(x.attente) <= 0.0 and l < PORTEE - 0.15:
		x.arme = [0.52, 0.36, 0.25][rank]
		return
	if float(x.jauge) >= 1.0 and l < 2.0:
		x.jauge = 0.0
		recess.tell({"e": "coup", "q": key, "h": 0, "f": true})
		if x.gants:
			x.gants.punch(0, true)
			x.gants.punch(1, true)
		main.fx.burst("etoile", c.global_position + Vector3(0, 0.8, 0), 16)
		if l < 2.4:
			_hit(key, to, 3, 9.0)
		x.attente = 1.4
		return
	var want := way
	if float(x.attente) > 0.35 and l < 2.3:
		want = (way.orthogonal() * float(x.tour) + way * clampf((l - 1.9) * 0.9, -0.8, 0.6))      # il tourne autour en attendant
		if randf() < delta * 0.5:
			x.tour = -float(x.tour)
	for o: String in f:
		if o != key and f[o].k == x.k and at_of(o).distance_to(c.at) < 0.9:
			want += (c.at - at_of(o)).normalized() * 0.8
	c.steer(want, clampf(want.length(), 0.0, 1.0), delta)
	c.face = way
	var q := c.at - _center()
	if q.length() > LieuArene.R:
		c.at = _center() + q.normalized() * LieuArene.R


func _spread(delta: float) -> void:
	if alone():
		return
	_spread_t -= delta
	if _spread_t > 0.0:
		return
	_spread_t = 0.12
	var b := PackedByteArray()
	b.resize(pals.size() * 4)
	var o := Interieur.ORIGIN
	for k in pals.size():
		b.encode_s16(k * 4, roundi((pals[k].at.x - o.x) * 100.0))
		b.encode_s16(k * 4 + 2, roundi((pals[k].at.y - o.z) * 100.0))
	recess.tell({"e": "suite", "t": snappedf(clock, 0.1), "b": b})


func hears(from: int, d: Dictionary) -> void:
	var chief: bool = from == crew[0]
	match Protocole.text(d.get("e"), 12):
		"coup":
			var key := Protocole.text(d.get("q"), 12) if d.has("q") and chief else str(from)
			if f.has(key) and f[key].gants:
				f[key].gants.punch(Protocole.num(d.get("h"), 0, 1), d.get("f") == true)
		"boum":
			if f.has(str(from)) and f[str(from)].gants:
				f[str(from)].gants.punch(0, true)
				f[str(from)].gants.punch(1, true)
				var p := spot_of(from)
				if p.x < 9000.0:
					main.fx.burst("etoile", Vector3(p.x, 0.8, p.y), 20)
		"touche":
			var key := Protocole.text(d.get("q"), 12)
			var v := Protocole.list(d.get("v"), 2)
			if f.has(key) and v.size() == 2 and f[key].k != int(sides.get(from, 0)) and (f[key].pal != null and boss or key == str(recess.me())) and at_of(key).distance_to(spot_of(from)) < 4.2:
				_take(key, Protocole.num(d.get("n"), 1, 4), Vector2(Protocole.real(v[0], -11, 11), Protocole.real(v[1], -11, 11)).limit_length(11.0))
			elif f.has(key) and chief and key == str(recess.me()) and v.size() == 2:
				_take(key, Protocole.num(d.get("n"), 1, 4), Vector2(Protocole.real(v[0], -11, 11), Protocole.real(v[1], -11, 11)).limit_length(11.0))
		"vie":
			var key := Protocole.text(d.get("q"), 12)
			if f.has(key) and (key == str(from) or chief and f[key].pal != null):
				f[key].pv = Protocole.num(d.get("c"), 0, VIE)
				_show_hit(key, Protocole.num(d.get("n"), 1, 4))
		"suite":
			var b: Variant = d.get("b")
			if chief and not boss:
				clock = Protocole.real(d.get("t"), 0.0, LONG)
				if b is PackedByteArray and b.size() == pals.size() * 4:
					for k in pals.size():
						pals[k].job["p"] = Vector2(b.decode_s16(k * 4) / 100.0 + Interieur.ORIGIN.x, b.decode_s16(k * 4 + 2) / 100.0 + Interieur.ORIGIN.z)
		"manche":
			var s := Protocole.list(d.get("s"), 2)
			if chief and not boss and s.size() == 2:
				score = [Protocole.num(s[0], 0, 9), Protocole.num(s[1], 0, 9)]
				_round_over(Protocole.num(d.get("g"), 0, 1))
		"reprise":
			if chief and not boss and phase == "pause":
				_new_round()
		"fini":
			var s := Protocole.list(d.get("s"), 2)
			if chief and not boss and s.size() == 2:
				score = [Protocole.num(s[0], 0, 9), Protocole.num(s[1], 0, 9)]
				over()


func left_by(id: int) -> void:
	super(id)
	var key := str(id)
	if f.has(key):
		f[key].pv = 0                    # il est parti : il ne se relève pas, son équipe finit sans lui
		f[key].down = true
		if is_instance_valid(f[key].gants):
			f[key].gants.queue_free()
			f[key].gants = null


# --- la fin ----------------------------------------------------------------------------------------------------------------------------------------

func result() -> Dictionary:
	var won: bool = score[side] > score[1 - side]
	var l := []
	var pts := float(PAIE[rank]) if won else (8.0 if score[side] > 0 else 5.0)
	if team > 1:
		pts *= 1.25
	if won and clean:
		pts += 6.0
		l.append(["etoile", "Pas un seul coup reçu : +6 points"])
	if not alone():
		pts *= 1.3
		l.append(["amis", "Avec de vrais joueurs : un tiers de points en plus"])
	l.push_front(["gant", "%s : %d manche%s à %d" % ["Gagné" if won else "Perdu", score[side], "s" if score[side] > 1 else "", score[1 - side]]])
	return {"etoiles": (3 if score[1 - side] == 0 else 2) if won else (1 if score[side] > 0 else 0), "part": 1.0, "mot": "Victoire !" if won else "Belle bagarre", "lignes": l, "gagne": won, "points": roundi(pts)}


func finish_scene(res: Dictionary) -> void:
	main.player.avatar.visible = true
	main.player.floored = false
	if mine().down:
		mine().down = false
		main.player.avatar.play_loop("idle", 0.2)
	arena.joy = 1.0
	super(res)


func camera(delta: float) -> Array:
	var p := main.player.global_position
	p.y = 0.0
	var to := nearest(main.player.pos2(), side)
	var q := p
	if to != "" and at_of(to).x < 9000.0:
		var t := at_of(to)
		q = p.lerp(Vector3(t.x, 0, t.y), 0.32)
	var c := _center()
	q = Vector3(c.x + (q.x - c.x) * 0.85, 0, c.y + (q.z - c.y) * 0.80)
	if _eye == Vector3.INF:
		_eye = q + Vector3(0, 5.3, 6.4)
	_eye = _eye.lerp(q + Vector3(0, 5.3, 6.4), 1.0 - exp(-delta * 5.0))
	var s := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.05 * _shake
	return [_eye + s, _eye + s + Vector3(0, -4.7, -6.4), 47.0]


# --- affichage --------------------------------------------------------------------------------------------------------------------------------------------

func _bar(r: Rect2, part: float, col: Color, flash: float) -> void:
	draw_style_box(Style.box(Color(0.16, 0.13, 0.32, 0.55), int(r.size.y * 0.5), 0, 0), r.grow(4))
	if part > 0.01:
		draw_style_box(Style.box(col.lerp(Color.WHITE, flash * 0.7), int(r.size.y * 0.5), 0, 0), Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * part), r.size.y)))
	for k in range(1, 6):
		draw_line(Vector2(r.position.x + r.size.x * k / 6.0, r.position.y + 2), Vector2(r.position.x + r.size.x * k / 6.0, r.end.y - 2), Color(1, 1, 1, 0.35), 2.0)


func _tags() -> void:
	for key: String in f:
		if key == str(recess.me()) or f[key].down:
			continue
		var p := at_of(key)
		if p.x > 9000.0:
			continue
		var o := over_head(Vector3(p.x, 1.52, p.y))
		_text(Style.F_FORT, _short(f[key].nom), o + Vector2(0, -12), 20, COULS[f[key].k].lightened(0.45))
		_bar(Rect2(o.x - 46, o.y - 4, 92, 9), float(f[key].shown) / VIE, COULS[f[key].k], f[key].flash)
		if float(f[key].arme) >= 0.0:
			_text(Style.F_TITRE, "!", o + Vector2(0, -36), 40, Color("#ffd45e"))


func _paint() -> void:
	var c := _plate(760.0)
	limit = LONG
	var hurry := clock < 12.0 and phase == "combat"
	draw_arc(c, 30, -PI * 0.5, -PI * 0.5 + TAU * clampf(clock / LONG, 0.0, 1.0), 48, Style.CORAIL if hurry else Style.LAVANDE, 8.0, true)
	var s := str(maxi(0, ceili(clock)))
	draw_string(Style.F_TITRE, c + Vector2(-Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x * 0.5, 9), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Style.CORAIL if hurry else Style.NUIT)
	for k in 2:
		# mon équipe à gauche
		var t := side if k == 0 else 1 - side
		var x := c.x - 352.0 if k == 0 else c.x + 62.0
		var l: Array = f.values().filter(func(q: Dictionary) -> bool: return q.k == t)
		for j in l.size():
			var two := l.size() > 1
			var y := c.y + (2.0 if not two else -13.0 + 33.0 * j)
			draw_string(Style.F_FORT, Vector2(x, y - 6), Langue.t(_short(l[j].nom)), HORIZONTAL_ALIGNMENT_LEFT, 180, 17 if two else 21, Style.NUIT)
			_bar(Rect2(x, y, 208, 8 if two else 12), float(l[j].shown) / VIE, COULS[t], l[j].flash)
		for j in MANCHES:
			draw_texture_rect(Style.icon("etoile"), Rect2(x + 222.0 + 32.0 * j, c.y - 16.0, 32, 32), false, Color("#ffc53d") if j < int(score[t]) else Color(Style.NUIT, 0.16))


func _short(n: String) -> String:
	return n if n.length() <= 14 else n.substr(0, 13) + "…"


func quit_text() -> String:
	return "Le combat s'arrête, et il ne rapporte rien. Tu pourras revenir quand tu veux."


func tune() -> String:
	return "combat" if phase == "combat" else "fete"
