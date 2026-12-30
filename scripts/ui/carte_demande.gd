class_name CarteDemande
extends Control
## Une question posée par un autre joueur : une carte au bas de l'écran, deux boutons, et elle s'en va toute seule. Le jeu continue derrière.

signal answered(yes: bool)

var _card: PanelContainer
var _left := 36.0
var _k := 0.0


func _init(title: String, text: String, icon: String, yes_text := "D'accord", no_text := "Plus tard") -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	modulate.a = 0.0                  # rien à l'écran tant qu'elle n'est pas à sa place
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.98), 34, 20, 8))
	add_child(_card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	_card.add_child(h)
	var t := TextureRect.new()
	t.texture = Style.icon(icon)
	t.modulate = Style.CORAIL
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(60, 60)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(t)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	v.add_child(Style.title(title, 27))
	v.add_child(Style.label(text, 21, Style.NUIT_DOUX, Style.F_FORT))
	var no := Bouton.pill(no_text, Style.SABLE, "", 23)
	no.name = "PlusTard"
	no.ink = Style.NUIT
	no.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	no.pressed.connect(func() -> void: answered.emit(false))
	h.add_child(no)
	var yes := Bouton.pill(yes_text, Style.MENTHE, "valider", 26)
	yes.name = "Oui"
	yes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	yes.pressed.connect(func() -> void: answered.emit(true))
	h.add_child(yes)


func _process(delta: float) -> void:
	_left -= delta
	_k = move_toward(_k, 1.0, delta * 4.0)
	var m := Style.safe_margins(self)
	_card.size = Vector2.ZERO
	var k := minf(1.0, (size.x - m.x - m.z - 24.0) / maxf(_card.size.x, 1.0))
	_card.scale = Vector2.ONE * k
	_card.position = Vector2((size.x - _card.size.x * k) * 0.5, size.y - m.w - 14.0 - _card.size.y * k + (1.0 - smoothstep(0.0, 1.0, _k)) * 60.0)
	modulate.a = _k
	if _left <= 0.0:
		_left = 1.0e9
		answered.emit(false)
