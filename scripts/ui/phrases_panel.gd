class_name PhrasesPanel
extends Panneau
## Parler à ses amis : des phrases toutes faites, ou un court message passé au filtre.

var share: Partage

var _grid: GridContainer
var _write: Bouton


func _init(s: Partage = null) -> void:
	super("Dire quelque chose", Vector2(1160, 600))
	share = s


func _build() -> void:
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	body.add_child(_grid)
	var town := share.town.on
	for k: int in (Partage.EN_VILLE if town else range(16)):
		var b := Bouton.pill(Partage.PHRASES[k], [Style.LAVANDE, Style.CORAIL, Style.MENTHE, Style.CIEL][(k + k / 4) % 4], "", 24)
		b.set_meta("phrase", k)
		b.pressed.connect(func() -> void:
			close()
			share.say(k))
		_grid.add_child(b)
	_write = Bouton.pill("Écrire un message", Style.CREME, "message", 26)
	_write.visible = Settings.get_v("ecrire") and not town
	_write.ink = Style.NUIT
	_write.pressed.connect(_open_write)
	body.add_child(_write)


func _open_write() -> void:
	var p := SaisiePanel.new("Message", "", "Tu viens voir ?", Protocole.PHRASE_MAX, "Pas de nom de famille, d'adresse ni de numéro.")
	p.check = Filtre.refuse
	p.written.connect(func(t: String) -> void:
		if t != "":
			share.say(-1, t)
		close())
	add_child(p)


func _layout() -> void:
	super()
	if _grid == null:
		return
	var w := (body.size.x - 36.0) / 4.0
	for b: Bouton in _grid.get_children():
		b.custom_minimum_size = Vector2(w, 82)
	_write.size = _write.custom_minimum_size
	_write.position = Vector2((body.size.x - _write.size.x) * 0.5, body.size.y - _write.size.y)
