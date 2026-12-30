class_name InviteRecre
extends Control
## « Zoé lance un cache-cache ! » : une carte au bas de l'écran, avec un bouton pour la rejoindre d'où l'on est. Elle s'en va toute seule.

signal answered(yes: bool)

const RESTE := 18.0                  ## secondes à l'écran

var _card: PanelContainer
var _left := RESTE
var _k := 0.0


func _init(who: String, what: String, icon: String, for_me := false) -> void:
	if for_me:
		_left = RESTE * 2.0
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	modulate.a = 0.0                  # rien à l'écran tant qu'elle n'est pas à sa place
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.97), 34, 20, 8))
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
	var a := Style.title(("%s t'invite !" if for_me else "%s cherche des joueurs") % who, 26)
	v.add_child(a)
	v.add_child(Style.label(what, 22, Style.NUIT_DOUX, Style.F_FORT))
	var no := Bouton.pill("Plus tard", Style.SABLE, "", 23)
	no.name = "PlusTard"
	no.ink = Style.NUIT
	no.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	no.pressed.connect(func() -> void: answered.emit(false))
	h.add_child(no)
	var yes := Bouton.pill("Rejoindre", Style.MENTHE, "amis", 26)
	yes.name = "Rejoindre"
	yes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	yes.pressed.connect(func() -> void: answered.emit(true))
	h.add_child(yes)


func _process(delta: float) -> void:
	_left -= delta
	_k = move_toward(_k, 1.0, delta * 4.0)
	var m := Style.safe_margins(self)
	_card.size = Vector2.ZERO
	_card.position = Vector2((size.x - _card.size.x) * 0.5, size.y - m.w - 14.0 - _card.size.y + (1.0 - smoothstep(0.0, 1.0, _k)) * 60.0)
	modulate.a = _k
	if _left <= 0.0:
		answered.emit(false)
