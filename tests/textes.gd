extends "res://tests/singe.gd"
## Ouvre toutes les fenêtres, onglet par onglet, aux trois tailles de texte, et signale chaque texte coupé ou qui dépasse.
## godot --headless --fixed-fps 20 --path . res://tests/textes.tscn [-- largeur=1600 langue=en]

var seen := {}
var where := ""
var looked := 0
var _crowd: Callable                    ## vrai : deux joueurs de passage au nom très long
var _web: Callable                      ## vrai : une adresse de serveur, qui n'est jamais appelée


func _ready() -> void:
	Porte.web_off = true                 # un essai ne va jamais frapper au vrai serveur
	NeufPanel.muted = true               # ni lire « Quoi de neuf ? » à chaque passage par le titre
	Visiteurs.film = false
	Themes.force = "aucun"               # ni dépendre de la date du jour
	alone = true
	var w := 1600
	var only := ""                       # « fenetre=corps+maison_ » : seulement les fenêtres dont le nom contient l'un de ces mots
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fenetre="):
			only = a.trim_prefix("fenetre=")
		if a.begins_with("largeur="):
			w = int(a.trim_prefix("largeur="))
		elif a.begins_with("langue="):
			Langue.choose(a.trim_prefix("langue="))
	_t0 = Time.get_ticks_msec()
	Settings.values.quality = 0
	Settings.values.quality_auto = false
	Jeu.slot = "_textes"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	get_window().size = Vector2i(w, 720)
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 120.0)
	for e: float in [1.0, 1.15, 1.3]:
		_size(e)
		where = "titre x%.2f" % e
		main._show_title()
		await pause(0.6)
		scan()
	where = "creation x1.30"
	await press_text("Nouvelle partie")
	await wait(func(): return main._creator != null and main.voile.is_open(), 60.0)
	await pause(0.6)
	scan()
	for ic: String in ["cheveux", "tshirt", "chaussure", "chapeau", "lunettes"]:
		var b := button(func(x: Bouton) -> bool: return x.icon == (Style.icon(ic) if ResourceLoader.exists("res://assets/icons/%s.png" % ic) else null) and x.icon != null)
		if b:
			await press_node(b)
			await pause(0.3)
			scan()
	_size(1.0)
	await e_vitrine()
	var t := Time.get_ticks_msec()
	while not playing() and Time.get_ticks_msec() - t < 60000:
		await get_tree().process_frame
	await pause(1.5)
	var windows := _windows()
	for e: float in [1.0, 1.15, 1.3]:
		_size(e)
		for k: String in windows:
			if only != "" and not Array(only.split("+")).any(func(o: String) -> bool: return o in k):
				continue
			where = "%s x%.2f" % [k, e]
			var p: Panneau = windows[k].call()
			if p == null:
				continue
			if p != main.panel:              # quelques fenêtres s'ouvrent elles-mêmes
				main._open_panel(p)
			await pause(0.7)
			await _tabs()
			if k.begins_with("mes_amis"):
				Relais.address = ""
				Porte.web_off = true
			if k == "joueur":
				_crowd.call(false)
			elif k == "question_internet":
				_web.call(false)
			for n in 4:
				if main.panel == null:
					break
				main._go_back()
				await pause(0.4)
		for mine: bool in [true, false]:
			where = "attente x%.2f" % e
			var w_ := AttenteRecre.new()
			main.layer.add_child(w_)
			w_.show_room({"g": "cache", "r": 2}, mine, ["Maximilienne", "Bartholomée", "Mirabelle", "Clémentine"] if mine else ["Maximilienne"])
			await pause(0.3)
			scan()
			w_.queue_free()
		where = "carte x%.2f" % e
		main.box.open("Clapotine", Style.LAVANDE, 3)
		main.box.say("Pour la réveiller, il faut lui raconter la mer. Tu m'apportes trois coquillages ? La plage en est pleine.", [{"t": "Bien sûr, j'y cours tout de suite !"}, {"t": "Parle-moi de la fête"}, {"t": "Offrir un cadeau"}, {"t": "Rester discuter un moment"}, {"t": "À bientôt"}])
		await pause(0.4)
		main.box.tap()
		await pause(0.8)
		where = "dialogue x%.2f" % e
		scan()
		var ch := main.box._choices.get_global_rect()
		var pa := main.box._panel.get_global_rect()
		var all := get_viewport().get_visible_rect()
		if main.box._choices.get_child_count() != 5 or ch.end.y > pa.position.y or ch.position.y < 0.0 or ch.position.x < 0.0 or ch.end.x > all.end.x:
			_note("reponses mal placees %s, bulle %s" % [ch, pa], "cinq reponses")
		if main.box._text.get_line_count() * main.box._text.get_line_height() + 42.0 > pa.size.y:
			_note("replique plus haute que la bulle", main.box._text.text)
		if main.box._text.get_theme_font_size("font_size") != roundi(32.0 * e):
			_note("la taille du texte ne change pas aussitot", "dialogue")
		main.box.close()
		await pause(0.4)
		where = "carte x%.2f" % e
		await press_icon("carte")
		await pause(0.7)
		scan()
		main._go_back()
		await pause(0.5)
		where = "construire x%.2f" % e
		await press_icon("construire")
		await pause(0.8)
		await _tabs()
		for n in 3:
			if main.chantier.active:
				main._go_back()
				await pause(0.5)
	await check("%d textes regardes, %d qui debordent" % [looked, seen.size()], seen.is_empty())
	Jeu.erase()
	if not Style.lost.is_empty():
		ko += 1
		log_line("ECHEC des pictogrammes manquent : %s" % [Style.lost])
	log_line("RESULTAT reussis=%d echecs=%d duree=%d s" % [ok, ko, (Time.get_ticks_msec() - _t0) / 1000])
	log_line("PARCOURS_FINI")
	get_tree().quit(1 if ko > 0 else 0)


func _windows() -> Dictionary:
	## Toutes les fenêtres du jeu, prêtes à être ouvertes l'une après l'autre.
	Jeu.state.courrier.append({"de": "aubin", "jour": 1, "lu": false, "n": 1, "objet": "banc", "titre": "Une lettre pour toi", "texte": "Cher Mika,\nVoici un petit mot."})
	var fun: Plaisirs = main.systems.filter(func(s: Systeme) -> bool: return s is Plaisirs)[0]
	var crowd := func(yes: bool) -> void:
		# deux joueurs de passage, au nom le plus long possible
		main.share.town.on = yes
		main.share.friends = {2: {"nom": "Maximilienne", "etat": "joue"}, 3: {"nom": "Léo", "etat": "joue"}} if yes else {}
	var finish := func(l: Array, won: bool) -> Panneau:
		return ArriveePanel.new(range(6).map(func(k: int) -> Array: return [k + 1, "Maximilienne", 72.4 + k * 0.7, k == (0 if won else 4)]), {"pts": 132, "gagne": won, "lignes": l})
	var pals := func(view: String) -> Panneau:
		# trois amis au nom le plus long possible ; l'adresse ne mène nulle part
		Relais.address = "wss://essai/ville"
		Porte.web_off = false
		Settings.set_v("contacts", {"BCDFGHJKMN": {"nom": "Maximilienne", "droit": 1, "bloque": false, "vu": 3}, "CDFGHJKMNP": {"nom": "Bartholomée", "droit": 3, "bloque": false, "vu": 2}, "DFGHJKMNPQ": {"nom": "Léo", "droit": 1, "bloque": true, "vu": 1}})
		return AmisPanel.new(main.share, view)
	var web := func(yes: bool) -> void:
		Relais.address = "wss://essai/ville" if yes else ""       # rien n'est appelé : personne n'est en ville
	var herd := func(page: String) -> Panneau:
		# une place libre au poulailler et à la bergerie, pour lire aussi cette fiche-là
		for s: String in ["poule", "mouton"]:
			for k: String in Ferme.store().keys():
				if Ferme.store()[k].e == s and Ferme.room_left_in(Ferme.owner(k)) == 0:
					Ferme.store().erase(k)
					break
		var p := AnimauxPanel.new(page)
		p.main_ = main
		return p
	var home := func(s: String) -> String: return Ferme.homes().filter(func(id: String) -> bool: return Ferme.species_of(id) == s)[0]
	var kiosk := func(g: String, busy: bool) -> Panneau:
		crowd.call(busy)
		Recre.mine()["jeu"] = g
		return RecrePanel.new(main.recess)
	var result := func(g: Dictionary) -> Panneau: return ConcertPanel.new(g)
	var long := [["equipe", "Les Soleils gagnent"], ["pinceau", "44 % de la place pour vous, 38 % pour eux"], ["amis", "Entre amis : un quart de plus"], ["chrono", "Déjà 5 parties aujourd'hui : on joue pour le plaisir"], ["etoile", "72 étoiles de récré sur 72"], ["cadeau", "Cadeau du kiosque : Tapis des quatre réponses"]]
	var windows := {
		"recre_cherche": kiosk.bind("cherche", false), "recre_cache": kiosk.bind("cache", false), "recre_couleurs": kiosk.bind("couleurs", true), "recre_fanions": kiosk.bind("fanions", true),
		"recre_resultat": result.bind({"nom": "Cache-cache : je me cache, difficile", "etoiles": 3, "record": true, "part": 1.0, "piecettes": 206, "lignes": long, "non": "Terminer", "mot": "du temps bien caché"}),
		"fanions_resultat": result.bind({"nom": "Les fanions, difficile", "etoiles": 2, "record": true, "part": 0.6, "gros": "3 à 2", "piecettes": 141, "lignes": long.slice(0, 4), "non": "Terminer", "mot": ""}),
		"recre_soleil": kiosk.bind("soleil", true), "recre_quiz": kiosk.bind("quiz", false), "recre_peche": kiosk.bind("peche", false), "recre_parade": kiosk.bind("parade", true),
		"quiz_resultat": result.bind({"nom": "Le grand quiz, difficile", "etoiles": 3, "record": true, "part": 1.0, "gros": "Dernier debout !", "piecettes": 412, "non": "Terminer", "mot": "",
			"lignes": [["coupe", "1. Maximilienne, 12 bonnes réponses"], ["medaille", "2. Bartholomée, 11 bonnes réponses"], ["chrono", "C'est l'heure : tout compte double"], ["amis", "Entre amis : un quart de plus"], ["etoile", "72 étoiles de récré sur 72"], ["cadeau", "Cadeau du kiosque : Petit char de la parade"]]}),
		"char": func() -> Panneau: return CharPanel.new(main),
		"labyrinthe": func() -> Panneau: return main.defis.panel_of("labyrinthe", []), "defi_parcours": func() -> Panneau: return main.defis.panel_of("parcours", []), "defi_arene": func() -> Panneau: return main.defis.panel_of("arene", []),
		"defi_stade": func() -> Panneau: return main.defis.panel_of("stade", []), "defi_manoir": func() -> Panneau: return main.defis.panel_of("manoir", []),
		"marche_acheter": func() -> Panneau: return MarchePanel.new(main.bazaar, "h2", "acheter"),
		"marche_chez_un_joueur": func() -> Panneau:
			main.bazaar.stalls = [{"id": "0123456789abcdef01234567", "nom": "Maximilienne-Bérengère", "lots": [[7, "c_confiture_fraise" if Marche.goods().has("c_confiture_fraise") else "tomate", 20, 56, 0]]}]
			return MarchePanel.new(main.bazaar, "0123456789abcdef01234567", "acheter"),
		"marche_mon_etal": func() -> Panneau:
			Marche.mine().merge({"vendus": 1204, "gagne": 48210, "ici": [[1, "tomate", 20, 56, roundi(Clock.now())], [2, "tomate", 4, 30, roundi(Clock.now())]]}, true)
			return MarchePanel.new(main.bazaar, "", "etal"),
		"marche_place_libre": func() -> Panneau:
			Marche.mine().merge({"vendus": 1204, "gagne": 48210, "ici": []}, true)
			return MarchePanel.new(main.bazaar, "", "etal"),
		"marche_vendre": func() -> Panneau:
			Jeu.add_item("tomate", 40, true)
			return MarchePanel.new(main.bazaar, "", "vendre"),
		"scene": func() -> Panneau:
			crowd.call(false)
			return ScenePanel.new(main.band),
		"concert": result.bind({"nom": "La Danse des Lampions", "etoiles": 3, "record": true, "part": 0.97, "piecettes": 225, "lignes": [["note", "112 parfaits, 14 bien, 12 manquées"], ["eclat", "48 notes à la suite"], ["amis", "À 5 sur scène : moitié plus"], ["chrono", "Déjà 4 concerts aujourd'hui : on joue pour le plaisir"], ["etoile", "45 étoiles de scène sur 45"], ["etoile", "3 étoiles d'or pour le Palais des Jeux"], ["cadeau", "Cadeau du groupe : Disque d'étoiles"]]}),
		"metier_service": func() -> Panneau: return main.jobs.ranks("service", {}), "metier_bouquets": func() -> Panneau: return main.jobs.ranks("bouquets", {}), "metier_tournee": func() -> Panneau: return main.jobs.ranks("tournee", {}),
		"bouquets": func() -> Panneau: return BouquetsPanel.new(2),
		"affiche": func() -> Panneau: return AffichePanel.new(main, ""),
		"neuf": func() -> Panneau: return NeufPanel.new(),
		"corps": func() -> Panneau: return CorpsPanel.new(),
		"lettre_recre": func() -> Panneau:
			Courrier.deliver(Affiche.LETTRES[0][1], Affiche.LETTRES[0][2], Courrier.fill(Affiche.LETTRES[0][3]))
			return CourrierPanel.new(),
		"bateau_prix": func() -> Panneau:
			Vehicules.store().a.erase("bateau")
			return BateauPanel.new(),
		"bateau_a_moi": func() -> Panneau:
			Vehicules.store().a["bateau"] = 0
			var p := BateauPanel.new()
			p.sel = "3"
			return p,
		"carnet_bord": func() -> Panneau:
			for id: String in Large.plan().ilots:
				Jeu.state.stats["ilot_" + id] = 1
			Jeu.state.stats["tours_mer"] = 12
			Jeu.state.stats["bouteilles"] = 108
			Navigation.store().record = 3754.2
			var p := BateauPanel.new("carnet")
			p.sel = "ilot:phare"
			return p,
		"carnet_poisson": func() -> Panneau:
			Jeu.discover("p_ruban", 812.5)
			var p := BateauPanel.new("carnet")
			p.sel = "p_ruban"
			return p,
		"carte_mer": func() -> Panneau:
			var p := CartePanel.new()
			p.sea = main.sea.on_map()
			p.show_sea(true)
			return p,
		"compagnons": herd.bind("compagnons"), "ferme": herd.bind("ferme"),
		"dessins": func() -> Panneau: return DessinsPanel.new(), "dessins_choix": func() -> Panneau: return DessinsPanel.new("Chevalet : quel dessin ?", "Mettre ici", ""),
		"dessins_debut": func() -> Panneau:
			Jeu.state.motifs.liste = []
			return DessinsPanel.new(),
		"dessin": func() -> Panneau: return DessinPanel.new(), "dessin_vu": func() -> Panneau: return DessinVuPanel.new(Db.motifs.modeles[1].d, "Le dessin de Maximilienne"),
		"plan_grotte": func() -> Panneau: return PlanGrottePanel.new("lac"),
		"plan_grotte_debut": func() -> Panneau:
			Jeu.state.grotte.salles = ["seuil", "galerie"]
			Jeu.monde.grotte.erase("lune")
			return PlanGrottePanel.new("galerie"),
		"fresque": func() -> Panneau:
			Jeu.monde.grotte.erase("k_echo")
			return FresquePanel.new(),
		"fresque_entiere": func() -> Panneau:
			for k: String in Cavernes.CHESTS.values():
				Jeu.monde.grotte[k] = 1
			Jeu.monde.grotte["lune"] = 1
			Jeu.state.grotte.salles = Grotte.NAMES.duplicate()
			return FresquePanel.new(),
		"dragonnet": func() -> Panneau: return CompagnonPanel.new(-1, "dragonnet"),
		"compagnon": func() -> Panneau: return CompagnonPanel.new(), "compagnon_allure": func() -> Panneau: return CompagnonPanel.new(0),
		"poule": func() -> Panneau: return BetePanel.new(home.call("poule")), "mouton": func() -> Panneau: return BetePanel.new(home.call("mouton")),
		"paquebot": func() -> Panneau: return main.city.departures(),
		"mille_tiroirs": func() -> Panneau: return BoutiquePanel.new("mille_tiroirs"), "paillette": func() -> Panneau: return BoutiquePanel.new("paillette"), "casserole": func() -> Panneau: return BoutiquePanel.new("casserole"),
		"octave": func() -> Panneau: return BoutiquePanel.new("octave"), "verriere": func() -> Panneau: return BoutiquePanel.new("verriere"),
		"palais": func() -> Panneau: return fun._games(), "lots": func() -> Panneau: return fun._prizes(), "annonces": func() -> Panneau: return fun._board(),
		"joueurs": func() -> Panneau: return JoueursPanel.new(main.share),
		"joueurs_la": func() -> Panneau:
			crowd.call(true)
			return JoueursPanel.new(main.share),
		"joueur": func() -> Panneau: return AmiPanel.new(main.share, 2),
		"joueurs_internet": func() -> Panneau:
			web.call(true)
			main.share.link = main.share.web
			return JoueursPanel.new(main.share),
		"joueurs_fermes": func() -> Panneau:
			main.share.link = main.share.wifi
			return JoueursPanel.new(main.share),
		"reglages_internet": func() -> Panneau: return ReglagesPanel.new(),
		"question_internet": func() -> Panneau: return Ville.web_notice(),
		"sac": func() -> Panneau: return SacPanel.new(), "cadeau": func() -> Panneau: return SacPanel.new(true),
		"etabli": func() -> Panneau: return EtabliPanel.new("etabli"), "cuisine": func() -> Panneau: return EtabliPanel.new("cuisine"),
		"boutique": func() -> Panneau: return BoutiquePanel.new("boutique"), "jardinerie": func() -> Panneau: return BoutiquePanel.new("jardinerie"),
		"couture": func() -> Panneau: return BoutiquePanel.new("couture"), "marche": func() -> Panneau: return BoutiquePanel.new("marche"),
		"cafe": func() -> Panneau: return BoutiquePanel.new("cafe") if Commerce.SHOPS.has("cafe") else null,
		"atelier": func() -> Panneau: return BoutiquePanel.new("atelier") if Commerce.SHOPS.has("atelier") else null,
		"carnet": func() -> Panneau: return CarnetPanel.new(), "calendrier": func() -> Panneau: return CalendrierPanel.new(),
		"collections": func() -> Panneau: return CollectionsPanel.new(), "courrier": func() -> Panneau: return CourrierPanel.new(),
		"habitants": func() -> Panneau: return HabitantsPanel.new(), "succes": func() -> Panneau: return SuccesPanel.new(),
		"quetes": func() -> Panneau: return QuetesPanel.new(), "quetes_lieux": func() -> Panneau: return QuetesPanel.new("lieux"), "quetes_pas": func() -> Panneau: return QuetesPanel.new("pas"), "quetes_jour": func() -> Panneau: return QuetesPanel.new("jour"), "quetes_finies": func() -> Panneau: return QuetesPanel.new("finies"), "potager": func() -> Panneau: return PotagerPanel.new(), "cultures": func() -> Panneau: return PotagerPanel.new("", "cultures"), "produits": func() -> Panneau: return PotagerPanel.new("", "produits"), "conserve": func() -> Panneau: return EtabliPanel.new("conserve"), "plans": func() -> Panneau: return MaisonPanel.new(), "livres": func() -> Panneau: return LivresPanel.new(),
		"mairie": func() -> Panneau: return MairiePanel.new(), "musee": func() -> Panneau: return MuseePanel.new(),
		"places": func() -> Panneau: return PlacesPanel.new(main.systems.filter(func(s: Systeme) -> bool: return s is Residents)[0]), "profil": func() -> Panneau: return ProfilPanel.new(),
		"phrases": func() -> Panneau: return PhrasesPanel.new(main.share), "amis": func() -> Panneau: return AmisPanel.new(main.share),
		"vehicules": func() -> Panneau: return VehiculesPanel.new(), "reglages": func() -> Panneau: return ReglagesPanel.new(),
		"date": func() -> Panneau: return DatePanel.new(), "album": func() -> Panneau: return AlbumPanel.new(),
		"donjon_ferme": func() -> Panneau: return Question.new("Il faut recommencer", "Trois chutes : le donjon s'est refermé. On repart de la première salle. Tu gardes tes %d piécettes." % 148, "Recommencer", "Plus tard"),
		"question": func() -> Panneau: return Question.new("Revenir au menu ?", "Ta partie est enregistrée. Tu retrouveras ton île telle que tu la laisses.", "Revenir au menu", "Rester sur l'île"),
	}
	# la Galerie des Merveilles, les maisons de défis, l'aéroport, les petits jeux, et ce qui s'ouvre une fois de temps en temps
	var gallery: Merveilles = main.systems.filter(func(s: Systeme) -> bool: return s is Merveilles)[0]
	for tab: String in ["pieces", "vetements", "compagnons", "meubles", "objets"]:
		windows["galerie_" + tab] = func() -> Panneau:
			var p := GaleriePanel.new(tab)
			p.caisse = gallery.caisse
			return p
	for h: String in ["parcours", "arene", "manoir"]:
		windows["defi_" + h] = func() -> Panneau:
			main.defis.choose(h)
			return main.panel
	for h: String in ["arene", "manoir"]:
		windows["points_" + h] = func() -> Panneau:
			main.defis.open_shop(h)
			return main.panel
	# --- la 0.27 : les maisons de la grande ville, leur boutique, le grand panneau, l'ascenseur et le chantier
	for h: String in Maisons.INFO:
		if Maisons.INFO[h].has("cartes"):
			windows["maison_" + h] = func() -> Panneau: return main.defis.panel_of(h, [])
		if not Defis.prizes(h).is_empty():
			windows["points_" + h] = func() -> Panneau:
				main.defis.open_shop(h)
				return main.panel
	for t: Array in VillePanel.PAGES:
		windows["ville_" + String(t[0])] = func() -> Panneau: return VillePanel.new(main, t[0])
	windows["ascenseur"] = func() -> Panneau:
		var p := AscenseurPanel.new()
		p.flats = main.flats
		return p
	windows["monument"] = func() -> Panneau:
		var p := MonumentPanel.new()
		p.site = main.site
		return p
	windows.merge({
		"jeux_avion": func() -> Panneau:
			main.flight.choose()
			return main.panel,
		"hangar": func() -> Panneau: return AvionPanel.new(main.flight),
		"cargo": func() -> Panneau: return BoutiquePanel.new("cargo"), "etoffes": func() -> Panneau: return BoutiquePanel.new("etoffes"), "marche_grisou": func() -> Panneau: return BoutiquePanel.new("boutique"),
		"symbole": func() -> Panneau: return SymbolePanel.new(5), "graines": func() -> Panneau: return GrainesPanel.new(4), "repas": func() -> Panneau: return RepasPanel.new(),
		"registre": func() -> Panneau: return RegistrePanel.new(main), "chapeaux": func() -> Panneau: return ChapeauxPanel.new(), "melodie": func() -> Panneau: return MelodiePanel.new(),
		"pluie": func() -> Panneau: return PluiePanel.new(), "paires": func() -> Panneau: return PairesPanel.new(), "confiance": func() -> Panneau: return ConfiancePanel.new("aurore"),
		"offrande": func() -> Panneau: return OffrandePanel.new(main.clouds), "page": func() -> Panneau: return PagesPanel.new(String(Db.livres.keys()[0])),
		"pancarte": func() -> Panneau: return LecturePanel.new("Pancarte", Db.dialogues.panneau), "licences": func() -> Panneau: return TextePanel.new("Licences", ReglagesPanel.licences()),
		"code_famille": func() -> Panneau: return SaisiePanel.new("Nouveau code famille", "", "4 chiffres", 4, "Note-le : sans lui, ces choix restent comme ils sont."),
		"reglages_langue": func() -> Panneau:
			var p := ReglagesPanel.new()
			p.first = 7
			return p,
		"reglages_partie": func() -> Panneau:
			var p := ReglagesPanel.new()
			p.first = 5
			return p,
		"reglages_famille": func() -> Panneau:
			var p := ReglagesPanel.new()
			p.first = 4
			return p,
		"reglages_infos": func() -> Panneau:
			var p := ReglagesPanel.new()
			p.first = 6
			return p,
		# --- la 0.24 : le circuit, le garage, la liste d'amis, le classement mondial
		"circuits": func() -> Panneau:
			main.skates.choose()
			return main.panel,
		"arrivee_cent": func() -> Panneau: return finish.call([["voiture", "Cent victoires : la voiture de course est à toi !"], ["coupe", "Première place : 50"], ["etoile", "12 étoiles attrapées"], ["chrono", "Nouveau record : 1:12.4, +10"], ["eclat", "Grand Prix : tout compte double"], ["sac_dos", "Tu as maintenant 12480 points"]], true),
		"arrivee": func() -> Panneau: return finish.call([["coupe", "Cinquième place : 10"], ["etoile", "12 étoiles attrapées"], ["chrono", "Nouveau record : 1:12.4, +10"], ["eclat", "Grand Prix : tout compte double"], ["sac_dos", "Tu as maintenant 12480 points"], ["moto", "99 victoires sur 100 pour gagner la moto"]], false),
		"garage_fiche": func() -> Panneau: return VehiculesPanel.new("tandem", true),
		"mes_amis": func() -> Panneau: return pals.call("carnet"), "mes_amis_ajouter": func() -> Panneau: return pals.call("ajouter"), "mes_amis_demande": func() -> Panneau: return pals.call("demande"),
		"mes_amis_fermes": func() -> Panneau: return AmisPanel.new(main.share, "carnet"),
		"classement_monde": func() -> Panneau:
			var one := func(k: int) -> Array: return ["%024x" % k, k, "Maximilienne", 128, 87, 20450 - k * 131]
			main.hall.lists = {"solo": {"joueurs": 128450, "tete": range(1, 12).map(one), "moi": one.call(1204), "autour": range(1201, 1208).map(one)}, "ile": {"joueurs": 0, "tete": [], "moi": [], "autour": []}}
			return PalmaresPanel.new(main.hall),
		"classement_detail": func() -> Panneau:
			var q := PalmaresPanel.new(main.hall)
			q.detail = true
			return q,
	})
	_crowd = crowd
	_web = web
	return windows


func _tabs() -> void:
	## La fenêtre telle qu'elle s'ouvre, puis chaque onglet et quelques fiches.
	scan()
	var done := {}
	for turn in 16:
		if main.panel == null and not main.chantier.active:
			return
		var l := usable().filter(func(b: Bouton) -> bool: return b.text == "" and b.icon and not done.has(b.icon.resource_path) and b.icon.resource_path.get_file() not in ["fermer.png", "corbeille.png", "partager.png", "reglages.png", "carnet.png", "carte.png", "sac_dos.png", "construire.png"])
		if main.panel != null:
			l = l.filter(func(b: Bouton) -> bool: return main.panel.is_ancestor_of(b))
		if l.is_empty():
			break
		done[l[0].icon.resource_path] = true
		await press_node(l[0])
		await pause(0.3)
		scan()
		var c := main.layer.find_children("*", "Case", true, false).filter(func(x: Control) -> bool: return x.is_visible_in_tree() and _in_view(x))
		for j in mini(3, c.size()):
			if not is_instance_valid(c[j * (c.size() - 1) / 2]):
				continue                 # la fenêtre vient de se refaire
			await press_node(c[j * (c.size() - 1) / 2])
			await pause(0.2)
			scan()


func _size(e: float) -> void:
	Settings.set_v("text_scale", e)


func _note(what: String, text: String) -> void:
	var key := text.left(48)
	if not seen.has(key):
		seen[key] = true
		log_line("DEBORDE %s : %s « %s »" % [where, what, Langue.t(text).left(80).replace("\n", " / ")])


func scan() -> void:
	var view := get_viewport().get_visible_rect()
	var frame := view
	var inner: Control = null
	if main.panel != null and main.panel.get("card") is Control:        # l'écran titre et la création n'ont pas de carte
		frame = (main.panel.get("card") as Control).get_global_rect()
		inner = main.panel
	for c: Control in main.layer.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or inner and not inner.is_ancestor_of(c) or not _in_view(c):
			continue
		var r := c.get_global_rect()
		if c is Label and c.text.strip_edges() != "":
			looked += 1
			var f: Font = c.get_theme_font("font")
			var fs: int = c.get_theme_font_size("font_size")
			var wide := 0.0
			for s: String in Langue.t(c.text).split("\n"):
				wide = maxf(wide, f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
			wide *= c.get_global_transform().get_scale().x      # une ligne trop bavarde s'écrit parfois un peu plus petit
			if c.autowrap_mode == TextServer.AUTOWRAP_OFF:
				if wide > r.size.x + 3.0 and (c.clip_text or c.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING):
					_note("coupe, %.0f dans %.0f" % [wide, r.size.x], c.text)
				var x := r.position.x if c.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT else r.get_center().x - wide * 0.5
				if x + wide > frame.end.x + 3.0 or x < frame.position.x - 3.0:
					_note("sort du cadre, %.0f > %.0f" % [x + wide, frame.end.x], c.text)
			elif c.get_visible_line_count() < c.get_line_count():
				_note("%d lignes visibles sur %d" % [c.get_visible_line_count(), c.get_line_count()], c.text)
			var low: float = r.end.y if c.vertical_alignment != VERTICAL_ALIGNMENT_TOP else r.position.y + c.get_line_count() * float(c.get_line_height())
			if not _scrolled(c) and low > frame.end.y + 3.0 and r.position.y < frame.end.y:
				_note("sort en bas, %.0f > %.0f" % [low, frame.end.y], c.text)
		elif c is Bouton and c.text != "":
			looked += 1
			var need: float = Style.F_TITRE.get_string_size(Langue.t(c.text), HORIZONTAL_ALIGNMENT_LEFT, -1, c.shown_size()).x + (c.icon_size + 8.0 if c.icon else 0.0)
			if need > r.size.x - 8.0:
				_note("bouton trop petit, %.0f dans %.0f" % [need, r.size.x], c.text)
			if r.end.x > frame.end.x + 3.0 and not _scrolled(c):
				_note("bouton hors du cadre, %.0f > %.0f" % [r.end.x, frame.end.x], c.text)
		elif c is Tuile:
			looked += 1
			var d := minf(c.size.y - 22.0, 92.0)
			var w: float = c.size.x - (12.0 + d + 16.0 if c.tex else 22.0) - 14.0
			if c.wide:
				if Style.F_TITRE.get_string_size(Langue.t(c.title), HORIZONTAL_ALIGNMENT_LEFT, -1, c.title_size(Style.ts(26), w)).x > w + 1.0:
					_note("titre de tuile coupe", c.title)
				if c.text != "":
					var h := Style.F_TEXTE.get_multiline_string_size(Langue.t(c.text), HORIZONTAL_ALIGNMENT_LEFT, w, Style.ts(20)).y
					if h > Style.F_TEXTE.get_multiline_string_size(Langue.t(c.text), HORIZONTAL_ALIGNMENT_LEFT, w, Style.ts(20), 3).y + 1.0:
						_note("tuile : plus de trois lignes", c.text)
					elif h + Style.ts(26) * 1.15 > c.size.y - 4.0:
						_note("tuile trop basse, %.0f dans %.0f" % [h + Style.ts(26) * 1.15, c.size.y], c.text)
			elif Style.F_TITRE.get_string_size(Langue.t(c.title), HORIZONTAL_ALIGNMENT_LEFT, -1, c.title_size(Style.ts(24), c.size.x - 18.0)).x > c.size.x - 6.0:
				_note("titre de tuile trop large", c.title)
		elif c is Interrupteur:
			looked += 1
			if Style.F_SOUS.get_string_size(Langue.t(c.label), HORIZONTAL_ALIGNMENT_LEFT, -1, Style.ts(26)).x > c.size.x - 120.0:
				_note("reglage coupe", c.label)


func _scrolled(c: Node) -> bool:
	while c:
		if c is ScrollContainer:
			return true
		c = c.get_parent()
	return false
