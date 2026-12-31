class_name Restaurant
extends Systeme
## Mon restaurant : on compose sa carte avec les plats que l'on sait cuisiner, on choisit un plat du jour, on fait le service, et les habitants
## de l'île viennent manger. Entre deux services, la maison tourne doucement : une petite caisse attend le patron.

const PLATS_MIN := 3
const PLATS_MAX := 5
const AVIS := [0, 12, 34, 70, 120, 190]      ## ce qu'il faut de clients contents pour chaque étoile
const CAISSE_MAX := 8                ## tours que la caisse garde

var step := ""                       ## « » ou service
var game: ServiceMaison
var ui: ServiceUI
var _asked := false


# --- règles ------------------------------------------------------------------------------------------------------------------------

static func store() -> Dictionary:
	return Jeu.state.get_or_add("resto", {"carte": [], "jour": "", "avis": 0.0, "caisse": Clock.tour, "clients": 0})


static func known() -> Array:
	## Les plats que je sais cuisiner.
	return Db.recettes.keys().filter(func(r: String) -> bool: return Db.recettes[r].get("lieu", "") == "cuisine" and Db.items.has(r) and Db.items[r].type == "plat" and (Jeu.creative() or Jeu.knows(r)))


static func card() -> Array:
	## Ma carte. Tant que l'on n'a rien choisi, les plats les plus simples que l'on connaît.
	var k := known()
	var l: Array = (store().carte as Array).filter(func(id: String) -> bool: return id in k)
	if l.size() < PLATS_MIN:
		k.sort_custom(func(a: String, b: String) -> bool: return int(Db.recettes[a].get("niv", 0)) < int(Db.recettes[b].get("niv", 0)))
		for id: String in k:
			if l.size() >= PLATS_MIN:
				break
			if id not in l:
				l.append(id)
	return l


static func stars() -> int:
	return AVIS.filter(func(n: int) -> bool: return float(store().avis) >= n).size() - 1


static func ranks() -> int:
	## Services ouverts : le petit, puis le grand à deux étoiles, puis la salle comble à quatre.
	return 1 + int(stars() >= 2) + int(stars() >= 4)


static func takings() -> int:
	## Ce qu'il y a dans la caisse : un peu à chaque tour, selon les étoiles et la carte. Personne ne perd rien à ne pas passer.
	var n := clampi(Clock.tour - int(store().caisse), 0, CAISSE_MAX)
	return n * (8 + 7 * stars() + 3 * card().size())


static func guests() -> Array:
	## Qui vient manger : les villageois de l'île, puis les marchands quand ils ne travaillent pas, et quelques gens de passage.
	var out := Residents.settled()
	for w: String in Db.habitants:
		if w not in out and Habitants.state(w) == "installe" and not Citadins.townie(w):
			out.append(w)
	if out.size() < 6:
		for w: String in Db.habitants:
			if Citadins.townie(w) and not Citadins.keeper(w) and out.size() < 8:
				out.append(w)
	return out


static func price() -> float:
	## Trois services bien payés par tour ; ensuite, on cuisine pour le plaisir de recevoir.
	var s := store()
	if int(s.get("j", -1)) != Clock.tour:
		s["j"] = Clock.tour
		s["n"] = 0
	return 1.0 if int(s.n) < 3 else 0.25


# --- ce que l'on y fait ------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	if i.kind != "resto":
		return false
	if Jeu.right() < Protocole.Droit.CONSTRUIRE:
		main.hud.toast("Ça sent très bon. Le patron n'est pas là pour l'instant", Style.icon("restaurant"))
		return true
	open()
	return true


func open() -> void:
	Son.play("ui_ouvrir", -6.0)
	var n := stars()
	var p := ChoixPanel.new("Mon restaurant", "%s. %d client%s servi%s depuis l'ouverture." % ["Pas encore d'étoile" if n == 0 else "%d étoile%s sur 5" % [n, "s" if n > 1 else ""], int(store().clients), "s" if int(store().clients) > 1 else "", "s" if int(store().clients) > 1 else ""], Vector2(1080, 640))
	var enough := card().size() >= PLATS_MIN
	for r in 3:
		var need: int = [0, 2, 4][r]
		p.options.append([["Un petit service", "Un grand service", "Salle comble"][r], ("%d clients, plateau de %d" % [ServiceMaison.TOURS[r][0], ServiceMaison.TOURS[r][4]] if r < ranks() else "Il faut %d étoiles" % need) if enough else "Il faut savoir cuisiner au moins trois plats", "restaurant", func() -> void: serve(r), enough and r < ranks(), [Style.MENTHE, Style.PECHE, Style.CORAIL][r]])
	p.options.append(["La carte", "%s" % ", ".join(card().map(func(id: String) -> String: return Db.item_name(id))), "livre", _open_card, not known().is_empty(), Style.LAVANDE])
	var day: String = store().jour
	p.options.append(["Le plat du jour", "%s : moitié plus de pourboire au prochain service" % Db.item_name(day) if day != "" else "Un plat tiré de ton sac, et tout le monde en veut", Db.icon(day) if day != "" else Style.icon("manger"), _open_day, true, Style.SOLEIL])
	p.options.append(["La caisse", "%d piécettes t'attendent" % takings() if takings() > 0 else "Vide pour l'instant. Elle se remplit un peu à chaque demi-heure", "songe", _collect, takings() > 0, Style.CIEL])
	main._open_panel(p)


func _collect() -> void:
	var n := takings()
	store()["caisse"] = Clock.tour
	Jeu.earn(n)
	Son.play("songes", -4.0)
	main.hud.toast("%d piécettes dans la caisse" % n, Style.icon("songe"))
	main.save()


func _open_card() -> void:
	var p := CarteRestoPanel.new()
	p.done.connect(func() -> void:
		main.goals.check_all()
		main.save())
	main._open_panel(p)


func _open_day() -> void:
	var l := card().filter(func(id: String) -> bool: return Jeu.total(id) > 0 or Jeu.creative())
	if l.is_empty():
		main.hud.toast("Cuisine d'abord un des plats de ta carte, et reviens avec", Style.icon("manger"))
		Son.play("refus", -8.0)
		return
	var p := ChoixPanel.new("Le plat du jour", "On en prend un dans ton sac. Au prochain service, il rapporte moitié plus.")
	for id: String in l:
		p.options.append([Db.item_name(id), "Tu en as %d" % Jeu.total(id) if not Jeu.creative() else "Tout chaud", Db.icon(id), func() -> void:
			if store().jour == id or Jeu.creative() or Jeu.use(id, 1):
				store()["jour"] = id
				Son.play("sonnette", -6.0)
				main.hud.toast("Plat du jour : %s" % Db.item_name(id).to_lower(), Db.icon(id))
				main.save(), true, Style.SOLEIL])
	main._open_panel(p)


# --- le service --------------------------------------------------------------------------------------------------------------------

func serve(rank: int) -> void:
	await main._wait(0.25)
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await main.get_tree().process_frame
	if step != "" or not main.inside or main.room.lieu != "restaurant":
		return
	step = "service"
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.stop_path()
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	if step == "" or not main.inside:
		_clear()
		return
	main.hud.set_visible_hud(false)
	game = ServiceMaison.new()
	add_child(game)
	game.open(main, rank, card(), store().jour)
	main.player.teleport(game.bar, Vector2(0.3, 1))
	main.cam.pilot = func(_d: float) -> Array: return [Interieur.ORIGIN + Vector3(0.55, 7.7, 8.4), Interieur.ORIGIN + Vector3(0.55, 0.0, -0.55), 43.0]
	ui = ServiceUI.new()
	ui.bind(game)
	ui.quit.connect(_ask_quit)
	main.layer.add_child(ui)
	main.layer.move_child(ui, main.hud.get_index() + 1)
	await main.voile.open(0.4)
	for k in [3, 2, 1]:
		if step == "":
			return
		ui.big(str(k), 0.55)
		Son.play("tic", -3.0)
		await main._wait(0.6)
	if step == "":
		return
	ui.big("Service !", 0.9)
	Son.play("sonnette", -4.0)
	Son.music("musique_course", 0.6)
	game.go()
	await game.ended
	if step == "":
		return
	ui.big("Bravo !", 1.2)
	await main._wait(1.3)
	if step != "":
		await _result()


func _ask_quit() -> void:
	if _asked or step == "" or game == null or not game.running:
		return
	_asked = true
	game.set_process(false)
	var q := Question.new("Fermer la cuisine ?", "Ce service ne comptera pas.", "Fermer", "Continuer")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main.layer.add_child(q)
	main.panel = q
	await q.closed
	main.panel = null
	_asked = false
	if step == "" or game == null:
		return
	if said.ok:
		await _home()
	else:
		game.set_process(true)


func _result() -> void:
	var s := store()
	var before := stars()
	var k := price()
	var part := game.score()
	var coins := roundi(game.tips * k)
	s["n"] = int(s.get("n", 0)) + 1
	s["avis"] = snappedf(float(s.avis) + game.points, 0.01)
	s["clients"] = int(s.clients) + game.done
	s["jour"] = ""
	Jeu.earn(coins)
	Jeu.gain(8)
	Jeu.stat("services_maison")
	Jeu.stat("clients_servis", game.done)
	for w: String in game.fed:
		# un habitant bien nourri s'en souvient
		if Habitants.state(w) == "installe" and not Citadins.townie(w):
			Jeu.add_friendship(w, 1)
	var l := game.lines()
	if stars() > before:
		l.append(["etoile", "Ton restaurant a maintenant %d étoile%s !" % [stars(), "s" if stars() > 1 else ""]])
	elif stars() < 5:
		l.append(["etoile", "Encore %d clients contents avant l'étoile suivante" % ceili(float(AVIS[stars() + 1]) - float(s.avis))])
	if k < 1.0:
		l.append(["chrono", "Après trois services, les pourboires sont plus petits %s" % "jusqu'à la prochaine demi-heure"])
	ui.visible = false
	var n := 3 if part >= 0.85 else (2 if part >= 0.6 else (1 if part >= 0.3 else 0))
	var p := ConcertPanel.new({"nom": "Le service est fini", "etoiles": n, "record": false, "part": part, "piecettes": coins, "lignes": l, "non": "Terminer"})
	var next := {"encore": false}
	p.again.connect(func() -> void: next.encore = true)
	main.layer.add_child(p)
	main.panel = p
	await p.closed
	main.panel = null
	main.save()
	main.goals.check_all()
	var rank := game.rank
	if step == "":
		return
	await _home()
	if next.encore and main.inside and main.room.lieu == "restaurant":
		serve(mini(rank, ranks() - 1))


func _home() -> void:
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.3)
	_clear()
	await main.voile.open(0.4)
	main._start_controls()
	main._refresh_goal()


func _clear() -> void:
	step = ""
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	if is_instance_valid(game):
		game.queue_free()
	game = null
	main.player.pace = 1.0
	main.cam.pilot = Callable()
	main.hud.set_visible_hud(true)
	main._busy = false
	if main.room:
		main._update_ambience(true)


func room_left() -> void:
	if step != "":
		_clear()


func clear() -> void:
	if step != "":
		_clear()
