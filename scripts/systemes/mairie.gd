class_name Mairie
extends Systeme
## La mairie : nom de l'île, réputation du village et grands projets, payés en piécettes et utiles à tout le monde.

const PROJETS := {
	"bancs": {"nom": "Des bancs partout", "icone": "assis", "prix": 500, "desc": "On est toujours mieux assis pour ne rien faire.", "effet": "Six bancs et deux tables de pique-nique, à poser où tu veux.", "objets": {"banc": 6, "table_pique_nique": 2}},
	"lumieres": {"nom": "Des lumières pour rentrer", "icone": "ampoule", "prix": 700, "desc": "Samare en a assez de courir dans le noir. Quasar, lui, vote contre.", "effet": "Huit lampadaires et quatre bornes étoilées.", "objets": {"lampadaire": 8, "borne_etoile": 4}},
	"plage": {"nom": "Grand ménage de la plage", "icone": "ancre", "prix": 900, "desc": "Nérée fournit les seaux. Et les chansons.", "effet": "Davantage de trésors sur le sable, chaque matin, pour toujours."},
	"verger": {"nom": "Le verger partagé", "icone": "pomme", "prix": 1000, "desc": "Honoré a déjà dressé la liste des tartes.", "effet": "Deux poiriers, deux orangers, deux pêchers et deux citronniers à planter.", "objets": {"pousse_poirier": 2, "pousse_oranger": 2, "pousse_pecher": 2, "pousse_citronnier": 2}},
	"marche": {"nom": "Le marché s'installe", "icone": "boutique", "prix": 1400, "desc": "Grisou promet d'être à l'heure. Personne n'y croit.", "effet": "Le marché du samedi ouvre dès 10 h, et plus seulement la nuit."},
	"ciel": {"nom": "Un ciel plus près", "icone": "eclat", "prix": 1800, "desc": "On déplace deux nuages, on époussette la Voie lactée, et voilà.", "effet": "La poussière d'étoile tombe plus souvent des arbres, la nuit."},
}
const ARTIFICE := 250
const TEINTES := ["#ff8d78", "#ffd166", "#6cc9ad", "#8cc4f4", "#c9a2f5", "#f79ab5"]

const CIEL := {
	"fete": ["Le ciel s'ouvre en fleurs, une par une.", "Oh, la bleue ! Non, la rose ! Non, encore la bleue !", "Quelque part sur l'île, quelqu'un applaudit."],
	"nuit": ["Les étoiles ont l'air plus proches, vues d'un banc.", "Celle-ci cligne de l'œil. Ou alors c'est toi.", "Un Rêveur s'est peut-être endormi juste au-dessus.", "Tu en comptes douze, puis tu perds le compte. C'est le but."],
}

var _next := 0.0
var _sky: Interactable               ## « Regarder le ciel », pendant le feu d'artifice
var _gaze := Vector2.ZERO            ## direction regardée ; nulle quand on ne regarde pas le ciel
var _told := -1


func _setup() -> void:
	_sky = Interactable.make("ciel", Vector3.ZERO, 1.6, "Regarder le ciel", "eclat", {}, -2)
	_sky.enabled = false
	main.inter.add(_sky, true)


static func has(p: String) -> bool:
	return Jeu.home.get("projets", {}).has(p)


static func launch(p: String, share: Partage = null) -> bool:
	## Finance un projet, puis le vote. Vrai si c'est fait.
	var d: Dictionary = PROJETS[p]
	if has(p) or not Jeu.spend(int(d.prix)):
		return false
	if not (vote(p) if share == null else await share.orders.ask("projet", [p])):
		Jeu.refund(int(d.prix))          # un ami vient de le voter
		return false
	Jeu.home.get_or_add("projets", {})[p] = Clock.today()
	return true


static func vote(p: String) -> bool:
	## Côté île : le projet est adopté, et ses objets arrivent dans la réserve.
	if not PROJETS.has(p) or has(p):
		return false
	Jeu.home.get_or_add("projets", {})[p] = Clock.today()
	for id: String in PROJETS[p].get("objets", {}):
		Jeu.add_item(id, int(PROJETS[p].objets[id]), true)
	Jeu.gain(30)
	Jeu.stat("projets")
	return true


static func island_name() -> String:
	## Le nom choisi, ou « L'île de Mika ».
	var n: String = Jeu.monde.get("nom", "")
	return n if n != "" else "L'île " + Style.de(String(Jeu.monde.get("maire", Jeu.state.name)))


func menu(who: String) -> Array:
	if who != "aubin" or not main.batiments.opened("mairie"):
		return []
	var out := [{"t": "Les affaires de l'île", "vers": "action:mairie"}]
	if _may_tidy() and Village.astray():
		out.append({"t": "Peux-tu ranger le village ?", "vers": "action:ranger"})
	if main.inside and main.room.lieu == "mairie" and Jeu.own():
		out.push_front({"t": "Je voudrais agrandir ma maison", "vers": "action:agrandir"})
		if not Residents.homeless().is_empty():
			out.push_front({"t": "Je voudrais bâtir une maison", "vers": "action:batir"})
		var l := to_build()
		if l.size() == 1:
			out.push_front({"t": "Je voudrais bâtir %s" % named(l[0]), "vers": "action:ouvrage:" + l[0]})
		elif l.size() > 1:
			out.push_front({"t": "Je voudrais bâtir quelque chose", "vers": "action:ouvrages"})
	return out


static func to_build() -> Array:
	## Les grands ouvrages que l'on peut demander maintenant, celui du guide d'abord.
	var l := Guide.PROJETS.filter(func(b: String) -> bool: return Jeu.open(b) and not Quetes.built(b))
	var now := Guide.next()
	if now in l:
		l.erase(now)
		l.push_front(now)
	return l


static func named(b: String) -> String:
	## « la piscine », « l'écurie », « mon garage », « mon restaurant ».
	var n := Style.low(String(Db.batiments[b].nom))
	if b in ["remise", "restaurant"]:
		return "mon " + n.trim_prefix("mon ")
	var a: String = Db.batiments[b].article
	return a + n if a.ends_with("'") else "%s %s" % [a, n]


func _works_talk() -> Dictionary:
	## Trois propositions à la fois ; le reste est dans le registre des projets.
	var c := []
	var l := to_build()
	for b: String in l.slice(0, 3):
		c.append({"t": Saison.cap(named(b)), "vers": "action:ouvrage:" + b})
	if l.size() > 3:
		c.append({"t": "Montre-moi tous les plans", "vers": "action:ouvrage:"})
	c.append({"t": "Plus tard"})
	return {"id": "ouvrages", "priorite": 0, "si": {}, "une_fois": false, "papote": false, "noeuds": {"debut": {"dit": "Bâtir ! Mon mot préféré, après « goûter ». J'ai les plans. Qu'est-ce qu'on construit ?", "expr": "rieur", "anim": "happy", "choix": c}}}


func dialogue(n: String) -> bool:
	if n == "batir":
		main.dlg._open(_homes_talk())
		return true
	if n == "ouvrages":
		main.dlg._open(_works_talk())
		return true
	if n.begins_with("ouvrage:"):
		var b := n.trim_prefix("ouvrage:")
		var g := _panel()
		g.show_works(b if b != "" else String(to_build()[0]))
		main.dialogue_panel(g, "Choisis un endroit bien plat. Et pense à la largeur de la porte." if b == Garage.LIEU else "Prends ton temps pour choisir l'endroit. Un ouvrage, ça se regarde longtemps.")
		return true
	if n.begins_with("batir:"):
		main.residents._place_house.call_deferred(n.trim_prefix("batir:"))
		return true
	if n == "ranger":
		main.dlg._open({"id": "ranger", "priorite": 0, "si": {}, "une_fois": false, "papote": false, "noeuds": {"debut": {"dit": "J'ai mon plan ! Les magasins reprennent leur place le long des rues. Ce que tu as posé, planté ou bâti ne bouge pas. J'y vais ?", "expr": "content", "anim": "nod", "choix": [{"t": "Oui, range tout", "vers": "action:ranger:oui"}, {"t": "Pas aujourd'hui"}]}}})
		return true
	if n == "ranger:oui":
		_tidy_soon.call_deferred()
		return true
	if n == "agrandir":
		main.dlg._open(_house_talk())
		return true
	if n == "agrandir:plans":
		var p := MaisonPanel.new()
		p.works.connect(_order_works)
		main.dialogue_panel(p, "Tout est noté dans le registre. Reviens quand tu veux, la porte est ouverte.")
		return true
	if n != "mairie":
		return false
	main.dialogue_panel(_panel(), "Je range tout ça dans le bon tiroir. Enfin, dans un tiroir.")
	return true


func _order_works(level: int) -> void:
	## La commande est payée. Si un ami a passé la même juste avant, tout est rendu.
	if await main.share.orders.ask("travaux", [level]):
		if Jeu.guest():
			Son.play("marteau", -3.0)
			main.hud.toast("Les travaux commencent !", Style.icon("marteau"))
		return
	var t: Dictionary = Plans.TRAVAUX[level]
	Jeu.refund(int(t.prix))
	for m: String in t.mat:
		Jeu.add_item(m, int(t.mat[m]), true) if not m.begins_with("@") else null
	main.hud.toast("Des travaux viennent déjà de commencer", Style.icon("marteau"))


func _tidy_soon() -> void:
	## Dès que la conversation est refermée.
	for k in 200:
		if main.mode == Main.Mode.JEU and not main._busy:
			break
		await get_tree().process_frame
	tidy("ranger")


func _homes_talk() -> Dictionary:
	## Une maison par villageois invité : Aubin a les plans, le joueur choisit l'endroit.
	var c := []
	for w: String in Residents.homeless().slice(0, 3):
		c.append({"t": "La maison %s" % Style.de(Db.habitants[w].nom), "vers": "action:batir:" + w})
	c.append({"t": "Plus tard"})
	return {"id": "batir", "priorite": 0, "si": {}, "une_fois": false, "papote": false, "noeuds": {"debut": {"dit": "Une nouvelle maison ? J'ai déjà taillé mon crayon. Pour qui ?", "expr": "content", "anim": "nod", "choix": c}}}


func _house_talk() -> Dictionary:
	## La demande se fait à son bureau : il répond selon l'état de la maison, puis sort les plans.
	var d := {"dit": "Agrandir ta maison ? Bonne idée. Les plans sont dans ce tiroir. Non, dans l'autre. Voilà.", "expr": "content", "anim": "nod", "choix": [{"t": "Voir les plans", "vers": "action:agrandir:plans"}, {"t": "Une autre fois"}]}
	if Jeu.monde.maison.has("travaux"):
		d = {"dit": "Les ouvriers sont déjà chez toi. Encore %s, et ce sera prêt." % Ouvrages.text(Ouvrages.left(Jeu.monde.maison.travaux)), "expr": "content", "choix": [{"t": "Voir les plans", "vers": "action:agrandir:plans"}, {"t": "Merci, Aubin !"}]}
	elif int(Jeu.monde.maison.niveau) >= Plans.TRAVAUX.size() - 1:
		d = {"dit": "Ta maison a déjà toutes ses pièces, de la cave au grenier. Il ne reste plus qu'à y rêver.", "expr": "rieur"}
	return {"id": "agrandir", "priorite": 0, "si": {}, "une_fois": false, "papote": false, "noeuds": {"debut": d}}


func extras(i: Interactable) -> Array:
	## Assis dehors, la nuit, on peut lever les yeux.
	if i == _sky or main.inside:
		return []
	return [["ciel", "Regarder le ciel", "eclat"]] if _sky.enabled or main.player.sitting and Clock.is_between(20.8, 4.8) and Saison.weather() == "soleil" else []


func second(_i: Interactable, k: String) -> bool:
	if k != "ciel":
		return false
	_look_up()
	return true


func _look_up() -> void:
	## La caméra passe derrière l'épaule et se lève ; un toucher suffit pour revenir.
	var p := main.player.global_position
	var f := main.player.dir if main.player.sitting else Vector2(p.x, p.z).normalized()
	if f == Vector2.ZERO:
		f = Vector2(0, 1)
	# dos à un mur ou le nez sur une maison : debout, on se tourne vers le ciel libre ; la caméra se rapproche s'il le faut
	var shift := Vector3.ZERO
	var least := 1e9
	for turn: float in [0.0] if main.player.sitting else [0.0, 0.5, -0.5, 1.0, -1.0, 1.8, -1.8, PI]:
		var g := f.rotated(turn)
		var free := main.cam.clear_way(p + Vector3(0, 1.3, 0), Vector3(g.x, 0, g.y), 18.0)
		for b: float in [2.3, 1.7, 1.1]:
			for s: float in [0.7, -0.7]:
				var to := Vector3(-g.x * b - g.y * s, 0.62, -g.y * b + g.x * s)
				var n := main.cam.sight(p + to, p + to * 0.4 + Vector3(0, 0.5, 0)) * 10.0 - free - b * 3.0 + (0.0 if s > 0.0 else 0.5)
				if n < least:
					least = n
					shift = to
					_gaze = g
	f = _gaze
	if not main.player.sitting:
		main.player.face_toward(p + Vector3(f.x, 0, f.y))
		main.player.avatar.play_loop("lookout")
	main.player.avatar.set_expression("reveur", 8.0)
	main.cam.set_shot(p + shift, p + Vector3(f.x * 14.0, 6.4, f.y * 14.0), 62.0)
	main.cam.stage([p], [main.player])
	var lines: Array = CIEL["fete" if _firing() else "nuit"]
	main._narrate([lines[randi() % lines.size()]], func(_k: int) -> void:
		_gaze = Vector2.ZERO
		if not main.player.sitting:
			main.player.avatar.play_loop("idle"))


func act(i: Interactable) -> bool:
	if i.kind == "ciel":
		_look_up()
		return true
	if i.kind != "mairie":
		return false
	Son.play("ui_ouvrir", -5.0)
	main._open_panel(_panel())
	return true


func _panel() -> MairiePanel:
	var p := MairiePanel.new()
	p.share = main.share
	p.lit.connect(func() -> void:
		if await main.share.orders.ask("artifice"):
			Jeu.state.calendrier["artifice"] = Clock.today()
		else:
			Jeu.refund(ARTIFICE))
	p.works.connect(_at_sea)
	return p


func _at_sea(b: String) -> void:
	## On sort de la mairie, et l'on choisit la place : l'ouvrage est déjà en main.
	if main.inside:
		main._go_out()
	for k in 80:
		if main.mode == Main.Mode.JEU and not main._busy and not main.inside:
			break
		await main.get_tree().create_timer(0.1).timeout
	if not main.inside and main.chantier.open("batiment"):
		main.chantier.start_building(b)
		main.chantier.ui.say("Glisse le long de la côte : il se range tout seul contre le rivage. Puis valide" if b in ChantierUI.EN_MER else "Glisse, tourne, puis valide. La flèche montre l'entrée", 7.0)


# --- feu d'artifice ------------------------------------------------------------------------------------------------

func _firing() -> bool:
	if NouvelAn.sky:
		return not main.inside               # la nuit du 31 décembre, pour tout le monde
	if Jeu.in_town():
		return not main.inside and Clock.is_between(22.0, 23.0) and not Saison.raining()      # chaque soir, au cœur de la fête
	if Themes.really() == "juillet" and int(Clock.date(Clock.civil()).day) >= 13 and not Jeu.dream():
		return not main.inside and Clock.is_between(22.0, 23.0)      # le 13 et le 14 juillet, sur toutes les îles
	return not main.inside and (not Jeu.guest() or Jeu.visite.has("chez")) and int(Jeu.state.calendrier.get("artifice", -1)) == Clock.today() and Clock.is_between(21.0, 23.0)


func tick(_delta: float) -> void:
	var on := _firing()
	if on:
		_sky.pos = main.player.global_position + Vector3(main.player.dir.x, 0, main.player.dir.y) * 0.7
		if _told != Clock.today() and not NouvelAn.sky:
			_told = Clock.today()
			main.hud.toast("Le feu d'artifice commence : lève les yeux !", Style.icon("eclat"))
	if on != _sky.enabled:
		_sky.enabled = on
		main.refresh_action()
	_ask -= _delta
	if _ask <= 0.0:
		_ask = 2.0
		if int(Jeu.state.world.get("plan", Village.PLAN)) < Village.PLAN and Jeu.flag("rencontre_aubin") and _may_tidy() and main.mode == Main.Mode.JEU and not main._busy and not main.inside and not main.player.swimming and not main.news.busy():
			_offer_streets()


# --- les rues du village -------------------------------------------------------------------------------------------------------

var _ask := 5.0


func _may_tidy() -> bool:
	## Chez soi, et sans ami sur l'île : tout le village va bouger d'un coup.
	return not Jeu.away() and not Jeu.creative() and (main.share.role == "" or main.share.role == "hote" and main.share.friends.is_empty())


func _offer_streets() -> void:
	## Une partie commencée avant les rues : le joueur choisit. Rien de ce qu'il a fait ne bouge, dans les deux cas.
	var q := Question.new("De vraies rues pour ton village", "Aubin a dessiné un plan : des rues pavées, une place, et les magasins bien alignés le long. Tes meubles, tes plantations, ta maison et celles des villageois restent où ils sont.", "Ranger le village", "Garder ma disposition")
	q.answered.connect(func(ok: bool) -> void:
		tidy.call_deferred("ranger" if ok else "relier"))
	main._open_panel(q)


func tidy(what: String) -> void:
	## Refait l'île derrière un voile : « ranger » déplace les magasins, « relier » ne fait que tracer les allées.
	if not _may_tidy() or main._busy:
		return
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	if main.player.sitting:
		main._stand_up()
	Clock.running = false
	main.hud.set_visible_hud(false)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.6)
	if main.inside:
		main._leave_room_now()
	Jeu.state.world["a_faire"] = what
	main.tidied = 0
	await main.load_island()
	var at := main.batiments.threshold("maison")
	if main.walk.blocked(at, 0.2):
		at = Vector2(main.walk.nearest_free(at))
	main.player.teleport(at, Vector2(0, 1))
	main.cam.clear_shot(true)
	main.cam.yaw = 0.0
	main.cam.dist = CameraRig.WALK
	main.cam.snap()
	main.folk.place_all()
	main.chantier._undo.clear()          # on n'annule pas un geste d'avant le grand rangement
	main._refresh_goal()
	Son.play("marteau", -4.0)
	main.save()
	await main.voile.open(0.9)
	main._busy = false
	main._start_controls()
	main.refresh_action()
	if what == "ranger" and main.tidied >= 0:
		main.news.push("Le village a ses rues", Style.icon("chemin"), [[Style.icon("boutique"), "Chaque porte est reliée à la place"], [Style.icon("sac"), "Ce qui poussait sur les rues est dans ta réserve"]], Style.MENTHE, 6.0)
	elif what == "ranger":
		main.hud.toast("Ton île est trop bien remplie pour déplacer les magasins : chacun a reçu son chemin", Style.icon("chemin"))
	else:
		main.hud.toast("Chaque porte a son chemin", Style.icon("chemin"))


func _process(delta: float) -> void:
	if main == null or main.mode not in [Main.Mode.JEU, Main.Mode.DIALOGUE] or not _firing():
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = (randf_range(0.45, 1.5) if _gaze != Vector2.ZERO else randf_range(1.4, 3.2)) * (0.6 if NouvelAn.sky else 1.0)
	var p := main.player.global_position
	if Jeu.in_town() and _gaze == Vector2.ZERO:
		_next *= 0.55                        # c'est la fête : les bouquets se suivent
		# derrière la tour du Chapeau, assez loin et assez bas pour qu'on les voie sans lever la caméra
		_rocket(Vector3(randf_range(-36.0, 36.0), 2.0, randf_range(-90.0, -60.0)), randf_range(15.0, 27.0), 1.5)
		return
	var f := _gaze if _gaze != Vector2.ZERO else Vector2(p.x, p.z).normalized()
	var side := Vector2(-f.y, f.x)
	var at := Vector2(p.x, p.z) + f * randf_range(24.0, 36.0) + side * randf_range(-15.0, 15.0)
	_rocket(Vector3(at.x, 0.0, at.y), randf_range(12.0, 20.0))


func _rocket(from: Vector3, high: float, k := 1.0) -> void:
	## Une fusée monte, puis s'ouvre en fleur d'étoiles, k fois plus grande quand elle est loin.
	Son.play("fusee", -14.0, randf_range(0.85, 1.2))
	var col := Color(TEINTES[randi() % TEINTES.size()])
	var head := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.16
	s.height = 0.32
	s.radial_segments = 8
	s.rings = 4
	head.mesh = s
	head.material_override = _glow(Color("#fff3c9"))
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.world.add_child(head)
	head.position = from
	var tw := head.create_tween()
	tw.tween_property(head, "position:y", high, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		head.queue_free()
		Son.play("artifice", -6.0, randf_range(0.85, 1.15))
		_bloom(from + Vector3(0, high, 0), col, k))


func _bloom(at: Vector3, col: Color, k := 1.0) -> void:
	var b := CPUParticles3D.new()
	b.one_shot = true
	b.explosiveness = 0.98
	b.amount = 110
	b.lifetime = 2.1
	b.local_coords = true                # sinon la gerbe s'ouvre au centre de l'île
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	b.emission_sphere_radius = 0.3
	b.direction = Vector3.UP
	b.spread = 180.0
	b.initial_velocity_min = 7.4 * k
	b.initial_velocity_max = 10.4 * k
	b.damping_min = 2.2 * k
	b.damping_max = 3.0 * k
	b.gravity = Vector3(0, -1.5, 0)
	var q := QuadMesh.new()
	q.size = Vector2(1.15, 1.15) * k
	var m := _glow(Color.WHITE)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Style.icon("etoile")
	m.vertex_color_use_as_albedo = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	b.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(col.lightened(0.45), 1.0))
	g.set_color(1, Color(col, 0.0))
	g.add_point(0.6, Color(col, 0.95))
	b.color_ramp = g
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.world.add_child(b)
	b.position = at
	b.emitting = true
	b.finished.connect(b.queue_free)


static func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.disable_fog = true
	return m
