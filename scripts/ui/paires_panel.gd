class_name PairesPanel
extends Panneau
## Les paires de l'île : un jeu de mémoire avec les trouvailles du joueur.

const COLS := 6
const ROWS := 4

var cards: Array[PaireCarte] = []
var tries := 0
var found := 0
var over := false

var _open_cards: Array[PaireCarte] = []
var _wait := 0.0
var _info: Label
var _end_box: VBoxContainer
var _grid: Control


func _init() -> void:
	super("Les paires de l'île", Vector2(1120, 690))


func _build() -> void:
	_grid = Control.new()
	_grid.mouse_filter = MOUSE_FILTER_PASS
	body.add_child(_grid)
	_info = Style.title("", 27, Style.LAVANDE)
	_info.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(_info)
	_end_box = VBoxContainer.new()
	_end_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_box.add_theme_constant_override("separation", 14)
	_end_box.visible = false
	body.add_child(_end_box)
	_deal()


func _deal() -> void:
	for c in cards:
		c.queue_free()
	cards.clear()
	_open_cards.clear()
	tries = 0
	found = 0
	over = false
	_end_box.visible = false
	# on joue avec ce que l'on connaît ; sinon avec quelques images de départ
	var pool := Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].type in ["poisson", "insecte", "fossile", "fruit", "legume", "plage", "fleur"] and Progres.known(id))
	for id in ["coquillage_spirale", "coquillage_eventail", "etoile_de_mer", "pomme", "champignon", "branche", "caillou", "noix_coco", "tulipe", "cosmos", "marguerite", "jacinthe", "cerise", "fraise"]:
		if Db.items.has(id) and not pool.has(id):
			pool.append(id)
	pool.shuffle()
	var ids := []
	for id in pool.slice(0, COLS * ROWS / 2):
		ids.append_array([id, id])
	ids.shuffle()
	for id: String in ids:
		var c := PaireCarte.new(id)
		c.pressed.connect(func() -> void: _flip(c))
		_grid.add_child(c)
		cards.append(c)
	_layout()


func _flip(c: PaireCarte) -> void:
	if over or c.up or _open_cards.size() >= 2:
		return
	c.up = true
	Son.play("tic", -6.0, 1.2)
	_open_cards.append(c)
	if _open_cards.size() < 2:
		return
	tries += 1
	if _open_cards[0].id == _open_cards[1].id:
		found += 1
		for x in _open_cards:
			x.done = true
		_open_cards.clear()
		Son.play("prendre", -4.0, 1.0 + found * 0.04)
		if found * 2 >= cards.size():
			_finish()
	else:
		_wait = 0.95


func _finish() -> void:
	over = true
	var r: Dictionary = Jeu.state.records
	var best := int(r.get("paires", 0))
	Jeu.stat("parties")
	for c in _end_box.get_children():
		c.queue_free()
	_end_box.add_child(_mid(Style.title("Toutes les paires en %d coups" % tries, 38)))
	var l := []
	if best == 0 or tries < best:
		r["paires"] = tries
		l.append("Nouveau record !")
	else:
		l.append("Ton record : %d coups" % best)
	for g in Loisirs.pay(clampi(190 - 7 * (tries - cards.size() / 2), 40, 160)):
		l.append(g[1])
	_end_box.add_child(_mid(Style.label(", ".join(PackedStringArray(l)), 26, Style.NUIT_DOUX, Style.F_FORT)))
	var b := Bouton.pill("Une autre partie", Style.MENTHE, "carte", 28)
	b.name = "Encore"
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_deal)
	_end_box.add_child(b)
	Son.play("bravo", -3.0)
	await get_tree().create_timer(0.8).timeout
	if over and is_instance_valid(_end_box):
		_end_box.visible = true


func _mid(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _process(delta: float) -> void:
	super(delta)
	if _info:
		_info.text = "%d coups" % tries if tries != 1 else "1 coup"
		_info.reset_size()
		_info.position = Vector2(card.size.x - _info.size.x - 100, 28)
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			for c in _open_cards:
				c.up = false
			_open_cards.clear()
	if _grid:
		_grid.modulate.a = lerpf(_grid.modulate.a, 0.12 if _end_box.visible else 1.0, 1.0 - exp(-delta * 8.0))


func _layout() -> void:
	super()
	if _grid == null:
		return
	_grid.size = body.size
	var s := Vector2((body.size.x - 10.0 * (COLS - 1)) / COLS, (body.size.y - 10.0 * (ROWS - 1)) / ROWS)
	for k in cards.size():
		cards[k].size = s
		cards[k].custom_minimum_size = s
		cards[k].position = Vector2((k % COLS) * (s.x + 10.0), (k / COLS) * (s.y + 10.0))
	_end_box.size = body.size
