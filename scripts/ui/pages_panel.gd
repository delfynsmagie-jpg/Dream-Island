class_name PagesPanel
extends Panneau
## Un livre ouvert, page après page.

var book := {}
var id := ""
var page := 0

var _text: Label
var _sc: ScrollContainer
var _num: Label
var _prev: Bouton
var _next: Bouton


func _init(b := "") -> void:
	id = b
	book = Db.livres[b]
	super(book.titre, Vector2(980, 640))


func _build() -> void:
	_sc = Panneau.scroll()
	body.add_child(_sc)
	_text = Style.label("", 28)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_constant_override("line_spacing", 8)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_text)
	_num = Style.label("", 22, Style.NUIT_DOUX, Style.F_FORT)
	_num.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_num)
	_prev = Bouton.disc("fleche_g", 76, Style.SABLE, Style.NUIT)
	_prev.pressed.connect(func() -> void: _turn(-1))
	body.add_child(_prev)
	_next = Bouton.disc("fleche_d", 76, Style.LAVANDE, Color.WHITE)
	_next.name = "Suite"
	_next.pressed.connect(func() -> void: _turn(1))
	body.add_child(_next)
	_show()


func _show() -> void:
	_text.text = book.pages[page]
	_num.text = "%d / %d" % [page + 1, book.pages.size()]
	_prev.enabled = page > 0
	_next.icon = Style.icon("fleche_d" if page < book.pages.size() - 1 else "valider")
	_next.queue_redraw()
	_sc.scroll_vertical = 0


func _turn(d: int) -> void:
	if page + d >= book.pages.size():
		_end()
		return
	page = clampi(page + d, 0, book.pages.size() - 1)
	Son.play("ui_ouvrir", -12.0, 1.3)
	_show()


func _end() -> void:
	## Dernière page : le livre est lu, sa recette est apprise.
	var l := LivresPanel.read()
	if not l.has(id):
		l.append(id)
		Jeu.stat("livres")
		Jeu.gain(8)
	if book.recette != "" and Jeu.learn(book.recette):
		Son.play("succes", -4.0)
	close()


func _layout() -> void:
	super()
	if _text == null:
		return
	_sc.position = Vector2(20, 4)
	_sc.size = Vector2(body.size.x - 40, body.size.y - 104)
	_prev.position = Vector2(10, body.size.y - 82)
	_next.position = Vector2(body.size.x - 86, body.size.y - 82)
	_num.reset_size()
	_num.position = Vector2((body.size.x - _num.size.x) * 0.5, body.size.y - 58)
