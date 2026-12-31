class_name JeuIle
extends Systeme
## Ce que les petits jeux de l'île ont en commun (skatepark, parachute…) : le rideau, le compte à rebours, la croix, le score, les étoiles,
## la paie et le retour. Chacun n'écrit que ses règles : _stage, _frame, _strike, _lines.
##
## Jeu.state.parties = {jeu: {record, etoiles, n}, jour, payes}

const PLEINS := 4                    ## parties payées en entier chaque jour, tous ces jeux confondus

var playing := ""                    ## la partie en cours, « » sinon
var running := false                 ## le chrono tourne
var ui: JeuUI
var t := 0.0
var limit := 60.0
var score := 0
var marks := [400, 1200, 2500]       ## de quoi gagner une, deux, trois étoiles
var pay := [40, 80, 130]             ## piécettes pour une, deux, trois étoiles

var _asking := false


static func store() -> Dictionary:
	return Jeu.state.get_or_add("parties", {})


static func mine(game: String) -> Dictionary:
	return store().get_or_add(game, {"record": 0, "etoiles": 0, "n": 0})


static func stars_total() -> int:
	return store().values().reduce(func(a: int, b: Variant) -> int: return a + (int(b.etoiles) if b is Dictionary else 0), 0)


# --- à écrire par chaque jeu ----------------------------------------------------------------------------------------------------------

func _stage() -> void:
	pass                                 ## derrière le rideau : le décor, la caméra, les boutons


func _frame(_delta: float) -> void:
	pass                                 ## à chaque image, une fois lancé


func _strike() -> void:
	pass                                 ## on range tout


func _tally() -> int:
	return score                         ## à plusieurs : le nombre que l'on compare


func _title() -> String:
	return ""


func _lines() -> Array:
	return []                            ## ce que l'on raconte à la fin : [[pictogramme, texte], …]


func _cry() -> String:
	return "C'est parti !"


func _music() -> String:
	return "musique_course"


# --- la partie --------------------------------------------------------------------------------------------------------------------------

func play(game: String) -> void:
	if playing != "" or main._busy:
		return
	playing = game
	t = 0.0
	score = 0
	running = false
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.stop_path()
	main.wheels.step_off()
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	main.hud.set_visible_hud(false)
	main.player.set_process(false)
	ui = JeuUI.new()
	ui.quit.connect(_ask_quit)
	main.layer.add_child(ui)
	main.layer.move_child(ui, main.hud.get_index() + 1)
	_stage()
	ui.limit = limit
	ui.left = limit if limit > 0.0 else -1.0
	await main.voile.open(0.4)
	for k in [3, 2, 1]:
		if playing != game:
			return
		ui.big(str(k), Color.WHITE, 0.55)
		Son.play("tic", -3.0)
		await main._wait(0.6)
	if playing != game:
		return
	ui.big(_cry(), Color("#ffe08a"), 0.9)
	Son.play("depart", -4.0)
	if _music() != "":
		Son.music(_music(), 0.6)
	running = true


func _process(delta: float) -> void:
	if playing == "" or main == null or not is_instance_valid(ui):
		return
	if running and not _asking:
		t += delta
		# un téléphone lent voit moins d'images, mais le jeu va à la même vitesse : on avance par petits pas
		var rest := minf(delta, 0.30)
		while rest > 0.0001 and running:
			var h := minf(rest, 0.034)
			_frame(h)
			rest -= h
		main.duel.points(_tally())
		if ui:
			ui.score = score
			ui.left = maxf(0.0, limit - t) if limit > 0.0 else -1.0
		if limit > 0.0 and t >= limit and running:
			finish()
	elif playing != "":
		_idle(delta)


func _idle(_delta: float) -> void:
	pass                                 ## pendant le compte à rebours : rien ne bouge encore, mais tout vit


func finish(word := "Fini !") -> void:
	## La partie s'arrête d'elle-même : on compte.
	if not running:
		return
	running = false
	var game := playing
	ui.pad.frozen = true
	ui.big(word, Color("#ffe08a"), 1.2)
	Son.play("bravo", -4.0)
	await main._wait(1.4)
	if playing == game:
		await _result(game)


func _ask_quit() -> void:
	if _asking or not running and t <= 0.0:
		return
	_asking = true
	var q := Question.new("Arrêter la partie ?", "Le score de cette fois ne comptera pas.", "Arrêter", "Continuer")
	q.answered.connect(func(yes: bool) -> void:
		_asking = false
		if yes and playing != "":
			running = false
			main.duel.quit()
			_home())
	q.closed.connect(func() -> void: _asking = false)
	main.layer.add_child(q)


func reward(game: String, points: int, l: Array) -> Dictionary:
	## Note la partie, paie, et prépare la page de fin.
	var s := store()
	var m := mine(game)
	var n := marks.filter(func(v: int) -> bool: return points >= v).size()
	var best: bool = points > int(m.record) and int(m.n) > 0
	m.record = maxi(int(m.record), points)
	m.etoiles = maxi(int(m.etoiles), n)
	m.n = int(m.n) + 1
	if s.get("jour", -1) != Clock.today():
		s["jour"] = Clock.today()
		s["payes"] = 0
	s["payes"] = int(s.payes) + 1
	var coins: int = int(pay[n - 1]) if n > 0 else 15
	if int(s.payes) > PLEINS:
		coins = maxi(5, roundi(coins * 0.3))
		l.append(["chrono", "Déjà %d parties aujourd'hui : la tirelire se vide" % PLEINS])
	Jeu.earn(coins)
	Jeu.stat("jeu_" + game)
	Jeu.gain(Jeu.share(0.003 + 0.0025 * n, 2))
	l.push_front(["coupe", "%d points%s" % [points, ", ton record !" if best else "  ·  record : %d" % int(m.record)]])
	return {"nom": _title(), "etoiles": n, "record": best, "part": clampf(float(points) / float(marks[2]), 0.0, 1.0), "piecettes": coins, "lignes": l, "non": "Terminer"}


func _result(game: String) -> void:
	var others := await main.duel.settle(_tally())      # à plusieurs : les scores de chacun, et qui a gagné
	if playing != game:
		return
	var g := reward(game, score, others + _lines())
	ui.visible = false
	var p := ConcertPanel.new(g)
	var next := {"encore": false}
	p.again.connect(func() -> void: next.encore = true)
	main.layer.add_child(p)
	main.panel = p
	await p.closed
	main.panel = null
	main.save()
	if playing != game:
		return
	if next.encore and not main.duel.replay():
		_tidy()
		main._busy = false
		await play(game)
		return
	await _home()


func _tidy() -> void:
	_strike()
	playing = ""
	running = false
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	main.cam.pilot = Callable()
	main.player.set_process(true)


func _home() -> void:
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	_tidy()
	main.cam.snap()
	main._busy = false
	await main.voile.open(0.4)
	main._start_controls()
	main.refresh_action()


func clear() -> void:
	if playing != "":
		main.duel.quit()
		_tidy()
		main._busy = false
