class_name Quetes
extends RefCounted
## Tout ce qu'il y a à faire, au même endroit : l'histoire d'Aubin, le chapitre en cours, les chantiers, les services
## promis, les maisons à bâtir, la sienne et le prochain niveau. Chaque quête sait dire ce qu'il manque pour la suivante.
## Une quête se nomme « genre:nom » : pierre, pas:hache, bat:musee, travaux:boutique, maison:3, mission:grisou_1, parler:grisou, niveau,
## idee:0 (les petites idées du jour et de la semaine), finie:grisou_1 et finie:conte_noces (les histoires vécues).


const ORDRE := ["boutique", "port", "couture", "musee", "mairie", "garage", "jardinerie", "atelier", "cafe", "salle_fetes", "loisirs", "grotte", "bibliotheque", "gare", "kiosque", "grand_port", "galerie", "pension", "aeroport", "quai_cargo", "remise"]


static func todo() -> Array:
	## Quêtes ouvertes, de la plus utile à la plus lointaine.
	var out := []
	if Jeu.creative():
		return out
	if Jeu.quest("pierre") in ["coquillages", "pomme", "toucher", "reveillee"]:
		out.append("pierre")
	elif not Jeu.flag("rencontre_aubin"):
		out.append("rencontre")
		return out
	# le chapitre en cours : son étape d'abord, puis les autres étapes que l'on peut faire dans l'ordre que l'on veut
	var step := Guide.next()
	var later := []                      # celles qui n'attendent qu'un niveau passent après les quêtes de niveau
	if step != "":
		var chapter := [step]
		for s: String in Guide.CHAPITRES[Guide.chapter_of(step)][4]:
			if s != step and not Guide.store().has(s):
				chapter.append(s)
		for s: String in chapter:
			(later if Guide.waits(s) or Guide.asleep(s) else out).append("pas:" + s)
		# et ce que le prochain niveau apportera, pour donner envie
		var soon := Guide.soon()
		if soon != "" and "pas:" + soon not in later:
			later.append("pas:" + soon)
	for g: Dictionary in Progres.trials():
		if not g.get("fait", false):
			out.append("defi:" + String(g.k))
	out.append_array(later)
	for w: Dictionary in Ouvrages.current():
		out.append("travaux:" + String(w.id))
	for id: String in Missions.active():
		out.append("mission:" + id)
	var tale := Feuilleton.current()
	if tale != "":
		out.append("conte:" + tale)
	for who: String in Db.habitants:
		if Missions.status(who) == "propose":
			out.append("parler:" + who)
	for w: String in Residents.homeless():
		out.append("bat:" + String(Db.habitants[w].lieu))
	var l := int(Jeu.home.maison.niveau) + 1
	if l < Plans.TRAVAUX.size() and not Jeu.home.maison.has("travaux") and step != "maison":
		out.append("maison:%d" % l)
	out.append("niveau:%d" % (Jeu.level() + 1))
	return out


static func finished() -> Array:
	## Les histoires que l'on a vécues jusqu'au bout : celles des habitants, puis celles entre voisins.
	return Missions.done().map(func(id: String) -> String: return "finie:" + id) + Db.feuilletons.histoires.keys().filter(Feuilleton.over).map(func(id: String) -> String: return "finie:conte_" + id)


static func shops() -> Array:
	## Magasins et lieux publics, dans l'ordre où l'aventure les fait découvrir.
	return ORDRE.filter(func(b: String) -> bool: return built(b))


static func built(b: String) -> bool:
	return Jeu.home.batiments.values().any(func(o: Dictionary) -> bool: return o.b == b)


# --- suivre une quête à l'écran --------------------------------------------------------------------------------

static func followed() -> String:
	## Quête choisie par le joueur, « » si elle est finie ou s'il laisse le jeu choisir.
	var id: String = Jeu.state.get("suivi", "")
	return id if id != "" and open_(id) else ""


static func follow(id: String) -> void:
	Jeu.state["suivi"] = id


static func open_(id: String) -> bool:
	## Cette quête a-t-elle encore un sens ?
	var k := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"bat":
			return Db.batiments.has(k) and not built(k)
		"pas":
			return Guide.PAS.has(k) and not Guide.store().has(k)
		"maison":
			return int(k) > int(Jeu.home.maison.niveau) and not Jeu.home.maison.has("travaux")
		"mission":
			return k in Missions.active()
		"niveau":
			return int(k) > Jeu.level()
		"defi":
			var g := Progres.trial(k)
			return not g.is_empty() and not g.get("fait", false)
		"conte":
			return Feuilleton.current() == k
	return id in todo()


static func main_one() -> String:
	## Quête principale : celle que l'on a choisie, sinon la suite naturelle.
	var f := followed()
	if f != "":
		return f
	for id: String in todo():
		if id.get_slice(":", 0) in ["rencontre", "pierre", "pas", "defi", "bat", "maison", "niveau"]:
			return id
	return ""


static func plays_in_town(id: String) -> bool:
	## Cette quête se fait-elle à Belle-Étoile, maintenant ?
	var k := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"pas":
			return Guide.PAS.has(k) and k != "paquebot" and String(Guide.PAS[k][3]) == "grand_port" and not Guide.waits(k) and not Guide.asleep(k)
		"defi":
			return OU.get(k, "") == "grand_port" and k != "villes"
		"mission", "parler":
			var who := Missions.who_of(k) if id.begins_with("mission:") else k
			return Citadins.is_one(who) and not Citadins.on_island(who)
	return false


static func in_town_one() -> String:
	## À Belle-Étoile : la quête que l'on suit si elle s'y joue, sinon la première qui s'y joue. « » : aucune.
	if not Settings.get_v("guide") and followed() == "":
		return ""
	for id: String in [main_one()] + todo():
		if plays_in_town(id):
			return id
	return ""


static func away_goal() -> Dictionary:
	## Loin de l'île, sans rien à faire sur place : la quête qui attend à la maison, et on le dit.
	var out := goal()
	var id := main_one()
	var k := id.get_slice(":", 1)
	var where := ""
	match id.get_slice(":", 0):
		"pas":
			where = String(Guide.PAS[k][3]) if Guide.PAS[k][3] != "" else String(PRES.get(k, "partout"))
		"defi":
			where = OU.get(k, "partout")
	if out.t != "" and where != "partout" and not where.begins_with("pres:") and not where.begins_with("cime:"):
		out["sur"] = "Sur ton île"
	return out


static func goal(which := "") -> Dictionary:
	## Rappel à l'écran : {t, besoins, note, plus}. « plus » est le service promis le plus avancé.
	var id := main_one() if which == "" else which
	if id == "" or not Settings.get_v("guide") and followed() == "" and id not in ["pierre", "rencontre"]:
		return {"t": "", "besoins": [], "plus": Missions.goal_text()}
	var q := info(id)
	var out := {"t": q.court if q.has("court") else q.nom, "besoins": q.besoins, "plus": ""}
	if id.begins_with("pas:"):
		var c := Guide.chapter_of(id.trim_prefix("pas:"))
		out["sur"] = "Chapitre %d  ·  %d / %d" % [c + 1, Guide.chapter_done(c), Guide.CHAPITRES[c][4].size()]
	if not id.begins_with("mission:"):
		out.plus = Missions.goal_text()
	if id.begins_with("bat:") or id.begins_with("pas:"):
		if not q.besoins.is_empty() and Besoins.ready_(q.besoins) and not q.besoins.any(func(r: Dictionary) -> bool: return r.get("compte", false)):
			out["note"] = "Tu as tout ce qu'il faut !"
		if id.begins_with("pas:") and Guide.asleep(id.trim_prefix("pas:")):
			out["note"] = "Rendez-vous à %d h" % int(Guide.hours_of(id.trim_prefix("pas:"))[0])
	return out


# --- fiche d'une quête --------------------------------------------------------------------------------------------

static func info(id: String) -> Dictionary:
	## {tex, teinte, nom, court, sous, desc, besoins, gain, fait}
	var k := id.get_slice(":", 1)
	var q := {"tex": Style.icon("quete"), "teinte": Style.LAVANDE, "nom": "", "sous": "", "desc": "", "besoins": [], "gain": [], "fait": false}
	match id.get_slice(":", 0):
		"rencontre":
			q.merge({"tex": CourrierPanel.face("aubin"), "nom": "Rencontrer Aubin", "desc": "Quelqu'un campe à l'est, de l'autre côté du pont. Va lui dire bonjour.", "sous": "Pour commencer"}, true)
		"pierre":
			q.merge({"tex": CourrierPanel.face("aubin"), "nom": stone(), "sous": "L'histoire d'Aubin", "desc": "La Pierre d'aube dort en haut de la falaise du nord. Aubin sait comment la réveiller."}, true)
			if Jeu.quest("pierre") == "coquillages":
				q.besoins = [{"id": "coquillages", "tex": Db.icon("coquillage_spirale"), "nom": "Coquillages", "a": mini(3, Dialogue.count_like("coquillage_*")), "n": 3, "teinte": Color.WHITE}]
		"pas":
			var p: Array = Guide.PAS[k]
			var at := Guide.chapter_of(k)
			q.merge({"tex": Guide.icon_of(k), "nom": p[0], "desc": p[1], "sous": "Chapitre %d : %s" % [at + 1, Guide.CHAPITRES[at][1]], "fait": Guide.store().has(k),
				"gain": [[Style.icon("songe"), Besoins.coins(Guide.SONGES), true, Besoins.OR], [Style.icon("etoile"), "%d éclats" % Jeu.share(0.04, Guide.ECLATS)]]}, true)
			q.teinte = Style.tint_of(q.tex)
			q.besoins = step_needs(k)
			if Guide.asleep(k) and not q.fait:
				q.sous += "  ·  %sà partir de %d h" % [Marchands.when() if k in ["etal", "achat_marche"] else "", int(Guide.hours_of(k)[0])]
		"chapitre":
			var c: Array = Guide.CHAPITRES[int(k)]
			var n := Guide.chapter_done(int(k))
			var list := PackedStringArray()
			for p: String in c[4]:
				list.append(String(Guide.PAS[p][0]) + (" : fait" if Guide.store().has(p) else ""))
			q.merge({"tex": Style.icon(c[2]), "teinte": Style.LAVANDE if n < c[4].size() else Style.MENTHE, "nom": "Chapitre %d : %s" % [int(k) + 1, c[1]], "sous": "%d étape%s sur %d" % [n, "s" if n > 1 else "", c[4].size()], "fait": n == c[4].size(), "desc": "\n".join(list),
				"gain": [[Style.icon("songe"), Besoins.coins(Guide.BONUS), true, Besoins.OR], [Style.icon("etoile"), "%d éclats" % Jeu.share(0.05, Guide.ECLATS_FIN)], [Db.icon(c[3][0]), "Cadeau : " + Db.item_name(c[3][0]).to_lower() + (" ×%d" % int(c[3][1]) if int(c[3][1]) > 1 else "")]]}, true)
		"bat":
			var b: Dictionary = Plans.cost(k)
			var who: String = Db.batiments[k].tenancier
			q.merge({"tex": Db.icon("bat_" + k), "teinte": Color.WHITE, "nom": "Bâtir la maison %s" % Style.de(Db.habitants[who].nom), "sous": "À demander à la mairie", "besoins": Besoins.rows(b), "fait": built(k),
				"desc": "%s a fait ses cartons. Va voir Aubin à la mairie, de 7 h à 22 h, choisis « Je voudrais bâtir une maison », puis l'endroit." % Db.habitants[who].nom,
				"gain": [[Style.icon("chrono"), "Durée des travaux : %s" % Ouvrages.text(Ouvrages.seconds_for(b))]]}, true)
		"lieu":
			var d: Dictionary = Db.batiments[k]
			var h: Array = d.get("heures", [0, 24])
			var now := is_open(k)
			q.merge({"tex": Db.icon("bat_" + k), "teinte": Color.WHITE, "nom": d.nom, "sous": "Ouvert" if now else ("Fermé pour l'instant" if k != "grotte" else "À partir du niveau %d" % int(Db.cles.grotte)), "ouvert": now, "desc": d.desc, "horaire": "À toute heure" if int(h[0]) == 0 and int(h[1]) == 24 else "De %d h à %s" % [int(h[0]), "minuit" if int(h[1]) == 24 else "%d h" % int(h[1])]}, true)
			if d.get("tenancier", "") != "":
				q["qui"] = d.tenancier
		"travaux":
			for w: Dictionary in Ouvrages.current():
				if w.id == k:
					q.merge({"tex": w.tex, "teinte": Style.tint_of(w.tex), "nom": w.nom, "sous": "Encore %s" % Ouvrages.text(w.reste), "desc": "Les travaux avancent tout seuls, même quand le jeu est fermé. " + Ouvrages.DORMIR, "reste": w.reste, "dur": w.dur, "prix": Ouvrages.rush_price(w), "at": w.at}, true)
		"maison":
			var t: Dictionary = Plans.TRAVAUX[int(k)]
			q.merge({"tex": Style.icon("maison"), "teinte": Style.CORAIL, "nom": "Agrandir ta maison : %s" % String(t.nom).to_lower(), "sous": "Ta maison", "besoins": Besoins.rows(t),
				"desc": "Va voir Aubin à la mairie, de 7 h à 22 h, et choisis « Je voudrais agrandir ma maison ».",
				"gain": [[Style.icon("chrono"), "Durée des travaux : %s" % Ouvrages.text(Ouvrages.seconds_for(t))]]}, true)
		"mission":
			if k not in Missions.active():
				return q
			var who := Missions.who_of(k)
			var ok := Missions.ready_(k)
			var late := Missions.opens_at(who)
			var back := "Tout est prêt : retourne voir %s%s." % [Db.habitants[who].nom, Missions.where_is(who)] if late < 0 else "Tout est prêt. C'est fermé pour l'instant : %s t'attend%s à partir de %d h." % [Db.habitants[who].nom, Missions.where_is(who), late]
			q.merge({"tex": CourrierPanel.face(who), "teinte": Color.WHITE, "nom": "%s : %s" % [Db.habitants[who].nom, Style.low(Missions.title(k))], "sous": "Service promis", "besoins": mission_needs(k),
				"desc": back if ok else "Rien ne presse. %s attendra le temps qu'il faut." % Db.habitants[who].nom}, true)
			var g := Missions.gain_of(k)
			if int(g.get("songes", 0)) > 0:
				q.gain.append([Style.icon("songe"), Besoins.coins(int(g.songes)), true, Besoins.OR])
			if g.has("objet"):
				q.gain.append([Db.icon(g.objet), Db.item_name(g.objet)])
		"defi":
			var g := Progres.trial(k)
			if g.is_empty():
				return q
			q.merge({"tex": Progres.picture_of(g), "nom": Progres.text_of(g), "sous": "Quête du niveau %d" % int(g.niv), "fait": g.get("fait", false), "desc": "Les trois quêtes du niveau rapportent à elles seules la moitié des éclats qu'il faut. Prends ton temps : elles t'attendent.",
				"besoins": [_count("defi", "etoile", "Avancée", Progres.progress(g), int(g.n))],
				"gain": [[Style.icon("etoile"), "%d éclats" % int(g.prix)], [Style.icon("songe"), Besoins.coins(int(g.or)), true, Besoins.OR]]}, true)
			q.teinte = Style.tint_of(q.tex)
			q.besoins[0].tex = q.tex
		"conte":
			if Feuilleton.current() != k:
				return q
			var h := Feuilleton.story(k)
			var s := Feuilleton.step(k)
			var who: String = s.get("qui", h.qui[0])
			var late := Missions.opens_at(who) if s.has("qui") else -1
			var where := "" if not s.has("qui") else " %s se trouve%s%s." % [Db.habitants[who].nom, Missions.where_is(who) if Missions.where_is(who) != "" else " dehors, sur l'île", ", mais c'est fermé pour l'instant : reviens à partir de %d h" % late if late >= 0 else ""]
			q.merge({"tex": CourrierPanel.face(who) if s.has("qui") else Style.icon(h.icone), "teinte": Color.WHITE if s.has("qui") else Style.CORAIL, "nom": h.titre, "court": s.t, "desc": "%s.%s" % [s.t, where], "sous": "Histoire entre voisins  ·  %d / %d" % [Feuilleton.done_steps(k), (h.etapes as Array).size()],
				"gain": [[Style.icon("songe"), Besoins.coins(int(h.gain.songes)), true, Besoins.OR]] + ([[Db.icon(h.gain.objet), Db.item_name(h.gain.objet)]] if h.gain.has("objet") else [])}, true)
			for i: String in s.get("quoi", {}):
				q.besoins.append({"id": i, "tex": Db.icon(i) if not i.begins_with("@") else Style.icon(Missions.ICONES.get(i, "pomme")), "nom": Missions.MOTS.get(i, Db.item_name(i) if not i.begins_with("@") else i), "a": mini(Jeu.total(i), int(s.quoi[i])), "n": int(s.quoi[i]), "teinte": Color.WHITE})
		"idee":
			var g: Dictionary = Progres.goals()[int(k)]
			var week: bool = g.get("semaine", false)
			var over: bool = g.get("fait", false)
			var drawn := Db.items.has(Progres.icon_of(g))      # un objet garde ses couleurs
			q.merge({"tex": Progres.picture_of(g), "teinte": Color.WHITE if drawn else (Style.MENTHE if over else (Style.LAVANDE if week else Style.CORAIL)), "nom": Progres.text_of(g), "sous": "Cette semaine" if week else "Aujourd'hui", "fait": over,
				"desc": "C'est fait ! Bravo." if over else "Une simple idée, si le cœur t'en dit. Demain, il y en aura d'autres.",
				"besoins": [_count("idee", "chrono", "Avancée", int(g.n) if over else Progres.progress(g), int(g.n))], "gain": [[Style.icon("songe"), Besoins.coins(350 if week else 70), true, Besoins.OR]]}, true)
		"finie":
			if k.begins_with("conte_"):
				var h := Feuilleton.story(k.trim_prefix("conte_"))
				q.merge({"tex": Style.icon(h.icone), "teinte": Style.CORAIL, "nom": h.titre, "sous": "Histoire entre voisins", "fait": true, "desc": "C'est fini, et bien fini. Un beau souvenir."}, true)
			else:
				var who := Missions.who_of(k)
				q.merge({"tex": CourrierPanel.face(who), "teinte": Color.WHITE, "nom": Missions.title(k), "sous": Db.habitants[who].nom, "fait": true, "desc": "C'est fini, et bien fini. Un beau souvenir."}, true)
		"parler":
			var late := Missions.opens_at(k)
			var go := "Va lui parler%s et choisis « Je peux aider ? ». Il y a une récompense à la clé." % Missions.where_is(k) if late < 0 else "C'est fermé pour l'instant. Va lui parler%s à partir de %d h, et choisis « Je peux aider ? »." % [Missions.where_is(k), late]
			q.merge({"tex": CourrierPanel.face(k), "teinte": Color.WHITE, "nom": "%s a quelque chose à te demander" % Db.habitants[k].nom, "sous": "Un habitant t'attend", "desc": go}, true)
		"niveau":
			var l := int(k)
			var a := Jeu.threshold(l - 1)
			var gains := PackedStringArray()
			for g: Dictionary in Progres.gains_of(l):
				gains.append(g.t)
			q.merge({"tex": Style.icon("etoile"), "teinte": Color("#f2b33d"), "nom": "Passer au niveau %d" % l, "sous": Progres.title_of(l), "desc": "Les quêtes du niveau en donnent la moitié. Le reste vient de tout ce que tu fais : ramasser, pêcher, construire, rendre service.\n\n%s." % ". ".join(gains),
				"besoins": [{"id": "eclats", "tex": Style.icon("etoile"), "nom": "Éclats", "a": clampi(int(Jeu.state.eclats) - a, 0, Jeu.threshold(l) - a), "n": Jeu.threshold(l) - a, "teinte": Color("#f2b33d")}]}, true)
	return q


static func is_open(b: String) -> bool:
	if b == "grotte" and not Cavernes.reached():
		return false
	var h: Array = Db.batiments[b].get("heures", [0, 24])
	return Clock.is_between(float(h[0]), float(h[1]) if int(h[1]) < 24 else 24.0)


static func stone() -> String:
	match Jeu.quest("pierre"):
		"coquillages":
			var n := mini(3, Dialogue.count_like("coquillage_*"))
			return "Trouver 3 coquillages sur la plage" if n < 3 else "Apporter les coquillages à Aubin"
		"pomme":
			return "Secouer un pommier pour faire tomber une pomme" if Jeu.count("pomme") == 0 else "Apporter la pomme d'étoile à Aubin"
		"toucher":
			return "Toucher l'étoile en haut de la falaise (chemin de l'ouest)"
		"reveillee":
			return "Annoncer la nouvelle à Aubin"
	return ""


static func step_needs(k: String) -> Array:
	## Ce que demande une étape, et ce que l'on a déjà.
	if Guide.store().has(k):
		return []
	if Guide.waits(k) and k != "voyage":
		return Besoins.rows({"niv": Guide.level_of(k)})
	match k:
		"hache", "pioche", "canne", "filet", "pelle":
			return Besoins.rows({"mat": Db.recettes[k].mat})
		"bois":
			return Besoins.rows({"outil": "hache"})
		"roche":
			return Besoins.rows({"outil": "pioche"})
		"poisson":
			return Besoins.rows({"outil": "canne"})
		"insecte":
			return Besoins.rows({"outil": "filet"})
		"fouille":
			return Besoins.rows({"outil": "pelle"})
		"vendre":
			return [_count("vendu", "vendre", "Vendus", Guide._stat("vendus"), 3)]
		"rouler":
			return [_count("roule", "trottinette", "Mètres", Guide._stat("roule"), 200)]
		"don":
			return [_count("don", "musee", "Pièces offertes", Jeu.state.musee.size(), 5)]
		"meubler":
			return [_count("meuble", "meuble", "Meubles posés", Guide.furnished(), 3)]
		"trois_voisins":
			return [_count("voisins", "tete", "Villageois logés", Guide.houses(), 3)]
		"meuble", "vetement", "graine", "gouter", "materiau", "achat_port":
			return cheapest({"meuble": "boutique", "vetement": "couture", "graine": "jardinerie", "gouter": "cafe", "materiau": "atelier", "achat_port": "port"}[k])
		"vehicule":
			var best := {}
			for v: String in Vehicules.sold():
				if best.is_empty() or int(Db.vehicules[v].prix) < int(best.prix):
					best = {"prix": int(Db.vehicules[v].prix), "niv": int(Db.vehicules[v].niv)}
			return Besoins.rows(best)
		"maison":
			return Besoins.rows(Plans.TRAVAUX[2])
		"remise", "cabane", "skatepark", "piscine", "montgolfiere", "ecurie", "restaurant", "reserve", "aeroport", "quai_cargo":
			return Besoins.rows(Db.batiments[k])
		"salle_jeux":
			var want := int(Plans.PIECES.arcade.niveau)
			return [_count("agrandi", "maison", "Agrandissements", int(Jeu.home.maison.niveau) - 1, want - 1)] + Besoins.rows(Plans.TRAVAUX[mini(int(Jeu.home.maison.niveau) + 1, Plans.TRAVAUX.size() - 1)])
		"figures_skate":
			return [_count("figures", "etoile", "Figures", Guide._stat("figures_skate"), 10)]
		"vingt_clients":
			return [_count("clients", "medaille", "Clients servis", Guide._stat("clients_servis"), 20)]
		"trois_sauvages":
			return [_count("sauvages", "oeil", "Animaux arrivés", maxi(Guide._stat("sauvages"), Reserve.here().size()), 3)]
		"engin_deux":
			return Besoins.rows({"prix": int(Db.vehicules.tandem.prix), "niv": int(Db.vehicules.tandem.niv)})
		"maison_voisin":
			return Besoins.rows(Plans.MAISONS[0])
		"combinaison":
			return Besoins.rows({"prix": int(Db.wardrobe_item(Plongee.SUIT).prix)})
		"nager":
			return [_count("nage", "nager", "Mètres à la nage", int(Jeu.state.stats.get("nage", 0)), 60)]
		"prises_abysses":
			return [_count("abysse_prises", "cristal", "Trouvailles du fond", int(Jeu.state.stats.get("abysse_prises", 0)), 10)]
		"equipement":
			return Besoins.rows({"prix": int(Db.wardrobe_item(Abysses.BOUTEILLES[0]).prix)})
		"plonger":
			return [_count("plongees", "goutte", "Plongées", int(Jeu.state.stats.get("plongees", 0)), 3)]
		"parcelle":
			var out := Besoins.rows({"niv": int(Db.cles.potager)})
			if Jeu.open("potager") and Jeu.stock.keys().filter(Potager.is_plot).is_empty():
				out.append_array(Besoins.rows({"prix": Db.price("parcelle_1")}))
			return out
		"semer":
			return Besoins.rows({"niv": int(Db.cles.potager)})
		"arroser":
			return Besoins.rows({"outil": "arrosoir"})
		"deux_parcelles":
			return [_count("parcelles", "champ", "Parcelles posées", Potager.plots().size(), 2)]
		"cinq_cultures":
			return [_count("cultures", "panier", "Légumes récoltés", Guide.crops_known(), 5)]
		"table_jardin":
			return Besoins.rows({"prix": Db.price("table_jardinier"), "niv": int(Db.items.table_jardinier.niv)}) if Jeu.in_stock("table_jardinier") == 0 else []
		"pont":
			return Besoins.rows(Terrain.PONTS.pont_bois)
		"cuisiner":
			var out := Besoins.rows({"niv": int(Db.cles.cuisine)})
			if int(Jeu.home.maison.niveau) < 3:
				out.append(_count("cuisine", "manger", "Cuisine", 0, 1))
			elif not Plans.stove():
				# il l'a rangée ou vendue : la poser suffit, sinon la boutique en vend
				var one := Jeu.in_stock("cuisiniere")
				out.append({"id": "cuisiniere", "tex": Db.icon("cuisiniere"), "nom": "Cuisinière à poser", "a": 0, "n": 1, "teinte": Color.WHITE, "compte": true})
				if one == 0:
					out.append_array(Besoins.rows({"prix": Db.price("cuisiniere"), "niv": int(Db.items.cuisiniere.niv)}))
			return out
		"voyage":
			return Besoins.rows({"niv": int(Db.cles.voyages), "mat": {"perle_reve": 1}} if Guide.waits("voyage") else {"mat": {"perle_reve": 1}})
		"citadins":
			return [_count("citadins", "tete", "Citadins rencontrés", Guide.townsfolk_met(), 3)]
		"deux_coeurs":
			var p: int = Compagnons.all().reduce(func(m: int, x: Dictionary) -> int: return maxi(m, int(x.a)), 0)
			return [_count("coeurs", "coeur", "Amitié", p, int(Db.betes.coeurs[1]))]
		"panier":
			return [] if Jeu.in_stock("panier_compagnon") > 0 else Besoins.rows({"mat": Db.recettes.panier_compagnon.mat})
		"poulailler", "bergerie", "ruche":
			if Jeu.stock.keys().any(func(i: String) -> bool: return Ferme.home_info(i).get("espece", "") == {"poulailler": "poule", "bergerie": "mouton", "ruche": "abeille"}[k]):
				return []
			return Besoins.rows({"mat": Db.recettes[k].mat})
		"premiere_poule", "premier_mouton":
			return Besoins.rows({"prix": Ferme.price("poule" if k == "premiere_poule" else "mouton")})
		"cinq_oeufs":
			return [_count("oeufs", "oeuf", "Œufs ramassés", Guide._stat("oeufs"), 5)]
		"fleurs_ruche":
			return [_count("fleurs", "fleur", "Fleurs autour", Guide.hive_flowers(), Guide.HIVE_FLOWERS)]
		"trois_braseros":
			return [_count("braseros", "braise", "Braseros rallumés", Cimes.lit("volcan"), Cimes.CLES)]
		"trois_cloches":
			return [_count("cloches", "cloche", "Cloches libérées", Cimes.lit("froid"), Cimes.CLES)]
		"quiz_escarbille", "quiz_gresil":
			return [_count("series", "quete", "Séries réussies", Ermites.done(k.trim_prefix("quiz_")), 3)]
		"rencontre_rares":
			return [_count("rares", "tete", "Êtres rares rencontrés", Celestes.met(), Celestes.RARES.size())]
		"soleil_1":
			return Besoins.rows({"mat": {"coton_nuage": Nuages.COTON}})
		"soleil_2":
			return Besoins.rows({"mat": {"goutte_arc": Nuages.COULEURS}})
		"coton_ciel", "eclat_ciel", "plume_ciel", "goutte_ciel", "fil_ciel":
			var m: Array = Guide.MOISSON[k]
			var r := _count(k, "nuage", m[3], Guide._stat(m[0]), int(m[1]))
			r.tex = Db.icon(m[2])
			r.teinte = Color.WHITE
			return [r]
		"atelier_ciel":
			return Besoins.rows({"mat": Db.recettes.lanterne_nuage.mat})
		"coeurs_ciel":
			return [_count("coeurs", "coeur", "Cœurs", Celestes.best_hearts(), 2)]
		"confiance_ciel":
			return [_count("confiance", "etoile", "Conditions remplies", Celestes.best_kept(), 2)]
		"offrande", "grand_soleil":
			var out := []
			for i: String in Nuages.OFFRANDE:
				if Nuages.given(i) < int(Nuages.OFFRANDE[i]):
					var r := _count(i, "nuage", Db.item_name(i), Nuages.given(i), int(Nuages.OFFRANDE[i]))
					r.tex = Db.icon(i)
					r.teinte = Color.WHITE
					out.append(r)
			return out
		"buffet":
			return [_count("buffet", "gateau", "Plats sur la table", Finale.dishes().size(), Finale.PLATS)]
	return []


static func _count(id: String, ic: String, nom: String, a: int, n: int) -> Dictionary:
	return {"id": id, "tex": Style.icon(ic), "nom": nom, "a": mini(a, n), "n": n, "teinte": Style.LAVANDE, "compte": true}


static func cheapest(shop: String) -> Array:
	## L'article le moins cher du jour : de quoi savoir si l'on a assez de piécettes.
	var best := 1 << 30
	for s: Dictionary in Commerce.today(shop):
		if int(s.reste) > 0 and not s.get("deja", false) and not s.has("niv"):
			best = mini(best, int(s.prix))
	return Besoins.rows({"prix": best}) if best < 1 << 30 else []


static func mission_needs(id: String) -> Array:
	var g := Missions.goal_of(id)
	var items: Array = g.get("apporter", {}).keys()
	var out := []
	var n := 0
	for p: Array in Missions.progress(id):
		var it: String = items[n] if n < items.size() else ""
		out.append({"id": it if it != "" else "fait", "tex": p[0], "nom": p[1], "a": int(p[2]), "n": int(p[3]), "teinte": Style.tint_of(p[0])})
		n += 1
	return out


static func place(id: String, main: Main) -> Vector2:
	## Où aller pour cette quête ; INF si elle se fait n'importe où.
	var k := id.get_slice(":", 1)
	var L := main.data.layout
	match id.get_slice(":", 0):
		"rencontre":
			return main.aubin.pos2()
		"pierre":
			return Places.at("pierre") if Jeu.quest("pierre") == "toucher" else (main.aubin.pos2() if Jeu.quest("pierre") == "reveillee" or Jeu.quest("pierre") == "coquillages" and Dialogue.count_like("coquillage_*") >= 3 or Jeu.quest("pierre") == "pomme" and Jeu.count("pomme") > 0 else Vector2.INF)
		"travaux":
			for w: Dictionary in Ouvrages.current():
				if w.id == k:
					return w.at
		"maison", "bat":
			return main.batiments.threshold("mairie")
		"mission", "parler":
			var who := Missions.who_of(k) if id.begins_with("mission:") else k
			if id.begins_with("mission:") and not Missions.ready_(k):
				return Vector2.INF
			if Missions.in_city(who):
				return main.batiments.threshold("grand_port")
			var v: Villager = main.folk.all.get(who)
			return v.pos2() if v != null and v.global_position.x < 300.0 else main.batiments.threshold(Db.habitants[who].lieu)
		"conte":
			var s := Feuilleton.step(k)
			if s.is_empty():
				return Vector2.INF
			if s.has("ou"):
				return Feuilleton.spot(main, s)
			var tv: Villager = main.folk.all.get(s.qui)
			return tv.pos2() if tv != null and tv.global_position.x < 300.0 and tv.visible else main.batiments.threshold("mairie" if s.qui == "aubin" else String(Db.habitants[s.qui].lieu))
		"lieu":
			return main.batiments.threshold(k)
		"pas":
			return _at(String(Guide.PAS[k][3]) if Guide.PAS[k][3] != "" else String(PRES.get(k, "")), k, main)
		"defi":
			return _at(String(OU.get(k, "")), k, main)
		"idee":
			var what: String = Progres.goals()[int(k)].k
			return _at(String(OU.get(what, "")), what, main)
		"niveau":
			# le chemin vers le niveau suivant : la première de ses quêtes que l'on peut faire quelque part
			for g: Dictionary in Progres.trials():
				if not g.get("fait", false):
					var p := place("defi:" + String(g.k), main)
					if p != Vector2.INF:
						return p
	return Vector2.INF


## une étape sans adresse : ce qu'il faut toucher pour la faire. On montre le plus proche
const PRES := {"bois": "pres:arbre", "roche": "pres:rocher", "poisson": "pres:eau_peche", "insecte": "pres:insecte", "boire": "pres:boire", "caliner": "pres:compagnon", "balle": "pres:compagnon", "flair": "pres:compagnon", "deux_coeurs": "pres:compagnon", "pepite": "pres:rocher",
	"plonger": "pres:plonge", "nager": "ponton", "plume_ciel": "pres:objet", "panier": "etabli", "transformer": "pose:table_jardinier", "lumiere": "minuit", "ombres": "minuit", "echange": "minuit", "manger": "pres:objet"}
## où se font les quêtes de niveau
const OU := {"picked": "pres:objet", "poissons": "pres:eau_peche", "insectes": "pres:insecte", "fossiles": "fouille", "fouilles": "fouille", "bois": "pres:arbre", "roches": "pres:rocher", "pepites": "pres:rocher", "fabriques": "etabli", "fabriques_ciel": "etabli",
	"recoltes": "potager", "semis": "potager", "arrosages": "potager", "talks": "pres:habitant", "gifts": "pres:habitant", "demandes": "service", "vendus": "boutique", "songes_gagnes": "boutique", "achats": "boutique", "achats_marche": "boutique",
	"plongees": "pres:plonge", "plats": "maison", "transformes": "pose:table_jardinier", "parties": "loisirs", "voyages": "port", "villes": "grand_port", "etoiles_or": "grand_port", "annonces": "grand_port", "arcade": "grand_port", "caresses": "pres:compagnon",
	"balles": "pres:compagnon", "flair": "pres:compagnon", "repas": "ferme:", "oeufs": "ferme:poule", "laines": "ferme:mouton", "miels": "ferme:abeille", "cristaux": "grotte", "champilunes": "grotte", "chansons": "grotte", "larmes": "grotte",
	"courses": "portail_rollers", "etoiles_piste": "portail_rollers", "courses_voiture": "portail_rollers", "courses_moto": "portail_rollers", "derapages": "portail_rollers", "figures": "portail_rollers", "ombres": "minuit",
	"nuages": "gare", "coton_ciel": "gare", "eclats_ciel": "gare", "plumes_ciel": "gare", "fils_ciel": "gare", "mer": "ponton", "peche_large": "ponton", "accostages": "ilot", "bouteilles": "ponton", "abysse_prises": "ponton", "bernards": "ponton",
	"recres_gagnees": "grand_port", "labyrinthes": "grand_port", "lots_bazar": "grand_port", "concerts": "grand_port", "metiers": "grand_port", "combats_gagnes": "grand_port", "barons": "grand_port", "parcours": "grand_port", "vols": "aeroport", "etoiles_vol": "aeroport", "achats_cargo": "quai_cargo",
	"fournaises": "port", "glaglaglas": "port", "bains_chauds": "port", "nage": "ponton", "fleurs_plantees": "jardinerie"}


static func _at(where: String, step: String, main: Main) -> Vector2:
	## L'endroit, à partir de son nom. Loin de l'île, une quête d'ici montre le chemin du retour.
	var p := _here(where, step, main)
	if p == Vector2.INF and where != "" and main.data.id() != "" and not where.begins_with("pres:") and not where.begins_with("ciel:") and not where.begins_with("cime:") and not Nuages.here():
		for kind: String in ["paquebot", "barque", "train"]:
			var i := main.inter.nearest(main.player.global_position, kind)
			if i != null:
				return Vector2(i.pos.x, i.pos.z)
	return p


static func _here(where: String, step: String, main: Main) -> Vector2:
	if main.data.town() and where == "grand_port":
		return _in_town(step, main)
	if where.begins_with("pres:"):
		var i := main.inter.nearest(main.player.global_position, where.trim_prefix("pres:"))
		if where in ["pres:eau_peche", "pres:boire"]:
			# le bouton n'existe qu'au bord de l'eau : on y mène, au plus près
			var me := main.player.pos2()
			var b := main.meals.spring() if where == "pres:boire" else Vector2.INF
			if b == Vector2.INF:
				b = main.fishing.bank(where == "pres:boire")
			if b != Vector2.INF and (i == null or me.distance_to(b) < me.distance_to(Vector2(i.pos.x, i.pos.z))):
				return b
		if where == "pres:plonge":
			return main.swim.closest(main.player.pos2())      # les bulles se voient de loin, mais ne se touchent qu'à la nage
		if i == null and where == "pres:insecte":
			i = main.inter.nearest(main.player.global_position, "arbre")      # aucun en vue : ils viennent sur les fleurs et sur les troncs
		return Vector2(i.pos.x, i.pos.z) if i != null else Vector2.INF
	match where:
		"":
			return Vector2.INF
		"etabli":
			return bench(main)
		"potager":
			var plots := Potager.plots()
			return Vector2(Jeu.monde.poses[plots[0]].x, Jeu.monde.poses[plots[0]].z) if not plots.is_empty() and Jeu.monde.poses.has(plots[0]) else main.batiments.threshold("jardinerie")
		"panneau_fetes", "portail_rollers":
			return Affiche.spot_of(where) if main.data.id() == "" else Vector2.INF
		"visiteur":
			var w := Residents.visitor()
			return main.folk.all[w].pos2() if w != "" and main.folk.all.has(w) else Vector2.INF
		"service":
			for id: String in Missions.active():
				if Missions.ready_(id):
					return place("mission:" + id, main)
			for w: String in Db.habitants:
				if Missions.status(w) == "propose":
					return place("parler:" + w, main)
			return Vector2.INF
		"minuit":
			return main.midnight.spot if main.data.id() == "" and main.midnight.shining() else Vector2.INF
		"fouille":
			var best := Vector2.INF
			for m: Array in main.digs._marks.values():
				if best == Vector2.INF or main.player.pos2().distance_to(m[3]) < main.player.pos2().distance_to(best):
					best = m[3]
			return best
	if where.begins_with("ciel:"):
		return Nuages.spot_of(where.trim_prefix("ciel:"), main)
	if where.begins_with("cime:"):
		return Cimes.spot_of(where.trim_prefix("cime:"), main) if Cimes.here() in ["", String(Guide.CHAPITRES[Guide.chapter_of(step)][0])] else Vector2.INF
	if Nuages.here() or Cimes.here() != "":
		return Vector2.INF           # le reste se passe en bas, sur l'île
	if where in ["ponton", "phare", "ilot", "enigmes"]:
		return main.sea.spot_of(where)
	if where in Guide.PROJETS and not built(where):
		return main.batiments.threshold("mairie")
	if where == "arbre_lumiere":
		var t := Nuages.tree_of_light()
		return Vector2(Jeu.home.poses[t].x, Jeu.home.poses[t].z) if t != "" else Vector2.INF
	if where.begins_with("pose:"):
		for o: Dictionary in Jeu.monde.poses.values():
			if o.i == where.trim_prefix("pose:"):
				return Vector2(o.x, o.z)
		return main.batiments.threshold("maison")
	if where.begins_with("ferme:"):
		var l := Guide.farms(where.trim_prefix("ferme:")) if where != "ferme:" else Guide.farms("poule") + Guide.farms("mouton")
		return Vector2(l[0].x, l[0].z) if not l.is_empty() else main.batiments.threshold("jardinerie")
	return main.batiments.threshold(where)


static func _in_town(step: String, main: Main) -> Vector2:
	## Déjà à Belle-Étoile : l'endroit précis où cette étape se fait, plutôt que le port d'où l'on vient.
	match step:
		"jeu_cherche", "jeu_cache", "jeu_couleurs", "jeu_fanions", "jeu_soleil", "jeu_quiz", "jeu_peche", "jeu_parade":
			return Recre.KIOSQUE
		"labyrinthe", "labyrinthe_grand", "labyrinthes":
			return Defis.ARCHE
		"etal_ville", "lots_bazar":
			return Marche.PLACES[0][0]
		"achat_etal":
			return Marche.PLACES[Marche.PLACES.size() - 1][0]
		"concert", "deux_etoiles", "trois_instruments":
			return Groupe.FRONT
		"parcours", "arene", "manoir":
			return main.batiments.threshold(step)
		"foot", "colosse":
			return main.batiments.threshold("stade")
		"combats_gagnes":
			return main.batiments.threshold("arene")
		"barons":
			return main.batiments.threshold("manoir")
		"concerts":
			return Groupe.FRONT
		"recres_gagnees":
			return Recre.KIOSQUE
		"metiers":
			return main.batiments.threshold("casserole")
		"arcade":
			return main.batiments.threshold("palais_jeux")
		"achat_ville":
			return main.batiments.threshold("mille_tiroirs")
		"roue":
			return main.batiments.threshold("grande_roue")
		"citadins", "invite_ville":
			var i := main.inter.nearest(main.player.global_position, "habitant")
			return Vector2(i.pos.x, i.pos.z) if i != null else Vector2.INF
		"service":
			return main.batiments.threshold("casserole")
		"bouquets":
			return main.batiments.threshold("verriere")
		"tournee":
			return Metiers.CHARIOT
	return Vector2.INF


static func bench(main: Main) -> Vector2:
	## L'établi le plus proche.
	var best := Vector2.INF
	for id: String in Jeu.monde.poses:
		var o: Dictionary = Jeu.monde.poses[id]
		var p := Vector2(o.x, o.z)
		if o.i == "etabli" and (best == Vector2.INF or main.batiments.door.distance_to(p) < main.batiments.door.distance_to(best)):
			best = p
	return best
