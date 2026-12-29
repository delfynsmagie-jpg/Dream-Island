class_name NeufPanel
extends Panneau
## « Quoi de neuf ? » : une seule fois après chaque mise à jour, sur l'écran titre. À quoi l'on joue, où c'est, et dès quel niveau.
## Le texte est dans data/neuf.json, à reprendre à chaque version.

static var muted := false            ## les essais ouvrent l'écran titre des centaines de fois

var _list: VBoxContainer
var _sc: ScrollContainer
var _ok: Bouton
var _rows: Array[Control] = []


static func news() -> Dictionary:
	return Db.read_json("res://data/neuf.json")


static func due() -> bool:
	## À montrer ? Oui si l'on jouait déjà avant cette version. Quelqu'un qui arrive aujourd'hui n'a rien manqué.
	var v: String = news().get("version", "")
	if muted or v == "" or Settings.get_v("neuf_lu") == v:
		return false
	if not Jeu.has_save and not Jeu.other_saves():
		Settings.set_v("neuf_lu", v)
		return false
	return true


func _init() -> void:
	super("Quoi de neuf ?", Vector2(1120, 664))


func _build() -> void:
	_sc = ScrollContainer.new()
	_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_list)
	for l: Array in news().get("lignes", []):
		_list.add_child(_row(l))
	_ok = Bouton.pill("C'est parti !", Style.MENTHE, "valider", 30)
	_ok.name = "Lu"
	_ok.sound = "ui_valider"
	_ok.pressed.connect(close)
	body.add_child(_ok)
	closed.connect(func() -> void: Settings.set_v("neuf_lu", news().version))


func _row(l: Array) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	h.mouse_filter = MOUSE_FILTER_PASS
	var pad := PanelContainer.new()
	pad.add_theme_stylebox_override("panel", Style.box(Color(String(l[3])), 26, 13, 13))
	pad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pad.mouse_filter = MOUSE_FILTER_PASS
	var t := TextureRect.new()
	t.texture = Style.icon(l[0])
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(50, 50)
	t.mouse_filter = MOUSE_FILTER_IGNORE
	pad.add_child(t)
	h.add_child(pad)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = MOUSE_FILTER_PASS
	h.add_child(v)
	for k in 2:
		var x := Style.title(l[1], 28) if k == 0 else Style.label(l[2], 23, Style.NUIT_DOUX, Style.F_FORT)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		x.mouse_filter = MOUSE_FILTER_PASS
		v.add_child(x)
	return h


func _layout() -> void:
	super()
	if _ok:
		_ok.size = _ok.custom_minimum_size
		_ok.position = Vector2((body.size.x - _ok.size.x) * 0.5, body.size.y - _ok.size.y + 6.0)
		_sc.size = Vector2(body.size.x, _ok.position.y - 14.0)
