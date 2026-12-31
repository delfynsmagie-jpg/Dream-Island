class_name Question
extends Panneau
## Petite fenêtre oui / non.

signal answered(ok: bool)

var _text := ""
var _yes := ""
var _no := ""


func _init(t: String, text: String, yes: String, no: String) -> void:
	super(t, Vector2(820, 360))
	_text = text
	_yes = yes
	_no = no


func _build() -> void:
	_x.visible = false
	var l := Style.label(_text, 27, Style.NUIT_DOUX)
	l.name = "Texte"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(l)
	var h := HBoxContainer.new()
	h.name = "Choix"
	h.alignment = BoxContainer.ALIGNMENT_END
	h.add_theme_constant_override("separation", 18)
	var n := Bouton.pill(_no, Color("#e9e2d3"), "", 28)
	n.ink = Style.NUIT
	n.name = "Non"
	n.visible = _no != ""                # une bonne nouvelle n'attend qu'un « Merci »
	n.pressed.connect(func() -> void:
		answered.emit(false)
		close())
	var y := Bouton.pill(_yes, Style.CORAIL, "", 28)
	y.name = "Oui"
	y.sound = "ui_valider"
	y.pressed.connect(func() -> void:
		answered.emit(true)
		close())
	h.add_child(n)
	h.add_child(y)
	body.add_child(h)


func _layout() -> void:
	super()
	if body.has_node("Texte"):
		body.get_node("Texte").size = Vector2(body.size.x, 120)
		var h: HBoxContainer = body.get_node("Choix")
		h.size = Vector2(body.size.x, 80)
		h.position = Vector2(0, body.size.y - 84)
