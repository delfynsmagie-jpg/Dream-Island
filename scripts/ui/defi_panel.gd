class_name DefiPanel
extends Panneau
## Choisir son défi : une carte par jeu, la difficulté quand elle compte, seul ou avec les joueurs de la ville.

signal chosen(k: int, rank: int, how: String)

var cards: Array = []                ## [[nom, texte, icône, couleur, petite ligne], …]
var ranks: Array = []                ## noms des difficultés ; vide : pas de choix
var pick := 0
var rank := 1
var solo := "Jouer"
var many := ""                       ## « Jouer à plusieurs », « Rejoindre Zoé » ; vide : pas possible
var shut: Array = []                 ## cartes que l'on montre sans pouvoir les choisir
var why := ""                        ## ce qui s'écrit à la place quand ce n'est pas possible

var _tiles: Array[Tuile] = []
var _pills: Array[Bouton] = []
var _go: Bouton
var _with: Bouton
var _note: Label


func _init(title := "", list := [], ranks_ := []) -> void:
	super(title, Vector2(1180, 560))
	cards = list
	ranks = ranks_


func _build() -> void:
	for k in cards.size():
		var c: Array = cards[k]
		var t := Tuile.new(Vector2(500, 128), c[0], c[1], Style.icon(c[2]), c[3])
		t.name = "Defi%d" % k
		t.wide = cards.size() < 3            # à trois, l'image et le nom ; la règle du jeu choisi s'écrit dessous
		t.pressed.connect(func() -> void:
			pick = k
			Son.ui()
			_show())
		body.add_child(t)
		_tiles.append(t)
	for k in ranks.size():
		var b := Bouton.pill(ranks[k], Style.LAVANDE, "", 25)
		b.name = "Rang%d" % k
		b.pressed.connect(func() -> void:
			rank = k
			_show())
		body.add_child(b)
		_pills.append(b)
	_note = Style.label("", 23, Style.NUIT_DOUX, Style.F_FORT)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_note)
	_go = Bouton.pill(solo, Style.MENTHE, "valider", 30)
	_go.name = "Jouer"
	_go.pressed.connect(func() -> void: _choose("seul"))
	body.add_child(_go)
	_with = Bouton.pill(many if many != "" else "Jouer à plusieurs", Style.CIEL, "amis", 28)
	_with.name = "Ensemble"
	_with.visible = many != ""
	_with.pressed.connect(func() -> void: _choose("rejoindre" if many.begins_with("Rejoindre") else "ouvrir"))
	body.add_child(_with)
	_show()


func together(text: String, reason: String) -> void:
	## Jouer à plusieurs devient possible (ou ne l'est plus) pendant que le panneau est ouvert.
	if text == many and reason == why:
		return
	many = text
	why = reason
	if _with == null:
		return
	_with.visible = many != ""
	if many != "":
		_with.set_text(many)
	_show()
	_layout()


func _choose(how: String) -> void:
	if pick in shut:
		return
	chosen.emit(pick, rank, how)
	close()


func _show() -> void:
	for k in _tiles.size():
		_tiles[k].selected = k == pick
		_tiles[k].mark = "valider" if k == pick else ""
		_tiles[k].queue_redraw()
	for k in _pills.size():
		_pills[k].color = Style.LAVANDE if k == rank else Style.SABLE
		_pills[k].ink = Color.WHITE if k == rank else Style.NUIT
		_pills[k].queue_redraw()
	var c: Array = cards[pick]
	var lines := PackedStringArray()
	for x: String in [String(c[1]) if cards.size() > 2 else "", String(c[4]) if c.size() > 4 else "", why]:
		if x != "":
			lines.append(x)
	_note.text = "\n".join(lines)
	for b: Bouton in [_go, _with]:
		b.enabled = pick not in shut


func _layout() -> void:
	super()
	if _go == null:
		return
	var w := body.size.x
	var n := _tiles.size()
	var y := 6.0
	var gap := 18.0
	var cw := (w - gap * (n - 1)) / n if n > 1 else minf(w, 760.0)
	var tall := 128.0 if n < 3 else 166.0
	for t in _tiles:
		if t.wide:
			tall = maxf(tall, t.needed(cw))
	for k in n:
		_tiles[k].custom_minimum_size = Vector2(cw, tall)
		_tiles[k].size = Vector2(cw, tall)
		_tiles[k].position = Vector2(k * (cw + gap) if n > 1 else (w - cw) * 0.5, y)
	y += tall + 22.0
	var all := 0.0
	for b in _pills:
		b.size = b.custom_minimum_size
		all += b.size.x + 14.0
	var x := (w - all + 14.0) * 0.5
	for b in _pills:
		b.position = Vector2(x, y)
		x += b.size.x + 14.0
	if not _pills.is_empty():
		y += _pills[0].size.y + 16.0
	_go.size = _go.custom_minimum_size
	var bw := _go.size.x
	if _with.visible:
		_with.size = _with.custom_minimum_size
		bw += _with.size.x + 20.0
	_go.position = Vector2((w - bw) * 0.5, body.size.y - _go.size.y - 4.0)
	if _with.visible:
		_with.position = Vector2(_go.position.x + _go.size.x + 20.0, _go.position.y)
	_note.position = Vector2(20, y)
	_note.size = Vector2(w - 40, maxf(30.0, _go.position.y - y - 10.0))
