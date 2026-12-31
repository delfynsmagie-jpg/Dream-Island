extends "res://tests/parcours.gd"
## Reprend la partie d'une ancienne version dans celle d'aujourd'hui : le niveau reste, rien ne se perd, les deux ports trouvent
## leur place, et l'on peut aller partout à pied. Une partie par lancement :
## godot --headless --path . res://tests/reprise.tscn -- fichier=/chemin/partie.json [place=_commune|_creatif]


func _ready() -> void:
	Porte.web_off = true                 # un essai ne va jamais frapper au vrai serveur
	NeufPanel.muted = true               # ni lire « Quoi de neuf ? » à chaque passage par le titre
	Visiteurs.film = false
	Themes.force = "aucun"               # ni dépendre de la date du jour
	var file := ""
	var place := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fichier="):
			file = a.trim_prefix("fichier=")
		elif a.begins_with("place="):
			place = a.trim_prefix("place=")
	if "partie_c" in file:
		place = "_" + file.get_file().get_slice("_", 1).get_basename()      # le nom du fichier le dit déjà
	var data: String = JSON.parse_string(FileAccess.get_file_as_string(file)).data
	var raw := JSON.stringify({"data": data, "sum": Jeu._sum(data)})      # une partie arrangée pour l'essai est signée ici
	var old: Dictionary = JSON.parse_string(data)
	Jeu.erase()
	Jeu.use_slot(place)
	var f := FileAccess.open(Jeu.path(), FileAccess.WRITE)
	f.store_string(raw)
	f.close()
	Jeu.has_save = Jeu.load_game()       # comme au lancement du jeu
	if place != "":
		Jeu.use_slot("")
		Jeu.fresh("Mika", Avatar.default_look())
		Jeu.save_game()
	Settings.values.quality = 0
	Settings.values.quality_auto = false
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 120.0)
	var b := button(func(x: Bouton) -> bool: return x.text.begins_with("Solo"))
	if b == null:
		note("bouton « Solo » absent", false)
	else:
		if place == "":
			await press_node(b)
		else:
			main.host_from_title(place)
			var friends := func() -> bool: return is_instance_valid(main.panel) and main.panel is AmisPanel
			await wait(friends, 90.0)
			if friends.call():
				main.panel.close()
		note("la partie s'ouvre", await wait(func(): return main.mode in [Main.Mode.JEU, Main.Mode.DIALOGUE] and main.voile.is_open() and not main._busy, 90.0))
		await _look(old)
	print("REPRISE version=%s reussis=%d echecs=%d %s" % [str(old.get("version", "?")), ok, ko, file.left(60)])
	Jeu.erase()
	Jeu.use_slot("")
	Jeu.erase()
	get_tree().quit(1 if ko > 0 else 0)


func note(what: String, cond: bool) -> void:
	if cond:
		ok += 1
	else:
		ko += 1
		print("  ECHEC ", what)


func _look(old: Dictionary) -> void:
	var w: Dictionary = Jeu.state.world
	var ow: Dictionary = old.get("world", {})
	# --- niveau
	if Jeu.creative():
		note("tout reste debloque", Jeu.level() == Jeu.LEVEL_ALL)
	elif int(old.version) < 7:
		var l := 1
		while l < 30 and float(old.get("eclats", 0)) >= Jeu._short(l + 1):
			l += 1
		note("niveau garde : %d puis %d" % [l, Jeu.level()], absi(Jeu.level() - l) <= (1 if int(old.version) == 1 else 0))
	else:
		note("eclats inchanges", int(old.eclats) == int(Jeu.state.eclats))
	note("piecettes : %s puis %s" % [str(old.get("songes", "?")), Jeu.state.songes], int(Jeu.state.songes) >= int(old.get("songes", 0)))
	# --- les deux ports, et rien dessous
	note("deux ports", (w.batiments.has("port") or Jeu.creative()) and w.batiments.has("grand_port") and int(w.get("ports", 0)) == 1)
	# --- l'entrée de la grotte, au pied de la falaise ou au plus près
	var cave: Array = w.batiments.values().filter(func(o: Dictionary) -> bool: return o.b == "grotte")
	note("une entree de grotte (%d)" % cave.size(), cave.size() == 1 or Jeu.creative() and cave.is_empty())
	if not cave.is_empty():
		var far := Vector2(cave[0].x, cave[0].z).distance_to(Vector2(Village.PLACES.grotte[0], Village.PLACES.grotte[1]))
		if far > 0.5:
			print("  grotte a %.1f m de sa place" % far)
	var under := []
	for l: String in ["arbres", "buissons", "rochers", "fleurs", "poses"]:
		for id: String in w[l]:
			var p := Vector2(w[l][id].x, w[l][id].z)
			if Places.ROOM.any(func(q: Rect2) -> bool: return q.has_point(p)):
				under.append("%s %s %s" % [l, w[l][id].get("i", w[l][id].get("t", "")), p.round()])
	# une île qui avait déjà ses deux ports a pu être décorée depuis, tout contre la maison du port : la pose l'a permis
	var had := int(ow.get("ports", 0)) == 1
	note("rien sous les quais %s" % str(under.slice(0, 5)), under.is_empty() or had)
	# --- tout ce qui etait la est encore la : a sa place, ailleurs, ou dans la reserve
	var have := {}
	if ow.get("poses") is Dictionary:
		for id: String in ow.poses:
			var o: Dictionary = ow.poses[id]
			if not o.has("fixe") and not o.has("pret"):      # le mobilier des rues est à la mairie, celui d'un concours est prêté
				have[o.i] = int(have.get(o.i, 0)) + 1
	for id: String in w.poses:
		# avant la 0.4, le mobilier d'origine ne se distinguait pas du reste : il est toujours là, à la même place
		if not w.poses[id].has("fixe") or int(old.version) < 4:
			have[w.poses[id].i] = int(have.get(w.poses[id].i, 0)) - 1
	for i: String in old.get("reserve", {}):
		if not Db.batiments.has(i):                          # un plan de boutique en attente : elle est bâtie depuis
			have[i] = int(have.get(i, 0)) + int(old.reserve[i])
	for i: String in Jeu.state.reserve:
		have[i] = int(have.get(i, 0)) - int(Jeu.state.reserve[i])
	var lost := have.keys().filter(func(i: String) -> bool: return have[i] > 0)
	note("objets perdus : %s" % str(lost.map(func(i: String) -> String: return "%s x%d" % [i, have[i]]).slice(0, 12)), lost.is_empty())
	if ow.get("batiments") is Dictionary:
		var gone: Array = ow.batiments.keys().filter(func(k: String) -> bool: return not w.batiments.has(k))
		note("batiments disparus %s" % str(gone), gone.is_empty())
		for k: String in ow.batiments:
			if w.batiments.has(k) and Vector2(w.batiments[k].x, w.batiments[k].z).distance_to(Vector2(ow.batiments[k].x, ow.batiments[k].z)) > 0.1 and k != "port":
				print("  deplace : %s, de %s a %s" % [k, Vector2(ow.batiments[k].x, ow.batiments[k].z), Vector2(w.batiments[k].x, w.batiments[k].z)])
	# --- 0.25 : deux plaines de plus au nord, et rien n'a glissé
	if int(old.version) >= 4:
		var slid := []
		for l: String in ["arbres", "buissons", "rochers", "fleurs", "ponts"]:
			if ow.get(l) is Dictionary:
				for id: String in ow[l]:
					if w[l].has(id) and Vector2(w[l][id].x, w[l][id].z).distance_to(Vector2(ow[l][id].x, ow[l][id].z)) > 0.02:
						slid.append("%s %s" % [l, id])
		note("rien n'a glisse %s" % str(slid.slice(0, 5)), slid.is_empty())
	var green := 0
	for l: String in ["arbres", "buissons", "rochers"]:
		for id: String in w[l]:
			if absf(w[l][id].x) > 30.0 and w[l][id].z < -17.0:
				green += 1
	note("les plaines du nord sont garnies (%d)" % green, int(w.nord) == 1 and (green >= 12 or Jeu.creative()))
	for k: String in w.batiments:
		if Batiments.on_water(w.batiments[k].b):
			note("%s flotte" % k, main.batiments._floats(w.batiments[k].b, Vector2(w.batiments[k].x, w.batiments[k].z), deg_to_rad(w.batiments[k].r)))
	if Voirie.wanted():
		note("chaque batiment a son allee : %s" % str(Voirie.lonely(main.world.data, w)), Voirie.lonely(main.world.data, w).is_empty() or int(ow.get("plan", 0)) < Village.PLAN)
	var said: Array = Jeu.state.courrier.filter(func(x: Dictionary) -> bool: return x.titre == "Deux plaines de plus")
	note("une lettre annonce les plaines (%d)" % said.size(), said.size() == (1 if old.get("flags", {}).get("rencontre_aubin", false) and not ow.has("nord") else 0))
	# --- on peut aller partout
	if not main.inside:
		var me := main.player.pos2()
		note("le joueur a pied sec (%s, %.2f m)" % [me.round(), main.walk.height(me.x, me.y)], not main.walk.blocked(me, 0.2) and main.walk.height(me.x, me.y) > -0.3)
		for k: String in w.batiments:
			var t := main.batiments.threshold(k)
			var way := main.walk.find_path(me, t)
			note("aller a pied jusqu'a %s" % k, not way.is_empty() and way[-1].distance_to(t) < 0.6)
	# --- la lettre d'Aubin
	var told: Array = Jeu.state.courrier.filter(func(x: Dictionary) -> bool: return String(x.titre).contains("paquebot"))
	note("une lettre annonce le paquebot (%d)" % told.size(), told.size() == (1 if old.get("flags", {}).get("rencontre_aubin", false) and not ow.has("ports") and not Jeu.creative() else 0))
	# --- et l'on enregistre, puis relit
	main.save()
	var l1 := Jeu.level()
	var n1: int = w.poses.size()
	note("relue a l'identique", Jeu.load_game() and Jeu.level() == l1 and Jeu.state.world.poses.size() == n1 and int(Jeu.state.world.ports) == 1 and int(Jeu.state.version) == Jeu.VERSION)
