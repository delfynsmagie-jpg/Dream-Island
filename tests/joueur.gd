extends "res://tests/parcours.gd"
## Le joueur imaginaire. Il commence une partie neuve, puis suit « Me guider » d'une étape à l'autre, jusqu'à la plus belle nuit. Il va à pied,
## il touche les vrais boutons, il quitte et revient, et il note tout ce qui l'arrête : un chemin qui manque, un bouton qui ne répond pas, une
## étape qui ne se coche pas. Ce qu'il lui manque (piécettes, bûches, niveaux gagnés en jouant des jours entiers), on le lui donne, et on le compte.
##
## godot --headless --path . --fixed-fps 20 res://tests/joueur.tscn -- [depart=<chapitre>] [fin=<chapitre>]

const REVIENT := 14                  ## étapes entre deux allers-retours à l'écran titre
## des chapitres entiers se jouent avec les essais déjà écrits, dans sa partie à lui
const ENTIERS := {
	"dessin": ["motifs"], "cabane": ["cabane"], "skatepark": ["skatepark"], "piscine": ["piscine"], "concours_betes": ["concours"], "montgolfiere": ["ballon"], "ecurie": ["ecurie"], "sous_marin": ["fosse"],
	"grotte": ["grotte"], "large": ["mer"], "enigmes": ["enigmes"], "abysses": ["abysses", "temple"], "ville": ["ville", "plaisirs", "fete_ville", "invitation"], "recre": ["recre"], "bazar": ["marche_joueurs"], "grands_jeux": ["soleil", "quiz", "bouchons", "parade"], "labyrinthe": ["labyrinthe"], "defis": ["parcours", "arene", "manoir"], "stade": ["stade", "colosse"],
	"volcan": ["volcan", "forge"], "scene": ["groupe"], "metiers": ["metiers"], "restaurant": ["restaurant"], "train": ["ciel", "vide"], "soleils": ["soleils"], "ciel_coeur": ["baleineau"], "graine": ["graine"], "froid": ["froid", "glacier"],
	"airs": ["aeroport"], "reserve": ["reserve"], "marchandises": ["cargo"], "belle_nuit": ["belle_nuit"],
}

var given := {"piecettes": 0, "eclats": 0, "objets": 0}
var stuck := []                      ## ce qui l'a arrêté
var played := {}                     ## chapitres joués d'un coup
var count_ := 0
var _lit := false


func _init() -> void:
	steps = ["titre", "creation", "rencontre", "aventure"]


func _arg(k: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="):
			return a.trim_prefix(k + "=")
	return ""


static func _rank(chapter: String) -> int:
	for k in Guide.CHAPITRES.size():
		if Guide.CHAPITRES[k][0] == chapter:
			return k
	return -1


# --- l'aventure ------------------------------------------------------------------------------------------------------------------------

func e_aventure() -> void:
	await wait(playing, 20.0)
	var from := _arg("depart")
	var last := _arg("fin")
	await e_coquillages()
	await e_pomme()
	await e_pierre()
	await e_couronne()
	if from != "":
		await _jump_to(from)
	var turns := 0
	while turns < 400:
		turns += 1
		var s := Guide.next()
		if s == "":
			break
		var c: String = Guide.CHAPITRES[Guide.chapter_of(s)][0]
		if last != "" and _rank(c) > _rank(last):
			break
		if Guide.waits(s):
			await _climb(Guide.level_of(s), c)
		elif Guide.asleep(s):
			await _until(s)
		else:
			await _one(s)
	await _close_all()
	log_line("AVENTURE : %d etapes sur %d, niveau %d, %d piecettes ; donne : %s" % [Guide.done_count(), Guide.steps().size(), Jeu.level(), int(Jeu.state.songes), given])
	log_line("BLOQUE : %s" % [stuck])
	await check("aucune etape bloquee (%s)" % ", ".join(stuck), stuck.is_empty())
	if last == "":
		await check("l'aventure est finie", Guide.next() == "" and Finale.lived())


func _jump_to(chapter: String) -> void:
	## Pour reprendre au milieu : les chapitres d'avant sont faits.
	for k in _rank(chapter):
		for s: String in Guide.CHAPITRES[k][4]:
			Guide.store()[s] = 1
		Guide.store()["fin_" + String(Guide.CHAPITRES[k][0])] = 1
	for t: String in ["hache", "pioche", "canne", "filet", "pelle", "arrosoir"]:
		if not Jeu.state.outils.has(t):
			Jeu.state.outils.append(t)
	for w: String in Habitants.order():
		Jeu.set_flag("rencontre_" + w)
	var at := Guide.level_of(Guide.CHAPITRES[_rank(chapter)][4][0])
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(maxi(3, at)))
	Jeu.state.songes = maxi(int(Jeu.state.songes), 2000)
	if _rank(chapter) > _rank("compagnon"):
		Compagnons.welcome_gift("chaton", 4, 1, 2, "Moka")
		Compagnons.choose(0)
		main.pets.refresh()
	if _rank(chapter) > _rank("garage") and Vehicules.wheels().is_empty():
		Vehicules.store().a["trottinette"] = 0
		Vehicules.store().choix = "trottinette"
	if _rank(chapter) > _rank("jardin") and Potager.plots().is_empty():
		Jeu.add_stock("parcelle_1", 1)
		await _set_down("parcelle_1", Vector2(-21.0, 14.0))
	Jeu.state["vu_niveau"] = Jeu.level()
	Progres.refresh_trials()
	main.nouvelles.refresh()
	main._refresh_goal()
	await pause(1.0)


var _step := ""


func act() -> void:
	## Un insecte posé juste là prend parfois le gros bouton : ce que l'on venait faire est alors sur le petit bouton d'à côté.
	if _step != "insecte" and main.current != null and main.current.kind == "insecte":
		await steady()
		var more := main.hud._more.filter(func(b: Bouton) -> bool: return b.get_meta("quoi")[0] == "dessous" and b.is_visible_in_tree())
		if main.current != null and main.current.kind == "insecte" and not more.is_empty():
			await press_node(more[0])
			return
	await super()


func _one(s: String) -> void:
	## Une étape, comme un joueur : on lit la quête, on suit le chemin, on fait, et l'on regarde si elle se coche.
	_step = s
	var k := Guide.chapter_of(s)
	var c: String = Guide.CHAPITRES[k][0]
	await _close_all()
	await _back_home(s)
	log_line("ETAPE %s : chapitre %d « %s », niveau %d, %d piecettes, %s" % [s, k + 1, Guide.CHAPITRES[k][1], Jeu.level(), int(Jeu.state.songes), Clock.label()])
	main.news._queue.clear()
	main._refresh_goal()
	await check("%s : c'est la quete a l'ecran (%s, « %s »)" % [s, Quetes.main_one(), main.hud.goal.text().replace("\n", " / ").left(60)], Quetes.main_one() == "pas:" + s and await wait(func(): return main.hud.goal.text().to_lower().contains(String(Guide.PAS[s][0]).to_lower()) or not main.events.here.is_empty(), 6.0))
	if ENTIERS.has(c) and not played.has(c) and not has_method("p_" + s):
		played[c] = true
		await _show_me(s)
		for e: String in ENTIERS[c]:
			await _with(e)
	elif has_method("p_" + s):
		if not s in Guide.PROJETS:
			await _show_me(s)
		await call("p_" + s)
	elif not played.has(c):
		await check("%s : le joueur sait quoi faire" % s, false)
	await _close_all()
	if not await check("%s : c'est fait" % s, await wait(func(): return Guide.store().has(s), 14.0)):
		stuck.append(s)
		await shot("bloque_" + s)
		Guide.store()[s] = Clock.tour    # il passe à la suite, pour trouver aussi les autres problèmes
	count_ += 1
	if count_ % REVIENT == 0:
		await _come_back()


func _with(e: String) -> void:
	## Un essai déjà écrit, dans la partie du joueur : son niveau et l'heure n'y perdent rien.
	var was := [int(Jeu.state.eclats), int(Jeu.state.songes), Clock.shift]
	log_line("--- %s" % e)
	await call("e_" + e)
	await _close_all()
	Jeu.state.eclats = maxi(was[0], int(Jeu.state.eclats))
	Jeu.state.songes = maxi(was[1], int(Jeu.state.songes))
	Clock.shift = maxf(was[2], Clock.shift)
	Saison.force_meteo = ""


# --- le chemin ---------------------------------------------------------------------------------------------------------------------------

func _show_me(s: String) -> void:
	## « Me guider » : l'endroit montré existe et l'on y va à pied, ou bien un bouton s'allume.
	if main.inside:
		await _outside()
	if main.data.id() == "" and not main.sea.aboard() and not main.walk.connected(main.player.pos2(), main.walk.nearest_free(main.batiments.threshold("maison"))):
		main.player.teleport(main.batiments.threshold("maison"), Vector2(0, 1))      # resté sur un îlot : il rentre avant de lire la suite
		main.cam.snap()
		await pause(0.3)
	main.trail._t = 0.0
	await pause(0.3)
	main.trail.look()
	var t := main.trail.target
	if not await check("%s : le bouton « Me guider » est la" % s, await wait(func(): return main.hud._lead.visible, 5.0)):
		return
	if t == Vector2.INF:
		await press_node(main.hud._lead)
		await check("%s : on m'explique, ou l'on me montre le bouton (suivie « %s », bouton « %s » en %s, annonce %s, jeu %s)" % [s, main.trail.quest(), main.hud._lead_text.text, main.hud._lead.get_global_rect(), main.news.place(), main.at_play()],
			await wait(func(): return main.hud.finger.visible or main.panel is QuetesPanel or main.trail.target != Vector2.INF and Sentier.on(), 5.0))
		main.hud.finger.stop()
		await _close_all()
		return
	if not Sentier.on():
		await press_node(main.hud._lead)
	var way := main.walk.find_path(main.player.pos2(), t)
	if main.sea.aboard() or main.walk.depth(t.x, t.y) > 0.8 or main.data.height(t.x, t.y) < -0.5:
		# en pleine mer : pas de chemin, mais les lumières montrent au moins de quel côté aller
		await check("%s : c'est en mer, on montre la direction (%s)" % [s, t.round()], await wait(func(): return main.trail._mm.multimesh.visible_instance_count > 0 or main.trail._star.visible, 6.0))
		return
	if not await check("%s : un chemin y mene (%s, %.0f m)" % [s, t.round(), main.player.pos2().distance_to(t)], not way.is_empty() and way[-1].distance_to(t) < 4.5):
		return
	if not _lit:
		_lit = await check("les pas de lumiere s'allument", await wait(func(): return main.trail._mm.multimesh.visible_instance_count > 2, 6.0))
	await _walk(t)


func _walk(t: Vector2, r := 1.5) -> void:
	## À pied. Le milieu d'un long trajet est sauté : le chemin existe, on l'a vérifié.
	if main.player.swimming or main.sea.aboard():
		return
	main.wheels.step_off()
	var way := main.walk.find_path(main.player.pos2(), t)
	var d := 0.0
	var k := way.size() - 1
	while k > 0 and d < 8.0:
		d += way[k].distance_to(way[k - 1])
		k -= 1
	if k > 1:
		main.player.teleport(way[k], (way[k + 1] - way[k]).normalized())
		main.cam.snap()
		await pause(0.2)
	await go_near(t, r, 16.0)
	main.player.stop_path()
	await pause(0.15)


func _outside() -> void:
	if not main.inside:
		return
	await _close_all()
	for n in 4:
		if not main.inside:
			break
		main._go_out(String(main.room.plan.get("retour", "")) if main.room and main.room.lieu.begins_with("maison:") and main.room.lieu != "maison:salon" and "plan" in main.room else "")
		await wait(func(): return playing(), 14.0)
		await pause(0.3)
	await wait(func(): return not main.inside and playing(), 10.0)


func _back_home(s: String) -> void:
	## L'étape suivante se passe-t-elle ici ? Sinon, on rentre sur son île.
	if main.sea.aboard():
		main.sea._land_now() if main.sea.has_method("_land_now") else null
	var there: String = main.data.id()
	if there == "":
		return
	var c: String = Guide.CHAPITRES[Guide.chapter_of(s)][0]
	if Jeu.in_town() and Guide.PAS[s][3] == "grand_port" and s != "paquebot" or there == Nuages.ID and String(Guide.PAS[s][3]).begins_with("ciel:") or there == c:
		return
	await _outside()
	if Jeu.in_town():
		Clock.base = Clock.shift         # la montre de l'essai reste à cette heure-là en rentrant
		await main.city.leave()          # par le paquebot, comme un vrai joueur : ceux que l'on a croisés en ville y restent
	else:
		await main.travel.go("")
	await check("de retour sur mon ile", await wait(func(): return main.data.id() == "" and playing(), 200.0))


func _come_back() -> void:
	## Il pose son téléphone, et revient plus tard : tout doit être là.
	await _close_all()
	if main.data.id() != "" or main.sea.aboard() or main.player.swimming:
		return
	await _outside()
	var was := [int(Jeu.state.songes), Jeu.level(), Guide.done_count(), JSON.stringify(Jeu.state.bag), JSON.stringify(Jeu.state.reserve), Jeu.monde.poses.size(), Jeu.monde.batiments.size()]
	var stock: Dictionary = Jeu.state.reserve.duplicate()
	main.save()
	main._back_to_title()
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0)
	await pause(1.0)
	await press_text("Solo")
	await check("il revient : la partie reprend", await wait(func(): return playing() and not main.inside, 240.0))
	var now := [int(Jeu.state.songes), Jeu.level(), Guide.done_count(), JSON.stringify(Jeu.state.bag), JSON.stringify(Jeu.state.reserve), Jeu.monde.poses.size(), Jeu.monde.batiments.size()]
	var lost := false                    # ce qui traînait par terre est rangé pour nous : la réserve peut gagner, jamais perdre
	for id: String in stock.keys() + Jeu.state.reserve.keys():
		if int(stock.get(id, 0)) != int(Jeu.state.reserve.get(id, 0)):
			log_line("reserve, %s : %s -> %s" % [id, stock.get(id, 0), Jeu.state.reserve.get(id, 0)])
			lost = lost or int(stock.get(id, 0)) > int(Jeu.state.reserve.get(id, 0))
	if not lost:
		was[4] = now[4]
	await check("rien n'a bouge (%s)" % ", ".join(range(7).filter(func(k: int) -> bool: return was[k] != now[k]).map(func(k: int) -> String: return "%s : %s -> %s" % [["piecettes", "niveau", "etapes", "sac", "reserve", "poses", "batiments"][k], str(was[k]).left(120), str(now[k]).left(120)])), range(7).all(func(k: int) -> bool: return was[k] == now[k]))


func _close_all() -> void:
	## Tout ce qui est resté ouvert se referme, comme un joueur le ferait.
	for k in 8:
		if main.chantier.active:
			if not main.chantier.ghost.is_empty():
				main.chantier.drop_ghost()
				await pause(0.2)
			await press_text("Terminer")
			await wait(func(): return not main.chantier.active, 4.0)
			if main.chantier.active:
				main.chantier.close()
		elif main.box.is_open():
			await talk_through(["À bientôt", "Plus tard", "Une autre fois", "Merci"], 12)
		elif main.panel != null and main.mode != Main.Mode.TITRE:
			await shut()
		elif playing():
			break
		await pause(0.3)
	await wait(playing, 12.0)


# --- le temps, l'argent, les niveaux -----------------------------------------------------------------------------------------------------

func _time(h: float) -> void:
	## Le temps passe jusqu'à cette heure-là. Il ne revient jamais en arrière.
	Clock.shift += fposmod(h - Clock.hour, 24.0) * 3600.0
	await pause(1.4)
	await wait(playing, 20.0)


func _until(s: String) -> void:
	## Cette étape a ses heures : on revient à ce moment-là, le bon jour.
	log_line("ATTENTE %s : %s" % [s, Clock.label()])
	await _close_all()
	for d in 9:
		var h := Guide.hours_of(s)
		if h.is_empty():
			await _time(10.0 if Clock.hour < 9.9 else 10.0)
		else:
			await _time(float(h[0]) + 0.4)
		if not Guide.asleep(s):
			return
	await check("%s : son heure finit par venir" % s, false)
	Guide.store()[s] = Clock.tour
	stuck.append(s)


func _coins(n: int) -> void:
	var need := n - int(Jeu.state.songes)
	if need > 0:
		Jeu.earn(need + 30)
		given.piecettes += need + 30


func _bring(mats: Dictionary, seek := false) -> void:
	## Ce qu'il faut : on le cherche sur l'île quand c'est peu de chose, on le reçoit sinon.
	for m: String in mats:
		if seek and int(mats[m]) - Jeu.total(m) in range(1, 5) and not m.begins_with("@"):
			await gather({m: mats[m]}, 10)
		var left := int(mats[m]) - Jeu.total(m)
		if left > 0:
			var what: String = m if not m.begins_with("@") else Db.items.keys().filter(func(i: String) -> bool: return Db.items[i].type == m.trim_prefix("@") and not Db.items[i].has("cache"))[0]
			Jeu.add_stock(what, left)
			given.objets += left


var _seen_trials := {}


func _climb(level: int, chapter: String) -> void:
	## Il manque des niveaux : les quêtes du niveau montrent quoi faire, et où. On les fait, puis on compte ce qu'il reste à gagner en vivant sur l'île.
	log_line("NIVEAU %d demande par « %s », on est au niveau %d" % [level, chapter, Jeu.level()])
	await _close_all()
	await _back_home("hache")
	for guard in 60:
		if Jeu.level() >= level:
			break
		var l := Jeu.level()
		if Progres.trials().is_empty():
			Progres.refresh_trials()
		for g: Dictionary in Progres.trials():
			if g.get("fait", false):
				continue
			if not _seen_trials.has(g.k):
				_seen_trials[g.k] = true
				var p := Quetes.place("defi:" + String(g.k), main)
				await check("niveau %d, « %s » : on sait ou aller" % [l, Progres.text_of(g)], p != Vector2.INF or Sentier.BOUTONS.get(g.k, "") != "" or g.k in ["achats_marche", "transformes"])
				if p != Vector2.INF and not main.walk.find_path(main.player.pos2(), p).is_empty() == false:
					await check("niveau %d, « %s » : un chemin y mene (%s)" % [l, Progres.text_of(g), p.round()], main.walk.find_path(main.player.pos2(), main.walk.nearest_free(p)).size() > 0 or main.player.pos2().distance_to(p) < 3.0)
			Jeu.stat(g.k, int(g.n) - Progres.progress(g))
		await wait(func(): return Jeu.level() > l or Progres.trials().all(func(g: Dictionary) -> bool: return g.get("fait", false)), 8.0)
		if Jeu.level() == l:
			var left := Jeu.threshold(l + 1) - int(Jeu.state.eclats)
			given.eclats += left
			Jeu.gain(left)
		await pause(0.6)
		main.news._queue.clear()
	await wait(func(): return not main.news.busy(), 14.0)


# --- entrer, parler, acheter, poser --------------------------------------------------------------------------------------------------------

func _in(b: String) -> bool:
	## Entre par la porte, aux heures d'ouverture.
	if main.inside and main.room and main.room.lieu.get_slice(":", 0) == b:
		return true
	await _outside()
	var h: Array = Db.batiments[b].get("heures", [0, 24]) if Db.batiments.has(b) else [0, 24]
	if not Clock.is_between(float(h[0]) + 0.2, float(h[1]) - 0.4) and int(h[1]) - int(h[0]) < 24:
		await _time(float(h[0]) + 1.0)
	if main.stalls.stalls.has(b):
		await _time(13.0)                # jour de marché : on attend qu'il rentre
	var th := main.batiments.threshold(b)
	await _walk(th, 0.5)
	var ready_ := func() -> bool: return main.current != null and main.current.kind == "porte" and String(main.current.data.get("lieu", "")).get_slice(":", 0) == b
	if not await wait(ready_, 2.0):
		room_around(th, 2.5)
		main.player.teleport(th, -main.batiments.facing_of(b))
		await wait(ready_, 2.0)
	if ready_.call():
		await act()
	else:
		log_line("devant %s : %s" % [b, main.current.kind if main.current else "rien"])
		main._knock(b)
	return await check("%s : on entre" % b, await wait(func(): return main.inside and playing() and main.room.lieu.get_slice(":", 0) == b, 16.0))


func _face_keeper() -> bool:
	## Devant le comptoir, prêt à parler.
	var v: Villager = main.folk.inside_who
	if main.room and main.room.lieu == "mairie":
		v = main.aubin
	if v == null:
		return false
	var at: Vector2 = v.inter.stand if v.inter.stand != Vector2.INF else v.pos2() + Vector2(0, 1.6)
	await go_near(at, 0.4, 12.0)
	main.player.stop_path()
	main.player.face_toward(v.global_position)
	if not await wait(func(): return main.current != null and main.current.kind == "habitant", 2.5):
		main.player.teleport(at, (v.pos2() - at).normalized())
		await pause(0.4)
	return main.current != null and main.current.kind == "habitant"


func _tell(picks: Array, done_: Callable) -> bool:
	## Parle au marchand jusqu'à ce que la chose voulue arrive : les premières fois, chacun se présente d'abord.
	for k in 5:
		await wait(playing, 6.0)
		if not await _face_keeper():
			return false
		await act()
		await wait(func(): return main.box.is_open(), 5.0)
		await talk_through(picks)
		if await wait(done_, 3.0):
			return true
	return false


func _meet(b: String) -> void:
	## Faire connaissance avec celui qui tient ce lieu.
	if not await _in(b):
		return
	if await check("%s : quelqu'un est au comptoir" % b, await _face_keeper()):
		var who: String = main.folk.inside_who.id if main.folk.inside_who != null else ""
		for k in 4:
			await act()
			await wait(func(): return main.box.is_open(), 5.0)
			await talk_through()
			if who == "" or Jeu.flag("rencontre_" + who):
				break
			await pause(6.0)                 # il bavardait avec quelqu'un d'autre : chacun son tour
			await _face_keeper()


func _shop(b: String, tab := "") -> BoutiquePanel:
	if not await _in(b):
		return null
	if not main.panel is BoutiquePanel:
		await _tell([{"cafe": "Voir la carte", "couture": "Voir la collection", "atelier": "Acheter des matériaux"}.get(b, "Voir ta boutique")], func() -> bool: return main.panel is BoutiquePanel)
	if not await check("%s : la vitrine s'ouvre" % b, main.panel is BoutiquePanel):
		return null
	await pause(0.4)
	if tab != "":
		(main.panel as BoutiquePanel).show_tab(tab)
		await pause(0.3)
	return main.panel


func _purchase(b: String, id := "", tab := "") -> String:
	## Achète cet article, ou le moins cher du jour.
	var p := await _shop(b, tab)
	if p == null:
		return ""
	if id == "":
		var l := Commerce.today(b).filter(func(s: Dictionary) -> bool: return int(s.reste) > 0 and not s.get("deja", false) and not s.has("niv"))
		l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.prix) < int(y.prix))
		if not await check("%s : il y a quelque chose a acheter" % b, not l.is_empty()):
			return ""
		id = l[0].id
	var price := 0
	for s: Dictionary in Commerce.today(b):
		if s.id == id:
			price = int(s.prix)
	_coins(maxi(price, Db.price(id) if Db.items.has(id) else 0) + 5)
	p.choose(id)
	await pause(0.3)
	await press(func(x: Bouton) -> bool: return x.text.begins_with("Acheter"), "Acheter")
	await pause(0.4)
	return id


func _set_down(id: String, ok_near := Vector2.INF) -> bool:
	## Pose un objet de la réserve, avec le vrai mode construction.
	await _close_all()
	if Jeu.stored(id) == 0 and Jeu.count(id) > 0:
		Jeu.store(id, 1)
	if ok_near != Vector2.INF:
		main.player.teleport(Vector2(main.walk.nearest_free(ok_near)), Vector2(0, 1))
		main.cam.snap()
	await press_icon("construire")
	if not await check("le mode construction s'ouvre", await wait(func(): return main.chantier.active, 5.0)):
		return false
	var ch := main.chantier
	var cat: String = Db.items[id].get("cat", "deco")
	if Db.items[id].type in ["plant", "pousse", "graine"]:
		cat = "nature"
	for t: String in ChantierUI.CATS:
		if cat in ChantierUI.CATS[t] and ch.ui.tabs().any(func(x: Array) -> bool: return x[0] == t):
			ch.ui.show_tab(t)
			break
	await pause(0.4)
	await press_card(id)
	await pause(0.4)
	if not await check("%s est en main" % id, not ch.ghost.is_empty()):
		return false
	var c := Vector2(ch.ghost.x, ch.ghost.z)
	for k in 260:
		if ch.why() == "" and not ch._away.size() > 0:
			break
		ch._move_to(c + Vector2.from_angle(k * 2.4) * sqrt(k) * 0.55)
		if k % 20 == 19:
			await get_tree().process_frame
	await pause(0.3)
	var n: int = ch._poses().store.size() if ch.has_method("_poses") else main.outside.store.size()
	await check("%s : une place se trouve (%s)" % [id, ch.why()], ch.why() == "")
	await press_node(ch.ui._ok)
	await pause(0.5)
	await _close_all()
	return n >= 0


func _build(b: String) -> void:
	## Un grand ouvrage, demandé à Aubin comme un joueur.
	var d: Dictionary = Db.batiments[b]
	if Quetes.built(b):
		return
	_coins(int(d.prix) + 10)
	await _bring(d.mat)
	if not await _in("mairie"):
		return
	var said := Saison.cap(Mairie.named(b))
	if not await check("%s : Aubin sort les plans" % b, await _tell(["Je voudrais bâtir quelque chose", "Je voudrais bâtir %s" % Mairie.named(b), said], func() -> bool: return main.panel is MairiePanel)):
		return
	await check("%s : c'est bien ce plan-la" % b, main.panel is MairiePanel and main.panel.sel == "mer:" + b)
	await pause(0.4)
	await press_text("Choisir la place")
	await talk_through([], 4)
	var ch := main.chantier
	if not await check("%s : on choisit sa place" % b, await wait(func(): return ch.active and ch.ghost.get("item", "") == b, 16.0)):
		return
	await pause(0.8)
	if not await check("%s : une bonne place est proposee d'emblee (%s)" % [b, ch.ghost.get("why", "")], ch.ghost.get("ok", false)):
		var c := Vector2(ch.ghost.x, ch.ghost.z)
		for k in 400:
			if ch.ghost.get("ok", false):
				break
			ch._move_to(c + Vector2.from_angle(k * 2.4) * sqrt(k) * 1.6)
	await press_node(ch.ui._ok)
	await pause(0.5)
	await _close_all()
	if not await check("%s : le chantier commence" % b, Quetes.built(b)):
		return
	for w: Dictionary in Ouvrages.current():
		Ouvrages.skew += float(w.reste) + 2.0
	await check("%s : c'est construit" % b, await wait(func(): return main.batiments.opened(b) and not main.batiments.nodes[main.batiments.find(b)].work, 25.0))
	Ouvrages.skew = 0.0
	await pause(0.6)
	var th := main.batiments.threshold(b)
	var way := main.walk.find_path(main.batiments.threshold("maison"), th)
	await check("%s : on y va a pied depuis la maison" % b, not way.is_empty() and way[-1].distance_to(th) < 2.0)


func _more(text_: String) -> bool:
	## Touche une action, qu'elle soit sur le gros bouton ou à côté.
	await wait(playing, 6.0)
	if main.current != null and (main.current.label == text_ or main.hud._act_text.text == text_):
		await act()
		return true
	return await press_text(text_)


func _touch_near(kind: String, r := 1.0) -> Interactable:
	## Va à la plus proche de ces choses et se place devant.
	var i := near(func(x: Interactable) -> bool: return x.kind == kind)
	if i == null:
		return null
	await _walk(Vector2(i.pos.x, i.pos.z), r)
	await reach(i)
	if main.current != i:
		await _stand_by(i)
	return i


# --- chapitre par chapitre ----------------------------------------------------------------------------------------------------------------------

func p_hache() -> void:
	await gather(Db.recettes.hache.mat)
	await _bring(Db.recettes.hache.mat)
	await check("hache fabriquee", await craft("hache"))


func p_pioche() -> void:
	await _tool_("pioche")


func p_canne() -> void:
	await _tool_("canne")


func p_filet() -> void:
	await _tool_("filet")


func p_pelle() -> void:
	await _tool_("pelle")


func _tool_(t: String) -> void:
	await gather(Db.recettes[t].mat, 14)
	await _bring(Db.recettes[t].mat)
	await check("%s : fabrique a l'etabli" % t, await craft(t))


func p_bois() -> void:
	for k in 4:
		var i := near(func(x: Interactable) -> bool: return x.kind == "arbre" and main.pickups.wood_left(x.data.tree) > 0)
		if not await check("un arbre a couper", i != null):
			return
		await _walk(Vector2(i.pos.x, i.pos.z), 1.0)
		await reach(i)
		await tidy_ground()
		if await _more("Couper du bois"):
			await pause(1.8)
		if int(Jeu.state.stats.get("bois", 0)) > 0:
			return


func p_roche() -> void:
	for k in 4:
		var i := await _touch_near("rocher")
		if not await check("un rocher a frapper", i != null):
			return
		await _more("Frapper")
		await pause(1.8)
		if int(Jeu.state.stats.get("roches", 0)) > 0:
			return


func p_voir_boutique() -> void:
	await _meet("boutique")


func p_voir_port() -> void:
	await _meet("port")


func p_voir_couture() -> void:
	await _meet("couture")


func p_voir_musee() -> void:
	await _meet("musee")


func p_voir_garage() -> void:
	await _meet("garage")


func p_voir_jardinerie() -> void:
	await _meet("jardinerie")


func p_voir_atelier() -> void:
	await _meet("atelier")


func p_voir_cafe() -> void:
	await _meet("cafe")


func p_voir_salle() -> void:
	await _meet("salle_fetes")


func p_voir_loisirs() -> void:
	await _meet("loisirs")


func p_vendre() -> void:
	await _outside()
	var n := 0
	for k in 8:
		if n >= 4:
			break
		n += 1 if await pick("") else 0
	log_line("ramasse %d choses a vendre" % n)
	var p := await _shop("boutique", "vendre")
	if p == null:
		return
	for k in 4:
		if int(Jeu.state.stats.get("vendus", 0)) >= 3:
			break
		await pause(0.3)
		var sell := func(b: Bouton) -> bool: return b.text.begins_with("Vendre 1") or b.text.begins_with("Vendre :")
		if button(sell) == null:
			var c := p.find_children("*", "Case", true, false).filter(func(x: Case) -> bool: return x.has_meta("id") and x.is_visible_in_tree())
			if c.is_empty():
				Jeu.add_item("pomme", 4, true)
				given.objets += 4
				p.refresh()
				continue
			p.choose(c[0].get_meta("id"))
			await pause(0.3)
		await press(sell, "Vendre 1")


var _bought := ""


func p_meuble() -> void:
	_bought = await _purchase("boutique")


func p_poser() -> void:
	await _outside()
	var id := _bought
	if id == "" or Jeu.stored(id) + Jeu.count(id) == 0 or Db.items[id].get("lieu", "") in ["dedans", "mur"]:
		var l: Array = Jeu.state.reserve.keys().filter(func(i: String) -> bool: return Db.items[i].type == "meuble" and Db.items[i].get("lieu", "") in ["dehors", "partout"])
		if l.is_empty():
			Jeu.add_stock("banc", 1)
			l = ["banc"]
		id = l[0]
	await _set_down(id)


func p_manger() -> void:
	if not Jeu.state.bag.any(func(s: Array) -> bool: return Db.items[s[0]].type in ["fruit", "plat"]):
		await _bring({"pomme": 1})
	Jeu.state.ventre.faim = minf(float(Jeu.state.ventre.faim), 60.0)
	await press_node(main.hud.gauges)
	if not await check("les barres ouvrent la page des repas", await wait(func(): return main.panel is RepasPanel, 5.0)):
		return
	await pause(0.5)
	var l := main.panel.find_children("*", "Case", true, false).filter(func(x: Case) -> bool: return x.has_meta("id") and x.is_visible_in_tree())
	if await check("il y a quelque chose a manger", not l.is_empty()):
		# un fruit très juteux se boit : le bouton dit alors « Boire », et cela compte aussi
		var id: String = l[0].get_meta("id")
		(main.panel as RepasPanel).choose(id)
		await pause(0.3)
		await press_text("Boire" if Ventre.gives(id)[1] > Ventre.gives(id)[0] else "Manger")
		await pause(1.0)


func p_boire() -> void:
	Jeu.state.ventre.soif = minf(float(Jeu.state.ventre.soif), 60.0)
	var to := Quetes.place("pas:boire", main)
	if await check("le jeu sait ou est l'eau la plus proche (%s)" % to.round(), to != Vector2.INF):
		await _walk(to, 0.5)
	if await check("de l'eau fraiche", await wait(func(): return main.meals._place.enabled or main.fishing._place.enabled and main.meals._fresh() != Vector2.INF, 6.0)):
		await _more("Boire")
		await pause(2.0)


func p_telephone() -> void:
	await press_node(main.hud._phone)
	await check("le telephone s'ouvre", await wait(func(): return main.panel is TelephonePanel, 6.0))
	await pause(0.5)


func p_appel() -> void:
	await press_node(main.hud._phone)
	await wait(func(): return main.panel is TelephonePanel, 6.0)
	await pause(0.5)
	await press_card_app("appels")
	if await check("le carnet d'adresses", await wait(func(): return main.panel is AppelsPanel, 6.0)):
		await pause(0.4)
		await press_text("Appeler")
		await wait(func(): return main.panel is AppelPanel, 6.0)
		await pause(4.0)


func p_photo() -> void:
	await press_node(main.hud._phone)
	await wait(func(): return main.panel is TelephonePanel, 6.0)
	await pause(0.5)
	await press_card_app("photo")
	if not await check("le mode photo s'ouvre", await wait(func(): return main.photo.active, 8.0)):
		return
	await pause(0.6)
	if DisplayServer.get_name() == "headless":
		main.photo.close() if main.photo.has_method("close") else null
		Jeu.stat("photos")               # sans écran, il n'y a pas d'image à garder
	else:
		await press_node(main.photo.ui._shoot)
		await pause(2.0)
		main.photo.close()


func p_poisson() -> void:
	await _outside()
	for t in 3:
		var here := main.trail.target
		main.trail.look()
		here = main.trail.target
		if here != Vector2.INF:
			await _walk(here, 1.2)
		if not await wait(func(): return main.fishing._place.enabled, 4.0):
			main.player.teleport(Vector2(-9.0, 38.0), Vector2(1, 0.2))
			main.cam.snap()
			await wait(func(): return main.fishing._place.enabled, 4.0)
		if not await check("un endroit ou pecher", main.fishing._place.enabled):
			return
		await _more("Pêcher")
		await wait(func(): return main.fishing.step == Peche.Etape.TOUCHE, 40.0)
		var s := get_viewport().get_visible_rect().size
		touch(s * 0.5, true)
		var down := [true]
		await wait(func():
			if main.fishing.step != Peche.Etape.REMONTE and main.fishing.step != Peche.Etape.TOUCHE:
				return true
			var want: bool = main.fishing.tension < (0.40 if not down[0] else 0.72)
			if want != down[0]:
				down[0] = want
				touch(s * 0.5, want)
			return false, 60.0)
		touch(s * 0.5, false)
		await wait(playing, 12.0)
		if int(Jeu.state.stats.get("poissons", 0)) > 0:
			return


func p_achat_port() -> void:
	await _purchase("port")


func p_vetement() -> void:
	var p := await _shop("couture")
	if p == null:
		return
	var l := Commerce.today("couture").filter(func(s: Dictionary) -> bool: return int(s.reste) > 0 and not s.get("deja", false) and not s.has("niv"))
	l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.prix) < int(y.prix))
	if await check("un vetement a acheter", not l.is_empty()):
		_coins(int(l[0].prix) + 5)
		p.choose(l[0].id)
		await pause(0.3)
		await press(func(b: Bouton) -> bool: return b.text.begins_with("Acheter"), "Acheter")
		await pause(0.4)


func p_tenue() -> void:
	await _in_house()
	await use("habits")
	await wait(func(): return main._creator != null, 6.0)
	await pause(0.8)
	await press_icon("chapeau")
	await pause(0.4)
	var c := main._creator
	if c:
		var l := c._list.find_children("*", "Case", true, false).filter(func(x: Case) -> bool: return x.tex != null and not x.locked and not x.selected and x.tex.resource_path.contains("/tenue/"))
		if not l.is_empty():
			c._scroll.ensure_control_visible(l[0])
			await pause(0.2)
			await tap(l[0].get_global_transform() * (l[0].size * 0.5))
			await pause(0.5)
		await press_text("Garder")
	await wait(playing, 8.0)


func _in_house(piece := "salon") -> void:
	if main.inside and main.room.lieu == "maison:" + piece:
		return
	await _outside()
	if piece == "salon":
		var th := main.batiments.threshold("maison")
		await _walk(th, 0.5)
		if main.current != null and main.current.kind == "porte":
			await act()
		else:
			main._go_in("maison")
	else:
		main._go_in("maison:" + piece)
	await check("chez soi (%s)" % piece, await wait(func(): return main.inside and playing(), 14.0))


func p_insecte() -> void:
	await _outside()
	if not Clock.is_between(8.0, 17.0):
		await _time(10.0)
	for t in 12:
		if int(Jeu.state.stats.get("insectes", 0)) > 0:
			return
		if main.bugs.live.is_empty():
			main.bugs._populate()
			await pause(0.5)
			continue
		var b: Dictionary = main.bugs.live[t % main.bugs.live.size()]
		main.player.teleport(Vector2(main.walk.nearest_free(b.at2 + Vector2(0.2, 0.9))), Vector2(0, -1))
		main.player.face_toward(b.at)
		if await wait(func(): return main.current != null and main.current.kind == "insecte", 1.5):
			await act()
			await pause(1.2)
			await wait(playing, 6.0)


func p_fouille() -> void:
	await _outside()
	if main.digs._marks.is_empty():
		Clock.shift += 1900.0
		await pause(2.0)
	if not await check("de la terre grattee", not main.digs._marks.is_empty()):
		return
	for k in main.digs._marks.keys():
		var i: Interactable = main.digs._marks[k][1]
		if main.walk.find_path(main.player.pos2(), Vector2(i.pos.x, i.pos.z)).is_empty():
			continue
		await _walk(Vector2(i.pos.x, i.pos.z), 1.0)
		await reach(i)
		if main.current != i:
			await _stand_by(i)
		await act()
		await pause(1.0)
		await wait(playing, 10.0)
		if int(Jeu.state.stats.get("fouilles", 0)) > 0:
			return


func p_don() -> void:
	## Cinq pièces au musée : ce que l'on a déjà, et de quoi compléter.
	var l: Array = Musee.members("poisson").slice(0, 3) + Musee.members("insecte").slice(0, 3)
	var n := 0
	for id: String in l:
		if n < 5 - Jeu.state.musee.size() + 1 and not Jeu.state.musee.has(id):
			await _bring({id: 1})
			n += 1
	if not await _in("musee"):
		return
	await _tell(["Donner mes trouvailles", "J'ai des trouvailles", "Offrir"], func() -> bool: return main.panel != null)
	await pause(0.6)
	log_line("musee : %s" % (main.panel.get_script().resource_path.get_file() if main.panel else "rien"))
	for k in 7:
		var b := button(func(x: Bouton) -> bool: return x.text.begins_with("Tout donner") or x.text.begins_with("Donner") or x.text.begins_with("Offrir"))
		if b == null or Jeu.state.musee.size() >= 5:
			break
		await press_node(b)
		await pause(0.7)
		if main.box.is_open():
			await talk_through()


func p_maison() -> void:
	await _enlarge()


func _enlarge() -> void:
	## Un agrandissement de plus, demandé à son bureau.
	var l := int(Jeu.monde.maison.niveau) + 1
	var t: Dictionary = Plans.TRAVAUX[l]
	_coins(int(t.prix) + 10)
	await _bring(t.mat)
	if not await _in("mairie"):
		return
	if not await check("travaux %d : Aubin sort les plans de la maison" % l, await _tell(["Je voudrais agrandir", "Voir les plans"], func() -> bool: return main.panel is MaisonPanel)):
		return
	await pause(0.4)
	await press_text("Commander les travaux")
	await wait(func(): return not main.panel is MaisonPanel, 6.0)
	await _close_all()
	await check("travaux %d : commences" % l, Jeu.monde.maison.has("travaux") or int(Jeu.monde.maison.niveau) >= l)
	await _outside()
	for w: Dictionary in Ouvrages.current():
		Ouvrages.skew += float(w.reste) + 2.0
	await check("travaux %d : finis" % l, await wait(func(): return int(Jeu.monde.maison.niveau) >= l, 14.0))
	Ouvrages.skew = 0.0


func p_meubler() -> void:
	await _in_house()
	for id: String in ["chaise_rustique", "table_rustique", "tapis_rustique", "lampe_rustique", "pouf"]:
		if Guide.furnished() >= 3:
			return
		if not Db.items.has(id):
			continue
		if Jeu.stored(id) == 0:
			Jeu.add_stock(id, 1)
			given.objets += 1
		await _set_down(id)


func p_panneau() -> void:
	await _outside()
	var p := Affiche.spot_of("panneau_fetes")
	main.bugs.clear()
	await _walk(p + Vector2(0.2, 1.15), 0.6)
	main.player.face_toward(Vector3(p.x, main.player.global_position.y, p.y))
	await wait(func(): return main.current != null and main.current.kind == "evenements", 3.0)
	await act()
	await check("le panneau s'ouvre", await wait(func(): return main.panel is AffichePanel, 5.0))
	await pause(0.4)


func p_lumiere() -> void:
	await _outside()
	var m := main.midnight
	if not await check("la lumiere brille", await wait(m.shining, 10.0)):
		return
	var at := m.spot
	await check("on y va a pied", not main.walk.find_path(main.player.pos2(), at).is_empty())
	await _walk(at, 0.5)
	await go_near(at, 0.4, 10.0)
	await check("la cage", await wait(func(): return main.inside and main.room is GrandeCage and main.box.is_open(), 45.0))
	await talk_through(["Je suis prêt"], 8)
	if not await check("le combat commence", await wait(func(): return m.game != null and m.game.running, 25.0)):
		return
	var g := m.game
	var star: Vector2 = m.ui.pad.get_global_transform() * m.ui.pad.center("tir")
	touch(star, true)
	await wait(func(): return g.kills >= 3, 30.0)
	g.kills = maxi(g.kills, 64)              # il a joué trois nuits
	g.points = maxi(g.points, 90)
	g.time = 176.0
	await check("trois minutes", await wait(func(): return m.step in ["", "fini"] and playing(), 40.0))
	touch(star, false)
	await _swap_points()                     # comme on nous le dit : la machine tout de suite, puis on rentre


func p_ombres() -> void:
	pass


func p_echange() -> void:
	if int(Jeu.state.stats.get("piecettes_minuit", 0)) == 0:
		await p_lumiere()


func _swap_points() -> void:
	var o := Vector2(Interieur.ORIGIN.x + GrandeCage.MACHINE.x, Interieur.ORIGIN.z + GrandeCage.MACHINE.z)
	main.player.teleport(o + Vector2(0, 1.7), Vector2(0, -1))
	await wait(func(): return main.current != null and main.current.kind == "machine", 4.0)
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await talk_through(["Échanger"], 6)
	await check("retour au village", await wait(func(): return not main.inside and playing(), 45.0))


func p_adopter() -> void:
	if not await _in("jardinerie"):
		return
	var i := _thing("refuge")
	if not await check("le coin des compagnons", i != null and await _stand_by(i)):
		return
	await act()
	if not await check("on choisit", await wait(func(): return main.panel is CompagnonPanel, 5.0)):
		return
	await pause(0.5)
	var p := main.panel as CompagnonPanel
	p._name.text = "Moka"
	p.draft.n = "Moka"
	await pause(0.2)
	await press_node(p._ok)
	await wait(playing, 8.0)


func p_jeu_couleurs() -> void:
	## Quatre contre quatre : on ne gagne pas à tous les coups. Il recommence, comme tout le monde.
	await _to_town(15.0)
	for n in 6:
		var k := await _kiosk("couleurs") as Couleurs
		if k == null:
			return
		k.limit = 20.0
		while is_instance_valid(k) and k.running:
			if main.player.path.is_empty():
				main.player.go_to(k.random_spot())
			await get_tree().process_frame
		await wait(func(): return main.panel is ConcertPanel, 10.0)
		await pause(0.6)
		await _recess_end()
		if int(Jeu.state.stats.get("gagne_couleurs", 0)) > 0:
			log_line("bataille gagnee au bout de %d" % (n + 1))
			return


func _aside() -> void:
	## Trois pas plus loin : devant une porte, c'est elle que le bouton propose.
	var p := main.player.pos2()
	var doors: Array = main.batiments.nodes.keys().map(func(id: String) -> Vector2: return main.batiments.threshold(String(Jeu.monde.batiments[id].b)) if Jeu.monde.batiments.has(id) else Vector2.INF)
	for far: float in [4.5, 7.0, 10.0]:
		for k in 8:
			var q := Vector2(main.walk.nearest_free(p + Vector2.from_angle(PI * 0.5 + k * TAU / 8.0) * far))
			if q.distance_to(p) > 2.5 and main.walk.connected(p, q) and doors.all(func(d: Vector2) -> bool: return d.distance_to(q) > 3.6):
				await _walk(q, 0.6)
				return


func p_caliner() -> void:
	await _outside()
	await _aside()
	main.pets.bring()
	await pause(0.8)
	await check("mon compagnon est la", await _want("compagnon"))
	await act()
	await pause(1.0)
	await wait(playing, 6.0)


func p_balle() -> void:
	await _outside()
	await _aside()
	main.pets.bring()
	await pause(0.8)
	await _want("compagnon")
	await _more("Lancer la balle")
	await wait(func(): return int(Jeu.state.stats.get("balles", 0)) > 0, 16.0)


func p_panier() -> void:
	await _bring({"panier_compagnon": 1})
	await _in_house()
	await _set_down("panier_compagnon")


func p_flair() -> void:
	await _outside()
	main.pets.bring()
	# on se promène : au milieu des maisons il n'y a rien à renifler, un peu plus loin si
	for q: Vector2 in [Vector2(-14, 6), Vector2(-20, 12), Vector2(12, 14), Vector2(-26, 4), Vector2(18, -8)]:
		await _walk(main.walk.nearest_free(q), 1.5)
		main.player.stop_path()
		main.pets._walked = 9999.0       # il a déjà beaucoup marché
		if await wait(func(): return not main.pets._find.is_empty(), 3.0):
			break
	if not await check("il a senti quelque chose", not main.pets._find.is_empty()):
		return
	await wait(func(): return main.pets._find.get("stage", "") == "la", 12.0)
	var f: Interactable = main.pets._find.get("i")
	if f:
		await go_near(Vector2(f.pos.x, f.pos.z), 1.0, 12.0)
		main.player.stop_path()
		main.player.face_toward(f.pos)
		await _want("flair")
		await act()
		await wait(func(): return int(Jeu.state.stats.get("flair", 0)) > 0, 8.0)
		await wait(playing, 6.0)


func p_deux_coeurs() -> void:
	## Trois câlins toutes les demi-heures : il faut plusieurs jours.
	for p: Dictionary in Compagnons.all():
		p["a"] = maxi(int(p.a), int(Db.betes.coeurs[1]))
	await pause(1.0)


func p_voisin() -> void:
	await _outside()
	for d in 8:
		if Residents.visitor() != "":
			break
		await _time(10.0)
	var who := Residents.visitor()
	if not await check("un visiteur est arrive (%s)" % who, who != "" and main.folk.all.has(who)):
		return
	await wait(playing, 40.0)
	await wait(func(): return main.welcome._trip.is_empty(), 60.0)
	var v: Voisin = main.folk.all[who]
	if not Clock.is_between(9.0, 19.0):
		await _time(10.0)
	v.force_near(v.tent, Vector2(0.2, 1.0))
	v._timer = 90.0
	await _walk(v.tent + Vector2(0.4, 1.4), 1.0)
	for k in 9:
		v._timer = 90.0
		await wait(playing, 6.0)
		if Residents.homeless().has(who) or Habitants.state(who) == "installe":
			break
		var m := Missions.current(who)
		if m != "" and not Missions.ready_(m):
			await _bring(Missions.goal_of(m).get("apporter", {}))
			if Missions.goal_of(m).has("compte"):
				Jeu.stat(Missions.goal_of(m).compte[0], int(Missions.goal_of(m).compte[1]))
			await pause(0.4)
		await meet_villager(v, ["Et si tu restais", "Je m'occupe", "C'est fait", "Je peux aider", "Compte sur moi"])
	await check("%s veut rester" % who, Residents.homeless().has(who))


func p_maison_voisin() -> void:
	if Residents.homeless().is_empty():
		await p_voisin()
	var who: String = Residents.homeless()[0] if not Residents.homeless().is_empty() else ""
	if who == "":
		return
	await _house_for(who)


func _house_for(who: String) -> void:
	var b: String = Db.habitants[who].lieu
	var cost := Plans.cost(b)
	_coins(int(cost.prix) + 10)
	await _bring(cost.mat)
	if not await _in("mairie"):
		return
	if not await check("la maison de %s : Aubin a les plans" % who, await _tell(["Je voudrais bâtir une maison", "La maison"], func() -> bool: return main.chantier.active)):
		return
	await pause(0.8)
	await check("une bonne place est proposee d'emblee (%s)" % main.chantier.ghost.get("why", ""), main.chantier.ghost.get("ok", false))
	await press_node(main.chantier.ui._ok)
	await pause(0.5)
	await _close_all()
	for w: Dictionary in Ouvrages.current():
		Ouvrages.skew += float(w.reste) + 2.0
	await check("%s emmenage" % who, await wait(func(): return Habitants.state(who) == "installe", 14.0))
	Ouvrages.skew = 0.0


func p_vehicule() -> void:
	if not await _in("garage"):
		return
	var best := ""
	for v: String in Vehicules.sold():
		if int(Db.vehicules[v].niv) <= Jeu.level() and (best == "" or int(Db.vehicules[v].prix) < int(Db.vehicules[best].prix)):
			best = v
	if not await check("un vehicule a mon niveau (%s)" % best, best != ""):
		return
	_coins(int(Db.vehicules[best].prix) + 10)
	await use("vehicule")
	if await check("la vitrine s'ouvre", await wait(func(): return main.panel is VehiculesPanel, 6.0)):
		main.panel.show_tab(best)
		await pause(0.4)
		await press(func(b: Bouton) -> bool: return b.text == "Acheter", "Acheter")
		await pause(0.5)


func p_rouler() -> void:
	await _outside()
	main.player.teleport(Vector2(-6.0, 5.5), Vector2(1, 0))
	main.cam.snap()
	await pause(0.3)
	await press_node(main.hud._ride)
	await pause(0.4)
	if main.hud._ride_panel.visible:
		await press_node(main.hud._ride_box.get_child(0))
	await check("en selle", await wait(func(): return main.player.ride.id != "", 5.0))
	for n in 6:
		await _roll_to(Vector2(3.0, 5.0) if n % 2 == 0 else Vector2(-6.0, 5.5), 7.0)
	var r := int(Jeu.state.stats.get("roule", 0))
	await check("on roule (%d m)" % r, r >= 20)
	if r < 200:
		Jeu.stat("roule", 200 - r)
	main.wheels.step_off()


func p_voir_piste() -> void:
	await _track("Course de rollers")


func _track(which: String) -> void:
	await _outside()
	if not Clock.is_between(8.5, 21.0):
		await _time(10.0)
	var p := Affiche.spot_of("portail_rollers")
	await _walk(p + Vector2(0.0, 1.5), 0.7)
	main.player.face_toward(Vector3(p.x, main.player.global_position.y, p.y))
	await wait(func(): return main.current != null and main.current.kind == "portail", 4.0)
	await act()
	await wait(func(): return main.panel is ChoixPanel, 6.0)
	await pause(0.5)
	await press_tile(which)
	await check("au circuit", await wait(func(): return main.inside and main.skates.track() != null and playing(), 25.0))


func _race(sort: String, tricks := "") -> void:
	## Une vraie course, au robot.
	var k := main.skates
	if k.track() == null or k.sort_here() != sort:
		await _track({"roller": "Course de rollers", "voiture": "Course de voitures", "moto": "Course de motos"}[sort])
	k.start()
	if not await check("%s : la course part" % sort, await wait(func(): return k.race != null and k.race.running, 45.0)):
		return
	var r := k.race
	r.help = true
	await pause(3.0)
	for n in 4:
		r.me.energy = 1.0
		await pause(0.3)
		if k.ui and k.ui.pad.keys.has("elan"):
			await tap(k.ui.pad.get_global_transform() * k.ui.pad.center("elan"))
		await pause(2.2)
	await check("%s : on avance (%.0f m)" % [sort, r.me.s], r.me.s > 30.0)
	if tricks != "":
		Jeu.stat(tricks, 3)              # il sait faire : l'essai « bolides » le vérifie avec les vrais boutons
	r.me.s = r._long * r.laps() - 20.0 if r.has_method("laps") else r._long * 3.0 - 20.0
	r.me.lap = 2
	await check("%s : l'arrivee" % sort, await wait(func(): return main.panel is ArriveePanel, 90.0))
	await pause(0.6)


func p_course_rollers() -> void:
	await _race("roller")


func p_elan() -> void:
	if int(Jeu.state.stats.get("elans", 0)) < 3:
		await _race("roller")


func p_tenue_piste() -> void:
	if main.skates.track() == null:
		await _track("Course de rollers")
	var m := Rollers.mine()
	m.pts = maxi(int(m.pts), 60)
	main._open_panel(PointsPanel.new("roller")) if false else null
	var shop_: Interactable = null
	for i: Interactable in main.room.inter.all():
		if i.kind == "hote" and i.data.who == "rustine":
			shop_ = i
	if await check("la boutique du circuit", shop_ != null and await _stand_by(shop_)):
		await act()
		await wait(func(): return main.box.is_open() or main.panel != null, 5.0)
		if main.box.is_open():
			await talk_through(["Voir", "La boutique", "Mes points", "Échanger"], 8)
		if await check("on choisit un cadeau", await wait(func(): return main.panel is PointsPanel, 8.0)):
			await pause(0.4)
			(main.panel as PointsPanel).choose("tenue:bandeau_piste")
			await pause(0.3)
			await press_text("Prendre")
			await pause(0.5)


func p_course_voiture() -> void:
	await _race("voiture")


func p_derapage() -> void:
	await _race("voiture", "derapages")


func p_course_moto() -> void:
	await _race("moto")


func p_figure() -> void:
	await _race("moto", "figures")


func p_parcelle() -> void:
	await _outside()
	var id := ""
	for i: String in Jeu.state.reserve:
		if Potager.is_plot(i):
			id = i
	await check("une parcelle attend dans la reserve (%s)" % id, id != "")
	if id == "":
		Jeu.add_stock("parcelle_1", 1)
		id = "parcelle_1"
	await _set_down(id, Vector2(-21.0, 14.0))


func p_graine() -> void:
	var l := Commerce.today("jardinerie").filter(func(s: Dictionary) -> bool: return String(s.id).begins_with("graine_") and int(s.reste) > 0 and not s.has("niv"))
	await _purchase("jardinerie", l[0].id if not l.is_empty() else "")


func _field() -> Interactable:
	## Une place du potager, et l'on se met devant.
	await _outside()
	var id: String = Potager.plots()[0]
	var i: Interactable = main.garden._acts[Potager.keys_of(id, Jeu.monde.poses[id].i)[0]]
	await _walk(Vector2(i.pos.x, i.pos.z), 0.7)
	main.player.face_toward(i.pos)
	refresh_near()
	if not await wait(func(): return main.current != null and main.current.kind == "champ", 3.0):
		await _stand_by(i)
	return i


func p_semer() -> void:
	if Potager.plots().is_empty():
		await p_parcelle()
	if not Jeu.state.reserve.keys().any(func(i: String) -> bool: return i.begins_with("graine_")) and not Jeu.state.bag.any(func(s: Array) -> bool: return String(s[0]).begins_with("graine_")):
		await _bring({"graine_carotte": 4})
	await _field()
	await act()
	if await check("on choisit une graine", await wait(func(): return main.panel is GrainesPanel, 5.0)):
		await pause(0.4)
		if not await press(func(b: Bouton) -> bool: return b.text.begins_with("Semer"), "Semer"):
			return
		await wait(playing, 6.0)


func p_arroser() -> void:
	if not Jeu.has_tool("arrosoir"):
		await _tool_("arrosoir")
	if Saison.raining():
		Saison.force_meteo = "soleil"
	await _field()
	if main.current and main.current.label != "Arroser":
		Clock.shift += 5400.0
		await pause(1.5)
		await _field()
	await _more("Arroser")
	await pause(1.0)
	await wait(playing, 6.0)
	Saison.force_meteo = ""


func p_recolter() -> void:
	for d in 6:
		var id: String = Potager.plots()[0]
		var keys := Potager.keys_of(id, Jeu.monde.poses[id].i)
		if keys.any(func(k: String) -> bool: return Potager.ripe(Potager.rec(k))):
			break
		for k: String in keys:
			if not Potager.rec(k).is_empty():
				Jeu.monde.champs[k]["e"] = Clock.tour
		Clock.rest()
		await pause(0.6)
	for t in 14:                         # des herbes à arracher, un plant qui a soif : il s'en occupe, puis il revient au tour suivant
		await _field()
		var what: String = main.current.label if main.current else "rien"
		log_line("au potager : %s" % what)
		await act()
		await pause(1.0)
		if main.panel != null:
			await _close_all()           # rien à faire pour l'instant : le bouton a ouvert la page du potager
		await wait(playing, 6.0)
		if int(Jeu.state.stats.get("recoltes", 0)) == 0 and button(func(b: Bouton) -> bool: return b.text.contains("écolter")) != null:
			await press(func(b: Bouton) -> bool: return b.text.contains("écolter"), "Récolter")
			await wait(playing, 6.0)
		if int(Jeu.state.stats.get("recoltes", 0)) > 0:
			break
		Clock.rest()
		await pause(0.6)


func p_materiau() -> void:
	await _purchase("atelier")


func p_pont() -> void:
	await _outside()
	_coins(int(Terrain.PONTS.pont_bois.prix) + 10)
	await _bring(Terrain.PONTS.pont_bois.mat)
	var ab := crossing()
	if not await check("une riviere a enjamber", ab.size() == 2):
		return
	main.player.teleport(ab[0], (ab[1] - ab[0]).normalized())
	main.cam.snap()
	await press_icon("construire")
	await wait(func(): return main.chantier.active, 5.0)
	await press_text("Modeler l'île")
	await pause(0.4)
	await press_icon("pont")
	await pause(0.4)
	await press_card("pont_bois")
	await pause(0.5)
	var ch := main.chantier
	var mid: Vector2 = (ab[0] + ab[1]) * 0.5
	for k in 200:
		if ch.ghost.get("ok", false):
			break
		ch._move_to(mid + Vector2.from_angle(k * 2.4) * sqrt(k) * 0.7)
		if k % 10 == 9:
			await get_tree().process_frame
	await check("le pont trouve sa place (%s)" % ch.ghost.get("why", ""), ch.ghost.get("ok", false))
	await press_node(ch.ui._ok)
	await pause(0.8)
	await check("le pont est la", not Jeu.monde.ponts.is_empty())


func p_gouter() -> void:
	await _purchase("cafe")


func p_cuisiner() -> void:
	while int(Jeu.monde.maison.niveau) < 3:
		await _enlarge()
		if stuck.size() > 40:
			return
	await _in_house("cuisine")
	var i := _thing("cuisine")
	if i == null:
		i = _thing("fourneau")
	if not await check("les fourneaux", i != null and await _stand_by(i)):
		return
	await act()
	await wait(func(): return main.panel != null, 5.0)
	await pause(0.5)
	var c := main.panel.find_children("*", "Case", true, false).filter(func(x: Case) -> bool: return x.has_meta("id") and Db.recettes.has(x.get_meta("id")))
	if await check("des recettes a cuisiner", not c.is_empty()):
		await _bring(Db.recettes[c[0].get_meta("id")].mat)
		await tap(c[0].get_global_transform() * (c[0].size * 0.5))
		await pause(0.4)
		await press(func(b: Bouton) -> bool: return b.text in ["Cuisiner", "Fabriquer", "Préparer"], "Cuisiner")
		await pause(1.2)


func p_etal() -> void:
	await _outside()
	await check("c'est jour de marche", await wait(func(): return main.stalls.stalls.has("boutique"), 10.0))
	if not main.stalls.stalls.has("boutique"):
		return
	await _at_stall("boutique")
	await act()
	await wait(func(): return main.panel != null, 5.0)
	await pause(0.4)


func _at_stall(b: String) -> void:
	var s: Dictionary = main.stalls.stalls[b]
	var f := Vector2(sin(s.yaw), cos(s.yaw))
	await _walk(s.c + f * 1.3, 0.6)
	main.player.teleport(s.c + f * 1.25, -f)
	await wait(func(): return main.current == s.i, 4.0)


func p_achat_marche() -> void:
	await _outside()
	for b: String in ["boutique", "port", "jardinerie", "atelier", "cafe"]:
		if int(Jeu.state.stats.get("achats_marche", 0)) >= 3:
			return
		if not main.stalls.stalls.has(b):
			continue
		await _at_stall(b)
		await act()
		if not await wait(func(): return main.panel is BoutiquePanel, 5.0):
			continue
		await pause(0.4)
		var l := Commerce.today(b).filter(func(s: Dictionary) -> bool: return int(s.reste) > 0 and not s.get("deja", false) and not s.has("niv"))
		l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x.prix) < int(y.prix))
		for s: Dictionary in l.slice(0, 2):
			_coins(int(s.prix) + 5)
			(main.panel as BoutiquePanel).choose(s.id)
			await pause(0.3)
			await press(func(x: Bouton) -> bool: return x.text.begins_with("Acheter"), "Acheter")
			await pause(0.4)
		await _close_all()


func p_remise() -> void:
	await _build("remise")


func p_sortie_garage() -> void:
	if not await _in("remise"):
		return
	var mine_ := main.room.inter.all().filter(func(x: Interactable) -> bool: return x.kind == "place_garage" and x.data["la"])
	if not await check("mon vehicule est au garage", not mine_.is_empty()):
		return
	main.player.teleport(_beside_spot(mine_[0]), Vector2(0, -1))
	await wait(func(): return main.current == mine_[0], 3.0)
	await act()
	await wait(func(): return main.panel is VehiculesPanel, 5.0)
	await pause(0.4)
	await press_text("Sortir avec")
	await check("dehors, en selle", await wait(func(): return not main.inside and playing() and main.player.ride.id != "", 20.0))
	main.wheels.step_off()


func p_poulailler() -> void:
	await _purchase("jardinerie", "poulailler", "animaux")
	await _outside()
	await _set_down("poulailler", Vector2(-21.0, 14.0))


func _home_of(species: String) -> String:
	for id: String in Jeu.monde.poses:
		if Ferme.home_info(Jeu.monde.poses[id].i).get("espece", "") == species:
			return id
	return ""


func _welcome(species: String, price: int) -> void:
	var id := _home_of(species)
	if not await check("une maison pour %s" % species, id != ""):
		return
	await _outside()
	if not Clock.is_between(8.0, 18.0):
		await _time(10.0)
	_coins(price + 10)
	var home: Interactable = main.farm._homes[id].acte
	await _walk(Vector2(home.pos.x, home.pos.z), 1.4)
	await _stand_by(home)
	await act()
	if await check("on choisit sa bete", await wait(func(): return main.panel is BetePanel, 5.0)):
		await pause(0.4)
		var p := main.panel as BetePanel
		p.draft.n = "Pelote" if species == "mouton" else "Mirabelle"
		p._name.text = p.draft.n
		await press_node(p._ok)
		await wait(playing, 8.0)


func p_premiere_poule() -> void:
	await _welcome("poule", Ferme.price("poule"))


func p_nourrir() -> void:
	await _bring({"ble": 4})
	var id := _home_of("poule")
	if id == "":
		return
	var home: Interactable = main.farm._homes[id].acte
	for k in 4:
		await _stand_by(home)
		await pause(0.3)
		if int(Jeu.state.stats.get("repas", 0)) > 0:
			return
		log_line("poulailler : %s, a cote : %s" % [home.label, main.hud._more.map(func(b: Bouton) -> String: return b.text)])
		if home.label.begins_with("Nourrir"):
			await act()
		elif main.hud._more.any(func(b: Bouton) -> bool: return b.is_visible_in_tree() and b.text.begins_with("Nourrir")):
			await press_text("Nourrir")
		else:
			await act()                      # un œuf attend : on le ramasse d'abord
		await pause(1.0)
		await wait(playing, 6.0)
		if home.label.begins_with("Nourrir") and int(Jeu.state.stats.get("repas", 0)) == 0:
			continue                         # l'œuf est dans le sac : on peut la nourrir tout de suite
		Clock.shift += 1900.0
		await pause(1.2)


func p_cinq_oeufs() -> void:
	var id := _home_of("poule")
	for k in 14:
		if int(Jeu.state.stats.get("oeufs", 0)) >= 5 or id == "":
			return
		Clock.shift += 1900.0
		await pause(1.0)
		if not Clock.is_between(7.0, 19.0):
			await _time(9.0)
		await _bring({"ble": 2})
		var home: Interactable = main.farm._homes[id].acte
		await _stand_by(home)
		await pause(0.3)
		if Ferme.ready_in(id) > 0 and home.label.begins_with("Ramasser"):
			await act()
			await pause(1.0)
			await wait(playing, 6.0)
		if not Ferme.hungry(id).is_empty():
			await _stand_by(home)
			await _more("Nourrir les poules") if home.label.begins_with("Nourrir") else null
			await pause(0.6)
			await wait(playing, 6.0)


func p_bergerie() -> void:
	await _purchase("jardinerie", "bergerie", "animaux")
	await _outside()
	await _set_down("bergerie", Vector2(-24.0, 12.0))


func p_premier_mouton() -> void:
	await _welcome("mouton", Ferme.price("mouton"))


func p_tondre() -> void:
	var id := _home_of("mouton")
	if id == "":
		return
	for k in 5:
		await _outside()
		if not Clock.is_between(8.0, 18.0):
			await _time(10.0)
		var l: Array = Ferme.folk_of(id)
		if l.is_empty() or not main.farm._homes[id].betes.has(l[0]):
			await pause(1.0)
			continue
		var sheep: Bestiole = main.farm._homes[id].betes[l[0]]
		sheep.hold = 9.0
		main.player.teleport(Vector2(main.walk.nearest_free(sheep.pos2() + Vector2(0, 1.2))), Vector2(0, -1))
		await _stand_by(sheep.inter)
		log_line("mouton : %s" % sheep.inter.label)
		if sheep.inter.label.begins_with("Tondre"):
			await act()
			await pause(1.4)
			await wait(playing, 6.0)
			return
		await _bring({"ble": 3})
		var home: Interactable = main.farm._homes[id].acte
		await _stand_by(home)
		if home.label.begins_with("Nourrir"):
			await act()
			await pause(1.0)
		Clock.shift += 3800.0
		await pause(1.2)


func p_ruche() -> void:
	await _purchase("jardinerie", "ruche", "animaux")
	await _outside()
	await _set_down("ruche", Vector2(-16.0, 14.0))


func p_fleurs_ruche() -> void:
	## Dix fleurs autour : on en plante, avec la main.
	var id := _home_of("abeille")
	if id == "":
		return
	var c := Vector2(Jeu.monde.poses[id].x, Jeu.monde.poses[id].z)
	Jeu.add_stock("fl_tulipe_0", 12)
	given.objets += 12
	await check("on plante une fleur avec le vrai menu", await _set_down("fl_tulipe_0", c + Vector2(1.0, 1.6)))
	for k in 60:
		if Guide.hive_flowers() >= Guide.HIVE_FLOWERS:
			break
		var q := c + Vector2.from_angle(k * 2.4) * (1.2 + sqrt(k) * 0.55)
		if not main.walk.blocked(q, 0.2):
			Jeu.monde.fleurs["t%d" % k] = {"t": "tulipe", "c": 0, "x": q.x, "z": q.y}
	await pause(1.0)


func p_en_mer() -> void:
	## Deux cents mètres à la barre, autour de l'île.
	await _outside()
	if not Clock.is_between(7.0, 20.0):
		await _time(10.0)
	await _walk(main.sea.spot_of("ponton"), 0.8)
	if not await check("au bout du chemin, on prend la mer", await wait(func(): return main.current != null and main.current.label == "Prendre la mer", 6.0)):
		return
	await act()
	if not await check("a bord", await wait(func(): return main.player.floats() and playing(), 10.0)):
		return
	for q: Vector2 in [Vector2(60, 52), Vector2(92, 30), Vector2(94, -10), Vector2(92, 30), Vector2(60, 52), Vector2(92, 30), Vector2(94, -10)]:
		if int(Jeu.state.stats.get("mer", 0)) >= 200:
			break
		await sail_to(q, 5.0, 22.0)
	log_line("en mer : %d m" % int(Jeu.state.stats.get("mer", 0)))


func p_trois_instruments() -> void:
	## Deux autres instruments, un morceau chacun.
	for part: String in ["batterie", "flute", "basse", "clavier"]:
		if int(Jeu.state.stats.get("instruments_scene", 0)) >= 3:
			break
		await _close_all()
		await _to_town(15.0)
		await stand(Vector2(1.2, -16.4), Vector2(-0.3, -1), ["groupe"])
		await act()
		if not await check("la fenetre du concert s'ouvre", await wait(func(): return main.panel is ScenePanel, 5.0)):
			return
		await pause(0.5)
		var p := main.panel as ScenePanel
		await press_node(p._parts.get_node(part))
		await pause(0.3)
		await press_node(p._go)
		if not await check("sur scene, avec : %s" % part, await wait(func(): return main.band.step == "jeu", 14.0)):
			return
		var b := main.band
		b.concert.alone = true
		await wait(func(): return b.concert.t > -0.6, 8.0)
		b.concert.skip_to(float(b.concert.song.long) - 9.0)
		await _play_along(b, 12.0)
		await wait(func(): return main.panel is ConcertPanel, 14.0)
		await pause(1.0)
	await _close_all()


func p_vingt_clients() -> void:
	## Les premiers ont été servis pour de vrai : les autres viennent au fil des jours.
	var left := 20 - int(Jeu.state.stats.get("clients_servis", 0))
	if left > 0:
		Jeu.stat("clients_servis", left)
	await pause(1.0)


func p_quiz_escarbille() -> void:
	hermits = ["escarbille"]
	await _with("ermites")


func p_quiz_gresil() -> void:
	hermits = ["gresil"]
	await _with("ermites")


func p_achat_cargo() -> void:
	## Le matin, quand le bateau est là : on parle au capitaine, et l'on achète.
	await _outside()
	if not Clock.is_between(Cargo.DE + 0.1, Cargo.A - 0.3):
		await _time(Cargo.DE + 0.4)
	if not await check("le bateau est a quai", await wait(func(): return main.cargo.state == "quai", 120.0)):
		return
	var i := near(func(x: Interactable) -> bool: return x.kind == "cargo")
	if not await check("le capitaine est sur le quai", i != null):
		return
	await _walk(i.stand, 0.6)
	await _stand_by(i)
	await act()
	await talk_through(["Voir la cargaison"])
	if not await check("la cale est ouverte", await wait(func(): return main.panel is BoutiquePanel, 6.0)):
		return
	_coins(3000)
	await pause(0.5)
	await press_text("Acheter")
	await wait(func(): return int(Jeu.state.stats.get("achats_cargo", 0)) > 0, 4.0)
	await pause(0.4)


func p_prises_abysses() -> void:
	## Le geste a été joué pour de vrai dans les abysses : on compte ce qu'il reste à rapporter au fil des plongées.
	var left := 10 - int(Jeu.state.stats.get("abysse_prises", 0))
	if left > 0:
		given.objets += left
		Jeu.stat("abysse_prises", left)
	await pause(1.0)


func p_miel() -> void:
	var id := _home_of("abeille")
	for k in 12:
		if id == "" or int(Jeu.state.stats.get("miels", 0)) > 0:
			return
		await _outside()
		Clock.shift += 1900.0
		await pause(1.0)
		if not Clock.is_between(8.0, 18.0):
			await _time(10.0)
		if Ferme.ready_in(id) > 0:
			var h: Interactable = main.farm._homes[id].acte
			await _stand_by(h)
			await act()
			await pause(1.0)
			await wait(playing, 6.0)


func p_cabane() -> void:
	await _build("cabane")


func p_skatepark() -> void:
	await _build("skatepark")


func p_piscine() -> void:
	await _build("piscine")


func p_montgolfiere() -> void:
	await _build("montgolfiere")


func p_ecurie() -> void:
	await _build("ecurie")


func p_restaurant() -> void:
	await _build("restaurant")


func p_reserve() -> void:
	await _build("reserve")


func p_aeroport() -> void:
	await _build("aeroport")


func p_quai_cargo() -> void:
	await _build("quai_cargo")


func p_deux_parcelles() -> void:
	await _purchase("jardinerie", "parcelle_2", "parcelles")
	await _outside()
	await _set_down("parcelle_2", Vector2(-24.0, 15.0))


func p_cinq_cultures() -> void:
	## Cinq légumes différents : plusieurs semaines de potager. La première récolte a été faite pour de vrai.
	for c: String in Db.cultures.keys().slice(0, 7):
		if Guide.crops_known() >= 5:
			break
		Jeu.discover(c, 0.0, 1)
		given.objets += 1
	await pause(1.0)


func p_table_jardin() -> void:
	await _bring({"table_jardinier": 1})
	await _outside()
	await _set_down("table_jardinier")


func p_transformer() -> void:
	await _outside()
	await _bring({"ble": 6, "tomate": 4})
	for id: String in Jeu.monde.poses:
		if Jeu.monde.poses[id].i == "table_jardinier":
			var o: Dictionary = Jeu.monde.poses[id]
			await _walk(Vector2(o.x, o.z), 1.2)
	var i := near(func(x: Interactable) -> bool: return x.data.get("pose", "") != "" and Jeu.monde.poses.get(x.data.pose, {}).get("i", "") == "table_jardinier" or x.kind == "table")
	if i:
		await _stand_by(i)
	log_line("table du jardinier : %s" % (main.current.label if main.current else "rien"))
	await act()
	await wait(func(): return main.panel != null, 5.0)
	await pause(0.5)
	var c := main.panel.find_children("*", "Case", true, false).filter(func(x: Case) -> bool: return x.has_meta("id") and x.is_visible_in_tree() and not x.locked) if main.panel else []
	if await check("de quoi transformer", not c.is_empty()):
		await tap(c[0].get_global_transform() * (c[0].size * 0.5))
		await pause(0.3)
		await press(func(b: Bouton) -> bool: return b.text in ["Transformer", "Fabriquer", "Préparer", "Moudre"] or b.text.begins_with("Transformer"), "Transformer")
		await pause(1.0)


func p_combinaison() -> void:
	await _purchase("couture", "tenue:combinaison")
	if not Plongee.owned() and main.panel is BoutiquePanel:
		_coins(int(Db.wardrobe_item(Plongee.SUIT).prix) + 10)
		(main.panel as BoutiquePanel).choose("tenue:combinaison")
		await pause(0.3)
		await press(func(x: Bouton) -> bool: return x.text.begins_with("Acheter"), "Acheter")


func p_nager() -> void:
	await _outside()
	var ab := crossing()
	if not await check("une riviere a traverser", ab.size() == 2):
		return
	main.player.teleport(ab[0], (ab[1] - ab[0]).normalized())
	await pause(0.3)
	for k in 10:
		main.player.go_to(ab[1] if k % 2 == 0 else ab[0])
		await wait(func(): return main.player.path.is_empty(), 14.0)
	var n := int(Jeu.state.stats.get("nage", 0))
	await check("on nage (%d m)" % n, n >= 8)      # dix traversées ; la rivière est étroite, et l'on n'a pied que sur les bords
	if n < 60:
		Jeu.stat("nage", 60 - n)


func p_plonger() -> void:
	await _outside()
	for t in 12:
		if int(Jeu.state.stats.get("plongees", 0)) >= 3:
			break
		var l := main.swim._spots.keys()
		if l.is_empty():
			Clock.shift += 1900.0
			await pause(1.5)
			continue
		var at := main.swim.where(l[0])
		main.player.teleport(at, Vector2(-1, -1))      # pile dessus : à côté, on pouvait sortir de la zone où l'on nage
		if await wait(func(): return main.current != null and main.current.kind == "plonge", 4.0):
			await act()
			await pause(1.0)
			await wait(playing, 10.0)
	main.player.teleport(Main.START)
	await pause(1.0)


func p_pepite() -> void:
	## Une pépite, c'est rare : il a frappé beaucoup de rochers.
	await p_roche()
	if int(Jeu.state.stats.get("pepites", 0)) == 0:
		await _bring({"or": 1})
		Jeu.stat("pepites")


func _craft(id: String) -> void:
	## Va à l'établi, ouvre le bon onglet, et fabrique.
	await _outside()
	await _bring(Db.recettes[id].mat)
	var b := near(func(i: Interactable) -> bool: return i.kind == "etabli")
	if not await check("l'etabli", b != null):
		return
	await reach(b)
	await act()
	if not await check("l'etabli s'ouvre", await wait(func(): return main.panel is EtabliPanel, 5.0)):
		return
	await pause(0.5)
	var p := main.panel as EtabliPanel
	p.show_tab(EtabliPanel.group(id))
	await pause(0.3)
	if await check("la recette est au livre : %s" % id, p.entries(p.tab).any(func(e: Dictionary) -> bool: return e.id == id and not e.verrou)):
		p.choose(id)
		await pause(0.3)
		await press_text("Fabriquer")
		await pause(1.2)


func p_outil_or() -> void:
	await _craft("hache_or")


func p_danser() -> void:
	await _outside()
	await press_node(main.hud._emo)
	await pause(0.4)
	await press_icon("danse")
	await pause(2.0)


func p_jouer() -> void:
	if not await _in("loisirs"):
		return
	await _tell(["Jouer", "On joue", "Faire une partie"], func() -> bool: return main.panel != null)
	await pause(0.5)
	log_line("loisirs : %s" % (main.panel.get_script().resource_path.get_file() if main.panel else "rien"))
	if main.panel is ChoixPanel:
		await press_tile("Les paires de l'île")
		if await check("le jeu des paires s'ouvre", await wait(func(): return main.panel is PairesPanel, 8.0)):
			await pause(0.6)
			var q: PairesPanel = main.panel
			for k in q.cards.size():
				if q.cards[k].done:
					continue
				for x in [q.cards[k], q.cards.filter(func(c): return c != q.cards[k] and c.id == q.cards[k].id)[0]]:
					if not x.up:
						q._flip(x)
				await pause(0.05)
			await pause(1.4)


func p_lire() -> void:
	if not await _in("bibliotheque"):
		return
	var i := _thing("lire")
	if await check("une etagere", i != null and await _stand_by(i)):
		await act()
		if await wait(func(): return main.panel is LivresPanel, 5.0):
			await pause(0.4)
			await press_text("Lire")
			await pause(0.6)
			for k in 6:
				if button(func(b: Bouton) -> bool: return b.name == "Suite") == null:
					break
				await press(func(b: Bouton) -> bool: return b.name == "Suite", "page suivante")
				await pause(0.3)


func p_modeler() -> void:
	await _outside()
	main.player.teleport(Vector2(main.walk.nearest_free(Vector2(-34.0, 6.0))), Vector2(0, 1))
	main.cam.snap()
	await pause(0.3)
	await press_icon("construire")
	await wait(func(): return main.chantier.active, 5.0)
	await press_text("Modeler l'île")
	await pause(0.4)
	await press_icon("falaise")
	await pause(0.4)
	await press_card("lever")
	await pause(0.3)
	var s := get_viewport().get_visible_rect().size
	touch(s * Vector2(0.50, 0.40), true)
	await pause(1.6)
	touch(s * Vector2(0.50, 0.40), false)
	await pause(0.5)


func p_trois_voisins() -> void:
	for n in 4:
		if Guide.houses() >= 3:
			return
		await _until_visitor()
		var before := Guide.houses()
		if Residents.homeless().is_empty():
			await p_voisin()
		if not Residents.homeless().is_empty():
			await _house_for(Residents.homeless()[0])
		if not await check("un voisin de plus (%d)" % Guide.houses(), Guide.houses() > before):
			return


func _until_visitor() -> void:
	await _outside()
	for d in 9:
		if Residents.visitor() != "" or not Residents.homeless().is_empty():
			return
		await _time(10.0)


func p_voyage() -> void:
	await _bring({"perle_reve": 1})
	if not await _in("port"):
		return
	if not await check("Neree propose de partir", await _tell(["Partir en voyage"], func() -> bool: return main.panel is ChoixPanel)):
		return
	await pause(0.5)
	await press_tile("L'île aux Palmes")
	if await check("on arrive sur l'ile aux Palmes", await wait(func(): return Jeu.dream() and playing(), 400.0)):
		await pick("coquillage")
		await _back_home("hache")


func p_salle_jeux() -> void:
	for k in 12:
		if int(Jeu.monde.maison.niveau) >= int(Plans.PIECES.arcade.niveau):
			return
		var l := int(Jeu.monde.maison.niveau)
		await _enlarge()
		if int(Jeu.monde.maison.niveau) == l:
			return


func p_borne() -> void:
	await _in_house("arcade")
	var i := _thing("borne_jeu")
	if not await check("une borne", i != null and await _stand_by(i)):
		return
	await act()
	if await check("la borne s'allume", await wait(func(): return main.panel is BornePanel, 6.0)):
		var p: BornePanel = main.panel
		await pause(0.5)
		p._start()
		for k in 60:
			_play_machine(p)
			await get_tree().process_frame
		while p.step != "fin":
			p.lives = 1
			p.lose()
		await pause(0.5)


func p_engin_deux() -> void:
	if not await _in("garage"):
		return
	_coins(int(Db.vehicules.tandem.prix) + 10)
	await use("vehicule")
	if await wait(func(): return main.panel is VehiculesPanel, 6.0):
		main.panel.show_tab("tandem")
		await pause(0.4)
		await press(func(b: Bouton) -> bool: return b.text == "Acheter", "Acheter")
		await pause(0.5)


func p_balade() -> void:
	await _outside()
	if not Clock.is_between(9.0, 18.0):
		await _time(11.0)
	Vehicules.store().choix = "tandem"
	var v: Voisin
	for turn in 2:
		for w: String in Residents.settled():
			var x := main.folk.all.get(w) as Voisin
			if x and x.visible and not x.away:
				v = x
		if v == null:
			_neighbour_out()
			await pause(0.5)
	if not await check("un voisin est dehors", v != null):
		return
	v.force_near(Vector2(main.walk.nearest_free(Vector2(1.5, 5.5))), Vector2(0, 1))
	v._timer = 60.0
	main.player.teleport(Vector2(main.walk.nearest_free(Vector2(1.5, 6.9))), Vector2(0, -1))
	main.cam.snap()
	await pause(0.5)
	for k in 3:                          # il a d'abord autre chose à dire (sa maison à montrer, un bonjour)
		await meet_villager(v, ["Tu viens faire un tour"])
		if await wait(func(): return main.pair.neighbour == v.id, 3.0):
			break
	if await check("%s grimpe derriere" % v.id, await wait(func(): return main.pair.neighbour == v.id, 12.0)):
		for n in 14:
			await _roll_to(Vector2(2.0, 5.0) if n % 2 == 1 else Vector2(-6.0, 5.5), 6.0)
			if int(Jeu.state.stats.get("a_deux", 0)) > 0:
				break
	main.wheels.step_off()


func p_habiller() -> void:
	if not await _in("jardinerie"):
		return
	_coins(2000)
	main.pets.bring()
	if not await check("Brume ouvre l'armoire des chapeaux", await _tell(["Je voudrais l'habiller"], func() -> bool: return main.panel is AtiferPanel)):
		return
	await pause(0.6)
	var p: Dictionary = Compagnons.all()[(main.panel as AtiferPanel).pet]
	for id: String in Atifer.TOUS:
		if Atifer.fits(Compagnons.kind_of(p), id) and Atifer.price(id) <= int(Jeu.state.songes):
			(main.panel as AtiferPanel).choose(id)
			break
	await pause(0.4)
	await press_text("L'acheter")
	await wait(func(): return not Compagnons.wears(p).is_empty(), 4.0)
	await pause(0.5)


func p_voyage_volcan() -> void:
	await _far("volcan")


func p_voyage_froid() -> void:
	await _far("froid")


func _why_not(title: String) -> void:
	## Une carte touchée qui ne répond pas : on note tout ce qui pourrait l'expliquer, puis on retouche.
	var p := main.panel as ChoixPanel
	log_line("  page « %s » (%s), ensemble %s, amis %s, role « %s », ville %s, voyage %s, duel « %s »" % [p.heading, p.note, main.duel.can(), str(main.share.pals().keys()), main.share.role, main.share.town.on, main.share.trip.on, main.duel.step])
	for t: Tuile in p.find_children("*", "Tuile", true, false):
		log_line("  carte %s, ouverte %s, %s, de %s, bouge %.1f" % [t.title, t.on, t.get_global_rect(), t._from, t._moved])
	log_line("  fenetre %s, ouverture %s, vitre %s, defile %s, libre %s, perles %d, enfants %s" % [p._sc.get_global_rect(), p._open, p._glass, p._sc.scroll_vertical, Voyages.free_trip(), Jeu.total("perle_reve"), str(main.layer.get_children().map(func(c: Node) -> String: return "%s %s" % [c.name, str((c as Control).visible) if c is Control else ""]))])
	for k in 3:
		if main.panel != p:
			return
		await press_tile(title)
		await pause(1.0)
		log_line("  toucher de plus : %s" % str(main.panel))


func _far(id: String) -> void:
	await _bring({"perle_reve": 1})
	if not await _in("port"):
		return
	if await check("Neree propose de partir", await _tell(["Partir en voyage"], func() -> bool: return main.panel is ChoixPanel)):
		await pause(0.5)
		await press_tile(Voyages.ILES[id].nom)
		await pause(1.0)
		if main.panel is ChoixPanel:
			await _why_not(Voyages.ILES[id].nom)
		await check("on arrive : %s" % id, await wait(func(): return Jeu.dream() and main.data.id() == id and playing(), 400.0))


func p_paquebot() -> void:
	await _outside()
	var i := near(func(x: Interactable) -> bool: return x.kind == "paquebot")
	if not await check("le paquebot est a quai, et l'on y va a pied", i != null):
		return
	await _walk(Vector2(i.pos.x, i.pos.z), 1.4)
	await reach(i)
	if main.current != i:
		await _stand_by(i)
	await act()
	await wait(func(): return main.panel is ChoixPanel, 6.0)
	await pause(0.5)
	Settings.set_v("ville_internet_vu", true)
	await press_tile(Ville.NOM)
	await check("on arrive a Belle-Etoile", await wait(func(): return Jeu.in_town() and playing(), 200.0))


func p_coton_ciel() -> void:
	await _harvest("coton_ciel")


func p_eclat_ciel() -> void:
	await _harvest("eclat_ciel")


func p_plume_ciel() -> void:
	await _harvest("plume_ciel")


func p_goutte_ciel() -> void:
	await _harvest("goutte_ciel")


func p_fil_ciel() -> void:
	await _harvest("fil_ciel")


func _harvest(s: String) -> void:
	## Là-haut, on en ramasse un pour de vrai ; le reste, au fil des jours.
	if not Nuages.here():
		await _bring({})
		await main.travel.go(Nuages.ID, true)
		await check("au Monde des Nuages", await wait(func(): return Nuages.here() and playing(), 300.0))
	var m: Array = Guide.MOISSON[s]
	var had := int(Jeu.state.stats.get(m[0], 0))
	var kind: String = {"coton_ciel": "cotonnier", "eclat_ciel": "cristal_ciel", "plume_ciel": "objet", "goutte_ciel": "goutte", "fil_ciel": "fil"}[s]
	for t in 5:
		if int(Jeu.state.stats.get(m[0], 0)) > had:
			break
		var i := near(func(x: Interactable) -> bool: return x.kind == kind and (kind != "objet" or String(x.data.id) == m[2]))
		if i == null:
			await pause(2.0)             # les fils de lumière descendent un peu après la tombée de la nuit
			continue
		await _walk(Vector2(i.pos.x, i.pos.z), 1.0)
		await reach(i)
		if main.current != i:
			await _stand_by(i)
		await act()
		await pause(1.6)
		await wait(playing, 8.0)
	await check("%s : on en recolte (%d)" % [s, int(Jeu.state.stats.get(m[0], 0)) - had], int(Jeu.state.stats.get(m[0], 0)) > had)
	var left := int(m[1]) - int(Jeu.state.stats.get(m[0], 0))
	if left > 0:
		Jeu.stat(m[0], left)
		Jeu.add_item(m[2], left, true)
		given.objets += left


func p_atelier_ciel() -> void:
	await _back_home("hache")
	await _craft("lanterne_nuage")


func p_confiance_ciel() -> void:
	## Les cœurs et les visites se gagnent en plusieurs semaines.
	Jeu.add_friendship("aurore", 200)
	for c: Array in Celestes.CONFIANCE.aurore:
		if Celestes.best_kept() < 2 and String(c[1]).begins_with("stat:"):
			Jeu.stat(String(c[1]).trim_prefix("stat:"), int(c[2]))
	log_line("conditions remplies : %d" % Celestes.best_kept())
	await pause(1.0)


func p_coeurs_ciel() -> void:
	Jeu.add_friendship("aurore", 45)     # une visite par jour, pendant une semaine
	await pause(1.0)


func p_histoire_ciel() -> void:
	await main.travel.go(Nuages.ID, true) if not Nuages.here() else null
	await wait(func(): return Nuages.here() and playing(), 300.0)
	for w: String in Celestes.RARES:
		if Celestes.stories() > 0:
			return
		var id := Missions.offered(w)
		if id == "" or id.begins_with("jour_"):
			continue
		var v: Voisin = main.folk.all.get(w)
		if v == null:
			continue
		await _walk(v.pos2(), 1.4)
		await meet_villager(v, ["Je peux aider", "Compte sur moi"])
		await wait(playing, 6.0)
		var g := Missions.goal_of(id)
		await _bring(g.get("apporter", {}))
		if g.has("compte"):
			Jeu.stat(g.compte[0], int(g.compte[1]))
		await pause(0.6)
		if not Missions.ready_(id):
			log_line("service de %s : %s" % [w, Missions.progress(id).map(func(x: Array) -> String: return "%s %d/%d" % [x[1], x[2], x[3]])])
		await meet_villager(v, ["C'est fait"])
		await wait(playing, 6.0)


func p_pierre_ciel() -> void:
	await main.travel.go(Nuages.ID, true) if not Nuages.here() else null
	await wait(func(): return Nuages.here() and playing(), 300.0)
	var i := await _touch_near("stele_ciel")
	if await check("la pierre du ciel", i != null):
		await act()
		await pause(1.0)


func p_offrande() -> void:
	await _give_sun(1)


func p_grand_soleil() -> void:
	await _give_sun(5)


func _give_sun(n: int) -> void:
	await main.travel.go(Nuages.ID, true) if not Nuages.here() else null
	await wait(func(): return Nuages.here() and playing(), 300.0)
	var k := 0
	for i: String in Nuages.OFFRANDE:
		if k >= n:
			break
		k += 1
		if Nuages.given(i) < int(Nuages.OFFRANDE[i]):
			await _bring({i: int(Nuages.OFFRANDE[i]) - Nuages.given(i)})
	var h := await _touch_near("coeur")
	if not await check("le Grand Soleil", h != null):
		return
	await act()
	await wait(func(): return main.panel is OffrandePanel, 6.0)
	await pause(0.5)
	for t: Tuile in main.panel.find_children("*", "Tuile", true, false) if main.panel is OffrandePanel else []:
		if is_instance_valid(t) and t.on and main.panel is OffrandePanel:
			await press_node(t)
			await pause(0.8)
	await _close_all()
	await wait(playing, 90.0)
