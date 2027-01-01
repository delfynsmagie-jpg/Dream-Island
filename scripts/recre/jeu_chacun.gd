class_name JeuChacun
extends JeuPlace
## Base des jeux où chacun joue pour soi : 1, 2, 3, soleil, le grand quiz, le concours de pêche. Des habitants complètent la partie.
## Un joueur est désigné par sa clé : son numéro, ou « b0 », « b1 »… pour un habitant. Celui qui mène tient les points.

const TEINTES := [Color("#ffb52e"), Color("#7db8f2"), Color("#ff8d78"), Color("#6fcbaa"), Color("#8f7ce8"), Color("#ef8fc0"), Color("#5bc0c9"), Color("#c9a04a"), Color("#8bb85a"), Color("#e0679a"), Color("#6c8fe0"), Color("#d98a5b")]

var full := 8                        ## combien l'on est en tout, habitants compris
var points := {}                     ## clé -> points
var gone := []                       ## ceux qui n'ont plus de cœur : leur ligne reste, en gris
var _hue := {}                       ## clé -> sa couleur : elle ne change pas si quelqu'un s'en va
var _fresh := {}                     ## clé -> instant où ses points ont changé : la ligne s'éclaire


func _fill(d: Dictionary, spot: Callable, look := Vector2(0, -1)) -> void:
	## Fait venir les habitants, chacun à sa place : spot(rang) -> Vector2. Les vrais joueurs prennent les premiers rangs.
	var who: Array = d.get("qui", [])
	var n := maxi(0, full - crew.size())
	if who.size() < n:
		who = recess.players(n)
	for k in mini(n, who.size()):
		var c := Copain.make(main, who[k], spot.call(crew.size() + k), look)
		c.job = {"k": k}
		pals.append(c)
	for key: String in keys():
		points[key] = 0
	for key: String in keys():
		var b := body(key)
		if b:
			var r := ring(tint(key), 0.46)
			b.add_child(r)
			marks.append(r)


func tint(key: String) -> Color:
	if _hue.is_empty():
		var l := keys()
		for k in l.size():
			_hue[l[k]] = TEINTES[k % TEINTES.size()]
	return _hue.get(key, TEINTES[0])


func may_go_on() -> bool:
	return true                      # chacun joue pour soi : la partie n'a pas besoin de celui qui l'a ouverte


func keys() -> Array:
	var l := crew.map(func(id: int) -> String: return str(id))
	for k in pals.size():
		l.append("b%d" % k)
	return l


func my_key() -> String:
	return str(recess.me())


func bot(key: String) -> Copain:
	if not key.begins_with("b"):
		return null
	var k := int(key.trim_prefix("b"))
	return pals[k] if k >= 0 and k < pals.size() else null


func body(key: String) -> Node3D:
	if key.begins_with("b"):
		return bot(key)
	return main.player if key == my_key() else friend(int(key))


func name_key(key: String) -> String:
	var c := bot(key)
	if c:
		return c.nom
	return name_of(int(key))


func where(key: String) -> Vector2:
	var c := bot(key)
	return c.at if c else spot_of(int(key))


func give(key: String, n: int) -> void:
	points[key] = int(points.get(key, 0)) + n
	_fresh[key] = _clock


func hear_points(v: Variant) -> void:
	## Le tableau de celui qui mène.
	var d := Protocole.dict(v)
	for key: String in keys():
		if d.has(key):
			var n := Protocole.num(d[key], 0, 9999)
			if n != int(points.get(key, 0)):
				points[key] = n
				_fresh[key] = _clock


func worth(key: String) -> int:
	## Ce qui décide du classement : ici, les points.
	return int(points.get(key, 0))


func ranking() -> Array:
	## Les clés, du meilleur au dernier. À égalité, un vrai joueur passe devant un habitant.
	var l := keys()
	l.sort_custom(func(a: String, b: String) -> bool:
		if worth(a) != worth(b):
			return worth(a) > worth(b)
		if a.begins_with("b") != b.begins_with("b"):
			return b.begins_with("b")
		return a < b)
	return l


func rank_of(key: String) -> int:
	## 1 pour le premier ; à égalité de points, la même place.
	var n := worth(key)
	return 1 + keys().filter(func(k: String) -> bool: return worth(k) > n).size()


static func place_text(n: int) -> String:
	return "premier" if n == 1 else "%de" % n


static func place_big(k: int, n: int) -> String:
	return "Premier sur %d" % n if k == 1 else "%de sur %d" % [k, n]


func left_by(id: int) -> void:
	var key := str(id)
	points.erase(key)
	super(id)


static func counted(n: int, unit: String) -> String:
	## « 1 point », « 3 points », « 3 bonnes réponses ».
	return "%d %s" % [n, unit if n < 2 else " ".join(Array(unit.split(" ")).map(func(m: String) -> String: return m + "s"))]


func podium(unit := "point") -> Array:
	## Les trois premiers, pour la page de la fin.
	var out := []
	var l := ranking()
	for k in mini(3, l.size()):
		var n := int(points.get(l[k], 0))
		out.append([["coupe", "medaille", "medaille"][k], "%d. %s, %s" % [rank_of(l[k]), name_key(l[k]), counted(n, unit)]])
	return out


func cheers(c: Copain, res: Dictionary) -> bool:
	## Celui-ci fête-t-il la fin ? Les trois premiers, ou tout le monde si c'est moi qui gagne.
	return bool(res.gagne) or rank_of("b%d" % pals.find(c)) <= 3


# --- affichage -------------------------------------------------------------------------------------------------------------------------------

func _show_points(key: String) -> String:
	return str(int(points.get(key, 0)))


func _board(unit := "", rows := 5) -> void:
	## Le classement, à gauche : les premiers, et moi si je n'y suis pas.
	var l := ranking()
	var show := l.slice(0, rows)
	var mine := my_key()
	if mine not in show and mine in l:
		show[-1] = mine
	var px := Style.ts(22)
	var h := px + 14.0
	var m := Style.safe_margins(self)
	var w := 236.0
	var at := Vector2(m.x + 8.0, m.y + 118.0)
	draw_style_box(Style.box(Color(Style.CREME, 0.88), 24, 0, 4), Rect2(at, Vector2(w, h * show.size() + 14.0)))
	for k in show.size():
		var key: String = show[k]
		var y := at.y + 7.0 + h * k
		var glow := clampf(1.0 - (_clock - float(_fresh.get(key, -9.0))) / 1.2, 0.0, 1.0)
		if key == mine or glow > 0.0:
			draw_style_box(Style.box(Color(Style.SOLEIL, 0.28 + 0.5 * glow) if key != mine else Color(Style.LAVANDE, 0.22 + 0.5 * glow), 16, 0, 0), Rect2(at.x + 6, y + 1, w - 12, h - 2))
		var c := tint(key)
		draw_circle(Vector2(at.x + 24, y + h * 0.5), 8.0, c, true, -1.0, true)
		var s := _show_points(key) + unit
		var sw := Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(Style.F_TITRE, Vector2(at.x + w - 16 - sw, y + h * 0.5 + px * 0.36), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Style.NUIT)
		draw_string(Style.F_FORT, Vector2(at.x + 40, y + h * 0.5 + px * 0.36), name_key(key), HORIZONTAL_ALIGNMENT_LEFT, w - 66.0 - sw, px, Color(Style.NUIT, 0.4 if key in gone else 1.0))


func _text_in(f: Font, s: String, p: Vector2, px: int, col: Color) -> void:
	## Un texte centré, sans contour : pour les pastilles claires.
	var w := f.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(f, p + Vector2(-w * 0.5, px * 0.36), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
