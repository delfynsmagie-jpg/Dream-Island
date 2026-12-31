class_name Voyages
extends Systeme
## Îles rêvées : on y part du port, une perle de rêve à la main, ou de la gare des nuages une fois par jour.
## La saison, l'heure et le temps y sont ceux de chez soi ; chacune garde toute l'année ses poissons, ses cristaux, une vieille pierre à
## lire et un secret. « saison » : celle qu'elle aime, dont les bêtes et les fleurs s'y trouvent toujours (Saison.climate).
## Les deux dernières, le Volcan et le Grand Froid, s'ouvrent plus tard : leurs portes et leurs donjons sont dans Cimes.

const ILES := {
	"palmes": {
		"nom": "L'île aux Palmes", "saison": "ete", "secret": "relique_conque",
		"desc": "Des palmiers penchés, un lagon clair et des coquillages plein les poches.",
		"arrivee": "Le sable est tout doux. Quelque part, une mouette fait la sieste.",
		"pierre": "Un Rêveur s'est allongé ici, les pieds dans l'eau.\nIl a dormi si longtemps que le lagon a pris sa forme.\nOn dit qu'il a laissé sa conque tout à l'est, là où les palmiers se penchent pour écouter.",
		"indice": "Tout à l'est, là où les palmiers se penchent",
		"butin": {"rivage_n": 26, "rivage": [["coquillage_nacre", 26], ["coquillage_spirale", 20], ["coquillage_eventail", 20], ["etoile_de_mer", 18], ["noix_coco", 10], ["bouteille", 6]], "trouvailles_n": 12, "trouvailles": [["fibre", 40], ["branche", 30], ["argile", 22], ["poussiere_etoile", 8]], "champignons_n": 2, "rochers": [["argile", 34], ["caillou", 26], ["minerai", 24], ["cristal", 16], ["or", 9]]},
	},
	"givre": {
		"nom": "L'île de Givre", "saison": "hiver", "secret": "relique_flocon",
		"desc": "De grands sapins, un lac tranquille et des rochers pleins de cristaux bleus.",
		"arrivee": "Les cristaux tintent tout doucement. Le silence a une couleur, ici : le bleu.",
		"pierre": "Un Rêveur a ri dans l'hiver, et son rire s'est figé.\nDepuis, chaque rocher en garde un éclat.\nLe tout premier flocon attend à l'ouest, au bord de la plage, que quelqu'un le remarque.",
		"indice": "À l'ouest, au bord de la plage",
		"butin": {"rivage_n": 12, "rivage": [["bois_flotte", 40], ["coquillage_spirale", 30], ["coquillage_nacre", 20], ["bouteille", 10]], "trouvailles_n": 18, "trouvailles": [["flocon", 56], ["branche", 24], ["caillou", 12], ["poussiere_etoile", 8]], "champignons_n": 2, "rochers": [["cristal", 34], ["minerai", 36], ["caillou", 30], ["or", 9]]},
	},
	"feuilles": {
		"nom": "L'île des Mille Feuilles", "saison": "automne", "secret": "relique_feuille",
		"desc": "Une forêt de mille arbres, des champignons partout et des fossiles sous chaque colline.",
		"arrivee": "Une feuille se pose sur ton épaule. Elle avait l'air de t'attendre.",
		"pierre": "Le plus vieux des Rêveurs comptait les feuilles pour s'endormir.\nArrivé à mille, il recommençait.\nLa mille et unième brille encore, tout à l'est, prise dans une goutte de miel.",
		"indice": "Tout à l'est, passé les collines",
		"butin": {"rivage_n": 10, "rivage": [["bois_flotte", 50], ["coquillage_eventail", 30], ["bouteille", 20]], "trouvailles_n": 18, "trouvailles": [["branche", 34], ["fibre", 26], ["argile", 24], ["poussiere_etoile", 16]], "champignons_n": 16, "rochers": [["minerai", 40], ["caillou", 30], ["argile", 14], ["cristal", 16], ["or", 9]]},
	},
	"volcan": {
		"nom": "L'île du Volcan", "saison": "ete", "secret": "relique_salamandre", "cle": "volcan",
		"desc": "De la cendre, une rivière de lave, et un volcan qui ronchonne. Quelqu'un s'est installé dedans.",
		"arrivee": "Le sable est noir et tiède. Tout là-haut, quelqu'un donne des coups de marteau.",
		"pierre": "Un Rêveur avait toujours froid aux pieds.\nIl a posé ici son dernier feu de camp, et le feu a tellement grandi qu'on l'appelle volcan.\nPrès de la plage de l'est, loin de la lave, un œuf attend que quelqu'un le trouve encore tiède.",
		"indice": "Près de la plage de l'est, passé la lave",
		"butin": {"rivage_n": 16, "rivage": [["bois_flotte", 26], ["obsidienne", 22], ["coquillage_nacre", 16], ["coquillage_spirale", 14], ["pierre_feu", 14], ["bouteille", 8]], "trouvailles_n": 22, "trouvailles": [["fleur_braise", 34], ["pierre_feu", 31], ["obsidienne", 22], ["argile", 8], ["opale_feu", 5]], "champignons_n": 0, "rochers": [["obsidienne", 34], ["minerai", 24], ["caillou", 16], ["pierre_feu", 12], ["or", 9], ["cristal", 7], ["opale_feu", 3]]},
	},
	"froid": {
		"nom": "L'île du Grand Froid", "saison": "hiver", "secret": "relique_cloche", "cle": "froid",
		"desc": "Une énorme montagne, un lac gelé, et de la neige toute l'année. Prends une écharpe.",
		"arrivee": "Tes pas craquent. Quelque part dans la montagne, quelqu'un chante. Très faux.",
		"pierre": "La plus vieille des Rêveuses aimait tant le silence qu'elle a planté cette montagne pour le ranger.\nTrois cloches le gardaient. Une quatrième, la toute première, est restée à l'ouest, au bord de la falaise.\nElle attend qu'on la fasse sonner une dernière fois.",
		"indice": "À l'ouest, au bord de la falaise",
		"butin": {"rivage_n": 14, "rivage": [["bois_flotte", 30], ["glace_bleue", 26], ["coquillage_eventail", 18], ["plume_neige", 16], ["bouteille", 10]], "trouvailles_n": 22, "trouvailles": [["fleur_givre", 33], ["glace_bleue", 22], ["plume_neige", 17], ["flocon", 18], ["poussiere_etoile", 5], ["perle_givre", 5]], "champignons_n": 0, "rochers": [["glace_bleue", 34], ["cristal", 20], ["minerai", 18], ["caillou", 16], ["or", 9], ["perle_givre", 3]]},
	},
}

const EAUX := {"palmes": ["mer", "lac"], "givre": ["mer", "lac"], "feuilles": ["mer", "lac", "etang"], "volcan": ["mer"], "froid": ["mer"]}      ## les eaux de chaque île

var late := 0                        ## tours passés sur l'île pendant l'absence
var _home: IslandData
var _node: Node3D
var _acts: Array[Interactable] = []
var _by_train := false               ## ce trajet se fait en train : au retour, on descend à la gare
var _busy := false


func _setup() -> void:
	_home = main.data


static func sheet(id: String) -> Dictionary:
	## La fiche de ce lieu : une île à ressources, ou le Monde des Nuages.
	return Nuages.FICHE if id == Nuages.ID else ILES[id]


# --- d'où l'on part -------------------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	return [{"t": "Partir en voyage", "vers": "action:voyager"}] if who == "neree" and Habitants.state(who) == "installe" and reached() else []


func dialogue(n: String) -> bool:
	if n != "voyager":
		return false
	main.dialogue_panel(_choice(), "Les vagues seront encore là demain. Moi aussi !")
	return true


func act(i: Interactable) -> bool:
	match i.kind:
		"barque":
			if Expo.here():
				main.expo.ask_leave()
			elif Jeu.guest() and not Jeu.partner():
				_visitor_quay()
			elif not Jeu.own():
				_ask_return()
			elif not reached() or not main.batiments.opened("port"):
				main._narrate(["La barque va jusqu'aux îles à ressources. Elle attend que tu aies le pied marin : reviens au niveau %d." % int(Db.cles.voyages)] if not reached() else ["La barque t'attend. Il ne manque qu'un port, pour savoir d'où l'on part."])
			else:
				Son.play("ui_ouvrir", -5.0)
				main._open_panel(_choice())
		"train":
			if Jeu.guest() and not Jeu.partner():
				_visitor_quay()
		"stele":
			Son.play("ui_ouvrir", -6.0)
			var plan := Jeu.learn_from("ile:" + main.data.id())
			main._open_panel(LecturePanel.new("La pierre du Rêveur", sheet(main.data.id()).pierre + ("\n\nAu dos, quelqu'un a gravé un plan. Recette apprise : %s." % Db.item_name(plan) if plan != "" else "")))
			_note(main.data.id())["pierre"] = true
			main._refresh_goal()
		"secret":
			_find(i)
		_:
			return false
	return true


static func _note(id: String) -> Dictionary:
	## Souvenirs d'une île : nombre de visites, pierre lue, secret trouvé, ramassage du jour.
	return Jeu.state.calendrier.get_or_add("iles", {}).get_or_add(id, {"n": 0})


static func reached() -> bool:
	## Les îles à ressources s'ouvrent à un niveau donné. Celui qui y est déjà allé garde le passage, quel que soit son niveau.
	return Jeu.open("voyages") or int(Jeu.state.get("stats", {}).get("voyages", 0)) > 0


static func opens(id: String) -> bool:
	## Cette île-là est-elle ouverte ? Les trois premières le sont ensemble ; le Volcan et le Grand Froid ont chacun leur niveau.
	return reached() and (not ILES[id].has("cle") or Jeu.open(ILES[id].cle) or int(Jeu.state.calendrier.get("iles", {}).get(id, {}).get("n", 0)) > 0)


static func how_many() -> int:
	return ILES.keys().filter(opens).size()


static func free_trip() -> bool:
	## Le voyage offert de cette demi-heure n'a pas encore servi. (« train » : son nom dans les parties déjà commencées.)
	return int(Jeu.state.calendrier.get("train", -1)) != Clock.tour


func _choice() -> ChoixPanel:
	## Au port : les îles à ressources. Un aller-retour est offert toutes les demi-heures ; avant, il faut une perle de rêve.
	var pearls := Jeu.total("perle_reve")
	var note := "Un aller-retour t'est offert toutes les demi-heures. Entre deux, il faut une perle de rêve."
	if not free_trip():
		note = "Le prochain voyage offert est dans %s. Avant, il faut une perle de rêve : tu en as %d." % [Clock.after(), pearls]
	var p := ChoixPanel.new("Le port", note, Vector2(1080, 670))      # cinq îles : la dernière se voit en entier
	p.leaves = true
	for id: String in ILES:
		var d: Dictionary = ILES[id]
		var ok: bool = opens(id) and (free_trip() or pearls > 0)
		var txt: String = d.desc
		if not opens(id):
			txt = "Encore perdue dans la brume, jusqu'au niveau %d." % int(Db.cles[d.get("cle", "voyages")])
		elif Jeu.state.calendrier.get("iles", {}).get(id, {}).get("secret", false):
			txt += " Secret trouvé !"
		p.options.append([d.nom, txt, load("res://assets/textures/carte_%s.png" % id), func() -> void: leave_for(id), ok])
	return p


func _visitor_quay() -> void:
	## Chez un ami, la barque ramène à la maison, ou part en voyage avec tout le monde.
	main._ask("On largue les amarres ?", [{"t": "Partir en voyage, tous ensemble"}, {"t": "Rentrer chez moi"}, {"t": "Encore un peu"}] if main.duel.can() else [{"t": "Rentrer chez moi"}, {"t": "Encore un peu"}], func(k: int) -> void:
		if not main.duel.can():
			k += 1
		if k == 0:
			_ask_where()
		elif k == 1:
			main.share.go_back())


func _ask_where() -> void:
	while main.mode == Main.Mode.DIALOGUE or main.panel != null or main._busy:
		await main.get_tree().process_frame
	var p := ChoixPanel.new("Partir ensemble", "%s reçoit une carte, et vient d'un toucher. Vous vous retrouvez là-bas." % Duel.names(main.duel.pals().map(main.duel.name_of)), Vector2(1080, 670))
	p.leaves = true
	for id: String in ILES.keys() + [Nuages.ID, Ensemble.VILLE]:
		var need := main.both.lacks(id)
		p.options.append([Ensemble.name_of(id), "Au niveau %d de ta partie." % need if need > 0 else "On y va ensemble.", load("res://assets/textures/carte_%s.png" % id) if id != Ensemble.VILLE else load("res://assets/textures/carte_ville.png"), func() -> void: main.duel.open("voyage", id), need == 0])
	Son.play("ui_ouvrir", -5.0)
	main._open_panel(p)


func leave_for(id: String, now := false) -> void:
	## Paie le passage, puis part. Le choix peut venir d'un dialogue : on attend qu'il soit terminé. « now » : tout est déjà décidé (voir Ensemble).
	if _busy:
		return
	if not now and main.duel.can() and not Jeu.dream():
		while main.mode == Main.Mode.DIALOGUE or main.panel != null:
			await main.get_tree().process_frame
		main.both.ask(id, func() -> void: leave_for(id, true))
		return
	_busy = true
	if free_trip():
		Jeu.state.calendrier["train"] = Clock.tour
	elif not Jeu.use("perle_reve", 1) and main.share.trip.pass_key == "":
		_busy = false                    # quand un ami nous emmène, le passage est offert
		return
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await main.get_tree().process_frame
	await go(id)
	_busy = false


# --- trajet ---------------------------------------------------------------------------------------------------------------

func go(id: String, train := false) -> void:
	## Change d'île. « » ramène à la maison.
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.pending = null
	Clock.running = false
	main.hud.set_visible_hud(false)
	if main.player.sitting:
		main._stand_up()
	_by_train = train
	var wagon := main.clouds.at_platform() if train else null
	if wagon == null:
		Son.play("depart", -4.0)
	if wagon:
		# on monte vraiment à bord ; le voile ne se ferme qu'une fois dans le ciel
		await wagon.ride(main, int(Nuages.store().visites) == 0, main.room.hosts.get("duvet") if main.room is QuaiCiel else null)
		main.voile.aim(Vector2(0.5, 0.5))
		await main.voile.close(0.9)
		wagon.done(main)
	elif not train and not main.inside:
		await _sail()
	else:
		main.voile.aim(Vector2(0.5, 0.5))
		await main.voile.close(0.8)
	Son.music("", 1.0)
	main.share.trip.leave()              # on quitte ceux que l'on avait croisés là
	if main.inside:
		main._leave_room_now()
	var from := main.data.id()
	if from != "":
		_note(from)["pris"] = Jeu.visite.pris
		_note(from)["jour"] = int(Jeu.visite.jour)
	main.clouds.train_music(train and (id == Nuages.ID or from == Nuages.ID))
	if id != "":
		if from == "":
			main.share.gate.step_out()
			main.save()
		Jeu.visite = world_of(id)
		if id == Nuages.ID or Cimes.is_one(id):
			Citadins.refresh()
	else:
		Jeu.visite = {}
		if await main.share.gate.come_back():
			late = 0
			main.mode = Main.Mode.CINEMATIQUE
			return                       # des amis animent l'île : elle arrive de chez eux
	await show_island(id)
	if id != "":
		var n := _note(id)
		n["n"] = int(n.n) + 1
		if id != Nuages.ID:
			Jeu.stat("voyages")
		await main.voile.say(sheet(id).arrivee, 2.2)
	else:
		await main.voile.say("Te revoilà chez toi. L'île t'a gardé ta place.", 1.6)
	if id == Nuages.ID:
		await main.clouds.arrive()
	else:
		await main.voile.open(0.9)
	main._busy = false
	main._start_controls()
	main.refresh_action()
	main.share.trip.enter(id)
	if id == "":
		main.catch_up()
	if id == "" and Salon.on():
		main.share.open_island()
	if id != "" and id != Nuages.ID:
		if int(_note(id).n) == 1:
			Jeu.gain(25)
		if Cimes.is_one(id):
			var w := Ermites.of(id)
			main.news.push(ILES[id].nom, Style.icon("ile"), [[Style.icon("porte"), "%s : trois %s, et la grande porte s'ouvre" % ["Le volcan" if id == "volcan" else "La montagne", "braseros à rallumer" if id == "volcan" else "cloches à libérer"]], [CourrierPanel.face(w), "%s vit ici. Parle-lui, tu verras" % Db.habitants[w].nom], [Style.icon("sac_dos"), "Des ressources partout, et nulle part ailleurs"]], Style.CORAIL if id == "volcan" else Style.CIEL)
			return
		main.news.push(ILES[id].nom, Style.icon("ile"), [[Style.icon("calendrier"), "Même saison et même temps que chez toi"], [Style.icon("poisson"), "Ses bêtes et ses fleurs y sont toute l'année"], [Style.icon("ancre"), "La barque te ramène quand tu veux"]], Style.CIEL)


func _sail() -> void:
	## La barque s'éloigne du ponton, puis le voile se ferme.
	var quay: Node3D = main.places if Jeu.own() else _node
	var boat := quay.get_node_or_null("Barque") as Node3D if quay else null
	if boat == null:                     # aucune barque ne part d'ici
		main.voile.aim(Vector2(0.5, 0.5))
		await main.voile.close(0.8)
		return
	var base: Vector3 = boat.get_meta("base")
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	main.player.sit_at(base + Vector3(0, 0.20, -0.25), Vector2(0, 1))
	main.player.avatar.set_expression("rieur", 6.0)
	main.cam.set_shot(base + Vector3(3.9 * float(boat.get_meta("cote", 1.0)), 2.0, 5.6), base + Vector3(0, 0.5, 1.8), 44.0)
	main.cam.shot_now()
	await main.voile.open(0.4)
	var tw := main.create_tween()
	tw.tween_method(func(k: float) -> void:
		var p := base + Vector3(0, 0, k * 15.0)
		boat.set_meta("base", p)
		main.player.global_position = p + Vector3(0, 0.20 + sin(k * 14.0) * 0.03, -0.25), 0.0, 1.0, 4.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Son.play("rame", -6.0)
	await main._wait(1.5)
	Son.play("rame", -7.0, 0.95)
	await main._wait(1.5)
	await main.voile.close(1.0)
	if tw.is_running():
		await tw.finished
	boat.set_meta("base", base)
	main.player.stand_up()
	main.cam.clear_shot(true)


func world_of(id: String) -> Dictionary:
	## Contenu d'une île rêvée. Ce qui a été ramassé le jour même le reste.
	var L: Dictionary = Db.read_json("res://data/iles/%s.json" % id)
	var w := Monde.vide(hash("%d|%s" % [int(Jeu.state.world.graine), id]) & 0xFFFF)
	Jeu._whole_numbers(L)
	for k: Array in [["arbres", "a"], ["buissons", "b"], ["rochers", "r"], ["fleurs", "f"]]:
		if id == Nuages.ID and k[0] in ["arbres", "rochers", "buissons"]:
			continue                     # cotonniers, cristaux et touffes de coton : c'est Nuages qui s'en occupe
		for i in L[k[0]].size():
			w[k[0]]["%s%d" % [k[1], i]] = L[k[0]][i]
	w["reve"] = id
	w["nom"] = sheet(id).nom
	if id == Nuages.ID:
		w.batiments["etoffes"] = {"b": "etoffes", "x": L.lieux.boutique[0], "z": L.lieux.boutique[1], "r": 0, "c": 0}
	w["jour"] = Clock.tour
	var n := _note(id)
	if int(n.get("jour", -1)) == Clock.tour and n.has("pris"):
		w.pris = n.pris
		for k: String in Monde.PRIS:
			if not w.pris.has(k):
				w.pris[k] = Monde.PRIS[k].duplicate(true)
	return w


func show_island(id: String) -> void:
	## Installe le relief, l'eau et tout ce qui vit sur l'île demandée (« » : chez soi).
	var d := _home if id == "" else IslandData.load_dream(id)
	main.data = d
	main.terrain.change(d)
	main.world.change(d)
	main.walk.setup(d)
	main.fx.data = d
	await main.load_island()
	main.apply_quality()
	var L: Dictionary = d.layout
	var at := Vector2(main.places.pier.x, main.places.pier.y - 1.6) if id == "" else Vector2(L.depart[0], L.depart[1])
	var face := Vector2(0, -1)
	var gare: Vector2 = main.batiments.threshold("gare") if id == "" and _by_train else Vector2.INF
	if gare != Vector2.INF:
		at = gare                            # parti par le train, on revient à la gare
		face = main.batiments.facing_of("gare")
	if main.walk.blocked(at, 0.2):
		at = Vector2(main.walk.nearest_free(at))
	main.player.visible = true
	main.player.teleport(at, face)
	main.cam.clear_shot(true)
	main.cam.yaw = 0.0
	main.cam.pitch = 0.40
	main.cam.dist = CameraRig.WALK
	main.cam.snap()
	main.meteo.refresh()
	main.day.apply(Clock.hour)
	if id == "":
		main.folk.place_all()
	main._refresh_goal()


func _ask_return() -> void:
	main._ask("On rentre à la maison ?", [{"t": "Oui, larguez les amarres"}, {"t": "Encore un peu"}], func(k: int) -> void:
		if k == 0 and not _busy:
			_busy = true
			await go("")
			_busy = false)


# --- décor de l'île rêvée -----------------------------------------------------------------------------------------------------

func clear() -> void:
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()
	if _node:
		_node.queue_free()
		_node = null


func load_world() -> void:
	var id := main.data.id()
	if id == "" or main.data.town() or id == Nuages.ID:
		return                           # la grande ville et le Monde des Nuages ont leur propre système
	var L: Dictionary = main.data.layout
	_node = Node3D.new()
	_node.name = "Escale"
	main.world.add_child(_node)
	# ponton et barque
	var py := 0.62
	var P := Vector2(L.ponton.x, L.ponton.z)
	_put("decors", "ponton", Vector3(P.x, py, P.y - 0.8))
	main.walk.add_floor(P.x, P.y - 0.8 + 5.5, 1.02, 5.55, 0.0, func(_x: float, _z: float) -> float: return py)
	main.walk.add_box(P.x - 0.62, P.y - 0.8 + 7.6, 0.27, 0.27, deg_to_rad(14.0))
	main.walk.add_circle(P.x - 0.66, P.y + 8.8, 0.18)
	var boat := _put("decors", "barque", Vector3(P.x + 2.05, 0.28, P.y + 6.6), deg_to_rad(6.0))
	boat.name = "Barque"
	boat.set_meta("base", boat.position)
	_act(Interactable.make("barque", Vector3(P.x + 1.0, py, P.y + 6.6), 1.35, "Rentrer", "ancre", {}, 0))
	_act(Interactable.make("assise", Vector3(P.x, py, P.y - 0.8 + 10.82), 0.95, "S'asseoir", "assis", {"face": Vector2(0, 1), "y": py, "sol": true, "bord": true}, 0))
	# la pierre du Rêveur
	var s := Vector2(L.stele[0], L.stele[1])
	var g := main.world.ground_pos(s.x, s.y)
	var glow := Modeles.objet({"lueur": Color("#ffc95a"), "lueur_jour": 0.5, "lueur_force": 0.8})
	_put("decors", "pierre_aube", g, 0.3, glow, 0.62)
	main.walk.add_circle(s.x, s.y, 0.74)
	_act(Interactable.make("stele", g, 1.7, "Lire la pierre", "livre", {}, 1))
	# le secret
	if not _note(id).get("secret", false):
		var c := Vector2(L.secret[0], L.secret[1])
		var q := main.world.ground_pos(c.x, c.y)
		var mi := Modeles.show(ILES[id].secret)
		mi.name = "Secret"
		mi.position = q
		mi.rotation.y = deg_to_rad(L.secret[2])
		_node.add_child(mi)
		main.lights.put("secret", q + Vector3(0, 0.7, 0), Color("#ffe3a0"), 1.0, 3.0, 0.4)
		main.walk.add_circle(c.x, c.y, 0.30)
		_act(Interactable.make("secret", q, 1.35, "Ramasser", "etoile", {}, 2))


func _put(file: String, mesh: String, p: Vector3, yaw := 0.0, mat: Material = null, s := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh(file, mesh)
	mi.material_override = mat if mat else main.world.objet_mat
	mi.position = p
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	mi.layers = 1 | 2
	_node.add_child(mi)
	return mi


func _act(i: Interactable) -> void:
	_acts.append(main.inter.add(i))


func _find(i: Interactable) -> void:
	## Le secret de l'île : une relique que l'on ne trouve nulle part ailleurs.
	var id := main.data.id()
	var item: String = ILES[id].secret
	_note(id)["secret"] = true
	main.inter.remove(i)
	main._busy = true
	main.player.locked = true
	main.player.avatar.play_action("pickup")
	await main._wait(0.35)
	_node.get_node("Secret").queue_free()
	main.lights.drop("secret")
	Jeu.add_item(item, 1, true)
	Jeu.gain(60)
	Jeu.stat("secrets")
	await main.celebrate(item, "", true)
	main._free()
	main.refresh_action()


func goal_text() -> String:
	## Une fois la pierre lue, l'indice du secret reste sous les yeux.
	var id := main.data.id()
	if id == Nuages.ID:
		return main.clouds.goal_text()
	if Cimes.is_one(id) and main.cimes.goal_text() != "":
		return main.cimes.goal_text()
	if id == "" or _note(id).get("secret", false) or not _note(id).get("pierre", false):
		return ""
	return "Un secret t'attend. %s" % ILES[id].indice


func _process(_delta: float) -> void:
	if _node == null:
		return
	var boat: Node3D = _node.get_node_or_null("Barque")
	if boat:
		var t := Time.get_ticks_msec() * 0.001
		boat.position = boat.get_meta("base") + Vector3(0, sin(t * 1.1) * 0.035, 0)
		boat.rotation = Vector3(sin(t * 0.9) * 0.02, deg_to_rad(6.0), sin(t * 1.3) * 0.03)
