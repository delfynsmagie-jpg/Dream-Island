class_name Affiche
extends Systeme
## Le panneau des événements : tout ce qui se passe sur l'île et ailleurs, avec l'heure et l'endroit. Le panneau et le portail du
## circuit s'installent d'eux-mêmes sur chaque île, la première fois ; le joueur les met ensuite où il veut.

## objet, bâtiment près duquel il se plaît
const POSES := [["panneau_fetes", ["mairie", "maison"]], ["portail_rollers", ["loisirs", "salle_fetes", "mairie", "maison"]]]
## à Belle-Étoile, un panneau attend au bout du quai : on passe devant en descendant du paquebot
const EN_VILLE := Vector2(3.5, 38.0)
## les lettres qui annoncent ce qui vient de s'ouvrir : [clé, qui écrit, titre, texte]. La récré d'abord : c'est elle que l'on ne trouvait pas
const LETTRES := [
	["recre", "pepin", "On joue à cache-cache ?", "{nom},\n\nJ'enquête sur une affaire sérieuse : qui se cache le mieux, à Belle-Étoile ? Pour le savoir, on a ouvert la récré.\n\nC'est le kiosque à la grande casquette, sur la place, à gauche de la fontaine quand on arrive du bateau. On y joue à cache-cache, à la bataille des couleurs et aux fanions.\n\nTout seul, on joue avec toi. Avec tes amis, c'est encore mieux : vous venez en ville, l'un ouvre la partie, les autres touchent « Rejoindre ».\n\nJe me cache déjà.\n\nPépin"],
	["grands_jeux", "pepin", "Toute la ville joue", "{nom},\n\nUn soleil géant surveille l'avenue. Quand il dort, on avance. Quand il ouvre les yeux, on ne bouge plus. J'ai éternué. J'ai tout recommencé.\n\nAu kiosque de la récré, il y a aussi un grand quiz, un concours de pêche, et une parade avec de vrais chars.\n\nChaque jeu a son heure, et à son heure, tout compte double. Le panneau au bout du quai les donne toutes.\n\nPépin"],
	["marche_joueurs", "cumin", "Il me faut des légumes", "{nom},\n\nJ'ai douze tables, et plus une seule carotte.\n\nRue de l'ouest, à Belle-Étoile, il y a maintenant des étals. Tu as le tien. Tu y poses ce que tu as récolté, tu choisis le prix, et tu rentres chez toi. On te l'achète même quand tu dors.\n\nPersonne ne peut demander une fortune : les prix ont une limite. J'ai essayé. Elle tient bon.\n\nCumin"],
	["labyrinthe", "eglantine", "Mon cousin a trop de haies", "{nom},\n\nMon cousin Romarin a planté un labyrinthe, au nord de Belle-Étoile, derrière une arche toute fleurie. Chaque nuit, il le replante autrement. Je ne sais pas quand il dort.\n\nAu milieu, il y a une cloche. Certaines portes ne s'ouvrent qu'à deux : si tu viens sans ami, quelqu'un t'accompagne.\n\nPrends un goûter, on ne sait jamais.\n\nÉglantine"],
	["bateau", "neree", "Un bateau cherche son capitaine", "{nom},\n\nIl est arrivé avec la marée : un petit bateau, tout rond, tout propre. Je l'ai amarré au bout de mon ponton.\n\nAvec lui, on fait le tour de l'île, on pêche au large, et on trouve des îlots qui ne sont sur aucune carte.\n\nViens le voir, je te ferai un prix. Enfin, un prix.\n\nNérée"],
	["scene", "ondine", "Il manque quelqu'un sur scène", "{nom},\n\nLa Scène des Étoiles cherche des musiciens. Batterie, basse, guitare, clavier ou flûte : tu choisis, et on joue ensemble, devant toute la ville.\n\nC'est au pied de la grande tour, derrière la fontaine. Tes amis peuvent prendre les autres instruments.\n\nPas besoin de savoir jouer. Moi, j'ai commencé par la casserole.\n\nOndine"],
	["metiers", "cumin", "On embauche !", "{nom},\n\nJ'ai douze tables, une louche et deux bras. Viens servir à La Casserole d'Étoiles : tu gagnes des piécettes, et les pourboires sont pour toi.\n\nÉglantine cherche aussi quelqu'un pour ses bouquets, et Nougat prête son vélo pour la tournée du courrier.\n\nOn apprend sur place. Le tablier est fourni.\n\nCumin"],
	["marche", "grisou", "Demain, ou après-demain, je sors", "{nom},\n\nLe mercredi, le samedi et le dimanche, de 8 h à midi, c'est jour de marché. Tous les marchands de l'île sortent leur étal devant leur boutique.\n\nOn y vend comme dedans, mais au soleil. Et on se plaint du voisin, qui a mis sa table trop près.\n\nLe soir, quand c'est fermé, c'est fermé : on rentre dormir à la Maison des marchands. Repasse le lendemain, on aura les idées claires.\n\nGrisou"],
	["enigmes", "neree", "Une drôle de fumée", "{nom},\n\nAu sud, il y a un îlot avec une seule maison. Sa cheminée fume des points d'interrogation. J'ai mis mes lunettes : c'est bien ça.\n\nCelui qui y vit s'appelle Maître Rébus. Il a un coffre énorme, trois serrures, et trois épreuves. Dont une course de bateaux. Je ne dis pas qui l'a perdue.\n\nVas-y avec ton petit bateau.\n\nNérée"],
	["bateau", "boreal", "Sous ton bateau, il y a quelque chose", "{nom},\n\nHier, j'ai laissé tomber mon dé à coudre du bout du ponton. Il a mis très, très longtemps à arriver.\n\nIl y a un fond, donc. Et un vrai : du corail, des algues hautes comme des maisons, des bêtes qui s'éclairent toutes seules. Nérée parle même d'un temple, mais Nérée parle beaucoup.\n\nVa au large, saute de ton bateau, et plonge. J'ai cousu un casque et trois bouteilles d'air pour ceux qui veulent rester plus longtemps.\n\nSi tu vois mon dé, garde-le.\n\nBoréal", "abysses"],
	["defis", "pistache", "Trois maisons, trois façons d'avoir peur", "{nom},\n\nTrois maisons vides ont ouvert, à Belle-Étoile. À l'arène, on se bat avec des gants en mousse. Au manoir, il y a des ombres, et un baron. Et dans la troisième, on saute partout.\n\nLes points de l'arène et du manoir s'échangent sur place. Le parcours paie en piécettes.\n\nMoi, je reste au Palais des Jeux. J'ai le vertige, et peur du noir.\n\nPistache"],
	["aeroport", "aubin", "Un aéroport, rien que ça", "{nom},\n\nUn pilote a laissé des plans sur mon bureau. Une piste, une tour, un hall. Et le tout flotte.\n\nSi tu veux le construire, viens à la mairie, dans « Projets ». Tu choisis où le poser, sur l'eau, contre le rivage.\n\nOn pourra jouer dans les airs. Et même, un jour, avoir son avion. J'ai vu le prix. Je me suis assis.\n\nAubin"],
	["quai_cargo", "aubin", "Un géant voudrait se garer", "{nom},\n\nUn énorme bateau de marchandises passe au large tous les matins. Son capitaine m'a crié qu'il s'arrêterait bien, s'il y avait un quai à sa taille.\n\nIl vend de tout, à moitié prix, de 8 h à 10 h. Ensuite, il repart, et il ne discute pas.\n\nLes plans du quai sont à la mairie, dans « Projets ».\n\nAubin"],
]

var _stand: Node3D
var _read: Interactable
var _post := 4.0


func load_world() -> void:
	if not Jeu.in_town():
		return
	_stand = Node3D.new()
	_stand.name = "PanneauDesJeux"
	main.world.add_child(_stand)
	_stand.position = main.world.ground_pos(EN_VILLE.x, EN_VILLE.y)
	_stand.add_child(Modeles.show("panneau_fetes"))
	var b: Array = Db.items.panneau_fetes.boite
	main.walk.add_box(EN_VILLE.x, EN_VILLE.y, float(b[0]), float(b[1]), 0.0)
	_read = main.inter.add(Interactable.make("evenements", _stand.position + Vector3(0, 0.9, 0.35), 2.0, "Les jeux de la ville", "jeu", {}, 2))


func clear() -> void:
	if _read:
		main.inter.remove(_read)
	_read = null
	if is_instance_valid(_stand):
		_stand.queue_free()
	_stand = null


func tick(delta: float) -> void:
	_post -= delta
	if _post <= 0.0:
		_post = 6.0
		if not Jeu.dream() and not Jeu.guest() and not Jeu.loose() and not main.inside:
			announce()


static func announce() -> String:
	## Une nouveauté vient de s'ouvrir : quelqu'un l'écrit. Une lettre par demi-heure au plus, et rien si l'on connaît déjà.
	if int(Jeu.state.get("annonce", -9)) == Clock.tour:
		return ""
	for l: Array in LETTRES:
		var what: String = l[4] if l.size() > 4 else l[0]      # deux lettres peuvent attendre le même niveau
		if Jeu.flag("lettre_" + what) or not Jeu.open(l[0]) or what == "abysses" and not Navigation.owned():
			continue
		Jeu.set_flag("lettre_" + what)
		if _knows(what):
			continue
		Jeu.state["annonce"] = Clock.tour
		Courrier.deliver(l[1], l[2], Courrier.fill(l[3]))
		return what
	return ""


static func _knows(what: String) -> bool:
	match what:
		"recre":
			return Recre.total() > 0
		"grands_jeux":
			return ["soleil", "quiz", "peche", "parade"].any(func(k: String) -> bool: return int(Jeu.state.stats.get("recre_" + k, 0)) > 0)
		"marche_joueurs":
			return int(Jeu.state.stats.get("lots_bazar", 0)) > 0
		"labyrinthe":
			return int(Jeu.state.stats.get("labyrinthes", 0)) > 0
		"bateau":
			return Navigation.owned()
		"scene":
			return Groupe.total() > 0
		"metiers":
			return Metiers.total() > 0
		"marche":
			return int(Jeu.state.stats.get("etals", 0)) > 0
		"enigmes":
			return int(Jeu.state.stats.get("ilot_enigmes", 0)) > 0
		"abysses":
			return int(Jeu.state.stats.get("abysses", 0)) > 0
		"defis":
			return ["parcours", "combats", "manoirs"].any(func(k: String) -> bool: return int(Jeu.state.stats.get(k, 0)) > 0)
		"aeroport", "quai_cargo":
			return Jeu.home.batiments.values().any(func(o: Dictionary) -> bool: return o.b == what)
	return false


func world_ready() -> void:
	if Jeu.own() and not Jeu.creative():
		for p: Array in POSES:
			_plant(p[0], p[1])


func act(i: Interactable) -> bool:
	if i.kind != "evenements":
		return false
	open()
	return true


func open(which := "") -> void:
	Jeu.stat("panneau")
	var p := AffichePanel.new(main, which)
	p.show_place.connect(func(at: Vector2, name_: String, icon: String) -> void: main._open_map([name_, at, icon]))
	main._open_panel(p)


# --- la première installation -----------------------------------------------------------------------------------------------------

static func spot_of(item: String) -> Vector2:
	## Où il se trouve sur l'île, INF s'il n'y est pas.
	for o: Dictionary in Jeu.home.get("poses", {}).values():
		if o.i == item:
			return Vector2(o.x, o.z)
	return Vector2.INF


func _plant(item: String, near: Array) -> bool:
	if spot_of(item) != Vector2.INF:
		return false
	var from := Main.START
	for b: String in near:
		var d := main.batiments.threshold(b)
		if d != Vector2.INF:
			from = d
			break
	var at := _free(item, from)
	if at == Vector2.INF:
		return false                     # une île pleine à craquer : on réessaiera à la prochaine visite
	var id := Monde.poser(Jeu.monde.poses, Jeu.monde, item, snappedf(at.x, 0.01), snappedf(at.y, 0.01), 0.0)
	Jeu.monde.poses[id]["fixe"] = 1
	main.outside.put(id)
	return true


func _free(item: String, from: Vector2) -> Vector2:
	## La place libre la plus proche : dans l'herbe, à plat, sans rien cacher ni barrer, et où l'on arrive à pied.
	var D := main.world.data
	var wide := float(Db.items[item].taille[0]) * 0.5
	for strict: bool in [true, false]:
		var r := 3.2
		while r < 34.0:
			for k in 18:
				var p := from + Vector2.from_angle(PI * 0.5 + k * TAU / 18.0) * r
				if D.zone(p.x, p.y) != IslandData.Zone.HERBE or D.slope(p.x, p.y) > 0.22 or absf(D.height(p.x, p.y) - D.height(p.x, p.y + 1.6)) > 0.25:
					continue
				if main.outside.check(item, p.x, p.y, 0.0) != "" or main.batiments.covers(p.x, p.y, wide + 0.8):
					continue
				var front := p + Vector2(0, 1.5)
				if main.walk.blocked(front, 0.35):
					continue
				if strict and not _airy(p, wide):
					continue
				if main.walk.find_path(from, front).is_empty():
					continue
				return p
			r += 1.3
	return Vector2.INF


func _airy(p: Vector2, wide: float) -> bool:
	## Rien de haut juste devant, rien de collé sur les côtés, et pas au beau milieu d'une rue.
	for o: Dictionary in Jeu.monde.poses.values():
		if Vector2(o.x, o.z).distance_to(p) < wide + 1.0:
			return false
	for o: Dictionary in Jeu.monde.arbres.values():
		var d := Vector2(o.x, o.z) - p
		if d.length() < wide + 1.2 or absf(d.x) < wide + 0.8 and d.y > 0.0 and d.y < 6.0:
			return false
	for x: float in [-wide - 0.4, 0.0, wide + 0.4]:
		if main.world.data.zone(p.x + x, p.y) != IslandData.Zone.HERBE:
			return false
	return true


# --- ce qui est affiché ---------------------------------------------------------------------------------------------------------------

static func wait_text(hours: float) -> String:
	## Une attente, en vraies heures et en vraies minutes : « 25 minutes », « 3 h 10 ».
	return Clock.lasts(maxi(1, ceili(hours * 60.0)))


static func moment(h: Array, now: float) -> Array:
	## [ouvert ?, heures avant que cela change]
	var a := float(h[0])
	var b := float(h[1])
	var open_ := (now >= a and now < b) if a <= b else (now >= a or now < b)
	return [open_, fposmod((b if open_ else a) - now, 24.0)]


static func _say(h: Array, now: float) -> Array:
	## [ce qu'on écrit, en cours ?, heures avant]
	var m := moment(h, now)
	return ["En ce moment, encore %s" % wait_text(m[1]) if m[0] else "Dans %s" % wait_text(m[1]), m[0], 0.0 if m[0] else m[1]]


func here() -> Array:
	## À Belle-Étoile : à quoi l'on joue, et où c'est. Mêmes lignes que « list ».
	var out := []
	var R := main.batiments
	var add := func(id: String, nom: String, icon: String, col: Color, where: String, key: String, at: Vector2, desc: String, lines: Array) -> void:
		var ok: bool = key == "" or Jeu.open(key) or Jeu.loose()
		out.append({"id": id, "nom": nom, "tex": Style.icon(icon), "couleur": col, "heures": where, "s": ["Quand tu veux" if ok else "Au niveau %d" % int(Db.cles[key]), ok, 0.0], "desc": desc, "lignes": lines, "lieu": at, "repere": icon})
	var stars := [Style.icon("etoile"), "%d étoile%s de récré sur %d" % [Recre.total(), "s" if Recre.total() > 1 else "", Recre.most()]]
	var kiosk := "Au kiosque, sur la grande place"
	var many := [Style.icon("amis"), "Jusqu'à douze joueurs, et des habitants pour compléter"]
	# les jeux qui ont leur heure : on la dit, et l'on dit quand c'est maintenant
	var big := func(g: String, col: Color, desc: String) -> void:
		var h: Array = Recre.HEURES[g]
		add.call(g, Recre.JEUX[g].nom, Recre.JEUX[g].icone, col, "Au kiosque. Compte double %s" % hours_of(g), "recre", Recre.KIOSQUE, desc, [many, [Style.icon("chrono"), "Tout compte double %s" % hours_of(g)], stars])
		if Recre.open_to_me() and Recre.rush(g):
			out[-1].s = ["C'est l'heure : double pendant %s" % wait_text(float(h[1]) - Clock.hour), true, 0.0]
	add.call("cherche", "Cache-cache", "oeil", Color("#6cc9a8"), kiosk, "recre", Recre.KIOSQUE, "Tu cherches les habitants cachés dans le parc, ou c'est toi qui te caches et l'un d'eux te cherche.", [[Style.icon("amis"), "Tout seul ou avec tes amis"], stars])
	add.call("couleurs", "La bataille des couleurs", "pinceau", Color("#ff8d78"), kiosk, "recre", Recre.KIOSQUE, "Deux équipes, une place à peindre avec les pieds. La couleur qui couvre le plus gagne.", [[Style.icon("amis"), "Avec tes amis, ou contre eux"], stars])
	add.call("fanions", "Les fanions", "drapeau", Color("#8f7be0"), kiosk, "recre", Recre.KIOSQUE, "Va prendre le fanion d'en face et rapporte-le dans ton camp, sans te faire toucher.", [[Style.icon("amis"), "Avec tes amis, ou contre eux"], stars])
	big.call("soleil", Color("#f2b134"), "Un soleil géant surveille l'avenue. Avance quand il dort. Quand il ouvre les yeux, ne bouge plus.")
	big.call("quiz", Color("#8f7be0"), "Une question, quatre dalles : cours sur la bonne réponse. Trois erreurs, et l'on regarde la fin.")
	big.call("peche", Color("#4fa8d8"), "Cinq minutes au bout du quai, et la balance ne garde que ta plus grosse prise.")
	big.call("parade", Color("#f0705e"), "Décore ton char, fais le tour de la ville, et réponds au public : klaxon, confettis ou grand salut.")
	var maze := Defis.mine().labyrinthe as Dictionary
	add.call("labyrinthe", "Le labyrinthe du jour", "labyrinthe", Color("#63b98d"), "Derrière l'arche de verdure, au nord", "labyrinthe", Defis.ARCHE, "Des haies qui changent chaque matin, des portes à ouvrir à deux, et une cloche au milieu.",
		[[Style.icon("amis"), "Seul avec un habitant, ou à quatre au plus"], [Style.icon("songe"), "Un beau supplément la première fois de la journée", true, Besoins.OR]] + ([[Style.icon("labyrinthe"), "%d labyrinthe%s terminé%s" % [int(maze.finis), "s" if int(maze.finis) > 1 else "", "s" if int(maze.finis) > 1 else ""]]] if int(maze.finis) > 0 else []))
	var shelf := main.bazaar.my_lots().size()
	add.call("marche_joueurs", "Le marché des joueurs", "etal", Color("#f0955a"), "Rue de l'ouest", "marche_joueurs", Marche.PLACES[0][0], "Pose tes récoltes et tes plats sur ton étal : les autres joueurs te les achètent, même quand tu n'es pas là. Les prix ont une limite, pour que personne ne se fasse avoir.",
		[[Style.icon("etal"), ("%d lot%s sur ton étal" % [shelf, "s" if shelf > 1 else ""]) if shelf > 0 else "Ton étal est vide"]])
	var x := _stage()
	x.merge({"heures": "Sur la Scène des Étoiles", "lieu": Groupe.FRONT, "repere": "guitare"}, true)
	out.append(x)
	add.call("palais", "Le Palais des Jeux", "jeu", Color("#e0679a"), "Chez Pistache, au bout de la rue", "", R.threshold("palais_jeux"), "Quatre petits jeux, toujours gratuits : Coucou chapeau, la mélodie d'Octave, la pluie d'étoiles et les paires de l'île.", [[Style.icon("etoile"), "Des étoiles d'or à échanger contre des lots"]])
	var pay := [Style.icon("songe"), "Jusqu'à %d piécettes, plus les pourboires" % Metiers.PAIE[2], true, Besoins.OR]
	add.call("service", "Servir au restaurant", "manger", Color("#f0955a"), "À La Casserole d'Étoiles", "metiers", R.threshold("casserole"), "Regarde ce que veut chaque client, et apporte le bon plat avant qu'il ne s'impatiente.", [pay])
	add.call("bouquets", "Composer des bouquets", "fleur", Color("#e58aa8"), "À La Verrière, chez Églantine", "metiers", R.threshold("verriere"), "Regarde le bouquet demandé, et fais le même, fleur par fleur.", [[Style.icon("songe"), "Jusqu'à %d piécettes" % Metiers.PAIE[2], true, Besoins.OR]])
	add.call("tournee", "La tournée du courrier", "lettre", Color("#6cb6e8"), "Au chariot, près du quai", "metiers", Metiers.CHARIOT, "Quatre colis à livrer à vélo avant la fin du temps. Suis la flèche.", [[Style.icon("songe"), "Jusqu'à %d piécettes" % Metiers.PAIE[2], true, Besoins.OR]])
	var mine := Defis.mine()
	add.call("arene", "L'Arène Boum", "gant", Color("#f0705e"), "La maison au gros casque rouge", "defis", R.threshold("arene"), "Des gants en mousse, un ring, et une cloche. À un contre un ou à deux contre deux, contre des habitants ou avec tes amis.", [[Style.icon("amis"), "Tout seul ou avec tes amis"], [Style.icon("etoile"), "%d point%s d'arène à échanger sur place" % [int(mine.arene.pts), "s" if int(mine.arene.pts) > 1 else ""]]])
	add.call("stade", "Le Stade", "foot", Color("#63b98d"), "La maison au ballon géant, dans la troisième rue", "defis", R.threshold("stade"), "Trois contre trois, avec un ballon plus grand que toi. Des habitants complètent les équipes.", [[Style.icon("amis"), "Tout seul ou jusqu'à six amis"], [Style.icon("etoile"), "%d point%s du stade à échanger sur place" % [int(mine.stade.pts), "s" if int(mine.stade.pts) > 1 else ""]]])
	var giant := {"id": "colosse", "nom": "Le Colosse du dimanche", "tex": Style.icon("couronne"), "couleur": Color("#d9453f"), "heures": "Tous les dimanches, au Stade", "desc": "Un géant de quatre mètres prend le terrain. À cinq, on lui tire des ballons géants dessus jusqu'à ce qu'il s'écroule.", "lieu": R.threshold("stade"), "repere": "couronne", "lignes": [[Style.icon("amis"), "Cinq joueurs : tes amis, et des habitants"], [Style.icon("cadeau"), "Une surprise à la première victoire"]]}
	giant["s"] = Colosse.when()
	out.append(giant)
	add.call("manoir", "Le Manoir des Ombres", "fantome", Color("#8f7be0"), "La haute maison au chapeau de sorcier", "defis", R.threshold("manoir"), "Un couloir, des ombres à faire éclater, et tout au bout, le baron. Seul, à deux ou à trois : plus on est, plus c'est difficile.", [[Style.icon("amis"), "Seul, ou à deux ou trois"], [Style.icon("etoile"), "%d point%s du manoir à échanger sur place" % [int(mine.manoir.pts), "s" if int(mine.manoir.pts) > 1 else ""]]])
	add.call("parcours", "Le Grand Parcours", "sauter", Color("#6cc9ad"), "La maison à la casquette à hélice", "defis", R.threshold("parcours"), "Une maison entière est devenue une course d'obstacles. Tomber ne coûte rien : on repart du dernier drapeau.", [[Style.icon("songe"), "Des piécettes à chaque arrivée", true, Besoins.OR]])
	x = _town(Clock.hour)
	x.merge({"heures": "Devant la tour, de 20 h à 1 h", "lieu": Plaisirs.FLOOR_, "repere": "joie"}, true)
	out.append(x)
	add.call("roue", "La Grande Roue", "etoile", Color("#ffb648"), "Dans les jardins, au nord", "", Vector2(41.0, -26.0), "Une cabine, un tour, et toute la ville à tes pieds.", [])
	var got: int = (Plaisirs.hunt().l as Array).size()
	add.call("chasse", "Les étoiles d'or", "eclat", Style.SOLEIL.darkened(0.06), "Cachées dans toute la ville", "", Vector2.INF, "Huit étoiles d'or se cachent en ville chaque jour. Ouvre l'œil : elles brillent un peu.", [[Style.icon("etoile"), "%d sur %d aujourd'hui" % [got, Plaisirs.STARS]]])
	# ce qui se passe en ce moment, ce que l'on peut déjà faire, puis le reste
	var hot := out.filter(func(e: Dictionary) -> bool: return Recre.HEURES.has(e.id) and e.s[1] and Recre.rush(e.id))
	return hot + out.filter(func(e: Dictionary) -> bool: return e.s[1] and e not in hot) + out.filter(func(e: Dictionary) -> bool: return not e.s[1])


static func hours_of(g: String) -> String:
	## « de 16 h à 17 h », l'heure où ce jeu du kiosque compte double.
	var h: Array = Recre.HEURES[g]
	return ("le samedi, de %d h à %d h" if g == "parade" else "de %d h à %d h") % [int(h[0]), int(h[1])]


func list() -> Array:
	## Tous les rendez-vous, ceux qui sont ouverts d'abord, puis du plus proche au plus lointain :
	## {id, nom, tex, couleur, heures, etat, ouvert, dans, desc, lignes, lieu, repere}
	var out := []
	var now := Clock.hour
	# la lumière de minuit
	var s := _say(Minuit.HEURES, now)
	if s[1] and int(Minuit.mine().jour) == Clock.today():
		s = ["Déjà vécue ce soir : à demain", false, fposmod(float(Minuit.HEURES[0]) - now, 24.0)]
	out.append({"id": "minuit", "nom": "La lumière de minuit", "tex": Style.icon("eclat"), "couleur": Color("#7f9cf0"), "heures": "Chaque nuit, de 22 h à minuit", "s": s,
		"desc": "Une lumière descend du ciel, chaque nuit à un endroit différent. Entre dedans : un vaisseau t'emmène dans une grande cage, pour trois minutes d'ombres à faire éclater.",
		"lignes": [[Style.icon("etoile"), "Chaque ombre rapporte des points"], [Style.icon("songe"), "Un point s'échange contre une piécette", true, Besoins.OR], [Style.icon("coupe"), "Ton record : %d points" % int(Minuit.mine().record)]],
		"lieu": main.midnight.spot if main.midnight.shining() else Vector2.INF, "repere": "eclat"})
	# la course
	var gate := spot_of("portail_rollers")
	s = _say(Rollers.HEURES, now)
	out.append({"id": "rollers", "nom": "Le Circuit Étincelle", "tex": Style.icon("circuit"), "couleur": Style.LAVANDE, "heures": "Tous les jours, de 8 h à 22 h", "s": s,
		"desc": "Passe le portail et choisis ta course : rollers, voitures ou motos. Trois tours contre cinq habitants, et tout est prêté.",
		"lignes": [[Style.icon("coupe"), "Le premier gagne 50 points, le dernier 6"], [Style.icon("cintre"), "Chaque piste a sa boutique, et les points servent dans les trois"],
			[Style.icon("voiture"), "Cent victoires en voiture ou à moto, et l'engin est à toi"]], "lieu": gate, "repere": "circuit"})
	s = _say(Rollers.GRAND, now)
	out.append({"id": "grandprix", "nom": "Le Grand Prix", "tex": Style.icon("coupe"), "couleur": Style.SOLEIL.darkened(0.06), "heures": "Tous les jours, de 14 h à 18 h", "s": s,
		"desc": "Au Circuit Étincelle, toutes les courses comptent double.", "lignes": [[Style.icon("etoile"), "Points doublés"]], "lieu": gate, "repere": "circuit"})
	if not Jeu.creative():
		out.append_array(_calendar())
		out.append(_visitor())
		var dawn := fposmod(Clock.MORNING - now, 24.0)
		out.append({"id": "vitrines", "nom": "Nouveautés en magasin", "tex": Style.icon("boutique"), "couleur": Style.PECHE, "heures": "Chaque matin, à 5 h", "s": ["Dans %s" % wait_text(dawn), false, dawn],
			"desc": "Chaque magasin change une partie de sa vitrine : d'autres meubles, d'autres vêtements, d'autres graines.", "lignes": [], "lieu": Vector2.INF, "repere": ""})
		out.append({"id": "tour", "nom": "L'île se regarnit", "tex": Style.icon("feuille"), "couleur": Style.MENTHE, "heures": "Toutes les demi-heures", "s": ["Dans %s" % Clock.after(), false, Clock.next_in() / 60.0],
			"desc": "À l'heure pile et à la demie, même quand tu ne joues pas : les arbres et les rochers se regarnissent, le potager pousse, les poules pondent, et les magasins remplissent leurs rayons.",
			"lignes": [[Style.icon("lune"), "Une sieste dans ton lit, et c'est tout de suite"]], "lieu": Vector2.INF, "repere": ""})
		out.append(_market(now))
	out.append(_ship(now))
	out.append(_riddles())
	out.append(_flights())
	out.append(_town(now))
	out.append(_recess())
	out.append(_big_games(now))
	out.append(_parade(now))
	out.append(_maze())
	out.append(_bazaar())
	out.append(_houses())
	out.append(_giant())
	out.append(_islands())
	out.append(_beasts())
	if Feuilleton.current() != "":
		out.append(_tale(Feuilleton.current()))
	out.append(_stage())
	out.append(_jobs())
	out.append_array(_real_feasts())
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s[2] < b.s[2] if a.s[1] == b.s[1] else a.s[1])
	return out


func _calendar() -> Array:
	## Les fêtes de l'île : celle du jour et les deux suivantes. Tout se compte depuis 5 h, l'heure où le jour commence.
	var out := []
	var t := fposmod(Clock.hour - Clock.MORNING, 24.0)
	for d in 14:
		var e := Evenements.of(Clock.today() + d)
		if e.is_empty():
			continue
		var h := Evenements.hours(e)
		var a := fposmod(float(h[0]) - Clock.MORNING, 24.0)
		var b := fposmod(float(h[1]) - Clock.MORNING, 24.0)
		if d == 0 and t >= b:
			continue                     # finie pour aujourd'hui
		var wait := d * 24.0 + a - t
		var s := ["Dans %s" % wait_text(wait) if wait < 12.0 else Saison.cap(Saison.ahead(Clock.today() + d)), false, wait]
		if d == 0 and t >= a:
			s = ["En ce moment, encore %s" % wait_text(b - t), true, 0.0]
		var on: bool = main.events.here.get("id", "") == e.id
		out.append({"id": "fete:" + String(e.id), "nom": e.nom, "tex": Style.icon(Evenements.ICONS.get(e.icone, e.icone)), "couleur": Color(e.couleur), "heures": Fiche.hours(h), "s": s, "desc": e.desc,
			"lignes": [], "lieu": main.events.center if on else Vector2.INF, "repere": Evenements.ICONS.get(e.icone, e.icone)})
		if out.size() == 3:
			break
	return out


func _visitor() -> Dictionary:
	var who := Residents.visitor()
	var n := int(Residents.store().prochain)
	var at := Vector2.INF
	var s := []
	if who != "":
		var left := Residents.days_left()
		s = ["%s est là, encore %d jour%s" % [Db.habitants[who].nom, left, "s" if left > 1 else ""], true, 0.0]
		if main.folk.all.has(who):
			at = (main.folk.all[who] as Villager).pos2()
	else:
		s = ["Bientôt" if n <= Clock.today() else Saison.cap(Saison.ahead(n)), false, maxf(0.5, (n - Clock.today()) * 24.0 - fposmod(Clock.hour - Clock.MORNING, 24.0))]
	return {"id": "visiteur", "nom": "Le visiteur", "tex": CourrierPanel.face(who) if who != "" else Style.icon("tente"), "couleur": Color("#f0955a"), "heures": "Chaque mercredi et chaque samedi", "s": s,
		"desc": "Quelqu'un de nouveau arrive en bateau et loge à la cabane, au bord de l'eau, pour quelques jours. Fais connaissance, rends-lui service, et demande-lui de rester.", "lignes": [], "lieu": at, "repere": "tente"}


func _market(now: float) -> Dictionary:
	## Le marché : devant chaque boutique, trois matins par semaine.
	var day := Marchands.next_market()
	var s := _say([Marchands.DE, Marchands.A], now)
	if not Marchands.market():
		var wait := (day - Clock.civil()) * 24.0 + Marchands.DE - now
		s = ["Dans %s" % wait_text(wait) if wait < 12.0 else "%s, à 8 h" % ("Demain" if day == Clock.civil() + 1 else ["Lundi", "Mardi", "Mercredi", "Jeudi", "Vendredi", "Samedi", "Dimanche"][Clock.weekday(day) - 1]), false, wait]
	return {"id": "marche", "nom": "Le marché", "tex": Style.icon("etal"), "couleur": Color("#f0955a"), "heures": "Mercredi, samedi et dimanche, de 8 h à midi", "s": s,
		"desc": "Tous les marchands de l'île sortent vendre devant leur boutique. À midi, ils rangent tout et rentrent à leur comptoir.",
		"lignes": [[Style.icon("boutique"), "Un étal devant chaque boutique"]], "lieu": main.batiments.threshold("boutique") if Marchands.market() else Vector2.INF, "repere": "etal"}


func _ship(now: float) -> Dictionary:
	## Le bateau de marchandises, s'il a son quai.
	var built := main.batiments.threshold(Cargo.QUAI) != Vector2.INF
	var s := _say([Cargo.DE, Cargo.A], now)
	if not built:
		var ok := Jeu.open("quai_cargo") or Jeu.loose()
		s = ["Quai à construire, à la mairie" if ok else "Au niveau %d" % int(Db.cles.quai_cargo), false, 26.0 if ok else 60.0]
	return {"id": "cargo", "nom": "Le bateau de marchandises", "tex": Style.icon("cargo"), "couleur": Color("#5b9be0"), "heures": "Tous les matins, de 8 h à 10 h", "s": s,
		"desc": "Il se range à son quai, il ne bouge plus pendant deux heures, et il vend des ressources, des meubles, des habits et des vivres à moitié prix. À 10 h, il repart.",
		"lignes": [[Style.icon("songe"), "Tout à moitié prix", true, Besoins.OR]], "lieu": main.batiments.threshold(Cargo.QUAI) if built else Vector2.INF, "repere": "cargo"}


func _riddles() -> Dictionary:
	var ok := Navigation.owned()
	var n := Enigmes.to_do()
	var e: Dictionary = Enigmes.mine()
	var s := ["Quand tu veux" if ok else ("Il te faut un bateau" if Jeu.open("bateau") else "Au niveau %d" % int(Db.cles.bateau)), ok, 28.0 if ok else 50.0]
	if ok and e.ouvert:
		s = ["Nouvelles épreuves lundi", false, 48.0]
	return {"id": "enigmes", "nom": "Les énigmes de Maître Rébus", "tex": Style.icon("recherche"), "couleur": Color("#8f7be0"), "heures": "Trois épreuves chaque semaine", "s": s,
		"desc": "Sur un îlot, au sud, une petite maison. Dedans, trois épreuves : une course de bateaux, une question, et un symbole caché dans une image. Les trois réussies, un gros trésor.",
		"lignes": [[Style.icon("ampoule"), "%d lampe%s sur 3" % [3 - n, "s" if 3 - n > 1 else ""]]], "lieu": Large.center("enigmes") if ok else Vector2.INF, "repere": "recherche"}


func _flights() -> Dictionary:
	var built := main.batiments.threshold("aeroport") != Vector2.INF
	var ok := Jeu.open("aeroport") or Jeu.loose()
	var s := ["Quand tu veux" if built else ("À construire, à la mairie" if ok else "Au niveau %d" % int(Db.cles.aeroport)), built, 29.0 if built else (27.0 if ok else 55.0)]
	return {"id": "aeroport", "nom": "Les jeux de l'aéroport", "tex": Style.icon("avion"), "couleur": Color("#6cb6e8"), "heures": "À toute heure, à l'aéroport", "s": s,
		"desc": "Dans le hall, le Commandant Altaïr propose trois jeux dans les airs : les anneaux, les colis et les ballons. L'avion est prêté.",
		"lignes": [[Style.icon("etoile"), "%d étoile%s de vol gagnée%s" % [int(Jeu.state.stats.get("etoiles_vol", 0)), "s" if int(Jeu.state.stats.get("etoiles_vol", 0)) > 1 else "", "s" if int(Jeu.state.stats.get("etoiles_vol", 0)) > 1 else ""]]],
		"lieu": main.batiments.threshold("aeroport") if built else Vector2.INF, "repere": "avion"}


func _houses() -> Dictionary:
	var ok := Jeu.open("defis") or Jeu.loose()
	return {"id": "defis", "nom": "Arène, manoir et parcours", "tex": Style.icon("gant"), "couleur": Color("#f0705e"), "heures": "À toute heure, à Belle-Étoile", "s": ["Quand tu veux" if ok else "Au niveau %d" % int(Db.cles.defis), ok, 32.0],
		"desc": "Trois maisons de Belle-Étoile. L'arène et ses gants en mousse, à un contre un ou deux contre deux. Le manoir, ses ombres et son baron, seul ou à trois au plus. Et le Grand Parcours, plein d'obstacles.",
		"lignes": [[Style.icon("etoile"), "Des points à échanger sur place"], [Style.icon("songe"), "Des piécettes au bout du parcours", true, Besoins.OR]],
		"lieu": main.batiments.threshold("grand_port") if ok and not Jeu.in_town() else Vector2.INF, "repere": "paquebot"}


func _giant() -> Dictionary:
	## Le boss du dimanche.
	var ok := Jeu.open("colosse") or Jeu.loose()
	var s := Colosse.when() if ok else ["Au niveau %d" % int(Db.cles.colosse), false, 52.0]
	return {"id": "colosse", "nom": "Le Colosse du dimanche", "tex": Style.icon("couronne"), "couleur": Color("#d9453f"), "heures": "Tous les dimanches, à Belle-Étoile", "s": s,
		"desc": "Un géant de quatre mètres prend le terrain du Stade. À cinq, on lui tire des ballons géants dessus jusqu'à ce qu'il s'écroule. Le reste de la semaine, on y joue au foot, à trois contre trois.",
		"lignes": [[Style.icon("amis"), "Cinq joueurs : tes amis, et des habitants pour compléter"]], "lieu": main.batiments.threshold("grand_port") if ok and not Jeu.in_town() else Vector2.INF, "repere": "paquebot"}


func _islands() -> Dictionary:
	## Le concours de la plus belle île : on vote du lundi au dimanche, le résultat tombe le lundi.
	var ok := Jeu.open("concours_iles") or Jeu.loose()
	var s := ["Au niveau %d" % int(Db.cles.concours_iles), false, 51.0]
	if ok:
		s = ["Dernier jour pour voter", true, 0.0] if Clock.weekday() == 7 else ["Résultat lundi", false, (8 - Clock.weekday()) * 24.0 - fposmod(Clock.hour, 24.0)]
	return {"id": "concours", "nom": "Le concours de la plus belle île", "tex": Style.icon("vote"), "couleur": Color("#f0955a"), "heures": "Chaque semaine, dans ton téléphone", "s": s,
		"desc": "Inscris ton île, puis visite celles des autres joueurs et donne-leur des cœurs. Chaque lundi, les trois plus belles gagnent une coupe.",
		"lignes": [[Style.icon("telephone"), "Dans ton téléphone, touche « Concours »"]], "lieu": Vector2.INF, "repere": ""}


func _beasts() -> Dictionary:
	## Le concours des compagnons, chez Brume.
	var ok := Champions.open_()
	return {"id": "betes", "nom": "Le concours des compagnons", "tex": Style.icon("coupe"), "couleur": Color("#63b98d"), "heures": "À la jardinerie, aux heures d'ouverture", "s": ["Quand tu veux" if ok else "Au niveau %d" % int(Db.cles.concours_betes), ok, 33.0],
		"desc": "Trois épreuves pour ton compagnon : la course de haies, la grâce, et la balle rapportée. Demande à Brume.",
		"lignes": [[Style.icon("coupe"), "Des cocardes d'or, d'argent et de bronze"]], "lieu": main.batiments.threshold("jardinerie") if ok and main.data.id() == "" else Vector2.INF, "repere": "coupe"}


func _tale(id: String) -> Dictionary:
	## L'histoire du moment entre deux habitants.
	var h := Feuilleton.story(id)
	var q := Quetes.info("conte:" + id)
	return {"id": "conte", "nom": h.titre, "tex": Style.icon(h.icone), "couleur": Style.CORAIL, "heures": "En ce moment, sur ton île", "s": ["En ce moment", true, 0.0], "desc": String(h.annonce) + "\n\nMaintenant : " + String(q.desc), "lignes": [[Style.icon("quete"), String(q.sous)]] + q.gain,
		"lieu": Quetes.place("conte:" + id, main), "repere": "coeur"}


func _town(now: float) -> Dictionary:
	var ok := Jeu.level() >= 15 or Jeu.creative()
	var s := _say(Citadins.PARTY, now)
	if not ok:
		s = [s[0], false, 20.0 + s[2]]
	return {"id": "ville", "nom": "Fête de Belle-Étoile", "tex": Style.icon("note"), "couleur": Color("#e0679a"), "heures": "Tous les soirs, de 20 h à 1 h", "s": s,
		"desc": "Dans la grande ville, on danse tous les soirs devant la tour.", "lignes": [] if ok else [[Style.icon("paquebot"), "Le paquebot t'y emmène au niveau 15", false]],
		"lieu": main.batiments.threshold("grand_port") if ok and not Clock.town else Vector2.INF, "repere": "paquebot"}


func _recess() -> Dictionary:
	var ok := Recre.open_to_me()
	return {"id": "recre", "nom": "Cache-cache et jeux d'équipe", "tex": Style.icon("jeu"), "couleur": Color("#ff8d78"), "heures": "À toute heure, à Belle-Étoile", "s": ["Quand tu veux" if ok else "Au niveau %d" % int(Db.cles.recre), ok, 29.0],
		"desc": "La récré, au kiosque à la grande casquette, au bord de la place : cache-cache dans le parc, bataille des couleurs et fanions. Des habitants complètent les équipes, et tes amis aussi s'ils sont là.",
		"lignes": [[Style.icon("etoile"), "%d étoile%s de récré sur %d" % [Recre.total(), "s" if Recre.total() > 1 else "", Recre.most()]], [Style.icon("cadeau"), "Sept cadeaux, de 5 à 72 étoiles"]],
		"lieu": main.batiments.threshold("grand_port") if ok and not Jeu.in_town() else Vector2.INF, "repere": "paquebot"}


func _big_games(now: float) -> Dictionary:
	## Les trois jeux du kiosque qui comptent double à leur heure, tous les jours.
	var ok := Recre.open_to_me()
	var s := ["Au niveau %d" % int(Db.cles.recre), false, 54.0]
	if ok:
		var next := ""
		var wait := 99.0
		for g: String in ["peche", "soleil", "quiz"]:
			var m := moment(Recre.HEURES[g], now)
			if m[0]:
				s = ["En ce moment : %s, encore %s" % [Style.low(Recre.JEUX[g].nom), wait_text(m[1])], true, 0.0]
				next = ""
				break
			if float(m[1]) < wait:
				wait = float(m[1])
				next = g
		if next != "":
			s = ["%s dans %s" % [Recre.JEUX[next].nom, wait_text(wait)], false, wait]
	return {"id": "grands_jeux", "nom": "Les grands jeux de la place", "tex": Style.icon("soleil"), "couleur": Color("#f2b134"), "heures": "Pêche à 16 h, soleil à 17 h, quiz à 19 h", "s": s,
		"desc": "Au kiosque de Belle-Étoile : 1, 2, 3, soleil, le grand quiz et le concours de pêche. On y joue à toute heure, jusqu'à douze. Chacun a son heure, et à son heure, tout compte double.",
		"lignes": [[Style.icon("amis"), "Des habitants complètent toujours la partie"]], "lieu": main.batiments.threshold("grand_port") if ok and not Jeu.in_town() else Vector2.INF, "repere": "paquebot"}


func _parade(now: float) -> Dictionary:
	## La parade du samedi.
	var ok := Recre.open_to_me()
	var h: Array = Recre.HEURES.parade
	var days := posmod(6 - Clock.weekday(), 7)
	if days == 0 and now >= float(h[1]):
		days = 7
	var wait := days * 24.0 + float(h[0]) - now
	var s := ["En ce moment, encore %s" % wait_text(float(h[1]) - now), true, 0.0] if Recre.rush("parade") else ["Dans %s" % wait_text(wait) if wait < 12.0 else ("Demain, à 18 h" if days == 1 else "Samedi, à 18 h"), false, wait]
	if not ok:
		s = ["Au niveau %d" % int(Db.cles.recre), false, 54.5]
	return {"id": "parade", "nom": "La parade du samedi", "tex": Style.icon("parade"), "couleur": Color("#f0705e"), "heures": "Tous les samedis, de 18 h à 19 h, à Belle-Étoile", "s": s,
		"desc": "Les habitants défilent sur leurs chars, sous les confettis. Décore le tien au kiosque et entre dans la parade, ou regarde-la passer depuis le trottoir.",
		"lignes": [[Style.icon("parade"), "Tout le reste de la semaine, on peut défiler aussi"]], "lieu": main.batiments.threshold("grand_port") if ok and not Jeu.in_town() else Vector2.INF, "repere": "paquebot"}


func _maze() -> Dictionary:
	var ok := Jeu.open("labyrinthe") or Jeu.loose()
	var n := [0, 1, 2].filter(func(r: int) -> bool: return not Defis.labyrinth_done(r)).size()
	return {"id": "labyrinthe", "nom": "Le labyrinthe du jour", "tex": Style.icon("labyrinthe"), "couleur": Color("#63b98d"), "heures": "Nouveau chaque matin, à Belle-Étoile", "s": [("Quand tu veux" if n > 0 else "Terminé pour aujourd'hui") if ok else "Au niveau %d" % int(Db.cles.labyrinthe), ok and n > 0, 31.5 if ok else 54.0],
		"desc": "Au nord de la ville, derrière une arche de verdure. Trois tailles, des portes à ouvrir à deux, et une cloche au milieu. Seul, un habitant t'accompagne.",
		"lignes": [[Style.icon("songe"), "Un beau supplément la première fois de la journée", true, Besoins.OR]], "lieu": main.batiments.threshold("grand_port") if ok and not Jeu.in_town() else Vector2.INF, "repere": "paquebot"}


func _bazaar() -> Dictionary:
	var ok := Marche.open_to_me()
	var n := main.bazaar.my_lots().size()
	return {"id": "marche_joueurs", "nom": "Le marché des joueurs", "tex": Style.icon("etal"), "couleur": Color("#f0955a"), "heures": "À toute heure, à Belle-Étoile", "s": ["Quand tu veux" if ok else "Au niveau %d" % int(Db.cles.marche_joueurs), ok, 31.6 if ok else 54.0],
		"desc": "Rue de l'ouest, tu as ton étal. Pose tes récoltes et tes plats : les autres joueurs te les achètent, même quand tu n'es pas là. Les prix ont une limite.",
		"lignes": [[Style.icon("etal"), ("%d lot%s sur ton étal" % [n, "s" if n > 1 else ""]) if n > 0 else "Ton étal est vide"]], "lieu": main.batiments.threshold("grand_port") if ok and not Jeu.in_town() else Vector2.INF, "repere": "paquebot"}


func _stage() -> Dictionary:
	var ok := Jeu.open("scene") or Jeu.loose()
	return {"id": "scene", "nom": "Le groupe de musique", "tex": Style.icon("guitare"), "couleur": Color("#8f7be0"), "heures": "À toute heure, à Belle-Étoile", "s": ["Quand tu veux" if ok else "Au niveau %d" % int(Db.cles.scene), ok, 30.0],
		"desc": "Sur la Scène des Étoiles, prends la batterie, la basse, la guitare, le clavier ou la flûte. Des habitants jouent avec toi, et tes amis aussi s'ils sont là.",
		"lignes": [[Style.icon("etoile"), "%d étoile%s de scène sur 45" % [Groupe.total(), "s" if Groupe.total() > 1 else ""]], [Style.icon("cadeau"), "Des cadeaux à 6, 14, 26 et 45 étoiles"]],
		"lieu": main.batiments.threshold("grand_port") if ok and not Jeu.in_town() else Vector2.INF, "repere": "paquebot"}


func _jobs() -> Dictionary:
	var ok := Metiers.open_to_me()
	return {"id": "metiers", "nom": "Petits métiers", "tex": Style.icon("sac_dos"), "couleur": Color("#5cbf9a"), "heures": "À toute heure, à Belle-Étoile", "s": ["Quand tu veux" if ok else "Au niveau %d" % int(Db.cles.metiers), ok, 31.0],
		"desc": "Sers à La Casserole d'Étoiles, compose des bouquets à La Verrière, ou fais la tournée du courrier à vélo. Trois rangs dans chaque métier.",
		"lignes": [[Style.icon("songe"), "Jusqu'à %d piécettes par service, plus les pourboires" % Metiers.PAIE[2], true, Besoins.OR], [Style.icon("etoile"), "%d étoile%s de métier sur 27" % [Metiers.total(), "s" if Metiers.total() > 1 else ""]]],
		"lieu": main.batiments.threshold("grand_port") if ok and not Jeu.in_town() else Vector2.INF, "repere": "paquebot"}


static func _real_feasts() -> Array:
	## Les fêtes de la vraie vie : le calendrier du téléphone.
	var out := []
	var today := Clock.date(Clock.civil())
	var on := Themes.really()
	if not Jeu.creative():
		var many := Avent.left()
		var wait := Themes._days({"year": int(today.year), "month": 12, "day": 1}) - Themes._days(today)
		out.append({"id": "avent", "nom": "Le calendrier de l'Avent", "tex": Style.icon("calendrier"), "couleur": Color("#e0453f"), "heures": "Du 1er décembre au 6 janvier",
			"s": [("%d portes à ouvrir" % many if many > 1 else ("Une porte à ouvrir" if many == 1 else "La prochaine porte s'ouvre demain")) if Avent.doors() < 24 or many > 0 else "Toutes les portes sont ouvertes", many > 0, 0.0 if many > 0 else 20.0] if Avent.open_() else ["Dans %d jour%s" % [wait, "s" if wait > 1 else ""], false, 1000.0 + wait],
			"desc": "Une petite maison de bois à vingt-quatre portes, tout près de chez toi. On ouvre celle du jour, et toutes celles d'avant : un jour manqué n'est jamais perdu.", "lignes": [[Style.icon("cadeau"), "Vingt-quatre surprises"]], "lieu": Vector2.INF, "repere": ""})
	for id: String in Themes.TOUS:
		var f: Dictionary = Themes.TOUS[id]
		var left := days_to(id, today)
		var s := ["En ce moment : toute l'île est décorée", true, 0.0] if on == id else ["Dans %d jour%s" % [left, "s" if left > 1 else ""], false, 1000.0 + left]
		out.append({"id": "vraie:" + id, "nom": f.nom, "tex": Style.icon(f.icone), "couleur": Color(f.couleur), "heures": "En vrai, %s" % f.dates, "s": s,
			"desc": "L'île se décore toute seule le premier jour, et tout s'enlève le dernier soir. Tes affaires ne bougent pas. Un petit cadeau t'attend dans la boîte aux lettres.", "lignes": [[Style.icon("calendrier"), "C'est la date de ton téléphone qui compte"]] + f.get("plus", []).map(func(x: Array) -> Array: return [Style.icon(x[0]), x[1]]), "lieu": Vector2.INF, "repere": "", "apercu": id if on == "" else ""})
	return out


static func days_to(id: String, d: Dictionary) -> int:
	## Jours entre cette date et le premier jour de la prochaine fête de ce nom.
	var y := int(d.year)
	for k in 2:
		var n := Themes._days(Themes.first(id, y + k)) - Themes._days(d)
		if n > 0:
			return n
	return 0
