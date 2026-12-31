class_name ReglagesPanel
extends Panneau
## Tous les réglages : graphismes, son, commandes, confort, partie.

signal quit_to_title
signal erase_all
signal restored                      ## une copie vient de remplacer la partie
signal body_chosen(corps: String)    ## homme ou femme, quand on veut

const TABS := ["Graphismes", "Son", "Commandes", "Confort", "Famille", "Partie", "Infos", "Langue"]
const ORDRE := [7, 0, 1, 2, 3, 4, 5, 6]      ## du haut vers le bas : la langue d'abord, pour qui ne lit pas la nôtre
const VIE_PRIVEE := "World of Living Lands ne dresse aucun profil : ni compte, ni publicité, ni mesure d'audience. Ta partie solo, tes photos et ta liste d'amis restent sur ce téléphone.\nDans une partie privée, ton prénom, ton personnage et ce que tu fais sur l'île partent vers les téléphones de la partie : directement sur le même Wi-Fi, par un petit serveur quand vous êtes loin. Ce serveur garde la dernière copie de l'île, pour qu'elle reste ouverte ; il l'efface après 200 jours sans visite. Il ne garde aucun message.\nUn achat dans la Galerie des Merveilles se paie à Google, jamais au jeu : ni nom, ni carte ne passent par nous. Notre serveur garde seulement le reçu, rangé sous un numéro tiré au hasard, pour te rendre tes articles.\nDans la grande ville, on croise d'autres joueurs, avec des phrases toutes faites seulement.\nTout cela se coupe dans Famille.\nAutorisations demandées à Android : réseau et Wi-Fi pour jouer à plusieurs, vibreur pour les retours au toucher."
const NOUVEAUTES := "\nUne seule question part sur internet : quelques fois par jour au plus, l'écran titre demande à GitHub le numéro de la dernière version du jeu. Rien sur toi n'est envoyé, et cela se coupe juste au-dessus."
const AIDE := [
	["Le jeu saccade ou chauffe", "Le jeu s'allège tout seul au bout de quelques secondes. Pour aller plus loin : Réglages, Graphismes, un cran plus bas, 30 images par seconde, puis sans ombres."],
	["Un ami ne voit pas mon île", "Vérifiez que vous avez la même version, écrite en bas de l'écran titre, et le même Wi-Fi. Certains Wi-Fi publics séparent les téléphones : utilisez le partage de connexion de l'un de vous, ou « Je ne la vois pas » pour taper l'adresse."],
	["Je ne vois pas mon ami dans la grande ville", "Prenez tous les deux le paquebot, avec la même version et le même Wi-Fi : on se retrouve tout seuls, sans code, au bout de quelques secondes. Vérifiez aussi l'interrupteur « Rencontres dans la grande ville », dans Famille."],
	["J'ai rangé un objet et je ne le retrouve plus", "Il est dans ta réserve : ouvre le sac, onglet Réserve, ou le mode construction."],
	["Je veux changer de téléphone", "Réglages, Partie : « Copier ma partie », envoie-toi le fichier, puis « Reprendre une copie » sur le nouveau."],
]

var company := func() -> bool: return false     ## vrai quand des amis sont sur l'île : on fait confirmer avant de les renvoyer
var in_game := true
var first := 0                       ## l'onglet ouvert en arrivant

var _tabs: VBoxContainer
var _sc: ScrollContainer
var _list: VBoxContainer
var _tab := 0
var _erase_armed := false
var _import_armed := false


func _init(playing := true) -> void:
	super("Réglages", Vector2(1160, 650))
	in_game = playing


func _build() -> void:
	_tabs = VBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	body.add_child(_tabs)
	for i: int in ORDRE:
		var b := Bouton.pill(TABS[i], Color("#ece3f4"), "globe_net" if i == 7 else "", 25)
		b.icon_size = 34.0
		b.ink = Style.NUIT
		b.custom_minimum_size = Vector2(230, 60)
		b.set_meta("onglet", i)
		b.pressed.connect(func() -> void: _select(i))
		_tabs.add_child(b)
	_sc = Panneau.scroll()
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_list)
	_select(first)


func _layout() -> void:
	super()
	if _sc:
		_sc.position = Vector2(262, 0)
		_sc.size = Vector2(body.size.x - 262, body.size.y)


func _select(i: int) -> void:
	_tab = i
	_erase_armed = false
	_import_armed = false
	for k in _tabs.get_child_count():
		var b: Bouton = _tabs.get_child(k)
		var on: bool = b.get_meta("onglet") == i
		b.color = Style.CORAIL if on else Color("#ece3f4")
		b.ink = Color.WHITE if on else Style.NUIT
		b.queue_redraw()
	_sc.scroll_vertical = 0
	_fill()


func _fill() -> void:
	_list.add_theme_constant_override("separation", 14)
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	match _tab:
		0:
			_quality()
			_switch("Réglage automatique", "quality_auto")
			_text("Si l'image saccade, le jeu l'allège tout seul un moment, puis tout revient.")
			_choice("Images par seconde", "fps", ["30", "60"], [30, 60])
			_switch("Ombres", "shadows")
			_switch("Effets (pétales, lucioles…)", "effects")
			_switch("Afficher les images par seconde", "show_fps")
		1:
			_slider("Volume général", "vol_master")
			_slider("Musique", "vol_music")
			_slider("Ambiance", "vol_amb")
			_slider("Bruitages et voix", "vol_sfx")
		2:
			_choice("Déplacement", "control", ["Manette", "Les deux", "Toucher"], [1, 0, 2], "« Manette » : seul le rond fait marcher. « Toucher » : on appuie sur le sol pour y aller.")
			_slider("Vitesse de la caméra", "cam_speed", 0.4, 2.0)
			_switch("Inverser la caméra (haut / bas)", "cam_invert")
			_switch("Mode gaucher", "left_handed")
			_switch("Vibrations", "vibration")
		3:
			_choice("Taille du texte", "text_scale", ["Normale", "Grande", "Très grande"], [1.0, 1.15, 1.3])
			_switch("Réduire les mouvements de caméra", "reduce_motion")
			_switch("Pêche et filet simplifiés", "easy")
			_switch("Faim et soif (en solo et à plusieurs)", "faim")
			_switch("Me guider : des lumières jusqu'à la quête", "sentier")
			_switch("Tracer un chemin devant chaque bâtiment", "allees")
		4:
			_family()
		6:
			_infos()
		7:
			_languages()
		5:
			_text("Pas de compte à créer : ta partie s'enregistre toute seule sur ce téléphone, toutes les minutes et quand tu quittes. Une copie de secours est gardée à côté.")
			if in_game and Jeu.state.get("started", false):
				_who_am_i()
			if in_game:
				var b := Bouton.pill("Retour à l'écran titre", Style.LAVANDE, "maison", 26)
				var sure := [false]
				b.pressed.connect(func() -> void:
					if sure[0] or not company.call():
						quit_to_title.emit()
						return
					sure[0] = true
					b.set_text("Toucher encore : tes amis rentreront")
					Son.play("refus", -6.0))
				_list.add_child(b)
			_copies()
			if Jeu.has_save:
				var d := Bouton.pill("Effacer la partie", Color("#d86a6a"), "", 26)
				d.pressed.connect(func() -> void:
					if _erase_armed:
						erase_all.emit()
					else:
						_erase_armed = true
						d.set_text("Toucher encore pour tout effacer")
						Son.play("refus", -6.0))
				_list.add_child(d)


# --- copies de la partie ---------------------------------------------------------------------------------------------------

func _copies() -> void:
	## Garder sa partie ailleurs, ou la passer sur un autre téléphone.
	var say := func(t: String, l: Label) -> void:
		if is_instance_valid(l) and t != "":
			l.text = t
	if Jeu.has_save and not Jeu.away():
		var c := Bouton.pill("Copier ma partie", Style.MENTHE, "copier", 26)
		c.pressed.connect(func() -> void:
			var n := "living-lands_%s_jour%d.ile" % [String(Jeu.state.name).to_lower().validate_filename().replace(" ", "-"), int(Jeu.state.day)]
			Fichiers.save_as(n, Jeu.export_bytes(), "*.ile;Partie;application/octet-stream", say.bind(_list.get_node("Reponse"))))
		_list.add_child(c)
	if not in_game:
		var r := Bouton.pill("Reprendre une copie", Style.CIEL, "ranger", 26)
		r.pressed.connect(func() -> void:
			if Jeu.has_save and not _import_armed:
				_import_armed = true
				r.set_text("Remplacer la partie actuelle ? Toucher encore")
				return
			Fichiers.open_one("*.ile;Partie;application/octet-stream", func(b: PackedByteArray) -> void:
				if b.is_empty():
					return
				var why := Jeu.import_bytes(b)
				if why == "":
					restored.emit()
				else:
					Son.play("refus", -6.0)
					say.call(why, _list.get_node("Reponse"))))
		_list.add_child(r)
	var l := Style.label("Le fichier contient toute ton île : garde-le où tu veux." if Jeu.has_save else "Tu as une copie d'une ancienne partie ? Reprends-la ici.", 22, Style.NUIT_DOUX)
	l.name = "Reponse"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(l)


# --- famille ------------------------------------------------------------------------------------------------------------------

func _family() -> void:
	## Ce que les parents peuvent fermer, protégé ou non par un code. Le code reste en haut : on le voit sans faire défiler.
	if Relais.url() == "":
		_text("Rien sur internet : on ne joue à plusieurs que tout près, sur le même Wi-Fi. Pour entrer sur une île, il faut son code.")
	else:
		_list.add_theme_constant_override("separation", 8)
		_text("Pour entrer dans une partie privée, il faut toujours son code.")
	var on: bool = Settings.get_v("code_famille") != ""
	var b := Bouton.pill("Retirer le code famille" if on else "Protéger ces choix par un code", Style.LAVANDE, "cle", 26)
	b.pressed.connect(func() -> void:
		if on:
			_with_code(func() -> void:
				Settings.set_v("code_famille", "")
				_refill())
		else:
			var p := SaisiePanel.new("Nouveau code famille", "", "4 chiffres", 4, "Note-le : sans lui, ces choix restent comme ils sont.")
			p.digits = true
			p.check = func(t: String) -> String: return "" if RegEx.create_from_string("^[0-9]{4}$").search(t) else "Il faut quatre chiffres"
			p.written.connect(func(t: String) -> void:
				Settings.set_v("code_famille", Settings.family_code(t))
				_refill())
			add_child(p))
	_list.add_child(b)
	_guarded("Achats dans la Galerie des Merveilles", "achats")
	if Settings.get_v("achats"):
		_guarded("Demander le code à chaque achat", "achats_code")
		_choice("Plafond des achats, sur trente jours", "achats_max", ["Aucun", "10 €", "20 €", "50 €"], [0, 10, 20, 50], "", true)
		_text("Tout le jeu se joue sans payer. Les achats, en vrais euros, passent par Google Play." if Caisse.possible() else "Tout le jeu se joue sans payer. Ici, la caisse de la Galerie n'est pas ouverte : rien ne peut s'acheter.")
	_guarded("Multijoueur", "multi")
	if Relais.url() != "":
		_guarded("Parties privées par internet", "salon_internet")
		_text("Avec le code seulement. L'île est gardée sur le serveur du jeu ; sinon, même Wi-Fi.")
		if Settings.get_v("salon_internet"):
			_guarded("Visites entre amis", "ile_amis")
			_text("Un ami peut demander à venir sur l'île. Personne n'entre sans un « D'accord », et il ne peut rien prendre.")
	_guarded("Messages écrits entre amis", "ecrire")
	_text("Un filtre de mots veille. Sans eux, il reste les phrases toutes faites.")
	_guarded("Dessins des amis", "dessins")
	_text("Sur leurs tee-shirts et leurs objets, sur une île. Jamais en ville.")
	_guarded("Rencontres dans la grande ville", "ville_multi")
	_text("Même Wi-Fi, phrases toutes faites. À fermer sur un Wi-Fi public.")
	if Relais.url() != "" and Settings.get_v("ville_multi"):
		_guarded("Et aussi par internet", "ville_internet")
		_text("Des inconnus voient prénom, tenue et gestes. Rien d'autre.")
	_guarded("Bouton Discord", "discord")
	_text("Un lieu à part, hors du jeu, à partir de 13 ans. On y parle avec des inconnus.")
	var gone: int = Settings.get_v("bloques").filter(func(x: Variant) -> bool: return String(x).begins_with("v:")).size()
	if gone > 0:
		var again := Bouton.pill("Revoir les %d joueurs cachés en ville" % gone if gone > 1 else "Revoir le joueur caché en ville", Style.CIEL, "oeil", 26)
		again.pressed.connect(func() -> void:
			_with_code(func() -> void:
				Settings.set_v("bloques", Settings.get_v("bloques").filter(func(x: Variant) -> bool: return not String(x).begins_with("v:")))
				_refill()))
		_list.add_child(again)


func _guarded(t: String, key: String) -> void:
	var c := Interrupteur.new(t, bool(Settings.get_v(key)))
	c.toggled.connect(func(v: bool) -> void:
		if Settings.get_v("code_famille") == "":
			Settings.set_v(key, v)
			return
		_refill()                        # l'interrupteur revient en place tant que le code n'est pas donné
		_with_code(func() -> void:
			Settings.set_v(key, v)
			_refill()))
	_list.add_child(c)


func _with_code(then: Callable) -> void:
	with_code(self, then)


static func with_code(host: Node, then: Callable) -> void:
	## Fait ce qui est demandé, après le code famille si l'on en a choisi un.
	if Settings.get_v("code_famille") == "":
		then.call()
		return
	var p := SaisiePanel.new("Code famille", "", "4 chiffres", 4, "Demande-le à la personne qui l'a choisi.")
	p.digits = true
	p.masked = true
	p.check = func(t: String) -> String: return "" if Settings.family_code(t) == Settings.get_v("code_famille") else "Ce n'est pas le bon code"
	p.written.connect(func(_t: String) -> void: then.call())
	host.add_child(p)


# --- infos ----------------------------------------------------------------------------------------------------------------------

func _quality() -> void:
	## Qualité graphique et performances : trois grandes cartes, et celle qui va le mieux à ce téléphone.
	_head("Qualité graphique et performances")
	var best := Appareil.best()
	var now := int(Settings.get_v("quality"))
	var w: float = maxf(_sc.size.x - 24.0, 520.0)
	for k in Settings.QUALITY_NAMES.size():
		var t := Tuile.new(Vector2(w, 118), Settings.QUALITY_NAMES[k], Settings.QUALITY_TEXTS[k], Style.icon(["feuille", "soleil", "etoile"][k]), [Style.MENTHE, Style.CIEL, Style.LAVANDE][k])
		t.name = "Qualite%d" % k
		t.selected = k == now
		t.mark = "valider" if k == now else ""
		t.custom_minimum_size.y = maxf(118.0, t.needed(w))
		t.pressed.connect(_pick_quality.bind(k))
		_list.add_child(t)
	_text("Conseillé pour ton téléphone : %s. (%s)" % [Settings.QUALITY_NAMES[best], Appareil.text()])


func _pick_quality(k: int) -> void:
	if k == int(Settings.get_v("quality")):
		return
	if k == 2 and Appareil.best() < 2:
		var q := Question.new("Passer en Ultra ?", "C'est le plus beau, mais ton téléphone risque de chauffer et de ralentir. Tu pourras revenir en Normal quand tu veux.", "Passer en Ultra", "Rester comme ça")
		q.answered.connect(func(yes: bool) -> void:
			if yes:
				_set_quality(k))
		get_parent().add_child(q)
		return
	_set_quality(k)


func _set_quality(k: int) -> void:
	## Tout de suite, sans recharger : l'herbe repousse autour du joueur, le reste change à l'image suivante.
	Settings.allege.reset()
	Settings.set_v("quality", k)
	Son.play("ui_valider", -6.0)
	_refill()


func _head(t: String) -> void:
	_list.add_child(Style.label(t, 27, Style.NUIT, Style.F_SOUS))


func _infos() -> void:
	_head("Un souci ?")
	for a: Array in AIDE:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		_list.add_child(v)
		v.add_child(Style.label(a[0], 23, Style.NUIT, Style.F_FORT))
		var l := Style.label(a[1], 22, Style.NUIT_DOUX)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var b := Bouton.pill("Copier le rapport technique", Style.CIEL, "copier", 25)
	b.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(report())
		b.set_text("Copié : colle-le dans ton message"))
	_list.add_child(b)
	if Communaute.shown():
		_head("Les autres joueurs")
		_text("Le serveur Discord du jeu : idées, captures, rendez-vous dans la grande ville. À partir de 13 ans.")
		_list.add_child(Communaute.button(self))
	if MiseAJour.possible():
		_updates()
	_head("Notifications")
	_text("Le jeu n'en envoie aucune. L'île ne se fâche pas quand on l'oublie.")
	_head("Vie privée")
	_text(VIE_PRIVEE + (NOUVEAUTES if MiseAJour.possible() else ""))
	_head("Mentions légales")
	_text("%s, version %s. Musiques, sons, modèles, personnages et textes originaux, créés pour ce jeu. Polices Fredoka et Nunito (licence OFL). Moteur Godot (licence MIT)." % [Style.game_name(), ProjectSettings.get_setting("application/config/version")])
	var li := Bouton.pill("Lire les licences", Style.SABLE, "livre", 25)
	li.ink = Style.NUIT
	li.pressed.connect(func() -> void: add_child(TextePanel.new("Licences", licences())))
	_list.add_child(li)


func _updates() -> void:
	## Nouvelles versions : être prévenu ou non, chercher tout de suite, télécharger.
	_head("Mises à jour")
	var c := Interrupteur.new("Me prévenir d'une nouvelle version", bool(Settings.get_v("nouveautes")))
	c.toggled.connect(func(v: bool) -> void:
		Settings.set_v("nouveautes", v)
		_refill())
	_list.add_child(c)
	if not Settings.get_v("nouveautes"):
		return
	var v := MiseAJour.known()
	var b := Bouton.pill("Télécharger la version %s" % MiseAJour.short(v) if v != "" else "Chercher maintenant", Style.MENTHE, "telecharger" if v != "" else "recherche", 25)
	b.name = "Version"
	b.pressed.connect(func() -> void:
		if MiseAJour.known() != "":
			with_code(self, MiseAJour.open_download)
			return
		b.enabled = false
		b.set_text("Je regarde…")
		var m := MiseAJour.new()
		add_child(m)
		m.answered.connect(func(ok: bool) -> void:
			m.queue_free()
			b.enabled = true
			var n := MiseAJour.known()
			b.set_text("Télécharger la version %s" % MiseAJour.short(n) if n != "" else ("Tu as la dernière version" if ok else "Pas de réponse, réessaie plus tard")))
		m.ask())
	_list.add_child(b)
	_text("La nouvelle version s'installe par-dessus celle-ci : ta partie reste en place, il n'y a rien à supprimer.")


static func report() -> String:
	## Ce qu'il faut savoir pour comprendre un problème. Aucune donnée personnelle.
	var s := DisplayServer.window_get_size()
	return "\n".join(["%s %s" % [Style.game_name(), ProjectSettings.get_setting("application/config/version")], "%s %s, %s" % [OS.get_name(), OS.get_version(), OS.get_model_name()], "%s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()],
		"écran %d x %d, qualité %s%s, %d images par seconde demandées, %d obtenues" % [s.x, s.y, Settings.QUALITY_NAMES[int(Settings.get_v("quality"))], " (automatique)" if Settings.get_v("quality_auto") else "", int(Settings.get_v("fps")), int(Engine.get_frames_per_second())],
		"mémoire %d Mo, jour %d, niveau %d" % [OS.get_static_memory_usage() / 1048576, int(Jeu.state.day), Jeu.level()]])


static func licences() -> String:
	var out := "Polices\n\nFredoka : Copyright The Fredoka Project Authors. Nunito : Copyright The Nunito Project Authors. SIL Open Font License 1.1, scripts.sil.org/OFL\n\nMoteur de jeu\n\n" + Engine.get_license_text() + "\n\nBibliothèques utilisées par le moteur\n"
	for c: Dictionary in Engine.get_copyright_info():
		out += "\n%s (%s)" % [c.name, ", ".join(c.parts.map(func(p: Dictionary) -> String: return p.license))]
	return out


func _text(t: String) -> void:
	var l := Style.label(t, 22, Style.NUIT_DOUX)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(l)


func _choice(t: String, key: String, names: Array, vals: Array, help := "", guarded := false) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(Style.label(t, 26, Style.NUIT, Style.F_SOUS))
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 10)
	h.add_theme_constant_override("v_separation", 8)
	for i in names.size():
		var b := Bouton.pill(names[i], Style.MENTHE, "", 24)
		var on: bool = Settings.get_v(key) == vals[i]
		b.color = Style.MENTHE if on else Color("#e9e2d3")
		b.ink = Color.WHITE if on else Style.NUIT
		b.pressed.connect(func() -> void:
			var set_it := func() -> void:
				Settings.choose(key, vals[i])
				_refill()
			if guarded:
				_with_code(set_it)
			else:
				set_it.call())
		h.add_child(b)
	v.add_child(h)
	_list.add_child(v)
	if help != "":
		_text(help)


func _who_am_i() -> void:
	## Son personnage : un homme ou une femme. On change quand on veut, et l'on retrouve sa tenue de chaque côté.
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.add_child(Style.label("Ton personnage", 26, Style.NUIT, Style.F_SOUS))
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 10)
	for c: String in Avatar.CORPS:
		var b := Bouton.pill({"h": "Un homme", "f": "Une femme"}[c], Style.MENTHE, "", 24)
		b.name = "Corps_" + c
		var on := Jeu.corps() == c
		b.color = Style.MENTHE if on else Color("#e9e2d3")
		b.ink = Color.WHITE if on else Style.NUIT
		b.pressed.connect(func() -> void:
			if Jeu.corps() != c:
				body_chosen.emit(c)
				_refill())
		h.add_child(b)
	v.add_child(h)
	_list.add_child(v)
	_text("Change quand tu veux. Ta coiffure et ta tenue t'attendent de chaque côté, et tu ne vois que les vêtements faits pour ton personnage.")


func _languages() -> void:
	## Chaque langue est écrite dans la sienne : on retrouve toujours son chemin.
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 12)
	h.add_theme_constant_override("v_separation", 12)
	for c: String in Langue.ready_ones():
		var b := Bouton.pill(Langue.LANGUES[c], Style.MENTHE, "", 28)
		b.name = "Langue_" + c
		b.custom_minimum_size = Vector2(250, 80)
		var on := c == Langue.code()
		b.color = Style.MENTHE if on else Color("#e9e2d3")
		b.ink = Color.WHITE if on else Style.NUIT
		b.pressed.connect(func() -> void:
			if c == Langue.code() or Langue.reading():
				return
			for other: Bouton in h.get_children():       # le choix se voit tout de suite, la page suit
				other.color = Style.MENTHE if other == b else Color("#e9e2d3")
				other.ink = Color.WHITE if other == b else Style.NUIT
				other.queue_redraw()
			Settings.speak(c, _refill))
		h.add_child(b)
	_list.add_child(h)
	_text("Tout change tout de suite, et ta partie reste la même. Tu peux jouer avec quelqu'un qui a choisi une autre langue.")


func _refill() -> void:
	var y := _sc.scroll_vertical
	_fill()
	await get_tree().process_frame
	_sc.scroll_vertical = y


func _switch(t: String, key: String) -> void:
	var c := Interrupteur.new(t, bool(Settings.get_v(key)))
	c.toggled.connect(func(v: bool) -> void: Settings.choose(key, v))
	_list.add_child(c)


func _slider(t: String, key: String, a := 0.0, b := 1.0) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.add_child(Style.label(t, 26, Style.NUIT, Style.F_SOUS))
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = 0.05
	s.value = float(Settings.get_v(key))
	s.custom_minimum_size = Vector2(420, 60)
	s.scrollable = false
	s.value_changed.connect(func(x: float) -> void: Settings.set_v(key, x))
	v.add_child(s)
	_list.add_child(v)
