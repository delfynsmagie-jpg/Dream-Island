extends "res://tests/parcours.gd"
## Un joueur qui touche à tout, au hasard, pendant des heures de jeu : il ouvre, ferme, ramasse, construit, voyage, change de
## jour. On cherche les erreurs de script, les situations sans issue et les sauvegardes abîmées. Chaque hasard se rejoue.
## godot --headless --fixed-fps 20 --path . res://tests/singe.tscn -- graine=1 duree=600 [depart=vitrine]
## depart=reprise continue la partie déjà enregistrée (celle d'une ancienne version, par exemple) après l'avoir comparée au fichier.

const JAMAIS := ["Effacer", "Toucher encore", "Copier ma partie", "Copier dans", "Reprendre une copie", "Remplacer", "Créer une île", "Rejoindre", "Continuer l'île", "Nouvelle île", "Copier le rapport", "Nouvelle partie", "Nouveau rêve"]

var rng := RandomNumberGenerator.new()
var trail: Array[String] = []
var acts := 0
var stuck := 0.0
var _last := ""
var _free_at := 0


func _ready() -> void:
	var seed_ := 1
	var last := 600.0
	var from := "direct"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("graine="):
			seed_ = int(a.trim_prefix("graine="))
		elif a.begins_with("duree="):
			last = float(a.trim_prefix("duree="))
		elif a.begins_with("depart="):
			from = a.trim_prefix("depart=")
	rng.seed = seed_
	seed(seed_)
	if from != "reprise":
		Jeu.slot = "_singe%d" % seed_
		Jeu.erase()
	Settings.values.quality = 0
	Settings.values.quality_auto = false
	Settings.values.multi = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	get_window().size = Vector2i(1600, 720)
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 120.0)
	await call("e_" + from)
	var t := 0.0
	var days := 0
	var beat := 0.0
	while t < last:
		var t0 := Time.get_ticks_msec()
		var before := _clock
		await one()
		t += _clock - before
		beat += _clock - before
		_watch(_clock - before)
		if stuck > 90.0 and Time.get_ticks_msec() - _free_at > 40000:      # sans image, une île se charge en bien plus d'images
			log_line("BLOQUE mode %d, occupe %s, fenetre %s" % [main.mode, main._busy, main.panel])
			break
		if beat > 60.0:
			beat = 0.0
			days += 1
			main.save()
			var was := JSON.stringify(Jeu.state)
			var box := FileAccess.get_file_as_string(Jeu.path())
			if Jeu.state.started and JSON.parse_string(box) == null:
				log_line("SAUVEGARDE ILLISIBLE")
			if was.length() > 3_000_000:
				log_line("PARTIE ENORME %d" % was.length())
	log_line("SINGE graine %d : %d gestes en %.0f s de jeu, jour %d, niveau %d, %d songes, %d objets poses, partie de %d Ko" % [seed_, acts, t, Clock.day, Jeu.level(), int(Jeu.state.songes), Jeu.monde.poses.size(), JSON.stringify(Jeu.state).length() / 1024])
	var l := _slow.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return _slow[a][1] > _slow[b][1])
	for k: String in l.slice(0, 12):
		print("[lent] %4.0f ms, %d fois : %s" % [_slow[k][1], _slow[k][0], k])
	Jeu.erase()
	get_tree().quit()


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


func e_reprise() -> void:
	## Une partie d'une ancienne version : rien ne doit manquer après « Continuer ».
	var old: Dictionary = JSON.parse_string(JSON.parse_string(FileAccess.get_file_as_string("user://partie.json")).data)
	var b := button(func(x: Bouton) -> bool: return x.text.begins_with("Continuer"))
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


func usable() -> Array:
	return buttons().filter(func(b: Bouton) -> bool: return not JAMAIS.any(func(n: String) -> bool: return b.text.begins_with(n)))


func shot(_n: String) -> void:
	pass                                 # sans carte graphique, aucune image ne vient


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
		var go := usable().filter(func(b: Bouton) -> bool: return b.text.begins_with("Continuer") or b.text.begins_with("Visiter") or b.text.begins_with("C'est moi") or b.text.begins_with("Annuler"))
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
		say("bouton « %s » %s" % [b.text, b.icon.resource_path.get_file() if b.icon else ""])
		await press_node(b)
		await pause(0.15)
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
		if playing() and Clock.running:
			var h := rng.randf_range(0.5, 5.0)
			say("le temps passe : %.1f h" % h)
			var x := Clock.hour + h
			while x >= 24.0:
				x -= 24.0
			if Clock.hour < 5.0 and x >= 5.0 or Clock.hour + h >= 29.0:
				Clock.day += 1
				Clock.new_day.emit()
			Clock.hour = x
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
	if main.inside:
		main.player.go_to(at)
		await pause(1.2)
	else:
		main.player.teleport(p, (at - p).normalized() if at != p else Vector2(0, 1))
		await pause(0.2)
	if main.current == null or not playing():
		return
	var more: Array = main._extras(main.current)
	if more.size() > 0 and rng.randf() < 0.5:
		var k: Array = more[rng.randi() % more.size()]
		say("action %s sur %s" % [k[0], main.current.kind])
		main._on_second(k[0])
	else:
		say("agit sur %s" % main.current.kind)
		main._on_action()
	await pause(0.4)
