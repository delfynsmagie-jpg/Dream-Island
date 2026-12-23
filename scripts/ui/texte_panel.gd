class_name TextePanel
extends Panneau
## Un long texte à faire défiler : licences, règles…

var _text := ""
var _sc: ScrollContainer
var _label: Label


func _init(t := "", text := "") -> void:
	super(t, Vector2(1160, 660))
	_text = text


func _build() -> void:
	_sc = Panneau.scroll()
	body.add_child(_sc)
	_label = Style.label(_text, 20, Style.NUIT_DOUX)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.mouse_filter = MOUSE_FILTER_PASS
	_sc.add_child(_label)


func _layout() -> void:
	super()
	if _sc:
		_sc.size = body.size
		_label.custom_minimum_size.x = body.size.x - 20.0
