class_name Rollers
extends Accueil
## La Piste Étincelle : on y entre par le portail des rollers. On s'inscrit auprès de Pirouette, on court contre cinq habitants, et l'on
## échange ses points chez Rustine. Rien n'y dépend d'un achat : les vêtements ne changent que l'allure.

const LIEU := "piste"
const HEURES := [8.0, 22.0]          ## la piste est ouverte de 8 h à 22 h
const GRAND := [14.0, 18.0]          ## Grand Prix : les points comptent double
const POINTS := [50, 35, 25, 16, 10, 6]
const COUPES := [["coupe_rollers_1", 150], ["coupe_rollers_2", 400], ["coupe_rollers_3", 900]]

var race: GrandPrix
var ui: RollerUI
var step := ""                       ## « », « depart », « course », « arrivee », « podium »

var _asked := false


static func mine() -> Dictionary:
	return Jeu.state.rollers


static func open_now() -> bool:
	return Clock.is_between(HEURES[0], HEURES[1])


static func double_now() -> bool:
	return Clock.is_between(GRAND[0], GRAND[1])


static func goods() -> Array:
	var l: Array = Db.wardrobe["items"].filter(func(w: Dictionary) -> bool: return w.has("points")).map(func(w: Dictionary) -> Array: return ["tenue:" + String(w.id), int(w.points)])
	for c: Array in COUPES:
		if Db.items.has(c[0]):
			l.append(c)
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return l


func act(i: Interactable) -> bool:
	if i.kind == "portail":
		enter()
		return true
	if i.kind == "hote" and place() is PisteEtincelle:
		if i.data.who == "pirouette":
			_talk()
		else:
			_shop_talk()
		return true
	return false


func enter() -> void:
	## Le portail : fermé la nuit, il le dit.
	if not open_now():
		Son.play("refus", -8.0)
		main._narrate(["Le portail ne montre qu'un reflet. La Piste Étincelle ouvre de 8 h à 22 h.", "Et de 14 h à 18 h, c'est le Grand Prix : les points comptent double."])
		return
	Son.play("magie", -5.0)
	Jeu.stat("piste")
	main._go_in(LIEU)


func room_ready(r: Interieur) -> void:
	if not r is PisteEtincelle:
		return
	Son.music("fete", 1.0)
	if not mine().vu:
		mine().vu = true
		main.news.push("La Piste Étincelle", Style.icon("roller"), [[Style.icon("parler"), "Parle à Pirouette, au comptoir rouge, pour t'inscrire"], [Style.icon("boutique"), "Rustine échange tes points contre des tenues"]], Style.LAVANDE, 6.0)
	else:
		main.hud.toast("Grand Prix ! Les points comptent double" if double_now() else "La Piste Étincelle", Style.icon("roller"))


func room_left() -> void:
	if race != null:
		_clear()


# --- ceux qui accueillent ------------------------------------------------------------------------------------------------------

func _talk() -> void:
	var m := mine()
	var hello: Array = ["Bienvenue à la Piste Étincelle ! Moi, c'est Pirouette. Trois tours, six patineurs, et le coucher du soleil en prime.", "Tu cours contre des habitants que tu connais. On t'inscrit ?"]
	if int(m.courses) > 0:
		var last := "Te revoilà ! Les roulettes te démangeaient ?"
		if int(m.victoires) >= 10:
			last = "Ah, la légende ! Les autres ont demandé un tour d'avance. J'ai dit non."
		elif int(m.dernier) == 1:
			last = "Tu as gagné la dernière. Ils n'ont pas dormi. Moi non plus."
		elif int(m.dernier) > 0:
			last = "%s place la dernière fois. La prochaine marche est juste au-dessus." % ["Première", "Deuxième", "Troisième", "Quatrième", "Cinquième", "Sixième"][int(m.dernier) - 1]
		hello = [last + (" Et c'est l'heure du Grand Prix : tout compte double !" if double_now() else "")]
	var pick := await ask("pirouette", hello, ["M'inscrire à la course", "Comment on joue ?", "Mes résultats", "Plus tard"])
	match pick:
		0:
			start()
		1:
			await ask("pirouette", ["Tes patins roulent tout seuls : toi, tu tournes, avec le pouce, à gauche ou à droite.", "Le bouton « Élan » te fait filer pendant trois secondes. Il se recharge tout seul, et plus vite quand tu attrapes des étoiles.", "Les flèches bleues au sol te poussent. Les tremplins aussi, si tu retombes bien. « Saut » passe par-dessus les plots.", "Et un secret : si tu touches « Élan » juste avant le feu vert, tu pars comme une fusée."], ["Compris !"])
			_talk()
		2:
			await ask("pirouette", ["%d course%s, %d victoire%s, %d point%s en poche.%s" % [int(m.courses), "s" if int(m.courses) > 1 else "", int(m.victoires), "s" if int(m.victoires) > 1 else "", int(m.pts), "s" if int(m.pts) > 1 else "", " Ton meilleur temps : %s." % RollerUI.clock(float(m.record)) if float(m.record) > 0.0 else " Pas encore de temps, mais ça viendra."]], ["Merci !"])


func _shop_talk() -> void:
	var m := mine()
	var pick := await ask("rustine", ["Salut ! Rustine, réparations, réglages et belles tenues. Ici, on paie en points de course, pas en piécettes." if int(m.courses) == 0 else "Tu as %d points. J'ai exactement ce qu'il te faut, et même le reste." % int(m.pts)], ["Voir la boutique", "Plus tard"])
	if pick == 0:
		open_shop()


func open_shop() -> void:
	var p := PointsPanel.new("Chez Rustine", goods(), "points de course", "etoile")
	p.word = "Payé en points de course"
	p.purse = func() -> int: return int(mine().pts)
	p.pay = func(n: int) -> bool:
		if int(mine().pts) < n:
			return false
		mine().pts = int(mine().pts) - n
		return true
	p.bought.connect(func(id: String) -> void:
		Jeu.stat("achats_piste")
		main.save()
		if id.begins_with("tenue:"):
			main.hud.toast("%s : à essayer tout de suite" % Commerce.name_of(id), Commerce.icon_of(id)))
	p.closed.connect(func() -> void: main.player.avatar.apply_look(Jeu.state.look))
	main._open_panel(p)


# --- la course ------------------------------------------------------------------------------------------------------------------

func rivals() -> Array:
	## Cinq adversaires : d'abord ceux de l'île, chacun avec sa force à lui.
	var here: Array = main.folk.all.keys().filter(func(w: String) -> bool: return Db.habitants.has(w))
	here.shuffle()
	var more: Array = Db.habitants.keys().filter(func(w: String) -> bool: return not here.has(w))
	more.shuffle()
	return (here + more).slice(0, 5).map(func(w: String) -> Dictionary:
		return {"nom": Db.habitants[w].nom, "fiche": Db.habitants[w], "force": 0.15 + 0.85 * float(absi(hash(w + "patin")) % 100) / 100.0, "couleur": absi(hash(w)) % 6})


func start() -> void:
	if step != "" or place() == null:
		return
	step = "depart"
	var here := place() as PisteEtincelle
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.hud.set_visible_hud(false)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.4)
	if place() != here:
		step = ""
		return
	race = GrandPrix.new()
	here.add_child(race)
	var l := rivals()
	l.insert(4, {"nom": Jeu.state.name, "look": Jeu.state.look, "couleur": Vehicules.color_of("roller") if "roller" in Vehicules.owned() else 0})
	race.setup(here, l)
	race.hard = clampf(int(mine().victoires) / 24.0, 0.0, 1.0)
	race.help = Settings.get_v("easy")
	race.lap_done.connect(_on_lap)
	race.crossed.connect(_on_crossed)
	race.bumped.connect(_on_bump)
	main.player.visible = false
	main.cam.pilot = race.eye
	ui = RollerUI.new()
	ui.race = race
	ui.quit.connect(_ask_quit)
	main.layer.add_child(ui)
	main.layer.move_child(ui, main.hud.get_index() + 1)
	here.joy = 0.7
	here.light_up(0, Color.WHITE)
	Son.music("course", 0.6)
	await main.voile.open(0.5)
	for k in 5:
		if race == null:
			return
		await main._wait(0.62)
		if race == null:
			return
		here.light_up(k + 1, Color("#ff5a5a"))
		Son.play("tic", -1.0, 0.9)
		if k >= 2:
			ui.big(str(5 - k), Color("#ffe08a"), 0.6)
	await main._wait(0.62)
	if race == null:
		return
	step = "course"
	here.light_up(5, Color("#6dff9a"))
	Son.play("gong", -3.0, 1.6)
	var quick := ui.ready_now()
	race.go(quick)
	ui.big("Départ canon !" if quick else "Partez !", Color("#a8ffb8"), 1.1)
	if quick:
		Son.play("elan", -3.0)
	here.joy = 1.0
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_callback(func() -> void:
		if is_instance_valid(here):
			here.light_up(0, Color.WHITE)
			here.joy = 0.55)


func tick(_delta: float) -> void:
	if race != null and step in ["course", "arrivee"]:
		# mes amis me voient rouler : ma place suit celle du patineur
		main.player.global_position = race.me.node.global_position
		main.player.dir = Vector2(sin(race.me.node.rotation.y), cos(race.me.node.rotation.y))


func _process(delta: float) -> void:
	if race != null and main.mode != Main.Mode.JEU:
		tick(delta)


func _on_lap(n: int) -> void:
	ui.big("Dernier tour !" if n == GrandPrix.TOURS else "Tour %d" % n, Color("#ffe08a"), 1.0)
	Son.play("cloches" if n == GrandPrix.TOURS else "carillon", -6.0)
	var here := place() as PisteEtincelle
	if here:
		here.joy = 1.0
		create_tween().tween_property(here, "joy", 0.55, 2.5)


func _on_bump(what: String) -> void:
	match what:
		"elan":
			Son.play("elan", -6.0, 1.25)
			Settings.vibrate(12)
		"plot":
			Son.play("chute", -5.0, 1.2)
			Settings.vibrate(30)
		"etoile":
			Son.play("prendre", -5.0, 1.0 + 0.04 * (race.stars % 8))
		"tremplin":
			Son.play("saut", -3.0, 0.85)
		"pose":
			Son.play("tic", -12.0, 0.7)


func _on_crossed(n: int) -> void:
	step = "arrivee"
	var here := place() as PisteEtincelle
	here.joy = 1.0
	ui.pad.frozen = true
	ui.pad.visible = false
	ui.big(RollerUI.nth(n) + " !", Color("#ffd45e") if n == 1 else Color.WHITE, 2.6)
	Son.play("bravo", -2.0)
	race.me.rig.set_expression("rieur" if n <= 3 else "content", 4.0)
	await main._wait(2.7)
	if race == null:
		return
	race.close_ranks()
	await _podium(n)


func _score(n: int) -> Dictionary:
	## Ce que rapporte cette course. Tout le monde gagne quelque chose, le premier gagne le plus.
	var m := mine()
	var t := float(race.me.end)
	var pts: int = POINTS[n - 1] + race.stars
	var l := [["coupe", "%s place : %d" % [["Première", "Deuxième", "Troisième", "Quatrième", "Cinquième", "Sixième"][n - 1], POINTS[n - 1]]], ["etoile", "%d étoile%s attrapée%s" % [race.stars, "s" if race.stars > 1 else "", "s" if race.stars > 1 else ""]]]
	var better := float(m.record) <= 0.0 or t < float(m.record)
	if better:
		if float(m.record) > 0.0:
			pts += 10
			l.append(["chrono", "Nouveau record : %s, +10" % RollerUI.clock(t)])
		else:
			l.append(["chrono", "Ton premier temps : %s" % RollerUI.clock(t)])
		m.record = snappedf(t, 0.01)
	if double_now():
		pts *= 2
		l.append(["eclat", "Grand Prix : tout compte double"])
	m.pts = int(m.pts) + pts
	m.courses = int(m.courses) + 1
	m.dernier = n
	Jeu.stat("courses")
	Jeu.stat("etoiles_piste", race.stars)
	if n == 1:
		m.victoires = int(m.victoires) + 1
		Jeu.stat("victoires")
	Jeu.gain(Jeu.share(0.012 if n == 1 else 0.007, 2))
	l.append(["sac_dos", "Tu as maintenant %d points" % int(m.pts)])
	return {"pts": pts, "lignes": l}


func _podium(n: int) -> void:
	step = "podium"
	var here := place() as PisteEtincelle
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.45)
	if race == null or here == null:
		return
	ui.queue_free()
	ui = null
	race.set_process(false)
	var l := race.order()
	for k in l.size():
		var r: Dictionary = l[k]
		(r.ride as Monture).get_off()
		var at := PisteEtincelle.PODIUM
		if k < 3:
			at += [Vector3(0, 0.66, 0), Vector3(-0.98, 0.46, 0), Vector3(0.98, 0.32, 0)][k]
		else:
			at += Vector3([-2.5, 2.5, 3.6][k - 3], 0, 0.5)
		r.node.position = at
		r.node.rotation.y = 0.0
		r.rig.set_expression("rieur" if k < 3 else "content", 20.0)
		r.rig.play_loop("dance" if k == 0 else "idle", 0.1)
		if k in [1, 2]:
			r.rig.play_action("happy")
	var c := Interieur.ORIGIN + PisteEtincelle.PODIUM
	var t0 := Time.get_ticks_msec()
	main.cam.pilot = func(_d: float) -> Array:
		var t := (Time.get_ticks_msec() - t0) * 0.001
		var a := sin(t * 0.35) * 0.32
		return [c + Vector3(sin(a) * 5.6, 1.9, cos(a) * 5.6), c + Vector3(0, 0.95, 0), 42.0]
	var g := _score(n)
	Son.music("fete", 0.6)
	await main.voile.open(0.5)
	for k in 4:
		main.fx.burst(["etoile", "petale", "etoile", "coeur"][k], c + Vector3([-1.2, 1.2, 0.0, -0.4][k], 2.1, 0.3), 16)
		if k % 2 == 0:
			Son.play("artifice" if k == 0 else "bravo", -5.0)
		await main._wait(0.35)
	await main._wait(0.8)
	if race == null:
		return
	var p := ArriveePanel.new(l.map(func(r: Dictionary) -> Array: return [r.place, r.nom, r.end, r.moi]), g)
	var next := {"quoi": ""}
	p.again.connect(func() -> void: next.quoi = "encore")
	p.shop.connect(func() -> void: next.quoi = "boutique")
	main.layer.add_child(p)
	main.panel = p
	await p.closed
	main.panel = null
	await _finish(next.quoi)


func _finish(next: String) -> void:
	## On range la course et l'on se retrouve devant le comptoir, ou de nouveau sur la ligne.
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.4)
	_clear()
	main.save()
	if place() == null:
		return
	if next == "encore":
		await start()
		return
	main.player.teleport(place()._w(Vector2(-3.6, -8.6)), Vector2(-0.4, -1).normalized())
	main.cam.open_air(place().view[0], place().view[1])
	main.cam.snap()
	main._busy = false
	await main.voile.open(0.45)
	main._start_controls()
	main.refresh_action()
	Son.music("fete", 1.0)
	if next == "boutique":
		open_shop()


func _clear() -> void:
	step = ""
	main.cam.pilot = Callable()
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	if is_instance_valid(race):
		race.queue_free()
	race = null
	main.player.visible = true
	var here := place() as PisteEtincelle
	if here:
		here.joy = 0.25
		here.light_up(0, Color.WHITE)
		for s in here.stars:
			s.visible = true
		for c in here.get_children():
			if String(c.name).begins_with("cone"):
				c.visible = true


func _ask_quit() -> void:
	## Abandonner : tout s'arrête le temps de répondre.
	if _asked or step != "course":
		return
	_asked = true
	race.set_process(false)
	ui.pad.frozen = true
	var q := Question.new("Abandonner la course ?", "Tu ne gagneras pas de points cette fois-ci.", "Abandonner", "Continuer")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main.layer.add_child(q)
	main.panel = q
	await q.closed
	main.panel = null
	_asked = false
	if race == null:
		return
	if said.ok:
		await _finish("")
		return
	race.set_process(true)
	ui.pad.frozen = false
