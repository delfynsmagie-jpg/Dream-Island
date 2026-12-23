class_name SaisiePanel
extends Panneau
## Petite fenêtre pour écrire : pancarte, nom de l'île, code d'ami…

signal written(text: String)

var _field: LineEdit
var _hint := ""
var _start := ""
var _max := 60
var _help := ""
var _note: Label
var check := Callable()              ## vérification facultative : renvoie « » ou la raison du refus
var digits := false                  ## clavier à chiffres
var masked := false                  ## ce qu'on tape reste caché


func _init(title_text: String, value := "", placeholder := "", longest := 60, help := "") -> void:
	super(title_text, Vector2(900, 380))
	_start = value
	_hint = placeholder
	_max = longest
	_help = help


func _build() -> void:
	_field = LineEdit.new()
	_field.text = _start
	_field.placeholder_text = _hint
	_field.max_length = _max
	_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_field.caret_blink = true
	if digits:
		_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_field.secret = masked
	body.add_child(_field)
	_note = Style.label(_help, 22, Style.NUIT_DOUX)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_note)
	var ok := Bouton.pill("Valider", Style.MENTHE, "valider", 30)
	ok.name = "Ok"
	ok.silent = true
	ok.pressed.connect(_send)
	body.add_child(ok)
	_field.text_submitted.connect(func(_t: String) -> void: _send())


func _send() -> void:
	var t := _field.text.strip_edges()
	var why: String = check.call(t) if check.is_valid() else ""
	if why != "":
		Son.play("refus", -6.0)
		_note.text = why
		_note.add_theme_color_override("font_color", Color("#d65a4e"))
		return
	Son.ui()
	DisplayServer.virtual_keyboard_hide()
	written.emit(t)
	close()


func _layout() -> void:
	super()
	if _field == null:
		return
	# le clavier d'Android occupe la moitié basse : la fenêtre reste en haut
	card.position.y = minf(card.position.y, 40.0)
	_field.position = Vector2(20, 10)
	_field.size = Vector2(body.size.x - 40, 76)
	_note.position = Vector2(20, 98)
	_note.size = Vector2(body.size.x - 40, 60)
	var ok: Bouton = body.get_node("Ok")
	ok.size = ok.custom_minimum_size
	ok.position = Vector2((body.size.x - ok.size.x) * 0.5, body.size.y - 74)
