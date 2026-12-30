class_name AmiPanel
extends Panneau
## Un ami en face de soi : saluer, offrir, échanger. Chez soi, on règle aussi ce qu'il peut faire.

var share: Partage
var id := 0

var _rows: VBoxContainer
var _rights: HBoxContainer
var _sc: ScrollContainer


func _init(s: Partage = null, who := 0) -> void:
	share = s
	id = who
	super(s.friends[who].nom if s else "", Vector2(980, 640))


func _build() -> void:
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 10)
	_sc.add_child(_rows)
	_tile("Saluer", "Un grand geste de la main.", "salut", Style.SOLEIL, func() -> void:
		close()
		share.main._on_emote.call_deferred("wave"))
	if share.town.can_trade(id):
		_tile("Offrir un cadeau", "Choisis dans ton sac ou ta réserve : il arrive aussitôt.", "cadeau", Style.CORAIL, _gift)
		_tile("Proposer un échange", "Chacun pose ses objets. Rien ne bouge avant que vous soyez prêts tous les deux.", "echange", Style.MENTHE, func() -> void:
			close()
			share._trades.invite(id))
	if share.town.on:
		_tile("Dire quelque chose", "Des phrases toutes faites, pour se comprendre sans rien dire de soi.", "message", Style.CIEL, func() -> void:
			close()
			share.main._open_chat.call_deferred())
		if Visites.allowed():
			_tile("Devenir amis", "Avec son accord, vous serez chacun dans la liste d'amis de l'autre, et vous pourrez vous rendre visite.", "amis", Style.LAVANDE, func() -> void:
				close()
				share.visits.town_ask(id)
				share.main.hud.toast("On demande à %s" % share.friends[id].nom, Style.icon("amis")))
		_tile("Ne plus voir %s" % share.friends[id].nom, "Vous disparaissez chacun des yeux de l'autre, aujourd'hui et les prochaines fois. Personne n'est prévenu.", "bloquer", Color("#c9645a"), func() -> void: _vanish())
	elif Salon.boss() if Salon.on() else share.hosting():
		_rows.add_child(rights(share, id))
		_tile("Raccompagner au ponton", "Le code permet toujours de revenir.", "ancre", Style.CIEL, func() -> void: _ask(false))
		_tile("Bloquer", "Plus d'entrée possible, même avec le code. Tu peux changer d'avis dans la page Amis.", "bloquer", Color("#c9645a"), func() -> void: _ask(true))


func _tile(t: String, d: String, ic: String, col: Color, f: Callable) -> void:
	var b := Tuile.new(Vector2(300, 104), t, d, Style.icon(ic), col)
	b.set_meta("id", t)
	b.pressed.connect(f)
	_rows.add_child(b)


static func rights(s: Partage, who: int) -> Control:
	## Trois boutons : ce que cet ami peut faire sur l'île.
	var h := HBoxContainer.new()
	h.name = "Droits"
	h.add_theme_constant_override("separation", 10)
	var l := Style.label("Peut", 23, Style.NUIT_DOUX, Style.F_FORT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(l)
	for k: int in Partage.RIGHTS:
		var on: bool = int(s.friends[who].droit) == k
		var b := Bouton.pill(Partage.RIGHTS[k][0], Style.LAVANDE if on else Style.SABLE, "", 23)
		b.custom_minimum_size = Vector2(b._fit().x - 28.0, 62)
		b.ink = Color.WHITE if on else Style.NUIT
		b.set_meta("droit", k)
		b.pressed.connect(func() -> void:
			s.orders.ask("droit", [who, k])
			for c in h.get_children():
				if c is Bouton:
					c.color = Style.LAVANDE if int(c.get_meta("droit")) == k else Style.SABLE
					c.ink = Color.WHITE if int(c.get_meta("droit")) == k else Style.NUIT
					c.queue_redraw())
		h.add_child(b)
	return h


func _gift() -> void:
	var p := SacPanel.new(true)
	p.heading = "Un cadeau pour %s" % share.friends[id].nom
	p.chosen.connect(func(item: String) -> void:
		var n := Jeu.total(item)
		if n <= 1:
			close()
			share._trades.gift(id, item, 1)
			return
		var c := ChoixPanel.new("Combien ?", "", Vector2(760, 520))
		for k: Array in [["Un seul", 1], ["La moitié", n / 2], ["Tout", n]]:
			if int(k[1]) > 0 and not (k[0] == "La moitié" and int(k[1]) == 1):
				c.options.append([k[0], "%d sur %d" % [mini(99, int(k[1])), n], Db.icon(item), func() -> void:
					close()
					share._trades.gift(id, item, mini(99, int(k[1])))])
		add_child(c))
	add_child(p)


func _vanish() -> void:
	var nom: String = share.friends[id].nom
	var q := Question.new("Ne plus voir %s ?" % nom, "Tu pourras changer d'avis dans Réglages, Famille.", "Ne plus le voir", "Annuler")
	q.answered.connect(func(ok: bool) -> void:
		if ok and share.friends.has(id):
			close()
			share.town.vanish(id))
	add_child(q)


func _ask(block: bool) -> void:
	var nom: String = share.friends[id].nom
	var q := Question.new("Bloquer %s ?" % nom if block else "Raccompagner %s ?" % nom, "La visite s'arrête tout de suite. Ce qui a été ramassé reste dans son sac.", "Bloquer" if block else "Raccompagner", "Annuler")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			share.orders.ask("bloquer" if block else "renvoyer", [id])
			close())
	add_child(q)


func _layout() -> void:
	super()
	if _sc == null:
		return
	_sc.size = body.size
	for c: Control in _rows.get_children():
		if c is Tuile:
			c.custom_minimum_size = Vector2(body.size.x - 14.0, maxf(104.0, (c as Tuile).needed(body.size.x - 14.0)))


func _process(delta: float) -> void:
	super(delta)
	if share and not share.friends.has(id) and _want:
		close()                          # il est parti pendant qu'on hésitait
