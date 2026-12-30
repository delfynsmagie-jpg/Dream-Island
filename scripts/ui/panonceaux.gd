class_name Panonceaux
extends Control
## Au-dessus de chaque chantier : ce que l'on construit, le temps qu'il reste, et une barre qui se remplit.

const REACH := 46.0

var main: Main
var shown := 0                       ## étiquettes dessinées à la dernière image (pour les essais)
var _t := 0.0
var _list := []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.25
		_list = [] if Jeu.dream() or main.mode == Main.Mode.TITRE or main.world == null else Ouvrages.current()
	var on := not _list.is_empty() and not main.inside and main.voile.is_open() and (main.mode == Main.Mode.JEU or main.chantier.active)
	if on != visible:
		visible = on
	if on:
		queue_redraw()


func _draw() -> void:
	shown = 0
	var cam := main.cam.cam
	for w: Dictionary in _list:
		var head := main.world.ground_pos(w.at.x, w.at.y) + Vector3(0, float(w.haut), 0)
		var d := head.distance_to(cam.global_position)
		if d > REACH or cam.is_position_behind(head):
			continue
		_one(cam.unproject_position(head), w, clampf((REACH - d) / 8.0, 0.0, 1.0))
		shown += 1


func _one(p: Vector2, w: Dictionary, fade: float) -> void:
	var fs := Style.ts(22)
	var ft := Style.ts(26)
	var time := Ouvrages.text(w.reste)
	var wide := maxf(Style.F_FORT.get_string_size(Langue.t(w.nom), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, Style.F_TITRE.get_string_size(Langue.t(time), HORIZONTAL_ALIGNMENT_LEFT, -1, ft).x)
	var s := Vector2(wide + 84.0, fs * 1.25 + ft * 1.25 + 30.0)
	var r := Rect2(p - Vector2(s.x * 0.5, s.y), s)
	draw_style_box(Style.box(Color(Style.CREME, 0.96 * fade), 20, 0, 8 if fade > 0.9 else 0), r)
	draw_circle(r.position + Vector2(34, s.y * 0.5 - 4.0), 21, Color(Style.PECHE, fade), true, -1, true)
	draw_texture_rect(Style.icon("marteau"), Rect2(r.position + Vector2(20, s.y * 0.5 - 18.0), Vector2(28, 28)), false, Color(1, 1, 1, fade))
	var x := r.position.x + 64.0
	draw_string(Style.F_FORT, Vector2(x, r.position.y + 8.0 + fs), Langue.t(w.nom), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Style.NUIT, fade))
	draw_string(Style.F_TITRE, Vector2(x, r.position.y + 10.0 + fs * 1.2 + ft), Langue.t(time), HORIZONTAL_ALIGNMENT_LEFT, -1, ft, Color(Style.CORAIL.darkened(0.12), fade))
	var bar := Rect2(Vector2(r.position.x + 14.0, r.end.y - 14.0), Vector2(s.x - 28.0, 7.0))
	draw_style_box(Style.box(Color(Style.NUIT, 0.14 * fade), 4, 0, 0), bar)
	bar.size.x = maxf(7.0, bar.size.x * clampf(1.0 - w.reste / maxf(w.dur, 1.0), 0.0, 1.0))
	draw_style_box(Style.box(Color(Style.MENTHE, fade), 4, 0, 0), bar)
