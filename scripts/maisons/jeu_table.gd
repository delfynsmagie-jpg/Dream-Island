class_name JeuTable
extends JeuMaison
## Une table du Café des Jeux : on s'assoit, le plateau est au milieu de l'écran, et l'on joue chacun son tour.
## Un coup est une petite liste de nombres, avec son numéro ; les règles sont les mêmes sur tous les téléphones. Celui qui mène joue pour
## les habitants et pour celui qui s'endort sur son tour, et il redit l'état du plateau : personne ne peut s'en écarter longtemps.

const PATIENCE := 45.0
const COTES := [Color("#f0705e"), Color("#ffc94d"), Color("#7cc7a0"), Color("#8f7ce8")]
const REFLEXION := [1.1, 1.4, 1.6]
const CONTENT := ["Hé hé !", "Et voilà.", "Pas mal, non ?", "Je l'avais vu !"]
const SURPRIS := ["Oh non…", "Bien joué !", "Je n'ai rien vu venir", "Aïe !"]

var table: Array = []                ## ceux qui jouent, dans l'ordre des places : il ne change plus
var turn := 0                        ## le rang de celui dont c'est le tour
var turn_t := 0.0
var moves := 0                       ## combien de coups ont été joués
var mat: Control                     ## le plateau
var mat_size := Vector2(600, 600)
var spot_ := Vector2.ZERO            ## la table, dans la salle
var quits := ""                      ## celui qui est parti, quand on ne peut plus continuer sans lui

var _slow := 0.0                     ## une pièce bouge encore : on attend qu'elle soit posée
var _told_in := 1.0
var _wait := 0.0
var _plan: Array = []


func _sit_down(d: Dictionary, n: int) -> void:
	## Tout le monde à table : les deux premiers sur les chaises, les autres debout derrière eux.
	full = maxi(n, crew.size())
	limit = 3600.0
	word_y = 190.0
	pad = Manette.new()
	pad.stick_off = true
	add_child(pad)
	for t_: Array in place.info.tables:
		if t_[2] == recess_kind(d):
			spot_ = Vector2(t_[0], t_[1])
			if not _taken(spot_):
				break
	_fill(d, func(k: int) -> Vector2: return _seat(k)[0])
	table = keys()
	for k in table.size():
		var s := _seat(k)
		var c := bot(table[k])
		if c:
			c.at = place.to_world(s[0])
			c.face = s[1]
			c.job["p"] = c.at
			if k < 2:
				c.rig.play_loop("sit", 0.1)
			c.global_position = Vector3(c.at.x, 0.50 if k < 2 else 0.0, c.at.y)
			c.rotation.y = atan2(s[1].x, s[1].y)
	var me := table.find(my_key())
	if me < 2:
		var s := _seat(me)
		main.player.sit_at.call_deferred(Vector3(Interieur.ORIGIN.x + s[0].x, 0.50, Interieur.ORIGIN.z + s[0].y), s[1])
	mat = Control.new()
	mat.name = "Plateau"
	mat.size = mat_size
	mat.mouse_filter = MOUSE_FILTER_STOP
	mat.draw.connect(_draw_mat)
	mat.gui_input.connect(_mat_input)
	add_child(mat)


func recess_kind(d: Dictionary) -> String:
	return Protocole.text(d.get("k"), 12)


func _taken(p: Vector2) -> bool:
	## Des petites bêtes sont déjà assises là.
	return place.info.get("public", []).any(func(s: Array) -> bool: return Vector2(s[0], s[2]).distance_to(p) < 1.2)


func _seat(k: int) -> Array:
	## [où il est, où il regarde]. Les deux premiers sont assis face à face.
	match k:
		0:
			return [spot_ + Vector2(-0.84, 0), Vector2(1, 0)]
		1:
			return [spot_ + Vector2(0.84, 0), Vector2(-1, 0)]
		2:
			return [spot_ + Vector2(-1.50, -0.55), Vector2(1, 0.35)]
		_:
			return [spot_ + Vector2(1.50, -0.55), Vector2(-1, 0.35)]


func start_at() -> Array:
	var s := _seat(maxi(0, seat_of(my_key())))
	return [place.to_world(s[0]), s[1]]


func may_move() -> bool:
	return false


func camera(delta: float) -> Array:
	return glide(Vector3(spot_.x, 1.80, spot_.y + 2.45), Vector3(spot_.x, 1.02, spot_.y), 34.0, delta, 3.4)


func tune() -> String:
	return "cafe"


# --- chacun son tour ------------------------------------------------------------------------------------------------------------------------------

func side_of(key: String) -> int:
	return table.find(key)


func my_turn() -> bool:
	return running and not held and step_ == "manche" and _slow <= 0.0 and turn < table.size() and table[turn] == my_key()


func play(m: Array) -> void:
	## Mon coup.
	if my_turn() and legal(m):
		act({"a": "coup", "m": m, "n": moves})


func legal(_m: Array) -> bool:
	return false


func done(_m: Array) -> void:
	## Le coup est joué : le plateau change, et l'on dit à qui c'est.
	pass


func state() -> Array:
	return []


func adopt(_s: Array) -> void:
	pass


func ponder() -> Array:
	## Un bout de réflexion pour celui dont c'est le tour ; rend le coup quand il est trouvé.
	return []


func _did(key: String, d: Dictionary) -> void:
	if Protocole.text(d.get("a"), 8) == "coup":
		_apply(key, Protocole.list(d.get("m"), 4), Protocole.num(d.get("n"), 0, 99999))


func _apply(key: String, m: Array, n: int) -> void:
	if step_ != "manche" or n != moves or turn >= table.size() or table[turn] != key:
		return                           # trop tôt, ou trop tard : l'état de celui qui mène remettra tout d'accord
	_slow = 0.0
	if not m.all(func(x: Variant) -> bool: return x is int) or not legal(m):
		return
	moves += 1
	turn_t = 0.0
	_plan = []
	_wait = 0.0
	done(m)
	mat.queue_redraw()


func _plays_for(key: String, m: Array) -> void:
	if not alone():
		recess.tell({"e": "joue", "q": key, "m": m, "n": moves})
	_apply(key, m, moves)


func _more(_from: int, chief: bool, d: Dictionary) -> void:
	if not chief or boss:
		return
	match Protocole.text(d.get("e"), 12):
		"joue":
			_apply(Protocole.text(d.get("q"), 12), Protocole.list(d.get("m"), 4), Protocole.num(d.get("n"), 0, 99999))
		"table":
			var n := Protocole.num(d.get("n"), 0, 99999)
			var s := Protocole.list(d.get("s"), 80)
			if step_ == "manche" and (n > moves or n == moves and hash(s) != hash(state())):
				moves = n
				turn = Protocole.num(d.get("k"), 0, maxi(0, table.size() - 1))
				turn_t = 0.0
				adopt(s)
				mat.queue_redraw()


func _turn(delta: float) -> void:
	_slow = maxf(0.0, _slow - delta)
	turn_t += delta
	for c in pals:
		c.words_left -= delta
	if not boss:
		return
	if not alone():
		_told_in -= delta
		if _told_in <= 0.0:
			_told_in = 1.2
			recess.tell({"e": "table", "n": moves, "k": turn, "s": state()})
			score_all()
	if quits != "" and step_ != "fini":
		order("fini")
		return
	_lead(delta)
	if step_ != "manche" or _slow > 0.0 or turn >= table.size():
		return
	var key: String = table[turn]
	if bot(key) == null and (alone() or turn_t < PATIENCE) and key not in gone:
		return
	if _wait <= 0.0:
		_wait = float(REFLEXION[rank]) * randf_range(0.7, 1.35)
		if bot(key) and randf() < 0.18:
			bot(key).say("Hmm…", 1.2)
	if _plan.is_empty():
		_plan = ponder()
	if not _plan.is_empty() and turn_t > _wait:
		_plays_for(key, _plan)


func _lead(_delta: float) -> void:
	## Ce que fait celui qui mène, en plus : passer d'une manche à l'autre.
	pass


func react(side: int, good: bool) -> void:
	## Un habitant se réjouit, ou s'étonne.
	var c := bot(table[side]) if side < table.size() else null
	if c:
		c.mood("rieur" if good else "surpris", 2.0)
		if randf() < 0.45:
			c.say((CONTENT if good else SURPRIS).pick_random(), 1.7)
	elif side < table.size() and table[side] == my_key():
		main.player.avatar.set_expression("rieur" if good else "surpris", 1.8)


func cheers(c: Copain, _res: Dictionary) -> bool:
	return rank_of("b%d" % pals.find(c)) == 1


func finish_scene(res: Dictionary) -> void:
	mat.visible = false
	for c in pals:
		if is_instance_valid(c):
			c.rig.play_loop("idle", 0.2)
	if main.player.sitting:
		main.player.stand_up(place.to_world(spot_ + Vector2(-0.84 if table.find(my_key()) % 2 == 0 else 0.84, 0.95)))
	super(res)


func left_by(id: int) -> void:
	var key := str(id)
	super(id)
	if table.size() <= 2:
		quits = key                      # à deux, la partie s'arrête là : celui qui reste a gagné
	else:
		gone.append(key)


# --- le plateau ------------------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	if not is_instance_valid(mat):
		return
	for k in mini(2, table.size()):
		# la chaise tient celui qui est assis dessus
		var c := bot(table[k])
		if c and mat.visible:
			c.global_position.y = 0.50
	var m := Style.safe_margins(self)
	var s := minf((size.y - m.y - m.w - 122.0) / mat_size.y, (size.x - m.x - m.z - 470.0) / mat_size.x)
	mat.scale = Vector2.ONE * s
	mat.position = Vector2((size.x - mat_size.x * s) * 0.5, m.y + 108.0 + (size.y - m.y - m.w - 114.0 - mat_size.y * s) * 0.5)
	mat.visible = running or _clock < 6.0 and step_ == ""      # dès que le rideau s'ouvre
	mat.queue_redraw()


func _mat_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		_on_mat(e.position, e.pressed, false)
		mat.accept_event()
	elif e is InputEventScreenDrag:
		_on_mat(e.position, true, true)
		mat.accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		_on_mat(e.position, e.pressed, false)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_on_mat(e.position, true, true)


func _on_mat(_p: Vector2, _down: bool, _moving: bool) -> void:
	pass


func _draw_mat() -> void:
	pass


func on_screen(p: Vector2) -> Vector2:
	## Un point du plateau, à l'écran (pour les essais).
	return mat.get_global_transform() * p


func side_color(k: int) -> Color:
	return COTES[k % COTES.size()]


func token(_k: int) -> Texture2D:
	return null


func tally(_k: int) -> String:
	return ""


func _paint() -> void:
	if step_ != "manche":
		return
	var who: String = table[turn] if turn < table.size() else ""
	var mine_ := who == my_key()
	var w := 460.0
	var c := _plate(w)
	_text_in(Style.F_TITRE, _headline() if _headline() != "" else ("À toi de jouer !" if mine_ else "%s réfléchit…" % _short(name_key(who))), c, 30, Style.CORAIL.darkened(0.1) if mine_ else Style.NUIT)
	if not alone() and PATIENCE - turn_t < 16.0:
		draw_arc(Vector2(c.x + w * 0.5 - 46.0, c.y), 26, -PI * 0.5, -PI * 0.5 + TAU * clampf((PATIENCE - turn_t) / PATIENCE, 0.0, 1.0), 40, Style.CORAIL, 7.0, true)
	for k in table.size():
		_seat_plate(k)


func _headline() -> String:
	## Ce qui remplace « à toi de jouer », quand il le faut.
	return ""


func _seat_plate(k: int) -> void:
	## Le nom, le score, et la couleur de chacun, sous sa place.
	var m := Style.safe_margins(self)
	var w := 222.0
	var left_ := k % 2 == 0
	var y := size.y - m.w - 96.0 - 92.0 * (k / 2)
	var r := Rect2(m.x + 10.0 if left_ else size.x - m.z - 10.0 - w, y, w, 82.0)
	var on := k == turn
	var key: String = table[k]
	var off: bool = key in gone
	if on:
		var g := 3.0 + 2.5 * sin(_clock * 5.0)
		draw_style_box(Style.box(Color(side_color(k), 0.45), 28, 0, 0), r.grow(g))
	draw_style_box(Style.box(Color(Style.CREME, 0.55 if off else 0.96), 24, 0, 5, 4, side_color(k)), r)
	var t_ := token(k)
	if t_:
		draw_texture_rect(t_, Rect2(r.position + Vector2(13, 14), Vector2(54, 54)), false)
	else:
		draw_circle(r.position + Vector2(40, 41), 20, side_color(k), true, -1, true)
	draw_string(Style.F_FORT, r.position + Vector2(78, 34), _short(name_key(key)) if not off else "—", HORIZONTAL_ALIGNMENT_LEFT, w - 88.0, 23, Style.NUIT)
	draw_string(Style.F_TITRE, r.position + Vector2(78, 66), Langue.t(tally(k)), HORIZONTAL_ALIGNMENT_LEFT, w - 88.0, 27, side_color(k).darkened(0.30))


# --- gagné, perdu ---------------------------------------------------------------------------------------------------------------------------------------------

func duel_result(mine_: float, other: float, words: Array, lines: Array) -> Dictionary:
	## À deux : les points de celui qui gagne, de celui qui perd, et de l'égalité. words : gagné, perdu, égalité.
	var won := quits != "" or mine_ > other
	var tie := not won and is_equal_approx(mine_, other)
	var pts := float(PAIE[rank]) * (1.0 if won else (0.7 if tie else 0.45))
	if crew.size() > 1 or quits != "":
		pts *= 1.3
		lines.append(["amis", "Avec de vrais joueurs : un tiers de points en plus"])
	return {"etoiles": 3 if won else (2 if tie or mine_ > 0.0 else 1), "part": 1.0, "mot": words[0] if won else (words[2] if tie else words[1]), "lignes": lines, "gagne": won, "points": roundi(pts)}
