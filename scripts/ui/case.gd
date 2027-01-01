class_name Case
extends Control
## Case tactile : image, pastille de couleur ou les deux ; sélection visible. Compatible avec le défilement.

signal pressed

var tex: Texture2D
var swatch: Array[Color] = []
var count := 0
var selected := false:
	set(v):
		selected = v
		queue_redraw()
var empty := false
var locked := false
var cap := ""
var dim := false                     ## image estompée, mais l'élément reste consultable
var mark := ""                       ## petite icône en coin (nouveau, favori, offert)
var tint := Color.WHITE
var extra := Callable()              ## dessin en plus, par-dessus la case
var shadow := false                  ## silhouette : on devine la forme, pas plus

var _from := Vector2.INF
var _moved := 0.0


func _init(s := Vector2(108, 108)) -> void:
	custom_minimum_size = s
	mouse_filter = Control.MOUSE_FILTER_PASS


func _gui_input(e: InputEvent) -> void:
	var down := false
	var up := false
	var p := Vector2.ZERO
	if e is InputEventScreenTouch:
		down = e.pressed
		up = not e.pressed
		p = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		down = e.pressed
		up = not e.pressed
		p = e.position
	elif e is InputEventScreenDrag or e is InputEventMouseMotion:
		_moved += e.relative.length()
	if down:
		_from = get_global_transform() * p
		_moved = 0.0
	elif up and _from != Vector2.INF:
		if _from.distance_to(get_global_transform() * p) < 16.0 and _moved < 26.0 and not empty and not locked:
			Son.ui()
			Settings.vibrate(8)
			pressed.emit()
		_from = Vector2.INF


func _draw() -> void:
	_draw_case()
	if extra.is_valid():
		extra.call()


func _draw_case() -> void:
	var r := Rect2(Vector2.ZERO, size).grow(-4)
	var small := size.x < 84
	if swatch.size() > 0 and tex == null:
		var c := size * 0.5
		var rad := minf(size.x, size.y) * 0.5 - (9.0 if selected else 7.0)
		if selected:
			draw_circle(c, rad + 6.5, Style.LAVANDE, true, -1, true)
			draw_circle(c, rad + 2.5, Style.CREME, true, -1, true)
		else:
			draw_circle(c, rad + 2.5, Color(Style.NUIT, 0.12), true, -1, true)
		draw_circle(c, rad, swatch[0], true, -1, true)
		if swatch.size() > 1:
			var pts := PackedVector2Array()
			for i in 25:
				var a := -PI * 0.25 + PI * i / 24.0
				pts.append(c + Vector2(cos(a), sin(a)) * (rad - 0.5))
			draw_colored_polygon(pts, swatch[1])
		draw_circle(c + Vector2(-rad * 0.32, -rad * 0.38), rad * 0.22, Color(1, 1, 1, 0.30), true, -1, true)
		return
	var bg := Color.WHITE if not empty else Color(Style.SABLE, 0.55)
	draw_style_box(Style.box(bg, 16 if small else 26, 0, 0, 5 if selected else 3, Style.LAVANDE if selected else Color(Style.SABLE, 0.9)), r)
	if tex:
		var box := r.grow(-9 if tint == Color.WHITE else -28)
		if cap != "":
			# l'image laisse la place à sa légende
			box = Rect2(box.position + Vector2(10, 0), box.size - Vector2(20, 20)) if tint == Color.WHITE else Rect2(box.position - Vector2(0, 8), box.size)
		draw_texture_rect(tex, box, false, Color(0.05, 0.03, 0.14, 0.22) if shadow else Color(tint, 0.35 if locked or dim else 1.0))
	if count > 1:
		var s := "×%d" % count
		var fs := 22
		var w := Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var br := Rect2(r.end - Vector2(w + 18, 32) if cap == "" else Vector2(r.end.x - w - 18, r.position.y + 4), Vector2(w + 14, 28))      # jamais sur la légende
		draw_style_box(Style.box(Style.NUIT, 14, 0, 0), br)
		draw_string(Style.F_TITRE, br.position + Vector2(7, 21), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	if mark != "":
		draw_circle(r.position + Vector2(17, 17), 15, Style.CORAIL, true, -1, true)
		draw_texture_rect(Style.icon(mark), Rect2(r.position + Vector2(6, 6), Vector2(22, 22)), false, Color.WHITE)
	if cap != "":
		var fs := 18
		var w := Style.F_FORT.get_string_size(Langue.t(cap), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Style.F_FORT, Vector2(size.x * 0.5 - w * 0.5, r.end.y - 9), Langue.t(cap), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Style.NUIT_DOUX)
