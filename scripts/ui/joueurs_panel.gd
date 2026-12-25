class_name JoueursPanel
extends Panneau
## Qui est à Belle-Étoile en ce moment, en plus des habitants : les autres joueurs, du même Wi-Fi ou d'ailleurs.

const TALLEST := 640.0

const TALLEST := 640.0

var share: Partage

var _sc: ScrollContainer
var _rows: VBoxContainer
var _note: Label
var _seen := ""


func _init(s: Partage = null) -> void:
	super("Les joueurs en ville", Vector2(1040, TALLEST))
	share = s


func _build() -> void:
	_note = Style.label("", 25, Style.NUIT_DOUX)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_note)
	_sc = Panneau.scroll()
	body.add_child(_sc)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 10)
	_sc.add_child(_rows)
	share.changed.connect(_fill)
	_fill()


func _fill() -> void:
	if _rows == null:
		return
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var here := share.town.others()
	if not Settings.get_v("multi") or not Settings.get_v("ville_multi"):
		_note.text = "Les rencontres en ville sont fermées. Elles se rouvrent dans Réglages, Famille."
	elif here.is_empty() and share.by_web():
		_note.text = "Tu es le seul joueur en ville pour l'instant. Dès qu'un autre arrive, par internet ou par le même Wi-Fi, vous vous voyez : rien à faire, pas de code. Douze joueurs au plus."
	elif here.is_empty() and Recherche.addresses().is_empty():
		_note.text = "Ce téléphone n'est pas sur un Wi-Fi. Avec un Wi-Fi, ou le partage de connexion d'un autre téléphone, les joueurs qui sont en ville se retrouvent ici tout seuls, sans code."
	elif here.is_empty():
		_note.text = "Tu es le seul joueur en ville pour l'instant. Dès qu'un autre arrive par le même Wi-Fi, vous vous voyez : rien à faire, pas de code. Douze joueurs au plus." + (" Un adulte peut aussi ouvrir la ville aux joueurs d'internet, dans Réglages, Famille." if Relais.url() != "" and not Settings.get_v("ville_internet") else "")
	else:
		_note.text = "Vous êtes %d. Touche un prénom pour saluer, offrir ou échanger. Ici, on se parle avec des phrases toutes faites." % (here.size() + 1)
	for id: int in here:
		var f: Dictionary = share.friends[id]
		var a: Ami = f.get("noeud")
		var where := "quelque part en ville"
		if a:
			where = Plaisirs.district(a.pos2()) if a.lieu == "" else String(Db.batiments[a.lieu].nom if Db.batiments.has(a.lieu) else "à l'intérieur")
		var t := Tuile.new(Vector2(300, 100), f.nom, where.left(1).to_upper() + where.substr(1), Style.icon("profil"), [Style.MENTHE, Style.LAVANDE, Style.CIEL, Style.PECHE][id % 4])
		t.set_meta("id", id)
		t.pressed.connect(func() -> void:
			close()
			share.meet.call_deferred(id))
		_rows.add_child(t)
	_layout()


func _layout() -> void:
	super()
	if _rows == null:
		return
	_note.position = Vector2.ZERO
	_note.size = Vector2(body.size.x, 0)
	_note.custom_minimum_size = Vector2(body.size.x, 0)
	var y := Style.F_TEXTE.get_multiline_string_size(_note.text, HORIZONTAL_ALIGNMENT_LEFT, body.size.x, _note.get_theme_font_size("font_size")).y + 14.0
	var tall := 0.0
	for c: Tuile in _rows.get_children():
		c.custom_minimum_size = Vector2(body.size.x - 14.0, maxf(100.0, c.needed(body.size.x - 14.0)))
		tall += c.custom_minimum_size.y + 10.0
	# personne d'autre : la fenêtre se contente de ce qu'elle a à dire
	var fit := minf(TALLEST, body.position.y + 34.0 + y + tall)
	if absf(fit - card_size.y) > 1.0:
		card_size.y = fit
		super()
	_sc.position = Vector2(0, y)
	_sc.size = Vector2(body.size.x, body.size.y - y)
