extends Node
## Photographie des situations du vrai jeu, avec l'interface, pour les regarder avant de publier.
## xvfb-run … godot --path . --fixed-fps 30 --resolution 1200x540 res://tools/dev/scenes.tscn -- scene=insectes|fete|dedans|ecrans|tour [dossier=/tmp/scenes] [neuf=1] [qualite=2] [date=2027-04-05]

var main: Main
var opt := {"scene": "insectes", "dossier": "/tmp/scenes", "qualite": "2"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	DirAccess.make_dir_recursive_absolute(opt.dossier)
	Settings.values.quality = int(opt.qualite)
	Settings.values.quality_auto = false
	Porte.web_off = true
	Themes.force = opt.get("fete", "aucun")
	Jeu.erase()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.mode != Main.Mode.TITRE or not main.voile.is_open():
		await get_tree().process_frame
	if opt.has("neuf"):
		Jeu.state = Jeu.new_state()
		Jeu.state.started = true
		Jeu.state.name = "Mika"
		for f in ["rencontre_aubin", "tutoriel"]:
			Jeu.set_flag(f)
		if opt.neuf == "vide":
			Jeu.state.world = Monde.creative(7)
	else:
		Vitrine.prepare()
	if opt.has("date"):                  # date=2027-04-05 : la montre du jeu, ce jour-là
		var n := Time.get_unix_time_from_datetime_string(String(opt.date) + "T12:00:00") / 86400
		Clock.shift += (n - Clock.today()) * 86400.0
		Clock.hour = float(opt.get("heure", "10.0"))
	Jeu.state.look = Avatar.default_look().merged({"skin": 4, "hair": 5, "hair_color": 3, "eye_color": 4}, true)
	if main.panel:
		main.panel.queue_free()
		main.panel = null
	main.mode = Main.Mode.CINEMATIQUE
	RenderingServer.render_loop_enabled = false
	await main._enter_play(true)
	await main._frames(3)
	main._start_controls()
	await main.voile.open(0.1)
	RenderingServer.render_loop_enabled = true
	Saison.force_meteo = opt.get("temps", "soleil")
	for s: String in String(opt.scene).split(","):
		await call(s)
	get_tree().quit()


func at(x: float, z: float, yaw := 0.0, pitch := 0.42, dist := 7.0) -> void:
	var p := Vector2(x, z)
	var q := Vector2(main.walk.nearest_free(p)) if main.walk.blocked(p, 0.25) else p
	main.player.teleport(q, Vector2(sin(yaw), cos(yaw)))
	main.cam.yaw = yaw
	main.cam.pitch = pitch
	main.cam.dist = dist
	main.cam.snap()


func hour(h: float, meteo := "soleil") -> void:
	Clock.hour = h
	Clock.running = false
	Saison.force_meteo = meteo
	main.meteo.load_world()
	main.day.apply(h)
	main.lights.night = main.day.night


func live(seconds: float) -> void:
	## Le temps passe sans rien dessiner : bien plus rapide sans carte graphique.
	RenderingServer.render_loop_enabled = false
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
	RenderingServer.render_loop_enabled = true


func take(n: String) -> void:
	for k in 4:
		main.news.clear()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_png("%s/%s.png" % [opt.dossier, n])
	print("image ", n, "  ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " appels, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, " k triangles")


func fete() -> void:
	## Le décor de la fête du jour, de jour et de nuit : fete=noel|halloween|paques
	var door := main.batiments.threshold("maison")
	var c := main.deco._center if main.deco._center != Vector2.INF else door + Vector2(-3.2, 3.9)
	print("# fete %s, grande decoration en %s, porte en %s, %d obstacles, %d enfants" % [main.deco.theme, c, door, main.deco._shapes.size(), main.deco._root.get_child_count() if main.deco._root else -1])
	var views := []
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		var q := c + d * 3.2
		var eye := c + d * 9.0
		if not main.walk.blocked(q, 0.3) and not main.batiments.covers(eye.x, eye.y, 0.6) and views.size() < 2:
			views.append(["centre%d" % views.size(), q, atan2(d.x, d.y), 0.26, 6.4])
	views.append(["maison", door + Vector2(0, 2.2), 0.0, 0.20, 5.5])
	views.append(["mairie", main.batiments.threshold("mairie") + main.batiments.facing_of("mairie") * 2.0, atan2(main.batiments.facing_of("mairie").x, main.batiments.facing_of("mairie").y), 0.24, 7.0])
	views.append(["cafe", main.batiments.threshold("cafe") + main.batiments.facing_of("cafe") * 3.0, atan2(main.batiments.facing_of("cafe").x, main.batiments.facing_of("cafe").y), 0.26, 8.0])
	for h: float in ([11.0, 21.5] if not opt.has("heure") else [float(opt.heure)]):
		hour(h)
		for v: Array in views:
			at(v[1].x, v[1].y, v[2], v[3], v[4])
			await live(1.2)
			await take("%s_%s" % ["jour" if h < 18.0 else "nuit", v[0]])


func insectes() -> void:
	## Une promenade à toute heure : que voit-on sur les troncs et par terre ?
	Jeu.state.outils = ["filet"]
	var bugs: Insectes = main.systems.filter(func(s: Systeme) -> bool: return s is Insectes)[0]
	var n := 0
	for v: Array in [[10.0, "soleil", 8.0, 14.0, 0.4], [15.0, "soleil", -10.0, 16.0, 2.0], [21.5, "soleil", 24.0, 12.0, 0.9], [11.0, "neige", 8.0, 14.0, 0.4]]:
		hour(v[0], v[1])
		bugs.clear()
		at(v[2], v[3], v[4])
		await live(4.0)
		n += 1
		var there := {}
		for b: Dictionary in bugs.live:
			there[b.id] = int(there.get(b.id, 0)) + 1
		print("INSECTES %s h %s %s : %d %s" % [v[0], v[1], Saison.of(), bugs.live.size(), there])
		await take("insectes_%d_a" % n)
		# le plus proche sur un tronc, puis le plus proche par terre
		for vie: String in ["tronc", "sol"]:
			var l: Array = bugs.live.filter(func(b: Dictionary) -> bool: return b.vie == vie)
			if l.is_empty():
				continue
			l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at2.distance_to(main.player.pos2()) < b.at2.distance_to(main.player.pos2()))
			var b: Dictionary = l[0]
			var from: Vector2 = b.home.stand + (b.home.stand - b.at2).normalized() * 1.2 if b.home.has("stand") else b.at2 + Vector2(0.4, 1.5)
			var d: Vector2 = from - b.at2
			at(from.x, from.y, atan2(d.x, d.y) + 0.75, 0.36, 5.2)
			main.player.face_toward(b.at)
			await live(0.6)
			await take("insectes_%d_%s" % [n, vie])


func plein() -> void:
	## Tout ce qui se collectionne est au musée.
	for kind in ["poisson", "insecte", "fossile"]:
		for id: String in Musee.members(kind):
			Jeu.state.musee[id] = 1


func dedans() -> void:
	## Chaque lieu, vu de l'entrée puis de chaque côté : lieux=musee,cafe,… (tous sans ce mot)
	plein()
	var l: Array = Array(String(opt.get("lieux", "")).split(",", false))
	if l.is_empty():
		l = ["musee", "boutique", "jardinerie", "port", "atelier", "cafe", "couture", "mairie", "salle_fetes", "loisirs", "bibliotheque", "gare", "maison:salon", "maison:chambre", "maison:cuisine", "maison:cave"]
	hour(float(opt.get("heure", "15.0")))
	for lieu: String in l:
		main._enter_room_now(lieu)
		var c := main.player.pos2()
		var room := Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
		var k := 0
		for v: Array in [[0.0, Vector2(0, 0.55)], [-0.45, Vector2(-0.45, 0.0)], [0.45, Vector2(0.45, 0.0)]] + ([[PI, Vector2(0, 0.2)], [1.6, Vector2(0, 0)]] if LieuSpecial.is_one(lieu) else []):
			var p: Vector2 = room + v[1] * Vector2(main.room.rx, main.room.rz)
			if main.player.walk.blocked(p, 0.25):
				p = c
			main.player.teleport(p, Vector2(0, -1))
			main.cam.yaw = v[0]
			main.cam.snap()
			await live(1.0)
			k += 1
			await take("%s_%d" % [lieu.replace(":", "_"), k])
		main._leave_room_now()


func ecrans() -> void:
	## Tous les panneaux du jeu, un par un : lesquels=sac,carnet,…
	plein()
	hour(float(opt.get("heure", "15.0")))
	at(-2.0, 10.0)
	var l := {
		"sac": func() -> void: main._open_bag(),
		"carte": func() -> void: main._open_map(),
		"carnet": func() -> void: main._open_book(),
		"quetes": func() -> void: main.open_quests(),
		"potager": func() -> void: main.open_garden(),
		"animaux": func() -> void: main.open_animals(),
		"dessins": func() -> void: main.open_drawings(),
		"histoires": func() -> void: main.open_page("histoires"),
		"objectifs": func() -> void: main.open_page("objectifs"),
		"succes": func() -> void: main.open_page("succes"),
		"collections": func() -> void: main.open_page("collections"),
		"recettes": func() -> void: main.open_page("recettes"),
		"calendrier": func() -> void: main.open_page("calendrier"),
		"evenements": func() -> void: main.board.open(),
		"habitants": func() -> void: main.open_page("habitants"),
		"profil": func() -> void: main.open_page("profil"),
		"reglages": func() -> void: main._open_settings(),
		"amis": func() -> void: Jeu.state.erase("vitrine"); main._open_friends(),
		"tenue": func() -> void: main._open_dressing(null),
		"coiffeur": func() -> void: main._open_dressing(null, true),
	}
	var only := Array(String(opt.get("lesquels", "")).split(",", false))
	for n: String in l:
		if not only.is_empty() and not n in only:
			continue
		if n in ["tenue", "coiffeur"]:
			main._enter_room_now("maison:chambre")
		l[n].call()
		await live(1.6 if n in ["tenue", "coiffeur"] else 1.0)
		await take(n)
		main.close_windows()
		if main.inside:
			main._close_creator()
			await live(1.0)
			main._leave_room_now()
		main._start_controls()
		await live(0.4)


func tour() -> void:
	## Un tour de l'île, vu comme en jouant : points=x,z,angle[,recul[,plongée]];…
	hour(float(opt.get("heure", "15.0")), opt.get("temps", "soleil"))
	if not opt.has("points"):
		# sans points : devant chaque bâtiment, puis de côté
		for id: String in Jeu.monde.batiments:
			var b: String = Jeu.monde.batiments[id].b
			if opt.has("bats") and not b in String(opt.bats).split(","):
				continue
			var f := main.batiments.facing_of(id)
			var p := main.batiments.threshold(id) + f * 2.6
			at(p.x, p.y, atan2(f.x, f.y) + float(opt.get("biais", "0.0")), 0.36, 9.0)
			await live(0.8)
			await take("bat_%s_%s" % [b, id])
		return
	var k := 0
	for s: String in String(opt.points).split(";", false):
		var v := Array(s.split(",")).map(func(t: String) -> float: return float(t))
		at(v[0], v[1], v[2], v[4] if v.size() > 4 else 0.42, v[3] if v.size() > 3 else 7.0)
		await live(0.8)
		k += 1
		await take("tour_%02d" % k)


func geste(tool: String, pts: Array, size := 1, tremble := 0.10) -> void:
	## Un geste du doigt sur l'île, avec le petit tremblement d'une vraie main.
	var c: Chantier = main.chantier
	c.tool = tool
	c.brush_size = size
	c._begin()
	c._stroke_box = Rect2()
	c._shaped = false
	var way := PackedVector2Array()
	for k in range(1, pts.size()):
		var a: Vector2 = pts[k - 1]
		var b: Vector2 = pts[k]
		var n := maxi(1, ceili(a.distance_to(b) / 0.35))
		for j in n:
			way.append(a.lerp(b, float(j) / n) + Vector2(randf_range(-tremble, tremble), randf_range(-tremble, tremble)))
	way.append(pts[-1])
	if tool == "rampe":
		c._ramp_from = pts[0]
		c._ramp_to = pts[-1]
	c._stroke_from = way[0]
	if tool in Chantier.SHAPES:
		for p in way:
			c._shape(p)
	c._stroke_from = way[-1]
	var t0 := Time.get_ticks_usec()
	c._end_stroke()
	if opt.scene == "chrono":
		print("#   fin du geste : %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))


func modele() -> void:
	## Ce que donne un joueur qui modèle : terrasses, escaliers de falaises, rivière sinueuse, bassins, cascades, rampe.
	seed(int(opt.get("graine", "3")))
	hour(float(opt.get("heure", "14.0")), opt.get("temps", "soleil"))
	var c: Chantier = main.chantier
	var o := Vector2(float(opt.get("x", "20")), float(opt.get("z", "16")))
	# une grande terrasse arrondie, puis une plus petite dessus
	geste("etage1", [o + Vector2(-6, -4), o + Vector2(5, -5), o + Vector2(6, -1), o + Vector2(-5, 0), o + Vector2(-6, -4)], 2)
	geste("etage1", [o + Vector2(-3, -3), o + Vector2(3, -2)], 2)
	geste("etage2", [o + Vector2(-4, -5), o + Vector2(2, -5.5), o + Vector2(3, -4.5)], 2)
	# un ruisseau qui traverse les deux étages et tombe deux fois
	geste("eau", [o + Vector2(0, -5.8), o + Vector2(0.6, -3.2)], 0)
	geste("eau", [o + Vector2(0.8, -2.6), o + Vector2(-0.6, -0.4), o + Vector2(0.2, 1.4)], 0)
	geste("eau", [o + Vector2(0.4, 3.2), o + Vector2(-1.5, 5.0), o + Vector2(-4.5, 5.6), o + Vector2(-7.0, 7.5)], 1)
	# un chemin en pente sur le côté
	geste("rampe", [o + Vector2(8.6, 3.4), o + Vector2(5.2, -0.6)], 1, 0.0)
	main.terrain.finish()
	await live(1.0)
	print("# cascades ", main.world.eaux.falls.map(func(f: Dictionary) -> String: return "%.1f m de haut, %.1f de large" % [f.haut.y - f.pied.y, f.large]))
	var k := 0
	if opt.has("nu"):
		main.nature.visible = false
		main.outside.visible = false
		main.hud.visible = false
	for v: Array in ([[0.0, 7.5, 0.0, 0.42, 8.5], [3.0, 5.5, 0.5, 0.40, 7.0], [-6.0, 4.0, -0.7, 0.40, 7.5], [0.2, 3.9, 0.1, 0.30, 5.0], [9.0, 3.0, 1.0, 0.42, 7.0], [-9.5, -3.0, -1.5, 0.42, 7.0]] if not opt.has("chute") else [[-1.8, 4.6, -0.35, 0.25, 4.6], [-3.4, 3.6, -0.9, 0.30, 5.5], [1.5, -2.0, 0.25, 0.30, 5.0], [0.4, 6.5, 0.1, 0.5, 9.0]]):
		at(o.x + v[0], o.y + v[1], v[2], v[3], v[4])
		await live(0.8)
		k += 1
		await take("modele_%d" % k)


func formes() -> void:
	## Toutes les formes que l'on peut modeler, côte à côte, vues d'en haut puis de près.
	seed(int(opt.get("graine", "3")))
	hour(float(opt.get("heure", "14.0")))
	main.nature.visible = false
	main.layer.visible = false
	var o := Vector2(float(opt.get("x", "-31")), float(opt.get("z", "4")))
	# un plateau en haricot, avec un étang et une île au milieu
	geste("etage1", [o + Vector2(-9, -2), o + Vector2(-5, -5), o + Vector2(0, -4), o + Vector2(2, 0), o + Vector2(-1, 3)], 2)
	geste("eau", [o + Vector2(-5, -4), o + Vector2(-3, -4.2)], 1)
	# un anneau étroit, une corniche fine, un pic
	geste("etage1", [o + Vector2(7, -4), o + Vector2(10, -6), o + Vector2(13, -4), o + Vector2(12, -1), o + Vector2(8.5, -0.6), o + Vector2(7, -4)], 0)
	geste("etage2", [o + Vector2(-8, -3), o + Vector2(-6, -5.2)], 0)
	geste("etage1", [o + Vector2(6, 6), o + Vector2(12, 4)], 0)
	geste("etage2", [o + Vector2(-0.5, 0), o + Vector2(0, 2)], 1)
	geste("etage3", [o + Vector2(-0.3, 0.6), o + Vector2(-0.2, 1.2)], 0)
	# une rampe droite, une rampe de biais, puis une rivière qui longe le tout
	geste("rampe", [o + Vector2(-9.5, 5.0), o + Vector2(-9.0, -0.6)], 1, 0.0)
	geste("rampe", [o + Vector2(7.0, 1.2), o + Vector2(3.0, -2.2)], 0, 0.0)
	geste("eau", [o + Vector2(-13, 9), o + Vector2(-6, 7.5), o + Vector2(0, 8.5), o + Vector2(5, 9.5), o + Vector2(12, 8.5)], 0)
	geste("eau", [o + Vector2(-4, -4), o + Vector2(-4.5, 1.0), o + Vector2(-4.2, 4.0), o + Vector2(-3, 7.5)], 0)
	main.terrain.finish()
	await live(1.0)
	print("# cascades ", main.world.eaux.falls.map(func(f: Dictionary) -> String: return "%.1f m de haut, %.1f de large" % [f.haut.y - f.pied.y, f.large]))
	var k := 0
	for v: Array in [[0.0, 6.0, 0.0, 0.95, 22.0], [-4.5, 10.0, 0.0, 0.40, 9.0], [-9.0, 9.0, 0.0, 0.42, 8.0], [8.0, 6.0, 0.4, 0.5, 11.0], [4.5, 2.5, 0.5, 0.42, 7.5], [-6.0, -8.0, 3.14, 0.45, 9.0]]:
		main.player.visible = v[4] < 20.0
		at(o.x + v[0], o.y + v[1], v[2], v[3], v[4])
		await live(0.8)
		k += 1
		await take("formes_%d" % k)


func chrono() -> void:
	## Temps d'un coup de pinceau et d'une tuile, sur ce processeur.
	var o := Vector2(-31, 4)
	for tool: String in ["etage1", "eau", "etage2", "terre"]:
		var t0 := Time.get_ticks_usec()
		geste(tool, [o + Vector2(-9, -2), o + Vector2(-5, -5), o + Vector2(0, -4), o + Vector2(2, 0), o + Vector2(-1, 3)], 2)
		var t2 := Time.get_ticks_usec()
		main.terrain.finish()
		print("# geste %s : %.0f ms, puis dessin sur l'autre coeur %.0f ms" % [tool, (t2 - t0) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0])
	var t1 := Time.get_ticks_usec()
	for k in 20:
		Relief.tile(main.world.data, main.terrain._ao, Vector2i(96, 160), 32)
	print("# une tuile : %.1f ms" % ((Time.get_ticks_usec() - t1) / 20000.0))
	t1 = Time.get_ticks_usec()
	EauDouce.find_falls(main.world.data)
	print("# cascades : %.1f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))

	var te := main.terrain
	var clock := func(n: String, f: Callable, times: int) -> void:
		var t3 := Time.get_ticks_usec()
		for k in times:
			f.call()
		print("#   %s : %.2f ms" % [n, (Time.get_ticks_usec() - t3) / 1000.0 / times])
	var p := o + Vector2(3, 9)
	var c := te.node_at(p)
	clock.call("_along", func() -> void: te._along(p, p + Vector2(0.4, 0), 4.2), 10)
	clock.call("blocked", func() -> void: main.chantier._fixed_ground(p), 100)
	clock.call("reground 18x18", func() -> void:
		for i in 18:
			for j in 18:
				te._reground(c + Vector2i(i, j)), 10)
	clock.call("repaint 21x21", func() -> void: te._repaint(Rect2i(c, Vector2i(21, 21))), 10)
	clock.call("refresh_ground", func() -> void: te._refresh_ground(c, c + Vector2i(16, 16)), 10)
	clock.call("bank", func() -> void: Relief.bank(main.world.data.water, 321, c.y * 321 + c.x), 200)
	clock.call("frozen", func() -> void: main.world.data.frozen(), 10)
	clock.call("dig", func() -> void:
		p += Vector2(0.35, 0)
		te.dig(p, p + Vector2(0.35, 0), 2.8, main.chantier._fixed_ground), 12)
	clock.call("cliff", func() -> void:
		p += Vector2(0.35, 0)
		te.cliff(p, p + Vector2(0.35, 0), 1, 2.8, main.chantier._fixed_ground), 12)
	clock.call("cliff sans change", func() -> void: te.cliff(p, p + Vector2(0.35, 0), 1, 2.8, main.chantier._fixed_ground), 12)
	var area := Rect2(o + Vector2(-9, -5), Vector2(11, 8)).grow(5.0)
	c = te.node_at(p)
	clock.call("tidy", func() -> void:
		main.chantier._begin()
		main.chantier._tidy(area), 3)
	clock.call("follow", func() -> void: main.chantier._follow_ground(area), 3)
	clock.call("settle", func() -> void: main.chantier._settle(Rect2(o + Vector2(-9, -5), Vector2(11, 8)), 5.0), 3)
	clock.call("blocked_place", func() -> void: main.chantier.blocked_place(), 3)
	clock.call("user_flow", func() -> void: te._user_flow(), 3)


func amis() -> void:
	## Les écrans du multijoueur, l'un après l'autre, puis l'île ouverte avec deux amis (inventés pour la photo).
	hour(15.0)
	at(-2.0, 10.0)
	for page: String in (["accueil", "creer", "rejoindre", "code", "appel"] if not opt.has("ile") else []):
		var p := AmisPanel.new(main.share)
		main._open_panel(p)
		await live(0.4)
		p.go(page)
		await live(0.6)
		await take("amis_%s" % page)
		p.close()
		await live(0.5)
	main.host_from_game("_commune")
	for k in 200:
		await live(0.5)
		if main.share.role != "" and main.mode in [Main.Mode.JEU, Main.Mode.MENU]:
			break
	await live(2.0)
	main.close_windows()
	main._start_controls()
	print("# mode ", main.mode, " role ", main.share.role, " salon ", Salon.on(), " code ", Salon.card().get("code", "?") != "?")
	for pair: Array in [[7, "Milo", 3], [9, "Zélie", 2]]:
		main.share.friends[pair[0]] = {"nom": pair[1], "etat": "joue", "droit": pair[2], "moi": "x%d" % pair[0], "look": Avatar.default_look()}
	for page: String in ["hote", "mes", "jeux"]:
		var p := AmisPanel.new(main.share)
		main._open_panel(p)
		await live(0.4)
		p.go(page)
		await live(0.8)
		await take("ile_%s" % page)
		p.close()
		await live(0.5)


func patins() -> void:
	## La course de rollers : la grille, le départ, trois moments de course, l'arrivée, le podium, le classement, la boutique.
	plein()
	hour(float(opt.get("heure", "15.0")))
	Jeu.state.rollers.vu = true
	main._enter_room_now("piste")
	main._start_controls()
	await live(0.5)
	await take("place")
	main.skates.start()
	while main.skates.ui == null or not main.voile.is_open():
		await live(0.1)
	await take("grille")
	while main.skates.step != "course":
		await live(0.1)
	await live(0.5)
	await take("partez")
	var r: GrandPrix = main.skates.race
	r.help = true
	for k in 6:
		await live(2.6)
		if k == 1:
			r.me.energy = 1.0
			main.skates.ui._on_hit("elan")
		await take("course_%d" % k)
	r.me.s = r._long * 3.0 - 9.0
	r.me.lap = 2
	for o in r.racers:
		if not o.moi:
			o.s = r.me.s - 3.0 - 2.5 * o.k
			o.lap = 2
	await live(1.6)
	await take("arrivee")
	await live(1.6)
	await take("arrivee2")
	while main.skates.step != "podium" or not main.voile.is_open():
		await live(0.1)
	await live(0.8)
	await take("podium")
	while main.panel == null:
		await live(0.1)
	await live(0.6)
	await take("classement")
	main.panel.close()
	while main.mode != Main.Mode.JEU:
		await live(0.1)
	main.skates._talk()
	await live(2.0)
	await take("pirouette")
	main.box.close()
	main.box.advanced.emit(3)
	await live(1.0)
	main.skates.mine().pts = 640
	main.skates.open_shop()
	await live(0.8)
	await take("boutique")


func minuit() -> void:
	## La lumière de minuit : le puits de lumière, l'enlèvement, la cage, les vagues, le Roi, l'échange, le retour.
	plein()
	hour(0.4)
	var m: Minuit = main.midnight
	Jeu.state.minuit.jour = -1
	m._look = 0.0
	for k in 40:
		if m.shining():
			break
		await live(0.2)
	print("# lumiere en ", m.spot)
	var only: String = opt.get("vue", "tout")
	if only in ["tout", "dehors"]:
		at(m.spot.x + 1.0, m.spot.y + 9.0, 0.0, 0.16, 9.0)
		await live(1.0)
		await take("lumiere")
		var far := m.spot
		for k in 24:
			var q := m.spot + Vector2.from_angle(PI * 0.5 + k * TAU / 24.0) * 19.0
			if not main.walk.blocked(q, 0.4) and main.data.zone(q.x, q.y) in [IslandData.Zone.HERBE, IslandData.Zone.CHEMIN]:
				far = q
				break
		at(far.x, far.y, atan2((far - m.spot).x, (far - m.spot).y), 0.12, 9.0)
		await live(0.6)
		await take("lumiere_loin")
		main._open_map(m.mark())
		await live(0.8)
		await take("carte")
		main.panel.close()
		await live(0.6)
		at(m.spot.x, m.spot.y + 1.0, 0.0, 0.3, 6.5)
		m.lift_off()
		await live(0.9)
		await take("aspire_1")
		await live(0.8)
		await take("aspire_2")
	else:
		main._enter_room_now("cage")
		m._arrive()
	while not main.inside or not main.voile.is_open():
		await live(0.1)
	await live(0.5)
	await take("arrivee")
	while not main.box.is_open():
		await live(0.1)
	await live(0.8)
	await take("zouf")
	while m.game == null:
		main.box.advanced.emit(0)
		await live(0.1)
	await live(0.4)
	await take("trois")
	var g := m.game
	while not g.running:
		await live(0.1)
	main.drive = func() -> Vector2: return _dodge(g)
	Settings.values.easy = true
	if opt.has("de"):
		g.time = float(opt.de)
	for t: float in Array(String(opt.get("a", "1.6,6,20,36,54,72,110,138,145,170")).split_floats(",")):
		while g.time < t and g.running:
			if g.charge >= 1.0 and g._alive() > 4:
				g.nova()
				await live(0.12)
				await take("nova_%d" % int(g.time))
			await live(0.1)
		await take("jeu_%03d" % int(t))
	while g.running:
		await live(0.1)
	Settings.values.easy = false
	print("# points ", g.points, " ombres ", g.kills, " serie ", g.best, " coeurs ", g.hearts)
	await live(0.7)
	await take("termine")
	while main.mode != Main.Mode.JEU:
		await live(0.1)
	await live(1.2)
	await take("apres")
	m._trade()
	await live(1.6)
	await take("echange")
	while main.box.is_open():
		main.box.advanced.emit(0)
		await live(0.2)
	await live(1.0)
	await take("rayon")
	while main.inside or not main.voile.is_open():
		await live(0.1)
	await live(0.6)
	await take("retour")


func _dodge(g: Nuee) -> Vector2:
	## Un joueur moyen : il recule devant ce qui est proche, et tourne autour du centre.
	var p := g.me()
	var v := Vector2.ZERO
	for f in g.foes:
		if not f.dead:
			var d: Vector2 = p - f.p
			if d.length() < 3.0:
				v += d.normalized() * (3.0 - d.length())
	v += p.orthogonal().normalized() * 0.35 - p * 0.10
	return v.limit_length(1.0)


func affiche() -> void:
	## Le panneau des événements et le portail, posés d'office ; la page du panneau ; la carte et le carnet.
	plein()
	hour(float(opt.get("heure", "10.0")))
	for item: String in ["panneau_fetes", "portail_rollers"]:
		var p := Affiche.spot_of(item)
		print("# ", item, " ", p, " mairie ", main.batiments.threshold("mairie"), " loisirs ", main.batiments.threshold("loisirs"))
		if p == Vector2.INF:
			continue
		at(p.x + 0.6, p.y + 2.2, 0.0, 0.26, 7.0)
		await live(1.2)
		await take(item)
		at(p.x + 0.6, p.y + 6.0, 0.0, 0.42, 13.0)
		await live(0.6)
		await take(item + "_loin")
	var p := Affiche.spot_of("panneau_fetes")
	at(p.x + 0.4, p.y + 1.6, 0.0, 0.3, 6.0)
	await live(0.6)
	main.board.open()
	await live(0.9)
	await take("page")
	for id: String in ["minuit", "rollers", "visiteur", "ville", "vraie:noel"]:
		(main.panel as AffichePanel).choose(id)
		await live(0.5)
		await take("page_" + id.replace(":", "_"))
	main.panel.close()
	await live(0.6)
	main._open_map(["Piste de rollers", Affiche.spot_of("portail_rollers"), "roller"])
	await live(0.8)
	await take("carte")
	main.panel.close()
	await live(0.6)
	main._open_book()
	await live(0.8)
	await take("carnet")
	main.panel.close()
	await live(0.5)
	hour(0.2)
	Jeu.state.minuit.jour = -1
	main.midnight._look = 0.0
	await live(1.2)
	main.board.open()
	await live(0.9)
	await take("page_nuit")


func ventre() -> void:
	## Les deux barres, pleines puis basses, et la page « À table ! ».
	hour(11.0)
	at(-3.0, 4.0, 0.2, 0.36, 6.5)
	await live(1.0)
	await take("barres")
	Jeu.state.ventre.faim = 18.0
	Jeu.state.ventre.soif = 8.0
	for x: Array in [["pomme", 3], ["pain", 1], ["soupe", 1], ["jus_orange", 2]]:
		if Db.items.has(x[0]):
			Jeu.add_item(x[0], x[1], true)
	await live(2.5)
	await take("barres_basses")
	main.hud.gauges.pressed.emit()
	await live(1.0)
	await take("a_table")
