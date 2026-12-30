class_name ScenePanel
extends Panneau
## Avant de monter sur scène : le morceau, l'instrument, la difficulté.

signal ready_to_play(song: String, part: String, hard: int, wait: bool)

const DUR := ["Facile", "Normal", "Difficile"]
const COULEURS := {"batterie": Color("#ff9b7d"), "basse": Color("#6fa8f0"), "guitare": Color("#ff8fb1"), "clavier": Color("#8f7be0"), "flute": Color("#5cbf9a")}

var band: Groupe
var song := "petit_nuage"
var part := "guitare"
var hard := 1

var _songs: VBoxContainer
var _parts: Control
var _hards: Control
var _who: Label
var _go: Bouton
var _wait: Bouton


func _init(b: Groupe = null) -> void:
	super("La Scène des Étoiles", Vector2(1180, 660))
	band = b


func _build() -> void:
	var last: Dictionary = Groupe.mine()
	song = last.get("morceau", song)
	hard = clampi(int(last.get("dur", 1)), 1, 3)
	part = last.get("instrument", part)
	var led := band.leader()
	if not led.is_empty():
		song = led.song
	if part in band.taken():
		part = Musicien.PISTES.filter(func(p: String) -> bool: return p not in band.taken()).front()
	_songs = VBoxContainer.new()
	_songs.name = "Morceaux"
	_songs.add_theme_constant_override("separation", 10)
	body.add_child(_songs)
	for s: Dictionary in Concert.songs():
		var t := Tuile.new(Vector2(470, 118), s.nom, s.dit, Style.icon("note"), {"petit_nuage": Style.CIEL, "danse_lampions": Style.PECHE, "minuit": Style.LAVANDE}[s.id])
		t.set_meta("id", s.id)
		t.on = led.is_empty() or led.song == s.id
		t.pressed.connect(func() -> void:
			if not t.on:
				Son.play("refus", -8.0)
				return
			song = s.id
			_refresh())
		_songs.add_child(t)
	_parts = Control.new()
	_parts.name = "Instruments"
	body.add_child(_parts)
	for p: String in Musicien.PISTES:
		var c := Case.new(Vector2(112, 128))
		c.name = p
		c.set_meta("id", p)
		c.pressed.connect(func() -> void:
			if p in band.taken():
				Son.play("refus", -8.0)
				return
			part = p
			_refresh())
		c.extra = _draw_part.bind(c, p)
		_parts.add_child(c)
	_who = Style.label("", 23, Style.NUIT_DOUX, Style.F_FORT)
	_who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_who.mouse_filter = MOUSE_FILTER_IGNORE
	body.add_child(_who)
	_hards = Control.new()
	_hards.name = "Niveaux"
	body.add_child(_hards)
	for k in 3:
		var b := Bouton.pill(DUR[k], Style.SABLE, "", 24)
		b.name = DUR[k]
		b.pressed.connect(func() -> void:
			hard = k + 1
			_refresh())
		_hards.add_child(b)
	_go = Bouton.pill("Jouer", Style.MENTHE, "note", 30)
	_go.name = "Jouer"
	_go.pressed.connect(_play.bind(false))
	body.add_child(_go)
	if band.with_friends() or not led.is_empty():
		_wait = Bouton.pill("Attendre mes amis" if led.is_empty() else "Rejoindre %s" % led.nom, Style.CIEL, "amis", 26)
		_wait.name = "Attendre"
		_wait.pressed.connect(_play.bind(true))
		body.add_child(_wait)
		_go.visible = led.is_empty()
	_refresh()


func _play(wait: bool) -> void:
	set_meta("part", true)
	ready_to_play.emit(song, part, hard, wait)
	close()


func _draw_part(c: Case, p: String) -> void:
	## Le nom dessous, et les étoiles déjà gagnées avec cet instrument sur ce morceau.
	var gone := p in band.taken()
	var z := c.size.x - 30.0
	var o := (c.size - Vector2(z, z)) * 0.5
	c.draw_style_box(Style.box(COULEURS[p], 20, 0, 0), Rect2(o, Vector2(z, z)))
	c.draw_texture_rect(Style.icon(p), Rect2(o + Vector2(z, z) * 0.12, Vector2(z, z) * 0.76), false, Color.WHITE)
	var fs := Style.ts(21)
	var w := Style.F_TITRE.get_string_size(Langue.t(Musicien.NOMS[p]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	c.draw_string(Style.F_TITRE, Vector2((c.size.x - w) * 0.5, c.size.y + 24), Langue.t(Musicien.NOMS[p]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Style.NUIT, 0.4 if gone else 1.0))
	var n := Groupe.stars(song, p)
	for k in 3:
		c.draw_texture_rect(Style.icon("etoile"), Rect2(c.size.x * 0.5 - 39 + k * 27, c.size.y + 34, 24, 24), false, Color("#ffc53d") if k < n else Color(Style.NUIT, 0.16))


func _refresh() -> void:
	for t: Tuile in _songs.get_children():
		t.selected = t.get_meta("id") == song
		t.queue_redraw()
	for c: Case in _parts.get_children():
		c.selected = c.get_meta("id") == part
		c.modulate.a = 0.45 if c.get_meta("id") in band.taken() else 1.0
		c.queue_redraw()
	for k in 3:
		var b: Bouton = _hards.get_child(k)
		b.color = Style.CORAIL if hard == k + 1 else Style.SABLE
		b.ink = Color.WHITE if hard == k + 1 else Style.NUIT
		b.queue_redraw()
	_who.text = band.lineup(part)


func _layout() -> void:
	super()
	if _songs == null or _hards == null or _go == null:
		return
	var left := body.size.x * 0.44
	_songs.size = Vector2(left, 0)
	for t: Tuile in _songs.get_children():
		t.custom_minimum_size = Vector2(left, maxf(118.0, t.needed(left)))
	var x := left + 28.0
	var w := body.size.x - x
	_parts.position = Vector2(x, 0)
	var step := w / 5.0
	for k in 5:
		var c: Case = _parts.get_child(k)
		c.size = Vector2(minf(step - 10.0, 112.0), 112)
		c.position = Vector2(step * k + (step - c.size.x) * 0.5, 0)
	_who.position = Vector2(x + 4, 188)
	_who.size = Vector2(w - 8, 0)
	_hards.position = Vector2(x, body.size.y - 176)
	var at := 0.0
	for b: Bouton in _hards.get_children():
		b.size = Vector2((w - 20.0) / 3.0, 66)
		b.position = Vector2(at, 0)
		at += b.size.x + 10.0
	_go.size = _go.custom_minimum_size
	_go.position = Vector2(body.size.x - _go.size.x, body.size.y - _go.size.y)
	if _wait:
		_wait.size = _wait.custom_minimum_size
		_wait.position = Vector2(x if _go.visible else body.size.x - _wait.size.x, body.size.y - _wait.size.y)
