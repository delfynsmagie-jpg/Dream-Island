class_name TelephonePanel
extends Panneau
## L'écran d'accueil du téléphone : l'heure, le temps qu'il fait, et une rangée d'applications. Les pastilles rouges disent où regarder.

var tel: Telephone

var _grid: GridContainer
var _t := 0.0


func _init(t: Telephone) -> void:
	super("", Vector2(1180, 640))
	tel = t


static func apps() -> Array:
	## [page, nom, pictogramme, couleur, pastille]
	var out := [
		["messages", "Messages", "message", "#6cc9ad", Telephone.unread()], ["appels", "Appels", "telephone", "#5fb98a", 0], ["nouvelles", "Nouveautés", "cloche", "#ff8d78", Nouvelles.unread()],
		["evenements", "Événements", "calendrier", "#ffb648", 0], ["quetes", "Quêtes", "quete", "#8f7ee6", 0], ["carte", "Carte", "carte", "#4fb3a5", 0],
		["photo", "Photo", "camera", "#a57ad8", 0], ["album", "Album", "cadre", "#e0679a", 0], ["codes", "Codes", "code", "#5b9be0", Telephone.papers_found()], ["meteo", "Météo", "soleil", "#6cb6e8", 0],
		["amis", "Amis", "amis", "#6b9be6", 0],
	]
	if Jeu.open("concours_iles") or Jeu.loose():
		out.append(["concours", "Concours", "vote", "#f0955a", 0])
	if Jeu.guest() and not Jeu.partner():
		return out.filter(func(a: Array) -> bool: return a[0] not in ["quetes", "concours"])      # celles-là se passent sur sa propre île
	return out


func _build() -> void:
	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 14)
	body.add_child(_grid)
	for a: Array in apps():
		var c := AppliCase.new(a[1], Style.icon(a[2]), Color(a[3]), int(a[4]))
		c.set_meta("id", a[0])
		c.pressed.connect(func() -> void:
			close()
			tel.go_to.call_deferred(a[0]))
		_grid.add_child(c)


func _layout() -> void:
	super()
	if _grid == null:
		return
	body.position = Vector2(46, 118)
	body.size = card.size - Vector2(92, 150)
	var n := _grid.get_child_count()
	_grid.columns = 6 if n > 10 else 5
	var rows := ceili(n / float(_grid.columns))
	var s := Vector2((body.size.x - 10.0 * (_grid.columns - 1)) / _grid.columns, minf(230.0, (body.size.y - 14.0 * (rows - 1)) / rows))
	for c: AppliCase in _grid.get_children():
		c.custom_minimum_size = s.floor()


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	if _t > 1.0:
		_t = 0.0
		card.queue_redraw()


static func sky() -> Array:
	## Les deux couleurs du fond d'écran, selon l'heure.
	var h := Clock.hour
	if h >= 5.0 and h < 8.0:
		return [Color("#ffd9b8"), Color("#b9c8f4")]
	if h >= 8.0 and h < 18.0:
		return [Color("#bfe6ff"), Color("#d9f5e3")]
	if h >= 18.0 and h < 21.0:
		return [Color("#ffc2a1"), Color("#b79be8")]
	return [Color("#4a4490"), Color("#27264f")]


func _draw_card() -> void:
	## Un vrai téléphone, couché : une coque sombre, un écran, l'heure en grand.
	var r := Rect2(Vector2.ZERO, card.size)
	card.draw_style_box(Style.box(Color("#2b2747"), 62, 0, 24), r)
	var s := r.grow(-16)
	var two := sky()
	card.draw_style_box(Style.box(two[1], 48, 0, 0), s)
	# le ciel descend doucement vers sa deuxième couleur
	var steps := 24
	for k in steps:
		var y0 := s.position.y + 46.0 + (s.size.y - 92.0) * k / steps
		card.draw_rect(Rect2(s.position.x, y0, s.size.x, (s.size.y - 92.0) / steps + 1.0), two[0].lerp(two[1], (k + 0.5) / steps))
	card.draw_style_box(Style.box(two[0], 48, 0, 0), Rect2(s.position, Vector2(s.size.x, 96)))
	card.draw_rect(Rect2(s.position.x, s.position.y + 48.0, s.size.x, 48.0), two[0])
	var dark: bool = (two[0] as Color).get_luminance() < 0.5
	var ink: Color = Color.WHITE if dark else Style.NUIT
	card.draw_circle(Vector2(card.size.x * 0.5, 30), 6.0, Color("#2b2747"), true, -1, true)
	var fs := Style.ts(46)
	card.draw_string(Style.F_TITRE, Vector2(50, 78), Clock.label(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	var w := Style.F_TITRE.get_string_size(Clock.label(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	card.draw_string(Style.F_SOUS, Vector2(70 + w, 76), Langue.t(Saison.label()), HORIZONTAL_ALIGNMENT_LEFT, card.size.x - w - 330.0, Style.ts(25), Color(ink, 0.85))
	card.draw_texture_rect(Saison.icon(), Rect2(card.size.x - 200, 34, 52, 52), false, Saison.color())


## Une application : un carré de couleur bien rond, son pictogramme, son nom dessous.
class AppliCase extends Case:
	var title := ""
	var color := Style.LAVANDE
	var badge := 0

	func _init(t: String, ic: Texture2D, c: Color, n: int) -> void:
		super(Vector2(160, 190))
		title = t
		tex = ic
		color = c
		badge = n

	func _draw() -> void:
		var fs := Style.ts(23)
		var d := minf(minf(size.x - 24.0, size.y - fs * 1.7), 132.0)
		var b := Rect2(Vector2((size.x - d) * 0.5, maxf(0.0, (size.y - d - fs * 1.7) * 0.5)), Vector2(d, d))
		draw_style_box(Style.box(color, int(d * 0.27), 0, 8), b)
		draw_style_box(Style.box(Color(1, 1, 1, 0.16), int(d * 0.24), 0, 0), Rect2(b.position + Vector2(5, 4), Vector2(d - 10, d * 0.42)))
		draw_texture_rect(tex, b.grow(-d * 0.22), false, Color.WHITE)
		var t := Langue.t(title)
		var ink: Color = Color.WHITE if (TelephonePanel.sky()[1] as Color).get_luminance() < 0.5 else Style.NUIT
		draw_string(Style.F_TITRE, Vector2(0, b.end.y + fs * 1.12), t, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, ink)
		if badge > 0:
			var c := b.position + Vector2(d - 6, 6)
			draw_circle(c, 20, Color.WHITE, true, -1, true)
			draw_circle(c, 17, Color("#e5483d"), true, -1, true)
			var x := str(mini(badge, 99))
			var ws := Style.F_TITRE.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
			draw_string(Style.F_TITRE, c + Vector2(-ws * 0.5, 7.5), x, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
