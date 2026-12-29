class_name Affiche
extends Systeme
## Le panneau des événements : tout ce qui se passe sur l'île et ailleurs, avec l'heure et l'endroit. Le panneau et le portail de la
## piste s'installent d'eux-mêmes sur chaque île, la première fois ; le joueur les met ensuite où il veut.

## objet, bâtiment près duquel il se plaît
const POSES := [["panneau_fetes", ["mairie", "maison"]], ["portail_rollers", ["loisirs", "salle_fetes", "mairie", "maison"]]]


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
	out.append({"id": "rollers", "nom": "Course de rollers", "tex": Style.icon("roller"), "couleur": Style.LAVANDE, "heures": "Tous les jours, de 8 h à 22 h", "s": s,
		"desc": "Passe le portail des rollers, inscris-toi auprès de Pirouette, et cours trois tours contre cinq habitants. Le bouton « Élan » te fait filer pendant trois secondes.",
		"lignes": [[Style.icon("coupe"), "Le premier gagne 50 points, le dernier 6"], [Style.icon("cintre"), "Rustine les échange contre des tenues de course"]], "lieu": gate, "repere": "roller"})
	s = _say(Rollers.GRAND, now)
	out.append({"id": "grandprix", "nom": "Grand Prix de rollers", "tex": Style.icon("coupe"), "couleur": Style.SOLEIL.darkened(0.06), "heures": "Tous les jours, de 14 h à 18 h", "s": s,
		"desc": "La même piste, les mêmes patins, mais toutes les courses comptent double.", "lignes": [[Style.icon("etoile"), "Points doublés"]], "lieu": gate, "repere": "roller"})
	if not Jeu.creative():
		out.append_array(_calendar())
		out.append(_visitor())
		var dawn := fposmod(Clock.MORNING - now, 24.0)
		out.append({"id": "vitrines", "nom": "Nouveautés en magasin", "tex": Style.icon("boutique"), "couleur": Style.PECHE, "heures": "Chaque matin, à 5 h", "s": ["Dans %s" % wait_text(dawn), false, dawn],
			"desc": "Chaque magasin change une partie de sa vitrine : d'autres meubles, d'autres vêtements, d'autres graines.", "lignes": [], "lieu": Vector2.INF, "repere": ""})
		out.append({"id": "tour", "nom": "L'île se regarnit", "tex": Style.icon("feuille"), "couleur": Style.MENTHE, "heures": "Toutes les demi-heures", "s": ["Dans %s" % Clock.after(), false, Clock.next_in() / 60.0],
			"desc": "À l'heure pile et à la demie, même quand tu ne joues pas : les arbres et les rochers se regarnissent, le potager pousse, les poules pondent, et les magasins remplissent leurs rayons.",
			"lignes": [[Style.icon("lune"), "Une sieste dans ton lit, et c'est tout de suite"]], "lieu": Vector2.INF, "repere": ""})
	out.append(_town(now))
	out.append(_recess())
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
		"desc": "Quelqu'un de nouveau plante sa tente sur l'île pour quelques jours. Fais connaissance, rends-lui service, et demande-lui de rester.", "lignes": [], "lieu": at, "repere": "tente"}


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
	return {"id": "recre", "nom": "La récré", "tex": Style.icon("jeu"), "couleur": Color("#ff8d78"), "heures": "À toute heure, à Belle-Étoile", "s": ["Quand tu veux" if ok else "Au niveau %d" % int(Db.cles.recre), ok, 29.0],
		"desc": "Au kiosque à la grande casquette, au bord de la place : cache-cache dans le parc, bataille des couleurs et fanions. Des habitants complètent les équipes, et tes amis aussi s'ils sont là.",
		"lignes": [[Style.icon("etoile"), "%d étoile%s de récré sur 36" % [Recre.total(), "s" if Recre.total() > 1 else ""]], [Style.icon("cadeau"), "Des cadeaux à 5, 12, 21 et 32 étoiles"]],
		"lieu": main.batiments.threshold("grand_port") if ok and not Jeu.in_town() else Vector2.INF, "repere": "paquebot"}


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
	## Noël, Halloween et Pâques : le calendrier du téléphone.
	var out := []
	var today := Clock.date(Clock.civil())
	var on := Themes.now()
	for id: String in Themes.TOUS:
		var f: Dictionary = Themes.TOUS[id]
		var left := days_to(id, today)
		var s := ["En ce moment : toute l'île est décorée", true, 0.0] if on == id else ["Dans %d jour%s" % [left, "s" if left > 1 else ""], false, 1000.0 + left]
		out.append({"id": "vraie:" + id, "nom": f.nom, "tex": Style.icon(f.icone), "couleur": Color(f.couleur), "heures": "En vrai, %s" % f.dates, "s": s,
			"desc": "L'île se décore toute seule le premier jour, et tout s'enlève le dernier soir. Tes affaires ne bougent pas. Un petit cadeau t'attend dans la boîte aux lettres.", "lignes": [[Style.icon("calendrier"), "C'est la date de ton téléphone qui compte"]], "lieu": Vector2.INF, "repere": ""})
	return out


static func days_to(id: String, d: Dictionary) -> int:
	## Jours entre cette date et le premier jour de la prochaine fête de ce nom.
	var y := int(d.year)
	for k in 2:
		var first := {"noel": {"year": y + k, "month": 12, "day": 25}, "halloween": {"year": y + k, "month": 10, "day": 25}}.get(id, {}) as Dictionary
		var n := 0
		if first.is_empty():
			var e := Themes.easter(y + k)
			n = Themes._days({"year": y + k, "month": e[0], "day": e[1]}) - 7 - Themes._days(d)
		else:
			n = Themes._days(first) - Themes._days(d)
		if n > 0:
			return n
	return 0
