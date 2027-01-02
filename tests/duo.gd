extends "res://tests/singe.gd"
## Multijoueur local, pour de vrai : plusieurs copies du jeu, chacune avec sa partie, se parlent par le réseau.
## L'une ouvre son île, les autres la rejoignent. Elles s'attendent grâce à de petits fichiers dans un dossier commun.
## godot --path . res://tests/duo.tscn -- role=hote|ami num=1 commun=/tmp/duo scene=base dossier=/tmp/duo/hote

var role := "hote"
var num := 1
var common := "/tmp/duo"
var scene := "base"
var address := ""
var slow := 1.0                      ## l'autre joueur est sur un émulateur : on lui laisse le temps
var relay := ""                      ## « ws://… » : les rencontres en ville passent par ce serveur, pas par le Wi-Fi
var only_games: Array = []                 ## jeux=bowling,palet : seulement ceux-là (scène « maisons »)
var guests := 1                      ## combien d'amis jouent, pour les scènes qui en acceptent plusieurs


func _ready() -> void:
	Porte.web_off = true                 # un essai ne va jamais frapper au vrai serveur
	NeufPanel.muted = true               # ni lire « Quoi de neuf ? » à chaque passage par le titre
	Visiteurs.film = false
	Themes.force = "aucun"               # ni dépendre de la date du jour
	on_day(AVRIL, 10.0)
	var args := Array(OS.get_cmdline_user_args())
	if OS.has_feature("essai"):
		# sur l'émulateur Android, les réglages viennent d'un fichier : « ami base adresse=10.0.2.2 lent=4 »
		var w := FileAccess.get_file_as_string("user://groupe.txt").strip_edges().split(" ", false)
		args = ["role=" + w[0], "scene=" + w[1], "commun=user://duo", "dossier=user://captures"] + Array(w.slice(2))
		DirAccess.make_dir_recursive_absolute("user://duo")
	for a: String in args:
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"role": role = v
			"num": num = int(v)
			"commun": common = v
			"scene": scene = v
			"dossier": out = v
			"adresse": address = v
			"lent": slow = float(v)
			"amis": guests = int(v)
			"relais": relay = v
			"jeux": only_games = Array(v.split(","))
			"salle": Relais.apart = int(v)
			"serveur":
				Relais.address = v           # le petit serveur, lancé sur cet ordinateur
				Porte.web_off = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	Jeu.erase()
	Settings.set_v("quality", 0)
	Settings.set_v("shadows", false)
	Settings.set_v("quality_auto", false)
	Jeu.guest_copy = scene not in ["avancee", "creatif", "commune"]
	for s: String in ["_commune", "_creatif", "_invite", "_invite_creatif"] + Salon.slots():
		Jeu.drop_slot(s)
	_t0 = Time.get_ticks_msec()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 200.0)
	log_line("DEMARRAGE %s %d" % [role, num])
	await call("%s_%s" % [role, scene])
	if not Style.lost.is_empty():
		ko += 1
		log_line("ECHEC des pictogrammes manquent : %s" % [Style.lost])
	log_line("RESULTAT reussis=%d echecs=%d duree=%d s" % [ok, ko, (Time.get_ticks_msec() - _t0) / 1000])
	for r in report:
		log_line(r)
	log_line("PARCOURS_FINI")
	flag("fini_%s%d" % [role, num], str(ko))
	await get_tree().create_timer(0.5).timeout
	get_tree().quit(1 if ko > 0 else 0)


func log_line(s: String) -> void:
	print("[%s%d] " % [role, num], s)


func _address() -> String:
	return address if address != "" else "127.0.0.1"


func _where() -> String:
	## Avec la liaison en plus : c'est souvent elle qui explique.
	if main == null or main.share == null:
		return super()
	var s := main.share
	return super() + " ; role « %s », etape « %s », %d joueurs, porte occupee %s, invite %s, lieu « %s »" % [s.role, s.stage, s.players() if s.role != "" else 0, s.gate.busy, Jeu.guest(), main.data.id()]


# --- santé de la liaison : états reçus, silences, images trop longues ----------------------------------------------

var _heard := 0
var _heard_at := 0
var _heard_t := -1.0
var _gap := 0
var _frame := 0
var _frame_at := 0


func _process(delta: float) -> void:
	super(delta)
	var now := Time.get_ticks_msec()
	if _frame_at > 0:
		_frame = maxi(_frame, now - _frame_at)
		if now - _frame_at > 1200 and main and main.mode != Main.Mode.CHARGEMENT:
			log_line("image figee %d ms (%s, etape %s)" % [now - _frame_at, main.room.lieu if main.inside and main.room else "dehors", main.share.stage if main.share else ""])
	_frame_at = now
	var a := friend() if main and main.share else null
	if a == null or a._buf.is_empty():
		_heard_at = 0
		return
	var t: float = a._buf[-1][0]
	if t != _heard_t:
		if _heard_at > 0:
			_gap = maxi(_gap, now - _heard_at)
		_heard_t = t
		_heard_at = now
		_heard += 1


func health() -> String:
	var l: Liaison = main.share.link
	var p: ENetPacketPeer = l._peers.values()[0] if l._peers.size() > 0 else null
	var out := "liaison : %d etats recus, plus long silence %d ms, dernier il y a %d ms, image la plus longue %d ms" % [_heard, _gap, Time.get_ticks_msec() - _heard_at if _heard_at > 0 else -1, _frame]
	if p and p.is_active():
		out += ", aller-retour %d ms, perte %.1f %%, frein %d/32" % [p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), p.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) / 655.36, p.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE)]
	return out


func check(what: String, cond: bool) -> bool:
	if not cond and main and main.share and main.share.role != "":
		log_line("    " + health())
	return await super(what, cond)


func shot(n: String) -> void:
	if DisplayServer.get_name() != "headless":
		await super(n)


# --- s'attendre ---------------------------------------------------------------------------------------------------

func flag(n: String, text := "") -> void:
	var f := FileAccess.open("%s/%s.tmp" % [common, n], FileAccess.WRITE)
	f.store_string(text)
	f.close()
	DirAccess.rename_absolute("%s/%s.tmp" % [common, n], "%s/%s.flag" % [common, n])


func until(n: String, seconds := 90.0) -> String:
	## Attend un signal de l'autre joueur, en temps réel.
	var end := Time.get_ticks_msec() + int(seconds * 1000 * slow)
	var p := "%s/%s.flag" % [common, n]
	while Time.get_ticks_msec() < end:
		if FileAccess.file_exists(p):
			return FileAccess.get_file_as_string(p)
		_give_up_too()
		await get_tree().process_frame
	await check("signal « %s » recu" % n, false)
	return ""


func pause(s: float) -> void:
	await super(s * (1.0 + (slow - 1.0) * 0.5))


func real_wait(cond: Callable, seconds := 10.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000 * slow)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		_give_up_too()
		await get_tree().process_frame
	return cond.call()


func must(what: String, cond: bool) -> void:
	## Une étape sans laquelle la suite n'a pas de sens : tout le monde s'arrête là.
	if not await check(what, cond):
		flag("abandon")
		log_line("RESULTAT abandon : %s" % what)
		await get_tree().create_timer(0.3).timeout
		get_tree().quit(1)
		await get_tree().create_timer(5.0).timeout


func _give_up_too() -> void:
	if Engine.get_process_frames() % 30 == 0 and FileAccess.file_exists("%s/abandon.flag" % common):
		log_line("RESULTAT arret : l'autre joueur a abandonne")
		get_tree().quit(1)


func press_node(b: Control) -> void:
	if b == null:
		await must("bouton present", false)
		return
	await super(b)


func friend(id := 0) -> Ami:
	## Premier ami affiché (ou celui de ce numéro).
	for k: int in main.share.friends:
		if (id == 0 or k == id) and main.share.friends[k].get("noeud"):
			return main.share.friends[k].noeud
	return null


func state_of(nom: String, look: Dictionary) -> void:
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Jeu.state.name = nom
	Jeu.state.look = Avatar.default_look().merged(look, true)
	Jeu.state.quests["pierre"] = "finie"
	Jeu.state.eclats = Jeu.threshold(9) + 5
	Jeu.state.songes = 900
	for t in ["hache", "pelle", "arrosoir", "canne", "pioche", "filet"]:
		Jeu.state.outils.append(t)
	for f in ["rencontre_aubin", "tutoriel", "premieres_graines"]:
		Jeu.state.flags[f] = true
	Jeu.state.friends["aubin"] = 44
	Jeu.state.pos = [-7.6, -0.4]


# --- premier essai : tout ce que l'on fait à deux --------------------------------------------------------------------

func hote_base() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4, "eye_color": 2})
	Jeu.state.day = 3
	Clock.hour = 9.5
	Jeu.state.reserve["chaise_rustique"] = 3
	Jeu.state.reserve["banc"] = 2
	Jeu.state.habitants["grisou"] = {"etat": "installe", "jour": 1}
	Jeu.state["vehicules"] = {"a": {"trottinette": 2}, "choix": "trottinette"}
	await _start_state()
	await check("partie de l'hote chargee", playing())
	# ouvrir l'île au doigt : « Amis » est dans le téléphone, ou dans le carnet quand on n'a pas encore de téléphone
	await open_outside("amis")
	await wait(func(): return main.panel is AmisPanel, 5.0)
	await pause(0.5)
	await shot("amis_accueil")
	await check("le solo ne s'ouvre pas aux amis : on choisit une partie a plusieurs", main.panel.find_child("Grande0", true, false) != null and not Jeu.multi())
	main.panel._open_here()
	await check("l'ile est ouverte", await wait(func(): return main.share.hosting() and main.panel is AmisPanel and main.panel.view == "hote", 5.0))
	await pause(0.4)
	await shot("amis_code")
	await press_icon("fermer")
	await wait(playing, 5.0)
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	flag("vu_arrive")
	await until("ami_pret")
	var a := friend()
	await check("il a le bon prenom et la bonne tenue (%s)" % a.nom, a.nom == "Zoé" and int(a.look.hair) == 2)
	main.player.teleport(Vector2(-7.0, 1.0), Vector2(0, 1))
	main.cam.yaw = 0.0
	main.cam.dist = 7.0
	main.cam.snap()
	flag("hote_place")
	await until("ami_place")
	await pause(0.5)
	await real_wait(func(): return a.visible and a.pos2().distance_to(Vector2(-5.6, 1.6)) < 0.35, 4.0)      # son téléphone peut peiner
	await check("on le voit au bon endroit (%s)" % a.pos2(), a.visible and a.pos2().distance_to(Vector2(-5.6, 1.6)) < 0.35)
	await shot("deux_sur_l_ile")
	# il marche : la position suit
	flag("marche")
	await until("a_marche")
	await pause(0.4)
	await check("il a marche jusqu'ici (%s)" % a.pos2(), a.pos2().distance_to(Vector2(-8.6, 3.2)) < 0.8)
	# paroles et gestes
	main.share.say(0)
	await until("a_salue")
	await real_wait(func(): return a.words != "", 4.0)
	await check("il a parle : « %s »" % a.words, a.words == "Regarde ça !")
	await shot("bulles")
	# ramassage : ce qu'il prend disparaît ici
	var before: int = main.pickups.ground.size()
	flag("ramasse")
	var what := await until("a_ramasse")
	await pause(0.3)
	await check("sa trouvaille a disparu de l'ile (%s)" % what, not main.pickups.ground.has(what) and main.pickups.ground.size() == before - 1)
	# droit de construire
	await check("il n'a pas encore le droit de construire", int(main.share.friends.values()[0].droit) == 2)
	flag("refus")
	await until("a_refuse")
	main.share.set_right(main.share.friends.keys()[0], 3)
	flag("droit")
	var id := await until("a_pose")
	await pause(0.5)
	await check("sa chaise est posee chez nous (%s)" % id, Jeu.monde.poses.has(id) and Jeu.monde.poses[id].i == "chaise_rustique" and main.outside._acts.has(id))
	await check("elle vient de notre reserve (%d)" % Jeu.stored("chaise_rustique"), Jeu.stored("chaise_rustique") == 2)
	await check("le chemin qu'il a peint est la (%d cases)" % Jeu.monde.chemins.size(), Jeu.monde.chemins.size() > 5)
	await shot("construit_par_l_ami")
	# l'inverse : on construit, il le voit
	main.chantier.open()
	await pause(0.4)
	main.chantier.start("banc")
	main.chantier._move_to(Vector2(-9.6, 5.0))
	await check("notre banc est pose", main.chantier.confirm())
	main.chantier.drop_ghost()
	main.chantier.close()
	await wait(playing, 5.0)
	flag("banc_pose", str(Jeu.monde.poses.keys()[-1]))
	await until("a_vu_banc")
	# cadeau et échange
	flag("cadeau")
	await check("un cadeau arrive", await real_wait(func(): return Jeu.count("pomme") == 2, 20.0))
	Jeu.add_item("coquillage_nacre", 3, true)
	main.share._trades.invite(main.share.friends.keys()[0])
	await check("la table d'echange s'ouvre", await real_wait(func(): return main.panel is TrocPanel, 20.0))
	await pause(0.4)
	await tap_case("coquillage_nacre")
	await tap_case("coquillage_nacre")
	flag("offre_hote")
	await until("offre_ami")
	await pause(0.5)
	await shot("echange")
	await check("on voit son offre (%s)" % str(main.share._trades.theirs), main.share._trades.theirs == [["cristal", 1]] and main.share._trades.mine == [["coquillage_nacre", 2]])
	await press_text("Prêt")
	flag("pret_hote")
	await check("l'echange est conclu", await real_wait(func(): return Jeu.count("cristal") == 1 and Jeu.count("coquillage_nacre") == 1, 20.0))
	await wait(playing, 5.0)
	# il roule
	flag("roule")
	await until("roule_ami")
	await check("on le voit sur sa trottinette (%s, %.1f m/s)" % [a.ride.id, a.speed], a.ride.id == "trottinette")
	await shot("ami_trottinette")
	# Aubin vient au milieu de la place : devant sa mairie, c'est la porte que l'on ouvrirait
	main.folk.all.aubin.force_near(Vector2(main.walk.nearest_free(Vector2(-4.0, 5.0))), Vector2(0, 1))
	flag("vu_roule")
	# les habitants : il parle à Aubin
	var who := await until("parle")
	await pause(0.4)
	await check("%s l'ecoute" % who, main.folk.all.has(who) and main.folk.all[who].mode == Villager.Mode.TALKING and main.folk.all[who].partner == a)
	flag("vu_parle")
	# à la maison
	main._enter_room_now("maison:salon")
	await until("dans_la_maison")
	await check("on se retrouve dans le salon", await real_wait(func(): return a.visible and a.lieu == "maison:salon", 4.0))
	await shot("dans_le_salon")
	await check("l'ile vit encore dehors", main.world.process_mode != Node.PROCESS_MODE_DISABLED)
	flag("vu_salon")
	main._leave_room_now()
	# un nouveau tour
	await until("dehors")
	Clock.rest()
	flag("nouveau_jour", "%d|%d" % [Clock.tour, main.pickups.ground.size()])
	await until("vu_jour")
	# on ferme
	flag("ferme")
	await press_icon("amis")
	await wait(func(): return main.panel is AmisPanel, 5.0)
	await pause(0.5)
	await shot("amis_joueurs")
	await press_text("Fermer l'île")
	await press_text("Fermer")
	await check("l'ile est refermee", await wait(func(): return main.share.role == "", 5.0))
	log_line(health())
	await press_icon("fermer")
	await wait(playing, 5.0)
	await check("la chaise de l'ami est restee", Jeu.monde.poses.has(id))
	await until("rentre")


func ami_base() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "eye_color": 1, "top": ["tee", 1]})
	Clock.tour = 12
	Clock.hour = 15.0
	Jeu.state.bag = [["pomme", 5], ["cristal", 1]]
	Jeu.state["vehicules"] = {"a": {"trottinette": 2}, "choix": "trottinette"}
	Jeu.save_game()
	Jeu.has_save = true
	var c := (await until("code", 200.0)).split("|")
	# depuis le titre, au doigt
	await main._show_title()
	await pause(1.0)
	await shot("titre")
	await press_text("Multijoueur")
	await pause(0.6)
	await shot("accueil")
	await tap_tile("Rejoindre une île")
	var panel := func() -> AmisPanel:
		var l := main.layer.get_children().filter(func(n): return n is AmisPanel)
		return l[0] if l.size() > 0 else null
	if address == "":
		await must("l'ile est trouvee toute seule", await real_wait(func(): return main.share.search.found.size() > 0, 15.0))
		await pause(0.5)
		await shot("iles_proches")
		await tap_tile(main.share.search.found.keys()[0])
	else:
		# l'émulateur a son propre réseau : on tape l'adresse, comme sur un Wi-Fi qui cache les téléphones
		await press_text("Je ne la vois pas")
		await pause(0.5)
		var ask: SaisiePanel = main.find_children("*", "SaisiePanel", true, false)[0]
		ask._field.text = address
		await pause(0.3)
		await shot("adresse")
		await press_node(ask.body.get_node("Ok"))
	await pause(0.5)
	# d'abord un mauvais code
	for d in ("0000" if c[0] != "0000" else "1111"):
		await press_node(panel.call()._page.find_child("T" + d, true, false))
		await pause(0.12)
	await check("un mauvais code est refuse", await real_wait(func(): return main.share.role == "" and panel.call().view == "code", 15.0))
	await pause(0.4)
	await shot("mauvais_code")
	for d in c[0]:
		await press_node(panel.call()._page.find_child("T" + d, true, false))
		await pause(0.12)
	await must("on arrive sur l'ile", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await pause(0.6)
	await shot("arrivee")
	await until("vu_arrive")
	await check("chez Mika, au tour 3 (%d, %s)" % [Clock.tour, Clock.label()], Jeu.guest() and main.share.host_name == "Mika" and Clock.tour == 3)
	await check("son ile, pas la notre", Jeu.monde.batiments.has("boutique") and main.batiments.nodes.has("boutique"))
	await check("ses habitants sont la (%d)" % main.folk.all.size(), main.folk.all.has("grisou") and main.folk.all.aubin is Figurant)
	flag("ami_pret")
	await until("hote_place")
	main.player.teleport(Vector2(-5.6, 1.6), Vector2(-0.5, 1))
	main.cam.yaw = 0.3
	main.cam.dist = 7.0
	main.cam.snap()
	flag("ami_place")
	await pause(0.8)
	var h := friend(1)
	await real_wait(func(): return h.visible and h.pos2().distance_to(Vector2(-7.0, 1.0)) < 0.3, 3.0)
	await check("on voit l'hote (%s)" % h.pos2(), h != null and h.visible and h.pos2().distance_to(Vector2(-7.0, 1.0)) < 0.3)
	await shot("deux_sur_l_ile")
	await until("marche")
	await go_near(Vector2(-8.6, 3.2), 0.4)
	main.player.stop_path()
	flag("a_marche")
	await check("l'hote a dit bonjour", await real_wait(func(): return h.words == "Coucou !", 10.0))
	await press_icon("parler")
	await pause(0.5)
	await shot("phrases")
	await press_text("Regarde ça !")
	await wait(playing, 5.0)
	flag("a_salue")
	# ramasser
	await until("ramasse")
	var it: Interactable = null
	for k: String in main.pickups._laid:
		var i: Interactable = main.pickups._laid[k].get_meta("inter")
		if i.enabled and not main.walk.find_path(main.player.pos2(), Vector2(i.pos.x, i.pos.z)).is_empty() and (it == null or i.pos.distance_to(main.player.global_position) < it.pos.distance_to(main.player.global_position)):
			it = i
	var had := Jeu.count(it.data.id)
	await go_near(Vector2(it.pos.x, it.pos.z), 0.6, 60.0)
	main.player.stop_path()
	main.player.face_toward(it.pos)
	await wait(func(): return main.current == it, 3.0)
	await act()
	await check("ramasse chez l'ami : %s" % it.data.id, await real_wait(func(): return Jeu.count(it.data.id) == had + 1, 8.0))
	flag("a_ramasse", "%s:%d" % [it.data.key, int(it.data.slot)])
	# construire sans le droit
	await until("refus")
	await wait(playing, 5.0)
	await check("pas de bouton construire", not main.hud._build.visible)
	await check("construire est refuse", not main.chantier.open())
	flag("a_refuse")
	await until("droit")
	await check("le droit arrive", await real_wait(func(): return Jeu.right() == 3 and Jeu.in_stock("chaise_rustique") == 3, 8.0))
	main.player.teleport(Vector2(-6.4, 3.4), Vector2(0, 1))
	await pause(0.3)
	await check("le mode construction s'ouvre", main.chantier.open())
	await pause(0.5)
	await shot("chantier_chez_l_ami")
	main.chantier.start("chaise_rustique")
	main.chantier._move_to(Vector2(-6.4, 5.4))
	await check("chaise posee", main.chantier.confirm())
	main.chantier.drop_ghost()
	var id: String = Jeu.monde.poses.keys()[-1]
	main.chantier.set_tool("chemin", 1)
	main.chantier._begin()
	var old := main.terrain.paint(Vector2(-9.6, 6.0), 1, 1.0)
	main.chantier._cur.chemins.merge(old)
	main.chantier._commit()
	main.chantier.close()
	await wait(playing, 5.0)
	await real_wait(func(): return Jeu.in_stock("chaise_rustique") == 2, 6.0)
	await pause(0.5)
	flag("a_pose", id)
	var b := await until("banc_pose")
	await check("on voit le banc de l'hote (%s)" % b, await real_wait(func(): return Jeu.monde.poses.has(b) and main.outside._acts.has(b), 8.0))
	flag("a_vu_banc")
	# cadeau, puis échange
	await until("cadeau")
	main.share._trades.gift(1, "pomme", 2)
	await check("le cadeau est parti", await real_wait(func(): return Jeu.count("pomme") == 3 and Jeu.state.en_route.is_empty(), 10.0))
	await check("invitation recue", await real_wait(func(): return main.panel is Question, 20.0))
	await pause(0.5)
	await press_text("Voir")
	await check("la table s'ouvre", await real_wait(func(): return main.panel is TrocPanel, 10.0))
	await until("offre_hote")
	await pause(0.5)
	await tap_case("cristal")
	flag("offre_ami")
	await until("pret_hote")
	await pause(0.5)
	await shot("echange")
	await press_text("Prêt")
	await check("echange recu", await real_wait(func(): return Jeu.count("coquillage_nacre") == 2 and Jeu.count("cristal") == 0, 10.0))
	await wait(playing, 8.0)
	# rouler
	await until("roule")
	main.player.teleport(Vector2(-3.0, 2.6), Vector2(-1, 0))
	main.wheels.toggle("trottinette")
	await pause(0.5)
	main.hud.stick = Vector2(0, -0.8)
	await pause(1.0)
	flag("roule_ami")
	await until("vu_roule")
	main.hud.stick = Vector2.ZERO
	main.wheels.step_off()
	# parler à Aubin, une fois arrivé là où l'hôte vient de l'appeler
	var v: Villager = main.folk.all.aubin
	await real_wait(func(): return v.pos2().distance_to(Vector2(-4.0, 5.0)) < 2.5, 6.0)
	var said := false
	for k in 3:                          # sur une machine chargée, il peut faire un pas au moment où l'on appuie : on le rattrape, comme un vrai joueur
		await catch_up(v)
		print("[ami] devant lui : %s, %s, a %.1f m, il est %s" % [main.current.kind if main.current else "rien", main.current.label if main.current else "", v.pos2().distance_to(main.player.pos2()), Villager.Mode.keys()[v.mode]])
		await act()
		said = await real_wait(func(): return main.box.is_open(), 5.0)
		if said:
			break
	await check("un habitant nous parle", said)
	flag("parle", main.talk_with.id if main.talk_with else "")
	await until("vu_parle")
	await shot("aubin_chez_l_ami")
	await talk_through(["À bientôt"])
	await wait(playing, 8.0)
	# chez l'hôte
	main._enter_room_now("maison:salon")
	flag("dans_la_maison")
	await until("vu_salon")
	await shot("dans_le_salon")
	main._leave_room_now()
	main.player.teleport(Vector2(-7.0, 2.0), Vector2(0, 1))
	main.cam.snap()
	flag("dehors")
	var j := (await until("nouveau_jour")).split("|")
	await check("le nouveau tour arrive ici aussi (%d)" % Clock.tour, await real_wait(func(): return Clock.tour == int(j[0]), 8.0))
	await check("memes trouvailles au sol (%d sur %s)" % [main.pickups.ground.size(), j[1]], await real_wait(func(): return main.pickups.ground.size() == int(j[1]), 8.0))
	flag("vu_jour")
	await until("ferme")
	await check("retour chez soi", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
	await shot("retour_titre")
	await check("notre partie est intacte : tour %d, %s" % [int(Jeu.state.day), Jeu.state.name], int(Jeu.state.day) == 12 and Clock.tour == 12 and not Jeu.away())
	# nos affaires sont les nôtres partout : ce que l'on a donné et reçu là-bas reste vrai chez soi
	await check("notre sac nous a suivi (%d coquillages, %d pommes, %d cristal)" % [Jeu.count("coquillage_nacre"), Jeu.count("pomme"), Jeu.count("cristal")], Jeu.count("coquillage_nacre") >= 2 and Jeu.count("pomme") >= 3 and Jeu.count("cristal") == 0)
	flag("rentre")
	log_line(health())


func tap_tile(id: String) -> void:
	## Touche une grande carte (Tuile) repérée par son nom.
	var l := main.find_children("*", "Tuile", true, false).filter(func(t): return t.is_visible_in_tree() and t.get_meta("id", "") == id)
	if not await check("carte « %s »" % id, l.size() > 0):
		return
	var t: Control = l[-1]
	await tap(t.get_global_transform() * (t.size * 0.5))


func tap_case(id: String) -> void:
	## Touche une case du sac dans la fenêtre d'échange.
	var l := main.find_children("*", "Case", true, false).filter(func(c): return c.is_visible_in_tree() and c.get_meta("id", "") == id and c.get_parent() == main.panel._bag)
	if not await check("objet « %s » dans le sac" % id, l.size() > 0):
		return
	await tap(l[0].get_global_transform() * (l[0].size * 0.5))
	await pause(0.3)


# --- cinq joueurs, et un sixième à la porte ------------------------------------------------------------------------

func hote_cinq() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4, "eye_color": 2})
	Jeu.state.day = 3
	Clock.hour = 10.0
	Settings.set_v("accueil", 3)
	await _start_state()
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await check("quatre amis sont la", await real_wait(func(): return main.share.players() == 5, 150.0))
	flag("complet")
	main.player.teleport(Vector2(-7.0, 1.6), Vector2(0, 1))
	main.cam.yaw = 0.1
	main.cam.dist = 9.0
	main.cam.snap()
	await until("place_1")
	await until("place_2")
	await until("place_3")
	await until("place_4")
	await real_wait(func(): return main.share.friends.values().all(func(f): return f.has("noeud") and f.noeud.visible), 10.0)
	await pause(1.0)
	await check("on les voit tous les quatre", main.share.friends.values().filter(func(f): return f.has("noeud") and f.noeud.visible).size() == 4)
	await shot("cinq_joueurs")
	main._open_friends()
	await pause(0.6)
	await shot("cinq_liste")
	await press_icon("fermer")
	await wait(playing, 5.0)
	await until("sixieme_refuse", 60.0)
	await check("toujours cinq", main.share.players() == 5)
	# chacun a posé une fleur ou une chaise en même temps : tout doit être là, une seule fois
	Jeu.state.reserve["chaise_rustique"] = 6
	main.share.hurry()
	flag("posez")
	for k in 4:
		await until("pose_%d" % (k + 1))
	await pause(1.0)
	var n: int = Jeu.monde.poses.values().filter(func(p): return p.i == "chaise_rustique").size()
	await check("quatre chaises posees en meme temps (%d), deux en reserve (%d)" % [n, Jeu.stored("chaise_rustique")], n == 4 and Jeu.stored("chaise_rustique") == 2)
	flag("compte", str(n))
	# tous sur le même coquillage : un seul l'aura
	main.pickups.lay("rivage:999", ["coquillage_nacre", -7.0, 4.0, 0.0])
	main.share.hurry()
	flag("tous_dessus")
	for k in 4:
		await until("tente_%d" % (k + 1))
	await pause(0.5)
	var got := 0
	for k in 4:
		got += int(await until("tente_%d" % (k + 1)))
	await check("un seul joueur a eu le coquillage (%d)" % got, got == 1)
	# entre amis : l'hôte ne fait que passer les objets
	var bag := JSON.stringify(Jeu.state.bag)
	flag("trocs")
	for k in 4:
		await until("troque_%d" % (k + 1), 60.0)
	await check("notre sac n'a pas bouge", JSON.stringify(Jeu.state.bag) == bag and main.share._trades._deals.is_empty())
	flag("fin")
	for k in 4:
		await until("parti_%d" % (k + 1), 60.0)
	await check("ils sont repartis", await real_wait(func(): return main.share.players() == 1, 20.0))
	main.share.close()


func ami_cinq() -> void:
	state_of(["Zoé", "Noa", "Lina", "Tom", "Max"][num - 1], {"skin": num, "hair": num + 1, "hair_color": num * 2, "top": [["tee", 1], ["pull", 0], ["sweat", 1], ["cire", 0], ["tee", 0]][num - 1], "hat": []})
	Clock.tour = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	if num == 5:
		await until("complet", 200.0)
	else:
		await get_tree().create_timer(num * 0.7).timeout
	var why := [""]
	main.share.failed.connect(func(t: String) -> void: why[0] = t)
	main.share.join(_address(), int(c[1]), c[0])
	if num == 5:
		await real_wait(func(): return why[0] != "", 15.0)
		await check("le sixieme est refuse : %s" % why[0], why[0].contains("pleine"))
		flag("sixieme_refuse")
		return
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 120.0))
	await until("complet", 150.0)
	var at := Vector2(-7.0, 1.6) + Vector2.from_angle(num * 1.1 + 0.2) * 1.8
	main.player.teleport(at, Vector2(-7.0, 1.6) - at)
	flag("place_%d" % num)
	await check("on voit les quatre autres", await real_wait(func(): return main.share.friends.size() == 4 and main.share.friends.values().all(func(f): return f.has("noeud") and f.noeud.visible), 30.0))
	await until("posez", 90.0)
	await real_wait(func(): return Jeu.in_stock("chaise_rustique") >= 4, 8.0)
	await check("mode construction", main.chantier.open())
	main.chantier.start("chaise_rustique")
	main.chantier._move_to(Vector2(-10.0 + num * 1.5, 6.5))
	# le village est déjà bâti : si la place est prise, la plus proche qui convient
	for k in 40:
		if main.chantier.why() == "":
			break
		main.chantier._move_to(Vector2(-10.0 + num * 1.5, 6.5) + Vector2.from_angle(k * 0.9) * (0.4 + k * 0.08))
	await check("chaise posee", main.chantier.confirm())
	main.chantier.close()
	flag("pose_%d" % num)
	var n := int(await until("compte"))
	await check("on voit les %d chaises" % n, await real_wait(func(): return Jeu.monde.poses.values().filter(func(p): return p.i == "chaise_rustique").size() == n, 10.0))
	await wait(playing, 5.0)
	await until("tous_dessus")
	await real_wait(func(): return main.pickups.ground.has("rivage:999"), 8.0)
	main.player.teleport(Vector2(-7.0, 4.0) + Vector2.from_angle(num * 1.57) * 0.6, Vector2(0, 1))
	await get_tree().create_timer(0.4).timeout
	var r: int = await main.share.claim("rivage", "999")
	flag("tente_%d" % num, "1" if r == 1 else "0")
	await until("trocs")
	var T: Trocs = main.share._trades
	var who := func(n: String) -> int:
		for k: int in main.share.friends:
			if main.share.friends[k].nom == n:
				return k
		return 0
	Jeu.state.bag = []
	match num:
		1:                               # un cadeau à Noa
			Jeu.add_item("pomme", 5, true)
			T.gift(who.call("Noa"), "pomme", 3)
			await check("cadeau bien arrive", await real_wait(func(): return Jeu.state.en_route.is_empty(), 7.0) and Jeu.count("pomme") == 2)
		2:
			await check("cadeau de Zoe recu", await real_wait(func(): return Jeu.count("pomme") == 3, 10.0))
		3:                               # un échange avec Tom, puis un autre annulé
			Jeu.add_item("cristal", 2, true)
			await check("Tom est la", who.call("Tom") > 0)
			T.invite(who.call("Tom"))
			await check("table ouverte", await real_wait(func(): return T.with != 0, 10.0))
			T.offer([["cristal", 1]])
			await real_wait(func(): return T.theirs == [["pomme", 4]], 8.0)
			T.set_ready(true)
			await check("echange conclu", await real_wait(func(): return Jeu.count("pomme") == 4 and Jeu.count("cristal") == 1, 10.0))
			await wait(playing, 6.0)
			await until("encore")
			T.invite(who.call("Tom"))
			await real_wait(func(): return T.with != 0, 10.0)
			T.offer([["cristal", 1]])
			await real_wait(func(): return T.theirs.size() == 1, 8.0)
			T.leave()
			await pause(0.6)
			await check("annule : on garde tout", Jeu.count("pomme") == 4 and Jeu.count("cristal") == 1 and Jeu.state.en_route.is_empty())
		4:
			Jeu.add_item("pomme", 6, true)
			for turn in 2:
				await check("invitation", await real_wait(func(): return main.panel is Question, 15.0))
				(main.panel as Question).answered.emit(true)
				(main.panel as Question).close()
				await real_wait(func(): return T.with != 0, 10.0)
				await real_wait(func(): return T.theirs == [["cristal", 1]], 8.0)
				T.offer([["pomme", 4 if turn == 0 else 1]])
				if turn == 0:
					T.set_ready(true)
					await check("cristal recu", await real_wait(func(): return Jeu.count("cristal") == 1 and Jeu.count("pomme") == 2, 10.0))
					await wait(playing, 6.0)
					flag("encore")
				else:
					await check("l'autre renonce", await real_wait(func(): return T.with == 0, 10.0))
					await check("rien n'est perdu", Jeu.count("cristal") == 1 and Jeu.count("pomme") == 2 and Jeu.state.en_route.is_empty())
	flag("troque_%d" % num)
	await until("fin", 60.0)
	main.share.go_back()
	await check("de retour", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
	flag("parti_%d" % num)


# --- l'hôte disparaît, puis revient ------------------------------------------------------------------------------------

func hote_coupure() -> void:
	state_of("Mika", {"skin": 3, "hair": 5})
	Jeu.state.day = 3
	Clock.hour = 10.0
	await _start_state()
	await check("ile ouverte", main.share.open_island())
	flag("pid", str(OS.get_process_id()))
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("revenu", 120.0)
	await check("toujours deux joueurs", await real_wait(func(): return main.share.players() == 2, 15.0))
	flag("coupe_net")
	await until("chez_lui", 90.0)


func ami_coupure() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2})
	Clock.tour = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	var pid := await until("pid")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	main.player.teleport(Vector2(-6.0, 3.0), Vector2(0, 1))
	await pause(1.0)
	# le téléphone de l'hôte se met en veille quatorze secondes
	OS.execute("kill", ["-STOP", pid])
	var seen := await real_wait(func(): return main.share.stage == "retour", 25.0)
	await check("la coupure est vue", seen)
	await pause(0.4)
	await shot("coupure")
	OS.execute("kill", ["-CONT", pid])
	await check("on se retrouve tout seul", await real_wait(func(): return main.share.stage == "joue" and playing(), 60.0))
	await check("au meme endroit (%s)" % main.player.pos2(), main.player.pos2().distance_to(Vector2(-6.0, 3.0)) < 0.5)
	await pause(0.5)
	await check("l'hote est revenu", friend(1) != null and friend(1).visible or main.share.friends.size() == 1)
	flag("revenu")
	# cette fois, il ne revient pas
	await until("coupe_net", 60.0)
	OS.execute("kill", ["-STOP", pid])
	var t0 := Time.get_ticks_msec()
	await check("on finit par rentrer", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 80.0))
	log_line("retour apres %d s" % ((Time.get_ticks_msec() - t0) / 1000))
	await shot("rentre")
	OS.execute("kill", ["-CONT", pid])
	flag("chez_lui")


# --- une réponse qui arrive trop tard : la trouvaille ne doit pas disparaître ---------------------------------------------------------------

func hote_retard() -> void:
	state_of("Mika", {"skin": 3, "hair": 5})
	Jeu.state.day = 3
	Clock.hour = 10.0
	await _start_state()
	main.share.open_island()
	flag("pid", str(OS.get_process_id()))
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	var n: int = main.pickups.ground.size()
	flag("debut", str(n))
	await until("demande")
	await pause(1.5)
	await check("la trouvaille est revenue (%d sur %d)" % [main.pickups.ground.size(), n], main.pickups.ground.size() == n)
	await check("l'arbre a repris son coup de hache", not Jeu.monde.pris.bois.has("a1"))
	flag("vu")
	await until("reprise")
	await pause(0.5)
	await check("cette fois, elle est prise", main.pickups.ground.size() == n - 1)


func ami_retard() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2})
	Clock.tour = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	var pid := await until("pid")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await until("debut")
	var k: String = main.pickups.ground.keys()[0]
	var at := Vector2(main.pickups.ground[k][1], main.pickups.ground[k][2])
	var tree: Dictionary = Jeu.monde.arbres.a1
	for turn in [[k.get_slice(":", 0), k.get_slice(":", 1), at], ["bois", "a1", Vector2(tree.x, tree.z)]]:
		main.player.teleport(Vector2(main.walk.nearest_free(turn[2])), Vector2(0, 1))
		await pause(0.8)
		OS.execute("kill", ["-STOP", pid])
		var t0 := Time.get_ticks_msec()
		var r: int = await main.share.claim(turn[0], turn[1])
		log_line("reponse %d apres %d ms" % [r, Time.get_ticks_msec() - t0])
		OS.execute("kill", ["-CONT", pid])
		await check("pas de reponse (%s)" % turn[0], r == -1)
		await pause(1.0)
	await check("la trouvaille est toujours la chez nous", await real_wait(func(): return main.pickups.ground.has(k), 5.0))
	flag("demande")
	await until("vu")
	main.player.teleport(Vector2(main.walk.nearest_free(at)), Vector2(0, 1))
	await pause(0.8)
	await check("a la demande suivante, elle est a nous", await main.share.claim(k.get_slice(":", 0), k.get_slice(":", 1)) == 1)
	flag("reprise")
	await until("fini_hote1", 30.0)


# --- la réponse et la nouvelle de l'île dans la même image ------------------------------------------------------------------

func hote_fige() -> void:
	state_of("Mika", {"skin": 3, "hair": 5})
	Jeu.state.day = 3
	Clock.hour = 10.0
	await _start_state()
	main.share.open_island()
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	var n: int = main.pickups.ground.size()
	flag("debut")
	var got := int(await until("fige_fini", 120.0))
	await pause(1.0)
	await check("tout ce qu'il a pris a quitte l'ile (%d)" % got, main.pickups.ground.size() == n - 8)


func ami_fige() -> void:
	## Un téléphone qui se fige reçoit d'un coup « d'accord » et « l'objet n'est plus là » : l'objet doit quand même arriver dans le sac.
	state_of("Zoé", {"skin": 6, "hair": 2})
	var c := (await until("code", 200.0)).split("|")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await until("debut")
	var won := 0
	var tried := 0
	for k: String in main.pickups.ground.keys():
		if tried >= 8:
			break
		var i: Interactable = main.pickups._laid[k].get_meta("inter")
		main.player.teleport(Vector2(main.walk.nearest_free(Vector2(i.pos.x, i.pos.z))), Vector2(0, 1))
		await pause(0.3)
		var had := Jeu.count(i.data.id) + Jeu.stored(i.data.id)
		tried += 1
		main._pick_up(i)
		# la demande part à l'image suivante ; ensuite seulement, le téléphone se fige
		await get_tree().process_frame
		await get_tree().process_frame
		OS.delay_msec(600)
		await wait(playing, 5.0)
		await pause(0.2)
		won += Jeu.count(i.data.id) + Jeu.stored(i.data.id) - had
	await check("huit objets demandes, huit objets recus (%d)" % won, won == 8)
	flag("fige_fini", str(won))
	await until("fini_hote1", 30.0)


# --- un téléphone bricolé --------------------------------------------------------------------------------------------------

func hote_triche() -> void:
	state_of("Mika", {"skin": 3, "hair": 5})
	Jeu.state.day = 3
	Clock.hour = 10.0
	Jeu.state.reserve["chaise_rustique"] = 1
	Settings.set_v("accueil", 2)
	await _start_state()
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("il est entre", await real_wait(func(): return main.share.company(), 120.0))
	var id: int = main.share.friends.keys()[0]
	await real_wait(func(): return friend() != null and not friend().state.is_empty(), 10.0)
	var before := JSON.stringify(Jeu.monde)
	var res := JSON.stringify(Jeu.state.reserve)
	flag("vas_y")
	await until("sans_droit")
	await pause(1.0)
	await check("rien n'a change sans le droit de construire", JSON.stringify(Jeu.monde) == before and JSON.stringify(Jeu.state.reserve) == res)
	main.share.set_right(id, 3)
	flag("avec_droit")
	await until("trop")
	await pause(1.0)
	var n: int = Jeu.monde.poses.values().filter(func(p): return p.i == "chaise_rustique").size()
	await check("une seule chaise en reserve : aucune de trop (%d posees, %d en reserve)" % [n, Jeu.stored("chaise_rustique")], n + Jeu.stored("chaise_rustique") == 1)
	await check("la maison et la boutique sont toujours la", Jeu.monde.batiments.has("maison"))
	await check("les songes n'ont pas bouge", int(Jeu.state.songes) >= 900)
	flag("inonde")
	await check("l'inondation est coupee", await real_wait(func(): return not main.share.company(), 20.0))
	await check("le jeu tourne toujours", playing())
	await until("fini_ami1", 60.0)


func ami_triche() -> void:
	## Envoie n'importe quoi, comme le ferait un jeu modifié. L'hôte ne doit ni planter ni se laisser voler.
	state_of("Zoé", {"skin": 6, "hair": 2})
	var c := (await until("code", 200.0)).split("|")
	var L: Liaison = main.share.link
	# avant même de se présenter : des octets au hasard
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await until("vas_y")
	var M := Protocole.M
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 60:
		var b := PackedByteArray()
		for i in rng.randi_range(0, 60):
			b.append(rng.randi() & 255)
		if b.size() > 1:
			b[0] = rng.randi_range(0, M.size() + 3)
			b[1] = rng.randi_range(0, 2)
		(L._peers[1] as ENetPacketPeer).send(0, b, ENetPacketPeer.FLAG_RELIABLE)
		await get_tree().process_frame
	var bad := [null, 5, "x", [], {}, [1, 2], {"g": 4}, {"g": "don", "a": 1, "l": [["chaise_rustique", -5], ["rien", 3]]}, {"q": "a", "l": 7, "id": {}}, {"n": ["wave"]}, {"t": "x".repeat(5000)}, {"k": 9999}, {"qui": "personne", "on": true}, {"l": {"hat": ["inconnu", 99]}}]
	for kind in M.size():
		for v in bad:
			L.send(1, kind, v)
		await get_tree().process_frame
		await get_tree().process_frame
	# construire, voler et démolir sans en avoir le droit
	var p0: String = Jeu.monde.poses.keys()[0]
	L.send(1, M.BATIR, {"poses": {p0: null, "z1": {"i": "chaise_rustique", "x": 1.0, "z": 1.0, "r": 0.0}}, "batiments": {"maison": null}, "relief": {"100,100": 400}, "pris:fruits": {"a0": 1}, "reserve": {"banc": 50}, "maison": {"niveau": 7}})
	L.send(1, M.DEMANDE, {"q": 1, "l": "fruits", "id": "a99999"})
	await pause(0.5)
	flag("sans_droit")
	await until("avec_droit")
	await real_wait(func(): return Jeu.right() == 3, 8.0)
	# dix chaises alors qu'il n'y en a qu'une, des nombres impossibles, la maison à démolir
	var many := {}
	for k in 10:
		many["z%d" % k] = {"i": "chaise_rustique", "x": 1.0 + k, "z": 9.0, "r": 0.0}
	L.send(1, M.BATIR, {"poses": many})
	L.send(1, M.BATIR, {"poses": {"y1": {"i": "chaise_rustique", "x": NAN, "z": INF, "r": -INF}, "y2": {"i": "pomme", "x": 0, "z": 0}}, "batiments": {"maison": null, "x": {"b": "musee", "x": 0, "z": 0, "r": 0}}, "ponts": {"q": {"s": "pont_bois"}}, "maison": {"niveau": 7}, "n": {"a": 1}})
	await pause(1.0)
	flag("trop")
	await until("inonde")
	for k in 3000:
		if not L.active():
			break
		L.send(1, M.GESTE, {"n": "wave"})
	await check("raccroche au nez du bavard", await real_wait(func(): return main.share.role == "" or main.share.stage == "retour", 20.0))
	main.share.close()


# --- comparer les deux îles ---------------------------------------------------------------------------------------------------

static func _same_form(v: Variant) -> String:
	var o: Variant = JSON.parse_string(JSON.stringify(v))
	if o is Dictionary:
		o.erase("id")                    # numéro recopié dans l'objet quand on l'affiche : une pièce jamais ouverte ne l'a pas encore
	return JSON.stringify(o, "", true)


func digest() -> Dictionary:
	## Empreinte de chaque section de l'île affichée, la même des deux côtés si rien ne s'est perdu en route.
	var out := {}
	for s: String in Rustine.names(Jeu.monde):
		var d := Rustine.view(Jeu.monde, s)
		out[s] = {}
		for k in d:
			if d[k] != null and not (s in ["relief", "chemins"] and int(d[k]) == (0 if s == "relief" else -1)):
				out[s][str(k)] = _same_form(d[k]).md5_text().left(8)
	return out


func compare(n: String) -> void:
	## Côté ami : attend l'empreinte de l'hôte et la compare à la sienne, section par section.
	var host: Dictionary = JSON.parse_string(await until("empreinte_" + n, 60.0))
	var bad := []
	var end := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < end:
		bad = []
		var here := digest()
		for s: String in host:
			var a: Dictionary = host[s]
			var b: Dictionary = here.get(s, {})
			var miss := a.keys().filter(func(k): return b.get(k) != a[k])
			var more := b.keys().filter(func(k): return not a.has(k))
			if miss.size() + more.size() > 0:
				bad.append("%s : %d different(s), %d en trop (%s)" % [s, miss.size(), more.size(), str((miss + more).slice(0, 3))])
		if bad.is_empty():
			break
		await get_tree().create_timer(0.3).timeout
	for l in bad:
		log_line("    " + l)
	await check("les deux iles sont identiques (%s, %d elements)" % [n, host.values().reduce(func(t, d): return t + d.size(), 0)], bad.is_empty())
	# ce qui est affiché correspond aux données : relief, objets, bâtiments
	var wrong := 0
	for id in Jeu.monde.poses:
		if not main.outside._e.has(id) and not main.outside._magic.has(id):      # une enseigne lumineuse s'affiche à part
			wrong += 1
	for id in Jeu.monde.batiments:
		if not main.batiments.nodes.has(id):
			wrong += 1
	for id in Jeu.monde.arbres:
		if not main.nature.trees.has(id):
			wrong += 1
	await check("tout est affiche (%d manquants)" % wrong, wrong == 0)
	flag("compare_" + n)


func give_digest(n: String) -> void:
	main.share.hurry()
	await real_wait(func(): return not main.share._soon, 5.0)
	flag("empreinte_" + n, JSON.stringify(digest()))
	await until("compare_" + n, 60.0)


func heights(points: Array) -> Array:
	return points.map(func(p: Vector2): return snappedf(main.world.data.height(p.x, p.y), 0.01))


# --- une île commune, et un ami qui n'a jamais joué ----------------------------------------------------------------------------

func hote_commune() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4, "eye_color": 2})
	Clock.tour = 12
	Clock.hour = 15.0
	Jeu.state.songes = 777
	Jeu.save_game()
	Jeu.has_save = true
	await main._show_title()
	await pause(0.8)
	await press_text("Multijoueur")
	await pause(0.5)
	await tap_tile("Créer une partie privée")
	await pause(0.5)
	await shot("creer")
	await tap_tile("L'aventure à plusieurs")
	await check("le reve du premier matin", await real_wait(func(): return main.mode == Main.Mode.CINEMATIQUE, 60.0))
	await wait(func(): return main.box.is_open() or playing(), 60.0)
	await talk_through()
	await must("l'ile commune est ouverte", await real_wait(func(): return main.share.hosting() and main.panel is AmisPanel, 60.0))
	await pause(0.5)
	await shot("code_commune")
	await check("une ile neuve, tour %d, %d piécettes" % [Clock.tour, Jeu.state.songes], Clock.tour == 1 and int(Jeu.state.songes) < 777 and Jeu.state.name == "Mika")
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await press_icon("fermer")
	await wait(playing, 5.0)
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 160.0))
	await until("vu")
	await real_wait(func(): return friend() != null and friend().visible, 8.0)
	await pause(0.5)
	await shot("premier_jour_a_deux")
	log_line("il s'appelle %s" % friend().nom)
	await give_digest("neuve")
	main.save()
	# l'hôte range le téléphone sans fermer l'île : retour au titre
	main.share.close()
	await main._back_to_title()
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 30.0)
	await check("notre vraie partie nous attend : jour %d, %d piécettes" % [int(Jeu.state.day), int(Jeu.state.songes)], int(Jeu.state.day) == 12 and int(Jeu.state.songes) >= 777)
	await check("l'ile commune est gardee a part", int(Jeu.peek("_commune").get("day", 0)) == 1)
	await press_text("Multijoueur")
	await pause(0.5)
	await tap_tile("Créer une partie privée")
	await pause(0.5)
	await shot("creer_encore")
	await tap_tile("L'aventure à plusieurs")
	await check("l'ami l'a gardee ouverte : on le rejoint", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await pause(0.5)
	await check("c'est bien elle (%s)" % Mairie.island_name(), Jeu.monde.get("nom", "") == "L'île commune" and Jeu.partner() and Salon.boss())
	flag("revenu")
	await until("fini_ami1", 160.0)


func ami_commune() -> void:
	## Téléphone tout neuf : aucune partie. On crée son personnage, puis on rejoint l'île.
	Jeu.erase()
	Jeu.has_save = false
	var c := (await until("code", 240.0)).split("|")
	await main._show_title()
	await pause(0.8)
	await shot("titre_neuf")
	await press_text("Multijoueur")
	await pause(0.5)
	await shot("accueil_neuf")
	await tap_tile("Rejoindre une île")
	await check("l'atelier du personnage s'ouvre", await real_wait(func(): return main._creator != null, 20.0))
	await pause(1.0)
	await shot("creation")
	await press_icon("hasard")
	await pause(0.6)
	main._creator._name.text = "Lou"
	main._creator._name.text_changed.emit("Lou")
	await pause(0.3)
	await press_text("C'est moi !")
	await check("retour a la liste des iles", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.layer.get_children().any(func(n): return n is AmisPanel and n.view == "rejoindre"), 60.0))
	await must("l'ile est la", await real_wait(func(): return main.share.search.found.size() > 0, 15.0))
	await wait(func(): return main.voile.is_open(), 10.0)
	await pause(0.6)
	await shot("iles_proches")
	await tap_tile(main.share.search.found.keys()[0])
	await pause(0.5)
	var p: AmisPanel = main.layer.get_children().filter(func(n): return n is AmisPanel)[0]
	for d in c[0]:
		await press_node(p._page.find_child("T" + d, true, false))
		await pause(0.12)
	await must("on arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await pause(0.5)
	var h := friend(1)
	main.player.teleport(h.pos2() + Vector2(1.2, 0.8), Vector2(-1, -0.6))
	await pause(0.6)
	await shot("ensemble")
	flag("vu")
	await compare("neuve")
	await check("l'hote est parti : l'ile reste ouverte ici", await real_wait(func(): return main.share.role == "hote" and playing() and not Jeu.guest(), 90.0))
	await until("revenu", 120.0)
	await pause(0.5)
	main.save()
	await main._back_to_title()
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 30.0)
	await pause(0.5)
	await shot("retour")
	# sa propre aventure commence normalement
	await press(func(b): return b.text.begins_with("Solo"), "Solo")
	await check("son premier matin commence", await real_wait(func(): return main.mode == Main.Mode.CINEMATIQUE, 60.0))
	await wait(func(): return main.box.is_open(), 60.0)
	await check("chez lui, au tour 1", not Jeu.away() and Clock.tour == 1 and Jeu.state.name == "Lou")
	await shot("premier_matin")


# --- construire à deux, au doigt -------------------------------------------------------------------------------------------------

const SPOTS := [Vector2(-13.5, 5.0), Vector2(-12.0, 4.0), Vector2(-15.0, 4.0), Vector2(-13.5, 2.5), Vector2(-10.5, 3.0), Vector2(-16.0, 6.0)]


func hote_atelier() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4, "eye_color": 2})
	Jeu.state.day = 3
	Clock.hour = 10.0
	Jeu.state.eclats = Jeu.threshold(14)
	for id in ["banc", "lampadaire", "pousse_cerisier", "fl_tulipe_4"]:
		Jeu.state.reserve[id] = 4
	Settings.set_v("accueil", 3)
	await _start_state()
	await check("ile ouverte", main.share.open_island())
	main.player.teleport(Vector2(-7.0, 1.6), Vector2(0, 1))
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	await give_digest("depart")
	await until("chantier_ami", 240.0)
	await pause(1.0)
	await give_digest("chantier")
	flag("hauteurs", JSON.stringify(heights(SPOTS)))
	await check("sa falaise et son eau sont chez nous (%d, %d)" % [Jeu.monde.relief.size(), Jeu.monde.eau.size()], Jeu.monde.relief.size() > 30 and Jeu.monde.eau.size() > 10)
	await view(Vector2(-13.5, 9.5), 0.0, 12.0)
	await shot("vu_de_l_hote")
	await until("annule_ami", 120.0)
	await pause(1.0)
	await give_digest("annule")
	# maintenant l'hôte : pont, bâtiment déplacé, potager
	main.player.teleport(Vector2(-7.0, 1.6), Vector2(0, 1))
	Jeu.state.reserve.merge({"bois": 60, "caillou": 60, "argile": 40, "fibre": 30}, true)
	Jeu.state.songes = maxi(int(Jeu.state.songes), 900)
	var home: String = Db.habitants["truffe"].lieu
	main.chantier.open()
	main.chantier.start_building(home)
	var spot := Vector2(main.chantier.ghost.x, main.chantier.ghost.z)
	var turn: float = main.chantier.ghost.r
	main.chantier.close()
	await wait(playing, 5.0)
	log_line("maison proposee en %s" % spot)
	Jeu.monde.batiments[home] = {"b": home, "x": spot.x, "z": spot.y, "r": turn, "j": 0}
	main.batiments.put(home)
	main.walk.rebuild_area(spot, 8.0)
	main.share.hurry()
	await pause(1.0)
	await give_digest("boutique")
	Jeu.monde.batiments[home] = {"b": home, "x": spot.x + 0.5, "z": spot.y + 0.5, "r": turn, "j": 0}
	main.batiments.take_away(home)
	main.batiments.put(home)
	main.share.hurry()
	await give_digest("deplacee")
	# une fête : le décor posé sur la place se voit chez l'ami, et s'en va à la fin
	on_day(feast_day("lanternes"), 19.0)
	main.events._t = 0.0
	main.meteo.refresh()
	await check("la fete commence", await real_wait(func(): return main.events.here.get("id", "") == "lanternes", 8.0))
	main.share.hurry()
	await pause(0.5)
	flag("fete", JSON.stringify([main.events._deco.store.size(), main.events.center.x, main.events.center.y]))
	await until("fete_vue")
	on_day(Clock.today() + 1, 10.0)
	main.events._t = 0.0
	await real_wait(func(): return main.events.here.is_empty(), 8.0)
	main.share.hurry()
	flag("fete_finie")
	await until("rangee")
	flag("fin")
	await until("fini_ami1", 60.0)


func ami_atelier() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "eye_color": 1, "top": ["tee", 1]})
	Jeu.state.reserve = {}
	Jeu.state.eclats = 0
	Clock.tour = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await compare("depart")
	main.player.teleport(Vector2(-13.5, 8.5), Vector2(0, 1))
	main.cam.yaw = 0.0
	main.cam.snap()
	await pause(0.4)
	await press_icon("construire")
	await check("le mode construction s'ouvre", await wait(func(): return main.chantier.active, 4.0))
	await pause(0.8)
	await shot("chantier")
	var ch := main.chantier
	var stock := Jeu.in_stock("banc")
	await press_card("banc")
	await pause(0.3)
	await check("le banc de la reserve de l'ile suit le doigt", not ch.ghost.is_empty() and ch.ghost.item == "banc")
	await tap(_free_screen())
	await pause(0.4)
	var before := main.outside.store.size()
	await press_node(ch.ui._ok)
	await check("banc pose", main.outside.store.size() == before + 1)
	await press_node(ch.ui._no)
	await pause(0.3)
	await check("il en reste un de moins (%d)" % Jeu.in_stock("banc"), await real_wait(func(): return Jeu.in_stock("banc") == stock - 1, 6.0))
	# chemin, falaise, rampe, eau, colline
	await press_text("Modeler l'île")
	await pause(0.3)
	await press_icon("chemin")
	await pause(0.4)
	await press_card("chemin1")
	await draw_line_(Vector2(0.30, 0.52), Vector2(0.65, 0.55))
	await pause(0.3)
	await press_icon("falaise")
	await pause(0.4)
	await press_card("etage1")
	await pause(0.3)
	await draw_line_(Vector2(0.34, 0.24), Vector2(0.60, 0.22))
	await pause(0.6)
	await press_card("eau")
	await pause(0.3)
	await draw_line_(Vector2(0.56, 0.24), Vector2(0.62, 0.50))
	await pause(0.8)
	await shot("chantier_eau")
	await check("falaise et eau (%d, %d)" % [Jeu.monde.relief.size(), Jeu.monde.eau.size()], Jeu.monde.relief.size() > 30 and Jeu.monde.eau.size() > 10)
	await press_card("lever")
	await pause(0.2)
	var s := get_viewport().get_visible_rect().size
	touch(s * Vector2(0.24, 0.40), true)
	await pause(1.4)
	touch(s * Vector2(0.24, 0.40), false)
	await pause(0.5)
	flag("chantier_ami")
	await compare("chantier")
	var h: Array = JSON.parse_string(await until("hauteurs"))
	var mine := heights(SPOTS)
	await check("meme relief sous les pieds (%s / %s)" % [str(mine), str(h)], range(h.size()).all(func(k): return absf(float(h[k]) - mine[k]) < 0.03))
	# annuler ses propres gestes, l'un après l'autre
	var n := 0
	while ch.can_undo() and n < 12:
		ch.undo()
		n += 1
		await pause(0.25)
	await pause(0.6)
	flag("annule_ami", str(n))
	log_line("%d gestes annules" % n)
	await compare("annule")
	await check("aucun refus", not main.hud.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text.contains("n'a pas pu garder")))
	await press_text("Terminer")
	await wait(playing, 5.0)
	await compare("boutique")
	await compare("deplacee")
	var f: Array = JSON.parse_string(await until("fete"))
	await check("le decor de la fete (%d objets sur %d)" % [main.events._deco.store.size(), int(f[0])], int(f[0]) > 3 and await real_wait(func(): return main.events._deco.store.size() == int(f[0]), 10.0))
	await view(Vector2(f[1] + 0.4, f[2] + 4.6), 0.0, 9.0, 0.36)
	await pause(0.8)
	await shot("fete")
	await check("le soir tombe ici aussi (%s, %s)" % [Clock.label(), Saison.label()], Clock.hour >= 19.0 and Saison.of() == "automne")
	flag("fete_vue")
	await until("fete_finie")
	await check("le decor est range", await real_wait(func(): return main.events._deco.store.is_empty(), 10.0))
	flag("rangee")
	await until("fin")
	await shot("fin")
	main.share.go_back()
	await check("de retour", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))


# --- l'apparence de chacun -------------------------------------------------------------------------------------------------------

func hote_tenue() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4, "eye_color": 2})
	Jeu.state.day = 3
	Clock.hour = 10.0
	await _start_state()
	main.share.open_island()
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	await real_wait(func(): return friend() != null and friend().visible, 10.0)
	var a := friend()
	main.player.teleport(Vector2(-7.0, 1.0), Vector2(0, 1))
	flag("place")
	await until("pret")
	await pause(0.6)
	log_line("recu : %s" % str(a.look))
	log_line("montre : %s" % str(a.avatar.look))
	log_line("peau : %s" % str(a.avatar._skin_mat.get_shader_parameter("skin_color")))
	await check("la tenue affichee est la sienne", int(a.avatar.look.skin) == 6 and a.avatar.look.top == ["tee", 1])
	main.cam.yaw = 0.0
	main.cam.dist = 3.4
	main.cam.snap()
	await pause(0.5)
	await shot("cote_hote")
	flag("vu")
	await until("change")
	await real_wait(func(): return a.avatar.look.hat.size() == 2, 6.0)
	await pause(0.5)
	await shot("cote_hote_change")
	await check("le changement de tenue se voit (%s)" % str(a.avatar.look.hat), a.avatar.look.hat == ["paille", 0] or a.avatar.look.hat.size() == 2)
	flag("fini")


func ami_tenue() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "eye_color": 1, "top": ["tee", 1], "hat": []})
	Clock.tour = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	log_line("envoye : %s" % str(Jeu.state.look))
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await until("place")
	main.player.teleport(Vector2(-6.0, 1.0), Vector2(0, 1))
	main.cam.yaw = 0.0
	main.cam.dist = 3.4
	main.cam.snap()
	await pause(0.8)
	await shot("cote_ami")
	flag("pret")
	await until("vu")
	var hat: String = Db.wardrobe.items.filter(func(i): return i.slot == "hat")[2].id if Db.wardrobe.has("items") else "paille"
	Jeu.state.look.hat = [hat, 0]
	Jeu.state.look.hair_color = 5
	main.player.avatar.apply_look(Jeu.state.look)
	Jeu.look_changed.emit()
	flag("change")
	await until("fini")


# --- ce que chacun a le droit de faire ------------------------------------------------------------------------------------------------

func hote_droits() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.state.day = 3
	Clock.hour = 21.0
	Settings.set_v("accueil", 1)
	Jeu.state.reserve["lampadaire"] = 2
	await _start_state()
	# un potager à arroser, une lampe à éteindre
	var plot := main.outside.add({"i": "parcelle_rang", "x": -4.5, "z": 6.0, "r": 0.0})
	for k in 3:
		Jeu.monde.champs["%s:%d" % [plot, k]] = {"c": "salade", "g": 0.0, "j": 3}
		main.garden.refresh("%s:%d" % [plot, k])
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	var id: int = main.share.friends.keys()[0]
	await check("il ne peut que se promener", int(main.share.friends[id].droit) == 1)
	var before := JSON.stringify(Jeu.monde.pris) + JSON.stringify(Jeu.monde.champs)
	flag("promener")
	await until("promene")
	await check("il n'a rien pris, rien arrose", JSON.stringify(Jeu.monde.pris) + JSON.stringify(Jeu.monde.champs) == before)
	main.share.set_right(id, 2)
	flag("ramasser")
	await until("arrose")
	await pause(0.6)
	await check("le potager est arrose chez nous", Jeu.monde.champs.values().filter(func(c): return Potager.wet(c, Clock.tour)).size() >= 1)
	await until("lampe")
	await pause(0.6)
	var off: int = Jeu.monde.poses.values().filter(func(p): return p.get("off", false)).size()
	await check("il a eteint une lampe (%d)" % off, off >= 1)
	await until("bois")
	await check("l'arbre a donne du bois chez nous aussi (%s)" % str(Jeu.monde.pris.bois), Jeu.monde.pris.bois.size() == 1)
	await give_digest("droits")
	# raccompagné, puis revenu, puis bloqué
	main._open_friends()
	await pause(0.6)
	await press(func(b): return b.has_meta("retirer"), "retirer")
	await pause(0.5)
	await shot("raccompagner")
	await tap_tile("Raccompagner au ponton")
	await check("il est parti", await real_wait(func(): return main.share.friends.is_empty(), 10.0))
	await until("rentre_1")
	flag("reviens")
	await must("un ami arrive encore", await real_wait(func(): return main.share.company(), 60.0))
	id = main.share.friends.keys()[0]
	await check("son droit a ete retenu (%d)" % int(main.share.friends[id].droit), int(main.share.friends[id].droit) == 2)
	await until("arrive_2")
	main.share.kick(id, true)
	await until("rentre_2")
	flag("essaie")
	await until("bloque")
	await check("il n'entre plus", main.share.friends.is_empty())
	if main.panel == null:
		main._open_friends()
		await pause(0.3)
	await press_icon("fermer")
	await wait(playing, 5.0)
	main.share.close()
	main._open_friends("carnet")
	await pause(0.5)
	await shot("carnet_amis")
	await tap_tile(Settings.get_v("bloques")[0])
	await pause(0.3)
	await check("on peut lui rouvrir la porte", Settings.get_v("bloques").is_empty())
	flag("fini")


func ami_droits() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "top": ["tee", 1], "hat": []})
	Clock.tour = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await until("promener")
	await check("on ne peut que se promener", Jeu.right() == 1)
	var had := JSON.stringify(Jeu.state.bag)
	# ramasser au sol, arroser, secouer : tout est refusé avec un mot d'explication
	var i := find_item("")
	await reach(i)
	await act()
	await pause(0.8)
	await shot("refuse")
	await check("rien de ramasse (%s)" % i.kind, JSON.stringify(Jeu.state.bag) == had)
	var ch: Interactable = main.garden._acts.values()[0]
	await reach(ch)
	if main.current == ch:
		await act()
		await pause(1.0)
	await check("rien d'arrose", Jeu.monde.champs.values().filter(func(r): return Potager.wet(r, Clock.tour)).is_empty())
	flag("promene")
	await until("ramasser")
	await check("le droit de ramasser arrive", await real_wait(func(): return Jeu.right() == 2, 8.0))
	await wait(playing, 5.0)
	await reach(ch)
	await check("on peut arroser (%s)" % (main.current.label if main.current else "rien"), main.current == ch and ch.label == "Arroser")
	await act()
	await wait(playing, 6.0)
	await real_wait(func(): return Jeu.monde.champs.values().any(func(r): return Potager.wet(r, Clock.tour)), 6.0)
	flag("arrose")
	# une lampe
	var lamp: Interactable = null
	for k in main.outside._acts:
		for a in (main.outside._acts[k] if main.outside._acts[k] is Array else [main.outside._acts[k]]):
			if a is Interactable and a.kind == "lampe" and lamp == null:
				lamp = a
	if await check("une lampe est la", lamp != null):
		await reach(lamp)
		main._act(lamp)                  # un panneau tout proche pourrait passer devant
		await pause(0.6)
	flag("lampe")
	# couper du bois : la hache est à nous, l'arbre à lui
	var tree: Interactable = null
	for k in main.nature.trees:
		var t: Dictionary = Jeu.monde.arbres[k]
		if Vector2(t.x, t.z).distance_to(main.player.pos2()) < 16.0 and tree == null:
			tree = _tree_inter(k)
	if await check("un arbre est la", tree != null):
		await reach(tree)
		var wood := Jeu.count("bois")
		main._on_second("bois")
		await real_wait(func(): return Jeu.count("bois") > wood, 6.0)
		await check("du bois dans le sac (%d)" % (Jeu.count("bois") - wood), Jeu.count("bois") > wood)
	flag("bois")
	await wait(playing, 6.0)
	await compare("droits")
	await check("on est raccompagne", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
	flag("rentre_1")
	await until("reviens")
	var why := [""]
	main.share.failed.connect(func(t: String) -> void: why[0] = t)
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive encore", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	flag("arrive_2")
	await check("on est renvoye", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
	flag("rentre_2")
	await until("essaie")
	why[0] = ""
	main.share.join(_address(), int(c[1]), c[0])
	await real_wait(func(): return why[0] != "", 15.0)
	await check("la porte est fermee : %s" % why[0], why[0] != "" and main.share.role == "")
	flag("bloque")
	await until("fini")


func _tree_inter(id: String) -> Interactable:
	for c: Array in main.inter._cells.values():
		for i: Interactable in c:
			if i.kind == "arbre" and i.enabled and String(i.data.get("tree", "")) == id:
				return i
	return null


# --- arbres et trous, à deux ----------------------------------------------------------------------------------------------------------

func _cargo_list() -> String:
	## Ce que porte chaque arbre, dans un ordre qui ne dépend pas du téléphone.
	var out := []
	for id: String in main.nature.trees:
		var c := Array(main.pickups.cargo(id))
		c.sort()
		out.append("%s:%s" % [id, ",".join(PackedStringArray(c))])
	out.sort()
	return "\n".join(PackedStringArray(out))


func _shown() -> bool:
	## Ce qui pend aux arbres à l'écran est ce qu'ils portent.
	for id: String in main.nature.trees:
		var a := Array(main.pickups.cargo(id))
		var b: Array = main.pickups._hung.get(id, []).map(func(h: Array) -> String: return h[1])
		a.sort()
		b.sort()
		if a != b:
			return false
	return true


func _holes_list() -> String:
	var k: Array = main.digs._holes.keys().map(func(x: Variant) -> int: return int(x))
	k.sort()
	return str(k)


func hote_nature() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.state.day = 3
	Clock.hour = 22.0
	Jeu.state.minuit["jour"] = Clock.today()      # la lumière de minuit est déjà passée : sur un chemin, elle emporterait le joueur
	Jeu.state.eclats = Jeu.threshold(12)
	for t in ["pelle", "hache"]:
		if not Jeu.state.outils.has(t):
			Jeu.state.outils.append(t)
	Settings.set_v("accueil", 2)
	await _start_state()
	# un trampoline, pas loin
	var tramp := ""
	for t in 900:
		var q := main.player.pos2() + Vector2.from_angle(t * 2.4) * sqrt(t) * 0.7
		if main.outside.check("trampoline", q.x, q.y, 0.0) == "" and not main.walk.find_path(main.player.pos2(), q + Vector2(0, 1.7)).is_empty():
			tramp = main.outside.add({"i": "trampoline", "x": snappedf(q.x, 0.01), "z": snappedf(q.y, 0.01), "r": 0.0, "v": 1, "h": 0.0})
			break
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	await pause(1.0)
	flag("trampoline", tramp)
	var a: Ami = main.share.friends.values()[0].noeud
	var high := [0.0]
	await real_wait(func():
		high[0] = maxf(high[0], a.global_position.y - main.walk.height(a.global_position.x, a.global_position.z))
		return FileAccess.file_exists(common + "/rebondi.flag"), 30.0)
	await check("on voit l'ami rebondir (%.1f m de haut)" % high[0], high[0] > 1.2)
	# la nuit : poussière d'étoile comprise, les deux téléphones montrent les mêmes arbres
	var mine := _cargo_list()
	var his := await until("arbres_nuit")
	await check("la nuit, les memes choses pendent aux arbres sur les deux telephones", mine == his and "poussiere_etoile" in mine)
	flag("secoue")
	var shaken := await until("secoue_fini")
	await check("l'arbre secoue par l'ami est vide chez nous aussi", await real_wait(func(): return Jeu.monde.pris.fruits.has(shaken) and main.pickups.cargo(shaken).is_empty(), 6.0))
	await check("et plus rien n'y pend", await real_wait(func(): return not main.pickups._hung.has(shaken) and _shown(), 6.0))
	flag("a_nous")
	# il creuse : son trou se voit ici
	var k := int(await until("creuse"))
	await check("le trou de l'ami s'ouvre chez nous", await real_wait(func(): return main.digs._holes.has(k), 8.0))
	var h: Array = main.digs._holes[k]
	await check("on ne marche pas dedans", main.walk.blocked(Vector2(h[1].pos.x, h[1].pos.z), 0.1))
	main.player.teleport(Vector2(h[1].pos.x + 0.8, h[1].pos.z + 0.5), Vector2(-1, 0))
	await pause(0.5)
	await shot("trou_de_lami")
	# on le rebouche, il se referme chez lui
	await reach(h[1])
	main._act(h[1])                      # l'ami, tout près, passerait devant
	await pause(0.3)
	await wait(playing, 8.0)
	await check("rebouche ici", await real_wait(func(): return not main.digs._holes.has(k), 6.0))
	flag("rebouche")
	await until("referme")
	# à nous de creuser et de secouer : l'ami le voit
	var m: int = main.digs._marks.keys()[0]
	await reach(main.digs._marks[m][1])
	main._act(main.digs._marks[m][1])
	await wait(playing, 9.0)
	await check("notre trou est ouvert", main.digs._holes.has(m))
	var id := ""
	for t: String in main.nature.trees:
		if main.pickups.cargo(t).size() >= 2 and Vector2(Jeu.monde.arbres[t].x, Jeu.monde.arbres[t].z).distance_to(main.player.pos2()) < 30.0 and _tree_inter(t) != null:
			id = t
			break
	await reach(_tree_inter(id))
	main._act(_tree_inter(id))
	await wait(playing, 6.0)
	flag("hote_fini", "%d|%s" % [m, id])
	await until("ami_a_vu")
	# un nouveau tour : tout se referme, tout repousse, pareil partout
	Clock.rest()
	await pause(2.0)
	flag("matin", _cargo_list() + "#" + _holes_list())
	await until("fini", 60.0)


func ami_nature() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "top": ["tee", 1], "hat": []})
	Jeu.state.day = 5
	Jeu.state.minuit["jour"] = Clock.today()
	Jeu.state.eclats = Jeu.threshold(3)      # un autre niveau que l'hôte : sa poussière d'étoile ne doit pas dépendre du nôtre
	for t in ["pelle", "hache"]:
		if not Jeu.state.outils.has(t):
			Jeu.state.outils.append(t)
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await pause(1.5)
	var tramp := await until("trampoline")
	var tr: Interactable = main.outside._acts[tramp][0]
	await reach(tr)
	var from := main.player.pos2()
	main._act(tr)
	await pause(1.0)
	await wait(playing, 9.0)
	await check("on rebondit chez l'ami, et on revient", not main.player.locked and main.player.pos2().distance_to(from) < 0.3)
	flag("rebondi")
	await check("chaque arbre montre ce qu'il porte", _shown())
	flag("arbres_nuit", _cargo_list())
	await until("secoue")
	# le premier arbre à portée qui porte une étoile
	var id := ""
	var far := 1e9
	for t: String in main.pickups._stars:
		var d := Vector2(Jeu.monde.arbres[t].x, Jeu.monde.arbres[t].z).distance_to(main.player.pos2())
		if d < far and _tree_inter(t) != null and not main.walk.approach(main.player.pos2(), Vector2(Jeu.monde.arbres[t].x, Jeu.monde.arbres[t].z), 1.4).is_empty():
			far = d
			id = t
	var load := Array(main.pickups.cargo(id))
	var before := {}
	for x: String in load:
		before[x] = Jeu.count(x) + Jeu.stored(x)
	await reach(_tree_inter(id))
	main._act(_tree_inter(id))
	await wait(playing, 6.0)
	await pause(2.0)
	var got := []
	for x: String in before:
		var n: int = Jeu.count(x) + Jeu.stored(x) - int(before[x]) + main.pickups._fallen.filter(func(f: Array) -> bool: return is_instance_valid(f[0].data.node) and f[0].enabled and f[0].data.id == x).size()
		for k in n:
			got.append(x)
	load.sort()
	got.sort()
	await check("l'arbre secoue chez l'ami donne ce qu'il montrait (%s)" % [got], got == load and "poussiere_etoile" in got)
	flag("secoue_fini", id)
	# un arbre trop loin : l'hôte refuse, et rien ne tombe, ni ici ni là-bas
	var off := ""
	for t: String in main.nature.trees:
		if Vector2(Jeu.monde.arbres[t].x, Jeu.monde.arbres[t].z).distance_to(main.player.pos2()) > 14.0 and not main.pickups.cargo(t).is_empty():
			off = t
			break
	var no := await main.share.claim("fruits", off)
	await check("trop loin d'un arbre : refuse, et il garde ses fruits (%d)" % no, no == -1 and not main.pickups.cargo(off).is_empty())
	await until("a_nous")
	# creuser chez lui
	var k: int = main.digs._marks.keys()[0]
	await reach(main.digs._marks[k][1])
	await act()
	await wait(playing, 10.0)
	await check("on a creuse, le trou est la", await real_wait(func(): return main.digs._holes.has(k) and not main.digs._marks.has(k), 8.0))
	await shot("trou_chez_lui")
	flag("creuse", str(k))
	await until("rebouche")
	await check("il l'a rebouche : ferme ici aussi", await real_wait(func(): return not main.digs._holes.has(k), 8.0))
	flag("referme")
	var v := (await until("hote_fini", 120.0)).split("|")
	await check("son trou s'ouvre ici", await real_wait(func(): return main.digs._holes.has(int(v[0])), 8.0))
	await check("l'arbre qu'il a secoue est vide ici", await real_wait(func(): return main.pickups.cargo(v[1]).is_empty() and not main.pickups._hung.has(v[1]), 8.0))
	flag("ami_a_vu")
	var w := (await until("matin")).split("#")
	await check("au matin, les memes arbres et plus aucun trou (%s)" % _holes_list(), await real_wait(func(): return _cargo_list() == w[0] and _holes_list() == w[1] and main.digs._holes.is_empty(), 10.0))
	await check("chaque arbre montre encore ce qu'il porte", await real_wait(_shown, 6.0))
	main.share.close()
	await pause(1.0)
	flag("fini")


# --- nager et plonger à deux ---

func hote_nage() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.state.outfits.append(Plongee.SUIT)
	Settings.set_v("accueil", 2)
	await _start_state()
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	var a: Ami = main.share.friends.values()[0].noeud
	var n := int(await until("choisi"))
	await check("on voit l'ami nager, en combinaison", await real_wait(func(): return a.avatar.base_loop in ["swim", "float"] and String(a.avatar.look.top[0]) == Plongee.SUIT, 10.0))
	await check("la bulle est encore la", main.swim.where(n) != Vector2.INF)
	flag("vu")
	await until("plonge")
	await check("sa bulle disparait chez nous", main.swim.where(n) == Vector2.INF and Plongee.taken().has(n))
	await until("a_terre")
	await check("il a remis ses vetements", await real_wait(func(): return String(a.avatar.look.top[0]) == "tee", 6.0))
	var m: int = main.swim._spots.keys()[0]
	main.player.teleport(main.swim.where(m) + Vector2(0.3, 0.3), Vector2(-1, -1))
	await pause(0.6)
	main._act(main.swim._spots[m][0])
	await pause(0.5)
	await wait(playing, 8.0)
	await check("on plonge aussi", main.swim.where(m) == Vector2.INF)
	flag("a_nous", str(m))
	await until("fini", 60.0)


func ami_nage() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "top": ["tee", 1], "hat": []})
	Jeu.state.outfits.append(Plongee.SUIT)
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await pause(1.0)
	await check("seize bulles chez l'ami", main.swim._spots.size() == Plongee.PER_DAY)
	var n: int = main.swim._spots.keys()[-1]
	main.player.teleport(main.swim.where(n) + Vector2(0.3, 0.3), Vector2(-1, -1))
	await pause(0.6)
	await check("on nage", main.player.swimming)
	flag("choisi", str(n))
	await until("vu")
	var had: int = Jeu.state.bag.size()
	main._act(main.swim._spots[n][0])
	await pause(0.5)
	await wait(playing, 9.0)
	await check("on a remonte quelque chose", main.swim.where(n) == Vector2.INF and int(Jeu.state.stats.get("plongees", 0)) == 1 and Jeu.state.bag.size() > had)
	await pause(1.0)
	flag("plonge")
	main.player.teleport(Main.START)
	await pause(2.0)
	flag("a_terre")
	var m := int(await until("a_nous"))
	await check("la bulle de l'hote disparait ici", await real_wait(func(): return main.swim.where(m) == Vector2.INF, 8.0))
	main.share.close()
	await pause(1.0)
	flag("fini")


# --- la même histoire pour tous ---

func hote_avancee() -> void:
	## L'hôte a avancé seul sur l'île à plusieurs : outils, étapes, succès, histoires.
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.state.outils = ["hache", "pelle"]
	Jeu.state.succes = {"fleurs_plantees_1": 2} if Db.succes.has("fleurs_plantees_1") else {Db.succes.keys()[0]: 2}
	Jeu.state.stats["bois"] = 12
	for w in ["grisou", "neree", "quasar"]:
		Jeu.state.habitants[w] = {"etat": "installe", "jour": 1}
	Jeu.set_flag("rencontre_grisou")
	await _start_state()
	await real_wait(func(): return Guide.done_count() >= 3, 8.0)
	main.quests._day_requests()
	Missions.store().demandes.liste["grisou"] = {"objet": "pomme", "n": 2, "etat": "libre", "songes": 80}
	await check("ile ouverte, tout le monde peut construire", main.share.open_island() and main.share.welcome == 3)
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	await pause(1.0)
	flag("moment", JSON.stringify({"niveau": Jeu.level(), "outils": Jeu.state.outils, "suite": Guide.next(), "faites": Guide.done_count(), "quetes": Quetes.todo(), "succes": Jeu.state.succes.keys(), "songes": int(Jeu.state.songes)}))
	await until("arrive")
	# ce que l'ami réussit compte ici
	var e0 := int(Jeu.state.eclats)
	flag("a_toi")
	await until("a_fait")
	await check("sa canne est celle de l'ile", await real_wait(func(): return Jeu.has_tool("canne"), 8.0))
	await check("ses ventes comptent (%d)" % int(Jeu.state.stats.get("vendus", 0)), int(Jeu.state.stats.get("vendus", 0)) == 3)
	await check("l'etape « vendre » est cochee pour l'ile", await real_wait(func(): return Guide.store().has("vendre") and Guide.store().has("canne"), 12.0))
	await check("il a rencontre Neree : nous aussi", Jeu.flag("rencontre_neree"))
	await check("son poisson est au musee", Jeu.state.musee.has("p_truite"))
	await check("son banc est dans la reserve commune", Jeu.stored("banc") >= 1)
	await check("le service rendu a Grisou est note", Missions.store().demandes.liste.grisou.etat == "faite")
	await check("les eclats montent pour tous", int(Jeu.state.eclats) > e0)
	flag("vu")
	# à nous de réussir quelque chose
	await until("pret")
	Jeu.add_item("filet")
	Jeu.stat("achats_boutique")
	flag("a_nous")
	# il raconte n'importe quoi : rien ne passe
	var before := int(Jeu.state.eclats)
	await until("triche")
	await pause(1.0)
	await check("la triche ne passe pas (%d)" % (int(Jeu.state.eclats) - before), int(Jeu.state.eclats) - before <= 200 and not Jeu.state.outils.has("couronne") and not Jeu.state.stats.has("nimporte"))
	flag("fin")
	await until("rentre", 60.0)


func ami_avancee() -> void:
	## Il a sa partie solo, presque vide. Chez l'ami, il arrive au même moment que l'île.
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "top": ["tee", 1], "hat": []})
	Jeu.state.eclats = 5
	Jeu.state.outils = []
	Jeu.state.songes = 37
	Jeu.state.bag = [["pomme", 1]]
	Jeu.save_game()
	Jeu.has_save = true
	var c := (await until("code", 200.0)).split("|")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await pause(1.0)
	var m: Dictionary = JSON.parse_string(await until("moment"))
	await check("meme niveau (%d)" % Jeu.level(), Jeu.level() == int(m.niveau))
	await check("memes outils (%s)" % [Jeu.state.outils], Jeu.state.outils == m.outils)
	await check("meme etape (%s), %d faites" % [Guide.next(), Guide.done_count()], Guide.next() == m.suite and Guide.done_count() == int(m.faites))
	await check("memes quetes (%d)" % Quetes.todo().size(), Quetes.todo() == m.quetes)
	await check("memes succes", Jeu.state.succes.keys() == m.succes)
	await check("la quete s'affiche a l'ecran (%s)" % main.hud.goal.visible, Quetes.goal().t != "" and main.hud.goal.enabled)
	main.open_quests()
	await pause(0.6)
	await check("la page des quetes s'ouvre chez l'ami", main.panel is QuetesPanel)
	await shot("quetes_chez_l_ami")
	await press_icon("fermer")
	await wait(playing, 5.0)
	flag("arrive")
	await until("a_toi")
	var purse := int(Jeu.state.songes)
	Jeu.stat("vendus", 3)
	Jeu.add_item("canne")
	Jeu.set_flag("rencontre_neree")
	Jeu.add_item("p_truite", 1, true)
	await check("don au musee de l'ile", Musee.give("p_truite") and Jeu.visite.musee.has("p_truite"))
	Jeu.add_item("banc", 1, true)
	await check("le banc part dans la reserve commune", Jeu.in_stock("banc") >= 1 and int(Jeu.state.reserve.get("banc", 0)) == 0)
	Jeu.add_item("pomme", 2, true)
	await check("Grisou a besoin d'un service", Missions.offered("grisou") == "jour_grisou")
	main.quests.accept("jour_grisou")
	await check("service rendu", main.quests.finish("jour_grisou"))
	await pause(0.8)
	flag("a_fait")
	await until("vu")
	await check("l'etape est cochee ici aussi, avec sa recompense (%d)" % (int(Jeu.state.songes) - purse), await real_wait(func(): return Guide.store().has("vendre") and Guide.store().has("canne"), 10.0) and int(Jeu.state.songes) >= purse + 160)
	flag("pret")
	await until("a_nous")
	await check("le filet de l'hote sert a tous", await real_wait(func(): return Jeu.has_tool("filet"), 8.0))
	await check("l'etape faite par l'hote est cochee ici", await real_wait(func(): return Guide.store().has("meuble"), 10.0))
	main.share.link.send(1, Protocole.M.EXPLOIT, {"l": [["e", "", 999999], ["t", "nimporte", 5], ["o", "couronne", 1], ["z", "", 1], "bof", ["t", "bois", -4], ["m", "grisou_9", 2]]})
	main.share.link.send(1, Protocole.M.EXPLOIT, "rien")
	await pause(0.5)
	flag("triche")
	await until("fin")
	main.share.go_back()
	await check("retour au titre", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
	await check("le solo est reste comme avant (niveau %d, %d piécettes, %s)" % [Jeu.level(), int(Jeu.state.songes), Jeu.state.outils], Jeu.slot == "" and Jeu.level() == 1 and int(Jeu.state.songes) == 37 and Jeu.state.outils.is_empty() and Jeu.count("pomme") == 1 and Guide.done_count() == 0)
	flag("rentre")


# --- île créative ---

func _build(b: String, near_: Vector2) -> bool:
	## Pose un bâtiment en mode construction, sur la première place libre.
	await main._frames(1)
	if not main.chantier.open():
		return false
	main.chantier.ui.show_job("bati")
	await pause(0.5)
	if b == "boutique":
		await shot("batir")
	main.chantier.focus.global_position = main.world.ground_pos(near_.x, near_.y)
	main.chantier.start_building(b)
	await pause(0.3)
	var ok_ := main.chantier.confirm()
	if not ok_:
		log_line("    %s : %s" % [b, main.chantier.ghost.get("why", "?")])
	main.chantier.drop_ghost()
	main.chantier.close()
	await wait(playing, 5.0)
	return ok_


func hote_creatif() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.state.songes = 12
	Clock.tour = 9
	Jeu.save_game()
	Jeu.has_save = true
	await main._show_title()
	await pause(0.8)
	await press_text("Multijoueur")
	await pause(0.5)
	await tap_tile("Créer une partie privée")
	await pause(0.5)
	await shot("creer_deux_mondes")
	await tap_tile("Île créative")
	await must("l'ile creative est ouverte", await real_wait(func(): return main.share.hosting() and main.panel is AmisPanel, 90.0))
	await press_icon("fermer")
	await wait(playing, 5.0)
	await pause(0.5)
	await shot("ile_vide")
	await check("l'ile est vide : %d batiments, %d arbres, %d objets" % [Jeu.monde.batiments.size(), Jeu.monde.arbres.size(), Jeu.monde.poses.size()], Jeu.creative() and Jeu.monde.batiments.keys() == ["grand_port"] and Jeu.monde.arbres.is_empty() and Jeu.monde.poses.is_empty())
	await check("tout est debloque", Jeu.level() == Jeu.LEVEL_ALL and Jeu.has_tool("hache") and Jeu.in_stock("banc") == Jeu.PLENTY and Db.vehicules.keys().all(func(id: String) -> bool: return Vehicules.store().a.has(id)) and Quetes.todo().is_empty())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 160.0))
	await pause(0.8)
	await check("on pose la Boutique", await _build("boutique", Vector2(-10, 4)))
	await check("Grisou emmenage aussitot", await real_wait(func(): return main.folk.all.has("grisou") and Habitants.state("grisou") == "installe", 6.0))
	await shot("boutique_posee")
	flag("boutique")
	await until("musee")
	await check("le musee de l'ami est la", await real_wait(func(): return main.batiments.nodes.has("musee"), 10.0))
	await check("Quasar aussi", await real_wait(func(): return main.folk.all.has("quasar"), 6.0))
	await check("et la maison, avec son salon", await _build("maison", Vector2(-16, -3)))
	await give_digest("creative")
	# retirer un bâtiment : l'habitant s'en va
	main.chantier.open()
	await pause(0.3)
	main.chantier.pick("batiments", "boutique")
	main.chantier.store_ghost()
	main.chantier.close()
	await wait(playing, 5.0)
	await check("boutique retiree, Grisou est parti", await real_wait(func(): return not Jeu.monde.batiments.has("boutique") and not main.folk.all.has("grisou"), 6.0))
	flag("retiree")
	await until("vu_retiree")
	main.save()
	main.share.close()
	await main._back_to_title()
	await check("le solo n'a pas bouge (« %s », %d piecettes, jour %d)" % [Jeu.slot, int(Jeu.state.songes), int(Jeu.state.day)], Jeu.slot == "" and int(Jeu.state.songes) == 12 and int(Jeu.state.day) == 9 and not Jeu.creative())
	await check("l'ile creative est gardee", Jeu.peek("_creatif").size() > 0 and Jeu.peek("_commune").is_empty())


func ami_creatif() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "top": ["tee", 1], "hat": []})
	Jeu.state.eclats = 5
	Jeu.state.outils = []
	Jeu.save_game()
	Jeu.has_save = true
	var c := (await until("code", 240.0)).split("|")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await check("chez l'ami aussi tout est debloque", Jeu.creative() and Jeu.level() == Jeu.LEVEL_ALL and Jeu.right() == 3 and Jeu.in_stock("banc") == Jeu.PLENTY)
	await until("boutique")
	await check("sa Boutique apparait", await real_wait(func(): return main.batiments.nodes.has("boutique"), 10.0))
	await check("on pose le musee", await _build("musee", Vector2(6, 14)))
	main.chantier.open()
	await pause(0.3)
	for x: Array in [["banc", Vector2(-6, 6)], ["pousse_sapin", Vector2(-3, 9)], ["fontaine", Vector2(-2, 5)]]:
		if Db.items.has(x[0]):
			main.chantier.start(x[0])
			for k in 60:
				main.chantier._move_to(x[1] + Vector2.from_angle(k * 0.9) * (k * 0.12))
				if main.chantier.why() == "":
					break
			await check("on pose : %s" % x[0], main.chantier.confirm())
			main.chantier.drop_ghost()
	await check("la reserve ne diminue pas", Jeu.in_stock("banc") == Jeu.PLENTY)
	await shot("chantier_creatif")
	main.chantier.close()
	await wait(playing, 5.0)
	flag("musee")
	await compare("creative")
	await until("retiree")
	await check("la Boutique a disparu ici aussi", await real_wait(func(): return not main.batiments.nodes.has("boutique"), 8.0))
	flag("vu_retiree")
	# Mika s'en va : l'île créative reste allumée chez Zoé, puis elle rentre à son tour
	await check("l'ile creative reste ouverte sans son createur", await real_wait(func(): return main.share.role == "hote" and playing() and not Jeu.guest(), 90.0))
	await check("elle est toujours creative, avec ce que l'on a pose", Jeu.creative() and main.batiments.nodes.has("musee") and main.batiments.nodes.has("maison"))
	await main._back_to_title()
	await check("le solo est intact", main.mode == Main.Mode.TITRE and Jeu.slot == "" and Jeu.level() == 1 and Jeu.state.outils.is_empty())


# --- un village entier à visiter -----------------------------------------------------------------------------------------------------

func hote_village() -> void:
	Vitrine.prepare()
	Jeu.state.name = "Mika"
	Jeu.state.reserve["fauteuil_nuage"] = 1
	Jeu.state.reserve["banc"] = 3
	for id in Musee.members("poisson").slice(0, 6) + Musee.members("insecte").slice(0, 4) + Musee.members("fossile").slice(0, 3):
		Jeu.state.musee[id] = 1
	Settings.set_v("accueil", 3)
	Saison.force_meteo = "soleil"
	await _start_state()
	Clock.hour = 11.0
	main.folk.place_all()
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	flag("habitants", JSON.stringify([main.folk.all.size(), Jeu.monde.batiments.size(), Jeu.state.musee.size()]))
	await give_digest("village")
	var id: int = main.share.friends.keys()[0]
	# il fait les magasins, visite le musée ; nous, on vit notre vie dehors
	main.player.teleport(Vector2(-7.0, 1.6), Vector2(0, 1))
	var money := int(Jeu.state.songes)
	await until("magasin", 120.0)
	await check("ses achats ne touchent pas notre bourse", int(Jeu.state.songes) == money)
	await until("musee", 120.0)
	# à la maison : il pose un fauteuil, on change le papier peint
	main._enter_room_now("maison:salon")
	flag("salon")
	await until("fauteuil", 90.0)
	await real_wait(func(): return Jeu.monde.maison.pieces.salon.poses.values().any(func(p): return p.i == "fauteuil_nuage"), 8.0)
	await check("son fauteuil est dans notre salon", Jeu.monde.maison.pieces.salon.poses.values().any(func(p): return p.i == "fauteuil_nuage"))
	await pause(0.6)
	await shot("fauteuil_de_l_ami")
	Jeu.monde.maison.pieces.salon.papier = 4
	main.room.show_look(4, int(Jeu.monde.maison.pieces.salon.sol))
	main.share.hurry()
	flag("papier")
	await until("papier_vu")
	main._leave_room_now()
	await give_digest("maison")
	# le potager pousse pendant la nuit
	var k0: String = Jeu.monde.champs.keys()[0] if not Jeu.monde.champs.is_empty() else ""
	log_line("%d carres au potager" % Jeu.monde.champs.size())
	Clock.rest()
	main.share.hurry()
	await pause(1.0)
	await give_digest("matin")
	# la fête des lanternes : le décor se voit chez l'ami
	on_day(feast_day("lanternes"), 19.0)
	main.events._t = 0.0
	main.meteo.refresh()
	await check("la fete commence", await real_wait(func(): return main.events.here.get("id", "") == "lanternes", 8.0))
	main.share.hurry()
	flag("fete", JSON.stringify([main.events._deco.store.size(), main.events.center.x, main.events.center.y]))
	await until("fete_vue")
	flag("fin")
	await until("fini_ami1", 60.0)


func ami_village() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "top": ["tee", 1], "hat": []})
	Clock.tour = 5
	Jeu.state.songes = 3000
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	var t0 := Time.get_ticks_msec()
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	log_line("ile recue et construite en %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var h: Array = JSON.parse_string(await until("habitants"))
	await check("%d habitants, %d batiments" % [main.folk.all.size(), Jeu.monde.batiments.size()], main.folk.all.size() == int(h[0]) and Jeu.monde.batiments.size() == int(h[1]))
	await compare("village")
	await pause(1.0)
	await shot("village")
	await real_wait(func(): return main.folk.all.values().any(func(v): return v is Figurant and v.visible), 6.0)
	log_line("%d habitants visibles dehors" % main.folk.all.values().filter(func(v): return v.visible).size())
	await view(Vector2(-3.4, 4.5), 0.0)
	await shot("mairie")
	# la boutique : on achète avec ses propres songes
	await check("Grisou est derriere son comptoir", await keeper("boutique", Clock.hour))
	await shot("chez_grisou")
	await check("la boutique s'ouvre", await ask_keeper("Voir ta boutique") and main.panel is BoutiquePanel)
	await pause(0.4)
	await shot("boutique")
	var p := main.panel as BoutiquePanel
	if p:
		var goods := Commerce.today("boutique").filter(func(s): return int(s.reste) > 0)
		await check("des articles en vente (%d)" % goods.size(), goods.size() > 0)
		var money := int(Jeu.state.songes)
		p.choose(goods[0].id)
		await pause(0.3)
		await press_text("Acheter")
		await pause(0.3)
		await check("achete avec nos songes (%d, %s, %d)" % [money - int(Jeu.state.songes), goods[0].id, Jeu.total(goods[0].id)], int(Jeu.state.songes) < money and Jeu.total(goods[0].id) + Jeu.in_stock(goods[0].id) >= 1)
		await press_icon("fermer")
	await talk_through()
	await leave_shop()
	flag("magasin")
	# le musée de l'ami
	main._enter_room_now("musee")
	await pause(1.0)
	await check("ses pieces sont exposees (%d)" % Musee.shown().size(), Musee.shown().size() == int(h[2]))
	await shot("musee")
	await leave_shop()
	flag("musee")
	# le salon
	await until("salon")
	main._enter_room_now("maison:salon")
	await pause(0.8)
	await check("Mika est dans la piece", await real_wait(func(): return friend(1).visible, 6.0))
	await check("on peut decorer", main.chantier.open())
	await pause(0.5)
	main.chantier.start("fauteuil_nuage")
	var ok_ := false
	for x in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.0, -2.0]:
		for z in [0.5, 0.0, 1.0, -0.5, 1.5]:
			if not ok_:
				main.chantier._move_to(Vector2(x, z))
				ok_ = main.chantier.why() == ""
	await check("fauteuil pose", ok_ and main.chantier.confirm())
	main.chantier.drop_ghost()
	main.chantier.close()
	await wait(playing, 5.0)
	flag("fauteuil")
	await until("papier")
	await check("le nouveau papier peint", await real_wait(func(): return int(Jeu.monde.maison.pieces.salon.papier) == 4, 8.0))
	await pause(0.5)
	await shot("salon_papier")
	flag("papier_vu")
	main._leave_room_now()
	await compare("maison")
	await compare("matin")
	var f: Array = JSON.parse_string(await until("fete"))
	await check("le decor de la fete (%d objets)" % main.events._deco.store.size(), await real_wait(func(): return main.events._deco.store.size() == int(f[0]), 10.0))
	await view(Vector2(f[1] + 0.4, f[2] + 4.6), 0.0, 9.0, 0.36)
	await pause(0.8)
	await shot("fete")
	await check("il fait nuit ici aussi (%s)" % Clock.label(), Clock.hour >= 19.0)
	flag("fete_vue")
	await until("fin")
	main.share.go_back()
	await check("de retour", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
	Jeu.use_slot(Jeu.GUEST)
	await check("l'achat est note dans notre partie d'invite", int(Jeu.state.stats.get("depenses", 0)) > 0)
	Jeu.use_slot("")


# --- jouer ensemble : course, course sur roues, étoiles, concours ------------------------------------------------------------------------

func _run_race() -> void:
	## Court d'un anneau à l'autre, comme un joueur pressé.
	await real_wait(func(): return main.race.running and main.race._count <= 0.0, 20.0)
	var t0 := Time.get_ticks_msec()
	while main.race.running and Time.get_ticks_msec() - t0 < 150000 * slow:
		var k := main.race.next
		main.player.go_to(main.race._way[k])
		if not await wait(func(): return not main.race.running or main.race.next != k, 16.0):
			break


func _podium(n: String) -> Array:
	await check("le podium s'affiche (%s)" % n, await real_wait(func(): return main.panel is PodiumPanel, 240.0))
	if not main.panel is PodiumPanel:
		return []
	await pause(0.5)
	await shot("podium_" + n)
	var rows: Array = main.panel.data.r
	log_line("classement : " + str(rows.map(func(r): return "%s (%s)" % [r[1], r[2]])))
	await press_icon("fermer")
	await wait(playing, 5.0)
	return rows


func hote_jeux() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4, "eye_color": 2})
	Jeu.state.day = 3
	Clock.hour = 10.0
	await _start_state()
	main.share.open_island()
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("deux amis arrivent", await real_wait(func(): return main.share.players() == 3, 150.0))
	flag("tous_la")
	await until("pret_1")
	await until("pret_2")
	# personne ne veut : rien ne se passe
	main.games.propose("course")
	await check("invitation refusee par tous", await real_wait(func(): return main.games.step == "", 30.0) and not main.race.running)
	flag("course")
	await until("non_vu")
	# la course à pied, à trois, lancée au doigt
	main._open_friends()
	await pause(0.5)
	await press_text("Jouer ensemble")
	await pause(0.5)
	await shot("jouer_ensemble")
	await tap_tile("course")
	await check("la course part a trois", await real_wait(func(): return main.games.playing() and main.games.crew.size() == 3, 30.0))
	await real_wait(func(): return main.race.running and main.race._count <= 0.0, 20.0)
	await shot("course_depart")
	await _run_race()
	var r := await _podium("course")
	await check("trois joueurs classes", r.size() == 3 and r[0][3] <= r[1][3])
	flag("course_finie")
	await until("suite_1")
	await until("suite_2")
	# sur roues
	main.games.propose("roues")
	await real_wait(func(): return main.race.running and main.race._count <= 0.0, 40.0)
	await check("tout le monde roule (%s, %s)" % [main.player.ride.id, str(main.share.friends.values().map(func(f): return f.noeud.ride.id))], main.player.ride.id != "" and await real_wait(func(): return main.share.friends.values().all(func(f): return f.noeud.ride.id != ""), 5.0))
	await pause(1.0)
	await shot("course_roues")
	main.games.gave_up()
	main.race.stop("Une autre fois !")
	r = await _podium("roues")
	await check("abandonner met en dernier", r.size() == 3 and r[2][0] == 1)
	await check("on ne garde pas la planche pretee", main.player.ride.id == "")
	flag("roues_finies")
	await until("suite2_1")
	await until("suite2_2")
	# la chasse aux étoiles
	main.games.propose("etoiles")
	await check("les etoiles tombent", await real_wait(func(): return main.games.step == "jeu" and main.games._stars.size() > 15, 30.0))
	log_line("%d etoiles" % main.games._stars.size())
	flag("etoiles", str(main.games._stars.size()))
	await _hunt_stars(40.0)
	await shot("etoiles")
	main.games.left = minf(main.games.left, 4.0)
	r = await _podium("etoiles")
	var total := 0
	for x in r:
		total += int(String(x[2]).get_slice(" ", 0))
	await check("chaque etoile comptee une fois (%d)" % total, total > 4 and total <= 60)
	flag("etoiles_finies")
	await until("suite3_1")
	await until("suite3_2")
	# le concours de décoration
	var before: Dictionary = Jeu.monde.poses.duplicate(true)
	var stock := JSON.stringify(Jeu.state.reserve)
	main.games.propose("deco")
	await check("le concours commence", await real_wait(func(): return main.games.step == "coin", 30.0))
	main.player.teleport(Vector2(-13.5, 6.5), Vector2(0, 1))
	await shot("concours_coin")
	main.games.left = 1.0
	await check("la malle est ouverte", await real_wait(func(): return main.chantier.active and main.chantier.ui.tab == "malle", 20.0))
	await pause(0.6)
	await shot("concours_malle")
	flag("deco")
	var n := await _decorate(6)
	await check("%d objets poses dans notre coin" % n, n >= 4)
	await until("deco_1")
	await until("deco_2")
	await pause(0.8)
	var lent: Array = Jeu.monde.poses.values().filter(func(p): return p.has("pret"))
	await check("on voit ce que posent les autres (%d objets pretes)" % lent.size(), lent.size() >= n + 6)
	await shot("concours_decor")
	main.games.left = 0.5
	await _vote_all()
	r = await _podium("deco")
	await check("trois decors classes", r.size() == 3)
	await pause(1.0)
	await check("tout le materiel prete est reparti", not Jeu.monde.poses.values().any(func(p): return p.has("pret")) and _same_form(Jeu.monde.poses) == _same_form(before))
	await check("notre reserve n'a pas change", JSON.stringify(Jeu.state.reserve) == stock and Jeu.malle == null)
	flag("deco_finie")
	await give_digest("jeux")
	await until("fini_ami1", 60.0)


func _hunt_stars(seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while main.games.step == "jeu" and Time.get_ticks_msec() - t0 < seconds * 1000:
		var best := Vector2.INF
		for s in main.games._stars:
			if is_instance_valid(s[0]) and s[0].visible and (best == Vector2.INF or s[1].distance_to(main.player.pos2()) < best.distance_to(main.player.pos2())):
				best = s[1]
		if best == Vector2.INF:
			return
		main.player.go_to(best)
		await wait(func(): return main.games.step != "jeu" or main.player.pos2().distance_to(best) < 0.8, 8.0)


func _decorate(want: int) -> int:
	## Pose des objets de la malle un peu partout dans son coin.
	var c: Vector2 = main.chantier.fence.c
	var n := 0
	for id: String in Jeu.malle.keys():
		if n >= want:
			break
		main.chantier.start(id)
		var put := false
		for a in 24:
			if put:
				break
			main.chantier._move_to(c + Vector2.from_angle(a * 2.4) * (0.4 + a * 0.15))
			if main.chantier.ghost.get("ok", false):
				put = main.chantier.confirm()
		main.chantier.drop_ghost()
		if put:
			n += 1
		await pause(0.1)
	return n


func _vote_all() -> void:
	var seen := []
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 * slow and seen.size() < 3 and main.games.step in ["deco", "vote"]:
		if main.games.step == "vote" and not main.games.showing in seen:
			seen.append(main.games.showing)
			await pause(1.2)
			await shot("note_%d" % main.games.showing)
			if main.games.showing != main.games.me():
				await press(func(b): return b.has_meta("note") and int(b.get_meta("note")) == 1 + (main.games.showing + num) % 5, "noter")
		await get_tree().process_frame
	await check("trois coins regardes", seen.size() == 3)


func ami_jeux() -> void:
	state_of(["Zoé", "Noa"][num - 1], {"skin": 6 if num == 1 else 1, "hair": num + 1, "hair_color": num * 2, "top": [["tee", 1], ["pull", 0]][num - 1], "hat": []})
	Jeu.state.eclats = 0
	Clock.tour = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	await get_tree().create_timer(num * 0.6).timeout
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	if num == 1:                                                    # la partie à plusieurs a ses propres véhicules
		Jeu.state["vehicules"] = {"a": {"velo": 1}, "choix": "velo"}
	var mine := JSON.stringify(Jeu.state.reserve)                  # une parcelle offerte au départ
	await until("tous_la")
	flag("pret_%d" % num)
	await check("une invitation arrive", await real_wait(func(): return main.panel is Question, 20.0))
	await pause(0.4)
	if num == 1:
		await shot("invitation")
	await press_text("Pas cette fois")
	await wait(playing, 5.0)
	await until("course")
	if num == 1:
		flag("non_vu")
	await real_wait(func(): return main.panel is Question, 40.0)
	await pause(0.3)
	await press_text("Je joue !")
	await check("on est au depart", await real_wait(func(): return main.race.running, 30.0))
	if num == 1:
		await real_wait(func(): return main.race._count <= 0.0, 20.0)
		await shot("course_depart")
	await _run_race()
	await _podium("course")
	flag("suite_%d" % num)
	await until("course_finie")
	await real_wait(func(): return main.panel is Question, 40.0)
	await pause(0.3)
	await press_text("Je joue !")
	await real_wait(func(): return main.race.running and main.race._count <= 0.0, 40.0)
	await check("sur roues (%s)" % main.player.ride.id, main.player.ride.id == ("velo" if num == 1 else "skateboard"))
	await _run_race()
	await _podium("roues")
	await check("a pied apres la course", main.player.ride.id == "")
	flag("suite2_%d" % num)
	await until("roues_finies")
	await real_wait(func(): return main.panel is Question, 40.0)
	await pause(0.3)
	await press_text("Je joue !")
	await real_wait(func(): return main.games.step == "jeu" and main.games._stars.size() > 0, 30.0)
	await check("memes etoiles que l'hote", main.games._stars.size() == int(await until("etoiles")))
	await _hunt_stars(60.0)
	if num == 1:
		await shot("etoiles")
	await _podium("etoiles")
	flag("suite3_%d" % num)
	await until("etoiles_finies")
	await real_wait(func(): return main.panel is Question, 40.0)
	await pause(0.3)
	await press_text("Je joue !")
	await real_wait(func(): return main.games.step == "coin", 30.0)
	main.player.teleport([Vector2(-22.0, 13.0), Vector2(3.0, 9.5)][num - 1], Vector2(0, 1))
	main.games.left = 1.0
	await check("notre malle est ouverte, meme sans droit de construire (%d)" % Jeu.right(), await real_wait(func(): return main.chantier.active and main.chantier.ui.tab == "malle", 30.0) and Jeu.right() == 2)
	await until("deco")
	var n := await _decorate(6)
	await check("%d objets poses" % n, n >= 3)
	# hors de son coin : refusé ici, et chez l'hôte aussi
	var id: String = Jeu.malle.keys()[0]
	main.chantier.start(id)
	main.chantier._move_to(main.chantier.fence.c + Vector2(9.0, 0.0))
	await check("pas en dehors de son coin", not main.chantier.confirm())
	main.chantier.drop_ghost()
	if num == 2:
		main.share.link.send(1, Protocole.M.BATIR, {"poses": {"zz1": {"i": id, "x": 30.0, "z": 5.0, "r": 0.0, "pret": main.share.me}, "zz2": {"i": id, "x": main.chantier.fence.c.x, "z": main.chantier.fence.c.y, "r": 0.0, "pret": 1}}})
	await pause(0.5)
	flag("deco_%d" % num)
	await real_wait(func(): return main.games.step == "vote", 60.0)
	await _vote_all()
	await _podium("deco")
	await until("deco_finie")
	if num == 1:
		await compare("jeux")
	await check("notre reserve n'a pas change (%s)" % [Jeu.state.reserve], Jeu.malle == null and main.chantier.fence.is_empty() and JSON.stringify(Jeu.state.reserve) == mine)



# --- un jeu interrompu : rien ne doit rester en travers -----------------------------------------------------------------------------------

func hote_arret() -> void:
	state_of("Mika", {"skin": 3, "hair": 5})
	Jeu.state.day = 3
	Jeu.state.flags["camp_plie"] = true   # sinon, Aubin nous donne son campement pendant l'essai, et l'île n'est plus « comme avant »
	Clock.hour = 10.0
	await _start_state()
	main.share.open_island()
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	var poses := _same_form(Jeu.monde.poses)
	# 1. l'ami part en pleine course
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("la_1")
	main.games.propose("course")
	await check("course lancee", await real_wait(func(): return main.race.running and main.race._count <= 0.0, 40.0))
	flag("pars_1")
	await check("il est parti : la course s'arrete", await real_wait(func(): return main.share.friends.is_empty() and main.games.step == "" and not main.race.running, 20.0))
	await check("on peut de nouveau marcher", await wait(playing, 5.0) and not main.player.locked)
	# 2. il part en plein concours : tout le matériel prêté disparaît
	await must("un ami arrive encore", await real_wait(func(): return main.share.company(), 120.0))
	await until("la_2")
	main.games.propose("deco")
	await real_wait(func(): return main.games.step == "coin", 40.0)
	main.player.teleport(Vector2(-13.5, 6.5), Vector2(0, 1))
	main.games.left = 1.0
	await real_wait(func(): return main.chantier.active, 20.0)
	await _decorate(3)
	await until("pose_2")
	await pause(0.6)
	await check("du materiel prete est sur l'ile", Jeu.monde.poses.values().filter(func(p): return p.has("pret")).size() >= 4)
	flag("pars_2")
	await check("le concours s'arrete", await real_wait(func(): return main.games.step == "" and not main.chantier.active, 20.0))
	await pause(0.6)
	await check("l'ile est comme avant", _same_form(Jeu.monde.poses) == poses and Jeu.malle == null and main.chantier.fence.is_empty())
	log_line("malle %s, cloture %s" % [Jeu.malle, main.chantier.fence])
	_unlike(poses, _same_form(Jeu.monde.poses))
	await wait(playing, 5.0)
	# 3. l'hôte ferme son île pendant la chasse aux étoiles
	await must("un ami arrive une derniere fois", await real_wait(func(): return main.share.company(), 120.0))
	await until("la_3")
	main.games.propose("etoiles")
	await check("chasse lancee", await real_wait(func(): return main.games.step == "jeu" and main.games._stars.size() > 5, 40.0))
	await until("chasse")
	main.share.close()
	await check("plus d'etoiles, plus de jeu", main.games.step == "" and main.games._stars.is_empty() and main.games.crew.is_empty())
	# 4. un objet prêté oublié dans une sauvegarde repart au chargement
	Jeu.monde.poses["oubli"] = {"i": "banc", "x": -12.0, "z": 6.0, "r": 0.0, "pret": 1}
	Jeu.save_game()
	Jeu.load_game()
	await main.load_island()
	await check("l'objet oublie est reparti", _same_form(Jeu.monde.poses) == poses)
	await until("fini_ami1", 60.0)


func ami_arret() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "top": ["tee", 1], "hat": []})
	Clock.tour = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	for turn in [1, 2, 3]:
		main.share.join(_address(), int(c[1]), c[0])
		await must("arrive (%d)" % turn, await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
		flag("la_%d" % turn)
		await real_wait(func(): return main.panel is Question, 30.0)
		await pause(0.3)
		await press_text("Je joue !")
		match turn:
			1:
				await real_wait(func(): return main.race.running and main.race._count <= 0.0, 30.0)
				await until("pars_1")
				main.share.go_back()
			2:
				await real_wait(func(): return main.games.step == "coin", 30.0)
				main.player.teleport(Vector2(3.0, 9.5), Vector2(0, 1))
				main.games.left = 1.0
				await real_wait(func(): return main.chantier.active, 30.0)
				await _decorate(3)
				await pause(0.5)
				flag("pose_2")
				await until("pars_2")
				main.share.go_back()
			3:
				await real_wait(func(): return main.games.step == "jeu" and main.games._stars.size() > 5, 30.0)
				await pause(0.5)
				flag("chasse")
		await check("rentre (%d)" % turn, await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
		await check("plus rien du jeu (%d)" % turn, main.games.step == "" and not main.race.running and Jeu.malle == null and main.games._stars.is_empty() and not main.chantier.active)


# --- deux joueurs au hasard sur la même île ---------------------------------------------------------------------------------------

const ENSEMBLE := ["Retour à l'écran", "Oui, larguez", "Rentrer", "Quitter", "Fermer", "Refermer", "Raccompagner", "Bloquer", "Revenir au menu", "Partir", "Effacer", "Toucher encore", "Copier", "Reprendre une copie", "Remplacer", "Créer une", "Rejoindre", "Continuer l'île", "Nouvelle", "Nouveau rêve", "Se promener", "Multijoueur local", "Oui, on y va", "Prendre la mer", "Monter dans le train", "Rêver"]


func _random_play(seconds: float) -> void:
	## Touche à tout pendant un moment, puis revient les mains libres, dehors.
	forbidden = ENSEMBLE + JAMAIS
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	var texts := []
	while Time.get_ticks_msec() < end and main.share.role != "":
		await one()
		if main.panel is AmisPanel or main.panel is AmiPanel or main.panel is ReglagesPanel:
			main.panel.close()           # c'est là que l'on se sépare : un doigt perdu y mettrait fin à l'essai
			await pause(0.5)
		if main.share.stage != "joue" and main.share.role == "ami" or main.share.role == "":
			for l: Label in main.layer.find_children("*", "Label", true, false):
				if l.is_visible_in_tree() and l.text.length() > 8 and not texts.has(l.text):
					texts.append(l.text)
	if not texts.is_empty():
		log_line("SEPARES (etape %s) apres « %s » : %s" % [main.share.stage, _last, texts.slice(0, 12)])
	for k in 24:
		if playing() and main.panel == null and not main.chantier.active and not main.inside and not main.player.sitting and not main.box.is_open():
			break
		if main.box.is_open():
			var opts := usable().filter(func(b: Bouton) -> bool: return main.box.is_ancestor_of(b))
			if opts.size() > 0:
				await press_node(opts[-1])
			else:
				main.box.tap()
		elif main.chantier.active:
			main.chantier.drop_ghost()
			main.chantier.close()
		elif main.panel is Panneau:
			main.panel.close()
		elif main.inside and playing():
			main._leave_room_now()
		elif main.player.sitting and playing():
			main._stand_up()
		await pause(0.6)
	log_line("%d gestes, dernier : %s" % [acts, _last])


func hote_hasard() -> void:
	Vitrine.prepare()
	Jeu.state.name = "Mika"
	Jeu.state.reserve["banc"] = 9
	Jeu.state.reserve["lampadaire"] = 9
	Settings.set_v("accueil", 3)
	await _start_state()
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("les amis arrivent", await real_wait(func(): return main.share.players() == 1 + guests, 150.0))
	rng.seed = int(Time.get_unix_time_from_system()) % 99991
	log_line("graine %d" % rng.seed)
	for turn in 4:
		flag("tour%d" % turn)
		await _random_play(45.0)
		await check("les amis sont toujours la (tour %d)" % turn, main.share.players() == 1 + guests)
		for k in guests:
			await until("pause%d_%d" % [turn, k + 1], 120.0)
		await give_digest("hasard%d" % turn)
		for k in guests:
			await until("vu%d_%d" % [turn, k + 1], 120.0)
	# l'hôte revient au menu : on lui demande confirmation, puis l'ami rentre chez lui
	await wait(playing, 10.0)
	main._open_settings()
	await pause(0.7)
	await press_text("Partie")
	await pause(0.4)
	await press_text("Retour à l'écran titre")
	await pause(0.6)
	await check("revenir au menu demande confirmation", main.share.company() and main.mode != Main.Mode.TITRE and button(func(b: Bouton) -> bool: return b.text.begins_with("Toucher encore : tes amis")) != null)
	await press_text("Toucher encore : tes amis rentreront")
	await check("puis l'hote est au titre", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
	for k in guests:
		await until("fini_ami%d" % (k + 1), 90.0)


func ami_hasard() -> void:
	state_of(["Zoé", "Noé", "Lila", "Sami"][num - 1], {"skin": 6 - num, "hair": 2 + num, "hair_color": num, "top": ["tee", 1], "hat": []})
	Jeu.state.songes = 30000
	Jeu.state.eclats = Jeu.threshold(20)
	Jeu.state.outils = ["hache", "pelle", "arrosoir", "canne", "pioche", "filet"]
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	rng.seed = num * 100000 + int(Time.get_unix_time_from_system()) % 99991
	log_line("graine %d" % rng.seed)
	for turn in 4:
		await until("tour%d" % turn, 200.0)
		await _random_play(45.0)
		await check("toujours chez l'ami (tour %d)" % turn, main.share.role == "ami" and main.share.stage == "joue")
		flag("pause%d_%d" % [turn, num])
		await compare("hasard%d" % turn)
		flag("vu%d_%d" % [turn, num])
	await check("l'hote s'en va : de retour chez soi", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))


# --- la grande ville : on s'y retrouve sans code, et elle continue quand celui qui l'animait rentre chez lui -------------------

func _in_town(nom: String, look: Dictionary, money := 900) -> void:
	## Une partie déjà avancée, puis le paquebot.
	state_of(nom, look)
	Jeu.state.eclats = Jeu.threshold(12)
	Jeu.state.songes = money
	Jeu.add_item("pomme", 4, true)
	Settings.set_v("bloques", [])
	Relais.address = relay
	Settings.set_v("ville_internet", relay != "")
	Settings.set_v("ville_internet_vu", true)
	Assemblee.anywhere = relay == ""
	await _start_state()


func _embark() -> void:
	await main.city.go()
	await must("arrive en ville", await real_wait(func(): return Jeu.in_town() and playing(), 120.0))


func _see(nom: String) -> Ami:
	for f: Dictionary in main.share.friends.values():
		if f.nom == nom and f.get("noeud"):
			return f.noeud
	return null


func _crowd() -> String:
	## Où sont les habitants, vus d'ici : « nom:x:z » pour ceux qui sont dehors.
	var out := PackedStringArray()
	for w: String in main.folk.all:
		var v: Villager = main.folk.all[w]
		if v is Voisin and not (v as Voisin).away and v.visible:
			out.append("%s:%.1f:%.1f" % [w, v.pos2().x, v.pos2().y])
	return "|".join(out)


func _same_crowd(other: String) -> Array:
	## [communs, écart moyen] avec la foule vue par un autre téléphone.
	var n := 0
	var d := 0.0
	for x in other.split("|", false):
		var p := x.split(":")
		var v: Villager = main.folk.all.get(p[0])
		if v and v.visible:
			n += 1
			d += v.pos2().distance_to(Vector2(float(p[1]), float(p[2])))
	return [n, d / maxf(n, 1.0)]


func hote_ville() -> void:
	## Mika arrive en premier : son téléphone anime la ville. Puis il rentre, et revient en simple visiteur.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	await _embark()
	var s := main.share
	await check("personne d'autre : ce telephone anime la ville", await real_wait(func(): return s.role == "hote" and s.town.step == "anime", 12.0))
	await check("les habitants vivent ici", main.folk.all.values().filter(func(v: Villager) -> bool: return v is Voisin and not v is Figurant).size() == 22)
	main.player.teleport(Vector2(0, 21), Vector2(0, -1))
	flag("a_en_ville")
	await must("deux joueurs nous rejoignent sans code", await real_wait(func(): return s.players() == 3, 150.0))
	await check("on les voit", await real_wait(func(): return _see("Zoé") != null and _see("Léo") != null and _see("Zoé").visible and _see("Léo").visible, 8.0))
	await until("b_place")
	await check("Zoe est au bon endroit", await real_wait(func(): return _see("Zoé").pos2().distance_to(Vector2(2.0, 20.0)) < 0.6, 6.0))
	flag("foule", _crowd() + "#%.3f" % Clock.hour)
	await until("b_foule")
	await until("c_foule")
	# un geste, une phrase
	main.player.avatar.play_action("wave")
	flag("geste")
	await until("c_dit")
	await check("Leo a parle : %s" % _see("Léo").words, await real_wait(func(): return _see("Léo").words == Partage.PHRASES[17], 6.0))
	if DisplayServer.get_name() != "headless":
		# avec un écran : ce que voit un joueur, et ce qu'il peut faire
		main.cam.pitch = 0.22
		main.cam.dist = 7.0
		main.cam.snap()
		await pause(0.6)
		await shot("ville_a_trois")
		main._open_friends()
		await pause(0.8)
		await shot("ville_joueurs")
		await press_icon("fermer")
		await wait(playing, 5.0)
	await check("en ville, pas de texte libre", s.say(-1, "Bonjour toi") != "")
	# un habitant à qui l'on parle s'arrête
	var who := await until("parle")
	await check("%s ecoute Zoe" % who, await real_wait(func(): return main.folk.all[who].mode == Villager.Mode.TALKING, 5.0))
	flag("vu_parle")
	await until("cadeau_fait")
	await check("la partie de chacun est a soi", Jeu.level() == 12 and int(Jeu.state.songes) in range(900, 1300) and Jeu.state.world.batiments.has("maison"))
	# il rentre chez lui
	flag("a_part")
	await main.city.leave()
	await real_wait(func(): return not Jeu.in_town() and playing(), 60.0)
	await check("de retour chez soi, la liaison est fermee", s.role == "" and not s.town.on and not Jeu.in_town())
	await check("mon horloge n'a pas saute (%.1f h, tour %d)" % [Clock.hour, Clock.tour], Clock.hour < 14.0 and Clock.tour <= 3)
	await until("releve")
	# et il revient
	await _embark()
	await check("la ville a continue : on la rejoint", await real_wait(func(): return s.role == "ami" and s.stage == "joue" and s.players() == 3, 20.0))
	await check("les habitants suivent l'autre telephone", main.folk.all.values().filter(func(v: Villager) -> bool: return v is Figurant).size() >= 20)
	flag("a_revenu")
	await until("fin", 120.0)


func ami_ville() -> void:
	var s := main.share
	if num == 1:
		await _in_town("Zoé", {"skin": 1, "hair": 2})
	else:
		await _in_town("Léo", {"skin": 5, "hair": 7})
	await until("a_en_ville", 200.0)
	if num == 2:
		await until("b_en_ville", 200.0)
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return s.role == "ami" and s.stage == "joue", 20.0))
	flag("b_en_ville" if num == 1 else "c_en_ville")
	await check("on voit Mika", await real_wait(func(): return _see("Mika") != null and _see("Mika").visible, 8.0))
	await until("c_en_ville", 200.0)
	await check("nous sommes trois", await real_wait(func(): return s.players() == 3, 10.0))
	await check("ma partie est la mienne", not Jeu.guest() and Jeu.state.name in ["Zoé", "Léo"] and Jeu.state.world.batiments.has("maison"))
	main.player.teleport(Vector2(2.0, 20.0) if num == 1 else Vector2(-2.0, 20.0), Vector2(0, -1))
	flag("b_place" if num == 1 else "c_place")
	var told := await until("foule")
	var m := _same_crowd(told.get_slice("#", 0))
	await check("les memes habitants, aux memes endroits (%d, %.1f m)" % [m[0], m[1]], int(m[0]) >= 4 and float(m[1]) < 6.0)
	await check("la meme heure (%.2f)" % Clock.hour, absf(Clock.hour - float(told.get_slice("#", 1))) < 0.4)
	flag("b_foule" if num == 1 else "c_foule")
	await until("geste")
	if num == 2:
		s.say(17)
		flag("c_dit")
		await until("vu_parle")
		await until("cadeau")
		await check("un cadeau de Zoe", await real_wait(func(): return Jeu.count("pomme") == 7, 10.0))
		flag("cadeau_recu")
	else:
		# on parle à un habitant : chez Mika, il s'arrête aussi
		var v: Figurant = null
		for w: String in main.folk.all:
			var o: Villager = main.folk.all[w]
			if o is Figurant and o.visible and not (o as Figurant).is_sleeping():
				v = o
		await must("quelqu'un a qui parler", v != null)
		main.player.teleport(v.pos2() + Vector2(0.9, 0.6))
		v.begin_talk()
		flag("parle", v.id)
		await until("vu_parle")
		v.end_talk()
		var leo := 0
		for k: int in s.friends:
			if s.friends[k].nom == "Léo":
				leo = k
		await check("on peut offrir et echanger", s.town.can_trade(leo))
		s._trades.gift(leo, "pomme", 3)
		flag("cadeau")
		await until("cadeau_recu")
		await check("mon sac a trois pommes de moins", await real_wait(func(): return Jeu.count("pomme") == 1 and Jeu.state.get("en_route", {}).is_empty(), 10.0))
		flag("cadeau_fait")
	# Mika rentre chez lui : la ville continue
	await until("a_part")
	if num == 1:
		await check("Zoe prend la suite", await real_wait(func(): return s.role == "hote" and s.town.step == "anime", 60.0))
		await check("Leo la retrouve", await real_wait(func(): return s.players() == 2 and _see("Léo") != null, 20.0))
		await check("les habitants vivent maintenant ici", await real_wait(func(): return main.folk.all.values().filter(func(v: Villager) -> bool: return v is Voisin and not v is Figurant).size() == 22, 8.0))
		flag("releve")
	else:
		await check("Leo retrouve Zoe", await real_wait(func(): return s.role == "ami" and s.stage == "joue" and s.host_name == "Zoé", 80.0))
	await until("a_revenu", 200.0)
	await check("Mika est revenu", await real_wait(func(): return s.players() == 3 and _see("Mika") != null, 15.0))
	flag("trois_%d" % num)
	await until("trois_%d" % (3 - num))
	# « ne plus voir ce joueur »
	if num == 1:
		for k: int in s.friends.keys():
			if s.friends[k].nom == "Léo":
				s.town.vanish(k)
		await check("Leo a disparu pour Zoe", await real_wait(func(): return _see("Léo") == null and _see("Mika") != null, 5.0))
		await pause(12.0)
		await check("et il ne revient pas", _see("Léo") == null and s.role == "hote")
	else:
		await check("Leo ne voit plus Zoe", await real_wait(func(): return _see("Zoé") == null, 15.0))
		await check("il anime sa propre ville", await real_wait(func(): return s.role == "hote" and s.town.step == "anime", 20.0))
		await pause(9.0)
		await check("sans rejoindre celle de Zoe", s.role == "hote" and _see("Zoé") == null)
	flag("fin_%d" % num)
	await until("fin_%d" % (3 - num))
	flag("fin")


# --- la récré, à deux -----------------------------------------------------------------------------------------------------------------

func _open_kiosk(g: String, join: String, against := false) -> void:
	## Devant le comptoir, avec la vraie fenêtre : ouvrir une partie, ou rejoindre celle de quelqu'un.
	var r := main.recess
	await real_wait(playing, 15.0)
	main.player.teleport(Vector2(main.walk.nearest_free(Recre.door())), Vector2(-0.3, -1))
	await pause(0.3)
	if join != "":
		await check("on voit que %s attend du monde" % join, await real_wait(func(): return not r.offer().is_empty() and r._name(r.offer().id) == join and r.offer().g == g, 40.0))
	r.open()
	await real_wait(func(): return main.panel is RecrePanel, 5.0)
	var p := main.panel as RecrePanel
	if p == null:
		return
	if join != "":
		await check("la fenetre propose de rejoindre %s" % join, p._wait != null and p._wait.text == "Rejoindre " + join and not p._go.visible)
	else:
		p.what = g
		p.rank = 0
		p.against = against
		p._refresh()
	p._wait.pressed.emit()
	await check("on attend au kiosque", await real_wait(func(): return r.step == "attente" and r.room.g == g, 6.0))


func hote_recre() -> void:
	## Mika anime la ville. Il cherche Zoé ; puis c'est Zoé qui mène les fanions, et Mika la bataille des couleurs, l'un contre l'autre.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	flag("a_en_ville")
	await must("Zoe arrive en ville", await real_wait(func(): return main.share.players() == 2, 150.0))
	var r := main.recess
	var zoe: int = main.share.friends.keys()[0]
	# --- cache-cache
	await _open_kiosk("cherche", "")
	flag("a_ouvre")
	await check("Zoe s'inscrit", await real_wait(func(): return zoe in r.room.get("eq", []), 30.0))
	await check("son nom est sur la carte", r._wait_ui != null and r._wait_ui._who.text.contains("Zoé") and r._wait_ui._go.visible)
	r._wait_ui.start.emit()
	await must("la partie commence", await real_wait(func(): return r.step == "jeu" and r.game is CacheCache, 20.0))
	var c := r.game as CacheCache
	await check("Mika cherche, Zoe et quatre habitants se cachent", c.seeking and c.crew == [1, zoe] and c.hiders().size() == 4 and c.total() == 5)
	await check("elle s'est cachee", await real_wait(func(): return int(c.where.get(zoe, -1)) >= 0, 25.0))
	await check("on ne la voit plus", await real_wait(func(): return _see("Zoé") != null and _see("Zoé").aside and not _see("Zoé").avatar.visible, 5.0))
	await real_wait(func(): return c.count <= 0.0, 25.0)
	await pause(0.5)
	await _look_in(c, c.where[zoe])
	await check("Mika la trouve", await real_wait(func(): return c.out.has(zoe) and c.found == 1, 6.0))
	for o: Copain in c.hiders():
		await real_wait(func(): return c._busy <= 0.0, 3.0)
		await _look_in(c, o.job.n)
		await real_wait(func(): return o.job.trouve, 3.0)
	await check("tout le monde est trouve", await real_wait(func(): return main.panel is ConcertPanel, 15.0) and int(Jeu.state.stats.get("recres_amis", 0)) == 1)
	flag("a_fini_1")
	await until("b_fini_1", 60.0)
	main.panel.close()
	await real_wait(func(): return playing() and r.step == "", 12.0)
	# --- les fanions, menés par Zoé
	await until("b_ouvre", 60.0)
	await _open_kiosk("fanions", "Zoé")
	await must("Zoe donne le depart, les fanions commencent", await real_wait(func(): return r.step == "jeu" and r.game is Fanions, 60.0))
	var f := r.game as Fanions
	await check("c'est Zoe qui mene ; on est face a face", not f.boss and f.side == 1 and int(f.sides[zoe]) == 0 and f.pals.size() == 4)
	await pause(3.0)
	var there := str_to_var(await until("b_places", 30.0)) as Array
	var worst := 0.0
	if there != null and there.size() == f.pals.size():
		for k in there.size():
			worst = maxf(worst, (there[k] as Vector2).distance_to(f.pals[k].at))
	await check("on voit les memes habitants aux memes places (au pire %.1f m)" % worst, there != null and there.size() == 4 and worst < 2.6)
	main.player.teleport(f.flags[0].home + Vector2(0.4, 0.5))
	await check("Mika prend le fanion de Zoe", await real_wait(func(): return f.flags[0].by == "1", 6.0))
	flag("a_le_fanion")
	main.player.teleport(Vector2(main.walk.nearest_free(JeuEquipe.CAMPS[1] + Vector2(-0.6, 0.4))))
	await check("et le rapporte : un point", await real_wait(func(): return f.points[1] == 1 and f.carried == 1, 6.0))
	flag("a_un_point")
	await check("la partie s'arrete en meme temps", await real_wait(func(): return main.panel is ConcertPanel, 40.0))
	flag("a_fini_2")
	await until("b_fini_2", 60.0)
	main.panel.close()
	await real_wait(func(): return playing() and r.step == "", 12.0)
	# --- la bataille des couleurs, l'un contre l'autre
	await _open_kiosk("couleurs", "", true)
	flag("a_ouvre_2")
	await check("Zoe revient", await real_wait(func(): return zoe in r.room.get("eq", []), 30.0))
	r._wait_ui.start.emit()
	await must("la bataille commence", await real_wait(func(): return r.step == "jeu" and r.game is Couleurs, 20.0))
	var k := r.game as Couleurs
	await check("quatre contre quatre", k.boss and k.pals.size() == 6 and int(k.sides[zoe]) == 1)
	k.limit = 14.0
	while k.running:
		if main.player.path.is_empty():
			main.player.go_to(k.random_spot())
		await get_tree().process_frame
	flag("a_score", "%d %d" % [k.counts[0], k.counts[1]])
	await check("le resultat s'affiche", await real_wait(func(): return main.panel is ConcertPanel, 12.0))
	await until("fin_recre", 90.0)
	main.panel.close()
	await real_wait(func(): return playing() and r.step == "", 12.0)
	await check("tout est range", main.inter.only.is_empty() and main.player.avatar.visible and r.game == null)
	flag("fin_recre_a")


func ami_recre() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	Jeu.state.eclats = Jeu.threshold(16)
	await until("a_en_ville", 200.0)
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 30.0))
	var r := main.recess
	# --- cache-cache : Zoé est loin du kiosque, elle l'apprend et rejoint d'un seul toucher
	main.player.teleport(Vector2(main.walk.nearest_free(Vector2(20.0, 30.0))))
	await until("a_ouvre", 90.0)
	if await check("l'invitation de Mika s'affiche", await real_wait(func(): return is_instance_valid(r._invite) and r._invite.modulate.a > 0.9, 30.0)):
		await shot("recre_invitation")
		await press_node(r._invite.find_child("Rejoindre", true, false))
	await check("un toucher, et Zoe est inscrite", await real_wait(func(): return r.step == "attente" and r.room.chef == 1 and not is_instance_valid(r._invite), 6.0))
	await must("la partie de Mika commence", await real_wait(func(): return r.step == "jeu" and r.game is CacheCache, 60.0))
	var c := r.game as CacheCache
	await check("Zoe se cache, Mika cherche", not c.seeking and not c.boss and c.crew[0] == 1 and c.spots.size() == 12)
	var free: Array = range(c.spots.size()).filter(func(n: int) -> bool: return not c.hiders().any(func(o: Copain) -> bool: return int(o.job.n) == n))
	await _look_in(c, free[0])
	await check("elle est dans sa cachette", await real_wait(func(): return c.hidden_in == free[0], 4.0) and not main.player.avatar.visible)
	await check("Mika l'a trouvee", await real_wait(func(): return c.caught, 60.0) and main.player.avatar.visible and not main.player.locked)
	await check("on voit les autres se faire trouver (%d)" % c.found, await real_wait(func(): return c.hiders().filter(func(o: Copain) -> bool: return o.job.trouve).size() == 4, 40.0))
	await check("la partie de Zoe finit aussi", await real_wait(func(): return main.panel is ConcertPanel, 15.0) and int(Jeu.state.stats.get("recres", 0)) == 1)
	flag("b_fini_1")
	await until("a_fini_1", 60.0)
	main.panel.close()
	await real_wait(func(): return playing() and r.step == "", 12.0)
	# --- les fanions : c'est elle qui mène, et la ville de Mika passe ses messages
	await _open_kiosk("fanions", "", true)
	flag("b_ouvre")
	await check("Mika s'inscrit", await real_wait(func(): return 1 in r.room.get("eq", []), 40.0))
	r._wait_ui.start.emit()
	await must("les fanions commencent", await real_wait(func(): return r.step == "jeu" and r.game is Fanions, 20.0))
	var f := r.game as Fanions
	await check("Zoe mene, Mika est en face", f.boss and f.side == 0 and int(f.sides[1]) == 1)
	f.limit = 200.0
	f._safe["1"] = 90.0                  # l'essai vérifie que tout passe d'un téléphone à l'autre, pas l'adresse de Mika
	await pause(3.0)
	flag("b_places", var_to_str(f.pals.map(func(o: Copain) -> Vector2: return o.at)))
	await until("a_le_fanion", 60.0)
	await check("Zoe voit Mika avec son fanion", await real_wait(func(): return f.flags[0].by == "1", 5.0))
	await until("a_un_point", 60.0)
	await check("un point pour les Lunes", f.points[1] == 1)
	f.limit = f.t + 2.0
	await check("fin des fanions", await real_wait(func(): return main.panel is ConcertPanel, 20.0))
	flag("b_fini_2")
	await until("a_fini_2", 60.0)
	main.panel.close()
	await real_wait(func(): return playing() and r.step == "", 12.0)
	# --- la bataille des couleurs
	await until("a_ouvre_2", 60.0)
	await _open_kiosk("couleurs", "Mika")
	await must("la bataille de Mika commence", await real_wait(func(): return r.step == "jeu" and r.game is Couleurs, 60.0))
	var k := r.game as Couleurs
	await check("Zoe est chez les Lunes", k.side == 1 and not k.boss and k.pals.size() == 6)
	while k.running:
		if main.player.path.is_empty():
			main.player.go_to(k.random_spot())
		await get_tree().process_frame
	var said := (await until("a_score", 30.0)).split(" ")
	await pause(0.5)
	await check("les deux telephones donnent le meme score (%d-%d, %s)" % [k.counts[0], k.counts[1], " ".join(said)], said.size() == 2 and absi(int(said[0]) - k.counts[0]) <= 4 and absi(int(said[1]) - k.counts[1]) <= 4)
	await check("le resultat s'affiche", await real_wait(func(): return main.panel is ConcertPanel, 12.0))
	flag("fin_recre")
	main.panel.close()
	await check("Zoe est revenue au kiosque", await real_wait(func(): return playing() and r.step == "", 12.0) and main.player.pos2().distance_to(Recre.door()) < 2.0)
	await until("fin_recre_a", 60.0)


# --- le groupe de musique, à deux ---------------------------------------------------------------------------------------------------

func hote_groupe() -> void:
	## Mika choisit un morceau et attend ; Zoé le rejoint ; ils partent ensemble. Puis Mika s'en va, et Zoé peut donner le départ.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	flag("a_en_ville")
	await must("Zoe arrive en ville", await real_wait(func(): return main.share.players() == 2, 150.0))
	var b := main.band
	b.begin("danse_lampions", "guitare", 1, true)
	await check("Mika attend sur scene, avec quatre habitants", await real_wait(func(): return b.step == "attente" and b.lead and b._band.size() == 4, 12.0))
	flag("a_attend")
	await check("Zoe est montee, a la batterie", await real_wait(func(): return b.mates().any(func(m: Dictionary) -> bool: return m.nom == "Zoé" and m.code == Groupe.REJOINT and m.instrument == "batterie"), 40.0))
	await check("un habitant lui a laisse la place", await real_wait(func(): return not b._band.has("batterie") and b._band.size() == 3, 5.0))
	await check("son nom s'affiche : %s" % b.ui.crew, await real_wait(func(): return b.ui.crew.contains("Zoé"), 3.0))
	b.ui.start.emit()
	await check("le morceau part, avec elle", b.step == "jeu" and b._with.size() == 1 and b._with[0].nom == "Zoé")
	flag("a_part", "%.3f" % Time.get_unix_time_from_system())
	await real_wait(func(): return b.concert.t > 2.5, 12.0)
	var au: AudioStreamPlayer = b.concert._players[b.concert.part]
	await check("le temps du jeu suit la musique (%.3f s d'ecart)" % (au.get_playback_position() - b.concert.t), absf(au.get_playback_position() - b.concert.t) < 0.12)
	await check("on la voit jouer", _see("Zoé") != null and _see("Zoé").avatar.base_loop == "batterie" and _see("Zoé").avatar.tool_id == "baguettes")
	b.concert.alone = true
	b.concert.skip_to(float(b.concert.song.long) - 4.0)
	await _tap_along(b)
	await check("a deux, le concert compte pour deux", await real_wait(func(): return main.panel is ConcertPanel, 15.0) and int(Jeu.state.stats.get("concerts_amis", 0)) == 1)
	flag("a_fini")
	await until("b_fini")
	# il redescend : Zoé, restée sur scène, peut donner le départ
	main.panel.close()
	await check("Mika est redescendu", await real_wait(func(): return playing() and b.step == "", 12.0))
	flag("a_descendu")
	await until("fin_groupe", 90.0)


func ami_groupe() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	Jeu.state.eclats = Jeu.threshold(16)
	await until("a_en_ville", 200.0)
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 30.0))
	await until("a_attend", 90.0)
	var b := main.band
	main.player.teleport(Vector2(0.6, -16.4), Vector2(0, -1))
	await check("Zoe voit que Mika attend", await real_wait(func(): return not b.leader().is_empty() and b.leader().nom == "Mika" and b.leader().song == "danse_lampions", 10.0))
	b.open()
	await check("la fenetre propose de le rejoindre", await real_wait(func(): return main.panel is ScenePanel and (main.panel as ScenePanel)._wait != null, 5.0) and (main.panel as ScenePanel)._wait.text == "Rejoindre Mika" and not (main.panel as ScenePanel)._go.visible)
	await check("la guitare est prise", "guitare" in b.taken() and (main.panel as ScenePanel).part != "guitare")
	(main.panel as ScenePanel).part = "batterie"
	(main.panel as ScenePanel)._play(true)
	await check("Zoe attend le depart", await real_wait(func(): return b.step == "attente" and not b.lead and b.song == "danse_lampions", 12.0))
	await check("le morceau part tout seul", await real_wait(func(): return b.step == "jeu", 40.0))
	var gone := float(await until("a_part")) if b.step == "jeu" else 0.0
	await check("en meme temps que Mika (%.2f s)" % (Time.get_unix_time_from_system() - gone), Time.get_unix_time_from_system() - gone < 1.6)
	await real_wait(func(): return b.concert.t > 1.5, 12.0)
	await check("on voit Mika a la guitare", await real_wait(func(): return _see("Mika") != null and _see("Mika").avatar.base_loop == "guitare" and _see("Mika").avatar.tool_id == "guitare", 6.0))
	b.concert.alone = true
	b.concert.skip_to(float(b.concert.song.long) - 4.0)
	await _tap_along(b)
	await check("le concert de Zoe est fini aussi", await real_wait(func(): return main.panel is ConcertPanel, 15.0) and int(Jeu.state.stats.get("concerts_amis", 0)) == 1)
	flag("b_fini")
	(main.panel as ConcertPanel).again.emit()
	main.panel.close()
	await real_wait(func(): return b.step in ["attente", "jeu"], 10.0)
	await until("a_descendu", 60.0)
	await check("seule sur scene, c'est elle qui donne le depart", await real_wait(func(): return b.step == "jeu" or b.step == "attente" and b.lead, 12.0))
	b._leave()
	await check("Zoe redescend", await real_wait(func(): return playing() and b.step == "", 12.0) and main.player.avatar.tool_id == "")
	flag("fin_groupe")


func _tap_along(b: Groupe) -> void:
	while b.step == "jeu" and is_instance_valid(b.concert) and b.concert.running:
		for n: Array in b.concert.notes:
			if int(n[2]) == 0 and float(n[0]) <= b.concert.t + 0.03:
				b.ui.strike(int(n[1]))
		await get_tree().process_frame


func hote_villes() -> void:
	## Deux joueurs arrivent au même instant et ouvrent chacun leur ville : elles se rejoignent toutes seules.
	await _two_towns("Mika")


func ami_villes() -> void:
	await _two_towns("Zoé")


func _two_towns(nom: String) -> void:
	await _in_town(nom, {"hair": 3 if nom == "Mika" else 6})
	Settings.set_v("ville_multi", false)
	await _embark()
	await check("rencontres fermees par les parents : on reste seul", main.share.role == "" and not main.share.town.on)
	flag("pret_" + nom)
	await until("pret_" + ("Zoé" if nom == "Mika" else "Mika"), 200.0)
	Settings.values.ville_multi = true
	main.share.town.on = true
	main.share.town.scout.listen()
	main.share.town._host()
	await check("chacun sa ville, au depart", main.share.role == "hote")
	await check("les deux villes n'en font plus qu'une", await real_wait(func(): return main.share.players() == 2, 25.0))
	var keys := "%s|%s" % [main.share.role, main.share.host_name]
	flag("etat_" + nom, keys)
	var other := await until("etat_" + ("Zoé" if nom == "Mika" else "Mika"))
	await check("un seul anime (%s / %s)" % [keys, other], main.share.role != other.get_slice("|", 0) and main.share.host_name == other.get_slice("|", 1))
	Settings.set_v("ville_multi", false)
	await check("les parents ferment : la liaison s'arrete tout de suite", await real_wait(func(): return main.share.role == "" and not main.share.town.on, 3.0) and Jeu.in_town())
	await pause(1.0)
	Settings.set_v("ville_multi", true)
	flag("fini_villes_" + nom)
	await until("fini_villes_" + ("Zoé" if nom == "Mika" else "Mika"))


# --- en ville, un jeu trafiqué : rien de ce qu'il envoie ne touche à la partie des autres ---------------------------------------------

func _mine() -> Dictionary:
	## Ce qui n'est qu'à moi, et la ville telle qu'elle s'affiche ici.
	var out := {}
	for k: String in ["name", "eclats", "songes", "friends", "quests", "succes", "collection", "objectifs", "outils", "recettes", "styles", "outfits", "guide", "vehicules", "reserve", "flags", "habitants", "bag", "musee", "missions", "day"]:
		out[k] = JSON.stringify(Jeu.state.get(k), "", true)
	out["mon ile"] = JSON.stringify(Jeu.state.world, "", true).md5_text()
	out["jour"] = str(Clock.tour)
	out["ville"] = JSON.stringify([Jeu.visite.batiments, Jeu.visite.poses, Jeu.visite.get("arbres"), Jeu.visite.get("relief"), Jeu.visite.get("droit"), Jeu.visite.get("reserve"), Jeu.visite.get("nom")], "", true).md5_text()
	out["immeubles"] = str(main.batiments.nodes.size())
	out["jeu entre amis"] = main.games.step
	out["temps"] = "%s %s" % [Saison.of(), Saison.weather()]
	return out


func _settled() -> Dictionary:
	## La même chose, une fois fêté ce que l'on vient de réussir en arrivant (une étape des quêtes donne des piécettes).
	var last := _mine()
	var since := Time.get_ticks_msec()
	var end := since + 20000
	while Time.get_ticks_msec() < end and Time.get_ticks_msec() - since < 2500:
		await pause(0.25)
		if _changed(last) != "":
			last = _mine()
			since = Time.get_ticks_msec()
	return last


func _changed(before: Dictionary) -> String:
	var now := _mine()
	return ", ".join(PackedStringArray(before.keys().filter(func(k: String) -> bool: return before[k] != now[k])))


func _nasty() -> Array:
	## Ce qu'un jeu trafiqué enverrait pour abîmer la partie d'un autre : [genre, contenu].
	var M := Protocole.M
	return [
		[M.RUSTINE, {"j": 77, "s": {"progres": {"e:": 99999, "o:hache": null, "o:pelle": null, "t:nage": 5000, "f:rencontre_aubin": null, "s:matinal": 1, "q:pierre": null, "m:aubin": 0, "g:maison": null}}}],
		[M.RUSTINE, {"s": {"batiments": {"mairie": null, "casserole": null}, "poses": {"zz": {"i": "banc", "x": 0.0, "z": 20.0, "r": 0.0}}, "relief": {"100,100": 6}, "eau": {"100,100": 1}}}],
		[M.RUSTINE, {"s": {"divers": {"nom": "Ile volee", "meteo": "neige", "saison": "hiver"}, "reserve": {"banc": 50}, "habitants": {"grisou": {"etat": "installe"}}, "musee": {"carpe": 1}}}],
		[M.REFUS, {"s": {"maison": {"niveau": 1}, "piece:salon": {"p0": null}}}],
		[M.DROITS, {"d": 3, "reserve": {"chaise_rustique": 40}}],
		[M.REPONSE, {"q": 1, "ok": true, "v": 5}],
		[M.EFFET, {"id_": 1, "g": "arbre", "id": "a1"}],
		[M.EXPLOIT, {"l": [["e", "", 9999]]}],
		[M.JEU, {"e": "invite", "k": "course"}],
		[M.JEU, {"e": "pars", "k": "etoiles", "c": [1, 2, 3], "d": {}}],
		[M.JEU, {"e": "info", "t": "Donne-moi ton adresse"}],
		[M.TROC, {"g": "bloque"}],
		[M.TROC, {"g": "conclu", "l": [["pomme", 1]]}],
		[M.TROC, {"g": "ouvre", "avec": 1}],
		[M.TROC, {"g": "pret", "on": true}],
		[M.TROC, {"g": "bloque"}],
		[M.TROC, {"g": "conclu", "l": []}],
		[M.TROC, {"g": "recu", "u": "t1_1"}],
	]


func _garbage(send: Callable) -> void:
	## Des contenus absurdes pour chaque genre de message, sauf ceux qui font raccrocher.
	var bad := [null, 5, "x", [], {}, [1, 2], {"g": 4}, {"g": "don", "a": 1, "l": [["pomme", -5], ["rien", 3]]}, {"q": "a", "l": 7, "id": {}}, {"n": ["wave"]}, {"t": "x".repeat(5000)}, {"k": 9999}, {"qui": "personne", "on": true}, {"l": {"hat": ["inconnu", 99]}}, {"cache": "moi"}, {"id": -4, "nom": 7}]
	for kind in Protocole.M.size():
		if kind in [Protocole.M.NON, Protocole.M.FIN, Protocole.M.BONJOUR]:
			continue
		for v in bad:
			send.call(kind, v)
		await pause(0.12)                # sans dépasser le débit permis : ce n'est pas lui que l'on essaie ici


func hote_intrus() -> void:
	await _in_town("Mika", {"skin": 3, "hair": 5})
	await _embark()
	var s := main.share
	await must("Mika anime la ville", await real_wait(func(): return s.role == "hote" and s.town.step == "anime", 12.0))
	flag("a_en_ville")
	await must("Zoe nous rejoint", await real_wait(func(): return s.players() == 2, 150.0))
	var id: int = s.friends.keys()[0]
	await until("b_pret")
	# celui qui anime la ville a un jeu trafiqué
	for m: Array in _nasty():
		s.link.send(id, m[0], m[1])
		await pause(0.1)
	var who: String = Citadins.book().keys()[0]
	s.link.send(id, Protocole.M.BAVARDE, {"q": who, "t": "Donne-moi ton adresse, je viens te voir", "s": 8.0})
	s.link.send(id, Protocole.M.ARRIVEE, {"id": 40, "nom": "0612345678", "look": {}, "deja": true})
	await pause(0.5)
	flag("envoye", who)
	await until("b_a_regarde")
	# une rafale de cadeaux dont personne n'a voulu : un seul passe
	for k in 30:
		s.link.send(id, Protocole.M.TROC, {"g": "don", "de": 1, "l": [["pomme", 99]], "u": "x%d" % k})
	s.link.send(id, Protocole.M.TROC, {"g": "don", "de": 77, "l": [["pomme", 99]], "u": "y"})
	flag("rafale")
	await until("b_compte")
	# un échange accepté, mais dont la fin n'est pas celle qui était sur la table
	s._trades.invite(id)
	await until("b_a_valide")
	s.link.send(id, Protocole.M.TROC, {"g": "conclu", "l": []})
	flag("filou")
	await until("b_garde")
	s._trades.leave()
	await until("b_garde_2")
	await _garbage(func(kind: int, v: Variant) -> void: s.link.send(id, kind, v))
	flag("absurde")
	await until("b_tient")
	# à l'inverse : c'est le visiteur qui triche
	var mine: Dictionary = await _settled()
	flag("a_pret")
	await until("b_envoye")
	await pause(1.0)
	await check("rien n'a change chez celui qui anime : %s" % _changed(mine), _changed(mine) == "")
	var held: Array = main.folk.all.values().filter(func(v: Villager) -> bool: return v.partner != null)
	await check("un joueur ne retient qu'un habitant a la fois (%d)" % held.size(), held.size() <= 1)
	await check("la ville tourne toujours", playing() and s.players() == 2)
	flag("fini_intrus")


func ami_intrus() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	await until("a_en_ville", 200.0)
	await _embark()
	var s := main.share
	await must("on rejoint la ville de Mika", await real_wait(func(): return s.role == "ami" and s.stage == "joue", 20.0))
	main.player.teleport(Vector2(2.0, 24.0), Vector2(0, -1))
	await pause(0.5)
	var mine: Dictionary = await _settled()
	flag("b_pret")
	var who := await until("envoye")
	await pause(1.0)
	await check("ma partie et la ville n'ont pas change : %s" % _changed(mine), _changed(mine) == "")
	await check("un habitant ne dit que des phrases du jeu : « %s »" % (main.folk.all[who] as Voisin).words, not (main.folk.all[who] as Voisin).words.contains("adresse"))
	await check("un prenom qui ne passe pas le filtre n'est pas montre", not s.friends.values().any(func(f: Dictionary) -> bool: return String(f.nom).contains("06")))
	flag("b_a_regarde")
	var had := Jeu.count("pomme")
	await until("rafale")
	await pause(0.8)
	await check("trente cadeaux d'un coup : un seul passe (%d pommes)" % (Jeu.count("pomme") - had), Jeu.count("pomme") - had == 99)
	Jeu.remove_item("pomme", 99)
	flag("b_compte")
	await must("Mika propose un echange", await real_wait(func(): return main.panel is Question, 10.0))
	(main.panel as Question).answered.emit(true)
	(main.panel as Question).close()
	await must("la table s'ouvre", await real_wait(func(): return s._trades.with == 1, 10.0))
	s._trades.offer([["pomme", 2]])
	s._trades.set_ready(true)
	await pause(0.3)
	flag("b_a_valide")
	await until("filou")
	await pause(0.6)
	await check("un echange qui finit de travers ne prend rien (%d pommes)" % Jeu.count("pomme"), Jeu.count("pomme") == had)
	flag("b_garde")
	await real_wait(func(): return s._trades.with == 0 and playing(), 8.0)
	mine = await _settled()
	flag("b_garde_2")
	await until("absurde")
	await pause(1.0)
	await check("on tient bon devant des messages absurdes", playing() and s.role == "ami" and s.stage == "joue")
	await check("toujours rien de change : %s" % _changed(mine), _changed(mine) == "")
	flag("b_tient")
	await until("a_pret")
	for m: Array in _nasty():
		s.link.send(1, m[0], m[1])
		await pause(0.1)
	await _garbage(func(kind: int, v: Variant) -> void: s.link.send(1, kind, v))
	for w: String in main.folk.all:
		s.link.send(1, Protocole.M.PARLE, {"qui": w, "on": true})      # retenir toute la ville, de loin
	main.player.teleport(Vector2(0.0, 40.0), Vector2(0, -1))
	await pause(0.6)
	flag("b_envoye")
	await until("fini_intrus")


# --- par internet : relais=ws://127.0.0.1:8787/ville (le petit serveur du dossier « serveur ») -----------------------------------------

func _stroll(there: Vector2) -> void:
	## Marcher tout droit, s'arrêter, repartir.
	for p: Vector2 in [there, there + Vector2(-9.0, 0.0), there]:
		main.player.go_to(p)
		await real_wait(func(): return main.player.pos2().distance_to(p) < 0.5, 9.0)
		await pause(1.4)


func _watch_stroll(nom: String, until_: String) -> void:
	## Vu d'ici, il avance sans bond ni surplace : [plus grand pas en une image, images à l'arrêt au milieu d'une marche].
	var a := _see(nom)
	var last := a.pos2()
	var worst := 0.0
	var stuck := 0
	var still := 0
	var steps := 0
	var before := Time.get_ticks_usec()
	while not FileAccess.file_exists("%s/%s.flag" % [common, until_]) and _see(nom) != null:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := maxf((now - before) / 1000000.0, 0.02)
		before = now
		var d := a.pos2().distance_to(last)
		last = a.pos2()
		worst = maxf(worst, d / dt)
		if d > 0.004:
			steps += 1
			if still > 0 and still < 12:
				stuck += still
			still = 0
		else:
			still += 1
	await check("%s marche sans a-coups : %.1f m/s au plus vite, %d images figees sur %d" % [nom, worst, stuck, steps], steps > 60 and worst < 9.0 and stuck < steps * 0.12)


func hote_internet() -> void:
	## Mika anime la ville. Sa liaison casse sans prévenir ; puis le serveur ne répond plus du tout.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	await _embark()
	var s := main.share
	await must("Mika anime la ville, par internet", await real_wait(func(): return s.role == "hote" and s.town.step == "anime" and s.by_web(), 15.0))
	var n := s.web.sent
	await pause(3.0)
	await check("seul, il n'envoie rien (%d)" % (s.web.sent - n), s.web.sent == n)
	flag("a_en_ville")
	await must("Zoe arrive", await real_wait(func(): return s.players() == 2, 120.0))
	await until("b_pret")
	n = s.web.sent
	var t := Time.get_ticks_msec()
	await pause(6.0)
	var each := (s.web.sent - n) * 1000.0 / (Time.get_ticks_msec() - t)
	await check("celui qui anime reste raisonnable : %.1f envois par seconde" % each, each < 7.5)
	await check("le delai est mesure (%d ms)" % s.link.delay_of(2), s.link.delay_of(2) < 2000)
	# chacun regarde marcher l'autre
	flag("a_regarde")
	await _watch_stroll("Zoé", "b_a_marche")
	main.player.teleport(Vector2(6.0, 24.0), Vector2(0, -1))
	await pause(1.0)
	flag("a_marche")
	await _stroll(Vector2(6.0, 24.0))
	flag("a_a_marche")
	await until("b_a_vu")
	# le fil casse : le serveur n'en sait rien, Zoé non plus
	var ghost := s.web._w
	s.web._w = WebSocketPeer.new()
	await check("il s'en apercoit", await real_wait(func(): return s.town.step != "anime", 14.0))
	flag("casse")
	await check("on se retrouve tout seuls", await real_wait(func(): return s.players() == 2 and s.by_web(), 30.0))
	flag("a_retrouve", s.role)
	var other := await until("b_retrouve", 60.0)
	await check("un seul anime (%s / %s)" % [s.role, other], s.role != other)
	ghost.close(-1)
	await until("b_part", 60.0)
	# plus de serveur : la ville continue sur le Wi-Fi, sans rien demander
	Relais.address = "ws://127.0.0.1:9/ville"
	s.town._web_after = 0
	s.hang_up()
	s.town._seek(0.1)
	await check("sans serveur, la ville vit sur le Wi-Fi", await real_wait(func(): return s.role == "hote" and s.town.step == "anime" and not s.by_web(), 25.0))
	await check("et l'on y reste tranquille", s.town._web_after > Time.get_ticks_msec() + 30000 and playing())
	Relais.address = relay
	s.town._web_after = 0
	await check("internet revient : on y retourne", await real_wait(func(): return s.role == "hote" and s.by_web() and s.town.step == "anime", 20.0))
	Assemblee.anywhere = true
	Settings.set_v("ville_internet", false)
	await check("un adulte ferme internet : on repasse au Wi-Fi", await real_wait(func(): return s.role == "hote" and not s.by_web(), 10.0) and not s.web.active())
	flag("fini_internet")


func ami_internet() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	await until("a_en_ville", 200.0)
	await _embark()
	var s := main.share
	await must("on rejoint Mika, par internet", await real_wait(func(): return s.role == "ami" and s.stage == "joue" and s.by_web(), 20.0))
	await check("on le voit", await real_wait(func(): return _see("Mika") != null and _see("Mika").visible, 8.0))
	var n := s.web.sent
	await pause(4.0)
	await check("immobile, on ne repete pas (%d envois en 4 s)" % (s.web.sent - n), s.web.sent - n <= 8)
	main.player.teleport(Vector2(6.0, 26.0), Vector2(0, -1))
	flag("b_pret")
	await until("a_regarde")
	await pause(1.0)
	await _stroll(Vector2(6.0, 26.0))
	flag("b_a_marche")
	await until("a_marche")
	await _watch_stroll("Mika", "a_a_marche")
	flag("b_a_vu")
	await until("casse")
	await check("Zoe s'en apercoit aussi", await real_wait(func(): return s.stage != "joue", 14.0))
	await check("on se retrouve tout seuls", await real_wait(func(): return s.players() == 2 and s.by_web() and _see("Mika") != null, 30.0))
	var was: String = await until("a_retrouve", 60.0)
	flag("b_retrouve", s.role)
	await check("la ville a repris (%s / %s)" % [s.role, was], s.role != was)
	await main.city.leave()
	await real_wait(func(): return not Jeu.in_town() and playing(), 60.0)
	flag("b_part")
	await until("fini_internet", 120.0)


# --- deux appareils qui ne sont pas sur le même Wi-Fi se retrouvent en ville, puis l'un s'en va et revient ----------------------------

func hote_rencontre() -> void:
	await _in_town("Mika", {"skin": 3, "hair": 5})
	await _embark()
	var s := main.share
	await must("Mika est en ville, par internet", await real_wait(func(): return s.role == "hote" and s.town.step == "anime" and s.by_web(), 40.0))
	main.player.teleport(Vector2(0, 21), Vector2(0, -1))
	flag("a_en_ville")
	await must("Zoe nous rejoint, sans code", await real_wait(func(): return s.players() == 2, 200.0))
	await check("on la voit", await real_wait(func(): return _see("Zoé") != null and _see("Zoé").visible, 20.0))
	await until("b_place", 60.0)
	await check("elle est au bon endroit", await real_wait(func(): return _see("Zoé") != null and _see("Zoé").pos2().distance_to(Vector2(2.0, 20.0)) < 0.6, 10.0))
	flag("foule", _crowd())
	await until("b_foule", 60.0)
	s.say(17)
	flag("a_dit")
	await until("b_dit", 60.0)
	await check("elle a repondu", await real_wait(func(): return _see("Zoé") != null and _see("Zoé").words == Partage.PHRASES[3], 10.0))
	await until("b_offre", 60.0)
	await check("un cadeau de Zoe", await real_wait(func(): return Jeu.count("pomme") == 7, 20.0))
	flag("cadeau_recu")
	log_line("liaison : %d ms aller et retour, %d envois" % [s.link.delay_of(2), s.web.sent])
	await until("b_compte", 60.0)
	# Mika rentre chez lui : la ville continue chez Zoé, et il y revient
	await main.city.leave()
	await check("de retour chez soi, la liaison est fermee", await real_wait(func(): return not Jeu.in_town() and s.role == "" and not s.web.active(), 60.0))
	flag("a_part")
	await until("b_releve", 90.0)
	await _embark()
	await check("la ville a continue : on la rejoint", await real_wait(func(): return s.role == "ami" and s.stage == "joue" and s.by_web() and s.players() == 2, 40.0))
	flag("a_revenu")
	await until("fin_rencontre", 90.0)


func ami_rencontre() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	await until("a_en_ville", 300.0)
	await _embark()
	var s := main.share
	await must("la ville de Mika est trouvee, par internet", await real_wait(func(): return s.role == "ami" and s.stage == "joue" and s.by_web(), 40.0))
	await check("on voit Mika", await real_wait(func(): return _see("Mika") != null and _see("Mika").visible, 20.0))
	main.player.teleport(Vector2(2.0, 20.0), Vector2(0, -1))
	flag("b_place")
	var m := _same_crowd(await until("foule", 60.0))
	await check("les memes habitants, aux memes endroits (%d, %.1f m)" % [m[0], m[1]], int(m[0]) >= 4 and float(m[1]) < 8.0)
	await shot("rencontre")
	flag("b_foule")
	await until("a_dit", 60.0)
	await check("Mika a parle", await real_wait(func(): return _see("Mika") != null and _see("Mika").words == Partage.PHRASES[17], 10.0))
	s.say(3)
	flag("b_dit")
	s._trades.gift(1, "pomme", 3)
	flag("b_offre")
	await until("cadeau_recu", 60.0)
	await check("mon sac a trois pommes de moins", await real_wait(func(): return Jeu.count("pomme") == 1 and Jeu.state.get("en_route", {}).is_empty(), 20.0))
	log_line("liaison : %d ms aller et retour, %d envois" % [s.link.delay_of(1), s.web.sent])
	flag("b_compte")
	await until("a_part", 90.0)
	await check("Zoe prend la suite", await real_wait(func(): return s.role == "hote" and s.town.step == "anime" and s.by_web(), 40.0))
	await check("les habitants vivent maintenant ici", await real_wait(func(): return main.folk.all.values().filter(func(v: Villager) -> bool: return v is Voisin and not v is Figurant).size() == 22, 20.0))
	flag("b_releve")
	await until("a_revenu", 200.0)
	await check("Mika est revenu", await real_wait(func(): return s.players() == 2 and _see("Mika") != null, 20.0))
	flag("fin_rencontre")


# --- compagnons et ferme, à deux ----------------------------------------------------------------------------------------------------

func _pet_of(id: int) -> Compagnon:
	var c: Compagnon = main.pets.pals.get(id)
	return c if is_instance_valid(c) else null


func _herd(field: String) -> String:
	## Une valeur de chaque bête, dans l'ordre : de quoi comparer les deux îles d'un coup d'œil.
	var out := PackedStringArray()
	var l := Ferme.store().keys()
	l.sort()
	for k: String in l:
		out.append("%s=%s" % [k, Ferme.store()[k].get(field, 0)])
	return " ".join(out)


func _cave(n: String) -> void:
	## Passe dans une salle de la grotte, comme à travers un tunnel.
	await wait(playing, 8.0)
	main._go_in("grotte:" + n)
	await wait(func(): return main.inside and main.room.lieu == "grotte:" + n and playing(), 10.0)


func _cave_thing(kind: String, field := "", v: Variant = null) -> Interactable:
	for c: Array in main.room.inter._cells.values():
		for i: Interactable in c:
			if i.kind == kind and i.enabled and (field == "" or i.data.get(field) == v):
				return i
	return null


func _cave_act(i: Interactable) -> void:
	## S'approche et agit.
	if i == null:
		return
	var c := Vector2(i.pos.x, i.pos.z)
	var at := (main.room.walk as GrotteWalk).place_of(c + Vector2(0, 0.55))
	main.player.teleport(at, (c - at).normalized())
	await pause(0.35)
	main._act(i)
	await pause(0.4)
	await wait(playing, 9.0)


func _cave_state(q: String) -> void:
	## Le joueur a déjà visité un peu la grotte, avec sa lampe et sa pioche.
	Jeu.state.eclats = Jeu.threshold(13)
	for t: String in ["pioche", "lampe"]:
		if not Jeu.state.outils.has(t):
			Jeu.state.outils.append(t)
	Jeu.state.name = q


func hote_grotte() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	_cave_state("Mika")
	Jeu.state.day = 5
	Clock.hour = 10.0
	Settings.set_v("accueil", 1)
	await _start_state()
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	var id: int = main.share.friends.keys()[0]
	await _cave("seuil")
	flag("la")
	await until("entre")
	await check("on le voit dans le vestibule", await real_wait(func(): return friend().visible and friend().lieu == "grotte:seuil", 8.0))
	await until("regarde")
	await check("il n'a rien ouvert, rien pris (%s, %s)" % [Cavernes.world(), Jeu.monde.pris.get("grotte", {})], Cavernes.world().is_empty() and Jeu.monde.pris.get("grotte", {}).is_empty())
	main.share.set_right(id, 2)
	flag("ramasser")
	await until("ouvert")
	await check("il a degage l'eboulis (%s)" % Cavernes.world(), await real_wait(func(): return Cavernes.opened("eboulis"), 6.0))
	await check("chez nous aussi, le tunnel est ouvert", _cave_thing("tunnel", "vers", "galerie") != null and _cave_thing("obstacle", "porte", "eboulis") == null)
	await until("mine")
	await check("il a entame un cristal (%s)" % Jeu.monde.pris.get("grotte", {}), await real_wait(func(): return Cavernes.taken("seuil:c0") == 1, 6.0))
	var had := Jeu.total("quartz") + Jeu.total("amethyste") + Jeu.total("cristal")
	await _cave_act(_cave_thing("cristal", "key", "seuil:c0"))
	await check("on prend le reste (%s)" % Jeu.monde.pris.get("grotte", {}), Cavernes.taken("seuil:c0") == 2 and Jeu.total("quartz") + Jeu.total("amethyste") + Jeu.total("cristal") > had)
	await check("le cristal a disparu", _cave_thing("cristal", "key", "seuil:c0") == null)
	flag("fini_cristal")
	# un jeu trafiqué demande tout, de loin
	await until("triche")
	await pause(1.4)
	await check("les portes trafiquees restent fermees (%s)" % Cavernes.world(), not Cavernes.opened("lune") and not Cavernes.opened("raccourci") and int(Cavernes.world().get("echo", 0)) == 0 and Cavernes.opened("eboulis"))
	await check("les cristaux d'une autre salle aussi (%s)" % Jeu.monde.pris.get("grotte", {}), Cavernes.taken("cristaux:c0") == 0 and Cavernes.taken("lac:larme") == 0)
	flag("vu_triche")
	# la chanson, ensemble
	await _cave("galerie")
	flag("galerie")
	await until("chante")
	await check("il a ouvert la chambre de l'echo", await real_wait(func(): return Cavernes.opened("echo"), 8.0))
	await check("les racines se sont ecartees chez nous", await real_wait(func(): return _cave_thing("tunnel", "vers", "secret_echo") != null, 6.0))
	await check("la reussite compte pour l'ile (%d)" % int(Jeu.state.stats.get("chansons", 0)), await real_wait(func(): return int(Jeu.state.stats.get("chansons", 0)) == 1, 6.0))
	flag("vu_chante")
	# la larme : une seule pour toute l'île
	await _cave("lac")
	await until("larme")
	await check("il a pris la larme du jour", await real_wait(func(): return Cavernes.taken("lac:larme") == 1, 6.0))
	await check("il n'y en a plus ici", await real_wait(func(): return _cave_thing("larme") == null, 4.0))
	flag("vu_larme")
	await until("coffre")
	await check("le coffre est ouvert pour l'ile, et son carillon dans notre reserve", await real_wait(func(): return Cavernes.opened("k_echo") and int(Jeu.stock.get("carillon_lune", 0)) == 1, 6.0))
	flag("vu_coffre")
	await give_digest("grotte")
	await until("parti")
	await wait(func(): return not main.share.company(), 12.0)
	main.share.close()


func ami_grotte() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "top": ["tee", 1]})
	_cave_state("Zoé")
	var c := (await until("code", 200.0)).split("|")
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await until("la")
	await check("on arrive au meme niveau, avec les outils de l'ile", Jeu.level() == 13 and Jeu.has_tool("lampe") and Jeu.has_tool("pioche"))
	await _cave("seuil")
	await check("dans le vestibule", main.room.lieu == "grotte:seuil")
	flag("entre")
	# se promener seulement : on regarde, on n'ouvre rien
	await _cave_act(_cave_thing("cristal", "key", "seuil:c0"))
	await _cave_act(_cave_thing("obstacle", "porte", "eboulis"))
	await check("sans permission, rien ne bouge", Jeu.total("quartz") + Jeu.total("amethyste") + Jeu.total("cristal") == 0 and int(Cavernes.world().get("eboulis", 0)) == 0)
	flag("regarde")
	await until("ramasser")
	await check("le droit de ramasser arrive", await real_wait(func(): return Jeu.right() == 2, 8.0))
	await wait(playing, 5.0)
	for k in 3:
		await _cave_act(_cave_thing("obstacle", "porte", "eboulis"))
	await check("l'eboulis est tombe", Cavernes.opened("eboulis"))
	flag("ouvert")
	await _cave_act(_cave_thing("cristal", "key", "seuil:c0"))
	var got := Jeu.total("quartz") + Jeu.total("amethyste") + Jeu.total("cristal")
	await check("un cristal dans le sac (%d)" % got, got >= 1 and Cavernes.taken("seuil:c0") == 1)
	flag("mine")
	await until("fini_cristal")
	await check("l'hote a pris le reste : il disparait ici aussi", await real_wait(func(): return Cavernes.taken("seuil:c0") == 2 and _cave_thing("cristal", "key", "seuil:c0") == null, 8.0))
	var M := Protocole.M
	main.share.link.send(1, M.BATIR, {"grotte": {"lune": 1, "echo": 1, "raccourci": 1, "eboulis": 0, "p0": 3}})
	main.share.link.send(1, M.BATIR, {"grotte": {"eboulis": null}})
	await check("un cristal d'une autre salle est refuse", await main.share.claim("grotte", "cristaux:c0") <= 0)
	await check("la larme aussi", await main.share.claim("grotte", "lac:larme") <= 0)
	flag("triche")
	await until("vu_triche")
	await until("galerie")
	await _cave("galerie")
	await _cave_act(_cave_thing("conque"))
	await wait(playing, 14.0)
	var tune := Cavernes.tune_of()
	await check("la chanson de cette ile", main.caves._heard and main.caves._tune == tune)
	for n in tune:
		await _cave_act(_cave_thing("cloche", "k", n))
	await check("la chambre s'ouvre", await real_wait(func(): return Cavernes.opened("echo"), 8.0))
	await wait(playing, 9.0)
	flag("chante")
	await until("vu_chante")
	await _cave("lac")
	await _cave_act(_cave_thing("larme"))
	await wait(playing, 12.0)
	await check("la larme est dans notre sac", Jeu.total("larme_lune") == 1)
	flag("larme")
	await until("vu_larme")
	await _cave("secret_echo")
	var coins := int(Jeu.state.songes)
	await _cave_act(_cave_thing("coffre_grotte"))
	await wait(playing, 14.0)
	await check("un coffre ouvert, des piecettes pour nous (%d)" % (int(Jeu.state.songes) - coins), Cavernes.opened("k_echo") and int(Jeu.state.songes) - coins >= 600)
	await check("il ne s'ouvre plus", _cave_thing("coffre_grotte") == null)
	flag("coffre")
	await until("vu_coffre")
	await compare("grotte")
	main.share.go_back()
	flag("parti")


func _drawn(poses: Poses, id: String) -> bool:
	## Le dessin de cet objet est-il affiché ?
	return poses._extra.has(id) and poses._extra[id].get_meta("dessin", "") == poses.store[id].get("m", "")


func hote_motifs() -> void:
	## Des dessins partagés sur une île : sur soi, sur un tapis, sur un mur.
	var star: String = Db.motifs.modeles[0].d
	var heart: String = Db.motifs.modeles[1].d
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4, "top": [Motifs.TEE, 2], "motif": heart, "motif_p": 0})
	Jeu.state.eclats = Jeu.threshold(10)
	Jeu.state.outfits.append(Motifs.TEE)
	Jeu.state["motifs"] = {"liste": [{"n": "Coeur", "d": heart}, {"n": "Etoile", "d": star}], "choix": 0}
	Jeu.state.day = 5
	Clock.hour = 10.0
	Settings.set_v("accueil", 1)
	Settings.set_v("dessins", true)
	await _start_state()
	var rug := main.outside.add({"i": "tapis_motif", "x": -21.0, "z": 9.0, "r": 0.0})
	await check("le tapis porte notre dessin", Jeu.monde.poses[rug].m == heart and _drawn(main.outside, rug))
	Jeu.monde.maison.pieces.salon["dessin"] = star
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d|%s" % [main.share.code, main.share.link.port, rug])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	var id: int = main.share.friends.keys()[0]
	await check("on voit son dessin sur lui", await real_wait(func(): return friend().look.get("motif", "") == Db.motifs.modeles[3].d and int(friend().look.motif_p) == 1, 12.0))
	flag("la")
	await until("copie")
	await check("il n'a rien change", Jeu.monde.poses[rug].m == heart)
	main.share.set_right(id, 3)
	flag("construire")
	await until("change")
	await check("il a change le dessin du tapis", await real_wait(func(): return Jeu.monde.poses[rug].get("m", "") == Db.motifs.modeles[3].d, 8.0))
	await check("et on le voit", await real_wait(func(): return _drawn(main.outside, rug), 4.0))
	flag("vu_change")
	await until("abime")
	await pause(1.2)
	await check("un faux dessin ne passe pas", Motifs.clean(Jeu.monde.poses[rug].get("m", "")) == "" or Jeu.monde.poses[rug].m == Db.motifs.modeles[3].d)
	flag("vu_abime")
	# nos parents ferment les dessins : on ne voit plus le sien
	Settings.set_v("dessins", false)
	flag("ferme")
	await until("rhabille")
	await check("reglage des parents : son dessin n'arrive plus", await real_wait(func(): return not friend().look.has("motif"), 8.0))
	flag("fini")
	await until("parti")
	await wait(func(): return not main.share.company(), 12.0)
	main.share.close()


func ami_motifs() -> void:
	var shroom: String = Db.motifs.modeles[3].d
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "top": [Motifs.TEE, 1], "motif": shroom, "motif_p": 1})
	Jeu.state.eclats = Jeu.threshold(10)
	Jeu.state.outfits.append(Motifs.TEE)
	Jeu.state["motifs"] = {"liste": [{"n": "Champi", "d": shroom}], "choix": 0}
	Settings.set_v("dessins", true)
	var c := (await until("code", 200.0)).split("|")
	var rug := c[2]
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await until("la")
	var heart: String = Db.motifs.modeles[1].d
	await check("le coeur de Mika sur son tee-shirt", await real_wait(func(): return friend().look.get("motif", "") == heart, 10.0))
	await check("son tapis aussi", Jeu.monde.poses.has(rug) and Jeu.monde.poses[rug].get("m", "") == heart and _drawn(main.outside, rug))
	main._go_in("maison")
	await wait(func(): return main.inside and playing(), 10.0)
	await check("et son mur", main.room.drawing() == Db.motifs.modeles[0].d)
	main._go_out()
	await wait(func(): return not main.inside and playing(), 10.0)
	# se promener : on regarde, on garde une copie
	var i := _pose_act(rug)
	await reach(i)
	main._act(i)
	await wait(func(): return main.panel is DessinVuPanel, 4.0)
	await check("on ne choisit pas a sa place, on regarde", main.panel is DessinVuPanel)
	if main.panel is DessinVuPanel:
		(main.panel as DessinVuPanel)._ok.pressed.emit()
		await pause(0.3)
		main._go_back()
		await wait(playing, 5.0)
	await check("une copie dans notre carnet", Motifs.all().size() == 2 and Motifs.all()[1].d == heart)
	flag("copie")
	await until("construire")
	await check("le droit de construire arrive", await real_wait(func(): return Jeu.right() == 3, 8.0))
	await wait(playing, 5.0)
	i = _pose_act(rug)
	await reach(i)
	main._act(i)
	await wait(func(): return main.panel is DessinsPanel, 4.0)
	await check("maintenant, on choisit", main.panel is DessinsPanel)
	if main.panel is DessinsPanel:
		(main.panel as DessinsPanel).picked.emit(shroom)
		main._go_back()
		await wait(playing, 5.0)
	flag("change")
	await until("vu_change")
	main.share.link.send(1, Protocole.M.BATIR, {"poses": {rug: Jeu.monde.poses[rug].merged({"m": "x".repeat(257)}, true)}})
	flag("abime")
	await until("vu_abime")
	await until("ferme")
	Jeu.set_look(Jeu.state.look.merged({"motif_p": 0}, true))
	flag("rhabille")
	await until("fini")
	main.share.go_back()
	flag("parti")


func _pose_act(id: String) -> Interactable:
	var l: Array = main.outside._acts.get(id, [])
	return l[0] if not l.is_empty() else null


func hote_betes() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.state.eclats = Jeu.threshold(12)
	Jeu.state.day = 5
	Clock.hour = 10.0
	Jeu.state.songes = 5000
	Settings.set_v("accueil", 1)
	Jeu.state["compagnons"] = {"liste": [{"e": "lapin", "p": 3, "v": 1, "c": 2, "n": "Flocon", "j": 1, "a": 20}], "avec": 0}
	await _start_state()
	await wait(func(): return main.pets.pet != null, 5.0)
	await check("notre lapin nous suit", main.pets.pet != null and main.pets.pet.bete.espece == "lapin")
	var hens := main.outside.add({"i": "poulailler", "x": -4.5, "z": 6.0, "r": 0.0})
	var barn := main.outside.add({"i": "bergerie", "x": -22.0, "z": -1.0, "r": 0.0, "v": 1})
	if not await check("les deux batiments sont poses", hens != "" and barn != ""):
		await must("ferme en place", false)
	for k: Array in [[hens + ":0", {"e": "poule", "c": 0, "n": "Cocotte", "a": 9, "j": 1, "p": 2}], [barn + ":0", {"e": "mouton", "c": 1, "n": "Pelote", "a": 3, "j": 1, "p": Ferme.WOOL}]]:
		Ferme.store()[k[0]] = k[1]
	main.farm.refresh_all()
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d|%s|%s" % [main.share.code, main.share.link.port, hens, barn])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	var id: int = main.share.friends.keys()[0]
	await check("son compagnon arrive avec lui", await real_wait(func(): return _pet_of(id) != null, 12.0) and _pet_of(id).bete.espece == "nuageon")
	flag("la")
	await until("regarde")
	await check("il n'a rien touche (%s)" % _herd("m"), int(Ferme.store()[hens + ":0"].get("m", 0)) == 0 and int(Ferme.store()[hens + ":0"].a) == 9)
	main.share.set_right(id, 2)
	flag("ramasser")
	await until("soigne")
	await check("il a nourri notre poule (%s)" % _herd("m"), await real_wait(func(): return int(Ferme.store()[hens + ":0"].get("m", 0)) == Clock.tour, 6.0))
	await check("et caline notre mouton (%s)" % _herd("k"), await real_wait(func(): return int(Ferme.store()[barn + ":0"].get("k", 0)) == Clock.tour, 6.0))
	await check("les oeufs et la laine n'ont pas bouge (%s)" % _herd("p"), int(Ferme.store()[hens + ":0"].p) == 2 and int(Ferme.store()[barn + ":0"].p) == Ferme.WOOL)
	flag("vu_soigne")
	await until("triche")
	await pause(1.2)
	await check("ses oeufs inventes sont refuses (%s, %s)" % [_herd("p"), _herd("a")], int(Ferme.store()[hens + ":0"].p) == 2 and int(Ferme.store()[hens + ":0"].a) < 20 and Ferme.store().size() == 2)
	main.share.set_right(id, 3)
	flag("construire")
	await until("recolte")
	await check("il a pris les oeufs et tondu le mouton (%s)" % _herd("p"), await real_wait(func(): return int(Ferme.store()[hens + ":0"].p) == 0 and int(Ferme.store()[barn + ":0"].p) == 0, 6.0))
	await check("une poule de plus : Zelie (%s)" % _herd("n"), await real_wait(func(): return Ferme.store().get(hens + ":1", {}).get("n", "") == "Zelie", 6.0))
	await check("elle se promene chez nous aussi", await real_wait(func(): return main.farm._homes.has(hens) and main.farm._homes[hens].betes.size() == 2, 6.0))
	await until("range")
	await check("un batiment habite ne part pas dans une poche", Jeu.monde.poses.has(hens) and Ferme.store().size() == 3)
	# il change les couleurs du sien
	flag("couleurs")
	await until("change")
	await check("on voit ses nouvelles couleurs (%s)" % str(friend().look.get("compagnon")), await real_wait(func(): return (friend().look.get("compagnon", []) as Array).slice(0, 4) == [Compagnons._ranks().find("nuageon"), 9, 1, 3], 6.0))
	# dans la maison
	main._enter_room_now("maison:salon")
	await until("dedans")
	await check("son compagnon nous rejoint au salon", await real_wait(func(): return _pet_of(id) != null and _pet_of(id).visible and _pet_of(id).pos2().distance_to(friend().pos2()) < 4.0, 8.0))
	await check("le notre aussi est la", main.pets.pet != null and main.pets.pet.visible)
	flag("vu_dedans")
	main._leave_room_now()
	await until("dehors")
	# la nuit passe : chacun voit les mêmes œufs
	Clock.rest()
	await pause(1.0)
	flag("jour", _herd("p"))
	await check("nos poules ont pondu (%s)" % _herd("p"), Ferme.store().values().any(func(r: Dictionary) -> bool: return r.e == "poule" and int(r.p) > 0))
	await give_digest("betes")
	await until("parti")
	await check("son compagnon repart avec lui", await real_wait(func(): return main.pets.pals.is_empty(), 10.0))
	main.share.close()


func ami_betes() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "top": ["tee", 1]})
	Jeu.state.eclats = Jeu.threshold(12)
	Jeu.state.songes = 5000
	Jeu.state.bag = [["ble", 6]]
	Jeu.state["compagnons"] = {"liste": [{"e": "nuageon", "p": 11, "v": 0, "c": 2, "n": "Bulle", "j": 1, "a": 40}], "avec": 0}
	var c := (await until("code", 200.0)).split("|")
	var hens := c[2]
	var barn := c[3]
	main.share.join(_address(), int(c[1]), c[0])
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await until("la")
	await check("le lapin de Mika est la", await real_wait(func(): return _pet_of(1) != null and _pet_of(1).bete.espece == "lapin", 12.0))
	await check("son nom reste chez lui", not JSON.stringify(friend().look).contains("Flocon"))
	await check("sa ferme aussi (%s)" % _herd("n"), Ferme.store().size() == 2 and await real_wait(func(): return main.farm._homes.has(hens) and main.farm._homes[hens].betes.size() == 1, 6.0))
	await check("notre nuageon nous suit chez lui", main.pets.pet != null and main.pets.pet.bete.espece == "nuageon" and main.pets.pet.visible)
	# se promener seulement
	var coop: Interactable = main.farm._homes[hens].acte
	await reach(coop)
	main._act(coop)
	await pause(1.0)
	if main.panel:
		main._go_back()
		await wait(playing, 5.0)
	await check("rien de donne, rien de pris", Jeu.count("ble") == 6 and Jeu.count("oeuf") == 0)
	flag("regarde")
	await until("ramasser")
	await check("le droit de ramasser arrive", await real_wait(func(): return Jeu.right() == 2, 8.0))
	await wait(playing, 5.0)
	await reach(coop)
	main._act(coop)
	await check("la poule est nourrie, un ble de moins (%d)" % Jeu.count("ble"), await real_wait(func(): return Jeu.count("ble") == 5, 6.0))
	await wait(playing, 6.0)
	await check("toujours aucun oeuf dans la poche", Jeu.count("oeuf") == 0)
	var sheep: Bestiole = main.farm._homes[barn].betes[barn + ":0"]
	main.player.teleport(sheep.pos2() + Vector2(0.9, 0.0), Vector2(-1, 0))
	await pause(0.4)
	main.farm._approach(barn + ":0")
	await pause(1.6)
	await wait(playing, 6.0)
	await check("un calin, pas de tonte", Jeu.count("laine") == 0 and int(Ferme.store()[barn + ":0"].get("k", 0)) == Clock.tour)
	flag("soigne")
	await until("vu_soigne")
	# un jeu trafiqué : des œufs, de l'amitié et un mouton sortis de nulle part
	var M := Protocole.M
	main.share.link.send(1, M.BATIR, {"betes": {hens + ":0": Ferme.store()[hens + ":0"].merged({"p": 3, "a": 170}, true), barn + ":1": {"e": "mouton", "c": 0, "n": "Faux", "a": 170, "j": 1, "p": 4}}})
	main.share.link.send(1, M.BATIR, {"betes": {hens + ":0": null}})
	main.share.link.send(1, M.BATIR, {"poses": {hens: null}})
	flag("triche")
	await until("construire")
	await check("le droit de construire arrive", await real_wait(func(): return Jeu.right() == 3, 8.0))
	await wait(playing, 5.0)
	await check("le poulailler a ete rendu tel quel apres la triche", main.farm._homes.has(hens) and main.farm._homes[hens].betes.size() == 1)
	coop = main.farm._homes[hens].acte                    # l'hôte vient de nous le renvoyer : c'est un nouveau
	await reach(coop)
	main._act(coop)
	await check("deux oeufs dans le sac (%d)" % Jeu.count("oeuf"), await real_wait(func(): return Jeu.count("oeuf") == 2, 6.0))
	await wait(playing, 6.0)
	sheep = main.farm._homes[barn].betes[barn + ":0"]
	main.player.teleport(sheep.pos2() + Vector2(0.9, 0.0), Vector2(-1, 0))
	await pause(0.4)
	main.farm._approach(barn + ":0")
	await check("la laine du mouton (%d)" % Jeu.count("laine"), await real_wait(func(): return Jeu.count("laine") >= 1, 6.0))
	await wait(playing, 6.0)
	var had := int(Jeu.state.songes)
	await check("on accueille une poule", Ferme.welcome(hens, 2, "Zelie") == "" and int(Jeu.state.songes) == had - Ferme.price("poule"))
	main.farm.refresh_all()
	main.share.hurry()
	flag("recolte")
	await pause(1.0)
	# ranger le poulailler habité : refusé, avec une explication
	await check("ranger un poulailler habite est refuse : %s" % Ferme.why_stay(hens), Ferme.why_stay(hens) != "" and Jeu.monde.poses.has(hens))
	main.share.link.send(1, M.BATIR, {"poses": {hens: null}})
	await pause(1.0)
	flag("range")
	await until("couleurs")
	Compagnons.current().merge({"p": 9, "v": 1, "c": 3}, true)
	main.pets.refresh()
	await pause(0.5)
	flag("change")
	main._enter_room_now("maison:salon")
	await wait(playing, 8.0)
	await pause(0.5)
	await check("nos deux compagnons sont au salon", await real_wait(func(): return main.pets.pet != null and main.pets.pet.visible and _pet_of(1) != null and _pet_of(1).visible, 8.0))
	flag("dedans")
	await until("vu_dedans")
	main._leave_room_now()
	await wait(playing, 8.0)
	flag("dehors")
	var eggs := await until("jour")
	await check("les memes oeufs des deux cotes (%s / %s)" % [_herd("p"), eggs], await real_wait(func(): return _herd("p") == eggs, 8.0))
	await compare("betes")
	main.share.go_back()
	flag("parti")


# --- une partie privée : tout le monde y fait tout, et elle ne s'éteint jamais ----------------------------------------------------------

func hote_voyage() -> void:
	## Deux amis de la même partie se retrouvent au Monde des Nuages. Chacun y fait son voyage, mais ils se voient et se parlent.
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(18)
	Clock.hour = 14.0
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("ami_pret")
	var trip := main.share.trip
	await check("sur l'ile, personne en voyage", not trip.on and trip.here().is_empty())
	await main.travel.go("nuages", true)
	await must("me voila au Monde des Nuages", await real_wait(func(): return Nuages.here() and playing(), 60.0))
	flag("la_haut")
	await must("l'ami apparait la-haut", await real_wait(func(): return trip.here().size() == 1 and trip.here()[0].noeud.visible, 150.0))
	var a: Ami = trip.here()[0].noeud
	await check("c'est Zoé, avec sa tete a elle", a.nom == "Zoé" and int(a.look.skin) == 6)
	await check("je porte le numero 1", trip._me == 1)
	await check("les boutons pour se parler sont la", main.hud._chat.visible and main.hud._friends.badge == 2)
	flag("je_te_vois")
	await until("place")
	await check("je le vois marcher (%s)" % a.pos2(), await real_wait(func(): return a.pos2().distance_to(Vector2(4.0, 41.0)) < 0.8, 12.0))
	await until("coucou")
	await check("je lis ce qu'il dit : %s" % a.words, await real_wait(func(): return a.words == Partage.PHRASES[0], 8.0))
	await check("il est sur la carte", main.share.on_map().any(func(p: Array) -> bool: return p[0] == "Zoé"))
	main.player.teleport(Vector2(main.walk.nearest_free(a.pos2() + Vector2(0, 1.0))), Vector2(0, -1))
	main.player.face_toward(a.global_position)
	await check("on peut lui faire coucou (%s, %s, a %.1f m)" % [main.current.kind if main.current else "rien", a.inter.enabled, a.pos2().distance_to(main.player.pos2())], await real_wait(func(): return main.current != null and main.current.kind == "ami", 4.0))
	main.share.trip.meet(int(a.id))
	main.share.say(5)
	await shot("ensemble_la_haut")
	flag("reponse", "%.2f|%.2f" % [main.player.pos2().x, main.player.pos2().y])
	await until("lu")
	# je rentre le premier : il reste, et c'est lui qui tient le fil
	await main.travel.go("", true)
	await check("me voila rentre", await real_wait(func(): return not Jeu.away() and playing(), 90.0))
	await check("je ne traine plus le voyage", not trip.on and trip.here().is_empty())
	flag("rentre")
	await until("seul")
	await check("il me retrouve sur l'ile", await real_wait(func(): return main.share.company() or main.share.role == "ami" and main.share.stage == "joue", 90.0))


func ami_voyage() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Clock.hour = 14.0
	Jeu.save_game()
	Jeu.has_save = true
	var c := await until("code", 200.0)
	var why := await main.share.gate.enter({"code": c})
	await must("la porte s'ouvre (%s)" % why, why == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	flag("ami_pret")
	await until("la_haut", 120.0)
	await real_wait(func(): return main.share.role != "ami" or playing(), 5.0)
	await real_wait(func(): return playing(), 60.0)
	var trip := main.share.trip
	await main.travel.go("nuages", true)
	await must("moi aussi, au Monde des Nuages", await real_wait(func(): return Nuages.here() and playing(), 90.0))
	await must("je vois Mika", await real_wait(func(): return trip.here().size() == 1 and trip.here()[0].noeud.visible, 40.0))
	var a: Ami = trip.here()[0].noeud
	await check("c'est bien lui", a.nom == "Mika" and int(a.look.skin) == 3 and trip._me == 2)
	await until("je_te_vois")
	main.player.go_to(Vector2(4.0, 41.0))
	await wait(func(): return main.player.pos2().distance_to(Vector2(4.0, 41.0)) < 0.6, 15.0)
	flag("place")
	main.share.say(0)
	flag("coucou")
	var at := (await until("reponse")).split("|")
	await check("il vient a cote de moi", await real_wait(func(): return a.pos2().distance_to(Vector2(float(at[0]), float(at[1]))) < 0.8, 10.0))
	await check("et il me repond : %s" % a.words, await real_wait(func(): return a.words == Partage.PHRASES[5], 8.0))
	flag("lu")
	await until("rentre", 120.0)
	await check("il est reparti", await real_wait(func(): return trip.here().is_empty(), 20.0))
	await check("je tiens le fil a mon tour", await real_wait(func(): return trip._me == 1, 25.0))
	await main.travel.go("", true)
	await check("me voila rentree", await real_wait(func(): return not Nuages.here() and playing(), 90.0))
	flag("seul")
	await check("on se retrouve sur l'ile", await real_wait(func(): return main.share.company() or main.share.role == "ami" and main.share.stage == "joue", 90.0))


func hote_prive() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(16)
	Jeu.state.day = 6
	Clock.hour = 17.0
	Jeu.state.songes = 3000
	Jeu.state.reserve["bois"] = 40
	var who: String = Residents.ids().filter(func(w: String) -> bool: return not Citadins.is_one(w))[0]
	Jeu.state.habitants[who] = {"etat": "tente", "jour": Clock.today(), "tente": Residents.TENT}
	Jeu.state["visiteurs"] = {"qui": who, "jour": Clock.today(), "prochain": Clock.today() + 2, "vus": {who: Clock.today()}}
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	await check("un code de six signes (%s)" % main.share.code, main.share.code.length() == Salon.LONG and Salon.tidy_code(main.share.code) == main.share.code)
	await check("c'est ma partie", Salon.on() and Salon.boss())
	flag("code", "%s|%d|%s" % [main.share.code, main.share.link.port, who])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("a_fait")
	await check("le projet vote par l'ami", Mairie.has("bancs"))
	await check("la maison s'agrandit : c'est lui qui l'a demande", int(Jeu.monde.maison.niveau) == 2)
	await check("le visiteur reste, grace a lui", Residents.invited(who))
	await check("il a baptise l'ile", Jeu.monde.nom == "Les Deux Vagues")
	await check("l'arbre abattu l'est ici aussi", not Jeu.monde.arbres.has(await until("arbre")))
	await check("la reserve est commune (%d bois)" % Jeu.stored("bois"), Jeu.stored("bois") == 30)
	# il se couche, je dis oui
	flag("dors")
	await must("on me demande si je dors aussi", await real_wait(func(): return main.panel is Question and main.panel.heading == "On dort aussi ?", 20.0))
	await shot("on_dort_aussi")
	await press_text("Oui, une petite sieste")
	await check("tout le monde a dormi, l'ile s'est renouvelee", await real_wait(func(): return Clock.tour == 7 and playing(), 30.0))
	await check("et il est toujours la vraie heure (%s)" % Clock.label(), absf(Clock.hour - 17.0) < 0.6)
	flag("reveil", str(Clock.tour))
	# il recommence, je dis non
	await until("encore")
	await must("il redemande", await real_wait(func(): return main.panel is Question and main.panel.heading == "On dort aussi ?", 20.0))
	await press_text("Pas maintenant")
	await until("refus_vu")
	await check("personne n'a dormi", Clock.tour == 7)
	# mon téléphone s'éteint d'un coup
	main.save()
	var kept := main.share.code
	var purse := int(Jeu.state.songes)
	main.share.set_process(false)
	main.share.search.stop()             # un téléphone éteint libère ses portes
	main.share.gate.scout.stop()
	main.process_mode = Node.PROCESS_MODE_DISABLED      # éteint pour de bon : même les habitants se taisent (leurs mots partaient encore)
	flag("eteint")
	await until("a_la_suite", 120.0)
	main.process_mode = Node.PROCESS_MODE_INHERIT
	# je le rallume : j'y retourne depuis le titre
	main.share.tress.close()
	main.share.role = ""
	main.share.stage = ""
	main.share.set_process(true)
	main.share.hang_up()
	await main._back_to_title()
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 30.0)
	await press_text("Multijoueur")
	await pause(0.5)
	await press_text("Mes parties privées")
	await pause(0.5)
	await shot("mes_parties")
	await tap_tile("_commune")
	await pause(3.0)
	log_line("porte : occupee=%s role=%s etape=%s trouvees=%s vue=%s erreur=%s signe=%s cle=%s mode=%s" % [main.share.gate.busy, main.share.role, main.share.stage, main.share.gate.scout.found, main.layer.get_children().filter(func(n): return n is AmisPanel).map(func(n): return n.view), main.share.refused_why, Salon.sign(String(Jeu.peek("_commune").salon.id)), main.share._key, main.mode])
	await must("je retrouve ma partie, animee par lui", await real_wait(func(): return main.share.stage == "joue" and playing(), 60.0))
	await check("invite chez moi, avec tous les droits", Jeu.partner() and Salon.boss() and main.share.role == "ami")
	await check("ce qu'il a fait sans moi est la", Jeu.monde.nom == "Sans Mika")
	await check("mes piecettes n'ont pas bouge (%d, %d)" % [purse, int(Jeu.state.songes)], int(Jeu.state.songes) == purse)
	await check("le code est le meme", String(Salon.card().code) == kept)
	flag("de_retour")
	# il s'en va poliment : je reprends la suite
	await until("parti")
	for k in 1:
		await pause(1.0)
		log_line("suite : occupee=%s role=%s etape=%s liaison=%s mode=%s occupe=%s" % [main.share.gate.busy, main.share.role, main.share.stage, main.share.link.active(), main.mode, main._busy])
	await check("je reprends la suite", await real_wait(func(): return main.share.role == "hote" and playing() and not Jeu.guest(), 60.0))
	await check("l'ile est intacte", Jeu.monde.nom == "Sans Mika" and int(Jeu.monde.maison.niveau) == 2 and Clock.tour == 7)
	main.save()
	await check("et je peux toujours changer le code", await main.share.orders.ask("code", [Salon.fresh_code()]) and String(Salon.card().code) != kept)


func ami_prive() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Clock.hour = 17.0                    # deux téléphones ont la même heure : celle de Mika
	Jeu.state.songes = 40
	Jeu.save_game()
	Jeu.has_save = true
	var c := (await until("code", 200.0)).split("|")
	var why := await main.share.gate.enter({"code": c[0]})
	await must("la porte s'ouvre avec le code seul (%s)" % why, why == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await check("ici, je peux tout faire", Jeu.partner() and Jeu.own() and not Salon.boss())
	Jeu.state.songes = 9000
	await check("je vote un projet", await Mairie.launch("bancs", main.share))
	await check("pas deux fois", not await Mairie.launch("bancs", main.share))
	await check("je le paie (%d)" % int(Jeu.state.songes), int(Jeu.state.songes) == 9000 - 500)
	await check("j'agrandis la maison", await main.share.orders.ask("travaux", [2]))
	await check("les travaux se voient chez moi", await real_wait(func(): return not Ouvrages.current().is_empty(), 6.0))
	await check("je paie pour finir tout de suite", await Ouvrages.rush("maison", main.share))
	await check("la maison est prete", await real_wait(func(): return int(Jeu.monde.maison.niveau) == 2, 8.0))
	await check("j'invite le visiteur", await main.share.orders.ask("reste", [c[2]]))
	await check("je baptise l'ile", await main.share.orders.ask("nom", ["Les Deux Vagues"]))
	await check("seul le createur change le code", not await main.share.orders.ask("code", [Salon.fresh_code()]))
	await check("le bois de la reserve est a tous", Jeu.stored("bois") == 40 and Jeu.use("bois", 10))
	var tree: String = main.nature.trees.keys()[0]
	Jeu.state.outils.append("hache") if not Jeu.has_tool("hache") else null
	var at: Vector3 = main.nature.trees[tree].global_position
	main.player.teleport(main.walk.nearest_free(Vector2(at.x + 1.2, at.z)))
	await main.wood.fell(tree)
	await check("l'arbre est tombe, il reste la souche", not Jeu.monde.arbres.has(tree) and await real_wait(func(): return Jeu.monde.poses.values().any(func(o: Dictionary) -> bool: return o.i == "tabouret_souche"), 5.0))
	flag("arbre", tree)
	await pause(1.0)
	flag("a_fait")
	await until("dors")
	await check("je me couche", await main.share.orders.ask("dodo", []))
	await check("j'attends les autres", await real_wait(func(): return main.panel is Question and main.panel.heading == "On s'endort…", 6.0))
	var day := int(await until("reveil", 60.0))
	await check("je me reveille avec lui, tour %d" % Clock.tour, await real_wait(func(): return playing() and Clock.tour == day, 20.0))
	await pause(1.0)
	flag("encore")
	await main.share.orders.ask("dodo", [])
	await check("il n'a pas sommeil : la question se referme", await real_wait(func(): return not main.share.night.asked and not (main.panel is Question), 30.0))
	flag("refus_vu")
	await until("eteint")
	await must("je prends la suite", await real_wait(func(): return main.share.role == "hote" and playing() and not Jeu.guest(), 90.0))
	await check("l'ile entiere est chez moi", Mairie.has("bancs") and Residents.invited(c[2]) and Jeu.monde.nom == "Les Deux Vagues" and Clock.tour == day)
	await check("mes affaires aussi", int(Jeu.state.songes) < 9000 and Jeu.state.name == "Zoé")
	await check("le meme code", main.share.code == c[0])
	await main.share.orders.ask("nom", ["Sans Mika"])
	flag("a_la_suite")
	await must("il revient", await real_wait(func(): return main.share.company(), 90.0))
	await until("de_retour")
	await pause(1.0)
	main.save()
	await main._back_to_title()
	flag("parti")
	await check("je suis rentre au titre", main.mode == Main.Mode.TITRE and Jeu.slot == "")
	await check("ma partie solo n'a pas bouge", int(Jeu.state.songes) == 40)
	await check("la partie privee est dans ma liste", Salon.mine().size() == 1 and Salon.mine()[0].ile == "Sans Mika")
	await until("fini_hote1", 90.0)


# --- chacun chez soi, par internet, puis plus personne : l'île attend sur le serveur ---------------------------------------------------------

func hote_loin() -> void:
	Porte.wifi_off = true
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(16)
	Jeu.state.day = 6
	Clock.hour = 10.0
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	await must("la porte d'internet s'ouvre", await real_wait(func(): return main.share.tress.web.active() and main.share.tress.web.hosting, 15.0))
	await check("l'ile est gardee par le serveur", await real_wait(func(): return int(Salon.card().rev) > 0, 20.0))
	log_line("taille : %d octets" % Salon.to_bytes(Salon.pack()).size())
	flag("code", main.share.code)
	await must("un ami arrive par internet", await real_wait(func(): return main.share.company(), 120.0))
	var a := friend()
	await check("il est loin", main.share.link.far(a.id))
	await until("bouge")
	await check("je le vois marcher", await real_wait(func(): return a.slow and a.pos2().distance_to(Vector2(-4.0, 2.0)) < 2.5, 12.0))
	await main.share.orders.ask("nom", ["Entre deux villes"])
	flag("nomme")
	await until("vu")
	# je m'en vais : il continue seul
	main.save()
	await main._back_to_title()
	flag("parti")
	await until("vide", 120.0)
	await pause(1.0)
	# plus personne. Je reviens : l'île a avancé sans moi
	var why := await main.share.gate.enter({"slot": "_commune", "id": Jeu.peek("_commune").salon.id, "code": Jeu.peek("_commune").salon.code})
	await must("je rentre (%s)" % why, why == "" and await real_wait(func(): return main.share.role == "hote" and main.panel is AmisPanel, 60.0))
	await press_icon("fermer")
	log_line("tour %d, rev %d" % [int(Salon.card().tour), int(Salon.card().rev)])
	await check("il a renomme l'ile, et c'est la bonne copie (%s)" % Jeu.monde.nom, Jeu.monde.nom == "Zoé était là")
	await check("mes affaires sont a moi", Jeu.state.name == "Mika" and int(Jeu.state.songes) >= 900)
	flag("reviens")
	await must("il me retrouve", await real_wait(func(): return main.share.company(), 90.0))
	await until("fini_ami1", 60.0)


func ami_loin() -> void:
	Porte.wifi_off = true
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Jeu.save_game()
	Jeu.has_save = true
	var c := await until("code", 200.0)
	await check("un faux code n'ouvre rien", await main.share.gate.enter({"code": "BCDFGH"}) != "")
	var why := await main.share.gate.enter({"code": c})
	await must("on entre par internet (%s)" % why, why == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 60.0))
	await check("par internet", main.share.by_web() and Jeu.partner())
	main.player.teleport(Vector2(-4.0, 2.0))
	await pause(1.0)
	flag("bouge")
	await until("nomme")
	await check("les nouvelles arrivent", await real_wait(func(): return Jeu.monde.nom == "Entre deux villes", 8.0))
	flag("vu")
	await until("parti", 60.0)
	await must("je prends la suite", await real_wait(func(): return main.share.role == "hote" and playing() and not Jeu.guest(), 60.0))
	await main.share.orders.ask("nom", ["Zoé était là"])
	await must("le serveur suit", await real_wait(func(): return main.share.tress.web.active() and main.share.tress.web.hosting, 20.0))
	main.save()
	await main._back_to_title()
	await pause(1.5)
	flag("vide")
	await until("reviens", 120.0)
	var p: Dictionary = Salon.mine()[0]
	why = await main.share.gate.enter({"slot": p.slot, "id": p.id, "code": p.code})
	await check("je le retrouve (%s)" % why, why == "" and await real_wait(func(): return main.share.stage == "joue" and playing(), 60.0))
	await check("un telephone neuf n'a que le code", Salon.mine().size() == 1)


# --- d'une partie privée, on part partout : la grande ville, les îles à ressources ; et l'on se retrouve ----------------------------

func hote_sortie() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(16)
	Jeu.state.day = 6
	Clock.hour = 10.0
	Settings.set_v("ville_internet_vu", true)
	Assemblee.anywhere = true
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("pret")
	# elle part seule en ville
	flag("pars")
	await check("elle a pris le paquebot : je reste sur l'ile", await real_wait(func(): return not main.share.company(), 60.0) and main.share.role == "hote" and playing() and not Jeu.in_town())
	await until("en_ville", 120.0)
	await main.share.orders.ask("nom", ["Pendant la croisiere"])
	main.save()
	# je la rejoins : on se voit en arrivant
	await _embark()
	await must("on se retrouve en ville", await real_wait(func(): return main.share.players() == 2 and _see("Zoé") != null and _see("Zoé").visible, 40.0))
	await check("en ville, l'ile n'est a personne d'autre", not Jeu.guest() and Jeu.in_town())
	flag("vus")
	await until("vue_aussi")
	# elle rentre la premiere, puis moi : je la retrouve sur l'ile
	flag("rentre")
	await until("rentree", 120.0)
	await main.city.leave()
	await must("rentre a la maison", await real_wait(func(): return not Jeu.in_town() and playing(), 90.0))
	await must("elle anime l'ile, je la rejoins", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue" and _see("Zoé") != null, 60.0))
	await check("invite chez moi, avec tous les droits", Jeu.partner() and Salon.boss())
	log_line("nom de l'ile : %s" % Jeu.monde.nom)
	flag("ensemble")
	# elle part sur une ile a ressources ; je reprends la suite, l'ile reste allumee
	await until("en_mer", 120.0)
	await check("je reprends la suite", await real_wait(func(): return main.share.role == "hote" and playing() and not Jeu.guest(), 60.0))
	flag("suite")
	await must("elle revient de voyage", await real_wait(func(): return main.share.company(), 150.0))
	await until("fini_ami1", 60.0)


func ami_sortie() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Jeu.save_game()
	Jeu.has_save = true
	Settings.set_v("ville_internet_vu", true)
	Assemblee.anywhere = true
	var c := await until("code", 200.0)
	var why := await main.share.gate.enter({"code": c})
	await must("on entre (%s)" % why, why == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 60.0))
	flag("pret")
	await until("pars")
	await check("la grande ville est ouverte, au niveau de l'ile", main.city.reachable())
	await _embark()
	await check("en ville, je suis chez personne", Jeu.in_town() and not Jeu.guest())
	flag("en_ville")
	await must("Mika me rejoint", await real_wait(func(): return main.share.players() == 2 and _see("Mika") != null and _see("Mika").visible, 150.0))
	await until("vus")
	flag("vue_aussi")
	await until("rentre")
	await main.city.leave()
	await must("rentree", await real_wait(func(): return not Jeu.in_town() and playing(), 90.0))
	await check("personne d'autre : j'anime l'ile", await real_wait(func(): return main.share.role == "hote" and not Jeu.guest() and Salon.on(), 40.0))
	flag("rentree")
	await must("il me retrouve", await real_wait(func(): return main.share.company(), 150.0))
	await until("ensemble")
	# une ile a ressources
	Jeu.add_item("perle_reve", 1, true)
	var isle: String = Voyages.ILES.keys()[0]
	main.travel.leave_for(isle)
	await must("avec un ami ici, on demande d'abord avec qui", await real_wait(func(): return main.panel is ChoixPanel, 12.0))
	await pause(0.5)
	await tap_tile("Tout seul")
	await must("sur l'ile a ressources", await real_wait(func(): return main.data.id() == isle and playing(), 90.0))
	await check("chez soi, avec son sac", not Jeu.guest() and Jeu.state.name == "Zoé")
	flag("en_mer")
	await until("suite", 120.0)
	await main.travel.go("")
	await must("de retour, avec lui", await real_wait(func(): return main.data.id() == "" and playing() and main.share.role == "ami" and main.share.stage == "joue", 90.0))
	await check("l'ile est la meme", Jeu.partner() and String(Salon.card().code) == c)


# --- la piste, la lumière de minuit et la faim, dans une partie privée ----------------------------------------------------------------------

func _to_the_flag() -> void:
	## Finit la course en tête, sans attendre les trois tours.
	await wait(func(): return main.skates.step == "course", 30.0)
	var r := main.skates.race
	r.help = true
	r.me.s = r._long * 3.0 - 24.0
	r.me.lap = 2
	for o: Dictionary in r.racers:
		if not o.moi:
			o.s = r.me.s - 6.0 - 3.0 * o.k
			o.lap = 2
	await check("l'arrivee, puis le classement", await wait(func(): return main.panel is ArriveePanel, 60.0))


func _one_night() -> int:
	## Entre dans la lumière, éclate deux ou trois ombres, échange ses points, rentre. Rend les piécettes gagnées.
	var m := main.midnight
	var spot := m.spot
	main.player.teleport(spot + Vector2(0.3, 0.2), Vector2(0, -1))
	await check("aspire", await wait(func(): return main.inside and main.room is GrandeCage and main.box.is_open(), 60.0))
	flag("cage_%s" % role)
	await until("cage_%s" % ("ami" if role == "hote" else "hote"))
	await pause(0.5)
	await check("chacun sa cage : on ne s'y voit pas", friend() != null and not friend().visible and friend().lieu == Minuit.LIEU)
	await talk_through(["Je suis prêt"], 8)
	if await real_wait(func(): return main.panel is ChoixPanel, 6.0):      # avec un ami sur l'île, on demande d'abord avec qui
		await pause(0.4)
		await tap_tile("Tout seul")
	await must("ca commence", await wait(func(): return m.game != null and m.game.running, 30.0))
	var g := m.game
	await wait(func(): return g.foes.any(func(f: Dictionary) -> bool: return f.born > 1.0), 12.0)
	for f: Dictionary in g.foes.duplicate().slice(0, 3):
		g._hit(f, 99)
	g.time = 177.0
	await check("fini", await wait(func(): return Minuit.mine().parties == 1 and playing(), 40.0))
	var pts := int(Minuit.mine().pts)
	var purse := int(Jeu.state.songes)
	var o := Vector2(Interieur.ORIGIN.x + GrandeCage.MACHINE.x, Interieur.ORIGIN.z + GrandeCage.MACHINE.z)
	main.player.teleport(o + Vector2(0, 1.7), Vector2(0, -1))
	await wait(func(): return main.current != null and main.current.kind == "machine", 4.0)
	await act()
	await wait(func(): return main.box.is_open(), 6.0)
	await talk_through(["Échanger"], 6)
	await check("retour au village avec %d piecettes" % pts, await wait(func(): return not main.inside and playing(), 60.0) and int(Jeu.state.songes) >= purse + pts and pts > 0)
	return pts


func hote_aventure() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(12)
	Jeu.state.day = 6
	Clock.hour = 15.0
	Jeu.state.reserve["pomme"] = 6
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	var a := Affiche.spot_of("panneau_fetes")
	var b := Affiche.spot_of("portail_rollers")
	await check("le panneau et le portail sont poses", a != Vector2.INF and b != Vector2.INF)
	flag("endroits", "%.2f %.2f %.2f %.2f" % [a.x, a.y, b.x, b.y])
	await until("mange")
	await check("l'ami a mange, pas moi (%.0f)" % Ventre.faim(), Jeu.stored("pomme") == 4)
	# la piste, ensemble
	await until("en_piste")
	await check("il n'est plus sur l'ile", await real_wait(func(): return friend().lieu == Rollers.LIEUX.roller and not friend().visible, 8.0))
	main.skates.go("roller")
	await wait(func(): return main.inside and main.room is PisteEtincelle and playing(), 30.0)
	await check("on se voit au bord de la piste", await real_wait(func(): return friend().visible, 8.0))
	flag("cote_a_cote")
	await until("depart")
	await pause(3.0)
	await check("il roule en patins sous mes yeux (%s)" % friend().ride.id, await real_wait(func(): return friend().visible and friend().ride.id != "", 10.0))
	main.skates.start()
	await _to_the_flag()
	await check("mes points a moi (%d)" % int(Rollers.mine().pts), int(Rollers.mine().courses) == 1 and int(Rollers.mine().pts) > 0)
	await press_icon("fermer")
	await wait(playing, 8.0)
	flag("arrive", str(int(Rollers.mine().pts)))
	await until("arrive_ami")
	main._go_out()
	await wait(func(): return not main.inside and playing(), 20.0)
	# minuit
	Clock.hour = 22.05
	main.day.apply(22.05)
	await check("la lumiere brille", await wait(main.midnight.shining, 10.0))
	flag("lumiere", "%.2f %.2f" % [main.midnight.spot.x, main.midnight.spot.y])
	await until("vu_lumiere")
	await _one_night()
	flag("nuit_hote")
	await until("nuit_ami")
	await check("eteinte pour moi jusqu'a demain", not main.midnight.available())
	await check("on se revoit sur l'ile", await real_wait(func(): return friend().visible and friend().lieu == "", 10.0))
	await give_digest("aventure")
	await until("parti")
	main.save()


func ami_aventure() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Jeu.save_game()
	Jeu.has_save = true
	var c := (await until("code", 200.0)).split("|")
	var why := await main.share.gate.enter({"code": c[0]})
	await must("la porte s'ouvre (%s)" % why, why == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	var w := (await until("endroits")).split_floats(" ")
	var a := Affiche.spot_of("panneau_fetes")
	var b := Affiche.spot_of("portail_rollers")
	await check("le meme panneau, le meme portail", a.distance_to(Vector2(w[0], w[1])) < 0.1 and b.distance_to(Vector2(w[2], w[3])) < 0.1)
	await check("un seul de chaque", Jeu.monde.poses.values().filter(func(o: Dictionary) -> bool: return o.i in ["panneau_fetes", "portail_rollers"]).size() == 2)
	main.board.open("rollers")
	await check("je lis les evenements", await wait(func(): return main.panel is AffichePanel, 6.0))
	await press_icon("fermer")
	await wait(playing, 8.0)
	# j'ai faim : des pommes de la réserve commune
	Jeu.state.ventre.faim = 40.0
	await check("deux pommes de la reserve", Jeu.use("pomme", 2))
	Jeu.add_item("pomme", 2)
	var before := Ventre.faim()
	Jeu.use("pomme", 1)
	main.meals.swallow("pomme")
	await check("ma barre remonte (%.0f, %.0f)" % [before, Ventre.faim()], Ventre.faim() > before)
	await pause(1.0)
	flag("mange")
	main.skates.go("roller")
	await check("la Piste Etincelle", await wait(func(): return main.inside and main.room is PisteEtincelle and playing(), 30.0))
	flag("en_piste")
	await until("cote_a_cote")
	await check("mon ami est la aussi", await real_wait(func(): return friend().visible and friend().lieu == Rollers.LIEUX.roller, 8.0))
	main.skates.start()
	await wait(func(): return main.skates.step == "course", 30.0)
	flag("depart")
	await pause(6.0)
	await _to_the_flag()
	await check("mes points a moi (%d)" % int(Rollers.mine().pts), int(Rollers.mine().courses) == 1 and int(Rollers.mine().pts) > 0)
	await press_icon("fermer")
	await wait(playing, 8.0)
	await until("arrive")
	flag("arrive_ami")
	main._go_out()
	await wait(func(): return not main.inside and playing(), 20.0)
	var l := (await until("lumiere")).split_floats(" ")
	await check("la meme lumiere, au meme endroit", await real_wait(func(): return main.midnight.shining() and main.midnight.spot.distance_to(Vector2(l[0], l[1])) < 0.1, 12.0))
	flag("vu_lumiere")
	await _one_night()
	flag("nuit_ami")
	await until("nuit_hote")
	await compare("aventure")
	main.save()
	await main._back_to_title()
	flag("parti")
	await until("fini_hote1", 90.0)


# --- le petit bateau, dans une partie privée ----------------------------------------------------------------------------------------

func hote_mer() -> void:
	## Zoé achète le bateau de l'île avec la réserve commune ; chacun a le sien au ponton, on se croise en mer, et elle rallume le phare pour tous.
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(16)
	Jeu.state.day = 6
	Clock.hour = 11.0
	Jeu.state.songes = 100
	for m: Array in [["bois", 60], ["fibre", 30], ["minerai", 12]]:
		Jeu.state.reserve[m[0]] = m[1]
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("achete")
	await check("elle a achete le bateau de l'ile : il est aussi a moi", await real_wait(Navigation.owned, 8.0) and Vehicules.color_of("bateau") == 2)
	await check("la reserve commune a paye le bois (%d)" % Jeu.stored("bois"), await real_wait(func(): return Jeu.stored("bois") == 20 and Jeu.stored("minerai") == 4, 6.0))
	await check("ma bourse n'a pas paye (%d)" % int(Jeu.state.songes), int(Jeu.state.songes) >= 100)      # l'étape de quête, elle, rapporte un peu à tous
	await check("il m'attend au ponton, sans pancarte", await real_wait(func(): return is_instance_valid(main.sea._boat) and not is_instance_valid(main.sea._sign), 6.0))
	main.player.teleport(main.sea.shore_pos(), Vector2(0, 1))
	await pause(0.3)
	await main.sea.board()
	await check("je suis a bord", main.player.floats())
	flag("mika_en_mer")
	await until("zoe_en_mer")
	await check("je la vois dans son bateau", await real_wait(func(): return friend() != null and friend().ride.id == "bateau", 8.0))
	await check("il se pose sur l'eau", await real_wait(func(): return friend() != null and absf(friend().global_position.y) < 0.12, 5.0))
	await until("phare")
	await check("le phare brille chez moi aussi", await real_wait(Navigation.lit, 8.0) and await real_wait(func(): return main.sea.decor.lit, 4.0))
	await check("son ilot compte pour l'ile", await real_wait(func(): return Navigation.found() >= 1 and int(Jeu.state.stats.get("ilot_phare", 0)) >= 1, 8.0))
	await check("on ne le repare pas deux fois", not main.sea.light_up())
	main.save()
	await check("en mer, ma partie s'enregistre au ponton", Vector2(Jeu.state.pos[0], Jeu.state.pos[1]).distance_to(main.sea.shore_pos()) < 0.1)
	flag("vu")
	await until("fin")


func ami_mer() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Clock.hour = 11.0
	Jeu.save_game()
	Jeu.has_save = true
	var why := await main.share.gate.enter({"code": await until("code", 200.0)})
	await must("la porte s'ouvre (%s)" % why, why == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	Jeu.state.songes = 9000
	await check("personne ne l'a encore", not Navigation.owned())
	await check("j'achete le bateau", Navigation.buy(2) == "" and Navigation.owned())
	await check("je le paie", int(Jeu.state.songes) == 9000 - int(Navigation.fiche().prix))
	await pause(0.6)
	flag("achete")
	await until("mika_en_mer")
	await check("je vois Mika a bord", await real_wait(func(): return friend() != null and friend().ride.id == "bateau", 8.0))
	main.player.teleport(main.sea.shore_pos(), Vector2(0, 1))
	await must("mon bateau est la aussi", await real_wait(func(): return is_instance_valid(main.sea._boat), 6.0))
	await main.sea.board()
	await check("a bord, moi aussi", main.player.floats())
	flag("zoe_en_mer")
	await pause(1.0)
	await check("je debarque au phare", await _go_ashore("phare"))
	Jeu.add_item("verre_poli", Navigation.VERRES, true)
	await wait(playing, 8.0)
	await main.sea._repair()
	await check("je rallume le phare pour toute l'ile", await real_wait(Navigation.lit, 8.0))
	await check("les six verres sont utilises", Jeu.count("verre_poli") == 0)
	await pause(0.6)
	flag("phare")
	await until("vu")
	flag("fin")


# --- les abysses, à deux ----------------------------------------------------------------------------------------------------------------------

func _to_sea(k: int) -> void:
	## Sur son bateau, au large. « k » : l'un à côté de l'autre, pas l'un dans l'autre.
	main.player.teleport(main.sea.shore_pos(), Vector2(0, 1))
	await must("mon bateau est au ponton", await real_wait(func(): return is_instance_valid(main.sea._boat), 8.0))
	await main.sea.board()
	await must("a bord", main.player.floats())
	var far := Vector2.INF
	for r: float in [70.0, 76.0, 82.0]:
		for a in 24:
			var q := Vector2.from_angle(a * TAU / 24.0) * r
			if far == Vector2.INF and Navigation.offshore(main.walk, q) and Large.islet_at(q, 16.0) == "" and Navigation.deep(main.walk, q, 13.0):
				far = q
	far += far.normalized().orthogonal() * 4.0 * k
	main.player.global_position = Vector3(far.x, 0, far.y)
	main.player.dir = -far.normalized()
	await pause(1.0)


func _under(l: LieuAbysses, x: float, z: float) -> void:
	var q := l.sol.free_spot(l._w(Vector2(x, z)))
	main.player.global_position.x = q.x
	main.player.global_position.z = q.y
	main.player.stop_path()
	main.abyss._lift = 0.0
	main.abyss._vy = 0.0
	main.abyss._height(1.0)


func _dive_with(nom: String, k: int) -> void:
	## La même histoire pour les deux : sauter, se voir nager, plonger, se retrouver au fond, chacun ses trouvailles, chacun son temple.
	var other := func() -> Ami: return friend()
	await _to_sea(k)
	flag(nom + "_en_mer")
	var it := "zoe" if nom == "mika" else "mika"
	await until(it + "_en_mer")
	await check("je vois l'autre dans son bateau", await real_wait(func(): return other.call() != null and other.call().ride.id == "bateau", 8.0))
	main.sea.overboard()
	await check("je saute a l'eau", await real_wait(func(): return main.player.swimming and playing(), 8.0))
	flag(nom + "_a_l_eau")
	await until(it + "_a_l_eau")
	await check("je le vois nager, en combinaison, sans son bateau", await real_wait(func(): return other.call().avatar.base_loop in ["swim", "float"] and other.call().ride.id == "" and String(other.call().avatar.look.top[0]) == Plongee.SUIT, 8.0))
	main.abyss.dive()
	await must("je plonge", await real_wait(func(): return main.inside and main.room is LieuAbysses and playing(), 20.0))
	var l := main.room as LieuAbysses
	_under(l, 1.5 * k, -4.0)
	flag(nom + "_au_fond", ",".join(l.finds.keys()))
	var his := await until(it + "_au_fond")
	await check("on se retrouve au fond, casque et bouteille sur le dos", await real_wait(func(): return other.call().visible and other.call().lieu == "abysses" and String(other.call().avatar.look.hat[0]) == Abysses.CASQUE and String(other.call().avatar.look.bag[0]).begins_with("bouteille_"), 10.0))
	await check("il nage a la bonne hauteur (%.1f)" % (other.call().global_position.y - main.player.global_position.y), await real_wait(func(): return absf(other.call().global_position.y - main.player.global_position.y) < 1.2, 6.0))
	await check("la mer a pose les memes choses pour les deux", his == ",".join(l.finds.keys()) and l.finds.size() == Abysses.PRISES)
	flag(nom + "_vu")
	await until(it + "_vu")
	# les deux prennent la même : chacun a la sienne
	var n: int = l.finds.keys()[0]
	var id: String = l.finds[n][1].data.id
	var had := Jeu.total(id)
	main._act(l.finds[n][1])
	await check("je ramasse %s" % id, await real_wait(func(): return Jeu.total(id) == had + 1, 5.0))
	flag(nom + "_pris")
	await until(it + "_pris")
	await pause(0.8)
	await check("chacun la sienne : rien d'autre ne disparait", l.finds.size() == Abysses.PRISES - 1)


func hote_abysses() -> void:
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(16)
	Jeu.state.day = 6
	Clock.hour = 11.0
	Jeu.state.outfits.append_array([Plongee.SUIT, Abysses.CASQUE, Abysses.BOUTEILLES[0]])
	Vehicules.store().a[Navigation.ID] = 0
	await _start_state()
	main.sea._moor()
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("prete")
	await _dive_with("mika", 1)
	await until("zoe_au_temple")
	await check("elle est entree dans son temple : je ne la vois plus", await real_wait(func(): return not friend().visible, 8.0))
	main.abyss.surface()
	await check("je remonte, dans l'eau, a cote de mon bateau", await real_wait(func(): return not main.inside and main.player.swimming and playing(), 15.0) and is_instance_valid(main.sea._boat))
	flag("mika_remonte")
	await until("zoe_remontee")
	await check("je la revois nager", await real_wait(func(): return friend() != null and friend().visible and friend().lieu == "" and friend().avatar.base_loop in ["swim", "float"], 10.0))
	flag("vu_mika")
	await until("fin")


func ami_abysses() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Clock.hour = 11.0
	Jeu.state.outfits.append(Plongee.SUIT)
	Jeu.save_game()
	Jeu.has_save = true
	var why := await main.share.gate.enter({"code": await until("code", 200.0)})
	await must("la porte s'ouvre (%s)" % why, why == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	if not Jeu.state.outfits.has(Plongee.SUIT):
		Jeu.state.outfits.append(Plongee.SUIT)
	await check("le bateau de l'ile est aussi a moi", await real_wait(Navigation.owned, 8.0))
	flag("prete")
	await _dive_with("zoe", -1)
	main.abyss.air = 200.0
	await main._go_in("temple")
	await check("dans le temple, je suis chez moi, seule", await real_wait(func(): return main.room is LieuTemple and playing(), 15.0) and not friend().visible)
	flag("zoe_au_temple")
	await until("mika_remonte")
	main._go_out("abysses")
	await must("je ressors du temple", await real_wait(func(): return main.room is LieuAbysses and playing(), 15.0))
	main.abyss.surface()
	await check("je remonte aussi", await real_wait(func(): return not main.inside and main.player.swimming and playing(), 15.0))
	await check("on se revoit a la surface", await real_wait(func(): return friend() != null and friend().visible and friend().lieu == "", 10.0))
	flag("zoe_remontee")
	await until("vu_mika")
	flag("fin")


# --- l'arène et le manoir, à deux ------------------------------------------------------------------------------------------------------

func _fight(robot: Callable) -> Array:
	## Joue la partie en cours jusqu'au bout. Rend [score ou points, gagné].
	var d := main.defis
	var g := d.game
	g.set("robot", robot)
	var last := []
	while is_instance_valid(g) and g.running and g.t < 900.0:
		if g is Boxe:
			last = (g as Boxe).score.duplicate()
		await get_tree().process_frame
	if is_instance_valid(g):
		if g is Boxe:
			last = (g as Boxe).score.duplicate()
		elif g is Donjon:
			last = [(g as Donjon).won, (g as Donjon).room]
	await check("le resultat s'affiche", await real_wait(func(): return main.panel is ConcertPanel, 20.0))
	return last


func _done() -> void:
	if main.panel:
		main.panel.close()
	await real_wait(func(): return playing() and main.defis.step == "", 15.0)


func hote_defis() -> void:
	## Mika ouvre un combat à l'arène et Zoé le rejoint d'un seul toucher : l'un contre l'autre, puis ensemble. Ensuite, le manoir à deux.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	flag("a_en_ville")
	await must("Zoe arrive en ville", await real_wait(func(): return main.share.players() == 2, 150.0))
	var zoe: int = main.share.friends.keys()[0]
	var d := main.defis
	for q: Array in [["arene", "boxe1", 1], ["arene", "boxe2", 0], ["manoir", "manoir", 0]]:
		if d.house() != q[0]:
			if main.inside:
				await main._go_out("")
				await real_wait(playing, 15.0)
			await main._go_in(q[0])
		await must("%s : dans la maison" % q[1], await real_wait(func(): return d.house() == q[0] and playing(), 25.0))
		d._open_room(q[1], q[2])
		flag("a_ouvre_" + q[1])
		await check("%s : Zoe s'inscrit" % q[1], await real_wait(func(): return zoe in d.room.get("eq", []), 60.0))
		d._start_room()
		await must("%s : la partie commence" % q[1], await real_wait(func(): return d.game != null and d.game.running, 30.0))
		var g := d.game
		await check("%s : on est deux, et c'est Mika qui mene" % q[1], g.crew == [1, zoe] and not g.alone())
		if g is Boxe:
			var b := g as Boxe
			await check("%s : %s" % [q[1], "l'un contre l'autre" if q[1] == "boxe1" else "ensemble contre deux habitants"], b.f.size() == (2 if q[1] == "boxe1" else 4) and int(b.f["1"].k) == 0 and int(b.f[str(zoe)].k) == (1 if q[1] == "boxe1" else 0))
			var res := await _fight(_boxe_robot(b))
			flag("a_score_" + q[1], var_to_str(res))
			var other: Variant = str_to_var(await until("b_score_" + q[1], 60.0))
			await check("%s : le meme score sur les deux telephones (%s, %s)" % [q[1], res, other], other == res and maxi(res[0], res[1]) == 2)
		else:
			var had := int(Defis.mine().manoir.pts)
			var res := await _fight(_manoir_robot(g as Donjon))
			await check("manoir : a deux, on va jusqu'au Baron (%s)" % str(res), not res.is_empty() and int(res[1]) == 5)
			var got := int(Defis.mine().manoir.pts) - had
			flag("a_points", str(got))
			var hers := int(await until("b_points", 60.0))
			await check("manoir : les gains sont partages (%d et %d)" % [got, hers], got > 0 and absi(got - hers) <= maxi(3, got / 6))
		await _done()
		flag("a_fini_" + q[1])
		await until("b_fini_" + q[1], 60.0)
	await check("tout est range", d.game == null and main.player.find_children("*", "Gants", true, false).is_empty())


func ami_defis() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	Jeu.state.eclats = Jeu.threshold(16)
	await until("a_en_ville", 200.0)
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 30.0))
	var d := main.defis
	for q: Array in [["arene", "boxe1"], ["arene", "boxe2"], ["manoir", "manoir"]]:
		await until("a_ouvre_" + q[1], 200.0)
		# dehors, une invitation ; déjà dans la maison, elle s'affiche aussi
		if await check("%s : l'invitation s'affiche" % q[1], await real_wait(func(): return is_instance_valid(d._invite) and d._invite.modulate.a > 0.9 and d._invite.visible, 40.0)):
			await press_node(d._invite.find_child("Rejoindre", true, false))
		await check("%s : un toucher, et Zoe est inscrite" % q[1], await real_wait(func(): return d.step == "attente" and int(d.room.chef) == 1, 25.0))
		await must("%s : la partie de Mika commence" % q[1], await real_wait(func(): return d.game != null and d.game.running, 60.0))
		var g := d.game
		await check("%s : Zoe suit Mika" % q[1], g.crew.size() == 2 and g.crew[0] == 1 and not g.alone())
		if g is Boxe:
			var b := g as Boxe
			await check("%s : elle voit Mika, ses gants aux mains" % q[1], b.f.size() == (2 if q[1] == "boxe1" else 4) and _see("Mika") != null)
			var res := await _fight(_boxe_robot(b))
			flag("b_score_" + q[1], var_to_str(res))
		else:
			var had := int(Defis.mine().manoir.pts)
			var res := await _fight(_manoir_robot(g as Donjon))
			await check("manoir : Zoe voit la meme fin (%s)" % str(res), not res.is_empty() and int(res[1]) == 5)
			flag("b_points", str(int(Defis.mine().manoir.pts) - had))
		await _done()
		flag("b_fini_" + q[1])
		await until("a_fini_" + q[1], 60.0)


# --- jouer ensemble à l'arène : s'attendre, s'inviter, venir de loin ------------------------------------------------------------------------

func _to_arena() -> void:
	if main.defis.house() != "arene":
		if main.inside:
			await main._go_out("")
			await real_wait(playing, 15.0)
		await main._go_in("arene")
	await must("dans l'arene", await real_wait(func(): return main.defis.house() == "arene" and playing(), 25.0))


func _invite_button(nom: String) -> Bouton:
	var d := main.defis
	if not is_instance_valid(d._wait_ui):
		return null
	for b: Node in d._wait_ui.find_children("Inviter", "", true, false):
		if d._people().any(func(x: Dictionary) -> bool: return x.nom == nom and x.signe == b.get_meta("signe")):
			return b as Bouton
	return null


func _both_play(kind: String, first: int) -> void:
	## La partie démarre des deux côtés, avec les deux joueurs ; puis on arrête là.
	var d := main.defis
	await must("%s : la partie commence" % kind, await real_wait(func(): return d.game != null and d.game.running, 40.0))
	await check("%s : on est deux, menes par le joueur %d" % [kind, first], d.game.kind == kind and d.game.crew.size() == 2 and d.game.crew[0] == first and not d.game.alone())


func hote_ensemble() -> void:
	## Mika (numéro 1 en ville) et Zoé, à l'arène.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	var d := main.defis
	await _to_arena()
	# personne encore : le bouton est là quand même, et l'on peut attendre
	await check("seul en ville, on peut deja ouvrir une partie (%s)" % str(d._together("arene")), d._together("arene")[0] == "Jouer à plusieurs")
	flag("a_en_ville")
	await must("Zoe arrive en ville", await real_wait(func(): return main.share.players() == 2, 150.0))
	var zoe: int = main.share.friends.keys()[0]
	# 1. chacun ouvre sa partie, au même moment : on se retrouve quand même
	await until("b_arene", 90.0)
	d._open_room("boxe1", 1)
	flag("a_ouvre_1")
	await check("tous les deux ont ouvert : Zoe me rejoint toute seule", await real_wait(func(): return zoe in d.room.get("eq", []), 15.0))
	d._start_room()
	await _both_play("boxe1", 1)
	await pause(2.0)
	flag("a_vu_1")
	await until("b_vu_1", 30.0)
	d.tell({"e": "part"})
	await d._home()
	await real_wait(playing, 15.0)
	# 2. Zoé est dans un magasin : je l'invite, elle vient
	await until("b_magasin", 90.0)
	d._open_room("boxe2", 1)
	await must("Zoe est dans la liste", await real_wait(func(): return _invite_button("Zoé") != null, 10.0))
	await pause(0.5)
	await shot("arene_inviter")
	await press_node(_invite_button("Zoé"))
	await check("l'invitation est partie", d._people().any(func(x: Dictionary) -> bool: return x.nom == "Zoé" and x.etat == "invite"))
	await check("on voit qu'elle arrive", await real_wait(func(): return d._people().any(func(x: Dictionary) -> bool: return x.nom == "Zoé" and x.etat == "arrive"), 40.0))
	await pause(0.7)
	await shot("arene_elle_arrive")
	await must("elle est inscrite", await real_wait(func(): return zoe in d.room.get("eq", []), 40.0))
	d._start_room()
	await _both_play("boxe2", 1)
	await check("dans la meme equipe, contre deux habitants", (d.game as Boxe).sides[1] == (d.game as Boxe).sides[zoe] and (d.game as Boxe).pals.size() == 2)
	flag("a_vu_2")
	await until("b_vu_2", 30.0)
	d.tell({"e": "part"})
	await d._home()
	await real_wait(playing, 15.0)
	# 3. deux jeux différents : le bouton propose de changer
	await until("b_libre_3", 60.0)
	d._open_room("boxe2", 0)
	flag("a_ouvre_3")
	await check("Zoe prefere ma partie", await real_wait(func(): return zoe in d.room.get("eq", []), 40.0))
	d._leave_room()
	flag("a_fini_3")
	# 4. refuser
	await until("b_dehors", 60.0)
	d._open_room("boxe1", 0)
	await real_wait(func(): return _invite_button("Zoé") != null, 10.0)
	d.invite(main.share.friends[zoe].signe)
	await check("elle ne peut pas venir : on le voit", await real_wait(func(): return d._people().any(func(x: Dictionary) -> bool: return x.nom == "Zoé" and x.etat == "non"), 40.0))
	d._leave_room()
	# 5. au manoir, on voit les tirs de l'autre
	await main._go_out("")
	await real_wait(playing, 15.0)
	await main._go_in("manoir")
	await must("au manoir", await real_wait(func(): return d.house() == "manoir" and playing(), 25.0))
	d._open_room("manoir", 0)
	flag("a_ouvre_5")
	await must("Zoe vient", await real_wait(func(): return zoe in d.room.get("eq", []), 60.0))
	d._start_room()
	await _both_play("manoir", 1)
	var n := d.game as Donjon
	await check("Zoe a sa baguette dans la main", n.war._wands.has(zoe) and is_instance_valid(n.war._wands[zoe]))
	n.robot = _manoir_robot(n)
	await check("je vois les etoiles que tire Zoe", await real_wait(func(): return n.war._shots.any(func(s: Dictionary) -> bool: return s.on and s.vue), 60.0))
	await shot("manoir_tirs_ami")
	await check("les miennes comptent toujours", await real_wait(func(): return n.war.kills > 2, 60.0))
	flag("a_tire")
	await until("b_a_vu", 60.0)
	n.over()
	await real_wait(func(): return main.panel is ConcertPanel, 20.0)
	await _done()
	await check("plus de baguette une fois sorti", main.share.friends[zoe].noeud.avatar.skeleton.find_children("Baguette*", "", false, false).is_empty())


func ami_ensemble() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	Jeu.state.eclats = Jeu.threshold(16)
	await until("a_en_ville", 200.0)
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 30.0))
	var d := main.defis
	await _to_arena()
	flag("b_arene")
	d._open_room("boxe1", 1)
	await until("a_ouvre_1", 60.0)
	await check("je rejoins Mika sans rien toucher", await real_wait(func(): return d.step == "attente" and int(d.room.chef) == 1, 15.0))
	await _both_play("boxe1", 1)
	await until("a_vu_1", 30.0)
	flag("b_vu_1")
	await check("Mika s'en va : on revient a l'accueil", await real_wait(func(): return d.step == "" and playing(), 25.0))
	# 2. dans un magasin
	await main._go_out("")
	await real_wait(playing, 15.0)
	await main._go_in("mille_tiroirs")
	await must("dans un magasin", await real_wait(func(): return main.inside and main.room.lieu == "mille_tiroirs" and playing(), 25.0))
	d._said_offer[1] = Time.get_ticks_msec() + 600000      # l'annonce à tous ne compte pas : c'est l'invitation qui doit arriver
	flag("b_magasin")
	await must("Mika m'invite, meme au magasin", await real_wait(func(): return is_instance_valid(d._ring) and d._ring.visible and d._ring.modulate.a > 0.9, 40.0))
	await shot("arene_invitation")
	# la maison met très longtemps à s'ouvrir, comme sur un petit téléphone
	get_tree().create_timer(3.2).timeout.connect(func() -> void: OS.delay_msec(5200))
	await press_node(d._ring.find_child("Rejoindre", true, false))
	await must("je suis inscrite, meme si l'arene a mis cinq secondes a s'ouvrir", await real_wait(func(): return d.step == "attente" and int(d.room.chef) == 1 and d.house() == "arene", 40.0))
	await _both_play("boxe2", 1)
	await until("a_vu_2", 30.0)
	flag("b_vu_2")
	await real_wait(func(): return d.step == "" and playing(), 25.0)
	# 3. un autre jeu
	d._open_room("boxe1", 2)
	flag("b_libre_3")
	await until("a_ouvre_3", 60.0)
	await must("on me propose la partie de Mika", await real_wait(func(): return is_instance_valid(d._wait_ui) and d._wait_ui._swap.visible, 15.0))
	await pause(0.4)
	await shot("arene_autre_partie")
	await press_node(d._wait_ui._swap)
	await check("je change pour la sienne", await real_wait(func(): return d.step == "attente" and int(d.room.chef) == 1 and d.room.g == "boxe2", 10.0))
	await until("a_fini_3", 60.0)
	await real_wait(func(): return d.step == "", 15.0)
	# 4. dehors, je dis non
	await main._go_out("")
	await real_wait(playing, 15.0)
	d._said_offer[1] = Time.get_ticks_msec() + 600000
	flag("b_dehors")
	await must("une autre invitation", await real_wait(func(): return is_instance_valid(d._ring) and d._ring.modulate.a > 0.9, 40.0))
	await press_node(d._ring.find_child("PlusTard", true, false))
	await check("elle s'en va", await real_wait(func(): return not is_instance_valid(d._ring) and d._call.is_empty(), 5.0))
	# 5. le manoir
	d._said_offer.clear()
	await until("a_ouvre_5", 90.0)
	await must("l'annonce du manoir", await real_wait(func(): return is_instance_valid(d._invite) and d._invite.modulate.a > 0.9, 40.0))
	await press_node(d._invite.find_child("Rejoindre", true, false))
	await _both_play("manoir", 1)
	var n := d.game as Donjon
	await check("Mika a sa baguette dans la main", n.war._wands.has(1) and is_instance_valid(n.war._wands[1]))
	n.robot = _manoir_robot(n)
	await check("je vois les etoiles que tire Mika", await real_wait(func(): return n.war._shots.any(func(s: Dictionary) -> bool: return s.on and s.vue), 60.0))
	await shot("manoir_tirs_ami_b")
	await until("a_tire", 90.0)
	flag("b_a_vu")
	await real_wait(func(): return main.panel is ConcertPanel or d.step == "", 30.0)
	await _done()


func hote_appel() -> void:
	## Une partie privée par internet. Mika part à l'arène ; Zoé est restée sur l'île : il l'invite, elle le rejoint d'un toucher.
	Porte.wifi_off = true
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(18)
	Jeu.state.day = 6
	Clock.hour = 15.0
	Settings.set_v("ville_internet", true)
	Settings.set_v("ville_internet_vu", true)
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	await must("la porte d'internet s'ouvre", await real_wait(func(): return main.share.tress.web.active() and main.share.tress.web.hosting, 15.0))
	flag("code", main.share.code)
	await must("une amie arrive par internet", await real_wait(func(): return main.share.company(), 120.0))
	var calls := main.share.calls
	await must("le fil des amis est la", await real_wait(func(): return calls.online().size() == 1, 20.0))
	await check("Zoe est sur l'ile (%s)" % str(calls.friends.values().map(func(f: Dictionary) -> String: return "%s %s" % [f.nom, f.ou])), calls.friends[calls.online()[0]].nom == "Zoé" and calls.friends[calls.online()[0]].ou == "ile")
	await until("b_prete", 90.0)
	await main.city.go()
	await must("en ville", await real_wait(func(): return Jeu.in_town() and playing(), 120.0))
	await must("la ville m'a recu", await real_wait(func(): return main.share.role != "", 30.0))
	await must("je suis toujours relie a Zoe", await real_wait(func(): return calls.online().size() == 1, 30.0))
	var d := main.defis
	await _to_arena()
	d._open_room("boxe2", 1)
	await must("Zoe est dans la liste, sur l'ile", await real_wait(func(): return _invite_button("Zoé") != null and d._people()[0].ou == "ile" and d._people()[0].fil, 15.0))
	await pause(0.5)
	await shot("arene_inviter_loin")
	flag("a_invite")
	await press_node(_invite_button("Zoé"))
	await check("elle dit qu'elle arrive", await real_wait(func(): return d._people().any(func(x: Dictionary) -> bool: return x.nom == "Zoé" and x.etat == "arrive"), 60.0))
	await must("elle est dans l'arene avec moi", await real_wait(func(): return d.room.get("eq", []).size() == 2, 90.0))
	d._start_room()
	await _both_play("boxe2", d.me())
	flag("a_vu")
	await until("b_vu", 40.0)
	d.tell({"e": "part"})
	await d._home()
	await real_wait(playing, 15.0)
	await main.city.leave()
	await must("je rentre sur l'ile", await real_wait(func(): return main.data.id() == "" and playing(), 90.0))
	flag("a_rentre")
	await until("fini_ami1", 120.0)


func ami_appel() -> void:
	Porte.wifi_off = true
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Settings.set_v("ville_internet", true)
	Settings.set_v("ville_internet_vu", true)
	Jeu.save_game()
	Jeu.has_save = true
	var why := await main.share.gate.enter({"code": await until("code", 200.0)})
	await must("on entre par internet (%s)" % why, why == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 60.0))
	await must("le fil des amis est la", await real_wait(func(): return main.share.calls.online().size() == 1, 25.0))
	flag("b_prete")
	await until("a_invite", 200.0)
	var d := main.defis
	await must("Mika m'invite depuis l'arene", await real_wait(func(): return is_instance_valid(d._ring) and d._ring.visible and d._ring.modulate.a > 0.9, 40.0))
	await shot("invitation_sur_l_ile")
	await press_node(d._ring.find_child("Rejoindre", true, false))
	await must("me voila en ville, puis dans l'arene", await real_wait(func(): return Jeu.in_town() and d.step == "attente" and d.house() == "arene", 120.0))
	await _both_play("boxe2", int(d.room.get("chef", d.game.crew[0] if d.game else 1)))
	await until("a_vu", 40.0)
	flag("b_vu")
	await real_wait(func(): return d.step == "" and playing(), 40.0)
	await check("de retour a l'accueil", d.step == "" and main.inside)
	await until("a_rentre", 120.0)


# --- la liste d'amis : demander à venir, sans code de partie ------------------------------------------------------------------------------

func _card_of(v: Visites) -> bool:
	return is_instance_valid(v._card) and v._card.visible and v._card.modulate.a > 0.9


func _friend_button(p: AmisPanel, n: String) -> Bouton:
	return p.find_child(n, true, false) as Bouton if is_instance_valid(p) else null


func hote_visite() -> void:
	## Deux parties solo. Zoé s'ajoute à la liste de Mika avec son code d'ami, demande à venir, et Mika dit oui.
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.state.eclats = Jeu.threshold(6)
	for w: String in Habitants.order():
		Jeu.set_flag("rencontre_" + w)
	Visites.seul = 6.0
	Jeu.state["vehicules"] = {"a": {"velo": 3, "moto": 1, "trottinette": 2}, "choix": "velo"}
	await _start_state()
	var g := main.batiments.suggest("remise", Vector2(52, 2), 0.0)
	Jeu.monde.batiments["remise"] = {"b": "remise", "x": g.x, "z": g.y, "r": 0.0, "v": 0, "j": 0}
	main.batiments.put("remise")
	var v := main.share.visits
	await check("sans ami, personne n'ecoute a la porte", not v.wanted())
	var p := AmisPanel.new(main.share, "carnet")
	main._open_panel(p)
	await pause(0.8)
	await shot("mes_amis_vide")
	p.close()
	await pause(0.6)
	await must("ma porte est ouverte", await real_wait(func(): return v._me == 1, 20.0))
	flag("cle_a", Visites.key())
	await must("quelqu'un veut etre mon ami", await real_wait(func(): return _card_of(v), 120.0))
	await shot("demande_ami")
	await press_node(v._card.find_child("Oui", true, false))
	await check("Zoe est dans ma liste", await real_wait(func(): return Visites.friends().size() == 1 and Visites.friends().values()[0].nom == "Zoé", 5.0))
	await must("Zoe demande a venir", await real_wait(func(): return _card_of(v), 120.0))
	await check("je suis toujours seul sur mon ile", main.share.role == "")
	await shot("demande_visite")
	await press_node(v._card.find_child("Oui", true, false))
	await must("elle arrive", await real_wait(func(): return main.share.company(), 90.0))
	var id: int = main.share.friends.keys()[0]
	await check("elle peut se promener, rien d'autre", int(main.share.friends[id].droit) == 1 and main.share.link == main.share.bridge)
	await check("ma partie est toujours la mienne", Jeu.slot == "" and not Jeu.multi())
	await until("b_vu", 90.0)
	p = AmisPanel.new(main.share)
	main._open_panel(p)
	await pause(0.8)
	await shot("ami_en_visite")
	var ok_: Array = p.find_children("*", "Bouton", true, false).filter(func(b: Bouton) -> bool: return b.has_meta("droit") and int(b.get_meta("droit")) == 2)
	await must("je peux lui permettre de ramasser", ok_.size() == 1)
	await press_node(ok_[0])
	p.close()
	await until("b_ramasse", 60.0)
	await check("son droit est retenu", Visites.right_of(main.share.friends[id].moi) == 2)
	# un véhicule de plus pendant sa visite : elle le voit aussi
	Vehicules.store().a["tandem"] = 0
	flag("a_tandem")
	await until("b_partie", 60.0)
	await check("elle est repartie", await real_wait(func(): return not main.share.company(), 30.0))
	await check("l'ile se referme toute seule", await real_wait(func(): return main.share.role == "", 30.0))
	await check("je joue toujours", playing())
	# elle redemande : plus tard
	var again := await real_wait(func(): return _card_of(v), 90.0)
	await must("Zoe redemande (%s, %s, libre %s, panneau %s, mode %s)" % [v._me, v._queue, v._free(), main.panel, main.mode], again)
	await press_node(v._card.find_child("PlusTard", true, false))
	await until("fini_ami1", 120.0)


func ami_visite() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Jeu.state.eclats = Jeu.threshold(9)
	for w: String in Habitants.order():
		Jeu.set_flag("rencontre_" + w)
	Jeu.add_item("bois", 7, true)
	await _start_state()
	var code := await until("cle_a", 200.0)
	var wood := Jeu.total("bois")
	var p := AmisPanel.new(main.share, "ajouter")
	main._open_panel(p)
	await pause(0.6)
	for c in code.left(6):
		await press_node(p.find_child("T" + c, true, false))
	await shot("ajouter_un_ami")
	for c in code.substr(6):
		await press_node(p.find_child("T" + c, true, false))
	await must("on frappe chez lui", await real_wait(func(): return p.view == "demande", 5.0))
	await pause(1.5)
	await shot("on_frappe")
	await must("Mika a dit oui : il est dans ma liste", await real_wait(func(): return p.view == "carnet" and Visites.known(code), 60.0))
	await must("il joue en ce moment", await real_wait(func(): return _friend_button(p, "Rejoindre") != null and _friend_button(p, "Rejoindre").enabled, 20.0))
	await shot("mes_amis")
	await press_node(_friend_button(p, "Rejoindre"))
	await must("me voila chez lui", await real_wait(func(): return main.share.stage == "joue" and playing(), 120.0))
	await check("en visite : rien a prendre", Jeu.guest() and not Jeu.partner() and Jeu.right() == 1 and main.share.host_name == "Mika")
	await must("je le vois", await real_wait(func(): return friend(1) != null and friend(1).visible, 30.0))
	await pause(1.0)
	await shot("chez_mika")
	flag("b_vu")
	await check("il me permet de ramasser", await real_wait(func(): return Jeu.right() == 2, 60.0))
	flag("b_ramasse")
	# son garage : ses véhicules, pas les miens
	await must("son garage est la", await real_wait(func(): return Garage.where() == "remise", 10.0))
	await until("a_tandem", 30.0)
	await check("ses quatre vehicules (%s)" % str(Garage.fleet()), await real_wait(func(): return Garage.fleet().size() == 4 and Garage.fleet().get("velo") == 3 and not Garage.fleet().has("skateboard"), 10.0))
	main.player.teleport(main.batiments.threshold("remise") + Vector2(0.4, 1.4), Vector2(0, -1))
	await check("on les voit par la grande porte", await real_wait(func(): return main.garage._front.size() == 3, 8.0))
	await pause(0.8)
	await shot("garage_de_mika")
	await main._go_in("remise")
	await must("j'entre dans son garage", await real_wait(func(): return main.inside and playing() and main.room.lieu == "remise", 20.0))
	var spots: Array = main.room.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "place_garage")
	await check("quatre places, toutes prises (%d)" % spots.size(), spots.size() == 4 and spots.all(func(i: Interactable) -> bool: return i.data["la"]))
	await pause(0.8)
	await shot("dans_le_garage_de_mika")
	main._act(spots[0])
	await pause(0.4)
	await check("on regarde, on ne prend pas", main.panel == null and main.player.ride.id == "")
	await main._go_out("")
	await real_wait(playing, 15.0)
	await pause(1.0)
	main.share.go_back()
	await must("je rentre droit chez moi", await real_wait(func(): return Jeu.slot == "" and not Jeu.away() and main.share.role == "" and playing(), 150.0))
	await check("mes affaires n'ont pas bouge", Jeu.total("bois") == wood and Jeu.state.name == "Zoé")
	await shot("de_retour_chez_moi")
	flag("b_partie")
	await pause(9.0)
	p = AmisPanel.new(main.share, "carnet")
	main._open_panel(p)
	await must("il joue encore", await real_wait(func(): return _friend_button(p, "Rejoindre") != null and _friend_button(p, "Rejoindre").enabled, 30.0))
	await press_node(_friend_button(p, "Rejoindre"))
	var said := await real_wait(func(): return p.view == "carnet" and "plus tard" in (p._page.get_node("Aide") as Label).text, 60.0)
	await check("il prefere plus tard : on me le dit (%s : %s)" % [p.view, (p._page.get_node("Aide") as Label).text], said)
	await shot("plus_tard")
	p.close()
	await pause(0.5)
	await check("je suis toujours chez moi", playing() and Jeu.slot == "")


func hote_carnet() -> void:
	## La liste d'amis, la suite : on me rejoint dans ma partie privée ; je suis en voyage ; je bloque, je retire, je change de code.
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(19)
	for w: String in Habitants.order():
		Jeu.set_flag("rencontre_" + w)
	flag("cle_a", Visites.key())
	var v := main.share.visits
	v.learn(await until("cle_b", 200.0), "Zoé", "", true)
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	await must("ma porte est ouverte", await real_wait(func(): return v._me == 1, 30.0))
	flag("a_pret")
	await must("Zoe demande a venir jouer", await real_wait(func(): return _card_of(v), 120.0))
	await shot("demande_partie_privee")
	await press_node(v._card.find_child("Oui", true, false))
	await must("elle entre dans ma partie", await real_wait(func(): return main.share.company(), 120.0))
	await until("b_dedans", 90.0)
	await check("elle y joue comme avec le code", Salon.on() and int(main.share.friends.values()[0].droit) == 3)
	await until("b_sortie", 120.0)
	await must("elle est repartie", await real_wait(func(): return not main.share.company(), 60.0))
	# en voyage : on le lui dit
	await main.travel.go("nuages", true)
	await must("dans les nuages", await real_wait(func(): return Nuages.here() and playing(), 60.0))
	await must("ma porte ecoute la-haut aussi", await real_wait(func(): return v._me == 1, 40.0))
	flag("a_nuages")
	await until("b_nuages", 90.0)
	await check("rien ne s'est affiche", not _card_of(v))
	await main.travel.go("", true)
	await real_wait(func(): return main.data.id() == "" and playing(), 90.0)
	# bloquée, puis retirée : ses demandes ne s'affichent plus
	var k: String = Visites.list()[0]
	v.set_blocked(k, true)
	await must("ma porte est de nouveau ouverte", await real_wait(func(): return v._me == 1, 40.0))
	flag("a_bloque")
	await until("b_bloquee", 90.0)
	await check("bloquee : rien ne s'affiche", not _card_of(v) and v._queue.is_empty())
	v.set_blocked(k, false)
	v.forget(k)
	await check("ma liste est vide", Visites.friends().is_empty())
	Settings.set_v("porte_vue", true)
	flag("a_retire")
	await until("b_retiree", 90.0)
	await check("retiree : rien ne s'affiche", not _card_of(v) and v._queue.is_empty())
	v.renew()
	await check("un code neuf", Visites.key() != FileAccess.get_file_as_string(common + "/cle_a.flag"))
	await must("ma porte s'ouvre ailleurs", await real_wait(func(): return v._me == 1, 40.0))
	flag("a_code_neuf")
	await until("fini_ami1", 120.0)


func ami_carnet() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Jeu.state.eclats = Jeu.threshold(9)
	for w: String in Habitants.order():
		Jeu.set_flag("rencontre_" + w)
	flag("cle_b", Visites.key())
	var v := main.share.visits
	v.learn(await until("cle_a", 200.0), "Mika", "", true)
	await _start_state()
	await until("a_pret", 200.0)
	var p := AmisPanel.new(main.share, "carnet")
	main._open_panel(p)
	await must("il joue en ce moment", await real_wait(func(): return _friend_button(p, "Rejoindre") != null and _friend_button(p, "Rejoindre").enabled, 40.0))
	await press_node(_friend_button(p, "Rejoindre"))
	await must("me voila dans sa partie privee", await real_wait(func(): return main.share.stage == "joue" and playing() and Jeu.partner(), 180.0))
	await check("avec lui", await real_wait(func(): return friend(1) != null and friend(1).visible, 30.0))
	await shot("dans_sa_partie")
	flag("b_dedans")
	await pause(2.0)
	main.save()
	await main._back_to_title()
	await must("retour a l'accueil", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
	await check("la partie est dans mes parties", not Salon.mine().is_empty())
	flag("b_sortie")
	# depuis l'accueil, la liste marche aussi
	await until("a_nuages", 200.0)
	await check("en voyage : on me le dit (%s)" % await _ask_again(), "nuages" in _last_word)
	await shot("il_est_dans_les_nuages")
	flag("b_nuages")
	await until("a_bloque", 200.0)
	await check("bloquee : une reponse polie (%s)" % await _ask_again(), "plus tard" in _last_word)
	flag("b_bloquee")
	await until("a_retire", 60.0)
	await check("retiree : on me le dit (%s)" % await _ask_again(), "pas encore dans la liste" in _last_word)
	flag("b_retiree")
	await until("a_code_neuf", 90.0)
	var q := AmisPanel.new(main.share, "carnet")
	main.layer.add_child(q)
	await check("il a change de code : je ne vois plus s'il joue", await real_wait(func(): return _state_word(q) == "Ne joue pas en ce moment", 30.0))
	await shot("il_a_change_de_code")
	q.close()


var _last_word := ""


func _state_word(p: AmisPanel) -> String:
	var l := p.find_child("Etat", true, false) as Label if is_instance_valid(p) else null
	return l.text if l else ""


func _ask_again() -> String:
	## Ouvre « Mes amis », touche « Rejoindre », et rend la réponse que l'on lit.
	_last_word = ""
	var p := AmisPanel.new(main.share, "carnet")
	main.layer.add_child(p)
	if not await real_wait(func(): return _friend_button(p, "Rejoindre") != null and _friend_button(p, "Rejoindre").enabled, 40.0):
		_last_word = "(bouton eteint : %s)" % _state_word(p)
		p.close()
		return _last_word
	await press_node(_friend_button(p, "Rejoindre"))
	await real_wait(func(): return p.view == "demande", 5.0)
	await real_wait(func(): return p.view == "carnet", 60.0)
	var l := p._page.get_node_or_null("Aide") as Label
	_last_word = l.text if l else ""
	p.close()
	await pause(0.6)
	return _last_word


func hote_enville() -> void:
	## À Belle-Étoile, entre deux joueurs qui ne se connaissent pas : devenir amis, puis demander à monter derrière. D'abord non, puis oui.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Settings.set_v("contacts", {})
	Settings.set_v("retires", [])
	Vehicules.store().a["moto"] = 1
	Vehicules.store().choix = "moto"
	await _embark()
	var s := main.share
	await must("Mika est en ville", await real_wait(func(): return s.role == "hote" and s.town.step == "anime", 40.0))
	main.player.teleport(Vector2(0, 21), Vector2(0, -1))
	flag("a_en_ville")
	await must("Zoe arrive", await real_wait(func(): return s.players() == 2 and _see("Zoé") != null and _see("Zoé").visible, 200.0))
	await must("elle propose de devenir amis", await real_wait(func(): return _card_of(s.visits), 90.0))
	await shot("ville_devenir_amis")
	await press_node(s.visits._card.find_child("Oui", true, false))
	await check("Zoe est dans ma liste, elle peut seulement se promener", await real_wait(func(): return Visites.friends().size() == 1 and Visites.friends().values()[0].nom == "Zoé" and int(Visites.friends().values()[0].droit) == 1, 6.0))
	flag("a_ami")
	main.wheels.toggle("moto")
	await must("sur ma moto, en ville", await real_wait(func(): return main.player.ride.id == "moto", 6.0))
	flag("a_moto")
	var e := main.pair
	await must("elle demande a monter", await real_wait(func(): return is_instance_valid(e._card) and e._card.modulate.a > 0.9, 60.0))
	await pause(0.7)
	await shot("ville_monter_derriere")
	await press_node(e._card.find_child("PlusTard", true, false))
	await check("non merci : personne derriere moi", await real_wait(func(): return not is_instance_valid(e._card), 5.0) and e.passenger() == 0)
	await until("b_refusee", 40.0)
	flag("a_redemande")
	await until("b_redemande", 40.0)
	await pause(1.5)
	await check("elle insiste : la question ne revient pas", not is_instance_valid(e._card))
	e._deaf.clear()
	flag("a_oui")
	await must("plus tard, elle redemande", await real_wait(func(): return is_instance_valid(e._card) and e._card.modulate.a > 0.9, 60.0))
	await pause(0.7)
	await press_node(e._card.find_child("Oui", true, false))
	await must("Zoe est derriere moi", await real_wait(func(): return e.passenger() != 0, 15.0))
	var from := main.player.pos2()
	main.cam.yaw = PI
	main.cam.snap()
	for k in 3:
		main.hud.stick = Vector2(0, -1)
		await pause(0.7)
	await shot("ville_a_deux")
	main.hud.stick = Vector2.ZERO
	await pause(1.4)
	await check("on a roule ensemble (%.1f m)" % from.distance_to(main.player.pos2()), from.distance_to(main.player.pos2()) > 3.0 and e.passenger() != 0)
	flag("a_roule")
	await until("b_descend", 60.0)
	await check("elle est descendue", await real_wait(func(): return e.passenger() == 0, 8.0))
	main.wheels.step_off()
	await until("fini_ami1", 60.0)


func ami_enville() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	Settings.set_v("contacts", {})
	Settings.set_v("retires", [])
	await until("a_en_ville", 200.0)
	await _embark()
	var s := main.share
	await must("on rejoint Mika", await real_wait(func(): return s.role == "ami" and s.stage == "joue", 30.0))
	await must("on le voit", await real_wait(func(): return _see("Mika") != null and _see("Mika").visible, 20.0))
	main.player.teleport(Vector2(1.3, 21.2), Vector2(-1, 0))
	await pause(1.0)
	var a := _see("Mika")
	s.meet(a.id)
	await must("sa fiche s'ouvre", await real_wait(func(): return main.panel is AmiPanel, 5.0))
	await pause(0.6)
	await shot("ville_fiche_joueur")
	for t: Control in main.panel.find_children("*", "Tuile", true, false):
		if t.get_meta("id", "") == "Devenir amis":
			(main.panel as AmiPanel)._sc.ensure_control_visible(t)      # tout en bas : on fait défiler
	await pause(0.3)
	await tap_tile("Devenir amis")
	await check("il a dit oui : il est dans ma liste", await real_wait(func(): return Visites.friends().size() == 1 and Visites.friends().values()[0].nom == "Mika", 40.0))
	await until("a_moto", 60.0)
	await must("je vois sa moto", await real_wait(func(): return _see("Mika") != null and _see("Mika").ride.id == "moto", 12.0))
	a = _see("Mika")
	main.player.teleport(a.pos2() + Vector2(1.2, 0.2), Vector2(-1, 0))
	await must("le bouton dit « %s »" % a.inter.label, await real_wait(func(): return a.inter.label == "Monter avec Mika", 8.0))
	main._act(a.inter)
	await check("on demande d'abord", not main.pair.carried() and main.pair._asked.has(a.id))
	await check("il prefere rouler seul", await real_wait(func(): return main.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return "préfère rouler seul" in l.text), 30.0))
	await shot("ville_non_merci")
	flag("b_refusee")
	await until("a_redemande", 40.0)
	main.pair._asked.clear()
	main._act(a.inter)
	await pause(1.0)
	flag("b_redemande")
	await until("a_oui", 40.0)
	await pause(1.0)
	main.pair._asked.clear()
	main._act(a.inter)
	await must("oui : je suis derriere lui", await real_wait(func(): return main.pair.carried() and main.player.aboard == a.ride, 40.0))
	await until("a_roule", 60.0)
	await check("je le suis partout (%.2f m)" % main.player.global_position.distance_to(a.global_position), main.player.global_position.distance_to(a.global_position) < 0.9)
	await shot("ville_derriere_lui")
	await real_wait(func(): return a.speed < 1.0, 8.0)
	main.pair.get_down()
	await check("je descends", await real_wait(func(): return not main.pair.carried() and not main.player.sitting, 6.0))
	flag("b_descend")


# --- le nouveau village, à deux ----------------------------------------------------------------------------------------------------------

func hote_nouveau() -> void:
	## Un mercredi matin sur l'île de Mika : le marché, le bateau de marchandises, l'aéroport et la Galerie. Zoé voit tout, et sa tenue.
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(26)
	Jeu.state.songes = 9000
	for w: String in Habitants.order():
		Jeu.set_flag("rencontre_" + w)
	on_day(AVRIL + 2, 9.0)
	await _start_state()
	on_day(AVRIL + 2, 9.0)
	for b: String in ["aeroport", "quai_cargo"]:
		var o := main.batiments.suggest_sea(b, Vector2(30, 20) if b == "aeroport" else Vector2(-20, 40))
		await must("une place en mer pour %s" % b, not o.is_empty())
		Jeu.monde.batiments[b] = {"b": b, "x": o.x, "z": o.z, "r": o.r, "v": 0, "j": 0}
		main.batiments.put(b)
	main.walk.build_grid()
	Vehicules.store().a["avion"] = 1
	main.flight.refresh()
	main.cargo.refresh()
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("b_regarde", 90.0)
	# --- une tenue légendaire et son compagnon
	var l: Dictionary = Jeu.state.look.duplicate(true)
	for w: String in Galerie.fiche("tenue_phenix").tenue:
		l[Db.wardrobe_item(w).slot] = [w, 0]
	Jeu.state.look = l
	main.player.avatar.apply_look(l)
	var f: Dictionary = Db.betes.especes.phenix
	Compagnons.store()["liste"] = [{"e": "phenix", "p": f.robe[0], "v": f.robe[1], "c": f.robe[2], "n": "Braise", "j": 1, "a": 0}]
	Compagnons.store()["avec"] = 0
	main.pets.refresh()
	Jeu.look_changed.emit()
	flag("a_tenue")
	await until("b_vu_tenue", 40.0)
	main._on_emote("merveille")
	flag("a_merveille")
	await until("b_vu_merveille", 30.0)
	await real_wait(playing, 6.0)
	await pause(1.5)
	# --- la Galerie : Zoé y est entrée avec sa propre partie
	await until("b_galerie", 60.0)
	await main._go_in("galerie")
	await must("Mika entre a la Galerie", await real_wait(func(): return main.inside and main.room is LieuGalerie and playing(), 20.0))
	await check("il y trouve Zoe", await real_wait(func(): return friend() != null and friend().visible, 10.0))
	flag("a_galerie")
	await until("b_sort", 60.0)
	await main._go_out("")
	await real_wait(playing, 15.0)
	# --- en avion au-dessus de l'île
	main.flight.take_off("avion")
	await must("Mika decolle", await real_wait(func(): return main.flight.step == "vol", 40.0))
	flag("a_vole")
	var t := 0.0
	while t < 40.0 and not FileAccess.file_exists(common + "/b_vu_vol"):
		main.flight.ui.pad.stick = _pilot(Vector3(0, 18, 0))
		t += get_process_delta_time()
		await get_tree().process_frame
	main.flight.ask_quit()
	await check("et il rentre", await real_wait(func(): return main.flight.step == "" and playing(), 60.0))
	flag("a_pose")
	await until("b_achete", 60.0)
	# comme dans les magasins, chacun a sa part : ce que prend Zoé ne manque pas à Mika
	await check("la part de Mika au bateau n'a pas bouge", Commerce.today("cargo").filter(func(x: Dictionary) -> bool: return x.id == "bois").all(func(x: Dictionary) -> bool: return int(x.reste) == int(x.n)))
	await until("fin", 60.0)


func ami_nouveau() -> void:
	state_of("Zoé", {"skin": 1, "hair": 2})
	Jeu.state.songes = 4000
	Jeu.save_game()
	on_day(AVRIL + 2, 9.0)
	var c := await until("code", 200.0)
	Jeu.has_save = true
	var knock := await main.share.gate.enter({"code": c})
	await must("la porte s'ouvre (%s)" % knock, knock == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 120.0))
	await check("c'est jour de marche chez Mika aussi", Marchands.market())
	await check("les etals sont sortis", await real_wait(func(): return _count("etal_marche") >= 4, 20.0))
	await check("le bateau de marchandises est a quai", await real_wait(func(): return main.cargo.state == "quai", 60.0))
	await check("l'aeroport est la, son avion devant", main.batiments.find("aeroport") != "" and await real_wait(func(): return main.flight._parked.has("avion"), 8.0))
	flag("b_regarde")
	# --- la tenue de Mika
	await until("a_tenue", 60.0)
	await check("la tenue de Mika brille chez moi", await real_wait(func(): return friend() != null and friend().avatar.atours != null and friend().avatar.atours.list == ["phenix"], 12.0))
	await check("sans vraie lumiere : elle coute trop cher a plusieurs", friend().avatar.atours._light == null)
	await check("son phenix le suit", await real_wait(func(): return main.pets.pals.size() == 1 and (main.pets.pals.values()[0] as Compagnon).bete.espece == "phenix", 12.0))
	flag("b_vu_tenue")
	await until("a_merveille", 30.0)
	await check("je vois son geste", await real_wait(func(): return friend().avatar.atours._burst > 0.0, 6.0))
	flag("b_vu_merveille")
	# --- la Galerie, chez un ami
	await main._go_in("galerie")
	await must("j'entre a la Galerie", await real_wait(func(): return main.inside and main.room is LieuGalerie and playing(), 20.0))
	flag("b_galerie")
	await until("a_galerie", 60.0)
	await check("Mika est la, avec sa tenue", await real_wait(func(): return friend() != null and friend().visible, 10.0))
	main.marvels.open("vetements")
	await check("la vitrine s'ouvre chez un ami", await real_wait(func(): return main.panel is GaleriePanel, 6.0))
	(main.panel as GaleriePanel).choose("tenue_cristal")
	(main.panel as GaleriePanel).tried.emit("tenue_cristal")
	await real_wait(playing, 8.0)
	await check("j'essaie une tenue, rien que pour moi", main.marvels.trying == "tenue_cristal" and not Jeu.state.look.top[0].begins_with("g_cristal"))
	await pause(2.5)
	await main._go_out("")
	await real_wait(playing, 15.0)
	await check("je la rends en sortant", main.player.avatar.look.top == Jeu.state.look.top)
	flag("b_sort")
	# --- l'avion de Mika
	await until("a_vole", 90.0)
	await check("je le vois passer au-dessus de l'ile (%.0f m)" % (friend().global_position.y if friend() else 0.0), await real_wait(func(): return friend() != null and friend().ride.id == "avion" and friend().global_position.y > 6.0, 25.0))
	flag("b_vu_vol")
	await until("a_pose", 90.0)
	await check("il est redescendu", await real_wait(func(): return friend() != null and friend().ride.id != "avion" and friend().global_position.y < 6.0, 15.0))
	# --- j'achète au bateau de marchandises de Mika
	var had := int(Jeu.state.songes)
	var why := Commerce.buy("cargo", "bois", 3)
	await check("j'achete a son bateau (%s)" % why, why == "" and int(Jeu.state.songes) < had)
	flag("b_achete")
	await pause(3.0)
	flag("fin")


# --- monter à deux -------------------------------------------------------------------------------------------------------------------

func _ready_to_ride(nom: String, look: Dictionary, wheels: Dictionary) -> void:
	state_of(nom, look)
	Jeu.state.eclats = Jeu.threshold(26)
	for w: String in Habitants.order():
		Jeu.set_flag("rencontre_" + w)
	Jeu.state["vehicules"] = {"a": wheels, "choix": "" if wheels.is_empty() else wheels.keys()[0]}


func _drive_to(there: Vector2, seconds := 14.0) -> void:
	## Au manche, tout droit vers ce point.
	var t0 := Time.get_ticks_msec()
	while main.player.pos2().distance_to(there) > 1.2 and Time.get_ticks_msec() - t0 < seconds * 1000.0 * slow:
		var d := (there - main.player.pos2()).normalized()
		var f := main.cam.forward2()
		main.hud.stick = Vector2(d.dot(Vector2(-f.y, f.x)), -d.dot(f)) * 0.9
		await get_tree().process_frame
	main.hud.stick = Vector2.ZERO


func hote_balade() -> void:
	## Mika a une moto et un avion : Zoé monte derrière, puis c'est elle qui emmène Mika en tandem.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"moto": 1, "avion": 1, "helico": 0})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	await _start_state()
	var o := main.batiments.suggest_sea("aeroport", Vector2(30, 20))
	await must("une place en mer pour l'aeroport", not o.is_empty())
	Jeu.monde.batiments["aeroport"] = {"b": "aeroport", "x": o.x, "z": o.z, "r": o.r, "v": 0, "j": 0}
	main.batiments.put("aeroport")
	main.walk.build_grid()
	main.flight.refresh()
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	var id: int = main.share.friends.keys()[0]
	await until("b_la", 90.0)
	# --- à moto
	main.player.teleport(Vector2(-7.0, 1.0), Vector2(1, 0))
	main.cam.yaw = 0.0
	main.cam.snap()
	main.wheels.toggle("moto")
	await must("Mika est sur sa moto", main.player.ride.id == "moto")
	flag("a_moto")
	await until("b_monte", 60.0)
	await must("Zoe est derriere moi", await real_wait(func(): return main.pair.passenger() == id, 8.0))
	var a := friend(id)
	await pause(0.4)
	await check("elle est bien assise sur la moto (%.2f m)" % a.global_position.distance_to(main.player.global_position), a.global_position.distance_to(main.player.global_position) < 0.6 and a.aboard == main.player.ride)
	await shot("a_moto_a_deux")
	var from := main.player.pos2()
	_drive_to(Vector2(3.0, 4.5))
	await pause(1.2)
	await shot("en_roulant")
	await real_wait(func(): return main.hud.stick == Vector2.ZERO, 14.0)
	await check("on a roule ensemble (%.1f m)" % from.distance_to(main.player.pos2()), from.distance_to(main.player.pos2()) > 4.0 and main.pair.passenger() == id and a.global_position.distance_to(main.player.global_position) < 0.7)
	flag("a_roule")
	await until("b_descend", 60.0)
	await check("elle est descendue", await real_wait(func(): return main.pair.passenger() == 0 and a.aboard == null, 8.0))
	await real_wait(func(): return a.global_position.distance_to(main.player.global_position) > 0.6, 5.0)
	await check("elle est debout a cote, les pieds au sol (%.2f, %.2f m, %s)" % [a.global_position.y - main.walk.height(a.global_position.x, a.global_position.z), a.global_position.distance_to(main.player.global_position), a.avatar.transform], a.global_position.distance_to(main.player.global_position) > 0.4 and absf(a.global_position.y - main.walk.height(a.global_position.x, a.global_position.z)) < 0.15 and a.avatar.transform.is_equal_approx(Transform3D.IDENTITY))
	main.wheels.step_off()
	# --- Zoé m'emmène sur son tandem
	await until("b_tandem", 60.0)
	await must("je vois son tandem", await real_wait(func(): return a.ride.id == "tandem", 8.0))
	main.player.teleport(a.pos2() + Vector2(0.0, 1.2), Vector2(0, -1))
	await must("le bouton dit « %s »" % a.inter.label, await real_wait(func(): return a.inter.label == "Monter avec Zoé", 6.0))
	await check("et l'action proposee est la (%.2f m/s)" % a.speed, await real_wait(func(): return main.current == a.inter, 4.0))
	main._act(a.inter)
	await check("je suis en selle derriere elle", main.pair.driver == id and main.player.aboard == a.ride and main.player.sitting)
	flag("a_monte")
	await pause(1.5)
	await shot("en_tandem")
	var start := main.player.pos2()
	await until("b_roule", 60.0)
	await check("elle m'a emmene (%.1f m)" % start.distance_to(main.player.pos2()), start.distance_to(main.player.pos2()) > 3.0 and main.player.global_position.distance_to(a.global_position) < 0.9)
	await check("le manche ne me fait pas tomber", await _stick_does_nothing())
	flag("a_vu_tandem")
	await check("elle range son tandem : je me retrouve debout", await real_wait(func(): return main.pair.driver == 0 and not main.player.sitting and playing(), 20.0))
	await check("sur la terre ferme", not main.walk.blocked(main.player.pos2(), 0.15) and main.player.avatar.transform.is_equal_approx(Transform3D.IDENTITY))
	# --- en avion
	var home := main.player.pos2()
	main.pair.invite(id, "avion")
	main.flight.take_off("avion")
	await must("on decolle", await real_wait(func(): return main.flight.step == "vol", 60.0))
	await must("Zoe est a la place arriere", main.pair.passenger() == id)
	flag("a_vole")
	var t0 := Time.get_ticks_msec()
	var seen := 0.0
	while Time.get_ticks_msec() - t0 < 60000 and not FileAccess.file_exists(common + "/b_vu_vol"):
		main.flight.ui.pad.stick = _pilot(Vector3(0, 18, 0))
		seen = maxf(seen, a.global_position.distance_to(main.player.global_position))
		if Time.get_ticks_msec() - t0 > 5000 and not has_meta("photo_vol"):
			set_meta("photo_vol", true)
			await shot("en_avion_a_deux")
		await get_tree().process_frame
	await check("elle est restee a sa place tout le vol (%.2f m)" % seen, seen < 1.4)
	main.flight.ask_quit()
	await check("on se pose", await real_wait(func(): return main.flight.step == "" and playing(), 60.0))
	flag("a_pose")
	await until("b_pose", 60.0)
	await check("chacun retrouve ses pieds", main.pair.passenger() == 0 and a.aboard == null and home != Vector2.INF)
	flag("fini_hote")


# --- à deux dans le même petit bateau --------------------------------------------------------------------------------------------------

func hote_barque() -> void:
	## Mika s'installe dans son bateau, au bout du ponton. Zoé monte avec lui, ils font un tour, et elle ne descend que là où il y a de la terre.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"bateau": 2})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	var id: int = main.share.friends.keys()[0]
	await until("b_la", 90.0)
	await must("mon bateau est au ponton", Navigation.owned() and await real_wait(func(): return is_instance_valid(main.sea._boat), 8.0))
	main.player.teleport(main.sea.shore_pos(), Vector2(0, 1))
	await main.sea.board()
	await must("je suis a bord", main.player.floats())
	flag("a_bord")
	await until("b_monte", 60.0)
	await must("Zoe est dans mon bateau", await real_wait(func(): return main.pair.passenger() == id, 8.0))
	var a := friend(id)
	await pause(0.5)
	await check("elle est bien assise (%.2f m)" % a.global_position.distance_to(main.player.global_position), a.global_position.distance_to(main.player.global_position) < 0.8 and a.aboard == main.player.ride)
	await shot("barque_a_deux")
	var from := main.player.pos2()
	await _drive_to(from + Vector2(-3.0, 15.0), 24.0)
	await pause(0.5)
	await shot("barque_au_large")
	await check("on a navigue ensemble (%.1f m)" % from.distance_to(main.player.pos2()), from.distance_to(main.player.pos2()) > 6.0 and main.pair.passenger() == id)
	flag("au_large")
	await until("b_reste", 60.0)
	await _drive_to(from + Vector2(0.0, 0.6), 20.0)
	await real_wait(func(): return main.player.speed < 1.0, 6.0)
	flag("au_ponton")
	await until("b_a_terre", 60.0)
	await check("elle a saute sur le ponton", await real_wait(func(): return main.pair.passenger() == 0 and a.aboard == null, 8.0))
	# deuxième tour : cette fois, c'est moi qui débarque le premier
	await until("b_remonte", 60.0)
	await must("elle est revenue", await real_wait(func(): return main.pair.passenger() == id, 8.0))
	await must("il y a ou debarquer", await real_wait(func(): return main.sea._spot != Vector2.INF, 6.0))
	await main.sea.land(main.sea._spot)
	await check("je suis a terre", not main.player.floats())
	flag("a_terre")
	await until("b_aussi", 60.0)
	flag("fini_hote")


func ami_barque() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"bateau": 4})
	Jeu.save_game()
	var c := await until("code", 200.0)
	Jeu.has_save = true
	var knock := await main.share.gate.enter({"code": c})
	await must("la porte s'ouvre (%s)" % knock, knock == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 120.0))
	await must("je vois Mika", await real_wait(func(): return friend(1) != null and friend(1).visible, 30.0))
	var a := friend(1)
	flag("b_la")
	main.player.teleport(main.sea.shore_pos(), Vector2(-1, 0))
	main.cam.yaw = 0.5
	main.cam.snap()
	await until("a_bord", 60.0)
	await must("je le vois dans son bateau", await real_wait(func(): return a.ride.id == "bateau", 8.0))
	if Navigation.owned():
		await check("le mien s'est range de l'autre cote", await real_wait(func(): return is_instance_valid(main.sea._boat) and Vector2(main.sea._boat.position.x, main.sea._boat.position.z).distance_to(a.pos2()) > 2.8, 4.0))
	await pause(0.5)
	await shot("deux_bateaux")
	main.player.teleport(Vector2(main.places.pier.x + 0.5, main.places.pier.y + 9.9), Vector2(1, 0))
	await check("de l'autre cote, je peux aussi prendre le mien", not Navigation.owned() or await real_wait(func(): return main.current != null and main.current.label == "Prendre la mer", 5.0))
	await shot("mon_bateau_en_face")
	main.player.teleport(Vector2(a.pos2().x + 1.45, a.pos2().y - 0.9), Vector2(-1, 0))
	await must("au bout du ponton, le bouton dit « %s »" % (main.current.label if main.current else "rien"), await real_wait(func(): return main.current == a.inter and a.inter.label == "Monter avec Mika", 6.0))
	await shot("barque_monter")
	main._act(a.inter)
	await must("je suis a bord avec lui", main.pair.driver == 1 and main.player.sitting)
	flag("b_monte")
	await until("au_large", 60.0)
	await pause(0.5)
	await shot("barque_passagere")
	main.pair.get_down()
	await check("en pleine mer, on ne descend pas", main.pair.driver == 1 and main.player.sitting)
	flag("b_reste")
	await until("au_ponton", 60.0)
	await real_wait(func(): return a.speed < 1.0, 6.0)
	await must("le bouton « Descendre »", await real_wait(func(): return main.current != null and main.current.label == "Descendre", 6.0))
	main._act(main.current)
	await check("me voila sur le ponton (%s)" % main.player.pos2(), main.pair.driver == 0 and not main.player.sitting and not main.walk.blocked(main.player.pos2(), 0.15) and main.player.pos2().distance_to(a.pos2()) < 3.6)
	flag("b_a_terre")
	await pause(1.0)
	await shot("barque_debarquee")
	if Navigation.owned():
		await check("nos deux bateaux ne se touchent pas (%.1f m)" % (main.sea.where()[0] as Vector2).distance_to(a.pos2()), await real_wait(func(): return (main.sea.where()[0] as Vector2).distance_to(a.pos2()) > 2.0, 4.0))
	main.player.teleport(Vector2(main.places.pier.x - 0.6, clampf(a.pos2().y, main.places.pier.y + 5.0, main.places.pier.y + 9.9)), Vector2(-1, 0))
	await must("je remonte (%.1f m)" % a.pos2().distance_to(main.player.pos2()), await real_wait(func(): return a.inter.label == "Monter avec Mika" and a.pos2().distance_to(main.player.pos2()) < 2.3, 8.0))
	main._act(a.inter)
	flag("b_remonte")
	await until("a_terre", 60.0)
	await check("il debarque : je me retrouve a terre aussi", await real_wait(func(): return main.pair.driver == 0 and not main.player.sitting and not main.walk.blocked(main.player.pos2(), 0.12), 10.0))
	await pause(0.8)
	await shot("barque_fin")
	flag("b_aussi")
	await until("fini_hote", 60.0)


func _stick_does_nothing() -> bool:
	main.hud.stick = Vector2(1, 0)
	await pause(0.4)
	main.hud.stick = Vector2.ZERO
	return main.pair.carried() and main.player.sitting


func ami_balade() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"tandem": 0})
	Jeu.save_game()
	var c := await until("code", 200.0)
	Jeu.has_save = true
	var knock := await main.share.gate.enter({"code": c})
	await must("la porte s'ouvre (%s)" % knock, knock == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 120.0))
	await must("je vois Mika", await real_wait(func(): return friend(1) != null and friend(1).visible, 30.0))
	var a := friend(1)
	flag("b_la")
	# --- derrière Mika, à moto
	await until("a_moto", 60.0)
	await must("je vois sa moto", await real_wait(func(): return a.ride.id == "moto" and a.pos2().distance_to(Vector2(-7.0, 1.0)) < 0.5, 12.0))
	main.player.teleport(a.pos2() + Vector2(-0.2, 1.3), Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.snap()
	await must("le bouton dit « %s »" % a.inter.label, await real_wait(func(): return a.inter.label == "Monter avec Mika" and main.current == a.inter, 8.0))
	await shot("monter_avec")
	main._act(a.inter)
	await must("je suis derriere lui", main.pair.driver == 1 and main.player.aboard == a.ride and main.player.sitting)
	flag("b_monte")
	await pause(0.6)
	await check("le bouton dit « Descendre »", main.current != null and main.current.label == "Descendre")
	await shot("derriere_mika")
	var from := main.player.pos2()
	await until("a_roule", 60.0)
	await pause(0.6)
	await check("il m'a emmenee (%.1f m)" % from.distance_to(main.player.pos2()), from.distance_to(main.player.pos2()) > 4.0 and main.player.global_position.distance_to(a.global_position) < 0.7)
	await shot("arrivee_a_moto")
	await check("la moto s'est arretee (%.1f m/s)" % a.speed, await real_wait(func(): return a.speed < 1.0, 6.0))
	main._act(main.current)
	await check("je descends (%s, %.1f)" % [main.pair.high(), a.speed], main.pair.driver == 0 and not main.player.sitting and main.player.aboard == null)
	await check("a cote, sur la terre ferme", not main.walk.blocked(main.player.pos2(), 0.15) and main.player.pos2().distance_to(a.pos2()) > 0.4 and main.player.avatar.transform.is_equal_approx(Transform3D.IDENTITY))
	flag("b_descend")
	await pause(1.0)
	await shot("descendue")
	# --- mon tandem
	await real_wait(func(): return a.ride.id == "", 10.0)
	main.player.teleport(Vector2(3.0, 5.0), Vector2(-1, 0))
	Vehicules.store().a["tandem"] = 0            # dans une partie à plusieurs, chacun a ses propres affaires
	Vehicules.store()["choix"] = "tandem"
	main.wheels.toggle("tandem")
	await must("je suis sur mon tandem", main.player.ride.id == "tandem")
	flag("b_tandem")
	await until("a_monte", 60.0)
	await must("Mika est derriere moi", await real_wait(func(): return main.pair.passenger() == 1, 8.0))
	await pause(0.4)
	await shot("mon_tandem_a_deux")
	await _drive_to(Vector2(-7.0, 1.0))
	flag("b_roule")
	await until("a_vu_tandem", 30.0)
	main.wheels.step_off()
	await check("Mika n'est plus accroche", await real_wait(func(): return main.pair.passenger() == 0 and a.aboard == null, 8.0))
	# --- l'avion
	await must("Mika m'invite a bord", await real_wait(func(): return is_instance_valid(main.pair._card), 60.0))
	await pause(0.7)
	await shot("invitation")
	await press_node(main.pair._card.find_child("Oui", true, false))
	await must("me voila a la place arriere", await real_wait(func(): return main.pair.driver == 1 and a.ride.id == "avion", 40.0))
	await until("a_vole", 60.0)
	await check("je vole (%.1f m)" % main.player.global_position.y, await real_wait(func(): return main.player.global_position.y > 6.0, 20.0))
	await pause(3.0)
	await shot("passagere")
	await check("la camera suit l'avion", main.cam.pilot.is_valid() and main.cam.cam.global_position.distance_to(main.player.global_position) < 16.0)
	await check("on ne saute pas en plein vol", _stays_seated())
	await pause(1.0)
	await shot("passagere_2")
	flag("b_vu_vol")
	await until("a_pose", 90.0)
	await check("je retrouve mes pieds", await real_wait(func(): return main.pair.driver == 0 and not main.player.sitting and playing(), 20.0))
	await check("sur la terre ferme (%s)" % main.player.pos2(), not main.walk.blocked(main.player.pos2(), 0.12) and not main.cam.pilot.is_valid())
	await pause(0.8)
	await shot("apres_le_vol")
	flag("b_pose")
	await until("fini_hote", 60.0)


func _stays_seated() -> bool:
	main.pair.get_down()
	return main.pair.driver == 1 and main.player.sitting


func _count(kind: String) -> int:
	var n := 0
	for list: Array in main.inter._cells.values():
		for i: Interactable in list:
			if i.kind == kind:
				n += 1
	return n



# --- 0.25 : le stade, à deux --------------------------------------------------------------------------------------------------------------

func hote_stade() -> void:
	## Mika et Zoé dans la même équipe au foot, puis contre le Colosse du dimanche : même score, même fin sur les deux téléphones.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	flag("a_en_ville")
	await must("Zoe arrive en ville", await real_wait(func(): return main.share.players() == 2, 150.0))
	var zoe: int = main.share.friends.keys()[0]
	var d := main.defis
	await main._go_in("stade")
	await must("au stade", await real_wait(func(): return d.house() == "stade" and playing(), 25.0))
	for q: Array in [["foot", 0], ["colosse", 0]]:
		d._open_room(q[0], q[1])
		flag("a_ouvre_" + q[0])
		await check("%s : Zoe s'inscrit" % q[0], await real_wait(func(): return zoe in d.room.get("eq", []), 60.0))
		d._start_room()
		await _both_play(q[0], 1)
		var g := d.game
		g.set("robot", _foot_robot(g as Foot) if g is Foot else _colosse_robot(g as Colosse))
		await pause(4.0)
		await shot("%s_a_deux" % q[0])
		if g is Foot:
			await check("foot : on est six sur le terrain, et l'on se voit", (g as Foot).folk.size() == 6 and (g as Foot).folk.has(str(zoe)) or (g as Foot).folk.has(zoe))
		var last := []
		while is_instance_valid(g) and g.running and g.t < 400.0:
			last = (g as Foot).score.duplicate() if g is Foot else [(g as Colosse).pv]
			await get_tree().process_frame
		if is_instance_valid(g):
			last = (g as Foot).score.duplicate() if g is Foot else [(g as Colosse).pv]
		await check("%s : le resultat s'affiche" % q[0], await real_wait(func(): return main.panel is ConcertPanel, 20.0))
		flag("a_score_" + q[0], var_to_str(last))
		var other: Variant = str_to_var(await until("b_score_" + q[0], 60.0))
		await check("%s : la meme fin sur les deux telephones (%s, %s)" % [q[0], last, other], other == last or q[0] == "colosse" and int(last[0]) <= 0 and int(other[0]) <= 0)
		await _done()
		flag("a_fini_" + q[0])
		await until("b_fini_" + q[0], 60.0)
	await check("des points pour tous", int(Defis.mine().stade.pts) > 0)


func ami_stade() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	Jeu.state.eclats = Jeu.threshold(16)
	await until("a_en_ville", 200.0)
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 30.0))
	var d := main.defis
	for k: String in ["foot", "colosse"]:
		await until("a_ouvre_" + k, 200.0)
		if await check("%s : l'invitation s'affiche" % k, await real_wait(func(): return is_instance_valid(d._invite) and d._invite.modulate.a > 0.9 and d._invite.visible, 40.0)):
			await press_node(d._invite.find_child("Rejoindre", true, false))
		await _both_play(k, 1)
		var g := d.game
		g.set("robot", _foot_robot(g as Foot) if g is Foot else _colosse_robot(g as Colosse))
		await pause(4.0)
		await shot("%s_a_deux_b" % k)
		var last := []
		while is_instance_valid(g) and g.running and g.t < 400.0:
			last = (g as Foot).score.duplicate() if g is Foot else [(g as Colosse).pv]
			await get_tree().process_frame
		if is_instance_valid(g):
			last = (g as Foot).score.duplicate() if g is Foot else [(g as Colosse).pv]
		await check("%s : le resultat s'affiche" % k, await real_wait(func(): return main.panel is ConcertPanel, 20.0))
		flag("b_score_" + k, var_to_str(last))
		await _done()
		flag("b_fini_" + k)
		await until("a_fini_" + k, 60.0)


# --- 0.27 : les maisons de jeux de la ville, à deux ----------------------------------------------------------------------------------------

const Robots := preload("res://tests/robots.gd")
const LONG := 420.0                  ## secondes : aucune partie ne dure plus longtemps


func _final(g: PartieRecre) -> String:
	## Ce que dit la fin de la partie, mot pour mot, pour comparer les deux téléphones : le score des équipes, et les points de chacun.
	if not is_instance_valid(g):
		return ""
	var out := []
	if "score" in g:
		out.append(str(g.get("score")))
	if "points" in g and g.get("points") is Dictionary:
		var p: Dictionary = g.get("points")
		var l := p.keys()
		l.sort()
		out.append(" ".join(l.map(func(k: String) -> String: return "%s:%d" % [k, roundi(float(p[k]))])))
	return " | ".join(out)


func _house_together(k: String, mine_: String, hers: String) -> void:
	## La partie, jouée par deux mains automatiques, du départ à la page de la fin : les deux téléphones racontent la même chose.
	await _both_play(k, 1)
	var g: PartieRecre = main.defis.game
	var h: String = Defis.JEUX[k].lieu
	var had := int(Defis.mine()[h].pts)
	Robots.play(main, g)
	await check("%s : l'autre joueur est la" % k, await real_wait(func(): return is_instance_valid(g) and g.crew.filter(func(id: int) -> bool: return id != g.recess.me()).all(func(id: int) -> bool: return (g as Foot).folk.has(str(id)) or (g as Foot).folk.has(id) if g is Foot else (g as JeuMaison).body(str(id)) != null), 8.0))
	if k == "portrait":
		var z := g as StudioPhoto
		await real_wait(func(): return z.step_ == "pose", 10.0)
		await pause(1.5)
		await check("portrait : on est deux devant la toile", z.keys().size() == 2)
		if mine_ == "a":
			z._shoot.pressed.emit()
		await check("portrait : trois, deux, un, sur les deux telephones", await real_wait(func(): return z.step_ == "flash", 12.0))
		flag(mine_ + "_photo")
		await until(hers + "_photo", 30.0)
		await real_wait(func(): return z.step_ == "pose", 8.0)
		if DisplayServer.get_name() == "headless" and z.shots.is_empty():
			z.shots.append("essai.jpg")  # sans écran, il n'y a pas d'image à garder : on fait comme si, pour voir la page de la fin
		await press_node(z._close)
		await real_wait(func(): return main.panel is Question, 4.0)
		await pause(0.4)
		await press_text("Arrêter")
		await check("portrait : la page de la fin", await real_wait(func(): return main.panel is ConcertPanel, 12.0))
		await check("portrait : le tampon", Passeport.has(h))
		return
	var last := ""
	var early := main.defis.game
	while is_instance_valid(g) and g.running and g.t < LONG:
		last = _final(g)
		await get_tree().process_frame
	if is_instance_valid(g):
		last = _final(g)
		if g.t >= LONG:
			log_line("%s dure trop longtemps : etape %s" % [k, g.get("step_")])
	await check("%s : la partie va jusqu'au bout" % k, early != null and last != "")
	await check("%s : la page de la fin" % k, await real_wait(func(): return main.panel is ConcertPanel, 25.0))
	flag("%s_fin_%s" % [mine_, k], last)
	var other := await until("%s_fin_%s" % [hers, k], 90.0)
	await check("%s : la meme fin sur les deux telephones (%s / %s)" % [k, last, other], other == last)
	await check("%s : des points et un tampon" % k, int(Defis.mine()[h].pts) > had and Passeport.has(h))


func _host_houses(l: Array) -> void:
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	flag("a_en_ville")
	await must("Zoe arrive en ville", await real_wait(func(): return main.share.players() == 2, 150.0))
	var zoe: int = main.share.friends.keys()[0]
	var d := main.defis
	for k: String in l:
		var h: String = Defis.JEUX[k].lieu
		if d.house() != h:
			if main.inside:
				await main._go_out("")
				await real_wait(playing, 15.0)
			await main._go_in(h)
		await must("%s : dans la maison" % k, await real_wait(func(): return d.house() == h and playing(), 25.0))
		d._open_room(k, 1 if k in ["danse", "mystere"] else 0)
		flag("a_ouvre_" + k)
		await check("%s : Zoe s'inscrit" % k, await real_wait(func(): return zoe in d.room.get("eq", []), 90.0))
		d._start_room()
		await _house_together(k, "a", "b")
		await _done()
		flag("a_fini_" + k)
		await until("b_fini_" + k, 90.0)


func _guest_houses(l: Array) -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	Jeu.state.eclats = Jeu.threshold(16)
	await until("a_en_ville", 200.0)
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 30.0))
	var d := main.defis
	for k: String in l:
		await until("a_ouvre_" + k, 200.0)
		await check("%s : le grand panneau le dit" % k, await real_wait(func(): return main.board.waiting().any(func(o: Dictionary) -> bool: return o.nom == Defis.JEUX[k].nom and o.qui == "Mika"), 20.0))
		if await check("%s : l'invitation s'affiche" % k, await real_wait(func(): return is_instance_valid(d._invite) and d._invite.modulate.a > 0.9 and d._invite.visible, 40.0)):
			await press_node(d._invite.find_child("Rejoindre", true, false))
		await _house_together(k, "b", "a")
		await _done()
		flag("b_fini_" + k)
		await until("a_fini_" + k, 90.0)


const LOT_1 := ["bowling", "palet", "chaises", "golf", "portrait"]
const LOT_2 := ["neige", "danse", "mode", "quatre"]
const LOT_3 := ["cuisine", "mystere", "memory", "dames"]
const LOT_4 := ["voleur"]


func hote_maisons() -> void:
	await _host_houses(only_games)


func ami_maisons() -> void:
	await _guest_houses(only_games)


func hote_maisons1() -> void:
	await _host_houses(LOT_1)


func ami_maisons1() -> void:
	await _guest_houses(LOT_1)


func hote_maisons2() -> void:
	await _host_houses(LOT_2)


func ami_maisons2() -> void:
	await _guest_houses(LOT_2)


func hote_maisons3() -> void:
	await _host_houses(LOT_3)


func ami_maisons3() -> void:
	await _guest_houses(LOT_3)


func hote_maisons4() -> void:
	## Qui a volé le chapeau, puis l'appartement : Mika achète le sien, le meuble, et Zoé vient le voir.
	await _host_houses(LOT_4)
	await main._go_out("")
	await real_wait(playing, 15.0)
	await main._go_in("hauts_forme")
	await must("aux Hauts-de-Forme", await real_wait(func(): return main.defis.house() == "hauts_forme" and playing(), 25.0))
	Jeu.state.songes = 9000
	await check("Mika achete son appartement", main.flats.buy())
	main.flats.set_door(0)
	main.flats.go_up("moi")
	await must("chez lui", await real_wait(func(): return main.inside and main.room.lieu == Appart.LIEU and playing(), 20.0))
	for q: Array in [["lit_luxe", -2.0, -1.2], ["monstera", 1.6, -2.0], ["commode_luxe", 0.4, -2.6]]:
		await check("%s existe" % q[0], Db.items.has(q[0]))
		if Db.items.has(q[0]):
			var id := "essai_" + String(q[0])
			main.room.poses.store[id] = {"i": q[0], "x": q[1], "z": q[2], "r": 0.0, "v": 0}
			main.room.poses.put(id)
	main.room.walk.build_grid()
	flag("a_chez_lui", str(main.room.poses.store.size()))
	await check("Zoe entre chez moi", await real_wait(func(): return main.share.friends.values().any(func(f: Dictionary) -> bool: return f.get("noeud") != null and (f.noeud as Ami).lieu == Appart.LIEU and (f.noeud as Ami).visible), 90.0))
	await until("b_vu_chez_lui", 60.0)
	flag("a_fini_appart")
	await until("b_fini_appart", 60.0)


func ami_maisons4() -> void:
	await _guest_houses(LOT_4)
	var many := int(await until("a_chez_lui", 120.0))
	if main.inside:
		await main._go_out("")
		await real_wait(playing, 15.0)
	await main._go_in("hauts_forme")
	await must("aux Hauts-de-Forme", await real_wait(func(): return main.defis.house() == "hauts_forme" and playing(), 25.0))
	main.flats.open_lift()
	await must("l'ascenseur s'ouvre", await real_wait(func(): return main.panel is AscenseurPanel, 6.0))
	await check("la porte de Mika est dans la liste", await real_wait(func(): return main.flats.doors.values() == [0] and main.panel.find_children("*", "Bouton", true, false).any(func(b: Node) -> bool: return (b as Bouton).text == "Entrer"), 15.0))
	await pause(0.5)
	await press_text("Entrer")
	await check("j'entre chez Mika", await real_wait(func(): return main.inside and main.room.lieu == Appart.LIEU and Appart.host != "" and playing(), 30.0))
	await check("je vois ses meubles (%d, il en a %d)" % [main.room.poses.store.size(), many], main.room.poses.store.size() == many and many >= 2)
	await check("et Mika lui-meme", await real_wait(func(): return main.share.friends.values().any(func(f: Dictionary) -> bool: return f.get("noeud") != null and (f.noeud as Ami).visible), 12.0))
	flag("b_vu_chez_lui")
	await until("a_fini_appart", 60.0)
	flag("b_fini_appart")


# --- 0.25 : sur l'île, à deux : la course, le sous-marin, les gestes ------------------------------------------------------------------------

func _race_robot(r: GrandPrix) -> void:
	## Il suit la bonne trajectoire et lance son turbo dès qu'il est prêt.
	while is_instance_valid(r) and float(r.me.end) < 0.0:
		r.steer = clampf((r._line(r.me, r.track.bend(r.me.s)) - float(r.me.u)) * 0.6 - float(r.me.vu) * 0.10, -1.0, 1.0)
		if r.running and float(r.me.energy) >= 1.0:
			r.boost()
		await get_tree().process_frame


func _whole_race(mine_: String, hers: String) -> void:
	## La course, du feu vert au podium, et la même arrivée des deux côtés.
	var k := main.skates
	await must("la course demarre", await real_wait(func(): return k.race != null and k.race.running, 40.0))
	var r := k.race
	var gone := Time.get_unix_time_from_system()
	flag(mine_ + "_go", str(gone))
	_race_robot(r)
	var early := absf(gone - float(await until(hers + "_go", 20.0)))
	await check("on part au meme instant (%.2f s d'ecart)" % early, early < 0.7)
	var other: Dictionary = r.racers.filter(func(q: Dictionary) -> bool: return int(q.qui) > 0 and not q.moi)[0]
	await check("six sur la grille, dont l'autre joueur (%s)" % other.nom, r.racers.size() == 6 and other.loin)
	# au même instant, chacun note où il est, et où il voit l'autre. Trois fois : une machine qui se fige deux secondes fausse une mesure
	var seen := []
	for n in 3:
		await real_wait(func(): return Time.get_unix_time_from_system() >= gone + 6.0 + 3.0 * n, 20.0)
		flag("%s_s%d" % [mine_, n], str(r.me.s))
		seen.append(float(other.s))
	await shot("course_" + mine_)
	var told := []
	for n in 3:
		told.append(float(await until("%s_s%d" % [hers, n], 20.0)))
	var said: float = told[2]
	await check("je le vois a sa place (%s la, il disait %s)" % [str(seen.map(func(x: float) -> int: return int(x))), str(told.map(func(x: float) -> int: return int(x)))], range(3).any(func(n: int) -> bool: return absf(float(seen[n]) - float(told[n])) < 16.0 and float(seen[n]) > 20.0))
	await check("il avance vraiment", await real_wait(func(): return float(other.s) > said + 20.0, 15.0))
	await check("le podium", await real_wait(func(): return main.panel is ArriveePanel, 150.0))
	var l: Array = r.order().map(func(q: Dictionary) -> String: return q.nom)
	flag(mine_ + "_ordre", " ".join(l))
	var theirs := await until(hers + "_ordre", 60.0)
	await check("le meme podium pour tous (%s)" % " ".join(l), theirs == " ".join(l))
	await pause(0.6)
	await shot("course_podium_" + mine_)
	main.panel.close()
	await check("retour au comptoir", await real_wait(func(): return playing() and k.step == "" and main.rally.step == "", 20.0))


func hote_rallye() -> void:
	## Mika ouvre une course de voitures, Zoé la rejoint d'un seul toucher ; puis Zoé ouvre la suivante.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("b_la", 90.0)
	main.skates.go("voiture")
	await must("au circuit", await real_wait(func(): return main.skates.track() != null and playing(), 25.0))
	await check("le comptoir propose de courir entre amis", main.rally.can())
	main.rally.open("voiture")
	await check("Zoe s'inscrit", await real_wait(func(): return main.rally.room.get("eq", []).size() == 2, 60.0))
	await pause(0.4)
	await shot("course_attente")
	await press_node(main.rally._wait_ui._go)
	await _whole_race("a", "b")
	flag("a_fini_1")
	# la suivante, c'est Zoé qui l'ouvre
	await must("l'annonce de Zoe", await real_wait(func(): return is_instance_valid(main.rally._invite) and main.rally._invite.modulate.a > 0.9, 60.0))
	await press_node(main.rally._invite.find_child("Rejoindre", true, false))
	await check("je suis inscrit chez elle", await real_wait(func(): return main.rally.step == "attente" and int(main.rally.room.chef) != main.share.me, 25.0))
	await _whole_race("a2", "b2")
	await check("deux courses entre amis", int(Jeu.state.stats.get("courses_amis", 0)) == 2)
	flag("a_fini_2")
	await until("b_fini_2", 60.0)


func ami_rallye() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"velo": 0})
	await _join_mika()
	await must("l'annonce de Mika, au bas de l'ecran", await real_wait(func(): return is_instance_valid(main.rally._invite) and main.rally._invite.modulate.a > 0.9, 90.0))
	await shot("course_annonce")
	await press_node(main.rally._invite.find_child("Rejoindre", true, false))
	await check("un toucher, et je suis au circuit, inscrite", await real_wait(func(): return main.rally.step == "attente" and main.skates.track() != null, 25.0))
	await _whole_race("b", "a")
	await until("a_fini_1", 60.0)
	await pause(1.0)
	main.rally.open("voiture")
	await check("Mika s'inscrit", await real_wait(func(): return main.rally.room.get("eq", []).size() == 2, 60.0))
	main.rally._start()
	await _whole_race("b2", "a2")
	flag("b_fini_2")
	await until("a_fini_2", 60.0)


func hote_fosse() -> void:
	## Mika conduit le sous-marin, Zoé tient l'appareil photo.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	await _start_state()
	Jeu.state["fosse"] = {"vus": {"nautile": 1, "raie_lune": 1, "tortue_luth": 1}, "n": 1, "sans": [2, 2, 2], "dons": []}
	Jeu.state.songes = 500
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	var id: int = main.share.friends.keys()[0]
	await until("b_la", 90.0)
	var g := main.dive
	await check("on peut l'inviter", g._company().any(func(q: Array) -> bool: return q[0] == "ami" and q[1] == id))
	g._invite(id, 1)
	await must("on plonge ensemble", await real_wait(func(): return g.playing == "fosse" and g.running, 60.0))
	await check("je conduis, elle photographie", g.pilot and g.mate == id and not g.ui.pad.keys.has("photo") and g.ui.pad.keys.has("phare"))
	await check("deux passagers dans la bulle", g._folk.size() == 2)
	g.robot = _dive_robot(g)
	await pause(6.0)
	await shot("fosse_a_deux")
	await real_wait(func(): return not g.running, 200.0)
	await check("ses photos sont aussi dans mon carnet (%s)" % str(g.shots), g.shots.size() >= 4)
	flag("a_photos", " ".join(g.shots.keys()))
	await check("la page de fin", await real_wait(func(): return main.panel is ConcertPanel, 20.0))
	main.panel.close()
	await check("retour sur l'ile", await real_wait(func(): return not main.inside and playing() and main.player.visible, 25.0))
	flag("a_remonte")
	await until("b_remonte", 60.0)
	await check("on se revoit, chacun debout", await real_wait(func(): return friend(id) != null and friend(id).visible, 15.0))


func ami_fosse() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"velo": 0})
	await _join_mika()
	var g := main.dive
	await must("l'invitation", await real_wait(func(): return is_instance_valid(g._card) and g._card.modulate.a > 0.9, 90.0))
	await shot("fosse_invitation")
	await press_node(g._card.find_child("Oui", true, false))
	await must("on plonge ensemble", await real_wait(func(): return g.playing == "fosse" and g.running, 60.0))
	await check("je tiens l'appareil photo", not g.pilot and g.ui.pad.keys.has("photo") and not g.ui.pad.keys.has("phare") and LieuFosse.route == 1)
	var far := 0.0
	var t0 := Time.get_ticks_msec()
	while g.playing == "fosse" and g.running and Time.get_ticks_msec() - t0 < 200000:
		if g.target != "" and g._wait <= 0.0 and int(g.shots.get(g.target, 0)) < 3 and g.quality > 0.5:
			g._hit("photo")
		far = maxf(far, g.d)
		if far > 30.0 and not has_meta("vu"):
			set_meta("vu", true)
			await shot("fosse_a_deux_b")
		await get_tree().process_frame
	await check("j'ai suivi tout le voyage (%d m)" % int(far), far > 170.0)
	await check("des betes photographiees (%s)" % str(g.shots), g.shots.size() >= 4)
	var theirs := (await until("a_photos", 30.0)).split(" ")
	await check("les memes que chez Mika", Array(theirs).all(func(e: String) -> bool: return g.shots.has(e)) and theirs.size() == g.shots.size())
	await check("la page de fin", await real_wait(func(): return main.panel is ConcertPanel, 20.0))
	main.panel.close()
	await check("retour sur l'ile", await real_wait(func(): return not main.inside and playing() and main.player.visible, 25.0))
	flag("b_remonte")
	await until("a_remonte", 60.0)


func hote_gestes() -> void:
	## Se taper dans la main, un câlin, une danse : l'un demande, l'autre accepte, et chacun voit les deux moitiés du geste.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	var id: int = main.share.friends.keys()[0]
	await until("b_la", 90.0)
	main.player.teleport(Main.START + Vector2(-0.7, 2.0), Vector2(1, 0))
	flag("a_place")
	await until("b_place", 30.0)
	await pause(1.0)
	for k: String in ["tape", "calin", "danse"]:
		await must("%s : elle est a portee" % k, await real_wait(func(): return int(main.duos.partner().get("qui", 0)) == id and playing(), 15.0))
		var had := int(Jeu.state.stats.get("gestes_deux", 0))
		main.duos.ask(k)
		await check("%s : c'est parti" % k, await real_wait(func(): return main.duos.busy, 30.0))
		await pause(0.9)
		await shot("geste_%s_a_deux" % k)
		await check("%s : fait a deux" % k, await real_wait(func(): return not main.duos.busy and int(Jeu.state.stats.get("gestes_deux", 0)) == had + 1, 20.0))
		flag("a_fait_" + k)
		await until("b_fait_" + k, 40.0)
		await pause(0.5)


func ami_gestes() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"velo": 0})
	await _join_mika()
	await until("a_place", 60.0)
	main.player.teleport(Main.START + Vector2(0.7, 2.0), Vector2(-1, 0))
	flag("b_place")
	for k: String in ["tape", "calin", "danse"]:
		await must("%s : la demande de Mika" % k, await real_wait(func(): return is_instance_valid(main.duos._card) and main.duos._card.modulate.a > 0.9, 60.0))
		var had := int(Jeu.state.stats.get("gestes_deux", 0))
		if k == "calin":
			await shot("geste_demande")
		await press_node(main.duos._card.find_child("Oui", true, false))
		await check("%s : fait a deux" % k, await real_wait(func(): return not main.duos.busy and int(Jeu.state.stats.get("gestes_deux", 0)) == had + 1, 25.0))
		flag("b_fait_" + k)
		await until("a_fait_" + k, 40.0)


func _join_mika() -> void:
	Jeu.save_game()
	var c := await until("code", 200.0)
	Jeu.has_save = true
	var knock := await main.share.gate.enter({"code": c})
	await must("la porte s'ouvre (%s)" % knock, knock == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 120.0))
	await must("je vois Mika", await real_wait(func(): return friend(1) != null and friend(1).visible, 30.0))
	flag("b_la")


# --- quelqu'un est sur mon île : tout doit marcher, pour lui comme pour moi ------------------------------------------------------------

func _open_visit() -> void:
	## L'île solo s'ouvre à une amie par le petit serveur, comme quand on dit oui à sa demande.
	Visites.seul = 90.0
	await must("l'ile solo s'ouvre a une amie", await main.share.open_far())
	flag("salle", "%s|%s" % [main.share.far_room, main.share.code])


func _go_visit() -> void:
	var s := (await until("salle", 240.0)).split("|")
	main.share.join_far(s[0], s[1], "Mika")
	await must("me voila chez Mika", await real_wait(func(): return main.share.stage == "joue" and playing(), 150.0))


func _pick_tile(t: String) -> void:
	## Touche une carte de la page de choix, d'après son titre.
	await must("la page de choix", await real_wait(func(): return main.panel is ChoixPanel, 12.0))
	await pause(0.6)
	var l: Array = main.panel.find_children("*", "Tuile", true, false).filter(func(x: Tuile) -> bool: return String(x.get_meta("id", "")).begins_with(t))
	if await check("la carte « %s » est la" % t, l.size() == 1):
		await press_node(l[0])


func _in_front() -> Array:
	## Ce qui se dessine par-dessus la course : cartes, bannières, panneaux. Il ne doit rien y avoir.
	var out := []
	var from := main.skates.ui.get_index() if is_instance_valid(main.skates.ui) else main.hud.get_index()
	for c in main.layer.get_children():
		if c is Control and c.get_index() > from and c.is_visible_in_tree() and (c as Control).modulate.a > 0.1 and c != main.skates.ui:
			var on: Array = c.find_children("*", "Control", true, false).filter(func(x: Control) -> bool: return x.is_visible_in_tree() and x.size.x > 20.0)
			if c is Bouton or not on.is_empty() or c.has_method("busy") and c.busy():
				out.append("%s (%s)" % [c.get_script().resource_path.get_file() if c.get_script() else c.get_class(), c.name])
	return out


func _cost(seconds := 3.0) -> float:
	## Le travail du processeur par image, en millièmes de seconde, dessin non compris.
	var t := 0.0
	var n := 0
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		t += Performance.get_monitor(Performance.TIME_PROCESS)
		n += 1
	return t / maxf(n, 1.0) * 1000.0


func _what_weighs() -> void:
	## Ce qui travaille pendant que l'on court : on endort chaque chose à son tour, et l'on regarde ce que l'on gagne.
	var base := await _cost(1.5)
	log_line("poids total : %.1f ms" % base)
	var l := []
	for c: Node in main.world.get_children() + main.get_children().filter(func(n: Node) -> bool: return n != main.world):
		if c.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var was := c.process_mode
		c.process_mode = Node.PROCESS_MODE_DISABLED
		var now := await _cost(0.5)
		c.process_mode = was
		if base - now > 0.4:
			l.append([base - now, "%s (%s)" % [c.name, c.get_script().resource_path.get_file() if c.get_script() else c.get_class()]])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for q: Array in l.slice(0, 14):
		log_line("   poids %.1f ms : %s" % q)


func hote_poids() -> void:
	## Mesure seulement : une course seul, puis avec une amie sur l'île.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0, "voiture": 2})
	await _start_state()
	var k := main.skates
	k.go("voiture")
	await _solo_race("voiture", "seul")
	await pause(1.0)
	await _what_weighs()
	await _open_visit()
	await must("Zoe arrive pendant la course", await real_wait(func(): return main.share.company(), 150.0))
	await pause(3.0)
	await _what_weighs()
	flag("a_fini")


func ami_poids() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"velo": 0})
	await _start_state()
	await _go_visit()
	await until("a_fini", 200.0)


func _solo_race(sort: String, what: String) -> void:
	## Une course contre les habitants, seul, alors que l'autre est là.
	var k := main.skates
	await must("%s : au circuit (%s)" % [what, sort], await real_wait(func(): return k.track() != null and k.sort_here() == sort and playing(), 40.0))
	k.start()
	await must("%s : la course part" % what, await real_wait(func(): return k.race != null and k.race.running, 40.0))
	_race_robot(k.race)


func _end_of_race(what: String) -> void:
	var k := main.skates
	await check("%s : le podium" % what, await real_wait(func(): return main.panel is ArriveePanel, 170.0))
	if main.panel:
		main.panel.close()
	await check("%s : retour au comptoir" % what, await real_wait(func(): return playing() and k.step == "" and main.rally.step == "" and main.player.visible and main.hud.active, 25.0))


func hote_piste() -> void:
	## Mika court en voiture quand Zoé débarque sur son île. Puis ils courent ensemble, à l'invitation de l'un, puis de l'autre.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0, "voiture": 2})
	await _start_state()
	var k := main.skates
	k.go("voiture")
	await _solo_race("voiture", "seul")
	var r := k.race
	await pause(1.0)
	var light := await _cost()
	await _open_visit()
	await must("Zoe arrive pendant la course", await real_wait(func(): return main.share.company(), 150.0))
	var s0: float = r.me.s if is_instance_valid(r) else 0.0
	await pause(2.5)
	await check("la course continue (%.0f -> %.0f m)" % [s0, r.me.s if is_instance_valid(r) else -1.0], is_instance_valid(r) and k.step in ["course", "arrivee", "podium"] and (float(r.me.s) > s0 + 12.0 or float(r.me.end) >= 0.0))
	await check("rien devant la course (%s)" % ", ".join(_in_front()), _in_front().is_empty())
	await check("l'ile ne se dessine pas pendant la course", not main.world.visible)
	var heavy := await _cost()
	await check("la course reste aussi legere (%.1f ms par image seul, %.1f ms avec elle)" % [light, heavy], heavy < light + 4.0)
	await _end_of_race("seul")
	await check("Zoe est toujours la", main.share.company())
	flag("a_libre")
	# de retour sur l'île, on se voit
	await main._go_out("")
	await must("sur mon ile", await real_wait(func(): return not main.inside and playing(), 25.0))
	await check("je vois Zoe", await real_wait(func(): return friend() != null and friend().visible, 25.0))
	# le portail propose de courir à deux
	k.choose()
	await shot("piste_choix")
	await _pick_tile("Course de voitures")
	await shot("piste_avec_qui")
	await _pick_tile("Avec Zoé")
	await must("au circuit, on attend Zoe", await real_wait(func(): return main.rally.step == "attente", 60.0))
	await must("Zoe s'inscrit", await real_wait(func(): return main.rally.room.get("eq", []).size() == 2, 90.0))
	await press_node(main.rally._wait_ui._go)
	await _whole_race("a", "b")
	flag("a_fini_1")
	# à moto : c'est Zoé qui ouvre, la visiteuse
	await must("l'annonce de Zoe", await real_wait(func(): return is_instance_valid(main.rally._invite) and main.rally._invite.modulate.a > 0.9, 120.0))
	await press_node(main.rally._invite.find_child("Rejoindre", true, false))
	await check("je suis inscrit chez elle", await real_wait(func(): return main.rally.step == "attente" and int(main.rally.room.chef) != main.share.me, 40.0))
	await _whole_race("a2", "b2")
	flag("a_fini_2")
	# elle court seule, je me promène ; puis je pars en rollers pendant qu'elle rentre chez elle
	await main._go_out("")
	await real_wait(func(): return not main.inside and playing(), 25.0)
	await until("b_seule", 240.0)
	await check("mon ile tourne toujours", playing() and main.share.company() and not main.inside)
	k.go("roller")
	await _solo_race("roller", "rollers")
	flag("a_roule")
	await check("Zoe rentre chez elle pendant ma course", await real_wait(func(): return not main.share.company(), 60.0))
	await pause(1.5)
	await check("ma course continue", k.race != null and k.step in ["course", "arrivee", "podium"])
	await check("rien devant la course (%s)" % ", ".join(_in_front()), _in_front().is_empty())
	await _end_of_race("rollers")
	await main._go_out("")
	await check("et mon ile est la", await real_wait(func(): return not main.inside and playing(), 25.0) and main.world.visible)


func ami_piste() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"velo": 0})
	await _start_state()
	await _go_visit()
	await check("en visite, sans droit de prendre", Jeu.guest() and Jeu.right() == 1)
	await until("a_libre", 240.0)
	await must("je vois Mika", await real_wait(func(): return friend(1) != null and friend(1).visible, 60.0))
	await must("l'annonce de Mika, au bas de l'ecran", await real_wait(func(): return is_instance_valid(main.rally._invite) and main.rally._invite.modulate.a > 0.9, 120.0))
	await shot("piste_annonce")
	await press_node(main.rally._invite.find_child("Rejoindre", true, false))
	await check("un toucher, et je suis au circuit, inscrite", await real_wait(func(): return main.rally.step == "attente" and main.skates.track() != null, 40.0))
	await _whole_race("b", "a")
	await until("a_fini_1", 90.0)
	# la visiteuse aussi peut proposer
	main.skates.choose()
	await _pick_tile("Course de motos")
	await _pick_tile("Avec Mika")
	await must("au circuit moto, on attend Mika", await real_wait(func(): return main.rally.step == "attente", 60.0))
	await check("Mika s'inscrit", await real_wait(func(): return main.rally.room.get("eq", []).size() == 2, 90.0))
	main.rally._start()
	await _whole_race("b2", "a2")
	await until("a_fini_2", 90.0)
	# toute seule, chez lui
	main.skates.go("voiture")
	await _solo_race("voiture", "seule chez lui")
	await _end_of_race("seule chez lui")
	flag("b_seule")
	await until("a_roule", 90.0)
	await pause(1.0)
	main.share.go_back()
	await check("je rentre chez moi", await real_wait(func(): return main.share.role == "" and not Jeu.guest() and playing(), 120.0))


# --- tout est en direct : les mêmes poissons, les mêmes insectes, la ligne de l'autre, les géants ----------------------------------------

func _seen_fish() -> Dictionary:
	## Ce que je vois nager : numéro -> [x, z, sorte].
	var out := {}
	for s: Dictionary in main.fishing._shadows:
		if not s.gone and not s.has("geant"):
			out[str(int(s.cle))] = [snappedf(s.p.x, 0.01), snappedf(s.p.y, 0.01), s.id]
	return out


func _seen_bugs() -> Dictionary:
	var out := {}
	for b: Dictionary in main.bugs.live:
		if b.gone == 0.0:
			out[str(int(b.cle))] = [snappedf(b.at2.x, 0.01), snappedf(b.at2.y, 0.01), b.id]
	return out


func _same(what: String, mine_: Dictionary, theirs: Dictionary, reach: float, tol: float) -> void:
	## Tout ce qui est près de moi, l'autre le voit aussi, à la même place.
	var me := main.player.pos2()
	var near: Array = mine_.keys().filter(func(k: String) -> bool: return Vector2(mine_[k][0], mine_[k][1]).distance_to(me) < reach)
	var miss: Array = near.filter(func(k: String) -> bool: return not theirs.has(k))
	var far := 0.0
	for k: String in near:
		if theirs.has(k):
			far = maxf(far, Vector2(mine_[k][0], mine_[k][1]).distance_to(Vector2(theirs[k][0], theirs[k][1])))
			if String(theirs[k][2]) != String(mine_[k][2]):
				miss.append(k + " autre sorte")
	await check("%s : les memes chez l'autre (%d vus, %d en trop, ecart %.2f m)" % [what, near.size(), miss.size(), far], near.size() >= 3 and miss.is_empty() and far < tol)


func _side_by_side(n: String, tol := 0.8) -> void:
	## Les deux joueurs relèvent au même instant ce qu'ils voient, puis comparent.
	flag("%s_pret_%s" % [n, role])
	await until("%s_pret_%s" % [n, "ami" if role == "hote" else "hote"], 60.0)
	var at := ceili(Clock.live() / 2.0) * 2.0 + 2.0
	if role == "hote":
		flag(n + "_quand", str(at))
	else:
		at = float(await until(n + "_quand", 20.0))
	while Clock.live() < at:
		await get_tree().process_frame
	var f := _seen_fish()
	var b := _seen_bugs()
	flag("%s_vu_%s" % [n, role], JSON.stringify([f, b]))
	var other: Array = JSON.parse_string(await until("%s_vu_%s" % [n, "ami" if role == "hote" else "hote"], 30.0))
	if not f.is_empty():
		await _same(n + ", poissons", f, other[0], 15.0, tol)
	if not b.is_empty():
		await _same(n + ", insectes", b, other[1], 12.0, tol)
	log_line("    %s : %d poissons, %d insectes ici" % [n, f.size(), b.size()])


func _bank_spot() -> Array:
	## Un endroit au bord de la rivière d'où l'on peut lancer sa ligne : [où, vers où]. Toujours le même pour les deux joueurs.
	var W := main.fishing.water
	for z in range(-4, 24):
		for x in range(-30, 30):
			var p := Vector2(x, z)
			if main.walk.blocked(p, 0.35) or not main.walk.ground_ok(p.x, p.y) or main.batiments.covers(p.x, p.y, 1.0):
				continue
			for k in 8:
				var d := Vector2.from_angle(k * TAU / 8.0)
				var q := W.shore(p, d, 2.0)
				if q != Vector2.INF and W.kind(q) == "riviere" and W.depth(q + d) > 0.35:
					return [p, d]
	return []


func hote_vivants() -> void:
	## Mika et Zoé au bord de la même rivière, puis chacun dans son bateau : ils voient les mêmes poissons et les mêmes insectes.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0, "bateau": 1})
	await _start_state()
	Clock.hour = 11.0
	await _open_visit()
	await must("Zoe arrive", await real_wait(func(): return main.share.company(), 150.0))
	var s := _bank_spot()
	await must("un bord de riviere", s.size() == 2)
	flag("rive", "%s %s %s %s" % [s[0].x, s[0].y, s[1].x, s[1].y])
	main.player.teleport(s[0], s[1])
	main.cam.snap()
	await pause(9.0)
	await _side_by_side("rive")
	await pause(6.0)
	await _side_by_side("rive plus tard")
	# je pêche : elle voit ma ligne, et le poisson disparaît chez elle aussi
	Jeu.wear("canne")
	main.refresh_action()
	await pause(1.0)
	var W := main.fishing
	W.cast(s[0] + s[1] * 2.6)
	await must("ma ligne est dans l'eau", await real_wait(func(): return W.step == Peche.Etape.ATTENTE, 10.0))
	await must("un poisson vient", await real_wait(func(): return not W._lure.is_empty(), 25.0))
	flag("a_ligne", str(int(W._lure.cle)))
	await until("b_ligne", 40.0)
	var key: int = W._lure.cle
	await must("il mord", await real_wait(func(): return W.step == Peche.Etape.TOUCHE, 60.0))
	W.press(true)
	while W.step == Peche.Etape.REMONTE:
		W.held = W.tension < 0.7
		await get_tree().process_frame
	flag("a_peche", str(key))
	await real_wait(playing, 40.0)
	await until("b_peche", 40.0)
	# en mer, chacun son bateau
	var P := main.sea.shore_pos()
	main.sea.board()
	await must("a bord", await real_wait(func(): return main.sea.aboard() and playing(), 20.0))
	main.player.global_position = Vector3(P.x + 6.0, 0, P.y + 26.0)
	flag("a_mer", "%s %s" % [P.x + 6.0, P.y + 26.0])
	await until("b_mer", 60.0)
	await pause(9.0)
	await _side_by_side("en mer")
	# un géant : il tourne autour de mon bateau, elle le voit aussi
	var q := main.player.pos2() + Vector2(0, 12.0)
	for k in 24:
		var t := main.player.pos2() + Vector2.from_angle(k * TAU / 24.0) * 12.0
		if W._dark(t, 5.0):
			q = t
	W._add_giant("p_lune_geante", q)
	flag("a_geant")
	await pause(5.0)
	var g := W.giant()
	flag("a_geant_ou", "%s %s" % [g.p.x, g.p.y] if not g.is_empty() else "")
	await until("b_geant", 60.0)
	flag("a_fin")
	await until("fini_ami1", 60.0)


func ami_vivants() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"velo": 0})
	await _start_state()
	await _go_visit()
	var l := (await until("rive", 60.0)).split(" ")
	var at := Vector2(float(l[0]), float(l[1]))
	var d := Vector2(float(l[2]), float(l[3]))
	var side := Vector2(main.walk.nearest_free(at + d.orthogonal() * 1.6))
	main.player.teleport(side, d)
	main.cam.snap()
	await pause(9.0)
	await _side_by_side("rive")
	await pause(6.0)
	await _side_by_side("rive plus tard")
	var key := int(await until("a_ligne", 120.0))
	await check("je vois son bouchon et sa ligne", await real_wait(func(): return friend(1) != null and friend(1)._float != null and friend(1)._float.visible, 10.0))
	await check("et le poisson qui s'en approche", await real_wait(func(): return main.fishing._known(key).get("libre", false), 10.0))
	await shot("vivants_ligne")
	flag("b_ligne")
	await until("a_peche", 120.0)
	await check("il l'a peche : je ne le vois plus", await real_wait(func(): return main.fishing._known(key).is_empty() or main.fishing._known(key).gone, 8.0))
	await check("sa ligne est rangee", await real_wait(func(): return not friend(1)._float.visible, 10.0))
	flag("b_peche")
	l = (await until("a_mer", 90.0)).split(" ")
	await check("chez lui, je prends son bateau", Navigation.owned())
	main.sea.board()
	await must("a bord", await real_wait(func(): return main.sea.aboard() and playing(), 20.0))
	main.player.global_position = Vector3(float(l[0]) + 4.0, 0, float(l[1]))
	flag("b_mer")
	await pause(9.0)
	await _side_by_side("en mer")
	await until("a_geant", 90.0)
	await check("le geant tourne aussi chez moi", await real_wait(func(): return not main.fishing.giant().is_empty(), 12.0))
	l = (await until("a_geant_ou", 30.0)).split(" ")
	var g := main.fishing.giant()
	if l.size() == 2 and not g.is_empty():
		await check("au meme endroit (%.1f m)" % (g.p as Vector2).distance_to(Vector2(float(l[0]), float(l[1]))), (g.p as Vector2).distance_to(Vector2(float(l[0]), float(l[1]))) < 4.0)
	await shot("vivants_geant")
	flag("b_geant")
	await until("a_fin", 60.0)


# --- tous les donjons, à deux ------------------------------------------------------------------------------------------------------------

func _deep_robot(g: DonjonMarin) -> Callable:
	## Le robot du manoir, qui va aussi ouvrir le coffre à la fin.
	var walk_ := _manoir_robot(g)
	return func() -> Vector2:
		if g.phase == "coffre":
			return (Vector2(g.home.tresor.position.x, g.home.tresor.position.z) - g.rel()).normalized()
		return walk_.call()


func _whole_dungeon(h: String, mine_: String, hers: String) -> void:
	## La visite entière à deux, jusqu'au coffre de chacun. Si l'équipe tombe trop, on recommence ensemble.
	var d := main.defis
	var saw := false
	var shots := 0
	for turn in 4:
		await must("%s : la visite commence (essai %d)" % [h, turn + 1], await real_wait(func(): return d.game is DonjonMarin and d.game.running, 90.0))
		var g := d.game as DonjonMarin
		if turn == 0:
			await check("%s : on est deux, avec %d chances pour l'equipe" % [h, g.left_()], g.crew.size() == 2 and not g.alone() and g.left_() == 6)
			var a := friend_here()
			await check("%s : je vois l'autre a cote de moi" % h, a != null and await real_wait(func(): return a.visible, 6.0))
		g.robot = _deep_robot(g)
		while is_instance_valid(g) and g.running and g.phase != "coffre" and not g.failed:
			if g.phase == "combat" and g.war.foes.size() > 2 and not saw:
				saw = true
				await pause(1.0)
				await shot("donjon_%s_%s" % [h, mine_])
			shots = maxi(shots, g.war.kills)
			await get_tree().process_frame
		if is_instance_valid(g) and g.won:
			await check("%s : le roi est vaincu, des deux cotes (%d monstres en etoiles)" % [h, g.war.kills], g.room == 5)
			await real_wait(func(): return not is_instance_valid(g) or g.opened, 40.0)
			await check("%s : j'ouvre mon coffre" % h, is_instance_valid(g) and g.opened)
			flag("%s_%s_fini" % [h, mine_])
			await check("%s : la page des recompenses" % h, await real_wait(func(): return main.panel is ConcertPanel, 30.0))
			main.panel.close()
			await until("%s_%s_fini" % [h, hers], 200.0)
			return
		log_line("    %s : l'equipe est tombee, on recommence (salle %d)" % [h, g.room if is_instance_valid(g) else -1])
		await must("%s : le donjon se referme pour nous deux" % h, await real_wait(func(): return main.panel is Question, 40.0))
		main.panel.find_child("Non", true, false).pressed.emit()
		await real_wait(func(): return playing() and d.step == "", 20.0)
		flag("%s_%s_encore%d" % [h, mine_, turn])
		await until("%s_%s_encore%d" % [h, hers, turn], 60.0)
		if role == "hote":
			d._open_room(h, 0)
			await must("%s : on se rassemble" % h, await real_wait(func(): return d.room.get("eq", []).size() == 2, 60.0))
			d._start_room()
		elif d.step != "attente":
			await must("%s : je rejoins" % h, await real_wait(func(): return not d.offer().is_empty(), 60.0))
			d._join()
	await check("%s : fini en quatre essais" % h, false)


func friend_here() -> Ami:
	for f: Dictionary in main.share.pals().values():
		if f.get("noeud"):
			return f.noeud
	return null


func _by_the_door(h: String) -> void:
	## Devant la grande porte, avec de vrais doigts : « Avec Zoé ».
	var home := main.room as LieuTemple
	var door: Interactable = home.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "porte_temple")[0]
	main._act(door)
	await must("%s : la grande porte" % h, await real_wait(func(): return main.panel is DefiPanel, 8.0))
	await pause(0.8)
	await shot("donjon_porte_" + h)
	await press_text("Avec Zoé")
	await must("%s : on attend Zoe" % h, await real_wait(func(): return main.defis.step == "attente", 10.0))
	await must("%s : elle s'inscrit" % h, await real_wait(func(): return main.defis.room.get("eq", []).size() == 2, 120.0))
	await shot("donjon_attente_" + h)
	await press_node(main.defis._wait_ui._go)


func hote_donjons() -> void:
	## Le temple englouti à deux : Zoé est en simple visite, elle rejoint Mika d'un toucher, d'où elle est.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0, "bateau": 1})
	await _start_state()
	await _open_visit()
	await must("Zoe arrive", await real_wait(func(): return main.share.company(), 150.0))
	await until("b_la", 90.0)
	main._gate = [Vector2(main.places.pier.x, main.places.pier.y + 4.0), Vector2(0, 1)]
	await main._go_in("temple")
	await must("au temple", await real_wait(func(): return main.inside and main.room is LieuTemple and playing(), 40.0))
	await _by_the_door("temple")
	var gold := int(Jeu.state.songes)
	await _whole_dungeon("temple", "a", "b")
	await check("temple : mon coffre est a moi (+%d)" % (int(Jeu.state.songes) - gold), int(Jeu.state.songes) - gold >= 5000)
	await _name_the_pet()
	await until("b_temple", 120.0)


func _name_the_pet() -> void:
	## La première fois, quelqu'un dormait dans le coffre : on lui choisit un nom.
	await real_wait(func(): return main.panel != null or playing() and main.defis.step == "", 25.0)
	await pause(1.5)
	if main.panel != null:
		await shot("donjon_cadeau")
		main.panel.close()
	await real_wait(playing, 15.0)


func ami_donjons() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"velo": 0})
	await _start_state()
	await _go_visit()
	flag("b_la")
	var d := main.defis
	await must("l'invitation de Mika", await real_wait(func(): return is_instance_valid(d._invite) and d._invite.modulate.a > 0.9 and d._invite.visible, 150.0))
	await shot("donjon_invitation")
	await press_node(d._invite.find_child("Rejoindre", true, false))
	await must("un toucher, et me voila au temple, inscrite", await real_wait(func(): return main.room is LieuTemple and d.step == "attente", 60.0))
	var gold := int(Jeu.state.songes)
	await _whole_dungeon("temple", "b", "a")
	await check("temple : mon coffre est a moi aussi (+%d)" % (int(Jeu.state.songes) - gold), int(Jeu.state.songes) - gold >= 5000)
	await _name_the_pet()
	if main.room is LieuAbysses:
		await main.abyss.surface()
	else:
		await main._go_out("")
	await check("je ressors du temple", await real_wait(func(): return playing() and not main.room is LieuTemple, 40.0))
	flag("b_temple")
	await pause(1.0)


func _far_isle(id: String, h: String, mine_: String, hers: String) -> void:
	var trip := main.share.trip
	await main.travel.go(id)
	await must("%s : j'y suis" % id, await real_wait(func(): return Jeu.dream() and main.data.id() == id and playing(), 120.0))
	flag("%s_%s" % [id, mine_])
	await until("%s_%s" % [id, hers], 150.0)
	await must("%s : on se voit" % id, await real_wait(func(): return trip.here().size() == 1 and trip.here()[0].noeud.visible, 60.0))
	var d := main.defis
	if role == "hote":
		await main._go_in(h)
		await must("%s : j'entre" % h, await real_wait(func(): return main.room is LieuTemple and playing(), 40.0))
		await check("%s : elle n'est pas dedans" % h, not trip.here()[0].noeud.visible)
		await _by_the_door(h)
	else:
		await must("%s : l'invitation de Mika" % h, await real_wait(func(): return is_instance_valid(d._invite) and d._invite.modulate.a > 0.9 and d._invite.visible, 150.0))
		await press_node(d._invite.find_child("Rejoindre", true, false))
		await must("%s : me voila dedans, inscrite" % h, await real_wait(func(): return main.room is LieuTemple and d.step == "attente", 60.0))
	var gold := int(Jeu.state.songes)
	await _whole_dungeon(h, mine_, hers)
	await check("%s : mon coffre est a moi (+%d)" % [h, int(Jeu.state.songes) - gold], int(Jeu.state.songes) - gold >= 1500)
	await _name_the_pet()
	await main._go_out("")
	await check("%s : on ressort, sur la meme ile" % h, await real_wait(func(): return not main.inside and main.data.id() == id and playing(), 40.0))
	flag("%s_%s_dehors" % [h, mine_])
	await until("%s_%s_dehors" % [h, hers], 90.0)
	await check("%s : et l'on se revoit dehors" % h, await real_wait(func(): return trip.here().size() == 1 and trip.here()[0].noeud.visible, 30.0))


func hote_cimes2() -> void:
	## La Forge du volcan, puis le Palais de glace, à deux, dans une partie privée.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(30)
	await _start_state()
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("b_la", 90.0)
	await _far_isle("volcan", "forge", "a", "b")
	await _far_isle("froid", "glacier", "a", "b")


func ami_cimes2() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"velo": 0})
	await _join_mika()
	await until("volcan_a", 200.0)
	await _far_isle("volcan", "forge", "b", "a")
	await _far_isle("froid", "glacier", "b", "a")


# --- partir ensemble, avec ses propres affaires ---------------------------------------------------------------------------------------------

func hote_partir() -> void:
	## Zoé est en visite avec ses piécettes à elle. Elle prend le vélo de Mika au garage, puis ils partent ensemble au Volcan.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0, "bateau": 1})
	Jeu.state.songes = 4321
	await _start_state()
	await _open_visit()
	await must("Zoe arrive", await real_wait(func(): return main.share.company(), 150.0))
	await until("b_garage", 120.0)
	# au port : une carte par île ; on choisit d'y aller avec elle
	main.travel._ask_where()
	await _pick_tile("L'île du Volcan")
	await must("on attend Zoe", await real_wait(func(): return main.duel.step == "attente", 10.0))
	await must("elle s'inscrit", await real_wait(func(): return main.duel.room.get("eq", []).size() == 2, 90.0))
	await shot("partir_attente")
	await press_node(main.duel._wait_ui._go)
	await must("me voila sur l'ile du Volcan", await real_wait(func(): return Jeu.dream() and main.data.id() == "volcan" and playing(), 200.0))
	await must("on s'y retrouve", await real_wait(func(): return main.share.trip.here().size() == 1 and main.share.trip.here()[0].noeud.visible, 90.0))
	await check("c'est bien Zoe", main.share.trip.here()[0].nom == "Zoé")
	await shot("partir_volcan")
	flag("a_vu")
	await until("b_vu", 120.0)
	await check("mes piecettes sont toujours a moi (%d pour 4321)" % int(Jeu.state.songes), int(Jeu.state.songes) in range(4321, 5400))
	await main.travel.go("")
	await must("de retour chez moi", await real_wait(func(): return Jeu.own() and main.data.id() == "" and playing(), 120.0))
	await check("la porte du rendez-vous est oubliee", main.share.trip.pass_key == "" and not main.share.trip.on)


func ami_partir() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {})
	Jeu.state["vehicules"] = {"a": {}, "choix": ""}
	Jeu.state.songes = 777
	Jeu.state.bag = [["pomme", 3]]
	Jeu.state.outfits = Jeu.state.outfits + ["marinier"] if not Jeu.state.outfits.has("marinier") else Jeu.state.outfits
	var clothes: Array = Jeu.state.outfits.duplicate()
	await _start_state()
	await _go_visit()
	var purse := int(Jeu.state.songes)      # la première visite est un succès : il rapporte quelques piécettes
	await check("chez Mika, j'ai mes piecettes a moi (%d pour 777)" % purse, purse in range(777, 1200))
	await check("mon sac aussi", Jeu.total("pomme") == 3)
	await check("et mes tenues", clothes.all(func(c: String) -> bool: return Jeu.state.outfits.has(c)))
	await check("le niveau est celui de son ile", Jeu.level() == 26)
	await check("ses vehicules sont a nous deux", "velo" in Vehicules.wheels())
	# je gagne et je ramasse quelque chose ici
	Jeu.earn(50)
	Jeu.add_item("pomme", 2, true)
	flag("b_garage")
	var d := main.duel
	await must("l'invitation de Mika", await real_wait(func(): return is_instance_valid(d._invite) and d._invite.modulate.a > 0.9 and d._invite.visible, 120.0))
	await shot("partir_invitation")
	await press_node(d._invite.find_child("Rejoindre", true, false))
	await must("inscrite", await real_wait(func(): return d.step == "attente", 20.0))
	await must("me voila sur l'ile du Volcan", await real_wait(func(): return Jeu.dream() and main.data.id() == "volcan" and playing(), 200.0))
	await check("partie de chez moi, avec ma partie a moi", Jeu.slot == "" and not Jeu.guest())
	await check("mes piecettes sont revenues avec moi (%d)" % int(Jeu.state.songes), int(Jeu.state.songes) >= purse + 50)
	await check("et ce que j'ai ramasse (%d pommes)" % Jeu.total("pomme"), Jeu.total("pomme") == 5)
	await check("son velo est reste chez lui", not "velo" in Vehicules.wheels())
	await must("on s'y retrouve", await real_wait(func(): return main.share.trip.here().size() == 1 and main.share.trip.here()[0].noeud.visible, 90.0))
	flag("b_vu")
	await until("a_vu", 120.0)
	await main.travel.go("")
	await must("de retour chez moi", await real_wait(func(): return Jeu.own() and main.data.id() == "" and playing(), 120.0))
	await check("rien n'est compte deux fois (%d pommes)" % Jeu.total("pomme"), Jeu.total("pomme") == 5)


# --- les petits jeux, à deux ---------------------------------------------------------------------------------------------------------------------

const PETITS := [["arcade", "casse"], ["saut", ""], ["vol", "ballons:0"], ["minuit", ""], ["regate", ""]]


func _asked_for(g: String) -> bool:
	## « jeux=vol,minuit » : seulement ceux-là, pour rejouer un morceau.
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("jeux="):
			return g in a.trim_prefix("jeux=").split(",")
	return true


func _game_on(g: String) -> bool:
	match g:
		"arcade":
			return main.panel is BornePanel
		"saut":
			return main.balloon.playing != "" and main.balloon.running
		"vol":
			return main.flight.step == "vol" and main.flight.game != null and main.flight.game.running
		"minuit":
			return main.midnight.step == "jeu" and is_instance_valid(main.midnight.game) and main.midnight.game.running
		"regate":
			return is_instance_valid(main.riddles.regatta) and main.riddles.regatta.running
	return false


func _add_points(g: String, n: int) -> void:
	## Quelques points, sans attendre que le robot sache jouer à tout.
	match g:
		"arcade":
			(main.panel as BornePanel)._start()
			(main.panel as BornePanel).add(n)
		"saut":
			main.balloon.score += n
		"vol":
			main.flight.game.pts += n / 40
		"minuit":
			main.midnight.game.points += n


func _stop_game(g: String) -> void:
	match g:
		"arcade":
			(main.panel as BornePanel).lives = 1
			(main.panel as BornePanel).lose()
		"saut":
			main.balloon.finish()
		"vol":
			main.flight.game.t = main.flight.game.time + 0.5
		"minuit":
			main.midnight.game.time = 100000.0


func _little_game(g: String, plus: String, chef: bool, mine_: int) -> void:
	## Un petit jeu à deux, de l'invitation au résultat. « mine_ » : les points que je marque.
	var d := main.duel
	var other := main.share.pals().keys()[0] as int if not main.share.pals().is_empty() else 0
	if chef:
		d.open(g, plus)
		if not await check("%s : l'autre s'inscrit" % g, await real_wait(func(): return d.room.get("eq", []).size() == 2, 90.0)):
			d.leave()
			return
		await press_node(d._wait_ui._go)
	else:
		if not await check("%s : la carte d'invitation" % g, await real_wait(func(): return is_instance_valid(d._invite) and d._invite.modulate.a > 0.9 and d._invite.visible, 120.0)):
			return
		await press_node(d._invite.find_child("Rejoindre", true, false))
		await check("%s : un toucher, et je suis inscrit" % g, await real_wait(func(): return d.step == "attente", 20.0))
	if not await check("%s : la partie commence des deux cotes" % g, await real_wait(func(): return d.step == "jeu" and _game_on(g), 90.0)):
		return
	if g == "regate":
		await shot("jeu_%s" % g)
		await _regatta(1.0 if chef else 0.8)
		await check("regate : le resultat (%s)" % d.step, await real_wait(func(): return d.step == "" and playing(), 120.0))
		return
	_add_points(g, mine_)
	await check("%s : je vois ses points (%s)" % [g, d.scores], await real_wait(func(): return d.step == "jeu" and int(d.scores.get(other, [0])[0]) > 0, 40.0))
	await pause(1.0)
	await shot("jeu_%s" % g)
	flag("vu_%s_%s" % [g, "a" if chef else "b"])
	await until("vu_%s_%s" % [g, "b" if chef else "a"], 60.0)
	_stop_game(g)
	if g == "arcade":
		await check("arcade : le resultat s'affiche", await real_wait(func(): return main.panel is BornePanel and not (main.panel as BornePanel)._others.is_empty(), 60.0))
		var l: Array = (main.panel as BornePanel)._others
		await shot("jeu_arcade_fin")
		await check("arcade : %s" % (l[0][1] if not l.is_empty() else "rien"), not l.is_empty() and (String(l[0][1]).begins_with("Tu gagnes") if chef else String(l[0][1]).contains("gagne cette fois")))
		main.panel.close()
	elif g == "minuit":
		await check("minuit : la partie se termine", await real_wait(func(): return d.step == "" and main.midnight.game == null, 90.0))
		await pause(1.0)
		await main.midnight._home()
	else:
		await check("%s : la page de fin" % g, await real_wait(func(): return main.panel is ConcertPanel, 90.0))
		await pause(0.6)
		await shot("jeu_%s_fin" % g)
		await press_text("Atterrir" if g == "vol" else "Terminer")
	await check("%s : de retour sur l'ile" % g, await real_wait(func(): return playing() and not main.inside and d.step == "" and main.world.visible, 60.0))


func _ride_park(chef: bool) -> void:
	## Le skatepark à deux : chacun y entre quand il veut, et l'on voit les figures de l'autre.
	if not _asked_for("skate"):
		return
	var me_ := "a" if chef else "b"
	var him := "b" if chef else "a"
	await real_wait(func(): return not main.batiments.ready_node("skatepark").is_empty(), 60.0)
	var g := main.skate
	main.player.teleport(main.batiments.threshold("skatepark") + Vector2(0.9 if chef else -0.9, 1.4), Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.snap()
	main.player.mount("skateboard" if chef else "roller", 2)
	await pause(0.4)
	main.hud.stick = Vector2(0, -1)
	await must("parc : j'entre en roulant", await real_wait(func(): return g.playing == "libre" and g.running, 30.0))
	main.hud.stick = Vector2.ZERO
	flag("parc_" + me_)
	await until("parc_" + him, 60.0)
	var f: Ami = friend() if chef else friend(1)
	await check("parc : je vois l'autre sur ses roulettes", await real_wait(func(): return f.visible and f.ride.id == ("roller" if chef else "skateboard"), 20.0))
	var seen := {"figure": {}, "pente": 0.0, "haut": 0.0}
	var robot := {"fini": false}
	(func() -> void:
		await _park_robot(g, 26.0)
		robot.fini = true).call()
	while not robot.fini:
		await get_tree().process_frame
		if not f.ride.stunt.is_empty():
			seen.figure[f.ride.stunt[0]] = 1
		seen.pente = maxf(seen.pente, f.ride.plane.get_euler().abs().length())
		seen.haut = maxf(seen.haut, f.global_position.y - float(main.batiments.ready_node("skatepark").at.y))
	await check("parc : je vois ses figures (%s), il s'envole (%.1f m) et suit les rampes (%.2f)" % [str(seen.figure.keys()), seen.haut, seen.pente], seen.figure.size() >= 2 and seen.haut > 1.3 and seen.pente > 0.3)
	await shot("parc_deux")
	g.roll_out(true)
	main.player.dismount()
	await check("parc : je ressors", await real_wait(func(): return g.playing == "" and playing(), 20.0))
	flag("parc_fin_" + me_)
	await until("parc_fin_" + him, 90.0)


func hote_petits() -> void:
	## Mika invite Zoé à tous les petits jeux de son île, puis Zoé invite Mika.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0, "bateau": 1, "avion": 0})
	await _start_state()
	for b: String in ["skatepark", "montgolfiere"]:
		await _raise(b)
	await _at_sea_work("aeroport")
	await _open_visit()
	await must("Zoe arrive", await real_wait(func(): return main.share.company(), 150.0))
	await must("je la vois", await real_wait(func(): return friend() != null and friend().visible, 60.0))
	await until("b_prete", 120.0)
	await _ride_park(true)
	for k in PETITS.size():
		if not _asked_for(PETITS[k][0]):
			continue
		if PETITS[k][0] == "minuit":
			Clock.hour = 22.5
		await _little_game(PETITS[k][0], PETITS[k][1], k % 2 == 0, 300)
		flag("a_%d" % k)
		await until("b_%d" % k, 120.0)
	flag("fin")


func ami_petits() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"velo": 0})
	await _start_state()
	await _go_visit()
	await must("je vois Mika", await real_wait(func(): return friend(1) != null and friend(1).visible, 60.0))
	flag("b_prete")
	await _ride_park(false)
	for k in PETITS.size():
		if not _asked_for(PETITS[k][0]):
			continue
		if PETITS[k][0] == "minuit":
			Jeu.state.minuit["jour"] = Clock.today()      # sa lumière est déjà passée cette nuit, donc éteinte chez elle : elle part quand même avec Mika
		await _little_game(PETITS[k][0], PETITS[k][1], k % 2 == 1, 120)
		flag("b_%d" % k)
		await until("a_%d" % k, 120.0)
	await until("fin", 60.0)


# --- une histoire qui finit, un parachute, un message : tout se voit chez l'autre ----------------------------------------------------------

func _tale_ready(id: String) -> void:
	for w: String in Habitants.order():
		Jeu.state.habitants[w] = {"etat": "installe", "jour": 1}
		Jeu.set_flag("rencontre_" + w)
		Jeu.set_flag("emmenage_" + w)
	for k: String in Db.feuilletons.histoires:
		var n := (Db.feuilletons.histoires[k].etapes as Array).size()
		Jeu.state.stats["conte_" + k] = n - 1 if k == id else n
	Jeu.set_flag("conte_" + id)
	Jeu.state.calendrier["conte"] = Clock.today()


func hote_conte() -> void:
	## Le mariage de Quasar et Brume pendant qu'une amie est là : la fête se joue chez les deux, au même endroit. Puis Mika saute en parachute.
	_ready_to_ride("Mika", {"skin": 3, "hair": 5, "hair_color": 4}, {"velo": 0})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.eclats = Jeu.threshold(22)
	_tale_ready("noces")
	await _start_state()
	await _raise("montgolfiere")
	await must("ile ouverte", main.share.open_island())
	flag("code", main.share.code)
	await must("une amie arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("b_la", 90.0)
	await must("le mariage attend", Feuilleton.current() == "noces" and Feuilleton.step().k == "scene")
	var end := Feuilleton.done_steps("noces")
	main.tales.play("noces")
	await must("la scene se joue", await real_wait(func(): return main.tales.playing and main.tales._cast.size() >= 4, 30.0))
	flag("scene", "%.1f|%.1f|%s" % [main.tales._c.x, main.tales._c.z, ",".join(main.tales._cast.keys())])
	await until("scene_vue", 90.0)
	await check("la scene se termine, l'histoire est finie", await real_wait(func(): return not main.tales.playing and playing(), 200.0) and Feuilleton.over("noces") and Feuilleton.done_steps("noces") == end + 1)
	await until("b_fini", 200.0)
	# dans les airs : Zoé voit le ballon, puis le parachute
	main.duel.pals()
	main.balloon._begin(false)
	await must("je m'envole", await real_wait(func(): return main.balloon.playing != "" and main.balloon.running, 60.0))
	flag("en_l_air")
	await until("b_voit", 60.0)
	main.balloon.finish()
	await real_wait(func(): return main.panel is ConcertPanel, 60.0)
	await press_text("Terminer")
	await check("de retour au sol", await real_wait(playing, 30.0))
	flag("fin")


func ami_conte() -> void:
	_ready_to_ride("Zoé", {"skin": 1, "hair": 2}, {"velo": 0})
	await _join_mika()
	var l := (await until("scene", 150.0)).split("|")
	await must("la meme scene commence chez moi", await real_wait(func(): return main.tales.playing and main.tales._cast.size() >= 4, 40.0))
	await check("au meme endroit (%s, %s)" % [main.tales._c, l], Vector2(main.tales._c.x, main.tales._c.z).distance_to(Vector2(float(l[0]), float(l[1]))) < 0.4)
	await check("avec les maries (%s)" % ",".join(main.tales._cast.keys()), "quasar" in main.tales._cast and "brume" in main.tales._cast)
	flag("scene_vue")
	await check("elle se termine, je rejoue", await real_wait(func(): return not main.tales.playing and playing(), 200.0))
	await check("chez moi aussi, l'histoire est finie", await real_wait(func(): return Feuilleton.over("noces"), 90.0))      # son téléphone peut être plus lent que le mien
	await check("les habitants sont revenus", await real_wait(func(): return main.folk.all.quasar.is_processing(), 10.0))
	flag("b_fini")
	await until("en_l_air", 120.0)
	await check("je vois Mika dans les airs", await real_wait(func(): return friend(1) != null and friend(1).visible and friend(1).global_position.y > 6.0, 40.0))
	flag("b_voit")
	await until("fin", 120.0)
	await check("il est redescendu", await real_wait(func(): return friend(1).visible and friend(1).global_position.y < 5.0, 20.0))


# --- les jeux de la grande ville (0.26) -------------------------------------------------------------------------------------------------------

func _sun_robot(g: UnDeuxTrois) -> void:
	## Court quand le soleil dort, s'arrête juste avant qu'il regarde.
	while is_instance_valid(g) and g.running:
		var ok: bool = g.t > g.t0 and not g._looks and g._i < g.cycle.size() and g.t - g.t0 < float(g.cycle[g._i].s) - 0.12 and not g.arrived
		main.hud.stick = Vector2(clampf(-main.player.pos2().x * 0.3, -0.4, 0.4), -0.95) if ok else Vector2.ZERO
		await get_tree().process_frame
	main.hud.stick = Vector2.ZERO


func _leave_kiosk() -> void:
	if main.panel:
		main.panel.close()
	await real_wait(func(): return playing() and main.recess.step == "", 15.0)


static func _rows(g: JeuChacun) -> String:
	## Les points de chacun, pour comparer deux téléphones.
	var l := g.points.keys().map(func(k: Variant) -> String: return "%s=%d" % [k, int(g.points[k])])
	l.sort()
	return " ".join(l)


func hote_kiosque() -> void:
	## Mika et Zoé, au kiosque : « 1, 2, 3, soleil », le grand quiz, puis le concours de pêche.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	flag("a_en_ville")
	await must("Zoe arrive en ville", await real_wait(func(): return main.share.players() == 2, 150.0))
	var r := main.recess
	var zoe: int = main.share.friends.keys()[0]
	# --- soleil
	await _open_kiosk("soleil", "")
	flag("a_ouvre_soleil")
	await check("Zoe s'inscrit", await real_wait(func(): return zoe in r.room.get("eq", []), 40.0))
	r._wait_ui.start.emit()
	await must("le soleil se reveille", await real_wait(func(): return r.step == "jeu" and r.game is UnDeuxTrois, 20.0))
	var g := r.game as UnDeuxTrois
	await check("nous deux et six habitants", g.boss and g.keys().size() == 8 and g.pals.size() == 6)
	flag("a_rythme", str(g.cycle.slice(0, 5)).md5_text())
	await _sun_robot(g)
	flag("a_points_soleil", _rows(g))
	await check("les deux telephones comptent pareil (%s)" % _rows(g), await until("b_points_soleil", 60.0) == _rows(g) and int(g.points["1"]) + int(g.points[str(zoe)]) >= 20)
	await real_wait(func(): return main.panel is ConcertPanel, 12.0)
	await _leave_kiosk()
	# --- le quiz : Zoé se trompe trois fois, les habitants n'ont plus de cœur
	await _open_kiosk("quiz", "")
	flag("a_ouvre_quiz")
	await check("Zoe revient", await real_wait(func(): return zoe in r.room.get("eq", []), 40.0))
	r._wait_ui.start.emit()
	await must("le quiz commence", await real_wait(func(): return r.step == "jeu" and r.game is GrandQuiz, 20.0))
	var q := r.game as GrandQuiz
	for k: String in q.keys():
		if k.begins_with("b"):
			q.hearts[k] = 0
	flag("a_questions", str(q.asked) + str(q.orders))
	while q.running:
		if q.k_ >= 0 and not q._shut and main.player.pos2().distance_to(GrandQuiz.DALLES[q.good()]) > 1.0:
			main.player.teleport(GrandQuiz.DALLES[q.good()] + Vector2(0.3, 0.4))
		await get_tree().process_frame
	await check("Zoe n'a plus de coeur, Mika est le dernier debout (%s)" % _rows(q), int(q.hearts[str(zoe)]) == 0 and int(q.hearts["1"]) == 3 and q.rank_of("1") == 1 and q.k_ == 2)
	flag("a_points_quiz", _rows(q))
	await real_wait(func(): return main.panel is ConcertPanel, 12.0)
	await _leave_kiosk()
	# --- le concours de pêche
	await _open_kiosk("peche", "")
	flag("a_ouvre_peche")
	await check("Zoe veut pecher aussi", await real_wait(func(): return zoe in r.room.get("eq", []), 40.0))
	r._wait_ui.start.emit()
	await must("le concours commence", await real_wait(func(): return r.step == "jeu" and r.game is ConcoursPeche, 20.0))
	var c := r.game as ConcoursPeche
	await pause(1.0)
	main.fishing.landed.emit("p_bar", 61.5)
	await check("la balance garde ma prise", await real_wait(func(): return int(c.points["1"]) > 0, 4.0))
	await check("celle de Zoe arrive aussi", await real_wait(func(): return int(c.points[str(zoe)]) > 0, 20.0) and c.rank_of(str(zoe)) < c.rank_of("1"))
	await until("b_peche_vue", 30.0)
	c.t = ConcoursPeche.DUREE - 1.0
	await check("la cloche sonne, le resultat s'affiche", await real_wait(func(): return main.panel is ConcertPanel, 30.0))
	await until("fin_kiosque", 60.0)
	await _leave_kiosk()
	await check("tout est range", r.game == null and not main.fishing.lent and main.inter.only.is_empty())
	flag("fin_a")


func ami_kiosque() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	Jeu.state.eclats = Jeu.threshold(16)
	await until("a_en_ville", 200.0)
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 30.0))
	var r := main.recess
	var mine := str(r.me())
	# --- soleil
	await until("a_ouvre_soleil", 90.0)
	await _open_kiosk("soleil", "Mika")
	await must("la partie de Mika commence", await real_wait(func(): return r.step == "jeu" and r.game is UnDeuxTrois, 60.0))
	var g := r.game as UnDeuxTrois
	await check("le soleil compte au meme rythme chez nous deux", not g.boss and g.keys().size() == 8 and str(g.cycle.slice(0, 5)).md5_text() == await until("a_rythme", 30.0))
	await _sun_robot(g)
	flag("b_points_soleil", _rows(g))
	await check("les memes points (%s)" % _rows(g), await until("a_points_soleil", 60.0) == _rows(g))
	await real_wait(func(): return main.panel is ConcertPanel, 12.0)
	await _leave_kiosk()
	# --- le quiz
	await until("a_ouvre_quiz", 90.0)
	await _open_kiosk("quiz", "Mika")
	await must("le quiz de Mika commence", await real_wait(func(): return r.step == "jeu" and r.game is GrandQuiz, 60.0))
	var q := r.game as GrandQuiz
	await check("les memes questions, les memes dalles", str(q.asked) + str(q.orders) == await until("a_questions", 30.0))
	while q.running:
		if q.k_ >= 0 and not q._shut and q.alive(mine):
			var wrong: int = (q.good() + 1) % 4
			if main.player.pos2().distance_to(GrandQuiz.DALLES[wrong]) > 1.0:
				main.player.teleport(GrandQuiz.DALLES[wrong] + Vector2(0.3, 0.4))
		await get_tree().process_frame
	await check("trois erreurs : plus de coeur", int(q.hearts[mine]) == 0 and q.right == 0)
	await check("le meme resultat que Mika (%s)" % _rows(q), await until("a_points_quiz", 30.0) == _rows(q))
	await real_wait(func(): return main.panel is ConcertPanel, 12.0)
	await _leave_kiosk()
	# --- le concours de pêche
	await until("a_ouvre_peche", 90.0)
	await _open_kiosk("peche", "Mika")
	await must("le concours de Mika commence", await real_wait(func(): return r.step == "jeu" and r.game is ConcoursPeche, 60.0))
	var c := r.game as ConcoursPeche
	await check("je vois la prise de Mika", await real_wait(func(): return int(c.points["1"]) > 0, 20.0))
	main.fishing.landed.emit("p_bar", 74.0)
	await check("la mienne est plus grosse", await real_wait(func(): return c.rank_of(mine) < c.rank_of("1"), 6.0))
	flag("b_peche_vue")
	await check("la cloche sonne chez moi aussi", await real_wait(func(): return main.panel is ConcertPanel, 40.0))
	flag("fin_kiosque")
	await _leave_kiosk()
	await until("fin_a", 60.0)


func hote_parade() -> void:
	## Mika et Zoé défilent ; Léo, resté sur le trottoir, voit passer leurs chars.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	Char.keep([1, 3, 2, 3, 1, 1, 1])
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	flag("a_en_ville")
	await must("Zoe et Leo arrivent en ville", await real_wait(func(): return main.share.players() == 3, 200.0))
	var r := main.recess
	await until("leo_pret", 60.0)
	await _open_kiosk("parade", "")
	flag("a_ouvre")
	await check("quelqu'un s'inscrit", await real_wait(func(): return r.room.get("eq", []).size() == 2, 60.0))
	var zoe: int = r.room.eq[1]
	flag("a_zoe", str(zoe))
	r._wait_ui.start.emit()
	await must("la parade part", await real_wait(func(): return r.step == "jeu" and r.game is Parade, 20.0))
	var g := r.game as Parade
	await check("cinq chars : le mien, celui de Zoe, et trois habitants", g.show_.floats.size() == 5 and g.show_.floats[0].deco == [1, 3, 2, 3, 1, 1, 1] and g.show_.floats[1].deco == [3, 0, 5, 5, 4, 2, 2])
	await pause(6.0)
	g._do(0)
	flag("a_place", var_to_str(g.show_.floats.map(func(c: Char) -> Vector3: return c.position)))
	await until("b_place", 30.0)
	await until("c_vu", 60.0)
	g.t = Defile.lasts() - 3.0
	await check("le resultat s'affiche", await real_wait(func(): return main.panel is ConcertPanel, 40.0))
	flag("a_fini")
	await until("b_fini", 60.0)
	await until("c_fini", 60.0)
	await _leave_kiosk()
	await check("la rue est vide", main.world.get_node_or_null("Defile") == null and main.player.avatar.visible)


func ami_parade() -> void:
	var who: String = ["Zoé", "Léo"][num - 1]
	await _in_town(who, {"skin": num, "hair": num + 1})
	Jeu.state.eclats = Jeu.threshold(16)
	Char.keep([3, 0, 5, 5, 4, 2, 2])
	await until("a_en_ville", 200.0)
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 40.0))
	var r := main.recess
	if num == 2:
		# Léo regarde depuis la place
		main.player.teleport(Vector2(main.walk.nearest_free(Vector2(6.0, 15.0))))
		flag("leo_pret")
		await check("Leo voit le cortege", await real_wait(func(): return is_instance_valid(r._seen) and r._seen.floats.size() == 5, 120.0))
		await check("avec les vrais chars de Mika et de Zoe", r._seen.floats[0].deco == [1, 3, 2, 3, 1, 1, 1] and r._seen.floats[1].deco == [3, 0, 5, 5, 4, 2, 2])
		await until("a_place", 60.0)
		var at := r._seen.floats[0].position
		await pause(1.0)
		await check("il avance", is_instance_valid(r._seen) and r._seen.floats[0].position.distance_to(at) > 0.5)
		await check("Mika et Zoe ne sont pas en double dans la rue", main.share.friends.values().all(func(f: Dictionary) -> bool: return not f.noeud is Ami or (f.noeud as Ami).aside))
		flag("c_vu")
		await check("puis le cortege s'en va", await real_wait(func(): return not is_instance_valid(r._seen), 60.0))
		await check("et les amis sont de nouveau la", await real_wait(func(): return main.share.friends.values().all(func(f: Dictionary) -> bool: return not f.noeud is Ami or not (f.noeud as Ami).aside), 30.0))
		flag("c_fini")
		await until("a_fini", 60.0)
		return
	await until("a_ouvre", 120.0)
	await _open_kiosk("parade", "Mika")
	await must("la parade de Mika part", await real_wait(func(): return r.step == "jeu" and r.game is Parade, 60.0))
	var g := r.game as Parade
	await check("mon char est le deuxieme", not g.boss and g._mine == 1 and g.show_.floats[1].deco == [3, 0, 5, 5, 4, 2, 2] and g.show_.floats[0].deco == [1, 3, 2, 3, 1, 1, 1])
	var there := str_to_var(await until("a_place", 60.0)) as Array
	var far := 0.0
	for k in there.size():
		far = maxf(far, (there[k] as Vector3).distance_to(g.show_.floats[k].position))
	await check("les chars sont aux memes endroits (au pire %.1f m)" % far, far < 4.0)
	flag("b_place")
	await check("la parade finit pour moi aussi", await real_wait(func(): return main.panel is ConcertPanel, 120.0))
	flag("b_fini")
	await until("a_fini", 60.0)
	await _leave_kiosk()


func _in_hedges(g: Labyrinthe, to: Vector2i) -> void:
	await _hedge_walk(g, to, g.lab.at(to))


func _maze_two(mine: int) -> void:
	## Chacun sur sa dalle, puis tous les deux jusqu'à la cloche. « mine » : 0 pour Mika, 1 pour Zoé.
	var g := main.defis.game as Labyrinthe
	await check("le meme labyrinthe que l'autre", str(g.maze.walls()).md5_text() == (await until("a_plan", 30.0) if mine == 1 else str(g.maze.walls()).md5_text()))
	await check("a deux vrais joueurs, personne ne nous accompagne", g.pals.is_empty() and g.crew.size() == 2)
	for k in g.maze.gates.size():
		var gate: Dictionary = g.maze.gates[k]
		if gate.genre == "deux":
			await _in_hedges(g, gate.dalles[mine])
			await check("porte %d : chacun sa dalle, elle s'ouvre chez moi" % k, await real_wait(func(): return g.lab.doors[k].open, 60.0))
			await pause(0.8)
		else:
			if mine == 1:
				await _in_hedges(g, gate.cle)
			await check("porte %d : la cle de l'un ouvre pour l'autre" % k, await real_wait(func(): return k in g.found, 60.0))
			await _in_hedges(g, gate.a)
			await check("porte %d : ouverte" % k, await real_wait(func(): return g.lab.doors[k].open, 40.0))
	if mine == 0:
		await until("b_passe", 60.0)
		await _in_hedges(g, g.maze.goal)
	else:
		flag("b_passe")
	await check("la cloche sonne pour tous les deux", await real_wait(func(): return main.panel is ConcertPanel, 100.0) and int(Jeu.state.stats.get("labyrinthes", 0)) == 1)
	flag("fini_haies_%d" % mine)
	await until("fini_haies_%d" % (1 - mine), 60.0)
	await _done()
	await check("de retour sur la terrasse", main.room is LieuLabyrinthe and main.defis.game == null)


func hote_labyrinthe() -> void:
	## Le labyrinthe du jour à deux : chacun sur sa dalle, la clé de l'un sert à l'autre, et la cloche sonne pour les deux.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	flag("a_en_ville")
	await must("Zoe arrive en ville", await real_wait(func(): return main.share.players() == 2, 150.0))
	var zoe: int = main.share.friends.keys()[0]
	var d := main.defis
	await main._go_in("labyrinthe")
	await must("dans le jardin", await real_wait(func(): return d.house() == "labyrinthe" and playing(), 25.0))
	d._open_room("labyrinthe", 1)
	flag("a_ouvre")
	await check("Zoe s'inscrit", await real_wait(func(): return zoe in d.room.get("eq", []), 60.0))
	d._start_room()
	await must("la partie commence", await real_wait(func(): return d.game != null and d.game.running, 30.0))
	flag("a_plan", str((d.game as Labyrinthe).maze.walls()).md5_text())
	await _maze_two(0)


func ami_labyrinthe() -> void:
	await _in_town("Zoé", {"skin": 1, "hair": 2})
	Jeu.state.eclats = Jeu.threshold(16)
	await until("a_en_ville", 200.0)
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 30.0))
	var d := main.defis
	await until("a_ouvre", 200.0)
	if await check("l'invitation s'affiche dans la rue", await real_wait(func(): return is_instance_valid(d._invite) and d._invite.modulate.a > 0.9 and d._invite.visible, 40.0)):
		await press_node(d._invite.find_child("Rejoindre", true, false))
	await check("un toucher, et Zoe est inscrite", await real_wait(func(): return d.step == "attente" and int(d.room.chef) == 1, 25.0))
	await must("la partie de Mika commence", await real_wait(func(): return d.game != null and d.game.running, 60.0))
	await _maze_two(1)


func hote_foule() -> void:
	## Six téléphones dans la même partie de « 1, 2, 3, soleil » : tout le monde voit les mêmes points.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	flag("a_en_ville")
	await must("cinq amis arrivent en ville", await real_wait(func(): return main.share.players() == 6, 300.0))
	var r := main.recess
	await _open_kiosk("soleil", "")
	flag("a_ouvre")
	await must("tous s'inscrivent (%s)" % str(r.room.get("eq", [])), await real_wait(func(): return r.room.get("eq", []).size() == 6, 90.0))
	r._wait_ui.start.emit()
	await must("la partie commence", await real_wait(func(): return r.step == "jeu" and r.game is UnDeuxTrois, 20.0))
	var g := r.game as UnDeuxTrois
	await check("six joueurs, et deux habitants pour completer", g.crew.size() == 6 and g.pals.size() == 2)
	await _sun_robot(g)
	flag("a_points", _rows(g))
	for k in range(1, 6):
		var said := await until("points_%d" % k, 90.0)
		await check("le telephone %d compte comme moi (%s)" % [k, said], said == _rows(g))
	await real_wait(func(): return main.panel is ConcertPanel, 12.0)
	await _leave_kiosk()
	flag("fin_foule")


func ami_foule() -> void:
	await _in_town(["Zoé", "Noa", "Lina", "Tom", "Max"][num - 1], {"skin": num, "hair": num + 1})
	Jeu.state.eclats = Jeu.threshold(16)
	await until("a_en_ville", 300.0)
	await get_tree().create_timer(num * 1.5).timeout
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 60.0))
	var r := main.recess
	await until("a_ouvre", 300.0)
	await real_wait(func(): return not r.offer().is_empty(), 40.0)
	await get_tree().create_timer(num * 0.8).timeout
	r.join_soon()
	await must("inscrit", await real_wait(func(): return r.step == "attente" and r.room.chef == 1, 40.0))
	await must("la partie de Mika commence", await real_wait(func(): return r.step == "jeu" and r.game is UnDeuxTrois, 120.0))
	var g := r.game as UnDeuxTrois
	await check("six joueurs ici aussi", g.crew.size() == 6 and g.keys().size() == 8)
	await _sun_robot(g)
	flag("points_%d" % num, _rows(g))
	await check("les memes points que Mika", await until("a_points", 90.0) == _rows(g))
	await real_wait(func(): return main.panel is ConcertPanel, 12.0)
	await _leave_kiosk()
	await until("fin_foule", 120.0)


# --- celui qui a ouvert la partie s'en va : les autres continuent ------------------------------------------------------------------------

func hote_releve() -> void:
	## Mika ouvre « 1, 2, 3, soleil », un quiz, puis le labyrinthe, et s'en va à chaque fois au milieu : Zoé et Noa finissent sans lui.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Jeu.state.eclats = Jeu.threshold(17)
	await _embark()
	await must("Mika anime la ville", await real_wait(func(): return main.share.role == "hote" and main.share.town.step == "anime", 20.0))
	flag("a_en_ville")
	await must("deux amis arrivent en ville", await real_wait(func(): return main.share.players() == 3, 250.0))
	var r := main.recess
	for what: String in ["soleil", "quiz", "peche", "parade"]:
		await _open_kiosk(what, "")
		flag("a_ouvre_" + what)
		await must("les deux s'inscrivent (%s)" % what, await real_wait(func(): return r.room.get("eq", []).size() == 3, 90.0))
		r._wait_ui.start.emit()
		await must("la partie commence (%s)" % what, await real_wait(func(): return r.step == "jeu" and r.game != null, 20.0))
		await real_wait(func(): return r.game.t > 7.0, 40.0)
		r.ask_quit()
		await real_wait(func(): return main.panel is Question, 5.0)
		await press_text("Arrêter")
		await check("Mika est revenu au kiosque, sans resultat (%s)" % what, await real_wait(func(): return r.step == "" and r.game == null and playing(), 15.0) and int(Jeu.state.stats.get("recre_" + what, 0)) == 0)
		flag("a_part_" + what)
		for k: int in [1, 2]:
			await until("b_fini_%s_%d" % [what, k], 300.0)
	var d := main.defis
	await main._go_in("labyrinthe")
	await must("dans le jardin", await real_wait(func(): return d.house() == "labyrinthe" and playing(), 25.0))
	d._open_room("labyrinthe", 0)
	flag("a_ouvre_haies")
	await must("les deux s'inscrivent (haies)", await real_wait(func(): return d.room.get("eq", []).size() == 3, 90.0))
	d._start_room()
	await must("la partie commence (haies)", await real_wait(func(): return d.game != null and d.game.running, 30.0))
	await real_wait(func(): return d.game.t > 4.0, 30.0)
	d.ask_quit()
	await real_wait(func(): return main.panel is Question, 5.0)
	await press_text("Arrêter")
	await check("Mika est revenu sur la terrasse", await real_wait(func(): return d.step == "" and d.game == null and playing(), 15.0))
	flag("a_part_haies")
	for k: int in [1, 2]:
		await until("b_fini_haies_%d" % k, 300.0)
	flag("fin_a")


func _next_leader(what: String, g: PartieRecre) -> void:
	## Mika vient de partir : un seul des deux qui restent mène maintenant.
	await until("a_part_" + what, 120.0)
	await check("Mika parti, la partie continue (%s)" % what, await real_wait(func(): return g.crew.size() == 2, 15.0) and g.running)
	flag("b_mene_%s_%d" % [what, num], "oui" if g.boss else "non")
	var other := await until("b_mene_%s_%d" % [what, 3 - num], 30.0)
	await check("un seul de nous deux mene (moi %s, l'autre %s)" % [g.boss, other], (other == "oui") != g.boss)


func ami_releve() -> void:
	await _in_town(["Zoé", "Noa"][num - 1], {"skin": num, "hair": num + 1})
	Jeu.state.eclats = Jeu.threshold(16)
	await until("a_en_ville", 250.0)
	await get_tree().create_timer(num * 1.5).timeout
	await _embark()
	await must("la ville de Mika est trouvee", await real_wait(func(): return main.share.role == "ami" and main.share.stage == "joue", 40.0))
	var r := main.recess
	for what: String in ["soleil", "quiz", "peche", "parade"]:
		await until("a_ouvre_" + what, 300.0)
		await real_wait(func(): return not r.offer().is_empty() and r.offer().g == what, 40.0)
		await get_tree().create_timer(num * 0.8).timeout
		r.join_soon()
		await must("inscrit (%s)" % what, await real_wait(func(): return r.step == "attente" and r.room.chef == 1, 40.0))
		await must("la partie de Mika commence (%s)" % what, await real_wait(func(): return r.step == "jeu" and r.game != null, 120.0))
		var g := r.game as JeuChacun
		await check("trois joueurs, et Mika mene (%s)" % what, g.crew.size() == 3 and not g.boss)
		if what == "soleil":
			_sun_robot(g as UnDeuxTrois)      # il court pendant que l'on regarde le reste
			await _next_leader(what, g)
			while g.running:
				await get_tree().process_frame
		elif what in ["peche", "parade"]:
			await _next_leader(what, g)
			if what == "peche":
				main.fishing.landed.emit("p_bar", 50.0 + 5.0 * num)      # chacun sort un poisson : celui qui a pris la suite les pèse tous les deux
				await check("nos deux prises sont au tableau", await real_wait(func(): return int(g.points[g.my_key()]) == roundi(500 + 50 * num) and g.keys().filter(func(key: String) -> bool: return not key.begins_with("b") and int(g.points[key]) > 0).size() == 2, 25.0))
			else:
				await check("trois chars de joueurs encore, celui de Mika roule tout seul", (g as Parade).rows.has("1") and g.keys().size() == 5)
				await real_wait(func(): return range(g.keys().size()).any(func(k: int) -> bool: return String((g as Parade).rows[k]).begins_with("b") and int(g.points[(g as Parade).rows[k]]) > 0), 90.0)
			flag("b_vu_%s_%d" % [what, num])
			await until("b_vu_%s_%d" % [what, 3 - num], 90.0)
			if g.boss:
				g.t = (ConcoursPeche.DUREE if what == "peche" else g.limit) - 3.0      # on ne joue pas tout : la fin approche
			await real_wait(func(): return not g.running, 60.0)
		else:
			await _next_leader(what, g)
			var q := g as GrandQuiz
			var from := q._judged
			while q.running and q._judged < from + 2:
				if q.k_ >= 0 and not q._shut and main.player.pos2().distance_to(GrandQuiz.DALLES[q.good()]) > 1.0:
					main.player.teleport(GrandQuiz.DALLES[q.good()] + Vector2(0.4 * num, 0.4))
				await get_tree().process_frame
			await check("deux questions de plus, jugees comme avant (%s)" % _rows(q), q._judged >= from + 2 and int(q.points[q.my_key()]) >= 2)
			if q.boss:
				for key: String in q.keys():
					if key != q.my_key():
						q.hearts[key] = 0          # plus personne d'autre debout : le quiz s'arrête au prochain bilan
			await real_wait(func(): return not q.running, 60.0)
		flag("b_points_%s_%d" % [what, num], _rows(g))
		await check("les memes points des deux cotes (%s : %s)" % [what, _rows(g)], await until("b_points_%s_%d" % [what, 3 - num], 60.0) == _rows(g) and (what == "parade" or not g.points.has("1")))
		await check("le resultat s'affiche (%s)" % what, await real_wait(func(): return main.panel is ConcertPanel, 20.0) and int(Jeu.state.stats.get("recre_" + what, 0)) == 1)
		await _leave_kiosk()
		flag("b_fini_%s_%d" % [what, num])
	var d := main.defis
	await until("a_ouvre_haies", 200.0)
	await main._go_in("labyrinthe")
	await must("dans le jardin", await real_wait(func(): return d.house() == "labyrinthe" and playing(), 25.0))
	await real_wait(func(): return not d.offer().is_empty(), 40.0)
	await get_tree().create_timer(num * 0.8).timeout
	d.join_soon()
	await must("la partie de Mika commence (haies)", await real_wait(func(): return d.game != null and d.game.running, 120.0))
	await _next_leader("haies", d.game)
	if num == 1:
		flag("a_plan", str((d.game as Labyrinthe).maze.walls()).md5_text())
	await _maze_two(num - 1)
	flag("b_fini_haies_%d" % num)
	await until("fin_a", 120.0)



# --- déménager : l'hôte déplace ses boutiques, sa mairie et ses ports ; l'ami les voit au même endroit, puis en déplace à son tour (0.27) ---

func _move_thing(list: String, id: String, to: Vector2) -> String:
	## En mode construction : prend cet élément et le pose là, ou au plus près. Rend « », ou la raison du refus.
	var ch := main.chantier
	ch.pick(list, id)
	if ch.ghost.is_empty():
		return "on ne peut pas le prendre"
	ch._move_to(to)
	ch.let_go()
	for k in 240:
		if ch.ghost.is_empty() or ch.ghost.ok:
			break
		await get_tree().process_frame       # une plage se cherche un bout de côte par image
	if ch.ghost.is_empty() or not ch.ghost.ok:
		var no := String(ch.ghost.get("why", "?"))
		ch.drop_ghost()
		return no
	ch.confirm()
	return "" if ch.ghost.is_empty() else "pas pose"


func _around_marks() -> String:
	## Ce que l'on peut faire près de chaque repère et de quelques maisons, et où : la même chose chez les deux joueurs.
	var out := {}
	for id: String in ["ponton", "quai", "pierre", "cabane"]:
		var c := Places.at(id)
		var l := []
		for cell: Array in main.inter._cells.values():
			for i: Interactable in cell:
				if Vector2(i.pos.x, i.pos.z).distance_to(c) < 9.0 and i.kind in ["bateau", "embarquer", "pierre", "cabane", "quai", "ponton", "paquebot", "peche", "monter"]:
					l.append("%s %.1f %.1f" % [i.kind, i.pos.x, i.pos.z])
		l.sort()
		out[id] = [snappedf(c.x, 0.1), snappedf(c.y, 0.1), l]
	for b: String in ["boutique", "mairie", "cafe", "port", "grand_port"]:
		var q := main.batiments.threshold(b)
		out[b] = [snappedf(q.x, 0.1), snappedf(q.y, 0.1)]
	return JSON.stringify(out, "", true)


func hote_demenage() -> void:
	## Dans une partie privée, l'ami déplace tout comme chez lui, même les boutiques et les ports (« ws:demenage »).
	state_of("Mika", {"skin": 3, "hair": 5, "hair_color": 4, "eye_color": 2})
	Jeu.slot = "_commune"
	Jeu.has_save = true
	Jeu.state.day = 3
	Clock.hour = 10.0
	Jeu.state.eclats = Jeu.threshold(21)
	Settings.set_v("accueil", 3)
	await _start_state()
	await check("ile ouverte", main.share.open_island())
	main.player.teleport(Vector2(-7.0, 1.6), Vector2(0, 1))
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await must("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	await give_digest("depart")
	flag("autour0", _around_marks())
	await until("pret")
	await check("le mode construction s'ouvre", main.chantier.open())
	await pause(0.5)
	var n := 0
	for m: Array in [["batiments", main.batiments.find("boutique"), Vector2(34.0, 12.0)], ["batiments", main.batiments.find("mairie"), Vector2(-38.0, 8.0)], ["reperes", "ponton", Vector2(44.0, 33.0)], ["reperes", "quai", Vector2(-50.0, 31.0)], ["reperes", "pierre", Vector2(-20.0, 4.0)], ["reperes", "cabane", Vector2(14.0, 31.0)]]:
		var no := await _move_thing(m[0], m[1], m[2])
		await check("%s deplace %s" % [m[1], no], no == "")
		await pause(0.4)
		n += 1
	main.chantier.close()
	await wait(playing, 6.0)
	await pause(1.5)
	await give_digest("demenage")
	flag("autour1", _around_marks())
	# l'ami déplace à son tour
	await until("ami_demenage", 200.0)
	await pause(1.5)
	await give_digest("ami_demenage")
	var his := await until("autour2")
	await check("ce qu'il a deplace est ici au meme endroit", await real_wait(func() -> bool: return _around_marks() == his, 10.0))
	await check("aucun chemin coupe (%s)" % [Voirie.lonely(main.world.data, Jeu.monde)], Voirie.lonely(main.world.data, Jeu.monde).is_empty())
	# et l'hôte annule : tout revient, des deux côtés
	flag("fin")
	await until("fini_ami1", 60.0)


func ami_demenage() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "eye_color": 1, "top": ["tee", 1]})
	Jeu.state.reserve = {}
	Jeu.state.eclats = Jeu.threshold(21)
	Clock.tour = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	Jeu.has_save = true
	var why := await main.share.gate.enter({"code": c[0]})
	await must("la porte s'ouvre avec le code (%s)" % why, why == "")
	await must("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await compare("depart")
	var was := await until("autour0")
	await check("au depart, tout est au meme endroit", await real_wait(func() -> bool: return _around_marks() == was, 10.0))
	flag("pret")
	await compare("demenage")
	var his := await until("autour1", 200.0)
	await check("tout a demenage ici aussi", his != was and await real_wait(func() -> bool: return _around_marks() == his, 12.0))
	if _around_marks() != his:
		log_line("    lui : %s" % his)
		log_line("    ici : %s" % _around_marks())
	# on entre dans une boutique déplacée, et l'on marche jusqu'au port
	var door := main.batiments.threshold("boutique")
	await check("la porte de la boutique est libre (%s)" % door, not main.walk.blocked(door, 0.2))
	await check("a pied, on va de la boutique au ponton", main.walk.connected(door, main.batiments.threshold("port")))
	# à notre tour
	await check("le mode construction s'ouvre ici (%s)" % main.chantier.allowed(), main.chantier.open())
	await pause(0.5)
	for m: Array in [["batiments", main.batiments.find("cafe"), Vector2(50.0, -4.0)], ["reperes", "ponton", Vector2(-9.0, 30.0)], ["reperes", "pierre", Vector2(-28.0, -2.0)]]:
		var no := await _move_thing(m[0], m[1], m[2])
		for k in 12:
			if no == "" or m[1] != "pierre":
				break                        # un arbre pousse peut-être là : on essaie un peu plus loin
			no = await _move_thing(m[0], m[1], (m[2] as Vector2) + Vector2.from_angle(k * 2.4) * (2.0 + k * 0.5))
		await check("%s deplace %s" % [m[1], no], no == "")
		await pause(0.6)
	main.chantier.close()
	await wait(playing, 6.0)
	await pause(2.0)
	flag("autour2", _around_marks())
	flag("ami_demenage")
	await compare("ami_demenage")
	await check("aucun refus", not main.hud.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text.contains("n'a pas pu garder")))
	await until("fin", 60.0)


# --- la ville à vingt : rejoindre un ami, ville pleine, changer de ville ensemble, attendre une place, arriver en groupe (0.27) ----------------

const Faux := preload("res://tests/faux_joueur.gd")
var crowd: Array = []
var _count_crowd := 0


func _walk_crowd() -> void:
	for f: RefCounted in crowd:
		f.step(get_process_delta_time())


func _fill(n: int) -> void:
	## Des joueurs sans image, répartis dans les rues, dans la même ville que nous.
	for k in n:
		_count_crowd += 1
		var f: RefCounted = Faux.new("Joueur%d" % _count_crowd, Vector2(-14.0 + (k % 7) * 4.6, 12.0 + (k / 7) * 7.0))
		crowd.append(f)
		f.enter({"vers": main.share.town.city})
		await real_wait(func() -> bool:
			_walk_crowd()
			return f.inside or f.cut >= 0, 8.0)


func hote_vingt() -> void:
	## Mika est en ville. Zoé, son amie, le rejoint par la liste d'amis. Puis la ville se remplit, et Zoé revient.
	await _in_town("Mika", {"skin": 3, "hair": 5})
	Settings.set_v("porte", "MKMKMKMKMK")
	Settings.set_v("contacts", {"ZZZZZZZZZZ": {"nom": "Zoé", "droit": 1, "bloque": false, "vu": 1, "moi": ""}})
	await _embark()
	var s := main.share
	var town := s.town
	await must("par internet, seul (%s)" % town.city, await real_wait(func(): return s.by_web() and s.role == "hote" and town.city != "", 20.0))
	await must("quelqu'un ecoute a ma porte", await real_wait(func(): return s.visits._me == 1, 30.0))
	flag("en_ville", town.city)
	await must("Zoe arrive dans ma ville", await real_wait(func(): return _see("Zoé") != null, 120.0))
	await until("arrivee")
	# la ville se remplit : dix-huit joueurs de plus
	await _fill(18)
	var inside_ := crowd.filter(func(f: RefCounted) -> bool: return f.inside).size()
	await check("vingt joueurs dans la meme ville (%d de plus, %d en tout)" % [inside_, s.players()], inside_ == 18 and await _crowd_wait(func(): return s.players() == 20, 10.0))
	await check("un vingt et unieme n'entre pas", await _refused())
	await view(Vector2(0, 21), 0.0, 13.0, 0.34)
	var t0 := Time.get_ticks_msec()
	var n0 := Engine.get_process_frames()
	await _crowd_wait(func(): return Time.get_ticks_msec() - t0 > 4000, 5.0)
	log_line("vingt joueurs : %.1f images par seconde ; rythme %.2f s ; %d messages recus par le premier" % [(Engine.get_process_frames() - n0) * 1000.0 / (Time.get_ticks_msec() - t0), s.every(), crowd[0].heard])
	var seen := 0
	for f: RefCounted in crowd:
		var a := _see(f.nom)
		seen += 1 if a and a.visible and a.pos2().distance_to(Vector2(f.at.x, f.at.z)) < 2.5 else 0
	await check("on les voit tous marcher (%d)" % seen, seen >= 17)
	await shot("vingt_joueurs")
	# Zoé s'en va, quelqu'un prend sa place, et elle veut revenir : la ville est pleine
	flag("pars")
	await must("Zoe est repartie", await _crowd_wait(func(): return _see("Zoé") == null, 60.0))
	await _fill(1)
	await check("de nouveau vingt", await _crowd_wait(func(): return s.players() == 20, 8.0))
	var was := town.city
	flag("pleine")
	# la première fois, je reste
	await must("la carte s'affiche", await _crowd_wait(func(): return is_instance_valid(town._card), 60.0))
	await shot("ville_pleine")
	await check("elle dit qui, et pourquoi", _all_text(town._card).contains("Zoé veut te rejoindre, mais ta ville est pleine"))
	await press_text("Je reste")
	await until("attend")
	crowd.pop_back().leave()             # une place se libère
	await must("Zoe arrive a la place retenue", await _crowd_wait(func(): return _see("Zoé") != null, 60.0))
	await until("revenue")
	# la deuxième fois, on change de ville ensemble
	flag("pars2")
	await must("Zoe est repartie", await _crowd_wait(func(): return _see("Zoé") == null, 60.0))
	await _fill(1)
	await check("encore vingt", await _crowd_wait(func(): return s.players() == 20, 8.0))
	flag("pleine2")
	await must("la carte revient", await _crowd_wait(func(): return is_instance_valid(town._card), 60.0))
	await press_text("On change de ville ensemble")
	await check("me voila ailleurs (%s, puis %s)" % [was, town.city], await _crowd_wait(func(): return town.city != "" and town.city != was and s.by_web(), 20.0))
	await must("et Zoe aussi", await _crowd_wait(func(): return _see("Zoé") != null, 60.0))
	flag("fin")
	await until("fini_ami1", 60.0)
	for f: RefCounted in crowd:
		f.leave()


func _all_text(n: Node) -> String:
	return "|".join(PackedStringArray(n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)))


func _crowd_wait(cond: Callable, seconds: float) -> bool:
	return await real_wait(func() -> bool:
		_walk_crowd()
		return cond.call(), seconds)


func _refused() -> bool:
	var f: RefCounted = Faux.new("DeTrop")
	f.enter({"vers": main.share.town.city})
	var ok_: bool = await _crowd_wait(func() -> bool:
		f.step(0.03)
		return f.cut == Relais.COMPLET, 8.0)
	f.leave()
	return ok_


func ami_vingt() -> void:
	await _in_town("Zoé", {"skin": 6, "hair": 2, "hair_color": 1})
	Settings.set_v("porte", "ZZZZZZZZZZ")
	Settings.set_v("contacts", {"MKMKMKMKMK": {"nom": "Mika", "droit": 1, "bloque": false, "vu": 1, "moi": ""}})
	var city := await until("en_ville", 200.0)
	# depuis son île, avec la liste d'amis ; d'abord au niveau 12 : pas encore de paquebot, et on le lui dit
	main._open_friends()
	await pause(0.6)
	var early := main.panel as AmisPanel
	early.go("carnet")
	await pause(0.3)
	early.see("MKMKMKMKMK")
	await check("trop tot : on dit pourquoi, sans bouton", await real_wait(func(): return is_instance_valid(early) and early._page.has_node("Aide") and (early._page.get_node("Aide") as Label).text.contains("niveau 15") and not early._page.has_node("Ville"), 30.0))
	await shot("trop_tot")
	main.share.visits.stop_asking()
	early.close()
	await pause(0.5)
	Jeu.state.eclats = Jeu.threshold(15)
	await _phone_mika()
	await must("me voila en ville", await real_wait(func(): return Jeu.in_town() and playing(), 90.0))
	await check("dans la meme ville que lui (%s)" % main.share.town.city, await real_wait(func(): return main.share.town.city == city and _see("Mika") != null, 30.0))
	flag("arrivee")
	await until("pars", 200.0)
	await main.city.leave()
	await must("de retour chez moi", await real_wait(func(): return not Jeu.in_town() and playing(), 90.0))
	await until("pleine", 120.0)
	await _phone_mika()
	await must("il reste, et l'on attend une place", await real_wait(func(): return not main.share.town._wait.is_empty() and main.share.town.line.queued, 60.0))
	await check("on n'est parti nulle part", not Jeu.in_town())
	flag("attend")
	await must("une place s'est liberee", await real_wait(func(): return is_instance_valid(main.share.town._card) and main.share.town._card.visible, 60.0))
	await shot("place_libre")
	await press_text("J'y vais")
	await check("j'y suis", await real_wait(func(): return Jeu.in_town() and playing() and main.share.town.city == city and _see("Mika") != null, 90.0))
	flag("revenue")
	await until("pars2", 60.0)
	await main.city.leave()
	await must("encore chez moi", await real_wait(func(): return not Jeu.in_town() and playing(), 90.0))
	await until("pleine2", 120.0)
	await _phone_mika()
	await check("on a change de ville ensemble (%s)" % main.share.town.city, await real_wait(func(): return Jeu.in_town() and playing() and main.share.town.city != city and _see("Mika") != null, 120.0))
	await until("fin", 60.0)


func _phone_mika() -> void:
	## Téléphone, Amis, « Rejoindre », puis « Le rejoindre en ville ».
	main.share.visits.stop_asking()
	main._open_friends()
	await pause(0.6)
	var p := main.panel as AmisPanel
	if p == null or p.view != "carnet":
		p.go("carnet")
		await pause(0.3)
	p.see("MKMKMKMKMK")
	await must("il est en ville : on me le propose", await real_wait(func(): return is_instance_valid(p) and p._page.has_node("Ville"), 30.0))
	await shot("rejoindre_en_ville")
	await press_text("Le rejoindre en ville")
