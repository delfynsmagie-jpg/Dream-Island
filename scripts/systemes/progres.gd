class_name Progres
extends Systeme
## Progression : succès, objectifs facultatifs, collections, réputation du village et surprises de niveau.
## Un objectif manqué n'enlève rien : il est simplement remplacé par un autre.

const SURPRISES := {
	21: ["bonsai", 1, "Un arbre minuscule, pour une île devenue grande."], 23: ["poussiere_etoile", 6, "Nous l'avons ramassée pour toi, un soir de grand ménage."],
	26: ["fauteuil_nuage", 1, "Il est vrai. Il est moelleux. Il vient d'en haut."], 27: ["perle_reve", 4, "De quoi visiter tout ce que tu n'as pas encore rêvé."],
	28: ["cristal", 8, "Ils tintent quand on les range. C'est normal."], 29: ["statue_lune", 1, "La lune a posé pour toi. Elle demande de bien vouloir lui pardonner son mauvais profil."],
	30: ["statue_or", 1, "Elle te ressemble un peu. Surtout le soir."],
}

var _t := 2.0
var _slow := 4.0
var _next := 0                       ## prochain succès à vérifier : quelques-uns à la fois, pour rester fluide


func _setup() -> void:
	Jeu.level_up.connect(_gift)


func load_world() -> void:
	refresh_goals()


func new_day() -> void:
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


func _gift(l: int) -> void:
	## Niveaux élevés : une vraie surprise arrive par la poste.
	if SURPRISES.has(l):
		var g: Array = SURPRISES[l]
		Courrier.deliver("songes", "Niveau %d" % l, "Cher rêve éveillé,\n\n%s\n\nLes gens des rêves" % g[2], g[0], int(g[1]))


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
			# seulement ceux que le joueur a tracés, pas ceux du village déjà bâti
			var C: Dictionary = Jeu.home.chemins
			var given: Dictionary = Db.village.chemins
			return C.keys().filter(func(k: String) -> bool: return int(C[k]) != Terrain.ERASER and int(given.get(k, -1)) != int(C[k])).size()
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
			Jeu.state.succes[id] = Clock.day
			celebrate(id)
			Jeu.gain(10)
			return                       # un à la fois, pour savourer
	for g: Dictionary in goals():
		if not g.get("fait", false) and progress(g) >= int(g.n):
			g["fait"] = true
			var week: bool = g.get("semaine", false)
			Jeu.earn(350 if week else 70)
			Jeu.gain(35 if week else 9)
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
	for list in [Db.objectifs.jour, Db.objectifs.semaine]:
		for o: Array in list:
			if o[0] == g.k:
				var n := int(g.n)
				var t := String(o[3]).replace("{n}", str(n))
				return t.replace("(s)", "s" if n > 1 else "").replace("(x)", "x" if n > 1 else "")
	return ""


static func icon_of(g: Dictionary) -> String:
	for o: Array in Db.objectifs.jour + Db.objectifs.semaine:
		if o[0] == g.k:
			return o[5]
	return "valider"


static func refresh_goals() -> void:
	## Trois petites idées pour la journée, deux pour la semaine. Rien n'est obligatoire.
	if Jeu.guest():
		return
	var o: Dictionary = Jeu.state.objectifs
	if int(o.get("le", -1)) != Clock.day:
		o["le"] = Clock.day
		o["jour"] = _draw(Db.objectifs.jour, 3, "jour%d" % Clock.day, false)
	if int(o.get("sem", -1)) != week_of(Clock.day):
		o["sem"] = week_of(Clock.day)
		o["hebdo"] = _draw(Db.objectifs.semaine, 2, "sem%d" % week_of(Clock.day), true)


static func _draw(list: Array, n: int, tag: String, week: bool) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%s|objectifs" % [int(Jeu.home.graine), tag])
	var pool := list.filter(func(o: Array) -> bool: return Jeu.level() >= int(o[4]))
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
		return Db.wardrobe["items"].map(func(w: Dictionary) -> String: return "tenue:" + String(w.id))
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
	Jeu.state.succes["coll_" + id] = Clock.day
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
	for p: Dictionary in w.poses.values():
		decor[p.i] = int(decor.get(p.i, 0)) + 1
	var kinds := decor.size()
	var parts := {
		"batiments": mini(130, 10 + Guide.houses() * 24),
		"habitants": mini(100, 10 + Residents.count() * 18),
		"decor": mini(120, w.poses.size()) + mini(60, kinds * 2),
		"nature": mini(60, w.fleurs.size() / 5) + mini(40, w.arbres.size() / 3),
		"chemins": mini(50, maxi(0, w.chemins.size() - Db.village.chemins.size()) / 12) + mini(20, w.ponts.size() * 10),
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
