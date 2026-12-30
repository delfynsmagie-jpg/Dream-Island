class_name PodiumPanel
extends Panneau
## Classement à la fin d'un jeu entre amis. Chacun a sa ligne, son résultat et la même petite récompense que d'habitude.

var games: JeuxAmis
var data := {}

var _list: VBoxContainer
var _gain: Label
var _again: Bouton


func _init(g: JeuxAmis = null, d := {}) -> void:
	super(JeuxAmis.GAMES[d.k].nom if d.has("k") else "", Vector2(900, 660))
	games = g
	data = d


func _build() -> void:
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	body.add_child(_list)
	var rank := 0
	for i in data.r.size():
		var r: Array = data.r[i]
		if i == 0 or data.r[i - 1][3] != r[3]:
			rank = i
		_list.add_child(_row(rank, r[0], r[1], r[2]))
	_gain = Style.label(", ".join(data.gain.map(func(l: Array) -> String: return l[1])) + (" gagnées" if data.gain[0][1].contains("piécettes") else ""), 25, Style.NUIT_DOUX, Style.F_FORT)
	_gain.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_gain)
	if games.main.share.hosting():
		_again = Bouton.pill("Rejouer", Style.MENTHE, "tourner", 27)
		_again.pressed.connect(func() -> void:
			close()
			games.propose.call_deferred(data.k))
		body.add_child(_again)


func _row(rank: int, id: int, nom: String, text: String) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 74)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var me := id == games.me()
	c.draw.connect(func() -> void:
		c.draw_style_box(Style.box(Color.WHITE if not me else Color("#fff1cf"), 24, 0, 4), Rect2(Vector2.ZERO, c.size))
		var y := c.size.y * 0.5
		var medal: Color = [Color("#ffc53d"), Color("#b9c3d3"), Color("#e09a5f")][rank] if rank < 3 else Style.SABLE
		c.draw_circle(Vector2(44, y), 25, medal, true, -1, true)
		var n := str(rank + 1)
		var w := Style.F_TITRE.get_string_size(Langue.t(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		c.draw_string(Style.F_TITRE, Vector2(44 - w * 0.5, y + 11), Langue.t(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE if rank < 3 else Style.NUIT)
		c.draw_circle(Vector2(100, y), 9, data.couleurs.get(id, Style.LAVANDE), true, -1, true)
		c.draw_string(Style.F_TITRE, Vector2(124, y + 10), Langue.t(nom + (" (toi)" if me else "")), HORIZONTAL_ALIGNMENT_LEFT, c.size.x * 0.5, 28, Style.NUIT)
		var tw := Style.F_FORT.get_string_size(Langue.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		c.draw_string(Style.F_FORT, Vector2(c.size.x - tw - 26, y + 9), Langue.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Style.NUIT_DOUX))
	return c


func _layout() -> void:
	super()
	if _list == null:
		return
	_list.size = Vector2(body.size.x, 0)
	_gain.position = Vector2(6, body.size.y - 58)
	_gain.size = Vector2(body.size.x * 0.62, 40)
	if _again:
		_again.size = _again.custom_minimum_size
		_again.position = Vector2(body.size.x - _again.size.x, body.size.y - _again.size.y)
