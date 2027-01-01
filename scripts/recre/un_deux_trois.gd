class_name UnDeuxTrois
extends JeuChacun
## « 1, 2, 3, soleil » géant, sur la grande avenue. Tant que le soleil dort, côté lune, on court vers lui ; dès qu'il se retourne, plus personne ne bouge.
## Trois manches. Son rythme sort du même tirage sur tous les téléphones : chacun voit le même soleil, et chacun juge ses propres pas.
## Celui qui mène fait courir les habitants, range les arrivées et compte les points.

const LUI := Vector2(0.0, 17.6)      ## le soleil, au bord de la place
const TOUCHE := 2.7                  ## à cette distance, on l'a touché
const LIGNE := 40.2                  ## la ligne de départ, côté quai
const LARGEUR := 2.7                 ## demi-largeur de la piste
const MANCHES := 3
const DUREE := 45.0                  ## secondes au plus par manche
const SUITE := 9.0                   ## ce qu'il reste aux autres, une fois le premier arrivé
const TOURNE := 0.24                 ## le temps que met le soleil à se retourner
const ALLURE := 0.82                 ## on trottine : à pleine vitesse, la piste serait trop courte
const GAINS := [10, 8, 6, 5, 4, 3, 2]     ## puis un point pour tous ceux qui arrivent
## facile, normal, difficile : secondes pour se figer, mètres perdus si l'on est vu (0 : retour à la ligne), allure des habitants,
## leur chance de se faire voir, chance d'une pause avant « soleil », secondes d'un nombre à l'autre
const RANGS := [
	{"grace": 0.55, "recule": 4.0, "eux": 2.5, "vus": 0.30, "pause": 0.0, "compte": [0.60, 1.0]},
	{"grace": 0.40, "recule": 8.0, "eux": 2.85, "vus": 0.20, "pause": 0.12, "compte": [0.42, 0.95]},
	{"grace": 0.28, "recule": 0.0, "eux": 3.15, "vus": 0.12, "pause": 0.35, "compte": [0.28, 0.92]},
]

var seed_ := 0
var round_ := 0
var t0 := 0.4                        ## l'instant où le soleil commence à compter, dans cette manche
var cycle := []                      ## les comptes de la manche : {a, n: [t, t, t], s, b}
var order := []                      ## ceux qui l'ont touché, dans l'ordre
var arrived := false                 ## moi
var seen := 0                        ## combien de fois il m'a vu
var wins := 0                        ## manches où je suis arrivé le premier

var _i := 0                          ## le compte en cours
var _said := 0
var _looks := false
var _eyes := 0.0                     ## depuis combien de temps il regarde, sur cet écran-ci
var _placed := true
var _gate := false
var _last := Vector2.INF
var _held := 0.0                     ## vu : on ne bouge plus un instant
var _spared := -1                    ## le regard qui m'a déjà vu
var _first := -1.0                   ## quand le premier l'a touché
var _again := 0.0
var _head: Node3D
var _rays: Node3D
var _lane: StandardMaterial3D
var _turn_to := PI


func _prepare(d: Dictionary) -> void:
	full = 8 if crew.size() <= 8 else 12
	seed_ = int(d.get("graine", 0))
	limit = (DUREE + 6.0) * MANCHES
	plate = 700.0
	word_y = 292.0                   # sous le soleil : on voit toujours son visage
	_fill(d, _line_spot)
	_build()
	cycle = cycles(seed_, 0, rank)
	_bots_ready()


static func cycles(s: int, n: int, r: int) -> Array:
	## Tous les comptes d'une manche. Le même tirage donne partout les mêmes.
	var g := RandomNumberGenerator.new()
	g.seed = ("%d:%d" % [s, n]).hash()
	var f: Dictionary = RANGS[r]
	var out := []
	var a := 0.0
	while a < DUREE + 4.0:
		var k := g.randf_range(float(f.compte[0]), float(f.compte[1]))
		var c := {"a": a, "n": []}
		for j in 3:
			c.n.append(a)
			a += k * g.randf_range(0.82, 1.22)
		var wait := g.randf()
		var more := g.randf_range(0.5, 1.2)
		if wait < float(f.pause):
			a += more                    # il fait durer : gare à ceux qui s'élancent trop
		c["s"] = a
		a += TOURNE + float(f.grace) + g.randf_range(0.9, 1.8)
		c["b"] = a
		a += 0.45
		out.append(c)
	return out


func _line_spot(k: int) -> Vector2:
	## Deux rangées de six, derrière la ligne.
	return Vector2(-2.5 + (k % 6) * 1.0, LIGNE + 0.55 + (1.05 if k >= 6 else 0.0))


func my_start() -> Array:
	return [_line_spot(maxi(0, crew.find(recess.me()))), Vector2(0, -1)]


func covers(p: Vector2) -> bool:
	return absf(p.x) < 4.6 and p.y > LUI.y - 3.2 and p.y < LIGNE + 4.0


# --- le décor ------------------------------------------------------------------------------------------------------------------------------

func _piece(n: String, home: Node3D, glow := 0.35) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("ville_jeux", n)
	m.material_override = Modeles.objet({"lueur_jour": glow})
	m.layers = 1 | 4
	home.add_child(m)
	return m


func _build() -> void:
	var y := main.walk.height(LUI.x, LUI.y)
	var base := Node3D.new()
	base.name = "GrandSoleil"
	main.world.add_child(base)
	base.position = Vector3(LUI.x, y, LUI.y)
	marks.append(base)
	_piece("soleil_socle", base)
	_head = Node3D.new()
	base.add_child(_head)
	_head.position.y = 2.62
	_head.rotation.y = PI
	_piece("soleil_tete", _head, 0.6)
	_rays = _piece("soleil_rayons", _head, 0.7)
	# la piste : verte quand on court, dorée quand il regarde
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := LUI.y + TOUCHE
	while z < LIGNE - 0.05:
		var z2 := minf(z + 1.0, LIGNE)
		_strip(st, -LARGEUR, LARGEUR, z, z2, 0.045)
		z = z2
	_lane = StandardMaterial3D.new()
	_lane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lane.cull_mode = BaseMaterial3D.CULL_DISABLED
	_lane.albedo_color = Color("#7fe0b0", 0.34)
	_floor(st, _lane)
	# les lignes, à la craie
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_strip(st, -LARGEUR, LARGEUR, LIGNE - 0.09, LIGNE + 0.09, 0.06)
	for k in 5:
		z = LUI.y + TOUCHE + 3.2 + k * 3.6
		for x: float in [-LARGEUR, LARGEUR - 0.45]:
			_strip(st, x, x + 0.45, z, z + 0.10, 0.06)
	for k in 28:
		var a := PI * k / 28.0
		var b := PI * (k + 1) / 28.0
		var q := [LUI + Vector2(cos(a), sin(a)) * TOUCHE, LUI + Vector2(cos(b), sin(b)) * TOUCHE, LUI + Vector2(cos(b), sin(b)) * (TOUCHE + 0.16), LUI + Vector2(cos(a), sin(a)) * (TOUCHE + 0.16)]
		for j: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q[j].x, main.walk.height(q[j].x, q[j].y) + 0.06, q[j].y))
	var chalk := StandardMaterial3D.new()
	chalk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chalk.cull_mode = BaseMaterial3D.CULL_DISABLED
	chalk.albedo_color = Color("#fff6d8")
	_floor(st, chalk)
	main.cam.pilot = _camera


func _strip(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, up: float) -> void:
	for q: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z0), Vector2(x1, z1), Vector2(x0, z1)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(q.x, main.walk.height(q.x, q.y) + up, q.y))


func _floor(st: SurfaceTool, m: Material) -> void:
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.world.add_child(n)
	marks.append(n)


func _camera(_delta: float) -> Array:
	## Basse, derrière nous : on voit toute la piste, et le soleil au bout.
	var p := main.player.global_position
	var near := clampf((p.z - LUI.y) / 20.0, 0.0, 1.0)
	return [Vector3(p.x * 0.55, p.y + 3.5 + 0.5 * (1.0 - near), p.z + 5.0 + 1.2 * (1.0 - near)), Vector3(p.x * 0.35, p.y + 1.35, p.z - 4.2), 50.0]


# --- pendant le jeu ------------------------------------------------------------------------------------------------------------------------------

func go() -> void:
	super()
	_last = main.player.pos2()
	main.player.sway = ALLURE
	say("Cours vers le soleil quand il dort", 2.0, Color("#bff3d6"))


func _turn(delta: float) -> void:
	var x := t - t0
	_sky(x, delta)
	if x < 0.0:
		_between(x)
	else:
		if _gate:
			_gate = false
			main.player.locked = false
			_last = main.player.pos2()
		_placed = true
		_judge(x, delta)
	if boss:
		for c in pals:
			_think(c, x, delta)
		_spread(delta)
		if _first >= 0.0 and t > _first + SUITE or x > DUREE or order.size() >= keys().size():
			_next()
	else:
		_drift(delta)


func _sky(x: float, delta: float) -> void:
	## Le soleil : il compte, il se retourne, il regarde.
	_looks = false
	var awake := 0.0
	if x >= 0.0 and _i < cycle.size():
		while _i < cycle.size() - 1 and x > float(cycle[_i].b) + 0.45:
			_i += 1
			_said = 0
		var c: Dictionary = cycle[_i]
		while _said < 3 and x >= float(c.n[_said]):
			_said += 1
			say("%d…" % _said, 0.8, Color("#d9d4ff"))
			Son.play("tic", -2.0, 0.8 + 0.14 * _said)
		if x >= float(c.s) and x < float(c.b):
			_looks = true
			if _said < 4:
				_said = 4
				say("Soleil !", float(c.b) - float(c.s), SOLEIL)
				Son.play("gong", -4.0, 1.5)
				Settings.vibrate(25)
			awake = 1.0
	_eyes = _eyes + delta if _looks else 0.0
	_turn_to = 0.0 if awake > 0.0 else PI
	_head.rotation.y = move_toward(_head.rotation.y, _turn_to, delta * PI / (TOURNE if awake > 0.0 else 0.36))
	_head.position.y = 2.62 + 0.05 * sin(_clock * 2.2) + (0.10 * sin(_clock * 21.0) * exp(-3.0 * (x - float(cycle[_i].s))) if awake > 0.0 else 0.0)
	_rays.rotation.z += delta * (2.4 if awake > 0.0 else 0.35)
	var col := Color("#ffb02e", 0.42 + 0.10 * sin(_clock * 9.0)) if awake > 0.0 else Color("#7fe0b0", 0.30) if x >= 0.0 else Color("#b9b2ff", 0.24)
	_lane.albedo_color = _lane.albedo_color.lerp(col, 1.0 - exp(-delta * 16.0))


func _judge(x: float, delta: float) -> void:
	## Ai-je bougé pendant qu'il regardait ? Suis-je arrivé ?
	var p := main.player.pos2()
	var v := p.distance_to(_last) / maxf(delta, 0.001)
	_last = p
	if _held > 0.0:
		_held -= delta
		if _held <= 0.0:
			main.player.locked = false
		return
	if arrived:
		# il l'a dit une fois ; tant que ce n'est pas au tableau (celui qui menait est peut-être parti à cet instant), il le redit
		_again -= delta
		if not boss and my_key() not in order and _again <= 0.0:
			_again = 1.0
			recess.tell({"e": "touche"})
		return
	# bouger, c'est marcher ou sauter soi-même : qui a lâché le manche n'est jamais puni, même bousculé, même si son téléphone s'est figé
	var walks := v > 0.6 and (main.player.stick.length() > 0.12 or not main.player.path.is_empty())
	if _looks and _spared != _i and _eyes > TOURNE + float(RANGS[rank].grace) and (walks or main.player.jump_t >= 0.0):
		_caught()
		return
	if p.distance_to(LUI) < TOUCHE:
		arrived = true
		_again = 1.0
		if boss:
			_arrive(my_key())
		else:
			recess.tell({"e": "touche"})


func _back(p: Vector2) -> Vector2:
	## D'où l'on repart quand on est vu.
	var far := float(RANGS[rank].recule)
	return Vector2(clampf(p.x, -LARGEUR + 0.3, LARGEUR - 0.3), LIGNE + 0.55 if far <= 0.0 else minf(p.y + far, LIGNE + 0.55))


func _caught() -> void:
	_spared = _i
	seen += 1
	var p := main.player.pos2()
	main.fx.burst("etoile", main.player.global_position + Vector3(0, 0.9, 0), 12)
	main.player.stop_path()
	main.player.locked = true
	_held = 0.8
	main.player.teleport(_back(p), Vector2(0, -1))
	_last = main.player.pos2()
	main.player.avatar.set_expression("surpris", 1.6)
	say("Il t'a vu !", 1.2, Color("#ffd0c4"))
	Son.play("chute", -5.0)
	Settings.vibrate(45)
	if not alone():
		recess.tell({"e": "vu"})


# --- les arrivées, chez celui qui mène -----------------------------------------------------------------------------------------------------------

func _arrive(key: String) -> void:
	if key in order or t < t0:
		return
	order.append(key)
	if _first < 0.0:
		_first = t
	give(key, GAINS[order.size() - 1] if order.size() <= GAINS.size() else 1)
	_arrived(key, order.size())
	if not alone():
		recess.tell({"e": "arrive", "q": key, "k": order.size(), "p": points})


func _arrived(key: String, place: int) -> void:
	var n := body(key)
	if n:
		main.fx.burst("etoile", n.global_position + Vector3(0, 1.0, 0), 18)
	if key == my_key():
		arrived = true
		if place == 1:
			wins += 1
		say("Tu l'as touché le premier !" if place == 1 else "Touché ! Tu es %s" % place_text(place), 2.4, SOLEIL)
		Son.play("bravo" if place <= 3 else "prise", -5.0)
		Settings.vibrate(30)
		main.player.avatar.play_action("happy")
	else:
		if place == 1:
			say("%s l'a touché le premier !" % name_key(key), 1.6)
			Son.play("succes", -8.0)
		var c := bot(key)
		if c:
			c.mood("rieur", 3.0)
			c.hop(0.5)


func _next() -> void:
	## Manche suivante, ou fin.
	if round_ + 1 >= MANCHES:
		if not alone():
			recess.tell({"e": "fini", "p": points})
		over()
		return
	var at := t + 4.0
	if not alone():
		recess.tell({"e": "manche", "n": round_ + 1, "t0": at, "p": points})
	_new_round(round_ + 1, at)


func _new_round(n: int, at: float) -> void:
	round_ = n
	t0 = at
	cycle = cycles(seed_, n, rank)
	order = []
	arrived = false
	_i = 0
	_said = 0
	_spared = -1
	_first = -1.0
	_placed = false
	_held = 0.0
	main.player.locked = false
	say("Dernière manche !" if n == MANCHES - 1 else "Manche %d" % (n + 1), 3.2)
	Son.play("ui_ouvrir", -4.0)
	if boss:
		_bots_ready()


func _between(x: float) -> void:
	## Entre deux manches : chacun retourne à la ligne.
	if _placed or x < -2.2:
		return
	_placed = true
	_gate = true                     # libéré quand le soleil se met à compter
	main.player.stop_path()
	main.player.locked = true
	var s := my_start()
	main.player.teleport(s[0], s[1])
	main.cam.snap()
	_last = main.player.pos2()
	if boss:
		for k in pals.size():
			pals[k].put(_line_spot(crew.size() + k), Vector2(0, -1))
			pals[k].frozen = 0.0


func lead() -> void:
	super()
	_bots_ready()
	for c in pals:
		c.job.fini = "b%d" % int(c.job.k) in order
	_first = t if not order.is_empty() else -1.0      # les derniers ont encore tout le temps d'arriver


# --- les habitants --------------------------------------------------------------------------------------------------------------------------------

func _bots_ready() -> void:
	for k in pals.size():
		var c := pals[k]
		c.job.merge({"i": -1, "stop": 0.0, "vu": false, "fini": false}, true)
		c.pace = float(RANGS[rank].eux) * randf_range(0.86, 1.10)


func _think(c: Copain, x: float, delta: float) -> void:
	if x < 0.0 or c.job.fini and c.arrived():
		c.step(delta)
		return
	if c.job.fini:
		c.step(delta)
		return
	var f := cycle[_i] as Dictionary
	if int(c.job.i) != _i:
		c.job.i = _i
		c.job.vu = randf() < float(RANGS[rank].vus)
		c.job.stop = float(f.s) + (TOURNE + float(RANGS[rank].grace) + 0.12 if c.job.vu else randf_range(-0.45, (TOURNE + float(RANGS[rank].grace)) * 0.55))
	if x < float(c.job.stop) and x >= float(f.a) or x > float(f.b) + 0.1:
		# tout droit vers le soleil, en restant dans son couloir ; à l'arrivée, on s'écarte pour laisser passer
		var goal := Vector2(lerpf(LUI.x, c.at.x, 0.72), LUI.y)
		c.steer(goal - c.at, 1.0, delta)
		if c.at.distance_to(LUI) < TOUCHE:
			c.job.fini = true
			_arrive("b%d" % int(c.job.k))
			var side := -1.0 if order.size() % 2 == 0 else 1.0
			c.go(Vector2(main.walk.nearest_free(LUI + Vector2(side * (3.1 + 0.35 * order.size()), 1.4 - 0.55 * order.size()))))
		return
	if c.job.vu and _looks and x >= float(c.job.stop):
		c.job.vu = false
		var p := _back(c.at)
		main.fx.burst("etoile", c.global_position + Vector3(0, 0.9, 0), 10)
		c.put(p, Vector2(0, -1))
		c.frozen = 0.8
		c.mood("surpris", 1.6)
		c.say(["Oh !", "Zut !", "J'ai éternué !", "Raté !"][randi() % 4], 1.4)
	c.step(delta)


# --- à plusieurs ----------------------------------------------------------------------------------------------------------------------------------

func hears(from: int, d: Dictionary) -> void:
	match Protocole.text(d.get("e"), 12):
		"suite":
			if not boss:
				_follow_boss(d)
		"touche":
			if boss and running and t >= t0 and spot_of(from).distance_to(LUI) < TOUCHE + 3.5:
				_arrive(str(from))
		"vu":
			var n := friend(from)
			if n:
				main.fx.burst("etoile", n.global_position + Vector3(0, 0.9, 0), 10)
		"arrive":
			var key := Protocole.text(d.get("q"), 12)
			if not boss and key in keys() and key not in order:
				order.append(key)
				hear_points(d.get("p"))
				_arrived(key, Protocole.num(d.get("k"), 1, 16))
		"manche":
			if not boss and running:
				hear_points(d.get("p"))
				_new_round(Protocole.num(d.get("n"), 0, MANCHES - 1), Protocole.real(d.get("t0"), 0.0, limit))
		"fini":
			if not boss and running:
				hear_points(d.get("p"))
				over()


func over() -> void:
	_quit()
	super()


func _exit_tree() -> void:
	_quit()
	super()


func _quit() -> void:
	main.player.sway = 1.0
	main.player.locked = false


# --- le résultat -------------------------------------------------------------------------------------------------------------------------------------

func result() -> Dictionary:
	var k := rank_of(my_key())
	var n := keys().size()
	var s := 3 if k == 1 else 2 if k <= maxi(2, ceili(n / 3.0)) else 1 if k <= ceili(n * 0.67) else 0
	return {"etoiles": s, "part": clampf(int(points.get(my_key(), 0)) / 30.0, 0.0, 1.0), "mot": "", "gros": place_big(k, n), "lignes": podium(), "gagne": k == 1}


# --- affichage -----------------------------------------------------------------------------------------------------------------------------------------

func _paint() -> void:
	var w := minf(720.0, size.x * 0.48)
	var c := _plate(w)
	# la piste vue d'en haut : tout le monde y court vers le soleil
	var a := c.x - w * 0.5 + 118.0
	var b := c.x + w * 0.5 - 62.0
	draw_circle(Vector2(c.x - w * 0.5 + 52, c.y), 34, Color(Style.NUIT, 0.10), true, -1.0, true)
	_text_in(Style.F_TITRE, "%d/%d" % [round_ + 1, MANCHES], Vector2(c.x - w * 0.5 + 52, c.y), 27, Style.NUIT)
	draw_line(Vector2(a, c.y), Vector2(b - 20, c.y), Color(Style.NUIT, 0.14), 12.0, true)
	for k in 9:
		var q := float(k) / 8.0
		draw_circle(Vector2(lerpf(a, b - 20, q), c.y), 3.0, Color(Style.NUIT, 0.22), true, -1.0, true)
	var l := keys()
	l.reverse()
	for key: String in l:
		var far := where(key).distance_to(LUI) - TOUCHE
		var k := 1.0 if key in order else clampf(1.0 - far / (LIGNE + 0.55 - LUI.y - TOUCHE), 0.0, 1.0)
		var mine := key == my_key()
		var at := Vector2(lerpf(a, b - 20, k), c.y + (0.0 if mine else (keys().find(key) % 5 - 2) * 11.0))
		draw_circle(at, 17.0 if mine else 10.0, Color.WHITE, true, -1.0, true)
		draw_circle(at, 13.0 if mine else 8.0, tint(key), true, -1.0, true)
	var sun := Vector2(b + 8, c.y)
	var on := _looks
	for k in 10:
		var r := Vector2.from_angle(TAU * k / 10.0 + _clock * (1.6 if on else 0.2))
		draw_line(sun + r * 27, sun + r * 37, SOLEIL if on else LUNE, 7.0, true)
	draw_circle(sun, 25, SOLEIL if on else LUNE, true, -1.0, true)
	if on:
		for s: float in [-1.0, 1.0]:
			draw_circle(sun + Vector2(s * 9, -3), 6, Color.WHITE, true, -1.0, true)
			draw_circle(sun + Vector2(s * 9, -2), 3.4, Style.NUIT, true, -1.0, true)
		draw_arc(sun + Vector2(0, 4), 9, 0.3, PI - 0.3, 12, Style.NUIT, 3.0, true)
	else:
		for s: float in [-1.0, 1.0]:
			draw_arc(sun + Vector2(s * 9, -4), 5, 0.2, PI - 0.2, 8, Color.WHITE, 3.0, true)
	_board()
