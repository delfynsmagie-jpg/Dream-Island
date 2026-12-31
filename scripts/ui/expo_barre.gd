class_name ExpoBarre
extends Control
## Pendant une visite du concours : en haut de l'écran, chez qui l'on est, le bouton des cœurs, et de quoi rentrer.

signal vote
signal leave

var who := {}
var ready_ := false:
	set(v):
		if v != ready_:
			ready_ = v
			_refresh()

var _hearts: Bouton
var _door: Bouton
var _given := 0


func _init(w: Dictionary) -> void:
	who = w
	_given = int(w.get("vote", 0))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	Langue.keep([who.nom, who.ile])
	_hearts = Bouton.pill("Donner mes cœurs", Style.CORAIL, "coeur", 25)
	_hearts.name = "Coeurs"
	_hearts.pressed.connect(func() -> void: vote.emit())
	add_child(_hearts)
	_door = Bouton.pill("Rentrer", Style.CREME, "maison", 23)
	_door.name = "Rentrer"
	_door.ink = Style.NUIT
	_door.pressed.connect(func() -> void: leave.emit())
	add_child(_door)
	_refresh()
	resized.connect(_layout)
	_layout()


func done(n: int) -> void:
	_given = n
	_refresh()


func _refresh() -> void:
	if _hearts == null:
		return
	_hearts.visible = _given == 0 and not who.get("podium", false)
	_hearts.modulate.a = 1.0 if ready_ else 0.55
	_layout()
	queue_redraw()


func _layout() -> void:
	var m := Style.safe_margins(self).y - 18.0
	_door.size = _door.custom_minimum_size
	_hearts.size = _hearts.custom_minimum_size
	var x := size.x * 0.5
	var w := _door.size.x + (_hearts.size.x + 14.0 if _hearts.visible else 0.0)
	_hearts.position = Vector2(x - w * 0.5, 84.0 + m)
	_door.position = Vector2(x + w * 0.5 - _door.size.x, 84.0 + m)


func _draw() -> void:
	var a := String(who.ile)
	var fs := Style.ts(28)
	var ss := Style.ts(20)
	var sub := Langue.t("L'île de %s") % who.nom if not String(who.ile).contains(String(who.nom)) else Langue.t("Concours des Îles")
	if who.get("podium", false):
		sub = Langue.t("Au podium du concours")
	var wide := maxf(Style.F_TITRE.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, Style.F_FORT.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, ss).x) + 92.0
	var r := Rect2(Vector2((size.x - wide) * 0.5, 10.0), Vector2(wide, 66.0))
	draw_style_box(Style.box(Color(1, 1, 1, 0.94), 28, 0, 7), r)
	draw_texture_rect(Style.icon("ile"), Rect2(r.position + Vector2(16, 13), Vector2(40, 40)), false, Style.LAVANDE)
	draw_string(Style.F_TITRE, r.position + Vector2(68, 34), a, HORIZONTAL_ALIGNMENT_LEFT, wide - 80.0, fs, Style.NUIT)
	draw_string(Style.F_FORT, r.position + Vector2(68, 57), sub, HORIZONTAL_ALIGNMENT_LEFT, wide - 80.0, ss, Style.NUIT_DOUX)
	if _given > 0:
		for k in 5:
			draw_texture_rect(Style.icon("coeur"), Rect2(Vector2(size.x * 0.5 - 102.0 + k * 42.0, 146.0), Vector2(36, 36)), false, Style.CORAIL if k < _given else Color(1, 1, 1, 0.7))
