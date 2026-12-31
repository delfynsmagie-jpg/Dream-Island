class_name Missions
extends Systeme
## Histoires des habitants et petites demandes du jour. Tout est facultatif : rien n'expire en punissant.

const MOTS := {"@fleur": "Fleur", "@legume": "Légume", "@fruit": "Fruit", "@poisson": "Poisson", "@insecte": "Insecte", "@plat": "Plat cuisiné", "@plage": "Coquillage"}
const ICONES := {"@poisson": "poisson", "@insecte": "insecte", "@fleur": "fleur", "@plat": "manger", "@plage": "perle"}

var _t := 0.0
var _told := {}


func _setup() -> void:
	Jeu.stat_changed.connect(func(_k: String, _n: int) -> void: _t = minf(_t, 0.4))
	Jeu.inventory_changed.connect(func() -> void: _t = minf(_t, 0.4))


func load_world() -> void:
	_told.clear()
	_day_requests()


func renew(_quiet := false) -> void:
	_day_requests()
	main._refresh_goal()


func tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.5
	if Jeu.creative():
		return
	_bubbles()
	for id in active():
		if ready_(id) and not _told.has(id):
			_told[id] = true
			main.hud.toast("%s : retourne voir %s%s" % [title(id), Db.habitants[who_of(id)].nom, where_is(who_of(id))], Style.icon("quete"))
	main._refresh_goal()


func _bubbles() -> void:
	## Une icône au-dessus de ceux qui ont une histoire à raconter ou un merci à dire.
	if main.inside or main.mode != Main.Mode.JEU:
		return
	for w: String in main.folk.all:
		var v: Villager = main.folk.all[w]
		if v is Voisin and (v as Voisin).words_left > 0.0:
			continue                     # il est en train de parler
		if not v.visible or v.pos2().distance_to(main.player.pos2()) > 11.0 or not Jeu.flag("rencontre_" + w):
			continue
		var st := status(w)
		if st == "prete":
			v.bubble.show_icon(Style.icon("valider"), Style.MENTHE, 1.8)
		elif Feuilleton.wants(w):
			v.bubble.show_icon(Style.icon("coeur"), Style.CORAIL, 1.8)
		elif st == "propose":
			v.bubble.show_icon(Style.icon("message"), Style.LAVANDE, 1.8)


# --- données --------------------------------------------------------------------------------------

static func store() -> Dictionary:
	var m: Dictionary = Jeu.state.missions
	if not m.has("histoires"):
		m["histoires"] = {}
		m["demandes"] = {"jour": -1, "liste": {}}
	return m


static func who_of(id: String) -> String:
	return id.trim_prefix("jour_") if id.begins_with("jour_") else String(Db.missions.histoires[id].who)


static func title(id: String) -> String:
	return "Petit service" if id.begins_with("jour_") else String(Db.missions.histoires[id].titre)


static func goal_of(id: String) -> Dictionary:
	if id.begins_with("jour_"):
		var d: Dictionary = store().demandes.liste.get(who_of(id), {})
		return {"apporter": {d.objet: d.n}} if not d.is_empty() else {}
	return Db.missions.histoires[id].objectif


static func gain_of(id: String) -> Dictionary:
	if id.begins_with("jour_"):
		var d: Dictionary = store().demandes.liste[who_of(id)]
		return {"songes": int(d.songes), "eclats": 12}
	return Db.missions.histoires[id].gain


static func active() -> Array:
	var out := []
	var m := store()
	for id: String in m.histoires:
		if m.histoires[id].etat == "active" and Db.missions.histoires.has(id):
			out.append(id)
	for w: String in m.demandes.liste:
		if m.demandes.liste[w].etat == "active":
			out.append("jour_" + w)
	return out


static func done() -> Array:
	return store().histoires.keys().filter(func(id: String) -> bool: return store().histoires[id].etat == "finie" and Db.missions.histoires.has(id))


static func offered(who: String) -> String:
	## Ce que cet habitant a à proposer maintenant : histoire d'abord, puis demande du jour.
	if Jeu.creative() or Jeu.right() < Protocole.Droit.RAMASSER:
		return ""
	var m := store()
	# sous sa tente, ou encore en ville : une première histoire seulement, celle qui mène à l'invitation
	var camping := Residents.is_one(who) and (Habitants.state(who) == "tente" or Jeu.abroad() and not Celestes.is_one(who) and not Ermites.is_one(who))
	if who != "aubin" and Habitants.state(who) != "installe" and not camping or not Jeu.flag("rencontre_" + who):
		return ""
	for id: String in Db.missions.histoires:
		var h: Dictionary = Db.missions.histoires[id]
		if h.who == who and not m.histoires.has(id):
			if Jeu.hearts(who) >= int(h.coeurs) and (who != "aubin" or Jeu.quest("pierre") == "finie") and (not camping or id.ends_with("_0")):
				return id
			break
	if camping:
		return ""
	if m.demandes.liste.get(who, {}).get("etat", "") == "libre":
		return "jour_" + who
	return ""


static func forget(who: String) -> void:
	## Il quitte l'île : ce qui était commencé s'efface, il le redemandera s'il revient.
	var m := store()
	for id: String in m.histoires.keys():
		if m.histoires[id].etat == "active" and Db.missions.histoires.has(id) and who_of(id) == who:
			m.histoires.erase(id)
	m.demandes.liste.erase(who)


static func current(who: String) -> String:
	for id in active():
		if who_of(id) == who:
			return id
	return ""


static func status(who: String) -> String:
	## « » rien, « propose », « encours », « prete ».
	var c := current(who)
	if c != "":
		return "prete" if ready_(c) else "encours"
	return "propose" if offered(who) != "" else ""


static func progress(id: String) -> Array:
	## Avancement : [[icône, texte, fait, voulu], …]
	var g := goal_of(id)
	var out := []
	var since: Dictionary = store().histoires.get(id, {}).get("depuis", {})
	for k: String in g:
		match k:
			"apporter":
				for o: String in g[k]:
					var have := Jeu.total(o)
					var nm: String = MOTS.get(o, Db.item_name(o) if not o.begins_with("@") else o)
					out.append([Db.icon(o) if not o.begins_with("@") else Style.icon(ICONES.get(o, "pomme")), nm, mini(have, int(g[k][o])), int(g[k][o])])
			"compte":
				var n := int(Jeu.state.stats.get(g[k][0], 0)) - int(since.get(g[k][0], 0))
				out.append([Style.icon("valider"), LABELS.get(g[k][0], g[k][0]), clampi(n, 0, int(g[k][1])), int(g[k][1])])
			"poser":
				var n := 0
				for id_ in Jeu.home.poses:
					var it: Dictionary = Db.items.get(Jeu.home.poses[id_].i, {})
					if g[k][0] == "assise_dehors" and it.has("assise") or g[k][0] == "lumiere_dehors" and it.has("lum") or g[k][0] == "jeux_dehors" and it.get("cat", "") == "jeux":
						n += 1
				var what: Array = {"assise_dehors": ["meuble", "Sièges dehors"], "lumiere_dehors": ["ampoule", "Lumières dehors"], "jeux_dehors": ["jeu", "Jeux dehors"]}[g[k][0]]
				out.append([Style.icon(what[0]), what[1], mini(n, int(g[k][1])), int(g[k][1])])
			"rencontres":
				out.append([Style.icon("tete"), "Citadins rencontrés", mini(Guide.townsfolk_met(), int(g[k])), int(g[k])])
			"villageois":
				out.append([Style.icon("maison"), "Villageois logés", mini(Guide.houses(), int(g[k])), int(g[k])])
			"chemin":
				var n := Voirie.own(Jeu.home)
				out.append([Style.icon("chemin"), "Chemin tracé", mini(n, int(g[k])), int(g[k])])
			"decor":
				var n := 0
				for p in Jeu.home.maison.pieces:
					n += Jeu.home.maison.pieces[p].poses.size()
				out.append([Style.icon("meuble"), "Meubles posés", mini(n, int(g[k])), int(g[k])])
	return out


const LABELS := {"vendus": "Objets vendus", "fleurs_plantees": "Fleurs plantées", "croisements": "Fleur croisée", "poissons": "Poissons pêchés", "insectes": "Insectes attrapés", "fossiles": "Fossiles déterrés", "plats": "Plats cuisinés", "tenues": "Nouvelle tenue", "danses": "Danses", "parties": "Parties jouées", "picked": "Trouvailles ramassées", "roule": "Mètres à roulettes", "fouilles": "Trous fouillés", "talks": "Bavardages", "fabriques": "Objets fabriqués", "recoltes": "Légumes récoltés", "gifts": "Cadeaux offerts", "modelages": "Terrain modelé"}


const AU := {"la": "à la ", "le": "au ", "l'": "à l'"}


static func in_city(who: String) -> bool:
	## Il est à Belle-Étoile, et l'on est sur son île : il faut prendre le paquebot.
	if Celestes.is_one(who):
		return not Nuages.here() and not Citadins.on_island(who)
	if Ermites.is_one(who):
		return Cimes.here() != Ermites.isle(who) and not Citadins.on_island(who)
	return Citadins.is_one(who) and not Jeu.in_town() and not Citadins.on_island(who)


static func where_is(who: String) -> String:
	## « à Belle-Étoile », quand il est en ville et que l'on est sur son île ; « à la boutique », pour qui tient un magasin et n'en sort pas.
	if Citadins.is_one(who):
		if Ermites.is_one(who):
			return " sur " + String(Voyages.ILES[Ermites.isle(who)].nom).replace("L'", "l'") if in_city(who) else ""
		return (" au Monde des Nuages" if Celestes.is_one(who) else " à Belle-Étoile") if in_city(who) else ""
	var b: Dictionary = Db.batiments.get("mairie" if who == "aubin" else String(Db.habitants.get(who, {}).get("lieu", "")), {})
	if not Habitants.stays_in(who) or not AU.has(b.get("article", "")):
		return ""
	return " " + String(AU[b.article]) + String(b.nom).left(1).to_lower() + String(b.nom).substr(1)


static func opens_at(who: String) -> int:
	## Sa porte est fermée en ce moment : l'heure où elle s'ouvre. -1 quand on peut le voir tout de suite.
	var b := "mairie" if who == "aubin" else String(Db.habitants.get(who, {}).get("lieu", ""))
	if not Db.batiments.has(b) or not Habitants.stays_in(who) or Batiments.open_now(b):
		return -1
	return int(Db.batiments[b].get("heures", [0, 24])[0])


static func ready_(id: String) -> bool:
	var p := progress(id)
	return not p.is_empty() and p.all(func(x: Array) -> bool: return x[2] >= x[3])


static func goal_text() -> String:
	## Ligne affichée à l'écran : la mission la plus avancée.
	var best := ""
	var bk := -1.0
	for id in active():
		var p := progress(id)
		var k := 0.0
		for x in p:
			k += float(x[2]) / maxf(x[3], 1.0) / p.size()
		if k > bk:
			bk = k
			best = id
	if best == "":
		return ""
	if bk >= 1.0:
		return "Retourner voir %s%s" % [Db.habitants[who_of(best)].nom, where_is(who_of(best))]
	var parts := progress(best).filter(func(x: Array) -> bool: return x[2] < x[3]).map(func(x: Array) -> String: return "%s %d/%d" % [x[1], x[2], x[3]])
	return "%s : %s" % [Db.habitants[who_of(best)].nom, ", ".join(parts)]


func _day_requests() -> void:
	## Chaque jour, quelques habitants aimeraient un petit quelque chose. Les demandes acceptées restent valables.
	var d: Dictionary = store().demandes
	if int(d.jour) == Clock.tour or Jeu.guest() or Jeu.creative() or Jeu.abroad():
		return                           # chez un ami, c'est son île qui tient la liste
	d.jour = Clock.tour
	for w in d.liste.keys():
		if d.liste[w].etat != "active":
			d.liste.erase(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|demandes" % [int(Jeu.monde.graine), Clock.tour])
	var who := Db.habitants.keys().filter(func(w: String) -> bool: return Jeu.flag("rencontre_" + w) and (Habitants.state(w) == "installe" or w == "aubin" and Jeu.quest("pierre") == "finie") and not d.liste.has(w))
	var season := Saison.of()
	var list: Array = Db.missions.demandes.objets.filter(func(o: Array) -> bool: return int(o[3]) <= Jeu.level() and (o[4].is_empty() or season in o[4]) and _possible(o[0], season))
	for k in int(Db.missions.demandes.par_jour):
		if who.is_empty() or list.is_empty():
			return
		var w: String = who.pop_at(rng.randi_range(0, who.size() - 1))
		var o: Array = list.pop_at(rng.randi_range(0, list.size() - 1))
		var n := rng.randi_range(int(o[1]), int(o[2]))
		d.liste[w] = {"objet": o[0], "n": n, "etat": "libre", "songes": int(maxf(40.0, Db.items[o[0]].valeur * n * 2.4))}


static func _possible(id: String, season: String) -> bool:
	var it: Dictionary = Db.items[id]
	return not it.has("saisons") or season in it.saisons


# --- conversation ----------------------------------------------------------------------------------------

func conversation(who: String) -> Dictionary:
	## Propose, rappelle ou conclut : une conversation toute prête pour le moteur de dialogues.
	var id := current(who)
	var talks: Dictionary = Db.dialogues[who]
	if id != "":
		if not ready_(id):
			return Db._chain("m", [_reminder(id)], {}, 0, false, {})
		var lines: Array = talks.merci_demande.slice(randi() % talks.merci_demande.size()).slice(0, 1) if id.begins_with("jour_") else Db.missions.histoires[id].fin
		return Db._chain("m", lines, {}, 0, false, {"action": "mission:finir:" + id})
	id = offered(who)
	if id == "":
		return Db._chain("m", ["Rien pour l'instant, mais c'est gentil de demander.|content|nod"], {}, 0, false, {})
	var ask: Array
	if id.begins_with("jour_"):
		var d: Dictionary = store().demandes.liste[who]
		var it: Dictionary = Db.items[d.objet]
		var what := ("%d × %s" % [int(d.n), String(it.nom).to_lower()]) if int(d.n) > 1 else Db.with_article(d.objet)
		ask = [String(talks.demande[randi() % talks.demande.size()]).replace("{objet}", what)]
	else:
		ask = Db.missions.histoires[id].propose
	var c := Db._chain("m", ask, {}, 0, false, {})
	var last: Dictionary = c.noeuds["debut" if ask.size() == 1 else "l%d" % (ask.size() - 1)]
	last.erase("effets")
	last["choix"] = [{"t": "Compte sur moi !", "vers": "oui", "effets": {"action": "mission:accepter:" + id}}, {"t": "Une autre fois", "vers": "non"}]
	c.noeuds["oui"] = {"dit": _reminder(id).get_slice("|", 0), "expr": "rieur", "anim": "happy"}
	c.noeuds["non"] = {"dit": "Pas de souci. Rien ne presse, ici.", "expr": "content", "anim": "nod"}
	return c


func _reminder(id: String) -> String:
	if not id.begins_with("jour_"):
		return Db.missions.histoires[id].rappel
	var d: Dictionary = store().demandes.liste[who_of(id)]
	return "%d × %s, quand tu pourras. Merci d'avance !|content|nod" % [int(d.n), String(Db.items[d.objet].nom).to_lower()]


func menu(who: String) -> Array:
	match status(who):
		"propose":
			return [{"t": "Je peux aider ?", "vers": "action:mission"}]
		"encours":
			return [{"t": "Où en était-on ?", "vers": "action:mission"}]
		"prete":
			return [{"t": "C'est fait !", "vers": "action:mission"}]
	return []


func dialogue(n: String) -> bool:
	if n == "mission":
		main.dlg._open(conversation(main.dlg.who))
		return true
	if n.begins_with("mission:accepter:"):
		accept(n.trim_prefix("mission:accepter:"))
		return true
	if n.begins_with("mission:finir:"):
		finish(n.trim_prefix("mission:finir:"))
		return true
	return false


func accept(id: String) -> void:
	if id.begins_with("jour_"):
		store().demandes.liste[who_of(id)].etat = "active"
	else:
		var since := {}
		var g := goal_of(id)
		if g.has("compte"):
			since[g.compte[0]] = int(Jeu.state.stats.get(g.compte[0], 0))
		store().histoires[id] = {"etat": "active", "depuis": since, "jour": Clock.today()}
	Jeu.exploit.emit("m", id, 1)
	Son.play("message", -6.0)
	main._refresh_goal()


func finish(id: String) -> bool:
	## Prend ce qui était demandé puis donne la récompense. Rien ne se fait à moitié.
	if not ready_(id):
		return false
	var g := goal_of(id)
	if g.has("apporter") and not Jeu.use_all(g.apporter):
		return false
	var gain := gain_of(id)
	var who := who_of(id)
	if id.begins_with("jour_"):
		store().demandes.liste[who].etat = "faite"
		Jeu.stat("demandes")
	else:
		store().histoires[id].etat = "finie"
		Jeu.stat("histoires")
	Jeu.exploit.emit("m", id, 2)
	var lines := []
	if int(gain.get("songes", 0)) > 0:
		Jeu.earn(int(gain.songes))
		lines.append([Style.icon("songe"), "%d piécettes" % int(gain.songes)])
	if gain.has("objet"):
		Jeu.add_item(gain.objet, 1, true)
		lines.append([Db.icon(gain.objet), Db.item_name(gain.objet)])
	Jeu.gain(Jeu.share(0.03 if id.begins_with("jour_") else 0.06, int(gain.get("eclats", 10))))
	Jeu.add_friendship(who, 8 if id.begins_with("jour_") else 12)
	Son.play("quete", -3.0)
	_told.erase(id)
	main.news.push("%s : merci !" % Db.habitants[who].nom if id.begins_with("jour_") else title(id), Style.icon("quete"), lines, Style.LAVANDE)
	main._refresh_goal()
	return true
