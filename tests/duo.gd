extends "res://tests/parcours.gd"
## Multijoueur local, pour de vrai : plusieurs copies du jeu, chacune avec sa partie, se parlent par le réseau.
## L'une ouvre son île, les autres la rejoignent. Elles s'attendent grâce à de petits fichiers dans un dossier commun.
## godot --path . res://tests/duo.tscn -- role=hote|ami num=1 commun=/tmp/duo scene=base dossier=/tmp/duo/hote

var role := "hote"
var num := 1
var common := "/tmp/duo"
var scene := "base"
var address := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"role": role = v
			"num": num = int(v)
			"commun": common = v
			"scene": scene = v
			"dossier": out = v
			"adresse": address = v
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	Jeu.erase()
	Settings.set_v("quality", 0)
	Settings.set_v("shadows", false)
	Settings.set_v("quality_auto", false)
	_t0 = Time.get_ticks_msec()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 200.0)
	log_line("DEMARRAGE %s %d" % [role, num])
	await call("%s_%s" % [role, scene])
	log_line("RESULTAT reussis=%d echecs=%d duree=%d s" % [ok, ko, (Time.get_ticks_msec() - _t0) / 1000])
	for r in report:
		log_line(r)
	log_line("PARCOURS_FINI")
	flag("fini_%s%d" % [role, num], str(ko))
	await get_tree().create_timer(0.5).timeout
	get_tree().quit(1 if ko > 0 else 0)


func log_line(s: String) -> void:
	print("[%s%d] " % [role, num], s)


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
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	var p := "%s/%s.flag" % [common, n]
	while Time.get_ticks_msec() < end:
		if FileAccess.file_exists(p):
			return FileAccess.get_file_as_string(p)
		await get_tree().process_frame
	await check("signal « %s » recu" % n, false)
	return ""


func real_wait(cond: Callable, seconds := 10.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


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
	Jeu.state.hour = 9.5
	Jeu.state.reserve["chaise_rustique"] = 3
	Jeu.state.reserve["banc"] = 2
	Jeu.state.habitants["grisou"] = {"etat": "installe", "jour": 1}
	Jeu.state.world.batiments["boutique"] = {"b": "boutique", "x": 0.0, "z": 12.0, "r": 0.0, "j": 0}
	await _start_state()
	await check("partie de l'hote chargee", playing())
	# ouvrir l'île depuis le carnet, au doigt
	await press_icon("carnet")
	await wait(func(): return main.panel is CarnetPanel, 5.0)
	await tap_tile("amis")
	await wait(func(): return main.panel is AmisPanel, 5.0)
	await pause(0.5)
	await shot("amis_accueil")
	await tap_tile("Créer une île privée")
	await check("l'ile est ouverte", await wait(func(): return main.share.hosting() and main.panel is AmisPanel and main.panel.view == "hote", 5.0))
	await pause(0.4)
	await shot("amis_code")
	await press_icon("fermer")
	await wait(playing, 5.0)
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await check("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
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
	main.chantier._move_to(Vector2(-4.0, 4.6))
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
	flag("vu_roule")
	# les habitants : il parle à Aubin
	await until("parle")
	await pause(0.4)
	await check("Aubin l'ecoute", main.aubin.mode == Villager.Mode.TALKING and main.aubin.partner == a)
	flag("vu_parle")
	# à la maison
	main._enter_room_now("maison:salon")
	await until("dans_la_maison")
	await pause(0.6)
	await check("on se retrouve dans le salon", a.visible and a.lieu == "maison:salon")
	await shot("dans_le_salon")
	await check("l'ile vit encore dehors", main.world.process_mode != Node.PROCESS_MODE_DISABLED)
	flag("vu_salon")
	main._leave_room_now()
	# un nouveau jour
	await until("dehors")
	Clock.hour = 4.95
	Clock.advance(0.2)
	flag("nouveau_jour", "%d|%d" % [Clock.day, main.pickups.ground.size()])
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
	await press_icon("fermer")
	await wait(playing, 5.0)
	await check("la chaise de l'ami est restee", Jeu.monde.poses.has(id))
	await until("rentre")


func ami_base() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2, "hair_color": 1, "eye_color": 1, "top": ["tee", 1]})
	Clock.day = 12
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
	await press_text("Multijoueur local")
	await pause(0.6)
	await shot("accueil")
	await tap_tile("Rejoindre une île")
	var panel := func() -> AmisPanel:
		var l := main.layer.get_children().filter(func(n): return n is AmisPanel)
		return l[0] if l.size() > 0 else null
	await check("l'ile est trouvee toute seule", await real_wait(func(): return main.share.search.found.size() > 0, 15.0))
	await pause(0.5)
	await shot("iles_proches")
	await tap_tile(main.share.search.found.keys()[0])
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
	await pause(0.1)
	await shot("on_frappe")
	await check("on arrive sur l'ile", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
	await pause(0.6)
	await shot("arrivee")
	await until("vu_arrive")
	await check("chez Mika, au jour 3 (%d, %s)" % [Clock.day, Clock.label()], Jeu.guest() and main.share.host_name == "Mika" and Clock.day == 3)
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
	# parler à Aubin
	var v: Villager = main.folk.all.aubin
	await catch_up(v)
	await act()
	await check("Aubin nous parle", await real_wait(func(): return main.box.is_open(), 8.0))
	flag("parle")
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
	await check("le nouveau jour arrive ici aussi (%d)" % Clock.day, await real_wait(func(): return Clock.day == int(j[0]), 8.0))
	await check("memes trouvailles au sol (%d sur %s)" % [main.pickups.ground.size(), j[1]], await real_wait(func(): return main.pickups.ground.size() == int(j[1]), 8.0))
	flag("vu_jour")
	await until("ferme")
	await check("retour chez soi", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
	await shot("retour_titre")
	await check("notre partie est intacte : jour %d, %s" % [int(Jeu.state.day), Jeu.state.name], int(Jeu.state.day) == 12 and absf(float(Jeu.state.hour) - 15.0) < 0.2 and not Jeu.away())
	await check("on garde ce que l'on a recu", Jeu.count("coquillage_nacre") >= 2 and Jeu.count("pomme") >= 3)
	flag("rentre")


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
	Jeu.state.hour = 10.0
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
	flag("fin")
	for k in 4:
		await until("parti_%d" % (k + 1), 60.0)
	await check("ils sont repartis", await real_wait(func(): return main.share.players() == 1, 20.0))
	main.share.close()


func ami_cinq() -> void:
	state_of(["Zoé", "Noa", "Lina", "Tom", "Max"][num - 1], {"skin": num, "hair": num + 1, "hair_color": num * 2, "top": [["tee", 1], ["pull", 0], ["sweat", 1], ["cire", 0], ["tee", 0]][num - 1], "hat": []})
	Clock.day = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	if num == 5:
		await until("complet", 200.0)
	else:
		await get_tree().create_timer(num * 0.7).timeout
	var why := [""]
	main.share.failed.connect(func(t: String) -> void: why[0] = t)
	main.share.join(address if address != "" else "127.0.0.1", int(c[1]), c[0])
	if num == 5:
		await real_wait(func(): return why[0] != "", 15.0)
		await check("le sixieme est refuse : %s" % why[0], why[0].contains("pleine"))
		flag("sixieme_refuse")
		return
	await check("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 120.0))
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
	await until("fin", 60.0)
	main.share.go_back()
	await check("de retour", await real_wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0))
	flag("parti_%d" % num)


# --- l'hôte disparaît, puis revient ------------------------------------------------------------------------------------

func hote_coupure() -> void:
	state_of("Mika", {"skin": 3, "hair": 5})
	Jeu.state.day = 3
	Jeu.state.hour = 10.0
	await _start_state()
	await check("ile ouverte", main.share.open_island())
	flag("pid", str(OS.get_process_id()))
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await check("un ami arrive", await real_wait(func(): return main.share.company(), 120.0))
	await until("revenu", 120.0)
	await check("toujours deux joueurs", await real_wait(func(): return main.share.players() == 2, 15.0))
	flag("coupe_net")
	await until("chez_lui", 90.0)


func ami_coupure() -> void:
	state_of("Zoé", {"skin": 6, "hair": 2})
	Clock.day = 5
	Jeu.save_game()
	var c := (await until("code", 200.0)).split("|")
	var pid := await until("pid")
	main.share.join("127.0.0.1", int(c[1]), c[0])
	await check("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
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


# --- un téléphone bricolé --------------------------------------------------------------------------------------------------

func hote_triche() -> void:
	state_of("Mika", {"skin": 3, "hair": 5})
	Jeu.state.day = 3
	Jeu.state.hour = 10.0
	Jeu.state.reserve["chaise_rustique"] = 1
	Settings.set_v("accueil", 2)
	await _start_state()
	await check("ile ouverte", main.share.open_island())
	flag("code", "%s|%d" % [main.share.code, main.share.link.port])
	await check("il est entre", await real_wait(func(): return main.share.company(), 120.0))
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
	main.share.join("127.0.0.1", int(c[1]), c[0])
	await check("arrive", await real_wait(func(): return main.share.stage == "joue" and playing(), 90.0))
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
