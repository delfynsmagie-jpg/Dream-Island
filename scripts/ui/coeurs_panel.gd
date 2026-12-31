class_name CoeursPanel
extends Panneau
## Combien de cœurs pour cette île ? On touche d'un à cinq cœurs, puis on les donne.

signal given(n: int)
signal reported

var who := {}
var count := 0

var _row: Array[Button] = []
var _word: Label
var _go: Bouton
var _flag: Bouton


func _init(w: Dictionary) -> void:
	super("Des cœurs pour %s" % w.ile, Vector2(900, 480))
	who = w
	Langue.keep([w.ile, w.nom])


func _build() -> void:
	for k in 5:
		var b := Button.new()
		b.name = "Coeur%d" % (k + 1)
		b.flat = true
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(120, 120)
		b.draw.connect(func() -> void:
			var on := k < count
			var d := 104.0 if on else 88.0
			b.draw_texture_rect(Style.icon("coeur"), Rect2(Vector2(60 - d * 0.5, 60 - d * 0.5), Vector2(d, d)), false, Style.CORAIL if on else Color("#e6dcef")))
		b.pressed.connect(func() -> void:
			count = k + 1
			Son.play("ui_valider", -8.0, 0.9 + k * 0.08)
			_refresh())
		body.add_child(b)
		_row.append(b)
	_word = Style.label("", 32, Style.NUIT, Style.F_TITRE)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_word)
	_go = Bouton.pill("Donner", Style.MENTHE, "valider", 28)
	_go.name = "Donner"
	_go.pressed.connect(func() -> void:
		if count > 0:
			given.emit(count)
			close())
	body.add_child(_go)
	_flag = Bouton.pill("Signaler cette île", Style.CREME, "bouclier", 19)
	_flag.name = "Signaler"
	_flag.ink = Style.NUIT
	_flag.pressed.connect(_report)
	body.add_child(_flag)
	_refresh()


func _report() -> void:
	var q := Question.new("Signaler cette île ?", "Si quelque chose de méchant ou de grossier est dessiné par terre, dis-le-nous. À plusieurs signalements, l'île quitte le concours.", "Signaler", "Non")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			reported.emit()
			close())
	add_child(q)


func _refresh() -> void:
	_word.text = Expo.AVIS[count - 1] if count > 0 else "Touche les cœurs"
	_go.modulate.a = 1.0 if count > 0 else 0.45
	for b in _row:
		b.queue_redraw()


func _layout() -> void:
	super()
	if _word == null:
		return
	var s := body.size
	var step := minf(140.0, s.x / 5.0)
	for k in 5:
		_row[k].position = Vector2(s.x * 0.5 + (k - 2) * step - 60.0, 14.0)
		_row[k].size = Vector2(120, 120)
	_word.position = Vector2(0, 146)
	_word.size = Vector2(s.x, 44)
	_go.size = _go.custom_minimum_size
	_go.position = Vector2((s.x - _go.size.x) * 0.5, 214)
	_flag.size = _flag.custom_minimum_size
	_flag.position = Vector2((s.x - _flag.size.x) * 0.5, s.y - _flag.size.y)
