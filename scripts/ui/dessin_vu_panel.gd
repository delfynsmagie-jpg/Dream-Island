class_name DessinVuPanel
extends Panneau
## Le dessin d'un ami, vu de près. On peut en garder une copie dans son carnet, s'il y reste une page.

var code := ""

var _pic: ColorRect
var _ok: Bouton
var _say: Label


func _init(c: String, title_ := "Un dessin") -> void:
	code = c
	super(title_, Vector2(820, 640))


func _build() -> void:
	_pic = Motifs.picture(code, 0.0)
	body.add_child(_pic)
	_say = Style.label("", 21, Style.NUIT_DOUX)
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_say)
	_ok = Bouton.pill("Garder une copie", Style.CORAIL, "copier", 27)
	_ok.pressed.connect(func() -> void:
		if Motifs.all().any(func(m: Dictionary) -> bool: return m.d == code):
			_say.text = "Tu l'as déjà dans ton carnet."
		elif Motifs.keep(-1, Motifs.free_name(), code) < 0:
			Son.play("refus", -8.0)
			_say.text = "Ton carnet est plein. Efface un dessin pour lui faire une place."
		else:
			Son.play("ui_valider", -4.0)
			_say.text = "Il est dans ton carnet à dessin."
			_ok.visible = false)
	body.add_child(_ok)


func _layout() -> void:
	super()
	if _pic == null:
		return
	var h := body.size.y
	var p := minf(h - 142.0, body.size.x)
	_pic.size = Vector2(p, p)
	_pic.position = Vector2((body.size.x - p) * 0.5, 0)
	_say.position = Vector2(0, p + 4)
	_say.size = Vector2(body.size.x, 56)
	_ok.size = _ok.custom_minimum_size
	_ok.position = Vector2((body.size.x - _ok.size.x) * 0.5, h - _ok.size.y - 2)
