extends "res://tests/textes.gd"
## L'audit du jeu, sans rien laisser de côté :
##   quoi=boutons  chaque bouton de chaque fenêtre, touché deux fois de suite, puis retour au jeu ;
##   quoi=actions  chaque chose que l'on peut toucher, sur l'île, dans chaque pièce, en ville, dans les nuages et aux îles ;
##   quoi=duree    des heures de jeu en boucle, en surveillant ce qui s'accumule en mémoire ;
##   quoi=acoups   combien de temps l'image se fige pour chaque chose courante : enregistrer, ouvrir une fenêtre, entrer, sortir, planter, secouer.
## godot --headless --fixed-fps 20 --path . res://tests/audit.tscn -- quoi=boutons

const SANS := ["ami", "insecte", "debout"]      ## bougent sans cesse ou n'existent que dans un état passager : essayés ailleurs
const CALMES := ["livre", "tableau", "vitrine"]

var presses := 0
var _fresh := true                       ## l'île vient d'être rechargée : rien n'a bougé


func _ready() -> void:
	Porte.web_off = true
	NeufPanel.muted = true
	Visiteurs.film = false
	Themes.force = "aucun"
	Fichiers.muted = true
	alone = true
	Relais.apart = 10000 + randi() % 80000
	var what := "boutons"
	var only_ := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("quoi="):
			what = a.trim_prefix("quoi=")
		elif a.begins_with("lieu="):
			only_ = a.trim_prefix("lieu=")
	_t0 = Time.get_ticks_msec()
	Settings.values.quality = 0
	Settings.values.quality_auto = false
	Settings.values.multi = true
	Settings.values.ville_internet_vu = true
	Jeu.slot = "_audit_" + what
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	get_window().size = Vector2i(1600, 720)
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 120.0)
	await _again()
	where = only_
	await call("a_" + what)
	Jeu.erase()
	if not Style.lost.is_empty():
		ko += 1
		log_line("ECHEC des pictogrammes manquent : %s" % [Style.lost])
	log_line("RESULTAT reussis=%d echecs=%d duree=%d s" % [ok, ko, (Time.get_ticks_msec() - _t0) / 1000])
	log_line("PARCOURS_FINI")
	get_tree().quit(1 if ko > 0 else 0)


func shot(_n: String) -> void:
	pass


func _again() -> void:
	## L'île vitrine, toute neuve.
	var had := ok
	if Jeu.in_town():
		await main.city.leave()
		await real_(func(): return not Jeu.in_town() and playing(), 60.0)
	elif Jeu.away():
		await main.travel.go("")
		await real_(func(): return not Jeu.away() and playing(), 60.0)
	if main.inside:
		main._leave_room_now()
	await e_vitrine()
	ok = had
	Jeu.state.songes = 900000
	main.travel.set_process(true)
	await real_(func(): return playing(), 40.0)
	_fresh = true


func real_(cond: Callable, seconds: float) -> bool:
	var t := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t > seconds * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _idle() -> bool:
	return playing() and main.panel == null and not main.box.is_open() and not main.chantier.active and not main.player.locked and not main.player.sitting


func _calm(what: String) -> bool:
	## Referme tout ce qui s'est ouvert et attend que le joueur ait les mains libres. Faux : la situation est sans issue.
	for n in 40:
		if main.mode == Main.Mode.TITRE:
			await _again()
			return true
		if main.skate.playing != "":
			await pause(0.6)
			main.skate.roll_out(true)        # le parc n'a pas de fin : on en sort par la croix
			await pause(0.4)
		if main.flight.step != "":
			await real_(func(): return main.flight.step in ["", "vol"], 30.0)
			main.flight.ask_quit()               # en l'air non plus : la croix ramène au sol
			await real_(func(): return main.flight.step == "", 30.0)
		if main._busy or not main.voile.is_open() or main.mode == Main.Mode.CINEMATIQUE or main.mode == Main.Mode.CHARGEMENT:
			await real_(func(): return not main._busy and main.voile.is_open() and main.mode not in [Main.Mode.CINEMATIQUE, Main.Mode.CHARGEMENT], 45.0)
		if _idle():
			return true
		if main.box.is_open():
			var l := main.box.find_children("*", "Bouton", true, false).filter(func(b: Bouton) -> bool: return b.is_visible_in_tree() and b.enabled)
			if l.is_empty():
				main.box.tap()
			else:
				await press_node(l[-1])
		elif main.panel != null or main.chantier.active:
			main._go_back()
		elif main.player.sitting:
			main._stand_up()
		await pause(0.35)
	log_line("ECHEC SANS ISSUE après %s : mode %d, fenêtre %s, occupé %s, dialogue %s, verrou %s, assis %s, chantier %s" % [what, main.mode, main.panel.get_script().get_global_name() if main.panel else "aucune", main._busy, main.box.is_open(), main.player.locked, main.player.sitting, main.chantier.active])
	ko += 1
	await _again()
	return false


# --- chaque bouton -------------------------------------------------------------------------------------------------------

func a_boutons() -> void:
	var windows := _windows()
	var mute := {}
	for k: String in windows:
		if where != "" and not Array(where.split("+")).any(func(o: String) -> bool: return k.begins_with(o)):
			continue
		var n := 0
		var total := 0
		while n < 60:
			if Jeu.in_town() or Jeu.away() or main.inside or not Jeu.state.started:
				await _again()
				windows = _windows()
			if k == "joueur":
				_crowd.call(true)
			var p: Panneau = windows[k].call()
			if p == null:
				break
			if p != main.panel:              # quelques fenêtres s'ouvrent elles-mêmes
				main._open_panel(p)
			await pause(0.45)
			if main.panel == null:
				break
			var l := usable().filter(func(b: Bouton) -> bool: return main.panel != null and main.panel.is_ancestor_of(b) and _in_view(b))
			total = l.size()
			if n >= l.size():
				break
			var b: Bouton = l[n]
			n += 1
			var name_ := "%s « %s » %s" % [k, b.text.left(34).replace("\n", " "), b.icon.resource_path.get_file().get_basename() if b.icon else ""]
			var c: Vector2 = b.get_global_transform() * (b.size * 0.5)
			var money := int(Jeu.state.songes)
			_last = name_
			await tap(c)
			if is_instance_valid(b):
				await tap(c)                 # le doigt tremble : deux touchers coup sur coup
			presses += 1
			await pause(0.55)
			var spent := money - int(Jeu.state.songes)
			if spent != 0:
				log_line("ARGENT %s : %d" % [name_, -spent])
			if k in ["joueur", "question_internet"]:
				_crowd.call(false)
				_web.call(false)
			if await _calm(name_):
				ok += 1
		_crowd.call(false)
		_web.call(false)
		await _calm(k)
		if total == 0:
			mute[k] = true
	log_line("BOUTONS %d touches ; fenêtres sans bouton : %s" % [presses, mute.keys()])


# --- chaque chose --------------------------------------------------------------------------------------------------------------

func a_actions() -> void:
	var rooms: Array = []
	for i: Interactable in main.inter.all():
		if i.kind == "porte" and not i.data.lieu in rooms:
			rooms.append(i.data.lieu)
	log_line("LIEUX de l'île : %s" % [rooms])
	var places: Array = [["ile", ""]]
	for r: String in rooms:
		places.append(["ile", "maison:salon" if r == "maison" else r])
	for r: String in ["maison:cuisine", "maison:chambre", "maison:cave", "maison:grenier", "maison:bureau", "maison:veranda", "grotte:seuil"]:
		if not r in rooms and (Grotte.is_cave(r) or Plans.has_piece(r.get_slice(":", 1))):
			places.append(["ile", r])
	places.append(["ville", ""])
	for id: String in Voyages.ILES:
		places.append([id, ""])
	places.append([Nuages.ID, ""])
	for a: Array in places:
		if where != "" and not (a[0] + "/" + a[1]).begins_with(where):
			continue
		await _tour(a[0], a[1])
		if a[0] == "ville":
			var in_town: Array = []
			for i: Interactable in main.inter.all():
				if i.kind == "porte" and i.data.has("lieu") and not i.data.lieu in in_town:
					in_town.append(i.data.lieu)
			log_line("LIEUX de la ville : %s" % [in_town])
			for r: String in in_town:
				await _tour("ville", r)


func _goto(world: String, room: String) -> bool:
	## Dans ce monde, dans cette pièce (« » : dehors), les mains libres.
	var now := "ville" if Jeu.in_town() else (main.data.id() if Jeu.away() else "ile")
	if now != world:
		if world == "ile" or now != "ile":
			await _again()
		if world == "ville":
			await _to_town(14.0)
			await real_(playing, 60.0)
		elif world != "ile":
			if world == Nuages.ID:
				Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(18))
			await main.travel.go(world)
			await real_(playing, 60.0)
			await _calm("arrivée " + world)
	if room == "" and main.inside:
		main._leave_room_now()
		await pause(0.3)
	elif room != "" and (not main.inside or main.room.lieu != room):
		if main.inside:
			main._leave_room_now()
			await pause(0.2)
		main._enter_room_now(room)
		await pause(0.4)
	return playing()


func _find(kind: String, p: Vector3) -> Interactable:
	for i: Interactable in main._spots().all():
		if i.kind == kind and i.enabled and i.pos.distance_to(p) < 0.5:
			return i
	return null


func _tour(world: String, room: String) -> void:
	if not await _goto(world, room):
		log_line("ECHEC on n'arrive pas en %s/%s" % [world, room])
		ko += 1
		return
	await pause(0.6)
	var place := world + ("/" + room if room != "" else "")
	var from := main.player.pos2()
	var todo: Array = []
	var count := {}
	for i: Interactable in main._spots().all():
		if not i.enabled or i.kind in SANS:
			continue
		var key := "%s|%s|%s" % [i.kind, i.data.get("lieu", ""), String(str(i.data.get("id", ""))).rstrip("0123456789_")]
		count[key] = int(count.get(key, 0)) + 1
		if count[key] <= (2 if i.kind in ["arbre", "buisson", "rocher", "objet", "fleur"] else 3):
			todo.append([i.kind, i.pos, i.label, str(i.data).left(70)])
	var done := 0
	var far: Array = []
	for t: Array in todo:
		if not await _goto(world, room):
			break
		var i := _find(t[0], t[1])
		if i == null:
			continue                     # déjà ramassé, ou parti ailleurs
		var c := Vector2(i.pos.x, i.pos.z)
		var here := false
		var foot := false
		for k in 24:
			var q: Vector2 = c + Vector2.from_angle(PI * 0.5 + k * TAU / 8.0) * i.radius * float([0.55, 0.85, 0.25][k / 8])
			if main.player.walk.blocked(q, 0.2) or not main.player.walk.ground_ok(q.x, q.y):
				continue
			var way: bool = room != "" or main.player.walk.connected(q, from)
			if foot and not way:
				continue
			main.player.teleport(q, (c - q).normalized())
			main.refresh_action()
			await pause(0.08)
			if main.current == i:
				here = true
				foot = way
				if way:
					break
		if not here:
			far.append("%s « %s » %s (devant : %s)" % [t[0], t[2], t[3], main.current.label if main.current else "rien"])
			continue
		if not foot:
			far.append("à pied, impossible : %s « %s » %s" % [t[0], t[2], t[3]])
		var name_ := "%s : %s « %s » %s" % [place, t[0], i.label, t[3]]
		_last = name_
		if "bavard" in OS.get_cmdline_user_args():
			log_line("ESSAI %d s %s" % [Time.get_ticks_msec() / 1000, name_])
		var before := str(_sign_of_life()) + str(int(Jeu.state.songes)) + str(Jeu.state.stats)
		await act()
		await pause(0.7)
		done += 1
		if before == str(_sign_of_life()) + str(int(Jeu.state.songes)) + str(Jeu.state.stats):
			log_line("SANS EFFET %s" % name_)
		if await _calm(name_):
			ok += 1
	for s: String in far:
		log_line("INATTEIGNABLE %s : %s" % [place, s])
	log_line("TOUR %s : %d choses, %d essayées, %d hors d'atteinte" % [place, todo.size(), done, far.size()])


# --- pendant des heures ----------------------------------------------------------------------------------------------------------

func _mem() -> Array:
	return [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0]


func a_duree() -> void:
	var windows := _windows()
	var rooms: Array = []
	for i: Interactable in main.inter.all():
		if i.kind == "porte" and not i.data.lieu in rooms:
			rooms.append(i.data.lieu)
	var cycles := {
		"dix minutes dehors": func() -> void: await pause(600.0),
		"entrer partout": func() -> void:
			for r: String in rooms:
				main._enter_room_now("maison:salon" if r == "maison" else r)
				await pause(1.0)
				main._leave_room_now()
				await pause(0.4),
		"toutes les fenêtres": func() -> void:
			for k: String in windows:
				var p: Panneau = windows[k].call()
				if p == null:
					continue
				if p.get_parent() == null:
					main._open_panel(p)
				await pause(0.5)
				_crowd.call(false)
				_web.call(false)
				await _calm(k),
		"une demi-heure passe": func() -> void:
			Clock.tour += 1
			Clock.renewed.emit(Clock.tour, false)
			await pause(20.0),
		"la grande ville": func() -> void:
			await _to_town(14.0)
			await pause(30.0)
			await main.city.leave()
			await real_(func(): return not Jeu.in_town() and playing(), 60.0),
		"les nuages": func() -> void:
			Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(18))
			await main.travel.go(Nuages.ID)
			await real_(playing, 60.0)
			await _calm("nuages")
			await pause(20.0)
			await main.travel.go("")
			await real_(playing, 60.0)
			await _calm("retour"),
		"l'île aux Palmes": func() -> void:
			await main.travel.go("palmes")
			await real_(playing, 60.0)
			await pause(20.0)
			await main.travel.go("")
			await real_(playing, 60.0),
		"menu puis partie": func() -> void: await _again(),
	}
	for name_: String in cycles:
		if where != "" and not name_.contains(where):
			continue
		await cycles[name_].call()       # le premier passage met en mémoire ce qui sert ensuite
		await cycles[name_].call()
		await pause(3.0)
		var a := _mem()
		var n := 4
		for k in n:
			await cycles[name_].call()
		await pause(3.0)
		var b := _mem()
		var d: Array = range(5).map(func(k: int) -> float: return snappedf((b[k] - a[k]) / n, 0.1))
		log_line("MEMOIRE %s : par passage %+.1f nœuds, %+.1f orphelins, %+.1f objets, %+.1f ressources, %+.2f Mo (en tout %d nœuds, %.0f Mo)" % [name_, d[0], d[1], d[2], d[3], (b[4] - a[4]) / n, b[0], b[4]])
		await check("%s : rien ne s'accumule" % name_, absf(d[0]) < 12.0 and absf(d[1]) < 1.0 and d[2] < 120.0 and d[3] < 12.0)


# --- les à-coups -----------------------------------------------------------------------------------------------------------------

var _took := {}


func _lap(what: String, f: Callable) -> Variant:
	var t := Time.get_ticks_usec()
	var r: Variant = f.call()
	var ms := (Time.get_ticks_usec() - t) * 0.001
	if ms > float(_took.get(what, 0.0)):
		_took[what] = ms
	return r


func _worst(what: String, seconds: float) -> void:
	## L'image la plus longue pendant ces secondes-là.
	var last := Time.get_ticks_usec()
	var end := last + int(seconds * 1000000.0)
	var worst := 0.0
	while Time.get_ticks_usec() < end:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) * 0.001)
		last = now
	_took[what] = maxf(float(_took.get(what, 0.0)), worst)


func a_acoups() -> void:
	## Sur l'île terminée, la plus lourde de toutes.
	Engine.max_fps = 60                  # la vraie cadence : chaque image a le temps de respirer
	await pause(2.0)
	await _worst("se promener", 6.0)
	# enregistrer : l'île terminée ne s'enregistre pas, on fait donc les mêmes gestes à la main
	for k in 4:
		var data: String = _lap("enregistrer : relire la partie", func() -> String: return JSON.stringify(Salon.whole()))
		var txt: String = _lap("enregistrer : sceller", func() -> String: return JSON.stringify({"data": data, "sum": Jeu._sum(data)}))
		_lap("enregistrer : ecrire (%d ko)" % (txt.length() / 1024), func() -> bool: return Jeu._write(txt.to_utf8_buffer()))
		await get_tree().process_frame
	var windows := _windows()
	for k: String in windows:
		if main.inside or Jeu.in_town() or Jeu.away():
			await _again()
			windows = _windows()
		var p: Panneau = _lap("fenetre " + k, windows[k])
		if p == null:
			continue
		if p != main.panel:
			main._open_panel(p)
		await _worst("  puis, %s" % k, 0.5)
		await _calm(k)
	await _again()
	for room: String in ["maison", "boutique", "musee", "mairie", "cafe"]:
		if not Jeu.monde.batiments.has(room):
			continue
		_lap("entrer : " + room, func() -> void: main._enter_room_now("maison:salon" if room == "maison" else room))
		await _worst("  puis, dedans : " + room, 2.5)
		await real_(func(): return main.inside and playing(), 30.0)
		main._leave_room_now()
		await _worst("  sortir : " + room, 1.5)
		await real_(func(): return not main.inside and playing(), 30.0)
	for w: String in ["palmes", "ville"]:
		if w == "ville":
			await _to_town(14.0)
		else:
			await main.travel.go(w)
		await real_(func(): return playing(), 90.0)
		await _worst("se promener : " + w, 5.0)
		if Jeu.in_town():
			await main.city.leave()
		else:
			await main.travel.go("")
		await real_(func(): return not Jeu.away() and not Jeu.in_town() and playing(), 90.0)
	var l: Array = _took.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return _took[a] > _took[b])
	for k: String in l.slice(0, 45):
		log_line("   %6.0f ms : %s" % [_took[k], k])
	await check("rien de courant ne fige l'image plus d'une demi-seconde (%s, %.0f ms)" % [l[0], _took[l[0]]], _took[l[0]] < 500.0)
