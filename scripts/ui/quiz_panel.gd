class_name QuizPanel
extends Panneau
## Les questions d'un habitant difficile : trois séries de cinq. On touche une réponse, la bonne s'allume, et un mot l'explique. On peut
## fermer au milieu : la série attend là où l'on s'est arrêté.

signal over(how: String)             ## « rate », « passe » (une série de plus) ou « gagne » (les trois)

const VERT := Color("#5fbf84")
const ROUGE := Color("#e0645a")

var who := ""
var intro := ""                      ## ce qu'il dit avant la première question
var course: Dictionary               ## la série en cours : {s, l [[question, ordre]], n, e}

var _dots: Control
var _q: Label
var _word: Label
var _answers: Array[Bouton] = []
var _next: Bouton
var _face: TextureRect
var _step := "question"              ## question, reponse, bilan
var _marks: Array = []
var _end := ""                       ## comment la série s'est finie, dès que c'est joué


func _init(w: String, hello := "") -> void:
	who = w
	intro = hello
	course = Ermites.course(w)
	super(_heading(), Vector2(1080, 640))


func _heading() -> String:
	return "Série %d sur 3 : %s" % [int(course.s) + 1, Ermites.sheet(who).manches[int(course.s)][0]]


func _build() -> void:
	_face = TextureRect.new()
	_face.texture = CourrierPanel.face(who)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_face)
	_dots = Control.new()
	_dots.mouse_filter = MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	body.add_child(_dots)
	_q = Style.label("", 31, Style.NUIT, Style.F_FORT)
	_q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_q.size = Vector2(860, 100)          # sa largeur d'abord : sinon la première phrase se plie mot par mot, et sort de la page
	body.add_child(_q)
	_word = Style.label("", 24, Style.NUIT_DOUX)
	_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.add_child(_word)
	for k in 3:
		var b := Bouton.pill("", Color("#efe7d8"), "", 28)
		b.name = "Reponse%d" % k
		b.ink = Style.NUIT
		b.sound = ""
		b.silent = true
		b.pressed.connect(_answer.bind(k))
		body.add_child(b)
		_answers.append(b)
	_next = Bouton.pill("Suivante", Style.CORAIL, "", 28)
	_next.name = "Suivante"
	_next.pressed.connect(_go_on)
	body.add_child(_next)
	_marks = (course.get("m", []) as Array).duplicate()
	if intro == "":
		_show()
		return
	_step = "bilan"
	_end = "debut"
	_q.text = intro
	_next.set_text("C'est parti !")
	for b in _answers:
		b.visible = false
	_layout.call_deferred()


func _show() -> void:
	_step = "question"
	var x := Ermites.question(who, course)
	_q.text = x.q
	_word.text = ""
	_next.visible = false
	for k in 3:
		_answers[k].set_text(x.r[k])
		_answers[k].color = Color("#efe7d8")
		_answers[k].ink = Style.NUIT
		_answers[k].visible = true
		_answers[k].enabled = true
	heading = _heading()
	card.queue_redraw()
	_dots.queue_redraw()
	_layout()


func _answer(k: int) -> void:
	if _step != "question":
		return
	_step = "reponse"
	var x := Ermites.question(who, course)
	var ok: bool = k == int(x.bon)
	Son.play("succes" if ok else "rate", -5.0)
	Settings.vibrate(12 if ok else 30)
	for j in 3:
		var b := _answers[j]
		if j == int(x.bon):
			b.color = VERT
			b.ink = Color.WHITE
		elif j == k:
			b.color = ROUGE
			b.ink = Color.WHITE
		b.queue_redraw()
	_word.text = x.mot
	_marks.append(ok)
	Ermites.note(who, course, ok)
	# le résultat compte tout de suite, même si l'on ferme avant de le lire
	if int(course.e) > Ermites.ERREURS:
		_end = "rate"
		Ermites.lost(who)
	elif int(course.n) >= Ermites.PAR_SERIE:
		Ermites.won(who)
		_end = "gagne" if Ermites.passed(who) else "passe"
	_next.set_text("Suivante" if _end == "" else "Voir le résultat")
	_next.visible = true
	_dots.queue_redraw()
	_layout()


func _go_on() -> void:
	if _step == "bilan":
		if _end not in ["passe", "debut"]:
			close()
			return
		_marks = _marks if _end == "debut" else []
		_end = ""
		course = Ermites.course(who)     # la série suivante
		_show()
	elif _end != "":
		_verdict(_end)
	else:
		_show()


func _verdict(how: String) -> void:
	_step = "bilan"
	var f := Ermites.sheet(who)
	for b in _answers:
		b.visible = false
	match how:
		"rate":
			_q.text = String(f.rate).replace("{temps}", Clock.after())
			_word.text = f.conseil if int(course.s) == 2 else ""
			_next.set_text("D'accord")
			Son.play("refus", -4.0)
		"passe":
			_q.text = f.passe[clampi(Ermites.done(who) - 1, 0, 1)]
			_word.text = ""
			_next.set_text("Continuer")
			Son.play("quete", -3.0)
		_:
			_q.text = f.gagne
			_word.text = ""
			_next.set_text("Alors, tu viens ?")
			set_meta("gagne", true)
			Son.play("bravo", -3.0)
	_next.visible = true
	_dots.queue_redraw()
	_layout()
	over.emit(how)


func _layout() -> void:
	super()
	if _q == null:
		return
	var w := body.size.x
	var f := 104.0
	_face.position = Vector2(-22, -26)
	_face.size = Vector2(f + 42.0, f + 42.0)
	_dots.position = Vector2(w - 250.0, -58.0)
	_dots.size = Vector2(170, 30)
	var bilan := _step == "bilan"
	_q.position = Vector2(f + 18.0, -4.0)
	_q.size = Vector2(w - f - 24.0, 112.0 if not bilan else body.size.y - 170.0)
	var h := 76.0
	var top := 124.0
	for k in 3:
		_answers[k].size = Vector2(w, h)
		_answers[k].custom_minimum_size = Vector2(w, h)
		_answers[k].position = Vector2(0, top + k * (h + 12.0))
	var y := top + 3 * (h + 12.0) + 6.0
	_word.position = Vector2(6, y if not bilan else body.size.y - 160.0)
	_word.size = Vector2(w - 330.0, 84.0)
	_next.custom_minimum_size = Vector2(300, 78)
	_next.size = Vector2(300, 78)
	_next.position = Vector2(w - 300.0, body.size.y - 80.0)
	_word.position.y = body.size.y - 84.0 if not bilan else _word.position.y


func _draw_dots() -> void:
	for k in Ermites.PAR_SERIE:
		var c := Vector2(14.0 + k * 34.0, 15.0)
		var col := Color("#d9cfbd")
		if k < _marks.size():
			col = VERT if _marks[k] else ROUGE
		_dots.draw_circle(c, 11.0, col)
		if k == _marks.size() and _step == "question":
			_dots.draw_arc(c, 14.0, 0, TAU, 24, Style.NUIT, 2.5, true)
