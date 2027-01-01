class_name AmisPanel
extends Panneau
## Multijoueur local : créer une île privée, en rejoindre une, voir qui est là et ce que chacun peut faire.

const HELP := "Une partie privée reste toujours ouverte, même quand celui qui l'a créée éteint son téléphone. Il faut toujours son code pour y entrer."

var share: Partage
var view := ""

var _page: Control
var _found := {}                     ## île choisie dans la liste
var _digits := ""
var _list: VBoxContainer
var _status: Label
var _error := ""
var _asked := ""                     ## l'ami à qui l'on demande de venir
var _waiting := ""
var _still := ""                     ## ce que dit la page quand on n'attend plus rien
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
	heading = {"creer": "Créer une partie privée", "rejoindre": "Rejoindre une île", "code": "Le code de l'île", "adresse": "Le code de l'île", "mes": "Mes parties privées", "appel": "On frappe à la porte…", "hote": Mairie.island_name() if share.role == "hote" else "Mon île est ouverte", "ami": Mairie.island_name() if Salon.on() else "Chez %s" % share.host_name, "carnet": "Mes amis", "ajouter": "Ajouter un ami", "demande": "Chez un ami", "jeux": "Jouer ensemble"}.get(v, "Multijoueur")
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
	if share.gate.busy:
		return                           # c'est la porte qui dira ce qui ne va pas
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


func _inset(c: Control) -> MarginContainer:
	## Une petite marge : le bord arrondi des boutons n'est plus coupé par la liste qui défile.
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_top", 6)
	m.mouse_filter = MOUSE_FILTER_IGNORE
	m.add_child(c)
	return m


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
	_big("Rejoindre une île", "Tape le code de ton ami. Il marche de partout, avec internet, ou sur le même Wi-Fi.", "amis", Style.MENTHE, 1, func() -> void:
		if not _ready_to_play():
			share.main.create_for("rejoindre")
		else:
			go("rejoindre"))
	if Navigateur.on() and not Porte.web_allowed():
		# un navigateur ne parle pas aux téléphones voisins : sans internet, personne à retrouver
		for k in 2:
			(_page.get_node("Grande%d" % k) as Tuile).on = false
		_text("Dans un navigateur, on se retrouve par internet. Un parent peut l'autoriser dans Réglages, Famille.", Vector2(20, 250), w - 40, 24)
		return
	_text(_error if _error != "" else ("Pour commencer, tu créeras ton personnage : c'est lui que tes amis verront." if not _ready_to_play() else HELP), Vector2(20, 250), w - 40, 24, Color("#d65a4e") if _error != "" else Style.NUIT_DOUX, true).name = "Aide"
	_error = ""
	if not Salon.slots().is_empty() and not on_ours:
		_button("Mes", "Mes parties privées", Style.LAVANDE, "ile", func() -> void: go("mes"), 27)
	_button("Palmares", "Classement mondial", Style.SOLEIL.darkened(0.04), "coupe", func() -> void: add_child(PalmaresPanel.new(share.main.hall)), 25)
	if _ready_to_play() or not Settings.get_v("amis").is_empty():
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
	var old := Jeu.peek(which)
	if not old.is_empty() and not old.salon.is_empty():
		# des amis y jouent peut-être déjà, ou l'ont fait avancer : on passe par la porte
		enter({"slot": which, "id": old.salon.id, "code": old.salon.code})
		return
	if share.main.mode == Main.Mode.TITRE:
		share.main.host_from_title(which)
	else:
		close()
		share.main.host_from_game.call_deferred(which)


func _ask_again(which: String) -> void:
	var q := Question.new("Recommencer à zéro ?", "« %s » sera effacée et repartira du début. Ta partie solo ne change pas." % PARTIES[which][0], "Recommencer", "Annuler")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			_forget_there(Jeu.peek(which).get("salon", {}))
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
	_button("Code", "J'ai un code", Style.MENTHE, "cle", func() -> void:
		_found = {}
		_digits = ""
		go("code"), 27)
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
		Langue.keep([f.nom, f.hote])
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
		_found = {"nom": "L'île à cette adresse", "hote": "", "adresse": a[0], "port": a[1], "court": true}
		_digits = ""
		go("code"))
	add_child(p)


# --- code -------------------------------------------------------------------------------------------------------------------------

func _page_code() -> void:
	var w := body.size.x
	var lost: bool = _found.get("hote", "") == ""
	Langue.keep([_found.get("nom", ""), _found.get("hote", "")])
	_text(_error if _error != "" else ("%s : demande son code à %s" % [_found.nom, _found.hote] if not lost else "Tape le code écrit sur l'écran de ton ami"), Vector2(20, 0), w * 0.5 - 30, 25, Color("#d65a4e") if _error != "" else Style.NUIT_DOUX).name = "Aide"
	_error = ""
	var boxes := Control.new()
	boxes.name = "Chiffres"
	boxes.mouse_filter = MOUSE_FILTER_IGNORE
	boxes.draw.connect(func() -> void: _draw_code(boxes, _digits, _long()))
	_page.add_child(boxes)
	if _found.has("court"):
		# une adresse tapée ne dit pas quel genre d'île s'y trouve : c'est le joueur qui voit son code
		_button("Autre", "Mon code a 6 signes" if _found.court else "Mon code a 4 chiffres", Style.CREME, "cle", func() -> void:
			_found.court = not _found.court
			_digits = ""
			go("code"), 25).ink = Style.NUIT
	if _long() == Salon.LONG:
		_letters()
		return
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


func _long() -> int:
	## Une partie privée a six signes ; une île prêtée pour une visite, quatre chiffres ; un code d'ami, dix.
	if view == "ajouter":
		return Visites.LONG
	if _found.has("court"):
		return 4 if _found.court else Salon.LONG
	return 4 if _found.get("hote", "") != "" and _found.get("salon", "") == "" else Salon.LONG


func _letters() -> void:
	## Un clavier avec les seuls signes qui existent dans un code : on ne peut pas se tromper de touche.
	var pad := GridContainer.new()
	pad.name = "Clavier"
	pad.columns = 7
	pad.add_theme_constant_override("h_separation", 8)
	pad.add_theme_constant_override("v_separation", 10)
	for k: String in Salon.LETTRES.split("") + PackedStringArray(["<"]):
		var b := Bouton.disc("fleche_g", 88, Style.SABLE, Style.NUIT) if k == "<" else Bouton.pill(k, Style.CREME, "", 34)
		b.ink = Style.NUIT
		b.name = "Efface" if k == "<" else "T" + k
		b.custom_minimum_size = Vector2(88, 88)
		b.round_ = false
		b.pressed.connect(func() -> void: _key(k))
		pad.add_child(b)
	_page.add_child(pad)
	_button("Retour", "Retour", Style.CREME, "fleche_g", func() -> void: go("carnet" if view == "ajouter" else "rejoindre"), 25).ink = Style.NUIT


func enter(p: Dictionary) -> void:
	## Frappe à la porte d'une partie privée, et raconte ce qui se passe.
	if share.main.mode != Main.Mode.TITRE:
		close()
		share.main.enter_from_game.call_deferred(p)
		return
	var back := view if view in ["mes", "code", "creer"] else "accueil"
	go("appel")
	var why := await share.gate.enter(p)
	if why == "" or not is_inside_tree():
		return
	_error = why
	Son.play("refus", -6.0)
	go(back)


func _forget_there(_card: Dictionary) -> void:
	pass                                 # la copie du serveur reste : d'autres joueurs peuvent encore y tenir


func _key(k: String) -> void:
	if k == "<":
		_digits = _digits.left(-1) if _digits != "" else ""
	elif k != "ok" and _digits.length() < _long():
		_digits += k
	_page.get_node("Chiffres").queue_redraw()
	if _digits.length() == _long() and k != "<":
		_knock.call_deferred()


func _knock() -> void:
	if view == "ajouter":
		var k := Visites.clean(_digits)
		_digits = ""
		if k == Visites.key():
			_error = "C'est ton propre code. Demande le sien à ton ami."
			go("ajouter")
			return
		if Visites.known(k):
			_error = "%s est déjà ton ami." % Visites.friends()[k].nom
			go("carnet")
			return
		_asked = k
		_waiting = ""
		go("demande")
		share.visits.ask(k, "ami")
		return
	if _long() == Salon.LONG and not _found.has("court"):
		var c := _digits
		_digits = ""
		enter({"code": c})
		return
	share.join(_found.adresse, int(_found.port), _digits)
	_digits = ""
	if share.role == "ami":
		go("appel")


func _draw_code(on: Control, digits: String, n: int) -> void:
	var s := Vector2(96, 118) if n < 5 else (Vector2(62, 92) if n < 8 else Vector2(41, 66))
	for k in n:
		var r := Rect2(Vector2(k * (s.x + (14.0 if n < 5 else (8.0 if n < 8 else 5.0))) + (10.0 if n > 5 and k > n / 2 - 1 else 0.0), 0), s)
		on.draw_style_box(Style.box(Color.WHITE, 26, 0, 6, 4, Style.LAVANDE if k < digits.length() else Style.SABLE), r)
		if k < digits.length():
			var fs := 64 if n < 5 else (48 if n < 8 else 34)
			var w := Style.F_TITRE.get_string_size(Langue.t(digits[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			on.draw_string(Style.F_TITRE, Vector2(r.get_center().x - w * 0.5, r.get_center().y + fs * 0.35), Langue.t(digits[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Style.NUIT)


func _page_appel() -> void:
	if share.gate.busy or _found.is_empty():
		_status = _text("On cherche tes amis", Vector2(20, 120), body.size.x - 40, 32, Style.NUIT, true)
	else:
		_status = _text("On frappe à la porte %s" % (Style.de(_found.hote) if _found.get("hote", "") != "" else "de l'île"), Vector2(20, 120), body.size.x - 40, 32, Style.NUIT, true)
	var b := _button("Retour", "Annuler", Style.CREME, "fermer", func() -> void:
		share.gate.cancel()
		share.close()
		go("accueil"), 25)
	b.ink = Style.NUIT


# --- mes parties privées ----------------------------------------------------------------------------------------------------------------

func _page_mes() -> void:
	_text(_error if _error != "" else "Elles t'attendent toutes, là où vous en étiez. Touche une partie pour y retourner.", Vector2(4, 0), body.size.x - 8, 23, Color("#d65a4e") if _error != "" else Style.NUIT_DOUX).name = "Aide"
	_error = ""
	var sc := Panneau.scroll()
	sc.name = "Defilement"
	_page.add_child(sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	sc.add_child(_list)
	for p: Dictionary in Salon.mine():
		var text := "Ouverte %s" % Saison.when(p.vue)
		if p.code != "":
			text += ", code %s" % Salon.show_code(p.code)
		text += "." if p.chef else ". Créée par %s." % p.par
		var t := Tuile.new(Vector2(300, 108), p.ile, text, Style.icon("construire" if p.creatif else "ile"), Style.CORAIL if p.chef else Style.MENTHE)
		t.set_meta("id", p.slot)
		t.pressed.connect(func() -> void:
			if p.id == "":
				_launch(p.slot)          # une partie d'avant les codes durables : elle reçoit le sien en s'ouvrant
			else:
				enter({"slot": p.slot, "id": p.id, "code": p.code}))
		_list.add_child(t)
		if p.code != "":
			_ask_presence(t, text, Salon.room(p.code))
	_button("Retour", "Retour", Style.CREME, "fleche_g", func() -> void: go("accueil"), 25).ink = Style.NUIT


func _ask_presence(t: Tuile, text: String, room: String) -> void:
	## Combien d'amis y jouent en ce moment ? Sans internet, on ne dit rien de plus.
	if not Porte.web_allowed():
		return
	var r := HTTPRequest.new()
	r.timeout = 6.0
	_page.add_child(r)
	r.request_completed.connect(func(_ok: int, code: int, _h: PackedStringArray, b: PackedByteArray) -> void:
		var d := Protocole.dict(JSON.parse_string(b.get_string_from_utf8()) if code == 200 and b.size() < 400 else null)
		var n := Protocole.num(d.get("ici"), 0, 9)
		if n > 0 and is_instance_valid(t):
			t.text = text + (" Un joueur y est en ce moment !" if n == 1 else " %d joueurs y sont en ce moment !" % n)
			t.queue_redraw()
		r.queue_free())
	r.request("%s/ile?n=%s&etat=1" % [Relais.base().replace("wss://", "https://").replace("ws://", "http://"), room])


# --- mon île est ouverte ----------------------------------------------------------------------------------------------------------------

func _page_hote() -> void:
	if share.link == share.bridge:
		_page_visite()
		return
	var boxes := Control.new()
	boxes.name = "Chiffres"
	boxes.mouse_filter = MOUSE_FILTER_IGNORE
	boxes.draw.connect(func() -> void: _draw_code(boxes, share.code, share.code.length()))
	_page.add_child(boxes)
	_text("Donne ce code à tes amis", Vector2(4, 0), 440, 25, Style.NUIT).name = "Aide"
	var ip := Recherche.addresses()
	var where := "Adresse de secours : %s" % write_address(ip[0], share.link.port) if not ip.is_empty() else "Pas de Wi-Fi : active le partage de connexion d'un des téléphones"
	if Salon.on():
		where = "Il marche de partout, tant que tu ne le changes pas. L'île reste ouverte, même quand ton téléphone est éteint." if share.tress.web.active() else ("Internet ne répond pas : pour l'instant, il marche sur le même Wi-Fi." if Porte.web_allowed() else "Il marche sur le même Wi-Fi.")
	_text(where + "\nChez eux : Multijoueur, puis Rejoindre une île.", Vector2(4, 170), 430, 21).name = "Ou"
	if Salon.on():
		_leave_button()
	else:
		_button("Fermer", "Fermer l'île", Style.CORAIL, "fermer", _ask_close, 25)
	if share.company():
		_button("Jeux", "Jouer ensemble", Style.MENTHE, "coupe", func() -> void: go("jeux"), 25)
	var sc := Panneau.scroll()
	sc.name = "Defilement"
	_page.add_child(sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	sc.add_child(_inset(_list))
	_change_code()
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
	if not Salon.on() or Salon.boss():
		_list.add_child(_welcome_row())


func _page_visite() -> void:
	## Un ami de la liste est en visite sur l'île solo : ici, on choisit ce qu'il peut faire, ou on le raccompagne.
	_text("Tes amis en visite", Vector2(4, 0), 440, 25, Style.NUIT).name = "Aide"
	_text("Choisis ici ce que chacun peut faire. Quand le dernier s'en va, ton île redevient toute à toi.", Vector2(4, 50), 430, 22).name = "Ou"
	_button("Fermer", "Fermer l'île", Style.CORAIL, "fermer", _ask_close, 25)
	if share.company():
		_button("Jeux", "Jouer ensemble", Style.MENTHE, "coupe", func() -> void: go("jeux"), 25)
	var sc := Panneau.scroll()
	sc.name = "Defilement"
	_page.add_child(sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	sc.add_child(_inset(_list))
	var n := 0
	for id: int in share.friends:
		var f: Dictionary = share.friends[id]
		if f.etat in ["charge", "joue"]:
			n += 1
			_list.add_child(_player(f.nom + ("" if f.etat == "joue" else ", en route…"), [Style.MENTHE, Style.LAVANDE, Style.CIEL, Style.PECHE][n % 4], id))
	if n == 0:
		var l := Style.label("Personne pour l'instant. Ton ami est en route, ou il vient de repartir.", 23, Style.NUIT_DOUX)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = MOUSE_FILTER_IGNORE
		_list.add_child(l)


func _leave_button() -> void:
	## Partir n'arrête rien : la partie continue pour les autres, et elle attend quand il n'y a plus personne.
	_button("Fermer", "Quitter la partie", Style.CORAIL, "ancre", func() -> void:
		var q := Question.new("Quitter la partie ?", "Tes amis peuvent continuer sans toi. Tu retrouveras l'île dans « Mes parties privées ».", "Quitter", "Rester")
		q.answered.connect(func(ok: bool) -> void:
			if ok:
				close()
				share.main.save()
				share.main._back_to_title.call_deferred())
		add_child(q), 25)


func _change_code() -> void:
	## Seul celui qui a créé la partie peut changer le code. L'ancien n'ouvre alors plus rien.
	if not Salon.on() or not Salon.boss():
		return
	var b := Bouton.pill("Changer le code", Style.SABLE, "cle", 23)
	b.ink = Style.NUIT
	b.name = "NouveauCode"
	b.pressed.connect(func() -> void:
		var q := Question.new("Changer le code ?", "L'ancien code n'ouvrira plus l'île. Ceux qui y jouent en ce moment restent, et reçoivent le nouveau.", "Changer", "Garder")
		q.answered.connect(func(ok: bool) -> void:
			if ok and await share.orders.ask("code", [Salon.fresh_code()]):
				go("hote" if share.role == "hote" else "ami"))
		add_child(q))
	_list.add_child(b)


func _may_rule(id: Variant) -> bool:
	## Celui qui a créé la partie choisit ce que chacun peut y faire, où qu'elle soit animée.
	return id != null and (id != 1 and Salon.boss() if Salon.on() else share.hosting())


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
		var w := Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		d.draw_string(Style.F_TITRE, Vector2(28 - w * 0.5, 39), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE))
	h.add_child(d)
	var l := Style.title(nom, 28)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(l)
	if _may_rule(id):
		var x := Bouton.disc("bloquer", 60, Style.SABLE, Style.NUIT)
		x.set_meta("retirer", id)
		x.pressed.connect(func() -> void: _ask_out(id))
		h.add_child(x)
	v.add_child(h)
	if _may_rule(id):
		v.add_child(AmiPanel.rights(share, id))
	return v


func _ask_out(id: int) -> void:
	var c := ChoixPanel.new(share.friends[id].nom, "La visite s'arrête tout de suite. Ce qui a été ramassé reste dans son sac.", Vector2(900, 470))
	c.options = [
		["Raccompagner au ponton", "Le code permet toujours de revenir.", "ancre", func() -> void: share.orders.ask("renvoyer", [id]), true, Style.CIEL],
		["Bloquer", "Plus d'entrée possible, même avec le code.", "bloquer", func() -> void: share.orders.ask("bloquer", [id]), true, Color("#c9645a")],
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
	if Salon.on():
		var boxes := Control.new()
		boxes.name = "Chiffres"
		boxes.mouse_filter = MOUSE_FILTER_IGNORE
		boxes.draw.connect(func() -> void: _draw_code(boxes, String(Salon.card().code), Salon.LONG))
		_page.add_child(boxes)
		_text("Le code de la partie", Vector2(4, 0), 440, 25, Style.NUIT).name = "Aide"
		_text(("Tout est débloqué : construisez ce que vous voulez." if Jeu.creative() else ("Tu fais tout comme en solo, à plusieurs." if Jeu.right() == 3 else Partage.RIGHTS[Jeu.right()][1] + ".") + " Quêtes, niveau et succès sont ceux de l'île.") + " Ta partie solo ne bouge pas.", Vector2(4, 170), 430, 22).name = "Ou"
		_leave_button()
	else:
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
	sc.add_child(_inset(_list))
	_change_code()
	_list.add_child(_player(Jeu.state.name + " (toi)", Style.CORAIL, null))
	var n := 0
	for id: int in share.friends:
		n += 1
		_list.add_child(_player(share.friends[id].nom + (", sur son île" if id == 1 and not Salon.on() else ""), [Style.MENTHE, Style.LAVANDE, Style.CIEL, Style.PECHE][n % 4], id))
	if Settings.get_v("code_famille") == "":
		var i := Interrupteur.new("Messages écrits", Settings.get_v("ecrire"))
		i.toggled.connect(func(on: bool) -> void: Settings.set_v("ecrire", on))
		_list.add_child(i)


# --- mes amis -------------------------------------------------------------------------------------------------------------------------------

func _page_carnet() -> void:
	## La liste d'amis : qui joue en ce moment, et un bouton pour lui demander de venir chez lui.
	var v := share.visits
	var open_ := Visites.allowed()
	if open_ and not Settings.get_v("porte_vue"):
		Settings.set_v("porte_vue", true)             # à partir de maintenant, on écoute à sa porte
	_text(_error if _error != "" else ("Donne ton code à un ami, ou tape le sien." if open_ else "Les visites entre amis sont fermées. Elles se rouvrent dans Réglages, Famille."), Vector2(4, 0), 430, 23, Color("#d65a4e") if _error != "" else Style.NUIT_DOUX).name = "Aide"
	_error = ""
	if open_:
		var box := Control.new()
		box.name = "MonCode"
		box.mouse_filter = MOUSE_FILTER_IGNORE
		box.size = Vector2(430, 118)
		box.draw.connect(func() -> void:
			box.draw_style_box(Style.box(Color.WHITE, 26, 0, 6, 4, Style.LAVANDE), Rect2(0, 0, 430, 118))
			box.draw_string(Style.F_FORT, Vector2(24, 36), Langue.t("Mon code d'ami"), HORIZONTAL_ALIGNMENT_LEFT, 382, 22, Style.NUIT_DOUX)
			box.draw_string(Style.F_TITRE, Vector2(0, 90), Visites.show(Visites.key()), HORIZONTAL_ALIGNMENT_CENTER, 430, 46, Style.NUIT))
		_page.add_child(box)
		_button("Copier", "Copier mon code", Style.LAVANDE, "carnet", func() -> void:
			DisplayServer.clipboard_set(Visites.show(Visites.key()))
			share.main.hud.toast("Ton code est copié. Colle-le dans un message à ton ami", Style.icon("valider")), 24)
		_button("Ajouter", "Ajouter un ami", Style.MENTHE, "amis", func() -> void:
			_digits = ""
			if not _ready_to_play():
				share.main.create_for("carnet")
			else:
				go("ajouter"), 26)
	var sc := Panneau.scroll()
	sc.name = "Defilement"
	_page.add_child(sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	sc.add_child(_list)
	var all := Visites.friends()
	for k: String in Visites.list():
		_list.add_child(_friend(k, all[k], open_))
	if all.is_empty():
		var l := Style.label("Ta liste est vide pour l'instant. Les joueurs de tes parties privées s'y ajoutent tout seuls. En ville, touche un joueur, puis « Devenir amis ».", 23, Style.NUIT_DOUX)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = MOUSE_FILTER_IGNORE
		_list.add_child(l)
	# ceux d'un même Wi-Fi, d'avant les codes d'ami : on ne peut que leur ouvrir ou leur fermer la porte
	var old: Dictionary = Settings.get_v("amis")
	var ids := old.keys().filter(func(w: String) -> bool: return Visites.key_of(w) == "")
	ids.sort_custom(func(x: String, y: String) -> bool: return int(old[x].vu) > int(old[y].vu))
	if not ids.is_empty():
		_list.add_child(Style.label("Déjà venus sur une de tes îles", 22, Style.NUIT_DOUX, Style.F_FORT))
	for who: String in ids:
		var f: Dictionary = old[who]
		var out: bool = who in Settings.get_v("bloques")
		Langue.keep([f.nom])
		var date := Time.get_date_dict_from_unix_time(int(f.vu))
		var t := Tuile.new(Vector2(300, 92), f.nom, "Porte fermée. Touche pour la rouvrir." if out else "Dernière visite le %02d/%02d. Touche pour lui fermer la porte." % [date.day, date.month], Style.icon("bloquer" if out else "profil"), Color("#c9645a") if out else Style.SABLE)
		t.set_meta("id", who)
		t.pressed.connect(func() -> void:
			Partage.block(who, f.nom, not out)
			go("carnet"))
		_list.add_child(t)
	if open_ and not all.is_empty():
		var b := Bouton.pill("Changer mon code d'ami", Style.SABLE, "cle", 23)
		b.ink = Style.NUIT
		b.name = "NouveauCode"
		b.pressed.connect(func() -> void:
			var q := Question.new("Changer ton code d'ami ?", "L'ancien ne mène plus à toi : personne ne peut plus frapper chez toi, ni voir quand tu joues. Donne le nouveau à tes amis.", "Changer", "Garder")
			q.answered.connect(func(ok: bool) -> void:
				if ok:
					v.renew()
					share.main.hud.toast("Ton nouveau code est prêt", Style.icon("cle")))
			add_child(q))
		_list.add_child(b)
	_button("Retour", "Retour", Style.CREME, "fleche_g", func() -> void: go("accueil"), 25).ink = Style.NUIT
	if open_ and not v.changed.is_connected(_on_list):
		v.changed.connect(_on_list)


func _on_list() -> void:
	if view == "carnet" and is_inside_tree():
		go("carnet")


func _friend(k: String, f: Dictionary, open_: bool) -> Control:
	## Un ami : son prénom, s'il joue en ce moment, et ce que l'on peut faire.
	var out: bool = f.get("bloque", false)
	Langue.keep([f.nom])
	var card_ := PanelContainer.new()
	card_.add_theme_stylebox_override("panel", Style.box(Color.WHITE if not out else Color("#efe6e0"), 26, 12, 3))
	card_.set_meta("ami", k)
	card_.mouse_filter = MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	card_.add_child(h)
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(60, 60)
	dot.mouse_filter = MOUSE_FILTER_IGNORE
	dot.set_meta("la", false)
	dot.draw.connect(func() -> void:
		dot.draw_circle(Vector2(30, 32), 27, Style.LAVANDE if not out else Color("#b9b2cc"), true, -1, true)
		var s := String(f.nom).left(1).to_upper()
		var w := Style.F_TITRE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		dot.draw_string(Style.F_TITRE, Vector2(30 - w * 0.5, 43), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
		if dot.get_meta("la"):
			dot.draw_circle(Vector2(52, 52), 11, Color.WHITE, true, -1, true)
			dot.draw_circle(Vector2(52, 52), 8, Color("#4fbf7a"), true, -1, true))
	h.add_child(dot)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(v)
	var name_ := Style.title(f.nom, 27)
	name_.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(name_)
	var st := Style.label("Porte fermée : plus aucune demande" if out else "On regarde…" if open_ else "", 20, Style.NUIT_DOUX)
	st.name = "Etat"
	st.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(st)
	if open_ and not out:
		var j := Bouton.pill("Rejoindre", Style.MENTHE, "ile", 24)
		j.name = "Rejoindre"
		j.enabled = false
		j.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		j.pressed.connect(func() -> void: see(k))
		h.add_child(j)
		_presence(k, dot, st, j)
	var more := Bouton.disc("reglages", 60, Style.SABLE, Style.NUIT)
	more.name = "Plus"
	more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	more.pressed.connect(func() -> void: _friend_more(k))
	h.add_child(more)
	return card_


func _presence(k: String, dot: Control, st: Label, j: Bouton) -> void:
	## Joue-t-il en ce moment ? Le serveur dit seulement si quelqu'un écoute derrière sa porte.
	var r := HTTPRequest.new()
	r.timeout = 7.0
	_page.add_child(r)
	r.request_completed.connect(func(_ok: int, code: int, _h: PackedStringArray, b: PackedByteArray) -> void:
		r.queue_free()
		if not is_instance_valid(st):
			return
		var d := Protocole.dict(JSON.parse_string(b.get_string_from_utf8()) if code == 200 and b.size() < 400 else null)
		var here := Protocole.num(d.get("ici"), 0, 99) > 0
		dot.set_meta("la", here)
		dot.queue_redraw()
		st.text = "Joue en ce moment" if here else ("Ne joue pas en ce moment" if code == 200 else "Internet ne répond pas")
		j.enabled = here
		j.queue_redraw())
	r.request("%s/ile?n=%s&etat=1" % [Relais.base().replace("wss://", "https://").replace("ws://", "http://"), Visites.room(k)])


func _friend_more(k: String) -> void:
	var f: Dictionary = Visites.friends().get(k, {})
	if f.is_empty():
		return
	var c := ChoixPanel.new(f.nom, "En visite sur ton île, %s peut :" % f.nom, Vector2(960, 640))
	var lv := clampi(int(f.get("droit", 1)), 1, 3)
	for l: int in Partage.RIGHTS:
		c.options.append([Partage.RIGHTS[l][0], ["Se promener et discuter. Rien prendre, rien déplacer.", "En plus : ramasser, pêcher et arroser.", "En plus : construire et déplacer, avec la réserve de ton île."][l - 1], "valider" if l == lv else ["profil", "panier", "construire"][l - 1], func() -> void: share.visits.set_right(k, l), true, Style.MENTHE if l == lv else Style.CIEL])
	c.options.append(["Retirer de ma liste", "Plus de demandes de visite. Pour qu'il ne voie plus quand tu joues, change aussi ton code d'ami.", "corbeille", func() -> void: share.visits.forget(k), true, Style.SABLE])
	c.options.append(["Débloquer" if f.get("bloque", false) else "Bloquer", "Ses demandes ne s'affichent plus. Personne n'est prévenu.", "bloquer", func() -> void: share.visits.set_blocked(k, not f.get("bloque", false)), true, Color("#c9645a")])
	add_child(c)


func see(k: String) -> void:
	## Demander à cet ami si l'on peut venir.
	_asked = k
	_waiting = ""
	_still = ""
	go("demande")
	share.visits.ask(k, "venir")


func _page_ajouter() -> void:
	_text(_error if _error != "" else "Tape le code d'ami écrit chez ton ami : Multijoueur, Mes amis.", Vector2(20, 0), body.size.x * 0.5 - 30, 24, Color("#d65a4e") if _error != "" else Style.NUIT_DOUX).name = "Aide"
	_error = ""
	var boxes := Control.new()
	boxes.name = "Chiffres"
	boxes.mouse_filter = MOUSE_FILTER_IGNORE
	boxes.draw.connect(func() -> void: _draw_code(boxes, _digits, Visites.LONG))
	_page.add_child(boxes)
	_letters()


func _page_demande() -> void:
	_status = _text("On frappe à sa porte", Vector2(20, 130), body.size.x - 40, 30, Style.NUIT, true)
	_status.name = "Statut"
	_text("Ta demande s'affiche sur son écran. Il suffit d'un « D'accord ».", Vector2(20, 250), body.size.x - 40, 23, Style.NUIT_DOUX, true).name = "Aide"
	_button("Retour", "Annuler", Style.CREME, "fermer", func() -> void:
		share.visits.stop_asking()
		go("carnet"), 25).ink = Style.NUIT
	if not share.visits.told.is_connected(_on_told):
		share.visits.told.connect(_on_told)


func _offer_town(nom: String) -> void:
	## Cet ami n'est pas sur son île : il se promène à Belle-Étoile. On peut l'y retrouver, dans la même ville que lui.
	Langue.keep([nom])
	_still = "%s est à Belle-Étoile, la grande ville" % nom
	var no := "Ouvre d'abord ta partie, puis touche encore « Rejoindre »" if share.main.mode == Main.Mode.TITRE else Visites.no_town()
	(_page.get_node("Aide") as Label).text = no if no != "" else "Tu arrives directement à côté des autres joueurs, dans la même ville que lui. Ta partie est enregistrée avant de partir."
	if no != "" or _page.has_node("Ville"):
		return
	_button("Ville", "Le rejoindre en ville", Style.MENTHE, "ancre", func() -> void:
		_still = ""
		_waiting = "On cherche sa ville"
		_page.get_node("Ville").queue_free()
		share.visits.ask(_asked, "ville"), 28)
	_layout()


func _on_told(what: String, d: Dictionary) -> void:
	## Où en est notre demande.
	if view != "demande" or not is_inside_tree():
		return
	match what:
		"attend":
			Langue.keep([d.nom])
			_waiting = "%s a reçu ta demande" % d.nom if d.nom != "" else "Ta demande est arrivée"
		"oui":
			_waiting = "C'est oui ! On y va"
			Son.play("ui_valider", -4.0)
			close()
		"en_ville":
			_offer_town(String(d.get("nom", "")))
		"reste":
			close()                          # il est prévenu dès qu'une place se libère (voir Assemblee.wait_for)
		"ami":
			Son.play("succes", -6.0)
			share.main.hud.toast("%s est maintenant ton ami" % d.nom, Style.icon("amis"))
			go("carnet")
		_:
			_error = String(d.get("texte", ""))
			Son.play("refus", -6.0)
			go("carnet")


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
	var h := _page.get_node_or_null("Palmares") as Bouton
	if h:
		h.position = Vector2((s.x - h.size.x - (c.size.x + 16.0 if c else 0.0)) * 0.5, s.y - h.size.y)
	if c:
		c.position = Vector2(h.position.x + h.size.x + 16.0 if h else (s.x - c.size.x) * 0.5, s.y - c.size.y)
	var m := _page.get_node_or_null("Mes") as Bouton
	if m:
		m.position = Vector2((s.x - m.size.x) * 0.5, 340)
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
			var j := _page.get_node("Code") as Bouton
			j.position = Vector2((s.x - j.size.x) * 0.5, s.y - j.size.y)
			_status.size.x = s.x - 12
		"code":
			help.size.x = s.x * 0.5 - 40
			_page.get_node("Chiffres").position = Vector2(20, 150)
			var o := _page.get_node_or_null("Autre") as Bouton
			if o:
				o.position = Vector2(back.position.x + back.size.x + 16.0, back.position.y)
			if _long() == Salon.LONG:
				_page.get_node("Clavier").position = Vector2(s.x - 7 * 96.0 + 8.0, maxf(0.0, (s.y - 4 * 98.0) * 0.5))
			else:
				_page.get_node("Clavier").position = Vector2(s.x - 3 * 132.0, maxf(0.0, (s.y - 4 * 104.0) * 0.5))
		"appel":
			_status.size.x = s.x - 40
		"hote", "ami":
			var f := _page.get_node("Fermer") as Bouton
			f.position = Vector2(0, s.y - f.size.y)
			if _page.has_node("Chiffres"):
				_page.get_node("Chiffres").position = Vector2(2, 42)
			var j := _page.get_node_or_null("Jeux") as Bouton
			if j:
				j.position = Vector2(0, f.position.y - j.size.y - 14.0)
			_page.get_node("Defilement").position = Vector2(466, 0)
			_page.get_node("Defilement").size = Vector2(s.x - 466, s.y)
		"jeux":
			help.size.x = s.x - 8
			var g := _page.get_node("Grille") as GridContainer
			g.position = Vector2(0, 48)
			for t: Tuile in g.get_children():
				t.custom_minimum_size = Vector2((s.x - 14.0) * 0.5, 170)
		"carnet":
			var own := _page.get_node_or_null("MonCode") as Control
			if own:
				own.position = Vector2(0, 76)
				var cp := _page.get_node("Copier") as Bouton
				cp.position = Vector2(0, 208)
				var add := _page.get_node("Ajouter") as Bouton
				add.position = Vector2(0, 208 + cp.size.y + 14.0)
			_page.get_node("Defilement").position = Vector2(456, 0)
			_page.get_node("Defilement").size = Vector2(s.x - 456, s.y)
		"ajouter":
			help.size.x = s.x - 7 * 96.0 - 30.0
			_page.get_node("Chiffres").position = Vector2(4, 150)
			_page.get_node("Clavier").position = Vector2(s.x - 7 * 96.0 + 8.0, maxf(0.0, (s.y - 4 * 98.0) * 0.5))
		"demande":
			_status.size.x = s.x - 40
			help.size.x = s.x - 40
			back.position.x = (s.x - back.size.x) * 0.5
			var go_ := _page.get_node_or_null("Ville") as Bouton
			if go_:
				go_.position = Vector2((s.x - go_.size.x) * 0.5, back.position.y - go_.size.y - 22.0)
		"mes":
			help.size.x = s.x - 8
			_page.get_node("Defilement").position = Vector2(0, 78)
			_page.get_node("Defilement").size = Vector2(s.x, s.y - 170)
	if _list:
		var w := (_page.get_node("Defilement") as Control).size.x - (28.0 if view in ["hote", "ami"] else 14.0)
		for t in _list.get_children():
			t.custom_minimum_size.x = w


func _process(delta: float) -> void:
	super(delta)
	_dots = fmod(_dots + delta * 1.6, 4.0)
	if _status and is_instance_valid(_status) and view == "demande":
		_status.text = _still if _still != "" else (_waiting if _waiting != "" else "On frappe à sa porte") + ".".repeat(int(_dots))
	if _status and is_instance_valid(_status) and view in ["rejoindre", "appel"]:
		var base := "On regarde autour de toi" if view == "rejoindre" else "On frappe à la porte %s" % (Style.de(_found.hote) if _found.get("hote", "") != "" else "de l'île")
		if view == "rejoindre" and _list and _list.get_child_count() > 0:
			_status.text = "Quelle île rejoins-tu ?"
			return
		if view == "appel" and _found.is_empty():
			base = "On cherche tes amis"
		if view == "appel" and share.stage == "ile":
			base = "On embarque"
		_status.text = base + ".".repeat(int(_dots)) + (("\nPersonne sur ce Wi-Fi ? Touche « J'ai un code » : il marche aussi par internet." if _status.size.x > 0.0 else "") if view == "rejoindre" else "")
