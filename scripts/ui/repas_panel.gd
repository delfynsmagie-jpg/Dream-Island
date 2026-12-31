class_name RepasPanel
extends LivrePanel
## « À table ! » : ses deux barres, faim et soif, puis tout ce qui se mange et se boit dans le sac et la réserve. On choisit : les barres
## montrent en clair ce que l'on va gagner. On touche, on mange, et elles montent.

signal eaten(id: String)

const HAUT := 112.0                  ## place des deux barres, au-dessus des aliments

var bars: Barres


func _init() -> void:
	super("À table !", Vector2(1160, 640))
	side_w = 390.0


func _build() -> void:
	bars = Barres.new()
	bars.name = "Barres"
	super()
	body.add_child(bars)
	_layout()


func _show_sheet() -> void:
	super()
	bars.gain = Ventre.gives(sel) if sel != "" else [0, 0]


func _layout() -> void:
	super()
	if _grid == null or not Ventre.on():
		bars.visible = false
		return
	bars.visible = true
	bars.position = Vector2.ZERO
	bars.size = Vector2(_sc.size.x, HAUT - 12.0)
	_sc.position.y += HAUT
	_sc.size.y -= HAUT
	_empty.position = Vector2(20, HAUT + 34.0)
	_empty.size = Vector2(body.size.x - 40, 200)
	if _grid.get_child_count() == 0:
		bars.size.x = body.size.x        # rien à détailler à droite : elles prennent toute la largeur


func entries(_t: String) -> Array:
	var l := []
	for id: String in Db.items:
		if Ventre.is_food(id) and Jeu.total(id) > 0:
			l.append(id)
	# d'abord ce qui remplit le mieux la jauge la plus vide
	var thirsty := Ventre.soif() < Ventre.faim()
	l.sort_custom(func(a: String, b: String) -> bool:
		var ga := Ventre.gives(a)
		var gb := Ventre.gives(b)
		return ga[1] > gb[1] if thirsty else ga[0] > gb[0])
	return l.map(func(id: String) -> Dictionary: return {"id": id, "tex": Db.icon(id), "n": Jeu.total(id)})


func empty_text(_t: String) -> String:
	return "Rien à manger pour l'instant.\n\nSecoue un arbre fruitier, cueille au potager ou passe au Café de l'Ours.\n\nPour boire : la fontaine, le puits, la rivière, ou n'importe quel étang."


func sheet(id: String) -> Dictionary:
	var it: Dictionary = Db.items[id]
	var g := Ventre.gives(id)
	var lines := []
	if g[0] > 0:
		lines.append([Style.icon("manger"), "Faim : +%d" % g[0], true, Color("#f08a4b")])
	if g[1] > 0:
		lines.append([Style.icon("goutte"), "Soif : +%d" % g[1], true, Color("#4fa8e8")])
	elif g[1] < 0:
		lines.append([Style.icon("goutte"), "C'est salé : ça donne soif", false, Color("#4fa8e8")])
	if it.has("effet"):
		lines.append([Style.icon("etoile"), "%s, %d min" % [Effets.NOMS[it.effet[0]][0], int(it.effet[1])], true, Style.LAVANDE])
	var drink: bool = g[1] > g[0]
	return {"tex": Db.icon(id), "nom": it.nom, "desc": it.desc, "sous": "Il t'en reste %d" % Jeu.total(id), "lignes": lines,
		"boutons": [["Boire" if drink else "Manger", Style.MENTHE, "goutte" if drink else "manger", func() -> void:
			if Jeu.use(id, 1):
				eaten.emit(id)
				bars.pop(g)
				refresh()]]}


## Faim et soif, en grand : ce que l'on a, et en plus clair ce que donnerait l'aliment choisi.
class Barres extends Control:
	const NOMS := ["Faim", "Soif"]
	const ICONES := ["manger", "goutte"]
	const TEINTES := [Color("#f08a4b"), Color("#4fa8e8")]

	var gain: Array = [0, 0]:
		set(v):
			gain = v
			queue_redraw()
	var shown: Array = [Ventre.faim(), Ventre.soif()]
	var _pop := [0.0, 0.0]
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func pop(g: Array) -> void:
		for k in 2:
			if float(g[k]) > 0.0:
				_pop[k] = 1.0

	func _process(delta: float) -> void:
		_t += delta
		var want := [Ventre.faim(), Ventre.soif()]
		var moves := false
		for k in 2:
			moves = moves or absf(float(want[k]) - float(shown[k])) > 0.05 or _pop[k] > 0.0 or float(want[k]) < Ventre.BAS or float(gain[k]) != 0.0
			shown[k] = lerpf(shown[k], want[k], 1.0 - exp(-delta * 4.5))
			_pop[k] = move_toward(_pop[k], 0.0, delta * 1.6)
		if moves:
			queue_redraw()

	func _draw() -> void:
		var fs := Style.ts(23)
		var word := 0.0
		for k in 2:
			word = maxf(word, Style.F_TITRE.get_string_size(Langue.t(NOMS[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		var num := Style.F_TITRE.get_string_size("100 / 100", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		for k in 2:
			var y := size.y * (0.26 + 0.48 * k)
			var v := clampf(float(shown[k]) / 100.0, 0.0, 1.0)
			var low := v < Ventre.BAS / 100.0
			var col: Color = TEINTES[k]
			if low:
				col = Color("#e2574c").lerp(col, 0.25 + 0.25 * sin(_t * 5.0))
			var s := 40.0 * (1.0 + float(_pop[k]) * 0.45)
			draw_texture_rect(Style.icon(ICONES[k]), Rect2(Vector2(22.0, y) - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)
			draw_string(Style.F_TITRE, Vector2(52.0, y + fs * 0.35), Langue.t(NOMS[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Style.NUIT)
			var x := 52.0 + word + 16.0
			var bar := Rect2(x, y - 14.0, maxf(60.0, size.x - x - num - 18.0), 28.0)
			draw_style_box(Style.box(Color(Style.NUIT, 0.13), 14, 0, 0), bar)
			var more := clampf(v + float(gain[k]) / 100.0, 0.0, 1.0)
			if more > v + 0.005:
				draw_style_box(Style.box(Color(TEINTES[k], 0.30 + 0.12 * sin(_t * 4.0)), 14, 0, 0), Rect2(bar.position, Vector2(maxf(bar.size.x * more, 28.0), bar.size.y)))
			if v > 0.02:
				draw_style_box(Style.box(col, 14, 0, 0), Rect2(bar.position, Vector2(maxf(bar.size.x * v, 28.0), bar.size.y)))
				draw_style_box(Style.box(Color(1, 1, 1, 0.30), 5, 0, 0), Rect2(bar.position + Vector2(10, 5), Vector2(maxf(bar.size.x * v - 20.0, 8.0), 7.0)))
			draw_string(Style.F_TITRE, Vector2(size.x - num, y + fs * 0.35), "%d / 100" % roundi(float(shown[k])), HORIZONTAL_ALIGNMENT_RIGHT, num, fs, Color("#c8453b") if low else Style.NUIT)
