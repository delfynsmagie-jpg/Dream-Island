class_name Avancee
extends RefCounted
## Où en est l'histoire de l'île : niveau, outils, quêtes, succès, rencontres, collections. Elle appartient à l'île, pas
## au téléphone. L'hôte la raconte à ses amis, qui arrivent donc exactement au même moment ; et ce que chacun réussit
## est compté une seule fois, sur l'île.

const PRIVE := ["steps", "play_seconds", "days", "visiteurs", "visites"]       ## compteurs qui ne regardent que ce téléphone
const FLAGS := ["rencontre_", "emmenage_"]
const PER_MINUTE := 900                ## réussites acceptées d'un même ami en une minute


static func _shared_flag(f: String) -> bool:
	return FLAGS.any(func(p: String) -> bool: return f.begins_with(p))


static func view() -> Dictionary:
	## L'avancée de l'île, à plat : { « genre:clé » : valeur }.
	var out := {}
	if Jeu.creative():
		return out
	var s: Dictionary = Jeu.state
	out["e:"] = int(s.eclats)
	for k: String in s.stats:
		if not k in PRIVE:
			out["t:" + k] = int(s.stats[k])
	for k: String in s.flags:
		if s.flags[k] and _shared_flag(k):
			out["f:" + k] = 1
	for k: String in s.outils:
		out["o:" + k] = 1
	for k: String in s.recettes:
		out["r:" + k] = 1
	for k: String in s.styles:
		out["y:" + k] = 1
	for k: String in Guide.store():
		out["g:" + k] = int(Guide.store()[k])
	for k: String in s.succes:
		out["s:" + k] = int(s.succes[k])
	for k: String in s.quests:
		out["q:" + k] = String(s.quests[k])
	for k: String in s.friends:
		out["a:" + k] = int(s.friends[k])
	for k: String in s.seen_items:
		out["k:" + k] = 0
	for k: String in s.collection:
		out["k:" + k] = int(s.collection[k].n)
	for k: String in Vehicules.store().a:
		out["v:" + k] = int(Vehicules.store().a[k])
	if s.outfits.has(Plongee.SUIT):
		out["c:" + Plongee.SUIT] = 1
	var m := Missions.store()
	for k: String in m.histoires:
		out["m:" + k] = JSON.stringify(m.histoires[k])
	for k: String in m.demandes.liste:
		out["d:" + k] = JSON.stringify(m.demandes.liste[k])
	out["d:"] = int(m.demandes.jour)
	out["j:"] = JSON.stringify(s.objectifs)
	return out


static func clean(k: String, v: Variant) -> Variant:
	## Ce que l'hôte raconte, remis au propre sur le téléphone de l'ami.
	if k.length() < 2 or k[1] != ":":
		return null
	if k[0] in ["m", "d", "j", "q"] and v is String:
		return v if (v as String).length() < 4000 else null
	return Protocole.num(v, 0, 1 << 30) if v is int or v is float else null


static func adopt(all: Dictionary) -> void:
	## On accoste : tout ce qui raconte l'avancée devient celui de l'île. Le sac, les piécettes et les vêtements restent à soi.
	var s: Dictionary = Jeu.state
	s.eclats = 0
	for k: String in ["friends", "quests", "succes", "collection", "objectifs"]:
		s[k] = {}
	for k: String in ["outils", "recettes", "seen_items", "styles"]:
		s[k] = []
	for k: String in s.stats.keys():
		if not k in PRIVE:
			s.stats.erase(k)
	for k: String in s.flags.keys():
		if _shared_flag(k):
			s.flags.erase(k)
	s["guide"] = {}
	s["missions"] = {}
	s["vehicules"] = {"a": {}, "choix": s.get("vehicules", {}).get("choix", "")}
	s.outfits.erase(Plongee.SUIT)
	for k: String in all:
		put(k, all[k])
	s["vu_niveau"] = Jeu.level()


static func put(key: String, v: Variant) -> void:
	## Range un élément de l'avancée dans la partie d'invité. « null » : il n'existe plus.
	var s: Dictionary = Jeu.state
	var k := key.substr(2)
	match key[0]:
		"e":
			s.eclats = maxi(int(s.eclats), int(v if v != null else 0))
		"t":
			if v != null:
				s.stats[k] = maxi(int(s.stats.get(k, 0)), int(v))
		"f":
			_flag(s.flags, k, v)
		"o":
			_list(s.outils, k, v, Db.items.has(k))
		"r":
			_list(s.recettes, k, v, Db.recettes.has(k))
		"y":
			_list(s.styles, k, v, Db.styles.has(k))
		"c":
			_list(s.outfits, k, v, k == Plongee.SUIT)
		"g":
			_flag(Guide.store(), k, v)
		"s":
			_flag(s.succes, k, v)
		"q":
			_flag(s.quests, k, v)
		"a":
			if Db.habitants.has(k):
				s.friends[k] = clampi(int(v if v != null else 0), 0, 120)
		"k":
			if Db.items.has(k) and v != null:
				if not s.seen_items.has(k):
					s.seen_items.append(k)
				if int(v) > 0:
					var r: Dictionary = s.collection.get_or_add(k, {"n": 0, "j": Clock.today()})
					r["n"] = maxi(int(r.n), int(v))
		"v":
			if Db.vehicules.has(k):
				_flag(Vehicules.store().a, k, v)
		"m":
			var m: Variant = JSON.parse_string(v) if v is String else null
			if m is Dictionary and m.get("etat") is String and Db.missions.histoires.has(k):
				Missions.store().histoires[k] = _whole(m)
			else:
				Missions.store().histoires.erase(k)
		"d":
			if k == "":
				Missions.store().demandes.jour = int(v if v != null else -1)
				return
			var m: Variant = JSON.parse_string(v) if v is String else null
			if m is Dictionary and Db.habitants.has(k) and Db.items.has(m.get("objet")) and m.get("etat") is String:
				Missions.store().demandes.liste[k] = _whole(m)
			else:
				Missions.store().demandes.liste.erase(k)
		"j":
			var m: Variant = JSON.parse_string(v) if v is String else null
			if m is Dictionary:
				s.objectifs = _whole(m)


static func _whole(d: Dictionary) -> Dictionary:
	Jeu._whole_numbers(d)
	return d


static func _flag(d: Dictionary, k: String, v: Variant) -> void:
	if v == null:
		d.erase(k)
	else:
		d[k] = v


static func _list(l: Array, k: String, v: Variant, good: bool) -> void:
	if v == null:
		l.erase(k)
	elif good and not l.has(k):
		l.append(k)


static func accept(f: Dictionary, list: Array, away := false) -> int:
	## Côté hôte : ce qu'un ami vient de réussir ici. On vérifie, puis l'île s'en souvient. Renvoie combien ont compté.
	## « away » : il raconte tout ce qu'il a fait loin de l'île (la ville, un voyage) : une seule fois par arrivée, et jusqu'à trois niveaux.
	var ok := 0
	if away:
		if f.get("raconte", false):
			return 0
		f["raconte"] = true
		var left := Jeu.cost(Jeu.level()) * 3
		for x: Variant in list.slice(0, 900):
			if not x is Array or x.size() != 3 or not x[0] is String or not x[1] is String or not (x[2] is int or x[2] is float):
				continue
			if x[0] == "e":
				var give := clampi(int(x[2]), 0, left)
				left -= give
				if give > 0:
					Jeu.gain(give)
					ok += 1
			elif _one(f, x[0], x[1], int(x[2])):
				ok += 1
		return ok
	var now := Time.get_ticks_msec()
	if now > int(f.get("ex_fin", 0)):
		f["ex_fin"] = now + 60000
		f["ex_n"] = 0
		f["ex_e"] = 0
	for x: Variant in list:
		if not x is Array or x.size() != 3 or not x[0] is String or not x[1] is String or not (x[2] is int or x[2] is float):
			continue
		f.ex_n = int(f.ex_n) + 1
		if int(f.ex_n) > PER_MINUTE:
			return ok
		if _one(f, x[0], x[1], int(x[2])):
			ok += 1
	return ok


static func _one(f: Dictionary, genre: String, k: String, n: int) -> bool:
	var s: Dictionary = Jeu.state
	match genre:
		"t":
			if k in PRIVE or not k in counters() or n < 1:
				return false
			Jeu.stat(k, mini(n, 5000 if k == "songes_gagnes" else 60))
		"e":
			# une quête rendue rapporte une petite part du niveau : la limite suit
			var give := clampi(n, 0, mini(Jeu.share(0.08, 60), Jeu.share(0.6, 900) - int(f.ex_e)))
			f.ex_e = int(f.ex_e) + give
			if give <= 0:
				return false
			Jeu.gain(give)
		"f":
			if not k.begins_with("rencontre_") or not Db.habitants.has(k.trim_prefix("rencontre_")) or Habitants.state(k.trim_prefix("rencontre_")) == "" or Jeu.flag(k):
				return false
			Jeu.set_flag(k)
		"o":
			if not Db.items.has(k) or Db.items[k].type != "outil" or s.outils.has(k):
				return false
			s.outils.append(k)
			Jeu.inventory_changed.emit()
		"r":
			if not Db.recettes.has(k) or s.recettes.has(k):
				return false
			s.recettes.append(k)
		"k":
			if not Db.items.has(k):
				return false
			Jeu.discover(k, 0.0, clampi(n, 1, 20))
		"a":
			if not Db.habitants.has(k):
				return false
			Jeu.state.friends[k] = clampi(Jeu.friendship(k) + clampi(n, -10, 14), 0, Jeu.hearts_max() * 20)
		"v":
			if not Db.vehicules.has(k):
				return false
			Vehicules.store().a[k] = clampi(n, 0, 11)
		"c":
			if k != Plongee.SUIT or s.outfits.has(k):
				return false
			s.outfits.append(k)
		"d":
			if not Db.items.has(k) or not Musee.KINDS.has(Db.items[k].type) or s.musee.has(k):
				return false
			s.musee[k] = Clock.today()
		"i":
			if int(f.get("droit", 3 if Salon.on() else 1)) < Protocole.Droit.CONSTRUIRE or not Db.items.has(k) or not Db.items[k].type in Jeu.TO_RESERVE and not Salon.on():
				return false
			Jeu.add_stock(k, clampi(n, -99 if Salon.on() else 1, 99 if Salon.on() else 40))
			Jeu.inventory_changed.emit()
		"m":
			return _mission(k, n)
		"q":
			# l'histoire de l'île avance, jamais elle ne recule
			var steps: Array = ETAPES.get(k, [])
			if n < 0 or n >= steps.size() or n <= steps.find(Jeu.quest(k)):
				return false
			Jeu.state.quests[k] = steps[n]
			Jeu.flag_changed.emit("quest:" + k)
		"z":
			if not Db.evenements.has(k):
				return false
			s.calendrier.get_or_add("reussies", {})[k] = Clock.today()
		_:
			return false
	return true


const ETAPES := {"pierre": ["", "coquillages", "pomme", "toucher", "reveillee", "finie"]}      ## les histoires de l'île, dans l'ordre


static func _mission(id: String, n: int) -> bool:
	## Une histoire ou un service accepté (1), puis rendu (2) par un ami.
	var m := Missions.store()
	if id.begins_with("jour_"):
		var d: Dictionary = m.demandes.liste.get(id.trim_prefix("jour_"), {})
		if n == 1 and d.get("etat") == "libre":
			d["etat"] = "active"
			return true
		if n == 2 and d.get("etat") == "active":
			d["etat"] = "faite"
			return true
		return false
	if n == 1 and Missions.offered(String(Db.missions.histoires.get(id, {}).get("who", ""))) == id:
		var since := {}
		var g := Missions.goal_of(id)
		if g.has("compte"):
			since[g.compte[0]] = int(Jeu.state.stats.get(g.compte[0], 0))
		m.histoires[id] = {"etat": "active", "depuis": since, "jour": Clock.today()}
		return true
	if n == 2 and m.histoires.get(id, {}).get("etat", "") == "active":
		m.histoires[id].etat = "finie"
		return true
	return false


static var _counters := {}


static func counters() -> Dictionary:
	## Les compteurs qui existent vraiment dans le jeu : succès, idées du jour, histoires et étapes des chapitres.
	if _counters.is_empty():
		for id: String in Db.succes:
			if String(Db.succes[id].mesure).begins_with("stat:"):
				_counters[String(Db.succes[id].mesure).get_slice(":", 1)] = true
		for o: Array in Db.objectifs.jour + Db.objectifs.semaine + Db.objectifs.niveau:
			_counters[o[0]] = true
		for k: String in Missions.LABELS:
			_counters[k] = true
		for k: String in ["dessins_portes", "dessins_murs", "passages", "secrets_grotte", "prismes", "coffres", "oeuf_trouve", "chaleurs", "larmes", "compagnons", "gateries", "betes", "calins", "poussins", "oeufs_dores", "accueil_poule", "accueil_mouton", "bois", "roches", "vendus", "achats_boutique", "poses", "roule", "poissons", "achats_port", "achats_couture", "tenues", "insectes", "fouilles", "achats_jardinerie", "nage", "plongees", "semis", "arrosages", "transformes", "recoltes",
				"achats_atelier", "achats_cafe", "plats", "danses", "parties", "livres", "modelages", "voyages", "trous", "fossiles", "dons", "songes_gagnes", "talks", "picked", "gifts", "demandes", "histoires", "vehicules", "recettes", "fabriques", "objectifs", "sorties_garage"]:
			_counters[k] = true
		# le Monde des Nuages et la dernière fête : ce qui est réveillé, donné ou posé sur la table l'est pour tout le monde
		for k: String in ["nuages", "grand_soleil", "ilot_oublie", "pierre_ciel", "longue_vue_ciel", "bonds_ciel", "gouttes_ciel", "invitations", "grande_nuit"]:
			_counters[k] = true
		for k: String in Db.feuilletons.histoires:
			_counters["conte_" + k] = true
		_counters["brouille_pas"] = true
		# les nouveautés de l'île, qui ont chacune leur chapitre
		for k: String in ["telephone", "appels", "photos", "balancoires", "figures_skate", "glissades", "bornes", "atours_compagnons", "concours_betes", "balades_ballon", "sauts_parachute", "poneys", "petits", "visites_fosse", "fosses_completes", "matchs", "matchs_gagnes", "ballons_or", "tirs_or", "buts_or", "combats_colosse", "services_maison", "clients_servis", "mangeoires", "sauvages"]:
			_counters[k] = true
		for k: String in Nuages.SOLEILS:
			_counters["reveil_" + k] = true
		for k: String in Nuages.OFFRANDE:
			_counters["don_" + k] = true
		for k: String in Db.items:
			if Db.items[k].type == "plat":
				_counters["table_" + k] = true
		# les chapitres : une étape franchie par l'un l'est pour toute l'île (voir Guide.ok, l'essai t_compteurs vérifie qu'il n'en manque pas)
		for k: String in ["panneau", "nuits", "piecettes_minuit", "piste", "elans", "achats_piste", "courses_voiture", "courses_moto", "derapages", "figures", "beaux_concerts", "rangs_metiers", "recres_amis", "roue", "fete_ville", "invite_ville", "coffres_mer", "macareux", "dauphins"]:
			_counters[k] = true
		for k: String in ["service", "bouquets", "tournee"]:
			_counters["metier_" + k] = true
		# le marché, l'or, l'îlot aux énigmes, les maisons de défis, l'aéroport et le quai
		for k: String in ["etals", "achats_marche", "achats_cargo", "pepites", "outils_or", "coffres_enigmes", "epreuve_course", "epreuve_question", "epreuve_symbole", "parcours", "combats_gagnes", "barons",
				"vol_anneaux", "vol_colis", "vol_ballons", "etoiles_vol", "vols", "appareils", "geants_peches",
				"sauts_mer", "abysses", "abysse_prises", "abysses_fond", "perles_noires", "coffres_epave", "temples", "bernards", "bernards_0", "bernards_1"]:
			_counters[k] = true
		for k: String in Recre.JEUX:
			_counters["gagne_" + k] = true
			_counters["recre_" + k] = true
		for k: String in ["labyrinthes", "labyrinthe_0", "labyrinthe_1", "labyrinthe_2", "lots_bazar", "achats_bazar", "ventes_bazar"]:
			_counters[k] = true
		for k: String in Guide.EN_VILLE:
			_counters["achats_" + k] = true
		for k: String in Large.plan().ilots:
			_counters["ilot_" + k] = true
	return _counters


static func unlock(s: Dictionary) -> void:
	## Île créative : tout est déjà appris, rencontré et gagné.
	s.eclats = Jeu.threshold(Jeu.LEVEL_ALL)
	s["vu_niveau"] = Jeu.LEVEL_ALL
	s.songes = maxi(int(s.songes), 9999)
	s.quests["pierre"] = "finie"
	for f: String in ["rencontre_aubin", "tutoriel", "premieres_graines", "saut_montre", "saut_falaise"]:
		s.flags[f] = true
	for w: String in Db.habitants:
		s.flags["rencontre_" + w] = true
		s.flags["emmenage_" + w] = true
	for id: String in Db.items:
		if Db.items[id].type == "outil" and not s.outils.has(id):
			s.outils.append(id)
	s.recettes = Db.recettes.keys()
	s.styles = Db.styles.keys()
	for w: Dictionary in Db.wardrobe["items"]:
		if not s.outfits.has(w.id):
			s.outfits.append(w.id)
	var v: Dictionary = s.get_or_add("vehicules", {"a": {}, "choix": ""})
	for k: String in Db.vehicules:
		if not v.a.has(k):
			v.a[k] = 0
