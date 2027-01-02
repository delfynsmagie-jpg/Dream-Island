class_name Main
extends Node3D
## Chef d'orchestre : construit l'île, enchaîne titre, création, jeu, dialogues, maison et sauvegarde.

enum Mode { CHARGEMENT, TITRE, CREATION, CINEMATIQUE, JEU, DIALOGUE, MENU }

const SAVE_EVERY := 60.0
const EXPR := {"wave": "content", "dance": "rieur", "happy": "rieur", "surprise": "surpris", "think": "pensif", "sit_ground": "content"}
const BAT_ICONS := {"cabane": "cabane", "skatepark": "skateboard", "piscine": "piscine", "montgolfiere": "ballon", "ecurie": "fer", "restaurant": "restaurant", "reserve": "reserve", "maison": "maison", "boutique": "boutique", "jardinerie": "graine", "port": "ancre", "atelier": "marteau", "musee": "musee", "cafe": "manger", "couture": "cintre", "mairie": "mairie", "grotte": "grotte", "pension": "lit", "quai_cargo": "cargo", "aeroport": "avion", "salle_fetes": "cadeau", "loisirs": "chrono", "bibliotheque": "livre", "gare": "gare", "kiosque": "kiosque", "garage": "velo", "remise": "voiture", "grand_port": "paquebot", "galerie": "eclat"}
const START := Vector2(-8.2, 0.9)      ## clairière fleurie et ensoleillée, à deux pas de la maison

var mode := Mode.CHARGEMENT
var day: DayCycle
var data: IslandData
var world: IslandWorld
var walk := WalkMap.new()
var inter := Interactions.new()
var lights: Lumieres
var places: Places
var nature: Nature
var batiments: Batiments
var terrain: Terrain
var outside: Poses                   ## objets posés sur l'île
var spots: Taches                    ## ombres douces, quand les vraies sont coupées
var beams: RayonsSoleil              ## rayons de soleil entre les arbres, en qualité Ultra
var pickups: Pickups
var fx: Effects
var player: Player
var aubin: Villager
var cam: CameraRig
var room: Interieur                  ## pièce où se trouve le joueur, ou rien
var inside := false
var systems: Array[Systeme] = []
var chantier: Chantier
var deco: Decorations                ## décor des fêtes de la vraie vie
var meteo: Meteo
var folk: Habitants
var residents: Residents
var wheels: Vehicules
var garage: Garage                   ## le garage du joueur, où ses véhicules sont rangés
var new_year: NouvelAn               ## la nuit du 31 décembre, à minuit
var pair: Equipage                   ## monter à deux : derrière un ami, ou un voisin derrière soi
var garden: Potager
var pets: Compagnons
var farm: Ferme
var caves: Cavernes
var swim: Plongee
var free_isle: Creatif
var chats: Causettes
var fishing: Peche
var bugs: Insectes
var digs: Fouilles
var quests: Missions
var mail: Courrier
var trade: Commerce
var museum: Musee
var events: Evenements
var race: Course
var leisure: Loisirs
var goals: Progres
var wood: Bucheron
var midnight: Minuit                 ## la lumière de minuit et la grande cage
var board: Affiche                   ## le panneau des événements
var phone: Telephone                 ## le téléphone du joueur : messages, appels, codes
var nouvelles: Nouvelles             ## ce qui vient de s'ouvrir ou de commencer
var balloon: Ballon                  ## la montgolfière et le parachute
var eatery: Restaurant               ## mon restaurant
var gears: Mecanismes                ## boutons, dalles, portails et portes secrètes
var treehouse: Cabane                 ## la cabane, sa balançoire, et les bornes de la salle de jeux
var stable: Ecurie                   ## l'écurie, ses poneys et ses petits
var wild: Reserve                    ## la réserve d'animaux sauvages
var contest: Champions               ## le concours des compagnons
var dive: SousMarin                  ## la visite des abysses en sous-marin
var rally: Rallye                    ## les courses du circuit contre ses amis
var duel: Duel                       ## les petits jeux de l'île, à deux ou plus
var both: Ensemble                   ## partir en voyage à plusieurs
var tales: Feuilleton                ## les histoires entre habitants
var alive: Vivants                   ## poissons et insectes, les mêmes pour tous ceux qui sont là
var expo: Expo                       ## le concours de la plus belle île, chaque semaine
var bazaar: Marche                   ## le marché des joueurs, dans la rue de l'ouest à Belle-Étoile
var avent: Avent                     ## le calendrier de l'Avent, en décembre
var pool: Piscine                    ## la piscine et son toboggan
var skate: Skatepark                 ## le skatepark à bâtir sur son île
var duos: Duos                       ## les gestes à deux
var fards: Fards                     ## les peintures de visage
var trail: Sentier                   ## « Me guider » : le chemin de lumière jusqu'à la quête
var stalls: Marchands                ## la journée des marchands, et le marché
var cargo: Cargo                     ## le bateau de marchandises, chaque matin à son quai
var flight: Vol                      ## l'aéroport, et tout ce qui vole
var riddles: Enigmes                 ## l'Îlot aux Énigmes et ses trois épreuves
var marvels: Merveilles              ## la Galerie des Merveilles : Opaline, la vitrine et la caisse
var hall: Palmares                   ## le classement mondial
var finale: Finale                   ## la plus belle nuit, tout au bout de l'aventure
var scene_hour := -1.0               ## heure du ciel pendant une scène ; -1 : celle de l'île
var site: Monument                   ## le grand chantier de la ville
var flats: Immeuble                  ## les appartements des Hauts-de-Forme, en ville
var golden: BallonOr                 ## le ballon des cinquante victoires, sorti sur l'île
var clouds: Nuages                   ## le Monde des Nuages, au bout de la ligne du train
var skates: Rollers                  ## le Circuit Étincelle : rollers, voitures et motos
var meals: Repas                    ## faim et soif
var works: Ouvrages                  ## chantiers en cours et temps restant
var travel: Voyages
var city: Ville
var fun: Plaisirs
var band: Groupe                     ## le groupe de musique, sur la Scène des Étoiles
var jobs: Metiers                    ## les petits métiers de la grande ville
var recess: Recre                    ## la récré : cache-cache et jeux d'équipe
var defis: Defis                     ## les trois maisons de défis : arène, manoir, parcours
var sea: Navigation                 ## le petit bateau, le large et ses îlots
var cimes: Cimes                     ## les deux îles du bout du monde : le Volcan et le Grand Froid
var abyss: Abysses                   ## sous le bateau : le fond de la mer, l'air que l'on a, le temple englouti
var welcome: Visiteurs               ## la cabane des visiteurs et leur barque
var town: Mairie
var guide: Guide
var games: JeuxAmis                  ## course, chasse aux étoiles et concours entre amis
var photo: ModePhoto
var share: Partage                   ## multijoueur local : l'île ouverte aux amis, ou la visite chez l'un d'eux
var voile: Voile
var hud: Hud
var tags: Etiquettes
var box: DialogueBox
var layer: CanvasLayer
var news: Annonce
var dlg := Dialogue.new()
var talk_with: Villager
var current: Interactable
var _said := ""                       ## ce que disait son bouton quand on l'a affiché
var _aimed: Interactable             ## ce que proposait le bouton quand le doigt s'est posé
var _offered := [null, 0]            ## l'action d'avant, et l'instant où elle a changé (ms)
var pending: Interactable
var panel: Control
var build_ms := {}
var stage := "lancement"            ## étape du chargement, pour les mesures (tests/demarrage.gd)

var _busy := false                   ## une action courte est en cours (cueillir, secouer, porte…)
var _day_t := 0.0
var _amb_t := 0.0
var _save_t := 0.0
var _repath := 0.0
var _title_t := 0.0
var _marker: MeshInstance3D
var _seat: Interactable
var _hold_dialogue := false
var _narration := []
var _narration_done := Callable()
var _tutorial := -1
var _tuto_from := Vector2.ZERO
var _tuto_yaw := 0.0
var _creator: Createur
var _fps_acc := 0.0
var _fps_low := 0                    ## mesures trop basses d'affilée, une fois au réglage le plus léger
var _fps_n := 0
var _exit_push := 0.0


func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	voile = Voile.new()
	add_child(voile)
	voile.loading(0.02)
	await _frames(2)
	Navigateur.start(self)
	await _build()
	if OS.has_feature("editor") or OS.is_debug_build():
		print("CONSTRUCTION ", build_ms)
	await _show_title()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


# --- construction -----------------------------------------------------------------------------

func _build() -> void:
	var t0 := Time.get_ticks_msec()
	var mark := func(n: String) -> void:
		build_ms[n] = Time.get_ticks_msec() - t0
		stage = "apres " + n
		t0 = Time.get_ticks_msec()
	Settings.apply_viewport(get_viewport())
	if Jeu.has_save:
		Jeu.read_clock()                 # l'île se construit tout de suite telle qu'on l'a laissée : « Solo » n'aura rien à refaire
	Souffle.start()
	get_viewport().disable_3d = true
	await Modeles.fetch(Modeles.needed(Jeu.monde), ["res://assets/models/ile_sol.glb", Son.path_of("musique_titre")], func(k: float) -> void: voile.loading(lerpf(0.03, 0.30, k), "On réveille l'île…"))
	while Langue.reading():
		await get_tree().process_frame
	Langue.settle()
	mark.call("modeles")
	day = DayCycle.new()
	add_child(day)
	data = IslandData.load_default()
	voile.loading(0.32)
	await _frames(1)
	mark.call("donnees")
	world = IslandWorld.new()
	add_child(world)
	await world.build(data, day)
	voile.loading(0.36)
	await _frames(1)
	mark.call("ile")
	walk.setup(data)
	player = Player.new()
	player.walk = walk
	add_child(player)
	player.stepped.connect(_on_step)
	player.slid.connect(_on_slide)
	player.landed.connect(func() -> void:
		Son.play("chute", -12.0, 1.3)
		if not inside:
			fx.burst("poussiere", player.global_position + Vector3(0, 0.05, 0), 5))
	player.arrived.connect(_on_arrived)
	lights = Lumieres.new()
	lights.viewer = player
	world.add_child(lights)
	terrain = Terrain.new()
	world.add_child(terrain)
	terrain.setup(world, walk, lights)
	places = Places.new()
	world.add_child(places)
	places.build(world, walk, inter, lights)
	voile.loading(0.39)
	await _frames(1)
	mark.call("lieux")
	fx = Effects.new()
	world.add_child(fx)
	fx.setup(data, player, Settings.q().fx if Settings.get_v("effects") else 0.0)
	voile.loading(0.41)
	await _frames(1)
	mark.call("personnage")
	nature = Nature.new()
	world.add_child(nature)
	nature.build(world, walk, inter)
	beams = RayonsSoleil.new()
	beams.nature = nature
	world.add_child(beams)
	batiments = Batiments.new()
	world.add_child(batiments)
	batiments.setup(world, walk, inter, lights)
	outside = Poses.new()
	world.add_child(outside)
	outside.setup(walk, inter, lights)
	outside.viewer = player
	batiments.mates = func() -> Array: return outside.shapes_of("boite_lettres")
	spots = Taches.new()
	add_child(spots)
	spots.setup(self)
	world.grass_ok = _grass_ok
	pickups = Pickups.new()
	pickups.viewer = player
	world.add_child(pickups)
	pickups.build(world, nature, walk, inter, fx)
	pickups.hung_changed.connect(func(id: String) -> void:
		if current and current.kind == "arbre" and current.data.tree == id:
			refresh_action())
	aubin = Villager.new()
	world.add_child(aubin)
	aubin.setup("aubin", walk, player, fx)
	inter.add(aubin.inter, true)
	voile.loading(0.44)
	await _frames(1)
	mark.call("nature et aubin")
	voile.loading(0.44, "On ouvre les boutiques…")
	cam = CameraRig.new()
	cam.veil = batiments.clear_view
	cam.walk = walk
	cam.target = player
	cam.crowd = _crowd
	add_child(cam)
	_marker = _make_marker()
	stage = "interface"
	_build_ui()
	await _frames(1)
	stage = "systemes"
	_build_systems()
	await _frames(1)
	await load_island()
	mark.call("ile du joueur")
	apply_quality()
	Settings.changed.connect(_on_setting)
	Clock.renewed.connect(_on_renewed)
	Jeu.tool_worn.connect(_tool_worn)
	player.avatar.gilded = Jeu.golden
	Clock.dated.connect(_on_dated)
	Jeu.item_added.connect(_on_item_added)
	Jeu.friendship_changed.connect(_on_friendship)
	Jeu.flag_changed.connect(func(_f: String) -> void: _refresh_goal())
	Jeu.level_up.connect(_on_level_up)
	dlg.ended.connect(_on_dialogue_ended)
	dlg.action.connect(_on_dialogue_action)
	mark.call("piece et interface")
	await _warm_up()
	mark.call("prechauffage")
	voile.loading(1.0)
	await _frames(2)


func _build_systems() -> void:
	chantier = Chantier.new()
	deco = Decorations.new()
	meteo = Meteo.new()
	folk = Habitants.new()
	residents = Residents.new()
	wheels = Vehicules.new()
	garden = Potager.new()
	pets = Compagnons.new()
	farm = Ferme.new()
	caves = Cavernes.new()
	swim = Plongee.new()
	abyss = Abysses.new()
	cimes = Cimes.new()
	free_isle = Creatif.new()
	chats = Causettes.new()
	sea = Navigation.new()
	welcome = Visiteurs.new()
	fishing = Peche.new()
	bugs = Insectes.new()
	digs = Fouilles.new()
	quests = Missions.new()
	mail = Courrier.new()
	trade = Commerce.new()
	museum = Musee.new()
	events = Evenements.new()
	race = Course.new()
	leisure = Loisirs.new()
	goals = Progres.new()
	travel = Voyages.new()
	city = Ville.new()
	fun = Plaisirs.new()
	band = Groupe.new()
	jobs = Metiers.new()
	recess = Recre.new()
	defis = Defis.new()
	town = Mairie.new()
	guide = Guide.new()
	share = Partage.new()
	games = JeuxAmis.new()
	photo = ModePhoto.new()
	wood = Bucheron.new()
	works = Ouvrages.new()
	meals = Repas.new()
	skates = Rollers.new()
	midnight = Minuit.new()
	phone = Telephone.new()
	nouvelles = Nouvelles.new()
	trail = Sentier.new()
	fards = Fards.new()
	duos = Duos.new()
	skate = Skatepark.new()
	pool = Piscine.new()
	stable = Ecurie.new()
	treehouse = Cabane.new()
	gears = Mecanismes.new()
	eatery = Restaurant.new()
	wild = Reserve.new()
	contest = Champions.new()
	dive = SousMarin.new()
	rally = Rallye.new()
	duel = Duel.new()
	both = Ensemble.new()
	tales = Feuilleton.new()
	alive = Vivants.new()
	expo = Expo.new()
	bazaar = Marche.new()
	avent = Avent.new()
	balloon = Ballon.new()
	board = Affiche.new()
	stalls = Marchands.new()
	cargo = Cargo.new()
	flight = Vol.new()
	riddles = Enigmes.new()
	hall = Palmares.new()
	pair = Equipage.new()
	garage = Garage.new()
	new_year = NouvelAn.new()
	marvels = Merveilles.new()
	clouds = Nuages.new()
	finale = Finale.new()
	golden = BallonOr.new()
	flats = Immeuble.new()
	site = Monument.new()
	dlg.more = _menu_choices
	for s: Systeme in [share, games, photo, chantier, deco, meteo, welcome, folk, residents, garden, pets, farm, caves, swim, abyss, cimes, sea, fishing, bugs, digs, quests, mail, trade, museum, events, race, leisure, goals, clouds, finale, travel, city, fun, band, jobs, recess, town, guide, wheels, wood, works, free_isle, chats, meals, skates, midnight, board, defis, stalls, cargo, flight, riddles, marvels, hall, pair, garage, new_year, phone, nouvelles, trail, fards, duos, skate, pool, balloon, stable, wild, contest, dive, rally, duel, both, tales, alive, expo, bazaar, avent, treehouse, gears, eatery, golden, flats, site]:
		systems.append(s)
		add_child(s)
		s.setup(self)


var _shown := {}                     ## l'île actuellement construite à l'écran, et son jour
var _shown_day := 0


func _clear_island() -> void:
	## Range l'île affichée : chacun reprend ce qui était à lui, dans la partie en cours.
	for s in systems:
		s.clear()
	if share.role == "":
		JeuxAmis.tidy(Jeu.monde)
	pickups.clear()
	nature.clear()
	batiments.clear()
	outside.clear()
	terrain.clear_bridges()
	walk.clear_shapes()


const FOLLOWS := {                    ## l'île a grandi : ce que l'on dit d'un ouvrage en mer qui a dû suivre la côte
	"aeroport": ["avion", "L'aéroport a suivi la côte : il est toujours au bord de l'eau, un peu plus loin"],
	"quai_cargo": ["cargo", "Le quai des marchandises a suivi la côte : il est toujours au bord de l'eau, un peu plus loin"],
}


func load_island() -> void:
	## (Re)construit tout ce que contient l'île affichée : sol, végétation, bâtiments, objets, ramassage.
	# derrière le voile, et sans ami au bout du fil : le travail se fait par petits morceaux, l'écran reste animé
	var calm := share.role == "" and voile.is_closed()
	if calm:
		Souffle.start()
	else:
		Souffle.stop()
	get_viewport().disable_3d = calm     # rien à voir derrière le voile : tout le temps va au chargement
	var since := Time.get_ticks_msec()
	var step := func(k: float) -> void:
		if not _booted:
			voile.loading(lerpf(0.45, 0.62, k))
		elif calm and Time.get_ticks_msec() - since > 350:
			voile.loading(k, "Le train monte encore…" if Nuages.here() else ("On accoste…" if Jeu.in_town() else "On prépare l'île…"))      # un passage plus long que prévu : on montre qu'il avance
	_clear_island()
	stage = "sol"
	if Souffle.due():
		await Souffle.wait()
	await terrain.load_world()
	places.add_shapes()
	if Souffle.due():
		await Souffle.wait()
	stage = "nature"
	await nature.load_world()
	stage = "batiments"
	step.call(0.2)
	await batiments.load_world()
	step.call(0.4)
	stage = "objets"
	await outside.load_store(Jeu.monde.poses)
	step.call(0.6)
	outside.reserved = batiments.reserved()
	if not Jeu.away() and Jeu.own():
		for b: String in Village.follow_coast(self):
			outside.reserved = batiments.reserved()
			news.push("L'île a grandi !", Style.icon(FOLLOWS[b][0]), [[null, FOLLOWS[b][1]]])
	if not Jeu.away() and not Jeu.monde.has("ports"):
		harbours_news(Village.harbours(self))
		outside.reserved = batiments.reserved()
	if not Jeu.away() and not Jeu.creative() and Village.cave(self):
		outside.reserved = batiments.reserved()
	if not Jeu.away() and not Jeu.creative():
		var opened := Village.lodge(self)
		if not opened.is_empty():
			outside.reserved = batiments.reserved()
			if Jeu.state.started and Jeu.flag("rencontre_aubin"):
				if "pension" in opened:
					Courrier.deliver("aubin", "Une maison pour les marchands", Courrier.fill("{nom},\n\nDepuis le temps qu'ils dormaient derrière leur comptoir ! Les marchands ont enfin un vrai toit : la Maison des marchands, à l'ouest du village.\n\nLe soir, chacun ferme sa boutique et rentre. Le matin, il revient ouvrir. Et le mercredi, le samedi et le dimanche, de 8 heures à midi, c'est le marché : ils vendent dehors, devant leur porte.\n\nPasse les voir un soir, dans la salle commune. Il y a un piano.\n\nAubin"), "", 0)
				if "galerie" in opened:
					Courrier.deliver("aubin", "Une boutique avec une couronne", Courrier.fill("{nom},\n\nUne boutique s'est posée cette nuit, juste après le pont. Elle a une couronne sur le toit. Ne me demande pas comment.\n\nC'est la Galerie des Merveilles. Opaline, qui la tient, garde des tenues qui brillent, des compagnons que personne n'a jamais vus et un piano qui fait des aurores.\n\nRegarder et essayer, c'est gratuit. Pour emporter, il faut de vrais euros : ça se demande à un adulte. Rien là-dedans ne te rendra plus fort, seulement plus joli.\n\nAubin"), "", 0)
	if not Jeu.away() and not Jeu.creative():
		var added := Village.complete(self)
		if added > 0:
			outside.reserved = batiments.reserved()
			if Jeu.state.started and Jeu.flag("rencontre_aubin"):
				Courrier.deliver("aubin", "Le village est ouvert !", Courrier.fill("{nom},\n\nTous les magasins sont là : tu n'as plus à les construire. Chacun a son enseigne, tu ne peux pas te tromper.\n\nMon bureau est à la mairie, tout près de chez toi. C'est là que l'on demande à agrandir sa maison, ou à en bâtir une pour un villageois. Passe me voir, de 7 h à 22 h.\n\nPour savoir quoi faire, touche la ligne des quêtes, en haut à gauche. Et en mode construction, tout se déplace : les maisons, les magasins, et même la mairie.\n\nAubin"))
		if int(Jeu.monde.get("plan", Village.PLAN)) < Village.PLAN:
			Village.relier(self)             # une partie d'avant les rues : chaque porte reçoit son allée, personne ne bouge
	if not Jeu.away():
		if Jeu.monde.has("libre"):
			for id: String in Jeu.monde.batiments:
				if Jeu.monde.batiments[id].b == "maison" and not Jeu.monde.poses.values().any(func(o: Dictionary) -> bool: return o.i == "boite_lettres"):
					outside.put(Monde.boite(Jeu.monde))
					break
		Village.count_common(Jeu.monde)
	for s in systems:
		stage = "charge " + s.get_script().get_global_name()
		await s.load_world()
		if Souffle.due():
			await Souffle.wait()
	stage = "trouvailles"
	await pickups.refresh()
	stage = "divers"
	step.call(0.8)
	places.set_stone_awake(Jeu.quest("pierre") in ["reveillee", "finie"])
	if day.env:
		stage = "herbe"
		await world.build_grass(Settings.q().grass)
	# les chemins se calculent sur un autre cœur ; on attend la fin avant de rendre la main
	stage = "trajets"
	await walk.build_aside()
	step.call(0.9)
	for s in systems:
		stage = "pret " + s.get_script().get_global_name()
		await s.world_ready()
		if Souffle.due():
			await Souffle.wait()
	Souffle.stop()
	get_viewport().disable_3d = false
	_shown = Jeu.monde
	_shown_day = Clock.tour


func harbours_news(moved: int) -> void:
	## Une partie déjà commencée apprend l'arrivée du paquebot par une lettre.
	if not Jeu.state.started or not Jeu.flag("rencontre_aubin") or Jeu.creative():
		return
	Courrier.deliver("aubin", "Un paquebot sur la plage !", Courrier.fill("{nom},\n\nTu ne vas pas y croire : un grand quai est arrivé sur la plage, à l'ouest, et un paquebot s'y est amarré. Il va jusqu'à Belle-Étoile, la grande ville, à partir du niveau %d.\n\nLe petit port, lui, s'est installé les pieds dans l'eau, contre son ponton. C'est toujours de là que l'on part vers les îles rêvées.%s\n\nAubin" % [Ville.open_level(), "\n\nCe que tu avais posé à cet endroit t'attend dans ta réserve, rien n'est perdu." if moved > 0 else ""]))


func reserved_spots(ignore := "") -> Array:
	return batiments.reserved(ignore) + places.keep_clear() + welcome.keep_clear()


func _grass_ok(x: float, z: float) -> bool:
	## L'herbe décorative laisse la place aux bâtiments, aux chemins et aux champs.
	return not garden.covers(x, z) and not batiments.covers(x, z) and not digs.covers(x, z) and walk.slick(x, z) <= 0.0


func _build_ui() -> void:
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = Hud.new()
	layer.add_child(hud)
	hud.set_visible_hud(false)
	hud.modulate.a = 0.0
	hud._show = 0.0
	tags = Etiquettes.new()
	tags.main = self
	tags.visible = false
	layer.add_child(tags)
	layer.move_child(tags, 0)            # sous les boutons et les fenêtres
	hud.action_pressed.connect(_on_action)
	hud.action_touched.connect(_aim)
	hud.jump_pressed.connect(_on_jump)
	hud.emote.connect(_on_emote)
	hud.emotes_shown.connect(func() -> void: hud.show_duos(duos.partner()))
	hud.duo.connect(func(k: String) -> void: duos.ask(k))
	hud.open_bag.connect(func() -> void: _open_bag())
	hud.open_settings.connect(_open_settings)
	hud.open_map.connect(_open_map)
	hud.open_quests.connect(func() -> void: open_quests())
	hud.open_book.connect(_open_book)
	hud.second_pressed.connect(_on_second)
	hud.ride_pressed.connect(func(id: String) -> void: wheels.toggle(id))
	hud.open_build.connect(func() -> void: chantier.open())
	hud.open_friends.connect(_open_friends)
	hud.open_chat.connect(_open_chat)
	hud.open_phone.connect(func() -> void: phone.open())
	hud.tapped.connect(_on_tap)
	hud.cam_drag.connect(func(rel: Vector2) -> void:
		var k: float = 0.0052 * float(Settings.get_v("cam_speed"))
		cam.rotate_by(rel.x * k, rel.y * k * 0.8 * (-1.0 if Settings.get_v("cam_invert") else 1.0)))
	box = DialogueBox.new()
	layer.add_child(box)
	news = Annonce.new()
	layer.add_child(news)
	hud.banner = news
	news.hud = hud
	box.advanced.connect(_on_advanced)
	box.line_finished.connect(func() -> void:
		if talk_with:
			talk_with.rig.set_talking(false)
		Son.hush())


func _warm_up() -> void:
	## Affiche une fois chaque type de décor derrière l'écran de chargement : les shaders sont prêts pour le jeu.
	## Les décors arrivent un par un, pour que la barre d'étoiles avance au lieu de rester figée.
	player.teleport(START, Vector2(0.3, 1))
	cam.dist = 13.0
	cam.pitch = 0.9
	cam.snap()
	get_viewport().scaling_3d_scale = 0.25      # personne ne voit ces images : petites, elles préparent les matières aussi bien
	var parts: Array[Node3D] = []
	var same: Array[Node3D] = []         # touffes d'herbe : une seule matière, inutile de les découvrir une à une
	for n in world.get_children() + places.get_children():
		if n is Node3D and not n is Light3D and n != places and n.visible and not n.is_queued_for_deletion():
			n.visible = false
			if n is MultiMeshInstance3D and n.material_override == world._grass_mat:
				same.append(n)
			else:
				parts.append(n)
	var views := [[Vector3(-9, 7, 24), Vector3(-9, 0, 0)], [Vector3(30, 9, 14), Vector3(10, 1, 0)], [Vector3(-12, 16, -22), Vector3(-19, 8, -33)]]
	cam.set_shot(views[0][0], views[0][1], 60.0)
	cam.shot_now()
	for i in parts.size():
		if is_instance_valid(parts[i]):
			parts[i].visible = true
		voile.loading(lerpf(0.62, 0.86, float(i + 1) / parts.size()), "On allume les lampes…")
		await _frames(1)
	for n in same:
		if is_instance_valid(n):         # sur un appareil lent, l'herbe a pu se refaire entre-temps
			n.visible = true
	await _frames(1)
	for k in ["etoile", "feuille", "petale", "coeur", "poussiere", "eau", "note", "bulle", "etincelle", "terre", "neige", "coton"]:
		fx.burst(k, player.global_position + Vector3(0, 0.6, 0), 2)
	# pluie, neige, feuilles et bulles aussi : sinon la première averse fige l'image le temps de les préparer
	meteo.warm = true
	var froth := swim._froth(player.global_position + Vector3(0.6, 0.3, 0.4))
	outside.set_process(false)
	var thin := Degage.sample(player.global_position + Vector3(0.4, 0.2, 0.2))      # la matière des bâtiments qui s'en vont
	world.add_child(thin)
	for v in views:
		cam.set_shot(v[0], v[1], 60.0)
		cam.shot_now()
		outside.lots.warm(true)          # la matière qui s'efface, puis la matière pleine : les deux sont prêtes
		await _frames(1)
		outside.lots.warm(false)
		await _frames(1)
	outside.set_process(true)
	meteo.warm = false
	froth.queue_free()
	thin.queue_free()
	voile.loading(0.90, "Presque prêt…")
	day.apply(22.0)
	await _frames(2)
	voile.loading(0.95)
	_make_room("maison:salon")
	day.indoor = true
	cam.set_shot(Interieur.ORIGIN + Vector3(0, 3.4, 6.6), Interieur.ORIGIN + Vector3(0, 0.9, 0), 46.0)
	cam.shot_now()
	room.poses.set_process(false)
	await _frames(2)
	room.poses.lots.warm(true)
	await _frames(1)
	day.indoor = false
	_drop_room()
	cam.clear_shot(true)
	cam.dist = CameraRig.WALK
	cam.pitch = 0.42
	Settings.apply_relief(get_viewport())
	voile.loading(0.98)
	await _frames(1)


func apply_quality() -> void:
	var q: Dictionary = Settings.q()
	Settings.apply_viewport(get_viewport())
	day.sun.shadow_enabled = Settings.get_v("shadows")
	RenderingServer.global_shader_parameter_set("plein_soleil", 1.0 if Settings.get_v("shadows") else 0.0)
	if spots.on == Settings.get_v("shadows"):
		spots.turn(not Settings.get_v("shadows"))
	day.sun.directional_shadow_max_distance = q.shadow_dist
	day.rim = q.rim
	day.env.adjustment_enabled = q.eclat > 1.0
	day.env.adjustment_saturation = q.eclat
	day.env.adjustment_contrast = 1.0 + (q.eclat - 1.0) * 0.4
	beams.turn(q.finesse > 1.5)
	day.env.glow_enabled = q.glow
	if q.glow:
		day.env.glow_intensity = 0.55
		day.env.glow_bloom = 0.04
		day.env.glow_hdr_threshold = 0.92
		day.env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	if world._density != q.grass:
		world.thin_grass(q.grass, player.pos2() if player else Vector2.ZERO)
	nature.set_detail(q.leaf, q.flowers)
	outside.set_detail(clampf(q.leaf / 22.0, 0.6, 1.3), q.leaf > 12.0)
	pickups.set_detail(q.leaf > 20.0)
	lights.count = q.lights


func day_hour() -> float:
	return Clock.hour if scene_hour < 0.0 else scene_hour


func _on_setting(key: String) -> void:
	match key:
		"quality", "shadows":
			apply_quality()
			if key == "quality" and Settings.get_v("fps_auto"):
				Settings.set_v("fps", 30 if int(Settings.get_v("quality")) == 0 else 60)      # l'économique ménage la batterie
		"effects":
			fx.visible = Settings.get_v("effects")
			fx.process_mode = Node.PROCESS_MODE_INHERIT if fx.visible else Node.PROCESS_MODE_DISABLED
		"reduce_motion":
			cam.reduce = Settings.get_v("reduce_motion")
		"text_scale":
			Style.rescale(layer)
			hud._layout()
			box._layout()
		"ville_multi":
			if not Settings.get_v("ville_multi") and share.town.on:
				share.close()
				folk.recast()
			elif Settings.get_v("ville_multi"):
				share.town.enter()
		"ville_internet":
			if share.town.on:
				share.close()            # on cherche de nouveau, avec le nouveau choix
				folk.recast()
			share.town.enter()
		"multi":
			# fermé par un parent pendant une partie à plusieurs : elle s'arrête tout de suite
			if share.town.on and not Settings.get_v("multi"):
				share.close()
				folk.recast()
			elif not Settings.get_v("multi") and share.role == "ami":
				share.go_back()
			elif not Settings.get_v("multi"):
				share.close("Ton île est refermée")
		"salon_internet":
			if not Settings.get_v("salon_internet") and share.link == share.tress:
				if share.role == "ami" and share.by_web():
					share.go_back()
				elif share.role == "hote":
					share.tress.close_web()


# --- titre et création --------------------------------------------------------------------------

var _booted := false                     ## faux pendant le tout premier chargement
var _hot_said := false                   ## on a déjà dit une fois que ce téléphone peinait


func _show_title() -> void:
	_booted = true
	for c in layer.get_children():
		if c is Titre:
			layer.remove_child(c)
			c.queue_free()
	mode = Mode.TITRE
	news.clear()
	Clock.running = false
	_leave_room_now()
	player.visible = false
	hud.set_visible_hud(false)
	Clock.home()
	Jeu.read_clock()
	day.apply(Clock.hour)                # derrière le titre, il est la même heure que dehors
	lights.night = day.night
	aubin.visible = true
	aubin.force_near(Vector2(-12.9, 0.5), Vector2(0.45, 1.0))
	_title_t = 0.0
	_title_shot()
	cam.shot_now()
	Son.music("musique_titre", 1.5)
	Son.ambience({"vagues": 0.35, "oiseaux": 0.5 * (1.0 - day.night), "grillons": 0.0 if Saison.of() == "hiver" else 0.35 * day.night})
	var t := Titre.new()
	t.resume.connect(_resume)
	t.start_new.connect(_create)
	t.settings.connect(_open_settings)
	t.local.connect(_open_friends)
	t.showcase.connect(_visit_showcase)
	layer.add_child(t)
	panel = t
	if _then == "" and NeufPanel.due():
		t.tell_news()
	elif _then == "" and not Settings.get_v("conseil_vu") and not NeufPanel.muted:
		t.advise()
	if _then != "":
		# le personnage vient d'être créé pour rejoindre un ami : on reprend là où l'on en était
		var page := _then
		_then = ""
		_open_friends(page)
	await _settle_down()
	voile.aim(Vector2(0.5, 0.5))
	await voile.open(0.9)
	Modeles.done_fetching()


func _settle_down() -> void:
	## La vue se dessine d'abord derrière le voile : on n'ouvre qu'une fois les images redevenues régulières.
	var calm := 0
	var t0 := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	while calm < 4 and Time.get_ticks_msec() - t0 < 1600:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		calm = calm + 1 if now - last < 40000 else 0
		last = now


func _title_shot() -> void:
	## La maison à droite, le ciel et la mer derrière le logo ; léger balancement. La caméra se tient sur la place, assez
	## près pour que peu de choses se dessinent : l'accueil est plus léger que le jeu.
	var wide := clampf(get_viewport().get_visible_rect().size.aspect() / 2.2, 0.75, 1.1)
	var c := Vector3(-13.3 - 2.9 * wide, 3.9, -4.2)
	cam.set_shot(c + Vector3(6.6, 1.1, 10.4).rotated(Vector3.UP, sin(_title_t * 0.06) * 0.09), c, 50.0)


func _resume() -> void:
	Son.play("quete", -8.0)
	await voile.close()
	mode = Mode.CINEMATIQUE
	panel = null
	if Jeu.flag("reveil_a_venir"):
		# personnage créé pour rendre visite à un ami : son propre premier matin l'attend encore
		Jeu.state.flags.erase("reveil_a_venir")
		Clock.tour = 1
		Clock.beat = 0
		await _enter_play(false)
		await _wake_up()
		return
	# en solo, la partie reprend toujours chez soi, d'où qu'on l'ait quittée
	var home := Jeu.slot == "" and not _host_next and Jeu.flag("tutoriel")
	if home:
		Jeu.state.inside = "maison:salon"
	await _enter_play(true)
	await _frames(2)
	if home and inside and batiments.threshold("maison") != Vector2.INF:
		await _first_steps()
	else:
		await voile.open()
	_start_controls()


func _first_steps() -> void:
	## On ouvre les yeux dans son salon, on s'étire, on passe la porte : la journée commence devant chez soi.
	var door := player.pos2()
	player.teleport(room.open_spot(), Vector2(0, 1))
	player.avatar.set_expression("dort", 0.9)
	cam.snap()
	await voile.open()
	Son.play("soleil_leve", -9.0)
	await _wait(0.7)
	player.avatar.play_action("happy")
	player.avatar.set_expression("content", 2.5)
	await _wait(1.0)
	player.locked = false
	player.go_to(door)
	var t := 0.0
	while t < 2.2 and player.pos2().distance_to(door) > 0.35:
		await get_tree().process_frame
		t += get_process_delta_time()
	_busy = false
	await _go_out()
	player.avatar.play_action("wave")


func _visit_showcase() -> void:
	## L'île terminée, pour le créateur seulement : tout y est construit et ouvert. Rien ne s'y enregistre, aucune partie ne bouge.
	Son.play("quete", -8.0)
	await voile.close()
	mode = Mode.CINEMATIQUE
	panel = null
	var me := [Jeu.state.name, Jeu.state.look] if Jeu.has_save else []
	Jeu.use_slot(Vitrine.SLOT)
	Vitrine.prepare()
	if not me.is_empty():
		Jeu.state.name = me[0]
		Jeu.state.look = (me[1] as Dictionary).duplicate(true)
	Vitrine.quiet_day()
	Jeu.read_clock()
	await _enter_play(false)
	await _frames(2)
	await voile.say("Ton île, terminée. Promène-toi : rien ne s'enregistre ici.", 1.8)
	await voile.open()
	_start_controls()


func _create() -> void:
	mode = Mode.CREATION
	await voile.close()
	panel = null
	player.visible = true
	player.locked = true
	aubin.visible = false
	day.apply(9.2)                       # une belle lumière pour se choisir un visage, quelle que soit l'heure
	lights.night = day.night
	var spot := Vector2(-10.1, 2.9)
	var look: Dictionary = Avatar.default_look()
	player.teleport(spot, Vector2(0, 1))
	player.avatar.apply_look(look)
	player.avatar.play_loop("idle", 0.0)
	_creator = Createur.new(look, true)
	_wire_creator()
	_creator.done.connect(_on_created)
	_creator.cancelled.connect(func() -> void:
		await voile.close()
		_creator = null
		_show_title())
	layer.add_child(_creator)
	panel = _creator
	await _frames(1)
	_creator_shot(false)
	cam.shot_now()
	await _frames(1)
	await voile.open()
	player.avatar.play_action("wave")
	player.avatar.set_expression("content", 2.5)


func _wire_creator() -> void:
	_creator.turned.connect(func(dx: float) -> void:
		player.dir = player.dir.rotated(-dx * 0.011)
		player.rotation.y = atan2(player.dir.x, player.dir.y))
	_creator.look_edited.connect(func(l: Dictionary, slot: String) -> void:
		var shown := l.duplicate(true)
		if slot in ["hair", "hair_color", "page_cheveux"]:
			shown.hat = []               # le chapeau s'efface le temps de choisir la coiffure
		player.avatar.apply_look(shown)
		if slot in ["top", "bottom", "shoes", "hat", "bag", "neck", "all"]:
			player.avatar.play_action("turn_pose" if player.avatar.has_anim("turn_pose") else "show")
			player.avatar.set_expression("content", 2.0)
		elif slot in ["eyes", "brows", "mouth", "cheeks", "skin"]:
			player.avatar.set_expression("neutre")
		_creator_shot(slot in ["skin", "eyes", "eye_color", "brows", "mouth", "cheeks", "hair", "hair_color", "hat", "glasses", "jewel", "page_visage", "page_cheveux", "page_chapeau", "page_lunettes"]))


func _creator_shot(close_up: bool) -> void:
	## Le personnage est cadré dans la moitié gauche, le panneau occupe la droite.
	var p := player.global_position
	var front := Vector3(0, 0, 1) if not inside else Vector3(0.10, 0, 1).normalized()
	var right := Vector3(front.z, 0, -front.x)
	var d := 2.35 if close_up else 3.9
	var h := 0.66 if close_up else 0.42
	# décalage calculé d'après la forme de l'écran : téléphone allongé ou tablette
	var view := get_viewport().get_visible_rect().size
	var left := _creator.panel_left() if _creator else 0.5
	var shift := right * d * tan(deg_to_rad(17.0)) * (view.x / maxf(view.y, 1.0)) * (1.0 - left) * 1.06
	cam.set_shot(p + front * d + Vector3(0, h + d * 0.10, 0) + shift, p + Vector3(0, h, 0) + shift, 34.0)


func _on_created(look: Dictionary) -> void:
	mode = Mode.CINEMATIQUE
	await voile.close()
	_creator = null
	panel = null
	Jeu.erase()
	var n: String = look.name
	Jeu.state.name = n
	look.erase("name")
	Jeu.state.look = look.duplicate(true)
	Jeu.state.started = true
	Jeu.state.created = Time.get_datetime_string_from_unix_time(int(Clock.now()))
	Jeu.state.world = Monde.nouveau(randi_range(1, 99999))
	Jeu.state.songes = 100
	Jeu.read_clock()
	if _then != "":
		Jeu.set_flag("reveil_a_venir")
		Jeu.save_game()
		player.visible = false
		await load_island()
		_show_title()
		return
	await _enter_play(false)
	await _wake_up()


var _then := ""                      ## page du multijoueur à rouvrir une fois le personnage créé


func create_for(page: String) -> void:
	## Pas encore de personnage : on le crée d'abord, puis on revient au multijoueur.
	_then = page
	for c in layer.get_children():
		if c is Panneau or c is Titre:
			c.queue_free()
	_create()


func _enter_play(resume: bool) -> void:
	## Prépare l'île et le personnage d'après la partie en cours.
	player.visible = true
	player.avatar.apply_look(Jeu.state.look)
	if resume:
		Jeu.read_clock()
	if not (is_same(_shown, Jeu.monde) and _shown_day == Clock.tour and share.role == "" and not Jeu.away()):
		await load_island()              # sinon, c'est l'île de l'écran titre : elle est déjà prête
	aubin.visible = true
	folk.place_all()
	cam.clear_shot(true)
	var p := START
	if resume and Jeu.state.pos.size() >= 2:
		p = Vector2(Jeu.state.pos[0], Jeu.state.pos[1])
		if walk.blocked(p, 0.2):
			p = Vector2(walk.nearest_free(p))
			if p.x > 9000.0:
				p = START
	if resume and String(Jeu.state.inside).begins_with("maison"):
		_enter_room_now(Jeu.state.inside)
	else:
		_leave_room_now()
		player.teleport(p, Vector2(0.2, 1))
		cam.yaw = 0.85
		cam.pitch = 0.42
		cam.dist = CameraRig.WALK
	day.apply(Clock.hour)
	Clock.settle()                       # ce qui a poussé pendant l'absence se met en place derrière le voile
	cam.snap()
	_refresh_goal()


func _start_controls() -> void:
	mode = Mode.JEU
	player.locked = false
	Clock.running = true
	hud.set_visible_hud(true)
	_update_ambience(true)
	if _host_next and not Jeu.guest():
		# « Créer une île privée » depuis le titre : la partie est chargée, on ouvre aux amis
		_host_next = false
		if share.open_island():
			_open_friends()


var _host_next := false


func host_from_title(which: String) -> void:
	## Lance la partie choisie, puis l'ouvre aux amis dès que le joueur a la main.
	for c in layer.get_children():
		if c is Panneau:
			c.queue_free()
	if which != "":
		var look: Dictionary = Jeu.state.look.duplicate(true)
		var nom: String = Jeu.state.name
		Jeu.use_slot(which)
		if not Jeu.has_save:
			Jeu.fresh(nom, look)
			Jeu.read_clock()
			if which == "_creatif":
				Jeu.state.world = Monde.creative(randi_range(1, 99999))
				Avancee.unlock(Jeu.state)
			else:
				Jeu.state.world = Monde.nouveau(randi_range(1, 99999))
				Jeu.state.world["nom"] = "L'île commune"
				Jeu.set_flag("reveil_a_venir")
			Jeu.save_game()
	_host_next = true
	(panel as Titre)._leave((panel as Titre).resume)


func resume_home() -> void:
	## Le titre vient de s'afficher au retour d'une visite : on reprend sa partie sans rien avoir à toucher.
	while not voile.is_open():
		await get_tree().process_frame
	if panel is Titre and Jeu.has_save and mode == Mode.TITRE:
		(panel as Titre)._leave((panel as Titre).resume)


func host_from_game(which: String) -> void:
	## Depuis une partie en cours : elle est enregistrée, puis l'on passe à l'île à plusieurs.
	save()
	await _back_to_title()
	while not voile.is_open():
		await get_tree().process_frame
	host_from_title(which)


func enter_from_game(p: Dictionary) -> void:
	## Vers une partie privée, depuis une autre partie : celle-ci est enregistrée, puis l'on passe par le titre.
	save()
	await _back_to_title()
	while not voile.is_open():
		await get_tree().process_frame
	var f := AmisPanel.new(share, "mes")
	layer.add_child(f)
	f.enter(p)


func invited(from: int) -> void:
	## Un ami propose un échange. Occupé à autre chose, on décline poliment.
	if mode != Mode.JEU or _busy:
		share._trades.answer(false)
		return
	var q := Question.new("%s propose un échange" % share.friends[from].nom, "Chacun pose ses objets sur la table, et vous validez ensemble.", "Voir", "Plus tard")
	q.answered.connect(func(ok: bool) -> void: share._trades.answer(ok))
	_open_panel(q)


func open_trade() -> void:
	if panel is Panneau:
		(panel as Panneau).close()
		await _frames(1)
	if mode == Mode.JEU:
		_open_panel(TrocPanel.new(share))
	else:
		share._trades.leave()


func _wake_up() -> void:
	## Première minute : le rêve, le réveil sur l'herbe, la rencontre avec Aubin.
	Son.music("", 1.2)
	Son.ambience({"vagues": 0.5})
	player.locked = true
	var spot := START
	var g := walk.height(spot.x, spot.y)
	player.lie_at(Vector3(spot.x, g + 0.02, spot.y), deg_to_rad(50.0))
	player.avatar.set_expression("dort")
	aubin.force_near(spot + Vector2(4.6, -2.2), Vector2(-1.0, 0.3))
	aubin.visible = false
	await voile.say("Cette nuit, tu as fait un rêve très doux.", 2.0)
	await voile.say("Si doux qu'il s'est mis à flotter…", 1.8)
	var at := player.global_position + Vector3(0, 0.30, 0)
	cam.set_shot(at + Vector3(1.6, 2.2, 2.0), at, 34.0)
	cam.shot_now()
	voile.aim(Vector2(0.5, 0.5))
	Son.music(_music_for(Clock.hour), 3.0)
	await voile.open(1.4)
	await _wait(1.3)
	player.avatar.set_expression("reveur")
	await _wait(0.8)
	player.avatar.set_expression("surpris", 2.0)
	player.stand_up(spot)
	player.avatar.play_action("surprise")
	Son.play("saut", -8.0)
	fx.burst("feuille", player.global_position + Vector3(0, 0.3, 0), 6)
	cam.yaw = 0.95
	cam.pitch = 0.34
	cam.dist = CameraRig.WALK
	cam.clear_shot()
	await _wait(1.2)
	aubin.visible = true
	var near := spot + Vector2(1.05, -1.05)
	aubin.walk_to(near)
	player.face_toward(aubin.global_position)
	await aubin.reached
	player.face_toward(aubin.global_position)
	await _wait(0.2)
	_talk(aubin)
	_tutorial = 0


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


# --- boucle -----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if mode == Mode.CHARGEMENT:
		return
	_names_t -= delta
	if _names_t <= 0.0:
		_names_t = 1.0
		_keep_names()
	_day_t -= delta
	if _day_t <= 0.0 and mode != Mode.TITRE and mode != Mode.CREATION:
		_day_t = 0.25
		day.apply(Clock.hour if scene_hour < 0.0 else scene_hour)
		lights.night = day.night
		if inside:
			room.apply(day.night, day.sky_color)
	if mode == Mode.TITRE:
		_title_t += minf(delta, 0.05)
		_title_shot()
		_ease_title(delta)
		return
	hud.quiet = at_play()
	var quiet := hud.quiet or box.is_open() or chantier.active or photo.active or _creator != null or jobs.step != "" or recess.step not in ["", "attente"] or abyss.swimming() or NouvelAn.minute \
		or Fanfare.alive > 0 or mode == Mode.CINEMATIQUE and cam.on_shot()
	if news.hold != quiet:
		news.hold = quiet                # les bonnes nouvelles attendent la fin de la conversation, du service ou de la partie
	if not inside:
		beams.update(delta, player.global_position, cam.cam.global_position, -day.sun.global_transform.basis.z, day_hour(), clampf(1.0 - meteo.gray * 1.6 - meteo.haze, 0.0, 1.0))
	_amb_t -= delta
	if _amb_t <= 0.0:
		_amb_t = 0.4
		_update_ambience(false)
	if mode != Mode.JEU:
		player.stick = drive.call() if drive.is_valid() else Vector2.ZERO
		return
	Jeu.state.stats.play_seconds += delta
	if not _asked_body and Jeu.corps() == "" and not NeufPanel.muted and panel == null and not _busy and not player.locked and not box.is_open() and not hud.quiet:
		_ask_body()
	if chantier.active:
		player.stick = Vector2.ZERO
		return
	for s in systems:
		s.tick(delta)
	_control()
	_find_interaction()
	_follow_pending(delta)
	_look_around()
	_exit_by_walking(delta)
	_tutorial_step()
	_watch_fps(delta)
	_save_t += delta
	if _save_t > SAVE_EVERY:
		_save_t = 0.0
		save()


var _asked_body := false


func _ask_body() -> void:
	## Une partie commencée avant la 0.23 : le jeu demande une fois si son personnage est un homme ou une femme.
	_asked_body = true
	var p := CorpsPanel.new()
	p.chosen.connect(func(c: String) -> void:
		var l: Dictionary = Jeu.state.look.duplicate(true)
		l["corps"] = c
		Jeu.set_look(l)
		player.avatar.play_action("happy")
		player.avatar.set_expression("content", 2.5)
		save())
	_open_panel(p)


func at_play() -> bool:
	## Une course, une partie ou une scène est en cours : aucune annonce, aucun petit mot ne vient se mettre devant les yeux du joueur.
	return race.running or finale.playing or flight.step != "" or riddles.regatta != null or band.step != "" or defis.step not in ["", "attente"] or cam.pilot.is_valid() or skate != null and skate.playing != ""


var _names_t := 0.0


func _keep_names() -> void:
	## Dans une autre langue, les noms choisis par les joueurs restent les leurs. On les note aussi en français : la langue peut changer
	## d'un instant à l'autre, et tout se traduit d'un coup.
	var l: Array = [Jeu.state.get("name", ""), Jeu.home.get("nom", ""), Jeu.monde.get("nom", ""), share.host_name]
	for p: Dictionary in Compagnons.all():
		l.append(p.n)
	for r: Dictionary in Ferme.store().values():
		if r.e != "abeille":
			l.append(r.get("n", ""))
	for d: Dictionary in Motifs.all():
		l.append(d.get("n", ""))
	for f: Dictionary in share.friends.values():
		l.append(f.get("nom", ""))
	Langue.keep(l)


func _control() -> void:
	var s := hud.stick
	var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if k != Vector2.ZERO:
		s = k.limit_length(1.0) * (1.0 if not Input.is_key_pressed(KEY_SHIFT) else 0.55)
	if s != Vector2.ZERO:
		pending = null
		_hide_marker()
		if player.sitting and not _busy and not pair.carried():
			_stand_up()
	var f := cam.forward2()
	player.stick = (Vector2(-f.y, f.x) * s.x - f * s.y) if s != Vector2.ZERO else Vector2.ZERO


func _spots() -> Interactions:
	return room.inter if inside else inter


func _find_interaction() -> void:
	var i: Interactable = null
	if player.sitting:
		i = _stand_interaction()
	elif not _busy:
		i = _spots().best(player.global_position, player.dir, current)
		if i == null and current and current.enabled and current.kind == "habitant" and Vector2(current.pos.x, current.pos.z).distance_to(player.pos2()) < current.radius + 0.9:
			i = current                  # il marche : « Parler » ne s'efface pas sous le doigt au moment où on le touche
	if i != current:
		_offered = [current, Time.get_ticks_msec()]
	if i != current or (i and i.kind == "habitant"):
		current = i
		_said = i.label if i else ""
		if i:
			i.extra = _extras(i)
		if i and i.kind == "arbre" and not i.data.get("jeune", false):
			# on annonce ce qui tombera : les mêmes images que dans le sac
			var load := pickups.cargo(i.data.tree)
			hud.set_action(i, load)
			if load.is_empty():
				hud.say_empty()
		else:
			hud.set_action(i)
	elif i and (i.kind == "insecte" or i.label != _said):
		_said = i.label                  # l'action a changé sous nos yeux (un œuf vient d'être pondu) : les boutons d'à côté aussi
		var more := _extras(i)           # l'arbre où il s'est posé est arrivé à portée de main, ou n'y est plus
		if more != i.extra:
			i.extra = more
			hud.set_action(i)


func _extras(i: Interactable) -> Array:
	## Actions secondaires, selon les outils que l'on possède.
	var out := []
	if pair.carried():
		return out                       # derrière un ami, on ne pêche pas et l'on n'arrose rien
	if i.kind == "arbre" and not i.data.get("jeune", false) and (pickups.wood_left(i.data.tree) > 0 or not Bucheron.can(i.data.tree)):
		out.append(["bois", "Couper du bois", "hache"])
	for s in systems:
		out.append_array(s.extras(i))
	var o := _beside(i) if out.size() < 3 and i.kind != "debout" else null
	if o:
		out.append([o.kind, o.label, o.icon])
	return out


const AUSSI := ["lampe", "mairie"]   ## ce que le gros bouton cache souvent, dans une pièce : un petit bouton pour lui aussi
const PAR_TERRE := ["eau_peche", "fouille", "trou", "objet", "fleur", "greve"]      ## ce qui prend le bouton aux pieds de quelqu'un : « Parler » reste alors à côté


func _beside(i: Interactable) -> Interactable:
	## La lampe ou le registre à portée de main, quand l'action proposée est une autre.
	var kinds: Array = AUSSI if inside else (["habitant"] if i.kind in PAR_TERRE else [])
	if kinds.is_empty():
		return null
	for o in _spots()._near(player.global_position):
		if o != i and o.enabled and o.kind in kinds and Vector2(o.pos.x, o.pos.z).distance_to(player.pos2()) <= o.radius:
			return o
	return null


func refresh_action() -> void:
	## L'action proposée a pu changer (outil gagné, objet modifié) : on la recalcule.
	current = null
	hud.set_action(null)


func _on_second(kind: String) -> void:
	if mode != Mode.JEU or _busy:
		return
	# ce que montrait le bouton quand le doigt s'est posé ; si l'insecte s'est envolé entre-temps, l'arbre, lui, est toujours là
	var i := hud.more_of
	if i == null or not i.enabled or Vector2(i.pos.x, i.pos.z).distance_to(player.pos2()) > i.radius + 0.9:
		i = current if current != null else _spots().best(player.global_position, player.dir)
	if i != null:
		pending = null
		second_on(i, kind)


func second_on(i: Interactable, kind: String) -> void:
	## Une action secondaire, sur ce que l'on a devant soi.
	if (kind in AUSSI or kind == "habitant") and i.kind != kind:
		var o := _beside(i)
		if o:
			_act(o)
		refresh_action()
		return
	player.face_toward(i.pos)
	if kind == "bois" and i.kind == "arbre":
		if not share.refuse(i):
			if _lacks("hache", "couper du bois"):
				return
			await _use_tool("hache", func() -> String: return pickups.chop(i, player.global_position), ["bois", i.data.tree])
			if pickups.wood_left(i.data.tree) <= 0:
				refresh_action()                 # plus de bois aujourd'hui : on propose de l'abattre
		return
	for s in systems:
		if s.second(i, kind):
			return


var _stand_i: Interactable


func _stand_interaction() -> Interactable:
	if _stand_i == null:
		_stand_i = Interactable.make("debout", Vector3.ZERO, 1.0, "Se lever", "fleche_g", {}, 0)
		_stand_i.icon = "saut"
	_stand_i.label = "Descendre" if fun != null and fun.perch != "" or pair.carried() else "Se lever"
	return _stand_i


func _look_around() -> void:
	## Le personnage tourne la tête vers l'habitant qu'il croise, et ne lui marche pas sur les pieds.
	var v := folk.nearest(player.pos2())
	player.neighbour = v if not inside else null
	if v == null:
		player.avatar.look_forward()
		return
	var d := v.pos2() - player.pos2()
	if d.length() < 0.6 or player.dir.dot(d.normalized()) > -0.1:
		player.avatar.look_toward(v.global_position + Vector3(0, 0.85, 0))
	else:
		player.avatar.look_forward()


var drive := Callable()              ## dans la grande cage, c'est elle qui donne la direction voulue


func _exit_by_walking(delta: float) -> void:
	if not inside or _busy or room is LieuSpecial:
		return
	var l := player.global_position - Interieur.ORIGIN
	if l.z > room.front - 0.34 and absf(l.x) < 0.80 and player.stick.y > 0.35:
		_exit_push += delta
		if _exit_push > 0.22:
			_exit_push = 0.0
			_go_out(room.plan.get("retour", ""))
	else:
		_exit_push = 0.0


func _on_step(surface: String, running: bool) -> void:
	Son.step(surface, running)
	if inside:
		return
	var p := player.global_position
	if surface == "eau" or (surface == "sable" and p.y < 0.03):
		fx.burst("eau", p + Vector3(0, 0.05, 0), 5)
		if surface != "eau":
			Son.step("eau", running)
	elif running and surface in ["terre", "sable"]:
		fx.burst("poussiere", p + Vector3(0, 0.04, 0), 2)


func _on_slide(begins: bool) -> void:
	## Sur la glace : du givre derrière nous, et un long « fssss » quand on se laisse porter.
	if begins:
		Son.play("glissade", -12.0, 1.3)
	else:
		fx.burst("neige", player.global_position + Vector3(-player.dir.x * 0.25, 0.05, -player.dir.y * 0.25), 2)


func _on_jump() -> void:
	if mode != Mode.JEU or _busy:
		return
	if player.sitting:
		_stand_up()
	elif player.floats():
		sea.overboard()
	elif abyss.below():
		abyss.kick()
	elif player.swimming:
		swim.hop_out()
	else:
		player.jump()


func _music_for(h: float) -> String:
	## L'air du moment : le jeu en cours, le lieu, la fête, puis l'heure, le temps et la saison.
	var air := defis.game.tune() if defis.playing() and defis.game else ""
	if air != "":
		return "musique_" + air if air != "-" else ""      # « - » : le jeu veut le silence (les chaises musicales)
	if race.running or games.playing() and games.kind == "etoiles":
		return "musique_course"
	if games.playing():
		return "musique_fete"
	if inside:
		var there: String = {"boutique": "boutique", "jardinerie": "boutique", "couture": "boutique", "garage": "boutique", "remise": "boutique", "atelier": "boutique", "musee": "musee", "bibliotheque": "musee", "mairie": "musee", "cafe": "cafe", "salle_fetes": "fete", "loisirs": "fete",
			"mille_tiroirs": "boutique", "paillette": "boutique", "coiffeur": "boutique", "verriere": "boutique", "casserole": "cafe", "octave": "musee", "voisins": "musee", "palais_jeux": "fete", "piste": "fete", "circuit_auto": "fete", "circuit_moto": "fete", "cage": "combat", "musee_mer": "musee", "musee_serre": "musee", "arene": "fete", "parcours": "fete", "manoir": "grotte", "galerie": "musee", "abysses": "abysses", "fosse": "abysses", "temple": "abysses"}.get(room.lieu, "")
		if there != "":
			return "musique_" + there
		if room is Grotte:
			return "musique_grotte"
	elif not events.here.is_empty() and player.pos2().distance_to(events.center) < (21.0 if Son.playing() == "musique_fete" else 16.0):
		return "musique_fete"
	if Jeu.in_town():
		return Plaisirs.music(player.pos2(), h)
	if Nuages.here():
		return "musique_nuages_nuit" if CielDecor.night() else "musique_nuages"
	if Cimes.here() != "":
		return "musique_volcan" if Cimes.here() == "volcan" else "musique_froid"
	if Jeu.dream():
		return "musique_reve"
	if h >= 20.4 or h < 5.0:
		return "musique_nuit"
	if h < 9.0:
		return "musique_matin"
	if h >= 17.6:
		return "musique_soir"
	if Saison.raining():
		return "musique_pluie"
	# en journée, l'air de la saison et celui de l'île se relaient
	var own: String = {"ete": "musique_ete", "automne": "musique_automne", "hiver": "musique_hiver"}.get(Saison.of(), "musique_jour")
	return own if int(h / 1.8) % 2 == 0 else ("musique_jour" if own != "musique_jour" else "musique_ete" if Clock.today() % 2 == 0 else "musique_jour")


func _update_ambience(now: bool) -> void:
	if mode in [Mode.TITRE, Mode.CHARGEMENT, Mode.CINEMATIQUE]:
		return
	var h := Clock.hour
	Son.music(_music_for(h), 0.8 if now else 4.0)
	var birds := smoothstep(5.2, 6.4, h) * (1.0 - smoothstep(18.6, 20.0, h))
	var crickets := maxf(smoothstep(19.6, 21.2, h), 1.0 - smoothstep(4.4, 5.8, h))
	if inside:
		var soft := {"vagues": 0.10, "oiseaux": birds * 0.16, "grillons": crickets * 0.16}
		if room is Grotte:
			soft = caves.sounds()
		if abyss.below():
			Son.ambience({"sous_leau": 0.95 if abyss.swimming() else 0.30})
			return
		meteo.sounds(soft)
		Son.ambience(soft)
		return
	var p := player.pos2()
	var c := world.eaux.nearest_fall(p)
	var fire := outside.closest("feu", p).distance_to(p)
	var river := 0.0
	for a in 8:
		for d in [2.5, 6.0]:
			var q: Vector2 = p + Vector2.from_angle(a * TAU / 8.0) * d
			if data.level(q.x, q.y) > IslandData.SEC:
				river += 0.16 if d < 3.0 else 0.07
	var amb := {
		"vagues": clampf(0.18 + smoothstep(28.0, 6.0, data.shore(p.x, p.y)) * 0.82, 0.0, 1.0),
		"oiseaux": birds * 0.75, "grillons": crickets * 0.62,
		"riviere": clampf(river, 0.0, 0.75), "cascade": smoothstep(17.0, 3.0, c) * 0.9,
		"feu": smoothstep(8.0, 1.2, fire) * 0.9,
	}
	if cimes.lava:
		amb["lave"] = smoothstep(15.0, 2.2, cimes.lava.distance_to(p)) * 0.95
	meteo.sounds(amb)
	Son.ambience(amb)
	fx.near_cherry(nature.cherry_near(p))


func _ease_title(delta: float) -> void:
	## L'accueil aussi s'allège quand l'appareil peine. Les réglages, eux, ne changent qu'en jeu.
	if Settings.get_v("quality_auto") and voile.is_open() and Settings.allege.frame(delta, float(Settings.get_v("fps"))):
		Settings.apply_relief(get_viewport())


func _watch_fps(delta: float) -> void:
	## Réglage automatique : baisse la qualité d'un cran si l'appareil ne suit pas.
	if Settings.allege.frame(delta, float(Settings.get_v("fps"))):
		Settings.apply_relief(get_viewport())
		fx.amount = Settings.q().fx * Settings.allege.effects()
		_fps_acc = 0.0
		_fps_n = 0
	_fps_acc += delta
	_fps_n += 1
	if _fps_acc < 9.0:
		return
	var fps := _fps_n / _fps_acc
	_fps_acc = 0.0
	_fps_n = 0
	var q: int = Settings.get_v("quality")
	if fps >= float(Settings.get_v("fps")) * 0.72:
		_fps_low = 0
		return
	if Settings.allege.level < Allege.MAX:
		return                           # l'allègement du moment n'a pas encore tout donné
	if not Settings.get_v("quality_auto"):
		# c'est le joueur qui a choisi : on ne change rien à sa place, on le lui dit une fois
		if q > 0 and not _hot_said:
			_hot_said = true
			hud.toast("Ton téléphone peine un peu. Réglages, Graphismes : « %s » serait plus fluide" % Settings.QUALITY_NAMES[q - 1], Style.icon("reglages"))
		return
	if q > 0:
		Settings.allege.reset()
		Settings.set_v("quality", q - 1)
		hud.toast("Graphismes ajustés : %s" % Settings.QUALITY_NAMES[q - 1], Style.icon("reglages"))
		return
	# déjà au plus léger : 30 images régulières valent mieux que 40 qui sautent, puis on simplifie les ombres
	_fps_low += 1
	if _fps_low < 2:
		return
	_fps_low = 0
	if int(Settings.get_v("fps")) > 30 and Settings.get_v("fps_auto"):
		Settings.set_v("fps", 30)
		hud.toast("Graphismes ajustés : 30 images par seconde", Style.icon("reglages"))
	elif Settings.get_v("shadows") and Settings.get_v("shadows_auto"):
		Settings.set_v("shadows", false)
		hud.toast("Graphismes ajustés : ombres simplifiées", Style.icon("reglages"))


# --- toucher et actions -------------------------------------------------------------------------

func _make_marker() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = load("res://assets/textures/p_anneau.png")
	mat.albedo_color = Color("#fff3c9")
	mat.disable_fog = true
	mat.no_depth_test = false
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m


func _show_marker(p: Vector3) -> void:
	_marker.position = p + Vector3(0, 0.05, 0)
	_marker.visible = true
	_marker.scale = Vector3.ONE * 0.5
	create_tween().tween_property(_marker, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _hide_marker() -> void:
	_marker.visible = false


func ground_under(screen: Vector2) -> Vector3:
	## Point du sol visé par le doigt (avance le long du rayon jusqu'au relief).
	var o := cam.cam.project_ray_origin(screen)
	var d := cam.cam.project_ray_normal(screen)
	var w := player.walk
	var t := 0.5
	while t < 60.0:
		var p := o + d * t
		if p.y <= w.height(p.x, p.z):
			var a := t - 0.25
			var b := t
			for i in 6:
				var m := (a + b) * 0.5
				var q := o + d * m
				if q.y <= w.height(q.x, q.z):
					b = m
				else:
					a = m
			return o + d * b
		t += 0.25
	return Vector3.INF


func _on_tap(screen: Vector2) -> void:
	if mode != Mode.JEU or _busy:
		return
	var g := ground_under(screen)
	if g == Vector3.INF:
		return
	for s in systems:
		if s.world_tap(screen, g):
			return
	var tol := 58.0 * get_viewport().get_visible_rect().size.y / 720.0
	var i := _spots().pick(cam.cam, screen, g, tol)
	if int(Settings.get_v("control")) == 1:
		# à la manette, le doigt ne déplace jamais le personnage : il agit seulement sur ce qui est déjà à portée de main
		if i and i.enabled and not player.sitting and _in_reach(i):
			_act(i)
		return
	if player.sitting:
		_stand_up()
	if i:
		pending = i
		_repath = 0.0
		_show_marker(Vector3(i.pos.x, player.walk.height(i.pos.x, i.pos.z), i.pos.z))
		_go_pending()
	else:
		pending = null
		if player.go_to(Vector2(g.x, g.z)):
			_show_marker(g)
		else:
			_hide_marker()


func _in_reach(i: Interactable) -> bool:
	var p := Vector2(i.pos.x, i.pos.z)
	return player.pos2().distance_to(p) < i.radius + 0.35 and absf(i.pos.y - player.global_position.y) < 2.2


func _go_pending() -> void:
	var p := Vector2(pending.pos.x, pending.pos.z)
	var to := pending.stand
	if to != Vector2.INF and player.go_to(to) and player.path[-1].distance_to(to) < 0.3:
		return
	if to == Vector2.INF and player.pos2().distance_to(p) < pending.radius * 0.8 and player.walk.same_level(player.pos2(), p):
		return                           # déjà à portée
	var pts := player.walk.approach(player.pos2(), p, pending.radius)
	if pts.is_empty():
		player.go_to(p)
	else:
		player.follow(pts)


func _follow_pending(delta: float) -> void:
	if pending == null:
		if _marker.visible and player.path.is_empty():
			_hide_marker()
		return
	if not pending.enabled:
		pending = null
		_hide_marker()
		return
	var p := Vector2(pending.pos.x, pending.pos.z)
	var d := p.distance_to(player.pos2())
	var close_enough: bool = player.path.is_empty() and d < pending.radius or (d < pending.radius * 0.86 if pending.stand == Vector2.INF else pending.stand.distance_to(player.pos2()) < 0.3)
	if close_enough and player.walk.same_level(player.pos2(), p):
		var i := pending
		pending = null
		_hide_marker()
		player.stop_path()
		_act(i)
		return
	_repath += delta
	if pending.kind == "habitant" and _repath > 0.6:
		_repath = 0.0
		_marker.position = pending.pos + Vector3(0, 0.05, 0)
		_go_pending()
	elif player.path.is_empty() and _repath > 0.5:
		pending = null
		_hide_marker()


func _on_arrived() -> void:
	if pending == null:
		_hide_marker()


func _aim() -> void:
	## Le doigt vise ce que l'œil a vu : si le bouton vient de changer à l'instant (un habitant qui s'éloigne devant une porte),
	## c'est l'action d'avant que l'on voulait.
	_aimed = _offered[0] if _offered[0] != null and Time.get_ticks_msec() - int(_offered[1]) < 260 else current


func _on_action() -> void:
	if mode != Mode.JEU or _busy:
		return
	var i := _aimed
	_aimed = null
	if i == null or not i.enabled or player.sitting or Vector2(i.pos.x, i.pos.z).distance_to(player.pos2()) > i.radius + 0.9:
		i = current
	if i:
		pending = null
		_act(i)


func _act(i: Interactable) -> void:
	if _busy or not i.enabled and i.kind != "debout":
		return
	wheels.step_off()                    # les deux mains sont prises : le véhicule retourne dans la poche
	if i.kind not in ["debout"]:
		player.face_toward(i.pos)
	if share.refuse(i):
		return
	match i.kind:
		"debout":
			_stand_up()
		"objet", "fleur":
			_pick_up(i)
		"arbre":
			_shake(i)
		"habitant":
			_talk(folk.all[i.data.who])
		"ami":
			if i.data.has("voyage"):
				share.trip.meet(i.data.ami)
			elif not pair.act(i):            # arrêté sur un engin à deux places : on monte derrière lui
				share.meet(i.data.ami)
		"rocher":
			if _lacks("pioche", "casser ce rocher"):
				return
			_use_tool("pioche", func() -> String: return pickups.mine(i, player.global_position), ["rochers", i.data.id])
		"buisson":
			_rummage(i)
		"porte":
			_knock(i.data.get("lieu", "maison"))
		"passage":
			_go_in(i.data.vers)
		"sortie":
			_go_out(i.data.get("vers", ""))
		"chantier":
			_look_at_works(i.data.id)
		"assise":
			_sit(i)
		"lit":
			_bed_menu(i)
		"habits":
			_open_dressing(i)
		"panneau":
			Son.play("ui_ouvrir", -6.0)
			_open_panel(LecturePanel.new("Pancarte", Db.dialogues.panneau))
		"telescope":
			_telescope(i)
		"pierre":
			_touch_stone(i)
		"lampe":
			_toggle_lamp(i)
		"etabli", "conserve":
			_open_craft(i.kind)
		"cuisine":
			if Jeu.open("cuisine"):
				_open_craft("cuisine")
			else:
				Son.play("refus", -8.0)
				hud.toast("Les recettes de cuisine arrivent au niveau %d" % int(Db.cles.cuisine), Style.icon("verrou"))
		"reserve":
			_open_bag("reserve")
		"musique", "kiosque":
			_jukebox(i)
		"pancarte":
			_sign(i)
		"dessin":
			_drawing_of(i)
		"photo":
			_photo_of(i)
		"eau":
			_wish(i)
		_:
			for s in systems:
				if s.act(i):
					return


func _open_craft(where: String) -> void:
	var p := EtabliPanel.new(where)
	Son.play("ui_ouvrir", -6.0)
	p.made.connect(func(id: String, n: int) -> void:
		hud.toast(Db.item_name(id) + (" ×%d" % n if n > 1 else ""), Db.icon(id))
		if Db.recettes[id].lieu == "conserve":
			Jeu.stat("transformes", n)
		if Db.items[id].type == "produit":
			Jeu.discover(id, 0.0, n)
		if Db.items[id].type == "plat":
			Jeu.stat("plats", n)
			Jeu.discover(id, 0.0, n)
		if Db.items[id].type == "outil":
			news.push("Nouvel outil : %s" % Db.item_name(id).to_lower(), Db.icon(id), [[null, Db.items[id].desc]]))
	_open_panel(p)


func _house_works(level: int) -> void:
	## Commande payée : les travaux commencent, avec leur compte à rebours au-dessus de la maison.
	Jeu.monde.maison["travaux"] = {"l": level}
	Ouvrages.begin(Jeu.monde.maison.travaux, Ouvrages.seconds_for(Plans.TRAVAUX[level]))
	Son.play("marteau", -3.0)
	news.push("Les travaux commencent !", Style.icon("marteau"), [[Style.icon("maison"), Plans.TRAVAUX[level].nom], [Style.icon("chrono"), "Prêt dans %s" % Ouvrages.text(Ouvrages.left(Jeu.monde.maison.travaux))]], Style.PECHE)
	_refresh_goal()
	save()


func _look_at_works(id: String) -> void:
	## Devant un chantier : ce que l'on construit, et le temps qu'il reste.
	var o: Dictionary = Jeu.monde.batiments.get(id, {})
	if o.is_empty():
		return
	var t := "%s : %s de travaux." % [Db.batiments[o.b].nom, Ouvrages.note(o)] if o.has("fin") else "%s : ce sera fini dans %s." % [Db.batiments[o.b].nom, Clock.after()]
	if Jeu.own() and o.has("fin"):
		open_quests("faire", "travaux:" + id)
		return
	_narrate([t, "Tu peux aller te promener, ça avance tout seul. " + Ouvrages.DORMIR])


func finish_house(level: int) -> void:
	Jeu.monde.maison.niveau = level
	for k: String in Plans.PIECES:
		if int(Plans.PIECES[k].niveau) == level:
			Plans.open_piece(k)
	Jeu.gain(20 + level * 5)
	Jeu.stat("travaux")
	if not (inside and room.lieu.begins_with("maison")):
		# on est ailleurs : la maison grandit sans interrompre personne
		batiments.refresh("maison")
		walk.rebuild_area(Vector2(Jeu.monde.batiments.maison.x, Jeu.monde.batiments.maison.z), 8.0)
		world.refresh_grass(Vector2(Jeu.monde.batiments.maison.x, Jeu.monde.batiments.maison.z), 8.0)
		works._free_way()
		_tell_house(level, 0)
		return
	mode = Mode.CINEMATIQUE
	_busy = true
	player.locked = true
	hud.set_visible_hud(false)
	voile.aim(Vector2(0.5, 0.5))
	await voile.close(0.6)
	for k in 4:
		Son.play("marteau", -3.0, 0.92 + 0.06 * k)
		await _wait(0.34)
	batiments.refresh("maison")
	walk.rebuild_area(Vector2(Jeu.monde.batiments.maison.x, Jeu.monde.batiments.maison.z), 8.0)
	world.refresh_grass(Vector2(Jeu.monde.batiments.maison.x, Jeu.monde.batiments.maison.z), 8.0)
	var pushed := []
	if inside:
		_enter_room_now("maison:salon")
		pushed = room.moved
	await voile.open(0.6)
	_busy = false
	_start_controls()
	save()
	_tell_house(level, pushed.size())


func _tell_house(level: int, pushed: int) -> void:
	var l := [[Style.icon("porte"), "Une porte s'est ouverte : %s" % Plans.PIECES[_piece_of(level)].nom.to_lower()]] if _piece_of(level) != "" else [[Style.icon("plus"), "Ton salon a pris ses aises"]]
	if _piece_of(level) == "cuisine":
		l.append([Db.icon("cuisiniere"), "Une cuisinière t'y attend déjà"])
	if pushed > 0:
		l.append([Style.icon("deplacer"), "%d meuble%s poussé%s pour laisser le passage" % [pushed, "s" if pushed > 1 else "", "s" if pushed > 1 else ""]])
	Son.play("succes", -4.0)
	news.push(Plans.TRAVAUX[level].nom, Style.icon("maison"), l, Style.CORAIL)


func _piece_of(level: int) -> String:
	for k: String in Plans.PIECES:
		if int(Plans.PIECES[k].niveau) == level:
			return k
	return ""


func _jukebox(i: Interactable) -> void:
	## Un instrument, une radio ou le kiosque du jardin : on choisit l'air que l'on veut entendre.
	var p := ChoixPanel.new("Quel air on écoute ?", "Tous les jours, de 17 h à 19 h, il y a concert ici." if i.kind == "kiosque" else "")
	var pick := func(t: String) -> void:
		Son.choose(t)
		if t != "":
			fx.burst("note", i.pos + Vector3(0, 0.6, 0), 6)
		_update_ambience.call_deferred(true)
	p.options = [["La musique de l'île", "Elle change avec l'heure, le temps et la saison.", "ile", func() -> void: pick.call(""), true, Style.MENTHE]]
	for t: Array in Son.TRACKS:
		p.options.append([t[1], "En ce moment" if Son.chosen == t[0] else "", "note", func() -> void: pick.call(t[0]), true, Style.CORAIL if Son.chosen == t[0] else Style.LAVANDE])
	Son.play("ui_ouvrir", -5.0)
	_open_panel(p)


func _sign(i: Interactable) -> void:
	## Pancarte : on lit, et chez soi on peut écrire ce que l'on veut.
	var from: Poses = i.data.de
	var rec: Dictionary = from.store[i.data.pose]
	if from.decor or not Jeu.visite.is_empty():
		_narrate([rec.get("txt", "La pancarte est encore toute blanche.")])
		return
	Son.play("ui_ouvrir", -6.0)
	var p := SaisiePanel.new("Pancarte", rec.get("txt", ""), "Bienvenue chez moi !", 80, "Tes amis pourront la lire en visite.")
	p.check = Filtre.refuse
	p.written.connect(func(t: String) -> void:
		if t == "":
			rec.erase("txt")
		else:
			rec["txt"] = t
		save())
	_open_panel(p)


func open_drawings() -> void:
	## Le carnet à dessin, depuis le carnet ou devant le chevalet de Boréal.
	if not Motifs.reached():
		Son.play("refus", -8.0)
		hud.toast("Le carnet à dessin s'ouvre au niveau %d" % int(Db.cles.motifs), Style.icon("palette"))
		return
	Son.play("ui_ouvrir", -6.0)
	var p := DessinsPanel.new()
	p.main_ = self
	_open_panel(p)


func _photo_of(i: Interactable) -> void:
	## Un cadre : chez soi, on choisit dans son album la photo qu'il montre.
	var from: Poses = i.data.de
	var id: String = i.data.pose
	if Jeu.guest() or from.decor or from.room and not from.room.editable:
		hud.toast("Une belle photo de vacances", Style.icon("cadre"))
		return
	if Album.all().is_empty():
		hud.toast("Ton album est vide : prends d'abord une photo", Style.icon("camera"))
		return
	Son.play("ui_ouvrir", -6.0)
	var p := AlbumPanel.new()
	p.pick = "Mettre dans ce cadre"
	p.picked.connect(func(n: String) -> void:
		if from.store.has(id):
			Cadres.set_photo(id, n)
			from.refresh(id)
			Son.play("photo", -6.0)
			save())
	_open_panel(p)


func _drawing_of(i: Interactable) -> void:
	## Un objet à dessin : chez soi, on choisit ce que l'on met dessus. Chez un ami qui ne nous laisse pas construire, on
	## regarde, et l'on peut en garder une copie.
	var from: Poses = i.data.de
	var id: String = i.data.pose
	if from.decor or from.room and not from.room.editable or not Motifs.reached():
		open_drawings()
		return
	var rec: Dictionary = from.store.get(id, {})
	var now := Motifs.clean(rec.get("m", ""))
	if Jeu.guest() and Jeu.right() < Protocole.Droit.CONSTRUIRE:
		if now == "" or not Motifs.shown():
			hud.toast("Une étoile toute simple", Style.icon("palette"))
			return
		Son.play("ui_ouvrir", -6.0)
		_open_panel(DessinVuPanel.new(now, "Le dessin %s" % Style.de(share.host_name)))
		return
	Son.play("ui_ouvrir", -6.0)
	var it: Dictionary = Db.items[rec.i]
	var p := DessinsPanel.new("%s : quel dessin ?" % it.nom, "Mettre ici", now)
	p.main_ = self
	p.picked.connect(func(code: String) -> void:
		if not from.store.has(id):
			return
		from.store[id]["m"] = code
		from.refresh(id)
		Son.play("pinceau", -3.0)
		Jeu.stat("dessins_poses")
		share.hurry()
		save())
	_open_panel(p)


func _wish(i: Interactable) -> void:
	## Un vœu par jour, contre une piécette : la bonne étoile veille quelques minutes.
	if int(Jeu.state.records.get("voeu", -1)) == Clock.today():
		_narrate(["Ton vœu de la journée est déjà en route. Ces choses-là prennent un peu de temps."])
		return
	_ask("L'eau brille au fond. Offrir une piécette et faire un vœu ?", [{"t": "Faire un vœu"}, {"t": "Pas maintenant"}], func(k: int) -> void:
		if k != 0:
			return
		if not Jeu.spend(1):
			_narrate(["Il te faut au moins une piécette. L'eau veut bien attendre."])
			return
		Jeu.state.records["voeu"] = Clock.today()
		Jeu.state.effets["bonne_etoile"] = Time.get_unix_time_from_system() + 600.0
		Son.play("bouchon", -4.0)
		fx.burst("etoile", i.pos + Vector3(0, 0.4, 0), 12)
		news.push("Vœu exaucé", Style.icon("eclat"), [[null, "Bonne étoile pendant 10 minutes : les raretés pointent leur nez."]], Style.SOLEIL))


func _lacks(tool: String, what: String) -> bool:
	## Il manque l'outil : on dit lequel, et ce qu'il faut pour le fabriquer.
	if Jeu.has_tool(tool):
		return false
	Son.play("refus", -8.0)
	var need := Besoins.rows({"mat": Db.recettes[tool].mat})
	var t := Besoins.sentence(need)
	hud.toast("Pour %s, il faut %s. %s" % [what, Db.with_article(tool), "Tu as de quoi la fabriquer à l'établi !" if t == "" else t + " pour la fabriquer."], Db.icon(tool))
	return true


func _use_tool(tool: String, hit: Callable, what := []) -> void:
	## Un coup d'outil : geste, bruit et résultat au bon moment.
	_busy = true
	player.locked = true
	if not what.is_empty() and await share.claim(what[0], what[1]) < 0:
		_free()
		return
	player.avatar.hold_tool(tool)
	player.avatar.play_action("hack" if player.avatar.has_anim("hack") else "shake")
	await _wait(0.34)
	var msg: String = hit.call()
	await _wait(0.34)
	player.avatar.hold_tool("")
	if msg != "":
		hud.toast(msg, Style.icon(tool))
	else:
		Jeu.wear(tool)
	_free()


func _tool_worn(tool: String, left: int) -> void:
	## Un outil classique fatigue, puis casse. On le dit à temps : jamais de surprise.
	var n: String = Db.items[tool].nom.to_lower()
	var her: bool = Db.items[tool].genre == "f"
	if left == 0:
		Son.play("eboulis", -6.0, 1.5)
		Settings.vibrate(60)
		player.avatar.set_expression("surpris", 1.8)
		news.push(("Ta %s est cassée" if her else "Ton %s est cassé") % n, Db.icon(tool), [[Style.icon("marteau"), "L'établi sait en refaire une" if her else "L'établi sait en refaire un"], [Db.icon("or"), "En or, elle ne s'userait jamais" if her else "En or, il ne s'userait jamais"]], Style.CORAIL)
	elif left in [10, 3]:
		hud.toast(("Ta %s s'use : encore %d fois" if her else "Ton %s s'use : encore %d fois") % [n, left], Db.icon(tool))


func _rummage(i: Interactable) -> void:
	_busy = true
	player.locked = true
	if await share.claim("buissons", i.data.id) < 0:
		_free()
		return
	player.avatar.play_action("pickup")
	await _wait(0.26)
	var msg := pickups.rummage(i, player.global_position)
	await _wait(0.40)
	if msg != "":
		hud.toast(msg, Style.icon("feuille"))
	_free()


const MONTRE := Vector2(3.4, 1.54)   ## recul et hauteur de la caméra quand on montre une trouvaille


func celebrate(id: String, detail: String, first: bool, record := false) -> void:
	## Le joueur montre sa trouvaille à la caméra : nom, fiche, première fois ou record.
	var it: Dictionary = Db.items[id]
	var to := cam.cam.global_position - player.global_position
	var f := cam.open_side(player.global_position, Vector3(to.x, 0, to.z).normalized(), MONTRE.x, MONTRE.y)
	# la trouvaille au milieu de l'image, sous le bandeau qui la nomme : avant, il la cachait
	var up := player.avatar.position.y                     # debout dans son bateau, il est un peu plus haut
	cam.set_shot(player.global_position + f * MONTRE.x + Vector3(0, MONTRE.y + up, 0), player.global_position + Vector3(0, 1.47 + up, 0), 38.0)
	cam.stage([player.global_position], [player])
	player.face_toward(player.global_position + f)
	player.avatar.hold_tool("")
	player.avatar.play_loop("idle", 0.15)
	player.avatar.play_action("show")
	player.avatar.set_expression("rieur", 3.0)
	var mi := Modeles.show(id, null if it.type == "meuble" else world.objet_mat)      # un meuble garde ses couleurs
	var bb := mi.mesh.get_aabb()
	var s := clampf((0.80 if not it.has("geant") else 1.55) / maxf(bb.size.length(), 0.01), 0.22 if it.type == "meuble" else 0.8, 4.2)      # un grand meuble se montre en modèle réduit
	var hold := Node3D.new()
	hold.add_child(mi)
	mi.position = -bb.get_center() * s
	mi.scale = Vector3.ONE * s
	player.add_child(hold)
	hold.position = Vector3(0.0, 1.46 + up, 0.10)
	hold.scale = Vector3.ONE * 0.1
	create_tween().tween_property(hold, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(hold, "rotation:y", TAU * 0.92, 2.4).from(-0.5)
	Son.play("prise" if not first else "bravo", -3.0)
	fx.burst("etoile", player.global_position + Vector3(0, 1.35, 0), 12 if not first else 22)
	var l := [[null, it.desc]]
	if first:
		l.push_front([Style.icon("etoile"), "Première rencontre !"])
	elif record:
		l.push_front([Style.icon("coupe"), "Ton nouveau record !"])
	news.push(it.nom + ("" if detail == "" else ", " + detail), Db.icon(id), l, Color.WHITE, 2.4)
	await _wait(2.3)
	hold.queue_free()
	cam.clear_shot()


func _toggle_lamp(i: Interactable) -> void:
	var p: Poses = i.data.de
	var id: String = i.data.pose
	Son.play("tic", -4.0)
	p.set_lamp(id, p.store[id].get("off", false))
	refresh_action()


func _pick_up(i: Interactable) -> void:
	if not Jeu.can_add(i.data.id):
		hud.toast("Ton sac est plein : direction la réserve", Style.icon("coffre"))
	_busy = true
	player.locked = true
	var list: String = "fleurs" if i.kind == "fleur" else i.data.get("key", "")
	if list != "" and await share.claim(list, str(i.data.slot)) <= 0:
		_free()
		return
	player.avatar.play_action("pickup")
	await _wait(0.30)
	if i.enabled:
		pickups.take(i)
		Son.play("cueillir" if i.kind == "fleur" else "prendre", -4.0, randf_range(0.96, 1.06))
		Settings.vibrate(15)
	await _wait(0.22)
	_free()


func _shake(i: Interactable) -> void:
	_busy = true
	player.locked = true
	if await share.claim("fruits", i.data.tree) < 0:
		_free()
		return
	player.avatar.play_action("shake")
	await _wait(0.22)
	var msg := pickups.shake(i, player.global_position)
	await _wait(0.55)
	if msg != "":
		hud.toast(msg, Style.icon("arbre"))
	_free()


func _free() -> void:
	_busy = false
	if mode == Mode.JEU:
		player.locked = false


func _sit(i: Interactable) -> void:
	var at: Vector2 = i.data.get("at", Vector2(i.pos.x, i.pos.z))
	if share.seated_at(at):
		hud.toast("La place est prise", Style.icon("assis"))
		return
	_seat = i
	_seat_from = player.pos2()
	player.sit_at(Vector3(at.x, i.data.y, at.y), i.data.face, i.data.get("sol", false))
	Son.play("chute", -14.0, 1.2)


var _seat_from := Vector2.ZERO


func _stand_up() -> void:
	if pair.carried():
		pair.get_down()
		return
	if fun and fun.perch != "":
		fun.step_down()                  # assis dans la Grande Roue ou tout en haut de la tour : on redescend
		return
	var p := player.pos2()
	if _seat:
		var f: Vector2 = _seat.data.face
		p = _seat_from
		for c in [player.pos2() + f * 0.52, player.pos2() - f * 0.5, _seat_from]:
			if not player.walk.blocked(c, 0.18):
				p = c
				break
	_seat = null
	player.stand_up(p)


func _on_emote(n: String) -> void:
	if mode != Mode.JEU or _busy:
		return
	if pair.carried():
		player.avatar.set_expression(EXPR.get(n, "content"), 3.0)      # derrière un ami, on garde les mains sur la poignée
		return
	player.stop_path()
	pending = null
	wheels.step_off()
	if n == "merveille":
		if player.sitting:
			_stand_up()
			await _wait(0.5)
		if player.avatar.wonder():
			Son.play("cristal", -5.0, 1.15)
			fx.burst("etincelle", player.global_position + Vector3(0, 0.8, 0), 16)
			share._spread_gesture(n)
			folk.react("happy")
		return
	player.avatar.set_expression(EXPR.get(n, "content"), 3.0)
	if n == "sit_ground":
		if player.sitting:
			_stand_up()
		else:
			_seat = null
			player.sit_at(player.global_position, player.dir, true)
		return
	if player.sitting:
		_stand_up()
	if n in ["dance", "think"]:
		player.emote_loop = n
		if n == "dance":
			player.avatar.set_expression("rieur", 60.0)
			fx.burst("note", player.global_position + Vector3(0, 1.35, 0), 4)
	else:
		player.avatar.play_action(n)
	if Themes.now() == "carnaval":
		fx.burst("confettis", player.global_position + Vector3(0, 1.7, 0), 26)      # c'est Carnaval : tout le monde en a plein les poches
	if n == "dance":
		Jeu.stat("danses")
		if data.town() and Citadins.party() and not inside and player.pos2().distance_to(Plaisirs.FLOOR_) < 11.0:
			Jeu.stat("fete_ville")
	clouds.gesture_done(n)
	await _wait(0.6)
	var with := folk.react(n)
	if n == "dance":
		events.danced(with)


# --- maison -----------------------------------------------------------------------------------

func _knock(lieu: String) -> void:
	## Porte d'un bâtiment : chaque lieu a ses horaires et son habitant.
	var b := lieu.get_slice(":", 0)
	if Expo.here():
		Son.play("refus", -8.0)
		_narrate(["Pendant le concours, on visite dehors. À travers la vitre, ça a l'air très bien rangé. Ou très bien caché."])
		return
	if b == "grotte" and not Cavernes.reached():
		Son.play("refus", -8.0)
		_narrate(["De grosses pierres bouchent encore le fond. Derrière, ça goutte, ça brille, et ça répète tout ce que tu dis.", "Les pierres bougeront au niveau %d." % int(Db.cles.grotte)])
		return
	if b != "maison":
		var h: Array = Db.batiments[b].get("heures", [0, 24])
		var who := Habitants.keeper(b)
		if who != "" and Habitants.state(who) != "installe":
			Son.play("refus", -8.0)
			_narrate(["%s range encore ses cartons. Repasse dans un petit moment." % Db.habitants[who].nom])
			return
		if not Batiments.open_now(b) and not Jeu.state.get("vitrine", false):
			# fermé, c'est fermé : on ne réveille personne, ni les marchands, ni Aubin à la mairie
			Son.play("refus", -8.0)
			if stalls.at_stall(who):
				_narrate(["C'est encore fermé. Mais %s est là, dehors, à son étal : c'est jour de marché !" % Db.habitants[who].nom])
			elif stalls.closed(b):
				var home_ := "%s : c'est fermé. %s est rentrée à la Maison des marchands." if Db.habitants[who].get("genre", "m") == "f" else "%s : c'est fermé. %s est rentré à la Maison des marchands."
				_narrate([home_ % [Db.batiments[b].nom, Db.habitants[who].nom], "On rouvre à %d h." % Marchands.opens(b)])
			else:
				_narrate(["%s : tout est éteint. On t'attend de %d h à %s." % [Db.batiments[b].nom, int(h[0]), "minuit" if int(h[1]) == 24 else "%d h" % (int(h[1]) % 24)]])
			return
	_go_in(lieu)


func _go_in(lieu: String) -> void:
	## Passe une porte : de l'île vers un bâtiment, ou d'une pièce à l'autre.
	if _busy:
		return
	if lieu == "maison":
		lieu = "maison:salon"
	elif lieu == "cabane":
		lieu = "maison:cabane"
	elif lieu == "grotte":
		lieu = "grotte:" + Cavernes.START
	var from := room.lieu if inside else ""
	_busy = true
	player.locked = true
	hud.set_visible_hud(false)
	Son.play("magie" if "quai_ciel" in [lieu, from] else ("bulle" if "abysses" in [lieu, from] or lieu == "fosse" else "porte"), -4.0, 0.7 if "abysses" in [lieu, from] or lieu == "fosse" else 1.0)
	_aim_voile()
	await voile.close(0.45)
	_enter_room_now(lieu, from)
	await _frames(2)
	await voile.open(0.55)
	_after_door()


func _go_out(back := "") -> void:
	## Sort de la pièce : vers la pièce précédente, ou vers l'île.
	if back != "":
		_go_in(back)
		return
	if _busy:
		return
	_busy = true
	player.locked = true
	hud.set_visible_hud(false)
	Son.play("porte", -4.0)
	_aim_voile()
	await voile.close(0.45)
	var b := room.lieu.get_slice(":", 0) if room.lieu != "maison:cabane" else "cabane"
	var apart := _apart(room.lieu)
	_leave_room_now()
	var at := batiments.threshold(b) if not apart else way_back()
	var face := batiments.facing_of(b) if not apart else (_gate[1] as Vector2)
	player.teleport(at if at != Vector2.INF else START, face)
	cam.yaw = atan2(face.x, face.y) + 0.25
	cam.snap()
	await _frames(2)
	await voile.open(0.55)
	_after_door()


var _gate: Array = []                ## [endroit, direction] d'où l'on est parti vers un lieu à part


static func _apart(lieu: String) -> bool:
	## Un lieu qui n'est pas derrière la porte d'un bâtiment de l'île : on en ressort là d'où l'on est parti.
	return LieuSpecial.is_one(lieu) or lieu == Enigmes.LIEU


func way_back() -> Vector2:
	## Devant le portail que l'on a pris ; s'il a disparu entre-temps, à l'endroit libre le plus proche.
	if _gate.is_empty():
		_gate = [START, Vector2(0, 1)]
	var p: Vector2 = _gate[0]
	if walk.blocked(p, 0.2):
		p = Vector2(walk.nearest_free(p))
	return p if p.x < 9000.0 else START


func _after_door() -> void:
	hud.set_visible_hud(true)
	_free()
	save()


func _aim_voile() -> void:
	var s := get_viewport().get_visible_rect().size
	var p := cam.cam.unproject_position(player.global_position + Vector3(0, 0.6, 0))
	voile.aim(Vector2(clampf(p.x / s.x, 0.1, 0.9), clampf(p.y / s.y, 0.1, 0.9)))


func _make_room(lieu: String) -> void:
	_drop_room()
	if LieuSpecial.is_one(lieu):
		room = LieuSpecial.create(lieu)
	else:
		room = Grotte.new() if Grotte.is_cave(lieu) else Interieur.new()
	add_child(room)
	room.build(lieu, player)
	day.mood = (room as Grotte).mood() if room is Grotte else ((room as LieuSpecial).mood() if room is LieuSpecial else {})


func _drop_room() -> void:
	if room:
		for s in systems:
			s.room_left()
		room.queue_free()
		room = null
		day.mood = {}


func _enter_room_now(lieu: String, from := "") -> void:
	if lieu.begins_with("maison:") and not Plans.has_piece(lieu.get_slice(":", 1)):
		lieu = "maison:salon"
	if lieu == "maison:cabane":
		Plans.open_piece("cabane")
	var was := inside
	wheels.step_off()
	if _apart(lieu) and not was:
		_gate = [player.pos2(), -player.dir]       # d'un lieu à part, on revient exactement d'où l'on est parti
	inside = true
	world.visible = false
	if not share.company():
		world.process_mode = Node.PROCESS_MODE_DISABLED      # avec des amis dehors, l'île continue de vivre
	_make_room(lieu)
	day.indoor = true
	player.walk = room.walk
	var a := room.arrival(from)
	player.teleport(a[0], a[1])
	cam.enter_room(Interieur.ORIGIN, Vector2(room.rx, room.rz), was)
	if room is LieuSpecial:
		(room as LieuSpecial).frame(cam)
	cam.snap()
	cam.step_in()
	room.apply(day.night, day.sky_color)
	refresh_action()
	pending = null
	_hide_marker()
	_update_ambience(false)
	for s in systems:
		s.room_ready(room)


func _leave_room_now() -> void:
	if inside:
		cam.leave_room()
	inside = false
	world.visible = true
	world.process_mode = Node.PROCESS_MODE_INHERIT
	_drop_room()
	day.indoor = false
	player.walk = walk
	refresh_action()
	pending = null
	_hide_marker()


func _bed_menu(i: Interactable) -> void:
	## L'heure est celle de la vraie vie : dormir ne l'avance pas. Mais l'île profite du silence pour se renouveler tout de suite.
	var together := share.company() or share.role == "ami" and Jeu.guest()
	_ask("Le lit est tout chaud, comme s'il t'attendait. Si tu dors un peu, l'île se renouvelle tout de suite. Sinon, ce sera dans %s." % Clock.after(), [{"t": "Dormir un peu"}, {"t": "Pas maintenant"}], func(k: int) -> void:
		if k != 0:
			return
		if not together:
			_sleep(i)
		elif not await share.orders.ask("dodo", []):
			hud.toast("Pas moyen de dormir pour l'instant", Style.icon("lune")))


func _sleep(i: Interactable) -> void:
	_busy = true
	mode = Mode.CINEMATIQUE
	player.locked = true
	Clock.running = false
	hud.set_visible_hud(false)
	var bed := Vector3(i.data.at.x, 0, i.data.at.y)
	player.lie_at(bed + Vector3(0, i.data.lit, 0), i.data.yaw)
	player.avatar.set_expression("dort")
	var eye: Array = i.data.vue            # sous un lit du haut, on regarde de plus bas
	room.poses.whole = true
	cam.set_shot(bed + Vector3(eye[0], eye[1], eye[2]), bed + Vector3(0, 0.55, -0.1), 36.0)
	Son.play("dodo", -3.0)
	Son.music("", 1.5)
	await _wait(2.2)
	voile.aim(Vector2(0.5, 0.5))
	await voile.close(0.9)
	Clock.rest()
	Ventre.night()
	if not Jeu.away():
		Ouvrages.rest()
	day.apply(Clock.hour)
	if room:
		room.apply(day.night, day.sky_color)
	folk.place_all()
	meteo.refresh()
	save()
	await voile.say("Il est %s. %s" % [Clock.label(), {"aube": "Le soleil s'étire, et l'île s'est regarnie.", "matin": "L'île s'est regarnie pendant ta sieste.", "apres_midi": "L'île s'est regarnie pendant ta sieste.",
		"soir": "Les lampions s'allument, et l'île s'est regarnie.", "nuit": "Les étoiles veillent, et l'île s'est regarnie."}[Clock.moment()]], 1.8)
	await voile.open(0.9)
	if room == null:                       # chez un ami, la liaison s'est coupée pendant la nuit : on est déjà rentré chez soi
		cam.clear_shot()
		if player.sitting:
			player.stand_up(player.pos2())
		_busy = false
		return
	player.avatar.set_expression("content", 3.0)
	player.stand_up(i.stand if not room.walk.blocked(i.stand, 0.16) else room.open_spot())
	player.face_toward(Interieur.ORIGIN + Vector3(0.3, 0, 1.6))
	cam.clear_shot()
	room.poses.whole = false
	_busy = false
	_start_controls()


func _open_dressing(_i: Interactable, hair := false) -> void:
	mode = Mode.MENU
	player.locked = true
	hud.set_visible_hud(false)
	Son.play("ui_ouvrir", -6.0)
	var before: Dictionary = Jeu.state.look.duplicate(true)
	player.teleport(room.open_spot(), Vector2(0.10, 1))
	_creator = Createur.new(before, false)
	_creator.salon = hair
	_creator.ready.connect(func() -> void: _creator_shot.call_deferred(hair))
	_wire_creator()
	_creator.done.connect(func(l: Dictionary) -> void:
		l.erase("name")
		if hair and l != before and not Jeu.spend(Createur.PRIX_COUPE):
			hud.toast("Il te manque des piécettes pour cette coupe", Style.icon("songe"))
			Son.play("refus", -6.0)
			player.avatar.apply_look(before)
			_close_creator()
			return
		if l != before:
			Jeu.stat("tenues" if not hair else "coupes")
		Jeu.set_look(l)
		save()
		player.avatar.play_action("happy")
		player.avatar.set_expression("rieur", 2.0)
		_close_creator())
	_creator.cancelled.connect(func() -> void:
		player.avatar.apply_look(before)
		_close_creator())
	layer.add_child(_creator)
	panel = _creator


func _close_creator() -> void:
	_creator = null
	panel = null
	cam.clear_shot()
	_start_controls()


# --- fenêtres ---------------------------------------------------------------------------------

func _open_panel(p: Panneau) -> void:
	mode = Mode.MENU
	player.locked = true
	player.stop_path()
	Clock.running = false
	hud.set_visible_hud(false)
	panel = p
	p.closed.connect(func() -> void:
		if panel == p:
			panel = null
			_start_controls())
	layer.add_child(p)


func _open_bag(tab := "sac") -> void:
	if mode != Mode.JEU or _busy:
		return
	var p := SacPanel.new(false)
	p.ball = golden
	p.tab = tab
	p.eaten.connect(meals.swallow)
	_open_panel(p)


func _open_map(mark := []) -> void:
	## mark : [nom, position, icône] d'un endroit à montrer.
	if mode != Mode.JEU or _busy:
		return
	if inside and room is Grotte and mark.is_empty():
		caves.open_plan()                # sous terre, c'est le plan de la grotte qui sert
		return
	var p := CartePanel.new()
	var L := data.layout
	if data.town():
		p.show_town()
		for id: String in Jeu.monde.batiments:
			var o: Dictionary = Jeu.monde.batiments[id]
			if Db.batiments.has(o.b):
				p.places.append([Db.batiments[o.b].nom, Vector2(o.x, o.z), Db.batiments[o.b].get("icone", "maison")])
		p.places.push_front(["La récré : cache-cache et jeux", Recre.KIOSQUE, "jeu"])
		p.places.append(["La tournée du courrier", Metiers.CHARIOT, "lettre"])
		p.places.append(["Le paquebot", Vector2(0.0, 47.5), "paquebot"])
		p.mark = mark
		p.player_pos = player.pos2() if not inside else batiments.threshold(room.lieu.get_slice(":", 0))
		p.player_dir = player.dir
		p.friends = share.on_map() + folk.on_map()
		_open_panel(p)
		return
	if Nuages.here():
		p.show_sky()
		p.places = clouds.on_map()
		p.player_pos = player.pos2() if not inside else batiments.threshold(room.lieu.get_slice(":", 0))
		p.player_dir = player.dir
		p.friends = folk.on_map() + share.on_map()
		p.mark = mark
		_open_panel(p)
		return
	if data.id() != "":
		p.show_dream(data.id())
		p.places = [["Ponton", Vector2(L.ponton.x, float(L.ponton.z) + 4.0), "ancre"], ["Pierre du Rêveur", Vector2(L.stele[0], L.stele[1]), "livre"]]
		if Cimes.is_one(data.id()):
			p.places += cimes.on_map()
			p.friends = folk.on_map() + share.on_map()
		p.mark = mark
		p.player_pos = player.pos2()
		p.player_dir = player.dir
		_open_panel(p)
		return
	p.changes = terrain.map_image()
	p.places = [["Pierre d'aube", Places.at("pierre"), "etoile"]]
	for id in Jeu.monde.batiments:
		var o: Dictionary = Jeu.monde.batiments[id]
		if o.b == Cargo.QUAI:
			continue                     # il dit lui-même si son bateau est là
		var of: String = Db.batiments[o.b].nom
		if o.b == "maison":
			of = "Ma maison" if not Jeu.guest() else "Maison %s" % Style.de(share.host_name)
		elif o.b == Garage.LIEU:
			of = "Mon garage" if not Garage.visiting() else "Garage %s" % Style.de(share.host_name)
		p.places.append([of, Vector2(o.x, o.z), BAT_ICONS.get(o.b, "maison")])
	p.player_pos = player.pos2() if not inside else (abyss.above() if abyss.below() else batiments.threshold(room.lieu.get_slice(":", 0)))
	p.player_dir = player.dir
	var desk := Quetes.bench(self)
	if desk != Vector2.INF:
		p.places.append(["Établi", desk, "marteau"])
	for x: Array in [["Événements", Affiche.spot_of("panneau_fetes"), "calendrier"], ["Circuit Étincelle", Affiche.spot_of("portail_rollers"), "circuit"]]:
		if x[1] != Vector2.INF:
			p.places.append(x)
	p.places.append_array(welcome.on_map() + cargo.on_map() + flight.on_map())
	if midnight.shining():
		p.places.append(midnight.mark())
	p.mark = mark
	p.friends = share.on_map() + folk.on_map()
	if sea.known():
		p.sea = sea.on_map()
		for x: Array in p.places:
			if x[2] == "maison":
				p.sea.push_front(x)          # de là-haut, on ne repère plus que sa maison
		p.show_sea(sea.aboard() or sea.at_sea() or abyss.below() or sea.islet() != "" or not mark.is_empty() and not p.box.has_point(mark[1]))
	_open_panel(p)


func _open_book() -> void:
	## Le carnet, puis la page choisie.
	if mode != Mode.JEU or _busy:
		return
	var p := CarnetPanel.new()
	p.badges = goals.news_count()
	p.go.connect(open_page)
	_open_panel(p)


func open_page(what: String) -> void:
	## Une page du carnet. La page de garde se referme en même temps que celle-ci s'ouvre.
	var p: Panneau
	match what:
		"quetes":
			open_quests()
		"potager":
			open_garden()
		"animaux":
			open_animals()
		"dessins":
			open_drawings()
		"succes":
			p = SuccesPanel.new()
		"collections":
			p = CollectionsPanel.new()
		"recettes":
			p = EtabliPanel.new("livre")
		"habitants":
			p = HabitantsPanel.new()
		"profil":
			p = ProfilPanel.new()
		"evenements", "amis", "photo":
			# dans le téléphone, dès qu'on l'a
			panel = null
			_start_controls()
			phone.go_to(what)
	if p:
		goals.seen(what)
		_open_panel(p)


func open_quests(tab := "faire", which := "") -> void:
	## La page des quêtes : depuis le rappel à l'écran, le carnet ou un chantier.
	if mode == Mode.MENU and panel != null:
		panel = null                     # le carnet se referme en même temps
	elif mode != Mode.JEU or _busy:
		return
	if Jeu.creative():
		hud.toast("Pas de quête ici : construis tout ce que tu veux", Style.icon("maison"))
		return
	var p := QuetesPanel.new(tab, which)
	p.main_ = self
	p.show_place.connect(func(at: Vector2, name_: String) -> void: _open_map([name_, at, "quete"]))
	_open_panel(p)


func open_garden(which := "") -> void:
	## Le carnet du potager : depuis un plant qui pousse, ou depuis le carnet.
	if panel is PotagerPanel:
		return
	if mode == Mode.MENU and panel != null:
		panel = null
	elif mode != Mode.JEU or _busy:
		return
	var p := PotagerPanel.new(which)
	p.main_ = self
	p.show_place.connect(func(at: Vector2, name_: String) -> void: _open_map([name_, at, "graine"]))
	_open_panel(p)


func open_animals(tab := "compagnons", which := "") -> void:
	## Compagnons et bêtes de la ferme : depuis le carnet, ou depuis un bâtiment.
	if mode == Mode.MENU and panel != null:
		panel = null
	elif mode != Mode.JEU or _busy:
		return
	var p := AnimauxPanel.new(tab, which)
	p.main_ = self
	p.ask_edit.connect(func(k: int) -> void:
		panel = null
		p.close()
		pets.edit(k))
	p.ask_dress.connect(func(k: int) -> void:
		panel = null
		p.close()
		_start_controls()
		pets.wardrobe(k))
	p.ask_newcomer.connect(func(id: String) -> void:
		panel = null
		p.close()
		_start_controls()
		open_newcomer(id))
	_open_panel(p)


func open_newcomer(id: String) -> void:
	## Une bête de plus à la ferme : sa robe et son nom.
	var why := Ferme.why_not(id)
	if why != "":
		Son.play("refus", -8.0)
		hud.toast(why, Style.icon("patte"))
		return
	Son.play("ui_ouvrir", -6.0)
	var p := BetePanel.new(id)
	p.adopted.connect(func() -> void:
		farm.refresh_all()
		share.hurry()
		save()
		_refresh_goal())
	_open_panel(p)


func _open_settings(tab := 0) -> void:
	if mode == Mode.TITRE:
		var t := ReglagesPanel.new(false)
		t.first = tab
		t.erase_all.connect(func() -> void:
			Jeu.erase()
			t.close()
			_back_to_title())
		t.restored.connect(func() -> void:
			t.close()
			await _back_to_title(true)
			hud.toast("Ta partie est revenue", Style.icon("ile")))
		layer.add_child(t)
		return
	if mode != Mode.JEU or _busy:
		return
	var p := ReglagesPanel.new(true)
	p.first = tab
	p.company = share.company
	p.quit_to_title.connect(func() -> void:
		save()
		_back_to_title())
	p.erase_all.connect(func() -> void:
		Jeu.erase()
		_back_to_title())
	p.body_chosen.connect(switch_body)
	_open_panel(p)


func switch_body(c: String) -> void:
	## Homme ou femme, quand on veut : chacun retrouve la coiffure et la tenue où on l'avait laissé.
	var l: Dictionary = Jeu.state.look.duplicate(true)
	var kept: Dictionary = Jeu.state.get("allures", {}).duplicate(true)
	Createur.change(l, c, kept)
	Jeu.state["allures"] = kept
	Jeu.set_look(l)
	player.avatar.play_action("happy")
	player.avatar.set_expression("content", 2.5)
	save()


func _open_friends(page := "") -> void:
	## Multijoueur local : depuis le titre ou depuis le jeu.
	if Vitrine.here():
		hud.toast("Cette île n'est que pour toi", Style.icon("ile"))
		return
	if not Settings.get_v("multi"):
		var no := Question.new("Multijoueur local", "Il est fermé pour l'instant. Il se rouvre dans Réglages, Famille.", "Réglages", "Fermer")
		no.answered.connect(func(ok: bool) -> void:
			if ok:
				_open_settings.call_deferred())
		if mode == Mode.TITRE:
			layer.add_child(no)
		elif mode == Mode.JEU and not _busy:
			_open_panel(no)
		return
	if Jeu.in_town():
		if mode == Mode.JEU and not _busy:
			_open_panel(JoueursPanel.new(share))
		return
	if share.role == "" and not share.trip.here().is_empty():
		_open_chat()                     # en voyage, on se parle ; la partie, elle, se règle depuis l'île
		return
	if mode == Mode.TITRE:
		var t := AmisPanel.new(share, page)
		layer.add_child(t)
		return
	if mode == Mode.JEU and not _busy:
		_open_panel(AmisPanel.new(share, page))


func _open_chat() -> void:
	if mode == Mode.JEU and not _busy and (share.role != "" or not share.trip.here().is_empty()):
		_open_panel(PhrasesPanel.new(share))


func close_windows() -> void:
	## Referme tout ce qui est ouvert, sans rien valider : une île arrive, ou s'en va.
	for c in layer.get_children():
		if c is Panneau or c is Titre or c is Createur:
			c.queue_free()
	panel = null
	_creator = null
	photo.close()
	if chantier.active:
		chantier.close()
	if box.is_open():
		_narration.clear()
		_narration_done = Callable()
		if talk_with:
			talk_with.end_talk()
			talk_with = null
		box.close()
	cam.clear_shot(true)


func _back_to_title(rebuild := false) -> void:
	voile.aim(Vector2(0.5, 0.5))
	await voile.close()
	share.close()
	for c in layer.get_children():
		if c is Panneau or c is Titre or c is Createur:
			c.queue_free()
	panel = null
	if player.sitting:
		player.stand_up()
	if inside:
		_leave_room_now()
	mode = Mode.CHARGEMENT               # l'île se remonte derrière le voile : rien ne doit vivre, ni se gagner, pendant ce temps
	# d'abord la bonne partie, ensuite son île : elle ne se monte qu'une fois, même en revenant de chez un ami
	var far := Jeu.away()
	var other := Jeu.slot != ""
	Jeu.visite = {}
	if far:
		Clock.town = false
	if other:
		_clear_island()                  # tant que c'est encore sa partie à elle : rien ne passe de l'une à l'autre
		Jeu.use_slot("")
	else:
		Jeu.has_save = Jeu.load_game()
	if far:
		await travel.show_island("")
	elif other or rebuild or not Jeu.has_save:
		# autre partie, ou partie effacée, ou remplacée : le titre montre l'île d'aujourd'hui, pas celle d'avant
		await load_island()
	_show_title()


# --- dialogues --------------------------------------------------------------------------------

func _talk(v: Villager) -> void:
	mode = Mode.DIALOGUE
	pending = null
	_hide_marker()
	player.locked = true
	player.stop_path()
	Clock.running = false
	hud.set_visible_hud(false)
	if player.sitting:
		_stand_up()
	if v.is_sleeping():
		var lines: Array = Db.dialogues[v.id].dort
		_narrate([lines[randi() % lines.size()]])
		return
	if is_instance_valid(v.partner):
		_narrate(["%s est en pleine conversation. Chacun son tour !" % v.fiche.nom])
		return
	talk_with = v
	Jeu.stat("talks")
	player.face_toward(v.global_position)
	v.begin_talk()
	_talk_shot()
	await _wait(0.35)
	_open_box()
	dlg.at_desk = v == aubin and inside and room.lieu == "mairie"
	dlg.start(v.id)
	if not dlg.over and not _hold_dialogue:
		_show_node()


func _open_box() -> void:
	box.open(talk_with.fiche.nom, Color(talk_with.fiche.get("couleur", "#f08a5b")), Jeu.hearts(talk_with.id))


func _talk_shot() -> void:
	## Plan à deux : par-dessus l'épaule, du côté le plus dégagé.
	var a := player.global_position
	var b := talk_with.global_position
	if inside:
		# chez l'habitant, la pièce est ouverte vers l'avant : on se place de biais, un peu au-dessus du comptoir
		var m := (a + b) * 0.5
		var s := 1.0 if a.x - Interieur.ORIGIN.x < 0.0 else -1.0
		cam.set_shot(m + Vector3(1.35 * s, 1.42, 2.75), m + Vector3(0.0, 0.70, -0.1), 36.0)
		cam.stage([a, b], [player, talk_with])
		return
	var mid := (a + b) * 0.5
	var ax := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var side := Vector3(-ax.z, 0, ax.x)
	var cam_side := signf(side.dot(cam.cam.global_position - mid))
	if cam_side == 0.0:
		cam_side = 1.0
	# plusieurs cadrages possibles : on garde celui que rien ne cache
	var best := Vector3.ZERO
	var cost := 1e9
	var rank := 0.0
	var others := _crowd().filter(func(w: Node3D) -> bool: return w != talk_with and w.visible and w.global_position.distance_squared_to(mid) < 30.0)
	for back in [1.15, 0.1, 2.1]:
		for s in [cam_side, -cam_side]:
			for d in [2.75, 2.1]:
				var p: Vector3 = mid + side * s * d - ax * back
				p.y = maxf(maxf(a.y, b.y) + 1.12, walk.height(p.x, p.z) + 0.5)
				var c := rank + 10.0 * (_hidden(p, a) + _hidden(p, b))
				for w: Node3D in others:
					c += 4.0 if CameraRig.blocks(w.global_position, p, [a, b]) else 0.0
				rank += 0.1
				if c < cost:
					cost = c
					best = p
	cam.set_shot(best, mid + Vector3(0, 0.50, 0) + ax * 0.12, 36.0)
	cam.stage([a, b], [player, talk_with])


func _crowd() -> Array:
	## Habitants et amis affichés : ceux qui passent devant la caméra d'un dialogue s'effacent.
	var l := folk.all.values()
	for f: Dictionary in share.friends.values():
		if is_instance_valid(f.get("noeud")):
			l.append(f.noeud)
	return l


func _hidden(from: Vector3, to: Vector3) -> int:
	## Nombre d'obstacles rencontrés entre la caméra et un personnage.
	var n := 0
	for k in 9:
		var q := from.lerp(to + Vector3(0, 0.8, 0), k * 0.1)
		if walk.blocked(Vector2(q.x, q.z), 0.26) or q.y < walk.height(q.x, q.z) + 0.12:
			n += 1
	return n


func _show_node() -> void:
	var t := dlg.text()
	box.say(t, dlg.choices())
	var r := talk_with.rig
	r.set_expression(dlg.node.get("expr", "neutre"))
	var a: String = dlg.node.get("anim", "")
	if a.ends_with("-loop"):
		r.play_loop(a.trim_suffix("-loop"), 0.25)
	else:
		if not talk_with._is_seated():
			r.play_loop("idle" if a != "" else "talk", 0.25)
		if a != "" and not talk_with._is_seated():
			r.play_action(a)
	r.set_talking(true)
	Son.babble(talk_with.fiche.voix, clampi(int(t.length() / 3.4), 3, 26))


func _on_advanced(choice: int) -> void:
	if not _narration.is_empty() or _narration_done.is_valid():
		_narration_next(choice)
		return
	if talk_with == null:
		return
	_hold_dialogue = false
	dlg.next(choice)
	if not dlg.over and not _hold_dialogue:
		_show_node()


func _menu_choices(who: String) -> Array:
	## Choix ajoutés au menu d'un habitant : service à rendre, boutique…
	var out := []
	for s in systems:
		if not Jeu.guest() or Jeu.partner() or s in [trade, wheels, quests, museum]:      # chez un ami, les magasins, les services et le musée sont ouverts
			out.append_array(s.menu(who))
	return out


func _on_dialogue_action(n: String) -> void:
	for s in systems:
		if s.dialogue(n):
			return
	if n == "papote":
		dlg.start_papote()
	elif n == "cadeau":
		_hold_dialogue = true
		box.close()
		_choose_gift()
	elif n.begins_with("tenue:"):
		var it := Db.wardrobe_item(n.trim_prefix("tenue:"))
		Son.play("quete", -3.0)
		hud.set_visible_hud(false)
		_gift_banner("Nouvelle tenue : %s" % it.name, load("res://assets/icons/tenue/%s.png" % it.id))


func dialogue_panel(p: Panneau, after: String) -> void:
	## Ouvre une fenêtre au milieu d'un dialogue, puis reprend la parole.
	_hold_dialogue = true
	box.close()
	Son.play("ui_ouvrir", -6.0)
	p.closed.connect(func() -> void:
		panel = null
		if talk_with == null:
			return
		if p.get_meta("part", false):
			dlg._finish()                # on part jouer ou voyager : la conversation s'arrête là
			return
		_open_box()
		if p.has_meta("suite"):
			(p.get_meta("suite") as Callable).call()      # la suite dépend de ce qui vient de se passer dans la fenêtre
		else:
			dlg.say_once(after, "content", "nod")
		_show_node())
	panel = p
	layer.add_child(p)


func _choose_gift() -> void:
	var p := SacPanel.new(true)
	var picked := [""]
	p.chosen.connect(func(id: String) -> void: picked[0] = id)
	p.closed.connect(func() -> void:
		panel = null
		if picked[0] == "":
			_open_box()
			dlg.say_once("Ah, tu as changé d'avis ? Ce n'est rien. Ta visite me suffit.", "content", "nod")
			_show_node()
		else:
			_give(picked[0]))
	panel = p
	layer.add_child(p)


func _give(id: String) -> void:
	player.avatar.play_action("give")
	var tex: Texture2D = Db.icon(id)
	await _wait(0.55)
	Son.play("cadeau", -3.0)
	_float_icon(tex, (player.global_position + talk_with.global_position) * 0.5 + Vector3(0, 0.75, 0))
	await _wait(0.55)
	var g := dlg.give(id)
	# les goûts découverts s'inscrivent dans le carnet
	Jeu.state.habitants.get_or_add(talk_with.id, {}).get_or_add("gouts", {})[id] = g
	if g == "adore":
		fx.burst("coeur", talk_with.global_position + Vector3(0, 1.25, 0), 14)
	elif g == "aime":
		fx.burst("coeur", talk_with.global_position + Vector3(0, 1.25, 0), 6)
	_open_box()
	_show_node()


func _float_icon(tex: Texture2D, at: Vector3) -> void:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = 0.0028
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.position = at
	add_child(s)
	s.scale = Vector3.ONE * 0.2
	var t := s.create_tween()
	t.tween_property(s, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(s, "position", at + Vector3(0, 0.25, 0), 0.6)
	t.tween_property(s, "modulate:a", 0.0, 0.3)
	t.tween_callback(s.queue_free)


func _gift_banner(text: String, tex: Texture2D) -> void:
	## Récompense ou amitié : les bandeaux passent l'un après l'autre, même pendant un dialogue.
	news.push(text, tex, [], Color.WHITE, 3.0)


func _on_dialogue_ended() -> void:
	if talk_with == null:
		return
	var v := talk_with
	talk_with = null
	_hold_dialogue = false
	box.close()
	Son.hush()
	v.end_talk()
	cam.clear_shot()
	_refresh_goal()
	save()
	_start_controls()


func _narrate(lines: Array, done := Callable(), who := "", col := Style.LAVANDE) -> void:
	## Texte sans interlocuteur (pancarte animée, longue-vue, pensées), ou dit par quelqu'un que l'on nomme.
	mode = Mode.DIALOGUE
	player.locked = true
	player.stop_path()
	Clock.running = false
	hud.set_visible_hud(false)
	_narration = lines.duplicate()
	_narration_done = done if done.is_valid() else func(_k: int) -> void: pass
	box.open(who, col)
	box.say(_narration.pop_front())


func _ask(text: String, options: Array, done: Callable) -> void:
	_narrate([text], done)
	box.say(text, options)


func _narration_next(choice: int) -> void:
	if not _narration.is_empty():
		box.say(_narration.pop_front())
		return
	var f := _narration_done
	_narration_done = Callable()
	box.close()
	cam.clear_shot()
	_start_controls()
	f.call(choice)


func _telescope(i: Interactable) -> void:
	var is_night := Clock.is_between(20.6, 5.4)
	var lines: Array = Db.dialogues.telescope["nuit" if is_night else "jour"]
	var from := i.pos + Vector3(0.0, 1.05, 0.0)
	# vers l'horizon le plus dégagé ; dans une pièce, par le côté ouvert
	var f := Vector3(0, 0, 1) if inside else cam.far_side(from, Vector3(1.0, 0.0, 0.10).normalized())
	from += f * 0.2
	# au milieu du village, on lève la longue-vue par-dessus les toits
	var up := 0.05 if cam.far > 45.0 or inside else clampf(4.6 / maxf(cam.far, 1.0), 0.05, 0.75)
	if is_night or inside:
		cam.set_shot(from, from + f + Vector3(0, maxf(0.62, up + 0.2), 0), 40.0)
	else:
		cam.set_shot(from, from + f + Vector3(0, up, 0), 22.0)
	player.avatar.play_loop("lookout")
	_narrate([lines[randi() % lines.size()]])


# --- quête de la Pierre d'aube --------------------------------------------------------------------

func _touch_stone(i: Interactable) -> void:
	if Jeu.guest() and not Jeu.partner():
		fx.burst("etoile", i.pos + Vector3(0, 1.5, 0), 8)
		_narrate(["C'est la Pierre d'aube %s. Elle est tiède, comme une joue." % Style.de(share.host_name)])
		return
	match Jeu.quest("pierre"):
		"toucher":
			_wake_stone(i)
		"reveillee", "finie":
			fx.burst("etoile", i.pos + Vector3(0, 1.5, 0), 10)
			Son.play("magie", -12.0, 1.25)
			_narrate(["L'étoile ronronne sous ta main. Elle est bien réveillée."])
		_:
			_narrate([Db.dialogues.pierre_dort])


func _wake_stone(i: Interactable) -> void:
	mode = Mode.CINEMATIQUE
	_busy = true
	player.locked = true
	Clock.running = false
	hud.set_visible_hud(false)
	var p := i.pos
	var d := (player.global_position - p)
	d.y = 0.0
	d = d.normalized()
	var side := Vector3(-d.z, 0, d.x)
	cam.set_shot(p + d * 4.4 + side * 1.7 + Vector3(0, 1.9, 0), p + Vector3(0, 1.05, 0), 42.0)
	player.avatar.play_action("give")
	await _wait(0.8)
	Son.play("magie", 0.0)
	Settings.vibrate(60)
	places.set_stone_awake(true)
	var m := places.stone_mat
	create_tween().tween_method(func(k: float) -> void:
		m.set_shader_parameter("lueur_jour", k * 0.75)
		m.set_shader_parameter("lueur_force", 0.35 + k * 0.85), 0.0, 1.0, 1.4)
	for k in 7:
		fx.burst("etoile", p + Vector3(randf_range(-0.6, 0.6), 0.8 + k * 0.32, randf_range(-0.6, 0.6)), 12)
		if k == 3:
			player.avatar.set_expression("surpris", 1.6)
			player.avatar.play_action("surprise")
		await _wait(0.27)
	cam.set_shot(p + d * 6.8 + side * 2.6 + Vector3(0, 1.1, 0), p + Vector3(0, 2.3, 0), 50.0)
	for k in 5:
		fx.burst("etoile", p + Vector3(0, 2.6 + k * 0.7, 0), 16)
		await _wait(0.2)
	create_tween().tween_method(func(k: float) -> void: m.set_shader_parameter("lueur_force", k), 1.2, 0.85, 1.2)
	player.avatar.set_expression("rieur", 3.0)
	player.avatar.play_action("happy")
	await _wait(1.0)
	Jeu.set_quest("pierre", "reveillee")
	Son.play("quete", -3.0)
	save()
	_busy = false
	_narrate(["L'étoile de pierre ouvre un œil doré.", "Sa lumière file au-dessus de la mer, très loin, comme une invitation."], func(_k: int) -> void:
		hud.hint("Va vite raconter ça à Aubin !", 5.0))


func _refresh_goal() -> void:
	## Le rappel à l'écran : l'étape en cours, et ce qu'il manque pour la suivante.
	if hud == null:
		return
	if city and data.town():
		# un petit boulot en cours, sinon la quête qui se joue ici, sinon celle qui attend sur l'île
		var q := Quetes.in_town_one()
		if fun.job_text() != "":
			hud.set_goal({"t": fun.job_text()}, false)
		elif q != "":
			hud.set_goal(Quetes.goal(q))
		elif Quetes.away_goal().t != "" and not Citadins.party():
			hud.set_goal(Quetes.away_goal())
		else:
			hud.set_goal({"t": city.goal_text()}, false)
	elif travel and data.id() == Nuages.ID and Nuages.quest_here() != "":
		hud.set_goal(Quetes.goal(Nuages.quest_here()))
	elif travel and data.id() != "":
		var said := travel.goal_text()
		if Cimes.quest_here() != "":
			hud.set_goal(Quetes.goal(Cimes.quest_here()))
		elif said != "" or Jeu.guest():
			hud.set_goal({"t": said}, false)
		else:
			hud.set_goal(Quetes.away_goal())
	elif Jeu.creative():
		hud.set_goal({"t": "Île créative"}, false)
	elif Jeu.guest() and Jeu.right() < Protocole.Droit.RAMASSER:
		hud.set_goal({"t": "Chez %s" % share.host_name}, false)
	elif events and events.goal_text() != "":
		hud.set_goal({"t": events.goal_text()})
	else:
		hud.set_goal(Quetes.goal())


# --- événements ---------------------------------------------------------------------------------

func _on_item_added(id: String, n: int) -> void:
	hud.toast(("%s" % Db.item_name(id)) + (" ×%d" % n if n > 1 else ""), Db.icon(id))
	_refresh_goal()


func _on_friendship(who: String, pts: int, gained: int) -> void:
	if gained <= 0 or not Db.habitants.has(who):
		return
	var h := pts / 20
	if talk_with:
		fx.burst("coeur", talk_with.global_position + Vector3(0, 1.3, 0), 4 + gained)
	Son.play("coeur", -6.0)
	if h > (pts - gained) / 20:
		_gift_banner("%s et toi : %d cœur%s" % [Db.habitants[who].nom, h, "s" if h > 1 else ""], Style.icon("coeur"))


func _on_renewed(_tour: int, quiet: bool) -> void:
	## L'île se renouvelle : toutes les demi-heures, et chaque fois que l'on dort (voir Clock).
	if Jeu.away():
		travel.late += 1                 # l'île de la maison attend le retour du joueur
		if not quiet:
			clouds.regrow()
		return
	if quiet:
		garden.renew(true)               # un tour rattrapé : seules les plantes et les bêtes ont besoin de le vivre
		farm.renew(true)
		return
	pickups.renew()
	for id in batiments.renew():
		walk.rebuild_area(Vector2(batiments.nodes[id].at.x, batiments.nodes[id].at.z), 6.0)
		hud.toast("%s : les travaux sont finis !" % Db.batiments[batiments.nodes[id].b].nom, Style.icon("marteau"))
	for s in systems:
		s.renew()
	if mode == Mode.JEU and not inside:
		hud.toast("L'île s'est regarnie", Style.icon("feuille"))


func catch_up() -> void:
	## De retour chez soi : l'île vit d'un coup les tours passés pendant l'absence.
	var n: int = travel.late
	travel.late = 0
	for k in n:
		_on_renewed(Clock.tour, k < n - 1)


func _on_dated(_n: int) -> void:
	## Un vrai jour commence, à 5 h : vitrines, idées du jour, fêtes, tenues de saison.
	for s in systems:
		s.new_date()
	if mode == Mode.JEU and not inside and Clock.is_between(5.0, 6.0):
		hud.toast("Un nouveau jour se lève sur l'île", Style.icon("aube"))


func _on_level_up(l: int) -> void:
	## Niveau franchi : on prévient sans interrompre ce que le joueur est en train de faire.
	refresh_action()
	Son.play("niveau", -4.0)
	var gains := []
	for g: Dictionary in Progres.gains_of(l):
		var tex: Texture2D = CourrierPanel.face(g.i) if Db.habitants.has(g.i) else (Style.icon(g.i) if ResourceLoader.exists("res://assets/icons/%s.png" % g.i) else Style.icon("etoile"))
		gains.append([tex, g.t])
	news.push("Niveau %d : %s" % [l, Progres.title_of(l)], Style.icon("etoile"), gains, Style.SOLEIL)
	_refresh_goal()


func _tutorial_step() -> void:
	if _tutorial < 0:
		return
	var l: bool = Settings.get_v("left_handed")
	match _tutorial:
		0:
			_tuto_from = player.pos2()
			hud.hint("Glisse ton pouce à %s de l'écran pour marcher" % ("droite" if l else "gauche"), 30.0)
			_tutorial = 1
		1:
			if player.pos2().distance_to(_tuto_from) > 3.0:
				_tuto_yaw = cam.yaw
				hud.hint("Glisse à %s pour tourner la caméra" % ("gauche" if l else "droite"), 30.0)
				_tutorial = 2
		2:
			if absf(cam.yaw - _tuto_yaw) > 0.35:
				if int(Settings.get_v("control")) != 1:
					hud.hint("Tu peux aussi toucher un endroit ou un objet : %s y va tout seul" % Jeu.state.name, 6.0)
				else:
					hud.hint("Tout près de quelque chose ? Le gros bouton de droite dit ce que tu peux faire", 6.0)
				_tutorial = -1
				Jeu.set_flag("tutoriel")


func save() -> void:
	if not Jeu.state.started or mode in [Mode.TITRE, Mode.CREATION, Mode.CHARGEMENT]:
		return
	var home := not Jeu.away() or Jeu.visite.has("chez")      # dans une partie privée, on reprend là où l'on s'est arrêté
	Jeu.state.inside = room.lieu if inside and home else ""
	if not home:
		var q := Places.at("ponton", Vector2(0, -1.6))
		Jeu.state.pos = [q.x, q.y]           # en voyage, on reprendra au ponton de la maison
		if Jeu.in_town() and Jeu.state.has("quai"):
			Jeu.state.pos = Jeu.state.quai.duplicate()         # de retour de la ville, devant l'embarcadère
	elif not inside:
		var p := _seat_from if player.sitting else (sea.shore_pos() if player.floats() or sea.at_sea() else player.pos2())
		Jeu.state.pos = [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]
	else:
		var d := sea.shore_pos() if abyss.below() else (batiments.threshold(room.lieu.get_slice(":", 0)) if not room is LieuSpecial else way_back())
		Jeu.state.pos = [snappedf(d.x, 0.01), snappedf(d.y, 0.01)]
	if not Jeu.save_game() and Jeu.full and Time.get_ticks_msec() > _full_t:
		_full_t = Time.get_ticks_msec() + 300000
		hud.toast("Ton téléphone n'a plus de place : ta partie ne s'enregistre plus. Libère un peu de mémoire", Style.icon("reglages"), Style.CORAIL)


var _full_t := 0                     ## on ne le redit pas avant cinq minutes


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if mode != Mode.CHARGEMENT:
				save()
				share.gate.paused()
				if what == NOTIFICATION_APPLICATION_PAUSED:
					share.visits.sleep()
			AudioServer.set_bus_mute(0, true)
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			Son.apply_volumes()
		NOTIFICATION_WM_CLOSE_REQUEST:
			save()
			get_tree().quit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back()


func _exit_tree() -> void:
	WalkMap.settle()


func _front_panel(p: Panneau) -> Panneau:
	## Une fenêtre peut en ouvrir une autre : le retour ferme d'abord celle de devant.
	for k in range(p.get_child_count() - 1, -1, -1):
		var c := p.get_child(k)
		if c is Panneau and c._want:
			return _front_panel(c)
	return p


func _press_cross() -> bool:
	## La croix du jeu en cours, s'il y en a une à l'écran.
	for b: Bouton in get_tree().get_nodes_in_group("croix"):
		if b.is_visible_in_tree():
			b.pressed.emit()
			return true
	return false


func _go_back() -> void:
	## Bouton retour d'Android : ferme la fenêtre ouverte, sinon ouvre les réglages ou propose de quitter.
	for i in range(layer.get_child_count() - 1, -1, -1):
		var c := layer.get_child(i)
		if c is Panneau and c._want:
			_front_panel(c).close()
			return
	if _creator != null:
		_creator._back.pressed.emit()        # chez le coiffeur, devant la garde-robe : on ressort comme on est entré
	elif photo.active:
		photo.close()
	elif chantier.active:
		chantier.close()
	elif _press_cross():
		pass                                 # pendant un jeu, le bouton retour vaut la croix
	elif mode == Mode.JEU and not _busy:
		_open_settings()
	elif mode == Mode.TITRE:
		var q := Question.new("Quitter %s ?" % Style.game_name(), "L'île t'attendra, promis.", "Quitter", "Rester")
		q.answered.connect(func(ok: bool) -> void:
			if ok:
				get_tree().quit())
		layer.add_child(q)
