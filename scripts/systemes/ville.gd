class_name Ville
extends Systeme
## Belle-Étoile, la grande ville : on y va en paquebot, depuis l'embarcadère de la plage, à partir du niveau 15.
## Des rues, des boutiques, des habitants qui vivent leur vie, la fête chaque soir. C'est là que les joueurs se retrouvent :
## chacun y vient avec son personnage, son sac et ses piécettes, et repart avec.

const ID := "ville"
const NOM := "Belle-Étoile"
const SHIP := Vector3(0.0, -0.05, 50.55)      ## le paquebot à quai, en ville
const TINTS := {"teinte_a": Color("#3F5E9E"), "teinte_b": Color("#FFFFFF"), "teinte_c": Color("#D9584F"), "lueur": Color("#ffd58a")}

var ship: Node3D                     ## le paquebot de l'île affichée
var wheel: Node3D                    ## la jante de la grande roue
var cabins: Array[Node3D] = []
var spin := 0.0                      ## angle de la grande roue

var _home: IslandData
var _city: IslandData                ## relief de la ville, gardé après la première visite
var _node: Node3D
var _acts: Array[Interactable] = []
var _busy := false
var _t := 0.0


func _setup() -> void:
	_home = main.data


# --- questions simples ------------------------------------------------------------------------------------------------

static func here() -> bool:
	return Jeu.in_town()


static func store() -> Dictionary:
	## Ce que le joueur a fait en ville : visites, rencontres, petits boulots.
	return Jeu.state.get_or_add("ville", {"n": 0})


static func open_level() -> int:
	return int(Db.cles.get("ville", 15))


static func reachable() -> bool:
	## Celui qui a déjà vu la ville garde sa place à bord, quel que soit son niveau.
	return Jeu.level() >= open_level() or Jeu.loose() or int(Jeu.state.get("ville", {}).get("n", 0)) > 0


func goal_text() -> String:
	## Le rappel à l'écran, en ville, quand aucune quête n'occupe déjà la place (voir Main._refresh_goal).
	if Clock.is_between(18.5, 20.0):
		return "%s  ·  la fête commence à 20 h, devant la tour" % NOM
	return "%s  ·  %s" % [NOM, "la fête bat son plein devant la tour !" if Clock.is_between(20.0, 1.0) else "promène-toi, entre dans les boutiques"]


# --- le voyage ----------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"paquebot":
			if here():
				main._ask("On rentre à la maison ?", [{"t": "Oui, larguez les amarres"}, {"t": "Encore un peu"}], func(k: int) -> void:
					if k == 0:
						leave())
			elif Jeu.guest() and not Jeu.partner():
				main.travel._visitor_quay()
			elif not reachable():
				main._narrate(["Le paquebot pour Belle-Étoile, la grande ville. Il n'embarque que les habitués de la mer : reviens au niveau %d." % open_level()])
			else:
				Son.play("ui_ouvrir", -5.0)
				main._open_panel(departures())
			return true
	return false


func departures() -> ChoixPanel:
	## Au guichet du paquebot.
	var p := ChoixPanel.new("L'Étoile des Mers", "Le paquebot est toujours gratuit. Il fait l'aller-retour aussi souvent que tu veux.", Vector2(1000, 520))
	p.leaves = true
	p.options.append([NOM, "La grande ville : des boutiques, des habitants à rencontrer, la fête chaque soir. Les joueurs s'y retrouvent.", load("res://assets/textures/carte_ville.png"), func() -> void: main.both.ask(Ensemble.VILLE, go), true])
	return p


func rush(near := "", word := "", ticket := "", who := {}) -> bool:
	## Un ami nous y attend : on y va tout de suite, sans la promenade en bateau. Faux si l'on ne peut pas partir d'ici.
	if here():
		return true
	if _busy or main._busy or not reachable() or main.data.id() != "" or Jeu.guest() and not Jeu.partner() or main.share.company() and not Salon.on():
		return false
	await go(near, word, ticket, who)
	return here()


func go(near := "", quick := "", ticket := "", who := {}) -> void:
	## Vers la ville. « quick » : ce que l'on lit pendant un voyage éclair (voir rush) ; vide : la vraie traversée.
	if _busy or here():
		return
	_busy = true
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await main.get_tree().process_frame
	await _cast_off(quick != "")
	main.share.gate.step_out()
	Jeu.state["quai"] = [snappedf(dock(main).x, 0.01), snappedf(dock(main).y, 0.01)]
	main.save()
	var first := int(store().get("n", 0)) == 0
	Citadins.refresh()
	Jeu.visite = world_of()
	Clock.town = true
	await _show(true)
	store()["n"] = int(store().get("n", 0)) + 1
	Jeu.stat("villes")
	main.share.town.enter(near, ticket, who)      # d'autres joueurs sont peut-être là : on écoute pendant que le voile se lève
	if quick != "":
		await main.voile.say(quick, 1.0)
	else:
		await main.voile.say("Belle-Étoile. Même le port a mis un chapeau." if first else "Te revoilà en ville.", 1.8)
	var t := 0.0
	while main.share.town.waiting() and t < 4.0:
		await main.get_tree().process_frame
		t += main.get_process_delta_time()
	await main.voile.open(0.9)
	_free()
	if first:
		Jeu.gain(40)
	if quick != "":
		_busy = false
		return
	main.news.push(NOM, Style.icon("ile"), [[Style.icon("calendrier"), "Le grand panneau, à gauche, dit tout ce qui se joue"]] + ([[Style.icon("jeu"), "Cache-cache et jeux au kiosque, sur la place"]] if Recre.open_to_me() else []) + [[Style.icon("boutique"), "Des boutiques dans chaque rue"], [Style.icon("joie"), "La fête commence à 20 h, devant la tour"], [Style.icon("ancre"), "Le paquebot te ramène quand tu veux"]], Style.CIEL, 5.0)
	_busy = false
	_ask_web()


func _ask_web() -> void:
	## Une seule fois : on dit que des joueurs venus d'internet se promènent ici aussi, et comment rester entre soi.
	if Relais.url() == "" or Settings.get_v("ville_internet_vu") or not Settings.get_v("ville_internet") or not Settings.get_v("multi") or not Settings.get_v("ville_multi"):
		return
	Settings.set_v("ville_internet_vu", true)
	main._open_panel(web_notice())


static func web_notice() -> Question:
	var q := Question.new("Tous les joueurs se croisent ici", "En ville, tu rencontres aussi des joueurs venus par internet. Ils voient ton prénom, ta tenue et tes gestes, et l'on se parle avec des phrases toutes faites. Un parent peut changer cela dans Réglages, Famille.", "D'accord", "Même Wi-Fi seulement")
	q.answered.connect(func(yes: bool) -> void:
		if not yes:
			ReglagesPanel.with_code(q.get_parent(), func() -> void: Settings.set_v("ville_internet", false)))
	return q


func leave() -> void:
	## Retour chez soi.
	if _busy or not here():
		return
	_busy = true
	await _cast_off()
	main.share.close()                   # ceux qui restent en ville continuent sans nous
	if not await come_home():
		_busy = false
		return
	await main.voile.say("Te revoilà chez toi. L'île t'a gardé ta place.", 1.6)
	await main.voile.open(0.9)
	_free()
	main.catch_up()
	if Salon.on():
		main.share.open_island()
	_busy = false


func come_home() -> bool:
	## Remet en place l'île du joueur et son heure à elle (derrière le voile).
	Jeu.visite = {}
	Clock.town = false
	Clock.home()
	if await main.share.gate.come_back():
		main.travel.late = 0
		return false                     # des amis animent l'île : elle arrive de chez eux
	await _show(false)
	return true


func _free() -> void:
	main._busy = false
	main._start_controls()
	main.refresh_action()


func _cast_off(quick := false) -> void:
	## On monte à bord : le bateau s'éloigne du quai, puis le voile se ferme.
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.pending = null
	Clock.running = false
	main.hud.set_visible_hud(false)
	if main.player.sitting:
		main._stand_up()
	main.wheels.step_off()
	Son.music("", 1.4)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.4)
	if main.inside:
		main._leave_room_now()
	if ship == null or quick:
		return
	var base: Transform3D = ship.get_meta("base")
	main.player.sit_at(base * Vector3(7.0, 2.55, 0.0), Vector2(1, 0).rotated(-base.basis.get_euler().y))
	main.player.avatar.set_expression("rieur", 6.0)
	var eye := base * Vector3(20.0, 5.6, 15.0)
	main.cam.set_shot(eye, base * Vector3(2.0, 2.6, 0.0), 46.0)
	main.cam.shot_now()
	await main.voile.open(0.4)
	Son.play("corne", -3.0)
	Son.play("depart", -8.0)
	# il part droit devant, aussi loin que l'eau est libre : depuis la 0.27, le quai peut être n'importe où sur la côte
	var run := 22.0
	for d in 22:
		var bow := base * Vector3(14.5 + d, 0, 0)
		if not here() and main.data.height(bow.x, bow.z) > -0.45:
			run = maxf(2.0, d - 1.0)
			break
	var tw := main.create_tween()
	tw.tween_method(func(k: float) -> void:
		var tr := base.translated_local(Vector3(k * run, 0, 0))
		ship.set_meta("base", tr)
		main.player.global_position = tr * Vector3(7.0, 2.55 + sin(k * 9.0) * 0.04, 0.0), 0.0, 1.0, 5.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await main._wait(1.8)
	Son.play("depart", -7.0, 0.9)
	await main._wait(1.9)
	await main.voile.close(1.0)
	if tw.is_running():
		await tw.finished
	if is_instance_valid(ship):
		ship.set_meta("base", base)
	main.player.stand_up()
	main.cam.clear_shot(true)


func _show(town: bool) -> void:
	## Installe le relief, les rues et tout ce qui vit dans la ville, ou sur l'île du joueur.
	if town and _city == null:
		_city = IslandData.load_dream(ID)
	var d := _city if town else _home
	main.data = d
	main.terrain.change(d)
	main.world.change(d)
	main.walk.setup(d)
	main.fx.data = d
	await main.load_island()
	main.apply_quality()
	var at := Vector2(d.layout.depart[0], d.layout.depart[1]) if town else dock(main)
	if main.walk.blocked(at, 0.2):
		at = Vector2(main.walk.nearest_free(at))
	main.player.visible = true
	main.player.teleport(at, Vector2(0, -1))
	main.cam.clear_shot(true)
	main.cam.yaw = 0.0
	main.cam.pitch = 0.36
	main.cam.dist = CameraRig.WALK
	main.cam.snap()
	main.meteo.refresh()
	main.day.apply(Clock.hour)
	main.folk.place_all()
	main._refresh_goal()


static func dock(m: Main) -> Vector2:
	## Devant l'embarcadère, sur l'île du joueur.
	var p := m.batiments.threshold("grand_port")
	return p if p != Vector2.INF else Places.at("ponton", Vector2(0, -1.6))


# --- ce que contient la ville ----------------------------------------------------------------------------------------------

static func world_of() -> Dictionary:
	## La ville, telle qu'elle est pour tout le monde. Rien de ce qu'on y fait ne la change.
	var L: Dictionary = Db.read_json("res://data/iles/ville.json")
	Jeu._whole_numbers(L)
	var w := Monde.vide(2612)
	for k: Array in [["arbres", "a"], ["buissons", "b"], ["rochers", "r"], ["fleurs", "f"]]:
		for i in L[k[0]].size():
			w[k[0]]["%s%d" % [k[1], i]] = L[k[0]][i]
	w.batiments = L.batiments
	for m: Array in L.mobilier:
		w.poses[Monde.poser(w.poses, w, m[0], float(m[1]), float(m[2]), float(m[3]), int(m[4]))]["fixe"] = 1
	w["reve"] = ID
	w["nom"] = NOM
	w["jour"] = Clock.tour
	refresh_sky(w)
	return w


static func refresh_sky(w: Dictionary) -> void:
	## Saison et temps de la ville : les mêmes pour tous ceux qui s'y promènent.
	var d := Clock.today()
	w["saison"] = Saison.of(d)
	w["meteo"] = Saison.sky(d, Saison.slot())
	w["date"] = Saison.words(d)
	w["ciel"] = _sky_now()


static func _sky_now() -> int:
	return Clock.today() * 100 + Saison.slot()


func clear() -> void:
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()
	ship = null
	main.batiments.others.clear()
	wheel = null
	cabins.clear()
	if _node:
		_node.queue_free()
		_node = null


func load_world() -> void:
	var town := here()
	if Jeu.dream() and not town:
		return
	_node = Node3D.new()
	_node.name = "Ville"
	main.world.add_child(_node)
	if town:
		_ship(Transform3D(Basis.IDENTITY, SHIP), Transform3D(Basis.IDENTITY, Vector3(0, IslandData.SEA_LEVEL + 1.30, 45.95)))
		for n in ["bordures", "marques", "quai"]:
			var mi := _mesh("ville_rues", n, Vector3.ZERO, main.world.objet_mat)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wheel()
		_fountain()
	else:
		moor()


func moor() -> void:
	## Le paquebot à quai devant l'île, le long du grand quai : il le suit quand on le déplace.
	if _node == null or here():
		return
	if is_instance_valid(ship):
		ship.queue_free()
		_gang.queue_free()
		for i in _acts:
			main.inter.remove(i)
		_acts.clear()
	var turn := Basis(Vector3.UP, Places.yaw("quai"))
	var s := Places.at("quai", Places.SHIP)
	var g := Places.at("quai", Places.GANGWAY)
	# la passerelle monte un peu plus : le quai de l'île est plus bas que celui de la ville
	_ship(Transform3D(turn, Vector3(s.x, -0.05, s.y)), Transform3D(turn * Basis.from_scale(Vector3(1.0, 1.21, 1.0)), Vector3(g.x, Places.DECK + 0.05, g.y)))


var _gang: MeshInstance3D            ## la passerelle du paquebot


func _mesh(file: String, n: String, at: Vector3, mat: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n.capitalize().replace(" ", "")
	mi.mesh = Modeles.mesh(file, n)
	mi.material_override = mat
	mi.position = at
	mi.layers = 1 | 2
	(parent if parent else _node).add_child(mi)
	return mi


func _act(i: Interactable) -> Interactable:
	_acts.append(main.inter.add(i))
	return i


func _ship(base: Transform3D, gangway: Transform3D) -> void:
	## Le paquebot à quai et sa passerelle.
	var mat := Modeles.objet(TINTS)
	main.batiments.others.assign([Batiments.solid("paquebot", base.origin, base.basis.get_euler().y)])      # la caméra reste du côté du quai
	ship = Node3D.new()
	ship.name = "Paquebot"
	ship.transform = base
	ship.set_meta("base", base)
	_node.add_child(ship)
	var near := _mesh("ville_decor", "paquebot", Vector3.ZERO, mat, ship)
	near.visibility_range_end = 48.0
	var far := _mesh("ville_decor", "paquebot_loin", Vector3.ZERO, mat, ship)
	far.visibility_range_begin = 47.2    # les deux versions se recouvrent un peu : jamais un instant sans paquebot
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := _mesh("ville_decor", "passerelle", Vector3.ZERO, main.world.objet_mat)
	g.transform = gangway
	_gang = g
	var foot := gangway * Vector3(0, 0, -0.8)
	_act(Interactable.make("paquebot", foot, 1.9, "Embarquer", "ancre", {}, 2))
	for k: float in [-8.0, 0.0, 8.0]:
		var p := base * Vector3(k, 4.6, 2.2)
		main.lights.put("paquebot%d" % int(k), p, Color("#ffd9a0"), 1.1, 7.0)


# --- la grande roue ----------------------------------------------------------------------------------------------------------

func _wheel() -> void:
	var id := main.batiments.find("grande_roue")
	if id == "":
		return
	var pts: Dictionary = Db.points.grande_roue
	var root: Node3D = main.batiments.nodes[id].node
	var mat: Material = Batiments.material("grande_roue", 0)
	wheel = Node3D.new()
	wheel.position = Vector3(pts.moyeu[0], pts.moyeu[1], pts.moyeu[2])
	root.add_child(wheel)
	_mesh("bat_grande_roue", "jante", Vector3.ZERO, mat, wheel)
	for k in 10:
		var c := Node3D.new()
		root.add_child(c)
		_mesh("bat_grande_roue", "nacelle", Vector3.ZERO, Batiments.material("grande_roue", 0), c)
		cabins.append(c)
	_turn(0.0)


func cabin_at(k: int) -> Vector3:
	## Point d'accroche d'une nacelle, dans le repère de la roue.
	var pts: Dictionary = Db.points.grande_roue
	var a := spin + k * TAU / 10.0
	return Vector3(pts.moyeu[0] + cos(a) * float(pts.rayon), pts.moyeu[1] + sin(a) * float(pts.rayon), pts.moyeu[2])


func _turn(_delta: float) -> void:
	# elle suit l'heure de la ville : tous les joueurs voient les nacelles à la même place
	spin = fposmod(Clock.now() * 0.10, TAU)
	wheel.rotation.z = spin
	for k in cabins.size():
		cabins[k].position = cabin_at(k)
		cabins[k].rotation.z = sin(_t * 0.9 + k * 1.7) * 0.05


# --- la fontaine -------------------------------------------------------------------------------------------------------------

func _fountain() -> void:
	var id := main.batiments.find("fontaine_etoile")
	if id == "":
		return
	var root: Node3D = main.batiments.nodes[id].node
	for r: Array in [[Vector3(0, 2.72, 0), 46, 0.55, 2.4], [Vector3(0, 1.90, 0), 40, 1.25, 1.5]]:
		var p := CPUParticles3D.new()
		p.position = r[0]
		p.amount = r[1]
		p.lifetime = 0.9
		p.preprocess = 1.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = r[2]
		p.emission_ring_inner_radius = r[2] * 0.9
		p.emission_ring_height = 0.02
		p.direction = Vector3.UP
		p.spread = 26.0
		p.initial_velocity_min = r[3] * 0.7
		p.initial_velocity_max = r[3]
		p.gravity = Vector3(0, -7.5, 0)
		p.scale_amount_min = 0.05
		p.scale_amount_max = 0.11
		var q := QuadMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = load("res://assets/textures/p_doux.png")
		m.albedo_color = Color(0.86, 0.96, 1.0, 0.75)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		q.material = m
		p.mesh = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_range_end = 46.0
		root.add_child(p)


# --- au fil du temps -----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _node == null:
		return
	_t += delta
	if is_instance_valid(ship):
		var base: Transform3D = ship.get_meta("base")
		ship.transform = base.translated(Vector3(0, sin(_t * 0.7) * 0.045, 0)) * Transform3D(Basis.from_euler(Vector3(sin(_t * 0.55) * 0.008, 0, sin(_t * 0.43) * 0.005)), Vector3.ZERO)
	if wheel and not main.inside:
		_turn(minf(delta, 0.1))
	if here() and int(Jeu.visite.get("ciel", 0)) != _sky_now():
		refresh_sky(Jeu.visite)
		main.meteo.refresh()
		main.folk.dress()
