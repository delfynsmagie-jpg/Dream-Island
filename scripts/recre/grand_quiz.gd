class_name GrandQuiz
extends JeuChacun
## Le grand quiz, sur l'esplanade, devant la Scène des Étoiles. Une question, quatre réponses, quatre dalles : on court se mettre sur la bonne avant la fin du temps.
## Trois cœurs chacun ; le dernier debout gagne. Sans cœur, on répond encore, pour les points.
## Les questions viennent de celui qui mène ; l'heure est la même partout. Chaque téléphone dit où se trouve son joueur, celui qui mène juge.

const C := Vector2(0.0, -12.0)       ## le milieu de l'esplanade
const DALLES := [Vector2(-4.4, -13.4), Vector2(-4.4, -7.4), Vector2(4.4, -7.4), Vector2(4.4, -13.4)]
const NOMS := ["dalle_soleil", "dalle_lune", "dalle_etoile", "dalle_coeur"]
const COULEURS := [Color("#f5a623"), Color("#7b6cf0"), Color("#3fb58c"), Color("#f0637f")]
const MILIEU := Vector2(0.0, -10.4)  ## entre les quatre dalles
const HAUT := 3.5                    ## où flotte le dé
const RAYON := 2.1
const COEURS := 3
const TOURS := 12
const AVANT := 0.8
const BILAN := 3.4                   ## secondes pour voir la bonne réponse
## facile, normal, difficile : secondes pour répondre, chance qu'un habitant ait bon, difficulté des douze questions
const RANGS := [
	{"temps": 13.0, "eux": 0.56, "niv": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
	{"temps": 10.5, "eux": 0.66, "niv": [0, 1, 0, 1, 1, 0, 1, 1, 1, 1, 1, 2]},
	{"temps": 8.5, "eux": 0.78, "niv": [1, 1, 2, 1, 2, 2, 1, 2, 2, 2, 2, 2]},
]
const VUES := 40                     ## questions déjà posées que l'on ne repose pas tout de suite

var asked: Array = []                ## les numéros des questions
var orders: Array = []               ## pour chacune, la réponse que porte chaque dalle
var hearts := {}
var out_at := {}                     ## clé -> question où il a perdu son dernier cœur
var right := 0                       ## mes bonnes réponses
var k_ := -1                         ## la question en cours

var _shut := false                   ## le temps est fini : on montre la réponse
var _judged := -1
var _answers := {}
var _mine := -1                      ## la dalle où j'étais à la fin du temps
var _pads: Array[Node3D] = []
var _dice: Node3D
var _done := false
var _drawn := {}                     ## la question mise en page : {k, px, h}


func _prepare(d: Dictionary) -> void:
	full = 8 if crew.size() <= 8 else 12
	asked = d.get("q", [])
	if asked.size() != TOURS:
		asked = draw_questions(rank, [])
	limit = AVANT + TOURS * (float(RANGS[rank].temps) + BILAN) + 1.0
	word_y = 306.0                   # entre les dalles du fond et celles de devant : aucune réponse n'est cachée
	orders = answers_of(int(d.get("graine", 0)))
	_fill(d, _start_spot, Vector2(0, 1))
	for key: String in keys():
		hearts[key] = COEURS
	for k in 4:
		var n := MeshInstance3D.new()
		n.mesh = Modeles.mesh("ville_jeux", NOMS[k])
		n.material_override = Modeles.objet({"lueur_jour": 0.4})
		n.layers = 1 | 4
		main.world.add_child(n)
		n.position = Vector3(DALLES[k].x, main.walk.height(DALLES[k].x, DALLES[k].y) + 0.01, DALLES[k].y)
		marks.append(n)
		_pads.append(n)
	_dice = MeshInstance3D.new()
	(_dice as MeshInstance3D).mesh = Modeles.mesh("ville_jeux", "de_question")
	(_dice as MeshInstance3D).material_override = Modeles.objet({"lueur_jour": 0.5})
	main.world.add_child(_dice)
	_dice.scale = Vector3.ONE * 0.9
	_dice.position = Vector3(MILIEU.x, main.walk.height(MILIEU.x, MILIEU.y) + HAUT, MILIEU.y)
	marks.append(_dice)
	main.cam.pilot = _camera


static func draw_questions(r: int, seen: Array) -> Array:
	## Douze questions au bon niveau, en évitant celles des dernières parties.
	var out := []
	for n: int in RANGS[r].niv:
		var l := range(Db.quiz.size()).filter(func(k: int) -> bool: return int(Db.quiz[k].n) == n and k not in out)
		var fresh := l.filter(func(k: int) -> bool: return k not in seen)
		out.append((fresh if not fresh.is_empty() else l).pick_random())
	return out


static func answers_of(s: int) -> Array:
	## Quelle réponse sur quelle dalle, question par question : le même tirage pour tous.
	var g := RandomNumberGenerator.new()
	g.seed = ("quiz:%d" % s).hash()
	var out := []
	for k in TOURS:
		var o := [0, 1, 2, 3]
		for j in range(3, 0, -1):
			var q := g.randi_range(0, j)
			var x: int = o[j]
			o[j] = o[q]
			o[q] = x
		out.append(o)
	return out


func _start_spot(k: int) -> Vector2:
	return Vector2(-1.9 + (k % 4) * 1.26, MILIEU.y + 1.5 - 1.15 * floori(k / 4.0))


func my_start() -> Array:
	return [_start_spot(maxi(0, crew.find(recess.me()))), Vector2(0, 1)]


func covers(p: Vector2) -> bool:
	return p.distance_to(C) < 10.6


func _camera(_delta: float) -> Array:
	## D'assez haut pour voir les quatre dalles à la fois.
	var mid := Vector3(MILIEU.x, main.walk.height(MILIEU.x, MILIEU.y), MILIEU.y - 0.6)
	var at := mid.lerp(main.player.global_position, 0.22)
	return [at + Vector3(0, 11.6, 11.0), at, 46.0]


# --- le déroulement ------------------------------------------------------------------------------------------------------------------------------

func span() -> float:
	return float(RANGS[rank].temps)


func alive(key: String) -> bool:
	return int(hearts.get(key, 0)) > 0


func question() -> Dictionary:
	return Db.quiz[int(asked[k_])] if k_ >= 0 and k_ < asked.size() else {}


func good() -> int:
	## La dalle qui porte la bonne réponse.
	return (orders[k_] as Array).find(0)


func zone(p: Vector2) -> int:
	for k in 4:
		if p.distance_to(DALLES[k]) < RAYON + 0.12:
			return k
	return -1


func _turn(delta: float) -> void:
	var x := t - AVANT
	var k := clampi(floori(x / (span() + BILAN)), -1, TOURS - 1)
	var u := x - k * (span() + BILAN)
	if k > k_ and not _done:
		_ask(k)
	if k_ >= 0 and not _shut and u >= span():
		_time_up()
	if boss:
		if _shut and _judged < k_ and (u > span() + 0.8 or crew.all(func(id: int) -> bool: return _answers.has(str(id)))):
			_judge()
		for c in pals:
			_think(c, u, delta)
		_apart(delta)
		_spread(delta)
		if _judged == k_ and k_ >= 0 and u > span() + BILAN - 0.5 and _over_now():
			_finish()
	else:
		_drift(delta)
	_dice.rotation.y += delta * (5.0 if _shut else 0.8)
	_dice.position.y = main.walk.height(MILIEU.x, MILIEU.y) + HAUT + 0.14 * sin(_clock * 1.9)
	for j in 4:
		# la bonne dalle monte, les autres s'enfoncent
		var up := 0.01 if not _shut else 0.16 if j == good() else -0.05
		_pads[j].position.y = move_toward(_pads[j].position.y, main.walk.height(DALLES[j].x, DALLES[j].y) + up, delta * 0.8)
		var s := 1.0 + (0.05 * sin(_clock * 8.0) if _shut and j == good() else 0.0)
		_pads[j].scale = Vector3(s, 1.0, s)


func _ask(k: int) -> void:
	k_ = k
	_shut = false
	_answers = {}
	_mine = -1
	Son.play("decouverte", -7.0, 1.1)
	if boss:
		_plan()


func lead() -> void:
	super()
	if k_ >= 0 and not _shut:
		_plan()                          # en pleine question : les habitants choisissent leur dalle maintenant


func _plan() -> void:
	## Où iront les habitants, et quand.
	for c in pals:
		if not alive("b%d" % int(c.job.k)):
			continue
		c.job.z = good() if randf() < float(RANGS[rank].eux) else randi() % 4
		c.job.first = randi() % 4 if randf() < 0.3 else -1      # il part d'un côté, puis change d'avis
		c.job.when = randf_range(0.8, span() * 0.45)
		c.job.sure = maxf(float(c.job.when) + 0.6, span() * randf_range(0.42, 0.62))
		c.job.went = 0
		c.pace = randf_range(3.0, 3.9)


func _time_up() -> void:
	## Le temps est fini : la bonne dalle s'éclaire.
	_shut = true
	_mine = zone(main.player.pos2())
	if _mine == good():
		right += 1
		say("Bonne réponse !", 2.0, Color("#bff3d6"))
		Son.play("bravo", -6.0)
		Settings.vibrate(20)
		main.player.avatar.play_action("happy")
	else:
		say("Raté !" if _mine >= 0 else "Trop tard !", 2.0, Color("#ffd0c4"))
		Son.play("borne_rate", -4.0)
		Settings.vibrate(45)
		main.player.avatar.set_expression("surpris", 2.0)
	if boss:
		_answers[my_key()] = _mine
	else:
		recess.tell({"e": "rep", "k": k_, "z": _mine})


# --- celui qui mène juge ---------------------------------------------------------------------------------------------------------------------------

func _judge() -> void:
	_judged = k_
	var g := good()
	for key: String in keys():
		var c := bot(key)
		var z := zone(c.at) if c else int(_answers.get(key, zone(where(key))))
		if c and not alive(key):
			continue
		if z == g:
			give(key, 1)
		elif alive(key):
			hearts[key] = int(hearts[key]) - 1
			if not alive(key):
				out_at[key] = k_
	_verdict()
	if not alone():
		recess.tell({"e": "bilan", "k": k_, "p": points, "c": hearts, "o": out_at})


func _verdict() -> void:
	## Ce que l'on voit une fois jugé : les cœurs perdus, les bonds de joie.
	var g := good()
	for key: String in keys():
		if not alive(key) and key not in gone:
			gone.append(key)
			var n := body(key)
			if n:
				main.fx.burst("eau", n.global_position + Vector3(0, 1.0, 0), 14)
			if key == my_key():
				say("Plus de cœur ! Continue pour les points", 2.6, Color("#ffd0c4"))
	for c in pals:
		if not is_instance_valid(c):
			continue
		if zone(c.at) == g and alive("b%d" % int(c.job.k)):
			c.mood("rieur", 2.2)
			c.hop(0.4)
			if randf() < 0.35:
				c.say(["Je le savais !", "Facile !", "Et voilà !", "Oui !"][randi() % 4], 1.6)
		else:
			c.mood("surpris", 2.2)
			if randf() < 0.35:
				c.say(["Oh non !", "J'hésitais…", "Tu es sûr ?", "Flûte !"][randi() % 4], 1.6)


func _over_now() -> bool:
	var up := keys().filter(alive)
	return up.size() <= 1 or k_ >= TOURS - 1 or not up.any(func(key: String) -> bool: return not key.begins_with("b"))


func _finish() -> void:
	if _done:
		return
	_done = true
	if not alone():
		recess.tell({"e": "fini", "p": points, "c": hearts, "o": out_at})
	over()


# --- les habitants --------------------------------------------------------------------------------------------------------------------------------

func _think(c: Copain, u: float, delta: float) -> void:
	var key := "b%d" % int(c.job.k)
	if k_ < 0 or _shut:
		c.step(delta)
		return
	if not alive(key):
		if not c.job.has("bord"):
			# il regarde la suite depuis le bord de l'esplanade
			c.job.bord = Vector2(main.walk.nearest_free(MILIEU + Vector2(-7.4 if int(c.job.k) % 2 == 0 else 7.4, 1.4 - 1.1 * floori(int(c.job.k) / 2.0))))
			c.go(c.job.bord)
		c.step(delta)
		return
	if int(c.job.get("went", 2)) == 0 and u >= float(c.job.when):
		c.job.went = 1
		_run_to(c, int(c.job.z) if int(c.job.first) < 0 else int(c.job.first))
	elif int(c.job.get("went", 2)) == 1 and u >= float(c.job.sure):
		c.job.went = 2
		if int(c.job.first) >= 0:
			_run_to(c, int(c.job.z))
	c.step(delta)


func _run_to(c: Copain, z: int) -> void:
	var at: Vector2 = DALLES[z] + Vector2.from_angle(randf() * TAU) * randf_range(0.2, 1.45)
	c.go(Vector2(main.walk.nearest_free(at)))


# --- à plusieurs ----------------------------------------------------------------------------------------------------------------------------------

func hears(from: int, d: Dictionary) -> void:
	match Protocole.text(d.get("e"), 12):
		"suite":
			if not boss:
				_follow_boss(d)
		"rep":
			if boss and Protocole.num(d.get("k"), 0, TOURS) == k_ and _judged < k_:
				# il dit sur quelle dalle il était ; on le croit s'il n'en était pas loin
				var z := Protocole.num(d.get("z"), -1, 3, -1)
				var p := spot_of(from)
				_answers[str(from)] = z if z < 0 or p.distance_to(DALLES[z]) < RAYON + 2.6 else zone(p)
		"bilan":
			if not boss and running:
				_hear(d)
				_judged = k_
				_verdict()
		"fini":
			if not boss and running:
				_hear(d)
				_done = true
				over()


func _hear(d: Dictionary) -> void:
	hear_points(d.get("p"))
	var c := Protocole.dict(d.get("c"))
	var o := Protocole.dict(d.get("o"))
	for key: String in keys():
		if c.has(key):
			hearts[key] = Protocole.num(c[key], 0, COEURS)
		if o.has(key):
			out_at[key] = Protocole.num(o[key], 0, TOURS)


func left_by(id: int) -> void:
	hearts.erase(str(id))
	out_at.erase(str(id))
	super(id)


# --- le classement ---------------------------------------------------------------------------------------------------------------------------------

func worth(key: String) -> int:
	## Ceux qui sont debout d'abord, puis ceux qui ont tenu le plus longtemps ; à égalité, les points.
	if alive(key):
		return 100000 + int(points.get(key, 0))
	return (int(out_at.get(key, 0)) + 1) * 100 + int(points.get(key, 0))


func result() -> Dictionary:
	var k := rank_of(my_key())
	var n := keys().size()
	var s := 3 if k == 1 else 2 if k <= 3 or right >= 9 else 1 if right >= 5 else 0
	var l := [["question", "%d bonne%s réponse%s sur %d" % [right, "s" if right > 1 else "", "s" if right > 1 else "", k_ + 1]]]
	l.append_array(podium("bonne réponse"))
	return {"etoiles": s, "part": clampf(float(right) / maxf(1.0, k_ + 1.0), 0.0, 1.0), "mot": "", "gros": place_big(k, n), "lignes": l, "gagne": k == 1}


# --- affichage -----------------------------------------------------------------------------------------------------------------------------------------

func _paint() -> void:
	var m := Style.safe_margins(self)
	var w := minf(1060.0, size.x * 0.68)
	var h := 124.0
	plate = w
	var r := Rect2(size.x * 0.5 - w * 0.5, m.y + 8.0, w, h)
	draw_style_box(Style.box(Color(Style.CREME, 0.97), 40, 0, 6), r)
	var x := t - AVANT
	var u := x - maxi(k_, 0) * (span() + BILAN)
	# le temps qui reste pour répondre
	var c := Vector2(r.position.x + 62.0, r.get_center().y)
	var rest := clampf(span() - u, 0.0, span())
	var hurry := rest < 3.5 and not _shut
	draw_arc(c, 36, 0, TAU, 48, Color(Style.NUIT, 0.10), 9.0, true)
	if rest > 0.0:
		draw_arc(c, 36, -PI * 0.5, -PI * 0.5 + TAU * rest / span(), 48, Style.CORAIL if hurry else Style.LAVANDE, 9.0, true)
	_text_in(Style.F_TITRE, str(ceili(rest)) if not _shut else "%d/%d" % [k_ + 1, TOURS], c, 30 if not _shut else 22, Style.CORAIL if hurry else Style.NUIT)
	# mes cœurs
	var mine := int(hearts.get(my_key(), 0))
	for k in COEURS:
		var s := 40.0
		draw_texture_rect(Style.icon("coeur" if k < mine else "coeur_vide"), Rect2(r.end.x - 156.0 + k * 45.0, c.y - s * 0.5, s, s), false, Style.CORAIL if k < mine else Color(Style.NUIT, 0.25))
	if k_ < 0:
		_text_in(Style.F_TITRE, "Cours te placer sur la bonne réponse", Vector2((c.x + r.end.x - 110.0) * 0.5, c.y), 32, Style.NUIT)
	else:
		_question(Rect2(c.x + 54.0, r.position.y + 8.0, r.end.x - 170.0 - c.x - 54.0, h - 16.0))
		_labels()
	_board()


func _question(r: Rect2) -> void:
	var s := Langue.t(String(question().q))
	if _drawn.get("k", -1) != k_ or _drawn.get("w", 0.0) != r.size.x:
		var px := Style.ts(36)
		var tall := 0.0
		while true:
			tall = Style.F_TITRE.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px).y
			if tall <= r.size.y or px <= 18:
				break
			px -= 1
		_drawn = {"k": k_, "w": r.size.x, "px": px, "h": tall}
	var px2: int = _drawn.px
	draw_multiline_string(Style.F_TITRE, Vector2(r.position.x, r.get_center().y - float(_drawn.h) * 0.5 + px2 * 0.95), s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px2, -1, Style.NUIT)


func _labels() -> void:
	## La réponse que porte chaque dalle, écrite au-dessus d'elle.
	var here := zone(main.player.pos2()) if not _shut else _mine
	for k in 4:
		var s := Langue.t(String(question().r[int(orders[k_][k])]))
		var p := over_head(Vector3(DALLES[k].x, _pads[k].position.y + 1.95, DALLES[k].y))
		if not Rect2(Vector2.ZERO, size).grow(200.0).has_point(p):
			continue
		var won := _shut and k == good()
		var px := Style.ts(34 if won else 30)
		var wide := Style.F_TITRE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		while wide > 330.0 and px > 18:
			px -= 1
			wide = Style.F_TITRE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var h := px + 30.0
		var b := Rect2(p.x - wide * 0.5 - 24.0, p.y - h * 0.5, wide + 48.0, h)
		b.position.x = clampf(b.position.x, 6.0, size.x - b.size.x - 6.0)
		var col: Color = COULEURS[k]
		var fade := 0.42 if _shut and not won else 1.0
		draw_style_box(Style.box(Color(Style.CREME if not won else Color("#d8f7e6"), 0.98 * fade), 24, 0, 5 if fade == 1.0 else 0, 6 if k == here or won else 4, Color(col if not won else Color("#2f9c6d"), fade)), b)
		draw_string(Style.F_TITRE, Vector2(b.position.x + 24.0, b.get_center().y + px * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Style.NUIT, fade))
		if won:
			draw_circle(Vector2(b.end.x - 4.0, b.position.y + 4.0), 20, Color("#2f9c6d"), true, -1.0, true)
			draw_texture_rect(Style.icon("valider"), Rect2(b.end.x - 18.0, b.position.y - 10.0, 28, 28), false, Color.WHITE)
