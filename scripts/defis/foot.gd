class_name Foot
extends PartieStade
## Le foot géant : trois contre trois, un ballon plus grand que nous. Première équipe à cinq buts, ou celle qui mène à la fin du temps.
## Des habitants complètent les équipes. Le meneur fait rouler le ballon, compte les buts et fait jouer les habitants.

const LONG := 110.0
const BUTS := 5
const NOMS := ["Les Rouges", "Les Bleus"]
const PAIE := [18, 26, 36]
const VITE := [2.7, 3.2, 3.7]

var ball: BallonGeant
var score := [0, 0]
var clock := LONG
var phase := ""                      ## « jeu », « but », « engage »
var last := ""                       ## qui a touché le ballon en dernier
var golds := false                   ## prolongation : le prochain but gagne

var _wait := 0.0


func _prepare(d: Dictionary) -> void:
	stade = place as LieuStade
	word_y = 176.0
	limit = 3600.0
	for id: Variant in Protocole.dict(d.get("camps")):
		sides[int(id)] = clampi(int(d.camps[id]), 0, 1)
	side = int(sides.get(recess.me(), 0))
	add_pad("Glisse pour te déplacer")
	pad.add_key("tir", "foot", Style.CORAIL, 88, Vector2(130, 132), "Tirer")
	pad.add_key("lob", "monter", Style.SOLEIL.darkened(0.04), 58, Vector2(300, 90), "En cloche")
	pad.add_key("saut", "saut", Style.CIEL, 54, Vector2(104, 300), "Sauter")
	add_sprint(Vector2(262, 246))
	pad.hit.connect(_on_key)
	var who: Array = d.get("qui", [])
	var n := 0
	for k in 2:
		var real: Array = crew.filter(func(id: int) -> bool: return int(sides.get(id, 0)) == k)
		for id: int in real:
			_add(str(id), k, null, id, name_of(id))
		for j in maxi(0, 3 - real.size()):
			if n >= who.size():
				break
			var c := Copain.make(main, who[n], stade.at_field(_post(k, real.size() + j)), Vector2(1 if k == 0 else -1, 0), stade, stade.walk)
			c.team = k
			c.pace = VITE[rank]
			pals.append(c)
			_add("b%d" % n, k, c, 0, c.nom)
			n += 1
	ball = new_ball(Vector2.ZERO)
	stade.joy = 0.5
	_board()


func _post(k: int, j: int) -> Vector2:
	## La place de départ : les Rouges à gauche, les Bleus à droite. Le dernier garde le but.
	var s := -1.0 if k == 0 else 1.0
	return [Vector2(2.6 * s, 0.0), Vector2(5.2 * s, 2.4), Vector2(8.6 * s, 0.0)][j % 3]


func _rank_in(id: int) -> int:
	return maxi(0, crew.filter(func(x: int) -> bool: return int(sides.get(x, 0)) == int(sides.get(id, 0))).find(id))


func start_at() -> Array:
	return [stade.at_field(_post(side, _rank_in(recess.me()))), Vector2(1 if side == 0 else -1, 0)]


func go() -> void:
	super()
	phase = "jeu"
	say("C'est parti !", 1.4, Color("#ffe08a"))
	Son.play("sifflet", -4.0)


func may_move() -> bool:
	return phase == "jeu"


static func goal_of(k: int) -> Vector2:
	## Le but où l'équipe k doit marquer.
	return Vector2(LieuStade.FX, 0) if k == 0 else Vector2(-LieuStade.FX, 0)


func aim(key: String, b: BallonGeant, face: Vector2) -> Vector2:
	## Si l'on regarde à peu près vers le but, le tir y va. Sinon, il part où l'on regarde.
	var g := goal_of(folk[key].k) + Vector2(0, clampf(b.p.z * 0.25, -1.1, 1.1))
	var to := (g - b.at2()).normalized()
	return face.lerp(to, 0.78).normalized() if face.dot(to) > 0.42 else face


func kicked(key: String, _b: BallonGeant) -> void:
	last = key


# --- le temps qui passe -------------------------------------------------------------------------------------------------------------

func _on_key(id: String) -> void:
	if not running or phase != "jeu":
		return
	match id:
		"tir":
			shoot()
		"lob":
			shoot(true)
		"course":
			sprint()
		"saut":
			main.player.jump()


func _turn(delta: float) -> void:
	_breathe(delta)
	_shake = maxf(0.0, _shake - delta * 2.0)
	if Input.is_key_pressed(KEY_SPACE):
		shoot()
	if phase == "jeu":
		_contacts(delta)
	var n := maxi(1, ceili(delta / 0.017))
	for k in n:
		var g := ball.step(delta / n)
		if g != 0 and boss and phase == "jeu":
			_goal(0 if g > 0 else 1)
	if boss:
		_lead(delta)
	else:
		for c in pals:
			c.follow(c.job.get("p", c.at), delta)
	_board()


func _lead(delta: float) -> void:
	## Ce que seul le meneur décide.
	if phase == "but":
		_wait -= delta
		for c in pals:
			c.step(delta)
		if _wait <= 0.0:
			if score[0] >= BUTS or score[1] >= BUTS or golds or clock <= 0.0:
				_finish()
			else:
				recess.tell({"e": "reprise"})
				_kick_off()
	elif phase == "jeu":
		clock -= delta
		for key: String in folk:
			if folk[key].pal:
				_think(key, folk[key], delta)
		if ball.quiet > 4.0:
			# coincé dans un coin : l'arbitre le remet au milieu
			ball.put(Vector2(0, randf_range(-1.0, 1.0)), 2.4)
			say("Au milieu !", 1.0, Color("#ffe08a"))
			Son.play("sifflet", -8.0)
		if clock <= 0.0 and not golds:
			if score[0] == score[1]:
				golds = true
				clock = 25.0
				recess.tell({"e": "or"})
				_golden()
			else:
				_finish()
		elif clock <= 0.0:
			_finish()
	_spread(delta, {"t": snappedf(clock, 0.1)})


func _golden() -> void:
	say("Égalité ! Le prochain but gagne", 2.0, Color("#ffe08a"))
	Son.play("sifflet", -4.0)
	stade.joy = 1.0


func _finish() -> void:
	recess.tell({"e": "fini", "s": score})
	over()


func _goal(k: int) -> void:
	score[k] += 1
	recess.tell({"e": "but", "g": k, "s": score, "q": last})
	_show_goal(k, last)


func _show_goal(k: int, who: String) -> void:
	phase = "but"
	_wait = 2.8
	_shake = 1.0
	stade.joy = 1.0
	var by: Dictionary = folk.get(who, {})
	var own: bool = not by.is_empty() and by.k != k
	if not by.is_empty() and not own:
		by.but = int(by.but) + 1
	say("BUT ! %s" % (NOMS[k] if by.is_empty() or own else _short(by.nom)), 2.4, COULS[k].lightened(0.35))
	Son.play("bravo" if k == side else "gong", -4.0)
	Settings.vibrate(60)
	var g := Vector3(LieuStade.FX * (1 if k == 0 else -1), 1.2, 0) + LieuStade.C + Interieur.ORIGIN
	for f: String in ["etoile", "petale", "etincelle"]:
		main.fx.burst(f, g, 18)
	for x: Dictionary in folk.values():
		if x.k == k:
			if x.pal:
				x.pal.hop(0.5)
				x.pal.mood("rieur", 2.6)
			elif x.id == recess.me():
				main.player.avatar.play_action("hourra")
				main.player.avatar.set_expression("rieur", 2.6)


func _kick_off() -> void:
	phase = "jeu"
	ball.put(Vector2.ZERO, 1.6)
	var at := start_at()
	main.player.teleport(at[0], at[1])
	var seen := [0, 0]
	for key: String in folk:
		var x: Dictionary = folk[key]
		if x.pal == null:
			seen[x.k] += 1
	for c in pals:
		c.put(stade.at_field(_post(c.team, seen[c.team])), Vector2(1 if c.team == 0 else -1, 0))
		seen[c.team] += 1
	Son.play("sifflet", -5.0)


# --- les habitants ------------------------------------------------------------------------------------------------------------------

func _think(key: String, x: Dictionary, delta: float) -> void:
	## Le plus proche va au ballon, un autre reste devant le but, le dernier se place pour la passe.
	var c: Copain = x.pal
	x.froid = maxf(0.0, float(x.froid) - delta)
	var p := at_of(key)
	var b := ball.at2() + Vector2(ball.v.x, ball.v.z) * 0.28
	var mates := folk.keys().filter(func(o: String) -> bool: return folk[o].k == x.k and at_of(o).x < 9000.0)
	mates.sort_custom(func(a: String, o: String) -> bool: return at_of(a).distance_squared_to(b) < at_of(o).distance_squared_to(b))
	var own := goal_of(1 - int(x.k))
	var theirs := goal_of(x.k)
	var want: Vector2
	var place_ := mates.find(key)
	if place_ == 0:
		# derrière le ballon, dans l'axe du but
		var to := (theirs - b).normalized()
		var behind := b - to * (ball.r + 0.55)
		want = behind if (p - b).dot(to) > 0.15 or p.distance_to(behind) > 1.2 else b
	elif place_ == mates.size() - 1:
		want = own.lerp(b, 0.20) if absf(b.x - own.x) > 4.0 else own.lerp(b, 0.55)
		want.y = clampf(want.y, -1.6, 1.6) if absf(b.x - own.x) > 4.0 else want.y
	else:
		want = b.lerp(theirs, 0.35) + Vector2(0, 2.6 if b.y < 0.0 else -2.6)
	want.x = clampf(want.x, -LieuStade.FX + 0.5, LieuStade.FX - 0.5)
	want.y = clampf(want.y, -LieuStade.FZ + 0.5, LieuStade.FZ - 0.5)
	var d := want - p
	c.steer(d, clampf(d.length() * 1.6, 0.0, 1.0), delta)
	if place_ != 0 and d.length() < 0.4:
		c.face = (b - p).normalized()
	if p.distance_to(ball.at2()) < PRES and ball.p.y < 1.7 and float(x.froid) <= 0.0:
		x.envie = float(x.envie) - delta
		var to := (theirs - ball.at2()).normalized()
		var front := (ball.at2() - p).normalized().dot(to) > 0.25
		if float(x.envie) <= 0.0 and front or absf(ball.p.x - own.x) < 2.4 and front:
			x.envie = [1.1, 0.75, 0.45][rank] * randf_range(0.7, 1.4)
			x.froid = 0.7
			var miss := [0.42, 0.26, 0.13][rank] as float
			var way := to.rotated(randf_range(-miss, miss))
			c.face = way
			c.rig.play_action("tir", 0.06, 1.35)
			_kick(ball, way, TIR * [0.78, 0.88, 0.98][rank], randf_range(2.2, 4.4))
			last = key


func hears(from: int, d: Dictionary) -> void:
	var chief: bool = from == crew[0]
	match Protocole.text(d.get("e"), 12):
		"pousse":
			_hear_push(from, d)
		"frappe":
			if chief:
				last = str(from)
				if folk.has(str(from)) and is_instance_valid(folk[str(from)].body) and folk[str(from)].body is Ami:
					(folk[str(from)].body as Ami).avatar.play_action("tir", 0.06, 1.35)
				Son.play("frappe", -6.0)
		"suite":
			if chief and not boss:
				clock = Protocole.real(d.get("t"), -5.0, LONG)
				_hear_all(d.get("b"))
		"but":
			var s := Protocole.list(d.get("s"), 2)
			if chief and not boss and s.size() == 2:
				score = [Protocole.num(s[0], 0, 99), Protocole.num(s[1], 0, 99)]
				_show_goal(Protocole.num(d.get("g"), 0, 1), Protocole.text(d.get("q"), 12))
		"reprise":
			if chief and not boss and phase == "but":
				_kick_off()
		"or":
			if chief and not boss:
				golds = true
				_golden()
		"fini":
			var s := Protocole.list(d.get("s"), 2)
			if chief and not boss and s.size() == 2:
				score = [Protocole.num(s[0], 0, 99), Protocole.num(s[1], 0, 99)]
				over()


func left_by(id: int) -> void:
	super(id)
	folk.erase(str(id))


# --- la fin -------------------------------------------------------------------------------------------------------------------------

func result() -> Dictionary:
	var won: bool = score[side] > score[1 - side]
	var draw_: bool = score[side] == score[1 - side]
	var mine_n: int = mine().but
	var pts: float = float(PAIE[rank]) if won else (float(PAIE[rank]) * 0.55 if draw_ else 7.0)
	var l := [["foot", "%s : %d à %d" % ["Gagné" if won else ("Match nul" if draw_ else "Perdu"), score[side], score[1 - side]]]]
	if mine_n > 0:
		pts += mine_n * 3.0
		l.append(["etoile", "%d but%s à toi : +%d points" % [mine_n, "s" if mine_n > 1 else "", mine_n * 3]])
	if won and score[1 - side] == 0:
		pts += 6.0
		l.append(["bouclier", "Aucun but encaissé : +6 points"])
	if not alone():
		pts *= 1.3
		l.append(["amis", "Avec de vrais joueurs : un tiers de points en plus"])
	return {"etoiles": (3 if score[side] - score[1 - side] >= 2 else 2) if won else (1 if draw_ or score[side] > 0 else 0), "part": 1.0, "mot": "Victoire !" if won else ("Match nul" if draw_ else "Beau match"), "lignes": l, "gagne": won, "points": roundi(pts), "record": false}


func finish_scene(res: Dictionary) -> void:
	stade.joy = 1.0
	super(res)


func _exit_tree() -> void:
	if is_instance_valid(stade):
		stade.screen.text = "0 – 0"
		stade.small.text = ""
	super()


# --- affichage ----------------------------------------------------------------------------------------------------------------------

func _board() -> void:
	stade.screen.text = "%d – %d" % [score[0], score[1]]
	stade.small.text = Langue.t("Prolongation") if golds else "%d s" % maxi(0, ceili(clock))


func _short(n: String) -> String:
	return n if n.length() <= 12 else n.substr(0, 11) + "…"


func _tags() -> void:
	for key: String in folk:
		if key == str(recess.me()):
			continue
		var q := at_of(key)
		if q.x > 9000.0:
			continue
		var w := stade.at_field(q)
		_text(Style.F_FORT, _short(folk[key].nom), over_head(Vector3(w.x, 1.50, w.y)) + Vector2(0, -6), 18, COULS[folk[key].k].lightened(0.45))


func _paint() -> void:
	var c := _plate(560.0)
	var hurry := clock < 15.0 and phase == "jeu"
	draw_arc(c, 30, -PI * 0.5, -PI * 0.5 + TAU * clampf(clock / LONG, 0.0, 1.0), 48, Style.CORAIL if hurry else Style.LAVANDE, 8.0, true)
	var s := str(maxi(0, ceili(clock)))
	draw_string(Style.F_TITRE, c + Vector2(-Style.F_TITRE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x * 0.5, 9), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Style.NUIT)
	for k in 2:
		var x := c.x - 262.0 if k == 0 else c.x + 60.0
		var t := Langue.t(NOMS[k]) + ("" if k != side else "  •")
		draw_string(Style.F_FORT, Vector2(x, c.y - 6), t, HORIZONTAL_ALIGNMENT_CENTER, 130, 19, COULS[k].darkened(0.12))
		var n := str(score[k])
		draw_string(Style.F_TITRE, Vector2(x + 138.0, c.y + 15), n, HORIZONTAL_ALIGNMENT_CENTER, 54, 42, COULS[k])
		for j in BUTS:
			draw_circle(Vector2(x + 25.0 + j * 20.0, c.y + 14.0), 6.0, COULS[k] if j < int(score[k]) else Color(Style.NUIT, 0.14))
	# où est le ballon, quand il est haut : son ombre portée sur l'herbe suffit ; hors de l'écran, une flèche
	var b := stade.at_field(ball.at2())
	var at := over_head(Vector3(b.x, 0.6, b.y))
	if not Rect2(Vector2.ZERO, size).grow(-20).has_point(at):
		_pointer(b, Color("#ffe08a"))


func quit_text() -> String:
	return "Le match s'arrête pour toi, et il ne rapporte rien. Tu pourras revenir quand tu veux."


func tune() -> String:
	return "course" if phase == "jeu" else "fete"
