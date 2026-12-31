class_name RespirationUi
extends Control
## Au fond de la mer : la barre de respiration, la profondeur, l'endroit où l'on est, et le bouton pour remonter quand on veut.

signal rise

const LARGE := 430.0
const SERRE := 372.0                 ## en dessous, les nombres ne tiendraient plus : la barre passe sous les boutons du haut
const PLEIN := Color("#5fd8f2")
const PEU := Color("#ff6f7f")

var air := 30.0
var total := 30.0
var depth := 0
var zone := ""
var filling := false                 ## on respire les bulles d'une cheminée
var band := Vector2.ZERO             ## la place libre entre les jauges et les boutons du haut (Hud.free_band)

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
	_edge.z_index = -1                   # le bord rouge reste derrière les boutons du jeu
	add_child(_edge)
	_up = Bouton.pill("Remonter", Style.CIEL, "monter", 24)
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
	var r := frame()
	_up.size = _up.custom_minimum_size
	_up.position = Vector2(r.get_center().x - _up.size.x * 0.5, r.end.y + 6.0)


func frame() -> Rect2:
	## Où se tient la barre : au milieu de la place libre en haut, ou juste en dessous sur un petit écran.
	var m := Style.safe_margins(self)
	var free := band.y - band.x - 28.0
	if free >= SERRE:
		var w := minf(LARGE, free)
		return Rect2((band.x + band.y - w) * 0.5, m.y + 4.0, w, 92.0)
	return Rect2((size.x - LARGE) * 0.5, m.y + (4.0 if band == Vector2.ZERO else 92.0), LARGE, 92.0)


func set_band(b: Vector2) -> void:
	if b.is_equal_approx(band):
		return
	band = b
	_place()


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
	var r := frame()
	var x := r.position.x
	var y := r.position.y
	var low := air < Abysses.FAIBLE and not filling
	var puff := 1.0 + (0.05 * sin(_t * 9.0) if low or filling else 0.0)
	draw_style_box(Style.box(Color(Style.NUIT, 0.72), 30, 0, 8), r)
	var o := Vector2(x + 42.0, y + 36.0)
	var tex := Style.icon("bulles")
	var z := 54.0 * puff
	draw_texture_rect(tex, Rect2(o - Vector2(z, z) * 0.5, Vector2(z, z)), false, PEU if low else Color("#d9f8ff"))
	var say := Langue.t(clock(air))
	var room := 122.0 if total >= 60.0 else 84.0                       # « 6 min 58 » prend plus de place que « 28 s »
	var wide := _fit(Style.F_FORT, say, 26, room - 8.0)
	var bar := Rect2(x + 76.0, y + 20.0, r.size.x - 76.0 - room - 22.0, 30.0)
	draw_style_box(Style.box(Color(0.05, 0.10, 0.24, 0.85), 15, 0, 0), bar)
	var w := maxf(24.0, (bar.size.x - 6.0) * _shown)
	var c := PEU if low else (Color("#a8ffe0") if filling else PLEIN)
	draw_style_box(Style.box(c, 12, 0, 0), Rect2(bar.position + Vector2(3, 3), Vector2(w, bar.size.y - 6.0)))
	draw_style_box(Style.box(Color(1, 1, 1, 0.35), 5, 0, 0), Rect2(bar.position + Vector2(12, 7), Vector2(maxf(4.0, w - 20.0), 5.0)))
	draw_string(Style.F_FORT, Vector2(bar.end.x + 10.0, y + 45.0), say, HORIZONTAL_ALIGNMENT_LEFT, room, wide, Color("#ffd0d6") if low else Color.WHITE)
	var there := "%s  ·  %s" % [Langue.t(zone), Langue.t("%d m de fond" % depth)]
	draw_string(Style.F_TEXTE, Vector2(x + 16.0, y + 78.0), there, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 32.0, _fit(Style.F_TEXTE, there, 21, r.size.x - 34.0), Color("#cfeaf6"))


static func _fit(f: Font, t: String, px: int, room: float) -> int:
	## La plus grande taille qui tient dans cette largeur : un même texte est plus long dans une autre langue.
	while px > 14 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	return px
