class_name DuelUI
extends Control
## Pendant une partie à plusieurs : le score de chacun, en haut à droite, le meilleur d'abord. Petit, pour ne rien cacher du jeu.

var duel: Duel
var waiting := false                 ## j'ai fini : on attend les autres

var _t := 0.0
var _shown := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()


func _process(delta: float) -> void:
	_t += delta
	for id: int in duel.scores:
		_shown[id] = lerpf(float(_shown.get(id, 0.0)), float(duel.scores[id][0]), 1.0 - exp(-delta * 6.0))
	queue_redraw()


func _draw() -> void:
	var m := Style.safe_margins(self)
	var l := duel.scores.keys()
	l.sort_custom(func(a: int, b: int) -> bool: return int(duel.scores[a][0]) > int(duel.scores[b][0]))
	var y := m.y + 10.0
	for id: int in l:
		var me := id == duel.me()
		var n := duel.name_of(id)
		var s := str(roundi(_shown.get(id, 0.0)))
		var w := Style.F_FORT.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + Style.F_TITRE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 62.0
		var x := size.x - m.z - w - 10.0
		draw_style_box(Style.box(Color(Style.MENTHE if me else Style.CREME, 0.92), 20, 0, 4), Rect2(x, y, w, 40))
		draw_string(Style.F_FORT, Vector2(x + 16, y + 28), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.NUIT)
		draw_string(Style.F_TITRE, Vector2(x + w - 16.0 - Style.F_TITRE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, y + 29), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Style.NUIT)
		if duel.scores[id][1]:
			draw_texture_rect(Style.icon("valider"), Rect2(x - 30, y + 8, 24, 24), false, Style.MENTHE)
		y += 46.0
	if waiting and duel.scores.values().any(func(q: Array) -> bool: return not q[1]):
		var t := Langue.t("On attend les autres…")
		var w := Style.F_TITRE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		draw_string_outline(Style.F_TITRE, Vector2((size.x - w) * 0.5, size.y * 0.52), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 9, Color(0.16, 0.13, 0.32, 0.85))
		draw_string(Style.F_TITRE, Vector2((size.x - w) * 0.5, size.y * 0.52), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)
