class_name Rollers
extends Accueil
## Le Circuit Étincelle : trois courses derrière le même portail, en rollers, en voiture et à moto. On choisit sa course, on s'inscrit,
## on court contre cinq habitants, et l'on échange ses points dans la boutique de chaque piste. Rien n'y dépend d'un achat : les
## vêtements ne changent que l'allure. Cent victoires en voiture ou à moto, et l'engin est à nous pour de vrai, sur l'île.

const SORTES := ["roller", "voiture", "moto"]
const LIEUX := {"roller": "piste", "voiture": "circuit_auto", "moto": "circuit_moto"}
const NOMS := {"roller": "Course de rollers", "voiture": "Course de voitures", "moto": "Course de motos"}
const HEURES := [8.0, 22.0]          ## le circuit est ouvert de 8 h à 22 h
const GRAND := [14.0, 18.0]          ## Grand Prix : les points comptent double
const POINTS := [50, 35, 25, 16, 10, 6]
const CENT := 100                    ## victoires pour gagner la voiture, ou la moto
const COUPES := {
	"roller": [["coupe_rollers_1", 150], ["coupe_rollers_2", 400], ["coupe_rollers_3", 900]],
	"voiture": [["drapeau_damier", 120], ["pile_pneus", 180], ["fauteuil_pneu", 320], ["lit_bolide", 700], ["volant_or", 900]],
	"moto": [["borne_essence", 220], ["enseigne_moto", 300], ["tabouret_piston", 260], ["moto_or", 900]]}
const RANGS := ["Première", "Deuxième", "Troisième", "Quatrième", "Cinquième", "Sixième"]

var race: GrandPrix
var ui: RollerUI
var step := ""                       ## « », « depart », « course », « arrivee », « podium »

var _asked := false
var _engine: AudioStreamPlayer       ## le moteur, et les pneus qui crissent
var _skid: AudioStreamPlayer


static func mine() -> Dictionary:
	## Les points, communs aux trois courses, et les résultats en rollers.
	return Jeu.state.rollers


static func book(sort: String) -> Dictionary:
	## Les résultats d'une course : courses, victoires, record, dernier.
	if sort == "roller":
		return mine()
	return mine().get_or_add(sort, {"courses": 0, "victoires": 0, "record": 0.0, "dernier": 0, "vu": false})


static func open_now() -> bool:
	return Clock.is_between(HEURES[0], HEURES[1])


static func double_now() -> bool:
	return Clock.is_between(GRAND[0], GRAND[1])


static func goods(sort := "roller") -> Array:
	var l: Array = Db.wardrobe["items"].filter(func(w: Dictionary) -> bool: return w.has("points") and w.get("course", "roller") == sort and Jeu.suits(w)).map(func(w: Dictionary) -> Array: return ["tenue:" + String(w.id), int(w.points)])
	for c: Array in COUPES[sort]:
		if Db.items.has(c[0]):
			l.append(c)
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return l


static func word_of(sort: String) -> String:
	## Où l'on en est, en une ligne.
	var m := book(sort)
	var n := int(m.victoires)
	if sort == "roller":
		return "Trois tours au coucher du soleil. %d victoire%s" % [n, "s" if n > 1 else ""]
	if Vehicules.store().a.has(sort):
		return "Elle est à toi. %d victoire%s" % [n, "s" if n > 1 else ""]
	return ("Au bord de la mer, avec des dérapages. %d victoire%s sur 100 pour la gagner" if sort == "voiture" else "Des bosses et des figures. %d victoire%s sur 100 pour la gagner") % [n, "s" if n > 1 else ""]


func track() -> LieuCircuit:
	return place() as LieuCircuit


func sort_here() -> String:
	return track().sort() if track() else "roller"


func act(i: Interactable) -> bool:
	if i.kind == "portail":
		enter()
		return true
	if i.kind == "circuits" and track():
		choose()
		return true
	if i.kind == "hote" and track():
		if i.data.who == track().team()[0]:
			_talk()
		else:
			_shop_talk()
		return true
	return false


func enter() -> void:
	## Le portail : fermé la nuit, il le dit.
	if not open_now():
		Son.play("refus", -8.0)
		main._narrate(["Le portail ne montre qu'un reflet. Le Circuit Étincelle ouvre de 8 h à 22 h.", "Et de 14 h à 18 h, c'est le Grand Prix : les points comptent double."])
		return
	choose()


func choose() -> void:
	## Les trois courses. Dedans, on peut aussi rentrer sur l'île.
	var here := sort_here() if track() else ""
	var p := ChoixPanel.new("Le Circuit Étincelle", "Trois courses au même endroit. Les points gagnés servent dans les trois boutiques.")
	p.leaves = true
	for k: String in SORTES:
		if k == here:
			continue
		p.options.append([NOMS[k], word_of(k), k, func() -> void: _with_whom(k), true, {"roller": Style.LAVANDE, "voiture": Style.CORAIL, "moto": Style.MENTHE}[k]])
	main._open_panel(p)


func _with_whom(sort: String) -> void:
	## Un ami est là : on court ensemble, ou tout seul ?
	if not main.rally.can():
		go(sort)
		return
	match await main.duel.who(NOMS[sort]):
		1:
			go(sort, true)
		0:
			go(sort)


func go(sort: String, with_friends := false) -> void:
	Son.play("magie", -5.0)
	Jeu.stat("piste")
	await main._go_in(LIEUX[sort])
	if with_friends and track() != null and sort_here() == sort:
		main.rally.open(sort)            # la course est ouverte : les amis reçoivent leur carte


func _enlist() -> void:
	## Au comptoir : on s'inscrit, seul ou avec ses amis.
	if not main.rally.can():
		start()
		return
	match await main.duel.who(NOMS[sort_here()]):
		1:
			main.rally.open(sort_here())
		0:
			start()


func room_ready(r: Interieur) -> void:
	if not r is LieuCircuit:
		return
	Son.music("musique_fete", 1.0)
	var sort := sort_here()
	var m := book(sort)
	if not m.get("vu", false):
		m.vu = true
		var who := track().team()
		main.news.push(NOMS[sort], Style.icon(sort), [[Style.icon("parler"), "Parle à %s, au comptoir, pour t'inscrire" % Db.hotes[who[0]].nom], [Style.icon("boutique"), "%s échange tes points contre des tenues" % Db.hotes[who[1]].nom],
			[Style.icon("coupe"), "De 14 h à 18 h, le Grand Prix double les points"] if sort == "roller" else [Style.icon("coupe"), "Cent victoires, et la voiture de course est à toi" if sort == "voiture" else "Cent victoires, et la moto de course est à toi"]])
	else:
		main.hud.toast("Grand Prix ! Les points comptent double" if double_now() else NOMS[sort], Style.icon(sort))


func room_left() -> void:
	if race != null:
		_clear()
	if main.rally.step != "":
		main.rally.leave()


# --- ceux qui accueillent ------------------------------------------------------------------------------------------------------

const ACCUEILS := {
	"roller": {
		"neuf": ["Bienvenue à la course de rollers ! Moi, c'est Pirouette. Trois tours, six patineurs, et le coucher du soleil en prime.", "Tu cours contre des habitants que tu connais. On t'inscrit ?"],
		"retour": "Te revoilà ! Les roulettes te démangeaient ?",
		"fort": "Ah, la légende ! Les autres ont demandé un tour d'avance. J'ai dit non.",
		"gagne": "Tu as gagné la dernière. Ils n'ont pas dormi. Moi non plus.",
		"regles": ["Tes patins roulent tout seuls : toi, tu tournes, avec le pouce, à gauche ou à droite.", "Le bouton « Élan » te fait filer pendant trois secondes. Il se recharge tout seul, et plus vite quand tu attrapes des étoiles.",
			"Les flèches bleues au sol te poussent. Les tremplins aussi, si tu retombes bien. « Saut » passe par-dessus les plots.", "Et un secret : si tu touches « Élan » juste avant le feu vert, tu pars comme une fusée."]},
	"voiture": {
		"neuf": ["Pouêt ! Moi, c'est Klaxon. Trois tours, six voitures, et la mer juste à côté.", "Les voitures sont prêtées, les habitants aussi. On t'inscrit ?"],
		"retour": "Pouêt ! Te revoilà. Ton volant est encore tiède.",
		"fort": "Ah, te voilà ! Les autres ont proposé que tu partes en marche arrière. J'ai promis d'y réfléchir.",
		"gagne": "Tu as gagné la dernière. J'ai crié si fort qu'un voilier a changé de cap.",
		"regles": ["Ta voiture avance toute seule : toi, tu tournes, avec le pouce, à gauche ou à droite.", "Tiens « Dérapage » en tournant : la voiture glisse. Quand tu lâches, elle bondit. Plus tu tiens longtemps, plus elle bondit.",
			"« Turbo » te fait filer. Il se recharge tout seul, et plus vite avec les étoiles. Les flaques, elles, donnent le tournis.", "Et à la centième victoire, la voiture de course est à toi. Pour de vrai : tu la ramènes sur ton île."]},
	"moto": {
		"neuf": ["Salut ! Béquille. C'est ce qui empêche une moto de tomber. Moi, je tombe quand même.", "Trois tours dans le canyon, des bosses, et six motos. On t'inscrit ?"],
		"retour": "Te revoilà ! Le canyon demandait de tes nouvelles. Enfin, l'écho.",
		"fort": "Voilà la terreur du canyon ! Même les cactus se poussent.",
		"gagne": "Tu as gagné la dernière. On entend encore l'écho de la foule. Écoute… Non, c'est mon ventre.",
		"regles": ["Ta moto avance toute seule : toi, tu tournes, avec le pouce, à gauche ou à droite.", "Sur une bosse, tu t'envoles. En l'air, touche « Figure ! » : un salto, ou une vrille si tu tournes en même temps. Bien retomber te relance.",
			"« Turbo » te fait filer. Il se recharge tout seul, et plus vite avec les étoiles.", "Et à la centième victoire, la moto de course est à toi. Pour de vrai : tu la ramènes sur ton île."]}}
const COMPTOIRS := {
	"roller": ["Salut ! Rustine, réparations, réglages et belles tenues. Ici, on paie en points de course, pas en piécettes.", "Tu as %d points. J'ai exactement ce qu'il te faut, et même le reste.", "Chez Rustine"],
	"voiture": ["Salut. Cambouis. Je ne te serre pas la patte, elle est pleine de graisse. Ici, on paie en points de course.", "Tu as %d points. Regarde, mais ne touche pas la peinture : elle sèche.", "Chez Cambouis"],
	"moto": ["Vroum ! Enfin, bonjour. Pétarade. Je fais briller tout ce qui pétarade. Ici, on paie en points de course.", "Tu as %d points. Et moi, un chiffon propre. Fais-toi plaisir.", "Chez Pétarade"]}


func _talk() -> void:
	var sort := sort_here()
	var m := book(sort)
	var a: Dictionary = ACCUEILS[sort]
	var who: String = track().team()[0]
	var hello: Array = a.neuf
	if int(m.courses) > 0:
		var last: String = a.retour
		if int(m.victoires) >= 10 and randf() < 0.5:
			last = a.fort
		elif int(m.dernier) == 1:
			last = a.gagne
		elif int(m.dernier) > 0:
			last = "%s place la dernière fois. La prochaine marche est juste au-dessus." % RANGS[int(m.dernier) - 1]
		hello = [last + (" Et c'est l'heure du Grand Prix : tout compte double !" if double_now() else "")]
	var pick := await ask(who, hello, ["M'inscrire à la course", "Comment on joue ?", "Mes résultats", "Changer de course"])
	match pick:
		0:
			_enlist()
		1:
			await ask(who, a.regles, ["Compris !"])
			_talk()
		2:
			await ask(who, [results(sort)], ["Merci !"])
			_talk()
		3:
			choose()


static func results(sort: String) -> String:
	var m := book(sort)
	var t := "%d course%s, %d victoire%s, %d point%s en poche.%s" % [int(m.courses), "s" if int(m.courses) > 1 else "", int(m.victoires), "s" if int(m.victoires) > 1 else "", int(mine().pts), "s" if int(mine().pts) > 1 else "", " Ton meilleur temps : %s." % RollerUI.clock(float(m.record)) if float(m.record) > 0.0 else " Pas encore de temps, mais ça viendra."]
	if sort != "roller" and not Vehicules.store().a.has(sort):
		var left := CENT - int(m.victoires)
		t += (" Encore %d victoire%s, et la voiture de course est à toi." if sort == "voiture" else " Encore %d victoire%s, et la moto de course est à toi.") % [left, "s" if left > 1 else ""]
	return t


func _shop_talk() -> void:
	var sort := sort_here()
	var c: Array = COMPTOIRS[sort]
	var pick := await ask(track().team()[1], [c[0] if int(book(sort).courses) == 0 else c[1] % int(mine().pts)], ["Voir la boutique", "Plus tard"])
	if pick == 0:
		open_shop()


func open_shop() -> void:
	var sort := sort_here()
	var p := PointsPanel.new(COMPTOIRS[sort][2], goods(sort), "points de course", "etoile")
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
	## Cinq adversaires : d'abord ceux de l'île, chacun avec sa force à lui, différente sur chaque engin.
	var skill: String = {"roller": "patin", "voiture": "volant", "moto": "guidon"}[sort_here()]
	var here: Array = main.folk.all.keys().filter(func(w: String) -> bool: return Db.habitants.has(w))
	here.shuffle()
	var more: Array = Db.habitants.keys().filter(func(w: String) -> bool: return not here.has(w))
	more.shuffle()
	return (here + more).slice(0, 5).map(func(w: String) -> Dictionary:
		return {"nom": Db.habitants[w].nom, "fiche": Db.habitants[w], "force": 0.15 + 0.85 * float(absi(hash(w + skill)) % 100) / 100.0})


func _beat(seconds: float, until := 0) -> void:
	## Entre deux feux : un temps de jeu quand on court seul, une heure exacte quand on court à plusieurs.
	if until == 0:
		await main._wait(seconds)
		return
	while race != null and Time.get_ticks_msec() < until:
		await main.get_tree().process_frame


func start(grid: Array = []) -> void:
	## « grid » : les coureurs d'une course entre amis (voir Rallye) ; sinon, cinq habitants et nous.
	if step != "" or track() == null:
		return
	step = "depart"
	var here := track()
	var sort := here.sort()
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
	race.fx = main.fx
	here.add_child(race)
	var l := rivals() if grid.is_empty() else grid
	if grid.is_empty():
		var mine := Vehicules.color_of(sort) if sort in Vehicules.owned() else 0
		for k in l.size():
			l[k]["couleur"] = (mine + 1 + k) % 6            # jamais deux engins de la même couleur
		l.insert(4, {"nom": Jeu.state.name, "look": Jeu.state.look, "couleur": mine})
	race.setup(here, l)
	if not grid.is_empty():
		main.rally.bind(race)
	# les autres progressent avec nos victoires ; il en faut cent pour gagner la voiture ou la moto, alors ils progressent moins
	race.hard = clampf(int(book(sort).victoires) / 24.0, 0.0, 1.0) * (1.0 if sort == "roller" else 0.45)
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
	Son.music("musique_course", 0.6)
	_start_engine(sort)
	await main.voile.open(0.5)
	if not grid.is_empty():
		await main.rally.all_ready()     # entre amis, on part tous au même instant
	var t0 := Time.get_ticks_msec()      # entre amis, les feux suivent la montre : un téléphone qui rame ne part pas plus tard que l'autre
	for k in 5:
		if race == null:
			return
		await _beat(0.62, 0 if grid.is_empty() else t0 + 620 * (k + 1))
		if race == null:
			return
		here.light_up(k + 1, Color("#ff5a5a"))
		Son.play("tic", -1.0, 0.9)
		if k >= 2:
			ui.big(str(5 - k), Color("#ffe08a"), 0.6)
	await _beat(0.62, 0 if grid.is_empty() else t0 + 620 * 6)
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


func tick(delta: float) -> void:
	_sing(delta)
	if race != null and step in ["course", "arrivee"]:
		# mes amis me voient rouler : ma place suit celle du patineur
		main.player.global_position = race.me.node.global_position
		main.player.dir = Vector2(sin(race.me.node.rotation.y), cos(race.me.node.rotation.y))


func _process(delta: float) -> void:
	if race != null and main.mode != Main.Mode.JEU:
		tick(delta)


func _start_engine(sort: String) -> void:
	## Le moteur ronronne dès la grille de départ. Les rollers, eux, ne font que rouler.
	if sort == "roller":
		return
	if _engine == null:
		_engine = AudioStreamPlayer.new()
		_skid = AudioStreamPlayer.new()
		for a: AudioStreamPlayer in [_engine, _skid]:
			a.bus = "Effets" if AudioServer.get_bus_index("Effets") >= 0 else "Master"
			add_child(a)
	_engine.stream = Son.stream({"voiture": "moteur_voiture", "moto": "moteur_moto"}[sort], true)
	_engine.volume_db = -40.0
	_engine.pitch_scale = 0.6
	_engine.play()
	_skid.stream = Son.stream("derapage", true)
	_skid.volume_db = -60.0
	if sort == "voiture":
		_skid.play()


func _sing(delta: float) -> void:
	if _engine == null or not _engine.playing:
		return
	if race == null or step == "" or step == "podium":
		_engine.volume_db = move_toward(_engine.volume_db, -60.0, delta * 60.0)
		_skid.volume_db = -60.0
		if _engine.volume_db < -52.0:
			_engine.stop()
			_skid.stop()
		return
	var v := float(race.me.v) / float(race.rules.v)
	var up := 0.22 if race.me.boost > 0.0 or race.me.pad > 0.0 else 0.0
	var air := 0.12 if race.me.air >= 0.0 else 0.0      # la roue dans le vide, il s'emballe
	_engine.pitch_scale = lerpf(_engine.pitch_scale, clampf(0.62 + v * 0.62 + up + air, 0.55, 1.75), 1.0 - exp(-delta * 7.0))
	_engine.volume_db = move_toward(_engine.volume_db, -15.0 + minf(v, 1.2) * 3.0 if race.is_processing() else -60.0, delta * 50.0)
	_skid.volume_db = move_toward(_skid.volume_db, -13.0 if race.me.slide != 0.0 and race.is_processing() else -60.0, delta * 190.0)


func _on_lap(n: int) -> void:
	ui.big("Dernier tour !" if n == GrandPrix.TOURS else "Tour %d" % n, Color("#ffe08a"), 1.0)
	Son.play("cloches" if n == GrandPrix.TOURS else "carillon", -6.0)
	var here := track()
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
			Son.play("tic" if race.kind == "roller" else "poser", -12.0, 0.7)
		"huile":
			Son.play("glissade", -4.0)
			Settings.vibrate(30)
		"charge1", "charge2", "charge3":
			Son.play("tic", -7.0, 1.2 + 0.25 * int(what.right(1)))
			Settings.vibrate(8)
		"mini1", "mini2", "mini3":
			Son.play("elan", -6.0, 1.1 + 0.1 * int(what.right(1)))
			Settings.vibrate(14)
		"figure":
			ui.big(["Superbe !", "Quelle figure !", "Magnifique !"].pick_random(), Color("#ffd45e"), 0.9)
			Son.play("elan", -4.0, 1.3)
			Settings.vibrate(18)


func _on_crossed(n: int) -> void:
	step = "arrivee"
	var party := main.rally.racing()
	if party:
		main.rally.home(float(race.me.end))
	var here := track()
	here.joy = 1.0
	ui.pad.frozen = true
	ui.pad.visible = false
	ui.big(RollerUI.nth(n) + " !", Color("#ffd45e") if n == 1 else Color.WHITE, 2.6)
	Son.play("bravo", -2.0)
	race.me.rig.set_expression("rieur" if n <= 3 else "content", 4.0)
	await main._wait(2.7)
	if race == null:
		return
	if party:
		await main.rally.settle()
		if race == null:
			return
		n = int(race.me.place)
	race.close_ranks()
	await _podium(n)


func _score(n: int) -> Dictionary:
	## Ce que rapporte cette course. Tout le monde gagne quelque chose, le premier gagne le plus.
	var sort := race.kind
	var m := book(sort)
	var bank := mine()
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
	bank.pts = int(bank.pts) + pts
	m.courses = int(m.courses) + 1
	m.dernier = n
	Jeu.stat("courses")
	if sort != "roller":
		Jeu.stat("courses_" + sort)
	Jeu.stat("etoiles_piste", race.stars)
	var won := false
	if n == 1:
		m.victoires = int(m.victoires) + 1
		Jeu.stat("victoires")
		if sort != "roller":
			Jeu.stat("victoires_" + sort)
			won = win(sort)
	Jeu.gain(Jeu.share(0.012 if n == 1 else 0.007, 2))
	var pals := race.racers.filter(func(r: Dictionary) -> bool: return int(r.qui) > 0 and not r.moi)
	if not pals.is_empty():
		Jeu.stat("courses_amis")
		if pals.all(func(r: Dictionary) -> bool: return int(r.place) > n):
			Jeu.stat("victoires_amis")
			l.append(["amis", "Devant %s !" % ("ton ami" if pals.size() == 1 else "tous tes amis")])
	l.append(["sac_dos", "Tu as maintenant %d points" % int(bank.pts)])
	if won:
		l.push_front([sort, "Cent victoires : %s est à toi !" % ("la voiture de course" if sort == "voiture" else "la moto de course")])
	elif sort != "roller" and not Vehicules.store().a.has(sort):
		l.append([sort, "%d victoire%s sur %d pour gagner %s" % [int(m.victoires), "s" if int(m.victoires) > 1 else "", CENT, "la voiture" if sort == "voiture" else "la moto"]])
	return {"pts": pts, "lignes": l, "gagne": won}


static func win(sort: String) -> bool:
	## À la centième victoire, l'engin de la course devient le nôtre. Vrai si c'est à l'instant.
	if sort == "roller" or int(book(sort).victoires) < CENT or Vehicules.store().a.has(sort):
		return false
	Vehicules.store().a[sort] = 0
	Vehicules.store().choix = sort
	Jeu.stat("bolides")
	return true


func _podium(n: int) -> void:
	step = "podium"
	var here := track()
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
		var at := here.steps()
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
	var c := Interieur.ORIGIN + here.steps()
	var t0 := Time.get_ticks_msec()
	main.cam.pilot = func(_d: float) -> Array:
		var t := (Time.get_ticks_msec() - t0) * 0.001
		var a := sin(t * 0.35) * 0.32
		return [c + Vector3(sin(a) * 5.6, 1.9, cos(a) * 5.6), c + Vector3(0, 0.95, 0), 42.0]
	var g := _score(n)
	Son.music("musique_fete", 0.6)
	await main.voile.open(0.5)
	for k in 4:
		main.fx.burst(["etoile", "petale", "etoile", "coeur"][k], c + Vector3([-1.2, 1.2, 0.0, -0.4][k], 2.1, 0.3), 16)
		if k % 2 == 0:
			Son.play("artifice" if k == 0 else "bravo", -5.0)
		await main._wait(0.35)
	await main._wait(0.8)
	if race == null:
		return
	if g.gagne:
		await _hand_over(here, c)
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


func _hand_over(here: LieuCircuit, c: Vector3) -> void:
	## Cent victoires : l'engin arrive devant le podium, tout neuf, et il est à nous.
	var sort := race.kind
	main.save()
	var stand := Node3D.new()
	here.add_child(stand)
	stand.position = here.steps() + Vector3(0, 0, 2.3)
	var m := Vehicules.model(sort, 0)
	m.scale = Vector3.ONE * 0.05
	stand.add_child(m)
	var tw := create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * 1.25, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(m, "rotation:y", TAU * 1.5, 6.5).from(0.6)
	var t0 := Time.get_ticks_msec()
	main.cam.pilot = func(_d: float) -> Array:
		var t := (Time.get_ticks_msec() - t0) * 0.001
		var a := -0.5 + t * 0.14
		return [c + Vector3(sin(a) * 6.4, 1.7, 2.3 + cos(a) * 4.6), c + Vector3(0, 0.75, 1.9), 44.0]
	var card := Fanfare.new("Cent victoires !", "La voiture de course est à toi. Elle t'attend sur ton île." if sort == "voiture" else "La moto de course est à toi. Elle t'attend sur ton île.")
	main.layer.add_child(card)
	Son.play("bravo", 0.0)
	Settings.vibrate(60)
	for k in 6:
		main.fx.burst(["etoile", "coeur", "etoile", "petale", "etoile", "coeur"][k], c + Vector3([-1.6, 1.6, -0.8, 0.8, 0.0, -1.2][k], 2.0, 2.0), 20)
		if k % 2 == 0:
			Son.play("artifice", -4.0)
		await main._wait(0.75)
		if race == null:
			break
	await main._wait(1.2)
	if is_instance_valid(card):
		card.leave()


func _finish(next: String) -> void:
	## On range la course et l'on se retrouve devant le comptoir, ou de nouveau sur la ligne.
	var party := main.rally.step == "course"
	var boss := party and int(main.rally.room.chef) == main.rally.me()
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.4)
	_clear()
	main.rally.over()
	main.save()
	if place() == null:
		return
	if next == "encore" and not party:
		await start()
		return
	var d := track().desk()
	main.player.teleport(track()._w(Vector2(d.x + 1.4, d.z + 2.7)), Vector2(-0.4, -1).normalized())
	place().frame(main.cam)
	main.cam.snap()
	main._busy = false
	await main.voile.open(0.45)
	main._start_controls()
	main.refresh_action()
	Son.music("musique_fete", 1.0)
	if next == "boutique":
		open_shop()
	elif next == "encore":
		main.rally.again(boss)


func _clear() -> void:
	step = ""
	main.cam.pilot = Callable()
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	if is_instance_valid(race):
		race.queue_free()
	race = null
	if _engine:
		_engine.stop()
		_skid.stop()
	main.player.visible = true
	var here := track()
	if here:
		here.joy = 0.25
		here.light_up(0, Color.WHITE)
		for s in here.stars:
			s.visible = true
		for c in here.cones:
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
