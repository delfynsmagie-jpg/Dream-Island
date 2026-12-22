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
	check("sac plein : le surplus va dans la reserve", not Jeu.can_add("caillou") and Jeu.add_item("caillou", 2) == 2 and Jeu.count("caillou") == 0 and Jeu.stored("caillou") == 2)
	check("rien n'est perdu ni cree", Jeu.count("pomme") == Jeu.BAG_SIZE * Jeu.STACK and Jeu.total("caillou") == 2)
	Jeu.state.bag = [["branche", 3]]
	Jeu.state.reserve = {"branche": 4, "caillou": 1}
	check("total sac et reserve", Jeu.total("branche") == 7 and Jeu.has_all({"branche": 7, "caillou": 1}) and not Jeu.has_all({"branche": 8}))
	check("consommer : sac puis reserve", Jeu.use("branche", 5) and Jeu.count("branche") == 0 and Jeu.stored("branche") == 2)
	check("consommer trop : refus sans rien prendre", not Jeu.use_all({"branche": 1, "caillou": 2}) and Jeu.stored("branche") == 2)
	Jeu.add_item("chaise_rustique", 2)
	check("un meuble va a la reserve", Jeu.stored("chaise_rustique") == 2 and Jeu.count("chaise_rustique") == 0)
	Jeu.state.bag = [["pomme", 5]]
	check("ranger puis reprendre", Jeu.store("pomme", 3) and Jeu.count("pomme") == 2 and Jeu.unstore("pomme", 9) == 3 and Jeu.count("pomme") == 5 and Jeu.stored("pomme") == 0)
	Jeu.add_item("hache")
	check("un outil ne prend pas de place", Jeu.has_tool("hache") and Jeu.count("hache") == 0)
	Jeu.state.reserve = {"poisson_test": 1}
	check("objet disparu des donnees : ignore", Jeu.total("@fruit") >= 5)


func t_niveaux() -> void:
	check("niveau 1 au depart", Jeu.level() == 1 and Jeu.threshold(1) == 0)
	var last := -1
	for l in range(1, Jeu.LEVEL_MAX + 1):
		check("seuil du niveau %d" % l, Jeu.threshold(l) > last)
		last = Jeu.threshold(l)
	var ups := []
	var f := func(l: int) -> void: ups.append(l)
	Jeu.level_up.connect(f)
	Jeu.gain(Jeu.threshold(4))
	Jeu.level_up.disconnect(f)
	check("chaque niveau est annonce", ups == [2, 3, 4] and Jeu.level() == 4)
	Jeu.gain(999999)
	check("niveau maximum", Jeu.level() == Jeu.LEVEL_MAX)
	check("trente niveaux decrits", Db.niveaux.size() == Jeu.LEVEL_MAX)
	check("songes", Jeu.spend(1) == false)
	Jeu.earn(50)
	check("depense", Jeu.spend(30) and int(Jeu.state.songes) == 20 and not Jeu.spend(21))


func t_donnees() -> void:
	## Recettes, bâtiments, plans et papiers peints : tout ce qui est cité existe.
	check("palette assez grande (%d)" % Poses.palette_size(), Poses.palette_size() <= 224)
	for id in Db.recettes:
		check("recette %s : objet connu" % id, Db.items.has(id))
		for m in Db.recettes[id].mat:
			check("recette %s : matiere %s" % [id, m], Db.items.has(m) or m.begins_with("@"))
	for id in Db.items:
		var it: Dictionary = Db.items[id]
		check("modele de %s" % id, Modeles.item(id) != null)
		if it.type == "meuble":
			check("fiche de %s" % id, it.taille.size() == 2 and it.h > 0 and it.lieu in ["dehors", "dedans", "partout", "mur"] and int(it.niv) >= 1)
	for b in Db.batiments:
		check("points de %s" % b, Db.points.has(b) and Db.points[b]["var"].size() >= 3)
		for m in Db.batiments[b].mat:
			check("%s : matiere %s" % [b, m], Db.items.has(m))
	for k in Db.interieurs:
		var p: Dictionary = Db.interieurs[k]
		check("plan %s : batiment connu" % k, Db.batiments.has(k))
		for m in p.meubles:
			check("plan %s : %s" % [k, m[0]], Db.items.has(m[0]))
		for m in p.props:
			check("plan %s : %s" % [k, m[0]], Db.props.objets.has(m[0]) and Modeles.mesh("props", m[0]) != null)
	for f in Db.fleurs:
		for x in Db.fleurs[f].croise:
			check("croisement %s %s" % [f, x], x.max() < Db.fleurs[f].couleurs.size())


func t_sauvegarde() -> void:
	var paths := [Jeu.PATH, Jeu.BACKUP]
	var olds := paths.map(func(p): return FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray())
	Jeu.state.started = true
	Jeu.state.name = "Zoé d'Été"
	Jeu.state.look = Avatar.default_look()
	Jeu.add_item("coquillage_nacre", 2)
	Jeu.state.world.pris.rivage = [3, 5]
	Jeu.state.world.arbres.erase("a3")
	Clock.hour = 13.25
	Clock.day = 4
	check("ecriture", Jeu.save_game())
	Jeu.state = Jeu.new_state()
	check("lecture", Jeu.load_game())
	check("contenu identique", Jeu.state.name == "Zoé d'Été" and Jeu.count("coquillage_nacre") == 2 and int(Jeu.state.day) == 4 and absf(Jeu.state.hour - 13.25) < 0.001 and int(Jeu.state.world.pris.rivage[1]) == 5)
	check("un arbre retire ne repousse pas au chargement", not Jeu.state.world.arbres.has("a3") and Jeu.state.world.arbres.has("a4"))
	check("les nombres entiers restent entiers", JSON.stringify(Jeu.state.bag) == '[["coquillage_nacre",2]]' and Jeu.state.world.pris.rivage[0] is int)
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


func t_conversion() -> void:
	## Une partie du prototype (version 1) est reprise sans rien perdre.
	var old := {"version": 1, "started": true, "name": "Ana", "inside": true, "day": 5.0, "hour": 14.5, "bag": [["pomme", 4.0]], "friends": {"aubin": 60.0}, "flags": {"rencontre_aubin": true},
		"quests": {"pierre": "finie"}, "outfits": ["couronne"], "look": Avatar.default_look(), "stats": {"picked": 40.0}, "world": {"flowers": [2.0], "shore": [1.0], "drops": [], "mushrooms": [], "fruits": {"7": 1.0}, "seed": 77.0}}
	var d := Jeu._migrate(old)
	check("conversion : version", int(d.version) == Jeu.VERSION)
	check("conversion : joueur", d.name == "Ana" and d.bag == [["pomme", 4]] and int(d.friends.aubin) == 60 and d.outfits == ["couronne"])
	check("conversion : ile", int(d.world.graine) == 77 and d.world.pris.fleurs.has("f2") and d.world.pris.rivage == [1] and d.world.pris.fruits.has("a7"))
	check("conversion : maison", d.inside == "maison:salon" and d.world.batiments.has("maison") and d.world.maison.pieces.salon.poses.size() == Monde.CHAMBRE.size())
	check("conversion : recompense", int(d.songes) == 180 and int(d.eclats) == 80)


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
		if not Db.giftable(id):
			check("%s ne s'offre pas" % id, d.give(id) == "")
			continue
		d.start("aubin")
		Jeu.state.gifts = {}
		Jeu.add_item(id)
		var f := Jeu.friendship("aubin")
		var g := d.give(id)
		check("cadeau %s : %s" % [id, g], g in ["adore", "aime", "neutre", "naime_pas"] and not d.text().contains("{") and (Jeu.friendship("aubin") > f or f == 100))
		Jeu.add_item(id)
		check("un seul cadeau compte par jour", d.give(id) == "deja")
	Jeu.state.bag = []
	Jeu.state.reserve = {}
	check("rien a offrir : refus", d.give("pomme") == "")


# --- île ------------------------------------------------------------------------------------------

func t_acces() -> void:
	## Tous les lieux utiles sont accessibles à pied depuis le point de départ.
	var W := _world()
	var root: Node3D = W.root
	var w: IslandWorld = W.world
	var wm: WalkMap = W.walk
	var it: Interactions = W.inter
	var bat: Batiments = W.batiments
	wm.build_grid()
	var s := Main.START
	check("depart libre", not wm.blocked(s, 0.22))
	var L := w.data.layout
	var goals := {"porte": bat.door, "camp": Vector2(L.camp.x - 2.5, L.camp.z + 2.0), "pierre d'aube": Vector2(L.belvedere.x + 1.2, L.belvedere.z + 1.9), "bout du ponton": Vector2(-9, 37.4), "cascade": Vector2(0.0, -7.5), "plage est": Vector2(34.0, -3.0), "plage sud": Vector2(-4.0, 29.0)}
	for g in goals:
		check("acces : %s" % g, _reach(wm, s, goals[g], 0.9))
	for r in Db.habitants.aubin.routine:
		for sp in r.spots:
			var q := Vector2(sp.p[0], sp.p[1])
			check("poste d'Aubin %s" % q, _reach(wm, s, q, 1.3))
	var n := 0
	var wild := 0
	var far := 0
	for i in it._cells.values():
		for x in i:
			if x.kind == "rocher" and w.data.height(x.pos.x, x.pos.z) < 0.05:
				continue               # rochers au bord de l'eau : décor
			n += 1
			var p := Vector2(x.pos.x, x.pos.z)
			var ok_ := _reach(wm, s, x.stand if x.stand != Vector2.INF else p, x.radius)
			if x.kind in ["buisson", "rocher"]:
				wild += 1
				far += 0 if ok_ else 1
			else:
				check("interaction %s %s" % [x.kind, p], ok_)
	check("buissons et rochers a portee (%d sur %d)" % [wild - far, wild], far * 10 <= wild)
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
	var trips := [[s, goals["pierre d'aube"]], [Vector2(12.4, 2.5), goals["pierre d'aube"]], [Vector2(11.9, 1.2), goals["pierre d'aube"]], [goals["pierre d'aube"], goals["camp"]], [goals["camp"], goals["bout du ponton"]], [goals["bout du ponton"], goals["plage est"]], [goals["plage est"], bat.door], [bat.door, goals["cascade"]], [goals["cascade"], goals["camp"]], [Vector2(8.4, 0.6), s]]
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


func _world() -> Dictionary:
	## Monte l'île complète, sans affichage ni interface.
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
	var li := Lumieres.new()
	w.add_child(li)
	var te := Terrain.new()
	w.add_child(te)
	te.setup(w, wm, li)
	var pl := Places.new()
	w.add_child(pl)
	pl.build(w, wm, it, li)
	var na := Nature.new()
	w.add_child(na)
	na.build(w, wm, it)
	var ba := Batiments.new()
	w.add_child(ba)
	ba.setup(w, wm, it, li)
	var po := Poses.new()
	w.add_child(po)
	po.setup(wm, it, li)
	te.load_world()
	na.load_world()
	ba.load_world()
	po.load_store(Jeu.monde.poses)
	po.reserved = ba.reserved() + pl.keep_clear()
	return {"root": root, "world": w, "walk": wm, "inter": it, "lights": li, "terrain": te, "places": pl, "nature": na, "batiments": ba, "poses": po}


func _reach(wm: WalkMap, a: Vector2, b: Vector2, r: float) -> bool:
	var p := wm.find_path(a, b)
	return not p.is_empty() and p[-1].distance_to(b) <= r


func t_vue_degagee() -> void:
	## Ce qui cache le joueur s'efface ; ce qui ne le cache pas reste entier.
	var h := Vector3(-13.6, 0.6, -3.2)
	var eye := func(who: Vector3, yaw: float, pitch: float, dist: float) -> Vector3:
		return who + Vector3(0, 0.78, 0) + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	var behind := h + Vector3(0, 0, -3.6)
	check("maison effacee quand on passe derriere", Batiments.hides(h, Vector3(3.0, 3.6, 2.8), eye.call(behind, 0.0, 0.42, 7.6), behind) > 0.95)
	var door := h + Vector3(0, 0, 3.6)
	check("maison entiere quand on est devant", Batiments.hides(h, Vector3(3.0, 3.6, 2.8), eye.call(door, 0.0, 0.42, 7.6), door) == 0.0)
	check("maison entiere quand on la longe", Batiments.hides(h, Vector3(3.0, 3.6, 2.8), eye.call(h + Vector3(3.4, 0, 0), PI * 0.5, 0.42, 7.6), h + Vector3(3.4, 0, 0)) == 0.0)
	var far := h + Vector3(14, 0, 6)
	check("maison entiere vue de loin", Batiments.hides(h, Vector3(3.0, 3.6, 2.8), eye.call(far, 0.4, 0.42, 7.6), far) == 0.0)
	var t := Node3D.new()
	t.position = Vector3(5, 0, 5)
	var hidden := Vector3(5, 0, 1.4)
	check("arbre efface quand il cache le joueur", IslandWorld.tree_in_the_way(t, eye.call(hidden, 0.0, 0.42, 7.6), hidden))
	var foot := Vector3(5, 0, 4.0)
	check("arbre entier quand on est a son pied", not IslandWorld.tree_in_the_way(t, eye.call(foot, 0.0, 0.42, 7.6), foot))
	var beside := Vector3(-1, 0, 5)
	check("arbre entier quand il est a cote", not IslandWorld.tree_in_the_way(t, eye.call(beside, 0.0, 0.42, 7.6), beside))
	t.free()


func t_pieces() -> void:
	## Chaque pièce de la maison et chaque lieu public : on y circule et tout est à portée.
	Jeu.state.world.maison.niveau = 8
	for k in Plans.PIECES:
		Plans.open_piece(k)
	var lieux := []
	for k in Plans.PIECES:
		lieux.append("maison:" + k)
	lieux.append_array(Db.interieurs.keys())
	var who := Node3D.new()
	add_child(who)
	for l in lieux:
		var r := Interieur.new()
		add_child(r)
		r.build(l, who)
		check("%s : entree libre" % l, not r.walk.blocked(r.door, 0.2))
		for list in r.inter._cells.values():
			for x in list:
				if x.kind == "lampe":
					continue
				var to: Vector2 = x.stand if x.stand != Vector2.INF else Vector2(x.pos.x, x.pos.z)
				var p := r.walk.find_path(r.door, to)
				check("%s : %s %s" % [l, x.kind, (x.pos - Interieur.ORIGIN).snapped(Vector3.ONE * 0.1)], not p.is_empty() and p[-1].distance_to(Vector2(x.pos.x, x.pos.z)) <= x.radius)
		if r.plan.has("tenancier"):
			var t: Array = r.plan.tenancier
			check("%s : place du tenancier" % l, l in ["bibliotheque"] or not r.walk.blocked(Vector2(t[0], t[1]) + r.walk.origin, 0.16))
		if not r.editable:
			for id in r.poses.store:
				var o: Dictionary = r.poses.store[id]
				if Db.items[o.i].lieu != "dehors" and not Db.items[o.i].get("petit", false):
					check("%s : %s est bien dans la piece" % [l, o.i], r.contains(Vector2(o.x, o.z)))
		r.free()
	who.queue_free()


func t_poses() -> void:
	## Règles de pose, dehors et dans une pièce.
	var W := _world()
	var po: Poses = W.poses
	var wm: WalkMap = W.walk
	var s := Main.START
	check("mobilier de depart en place", po.store.size() == Monde.MOBILIER.size())
	check("pose simple", po.check("chaise_rustique", s.x, s.y, 0.0) == "")
	var id := po.add({"i": "chaise_rustique", "x": s.x, "z": s.y, "r": 0.0})
	check("obstacle cree", wm.blocked(s, 0.2))
	check("pas deux objets au meme endroit", po.check("table_rustique", s.x + 0.3, s.y, 45.0) != "")
	check("un objet ne se gene pas lui-meme", po.check("chaise_rustique", s.x + 0.1, s.y, 45.0, id) == "")
	check("siege utilisable", po._acts[id].size() == 1 and po._acts[id][0].kind == "assise")
	check("pas dans l'eau", po.check("chaise_rustique", 8.4, 6.0, 0.0) != "" and po.check("chaise_rustique", 60.0, 0.0, 0.0) != "")
	check("pas sur un arbre", po.check("fontaine", Jeu.state.world.arbres.a0.x, Jeu.state.world.arbres.a0.z, 0.0) != "")
	var d: Vector2 = W.batiments.door
	check("pas devant la porte", po.check("caisse", d.x, d.y, 0.0) != "")
	check("meuble d'interieur refuse dehors", po.check("lit_rustique", s.x + 3.0, s.y, 0.0) != "")
	po.remove(id)
	check("retrait complet", not po.store.has(id) and not wm.blocked(s, 0.2) and po._acts.is_empty() == false)
	var t := po.add({"i": "table_rustique", "x": s.x, "z": s.y, "r": 30.0})
	var sup := po.support_at("bougies", s + Vector2(0.1, 0.05))
	check("petit objet sur la table", sup.size() == 2 and sup[0] == t and absf(sup[1] - Db.items.table_rustique.surface) < 0.001)
	check("grand objet : pas sur la table", po.support_at("canape_rustique", s).is_empty())
	check("bougies acceptees sur la table", po.check("bougies", s.x + 0.1, s.y + 0.05, 0.0, "", sup[1]) == "")
	var b := po.add({"i": "bougies", "x": s.x + 0.1, "z": s.y + 0.05, "r": 0.0, "h": sup[1], "s": t})
	check("la table porte un passager", po.passengers(t) == [b])
	check("lumiere inscrite", W.lights.has("p" + b))
	po.set_lamp(b, false)
	check("lumiere eteinte", not W.lights.has("p" + b) and po.store[b].off)
	# lots : retirer au milieu ne casse pas les autres
	var ids := []
	for k in 9:
		ids.append(po.add({"i": "cloture_blanche", "x": 20.0 + k, "z": 14.0, "r": 0.0}))
	po.remove(ids[3])
	po.remove(ids[0])
	var ok_ := true
	for k in [1, 2, 4, 5, 6, 7, 8]:
		var e: Lots.Exemplaire = po._e[ids[k]]
		ok_ = ok_ and e.lot.list[e.at] == e and absf(e.tr.origin.x - (20.0 + k)) < 0.01
	check("lots coherents apres retrait", ok_)
	W.root.queue_free()


func t_terrain() -> void:
	## Chemins, relief et ponts : modifiables, limités, réversibles.
	var W := _world()
	var te: Terrain = W.terrain
	var D: IslandData = W.world.data
	var s := Main.START
	var z0 := D.zone(s.x, s.y)
	var old := te.paint(s, 1, 0.95)
	check("chemin peint (%d points)" % old.size(), old.size() > 8 and D.zone(s.x, s.y) == IslandData.Zone.CHEMIN and te.style_at(s) == 1)
	te.paint(s, -1, 1.6)
	check("chemin efface", D.zone(s.x, s.y) == z0 and te.style_at(s) == -1)
	var road := Vector2(-3.01, 1.79)
	check("chemin d'origine", D.zone(road.x, road.y) == IslandData.Zone.CHEMIN)
	te.paint(road, -1, 0.95)
	check("chemin d'origine cache", D.zone(road.x, road.y) == IslandData.Zone.HERBE and te.style_at(road) == Terrain.ERASER)
	check("on ne peint pas l'eau", te.paint(Vector2(8.4, 6.0), 1, 0.5).is_empty())
	var h0 := D.height(s.x, s.y)
	var before := {}
	for i in range(-8, 9):
		for j in range(-8, 9):
			before[Vector2i(i, j)] = D.slope(s.x + i * 0.5, s.y + j * 0.5)
	var all := {}
	for k in 60:
		for q in te.brush(s, "lever", 2.5, 0.1):
			all[q] = true
	check("colline (%.2f m)" % (D.height(s.x, s.y) - h0), D.height(s.x, s.y) - h0 > 0.8 and D.height(s.x, s.y) - h0 <= Terrain.MAX_UP + 0.01)
	var steep := 0.0
	for i in range(-8, 9):
		for j in range(-8, 9):
			var q := Vector2(s.x + i * 0.5, s.y + j * 0.5)
			var now := D.slope(q.x, q.y)
			if now > before[Vector2i(i, j)] + 0.02:
				steep = maxf(steep, now)
	check("pente praticable (%.2f)" % steep, steep < IslandData.MAX_SLOPE)
	check("tuiles creees", te.tile_count() >= 4)
	for q in all:
		te.set_height(q, 0)
	te.refresh_keys(all.keys())
	check("relief remis a zero", absf(D.height(s.x, s.y) - h0) < 0.001 and Jeu.state.world.relief.is_empty())
	for k in 60:
		te.brush(Vector2(-4.0, 27.0), "creuser", 2.5, 0.1)
	check("on ne creuse pas jusqu'a la mer", D.height(-4.0, 27.0) >= Terrain.FLOOR - 0.01 or D.height(-4.0, 27.0) >= 0.3)
	check("pont refuse sur l'herbe", te.find_crossing(s, 0.0).has("non"))
	var found := {}
	for z in range(3, 26):
		for x in range(-6, 12):
			for r in [0.0, 45.0, 90.0, 135.0]:
				var f := te.find_crossing(Vector2(x, z), r)
				if not f.has("non") and found.is_empty():
					found = f
	check("un pont est possible quelque part", not found.is_empty())
	if not found.is_empty():
		found["s"] = "pont_bois"
		Jeu.state.world.ponts["t1"] = found
		te.put_bridge("t1")
		var wm: WalkMap = W.walk
		wm.build_grid()
		var c := Vector2(found.x, found.z)
		var dir := Vector2(cos(deg_to_rad(found.r)), -sin(deg_to_rad(found.r)))
		var a := c - dir * (float(found.l) * 0.5 + 0.5)
		var b := c + dir * (float(found.l) * 0.5 + 0.5)
		var path := wm.find_path(a, b)
		var length := 0.0
		for k in range(1, path.size()):
			length += path[k].distance_to(path[k - 1])
		check("le pont se traverse (%.1f m pour %.1f)" % [length, a.distance_to(b)], not path.is_empty() and length < a.distance_to(b) * 1.7)
		te.remove_bridge("t1")
		check("pont retire", te.bridges.is_empty() and Jeu.state.world.ponts.is_empty())
	W.root.queue_free()


func t_lumieres() -> void:
	var l := Lumieres.new()
	add_child(l)
	var who := Node3D.new()
	add_child(who)
	l.viewer = who
	l.count = 4
	for k in 40:
		l.put("k%d" % k, Vector3(k, 1, 0), Color.WHITE, 1.0, 5.0)
	l.night = 1.0
	for k in 30:
		l._process(0.1)
	check("quatre lumieres au plus (%d)" % l.lit(), l.lit() == 4)
	l.night = 0.0
	for k in 30:
		l._process(0.1)
	check("eteintes en plein jour", l.lit() == 0)
	l.put("feu", Vector3.ZERO, Color.ORANGE, 1.0, 5.0, 0.9, true)
	for k in 30:
		l._process(0.1)
	check("un feu eclaire aussi le jour", l.lit() == 1)
	l.queue_free()
	who.queue_free()
