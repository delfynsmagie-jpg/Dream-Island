class_name CorpsPanel
extends Panneau
## « Ton personnage est… » : demandé une seule fois à ceux qui jouaient déjà avant que l'on puisse choisir un homme ou une femme.

signal chosen(corps: String)


func _init() -> void:
	super("Ton personnage est…", Vector2(860, 590))


func _build() -> void:
	var all := VBoxContainer.new()
	all.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	all.add_theme_constant_override("separation", 12)
	body.add_child(all)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 46)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.add_child(h)
	for c: String in Avatar.CORPS:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		var side := 290.0 if Style.ts(100) <= 105 else 222.0      # en grande taille de texte, les images laissent la place aux mots
		var card_ := Case.new(Vector2(side, side))
		card_.tex = load("res://assets/icons/tenue/corps_%s.png" % c)
		card_.pressed.connect(_pick.bind(c))
		v.add_child(card_)
		var b := Bouton.pill({"h": "Un homme", "f": "Une femme"}[c], Style.MENTHE if c == "h" else Style.CORAIL, "", 30)
		b.name = "Corps_" + c
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_pick.bind(c))
		v.add_child(b)
		h.add_child(v)
	var l := Style.label("Au dressing et dans les boutiques, tu verras les vêtements faits pour ton personnage. Rien de ce que tu as ne change, et tu pourras choisir autrement au dressing.", 22, Style.NUIT_DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.add_child(l)


func _pick(c: String) -> void:
	chosen.emit(c)
	close()
