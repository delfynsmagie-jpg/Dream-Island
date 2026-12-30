class_name RespirationUi
extends Control
## Au fond de la mer : la barre de respiration, la profondeur, l'endroit où l'on est, et le bouton pour remonter quand on veut.

signal rise

const LARGE := 430.0
const PLEIN := Color("#5fd8f2")
const PEU := Color("#ff6f7f")

var air := 30.0
var total := 30.0
var depth := 0
var zone := ""
var filling := false                 ## on respire les bulles d'une cheminée

var _t := 0.0
var _shown := 1.0
var _edge: TextureRect
var _up: Bouton


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	_edge = TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	g.colors = PackedColorArray([Color(1, 0.2, 0.3, 0.0), Color(1, 0.2, 0.3, 0.0), Color(1, 0.16, 0.28, 0.85)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 1.0)
	tex.width = 128
	tex.height = 128
	_edge.texture = tex
	_edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_edge.stretch_mode = TextureRect.STRETCH_SCALE
	_edge.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_edge.mouse_filter = MOUSE_FILTER_IGNORE
	_edge.modulate.a = 0.0
	add_child(_edge)
	_up = Bouton.pill("Remonter", Style.CIEL, "haut", 24)
	_up.icon_size = 34.0
	_up.custom_minimum_size = Vector2(_up._fit().x - 10.0, 62)
	_up.pressed.connect(func() -> void: rise.emit())
	add_child(_up)
	resized.connect(_place)
	_place()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _up != null:
		_up.custom_minimum_size = Vector2(_up._fit().x - 10.0, 62)
		_place.call_deferred()


func _place() -> void:
	var m := Style.safe_margins(self)
	_up.size = _up.custom_minimum_size
	_up.position = Vector2((size.x - _up.size.x) * 0.5, m.y + 104.0)


static func clock(s: float) -> String:
	var n := ceili(maxf(s, 0.0))
	return "%d s" % n if n < 60 else "%d min %02d" % [n / 60, n % 60]


func _process(delta: float) -> void:
	_t += delta
	_shown = lerpf(_shown, clampf(air / maxf(total, 1.0), 0.0, 1.0), 1.0 - exp(-delta * 9.0))
	var low := air < Abysses.FAIBLE and not filling
	_edge.modulate.a = move_toward(_edge.modulate.a, (0.34 + 0.30 * sin(_t * 7.5)) * (1.0 - air / Abysses.FAIBLE * 0.5) if low else 0.0, delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var m := Style.safe_margins(self)
	var x := (size.x - LARGE) * 0.5
	var y := m.y + 6.0
	var low := air < Abysses.FAIBLE and not filling
	var puff := 1.0 + (0.05 * sin(_t * 9.0) if low or filling else 0.0)
	draw_style_box(Style.box(Color(Style.NUIT, 0.72), 30, 0, 8), Rect2(x, y, LARGE, 92))
	var o := Vector2(x + 44.0, y + 36.0)
	var tex := Style.icon("bulles")
	var z := 54.0 * puff
	draw_texture_rect(tex, Rect2(o - Vector2(z, z) * 0.5, Vector2(z, z)), false, PEU if low else Color("#d9f8ff"))
	var bar := Rect2(x + 80.0, y + 20.0, LARGE - 80.0 - 122.0, 30.0)
	draw_style_box(Style.box(Color(0.05, 0.10, 0.24, 0.85), 15, 0, 0), bar)
	var w := maxf(24.0, (bar.size.x - 6.0) * _shown)
	var c := PEU if low else (Color("#a8ffe0") if filling else PLEIN)
	draw_style_box(Style.box(c, 12, 0, 0), Rect2(bar.position + Vector2(3, 3), Vector2(w, bar.size.y - 6.0)))
	draw_style_box(Style.box(Color(1, 1, 1, 0.35), 5, 0, 0), Rect2(bar.position + Vector2(12, 7), Vector2(maxf(4.0, w - 20.0), 5.0)))
	draw_string(Style.F_FORT, Vector2(bar.end.x + 12.0, y + 45.0), Langue.t(clock(air)), HORIZONTAL_ALIGNMENT_LEFT, 112, 26, Color("#ffd0d6") if low else Color.WHITE)
	draw_string(Style.F_TEXTE, Vector2(x + 20.0, y + 78.0), "%s  ·  %s" % [Langue.t(zone), Langue.t("%d m de fond" % depth)], HORIZONTAL_ALIGNMENT_CENTER, LARGE - 40.0, 21, Color("#cfeaf6"))
