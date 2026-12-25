class_name AmisPanel
extends Panneau
## Multijoueur local : créer une île privée, en rejoindre une, voir qui est là et ce que chacun peut faire.

const HELP := "Tous les téléphones sur le même Wi-Fi, ou reliés au partage de connexion de l'un d'eux. Ni compte, ni internet."

var share: Partage
var view := ""

var _page: Control
var _found := {}                     ## île choisie dans la liste
var _digits := ""
var _list: VBoxContainer
var _status: Label
var _error := ""
var _dots := 0.0


func _init(s: Partage = null, page := "") -> void:
	super("Multijoueur", Vector2(1240, 680))
	share = s
	view = page


func _build() -> void:
	share.changed.connect(_on_changed)
	share.failed.connect(_on_failed)
	share.search.changed.connect(_on_found)
	closed.connect(func() -> void:
		if share.role == "":
			share.search.stop())
	if view == "" or share.role != "":
		view = {"hote": "hote", "ami": "ami"}.get(share.role, "accueil")
	go(view)


func go(v: String) -> void:
	## Change de page à l'intérieur de la fenêtre.
	view = v
	if _page:
		_page.queue_free()
	_page = Control.new()
	_page.mouse_filter = MOUSE_FILTER_PASS
	body.add_child(_page)
	_list = null
	_status = null
	heading = {"creer": "Créer une partie privée", "rejoindre": "Rejoindre une île", "code": "Le code de l'île", "adresse": "Le code de l'île", "appel": "On frappe à la porte…", "hote": "Mon île est ouverte", "ami": "Chez %s" % share.host_name, "carnet": "Mes amis", "jeux": "Jouer ensemble"}.get(v, "Multijoueur")
	if v != "rejoindre" and share.role == "":
		share.search.stop()
	call("_page_" + v)
	_layout()


func _on_changed() -> void:
	if view == "jeux" and share.company():
		return
	if view in ["hote", "ami"] or share.role == "hote":
		go("hote" if share.role == "hote" else ("ami" if share.role == "ami" and share.stage == "joue" else "accueil"))


func _on_failed(text: String) -> void:
	_error = text
	Son.play("refus", -6.0)
	go("code" if view in ["appel", "code"] and not _found.is_empty() else "accueil")


# --- éléments ----------------------------------------------------------------------------------------------------------

func _text(t: String, p: Vector2, w: float, size_ := 23, col := Style.NUIT_DOUX, centre := false) -> Label:
	var l := Style.label(t, size_, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.position = p
	l.size = Vector2(w, 10)
	if centre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(l)
	return l


func _big(t: String, d: String, ic: String, col: Color, k: int, f: Callable, on := true) -> void:
	## Deux grandes cartes côte à côte.
	var b := Tuile.new(Vector2(560, 210), t, d, Style.icon(ic), col)
	b.name = "Grande%d" % k
	b.on = on
	b.set_meta("id", t)
	b.pressed.connect(func() -> void:
		if b.on:
			f.call()
		else:
			Son.play("refus", -8.0))
	_page.add_child(b)


func _button(n: String, t: String, col: Color, ic: String, f: Callable, size_ := 27) -> Bouton:
	var b := Bouton.pill(t, col, ic, size_)
	b.name = n
	b.pressed.connect(f)
	_page.add_child(b)
	return b


func _ready_to_play() -> bool:
	return Jeu.state.started


# --- accueil --------------------------------------------------------------------------------------------------------------

func _page_accueil() -> void:
	var w := body.size.x if body.size.x > 100.0 else 1160.0
	var on_ours: bool = Jeu.multi() and not Jeu.away() and share.main.mode != Main.Mode.TITRE
	if on_ours:
		_big("Rouvrir l'île", "%s est refermée. Rouvre-la : tes amis reviennent avec le nouveau code." % Mairie.island_name(), "ile", Style.CORAIL, 0, _open_here)
	else:
		_big("Créer une partie privée", "L'aventure à plusieurs, ou une île créative où tout est débloqué. Cinq joueurs au plus, toi compris.", "ile", Style.CORAIL, 0, func() -> void:
			if not _ready_to_play():
				share.main.create_for("creer")
			else:
				go("creer"))
	_big("Rejoindre une île", "Ton ami a ouvert son île ? Choisis-la dans la liste et tape son code.", "amis", Style.MENTHE, 1, func() -> void:
		if not _ready_to_play():
			share.main.create_for("rejoindre")
		else:
			go("rejoindre"))
	if Navigateur.on():
		# un navigateur n'a pas le droit de parler aux téléphones voisins : on se retrouve par internet, à Belle-Étoile
		for k in 2:
			(_page.get_node("Grande%d" % k) as Tuile).on = false
		_text("Dans un navigateur, les téléphones voisins ne se voient pas : les parties privées se jouent pour l'instant avec l'appli Android. Au niveau 15, prends le paquebot : à Belle-Étoile, on se retrouve par internet.", Vector2(20, 250), w - 40, 24, Style.NUIT_DOUX, true).name = "Aide"
		return
	_text(_error if _error != "" else ("Pour commencer, tu créeras ton personnage : c'est lui que tes amis verront." if not _ready_to_play() else HELP), Vector2(20, 250), w - 40, 24, Color("#d65a4e") if _error != "" else Style.NUIT_DOUX, true).name = "Aide"
	_error = ""
	if not Settings.get_v("amis").is_empty():
		_button("Carnet", "Mes amis", Style.CREME, "profil", func() -> void: go("carnet"), 25).ink = Style.NUIT


func _open_here() -> void:
	if share.open_island():
		go("hote")


# --- créer -------------------------------------------------------------------------------------------------------------------

const PARTIES := {
	"_commune": ["L'aventure à plusieurs", "L'histoire du début, vécue ensemble : mêmes quêtes, même niveau, mêmes succès. Tout est gardé sur l'île.", "equipe", "Elle vous attend au jour %d. Quêtes, niveau et succès sont gardés sur l'île."],
	"_creatif": ["Île créative", "Une île vide, tout débloqué, rien à payer. Posez les bâtiments, modelez le terrain, amusez-vous.", "construire", "Votre île créative, telle que vous l'avez laissée. Tout est débloqué, rien à payer."],
}


func _page_creer() -> void:
	## Les parties à plusieurs ont leurs propres sauvegardes : le solo reste où il en est.
	var k := 0
	for which: String in PARTIES:
		var d: Array = PARTIES[which]
		var old := Jeu.peek(which) if Jeu.slot != which else {}
		var text: String = d[1] if old.is_empty() else (d[3] % int(old.day) if String(d[3]).contains("%d") else d[3])
		_big(d[0], text, d[2], [Style.LAVANDE, Style.SOLEIL][k], k, func() -> void: _launch(which))
		if not old.is_empty():
			var r := _button("Refaire%d" % k, "Recommencer à zéro", Style.CREME, "tourner", func() -> void: _ask_again(which), 21)
			r.ink = Style.NUIT
		k += 1
	_page.add_child(_welcome_row(true))
	_text("Ta partie solo ne bouge pas : chaque monde a sa sauvegarde. " + HELP, Vector2(20, 350), body.size.x - 40, 21, Style.NUIT_DOUX, true).name = "Aide"
	_button("Retour", "Retour", Style.CREME, "fleche_g", func() -> void: go("accueil"), 25).ink = Style.NUIT


func _launch(which: String) -> void:
	if share.main.mode == Main.Mode.TITRE:
		share.main.host_from_title(which)
	else:
		close()
		share.main.host_from_game.call_deferred(which)


func _ask_again(which: String) -> void:
	var q := Question.new("Recommencer à zéro ?", "« %s » sera effacée et repartira du début. Ta partie solo ne change pas." % PARTIES[which][0], "Recommencer", "Annuler")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			Jeu.drop_slot(which)
			go("creer"))
	add_child(q)


func _welcome_row(flat := false) -> Control:
	## Droit donné d'office aux nouveaux venus : sur une ligne, ou le texte au-dessus quand la place manque.
	var v: BoxContainer = HBoxContainer.new() if flat else VBoxContainer.new()
	v.name = "Accueil"
	v.add_theme_constant_override("separation", 16 if flat else 6)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := Style.label("Les nouveaux venus peuvent", 23, Style.NUIT_DOUX, Style.F_FORT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(l)
	v.add_child(h)
	var now: int = Settings.get_v("accueil_multi") if share.role == "" else share.welcome
	for k: int in Partage.RIGHTS:
		var b := Bouton.pill(Partage.RIGHTS[k][0], Style.LAVANDE if k == now else Style.SABLE, "", 23)
		b.custom_minimum_size = Vector2(b._fit().x - 28.0, 62)
		b.ink = Color.WHITE if k == now else Style.NUIT
		b.set_meta("droit", k)
		b.pressed.connect(func() -> void:
			share.set_welcome(k)
			for c in h.get_children():
				if c is Bouton:
					c.color = Style.LAVANDE if int(c.get_meta("droit")) == k else Style.SABLE
					c.ink = Color.WHITE if int(c.get_meta("droit")) == k else Style.NUIT
					c.queue_redraw())
		h.add_child(b)
	return v


# --- rejoindre ------------------------------------------------------------------------------------------------------------------

func _page_rejoindre() -> void:
	share.search.listen()
	_status = _text("On regarde autour de toi", Vector2(6, 0), body.size.x - 12, 24)
	var sc := Panneau.scroll()
	sc.name = "Defilement"
	_page.add_child(sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	sc.add_child(_list)
	_button("Retour", "Retour", Style.CREME, "fleche_g", func() -> void: go("accueil"), 25).ink = Style.NUIT
	_button("Adresse", "Je ne la vois pas", Style.CREME, "recherche", _by_hand, 25).ink = Style.NUIT
	_on_found()


func _on_found() -> void:
	if view != "rejoindre" or _list == null:
		return
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for k: String in share.search.found:
		var f: Dictionary = share.search.found[k]
		if int(f.ville) == 1:
			continue                     # des joueurs à Belle-Étoile : on les retrouve en prenant le paquebot
		var same := Protocole.same_version(f.version)
		var full: bool = f.joueurs >= Protocole.JOUEURS
		var t := Tuile.new(Vector2(300, 108), f.nom, "Chez %s, %d joueur%s sur 5" % [f.hote, f.joueurs, "s" if f.joueurs > 1 else ""] if same else "Version %s du jeu : installez la même APK des deux côtés" % f.version, Style.icon("ile"), Style.MENTHE)
		t.on = same and not full
		t.set_meta("id", k)
		t.pressed.connect(func() -> void:
			if not t.on:
				Son.play("refus", -8.0)
				return
			_found = f
			_digits = ""
			go("code"))
		_list.add_child(t)
	_layout()


static func read_address(t: String) -> Array:
	## « 192.168.1.20 » ou « 192.168.1.20:47557 » : [adresse, porte], ou rien si ce n'en est pas une.
	var ip := t.strip_edges().get_slice(":", 0)
	var p := t.strip_edges().get_slice(":", 1) if t.contains(":") else str(Protocole.PORT)
	if not ip.is_valid_ip_address() or ip.count(".") != 3 or not p.is_valid_int() or int(p) < 1024 or int(p) > 65535 or t.count(":") > 1:
		return []
	return [ip, int(p)]


static func write_address(ip: String, port: int) -> String:
	return ip if port == Protocole.PORT else "%s:%d" % [ip, port]


func _by_hand() -> void:
	## Certains Wi-Fi empêchent les téléphones de se voir : l'hôte dicte son adresse.
	var p := SaisiePanel.new("Adresse de l'île", "", "192.168.1.20", 21, "Elle est écrite sur l'écran de ton ami, sous le code.")
	p.check = func(t: String) -> String: return "" if not read_address(t).is_empty() else "Une adresse ressemble à 192.168.1.20"
	p.written.connect(func(t: String) -> void:
		var a := read_address(t)
		_found = {"nom": "L'île à cette adresse", "hote": "", "adresse": a[0], "port": a[1]}
		_digits = ""
		go("code"))
	add_child(p)


# --- code -------------------------------------------------------------------------------------------------------------------------

func _page_code() -> void:
	var w := body.size.x
	_text(_error if _error != "" else ("%s : demande son code à %s" % [_found.nom, _found.hote] if _found.hote != "" else "Tape le code écrit sur l'écran de ton ami"), Vector2(20, 0), w * 0.5 - 30, 25, Color("#d65a4e") if _error != "" else Style.NUIT_DOUX).name = "Aide"
	_error = ""
	var boxes := Control.new()
	boxes.name = "Chiffres"
	boxes.mouse_filter = MOUSE_FILTER_IGNORE
	boxes.draw.connect(func() -> void: _draw_code(boxes, _digits, 4))
	_page.add_child(boxes)
	var pad := GridContainer.new()
	pad.name = "Clavier"
	pad.columns = 3
	pad.add_theme_constant_override("h_separation", 12)
	pad.add_theme_constant_override("v_separation", 12)
	for k: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "<", "0", "ok"]:
		var b: Bouton
		if k == "<":
			b = Bouton.disc("fleche_g", 96, Style.SABLE, Style.NUIT)
		elif k == "ok":
			b = Bouton.disc("valider", 96, Style.MENTHE, Color.WHITE)
		else:
			b = Bouton.pill(k, Style.CREME, "", 36)
			b.ink = Style.NUIT
		b.name = {"<": "Efface", "ok": "Ok"}.get(k, "T" + k)
		b.custom_minimum_size = Vector2(120, 92)
		b.round_ = false
		b.pressed.connect(func() -> void: _key(k))
		pad.add_child(b)
	_page.add_child(pad)
	_button("Retour", "Retour", Style.CREME, "fleche_g", func() -> void: go("rejoindre"), 25).ink = Style.NUIT


func _key(k: String) -> void:
	if k == "<":
		_digits = _digits.left(-1) if _digits != "" else ""
	elif k != "ok" and _digits.length() < 4:
		_digits += k
	_page.get_node("Chiffres").queue_redraw()
	if _digits.length() == 4 and k != "<":
		_knock.call_deferred()


func _knock() -> void:
	share.join(_found.adresse, int(_found.port), _digits)
	_digits = ""
	if share.role == "ami":
		go("appel")


func _draw_code(on: Control, digits: String, n: int) -> void:
	var s := Vector2(96, 118)
	for k in n:
		var r := Rect2(Vector2(k * (s.x + 14.0), 0), s)
		on.draw_style_box(Style.box(Color.WHITE, 26, 0, 6, 4, Style.LAVANDE if k < digits.length() else Style.SABLE), r)
		if k < digits.length():
			var fs := 64
			var w := Style.F_TITRE.get_string_size(digits[k], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			on.draw_string(Style.F_TITRE, Vector2(r.get_center().x - w * 0.5, r.get_center().y + fs * 0.35), digits[k], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Style.NUIT)


func _page_appel() -> void:
	_status = _text("On frappe à la porte %s" % (Style.de(_found.hote) if _found.get("hote", "") != "" else "de l'île"), Vector2(20, 120), body.size.x - 40, 32, Style.NUIT, true)
	var b := _button("Retour", "Annuler", Style.CREME, "fermer", func() -> void:
		share.close()
		go("accueil"), 25)
	b.ink = Style.NUIT


# --- mon île est ouverte ----------------------------------------------------------------------------------------------------------------

func _page_hote() -> void:
	var boxes := Control.new()
	boxes.name = "Chiffres"
	boxes.mouse_filter = MOUSE_FILTER_IGNORE
	boxes.draw.connect(func() -> void: _draw_code(boxes, share.code, 4))
	_page.add_child(boxes)
	_text("Donne ce code à tes amis", Vector2(4, 0), 440, 25, Style.NUIT).name = "Aide"
	var ip := Recherche.addresses()
	var where := "Adresse de secours : %s" % write_address(ip[0], share.link.port) if not ip.is_empty() else "Pas de Wi-Fi : active le partage de connexion d'un des téléphones"
	_text(where + "\nChez eux : Multijoueur, puis Rejoindre une île.", Vector2(4, 170), 430, 21).name = "Ou"
	_button("Fermer", "Fermer l'île", Style.CORAIL, "fermer", _ask_close, 25)
	if share.company():
		_button("Jeux", "Jouer ensemble", Style.MENTHE, "coupe", func() -> void: go("jeux"), 25)
	var sc := Panneau.scroll()
	sc.name = "Defilement"
	_page.add_child(sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	sc.add_child(_list)
	_list.add_child(_player(Jeu.state.name + " (toi)", Style.CORAIL, null))
	var n := 0
	for id: int in share.friends:
		var f: Dictionary = share.friends[id]
		if f.etat in ["charge", "joue"]:
			n += 1
			_list.add_child(_player(f.nom + ("" if f.etat == "joue" else ", en route…"), [Style.MENTHE, Style.LAVANDE, Style.CIEL, Style.PECHE][n % 4], id))
	if n == 0:
		var l := Style.label("Personne pour l'instant. L'île reste ouverte pendant que tu joues : tu peux refermer cette fenêtre.", 23, Style.NUIT_DOUX)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = MOUSE_FILTER_IGNORE
		_list.add_child(l)
	_list.add_child(_welcome_row())


func _player(nom: String, col: Color, id: Variant) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var d := Control.new()
	d.custom_minimum_size = Vector2(56, 56)
	d.mouse_filter = MOUSE_FILTER_IGNORE
	d.draw.connect(func() -> void:
		d.draw_circle(Vector2(28, 28), 27, col, true, -1, true)
		var s := nom.left(1).to_upper()
		var w := Style.F_TITRE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		d.draw_string(Style.F_TITRE, Vector2(28 - w * 0.5, 39), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE))
	h.add_child(d)
	var l := Style.title(nom, 28)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(l)
	if id != null and share.hosting():
		var x := Bouton.disc("bloquer", 60, Style.SABLE, Style.NUIT)
		x.set_meta("retirer", id)
		x.pressed.connect(func() -> void: _ask_out(id))
		h.add_child(x)
	v.add_child(h)
	if id != null and share.hosting():
		v.add_child(AmiPanel.rights(share, id))
	return v


func _ask_out(id: int) -> void:
	var c := ChoixPanel.new(share.friends[id].nom, "La visite s'arrête tout de suite. Ce qui a été ramassé reste dans son sac.", Vector2(900, 470))
	c.options = [
		["Raccompagner au ponton", "Le code permet toujours de revenir.", "ancre", func() -> void: share.kick(id), true, Style.CIEL],
		["Bloquer", "Plus d'entrée possible, même avec le code.", "bloquer", func() -> void: share.kick(id, true), true, Color("#c9645a")],
	]
	add_child(c)


func _ask_close() -> void:
	if not share.company():
		share.close()
		go("accueil")
		return
	var q := Question.new("Fermer l'île ?", "Tes amis rentreront chez eux. Tout ce que vous avez construit reste ici.", "Fermer", "Annuler")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			share.close()
			go("accueil"))
	add_child(q)


# --- jouer ensemble ----------------------------------------------------------------------------------------------------------------------------

func _page_jeux() -> void:
	_text("Tes amis reçoivent une invitation, et ceux qui veulent jouent. Chacun garde ce qu'il gagne.", Vector2(4, 0), body.size.x - 8, 23).name = "Aide"
	var g := GridContainer.new()
	g.name = "Grille"
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	_page.add_child(g)
	var cols := [Style.SOLEIL, Style.CIEL, Style.CORAIL, Style.LAVANDE]
	for k: String in JeuxAmis.GAMES:
		var d: Dictionary = JeuxAmis.GAMES[k]
		var t := Tuile.new(Vector2(500, 170), d.nom, d.texte, Style.icon(d.icone), cols[g.get_child_count()])
		t.set_meta("id", k)
		t.on = share.company()
		t.pressed.connect(func() -> void:
			if not share.company():
				Son.play("refus", -8.0)
				return
			close()
			share.main.games.propose.call_deferred(k))
		g.add_child(t)
	_button("Retour", "Retour", Style.CREME, "fleche_g", func() -> void: go("hote"), 25).ink = Style.NUIT


# --- chez un ami ---------------------------------------------------------------------------------------------------------------------------

func _page_ami() -> void:
	_text(Partage.RIGHTS[Jeu.right()][1] + ".", Vector2(4, 0), 440, 25, Style.NUIT).name = "Aide"
	_text(("Tout est débloqué : construis ce que tu veux avec %s. L'île est gardée sur son téléphone." if Jeu.creative() else "Ici, vous avez les mêmes quêtes. Ce que tu réussis compte pour l'île, gardée chez %s. Ta partie solo ne bouge pas.") % share.host_name, Vector2(4, 90), 430, 22).name = "Ou"
	_button("Fermer", "Rentrer chez moi", Style.CORAIL, "ancre", func() -> void:
		close()
		share.go_back.call_deferred(), 25)
	var sc := Panneau.scroll()
	sc.name = "Defilement"
	_page.add_child(sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	sc.add_child(_list)
	_list.add_child(_player(Jeu.state.name + " (toi)", Style.CORAIL, null))
	var n := 0
	for id: int in share.friends:
		n += 1
		_list.add_child(_player(share.friends[id].nom + (", sur son île" if id == 1 else ""), [Style.MENTHE, Style.LAVANDE, Style.CIEL, Style.PECHE][n % 4], id))
	if Settings.get_v("code_famille") == "":
		var i := Interrupteur.new("Messages écrits", Settings.get_v("ecrire"))
		i.toggled.connect(func(on: bool) -> void: Settings.set_v("ecrire", on))
		_list.add_child(i)


# --- carnet d'amis ----------------------------------------------------------------------------------------------------------------------------

func _page_carnet() -> void:
	_text("Les joueurs déjà venus sur ton île. Le droit choisi pour chacun est retenu ; un joueur bloqué ne peut plus entrer.", Vector2(4, 0), body.size.x - 8, 23).name = "Aide"
	var sc := Panneau.scroll()
	sc.name = "Defilement"
	_page.add_child(sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	sc.add_child(_list)
	var all: Dictionary = Settings.get_v("amis")
	var ids := all.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(all[a].vu) > int(all[b].vu))
	for who: String in ids:
		var f: Dictionary = all[who]
		var out: bool = who in Settings.get_v("bloques")
		var date := Time.get_date_dict_from_unix_time(int(f.vu))
		var t := Tuile.new(Vector2(300, 100), f.nom, "Porte fermée. Touche pour la rouvrir." if out else "Dernière visite le %02d/%02d. Peut : %s. Touche pour bloquer." % [date.day, date.month, String(Partage.RIGHTS[clampi(int(f.droit), 1, 3)][0]).to_lower()], Style.icon("bloquer" if out else "profil"), Color("#c9645a") if out else Style.MENTHE)
		t.set_meta("id", who)
		t.pressed.connect(func() -> void:
			Partage.block(who, f.nom, not out)
			go("carnet"))
		_list.add_child(t)
	_button("Retour", "Retour", Style.CREME, "fleche_g", func() -> void: go("accueil"), 25).ink = Style.NUIT


# --- mise en page ---------------------------------------------------------------------------------------------------------------------------------

func _layout() -> void:
	super()
	if _page == null:
		return
	var s := body.size
	_page.size = s
	card.queue_redraw()
	for k in 2:
		var b := _page.get_node_or_null("Grande%d" % k) as Tuile
		if b:
			b.size = Vector2((s.x - 20.0) * 0.5, 210)
			b.position = Vector2(k * (b.size.x + 20.0), 16)
	for b in _page.get_children():
		if b is Bouton:
			b.size = b.custom_minimum_size
	var back := _page.get_node_or_null("Retour") as Bouton
	if back:
		back.position = Vector2(0 if view != "appel" else (s.x - back.size.x) * 0.5, s.y - back.size.y)
	var c := _page.get_node_or_null("Carnet") as Bouton
	if c:
		c.position = Vector2((s.x - c.size.x) * 0.5, s.y - c.size.y)
	var help := _page.get_node_or_null("Aide") as Label
	match view:
		"accueil":
			help.position = Vector2(20, 262)
			help.size.x = s.x - 40
		"creer":
			for k in 2:
				var r := _page.get_node_or_null("Refaire%d" % k) as Bouton
				if r:
					var card_ := _page.get_node("Grande%d" % k) as Tuile
					r.position = Vector2(card_.position.x + (card_.size.x - r.size.x) * 0.5, 236)
			_page.get_node("Accueil").position = Vector2((s.x - (_page.get_node("Accueil") as Control).get_combined_minimum_size().x) * 0.5, 318)
			help.position = Vector2(20, 398)
			help.size.x = s.x - 40
		"rejoindre":
			_page.get_node("Defilement").position = Vector2(0, 50)
			_page.get_node("Defilement").size = Vector2(s.x, s.y - 150)
			var a := _page.get_node("Adresse") as Bouton
			a.position = Vector2(s.x - a.size.x, s.y - a.size.y)
			_status.size.x = s.x - 12
		"code":
			help.size.x = s.x * 0.5 - 40
			_page.get_node("Chiffres").position = Vector2(20, 150)
			_page.get_node("Clavier").position = Vector2(s.x - 3 * 132.0, maxf(0.0, (s.y - 4 * 104.0) * 0.5))
		"appel":
			_status.size.x = s.x - 40
		"hote", "ami":
			var f := _page.get_node("Fermer") as Bouton
			f.position = Vector2(0, s.y - f.size.y)
			if view == "hote":
				_page.get_node("Chiffres").position = Vector2(2, 42)
				var j := _page.get_node_or_null("Jeux") as Bouton
				if j:
					j.position = Vector2(0, f.position.y - j.size.y - 14.0)
			_page.get_node("Defilement").position = Vector2(480, 0)
			_page.get_node("Defilement").size = Vector2(s.x - 480, s.y)
		"jeux":
			help.size.x = s.x - 8
			var g := _page.get_node("Grille") as GridContainer
			g.position = Vector2(0, 48)
			for t: Tuile in g.get_children():
				t.custom_minimum_size = Vector2((s.x - 14.0) * 0.5, 170)
		"carnet":
			help.size.x = s.x - 8
			_page.get_node("Defilement").position = Vector2(0, 78)
			_page.get_node("Defilement").size = Vector2(s.x, s.y - 170)
	if _list:
		var w := (_page.get_node("Defilement") as Control).size.x - 14.0
		for t in _list.get_children():
			t.custom_minimum_size.x = w


func _process(delta: float) -> void:
	super(delta)
	_dots = fmod(_dots + delta * 1.6, 4.0)
	if _status and is_instance_valid(_status) and view in ["rejoindre", "appel"]:
		var base := "On regarde autour de toi" if view == "rejoindre" else "On frappe à la porte %s" % (Style.de(_found.hote) if _found.get("hote", "") != "" else "de l'île")
		if view == "rejoindre" and _list and _list.get_child_count() > 0:
			_status.text = "Quelle île rejoins-tu ?"
			return
		if view == "appel" and share.stage == "ile":
			base = "On embarque"
		_status.text = base + ".".repeat(int(_dots)) + (("\nVérifie que ton ami a ouvert son île et que vous êtes sur le même Wi-Fi." if _status.size.x > 0.0 else "") if view == "rejoindre" else "")
