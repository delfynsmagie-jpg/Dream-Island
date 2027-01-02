class_name Progres
extends Systeme
## Progression : quêtes de niveau, succès, objectifs facultatifs, collections, réputation du village et surprises de niveau.
## Un objectif manqué n'enlève rien : il est simplement remplacé par un autre.

const SURPRISES := {
	13: ["perle_reve", 2, "Deux perles : une pour partir, une pour avoir envie de repartir."], 14: ["minerai", 12, "Lourd, mais livré avec le sourire. Le facteur, lui, est allé s'asseoir."],
	16: ["poussiere_etoile", 4, "Tombée pendant ton sommeil. Tu souriais, nous n'avons pas osé te réveiller."], 17: ["biscuit_os", 10, "Pour qui se reconnaîtra. Indice : il a une queue, et il la remue déjà."],
	18: ["cristal", 5, "Ils se sont mis d'accord pour tinter la même note. Écoute."], 19: ["laine", 6, "Nous avons compté les moutons. Voici ce qu'ils ont laissé derrière eux."],
	20: ["harpe", 1, "Vingt niveaux ! Elle joue toute seule quand il y a du vent. Le reste du temps, elle attend que tu essaies."], 22: ["miel", 5, "Cinq pots, un pour chaque raison de se lever tard."],
	24: ["engrais", 15, "Tes fleurs nous ont écrit. Elles demandaient justement quelque chose comme ça."], 25: ["piano_queue", 1, "Il est passé par la fenêtre. Ne demande pas laquelle."],
	21: ["bonsai", 1, "Un arbre minuscule, pour une île devenue grande."], 23: ["poussiere_etoile", 6, "Nous l'avons ramassée pour toi, un soir de grand ménage."],
	26: ["fauteuil_nuage", 1, "Il est vrai. Il est moelleux. Il vient d'en haut."], 27: ["perle_reve", 4, "De quoi visiter tout ce que tu n'as pas encore rêvé."],
	28: ["cristal", 8, "Ils tintent quand on les range. C'est normal."], 29: ["statue_lune", 1, "La lune a posé pour toi. Elle demande de bien vouloir lui pardonner son mauvais profil."],
	30: ["statue_or", 1, "Elle te ressemble un peu. Surtout le soir."], 40: ["comete_1", 1, "Quarante niveaux. Elle a ralenti exprès pour te voir."],
	50: ["comete_2", 1, "Cinquante. La lune en a parlé à toutes ses amies."], 60: ["comete_3", 1, "Soixante. On nous demande souvent si tu existes vraiment."],
	80: ["comete_4", 1, "Quatre-vingts. Nous avons dû fabriquer un mot exprès, et il est imprononçable."], 100: ["comete_5", 1, "Cent. Il n'y a pas de dernier niveau, mais celui-ci a droit à des confettis."],
}
## au-delà du trentième niveau, un paquet à chaque fois : de quoi construire, voyager et planter
const PAQUETS := [["poussiere_etoile", 5], ["cristal", 5], ["perle_reve", 3], ["minerai", 15], ["bois", 40], ["argile", 25], ["engrais", 12]]
const MOTS := ["Rien d'urgent : seulement l'envie de te faire plaisir.", "Nous l'avons emballé deux fois. La première, nous avions emballé la table avec.", "Ouvre-le quand tu veux. Il ne périme pas.", "On nous a dit que tu en ferais quelque chose de beau.", "Le facteur l'a secoué. Il a promis de ne pas recommencer."]

const TRIALS := 3                    ## quêtes de niveau ouvertes en même temps
const PART := 0.17                   ## part du niveau que rapporte chacune : les trois en font la moitié

const LE_SOIR := ["ombres"]          ## jamais demandé pour un niveau : personne ne doit veiller jusqu'à 22 h
const EN_VILLE := ["villes", "etoiles_or", "annonces", "arcade", "concerts", "metiers", "recres_gagnees", "labyrinthes", "lots_bazar"]      ## quêtes de niveau qui se font à Belle-Étoile

## idées du jour que l'on ne propose qu'à ceux qui ont de quoi
const NEEDS := {"caresses": "compagnon", "oeufs": "poules", "champilunes": "grotte", "cristaux": "grotte", "bouchees": "faim", "courses": "piste", "ombres": "minuit", "coton_ciel": "nuages", "concerts": "scene", "metiers": "metiers", "recres_gagnees": "recre", "mer": "bateau", "peche_large": "bateau", "abysse_prises": "abysses"}

var _t := 2.0
var _slow := 4.0
var _next := 0                       ## prochain succès à vérifier : quelques-uns à la fois, pour rester fluide


func _setup() -> void:
	Jeu.level_up.connect(_gift)
	Jeu.level_up.connect(func(_l: int) -> void: refresh_trials())


func load_world() -> void:
	_catch_up()
	refresh_goals()


func new_date() -> void:
	refresh_goals()


func tick(delta: float) -> void:
	_t -= delta
	_slow -= delta
	if _t > 0.0:
		return
	_t = 0.35
	check_some(5)
	if _slow <= 0.0:
		_slow = 9.0
		var n := 0
		var c := news_count()
		for k in c:
			n += int(c[k])
		main.hud.set_new(n)


const DEJA := [21, 23, 26, 27, 28, 29, 30]      ## avant la 0.12, seules ces surprises-là arrivaient vraiment


func _catch_up() -> void:
	## Des niveaux déjà passés avaient promis une surprise qui n'est jamais arrivée : le facteur les apporte maintenant.
	if not Jeu.own() or Jeu.loose() or not Jeu.state.started or not Jeu.flag("rencontre_aubin"):
		return
	var first: bool = not Jeu.state.records.has("surprises")
	var got: Array = Jeu.state.records.get_or_add("surprises", [])
	for l in range(2, Jeu.level() + 1):
		if gift_of(l).is_empty() or got.any(func(x) -> bool: return int(x) == l):
			continue
		if first and (l in DEJA or l > Jeu.LEVEL_ALL):
			got.append(l)
		else:
			_gift(l)


func _gift(l: int) -> void:
	## Niveaux élevés : une vraie surprise arrive par la poste.
	var g := gift_of(l)
	if not g.is_empty():
		(Jeu.state.records.get_or_add("surprises", []) as Array).append(l)
		Courrier.deliver("songes", "Niveau %d" % l, "Cher rêve éveillé,\n\n%s\n\nLes gens des rêves" % g[2], g[0], int(g[1]))


static func gift_of(l: int) -> Array:
	## [objet, nombre, petit mot]. Après le trentième niveau : un meuble que l'on n'a pas encore tous les cinq niveaux, un paquet sinon.
	if SURPRISES.has(l):
		return SURPRISES[l]
	if l <= Jeu.LEVEL_ALL:
		return []
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%d|paquet" % [int(Jeu.home.graine), l])
	var word: String = MOTS[r.randi_range(0, MOTS.size() - 1)]
	if l % 5 == 0:
		var pool := Db.items.keys().filter(func(id: String) -> bool:
			var it: Dictionary = Db.items[id]
			return it.type == "meuble" and int(it.get("prix", 0)) >= 700 and Commerce.common(it) and it.cat not in ["saison", "potager", "ferme"] and not Jeu.state.seen_items.has(id))
		if not pool.is_empty():
			return [pool[r.randi_range(0, pool.size() - 1)], 1, word]
	var p: Array = PAQUETS[l % PAQUETS.size()]
	return [p[0], int(p[1]) + (l - Jeu.LEVEL_ALL) / 10, word]


static func title_of(l: int) -> String:
	## Titre d'un niveau. Après le soixantième, la Voie lactée gagne une étoile à chaque fois.
	if l <= Db.niveaux.size():
		return Db.niveaux[l - 1].titre
	var k := l - Db.niveaux.size() - 1
	return Db.sommets[k] if k < Db.sommets.size() else "%s à %d étoiles" % [Db.sommets[-1], k - Db.sommets.size() + 2]


static func gains_of(l: int) -> Array:
	return Db.niveaux[l - 1].gains if l <= Db.niveaux.size() else [{"i": "cadeau", "t": "Une surprise dans la boîte aux lettres"}, {"i": "quete", "t": "De nouvelles quêtes de niveau"}]


# --- mesures --------------------------------------------------------------------------------------------------

static func value(m: String) -> int:
	var k := m.get_slice(":", 1)
	if m.begins_with("stat:"):
		return int(Jeu.state.stats.get(k, 0))
	match k:
		"poissons":
			return _known_of("poisson")
		"insectes":
			return _known_of("insecte")
		"fossiles":
			return _known_of("fossile")
		"plats":
			return _known_of("plat")
		"fleurs":
			return Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].has("fleur") and known(id)).size()
		"maisons":
			return Guide.houses()
		"batiments":
			return Jeu.home.batiments.values().filter(func(o: Dictionary) -> bool: return o.b != "maison").size()
		"chemins":
			return Voirie.own(Jeu.home)      # seulement ceux que le joueur a tracés
		"maison":
			return int(Jeu.home.maison.niveau)
		"meilleur_ami":
			var best := 0
			for w: String in Db.habitants:
				best = maxi(best, Jeu.hearts(w))
			return best
		"amis3":
			return Db.habitants.keys().filter(func(w: String) -> bool: return Jeu.hearts(w) >= 3).size()
		"fetes":
			return Jeu.state.calendrier.get("reussies", {}).size()
		"iles":
			return Jeu.state.calendrier.get("iles", {}).size()
		"vetements":
			return Jeu.state.outfits.filter(func(id: String) -> bool: return Db.wardrobe_item(id).has("prix")).size()
		"niveau":
			return Jeu.level()
		"compagnon":
			return Compagnons.best_hearts()
		"rares":
			return Celestes.RARES.filter(func(w: String) -> bool: return Residents.at_home(w) == "installe").size()
		"confiances":
			return Celestes.RARES.filter(Celestes.trusted).size()
		"porte_volcan", "porte_froid":
			return int(Cimes.opened(k.trim_prefix("porte_")))
		"ermites":
			return Ermites.ids().filter(func(w: String) -> bool: return Residents.at_home(w) == "installe").size()
		"ilots":
			return Navigation.found()
		"large":
			return Navigation.species()
		"garage":
			return int(Garage.where() != "")
		"vehicules":
			return Vehicules.wheels().size() if Garage.where() != "" else 0
	return 0


static func _known_of(type: String) -> int:
	return Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].type == type and known(id)).size()


static func known(id: String) -> bool:
	## Objet déjà rencontré ; une fleur compte dès qu'elle pousse sur l'île.
	if Jeu.state.collection.has(id) or Jeu.state.seen_items.has(id):
		return true
	var it: Dictionary = Db.items.get(id, {})
	if it.has("fleur"):
		return Jeu.home.fleurs.values().any(func(f: Dictionary) -> bool: return f.t == it.fleur and int(f.c) == int(it.c))
	return false


# --- succès ------------------------------------------------------------------------------------------------------

func check_all() -> void:
	check_some(Db.succes.size())


func celebrate(id: String) -> void:
	## La récompense d'un succès : chez un ami aussi, puisque l'île l'a gagné pour tous ceux qui y sont.
	var s: Dictionary = Db.succes[id]
	Jeu.earn(int(s.songes))
	Son.play("succes", -5.0)
	var l := [[Style.icon("songe"), "%d piécettes" % int(s.songes)]]
	if s.titre != "":
		l.append([Style.icon("profil"), "Nouveau titre : %s" % s.titre])
	main.news.push("Succès : %s" % s.nom, Style.icon(s.icone), l, Style.SOLEIL)


func check_some(count: int) -> void:
	if Jeu.guest() or Jeu.creative():
		return                           # c'est l'île de l'ami qui tient les comptes
	var ids := Db.succes.keys()
	for k in count:
		_next = (_next + 1) % ids.size()
		var id: String = ids[_next]
		if Jeu.state.succes.has(id):
			continue
		var s: Dictionary = Db.succes[id]
		if value(s.mesure) >= int(s.n):
			Jeu.state.succes[id] = Clock.today()
			celebrate(id)
			Jeu.gain(Jeu.share(0.02, 10))
			return                       # un à la fois, pour savourer
	for g: Dictionary in trials():
		if not g.get("fait", false) and progress(g) >= int(g.n):
			g["fait"] = true
			Jeu.earn(int(g.or))
			Son.play("quete", -4.0)
			main.news.push(text_of(g), Style.icon("etoile"), [[Style.icon("etoile"), "%d éclats" % int(g.prix)], [Style.icon("songe"), "%d piécettes" % int(g.or)]], Style.SOLEIL, 3.4)
			Jeu.stat("quetes_niveau")
			Jeu.gain(int(g.prix))        # en dernier : si l'on change de niveau, une nouvelle quête prend tout de suite sa place
			main._refresh_goal()
			return
	for g: Dictionary in goals():
		if not g.get("fait", false) and progress(g) >= int(g.n):
			g["fait"] = true
			var week: bool = g.get("semaine", false)
			Jeu.earn(350 if week else 70)
			Jeu.gain(Jeu.share(0.08, 35) if week else Jeu.share(0.02, 9))
			Jeu.stat("objectifs")
			Son.play("quete", -6.0)
			main.news.push(text_of(g), Style.icon("valider"), [[Style.icon("songe"), "%d piécettes" % (350 if week else 70)]], Style.MENTHE, 2.6)
			return


static func news_count() -> Dictionary:
	## Nouveautés par page du carnet : succès pas encore regardés, collections terminées à récompenser.
	var r: Dictionary = Jeu.state.records
	var won := Db.succes.keys().filter(func(id: String) -> bool: return Jeu.state.succes.has(id)).size()
	var out := {"succes": maxi(0, won - int(r.get("succes_vus", 0)))}
	var ready_ := 0
	for id: String in Db.collections:
		if not Jeu.state.succes.has("coll_" + id):
			var c := count_of(id)
			ready_ += 1 if c.x >= c.y else 0
	out["collections"] = ready_
	return out


static func seen(page: String) -> void:
	if page == "succes":
		Jeu.state.records["succes_vus"] = Db.succes.keys().filter(func(id: String) -> bool: return Jeu.state.succes.has(id)).size()


static func titles() -> Array:
	## Titres gagnés, à afficher sur son profil.
	var out := []
	for id: String in Db.succes:
		if Jeu.state.succes.has(id) and Db.succes[id].titre != "":
			out.append(Db.succes[id].titre)
	return out


# --- objectifs facultatifs --------------------------------------------------------------------------------------------

static func week_of(day: int) -> int:
	return (maxi(day, 1) - 1) / 7


static func goals() -> Array:
	return Jeu.state.objectifs.get("jour", []) + Jeu.state.objectifs.get("hebdo", [])


static func progress(g: Dictionary) -> int:
	return clampi(int(Jeu.state.stats.get(g.k, 0)) - int(g.de), 0, int(g.n))


static func text_of(g: Dictionary) -> String:
	if g.has("niv"):
		return trial_text(g)
	for list in [Db.objectifs.jour, Db.objectifs.semaine]:
		for o: Array in list:
			if o[0] == g.k:
				var n := int(g.n)
				var t := String(o[3]).replace("{n}", str(n))
				return t.replace("(s)", "s" if n > 1 else "").replace("(x)", "x" if n > 1 else "")
	return ""


static func icon_of(g: Dictionary) -> String:
	if g.has("niv"):
		for o: Array in Db.objectifs.niveau:
			if o[0] == g.k:
				return o[4]
	for o: Array in Db.objectifs.jour + Db.objectifs.semaine:
		if o[0] == g.k:
			return o[5]
	return "valider"


static func picture_of(g: Dictionary) -> Texture2D:
	## Son image : un objet du jeu (un quartz, du coton de nuage) ou un pictogramme.
	var n := icon_of(g)
	return Db.icon(n) if Db.items.has(n) else Style.icon(n)


# --- quêtes de niveau -------------------------------------------------------------------------------------------------

static func trials() -> Array:
	## Les quêtes du niveau en cours. Elles rapportent à elles trois la moitié de ce qu'il faut pour passer au suivant.
	return Jeu.state.objectifs.get("niveau", [])


static func trial(k: String) -> Dictionary:
	for g: Dictionary in trials():
		if g.k == k:
			return g
	return {}


static func trial_text(g: Dictionary) -> String:
	for o: Array in Db.objectifs.niveau:
		if o[0] == g.k:
			var n := int(g.n)
			var t := String(o[2]).replace("{n}", _thousands(n))
			if n == 1:
				# « Partir 1 fois », « Déterrer 1 fossile » : au singulier, le nom perd son s
				for w: Array in [["œufs", "œuf"], ["pots de miel", "pot de miel"], ["fossiles", "fossile"], ["cristaux", "cristal"], ["champilunes", "champilune"], ["chansons", "chanson"], ["larmes", "larme"], ["dessins sur des objets", "dessin sur un objet"], ["dessins", "dessin"], ["étoiles d'or", "étoile d'or"], ["petites annonces", "petite annonce"], ["cadeaux", "cadeau"], ["services", "service"], ["plats", "plat"], ["parties", "partie"], ["photos", "photo"], ["cachées", "cachée"], ["courses", "course"],
						["dérapages", "dérapage"], ["figures", "figure"], ["pépites", "pépite"], ["articles", "article"], ["trouvailles", "trouvaille"], ["combats", "combat"], ["étoiles", "étoile"]]:
					t = t.replace(w[0], w[1])
			return t
	return ""


static func _thousands(n: int) -> String:
	## 12000 -> « 12 000 »
	@warning_ignore("integer_division")
	return str(n) if n < 10000 else "%d %03d" % [n / 1000, n % 1000]


static func _can(what: String) -> bool:
	## A-t-on de quoi faire cette quête ? On ne demande jamais l'impossible.
	if what.begins_with("outil:"):
		return Jeu.has_tool(what.trim_prefix("outil:"))
	match what:
		"potager":
			return not Potager.plots().is_empty() if Jeu.own() else int(Jeu.state.stats.get("recoltes", 0)) > 0
		"vehicule":
			return not Vehicules.wheels().is_empty()
		"combinaison":
			return Jeu.state.outfits.has(Plongee.SUIT)
		"abysses":
			return Navigation.owned() and int(Jeu.state.stats.get("abysses", 0)) > 0
		"cuisine":
			return int(Jeu.home.maison.niveau) >= 3
		"table":
			return int(Jeu.state.stats.get("transformes", 0)) > 0
		"voyage":
			return int(Jeu.state.stats.get("voyages", 0)) > 0
		"ville":
			return Ville.reachable()
		"compagnon":
			return int(Jeu.state.stats.get("compagnons", 0)) > 0
		"ferme":
			return Jeu.home.get("betes", {}).values().any(func(r: Dictionary) -> bool: return r.e != "abeille")
		"poules":
			return Jeu.home.get("betes", {}).values().any(func(r: Dictionary) -> bool: return r.e == "poule")
		"moutons":
			return Jeu.home.get("betes", {}).values().any(func(r: Dictionary) -> bool: return r.e == "mouton")
		"dessin":
			return int(Jeu.state.stats.get("dessins", 0)) > 0
		"grotte":
			return int(Jeu.state.stats.get("salles_grotte", 0)) > 1 and Jeu.has_tool("lampe")
		"echo":
			return int(Jeu.home.get("grotte", {}).get("echo", 0)) > 0
		"lac":
			return int(Jeu.state.stats.get("larmes", 0)) > 0
		"ruche":
			return Jeu.home.get("betes", {}).values().any(func(r: Dictionary) -> bool: return r.e == "abeille")
		"faim":
			return Ventre.on()
		"minuit":
			return int(Jeu.state.stats.get("nuits", 0)) > 0
		"piste":
			return int(Jeu.state.stats.get("courses", 0)) > 0
		"scene":
			return int(Jeu.state.stats.get("concerts", 0)) > 0
		"recre":
			return int(Jeu.state.stats.get("recres", 0)) > 0
		"labyrinthe":
			return int(Jeu.state.stats.get("labyrinthes", 0)) > 0
		"bazar":
			return int(Jeu.state.stats.get("lots_bazar", 0)) > 0
		"bateau":
			return Navigation.owned()
		"metiers":
			return int(Jeu.state.stats.get("metiers", 0)) > 0
		"nuages":
			return int(Jeu.state.stats.get("nuages", 0)) > 0
		"deux":
			return Vehicules.owned().any(Monture.two)
		"forge", "glacier":
			return int(Jeu.state.stats.get(what + "s" if what == "forge" else "glaciers", 0)) > 0
		"volcan":
			return Jeu.state.calendrier.get("iles", {}).has("volcan")
		"voitures", "motos", "pepite", "etal", "temple", "arene", "manoir", "parcours", "vols", "cargo":
			# déjà fait au moins une fois : on sait où c'est, et comment y aller
			return int(Jeu.state.stats.get({"voitures": "courses_voiture", "motos": "courses_moto", "pepite": "pepites", "etal": "achats_marche", "temple": "temples", "arene": "combats", "manoir": "manoirs", "cargo": "achats_cargo"}.get(what, what), 0)) > 0
	return true


static func amount(o: Array, l: int) -> int:
	## Combien en demander à ce niveau : de plus en plus, mais moins vite que le niveau ne s'allonge. Toujours un compte rond.
	var n := float(o[1]) * pow(float(Jeu.cost(l)) / float(Jeu.cost(5)), 0.75)
	n = minf(n, float(o[6]))
	if n < 10.0:
		return maxi(1, roundi(n))
	if n >= float(o[6]):
		return int(o[6])
	var step := 5.0
	for s: Array in [[50.0, 10.0], [200.0, 25.0], [500.0, 50.0], [2000.0, 100.0], [6000.0, 500.0]]:
		if n >= s[0]:
			step = s[1]
	return mini(roundi(n / step) * int(step), int(o[6]))


static func refresh_trials() -> void:
	## Toujours trois quêtes : celles qui sont finies laissent leur place quand on change de niveau, les autres restent.
	if Jeu.guest() or Jeu.loose():
		return
	var o: Dictionary = Jeu.state.objectifs
	var l := Jeu.level()
	var list: Array = o.get_or_add("niveau", [])
	var town := Ville.reachable()
	var kept := list.filter(func(g: Dictionary) -> bool:
		if g.k in EN_VILLE and not town or g.k in LE_SOIR and not g.get("fait", false):
			return false                 # la ville s'ouvre plus tard qu'avant : on ne demande pas l'impossible
		return not g.get("fait", false) or int(g.niv) >= l)
	var old: Array = o.get_or_add("avant", [])
	for g: Dictionary in list:
		if g not in kept:
			old.append(g.k)
	while old.size() > 6:
		old.pop_front()
	o["tirage"] = int(o.get("tirage", 0))
	while kept.size() < TRIALS:
		o.tirage += 1
		var r := RandomNumberGenerator.new()
		r.seed = hash("%d|%d|niveau" % [int(Jeu.home.graine), int(o.tirage)])
		var pool: Array = Db.objectifs.niveau.filter(func(x: Array) -> bool:
			return l >= int(x[3]) and x[0] not in old and x[0] not in LE_SOIR and not kept.any(func(g: Dictionary) -> bool: return g.k == x[0]) and _can(x[5]))
		if pool.is_empty():
			if old.is_empty():
				break
			old.clear()
			continue
		var x: Array = pool[r.randi_range(0, pool.size() - 1)]
		kept.append({"k": x[0], "n": amount(x, l), "de": int(Jeu.state.stats.get(x[0], 0)), "niv": l, "prix": Jeu.share(PART, 7), "or": 40 + 12 * l})
	o["niveau"] = kept


static func refresh_goals() -> void:
	## Trois petites idées pour la journée, deux pour la semaine. Rien n'est obligatoire.
	if Jeu.guest():
		return
	refresh_trials()
	var o: Dictionary = Jeu.state.objectifs
	if int(o.get("le", -1)) != Clock.today():
		o["le"] = Clock.today()
		o["jour"] = _draw(Db.objectifs.jour, 3, "jour%d" % Clock.today(), false)
	if int(o.get("sem", -1)) != week_of(Clock.today()):
		o["sem"] = week_of(Clock.today())
		o["hebdo"] = _draw(Db.objectifs.semaine, 2, "sem%d" % week_of(Clock.today()), true)


static func _draw(list: Array, n: int, tag: String, week: bool) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%s|objectifs" % [int(Jeu.home.graine), tag])
	var pool := list.filter(func(o: Array) -> bool: return Jeu.level() >= int(o[4]) and _can(NEEDS.get(o[0], "")))
	var out := []
	for k in n:
		if pool.is_empty():
			break
		var o: Array = pool.pop_at(r.randi_range(0, pool.size() - 1))
		var g := {"k": o[0], "n": r.randi_range(int(o[1]), int(o[2])), "de": int(Jeu.state.stats.get(o[0], 0))}
		if o[0] == "songes_gagnes":
			g.n = int(g.n) / 100 * 100
		if week:
			g["semaine"] = true
		out.append(g)
	return out


# --- collections -----------------------------------------------------------------------------------------------------------

static func members(id: String) -> Array:
	## Tout ce qu'une collection peut contenir.
	var types: Array = Db.collections[id].type
	if types == ["tenue"]:
		return Db.wardrobe["items"].filter(func(w: Dictionary) -> bool: return Jeu.suits(w)).map(func(w: Dictionary) -> String: return "tenue:" + String(w.id))
	return Db.items.keys().filter(func(k: String) -> bool:
		var it: Dictionary = Db.items[k]
		return it.type in types and (it.type != "plant" or it.has("fleur")) and not it.has("cache"))


static func has_member(id: String) -> bool:
	if id.begins_with("tenue:"):
		return Jeu.owns(Db.wardrobe_item(id.trim_prefix("tenue:")))
	return known(id)


static func count_of(id: String) -> Vector2i:
	## (découverts, total)
	var m := members(id)
	return Vector2i(m.filter(has_member).size(), m.size())


static func claim(id: String) -> bool:
	## Récompense d'une collection terminée, une seule fois.
	var c := count_of(id)
	if c.x < c.y or Jeu.state.succes.has("coll_" + id):
		return false
	Jeu.state.succes["coll_" + id] = Clock.today()
	var g: Dictionary = Db.collections[id].gain
	Jeu.earn(int(g.songes))
	Jeu.add_item(g.objet, 1, true)
	Jeu.gain(40)
	return true


# --- réputation ---------------------------------------------------------------------------------------------------------------

static func reputation() -> Dictionary:
	## Note du village : {points, etoiles, conseil}. Elle regarde l'île, pas le temps passé dessus.
	var w: Dictionary = Jeu.home
	var decor := {}
	var placed := 0
	for p: Dictionary in w.poses.values():
		if int(p.get("fixe", 0)) == 1:
			continue                     # mis là par le jeu, pas par le joueur
		placed += 1
		decor[p.i] = int(decor.get(p.i, 0)) + 1
	var kinds := decor.size()
	var parts := {
		"batiments": mini(130, 10 + Guide.houses() * 24),
		"habitants": mini(100, 10 + Residents.count() * 18),
		"decor": mini(120, placed) + mini(60, kinds * 2),
		"nature": mini(60, w.fleurs.size() / 5) + mini(40, w.arbres.size() / 3),
		"chemins": mini(50, Voirie.own(w) / 12) + mini(20, Monde.ponts_a_nous(w) * 10),
		"amitie": mini(100, Db.habitants.keys().reduce(func(a: int, h: String) -> int: return a + Jeu.hearts(h), 0) * 2),
		"maison": int(w.maison.niveau) * 5,
	}
	var sum := 0
	for k in parts:
		sum += parts[k]
	var tips := {
		"batiments": "Une maison de plus pour un villageois ferait sensation.", "habitants": "Invite le visiteur de la semaine à rester : il lui faudra une maison.", "decor": "Varie les décorations : bancs, lampes, statues, clôtures.",
		"nature": "Plante des fleurs et des arbres, l'île respirera mieux.", "chemins": "Des chemins bien tracés relieraient joliment les maisons.", "amitie": "Passe du temps avec les habitants, tout le monde le remarque.", "maison": "Ta maison aimerait quelques travaux.",
	}
	var full := {"batiments": 130.0, "habitants": 100.0, "decor": 180.0, "nature": 100.0, "chemins": 70.0, "amitie": 100.0, "maison": 40.0}
	var weak := "decor"
	for k in parts:
		if parts[k] / full[k] < parts[weak] / full[weak]:
			weak = k
	var stars := 1
	for t in [130, 250, 380, 520]:
		stars += 1 if sum >= t else 0
	return {"points": sum, "etoiles": stars, "conseil": tips[weak], "parts": parts}
