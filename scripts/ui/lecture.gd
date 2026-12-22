class_name LecturePanel
extends Panneau
## Lettre ou pancarte à lire.

var _text := ""


func _init(t: String, text: String) -> void:
	super(t, Vector2(860, 610))
	_text = text


func _build() -> void:
	var s := Panneau.scroll()
	s.name = "Defilement"
	body.add_child(s)
	var l := Style.label(_text, 28)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", 7)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(l)


func _layout() -> void:
	super()
	if body.has_node("Defilement"):
		var s: ScrollContainer = body.get_node("Defilement")
		s.position = Vector2(12, 0)
		s.size = body.size - Vector2(20, 0)
