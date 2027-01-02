extends "res://tests/parcours.gd"
## Un joueur qui touche à tout, au hasard, pendant des heures de jeu : il ouvre, ferme, ramasse, construit, voyage, change de
## jour. On cherche les erreurs de script, les situations sans issue et les sauvegardes abîmées. Chaque hasard se rejoue.
## godot --headless --fixed-fps 20 --path . res://tests/singe.tscn -- graine=1 duree=600 [depart=vitrine|en_ville|souterrain|sous_la_mer|aux_circuits|au_garage]
## avec un écran : photos=8 dossier=/tmp/x prend une image toutes les huit secondes, à regarder ensuite
## depart=reprise continue la partie déjà enregistrée (celle d'une ancienne version, par exemple) après l'avoir comparée au fichier.

const JAMAIS := ["Effacer", "Toucher encore", "Copier ma partie", "Copier dans", "Reprendre une copie", "Remplacer", "Recommencer", "Créer une île", "Rejoindre", "Continuer l'île", "Nouvelle île", "Copier le rapport", "Nouvelle partie", "Nouveau rêve"]

var rng := RandomNumberGenerator.new()
var trail: Array[String] = []
var acts := 0
var stuck := 0.0
var _last := ""
var _free_at := 0
var alone := false                       ## vrai : le joueur au hasard joue seul ; faux : ses gestes servent à un autre essai
var forbidden: Array = JAMAIS
var _pictures := 0.0                     ## une image toutes les tant de secondes
var _watchful := false                   ## sur l'émulateur, c'est la montre qui compte : trop lent, le jeu ralentit son propre temps


func _ready() -> void:
	Porte.web_off = true                 # un essai ne va jamais frapper au vrai serveur
	NeufPanel.muted = true               # ni lire « Quoi de neuf ? » à chaque passage par le titre
	Visiteurs.film = false
	Themes.force = "aucun"               # ni dépendre de la date du jour
	Fichiers.muted = true                # ni ouvrir la fenêtre des fichiers d'Android : le jeu, derrière, attendrait pour toujours
	alone = true
	var seed_ := 1
	var last := 600.0
	var from := "direct"
	var args := OS.get_cmdline_user_args()
	if OS.has_feature("essai"):          # sur l'émulateur, les choix viennent d'un petit fichier
		args = FileAccess.get_file_as_string("user://groupe.txt").strip_edges().split(" ", false)
		_pictures = 45.0
		_watchful = true
		Settings.values.shadows = false
	for a in args:
		if a.begins_with("graine="):
			seed_ = int(a.trim_prefix("graine="))
		elif a.begins_with("duree="):
			last = float(a.trim_prefix("duree="))
		elif a.begins_with("depart="):
			from = a.trim_prefix("depart=")
		elif a.begins_with("photos="):
			_pictures = float(a.trim_prefix("photos="))
		elif a.begins_with("dossier="):
			out = a.trim_prefix("dossier=")
	if _pictures > 0.0:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	rng.seed = seed_
	seed(seed_)
	Relais.apart = 10000 + randi() % 80000      # il touche à tout, même au bouton d'internet : qu'il n'aille pas chez les vrais joueurs
	_t0 = Time.get_ticks_msec()
	log_line("DEMARRAGE joueur au hasard, graine %d, %.0f s, depart %s" % [seed_, last, from])
	if from != "reprise":
		Jeu.erase()                      # la vraie place de la partie : de retour au titre, « Solo » doit la retrouver
	Settings.values.quality = 0
	Settings.values.quality_auto = false
	Settings.values.multi = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	get_window().size = Vector2i(1600, 720)
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 120.0)
	await call("e_" + from)
	var t := 0.0
	var beat := 0.0
	var next := 0.0
	while t < last:
		if _pictures > 0.0 and t >= next:
			next += _pictures
			await _picture("hasard_%03d" % int(t))
		var t0 := Time.get_ticks_msec()
		var before := _clock
		await one()
		t += _clock - before if not _watchful else (Time.get_ticks_msec() - t0) / 1000.0
		beat += _clock - before
		_watch(_clock - before)
		if stuck > 90.0 and Time.get_ticks_msec() - _free_at > 40000:      # sans image, une île se charge en bien plus d'images
			ko += 1
			log_line("ECHEC BLOQUE mode %d, occupe %s, fenetre %s, dernier geste : %s" % [main.mode, main._busy, main.panel, _last])
			break
		if beat > 60.0:
			beat = 0.0
			ok += 1
			main.save()
			var was := JSON.stringify(Jeu.state)
			var box := FileAccess.get_file_as_string(Jeu.path())
			if Jeu.state.started and JSON.parse_string(box) == null:
				ko += 1
				log_line("ECHEC SAUVEGARDE ILLISIBLE")
			if was.length() > 3_000_000:
				ko += 1
				log_line("ECHEC PARTIE ENORME %d" % was.length())
	log_line("SINGE graine %d : %d gestes en %.0f s de jeu, tour %d, niveau %d, %d piécettes, %d objets poses, partie de %d Ko" % [seed_, acts, t, Clock.tour, Jeu.level(), int(Jeu.state.songes), Jeu.monde.poses.size(), JSON.stringify(Jeu.state).length() / 1024])
	for k: String in _pressed:
		if _pressed[k][0] == 0:
			print("[bouton muet] %d fois : %s" % [_pressed[k][1], k])
	var l := _slow.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return _slow[a][1] > _slow[b][1])
	for k: String in l.slice(0, 12):
		print("[lent] %4.0f ms, %d fois : %s" % [_slow[k][1], _slow[k][0], k])
	await wait(func(): return not main._busy and main.voile.is_open(), 60.0)      # une île se charge peut-être encore : on n'efface pas la partie sous ses pieds
	Jeu.erase()
	if not Style.lost.is_empty():
		ko += 1
		log_line("ECHEC des pictogrammes manquent : %s" % [Style.lost])
	log_line("RESULTAT reussis=%d echecs=%d duree=%d s" % [ok, ko, (Time.get_ticks_msec() - _t0) / 1000])
	log_line("PARCOURS_FINI")
	await get_tree().create_timer(0.5).timeout
	get_tree().quit(1 if ko > 0 else 0)


func e_souterrain() -> void:
	## Le joueur au hasard lâché dans la grotte, avec sa lampe et de quoi réchauffer l'œuf.
	await e_direct()
	Jeu.state.eclats = Jeu.threshold(14)
	Jeu.state.outils.append("lampe")
	for x: Array in [["quartz", 9], ["champilune", 12], ["larme_lune", 2], ["bois", 20]]:
		Jeu.add_item(x[0], x[1], true)
	main._enter_room_now("grotte:seuil")
	await pause(0.5)


var _clock := 0.0
var _tick := 0
var _slow := {}                          ## images longues à calculer : [nombre, la pire] selon le dernier geste


func _process(delta: float) -> void:
	_clock += delta
	var now := Time.get_ticks_usec()
	var ms := (now - _tick) / 1000.0
	if _tick > 0 and ms > 70.0 and main.mode == Main.Mode.JEU and main.voile.is_open():
		var k := _last.get_slice(" {", 0).get_slice(" (", 0).left(48)
		var o: Array = _slow.get(k, [0, 0.0])
		_slow[k] = [o[0] + 1, maxf(o[1], ms)]
	_tick = now


func e_en_ville() -> void:
	## Au hasard dans la grande ville : boutiques, jeux, grande roue, tour, fête, et le bateau du retour.
	await e_direct()
	Jeu.state.eclats = Jeu.threshold(14)
	await _to_town([9.0, 14.0, 19.5, 22.0][rng.randi_range(0, 3)])


func e_reprise() -> void:
	## Une partie d'une ancienne version : rien ne doit manquer après « Continuer ».
	var old: Dictionary = JSON.parse_string(JSON.parse_string(FileAccess.get_file_as_string("user://partie.json")).data)
	var b := button(func(x: Bouton) -> bool: return x.text.begins_with("Solo"))
	log_line("ancienne partie : version %s, bouton « %s »" % [old.get("version", "?"), b.text if b else "ABSENT"])
	if b == null:
		return
	await press_node(b)
	var t := Time.get_ticks_msec()
	while not playing() and Time.get_ticks_msec() - t < 60000:
		await get_tree().process_frame
	var bad := []
	_compare(old, Jeu.state, "", bad)
	log_line("REPRISE %s : %d differences %s" % ["ok" if playing() else "BLOQUEE", bad.size(), bad.slice(0, 30)])


func _compare(a: Variant, b: Variant, at: String, bad: Array) -> void:
	## Tout ce que contenait l'ancien fichier doit se retrouver, à l'exception de ce qui bouge tout seul.
	if at.get_file() in ["heure", "hour", "vu", "temps", "steps", "seconds", "date", "place", "pos", "id"] or bad.size() > 60:
		return
	if a is Dictionary:
		if not b is Dictionary:
			bad.append(at + " n'est plus un dictionnaire")
			return
		for k: Variant in a:
			if not b.has(k):
				bad.append("%s/%s absent (%s)" % [at, k, str(a[k]).left(40)])
			else:
				_compare(a[k], b[k], "%s/%s" % [at, k], bad)
	elif a is Array:
		if not b is Array or b.size() < a.size():
			bad.append("%s raccourci" % at)
			return
		for k in a.size():
			_compare(a[k], b[k], "%s/%d" % [at, k], bad)
	elif (a is float or a is int) and (b is float or b is int):
		if absf(float(a) - float(b)) > 0.011:
			bad.append("%s %s -> %s" % [at, a, b])
	elif a != b:
		bad.append("%s %s -> %s" % [at, str(a).left(24), str(b).left(24)])


func _watch(dt: float) -> void:
	## Personne ne doit rester coincé : au bout d'un moment, soit on joue, soit une fenêtre offre une sortie.
	var free := main.mode == Main.Mode.JEU and not main._busy or not usable().is_empty() or main.box.is_open()
	if free:
		stuck = 0.0
		_free_at = Time.get_ticks_msec()
	else:
		stuck += dt
	_floating(dt)


var _up := {}                            ## habitant -> secondes passées en l'air ou assis sur rien


func _floating(dt: float) -> void:
	## Aucun habitant ne flotte : ses pieds touchent le sol, ou il est sur un vrai siège encore en place.
	if main.folk == null or main.inside or main.mode != Main.Mode.JEU:
		return
	for id: String in main.folk.all:
		if not main.folk.all[id] is Voisin:
			continue                     # Aubin a sa propre routine, sans siège
		var v: Voisin = main.folk.all[id]
		var bad := false
		if v.visible and not v.away and v.global_position.x < 300.0:
			var floor_ := main.walk.height(v.global_position.x, v.global_position.z)
			var seat: Dictionary = v._seat
			if seat.is_empty():
				bad = v.global_position.y > floor_ + 0.30 or v.rig.base_loop == "sit"
			elif seat.has("inter"):
				bad = Voisin._gone(seat.inter)     # un siège occupé est « fermé » aux autres : c'est normal
		_up[id] = float(_up.get(id, 0.0)) + dt if bad else 0.0
		if _up[id] > 4.0:
			ko += 1
			_up[id] = -600.0
			log_line("ECHEC %s flotte ou s'assoit dans le vide en %s (%s)" % [id, v.global_position, v.rig.base_loop])


func usable() -> Array:
	return buttons().filter(func(b: Bouton) -> bool: return not (_pictures > 0.0 and b.text in ["Passer en Ultra"]) and not forbidden.any(func(n: String) -> bool: return b.text.begins_with(n)) and not _leaves(b) and _in_view(b))


func _leaves(b: Bouton) -> bool:
	## « Quitter World of Living Lands ? » ferme vraiment le jeu : l'essai attendrait alors une fin qui ne viendra plus.
	var n: Node = b
	while n and not n is Question:
		n = n.get_parent()
	return n is Question and b.text == "Quitter" and (n as Question).heading.contains(Style.game_name())


func _in_view(b: Control) -> bool:
	## Un bouton plus bas dans une liste ne se touche pas sans la faire défiler.
	var at := b.get_global_transform() * (b.size * 0.5)
	var n: Node = b.get_parent()
	while n is Control:
		if n is ScrollContainer and not Rect2(n.global_position, n.size).has_point(at):
			return false
		n = n.get_parent()
	return true


func shot(n: String) -> void:
	if not alone:                        # sans carte graphique, aucune image ne vient
		await super(n)


func _picture(n: String) -> void:
	## Un instantané de temps en temps, à regarder après coup : à un moment tiré au hasard, l'écran a le droit d'être noir.
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg(out + "/%s.jpg" % n, 0.8)


func say(what: String) -> void:
	acts += 1
	_last = what
	print("[singe] %d %s" % [Engine.get_process_frames(), what])


func one() -> void:
	var r := rng.randf()
	if main.box.is_open():
		var opts := usable().filter(func(b: Bouton) -> bool: return main.box.is_ancestor_of(b))
		if opts.size() > 0:
			var b: Bouton = opts[rng.randi() % opts.size()]
			say("reponse « %s »" % b.text)
			await press_node(b)
		else:
			await tap(Vector2(640, 610))
		await pause(0.2)
		return
	if main.mode == Main.Mode.TITRE and r < 0.9:
		var go := usable().filter(func(b: Bouton) -> bool: return (b.text.begins_with("Continuer") or b.text.begins_with("Solo")) or b.text.begins_with("Visiter") or b.text.begins_with("C'est moi") or b.text.begins_with("Annuler"))
		if go.size() > 0:
			say("titre « %s »" % go[0].text)
			await press_node(go[0])
			await pause(1.0)
			return
	if r < 0.44:
		var l := usable()
		if l.is_empty():
			await pause(0.3)
			return
		var b: Bouton = l[rng.randi() % l.size()]
		var name_ := "%s « %s » %s" % [_window_of(b), b.text.left(40), b.icon.resource_path.get_file() if b.icon else ""]
		say("bouton " + name_)
		var was := _face()
		await press_node(b)
		var served := false
		for k in 12:
			await get_tree().process_frame
			if _face() != was:
				served = true
				break
		_pressed.get_or_add(name_, [0, 0])[0 if served else 1] += 1
	elif r < 0.56:
		var s := get_viewport().get_visible_rect().size
		var p := Vector2(rng.randf_range(0.02, 0.98) * s.x, rng.randf_range(0.05, 0.98) * s.y)
		say("touche %s" % p.round())
		await tap(p)
		await pause(0.15)
	elif r < 0.62:
		var s := get_viewport().get_visible_rect().size
		say("glisse")
		await drag(Vector2(rng.randf(), rng.randf()) * s, Vector2(rng.randf(), rng.randf()) * s, 0.0, 0, 6)
	elif r < 0.86:
		if playing() and main.panel == null and not main.chantier.active:
			await go_somewhere()
		else:
			await pause(0.3)
	elif r < 0.90:
		say("retour d'Android")
		main._go_back()
		await pause(0.2)
	elif r < 0.95:
		if playing():
			main.hud.stick = Vector2.from_angle(rng.randf() * TAU)
			await pause(rng.randf_range(0.3, 1.5))
			main.hud.stick = Vector2.ZERO
	elif r < 0.985:
		if playing() and Clock.running and main.share.role != "ami":      # chez un ami, l'heure est la sienne
			var h := rng.randf_range(0.5, 5.0)
			say("le temps passe : %.1f h" % h)
			Clock.shift += h * 3600.0
			await pause(0.3)
	elif playing() and Jeu.visite.is_empty():
		say("cadeau : songes, objets")
		Jeu.state.songes = int(Jeu.state.songes) + 2000
		Jeu.gain(40)
		for k in 6:
			var ids := Db.items.keys()
			Jeu.add_item(ids[rng.randi() % ids.size()], rng.randi_range(1, 5), true)
		await pause(0.3)


func go_somewhere() -> void:
	## Va droit à une chose avec laquelle on peut faire quelque chose, et le fait.
	var spots := []
	var from: Interactions = main._spots()
	for c in from._cells.values():
		for i: Interactable in c:
			if i.enabled:
				spots.append(i)
	if spots.is_empty():
		return
	# d'abord une sorte de chose, puis l'une d'elles : les portes et les habitants comptent autant que les trois cents fleurs
	var kinds := {}
	for s: Interactable in spots + from._moving:
		if s.enabled:
			kinds.get_or_add(s.kind, []).append(s)
	var same: Array = kinds.values()[rng.randi() % kinds.size()]
	var i: Interactable = same[rng.randi() % same.size()]
	say("va vers %s %s" % [i.kind, str(i.data).left(60)])
	var w: WalkMap = main.room.walk if main.inside else main.walk
	var at := Vector2(i.pos.x, i.pos.z)
	if main.inside:
		at -= Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	var p := Vector2(w.nearest_free(at))
	if p.x > 9000.0:
		return
	if main.inside and main.room is Grotte:
		var here := (w as GrotteWalk).place_of(Vector2(i.pos.x, i.pos.z))
		main.player.teleport(here, (Vector2(i.pos.x, i.pos.z) - here).normalized() if here.distance_to(Vector2(i.pos.x, i.pos.z)) > 0.05 else Vector2(0, 1))
		await pause(0.3)
	elif main.inside:
		main.player.go_to(at)
		await pause(1.2)
	else:
		main.player.teleport(p, (at - p).normalized() if at != p else Vector2(0, 1))
		await pause(0.2)
	if main.current == null or not playing():
		return
	var more: Array = main._extras(main.current)
	var was := _sign_of_life()
	var on: Interactable = main.current
	var act_ := "principale"
	if more.size() > 0 and rng.randf() < 0.5:
		var k: Array = more[rng.randi() % more.size()]
		act_ = k[0]
		say("action %s sur %s" % [k[0], main.current.kind])
		main._on_second(k[0])
	else:
		say("agit sur %s" % main.current.kind)
		main._on_action()
	for k in 14:
		await get_tree().process_frame
		if _sign_of_life() != was:
			return
	print("[sans effet] %s, action %s, %s" % [on.kind, act_, str(on.data).left(80)])


var _pressed := {}                       ## bouton -> [fois où quelque chose a changé, fois où rien n'a changé]


func _window_of(b: Control) -> String:
	var n: Node = b
	while n and n.get_parent() != main.layer:
		n = n.get_parent()
	return (n.get_script() as Script).get_global_name() if n and n.get_script() else "?"


func _face() -> int:
	## Empreinte de tout ce que l'on voit : textes, boutons enfoncés, curseurs, et ce qui a changé derrière.
	var l := _sign_of_life()
	l.append(Settings.values.hash())
	l.append(main.cam.yaw)
	l.append(main.wheels.riding())
	l.append(str(main.chantier.ghost).hash() if main.chantier.active else 0)
	l.append(str(main.chantier.get("tool")))
	for c: Control in main.layer.find_children("*", "Control", true, false):
		if c.is_visible_in_tree():
			l.append(c.get_instance_id())
			if c is Label:
				l.append(c.text)
			elif c is Bouton:
				l.append([c.text, c.enabled, c.toggled, c.color, c.icon])
			elif c is LineEdit or c is TextEdit:
				l.append([c.text, c.has_focus()])
			elif c is ScrollContainer:
				l.append([c.scroll_vertical, c.scroll_horizontal])
			else:
				l.append(c.modulate)
	return l.hash()


func _sign_of_life() -> Array:
	## Ce qui change quand un bouton a servi à quelque chose : fenêtre, dialogue, geste, petit message, partie, lumière…
	var a := main.player.avatar
	return [main.mode, main.panel != null, main.box.is_open(), main.inside, main._busy, main.player.sitting, main.chantier.active, a.in_action(), a.tool_id, a.base_loop, main.hud._toasts.get_child_count(), int(Jeu.state.songes), Jeu.state.bag.size(), Jeu.monde.poses.hash(), main.current != null, Son.chosen, main.fishing != null and main.fishing.get("active") == true]


func e_sous_la_mer() -> void:
	## Au hasard au fond de la mer : trouvailles, épave, temple, retour à la surface, bateau.
	await e_direct()
	Jeu.state.outfits.append_array([Plongee.SUIT, Abysses.CASQUE, Abysses.BOUTEILLES[rng.randi_range(0, 2)]])
	_give_boat()
	await _sail_out()
	main.sea.overboard()
	await wait(func(): return main.player.swimming and not main._busy, 6.0)
	main.abyss.dive()
	await wait(func(): return main.inside and main.room is LieuAbysses and playing(), 12.0)
	if rng.randi() % 2 == 0:
		await main._go_in("temple")
		await wait(func(): return main.room is LieuTemple and playing(), 12.0)


func e_aux_circuits() -> void:
	## Au hasard dans les trois courses : l'accueil, la boutique, la course elle-même, et la centième victoire à portée de roue.
	await e_direct()
	Jeu.state.eclats = Jeu.threshold(14)
	Rollers.mine().pts = 900
	for k: String in ["voiture", "moto"]:
		Rollers.book(k)["victoires"] = Rollers.CENT - 1
	main.skates.go(Rollers.SORTES[rng.randi_range(0, 2)])
	await wait(func(): return main.inside and main.room is LieuCircuit and playing(), 20.0)


func e_au_garage() -> void:
	## Un garage plein, et tout ce qui roule à deux : on entre, on repeint, on repart, on emmène un voisin.
	await e_direct()
	on_day(AVRIL + 1, 11.0)
	Jeu.state.eclats = Jeu.threshold(21)
	Jeu.state.songes = 9000
	for k: String in Garage.RANG:
		Vehicules.store().a[k] = rng.randi_range(0, 5)
	for k: String in ["bateau", "avion", "helico"]:
		Vehicules.store().a[k] = 1
	Vehicules.store().choix = ["moto", "voiture", "tandem"][rng.randi_range(0, 2)]
	var c := main.batiments.suggest("remise", Vector2(38, 10), 0.0)
	Jeu.monde.batiments["remise"] = {"b": "remise", "x": c.x, "z": c.y, "r": 0.0, "v": 0, "j": 0}
	main.batiments.put("remise")
	main.walk.build_grid()
	if rng.randi() % 2 == 0:
		main._go_in("remise")
		await wait(func(): return main.inside and playing(), 12.0)
	else:
		main.player.teleport(main.batiments.threshold("remise"), Vector2(0, 1))
		main.wheels.toggle(Vehicules.current())
