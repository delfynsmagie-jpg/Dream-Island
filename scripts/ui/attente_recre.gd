class_name AttenteRecre
extends Control
## En haut de l'écran, pendant que l'on attend les autres joueurs : le jeu choisi, qui est là, et « C'est parti ! » pour celui qui a ouvert.

signal leave
signal start
signal invited(sign_: String)        ## on appelle cet ami
signal swapped(id: int)              ## on préfère la partie de cet autre joueur

var _card: PanelContainer
var _name: Label
var _who: Label
var _go: Bouton
var _stop: Bouton
var _list: GridContainer             ## les amis à inviter
var _swap: Bouton
var _swap_to := 0
var _seen := 0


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
	_list = GridContainer.new()
	_list.columns = 2
	_list.add_theme_constant_override("h_separation", 12)
	_list.add_theme_constant_override("v_separation", 8)
	_list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_list.visible = false
	v.add_child(_list)
	_swap = Bouton.pill("Rejoindre", Style.CIEL, "amis", 23)
	_swap.name = "Changer"
	_swap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_swap.visible = false
	_swap.pressed.connect(func() -> void: swapped.emit(_swap_to))
	v.add_child(_swap)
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
	if not mine:
		show_people([], [])
	if mine:
		_who.text = String(room.get("attend", "On attend les autres au kiosque. Tu peux partir quand tu veux : des habitants complètent l'équipe.")) if names.size() < 2 else "Avec toi : %s" % ", ".join(names.slice(1))
	else:
		_who.text = "Tu es inscrit ! %s donne le départ." % (names[0] if names.size() > 0 else "")


func show_people(l: Array, other: Array) -> void:
	## Les amis que l'on peut appeler, et ce qu'ils ont répondu. « other » : [numéro, texte] d'une autre partie ouverte dans la maison.
	if not is_node_ready():
		return
	var mark := hash([l, other])
	if mark == _seen:
		return
	_seen = mark
	_swap.visible = not other.is_empty()
	if not other.is_empty():
		_swap_to = int(other[0])
		_swap.set_text("Rejoindre %s" % other[1])
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_list.visible = not l.is_empty()
	for x: Dictionary in l:
		_list.add_child(_row(x))


func _row(x: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Color("#efe7f7"), 24, 10, 0))
	p.custom_minimum_size = Vector2(388, 72)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var n := Style.label(x.nom, 23, Style.NUIT, Style.F_FORT)
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(n)
	v.add_child(Style.label(Appels.LIEUX.get(x.ou, "en ville"), 18, Style.NUIT_DOUX))
	if x.etat in ["", "non"]:
		var b := Bouton.pill("Inviter", Style.CORAIL if x.ami else Style.LAVANDE, "", 21)
		b.name = "Inviter"
		b.set_meta("signe", x.signe)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func() -> void: invited.emit(x.signe))
		h.add_child(b)
	else:
		var t := Style.label({"invite": "En attente…", "arrive": "En route !", "version": "Jeu à mettre à jour"}.get(x.etat, ""), 20, Color("#2f8a68") if x.etat == "arrive" else Style.NUIT_DOUX, Style.F_FORT)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t)
	return p


func _process(_delta: float) -> void:
	var m := Style.safe_margins(self)
	_card.size = Vector2.ZERO
	_card.position = Vector2((size.x - _card.size.x) * 0.5, m.y + 108.0)
