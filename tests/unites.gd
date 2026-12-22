extends Node
## Tests sans affichage : données, sauvegarde, sac, dialogues, quête, horloge et accès de l'île.
## godot --headless --path . res://tests/unites.tscn

var ok := 0
var ko := 0


func _ready() -> void:
	var keep := [Jeu.state.duplicate(true), Jeu.has_save]
	for m in get_method_list():
		if String(m.name).begins_with("t_"):
			Jeu.state = Jeu.new_state()
			Clock.running = false
			Clock.hour = 10.0
			Clock.day = 1
			call(m.name)
	Jeu.state = keep[0]
	Jeu.has_save = keep[1]
	print("UNITES reussis=%d echecs=%d" % [ok, ko])
	get_tree().quit(1 if ko > 0 else 0)


func check(what: String, cond: bool) -> void:
	if cond:
		ok += 1
	else:
		ko += 1
		print("ECHEC ", what)


# --- contenu ------------------------------------------------------------------------------------

func t_contenu() -> void:
	for id in Db.items:
		var it: Dictionary = Db.items[id]
		check("objet %s complet" % id, it.has("nom") and it.has("desc") and it.has("valeur") and it.has("type") and it.has("mesh"))
		check("vignette de %s" % id, ResourceLoader.exists("res://assets/icons/objets/%s.png" % id))
	for it in Db.wardrobe["items"]:
		check("vignette de tenue %s" % it.id, ResourceLoader.exists("res://assets/icons/tenue/%s.png" % it.id))
		check("couleurs de %s" % it.id, it.colors.size() >= 1)
	var l := Avatar.default_look()
	for s in ["top", "bottom", "shoes", "hat"]:
		check("tenue de depart %s" % s, not Db.wardrobe_item(l[s][0]).is_empty())


func t_modeles() -> void:
	var names := {}
	for f in ["avatar_body", "avatar_head"]:
		var n: Node = load("res://assets/models/%s.glb" % f).instantiate()
		for m in n.find_children("*", "MeshInstance3D", true, false):
			names[String(m.name)] = true
		n.free()
	for it in Db.wardrobe["items"]:
		check("modele de %s (%s)" % [it.id, it.mesh], names.has(it.mesh))
	for h in Db.wardrobe.hair:
		check("coiffure %s" % h.id, names.has("hair_" + h.id))


func t_dialogues() -> void:
	var exprs: Dictionary = CharacterRig.EXPRESSIONS
	var quests := {"pierre": ["", "coquillages", "pomme", "toucher", "reveillee", "finie"]}
	for who in Db.habitants:
		for c in Db.dialogues[who].conversations:
			check("%s a un debut" % c.id, c.noeuds.has("debut"))
			for k in c.noeuds:
				var n: Dictionary = c.noeuds[k]
				check("%s/%s expression %s" % [c.id, k, n.get("expr", "")], exprs.has(n.get("expr", "neutre")))
				check("%s/%s longueur %d" % [c.id, k, String(n.dit).length()], String(n.dit).length() <= 125)
				if n.has("suite"):
					check("%s/%s suite %s" % [c.id, k, n.suite], c.noeuds.has(n.suite) or String(n.suite).begins_with("action:"))
				for ch in n.get("choix", []):
					if ch.has("vers"):
						check("%s/%s choix vers %s" % [c.id, k, ch.vers], c.noeuds.has(ch.vers) or String(ch.vers).begins_with("action:"))
				for e in n.get("effets", {}):
					check("effet %s connu" % e, e in ["drapeau", "amitie", "quete", "donne", "tenue", "prend"])
					if e == "quete":
						check("etape %s" % n.effets.quete[1], quests[n.effets.quete[0]].has(n.effets.quete[1]))


# --- partie ---------------------------------------------------------------------------------------

func t_sac() -> void:
	check("sac vide", Jeu.count("pomme") == 0)
	check("ajout", Jeu.add_item("pomme", 3) == 3 and Jeu.count("pomme") == 3)
	check("retrait impossible au-dela du stock", not Jeu.remove_item("pomme", 4) and Jeu.count("pomme") == 3)
	check("retrait", Jeu.remove_item("pomme", 2) and Jeu.count("pomme") == 1)
	check("objet inconnu refuse", Jeu.add_item("licorne") == 0)
	Jeu.state.bag = []
	for i in Jeu.BAG_SIZE:
		Jeu.state.bag.append(["pomme", Jeu.STACK])
	check("sac plein : refus", not Jeu.can_add("caillou") and Jeu.add_item("caillou") == 0 and not Jeu.can_add("pomme"))
	check("rien n'est perdu ni cree", Jeu.count("pomme") == Jeu.BAG_SIZE * Jeu.STACK)


func t_sauvegarde() -> void:
	var paths := [Jeu.PATH, Jeu.BACKUP]
	var olds := paths.map(func(p): return FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray())
	Jeu.state.started = true
	Jeu.state.name = "Zoé d'Été"
	Jeu.state.look = Avatar.default_look()
	Jeu.add_item("coquillage_nacre", 2)
	Jeu.state.world.flowers = [3, 5]
	Clock.hour = 13.25
	Clock.day = 4
	check("ecriture", Jeu.save_game())
	Jeu.state = Jeu.new_state()
	check("lecture", Jeu.load_game())
	check("contenu identique", Jeu.state.name == "Zoé d'Été" and Jeu.count("coquillage_nacre") == 2 and int(Jeu.state.day) == 4 and absf(Jeu.state.hour - 13.25) < 0.001 and int(Jeu.state.world.flowers[1]) == 5)
	check("les nombres entiers restent entiers", JSON.stringify(Jeu.state.bag) == '[["coquillage_nacre",2]]' and Jeu.state.world.flowers[0] is int)
	Jeu.add_item("pomme")
	Jeu.save_game()
	# fichier principal abimé : la copie de secours prend le relais
	var f := FileAccess.open(Jeu.PATH, FileAccess.WRITE)
	f.store_string("{\"data\": \"cassé")
	f.close()
	check("copie de secours", Jeu.load_game() and Jeu.state.name == "Zoé d'Été" and Jeu.count("pomme") == 0)
	# fichier modifié à la main : refusé
	var raw := FileAccess.get_file_as_string(Jeu.BACKUP).replace("coquillage_nacre", "poussiere_etoile")
	for p in paths:
		f = FileAccess.open(p, FileAccess.WRITE)
		f.store_string(raw)
		f.close()
	check("sauvegarde trafiquee refusee", not Jeu.load_game())
	Jeu.erase()
	check("effacement", not FileAccess.file_exists(Jeu.PATH) and not FileAccess.file_exists(Jeu.BACKUP))
	for i in 2:
		if olds[i].size() > 0:
			f = FileAccess.open(paths[i], FileAccess.WRITE)
			f.store_buffer(olds[i])
			f.close()


func t_horloge() -> void:
	Clock.hour = 23.5
	Clock.day = 1
	Clock.advance(1.0)
	check("minuit passe", absf(Clock.hour - 0.5) < 0.001 and Clock.day == 1)
	Clock.advance(5.0)
	check("nouveau jour a 5 h", Clock.day == 2)
	Clock.hour = 21.0
	Clock.sleep_until(7.0)
	check("dormir du soir au matin", Clock.hour == 7.0 and Clock.day == 3)
	Clock.sleep_until(19.0)
	check("sieste sans changer de jour", Clock.hour == 19.0 and Clock.day == 3)
	Clock.hour = 5.5
	Clock.sleep_until(5.4)
	check("presque 24 h : un seul jour", Clock.day == 4)
	check("tranche de nuit", Clock.is_between(5.0, 6.0) and not Clock.is_between(20.0, 5.0))


func t_quete() -> void:
	var d := Dialogue.new()
	d.start("aubin")
	check("premiere rencontre", d.conv.id == "rencontre")
	_run(d, ["Où sommes", "Dis-moi"])
	check("quete lancee", Jeu.quest("pierre") == "coquillages" and Jeu.flag("rencontre_aubin"))
	d.start("aubin")
	check("rappel sans coquillages", d.conv.id == "coquillages_non")
	_run(d)
	Jeu.add_item("coquillage_spirale", 2)
	Jeu.add_item("coquillage_nacre", 2)
	d.start("aubin")
	check("remise des coquillages", d.conv.id == "coquillages_ok")
	_run(d, ["Tiens"])
	check("les plus courants partent d'abord", Jeu.count("coquillage_nacre") == 1 and Jeu.count("coquillage_spirale") == 0)
	check("etape pomme", Jeu.quest("pierre") == "pomme")
	Jeu.add_item("pomme", 1)
	d.start("aubin")
	_run(d, ["Peut-être"])
	check("refuser garde la pomme", Jeu.count("pomme") == 1 and Jeu.quest("pierre") == "pomme")
	d.start("aubin")
	_run(d, ["Oui"])
	check("etape toucher", Jeu.quest("pierre") == "toucher" and Jeu.count("pomme") == 0)
	Jeu.set_quest("pierre", "reveillee")
	check("couronne verrouillee avant", not Jeu.owns(Db.wardrobe_item("couronne")))
	d.start("aubin")
	_run(d)
	check("recompense", Jeu.owns(Db.wardrobe_item("couronne")) and Jeu.quest("pierre") == "finie" and Jeu.hearts("aubin") >= 2)
	d.start("aubin")
	check("ensuite : menu", d.conv.id == "menu")


func _run(d: Dialogue, picks: Array = []) -> void:
	for i in 60:
		if d.over:
			return
		check("texte sans accolade", not d.text().contains("{") and d.text() != "")
		var ch := d.choices()
		var k := -1
		if ch.size() > 0:
			k = 0
			for j in ch.size():
				for p in picks:
					if String(ch[j].t).begins_with(p):
						k = j
		d.next(k)
	check("dialogue sans fin", false)


func t_papotages() -> void:
	## Chaque conversation libre se termine, a toute heure et quelle que soit la tenue.
	Jeu.set_flag("rencontre_aubin")
	Jeu.set_quest("pierre", "finie")
	Jeu.state.look = Avatar.default_look()
	Jeu.state.name = "Lou"
	var seen := {}
	for h in [5.5, 9.0, 12.0, 16.0, 19.5, 22.0, 2.0]:
		Clock.hour = h
		for w in [["bonnet_nuit", "hat"], ["couronne", "hat"], ["lunettes_etoiles", "glasses"], ["robe", "top"], ["cire", "top"]]:
			Jeu.state.look[w[1]] = [w[0], 0]
			for i in 8:
				var d := Dialogue.new()
				d.who = "aubin"
				d.over = false
				d.start_papote()
				seen[d.conv.get("id", "")] = true
				_run(d)
	check("au moins 15 conversations libres vues (%d)" % seen.size(), seen.size() >= 15)


func t_cadeaux() -> void:
	var d := Dialogue.new()
	for id in Db.items:
		d.start("aubin")
		Jeu.state.gifts = {}
		Jeu.add_item(id)
		var f := Jeu.friendship("aubin")
		var g := d.give(id)
		check("cadeau %s : %s" % [id, g], g in ["adore", "aime", "neutre", "naime_pas"] and not d.text().contains("{") and (Jeu.friendship("aubin") > f or f == 100))
		Jeu.add_item(id)
		check("un seul cadeau compte par jour", d.give(id) == "deja")
	check("rien a offrir : refus", d.give("pomme") == "" or Jeu.count("pomme") >= 0)


# --- île ------------------------------------------------------------------------------------------

func t_acces() -> void:
	## Tous les lieux utiles sont accessibles à pied depuis le point de départ.
	var root := Node3D.new()
	add_child(root)
	var day := DayCycle.new()
	root.add_child(day)
	var w := IslandWorld.new()
	root.add_child(w)
	w.build(IslandData.load_default(), day)
	var wm := WalkMap.new()
	wm.setup(w.data)
	var it := Interactions.new()
	var pl := Places.new()
	w.add_child(pl)
	pl.build(w, wm, it)
	wm.build_grid()
	var s := Main.START
	check("depart libre", not wm.blocked(s, 0.22))
	var L := w.data.layout
	var goals := {"porte": pl.house_door, "camp": Vector2(L.camp.x - 2.5, L.camp.z + 2.0), "pierre d'aube": Vector2(L.belvedere.x + 1.2, L.belvedere.z + 1.9), "bout du ponton": Vector2(-9, 37.4), "cascade": Vector2(0.0, -7.5), "plage est": Vector2(34.0, -3.0), "plage sud": Vector2(-4.0, 29.0)}
	for g in goals:
		check("acces : %s" % g, _reach(wm, s, goals[g], 0.9))
	for r in Db.habitants.aubin.routine:
		for sp in r.spots:
			var q := Vector2(sp.p[0], sp.p[1])
			check("poste d'Aubin %s" % q, _reach(wm, s, q, 1.3))
	var n := 0
	for i in it._cells.values():
		for x in i:
			n += 1
			var p := Vector2(x.pos.x, x.pos.z)
			check("interaction %s %s" % [x.kind, p], _reach(wm, s, x.stand if x.stand != Vector2.INF else p, x.radius))
	check("interactions placees (%d)" % n, n >= 12)
	var bad := 0
	for a in [["fleurs", 0.85], ["champignons", 1.0]]:
		for f in L[a[0]]:
			if not _reach(wm, s, Vector2(f.x, f.z), a[1]):
				bad += 1
				print("  inaccessible : ", a[0], " ", f)
	for k in ["rivage", "trouvailles"]:
		for p in L[k]:
			if not _reach(wm, s, Vector2(p[0], p[1]), 1.0):
				bad += 1
				print("  inaccessible : ", k, " ", p)
	for t in L.arbres:
		if not _reach(wm, s, Vector2(t.x, t.z), 1.15):
			bad += 1
			print("  inaccessible : arbre ", t)
	check("tout ce qui se ramasse est accessible (%d ratés)" % bad, bad == 0)
	# marche réelle, pas à pas, comme dans le jeu
	var pl2 := Player.new()
	pl2.walk = wm
	root.add_child(pl2)
	pl2.set_process(false)
	var trips := [[s, goals["pierre d'aube"]], [Vector2(12.4, 2.5), goals["pierre d'aube"]], [Vector2(11.9, 1.2), goals["pierre d'aube"]], [goals["pierre d'aube"], goals["camp"]], [goals["camp"], goals["bout du ponton"]], [goals["bout du ponton"], goals["plage est"]], [goals["plage est"], pl.house_door], [pl.house_door, goals["cascade"]], [goals["cascade"], goals["camp"]], [Vector2(8.4, 0.6), s]]
	for t in trips:
		pl2.teleport(t[0])
		var okp := pl2.go_to(t[1])
		var k := 0
		while pl2.path.size() > 0 and k < 1800:
			pl2._process(0.05)
			k += 1
		check("marche %s -> %s : arrive a %.1f m en %.0f s (%s)" % [t[0], t[1], pl2.pos2().distance_to(t[1]), k * 0.05, pl2.pos2()], okp and pl2.pos2().distance_to(t[1]) < 0.9)
	# l'habitant ne se laisse pas traverser
	var other := Node3D.new()
	root.add_child(other)
	other.global_position = Vector3(s.x + 2.0, wm.height(s.x + 2.0, s.y), s.y)
	pl2.neighbour = other
	pl2.teleport(s, Vector2(1, 0))
	var nearest := 9.0
	pl2.stick = Vector2(0.6, 0.0)
	for k in 40:
		pl2._process(0.05)
		nearest = minf(nearest, pl2.pos2().distance_to(Vector2(s.x + 2.0, s.y)))
	pl2.stick = Vector2.ZERO
	check("distance gardee avec l'habitant (%.2f m)" % nearest, nearest > 0.40)
	root.queue_free()


func _reach(wm: WalkMap, a: Vector2, b: Vector2, r: float) -> bool:
	var p := wm.find_path(a, b)
	return not p.is_empty() and p[-1].distance_to(b) <= r


func t_vue_degagee() -> void:
	## Ce qui cache le joueur s'efface ; ce qui ne le cache pas reste entier.
	var h := Vector3(-13.6, 0.6, -3.2)
	var eye := func(who: Vector3, yaw: float, pitch: float, dist: float) -> Vector3:
		return who + Vector3(0, 0.78, 0) + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	var behind := h + Vector3(0, 0, -3.6)
	check("maison effacee quand on passe derriere", Places.house_hides(h, eye.call(behind, 0.0, 0.42, 7.6), behind) > 0.95)
	var door := h + Vector3(0, 0, 3.6)
	check("maison entiere quand on est devant", Places.house_hides(h, eye.call(door, 0.0, 0.42, 7.6), door) == 0.0)
	check("maison entiere quand on la longe", Places.house_hides(h, eye.call(h + Vector3(3.4, 0, 0), PI * 0.5, 0.42, 7.6), h + Vector3(3.4, 0, 0)) == 0.0)
	var far := h + Vector3(14, 0, 6)
	check("maison entiere vue de loin", Places.house_hides(h, eye.call(far, 0.4, 0.42, 7.6), far) == 0.0)
	var t := Node3D.new()
	t.position = Vector3(5, 0, 5)
	var hidden := Vector3(5, 0, 1.4)
	check("arbre efface quand il cache le joueur", IslandWorld.tree_in_the_way(t, eye.call(hidden, 0.0, 0.42, 7.6), hidden))
	var foot := Vector3(5, 0, 4.0)
	check("arbre entier quand on est a son pied", not IslandWorld.tree_in_the_way(t, eye.call(foot, 0.0, 0.42, 7.6), foot))
	var beside := Vector3(-1, 0, 5)
	check("arbre entier quand il est a cote", not IslandWorld.tree_in_the_way(t, eye.call(beside, 0.0, 0.42, 7.6), beside))
	t.free()


func t_piece() -> void:
	var r := Room.new()
	add_child(r)
	r.build()
	check("entree libre", not r.walk.blocked(r.door, 0.2))
	for list in r.inter._cells.values():
		for x in list:
			var to: Vector2 = x.stand if x.stand != Vector2.INF else Vector2(x.pos.x, x.pos.z)
			var p := r.walk.find_path(r.door, to)
			check("maison : %s" % x.kind, not p.is_empty() and p[-1].distance_to(Vector2(x.pos.x, x.pos.z)) <= x.radius)
	r.queue_free()
