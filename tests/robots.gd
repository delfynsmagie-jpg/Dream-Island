extends RefCounted
## Des mains automatiques pour les quatorze maisons de la ville. Elles ne trichent pas : elles passent par les mêmes commandes que le doigt
## (le manche, les touches, les cartes). Le joueur fictif et les essais à deux s'en servent.
##   const Robots := preload("res://tests/robots.gd")
##   Robots.play(main, main.defis.game)

const PAS := 0.12                    ## secondes entre deux décisions


static func play(main: Main, n: PartieRecre) -> void:
	match n.kind:
		"chaises": _chaises(n as ChaisesMusicales)
		"danse": _danse(n as PisteDeDanse)
		"bowling": _bowling(n as Bowling)
		"neige": _neige(n as BatailleNeige)
		"palet": (n as Palet).robot = ball(n as Foot)
		"foot": (n as Foot).robot = ball(n as Foot)
		"golf": _golf(n as MiniGolf)
		"voleur": _voleur(main, n as VoleurDeChapeau)
		"mode": _mode(n as DefileDeMode)
		"cuisine": _cuisine(main, n as CuisineEnFolie)
		"mystere": _mystere(main, n as ChambreClose)
		"dames", "quatre", "memory": _table(n as JeuTable)
		"portrait", "photo": _studio(n as StudioPhoto)


static func alive(n: PartieRecre) -> bool:
	return is_instance_valid(n) and n.running


static func _sleep(n: Node, s: float) -> void:
	await n.get_tree().create_timer(s).timeout


static func _walk_to(main: Main, place: LieuDefi, to: Vector2) -> Vector2:
	## Le manche, pour suivre le chemin jusqu'à cet endroit de la salle.
	var goal: Vector2 = place.to_world(to)
	var path := place.walk.find_path(main.player.pos2(), goal)
	var q: Vector2 = path[0] if not path.is_empty() else goal
	if q.distance_to(main.player.pos2()) < 0.25 and path.size() > 1:
		q = path[1]
	return (q - main.player.pos2()).normalized()


static func ball(g: Foot) -> Callable:
	## Il court derrière le ballon (ou le palet), vise le but, et tire dès qu'il est dessus.
	return func() -> Vector2:
		var p := g.me_at()
		var b := g.ball.at2()
		var to := (Foot.goal_of(g.side) - b).normalized()
		if p.distance_to(b) < 1.5 and (b - p).normalized().dot(to) > 0.2:
			g.shoot()
			return to
		return ((b - to * 1.1 if (p - b).dot(to) > -0.2 else b) - p).limit_length(1.0)


static func _chaises(g: ChaisesMusicales) -> void:
	g.robot = func() -> Vector2:
		var p := g.me_at() - ChaisesMusicales.C
		if g.step_ == "stop":
			var k := g._free_chair(g.me_at(), 99.0)
			return (g.chairs[k][1] - g.me_at()).normalized() if k >= 0 else Vector2.ZERO
		return (Vector2(p.y, -p.x).normalized() + p.normalized() * clampf(g._near(g.chairs.size()) + 0.35 - p.length(), -1.0, 1.0)).limit_length(1.0)


static func _danse(g: PisteDeDanse) -> void:
	if DisplayServer.get_name() == "headless":
		g.concert.alone = true           # pas de carte son ici : le temps passe tout seul
	g.robot = func() -> void:
		for n: Array in g.concert.notes:
			var d := g.concert.t - float(n[0])
			if d < 0.0:
				break
			if int(n[2]) == 0 and d < 0.08 and int(float(n[0]) * 10.0) % 9 != 0:
				g.press(int(n[1]))


static func _bowling(g: Bowling) -> void:
	var st := {"t": 0.0, "n": 0}
	g.robot = func(what: String) -> Variant:
		if what == "manche":
			return Vector2(sin(st.n * 1.7) * 0.4, 0) if g.phase == "vise" and not g.loading else Vector2.ZERO
		if g.phase != "vise":
			st.t = 0.0
			return false
		st.t += g.get_process_delta_time()
		if st.t > 0.6 and not g.loading:
			st.n += 1
			return true
		return g.loading and (g.power < 0.6 or absf(g.aim - clampf(-g.at / 10.6, -0.08, 0.08)) > 0.014)


static func _neige(g: BatailleNeige) -> void:
	g.robot = func() -> Vector2:
		var best := ""
		var bd := 1e9
		for key: String in g.folk:
			if g.sides[key] != g.side and float(g.folk[key].gele) <= 0.0 and g.me_at().distance_to(g.at_of(key)) < bd:
				bd = g.me_at().distance_to(g.at_of(key))
				best = key
		if best == "":
			return Vector2.ZERO
		var d := (g.at_of(best) - g.me_at()).normalized()
		if bd < 6.5 and g.main.player.dir.dot(d) > 0.5:
			g.shoot()
		return d if bd > 3.6 else d.orthogonal() * 0.7 + d * 0.15


static func _golf(g: MiniGolf) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	while alive(g):
		if g.my_turn():
			var me: Dictionary = g.balls[g.my_key()]
			var best := Vector2.ZERO
			var bv := 1e9
			for i in 24:
				var v := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.8, GolfTrou.FORT) if i % 3 else (g.hole.cup - me.b.p as Vector2).normalized().rotated(rng.randf_range(-0.1, 0.1)) * rng.randf_range(1.0, GolfTrou.FORT)
				var e := g.hole.value(g.hole.dry_run(me.b.p, v, g.step_t))
				if e < bv:
					bv = e
					best = v
				if i % 8 == 7:
					await g.get_tree().process_frame
					if not alive(g) or not g.my_turn():
						break
			if alive(g) and g.my_turn():
				g.strike(best)
		await _sleep(g, PAS)


static func _voleur(main: Main, g: VoleurDeChapeau) -> void:
	var goal := func() -> Vector2:
		if g.i_steal():
			if g.gone_hat < 0 and g.step_t > 6.0:
				var b := Vector2.INF
				for i in g.stands.size():
					if b == Vector2.INF or g.hat_at(i).distance_to(g.me_at()) < b.distance_to(g.me_at()):
						b = g.hat_at(i)
				return b
		elif not g.todo.get(g.my_key(), []).is_empty():
			return g.station(g.todo[g.my_key()][0])
		return Vector2.INF
	g.robot = func(what: String) -> Variant:
		var to: Vector2 = goal.call()
		if what == "main":
			return to != Vector2.INF and g.me_at().distance_to(to) < 1.2
		if to == Vector2.INF or g.me_at().distance_to(to) < 1.1:
			return Vector2.ZERO
		return _walk_to(main, g.place, to)
	var talked := -1
	var voted := -1
	while alive(g):
		if g.step_ == "parole" and talked < g.round_ and g.step_t > 2.0:
			talked = g.round_
			g._i_say(0, "", int(g.places.get(g.my_key(), [0])[0]))
			await _sleep(g, 1.0)
			if alive(g):
				g._i_say(2, g._most_suspect(g.my_key()), 0)
		if alive(g) and g.step_ == "vote" and voted < g.round_ and g.step_t > 0.6:
			voted = g.round_
			g.act({"a": "vote", "q": g._most_suspect(g.my_key())})
		await _sleep(g, PAS)


static func _mode(g: DefileDeMode) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := {}
	while alive(g):
		if g.step_ == "habille" and is_instance_valid(g._dress) and not g._sent:
			await _sleep(g, 1.5)
			if not alive(g) or not is_instance_valid(g._dress):
				continue
			var l := DefileDeMode.compose(DefileDeMode.THEMES[g.theme_], 1.0, rng)
			g._dress.look.merge({"top": l.top, "bottom": l.bottom, "shoes": l.shoes, "hat": l.hat}, true)
			g._dress._ok.pressed.emit()
		elif g.step_ == "passe" and not seen.has(g.who) and g.step_t > DefileDeMode.MARCHE + 0.4:
			seen[g.who] = true
			if g.who == g.my_key():
				g._strike_pose(1)
			else:
				g._rate(3 + seen.size() % 3)
		await _sleep(g, PAS)


static func _cuisine(main: Main, g: CuisineEnFolie) -> void:
	var goal := func() -> Array:
		var me := g.my_key()
		var h: String = g.hands[me]
		var best := []
		var bd := 1e9
		var want := g._wants(g.side)
		for q: Array in g._stations(g.side):
			var a := g.can(me, q[0], q[1])
			if a == "" or a == "jette" and h != "charbon" and not g._useless(me) or a == "jette" and CuisineEnFolie.COULS.has(h):
				continue
			if a == "prend" and not g.place.info.caisses[q[1]][2] in want:
				continue
			var d: float = g.me_at().distance_to(q[2]) - (6.0 if a in ["sert", "livre"] else 0.0)
			if d < bd:
				bd = d
				best = [a, q[1], q[2]]
		return best
	g.robot = func(what: String) -> Variant:
		var b: Array = goal.call()
		if b.is_empty():
			return Vector2.ZERO if what == "manche" else false
		var near := g._near(g.my_key(), g.me_at())
		var there: bool = not near.is_empty() and near[0] == b[0] and near[1] == b[1]
		if what == "main":
			return there
		return Vector2.ZERO if there else _walk_to(main, g.place, b[2])


static func _mystere(main: Main, g: ChambreClose) -> void:
	## Il fouille, il dit ses indices, puis il résout. À plusieurs, on se partage le travail : deux mains sur les mêmes leviers se gêneraient.
	var go := func(p: Vector2, look: Vector2) -> void:
		main.player.teleport(g.place.walk.free_spot(g.place.to_world(p)), look)
	var use := func() -> void:
		g.pad.hit.emit("main")
	var turn := maxi(0, g.crew.find(g.recess.me()))
	var mine := func(k: int) -> bool: return g.crew.size() < 2 or k % g.crew.size() == turn
	g.robot = func() -> Vector2: return Vector2.ZERO
	while alive(g) and g.step_ != "jeu":
		await _sleep(g, PAS)
	var idle := 0
	while alive(g) and g.step_ == "jeu":
		if not g.untold().is_empty():
			g._tell_mine()
		var l := range(8).filter(func(k: int) -> bool: return not g.found.has(k) and (mine.call(k) or idle > 20))
		if not l.is_empty():
			if g._search <= 0.0:
				go.call(g.spot(l[0]), Vector2(0, -1))
				await _sleep(g, 0.3)
				if alive(g):
					use.call()
			await _sleep(g, 0.6)
			continue
		if range(g.pieces.size()).any(func(k: int) -> bool: return not g.knows(k)):
			idle += 1
			await _sleep(g, 0.3)
			continue
		if not g.solved.has("coffre") and mine.call(0):
			var c: Array = g.place.info.coffre
			go.call(Vector2(c[3], c[4]), Vector2(0, -1))
			await _sleep(g, 0.4)
			if alive(g):
				g.act({"a": "code", "v": g.digits.map(func(x: String) -> int: return g.count[x])})
		elif not g.solved.has("bougies") and mine.call(1):
			for k in 5:
				if alive(g) and bool(g.target[k]) != bool(g.burning[k]):
					go.call(Vector2(g.place.info.bougie_la[0], g.place.info.bougies[k][2]), Vector2(-1, 0))
					await _sleep(g, 0.4)
					if alive(g):
						use.call()
					await _sleep(g, 0.3)
		elif not g.solved.has("leviers") and mine.call(0):
			for k: int in g.levers:
				if alive(g) and k not in g.pulled:
					go.call(Vector2(g.place.info.leviers[k][0], g.place.info.levier_la[1]), Vector2(0, -1))
					await _sleep(g, 0.4)
					if alive(g):
						use.call()
					await _sleep(g, 0.3)
		elif g.solved.size() >= 3 and mine.call(0):
			var st := {"i": 0}
			go.call(Vector2(g.cell_at(g.way[0]).x, 1.7), Vector2(0, -1))
			g.robot = func() -> Vector2:
				if st.i >= g.way.size():
					return Vector2.ZERO
				var to := g.cell_at(g.way[st.i])
				if st.i == 0 and g.me_at().y > 1.2 and absf(to.x - g.me_at().x) > 0.12:
					return Vector2(signf(to.x - g.me_at().x), 0)
				if to.distance_to(g.me_at()) < 0.14:
					st.i += 1
				return (to - g.me_at()).normalized() * 0.7
			var late := Time.get_ticks_msec() + 20000
			while alive(g) and g.step_ == "jeu" and Time.get_ticks_msec() < late and st.i < g.way.size():
				await _sleep(g, PAS)
			if is_instance_valid(g):
				g.robot = func() -> Vector2: return Vector2.ZERO
		await _sleep(g, 0.4)
	if alive(g):
		g.robot = func() -> Vector2: return (Vector2(0, -5.6) - g.me_at()).limit_length(1.0)


static func _table(g: JeuTable) -> void:
	## Aux dames, à quatre à la suite, au memory : on réfléchit comme l'habitant le plus fort.
	while alive(g):
		if g.my_turn():
			var keep := g.rank
			g.rank = 2
			_forget(g)
			var m: Array = []
			var late := Time.get_ticks_msec() + 6000
			while alive(g) and m.is_empty() and g.my_turn() and Time.get_ticks_msec() < late:
				m = g.ponder()
				await g.get_tree().process_frame
			if not is_instance_valid(g):
				return
			g.rank = keep
			_forget(g)
			if not m.is_empty() and alive(g):
				g.play(m)
		await _sleep(g, PAS)


static func _forget(g: JeuTable) -> void:
	if "_jobs" in g:
		(g.get("_jobs") as Array).clear()


static func _studio(g: StudioPhoto) -> void:
	while alive(g) and g.step_ != "pose":
		await _sleep(g, PAS)
	if alive(g):
		g._choose("pose", 2)
		g._choose("humeur", 1)
