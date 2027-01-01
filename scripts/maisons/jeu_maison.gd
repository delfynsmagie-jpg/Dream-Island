class_name JeuMaison
extends JeuChacun
## Base des jeux des maisons de Belle-Étoile : la salle autour de nous, une manette, une caméra, et des étapes que tout le monde suit.
## Celui qui mène change d'étape et compte les points ; les autres téléphones montrent la même chose. S'il s'en va, un autre prend la suite :
## tout ce qu'il faut pour continuer a déjà été dit à tout le monde.

const PAIE := [14, 20, 28]           ## points du premier, selon la difficulté

var place: LieuMaison
var pad: Manette
var held := false                    ## une question est ouverte ; seul, tout s'arrête
var step_ := ""                      ## l'étape en cours
var step_t := 0.0                    ## depuis combien de temps
var info := {}                       ## ce que celui qui mène a dit de cette étape
var robot := Callable()              ## pour les essais : à la place du doigt
var unit := "point"
var _eye := Vector3.INF
var _look := Vector3.INF
var _told := {}


func setup(r: Parties, d: Dictionary) -> void:
	place = r.place() as LieuMaison
	place.stock(false)
	super(r, d)
	if not is_instance_valid(pad):
		add_pad("Glisse pour te déplacer")
	move_child(_close, -1)


func add_pad(tip: String) -> void:
	pad = Manette.new()
	pad.tip = tip
	add_child(pad)


func _fill(d: Dictionary, spot: Callable, look := Vector2(0, -1)) -> void:
	## Comme à la récré, mais dans la salle : spot(rang) donne une place, comptée depuis son milieu.
	var who: Array = d.get("qui", [])
	var n := maxi(0, full - crew.size())
	for k in mini(n, who.size()):
		var c := Copain.make(main, who[k], place.to_world(spot.call(crew.size() + k)), look, place, place.walk)
		c.job = {"k": k}
		pals.append(c)
	for key: String in keys():
		points[key] = 0


func rings(r := 0.46) -> void:
	## Un anneau de couleur aux pieds de chacun.
	for key: String in keys():
		var b := body(key)
		if b:
			var x := ring(tint(key), r)
			b.add_child(x)
			marks.append(x)


func seat_of(key: String) -> int:
	## Le rang de ce joueur dans la partie : le même partout.
	return keys().find(key)


func at_of(key: String) -> Vector2:
	## Où il est, compté depuis le milieu de la salle. Très loin s'il n'est pas là.
	var p := where(key)
	return place.to_room(p) if p.x < 9000.0 else Vector2(9999, 9999)


func me_at() -> Vector2:
	return place.to_room(main.player.pos2())


func put(n: String, at: Vector3, yaw := 0.0, tints := {}, shade := true) -> MeshInstance3D:
	## Une pièce du jeu, rangée à la fin.
	var x := place.prop(n, at, yaw, tints, shade)
	marks.append(x)
	return x


func burst(kind_: String, at: Vector3, n := 8) -> void:
	main.fx.burst(kind_, at + Interieur.ORIGIN, n)


# --- les étapes ------------------------------------------------------------------------------------------------------------------------

func order(n: String, d := {}) -> void:
	## Celui qui mène passe à la suite, pour tout le monde.
	if not boss:
		return
	if not alone():
		recess.tell({"e": "etape", "n": n, "d": d, "p": points.duplicate()})
	_enter(n, d)


func _enter(n: String, d: Dictionary) -> void:
	step_ = n
	step_t = 0.0
	info = d
	_begin_step(n, d)


func _begin_step(_n: String, _d: Dictionary) -> void:
	## Ce qui change à l'écran quand une étape commence. À écrire dans chaque jeu.
	pass


func act(d: Dictionary) -> void:
	## Ce que je viens de faire : celui qui mène l'apprend, et les autres le voient.
	if not alone():
		recess.tell({"e": "fait"}.merged(d))
	_did(my_key(), d)


func _did(_key: String, _d: Dictionary) -> void:
	## Un joueur a fait quelque chose. Rien n'est cru sur parole : chaque jeu vérifie.
	pass


func score_all() -> void:
	## Les points ont changé : on le dit aux autres.
	if boss and not alone() and hash(points) != int(_told.get("p", 0)):
		_told["p"] = hash(points)
		recess.tell({"e": "points", "p": points.duplicate()})


func hears(from: int, d: Dictionary) -> void:
	var chief: bool = not crew.is_empty() and from == int(crew[0])
	match Protocole.text(d.get("e"), 12):
		"etape":
			if chief and not boss:
				hear_points(d.get("p"))
				_enter(Protocole.text(d.get("n"), 12), Protocole.dict(d.get("d")))
		"suite":
			if chief and not boss:
				_follow_boss(d)
		"points":
			if chief and not boss:
				hear_points(d.get("p"))
		"fait":
			if str(from) in keys():
				_did(str(from), d)
		_:
			_more(from, chief, d)


func _more(_from: int, _chief: bool, _d: Dictionary) -> void:
	pass


func lead() -> void:
	super()
	_told.clear()
	for c in pals:
		c.at = c.job.get("p", c.at)


# --- les habitants dans la salle ----------------------------------------------------------------------------------------------------

func _spread(delta: float, every := 0.17) -> bool:
	if alone() or not boss:
		return false
	_tell -= delta
	if _tell > 0.0:
		return false
	_tell = every
	var b := PackedByteArray()
	b.resize(pals.size() * 4)
	for k in pals.size():
		var q := place.to_room(pals[k].at)
		b.encode_s16(k * 4, roundi(q.x * 100.0))
		b.encode_s16(k * 4 + 2, roundi(q.y * 100.0))
	recess.tell({"e": "suite", "t": snappedf(step_t, 0.1), "b": b})
	return true


func _follow_boss(d: Dictionary) -> void:
	var at := Protocole.real(d.get("t"), 0.0, 3600.0)
	step_t = at if absf(at - step_t) > 0.6 else lerpf(step_t, at, 0.2)
	var b: Variant = d.get("b")
	if b is PackedByteArray and b.size() == pals.size() * 4:
		for k in pals.size():
			pals[k].job["p"] = place.to_world(Vector2(b.decode_s16(k * 4) / 100.0, b.decode_s16(k * 4 + 2) / 100.0))


func _apart(delta: float) -> void:
	for a in pals.size():
		for b in range(a + 1, pals.size()):
			var d := pals[a].at - pals[b].at
			var l := d.length()
			if l < 0.62 and l > 0.01:
				var push := d / l * (0.62 - l) * minf(1.0, delta * 6.0)
				pals[a].at = place.walk.slide(pals[a].at, push, Copain.LARGE)
				pals[b].at = place.walk.slide(pals[b].at, -push, Copain.LARGE)


func _process(delta: float) -> void:
	if running and not paused():
		step_t += minf(delta, 0.1)
	super(delta)


func cross_on() -> bool:
	return running


func cross_at() -> Vector2:
	var m := Style.safe_margins(self)
	return Vector2(m.x + 8.0, m.y + 4.0)


# --- ce que la maison attend d'un jeu (voir PartieDefi) -----------------------------------------------------------------------------

func start_at() -> Array:
	return [place.to_world(Vector2.ZERO), Vector2(0, -1)]


func paused() -> bool:
	return held and alone()


func veiled() -> bool:
	return false


func hold(on: bool) -> void:
	held = on
	if is_instance_valid(pad):
		pad.frozen = on


func drive() -> Vector2:
	## Le manche, dans le sens de l'écran.
	if not running or held or not may_move():
		return Vector2.ZERO
	if robot.is_valid():
		return robot.call()
	var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	return k.limit_length(1.0) if k != Vector2.ZERO else pad.stick


func may_move() -> bool:
	return true


func quit_text() -> String:
	return "Cette partie ne comptera pas. Tu pourras recommencer tout de suite." if alone() else "La partie continue sans toi, et elle ne comptera pas. Tu pourras revenir quand tu veux."


func keeps() -> bool:
	return false


func tune() -> String:
	return "fete"


func camera(delta: float) -> Array:
	return glide(Vector3(0, 7.4, 8.2), Vector3(0, 0.3, -0.6), 46.0, delta)


func glide(eye: Vector3, look: Vector3, fov: float, delta: float, speed := 4.0) -> Array:
	## Un regard qui se pose en douceur, compté depuis le milieu de la salle.
	var e := eye + Interieur.ORIGIN
	var l := look + Interieur.ORIGIN
	if _eye == Vector3.INF:
		_eye = e
		_look = l
	var k := 1.0 - exp(-delta * speed)
	_eye = _eye.lerp(e, k)
	_look = _look.lerp(l, k)
	return [_eye, _look, fov]


func follow_me(delta: float, height := 6.6, back := 7.2, half := Vector2(5.0, 3.0), fov := 46.0) -> Array:
	## La caméra suit mon personnage, sans sortir de la salle.
	var q := me_at().clamp(-half, half)
	return glide(Vector3(q.x, height, q.y + back), Vector3(q.x, 0.4, q.y - 0.5), fov, delta)


func finish_scene(res: Dictionary) -> void:
	## La petite fête de la fin.
	pad.frozen = true
	pad.visible = false
	place.joy = 1.0
	main.player.stop_path()
	main.player.floored = false
	main.player.stand_up()
	main.player.avatar.play_action("happy")
	main.player.avatar.set_expression("rieur" if res.gagne else "content", 5.0)
	for c in pals:
		if is_instance_valid(c):
			c.stop()
			if cheers(c, res):
				c.hop(0.45)
				c.mood("rieur", 4.0)


# --- la fin ---------------------------------------------------------------------------------------------------------------------------

func reward(k: int, n: int) -> float:
	## Les points de maison d'après le classement : le premier a tout, le dernier a quand même quelque chose.
	var top := float(PAIE[clampi(rank, 0, 2)]) * (1.0 + 0.02 * n)
	return top * lerpf(1.0, 0.35, clampf((k - 1.0) / maxf(1.0, n - 1.0), 0.0, 1.0))


func result() -> Dictionary:
	var k := rank_of(my_key())
	var n := keys().size()
	var pts := reward(k, n)
	var l := podium(unit)
	if k > 3:
		l.append(["profil", "Toi : %s, %s" % [place_text(k), counted(int(points.get(my_key(), 0)), unit)]])
	pts = _extra(pts, l)
	if not alone():
		pts *= 1.3
		l.append(["amis", "Avec de vrais joueurs : un tiers de points en plus"])
	return {"etoiles": 3 if k == 1 else (2 if k <= maxi(2, n / 3) else 1), "part": 1.0, "mot": _praise(k, n), "lignes": l, "gagne": k == 1, "points": roundi(pts)}


func _praise(k: int, n: int) -> String:
	return "Premier !" if k == 1 else ("%s sur %d, bravo !" % [place_text(k), n] if k <= 3 else "%s sur %d" % [place_text(k), n])


func _extra(pts: float, _lines: Array) -> float:
	## Un petit supplément, propre à chaque jeu.
	return pts


func _exit_tree() -> void:
	if is_instance_valid(place):
		place.stock(true)
	if is_instance_valid(main) and is_instance_valid(main.player):
		main.player.avatar.stop_action()
		main.player.floored = false
		main.player.sway = 1.0
		if main.player.sitting:
			main.player.stand_up()
	super()


# --- affichage ------------------------------------------------------------------------------------------------------------------------

func _names(y := 1.50) -> void:
	## Le nom de chacun au-dessus de sa tête, à sa couleur.
	for key: String in keys():
		if key == my_key():
			continue
		var b := body(key)
		if b == null or not b.visible or b is Copain and (b as Copain).words_left > 0.0:
			continue                     # quand il parle, sa bulle prend la place de son nom
		_text(Style.F_FORT, _short(name_key(key)), over_head(b.global_position + Vector3(0, y, 0)) + Vector2(0, -6), 18, Color(tint(key).lightened(0.45), 0.55 if key in gone else 1.0))


func _short(n: String) -> String:
	return n if n.length() <= 12 else n.substr(0, 11) + "…"


func _clock_plate(seconds: float, total: float, words: String, w := 420.0) -> Vector2:
	## La pastille du haut : le temps qui reste, et ce qu'il faut faire.
	var c := _plate(w)
	var o := Vector2(c.x - w * 0.5 + 52.0, c.y)
	var hurry := seconds < 8.0 and running
	draw_arc(o, 30, -PI * 0.5, -PI * 0.5 + TAU * clampf(seconds / maxf(total, 0.1), 0.0, 1.0), 48, Style.CORAIL if hurry else Style.LAVANDE, 8.0, true)
	_text_in(Style.F_TITRE, str(maxi(0, ceili(seconds))), o, 25, Style.CORAIL if hurry else Style.NUIT)
	_text_in(Style.F_TITRE, words, Vector2(c.x + 44.0, c.y), 27, Style.NUIT)
	return c


func _say_plate(words: String, w := 420.0) -> Vector2:
	## La même pastille, sans montre.
	var c := _plate(w)
	_text_in(Style.F_TITRE, words, c, 28, Style.NUIT)
	return c
