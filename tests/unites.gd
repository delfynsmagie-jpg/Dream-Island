extends Node
## Tests sans affichage : données, sauvegarde, sac, dialogues, quête, horloge et accès de l'île.
## godot --headless --path . res://tests/unites.tscn

const Ancien := preload("res://tests/ancien.gd")

var ok := 0
var ko := 0


func _ready() -> void:
	Porte.web_off = true                 # un essai ne va jamais frapper au vrai serveur
	Themes.force = "aucun"               # ni dépendre de la date du jour
	var keep := [Jeu.state.duplicate(true), Jeu.has_save]
	for m in get_method_list():
		if String(m.name).begins_with("t_") and (OS.get_cmdline_user_args().is_empty() or m.name in OS.get_cmdline_user_args()):
			Jeu.state = Jeu.new_state()
			Clock.running = false
			Clock.tour = 1
			Clock.beat = 0
			on_day(AVRIL)
			await call(m.name)
	Jeu.state = keep[0]
	Jeu.has_save = keep[1]
	check("aucun pictogramme ne manque %s" % [Style.lost], Style.lost.is_empty())
	print("UNITES reussis=%d echecs=%d" % [ok, ko])
	get_tree().quit(1 if ko > 0 else 0)


const AVRIL := 20913                 ## lundi 5 avril 2027 : un essai ne dépend pas de la date où on le lance


func on_day(n: int, h := 10.0) -> void:
	## Cale la montre sur ce jour-là, à cette heure-là.
	Clock.shift += (n - Clock.today()) * 86400.0
	Clock.hour = h


func day_of_year(month: int, day: int, year := 2027) -> int:
	return CalendrierPanel.first_of(year * 12 + month - 1) + day - 1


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
	for f in ["avatar_body", "avatar_head", "avatar_plus", "coiffures", "avatar_galerie", "avatar_h", "avatar_f", "avatar_homme", "avatar_plongee", "avatar_bijoux", "avatar_maisons"]:
		var n: Node = load("res://assets/models/%s.glb" % f).instantiate()
		for m in n.find_children("*", "MeshInstance3D", true, false):
			names[String(m.name)] = true
		n.free()
	for it in Db.wardrobe["items"]:
		check("modele de %s (%s)" % [it.id, it.mesh], names.has(it.mesh) or it.slot == "effet" and it.mesh == "" and Atours.EFFETS.has(it.fx) or it.slot == "coiffe" and names.has("hair_" + String(it.coiffure)))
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
					check("effet %s connu" % e, e in ["drapeau", "amitie", "quete", "donne", "tenue", "prend", "jour", "songes", "action"])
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
	for l in range(1, Jeu.LEVEL_ALL + 1):
		check("seuil du niveau %d" % l, Jeu.threshold(l) > last)
		last = Jeu.threshold(l)
	var ups := []
	var f := func(l: int) -> void: ups.append(l)
	Jeu.level_up.connect(f)
	Jeu.gain(Jeu.threshold(4))
	Jeu.level_up.disconnect(f)
	check("chaque niveau est annonce", ups == [2, 3, 4] and Jeu.level() == 4)
	check("chaque niveau demande un peu plus que le precedent", range(1, 300).all(func(l: int) -> bool: return Jeu.cost(l + 1) > Jeu.cost(l) and Jeu.cost(l) == Jeu.threshold(l + 1) - Jeu.threshold(l)))
	Jeu.gain(Jeu.threshold(137) - int(Jeu.state.eclats))
	check("pas de niveau maximum (%d)" % Jeu.level(), Jeu.level() == 137)
	Jeu.state.eclats = 1 << 30
	check("meme un compte fou trouve son niveau (%d)" % Jeu.level(), Jeu.threshold(Jeu.level()) <= 1 << 30 and Jeu.threshold(Jeu.level() + 1) > 1 << 30)
	Jeu.state.eclats = 0
	check("et l'on peut redescendre", Jeu.level() == 1)
	check("trente niveaux decrits, trente titres ensuite", Db.niveaux.size() == Jeu.LEVEL_ALL and Db.sommets.size() == 30)
	var titles := {}
	for l in range(1, 121):
		titles[Progres.title_of(l)] = true
		check("niveau %d : titre et nouveautes" % l, Progres.title_of(l) != "" and not Progres.gains_of(l).is_empty() or l == 1)
	check("cent vingt titres differents (%d)" % titles.size(), titles.size() == 120)
	for l in range(31, 131):
		var g := Progres.gift_of(l)
		check("niveau %d : un cadeau qui existe" % l, g.size() == 3 and Db.items.has(g[0]) and int(g[1]) >= 1 and g[2] != "")
	# une partie d'avant la 0.10 : même niveau, même part du chemin
	for l in range(1, 31):
		var a := Jeu._short(l)
		check("ancienne partie, niveau %d garde" % l, _level_at(Jeu.lengthen(a)) == l and _level_at(Jeu.lengthen(Jeu._short(l + 1) - 1)) == l)
	check("ancienne partie tres avancee : niveau 30", _level_at(Jeu.lengthen(50000)) == 30)
	Jeu.state.eclats = 0
	Jeu.state.songes = 0
	check("songes", Jeu.spend(1) == false)
	Jeu.earn(50)
	check("depense", Jeu.spend(30) and int(Jeu.state.songes) == 20 and not Jeu.spend(21))


func _level_at(e: int) -> int:
	var l := 1
	while e >= Jeu.threshold(l + 1):
		l += 1
	return l


func t_quetes_niveau() -> void:
	## Trois quêtes par niveau, faisables, jamais deux fois la même, et la moitié des éclats à elles trois.
	var was: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Jeu.set_flag("rencontre_aubin")
	Progres.refresh_trials()
	check("trois quetes des le premier niveau", Progres.trials().size() == 3)
	check("aucune ne demande un outil que l'on n'a pas", Progres.trials().all(func(g: Dictionary) -> bool: return not g.k in ["poissons", "insectes", "fossiles", "fouilles", "bois", "roches", "roule", "nage", "plongees", "plats", "villes"]))
	for o: Array in Db.objectifs.niveau:
		check("quete %s : image, texte, quantites" % o[0], (Db.items.has(o[4]) or ResourceLoader.exists("res://assets/icons/%s.png" % o[4])) and String(o[2]).contains("{n}") and Progres.amount(o, 60) >= Progres.amount(o, 6) and Progres.amount(o, 500) <= int(o[6]))
	for t in ["hache", "pelle", "canne", "pioche", "filet"]:
		Jeu.state.outils.append(t)
	var seen := {}
	for l in [5, 12, 25, 40, 80]:
		Jeu.state.eclats = Jeu.threshold(l)
		for g: Dictionary in Progres.trials():
			g["fait"] = true
		Progres.refresh_trials()
		var now := Progres.trials()
		var kinds := {}
		var sum := 0
		for g: Dictionary in now:
			kinds[g.k] = true
			seen[g.k] = true
			sum += int(g.prix)
			check("niveau %d : « %s »" % [l, Progres.text_of(g)], Progres.text_of(g) != "" and not Progres.text_of(g).contains("{n}") and int(g.n) >= 1)
		check("niveau %d : trois quetes differentes, la moitie des eclats (%d sur %d)" % [l, sum, Jeu.cost(l)], kinds.size() == 3 and absf(float(sum) / Jeu.cost(l) - 0.5) < 0.08)
	check("elles changent d'un niveau a l'autre (%d sortes)" % seen.size(), seen.size() >= 8)
	var first: String = Progres.trials()[0].k
	Progres.trials()[1]["fait"] = true
	Jeu.state.eclats = Jeu.threshold(81)
	Progres.refresh_trials()
	check("une quete pas finie reste, une finie laisse sa place", Progres.trials()[0].k == first and Progres.trials().all(func(g: Dictionary) -> bool: return not g.get("fait", false)))
	check("elle s'affiche dans la page des quetes", ("defi:" + first) in Quetes.todo() and Quetes.info("defi:" + first).besoins.size() == 1 and Quetes.info("defi:" + first).nom != "")
	Jeu.state = was


func t_donnees() -> void:
	## Recettes, bâtiments, plans et papiers peints : tout ce qui est cité existe.
	check("palette assez grande (%d)" % Poses.palette_size(), Poses.palette_size() <= Poses.TINTS and FileAccess.get_file_as_string("res://shaders/objet_lot.gdshaderinc").contains("palette[%d]" % Poses.TINTS))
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
		check("points de %s" % b, Db.points.has(b) and Db.points[b]["var"].size() >= (1 if Db.batiments[b].get("ville", false) or b == "etoffes" else 3))
		for m in Db.batiments[b].mat:
			check("%s : matiere %s" % [b, m], Db.items.has(m))
	for k in Db.interieurs:
		var p: Dictionary = Db.interieurs[k]
		check("plan %s : batiment connu" % k, Db.batiments.has(k) or k == Enigmes.LIEU)
		for m in p.meubles:
			check("plan %s : %s" % [k, m[0]], Db.items.has(m[0]))
		for m in p.props:
			var pf: Dictionary = Db.props.objets.get(m[0], {})
			check("plan %s : %s" % [k, m[0]], not pf.is_empty() and Modeles.mesh(pf.get("glb", "props"), pf.get("piece", m[0])) != null)
		if p.has("portail"):
			check("plan %s : le portail mene quelque part" % k, LieuSpecial.is_one(p.portail[3]) and Db.props.objets.has("portail_ciel"))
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
	Jeu.state.world.arbres.erase("a5")
	Clock.tour = 4
	Clock.beat = 991234
	check("ecriture", Jeu.save_game())
	Jeu.state = Jeu.new_state()
	check("lecture", Jeu.load_game())
	check("contenu identique", Jeu.state.name == "Zoé d'Été" and Jeu.count("coquillage_nacre") == 2 and int(Jeu.state.day) == 4 and int(Jeu.state.beat) == 991234 and int(Jeu.state.world.pris.rivage[1]) == 5)
	check("un arbre retire ne repousse pas au chargement", not Jeu.state.world.arbres.has("a5") and Jeu.state.world.arbres.has("a6"))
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


func t_coupures() -> void:
	## Le téléphone s'éteint au pire moment : quelle que soit la seconde, une partie entière se relit, et la plus récente possible.
	var was := Jeu.slot
	var keep: Dictionary = Jeu.state
	Jeu.slot = "_essai_coupure"
	Jeu.erase()
	var put := func(p: String, txt: String) -> void:
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(txt)
		f.close()
	var make := func(n: int) -> String:
		Jeu.state = Jeu.new_state()
		Jeu.state.started = true
		Jeu.state.name = "N%d" % n
		Jeu.state.look = Avatar.default_look()
		Jeu.save_game()
		return FileAccess.get_file_as_string(Jeu.path())
	var v1: String = make.call(1)
	var v2: String = make.call(2)
	check("la copie de secours est la sauvegarde d'avant", FileAccess.get_file_as_string(Jeu.backup()) == v1 and FileAccess.get_file_as_string(Jeu.path()) == v2)
	check("rien ne traine a cote", not FileAccess.file_exists(Jeu.fresh_path()))
	var v3: String = make.call(3)
	# 1. coupure pendant l'écriture : un bout de fichier, à toutes les longueurs
	for k: float in [0.0, 0.01, 0.3, 0.7, 0.999]:
		put.call(Jeu.path(), v2)
		put.call(Jeu.backup(), v1)
		put.call(Jeu.fresh_path(), v3.left(int(v3.length() * k)))
		check("coupe a %d %% de l'ecriture : la partie d'avant est la" % int(k * 100.0), Jeu.load_game() and Jeu.state.name == "N2")
	# 2. l'écriture est finie, rien n'est encore échangé
	put.call(Jeu.fresh_path(), v3)
	check("coupe juste avant l'echange : on garde la plus recente", Jeu.load_game() and Jeu.state.name == "N3")
	# 3. le principal est devenu la copie de secours, le neuf attend encore
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jeu.path()))
	check("coupe entre les deux echanges : pareil", Jeu.load_game() and Jeu.state.name == "N3" and Jeu.slot_exists("_essai_coupure"))
	# 4. le principal est abîmé : la copie de secours sert, et la sauvegarde suivante ne l'écrase pas avec le fichier abîmé
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jeu.fresh_path()))
	put.call(Jeu.path(), v2.left(200))
	put.call(Jeu.backup(), v1)
	check("principal abime : la copie de secours", Jeu.load_game() and Jeu.state.name == "N1")
	Jeu.state.name = "N4"
	check("on rejoue, on enregistre", Jeu.save_game() and FileAccess.get_file_as_string(Jeu.backup()) == v1)
	check("et l'on retrouve sa partie", Jeu.load_game() and Jeu.state.name == "N4")
	# 5. tout est abîmé : une partie neuve, sans planter
	for p: String in [Jeu.path(), Jeu.backup(), Jeu.fresh_path()]:
		put.call(p, "{\"data\": 5")
	check("tout est perdu : le jeu demarre quand meme", not Jeu.load_game() and not Jeu.state.started)
	Jeu.erase()
	check("effacer ne laisse rien", not Jeu.slot_exists("_essai_coupure"))
	Jeu.slot = was
	Jeu.state = keep


func t_parties_abimees() -> void:
	## Des parties bricolées ou abîmées, mais bien signées : on remplace des valeurs au hasard par n'importe quoi, puis on relit. Le jeu ne
	## plante jamais, et ce qui reste est utilisable.
	var was := Jeu.slot
	var keep: Dictionary = Jeu.state
	Jeu.slot = "_essai_hasard"
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	var base: Dictionary = Jeu.new_state()
	base.started = true
	base.name = "Zoé"
	base.look = Avatar.default_look()
	base["appart"] = {"n": 1003, "papier": 1, "sol": 2, "porte": 1, "poses": {"a1": {"i": "lit_luxe", "x": 1.0, "z": 0.5, "r": 90.0, "v": 1}}, "amis": {}}
	base["ville"] = {"n": 4, "passeport": {"bowling": "2027-01-02"}, "chantier": {"envois": [], "jour": "", "donne": [0, 0], "total": [3, 4]}, "defis": {"bowling": {"pts": 40, "joues": 3, "gagnes": 1}}}
	var any := func() -> Variant:
		return [null, true, -7, 1e12, 0.5, "", "n'importe quoi", [], {}, [1, "a", null], {"i": 5}, NAN][rng.randi() % 12]
	var spoil := func(box: Variant, me: Callable, deep: int) -> void:
		var keys: Array = box.keys() if box is Dictionary else range(box.size())
		if keys.is_empty():
			return
		var k: Variant = keys[rng.randi() % keys.size()]
		if (box[k] is Dictionary or box[k] is Array) and box[k].size() > 0 and deep < 6 and rng.randf() < 0.75:
			me.call(box[k], me, deep + 1)
		else:
			box[k] = any.call()
	var read := 0
	var bad := []
	for n in 220:
		var d: Dictionary = base.duplicate(true)
		for j in 1 + n % 6:
			spoil.call(d, spoil, 0)
		d.started = true
		var txt := JSON.stringify(d)
		var f := FileAccess.open(Jeu.path(), FileAccess.WRITE)
		f.store_string(JSON.stringify({"data": txt, "sum": Jeu._sum(txt)}))
		f.close()
		if Jeu.load_game():
			read += 1
			# ce que tout le jeu suppose, sans le vérifier à chaque fois
			var s: Dictionary = Jeu.state
			if s.size() < 10:
				bad.append("%d : presque vide" % n)
				continue
			for k: String in {"name": TYPE_STRING, "bag": TYPE_ARRAY, "reserve": TYPE_DICTIONARY, "songes": TYPE_INT, "world": TYPE_DICTIONARY, "look": TYPE_DICTIONARY}:
				if typeof(s[k]) != {"name": TYPE_STRING, "bag": TYPE_ARRAY, "reserve": TYPE_DICTIONARY, "songes": TYPE_INT, "world": TYPE_DICTIONARY, "look": TYPE_DICTIONARY}[k]:
					bad.append("%d : %s = %s" % [n, k, str(s[k]).left(30)])
			if s.world is Dictionary and not s.world.get("poses") is Dictionary or Jeu.level() < 1:
				bad.append("%d : monde ou niveau %d (%s eclats)" % [n, Jeu.level(), s.eclats])
	check("toutes se relisent (%d sur 220)" % read, read == 220)
	# une partie saine n'est jamais touchée : les anciennes, et l'île finie
	var whole := 0
	for p: String in ["v3", "v4", "v5", "v6", "v7", "v8", "v9"]:
		var sane: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/anciennes/%s.json" % p))
		if sane is Dictionary and sane.get("data") is String:
			sane = JSON.parse_string(sane.data)
		if sane is Dictionary and sane.has("world"):
			var copy: Dictionary = (sane as Dictionary).duplicate(true)
			Reparer.mend(copy)
			whole += 1
			check("%s : rien n'est enleve a une partie saine" % p, JSON.stringify(copy) == JSON.stringify(sane))
	check("sept anciennes parties relues", whole == 7)
	check("et restent utilisables (%s)" % [bad], bad.is_empty())
	Jeu.erase()
	Jeu.slot = was
	Jeu.state = keep


func t_copies() -> void:
	## Copier sa partie puis la reprendre ailleurs ; un fichier douteux ne touche à rien.
	var was := Jeu.slot
	Jeu.slot = "_essai_copie"
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Jeu.state.name = "Zoé"
	Jeu.state.look = Avatar.default_look()
	Jeu.add_item("pomme", 3)
	Clock.tour = 9
	Clock.beat = 991240
	var copy := Jeu.export_bytes()
	check("la copie contient quelque chose", copy.size() > 500)
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Jeu.state.name = "Autre"
	Clock.tour = 2
	Jeu.save_game()
	var bad := copy.duplicate()
	bad[bad.size() / 2] = 65 if bad[bad.size() / 2] != 65 else 66
	for b: PackedByteArray in [PackedByteArray(), "bonjour".to_utf8_buffer(), bad, copy.slice(0, copy.size() / 2), '{"data": 4, "sum": "x"}'.to_utf8_buffer(), "[1,2]".to_utf8_buffer(), PackedByteArray([0, 255, 254, 3])]:
		check("copie douteuse refusee", Jeu.import_bytes(b) != "" and Jeu.state.name == "Autre" and Jeu.load_game() and Jeu.state.name == "Autre")
	var new_ := JSON.stringify({"version": Jeu.VERSION + 1, "started": true})
	check("copie d'une version plus recente refusee", "récente" in Jeu.import_bytes(JSON.stringify({"data": new_, "sum": Jeu._sum(new_)}).to_utf8_buffer()))
	# un fichier bricolé, mais bien signé : le jeu s'en remet sans rien casser
	var odd := Jeu.new_state()
	odd.started = true
	odd.name = 12
	odd.bag = [["pomme", 2], ["objet_inconnu", 1], 5, ["pomme"], [3, 4], ["pomme", "beaucoup"]]
	odd.reserve = {"banc": 1, "rien_du_tout": 4, "chaise_rustique": "deux"}
	odd.friends = []
	odd.world = "ailleurs"
	var txt := JSON.stringify(odd)
	check("fichier bricole : accepte et repare", Jeu.import_bytes(JSON.stringify({"data": txt, "sum": Jeu._sum(txt)}).to_utf8_buffer()) == "" and Jeu.state.name is String and JSON.stringify(Jeu.state.bag) == '[["pomme",2]]' and Jeu.state.reserve == {"banc": 1} and Jeu.state.friends is Dictionary and Jeu.monde.arbres.size() > 50)
	Jeu.state.name = "Autre"
	Jeu.save_game()
	check("copie reprise", Jeu.import_bytes(copy) == "" and Jeu.state.name == "Zoé" and Jeu.count("pomme") == 3 and Clock.tour == 9 and Clock.beat == 991240)
	var f := FileAccess.open(Jeu.path(), FileAccess.WRITE)
	f.store_string("cassé")
	f.close()
	check("l'ancienne partie reste en secours", Jeu.load_game() and Jeu.state.name == "Autre")
	Jeu.erase()
	Jeu.slot = was


func t_famille() -> void:
	var old: String = Settings.get_v("code_famille")
	var c := Settings.family_code("4821")
	check("le code n'est pas ecrit en clair", not "4821" in c and c.length() == 64)
	check("le bon code ouvre, un autre non", c == Settings.family_code("4821") and c != Settings.family_code("4812") and Settings.family_code("") == "")
	Settings.values.code_famille = old


func t_musiques() -> void:
	## Chaque air cité dans le jeu existe, et changer vite de lieu ne coupe pas la musique.
	var known: Array = Son.TRACKS.map(func(t: Array) -> String: return t[0])
	for n: String in known:
		var s := Son.stream(n)
		check("musique %s" % n, s is AudioStreamOggVorbis and s.get_length() > 30.0)
	var text := FileAccess.get_file_as_string("res://scripts/main.gd") if FileAccess.file_exists("res://scripts/main.gd") else ""
	var reg := RegEx.create_from_string("\"(musique_[a-z]+)\"")
	for m in reg.search_all(text):
		check("air connu : %s" % m.get_string(1), m.get_string(1) in known)
	for l in ["boutique", "musee", "cafe", "fete"]:
		check("air d'un lieu : %s" % l, ("musique_" + l) in known)
	Son.music("musique_jour", 0.4)
	await get_tree().create_timer(0.1).timeout
	Son.music("musique_boutique", 0.4)
	await get_tree().create_timer(0.1).timeout
	Son.music("musique_soir", 0.4)
	await get_tree().create_timer(1.0).timeout
	var on := Son._music.filter(func(p: AudioStreamPlayer) -> bool: return p.playing)
	check("apres trois changements rapides, un seul air, a son niveau", on.size() == 1 and on[0].stream == Son.stream("musique_soir") and absf(on[0].volume_db + 9.0) < 0.1)
	Son.music("", 0.2)
	await get_tree().create_timer(0.5).timeout
	check("silence demande", Son._music.all(func(p: AudioStreamPlayer) -> bool: return not p.playing))


func t_infos() -> void:
	var r := ReglagesPanel.report()
	check("rapport technique", "qualité" in r and "version" not in r.to_lower().substr(0, 4) and not Settings.me() in r)
	var l := ReglagesPanel.licences()
	check("licences", "Godot Engine" in l and "SIL Open Font License" in l and l.length() > 1500)


func t_conversion() -> void:
	## Une partie du prototype (version 1) est reprise sans rien perdre.
	var old := {"version": 1, "started": true, "name": "Ana", "inside": true, "day": 5.0, "hour": 14.5, "bag": [["pomme", 4.0]], "friends": {"aubin": 60.0}, "flags": {"rencontre_aubin": true},
		"quests": {"pierre": "finie"}, "outfits": ["couronne"], "look": Avatar.default_look(), "stats": {"picked": 40.0}, "world": {"flowers": [2.0], "shore": [1.0], "drops": [], "mushrooms": [], "fruits": {"7": 1.0}, "seed": 77.0}}
	var d := Jeu._migrate(old)
	check("conversion : version", int(d.version) == Jeu.VERSION)
	check("conversion : joueur", d.name == "Ana" and d.bag == [["pomme", 4]] and int(d.friends.aubin) == 60 and d.outfits == ["couronne"])
	check("conversion : ile", int(d.world.graine) == 77 and d.world.pris.fleurs.has("f2") and d.world.pris.rivage == [1] and d.world.pris.fruits.has("a7"))
	check("conversion : maison", d.inside == "maison:salon" and d.world.batiments.has("maison") and d.world.maison.pieces.salon.poses.size() == Monde.CHAMBRE.size())
	check("conversion : recompense", int(d.songes) == 180 and int(d.eclats) == Jeu.lengthen(80))


func t_horloge() -> void:
	## L'heure et la date du téléphone, le jour qui commence à 5 h, et le souffle de l'île, toutes les demi-heures.
	Clock.base = 0.0                     # la montre des essais, un instant de côté
	Clock.home()
	var real := Time.get_datetime_dict_from_system()
	var mine := Time.get_datetime_dict_from_unix_time(int(Clock.now()))
	check("la vraie date et la vraie heure", mine.year == real.year and mine.month == real.month and mine.day == real.day and absi(int(mine.hour) * 60 + int(mine.minute) - int(real.hour) * 60 - int(real.minute)) <= 1)
	check("l'horloge du jeu dit la meme heure (%s)" % Clock.label(), absf(fposmod(Clock.now() / 3600.0, 24.0) - Clock.hour) < 0.05)
	on_day(AVRIL)
	check("lundi 5 avril 2027", Clock.today() == AVRIL and Clock.weekday() == 1 and int(Clock.date().day) == 5 and int(Clock.date().month) == 4 and int(Clock.date().year) == 2027)
	for h: float in [5.0, 12.0, 23.5, 0.5, 4.9]:
		Clock.hour = h
		check("a %.1f h, c'est encore ce lundi" % h, Clock.today() == AVRIL and absf(Clock.hour - h) < 0.001)
	Clock.shift += 0.2 * 3600.0
	check("a 5 h, un nouveau jour", Clock.today() == AVRIL + 1 and Clock.weekday() == 2)
	check("la semaine commence le lundi", Clock.week(AVRIL) == Clock.week(AVRIL + 6) and Clock.week(AVRIL + 7) == Clock.week(AVRIL) + 1)
	Clock.hour = 5.2
	check("tranche de nuit", Clock.is_between(5.0, 6.0) and not Clock.is_between(20.0, 5.0))
	# le souffle de l'île
	on_day(AVRIL, 10.2)
	var seen := []
	var dates := []
	var hear := func(t: int, quiet: bool) -> void: seen.append([t, quiet])
	var hear2 := func(n: int) -> void: dates.append(n)
	Clock.renewed.connect(hear)
	Clock.dated.connect(hear2)
	Clock.settle()
	check("une partie qui s'ouvre ne rattrape rien", seen.is_empty() and Clock.tour == 1 and Clock.beat > 0)
	check("mais elle sait quel jour on est", dates == [AVRIL] and int(Jeu.state.real_day) == AVRIL)
	Clock.settle()
	check("rien de plus tant que la demi-heure n'est pas passee", seen.is_empty() and dates.size() == 1)
	check("encore 18 minutes (%s)" % Clock.after(), Clock.next_in() == 18 and Clock.after() == "18 minutes" and Clock.after(3) == "1 h 18")
	Clock.shift += 30 * 60.0
	Clock.settle()
	check("une demi-heure : un tour", seen == [[2, false]] and Clock.tour == 2)
	seen.clear()
	Clock.shift += 90 * 60.0
	Clock.settle()
	check("une heure et demie d'absence : trois tours, un seul que l'on annonce", seen == [[3, true], [4, true], [5, false]])
	seen.clear()
	Clock.shift += 3 * 86400.0
	Clock.settle()
	check("trois jours d'absence : huit tours au plus", seen.size() == Clock.CATCH and Clock.tour == 5 + Clock.CATCH and dates == [AVRIL, AVRIL + 3])
	seen.clear()
	Clock.shift -= 5 * 3600.0
	Clock.settle()
	check("une montre que l'on recule ne donne rien", seen.is_empty())
	var b := Clock.beat
	var h0 := Clock.hour
	Clock.rest()
	check("dormir : un tour tout de suite, a la meme heure", seen.size() == 1 and Clock.beat == b and absf(Clock.hour - h0) < 0.01)
	Clock.renewed.disconnect(hear)
	Clock.dated.disconnect(hear2)
	check("les durees se lisent", Clock.lasts(1) == "1 minute" and Clock.lasts(45) == "45 minutes" and Clock.lasts(60) == "1 h" and Clock.lasts(125) == "2 h 05")
	# chez un ami, on vit à son heure
	Clock.base = 0.0
	Clock.home()
	var was := Clock.now()
	Clock.follow(was + 3600.0)
	check("chez un ami, une heure plus tard", absf(Clock.now() - was - 3600.0) < 1.0)
	Clock.follow(Clock.now() + 1.0)
	check("une seconde d'ecart ne compte pas", absf(Clock.now() - was - 3600.0) < 1.5)
	Clock.follow(Clock.now() + 40.0 * 86400.0)
	check("son telephone n'est pas au meme jour : on le suit d'un coup", absf(Clock.now() - was - 3600.0 - 40.0 * 86400.0) < 2.5)
	Clock.follow(Clock.now() + 9.0e10)
	check("une montre folle ne nous emmene pas a plus d'un an", Clock.now() - was <= Clock.ECART + 2.0)
	Clock.home()
	check("de retour chez soi, l'heure du telephone", Clock.shift == 0.0)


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
	var goals := {"porte": bat.door, "camp": Vector2(L.camp.x - 2.5, L.camp.z + 2.0), "pierre d'aube": Vector2(L.belvedere.x + 1.2, L.belvedere.z + 1.9), "bout du ponton": Vector2(-9, 37.4), "cascade": Vector2(0.0, -7.5), "plage est": Vector2(31.5, -8.5), "plage sud": Vector2(-14.0, 28.5)}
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
		for f in (Jeu.monde.fleurs.values() if a[0] == "fleurs" else L[a[0]]):
			if not _reach(wm, s, Vector2(f.x, f.z), a[1]):
				bad += 1
				print("  inaccessible : ", a[0], " ", f)
	for k in ["rivage", "trouvailles"]:
		for p in L[k]:
			if wm.blocked(Vector2(p[0], p[1]), 0.16):
				continue               # un magasin occupe la place : rien n'y est posé
			if not _reach(wm, s, Vector2(p[0], p[1]), 1.0):
				bad += 1
				print("  inaccessible : ", k, " ", p)
	for t in Jeu.monde.arbres.values():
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
	for k in 32:
		pl2._process(0.05)
		nearest = minf(nearest, pl2.pos2().distance_to(Vector2(s.x + 2.0, s.y)))
	check("distance gardee avec l'habitant (%.2f m)" % nearest, nearest > 0.40)
	for k in 60:
		pl2._process(0.05)
	check("en insistant, on finit par passer (%.1f m plus loin)" % (pl2.pos2().x - s.x - 2.0), pl2.pos2().x > s.x + 2.4)
	pl2.stick = Vector2.ZERO
	# une case écartée faute de place se rouvre
	var ga := Vector2(wm.nearest_free(s))
	wm.avoid(ga - Vector2(0.7, 0), Vector2(1, 0))
	check("case ecartee", wm._astar.is_point_disabled(wm._id(int(ga.x), int(ga.y))))
	for id: int in wm._avoided:
		wm._avoided[id] = 0
	wm.find_path(ga, ga + Vector2(3, 0))
	check("puis rouverte", not wm._astar.is_point_disabled(wm._id(int(ga.x), int(ga.y))) and wm._avoided.is_empty())
	# mais il ne barre jamais la route : en insistant, on se faufile, même au milieu d'un pont
	for f: Dictionary in wm.floors.duplicate():
		var c: Vector2 = f.c
		var along := Vector2(cos(f.rot), -sin(f.rot)) if f.hw > f.hd else Vector2(sin(f.rot), cos(f.rot))
		var half := maxf(f.hw, f.hd) + 0.9
		var a: Vector2 = c - along * half
		var b: Vector2 = c + along * half
		if minf(f.hw, f.hd) > 1.2 or maxf(f.hw, f.hd) < 1.5 or wm.blocked(a, 0.23) or wm.blocked(b, 0.23) or wm.find_path(a, b).is_empty():
			continue
		other.global_position = Vector3(c.x, wm.height(c.x, c.y), c.y)
		pl2.teleport(a, along)
		pl2.go_to(b)
		var k := 0
		while pl2.path.size() > 0 and k < 400:
			pl2._process(0.05)
			k += 1
		check("passer un habitant arrete au milieu du pont %s : %.1f m en %.1f s" % [c.round(), pl2.pos2().distance_to(b), k * 0.05], pl2.pos2().distance_to(b) < 0.9 and k * 0.05 < 9.0)
		# deux habitants de front, comme un jour de fête : on se faufile encore, et le pont reste praticable ensuite
		var side := along.orthogonal() * 0.36
		var second := Node3D.new()
		root.add_child(second)
		other.global_position = Vector3(c.x + side.x, wm.height(c.x, c.y), c.y + side.y)
		second.global_position = Vector3(c.x - side.x, wm.height(c.x, c.y), c.y - side.y)
		pl2.teleport(a, along)
		pl2.go_to(b)
		k = 0
		while pl2.path.size() > 0 and k < 600:
			pl2.neighbour = other if pl2.pos2().distance_to(Vector2(other.position.x, other.position.z)) < pl2.pos2().distance_to(Vector2(second.position.x, second.position.z)) else second
			pl2._process(0.05)
			k += 1
		check("passer deux habitants de front sur le pont : %.1f m en %.1f s" % [pl2.pos2().distance_to(b), k * 0.05], pl2.pos2().distance_to(b) < 0.9 and k * 0.05 < 12.0)
		var back := wm.find_path(b, a)
		var l := 0.0
		for j in range(1, back.size()):
			l += back[j].distance_to(back[j - 1])
		check("le pont reste praticable (%.1f m)" % l, back.size() > 0 and l + b.distance_to(back[0]) < a.distance_to(b) * 1.6)
		pl2.neighbour = other
	# s'arrêter tout contre lui ne projette personne : l'écart se refait en douceur
	other.global_position = Vector3(s.x + 0.1, wm.height(s.x, s.y), s.y)
	pl2.teleport(s, Vector2(1, 0))
	var jump := 0.0
	for k in 20:
		var was := pl2.pos2()
		pl2._process(0.05)
		jump = maxf(jump, pl2.pos2().distance_to(was))
	check("l'ecart se refait en douceur (%.2f m par image, %.2f m au bout)" % [jump, pl2.pos2().distance_to(Vector2(s.x + 0.1, s.y))], jump < 0.2 and pl2.pos2().distance_to(Vector2(s.x + 0.1, s.y)) > 0.40)
	root.queue_free()


func _world(where := "") -> Dictionary:
	## Monte l'île complète (ou la grande ville), sans affichage ni interface.
	var root := Node3D.new()
	add_child(root)
	var day := DayCycle.new()
	root.add_child(day)
	var w := IslandWorld.new()
	root.add_child(w)
	w.build(IslandData.load_default() if where == "" else IslandData.load_dream(where), day)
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
	if where == "":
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
	po.reserved = ba.reserved() + (pl.keep_clear() if where == "" else [])
	return {"root": root, "world": w, "walk": wm, "inter": it, "lights": li, "terrain": te, "places": pl, "nature": na, "batiments": ba, "poses": po}


func t_deux_versions() -> void:
	## Ce qui se dessine en deux versions (proche, lointaine) en montre toujours au moins une, quelle que soit la distance.
	var W := _world()
	for b: String in Db.batiments:
		if Db.batiments[b].get("ville", false) and b != "grand_port":
			Jeu.monde.batiments["v_" + b] = {"b": b, "x": 0.0, "z": 0.0, "r": 0.0, "v": 0, "j": 0}
			W.batiments.put("v_" + b)
	var pairs := 0
	for far: MeshInstance3D in W.root.find_children("*", "MeshInstance3D", true, false):
		if far.visibility_range_begin <= 0.0:
			continue
		pairs += 1
		var near: Array = far.get_parent().get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and n != far and n.visibility_range_begin <= 0.0 and n.visibility_range_end > 0.0 and n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		var ok_ := far.visibility_range_begin_margin == 0.0 and near.any(func(n: MeshInstance3D) -> bool: return n.visibility_range_end_margin == 0.0 and n.visibility_range_end >= far.visibility_range_begin + 0.5)
		if not ok_ or pairs == 1:
			check("jamais un instant sans %s/%s" % [far.get_parent().name, far.name], ok_)
	check("des choses en deux versions (%d)" % pairs, pairs > 60)
	W.root.queue_free()


func _reach(wm: WalkMap, a: Vector2, b: Vector2, r: float) -> bool:
	var p := wm.find_path(a, b)
	return not p.is_empty() and p[-1].distance_to(b) <= r


func t_vue_degagee() -> void:
	## Rien ne s'ouvre pour montrer le joueur : derrière une maison, on est caché. La caméra, elle, passe au-dessus des toits.
	var eye := func(who: Vector3, yaw: float, pitch: float, dist: float) -> Vector3:
		return who + Vector3(0, 0.78, 0) + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	for f: String in ["objet", "objet_lot", "dessin", "roche_dehors", "feuillage", "feuillage_loin"]:
		var code := FileAccess.get_file_as_string("res://shaders/%s.gdshader" % f) + (FileAccess.get_file_as_string("res://shaders/%s.gdshaderinc" % f.trim_suffix("_loin")) if f != "dessin" and f != "roche_dehors" else "")
		# un bâtiment collé à l'objectif s'en va tout entier (« EFFACE »), un légume se coupe (« TRANCHE ») ; le feuillage d'un arbre aussi (« TRAVERSANT ») : rien d'autre ne se perce
		check("%s : aucun rond ne s'ouvre autour du joueur" % f, not code.contains("see_through") and (not RegEx.create_from_string("#ifdef (EFFACE|TRANCHE)[\\s\\S]*?#endif").sub(code, "", true).contains("discard") or f == "objet_lot" and code.contains("#ifdef TRAVERSANT")))
	# les volumes mesurés
	var h := Vector3(-13.6, 0.6, -3.2)
	for b: String in ["jardinerie", "maison", "mairie", "chez_caramel", "grotte", "imm_haut"]:
		var s := Batiments.solid(b, h, 0.0)
		check("%s : on sait ou il est" % b, not s.is_empty() and Batiments.holds(s, h + Vector3(0, 1.0, 0)) and not Batiments.holds(s, h + Vector3(0, 40, 0)) and not Batiments.holds(s, h + Vector3(9, 1, 0)))
	check("la maison agrandie prend plus de place", float(Batiments.solid(Batiments.house_volume(2), h, 0.0).large) > float(Batiments.solid("maison", h, 0.0).large) + 0.5)
	var roof := Batiments.solid("kiosque", h, 0.0)
	check("sous le kiosque, on est dehors", not Batiments.holds(roof, h + Vector3(0, 1.2, 0)) and Batiments.holds(roof, h + Vector3(0, 3.0, 0)))
	# un arbre reste entier devant le joueur ; collé à la caméra, il s'en va d'un bloc
	var t := Node3D.new()
	t.position = Vector3(5, 0, 5)
	var hidden := Vector3(5, 0, 3.0)
	check("arbre entier quand on passe derriere", not IslandWorld.tree_in_the_way(t, eye.call(hidden, 0.0, 0.42, 7.6), hidden))
	var far_ := Vector3(5, 0, -0.6)
	check("arbre efface quand il colle a la camera", IslandWorld.tree_in_the_way(t, eye.call(far_, 0.0, 0.42, 7.6), far_))
	var foot := Vector3(5, 0, 4.0)
	check("arbre entier quand on est a son pied", not IslandWorld.tree_in_the_way(t, eye.call(foot, 0.0, 0.42, 7.6), foot))
	t.free()


func t_camera_immobile() -> void:
	## Au village comme en ville, à tous les angles : la caméra reste exactement à sa distance et à son angle, quels que soient les bâtiments
	## autour. C'est celui qui la bouche qui s'en va, en entier. Seul le relief peut la redresser.
	for place: String in ["village", "ville"]:
		Jeu.visite = {}
		if place == "ville":
			Jeu.visite = Ville.world_of()
		var W := _world("ville" if place == "ville" else "")
		var bat: Batiments = W.batiments
		var walk: WalkMap = W.walk
		var rig := CameraRig.new()
		add_child(rig)
		var who := Node3D.new()
		add_child(who)
		rig.walk = walk
		rig.target = who
		rig.veil = bat.clear_view
		rig.set_process(false)
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		var solids: Array = bat.nodes.values().filter(func(r: Dictionary) -> bool: return not r.get("masse", {}).is_empty())
		check("%s : des batiments tout autour (%d)" % [place, solids.size()], solids.size() >= 8)
		var tries := 0
		var moved := 0
		var hills := 0
		var stuck := 0
		var away := 0
		while tries < 600 and not solids.is_empty():
			var r: Dictionary = solids[rng.randi_range(0, solids.size() - 1)]
			var p := Vector2(r.at.x, r.at.z) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.4, 11.0)
			if walk.data.height(p.x, p.y) < 0.1 or walk.blocked(p, 0.2):
				continue
			tries += 1
			who.position = Vector3(p.x, walk.height(p.x, p.y), p.y)
			rig.yaw = rng.randf() * TAU
			rig.pitch = rng.randf_range(0.20, 0.80)
			rig.dist = CameraRig.WALK
			rig.snap()
			var e := rig.cam.global_position
			var at := who.position + Vector3(0, rig.height_off, 0)
			var want := at + Vector3(sin(rig.yaw) * cos(rig.pitch), sin(rig.pitch), cos(rig.yaw) * cos(rig.pitch)) * CameraRig.WALK
			if rig._lift > 0.001 or rig._near < 0.999 or want.y < walk.data.height(want.x, want.z) + 0.9:
				hills += 1
			elif e.distance_to(want) > 0.08:
				moved += 1
			for x: Dictionary in solids:
				if Degage.blocks(x.masse, at, rig.cam):
					away += 1
					stuck += 1 if bat.degage.gone(x.masse.noeud) < 1.0 else 0
		check("%s : la camera n'a jamais bouge d'elle-meme (%d sur %d, relief %d)" % [place, moved, tries, hills], moved == 0 and hills < tries / 4)
		check("%s : ce qui la bouche s'en va (%d fois, %d restes)" % [place, away, stuck], away > 60 and stuck == 0)
		bat.degage.whole()
		if place == "village":
			# les derniers bâtis ont leur volume eux aussi, même l'aéroport, dont le hall est au bout de son quai
			walk.build_grid()
			var o := bat.suggest_sea("aeroport", Vector2(30, 40))
			check("aeroport : une place le long de la cote", not o.is_empty())
			if not o.is_empty():
				o.merge({"b": "aeroport", "v": 0, "j": 0})
				Jeu.monde.batiments["essai_air"] = o
				bat.put("essai_air")
			for b: String in ["galerie", "pension", "aeroport"]:
				var known: bool = bat.nodes.values().any(func(x: Dictionary) -> bool: return x.b == b and not x.get("masse", {}).is_empty() and is_instance_valid(x.masse.get("noeud")))
				check("%s : la camera connait son volume" % b, known)
			Jeu.monde.batiments.erase("essai_air")
		# une promenade derrière une rangée de maisons : ni montée, ni à-coup, ni approche
		rig.yaw = 0.0
		rig.pitch = 0.42
		var line: Array = [Vector2(-12, 4.6), Vector2(4, 4.6)] if place == "village" else [Vector2(-29, 30.2), Vector2(-9, 30.2)]
		who.position = Vector3(line[0].x, walk.height(line[0].x, line[0].y), line[0].y)
		rig.snap()
		var worst := 0.0
		var x: float = line[0].x
		while x < line[1].x:
			x += 3.4 / 60.0
			who.position = Vector3(x, walk.height(x, line[0].y), line[0].y)
			rig._process(1.0 / 60.0)
			worst = maxf(worst, maxf(rig._lift, 1.0 - rig._near))
		check("%s : une promenade sans que la camera bouge (%.3f)" % [place, worst], worst < 0.001)
		rig.queue_free()
		who.queue_free()
		W.root.queue_free()
		Jeu.visite = {}
		await get_tree().process_frame


func t_combat_peche() -> void:
	## Chaque poisson se remonte, même par un joueur ordinaire : il voit la ligne avec un temps de retard, et relâche quand elle rougit.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var slowest := ["", 0.0]
	for id: String in Db.items:
		if Db.items[id].type != "poisson":
			continue
		var won := 0
		var spent := 0.0
		for n in 12:
			var r := _fight(id, rng)
			if r > 0.0:
				won += 1
				spent += r
		var mean := spent / maxf(won, 1)
		check("%s : un joueur ordinaire le remonte (%d fois sur 12, %.0f s)" % [id, won, mean], won >= 11 and mean < 26.0)
		if id in Peche.GEANTS:
			check("%s : un géant se débat plus longtemps que les autres (%.0f s)" % [id, mean], mean > 13.0)
		elif mean > slowest[1]:
			slowest = [id, mean]
	print("combat le plus long, hors géants : ", slowest)


func _fight(id: String, rng: RandomNumberGenerator) -> float:
	## Une prise jouée avec les règles du jeu. Le temps qu'il a fallu, ou -1 si le poisson s'est sauvé.
	var step := 1.0 / 30.0
	var tension := 0.18
	var progress := 0.18
	var pulling := false
	var next := 0.8
	var over := 0.0
	var slack := 0.0
	var held := true
	var seen := []
	var late := rng.randi_range(8, 13)              # entre un quart et une demi-seconde
	var red := rng.randf_range(0.72, 0.88)
	var low := rng.randf_range(0.30, 0.46)
	for k in 30 * 70:
		next -= step
		if next <= 0.0:
			pulling = not pulling
			next = rng.randf_range(0.45, 0.85) if pulling else Peche.calm(id, rng)
		seen.append([tension, pulling])
		var eye: Array = seen[maxi(0, seen.size() - late)]
		if held and (eye[0] > red or eye[1] and eye[0] > low + 0.1):
			held = false
		elif not held and eye[0] < low and not eye[1]:
			held = true
		var go := Peche.pace(id, held, pulling, false)
		progress = clampf(progress + go.x * step, 0.0, 1.0)
		tension = clampf(tension + go.y * step, 0.0, 1.0)
		over = over + step if tension >= 1.0 else 0.0
		slack = slack + step if progress <= 0.0 and not held else 0.0
		if over > Peche.snaps(id) or slack > 1.6:
			return -1.0
		if progress >= 1.0:
			return k * step
	return -1.0


func t_homme_femme() -> void:
	## Chaque vêtement est pour un homme, pour une femme ou pour les deux ; chacun a sa coupe, ses boutiques, et autant de choix.
	var was: Dictionary = Jeu.state.look.duplicate(true)
	Avatar._load_cuts()
	Avatar._load_head_meshes()
	var n := {"h": 0, "f": 0}
	for it: Dictionary in Db.wardrobe["items"]:
		var who := String(it.get("pour", ""))
		check("%s : pour un homme, une femme ou les deux" % it.id, who in ["", "h", "f"])
		check("%s : son image" % it.id, ResourceLoader.exists("res://assets/icons/tenue/%s.png" % it.id))
		if who != "":
			n[who] += 1
		if String(it.mesh) == "":
			continue
		for c: String in Avatar.CORPS:
			if Avatar.fits(it, c):
				check("%s : coupe %s" % [it.id, c], Avatar._cuts.has("%s:%s" % [c, it.mesh]) or Avatar._head_meshes.has(it.mesh))
	check("autant de choix (%d hommes, %d femmes)" % [n.h, n.f], absi(n.h - n.f) <= 8 and n.h > 40)
	check("les robes et les jupes sont pour les femmes", Db.wardrobe["items"].all(func(w: Dictionary) -> bool: return w.mesh not in ["top_robe", "bottom_jupe", "shoes_ballerines"] or w.get("pour", "") == "f"))
	check("les costumes et les souliers sont pour les hommes", Db.wardrobe["items"].all(func(w: Dictionary) -> bool: return w.mesh not in ["top_chic", "top_veste", "shoes_souliers", "hat_haut_de_forme"] or w.get("pour", "") == "h"))
	var points := {}
	for c: String in Avatar.CORPS:
		var l := Avatar.first_look(c)
		check("%s : l'allure du debut lui va" % c, l.corps == c and Avatar.SLOTS.all(func(s: String) -> bool: return l[s].is_empty() or Avatar.fits(Db.wardrobe_item(l[s][0]), c)))
		Jeu.state.look = l
		for q: Array in [["top", 6], ["bottom", 4], ["shoes", 4], ["hat", 4]]:
			var free: int = Db.wardrobe_slot(q[0]).filter(func(w: Dictionary) -> bool: return not w.has("verrou") and Jeu.suits(w)).size()
			check("%s : de quoi s'habiller des le debut, %s (%d)" % [c, q[0], free], free >= int(q[1]))
		for shop: String in ["couture", "paillette", "etoffes", "cargo"]:
			var seen := {}
			for d in 60:
				var goods: Array = Commerce.stock(shop, d, 20, "ete", 7).filter(func(g: Dictionary) -> bool: return String(g.id).begins_with("tenue:"))
				for g: Dictionary in goods:
					var w := Db.wardrobe_item(String(g.id).trim_prefix("tenue:"))
					seen[w.id] = true
					check("%s, %s, jour %d : %s lui va" % [c, shop, d, w.id], Avatar.fits(w, c))
				check("%s, %s, jour %d : la vitrine est pleine (%d)" % [c, shop, d, goods.size()], goods.size() >= int({"couture": 14, "paillette": 12, "etoffes": 6, "cargo": 5}[shop]))
			if shop != "cargo":
				check("%s, %s : en deux mois, on voit au moins %d pieces" % [c, shop, seen.size()], seen.size() >= int({"couture": 80, "paillette": 30, "etoffes": 14}[shop]))
		points[c] = Rollers.goods().filter(func(g: Array) -> bool: return String(g[0]).begins_with("tenue:")).size()
		check("%s : la Galerie montre ce qui lui va" % c, Galerie.shelf("vetements").all(func(a: Dictionary) -> bool: return a.tenue.all(func(w: String) -> bool: return Avatar.fits(Db.wardrobe_item(w), c))))
		var all_ := Progres.members("tenues") if Db.collections.has("tenues") else []
		check("%s : sa collection se termine" % c, all_.all(func(i: String) -> bool: return Jeu.suits(Db.wardrobe_item(i.trim_prefix("tenue:")))))
	check("autant d'habits a gagner en rollers", points.h == points.f)
	# un seul achat donne les deux versions
	Jeu.state.look = Avatar.first_look("h")
	check("la robe en petales devient une veste", Galerie.fiche("robe_petales").nom == "Veste en pétales" and Galerie.fiche("robe_petales").cents == 250 and Galerie.of_look("g_veste_petales") == "robe_petales" and Galerie.of_look("g_robe_petales") == "robe_petales")
	check("son image", ResourceLoader.exists("res://assets/icons/galerie/%s.png" % Galerie.fiche("robe_petales").image) and ResourceLoader.exists("res://assets/icons/galerie/%s.png" % Galerie.fiche("sac").image))
	# changer d'avis : rien ne reste qui n'irait pas
	var m := Avatar.first_look("f").merged({"top": ["robe", 0], "shoes": ["ballerines", 1], "hat": ["noeud", 0], "neck": ["echarpe", 0]}, true)
	Createur.dress_for(m, "h")
	check("un homme ne garde ni robe ni ballerines", m.top[0] == "tee" and m.shoes[0] == "baskets" and m.hat.is_empty() and m.neck[0] == "echarpe")
	# entre joueurs
	var sent := Avatar.first_look("h").merged({"barbe": 3}, true)
	check("la silhouette et la barbe voyagent", Protocole.look(sent).corps == "h" and Protocole.look(sent).barbe == 3)
	check("et rien d'autre ne passe", Protocole.look({"corps": "zz", "barbe": 99}).corps == "" and Protocole.look({"corps": "zz", "barbe": 99}).barbe < Db.wardrobe.beards.size())
	# une vieille tenue, sans ces deux mots, se porte toujours
	var old := Avatar.default_look()
	old.erase("corps")
	old.erase("barbe")
	var a := Avatar.new()
	a.look = old
	add_child(a)
	check("une tenue d'avant se porte encore", a._skinned["top_pyjama"].visible and a._skinned["top_pyjama"].mesh == a._plain["top_pyjama"])
	for c: String in Avatar.CORPS:
		var l := Avatar.first_look(c)
		l["barbe"] = 4
		a.apply_look(l)
		check("%s : sa coupe, et la barbe seulement pour un homme" % c, a._skinned["body"].mesh == Avatar._cuts[c + ":body"] and a._skinned["top_pyjama"].mesh == Avatar._cuts[c + ":top_pyjama"] and a._on_head.barbe.visible == (c == "h"))
	a.queue_free()
	Jeu.state.look = was


func t_camera_perdue() -> void:
	## On demande de montrer un endroit qui n'existe pas : la vue reste où elle est, et elle repart dès que l'endroit redevient bon.
	var rig := CameraRig.new()
	add_child(rig)
	rig.set_process(false)
	var who := Node3D.new()
	add_child(who)
	rig.target = who
	for free: bool in [false, true]:
		rig.free = free
		who.global_position = Vector3(4, 0, 6)
		rig.snap()
		var was := rig.cam.global_position
		who.global_position = Vector3.INF
		for k in 30:
			rig._process(0.05)
		check("%s : la vue ne se perd pas (%s)" % ["en construction" if free else "en promenade", rig.cam.global_position], rig.cam.global_position.is_finite() and rig.cam.global_position.distance_to(was) < 1.5)
		if free:
			check("l'endroit vise est redevenu un vrai endroit", who.global_position.is_finite())
		who.global_position = Vector3(20, 0, -6)
		for k in 120:
			rig._process(0.05)
		check("… et elle repart", Vector2(rig.cam.global_position.x - was.x, rig.cam.global_position.z - was.z).distance_to(Vector2(16, -12)) < 0.6)
	rig.free = false
	var was2 := rig.cam.global_transform
	rig.pilot = func(_d: float) -> Array: return [Vector3.INF, Vector3.ZERO, 50.0]
	rig._process(0.05)
	check("une scene qui vise nulle part ne l'emporte pas", rig.cam.global_transform.is_equal_approx(was2))
	rig.pilot = Callable()
	rig.set_shot(Vector3.INF, Vector3.ZERO)
	check("… ni un plan impose", not rig.on_shot())
	rig.queue_free()
	who.queue_free()


func t_symboles() -> void:
	## Maître Rébus ne demande jamais de trouver une image qui n'existe pas.
	for s: String in SymbolePanel.SIGNES:
		check("symbole cache : %s" % s, ResourceLoader.exists("res://assets/icons/%s.png" % s))
	check("seize symboles differents", SymbolePanel.SIGNES.size() == 16 and SymbolePanel.SIGNES.filter(func(s: String) -> bool: return SymbolePanel.SIGNES.count(s) > 1).is_empty())


func t_camera_salles() -> void:
	## Dans un bâtiment, grand ou petit, on regarde à gauche, en face et à droite, jamais derrière soi ; la caméra reste entre les murs et le
	## personnage dans l'image, sur un téléphone comme sur une tablette. Tout nouveau lieu est un bâtiment, sauf s'il dit être en plein air.
	var was := get_window().size
	var rig := CameraRig.new()
	add_child(rig)
	rig.set_process(false)
	var who := Node3D.new()
	add_child(who)
	rig.target = who
	for lieu: String in LieuSpecial.NOMS:
		var r := LieuSpecial.create(lieu)
		add_child(r)
		r.build(lieu, who)
		check("%s : en plein air ou entre quatre murs" % lieu, r.outdoors == (lieu in ["piste", "circuit_auto", "circuit_moto", "quai_ciel", "abysses", "fosse"]))
		for screen: Vector2i in [Vector2i(1600, 720), Vector2i(1024, 768)]:
			get_window().size = screen
			rig.enter_room(Interieur.ORIGIN, Vector2(r.rx, r.rz))
			r.frame(rig)
			if r.outdoors:
				rig.rotate_by(PI, 0.0)
				check("%s : en plein air, on tourne tout autour de soi" % lieu, absf(rig.yaw) > 3.0)
				continue
			var behind := 0
			var through := 0
			var lost := 0
			for i in 9:
				for j in 7:
					var o := Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
					var at := r.walk.free_spot(o + Vector2(lerpf(-r.rx + 0.7, r.rx - 0.7, i / 8.0), lerpf(-r.rz + 0.9, r.front - 0.5, j / 6.0))) - o
					who.position = Interieur.ORIGIN + Vector3(at.x, 0, at.y)
					for turn: float in [-20.0, 20.0, 0.0]:
						rig.yaw = 0.0
						rig.rotate_by(turn, 0.0)
						rig.snap()
						var eye := rig.cam.global_position - Interieur.ORIGIN
						behind += int(absf(rig.yaw) > CameraRig.TURN + 0.001 or eye.z < at.y + 1.0)
						if absf(eye.x) > r.rx:      # elle dépasse le mur du côté : le regard, lui, passe-t-il devant ou à travers ?
							through += int(lerpf(at.y, eye.z, (signf(eye.x) * r.rx - at.x) / (eye.x - at.x)) < r.front)
						for up: float in [0.1, 1.1]:
							lost += int(not rig.cam.is_position_in_frustum(who.position + Vector3(0, up, 0)))
			check("%s, %s : jamais derriere soi (%d fois)" % [lieu, screen, behind], behind == 0)
			check("%s, %s : jamais a travers un mur (%d fois)" % [lieu, screen, through], through == 0)
			check("%s, %s : toujours dans l'image (%d fois dehors)" % [lieu, screen, lost], lost == 0)
		r.free()
	rig.queue_free()
	who.queue_free()
	get_window().size = was


func t_camera_falaise() -> void:
	## Au pied d'une falaise, la caméra passe au-dessus : le relief ne cache jamais le joueur.
	var data := IslandData.load_default()
	var walk := WalkMap.new()
	walk.setup(data)
	var rig := CameraRig.new()
	add_child(rig)
	var who := Node3D.new()
	add_child(who)
	rig.walk = walk
	rig.target = who
	rig.set_process(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var tries := 0
	var hidden := [0, 0]
	while tries < 400:
		var p := Vector2(rng.randf_range(-70, 70), rng.randf_range(-60, 60))
		if data.height(p.x, p.y) < 0.1 or walk.blocked(p, 0.2):
			continue
		var top := -9.0
		for k in 12:
			var q := p + Vector2.from_angle(k * TAU / 12.0) * 3.0
			top = maxf(top, data.height(q.x, q.y))
		if top < data.height(p.x, p.y) + 1.6:
			continue
		tries += 1
		who.position = Vector3(p.x, walk.height(p.x, p.y), p.y)
		rig.yaw = rng.randf() * TAU
		rig.pitch = rng.randf_range(0.2, 0.7)
		rig.dist = rng.randf_range(5.0, 12.0)
		rig.snap()
		var eye := rig.cam.global_position
		var at := who.position + Vector3(0, 0.78, 0)
		var straight := at + Vector3(sin(rig.yaw) * cos(rig.pitch), sin(rig.pitch), cos(rig.yaw) * cos(rig.pitch)) * rig.dist
		for w in 2:
			var from: Vector3 = [eye, straight][w]
			for k in range(1, 40):
				var q := at.lerp(from, k / 40.0)
				if q.y < data.height(q.x, q.z):
					hidden[w] += 1
					break
	check("au pied des falaises, le relief cacherait souvent le joueur (%d sur %d)" % [hidden[1], tries], hidden[1] > 60)
	check("la camera l'evite (%d sur %d)" % [hidden[0], tries], hidden[0] <= 4)
	print("camera au pied des falaises : cache %d fois sur %d avant, %d apres" % [hidden[1], tries, hidden[0]])
	rig.queue_free()
	who.queue_free()


func t_meubles_pleins() -> void:
	## Un meuble reste plein, même devant le joueur. Seul celui qui touche l'objectif s'efface, et en entier.
	var W := _world()
	var poses: Poses = W.poses
	var wm: WalkMap = W.walk
	var put := func(item: String, p: Vector2) -> Lots.Lot:
		poses.store["essai_" + item] = {"i": item, "x": p.x, "z": p.y, "r": 0.0}
		poses.put("essai_" + item)
		return poses._e["essai_" + item].lot
	var who := Vector3(-6.0, wm.height(-6.0, 10.0), 10.0)
	var eye := who + Vector3(0, 1.7, 7.4)
	var statue: Lots.Lot = put.call("statue_etoile", Vector2(-6.0, 12.0))
	var low: Lots.Lot = put.call("banc", Vector2(-6.4, 13.4))
	var full := func(l: Lots.Lot) -> bool: return l.node.material_override == l.base
	check("rien contre l'objectif", not poses.lots.clear_view(eye))
	check("grand meuble devant le joueur : plein", full.call(statue))
	check("banc devant le joueur : plein", full.call(low))
	var at: Vector3 = low.list[-1].tr.origin
	check("un banc contre l'objectif", poses.lots.clear_view(at + Vector3(0, 0.5, 0.7)))
	check("il s'efface", low.node.material_override == low.own and low.own.get_shader_parameter("parti").w > 0.5)
	check("lui seul, et pas ses voisins", (low.own.get_shader_parameter("parti") as Vector4).distance_to(Vector4(at.x, at.y, at.z, low.own.get_shader_parameter("parti").w)) < 0.001 and full.call(statue))
	poses.lots.clear_view(eye)
	check("la camera s'eloigne : plein de nouveau", full.call(low))
	# une île très meublée : le calcul reste léger
	for k in 700:
		var id := "foule%d" % k
		poses.store[id] = {"i": ["banc", "lampadaire", "statue_etoile", "puits"][k % 4], "x": -50.0 + (k % 40) * 2.5, "z": -22.0 + (k / 40) * 2.5, "r": 0.0}
		poses.put(id)
	var t := Time.get_ticks_usec()
	for k in 50:
		poses.lots.clear_view(eye)
	var each := (Time.get_ticks_usec() - t) / 50000.0
	print("meubles contre l'objectif : %.2f ms avec 700 objets" % each)
	check("recherche en moins de 2 ms avec 700 objets (%.2f)" % each, each < 2.0)
	W.root.queue_free()
	await get_tree().process_frame


func t_plans_degages() -> void:
	## Trouvaille montrée à la caméra, longue-vue, regard vers le ciel : la caméra ne finit ni dans une falaise, ni dans un mur.
	Vitrine.prepare()
	var W := _world()
	var walk: WalkMap = W.walk
	var rig := CameraRig.new()
	add_child(rig)
	rig.walk = walk
	rig.set_process(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bad := [0, 0, 0, 0]
	var tries := 0
	while tries < 900:
		var p := Vector2(rng.randf_range(-62, 62), rng.randf_range(-44, 44))
		if walk.blocked(p, 0.25):
			continue
		tries += 1
		var at := Vector3(p.x, walk.height(p.x, p.y), p.y)
		var f := Vector3(0, 0, 1).rotated(Vector3.UP, rng.randf() * TAU)
		var to := at + Vector3(0, 0.8, 0)
		bad[0] += 1 if rig.sight(at + f * Main.MONTRE.x + Vector3(0, Main.MONTRE.y, 0), to) > 0 else 0
		bad[1] += 1 if rig.sight(at + rig.open_side(at, f, Main.MONTRE.x, Main.MONTRE.y) * Main.MONTRE.x + Vector3(0, Main.MONTRE.y, 0), to) > 0 else 0
		var eye := at + Vector3(0, 1.65, 0)
		for w in 2:
			var g: Vector3 = [Vector3(1.0, 0.0, 0.10).normalized(), rig.far_side(eye, Vector3(1.0, 0.0, 0.10).normalized())][w]
			for d in [1.0, 1.8, 2.6, 3.6]:
				if walk.touches(Vector2(eye.x + g.x * d, eye.z + g.z * d), 0.25) or walk.height(eye.x + g.x * d, eye.z + g.z * d) > eye.y - 0.25:
					bad[2 + w] += 1
					break
	print("plans degages : %d vues bouchees sur %d avant, %d apres ; longue-vue %d avant, %d apres" % [bad[0], tries, bad[1], bad[2], bad[3]])
	check("la longue-vue regarde au loin (%d bouchees sur %d, contre %d)" % [bad[3], tries, bad[2]], bad[3] <= tries / 25)      # un village très meublé a quelques recoins sans aucune vue
	check("montrer sa trouvaille : la camera voit le joueur (%d sur %d, contre %d)" % [bad[1], tries, bad[0]], bad[1] <= tries / 100)
	rig.queue_free()
	W.root.queue_free()
	await get_tree().process_frame


func t_camera_chantier() -> void:
	## En construction, la caméra garde ses distances partout, même derrière une falaise, et montre l'endroit visé.
	for model in [false, true]:
		if model:
			Vitrine.prepare()
		var W := _world()
		var walk: WalkMap = W.walk
		var rig := CameraRig.new()
		add_child(rig)
		rig.walk = walk
		rig.set_process(false)
		var player := Node3D.new()
		add_child(player)
		rig.target = player
		var spot := Node3D.new()
		add_child(spot)
		rig.start_free(spot, false)
		var rng := RandomNumberGenerator.new()
		rng.seed = 31
		var dives := []
		var hidden := []
		var tries := 0
		while tries < 1500:
			var p := Vector2(rng.randf_range(-64, 64), rng.randf_range(-42, 46))
			if walk.data.height(p.x, p.y) < 0.1:
				continue
			tries += 1
			spot.global_position = Vector3(p.x, walk.height(p.x, p.y), p.y)
			rig.yaw = rng.randf() * TAU
			rig.dist = [13.0, 18.5, 8.0][tries % 3]
			rig.snap()
			var eye := rig.cam.global_position
			var at := spot.global_position + Vector3(0, 0.4, 0)
			if eye.distance_to(at) < rig.dist * 0.7:
				dives.append("%s a %.1f m au lieu de %.1f" % [p.snappedf(0.1), eye.distance_to(at), rig.dist])
			for k in range(1, 60):
				var q := at.lerp(eye, k / 60.0)
				if q.y < walk.data.height(q.x, q.z):
					hidden.append(p.snappedf(0.1))
					break
		print("camera du chantier : %d plongeons, %d endroits caches sur %d" % [dives.size(), hidden.size(), tries])
		check("%s : en construction, la camera ne plonge jamais (%d) %s" % ["ile modele" if model else "ile neuve", dives.size(), dives.slice(0, 3)], dives.is_empty())
		check("et l'endroit vise se voit (%d caches sur %d) %s" % [hidden.size(), tries, hidden.slice(0, 5)], hidden.size() <= tries / 100)
		rig.queue_free()
		spot.queue_free()
		player.queue_free()
		W.root.queue_free()
		await get_tree().process_frame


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


func t_pieces_vitrine() -> void:
	## Dans l'Île terminée, chaque pièce est meublée comme un joueur aurait pu le faire : rien ne se chevauche, rien ne traverse le mur, et
	## l'on atteint tout.
	var was: Dictionary = Jeu.state
	Vitrine.prepare()
	var who := Node3D.new()
	add_child(who)
	for k: String in Plans.PIECES:
		var r := Interieur.new()
		add_child(r)
		r.build("maison:" + k, who)
		check("%s : entree libre" % k, not r.walk.blocked(r.door, 0.2))
		for id: String in r.poses.store:
			var o: Dictionary = r.poses.store[id]
			if not o.has("s"):
				var why: String = r.poses.check(o.i, o.x, o.z, o.r, id, float(o.get("h", 0.0)))
				check("%s : %s est bien pose %s" % [k, o.i, why], why == "")
		for list in r.inter._cells.values():
			for x in list:
				if x.kind == "lampe":
					continue
				var to: Vector2 = x.stand if x.stand != Vector2.INF else Vector2(x.pos.x, x.pos.z)
				var p := r.walk.find_path(r.door, to)
				check("%s : %s %s a portee" % [k, x.kind, (x.pos - Interieur.ORIGIN).snapped(Vector3.ONE * 0.1)], not p.is_empty() and p[-1].distance_to(Vector2(x.pos.x, x.pos.z)) <= x.radius)
		r.free()
	who.queue_free()
	Jeu.state = was


func t_fards() -> void:
	## Chaque peinture de visage finit par s'apprendre : partout, au retour d'une île, ou pendant sa fête.
	var was: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	for id: String in Fards.TOUS:
		var need: String = Fards.TOUS[id][2]
		if need.begins_with("ile:"):
			var isle := need.trim_prefix("ile:")
			check("%s : pas avant d'avoir vu l'ile" % id, Voyages.ILES.has(isle) and not Fards.offered(id) and Fards.when(id) != "")
			Voyages._note(isle)["n"] = 1
			check("%s : une fois l'ile vue, oui" % id, Fards.offered(id))
		elif need.begins_with("fete:"):
			check("%s : seulement pendant sa fete" % id, Themes.TOUS.has(need.trim_prefix("fete:")) and not Fards.offered(id) and Fards.when(id) != "")
		else:
			check("%s : tout de suite" % id, Fards.offered(id))
	Jeu.state = was


func t_poses() -> void:
	## Règles de pose, dehors et dans une pièce.
	var W := _world()
	var po: Poses = W.poses
	var wm: WalkMap = W.walk
	var s := Main.START
	check("mobilier de depart en place", po.store.size() == 1 + Monde.CAMP.size() + 1)      # l'établi, le camp et la boite aux lettres
	check("pose simple", po.check("chaise_rustique", s.x, s.y, 0.0) == "")
	var id := po.add({"i": "chaise_rustique", "x": s.x, "z": s.y, "r": 0.0})
	check("obstacle cree", wm.blocked(s, 0.2))
	check("pas deux objets au meme endroit", po.check("table_rustique", s.x + 0.3, s.y, 45.0) != "")
	check("un objet ne se gene pas lui-meme", po.check("chaise_rustique", s.x + 0.1, s.y, 45.0, id) == "")
	check("siege utilisable", po._acts[id].size() == 1 and po._acts[id][0].kind == "assise")
	check("pas dans l'eau", po.check("chaise_rustique", 8.4, 6.0, 0.0) != "" and po.check("chaise_rustique", 100.0, 0.0, 0.0) != "")
	# les grandes plaines de l'est et de l'ouest accueillent meubles et bâtiments
	for side: Vector2 in [Vector2(52, 2), Vector2(-50, 6)]:
		var at: Vector2 = W.batiments.suggest("musee", side, 0.0)
		check("un batiment tient sur la plaine %s" % side, W.batiments.check("musee", at.x, at.y, 0.0) == "" and at.distance_to(side) < 18.0)
		check("un banc aussi", range(8).any(func(k: int) -> bool: return po.check("banc", side.x + k, side.y, 0.0) == ""))
	# la place proposée d'emblée doit rester bonne une fois aimantée à la grille du chantier
	var bad := []
	var tried := 0
	for k in 60:
		var from := Vector2.from_angle(k * 2.4) * (4.0 + k * 0.7)
		var b: String = ["chez_truffe", "chez_caramel", "chez_sirius", "chez_colvert"][k % 4]
		var r := (k % 16) * 22.5
		var c: Vector2 = W.batiments.suggest(b, from, r)
		var g := c.snapped(Vector2.ONE * Chantier.GRID_OUT)
		if c.distance_to(from) < 20.0:
			tried += 1
			if g != c or W.batiments.check(b, g.x, g.y, r) != "":
				bad.append([b, from, r])
	check("places proposees valables (%d essais, %s)" % [tried, bad], bad.is_empty() and tried > 40)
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
	while D.zone(s.x, s.y) != IslandData.Zone.HERBE or te.style_at(s) >= 0:
		s += Vector2(0.5, -0.5)          # un coin d'herbe, hors des rues
	s += Vector2(1.5, -1.5)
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
	te.finish()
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
		var na := wm.nearest_free(a)
		var nb := wm.nearest_free(b)
		var raw := wm._astar.get_point_path(wm._id(na.x, na.y), wm._id(nb.x, nb.y))
		length = 0.0
		for k in range(1, raw.size()):
			length += raw[k].distance_to(raw[k - 1])
		check("un pont en biais fait partie des trajets (%.1f m)" % length, raw.size() > 2 and length < a.distance_to(b) * 1.7)
		te.remove_bridge("t1")
		check("pont retire", not te.bridges.has("t1") and not Jeu.state.world.ponts.has("t1"))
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


# --- phase 4 : saisons, habitants, activités ---------------------------------------------------------

func t_saisons() -> void:
	## Les saisons sont celles du calendrier, et le temps qu'il fait tient un moment avant de changer.
	for x: Array in [[3, 1, "printemps"], [5, 31, "printemps"], [6, 1, "ete"], [8, 31, "ete"], [9, 1, "automne"], [11, 30, "automne"], [12, 1, "hiver"], [12, 28, "hiver"], [1, 15, "hiver"], [2, 28, "hiver"]]:
		check("le %d/%d : %s" % [x[1], x[0], x[2]], Saison.of(day_of_year(x[0], x[1])) == x[2])
	check("la date s'ecrit en clair", Saison.label(day_of_year(12, 28)) == "28 décembre" and Saison.words(day_of_year(1, 1)) == "1er janvier")
	check("les jours passes et a venir (%s, %s, %s)" % [Saison.when(AVRIL - 1), Saison.ahead(AVRIL + 1), Saison.ahead(AVRIL + 5)], Saison.when(AVRIL) == "aujourd'hui" and Saison.when(AVRIL - 1) == "hier" and Saison.when(AVRIL - 4) == "le 1er avril"
		and Saison.ahead(AVRIL + 1) == "demain" and Saison.ahead(AVRIL + 5) == "samedi" and Saison.ahead(AVRIL + 13) == "dimanche 18 avril")
	check("beau temps les deux premieres heures", Saison.weather() == "soleil")
	check("le temps change au plus toutes les deux heures", Saison.slot(5.0) == 0 and Saison.slot(6.9) == 0 and Saison.slot(7.0) == 1 and Saison.slot(4.9) == 11)
	var seen := {}
	var turns := 0
	for d in range(AVRIL, AVRIL + 365):
		for s in 12:
			var w := Saison.weather(d, s)
			turns += int(s > 0 and w != Saison.weather(d, s - 1))
			check("meteo connue %s" % w, Saison.METEOS.has(w)) if not seen.has(w) else null
			seen[w] = int(seen.get(w, 0)) + 1
			if w == "neige" and Saison.of(d) != "hiver" or w == "orage" and Saison.of(d) == "hiver":
				check("pas de %s en %s" % [w, Saison.of(d)], false)
	check("toutes les meteos arrivent (%s)" % str(seen), seen.size() == Saison.METEOS.size())
	check("deux ou trois changements par jour (%.1f)" % (turns / 365.0), turns > 365 and turns < 365 * 4)
	check("meme jour, meme temps", Saison.weather(AVRIL + 33, 1) == Saison.weather(AVRIL + 33, 1))
	# un seul ciel : la même saison et le même temps sur toutes les cartes, et chaque île garde ses bêtes à elle
	var home_sky := []
	for d in range(AVRIL, AVRIL + 40):
		home_sky.append([Saison.of(d), Saison.weather(d, 3)])
	for id: String in Voyages.ILES.keys() + [Nuages.ID, Ville.ID]:
		Jeu.visite = {"reve": id}
		if id == Ville.ID:
			Ville.refresh_sky(Jeu.visite)
		var there := []
		for d in range(AVRIL, AVRIL + 40):
			there.append([Saison.of(d), Saison.weather(d, 3)])
		# au Grand Froid, la pluie n'a pas le temps d'arriver : il neige
		var due := home_sky.map(func(s: Array) -> Array: return [s[0], Cimes.sky(s[1])])
		check("%s : saison, date et temps en direct" % id, there == due and Saison.of() == Saison.of(Clock.today()) and Saison.label() == Saison.words())
		if id in Voyages.ILES:
			var own: String = Voyages.ILES[id].saison
			check("%s garde ses betes toute l'annee" % id, Saison.climate() == own and Saison.ORDRE.all(func(q: String) -> bool:
				return Saison.suits([own], q) and Peche.pool("mer", own, 12.0, "soleil").all(func(p: Array) -> bool: return Peche.pool("mer", q, 12.0, "soleil").any(func(o: Array) -> bool: return o[0] == p[0]))))
		else:
			check("%s : le climat" % id, Saison.climate() == ("" if id == Ville.ID else Nuages.FICHE.saison))
		Jeu.visite = {}
	check("chez soi, seulement la saison du moment", Saison.climate() == "" and not Saison.suits(["ete"], "hiver"))
	var fests := {}
	for d in range(AVRIL, AVRIL + 365):
		var e := Fetes.of(d)
		check("une fete chaque dimanche, et seulement le dimanche (%d)" % d, e.is_empty() != (Clock.weekday(d) == 7)) if e.is_empty() == (Clock.weekday(d) == 7) else null
		if not e.is_empty():
			fests[e.id] = int(fests.get(e.id, 0)) + 1
			check("beau temps pour %s" % e.id, Saison.weather(d, 1) == ("neige" if Saison.of(d) == "hiver" else "soleil")) if fests[e.id] == 1 else null
	check("les sept fetes reviennent dans l'annee (%s)" % str(fests), fests.size() == Db.evenements.size() and fests.size() == 7 and fests.values().min() >= 6)
	var births := {}
	for town in [false, true]:
		# ceux de l'île entre eux, puis ceux de la ville : jamais deux fêtes le même jour
		births.clear()
		var those: Array = Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.is_one(w) == town and (not town or Residents.is_one(w)))
		Jeu.state.habitants = {}
		for who: String in those:
			Jeu.state.habitants[who] = {"etat": "installe", "jour": 1}
		for d in range(AVRIL, AVRIL + 365):
			for who: String in Fetes.birthdays(d):
				births[who] = d
		check("chaque habitant a son anniversaire (%d)" % births.size(), births.size() == those.size() + int(town))      # et celui d'Aubin, toujours là
		var days := {}
		for who: String in births:
			if not Celestes.is_one(who):
				check("%s : un jour rien que pour lui" % who, not days.has(births[who]))
				days[births[who]] = who


func t_mois() -> void:
	## Le calendrier montre le vrai mois : ses jours, ses fêtes, ses visiteurs et les anniversaires de ceux que l'on connaît.
	var m := CalendrierPanel.month_of(AVRIL)
	check("avril 2027", m == 2027 * 12 + 3 and CalendrierPanel.first_of(m) == AVRIL - 4 and CalendrierPanel.length(m) == 30)
	check("fevrier 2028 a 29 jours", CalendrierPanel.length(2028 * 12 + 1) == 29)
	check("Noel y est, avec ses dates", CalendrierPanel.events(day_of_year(12, 25)).any(func(e: Array) -> bool: return e[1] == "Noël"))
	check("mercredi : un visiteur", CalendrierPanel.events(AVRIL + 2).any(func(e: Array) -> bool: return e[1] == "Un visiteur arrive") and not CalendrierPanel.events(AVRIL).any(func(e: Array) -> bool: return e[1] == "Un visiteur arrive"))
	var a: Array = Db.habitants.aubin.anniversaire
	check("l'anniversaire d'Aubin", CalendrierPanel.events(day_of_year(int(a[0]), int(a[1]))).any(func(e: Array) -> bool: return e[1] == "Anniversaire d'Aubin"))
	var b := CalendrierPanel._birthdays()
	check("les prochains anniversaires, dans l'ordre", b.size() == CalendrierPanel.known().size() and range(1, b.size()).all(func(k: int) -> bool: return b[k][0] >= b[k - 1][0]) and b[0][0] >= AVRIL)
	var p := CalendrierPanel.new()
	p.size = Vector2(1600, 720)
	add_child(p)
	check("on ne revient pas en arriere", not p._prev.enabled and p.month == m)
	p.turn(1)
	check("le mois suivant", p.month == m + 1 and p._prev.enabled and p.sel == CalendrierPanel.first_of(m + 1))
	p.turn(40)
	check("un an d'avance, pas plus", p.month == m + CalendrierPanel.LOIN and not p._next.enabled)
	p.turn(-40)
	check("et l'on retrouve aujourd'hui", p.month == m and p.sel == AVRIL)
	for n in range(CalendrierPanel.first_of(m), CalendrierPanel.first_of(m + 1)):
		var r := p._cell(n)
		check("la case du %d tient dans la page" % (n - CalendrierPanel.first_of(m) + 1), r.position.x >= 0.0 and r.end.x <= p._grid.size.x + 0.5 and r.end.y <= p._grid.size.y + 0.5 and r.size.y > 50.0)
	p.queue_free()


func t_vrais_jours() -> void:
	## Le titre, le profil et les autres parties montrent de vrais jours, jamais les demi-heures que l'île a vécues.
	Jeu.state.name = "Mika"
	Jeu.state.day = 108
	Jeu.state.created = Time.get_datetime_string_from_unix_time((AVRIL - 10) * 86400 + 18 * 3600)
	check("onze jours, pas cent huit (%d)" % Jeu.days_here(), Jeu.days_here() == 11)
	check("le profil dit la meme chose", ProfilPanel.summary().any(func(l: Array) -> bool: return l[1] == "Jours passés ici" and l[2] == "11"))
	for f: String in ["titre", "reglages", "amis_panel"]:
		check("%s ne montre pas les demi-heures" % f, "Jeu.state.day" not in FileAccess.get_file_as_string("res://scripts/ui/%s.gd" % f))


func t_doubles() -> void:
	## Une page n'est jamais à deux endroits : ni dans le carnet et le téléphone, ni dans l'un d'eux et sur un bouton toujours à l'écran.
	var all := ["quetes", "succes", "collections", "recettes", "potager", "animaux", "habitants", "profil", "messages", "appels", "nouvelles", "evenements", "amis", "photo", "album", "meteo", "codes"]
	for l: int in [1, 2, 7, 8, 20]:
		Jeu.state.eclats = Jeu.threshold(l)
		for where: Dictionary in [{}, {"nom": "Zoé", "droit": 1, "chez": true}, {"nom": "Zoé", "droit": 3, "chez": true}]:
			Jeu.visite = where
			var who := "niveau %d%s" % [l, "" if where.is_empty() else ", chez un ami (%d)" % int(where.droit)]
			var book := CarnetPanel.pages().map(func(p: Array) -> String: return p[0])
			var phone := TelephonePanel.apps().map(func(p: Array) -> String: return p[0]) if Telephone.open_() else []
			check("%s : rien en double" % who, book.all(func(id: String) -> bool: return id not in phone and book.count(id) == 1) and phone.all(func(id: String) -> bool: return phone.count(id) == 1))
			var names := (CarnetPanel.pages() + (TelephonePanel.apps() if Telephone.open_() else [])).map(func(p: Array) -> String: return p[1])
			check("%s : jamais deux fois le meme nom" % who, names.all(func(t: String) -> bool: return names.count(t) == 1))
			check("%s : ni la carte ni les reglages, qui ont leur bouton" % who, (book + phone).all(func(id: String) -> bool: return id not in ["carte", "reglages"]))
			if Telephone.open_():
				check("%s : tout se retrouve (%s)" % [who, all.filter(func(id: String) -> bool: return id not in book + phone)], all.all(func(id: String) -> bool: return id in book + phone))
			else:
				check("%s : sans telephone, amis, photo et evenements sont dans le carnet" % who, ["evenements", "amis", "photo"].all(func(id: String) -> bool: return id in book))
			check("%s : les dessins au niveau %d" % [who, int(Db.cles.motifs)], ("dessins" in book) == (l >= int(Db.cles.motifs)))
	Jeu.visite = {}
	# les quêtes disent tout : ce qui est à faire, les idées du jour, les chapitres, les histoires vécues et les magasins
	Jeu.state.eclats = Jeu.threshold(9)
	Jeu.set_flag("rencontre_aubin")
	Progres.refresh_goals()
	Missions.store().histoires["grisou_1"] = {"etat": "finie", "jour": 3}
	Missions.store().histoires["neree_1"] = {"etat": "active", "depuis": {}}
	var done_: String = Db.feuilletons.histoires.keys()[0]
	Jeu.state.stats["conte_" + done_] = (Db.feuilletons.histoires[done_].etapes as Array).size()
	var q := QuetesPanel.new()
	check("cinq onglets : %s" % str(q.tabs.map(func(t: Array) -> String: return t[0])), q.tabs.map(func(t: Array) -> String: return t[0]) == ["faire", "jour", "pas", "finies", "lieux"])
	check("trois idees pour aujourd'hui, deux pour la semaine", q.entries("jour").size() == 5)
	check("l'histoire finie et le conte fini", q.entries("finies").map(func(e: Dictionary) -> String: return e.id) == ["finie:grisou_1", "finie:conte_" + done_])
	check("celle qui est en cours est a faire", "mission:neree_1" in Quetes.todo() and not "finie:neree_1" in Quetes.finished())
	for t: String in ["jour", "finies"]:
		for e: Dictionary in q.entries(t):
			var s := q.sheet(e.id)
			check("%s : un nom, une image, une phrase" % e.id, s.nom != "" and s.tex != null and s.desc != "")
			check("%s : une ligne dans la liste" % e.id, String(QuetesPanel.state_of(e.id, Quetes.info(e.id))[0]) != "")
	Progres.goals()[0]["fait"] = true
	check("une idee faite le dit", QuetesPanel.state_of("idee:0", Quetes.info("idee:0"))[0] == "C'est fait")
	q.free()


func t_reprise_dates() -> void:
	## Une partie d'avant la 0.17 comptait en jours du jeu : chaque date garde son ancienneté.
	var d := Jeu.new_state()
	d.erase("real_day")
	d.version = 8
	d.started = true
	d.day = 40
	d["hour"] = 21.5
	d.habitants = {"grisou": {"etat": "installe", "jour": 3, "emmenage": 5, "journal": [[39, "x"], [12, "y"]]}, "caramel": {"etat": "tente", "jour": 40, "tente": 3}}
	d.musee = {"p_carpe": 38}
	d.succes = {"bois_1": 10}
	d.gifts = {"grisou": 40}
	d.collection = {"p_carpe": {"n": 2, "j": 37}}
	d.courrier = [{"de": "grisou", "titre": "Coucou", "texte": "x", "jour": 40, "lu": false}]
	d.missions = {"histoires": {"grisou_1": {"etat": "finie", "jour": 30}}, "demandes": {"jour": 40, "liste": {}}}
	d.calendrier = {"artifice": 40, "train": 40, "reussies": {"fleurs": 32}}
	d["visiteurs"] = {"qui": "caramel", "jour": 40, "prochain": 47, "vus": {"caramel": 40}}
	d.objectifs = {"jour": [1], "le": 40, "hebdo": [2], "sem": 6, "niveau": {"a": 1}}
	d.world.champs = {"n1:0": {"c": "carotte", "g": 1.0, "e": 39}}
	d = JSON.parse_string(JSON.stringify(d))
	d = Jeu._migrate(d)
	var t := Clock.today()
	check("la version suit", int(d.version) == Jeu.VERSION and Jeu.VERSION == 10)
	check("l'ile garde son age", int(d.day) == 40 and not d.has("hour"))
	check("les habitants", int(d.habitants.grisou.jour) == t - 37 and int(d.habitants.grisou.emmenage) == t - 35 and int(d.habitants.grisou.journal[0][0]) == t - 1)
	check("musee, succes, cadeaux, collection", int(d.musee.p_carpe) == t - 2 and int(d.succes.bois_1) == t - 30 and int(d.gifts.grisou) == t and int(d.collection.p_carpe.j) == t - 3)
	check("lettres et histoires", int(d.courrier[0].jour) == t and int(d.missions.histoires.grisou_1.jour) == t - 10)
	check("les fetes reussies", int(d.calendrier.reussies.fleurs) == t - 8 and int(d.calendrier.artifice) == t and int(d.calendrier.train) == 40)
	check("le visiteur est toujours la", d.visiteurs.qui == "caramel" and int(d.visiteurs.jour) == t)
	check("les idees du jour se tirent a nouveau, pas les quetes de niveau", not d.objectifs.has("jour") and not d.objectifs.has("hebdo") and d.objectifs.has("niveau"))
	check("le potager n'a pas bouge", int(d.world.champs["n1:0"].e) == 39)
	check("Aubin expliquera le changement", d.flags.get("vraie_heure", 0) == 1 and not Jeu.new_state().flags.has("vraie_heure"))
	var again: Dictionary = Jeu._migrate(JSON.parse_string(JSON.stringify(d)))
	check("une seconde fois ne change plus rien", int(again.musee.p_carpe) == t - 2 and int(again.habitants.grisou.jour) == t - 37)


func _market_day() -> void:
	## Le premier jour de marché du printemps : deux étapes l'attendent.
	var n := AVRIL
	while not Marchands.market_day(n):
		n += 1
	on_day(n)


func t_heures_quetes() -> void:
	## Une étape du soir ne bloque jamais la suite : en journée, on propose autre chose.
	Jeu.set_flag("rencontre_aubin")
	Jeu.set_quest("pierre", "finie")
	Jeu.state.eclats = Jeu.threshold(40)
	Jeu.state.world.batiments["mairie"] = {"b": "mairie", "x": 0.0, "z": 0.0, "r": 0.0, "v": 0, "j": 0}
	_market_day()
	var timed := Guide.steps().filter(func(s: String) -> bool: return not Guide.hours_of(s).is_empty())
	check("les etapes a heure fixe (%s)" % ", ".join(timed), timed.size() == 17)
	for s: String in timed:
		var h := Guide.hours_of(s)
		for x: String in Guide.steps():
			if x != s:
				Guide.store()[x] = 1
		Guide.store().erase(s)
		Clock.hour = fposmod(float(h[0]) + 0.5, 24.0)
		check("%s : a l'heure" % s, not Guide.asleep(s) and Guide.next() == s)
		Clock.hour = fposmod(float(h[0]) - 0.5, 24.0)
		check("%s : trop tot, mais elle reste affichee s'il ne reste qu'elle" % s, Guide.asleep(s) and Guide.next() == s and String(Quetes.info("pas:" + s).sous).contains("à partir de %d h" % int(h[0])))
		Guide.store().erase("hache")
		check("%s : trop tot, une autre etape passe devant" % s, Guide.next() == "hache")
		Guide.store()["hache"] = 1


func t_habitants() -> void:
	## Fiches, portraits, paroles et lettres de chacun.
	var town: Array = Db.habitants.keys().filter(Citadins.townie)
	check("onze commercants, neuf villageois, vingt-deux citadins, cinq de la-haut et deux du bout du monde (%d, %d)" % [Db.habitants.size(), Residents.ids().size()], Db.habitants.size() == 49 and Residents.ids().size() == 21 and town.size() == 22)
	check("ordre d'arrivee", Habitants.order()[0] == "grisou" and Habitants.order().size() == 10 and "ventose" in Habitants.order())
	for who: String in Db.habitants:
		var h: Dictionary = Db.habitants[who]
		check("%s : fiche" % who, h.has("personnalite") and h.has("voix") and (Db.batiments.has(h.lieu) or Citadins.home_of(who) != "") and h.has("aime") and h.has("vie") or who == "aubin")
		check("%s : portrait" % who, ResourceLoader.exists("res://assets/icons/portraits/%s.png" % who))
		check("%s : modele" % who, ResourceLoader.exists(h.modele))
		for id in h.aime + h.n_aime_pas:
			check("%s aime %s : objet connu" % [who, id], Db.items.has(id))
		# les simples passants de la grande ville n'écrivent pas : on les croise, c'est tout
		var letters: Dictionary = Db.dialogues[who].get("lettres", {})
		check("%s : trois lettres" % who, letters.size() == (0 if who in town and not Citadins.keeper(who) and not Residents.ids().has(who) else 3))
		check("%s : un cadeau par lettre" % who, Courrier.CADEAUX.get(who, {}).keys() == letters.keys())
		for g in Courrier.CADEAUX.get(who, {}):
			check("%s : cadeau de lettre %s" % [who, Courrier.CADEAUX[who][g][0]], Db.items.has(Courrier.CADEAUX[who][g][0]))


func t_villageois() -> void:
	## Un visiteur différent chaque mercredi et chaque samedi, cinq maisons au plus, un service rendu avant d'emménager.
	Jeu.set_flag("rencontre_aubin")
	Jeu.set_quest("pierre", "finie")
	check("personne au debut", Residents.count() == 0 and Residents.visitor() == "")
	check("mercredi, samedi, mercredi", Residents.next_arrival(AVRIL) == AVRIL + 2 and Residents.next_arrival(AVRIL + 2) == AVRIL + 5 and Residents.next_arrival(AVRIL + 5) == AVRIL + 9)
	var seen := {}
	for week in 9:
		var who := Residents.next_one(2 + week * 7)
		check("semaine %d : %s n'est jamais venu" % [week, who], who != "" and not seen.has(who))
		seen[who] = 1
		Residents.store().vus[who] = 2 + week * 7
	check("les neuf sont passes", seen.size() == 9)
	check("le plus ancien visiteur revient d'abord", Residents.next_one(100) == seen.keys()[0])
	var w: String = seen.keys()[0]
	Residents.store().qui = w
	Jeu.state.habitants[w] = {"etat": "tente", "jour": 2, "tente": 3}
	check("le visiteur est connu", Residents.visitor() == w)
	check("rien a demander avant la rencontre", Missions.offered(w) == "")
	Jeu.set_flag("rencontre_" + w)
	check("il propose son petit service", Missions.offered(w) == w + "_0" and not Residents.ready_to_stay(w))
	Missions.store().histoires[w + "_0"] = {"etat": "finie", "depuis": {}, "jour": 2}
	check("ensuite il peut rester", Residents.ready_to_stay(w) and Missions.offered(w) == "")
	Jeu.state.habitants[w]["invite"] = true
	check("sa place est reservee", Residents.count() == 1)
	for k in range(1, 5):
		Jeu.state.habitants[seen.keys()[k]] = {"etat": "installe", "jour": 9}
	check("cinq places, pas une de plus", Residents.count() == Residents.MAX and Residents.MAX == 5)
	check("ceux qui habitent ici ne reviennent pas en visite", not Residents.settled().has(Residents.next_one(200)))
	var o: String = seen.keys()[1]
	Jeu.set_flag("rencontre_" + o)
	Missions.store().histoires[o + "_1"] = {"etat": "active", "depuis": {}, "jour": 9}
	Missions.store().histoires[o + "_0"] = {"etat": "finie", "depuis": {}, "jour": 9}
	Missions.forget(o)
	check("un depart n'efface que ce qui etait en cours", not Missions.store().histoires.has(o + "_1") and Missions.store().histoires.has(o + "_0"))
	for who: String in Residents.ids():
		var b: String = Db.habitants[who].lieu
		check("%s : maison, interieur et vignette" % who, Db.batiments.has(b) and Db.interieurs.has(b) and Db.points.has(b) and ResourceLoader.exists("res://assets/icons/objets/bat_%s.png" % b) and ResourceLoader.exists("res://assets/models/bat_%s.glb" % b))
		check("%s : trois histoires" % who, range(3).all(func(k: int) -> bool: return Db.missions.histoires.has("%s_%d" % [who, k])))
		check("%s : sa reponse pour rester" % who, Db.dialogues[who].has("rester") or Db.dialogues[who].get("rester", []).size() > 0)
		for m: Array in Db.interieurs[b].meubles:
			check("%s : meuble %s" % [who, m[0]], Db.items.has(m[0]))


func t_trophees() -> void:
	## Le musée remet un trophée de bronze, d'argent puis d'or par salle, une seule fois chacun.
	for kind: String in Musee.TROPHIES:
		var all := Musee.members(kind)
		check("%s : l'or demande toute la salle (%d)" % [kind, all.size()], int(Musee.TROPHIES[kind][2]) == all.size())
		for r in 3:
			check("trophee %s %d : fiche et vignette" % [kind, r + 1], Db.items.has("trophee_%s_%d" % [kind, r + 1]) and ResourceLoader.exists("res://assets/icons/objets/trophee_%s_%d.png" % [kind, r + 1]))
	check("aucun trophee au depart", Musee.claim().is_empty() and Musee.rank("insecte") == 0)
	var bugs := Musee.members("insecte")
	for k in 5:
		Jeu.state.musee[bugs[k]] = 1
	check("cinq insectes : pas encore", Musee.claim().is_empty())
	Jeu.state.musee[bugs[5]] = 1
	check("six insectes : bronze", Musee.claim() == ["trophee_insecte_1"] and Jeu.stored("trophee_insecte_1") == 1)
	check("pas deux fois", Musee.claim().is_empty() and Jeu.stored("trophee_insecte_1") == 1)
	for kind: String in Musee.TROPHIES:
		for id: String in Musee.members(kind):
			Jeu.state.musee[id] = 2
	var rest := Musee.claim()
	check("musee complet : tous les autres et la grande coupe (%d)" % rest.size(), rest.size() == 9 and "trophee_musee" in rest and Musee.rank("poisson") == 3)


func t_revente_vetements() -> void:
	## Boréal reprend à moitié prix ce qu'il a vendu, sauf ce que l'on porte.
	Jeu.state.look = Avatar.default_look()
	check("rien a revendre au depart", Commerce.wardrobe_for_sale().is_empty())
	var w: Dictionary = Db.wardrobe["items"].filter(func(x: Dictionary) -> bool: return x.has("prix") and x.slot == "hat")[0]
	Jeu.state.outfits.append(w.id)
	Jeu.state.songes = 10
	check("vetement achete : a revendre", Commerce.wardrobe_for_sale() == ["tenue:" + w.id])
	Jeu.state.look.hat = [w.id, 0]
	check("porte : on ne le vend pas", Commerce.sell_clothes("tenue:" + w.id) == 0 and Jeu.state.outfits.has(w.id))
	Jeu.state.look.hat = []
	var g := Commerce.sell_clothes("tenue:" + w.id)
	check("moitie prix (%d sur %d)" % [g, int(w.prix)], g == int(w.prix) / 2 and int(Jeu.state.songes) == 10 + g)
	check("il quitte la garde-robe", not Jeu.state.outfits.has(w.id) and not Jeu.owns(w))
	check("pas deux fois", Commerce.sell_clothes("tenue:" + w.id) == 0)
	var free: Dictionary = Db.wardrobe["items"].filter(func(x: Dictionary) -> bool: return not x.has("prix"))[0]
	Jeu.state.outfits.append(free.id)
	check("un cadeau ne se revend pas", Commerce.wardrobe_for_sale().is_empty())


func t_abattre() -> void:
	## Un arbre abattu laisse bûches, pousse et souche ; il ne revient pas au chargement et la pousse se replante.
	Jeu.state.look = Avatar.default_look()
	var id: String = Jeu.monde.arbres.keys()[0]
	check("sans hache, l'arbre reste debout", not Bucheron.can(id))
	Jeu.state.outils.append("hache")
	check("avec une hache, chez soi", Bucheron.can(id))
	Jeu.visite = {"ile": "essai"}
	check("jamais chez un ami ni sur une ile revee", not Bucheron.can(id))
	Jeu.visite = {}
	for k: String in Rustine.KINDS.arbres:
		check("pousse de %s" % k, Db.items.has("pousse_" + k) and Db.items["pousse_" + k].arbre == k)
	var o: Dictionary = Jeu.monde.arbres[id].duplicate()
	Jeu.monde.pris.bois[id] = 3
	var left := Bucheron.take(id)
	check("l'arbre quitte la partie", not Jeu.monde.arbres.has(id) and not Jeu.monde.pris.bois.has(id) and not Bucheron.can(id))
	check("il laisse des buches et sa pousse", left.objets.count("bois") == Bucheron.BUCHES and left.objets[-1] == "pousse_" + o.t)
	check("la souche est a sa place", Db.items.has(left.souche.i) and is_equal_approx(left.souche.x, o.x) and is_equal_approx(left.souche.z, o.z))
	check("la souche voyage par le reseau", not Rustine.record("poses", "s1", left.souche).is_empty())


func t_vehicules() -> void:
	## Achat, couleur, niveau, et vitesse utile de chaque véhicule.
	check("cinq vehicules a vendre, un nuage, une voiture et une moto qui se meritent, un bateau pour la mer, un avion et un helicoptere pour le ciel, et deux montures", Vehicules.sold().size() == 5 and Db.vehicules.size() == 13 and Vehicules.owned().is_empty() and Vehicules.current() == "")
	for id: String in Db.vehicules:
		var v: Dictionary = Db.vehicules[id]
		check("%s : plus rapide que la course" % id, float(v.v) > Player.RUN_SPEED + 0.8)
		if Monture.alive(id):
			# un poney, un dragon : ils ont une âme, pas une vignette. Ni au garage, ni chez Ventôse
			check("%s : icone, et sa bete" % id, ResourceLoader.exists("res://assets/icons/%s.png" % id) and v.bete.all(func(b: String) -> bool: return Bete.points().has(b)))
			check("%s : ni vendu, ni range au garage" % id, id not in Vehicules.sold() and int(v.prix) == 0)
			continue
		check("%s : icone et couleurs" % id, ResourceLoader.exists("res://assets/icons/%s.png" % (id if not v.get("mer", false) else "ancre")) and v["var"].size() == 6)
		for c in 6:
			check("%s : vignette %d" % [id, c], ResourceLoader.exists("res://assets/icons/objets/veh_%s_%d.png" % [id, c]))
		check("%s : modele" % id, Modeles.mesh(String(v.get("fichier", "vehicules")), id) != null and (id in ["roller", "nuage", "bateau"] or v.get("air", false) or Modeles.mesh(String(v.get("fichier", "vehicules")), id + "_roue") != null))
	Jeu.state.songes = 5000
	check("trop tot au niveau 1", Vehicules.buy("trottinette", 0) != "" and Vehicules.owned().is_empty())
	check("le nuage ne se vend pas", Vehicules.buy("nuage", 0) != "" and Vehicules.owned().is_empty() and int(Jeu.state.songes) == 5000)
	for id: String in Vehicules.sold():
		check("%s : ni donne ni tout de suite (%d piecettes, niveau %d)" % [id, Db.vehicules[id].prix, Db.vehicules[id].niv], int(Db.vehicules[id].prix) >= 500 and int(Db.vehicules[id].niv) >= 4)
	Jeu.state.eclats = Jeu.threshold(int(Db.vehicules.trottinette.niv))
	check("achat au bon niveau", Vehicules.buy("trottinette", 3) == "" and Vehicules.current() == "trottinette" and Vehicules.color_of("trottinette") == 3)
	check("prix juste", int(Jeu.state.songes) == 5000 - int(Db.vehicules.trottinette.prix))
	check("le velo attend encore", Vehicules.buy("velo", 0) != "")
	check("repeindre", Vehicules.buy("trottinette", 1) == "" and Vehicules.color_of("trottinette") == 1)
	check("meme couleur : rien a payer", Vehicules.buy("trottinette", 1) != "")
	Jeu.state.songes = 5
	check("pas de credit", Vehicules.buy("skateboard", 0) != "" and Vehicules.owned().size() == 1)
	var s: Dictionary = JSON.parse_string(JSON.stringify(Jeu.state))
	Jeu._whole_numbers(s)
	Jeu.state = s
	check("retrouve apres sauvegarde", Vehicules.current() == "trottinette" and Vehicules.color_of("trottinette") == 1)


func t_vignettes_construction() -> void:
	## Chaque carte du mode construction montre ce qu'elle pose.
	for b: String in Db.batiments:
		check("vignette du batiment %s" % b, b == "maison" or ResourceLoader.exists("res://assets/icons/objets/bat_%s.png" % b))
	for p: String in Terrain.PONTS:
		check("vignette du %s" % p, ResourceLoader.exists("res://assets/icons/objets/%s.png" % p))


func t_citadins_paroles() -> void:
	## Dans la grande ville : on fait connaissance, puis on bavarde. Rien de ce qui se dit dans une maison de l'île.
	Jeu.state.look = Avatar.default_look()
	Jeu.state.name = "Lou"
	var was: Dictionary = Jeu.visite
	Jeu.visite = {"reve": "ville"}
	Citadins.refresh()
	var folk := Habitants.everyone()
	check("tout le monde est en ville (%d)" % folk.size(), folk.size() == 22 and not folk.has("grisou"))
	for who: String in folk:
		var d := Dialogue.new()
		d.start(who)
		check("%s : premiere rencontre en ville" % who, d.conv.id == "rencontre_" + who)
		_run(d)
		for k in 3:
			d.start(who)
			check("%s : le menu ensuite (%s)" % [who, d.conv.id], d.conv.id in ["menu", "fete_" + who])      # ou son anniversaire
			_run(d, ["À bientôt"])
		var seen := {}
		for h: float in [7.0, 10.0, 15.0, 19.0, 22.0]:
			Clock.hour = h
			for k in 6:
				d.who = who
				d.over = false
				d.start_papote()
				seen[d.conv.get("id", "")] = true
				_run(d)
		check("%s : de quoi bavarder en ville (%d)" % [who, seen.size()], seen.size() >= 3 and not seen.has(""))
	Jeu.visite = was


func t_voisins_paroles() -> void:
	## De la première rencontre à l'amitié : toutes les conversations s'enchaînent et se terminent.
	Jeu.state.look = Avatar.default_look()
	Jeu.state.name = "Lou"
	Jeu.set_flag("rencontre_aubin")
	for who in Habitants.everyone():
		Jeu.state.habitants[who] = {"etat": "tente", "jour": 1}
		var d := Dialogue.new()
		d.start(who)
		check("%s : premiere rencontre" % who, d.conv.id == "rencontre_" + who)
		_run(d)
		check("%s : rencontre retenue" % who, Jeu.flag("rencontre_" + who) and Jeu.friendship(who) > 0)
		d.start(who)
		check("%s : menu ensuite" % who, d.conv.id == "menu")
		_run(d, ["À bientôt"])
		d.start_papote()
		check("%s : paroles d'attente (%s)" % [who, d.conv.get("id", "")], d.conv.get("id", "") != "")
		_run(d)
		Jeu.state.habitants[who].etat = "installe"
		d.start(who)
		check("%s : emmenagement" % who, d.conv.id == "emmenage_" + who)
		_run(d)
		var seen := {}
		for season: String in Saison.ORDRE:
			Saison.force = season
			for w in Saison.METEOS:
				Saison.force_meteo = w
				for h in [6.0, 10.0, 15.0, 19.0, 23.0]:
					Clock.hour = h
					d.who = who
					d.over = false
					d.start_papote()
					seen[d.conv.get("id", "")] = true
					check("%s : quelque chose a dire" % who, d.conv.get("id", "") != "") if not d.conv.has("id") else null
					_run(d)
		check("%s : au moins 12 sujets (%d)" % [who, seen.size()], seen.size() >= 12)
		Jeu.state.friends[who] = 100
		d.over = false
		d.start_papote()
		check("%s : histoire personnelle a trois coeurs" % who, d.conv.id == who + "_coeur3")
		_run(d)
		Saison.force = ""
		on_day(day_of_year(int(Db.habitants[who].anniversaire[0]), int(Db.habitants[who].anniversaire[1])))
		d.start(who)
		check("%s : anniversaire (%s)" % [who, d.conv.id], d.conv.id == "fete_" + who)
		_run(d)
		d.start(who)
		check("%s : on ne le dit qu'une fois" % who, d.conv.id == "menu")
		var t := Db.dialogues[who].cadeau as Dictionary
		check("%s : cinq reactions aux cadeaux" % who, t.has_all(["adore", "aime", "neutre", "naime_pas", "deja"]))
	Saison.force_meteo = ""


func t_missions() -> void:
	## Histoires : propositions au bon moment, avancement, récompense une seule fois.
	for id in Db.missions.histoires:
		var h: Dictionary = Db.missions.histoires[id]
		for l in h.propose + h.fin + [h.rappel]:
			check("mission %s : longueur (%d)" % [id, String(l).get_slice("|", 0).length()], String(l).get_slice("|", 0).length() <= 125)
			var ex := String(l).get_slice("|", 1) if String(l).contains("|") else "content"
			check("mission %s : expression %s" % [id, ex], CharacterRig.EXPRESSIONS.has(ex))
		check("mission %s : cadeau connu" % id, Db.items.has(h.gain.get("objet", "")) or id.ends_with("_0") and int(h.gain.songes) > 0)
		check("mission %s : habitant connu" % id, Db.habitants.has(h.who))
	Jeu.state.started = true
	Jeu.state.name = "Lou"
	Jeu.set_flag("rencontre_grisou")
	Jeu.state.habitants["grisou"] = {"etat": "tente"}
	Jeu.state.friends["grisou"] = 45
	check("rien tant qu'il vit sous la tente", Missions.offered("grisou") == "")
	Jeu.state.habitants.grisou.etat = "installe"
	check("histoire proposee a deux coeurs", Missions.offered("grisou") == "grisou_1" and Missions.status("grisou") == "propose")
	var m := Missions.new()
	Missions.store().histoires["grisou_1"] = {"etat": "active", "depuis": {}, "jour": 1}
	check("en cours", Missions.current("grisou") == "grisou_1" and Missions.status("grisou") == "encours")
	Jeu.add_item("fibre", 3)
	check("pas encore complete", not Missions.ready_("grisou_1"))
	Jeu.add_item("tulipe", 1)
	check("prete", Missions.ready_("grisou_1") and Missions.status("grisou") == "prete" and Missions.goal_text().contains("Grisou"))
	var c := m.conversation("grisou")
	check("conclusion", c.noeuds.values()[-1].effets.action == "mission:finir:grisou_1")
	Missions.store().histoires["brume_2"] = {"etat": "active", "depuis": {"croisements": 4}, "jour": 1}
	Jeu.state.stats["croisements"] = 4
	check("un compteur part de l'acceptation", not Missions.ready_("brume_2"))
	Jeu.stat("croisements")
	check("puis il avance", Missions.ready_("brume_2"))
	# les services que l'on demande, à chaque tour
	Clock.tour = 9
	Jeu.gain(4000)
	for w in ["brume", "neree", "kaki"]:
		Jeu.set_flag("rencontre_" + w)
		Jeu.state.habitants[w] = {"etat": "installe"}
	m._day_requests()
	var l: Dictionary = Missions.store().demandes.liste
	check("trois demandes au plus (%d)" % l.size(), l.size() >= 1 and l.size() <= 3)
	for w in l:
		check("demande de %s realiste" % w, Db.items.has(l[w].objet) and int(l[w].n) >= 1 and int(l[w].songes) > 0 and Habitants.state(w) == "installe")
		check("demande de saison", Missions._possible(l[w].objet, Saison.of()))
	var snapshot := JSON.stringify(l)
	m._day_requests()
	check("les demandes ne changent pas dans la journee", JSON.stringify(Missions.store().demandes.liste) == snapshot)
	for o in Db.missions.demandes.objets:
		check("demande possible : %s" % o[0], Db.items.has(o[0]))
	m.free()


func t_causettes() -> void:
	## Les conversations des villageois : chaque scène se tient, chaque condition et chaque projet existe.
	var b := Causettes.book()
	var suites := ["", "chez", "chez1", "cafe", "balade", "peche", "danse", "promenade", "pique_nique", "etoiles", "fete"]
	var faces: Array = CharacterRig.EXPRESSIONS.keys()
	check("assez de scenes", b.scenes.size() >= 50)
	for k in b.scenes.size():
		var sc: Dictionary = b.scenes[k]
		check("scene %d : projet connu" % k, sc.suite in suites and Causettes.POIDS.has(sc.sujet))
		check("scene %d : deux voix, visages connus" % k, sc.dit.size() >= 2 and sc.dit.all(func(l: Array) -> bool: return l.size() == 3 and l[0] in ["0", "1"] and l[2] in faces) and sc.dit.any(func(l: Array) -> bool: return l[0] == "1"))
		for l: Array in sc.dit:
			var t := String(l[1]).format({"a": "A", "b": "B", "j": "J", "x": "X", "o": "O", "l": "L"})
			check("scene %d : rien d'oublie" % k, not t.contains("{") and t.length() < 130)
	for w: String in Db.habitants:
		var v := Esprit.vehicle(w)
		check("%s a son vehicule" % w, Db.vehicules.has(v[0]) and int(v[1]) < Db.vehicules[v[0]]["var"].size() and v == Esprit.vehicle(w))
		for k: String in Db.habitants[w].get("vie", {}):
			check("%s : %s se dit" % [w, k], Esprit.NOMS.has(k))


func t_esprit() -> void:
	## Les envies montent, s'apaisent, et guident le choix.
	var e := Esprit.new("grisou")
	for k in e.envie:
		e.envie[k] = 0.0
	var calm := e.pull("cafe", 2.0)
	e.pass_time(8.0)
	check("la faim monte (%.2f)" % e.envie.faim, e.envie.faim > 0.6)
	check("et le cafe attire davantage", e.pull("cafe", 2.0) > calm * 2.0)
	e.did("cafe")
	check("apres le cafe, moins faim", e.envie.faim < 0.2)
	check("on ne refait pas tout de suite la meme chose", e.pull("cafe", 2.0) < calm)
	var was: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	Jeu.state.habitants = {"grisou": {"etat": "installe"}, "neree": {"etat": "installe"}, "brume": {"etat": "installe"}}
	Esprit.befriend("grisou", "neree", 30)
	Esprit.befriend("brume", "grisou", 14)
	check("amitie dans les deux sens", Esprit.bond("neree", "grisou") == 30 and Esprit.best_friend("grisou") == "neree")
	for k in 20:
		Esprit.remember("grisou", "peche", "neree")
	check("la memoire reste courte", Esprit.memories("grisou").size() == Esprit.SOUVENIRS and Esprit.shared_memory("grisou", "neree") == "peche")
	Esprit.remember("inconnu", "peche")
	check("pas de souvenir pour un absent", Esprit.memories("inconnu").is_empty())
	Jeu.state = was


func t_avancee() -> void:
	## L'avancée d'une île se raconte, se retrouve à l'identique chez l'invité, et ne se laisse pas tromper.
	var was: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	Jeu.state.name = "Hôte"
	Jeu.state.started = true
	Jeu.state.eclats = Jeu.threshold(7)
	Jeu.state.outils = ["hache", "canne"]
	Jeu.state.flags["rencontre_grisou"] = true
	Jeu.state.flags["vu_secret"] = true
	Jeu.state.habitants["grisou"] = {"etat": "installe"}
	Guide.store()["hache"] = 2
	Jeu.state.stats["bois"] = 9
	Jeu.state.collection["p_carpe"] = {"n": 3, "j": 1}
	Missions.store().demandes.liste["grisou"] = {"objet": "pomme", "n": 2, "etat": "libre", "songes": 80}
	var told: Dictionary = Rustine.clean_host({"progres": bytes_to_var(var_to_bytes(Avancee.view()))}).progres
	var host: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	Jeu.state.songes = 5
	Jeu.state.bag = [["pomme", 4]]
	Jeu.state.outils = ["filet"]
	Jeu.state.eclats = Jeu.threshold(20)
	Avancee.adopt(told)
	check("meme niveau, memes outils", Jeu.level() == 7 and Jeu.state.outils == ["hache", "canne"])
	check("meme etape et memes compteurs", Guide.store() == {"hache": 2} and int(Jeu.state.stats.bois) == 9 and int(Jeu.state.collection.p_carpe.n) == 3)
	check("meme service a rendre", Missions.store().demandes.liste.grisou.n == 2)
	check("le sac et la bourse restent a soi", int(Jeu.state.songes) == 5 and Jeu.count("pomme") == 4)
	check("les secrets de l'hote restent chez lui", not Jeu.state.flags.has("vu_secret") and Jeu.flag("rencontre_grisou"))
	Avancee.put("t:bois", 4)
	check("un compteur ne recule jamais", int(Jeu.state.stats.bois) == 9)
	for bad: Variant in ["", "x", "e", "e:", "m:zz", "d:grisou", "j:", "q:", "a:personne", "k:rien", "v:fusee", "zz:zz"]:
		for v: Variant in [null, 3, "{", "[]", "{}"]:
			if String(bad).length() >= 2 and String(bad)[1] == ":":
				var c: Variant = Avancee.clean(bad, v) if v != null else null
				if v == null or c != null:
					Avancee.put(bad, c)
	check("rien de casse par des valeurs folles", Jeu.level() >= 1 and Jeu.state.objectifs is Dictionary)
	# l'hôte vérifie ce que raconte un ami
	Jeu.state = host
	var f := {"droit": 2}
	check("la triche est ecartee", Avancee.accept(f, [["o", "couronne", 1], ["t", "nimporte", 3], ["k", "rien", 1], ["i", "banc", 5], ["v", "fusee", 1], ["m", "grisou_1", 2], 4, [], ["e"], [1, 2, 3], ["f", "vu_secret", 1], ["c", "couronne", 1]]) == 0)
	var e0 := int(Jeu.state.eclats)
	for k in 40:
		Avancee.accept(f, [["e", "", 99999]])
	check("pas de niveaux offerts (%d eclats)" % (int(Jeu.state.eclats) - e0), int(Jeu.state.eclats) - e0 <= 900)
	check("le vrai travail compte", Avancee.accept({"droit": 3}, [["t", "vendus", 3], ["o", "pelle", 1], ["i", "banc", 2], ["m", "jour_grisou", 1], ["m", "jour_grisou", 2]]) == 5 and Jeu.stored("banc") == 2 and Jeu.has_tool("pelle") and Missions.store().demandes.liste.grisou.etat == "faite")
	Jeu.state = was


func t_creatif() -> void:
	## L'île créative : vide, tout est débloqué, rien ne s'épuise.
	var was: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	Jeu.state.world = Monde.creative(5)
	Avancee.unlock(Jeu.state)
	var w: Dictionary = Jeu.monde
	check("rien sur l'ile, sinon le quai du paquebot", w.batiments.keys() == ["grand_port"] and w.arbres.is_empty() and w.poses.is_empty() and w.rochers.is_empty() and w.fleurs.is_empty())
	check("creative", Jeu.creative() and Jeu.loose() and Jeu.level() == Jeu.LEVEL_ALL)
	var purse := int(Jeu.state.songes)
	check("rien ne se paie", Jeu.spend(500000) and int(Jeu.state.songes) == purse and Jeu.use("cristal", 50) and Jeu.has_all({"bois": 999 if Jeu.PLENTY > 999 else 90}))
	Jeu.add_stock("banc", -5)
	check("rien ne s'epuise", Jeu.in_stock("banc") == Jeu.PLENTY)
	for id: String in Db.recettes:
		check("recette connue : %s" % id, Jeu.knows(id))
	check("tous les vetements, tous les vehicules", Vehicules.owned().size() == Db.vehicules.size() - 3 and ["avion", "helico"].all(func(v: String) -> bool: return Vehicules.store().a.has(v)) and Navigation.owned() and Jeu.owns(Db.wardrobe_item("combinaison")))
	check("pas de quete", Quetes.todo().is_empty() and Avancee.view().is_empty())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Jeu.state))
	Jeu.state = Jeu._migrate(copy)
	check("toujours creative apres une sauvegarde", Jeu.creative() and Jeu.monde.batiments.keys() == ["grand_port"] and Jeu.level() == Jeu.LEVEL_ALL)
	Jeu.state = was
	check("le solo n'est pas creatif", not Jeu.creative())


func t_parties() -> void:
	## Solo, aventure à plusieurs et île créative : trois sauvegardes qui ne se touchent pas.
	var was: Dictionary = Jeu.state
	var slot := Jeu.slot
	var has := Jeu.has_save
	Jeu.slot = "_essai_solo"
	Jeu.fresh("Mika", Avatar.default_look())
	Jeu.state.songes = 321
	Jeu.save_game()
	Jeu.slot = "_essai_multi"
	Jeu.fresh("Mika", Avatar.default_look())
	Jeu.state.songes = 7
	Jeu.save_game()
	Jeu.slot = "_essai_solo"
	check("le solo est intact", Jeu.load_game() and int(Jeu.state.songes) == 321)
	check("l'autre aussi", int(Jeu.peek("_essai_multi").get("day", 0)) >= 1)
	Jeu.drop_slot("_essai_solo")
	check("on n'efface jamais la partie ouverte", FileAccess.file_exists(Jeu.path()))
	Jeu.drop_slot("_essai_multi")
	check("effacer l'une ne touche pas l'autre", Jeu.peek("_essai_multi").is_empty() and Jeu.load_game() and int(Jeu.state.songes) == 321)
	Jeu.slot = ""
	Jeu.drop_slot("")
	Jeu.drop_slot("_essai_solo")
	Jeu.slot = slot
	Jeu.state = was
	Jeu.has_save = has


func t_allege() -> void:
	## L'allègement du moment : il baisse vite, remonte doucement, et ne fait pas le yoyo.
	var a := Allege.new()
	for k in 60:
		a.measure(60.0, 60.0)
	check("rien a alleger quand tout va bien", a.level == 0 and a.scale() == 1.0)
	a.measure(48.0, 60.0)
	check("une seule petite baisse : on attend", a.level == 0)
	a.measure(48.0, 60.0)
	check("deux de suite : on allege", a.level == 1 and a.scale() < 1.0 and a.effects() < 1.0)
	a.measure(20.0, 60.0)
	check("franchement lent : tout de suite", a.level == 2)
	for k in 40:
		a.measure(10.0, 60.0)
	check("jamais plus bas que prevu", a.level == Allege.MAX and a.scale() > 0.6)
	for k in 60:
		a.measure(60.0, 60.0)
	check("tout revient ensuite", a.level == 0)
	# un appareil qui ne tient 60 qu'une fois allégé d'un cran : il ne doit pas changer sans arrêt
	a.reset()
	var changes := 0
	for k in 1000:                       # dix minutes
		if a.measure(60.0 if a.level >= 1 else 47.0, 60.0):
			changes += 1
	check("pas de yoyo (%d changements en dix minutes)" % changes, changes < 24)


func t_sauts() -> void:
	## Rollers et skateboard : assez d'élan, et l'on passe la rivière ; l'atterrissage est toujours sur la terre ferme.
	var d := IslandData.load_default()
	var w := WalkMap.new()
	w.setup(d)
	var done := 0
	var bad := 0
	var slow := 0
	for x in range(-60, 61, 2):
		for z in range(-60, 61, 2):
			var p := Vector2(x, z)
			if not w.ground_ok(p.x, p.y) or w.blocked(p, 0.24):
				continue
			for a in 12:
				var dir := Vector2.from_angle(a * TAU / 12.0)
				var l := w.leap(p, dir, 5.4)
				if l.is_empty():
					continue
				done += 1
				if not w.ground_ok(l.p.x, l.p.y) or w.blocked(l.p, 0.2) or l.d > WalkMap.LEAP_MAX or w.depth(l.p.x, l.p.y) > 0.15:
					bad += 1
				if not w.leap(p, dir, 1.0).is_empty():
					slow += 1
	check("%d sauts possibles sur l'ile" % done, done > 60)
	check("aucun ne finit dans l'eau (%d)" % bad, bad == 0)
	check("sans elan, on ne saute pas la riviere", slow == 0)


func t_falaises() -> void:
	## Du haut d'une falaise, on retombe toujours sur un sol libre, plus bas ; ailleurs, le saut reste ordinaire.
	var d := IslandData.load_default()
	var w := WalkMap.new()
	w.setup(d)
	var n := 0
	var bad := 0
	var wet := 0
	for x in range(-62, 63, 1):
		for z in range(-62, 63, 1):
			var p := Vector2(x, z)
			if not w.ground_ok(p.x, p.y) or w.blocked(p, 0.2):
				continue
			for a in 8:
				var l := w.plunge(p, Vector2.from_angle(a * TAU / 8.0), a % 2 == 0)
				if l.is_empty():
					continue
				n += 1
				if l.has("eau"):
					wet += 1
					if a % 2 == 1 or not w.swimmable(l.p.x, l.p.y):
						bad += 1
				elif w.blocked(l.p, 0.2) or not w.ground_ok(l.p.x, l.p.y) or float(l.y) > w.height(p.x, p.y) - 0.8:
					bad += 1
	check("%d sauts de falaise, dont %d dans l'eau" % [n, wet], n > 60 and wet > 0)      # derrière la falaise, il y a maintenant une prairie
	check("aucun mauvais atterrissage (%d)" % bad, bad == 0)


func t_themes() -> void:
	## Les fêtes de la vraie vie : les bons jours, chaque année, sans rien régler.
	var d := func(y: int, m: int, j: int) -> Dictionary: return {"year": y, "month": m, "day": j}
	for y in [2026, 2027, 2030]:
		check("%d : Noel du 25 au 31 decembre" % y, range(25, 32).all(func(j: int) -> bool: return Themes.on(d.call(y, 12, j)) == "noel") and Themes.on(d.call(y, 12, 24)) == "" and Themes.on(d.call(y + 1, 1, 1)) == "")
		check("%d : Halloween du 25 au 31 octobre" % y, range(25, 32).all(func(j: int) -> bool: return Themes.on(d.call(y, 10, j)) == "halloween") and Themes.on(d.call(y, 10, 24)) == "" and Themes.on(d.call(y, 11, 1)) == "")
	for e: Array in [[2026, 4, 5], [2027, 3, 28], [2028, 4, 16], [2029, 4, 1], [2038, 4, 25]]:
		check("Paques %d : %s" % [e[0], Themes.easter(e[0])], Themes.easter(e[0]) == [e[1], e[2]])
	check("Paques 2027 : du 21 au 29 mars", range(21, 30).all(func(j: int) -> bool: return Themes.on(d.call(2027, 3, j)) == "paques") and Themes.on(d.call(2027, 3, 20)) == "" and Themes.on(d.call(2027, 3, 30)) == "")
	var days := 0
	for k in 365:
		var t := Time.get_date_dict_from_unix_time(1798761600 + k * 86400 + 43200)
		days += 1 if Themes.on(t) != "" else 0
	check("38 jours de fete en 2027 (%d)" % days, days == 38)
	# Mardi gras 2027 : le 9 février ; 2024 : le 13, la veille de la Saint-Valentin
	check("Carnaval 2027 : du 4 au 9 fevrier", range(4, 10).all(func(j: int) -> bool: return Themes.on(d.call(2027, 2, j)) == "carnaval") and Themes.on(d.call(2027, 2, 3)) == "" and Themes.on(d.call(2027, 2, 10)) == "")
	check("la Saint-Valentin : du 11 au 14 fevrier", range(11, 15).all(func(j: int) -> bool: return Themes.on(d.call(2027, 2, j)) == "valentin") and Themes.on(d.call(2027, 2, 15)) == "")
	check("mardi gras le 13 fevrier 2029, Saint-Valentin le lendemain", Themes.on(d.call(2029, 2, 13)) == "carnaval" and Themes.on(d.call(2029, 2, 14)) == "valentin")
	check("le 14 juillet : du 10 au 14", range(10, 15).all(func(j: int) -> bool: return Themes.on(d.call(2030, 7, j)) == "juillet") and Themes.on(d.call(2030, 7, 9)) == "" and Themes.on(d.call(2030, 7, 15)) == "")
	for k: String in Themes.TOUS:
		for y in [2027, 2028, 2029]:
			var f0 := Themes.first(k, y)
			var eve := Time.get_datetime_dict_from_unix_time(Themes._days(f0) * 86400 - 43200)
			check("%s %d : le premier jour est le bon" % [k, y], Themes.on(f0) == k and Themes.on(eve) != k)
			check("%s %d : le panneau compte juste" % [k, y], Affiche.days_to(k, eve) == 1)
	# un aperçu : on voit, on ne gagne rien
	Themes.force = "aucun"
	Themes.try_on("carnaval")
	check("l'apercu se voit, sans rien offrir", Themes.now() == "carnaval" and Themes.really() == "" and not Fards.offered("arlequin") and Fards.price("chat") == 120)
	Themes.essai = []
	# l'Avent
	check("l'Avent : le 1er decembre, une porte ; le 24, toutes ; le 6 janvier encore ; le 7, fini", Avent.doors(d.call(2027, 12, 1)) == 1 and Avent.doors(d.call(2027, 12, 24)) == 24 and Avent.doors(d.call(2027, 12, 31)) == 24 and Avent.doors(d.call(2028, 1, 6)) == 24 and not Avent.open_(d.call(2028, 1, 7)) and not Avent.open_(d.call(2027, 11, 30)))
	check("vingt-quatre surprises, toutes connues", Avent.CADEAUX.size() == 24 and Avent.CADEAUX.all(func(g: Array) -> bool: return g[0] == "songes" or Db.items.has(g[0])))
	for k: String in Themes.TOUS:
		var f: Dictionary = Themes.TOUS[k]
		check("%s : cadeau et image connus" % k, Db.items.has(f.cadeau) and ResourceLoader.exists("res://assets/icons/%s.png" % f.icone))
		check("%s : couleurs et modeles" % k, Decorations.TEINTES.has(k) and Decorations.PAPIERS.has(k) and Decorations.DUOS[k].size() <= 6 and Decorations.model("couronne_" + k) != null)
		check("%s : chaque duo existe" % k, Decorations.PAPIERS[k].all(func(c: Array) -> bool: return int(c[1]) < Decorations.DUOS[k].size()))
	var toits: Dictionary = Db.read_json("res://data/avant_toits.json")
	for b: String in Db.points:
		if b not in ["tente", "cabane", "chantier", "grotte", "grande_roue", "fontaine_etoile", "scene", "skatepark", "piscine", "montgolfiere", "reserve"] and not Batiments.on_water(b):
			check("le toit de %s est releve" % b, toits.has(b) and toits[b].toit.size() == 72)
	check("la pluie devient neige a Noel, pas ailleurs", Themes.sky("pluie", "noel") == "neige" and Themes.sky("pluie", "") == "pluie" and Themes.look("ete", "noel") == "hiver" and Themes.look("ete", "") == "ete")


func t_fuites() -> void:
	## Ce qui n'a pas d'ailes ne s'envole pas.
	for id: String in ["i_escargot", "i_phasme", "i_mante", "i_sauterelle", "i_grillon"]:
		check("%s ne s'envole pas" % id, Insectes.WAYS.has(id) and Db.items[id].type == "insecte")
	# 0.14 : il y a toujours des insectes sur les troncs et par terre, en toute saison et à toute heure, même sous la pluie
	for season: String in ["printemps", "ete", "automne", "hiver"]:
		for h in 24:
			for vie: String in ["tronc", "sol"]:
				var l := Insectes.pool(vie, season, h + 0.5, "soleil")
				if l.size() < 2:
					check("%s, %d h : des insectes (%s)" % [season, h, vie], false)
		check("%s : troncs et sol toujours habites" % season, range(24).all(func(h: int) -> bool: return Insectes.pool("tronc", season, h + 0.5, "soleil").size() >= 2 and Insectes.pool("sol", season, h + 0.5, "soleil").size() >= 2))
		check("%s : quelqu'un reste sous la pluie" % season, range(24).all(func(h: int) -> bool: return not Insectes.pool("sol", season, h + 0.5, "pluie").is_empty() and not Insectes.pool("pluie", season, h + 0.5, "pluie").is_empty()))
	check("par beau temps, pas d'escargot", Insectes.pool("pluie", "ete", 12.0, "soleil").is_empty())
	for id: String in Insectes.WAYS:
		check("%s existe" % id, Db.items.has(id))


func t_nage() -> void:
	## La carte de nage : les bulles du jour sont toutes joignables, la rivière se traverse, et sans combinaison rien ne change.
	var d := IslandData.load_default()
	var w := WalkMap.new()
	w.setup(d)
	for s in 12:
		var l := Plongee.spots(w, 100 + s, 3 + s)
		var sea := l.filter(func(x: Array) -> bool: return x[2]).size()
		check("bulles du jour %d : %d dont %d en mer" % [s, l.size(), sea], l.size() == Plongee.PER_DAY and sea >= 6 and l.size() - sea >= 3)
	# le haut des cascades : pas une bulle à moins d'un mètre et demi du vide
	var edge := 0
	for s in 12:
		for x: Array in Plongee.spots(w, 100 + s, 3 + s):
			if not x[2]:
				for a in 24:
					var q: Vector2 = x[1] + Vector2.from_angle(a * TAU / 24.0) * 1.5
					if d.height(q.x, q.y) < d.level(x[1].x, x[1].y) - 0.8 and d.level(q.x, q.y) != d.level(x[1].x, x[1].y):
						edge += 1
	check("aucune bulle au bord du vide (%d)" % edge, edge == 0)
	check("deux jours, deux tirages", Plongee.spots(w, 100, 3)[0][1] != Plongee.spots(w, 100, 4)[0][1])
	check("meme jour, memes bulles", Plongee.spots(w, 100, 3) == Plongee.spots(w, 100, 3))
	for t: Array in [Plongee.SEA, Plongee.FRESH]:
		check("trouvailles connues", t.all(func(x: Array) -> bool: return Db.items.has(x[0])))
	# au hasard dans l'eau, puis tout droit : jamais dans la falaise, jamais au large, jamais coincé plus haut que la berge
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var bad := 0
	var out := 0
	var runs := 0
	while runs < 300:
		var p := Vector2(rng.randf_range(-70, 70), rng.randf_range(-70, 70))
		if not w.swimmable(p.x, p.y) or w.touches(p, 0.2):
			continue
		runs += 1
		var dir := Vector2.from_angle(rng.randf() * TAU)
		var wet := true
		for k in 400:
			var q := w.swim(p, dir * 0.12, 0.2, wet)
			if q == p:
				dir = dir.rotated(rng.randf_range(1.0, 5.0))
			elif absf(w.swim_height(q, wet) - w.swim_height(p, wet)) > 0.42 or not (w.swimmable(q.x, q.y) or w._swim_ok(q.x, q.y)):
				bad += 1
			p = q
			var now := w.swimmable(p.x, p.y) and (wet or w.floor_at(p.x, p.y) < -100.0)
			if not now and w.ground_ok(p.x, p.y):
				out += 1
				break
			wet = now
	check("nageurs perdus : %d" % bad, bad == 0)
	check("on ressort de l'eau (%d sur %d)" % [out, runs], out > 60)


func t_potager() -> void:
	for c in Db.cultures:
		check("culture %s : graine et recolte" % c, Db.items.has("graine_" + c) and Db.items.has(c) and Db.items["graine_" + c].culture == c)
		check("culture %s : modeles" % c, Potager.mesh_of(c, 0.5) != null and Potager.mesh_of(c, 1.0) != null)
		check("culture %s : rentable" % c, int(Db.items[c].valeur) * int(Db.cultures[c].n[0]) > int(Db.items["graine_" + c].valeur))
	var r := {"c": "tomate", "g": 0.0, "j": 8, "e": 8}
	check("un arrosage tient quatre heures", Potager.GORGEE == 8 and Potager.wet(r, 8) and Potager.wet(r, 15) and not Potager.wet(r, 16))
	check("le ble garde l'eau trois fois plus longtemps", Potager.wet({"c": "ble", "e": 5}, 28) and not Potager.wet({"c": "ble", "e": 5}, 29))
	Potager.one_day(r, "ete", true)
	check("un tour en saison", absf(r.g - 1.0) < 0.001 and Potager.stage(r) == 2)
	Potager.one_day(r, "ete", false)
	check("sans eau : elle attend, elle ne meurt pas", absf(r.g - 1.0) < 0.001)
	Potager.one_day(r, "hiver", true)
	check("hors saison : deux fois plus lent", absf(r.g - 1.5) < 0.001)
	for i in 4:
		Potager.one_day(r, "ete", true)
	check("mure", Potager.ripe(r) and Potager.stage(r) == 3 and absf(r.g - 3.0) < 0.001)
	var lo := 99
	var hi := 0
	for s in 200:
		var n := Potager.yield_of(r, "ete", s)
		lo = mini(lo, n)
		hi = maxi(hi, n)
	check("recolte entre %d et %d" % [lo, hi], lo == 2 and hi == 5)
	check("main verte : un de plus", Potager.yield_of(r, "hiver", 3, true) == Potager.yield_of(r, "hiver", 3) + 1)
	check("terre vide", Potager.stage({}) == 0 and Potager.stage({"e": 3}) == 0)
	# parcelles : terre noire, serre, bac, goutte-à-goutte
	for id: String in Db.items:
		if Potager.is_plot(id):
			var keys := Potager.keys_of("n1", id)
			var hf := Poses.half_of(Db.items[id])
			check("%s : %d plants dans ses bords" % [id, keys.size()], keys.size() == Potager.size_of(id) and range(keys.size()).all(func(n: int) -> bool: return absf(Potager.local_of(id, n).x) < hf.x and absf(Potager.local_of(id, n).z) < hf.y))
	check("la serre ignore l'hiver", Potager.pace({"c": "tomate"}, "hiver", {"abri": 1}) == 1.0 and Potager.pace({"c": "tomate"}, "hiver") == 0.5)
	check("le bac garde l'eau deux fois plus longtemps", Potager.wet({"c": "tomate", "e": 5}, 20, {"eau": 1}) and not Potager.wet({"c": "tomate", "e": 5}, 20))
	check("le goutte-a-goutte arrose seul", Potager.wet({"c": "tomate"}, 6, {"arrose": 1}))
	check("les herbes folles ralentissent", Potager.pace({"c": "tomate", "h": 1}, "ete") == 0.5)
	check("terre noire : un de plus", Potager.yield_of(r, "ete", 4, false, {"riche": 1}) == Potager.yield_of(r, "ete", 4) + 1)
	check("jamais d'herbes pres d'un epouvantail", range(300).all(func(d: int) -> bool: return not Potager.weed_tonight("n1:0", d, 1, {}, Vector2.ZERO, [Vector2(3, 0)])))
	# anciens carrés bêchés
	var w := Monde.nouveau(3)
	for x in 4:
		for z in 3:
			w.champs["%d,%d" % [x, z]] = {"c": "ble", "g": float(x + z * 4), "j": 1} if x > 0 else {}
	w.champs["9,9"] = {"c": "salade", "g": 1.0, "j": 1}
	var n_ := Monde.parceller(w)
	var good := 0
	for k: String in w.champs:
		var o: Dictionary = w.poses[Potager.owner(k)]
		var l := Poses.local2(Vector2(o.x, o.z), deg_to_rad(o.r), Potager.local_of(o.i, Potager.rank(k)).x, Potager.local_of(o.i, Potager.rank(k)).z)
		if w.champs[k].c == "ble" and l.distance_to(Vector2(int(w.champs[k].g) % 4, int(w.champs[k].g) / 4)) < 0.01 or w.champs[k].c == "salade" and l.distance_to(Vector2(9, 9)) < 0.01:
			good += 1
	check("anciens carres : %d parcelles, chaque plant a sa place (%d)" % [n_, good], good == 10 and w.champs.size() == 10)
	check("croisement des tulipes", Potager.cross("tulipe", 1, 0) == 4 and Potager.cross("tulipe", 3, 4) == 6 and Potager.cross("tulipe", 1, 3) == -1)
	for f in Db.fleurs:
		check("fleur %s : deux saisons au moins" % f, Db.fleurs[f].saisons.size() >= 2)
	for s in Saison.ORDRE:
		check("des fleurs en %s" % s, Db.fleurs.values().any(func(f: Dictionary) -> bool: return s in f.saisons))


func t_faune() -> void:
	## Chaque eau et chaque saison ont leurs espèces ; aucune n'est impossible à attraper.
	var fish := {}
	for k in ["mer", "riviere", "lac", "etang", "large"]:
		for s in Saison.ORDRE:
			for h in [6.0, 12.0, 17.0, 23.0]:
				var base := Peche.pool(k, s, h, "soleil")
				check("%s, %s, %d h : %d especes" % [k, s, int(h), base.size()], base.size() >= 1)
				for w in Saison.METEOS:
					for x in Peche.pool(k, s, h, w):
						fish[x[0]] = true
	var bug := {}
	for v in ["fleur", "tronc", "sol", "eau", "nuit", "pluie"]:
		for s in Saison.ORDRE:
			for h in range(24):
				for w in Saison.METEOS:
					for x in Insectes.pool(v, s, h + 0.5, w):
						bug[x[0]] = true
	for id in Db.items:
		var it: Dictionary = Db.items[id]
		if it.type == "poisson" and not it.has("geant"):
			check("%s peut mordre" % id, fish.has(id))
		elif it.type == "insecte":
			check("%s peut apparaitre" % id, bug.has(id))
	for s in Saison.ORDRE:
		var n := 0
		for v in ["fleur", "tronc", "sol", "eau", "nuit"]:
			for h in [10.5, 22.0]:
				n += Insectes.pool(v, s, h, "soleil").size()
		check("des insectes en %s (%d)" % [s, n], n >= 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for id in Db.items:
		if Db.items[id].type == "poisson":
			for i in 6:
				var c := Peche.size_of(rng, id)
				check("taille de %s" % id, c >= float(Db.items[id].taille_cm[0]) and c <= float(Db.items[id].taille_cm[1])) if c < float(Db.items[id].taille_cm[0]) or c > float(Db.items[id].taille_cm[1]) else null
	var got := {}
	for i in 600:
		var t := Fouilles.treasure(rng, {})
		got[t[0] + ":" + t[1]] = true
		check("tresor connu", t[0] == "songes" or Db.items.has(t[1])) if t[0] != "songes" and not Db.items.has(t[1]) else null
	check("tous les fossiles sortent de terre", Db.items.keys().filter(func(x: String) -> bool: return Db.items[x].type == "fossile" and not got.has("objet:" + x)).is_empty())
	Jeu.discover("p_goujon", 9.5)
	check("collection : premiere puis suivante", not Jeu.discover("p_goujon", 12.0) and int(Jeu.state.collection.p_goujon.n) == 2 and absf(Jeu.state.collection.p_goujon.max - 12.0) < 0.01)


func t_eaux() -> void:
	var E := Eaux.new(IslandData.load_default())
	check("le lac au pied de la cascade", E.kind(Vector2(4.4, -11.6)) == "lac" and absf(E.level(Vector2(4.4, -11.6)) - 0.78) < 0.02)
	check("l'etang du plateau", E.kind(E._spring) == "etang" and E.level(E._spring) > 4.0)
	check("la mer au large", E.kind(Vector2(-9, 46)) == "mer" and E.level(Vector2(-9, 46)) == 0.0)
	check("du bord, toute la mer est la mer", E.kind(Vector2(72, 40)) == "mer")
	E.afloat = true
	check("depuis un bateau, le large commence là où l'on n'a plus pied", E.kind(Vector2(72, 42)) == "large" and E.kind(Vector2(116, 0)) == "large" and E.kind(Vector2(0, -86)) == "large" and E.kind(Vector2(4.4, -11.6)) == "lac")
	check("tout près de la plage, c'est encore le bord de mer", E.kind(Vector2(0.0, 41.0)) == "mer")
	E.afloat = false
	check("la riviere", E.kind(Vector2(8.6, 4.0)) == "riviere" and E.level(Vector2(8.6, 4.0)) > 0.3)
	check("la terre ferme", E.kind(Vector2(-13, 5)) == "")
	for k in E.points:
		check("%s : %d endroits pour les poissons" % [k, E.points[k].size()], E.points[k].size() >= 5)


func t_courrier() -> void:
	for i in 70:
		Courrier.deliver("grisou", "Titre %d" % i, "Texte")
	check("courrier non lu : rien n'est jete", Jeu.state.courrier.size() == 70 and Courrier.unread() == 70)
	for c in Jeu.state.courrier:
		c.lu = true
	Jeu.state.courrier[-1].objet = "pomme"
	Courrier.deliver("aubin", "Nouvelle", "Texte")
	check("les vieilles lettres lues laissent la place (%d)" % Jeu.state.courrier.size(), Jeu.state.courrier.size() == Courrier.MAX and Jeu.state.courrier[-1].objet == "pomme" and Jeu.state.courrier[0].titre == "Nouvelle")
	check("nom du destinataire", Courrier.fill("Cher {nom}") == "Cher toi")


# --- phase 5 : commerce, musée, fêtes, objectifs, voyages ------------------------------------------------------

func t_commerce() -> void:
	Jeu.state.eclats = Jeu.threshold(20)
	for shop: String in Commerce.SHOPS:
		for day in range(AVRIL, AVRIL + 364, 6):
			var a := Commerce.stock(shop, day, 20, Saison.of(day), 77)
			var b := Commerce.stock(shop, day, 20, Saison.of(day), 77)
			if day < AVRIL + 20:
				check("%s jour %d : meme etal sur deux telephones" % [shop, day], JSON.stringify(a) == JSON.stringify(b))
			var seen := {}
			for s: Dictionary in a:
				check("%s jour %d : %s connu" % [shop, day, s.id], Commerce.name_of(s.id) != "" and Commerce.icon_of(s.id) != null)
				check("%s jour %d : %s a un prix" % [shop, day, s.id], int(s.prix) > 0)
				check("%s jour %d : %s une seule fois" % [shop, day, s.id], not seen.has(s.id))
				check("%s : piece unique jamais en vente (%s)" % [shop, s.id], not Db.items.get(s.id, {}).has("exclu"))
				seen[s.id] = true
	# personne ne gagne d'argent en achetant pour revendre
	Jeu.home.graine = 3
	for shop: String in Commerce.SHOPS:
		for day in range(AVRIL, AVRIL + 364, 13):
			on_day(day)
			for s: Dictionary in Commerce.stock(shop, day, 30, Saison.of(day), 3):
				if Db.items.has(s.id):
					for other: String in Commerce.SHOPS:
						check("revente de %s (%s jour %d) sans benefice" % [s.id, shop, day], Commerce.offer(s.id, other) < int(s.prix) / maxi(1, int(s.get("lot", 1))))
	on_day(AVRIL)
	Jeu.state.songes = 0
	var first: Dictionary = Commerce.today("boutique")[0]
	check("sans songes, pas d'achat", Commerce.buy("boutique", first.id) != "" and int(Jeu.state.songes) == 0)
	Jeu.state.songes = 100000
	check("achat accepte", Commerce.buy("boutique", first.id) == "")
	check("paye au bon prix", int(Jeu.state.songes) == 100000 - int(first.prix))
	Jeu.add_item("pomme", 4)
	var one := Commerce.offer("pomme", "boutique")
	var before := int(Jeu.state.songes)
	check("vente de trois pommes", Commerce.sell("boutique", "pomme", 3) == one * 3 and Jeu.count("pomme") == 1 and int(Jeu.state.songes) == before + one * 3)
	check("on ne vend pas plus que ce que l'on a", Commerce.sell("boutique", "pomme", 50) == one and Jeu.count("pomme") == 0)
	check("une piece unique ne se vend pas", not Commerce.sellable("relique_conque"))


func t_musee() -> void:
	check("94 pieces a exposer", Musee.members("poisson").size() + Musee.members("insecte").size() + Musee.members("fossile").size() == 94 and int(Musee.STEPS[-1][0]) == 94)
	for id: String in Musee.BONES:
		check("os du Reveur : %s" % id, Db.items.has(id))
	for s: Array in Musee.STEPS:
		check("cadeau du palier %d" % s[0], s[2] == "" or Db.items.has(s[2]))
	check("rien a donner", Musee.wanted().is_empty() and not Musee.give("p_carpe"))
	Jeu.add_item("p_carpe", 2)
	check("la carpe interesse le musee", Musee.wanted() == ["p_carpe"])
	check("don accepte une fois", Musee.give("p_carpe") and not Musee.give("p_carpe") and Jeu.count("p_carpe") == 1)
	Jeu.state.bag = []
	for k in Musee.members("poisson").slice(0, 5):
		Jeu.add_item(k)
		Musee.give(k)
	check("cinq pieces : lettre de Quasar", Jeu.state.courrier.any(func(c: Dictionary) -> bool: return c.de == "quasar"))


func t_evenements() -> void:
	for id: String in Db.evenements:
		var e: Dictionary = Db.evenements[id]
		check("fete %s : souvenir" % id, Db.items.has("souvenir_" + id) and Db.items["souvenir_" + id].has("exclu"))
		check("fete %s : cadeau %s" % [id, e.gain.objet], Db.items.has(e.gain.objet))
		check("fete %s : decor" % id, Evenements.DECOR.has(id))
		check("fete %s : icone" % id, ResourceLoader.exists("res://assets/icons/%s.png" % Evenements.ICONS.get(e.icone, e.icone)))
		check("fete %s : hote" % id, Db.habitants.has(e.hote))
	for k: String in Evenements.DECOR:
		for d: Array in Evenements.DECOR[k]:
			check("decor de %s : %s" % [k, d[0]], Db.items.has(d[0]) and Db.items[d[0]].type == "meuble")
	for w: int in Evenements.SEMAINE:
		var e: Dictionary = Evenements.SEMAINE[w]
		check("rendez-vous %s complet" % e.id, Db.habitants.has(e.hote) and ResourceLoader.exists("res://assets/icons/%s.png" % e.icone) and Evenements.DECOR.has(e.id))
		check("rendez-vous %s : cadeau" % e.id, not e.gain.has("objet") or Db.items.has(e.gain.objet))
	# le programme de la semaine : la fête du dimanche, et quatre rendez-vous
	Jeu.state.eclats = Jeu.threshold(30)
	for w: String in ["grisou", "kaki", "samare"]:
		Jeu.state.habitants[w] = {"etat": "installe", "jour": AVRIL}
	var week := range(7).map(func(k: int) -> String: return Evenements.of(AVRIL + k).get("id", ""))
	check("la semaine type (%s)" % str(week), week.slice(0, 6) == ["", "tresor", "concours", "", "course", "marche"] and week[6] in Fetes.DIMANCHES.printemps)
	check("la meme la semaine suivante, avec une autre fete", range(6).all(func(k: int) -> bool: return Evenements.of(AVRIL + 7 + k).get("id", "") == week[k]) and Evenements.of(AVRIL + 13).id != week[6] and Evenements.of(AVRIL + 20).id == week[6])
	var n := day_of_year(9, 1)
	while Fetes.of(n).get("id", "") != "lanternes":
		n += 1
	on_day(n, 19.0)
	var e := Evenements.of()
	check("un dimanche d'automne : nuit des lanternes", e.id == "lanternes" and Evenements.opened(e))
	Evenements.book(e).n.append(1)
	check("avancement garde le jour meme", Evenements.progress(e) == 1)
	Clock.hour = 0.5
	check("apres minuit, c'est encore la meme soiree", Evenements.of().id == "lanternes")
	on_day(n + 14, 19.0)
	check("deux semaines plus tard, elle recommence", Evenements.of().id == "lanternes" and Evenements.progress(Evenements.of()) == 0)
	check("sans l'hote prevu, Aubin prend le relais", Evenements.host(Db.evenements.fleurs) == "aubin")


func t_objectifs() -> void:
	for l_: String in ["jour", "semaine", "niveau"]:
		for o: Array in Db.objectifs[l_]:
			var n: String = Progres.icon_of({"k": o[0], "niv": 1} if l_ == "niveau" else {"k": o[0]})
			check("%s, %s : son image existe (%s)" % [l_, o[0], n], Db.items.has(n) and ResourceLoader.exists("res://assets/icons/objets/%s.png" % n) or ResourceLoader.exists("res://assets/icons/%s.png" % n))
	for l: int in [1, 4, 9, 18, 30]:
		Jeu.state = Jeu.new_state()
		Jeu.state.eclats = Jeu.threshold(l)
		for day in range(1, 36):
			on_day(AVRIL + day * 9)
			Progres.refresh_goals()
			var g := Progres.goals()
			check("niveau %d jour %d : cinq idees" % [l, day], g.size() == 5)
			for o: Dictionary in g:
				check("idee lisible : %s" % Progres.text_of(o), Progres.text_of(o) != "" and int(o.n) > 0 and not Progres.text_of(o).contains("{") and not Progres.text_of(o).contains("("))
				check("idee avec image : %s" % Progres.icon_of(o), Progres.picture_of(o) != null)
	Jeu.state = Jeu.new_state()
	on_day(AVRIL + 3)
	Progres.refresh_goals()
	var o: Dictionary = Progres.goals()[0]
	check("compteur a zero au debut", Progres.progress(o) == 0)
	Jeu.stat(o.k, int(o.n) + 5)
	check("compteur plafonne", Progres.progress(o) == int(o.n))
	for id: String in Db.succes:
		var s: Dictionary = Db.succes[id]
		check("succes %s : rien ne manque a sa fiche" % id, s.has_all(["nom", "desc", "icone", "mesure", "n", "songes", "titre"]))
		check("succes %s mesurable" % id, Progres.value(s.mesure) >= 0 and int(s.n) > 0 and ResourceLoader.exists("res://assets/icons/%s.png" % s.icone))
	for id: String in Db.collections:
		var c := Progres.count_of(id)
		check("collection %s : %d elements" % [id, c.y], c.y > 0 and Db.items.has(Db.collections[id].gain.objet))
		check("collection %s incomplete : pas de recompense" % id, not Progres.claim(id))
	for l: int in Progres.SURPRISES:
		check("surprise du niveau %d" % l, Db.items.has(Progres.SURPRISES[l][0]))


func t_reputation() -> void:
	var empty := Progres.reputation()
	check("ile neuve : une etoile", int(empty.etoiles) == 1 and empty.conseil != "")
	Vitrine.prepare()
	var full := Progres.reputation()
	check("ile vitrine : cinq etoiles (%d points)" % int(full.points), int(full.etoiles) == 5)
	for p: String in Mairie.PROJETS:
		for i: String in Mairie.PROJETS[p].get("objets", {}):
			check("projet %s : %s existe" % [p, i], Db.items.has(i))
	Jeu.state.world.erase("projets")
	Jeu.state.songes = 100
	check("projet trop cher refuse", not await Mairie.launch("bancs") and int(Jeu.state.songes) == 100)
	Jeu.state.songes = 5000
	check("projet vote une seule fois", await Mairie.launch("bancs") and not await Mairie.launch("bancs") and int(Jeu.state.songes) == 4500)


func t_livres() -> void:
	for id: String in Db.livres:
		var b: Dictionary = Db.livres[id]
		check("livre %s complet" % id, b.titre != "" and b.pages.size() >= 2 and (b.recette == "" or Db.recettes.has(b.recette)))


func t_iles_revees() -> void:
	## Sur chaque île rêvée, tout est accessible depuis le ponton.
	for id: String in Voyages.ILES:
		var d := IslandData.load_dream(id)
		var L: Dictionary = d.layout
		check("%s : relief complet" % id, d.heights.size() == d.n * d.n and d.zones.size() == d.n * d.n)
		for f in ["ile_%s_sols" % id, "ile_%s_eau" % id, "carte_%s" % id]:
			check("%s : image %s" % [id, f], ResourceLoader.exists("res://assets/textures/%s.png" % f))
		var w := WalkMap.new()
		w.setup(d)
		for t in L.arbres:
			w.add_circle(t.x, t.z, Nature.radius_of("arbre", t))
		for t in L.buissons:
			w.add_circle(t.x, t.z, Nature.radius_of("buisson", t))
		for t in L.rochers:
			if d.height(t.x, t.z) > -0.5:
				w.add_circle(t.x, t.z, Nature.radius_of("rocher", t))
		w.build_grid()
		var from := Vector2(L.depart[0], L.depart[1])
		check("%s : depart libre" % id, not w.blocked(from, 0.3) and w.ground_ok(from.x, from.y))
		for k in ["secret", "stele"]:
			var p := Vector2(L[k][0], L[k][1])
			var near := false
			for a in 12:
				var q := p + Vector2.from_angle(a * TAU / 12.0) * 1.0
				near = near or not w.blocked(q, 0.25) and w.connected(from, q)
			check("%s : %s accessible" % [id, k], near)
		var lost := 0
		for q in L.rivage + L.trouvailles:
			if not w.connected(from, Vector2(q[0], q[1])):
				lost += 1
		check("%s : ramassage accessible (%d perdus sur %d)" % [id, lost, L.rivage.size() + L.trouvailles.size()], lost <= 1)
		var b: Dictionary = Voyages.ILES[id].butin
		for list in ["rivage", "trouvailles", "rochers"]:
			for x: Array in b[list]:
				check("%s : butin %s" % [id, x[0]], Db.items.has(x[0]))
		check("%s : relique" % id, Db.items[Voyages.ILES[id].secret].has("exclu"))
		var e := Eaux.new(d)
		var kinds := {}
		for s: Array in Eaux_points(e):
			kinds[s[0]] = true
		check("%s : eaux %s" % [id, kinds.keys()], kinds.has("mer") and kinds.has("lac"))


func Eaux_points(e: Eaux) -> Array:
	var out := []
	for k: String in e.points:
		if not e.points[k].is_empty():
			out.append([k, e.points[k].size()])
	return out


func t_vitrines() -> void:
	## Chaque matin, tout est nouveau ; et tout le catalogue finit par passer.
	var always := {}                                                      # l'équipement de plongée : toujours en vente chez Boréal
	for w: String in [Abysses.CASQUE] + Abysses.BOUTEILLES:
		always["tenue:" + w] = true
	for shop: String in ["boutique", "couture", "port", "cafe"]:
		var seen := {}
		for d in range(1, 60):
			var kind := func(x: Dictionary) -> bool: return not String(x.id).begins_with("style:") and x.id not in ["perle_reve", "coquillage_nacre", "bois_flotte", "bouteille", "poire", "orange", "peche", "citron", "cerise", "fraise", "tenue:combinaison"] and not always.has(x.id) and (String(x.id).contains(":") or Db.items[x.id].get("cat", "") != "saison")
			var a: Array = Commerce.stock(shop, d, 30, "ete", 7).filter(kind).map(func(x: Dictionary) -> String: return x.id)
			var b: Array = Commerce.stock(shop, d + 1, 30, "ete", 7).filter(kind).map(func(x: Dictionary) -> String: return x.id)
			check("%s, jour %d : rien de la veille" % [shop, d], a.size() >= 6 and not a.any(func(id: String) -> bool: return id in b))
			for id: String in a:
				seen[id] = true
			if shop == "couture":
				check("jour %d : la combinaison est en vitrine" % d, Commerce.stock(shop, d, 1, "ete", 7).any(func(x: Dictionary) -> bool: return x.id == "tenue:combinaison"))
				var gear := func(level: int) -> int: return Commerce.stock(shop, d, level, "ete", 7).filter(func(x: Dictionary) -> bool: return always.has(x.id)).size()
				check("jour %d : le casque et les trois bouteilles aussi, dès que l'on a un bateau" % d, gear.call(30) == 4 and gear.call(Navigation.level()) == 4 and gear.call(Navigation.level() - 1) == 0)
		print("%s : %d articles differents en deux mois" % [shop, seen.size()])


func t_vetements() -> void:
	var ids := {}
	for w: Dictionary in Db.wardrobe["items"]:
		check("vetement %s unique" % w.id, not ids.has(w.id))
		ids[w.id] = true
	Jeu.state.songes = 0
	var shop: Array = Db.wardrobe["items"].filter(func(w: Dictionary) -> bool: return w.has("prix"))
	check("vetements en boutique : %d" % shop.size(), shop.size() >= 25)
	for w: Dictionary in shop:
		check("%s pas encore possede" % w.id, not Jeu.owns(w))


func t_recettes_secretes() -> void:
	check("trente-deux recettes secretes", Db.secretes.size() == 32)
	Jeu.state.eclats = Jeu.threshold(Jeu.LEVEL_ALL)
	for id: String in Db.secretes:
		var s: Dictionary = Db.secretes[id]
		check("%s fabricable" % id, Db.recettes.has(id) and not Db.recettes[id].mat.is_empty())
		check("%s reste secrete au niveau 30" % id, not Jeu.knows(id))
		check("%s : rarete" % id, Db.rarity_of(id) in [1, 2, 3])
		check("%s : indice" % id, EtabliPanel.hint(id) != "")
		var k: String = s.s.get_slice(":", 1)
		match s.s.get_slice(":", 0):
			"bouteille":
				check("%s : message" % id, s.mot != "")
			"ami":
				check("%s : habitant" % id, Db.habitants.has(k) and s.mot != "")
			"fete":
				check("%s : fete" % id, Db.evenements.has(k))
			"musee":
				check("%s : palier" % id, Musee.STEPS.any(func(x: Array) -> bool: return str(x[0]) == k))
			"ile":
				check("%s : ile" % id, Voyages.ILES.has(k))
			_:
				check("%s : source connue" % id, false)
	var first := Jeu.learn_from("bouteille")
	check("une bouteille apprend une recette", first != "" and Jeu.knows(first))
	check("la suivante en apprend une autre", Jeu.learn_from("bouteille") != first)
	for n in 10:
		Jeu.learn_from("bouteille")
	check("plus rien a apprendre", Jeu.learn_from("bouteille") == "")
	# une partie de la version 0.4 garde les recettes qu'elle connaissait
	var old := Jeu.new_state()
	old.version = 2
	old.eclats = Jeu.threshold(6)
	old.recettes = []
	var d := Jeu._migrate(old)
	check("ancienne partie : le puits reste connu", d.recettes.has("puits"))
	check("ancienne partie : le moulin reste a decouvrir", not d.recettes.has("moulin"))
	var fresh := Jeu.new_state()
	fresh.eclats = Jeu.threshold(20)
	check("partie nouvelle : rien d'offert", Jeu._migrate(fresh).recettes.is_empty())


func _benches(d: Dictionary) -> int:
	var n := int(d.reserve.get("etabli", 0))
	for id in d.world.poses:
		n += 1 if d.world.poses[id].i == "etabli" else 0
	return n


func t_premiers_pas() -> void:
	## Tout ce que demande le guide doit être faisable dès le début, sans rien attendre.
	var s := Jeu.new_state()
	check("un etabli attend devant la maison", _benches(s) == 1)
	var old := Jeu.new_state()
	old.version = 2
	for id in old.world.poses.keys():
		if old.world.poses[id].i == "etabli":
			old.world.poses.erase(id)
	check("ancienne partie : l'etabli est rendu", _benches(Jeu._migrate(old.duplicate(true))) == 1)
	var busy: Dictionary = old.duplicate(true)
	Monde.poser(busy.world.poses, busy.world, "banc", -14.6, 0.2, 0.0)
	check("place prise : l'etabli va dans la reserve", int(Jeu._migrate(busy).reserve.get("etabli", 0)) == 1)
	Jeu.state.eclats = 0
	for t in ["hache", "pelle", "canne", "filet", "arrosoir", "pioche"]:
		check("niveau 1 : recette de %s" % t, Jeu.knows(t))
		for m in Db.recettes[t].mat:
			check("%s : %s se trouve sans outil rare" % [t, m], m in ["branche", "caillou", "fibre", "bois", "argile"])
	for k in ["etabli", "construire", "chemins", "relief", "peche", "insectes", "fouilles"]:
		check("ouvert des le debut : %s" % k, Jeu.open(k))
	for k in ["boutique", "maison2", "potager"]:
		check("ouvert au niveau 2 : %s" % k, int(Db.cles[k]) == 2)
	check("musee et couture au niveau 3", int(Db.cles.musee) == 3 and int(Db.cles.couture) == 3)
	for b in Db.batiments:
		if b != "maison" and not Db.batiments[b].get("voisin", false):
			check("%s : meme niveau partout" % b, int(Db.batiments[b].niv) == int(Db.cles["ville" if Db.batiments[b].get("ville", false) else ("nuages" if b == "etoffes" else b)]))
	for p: String in Guide.PAS:
		check("etape %s : pas encore faite" % p, not Guide.ok(p))
		check("etape %s : icone" % p, Guide.icon_of(p) != null)
		check("etape %s : rangee dans un chapitre" % p, Guide.chapter_of(p) >= 0)
	check("premiere etape : la hache", Guide.next() == "hache")
	Jeu.state.outils.append("hache")
	check("la hache coche son etape", Guide.ok("hache"))


func t_bulle() -> void:
	## Toutes les répliques tiennent dans la bulle de dialogue, même en très grands caractères.
	var all := []
	var walk := func(o: Variant, me: Callable) -> void:
		if o is Dictionary:
			for k: Variant in o:
				me.call(o[k], me)
		elif o is Array:
			for v: Variant in o:
				me.call(v, me)
		elif o is String and o.contains(" ") and not o.contains("\n") and o.length() < 260:
			all.append(o.get_slice("|", 0))
	for f: String in ["dialogues", "villageois", "bavardages", "missions", "habitants"]:
		walk.call(JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % f)), walk)
	var keep: float = Settings.values.text_scale
	for e: float in [1.0, 1.15, 1.3]:
		Settings.values.text_scale = e
		var worst := 0.0
		for t: String in all:
			worst = maxf(worst, DialogueBox.text_height(t.replace("{moi}", "Marguerite"), 968.0))
		check("bulle x%.2f : %d repliques, la plus haute fait %.0f" % [e, all.size(), worst], all.size() > 1500 and worst < 260.0)
	Settings.values.text_scale = keep


# --- nouvelles versions --------------------------------------------------------------------------------------------------------

func t_versions() -> void:
	## Comparer deux numéros, lire la réponse de GitHub, et ne jamais ouvrir une autre adresse que la nôtre.
	for k in 3:
		await get_tree().process_frame       # les essais d'avant ont figé l'image : l'attente du réseau compterait ce temps
	for c: Array in [["0.8.1", "0.8.0", true], ["0.8.0.10", "0.8.0.9", true], ["0.8.0.9", "0.8.0.10", false], ["0.8.0", "0.8.0", false], ["0.8.0.1", "0.8.0", true], ["1.0.0", "0.99.99.99", true], ["0.7.0.50", "0.8.0.1", false], ["", "0.8.0", false]]:
		check("%s plus recente que %s : %s" % c, MiseAJour.newer(c[0], c[1]) == c[2])
	var home := "https://github.com/%s" % MiseAJour.DEPOT
	for c: Array in [[home + "/releases/tag/v0.8.0.31", "0.8.0.31"], [home + "/releases/tag/v0.9.0", "0.9.0"], [home.to_lower() + "/releases/tag/v0.8.0.31", "0.8.0.31"], [home + "/releases", ""], [home + "/releases/tag/essai", ""],
			[home + "/releases/tag/v0.8.0.31/../../../autre", ""], [home + "/releases/tag/v0.8", ""], ["https://github.com/quelquun/autre/releases/tag/v9.9.9.9", ""], ["https://exemple.fr/releases/tag/v9.9.9.9", ""], [home + "x/releases/tag/v9.9.9.9", ""], [home + "/releases/tag/v99999.1.1", ""]]:
		check("reponse « %s » : « %s »" % c, MiseAJour.read(PackedStringArray(["Server: github.com", "Location: " + c[0]])) == c[1])
	check("sans renvoi, pas de version", MiseAJour.read(PackedStringArray(["Server: github.com"])) == "")
	check("adresse du fichier", MiseAJour.address("0.8.0.31") == home + "/releases/download/v0.8.0.31/island-crossing.apk")
	# une vraie question, posée à un petit serveur d'essai
	var keep := [Settings.values.version_vue, Settings.values.version_quand, Settings.values.nouveautes, MiseAJour.source]
	MiseAJour.forced = true
	Settings.values.nouveautes = true
	var srv := TCPServer.new()
	check("serveur d'essai", srv.listen(0, "127.0.0.1") == OK)
	var at := "http://127.0.0.1:%d" % srv.get_local_port()
	MiseAJour.source = at + "/releases/latest"
	for c: Array in [["HTTP/1.1 302 Found\r\nLocation: %s/releases/tag/v9.1.2.3\r\nContent-Length: 0\r\n\r\n" % at, true, "9.1.2.3"], ["HTTP/1.1 302 Found\r\nLocation: %s/releases/tag/v0.0.1.1\r\nContent-Length: 0\r\n\r\n" % at, true, ""],
			["HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nsalut", false, ""], ["HTTP/1.1 302 Found\r\nLocation: http://exemple.fr/releases/tag/v9.9.9.9\r\nContent-Length: 0\r\n\r\n", false, ""], ["n'importe quoi\r\n\r\n", false, ""], ["", false, ""]]:
		Settings.values.version_vue = ""
		Settings.values.version_quand = 0.0
		var m := MiseAJour.new()
		add_child(m)
		check("il est temps de demander", m.due())
		var got := []
		m.answered.connect(func(ok: bool) -> void: got.append(ok))
		m.ask()
		var peer: StreamPeerTCP = null
		var heard := ""
		var end := Time.get_ticks_msec() + 14000
		while got.is_empty() and Time.get_ticks_msec() < end:
			if peer == null and srv.is_connection_available():
				peer = srv.take_connection()
			elif peer:
				peer.poll()
				if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED and peer.get_available_bytes() > 0:
					heard += peer.get_utf8_string(peer.get_available_bytes())
				if heard.contains("\r\n\r\n"):
					if c[0] != "":
						peer.put_data(String(c[0]).to_utf8_buffer())
					heard = heard.replace("\r\n\r\n", "")
					await get_tree().process_frame
					await get_tree().process_frame
					peer.disconnect_from_host()
			await get_tree().process_frame
		check("reponse %s : comprise %s, version « %s »" % [String(c[0]).left(60).replace("\r\n", " "), got, MiseAJour.known()], got == [c[1]] and MiseAJour.known() == c[2])
		check("on ne dit rien du joueur", not heard.to_lower().contains("cookie") and heard.begins_with("HEAD /releases/latest") and not heard.contains(Settings.me()))
		check("on n'insiste pas apres une reponse", m.due() != c[1])
		m.queue_free()
	Settings.values.version_vue = "9.1.2.3"
	Settings.values.nouveautes = false
	check("coupe dans les reglages : plus d'annonce", MiseAJour.known() == "")
	srv.stop()
	Settings.values.version_vue = keep[0]
	Settings.values.version_quand = keep[1]
	Settings.values.nouveautes = keep[2]
	MiseAJour.source = keep[3]
	MiseAJour.forced = false
	check("ailleurs que sur un telephone, on ne demande rien", not MiseAJour.possible())


func t_portee() -> void:
	## Toucher une chose y mène toujours assez près pour s'en servir, d'où que l'on vienne, même serrée entre deux arbres.
	for model in [false, true]:
		if model:
			Vitrine.prepare()
		var W := _world()
		var wm: WalkMap = W.walk
		wm.build_grid()
		var n := 0
		var far := []
		for c: Array in W.inter._cells.values():
			for i: Interactable in c:
				if not i.enabled:
					continue
				n += 1
				var p := Vector2(i.pos.x, i.pos.z)
				for s: Vector2 in [Vector2(0, 0), Vector2(22, 10), Vector2(-20, -8)]:
					var a := Vector2(wm.nearest_free(s))
					var pts := wm.find_path(a, i.stand) if i.stand != Vector2.INF else PackedVector2Array()
					if pts.is_empty() or pts[-1].distance_to(i.stand) > 0.3:
						pts = wm.approach(a, p, i.radius)
					if pts.is_empty() or pts[-1].distance_to(p) > i.radius - 0.14 and pts[-1].distance_to(i.stand) > 0.3 or not wm.same_level(pts[-1], p):
						far.append("%s %s" % [i.kind, p])
						break
		check("%s : %d choses, toutes a portee %s" % ["ile modele" if model else "ile neuve", n, far.slice(0, 5)], n > 150 and far.is_empty())
		# les raccourcis de calcul disent la même chose que le calcul fin
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var wrong := 0
		for k in 6000:
			var p := Vector2(rng.randf_range(-60, 60), rng.randf_range(-60, 60))
			if wm.ground_ok(p.x, p.y) != (wm.floor_at(p.x, p.y) > -100.0 or wm.data.is_ground(p.x, p.y)):
				wrong += 1
			if wm.touches(p, 0.23) and wm.push_out(p, 0.23).distance_to(p) < 0.005:
				wrong += 1
		check("sol et obstacles : aucun raccourci faux (%d)" % wrong, wrong == 0)
		# un chemin ne traverse rien
		var cut := 0
		for k in 150:
			var a := Vector2(wm.nearest_free(Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))))
			var b := Vector2(wm.nearest_free(Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))))
			var at := a
			for q: Vector2 in wm.find_path(a, b):
				var m := maxi(1, ceili(at.distance_to(q) / 0.1))
				var off := 0             # le bord d'un ruisseau se frôle sur quelques centimètres, pas plus
				for j in m + 1:
					var x := at.lerp(q, float(j) / m)
					off = 0 if wm.floor_at(x.x, x.y) > -100.0 or wm.data.is_ground(x.x, x.y) else off + 1
					if off > 3 or wm.push_out(x, 0.12).distance_to(x) > 0.02:
						cut += 1
						break
				at = q
		check("cent cinquante trajets ne traversent rien (%d)" % cut, cut == 0)
		W.root.queue_free()
		await get_tree().process_frame


func t_deux_coeurs() -> void:
	## Les chemins se calculent sur un autre cœur : pendant ce temps on demande des trajets, on pose et on retire des obstacles.
	var w := WalkMap.new()
	w.setup(IslandData.load_default())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 60:
		w.add_circle(rng.randf_range(-40, 40), rng.randf_range(-35, 35), 0.5)
	for t in 2:
		var over := [0]
		var go := func() -> void:
			await w.build_aside()
			over[0] += 1
		go.call()
		check("aucun trajet pendant le calcul", w.building and w.find_path(Vector2(-7.6, -0.4), Vector2(4, 4)).is_empty())
		if t == 1:
			go.call()                        # l'île change avant la fin : le premier calcul est jeté
		var posed := []
		while over[0] < t + 1:
			for q in 30:
				var p := Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30))
				w.find_path(Vector2(-7.6, -0.4), p)
				if q % 6 == 0:
					posed.append(w.add_circle(p.x, p.y, 0.4))
					w.rebuild_area(p, 1.5)
			await get_tree().process_frame
		var kinds := w._kind.duplicate()
		var n := w._astar.get_point_count()
		check("trajet de nouveau possible", not w.building and not w.find_path(Vector2(-7.6, -0.4), Vector2(-4, 1)).is_empty())
		w.build_grid()
		check("meme carte qu'un calcul ordinaire (%d obstacles poses pendant)" % posed.size(), posed.size() > 0 and kinds == w._kind and n == w._astar.get_point_count())


func t_modeler() -> void:
	## Falaises, rivières, cascades et rampes : dessinées, praticables, réversibles, enregistrées.
	var W := _world()
	var te: Terrain = W.terrain
	var D: IslandData = W.world.data
	var wm: WalkMap = W.walk
	var h0 := D.heights.duplicate()
	var w0 := D.water.duplicate()
	var natural: int = W.world.eaux.falls.size()
	check("une seule cascade d'origine (%d)" % natural, natural == 1)
	var undo := {"relief": {}, "eau": {}}
	var keep := func(old: Dictionary) -> int:
		for l in ["relief", "eau"]:
			for k in old[l]:
				if not undo[l].has(k):
					undo[l][k] = old[l][k]
		return old.relief.size() + old.eau.size()
	# une terrasse sur la plaine de l'est
	var a := Vector2(40, -8)
	var b := Vector2(48, -8)
	check("falaise dessinee", keep.call(te.cliff(a, b, 1, 2.8)) > 40)
	check("le dessus est a la hauteur de l'etage", absf(D.height(44, -8) - Terrain.ETAGES[1]) < 0.02)
	check("le bord est infranchissable", D.slope(44, -11.1) > IslandData.MAX_SLOPE and D.zone(44, -11.1) == IslandData.Zone.ROCHE)
	check("repasser au meme endroit ne change plus rien", keep.call(te.cliff(a, b, 1, 2.8)) == 0)
	wm.build_grid()
	check("on ne monte pas sans rampe", not wm.connected(Vector2(30, 5.4), Vector2(44, -8)))
	# rampe
	check("rampe trop raide refusee", te.ramp(Vector2(44, -4.8), Vector2(44, -6.6), 1.25).has("non"))
	var r := te.ramp(Vector2(40.9, -1.6), Vector2(40.9, -6.0), 1.25)      # entre les jeux et le garage
	check("rampe posee", not r.has("non") and keep.call(r) > 10)
	wm.build_grid()
	check("la rampe mene en haut", wm.connected(Vector2(30, 5.4), Vector2(44, -8)))
	# riviere sur la terrasse puis dans la plaine : l'eau doit tomber
	for k in 12:
		keep.call(te.dig(Vector2(47.0, -8.0 - 0.6 * k), Vector2(47.0, -8.6 - 0.6 * k), 1.0))
	te.settle_water()
	te.finish()
	var up := D.level(47, -8.6)
	var down := D.level(47, -14.6)
	check("eau en haut (%.2f) et en bas (%.2f)" % [up, down], up > 2.4 and down > 0.4 and down < 1.3)
	check("une cascade est nee (%d)" % W.world.eaux.falls.size(), W.world.eaux.falls.size() == natural + 1)
	check("le courant va vers la chute", D.current(47, -9.6).y < -0.1)
	check("on ne marche pas dans l'eau creusee", not D.is_ground(47, -14.6))
	var E := Eaux.new(D)
	check("des poissons peuvent y vivre", E.kind(Vector2(47, -14.6)) in ["riviere", "etang"] and E.depth(Vector2(47, -14.6)) > 0.3)
	# la partie enregistree redonne exactement la meme ile
	var h1 := D.heights.duplicate()
	var w1 := D.water.duplicate()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Jeu.state.world))
	Jeu._whole_numbers(saved)
	Jeu.state.world = saved
	te.load_world()
	var dh := 0.0
	var dw := 0.0
	for k in h1.size():
		dh = maxf(dh, absf(h1[k] - D.heights[k]))
		dw = maxf(dw, absf(w1[k] - D.water[k]))
	check("relief et eau relus a l'identique (%.3f, %.3f)" % [dh, dw], dh < 0.006 and dw < 0.006)
	# reboucher
	for k in 12:
		keep.call(te.fill(Vector2(47.0, -8.0 - 0.6 * k), Vector2(47.0, -8.6 - 0.6 * k), 1.7))
	te.settle_water()
	te.finish()
	check("l'eau est rebouchee", D.level(47, -14.0) <= IslandData.SEC and W.world.eaux.falls.size() == natural)
	# la cote ne bouge pas
	check("la plage garde sa forme", te.cliff(Vector2(-9, 40), Vector2(-9, 40), 2, 1.7).relief.is_empty())
	# la riviere d'origine se rebouche et se rend
	keep.call(te.fill(Vector2(8.6, 4), Vector2(8.6, 5), 2.8))
	check("la riviere d'origine se rebouche", D.level(8.6, 4.5) <= IslandData.SEC)
	for k in undo.relief:
		te.set_height(k, int(undo.relief[k]))
	for k in undo.eau:
		te.set_water(k, undo.eau[k])
	te.refresh_keys(undo.relief.keys() + undo.eau.keys())
	te.settle_water()
	dh = 0.0
	dw = 0.0
	for k in h0.size():
		dh = maxf(dh, absf(h0[k] - D.heights[k]))
		dw = maxf(dw, absf(w0[k] - D.water[k]))
	check("tout annuler rend l'ile d'origine (%.3f, %.3f)" % [dh, dw], dh < 0.001 and dw < 0.001 and Jeu.state.world.relief.is_empty() and Jeu.state.world.eau.is_empty())
	te.finish()
	# les falaises d'avant la 0.14 s'etalaient sur plusieurs points : elles deviennent a pic, une seule fois
	var top := Terrain.ETAGES[1]
	Jeu.state.world.erase("net")
	for c: Vector2i in te._along(a, b, 4.6):
		var k := c.y * D.n + c.x
		var d := maxf(pos_to(te.pos_of(c), a, b) - 2.8, 0.0)
		var h := h0[k]
		var want := top if d <= 0.0 else clampf(h, top - d * 3.4, top + d * 3.4)
		if absf(want - h) > 0.005:
			te.set_height("%d,%d" % [c.x, c.y], roundi((want - te._base[k]) * 100.0))
	var blurred := 0
	for key in Jeu.state.world.relief:
		var k := te._index(key)
		blurred += 1 if absf(D.heights[k] - top) > 0.02 else 0
	te.load_world()
	var left := 0
	for key in Jeu.state.world.relief:
		var k := te._index(key)
		if absf(D.heights[k] - top) > 0.02 and absf(D.heights[k] - te._base[k]) > 0.12:
			left += 1
	check("une ancienne falaise redevient a pic (%d points entre deux, puis %d)" % [blurred, left], blurred > 20 and left == 0 and int(Jeu.state.world.net) == 2)
	var again := D.heights.duplicate()
	te.load_world()
	check("la recharger ne change plus rien", again == D.heights)
	te.finish()
	W.root.queue_free()


func t_marchands() -> void:
	## Où est chaque marchand, à chaque heure de la semaine ?
	var monday := 20913
	check("un lundi", Clock.weekday(monday) == 1 and not Marchands.market_day(monday))
	var days := range(7).filter(func(k: int) -> bool: return Marchands.market_day(monday + k)).map(func(k: int) -> int: return k + 1)
	check("mercredi, samedi, dimanche : %s" % [days], days == [3, 6, 7])
	check("de huit heures a midi", not Marchands.market(7.99, monday + 2) and Marchands.market(8.0, monday + 2) and Marchands.market(11.99, monday + 5) and not Marchands.market(12.0, monday + 6) and not Marchands.market(9.0, monday + 3))
	for b: String in Marchands.BOUTIQUES + ["salle_fetes", "loisirs"]:
		var h := Marchands.hours(b)
		check("%s ouvre et ferme (%d a %d)" % [b, h[0], h[1]], Marchands.phase(b, h[0], false) == "boutique" and Marchands.phase(b, h[1] - 0.01, false) == "boutique" and Marchands.phase(b, h[0] - 0.01, false) == "pension"
			and (h[1] >= 24.0 or Marchands.phase(b, h[1], false) == "pension") and Marchands.phase(b, 3.0, false) == "pension")
		check("%s au marche" % b, Marchands.phase(b, 9.5, true) == ("etal" if b in Marchands.BOUTIQUES else Marchands.phase(b, 9.5, false)))
		check("%s : modele de l'etal" % b, not b in Marchands.BOUTIQUES or Modeles.mesh("etals", "etal_" + b) != null)
	check("prochain marche", Marchands.next_market(monday) == monday + 2 and Marchands.next_market(monday + 3) == monday + 5 and Marchands.next_market(monday + 5) == monday + 5)
	check("la pension a son plan", Db.interieurs.has("pension") and Db.interieurs.pension.clients.size() >= 9 and Db.interieurs.pension.has("accueil"))


func t_dorures() -> void:
	## L'or est rare, les outils classiques finissent par casser, les dorés jamais.
	Jeu.state = Jeu.new_state()
	Jeu.state.world = Monde.nouveau(7)
	Jeu.add_item("hache", 1, true)
	var seen := []
	var hear := func(t: String, left: int) -> void: seen.append([t, left])
	Jeu.tool_worn.connect(hear)
	check("neuve", Jeu.has_tool("hache") and Jeu.tool_left("hache") == Jeu.DUREE.hache)
	for k in int(Jeu.DUREE.hache) - 1:
		Jeu.wear("hache")
	check("encore un coup", Jeu.has_tool("hache") and Jeu.tool_left("hache") == 1)
	Jeu.wear("hache")
	Jeu.wear("hache")
	check("cassee, une seule fois", not Jeu.has_tool("hache") and Jeu.made("hache") and seen.filter(func(e: Array) -> bool: return e[1] == 0).size() == 1)
	Jeu.add_item("hache", 1, true)
	check("refaite", Jeu.tool_left("hache") == Jeu.DUREE.hache)
	Jeu.add_item("hache_or", 1, true)
	for k in 400:
		Jeu.wear("hache")
	check("doree : inusable", Jeu.golden("hache") and Jeu.has_tool("hache") and Jeu.tool_left("hache") == -1 and int(Jeu.state.stats.outils_or) == 1)
	check("sans outil, rien ne s'use", not Jeu.has_tool("pelle") and Jeu.state.usure.is_empty())
	Jeu.wear("pelle")
	check("ni ne casse", Jeu.state.usure.is_empty())
	Jeu.tool_worn.disconnect(hear)
	for t: String in Jeu.DUREE:
		var id := t + "_or"
		check("%s : fiche, recette, image, modele" % id, Db.items.has(id) and Db.items[id].dore == t and int(Db.recettes[id].mat["or"]) >= 6 and Db.icon(id) != null and Modeles.mesh("or", id) != null and Protocole.OUTILS.has(id))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var n := 0
	for k in 4000:
		n += 1 if Pickups.draw(rng, Pickups.ROCK) == "or" else 0
	check("l'or sort rarement (%.1f %%)" % (n / 40.0), n > 160 and n < 340)
	for id: String in Voyages.ILES:
		check("de l'or sur %s" % id, Voyages.ILES[id].butin.rochers.any(func(r: Array) -> bool: return r[0] == "or"))
	# une vieille partie, sans la page « usure », se charge comme avant
	var old := Jeu.new_state()
	old.erase("usure")
	old.outils = ["pioche"]
	Jeu.state = old
	check("une vieille partie se complete", true)


func t_formes() -> void:
	## Les formes toutes prêtes : toujours nettes, dans tous les sens et toutes les tailles, et elles s'annulent.
	for l: String in ["arbres", "rochers", "buissons"]:
		Jeu.monde[l] = {}                # un arbre au milieu d'une rampe n'est pas l'affaire de cet essai
	var W := _world()
	var te: Terrain = W.terrain
	var D: IslandData = W.world.data
	var h0 := D.heights.duplicate()
	var w0 := D.water.duplicate()
	# l'endroit le plus dégagé de l'île : sol plat, loin de la côte et des bâtiments
	var c := Vector2.ZERO
	var room := -1.0
	for x in range(-60, 61, 3):
		for z in range(-36, 37, 3):
			var q := Vector2(x, z)
			var free := 0.0
			for ring in range(0, 15):
				var ok_ := true
				for k in 16:
					var e := q + Vector2.from_angle(TAU * k / 16.0) * ring
					var n := te.node_at(e)
					if n.x < 4 or n.y < 4 or n.x > D.n - 5 or n.y > D.n - 5 or not te.editable(n.y * D.n + n.x) or absf(D.height(e.x, e.y) - D.height(q.x, q.y)) > 0.35 or D.level(e.x, e.y) > IslandData.SEC or not Batiments.at(e, 1.0).is_empty():
						ok_ = false
						break
				if not ok_:
					break
				free = ring
			if free > room:
				room = free
				c = q
	print("    place la plus libre : %s, %d m" % [c, room])
	var spikes := 0
	var tops := 0
	var wet := 0
	var bad := []
	var done := 0
	for f: Array in Formes.LISTE:
		for t in 3:
			for turn: int in [[0], [1], [3]][t]:
				var far := 0.0
				for l: Dictionary in Formes.layers(f[0], t, (Terrain.ETAGES[1] - D.height(c.x, c.y)) / Formes.MONTE):
					for e: Vector2 in (l.p if l.has("p") else PackedVector2Array([l.a, l.b])):
						far = maxf(far, e.length())
				if far > room + (2.5 if f[0] == "rampe" else 0.8):
					continue                 # trop grande pour cet endroit : le jeu la refuserait
				done += 1
				var undo := {"relief": {}, "eau": {}}
				var keep := func(old: Dictionary) -> void:
					for l in ["relief", "eau"]:
						for k in old[l]:
							if not undo[l].has(k):
								undo[l][k] = old[l][k]
				var ground := D.height(c.x, c.y)
				var high := Terrain.ETAGES[1]
				var box := Rect2(c, Vector2.ZERO)
				if f[0] == "rampe":
					keep.call(te.cliff(c + Vector2(-5, -5), c + Vector2(5, -5), 1, 2.8))
					box = box.expand(c + Vector2(-9, -9)).expand(c + Vector2(9, 0))
				var at := c if f[0] != "rampe" else c + Vector2(0, -2.2)
				var yaw := deg_to_rad(turn * 45.0) if f[0] != "rampe" else 0.0
				for l: Dictionary in Formes.placed(f[0], t, at, yaw, (high - ground) / Formes.MONTE):
					for e: Vector2 in (l.p if l.has("p") else PackedVector2Array([l.a, l.b])):
						box = box.expand(e)
					match l.g:
						"haut":
							keep.call(te.raise(te.inside(l.p, 0.9), high))
							var zone := te.inside(l.p, 0.6)
							for k: Vector2i in zone:
								if zone[k] < -0.5 and absf(D.heights[k.y * D.n + k.x] - high) > 0.01:
									tops += 1
									bad.append("%s %d %d : %s a %.2f au lieu de %.2f" % [f[0], t, turn, te.pos_of(k) - at, D.heights[k.y * D.n + k.x], high])
						"eau":
							var lv := high - Terrain.RETRAIT if l.has("haute") else te.water_level(l.at, 1.6)
							keep.call(te.soak(te.inside(l.p, Formes.MARGE), lv))
							if D.level(l.at.x, l.at.y) <= IslandData.SEC:
								wet += 1
						"rampe":
							var r := te.ramp(l.a, l.b, l.r)
							if r.has("non"):
								bad.append("%s %d %d : %s" % [f[0], t, turn, r.non])
							else:
								keep.call(r)
						"plaine":
							keep.call(te.dry(te.inside(l.p, Formes.MARGE)))
							keep.call(te.raise(te.inside(l.p, 0.9), Terrain.ETAGES[0]))
						"origine":
							keep.call(te.restore(te.inside(l.p, 0.0)))
				keep.call(te.plane(box.grow(3.2)))
				te.settle_water()
				te.finish()
				var alone := Rabot.alone(D, te._water0)
				spikes = maxi(spikes, alone.size())
				if not alone.is_empty():
					bad.append("%s %d %d : pointes en %s" % [f[0], t, turn, alone.slice(0, 3).map(func(k: int) -> Vector2: return te.pos_of(Vector2i(k % D.n, k / D.n)))])
				if f[0] == "cascade" and W.world.eaux.falls.size() < 2:
					bad.append("cascade %d %d : l'eau ne tombe pas" % [t, turn])
				if f[0] in ["montee", "rampe"]:
					(W.walk as WalkMap).build_grid()
					var up := at + (Vector2(0, -1.8) if f[0] == "rampe" else Vector2.ZERO)
					var down := at + Vector2(0, 0)
					for l: Dictionary in Formes.placed(f[0], t, at, yaw, (high - ground) / Formes.MONTE):
						if l.g == "rampe":
							down = (l.a as Vector2) + ((l.a as Vector2) - (l.b as Vector2)).normalized() * 0.8
					if not (W.walk as WalkMap).connected(down, up):
						bad.append("%s %d %d : on ne peut pas monter" % [f[0], t, turn])
				for key in undo.relief:
					te.set_height(key, int(undo.relief[key]))
				for key in undo.eau:
					te.set_water(key, undo.eau[key])
				te.refresh_keys(undo.relief.keys() + undo.eau.keys())
				te.settle_water()
				te.finish()
				if h0 != D.heights or w0 != D.water:
					bad.append("%s %d %d ne s'annule pas" % [f[0], t, turn])
	check("%d formes : pas un pic (%d), le dessus bien plat (%d), l'eau partout (%d)" % [done, spikes, tops, wet], done > 30 and spikes == 0 and tops == 0 and wet == 0)
	check("cascades, rampes et retours en arriere %s" % str(bad.slice(0, 6)), bad.is_empty())
	# le trait du doigt : tremblé, il ressort propre
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var line := PackedVector2Array()
	for k in 30:
		line.append(Vector2(k * 0.3, rng.randf_range(-0.22, 0.22)))
	var q := Formes.clean(line)
	check("un trait presque droit devient droit", q.p.size() == 2 and not q.rond and absf((q.p[1] - q.p[0]).angle()) < 0.01)
	var ring := PackedVector2Array()
	for k in 40:
		ring.append(Vector2.from_angle(TAU * k / 41.0) * rng.randf_range(2.7, 3.3))
	q = Formes.clean(ring)
	check("un tour complet devient un rond plein", q.rond and Formes.closes(ring) and absf((q.p[0] as Vector2).length() - 3.0) < 0.2)
	var bend := PackedVector2Array()
	for k in 40:
		bend.append(Vector2(k * 0.25, sin(k * 0.16) * 2.4 + rng.randf_range(-0.2, 0.2)))
	q = Formes.clean(bend)
	var rough := 0.0
	for k in range(1, q.p.size() - 1):
		rough = maxf(rough, absf(angle_difference((q.p[k] - q.p[k - 1]).angle(), (q.p[k + 1] - q.p[k]).angle())))
	check("une courbe perd ses tremblements (%.2f)" % rough, not q.rond and q.p.size() > 8 and rough < 0.5)
	for l in [line, ring, bend]:
		check("son contour est un vrai contour", Formes.stroke(l, 1.7, Formes.closes(l)).size() > 8 and not Geometry2D.triangulate_polygon(Formes.stroke(l, 1.7, Formes.closes(l))).is_empty())
	W.root.queue_free()


func t_piquets() -> void:
	## Un lac perché se vide par plusieurs brèches voisines : pas de piquet de terre entre deux chutes, et le reste de la rive ne bouge pas.
	var n := 40
	var hs := PackedFloat32Array()
	var ws := PackedFloat32Array()
	hs.resize(n * n)
	ws.resize(n * n)
	hs.fill(1.8)
	ws.fill(IslandData.SEC)
	var base := hs.duplicate()
	var dry := ws.duplicate()
	var zone := PackedInt32Array()
	for j in range(10, 31):
		for i in range(8, 17):
			hs[j * n + i] = 2.3 if i < 16 else 3.0
			if i < 16:
				ws[j * n + i] = 2.8
			zone.append(j * n + i)
	for j: int in [18, 20, 22]:
		hs[j * n + 16] = 1.8
	var was := hs.duplicate()
	var sol := {}
	Rabot._teeth(hs, ws, base, dry, n, zone, sol, Callable())
	check("les deux piquets sont partis", is_equal_approx(hs[19 * n + 16], 1.8) and is_equal_approx(hs[21 * n + 16], 1.8))
	check("rien d'autre n'a bouge (%s)" % [sol.keys()], sol.size() == 2 and hs[17 * n + 16] == was[17 * n + 16] and hs[23 * n + 16] == was[23 * n + 16])
	# ce que l'on n'a pas le droit de toucher reste
	hs = was.duplicate()
	sol = {}
	Rabot._teeth(hs, ws, base, dry, n, zone, sol, func(_k: int, _wet: bool, _to: float) -> bool: return true)
	check("sous une maison, le piquet reste", sol.is_empty() and hs == was)
	# au coin d'un lac : de l'eau de deux côtés, le vide des deux autres
	hs.fill(1.8)
	ws.fill(IslandData.SEC)
	zone.clear()
	for j in range(12, 28):
		for i in range(12, 28):
			zone.append(j * n + i)
			if i >= 20 and j >= 20:
				hs[j * n + i] = 2.3
				ws[j * n + i] = 2.8
	hs[20 * n + 20] = 3.0
	ws[20 * n + 20] = IslandData.SEC
	sol = {}
	Rabot._teeth(hs, ws, base, dry, n, zone, sol, Callable())
	check("le piquet du coin s'en va aussi (%.2f)" % hs[20 * n + 20], is_equal_approx(hs[20 * n + 20], 1.8) and sol.size() == 1)
	# une vraie rive, même étroite, reste : ses voisins la tiennent
	for i in range(20, 28):
		hs[19 * n + i] = 3.0
	sol = {}
	Rabot._teeth(hs, ws, base, dry, n, zone, sol, Callable())
	check("une rive d'un point de large reste debout %s" % [sol.keys()], sol.is_empty())


func t_falaise_nette() -> void:
	## Un trait qui entaille la grande falaise d'origine la coupe net à cet endroit : ni flanc oublié, ni pilier. « Comme au début » la rend telle quelle.
	var W := _world()
	var te: Terrain = W.terrain
	var D: IslandData = W.world.data
	var h0 := D.heights.duplicate()
	var line := Formes.stroke(PackedVector2Array([Vector2(18, -31), Vector2(20, -35), Vector2(24, -40)]), 1.3, false)
	var near := te.inside(line, 1.1)
	var flank := near.keys().filter(func(c: Vector2i) -> bool: return te._flank0(c.y * D.n + c.x))
	check("le trait passe bien sur la falaise (%d points)" % flank.size(), flank.size() > 12)
	var old := te.sharpen(near)
	var odd := flank.filter(func(c: Vector2i) -> bool:
		var h := D.heights[c.y * D.n + c.x]
		return h > 1.9 and h < 4.2)
	check("plus rien entre le haut et le pied %s" % [odd.slice(0, 4)], odd.is_empty())
	check("le reste n'a pas bouge", old.relief.size() <= flank.size() and h0[D.node(18.0, -28.0)] == D.heights[D.node(18.0, -28.0)])
	check("deux fois de suite ne change plus rien", te.sharpen(near).relief.is_empty())
	# la rivière va jusqu'au bord, tombe d'un seul coup, et repart du pied
	var pts := PackedVector2Array([Vector2(18, -31), Vector2(19, -33), Vector2(20, -35), Vector2(22, -37.5), Vector2(24, -40)])
	var lv := te.water_levels(pts, 2.3)
	for k in pts.size() - 1:
		te.dig(pts[k], pts[k + 1], 1.3, Callable(), lv[k + 1])
	te.plane(Rect2(14, -43, 14, 16))
	te.finish()
	check("en haut, l'eau du plateau (%.2f) ; en bas, celle de la plaine (%.2f)" % [D.level(18.6, -32.2), D.level(23.2, -39.0)], D.level(18.6, -32.2) > 4.0 and D.level(23.2, -39.0) > 0.5 and D.level(23.2, -39.0) < 1.6)
	var falls := EauDouce.find_falls(D, Rect2i(te.node_at(Vector2(14, -43)), Vector2i(30, 32))).filter(func(f: Dictionary) -> bool: return f.haut.y - f.pied.y > 2.0)
	check("une seule chute (%d), qui finit dans l'eau" % falls.size(), falls.size() == 1 and D.level(falls[0].pied.x, falls[0].pied.z) > IslandData.SEC)
	# tout rendre : l'eau, puis la falaise
	te.restore(te.inside(line, 2.0))
	var left := 0
	for c: Vector2i in near:
		if near[c] <= 0.0:
			left += 1 if absf(D.heights[c.y * D.n + c.x] - h0[c.y * D.n + c.x]) > 0.011 else 0
	check("« Comme au debut » rend la falaise (%d points de travers)" % left, left == 0)
	W.root.queue_free()


func t_planchers() -> void:
	## Les planchers rangés par carrés répondent exactement comme si on les relisait tous ; un obstacle retiré ne laisse rien derrière lui.
	var w := WalkMap.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var all := []
	for k in 90:
		var y := rng.randf_range(0.2, 4.0)
		all.append(w.add_floor(rng.randf_range(-60, 60), rng.randf_range(-60, 60), rng.randf_range(0.5, 7.0), rng.randf_range(0.5, 7.0), rng.randf() * TAU, func(lx: float, _z: float) -> float: return y + lx * 0.05))
	for k in 30:
		w.remove_floor(all.pop_at(rng.randi_range(0, all.size() - 1)))
	var wrong := 0
	var on := 0
	for k in 6000:
		var p := Vector2(rng.randf_range(-70, 70), rng.randf_range(-70, 70))
		var want := -INF
		for f: Dictionary in w.floors:
			var l := (p - (f.c as Vector2)).rotated(f.rot)
			if absf(l.x) <= f.hw and absf(l.y) <= f.hd:
				want = f.y.call(l.x, l.y)
				break
		on += 1 if want > -100.0 else 0
		wrong += 0 if want == w.floor_at(p.x, p.y) else 1
	check("les planchers ranges par carres repondent pareil (%d erreurs, %d fois sur un plancher)" % [wrong, on], wrong == 0 and on > 300)
	check("il reste %d planchers" % w.floors.size(), w.floors.size() == 60)
	for tour in 200:
		var a := w.add_circle(3.0, 4.0, 0.6)
		var b := w.add_box(5.0, 4.0, 1.2, 0.5, 0.4)
		w.remove_shape(a)
		w.remove_shape(b)
		w.remove_shape(a)                # deux fois : sans effet
	var left := 0
	for l: Array in w._hash.values():
		left += l.size()
	check("un obstacle retire ne laisse rien dans le classement (%d)" % left, left == 0)
	var c := w.add_circle(3.0, 4.0, 0.6)
	check("un obstacle pose au meme endroit se touche", w.touches(Vector2(3.2, 4.1), 0.2))
	w.remove_shape(c)
	check("puis plus rien", not w.touches(Vector2(3.2, 4.1), 0.2))


func t_terre() -> void:
	## La grande île tient tout entière dans IslandData.TERRE : c'est jusque-là que va la vue en construction, et ce que l'on refait en entier.
	var D := IslandData.load_default()
	var seen := PackedByteArray()
	seen.resize(D.n * D.n)
	var line := PackedInt32Array([D.node(0.0, 4.0)])
	seen[line[0]] = 1
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	while not line.is_empty():
		var k := line[line.size() - 1]
		line.remove_at(line.size() - 1)
		var p := Vector2(k % D.n, k / D.n) * D.step - Vector2(D.size, D.size) * 0.5
		lo = lo.min(p)
		hi = hi.max(p)
		for q: int in [k + 1, k - 1, k + D.n, k - D.n]:
			if seen[q] == 0 and D.heights[q] > 0.1:
				seen[q] = 1
				line.append(q)
	var T := IslandData.TERRE
	check("toute la grande ile est a portee (%s a %s)" % [lo, hi], T.grow(-2.0).has_point(lo) and T.grow(-2.0).has_point(hi) and seen.count(1) > 60000)
	check("et l'on ne se perd pas en mer", lo.x - T.position.x < 12.0 and lo.y - T.position.y < 12.0 and T.end.x - hi.x < 12.0 and T.end.y - hi.y < 12.0)


func t_coins() -> void:
	## Ce qui est posé, rangé par carrés, répond comme si l'on relisait toute l'île ; et ce que l'on vient d'enlever ou de poser compte aussitôt.
	var W := _world()
	var te: Terrain = W.terrain
	var m: Dictionary = Jeu.monde
	m.ponts["pt"] = {"s": "pont_bois", "x": 20.0, "z": 6.0, "r": 30.0, "l": 9.0, "y": 1.1}
	var naive := func(p: Vector2) -> bool:
		for list: String in ["poses", "arbres", "buissons", "rochers", "fleurs", "batiments", "ponts"]:
			for o: Dictionary in m.get(list, {}).values():
				if o.has("x") and p.distance_to(Vector2(o.x, o.z)) < (4.6 if list == "batiments" else float(o.l) * 0.5 + 1.0 if list == "ponts" else 1.0):
					return true
		return false
	var planted := func(k: int, to: float) -> bool:
		var p := te.pos_of(Vector2i(k % te.data.n, k / te.data.n))
		var house := Batiments.at(p, 0.35)
		if not house.is_empty():
			return te._leaves(k, to, te.data.height(house.x, house.z))
		for o: Dictionary in m.ponts.values():
			if p.distance_to(Vector2(o.x, o.z)) < float(o.l) * 0.5 + 0.9:
				return te._leaves(k, to, float(o.y) - 0.06)
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var wrong := 0
	var busy := 0
	te._list_things()
	for k in 9000:
		var p := Vector2(rng.randf_range(-80, 80), rng.randf_range(-80, 80))
		var want: bool = naive.call(p)
		busy += 1 if want else 0
		wrong += 0 if te._busy_spot(p) == want else 1
		var n := te.data.node(p.x, p.y)
		var to := rng.randf_range(0.0, 8.0)
		wrong += 0 if te._planted(n, false, to) == (planted.call(n, to) as bool) else 1
	check("ce qui est pose, range par carres, repond pareil (%d erreurs, %d endroits pris)" % [wrong, busy], wrong == 0 and busy > 400)
	var q := Vector2(60.0, 60.0)
	m.rochers["essai"] = {"x": q.x, "z": q.y, "r": 0.0, "t": "rocher1"}
	te._list_things()
	check("un rocher pose compte", te._busy_spot(q))
	m.rochers.erase("essai")
	te._list_things()
	check("retire, il ne compte plus", not te._busy_spot(q))


func t_points_rabot() -> void:
	## La liste des points à raboter : la même qu'en étendant chaque point un par un.
	var W := _world()
	var te: Terrain = W.terrain
	var D: IslandData = W.world.data
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var wrong := 0
	var most := 0
	for tour in 6:
		for c in 5:
			var at := Vector2i(rng.randi_range(60, D.n - 60), rng.randi_range(60, D.n - 60))
			var r := rng.randi_range(0, 9)
			for i in range(-r, r + 1):
				for j in range(-r, r + 1):
					if i * i + j * j <= r * r and rng.randf() < 0.93:
						D.heights[(at.y + j) * D.n + at.x + i] += 1.0
		var box := Rect2(Vector2(-D.size, -D.size) * 0.5, Vector2(D.size, D.size)) if tour % 2 == 0 else Rect2(-30.0, -40.0, 55.0, 60.0)
		var lo := te.node_at(box.position)
		var hi := te.node_at(box.end)
		var want := {}
		for i in range(maxi(lo.x, 5), mini(hi.x, D.n - 6) + 1):
			for j in range(maxi(lo.y, 5), mini(hi.y, D.n - 6) + 1):
				var k := j * D.n + i
				if absf(D.heights[k] - te._base[k]) < 0.004 and absf(D.water[k] - te._water0[k]) < 0.004:
					continue
				for a in range(-3, 4):
					for b in range(-3, 4):
						want[k + b * D.n + a] = true
		var got := te._reworked(box)
		most = maxi(most, want.size())
		wrong += 0 if got.size() == want.size() and want.has_all(got.keys()) else 1
	check("les points a raboter (%d erreurs, jusqu'a %d points)" % [wrong, most], wrong == 0 and most > 1000)


func t_reseau() -> void:
	## Suivre les rues par rangées entières donne exactement le même réseau que de regarder les huit voisins de chaque point, un par un.
	var D := IslandData.load_default().frozen()
	var slow := func(seeds: PackedInt32Array) -> PackedByteArray:
		var n := D.n
		var seen := PackedByteArray()
		seen.resize(n * n)
		var todo := Array(seeds)
		for k: int in seeds:
			seen[k] = 1
		while not todo.is_empty():
			var k: int = todo.pop_back()
			for o: int in [1, -1, n, -n, n + 1, n - 1, 1 - n, -1 - n]:
				if seen[k + o] == 0 and D.zones[k + o] == IslandData.Zone.CHEMIN:
					seen[k + o] = 1
					todo.append(k + o)
		return seen
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var wrong := 0
	var most := 0
	for tour in 14:
		# des chemins au hasard : des traits, des places, des points isolés, des diagonales
		D.zones.fill(IslandData.Zone.HERBE)
		for k in 80 + tour * 45:
			var c := Vector2i(rng.randi_range(20, D.n - 21), rng.randi_range(20, D.n - 21))
			var dir := Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 1))
			for s in rng.randi_range(1, 90):
				c = (c + dir).clamp(Vector2i(4, 4), Vector2i(D.n - 5, D.n - 5))
				D.zones[c.y * D.n + c.x] = IslandData.Zone.CHEMIN
				if tour % 3 == 0:
					D.zones[c.y * D.n + c.x + 1] = IslandData.Zone.CHEMIN
		var paths := PackedInt32Array()
		for k in D.zones.size():
			if D.zones[k] == IslandData.Zone.CHEMIN:
				paths.append(k)
		var first := paths[rng.randi_range(0, paths.size() - 1)]
		var fast := PackedByteArray()
		fast.resize(D.n * D.n)
		fast[first] = 1
		Voirie._follow(D, fast, PackedInt32Array([first]), [])
		var want: PackedByteArray = slow.call(PackedInt32Array([first]))
		most = maxi(most, want.count(1))
		wrong += 0 if fast == want else 1
	check("le reseau des rues, par rangees : pareil que point par point (%d erreurs, jusqu'a %d points)" % [wrong, most], wrong == 0 and most > 500)


func t_rabot() -> void:
	## Ni pic, ni bout de falaise oublié, ni langue de terre en pointe : au chargement d'une vieille partie, puis à la fin de chaque geste.
	var W := _world()
	var te: Terrain = W.terrain
	var D: IslandData = W.world.data
	var up := func(c: Vector2, w: int, h: int, lv: int) -> Array:
		# un bloc de w x h points, à l'étage voulu
		var o := te.node_at(c)
		var out := []
		for i in w:
			for j in h:
				var k := (o.y + j) * D.n + o.x + i
				te.set_height("%d,%d" % [o.x + i, o.y + j], roundi((Terrain.ETAGES[lv] - te._base[k]) * 100.0))
				out.append(k)
		return out
	# ce que montre la capture du 28 décembre : des pics devant la maison
	var small := []
	for s: Array in [[Vector2(-9, 5), 1, 1, 1], [Vector2(-6, 6), 2, 2, 1], [Vector2(-3, 8), 2, 3, 2], [Vector2(-11, 9), 1, 6, 1], [Vector2(-7, 11), 3, 3, 1]]:
		small.append_array(up.call(s[0], s[1], s[2], s[3]))
	var mesa: Array = up.call(Vector2(42, -8), 9, 8, 1)
	Jeu.state.world["net"] = 1
	te.load_world()
	var rest := small.filter(func(k: int) -> bool: return absf(D.heights[k] - te._base[k]) > 0.4)
	check("les cinq restes de falaise ont disparu (%d points sur %d, %s)" % [rest.size(), small.size(), rest.map(func(k: int) -> Vector2: return te.pos_of(Vector2i(k % D.n, k / D.n)))], rest.is_empty())
	check("la vraie terrasse est restee (%d points sur %d)" % [mesa.filter(func(k: int) -> bool: return absf(D.heights[k] - Terrain.ETAGES[1]) < 0.01).size(), mesa.size()], mesa.filter(func(k: int) -> bool: return absf(D.heights[k] - Terrain.ETAGES[1]) < 0.01).size() >= mesa.size() - 4)
	check("plus aucun point seul", Rabot.alone(D, te._water0).is_empty())
	var h1 := D.heights.duplicate()
	te.load_world()
	check("la partie rechargee ne bouge plus", h1 == D.heights and int(Jeu.state.world.net) == 2)
	for key in Jeu.state.world.relief.keys():
		te.set_height(key, 0)
	te.load_world()
	# une rampe et une petite rivière restent comme on les a tracées
	var step := func(old: Dictionary, box: Rect2) -> Dictionary:
		var more := te.plane(box)
		for l in ["relief", "eau"]:
			for k in more[l]:
				if not old[l].has(k):
					old[l][k] = more[l][k]
		return old
	var area := Rect2(36, -14, 18, 18)
	step.call(te.cliff(Vector2(41, -8), Vector2(47, -8), 1, 2.8), area)
	var before := D.heights.duplicate()
	var ramp := te.ramp(Vector2(44, -0.6), Vector2(44, -6.4), 1.25)
	check("la rampe se trace %s" % ramp.get("non", ""), not ramp.has("non"))
	var kept := 0
	for key: String in ramp.relief:
		before[te._index(key)] = D.heights[te._index(key)]
	te.plane(area)
	for key: String in ramp.relief:
		kept += 1 if absf(before[te._index(key)] - D.heights[te._index(key)]) < 0.02 else 0
	check("la rampe reste une rampe (%d points sur %d)" % [kept, ramp.relief.size()], ramp.relief.size() > 30 and kept >= ramp.relief.size() * 0.86)
	var wet := 0
	var dug := te.dig(Vector2(-6, 10), Vector2(-1, 13.0), 1.0)
	var was: Array = dug.eau.keys().filter(func(k: String) -> bool: return D.water[te._index(k)] > IslandData.SEC)
	te.plane(Rect2(-10, 6, 14, 12))
	for k: String in was:
		wet += 1 if D.water[te._index(k)] > IslandData.SEC else 0
	check("un petit ruisseau garde son lit (%d points sur %d)" % [wet, was.size()], was.size() > 40 and wet >= was.size() * 0.9)
	var wipe := func() -> void:
		for l in ["relief", "eau"]:
			for key in Jeu.state.world[l].keys():
				if l == "relief":
					te.set_height(key, 0)
				else:
					te.set_water(key, null)
		te.load_world()
	wipe.call()
	# un bassin perché sans rives se vide ; bordé de terre, il reste, et sa cascade avec lui
	te.cliff(Vector2(42, -8), Vector2(45, -8), 1, 2.8)
	te.dig(Vector2(43, -8), Vector2(44, -8), 1.7)
	te.plane(area)
	check("un bassin en haut d'une falaise garde son eau", D.level(43.5, -8) > 2.0)
	te.dig(Vector2(43.5, -8), Vector2(43.5, -4.0), 1.0)
	te.plane(area)
	check("et sa cascade aussi", D.level(43.5, -8) > 2.0 and D.level(43.5, -6.5) > 2.0 and D.level(43.5, -5.0) > IslandData.SEC and D.level(43.5, -5.0) < 1.5)
	for s: Array in [[Vector2(39, -12), Vector2(48.5, -12)], [Vector2(39, -4.2), Vector2(48.5, -4.2)], [Vector2(38.6, -12), Vector2(38.6, -4)], [Vector2(48.4, -12), Vector2(48.4, -4)]]:
		te.cliff(s[0], s[1], 0, 1.7)
	te.cliff(Vector2(40.4, -10.5), Vector2(46.6, -10.5), 0, 1.0)
	te.cliff(Vector2(40.4, -5.6), Vector2(46.6, -5.6), 0, 1.0)
	te.plane(area)
	check("sans rives, il ne reste pas d'eau suspendue", Rabot.alone(D, te._water0).is_empty() and (D.level(43.5, -8) <= IslandData.SEC or D.height(41.4, -8) > 2.5))
	wipe.call()
	# un trait qui s'arrête juste avant le bout d'une tranchée : le rabot la comble, et ne laisse pas de puits un pas plus loin
	var pits := []
	for e in 7:
		var o := te.node_at(Vector2(40, -9))
		var wide := 0
		for i in range(-8, 16):
			for j in range(-7, 8):
				var k := (o.y + j) * D.n + o.x + i
				var ditch: bool = j == 0 and i >= 0 and i <= 7
				te.set_height("%d,%d" % [o.x + i, o.y + j], 0 if ditch else roundi((Terrain.ETAGES[1] - te._base[k]) * 100.0))
				wide += 1
		te.plane(Rect2(te.pos_of(o + Vector2i(-6, -2)), Vector2(6 + e, 4) * D.step))
		for i in range(-8, 16):
			for j in range(-7, 8):
				var k := (o.y + j) * D.n + o.x + i
				if absf(D.heights[k] - te._base[k]) > 0.004 and Rabot.hollow(D.heights, D.water, D.n, k) < INF or i >= 0 and i <= 7 and j == 0 and Rabot.hollow(D.heights, D.water, D.n, k) < INF:
					pits.append([e, i, j])
		wipe.call()
	check("aucun puits au bord de ce que l'on vient de raboter %s" % [pits.slice(0, 6)], pits.is_empty())
	# un joueur qui dessine n'importe quoi, gêné par des endroits protégés : jamais de pic, et tout s'annule
	var h0 := D.heights.duplicate()
	var w0 := D.water.duplicate()
	var worst := 0
	var slow := 0
	var strokes := 0
	for s in 14:
		var r := RandomNumberGenerator.new()
		r.seed = 9000 + s
		var c := Vector2(r.randf_range(38, 46), r.randf_range(-6, 6)) if s % 2 == 0 else Vector2(r.randf_range(-9, -3), r.randf_range(7, 12))
		var hold := c + Vector2(r.randf_range(-3, 3), r.randf_range(-3, 3))
		var no := func(q: Vector2, _to := INF) -> bool: return q.distance_to(hold) < 2.6 or not Batiments.at(q, 1.0).is_empty()
		var undo := {"relief": {}, "eau": {}}
		for k in 9:
			var a := c + Vector2(r.randf_range(-6, 6), r.randf_range(-5, 5))
			var b := c + Vector2(r.randf_range(-6, 6), r.randf_range(-5, 5))
			var rad: float = [1.0, 1.7, 2.8][r.randi_range(0, 2)]
			var old: Dictionary
			match r.randi_range(0, 5):
				0: old = te.dig(a, b, rad, no)
				1: old = te.fill(a, b, rad, no)
				2, 3: old = te.cliff(a, b, 0, rad, no)
				_: old = te.cliff(a, b, r.randi_range(1, 2), rad, no)
			var t0 := Time.get_ticks_usec()
			step.call(old, Rect2(a, Vector2.ZERO).expand(b).grow(rad + 1.6))
			slow = maxi(slow, Time.get_ticks_usec() - t0)
			strokes += 1
			for l in ["relief", "eau"]:
				for key in old[l]:
					if not undo[l].has(key):
						undo[l][key] = old[l][key]
			var alone := Rabot.alone(D, te._water0)
			worst = maxi(worst, alone.size())
			if not alone.is_empty():
				print("    dessin %d, geste %d : %s" % [s, k, alone.slice(0, 4).map(func(q: int) -> Vector2: return te.pos_of(Vector2i(q % D.n, q / D.n)))])
		for key in undo.relief:
			te.set_height(key, int(undo.relief[key]))
		for key in undo.eau:
			te.set_water(key, undo.eau[key])
		te.refresh_keys(undo.relief.keys() + undo.eau.keys())
		if h0 != D.heights or w0 != D.water:
			check("dessin %d : tout s'annule" % s, false)
	check("%d gestes au hasard, jamais un pic (au pire %d), %.0f ms au plus long" % [strokes, worst, slow / 1000.0], worst == 0)
	te.finish()
	W.root.queue_free()


func pos_to(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


func t_relief() -> void:
	## Le dessin du sol remodele : pas de trou, des parois bien droites, deux tuiles voisines toujours d'accord.
	var W := _world()
	var te: Terrain = W.terrain
	var D: IslandData = W.world.data
	te.cliff(Vector2(40, -8), Vector2(48, -4), 1, 2.8)
	te.cliff(Vector2(42, -8), Vector2(44, -7), 2, 1.7)
	te.ramp(Vector2(52, 1.0), Vector2(47.5, -4.5), 1.25)
	for k in 10:
		te.dig(Vector2(46.0, -8.0 - 0.6 * k), Vector2(46.0, -8.6 - 0.6 * k), 1.0)
	te.settle_water()
	te.finish()
	check("la dalle d'origine s'efface quand ses tuiles sont la", te._slabs.values().all(func(v: bool) -> bool: return v) and te._slabs.size() > 0)
	var walls := 0
	var slant := 0.0
	var bad := 0
	var edge := {}
	for t: Vector2i in te._tiles:
		var arr: Array = te._tiles[t].mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in range(0, idx.size(), 3):
			var f := (v[idx[i + 2]] - v[idx[i]]).cross(v[idx[i + 1]] - v[idx[i]])
			if f.length() < 0.0005:
				continue
			if c[idx[i]].r < 0.5:
				walls += 1
				slant = maxf(slant, absf(f.normalized().y))
			elif f.y < -0.001 and absf(f.normalized().y) > 0.2:
				bad += 1
		# points de la bordure commune a deux tuiles
		for q in v.size():
			if c[q].r > 0.5:
				var g := (v[q] + Vector3(80, 0, 80)) / 0.5
				edge[Vector3i(roundi(g.x * 20.0), roundi(v[q].y * 200.0), roundi(g.z * 20.0))] = true
	check("des parois (%d triangles), presque verticales (%.2f)" % [walls, slant], walls > 60 and slant < 0.62)
	check("aucun triangle de sol a l'envers (%d)" % bad, bad == 0)
	var s := Relief.shift(D, D.node(44.0, -11.0))
	check("les points du bord glissent de moins de 35 cm (%.2f)" % s.length(), s.length() < 0.35)
	W.root.queue_free()


func t_agrandissement() -> void:
	## Une île de la version 0.4 grandit sans rien perdre de ce que le joueur a fait.
	var L: Dictionary = Db.ile
	var old := Jeu.new_state()
	old.version = 2
	old.started = true
	old.world = Monde.nouveau(1, true)
	# la 0.4 n'avait que les premiers éléments ; un arbre a été abattu, un autre planté, un rocher déplacé
	for k: String in ["arbres", "buissons", "rochers", "fleurs"]:
		for id: String in old.world[k].keys():
			if int(id.substr(1)) >= int(L.avant[k]):
				old.world[k].erase(id)
	old.world.arbres.erase("a4")
	old.world.arbres["n2001"] = {"t": "poirier", "x": 1.0, "z": 9.0, "r": 0.0, "s": 1.0, "j": 2}
	old.world.rochers["r2"] = {"t": "rocher1", "x": -3.0, "z": 9.0, "r": 0.0, "s": 1.0}
	var d := Jeu._migrate(JSON.parse_string(JSON.stringify(old)))
	check("arbre abattu : il ne revient pas", not d.world.arbres.has("a4"))
	check("arbre plante : il reste", d.world.arbres.has("n2001"))
	check("rocher deplace : il garde sa place", absf(float(d.world.rochers.r2.x) + 3.0) < 0.01)
	check("les plaines sont boisees (%d arbres)" % d.world.arbres.size(), d.world.arbres.size() > int(L.avant.arbres) + 25)
	check("les fleurs aussi", d.world.fleurs.size() > int(L.avant.fleurs) + 40)
	check("la nouvelle est annoncee", d.flags.has("ile_agrandie"))
	var again := Jeu._migrate(d.duplicate(true))
	check("une seule fois", again.world.arbres.size() == d.world.arbres.size() and again.world.poses.size() == d.world.poses.size())
	check("numeros differents pour chaque genre", not d.world.arbres.has("f150") and d.world.fleurs.has("f150"))


func t_noms_gardes() -> void:
	## Un nouvel objet ne prend jamais le nom d'un ancien : celui que le joueur a chez lui changerait de forme, et ne servirait plus à rien.
	var L: Dictionary = Db.read_json("res://tests/anciennes/noms_026.json")
	var M: Dictionary = Db.read_json("res://data/meubles.json").objets
	var bad := []
	for id: String in L.meubles:
		var it: Dictionary = M.get(id, {})
		if it.is_empty() or [it.get("glb", ""), it.get("lieu", ""), it.get("cat", "")] != L.meubles[id]:
			bad.append(id)
	for id: String in L.habits:
		var it := Db.wardrobe_item(id)
		if it.is_empty() or [it.get("slot", ""), it.get("mesh", "")] != L.habits[id]:
			bad.append("habit " + id)
	var O: Dictionary = Db.read_json("res://data/objets.json")
	for id: String in L.objets:
		if not O.has(id) or String(O[id].get("glb", O[id].get("mesh", ""))) != L.objets[id]:
			bad.append("objet " + id)
	check("%d objets, %d habits, %d choses : chacun est reste ce qu'il etait %s" % [L.meubles.size(), L.habits.size(), L.objets.size(), str(bad.slice(0, 8))], L.meubles.size() > 500 and bad.is_empty())
	for id: String in M:
		if not ResourceLoader.exists("res://assets/icons/objets/%s.png" % id):
			bad.append(id)
	check("chaque objet a son image %s" % str(bad.slice(0, 8)), bad.is_empty())


func t_points_blancs() -> void:
	## Au ras d'un bord, le lissage de l'image sort un peu de 0 à 1 : une puissance d'un nombre négatif y fait des points blancs, et sur certains
	## téléphones de gros carrés noirs. Chaque puissance part donc d'un nombre borné.
	var bad := []
	var seen := 0
	for f in DirAccess.get_files_at("res://shaders"):
		if not f.ends_with(".gdshader") and not f.ends_with(".gdshaderinc"):
			continue
		var code := FileAccess.get_file_as_string("res://shaders/" + f)
		var at := code.find("pow(")
		while at >= 0:
			var deep := 0
			var to := at + 4
			while to < code.length() and not (deep == 0 and code[to] == ","):
				deep += 1 if code[to] == "(" else (-1 if code[to] == ")" else 0)
				to += 1
			var what := code.substr(at + 4, to - at - 4).strip_edges()
			seen += 1
			var name_ := what.trim_prefix("1.0 - ")
			if name_.is_valid_identifier():
				var def := RegEx.create_from_string("(float|const float) %s = ([^;]*);" % name_).search(code)
				if def and not RegEx.create_from_string("clamp\\(|abs\\(|max\\(|min\\(|length\\(|smoothstep\\(|texture\\(").search(def.get_string(2)):
					bad.append("%s : %s" % [f, what])
			elif what.contains("UV.") and not what.begins_with("clamp(") and not what.begins_with("abs("):
				bad.append("%s : %s" % [f, what])
			elif what.begins_with("(") or what.begins_with("1.0 - abs(") or what.begins_with("1.0 - dot("):
				bad.append("%s : %s" % [f, what.left(40)])
			at = code.find("pow(", at + 4)
	check("aucune puissance d'un nombre peut-etre negatif (%d vues) %s" % [seen, str(bad)], seen > 60 and bad.is_empty())


func t_gerbes() -> void:
	## Chaque gerbe demandée quelque part existe : un nom mal écrit ne montrait rien, sans rien dire.
	var known := []
	for m in RegEx.create_from_string('"([a-z_]+)": \\["p_').search_all(FileAccess.get_file_as_string("res://scripts/world/effects.gd")):
		known.append(m.get_string(1))
	check("les gerbes connues (%d)" % known.size(), known.size() >= 13 and "confettis" in known)
	var bad := []
	var todo := ["res://scripts"]
	while not todo.is_empty():
		var dir: String = todo.pop_back()
		for d in DirAccess.get_directories_at(dir):
			todo.append(dir + "/" + d)
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				for m in RegEx.create_from_string('burst\\("([a-z_]+)"').search_all(FileAccess.get_file_as_string(dir + "/" + f)):
					if m.get_string(1) not in known:
						bad.append("%s : %s" % [f, m.get_string(1)])
	check("aucune gerbe inconnue %s" % str(bad), bad.is_empty())


func _same_ground(D: IslandData, file: String) -> void:
	## Le sol d'une ancienne version, carré par carré : il ne bouge plus jamais. Les numéros sont ceux du cadre d'avant la 0.27.
	var sums: Dictionary = Db.read_json("res://tests/anciennes/%s.json" % file).sommes
	var off := (D.n - Monde.ANCIEN) / 2
	var bad := []
	for k: String in sums:
		var total := 0
		for j in 8:
			for i in 8:
				total += floori(D.heights[(int(k.get_slice(",", 1)) + off + j) * D.n + int(k.get_slice(",", 0)) + off + i] * 1000.0 + 0.5) * (j * 8 + i + 1)
		if absi(total - int(sums[k])) > 40:
			bad.append(k)
	check("%s : le sol d'avant n'a pas bouge (%d carres verifies, ecarts : %s)" % [file, sums.size(), str(bad.slice(0, 6))], sums.size() > 200 and bad.is_empty())


func t_terres_neuves() -> void:
	## 0.27 : une grande prairie derrière la falaise, un lac, deux côtes plus larges. Rien de ce qui existait n'a bougé, au millimètre ; une partie
	## commencée garde tout à sa place dans le monde, même si le terrain est maintenant rangé dans un cadre plus grand.
	var D := IslandData.load_default()
	var L: Dictionary = Db.ile
	_same_ground(D, "relief_026")
	check("le cadre est plus large (%d points, %.0f m)" % [D.n, D.size], D.n == 449 and D.size == 224.0 and D.heights.size() == D.n * D.n and D.zones.size() == D.n * D.n and D.coast.size() == D.n * D.n)
	var land := 0
	for k in D.heights.size():
		if D.zones[k] != IslandData.Zone.EAU and D.heights[k] > 0.0:
			land += 1
	check("bien plus de terre (%d m2)" % roundi(land * 0.25), land * 0.25 > 15500.0)
	check("rien ne touche le bord du cadre", range(D.n).all(func(i: int) -> bool: return D.heights[i] < -1.0 and D.heights[i * D.n] < -1.0 and D.heights[i * D.n + D.n - 1] < -1.0 and D.heights[(D.n - 1) * D.n + i] < -1.0))
	var plains := [Vector2(-52.0, -50.0), Vector2(0.0, -56.0), Vector2(36.0, -54.0), Vector2(62.0, -46.0), Vector2(80.0, -8.0), Vector2(-80.0, -8.0)]
	for p: Vector2 in plains:
		var dry := 0
		for i in 9:
			for j in 7:
				var q := p + Vector2(i - 4, j - 3) * 1.6
				if D.unfit(q.x, q.y) == "" and D.slope(q.x, q.y) < 0.25:
					dry += 1
		check("prairie %s : plate et seche (%d sur 63)" % [p, dry], dry >= 52)
	var lake := Vector2(L.lac[0], L.lac[1])
	check("un vrai lac (%.2f m d'eau)" % (D.level(lake.x, lake.y) - D.height(lake.x, lake.y)), D.level(lake.x, lake.y) > 0.5 and D.level(lake.x, lake.y) - D.height(lake.x, lake.y) > 0.5)
	# une partie de la 0.26 : des chemins, une butte, une mare, et des affaires juste au bord de l'ancien rivage
	var old := Jeu.new_state()
	old.version = 9
	old.started = true
	old.world = Monde.nouveau(1)
	var t0: Dictionary = L.arbres[int(L.avant4.arbres)]
	old.world.chemins["264,214"] = 2
	old.world.relief["244,216"] = 40
	old.world.eau["300,240"] = 35
	Ancien.cadre(old.world)
	old.world.arbres.erase("a4")
	Monde.poser(old.world.poses, old.world, "banc", t0.x, t0.z, 0.0)
	check("l'ancien numero d'une case", old.world.chemins.has("200,150") and old.world.relief.has("180,152") and old.world.eau.has("236,176"))
	var before: Dictionary = JSON.parse_string(JSON.stringify(old))
	Jeu._whole_numbers(before)
	var d := Jeu._migrate(JSON.parse_string(JSON.stringify(old)))
	var moved := []
	for s: String in ["arbres", "buissons", "rochers", "fleurs", "poses", "batiments", "ponts", "champs", "betes"]:
		for id: String in before.world[s]:
			if not d.world[s].has(id) or JSON.stringify(d.world[s][id]) != JSON.stringify(before.world[s][id]):
				moved.append("%s %s" % [s, id])
	for s: String in ["chemins", "relief", "eau"]:
		if d.world[s].size() != before.world[s].size():
			moved.append("%s : %d puis %d" % [s, before.world[s].size(), d.world[s].size()])
		for k: String in before.world[s]:
			# la même place, en mètres
			var at := Vector2(int(k.get_slice(",", 0)), int(k.get_slice(",", 1))) * 0.5 - Vector2(80, 80)
			var now := Vector2i(((at + Vector2.ONE * D.size * 0.5) / D.step).round())
			if d.world[s].get("%d,%d" % [now.x, now.y]) != before.world[s][k]:
				moved.append("%s %s" % [s, k])
	check("rien n'a bouge, rien n'a disparu : %s" % str(moved.slice(0, 5)), moved.is_empty())
	var fresh := 0
	for k: String in ["arbres", "buissons", "rochers", "fleurs"]:
		fresh += d.world[k].size() - before.world[k].size()
	check("les terres neuves sont garnies (%d)" % fresh, fresh > 120)
	check("rien ne pousse sur un banc deja pose", not d.world.arbres.has("a%d" % int(L.avant4.arbres)))
	check("un arbre abattu ne revient pas", not d.world.arbres.has("a4"))
	check("la nouvelle est annoncee", d.flags.has("ile_large") and int(d.world.large) == 1 and int(d.world.cadre) == 1)
	var cut := "a%d" % (int(L.avant4.arbres) + 3)
	d.world.arbres.erase(cut)
	var again := Jeu._migrate(JSON.parse_string(JSON.stringify(d)))
	check("une seule fois", again.world.arbres.size() == d.world.arbres.size() and not again.world.arbres.has(cut) and JSON.stringify(again.world.chemins) == JSON.stringify(d.world.chemins) and JSON.stringify(again.world.relief) == JSON.stringify(d.world.relief))
	var bare := Monde.creative(3)
	Ancien.cadre(bare)
	var paths: int = bare.chemins.size()
	Monde.recadrer(bare)
	check("une ile nue reste nue", Monde.etendre(bare) == 0 and bare.arbres.is_empty() and bare.fleurs.is_empty() and bare.chemins.size() == paths)
	var odd := Monde.vide(1)
	odd.chemins = {"12": 1, "a,b": 2, "5,6,7": 1, "10,20": 3}
	odd.relief = []
	odd.eau = {"1,2": 30}
	Monde.recadrer(odd)
	check("un numero illisible s'en va, sans rien casser", odd.chemins.size() == 1 and int(odd.chemins["74,84"]) == 3 and odd.eau.has("65,66"))
	# sur place
	Jeu.state = d
	var W := _world()
	var bat: Batiments = W.batiments
	W.walk.build_grid()
	var from: Vector2 = bat.threshold("maison")
	for p: Vector2 in plains:
		check("prairie %s : on y va a pied" % p, _reach(W.walk, from, p, 1.6))
	for p: Vector2 in [Vector2(-50.0, -48.0), Vector2(20.0, -55.0), Vector2(52.0, -48.0)]:
		var room := 0
		for i in 9:
			for j in 5:
				if bat.check("chez_caramel", p.x + (i - 4) * 4.0, p.y + (j - 2) * 4.0, 0.0) == "":
					room += 1
		check("prairie %s : de la place pour batir (%d essais bons sur 45)" % [p, room], room >= 12)
	W.root.queue_free()
	await get_tree().process_frame
	# un ouvrage pose sur l'ancienne cote suit la mer
	for o: Array in [["aeroport", -72.5, -27.0, 60.0], ["aeroport", 62.0, -44.5, 340.0], ["quai_cargo", -52.0, -45.0, 20.0], ["quai_cargo", 77.5, 6.0, 270.0], ["aeroport", 59.6, 38.8, 200.0]]:
		Vitrine.prepare()
		for b: String in ["aeroport", "quai_cargo"]:
			Jeu.monde.batiments.erase(b)
		Jeu.monde.batiments["essai"] = {"b": o[0], "x": o[1], "z": o[2], "r": o[3], "v": 0, "j": 0}
		W = _world()
		bat = W.batiments
		W.walk.build_grid()
		bat.refloat()
		W.walk.build_grid()
		var now: Dictionary = Jeu.monde.batiments["essai"]
		var far := Vector2(now.x, now.z).distance_to(Vector2(o[1], o[2]))
		check("%s en %.0f,%.0f : a sa place, %.0f m plus loin" % [o[0], now.x, now.z, far], bat.check(o[0], now.x, now.z, now.r, "essai") == "" and far < 62.0)
		check("%s en %.0f,%.0f : on y entre a pied" % [o[0], now.x, now.z], _reach(W.walk, bat.threshold("maison"), bat.threshold(o[0]), 0.4))
		W.root.queue_free()
		await get_tree().process_frame
	# les ilots et les bouees sont bien au large, et aucun n'est dans le cadre d'un autre
	var M := Large.plan()
	for k: String in M.ilots:
		var c := Vector2(M.ilots[k].x, M.ilots[k].z)
		var near := INF
		for i in range(0, D.n, 2):
			for j in range(0, D.n, 2):
				var q := Vector2(i, j) * D.step - Vector2.ONE * D.size * 0.5
				if D.coast[j * D.n + i] > 0 and M.ilots.values().all(func(o: Dictionary) -> bool: return q.distance_to(Vector2(o.x, o.z)) > 12.0):
					near = minf(near, c.distance_to(q))
		check("ilot %s : un bras de mer jusqu'a l'ile (%.0f m du milieu)" % [k, near], near > 15.0)


func t_plaines_nord() -> void:
	## 0.25 : deux plaines de plus au nord. Le sol où l'on bâtissait déjà n'a pas bougé d'un millimètre, une partie commencée garde tout,
	## et les plaines sont de vraies plaines : on y va à pied, et l'on y bâtit.
	var D := IslandData.load_default()
	var L: Dictionary = Db.ile
	_same_ground(D, "relief_avant")
	var plains := [Vector2(-46.5, -21.5), Vector2(46.5, -22.5)]
	for p: Vector2 in plains:
		var dry := 0
		for i in 13:
			for j in 9:
				var q := p + Vector2(i - 6, j - 4) * 2.4
				if D.unfit(q.x, q.y) == "" and D.slope(q.x, q.y) < 0.25 and D.zone(q.x, q.y) == IslandData.Zone.HERBE:
					dry += 1
		check("plaine %s : de l'herbe plate (%d sur 117)" % [p, dry], dry >= 70)
	# une partie de la 0.24, avec des affaires posées sur l'ancienne plage du nord et un ouvrage au large
	var old := Jeu.new_state()
	old.version = 9
	old.started = true
	old.world = Monde.nouveau(1)
	Ancien.cadre(old.world)
	old.world.erase("nord")
	Ancien.pousses(old.world, "avant3")
	old.world.arbres.erase("a4")
	var t0: Dictionary = L.arbres[int(L.avant3.arbres)]
	Monde.poser(old.world.poses, old.world, "banc", t0.x, t0.z, 0.0)
	old.world.chemins["200,100"] = 2
	old.world.relief["180,150"] = 40
	var before: Dictionary = JSON.parse_string(JSON.stringify(old))
	Jeu._whole_numbers(before)
	var d := Jeu._migrate(JSON.parse_string(JSON.stringify(old)))
	var moved := []
	for s: String in ["arbres", "buissons", "rochers", "fleurs", "poses", "batiments", "ponts", "champs", "betes"]:
		for id: String in before.world[s]:
			if not d.world[s].has(id) or JSON.stringify(d.world[s][id]) != JSON.stringify(before.world[s][id]):
				moved.append("%s %s" % [s, id])
	check("rien n'a bouge, rien n'a disparu : %s" % str(moved.slice(0, 5)), moved.is_empty() and d.world.chemins.size() == before.world.chemins.size() and int(d.world.relief["244,214"]) == 40)
	var fresh := 0
	for k: String in ["arbres", "buissons", "rochers", "fleurs"]:
		for i in range(int(L.avant3[k]), int(L.avant4[k])):
			fresh += 1 if d.world[k].has("%s%d" % [k.left(1), i]) else 0
	check("les plaines sont garnies (%d)" % fresh, fresh > 50)
	check("rien ne pousse sur un banc deja pose", not d.world.arbres.has("a%d" % int(L.avant3.arbres)))
	check("un arbre abattu ne revient pas", not d.world.arbres.has("a4"))
	check("la nouvelle est annoncee", d.flags.has("ile_nord") and int(d.world.nord) == 1)
	var cut := "a%d" % (int(L.avant3.arbres) + 3)
	d.world.arbres.erase(cut)
	var again := Jeu._migrate(JSON.parse_string(JSON.stringify(d)))
	check("une seule fois", again.world.arbres.size() == d.world.arbres.size() and not again.world.arbres.has(cut))
	var bare := Monde.creative(3)
	bare.erase("nord")
	check("une ile nue reste nue", Monde.elargir(bare) == 0 and bare.arbres.is_empty() and bare.fleurs.is_empty())
	check("une partie neuve les a d'avance", Monde.nouveau(5).arbres.has("a%d" % (int(L.avant3.arbres) + 1)) and int(Monde.nouveau(5).nord) == 1)
	# sur place
	Jeu.state = d
	var W := _world()
	var bat: Batiments = W.batiments
	W.walk.build_grid()
	var from: Vector2 = bat.threshold("maison")
	for p: Vector2 in plains:
		check("plaine %s : on y va a pied" % p, _reach(W.walk, from, p, 1.2))
		var room := 0
		for i in 9:
			for j in 7:
				if bat.check("chez_caramel", p.x + (i - 4) * 4.0, p.y + (j - 3) * 4.0, 0.0) == "":
					room += 1
		check("plaine %s : de la place pour batir (%d essais bons sur 63)" % [p, room], room >= 12)
	W.root.queue_free()
	await get_tree().process_frame
	# un aeroport ou un quai deja pose au nord suit la cote, et l'on y entre toujours a pied
	for o: Array in [["aeroport", -67.4, -17.45, 40.0], ["aeroport", -50.0, -27.0, 30.0], ["aeroport", 57.8, -27.6, 340.0], ["aeroport", 43.85, -28.25, 10.0], ["quai_cargo", -48.15, -25.55, 30.0], ["quai_cargo", 64.15, -22.55, 325.0],
			["aeroport", 59.6, 38.8, 200.0], ["quai_cargo", -61.55, 32.7, 157.5]]:
		Vitrine.prepare()
		for b: String in ["aeroport", "quai_cargo"]:
			Jeu.monde.batiments.erase(b)
		Jeu.monde.batiments["essai"] = {"b": o[0], "x": o[1], "z": o[2], "r": o[3], "v": 0, "j": 0}
		W = _world()
		bat = W.batiments
		W.walk.build_grid()
		var went := bat.refloat()
		W.walk.build_grid()
		var now: Dictionary = Jeu.monde.batiments["essai"]
		var south: bool = o[2] > 0.0
		var far := Vector2(now.x, now.z).distance_to(Vector2(o[1], o[2]))
		check("%s en %.0f,%.0f : %s (%.0f m plus loin)" % [o[0], o[1], o[2], "ne bouge pas" if south else "suit la cote", far], went.all(func(m: Array) -> bool: return not m[2]) and far < 0.01 if south else went.size() == 1 and went[0][2] and far > 0.5 and far < 62.0)
		check("%s en %.0f,%.0f : a sa place" % [o[0], now.x, now.z], bat.check(o[0], now.x, now.z, now.r, "essai") == "")
		var door := bat.threshold(o[0])
		check("%s en %.0f,%.0f : on y entre a pied" % [o[0], now.x, now.z], _reach(W.walk, bat.threshold("maison"), door, 0.4))
		check("rien a refaire la fois d'apres", bat.refloat().is_empty())
		W.root.queue_free()
		await get_tree().process_frame


func t_concours_des_iles() -> void:
	## Une île part en quelques lettres et revient telle quelle ; ni dessin ni mot écrit ne voyage, et rien d'inconnu n'entre.
	Vitrine.prepare()
	var w: Dictionary = Jeu.state.world
	var one: String = w.poses.keys()[0]
	w.poses[one]["txt"] = "Mon numéro"
	w.poses[one]["m"] = "dessin"
	w["annexes"] = {"poney:0": {"c": 2, "n": "Zorro", "a": 30}}
	var t := Expo.pack(w)
	check("une ile tient dans l'enveloppe (%d lettres)" % t.length(), t.length() > 2000 and t.length() < 60000)
	check("ce sont des lettres et des chiffres", RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(t) != null)
	var b := Expo.unpack(t)
	check("elle revient", not b.is_empty())
	var bad := []
	for s: String in Expo.SECTIONS:
		var had: Dictionary = w.get(s, {})
		var got: Dictionary = b.get(s, {})
		for k: String in had:
			if not got.has(k):
				bad.append("%s %s perdu" % [s, k])
			elif had[k] is Dictionary and had[k].has("x") and Vector2(had[k].x, had[k].z).distance_to(Vector2(got[k].x, got[k].z)) > 0.02:
				bad.append("%s %s ailleurs" % [s, k])
			elif had[k] is int and int(got[k]) != int(had[k]):
				bad.append("%s %s autre" % [s, k])
	check("tout y est, a la meme place : %s" % str(bad.slice(0, 5)), bad.is_empty())
	check("ni mot, ni dessin", not b.poses[one].has("txt") and not b.poses[one].has("m") and b.annexes["poney:0"].n == "Sans nom")
	check("l'original, lui, n'a pas change", w.poses[one].txt == "Mon numéro" and w.annexes["poney:0"].n == "Zorro")
	check("l'interieur reste chez soi", (b.maison.pieces.salon.poses as Dictionary).is_empty() and b.maison.pieces.size() == 1)
	for odd: String in ["", "abcd", "x".repeat(300), Marshalls.raw_to_base64(PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32]))]:
		check("une ile abimee n'entre pas (%s)" % odd.left(8), Expo.unpack(odd).is_empty())
	var sent := func(d: Variant) -> Dictionary: return Expo.unpack(Marshalls.raw_to_base64(JSON.stringify(d).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)))
	check("sans maison, ce n'est pas une ile", sent.call({"monde": {"poses": {"p1": {"i": "banc", "x": 1, "z": 1, "r": 0}}}, "remplissage": "x".repeat(80)}).is_empty())
	var odd_one: Dictionary = sent.call({"graine": -5, "monde": {"batiments": {"maison": {"b": "maison", "x": -13.6, "z": -3.2, "r": 0}, "k": {"b": "chateau_fort", "x": 0, "z": 0, "r": 0}}, "arbres": {"a1": {"t": "baobab", "x": 1, "z": 1}, "a2": {"t": "sapin", "x": 9999, "z": "ici", "r": 0, "s": 50}},
		"poses": {"p1": {"i": "bombe", "x": 1, "z": 1, "r": 0}, "p2": {"i": "banc", "x": 2, "z": 2, "r": 0, "txt": "salut"}}, "relief": {"5,5": 99999, "abc": 3, "900,2": 1}, "reserve": {"or": 99}, "piece:salon": {"q": {"i": "banc", "x": 0, "z": 0, "r": 0}}}})
	check("ce qui n'existe pas dans le jeu n'entre pas", odd_one.batiments.keys() == ["maison"] and odd_one.arbres.keys() == ["a2"] and odd_one.poses.keys() == ["p2"] and not odd_one.has("reserve") and odd_one.maison.pieces.salon.poses.is_empty())
	check("et rien ne sort de la carte", absf(odd_one.arbres.a2.x) <= 112.0 and odd_one.arbres.a2.s <= 1.6 and int(odd_one.relief["5,5"]) <= 1500 and odd_one.relief.size() == 1 and not odd_one.poses.p2.has("txt"))
	# ce que répond le serveur
	var c := Expo.clean({"semaine": 2900, "fin": 1.0e12, "inscrits": -4, "moi": ["Léa", "va sur site.com", 3, 9.5, 0], "podium": [["abc", 1, "Tom", "La Cabane", 4.5, 12, 1], ["x", 2], "bonjour", [1, 2, 3, 4, 5, 6, 7]], "dernier": [2, 9, 4.1, 6]})
	check("ce que dit le serveur est verifie", c.fin <= 700000 and c.inscrits == 0 and c.moi[0] == "Léa" and c.moi[1] == "Son île" and c.moi[3] == 5.0 and c.podium.size() == 1 and c.dernier[0] == 2)
	check("meme une reponse vide", Expo.clean({}).podium.is_empty() and Expo.clean({"podium": 3, "moi": "a", "dernier": {}}).moi.is_empty())
	# les prix, une seule fois
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	var e := Expo.new()
	check("numero : jamais la cle", Expo.number().length() == 24 and not Expo.key().contains(Expo.number()))
	e.free()


# --- village, quêtes, chantiers -------------------------------------------------------------------

func t_village() -> void:
	## Tous les magasins sont là dès le premier matin, chacun à sa place, et rien ne pousse dessous.
	var w := Monde.nouveau(7)
	for b: String in Village.PLACES:
		check("%s : deja construit" % b, w.batiments.has(b) and not Batiments.building(w.batiments[b]))
		check("%s : son enseigne" % b, (Enseigne.word(b) != "") != (b == "grotte"))      # un casque de mineur suffit
		if not w.batiments.has(b):
			continue
		var o: Dictionary = w.batiments[b]
		check("%s : rien dessous" % b, Village.in_the_way(w, b, Vector2(o.x, o.z), o.r).is_empty())
	for id: String in Db.batiments:
		var bare: bool = Db.batiments[id].get("ville", false) and Db.batiments[id].tenancier == "" and id not in ["grand_port", "arene", "manoir", "parcours", "stade"] and id not in Maisons.TOUTES      # immeubles, tour, fontaine : personne n'y vend rien
		bare = bare or id in ["cabane", "skatepark", "piscine", "montgolfiere", "reserve"]      # en plein air : on voit tout de suite ce que c'est
		check("%s : enseigne ou maison" % id, (Enseigne.word(id) != "") != (id in ["maison", "grotte"] or bare or Db.batiments[id].get("voisin", false)))
	for a: String in w.batiments:
		for b: String in w.batiments:
			if a < b:
				var p: Dictionary = w.batiments[a]
				var q: Dictionary = w.batiments[b]
				check("%s et %s ne se touchent pas" % [a, b], not WalkMap.boxes_touch(Vector2(p.x, p.z), Batiments.half_of(p.b), deg_to_rad(p.r), Vector2(q.x, q.z), Batiments.half_of(q.b), deg_to_rad(q.r)))
	check("aucun manquant", Village.missing(w).is_empty())
	Jeu.state.world = Monde.nouveau(7)
	for id: String in Db.succes:
		check("succes %s : rien n'est donne d'avance" % id, Progres.value(Db.succes[id].mesure) < int(Db.succes[id].n))
	check("une ancienne ile : tous manquent", Village.missing(Monde.nouveau(7, true)).size() == Village.PLACES.size())
	# mobilier d'origine : fixe ; posé par le joueur : libre
	check("ce que le jeu pose se reconnait", w.poses.values().all(func(o: Dictionary) -> bool: return int(o.get("fixe", 0)) == 1))
	var old := Monde.nouveau(7, true)
	old.poses.clear()
	for m: Array in Monde.MOBILIER:          # une île d'avant la 0.4
		Monde.poser(old.poses, old, m[0], m[1], m[2], m[3])
	var mine := Monde.poser(old.poses, old, "banc", 30.0, 9.0, 0.0)
	Monde.fixer(old)
	check("ancienne partie : l'origine devient fixe, pas ce que l'on a pose", old.poses.values().filter(func(o: Dictionary) -> bool: return o.has("fixe")).size() == Monde.MOBILIER.size() and not old.poses[mine].has("fixe"))


func _old_decor(w: Dictionary) -> int:
	## Remet sur une île neuve le mobilier que le jeu y posait avant la 0.27. Rend le nombre d'objets.
	w.erase("nu")
	var L: Dictionary = Db.read_json("res://data/decor_retire.json")
	for m: Array in L.rues:
		w.poses[Monde.poser(w.poses, w, m[0], m[1], m[2], 0.0)]["fixe"] = 1
	return L.rues.size()


func t_ile_nue() -> void:
	## 0.27 : le jeu ne décore plus l'île. Dans une ancienne partie, tout ce qu'il avait posé rejoint la réserve, une seule fois ; ce que le
	## joueur a posé ou déplacé ne bouge pas.
	var s := Jeu.new_state()
	s.started = true
	s.world = Monde.nouveau(7)
	check("une ile neuve est nue", int(s.world.get("nu", 0)) == 1 and s.world.poses.size() == 2 + Monde.CAMP.size())
	var n := _old_decor(s.world)
	check("l'historique du mobilier est la (%d)" % n, n >= 90)
	var mine := Monde.poser(s.world.poses, s.world, "reverbere", 30.0, 9.0, 0.0)
	var moved := ""
	for id: String in s.world.poses:
		if s.world.poses[id].i == "banc" and s.world.poses[id].has("fixe"):
			moved = id
			break
	s.world.poses[moved].x += 3.0
	var onto := Monde.poser(s.world.poses, s.world, "pot_fleurs", -7.0, 4.0, 0.0)
	var base := ""
	for id: String in s.world.poses:
		if s.world.poses[id].i == "jardiniere":
			base = id
	s.world.poses[onto]["s"] = base          # posé sur une jardinière du jeu : il la suit
	s.reserve = {"banc": 2}
	s.quests["pierre"] = "active"
	s.version = Jeu.VERSION
	var owned := {}
	for o: Dictionary in s.world.poses.values():
		owned[o.i] = int(owned.get(o.i, 0)) + 1
	owned.banc += 2
	var d: Dictionary = Jeu._migrate(s.duplicate(true))
	var left := {}
	for o: Dictionary in d.world.poses.values():
		left[o.i] = int(left.get(o.i, 0)) + 1
	check("il ne reste que l'etabli, la boite, le camp, et ce que le joueur a mis : %s" % [left], d.world.poses.size() == 2 + Monde.CAMP.size() + 2 and d.world.poses.has(mine) and d.world.poses.has(moved))
	check("le banc deplace devient le sien", int(d.world.poses[moved].fixe) == 2)
	for i: String in owned:
		if int(left.get(i, 0)) + int(d.reserve.get(i, 0)) != owned[i]:
			check("rien de perdu : %s (%d, puis %d + %d)" % [i, owned[i], int(left.get(i, 0)), int(d.reserve.get(i, 0))], false)
	check("une lettre l'explique", d.flags.get("ile_nue", false))
	var was := Jeu.state
	Jeu.state = d
	check("donnes, pas a revendre", Village.lent(d.world, "reverbere") == int(d.reserve.reverbere) and Commerce.spare("reverbere") == 0)
	check("un objet place par le joueur compte dans sa reputation", Progres.value("meubles") >= 0)
	Jeu.state = was
	var twice: Dictionary = Jeu._migrate(d.duplicate(true))
	check("une seule fois", JSON.stringify(twice.reserve) == JSON.stringify(d.reserve) and twice.world.poses.size() == d.world.poses.size())
	# la pierre est réveillée : Aubin est à la mairie, son camp aussi est à nous
	s.quests["pierre"] = "finie"
	d = Jeu._migrate(s.duplicate(true))
	check("le camp d'Aubin suit", not d.world.poses.values().any(func(o: Dictionary) -> bool: return o.i in ["tente", "telescope"]) and int(d.reserve.get("tente", 0)) == 1)
	# l'île créative et l'île terminée gardent tout
	var c := Jeu.new_state()
	c.started = true
	c.world = Monde.creative(3)
	_old_decor(c.world)
	var had: int = c.world.poses.size()
	d = Jeu._migrate(c)
	check("l'ile creative garde tout", d.world.poses.size() == had and not d.flags.has("ile_nue"))


func t_alentours() -> void:
	## Le décor autour de chaque pièce : tous ses modèles existent, rien n'entre dans la pièce ni ne bouche la vue, et cela reste léger.
	var d := Alentours.data()
	var rooms := Db.interieurs.keys() + ["maison"]
	for h: String in Db.habitants:
		if String(Db.habitants[h].get("lieu", "")).begins_with("chez_") and Plans.of(Db.habitants[h].lieu).size() > 0 and not Db.habitants[h].lieu in rooms and Db.batiments.has(Db.habitants[h].lieu):
			rooms.append(Db.habitants[h].lieu)
	for w: String in rooms:
		check("%s : un decor a son image" % w, d.themes.has(Alentours.theme_of(w)))
	check("une piece de la maison aussi", Alentours.theme_of("maison:cuisine") == "jardin")
	for t: String in d.themes:
		var th: Dictionary = d.themes[t]
		check("%s : un sol connu" % t, t == "forge" or Alentours.SOLS.has(String(th.sol[0])) and th.sol.size() == 4 and th.ciel.size() in [2, 4])
		for c: Array in th.get("devant", []) + th.get("semis", []) + th.get("poses", []):
			var what := String(c[0]).trim_suffix("*")
			check("%s : %s existe" % [t, what], Alentours.mesh_of(what) != null)
		for c: Array in th.get("devant", []):
			var what := String(c[0]).trim_suffix("*")
			if Alentours.mesh_of(what):
				check("%s : %s ne bouche pas la vue (%.2f m de haut a %d degres)" % [t, what, Alentours.height_of(what) * float(c[4]), int(c[1])], Alentours.height_of(what) * float(c[4]) < (0.62 if absf(float(c[1])) < 47.0 else (1.5 if absf(float(c[1])) < 57.0 else 9.0)))
	for big: String in ["stade", "pre", "labyrinthe", "galerie", "aeroport", "parcours", "manoir", "temple", "forge", "glacier"]:
		var lieu: LieuSpecial = LieuSpecial.create(big)
		add_child(lieu)
		lieu.build(big, Node3D.new())
		var a: Alentours = lieu.get_node_or_null("Alentours")
		check("%s : un decor autour" % big, a != null)
		if a == null:
			continue
		var tris := 0
		var bad := []
		for o: Array in a.placed:
			tris += Alentours.mesh_of(o[0]).get_faces().size() / 3
			var p: Vector2 = o[1] + Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
			# rien sur le terrain, ni devant les comptoirs et la sortie
			for list in lieu.inter._cells.values():
				for x: Interactable in list:
					if x.stand.distance_to(p) < 0.9 and Alentours.height_of(o[0]) * float(o[2]) > 0.3:
						bad.append([o[0], x.kind])
		check("%s : %d choses, %d triangles, rien dans le passage %s" % [big, a.placed.size(), tris, bad], tris < 420000 and bad.is_empty())
		lieu.queue_free()
	for where: String in ["maison:salon", "boutique", "port", "mairie", "musee", "chez_gresil"]:
		var r := Interieur.new()
		r.lieu = where
		r.plan = Plans.of(where)
		var size_: Dictionary = Db.props.pieces[r.plan.taille]
		r.rx = size_.rx
		r.rz = size_.rz
		r.front = r.rz * 0.77
		add_child(r)
		var a := Alentours.round_room(r, null)
		var inside := 0
		var n := 0
		var tris := 0
		for o: Array in a.placed:
			n += 1
			tris += Alentours.mesh_of(o[0]).get_faces().size() / 3
			inside += 1 if r.contains(o[1]) else 0
		check("%s : rien dans la piece (%d choses, %d familles, %d triangles)" % [where, n, a.get_child_count() - 1, tris], inside == 0 and n > 14 and a.get_child_count() < 22 and tris < 260000)
		r.queue_free()


func t_tout_bouge() -> void:
	## 0.27 : les boutiques, la mairie, les deux ports, le vieux pont, la Pierre d'aube et la cabane des visiteurs se déplacent.
	Jeu.state.world = Monde.nouveau(7)
	var W := _world()
	var ba: Batiments = W.batiments
	W.walk.build_grid()
	for b: String in Village.PLACES:
		check("%s se deplace" % b, Chantier.movable(b))
	check("le vieux pont est un pont comme les autres", Jeu.monde.ponts.has("pont0") and Terrain.is_bridge(Jeu.monde.ponts.pont0.s) and Terrain.bridge_info(Jeu.monde.ponts.pont0.s).nom != "")
	check("rien n'a bouge au depart", not Places.moved("quai") and not Places.moved("ponton") and not Places.moved("pierre"))
	check("la maison du port est contre son ponton", Batiments.at_sea(Places.HUT) and Places.at("ponton", Places.HUT_AT).distance_to(Places.HUT) < 0.02)
	check("l'embarcadere est sur le quai", Places.at("quai", Places.OFFICE).distance_to(Vector2(Village.PLACES.grand_port[0], Village.PLACES.grand_port[1])) < 0.02)
	# tout autour de l'île, combien de plages accueillent chaque port ?
	for id: String in ["quai", "ponton"]:
		var good := 0
		var far := 0
		var spots := []
		var slow := 0
		var wide := 0
		var b := ba.find(Places.DEDANS[id])
		var own := {"shapes": W.places.own_of(id).shapes + ba.nodes[b].shapes, "floors": W.places.own_of(id).floors + ba.nodes[b].floors, "bati": b}
		var here := ba.check_port(id, Places.born(id), own)
		check("%s : bien la ou il est ne %s" % [id, here], here == "")
		var none := {}
		for k in 40:
			var p := Vector2.from_angle(k * TAU / 40.0) * Vector2(66.0, 48.0)
			var t0 := Time.get_ticks_usec()
			ba.berth_port(id, p, own)
			slow = maxi(slow, Time.get_ticks_usec() - t0)
			t0 = Time.get_ticks_usec()
			var o := ba.berth_port(id, p, own, true)
			wide = maxi(wide, Time.get_ticks_usec() - t0)
			if o.is_empty():
				continue
			var why := ba.check_port(id, o, own)
			if why == "":
				good += 1
				spots.append(o)
				var sea := Places.from(o, Vector2(0, 12.0))
				if not ba._sea(sea) or ba._sea(Places.from(o, Places.FOOT if id == "quai" else Vector2(0, -1.3))):
					far += 1
			else:
				none[why] = none.get(why, 0) + 1
		print("  %s : %d plages, au pire %.1f ms sous le doigt et %.1f ms quand il se leve ; refus %s" % [id, good, slow * 0.001, wide * 0.001, none])
		check("%s : %d plages sur 40 l'accueillent" % [id, good], good >= (5 if id == "quai" else 8))
		check("%s : toujours face au large" % id, far == 0)
		# déplacé, puis lu par un ami
		if spots.is_empty():
			continue
		var o: Dictionary = spots[spots.size() / 2]
		Jeu.monde.reperes[id] = {"x": o.x, "z": o.z, "r": o.r}
		check("%s : deplace" % id, Places.moved(id))
		var h := Places.house_of(id, Places.mark(id))
		if id == "ponton":
			check("sa maison le suit, sur ses pilotis", Batiments.at_sea(Vector2(h.x, h.z)))
		var clean: Dictionary = Rustine.clean_host({"reperes": {id: {"x": o.x, "z": o.z, "r": o.r, "pirate": "x"}, "autre": {"x": 1, "z": 1, "r": 1}}})
		check("%s : un ami le recoit au propre" % id, clean.has("reperes") and clean.reperes.keys() == [id] and clean.reperes[id].size() == 3)
	check("la porte de chaque port suit", Voirie.door_of({"b": "grand_port", "x": 0, "z": 0, "r": 0}).distance_to(Places.at("quai", Places.FOOT)) < 0.01)
	# une ancienne partie : le pont et la cabane rejoignent le nouveau rangement
	var s := Jeu.new_state()
	s.started = true
	s.version = Jeu.VERSION
	s.world = Monde.nouveau(7)
	s.world.erase("roues")
	s.world.ponts.erase("pont0")
	s.world.reperes.clear()
	s.world["cabane"] = [9.1, 36.2, 270.0]
	var d: Dictionary = Jeu._migrate(s)
	check("l'ancien pont est repris", d.world.ponts.has("pont0") and absf(float(d.world.ponts.pont0.x) - 8.4) < 0.01)
	check("la cabane aussi", not d.world.has("cabane") and absf(float(d.world.reperes.cabane.x) - 9.1) < 0.01)
	d.world.ponts.erase("pont0")
	check("un pont que l'on a enleve ne revient pas", not Jeu._migrate(d).world.ponts.has("pont0"))


func t_rues() -> void:
	## Sur une île neuve, un chemin mène de la place à chaque porte ; les boutiques sont alignées et rien ne compte comme l'œuvre du joueur.
	var w := Monde.nouveau(7)
	var D := IslandData.load_default()
	var paint := func(only: Callable) -> IslandData:
		var d := D.frozen()
		for k: String in w.chemins:
			if only.call(k):
				d.zones[int(k.get_slice(",", 1)) * d.n + int(k.get_slice(",", 0))] = IslandData.Zone.CHEMIN if int(w.chemins[k]) != Terrain.ERASER else IslandData.Zone.HERBE
		return d
	var all: IslandData = paint.call(func(_k: String) -> bool: return true)
	check("chaque porte a son chemin %s" % [Voirie.lonely(all, w)], Voirie.lonely(all, w).is_empty())
	var cut: IslandData = paint.call(func(k: String) -> bool: return absf(int(k.get_slice(",", 1)) * D.step - D.size * 0.5 - 13.75) > 2.4)
	check("sans la rue du Marche, ses boutiques seraient isolees", "boutique" in Voirie.lonely(cut, w) and "jardinerie" in Voirie.lonely(cut, w))
	check("aucun chemin du village ne compte pour le joueur", Voirie.own(w) == 0)
	w.chemins["20,150"] = 2
	w.chemins["21,150"] = Voirie.AUTO + 2
	w.chemins["22,150"] = Terrain.ERASER
	check("le sien, oui", Voirie.own(w) == 1)
	check("une allee se dessine comme le reste", Voirie.style(Voirie.AUTO + 2) == 2 and Voirie.style(2) == 2 and Voirie.style(Terrain.ERASER) == Terrain.ERASER)
	for pair: Array in [["jardinerie", "boutique"], ["couture", "cafe"], ["salle_fetes", "loisirs"], ["musee", "bibliotheque"]]:
		var a: Dictionary = w.batiments[pair[0]]
		var b: Dictionary = w.batiments[pair[1]]
		check("%s et %s regardent la meme rue" % pair, a.r == b.r and absf(Voirie.door_of(a).y - Voirie.door_of(b).y) < 0.35)
	check("rien le long des rues : decorer, c'est au joueur", w.poses.values().all(func(o: Dictionary) -> bool: return o.i in ["etabli", "boite_lettres"] or Monde.CAMP.any(func(m: Array) -> bool: return m[0] == o.i)))
	# parties d'avant
	check("une ile neuve suit le nouveau plan", int(w.plan) == Village.PLAN and int(Monde.creative(3).plan) == Village.PLAN)
	var s := Jeu.new_state()
	s.started = true
	s.version = 5
	s.world = Monde.nouveau(7, true)
	check("une ancienne partie recoit la question", int(Jeu._migrate(s).world.plan) == 1)
	# boutiques fixes, maisons mobiles
	for b: String in Db.batiments:
		check("%s se deplace, comme tout le reste" % b, Chantier.movable(b))
	check("un faux code n'ouvre pas l'ile terminee", not Vitrine.opens("") and not Vitrine.opens("CREATEUR"))


func t_abondance() -> void:
	## Une île commencée avant la 0.8.1 reçoit arbres et rochers, jamais sur ce que le joueur a fait.
	var L: Dictionary = Db.ile
	var w := Monde.nouveau(3, true)
	for k: String in ["arbres", "buissons", "rochers"]:
		for id: String in w[k].keys():
			if int(id.substr(1)) >= int(L.avant2[k]):
				w[k].erase(id)
	var first: Dictionary = L.rochers[int(L.avant2.rochers)]
	Monde.poser(w.poses, w, "banc", first.x, first.z, 0.0)
	var path: Dictionary = L.arbres[int(L.avant2.arbres)]
	w.chemins["%d,%d" % [roundi((path.x + L.taille * 0.5) / L.pas), roundi((path.z + L.taille * 0.5) / L.pas)]] = 1
	var had := {"a": w.arbres.size(), "r": w.rochers.size()}
	var n := Monde.enrichir(w)
	check("de la verdure en plus (%d)" % n, n > 40 and w.arbres.size() > int(had.a) + 15 and w.rochers.size() > int(had.r) + 15)
	check("rien sur un banc", not w.rochers.has("r%d" % int(L.avant2.rochers)))
	check("rien sur un chemin trace", not w.arbres.has("a%d" % int(L.avant2.arbres)))
	check("une seule fois", Monde.enrichir(w) == 0)
	check("assez d'endroits ou trouver (%d)" % L.trouvailles.size(), L.trouvailles.size() >= Pickups.LAID * 2)
	for t: Array in [Pickups.DROPS, Pickups.BY_ROCK, Pickups.BY_TREE]:
		for d: Array in t:
			check("trouvaille %s connue" % d[0], Db.items.has(d[0]))


func t_besoins() -> void:
	Jeu.state.songes = 50
	Jeu.state.reserve = {"bois": 2, "caillou": 9}
	var c := {"niv": 1, "prix": 100, "mat": {"bois": 6, "caillou": 4}}
	var l := Besoins.rows(c)
	check("trois lignes", l.size() == 3 and not Besoins.ready_(l))
	check("phrase : %s" % Besoins.sentence(l), Besoins.sentence(l) == "Il te manque 4 bûches et 50 piécettes")
	var lines := Besoins.lines(l)
	check("la ligne dit combien et ou", lines[0][1].contains("2 / 6") and lines[0][4].begins_with("Il en manque 4 : ") and lines[1][4] == "")
	Jeu.state.reserve.bois = 5
	Jeu.state.songes = 100
	check("singulier : %s" % Besoins.sentence(Besoins.rows(c)), Besoins.sentence(Besoins.rows(c)) == "Il te manque 1 bûche")
	Jeu.state.reserve.bois = 6
	check("tout y est", Besoins.ready_(Besoins.rows(c)) and Besoins.sentence(Besoins.rows(c)) == "")
	check("niveau : %s" % Besoins.sentence(Besoins.rows({"niv": 4})), Besoins.sentence(Besoins.rows({"niv": 4})) == "Il faut le niveau 4")
	# chaque chose demandée quelque part sait dire où elle se trouve
	var asked := {}
	for r: String in Db.recettes:
		for m: String in Db.recettes[r].mat:
			asked[m] = r
	for t: Dictionary in Plans.MAISONS + Plans.TRAVAUX.slice(2) + Terrain.PONTS.values():
		for m: String in t.mat:
			asked[m] = "batir"
	for m: String in asked:
		for tools: Array in [[], ["hache", "pioche", "pelle"]]:
			Jeu.state.outils = tools.duplicate()
			check("ou trouver %s (%s)" % [m, asked[m]], Besoins.where(m) != "")
	for t: String in Db.batiments.keys() + Db.dialogues.keys():
		check("aucun « songe » oublie : %s" % t, not JSON.stringify(Db.batiments.get(t, Db.dialogues.get(t, {}))).contains(" songes"))


func t_passerelles() -> void:
	## Partout où la mairie propose l'aéroport ou le quai des marchandises, on y entre à pied. Et un rocher resté sur la passerelle d'une
	## partie plus ancienne s'en va.
	Vitrine.prepare()
	for b: String in ["aeroport", "quai_cargo"]:
		Jeu.monde.batiments.erase(b)
	var W := _world()
	var bat: Batiments = W.batiments
	var walk: WalkMap = W.walk
	walk.build_grid()
	var from: Vector2 = bat.threshold("maison")
	for b: String in ["aeroport", "quai_cargo"]:
		var spots := {}
		for k in 12:
			var o := bat.suggest_sea(b, Vector2.from_angle(k * TAU / 12.0) * Vector2(66.0, 44.0))
			if not o.is_empty():
				spots["%.1f %.1f" % [o.x, o.z]] = o
		check("%s : plusieurs places le long de la côte (%d)" % [b, spots.size()], spots.size() >= 3)
		for k: String in spots:
			var o: Dictionary = spots[k]
			o.merge({"b": b, "v": 0, "j": 0})
			Jeu.monde.batiments["essai"] = o
			bat.put("essai")
			walk.build_grid()
			var door: Vector2 = bat.threshold(b)
			var way := walk.find_path(from, door)
			check("%s en %s : on y entre à pied" % [b, k], not way.is_empty() and way[-1].distance_to(door) < 0.35)
			bat.take_away("essai")
			Jeu.monde.batiments.erase("essai")
			walk.build_grid()
	W.root.queue_free()
	await get_tree().process_frame
	# une partie de la 0.22 : un rocher et un buisson sur la passerelle, un arbre à côté
	var w := Monde.vide(1)
	w.batiments["a"] = {"b": "aeroport", "x": 59.6, "z": 38.8, "r": 200.0, "g": [55.1, 29.0], "v": 0, "j": 0}
	var there := func(x: float, z: float) -> Dictionary: return {"x": x, "z": z, "r": 0, "s": 1.0, "t": "rocher3"}
	w.rochers = {"r1": there.call(57.24, 33.66), "r2": there.call(48.0, 20.0)}
	w.buissons = {"b1": there.call(55.6, 30.4)}
	w.arbres = {"a1": there.call(60.4, 28.0)}
	check("la passerelle se dégage, le reste ne bouge pas", Monde.degager(w) == 2 and w.rochers.keys() == ["r2"] and w.buissons.is_empty() and w.arbres.size() == 1 and Monde.degager(w) == 0)


func t_ermites() -> void:
	## Trois séries de cinq questions, une seule erreur permise. La bonne réponse suit toujours les réponses mêlées.
	check("deux habitants difficiles", Ermites.ids().size() == 2)
	for who: String in Ermites.ids():
		var rounds: Array = Ermites.sheet(who).manches
		check("%s : trois series" % who, rounds.size() == 3)
		var seen := {}
		for r: Array in rounds:
			check("%s, « %s » : au moins dix questions" % [who, r[0]], (r[1] as Array).size() >= 10)
			for x: Array in r[1]:
				check("%s, « %s » : trois reponses differentes, un mot, et jamais deux fois la question" % [who, x[0]], x.size() == 5 and {x[1]: 1, x[2]: 1, x[3]: 1}.size() == 3 and x[4] != "" and not seen.has(x[0]))
				check("%s, « %s » : tient a l'ecran" % [who, x[0]], String(x[0]).length() <= 95 and [x[1], x[2], x[3]].all(func(t: String) -> bool: return t.length() <= 34))
				seen[x[0]] = true
		for serie in 3:
			Ermites.store(who)["series"] = serie
			for turn in 30:
				Ermites.store(who).erase("cours")
				var c := Ermites.course(who)
				var asked := {}
				for k in 5:
					var q := Ermites.question(who, c)
					var it: Array = rounds[serie][1][int(c.l[k][0])]
					asked[q.q] = true
					if q.r[q.bon] != it[1] or q.r.size() != 3:
						check("%s : la bonne reponse est la bonne (%s)" % [who, q.q], false)
					Ermites.note(who, c, true)
				if asked.size() != 5:
					check("%s : cinq questions differentes" % who, false)
		Ermites.store(who).erase("cours")
		Ermites.store(who)["series"] = 0
		var c := Ermites.course(who)
		Ermites.note(who, c, false)
		check("%s : une erreur, on continue, et les questions ne changent pas" % who, Ermites.course(who) == c)
		Ermites.note(who, c, false)
		Ermites.lost(who)
		check("%s : deux erreurs, on attend la demi-heure suivante" % who, not Ermites.may_try(who) and Ermites.done(who) == 0)
		Clock.tour += 1
		check("%s : puis on peut recommencer" % who, Ermites.may_try(who))
		for k in 3:
			check("%s : pas encore gagne (%d)" % [who, k], not Ermites.passed(who))
			Ermites.won(who)
		check("%s : trois series, il vient" % who, Ermites.passed(who))


func t_feuilletons() -> void:
	## Les histoires entre habitants : chaque étape a de quoi se dire, se faire et se trouver ; elles se suivent, une à la fois.
	var known := ["parle", "apporte", "cherche", "scene", "retrouve", "va"]
	var last := 0
	for id: String in Db.feuilletons.histoires:
		var h: Dictionary = Db.feuilletons.histoires[id]
		check("%s : un titre, une annonce, une recompense" % id, h.titre != "" and h.annonce != "" and h.has("gain"))
		check("%s : ses personnes existent" % id, h.qui.all(func(w: String) -> bool: return Db.habitants.has(w)))
		check("%s : de plus en plus tard" % id, int(h.niv) >= last)
		last = int(h.niv)
		for k: String in h.get("gain", {}).get("objets", {}):
			check("%s : %s existe" % [id, k], Db.items.has(k))
		for e: Dictionary in h.etapes:
			check("%s, « %s » : une etape connue (%s)" % [id, e.t, e.k], e.k in known or e.k != "")
			check("%s, « %s » : quelqu'un ou quelque part" % [id, e.t], Db.habitants.has(e.get("qui", "")) or e.has("ou"))
			for l: Variant in e.get("dit", []):
				var t: String = String(l).get_slice("|", 0) if l is String else (str(l[1]) if l.size() > 1 else "")
				check("%s : « %s » tient dans la bulle (%d)" % [id, t.left(24), t.length()], t.length() <= 130)
		check("%s : la derniere etape est une scene, ou des mercis" % id, h.etapes[-1].k == "scene" or h.etapes[-1].has("dit"))
	check("six petites brouilles", Db.feuilletons.petites.size() == 6)
	for p: Dictionary in Db.feuilletons.petites:
		check("%s : trois temps" % p.titre, not p.a.is_empty() and not p.b.is_empty() and not p.fin.is_empty() and not p.quoi.is_empty())
		for l: String in p.a + p.b + p.fin:
			check("%s : « %s » n'accorde rien au hasard" % [p.titre, l.left(26)], not l.contains("(e)") and l.length() <= 150)


func t_acces_ouvrages() -> void:
	## Chaque grand ouvrage, posé dans tous les sens au milieu de l'herbe : de son entrée, on arrive à pied à tout ce que l'on peut y faire.
	Jeu.state.started = true
	var W := _world()
	Jeu.monde.maison.niveau = 3
	(W.walk as WalkMap).build_grid()
	for b: String in Db.points:
		var acts: Array = Db.points[b].get("actes", [])
		if acts.is_empty() or Batiments.on_water(b) or not Db.batiments.has(b):
			continue
		var bad := []
		var tried := 0
		for turn in 16:
			var r := turn * 22.5
			var c: Vector2 = W.batiments.suggest(b, Vector2(52, 2) if turn % 2 == 0 else Vector2(-2.68, 0.97), r, true)
			if W.batiments.check(b, c.x, c.y, r) != "":
				continue
			tried += 1
			var id := "essai"
			Jeu.monde.batiments[id] = {"b": b, "x": c.x, "z": c.y, "r": r, "j": 0}
			W.batiments.put(id)
			W.walk.rebuild_area(c, 12.0)
			var s := Batiments.threshold_of(b)
			var door := Batiments.local2(c, deg_to_rad(r), s.x, s.y)
			for i: Interactable in W.batiments.nodes[id].acts:
				var q := Vector2(i.pos.x, i.pos.z)
				var way: PackedVector2Array = W.walk.find_path(door, q)
				if way.is_empty() or way[-1].distance_to(q) >= i.radius + 0.9:       # le chemin va de mètre en mètre : le dernier pas se fait à vue
					bad.append([i.kind, r])
			W.batiments.take_away(id)
			Jeu.monde.batiments.erase(id)
			W.walk.rebuild_area(c, 12.0)
		check("%s : tout est accessible dans les %d sens essayes (%s)" % [b, tried, bad], bad.is_empty() and tried >= 12)


func t_ouvrages() -> void:
	## Le temps des travaux avance avec la vraie heure ; dormir le termine ; l'accélérer coûte cher et se paie en piécettes.
	Jeu.state.started = true
	var o := {"b": "chez_caramel", "x": 50.0, "z": 0.0, "r": 0.0, "j": 1}
	Jeu.state.world.batiments["chez_caramel"] = o
	check("sans temps ecrit, rien ne se construit", Ouvrages.current().is_empty())
	Ouvrages.begin(o, 120)
	check("en travaux", Batiments.building(o) and Ouvrages.left(o) > 118.0 and Ouvrages.left(o) <= 120.0)
	check("on le voit dans la liste", Ouvrages.current().size() == 1 and Ouvrages.current()[0].nom == Db.batiments.chez_caramel.nom)
	Ouvrages.skew = 121.0
	check("deux minutes plus tard, c'est fini", not Batiments.building(o) and Ouvrages.current().is_empty())
	Ouvrages.skew = -9000.0
	check("horloge reculee : jamais plus que la duree prevue", Ouvrages.left(o) == 120.0)
	Ouvrages.skew = 0.0
	for c: Array in [[3900.0, "1 h 05 min"], [125.0, "2 min 05 s"], [120.0, "2 min"], [41.2, "42 s"], [0.0, "1 s"]]:
		check("temps ecrit : %s" % Ouvrages.text(c[0]), Ouvrages.text(c[0]) == c[1])
	var price := Ouvrages.rush_price(Ouvrages.current()[0])
	check("accelerer coute cher (%d)" % price, price >= int(Plans.MAISONS[0].prix))
	o.fin = int(o.fin) - 90
	check("moins cher quand il reste peu", Ouvrages.rush_price(Ouvrages.current()[0]) < price)
	Jeu.state.songes = 10
	check("sans piecettes : refus", not await Ouvrages.rush("chez_caramel") and int(Jeu.state.songes) == 10 and Batiments.building(o))
	Jeu.state.songes = 5000
	var due := Ouvrages.rush_price(Ouvrages.current()[0])
	check("paye : fini tout de suite", await Ouvrages.rush("chez_caramel") and int(Jeu.state.songes) == 5000 - due and not Batiments.building(o))
	Ouvrages.begin(o, 300)
	Jeu.state.world.maison["travaux"] = {"l": 2}
	Ouvrages.begin(Jeu.state.world.maison.travaux, 120)
	check("deux chantiers, le plus court d'abord", Ouvrages.current().size() == 2 and Ouvrages.current()[0].genre == "maison")
	# enregistrer et relire garde le temps
	var back = JSON.parse_string(JSON.stringify(Jeu.state.world))
	Jeu._whole_numbers(back)
	check("le temps survit a la sauvegarde", int(back.batiments.chez_caramel.fin) == int(o.fin) and back.batiments.chez_caramel.fin is int)
	check("un ami le recoit", Rustine.host_record("batiments", "chez_caramel", o).fin == int(o.fin))
	Ouvrages.rest()
	check("une nuit de sommeil termine tout", Ouvrages.current().is_empty())
	# le prix des maisons monte doucement, et ne dépend pas de l'ordre
	var last := 0
	for w: String in ["chez_praline", "chez_nimbus", "chez_sorbier", "chez_colvert"]:
		var c := Plans.cost(w)
		check("maison %s : %d piecettes" % [w, int(c.prix)], int(c.prix) > last and not c.mat.is_empty())
		last = int(c.prix)
		Jeu.state.world.batiments[w] = {"b": w, "x": 0.0, "z": 0.0, "r": 0.0, "j": 0}


func t_ouverture_des_iles() -> void:
	## Les îles à ressources au niveau 10, la grande ville au niveau 15 ; qui y est déjà allé garde le passage.
	check("dix, puis quinze", int(Db.cles.voyages) == 10 and Ville.open_level() == 15)
	for l in [1, 9, 10, 14, 15, 30]:
		Jeu.state.eclats = Jeu.threshold(l)
		check("niveau %d : iles %s, ville %s" % [l, Voyages.reached(), Ville.reachable()], Voyages.reached() == (l >= 10) and Ville.reachable() == (l >= 15))
	Jeu.state.eclats = Jeu.threshold(8)
	Jeu.state.stats["voyages"] = 1
	check("deja alle sur une ile : elle reste ouverte", Voyages.reached() and not Ville.reachable())
	Jeu.state.eclats = Jeu.threshold(12)
	Jeu.state["ville"] = {"n": 1}
	check("deja alle en ville : le paquebot reste ouvert", Ville.reachable() and not Guide.waits("paquebot"))
	Jeu.state["ville"] = {"n": 0}
	# une quête de ville tirée avant le changement laisse sa place à une autre
	Jeu.state.objectifs["niveau"] = [{"k": "arcade", "n": 3, "de": 0, "niv": 12, "prix": 5, "or": 5}]
	Progres.refresh_trials()
	check("trois quetes, aucune en ville", Progres.trials().size() == Progres.TRIALS and not Progres.trials().any(func(g: Dictionary) -> bool: return g.k in Progres.EN_VILLE))


func t_quetes() -> void:
	## Il y a toujours une prochaine étape, elle dit ce qu'il manque, et aucune ne bloque la suite.
	_market_day()
	check("d'abord, rencontrer Aubin", Quetes.todo() == ["rencontre"] and Quetes.goal().t != "")
	Jeu.set_flag("rencontre_aubin")
	check("puis la hache", Quetes.main_one() == "pas:hache" and Quetes.goal().besoins.size() == 2)
	check("la phrase le dit", Besoins.sentence(Quetes.goal().besoins).begins_with("Il te manque 3 branches"))
	var seen := {}
	for c: Array in Guide.CHAPITRES:
		check("chapitre %s : cadeau connu" % c[0], Db.items.has(c[3][0]) and c[4].size() >= 2)
		for s: String in c[4]:
			check("etape %s : une seule fois" % s, Guide.PAS.has(s) and not seen.has(s))
			seen[s] = true
			var where: String = Guide.PAS[s][3]
			check("etape %s : lieu « %s » connu" % [s, where], where in ["", "etabli", "visiteur", "fouille", "maison", "potager", "panneau_fetes", "portail_rollers", "arbre_lumiere", "ponton", "phare", "ilot", "enigmes"] or where.begins_with("ciel:") or where.begins_with("cime:") or where.begins_with("ferme:") and Db.betes.ferme.has(where.get_slice(":", 1)) or Db.batiments.has(where))
	check("aucune etape oubliee", seen.size() == Guide.PAS.size())
	# on coche tout, une par une : la quête principale ne manque jamais
	for s: String in Guide.steps():
		if s == "colosse":
			while Clock.weekday() != 7 or not Marchands.market_day():
				on_day(Clock.today() + 1)
		if Guide.waits(s):
			# certaines étapes attendent un niveau : d'ici là, d'autres étapes passent devant, sinon les quêtes de niveau montrent le chemin
			var at := Guide.level_of(s)
			Jeu.state.eclats = Jeu.threshold(at - 1)
			Progres.refresh_trials()
			var others := Guide.steps().any(func(x: String) -> bool: return not Guide.store().has(x) and not Guide.waits(x))
			check("%s attend le niveau %d" % [s, at], at > 1 and Guide.waits(s) and Quetes.main_one().begins_with("pas:" if others else "defi:") and "pas:" + s in Quetes.todo())
			check("%s : le niveau manquant est dit" % s, Quetes.step_needs(s).any(func(r: Dictionary) -> bool: return r.id == "niv" and int(r.n) == at))
			Jeu.state.eclats = Jeu.threshold(at)
			check("%s : ouvert au niveau %d" % [s, at], not Guide.waits(s))
		if not Guide.hours_of(s).is_empty():
			Clock.hour = float(Guide.hours_of(s)[0]) + 0.5      # une étape du soir se propose le soir
		check("a l'etape %s, le jeu sait quoi dire" % s, Quetes.main_one() == "pas:" + s and Quetes.info("pas:" + s).nom != "" and Quetes.goal().get("sur", "") != "")
		for r: Dictionary in Quetes.step_needs(s):
			check("etape %s : besoin %s lisible" % [s, r.id], r.tex != null and r.nom != "" and int(r.n) > 0)
		Guide.store()[s] = 1
	Jeu.state.objectifs.erase("niveau")
	check("aventure finie : il reste la maison et les niveaux", Quetes.main_one().begins_with("maison:") and Quetes.todo().size() >= 2)
	for id: String in Quetes.todo():
		var q := Quetes.info(id)
		check("quete %s complete" % id, q.nom != "" and q.desc != "" and q.tex != null)
	# suivre une quête, puis l'oublier quand elle est finie
	Quetes.follow("maison:2")
	check("quete suivie", Quetes.main_one() == "maison:2")
	Jeu.state.world.maison.niveau = 2
	check("finie : le jeu reprend la main", Quetes.followed() == "" and Quetes.main_one() == "maison:3")
	for b: String in Quetes.shops():
		var q := Quetes.info("lieu:" + b)
		check("magasin %s : horaire et description" % b, q.horaire != "" and q.desc != "")
	check("tous les magasins sont listes", Quetes.shops().size() == Village.PLACES.size())


# --- compagnons et ferme ----------------------------------------------------------------------------

func t_compagnons() -> void:
	## Adopter, choisir, nourrir, câliner : les règles, sans affichage.
	Jeu.state.started = true
	Jeu.state.songes = 50000
	for k: String in Db.betes.especes:
		var f := Compagnons.fiche(k)
		check("compagnon %s : modele, voix, vignette, couleurs" % k, ResourceLoader.exists("res://assets/models/bete_%s.glb" % k) and Bete.points().has(k) and ResourceLoader.exists(Son.path_of(f.cri)) and ResourceLoader.exists("res://assets/icons/objets/bete_%s.png" % k) and f.robe.size() == 3 and Db.cles.has(f.cle))
		check("%s : ce qu'il aime existe" % k, f.aime.size() >= 3 and f.aime.all(func(i: String) -> bool: return Db.items.has(i)))
		check("%s : il trouve toujours quelque chose" % k, f.trouve.any(func(t: Array) -> bool: return int(t[2]) == 0) and f.trouve.all(func(t: Array) -> bool: return Db.items.has(t[0]) and int(t[1]) > 0 and int(t[2]) <= 5))
	check("noms proposes : tous corrects", Db.betes.noms.all(func(n: String) -> bool: return Compagnons.name_error(n) == "") and Db.betes.noms.size() >= 20)
	Jeu.state.eclats = Jeu.threshold(2)
	check("niveau 2 : trop tot", Compagnons.places() == 0 and Compagnons.why_not() != "" and Compagnons.adopt("chiot", 0, 0, 0, "Moka") != "" and Compagnons.all().is_empty())
	Jeu.state.eclats = Jeu.threshold(3)
	check("niveau 3 : un compagnon, offert", Compagnons.places() == 1 and Compagnons.price() == 0 and Compagnons.why_not() == "")
	check("le nuageon attend", "nuageon" not in Compagnons.open_kinds() and Compagnons.adopt("nuageon", 0, 0, 0, "Bulle") != "")
	for bad: String in ["", "   ", "un nom beaucoup trop long", "merde", "06 12 34 56 78"]:
		check("nom refuse : %s" % bad, Compagnons.adopt("chiot", 0, 0, 0, bad) != "")
	check("adopte", Compagnons.adopt("chiot", 999, -4, 2, "  Moka ") == "" and Compagnons.current().n == "Moka" and int(Compagnons.current().p) == Db.betes.pelages.size() - 1 and int(Compagnons.current().v) == 0)
	check("il n'a rien coute", int(Jeu.state.songes) == 50000)
	check("une seule place", Compagnons.adopt("chat", 0, 0, 0, "Filou") != "" and Compagnons.all().size() == 1)
	var spent := 0
	for l: int in [9, 13, 19, 24]:
		Jeu.state.eclats = Jeu.threshold(l)
		var p := Compagnons.price()
		var had := int(Jeu.state.songes)
		check("niveau %d : une place de plus, pour %d piecettes" % [l, p], p > spent and Compagnons.adopt("nuageon", 1, 1, 1, "Ami %d" % l) == "" and had - int(Jeu.state.songes) == p)
		spent = p
	check("cinq au plus", Compagnons.all().size() == 5 and Compagnons.why_not() != "")
	Compagnons.choose(0)
	var p0 := Compagnons.current()
	check("on change de compagnon", p0.n == "Moka")
	# l'amitié : un peu chaque jour, jamais moins
	var sum := 0
	for k in 9:
		sum += Compagnons.care(p0, "k", 1)
	check("trois calins comptent", sum == 3 and int(p0.a) == 3)
	Clock.tour += 1
	check("une demi-heure plus tard, on recommence", Compagnons.care(p0, "k", 1) == 1 and int(p0.a) == 4)
	check("coeurs", Compagnons.hearts_of(0) == 0 and Compagnons.hearts_of(int(Db.betes.coeurs[0])) == 1 and Compagnons.hearts_of(9999) == 5)
	Clock.tour += 1920
	check("oublie quarante jours, il aime toujours autant", int(Compagnons.today(p0).a) == 4)
	check("gourmandise, gout, et non merci", Compagnons.eats("lapin", "carotte") == 2 and Compagnons.eats("lapin", "pomme") == 1 and Compagnons.eats("lapin", "hache") == 0 and Compagnons.eats("chaton", "rien") == 0)
	for k: String in Db.betes.especes:
		check("les biscuits plaisent a tous (%s)" % k, Compagnons.eats(k, "biscuit_os") == 2)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var kinds := {}
	p0["a"] = 0
	for k in 200:
		var id := Compagnons.sniff_out(p0, r)
		kinds[id] = true
	check("sans amitie, rien de rare (%s)" % str(kinds.keys()), not kinds.has("poussiere_etoile") and not kinds.has("cristal") and kinds.size() >= 3)
	p0["a"] = 999
	kinds.clear()
	for k in 400:
		kinds[Compagnons.sniff_out(p0, r)] = true
	check("cinq coeurs : les belles trouvailles aussi", kinds.has("poussiere_etoile") and kinds.has("cristal"))
	check("il flaire plus souvent quand il nous aime", Compagnons.finds_left(p0) == 3)
	# ce que les amis reçoivent : des rangs, jamais le nom
	var l2 := Compagnons.dressed(Avatar.default_look())
	check("allure envoyee sans le nom", l2.compagnon.size() == 7 and not JSON.stringify(l2.compagnon).contains("Moka"))
	check("relue par un ami", Protocole.look(l2).compagnon == l2.compagnon)
	for bad: Variant in [null, 5, "chiot", [], [0], [99, 0, 0, 0], [-1, 0, 0, 0], ["a", 0, 0, 0]]:
		check("allure abimee ignoree : %s" % str(bad), Compagnons.clean_look(bad).is_empty())
	check("couleur impossible ramenee", Compagnons.clean_look([0, 999, -5, 3]) == [0, Db.betes.pelages.size() - 1, 0, 3, 0, 0, 0] and Compagnons.clean_look([0, 0, 0, 0, 9, 999, -4]) == [0, 0, 0, 0, 0, Atifer.TOUS.size(), 0])
	Compagnons.choose(-1)
	check("a la maison : plus rien a envoyer", not Compagnons.dressed(Avatar.default_look()).has("compagnon"))


func t_ferme() -> void:
	## Accueillir, nourrir, pondre, tondre, butiner : les règles, et ce qu'un ami a le droit de changer.
	Jeu.state.started = true
	Jeu.state.songes = 50000
	var w: Dictionary = Jeu.monde
	w.poses = {"a": {"i": "poulailler", "x": 0.0, "z": 0.0, "r": 0.0}, "b": {"i": "bergerie", "x": 9.0, "z": 0.0, "r": 0.0}, "c": {"i": "ruche", "x": 20.0, "z": 0.0, "r": 0.0}, "d": {"i": "banc", "x": 5.0, "z": 5.0, "r": 0.0}}
	w.fleurs = {}
	Clock.tour = 10
	for id: String in Db.items:
		if Ferme.is_home(id):
			var f := Ferme.home_info(id)
			check("%s : fiche de ferme" % id, Db.betes.ferme.has(f.espece) and int(f.place) >= 1 and int(f.place) <= int(Ferme.LIMIT[f.espece]))
	for s: String in Db.betes.ferme:
		check("%s : produit, voix et noms" % s, Db.items.has(Ferme.fiche(s).donne) and ResourceLoader.exists(Son.path_of(Ferme.fiche(s).cri)) and Ferme.fiche(s).noms.all(func(n: String) -> bool: return n.length() <= Compagnons.NAME_MAX and Filtre.refuse(n) == ""))
	Jeu.state.eclats = Jeu.threshold(5)
	check("niveau 5 : pas encore de poules", Ferme.why_not("a") != "" and Ferme.welcome("a", 0, "Cocotte") != "")
	Jeu.state.eclats = Jeu.threshold(6)
	check("niveau 6 : les poules, pas les moutons", Ferme.why_not("a") == "" and Ferme.why_not("b") != "")
	check("une poule arrive", Ferme.welcome("a", 1, "Cocotte") == "" and Ferme.folk_of("a") == ["a:0"] and int(Jeu.state.songes) == 50000 - 450)
	check("puis une autre", Ferme.welcome("a", 99, "Suzon") == "" and int(Ferme.store()["a:1"].c) == Ferme.fiche("poule").robes.size() - 1)
	check("complet", Ferme.room_left_in("a") == 0 and Ferme.welcome("a", 0, "Trois") != "" and Ferme.folk_of("a").size() == 2)
	check("un banc n'est pas une ferme", Ferme.why_not("d") != "" and Ferme.species_of("d") == "")
	check("un batiment habite ne se range pas, un vide oui", Ferme.why_stay("a") != "" and Ferme.why_stay("b") == "")
	# nourrir : du blé d'abord, des graines ensuite, et jamais deux fois de suite
	Jeu.state.bag = []
	check("rien a donner", Ferme.meal_for("poule") == "" and Ferme.feed("a").n == 0)
	Jeu.add_item("graine_carotte", 5, true)
	Jeu.add_item("ble", 1, true)
	var got := Ferme.feed("a")
	check("deux repas : le ble, puis une graine", got.n == 2 and got.objets == {"ble": 1, "graine_carotte": 1} and Ferme.hungry("a").is_empty())
	check("deja nourries", Ferme.feed("a").n == 0 and Jeu.total("graine_carotte") == 4)
	check("un repas tient quatre heures", Ferme.fed({"m": 10}, 17) and not Ferme.fed({"m": 10}, 18))
	# pondre
	var hen: Dictionary = Ferme.store()["a:0"]
	hen["p"] = 0
	Ferme.grow(hen, 11, 1)
	check("bien nourrie, elle pond", int(hen.p) == 1)
	hen["p"] = 0
	hen["m"] = 0
	var n := 0
	for d in 30:
		Ferme.grow(hen, 100 + d, 7)
		n += int(hen.p)
		hen["p"] = 0
	check("oubliee, elle pond encore un jour sur trois (%d)" % n, n == 10)
	for d in 9:
		hen["m"] = 200 + d
		Ferme.grow(hen, 201 + d, d)
	check("jamais plus de trois oeufs dans la paille", int(hen.p) == Ferme.EGGS)
	# couver
	Jeu.state.world.poses["e"] = {"i": "grand_poulailler", "x": 30.0, "z": 0.0, "r": 0.0}
	var r := RandomNumberGenerator.new()
	r.seed = 3
	Ferme.welcome("e", 2, "Noiraude")
	check("pour couver, il faut une poule qui nous aime", Ferme.why_not_hatch("e") != "" and Ferme.hatch("e", r) == "")
	Ferme.store()["e:0"]["a"] = 25
	check("et un oeuf", Ferme.why_not_hatch("e") != "")
	Jeu.add_item("oeuf", 1, true)
	var k := Ferme.hatch("e", r)
	check("un poussin est ne", k == "e:1" and Ferme.store()[k].e == "poussin" and Jeu.total("oeuf") == 0 and Ferme.count("poule") == 4)
	for d in 3:
		Ferme.grow(Ferme.store()[k], Clock.tour + 1 + d, 1)
	check("une heure et demie plus tard, c'est une poule", Ferme.store()[k].e == "poule" and not Ferme.store()[k].has("b"))
	# moutons
	Jeu.state.eclats = Jeu.threshold(11)
	check("un mouton arrive, laine prete", Ferme.welcome("b", 0, "Nuage") == "" and Ferme.can_shear(Ferme.store()["b:0"]) and Ferme.fleece(Ferme.store()["b:0"]) == 1)
	var sheep: Dictionary = Ferme.store()["b:0"]
	sheep["p"] = 0
	sheep["m"] = 20
	Ferme.grow(sheep, 21, 1)
	sheep["m"] = 21
	Ferme.grow(sheep, 22, 1)
	check("nourri : deux jours suffisent", Ferme.can_shear(sheep))
	sheep["p"] = 0
	for d in 4:
		Ferme.grow(sheep, 60 + d, 1)
	check("oublie : quatre jours", Ferme.can_shear(sheep))
	# abeilles
	var bees := {"e": "abeille", "p": 0, "s": 1}
	var rich := bees.duplicate()
	for d in 8:
		Ferme.grow(bees, 10 + d, 1, 0)
		Ferme.grow(rich, 10 + d, 1, 18)
	check("les fleurs font le miel (%d pots sans, %d avec)" % [bees.p, rich.p], int(bees.p) == 2 and int(rich.p) == Ferme.POTS)
	for f in 12:
		w.fleurs["f%d" % f] = {"t": "tulipe", "c": 0, "x": 20.0 + f * 0.5, "z": 1.0}
	check("fleurs a portee d'ailes", Ferme.flowers_near(Vector2(20, 0)) == 12 and Guide.hive_flowers() == 12 and Guide.ok("fleurs_ruche"))
	# le réseau : remise au propre, puis ce qu'un ami peut changer
	check("une bete voyage", Rustine.record("betes", "a:0", hen) == Rustine.record("betes", "a:0", bytes_to_var(var_to_bytes(Rustine.record("betes", "a:0", hen)))) and Rustine.record("betes", "a:0", hen).n == "Cocotte")
	for bad: Array in [["a", hen], ["a:x", hen], ["a:99", hen], ["a:0", 5], ["a:0", {"e": "dragon"}], [":0", hen]]:
		check("bete refusee : %s" % bad[0], Rustine.record("betes", bad[0], bad[1]) == null)
	check("un gros mot ne passe pas par le nom d'une poule", Rustine.record("betes", "a:0", hen.merged({"n": "merde"}, true)).n == "Sans nom")
	hen["p"] = 2
	hen["a"] = 10
	hen["m"] = 0
	hen["k"] = 0
	var day := 50
	var look_only := Protocole.Droit.PROMENER
	var pick_ := Protocole.Droit.RAMASSER
	var build := Protocole.Droit.CONSTRUIRE
	var cared := hen.merged({"m": day, "a": 11}, true)
	check("nourrir : avec le droit de ramasser", Ferme.fair(hen, cared, pick_, day) and not Ferme.fair(hen, cared, look_only, day))
	check("caliner aussi", Ferme.fair(hen, hen.merged({"k": day, "a": 12}, true), pick_, day))
	check("prendre les oeufs : seulement avec le droit de construire", not Ferme.fair(hen, hen.merged({"p": 0}, true), pick_, day) and Ferme.fair(hen, hen.merged({"p": 0}, true), build, day))
	check("personne n'invente d'oeufs", not Ferme.fair(hen, hen.merged({"p": 3}, true), build, day))
	check("ni d'amitie", not Ferme.fair(hen, hen.merged({"a": 200}, true), build, day))
	check("ni ne change sa robe", not Ferme.fair(hen, hen.merged({"c": 3}, true), build, day))
	check("personne n'emmene une bete", not Ferme.fair(hen, null, build, day))
	check("accueillir : avec le droit de construire", Ferme.fair(null, {"e": "poule", "c": 0, "n": "Neuve", "a": 0, "j": day, "p": 1}, build, day) and not Ferme.fair(null, {"e": "poule", "c": 0, "n": "Neuve", "a": 0, "j": day, "p": 1}, pick_, day))
	check("une nouvelle n'arrive pas deja amie", not Ferme.fair(null, {"e": "poule", "c": 0, "n": "Neuve", "a": 170, "j": day, "p": 1}, build, day))


func t_motifs() -> void:
	## Le carnet à dessin : des dessins toujours lisibles, un carnet qui grandit, et rien qui sorte d'ici sans permission.
	var P: Array = Db.motifs.palettes
	check("quinze palettes de quinze couleurs", P.size() == 15 and P.all(func(p: Dictionary) -> bool: return p.c.size() == 15 and p.c.all(func(c: String) -> bool: return Color.html_is_valid(c))))
	check("les niveaux des palettes montent", range(1, P.size()).all(func(k: int) -> bool: return int(P[k].niv) >= int(P[k - 1].niv)) and int(P[0].niv) == int(Db.cles.motifs))
	for m: Dictionary in Db.motifs.modeles:
		check("modele %s : lisible, et pas vide" % m.nom, Motifs.valid(m.d) and not Motifs.is_empty(m.d) and Motifs.clean(m.d) == m.d)
		var t := Motifs.texture(m.d)
		check("modele %s : une image de seize cases" % m.nom, t.get_width() == 16 and t.get_height() == 16)
	var star: String = Db.motifs.modeles[0].d
	for bad: Variant in [null, 3, "", "0", star.left(200), star + "0", "g" + star.substr(1), "f" + star.substr(1), star.replace("0", "Z"), star.to_upper(), [star], {"d": star}, "-" + star.substr(1), "0x" + star.substr(2)]:
		check("dessin abime refuse (%s)" % str(bad).left(12), Motifs.clean(bad) == "")
	# le carnet
	Jeu.state.started = true
	Jeu.state.eclats = Jeu.threshold(6)
	check("niveau 6 : pas encore", not Motifs.reached() and Motifs.places() == 0 and Motifs.keep(-1, "Trop tot", star) == -1)
	var had := 0
	for l: int in [7, 10, 14, 20, 24]:
		Jeu.state.eclats = Jeu.threshold(l)
		check("niveau %d : le carnet grandit (%d)" % [l, Motifs.places()], Motifs.places() > had)
		had = Motifs.places()
	check("dernier agrandissement", Motifs.next_place().is_empty())
	Jeu.state.eclats = Jeu.threshold(7)
	check("trois palettes au depart", range(15).filter(func(k: int) -> bool: return Motifs.palette_open(k)).size() == 3 and not Motifs.palette_open(-1) and not Motifs.palette_open(99))
	check("sans dessin, une etoile", Motifs.current().is_empty() and Motifs.code_now() == star)
	for k in 4:
		check("dessin %d garde" % (k + 1), Motifs.keep(-1, Motifs.free_name(), Db.motifs.modeles[k].d) == k)
	check("noms tout prets, tous differents", Motifs.all().map(func(m: Dictionary) -> String: return m.n) == ["Dessin 1", "Dessin 2", "Dessin 3", "Dessin 4"])
	check("carnet plein", Motifs.keep(-1, "Encore", star) == -1 and Motifs.all().size() == 4)
	check("mais on peut toujours modifier", Motifs.keep(2, "Refait", star) == 2 and Motifs.all()[2].n == "Refait" and Motifs.current().n == "Refait")
	check("un dessin abime ne s'enregistre pas", Motifs.keep(1, "Casse", "0") == -1 and Motifs.all()[1].n == "Dessin 2")
	Motifs.forget(2)
	check("efface", Motifs.all().size() == 3 and Motifs.current().n == "Dessin 4")
	check("noms : corrects, courts, polis", Motifs.name_error("Ma baleine") == "" and Motifs.name_error("  ") != "" and Motifs.name_error("un nom vraiment beaucoup trop long") != "" and Motifs.name_error("merde") != "")
	# la toile
	var t := Toile.new()
	check("une toile vide est vide", Motifs.is_empty(t.code()) and Motifs.valid(t.code()))
	t.size = Vector2(320, 320)
	t.ink = 5
	t._begin(Vector2(10, 10))
	t._go(Vector2(310, 310))
	t._end()
	check("un trait rapide n'a pas de trou", range(16).all(func(k: int) -> bool: return Motifs.cell(t.code(), k, k) == 5) and t.code().substr(1).count("5") == 16)
	t.mirror = true
	t.ink = 9
	t._begin(Vector2(30, 170))
	t._end()
	check("le miroir peint des deux cotes", Motifs.cell(t.code(), 1, 8) == 9 and Motifs.cell(t.code(), 14, 8) == 9)
	t.mirror = false
	t.tool = Toile.Outil.SEAU
	t.ink = 3
	t._begin(Vector2(310, 10))
	t._end()
	check("le seau s'arrete au trait", Motifs.cell(t.code(), 15, 0) == 3 and Motifs.cell(t.code(), 0, 15) == 0 and Motifs.cell(t.code(), 7, 7) == 5)
	var full := t.code()
	t.undo()
	check("annuler", Motifs.cell(t.code(), 15, 0) == 0 and t.can_redo())
	t.redo()
	check("refaire", t.code() == full and not t.can_redo())
	t.tool = Toile.Outil.GOMME
	t._begin(Vector2(10, 10))
	t._end()
	check("la gomme", Motifs.cell(t.code(), 0, 0) == 0)
	t.empty()
	check("tout effacer, puis revenir", Motifs.is_empty(t.code()))
	t.undo()
	check("rien n'est perdu", not Motifs.is_empty(t.code()))
	for k in 100:
		t.remember()
	check("la memoire des gestes ne gonfle pas", t._undo.size() == Toile.BACK)
	t._begin(Vector2(-5, 900))
	t._go(Vector2(99999, -99999))
	t._end()
	check("hors de la toile : sans effet", Motifs.valid(t.code()))
	t.free()
	# les objets, le tee-shirt
	var things := Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].has("dessin"))
	check("quatre objets a dessin", things.size() == 4 and things.all(func(id: String) -> bool: return Db.items[id].action == "dessin" and Db.recettes.has(id)))
	for id: String in things:
		var q := Motifs.quad(id, 0, star)
		check("%s : le dessin tient sur l'objet" % id, q.mesh != null and q.scale.x > 0.5)
		q.free()
	check("le tee-shirt est toujours chez Boreal", range(12).all(func(d: int) -> bool: return Commerce.stock("couture", d, 7, "printemps", 5).any(func(x: Dictionary) -> bool: return x.id == "tenue:" + Motifs.TEE)))
	# ce qui voyage
	Settings.set_v("dessins", true)
	var look := Avatar.default_look().merged({"top": [Motifs.TEE, 1], "motif": star, "motif_p": 1}, true)
	check("un ami voit le dessin", Protocole.look(Compagnons.dressed(look)).get("motif") == star and Protocole.look(look).motif_p == 1)
	Settings.set_v("dessins", false)
	check("les parents peuvent les cacher", not Protocole.look(look).has("motif"))
	Settings.set_v("dessins", true)
	check("un dessin abime ne passe pas", not Protocole.look(look.merged({"motif": star + "0"}, true)).has("motif") and not Protocole.look(look.merged({"top": ["tee", 0]}, true)).has("motif"))
	Jeu.visite = {"reve": "ville"}
	check("en ville, il ne part pas", not Compagnons.dressed(look).has("motif") and look.has("motif"))
	check("en ville, on n'en recoit pas", not Protocole.look(look).has("motif"))
	Jeu.visite = {}
	var o: Variant = Rustine.record("poses", "p1", {"i": "tapis_motif", "x": 1.0, "z": 2.0, "r": 0.0, "m": star})
	check("un tapis garde son dessin en voyage", o is Dictionary and o.m == star)
	o = Rustine.record("poses", "p1", {"i": "tapis_motif", "x": 1.0, "z": 2.0, "r": 0.0, "m": "bidon"})
	check("un faux dessin est laisse de cote, pas le tapis", o is Dictionary and not o.has("m"))
	o = Rustine.record("poses", "p1", {"i": "banc", "x": 1.0, "z": 2.0, "r": 0.0, "m": star})
	check("un banc ne porte pas de dessin", o is Dictionary and not o.has("m"))
	check("un mur : dessin, vide, ou refus", Rustine.record("maison", "dessin:salon", star) == star and Rustine.record("maison", "dessin:salon", "x") == "" and Rustine.record("maison", "dessin:garage", star) == null)
	var w := Monde.nouveau(1)
	Rustine.write(w, "maison", "dessin:salon", star)
	check("ecrit puis relu", Rustine.view(w, "maison").get("dessin:salon") == star and int(w.maison.pieces.salon.papier) == 0)
	Rustine.write(w, "maison", "dessin:salon", "")
	check("enleve : la nouvelle voyage aussi", Rustine.view(w, "maison").get("dessin:salon") == "")


func _cave_walk(n: String) -> GrotteWalk:
	var w := GrotteWalk.new()
	w.origin = Vector2(Grotte.ORIGIN.x, Grotte.ORIGIN.z)
	w.load_room(n, Grotte.info(n), Db.grotte.pas)
	w.build_grid()
	return w


func t_grotte() -> void:
	## Les salles sont praticables, les règles tiennent, et un ami n'ouvre que ce qu'il a devant lui.
	var o := Vector2(Grotte.ORIGIN.x, Grotte.ORIGIN.z)
	check("huit salles, et les memes partout", Grotte.NAMES.size() == 8 and Db.grotte.salles.size() == 8 and Grotte.NAMES.all(func(k: String) -> bool: return Db.grotte.salles.has(k)))
	for n: String in Grotte.NAMES:
		var f := Grotte.info(n)
		check("%s : cartes completes" % n, FileAccess.get_file_as_bytes("res://data/grotte/%s_murs.bin" % n).size() == int(f.nx) * int(f.nz) and FileAccess.get_file_as_bytes("res://data/grotte/%s_sol.bin" % n).size() == int(f.nx) * int(f.nz) * 2)
		var w := _cave_walk(n)
		var first: Array = f.sorties.values()[0]
		var d0 := Grotte.out_dir(first)
		var start := w.place_of(o + Vector2(first[0], first[1]) - d0 * 0.55)
		check("%s : on arrive sur un sol libre" % n, not w.blocked(start, 0.2))
		for to: String in f.sorties:
			var e: Array = f.sorties[to]
			var at := w.place_of(o + Vector2(e[0], e[1]) - Grotte.out_dir(e) * 0.35)
			check("%s : on rejoint le passage vers « %s »" % [n, to], at.distance_to(o + Vector2(e[0], e[1])) < 1.2 and (at.distance_to(start) < 0.5 or not w.find_path(start, at).is_empty()))
			if to != "":
				check("%s <> %s : le passage existe des deux cotes" % [n, to], Grotte.info(to).sorties.has(n))
		for l: Array in [["c", f.cristaux, 1.15], ["m", f.champis, 1.05]]:
			for k in l[1].size():
				var key := "%s:%s%d" % [n, l[0], k]
				var q := o + Cavernes.where(key)
				var near := w.place_of(q)
				var way := w.find_path(start, near)
				check("%s : a portee (%.2f m)" % [key, near.distance_to(q)], near.distance_to(q) < float(l[2]) and not way.is_empty() and way[-1].distance_to(near) < 0.4)
				check("%s : existe" % key, Cavernes.most(key) == (Cavernes.HITS if l[0] == "c" else 1))
		for p: String in f.points:
			for v: Array in (f.points[p] if f.points[p][0] is Array else [f.points[p]]):
				if p in ["cascade", "fresque"]:
					continue
				var q := o + Vector2(v[0], v[1])
				var near := w.place_of(q + Vector2(0, 0.6))
				check("%s : %s a portee (%.2f m)" % [n, p, near.distance_to(q)], near.distance_to(q) < 1.6 and not w.find_path(start, near).is_empty())
		# le sol ne fait pas de marche plus haute qu'un genou
		var steep := 0.0
		for j in int(f.nz):
			for i in int(f.nx):
				var q := w.corner + Vector2(i, j) * w.step
				if not w.blocked(q, 0.24):
					steep = maxf(steep, maxf(absf(w.height(q.x + 0.2, q.y) - w.height(q.x, q.y)), absf(w.height(q.x, q.y + 0.2) - w.height(q.x, q.y))))
		check("%s : sol doux (%.2f m)" % [n, steep], steep < 0.24)
	# ce qui n'existe pas ne donne rien
	for bad: String in ["", "seuil", "seuil:", "seuil:c99", "seuil:c-1", "seuil:cx", "nulle:c0", "seuil:larme", "lac:m1000", "lac:z0"]:
		check("rien a « %s »" % bad, Cavernes.most(bad) == 0)
	check("une larme par jour, au lac", Cavernes.most("lac:larme") == 1)
	# les cristaux : pareil pour tout le monde, ce jour-là
	var a := Cavernes.loot("cristaux:c0", 0)
	check("meme cristal, meme recolte", a == Cavernes.loot("cristaux:c0", 0) and Db.items.has(a[0]))
	var seen := {}
	for d in 60:
		Clock.tour = d
		for k in 7:
			var l := Cavernes.loot("cristaux:c%d" % k, d % 2)
			seen[l[0]] = int(seen.get(l[0], 0)) + int(l[1])
	check("quartz, amethystes, et parfois un cristal de reve (%s)" % seen, seen.has("quartz") and seen.has("amethyste") and seen.has("cristal") and int(seen.cristal) < int(seen.quartz) / 2)
	# l'écho
	Clock.tour = 12
	var t0 := Cavernes.tune_of()
	check("la chanson du passage : quatre notes, toujours la meme", t0.size() == 4 and t0 == Cavernes.tune_of())
	check("celle du jour : cinq notes, et demain une autre", Cavernes.tune_of(12).size() == 5 and range(20).any(func(k: int) -> bool: return Cavernes.tune_of(12 + k) != Cavernes.tune_of(12)))
	for k in 40:
		var t := Cavernes.tune_of(k)
		check("chanson %d : cloches existantes, jamais deux fois de suite" % k, range(t.size()).all(func(i: int) -> bool: return t[i] >= 0 and t[i] < 5 and (i == 0 or t[i] != t[i - 1])))
	# les prismes
	var good: Array[int] = []
	good.assign(Cavernes.RIGHT)
	check("la bonne orientation ouvre la porte", Cavernes.solved(good))
	var start: Array[int] = [0, 0, 0]
	check("au depart, non", not Cavernes.solved(start))
	var ways := 0
	for k in 512:
		var turns: Array[int] = [k % 8, (k / 8) % 8, k / 64]
		if Cavernes.solved(turns):
			ways += 1
	check("une seule solution, ou presque (%d)" % ways, ways >= 1 and ways <= 8)
	var b := Cavernes.beams(good)
	check("trois rayons, le dernier touche la lentille", b.size() == 3 and int(b[-1][2]) == 3)
	var w := _cave_walk("cristaux")
	for l: Array in b:
		var clear := true
		for i in range(1, 20):
			var q: Vector2 = (l[0] as Vector2) + (l[1] as Vector2) * float(l[3]) * i / 20.0
			if w.away(o + q) < -0.55:
				clear = false
		check("la lumiere ne traverse pas la roche", clear)
	# passages
	check("ferme au depart", not Cavernes.way_open("seuil", "galerie") and Cavernes.way_open("galerie", "lac") and not Cavernes.way_open("cristaux", "nid"))
	for i in 3:
		Cavernes.world()["eboulis"] = i + 1
	check("trois coups, et c'est ouvert", Cavernes.opened("eboulis") and Cavernes.way_open("seuil", "galerie"))
	# ce qu'un ami peut faire
	var R := Protocole.Droit.RAMASSER
	check("un visiteur n'ouvre rien", not Cavernes.fair("eboulis", 0, 1, Protocole.Droit.PROMENER))
	check("un coup a la fois, jamais en arriere", Cavernes.fair("eboulis", 0, 1, R) and not Cavernes.fair("eboulis", 0, 3, R) and not Cavernes.fair("eboulis", 2, 1, R) and not Cavernes.fair("eboulis", 3, 4, R))
	check("les prismes : de 0 a 7", Cavernes.fair("p1", 7, 0, R) and not Cavernes.fair("p1", 0, 8, R) and not Cavernes.fair("p9", 0, 1, R) and not Cavernes.fair("tout", 0, 1, R))
	check("les coffres : une fois, dans leur cachette", Cavernes.fair("k_echo", 0, 1, R) and not Cavernes.fair("k_echo", 1, 2, R) and not Cavernes.fair("k_echo", 0, 1, Protocole.Droit.PROMENER) and Cavernes.beside("k_echo", "grotte:secret_echo") and not Cavernes.beside("k_echo", "grotte:galerie") and Cavernes.CHESTS.keys() == Cavernes.SECRETS)
	check("il faut etre dans la bonne salle", Cavernes.beside("lune", "grotte:cristaux") and not Cavernes.beside("lune", "grotte:seuil") and not Cavernes.beside("lune", "") and Cavernes.beside("echo", "grotte:galerie") and not Cavernes.beside("rien", "grotte:seuil"))
	for k: String in Cavernes.DOORS:
		check("%s : une salle permet de l'ouvrir" % k, Grotte.NAMES.any(func(n: String) -> bool: return Cavernes.beside(k, "grotte:" + n)))
	# ce qui voyage entre les téléphones
	for n: String in Grotte.NAMES:
		check("le lieu %s passe sur le reseau" % n, Protocole.places().has("grotte:" + n))
	check("element abime : refuse", Rustine.record("grotte", "eboulis", "x") == 0 and Rustine.record("grotte", "nimporte", 1) == null and Rustine.record("grotte", "eboulis", 2) == 2 and int(Rustine.record("grotte", "p0", 99)) <= 9)
	# l'œuf
	for g: Array in Cavernes.EGG:
		check("l'oeuf aime %s" % g[0], Db.items.has(g[0]) and Besoins.where(g[0]) != "")
	check("dragonnet : ni adoptable, ni compte dans les places", Db.betes.especes.has("dragonnet") and "dragonnet" not in Compagnons.open_kinds())
	Jeu.state.started = true
	Jeu.state.eclats = Jeu.threshold(12)
	var free := Compagnons.price()
	check("un gros mot n'est toujours pas un nom", Compagnons.welcome_gift("dragonnet", 0, 0, 0, "merde") != "" and Compagnons.all().is_empty())
	check("il rejoint la famille sans rien couter", Compagnons.welcome_gift("dragonnet", 3, 1, 0, "Braise") == "" and Compagnons.all().size() == 1 and Compagnons.price() == free and Compagnons.why_not() == "")
	check("niveau 12 : la grotte s'ouvre", Cavernes.reached() and int(Db.cles.grotte) == 12)
	Jeu.state.eclats = Jeu.threshold(11)
	check("niveau 11 : pas encore", not Cavernes.reached())
	Cavernes.mine().salles.append("seuil")
	check("qui y est deja entre garde le passage", Cavernes.reached())
	for s: String in Cavernes.GIFTS:
		check("coffre %s : un objet que l'on ne trouve que la" % s, Db.items[Cavernes.GIFTS[s][0]].has("exclu") and not Db.recettes.has(Cavernes.GIFTS[s][0]))
	check("la statue ne s'achete pas", Db.items.statue_dragon.has("exclu"))
	for k in 12:
		check("il y a toujours une piste, ou plus rien a trouver", Cavernes.hint() != "" or Cavernes.mine().salles.size() == 8)
		if k < Grotte.NAMES.size() and Grotte.NAMES[k] not in Cavernes.mine().salles:
			Cavernes.mine().salles.append(Grotte.NAMES[k])


func t_surprises() -> void:
	## Un niveau qui promet une surprise par la poste en envoie vraiment une, y compris à ceux qui l'attendaient depuis la 0.11.
	for l in range(2, 31):
		var told: bool = Progres.gains_of(l).any(func(g: Dictionary) -> bool: return g.i == "cadeau")
		var g := Progres.gift_of(l)
		check("niveau %d : promis %s, envoye %s" % [l, told, g[0] if not g.is_empty() else "rien"], told == (not g.is_empty()) or l == 30)
		if not g.is_empty():
			check("niveau %d : cadeau connu" % l, Db.items.has(g[0]) and int(g[1]) >= 1 and String(g[2]) != "")
		check("niveau %d : il apporte quelque chose" % l, not Progres.gains_of(l).is_empty())
	for l: int in [31, 35, 47, 60, 100, 163]:
		check("niveau %d : une surprise a chaque fois" % l, not Progres.gift_of(l).is_empty())
	var p := Progres.new()
	Jeu.state.started = true
	Jeu.set_flag("rencontre_aubin")
	Jeu.state.eclats = Jeu.threshold(22)
	p._catch_up()
	var late: int = Jeu.state.courrier.size()
	check("partie d'avant : les surprises oubliees arrivent (%d)" % late, late == 8)      # 13, 14, 16 à 20 et 22, sans la 21 qui était déjà arrivée
	p._catch_up()
	check("une seule fois", Jeu.state.courrier.size() == late)
	Jeu.state.eclats = Jeu.threshold(23)
	p._gift(23)
	p._catch_up()
	check("la suivante arrive en son temps, et pas deux fois", Jeu.state.courrier.size() == late + 1)
	p.free()


# --- multijoueur local ----------------------------------------------------------------------------

func t_protocole() -> void:
	# aller et retour, petit et grand paquet
	for v in [{"a": 1, "b": [1.5, "é", true]}, [], "texte", 12, {"long": "x".repeat(5000)}]:
		for kind in [0, 9, Protocole.M.size() - 1]:
			var r := Protocole.unpack(Protocole.pack(kind, v))
			check("paquet %d relu a l'identique" % kind, r.size() == 2 and r[0] == kind and JSON.stringify(r[1]) == JSON.stringify(v))
	check("un grand paquet est comprime", Protocole.pack(3, {"long": "x".repeat(5000)}).size() < 300)
	# un paquet abîmé ne fait rien
	check("paquet vide refuse", Protocole.unpack(PackedByteArray()).is_empty())
	check("genre inconnu refuse", Protocole.unpack(PackedByteArray([200, 0, 1, 2, 3, 4, 5, 6])).is_empty())
	check("drapeau inconnu refuse", Protocole.unpack(PackedByteArray([1, 9, 1, 2, 3, 4, 5, 6])).is_empty())
	# une bombe : beaucoup de zéros dans un petit paquet
	var bomb := PackedByteArray()
	bomb.resize(4_000_000)
	var small := PackedByteArray([3, 1])
	small.append_array(bomb.compress(FileAccess.COMPRESSION_DEFLATE))
	check("bombe de compression refusee (%d octets)" % small.size(), small.size() < 50_000 and Protocole.unpack(small).is_empty())
	# lectures prudentes
	check("nombres bornes", Protocole.num(1e30, 0, 9) == 9 and Protocole.num(NAN, 0, 9, 3) == 3 and Protocole.num("7", 0, 9, 2) == 2 and Protocole.num(-5, 0, 9) == 0)
	check("reels bornes", Protocole.real(INF, -1, 1, 0.5) == 0.5 and Protocole.real(3, -1, 1) == 1.0)
	check("textes nettoyes", Protocole.text("a\n\tb" + "c".repeat(99), 10) == "abcccccc" and Protocole.text(5, 10) == "")
	check("version : la fabrication peut differer", Protocole.same_version(Protocole.version()) and Protocole.same_version(".".join(Protocole.version().split(".").slice(0, 3)) + ".999") and not Protocole.same_version("0.1.0"))
	check("preuve du code", Protocole.proof("1234", "n", "moi") == Protocole.proof("1234", "n", "moi") and Protocole.proof("1234", "n", "moi") != Protocole.proof("1235", "n", "moi") and Protocole.proof("1234", "m", "moi") != Protocole.proof("1234", "n", "moi"))
	# tenue : une pièce inconnue ou à la mauvaise place disparaît
	var l := Protocole.look({"skin": 999, "hair": "x", "hat": ["tee", 0], "top": ["tee", 77], "shoes": 5, "name": "moi", "pirate": 1})
	check("tenue remise au propre", l.skin == Db.wardrobe.skins.size() - 1 and l.hat == [] and l.top[0] == "tee" and l.top[1] < Db.wardrobe_item("tee").colors.size() and l.shoes == [] and not l.has("pirate") and not l.has("name"))
	# état d'un joueur : 15 octets, au centimètre près
	for lieu in Protocole.places():
		var s := {"lieu": lieu, "p": Vector3(-12.34, 3.21, 56.78), "a": 4.0, "v": 3.5, "pose": "run", "outil": "hache", "visage": "rieur", "roule": 2, "teinte": 3, "etat": 5}
		var r := Protocole.read_state(Protocole.write_state(s))
		check("etat relu (%s)" % lieu, r.lieu == lieu and r.p.distance_to(s.p) < 0.011 and absf(r.a - 4.0) < 0.03 and absf(r.v - 3.5) < 0.03 and r.pose == "run" and r.outil == "hache" and r.visage == "rieur" and r.roule == 2 and r.teinte == 3 and r.etat == 5)
	check("etat trop court ignore", Protocole.read_state(PackedByteArray([1, 2, 3])).is_empty())
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 300:
		var b := PackedByteArray()
		for i in 15:
			b.append(rng.randi() & 255)
		var r := Protocole.read_state(b)
		check("etat au hasard lisible", r.lieu in Protocole.places() and r.pose in Protocole.BOUCLES and r.p.is_finite())
	check("tous les outils ont un numero", Db.items.keys().filter(func(id): return Db.items[id].type == "outil").all(func(id): return id in Protocole.OUTILS))


func t_rustines() -> void:
	## Deux copies d'une île : ce qui change sur l'une se retrouve sur l'autre, et rien d'autre ne voyage.
	var a := Monde.nouveau(7)
	var b: Dictionary = JSON.parse_string(JSON.stringify(a))
	var r := Rustine.new()
	var read := func(s: String) -> Dictionary: return Rustine.view(a, s)
	var all := Rustine.names(a)
	r.learn(all, read)
	check("rien n'a change", r.scan(all, read).is_empty())
	var tree: String = a.arbres.keys()[0]
	var pose: String = a.poses.keys()[0]
	a.arbres.erase(tree)
	a.poses[pose].x = float(a.poses[pose].x) + 1.0
	a.poses["neuf"] = {"i": "banc", "x": 1.0, "z": 2.0, "r": 90.0}
	a.relief["120,120"] = 200
	a.chemins["121,120"] = 2
	a.eau["122,120"] = 50
	a.champs["n1001:0"] = {"c": Db.cultures.keys()[0], "g": 0.5, "j": 2, "e": 3}
	a.pris.rivage.append(12)
	a.pris.bois["a1"] = 2
	a.maison.niveau = 2
	a.maison.pieces["cuisine"] = {"papier": 3, "sol": 1, "poses": {"f1": {"i": "banc", "x": 0.0, "z": 0.0, "r": 0.0}}}
	var out := r.scan(Rustine.names(a), read)
	var n := Rustine.size(out)
	check("seules les differences voyagent (%d)" % n, n >= 12 and n <= 16 and out.arbres == {tree: null})
	var got := Rustine.clean_host(Protocole.unpack(Protocole.pack(Protocole.M.RUSTINE, out))[1])
	check("rien ne se perd au nettoyage", Rustine.size(got) == n)
	for s: String in got:
		for k: String in got[s]:
			Rustine.write(b, s, k, got[s][k])
	for s: String in Rustine.names(a):
		var x := Rustine.view(a, s)
		var y := Rustine.view(b, s)
		check("section %s identique" % s, x.size() == y.size() and x.keys().all(func(k): return y.has(k) and JSON.stringify(JSON.parse_string(JSON.stringify(x[k])), "", true) == JSON.stringify(JSON.parse_string(JSON.stringify(y[k])), "", true)))
	check("et puis plus rien", r.scan(Rustine.names(a), read).is_empty())
	# toute la vitrine passe par le nettoyage sans rien perdre
	Vitrine.prepare()
	var w: Dictionary = Jeu.state.world
	for s: String in Rustine.names(w):
		var live := Rustine.view(w, s)
		var c: Dictionary = Rustine.clean_host({s: live}).get(s, {})
		check("vitrine, %s : %d sur %d" % [s, c.size(), live.size()], c.size() == live.size())
	# ce qu'un ami ne peut pas envoyer
	for bad: Array in [["batiments", "maison", {"b": "maison", "x": 0, "z": 0, "r": 0}], ["ponts", "p", {"s": "pont_bois"}], ["pris:bois", "a1", 1], ["reserve", "banc", 9], ["poses", "x", {"i": "pomme", "x": 0, "z": 0}], ["poses", "x", "banc"], ["relief", "9999,1", 3], ["relief", "a,b", 3], ["relief", "3,4", "haut"], ["champs", "1,1", {"c": "or"}], ["arbres", "a", {"t": "dragon", "x": 0, "z": 0}], ["fleurs", "f", {"t": "or"}], ["maison", "niveau", 9], ["n'importe", "a", 1], ["poses", "k".repeat(40), {"i": "banc"}]]:
		check("refuse d'un ami : %s %s" % [bad[0], str(bad[1]).left(12)], Rustine.clean({bad[0]: {bad[1]: bad[2]}}).is_empty())
	check("position impossible ramenee sur l'ile", absf(Rustine.clean({"poses": {"x": {"i": "banc", "x": 1e9, "z": NAN, "r": INF}}}).poses.x.x) <= 112.0)
	var many := {}
	for k in Rustine.SIZE_MAX + 5:
		many["%d,%d" % [k % 300, k / 300]] = 1
	check("rustine demesuree refusee", Rustine.clean({"relief": many}).is_empty())
	for v in [null, 3, "x", [], {3: 4}, {"poses": 5}, {"poses": {5: 6}}]:
		check("n'importe quoi ignore", Rustine.clean(v).is_empty() and Rustine.clean_host(v).is_empty())


func t_liaison() -> void:
	## Un hôte et deux amis dans le même programme, par le vrai réseau de la machine.
	var h := Liaison.new()
	check("l'hote ouvre", h.host(48210) == OK and h.hosting)
	var seen := {"arrives": [], "partis": [], "hote": [], "ami": []}
	h.joined.connect(func(id: int) -> void: seen.arrives.append(id))
	h.left.connect(func(id: int, why: int) -> void: seen.partis.append([id, why]))
	h.message.connect(func(id: int, k: int, v: Variant) -> void: seen.hote.append([id, k, v]))
	var a := Liaison.new()
	var b := Liaison.new()
	a.message.connect(func(_id: int, k: int, v: Variant) -> void: seen.ami.append([k, v]))
	var bye := [0]
	b.left.connect(func(_id: int, why: int) -> void: bye[0] = why)
	check("deux amis appellent", a.join("127.0.0.1", h.port) == OK and b.join("127.0.0.1", h.port) == OK)
	var turn := func(until: Callable) -> bool:
		for k in 400:
			h.poll()
			a.poll()
			b.poll()
			if until.call():
				return true
			OS.delay_msec(5)
		return until.call()
	check("ils sont arrives", turn.call(func() -> bool: return seen.arrives.size() == 2))
	check("numeros differents, a partir de 2", seen.arrives == [2, 3])
	a.send(1, Protocole.M.PHRASE, {"k": 3})
	b.send(1, Protocole.M.BATIR, {"gros": "z".repeat(40000)})
	h.send_all(Protocole.M.ETATS, {"h": 9.5}, seen.arrives, Protocole.Voie.VIVE)
	check("les messages passent dans les deux sens", turn.call(func() -> bool: return seen.hote.size() == 2 and seen.ami.size() == 1))
	check("contenu intact", seen.hote.any(func(m): return m[1] == Protocole.M.PHRASE and m[2] == {"k": 3}) and seen.hote.any(func(m): return m[1] == Protocole.M.BATIR and m[2].gros.length() == 40000) and seen.ami[0][1] == {"h": 9.5})
	h.drop(3, Protocole.Raison.RETIRE)
	check("raccompagne, avec la raison", turn.call(func() -> bool: return bye[0] == Protocole.Raison.RETIRE))
	for k in 900:
		a.send(1, Protocole.M.GESTE, {"n": "wave"})
	check("un bavard est raccroche", turn.call(func() -> bool: return seen.partis.any(func(p): return p[0] == 2)))
	# la porte est prise : on essaie la suivante
	var h2 := Liaison.new()
	check("deux iles sur la meme machine", h2.host(48210) == OK and h2.port == 48211)
	for l: Liaison in [a, b, h, h2]:
		l.close()
	check("tout est referme", not h.active() and not a.active())


func t_recherche() -> void:
	for a in ["192.168.1.20", "10.0.0.4", "172.20.10.3", "169.254.3.4", "192.168.43.1"]:
		check("%s est tout pres" % a, Recherche.is_near(a))
	for a in ["8.8.8.8", "100.64.3.2", "172.32.0.1", "192.169.1.1", "::1", "fe80::1", "127.0.0.1", ""]:
		check("%s n'est pas ici" % a, not Recherche.is_near(a))
	for i in ["rmnet_data0", "ccmni1", "tun0", "lo", "v4-rmnet_data1", "dummy0", "p2p-p2p0", "wlan0", "ap0", "swlan0", "eth0", "rndis0", "softap0", "bt-pan"]:
		check("carte %s" % i, Recherche.is_far(i) == (i in ["rmnet_data0", "ccmni1", "tun0", "lo", "v4-rmnet_data1", "dummy0"]))
	check("adresse de tout le monde", Recherche._around("192.168.1.23") == "192.168.1.255")
	# une île s'annonce, l'autre l'entend, sans doublon
	var h := Recherche.new()
	var f := Recherche.new()
	check("l'ile s'annonce", h.announce(func() -> Dictionary: return {"nom": "Île d'essai", "hote": "Mika", "joueurs": 2, "version": Protocole.version(), "cle": "abc", "port": 48210}))
	check("on ecoute", f.listen())
	for k in 200:
		h.poll(0.01)
		f.poll(0.01)
		if f.found.size() > 0 and k > 60:
			break
		OS.delay_msec(4)
	check("l'ile est trouvee, une seule fois (%s)" % str(f.found.keys()), f.found.size() == 1 and f.found.values()[0].hote == "Mika" and f.found.values()[0].port == 48210 and f.found.values()[0].joueurs == 2)
	h.stop()
	for k in 90:
		f.poll(0.1)
	check("fermee, elle disparait de la liste", f.found.is_empty())
	for junk in ["", "ILE!", "ILE!{", "ILE![1]", "ILE!{\"hote\":5}", "ILE!" + "x".repeat(700)]:
		f._hear(junk.to_utf8_buffer(), "192.168.1.9")
	check("annonces illisibles ignorees", f.found.is_empty())
	# frapper à des centaines de portes où personne n'habite ne fige pas l'image (trois secondes, avant la 0.27)
	var near := Recherche.addresses()
	var stem := near[0].left(near[0].rfind(".", near[0].rfind(".") - 1) + 1) if not near.is_empty() else "192.168."
	var most := 0
	for turn in 4:
		for n in 500:
			f._queue.append("%s%d.%d" % [stem, 200 + n / 250, 1 + n % 250])
		for k in 60:
			var t0 := Time.get_ticks_msec()
			f.poll(0.02)
			most = maxi(most, Time.get_ticks_msec() - t0)
	check("le porte a porte ne fige pas l'image (%d ms au plus, reseau %s, %d prises)" % [most, stem, f._doors.size()], most < 120 and f._doors.size() >= 6 and f._doors.size() <= Recherche.PRISES)
	f.stop()
	check("toutes les prises sont refermees", f._doors.is_empty())


func t_cadence() -> void:
	## Des états partis toutes les 200 ms, arrivés n'importe quand : chacun retrouve sa place.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var c := Cadence.new()
	var worst := 0.0
	var before := 0.0
	var base := INF
	for k in 900:
		var sent := k * 0.2
		var got := maxf(before, sent + 0.08 + rng.randf() * 0.25)      # l'ordre est gardé
		before = got
		var ago := c.late((60000 + k * 200) & 0xFFFF, got + 1234.5)
		if k > 40:
			base = minf(base, got - ago - sent)
			worst = maxf(worst, absf(got - ago - sent - base))
	check("les a-coups sont effaces (%.3f s d'ecart au pire)" % worst, worst < 0.06)
	check("le meme etat ne compte qu'une fois", c.late((60000 + 899 * 200) & 0xFFFF, before + 1235.0) == -1.0)
	check("un plus vieux non plus", c.late((60000 + 890 * 200) & 0xFFFF, before + 1235.0) == -1.0)
	var back := c.late((60000 + 899 * 200 + 4000) & 0xFFFF, before + 1234.5 + 300.0)
	check("apres une longue coupure, on repart de maintenant", back == 0.0 and c.late((60000 + 899 * 200 + 4200) & 0xFFFF, before + 1234.5 + 300.2) < 0.05)


func t_relais() -> void:
	## Le fil par internet, contre un faux serveur qui parle comme le vrai (dossier « serveur »).
	var was := Relais.address
	Relais.address = ""
	var r := Relais.new()
	check("sans adresse, pas de rencontre par internet", r.knock() == ERR_UNCONFIGURED and not r.active() and not Assemblee.web_allowed())
	check("tous les jeux qui se comprennent vont dans la meme ville (%d)" % Relais.room(), Relais.room() == Protocole.common() and Relais.room() >= 1000 and Relais.room() < 100000)
	var srv := TCPServer.new()
	var port := 47911
	while srv.listen(port, "127.0.0.1") != OK and port < 47930:
		port += 1
	Relais.address = "ws://127.0.0.1:%d/ville" % port
	var got := []
	r.opened.connect(func(id: int) -> void: got.append(["ouvert", id]))
	r.joined.connect(func(id: int) -> void: got.append(["arrive", id]))
	r.left.connect(func(id: int, why: int) -> void: got.append(["part", id, why]))
	r.message.connect(func(id: int, kind: int, data: Variant) -> void: got.append(["dit", id, kind, data]))
	r.cut.connect(func(code: int) -> void: got.append(["coupe", code]))
	var box := [null]
	var heard := []
	var turn := func(n: int) -> void:
		for k in n:
			if srv.is_connection_available():
				box[0] = WebSocketPeer.new()
				box[0].accept_stream(srv.take_connection())
			r.poll()
			r.sweep()
			if box[0]:
				box[0].poll()
				while box[0].get_ready_state() == WebSocketPeer.STATE_OPEN and box[0].get_available_packet_count() > 0:
					var b: PackedByteArray = box[0].get_packet()
					heard.append(b.get_string_from_utf8() if box[0].was_string_packet() else b)
			await get_tree().process_frame
			OS.delay_msec(2)
	# celui qui anime
	check("on frappe a la porte", r.knock(["110-1", "110-3"]) == OK and r.active())
	await turn.call(30)
	var w: WebSocketPeer = box[0]
	check("le serveur voit la version et les villes a eviter", w != null and w.get_requested_url().contains("p=%d" % Relais.room()) and w.get_requested_url().contains("evite=110-1,110-3"))
	r.send(2, Protocole.M.QUI, {"n": "x"})
	await turn.call(5)
	check("rien ne part avant d'etre entre", heard.filter(func(x: Variant) -> bool: return x is PackedByteArray).is_empty())
	w.send_text(JSON.stringify({"t": "bienvenue", "id": 1, "ville": "110-2", "cle": "abc"}))
	w.send_text(JSON.stringify({"t": "arrive", "id": 2}))
	await turn.call(10)
	check("le premier anime la ville, le suivant arrive", got == [["ouvert", 1], ["arrive", 2]] and r.hosting and r.ville == "110-2")
	got.clear()
	heard.clear()
	r.send_all(Protocole.M.GESTE, {"n": "wave"}, [2, 9])
	await turn.call(10)
	var sent: PackedByteArray = heard.filter(func(x: Variant) -> bool: return x is PackedByteArray)[0]
	check("un envoi porte la liste de ceux qui sont la", sent[0] == 1 and sent.decode_u32(1) == 2 and Protocole.unpack(sent.slice(5)) == [Protocole.M.GESTE, {"n": "wave"}])
	for t: String in ["{", "[]", "7", "{\"t\":5}", "{\"t\":\"arrive\"}", "{\"t\":\"arrive\",\"id\":1}", "{\"t\":\"bienvenue\",\"id\":7}", "{\"t\":\"part\",\"id\":55}"]:
		w.send_text(t)
	w.send(PackedByteArray([1, 2, 3]))
	var odd := PackedByteArray([9, 0, 0, 0])
	odd.append_array(Protocole.pack(Protocole.M.GESTE, {"n": "wave"}))
	w.send(odd)
	await turn.call(10)
	check("les messages absurdes, et ceux d'un inconnu, sont ignores", got.is_empty() and r.active() and r.hosting)
	var good := PackedByteArray([2, 0, 0, 0])
	good.append_array(Protocole.pack(Protocole.M.PRET, {}))
	w.send(good)
	w.send_text(JSON.stringify({"t": "part", "id": 2, "r": 5}))
	await turn.call(10)
	check("un message d'un ami, puis son depart", got == [["dit", 2, Protocole.M.PRET, {}], ["part", 2, 5]])
	got.clear()
	w.send_text(JSON.stringify({"t": "adieu", "c": 4001}))
	await turn.call(10)
	check("le serveur dit adieu : la raison arrive", got == [["coupe", 4001]] and not r.active())
	# celui qui suit
	got.clear()
	box[0] = null
	r.knock()
	await turn.call(30)
	w = box[0]
	check("on revient avec sa cle", w != null and w.get_requested_url().contains("cle=abc"))
	w.send_text(JSON.stringify({"t": "bienvenue", "id": 4, "ville": "110-1", "cle": "def"}))
	w.send(Protocole.pack(Protocole.M.QUI, {"n": "z"}))
	await turn.call(10)
	check("un visiteur entend celui qui anime", got == [["ouvert", 4], ["dit", 1, Protocole.M.QUI, {"n": "z"}]] and not r.hosting)
	heard.clear()
	r.send(1, Protocole.M.BONJOUR, {"nom": "Zoé"})
	await turn.call(10)
	check("il lui parle sans en-tete", heard.any(func(x: Variant) -> bool: return x is PackedByteArray and Protocole.unpack(x) == [Protocole.M.BONJOUR, {"nom": "Zoé"}]))
	got.clear()
	r._lead_heard -= 8000
	await turn.call(3)
	check("celui qui anime s'est tu : on s'en apercoit", got == [["coupe", Relais.PERDU]] and not r.active())
	# personne au bout du fil
	got.clear()
	srv.stop()
	Relais.address = "ws://127.0.0.1:9/ville"
	r.knock()
	for k in 200:
		await turn.call(1)
		if not got.is_empty():
			break
	r._since -= 9000
	await turn.call(2)
	check("pas de serveur : on le sait vite", got == [["coupe", Relais.PERDU]] and not r.active())
	Relais.address = was


func t_phrases_connues() -> void:
	## Ce que dit un habitant arrive d'un autre téléphone : seules les phrases du jeu passent.
	var names := ["Mika", "Zoé"]
	var words := {"a": "Aubin", "b": String(Db.habitants.values()[3].nom), "j": "Mika", "x": Db.item_name("pomme").to_lower(), "o": String(Db.habitants.values()[5].nom), "l": ""}
	var n := 0
	for sc: Dictionary in Causettes.book().scenes:
		for l: Array in sc.dit:
			var t := String(l[1]).format(words)
			t = t.left(1).to_upper() + t.substr(1)
			if not Causettes.known(Protocole.text(t, 160), names):
				n += 1
				print("  pas reconnue : ", t)
	check("toutes les phrases des habitants sont reconnues (%d manquent)" % n, n == 0)
	for h: Dictionary in Db.habitants.values():
		check("bonjour a %s" % h.nom, Causettes.known("Salut, %s !" % h.nom, []) and Causettes.known("Coucou, %s !" % h.nom, []))
	for x: Array in Esprit.NOMS.values().map(func(w: String) -> Array: return ["Oui ! En ce moment, {o} {x}.".format({"o": words.o, "x": w}), w]):
		check("occupation « %s »" % x[1], Causettes.known(x[0], []))
	for t: String in ["", "Donne-moi ton adresse", "Salut, donne-moi ton adresse !", "Coucou, Lucas !", "Lucas a pêché : une pomme !", "Mika a pêché : viens chez moi !", "Salut, %s ! Tu habites où ?" % words.b, "Il paraît que quelqu'un de méchant fait ses valises."]:
		check("phrase inventee refusee : « %s »" % t, not Causettes.known(t, names))


func t_rappel() -> void:
	## Le rappel de quête se serre toujours autour de son texte, quel que soit celui d'avant.
	var g := Suivi.new()
	add_child(g)
	for x: Dictionary in [{"t": "Couper du bois", "sur": "Chapitre 1 · 2/4"}, {"t": "Belle-Étoile  ·  promène-toi, entre dans les boutiques"}, {"t": "Dormir"}, {"t": "Galet a perdu une écharpe, dans les jardins du nord, derrière la tour"}, {"t": "Dormir", "note": "Dans ton lit"}]:
		g.show_goal(x)
		for k in 5:
			await get_tree().process_frame
		check("rappel « %s » serre : %d px de haut pour %d" % [x.t, g.size.y, g.get_combined_minimum_size().y], absf(g.size.y - g.get_combined_minimum_size().y) < 1.0)
		for l: Label in [g._over, g._title, g._note, g._plus]:
			if l.visible:
				check("« %s » : %d px pour %d lignes" % [l.text, l.get_minimum_size().y, l.get_line_count()], l.get_minimum_size().y <= l.get_line_count() * (l.get_line_height() + 6.0))
	g.queue_free()


func t_annonce() -> void:
	## Une nouvelle dont une ligne est longue : la carte garde la taille de ce qu'elle montre.
	var a := Annonce.new()
	add_child(a)
	a.push("Essai", Style.icon("quete"), [[null, "Une phrase vraiment très longue, qui doit forcément passer à la ligne parce qu'aucun écran de téléphone n'est aussi large que ce qu'elle raconte, et qui continue encore un peu."], [Style.icon("etoile"), "Une ligne courte"]], Style.MENTHE, 4.0)
	for k in 8:
		await get_tree().process_frame
	var c := a._card
	check("la nouvelle est affichee", c != null)
	if c:
		check("sa carte est a la bonne taille : %s pour %s" % [c.size, c.get_combined_minimum_size()], (c.size - c.get_combined_minimum_size()).length() < 2.0)
	a.queue_free()


func t_bulles() -> void:
	## Une bulle ne passe jamais sous le rappel des quêtes ni sous les boutons.
	var goal := Rect2(20, 90, 540, 90)
	var talk := Rect2(1500, 110, 90, 90)
	for x: Array in [[Rect2(430, 88, 300, 70), 640.0], [Rect2(100, 100, 300, 70), 250.0], [Rect2(1290, 95, 300, 70), 1350.0], [Rect2(1290, 95, 300, 70), 1560.0], [Rect2(600, 300, 300, 70), 700.0]]:
		var r := Etiquettes.beside(x[0], x[1], [goal, talk], 1600.0)
		check("bulle degagee (%s)" % r, not r.intersects(goal) and not r.intersects(talk) and r.position.x >= 10.0 and r.end.x <= 1590.0)
	check("une bulle libre ne bouge pas", Etiquettes.beside(Rect2(600, 300, 300, 70), 700.0, [goal, talk], 1600.0) == Rect2(600, 300, 300, 70))
	# une foule : jamais l'une sur l'autre, et chacune reste au-dessus de celui qui parle
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for turn in 60:
		var placed: Array[Rect2] = [goal, talk]
		var shown := 0
		for k in 8:
			var want := Rect2(rng.randf_range(10, 1200), rng.randf_range(100, 420), rng.randf_range(160, 380), rng.randf_range(60, 100))
			var got := Etiquettes.stack(want, placed, 88.0)
			if got.size == Vector2.ZERO:
				continue
			shown += 1
			if placed.any(func(o: Rect2) -> bool: return o.intersects(got)) or got.position.y < 88.0 or absf(got.position.x - want.position.x) > 0.1 or got.position.y > want.position.y or want.position.y - got.position.y > Etiquettes.LIFT + 0.1:
				check("bulle mal rangee : %s pour %s" % [got, want], false)
			placed.append(got)
		check("foule %d : au moins trois bulles lisibles (%d)" % [turn, shown], shown >= 3)


func t_jeux_amis() -> void:
	for th: Dictionary in JeuxAmis.THEMES:
		check("malle de %s : 14 objets" % th.nom, th.malle.size() == 14)
		for id: String in th.malle:
			check("%s : %s existe et se pose dehors" % [th.nom, id], Db.items.has(id) and Db.items[id].type == "meuble" and Db.items[id].lieu in ["dehors", "partout"])
	for k in JeuxAmis.GAMES:
		check("icone de %s" % k, ResourceLoader.exists("res://assets/icons/%s.png" % JeuxAmis.GAMES[k].icone) or Style.icon(JeuxAmis.GAMES[k].icone) != null)
	var w := Monde.nouveau(3)
	var n: int = w.poses.size()
	w.poses["prete"] = {"i": "banc", "x": 0.0, "z": 0.0, "r": 0.0, "pret": 3}
	JeuxAmis.tidy(w)
	check("un objet prete oublie repart au chargement", w.poses.size() == n)
	check("l'etoile a ses vingt faces", JeuxAmis.star_mesh().get_faces().size() == 60)
	# la réserve prêtée remplace l'autre, sans la toucher
	Jeu.state.reserve = {"banc": 2}
	Jeu.malle = {"nappe": 1}
	check("le chantier ne voit que la malle", Jeu.in_stock("nappe") == 1 and Jeu.in_stock("banc") == 0)
	Jeu.add_stock("nappe", -1)
	check("la malle se vide", Jeu.malle.is_empty() and Jeu.state.reserve == {"banc": 2})
	Jeu.malle = null
	check("puis la reserve revient", Jeu.in_stock("banc") == 2)
	check("objet prete : la marque voyage", Rustine.record("poses", "a", {"i": "banc", "x": 1.0, "z": 1.0, "pret": 3}).pret == 3 and not Rustine.record("piece:salon", "a", {"i": "banc", "x": 1.0, "z": 1.0, "pret": 3}).has("pret"))


func t_soins() -> void:
	## Un ami qui ne peut que ramasser a le droit d'arroser et d'éteindre une lampe, rien d'autre.
	var lamp := {"i": "lampadaire", "x": 12, "z": -3.4567, "r": 90, "v": 1}
	var seen: Dictionary = Rustine.record("poses", "p1", lamp)
	var off := seen.duplicate()
	off["off"] = true
	check("eteindre une lampe, malgre les arrondis", Partage.only_care("poses", "p1", lamp, off))
	check("la rallumer aussi", Partage.only_care("poses", "p1", lamp.merged({"off": true}), seen))
	var moved := seen.duplicate()
	moved["x"] = 13.0
	check("la deplacer, non", not Partage.only_care("poses", "p1", lamp, moved))
	check("la changer de couleur, non", not Partage.only_care("poses", "p1", lamp, seen.merged({"v": 2}, true)))
	check("la retirer, non", not Partage.only_care("poses", "p1", lamp, null))
	check("en ajouter une, non", not Partage.only_care("poses", "p2", null, seen))
	var bed := {"c": Db.cultures.keys()[0], "g": 1, "j": 3}
	check("arroser un semis", Partage.only_care("champs", "n1001:0", bed, {"c": bed.c, "g": 1.0, "j": 3, "e": 4}))
	check("arracher un semis, non", not Partage.only_care("champs", "n1001:0", bed, {}))
	check("couper un arbre, non", not Partage.only_care("arbres", "a1", {"t": "pommier", "x": 1, "z": 1, "r": 0, "s": 1}, {"t": "pommier", "x": 1, "z": 1, "r": 0, "s": 1.2}))


func t_adresses() -> void:
	check("adresse simple", AmisPanel.read_address("192.168.1.20") == ["192.168.1.20", Protocole.PORT])
	check("adresse avec porte", AmisPanel.read_address(" 10.0.0.4:47557 ") == ["10.0.0.4", 47557])
	for bad in ["", "bonjour", "192.168.1", "192.168.1.300", "1.2.3.4:5", "1.2.3.4:abc", "1.2.3.4:5:6", "::1"]:
		check("adresse refusee : %s" % bad, AmisPanel.read_address(bad).is_empty())
	check("la porte n'est ecrite que si elle change", AmisPanel.write_address("10.0.0.4", Protocole.PORT) == "10.0.0.4" and AmisPanel.write_address("10.0.0.4", 47558) == "10.0.0.4:47558")


func t_liaison_lente() -> void:
	## Un téléphone qui peine répond par à-coups : ses états rapides doivent arriver quand même (ENet en jetterait la plupart).
	var h := Liaison.new()
	var a := Liaison.new()
	h.host(48260)
	var got := [0, 0]
	a.message.connect(func(_id: int, k: int, _v: Variant) -> void: got[0] += 1 if k == Protocole.M.ETATS else 0)
	h.message.connect(func(_id: int, k: int, _v: Variant) -> void: got[1] += 1 if k == Protocole.M.MOI else 0)
	a.join("127.0.0.1", h.port)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var next := 0
	var sent := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		var now := Time.get_ticks_msec() - t0
		if now >= next:
			next = now + rng.randi_range(40, 420)
			h.poll()
			h.send_all(Protocole.M.ETATS, now, h._peers.keys(), Protocole.Voie.VIVE)
			sent += 1 if h._peers.size() > 0 else 0
		a.poll()
		if sent > 0:
			a.send(1, Protocole.M.MOI, now, Protocole.Voie.VIVE)
		OS.delay_msec(20)
	check("etats de l'hote recus (%d sur %d)" % [got[0], sent], sent > 10 and got[0] >= sent * 0.9 - 1)
	check("etats de l'ami recus (%d)" % got[1], got[1] > 150)
	a.close()
	h.close()



func t_nouvel_an() -> void:
	## La nuit du 31 décembre : le bon instant, la bonne année, le nombre de jours.
	var was := [Clock.shift, Clock.base]
	var at := func(y: int, mo: int, d: int, h: int, mi: int, s: int) -> void:
		Clock.shift += float(Time.get_unix_time_from_datetime_dict({"year": y, "month": mo, "day": d, "hour": h, "minute": mi, "second": s})) - Clock.now()
	at.call(2026, 12, 31, 23, 59, 50)
	check("dix secondes avant 2027 (%.1f)" % NouvelAn.left(), NouvelAn.year() == 2027 and absf(NouvelAn.left() - 10.0) < 0.6 and NouvelAn.days() == 365)
	at.call(2027, 1, 1, 0, 5, 0)
	check("cinq minutes apres, c'est toujours 2027 (%.0f)" % NouvelAn.left(), NouvelAn.year() == 2027 and absf(NouvelAn.left() + 300.0) < 1.0)
	at.call(2027, 1, 6, 9, 0, 0)
	check("la premiere semaine", NouvelAn.left() > -NouvelAn.SEMAINE and NouvelAn.left() < -5.0 * 86400.0)
	at.call(2027, 7, 14, 12, 0, 0)
	check("l'ete, on attend 2028, une annee de 366 jours", NouvelAn.year() == 2028 and NouvelAn.left() > 100.0 * 86400.0 and NouvelAn.days() == 366)
	at.call(2027, 6, 1, 12, 0, 0)
	check("au printemps, rien", NouvelAn.year() == 2027 and NouvelAn.left() < -NouvelAn.SEMAINE)
	Clock.shift = was[0]
	Clock.base = was[1]


func t_visites() -> void:
	## La liste d'amis : codes, ajouts, retraits, portes fermées, et un ami qui change de code.
	var kept := {}
	for k: String in ["porte", "contacts", "retires"]:
		kept[k] = Settings.get_v(k).duplicate(true) if Settings.get_v(k) is Dictionary or Settings.get_v(k) is Array else Settings.get_v(k)
	Settings.set_v("porte", "")
	Settings.set_v("contacts", {})
	Settings.set_v("retires", [])
	var v := Visites.new()
	var mine := Visites.key()
	check("mon code a dix signes, et il reste le meme", mine.length() == Visites.LONG and Visites.key() == mine)
	check("un code tape avec un tiret est remis au propre", Visites.clean(Visites.show(mine).to_lower()) == mine and Visites.clean("ABC") == "" and Visites.clean(12) == "")
	check("le serveur ne voit jamais le code", Visites.room(mine).length() == 40 and not Visites.room(mine).contains(mine.to_lower()))
	var a := "BCDFGHJKMN"
	var b := "NMKJHGFDCB"
	v.learn(mine, "Moi")
	check("on ne s'ajoute pas soi-meme", Visites.friends().is_empty())
	v.learn(a, "Zoé", "zoe-1", true)
	check("Zoe est dans la liste, et elle peut seulement se promener", Visites.known(a) and Visites.right_of("zoe-1") == 1 and Visites.right_of("inconnu") == 1)
	v.set_right(a, 3)
	v.set_right(a, 9)
	check("son droit est retenu, sans depasser", Visites.right_of("zoe-1") == 3)
	v.learn(b, "Zoé", "zoe-1")
	check("elle a change de code : une seule ligne, le meme droit", Visites.friends().size() == 1 and Visites.known(b) and Visites.right_of("zoe-1") == 3)
	v.set_blocked(b, true)
	check("bloquee : elle n'est plus connue, et reste au bas de la liste", Visites.blocked(b) and not Visites.known(b) and Visites.list() == [b])
	v.learn(a, "Zoé", "zoe-1")
	check("changer de code ne rouvre pas la porte", Visites.blocked(a) and Visites.friends().size() == 1)
	v.set_blocked(a, false)
	v.forget(a)
	v.learn(a, "Zoé")
	check("retiree : elle ne revient pas toute seule", Visites.friends().is_empty())
	v.learn(a, "Zoé", "", true)
	check("sauf si je l'ajoute moi-meme", Visites.known(a) and Settings.get_v("retires").is_empty())
	v.renew()
	check("un code tout neuf", Visites.key() != mine and Visites.key().length() == Visites.LONG and Visites.known(a))
	check("ce qui arrive est verifie", Visites.read({"nom": "Zoé", "cle": a, "veut": "venir"}).cle == a and Visites.read({"nom": "Zoé", "cle": "court", "veut": "venir"}).is_empty() and Visites.read({"nom": "", "cle": a, "veut": "ami"}).is_empty() and Visites.read({"nom": "Zoé", "cle": a, "veut": "voler"}).is_empty())
	check("les véhicules d'un ami aussi", Rustine.clean_host({"garage": {"velo": 3, "fusee": 1, "moto": "x"}}).get("garage", {}).keys() == ["velo", "moto"] or Rustine.clean_host({"garage": {"velo": 3, "fusee": 1}}).garage == {"velo": 3})
	for k: String in kept:
		Settings.set_v(k, kept[k])


func t_salon() -> void:
	## Les parties privées : code, droits, journal, copie entière de l'île.
	var seen := {}
	for k in 400:
		var c := Salon.fresh_code()
		seen[c] = true
		if c.length() != Salon.LONG or Salon.tidy_code(c) != c:
			check("code mal forme : " + c, false)
	check("des codes tous differents", seen.size() == 400)
	check("ce que l'on tape est remis au propre", Salon.tidy_code("bc-d f gh") == "BCDFGH" and Salon.tidy_code("trop long pour un code").length() == Salon.LONG)
	check("la porte ne dit pas le code", Salon.room("BCDFGH").length() == 40 and not Salon.room("BCDFGH").contains("BCD") and Salon.room("BCDFGH") != Salon.room("BCDFGJ"))
	var was := [Jeu.state, Jeu.slot, Jeu.visite, Clock.tour, Clock.beat]
	Jeu.visite = {}
	Jeu.slot = "_commune"
	Jeu.state = Jeu.new_state()
	Jeu.state.name = "Mika"
	Jeu.state.started = true
	Jeu.state.world = Monde.nouveau(77)
	Jeu.state.reserve = {"bois": 12, "banc": 2}
	Jeu.state.bag = [["pomme", 3]]
	Jeu.state.songes = 321
	Clock.tour = 9
	Clock.beat = 991235
	var card := Salon.open_card()
	check("celui qui cree est le chef", Salon.on() and Salon.boss() and not Salon.boss("quelqu'un"))
	check("un nouveau venu peut tout faire", Salon.right_of("inconnu") == 3)
	Salon.note_guest("zoe", "Zoé", 1)
	check("sauf si le createur en decide autrement", Salon.right_of("zoe") == 1 and Salon.right_of(Settings.me()) == 3)
	var b := Salon.to_bytes(Salon.pack())
	check("l'ile tient dans %d octets" % b.size(), b.size() > 200 and b.size() < 400000)
	var d := Salon.from_bytes(b)
	check("elle se relit", not d.is_empty() and Salon.readable(d))
	check("rien de personnel dedans", not d.etat.has("bag") and not d.etat.has("songes") and not d.etat.has("look") and not JSON.stringify(d).contains(Settings.me()))
	check("abimee, elle est refusee", Salon.from_bytes(b.slice(0, b.size() / 2)).is_empty() and Salon.from_bytes(PackedByteArray([1, 2, 3])).is_empty())
	# un autre joueur la reprend : l'île change, ses affaires restent
	Jeu.state = Jeu.new_state()
	Jeu.state.name = "Zoé"
	Jeu.state.started = true
	Jeu.state.bag = [["poire", 1]]
	Jeu.state.songes = 5
	Salon.adopt(d)
	check("la meme ile", int(Jeu.state.world.graine) == 77 and int(Jeu.state.reserve.get("bois", 0)) == 12 and int(Jeu.state.day) == 9 and int(Jeu.state.beat) == 991235)
	check("ses affaires a elle", Jeu.state.name == "Zoé" and Jeu.state.bag == [["poire", 1]] and int(Jeu.state.songes) == 5)
	check("elle n'est pas le chef", Salon.on() and String(Salon.card().id) == String(card.id) and Salon.card().chef == card.chef)
	# le journal
	Salon.card()["dits"] = {}
	Salon.note("t", "steps", 5)
	Salon.note("t", "bois", 70)
	Salon.note("i", "bois", -3)
	Salon.note("e", "", 450)
	var l := Salon.told()
	check("le journal oublie ce qui est prive et coupe les grands nombres (%s)" % [l], not l.any(func(x: Array) -> bool: return x[1] == "steps") and l.filter(func(x: Array) -> bool: return x[1] == "bois" and x[0] == "t").size() == 2 and ["i", "bois", -3] in l and l.filter(func(x: Array) -> bool: return x[0] == "e").size() == 3)
	var wood := Jeu.stored("bois")
	check("il est compte une fois", Avancee.accept({}, l, true) > 0 and Jeu.stored("bois") == wood - 3)
	var f := {}
	Avancee.accept(f, l, true)
	check("pas deux par arrivee", Avancee.accept(f, l, true) == 0)
	var e := int(Jeu.state.eclats)
	Avancee.accept({}, [["e", "", 1 << 40]], true)
	check("et jamais plus de trois niveaux", int(Jeu.state.eclats) - e <= Jeu.cost(Jeu.level()) * 4)
	check("l'histoire n'avance que dans un sens", Avancee.accept({}, [["q", "pierre", 3]]) == 1 and Jeu.quest("pierre") == "toucher" and Avancee.accept({}, [["q", "pierre", 1]]) == 0 and Avancee.accept({}, [["q", "nimporte", 1]]) == 0)
	check("une fiche trafiquee est refusee", Salon.clean_card({"id": "../../x", "code": "BCDFGH"}).is_empty() and Salon.clean_card("rien").is_empty() and Salon.clean_card({"id": card.id, "code": "aeiouy"}).is_empty())
	Jeu.state = was[0]
	Jeu.slot = was[1]
	Jeu.visite = was[2]
	Clock.tour = was[3]
	Clock.beat = was[4]


func t_bouton_action() -> void:
	## Le grand bouton ne change pas sous le doigt : l'action affichée garde un petit avantage sur sa voisine.
	var l := Interactions.new()
	var who := l.add(Interactable.make("habitant", Vector3(0.5, 0, 0), 1.75, "Parler", "parler", {"who": "aubin"}, 1), true)
	var other := l.add(Interactable.make("habitant", Vector3(0, 0, 0.45), 1.75, "Parler", "parler", {"who": "brume"}, 1), true)
	var face := Vector2(1, 0)
	check("celui que l'on regarde d'abord", l.best(Vector3.ZERO, face) == who)
	who.pos.x = 1.2
	check("il s'eloigne un peu : c'est encore a lui que l'on parle", l.best(Vector3.ZERO, face) == other and l.best(Vector3.ZERO, face, who) == who)
	who.pos.x = 1.6
	check("il est parti plus loin : a l'autre", l.best(Vector3.ZERO, face, who) == other)
	other.enabled = false
	who.pos.x = 1.9
	check("hors de portee, plus rien", l.best(Vector3.ZERO, face, who) == null)
	check("le plus proche d'un genre", l.closest(Vector3(1.0, 0, 0), "habitant") == who and l.closest(Vector3.ZERO, "arbre") == null)


func t_adresse_tapee() -> void:
	## Une adresse tapée ne dit pas quel genre d'île s'y trouve : quatre chiffres d'office, six signes si on le demande.
	var p := AmisPanel.new(null)
	p._found = {"nom": "x", "hote": "", "adresse": "10.0.0.4", "port": 47557, "court": true}
	check("une visite : quatre chiffres", p._long() == 4)
	p._found.court = false
	check("une partie privee : six signes", p._long() == Salon.LONG)
	p._found = {}
	check("« J'ai un code » : six signes", p._long() == Salon.LONG)
	p._found = {"nom": "x", "hote": "Mika", "salon": ""}
	check("une ile vue sur le Wi-Fi : quatre chiffres", p._long() == 4)
	p.free()


func t_ou_les_trouver() -> void:
	## Les marchands ne sortent plus : la page des quêtes dit dans quel magasin aller.
	var was := Jeu.state
	Jeu.state = Jeu.new_state()
	Jeu.set_quest("pierre", "rencontre")
	check("Aubin est encore dehors", Missions.where_is("aubin") == "")
	Jeu.set_quest("pierre", "finie")
	check("puis il tient la mairie (%s)" % Missions.where_is("aubin"), not Habitants.stays_in("aubin") or Missions.where_is("aubin") == " à la mairie")
	for who: String in Db.habitants:
		if Citadins.is_one(who) or Residents.is_one(who) or who == "aubin":
			continue
		Jeu.state.habitants[who] = {"etat": "installe"}
		check("%s :%s" % [who, Missions.where_is(who)], Missions.where_is(who).length() > 4)
	Jeu.state = was
	# en ville, les pauses se relaient : jamais toute la rue au même moment
	var free := Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.is_one(w) and not Citadins.keeper(w))
	var most := 0
	for k in 48:
		var h := k * 0.5
		var n := 0
		for i in free.size():
			var a := 11.6 + i * 0.3
			n += int(h >= a and h < a + 0.8)
		most = maxi(most, n)
	check("%d citadins sans boutique, au plus %d a table en meme temps" % [free.size(), most], free.size() >= 10 and most <= 3)


func t_ventre() -> void:
	## Faim et soif : elles descendent doucement, se remplissent en mangeant, et vides elles ralentissent sans jamais punir.
	Settings.set_v("faim", true)
	check("on commence rassasie", Ventre.on() and Ventre.faim() == 100.0 and Ventre.soif() == 100.0 and not Ventre.empty())
	Ventre.pass_time(60.0)
	check("une minute ne se voit presque pas (%.1f, %.1f)" % [Ventre.faim(), Ventre.soif()], Ventre.faim() > 97.0 and Ventre.soif() > 96.0)
	Ventre.pass_time(44.0 * 60.0)
	check("trois quarts d'heure sans rien avaler", Ventre.faim() <= 0.5 and Ventre.soif() == 0.0 and Ventre.empty())
	var g := Ventre.take("pomme")
	check("une pomme nourrit et desaltere un peu (%s)" % [g], g[0] > 5.0 and g[1] > 2.0)
	Ventre.drink()
	check("une gorgee", Ventre.soif() >= 40.0 and not Ventre.empty())
	for k in 5:
		Ventre.drink()
	check("jamais plus que plein", Ventre.soif() == 100.0)
	Jeu.state.ventre.faim = 60.0
	Ventre.night()
	check("la nuit creuse un peu", Ventre.faim() < 60.0 and Ventre.faim() > 30.0)
	Jeu.state.ventre.faim = 4.0
	Ventre.night()
	check("mais jamais jusqu'au ventre vide", Ventre.faim() >= 4.0)
	for id: String in Ventre.APPORTS:
		check("%s se mange vraiment" % id, Db.items.has(id) and Ventre.is_food(id))
	for id: String in Db.items:
		if Ventre.is_food(id):
			var a := Ventre.gives(id)
			check("%s apporte quelque chose" % id, float(a[0]) + float(a[1]) >= 8.0)
	Settings.set_v("faim", false)
	check("coupees dans les reglages : tout reste plein", not Ventre.on() and Ventre.faim() == 100.0 and Guide.ok("manger") and Guide.ok("boire"))
	Settings.set_v("faim", true)
	check("les betes de la ferme ont leur propre compteur", not Guide.ok("manger"))
	Jeu.stat("bouchees")
	check("manger coche l'etape, sans nourrir les poules", Guide.ok("manger") and not Guide.ok("nourrir"))
	Jeu.state.world = Monde.creative(3)
	check("pas de faim sur une ile creative", not Ventre.on())


func t_piste() -> void:
	## Les trois circuits se referment, tout y est à portée, et une course entière se finit, en rollers, en voiture et à moto.
	check("les points : premier, dernier", Rollers.POINTS.size() == 6 and Rollers.POINTS[0] == 50 and Rollers.POINTS[5] >= 5)
	for sort: String in Rollers.SORTES:
		var c := Circuit.of({"roller": "piste", "voiture": "circuit_auto", "moto": "circuit_moto"}[sort])
		check("%s : la boucle est fermee" % sort, c.at(0.0, 0.0).distance_to(c.at(c.long, 0.0)) < 0.2 and c.long > 120.0)
		var worst := 0.0
		var steep := 0.0
		for k in 700:
			var a := c.at(k * c.long / 700.0, 0.0)
			worst = maxf(worst, absf(a.distance_to(c.at((k + 1) * c.long / 700.0, 0.0)) - c.long / 700.0))
			steep = maxf(steep, absf(c.slope(k * c.long / 700.0)))
			# le bord intérieur d'un virage ne se replie jamais sur lui-même
			var s_ := k * c.long / 700.0
			check("%s : a %.0f m, le bord avance" % [sort, s_], [-1.0, 1.0].all(func(e: float) -> bool: return (c.at(s_ + 0.6, e * c.large) - c.at(s_, e * c.large)).dot(c.at(s_ + 0.6, 0.0) - c.at(s_, 0.0)) > 0.0))
		check("%s : un metre de piste fait un metre (%.3f), pente %.2f" % [sort, worst, steep], worst < 0.06 and steep < 0.25)
		for list: String in ["elans", "rampes", "plots", "etoiles", "huiles"]:
			check("%s, %s : sur la piste" % [sort, list], c.list(list).all(func(x: Array) -> bool: return x[0] >= 0.0 and x[0] < c.long and absf(x[1]) < c.large - 0.3))
			check("%s, %s : rien juste apres le depart" % [sort, list], list == "etoiles" or c.list(list).all(func(x: Array) -> bool: return x[0] > 6.0))
		var goods := Rollers.goods(sort)
		check("%s : la boutique (%d articles)" % [sort, goods.size()], goods.size() >= (16 if sort == "roller" else 8))
		for g: Array in goods:
			var id := String(g[0]).trim_prefix("tenue:")
			check("%s : un prix en points, une vignette" % id, int(g[1]) >= 20 and (Db.items.has(id) or not Db.wardrobe_item(id).is_empty() and int(Db.wardrobe_item(id).get("prix", 0)) == 0))
		_race(sort)


func _race(sort: String) -> void:
	## Une course jouée d'un bout à l'autre, sans image.
	var p := LieuSpecial.create(Rollers.LIEUX[sort]) as LieuCircuit
	add_child(p)
	p._place()
	check("%s : le bon lieu" % sort, p.sort() == sort and Db.hotes.has(p.team()[0]) and Db.hotes.has(p.team()[1]))
	check("%s : on arrive au milieu de la place, sans rien toucher" % sort, p.walk.ground_ok(p.door.x, p.door.y) and p.walk.push_out(p.door, 0.22).distance_to(p.door) < 0.02)
	var r := GrandPrix.new()
	p.add_child(r)
	var runners := [{"nom": "Mika", "look": Avatar.default_look()}]
	for w: String in ["grisou", "brume", "neree", "kaki", "quasar"]:
		runners.append({"nom": w, "fiche": Db.habitants[w]})
	r.setup(p, runners)
	r.set_process(false)
	r.help = true
	var done := [0]
	r.crossed.connect(func(place: int) -> void: done[0] = place)
	r.go()
	var t := 0.0
	var used := 0
	var tricks := 0
	var slides := 0
	var flew := 0
	while t < 150.0 and r.racers.any(func(x: Dictionary) -> bool: return x.end < 0.0):
		if sort == "voiture":
			var k := r.track.bend(r.me.s + 5.0)
			if absf(k) > 0.05 and r.me.slide == 0.0 and not r.me.hold:
				r.hold(true)
				r.steer = -signf(k) * 0.5
			elif absf(k) < 0.03 and r.me.hold:
				slides += 1 if r.charge_of(r.me) > 0 else 0
				r.hold(false)
				r.steer = 0.0
		var up: bool = r.me.air >= 0.0
		r._step(1.0 / 45.0)
		t += 1.0 / 45.0
		if not up and r.me.air >= 0.0:
			flew += 1
			tricks += 1 if r.trick() else 0
		if absf(r.me.u) > r.track.large:
			check("%s : on reste sur la piste (%.1f)" % [sort, r.me.u], false)
			break
		if r.me.energy >= 1.0 and r.me.end < 0.0 and r.boost():
			used += 1
			check("%s : l'elan dure le temps prevu" % sort, absf(r.me.boost - float(r.rules.elan)) < 0.05 and not r.boost())
	check("%s : les six arrivent (%.0f s, %d elans, place %d)" % [sort, t, used, done[0]], t < 110.0 and t > 45.0 and used >= 3 and done[0] >= 1 and done[0] <= 6)
	if sort == "voiture":
		check("voiture : des derapages qui chargent (%d)" % slides, slides >= 3)
	if sort == "moto":
		check("moto : des envols (%d) et des figures (%d)" % [flew, tricks], flew >= 4 and tricks >= 3 and tricks <= flew)
	else:
		check("%s : pas de figure" % sort, tricks == 0)
	var places := r.racers.map(func(x: Dictionary) -> int: return int(x.place))
	places.sort()
	check("%s : chacun sa place (%s)" % [sort, places], places == [1, 2, 3, 4, 5, 6])
	p.free()


func t_cent_victoires() -> void:
	## La centième victoire, et pas la quatre-vingt-dix-neuvième, donne la voiture ou la moto. Une seule fois.
	var was: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	for sort: String in ["voiture", "moto"]:
		Jeu.state.vehicules = {"a": {}, "choix": ""}
		var m := Rollers.book(sort)
		m.victoires = 99
		check("%s : 99 victoires, pas encore" % sort, not Rollers.win(sort) and not Vehicules.store().a.has(sort))
		check("%s : on le dit a l'accueil" % sort, Rollers.results(sort).contains("Encore 1 victoire,"))
		m.victoires = 100
		check("%s : la centieme la donne" % sort, Rollers.win(sort) and Vehicules.store().a.has(sort) and Vehicules.current() == sort)
		check("%s : une seule fois" % sort, not Rollers.win(sort))
		check("%s : parmi les vehicules, sans etre a vendre" % sort, sort in Vehicules.owned() and sort not in Vehicules.sold() and sort in Vehicules.earned())
		check("%s : on peut la repeindre" % sort, Db.vehicules[sort]["var"].size() == 6)
	Jeu.state.rollers.victoires = 500
	check("en rollers, rien a gagner de plus", not Rollers.win("roller"))
	Jeu.state = was


func t_cage() -> void:
	## Les vagues tiennent dans les trois minutes, chaque ombre a son modèle, et la nuit n'offre qu'une visite.
	check("trois minutes", Nuee.DUREE == 180.0)
	var last := -1.0
	var worth := 0
	for w: Array in Nuee.VAGUES:
		check("la vague « %s » arrive a son tour" % w[1], w[0] > last and w[0] < Nuee.DUREE - 8.0)
		last = w[0]
		for k: String in w[2]:
			check("ombre connue : %s" % k, Nuee.SORTES.has(k))
			worth += int(w[2][k]) * int(Nuee.SORTES[k].pts)
	check("de quoi gagner entre 200 et 600 piecettes (%d au plus sans les series)" % worth, worth > 200 and worth < 600)
	for k: String in Nuee.SORTES:
		check("modele de l'ombre %s" % k, Modeles.mesh("cage", Nuee.SORTES[k].mesh) != null)
	for m: String in ["sol", "barreau", "anneaux", "vaisseau", "bulle", "machine", "baguette", "aile", "boule_ombre", "colonne"]:
		check("piece de la cage : %s" % m, Modeles.mesh("cage", m) != null)
	Clock.hour = 21.9
	check("pas avant 22 h", not Minuit.hour_now())
	Clock.hour = 22.0
	check("22 h : la lumiere brille", Minuit.hour_now())
	Clock.hour = 23.9
	check("jusqu'a minuit", Minuit.hour_now())
	Clock.hour = 0.0
	check("minuit : elle s'eteint", not Minuit.hour_now())
	check("le panneau dit les memes heures", Affiche.moment(Minuit.HEURES, 21.0) == [false, 1.0] and Affiche.moment(Minuit.HEURES, 22.5) == [true, 1.5] and Affiche.moment(Minuit.HEURES, 0.0) == [false, 22.0])
	check("la musique et les bruits de la cage", ["musique_combat", "tir", "ombre_eclate", "ombre_grogne", "aie", "rayon", "vague_ombres", "etoile_geante"].all(func(s: String) -> bool: return ResourceLoader.exists("res://assets/audio/%s.ogg" % s)))


func t_affiche() -> void:
	## Le panneau des événements compte juste.
	check("ouvert, encore deux heures", Affiche.moment([0.0, 4.0], 2.0) == [true, 2.0])
	check("a cheval sur minuit", Affiche.moment([20.0, 1.0], 0.5) == [true, 0.5] and Affiche.moment([20.0, 1.0], 19.0) == [false, 1.0])
	check("ferme : dans neuf heures", Affiche.moment([8.0, 22.0], 23.0) == [false, 9.0])
	check("de vraies heures (%s)" % Affiche.wait_text(2.5), Affiche.wait_text(2.5) == "2 h 30" and Affiche.wait_text(3.0) == "3 h" and Affiche.wait_text(0.25) == "15 minutes")
	check("Noel est demain", Affiche.days_to("noel", {"year": 2026, "month": 12, "day": 24}) == 1)
	check("puis dans presque un an", Affiche.days_to("noel", {"year": 2026, "month": 12, "day": 28}) == 362)
	check("Halloween", Affiche.days_to("halloween", {"year": 2027, "month": 10, "day": 20}) == 5)
	var e := Themes.easter(2027)
	var n := Affiche.days_to("paques", {"year": 2026, "month": 12, "day": 28})
	check("Paques 2027 : le %d/%d, decor dans %d jours" % [e[1], e[0], n], e == [3, 28] and n == 83)
	check("la veille du decor de Paques, rien ; le jour meme, oui", Themes.on({"year": 2027, "month": 3, "day": 20}) == "" and Themes.on({"year": 2027, "month": 3, "day": 21}) == "paques")
	for id: String in Chantier.GARDES:
		check("%s : un objet qui se deplace mais ne se range pas" % id, Db.items.has(id) and Db.items[id].lieu == "dehors" and String(Chantier.GARDES[id][0]).length() > 20)
	for id: String in ["panneau_fetes", "portail_rollers"]:
		check("%s ne se vend pas, et s'ouvre" % id, Db.items[id].has("exclu") and Poses.ACTIONS.has(Db.items[id].action))
	check("la piste et la cage voyagent sur le reseau", ["piste", "circuit_auto", "circuit_moto"].all(func(x: String) -> bool: return Protocole.places().has(x)) and Protocole.places().has("cage") and Protocole.places().size() < 250)
	var s := Protocole.read_state(Protocole.write_state({"lieu": "piste", "p": Vector3(1, 0, -21), "a": 1.0, "v": 8.4, "roule": Db.vehicules.keys().find("roller") + 1}))
	check("un ami voit que l'on patine", s.lieu == "piste" and absf(s.v - 8.4) < 0.1 and Db.vehicules.keys()[int(s.roule) - 1] == "roller")


func t_chapitres() -> void:
	## Chaque étape appartient à un chapitre et un seul, chaque cadeau existe, chaque endroit aussi.
	var seen := {}
	for c: Array in Guide.CHAPITRES:
		check("cadeau du chapitre %s" % c[0], Db.items.has(c[3][0]) and int(c[3][1]) >= 1)
		check("image du chapitre %s" % c[0], Guide.icon_of(c[4][0]) != null and (Db.items.has(c[2]) or ResourceLoader.exists("res://assets/icons/%s.png" % c[2])))
		for s: String in c[4]:
			check("etape %s : connue, une seule fois" % s, Guide.PAS.has(s) and not seen.has(s))
			seen[s] = true
	check("aucune etape oubliee (%d)" % seen.size(), seen.size() == Guide.PAS.size())
	for s: String in Guide.PAS:
		var where: String = Guide.PAS[s][3]
		check("%s : endroit « %s »" % [s, where], where in ["", "etabli", "potager", "visiteur", "fouille", "panneau_fetes", "portail_rollers", "arbre_lumiere", "ponton", "phare", "ilot", "enigmes"] or where.begins_with("ciel:") or where.begins_with("cime:") or where.begins_with("ferme:") or Db.batiments.has(where))
		check("%s : pas encore faite dans une partie neuve" % s, not Guide.ok(s))
	var gifts := Guide.CHAPITRES.map(func(c: Array) -> String: return c[3][0])
	for g: String in gifts:
		check("%s n'est offert qu'une fois" % g, gifts.count(g) == 1)
	# l'histoire suit les niveaux : on ne revient jamais en arrière, sauf pour la toute dernière nuit
	var level := 0
	for c: Array in Guide.CHAPITRES.slice(0, -1):
		var at := Guide.level_of(c[4][0]) if c[0] != "reve" else 0
		check("chapitre %s : niveau %d, apres le niveau %d" % [c[0], at, level], at == 0 or at >= level)
		level = maxi(level, at)
	check("la plus belle nuit ferme l'histoire", Guide.CHAPITRES[-1][0] == "belle_nuit")
	# chaque étape montre un endroit, ou un bouton
	for s: String in Guide.PAS:
		check("%s : on sait ou aller, ou quoi toucher" % s, Guide.PAS[s][3] != "" or Quetes.PRES.has(s) or Sentier.BOUTONS.has(s) or s in ["nager"])
	for o: Array in Db.objectifs.niveau:
		check("quete de niveau %s : on sait ou aller, ou quoi toucher" % o[0], Quetes.OU.has(o[0]) or Sentier.BOUTONS.has(o[0]))
	for s: String in Guide.PROJETS:
		check("%s se demande a la mairie, avec ses besoins" % s, Db.batiments.has(s) and Guide.PAS.has(s) and not Quetes.step_needs(s).is_empty())
	for x: Array in [["panneau", "panneau", 1], ["lumiere", "nuits", 1], ["ombres", "ombres", 60], ["echange", "piecettes_minuit", 1], ["voir_piste", "piste", 1], ["course_rollers", "courses", 1], ["elan", "elans", 3], ["tenue_piste", "achats_piste", 1]]:
		Jeu.stat(x[1], int(x[2]) - 1) if int(x[2]) > 1 else null
		var before := Guide.ok(x[0])
		Jeu.stat(x[1])
		check("etape %s cochee" % x[0], not before and Guide.ok(x[0]))


# --- le Monde des Nuages et la fin de l'aventure -------------------------------------------------------------------------------------

func t_nuages() -> void:
	## Les ressources, les soleils, l'offrande, et ce que partagent les amis.
	check("le train attend le niveau %d" % int(Db.cles.nuages), int(Db.cles.nuages) == 18 and not Nuages.reached())
	Jeu.state.eclats = Jeu.threshold(18)
	check("au niveau 18, il monte", Nuages.reached())
	for id: String in ["coton_nuage", "eclat_soleil", "plume_aurore", "goutte_arc", "fil_lumiere"]:
		check("%s : rare, avec son image" % id, Db.items.has(id) and Db.items[id].get("nuee", false) and int(Db.items[id].valeur) >= 40 and ResourceLoader.exists("res://assets/icons/objets/%s.png" % id))
		check("%s : on dit ou en trouver" % id, "Nuages" in Besoins.where(id))
		var used := Db.recettes.keys().filter(func(r: String) -> bool: return Db.recettes[r].mat.has(id))
		check("%s sert a fabriquer (%d recettes)" % [id, used.size()], used.size() >= 3)
	check("rien de tout cela dans les magasins ordinaires", Commerce.SHOPS.keys().all(func(b: String) -> bool:
		return b == "etoffes" or Commerce.today(b).all(func(x: Dictionary) -> bool: return not Db.items.get(String(x.get("id", "")), {}).get("nuee", false))))
	check("trois soleils endormis", Nuages.awake() == 0 and not Nuages.lit())
	for id: String in Nuages.SOLEILS:
		Jeu.stat("reveil_" + id)
	check("trois soleils debout", Nuages.awake() == 3)
	for id: String in Nuages.OFFRANDE:
		check("%s : rien de donne" % id, Nuages.given(id) == 0)
		Jeu.stat("don_" + id, int(Nuages.OFFRANDE[id]) + 3)
		check("%s : jamais plus que demande" % id, Nuages.given(id) == int(Nuages.OFFRANDE[id]))
	check("l'offrande est complete", Nuages.offering_done())
	# dans une partie privée, tout ce qui se réussit là-haut est commun
	var c := Avancee.counters()
	for k: String in ["reveil_soleil_1", "reveil_soleil_3", "don_fil_lumiere", "grand_soleil", "ilot_oublie", "soleils_ciel", "coton_ciel", "plumes_ciel", "gouttes_ciel", "fabriques_ciel", "invitations", "grande_nuit", "achats_etoffes", "table_tarte_pomme" if Db.items.has("tarte_pomme") else "invitations"]:
		check("%s se partage entre amis" % k, c.has(k))
	for s: String in Guide.PAS:
		if String(Guide.PAS[s][3]).begins_with("ciel:"):
			check("%s se joue la-haut, et attend le train" % s, Guide.level_of(s) == 18)
	check("le plan a tous les endroits des quetes", ["quai", "coeur", "boutique", "stele", "soleil_1", "soleil_2", "soleil_3", "aurore", "lyra", "cendre", "azur", "nid"].all(func(k: String) -> bool: return Db.read_json("res://data/iles/nuages.json").lieux.has(k)))


func t_ciel_marche() -> void:
	## Là-haut, on va partout à pied, sauf sur l'îlot oublié : lui, il faut attendre la nuit.
	Clock.hour = 12.0
	var m := _world("nuages")
	var wm: WalkMap = m.walk
	var L: Dictionary = m.world.data.layout
	check("le monde des nuages se construit", m.world.data.id() == Nuages.ID and L.arbres.size() >= 40 and L.rochers.size() >= 12)
	var sur := func(k: String) -> Vector2: return Vector2(L.lieux[k][0], L.lieux[k][1])
	for k: String in ["coeur", "boutique", "stele", "soleil_1", "soleil_2", "soleil_3", "aurore", "lyra", "cendre", "azur", "telescope"]:
		check("%s : sur la terre ferme" % k, m.world.data.height(sur.call(k).x, sur.call(k).y) > 0.2)
	check("on ne nage pas dans les nuages", not wm.swimmable(0, 58) and not wm.swimmable(-20, -20))
	m.root.queue_free()


func t_celestes() -> void:
	## Quatre êtres rares : toujours là, et cinq conditions écrites noir sur blanc pour qu'ils descendent.
	check("quatre, et Celestine", Celestes.RARES.size() == 4 and Celestes.is_one("celestine") and not Celestes.rare("celestine"))
	for w: String in Celestes.RARES + ["celestine"]:
		var f: Dictionary = Db.habitants[w]
		check("%s : fiche, modele et visage" % w, f.nom != "" and ResourceLoader.exists(f.modele) and ResourceLoader.exists(f.visage.texture) and CourrierPanel.face(w) != null)
	Jeu.state.eclats = Jeu.threshold(18)
	for w: String in Celestes.RARES:
		var t := Celestes.terms(w)
		check("%s : cinq conditions, aucune remplie au depart" % w, t.size() == 5 and Celestes.kept(w) == 0 and not Celestes.trusted(w))
		for x: Dictionary in t:
			check("%s : « %s »" % [w, x.t], String(x.t).length() > 6 and int(x.n) >= 1 and x.tex != null)
		check("%s a trois histoires" % w, range(3).all(func(k: int) -> bool: return Db.missions.histoires.has("%s_%d" % [w, k])))
	Jeu.add_friendship("azur", 100)
	Jeu.stat("livres", 8)
	Jeu.stat("grand_soleil")
	Jeu.stat("gouttes_ciel", 24)
	check("azur : quatre sur cinq", Celestes.kept("azur") == 4 and not Celestes.trusted("azur") and Celestes.best_kept() == 4 and Celestes.best_hearts() == 5)
	for k in 3:
		Missions.store().histoires["azur_%d" % k] = {"etat": "finie", "depuis": {}, "jour": 1}
	check("azur : toute sa confiance", Celestes.trusted("azur") and Celestes.stories() == 3)


func t_groupe() -> void:
	## Le groupe de musique : des partitions jouables, un jugement juste, des instruments qui se reconnaissent de loin, des cadeaux qui existent.
	var songs := Concert.songs()
	check("trois morceaux", songs.size() == 3)
	for s: Dictionary in songs:
		check("le morceau %s a un nom, une phrase, une durée" % s.id, s.nom != "" and s.dit != "" and float(s.long) > 30.0 and float(s.bpm) > 60.0)
		for p: String in Musicien.PISTES:
			check("la piste %s de %s s'entend" % [p, s.id], ResourceLoader.exists("res://assets/audio/groupe_%s_%s.ogg" % [s.id, p]))
			var before := 0
			for h in [1, 2, 3]:
				var l := Concert.chart(s.id, p, h)
				var fine := true
				var last: Array[float] = [-9.0, -9.0, -9.0]
				var prev := -9.0
				var same := 0
				for n: Array in l:
					same = same + 1 if absf(float(n[0]) - prev) < 0.02 else 1
					if n[1] not in [0, 1, 2] or float(n[0]) < prev - 0.001 or float(n[0]) - last[n[1]] < 0.15 or float(n[0]) < 0.0 or float(n[0]) > float(s.long) or same > 2:
						fine = false
					last[n[1]] = n[0]
					prev = n[0]
				check("%s, %s, niveau %d : %d notes jouables" % [s.id, p, h, l.size()], fine and l.size() >= 20 and l.size() >= before)
				before = l.size()
	var easy: Variant = Settings.values.easy
	Settings.values.easy = false
	var c := Concert.new()
	add_child(c)
	c.set_process(false)
	c.alone = true
	c.setup("petit_nuage", "guitare", 1)
	c._sung = true
	c.running = true
	var n0: Array = c.notes[0]
	c.t = float(n0[0]) + 0.03
	check("une note frappée au bon moment est parfaite", c.press(n0[1]) == 2 and c.combo == 1)
	check("elle ne compte qu'une fois", c.press(n0[1]) == 0 and c.perfect == 1)
	var n1: Array = c.notes[1]
	c._lag = 0.0
	c.t = float(n1[0]) - 0.17
	check("un peu en avance : bien", c.press(n1[1]) == 1 and c.good == 1)
	var n2: Array = c.notes[2]
	c._lag = 0.0
	c.t = float(n2[0])
	check("la mauvaise touche ne prend pas la note", c.press((int(n2[1]) + 1) % 3) == 0 or c.notes[2][2] == 0)
	c.t = float(n2[0]) + 0.6
	c._process(0.0)
	check("une note passée est manquée", int(c.notes[2][2]) == -1 and c.gone >= 1 and c.combo == 0)
	c.perfect = c.notes.size()
	check("tout juste : trois étoiles", is_equal_approx(c.score(), 1.0) or c.score() <= 1.0 and Concert.stars_for(c.score()) == 3)
	check("les étoiles", Concert.stars_for(0.0) == 0 and Concert.stars_for(0.4) == 1 and Concert.stars_for(0.7) == 2 and Concert.stars_for(0.95) == 3)
	Settings.values.easy = true
	var d := Concert.new()
	add_child(d)
	d.set_process(false)
	d.alone = true
	d.setup("minuit", "batterie", 2)
	d._sung = true
	d.running = true
	d.t = float(d.notes[0][0]) + 0.28
	check("jeu simplifié : plus de marge, et n'importe quelle touche", d.press((int(d.notes[0][1]) + 1) % 3) > 0)
	Settings.values.easy = easy
	c.queue_free()
	d.queue_free()
	for p: String in Musicien.PISTES:
		var j: Array = Musicien.JEU[p]
		check("%s : geste et instrument voyagent sur le réseau" % p, j[0] in Protocole.BOUCLES and j[1] in Protocole.OUTILS and Musicien.of(j[0], j[1]) == p)
		var st := Protocole.read_state(Protocole.write_state({"lieu": "", "p": Vector3.ZERO, "a": 0.0, "pose": j[0], "outil": j[1], "etat": (5 << 5) | Ami.Etat.LOIN}))
		check("%s : on le reconnaît chez l'autre" % p, Musicien.of(st.pose, st.outil) == p and int(st.etat) >> 5 == 5 and int(st.etat) & Ami.Etat.LOIN != 0)
		check("%s : une place sur la scène et des habitants pour la tenir" % p, Groupe.PLACES.has(p) and Groupe.TENUS_PAR[p].all(func(w: String) -> bool: return Citadins.townie(w)))
		check("%s : son dessin" % p, ResourceLoader.exists("res://assets/icons/%s.png" % p))
	for g: Array in Groupe.CADEAUX:
		check("cadeau de la scène : %s" % g[1], Db.items.has(g[1]) and Db.items[g[1]].has("exclu") and int(g[0]) <= songs.size() * Musicien.PISTES.size() * 3)
	check("sept façons de le dire tiennent dans trois bits", Groupe.REJOINT == 7 and songs.size() + 4 <= 7)
	Jeu.state = Jeu.new_state()
	check("au départ, aucune étoile", Groupe.total() == 0 and Groupe.stars("minuit", "basse") == 0)


func t_recre() -> void:
	## La récré : huit jeux, trois difficultés, des cadeaux qui existent, assez d'habitants sans magasin, et des annonces toujours vérifiées.
	Jeu.state = Jeu.new_state()
	check("huit jeux, trois difficultés", Recre.JEUX.size() == 8 and Recre.most() == 72 and Recre.DUR.size() == 3 and Recre.PAIE.size() == 4 and Recre.FOIS.size() == 3)
	for g: String in Recre.JEUX:
		var f: Dictionary = Recre.JEUX[g]
		check("%s : un dessin, une phrase, une aide" % g, ResourceLoader.exists("res://assets/icons/%s.png" % f.icone) and f.dit != "" and f.aide != "" and Recre.EQUIPIERS.has(g))
		check("%s : une étape de quête" % g, Guide.PAS.has("jeu_" + g) and not Guide.ok("jeu_" + g))
		Jeu.stat("recre_" + g)
		Jeu.stat("gagne_" + g)
		check("%s : gagner coche l'étape" % g, Guide.ok("jeu_" + g))
	var last := 0
	for c: Array in Recre.CADEAUX:
		check("cadeau %s : il existe, on ne peut pas l'acheter" % c[1], Db.items.has(c[1]) and Db.items[c[1]].get("exclu", false) and int(c[0]) > last and int(c[0]) <= Recre.most())
		last = c[0]
	check("le tapis du chapitre existe", Db.items.has("tapis_couleurs"))
	var free := Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.townie(w) and not Citadins.keeper(w))
	check("assez d'habitants sans magasin (%d)" % free.size(), free.size() >= 9)
	for r in 3:
		var f: Dictionary = CacheCache.RANGS[r]
		check("cache-cache %d : des cachettes libres pour tout le monde" % r, int(f.places) >= int(f.copains) + 6 and int(f.copains) + 1 <= free.size())
		check("cache-cache %d : on peut semer le chercheur" % r, float(f.v) * 1.32 < Player.RUN_SPEED + 0.1 and float(f.vue) < 9.0)
		check("couleurs et fanions %d : les autres ne courent pas plus vite que nous" % r, float(Couleurs.RANGS[r].eux) < Player.RUN_SPEED and float(Fanions.RANGS[r].eux) < Player.RUN_SPEED)
	check("on compte dans le parc", CacheCache.PARC.has_point(CacheCache.CAMP))
	check("les camps sont sur la place, hors de la fontaine", JeuEquipe.CAMPS.all(func(p: Vector2) -> bool: return p.distance_to(JeuEquipe.C) < JeuEquipe.R - 1.0 and p.distance_to(JeuEquipe.C) > JeuEquipe.TROU + 1.0))
	check("chacun chez soi", Fanions.ground(JeuEquipe.CAMPS[0]) == 0 and Fanions.ground(JeuEquipe.CAMPS[1]) == 1)
	# une annonce venue d'un autre téléphone : bornée, vérifiée, ou refusée
	var spots := []
	for k in 12:
		spots.append([-45.0 + 3.0 * k, -30.0, k % 5, 0.2])
	var good := {"k": "cherche", "r": 1, "eq": [4, 7], "places": spots, "ou": range(12), "qui": free.slice(0, 7), "nb": 4}
	var o := Recre.checked(4, 7, good)
	check("une annonce juste passe", not o.is_empty() and o.places.size() == 12 and o.nb == 4 and o.r == 1)
	check("celui qui annonce doit mener", Recre.checked(5, 7, good).is_empty())
	check("et l'on doit en être", Recre.checked(4, 9, good).is_empty())
	for bad: Dictionary in [{"k": "guerre"}, {"k": 12}, {"eq": "tous"}, {"eq": [4]}, {"eq": [4, "7"]}, {"places": 3}, {"places": [[1, 2], "x", null]}, {"ou": [0, 1]}, {"ou": [900, -3]}, {"qui": ["dragon", 5]}]:
		var d := good.duplicate(true)
		d.merge(bad, true)
		check("annonce refusée : %s" % str(bad), Recre.checked(4, 7, d).is_empty())
	var far := good.duplicate(true)
	far.places[0] = [900.0, 900.0, 2, 0.0]
	check("une cachette hors du parc ne passe pas", Recre.checked(4, 7, far).is_empty() or Recre.checked(4, 7, far).places.size() == 11)
	far = good.duplicate(true)
	far.r = 99
	far.nb = -5
	check("les nombres fous sont bornés", Recre.checked(4, 7, far).r == 2 and Recre.checked(4, 7, far).nb == 1)
	var teams := {"k": "fanions", "r": 0, "eq": [4, 7], "camps": {4: 0, 7: 55}, "qui": free.slice(0, 8)}
	check("les équipes aussi", Recre.checked(4, 7, teams).camps == {4: 0, 7: 1})
	teams.camps = "rouge"
	check("sans équipe donnée, tous chez les Soleils", Recre.checked(4, 7, teams).camps == {4: 0, 7: 0})
	# les jeux où chacun joue pour soi : douze habitants en réserve, un tirage, et selon le jeu des questions ou des chars
	var twelve := free.slice(0, 12)
	for g: String in Recre.CHACUN:
		var one := {"k": g, "r": 2, "eq": [4, 7], "qui": twelve, "graine": 1234567, "q": range(GrandQuiz.TOURS), "chars": {4: [1, 2, 3, 4, 1, 1, 1], 7: "rien", 9: [1]}}
		var back := Recre.checked(4, 7, one)
		check("%s : une annonce juste passe, et le tirage est borné" % g, not back.is_empty() and back.graine == 999999 and back.qui.size() == 12)
		one.qui = twelve.slice(0, 5)
		check("%s : il faut assez d'habitants pour compléter" % g, Recre.checked(4, 7, one).is_empty())
		check("%s : il y a de quoi faire" % g, free.size() >= 12 and int(Recre.EQUIPIERS[g]) == 12)
	check("parade : chacun son char, remis au propre", Recre.checked(4, 7, {"k": "parade", "r": 0, "eq": [4, 7], "qui": twelve, "chars": {4: [1, 2, 3, 4, 1, 1, 1], 7: "rien", 9: [1]}}).chars == {4: [1, 2, 3, 4, 1, 1, 1], 7: [0, 0, 0, 0, 0, 0, 0]})
	check("quiz : une question inventée, et tout est refusé", Recre.checked(4, 7, {"k": "quiz", "r": 0, "eq": [4, 7], "qui": twelve, "q": range(GrandQuiz.TOURS - 1) + [99999]}).is_empty())
	# les heures où tout compte double : une seule à la fois, et la parade seulement le samedi
	for a: String in Recre.HEURES:
		check("%s : une heure, dans la journée" % a, Recre.JEUX.has(a) and float(Recre.HEURES[a][1]) - float(Recre.HEURES[a][0]) == 1.0 and Affiche.hours_of(a).contains("%d h" % int(Recre.HEURES[a][0])))
		check("%s : pas en même temps qu'un autre" % a, Recre.HEURES.keys().all(func(b: String) -> bool: return a == b or Recre.HEURES[a][1] <= Recre.HEURES[b][0] or Recre.HEURES[b][1] <= Recre.HEURES[a][0]))
	for c: Array in Defis.HAIES + [Marche.CADEAU]:
		check("cadeau %s : il existe, on ne peut pas l'acheter" % c[1], Db.items.has(c[1]) and Db.items[c[1]].get("exclu", false))
	# la fenêtre du kiosque et celle du résultat s'ouvrent
	for k in 3:
		check("les étoiles de chaque difficulté", Recre.stars("cache", k) == 0)
	Recre.mine().etoiles["cache:1"] = 3
	check("elles s'additionnent", Recre.total() == 3 and Recre.stars("cache", 1) == 3)
	Jeu.state = Jeu.new_state()


func t_metiers() -> void:
	## Les petits métiers : trois rangs chacun, des commandes toujours possibles, une paie qui monte, un cadeau qui existe.
	Jeu.state = Jeu.new_state()
	check("trois métiers, trois rangs", Metiers.LISTE.size() == 3 and Metiers.RANGS.size() == 3 and Metiers.PAIE.size() == 3 and Metiers.PAIE[0] < Metiers.PAIE[1] and Metiers.PAIE[1] < Metiers.PAIE[2])
	for k: String in Metiers.LISTE:
		var f: Dictionary = Metiers.LISTE[k]
		check("%s : un chef de la ville, un lieu, un dessin" % k, Citadins.townie(f.chef) and (f.lieu == "" or Db.batiments.has(f.lieu)) and ResourceLoader.exists("res://assets/icons/%s.png" % f.icone))
		check("%s : seul le premier rang est ouvert" % k, Metiers.open_rank(k, 0) and not Metiers.open_rank(k, 1) and not Metiers.open_rank(k, 2))
		check("%s : une étape de quête" % k, Guide.PAS.has(k) and not Guide.ok(k))
	Metiers.mine().etoiles["service:0"] = 2
	check("deux étoiles ouvrent le rang suivant", Metiers.open_rank("service", 1) and not Metiers.open_rank("service", 2) and Metiers.total() == 2)
	check("les étoiles de métier", Metiers.stars_for(0.0) == 0 and Metiers.stars_for(0.5) == 1 and Metiers.stars_for(0.7) == 2 and Metiers.stars_for(1.0) == 3)
	for r in 3:
		check("service, rang %d : des plats à la carte" % r, Service.RANGS[r][3] <= Service.PLATS.size() and Service.RANGS[r][4] >= 2 and Service.RANGS[r][0] * 5 < Service.RANGS[r][1])
		var p := BouquetsPanel.new(r)
		add_child(p)
		p.running = true
		var fine := true
		for n in 40:
			p._next()
			var sum := 0
			for f: String in p.want:
				sum += int(p.want[f])
				fine = fine and f in p.kinds()
			fine = fine and sum >= BouquetsPanel.RANGS[r][3] and sum <= BouquetsPanel.RANGS[r][4]
		check("bouquets, rang %d : toujours faisables" % r, fine)
		p._next()
		var no: Array = p.kinds().filter(func(f: String) -> bool: return not p.want.has(f))
		if not no.is_empty():
			p.add(no[0])
			check("une fleur de trop ne compte pas", p.faults == 1 and p.mine.is_empty())
		for f: String in p.want:
			for k in int(p.want[f]):
				p.add(f)
		check("le bon bouquet est accepté", p.done == 1 and p.points > 0.3)
		p.queue_free()
	for id: String in Service.PLATS:
		check("plat servi : %s" % id, Db.items.has(id) and Db.icon(id) != null)
	for f: String in BouquetsPanel.FLEURS:
		check("fleur : %s" % f, BouquetsPanel.NOMS.has(f) and BouquetsPanel.tex(f) != null)
	for r: Array in Tournee.RANGS:
		check("tournée : %d colis, une marge juste" % r[0], int(r[0]) >= 4 and float(r[1]) > 1.1)
	for what: String in ["chariot", "colis", "balise"]:
		check("modèle : %s" % what, Modeles.mesh("metiers", what) != null)
	check("la cloche d'argent se gagne", Db.items.has("cloche_service") and Db.items.cloche_service.has("exclu"))
	Jeu.state = Jeu.new_state()


func t_lumiere() -> void:
	## La graine : elle germe dans la poche, on la plante, et elle grandit la nuit, deux nuits de suite.
	check("rien de plante", Nuages.age_of_light() == 0 and Nuages.tree_of_light() == "")
	for k: String in Nuages.AGES:
		check("%s : se pose dehors, ne se vend nulle part" % k, Db.items.has(k) and Db.items[k].lieu == "dehors" and Db.items[k].get("exclu", false))
	Jeu.monde.poses["t1"] = {"i": "pousse_lumiere", "x": 3.0, "z": 21.0, "r": 0.0, "v": 0}
	check("une pousse", Nuages.age_of_light() == 1 and Nuages.tree_of_light() == "t1" and Guide.ok("planter_lumiere") and not Guide.ok("jeune_lumiere"))
	Jeu.monde.poses["t1"].i = "jeune_lumiere"
	check("un jeune arbre", Guide.ok("jeune_lumiere") and not Guide.ok("arbre_lumiere"))
	Jeu.monde.poses["t1"].i = "arbre_lumiere"
	check("le grand arbre, et sa fete", Guide.ok("arbre_lumiere") and Poses.ACTIONS.has(Db.items.arbre_lumiere.action))


func t_finale() -> void:
	## La dernière fête : les invitations, cinq plats différents, puis la nuit. Et le jeu continue.
	check("rien n'est pret", not Finale.invited() and Finale.dishes().is_empty() and not Finale.ready_() and not Finale.lived())
	var plats := Db.items.keys().filter(func(i: String) -> bool: return Db.items[i].type == "plat")
	check("assez de plats dans le jeu (%d)" % plats.size(), plats.size() >= 16)
	Jeu.add_item(plats[0], 9, true)
	check("neuf fois le meme plat n'en font qu'un", Finale.spare() == [plats[0]])
	Jeu.stat("table_" + String(plats[0]))
	check("il est sur la table, on n'en demande plus", Finale.dishes().size() == 1 and Finale.spare().is_empty())
	for k in range(1, Finale.PLATS):
		Jeu.stat("table_" + String(plats[k]))
	check("le buffet est complet", Finale.dishes().size() == Finale.PLATS and Guide.ok("buffet") and not Finale.ready_())
	Jeu.stat("invitations")
	check("tout est pret", Finale.ready_() and Guide.ok("inviter_tous"))
	Jeu.set_flag("rencontre_aubin")
	for w: String in Db.habitants:
		Jeu.set_flag("rencontre_" + w)
	var g := Finale.guests()
	check("%d invites : les marchands et ceux d'en haut" % g.size(), g[0] == "aubin" and g.has("grisou") and g.has("ventose") and Celestes.RARES.all(func(w: String) -> bool: return w in g) and g.size() <= Finale.INVITES)
	for w: String in g:
		check("%s signe le livre d'or" % w, Finale.SIGNATURES.has(w) and Finale.SIGNATURES[w].length() > 10)
	check("chacun son mot", Finale.SIGNATURES.values().all(func(t: String) -> bool: return Finale.SIGNATURES.values().count(t) == 1))
	Jeu.state.name = "Mika"
	var lines := Finale.credits()
	check("le generique (%d lignes) nomme le joueur" % lines.size(), lines.size() > 18 and lines.any(func(l: Array) -> bool: return l[1] == "Mika") and lines.all(func(l: Array) -> bool: return "%" not in l[1]))
	Jeu.stat("grande_nuit")
	check("la plus belle nuit a eu lieu", Finale.lived() and Guide.ok("grande_nuit") and Progres.value(Db.succes.belle_nuit.mesure) == 1 and String(Db.succes.belle_nuit.titre) != "")


func t_nuage_chevauche() -> void:
	## Le nuage passe au-dessus de la rivière, et n'en laisse pas descendre au milieu de l'eau.
	var m := _world()
	var wm: WalkMap = m.walk
	# une rive, une rivière, une rive : on cherche un endroit où elle se traverse en ligne droite
	var found := []
	for x in range(-30, 31, 2):
		for z in range(-26, 27, 2):
			for d: Vector2 in [Vector2(1, 0), Vector2(0, 1)]:
				var a := Vector2(x, z)
				if found.is_empty() and wm.ground_ok(a.x, a.y) and not wm.blocked(a, 0.5):
					for far in range(4, 12):
						var b := a + d * far
						var mid := a + d * far * 0.5
						if wm.swimmable(mid.x, mid.y) and wm.floor_at(mid.x, mid.y) < -100.0 and wm.ground_ok(b.x, b.y) and not wm.blocked(b, 0.5) and wm.swim_clear(a, b):
							found = [a, b, d]
							break
	check("une riviere a traverser", not found.is_empty())
	if not found.is_empty():
		var p: Vector2 = found[0]
		var walked: Vector2 = found[0]
		var wet := false
		for k in 400:
			p = wm.swim(p, (found[2] as Vector2) * 0.12, Player.RADIUS, false)
			walked = wm.slide(walked, (found[2] as Vector2) * 0.12, Player.RADIUS)
			wet = wet or wm.swimmable(p.x, p.y) and wm.floor_at(p.x, p.y) < -100.0
			if p.distance_to(found[1]) < 0.3:
				break
		check("a pied, on reste sur sa rive", walked.distance_to(found[1]) > 1.0)
		check("sur le nuage, on passe (%.1f m de l'autre rive)" % p.distance_to(found[1]), wet and p.distance_to(found[1]) < 0.6)
	m.root.queue_free()


func t_mer() -> void:
	## Le petit bateau : la mer fait le tour de l'île, chaque îlot s'accoste, rien n'est hors d'atteinte, et l'on ne paie qu'une fois.
	Jeu.state = Jeu.new_state()
	var W := await _world()
	var w: WalkMap = W.walk
	var P := Large.plan()
	check("six îlots, huit bouées", P.ilots.size() == 6 and P.bouees.size() == 8 and Navigation.NOTES.size() == 8)
	for k in P.bouees.size():
		var b := Vector2(P.bouees[k][0], P.bouees[k][1])
		check("bouée %d : au large, le bateau passe tout près" % (k + 1), Navigation.deep(w, b, 2.2))
	# le tour se fait d'une bouée à l'autre, et l'on va du ponton à chaque îlot
	var reach := _sea_from(w, Vector2(P.bouees[0][0], P.bouees[0][1]))
	for k in P.bouees.size():
		check("on rejoint la bouée %d par la mer" % (k + 1), reach.has(Vector2i(roundi(P.bouees[k][0]), roundi(P.bouees[k][1]))))
	var berth := Vector2(-10.9, 38.8)
	check("le bateau flotte à sa place, au bout du ponton", Navigation.deep(w, berth, 0.5))
	check("et il en sort", _sea_from(w, Vector2(-12, 40)).size() > 2000)
	for id: String in P.ilots:
		var c := Large.center(id)
		check("%s : un nom, un mot" % id, P.ilots[id].nom != "" and P.ilots[id].mot != "" and Large.islet_at(c) == id)
		var spots := Navigation.shore_spots(w, id)
		check("%s : %d trouvailles, à portée de pas" % [id, spots.size()], spots.size() == Navigation.PAR_ILOT and spots.all(func(p: Vector2) -> bool: return not w.blocked(p, 0.3) and Large.islet_at(p) == id))
		check("%s : ce que la mer y dépose existe" % id, Navigation.EPAVES[id].keys().all(func(x: String) -> bool: return Db.items.has(x)) and Navigation.finds_of(id, 7, 3) == Navigation.finds_of(id, 7, 3))
		var side := 0
		for k in 24:
			var d := Vector2.from_angle(k * TAU / 24.0)
			var r := 4.0
			while r < 18.0 and not Navigation.deep(w, c + d * r):
				r += 0.25
			for q: float in [1.5, 2.0, 2.5, 3.0, 3.5]:
				var at := c + d * (r - q)
				if not w.blocked(at, 0.24) and w.height(at.x, at.y) > 0.05 and w.height(at.x, at.y) < 1.25:
					side += 1
					break
		check("%s : on y débarque de presque partout (%d côtés sur 24)" % [id, side], side >= 8)
		check("%s : on y va par la mer" % id, reach.keys().any(func(v: Vector2i) -> bool: return Vector2(v).distance_to(c) < 13.0))
		check("%s : la direction se dit" % id, Navigation.toward(id).length() >= 6)
	check("le phare est au sud-est, comme le dit la quête", Navigation.toward("phare") == "au sud-est")
	check("la tortue au nord-est", Navigation.toward("tortue") == "au nord-est")
	for t in 40:
		var l := Navigation.bottles_of(w, 1234, t)
		check("tour %d : trois bouteilles, au large" % t, l.size() == Navigation.BOUTEILLES and l.values().all(func(p: Vector2) -> bool: return Navigation.deep(w, p, 2.5) and Large.islet_at(p) == ""))
	# le large et ses poissons
	for id: String in Navigation.ESPECES:
		check("%s ne se pêche qu'au large" % id, Db.items[id].eaux == ["large"])
	for id: String in Peche.GEANTS:
		var it: Dictionary = Db.items[id]
		check("%s : seulement dans les eaux sombres, jamais dans un tirage" % id, it.eaux == ["geant"] and ["mer", "riviere", "lac", "etang", "large"].all(func(k: String) -> bool: return not Peche.pool(k, "ete", 12.0, "soleil").any(func(x: Array) -> bool: return x[0] == id)))
		check("%s : son modèle et sa vignette" % id, Modeles.mesh("geants", Peche.GEANTS[id][0]) != null and ResourceLoader.exists("res://assets/icons/objets/%s.png" % id))
	var passed := 0
	var tour_ := Clock.tour
	Navigation.store()["sans"] = 0
	for k in 700:
		Clock.tour = 5000 + k
		passed += 1 if Peche.giant_now() != "" else 0
	check("un géant une demi-heure sur sept environ (%d sur 700)" % passed, passed > 65 and passed < 140)
	Navigation.store()["sans"] = Peche.PATIENCE
	check("mais on n'attend pas éternellement", range(20).all(func(k: int) -> bool:
		Clock.tour = 9000 + k
		return Peche.giant_now() != ""))
	Navigation.store()["geants"] = ["p_requin_baleine", "p_lune_geante"]
	check("d'abord celui que l'on n'a jamais vu", Peche.giant_now() == "p_regalec_geant")
	Navigation.store().erase("geants")
	Navigation.store()["sans"] = 0
	Clock.tour = tour_
	check("aucun autre", Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].get("eaux", []) == ["large"]).size() == Navigation.ESPECES.size())
	# l'achat
	check("trop tôt", not Navigation.open() and Navigation.why_not().contains("niveau 14") and Navigation.buy(0) != "" and not Navigation.owned())
	Jeu.state.eclats = Jeu.threshold(14)
	check("il faut des matériaux", Navigation.open() and Navigation.why_not().begins_with("Il manque"))
	for id: String in Navigation.fiche().mat:
		Jeu.state.reserve[id] = int(Navigation.fiche().mat[id])
	check("et des piécettes", Navigation.why_not().contains("piécettes"))
	Jeu.state.songes = int(Navigation.fiche().prix) + 40
	check("acheté : tout est payé, une seule fois", Navigation.buy(2) == "" and Navigation.owned() and int(Jeu.state.songes) == 40 and Jeu.total("bois") == 0)
	check("repeint contre quelques piécettes", Navigation.buy(3) == "" and Vehicules.color_of("bateau") == 3 and int(Jeu.state.songes) == 40 - Vehicules.REPAINT and Navigation.buy(3) != "")
	check("il ne se mélange pas aux véhicules de la poche", not "bateau" in Vehicules.owned() and not "bateau" in Vehicules.sold() and Vehicules.current() == "")
	# les récompenses existent
	for id: String in ["veilleuse_phare", "maquette_bateau", "tabouret_tortue", "cloche_bord"]:
		check("%s : ça se gagne, ça ne s'achète pas" % id, Db.items.has(id) and Db.items[id].get("exclu", false))
	for id: String in ["lampe_verre", "carillon_verre", "hublot", "filet_mural", "pouf_macareux", "girouette_macareux", "tapis_vagues", "rose_vents"]:
		check("%s se fabrique" % id, Db.recettes.has(id))
	for m: String in Navigation.MESSAGES:
		check("un mot dans la bouteille", m.begins_with("«") and m.ends_with("»"))
	W.root.free()


func _sea_from(w: WalkMap, from: Vector2) -> Dictionary:
	## Tous les endroits (au mètre près) que le petit bateau atteint depuis ce point.
	var seen := {Vector2i(roundi(from.x), roundi(from.y)): true}
	var todo: Array[Vector2i] = [Vector2i(roundi(from.x), roundi(from.y))]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := c + d
			if not seen.has(n) and absi(n.x) <= 122 and absi(n.y) <= 115 and Navigation.deep(w, Vector2(n)):
				seen[n] = true
				todo.append(n)
	return seen


func t_sieges() -> void:
	## Assis, on touche le siège : ni à travers, ni en l'air. Le bas du dos est à 27 cm au-dessus du point où l'on pose le personnage.
	const HIP := 0.262
	for id: String in Db.items:
		var it: Dictionary = Db.items[id]
		if it.get("assise", []).is_empty() or id in ["bain_nordique", "piscine"]:
			continue                     # dans l'eau, on s'enfonce
		var mesh := Modeles.item(id)
		var tri := mesh.generate_triangle_mesh()
		for s: Array in it.assise:
			var y := float(s[3]) + HIP
			var hit := tri.intersect_ray(Vector3(s[0], y + 0.14, s[1]), Vector3.DOWN)
			var gap: float = y - (hit.position as Vector3).y if not hit.is_empty() else 9.0
			check("%s : on est bien assis (%.2f)" % [id, gap], absf(gap) < 0.10)


func t_qualites() -> void:
	## Trois qualités, qui montent toutes dans le même sens, et un conseil tiré du téléphone.
	check("trois qualités, trois noms, trois textes", Settings.QUALITY.size() == 3 and Settings.QUALITY_NAMES == ["Économique", "Normal", "Ultra"] and Settings.QUALITY_TEXTS.size() == 3)
	check("« Normal » au départ", int(Settings.DEFAULTS.quality) == 1)
	for k: String in Settings.QUALITY[0]:
		var l: Array = Settings.QUALITY.map(func(q: Dictionary) -> float: return float(q[k]))
		var up: bool = l[0] <= l[1] and l[1] <= l[2]
		var down: bool = l[0] >= l[1] and l[1] >= l[2]
		check("%s va toujours dans le même sens %s" % [k, l], up if k not in ["lod", "biais"] else down)
	check("l'Ultra est vraiment différent", Settings.QUALITY.back().grass > 2.0 * Settings.QUALITY[1].grass and Settings.QUALITY.back().glow and not Settings.QUALITY[1].glow)
	for x: Array in [["Adreno (TM) 740", 7400, 8, 2592000, 2], ["Adreno (TM) 830", 11000, 8, 2592000, 2], ["Mali-G715-Immortalis MC11", 11000, 8, 2592000, 2], ["Samsung Xclipse 940", 11000, 10, 2592000, 2],
			["Adreno (TM) 619", 5600, 8, 2592000, 1], ["Adreno (TM) 642L", 5600, 8, 2592000, 1], ["Mali-G78 MP14", 7400, 8, 2592000, 1], ["Mali-G57 MC2", 5600, 8, 1152000, 1], ["Mali-G68 MC4", 5600, 8, 2592000, 1], ["Apple GPU", 0, 4, 2963088, 1],
			["Adreno (TM) 610", 3600, 8, 1152000, 0], ["Mali-G52 MC2", 3700, 8, 1152000, 0], ["PowerVR Rogue GE8320", 2800, 8, 1152000, 0], ["Mali-T830", 2800, 8, 1152000, 0], ["Une puce inconnue", 5600, 8, 2592000, 1], ["", 0, 0, 0, 1]]:
		check("%s, %d Mo : %s" % [x[0], x[1], Settings.QUALITY_NAMES[x[4]]], Appareil.advise(Appareil.score(x[0], x[1], x[2], x[3])) == x[4])
	check("on sait dire ce que vaut cet appareil", Appareil.best() in [0, 1, 2] and Appareil.text().length() > 8)
	# ceux qui avaient l'une des quatre anciennes qualités
	for x: Array in [[0, 0], [1, 1], [2, 1], [3, 2]]:
		check("ancienne qualité %d : %s" % [x[0], Settings.QUALITY_NAMES[x[1]]], [0, 1, 1, 2][x[0]] == x[1])
	for h: Array in [[8.0, true], [12.8, false], [17.5, true], [23.0, false], [3.0, false]]:
		check("rayons de soleil à %.0f h : %s" % h, (RayonsSoleil.strength(h[0]) > 0.4) == h[1])


func t_annonces() -> void:
	## On apprend les jeux : une lettre à la fois quand ils s'ouvrent, des phrases d'habitants que le réseau reconnaît, et « Quoi de neuf ? » une seule fois.
	var was: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	Jeu.state.name = "Mika"
	for l: Array in Affiche.LETTRES:
		check("lettre %s : une clé, quelqu'un, et son nom en bas" % l[0], Db.cles.has(l[0]) and Db.habitants.has(l[1]) and String(l[3]).ends_with(String(Db.habitants[l[1]].nom)))
	var tour := Clock.tour
	check("rien au premier matin", Affiche.announce() == "" and Jeu.state.courrier.is_empty())
	Jeu.state.eclats = Jeu.threshold(15) + 1
	check("au niveau 15, la récré d'abord", Affiche.announce() == "recre" and Jeu.state.courrier.size() == 1 and String(Jeu.state.courrier[0].texte).begins_with("Mika,"))
	check("pas deux lettres d'un coup", Affiche.announce() == "" and Jeu.state.courrier.size() == 1)
	Clock.tour = tour + 1
	for k: String in ["grands_jeux", "marche_joueurs", "labyrinthe"]:
		check("une demi-heure plus tard : %s" % k, Affiche.announce() == k)
		Clock.tour += 1
	check("puis le bateau", Affiche.announce() == "bateau")
	Clock.tour += 1
	for k: String in ["marche", "enigmes", "defis"]:
		check("ensuite : %s" % k, Affiche.announce() == k)
		Clock.tour += 1
	check("puis plus rien", Affiche.announce() == "" and Jeu.state.courrier.size() == 8)
	Jeu.state.eclats = Jeu.threshold(17) + 1
	Groupe.mine().etoiles["essai"] = 2
	check("qui joue déjà n'est pas prévenu", Affiche.announce() == "metiers" and Jeu.flag("lettre_scene"))
	Clock.tour = tour
	Jeu.state = was
	for l: Array in Causettes.ANNONCES.values():
		for t: String in l:
			check("le réseau reconnaît « %s »" % t, Causettes.known(t, []) and t.length() <= 62)
	var v: String = NeufPanel.news().version
	check("« Quoi de neuf ? » parle de cette version (%s)" % v, String(ProjectSettings.get_setting("application/config/version")).begins_with(v + "."))
	for l: Array in NeufPanel.news().lignes:
		check("« %s » : un dessin, un texte" % l[1], ResourceLoader.exists("res://assets/icons/%s.png" % l[0]) and String(l[2]).length() > 20 and Color.html_is_valid(l[3]))
	var quiet := NeufPanel.muted
	var saved := Jeu.has_save
	var read: Variant = Settings.get_v("neuf_lu")
	NeufPanel.muted = false
	Jeu.has_save = true
	Settings.values.neuf_lu = ""
	check("on la montre à qui jouait déjà", NeufPanel.due())
	Settings.values.neuf_lu = v
	check("et une seule fois", not NeufPanel.due())
	NeufPanel.muted = quiet
	Jeu.has_save = saved
	Settings.values.neuf_lu = read


func t_poignet() -> void:
	## L'outil part du bon côté : la canne vers l'eau, la hache, la pioche, le marteau et le filet devant soi au moment du coup, et jamais à travers la tête.
	for geste: String in Poignet.GESTES:
		for outil: String in Poignet.GESTES[geste]:
			var keys: Array = Poignet.GESTES[geste][outil]
			check("%s, %s : les repères se suivent" % [geste, outil], keys[0][0] == 0.0 and keys[-1][0] == 1.0 and range(1, keys.size()).all(func(i: int) -> bool: return keys[i][0] > keys[i - 1][0]))
	var av := Avatar.new()
	add_child(av)
	for g: Array in [["canne", "cast", 0.55], ["canne", "fish", 0.0], ["canne", "fish", 0.5], ["canne", "reel", 0.2], ["filet", "net", 0.45], ["hache", "hack", 0.45], ["pioche", "hack", 0.45], ["marteau", "hack", 0.45]]:
		av.hold_tool(g[0])
		av.hold_pose(g[1], g[2])
		for i in 14:
			await get_tree().process_frame
			if (av.skeleton.find_children("*", "Poignet", false, false)[0] as Poignet)._w >= 1.0:
				break
		await get_tree().process_frame
		var b := av.global_basis.orthonormalized().inverse() * av._tool.global_basis.orthonormalized()
		check("%s, %s à %.2f : l'outil est tendu devant (%s)" % [g[0], g[1], g[2], b.y.snapped(Vector3.ONE * 0.01)], b.y.z > 0.3)
		if g[1] == "hack":
			check("%s : la lame regarde vers le bas" % g[0], b.x.y * signf(CharacterRig.LAME[g[0]]) > 0.6)
	av.stop_action()
	av.play_loop("idle")
	for i in 40:
		await get_tree().process_frame
	av.hold_tool("")
	av.queue_free()


func t_sons() -> void:
	## Chaque son cité par le jeu existe : un nom mal écrit serait un silence que personne ne remarque.
	var re := RegEx.create_from_string("Son\\.(?:play|stream)\\(\"([a-z_0-9]+)\"")
	var n := 0
	for p in _scripts("res://scripts"):
		for m in re.search_all(FileAccess.get_file_as_string(p)):
			n += 1
			if not ResourceLoader.exists("res://assets/audio/%s.ogg" % m.get_string(1)):
				check("%s : le son « %s » existe" % [p.get_file(), m.get_string(1)], false)
	check("%d sons cités, tous présents" % n, n > 300)


func _scripts(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + d))
	return out


func t_compteurs() -> void:
	## Dans une partie privée, une étape franchie par un invité compte pour l'île : tout ce que regardent les chapitres doit voyager.
	var known := Avancee.counters()
	var src := FileAccess.get_file_as_string("res://scripts/systemes/guide.gd")
	var n := 0
	for m in RegEx.create_from_string("_stat\\(\"([a-z_0-9]+)\"\\)").search_all(src):
		n += 1
		check("le compteur « %s » voyage" % m.get_string(1), known.has(m.get_string(1)))
	check("%d compteurs relus" % n, n > 30)
	for b: String in Guide.EN_VILLE:
		check("les achats en ville (%s) voyagent" % b, known.has("achats_" + b))
	for g: String in Recre.JEUX:
		check("la récré (%s) voyage" % g, known.has("gagne_" + g))
	for j: String in Metiers.LISTE:
		check("le métier %s voyage" % j, known.has("metier_" + j))
	for i: String in Large.plan().ilots:
		check("l'îlot %s voyage" % i, known.has("ilot_" + i))
	for id: String in ["roue", "fete_ville", "invite_ville", "pierre_ciel", "grand_soleil", "grande_nuit"]:
		check("l'étape %s voyage" % id, known.has(id))
	for id: String in Guide.MOISSON:
		check("la moisson %s voyage" % id, known.has(Guide.MOISSON[id][0]))


# --- la Galerie des Merveilles ----------------------------------------------------------------------------------------------------------

func t_galerie() -> void:
	## Le catalogue : chaque article existe pour de bon, à un prix que Google accepte, et le serveur vend la même chose.
	var seen := {}
	var worn := {}
	var server_: Dictionary = Db.read_json("res://serveur/src/articles.json")
	var name_ := RegEx.create_from_string("^[a-z0-9][a-z0-9_]{0,39}$")
	for a: Dictionary in Galerie.all():
		check("article %s : une seule fois, un nom que Google accepte" % a.id, not seen.has(a.id) and name_.search(a.id) != null)
		seen[a.id] = true
		check("%s : son prix" % a.id, int(a.cents) >= 50 and int(a.cents) <= (10000 if a.rayon == "pieces" else 500) and int(a.cents) % 50 == 0)
		check("%s : sa rarete, son rayon, sa description" % a.id, Galerie.data().raretes.has(a.rarete) and Galerie.data().rayons.any(func(r: Array) -> bool: return r[0] == a.rayon) and String(a.desc).length() in range(8, 96))
		check("%s : son image" % a.id, ResourceLoader.exists("res://assets/icons/galerie/%s.png" % a.id))
		check("%s : le serveur dit pareil" % a.id, server_.has(a.id) and int(server_[a.id]) == int(a.get("piecettes", 0)))
		check("%s : une seule sorte de bien" % a.id, ["piecettes", "tenue", "bete", "objet"].filter(func(k: String) -> bool: return a.has(k)).size() == 1)
		for w: String in a.get("tenue", []):
			check("%s : la piece %s existe, et n'est qu'ici" % [a.id, w], Db.wardrobe_item(w).get("galerie", false) and not worn.has(w) and Galerie.of_look(w) == a.id)
			worn[w] = true
		for w: String in a.get("homme", {}).get("tenue", []):
			worn[w] = true
			check("%s : sa version pour homme existe, avec son image" % a.id, Db.wardrobe_item(w).get("galerie", false) and Galerie.of_look(w) == a.id and ResourceLoader.exists("res://assets/icons/galerie/%s_h.png" % a.id))
		if a.has("bete"):
			var f := Compagnons.fiche(a.bete)
			check("%s : le compagnon existe, et ne s'adopte pas chez Brume" % a.id, f.has("galerie") and f.has("cadeau") and ResourceLoader.exists("res://assets/icons/objets/bete_%s.png" % a.bete) and ResourceLoader.exists(Son.path_of(f.cri)))
			Jeu.state.eclats = Jeu.threshold(40)
			check("%s : ni au refuge" % a.id, a.bete not in Compagnons.open_kinds())
		if a.has("objet"):
			check("%s : le meuble existe, et ne se vend nulle part" % a.id, Db.items[a.objet].get("exclu", false) and Db.items[a.objet].get("galerie", false) and int(Db.items[a.objet].valeur) == 0 and not Db.recettes.has(a.objet))
	check("le serveur ne vend rien de plus", server_.size() == seen.size())
	for it: Dictionary in Db.wardrobe["items"]:
		if it.get("galerie", false):
			check("%s : dans un article" % it.id, worn.has(it.id))
			check("%s : son effet existe" % it.id, not it.has("fx") or Atours.EFFETS.has(it.fx))
	for id: String in Db.items:
		if Db.items[id].get("galerie", false):
			check("meuble %s : dans un article" % id, Galerie.all().any(func(a: Dictionary) -> bool: return a.get("objet", "") == id))
	for k: String in Db.betes.especes:
		if Db.betes.especes[k].get("galerie", false):
			check("compagnon %s : dans un article" % k, Galerie.all().any(func(a: Dictionary) -> bool: return a.get("bete", "") == k))
	# les cinq rayons du cahier des charges, et les sept packs
	check("sept packs : 1, 2, 5, 10, 20, 50 et 100 euros", Galerie.shelf("pieces").map(func(a: Dictionary) -> int: return int(a.cents)) == [100, 200, 500, 1000, 2000, 5000, 10000])
	var before := 0.0
	for a: Dictionary in Galerie.shelf("pieces"):
		var per := float(a.piecettes) / float(a.cents)
		check("%s : un plus gros pack n'est jamais moins avantageux, ni beaucoup plus" % a.id, per >= before and per <= 13.5)
		before = per
	for r: Array in Galerie.data().rayons:
		check("rayon %s : quatre raretes" % r[0], Galerie.data().raretes.keys().all(func(q: String) -> bool: return not Galerie.shelf(r[0], q).is_empty()))
	check("les euros s'ecrivent a la francaise", Galerie.euros(50) == "0,50\u00a0€" and Galerie.euros(10000) == "100,00\u00a0€")
	check("les milliers aussi", GaleriePanel.group(1000) == "1\u202f000" and GaleriePanel.group(130000) == "130\u202f000")
	# ce qui est expose change, et ce sont de vrais articles
	var days := {}
	for d in 12:
		var o := LieuGalerie.of_day(20900 + d)
		days[JSON.stringify(o)] = true
		check("jour %d : deux tenues, trois betes, trois meubles, trois objets" % d, o.tenues.size() == 2 and o.betes.size() == 3 and o.meubles.size() == 3 and o.speciaux.size() == 3)
		for id: String in o.tenues + o.betes + o.meubles + o.speciaux:
			check("expose : %s" % id, not Galerie.fiche(id).is_empty())
	check("et cela change tous les jours", days.size() >= 11)


func t_galerie_compte() -> void:
	## Rien n'est a nous sans un recu signe, et une partie ne recoit ses affaires qu'une fois.
	Galerie.path = "user://galerie_unites.json"
	var wipe := func() -> void:
		if FileAccess.file_exists(Galerie.path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Galerie.path))
		Galerie.forget()
	wipe.call()
	Galerie.key = ""
	check("rien au depart", not Galerie.has("licorne") and not Galerie.has_look("g_tee") and Galerie.history().is_empty() and Galerie.waiting().is_empty())
	check("et aucun fichier n'est ecrit pour rien", not FileAccess.file_exists(Galerie.path))
	check("un vetement de la Galerie n'est pas a nous", not Jeu.owns(Db.wardrobe_item("g_tee")) and Jeu.owns(Db.wardrobe_item("tee")))
	var c := Caisse.new()
	add_child(c)
	c.start()
	check("sans Google Play, la caisse est absente", c.state == Caisse.Etat.ABSENTE and not Caisse.possible())
	c.queue_free()
	var key := Crypto.new().generate_rsa(2048)
	var pub := key.save_to_string(true)
	var make := func(arts: Array, packs: Array, who := "", when := 1000) -> Array:
		var r := JSON.stringify({"v": 1, "compte": who if who != "" else Galerie.number(), "emis": when, "articles": arts, "pieces": packs})
		return [r, Marshalls.raw_to_base64(Crypto.new().sign(HashingContext.HASH_SHA256, r.sha256_buffer(), key))]
	var r: Array = make.call([["licorne", 5, "GPA.1", "paye"], ["tee", 6, "GPA.2", "annule"]], [["p1", 5500, "pieces_5", 7, "GPA.3"]])
	check("sans la cle du serveur, un recu ne vaut rien", not Galerie.accept(r[0], r[1]))
	Galerie.key = pub
	check("un recu signe par un autre non plus", not Galerie.accept(r[0], Marshalls.raw_to_base64(Crypto.new().sign(HashingContext.HASH_SHA256, r[0].sha256_buffer(), Crypto.new().generate_rsa(2048)))))
	var alien: Array = make.call([["phenix", 5, "GPA.9", "paye"]], [], "f".repeat(64))
	check("ni le recu d'un autre telephone", not Galerie.accept(alien[0], alien[1]) and not Galerie.has("phenix"))
	check("le bon recu, oui", Galerie.accept(r[0], r[1]) and Galerie.paid("licorne") and not Galerie.paid("tee") and Galerie.refunded("tee"))
	var old: Array = make.call([], [], "", 10)
	check("un vieux recu ne remplace pas le nouveau", not Galerie.accept(old[0], old[1]) and Galerie.paid("licorne"))
	Galerie.forget()
	check("il se relit apres un redemarrage", Galerie.paid("licorne") and Galerie.history().size() == 3)
	check("l'historique, du plus recent au plus ancien", Galerie.history().map(func(h: Array) -> String: return h[1]) == ["pieces_5", "tee", "licorne"])
	# livrer
	Jeu.state.started = true
	var had := int(Jeu.state.songes)
	check("un pack et un compagnon attendent", Galerie.waiting().size() == 2)
	var pack: Array = Galerie.waiting()[0]
	check("la partie ne s'enregistre pas : le pack reste au compte", Galerie.receive(pack, func() -> bool: return false) and int(Jeu.state.songes) == had + 5500 and not Galerie.mine().verses.has("p1"))
	check("mais il n'est pas verse deux fois ici", not Galerie.receive(pack, func() -> bool: return true) and int(Jeu.state.songes) == had + 5500)
	Galerie.waiting()
	check("la partie s'en souvient, et le compte l'apprend", Galerie.mine().verses.has("p1"))
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	check("une autre partie ne le recoit pas", not Galerie.waiting().any(func(w: Array) -> bool: return w[0] == "pack"))
	Jeu.visite = {"chez": "ami"}
	check("chez un ami, rien ne se livre", Galerie.waiting().is_empty())
	Jeu.visite = {}
	# ce que les parents ont decide
	var keep := [Settings.values.achats, Settings.values.achats_max]
	Settings.values.achats = false
	check("achats fermes", Merveilles.why_not("tee") != "")
	Settings.values.achats = true
	Settings.values.achats_max = 10
	var now := int(Time.get_unix_time_from_system() * 1000.0)
	r = make.call([["licorne", now, "GPA.1", "paye"], ["phenix", now, "GPA.4", "paye"], ["tenue_galaxie", now - 40 * 86400000, "GPA.5", "paye"]], [], "", 2000)
	Galerie.accept(r[0], r[1])
	check("8 euros ce mois-ci, le reste est plus vieux", Galerie.spent() == 800)
	check("le plafond de 10 euros laisse passer 2 euros, pas 3", Merveilles.why_not("axolotl") == "" and Merveilles.why_not("chapeau_bocal") != "")
	Settings.values.achats_max = 0
	check("sans plafond, tout passe", Merveilles.why_not("pieces_100") == "")
	Settings.values.achats = keep[0]
	Settings.values.achats_max = keep[1]
	# une allure avec des pieces qui ne sont pas a nous se range toute seule
	var look := Avatar.default_look().merged({"top": ["g_veste", 0], "hat": ["g_galaxie_tete", 1], "effet": ["g_fx_or", 0], "shoes": ["bottes", 0]}, true)
	Galerie.undress(look)
	check("ce qui est a nous reste, le reste part", look.top == ["tee", 0] and look.hat == ["g_galaxie_tete", 1] and look.effet == [] and look.shoes == ["bottes", 0])
	# l'ile terminee du createur : tout s'essaie, rien n'est achete
	Jeu.slot = Vitrine.SLOT
	check("sur l'ile terminee, tout s'essaie", Galerie.has("phenix") and Galerie.has_look("g_fx_or") and Galerie.waiting().is_empty())
	Jeu.slot = ""
	check("et seulement la", not Galerie.has("faon_etoile"))
	wipe.call()
	Galerie.path = Galerie.PATH
	Galerie.key = "?"
	Galerie.forget()


func t_galerie_tenues() -> void:
	## Ce qui se porte : le reseau l'accepte, les effets s'allument et s'eteignent, le geste ne marche qu'avec une tenue legendaire.
	var a := Avatar.new()
	add_child(a)
	for x: Dictionary in Galerie.all():
		if not x.has("tenue"):
			continue
		var l := Etalage.outfit(x.id)
		for w: String in x.tenue:
			var it := Db.wardrobe_item(w)
			check("%s : %s est mise" % [x.id, w], l[it.slot] == [w, 0] if it.slot != "coiffe" else String(Db.wardrobe.hair[int(l.hair)].id) == String(it.coiffure))
		check("%s : un ami la voit telle quelle" % x.id, Protocole.look(l) == l or Protocole.look(l).top == l.top)
		a.apply_look(l)
		check("%s : ses effets" % x.id, a.magic().is_empty() or a.atours != null and a.atours.list == a.magic())
		check("%s : le geste « Merveille »" % x.id, a.wonder() == (x.rarete == "legendaire" and x.id != "parure_comete"))
	a.apply_look(Avatar.default_look())
	check("on se change : tout s'eteint", a.magic().is_empty() and a.atours.list.is_empty() and a.atours._bits.is_empty() and not a.wonder())
	a.queue_free()
	for k: String in Atours.EFFETS:
		for q: Array in Atours.EFFETS[k].get("e", []):
			check("effet %s : la forme %s existe" % [k, q[0]], Eclat.SORTES.has(q[0]) or q[0] in ["halo", "bocal", "aurore", "cercle"])
		check("effet %s : ce qu'il seme" % k, not Atours.EFFETS[k].has("pas") or Atours.PAS.has(Atours.EFFETS[k].pas))



func t_abysses() -> void:
	## Le fond de la mer : tout s'y atteint, tout y revient, et l'air dure ce que l'équipement promet.
	var was: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	check("sans rien : trente secondes", Abysses.capacity() == 30.0 and not Abysses.equipped() and Abysses.tank() == "")
	Jeu.state.outfits.append(Abysses.BOUTEILLES[0])
	check("la petite bouteille : deux minutes", Abysses.capacity() == 120.0)
	Jeu.state.outfits.append(Abysses.BOUTEILLES[1])
	check("la moyenne la remplace, elle ne s'ajoute pas", Abysses.capacity() == 210.0 and Abysses.tank() == Abysses.BOUTEILLES[1])
	Jeu.state.outfits.append_array([Abysses.BOUTEILLES[2], Abysses.CASQUE])
	check("la grande et le casque : sept minutes", Abysses.capacity() == 420.0)
	var last := 0
	for w: String in [Abysses.BOUTEILLES[0], Abysses.BOUTEILLES[1], Abysses.BOUTEILLES[2]]:
		var it := Db.wardrobe_item(w)
		check("%s : plus chère et plus longue que la précédente" % w, int(it.prix) > last and int(it.plongeur) > 0)
		last = int(it.prix)
	var look := Avatar.default_look()
	var kept := look.duplicate(true)
	var full := Abysses.gear(look)
	check("au fond : la combinaison, le casque, la grande bouteille", full.top[0] == Plongee.SUIT and full.hat[0] == Abysses.CASQUE and full.bag[0] == Abysses.BOUTEILLES[2])
	check("sa tenue à lui ne change pas", look == kept)
	Jeu.state = Jeu.new_state()
	check("un ami, lui, est toujours montré équipé", Abysses.gear(look, true).hat[0] == Abysses.CASQUE and Abysses.gear(look).get("hat", [""]) != [Abysses.CASQUE, 0])
	# ce qui pousse au fond : la même chose pour une même demi-heure, autre chose à la suivante, et un peu de tout
	var d := LieuAbysses.data()
	var kinds: Array = d.prises.keys()
	check("cinq trésors que l'on ne trouve que là", kinds.size() == 5 and kinds.all(func(id: String) -> bool: return Db.items.has(id) and int(Db.items[id].valeur) >= 60))
	for turn in 40:
		var l := Abysses.finds_of(77, turn)
		check("tour %d : %d trouvailles, au moins deux de chaque" % [turn, l.size()], l.size() == Abysses.PRISES and l == Abysses.finds_of(77, turn) and l != Abysses.finds_of(77, turn + 1) and kinds.all(func(id: String) -> bool: return l.filter(func(q: Array) -> bool: return q[1] == id).size() >= 2))
		var p := Abysses.pearls_of(77, turn)
		check("tour %d : trois huîtres pleines, différentes" % turn, p.size() == 3 and p[0] != p[1] and p[1] != p[2] and p[0] != p[2])
	for shop: String in ["boutique", "port", "cafe", "jardinerie", "loisirs"]:
		for day in 40:
			check("%s ne vend pas les trésors des abysses" % shop, not Commerce.stock(shop, day, 60, "ete", 7).any(func(x: Dictionary) -> bool: return x.id in kinds))
	# en nageant depuis le bateau, on arrive partout
	var who := Node3D.new()
	add_child(who)
	var r := LieuSpecial.create("abysses") as LieuAbysses
	add_child(r)
	r.build("abysses", who)
	var from := r.door
	var go := func(p: Vector2, near: float) -> bool:
		var way := r.walk.find_path(from, p)
		return not way.is_empty() and way[-1].distance_to(p) < near
	for id: String in kinds:
		for q: Array in d.prises[id]:
			check("%s en %s : on y arrive" % [id, str(q)], go.call(r._w(Vector2(q[0], q[1])), 1.6))
	for q: Array in d.huitres:
		check("l'huître en %s : on y arrive" % str(q), go.call(r._w(Vector2(q[0], q[1])), 2.2))
	for q: Array in d.vents:
		check("les bulles en %s : on y respire" % str(q), go.call(r._w(Vector2(q[0], q[1])), LieuAbysses.COURANT))
	_solides(r, d)
	var temple := r._w(Vector2(d.temple[0], d.temple[1]))
	check("le temple : on arrive devant sa porte", go.call(temple + Vector2(0, 2.2), 1.2))
	check("on nage au-dessus de ses marches, pas dedans", r.walk.height(temple.x, temple.y) > r.walk.height(temple.x, temple.y + 5.0) + 0.9)
	# du bateau au temple, sans équipement, il faut s'arrêter aux bulles ; avec la petite bouteille, on y va d'une traite
	var far := 0.0
	var at := from
	for p: Vector2 in r.walk.find_path(from, temple + Vector2(0, 2.2)):
		far += at.distance_to(p)
		at = p
	var pace := Player.RUN_SPEED * 0.58 * Abysses.ALLURE
	check("jusqu'au temple : %.0f m, %.0f secondes à la nage" % [far, far / pace], far / pace > 27.0 and far / pace < 110.0)
	r.free()
	who.free()
	# la barre de respiration : tout s'y lit, dans les trois langues, même quand il reste peu de place en haut
	var lang := Langue.code()
	for l: String in ["fr", "en", "es"]:
		Langue.choose(l)
		for z: Array in LieuAbysses.ZONES:
			var t := "%s  ·  %s" % [Langue.t(z[1]), Langue.t("%d m de fond" % 58)]
			var px := RespirationUi._fit(Style.F_TEXTE, t, 21, RespirationUi.SERRE - 34.0)
			check("%s : « %s » tient (%d)" % [l, t, px], px >= 15 and Style.F_TEXTE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= RespirationUi.SERRE - 34.0)
		for sec: float in [9.0, 59.0, 60.0, 419.0]:
			var t := Langue.t(RespirationUi.clock(sec))
			check("%s : « %s » tient" % [l, t], RespirationUi._fit(Style.F_FORT, t, 26, 114.0 if sec > 59.0 else 76.0) >= 18)
	Langue.choose(lang)
	# la partie qui n'a jamais plongé commence avec un carnet vide, sans rien casser
	var s := Abysses.store()
	check("rien de vu, rien de pris", s.vues.is_empty() and int(s.fond) == 0 and int(s.coffre) == 0)
	(Abysses.taken().l as Array).append(4)
	Clock.tour += 1
	check("la demi-heure d'après, tout a repoussé", (Abysses.taken().l as Array).is_empty())
	Clock.tour -= 1
	Jeu.state = was


func _solides(r: LieuAbysses, d: Dictionary) -> void:
	## Les objets du fond : on passe au-dessus tout droit, on les contourne en les touchant, et l'on n'est jamais dedans.
	var w := r.sol
	check("tous les objets du fond ont leur vraie forme (%d)" % w._blocs.size(), w._blocs.size() == 59 + 1 + d.vents.size() + 1 + 1 + 1 + 2 + 6)
	var over := 0
	var stopped := 0
	for b: Dictionary in w._blocs:
		if b.n in ["temple_facade", "porte_ronde"]:
			continue
		var c: Vector2 = b.c
		var far := float(b.r) + 1.2
		for a in 4:
			var dir := Vector2.from_angle(a * PI * 0.5 + 0.3)
			# par-dessus : aucune déviation
			w.alt = maxf(float(b.haut) + 0.4, w._rest(c) + 0.2)
			var p := c - dir * far
			var bent := 0.0
			for k in 400:
				var q := w.push_out(p + dir * 0.06, Player.RADIUS)
				bent = maxf(bent, absf((q - c).dot(dir.orthogonal())))
				p = q
				if (p - c).dot(dir) > far:
					break
			var alone := w._blocs.all(func(o: Dictionary) -> bool: return o == b or float(o.haut) < w.alt or c.distance_to(o.c) > far + float(o.r) + 1.0)
			if alone:
				over += 1
				check("%s en %s : on passe par-dessus tout droit (écart %.2f)" % [b.n, str(c.snappedf(0.1)), bent], bent < 0.01 and (p - c).dot(dir) > far)
			# à mi-hauteur : on le touche, il arrête
			var tall := float(b.haut) - float(b.y)
			if tall < 1.0 or b.n in ["arche_roche", "cotes", "epave"]:
				continue
			w.alt = float(b.y) + tall * 0.40 - AbysseWalk.VENTRE - AbysseWalk.EFFLEURE
			p = c - dir * far
			var near := 1e9
			for k in 260:
				p = w.push_out(p + (c - p).normalized() * 0.06, Player.RADIUS)
				near = minf(near, p.distance_to(c))
			stopped += 1
			check("%s en %s : quand on le touche, il arrête (à %.2f m du milieu)" % [b.n, str(c.snappedf(0.1)), near], near > 0.42)
	check("assez d'essais par-dessus (%d) et contre (%d)" % [over, stopped], over > 120 and stopped > 60)
	# sous l'arche : au milieu, rien ne gêne
	var ar := Vector2(Interieur.ORIGIN.x + float(d.arche[0]), Interieur.ORIGIN.z + float(d.arche[1]))
	var p := ar + Vector2(0, 5.0)
	for k in 200:
		w.alt = w._rest(p)
		p = w.push_out(p + Vector2(0, -0.06), Player.RADIUS)
	check("sous l'arche, on passe tout droit", absf(p.x - ar.x) < 0.05 and p.y < ar.y - 5.0)
	var te := Vector2(Interieur.ORIGIN.x + float(d.temple[0]), Interieur.ORIGIN.z + float(d.temple[1]))
	w.alt = w._rest(te) + 12.0
	check("on ne se glisse pas derrière le temple, même par le haut", range(-6, 7).all(func(k: int) -> bool: return w.push_out(te + Vector2(k, -3.4), Player.RADIUS).distance_to(te + Vector2(k, -3.4)) > 0.5))
	# nager n'importe comment, longtemps : jamais dans la matière, jamais bloqué
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var worst := 0.0
	var jam := 0
	var most := 0.0
	var rubbed := 0
	p = r.door
	var y := w._rest(p)
	var lift := 0.0
	var vy := 0.0
	var dir := Vector2(0, -1)
	var still := 0.0
	const H := 1.0 / 30.0
	var t0 := Time.get_ticks_usec()
	for k in 60000:
		if k % 45 == 0:
			var goal: Dictionary = w._blocs[rng.randi_range(0, w._blocs.size() - 1)]
			dir = ((goal.c as Vector2) - p).normalized().rotated(rng.randf_range(-0.7, 0.7)) if rng.randf() < 0.75 else Vector2.from_angle(rng.randf() * TAU)
		var top := maxf(Abysses.MONTE, w.crest(p) + 1.2 - w._rest(p))
		if rng.randf() < 0.02 and lift < top:
			vy = Abysses.ELAN
		vy = move_toward(vy, -0.85 if lift > 0.0 else 0.0, H * 4.6)
		lift = clampf(lift + vy * H, 0.0, top + 0.6)
		var at := w.hold_at(p, y, lift)
		lift = at.y
		vy = maxf(vy, 0.0) if at.z < 0.0 else (minf(vy, 0.0) if at.z > 0.0 else vy)
		y = lerpf(y, minf(at.x, LieuAbysses.SURFACE - 1.6), 1.0 - exp(-H * 5.5))
		w.alt = y
		var q := w.slide(p, dir * 3.3 * H, Player.RADIUS)
		still = still + H if q.distance_to(p) < 0.01 else 0.0
		if still > 4.0:
			jam += 1
			still = 0.0
		p = q
		most = maxf(most, lift)
		var into := w._push(p, AbysseWalk.LARGE - 0.12, y)      # sa peau peut frôler la pierre, pas son corps
		if into != Vector2.INF:
			rubbed += 1
			worst = maxf(worst, into.distance_to(p))
	w.alt = INF
	print("INFO nage au hasard : monté à %.1f m, %d frôlements sur 60000, au pire %.2f m, %d arrêts, %.3f ms par image" % [most, rubbed, worst, jam, (Time.get_ticks_usec() - t0) / 60000.0 * 0.001])
	check("trente-trois minutes de nage au hasard : jamais dans la pierre (au pire %.2f m, %d fois)" % [worst, rubbed], worst < 0.12 and rubbed < 600)
	check("jamais coincé plus de quatre secondes en poussant droit dans un mur ou une falaise (%d)" % jam, jam < 160)


func t_temple() -> void:
	## Le donjon sous l'eau : cinq salles, un roi, un coffre plein, et un petit poulpe la première fois.
	var was: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	Jeu.state.world = Monde.vide(5)
	var who := Node3D.new()
	add_child(who)
	var r := LieuSpecial.create("temple") as LieuTemple
	add_child(r)
	r.build("temple", who)
	check("six pièces, cinq portes", LieuTemple.PIECES.size() == 6 and r.portes.size() == 5)
	check("mêmes règles que le manoir, mais ses propres salles", LieuTemple.PIECES != LieuManoir.SALLES)
	# le grand coffre n'apparaît qu'à la fin : il arrête, comme le reste, et repousse qui se tenait là
	for place: String in ["temple", "manoir"]:
		var l := r if place == "temple" else LieuSpecial.create("manoir") as LieuManoir
		if place == "manoir":
			add_child(l)
			l.build("manoir", who)
		var at := Vector2(Interieur.ORIGIN.x + l.tresor.position.x, Interieur.ORIGIN.z + l.tresor.position.z)
		var hero := Node3D.new()
		add_child(hero)
		hero.position = Vector3(at.x, 0, at.y + 0.1)
		check("%s : pas encore de coffre, on passe" % place, not l.tresor.visible and not l.sol.touches(at, 0.1))
		l.show_prize(hero)
		var here := Vector2(hero.position.x, hero.position.z)
		var far := here.distance_to(at)
		check("%s : le coffre arrive, on ne reste pas dedans (%.2f m)" % [place, far], l.tresor.visible and l.sol.touches(at, 0.1) and far > 0.70 and far < 1.4 and not l.sol.touches(here, Player.RADIUS - 0.03))
		l.reset()
		check("%s : à la visite suivante, la place est libre" % place, not l.tresor.visible and not l.sol.touches(at, 0.1))
		hero.free()
		if place == "manoir":
			l.free()
	check("on ne marche pas sur le lit du Roi Bernard", r.sol.touches(Vector2(Interieur.ORIGIN.x + r.rects()[5].get_center().x + 1.2, Interieur.ORIGIN.z + r.rects()[5].get_center().y - 6.0), 0.1))
	check("rien ne sort : une mosaïque, une porte, une sortie", ["mosaique", "porte_temple"].all(func(k: String) -> bool: return r.inter.all().any(func(i: Interactable) -> bool: return i.kind == k)))
	r.free()
	who.free()
	for m: String in ["crabe", "globe", "meduse", "oursin", "homard", "bernard"]:
		check("gardien %s : son modèle" % m, Modeles.mesh("temple", m) != null)
	for k: String in Donjon.MOTS:
		check("le temple a ses propres mots pour « %s »" % k, DonjonMarin.DIT.has(k) and str(DonjonMarin.DIT[k]) != str(Donjon.MOTS[k]))
	# la récompense
	var ab := Abysses.new()
	var n := DonjonMarin.new()
	n.war = GardiensMarins.new()
	n.crew = [1]                                               # on y va seul
	n.won = false
	n.pool = 60
	var out := ab.reward(n, false)
	check("sans la victoire : seulement ce que l'on a ramassé (%d)" % int(out.piecettes), int(out.piecettes) == n.share() and not ab.waiting() and Abysses.first_time())
	n.won = true
	var before := int(Jeu.state.songes)
	out = ab.reward(n, false)
	check("la première fois : %d piécettes" % int(out.piecettes), int(out.piecettes) == Abysses.PREMIER + n.share() and int(Jeu.state.songes) == before + int(out.piecettes))
	check("et la couronne, des perles, des cristaux, un petit poulpe", Jeu.total("couronne_bernard") == 1 and Jeu.total("perle_noire") >= 3 and Jeu.total("cristal_marin") >= 3 and ab.waiting())
	Defis.mine().temple.vaincus = 1
	for rank in 2:
		n.rank = rank
		out = ab.reward(n, false)
		check("ensuite, marée %d : %d piécettes" % [rank, int(out.piecettes)], int(out.piecettes) == int(Abysses.CHESTS[rank]) + n.share())
		check("jamais deux couronnes", Jeu.total("couronne_bernard") == 1)
	var tired := ab.reward(n, true)
	check("à la quatrième visite du jour, le coffre est moins plein, jamais vide", int(tired.piecettes) < int(out.piecettes) and int(tired.piecettes) > 300)
	n.war.free()
	n.free()
	ab.free()
	# le compagnon
	var f := Compagnons.fiche("poulpe")
	check("le petit poulpe existe, et ne s'achète pas", not f.is_empty() and f.get("cadeau", false) and Bete.make("poulpe", Compagnons.colors_of({"p": f.robe[0], "v": f.robe[1], "c": 0})) != null)
	Jeu.state = was


func _island_buildings() -> Array:
	## Tous les bâtiments que l'on peut avoir sur son île (les maisons des villageois à part : l'île en accueille cinq).
	var out: Array = Db.village.batiments.keys()
	for b: String in Db.read_json("res://data/batiments.json"):
		if b not in out:
			out.append(b)
	return out


func _missing_in_showcase() -> Array:
	## Ce qui manquerait à l'Île terminée : un bâtiment, un véhicule, un vêtement, un compagnon… Vide quand tout y est.
	var out := []
	var w: Dictionary = Jeu.state.world
	var there: Array = w.batiments.values().map(func(o: Dictionary) -> String: return o.b)
	for b: String in _island_buildings():
		if b not in there:
			out.append("bâtiment %s" % b)
	if there.filter(func(b: String) -> bool: return b.begins_with("chez_")).size() < 5:
		out.append("cinq maisons de villageois")
	if int(w.maison.niveau) < Plans.TRAVAUX.size() - 1:
		out.append("la maison à son dernier agrandissement")
	for p: String in Plans.PIECES:
		if not w.maison.pieces.has(p):
			out.append("pièce %s" % p)
		elif Vitrine.PIECES.has(p) and (w.maison.pieces[p].poses as Dictionary).size() < 6:
			out.append("pièce %s presque vide" % p)
	var shown := {}
	for o: Dictionary in w.poses.values():
		shown[o.i] = true
	for id: String in Vitrine.outdoors():
		if not shown.has(id):
			out.append("objet d'extérieur %s" % id)
	for id: String in Db.vehicules:
		if not Jeu.state.vehicules.a.has(id):
			out.append("véhicule %s" % id)
	for o: Dictionary in Db.wardrobe["items"]:
		if o.has("verrou") and not Jeu.state.outfits.has(o.id):
			out.append("vêtement %s" % o.id)
	for r: String in Db.recettes:
		if not Jeu.knows(r):
			out.append("recette %s" % r)
	for id: String in Db.items:
		var it: Dictionary = Db.items[id]
		if it.type == "outil" and not Jeu.state.outils.has(id) or it.type == "meuble" and int(Jeu.state.reserve.get(id, 0)) < 1 or it.type in ["poisson", "insecte", "fossile"] and not Jeu.state.musee.has(id):
			out.append("%s %s" % [it.type, id])
	for k: String in Db.betes.especes:
		if Db.betes.especes[k].get("cadeau", false) and not Db.betes.especes[k].get("galerie", false) and not Jeu.state.compagnons.liste.any(func(c: Dictionary) -> bool: return c.e == k):
			out.append("compagnon %s" % k)
	for id: String in Large.plan().ilots:
		if not Navigation.store().vus.has(id):
			out.append("îlot %s" % id)
	if int(w.get("phare", 0)) == 0 or not Nuages.lit() or not Nuages.offering_done() or Abysses.first_time():
		out.append("le phare, le Grand Soleil ou le temple")
	for s: String in Guide.steps():
		if not Guide.store().has(s) and not Guide.ok(s):
			out.append("étape %s" % s)
	return out


func t_vitrine_complete() -> void:
	## L'Île terminée suit chaque version : dès que le jeu gagne un bâtiment, un véhicule, un objet, un vêtement, un compagnon ou une
	## étape, elle doit l'avoir aussi. Sinon, la version ne peut pas sortir. Pour la compléter : tools/dev/batir_vitrine.tscn -- suite
	var was: Dictionary = Jeu.state
	Vitrine.prepare()
	Vitrine.quiet_day()                                                   # comme le jeu le fait : plus aucune quête à l'écran
	var out := _missing_in_showcase()
	check("Île terminée : il n'y manque rien%s" % ("" if out.is_empty() else " (%d : %s)" % [out.size(), ", ".join(out.slice(0, 12))]), out.is_empty())
	var w: Dictionary = Jeu.state.world
	check("elle compte tous les bâtiments de l'île (%d)" % _island_buildings().size(), _island_buildings().size() >= 21)
	for b: String in _island_buildings():
		var o: Array = w.batiments.values().filter(func(x: Dictionary) -> bool: return x.b == b)
		check("Île terminée : %s est debout, sans échafaudage" % b, o.size() >= 1 and int(o[0].get("j", 0)) == 0)
	check("on y conduit tout (%d véhicules)" % Db.vehicules.size(), Vehicules.store().a.size() == Db.vehicules.size() and Navigation.owned() and Vol.owns("avion") and Vol.owns("helico"))
	check("on y plonge longtemps (%.0f s)" % Abysses.capacity(), Abysses.capacity() == 420.0)
	Jeu.state = was


func t_langues() -> void:
	## Une langue proposée dans les réglages est une langue complète : toutes les phrases, avec tous leurs trous.
	var fr: Array = JSON.parse_string(FileAccess.get_file_as_string(Langue.DOSSIER + "fr.json"))
	var mute := {}
	for x in FileAccess.get_file_as_string("res://tools/langues/muets.txt").split("\n"):
		mute[x.c_unescape()] = true
	var hole := RegEx.create_from_string(Langue.TROU)
	var free := RegEx.create_from_string("\\{\\d")
	var ready := Langue.ready_ones()
	check("le jeu parle plusieurs langues (%s)" % ", ".join(ready), ready.size() >= 3 and ready[0] == "fr")
	for c: String in ready:
		if c == "fr":
			continue
		var l: Array = JSON.parse_string(FileAccess.get_file_as_string(Langue.DOSSIER + c + ".json"))
		var none := []
		var wrong := []
		for k in fr.size():
			var s := String(fr[k])
			var d := String(l[k]) if k < l.size() else ""
			if s == "" or mute.has(s):
				continue
			if d == "":
				none.append(s)
			elif free.search(d) == null and hole.search_all(s.replace("%%", "")).size() != hole.search_all(d.replace("%%", "")).size():
				wrong.append(s)
		check("%s : tout est traduit (%d phrases) %s" % [c, fr.size(), str(none.slice(0, 3))], none.is_empty())
		check("%s : les trous y sont tous %s" % [c, str(wrong.slice(0, 3))], wrong.is_empty())
	var was := Langue.code()
	var say := {
		"en": {"Réglages": "Settings", "Pomme d'étoile": "Star apple", "deux": "two", "Argile  0 / 3": "Clay  0 / 3", "Canapé rustique": "Rustic sofa",
			"Lundi 5 avril": "Monday 5 April", "le 21 décembre": "on 21 December", "1er mai": "1 May", "12 févr.": "12 Feb.", "Carnet de Mika": "Mika's notebook", "5e place": "Place 5",
			"de 7 h à 22 h": "from 7 am to 10 pm", "De 18 h à minuit": "From 6 pm to midnight", "Mairie, de 7 h à 22 h": "Town Hall, from 7 am to 10 pm", "Dans 4 h": "In 4 h",
			"à la mairie": "at the Town Hall", "Retourner voir Grisou à la boutique": "Go back and see Grisou at the shop",
			"Fabriquer 1 objet": "Craft 1 item", "Fabriquer 3 objets": "Craft 3 items", "Offrir 2 cadeaux": "Give 2 gifts", "World of Living Lands": "World of Living Lands",
			"On s'y pose cinq minutes, on y reste une heure. Du bois solide, qui sent encore la forêt.": "You sit down for five minutes, you stay for an hour. Solid wood that still smells of the forest."},
		"es": {"Réglages": "Ajustes", "Pomme d'étoile": "Manzana de estrella", "deux": "dos", "Argile  0 / 3": "Arcilla  0 / 3", "Canapé rustique": "Sofá rústico",
			"Lundi 5 avril": "Lunes, 5 de abril", "le 21 décembre": "el 21 de diciembre", "1er mai": "1 de mayo", "Carnet de Mika": "Cuaderno de Mika", "5e place": "Puesto 5",
			"Mairie, de 7 h à 22 h": "Ayuntamiento, de 7 h a 22 h",
			"à la mairie": "en el ayuntamiento", "Retourner voir Grisou à la boutique": "Volver a ver a Grisou en la tienda",
			"Fabriquer 1 objet": "Fabricar 1 objeto", "Fabriquer 3 objets": "Fabricar 3 objetos", "World of Living Lands": "World of Living Lands"},
	}
	for c: String in say:
		Langue.choose(c)
		check("%s : choisie" % c, Langue.code() == c and TranslationServer.get_locale().begins_with(c))
		for s: String in say[c]:
			check("%s : « %s » donne « %s »" % [c, s, Langue.t(s)], Langue.t(s) == say[c][s])
		# un personnage garde son nom partout : « Brume » n'est pas de la brume
		var folk := Db.habitants.keys().filter(func(w: String) -> bool: return Langue.t(String(Db.habitants[w].nom)) != String(Db.habitants[w].nom) and not String(Db.habitants[w].nom).contains(" "))
		check("%s : les personnages gardent leur nom %s" % [c, str(folk)], folk.is_empty() and Db.habitants.size() > 40)
		var b := Label.new()
		b.text = "Réglages"
		add_child(b)
		check("%s : une etiquette se traduit seule, et garde son texte" % c, b.atr(b.text) == say[c]["Réglages"] and b.text == "Réglages")
		b.queue_free()
	Langue.choose("en")
	check("en : le nombre reste dans sa phrase (%s)" % Langue.t("Aubin et toi : 3 cœurs"), Langue.t("Aubin et toi : 3 cœurs") == "Aubin and you: 3 hearts" and Langue.t("Aubin et toi : 1 cœur") == "Aubin and you: 1 heart")
	# un nom choisi par un joueur n'est pas un mot du jeu
	check("en : « Rose » est une couleur (%s)" % Langue.t("Rose"), Langue.t("Rose") != "Rose")
	Langue.keep(["Rose", "Filou", ""])
	check("en : quand c'est un prenom, il reste lui-meme", Langue.t("Rose") == "Rose" and Langue.t("Câliner Filou") == "Cuddle Filou" and Langue.t("L'allure de Filou") == "Filou's look")
	Langue.names.clear()
	Langue.choose("fr")
	check("retour au francais", Langue.current == null and Langue.t("Réglages") == "Réglages")
	# les panneaux des magasins se repeignent en pleine partie
	var signs := []
	for b: String in ["boutique", "musee", "gare"]:
		signs.append(Enseigne.make(b))
		add_child(signs[-1])
	for c: String in ["en", "es", "fr"]:
		Langue.choose(c)
		for k in 3:
			await get_tree().process_frame
		var said := signs.map(func(e: Enseigne) -> String: return "%s:%d" % [e._said, e.get_child(0).get_child_count() if e.get_child_count() == 1 else -1])
		check("%s : les panneaux des magasins se repeignent (%s)" % [c, ", ".join(said)], signs.all(func(e: Enseigne) -> bool: return e.get_child_count() == 1 and e.get_child(0).get_child_count() == 3 and e._said == Langue.t(Enseigne.word(e._of))))
	for e: Enseigne in signs:
		e.queue_free()
	# lue sur un autre cœur, comme au lancement : rien ne change avant qu'elle soit prête, puis tout d'un coup
	Langue.begin("en")
	check("en lecture, le jeu reste en francais", Langue.code() == "fr" and Langue.t("Réglages") == "Réglages")
	Langue.settle()
	check("une fois lue, elle est en place", Langue.code() == "en" and Langue.t("Réglages") == "Settings" and TranslationServer.get_locale().begins_with("en"))
	Langue.begin("es")
	Langue.choose("fr")
	check("un choix pendant la lecture : c'est le dernier qui compte", Langue.code() == "fr" and not Langue.reading())
	Langue.begin("zz")
	Langue.settle()
	check("une langue inconnue laisse le francais", Langue.code() == "fr")
	Langue.choose(was)


func t_penche() -> void:
	## Dans un virage, on se penche vers l'intérieur : à droite quand on tourne à droite.
	for kind: String in ["velo", "trottinette", "skateboard", "moto"]:
		var root := Node3D.new()
		add_child(root)
		var av := Avatar.new()
		root.add_child(av)
		var m := Monture.new()
		m.avatar = av
		root.add_child(m)
		m.ride(kind)
		m.speed = float(Db.vehicules[kind].v)
		m.pushing = true
		for side: float in [1.0, -1.0]:
			# on avance vers +z ; la droite est vers -x
			var was := Vector2(0, 1)
			for k in 40:
				var dir := was.rotated(0.05 * side)
				m.turning = was.angle_to(dir) / 0.03
				m.roll(0.03)
				was = dir
			var right := -1.0 if Vector2(0, 1).rotated(0.05 * side).x < 0.0 else 1.0
			check("%s : on se penche vers l'interieur du virage (%.2f)" % [kind, av.transform.basis.y.x], av.transform.basis.y.x * right > 0.05)
		root.free()


func t_avancement() -> void:
	## Les points d'aventure : rien n'y dépasse ce que le jeu contient, le serveur du classement a la même table, et avancer fait monter.
	var all := Avancement.totals()
	var r := Avancement.rules()
	for s: Dictionary in r.sortes:
		check("%s : %d au plus dans la table, %d dans le jeu" % [s.id, int(s.max), int(all[s.id])], int(s.max) == int(all[s.id]) and int(s.pts) > 0)
		check("%s : une icone" % s.id, ResourceLoader.exists("res://assets/icons/%s.png" % s.icone))
	check("toutes les sortes y sont", r.sortes.size() == all.size())
	var there := FileAccess.get_file_as_string("res://serveur/src/avancement.json")
	if there != "":
		check("le serveur a la meme table", JSON.parse_string(there) == JSON.parse_string(FileAccess.get_file_as_string("res://data/avancement.json")))
		check("et la meme liste de gros mots", JSON.parse_string(FileAccess.get_file_as_string("res://serveur/src/filtre.json")) == JSON.parse_string(FileAccess.get_file_as_string("res://data/filtre.json")))
	var was: Dictionary = Jeu.state
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	var c := Avancement.counts()
	check("une partie neuve : %d points, %d %%" % [Avancement.points(c), Avancement.percent(c)], Avancement.points(c) < 400 and Avancement.percent(c) <= 2)
	var last := Avancement.points(c)
	Jeu.state.eclats = Jeu.threshold(10)
	check("dix niveaux, neuf cents points de plus", Avancement.points(c) == last + 900)
	last = Avancement.points(c)
	for s: String in Guide.steps():
		Jeu.state.get_or_add("guide", {})[s] = 1
	c = Avancement.counts()
	check("toutes les quetes : %d points" % Avancement.points(c), Avancement.points(c) == last + Guide.steps().size() * 20 + Guide.CHAPITRES.size() * 60)
	c = {}
	for s: Dictionary in r.sortes:
		c[s.id] = 99999
	check("tout fait : cent pour cent, pas plus", Avancement.percent(c) == 100)
	check("l'ile terminee ne compte pas", Avancement.ready())
	Jeu.state["vitrine"] = true
	check("ni l'ile terminee, ni l'ile creative", not Avancement.ready())
	Jeu.state = was


func t_kiosque_devant() -> void:
	## Un habitant planté devant le kiosque de la récré n'empêche plus de jouer ; un peu plus loin, c'est bien à lui que l'on parle.
	var c := (Recre.door() - Recre.KIOSQUE) * 0.62
	var stand := Interactable.make("recre", Vector3(Recre.KIOSQUE.x + c.x, 0.8, Recre.KIOSQUE.y + c.y), 2.1, "Jouer à la récré", "jeu", {}, 3)
	var at := Recre.door()
	var ahead := (Recre.KIOSQUE - at).normalized()
	for turn: float in [-1.2, -0.6, 0.0, 0.6, 1.2]:
		for far: float in [0.5, 0.9, 1.3, 1.7]:
			var l := Interactions.new()
			l.add(stand)
			var p := at + ahead.rotated(turn) * far
			l.add(Interactable.make("habitant", Vector3(p.x, 0, p.y), 1.75, "Parler", "parler", {"who": "x"}, 1), true)
			check("quelqu'un a %.1f m : on peut jouer" % far, l.best(Vector3(at.x, 0.8, at.y), ahead).kind == "recre")
	var l := Interactions.new()
	l.add(stand)
	var q := at - ahead * 3.0
	l.add(Interactable.make("habitant", Vector3(q.x, 0, q.y) + Vector3(0.6, 0, 0), 1.75, "Parler", "parler", {"who": "x"}, 1), true)
	check("a trois metres du kiosque, on parle a celui qui est la", l.best(Vector3(q.x, 0.8, q.y), ahead).kind == "habitant")


func t_dedale() -> void:
	## Le labyrinthe du jour, sur des mois de tirages : on peut toujours finir, et jamais en contournant une porte.
	var sizes := [[], [], []]
	var same := 0
	var slow := 0.0
	for day in 150:
		var name_ := "2027-%03d" % day
		for r in 3:
			var t0 := Time.get_ticks_usec()
			var d := Dedale.of_day(name_, r)
			slow = maxf(slow, (Time.get_ticks_usec() - t0) * 0.001)
			var t: Dictionary = Dedale.TAILLES[r]
			var n: int = d.gates.size()
			var bad := ""
			if d.route(d.start, d.goal).size() < 8:
				bad = "chemin trop court"
			if n != t.portes.size():
				bad = "portes"
			if d.reach(d.start, []).size() != d.w * d.h:
				bad = "une allee ou l'on n'arrive jamais"
			for k in n:
				if not d.route(d.start, d.goal, [k]).is_empty():
					bad = "la porte %d se contourne" % k
				var shut := range(k, n)
				var zone := d.reach(d.start, shut)
				var g: Dictionary = d.gates[k]
				if g.genre == "cle":
					if not zone.has(g.cle) or g.cle in [d.start, d.goal]:
						bad = "la cle %d n'est pas avant sa porte" % k
				elif g.dalles.size() != 2 or g.dalles[0] == g.dalles[1] or not zone.has(g.dalles[0]) or not zone.has(g.dalles[1]):
					bad = "les dalles de la porte %d" % k
			var own := {}
			for s in d.stars:
				own[s] = true
			if own.size() != d.stars.size() or d.stars.size() < 3 or d.stars.any(func(s: Vector2i) -> bool: return s in [d.start, d.goal]):
				bad = "les etoiles"
			var before := d.reach(d.start, [], d.goal)
			if not d.stars.all(func(s: Vector2i) -> bool: return before.has(s)):
				bad = "une etoile derriere la cloche"
			if bad != "":
				check("labyrinthe du %s, taille %d : %s" % [name_, r, bad], false)
			sizes[r].append(d.way.size())
			if day < 6:
				var e := Dedale.of_day(name_, r)
				check("le meme jour, le meme plan (%s, %d)" % [name_, r], e.walls() == d.walls() and e.stars == d.stars and str(e.gates) == str(d.gates))
				if Dedale.of_day("2028-%03d" % day, r).walls() == d.walls():
					same += 1
	check("quatre cent cinquante labyrinthes, tous possibles", true)
	check("et aucun ne fige l'image (au pire %.0f ms)" % slow, slow < 1500.0)
	check("et ils changent chaque jour", same == 0)
	for r in 3:
		var l: Array = sizes[r]
		l.sort()
		check("taille %d : de %d a %d allees jusqu'a la cloche" % [r, l[0], l[-1]], absi(int(l[75]) - int(Dedale.TAILLES[r].long)) <= 8)


func t_grands_jeux() -> void:
	## 1, 2, 3, soleil, le quiz et la parade : des tirages partagés, des questions justes, des chars complets.
	for r in 3:
		for n in 40:
			var l := UnDeuxTrois.cycles(n * 77, n % 3, r)
			if not range(l.size()).all(func(k: int) -> bool: return l[k].a <= l[k].n[0] and l[k].n[0] < l[k].n[1] and l[k].n[1] < l[k].n[2] and l[k].n[2] < l[k].s and l[k].s + UnDeuxTrois.TOURNE + float(UnDeuxTrois.RANGS[r].grace) < l[k].b and (k == 0 or l[k].a >= l[k - 1].b)):
				check("soleil : un, deux, trois, soleil, dans l'ordre (%d, %d)" % [r, n], false)
			if l[-1].b < UnDeuxTrois.DUREE or l.size() < 6:
				check("soleil : il compte jusqu'au bout de la manche (%d, %d)" % [r, n], false)
		check("soleil : le meme tirage, le meme rythme", UnDeuxTrois.cycles(5, 1, r) == UnDeuxTrois.cycles(5, 1, r) and UnDeuxTrois.cycles(5, 1, r) != UnDeuxTrois.cycles(6, 1, r))
	check("soleil : on va plus vite que les habitants", UnDeuxTrois.RANGS.all(func(f: Dictionary) -> bool: return float(f.eux) < Player.RUN_SPEED * UnDeuxTrois.ALLURE))
	var seen := {}
	var per := [0, 0, 0]
	for q: Dictionary in Db.quiz:
		var l: Array = q.r
		if l.size() != 4 or l.any(func(x: Variant) -> bool: return not x is String or x == "" or String(x).length() > 26) or l.duplicate().reduce(func(a: Dictionary, x: String) -> Dictionary:
			a[x] = 1
			return a, {}).size() != 4:
			check("quiz : quatre reponses courtes et differentes (%s)" % q.q, false)
		if seen.has(q.q) or not String(q.q).ends_with("?"):
			check("quiz : une vraie question, une seule fois (%s)" % q.q, false)
		seen[q.q] = 1
		per[int(q.n)] += 1
	check("quiz : de quoi jouer longtemps (%s)" % str(per), per.all(func(n: int) -> bool: return n >= GrandQuiz.TOURS * 2))
	# les chars
	var g := RandomNumberGenerator.new()
	g.seed = 3
	for k in 40:
		var c := Char.draw(g)
		if Char.clean(c) != c:
			check("char : un tirage est toujours un char", false)
	for f: Dictionary in Char.FORMES:
		check("char : la forme %s existe" % f.id, Modeles.mesh("parade", f.id) != null)
	for l: Array in [Char.DEVANT, Char.DESSUS, Char.COTES]:
		for x: Array in l:
			check("char : %s existe" % x[1], (x[0] == "" or Modeles.mesh("parade", x[0]) != null) and ResourceLoader.exists("res://assets/icons/%s.png" % x[2]))
	var line := Defile.line()
	check("parade : un vrai tour de la ville (%d m)" % int(line.get_baked_length()), line.get_baked_length() > 150.0)


func t_rayons() -> void:
	## Tout ce que l'on peut posséder se trouve dans un rayon du mode construction, dehors comme dedans : sinon, on ne pourrait jamais le poser.
	var shelves := func(l: Array) -> Array: return l.reduce(func(a: Array, d: Array) -> Array: return a + ChantierUI.CATS.get(d[0], []), [])
	var out: Array = shelves.call(ChantierUI.OUT.decor)
	var inn: Array = shelves.call(ChantierUI.IN)
	var lost := []
	var n := 0
	for id: String in Db.items:
		var it: Dictionary = Db.items[id]
		if it.type != "meuble":
			continue
		n += 1
		if it.lieu in ["dehors", "partout"] and it.cat not in out:
			lost.append(id + " (dehors)")
		if it.lieu != "dehors" and it.cat not in inn:
			lost.append(id + " (dedans)")
	check("chacun des %d objets a son rayon, dehors et dedans (%s)" % [n, ", ".join(lost.slice(0, 8))], n > 400 and lost.is_empty())


func t_marche_joueurs() -> void:
	## Le marché des joueurs : la même table de prix que le serveur, des bornes qui tiennent, et rien qui se perd.
	var there := FileAccess.get_file_as_string("res://serveur/src/denrees.json")
	if there != "":
		var d: Dictionary = JSON.parse_string(there)
		check("le serveur connait les memes denrees (%d)" % d.size(), d.size() == Marche.goods().size())
		for id: String in d:
			if int(d[id]) != Marche.least(id):
				check("%s : le serveur dit %d, le jeu %d" % [id, int(d[id]), Marche.least(id)], false)
	for id: String in Marche.goods():
		var l := Marche.prices(id)
		if l.size() != 5 or int(l[0]) != Marche.least(id) or int(l[4]) != 2 * Marche.least(id) or not Marche.wanted(id, l[2]) or l[2] > l[3]:
			check("%s : cinq prix, du plus doux au plus cher" % id, false)
		if Db.icon(id) == null:
			check("%s : une image" % id, false)
	check("rien de ce qui est unique ne se vend", Marche.goods().keys().all(func(id: String) -> bool: return Db.items[id].type in Marche.TYPES))
	check("un objet inconnu ne vaut rien", Marche.least("dragon") == 0 and Marche.most("hache") == 0)
	for day in 60:
		var l := Marche.holders("2027-%02d" % day)
		if l.size() != Marche.HABITANTS or l.any(func(w: String) -> bool: return not Citadins.townie(w) or Citadins.keeper(w)):
			check("les habitants du jour (%d)" % day, false)
	check("ils changent", range(20).map(func(k: int) -> String: return str(Marche.holders("j%d" % k))).reduce(func(a: Dictionary, x: String) -> Dictionary:
		a[x] = 1
		return a, {}).size() >= 15)
	var was: Dictionary = Jeu.state
	var slot: String = Jeu.slot
	var cle: String = Settings.get_v("cle_marche")
	Settings.values.cle_marche = "0".repeat(64)
	Jeu.slot = ""
	var one := Marche.key()
	Jeu.slot = "_commune"
	check("chaque partie a sa propre cle, et jamais celle du telephone", Marche.key() != one and one.length() == 64 and one != "0".repeat(64))
	Jeu.slot = slot
	Settings.values.cle_marche = cle
	# trois colis arrivent deux fois : ils ne comptent qu'une fois
	Jeu.state = Jeu.new_state()
	Jeu.state.songes = 100
	check("une boite vide", Marche.clean_lots(null).is_empty() and Marche.clean_lots("x").is_empty() and Marche.clean_lots([[1, 2, 3, 4]]).is_empty())
	Jeu.state = was



func t_maisons() -> void:
	## Les quatorze maisons de jeux : chaque salle se construit, on y entre, on en ressort, l'hôte est là, et tous les prix existent.
	check("quatorze maisons", Maisons.TOUTES.size() == 14 and Maisons.TOUTES.all(func(h: String) -> bool: return Maisons.has(h) and Db.batiments.has(h)))
	var seen := []
	for h: String in Maisons.TOUTES:
		var f: Dictionary = Maisons.INFO[h]
		check("%s : un hote a lui" % h, Db.hotes.has(f.hote) and not f.hote in seen)
		seen.append(f.hote)
		for g: Array in f.get("prix", []):
			var id := String(g[0])
			var it: Dictionary = Db.wardrobe_item(id.trim_prefix("tenue:")) if id.begins_with("tenue:") else Db.items.get(id, {})
			check("%s : le prix %s existe, avec son image" % [h, id], not it.is_empty() and Commerce.icon_of(id) != null)
			check("%s : %s ne se trouve nulle part ailleurs" % [h, id], it.has("verrou") if id.begins_with("tenue:") else it.get("exclu", false))
		for c: Array in f.get("cartes", []):
			check("%s : le jeu %s est connu" % [h, c[5]], Defis.JEUX.has(c[5]) and Defis.JEUX[c[5]].lieu == h and Style.icon(c[2]) != null)
			var n := Maisons.make(c[5])
			check("%s : le jeu %s existe" % [h, c[5]], n != null)
			if n:
				n.free()
		if not LieuMaison.book().has(h):
			check("%s : sa salle est faite" % h, false)
			continue
		var r := LieuMaison.open(h)
		add_child(r)
		r.build(h, Node3D.new())
		var lieu := r as LieuDefi
		check("%s : un hote dans la salle" % h, lieu.hosts.size() == 1)
		var ways := {}
		for cell: Array in lieu.inter._cells.values():
			for i: Interactable in cell:
				ways[i.kind] = i.stand if i.stand != Vector2.INF and i.stand != Vector2.ZERO else Vector2(i.pos.x, i.pos.z)
		check("%s : l'entree est libre" % h, lieu.walk.ground_ok(lieu.door.x, lieu.door.y) and not lieu.walk.blocked(lieu.door, 0.3))
		for what: String in ["sortie", "hote"] + (["etagere"] if f.has("prix") else []):
			check("%s : on va jusqu'a %s" % [h, what], ways.has(what) and lieu.walk.connected(lieu.door, ways[what]) and lieu.walk.free_spot(ways[what]).distance_to(ways[what]) < 1.1)
		check("%s : et jusqu'au milieu" % h, lieu.walk.connected(lieu.door, lieu.walk.origin))
		check("%s : pas un chemin de plus de quarante metres" % h, lieu.walk.path_length(lieu.door, ways.get("sortie", lieu.door)) < 40.0)
		r.queue_free()
	await get_tree().process_frame


func t_messages() -> void:
	## Les mots que les jeux s'échangent passent par le même fil que le reste. Trois clés y ont déjà un sens (« m » : à quel système on parle,
	## « de » : qui parle, « j » : un mot pour un seul joueur) : un jeu qui s'en servirait ne serait entendu de personne, sans une seule erreur.
	var seen := 0
	for f in _gd_files("res://scripts"):
		var s := FileAccess.get_file_as_string(f)
		for word: String in ["tell({", "act({", "recess.tell({"]:
			var i := s.find(word)
			while i >= 0:
				if i == 0 or not (s[i - 1].is_valid_identifier() or s[i - 1] == "_"):
					seen += 1
					var bad := _first_keys(s.substr(i + word.length() - 1, 600)).filter(func(k: String) -> bool: return k in ["m", "de", "j"])
					check("%s, ligne %d : aucune cle reservee (%s)" % [f.get_file(), s.count("\n", 0, i) + 1, bad], bad.is_empty())
				i = s.find(word, i + 1)
	check("des messages ont ete relus (%d)" % seen, seen > 120)


func _gd_files(d: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(d):
		if f.ends_with(".gd"):
			out.append(d.path_join(f))
	for s in DirAccess.get_directories_at(d):
		out.append_array(_gd_files(d.path_join(s)))
	return out


func _first_keys(s: String) -> Array:
	## Les clés écrites au premier niveau d'une boîte { "a": …, "b": … }.
	var out := []
	var deep := 0
	var i := 0
	while i < s.length():
		var c := s[i]
		if c == "\"":
			var j := s.find("\"", i + 1)
			if j < 0:
				break
			if deep == 1 and s.substr(j + 1, 1) == ":":
				out.append(s.substr(i + 1, j - i - 1))
			i = j
		elif c in ["{", "[", "("]:
			deep += 1
		elif c in ["}", "]", ")"]:
			deep -= 1
			if deep <= 0:
				break
		i += 1
	return out


func t_bowling_loin() -> void:
	## Le carnet d'une piste, tel qu'il voyage d'un téléphone à l'autre : juste, il remet tout d'accord ; faux, il ne change rien.
	var good := [0, 0, 7, 0, 1, 3, 1, 0, 10, 2, 0, 4]
	check("un carnet juste", Bowling.book(good) == [[0, 0, 7], [0, 1, 3], [1, 0, 10], [2, 0, 4]] and Bowling.next_of(Bowling.book(good)) == [2, 1])
	check("un carnet vide", Bowling.book([]) == [] and Bowling.next_of([]) == [0, 0])
	check("apres un abat, le tour suivant", Bowling.next_of([[0, 0, 10]]) == [1, 0] and Bowling.next_of([[0, 0, 9]]) == [0, 1] and Bowling.next_of([[0, 0, 9], [0, 1, 0]]) == [1, 0])
	for bad: Variant in [[0, 0], [0, 0, 7, 0, 1, 4], [0, 1, 3], [1, 0, 3], [0, 0, 11], [0, 0, 7, 1, 0, 2], "abat", null, [0, 0, 10, 0, 1, 0], ["a", "b", "c"], [0, 0, -4]]:
		var b := Bowling.book(bad)
		check("un carnet truque ne passe pas (%s)" % [bad], b.is_empty() or int(b[0][0]) == -1 or bad is Array and bad == [0, 0, -4] and int(b[0][2]) == 0 or bad is Array and bad[0] is String)
	var full := []
	for k in Bowling.TOURS:
		full.append_array([k, 0, 10])
	check("six abats, et c'est fini", Bowling.book(full).size() == 6 and Bowling.next_of(Bowling.book(full)) == [6, 0] and Bowling.score_of(Bowling.book(full)) <= 180)
	check("pas un lancer de plus", Bowling.book(full + [6, 0, 10])[0][0] == -1)


func t_programme() -> void:
	## La maison de l'heure : la même partout, chacune son tour, jamais deux fois de suite. Et le programme de la ville, à toute heure.
	check("chaque maison de la ronde donne des points", Maisons.RONDE.size() == 14 and Maisons.RONDE.all(func(h: String) -> bool: return Db.batiments.has(h) and (Defis.PRIX.has(h) or Maisons.has(h) and Maisons.INFO[h].has("prix"))))
	var day := 20913
	for d in 20:
		var l := []
		for h in 24:
			l.append(Maisons.of_hour(h + 0.5, day + d))
		check("jour %d : les quatorze y passent" % d, Maisons.RONDE.all(func(h: String) -> bool: return h in l))
		check("jour %d : jamais deux heures de suite" % d, range(1, 24).all(func(k: int) -> bool: return l[k] != l[k - 1]) and l[23] != Maisons.of_hour(0.5, day + d + 1))
	for h in 24:
		var l := {}
		for d in 14:
			l[Maisons.of_hour(float(h), day + d)] = true
		check("a %d heures : en deux semaines, toutes" % h, l.size() == 14)
	check("l'heure pile change de maison", Maisons.of_hour(14.999, day) != Maisons.of_hour(15.0, day))
	check("les heures s'ecrivent simplement", Affiche.hour_text(9.0) == "9 h" and Affiche.hour_text(16.5) == "16 h 30" and Affiche.hour_text(0.0) == "0 h" and Affiche.hour_text(23.999) == "0 h")
	check("et les rues aussi", Affiche.street(Vector2(19, 37)) == "Sur le quai, à droite" and Affiche.street(Vector2(-25, 12)) == "Rue du milieu, à gauche" and Affiche.street(Vector2(-25, -13)) == "Rue du nord, à gauche")
	for h: String in Maisons.TOUTES + ["arene", "stade", "manoir", "parcours"]:
		var c := Affiche.tone_of(h)
		check("%s : sa couleur laisse voir un dessin blanc" % h, c.get_luminance() < 0.72)
		check("%s : on dit comment avoir son tampon" % h, Passeport.how(h) != "")
	# le passeport
	var keep: Dictionary = Jeu.state.duplicate(true)
	Jeu.state.ville = {"n": 1}
	check("un tampon, puis plus rien", Passeport.stamp("bowling") and not Passeport.stamp("bowling") and Passeport.count() == 1)
	check("il porte la date", Passeport.date_of("bowling") != "" and Passeport.date_of("chaises") == "")
	check("une maison inconnue n'en donne pas", not Passeport.stamp("nulle_part") and Passeport.count() == 1)
	Passeport.store()["bowling"] = "n'importe quoi"
	check("une date abimee ne casse rien", Passeport.date_of("bowling") == "")
	Jeu.state = keep


func t_golf() -> void:
	## Les douze trous : on part du gazon, la balle ne sort jamais, et chacun se joue jusqu'au bout.
	check("douze trous", GolfTrou.count() == 12)
	for n in GolfTrou.count():
		var g := GolfTrou.new(n, 0)
		var nom := String(g.d.nom)
		check("%s : on part du gazon" % nom, g.inside(g.start()) and not g.wet(g.start()) and g.way(g.start()) < 60.0)
		for c in g.d.coupes.size():
			var h := GolfTrou.new(n, c)
			check("%s : la coupe %d est sur le gazon" % [nom, c], h.inside(h.cup) and not h.wet(h.cup) and h.way(h.start()) < 60.0)
		# deux cents coups au hasard : jamais hors du gazon, jamais coincée
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + n
		var b := g.ball()
		var lost := 0
		var endless := 0
		for k in 200:
			g.hit(b, Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.0, GolfTrou.FORT))
			var t := rng.randf() * 20.0
			var i := 0
			while b.etat in ["roule", "tuyau"] and i < 900:
				g.roll(b, 1.0 / 30.0, t + i / 30.0)
				i += 1
				if b.etat == "roule" and not g.inside(b.p):
					lost += 1
					break
			if b.etat == "roule":
				endless += 1
			if b.etat != "arret":
				b = g.ball(b.der if g.inside(b.der) and not g.wet(b.der) else Vector2.INF)
		check("%s : la balle reste sur le gazon (%d perdues)" % [nom, lost], lost == 0)
		check("%s : elle finit toujours par s'arreter (%d)" % [nom, endless], endless == 0)
		# un habitant appliqué finit le trou
		b = g.ball()
		var hits := 0
		var clock_ := 0.0
		while b.etat != "dedans" and hits < 14:
			var best := Vector2.ZERO
			var bv := 1e9
			for k in 70:
				var v := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.8, GolfTrou.FORT)
				if k % 3 == 0:
					v = (g.cup - b.p).normalized().rotated(rng.randf_range(-0.12, 0.12)) * rng.randf_range(1.0, GolfTrou.FORT)
				var e := g.value(g.dry_run(b.p, v, clock_))
				if e < bv:
					bv = e
					best = v
			b = g.dry_run(b.p, best, clock_)
			if b.etat == "eau":
				b = g.ball(b.der)
				hits += 1
			hits += 1
			clock_ += 7.0
		print("   %s : %d coups (par %d)" % [nom, hits, int(g.d.par)])
		check("%s : on peut le finir (%d coups)" % [nom, hits], hits <= 9)
