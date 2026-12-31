class_name Enigmes
extends Accueil
## L'Îlot aux Énigmes : une petite maison au milieu de la mer, et Maître Rébus dedans. Trois épreuves : gagner une course de bateaux,
## répondre à une question, trouver le symbole caché dans une image. Les trois lampes allumées, son grand coffre s'ouvre.

const LIEU := "enigmes"
const EPREUVES := ["course", "question", "symbole"]
const NOMS := {"course": "La régate", "question": "La question", "symbole": "Le symbole caché"}
const TRESOR := {"piecettes": 5000, "objets": [["chouette_or", 1], ["or", 8], ["cristal", 5], ["poussiere_etoile", 3]]}
const SEMAINE := {"piecettes": 1200, "objets": [["or", 2], ["cristal", 1]]}      ## et chaque semaine, un trésor plus petit
const COULEURS := {"course": Color("#5b9be0"), "question": Color("#f0705e"), "symbole": Color("#6cc9ad")}

## la question, la bonne réponse, puis deux mauvaises
const QUESTIONS := [
	["Plus il y en a, moins on y voit. Qu'est-ce que c'est ?", "Le brouillard", "Les étoiles", "Les lunettes"],
	["Elle a deux aiguilles, et elle ne sait pas coudre.", "Une horloge", "Une chaussette", "Une abeille"],
	["Il monte et il descend sans jamais bouger.", "Un escalier", "Un écureuil", "Un ballon"],
	["Il a des dents, mais il ne mord jamais.", "Un peigne", "Un requin", "Un biscuit"],
	["Elle est pleine de trous, et pourtant elle garde l'eau.", "Une éponge", "Une passoire", "Une bouteille"],
	["Plus elle sèche, plus elle est mouillée.", "Une serviette", "Une feuille", "Une route"],
	["Il faut le casser avant de s'en servir.", "Un œuf", "Un verre", "Un vélo"],
	["On la trouve au début de la nuit et à la fin du matin.", "La lettre N", "La lune", "La rosée"],
	["Combien de pattes a une araignée ?", "Huit", "Six", "Dix"],
	["Nous sommes lundi. Quel jour serons-nous dans deux jours ?", "Mercredi", "Mardi", "Jeudi"],
	["À quelle heure le bateau de marchandises se range-t-il à quai ?", "À 8 heures", "À midi", "À 18 heures"],
	["Qui tient la boutique de l'île ?", "Grisou", "Honoré", "Quasar"],
	["Quel animal garde le port, avec sa marinière ?", "Une loutre", "Un canard", "Un homard"],
	["Un escargot grimpe un mur de trois mètres. Le jour, il monte de deux mètres ; la nuit, il glisse d'un mètre. Quel jour touche-t-il le haut ?", "Le deuxième", "Le troisième", "Le quatrième"],
	["Si on le nourrit, il vit. Si on lui donne à boire, il meurt.", "Le feu", "Un cactus", "Un poisson"],
	["Il a un chapeau et pas de tête, un pied et pas de chaussure.", "Un champignon", "Un épouvantail", "Un marin"],
	["Que cherche-t-on dans les rochers pour faire des outils dorés ?", "Des pépites d'or", "Des coquillages", "Des plumes"],
	["Du bleu et du jaune, bien mélangés, cela fait…", "Du vert", "Du violet", "De l'orange"],
	["Combien de mois ont vingt-huit jours ?", "Tous les douze", "Un seul", "Deux"],
	["Qu'est-ce qui pèse le plus lourd : un kilo de plumes, ou un kilo de cailloux ?", "C'est pareil", "Les cailloux", "Les plumes"],
	["Qu'est-ce qu'une baleine n'est pas ?", "Un poisson", "Un animal", "Un très bon nageur"],
	["Elle porte trois chapeaux, et elle ne dit jamais bonjour.", "La maison des marchands", "La mairie", "La girafe"],
	["Quand je suis debout, ils sont couchés. Quand je suis couché, ils sont debout.", "Mes pieds", "Mes cheveux", "Mes parents"],
	["Qui voyage autour du monde en restant dans son coin ?", "Un timbre", "Un pirate", "Un nuage"],
	["Quel est le jour du marché ?", "Le samedi", "Le lundi", "Le jeudi"],
	["J'ai des feuilles et je ne suis pas un arbre. J'ai un dos et je ne suis pas un animal.", "Un livre", "Une salade", "Une chaise"],
]

var regatta: Regate
var _house: Node3D
var _smoke: MeshInstance3D
var _door: Interactable
var _host: HabitantRig
var _lamps := {}
var _lid: MeshInstance3D
var _t := 0.0
var _opening := false


# --- règles ------------------------------------------------------------------------------------------------------------------------

static func mine() -> Dictionary:
	var m: Dictionary = Jeu.state.get_or_add("enigmes", {"faits": {}, "semaine": -1, "coffres": 0, "essais": {}, "ouvert": false})
	if m.ouvert and int(m.semaine) != week():
		m.ouvert = false                 # une nouvelle semaine : de nouvelles épreuves
		m.faits = {}
	return m


static func week() -> int:
	return floori((Clock.civil() - Clock.weekday(Clock.civil())) / 7.0)


static func done(what: String) -> bool:
	return bool(mine().faits.get(what, false))


static func ready_to_open() -> bool:
	return not mine().ouvert and EPREUVES.all(func(e: String) -> bool: return done(e))


static func treasure() -> Dictionary:
	return TRESOR if int(mine().coffres) == 0 else SEMAINE


static func win(what: String) -> void:
	mine().faits[what] = true
	Jeu.stat("epreuve_" + what)
	Jeu.gain(Jeu.share(0.012, 3))


# --- sur l'îlot ------------------------------------------------------------------------------------------------------------------------

func clear() -> void:
	if regatta:
		regatta.stop()
	if _door:
		main.inter.remove(_door)
	_door = null
	if is_instance_valid(_house):
		_house.queue_free()
	_house = null


func load_world() -> void:
	if main.data.id() != "" or not Large.plan().ilots.has(LIEU):
		return
	var P: Dictionary = Large.plan().ilots[LIEU]
	var o := Large.center(LIEU)
	_house = Node3D.new()
	_house.name = "MaisonAuxEnigmes"
	main.world.add_child(_house)
	_house.position = main.world.ground_pos(o.x + float(P.maison[0]), o.y + float(P.maison[1])) - Vector3(0, 0.05, 0)
	_house.rotation.y = deg_to_rad(float(P.maison[2]))
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("enigmes", "maison")
	m.material_override = Modeles.objet({"teinte_a": Color("#5b4bb5"), "teinte_b": Color("#fff0e4"), "teinte_c": Color("#f2b84a"), "lueur": Color("#ffcf7a")})
	m.layers = 1 | 2
	m.visibility_range_end = 130.0
	_house.add_child(m)
	var c: Vector2 = o
	for q: Array in P.dalles:
		_garden("dalle", c + Vector2(q[0], q[1]), q[2], 1.0, -0.015)
	for q: Array in P.buis:
		_garden("buis", c + Vector2(q[0], q[1]), q[2], 1.0, -0.02)
	for q: Array in P.cerisiers:
		var n := Node3D.new()
		_house.add_child(n)
		n.global_position = main.world.ground_pos(c.x + q[0], c.y + q[1])
		n.rotation.y = deg_to_rad(q[2])
		n.scale = Vector3.ONE * float(q[3])
		main.world._plant(n, "cerisier")
	_smoke = MeshInstance3D.new()
	_smoke.mesh = Modeles.mesh("enigmes", "fumee")
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color("#f4eeff")
	_smoke.material_override = sm
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke.visibility_range_end = 110.0
	_house.add_child(_smoke)
	_door = main.inter.add(Interactable.make("porte_enigmes", main.world.ground_pos(o.x + float(P.porte[0]), o.y + float(P.porte[1]) - 0.7) + Vector3(0, 0.6, 0), 1.6, "Entrer", "porte", {}, 2))
	_door.stand = Vector2(o.x + float(P.porte[0]), o.y + float(P.porte[1]))
	main.lights.put("enigmes", _house.position + Vector3(0.92, 1.55, 2.4), Color("#ffc873"), 1.2, 4.9)


func _garden(mesh: String, p: Vector2, a: float, k: float, down: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("enigmes", mesh)
	m.material_override = Modeles.objet({"teinte_a": Color("#c9764f")})
	m.layers = 1 | 2
	m.visibility_range_end = 60.0
	_house.add_child(m)
	m.global_position = main.world.ground_pos(p.x, p.y) + Vector3(0, down, 0)
	m.rotation.y = deg_to_rad(a)
	m.scale = Vector3.ONE * k


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_house) and is_instance_valid(_smoke) and _house.is_visible_in_tree():
		# un point d'interrogation qui monte, se dandine et s'efface
		var k := fposmod(_t / 5.5, 1.0)
		_smoke.position = Vector3(-0.9 + sin(_t * 0.9) * 0.18, 3.7 + k * 2.6, -0.9)
		_smoke.rotation.y = sin(_t * 0.5) * 0.7
		_smoke.scale = Vector3.ONE * (0.45 + k * 0.95)
		(_smoke.material_override as StandardMaterial3D).albedo_color.a = clampf(minf(k * 5.0, (1.0 - k) * 1.7), 0.0, 0.9)
	if is_instance_valid(_host):
		var p := main.player.global_position
		if _host.global_position.distance_to(p) < 5.0:
			_host.look_toward(p + Vector3(0, 0.85, 0))
		else:
			_host.look_forward()


func rig_of(id: String) -> HabitantRig:
	return _host if id == "rebus" and is_instance_valid(_host) else null


# --- la pièce -------------------------------------------------------------------------------------------------------------------------------

func room_ready(r: Interieur) -> void:
	if r.lieu != LIEU:
		return
	var P := Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	var put := func(n: String, at: Vector3, a := 0.0, tints := {}) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh("enigmes", n)
		mi.material_override = Modeles.objet(tints.merged({"lueur_jour": 0.5}))
		mi.position = at
		mi.rotation.y = a
		r.add_child(mi)
		return mi
	# le coffre, au fond
	put.call("coffre", Vector3(0, 0, -3.35))
	r.walk.add_box(P.x, P.y - 3.35, 0.80, 0.48, 0.0)
	_lid = put.call("couvercle", Vector3(0, 0.74, -3.78))
	_lid.rotation.x = -1.35 if mine().ouvert else 0.0
	for k in 3:
		_lamps[EPREUVES[k]] = put.call("lampe", Vector3(-0.34 + 0.34 * k, 0.40, -3.35 + 0.475))
	_light()
	var i := Interactable.make("enigme_coffre", Interieur.ORIGIN + Vector3(0, 0.7, -2.9), 1.6, "Le grand coffre", "coffre", {}, 2)
	i.stand = P + Vector2(0.35, -2.05)
	r.inter.add(i)
	# l'image, à gauche
	var a := deg_to_rad(34)
	put.call("cadre", Vector3(-2.75, 0.62, -3.0), a)
	_paint(r, Vector3(-2.75, 0.62, -3.0), a)
	i = Interactable.make("enigme_symbole", Interieur.ORIGIN + Vector3(-2.55, 1.0, -2.7), 1.7, "Chercher le symbole", "recherche", {}, 2)
	i.stand = P + Vector2(-2.05, -1.75)
	r.inter.add(i)
	# l'ardoise, à droite
	put.call("ardoise", Vector3(2.65, 0, -2.75), deg_to_rad(-34))
	r.walk.add_box(P.x + 2.65, P.y - 2.75, 0.85, 0.25, deg_to_rad(-34))
	i = Interactable.make("enigme_question", Interieur.ORIGIN + Vector3(2.5, 1.0, -2.5), 1.7, "Répondre à la question", "message", {}, 2)
	i.stand = P + Vector2(1.95, -1.6)
	r.inter.add(i)
	# la maquette, pour la régate
	put.call("maquette", Vector3(3.55, 0, 1.0), 0.0)
	r.walk.add_circle(P.x + 3.55, P.y + 1.0, 0.46)
	i = Interactable.make("enigme_course", Interieur.ORIGIN + Vector3(3.5, 1.0, 1.0), 1.7, "Courir la régate", "ancre", {}, 2)
	i.stand = P + Vector2(2.55, 1.15)
	r.inter.add(i)
	for q: Array in [[-3.75, 0.55, 20], [-0.95, -3.55, -30], [3.95, 2.75, 60], [-3.4, 2.65, 100]]:
		put.call("livres", Vector3(q[0], 0, q[1]), deg_to_rad(q[2]))
		r.walk.add_circle(P.x + q[0], P.y + q[1], 0.36)
	# et Maître Rébus
	_host = HabitantRig.new()
	r.add_child(_host)
	_host.build(Db.hotes.rebus)
	_host.position = Vector3(-0.55, 0, -0.95)
	_host.rotation.y = deg_to_rad(14)
	_host.play_loop("idle", 0.0)
	r.walk.add_circle(P.x - 0.55, P.y - 0.95, 0.34)
	i = Interactable.make("hote", Interieur.ORIGIN + Vector3(-0.55, 0.75, -0.95), 1.8, "Parler à Maître Rébus", "parler", {"who": "rebus"}, 3)
	i.stand = P + Vector2(-0.25, 0.35)
	r.inter.add(i)


func room_left() -> void:
	_host = null
	_lamps.clear()
	_lid = null


func _light() -> void:
	for e: String in _lamps:
		var on := done(e) or bool(mine().ouvert)
		(_lamps[e] as MeshInstance3D).material_override = Modeles.objet({"teinte_a": COULEURS[e] if on else Color("#4a4466"), "lueur_jour": 1.0 if on else 0.0})


func _paint(r: Interieur, at: Vector3, a: float) -> void:
	## L'image, vue de loin : quelques grandes couleurs et des dizaines de petites choses.
	var b := Basis(Vector3.UP, a)
	for k in 26:
		var s := Sprite3D.new()
		s.texture = Db.icon(SymbolePanel.crowd()[(k * 7) % SymbolePanel.crowd().size()])
		s.pixel_size = 0.0022
		s.shaded = false
		s.position = at + b * Vector3(-1.12 + 0.375 * (k % 7) + 0.09 * (k / 7 % 2), 0.28 + 0.38 * (k / 7), 0.055 + 0.0015 * k)
		s.rotation = Vector3(0, a, sin(k * 2.3) * 0.5)
		r.add_child(s)


# --- les épreuves -----------------------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"porte_enigmes":
			main._go_in(LIEU)
			return true
		"hote":
			if main.inside and main.room.lieu == LIEU:
				_talk()
				return true
		"enigme_course":
			_offer("course")
			return true
		"enigme_question":
			_offer("question")
			return true
		"enigme_symbole":
			_offer("symbole")
			return true
		"enigme_coffre":
			_chest()
			return true
	return false


func _talk() -> void:
	if not mine().get("vu", false):
		mine()["vu"] = true
		await ask("rebus", ["Oh ! Un visiteur. Entre, entre, ne marche pas sur les questions.", "Je suis Maître Rébus. Ce coffre a trois serrures, et moi trois épreuves : une régate, une question, une image.",
			"Une lampe s'allume à chaque réussite. Quand les trois brillent, tout ce qu'il y a dedans est à toi. Et il y en a beaucoup."])
	if mine().ouvert:
		await ask("rebus", [["Le coffre est vide, et moi je suis content. Reviens lundi : j'aurai trois nouvelles épreuves.", "Je prépare les prochaines. Ne regarde pas mes notes. Bon, un tout petit peu.", "Tu as tout trouvé ! Il me faut une semaine pour redevenir mystérieux."][randi() % 3]])
		return
	if ready_to_open():
		await ask("rebus", ["Les trois lampes brillent. Eh bien ? Qu'est-ce que tu attends pour l'ouvrir ?"])
		return
	var left := EPREUVES.filter(func(e: String) -> bool: return not done(e))
	var k := await ask("rebus", ["Il te reste %s. Par laquelle commence-t-on ?" % ("une épreuve" if left.size() == 1 else "%s épreuves" % ["", "", "deux", "trois"][left.size()])], left.map(func(e: String) -> String: return NOMS[e]) + ["Plus tard"])
	if k >= 0 and k < left.size():
		await _start(left[k])


func _offer(what: String) -> void:
	if done(what) or mine().ouvert:
		await ask("rebus", ["Celle-là, tu l'as déjà gagnée. Sa lampe brille !" if not mine().ouvert else "Le coffre est ouvert, cette semaine. Reviens lundi pour de nouvelles épreuves."])
		return
	await _start(what)


func _start(what: String) -> void:
	match what:
		"question":
			await _question()
		"symbole":
			_picture()
		"course":
			var k := await ask("rebus", ["Quatre bateaux, huit portes, une seule place qui compte : la première.", "Passe entre les deux bouées de chaque porte. La flèche te montre la suivante."], ["À l'eau !", "Plus tard"])
			if k == 0:
				await main.duel.ask("regate", race)


func _question() -> void:
	var m := mine()
	var n := int(m.essais.get("question", 0))
	var order := range(QUESTIONS.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("questions|%d" % int(Jeu.home.graine))
	for k in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var x: int = order[k]
		order[k] = order[j]
		order[j] = x
	var q: Array = QUESTIONS[order[n % order.size()]]
	m.essais["question"] = n + 1
	var opts := [q[1], q[2], q[3]]
	opts.shuffle()
	var k := await ask("rebus", [["Écoute bien. ", "Voilà la question. ", "Réfléchis avant de répondre. "][n % 3] + String(q[0])], opts, "pensif")
	if k < 0:
		return
	if opts[k] == q[1]:
		Son.play("bravo", -3.0)
		win("question")
		_light()
		await ask("rebus", ["Exact ! C'était bien « %s ». Une lampe de plus." % q[1]], [], "rieur")
		_cheer("question")
		return
	Son.play("rate", -5.0)
	if await ask("rebus", ["Non ! Mais c'est une jolie réponse. J'en ai une autre, si tu veux."], ["Une autre question !", "Plus tard"], "surpris") == 0:
		await _question()


func _picture() -> void:
	var m := mine()
	var p := SymbolePanel.new(hash("image|%d|%d|%d" % [int(Jeu.home.graine), week(), int(m.essais.get("symbole", 0))]))
	p.found.connect(func() -> void:
		win("symbole")
		_light())
	p.closed.connect(func() -> void:
		if p.won:
			_after_picture.call_deferred()
		else:
			m.essais["symbole"] = int(m.essais.get("symbole", 0)) + 1)
	main._open_panel(p)


func _after_picture() -> void:
	await ask("rebus", ["Tu l'as vu ! J'ai mis trois jours à le cacher. Trois jours !"], [], "surpris")
	_cheer("symbole")


func _cheer(what: String) -> void:
	main.save()
	if ready_to_open():
		main.hud.toast("Les trois lampes brillent : ouvre le coffre !", Style.icon("coffre"))
	else:
		main.hud.toast("%s : réussi ! Encore %d" % [NOMS[what], EPREUVES.filter(func(e: String) -> bool: return not done(e)).size()], Style.icon("valider"))


# --- la régate ----------------------------------------------------------------------------------------------------------------------------------

func race(fun := false) -> void:
	## « fun » : une amie m'invite à courir avec elle ; cela ne compte pas pour mes épreuves à moi.
	if regatta or main._busy:
		return
	regatta = Regate.new()
	regatta.main = main
	regatta.lost = int(mine().essais.get("course", 0))
	main.add_child(regatta)
	var place_ := await regatta.run()
	var first := place_ == 1
	var took := regatta.took if is_instance_valid(regatta) else 0.0
	if is_instance_valid(regatta):
		regatta.queue_free()
	regatta = null
	if place_ <= 0:
		main.duel.quit()
		return
	var others := await main.duel.settle(maxi(0, 6000 - roundi(took * 10.0)))
	if not others.is_empty():
		main.news.push("La régate", Style.icon("ancre"), others.slice(0, 1).map(func(o: Array) -> Array: return [Style.icon(o[0]), o[1]]), Style.CIEL, 6.0)
	if fun:
		return
	if first:
		win("course")
	else:
		mine().essais["course"] = int(mine().essais.get("course", 0)) + 1
	await main._wait(0.2)
	main._go_in(LIEU)
	for k in 100:
		if main.inside and main.mode == Main.Mode.JEU and not main._busy:
			break
		await main.get_tree().create_timer(0.1).timeout
	if not main.inside:
		return
	if first:
		_light()
		await ask("rebus", ["Premier ! J'ai tout vu par la fenêtre. Enfin, surtout les éclaboussures."], [], "rieur")
		_cheer("course")
	elif await ask("rebus", ["%s. Ce n'est pas la première place, mais c'est une place." % ["", "", "Deuxième", "Troisième", "Quatrième"][clampi(place_, 2, 4)]], ["On recommence !", "Plus tard"]) == 0:
		await race()


# --- le trésor -----------------------------------------------------------------------------------------------------------------------------------------

func _chest() -> void:
	if mine().ouvert:
		main._narrate(["Le coffre est vide. Il sent encore un peu l'or et la cannelle.", "De nouvelles épreuves arrivent lundi."])
		return
	if not ready_to_open():
		var l := EPREUVES.map(func(e: String) -> String: return "%s : %s" % [NOMS[e], "la lampe brille" if done(e) else "la lampe est éteinte"])
		main._narrate(["Trois serrures, trois lampes.", " ; ".join(l) + "."])
		return
	if _opening:
		return
	_opening = true
	main._busy = true
	main.mode = Main.Mode.CINEMATIQUE
	main.player.locked = true
	main.hud.set_visible_hud(false)
	main.cam.set_shot(Interieur.ORIGIN + Vector3(0.9, 1.75, -0.6), Interieur.ORIGIN + Vector3(0, 0.62, -3.3), 40.0)
	await main._wait(0.8)
	for e: String in EPREUVES:
		Son.play("declic", -2.0, 0.9 + 0.12 * EPREUVES.find(e))
		main.fx.burst("etoile", Interieur.ORIGIN + (_lamps[e] as MeshInstance3D).position, 6)
		await main._wait(0.35)
	Son.play("cadeau", -1.0)
	var tw := create_tween()
	tw.tween_property(_lid, "rotation:x", -1.35, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	main.fx.burst("confettis", Interieur.ORIGIN + Vector3(0, 1.0, -3.2), 60)
	Son.play("bravo", -2.0)
	var t := treasure()
	var m := mine()
	var first := int(m.coffres) == 0
	m.semaine = week()
	m.ouvert = true
	m.coffres = int(m.coffres) + 1
	Jeu.earn(int(t.piecettes))
	var lines := [[Style.icon("songe"), "%d piécettes" % int(t.piecettes), true, Besoins.OR]]
	for o: Array in t.objets:
		if Db.items.has(o[0]):
			Jeu.add_stock(o[0], o[1])
			lines.append([Db.icon(o[0]), Besoins.some(o[0], o[1]) if o[1] > 1 else Db.item_name(o[0])])
	Jeu.stat("coffres_enigmes")
	Jeu.gain(Jeu.share(0.05 if first else 0.02, 5))
	await main._wait(1.6)
	main.cam.clear_shot()
	main.news.push("Le trésor de Maître Rébus !" if first else "Le coffre de la semaine", Style.icon("coffre"), lines, Style.SOLEIL.darkened(0.06))
	_opening = false
	main._busy = false
	main.save()
	main._start_controls()
	main.refresh_action()


func on_map() -> Array:
	return []


static func to_do() -> int:
	## Épreuves encore à gagner cette semaine.
	return 0 if mine().ouvert else EPREUVES.filter(func(e: String) -> bool: return not done(e)).size()
