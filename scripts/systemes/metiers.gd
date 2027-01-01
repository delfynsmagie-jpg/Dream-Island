class_name Metiers
extends Systeme
## Les petits métiers de Belle-Étoile : servir à La Casserole d'Étoiles, composer des bouquets à La Verrière, faire la tournée du courrier.
## Trois rangs par métier. Le rang suivant s'ouvre avec deux étoiles. Payé en piécettes, comme les autres jeux : entier pour les premiers de la journée.

const LISTE := {
	"service": {"nom": "Le service", "chef": "cumin", "lieu": "casserole", "icone": "manger", "aide": "Touche un plat, puis le client qui l'a commandé. Son anneau se vide : plus tu vas vite, plus il laisse de pourboire.",
		"invite": "Besoin d'aide en salle ?", "bouton": "Mettre le tablier"},
	"bouquets": {"nom": "Les bouquets", "chef": "eglantine", "lieu": "verriere", "icone": "fleur", "aide": "Compose le même bouquet que sur l'image. Attention aux couleurs : une fleur en trop, et le client fait la moue.",
		"invite": "Je peux faire des bouquets ?", "bouton": "Composer des bouquets"},
	"tournee": {"nom": "La tournée", "chef": "nougat", "lieu": "", "icone": "lettre", "aide": "On te prête un vélo. Chaque porte à livrer a son étoile au sol : passe dessus, le colis est livré. L'ordre est libre.",
		"invite": "Tu as des colis à livrer ?", "bouton": "Faire la tournée"},
}
const RANGS := ["Apprenti", "Confirmé", "Maître"]
const PAIE := [70, 110, 160]
const PLEINS := 4                    ## services payés en entier chaque jour, tous métiers confondus
const VISEES := [0.40, 0.65, 0.85]
const CHARIOT := Vector2(-14.6, 38.9)

var step := ""                       ## « », puis le métier en cours
var game: Node
var ui: Control

var _stand: Interactable
var _cart: Node3D
var _asked := false
var _room_acts: Array[Interactable] = []


# --- ce que l'on a déjà fait -------------------------------------------------------------------------------------------------------------

static func mine() -> Dictionary:
	return Ville.store().get_or_add("metiers", {"etoiles": {}, "jour": "", "n": 0, "faits": 0})


static func stars(job: String, rank: int) -> int:
	return int(mine().etoiles.get("%s:%d" % [job, rank], 0))


static func total() -> int:
	return mine().etoiles.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)


static func open_rank(job: String, rank: int) -> bool:
	return rank == 0 or stars(job, rank - 1) >= 2


static func stars_for(s: float) -> int:
	return VISEES.filter(func(v: float) -> bool: return s >= v).size()


static func open_to_me() -> bool:
	return Jeu.open("metiers") or Jeu.loose()


# --- où l'on se présente ------------------------------------------------------------------------------------------------------------------

func clear() -> void:
	if step != "":
		_clear()
	if _stand:
		main.inter.remove(_stand)
	_stand = null
	if is_instance_valid(_cart):
		_cart.queue_free()               # le chariot du facteur reste en ville
	_cart = null


func load_world() -> void:
	if not Jeu.in_town():
		return
	_cart = Node3D.new()
	_cart.name = "Chariot"
	main.world.add_child(_cart)
	_cart.position = Vector3(CHARIOT.x, main.data.height(CHARIOT.x, CHARIOT.y), CHARIOT.y)
	_cart.rotation.y = deg_to_rad(18.0)
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("metiers", "chariot")
	m.material_override = Modeles.objet()
	m.layers = 1 | 4
	m.visibility_range_end = 60.0
	_cart.add_child(m)
	main.walk.add_circle(CHARIOT.x, CHARIOT.y, 0.62)
	_stand = main.inter.add(Interactable.make("metier", _cart.position + Vector3(0, 0.6, 0), 1.9, LISTE.tournee.bouton, "lettre", {"m": "tournee"}, 2))


func room_ready(r: Interieur) -> void:
	_room_acts.clear()
	for k: String in LISTE:
		if LISTE[k].lieu == r.lieu and r.lieu != "":
			var at := Vector3(-1.5, 0.6, -1.5) if k == "service" else Vector3(1.35, 0.6, -2.2)
			_room_acts.append(r.inter.add(Interactable.make("metier", Interieur.ORIGIN + at, 1.15, LISTE[k].bouton, LISTE[k].icone, {"m": k}, 1)))


func act(i: Interactable) -> bool:
	if i.kind != "metier":
		return false
	_propose(i.data.m)
	return true


func menu(who: String) -> Array:
	for k: String in LISTE:
		if LISTE[k].chef == who and Jeu.in_town() and (main.inside and main.room.lieu == LISTE[k].lieu or not main.inside and LISTE[k].lieu == ""):
			return [{"t": LISTE[k].invite, "vers": "action:metier_" + k}]
	return []


func dialogue(n: String) -> bool:
	if not n.begins_with("metier_"):
		return false
	main.dlg._finish()
	main.fun._after(_propose.bind(n.trim_prefix("metier_")))
	return true


func _propose(job: String) -> void:
	if not open_to_me():
		Son.play("refus", -8.0)
		main.hud.toast("Au niveau %d, on te confiera un petit métier" % int(Db.cles.metiers), Style.icon(LISTE[job].icone))
		return
	if step != "" or main._busy:
		return
	Son.play("ui_ouvrir", -5.0)
	var pick := {"r": -1}
	var p := ranks(job, pick)
	main._open_panel(p)
	await p.closed
	await get_tree().process_frame       # le choix arrive juste après la fermeture
	if int(pick.r) >= 0:
		await begin(job, pick.r)


func ranks(job: String, pick: Dictionary) -> ChoixPanel:
	## Les trois rangs d'un métier ; ce que l'on choisit va dans « pick ».
	var f: Dictionary = LISTE[job]
	var p := ChoixPanel.new(f.nom, f.aide, Vector2(980, 660))
	for r in 3:
		var n := stars(job, r)
		var ok := open_rank(job, r)
		var won := "%d étoile%s sur 3. " % [n, "s" if n > 1 else ""] if n > 0 else ""
		var what: String = {"service": "%d clients" % Service.RANGS[r][0], "bouquets": "%d bouquets%s" % [BouquetsPanel.RANGS[r][0], ", de mémoire" if r > 0 else ""], "tournee": "%d colis" % Tournee.RANGS[r][0]}[job]
		p.options.append([RANGS[r], "%s%s, jusqu'à %d piécettes." % [won, what, PAIE[r]] if ok else "Gagne d'abord deux étoiles au rang %s." % String(RANGS[r - 1]).to_lower(), f.icone if ok else "verrou", func() -> void: pick.r = r, ok,
			[Style.MENTHE, Style.PECHE, Style.LAVANDE][r]])
	return p


# --- au travail ---------------------------------------------------------------------------------------------------------------------------

func begin(job: String, rank: int) -> void:
	if step != "" or main._busy or not Jeu.in_town():
		return
	match job:
		"service":
			await _serve(rank)
		"bouquets":
			await _arrange(rank)
		"tournee":
			await _ride(rank)


func _curtain() -> void:
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.stop_path()
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)


func _serve(rank: int) -> void:
	step = "service"
	await _curtain()
	if not main.inside or main.room.lieu != "casserole":
		_clear()
		return
	main.hud.set_visible_hud(false)
	var g := Service.new()
	game = g
	add_child(g)
	g.setup(main, rank)
	main.player.teleport(g.bar, Vector2(0.3, 1))
	main.cam.pilot = func(_d: float) -> Array: return [Interieur.ORIGIN + Vector3(0.55, 7.7, 8.4), Interieur.ORIGIN + Vector3(0.55, 0.0, -0.55), 43.0]
	var s := ServiceUI.new()
	ui = s
	s.bind(g)
	s.quit.connect(_ask_quit.bind("Rendre le tablier ?"))
	main.layer.add_child(s)
	main.layer.move_child(s, main.hud.get_index() + 1)
	await main.voile.open(0.4)
	for k in [3, 2, 1]:
		if step != "service":
			return
		s.big(str(k), 0.55)
		Son.play("tic", -3.0)
		await main._wait(0.6)
	if step != "service":
		return
	s.big("Service !", 0.9)
	Son.play("sonnette", -4.0)
	Son.music("musique_course", 0.6)
	g.go()
	await g.ended
	if step != "service":
		return
	s.big("Bravo !", 1.2)
	await main._wait(1.3)
	if step == "service":
		await _result("service", rank, g.score(), g.lines(), g.tips)


func _arrange(rank: int) -> void:
	step = "bouquets"
	var p := BouquetsPanel.new(rank)
	var end := {"s": -1.0, "l": []}
	p.finished.connect(func(s: float, l: Array) -> void:
		end.s = s
		end.l = l
		Son.play("bravo", -4.0)
		await get_tree().create_timer(0.9).timeout
		if is_instance_valid(p):
			p.close())
	main._open_panel(p)
	await p.closed
	if step != "bouquets":
		return
	if float(end.s) < 0.0:
		step = ""
		return
	await get_tree().process_frame
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	await _result("bouquets", rank, end.s, end.l, 0)


func _ride(rank: int) -> void:
	step = "tournee"
	await _curtain()
	if main.inside or not Jeu.in_town():
		_clear()
		return
	var from: Vector2 = main.walk.nearest_free(CHARIOT + Vector2(1.6, 1.4))
	main.player.teleport(from, Vector2(0.4, 1))
	main.player.mount("velo", 3)
	main.wheels.refresh_button()
	var g := Tournee.new()
	game = g
	main.layer.add_child(g)
	main.layer.move_child(g, main.hud.get_index() + 1)
	g.setup(main, rank, from)
	g.ended.connect(_ridden.bind(rank), CONNECT_ONE_SHOT)
	main.cam.snap()
	main._busy = false
	await main.voile.open(0.4)
	main._start_controls()
	main.refresh_action()
	Son.play("depart", -4.0)
	main.hud.toast("En route ! Suis la flèche", Style.icon("cadeau"))
	g.go()


func _ridden(rank: int) -> void:
	if step != "tournee":
		return
	var g := game as Tournee
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.stop_path()
	main.hud.stick = Vector2.ZERO
	Son.play("bravo" if g.done >= g.doors.size() else "gong", -4.0)
	await main._wait(1.1)
	if step == "tournee":
		await _result("tournee", rank, g.score(), g.lines(), 0)


func tick(_delta: float) -> void:
	# entrer dans un immeuble ou reprendre le paquebot : la tournée s'arrête là
	if step == "tournee" and (main.inside or not Jeu.in_town()):
		_clear()


func _ask_quit(question: String) -> void:
	if _asked or step != "service" or game == null or not (game as Service).running:
		return
	_asked = true
	game.set_process(false)
	var q := Question.new(question, "Ce service ne comptera pas.", "Arrêter", "Continuer")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main.layer.add_child(q)
	main.panel = q
	await q.closed
	main.panel = null
	_asked = false
	if step != "service" or game == null:
		return
	if said.ok:
		await _home()
	else:
		game.set_process(true)


# --- la paie ------------------------------------------------------------------------------------------------------------------------------

func _score(job: String, rank: int, s: float, l: Array, tips: int) -> Dictionary:
	var m := mine()
	var n := stars_for(s)
	var key := "%s:%d" % [job, rank]
	var had := int(m.etoiles.get(key, 0))
	m.etoiles[key] = maxi(had, n)
	m.faits = int(m.faits) + 1
	if m.jour != Plaisirs.today():
		m.jour = Plaisirs.today()
		m.n = 0
	m.n = int(m.n) + 1
	var pay := float(PAIE[rank]) * (0.25 + 0.75 * s) + tips
	if int(m.n) > PLEINS:
		pay *= 0.35
		l.append(["chrono", "Déjà %d services aujourd'hui : la caisse se vide" % PLEINS])
	var coins := roundi(pay)
	Jeu.earn(coins)
	Jeu.stat("metiers")
	Jeu.stat("metier_" + job)
	if n > had:
		Jeu.stat("etoiles_metiers", n - had)
	if had < 2 and n >= 2 and rank < 2:
		Jeu.stat("rangs_metiers")
		l.append(["cle", "Nouveau rang : %s" % String(RANGS[rank + 1]).to_lower()])
	if n >= 2 and rank == 2 and had < 2:
		Jeu.stat("maitrises")
		l.append(["medaille", "Te voilà maître du métier"])
	Jeu.gain(Jeu.share(0.003 + 0.0028 * n, 2))
	return {"nom": "%s, rang %s" % [LISTE[job].nom, String(RANGS[rank]).to_lower()], "etoiles": n, "record": n > had and had > 0, "part": s, "piecettes": coins, "lignes": l, "non": "Terminer", "mot": "de réussite"}


func _result(job: String, rank: int, s: float, l: Array, tips: int) -> void:
	var g := _score(job, rank, s, l, tips)
	if ui:
		ui.visible = false
	if game is Control:
		(game as Control).visible = false
	var p := ConcertPanel.new(g)
	var next := {"encore": false}
	p.again.connect(func() -> void: next.encore = true)
	main.layer.add_child(p)
	main.panel = p
	await p.closed
	main.panel = null
	main.save()
	if step != job:
		return
	if next.encore:
		_clear(false)
		main._busy = false
		main.mode = Main.Mode.JEU
		await begin(job, rank)
		return
	await _home()


func _home() -> void:
	## On rend le tablier ou le vélo, et l'on reprend sa promenade.
	if step == "bouquets":
		_clear()
		main._busy = false
		main._start_controls()
		main.refresh_action()
		return
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	_clear()
	main.cam.snap()
	main._busy = false
	await main.voile.open(0.4)
	main._start_controls()
	main.refresh_action()


func _clear(all := true) -> void:
	var was := step
	step = ""
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	if is_instance_valid(game):
		game.queue_free()
	game = null
	main.player.pace = 1.0
	if was == "service":
		main.cam.pilot = Callable()
		if main.inside:
			main.cam.pilot = Callable()
	if was == "tournee" and main.player.ride.id != "":
		main.player.dismount()
		main.wheels.refresh_button()
	if all:
		main.hud.set_visible_hud(true)
		main._busy = false
