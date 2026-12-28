class_name Evenements
extends Systeme
## Fêtes de l'année et rendez-vous de la semaine : décor, invités, petites épreuves et récompenses.
## Tout suit la vraie semaine : mardi, mercredi, vendredi et samedi ont leur rendez-vous, le dimanche a sa fête. Ce qui a été
## manqué revient bientôt.

## jour de la semaine (1 : lundi) -> rendez-vous
const SEMAINE := {
	2: {"id": "tresor", "nom": "Chasse au trésor", "heures": [9, 20], "hote": "kaki", "niv": 5, "icone": "recherche", "couleur": "#c9763a", "lieu": "place", "desc": "Kaki a caché cinq coffres sur l'île avant de rouvrir son atelier. Elle a aussi oublié où.", "regle": "Trouve les cinq coffres. En haut de l'écran, l'indice te dit si tu chauffes.", "objectif": {"genre": "coffres", "n": 5}, "gain": {"songes": 350, "eclats": 25, "objet": "cristal"}},
	3: {"id": "concours", "nom": "Concours du village", "heures": [10, 18], "hote": "aubin", "niv": 2, "icone": "coupe", "couleur": "#f2b33d", "lieu": "place", "desc": "Le jury fait le tour de l'île, un carnet à la patte, et note ce qui fait rêver.", "regle": "Demande sa note à {h} : plus l'île est belle, plus le prix est joli.", "objectif": {"genre": "concours", "n": 1}, "gain": {"songes": 0, "eclats": 20}},
	5: {"id": "course", "nom": "Course aux étoiles", "heures": [9, 19], "hote": "samare", "niv": 10, "icone": "chrono", "couleur": "#e8683c", "lieu": "place", "desc": "Samare a accroché des anneaux du belvédère au ponton avant d'ouvrir son magasin. Elle prétend les avoir comptés en courant.", "regle": "Passe dans tous les anneaux en moins de 75 secondes.", "objectif": {"genre": "course", "n": 1}, "gain": {"songes": 300, "eclats": 25, "objet": "jus_orange"}},
	6: {"id": "marche", "nom": "Marché nocturne", "heures": [18, 24], "hote": "grisou", "niv": 3, "icone": "boutique", "couleur": "#6b56b8", "lieu": "place", "desc": "Les étals sortent en même temps que les étoiles. On y trouve ce qu'on ne cherchait pas.", "regle": "Fais ton marché : les fleurs rares et les cristaux partent vite.", "objectif": {"genre": "marche", "n": 1}, "gain": {"songes": 0, "eclats": 0}},
}
## décor posé autour du centre, le temps de la fête : objet, x, z, angle, couleur
const DECOR := {
	"fleurs": [["arche_fleurie", 0, -2.6, 0], ["jardiniere", -2.4, -1.6, 40], ["jardiniere", 2.4, -1.6, -40], ["bouquet", 0, -1.4, 0], ["pot_fleurs", -3.0, 0.6, 0, 2], ["pot_fleurs", 3.0, 0.6, 0, 3], ["nappe", 0, 2.6, 10]],
	"peche": [["barque_fleurie", 3.4, -1.0, 60], ["tonneau", -2.6, -1.2, 0], ["caisse", -3.2, -0.4, 20], ["pancarte", 1.4, -2.2, 0]],
	"musique": [["gramophone", 0, -2.2, 0], ["lampions", -2.2, -2.8, 0], ["lampions", 2.2, -2.8, 0], ["borne_etoile", -3.2, 0.2, 0], ["borne_etoile", 3.2, 0.2, 0], ["pouf", -2.6, 1.8, 0, 1], ["pouf", 2.6, 1.8, 0, 3]],
	"recoltes": [["etal", -2.4, -1.8, 24], ["etal", 2.4, -1.8, -24, 1], ["panier_moisson", 0, -1.8, 0], ["citrouille", -3.4, 0.8, 0], ["citrouille", 3.4, 0.8, 0], ["epouvantail", 0, -3.0, 0]],
	"lanternes": [["lampions", -2.2, -2.6, 0], ["lampions", 2.2, -2.6, 0], ["lanterne_sol", -1.6, 1.4, 0], ["lanterne_sol", 1.6, 1.4, 0], ["lanterne_sol", 0, 2.4, 0], ["brasero", 0, -2.0, 0]],
	"neige": [["sapin_lumineux", 0, -2.6, 0], ["bonhomme_neige", -2.8, -1.0, 30], ["bonhomme_neige", 2.8, -1.0, -30], ["brasero", 2.6, 1.8, 0], ["nappe", -2.2, 2.0, 0, 1]],
	"voeux": [["borne_etoile", -2.0, 0.6, 0], ["borne_etoile", 2.0, 0.6, 0], ["telescope", 2.8, -0.6, 200]],
	"tresor": [["coffre", 0, -1.8, 0], ["pancarte", 1.4, -1.8, 0]],
	"concours": [["statue_etoile", 0, -2.2, 0], ["cloture_fleurie", -1.6, -2.4, 0], ["cloture_fleurie", 1.6, -2.4, 0]],
	"course": [["portillon", 0, -2.4, 0], ["caisse", 2.0, -2.0, 0]],
	"marche": [["etal", -2.2, -1.8, 20, 2], ["etal", 2.2, -1.8, -20, 3], ["lampions", 0, -3.0, 0], ["lanterne_sol", -3.4, 0.4, 0], ["lanterne_sol", 3.4, 0.4, 0], ["tonneau", 3.6, -1.0, 0]],
}

var here := {}                       ## évènement ouvert en ce moment
var center := Vector2.ZERO

var _deco: Poses
var _hidden := {}                    ## objets cachés à trouver : rang -> [nœud, interaction]
var _stars: Array = []               ## étoiles tombées : [nœud, interaction, durée]
var _t := 1.0
var _fall := 6.0
var _hint := ""


func _setup() -> void:
	_deco = Poses.new()
	main.world.add_child(_deco)
	_deco.setup(main.walk, main.inter, main.lights)
	_deco.viewer = main.player
	_deco.prefix = "f"
	_deco.decor = true


# --- calendrier ------------------------------------------------------------------------------------------------

static func of(n := -1) -> Dictionary:
	## Évènement de ce jour-là : la fête du dimanche, sinon le rendez-vous de la semaine.
	var f := Fetes.of(n)
	if not f.is_empty():
		return f
	var e: Dictionary = SEMAINE.get(Clock.weekday(n), {})
	if e.is_empty() or Jeu.level() < int(e.niv) or (e.hote != "aubin" and Habitants.state(e.hote) != "installe"):
		return {}
	return e


static func hours(e: Dictionary) -> Array:
	## Le projet « Le marché s'installe » ouvre le marché dès 10 h.
	return [10, 24] if e.get("id", "") == "marche" and Mairie.has("marche") else e.heures


static func opened(e: Dictionary) -> bool:
	return not e.is_empty() and Clock.is_between(float(hours(e)[0]), float(hours(e)[1]))


static func host(e: Dictionary, day := -1) -> String:
	## Une fête est tenue par un villageois : les marchands gardent leur magasin. Tant que personne n'habite l'île,
	## Aubin sort pour l'occasion. Une fois la fête ouverte, c'est le même jusqu'au bout.
	if e.has("tient"):
		return e.tient
	var folk := Residents.ids().filter(func(w: String) -> bool: return Habitants.state(w) != "" and Jeu.flag("rencontre_" + w))
	var home := folk.filter(func(w: String) -> bool: return Habitants.state(w) == "installe")
	if not home.is_empty():
		folk = home
	if folk.is_empty():
		return "aubin"
	folk.sort()
	return folk[absi(hash("%s|%d" % [e.get("id", ""), Clock.today() if day < 0 else day])) % folk.size()]


static func said(e: Dictionary, t: String, day := -1) -> String:
	## Le texte d'une fête, avec le nom de celui qui la tient.
	return t.replace("{h}", Db.habitants[host(e, day)].nom) if t.contains("{h}") else t


static func book(e: Dictionary) -> Dictionary:
	## Avancement de l'évènement du jour ; remis à zéro à chaque nouvelle date.
	var c: Dictionary = Jeu.state.calendrier
	var key := "%s@%d" % [e.id, Clock.today()]
	if c.get("jeu", {}).get("cle", "") != key:
		c["jeu"] = {"cle": key, "n": [], "fait": false, "de": int(Jeu.state.stats.get("poissons", 0))}
	return c.jeu


static func progress(e: Dictionary) -> int:
	var b := book(e)
	match e.objectif.genre:
		"peche":
			return int(Jeu.state.stats.get("poissons", 0)) - int(b.de)
		"cadeaux":
			var o: Dictionary = Jeu.state.calendrier.get("offerts", {})
			return o.qui.size() if int(o.get("jour", -1)) == Clock.today() else 0
		"fleurs":
			return b.n.size() + _bouquet(["fleur", "plant"]).size()
		"recoltes":
			return b.n.size() + _bouquet(["legume", "fruit"]).size()
		"concours":
			return 1
	return b.n.size()


static func _bouquet(types: Array) -> Array:
	## Objets différents de ces types que l'on a sur soi ou en réserve.
	var out := []
	for s: Array in Jeu.state.bag:
		if Db.items.has(s[0]) and Db.items[s[0]].type in types and not out.has(s[0]):
			out.append(s[0])
	for id: String in Jeu.pantry:
		if Db.items.has(id) and Db.items[id].type in types and (Db.items[id].type != "plant" or Db.items[id].has("fleur")) and not out.has(id):
			out.append(id)
	return out


# --- ouverture et décor ----------------------------------------------------------------------------------------------

func load_world() -> void:
	close()


func clear() -> void:
	close()
	if _deco.store.size() > 0:
		_deco.load_store({})


func scenery() -> Dictionary:
	## Décor de la fête en cours, pour les amis qui passent par là.
	return _deco.store


func show_scenery() -> void:
	## Chez un ami : on installe le décor de sa fête, sans ses épreuves.
	if not Jeu.guest():
		return
	_deco.load_store(Jeu.visite.get("fete", {}))
	for k: String in _deco.store:
		main.walk.rebuild_area(Vector2(_deco.store[k].x, _deco.store[k].z), 6.0)
		return


func world_ready() -> void:
	_t = 0.2


func new_day() -> void:
	_t = 0.2


func tick(delta: float) -> void:
	_t -= delta
	if not here.is_empty() and here.objectif.genre == "etoiles" and not main.inside:
		_shooting(delta)
	if _t > 0.0:
		return
	_t = 1.0
	if Jeu.guest():
		_follow()
		return
	var e := of() if Jeu.visite.is_empty() and not Jeu.creative() else {}
	if not opened(e):
		e = {}
	if e.is_empty() and here.get("prive", false) and opened(here):
		return
	if e.get("id", "") != here.get("id", ""):
		if not here.is_empty():
			close()
			main.hud.toast("La fête se termine. Quel joli moment.", Style.icon("note"))
		if not e.is_empty():
			open(e)
	if not here.is_empty():
		_guide()


func _follow() -> void:
	## Dans une partie privée animée par un ami : la même fête, au même endroit, avec ses épreuves pour chacun.
	if not Jeu.partner():
		return
	var p := Protocole.dict(Jeu.visite.get("fete_ici"))
	var id := Protocole.text(p.get("id"), 24)
	if id == here.get("id", ""):
		if not here.is_empty():
			_guide()
		return
	if not here.is_empty():
		close()
	if not Db.evenements.has(id):
		return
	var e: Dictionary = of()
	if Protocole.yes(p.get("prive")) or e.get("id", "") != id:
		e = Db.evenements[id].duplicate(true)
		e["id"] = id
		e["prive"] = true
		e["objectif"] = {"genre": "libre", "n": 1}
		e["gain"] = {"songes": 0, "eclats": 0}
		e["lieu"] = "place"
	here = e.duplicate()
	var who := Protocole.text(p.get("qui"), 16)
	here["tient"] = who if Db.habitants.has(who) else host(e)
	e = here
	center = Vector2(Protocole.real(p.get("x"), -80, 80), Protocole.real(p.get("z"), -80, 80))
	match String(e.objectif.genre):
		"lanternes":
			_hide("lanterne_papier", int(e.objectif.n), "Allumer", "ampoule")
		"coffres":
			_hide("coffre", int(e.objectif.n), "Ouvrir", "coffre")
	if not e.get("prive", false) and not book(e).get("vu", false):
		book(e)["vu"] = true
		main.news.push(e.nom, Style.icon(ICONS.get(e.icone, e.icone)), [[null, said(e, e.regle)]], Color(e.couleur), 6.0)


func open(what: Dictionary) -> void:
	var e := what.duplicate()
	e["tient"] = host(what)
	here = e
	center = _find_center(e)
	Partage.party = {"id": e.id, "x": center.x, "z": center.y, "prive": e.get("prive", false), "h": hours(e), "qui": e.tient}
	var store := {}
	var k := 0
	for d: Array in DECOR.get(e.id, []):
		var p := center + Vector2(d[1], d[2])
		if main.outside.check(d[0], p.x, p.y, float(d[3])) == "":
			k += 1
			store["fete%d" % k] = {"i": d[0], "x": p.x, "z": p.y, "r": float(d[3]), "v": int(d[4]) if d.size() > 4 else 0}
			if d[0] == "pancarte":
				store["fete%d" % k]["txt"] = said(e, e.regle)
	_deco.load_store(store)
	main.walk.rebuild_area(center, 5.0)
	main.world.refresh_grass(center, 5.0)
	match e.objectif.genre:
		"lanternes":
			_hide("lanterne_papier", int(e.objectif.n), "Allumer", "ampoule")
		"coffres":
			_hide("coffre", int(e.objectif.n), "Ouvrir", "coffre")
	var h: Villager = main.folk.all.get(host(e))
	if h:
		h.duty = {"p": [center.x, center.y - 1.0], "face": [0.0, 1.0], "anim": "idle", "expr": "content", "duree": [40, 60]}
	main.folk.gather()
	if not e.get("prive", false) and not book(e).get("vu", false):
		book(e)["vu"] = true
		main.news.push(e.nom, Style.icon(ICONS.get(e.icone, e.icone)), [[Style.icon("parler"), "%s t'attend %s" % [Db.habitants[host(e)].nom, {"ponton": "près du ponton", "belvedere": "au belvédère"}.get(e.lieu, "sur la place, devant ta maison")]], [null, said(e, e.regle)]], Color(e.couleur), 6.0)
		Son.play("bravo", -8.0)


const ICONS := {"potager": "graine", "lampe": "ampoule"}


func close() -> void:
	if here.is_empty():
		return
	for w in main.folk.all:
		main.folk.all[w].duty = {}
	here = {}
	Partage.party = {}
	_hint = ""
	if Jeu.guest():
		return
	_deco.load_store({})
	main.walk.rebuild_area(center, 5.0)
	for k in _hidden:
		_hidden[k][0].queue_free()
		main.inter.remove(_hidden[k][1])
	_hidden.clear()
	for s in _stars:
		s[0].queue_free()
		main.inter.remove(s[1])
	_stars.clear()
	main._refresh_goal()


func private_party(id: String) -> void:
	## Fête organisée par le joueur : le décor et les invités, sans épreuve ni récompense.
	var e: Dictionary = Db.evenements[id].duplicate(true)
	e["id"] = id
	e["prive"] = true
	e["heures"] = [Clock.hour, fposmod(Clock.hour + 3.0, 24.0)]
	e.erase("jour")
	e["objectif"] = {"genre": "libre", "n": 1}
	e["gain"] = {"songes": 0, "eclats": 0}
	e["lieu"] = "place"
	open(e)
	main.news.push("%s, pour le plaisir" % e.nom, Style.icon(ICONS.get(e.icone, e.icone)), [[null, "Les habitants arrivent sur la place."]], Color(e.couleur))


func _find_center(e: Dictionary) -> Vector2:
	## Place la plus dégagée autour de l'endroit prévu.
	var base := main.folk.place_of(e)
	var best := base
	var bs := -1.0
	var all: Array = DECOR.get(e.id, [])
	for ring in 5:
		if bs >= all.size() - ring * 0.5:
			break                        # plus loin, on ne fera pas mieux
		for k in (1 if ring == 0 else 10):
			var c := base + Vector2.from_angle(k * TAU / 10.0) * ring * 1.6
			if not main.walk.ground_ok(c.x, c.y) or main.walk.blocked(c, 0.4) or not main.walk.connected(main.batiments.threshold("maison"), c):
				continue
			var n := 0
			for d: Array in all:
				if main.outside.check(d[0], c.x + float(d[1]), c.y + float(d[2]), float(d[3])) == "":
					n += 1
			if n - ring * 0.5 > bs:
				bs = n - ring * 0.5
				best = c
	return best


func _hide(item: String, n: int, label: String, icon: String) -> void:
	## Cache des objets sur l'île, toujours aux mêmes endroits ce jour-là.
	var found: Array = book(here).n
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%d|%s" % [int(Jeu.monde.graine), Clock.today(), item])
	var spots := []
	for t in 600:
		if spots.size() >= n:
			break
		var p := Vector2(r.randf_range(-36, 36), r.randf_range(-34, 33))
		if main.world.data.zone(p.x, p.y) not in [IslandData.Zone.HERBE, IslandData.Zone.SABLE] or main.walk.blocked(p, 0.4) or main.garden.covers(p.x, p.y) or p.distance_to(center) < 9.0:
			continue
		if spots.any(func(q: Vector2) -> bool: return q.distance_to(p) < 10.0) or not main.walk.connected(main.batiments.threshold("maison"), p):
			continue
		spots.append(p)
	for k in spots.size():
		if found.has(k):
			continue
		var p: Vector2 = spots[k]
		var node := Node3D.new()
		node.position = main.world.ground_pos(p.x, p.y)
		var mi := Modeles.show(item)
		var s := 1.7 if item == "lanterne_papier" else 0.8
		mi.scale = Vector3.ONE * s
		mi.position.y = -mi.mesh.get_aabb().position.y * s
		mi.rotation.y = r.randf() * TAU
		node.add_child(mi)
		main.world.add_child(node)
		var i := main.inter.add(Interactable.make("cache", node.position, 1.2, label, icon, {"n": k}, 2))
		_hidden[k] = [node, i]


func _shooting(delta: float) -> void:
	## Nuit des vœux : des étoiles tombent près du joueur, on a le temps de les rejoindre.
	for k in range(_stars.size() - 1, -1, -1):
		_stars[k][2] -= delta
		_stars[k][0].rotation.y += delta * 1.6
		if _stars[k][2] <= 0.0:
			main.fx.burst("etoile", _stars[k][0].position, 6)
			_stars[k][0].queue_free()
			main.inter.remove(_stars[k][1])
			_stars.remove_at(k)
	_fall -= delta
	if _fall > 0.0 or _stars.size() >= 3 or book(here).n.size() >= int(here.objectif.n):
		return
	_fall = randf_range(6.0, 12.0)
	var pl := main.player.pos2()
	for t in 20:
		var p := pl + Vector2.from_angle(randf() * TAU) * randf_range(5.0, 13.0)
		if main.world.data.zone(p.x, p.y) == IslandData.Zone.EAU or main.walk.blocked(p, 0.35) or not main.walk.connected(pl, p):
			continue
		_drop_star(p)
		return


func _drop_star(p: Vector2) -> void:
	var node := Node3D.new()
	var mi := Modeles.show("poussiere_etoile", main.world.objet_mat)
	mi.scale = Vector3.ONE * 2.4
	node.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color("#ffe08a")
	l.light_energy = 1.6
	l.omni_range = 3.2
	l.position.y = 0.5
	node.add_child(l)
	main.world.add_child(node)
	var g := main.world.ground_pos(p.x, p.y) + Vector3(0, 0.25, 0)
	node.position = g + Vector3(-9, 22, -6)
	Son.play("magie", -10.0, 1.4)
	var tw := node.create_tween()
	tw.tween_property(node, "position", g, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		main.fx.burst("etoile", g, 16)
		Son.play("tic", -4.0, 1.6))
	var i := main.inter.add(Interactable.make("etoile_tombee", g, 1.3, "Attraper", "etoile", {}, 2))
	_stars.append([node, i, 26.0])


func _guide() -> void:
	## Indice « chaud, froid » de la chasse au trésor, compteur pour le reste.
	var e := here
	if e.objectif.genre not in ["coffres", "lanternes", "etoiles", "danse", "peche"]:
		_hint = ""
		return
	var n := progress(e)
	if book(e).fait:
		_hint = ""
	elif n >= int(e.objectif.n):
		_hint = "%s : retourne voir %s" % [e.nom, Db.habitants[host(e)].nom]
	else:
		_hint = "%s : %d/%d" % [e.nom, n, int(e.objectif.n)]
		if e.objectif.genre == "coffres" and not main.inside:
			var d := 999.0
			for k in _hidden:
				d = minf(d, Vector2(_hidden[k][1].pos.x, _hidden[k][1].pos.z).distance_to(main.player.pos2()))
			_hint += ", " + ("brûlant !" if d < 3.5 else ("chaud" if d < 8.0 else ("tiède" if d < 15.0 else ("froid" if d < 25.0 else "glacé"))))
	main._refresh_goal()


func goal_text() -> String:
	return _hint


# --- actions ------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"cache":
			var k: int = i.data.n
			book(here).n.append(k)
			main.fx.burst("etoile", i.pos + Vector3(0, 0.4, 0), 14)
			main.player.avatar.play_action("pickup")
			if here.objectif.genre == "coffres":
				Son.play("cadeau", -3.0)
				Jeu.earn(40)
			else:
				Son.play("magie", -5.0, 1.2)
			main.inter.remove(i)
			var n: Node3D = _hidden[k][0]
			var tw := n.create_tween()
			tw.tween_property(n, "position:y", n.position.y + (2.6 if here.objectif.genre == "lanternes" else 0.4), 1.6)
			tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.4)
			tw.tween_callback(n.queue_free)
			_hidden.erase(k)
			_guide()
			main.refresh_action()
			return true
		"etoile_tombee":
			book(here).n.append(Clock.hour)
			Son.play("songes", -4.0, 1.3)
			main.fx.burst("etoile", i.pos, 18)
			main.player.avatar.play_action("happy")
			for s in _stars.duplicate():
				if s[1] == i:
					s[0].queue_free()
					_stars.erase(s)
			main.inter.remove(i)
			if book(here).n.size() % 2 == 0:
				Jeu.add_item("poussiere_etoile")
			_guide()
			main.refresh_action()
			return true
	return false


func danced(with: Array) -> void:
	## Fête de la musique : on note avec qui le joueur a dansé.
	if here.is_empty() or here.objectif.genre != "danse":
		return
	var n: Array = book(here).n
	for w in with:
		if not n.has(w):
			n.append(w)
	_guide()


func menu(who: String) -> Array:
	if here.is_empty() or here.get("prive", false) or who != host(here):
		return []
	if here.id == "marche":
		return [{"t": "Voir l'étal", "vers": "action:marche"}]
	return [{"t": "Parle-moi de la fête" if here.has("jour") else here.nom, "vers": "action:fete"}]


func dialogue(n: String) -> bool:
	match n:
		"marche":
			main.dialogue_panel(BoutiquePanel.new("marche"), "Reviens quand tu veux. Enfin, avant minuit.")
			return true
		"fete":
			main.dlg._open(_talk())
			return true
		"fete:gain":
			_reward()
			return true
		"fete:donne":
			_bring()
			return true
		"fete:course":
			main._hold_dialogue = true
			main.dlg._finish()
			main.race.start.call_deferred()
			return true
	return false


func _talk() -> Dictionary:
	var e := here
	var b := book(e)
	var want := int(e.objectif.n)
	if b.fait:
		return Db._chain("f", ["Quelle journée ! J'ai déjà hâte de recommencer.|rieur|happy"], {}, 0, false, {})
	match e.objectif.genre:
		"concours":
			var r := Progres.reputation()
			return Db._chain("f", ["Alors, voyons ce carnet…|pensif|think", "Je te donne %d étoile%s sur cinq !|rieur|clap" % [int(r.etoiles), "s" if int(r.etoiles) > 1 else ""], "%s|content|nod" % r.conseil], {}, 0, false, {"action": "fete:gain"})
		"course":
			var c := Db._chain("f", [said(e, e.desc) + "|rieur", said(e, e.regle) + "|content"], {}, 0, false, {})
			var last: Dictionary = c.noeuds["l1"]
			last.erase("effets")
			last["choix"] = [{"t": "À vos marques !", "vers": "action:fete:course"}, {"t": "Plus tard", "vers": "non"}]
			c.noeuds["non"] = {"dit": "Je garde le chrono au chaud.", "expr": "content", "anim": "nod"}
			return c
		"fleurs", "recoltes":
			if progress(e) >= want:
				return Db._chain("f", [("Oh… toutes ces couleurs. C'est exactement ça, une fête.|surpris|clap" if e.objectif.genre == "fleurs" else "Hmm ! Croquant, sucré, parfait ! Je note : vingt sur vingt !|rieur|clap")], {}, 0, false, {"action": "fete:donne"})
	if progress(e) >= want:
		return Db._chain("f", ["Tu as réussi ! Je le savais, je l'avais dit à tout le monde !|rieur|happy", "Tiens, c'est pour toi. Et merci d'être là.|content"], {}, 0, false, {"action": "fete:gain"})
	return Db._chain("f", [said(e, e.desc) + "|rieur", said(e, e.regle) + "|content|nod"] + (["Pour l'instant : %d sur %d.|content" % [progress(e), want]] if progress(e) > 0 else []), {}, 0, false, {})


func _bring() -> void:
	## Prend trois choses différentes, les plus simples d'abord.
	var l := _bouquet(["fleur", "plant"] if here.objectif.genre == "fleurs" else ["legume", "fruit"])
	l.sort_custom(func(a: String, b: String) -> bool: return int(Db.items[a].valeur) < int(Db.items[b].valeur))
	for id: String in l.slice(0, int(here.objectif.n) - book(here).n.size()):
		if Jeu.use(id, 1):
			book(here).n.append(id)
	_reward()


func _reward() -> void:
	var e := here
	if e.is_empty() or book(e).fait:
		return
	book(e)["fait"] = true
	var g: Dictionary = e.gain
	var songes := int(g.get("songes", 0))
	if e.id == "concours":
		songes = int(Progres.reputation().etoiles) * 110
	var l := []
	if songes > 0:
		Jeu.earn(songes)
		l.append([Style.icon("songe"), "%d piécettes" % songes])
	if g.has("objet"):
		var n := 2 if Db.items[g.objet].type != "meuble" else 1
		Jeu.add_item(g.objet, n, true)
		l.append([Db.icon(g.objet), Db.item_name(g.objet)])
	if Db.items.has("souvenir_" + e.id):
		Jeu.add_item("souvenir_" + e.id, 1, true)
		l.append([Db.icon("souvenir_" + e.id), "Souvenir : %s" % Db.item_name("souvenir_" + e.id)])
	Jeu.gain(Jeu.share(0.05, int(g.get("eclats", 20))))
	Jeu.add_friendship(host(e), 6)
	if e.has("jour"):
		var learnt := Jeu.learn_from("fete:" + String(e.id))
		if learnt != "":
			l.append([Style.icon("marteau"), "Recette : %s" % Db.item_name(learnt)])
		Jeu.stat("fetes")
		Jeu.state.calendrier.get_or_add("reussies", {})[e.id] = Clock.today()
		Jeu.exploit.emit("z", e.id, 1)
	else:
		Jeu.stat("rendez_vous")
	Son.play("bravo", -2.0)
	main.fx.burst("etoile", Vector3(center.x, main.world.data.height(center.x, center.y) + 1.6, center.y), 26)
	main.news.push("%s : réussi !" % e.nom, Style.icon(ICONS.get(e.icone, e.icone)), l, Color(e.couleur))
	_guide()


func won_race() -> void:
	if not here.is_empty() and here.id == "course":
		_reward()
