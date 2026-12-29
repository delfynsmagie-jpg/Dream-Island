class_name AttenteRecre
extends Control
## En haut de l'écran, pendant que l'on attend les autres joueurs : le jeu choisi, qui est là, et « C'est parti ! » pour celui qui a ouvert.

signal leave
signal start

var _card: PanelContainer
var _name: Label
var _who: Label
var _go: Bouton
var _stop: Bouton


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.97), 34, 20, 8))
	add_child(_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_card.add_child(v)
	_name = Style.title("", 28)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_name)
	_who = Style.label("", 23, Style.NUIT_DOUX, Style.F_FORT)
	_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_who.custom_minimum_size = Vector2(560, 0)
	v.add_child(_who)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	_stop = Bouton.pill("Annuler", Style.SABLE, "", 24)
	_stop.ink = Style.NUIT
	_stop.pressed.connect(func() -> void: leave.emit())
	h.add_child(_stop)
	_go = Bouton.pill("C'est parti !", Style.MENTHE, "valider", 26)
	_go.name = "Partir"
	_go.pressed.connect(func() -> void: start.emit())
	h.add_child(_go)


func show_room(room: Dictionary, mine: bool, names: Array) -> void:
	if not is_node_ready():
		await ready
	_name.text = String(room.titre) if room.has("titre") else "%s, %s" % [Recre.JEUX[room.g].nom, String(Recre.DUR[room.r]).to_lower()]
	_go.visible = mine
	if mine:
		_who.text = String(room.get("attend", "On attend les autres au kiosque. Tu peux partir quand tu veux : des habitants complètent l'équipe.")) if names.size() < 2 else "Avec toi : %s" % ", ".join(names.slice(1))
	else:
		_who.text = "Tu es inscrit ! %s donne le départ." % (names[0] if names.size() > 0 else "")


func _process(_delta: float) -> void:
	var m := Style.safe_margins(self)
	_card.size = Vector2.ZERO
	_card.position = Vector2((size.x - _card.size.x) * 0.5, m.y + 108.0)
