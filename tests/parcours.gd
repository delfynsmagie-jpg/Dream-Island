extends Node
## Parcours automatique : joue réellement au jeu avec de faux doigts (événements tactiles),
## vérifie chaque étape et prend des captures. Sert sur PC comme sur l'émulateur Android.
## godot --path . res://tests/parcours.tscn -- dossier=/tmp/parcours [etapes=titre,creation,…]

const Ancien := preload("res://tests/ancien.gd")
const ALL := ["titre", "version", "creation", "rencontre", "marche", "camera", "ramassage", "debut", "coquillages", "pomme", "pierre", "couronne", "cadeau", "maison", "dressing", "sommeil", "gestes", "quetes", "banc", "etabli", "construction", "decoration", "travaux", "panneaux", "nuit", "reprise",
	"rues", "direct", "voisins", "sonnette", "marchands", "enseignes", "villageois", "vehicules", "potager", "nage", "peche", "quai", "filet", "fouille", "arbres", "dorures", "nouveautes", "nouveaux_meubles", "corps", "mission", "courrier", "demandes", "compagnon", "motifs", "grotte", "ferme", "vitrine", "animaux", "bavards", "meubles", "adaptation", "foule", "interieurs", "fond", "pieces", "saisons", "vie", "village",
	"boutique", "musee", "carnet", "mairie", "biblio", "jeux", "fetes", "tresor", "course", "photo", "voyage", "secret", "titre_retour", "createur", "reglages", "langues",
	"ports", "traversee", "ville", "plaisirs", "recre", "groupe", "metiers", "fete_ville", "invitation", "quetes_niveau",
	"ventre", "panneau", "patins", "minuit", "mer", "sifflet", "cargo", "aeroport", "remise", "balade", "palmares", "nouvel_an", "parcours", "arene", "manoir", "galerie", "abysses", "temple", "volcan", "forge", "froid", "glacier", "ermites", "gene", "remonter", "ranger", "aquarium", "histoires", "tout_bouge"]

## ce que joue chaque émulateur : ils travaillent en même temps
const GROUPS := {
	"histoire": ["titre", "version", "creation", "rencontre", "marche", "camera", "ramassage", "debut", "maison", "dressing", "sommeil", "gestes", "quetes", "etabli", "travaux", "construction", "gene", "ranger", "decoration", "panneaux", "reprise"],
	"voisins": ["rues", "direct", "corps", "voisins", "sonnette", "enseignes", "villageois", "vehicules", "potager", "nage", "peche", "quai", "filet", "fouille", "arbres", "mission", "courrier", "demandes", "reglages"],
	"bouge": ["direct", "tout_bouge", "ports_partout", "modeler_hasard", "modeler_dessins"],
	"village": ["vitrine", "vitrine_nord", "bavards", "meubles", "adaptation", "foule", "saisons", "interieurs", "fond", "boutique", "musee", "aquarium", "carnet", "mairie", "biblio"],
	"ville": ["direct", "ports", "traversee", "ville", "plaisirs", "recre", "groupe", "metiers", "fete_ville", "invitation", "quetes_niveau"],
	"animaux": ["direct", "remise", "balade", "palmares", "compagnon", "ferme", "animaux"],
	"grotte": ["direct", "motifs", "grotte", "nouvel_an"],
	"aventures": ["direct", "ventre", "panneau", "patins", "minuit", "marchands", "dorures"],
	"defis": ["direct", "galerie", "parcours", "arene", "manoir"],
	"mer": ["direct", "mer", "sifflet", "bulles"],
	"abysses": ["direct", "abysses", "remonter", "temple"],
	"large": ["direct", "cargo", "aeroport", "enigmes"],
	"plaines": ["direct", "plaines", "expo", "vraies_fetes"],
	"prairie": ["direct", "prairie", "vue_partout"],
	"camera": ["direct", "camera_fixe", "bords"],
	"jeux3": ["direct", "chaises", "danse", "bowling", "neige_ville", "patinoire"],
	"jeux4": ["direct", "minigolf", "voleur", "mode", "glisse"],
	"jeux5": ["direct", "cuisine_folle", "mystere", "cafe_jeux", "studio_photo"],
	"jeux6": ["direct", "hauts_forme", "grand_chantier", "grand_panneau", "croix"],
	"volcan": ["direct", "cartes", "volcan", "lave", "forge"],
	"poche": ["direct", "telephone", "papier", "sentier", "duos", "fards"],
	"animaux2": ["direct", "ecurie", "reserve", "dragon"],
	"maison2": ["direct", "cabane", "arcade", "boutons", "skatepark", "piscine", "ballon"],
	"stade": ["direct", "stade", "colosse", "ballon_or"],
	"concours": ["direct", "concours", "histoires"],
	"jeux": ["direct", "soleil", "quiz", "bouchons"],
	"jeux2": ["direct", "labyrinthe", "parade", "marche_joueurs"],
	"fosse": ["direct", "fosse"],
	"restaurant": ["direct", "restaurant", "duos"],
	"froid": ["direct", "froid", "glacier", "ermites"],
	"ciel": ["direct", "ciel", "vide", "soleils", "baleineau", "graine", "belle_nuit"],
	"loisirs": ["vitrine", "langues", "nouveautes", "nouveaux_meubles", "jeux", "fetes", "course", "photo", "voyage", "secret", "titre_retour", "createur"],
}

## des lundis : aucune fête, aucun rendez-vous. Un essai ne dépend pas de la date où on le lance
const AVRIL := 20913                 ## lundi 5 avril 2027
const LUNDIS := {"printemps": AVRIL, "ete": 21004, "automne": 21095, "hiver": 21193}

var main: Main
var out := "user://captures"
var ranking := ""                    ## « http://… » : le serveur d'essai du classement (serveur/essai/classement.mjs --garder)
var apart := false
var fair := ""                       ## « http://… » : celui du Concours des Îles (serveur/essai/expo.mjs --garder)
var yard := ""                       ## et celui du grand chantier (serveur/essai/chantier.mjs --garder)
var steps: Array = ALL
var quality := 1
var ok := 0
var ko := 0
var report := []
var _n := 0
var _t0 := 0


func _ready() -> void:
	Porte.web_off = true                 # un essai ne va jamais frapper au vrai serveur
	NeufPanel.muted = true               # ni lire « Quoi de neuf ? » à chaque passage par le titre
	Visiteurs.film = false
	Themes.force = "aucun"               # ni dépendre de la date du jour
	on_day(AVRIL, 10.0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dossier="):
			out = a.trim_prefix("dossier=")
		elif a.begins_with("qualite="):
			quality = int(a.trim_prefix("qualite="))
		elif a.begins_with("classement="):
			ranking = a.trim_prefix("classement=")
		elif a.begins_with("expo="):
			fair = a.trim_prefix("expo=")
		elif a.begins_with("chantier="):
			yard = a.trim_prefix("chantier=")
		elif a == "seul=1":
			apart = true                 # un autre essai tourne sur la même machine : on ne le rejoint pas en ville
		elif a.begins_with("etapes="):
			steps = Array(a.trim_prefix("etapes=").split(","))
		elif a.begins_with("langue="):
			# dans une autre langue ; « xx » met entre crochets tout ce qui est retrouvé. Le reste est noté dans manque.json
			Langue.choose(a.trim_prefix("langue="))
			Langue.watch = true
		elif a == "palier=1":
			get_tree().change_scene_to_file.call_deferred("res://tests/palier.tscn")
			return
	if OS.has_feature("essai"):
		# version fabriquée pour l'émulateur : réglage léger, une partie des étapes à la fois (choisie dans un petit fichier)
		var want := FileAccess.get_file_as_string("user://groupe.txt").strip_edges() if FileAccess.file_exists("user://groupe.txt") else "histoire"
		if want.get_slice(" ", 0) in ["hote", "ami"]:
			get_tree().change_scene_to_file.call_deferred("res://tests/duo.tscn")
			return
		if want.get_slice(" ", 0) == "hasard":
			get_tree().change_scene_to_file.call_deferred("res://tests/singe.tscn")
			return
		steps = GROUPS.get(want.get_slice(" ", 0), GROUPS.histoire)
		if OS.has_feature("ios"):
			steps = ["titre", "version", "creation", "rencontre", "marche", "camera", "ramassage", "debut"]      # l'iPhone virtuel dessine sans carte graphique
		quality = 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	Relais.apart = 10000 + randi() % 80000      # chaque essai a sa ville à lui : il n'y croise ni vrais joueurs, ni les autres téléphones d'essai du même moment
	Jeu.erase()
	if apart:
		Settings.set_v("ville_multi", false)
	Settings.set_v("quality", quality)
	if quality == 0:
		Settings.set_v("shadows", false)
	Settings.set_v("quality_auto", false)
	Settings.set_v("text_scale", 1.0)
	_t0 = Time.get_ticks_msec()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var seen := [""]
	await wait(func() -> bool:
		if main.stage != seen[0]:
			seen[0] = main.stage             # si l'image tombe en panne pendant le chargement, on saura où
			log_line("%.1f s : %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, main.stage])
		if OS.has_feature("ios"):
			get_viewport().scaling_3d_scale = 0.25
		return main.mode == Main.Mode.TITRE and main.voile.is_open(), 600.0)
	log_line("GROUPE %s, dossier %s" % [GROUPS.find_key(steps) if steps != ALL else "tout", OS.get_user_data_dir()])
	log_line("DEMARRAGE %d ms, construction %s" % [Time.get_ticks_msec() - _t0, main.build_ms])
	for s in steps:
		log_line("--- " + s)
		if main.box.is_open():           # une étape ratée peut laisser quelqu'un parler : la suivante repart sur de bonnes bases
			await talk_through(["À bientôt"])
		if has_method("e_" + s):
			await call("e_" + s)
		else:
			await check("l'étape « %s » existe" % s, false)
	if not Style.lost.is_empty():
		ko += 1
		log_line("ECHEC des pictogrammes manquent : %s" % [Style.lost])
	log_line("RESULTAT reussis=%d echecs=%d duree=%d s" % [ok, ko, (Time.get_ticks_msec() - _t0) / 1000])
	for r in report:
		log_line(r)
	if Langue.watch:
		for n: String in [Jeu.state.name, Mairie.island_name()]:
			Langue.misses.erase(n)
		var f := FileAccess.open(out.path_join("manque.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(Langue.misses.keys(), " "))
		var g := FileAccess.open(out.path_join("compose.json"), FileAccess.WRITE)
		g.store_string(JSON.stringify(Langue.made, " "))
		f.close()
		log_line("LANGUE %s : %d phrases restees en francais" % [Langue.code(), Langue.misses.size()])
	log_line("PARCOURS_FINI")
	await get_tree().create_timer(0.5).timeout
	get_tree().quit(1 if ko > 0 else 0)


func log_line(s: String) -> void:
	print("[parcours] ", s)
	if OS.has_feature("ios"):            # le Mac d'essai lit ce fichier : les mots du jeu n'arrivent pas jusqu'à lui autrement
		var f := FileAccess.open("user://journal.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://journal.txt") else FileAccess.WRITE)
		if f:
			f.seek_end()
			f.store_line(s)
			f.close()


static func on_day(n: int, h := -1.0) -> void:
	## Cale la montre sur ce jour-là, à cette heure-là (la même, si l'on ne dit rien).
	var was := Clock.hour
	Clock.shift += (n - Clock.today()) * 86400.0
	Clock.hour = h if h >= 0.0 else was


static func free_hour(who: Array, from: float, wanted := 25.0) -> float:
	## L'heure, à partir de celle-là, où tous ces voisins restent dehors le plus longtemps : chacun rentre faire une petite pause, à son tour.
	var best := from
	var most := -1.0
	for k in 75:
		var h := from + k / 60.0
		var t := 0.0
		while t < wanted and who.all(func(v: Voisin) -> bool: return v._slot_for(h + t / 60.0) == Voisin.Moment.DEHORS):
			t += 0.5
		if t > most:
			most = t
			best = h
	return best


static func feast_day(id: String) -> int:
	## Le premier jour où revient cette fête.
	var n := AVRIL
	while Fetes.of(n).get("id", "") != id:
		n += 1
	return n


func check(what: String, cond: bool) -> bool:
	if cond:
		ok += 1
		log_line("OK    " + what)
	else:
		ko += 1
		report.append("ECHEC " + what)
		log_line("ECHEC " + what)
		log_line("   " + _where())
		await shot("echec_%d" % ko)
	return cond


func _where() -> String:
	## Où en est le jeu quand un essai échoue : de quoi comprendre sans tout rejouer.
	if main == null or main.player == null:
		return "pas encore de partie"
	var c: Interactable = main.current
	return "mode %s, %s, page %s, action %s, joueur %s%s, heure %s, bulle %s, bandeau « %s » et %d apres, message « %s »" % [Main.Mode.find_key(main.mode), ("dedans (%s)" % main._where if main.inside else "dehors") if "_where" in main else ("dedans" if main.inside else "dehors"),
		main.panel.get_script().get_global_name() if main.panel else "aucune", c.kind + " " + c.label if c else "aucune", main.player.pos2(), " bloqué" if main.player.locked else "", Clock.label(), main.box.is_open(), main.news._data[0] if main.news.busy() else "", main.news._queue.size(), main.chantier.ui._status_text.text if main.chantier.ui else ""]


func wait(cond: Callable, timeout := 20.0) -> bool:
	## Délai compté en temps de jeu : le résultat est le même sur une machine lente (une image très longue y compte pour 0,1 s, comme dans les jeux).
	var t := 0.0
	while t < timeout:
		if cond.call():
			return true
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.1)
	return cond.call()


func wait_clock(cond: Callable, seconds := 20.0) -> bool:
	## Délai compté à la vraie horloge, pour ce qui suit l'heure du téléphone : sans écran, le jeu va bien plus vite qu'elle.
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func pause(s: float) -> void:
	await get_tree().create_timer(s).timeout


func under_finger(p: Vector2) -> Control:
	## Ce qui recevrait un doigt posé là : la même recherche que celle du moteur, du dessus vers le dessous.
	var l := main.find_children("*", "CanvasLayer", true, false).filter(func(c: CanvasLayer) -> bool: return c.visible)
	l.sort_custom(func(a: CanvasLayer, b: CanvasLayer) -> bool: return a.layer < b.layer)
	l.reverse()
	for c: CanvasLayer in l:
		var kids := c.get_children()
		kids.reverse()
		for k in kids:
			if k is CanvasItem:
				var got := _finger_under(k, p, Transform2D.IDENTITY)
				if got != null:
					return got
	return null


func _finger_under(n: CanvasItem, p: Vector2, x: Transform2D) -> Control:
	if not n.visible:
		return null
	var at := x * n.get_transform()
	if is_zero_approx(at.determinant()):
		return null
	var c := n as Control
	var inside := c != null and c._has_point(at.affine_inverse() * p) if c != null and c.has_method("_has_point") else c != null and Rect2(Vector2.ZERO, c.size).has_point(at.affine_inverse() * p)
	if c == null or not c.clip_contents or inside:
		var kids := n.get_children()
		kids.reverse()
		for k in kids:
			if k is CanvasItem and not (k as CanvasItem).top_level:
				var got := _finger_under(k, p, at)
				if got != null:
					return got
	return c if c != null and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and inside else null


func buried() -> Array:
	## Les boutons que l'on voit, mais que le doigt n'atteindrait pas : quelque chose passe devant eux.
	var out := []
	var room: Node = main.panel if is_instance_valid(main.panel) else main.layer
	for b: Bouton in room.find_children("*", "Bouton", true, false):
		if not b.is_visible_in_tree() or not b.enabled or b.size.x < 4.0:
			continue
		var p := b.get_global_transform() * (b.size * 0.5)
		if not main.hud.get_viewport_rect().has_point(p) or absf(b.get_global_transform().determinant()) < 0.2:
			continue                         # hors de l'écran, ou replié
		var seen := true
		var up: Node = b
		var alpha := 1.0
		while up is CanvasItem:
			alpha *= (up as CanvasItem).modulate.a
			if up is Control and up != b and (up as Control).clip_contents and not Rect2(Vector2.ZERO, (up as Control).size).has_point((up as Control).get_global_transform().affine_inverse() * p):
				seen = false                 # plus bas dans une liste
			up = up.get_parent()
		if not seen or alpha < 0.6:
			continue
		var top := under_finger(p)
		if top != b and (top == null or not b.is_ancestor_of(top)):
			out.append("%s, sous %s" % [b.text if b.text != "" else String(b.name) + " " + (b.icon.resource_path.get_file() if b.icon else ""), top.name if top else "rien"])
	return out


func _reachable(n: String) -> void:
	## À chaque photo : tout bouton que l'on voit doit répondre au doigt.
	if n.begins_with("echec") or main == null or main.mode != Main.Mode.JEU or main._busy or not main.voile.is_open() or main.hud.modulate.a < 0.95:
		return
	var l := buried()
	if l.is_empty():
		return
	await pause(0.35)
	if main.mode != Main.Mode.JEU or main._busy or not main.voile.is_open() or main.hud.modulate.a < 0.95:
		return
	l = buried()
	if not l.is_empty():
		ko += 1
		report.append("ECHEC boutons hors d'atteinte (%s) : %s" % [n, " ; ".join(l)])
		log_line(report[-1])


func shot(n: String) -> void:
	await _reachable(n)
	if DisplayServer.get_name() == "headless":
		return                               # sans écran, on ne garde que les vérifications : bien plus rapide
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	_n += 1
	im.save_jpg(out + "/%02d_%s.jpg" % [_n, n], 0.86)
	var shades := variety(im)
	log_line("photo %s : %d nuances, %d appels, %d triangles, %d i/s, %.0f Mo" % [n, shades, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Engine.get_frames_per_second(), OS.get_static_memory_usage() / 1048576.0])
	# le jeu peut répondre alors que rien ne s'affiche : l'image elle-même est contrôlée
	if shades < 4:
		ko += 1
		report.append("ECHEC image vide : " + n)
		log_line("ECHEC image vide : " + n)


static func variety(im: Image) -> int:
	## Nombre de couleurs nettement différentes dans l'image (1 pour un écran uni).
	var seen := {}
	for y in 24:
		for x in 48:
			var c := im.get_pixel(int((x + 0.5) * im.get_width() / 48.0), int((y + 0.5) * im.get_height() / 24.0))
			seen[(int(c.r * 15.0) << 8) | (int(c.g * 15.0) << 4) | int(c.b * 15.0)] = true
	return seen.size()


# --- doigts ------------------------------------------------------------------------------------

func _px(p: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * p


func touch(p: Vector2, down: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = _px(p)
	e.pressed = down
	Input.parse_input_event(e)


func move(p: Vector2, rel: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = _px(p)
	e.relative = get_viewport().get_final_transform().basis_xform(rel)
	Input.parse_input_event(e)


func finger(p: Vector2, down: bool, i := 0) -> void:
	touch(p, down, i)
	await get_tree().process_frame
	await get_tree().process_frame


func glide(p: Vector2, i := 0) -> void:
	## Le doigt déjà posé glisse jusque-là.
	move(p, Vector2(4, 4), i)
	await get_tree().process_frame
	await get_tree().process_frame


func tap(p: Vector2, i := 0) -> void:
	# une fenêtre qui s'ouvre n'écoute pas encore les doigts
	await wait(func(): return not main.layer.get_children().any(func(c: Node) -> bool: return c is Panneau and (c as Panneau)._glass != null and (c as Panneau)._want), 1.0)
	Bouton._last[0] = -9999          # l'essai va parfois dix fois plus vite que la montre : ses touchers ne sont pas ceux d'un doigt qui tremble
	touch(p, true, i)
	await get_tree().process_frame
	await get_tree().process_frame
	touch(p, false, i)
	await get_tree().process_frame


func drag(a: Vector2, b: Vector2, hold := 0.0, i := 0, n := 10) -> void:
	touch(a, true, i)
	await get_tree().process_frame
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		move(p, (b - a) / n, i)
		await get_tree().process_frame
	if hold > 0.0:
		await pause(hold)
	touch(b, false, i)
	await get_tree().process_frame


func buttons() -> Array:
	return main.find_children("*", "Bouton", true, false).filter(func(b): return b.is_visible_in_tree() and b.enabled)


func button(match_: Callable) -> Bouton:
	var l := buttons().filter(match_)
	return l[-1] if l.size() > 0 else null


func press(match_: Callable, what := "bouton", timeout := 8.0) -> bool:
	for k in 4:
		var found := await wait(func(): return button(match_) != null, timeout)
		if not found:
			break
		await pause(0.25)
		var b := button(match_)
		if b == null:
			continue                     # quelqu'un passe devant, un fruit vient de tomber : il revient tout de suite
		await tap(b.get_global_transform() * (b.size * 0.5))
		return true
	await check("trouver le bouton « %s »" % what, false)
	return false


func press_card_named(n: String) -> void:
	## Touche une carte de la fenêtre ouverte, d'après son nom.
	var c: Control = main.panel.find_child(n, true, false) if main.panel else null
	if await check("la carte %s est la" % n, c != null):
		await tap(c.get_global_transform() * (c.size * 0.5))


func press_text(t: String) -> bool:
	return await press(func(b): return b.text.begins_with(t), t)


func press_icon(ic: String) -> bool:
	var tex := Style.icon(ic)
	return await press(func(b): return b.icon == tex, ic)


func shut() -> bool:
	## Ferme la page ouverte, et s'assure que l'on rejoue : sur une machine lente, un appui peut tomber pendant qu'elle bouge encore.
	await press_icon("fermer")
	for k in 3:
		if await wait(playing, 6.0):
			return true
		if button(func(b): return b.icon == Style.icon("fermer")) != null:
			await press_icon("fermer")
	return playing()


func _unlike(a: Variant, b: Variant) -> void:
	## Écrit dans le journal ce qui distingue deux relevés de l'île.
	var x: Variant = JSON.parse_string(a) if a is String else a
	var y: Variant = JSON.parse_string(b) if b is String else b
	if not x is Dictionary or not y is Dictionary:
		log_line("releves : %s / %s" % [str(a).left(200), str(b).left(200)])
		return
	for k: Variant in x:
		if not y.has(k):
			log_line("   parti : %s %s" % [k, x[k]])
		elif JSON.stringify(x[k]) != JSON.stringify(y[k]):
			log_line("   change : %s %s -> %s" % [k, x[k], y[k]])
	for k: Variant in y:
		if not x.has(k):
			log_line("   en plus : %s %s" % [k, y[k]])


func press_node(b: Control) -> void:
	## Touche le centre d'un bouton précis. Une fenêtre qui se referme garde les doigts pour elle un instant (Panneau._glaze) : on attend qu'elle parte.
	await wait(func(): return not main.layer.get_children().any(func(c: Node) -> bool: return c is Panneau and not (c as Panneau)._want), 1.5)
	if is_instance_valid(b):             # elle est peut-être partie avec lui
		await tap(b.get_global_transform() * (b.size * 0.5))


func screen_of(p: Vector3) -> Vector2:
	return main.cam.cam.unproject_position(p)


# --- aides de jeu --------------------------------------------------------------------------------

func playing() -> bool:
	return main.mode == Main.Mode.JEU and not main._busy and main.voile.is_open()


func talk_through(picks: Array = [], max_lines := 40) -> Array:
	## Lit un dialogue jusqu'au bout ; « picks » donne le début des choix à prendre.
	var said := []
	for k in max_lines:
		if not await wait(func(): return main.box.is_open(), 6.0):
			break
		await wait(func(): return main.box._open > 0.95, 3.0)
		said.append(main.box._text.text)
		if main.box._typing:
			await tap(Vector2(640, 610))
			await wait(func(): return not main.box._typing, 6.0)
		await pause(0.30)
		if main.box._wait_choice:
			var opts: Array = main.box.get_meta("choices")
			var idx := 0
			for i in opts.size():
				for q in picks:
					if String(opts[i].t).begins_with(q):
						idx = i
			await press_text(opts[idx].t)
		else:
			await tap(Vector2(640, 610))
		await pause(0.25)
		if not main.box.is_open():
			break
	return said


func go_near(p: Vector2, r := 0.6, timeout := 40.0) -> bool:
	## Marche réelle par le calcul de chemin du jeu.
	main.player.go_to(p)
	return await wait(func(): return main.player.pos2().distance_to(p) < r or main.player.path.is_empty(), timeout) and main.player.pos2().distance_to(p) < r + 0.9


func act() -> void:
	await pause(0.15)
	await wait(func(): return main.hud._act.is_visible_in_tree() and main.hud.modulate.a > 0.95, 3.0)      # une fenêtre finit de se fermer : les boutons reviennent
	await steady()                       # sur un téléphone lent, le doigt partait avant que le bouton ait changé d'action
	await tap(main.hud._act.get_global_transform() * (main.hud._act.size * 0.5))


func find_item(prefix: String) -> Interactable:
	var best: Interactable = null
	var bd := 1e9
	for c in main.inter._cells.values():
		for i in c:
			if i.enabled and i.kind in ["objet", "fleur"] and String(i.data.id).begins_with(prefix):
				var d := Vector2(i.pos.x, i.pos.z).distance_to(main.player.pos2())
				if d < bd and not main.walk.find_path(main.player.pos2(), Vector2(i.pos.x, i.pos.z)).is_empty():
					bd = d
					best = i
	return best


func pick(prefix: String) -> bool:
	var i := find_item(prefix)
	if i == null:
		return false
	var before := Jeu.count(i.data.id)
	await go_near(Vector2(i.pos.x, i.pos.z), 0.5)
	await wait(func(): return main.current == i, 1.0)
	for k in 8:
		if main.current == i:
			break
		var q := Vector2(i.pos.x, i.pos.z) + Vector2.from_angle(TAU * k / 8.0) * 0.45      # autre chose est plus près du doigt : on passe de l'autre côté
		if not main.walk.blocked(q, 0.2) and main.walk.ground_ok(q.x, q.y):
			main.player.teleport(q, (Vector2(i.pos.x, i.pos.z) - q).normalized())
			main.refresh_action()
			await wait(func(): return main.current == i, 0.6)
	if main.current != i:
		log_line("cible differente : %s (%s)" % [main.current.kind if main.current else "rien", i.data.id])
		return false
	await act()
	await wait(func(): return playing() and not i.enabled, 3.0)
	return Jeu.count(i.data.id) == before + 1


func catch_up(v: Villager) -> void:
	## Rejoint un habitant, même s'il est en train de marcher.
	var ready := func() -> bool: return main.current != null and main.current.kind == "habitant" and main.current.data.who == v.id
	for k in 60:
		if main.player.pos2().distance_to(v.pos2()) < 1.45:
			main.player.stop_path()
			await wait(func(): return main.player.speed < 0.1, 1.0)      # tant qu'il glisse, il regarde où il va
			main.player.face_toward(v.global_position)
			if await wait(ready, 0.6):
				return
			if main.current != null and main.current.kind == "insecte":
				# posé juste là, il a pris le bouton : un joueur a « Parler » à côté ; l'essai l'écarte
				var at := range(main.bugs.live.size()).filter(func(n: int) -> bool: return is_same(main.bugs.live[n], main.current.data.b))
				if not at.is_empty():
					main.bugs._forget(main.bugs.live[at[0]])
					main.bugs.live.remove_at(at[0])
			elif main.current != null and main.current.kind == "fouille":
				main.digs._forget(main.digs._marks, int(main.current.data.n))      # de même pour un trésor enterré à ses pieds
		main.player.go_to(v.pos2() + (main.player.pos2() - v.pos2()).normalized() * 0.9)
		if k % 10 == 9:
			log_line("poursuite %d : joueur %s (chemin %d), %s %s mode %d, chemin %d, occupation %s, roule %s, action %s" % [k, main.player.pos2().round(), main.player.path.size(), v.id, v.pos2().snapped(Vector2.ONE * 0.1), v.mode, v._path.size(), str(v._spot).left(90), v.get("ride") if "ride" in v else "", main.current.kind if main.current else "rien"])
		await wait(func(): return main.player.pos2().distance_to(v.pos2()) < 1.45 or main.player.path.is_empty(), 1.2)
	log_line("%s ne se laisse pas rejoindre (%.1f m)" % [v.id, main.player.pos2().distance_to(v.pos2())])


func meet_aubin(picks: Array = []) -> Array:
	await catch_up(main.aubin)
	await act()
	await wait(func(): return main.box.is_open(), 4.0)
	return await talk_through(picks)


# --- étapes --------------------------------------------------------------------------------------

func e_titre() -> void:
	await pause(1.4)
	await shot("titre")
	await check("ecran titre affiche", main.mode == Main.Mode.TITRE)
	var doors := main.panel.get_children().filter(func(n: Node) -> bool: return n is Bouton and n.icon in [Style.icon("reglages"), Style.icon("globe_net")])
	await check("un seul bouton mene aux reglages (%d)" % doors.size(), doors.size() == 1)


func e_version() -> void:
	## Une version plus récente est sortie : l'écran titre le dit, le navigateur ne s'ouvre qu'après le code famille s'il y en a un.
	var t: Titre = main.panel
	MiseAJour.forced = true
	if OS.get_name() == "Android":
		# vraie question à GitHub ; selon la machine, la réponse peut manquer : on note, sans en faire un échec
		var m := MiseAJour.new()
		add_child(m)
		var got := []
		m.answered.connect(func(ok_: bool) -> void: got.append(ok_))
		m.ask()
		await wait(func(): return not got.is_empty(), 25.0)
		log_line("GITHUB repond %s, version vue « %s », la notre « %s »" % [got, Settings.get_v("version_vue"), MiseAJour.mine()])
		m.queue_free()
	Settings.set_v("version_vue", "")
	t._tell_version()
	await pause(0.2)
	await check("rien de nouveau : aucun bouton", not t._new.visible)
	Settings.set_v("version_vue", "99.1.0.7")
	t._tell_version()
	await pause(0.4)
	await shot("version_annoncee")
	await press_text("Version 99.1.0 disponible")
	await pause(0.6)
	await shot("version_question")
	await press_text("Plus tard")
	await pause(0.6)
	await check("l'ecran titre est toujours la", main.mode == Main.Mode.TITRE and t._new.visible)
	Settings.set_v("code_famille", Settings.family_code("4821"))
	await press_text("Version 99.1.0 disponible")
	await pause(0.5)
	await press_text("Télécharger")
	await pause(0.6)
	var ask := main.find_children("*", "SaisiePanel", true, false)
	await check("avec un code famille, on le demande avant d'ouvrir le navigateur", ask.size() == 1)
	if not ask.is_empty():
		ask[0].close()
	await pause(0.5)
	Settings.set_v("code_famille", "")
	Settings.set_v("version_vue", "")
	t._tell_version()
	MiseAJour.forced = false


func e_creation() -> void:
	await press_text("Nouvelle partie")
	await wait(func(): return main._creator != null and main.voile.is_open(), 25.0)
	await pause(0.8)
	var c := main._creator
	await shot("creation_corps")
	c._name.text = "Mika"
	c._refresh_ok()
	await check("on choisit d'abord un homme ou une femme", c.corps() == "" and not c._ok.enabled and c._list.find_children("Corps_*", "Case", true, false).size() == 2)
	var pick: Case = c._list.find_child("Corps_f", true, false)
	await tap(pick.get_global_transform() * (pick.size * 0.5))
	await pause(0.5)
	await check("une femme : sa silhouette, ses habits", c.corps() == "f" and c._ok.enabled and main.player.avatar._skinned["body"].mesh == Avatar._cuts["f:body"])
	await shot("creation_femme")
	await pause(0.8)
	await check("puis l'on passe au visage", Createur.TABS[c._tab][0] == "visage")
	await press_icon("corps")
	await pause(0.3)
	pick = c._list.find_child("Corps_h", true, false)
	await tap(pick.get_global_transform() * (pick.size * 0.5))
	await pause(0.5)
	await check("un homme : on peut changer d'avis", c.corps() == "h" and main.player.avatar._skinned["body"].mesh == Avatar._cuts["h:body"])
	await shot("creation_homme")
	await press_icon("visage")
	await pause(0.3)
	await shot("creation_visage")
	c._name.text = ""
	c._refresh_ok()
	var skin0: int = c.look.skin
	var cases := c._list.find_children("*", "Case", true, false)
	await tap(cases[3].get_global_transform() * (cases[3].size * 0.5))
	await pause(0.3)
	await check("couleur de peau modifiable", c.look.skin == 3 and c.look.skin != skin0)
	await press_icon("cheveux")
	await pause(0.3)
	cases = c._list.find_children("*", "Case", true, false)
	var cuts := cases.filter(func(x: Case) -> bool: return x.tex != null and "hair_" in x.tex.resource_path and not x.selected)
	for pick_: Case in [cases[4], cuts[2]]:      # une couleur, puis une coiffure
		c._scroll.ensure_control_visible(pick_)
		await pause(0.2)
		await tap(pick_.get_global_transform() * (pick_.size * 0.5))
	await pause(1.2)
	await shot("creation_cheveux")
	await check("coiffure et couleur modifiables (%d, %d)" % [c.look.hair, c.look.hair_color], c.look.hair == int(cuts[2].get_meta("i")) and c.look.hair_color == 4)
	await press_icon("haut")
	await pause(1.0)
	await shot("creation_hauts")
	await press_icon("hasard")
	await pause(1.0)
	await shot("creation_hasard")
	var ok_btn := button(func(b): return b.text == "C'est moi !")
	await check("le hasard propose un prenom", c._name.text != "" and ok_btn != null)
	await tap(c._name.get_global_transform() * (c._name.size * 0.5))
	await pause(0.2)
	c._name.select_all()
	for ch in "Mika":
		var e := InputEventKey.new()
		e.unicode = ch.unicode_at(0)
		e.pressed = true
		Input.parse_input_event(e)
		await get_tree().process_frame
	await pause(0.2)
	await check("le hasard s'habille pour un homme", Avatar.SLOTS.all(func(s: String) -> bool: return c.look[s].is_empty() or Avatar.fits(Db.wardrobe_item(c.look[s][0]), "h")))
	c.look = Avatar.first_look("h").merged({"skin": 3, "hair": 5, "hair_color": 4, "eye_color": 2}, true)
	main.player.avatar.apply_look(c.look)
	await check("saisie du prenom", c._name.text == "Mika")
	c._name.release_focus()
	await press_text("C'est moi !")


func e_rencontre() -> void:
	await wait(func(): return main.voile._text.modulate.a > 0.9, 8.0)      # la phrase du rêve est écrite sur le voile
	await shot("reve")
	await wait(func(): return main.voile.is_open(), 20.0)
	await pause(0.6)
	await shot("reveil")
	await wait(func(): return main.mode == Main.Mode.DIALOGUE and main.box.is_open(), 90.0)
	await pause(1.6)
	await shot("rencontre")
	await check("Aubin vient a ta rencontre", main.talk_with == main.aubin)
	var said := await talk_through(["Où sommes", "Dis-moi"])
	await check("le prenom est repris par Aubin", said.any(func(s): return s.contains("Mika")))
	await wait(playing, 5.0)
	await check("la quete commence", Jeu.quest("pierre") == "coquillages")
	await pause(0.8)
	await shot("jeu")


func e_marche() -> void:
	await wait(playing, 5.0)
	var p := main.player.pos2()
	touch(Vector2(300, 520), true)
	await get_tree().process_frame
	for k in 8:
		move(Vector2(300, 520 + k * 12), Vector2(0, 12))
		await get_tree().process_frame
	await pause(1.0)
	await shot("joystick")
	await pause(0.8)
	touch(Vector2(300, 616), false)
	await pause(0.3)
	await check("le joystick fait avancer (%.1f m)" % p.distance_to(main.player.pos2()), p.distance_to(main.player.pos2()) > 1.8)
	await check("le personnage s'arrete quand on relache", main.player.speed < 0.2)
	p = main.player.pos2()
	# un bout de sol libre, sans personne ni porte tout près : toucher quelqu'un, c'est aller le voir
	var free_ground := func() -> Vector3:
		for k in 16:
			var a := Vector2(main.walk.nearest_free(main.player.pos2() + Vector2.from_angle(TAU * k / 16.0) * 2.4))
			var spot := Vector3(a.x, main.walk.height(a.x, a.y), a.y)
			if a.distance_to(main.player.pos2()) > 1.2 and main._spots().pick(main.cam.cam, screen_of(spot), spot, 90.0) == null:
				return spot
		return Vector3.INF
	var g: Vector3 = free_ground.call()
	await check("a la manette par defaut", int(Settings.get_v("control")) == 1)
	await tap(screen_of(g))
	await pause(1.2)
	await check("toucher le sol ne fait plus marcher", main.player.pos2().distance_to(p) < 0.05)
	Settings.set_v("control", 0)
	var moved := false
	for k in 3:                          # un papillon peut passer juste sous le doigt : c'est alors lui que l'on va voir
		g = free_ground.call()
		await tap(screen_of(g))
		moved = await wait(func(): return main.player.pos2().distance_to(Vector2(g.x, g.z)) < 0.5, 8.0)
		if moved:
			break
	await check("sauf si on le redemande dans les reglages", moved)
	Settings.set_v("control", 1)
	await tap(main.hud._jump.get_global_transform() * (main.hud._jump.size * 0.5))
	await pause(0.32)
	await check("le saut decolle", main.player.global_position.y > main.walk.height(main.player.global_position.x, main.player.global_position.z) + 0.1)
	await pause(0.8)


func e_camera() -> void:
	var y := main.cam.yaw
	await drag(Vector2(1000, 330), Vector2(1220, 330))
	await check("glisser tourne la camera", absf(main.cam.yaw - y) > 0.4)
	var d := main.cam.dist
	touch(Vector2(900, 300), true, 1)
	touch(Vector2(1000, 300), true, 2)
	await get_tree().process_frame
	for k in 8:
		move(Vector2(900 - k * 14, 300), Vector2(-14, 0), 1)
		move(Vector2(1000 + k * 14, 300), Vector2(14, 0), 2)
		await get_tree().process_frame
	touch(Vector2(790, 300), false, 1)
	touch(Vector2(1110, 300), false, 2)
	await get_tree().process_frame
	await check("ecarter deux doigts ne change rien (%.1f -> %.1f)" % [d, main.cam.dist], main.cam.dist == d and d == CameraRig.WALK)
	await drag(Vector2(1220, 330), Vector2(1000, 330))


func e_ramassage() -> void:
	await check("cueillir une fleur", await pick("tulipe") or await pick("cosmos") or await pick("marguerite"))
	await pause(0.3)
	await shot("cueillette")
	await check("ramasser une branche ou un caillou", await pick("branche") or await pick("caillou"))
	# un buisson serré entre deux arbres : on le touche du doigt, le personnage trouve par où passer
	var here := main.player.pos2()
	for id: String in ["b10", "b15"]:
		var b: Interactable = main.nature._inter.get(id)
		if b == null:
			continue
		var p := Vector2(b.pos.x, b.pos.z)
		var from := Vector2(main.walk.nearest_free(p + (Vector2.ZERO - p).normalized() * 4.0))
		await view(from, atan2(from.x - p.x, from.y - p.y), 7.0, 0.5)
		main.pending = null
		Settings.set_v("control", 0)
		await tap(screen_of(b.pos + Vector3(0, 0.15, 0)))
		await check("toucher le buisson %s : on y va" % id, main.pending == b or Jeu.monde.pris.buissons.has(id))
		await wait(func(): return Jeu.monde.pris.buissons.has(id), 14.0)
		Settings.set_v("control", 1)
		await check("et on le fouille", Jeu.monde.pris.buissons.has(id))
		await wait(playing, 5.0)
	main.player.teleport(here, Vector2(0, 1))
	main.cam.snap()


func e_coquillages() -> void:
	for k in 3:
		await check("coquillage %d" % (k + 1), await pick("coquillage"))
		if k == 0:
			await shot("plage")
	var n := Dialogue.count_like("coquillage_*")
	await check("3 coquillages dans le sac", n >= 3)
	await meet_aubin(["Tiens"])
	await check("Aubin prend les coquillages", Jeu.quest("pierre") == "pomme" and Dialogue.count_like("coquillage_*") == n - 3)


func e_pomme() -> void:
	await wait(playing, 6.0)
	var best: Interactable = null
	var bd := 1e9
	for k in main.nature._inter:
		var i: Interactable = main.nature._inter[k]
		if i.kind == "arbre" and i.data.type == "pommier" and main.pickups._hung.has(k):
			var d := Vector2(i.pos.x, i.pos.z).distance_to(main.player.pos2())
			if d < bd and not main.walk.find_path(main.player.pos2(), Vector2(i.pos.x, i.pos.z)).is_empty():
				bd = d
				best = i
	await go_near(Vector2(best.pos.x, best.pos.z), 1.0)
	main.player.stop_path()
	main.player.face_toward(best.pos)
	await wait(func(): return main.current == best, 1.0)
	await check("le pommier propose « Secouer »", main.current == best)
	await act()
	await pause(0.35)
	await shot("pommier")
	await pause(1.4)
	await check("des pommes tombent", find_item("pomme") != null)
	await wait(func(): return Jeu.count("pomme") > 0, 4.0)
	await check("la pomme tombee rejoint le sac", Jeu.count("pomme") > 0 or await pick("pomme"))
	await meet_aubin(["Oui"])
	await check("Aubin prend la pomme", Jeu.quest("pierre") == "toucher")


func e_pierre() -> void:
	await wait(playing, 6.0)
	var L: Dictionary = main.data.layout.belvedere
	await go_near(Vector2(L.x + 1.2, L.z + 1.6), 0.9, 80.0)
	await wait(func(): return main.current and main.current.kind == "pierre", 2.0)
	await shot("belvedere")
	await check("la pierre est accessible a pied", main.current != null and main.current.kind == "pierre")
	await act()
	await pause(2.2)
	await shot("pierre_reveil")
	await wait(func(): return main.box.is_open(), 10.0)
	await talk_through()
	await wait(playing, 5.0)
	await check("la pierre est reveillee", Jeu.quest("pierre") == "reveillee")


func e_couronne() -> void:
	main.player.teleport(main.aubin.pos2() + Vector2(1.2, 0.4))
	await pause(0.4)
	await meet_aubin()
	await wait(playing, 5.0)
	await check("couronne de fleurs gagnee", Jeu.state.outfits.has("couronne") and Jeu.quest("pierre") == "finie")
	await check("amitie en hausse (%d)" % Jeu.friendship("aubin"), Jeu.friendship("aubin") >= 40)


func e_cadeau() -> void:
	await wait(playing, 6.0)
	var had := Jeu.count("cosmos")
	Jeu.add_item("cosmos", 1)
	var f := Jeu.friendship("aubin")
	await pause(0.3)
	await wait(func(): return main.current != null and main.current.kind == "habitant", 3.0)
	await act()
	await wait(func(): return main.box.is_open(), 4.0)
	await wait(func(): return main.box._wait_choice or not main.box._typing, 6.0)
	await wait(func(): return button(func(b): return b.text == "Offrir un cadeau") != null, 6.0)
	await shot("menu_aubin")
	await press_text("Offrir un cadeau")
	await wait(func(): return main.panel is SacPanel, 4.0)
	await pause(0.5)
	var c := main.panel.find_children("*", "Case", true, false).filter(func(x): return x.get_meta("id", "") == "cosmos")
	await tap(c[0].get_global_transform() * (c[0].size * 0.5))
	await pause(0.3)
	await shot("choix_cadeau")
	await press_text("Offrir")
	await wait(func(): return main.box.is_open(), 6.0)
	await pause(0.7)
	await shot("cadeau_adore")
	await talk_through()
	await wait(playing, 5.0)
	await check("cadeau adore : +12 d'amitie", Jeu.friendship("aubin") == mini(100, f + 12) and Jeu.count("cosmos") == had)
	await meet_aubin(["Discuter"])
	await wait(playing, 5.0)


func spot(kind: String) -> Interactable:
	## Première interaction de ce genre dans le lieu où l'on se trouve.
	for list in main._spots()._cells.values():
		for i: Interactable in list:
			if i.kind == kind and i.enabled:
				return i
	return null


func use(kind: String) -> void:
	## Va jusqu'à une interaction et l'utilise, comme un joueur.
	var i := spot(kind)
	await go_near(i.stand if i.stand != Vector2.INF else Vector2(i.pos.x, i.pos.z), 0.4 if i.stand != Vector2.INF else i.radius * 0.7)
	main.player.stop_path()
	main.player.face_toward(i.pos)
	await wait(func(): return main.current and main.current.kind == kind, 2.0)
	await act()


func e_maison() -> void:
	await wait(playing, 6.0)
	main.player.teleport(main.batiments.door + main.batiments.facing * 2.5, -main.batiments.facing)
	main.cam.yaw = 0.55
	main.cam.snap()
	await pause(0.5)
	await shot("devant_maison")
	await go_near(main.batiments.door, 0.4)
	await wait(func(): return main.current and main.current.kind == "porte", 2.0)
	await act()
	await wait(func(): return main.inside and playing(), 8.0)
	await pause(0.4)
	await shot("interieur")
	await check("entrer dans la maison", main.inside)


func e_dressing() -> void:
	await wait(playing, 6.0)
	if not Jeu.state.outfits.has("couronne"):
		Jeu.state.outfits.append("couronne")     # parcours court : la quête n'a pas été jouée
	await use("habits")
	await wait(func(): return main._creator != null, 4.0)
	await pause(1.0)
	await press_icon("chapeau")
	await pause(0.5)
	await shot("dressing")
	var c := main._creator
	var crown := Jeu.twin("couronne")     # des fleurs pour une femme, du laurier pour un homme
	var cases := c._list.find_children("*", "Case", true, false).filter(func(x: Case) -> bool: return x.tex != null and x.tex.resource_path.ends_with("/%s.png" % crown))
	if not await check("la couronne d'Aubin est dans le dressing (%s)" % crown, cases.size() == 1 and not cases[0].locked):
		return
	c._scroll.ensure_control_visible(cases[0])
	await pause(0.3)
	await tap(cases[0].get_global_transform() * (cases[0].size * 0.5))
	await pause(1.2)
	await shot("dressing_couronne")
	await check("porter la couronne", c.look.hat.size() == 2 and c.look.hat[0] == crown)
	await press_text("Garder")
	await wait(playing, 6.0)
	await check("la tenue est enregistree", Jeu.state.look.hat.size() == 2 and Jeu.state.look.hat[0] == crown)


func e_corps() -> void:
	## Une partie d'avant : le jeu demande une fois si l'on est un homme ou une femme. Le dressing et les boutiques suivent.
	await wait(playing, 8.0)
	var was: Dictionary = Jeu.state.look.duplicate(true)
	Jeu.state.look.merge({"corps": "", "top": ["robe", 0]}, true)
	Jeu.state.outfits.append("robe_lune")
	main._asked_body = false
	NeufPanel.muted = false
	await check("le jeu pose la question", await wait(func(): return main.panel is CorpsPanel, 4.0))
	NeufPanel.muted = true
	await pause(0.7)
	await shot("corps_question")
	await press_text("Un homme")
	await wait(playing, 5.0)
	await check("c'est retenu, et rien d'autre ne bouge", Jeu.corps() == "h" and Jeu.state.look.top[0] == "robe" and Jeu.state.look.hair == was.hair)
	await pause(0.6)
	await check("la question ne revient pas", main.panel == null)
	for c: String in ["h", "f"]:
		var l: Dictionary = Jeu.state.look.duplicate(true)
		l["corps"] = c
		Createur.dress_for(l, c)
		Jeu.set_look(l)
		main._open_panel(BoutiquePanel.new("couture"))
		await pause(0.8)
		await shot("corps_boutique_" + c)
		var ids: Array = (main.panel as BoutiquePanel).entries("acheter").map(func(e: Dictionary) -> String: return String(e.id).trim_prefix("tenue:"))
		await check("chez Boreal, tout est pour %s (%d articles)" % [c, ids.size()], ids.size() >= 12 and ids.all(func(i: String) -> bool: return Avatar.fits(Db.wardrobe_item(i), c)))
		main.panel.close()
		await wait(playing, 5.0)
	main._enter_room_now("maison:salon")
	await pause(0.6)
	await use("habits")
	await wait(func(): return main._creator != null, 5.0)
	await pause(0.8)
	await press_icon("corps")
	await pause(0.4)
	await shot("dressing_corps")
	var k := main._creator
	var pick: Case = k._list.find_child("Corps_h", true, false)
	await tap(pick.get_global_transform() * (pick.size * 0.5))
	await pause(0.6)
	await press_icon("haut")
	await pause(0.6)
	await shot("dressing_homme")
	await check("au dressing : ses habits, et la robe achetee n'est pas perdue", k._list.find_children("*", "Label", true, false).any(func(x: Label) -> bool: return "pour quand tu changeras" in x.text))
	await press_icon("visage")
	await pause(0.4)
	k._scroll.scroll_vertical = 9999
	await pause(0.4)
	await shot("dressing_barbe")
	await press_text("Garder")
	await wait(playing, 6.0)
	await check("le dressing garde le choix", Jeu.corps() == "h")
	# et dans les réglages, quand on veut
	var man: Dictionary = Jeu.state.look.duplicate(true)
	main._open_settings(5)
	await pause(0.6)
	await shot("reglages_personnage")
	await press_text("Une femme")
	await pause(0.5)
	var woman: Dictionary = Jeu.state.look.duplicate(true)
	await check("une femme : sa coiffure, et rien que ses vetements", Jeu.corps() == "f" and Avatar.SLOTS.all(func(s: String) -> bool: return woman.get(s, []).is_empty() or Avatar.fits(Db.wardrobe_item(woman[s][0]), "f")))
	await press_text("Un homme")
	await pause(0.4)
	await check("un homme : tout est comme avant", Jeu.corps() == "h" and Jeu.state.look.top == man.top and Jeu.state.look.hair == man.hair and Jeu.state.look.barbe == man.barbe)
	await shut()
	await wait(playing, 5.0)
	await pause(0.5)
	Jeu.set_look(was)
	main._go_out()
	await wait(func(): return not main.inside and playing(), 8.0)


func e_sommeil() -> void:
	await wait(playing, 6.0)
	var d := Clock.tour
	Clock.hour = 21.0
	await use("lit")
	await wait(func(): return main.box.is_open(), 4.0)
	await wait(func(): return main.box._wait_choice and not main.box._typing, 6.0)
	await press_text("Dormir un peu")
	await pause(1.6)
	await shot("dodo")
	await wait(func(): return main.mode == Main.Mode.JEU and playing(), 70.0)      # la phrase du réveil dure deux vraies secondes : bien plus d'images quand l'essai va plus vite que la montre
	await check("dormir : l'ile se renouvelle, et l'heure reste la vraie (tour %d, %s)" % [Clock.tour, Clock.label()], Clock.tour == d + 1 and absf(Clock.hour - 21.0) < 0.2)
	await check("l'ile se regarnit", Jeu.state.world.pris.rivage.is_empty() and Jeu.state.world.pris.fleurs.is_empty())
	Clock.hour = 8.0
	await go_near(main.room.door, 0.5)
	await wait(func(): return main.current and main.current.kind == "sortie", 2.0)
	await act()
	await wait(func(): return not main.inside and playing(), 8.0)
	await check("ressortir de la maison", not main.inside)
	await pause(0.5)
	await shot("sortie_matin")


func e_gestes() -> void:
	await wait(playing, 6.0)
	Clock.hour = 12.0
	main.aubin.place_for_hour()
	main.player.teleport(main.aubin.pos2() + Vector2(1.4, 0.6))
	main.player.face_toward(main.aubin.global_position)
	await pause(0.5)
	main.hud._set_more([["essai", "Un autre bouton", "main"]], main.current)
	await press_icon("emote")
	await pause(0.4)
	await check("la carte des gestes ne couvre aucun bouton", main.hud._more.all(func(x: Bouton) -> bool: return not x.is_visible_in_tree()) and buried().is_empty())
	await shot("gestes")
	await press_icon("danse")
	await check("ils reviennent quand elle se ferme", await wait(func(): return main.hud._more.all(func(x: Bouton) -> bool: return x.is_visible_in_tree()), 2.0))
	main.current = null                  # le bouton de l'essai s'en va
	main.refresh_action()
	var reacted := await wait(func(): return main.aubin.mode == Villager.Mode.REACTING, 3.0)
	await pause(1.0)
	await shot("danse")
	await check("Aubin repond a la danse", reacted)


func e_banc() -> void:
	main.player.avatar.stop_action()
	main.player.emote_loop = ""
	main.player.teleport(Vector2(1.2, -6.2), Vector2(0.3, 1))
	Clock.hour = 16.0
	await wait(func(): return main.current and main.current.kind == "assise", 2.0)
	await act()
	await pause(0.8)
	await shot("banc")
	await check("s'asseoir sur le banc", main.player.sitting)
	await act()
	await pause(0.4)
	await check("se relever", not main.player.sitting)


func gather(mats: Dictionary, tries := 40) -> bool:
	## Trouve sur l'île ce qu'il faut, à pied, sans rien ajouter au sac.
	for m: String in mats:
		var k := 0
		while Jeu.total(m) < int(mats[m]) and k < tries:
			k += 1
			await wait(playing, 6.0)
			if find_item(m):
				await pick(m)
				continue
			if m == "fibre":                 # les buissons en donnent chaque jour
				var b := near(func(i: Interactable) -> bool: return i.kind == "buisson" and not Jeu.monde.pris.buissons.has(i.data.id))
				if b == null:
					break
				await reach(b)
				await act()
				await pause(1.6)
				continue
			if m == "branche":               # les sapins et les cerisiers en perdent quand on les secoue
				var s := near(func(i: Interactable) -> bool: return i.kind == "arbre" and i.data.type in ["sapin", "cerisier"] and not Jeu.monde.pris.fruits.has(i.data.tree))
				if s == null:
					break
				await reach(s)
				await act()
				await pause(1.6)
				continue
			if m == "bois" and Jeu.has_tool("hache"):
				var t := near(func(i: Interactable) -> bool: return i.kind == "arbre" and main.pickups.wood_left(i.data.tree) > 0)
				if t == null:
					break
				await reach(t)
				await tidy_ground()          # ce qui est tombé au pied de l'arbre prend le grand bouton
				await wait(func(): return main.current == t and not main.hud._more.is_empty(), 2.0)
				await press_text("Couper du bois")
				await pause(1.8)
				continue
			break
		if Jeu.total(m) < int(mats[m]):
			log_line("il manque : %s %d/%d" % [m, Jeu.total(m), int(mats[m])])
			return false
	return true


func near(ok_: Callable) -> Interactable:
	## Interaction la plus proche qui convient et que l'on peut atteindre à pied.
	var best: Interactable = null
	var bd := 1e9
	for list in main.inter._cells.values():
		for i: Interactable in list:
			if i.enabled and ok_.call(i):
				var d := Vector2(i.pos.x, i.pos.z).distance_to(main.player.pos2())
				if d < bd and not main.walk.find_path(main.player.pos2(), Vector2(i.pos.x, i.pos.z)).is_empty():
					bd = d
					best = i
	return best


func reach(i: Interactable) -> void:
	## Même chemin que lorsqu'on touche la chose à l'écran.
	var pts := main.player.walk.approach(main.player.pos2(), Vector2(i.pos.x, i.pos.z), i.radius)
	if pts.is_empty():
		await go_near(Vector2(i.pos.x, i.pos.z), i.radius * 0.7)
	else:
		main.player.follow(pts)
		await wait(func(): return main.player.path.is_empty(), 40.0)
	main.player.stop_path()
	main.player.face_toward(i.pos)
	await wait(func(): return main.current == i, 2.0)


func craft(id: String) -> bool:
	## Va à l'établi de l'île et fabrique, comme un joueur.
	await wait(playing, 6.0)
	var b := near(func(i: Interactable) -> bool: return i.kind == "etabli")
	if b == null:
		await check("un etabli est accessible a pied", false)
		return false
	await reach(b)
	await act()
	if not await wait(func(): return main.panel is EtabliPanel, 4.0):
		await check("l'etabli s'ouvre", false)
		return false
	await pause(0.5)
	var c := main.panel.find_children("*", "Case", true, false).filter(func(x): return x.get_meta("id", "") == id)
	if c.is_empty():
		await check("recette de %s proposee" % id, false)
		return false
	await tap(c[0].get_global_transform() * (c[0].size * 0.5))
	await pause(0.3)
	if id == "hache":
		await shot("debut_etabli")
	await press_text("Fabriquer")
	await wait(func(): return Jeu.has_tool(id), 4.0)
	await pause(0.4)
	await shut()
	return Jeu.has_tool(id)


func e_debut() -> void:
	## Première demi-heure, sans aucune aide : tout est ramassé, porté à l'établi et fabriqué sur l'île.
	await wait(playing, 6.0)
	await check("le guide propose la hache", Guide.next() == "hache")
	for t: String in ["hache", "canne", "pelle", "filet"]:
		var mats: Dictionary = Db.recettes[t].mat
		await check("trouver de quoi fabriquer : %s" % t, await gather(mats))
		await check("fabriquer a l'etabli : %s" % t, await craft(t))
	await pause(1.0)
	await shot("debut_outils")
	await check("le guide avance tout seul (%d etapes)" % Guide.done_count(), Guide.store().has("hache") and Guide.store().has("pelle") and Guide.store().has("canne") and Guide.store().has("filet"))
	await check("niveau %d apres les premiers outils" % Jeu.level(), Jeu.level() >= 2)


func room_around(p: Vector2, r := 6.0) -> void:
	## Personne ne traîne ici : à côté d'un habitant, le bouton dit « Parler ».
	for v: Villager in main.folk.all.values():
		if v.pos2().distance_to(p) < r:
			var far := main.walk.nearest_free(p + (v.pos2() - p + Vector2(0.01, 0.0)).normalized() * (r + 6.0))
			v.position = main.world.ground_pos(far.x, far.y)


func tidy_ground() -> void:
	## Ce qui traîne au pied d'un arbre passe avant l'arbre : on le ramasse d'abord, comme tout le monde.
	for k in 6:
		await pause(0.3)
		if main.current == null or main.current.kind != "objet":
			return
		await act()
		await wait(playing, 5.0)


func e_dorures() -> void:
	## Une pioche classique s'use, prévient, puis casse. L'établi en refait une ; en or, elle ne s'use plus jamais.
	await wait(playing, 6.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(5))
	Clock.hour = 11.0
	Jeu.state.outils = ["pioche", "hache"]
	Jeu.state.usure = {"pioche": int(Jeu.DUREE.pioche) - 2}
	var rocks: Array = main.nature._inter.values().filter(func(r: Interactable) -> bool: return r.kind == "rocher" and not main.walk.find_path(main.player.pos2(), Vector2(r.pos.x, r.pos.z)).is_empty())
	rocks.sort_custom(func(x: Interactable, y: Interactable) -> bool: return x.pos.distance_to(main.player.global_position) < y.pos.distance_to(main.player.global_position))
	var rock: Interactable = rocks[0]
	Jeu.monde.pris.rochers.erase(rock.data.id)
	await go_near(Vector2(rock.pos.x, rock.pos.z), 1.1)
	main.player.stop_path()
	main.player.face_toward(rock.pos)
	await wait(func(): return main.current == rock, 3.0)
	for k in 2:
		main._act(rock)
		await wait(func(): return main._busy, 2.0)
		await wait(playing, 5.0)
	await check("apres deux coups, la pioche est cassee", Jeu.tool_left("pioche") == 0 and not Jeu.has_tool("pioche") and Jeu.made("pioche"))
	await pause(0.6)
	await shot("outil_casse")
	main._act(rock)
	await pause(0.5)
	await check("sans pioche, on ne casse plus rien", not main._busy and int(Jeu.monde.pris.rochers.get(rock.data.id, 0)) == 2)
	Jeu.state.bag = []
	for m: Array in [["bois", 12], ["caillou", 8], ["or", 10]]:
		Jeu.add_item(m[0], m[1], true)
	main._open_craft("etabli")
	await pause(0.7)
	var find := func(id: String) -> Case:
		var l: Array = main.panel.find_children("*", "Case", true, false).filter(func(x: Case) -> bool: return x.get_meta("id", "") == id)
		return l[0] if not l.is_empty() else null
	await check("l'etabli propose de refaire la pioche, et la doree", find.call("pioche") != null and find.call("pioche_or") != null)
	await press_node(find.call("pioche"))
	await pause(0.3)
	await shot("etabli_pioche")
	await press_text("Fabriquer")
	await check("elle est comme neuve", await wait(func(): return Jeu.tool_left("pioche") == int(Jeu.DUREE.pioche), 4.0))
	await pause(0.6)
	await press_node(find.call("pioche_or"))
	await pause(0.3)
	await shot("etabli_pioche_or")
	await press_text("Fabriquer")
	await check("la pioche doree est a nous", await wait(func(): return Jeu.golden("pioche"), 4.0) and Jeu.tool_left("pioche") == -1 and Jeu.total("or") == 0)
	await pause(0.6)
	await check("l'etabli ne propose plus la simple", find.call("pioche") == null)
	await shut()
	await wait(playing, 6.0)
	main.player.face_toward(rock.pos)
	await wait(func(): return main.current == rock, 3.0)
	main._act(rock)
	await pause(0.30)
	await shot("coup_dore")
	await check("on la tient en main", main.player.avatar.tool_id == "pioche_or")
	await wait(playing, 5.0)
	await check("et elle ne s'use pas", int(Jeu.state.usure.get("pioche", 0)) == 0)
	main._open_panel(SacPanel.new())
	await pause(0.5)
	(main.panel as LivrePanel).show_tab("outils")
	await pause(0.5)
	await shot("sac_outils")
	main.panel.close()
	await wait(playing, 5.0)


func e_etabli() -> void:
	## Fabriquer un outil à l'établi, puis couper du bois avec.
	await wait(playing, 6.0)
	if main.inside:
		main._go_out()
		await wait(func(): return not main.inside and playing(), 8.0)
	Clock.hour = 10.0
	Jeu.state.outils.erase("hache")          # l'étape « debut » l'a peut-être déjà fabriquée
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(4))
	Jeu.add_item("branche", 12, true)
	Jeu.add_item("caillou", 6, true)
	main._open_craft("etabli")
	await pause(0.6)
	await shot("etabli")
	var c := main.panel.find_children("*", "Case", true, false).filter(func(x): return x.get_meta("id", "") == "hache")
	await check("la recette de la hache est proposee", c.size() == 1)
	if c.is_empty():
		return
	await tap(c[0].get_global_transform() * (c[0].size * 0.5))
	await pause(0.3)
	await press_text("Fabriquer")
	await wait(func(): return Jeu.has_tool("hache"), 4.0)
	await check("la hache est fabriquee", Jeu.has_tool("hache"))
	await pause(0.5)
	await shot("hache_fabriquee")
	await shut()
	var tree: Interactable = null
	for k in main.nature._inter:
		var i: Interactable = main.nature._inter[k]
		if i.kind == "arbre" and not main.walk.find_path(main.player.pos2(), Vector2(i.pos.x, i.pos.z)).is_empty() and (tree == null or i.pos.distance_to(main.player.global_position) < tree.pos.distance_to(main.player.global_position)):
			tree = i
	await go_near(Vector2(tree.pos.x, tree.pos.z), 1.0)
	main.player.stop_path()
	main.player.face_toward(tree.pos)
	await tidy_ground()
	main.player.face_toward(tree.pos)
	await wait(func(): return main.current == tree and not main.hud._more.is_empty(), 2.0)
	await shot("arbre_deux_actions")
	var n := Jeu.total("bois")
	await press_text("Couper du bois")
	await pause(0.30)
	await shot("coup_de_hache")
	await wait(func(): return Jeu.total("bois") > n, 6.0)
	if Jeu.total("bois") <= n:
		var down := main.pickups._fallen.filter(func(f: Array) -> bool: return is_instance_valid(f[0].data.node)).map(func(f: Array) -> String: return "%s a %.1f m" % [f[0].data.id, Vector2(f[0].pos.x - main.player.global_position.x, f[0].pos.z - main.player.global_position.z).length()])
		print("[parcours] coupe ratee : devant %s, boutons %s, coups %d, par terre %s, occupe %s" % [main.current.kind if main.current else "rien", main.hud._more.map(func(b: Bouton) -> String: return b.text), int(Jeu.monde.pris.bois.get(tree.data.tree, 0)), down, main._busy])
	await check("couper du bois", Jeu.total("bois") > n)
	# deux coups de plus, puis l'arbre a tout donné : on peut l'abattre
	await wait(playing, 5.0)
	var felled: String = tree.data.tree
	if true:
		Jeu.monde.pris.bois[felled] = Pickups.WOOD_HITS
		# la bûche tombée au pied du tronc d'abord, puis l'arbre
		for k in 3:
			await go_near(Vector2(tree.pos.x, tree.pos.z), 0.9)
			main.player.stop_path()
			main.player.face_toward(tree.pos)
			main.refresh_action()
			await wait(func(): return main.current != null, 1.5)
			if main.current == null or main.current.kind == "arbre":
				break
			await act()
			await pause(0.3)
			await wait(playing, 4.0)
		await pause(0.4)
		await press_text("Abattre")
		await wait(func(): return main.panel is Question, 4.0)
		await pause(0.5)
		await shot("abattre_question")
		await press_text("Abattre")
		await wait(func(): return not Jeu.monde.arbres.has(felled), 8.0)
		await pause(0.75)
		await shot("arbre_qui_tombe")
		await wait(func(): return playing() and not main.nature.trees.has(felled), 8.0)
		await pause(1.2)
		await shot("arbre_abattu")
		await check("l'arbre est tombe, la souche reste", not Jeu.monde.arbres.has(felled) and Jeu.monde.poses.values().any(func(q: Dictionary) -> bool: return q.i == "tabouret_souche"))
	await wait(playing, 4.0)


func e_construction() -> void:
	## Poser, déplacer, ranger, annuler, peindre un chemin et modeler le sol, au doigt.
	await wait(playing, 6.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(12))
	for id in ["banc", "lampadaire", "pousse_cerisier", "fl_tulipe_4"]:
		Jeu.state.reserve[id] = Jeu.stored(id) + 2
	main.player.teleport(Vector2(-13.5, 8.5), Vector2(0, 1))
	main.cam.yaw = 0.0
	main.cam.snap()
	await pause(0.4)
	await press_icon("construire")
	await wait(func(): return main.chantier.active, 3.0)
	await pause(0.8)
	await shot("chantier")
	await check("le mode construction s'ouvre", main.chantier.active)
	var ch := main.chantier
	await press_card("banc")
	await pause(0.3)
	await check("le banc suit le doigt", not ch.ghost.is_empty() and ch.ghost.item == "banc")
	var free := _free_screen()
	await tap(free)
	await pause(0.4)
	await shot("chantier_banc")
	var before := main.outside.store.size()
	await press_icon("tourner")
	if not ch.ghost.ok:
		log_line("refus : " + ch.ghost.why)
	await press_node(ch.ui._ok)
	await pause(0.4)
	await check("banc pose", main.outside.store.size() == before + 1)
	await press_node(ch.ui._no)
	await pause(0.2)
	var id: String = main.outside.store.keys()[-1]
	var at := main.cam.cam.unproject_position(main.outside.transform_of(main.outside.store[id]).origin + Vector3(0, 0.3, 0))
	await tap(at)
	await pause(0.3)
	await check("toucher le banc le selectionne", ch.ghost.get("id", "") == id)
	await shot("chantier_selection")
	await press_node(ch.ui._keep)
	await pause(0.3)
	await check("banc range dans la reserve", main.outside.store.size() == before and Jeu.stored("banc") >= 2)
	await press_icon("annuler")
	await pause(0.3)
	await check("annuler le remet en place", main.outside.store.size() == before + 1)
	# chemin
	await press_text("Modeler l'île")
	await pause(0.3)
	await press_icon("chemin")
	await pause(0.4)
	await press_card("chemin1")
	await pause(0.2)
	var painted: int = Jeu.monde.chemins.size()
	var s := get_viewport().get_visible_rect().size
	touch(s * Vector2(0.30, 0.42), true)
	for k in 14:
		move(s * Vector2(0.30 + 0.025 * k, 0.42 + 0.004 * k), Vector2(s.x * 0.025, 3))
		await pause(0.05)
	touch(s * Vector2(0.65, 0.47), false)
	await pause(0.4)
	await shot("chantier_chemin")
	await check("chemin peint au doigt (%d points)" % (Jeu.monde.chemins.size() - painted), Jeu.monde.chemins.size() > painted + 20)
	# falaise, eau, rampe : dessinees au doigt
	await press_icon("falaise")
	await pause(0.4)
	await press_card("etage1")
	await pause(0.3)
	var h0: int = Jeu.monde.relief.size()
	await draw_line_(Vector2(0.34, 0.24), Vector2(0.60, 0.22))
	await pause(0.6)
	await shot("chantier_falaise")
	await check("falaise dessinee (%d points)" % (Jeu.monde.relief.size() - h0), Jeu.monde.relief.size() > h0 + 30)
	await press_icon("formes")
	await pause(0.4)
	await press_card("rampe")
	await pause(0.4)
	await check("la rampe se tourne vers la falaise", ch.ghost.get("item", "") == "rampe" and ch.ghost.has("run"))
	log_line("rampe : %s" % (ch.ghost.why if ch.ghost.why != "" else "bien placee"))
	await shot("chantier_rampe")
	if ch.ghost.ok:
		await press_node(ch.ui._ok)
	else:
		await press_node(ch.ui._no)
	await pause(0.6)
	await press_icon("falaise")
	await pause(0.4)
	await press_card("eau")
	await pause(0.3)
	await draw_line_(Vector2(0.56, 0.24), Vector2(0.62, 0.50))
	await pause(0.8)
	await shot("chantier_eau")
	await check("eau creusee (%d points, %d cascades)" % [Jeu.monde.eau.size(), main.world.eaux.falls.size()], Jeu.monde.eau.size() > 10)
	# colline, loin des rues et des maisons
	ch.focus.global_position = main.world.ground_pos(-45.0, 0.0)
	await pause(1.2)
	await press_card("lever")
	await pause(0.2)
	h0 = Jeu.monde.relief.size()
	touch(s * Vector2(0.50, 0.40), true)
	await pause(1.6)
	touch(s * Vector2(0.50, 0.40), false)
	await pause(0.5)
	await shot("chantier_relief")
	await check("sol leve (%d points)" % Jeu.monde.relief.size(), Jeu.monde.relief.size() > h0)
	# une forme toute prête : on la choisit, on la glisse, on valide, on annule
	await press_icon("formes")
	await pause(0.4)
	await shot("chantier_formes")
	var land := [Jeu.monde.relief.duplicate(), Jeu.monde.eau.duplicate()]
	var fell: int = main.world.eaux.falls.size()
	ch.brush_size = 0
	await press_card("cascade")
	await pause(0.8)
	await press_node(ch.ui._size)
	await pause(0.3)
	await check("le bouton de taille agrandit la forme", ch.brush_size == 1)
	ch.brush_size = 0
	ch._move_to(Vector2(ch.ghost.x, ch.ghost.z))
	await pause(0.2)
	await check("la cascade se presente sur une place libre %s" % ch.ghost.get("why", ""), ch.ghost.get("ok", false))
	var was := Vector2(ch.ghost.x, ch.ghost.z)
	var hold := main.cam.cam.unproject_position(ch._node.global_position + Vector3(0, 0.35, 0))
	touch(hold, true)
	for k in 6:
		move(hold + Vector2(10.0 * k, 0), Vector2(10, 0))
		await pause(0.05)
	touch(hold + Vector2(50, 0), false)
	await pause(0.3)
	await check("la forme suit le doigt", Vector2(ch.ghost.x, ch.ghost.z).distance_to(was) > 0.3)
	ch._move_to(was)
	await pause(0.3)
	await shot("chantier_cascade")
	await press_node(ch.ui._ok)
	await pause(1.4)
	await shot("chantier_cascade_faite")
	await check("la cascade coule (%d de plus)" % (main.world.eaux.falls.size() - fell), main.world.eaux.falls.size() > fell)
	await press_icon("annuler")
	await pause(0.8)
	await check("annuler rend le sol d'avant", Jeu.monde.relief == land[0] and Jeu.monde.eau == land[1])
	await press_text("Terminer")
	await wait(playing, 5.0)
	await check("retour au jeu", playing() and not main.chantier.active)
	await pause(0.4)
	await shot("apres_chantier")


func e_gene() -> void:
	## Modeler sans jamais être bloqué : ce qui gêne revient dans la réserve, ce que l'on tient glisse à côté d'un mur, et un message le dit.
	await wait(playing, 6.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(16))
	main.player.teleport(Vector2(-13.5, 8.5), Vector2(0, 1))
	main.cam.yaw = 0.0
	main.cam.snap()
	for id in ["banc", "lampadaire", "table_jardin"]:
		if Db.items.has(id):
			Jeu.state.reserve[id] = Jeu.stored(id) + 8
	await pause(0.4)
	await press_icon("construire")
	await wait(func(): return main.chantier.active, 3.0)
	await pause(0.8)
	var ch := main.chantier
	# un banc, puis un autre exactement au même endroit
	await press_card("banc")
	await pause(0.3)
	var here := _free_screen()
	await tap(here)
	await pause(0.3)
	await press_node(ch.ui._ok)
	await pause(0.4)
	await press_node(ch.ui._no)
	var one: String = main.outside.store.keys()[-1]
	var held := Jeu.in_stock("banc")
	await press_icon("ampoule")
	await pause(0.4)
	await press_card("lampadaire")
	await pause(0.3)
	await tap(main.cam.cam.unproject_position(main.outside.transform_of(main.outside.store[one]).origin))
	await pause(0.4)
	await check("on peut poser la ou il y a deja un banc", ch.ghost.get("ok", false) and not ch._away.is_empty())
	await check("un message previent avant : « %s »" % ch.ui._status_text.text, "Banc" in ch.ui._status_text.text and "réserve" in ch.ui._status_text.text)
	await shot("gene_avant")
	await press_node(ch.ui._ok)
	await pause(0.4)
	await shot("gene_apres")
	await check("le banc est revenu dans la reserve", not main.outside.store.has(one) and Jeu.in_stock("banc") == held + 1)
	await check("un message le dit : « %s »" % ch.ui._status_text.text, "Banc" in ch.ui._status_text.text and "revenu" in ch.ui._status_text.text)
	await press_node(ch.ui._no)
	await press_icon("annuler")
	await pause(0.4)
	await check("annuler remet le banc, et reprend le lampadaire", main.outside.store.has(one) and Jeu.in_stock("banc") == held)
	# un arbre
	var tree := ""
	for id: String in Jeu.monde.arbres:
		var o: Dictionary = Jeu.monde.arbres[id]
		if tree == "" or Vector2(o.x, o.z).distance_to(Vector2(-13.5, 6.0)) < Vector2(Jeu.monde.arbres[tree].x, Jeu.monde.arbres[tree].z).distance_to(Vector2(-13.5, 6.0)):
			if main.world.data.slope(o.x, o.z) < 0.2:
				tree = id
	var at := Vector2(Jeu.monde.arbres[tree].x, Jeu.monde.arbres[tree].z)
	ch.focus.global_position = main.world.ground_pos(at.x, at.y)
	await pause(1.2)
	await press_text("Mobilier")
	await pause(0.4)
	await press_card("banc")
	await pause(0.3)
	ch._move_to(at)
	await pause(0.3)
	await check("un arbre ne bloque pas %s" % ch.ghost.why, ch.ghost.ok)
	await press_node(ch.ui._ok)
	await pause(0.4)
	await check("l'arbre est revenu en pousse : « %s »" % ch.ui._status_text.text, not Jeu.monde.arbres.has(tree) and "revenu" in ch.ui._status_text.text)
	await press_node(ch.ui._no)
	# l'établi : le seul de l'île. On bâtit dessus, il se décale, et l'on fabrique toujours
	var bench: String = main.outside.store.keys().filter(func(id: String) -> bool: return main.outside.store[id].i == "etabli")[0]
	var spot := Vector2(main.outside.store[bench].x, main.outside.store[bench].z)
	ch.focus.global_position = main.world.ground_pos(spot.x, spot.y)
	await pause(1.2)
	await press_card("banc")
	await pause(0.3)
	ch._move_to(spot)
	await pause(0.3)
	await check("a la place de l'etabli, on nous previent : « %s »" % ch.ui._status_text.text, ch.ghost.ok and "établi" in ch.ui._status_text.text)
	await press_node(ch.ui._ok)
	await pause(0.4)
	var now := Vector2(main.outside.store[bench].x, main.outside.store[bench].z) if main.outside.store.has(bench) else Vector2.INF
	await check("l'etabli a fait un pas de cote (%.1f m) : « %s »" % [now.distance_to(spot), ch.ui._status_text.text], now != Vector2.INF and now.distance_to(spot) > 0.4 and now.distance_to(spot) < 6.0 and Jeu.stored("etabli") == 0 and "pas de côté" in ch.ui._status_text.text)
	await check("on y va toujours a pied", not main.walk.find_path(main.batiments.threshold("maison"), Vector2(main.walk.nearest_free(now + Vector2(0, 1.0)))).is_empty())
	await press_node(ch.ui._no)
	await press_icon("annuler")
	await pause(0.4)
	await check("annuler le remet a sa place", main.outside.store.has(bench) and Vector2(main.outside.store[bench].x, main.outside.store[bench].z).distance_to(spot) < 0.02)
	# contre le mur de la mairie : l'objet glisse à côté, tout seul
	var b := main.batiments.find("mairie")
	var o: Dictionary = Jeu.monde.batiments[b]
	ch.focus.global_position = main.world.ground_pos(o.x, o.z + 3.0)
	await pause(1.2)
	await press_card("banc")
	await pause(0.3)
	var side := Batiments.local2(Vector2(o.x, o.z), deg_to_rad(o.r), Batiments.half_of("mairie").x - 0.3, 0.0)
	var from := main.cam.cam.unproject_position(ch._node.global_position + Vector3(0, 0.35, 0))
	var to := main.cam.cam.unproject_position(main.world.ground_pos(side.x, side.y)) + Vector2(0, 26)
	touch(from, true)
	for k in 12:
		move(from.lerp(to, (k + 1) / 12.0), (to - from) / 12.0)
		await pause(0.04)
	await check("sous le doigt, la place est prise : « %s »" % ch.ghost.why, not ch.ghost.ok)
	await shot("gene_mur_avant")
	touch(to, false)
	await pause(0.4)
	await shot("gene_mur_apres")
	await check("il a glisse a cote : « %s »" % ch.ui._status_text.text, ch.ghost.ok and "décalé" in ch.ui._status_text.text)
	await check("tout pres (%.1f m)" % Vector2(ch.ghost.x, ch.ghost.z).distance_to(side), Vector2(ch.ghost.x, ch.ghost.z).distance_to(side) < 3.2)
	await press_node(ch.ui._no)
	# une forme lâchée sur la mairie : elle aussi glisse
	await press_text("Modeler l'île")
	await pause(0.3)
	ch.brush_size = 0
	var t0 := Time.get_ticks_msec()
	await press_card("butte")
	await pause(0.5)
	ch._move_to(Vector2(o.x, o.z))
	await check("une butte sur la mairie : non", not ch.ghost.ok)
	t0 = Time.get_ticks_msec()
	ch.let_go()
	await check("elle glisse a cote en %d ms : « %s »" % [Time.get_ticks_msec() - t0, ch.ui._status_text.text], ch.ghost.ok)
	await shot("gene_forme")
	await press_node(ch.ui._no)
	# une rivière sur la boîte aux lettres et sur un banc : la boîte se range à côté, le banc revient
	var box := ""
	for id: String in main.outside.store:
		if main.outside.store[id].i == "boite_lettres":
			box = id
	if await check("la boite aux lettres est dehors", box != ""):
		var was := Vector2(main.outside.store[box].x, main.outside.store[box].z)
		ch._begin()
		var moved := ch._set_free([["poses", box], ["poses", one]])
		ch._commit()
		await check("la boite fait un pas de cote, le banc revient %s" % str(moved), main.outside.store.has(box) and Vector2(main.outside.store[box].x, main.outside.store[box].z).distance_to(was) > 0.3 and not main.outside.store.has(one))
		ch.undo()
		await check("et l'on peut annuler", Vector2(main.outside.store[box].x, main.outside.store[box].z).distance_to(was) < 0.02 and main.outside.store.has(one))
	await press_text("Terminer")
	await wait(playing, 5.0)
	# un objet coincé dans un mur revient dès que l'on ouvre le mode construction
	var stuck := Monde.numero(Jeu.monde)
	main.outside.store[stuck] = {"i": "banc", "v": 0, "x": o.x, "z": o.z, "r": 0.0, "h": 0.0}
	main.outside.put(stuck)
	held = Jeu.in_stock("banc")
	await press_icon("construire")
	await wait(func(): return main.chantier.active, 3.0)
	await pause(0.5)
	await check("coince dans un mur : il est revenu tout seul (« %s »)" % ch.ui._status_text.text, not main.outside.store.has(stuck) and Jeu.in_stock("banc") == held + 1 and "revenu" in ch.ui._status_text.text)
	await shot("gene_coince")
	await press_text("Terminer")
	await wait(playing, 5.0)
	await check("retour au jeu", playing() and not ch.active)


const BAZAR := ["table_jardin", "chaise_jardin", "chaise_jardin", "chaise_jardin", "chaise_jardin", "table_rustique", "chaise_rustique", "chaise_rustique", "table_pique_nique", "parasol", "barbecue", "banc", "banc", "canape_rustique", "table_basse",
	"parcelle_1", "parcelle_1", "parcelle_2", "parcelle_2", "parcelle_rang", "epouvantail", "brouette", "poulailler", "ruche", "abreuvoir", "botte_foin", "niche", "fontaine", "statue_etoile", "statue_lune", "puits", "totem", "trophee_musee",
	"cabine_plage", "ancre", "tonneau", "caisse", "telescope", "jardiniere", "jardiniere", "pot_fleurs", "pot_fleurs", "buis_boules", "buis_boules", "balancoire", "toboggan", "bac_sable", "trampoline", "tourniquet", "panier_basket",
	"lampadaire", "lampadaire", "lampadaire", "lampadaire", "reverbere", "reverbere", "lanterne_pierre", "lanterne_pierre", "borne_etoile", "lampe_champi", "feu", "service_the", "bouquet", "gateau", "pile_livres",
	"cloture", "cloture", "cloture", "cloture", "cloture", "cloture", "cloture", "cloture", "cloture", "cloture", "cloture", "cloture", "cloture", "cloture", "cloture_blanche", "cloture_blanche", "cloture_blanche", "cloture_blanche", "cloture_blanche", "cloture_blanche"]


func _scatter(seed_ := 7) -> int:
	## Le bazar autour de la maison : tout est posé n'importe où, n'importe comment.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var o: Dictionary = Jeu.monde.batiments[main.batiments.find("maison")]
	var c := Vector2(o.x, o.z)
	var n := 0
	for item: String in BAZAR:
		if not Db.items.has(item):
			log_line("inconnu : " + item)
			continue
		for turn in 80:
			var p := c + Vector2.from_angle(rng.randf() * TAU) * (3.0 + sqrt(rng.randf()) * 11.0)
			var r := snappedf(rng.randf() * 360.0, 1.0)
			if main.outside.check(item, p.x, p.y, r, "x") == "":
				main.outside.add({"i": item, "v": rng.randi() % maxi(1, Db.items[item]["var"].size()), "x": snappedf(p.x, 0.01), "z": snappedf(p.y, 0.01), "r": r, "h": 0.0})
				n += 1
				break
	for k in 22:
		for turn in 40:
			var p := c + Vector2.from_angle(rng.randf() * TAU) * (3.0 + rng.randf() * 7.0)
			var f: String = ["fl_tulipe_1", "fl_tulipe_3", "fl_rose_2", "fl_marguerite_1"][k % 4]
			if Db.items.has(f) and main.chantier.free_for("fleur", f, p):
				var id := Monde.numero(Jeu.monde)
				Jeu.monde.fleurs[id] = {"t": Db.items[f].fleur, "c": int(Db.items[f].c), "x": p.x, "z": p.y, "p": 1}
				main.nature.put("fleur", id)
				break
	return n


func e_ranger() -> void:
	## « Tout enlever » : le jeu demande d'abord, tout va dans la réserve, rien n'est perdu, et l'on peut remettre tout comme avant.
	await wait(playing, 6.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(24))
	var door := main.batiments.threshold("maison")
	main.player.teleport(door + Vector2(0, 1.2), Vector2(0, 1))
	main.cam.snap()
	log_line("%d objets poses en vrac" % _scatter(7))
	# une parcelle semée, un meuble avec un petit objet dessus, une fleur plantée, un chemin peint
	var spot := Vector2(door.x + 9.0, door.y + 7.0)
	var crop := ""
	for id: String in main.outside.store:
		if Potager.is_plot(main.outside.store[id].i):
			crop = id + ":0"
			Jeu.monde.champs[crop] = {"c": "carotte", "g": 1.0, "e": Clock.today()}
			main.garden.refresh(crop)
			break
	await pause(0.6)
	await shot("enlever_1_avant")
	await press_icon("construire")
	await wait(func(): return main.chantier.active, 3.0)
	await pause(0.6)
	var ch := main.chantier
	await check("plus de bouton « Ranger mon île »", button(func(b): return b.text.begins_with("Ranger mon")) == null)
	var high := func() -> void:
		ch.focus.global_position = main.world.ground_pos(spot.x - 6.0, spot.y - 4.0)
		main.cam.dist = 40.0
		main.cam.pitch = 1.30
	var had := _census()
	var were := _spots_now()
	var old_paths := JSON.stringify(Jeu.monde.chemins)
	var n := Menage.new(main).things().size()
	var stay := main.outside.store.size() - n
	await check("il y a de quoi enlever (%d, et %d qui restent)" % [n, stay], n > 20)
	await press_node(ch.ui._modes.find_child("ToutEnlever", true, false))
	await pause(0.6)
	await shot("enlever_2_question")
	await check("le jeu demande si l'on est sur", ch.ui.find_children("*", "ChoixPanel", true, false).size() == 1 or ch.ui.get_children().any(func(c: Node) -> bool: return c is ChoixPanel))
	await check("rien n'est parti avant la reponse", _spots_now() == were)
	await _pick_choice("Non, je garde tout")
	await pause(0.6)
	await check("« Non » : tout est encore la", _spots_now() == were and _census() == had)
	await press_node(ch.ui._modes.find_child("ToutEnlever", true, false))
	await pause(0.5)
	await _pick_choice("Oui, enlever tous mes objets")
	await check("tout est parti d'un coup", await wait(func(): return is_instance_valid(ch.ui._verdict), 20.0))
	await pause(0.5)
	await shot("enlever_3_fait")
	ch.ui.visible = false
	high.call()
	await pause(0.8)
	await shot("enlever_4_ile_vide")
	ch.ui.visible = true
	var seeds := 1 if crop != "" else 0
	await check("il ne reste que l'indispensable (%s)" % str(main.outside.store.values().map(func(o: Dictionary) -> String: return o.i)), main.outside.store.size() == stay)
	var now := _census()
	now["graine_carotte"] = int(now.get("graine_carotte", 0)) - seeds
	if int(now.graine_carotte) == 0:
		now.erase("graine_carotte")
	await check("rien n'est perdu ni invente", now == had)
	await check("les fleurs et les chemins n'ont pas bouge", were.keys().filter(func(k: String) -> bool: return k.begins_with("f")).all(func(k: String) -> bool: return _spots_now().has(k)) and JSON.stringify(Jeu.monde.chemins) == old_paths)
	# on pose quelque chose, puis on change d'avis
	await press_text("Remettre comme avant")
	await pause(0.8)
	await check("tout revient comme avant", _spots_now() == were and _census() == had)
	await check("ce qui poussait pousse encore", crop == "" or String(Jeu.monde.champs.get(crop, {}).get("c", "")) == "carotte")
	# cette fois, tout : objets, fleurs et chemins
	await press_node(ch.ui._modes.find_child("ToutEnlever", true, false))
	await pause(0.5)
	await _pick_choice("Oui, et aussi les fleurs et les chemins")
	await check("tout est parti, fleurs et chemins compris", await wait(func(): return is_instance_valid(ch.ui._verdict), 20.0) and Jeu.monde.fleurs.is_empty())
	await check("de l'herbe partout (%d points de chemin)" % Menage.new(main).paths(), Menage.new(main).paths() == 0)
	ch.ui.visible = false
	high.call()
	await pause(0.8)
	await shot("enlever_5_herbe")
	ch.ui.visible = true
	# on pose un banc là où il y avait autre chose, et l'on revient en arrière : le banc va dans la réserve
	Jeu.add_stock("banc", 1)
	had["banc"] = int(had.get("banc", 0)) + 1
	var id2 := Monde.poser(Jeu.monde.poses, Jeu.monde, "banc", door.x + 3.0, door.y + 3.0, 0.0)
	Jeu.add_stock("banc", -1)
	main.outside.put(id2)
	await press_text("Remettre comme avant")
	await pause(1.0)
	await check("meme apres avoir repose un objet, tout revient comme avant", _spots_now() == were and _census() == had and JSON.stringify(_sorted(Jeu.monde.chemins)) == JSON.stringify(_sorted(JSON.parse_string(old_paths))))
	# enlever, garder, puis annuler avec la flèche
	await press_node(ch.ui._modes.find_child("ToutEnlever", true, false))
	await pause(0.5)
	await _pick_choice("Oui, enlever tous mes objets")
	await wait(func(): return is_instance_valid(ch.ui._verdict), 20.0)
	await press_text("Garder l'île vide")
	await check("garder : on oublie l'ancienne decoration", not Menage.can_go_back())
	await press_icon("annuler")
	await pause(0.8)
	await check("la fleche « annuler » remet tout aussi", _spots_now() == were and _census() == had)
	await press_text("Terminer")
	await wait(playing, 5.0)
	await wait(func(): return not main.walk.building, 30.0)
	await check("on sort toujours de chez soi", main.walk.connected(door, Main.START))
	# la carte des passages refaite à côté dit la même chose que si on la refaisait ici
	var kinds := main.walk._kind.duplicate()
	main.walk.build_grid()
	var apart := 0
	for k in kinds.size():
		apart += 1 if (kinds[k] == 0) != (main.walk._kind[k] == 0) else 0
	await check("la carte des passages est juste (%d cases differentes)" % apart, apart == 0)


func _sorted(d: Dictionary) -> Array:
	var k := d.keys()
	k.sort()
	return k.map(func(x: String) -> Array: return [x, int(d[x])])


func _pick_choice(title: String) -> void:
	## Touche une réponse d'une fenêtre ouverte par-dessus le chantier.
	for q: Tuile in main.chantier.ui.find_children("*", "Tuile", true, false):
		if q.get_meta("id", "") == title:
			await tap(q.get_global_transform() * (q.size * 0.5))
			return
	await check("la reponse « %s »" % title, false)


func _census() -> Dictionary:
	## Combien de chaque objet, posé ou dans la réserve.
	var out := {}
	for o: Dictionary in main.outside.store.values():
		out[o.i] = int(out.get(o.i, 0)) + 1
	for o: Dictionary in Jeu.monde.fleurs.values():
		var f := "fl_%s_%d" % [o.t, int(o.c)]
		out[f] = int(out.get(f, 0)) + 1
	for o: Dictionary in Jeu.monde.arbres.values():
		out["pousse_" + String(o.t)] = int(out.get("pousse_" + String(o.t), 0)) + 1
	for o: Dictionary in Jeu.monde.buissons.values() + Jeu.monde.rochers.values():
		out["nat_" + String(o.t)] = int(out.get("nat_" + String(o.t), 0)) + 1
	for k: String in Jeu.stock:
		if Jeu.in_stock(k) > 0:
			out[k] = int(out.get(k, 0)) + Jeu.in_stock(k)
	return out


func _spots_now() -> Dictionary:
	var out := {}
	for id: String in main.outside.store:
		var o: Dictionary = main.outside.store[id]
		out[id] = [snappedf(o.x, 0.01), snappedf(o.z, 0.01), snappedf(o.r, 0.1)]
	for id: String in Jeu.monde.fleurs:
		out["f" + id] = [snappedf(Jeu.monde.fleurs[id].x, 0.01), snappedf(Jeu.monde.fleurs[id].z, 0.01)]
	for id: String in Jeu.monde.arbres:
		out["a" + id] = [snappedf(Jeu.monde.arbres[id].x, 0.01), snappedf(Jeu.monde.arbres[id].z, 0.01)]
	return out


func draw_line_(a: Vector2, b: Vector2, n := 16) -> void:
	## Trait du doigt entre deux points de l'écran (en fractions de sa taille).
	var s := get_viewport().get_visible_rect().size
	touch(s * a, true)
	await pause(0.08)
	for k in n:
		move(s * a.lerp(b, float(k + 1) / n), s * (b - a) / n)
		await pause(0.05)
	touch(s * b, false)


func press_card(key: String) -> void:
	## Touche une carte du catalogue de construction.
	for turn in 4:
		for c in main.chantier.ui._cards.get_children():
			if c is Case and c.get_meta("key", "") == key:
				main.chantier.ui._scroll.ensure_control_visible(c)
				await pause(0.1)
				if not is_instance_valid(c) or c.is_queued_for_deletion():
					break                    # le catalogue vient de se redessiner : on la cherche à nouveau
				await tap(c.get_global_transform() * (c.size * 0.5))
				return
		await pause(0.1)
	ko += 1
	report.append("ECHEC carte introuvable : " + key)
	log_line("ECHEC carte introuvable : " + key)


func press_tile(title: String) -> void:
	## Touche une grande tuile de la fenêtre ouverte.
	for t in main.panel.find_children("*", "Tuile", true, false):
		if t.get_meta("id", "") == title:
			var up: Node = t.get_parent()
			while up and not up is ScrollContainer:
				up = up.get_parent()
			if up:
				(up as ScrollContainer).ensure_control_visible(t)      # tout en bas : on fait défiler, comme un vrai joueur
				await pause(0.15)
			await tap(t.get_global_transform() * (t.size * 0.5))
			return
	await check("trouver la tuile « %s »" % title, false)


func open_outside(id: String) -> void:
	## Amis, Photo, Événements : dans le téléphone, ou dans le carnet tant que l'on n'a pas de téléphone.
	await wait(playing, 6.0)
	if main.hud._phone.visible:
		await press_node(main.hud._phone)
		await wait(func(): return main.panel is TelephonePanel, 6.0)
		await pause(0.4)
		await press_card_app(id)
		return
	await press_icon("carnet")
	await wait(func(): return main.panel is CarnetPanel, 6.0)
	await pause(0.4)
	await press_tile(id)


func _free_screen() -> Vector2:
	## Point de l'écran où l'objet en main peut être posé.
	var s := get_viewport().get_visible_rect().size
	var g: Dictionary = main.chantier.ghost
	for y in [0.42, 0.34, 0.50, 0.26]:
		for x in [0.5, 0.42, 0.58, 0.34, 0.66, 0.26]:
			var p := s * Vector2(x, y)
			var q := main.ground_under(p)
			if q != Vector3.INF and main.outside.check(g.item, q.x, q.z, g.r) == "":
				return p
	return s * 0.5


func e_decoration() -> void:
	## Décorer la maison : poser un meuble, changer le papier peint.
	await wait(playing, 6.0)
	Jeu.state.reserve["fauteuil_nuage"] = 1
	Jeu.state.reserve["tableau_mer"] = 1
	Jeu.state.songes = maxi(int(Jeu.state.songes), 2000)
	main._go_in("maison")
	await wait(func(): return main.inside and playing(), 8.0)
	await press_icon("construire")
	await wait(func(): return main.chantier.active, 3.0)
	await pause(0.7)
	await shot("deco_maison")
	# une plante en pot a son rayon dans la maison, un tapis de gymnastique a le sien dehors
	Jeu.add_stock("monstera", 1)
	main.chantier.ui.show_tab("plantes")
	await pause(0.5)
	await shot("deco_plantes")
	await press_card("monstera")
	await pause(0.4)
	await check("une plante en pot se pose dans la maison", main.chantier.ghost.get("item", "") == "monstera")
	main.chantier.drop_ghost()
	await pause(0.3)
	await press_icon("palette")
	await pause(0.4)
	await press_card("papier4")
	await pause(0.4)
	await shot("deco_papier")
	await press_node(main.chantier.ui._ok)
	await pause(0.3)
	await check("papier peint adopte", int(Jeu.state.world.maison.pieces.salon.papier) == 4)
	await press_text("Terminer")
	await wait(playing, 5.0)
	main._go_out()
	await wait(func(): return not main.inside and playing(), 8.0)
	Jeu.add_stock("tapis_yoga", 1)
	await press_icon("construire")
	await wait(func(): return main.chantier.active, 3.0)
	main.chantier.ui.show_tab("mobilier")
	await pause(0.5)
	await press_card("tapis_yoga")
	await pause(0.4)
	await check("un tapis se pose dehors", main.chantier.ghost.get("item", "") == "tapis_yoga")
	main.chantier.drop_ghost()
	await press_text("Terminer")
	await wait(playing, 5.0)


func to_desk() -> void:
	## Entre à la mairie et se place devant le bureau d'Aubin.
	if not (main.inside and main.room.lieu == "mairie"):
		if main.inside:
			main._go_out()
			await wait(func(): return not main.inside and playing(), 8.0)
		Clock.hour = 10.0
		main._knock("mairie")
		await wait(func(): return main.inside and main.room.lieu == "mairie" and playing(), 8.0)
	await pause(0.5)
	await go_near(main.aubin.inter.stand, 0.5)
	main.player.face_toward(main.aubin.global_position)
	await wait(func(): return main.current != null and main.current.kind == "habitant", 3.0)


func ask_town_hall(pick: Array) -> void:
	## Demande quelque chose à Aubin, à son bureau.
	await to_desk()
	# il a parfois quelque chose à raconter d'abord : on l'écoute, puis on lui reparle
	for k in 4:
		await wait(func(): return main.current != null and main.current.kind == "habitant", 3.0)
		await act()
		await wait(func(): return main.box.is_open(), 5.0)
		var said := await talk_through(pick, 8)
		if main.chantier.active or main.panel or main._busy:
			return
		await pause(0.6)
		if main.chantier.active or main.panel or main._busy:
			return
		print("[parcours] Aubin : ", said)


func e_travaux() -> void:
	## Demander à la mairie d'agrandir la maison, voir le temps qu'il reste, payer pour finir, puis attendre pour la suite.
	await wait(playing, 6.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(12))
	Jeu.state.songes = 5000
	Jeu.state.reserve.merge({"bois": 90, "caillou": 90, "argile": 60, "fibre": 40, "minerai": 20}, true)
	for l in [2, 3]:
		await ask_town_hall(["Je voudrais agrandir", "Voir les plans"])
		if not await check("Aubin sort les plans", await wait(func(): return main.panel is MaisonPanel, 6.0)):
			return
		await pause(0.4)
		if l == 2:
			await shot("travaux")
		await press_text("Commander les travaux")
		await wait(func(): return not main.panel is MaisonPanel, 5.0)
		await talk_through(["À bientôt"], 8)
		await wait(playing, 6.0)
		await check("travaux commences : %s" % Ouvrages.text(Ouvrages.left(Jeu.monde.maison.get("travaux", {}))), Ouvrages.left(Jeu.monde.maison.get("travaux", {})) > 60.0 and int(Jeu.state.world.maison.niveau) == l - 1)
		main._go_out()
		await wait(func(): return not main.inside and playing(), 8.0)
		main.player.teleport(main.batiments.door + main.batiments.facing * 5.0, -main.batiments.facing)
		main.cam.yaw = atan2(main.batiments.facing.x, main.batiments.facing.y) + 0.25
		main.cam.dist = 11.0
		main.cam.snap()
		await pause(0.7)
		if l == 2:
			await shot("travaux_compte_a_rebours")
			await check("le temps restant s'affiche au-dessus de la maison", main.works._tags.visible and main.works._tags.shown >= 1)
			# payer pour finir tout de suite, depuis la page des quêtes
			await press_node(main.hud.goal)
			await wait(func(): return main.panel is QuetesPanel, 5.0)
			(main.panel as QuetesPanel).choose("travaux:maison")
			await pause(0.5)
			await shot("quetes_travaux")
			var gold := int(Jeu.state.songes)
			await press_text("Finir maintenant")
			await pause(0.5)
			await shot("accelerer")
			await press_text("Payer")
			await check("paye pour finir (%d piécettes)" % (gold - int(Jeu.state.songes)), await wait(func(): return int(Jeu.state.world.maison.niveau) == 2, 8.0) and int(Jeu.state.songes) < gold)
		else:
			# sans payer : le temps passe, et c'est prêt
			Ouvrages.skew += 1000.0
			await check("le temps passe : les travaux finissent seuls", await wait(func(): return int(Jeu.state.world.maison.niveau) == 3, 8.0))
			Ouvrages.skew = 0.0
		await wait(playing, 6.0)
	main._go_in("maison")
	await wait(func(): return main.inside and playing(), 8.0)
	await pause(0.6)
	await shot("salon_agrandi")
	await use("passage")
	await wait(func(): return main.room and main.room.lieu == "maison:cuisine" and playing(), 8.0)
	await pause(0.5)
	await shot("cuisine")
	await check("la cuisine s'ouvre", main.room.lieu == "maison:cuisine")
	await use("sortie")
	await wait(func(): return main.room and main.room.lieu == "maison:salon" and playing(), 8.0)
	await use("sortie")
	await wait(func(): return not main.inside and playing(), 8.0)
	main.player.teleport(main.batiments.door + main.batiments.facing * 5.0, -main.batiments.facing)
	main.cam.yaw = atan2(main.batiments.facing.x, main.batiments.facing.y) + 0.25
	main.cam.dist = 11.0
	main.cam.snap()
	await pause(0.6)
	await shot("maison_agrandie")
	main.cam.dist = CameraRig.WALK


func e_quetes() -> void:
	## Le rappel à l'écran, la page des quêtes, les chapitres, les magasins, la carte.
	await wait(playing, 6.0)
	Jeu.set_flag("rencontre_aubin")
	Jeu.set_quest("pierre", "finie")
	Jeu.state.guide = {"chapitres": 1}
	Jeu.state.stats.erase("bois")             # une étape d'avant a peut-être déjà coupé du bois
	Jeu.state.suivi = ""
	Jeu.state.outils = []
	var had: Dictionary = Jeu.state.reserve.duplicate()
	for m: String in ["branche", "caillou", "bois"]:
		Jeu.state.reserve.erase(m)
		while Jeu.count(m) > 0:
			Jeu.remove_item(m, 1)
	Jeu.state.reserve["branche"] = 1
	Jeu.inventory_changed.emit()
	main._refresh_goal()
	await pause(0.4)
	await shot("rappel_quete")
	await check("le rappel dit l'etape et ce qu'il manque : %s" % main.hud.goal.text(), main.hud.goal.text().contains("Fabriquer une hache") and main.hud.goal._chips.visible)
	await press_node(main.hud.goal)
	if not await check("le toucher ouvre les quetes", await wait(func(): return main.panel is QuetesPanel, 5.0)):
		return
	var p: QuetesPanel = main.panel
	await pause(0.5)
	await shot("quetes_a_faire")
	await check("la fiche dit ce qu'il manque et ou", p._text.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("Il en manque 2 :")))
	await press_text("Voir sur la carte")
	await check("la carte montre l'endroit", await wait(func(): return main.panel is CartePanel and not (main.panel as CartePanel).mark.is_empty(), 5.0))
	await pause(0.4)
	await shot("quetes_carte")
	await shut()
	await pause(0.8)
	await press_node(main.hud.goal)
	if not await check("on revient aux quetes", await wait(func(): return main.panel is QuetesPanel, 5.0)):
		return
	p = main.panel
	p.show_tab("pas")
	await pause(0.4)
	await shot("quetes_chapitres")
	p.show_tab("lieux")
	await pause(0.4)
	await shot("quetes_magasins")
	await check("tous les magasins dans la liste", p.entries("lieux").size() == Village.PLACES.size())
	p.show_tab("faire")
	p.choose(p.entries("faire").filter(func(e: Dictionary) -> bool: return String(e.id).begins_with("maison:"))[0].id)
	await pause(0.3)
	await press_text("Suivre à l'écran")
	await shut()
	await pause(0.3)
	await shot("rappel_suivi")
	await wait(func(): return main.hud.goal.text().contains("Agrandir ta maison"), 6.0)
	await check("la quete suivie s'affiche : %s" % main.hud.goal.text(), main.hud.goal.text().contains("Agrandir ta maison"))
	Quetes.follow("")
	# on fabrique la hache : l'étape se coche, la suivante arrive
	Jeu.state.reserve.merge({"branche": 9, "caillou": 9}, true)
	Jeu.state.outils.append("hache")
	await check("etape cochee toute seule", await wait(func(): return Guide.store().has("hache"), 4.0))
	await pause(0.8)
	await shot("etape_faite")
	await wait(func(): return main.hud.goal.text().contains("Couper du bois"), 6.0)
	await check("la suivante s'affiche : %s" % main.hud.goal.text(), main.hud.goal.text().contains("Couper du bois"))
	# fin de chapitre : un cadeau
	var lamps := Jeu.stored("lampadaire")
	Jeu.state.outils.append("pioche")
	Jeu.stat("bois")
	Jeu.stat("roches")
	await check("chapitre fini : le cadeau est dans la reserve", await wait(func(): return Guide.store().has("fin_outils"), 8.0) and Jeu.stored("lampadaire") == lamps + 2)
	await pause(1.0)
	await shot("chapitre_fini")
	Jeu.state.reserve.merge(had, false)


func e_enseignes() -> void:
	## Chaque magasin a son nom écrit dessus, en façade seulement, de jour comme de nuit.
	await wait(playing, 6.0)
	var none := []
	for id: String in main.batiments.nodes:
		var b: String = main.batiments.nodes[id].b
		var has: bool = main.batiments.nodes[id].has("enseigne")
		if has == (b in ["maison", "grotte"] or Db.batiments[b].get("voisin", false)):
			none.append(b)
	await check("une enseigne par magasin, aucune sur les maisons %s" % [none], none.is_empty())
	for v: Array in [["boutique", 11.0], ["garage", 15.0], ["mairie", 21.5]]:
		Clock.hour = v[1]
		main.day.apply(v[1])
		var t := main.batiments.threshold(v[0])
		var f := main.batiments.facing_of(v[0])
		await view(t + f * 2.6, atan2(f.x, f.y), 9.0, 0.36)
		await pause(0.6)
		await shot("enseigne_" + v[0])
	Clock.hour = 10.0
	main.day.apply(10.0)


func e_panneaux() -> void:
	await wait(playing, 6.0)
	await press_icon("sac_dos")
	await pause(0.7)
	await shot("sac")
	await shut()
	await press_icon("carte")
	await pause(0.7)
	await shot("carte")
	await shut()
	await press_icon("reglages")
	await pause(0.7)
	await shot("reglages")
	var fps_was: int = Settings.get_v("fps")
	var fps_auto_was: bool = Settings.get_v("fps_auto")
	Settings.values.fps_auto = true
	for q in [0, 2, 1]:
		if int(Settings.get_v("quality")) == q:
			Settings.values.quality = 1 if q != 1 else 0      # déjà choisie sur ce téléphone : la toucher ne changerait rien
		await press_card_named("Qualite%d" % q)
		await pause(0.5)
		if q == 2 and Appareil.best() < 2:
			await press_text("Passer en Ultra")
			await pause(0.5)
		await check("qualite %s" % Settings.QUALITY_NAMES[q], int(Settings.get_v("quality")) == q)
		await check("tout est bien applique : %s" % [Settings.mismatch(get_viewport(), main.day.env, main.day.sun)], Settings.mismatch(get_viewport(), main.day.env, main.day.sun).is_empty())
		await check("les rayons de soleil sont pour l'Ultra", main.beams._beams.is_empty() == (q != 2))
		await check("l'economique vise 30 images, les autres 60", int(Settings.get_v("fps")) == (30 if q == 0 else 60))
		var cfg := ConfigFile.new()
		await check("le choix est deja enregistre", cfg.load(Settings.PATH) == OK and int(cfg.get_value("reglages", "quality")) == q)
	Settings.set_v("fps", fps_was)
	Settings.values.fps_auto = fps_auto_was
	await press_text("Confort")
	await pause(0.4)
	await shot("reglages_confort")
	await shut()
	main._go_back()
	await pause(0.5)
	await check("le bouton retour ouvre les reglages", main.panel is ReglagesPanel)
	main._go_back()
	await wait(playing, 4.0)


func e_nuit() -> void:
	Clock.hour = 21.7
	main.aubin.place_for_hour()
	var c: Dictionary = main.data.layout.camp
	main.player.teleport(Vector2(c.x + 0.6, c.z + 2.6), Vector2(-0.2, -1))
	main.cam.yaw = 0.5
	main.cam.snap()
	await pause(1.6)
	await shot("nuit_camp")
	main.player.teleport(Vector2(-7.0, 3.4), Vector2(-1, -0.8))
	main.cam.yaw = 0.75
	main.cam.snap()
	await pause(1.2)
	await shot("nuit_maison")
	Clock.hour = 10.0


func e_reprise() -> void:
	await wait(playing, 6.0)
	Jeu.add_item("etoile_de_mer", 2)
	var bag := JSON.stringify(Jeu.state.bag)
	var quest := Jeu.quest("pierre")
	main.player.teleport(Vector2(2.0, 6.0))
	main.save()
	main._back_to_title()
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 20.0)
	await pause(1.2)
	await shot("titre_continuer")
	await press_text("Solo")
	await check("on ouvre les yeux chez soi", await wait(func(): return main.inside and main.room.lieu.begins_with("maison"), 200.0))
	await wait(func(): return main.voile.is_open(), 6.0)
	await shot("reveil_chez_soi")
	await wait(playing, 20.0)
	await check("puis on sort devant sa maison", not main.inside and main.player.pos2().distance_to(main.batiments.threshold("maison")) < 1.6)
	await check("la partie reprend a l'identique", JSON.stringify(Jeu.state.bag) == bag and Jeu.quest("pierre") == quest)
	await shot("reprise")


# --- phase 4 : l'île vivante -----------------------------------------------------------------------------

func _start_state() -> void:
	## Entre directement en jeu avec l'état courant (sans rejouer la création du personnage).
	if main.panel:
		main.panel.queue_free()
		main.panel = null
	main.mode = Main.Mode.CINEMATIQUE
	await main._enter_play(true)
	await main._frames(3)
	main._start_controls()
	await wait(playing, 6.0)
	await pause(0.5)


func e_rues() -> void:
	## Une partie de la 0.9, d'avant les rues : chaque porte reçoit son allée, et rien de ce que le joueur a fait ne bouge.
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Jeu.state.name = "Mika"
	Jeu.state.look = Avatar.default_look()
	Jeu.state.eclats = Jeu.threshold(9) + 5
	for f in ["rencontre_aubin", "tutoriel"]:
		Jeu.state.flags[f] = true
	Jeu.state.day = 3
	Clock.hour = 9.5
	var w := Monde.nouveau(5, true)
	for b: String in Db.village_avant.batiments:
		var at: Array = Db.village_avant.batiments[b]
		w.batiments[b] = {"b": b, "x": at[0], "z": at[1], "r": at[2], "v": 1 if b == "cafe" else 0, "j": 0}
	for k: String in Db.village_avant.chemins:
		w.chemins[k] = int(Db.village_avant.chemins[k])
	w["plan"] = 1
	# ce que le joueur a fait
	var mine := [Monde.poser(w.poses, w, "banc", -14.0, 13.6, 0.0), Monde.poser(w.poses, w, "parcelle_2", -18.5, 13.5, 0.0), Monde.poser(w.poses, w, "piscine", 25.6, 12.2, 0.0), Monde.poser(w.poses, w, "pot_fleurs", 30.0, 5.4, 0.0)]
	w.champs[mine[1] + ":0"] = {"c": "carotte", "g": 1.0, "j": 2}
	w.batiments["chez_caramel"] = {"b": "chez_caramel", "x": 36.0, "z": -0.4, "r": 0.0, "v": 0, "j": 0}
	w.arbres["n900"] = {"t": "cerisier", "x": 18.4, "z": 13.0, "r": 0.0, "s": 1.0}
	for i in 5:
		w.chemins["%d,%d" % [150 + i, 187]] = 3
	Jeu.state.world = w
	var kept := {}
	for id: String in mine:
		kept[id] = w.poses[id].duplicate()
	var stood := {}
	for id: String in w.batiments:
		stood[id] = Vector2(w.batiments[id].x, w.batiments[id].z)
	await _start_state()
	await check("chaque porte a son allee %s" % [Voirie.lonely(main.world.data, Jeu.monde)], int(Jeu.monde.plan) == Village.PLAN and Voirie.lonely(main.world.data, Jeu.monde).is_empty())
	await pause(1.5)
	await check("on ne nous demande rien", not main.panel is Question)
	await check("aucun batiment n'a bouge", stood.keys().all(func(id: String) -> bool: return Village.A_L_EAU.has(id) or Vector2(Jeu.monde.batiments[id].x, Jeu.monde.batiments[id].z).distance_to(stood[id]) < 0.02))
	await check("tout est encore accessible", main.chantier.blocked_place() == "")
	await check("tous les magasins sont la, avec leur couleur", Village.missing(Jeu.monde).is_empty() and int(Jeu.monde.batiments.cafe.v) == 1)
	for id: String in kept:
		await check("rien n'a bouge : %s" % kept[id].i, ["i", "x", "z", "r"].all(func(f: String) -> bool: return Jeu.monde.poses.has(id) and Jeu.monde.poses[id][f] == kept[id][f]))
	await check("la carotte pousse toujours", Jeu.monde.champs.has(mine[1] + ":0"))
	await check("le chemin peint par le joueur aussi (%d points a lui)" % Voirie.own(Jeu.monde), int(Jeu.monde.chemins.get("152,187", -1)) == 3)
	await pause(1.0)
	await shot("rues_place")


func _carry(list: String, id: String, aim: Vector3, to: Vector2) -> String:
	## En mode construction : on amène la vue sur cet élément, on le touche du doigt, puis on touche l'endroit où l'on le veut, et l'on
	## valide avec le bouton vert. Rend « », ou ce qui n'a pas marché.
	var ch := main.chantier
	if not ch.ghost.is_empty():
		ch.drop_ghost()
	ch.focus.global_position = Vector3(aim.x, main.world.data.height(aim.x, aim.z), aim.z + 1.0)
	await pause(1.1)
	await tap(screen_of(aim))
	await pause(0.3)
	if ch.ghost.get("id", "") != id:
		return "touche, et c'est %s qui vient" % [ch.ghost.get("id", "rien")]
	ch.focus.global_position = Vector3(to.x, main.world.data.height(to.x, to.y), to.y + 1.0)
	await pause(1.1)
	await tap(screen_of(Vector3(to.x, maxf(0.0, main.world.data.height(to.x, to.y)), to.y)) + Vector2(0, 26))
	await pause(0.5)
	await wait(func(): return ch.ghost.ok, 3.0)      # un port cherche sa place le long de la côte, un bout de plage par image
	await pause(0.8)
	if not ch.ghost.ok:
		return "refus : " + String(ch.ghost.why)
	await press_node(ch.ui._ok)
	await pause(0.5)
	if not ch.ghost.is_empty():
		return "le bouton vert n'a pas pris (possible %s, « %s », fenetre %s, place %s)" % [ch.ghost.ok, ch.ghost.why, main.panel, Vector2(ch.ghost.x, ch.ghost.z)]
	return "" if ch._store(list).has(id) else "il a disparu"


func _street_gaps(id: String) -> void:
	## Pourquoi une rue s'arrête en route : le trajet à pied jusqu'à la rue la plus proche, et le sol de chaque point qui n'est pas un chemin.
	var D := main.world.data
	var W := Jeu.monde
	var door := Voirie.door_of(W.batiments[id])
	var net := Voirie.network(D, W)
	var goal := Vector2.INF
	for k in net.size():
		if net[k] == 1 and (goal == Vector2.INF or Voirie.pos(D, k).distance_to(door) < goal.distance_to(door)):
			goal = Voirie.pos(D, k)
	var way := main.walk.find_path(door, goal)
	var zones := {}
	var gaps := []
	var at := door
	for q in way:
		for s in maxi(1, ceili(at.distance_to(q) / 0.5)):
			var p := at.lerp(q, s / maxf(1.0, ceilf(at.distance_to(q) / 0.5)))
			var z := D.zone(p.x, p.y)
			zones[z] = int(zones.get(z, 0)) + 1
			if z != IslandData.Zone.CHEMIN and gaps.size() < 12 and (gaps.is_empty() or (gaps[-1][0] as Vector2).distance_to(p) > 2.0):
				gaps.append([p.snapped(Vector2(0.1, 0.1)), z, snappedf(D.height(p.x, p.y), 0.1)])
		at = q
	log_line("   porte %s, rue %s, trajet de %d points qui finit en %s ; sols %s ; trous %s" % [door, goal, way.size(), way[-1] if not way.is_empty() else "rien", zones, gaps])


func e_ports_partout() -> void:
	## 0.27 : chaque port, posé tout autour de l'île : sa rue le suit partout, on y va à pied, et l'on revient en arrière.
	await wait(playing, 6.0)
	Saison.force_meteo = "soleil"
	on_day(AVRIL, 11.0)
	var ch := main.chantier
	main.news.clear()
	await check("le mode construction s'ouvre", ch.open())
	await pause(0.5)
	var W := Jeu.monde
	var first := JSON.stringify([W.batiments, W.ponts, W.reperes, W.chemins], "", true)
	for id: String in ["ponton", "quai"]:
		var bad := []
		var done := 0
		for k in 14:
			var q := Vector2.from_angle(k * TAU / 14.0 + 0.1) * Vector2(62.0, 46.0)
			ch.pick("reperes", id)
			ch._move_to(q)
			ch.let_go()
			for t in 240:
				if ch.ghost.is_empty() or ch.ghost.ok:
					break
				await get_tree().process_frame
			if ch.ghost.is_empty() or not ch.ghost.ok:
				ch.drop_ghost()
				continue
			ch.confirm()
			await pause(0.15)
			done += 1
			var alone := Voirie.lonely(main.world.data, W)
			var cut := ch.blocked_place()
			if not alone.is_empty() or cut != "":
				bad.append([Places.at(id).snapped(Vector2(0.1, 0.1)), alone, cut])
				log_line("%s en %s : sans rue %s, coupe de %s ; porte %s" % [id, Places.at(id), alone, cut, Voirie.door_of(W.batiments[main.batiments.find(Places.DEDANS[id])])])
				if not alone.is_empty():
					_street_gaps(alone[0])
				if cut != "":
					var l := []
					for d in range(-10, 30):
						var q2 := Places.at(id, Vector2(0, d * 0.25))
						l.append("%.2f:%s%.2f/%.2f" % [d * 0.25, "X" if main.walk.blocked(q2, 0.15) else "", main.walk.height(q2.x, q2.y), main.world.data.height(q2.x, q2.y)])
					log_line("   sur %s, du pied au bout (x : bloque ; plancher / sol) : %s" % [id, " ".join(l)])
				await shot("port_%s_%d" % [id, k])
		await check("%s : pose a %d endroits, sa rue le suit partout %s" % [id, done, bad], done >= 4 and bad.is_empty())
		for k in Chantier.UNDO_MAX + 1:
			if ch._undo.is_empty():
				break
			ch.undo()
			await get_tree().process_frame
		await check("%s : tout annuler remet l'ile comme avant" % id, JSON.stringify([W.batiments, W.ponts, W.reperes, W.chemins], "", true) == first)
	ch.close()
	await wait(playing, 4.0)


func e_tout_bouge() -> void:
	## 0.27 : tout se déplace, au doigt : les boutiques, la mairie, la gare, le musée, les arbres, les rochers, les fleurs, le vieux pont,
	## la Pierre d'aube, la cabane des visiteurs et les deux ports, le long de la côte. Les chemins suivent, on annule, on recharge.
	await wait(playing, 6.0)
	Saison.force_meteo = "soleil"
	on_day(AVRIL, 11.0)
	var ch := main.chantier
	main.news.clear()
	await press_icon("construire")
	if not await check("le mode construction s'ouvre", await wait(func(): return ch.active, 4.0)):
		return
	await pause(1.2)
	var W := Jeu.monde
	var first := JSON.stringify([W.batiments, W.ponts, W.reperes, W.chemins], "", true)
	# --- les bâtiments
	var spot := {"boutique": Vector2(34.0, 12.0), "mairie": Vector2(-38.0, 8.0), "gare": Vector2(44.0, 6.0), "musee": Vector2(-46.0, -4.0), "cafe": Vector2(50.0, -4.0)}
	for b: String in spot:
		var id := main.batiments.find(b)
		var o: Dictionary = W.batiments[id]
		var was := Vector2(o.x, o.z)
		var door0 := main.batiments.threshold(b)
		var to := main.batiments.suggest(b, spot[b], float(o.r), true)
		var no := await _carry("batiments", id, main.batiments.nodes[id].at + Vector3(0, 1.7, 0), to)
		var now := Vector2(W.batiments[id].x, W.batiments[id].z)
		await check("%s : deplace de %.0f m %s" % [b, was.distance_to(now), no], no == "" and was.distance_to(now) > 6.0)
		await check("%s : son chemin l'a suivi, et l'on passe partout %s%s" % [b, Voirie.lonely(main.world.data, W), ch.blocked_place()], Voirie.lonely(main.world.data, W).is_empty() and ch.blocked_place() == "")
		await check("%s : sa porte aussi (%.0f m)" % [b, door0.distance_to(main.batiments.threshold(b))], door0.distance_to(main.batiments.threshold(b)) > 5.0 and not main.walk.blocked(main.batiments.threshold(b), 0.2))
		if b in ["boutique", "mairie"]:
			await shot("bouge_" + b)
	# --- la verdure et les rochers
	for l: Array in [["arbres", 1.5], ["rochers", 0.35], ["buissons", 0.35], ["fleurs", 0.18]]:
		var best := ""
		for k: String in W[l[0]]:
			var q := Vector2(W[l[0]][k].x, W[l[0]][k].z)
			var alone := main.world.data.height(q.x, q.y) > 0.4 and absf(q.x) < 60.0 and absf(q.y) < 26.0 and not main.batiments.covers(q.x, q.y, 4.0)
			for other: String in ["arbres", "rochers", "buissons", "fleurs", "poses"]:
				for k2: String in W[other]:
					if k2 != k and q.distance_to(Vector2(W[other][k2].x, W[other][k2].z)) < (2.6 if other != "poses" else 4.0):
						alone = false
			if alone and (best == "" or q.length() < Vector2(W[l[0]][best].x, W[l[0]][best].z).length()):
				best = k
		if best == "":
			log_line("%s : aucun n'est assez seul" % l[0])
			continue
		var p0 := Vector2(W[l[0]][best].x, W[l[0]][best].z)
		var to := p0
		for a in 24:
			var q := p0 + Vector2.from_angle(a * TAU / 24.0) * 3.2
			if main.world.data.unfit(q.x, q.y) == "" and not main.walk.blocked(q, 0.9):
				to = q
				break
		var no := await _carry(l[0], best, main.world.ground_pos(p0.x, p0.y) + Vector3(0, l[1], 0), to)
		await check("%s : se deplace au doigt %s" % [l[0], no], no == "" and p0.distance_to(Vector2(W[l[0]][best].x, W[l[0]][best].z)) > 1.0)
	# --- le vieux pont
	var b0: Dictionary = W.ponts.pont0.duplicate()
	await check("le vieux pont est la ou il etait (%s)" % [b0], absf(float(b0.x) - 8.4) < 0.1)
	var span := Vector2.INF
	for z in range(4, 30, 2):
		for x in range(-2, 14):
			var q := Vector2(x, z)
			if main.world.data.zone(x, z) == IslandData.Zone.EAU and q.distance_to(Vector2(b0.x, b0.z)) > 8.0 and span == Vector2.INF:
				if not main.terrain.find_crossing(q, float(b0.r)).is_empty():
					span = q
	log_line("nouvelle place du pont : %s" % span)
	if span != Vector2.INF:
		var no := await _carry("ponts", "pont0", Vector3(b0.x, 1.4, b0.z), span)
		await check("le vieux pont se deplace %s" % no, no == "" and Vector2(W.ponts.pont0.x, W.ponts.pont0.z).distance_to(Vector2(b0.x, b0.z)) > 4.0)
		await check("on passe toujours partout %s" % ch.blocked_place(), ch.blocked_place() == "")
		await shot("bouge_pont")
	# --- la Pierre d'aube, la cabane des visiteurs
	for id: String in ["pierre", "cabane"]:
		var o: Dictionary = Places.mark(id) if id == "pierre" else W.reperes.get("cabane", {})
		if o.is_empty():
			await check("%s : elle existe" % id, false)
			continue
		var p0 := Vector2(o.x, o.z)
		var to := Vector2.INF
		for ring in range(3, 14):
			for a in 20:
				var q := (p0 + Vector2.from_angle(a * TAU / 20.0) * ring).snapped(Vector2(0.25, 0.25))
				if to == Vector2.INF and main.world.data.unfit(q.x, q.y) == "" and main.world.data.slope(q.x, q.y) < 0.12 and main.walk.hit(q, Vector2(2.4, 2.6), 0.0) == WalkMap.NONE and main.walk.connected(main.batiments.threshold("maison"), q):
					to = q
		if to == Vector2.INF:
			log_line("%s : aucune place libre autour, sur cette ile-la" % id)
			continue
		var no := await _carry("reperes", id, main.world.ground_pos(p0.x, p0.y) + Vector3(0, 0.9, 0), to)
		await check("%s : se deplace %s" % [id, no], no == "" and p0.distance_to(Places.at(id)) > 1.5)
		await shot("bouge_" + id)
	# --- les deux ports, avec leur maison et leurs bateaux
	for id: String in ["ponton", "quai"]:
		var p0 := Places.at(id)
		var bid := ch._house_in(id)
		var h0 := Vector2(W.batiments[bid].x, W.batiments[bid].z)
		var aim := Vector2(44.0, 33.0) if id == "ponton" else Vector2(-50.0, 31.0)
		var q := Places.at(id, Vector2(0, 5) if id == "ponton" else Vector2(6, 0))
		var no := await _carry("reperes", id, Vector3(q.x, 0.9 if id == "ponton" else 1.3, q.y), aim)
		await check("%s : se deplace le long de la cote (%.0f m) %s" % [id, p0.distance_to(Places.at(id)), no], no == "" and p0.distance_to(Places.at(id)) > 12.0)
		await check("%s : sa maison le suit (%.0f m), son chemin aussi %s" % [id, h0.distance_to(Vector2(W.batiments[bid].x, W.batiments[bid].z)), Voirie.lonely(main.world.data, W)], h0.distance_to(Vector2(W.batiments[bid].x, W.batiments[bid].z)) > 12.0 and Voirie.lonely(main.world.data, W).is_empty() and ch._house_in(id) == bid)
		var foot := Places.at(id, Batiments.PORTS[id].pied)
		log_line("pied a %s : sable %.2f ; quai %.2f" % [foot, main.world.data.height(foot.x, foot.y), main.walk.floor_at(Places.at(id, Vector2(0, 2)).x, Places.at(id, Vector2(0, 2)).y)])
		await check("%s : on y va a pied %s" % [id, ch.blocked_place()], ch.blocked_place() == "" and main.walk.connected(main.batiments.threshold("maison"), Places.at(id, Vector2(0, 2) if id == "ponton" else Vector2.ZERO)))
		await pause(0.6)
		await shot("bouge_" + id)
	await check("le paquebot est le long du quai", Vector2(main.city.ship.get_meta("base").origin.x, main.city.ship.get_meta("base").origin.z).distance_to(Places.at("quai", Places.SHIP)) < 0.05)
	# --- annuler, tout, jusqu'au début
	var moved := JSON.stringify([W.batiments, W.ponts, W.reperes, W.chemins], "", true)
	var steps_ := 0
	while ch.can_undo() and steps_ < 40:
		ch.undo()
		steps_ += 1
		await get_tree().process_frame
	await check("annuler remet tout comme avant (%d pas)" % steps_, JSON.stringify([W.batiments, W.ponts, W.reperes, W.chemins], "", true) == first)
	await check("le quai et le ponton sont revenus", not Places.moved("quai") and not Places.moved("ponton") and Batiments.at_sea(Places.HUT))
	await pause(0.5)
	await shot("bouge_annule")
	# --- on recommence les deux ports, et l'on vit avec : marcher dessus, embarquer, pêcher, recharger
	for id: String in ["ponton", "quai"]:
		var q := Places.at(id, Vector2(0, 5) if id == "ponton" else Vector2(6, 0))
		var no := await _carry("reperes", id, Vector3(q.x, 0.9 if id == "ponton" else 1.3, q.y), Vector2(44.0, 33.0) if id == "ponton" else Vector2(-50.0, 31.0))
		await check("%s : encore une fois %s" % [id, no], no == "")
	await press_text("Terminer")
	await wait(playing, 5.0)
	for id: String in ["ponton", "quai"]:
		var foot := Places.at(id, Vector2(0, -1.3) if id == "ponton" else Places.FOOT)
		var far := Places.at(id, Vector2(0, 8.5) if id == "ponton" else Vector2(-3.0, 3.0))
		main.player.teleport(foot, (far - foot).normalized())
		main.cam.snap()
		await pause(0.3)
		var there := await go_near(far, 0.9, 16.0)
		await check("%s : on marche jusqu'au bout (a %.1f m)" % [id, main.player.pos2().distance_to(far)], there)
		await shot("bouge_sur_" + id)
	main.player.teleport(Places.at("quai", Places.GANGWAY + Vector2(0, -1.0)), Vector2(0, 1))
	await pause(0.5)
	await check("on peut embarquer sur le paquebot", await wait(func(): return main.current != null and main.current.kind == "paquebot", 3.0))
	main.player.teleport(Places.at("ponton", Vector2(-0.5, 9.6)), Vector2(-1, 0))
	await pause(0.5)
	await check("et prendre la mer sur le petit bateau", await wait(func(): return main.current != null and main.current.kind == "bateau", 3.0))
	Jeu.save_game()
	var kept := JSON.stringify([W.batiments, W.ponts, W.reperes], "", true)
	Jeu.load_game()
	await _start_state()
	var again := JSON.stringify([Jeu.monde.batiments, Jeu.monde.ponts, Jeu.monde.reperes], "", true)
	await check("tout est garde apres un redemarrage", JSON.stringify(JSON.parse_string(kept), "", true) == JSON.stringify(JSON.parse_string(again), "", true))
	await check("les ports sont rebatis la ou on les a mis", Places.moved("quai") and Places.moved("ponton") and main.walk.floor_at(Places.at("quai").x, Places.at("quai").y) > 0.9 and main.walk.floor_at(Places.at("ponton", Vector2(0, 5)).x, Places.at("ponton", Vector2(0, 5)).y) > 0.5)
	await check("et plus rien a l'ancienne place", main.walk.floor_at(Places.QUAY.x, Places.QUAY.y) < 0.9 and main.walk.floor_at(Places.PIER.x, Places.PIER.y + 6.0) < 0.5)
	log_line("avant : %d caracteres, apres : %d" % [first.length(), moved.length()])


func e_direct() -> void:
	## Partie normale déjà bien avancée : niveau 9, trois voisins installés, tous les outils.
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Jeu.state.name = "Mika"
	Jeu.state.look = Avatar.default_look().merged({"corps": "h", "skin": 3, "hair": 5, "hair_color": 4, "eye_color": 2}, true)
	Jeu.state.quests["pierre"] = "finie"
	Jeu.state.eclats = Jeu.threshold(9) + 5
	Jeu.state.songes = 900
	for t in ["hache", "pelle", "arrosoir", "canne", "pioche", "filet"]:
		Jeu.state.outils.append(t)
	for f in ["rencontre_aubin", "tutoriel"]:
		Jeu.state.flags[f] = true
	Jeu.state.friends["aubin"] = 44
	Jeu.state.day = 3
	Clock.hour = 9.5
	Jeu.state.pos = [-7.6, -0.4]
	await _start_state()
	await check("partie avancee chargee", playing() and Jeu.level() == 9)
	main.news.clear()
	await _camp_away()
	main.news.clear()


func e_vitrine() -> void:
	Vitrine.prepare()
	await _start_state()
	await check("ile vitrine chargee : %d batiments, %d habitants" % [Jeu.monde.batiments.size(), main.folk.all.size()], Jeu.monde.batiments.size() == 34 and main.folk.all.size() == 16)
	await pause(1.0)
	await shot("vitrine")


func e_vitrine_nord() -> void:
	## 0.27 : sur l'île terminée, les terres neuves sont aménagées elles aussi, et l'on va partout à pied.
	for v: Array in [["promenade", Vector2(-20.0, -50.2), 1.2, 12.0], ["lac", Vector2(-30.5, -48.8), 0.0, 13.0], ["verger", Vector2(-52.4, -40.4), 1.57, 13.0], ["foot", Vector2(-7.3, -53.2), 0.0, 14.0], ["fleurs", Vector2(13.3, -54.8), 0.0, 13.0], ["clairiere", Vector2(49.6, -55.4), 0.3, 12.0],
			["plage", Vector2(28.0, -65.0), 0.2, 12.0], ["jardin", Vector2(64.6, -39.4), 0.0, 12.0], ["cote_est", Vector2(83.0, -11.8), -1.57, 12.0], ["cote_ouest", Vector2(-82.0, -11.8), 1.57, 12.0]]:
		await check("%s : on y va a pied" % v[0], _reached(v[1]))
		await view(main.walk.nearest_free(v[1]), v[2], v[3], 0.44)
		await shot("vitrine_" + v[0])


func e_plaines() -> void:
	## 0.25 : une partie de la 0.24, avec un banc et un aéroport sur la côte nord d'alors, s'ouvre sur l'île d'aujourd'hui : rien ne manque,
	## l'aéroport a suivi la côte, on va sur les deux plaines à pied, on y pose et on y bâtit.
	await wait(playing, 8.0)
	on_day(AVRIL + 1, 11.0)
	Jeu.state.eclats = Jeu.threshold(26)
	Jeu.state.songes = 20000
	Jeu.set_flag("rencontre_neree")
	Jeu.set_flag("saut_du_bateau")
	Jeu.state["vehicules"] = {"a": {"bateau": 1, "velo": 1}, "choix": "velo"}
	var w: Dictionary = Jeu.monde
	Ancien.cadre(w)
	w.erase("nord")
	Ancien.pousses(w, "avant3")
	Monde.poser(w.poses, w, "banc", -47.0, -15.5, 0.0)
	w.batiments["aeroport"] = {"b": "aeroport", "x": -50.0, "z": -27.0, "r": 30.0, "g": [-46.6, -18.4], "v": 0, "j": 0}
	await _reopened("plaines", w.duplicate(true), "Deux plaines de plus")
	w = Jeu.monde
	var air: Dictionary = w.batiments.aeroport
	await check("l'aeroport a suivi la cote (%.0f m, en %.1f %.1f)" % [Vector2(air.x, air.z).distance_to(Vector2(-50, -27)), air.x, air.z], Vector2(air.x, air.z).distance_to(Vector2(-50, -27)) > 3.0)
	await check("il flotte, tout entier", main.batiments._floats("aeroport", Vector2(air.x, air.z), deg_to_rad(air.r)))      # l'avion-école est déjà garé dessus : « check » le verrait
	var foot := Vector2(air.g[0], air.g[1])
	await view(foot + (foot - Vector2(air.x, air.z)).normalized() * 3.0, atan2(foot.x - air.x, foot.y - air.z), 15.0, 0.5)
	await shot("plaines_aeroport")
	await check("on y entre a pied", _reached(main.batiments.threshold("aeroport")))
	# à pied, depuis la place du village
	for p: Array in [["ouest", Vector2(-46.0, -22.0), Vector2(-14.0, -1.0), 0.5], ["est", Vector2(47.0, -23.0), Vector2(20.0, -4.0), -0.5]]:
		main.player.teleport(main.walk.nearest_free(p[2]), Vector2(0, -1))
		main.cam.yaw = p[3]
		main.cam.snap()
		await pause(0.3)
		await check("plaine de l'%s : on y va a pied" % p[0], await go_near(p[1], 1.2, 60.0))
		await check("plaine de l'%s : de l'herbe seche" % p[0], main.data.zone(main.player.pos2().x, main.player.pos2().y) == IslandData.Zone.HERBE)
		main.cam.dist = 13.0
		main.cam.pitch = 0.42
		await pause(0.8)
		await shot("plaine_" + p[0])
	await view(Vector2(-46.5, -21.0), 0.0, 13.0, 0.5)
	await check("un banc se pose sur la plaine", _place_out("banc", Vector2(-46.0, -23.0)) != "")
	await _raise_there("plaines", Vector2(46.0, -26.0))


func _reopened(tag: String, had: Dictionary, letter: String) -> void:
	## Rouvre une partie d'une ancienne version : rien n'a bougé, rien n'a disparu, et Aubin raconte ce qui est nouveau.
	Jeu.state = Jeu._migrate(Jeu.state.duplicate(true))
	Jeu.state.pos = [-7.6, -0.4]
	await _start_state()
	await pause(1.5)
	await shot(tag + "_annonce")
	var w: Dictionary = Jeu.monde
	var gone := []
	for s: String in ["arbres", "buissons", "rochers", "fleurs", "poses", "ponts", "batiments"]:
		for id: String in had[s]:
			var at := Vector2(had[s][id].x, had[s][id].z)
			if not w[s].has(id) and s in Village.VERT and not id.contains("n") and range(9).any(func(k: int) -> bool:
				var q := at + (Vector2.from_angle(k * TAU / 8.0) * 1.1 if k < 8 else Vector2.ZERO)
				return main.data.zone(q.x, q.y) == IslandData.Zone.CHEMIN):
				continue                     # il poussait tout seul, là où passe l'allée qui suit l'aéroport : il est dans la réserve
			if not w[s].has(id) or id != "aeroport" and (w[s][id].x != had[s][id].x or w[s][id].z != had[s][id].z):
				gone.append(s + " " + id)
	# les cases gardent leur place dans le monde, même si leur numéro a changé
	var off := (main.data.n - Monde.ANCIEN) / 2
	for s: String in ["relief", "eau"]:
		for k: String in had[s]:
			if w[s].get("%d,%d" % [int(k.get_slice(",", 0)) + off, int(k.get_slice(",", 1)) + off]) != had[s][k]:
				gone.append(s + " " + k)
	await check("rien n'a bouge, rien n'a disparu %s" % str(gone.slice(0, 4)), gone.is_empty())
	await check("Aubin l'ecrit", Jeu.state.courrier.any(func(l: Dictionary) -> bool: return l.titre == letter))


func _raise_there(tag: String, at: Vector2) -> void:
	## Un vrai chantier à cet endroit, du choix de la place au bâtiment ouvert.
	await view(at + Vector2(0, 6.0), 0.0, 13.0, 0.5)
	for m: String in Db.batiments.remise.mat:
		Jeu.add_stock(m, int(Db.batiments.remise.mat[m]))
	Ouvrages.pace = 0.002
	var c := main.batiments.suggest("remise", at, 0.0)
	await check("la mairie accepte cet endroit (%.0f, %.0f)" % [c.x, c.y], main.batiments.check("remise", c.x, c.y, 0.0) == "" and c.distance_to(at) < 12.0)
	if await check("le mode construction s'ouvre", main.chantier.open("batiment")):
		main.chantier.start_building("remise")
		main.chantier._move_to(c)
		await pause(0.5)
		await shot(tag + "_pose")
		await check("l'endroit convient %s" % main.chantier.ghost.get("why", ""), main.chantier.ghost.get("ok", false))
		main.chantier.confirm()
		await pause(0.3)
		main.chantier.close()
		await wait(playing, 8.0)
	await check("bati", await wait(func(): return main.batiments.opened("remise") and not main.batiments.nodes.remise.work, 20.0))
	Ouvrages.pace = 1.0
	await view(c + Vector2(2.0, 7.0), 0.25, 14.0, 0.45)
	await shot(tag + "_batiment")


const NORD := [
	## Les terres de la 0.27 : nom, endroit, d'où regarder, distance, hauteur du regard.
	["prairie", Vector2(2.0, -54.0), 0.0, 15.0, 0.40], ["prairie_ouest", Vector2(-50.0, -47.0), 0.7, 15.0, 0.42], ["prairie_est", Vector2(37.0, -50.0), -0.6, 15.0, 0.42],
	["lac", Vector2(-31.0, -50.6), 0.0, 13.0, 0.46], ["bois", Vector2(46.0, -53.0), 0.3, 13.0, 0.40], ["plage_nord", Vector2(26.0, -68.0), 2.6, 15.0, 0.44], ["falaise", Vector2(8.0, -45.0), 3.1, 16.0, 0.34],
	["cote_est", Vector2(80.0, -12.0), 1.2, 15.0, 0.44], ["cote_ouest", Vector2(-80.0, -12.0), -1.2, 15.0, 0.44], ["ancien_rivage", Vector2(60.0, -31.0), 0.8, 15.0, 0.44]]


func e_vue_partout() -> void:
	## En construction, un doigt qui glisse amène la vue d'un bout à l'autre de l'île : jusqu'aux terres du nord, et jusqu'aux deux côtes.
	await wait(playing, 6.0)
	Saison.force_meteo = "soleil"
	main.news.clear()
	var ch := main.chantier
	await press_icon("construire")
	if not await check("le mode construction s'ouvre", await wait(func(): return ch.active, 4.0)):
		return
	await pause(1.0)
	main.cam.yaw = 0.0
	main.cam.zoom_by(4.0)                # de haut, comme on le fait pour traverser l'île
	main.cam.snap()
	var s := main.get_viewport().get_visible_rect().size
	var mid := Vector2(s.x * 0.5, s.y * 0.44)
	var at := func() -> Vector2: return Vector2(ch.focus.global_position.x, ch.focus.global_position.z)
	for d: Array in [["au nord", Vector2(0, 120), func() -> bool: return at.call().y < -72.0], ["a l'ouest", Vector2(300, 0), func() -> bool: return at.call().x < -91.0],
			["a l'est", Vector2(-300, 0), func() -> bool: return at.call().x > 91.0], ["au sud", Vector2(0, -120), func() -> bool: return at.call().y > 42.0]]:
		for k in 150:
			if (d[2] as Callable).call():
				break
			await drag(mid - (d[1] as Vector2) * 0.5, mid + (d[1] as Vector2) * 0.5, 0.0, 0, 5)
		await check("un doigt amene la vue tout %s (%s)" % [d[0], at.call()], (d[2] as Callable).call() as bool)
	# et l'on y pose quelque chose, au doigt, tout au nord
	Jeu.add_stock("banc", 1)
	var goal := Vector2.INF
	for x in range(-50, 50, 4):
		var q := Vector2(x, -60.0)
		if goal == Vector2.INF and main.data.zone(q.x, q.y) == IslandData.Zone.HERBE and not main.walk.blocked(q, 1.2) and main.data.slope(q.x, q.y) < 0.15:
			goal = q
	ch.focus.global_position = Vector3(goal.x, main.data.height(goal.x, goal.y), goal.y)
	main.cam.zoom_by(0.5)
	await pause(1.0)
	var n0: int = main.outside.store.size()
	ch.start("banc")
	await tap(screen_of(main.world.ground_pos(goal.x, goal.y)) + Vector2(0, 26))
	await pause(0.6)
	await press_node(ch.ui._ok)
	await pause(0.5)
	await check("un banc se pose au nord, au doigt (%s)" % goal, main.outside.store.size() == n0 + 1)
	await shot("vue_nord")
	if not ch.ghost.is_empty():
		ch.drop_ghost()
	await press_text("Terminer")
	await wait(playing, 6.0)
	Saison.force_meteo = ""


func e_prairie() -> void:
	## 0.27 : une partie de la 0.26 s'ouvre sur l'île agrandie : la grande prairie derrière la falaise, son lac, son bois, et deux côtes plus larges.
	## Rien n'a bougé ; on y va à pied, on y pêche, on y pose, on y bâtit, on la voit sur la carte, et le bateau en fait le tour.
	await wait(playing, 8.0)
	on_day(AVRIL + 1, 11.0)
	Jeu.state.eclats = Jeu.threshold(26)
	Jeu.state.songes = 20000
	Jeu.set_flag("rencontre_neree")
	Jeu.set_flag("saut_du_bateau")
	Jeu.state["vehicules"] = {"a": {"bateau": 1, "velo": 1}, "choix": "velo"}
	if "canne" not in Jeu.state.outils:
		Jeu.state.outils.append("canne")
	var w: Dictionary = Jeu.monde
	Ancien.cadre(w)
	Monde.poser(w.poses, w, "banc", -46.0, -23.0, 0.0)
	w.relief["64,120"] = 45                # une petite butte sur la plaine de l'ouest, telle que la 0.26 la gardait
	w.relief["65,120"] = 45
	w.batiments["aeroport"] = {"b": "aeroport", "x": 62.0, "z": -44.5, "r": 340.0, "v": 0, "j": 0}
	Navigation.store().ou = [-62.0, -42.0, 0.0]      # et le bateau laissé là où il y a maintenant de l'herbe
	await _reopened("prairie", w.duplicate(true), "Derrière la falaise")
	w = Jeu.monde
	var air: Dictionary = w.batiments.aeroport
	await check("l'aeroport flotte toujours (en %.1f %.1f)" % [air.x, air.z], main.batiments._floats("aeroport", Vector2(air.x, air.z), deg_to_rad(air.r)))
	await check("on y entre a pied", _reached(main.batiments.threshold("aeroport")))
	var boat: Vector2 = main.sea.where()[0]
	await check("le bateau est a l'eau (%s)" % boat, Navigation.deep(main.walk, boat, 0.4))
	# à pied, du village à la prairie, par les deux côtés de la falaise
	for p: Array in [["ouest", Vector2(-14.0, -1.0), Vector2(-46.0, -48.0), 0.5], ["est", Vector2(20.0, -4.0), Vector2(44.0, -47.0), -0.5]]:
		main.player.teleport(main.walk.nearest_free(p[1]), Vector2(0, -1))
		main.cam.yaw = p[3]
		main.cam.snap()
		await pause(0.3)
		await check("par l'%s : on y va a pied" % p[0], await go_near(p[2], 1.2, 90.0))
		await check("par l'%s : de l'herbe seche" % p[0], main.data.zone(main.player.pos2().x, main.player.pos2().y) == IslandData.Zone.HERBE)
	await check("derriere la falaise, d'un bout a l'autre", await go_near(Vector2(-46.0, -46.0), 1.2, 90.0))
	for v: Array in NORD:
		await view(main.walk.nearest_free(v[1]), v[2], v[3], v[4])
		await shot("nord_" + v[0])
	# le lac : on y pêche, et l'on y boit
	await check("au bord du lac", await go_near(Vector2(-31.0, -50.6), 1.5, 40.0))
	await check("on peut y pecher", await wait(func(): return main.fishing.water != null, 6.0))
	await check("un banc se pose au bord du lac", _place_out("banc", Vector2(-24.0, -50.0)) != "")
	await _raise_there("prairie", Vector2(16.0, -54.0))
	main._open_panel(CartePanel.new())
	await pause(0.9)
	await shot("prairie_carte")
	await shut()
	await wait(playing, 6.0)
	# le tour en bateau, entre la côte et les îlots
	var S := main.sea
	main.player.teleport(Vector2(main.places.pier.x, main.places.pier.y) + Vector2(-0.2, 9.2), Vector2(-1, 0.3))
	await wait(func(): return main.current == S._boat_i, 8.0)
	await steady()
	await act()
	if await check("a bord", await wait(func(): return main.player.floats() and playing(), 10.0)):
		for q: Vector2 in [Vector2(-14, 60), Vector2(-40, 52), Vector2(-76, 40), Vector2(-101, 12), Vector2(-104, -20), Vector2(-96, -54), Vector2(-82, -74), Vector2(-62, -79), Vector2(-34, -86), Vector2(0, -86), Vector2(34, -86), Vector2(62, -79), Vector2(84, -74), Vector2(109, -62), Vector2(109, -32), Vector2(104, -12), Vector2(101, 12), Vector2(76, 40), Vector2(36, 54), Vector2(2, 56)]:
			if not await check("en bateau par %.0f, %.0f" % [q.x, q.y], await sail_to(q, 3.5, 40.0)):
				break
			if q.x in [-96.0, -34.0, 34.0, 109.0]:
				main.cam.yaw = atan2(q.x, q.y + 14.0)
				main.cam.pitch = 0.5
				main.cam.dist = 16.0
				await pause(0.5)
				await shot("prairie_mer_%d" % int(q.x))
		# le tour fini, on descend au ponton : la suite se passe à terre
		var pier: Vector2 = main.places.pier
		await _float_at(pier + Vector2(-5.5, 15.0), Vector2(0.4, -1))
		await sail_to(pier + Vector2(-2.6, 10.4), 0.9, 15.0)
		await check("« Amarrer au ponton »", await wait(func(): return S._land.enabled and S._land.label == "Amarrer au ponton", 6.0))
		await steady()
		await act()
		await check("de retour sur les planches", await wait(func(): return playing() and not main.player.floats(), 10.0))


func _reached(p: Vector2) -> bool:
	var way := main.walk.find_path(main.player.pos2(), p)
	return not way.is_empty() and way[-1].distance_to(p) < 0.6


func view(at: Vector2, yaw: float, dist := 13.0, pitch := 0.42) -> void:
	main.player.teleport(at, Vector2(sin(yaw), cos(yaw)))
	main.cam.yaw = yaw
	main.cam.pitch = pitch
	main.cam.dist = dist
	main.cam.snap()
	await pause(0.5)


func e_meubles() -> void:
	## Un grand meuble entre la caméra et le joueur reste plein : on passe derrière. Collé à l'objectif, il s'efface en entier.
	var poses: Poses = main.outside
	var seen := {}
	for id: String in poses.store.keys():
		var p: Dictionary = poses.store[id]
		var it: Dictionary = Db.items[p.i]
		if float(it.h) < 1.25 or seen.has(p.i) or seen.size() >= 9:
			continue
		for a in 8:
			var d := Vector2.from_angle(a * TAU / 8.0)
			var at := Vector2(p.x, p.z) - d * 1.5
			if main.walk.blocked(at, 0.3) or main.batiments.nodes.values().any(func(b: Dictionary) -> bool: return b.has("masse") and Vector2(b.at.x, b.at.z).distance_to(at) < 7.0):
				continue
			seen[p.i] = true
			await view(at, atan2(d.x, d.y), 6.0, 0.16)
			var lot: Lots.Lot = poses._e[id].lot
			await check("%s devant le joueur : plein" % p.i, lot.node.material_override == lot.base)
			await shot("devant_" + p.i)
			break
	await check("des grands meubles ont ete essayes (%d)" % seen.size(), seen.size() >= 5)
	# derrière chaque bâtiment, la caméra passe au-dessus du toit : ni dedans, ni le nez contre lui
	var n := 0
	for id: String in main.batiments.nodes:
		var r: Dictionary = main.batiments.nodes[id]
		if r.get("masse", {}).is_empty() or n >= 8:
			continue
		var back := Batiments.local2(Vector2(r.at.x, r.at.z), r.yaw, 0.0, -Batiments.half_of(r.b).y - 0.8)
		if main.walk.blocked(back, 0.3) or main.data.height(back.x, back.y) < 0.1:
			continue
		n += 1
		await view(back, r.yaw, CameraRig.WALK)
		await pause(0.8)
		var e := main.cam.cam.global_position
		await check("derriere %s : la camera n'est pas dedans" % r.b, not Batiments.holds(r.masse, e))
		await shot("derriere_" + String(r.b))
	await check("des batiments ont ete contournes (%d)" % n, n >= 4)


func e_foule() -> void:
	## Aubin et les cinq villageois en cercle autour du joueur : pendant un dialogue, personne ne passe devant la caméra, puis chacun
	## réapparaît. Les marchands n'en sont pas : ils restent dans leur magasin.
	_sky(AVRIL, "soleil", 18.0)
	main.folk.place_all()
	await pause(0.5)
	var crowd: Array = main.folk.all.values().filter(func(v: Villager) -> bool: return v.id == "aubin" or Residents.is_one(v.id))
	var c := Vector2(main.walk.nearest_free(main.batiments.threshold("mairie") + Vector2(0, 4.5)))
	var hidden := 0
	for v: Villager in crowd:
		for k in crowd.size():
			var d := Vector2.from_angle(TAU * k / crowd.size())
			(crowd[k] as Villager).force_near(Vector2(main.walk.nearest_free(c + d * 1.5)), -d)
		main.player.teleport(c, (v.pos2() - c).normalized())
		main._talk(v)
		await wait(func(): return main.box.is_open(), 5.0)
		await pause(0.5)
		var eye := main.cam.cam.global_position
		var faces := [main.player.global_position, v.global_position]
		var still := main.folk.all.values().filter(func(w: Villager) -> bool: return w != v and w.visible and w.rig.visible and CameraRig.blocks(w.global_position, eye, faces))
		hidden += main.folk.all.values().filter(func(w: Villager) -> bool: return w.aside).size()
		await check("dialogue avec %s : personne devant la camera" % v.id, main.talk_with == v and still.is_empty())
		await shot("foule_" + v.id)
		await talk_through([], 14)
		await wait(playing, 6.0)
		await pause(0.8)
		await check("apres le dialogue, tout le monde est la", main.folk.all.values().all(func(w: Villager) -> bool: return not w.aside))
	await check("toute la foule (%d), %d fois quelqu'un s'est ecarte" % [crowd.size(), hidden], crowd.size() >= 4 and hidden > 0)
	main.folk.place_all()


func e_adaptation() -> void:
	## Un téléphone qui ne suit pas : le jeu s'allège tout seul, cran par cran, et chaque chose garde une ombre à son pied.
	var keep := {}
	for k in ["quality", "quality_auto", "fps", "fps_auto", "shadows", "shadows_auto"]:
		keep[k] = Settings.get_v(k)
	for k: Array in [["quality_auto", true], ["fps_auto", true], ["shadows_auto", true], ["quality", 1], ["fps", 60], ["shadows", true]]:
		Settings.set_v(k[0], k[1])
	var slow := func(fps: float, seconds: float) -> void:
		main._fps_acc = 0.0
		main._fps_n = 0
		for k in ceili(seconds * fps) + 1:
			main._watch_fps(1.0 / fps)
	slow.call(58.0, 40.0)
	await check("un telephone a l'aise garde ses reglages", Settings.get_v("quality") == 1 and Settings.get_v("fps") == 60)
	slow.call(25.0, 4.0)
	await check("a 25 images par seconde, on allege d'abord, sans toucher aux reglages (%d)" % Settings.allege.level, Settings.allege.level == Allege.MAX and Settings.get_v("quality") == 1)
	slow.call(25.0, 9.1)
	await check("si cela ne suffit pas, on passe en Economique, a 30 images regulieres", Settings.get_v("quality") == 0 and Settings.get_v("fps") == 30 and Settings.get_v("shadows"))
	slow.call(25.0, 30.0)
	await check("25 sur 30 : c'est assez, les ombres restent", Settings.get_v("shadows"))
	slow.call(18.0, 19.0)
	await check("a 18, les ombres sont simplifiees", not Settings.get_v("shadows") and main.spots.on)
	await pause(1.0)
	await check("chaque chose garde une tache a son pied, les personnages aussi", main.spots._tex != null and main.spots._mm.visible_instance_count > 0)
	var t0 := Time.get_ticks_usec()
	main.spots.draw_ground()
	var first := (Time.get_ticks_usec() - t0) / 1000.0
	log_line("image des taches refaite en %.1f ms" % first)
	await check("refaire les taches de toute l'ile reste bref", first < 60.0 or OS.has_feature("essai"))
	await view(Vector2(-7, 10), 4.7, 7.0, 0.5)
	await shot("ombres_simplifiees")
	Settings.choose("shadows", true)
	slow.call(18.0, 40.0)
	await check("le joueur les remet : le jeu n'y touche plus", Settings.get_v("shadows") and not main.spots.on)
	for k: String in keep:
		Settings.set_v(k, keep[k])
	Settings.allege.reset()
	Settings.apply_relief(get_viewport())
	await pause(0.3)


func e_fond() -> void:
	## Dans une grande pièce, caméra levée et tournée : le fond étoilé n'a pas de bord.
	for w: String in ["mairie", "musee", "salle_fetes"]:
		main._enter_room_now(w)
		await pause(0.4)
		for v in [[0.6, 1.1], [-0.6, 0.9], [0.0, 0.3]]:
			main.cam.yaw = v[0]
			main.cam.pitch = v[1]
			main.cam.dist = 9.0
			main.cam.snap()
			await pause(0.4)
			await shot("fond_%s_%d" % [w, int(v[1] * 10)])
	main._leave_room_now()
	await pause(0.4)


func e_village() -> void:
	## Vues du village terminé, à l'aube, le jour et la nuit.
	for v in [["mairie", Vector2(-3.4, 4.5), 0.0], ["boutique", Vector2(-9.0, 9.0), -1.4], ["jardinerie", Vector2(-10.0, 10.5), 1.4], ["musee", Vector2(13.4, 21.5), -0.45], ["plage", Vector2(-9.0, 26.0), 0.5], ["gare", Vector2(14.0, -21.0), 0.1], ["kiosque", Vector2(26.0, 24.0), 0.2], ["loisirs", Vector2(23.0, 4.5), -1.3]]:
		await view(v[1], v[2])
		await shot("village_" + v[0])
	Clock.hour = 21.6
	main.folk.place_all()
	await view(Vector2(-3.4, 4.5), 0.0)
	await pause(0.8)
	await shot("village_nuit_mairie")
	await view(Vector2(-9.0, 12.0), -1.2)
	await shot("village_nuit_rue")
	Clock.hour = 10.0
	main.folk.place_all()


func _sky(day: int, weather: String, hour := 11.0) -> void:
	on_day(day, hour)
	Saison.force_meteo = weather
	main.meteo._first = true
	main.meteo.refresh()
	main.nature.renew()
	main.garden.refresh_all()
	main.folk.dress()
	main.day.apply(Clock.hour)


func e_saisons() -> void:
	## Les quatre saisons puis chaque temps, au même endroit.
	for s in [[LUNDIS.printemps, "soleil", "printemps"], [LUNDIS.ete, "soleil", "ete"], [LUNDIS.automne, "soleil", "automne"], [LUNDIS.hiver, "neige", "hiver"]]:
		_sky(s[0], s[1])
		await view(Vector2(-6.0, 6.0), 0.55, 12.0)
		await pause(0.9)
		await shot("saison_" + s[2])
	for w in [[LUNDIS.printemps, "pluie", 14.0], [LUNDIS.ete, "orage", 16.0], [LUNDIS.automne, "brouillard", 8.0], [LUNDIS.automne, "vent", 15.0], [LUNDIS.printemps, "nuages", 13.0], [LUNDIS.hiver, "soleil", 21.6], [LUNDIS.automne, "soleil", 19.0]]:
		_sky(w[0], w[1], w[2])
		await view(Vector2(-6.0, 6.0), 0.55, 10.0, 0.34)
		await pause(1.0)
		await shot("temps_%s_%d" % [w[1], int(w[2])])
	Saison.force_meteo = ""
	_sky(AVRIL, "")
	await pause(0.3)


func e_voisins() -> void:
	## Grisou se promène près de sa boutique, déjà ouverte : on fait sa connaissance, puis on entre chez lui.
	await wait(playing, 6.0)
	Clock.hour = 13.0
	main.folk.place_all()
	await check("tous les commercants sont installes", Habitants.order().all(func(w: String) -> bool: return Habitants.state(w) == "installe" and main.folk.all.has(w)))
	await check("tous les magasins sont ouverts", Village.PLACES.keys().all(func(b: String) -> bool: return main.batiments.opened(b)))
	var g: Voisin = main.folk.all.grisou
	g._appear()
	g.force_near(Vector2(main.walk.nearest_free(main.batiments.threshold("boutique") + Vector2(-2.0, 1.0))), Vector2(0.2, 1.0))
	main.player.teleport(Vector2(main.walk.nearest_free(g.pos2() + Vector2(0.6, 1.4))))
	main.player.face_toward(g.global_position)
	await pause(0.7)
	await catch_up(g)
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await pause(1.0)
	await shot("grisou_rencontre")
	await talk_through()
	await wait(playing, 5.0)
	await check("rencontre avec Grisou", Jeu.flag("rencontre_grisou"))
	Clock.hour = 10.5
	main.folk.place_all()
	main._knock("boutique")
	await wait(func(): return main.inside and playing(), 8.0)
	await pause(0.6)
	await shot("chez_grisou")
	log_line("grisou : %s visible=%s rig=%s parent=%s mode=%s anim=%s" % [g.global_position, g.is_visible_in_tree(), g.rig.is_visible_in_tree(), g.get_parent().name, g.mode, g.rig.anim.current_animation])
	await check("Grisou est derriere son comptoir", main.folk.inside_who == g and g.global_position.x > 500.0)
	await go_near(g.inter.stand, 0.5)
	main.player.face_toward(g.global_position)
	await wait(func(): return main.current != null and main.current.kind == "habitant", 3.0)
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await pause(0.9)
	await shot("chez_grisou_dialogue")
	await talk_through(["À bientôt"])
	await wait(playing, 5.0)
	main._go_out()
	await wait(func(): return not main.inside and playing(), 8.0)
	await check("il retourne a ses occupations", main.folk.inside_who == null and g.global_position.x < 200.0)


func e_marchands() -> void:
	## Le soir, chaque marchand ferme et rentre à la pension. Le matin il revient ouvrir ; les jours de marché, il vend dehors.
	await wait(playing, 6.0)
	for w: String in Habitants.order():
		Jeu.set_flag("rencontre_" + w)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(12))
	var st := main.stalls
	var g: Voisin = main.folk.all.grisou
	await check("la pension est construite", st.lodged() and Village.PLACES.has("pension"))
	# --- un mardi soir
	on_day(AVRIL + 1, 21.9)
	st.clear()
	st.world_ready()
	await check("avant 22 h, Grisou tient sa boutique", st.place_of("grisou") == "boutique" and g.away)
	var d := main.batiments.threshold("boutique")
	main.player.teleport(d + Vector2(2.6, 3.0), Vector2(-0.6, -0.8))
	Clock.hour = 22.0
	await check("a 22 h, il sort et ferme", await wait(func(): return st.home("grisou") and not g.away and g.pos2().distance_to(d) < 6.0, 8.0))
	await pause(0.8)
	await shot("marchand_ferme")
	await check("il rentre a la pension a pied", await wait(func(): return g.away and st.place_of("grisou") == "pension", 200.0) and g.door().distance_to(main.batiments.threshold("pension")) < 0.1)
	main._knock("boutique")
	await wait(func(): return main.box.is_open(), 4.0)
	await check("porte close : la boutique est vide", main.box.is_open() and not main.inside)
	await shot("boutique_fermee")
	await talk_through()
	await wait(playing, 6.0)
	# --- la salle commune, et le registre
	main._knock("pension")
	await check("la maison des marchands reste ouverte", await wait(func(): return main.inside and playing(), 20.0))
	await pause(0.8)
	await shot("pension_soir")
	await check("les marchands s'y retrouvent (%d)" % main.folk.guests.size(), main.folk.guests.size() >= 4)
	var book: Interactable = null
	for i: Interactable in main.room.inter.all():
		if i.kind == "registre_marchands":
			book = i
	if await check("un registre a l'accueil", book != null):
		main.player.teleport(book.stand, (Vector2(book.pos.x, book.pos.z) - book.stand).normalized())
		await wait(func(): return main.current == book, 3.0)
		await check("a portee de main", main.current == book)
		await act()
		await check("la liste des marchands", await wait(func(): return main.panel is RegistrePanel, 4.0))
		await pause(0.5)
		await shot("pension_registre")
		await check("on n'y reveille personne", button(func(b): return b.text.begins_with("Sonner")) == null)
		await shut()
	await leave_shop()
	# --- mercredi, huit heures : le marché
	on_day(AVRIL + 2, 7.9)
	st.clear()
	st.world_ready()
	await check("avant 8 h, pas encore d'etal", st.stalls.is_empty() and st.home("grisou"))
	var p := main.batiments.threshold("pension")
	main.player.teleport(p + Vector2(2.4, 2.4), Vector2(-0.6, -0.8))
	Clock.hour = 8.0
	await check("a 8 h, huit etals", await wait(func(): return st.stalls.size() == Marchands.BOUTIQUES.size(), 6.0))
	await wait(func(): return not g.away, 6.0)
	await shot("marchands_partent")
	await check("Grisou va derriere son etal", await wait(func(): return st.place_of("grisou") == "etal" and g.pos2().distance_to(st.stalls.boutique.dos) < 0.8, 200.0) and not g.away)
	var stuck := []
	for b: String in Village.PLACES:
		var t := main.batiments.threshold(b)
		if t != Vector2.INF and main.walk.find_path(p, t).is_empty() and main.walk.blocked(t, 0.25):
			stuck.append(b)
	await check("aucune porte n'est bouchee (%s)" % [stuck], stuck.is_empty())
	var s: Dictionary = st.stalls.boutique
	var f := Vector2(sin(s.yaw), cos(s.yaw))
	main.player.teleport(s.c + f * 1.25, -f)
	await wait(func(): return main.current == s.i, 4.0)
	await check("on peut acheter dehors", main.current == s.i)
	await pause(0.6)
	await shot("etal_boutique")
	await act()
	await check("les articles du jour", await wait(func(): return main.panel is BoutiquePanel, 4.0))
	await shot("etal_achat")
	await shut()
	await wait(playing, 5.0)
	main._knock("boutique")
	await wait(func(): return main.inside and playing(), 20.0)
	await check("dedans, personne : il est dehors", main.inside and main.folk.inside_who == null)
	await leave_shop()
	Clock.hour = 12.0
	await check("a midi, tout est range", await wait(func(): return st.stalls.is_empty(), 5.0) and main.walk.hit(s.c, Marchands.TAILLE, s.yaw) == WalkMap.NONE)
	main._knock("port")
	await wait(func(): return main.inside and playing(), 20.0)
	await check("on entre au port a midi passe : Neree est deja a son comptoir", main.inside and main.folk.inside_who == main.folk.all.neree)
	await leave_shop()
	await check("et Grisou est dans sa boutique", await wait(func(): return st.place_of("grisou") == "boutique" and g.away, 60.0))
	on_day(AVRIL + 3, 9.0)
	await pause(1.0)
	await check("le jeudi, pas de marche", st.stalls.is_empty())


func e_sonnette() -> void:
	## La nuit, une boutique fermée est fermée : personne ne se réveille, et l'on reste dehors.
	await wait(playing, 6.0)
	for w: String in Habitants.order():
		Jeu.set_flag("rencontre_" + w)
	Clock.hour = 4.0
	main.folk.place_all()
	main.stalls.world_ready()
	var tale: Variant = Jeu.state.quests.get("pierre")
	Jeu.state.quests["pierre"] = "finie"      # l'histoire d'Aubin est terminée : il s'installe à la mairie, qui ferme la nuit comme les autres
	var wrong := []
	var tried := []
	for b: String in Village.PLACES:
		var who := Habitants.keeper(b)
		if who == "" or not Habitants.stays_in(who):
			continue
		tried.append(b)
		main._knock(b)
		await wait(func(): return main.box.is_open(), 4.0)
		if main.inside or not main.box.is_open() or main.box.find_children("*", "Bouton", true, false).any(func(x: Bouton) -> bool: return x.is_visible_in_tree() and x.text != ""):
			wrong.append(b)                      # on est entré, personne n'a répondu, ou l'on propose de réveiller quelqu'un
		if b == "mairie":
			await pause(0.8)
			await shot("mairie_fermee")
		await talk_through()
		await wait(playing, 6.0)
	await check("a quatre heures, tout est ferme, la mairie aussi (sauf : %s)" % [wrong], wrong.is_empty() and "mairie" in tried and tried.size() >= 5)
	await check("la page des quetes dit quand revenir voir Aubin (%d h)" % Missions.opens_at("aubin"), Missions.opens_at("aubin") == 7)
	if tale == null:
		Jeu.state.quests.erase("pierre")
	else:
		Jeu.state.quests["pierre"] = tale
	Clock.hour = 10.0
	await check("a dix heures, on peut le voir tout de suite", Missions.opens_at("aubin") == -1)
	main.folk.place_all()
	main.stalls.world_ready()


func e_villageois() -> void:
	## Le visiteur : on le rencontre, on lui rend service, on choisit l'endroit de sa maison, il s'installe.
	await wait(playing, 6.0)
	if Residents.visitor() != "":
		main.residents._go(Residents.visitor())
	on_day(AVRIL + 3, 10.0)                  # un jeudi, sans fête : personne n'est attendu sur la place
	Clock.tour = maxi(Clock.tour, 4)
	Residents.store().prochain = Clock.today()
	Visiteurs.film = true
	await wait(func(): return Residents.visitor() != "", 8.0)
	var who := Residents.visitor()
	if not await check("un visiteur debarque (%s)" % who, who != "" and main.folk.all.has(who)):
		return
	var v: Voisin = main.folk.all[who]
	var hut := main.batiments.cabin_at()
	var wet := range(24).any(func(k: int) -> bool:
		var q := hut + Vector2.from_angle(TAU * k / 24.0) * 7.0
		return main.data.height(q.x, q.y) < -0.1)
	await check("la cabane des visiteurs est au bord de l'eau %s" % hut, hut != Vector2.INF and wet)
	await check("on y va a pied", main.walk.path_length(main.player.pos2(), main.welcome.door()) > 0.0)
	if await check("il arrive en barque, assis dedans", not main.welcome._trip.is_empty() and main.welcome._trip.aller and v.global_position.distance_to(main.welcome.boat.global_position) < 1.5):
		await wait(func(): return main.welcome._trip.is_empty() or main.welcome._trip.t > 0.72, 20.0)
		await check("la camera montre la barque qui accoste", main.mode == Main.Mode.CINEMATIQUE and main.welcome._trip.get("t", 0.0) < 1.0)
		await shot("visiteur_barque")
		await check("la barque touche le sable, il descend", await wait(func(): return main.welcome._trip.is_empty(), 20.0) and v.is_processing() and main.walk.ground_ok(v.pos2().x, v.pos2().y) and main.welcome.boat.global_position.distance_to(Vector3(Visiteurs.PLAGE.x, 0, Visiteurs.PLAGE.y)) < 0.3)
		await pause(0.8)
		await shot("visiteur_debarque")
		await check("puis il marche jusqu'a la cabane", await wait(func(): return v.pos2().distance_to(main.welcome.door()) < 1.2, 30.0))
	await wait(playing, 12.0)
	await wait(func(): return v._path.is_empty(), 8.0)
	v.force_near(v.tent, Vector2(0.2, 1.0))
	v._timer = 90.0
	await go_near(v.tent + Vector2(0.4, 1.4), 1.0, 90.0)
	await pause(0.5)
	await shot("visiteur_arrive")
	await meet_villager(v)
	await wait(playing, 5.0)
	await check("rencontre avec %s" % who, Jeu.flag("rencontre_" + who))
	await shot("visiteur_tente")
	# il demande d'abord un petit service
	await meet_villager(v, ["Et si tu restais", "Compte sur moi"])
	await wait(playing, 5.0)
	await check("il demande un service avant de rester", Missions.current(who) == who + "_0")
	var g: Dictionary = Db.missions.histoires[who + "_0"].objectif
	for k: String in g.get("apporter", {}):
		var it: String = {"@fleur": "tulipe", "@poisson": "p_sardine", "@insecte": "i_abeille", "@fruit": "pomme", "@legume": "carotte"}.get(k, k)
		Jeu.add_item(it, int(g.apporter[k]), true)
	await check("service rendu (%s)" % str(g), Missions.ready_(who + "_0"))
	await meet_villager(v, ["C'est fait"])
	await wait(playing, 5.0)
	await check("il veut bien rester", Residents.ready_to_stay(who))
	await meet_villager(v, ["Et si tu restais", "Je m'occupe"], true)
	await wait(playing, 6.0)
	await check("il attend sa maison", Residents.homeless() == [who])
	Jeu.state.songes = maxi(int(Jeu.state.songes), 400)
	Jeu.state.reserve.merge({"bois": 40, "caillou": 40}, true)
	await ask_town_hall(["Je voudrais bâtir une maison", "La maison"])
	if not await check("le mode construction s'ouvre avec sa maison", await wait(func(): return main.chantier.active and not main.chantier.ghost.is_empty(), 10.0) and main.chantier.ghost.item == Db.habitants[who].lieu):
		return
	await check("une place libre est proposee d'emblee", main.chantier.ghost.ok)
	await pause(0.8)
	await shot("visiteur_maison_propose")
	# le joueur préfère la grande plaine de l'est
	var c := main.batiments.suggest(Db.habitants[who].lieu, Vector2(52, 2), 0.0)
	await check("une place sur la plaine (%s)" % c, main.batiments.check(Db.habitants[who].lieu, c.x, c.y, 0.0) == "" and c.x > 44.0)
	main.chantier.focus.global_position = Vector3(c.x, main.chantier.focus.global_position.y, c.y)
	main.chantier.ghost.r = 0.0
	main.chantier._move_to(c)
	await pause(0.9)
	await shot("visiteur_maison_choix")
	await check("le cout s'affiche avec ce que l'on a", main.chantier.ui._needs.visible and main.chantier.ui._needs.find_children("*", "Label", true, false).size() == 3)
	var paid := int(Jeu.state.songes)
	await press_node(main.chantier.ui._ok)
	await pause(0.5)
	await check("maison posee et payee", main.batiments.find(Db.habitants[who].lieu) != "" and int(Jeu.state.songes) < paid)
	await shot("maison_en_travaux")
	main.chantier.close()
	await wait(playing, 6.0)
	await pause(0.6)
	await check("en travaux : il reste %s" % Ouvrages.text(Ouvrages.current()[0].reste if not Ouvrages.current().is_empty() else 0.0), not main.batiments.opened(Db.habitants[who].lieu) and Habitants.state(who) == "tente")
	Ouvrages.skew += 400.0
	await wait(func(): return Habitants.state(who) == "installe", 6.0)
	Ouvrages.skew = 0.0
	await pause(1.0)
	await shot("visiteur_emmenage")
	await check("les travaux finis, il emmenage", Habitants.state(who) == "installe" and Residents.count() == 1 and v.home == Db.habitants[who].lieu)
	await check("plus de visiteur cette semaine", Residents.visitor() == "")
	Clock.hour = 13.1
	main.folk.place_all()
	main.player.teleport(main.batiments.threshold(Db.habitants[who].lieu) + Vector2(0.3, 0.8), Vector2(0, -1))
	main.cam.snap()
	await pause(0.8)
	await shot("villageois_maison")
	main._knock(Db.habitants[who].lieu)
	await wait(func(): return main.inside and playing(), 8.0)
	await pause(0.6)
	await shot("villageois_interieur")
	await check("il est chez lui a l'heure du dejeuner", main.folk.inside_who == v or not v.away)
	main._go_out()
	await wait(func(): return not main.inside and playing(), 8.0)
	# le jour d'arrivée suivant, quelqu'un d'autre
	on_day(Residents.next_arrival(Clock.today()), 10.0)
	await wait(func(): return Residents.visitor() != "", 8.0)
	await check("un autre visiteur, un %s (%s)" % [Saison.JOURS[Clock.weekday() - 1], Residents.visitor()], Residents.visitor() != "" and Residents.visitor() != who)


func meet_villager(v: Voisin, picks: Array = [], through := true) -> void:
	await catch_up(v)
	await act()
	if not await wait(func(): return main.box.is_open(), 5.0):
		log_line("%s n'a pas repondu : %s, %.1f m, visible %s, bouton « %s »" % [v.id, v.mode, main.player.pos2().distance_to(v.pos2()), v.visible, main.hud._act_text.text])
	var said := await talk_through(picks, 40 if through else 14)
	log_line("dialogue : %s" % " / ".join(said))


func e_vehicules() -> void:
	## Chez Ventôse : on achète une trottinette et un vélo, puis on roule sur l'île.
	await wait(playing, 6.0)
	on_day(AVRIL, 10.5)
	Clock.tour = maxi(Clock.tour, 5)
	if main.batiments.find("garage") == "":
		Jeu.monde.batiments["garage"] = {"b": "garage", "x": 44.0, "z": -2.0, "r": 0.0, "v": 0, "j": 0}
		main.batiments.put("garage")
		main.walk.rebuild_area(Vector2(44, -2), 7.0)
	if not main.folk.all.has("ventose"):
		Jeu.state.habitants["ventose"] = {"etat": "installe", "jour": 1}
		main.folk._spawn("ventose")
	Jeu.state.habitants.ventose.etat = "installe"
	main.folk.all.ventose.home = "garage"
	Jeu.set_flag("rencontre_ventose")
	Jeu.set_flag("emmenage_ventose")
	Jeu.state.songes = 4000
	main.folk.place_all()
	main.player.teleport(main.batiments.threshold("garage") + Vector2(0.2, 1.4), Vector2(0, -1))
	main.cam.snap()
	await wait(func(): return not main.news.busy(), 25.0)
	await pause(0.8)
	await shot("garage_dehors")
	for turn in 3:                       # l'arrivée d'un visiteur se regarde d'abord : on pousse la porte après
		if main.inside:
			break
		await wait(playing, 25.0)
		main._knock("garage")
		await wait(func(): return main.inside and playing(), 8.0)
	await pause(0.8)
	await shot("garage_dedans")
	await check("cinq vehicules exposes", main.wheels._shown.size() == 5)
	var i := spot("vehicule")
	await use("vehicule")
	if not await check("la vitrine s'ouvre (%s)" % i.label, await wait(func(): return main.panel is VehiculesPanel, 5.0)):
		return
	main.panel.show_tab("trottinette")
	await pause(0.5)
	await shot("vehicules_vitrine")
	var purse := int(Jeu.state.songes)
	await press(func(b): return b.text == "Acheter", "Acheter")
	await pause(0.4)
	await check("trottinette achetee", "trottinette" in Vehicules.owned() and int(Jeu.state.songes) == purse - int(Db.vehicules.trottinette.prix))
	main.panel.show_tab("velo")
	await pause(0.3)
	await press(func(b): return b.text == "Acheter", "Acheter")
	await pause(0.4)
	await check("velo achete", Vehicules.store().a.has("velo"))
	await shut()
	main._go_out()
	await wait(func(): return not main.inside and playing(), 8.0)
	await check("le bouton des vehicules apparait dehors", main.hud._ride.visible)
	main.player.teleport(Vector2(-4.0, 4.0), Vector2(1, 0))
	main.cam.yaw = 0.4
	main.cam.snap()
	await pause(0.4)
	await tap(main.hud._ride.get_global_transform() * (main.hud._ride.size * 0.5))
	await pause(0.4)
	await check("on choisit parmi ses vehicules", main.hud._ride_panel.visible)
	await shot("vehicules_choix")
	await press_node(main.hud._ride_box.get_child(0))
	await pause(0.3)
	await check("en selle", main.player.ride.id != "")
	for k in Vehicules.owned() + ["roller", "skateboard"]:
		if main.player.ride.id != k:
			Vehicules.store().a[k] = Vehicules.color_of(k)
			main.wheels.step_off()
			main.wheels.toggle(k)
		var lane := free_lane(16.0)
		main.player.teleport(lane[0], lane[1])
		main.cam.yaw = atan2(-lane[1].x, -lane[1].y)
		main.cam.snap()
		await pause(0.3)
		var from := main.player.pos2()
		await drive(Vector2(0.0, -1.0), 1.7)
		var v: float = main.player.speed
		await shot("roule_" + k)
		await drive(Vector2(-0.95, -0.2), 0.7)
		await shot("tourne_" + k)
		await check("%s : plus rapide que la course (%.1f m/s), %.0f m parcourus" % [k, v, from.distance_to(main.player.pos2())], v > Player.RUN_SPEED + 0.6 or k == "roller" and v > Player.RUN_SPEED)
		main.player.jump()
		await pause(0.3)
		await wait(func(): return main.player.jump_t < 0.0, 2.0)
		await drive(Vector2.ZERO, 3.5)
		await check("%s : s'arrete en roue libre" % k, main.player.speed < 0.2)
	# en skateboard puis en rollers : lancé, on passe la rivière d'un bond ; à l'arrêt, un petit saut sur place
	var bank := leap_spot()
	await check("une riviere a sauter", not bank.is_empty())
	for k: String in ["skateboard", "roller"]:
		if bank.is_empty():
			break
		main.wheels.step_off()
		main.wheels.toggle(k)
		main.player.teleport(bank[0], bank[1])
		main.cam.dist = 5.0
		main.cam.yaw = atan2(bank[1].x, bank[1].y) + 2.2
		main.cam.snap()
		await pause(0.3)
		main.player.jump()
		await pause(0.25)
		await check("%s : a l'arret, un petit saut sur place" % k, main.player.over.is_empty() and main.player.jump_t >= 0.0)
		await wait(func(): return main.player.jump_t < 0.0, 2.0)
		main.player.teleport(bank[0], bank[1])
		main.player._roll = 5.0
		main.player.jump()
		await check("%s : elle s'envole" % k, not main.player.over.is_empty())
		await pause(0.3)
		await shot("saut_riviere_" + k)
		await wait(func(): return main.player.over.is_empty(), 3.0)
		var land := main.player.pos2()
		await check("%s : de l'autre cote (%.1f m)" % [k, land.distance_to(bank[0])], land.distance_to(bank[0]) > 2.4 and main.walk.ground_ok(land.x, land.y) and main.player.ride.id == k and main.walk.depth(land.x, land.y) < 0.2)
		await drive(Vector2.ZERO, 2.0)
	# du haut d'une falaise, à pied
	main.wheels.step_off()
	var cliff := []
	for x in range(-60, 61):
		for z in range(-60, 61):
			var l := main.walk.plunge(Vector2(x, z), Vector2(0, 1), false)
			if cliff.is_empty() and main.walk.ground_ok(x, z) and not main.walk.blocked(Vector2(x, z), 0.3) and not l.is_empty() and float(l.chute) > 1.8:
				cliff = [Vector2(x, z), l]
	await check("une falaise", not cliff.is_empty())
	if not cliff.is_empty():
		main.player.teleport(cliff[0], Vector2(0, 1))
		main.cam.dist = 6.5
		main.cam.yaw = 0.9
		main.cam.snap()
		await pause(0.4)
		await check("le bouton de saut change de couleur", main.hud._jump.color == Style.CORAIL)
		await shot("falaise_avant")
		main.hud.jump_pressed.emit()
		await pause(0.45)
		await shot("falaise_en_lair")
		await wait(func(): return main.player.over.is_empty(), 4.0)
		await pause(0.3)
		await check("en bas, debout sur ses pieds", main.player.pos2().distance_to(cliff[1].p) < 0.5 and absf(main.player.global_position.y - float(cliff[1].y)) < 0.15)
		await shot("falaise_en_bas")
	main.wheels.toggle("roller")
	await check("les metres sont comptes (%d)" % int(Jeu.state.stats.get("roule", 0)), int(Jeu.state.stats.get("roule", 0)) >= 30)
	# une action fait descendre
	var s := near(func(x: Interactable) -> bool: return x.kind in ["arbre", "buisson"])
	await reach(s)
	await act()
	await pause(0.5)
	await check("on descend pour se servir de ses mains", main.player.ride.id == "")
	await wait(playing, 6.0)


func leap_spot() -> Array:
	## Un bord de rivière d'où l'on peut sauter : [où, vers où].
	var w := main.walk
	for x in range(-60, 61, 1):
		for z in range(-60, 61, 1):
			var p := Vector2(x, z)
			if not w.ground_ok(p.x, p.y) or w.blocked(p, 0.3):
				continue
			for a in 8:
				var dir := Vector2.from_angle(a * TAU / 8.0)
				var l := w.leap(p, dir, 5.0)
				if not l.is_empty() and float(l.d) > 3.0 and w.data.level(p.x + dir.x * l.d * 0.5, p.y + dir.y * l.d * 0.5) > IslandData.SEC:
					return [p, dir]
	return []


func free_lane(l: float) -> Array:
	## Une ligne droite dégagée, quelque part sur les plaines : [départ, direction].
	for z in range(-14, 22, 2):
		for x in range(34, 52, 2):
			for a in 8:
				var d := Vector2.from_angle(a * TAU / 8.0)
				var p := Vector2(x, z)
				if range(int(l * 2.0)).all(func(k: int) -> bool: return main.walk.ground_ok(p.x + d.x * k * 0.5, p.y + d.y * k * 0.5) and not main.walk.blocked(p + d * k * 0.5, 0.55) and main.walk.surface(p.x + d.x * k * 0.5, p.y + d.y * k * 0.5) in ["herbe", "terre"]):
					return [p, d]
	return [Vector2(-6, 14), Vector2(1, 0)]


func drive(s: Vector2, seconds: float) -> void:
	## Pousse le joystick (haut de l'écran = (0, -1)) pendant un moment.
	var t := 0.0
	while t < seconds:
		main.hud.stick = s
		await get_tree().process_frame
		t += get_process_delta_time()
	main.hud.stick = Vector2.ZERO


func e_vie() -> void:
	## Dix minutes de la vie des habitants : ils bougent, s'occupent, et aucun ne reste coincé.
	await wait(playing, 6.0)
	main.player.teleport(Vector2(main.walk.nearest_free(Vector2(0, 12))), Vector2(0, 1))
	Clock.hour = 17.2
	main.folk.place_all()
	await pause(0.4)
	var seen := {}
	var far := {}
	var from := {}
	var hurt := {}
	for w in main.folk.all:
		from[w] = main.folk.all[w].pos2()
		far[w] = 0.0
	for k in 90:
		await pause(0.5)
		for w in main.folk.all:
			var v: Villager = main.folk.all[w]
			seen.get_or_add(w, {})[v._spot.get("anim", "")] = true
			far[w] = maxf(far.get(w, 0.0), v.pos2().distance_to(from.get_or_add(w, v.pos2())))
			# frôler une berge une demi-seconde n'est pas être coincé
			hurt[w] = int(hurt.get(w, 0)) + 1 if v.visible and main.walk.blocked(v.pos2(), 0.05) and not v._is_seated() else 0
			if hurt[w] == 2:
				log_line("%s dans un obstacle en %s : %s, mode %d, fete %s" % [w, v.pos2(), v._spot, v.mode, main.events.here.get("id", "")])
				seen[w]["COINCE"] = true
	var still := far.keys().filter(func(w): return far[w] < 1.0 and w != "aubin" and not main.folk.all[w].away)
	log_line("deplacements : " + str(far))
	log_line("occupations : " + str(seen))
	await check("les habitants vont et viennent (immobiles : %s)" % str(still), still.size() <= 2)
	await check("aucun habitant dans un mur", not seen.values().any(func(s): return s.has("COINCE")))
	# celui qui marche s'arrête quand on vient lui parler, puis repart si on ne dit rien
	Clock.hour = 15.0
	main.folk.place_all()
	await pause(0.3)
	var a: Villager = main.aubin
	a.force_near(Vector2(main.walk.nearest_free(Vector2(-2, 14))), Vector2(1, 0))
	var goal := Vector2(main.walk.nearest_free(a.pos2() + Vector2(12, 3)))
	a.walk_to(goal)
	await pause(0.8)
	await check("Aubin se met en marche", a.mode == Villager.Mode.WALKING and a.pos2().distance_to(goal) > 6.0)
	main.player.teleport(a.pos2() - Vector2(1.2, 0.3), Vector2(1.2, 0.3).normalized())
	await pause(0.5)
	var stop := a.pos2()
	await pause(1.2)
	await check("il s'arrete quand on vient lui parler (%.2f m)" % a.pos2().distance_to(stop), a.pos2().distance_to(stop) < 0.1 and main.current == a.inter)
	await pause(3.5)
	await check("sans un mot, il reprend sa route (%.1f m)" % a.pos2().distance_to(stop), a.pos2().distance_to(stop) > 0.8)
	var best: Villager = null
	for w in main.folk.all:
		if main.folk.all[w].visible and (best == null or main.folk.all[w].pos2().distance_to(Vector2(-6, 6)) < best.pos2().distance_to(Vector2(-6, 6))):
			best = main.folk.all[w]
	await view(best.pos2() + Vector2(0.8, 1.8), 0.4, 8.0)
	await shot("habitants_dehors")
	Clock.hour = 10.0
	main.folk.place_all()


func crossing() -> Array:
	## Un endroit de la rivière à traverser : [rive de départ, rive d'arrivée].
	var w := main.walk
	for x in range(-60, 61, 2):
		for z in range(-60, 61, 2):
			var a := Vector2(x, z)
			if not w.ground_ok(a.x, a.y) or w.touches(a, 0.6):
				continue
			for dir: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
				for l: float in [5.0, 6.0, 7.0]:
					var b := a + dir * l
					var m := a + dir * l * 0.5
					if w.data.level(m.x, m.y) > IslandData.SEC and w.swimmable(m.x, m.y) and w.floor_at(m.x, m.y) < -100.0 and w.ground_ok(b.x, b.y) and not w.touches(b, 0.6) and w.swim_clear(a, b):
						var pts := w.find_path(a, b)
						var long := 0.0
						for k in range(1, pts.size()):
							long += pts[k].distance_to(pts[k - 1])
						if pts.is_empty() or long > l * 2.0:
							return [a, b]
	return []


func e_nage() -> void:
	## Acheter la combinaison chez Boréal, traverser la rivière sans pont, plonger, revenir sur la rive avec ses vêtements.
	await wait(playing, 6.0)
	Clock.hour = 11.0
	Jeu.state.songes = 3000
	var ab := crossing()
	await check("une riviere a traverser", ab.size() == 2)
	if ab.is_empty():
		return
	var a: Vector2 = ab[0]
	var b: Vector2 = ab[1]
	main.player.teleport(a, b - a)
	main.cam.snap()
	await pause(0.3)
	main.player.follow(PackedVector2Array([b]))
	await pause(1.2)
	main.player.stop_path()
	await check("sans combinaison, l'eau arrete", not main.player.swimming and not main.walk.swimmable(main.player.pos2().x, main.player.pos2().y))
	main._open_panel(BoutiquePanel.new("couture"))
	await pause(0.5)
	var p := main.panel as BoutiquePanel
	p.choose("tenue:combinaison")
	await pause(0.4)
	await shot("combinaison_boutique")
	await press_text("Acheter")
	await check("combinaison achetee", Plongee.owned())
	await shut()
	var look: Dictionary = Jeu.state.look.duplicate(true)
	main.player.teleport(a, b - a)
	main.cam.dist = 6.0
	main.cam.snap()
	await pause(0.3)
	main.player.go_to(b)
	await check("elle entre dans l'eau", await wait(func(): return main.player.swimming, 8.0))
	await pause(0.7)
	await check("en combinaison", String(main.player.avatar.look.top[0]) == "combinaison" and Jeu.state.look == look)
	await shot("nage_riviere")
	main.player.stop_path()
	main.cam.dist = 3.0
	main.cam.yaw = atan2(main.player.dir.x, main.player.dir.y) + 0.7
	main.cam.snap()
	await pause(0.6)
	await shot("nage_sur_place")
	main.player.go_to(b)
	await pause(0.35)
	await shot("nage_de_pres")
	main.cam.dist = 6.0
	await check("elle traverse", await wait(func(): return main.player.pos2().distance_to(b) < 0.8 and not main.player.swimming, 14.0))
	await pause(1.6)
	await check("ses vetements reviennent", main.player.avatar.look.top == look.top)
	await shot("nage_rive")
	for sea: bool in [true, false]:
		var n := -1
		for k in main.swim._spots:
			if main.swim._spots[k][0].data.mer == sea:
				n = k
		await check("des bulles (%s)" % ("mer" if sea else "douce"), n >= 0)
		if n < 0:
			continue
		var at := main.swim.where(n)
		main.player.teleport(at + Vector2(0.4, 0.4), Vector2(-1, -1))
		main.cam.dist = 4.0
		main.cam.snap()
		await check("on propose de plonger", await wait(func(): return main.current != null and main.current.kind == "plonge", 4.0))
		await pause(0.5)
		await shot("nage_mer" if sea else "nage_douce")
		await act()
		await pause(0.75)
		await shot("plongee_mer" if sea else "plongee_douce")
		await wait(playing, 8.0)
		await pause(0.3)
		await check("bulles fouillees", Jeu.monde.pris.plongee.has(n) and main.swim.where(n) == Vector2.INF and main.player.swimming and not main.player.locked)
		await shot("plongee_butin")
	await check("deux plongees au compteur", int(Jeu.state.stats.get("plongees", 0)) == 2 and float(Jeu.state.stats.get("nage", 0)) > 1.0)
	main.player.teleport(b, a - b)
	await pause(1.8)
	await check("a terre", not main.player.swimming and main.player.avatar.look.top == look.top)


func e_potager() -> void:
	## Acheter une parcelle, la poser, semer, arroser, désherber, laisser passer les jours, tout récolter, transformer.
	await wait(playing, 6.0)
	Clock.hour = 10.0
	Jeu.state.songes = 2000
	for g: String in ["graine_salade", "graine_carotte", "graine_ble"]:
		Jeu.state.reserve[g] = 12
	main._open_panel(BoutiquePanel.new("jardinerie"))
	await pause(0.5)
	await shot("jardinerie_graines")
	(main.panel as BoutiquePanel).show_tab("parcelles")
	(main.panel as BoutiquePanel).choose("parcelle_2")
	await pause(0.4)
	await shot("jardinerie_parcelles")
	var had: int = Jeu.stored("parcelle_2")
	await press_text("Acheter")
	await check("parcelle achetee", Jeu.stored("parcelle_2") > had)
	await shut()
	main.player.teleport(Vector2(-21.0, 14.0), Vector2(0, 1))
	main.cam.yaw = 0.0
	main.cam.snap()
	await pause(0.4)
	await press_icon("construire")
	await wait(func(): return main.chantier.active, 3.0)
	await check("plus de potager dans Modeler l'ile", not ChantierUI.OUT.ile.any(func(d: Array) -> bool: return d[0] in ["champ", "potager"]))
	await press_icon("champ")
	await pause(0.4)
	await press_card("parcelle_2")
	await pause(0.3)
	var c0 := Vector2(-21.0, 14.0)
	for k in 90:
		if main.chantier.why() == "":
			break
		main.chantier._move_to(c0 + Vector2.from_angle(k * 0.7) * (0.6 + k * 0.10))
	await shot("parcelle_a_poser")
	await check("elle trouve une place (%s)" % main.chantier.why(), main.chantier.why() == "")
	await press_node(main.chantier.ui._ok)
	await pause(0.4)
	main.chantier.drop_ghost()
	await press_text("Terminer")
	await wait(playing, 5.0)
	var id: String = Potager.plots()[-1]
	var keys := Potager.keys_of(id, "parcelle_2")
	await check("quatre places a semer", keys.all(func(k: String) -> bool: return main.garden._acts.has(k)))
	var i: Interactable = main.garden._acts[keys[2]]
	var by := func() -> void:
		await go_near(Vector2(i.pos.x, i.pos.z), 0.6)
		main.player.stop_path()
		main.player.face_toward(i.pos)
		refresh_near()
		await wait(func(): return main.current != null and main.current.kind == "champ", 3.0)
	await by.call()
	main.garden._choose_seed(keys[2])
	await wait(func(): return main.panel is GrainesPanel, 3.0)
	(main.panel as GrainesPanel).choose("graine_salade")
	await pause(0.5)
	await shot("potager_graines")
	await press_text("Semer toute la parcelle")
	await wait(playing, 5.0)
	await check("quatre plants semes", keys.all(func(k: String) -> bool: return Potager.rec(k).get("c", "") == "salade"))
	Jeu.state.outils.append("arrosoir")
	await by.call()
	if not Saison.raining():
		await wait(func(): return main.current != null and main.current.label == "Arroser", 3.0)
		await act()
		await pause(0.5)
		await shot("potager_arrosage")
		await wait(playing, 5.0)
		await check("un coup arrose toute la parcelle", keys.all(func(k: String) -> bool: return Potager.wet(Potager.rec(k), Clock.tour)))
	# le plant grandit de minute en minute
	var g0 := Potager.part(keys[0])
	Clock.shift += 720.0
	await pause(0.4)
	await check("il grandit au fil des minutes (%d a %d %%)" % [roundi(g0 * 100), roundi(Potager.part(keys[0]) * 100)], Potager.part(keys[0]) > g0)
	Clock.hour = 10.0
	# herbes folles
	for k: String in keys.slice(0, 2):
		Jeu.monde.champs[k]["h"] = 1
	main.garden.refresh_all()
	i = main.garden._acts[keys[0]]
	await by.call()
	await shot("potager_herbes")
	await check("on propose de desherber (%s)" % (main.current.label if main.current else ""), main.current != null and main.current.label == "Désherber")
	if main.current != null and main.current.label == "Désherber":
		await act()
	await wait(playing, 5.0)
	await check("herbes arrachees", keys.all(func(k: String) -> bool: return not Potager.rec(k).has("h")))
	# le carnet
	main.open_garden(id)
	await pause(0.5)
	await shot("carnet_potager")
	await check("le carnet s'ouvre sur la parcelle", main.panel is PotagerPanel and (main.panel as PotagerPanel).sel == id)
	(main.panel as PotagerPanel).show_tab("cultures")
	await pause(0.4)
	await shot("carnet_cultures")
	(main.panel as PotagerPanel).show_tab("produits")
	await pause(0.4)
	await shot("carnet_produits")
	await shut()
	# deplacer la parcelle garde ses plants ; la ranger rend les graines, annuler remet tout
	main.chantier.open()
	await pause(0.3)
	main.chantier.pick("poses", id)
	await pause(0.3)
	await shot("parcelle_soulevee")
	var seeds: int = Jeu.stored("graine_salade")
	main.chantier.store_ghost()
	await check("rangee : quatre graines rendues", Jeu.stored("graine_salade") == seeds + 4 and Potager.rec(keys[0]).is_empty() and not main.garden._acts.has(keys[0]))
	main.chantier.undo()
	await check("annuler : tout repousse", Jeu.stored("graine_salade") == seeds and Potager.rec(keys[3]).get("c", "") == "salade" and main.garden._acts.has(keys[3]))
	await press_text("Terminer")
	await wait(playing, 5.0)
	for d in 5:
		for k: String in keys:
			Jeu.monde.champs[k]["e"] = Clock.tour
		Clock.rest()
	await pause(0.5)
	await check("quatre salades mures", keys.all(func(k: String) -> bool: return Potager.ripe(Potager.rec(k))))
	i = main.garden._acts[keys[2]]
	await by.call()
	await shot("potager_mur")
	var n0: int = Jeu.total("salade")
	await press_text("Tout récolter")
	await wait(playing, 6.0)
	await pause(0.3)
	await check("tout recolte d'un coup (%d)" % (Jeu.total("salade") - n0), Jeu.total("salade") >= n0 + 8 and keys.all(func(k: String) -> bool: return Potager.rec(k).is_empty()))
	# toutes les parcelles, plantees
	var kinds := Db.items.keys().filter(Potager.is_plot)
	var crops := Db.cultures.keys()
	var at := Vector2(-52.0, 4.0)
	var made := 0
	for kind: String in kinds:
		for t in 200:
			var q := at + Vector2.from_angle(t * 0.7) * t * 0.09
			if main.outside.check(kind, q.x, q.y, 0.0) == "":
				var nid := main.outside.add({"i": kind, "x": snappedf(q.x, 0.01), "z": snappedf(q.y, 0.01), "r": 0.0})
				for k: String in Potager.keys_of(nid, kind):
					var c: String = crops[made % crops.size()]
					Jeu.monde.champs[k] = {"c": c, "g": float(Db.cultures[c].jours) * [1.0, 0.5, 1.0][made % 3], "j": 1, "e": Clock.tour}
					made += 1
				main.outside.refresh(nid)
				break
	await check("les neuf parcelles se posent", Potager.plots().size() >= kinds.size() + 1)
	await view(at + Vector2(0, 5), 0.0, 12.0, 0.6)
	await pause(1.0)
	await shot("parcelles_toutes")
	await view(at + Vector2(3, 3), 0.8, 7.0, 0.5)
	await pause(0.8)
	await shot("parcelles_pres")
	# la table du jardinier
	Jeu.add_item("ble", 6, true)
	main._open_craft("conserve")
	await pause(0.5)
	(main.panel as EtabliPanel).choose("farine")
	await pause(0.3)
	await shot("table_jardinier")
	await press_text("Transformer")
	await check("le ble devient farine", await wait(func(): return Jeu.total("farine") >= 1, 5.0))
	await shut()


func refresh_near() -> void:
	main.refresh_action()


func e_quai() -> void:
	## Sur le grand quai, on ne pêche qu'au bord, face à l'eau : jamais à travers les planches, ni dans la coque du paquebot.
	await wait(playing, 8.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(3))
	if not Jeu.has_tool("canne"):
		Jeu.state.outils.append("canne")
	var c := Places.QUAY
	var F := main.fishing
	var inner := 0
	var edge := 0
	var under := 0
	for z in range(-4, 5):
		for x in range(-7, 8):
			var p := c + Vector2(x, z)
			if main.walk.blocked(p, 0.24):
				continue
			main.player.teleport(p, Vector2(0, 1))
			for a in 8:
				main.player.dir = Vector2.from_angle(a * PI / 4.0)
				if F._water_ahead():
					under += int(F._covered(F._place.data.eau))
					if minf(7.5 - absf(x), 4.3 - absf(z)) > Peche.AU_BORD:
						inner += 1
					else:
						edge += 1
	await check("au milieu du grand quai, on ne peche pas (%d)" % inner, inner == 0)
	await check("au bord, oui, et toujours dans l'eau libre (%d, %d sous les planches)" % [edge, under], edge > 40 and under == 0)
	main.player.teleport(c + Vector2(3.0, 0.4), Vector2(1, 0))
	await pause(1.2)
	await check("au milieu, pas de bouton", not F._place.enabled)
	main.player.teleport(c + Vector2(7.0, 1.0), Vector2(1, 0))
	await check("au bord, le bouton revient", await wait(func(): return F._place.enabled and main.current != null and main.current.kind == "eau_peche", 5.0))
	await act()
	await wait(func(): return F.step == Peche.Etape.ATTENTE, 6.0)
	await check("le bouchon flotte a cote du quai", F.step == Peche.Etape.ATTENTE and not F._covered(F.spot) and main.fishing.water.kind(F.spot) == "mer")
	await pause(0.5)
	await shot("quai_peche")
	F.cancel()
	await wait(playing, 8.0)


func e_peche() -> void:
	## Pêcher en mer depuis le ponton, puis au lac : lancer, ferrer, remonter.
	await wait(playing, 6.0)
	Clock.hour = 10.0
	for place in [["ponton", Vector2(-9.0, 38.0), Vector2(1, 0.2), "p_sardine"], ["lac", Vector2(-1.6, -11.0), Vector2(1, 0), "p_carpe"]]:
		main.player.teleport(place[1], place[2])
		main.cam.yaw = 0.7
		main.cam.snap()
		await pause(1.2)
		await wait(func(): return main.fishing._place.enabled, 4.0)
		await check("%s : on propose de pecher" % place[0], main.fishing._place.enabled)
		if not main.fishing._place.enabled:
			continue
		await pause(0.3)
		main.fishing.lucky = place[3]
		var before := Jeu.count(place[3])
		if main.current and main.current.kind != "eau_peche":
			await press_text("Pêcher")
		else:
			await act()
		await wait(func(): return main.fishing.step == Peche.Etape.ATTENTE, 5.0)
		await pause(0.8)
		await shot("peche_%s_attente" % place[0])
		await wait(func(): return main.fishing.step == Peche.Etape.TOUCHE, 25.0)
		await check("%s : ca mord" % place[0], main.fishing.step == Peche.Etape.TOUCHE)
		var s := get_viewport().get_visible_rect().size
		await shot("peche_%s_touche" % place[0])
		touch(s * 0.5, true)
		await pause(0.6)
		await shot("peche_%s_combat" % place[0])
		# on tient la ligne et on relâche dès qu'elle se tend trop
		var down := [true]
		await wait(func():
			if main.fishing.step != Peche.Etape.REMONTE:
				return true
			var want: bool = main.fishing.tension < (0.40 if not down[0] else 0.72)
			if want != down[0]:
				down[0] = want
				touch(s * 0.5, want)
			return false, 40.0)
		touch(s * 0.5, false)
		await pause(0.9)
		await shot("peche_%s_prise" % place[0])
		await wait(playing, 10.0)
		await check("%s : poisson attrape" % place[0], Jeu.count(place[3]) == before + 1 and Jeu.state.collection.has(place[3]))
	main.fishing.lucky = ""


func e_bavards() -> void:
	## Les villageois vivent : ils se parlent, vont l'un chez l'autre, roulent, et s'en souviennent.
	await wait(playing, 8.0)
	var quiet := maxi(Clock.today(), AVRIL)
	while not Evenements.of(quiet).is_empty():
		quiet += 1                       # un jour sans fête : sinon tout le monde est sur la place
	_sky(quiet, "soleil", 18.25)
	await wait(func(): return not main.folk.party(), 6.0)
	main.folk.place_all()
	await pause(0.5)
	var l: Array = main.folk.all.values().filter(func(v: Villager) -> bool: return v is Voisin and (v as Voisin).home != "" and not Habitants.stays_in(v.id))      # les marchands restent chez eux
	await check("des villageois installes (%d)" % l.size(), l.size() >= 4)
	var a: Voisin = l[0]
	var b: Voisin = l[1]
	_sky(quiet, "soleil", free_hour([a, b], 17.5))
	var lane := free_lane(6.0)
	for v: Voisin in [a, b]:
		v.chez = ""
		v.away = false
		v._appear()
		v._leave_seat()
		v._slot = v._slot_for(Clock.hour)
	a.force_near(lane[0], lane[1])
	b.force_near(lane[0] + lane[1] * 1.2, -lane[1])
	main.player.teleport(lane[0] + lane[1] * 0.6 + (lane[1] as Vector2).orthogonal() * 3.0, -(lane[1] as Vector2).orthogonal())
	main.cam.dist = 5.0
	main.cam.yaw = atan2((lane[1] as Vector2).orthogonal().x, (lane[1] as Vector2).orthogonal().y) + PI
	main.cam.snap()
	main.chats.talks.clear()
	a.friend = null
	b.friend = null
	var bond := Esprit.bond(a.id, b.id)
	await check("ils commencent a se parler", main.chats.begin(a, b))
	var heard := []
	for k in 200:
		for v: Voisin in [a, b]:
			if v.words_left > 0.0 and not heard.has(v.words):
				heard.append(v.words)
				log_line("    %s : %s" % [v.fiche.nom, v.words])
				if heard.size() == 2:
					await pause(0.4)
					await shot("bavardage")
		if not main.chats.busy(a):
			break
		await pause(0.15)
	await check("une vraie conversation (%d repliques)" % heard.size(), heard.size() >= 2)
	await check("ils s'entendent mieux (%d -> %d)" % [bond, Esprit.bond(a.id, b.id)], Esprit.bond(a.id, b.id) > bond)
	await check("ils s'en souviennent", not Esprit.memories(a.id).is_empty() and not Esprit.memories(b.id).is_empty())
	# un projet : aller chez l'un d'eux, tous les deux
	for v: Voisin in [a, b]:
		v._next = {}
		v._tour.clear()
	main.chats.talks.clear()
	main.chats.together("chez", a, b)
	await check("ils vont chez %s" % a.fiche.nom, a._next.get("entre", "") == a.home and b._next.get("entre", "") == a.home)
	a._timer = 0.0
	b._timer = 0.0
	# à la vitesse normale : plus vite, l'horloge tourne mais leurs pas restent limités à chaque image
	var seen := {}
	var both := func() -> bool:
		for v: Voisin in [a, b]:
			var now := "etape=%d vers=%s chez=%s dehors=%s ensuite=%s" % [v.mode, v._spot.get("entre", v._spot.get("genre", "?")), v.chez, not v.away, v._next.get("entre", v._next.get("genre", ""))]
			if seen.get(v.id, "") != now:
				seen[v.id] = now
				log_line("      %.2f h %s %s : %s" % [Clock.hour, v.id, v.pos2().round(), now])
		return a.chez == a.home and b.chez == a.home and a.away and b.away
	await check("tous les deux sont entres", await wait(both, 220.0))
	for v: Voisin in [a, b]:
		log_line("    %s : chez=%s dehors=%s etape=%s vers=%s pos=%s reste=%.0f heure=%.1f" % [v.id, v.chez, not v.away, v.mode, v._spot.get("entre", v._spot.get("genre", "?")), v.pos2(), v._stay, Clock.hour])
	Engine.time_scale = 1.0
	a._stay = 60.0
	b._stay = 60.0
	main._enter_room_now(a.home)
	main._start_controls()
	await pause(0.8)
	await check("on les retrouve a l'interieur (%d)" % main.folk.guests.size(), b in main.folk.guests)
	main.chats._room = 0.0
	await pause(1.2)
	await shot("visite_a_deux")
	main._leave_room_now()
	main._start_controls()
	await pause(0.5)
	# une balade en roulant
	_sky(quiet, "soleil", free_hour([a], 18.3))
	a._come_out()
	var stops := main.folk.tour(a, 3)
	await check("une balade de %d etapes" % stops.size(), stops.size() >= 2)
	a.travel(stops, "balade")
	a._timer = 0.0
	a.mode = Villager.Mode.CHOOSING
	await check("il prend son vehicule", await wait(func(): return a.rolling(), 50.0))      # pas pour trois pas : si la première étape est tout près, c'est à la suivante
	# quatre habitants, quatre véhicules, sur une ligne droite
	var road := free_lane(16.0)
	for k in 4:
		var v: Voisin = l[k]
		on_day(quiet, free_hour([v], 18.3))
		v.chez = ""
		v._appear()
		v._leave_seat()
		v.step_off()
		v.force_near(road[0], road[1])
		v._tour.clear()
		v._next = main.folk._spot_at(road[0] + road[1] * 15.0, road[1], "idle", "content", [5, 6], {"roule": true})
		v._choose()
		v.step_off()
		v.ride = v.ride if v.ride else Monture.new()
		if v.ride.get_parent() == null:
			v.ride.avatar = v.rig
			v.add_child(v.ride)
		v.ride.ride(Db.vehicules.keys()[k], k)
		v._speed = v._pace()
		await pause(1.6)
		var side: Vector2 = v.dir.orthogonal()
		main.player.teleport(v.pos2() - v.dir * 2.0 + side * 2.6, v.dir)
		main.cam.dist = 4.2
		main.cam.yaw = atan2(side.x, side.y) + 0.3
		main.cam.snap()
		await pause(0.05)
		await shot("villageois_" + v.id)
		if k == 0:
			a = v
	a.step_off()
	await check("il garde sa taille en descendant", a.rig.scale.is_equal_approx(Vector3.ONE * float(a.fiche.get("echelle", 1.0))))
	# une journée entière de chacun : tout le monde fait des choses différentes
	var kinds := {}
	for v: Voisin in l:
		for k in 25:
			Clock.hour = 8.0 + k * 0.5
			v.mind.pass_time(0.5)
			var s := main.folk.activity(v)
			kinds[s.get("genre", "rien")] = int(kinds.get(s.get("genre", "rien"), 0)) + 1
	log_line("    occupations : %s" % [kinds])
	await check("%d occupations differentes" % kinds.size(), kinds.size() >= 14)
	_sky(quiet, "soleil", 10.0)
	main.folk.place_all()
	Saison.force_meteo = ""


func e_filet() -> void:
	## Attraper un papillon au filet.
	await wait(playing, 6.0)
	_sky(AVRIL, "soleil", 10.0)
	main.player.teleport(Vector2(-8.6, 1.0), Vector2(0, -1))
	main.bugs.lucky = "i_pieride"
	main.bugs.clear()                    # l'herbe en est déjà pleine : on veut celui-là
	for k in 12:
		main.bugs._populate()
	await pause(0.5)
	await check("des papillons volent (%d)" % main.bugs.live.size(), main.bugs.live.size() >= 1)
	if main.bugs.live.is_empty():
		return
	var b: Dictionary = main.bugs.live[0]
	await view(b.at2 + Vector2(0.5, 1.6), 0.2, 5.0, 0.3)
	await pause(0.5)
	await shot("papillon")
	var before := Jeu.count("i_pieride")
	for t in 12:
		if Jeu.count("i_pieride") > before or main.bugs.live.is_empty():
			break
		b = main.bugs.live[0]
		main.player.teleport(b.at2 + Vector2(0.2, 0.9), Vector2(0, -1))
		main.player.face_toward(b.at)
		await wait(func(): return main.current != null and main.current.kind == "insecte", 2.0)
		await act()
		await pause(0.35)
		if t == 0:
			await shot("coup_de_filet")
		await pause(0.8)
		if Jeu.state.collection.has("i_pieride"):
			await shot("papillon_attrape")
		await wait(playing, 6.0)
	await check("papillon attrape", Jeu.count("i_pieride") > before)
	# l'escargot : on court près de lui, il rentre dans sa coquille et reste au sol
	_sky(AVRIL, "pluie", 10.0)
	main.bugs.clear()
	main.bugs.lucky = "i_escargot"
	for k in 12:
		main.bugs._populate()
		if not main.bugs.live.is_empty():
			break
	main.bugs.lucky = ""
	await check("un escargot sous la pluie", main.bugs.live.size() >= 1 and main.bugs.live[0].id == "i_escargot")
	if main.bugs.live.size() >= 1:
		b = main.bugs.live[0]
		await view(b.at2 + Vector2(0.9, 0.2), 0.2, 3.0, 0.45)
		main.player.face_toward(b.at)
		await shot("escargot")
		b.peur = 1.4
		await pause(0.5)
		await shot("escargot_coquille")
		var high := 0.0
		for k in 40:
			high = maxf(high, b.node.position.y - main.data.height(b.at2.x, b.at2.y))
			await get_tree().process_frame
		await check("l'escargot reste par terre (%.2f m)" % high, high < 0.05 and b.gone == 0.0 and b.has("cache"))
	Saison.force_meteo = ""


func e_fouille() -> void:
	## Creuser là où la terre est grattée : un vrai trou s'ouvre, puis on le rebouche.
	await wait(playing, 6.0)
	await check("places a creuser du jour (%d)" % main.digs._marks.size(), main.digs._marks.size() >= 2)
	if main.digs._marks.is_empty():
		return
	var k = main.digs._marks.keys()[0]
	var open := -1.0
	for q in main.digs._marks:
		var p: Vector3 = main.digs._marks[q][1].pos
		var d := 99.0
		for t in Jeu.monde.arbres.values():
			d = minf(d, Vector2(t.x, t.z).distance_to(Vector2(p.x, p.z)))
		if d > open:
			open = d
			k = q
	var i: Interactable = main.digs._marks[k][1]
	var stand := Vector2(i.pos.x, i.pos.z) + Vector2(0.75, 0.1)
	await view(stand, 0.2, 4.2, 0.55)
	main.player.face_toward(i.pos)
	await pause(0.4)
	await shot("terre_grattee")
	main.cam.dist = 2.6
	main.cam.pitch = 0.85
	main.cam.snap()
	await pause(0.3)
	await shot("terre_grattee_de_pres")
	main.bugs.clear()                      # un escargot posé juste là prend le grand bouton : un joueur a « Creuser » à côté, l'essai l'écarte
	main.bugs._spawn = 60.0
	await wait(func(): return main.current == i, 2.0)
	await act()
	await pause(0.8)
	await shot("creuser")
	await wait(playing, 9.0)
	await check("tresor deterre", Jeu.monde.pris.fouilles.size() == 1 and not main.digs._marks.has(k))
	var c := Vector2(i.pos.x, i.pos.z)
	await check("le trou reste ouvert, on ne marche pas dedans", main.digs._holes.has(k) and Jeu.monde.pris.trous.has(str(k)) and main.walk.blocked(c, 0.1))
	await view(stand, 0.2, 4.2, 0.55)
	main.player.face_toward(i.pos)
	await pause(0.5)
	await shot("trou")
	main.cam.dist = 2.6
	main.cam.pitch = 0.85
	main.cam.snap()
	await pause(0.3)
	await shot("trou_de_pres")
	var h: Interactable = main.digs._holes[k][1]
	var hushed: Array = main.inter._near(main.player.global_position).filter(func(x: Interactable) -> bool: return x != h)
	for v: Villager in main.folk.all.values():
		hushed.append(v.inter)
	for x: Interactable in hushed:
		x.enabled = false              # un passant ou une fleur à ses pieds passerait avant le trou
	main.refresh_action()
	print("[parcours] devant le trou : ", main.current.label if main.current else "rien")
	await check("on peut le reboucher", await wait(func(): return main.current == h, 2.0))
	await act()
	await pause(0.6)
	await wait(playing, 6.0)
	for x: Interactable in hushed:
		x.enabled = true
	await check("trou rebouche", not main.digs._holes.has(k) and not Jeu.monde.pris.trous.has(str(k)) and not main.walk.blocked(c, 0.1))
	await pause(0.4)
	await shot("trou_rebouche")


func e_arbres() -> void:
	## Ce que l'on voit dans un arbre est exactement ce qui tombe, pour chaque sorte d'arbre, de jour comme de nuit.
	await wait(playing, 6.0)
	var P := main.pickups
	var same := func() -> bool:
		for id: String in main.nature.trees:
			var a: Array = Array(P.cargo(id))
			var b: Array = P._hung.get(id, []).map(func(h: Array) -> String: return h[1])
			a.sort()
			b.sort()
			if a != b:
				return false
		return true
	await pause(0.3)
	await check("chaque arbre montre ce qu'il porte", same.call())
	# un insecte posé sur le tronc prend le bouton : on peut quand même secouer l'arbre
	main.bugs.clear()
	main.bugs._spawn = 1e6               # la suite compte les arbres, pas les insectes
	for t: String in main.nature.trees:
		var o: Dictionary = Jeu.monde.arbres[t]
		var side := Vector2(o.x + 0.95, o.z + 0.3)
		if o.t != "cerisier" or main.walk.blocked(side, 0.3) or P.cargo(t).is_empty():
			continue
		await view(side, 0.35, 7.6, 0.42)
		await tidy_ground()
		var d := (side - Vector2(o.x, o.z)).normalized()
		var land := func() -> void:
			main.bugs.clear()
			main.bugs.add("i_coccinelle", {"p": Vector2(o.x, o.z) + d * 0.17, "y": main.data.height(o.x, o.z) + 0.8, "mur": atan2(d.x, d.y), "stand": side})
		land.call()
		await check("l'insecte pose sur le tronc se propose", await wait(func(): return main.current != null and main.current.kind == "insecte", 2.0))
		await check("et l'on peut quand meme secouer l'arbre", main.hud._more.any(func(b: Bouton) -> bool: return b.text == "Secouer l'arbre"))
		await shot("insecte_sur_l_arbre")
		# ou y couper du bois : sans filet, l'insecte resterait là, et l'arbre ne donnerait jamais rien
		var axe := Jeu.has_tool("hache")
		if not axe:
			Jeu.state.outils.append("hache")
		main.refresh_action()
		var had := int(Jeu.state.stats.get("bois", 0))
		await wait(func(): return main.current != null and main.current.kind == "insecte", 2.0)
		await press_text("Couper du bois")
		await check("et y couper du bois", await wait(func(): return int(Jeu.state.stats.get("bois", 0)) > had, 6.0))
		await wait(playing, 6.0)
		# l'insecte s'envole pendant que le doigt est posé sur le bouton : le coup de hache part quand même
		had = int(Jeu.state.stats.get("bois", 0))
		await view(side, 0.35, 7.6, 0.42)
		land.call()
		main.refresh_action()
		await wait(func(): return main.current != null and main.current.kind == "insecte" and button(func(b): return b.text == "Couper du bois") != null, 3.0)
		await pause(0.3)
		var axe_b := button(func(b): return b.text == "Couper du bois")
		var under: Vector2 = axe_b.get_global_transform() * (axe_b.size * 0.5) if axe_b else Vector2.ZERO
		touch(under, true)
		await main._frames(3)
		main.bugs.clear()
		await wait(func(): return main.current == null or main.current.kind != "insecte", 2.0)
		await main._frames(3)
		touch(under, false)
		await check("l'insecte s'envole sous le doigt : on coupe quand meme", await wait(func(): return int(Jeu.state.stats.get("bois", 0)) > had, 6.0))
		await wait(playing, 6.0)
		await wait(func(): return P._fallen.is_empty(), 4.0)      # les bûches rejoignent le sac
		if not axe:
			Jeu.state.outils.erase("hache")
		await view(side, 0.35, 7.6, 0.42)
		land.call()
		main.refresh_action()
		await wait(func(): return main.current != null and main.current.kind == "insecte", 3.0)
		await press_text("Secouer l'arbre")
		await wait(playing, 5.0)
		await pause(1.0)
		await check("l'arbre a bien ete secoue", P.cargo(t).is_empty())
		break
	main.bugs.clear()
	# ce qui est déjà par terre, tombé pendant les étapes d'avant, ne compte pas
	var lying := func(x: String) -> int: return Jeu.count(x) + Jeu.stored(x) + P._fallen.filter(func(f: Array) -> bool: return is_instance_valid(f[0].data.node) and f[0].enabled and f[0].data.id == x).size()
	await check("aucun arbre n'est vide le matin", main.nature.trees.keys().all(func(id: String) -> bool: return not P.cargo(id).is_empty() or not main.nature.trees[id].get_meta("grown", true) or Jeu.monde.pris.fruits.has(id)))
	for kind: String in ["sapin", "cerisier", "palmier", "pommier", "etoile"]:
		if kind == "etoile":
			Clock.hour = 22.0
			main.day.apply(22.0)
			await pause(0.4)
			await check("la nuit, chaque arbre montre encore ce qu'il porte", same.call())
		var id := ""
		for t: String in main.nature.trees:
			var o: Dictionary = Jeu.monde.arbres[t]
			var free := not main.walk.blocked(Vector2(o.x + 0.95, o.z + 0.3), 0.3)
			if free and (o.t == kind or kind == "etoile" and P._stars.has(t)) and P.cargo(t).size() >= 2:
				id = t
				if "branche" in P.cargo(t):
					break
		if id == "":
			log_line("pas d'arbre pour : %s" % kind)
			continue
		var c: Dictionary = Jeu.monde.arbres[id]
		room_around(Vector2(c.x, c.z))
		await view(Vector2(c.x + 0.95, c.z + 0.3), 0.35, 7.6, 0.42)
		await tidy_ground()
		main.player.face_toward(Vector3(c.x, main.player.position.y, c.z))
		await check("%s : on peut le secouer" % kind, await wait(func(): return main.current != null and main.current.kind == "arbre" and main.current.data.tree == id, 2.0))
		var load := P.cargo(id)
		var told := {}
		for x in load:
			told[x] = load.count(x)
		await check("%s : le bouton annonce %s" % [kind, load], main.hud._act_row.find_children("*", "TextureRect", true, false).size() == told.size())
		await shot("arbre_" + kind)
		var before := {}
		for x: String in told:
			before[x] = lying.call(x)
		await act()
		await pause(0.30)
		await shot("arbre_%s_secoue" % kind)
		await wait(playing, 5.0)
		await pause(1.2)
		var got := {}
		for x: String in told:
			got[x] = lying.call(x) - before[x]
		await check("%s : il tombe ce que l'on voyait (%s)" % [kind, got], got == told)
		await check("%s : l'arbre est vide, on le dit" % kind, P.cargo(id).is_empty() and not P._hung.has(id))
	Clock.hour = 10.0
	main.day.apply(10.0)
	# une tente se monte, l'île se remplit de nouveau, pendant que les fruits tombent : rien ne se perd
	for t: String in main.nature.trees:
		if P.cargo(t).size() == 3:
			var o: Dictionary = Jeu.monde.arbres[t]
			var n: int = lying.call("pomme")
			var noted: int = Jeu.state.chute.size()
			if o.t == "pommier" and not main.walk.blocked(Vector2(o.x + 0.95, o.z + 0.3), 0.3):
				await view(Vector2(o.x + 0.95, o.z + 0.3), 0.35, 7.6, 0.42)
				P.shake(main.nature._inter[t], main.player.global_position)
				await pause(0.3)
				P.refresh()
				await pause(0.3)
				await check("trois objets notes pendant la chute", Jeu.state.chute.size() == noted + 3)
				await pause(4.0)
				await check("rien ne se perd si l'ile se remplit pendant la chute (%d)" % (lying.call("pomme") - n), lying.call("pomme") - n == 3)
				break
	main.bugs._spawn = 0.0


func _news(places: Array) -> Array:
	## Les objets ajoutés en 0.8 qui se posent à ces endroits.
	return Db.items.keys().filter(func(id: String) -> bool:
		var it: Dictionary = Db.items[id]
		return it.type == "meuble" and String(it.glb).begins_with("meubles_nouveau") and it.lieu in places)


func _place_out(id: String, around: Vector2) -> String:
	## Pose un objet dehors au premier endroit que le jeu accepte, avec de quoi se tenir devant ; renvoie son numéro.
	var front := Poses.half_of(Db.items[id]).y + 0.7
	for k in 1500:
		var q := around + Vector2.from_angle(k * 2.4) * sqrt(k) * 0.9
		if main.outside.check(id, q.x, q.y, 0.0) == "" and not main.walk.blocked(q + Vector2(0, front), 0.3) and not main.walk.find_path(main.player.pos2(), q + Vector2(0, front)).is_empty():
			return main.outside.add({"i": id, "x": q.x, "z": q.y, "r": 0.0, "v": k % maxi(1, Db.items[id]["var"].size()), "h": 0.0})
	return ""


func _place_in(id: String) -> String:
	## Pose un objet dans la pièce ou l'accroche à son mur, là où le jeu l'accepte.
	var P := main.room.poses
	var it: Dictionary = Db.items[id]
	var hf := Poses.half_of(it)
	for t in 600:
		if it.lieu == "mur":
			var a := deg_to_rad(180.0 + (float(t % 60) / 59.0 - 0.5) * 150.0)
			var w := main.room.snap_wall(Vector2(sin(a) * main.room.rx, cos(a) * main.room.rz) * 0.98)
			var h: float = [1.25, 1.0, 0.8, 1.5][(t / 60) % 4]
			if P.check(id, w.x, w.z, w.r, "", h) == "":
				return P.add({"i": id, "x": w.x, "z": w.z, "r": w.r, "v": 0, "h": h})
			continue
		var c := Vector2.from_angle(t * 2.4) * sqrt(t) * 0.12
		if P.check(id, c.x, c.y, 0.0) == "" and not main.room.walk.blocked(P.origin + c + Vector2(0, hf.y + 0.4), 0.2):
			return P.add({"i": id, "x": c.x, "z": c.y, "r": 0.0, "v": 0, "h": 0.0})
	return ""


func _stand_by(i: Interactable) -> bool:
	## Devant la chose, comme si l'on venait d'y marcher.
	var c := Vector2(i.pos.x, i.pos.z)
	for k in 48:
		var q := c + Vector2.from_angle(PI * 0.5 + k * 2.4) * (0.35 + 0.045 * k)
		if not main.player.walk.blocked(q, 0.2) and q.distance_to(c) < i.radius:
			main.player.teleport(q, (c - q).normalized())
			if await wait(func(): return main.current == i, 0.6):
				await pause(0.2)
				if main.current == i:        # entre deux places voisines, le bouton doit s'être décidé
					return true
	return false


func _try_seats(poses: Poses, p: String, name_: String) -> void:
	## Chaque place assise : on s'y assoit à la bonne hauteur, puis on se relève sans rester coincé.
	var seats: Array = poses._acts[p].filter(func(i: Interactable) -> bool: return i.kind == "assise")
	for k in seats.size():
		var i: Interactable = seats[k]
		if not await _stand_by(i):
			await check("%s, place %d : a portee" % [name_, k + 1], false)
			continue
		await act()
		await pause(0.6)
		var good := main.player.sitting and main.player.pos2().distance_to(i.data.at) < 0.05 and absf(main.player.global_position.y - float(i.data.y)) < 0.05
		var where := "%s, place voulue %s, obtenue %s" % [main.player.sitting, i.data.at, main.player.pos2()]
		if k == 0:
			await shot("assis_" + name_)
		await act()
		await pause(0.4)
		var free := not main.player.sitting and not main.player.walk.blocked(main.player.pos2(), 0.14)
		await check("%s, place %d : on s'assoit et on se releve%s" % [name_, k + 1, "" if good and free else " (assis %s, debout %s)" % [where, free]], good and free)


func e_nouveautes() -> void:
	## Les nouveaux objets : chacun se pose là où le jeu l'annonce, s'affiche, et fait ce que dit son bouton.
	await wait(playing, 8.0)
	_sky(AVRIL, "soleil", 11.0)
	main.folk.place_all()
	var here := main.player.pos2()
	for v: Villager in main.folk.all.values():
		v.inter.enabled = false              # personne ne vient bavarder pendant l'essai, ni pousser le personnage
		v.set_process(false)
		v.visible = false
	main.pets._drop_find()
	main.pets._walked = -100000.0            # le compagnon ne déterre rien juste à côté du siège que l'on essaie,
	main.bugs.clear()
	main.bugs._spawn = 1e6                   # et aucune fourmi ne prend le bouton
	var all := _news(["dehors", "partout", "dedans", "mur"])
	var bare := all.filter(func(id: String) -> bool: return Modeles.item(id) == null or not ResourceLoader.exists("res://assets/icons/objets/%s.png" % id) or String(Db.items[id].desc).length() < 10)
	await check("%d nouveaux objets, tous avec leur modele, leur image et leur description %s" % [all.size(), bare], all.size() == 106 and bare.is_empty())
	# dehors : tous, l'un après l'autre
	var poses: Poses = main.outside
	var out := _news(["dehors", "partout"])
	var no := []
	for id: String in out:
		var p := _place_out(id, here)
		if p == "" or not poses._e.has(p):
			no.append(id)
			continue
		if not Db.items[id].get("plat", false) and float(Db.items[id].h) > 0.05 and poses._shapes.get(p, []).is_empty():
			no.append(id + " (sans obstacle)")
		poses.remove(p)
	await check("dehors, %d objets se posent sur l'ile %s" % [out.size(), no], no.is_empty())
	await check("un objet de maison est refuse dehors", poses.check("baby_foot", here.x, here.y, 0.0) == "Cet objet se pose dans la maison")
	for id: String in ["bain_nordique", "piscine", "tourniquet", "bascule", "chaise_jardin", "botte_foin", "coussins", "fauteuil_club"]:
		var p := _place_out(id, here)
		await _try_seats(poses, p, id)
		poses.remove(p)
	# trampoline : on monte, on redescend d'où l'on vient
	var t := _place_out("trampoline", here)
	var tr: Interactable = poses._acts[t][0]
	await _stand_by(tr)
	var from := main.player.pos2()
	var ground := main.player.global_position.y
	await check("trampoline : le bouton propose de rebondir", main.current == tr and tr.label == "Rebondir")
	await act()
	var high := 0.0
	var seen := false
	for k in 400:
		await get_tree().process_frame
		high = maxf(high, main.player.global_position.y - ground)
		if high > 1.7 and not seen:
			seen = true
			await shot("trampoline")
		if k > 5 and not main.player.aloft and playing():
			break
	await check("trampoline : %.2f m de haut, puis retour au point de depart" % high, high > 1.8 and main.player.pos2().distance_to(from) < 0.1 and absf(main.player.global_position.y - ground) < 0.05 and not main.player.locked)
	poses.remove(t)
	# lampes, pièces qui tournent
	var l := _place_out("phare", here)
	var turn: Node3D = poses._extra[l]
	var b0 := turn.basis
	await pause(0.5)
	await check("la lentille du phare tourne", not turn.basis.is_equal_approx(b0))
	var sw: Interactable = poses._acts[l][0]
	await _stand_by(sw)
	await act()
	await pause(0.4)
	await check("le phare s'eteint", poses.store[l].get("off", false))
	await _stand_by(poses._acts[l][0])
	await act()
	await pause(0.4)
	await check("le phare se rallume", not poses.store[l].get("off", false))
	poses.remove(l)
	for v: Villager in main.folk.all.values():
		v.inter.enabled = true
		v.set_process(true)
		v.visible = true
	main.folk.place_all()


func e_nouveaux_meubles() -> void:
	## Les mêmes, dans la maison : pose, places assises, borne d'arcade, instruments, coiffeuse et lits superposés.
	await wait(playing, 8.0)
	var no := []
	main._enter_room_now("maison:salon")
	await pause(0.4)
	var R := main.room.poses
	var keep := R.store.duplicate(true)
	for id: String in R.store.keys():
		R.remove(id)
	var inn := _news(["dedans", "partout", "mur"])
	for id: String in inn:
		var p := _place_in(id)
		if p == "" or not R._e.has(p):
			no.append(id)
			continue
		R.remove(p)
	await check("dans la maison, %d objets se posent (salon de %.1f m) %s" % [inn.size(), main.room.rx * 2.0, no], no.is_empty())
	await check("un objet d'exterieur est refuse dedans", R.check("serre", 0.0, 0.0, 0.0) == "Cet objet se pose dehors")
	for id: String in ["canape_angle", "chaise_bureau", "tabouret_bar", "fauteuil_club", "coussins"]:
		var p := _place_in(id)
		await _try_seats(R, p, id)
		R.remove(p)
	# borne et flipper : deux jeux
	for id: String in ["borne_arcade", "flipper"]:
		var p := _place_in(id)
		await _stand_by(R._acts[p][0])
		await act()
		await wait(func(): return main.panel is ChoixPanel, 4.0)
		await pause(0.4)
		await check("%s : deux jeux proposes" % id, main.panel is ChoixPanel and main.panel.options.size() == 2)
		if id == "borne_arcade":
			await shot("borne_arcade")
			await press_tile("Les paires de l'île")
			await check("la partie s'ouvre", await wait(func(): return main.panel is PairesPanel, 5.0))
		await shut()
		R.remove(p)
	# instruments
	for id: String in ["guitare", "batterie", "harpe", "piano_queue"]:
		var p := _place_in(id)
		await _stand_by(R._acts[p][0])
		await act()
		var opened := await wait(func(): return main.panel is ChoixPanel, 4.0)
		await pause(0.3)
		await check("%s : on choisit un air" % id, opened)
		await shut()
		R.remove(p)
	# coiffeuse : l'armoire à habits
	var d := _place_in("coiffeuse")
	await _stand_by(R._acts[d][0])
	await act()
	await check("coiffeuse : on se change", await wait(func(): return main.panel is Createur, 5.0))
	await pause(0.8)
	await shot("coiffeuse")
	await shut()
	await pause(0.6)                     # le dressing finit de glisser hors de l'écran
	R.remove(d)
	# lits superposés : on dort en bas
	var e := _place_in("lits_superposes")
	Clock.hour = 21.0
	var day := Clock.tour
	await _stand_by(R._acts[e][0])
	await act()
	await wait(func(): return main.box.is_open(), 4.0)
	await wait(func(): return main.box._wait_choice and not main.box._typing, 6.0)
	await press_text("Dormir un peu")
	await pause(1.6)
	await shot("lits_superposes")
	await wait(func(): return main.mode == Main.Mode.JEU and playing(), 20.0)
	await check("lits superposes : on y dort bien", Clock.tour == day + 1)
	R.remove(e)
	for id: String in keep:
		R.store[id] = keep[id]
		R.put(id)
	main._leave_room_now()
	await wait(playing, 6.0)


func _want(kind: String, seconds := 6.0) -> bool:
	## Attend que le bouton propose ce genre d'action.
	return await wait(func(): return playing() and main.current != null and main.current.kind == kind, seconds)


func _swatch(p: CompagnonPanel, row: int, i: int) -> void:
	## Touche une pastille : « row » est le rang de la rangée de cases dans la fenêtre.
	var rows := p._list.get_children().filter(func(c: Node) -> bool: return c is HFlowContainer)
	var c: Control = rows[row].get_child(i)
	p._sc.ensure_control_visible(c)
	await pause(0.25)
	await press_node(c)
	await pause(0.2)


func e_compagnon() -> void:
	## Adopter chez Brume, se faire suivre, câliner, lancer la balle, nourrir, suivre son flair, lui faire un lit.
	await wait(playing, 8.0)
	Jeu.state.erase("compagnons")
	for k: String in ["compagnons", "caresses", "balles", "flair", "gateries"]:
		Jeu.state.stats.erase(k)
	main.pets.bring()
	await check("chapitre ouvert, premiere etape : adopter", not Guide.waits("adopter") and Quetes.info("pas:adopter").besoins.is_empty())
	Clock.hour = 11.0
	main.folk.place_all()
	main._enter_room_now("jardinerie")
	await pause(0.8)
	var i: Interactable = null
	for c: Array in main.room.inter._cells.values():
		for x: Interactable in c:
			if x.kind == "refuge":
				i = x
	await check("le coin des compagnons est chez Brume (%d petits)" % main.pets._pups.size(), i != null and main.pets._pups.size() >= 3)
	await check("on peut s'en approcher", await _stand_by(i))
	await pause(0.6)
	await shot("compagnon_refuge")
	await act()
	await wait(func(): return main.panel is CompagnonPanel, 4.0)
	await pause(0.6)
	await shot("compagnon_choix")
	var p := main.panel as CompagnonPanel
	await _swatch(p, 0, 1)
	await check("le chaton est choisi", p.draft.e == "chaton" and p._beast.espece == "chaton")
	await _swatch(p, 1, 7)
	await _swatch(p, 3, 5)
	p._name.text = "merde"
	p.draft.n = "merde"
	await press_node(p._ok)
	await pause(0.3)
	await check("un gros mot n'est pas un nom", Compagnons.all().is_empty() and p._note.text != "")
	p._name.text = "Moka"
	p.draft.n = "Moka"
	await pause(0.3)
	await shot("compagnon_couleurs")
	await press_node(p._ok)
	await wait(playing, 6.0)
	var mine := Compagnons.current()
	await check("adopte : %s, %s" % [mine.get("n"), mine.get("e")], mine.get("n") == "Moka" and mine.get("e") == "chaton" and int(mine.p) == 7 and int(mine.c) == 5)
	await check("il est la, a cote de nous", main.pets.pet != null and main.pets.pet.pos2().distance_to(main.player.pos2()) < 2.2)
	await pause(1.6)
	await shot("compagnon_adopte")
	await leave_shop()
	await wait(playing, 5.0)
	main.player.teleport(Vector2(-21.0, 14.0), Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.snap()
	main.pets.bring()
	await pause(0.5)
	# il suit
	var pet := main.pets.pet
	await go_near(main.player.pos2() + Vector2(1.5, -5), 0.8, 12.0)
	await pause(1.2)
	await check("il suit nos pas (%.1f m)" % pet.pos2().distance_to(main.player.pos2()), pet.pos2().distance_to(main.player.pos2()) < 2.2)
	await check("il a les pattes par terre", absf(pet.global_position.y - main.walk.height(pet.pos2().x, pet.pos2().y)) < 0.06)
	await shot("compagnon_suit")
	# câlin
	await check("arrete, on peut le caliner", await _want("compagnon"))
	await act()
	await pause(0.7)
	await shot("compagnon_calin")
	await wait(playing, 5.0)
	await check("un calin compte (%d)" % int(Compagnons.current().a), int(Compagnons.current().a) == 1 and int(Jeu.state.stats.caresses) == 1)
	# balle
	await _want("compagnon")
	await press_icon("balle")
	await pause(1.4)
	await shot("compagnon_balle")
	await wait(func(): return int(Jeu.state.stats.get("balles", 0)) == 1, 14.0)
	await check("la balle est rapportee", int(Jeu.state.stats.get("balles", 0)) == 1 and not main.pets._game)
	# repas
	Jeu.state.bag = []
	Jeu.add_item("poisson_grille", 1, true)
	Jeu.add_item("pomme", 2, true)
	await _want("compagnon")
	await press_icon("manger")
	await wait(func(): return main.panel is ChoixPanel, 4.0)
	await pause(0.4)
	await shot("compagnon_repas")
	var a0 := int(Compagnons.current().a)
	await press_tile("Poisson grillé")
	await wait(playing, 8.0)
	await check("il adore le poisson grille (+%d)" % (int(Compagnons.current().a) - a0), int(Compagnons.current().a) == a0 + 5 and Jeu.total("poisson_grille") == 0)
	# la partie change au milieu d'un repas : rien ne casse, et l'on reprend la main
	var with_us := int(Compagnons.store().avec)
	main.pets._feed("pomme")
	await pause(0.3)
	Compagnons.store().avec = -1
	await check("plus de compagnon au milieu du repas : on reprend la main", await wait(func(): return not main._busy and not main.player.locked, 4.0))
	Compagnons.store().avec = with_us
	main.pets.bring()
	await wait(func(): return main.pets.pet != null, 4.0)
	# un endroit qui n'existe plus ne nous perd pas
	var here := main.player.pos2()
	main.player.teleport(Vector2.INF)
	await check("on ne part jamais nulle part", main.player.pos2() == here)
	# flair
	main.pets._walked = 9999.0
	main.player.stop_path()
	await wait(func(): return not main.pets._find.is_empty(), 6.0)
	await check("il a senti quelque chose", not main.pets._find.is_empty())
	if not main.pets._find.is_empty():
		await wait(func(): return main.pets._find.get("stage", "") == "la", 8.0)
		await pause(0.5)
		await shot("compagnon_flair")
		var f: Interactable = main.pets._find.i
		await go_near(Vector2(f.pos.x, f.pos.z), 1.0, 10.0)
		main.player.stop_path()
		main.player.face_toward(f.pos)
		await check("on le rejoint", await _want("flair"))
		await act()
		await wait(func(): return int(Jeu.state.stats.get("flair", 0)) == 1, 6.0)
		await wait(playing, 6.0)
		await check("une trouvaille de plus dans le sac", int(Jeu.state.stats.get("flair", 0)) == 1)
	# à la maison
	main._enter_room_now("maison:salon")
	await pause(0.4)
	var bed := await _place_in("panier_compagnon")
	await check("le panier tient dans le salon", bed != "")
	await check("il est entre avec nous", main.pets.pet != null and main.pets.pet.pos2().distance_to(main.player.pos2()) < 2.5)
	main.open_animals()
	await pause(0.6)
	await shot("compagnon_fiche")
	await press_text("Reste à la maison")
	await pause(0.3)
	await shut()
	await check("il reste a la maison", main.pets.pet == null and main.pets.at_home.size() == 1)
	Clock.hour = 23.0
	await wait(func(): return main.pets.at_home[0].bete.pose == Bete.Pose.DORT and main.pets.at_home[0].pos2().distance_to(main.pets.at_home[0].bed) < 0.1, 20.0)
	await check("la nuit, il dort dans son panier", main.pets.at_home[0].pos2().distance_to(main.pets.at_home[0].bed) < 0.1)
	await pause(1.0)
	await shot("compagnon_dodo")
	Clock.hour = 10.0
	Compagnons.choose(0)
	main.pets.refresh()
	await leave_shop()
	await wait(playing, 5.0)
	# en véhicule, dans l'eau, et de l'autre côté : il ne se perd jamais
	main.player.teleport(Vector2(-21.0, 14.0), Vector2(0, 1))
	await pause(0.4)
	main.player.teleport(Vector2(-7.6, -0.4), Vector2(0, 1))
	await pause(1.0)
	await check("apres un grand saut, il nous retrouve", main.pets.pet.pos2().distance_to(main.player.pos2()) < 2.2)
	await wait(func(): return Guide.store().has("panier") and Guide.store().has("balle"), 12.0)
	await check("les etapes du chapitre se cochent", ["adopter", "caliner", "balle", "panier", "flair"].all(func(x: String) -> bool: return Guide.store().has(x)))


func _stroke(points: Array) -> void:
	## Trait du doigt sur la toile, de case en case.
	var t: Toile = (_top_panel() as DessinPanel).toile
	var at := func(c: Vector2) -> Vector2: return t.get_global_transform() * ((c + Vector2(0.5, 0.5)) * t.size.x / 16.0)
	touch(at.call(points[0]), true)
	await get_tree().process_frame
	for k in range(1, points.size()):
		var a: Vector2 = at.call(points[k - 1])
		var b: Vector2 = at.call(points[k])
		move(b, b - a)
		await get_tree().process_frame
	touch(at.call(points[-1]), false)
	await get_tree().process_frame


func _top_panel() -> Panneau:
	return main._front_panel(main.panel) if main.panel is Panneau else null


func e_motifs() -> void:
	## Le carnet à dessin : peindre avec le doigt, garder, porter, poser sur un tapis, un tableau, un drapeau et un mur.
	await wait(playing, 8.0)
	Jeu.state.erase("motifs")
	for k: String in ["dessins", "dessins_portes", "dessins_poses", "dessins_murs"]:
		Jeu.state.stats.erase(k)
	Jeu.state.eclats = Jeu.threshold(7)
	Jeu.state.songes = 5000
	Clock.hour = 11.0
	main.folk.place_all()
	await check("le chapitre est ouvert", not Guide.waits("dessiner"))
	# chez Boréal : le chevalet et le tee-shirt
	main._enter_room_now("couture")
	await pause(0.8)
	var easel := _thing("dessin")
	await check("un chevalet chez Boreal", easel != null and await _stand_by(easel))
	await pause(0.4)
	await shot("motifs_chevalet")
	await act()
	await wait(func(): return main.panel is DessinsPanel, 4.0)
	await pause(0.6)
	await shot("motifs_carnet_vide")
	var book := main.panel as DessinsPanel
	await check("le carnet est vide, quatre pages", Motifs.all().is_empty() and Motifs.places() == 4)
	# un nouveau dessin, au doigt
	var fresh: Case = book._list.find_child("Nouveau", true, false)
	await press_node(fresh)
	await wait(func(): return _top_panel() is DessinPanel, 4.0)
	await pause(0.5)
	var p := _top_panel() as DessinPanel
	await press_node(p._btn.miroir)
	await press_node(p._colors.get_child(6))
	await _stroke([Vector2(7, 2), Vector2(2, 7), Vector2(2, 11), Vector2(5, 13), Vector2(7, 13)])
	await check("le trait suit le doigt, en miroir", Motifs.cell(p.toile.code(), 7, 2) == 7 and Motifs.cell(p.toile.code(), 8, 2) == 7 and Motifs.cell(p.toile.code(), 2, 9) == 7 and Motifs.cell(p.toile.code(), 13, 9) == 7)
	await press_node(p._btn.seau)
	await press_node(p._colors.get_child(3))
	await _stroke([Vector2(7, 8)])
	await check("le seau remplit l'interieur seulement", Motifs.cell(p.toile.code(), 8, 8) == 4 and Motifs.cell(p.toile.code(), 0, 0) == 0)
	await press_node(p._btn.crayon)
	await press_node(p._colors.get_child(14))
	await _stroke([Vector2(5, 7), Vector2(5, 8)])
	await _stroke([Vector2(6, 11), Vector2(7, 11)])
	await press_node(p._colors.get_child(0))
	await _stroke([Vector2(4, 10)])
	await pause(0.3)
	await shot("motifs_atelier")
	var before := p.toile.code()
	await press_node(p._btn.corbeille)
	await check("tout s'efface", Motifs.is_empty(p.toile.code()))
	await press_node(p._btn.annuler)
	await check("et tout revient", p.toile.code() == before)
	await press_node(p._next)
	await pause(0.3)
	await check("une autre palette, le meme dessin", p.toile.palette == 1 and p.toile.code().substr(1) == before.substr(1))
	await press_node(p._prev)
	# fermer par erreur ne perd rien
	main._go_back()
	await wait(func(): return _top_panel() is Question, 3.0)
	await check("on demande avant de fermer", _top_panel() is Question)
	await press_text("Continuer")
	await wait(func(): return _top_panel() is DessinPanel, 3.0)
	await pause(0.5)
	p._name.text = "Mon œuf"
	await press_node(p._ok)
	await wait(func(): return _top_panel() is DessinsPanel, 4.0)
	await pause(0.5)
	await check("le dessin est dans le carnet", Motifs.all().size() == 1 and Motifs.all()[0].n == "Mon œuf" and Motifs.all()[0].d == before and int(Jeu.state.stats.get("dessins", 0)) == 1)
	# un modèle, puis le tee-shirt
	var fox: Case = book._list.find_child("Modele6", true, false)
	book._sc.ensure_control_visible(fox)
	await pause(0.3)
	await press_node(fox)
	await pause(0.3)
	await press_text("Partir de ce modèle")
	await wait(func(): return _top_panel() is DessinPanel, 4.0)
	await pause(0.3)
	await press_node((_top_panel() as DessinPanel)._ok)
	await wait(func(): return _top_panel() is DessinsPanel, 4.0)
	await pause(0.4)
	await check("deux dessins", Motifs.all().size() == 2)
	await press_text("Porter")
	await pause(0.4)
	await check("sans tee-shirt a dessin, on dit ou le trouver", book._sub.text.contains("Boréal"))
	await shot("motifs_carnet")
	Jeu.state.outfits.append(Motifs.TEE)
	await press_text("Porter")
	await wait(func(): return _top_panel() is ChoixPanel, 4.0)
	await pause(0.4)
	await press_tile_in(_top_panel(), "Au milieu")
	await wait(func(): return _top_panel() is DessinsPanel, 4.0)
	await check("le tee-shirt porte le dessin", Jeu.state.look.top[0] == Motifs.TEE and Jeu.state.look.motif == Motifs.all()[1].d and int(Jeu.state.look.motif_p) == 0)
	await shut()
	main.player.face_toward(main.cam.cam.global_position)
	main.cam.dist = 3.2
	await pause(0.8)
	await shot("motifs_tee")
	await leave_shop()
	await wait(playing, 5.0)
	# dehors : un drapeau et un tapis
	main.player.teleport(Vector2(-21.0, 14.0), Vector2(0, 1))
	main.cam.yaw = 0.0
	main.cam.snap()
	await pause(0.5)
	var flag_ := _place_out("drapeau_motif", main.player.pos2() + Vector2(1.5, -3.0))
	var rug := _place_out("tapis_motif", main.player.pos2() + Vector2(-2.0, -3.0))
	await check("un drapeau et un tapis se posent dehors", flag_ != "" and rug != "")
	await check("le dernier dessin choisi s'y met tout seul", Jeu.monde.poses[flag_].m == Motifs.all()[1].d)
	var it := _any_kind_of("dessin", rug)
	await check("on touche le tapis", await _stand_by(it))
	await act()
	await wait(func(): return main.panel is DessinsPanel, 4.0)
	await pause(0.5)
	await press_node((main.panel as DessinsPanel)._list.find_child("Mien0", true, false))
	await pause(0.2)
	await shot("motifs_choix")
	await press_text("Mettre ici")
	await wait(playing, 5.0)
	await check("le tapis montre le premier dessin", Jeu.monde.poses[rug].m == before and int(Jeu.state.stats.get("dessins_poses", 0)) == 1)
	var f: Dictionary = Jeu.monde.poses[flag_]
	await view(Vector2(f.x, f.z) + Vector2(-0.6, 1.6), 0.0, 5.0, 0.28)
	await pause(0.8)
	await shot("motifs_dehors")
	# chez soi : le mur et un tableau
	main._enter_room_now("maison:salon")
	await pause(0.6)
	var frame := await _place_in("tableau_motif")
	await check("le tableau tient au mur", frame != "" and main.room.poses.store[frame].m == before)
	main.chantier.open()
	await wait(func(): return main.chantier.active and main.chantier.ui != null, 5.0)
	await pause(0.5)
	main.chantier.ui.show_tab("papier")
	await pause(0.4)
	await shot("motifs_papiers")
	await press_node(main.chantier.ui._cards.get_child(0))
	await pause(0.6)
	var wall := main.chantier.ui.find_children("*", "DessinsPanel", true, false)
	await check("la premiere carte ouvre le carnet", wall.size() == 1)
	if not wall.is_empty():
		await press_node((wall[0] as DessinsPanel)._list.find_child("Mien0", true, false))
		await press_text("Mettre au mur")
		await pause(0.8)
	await check("le dessin est sur les murs", Jeu.monde.maison.pieces.salon.dessin == before and int(Jeu.state.stats.get("dessins_murs", 0)) == 1)
	main.chantier.close()
	await wait(playing, 6.0)
	await pause(0.6)
	await shot("motifs_salon")
	await wait(func(): return Guide.store().has("mur_dessin"), 8.0)
	await check("le chapitre est fini", Guide.store().has("fin_dessin"))
	await leave_shop()


func press_tile_in(p: Node, title: String) -> void:
	for t in p.find_children("*", "Tuile", true, false):
		if t.get_meta("id", "") == title:
			await tap(t.get_global_transform() * (t.size * 0.5))
			return
	await check("trouver la tuile « %s »" % title, false)


func _any_kind_of(kind: String, pose: String) -> Interactable:
	for c: Array in main.inter._cells.values():
		for i: Interactable in c:
			if i.kind == kind and i.data.get("pose", "") == pose:
				return i
	return null


func _thing(kind: String, pick := Callable()) -> Interactable:
	## Première action de ce genre dans la pièce où l'on est.
	for c: Array in main.room.inter._cells.values():
		for i: Interactable in c:
			if i.kind == kind and i.enabled and (not pick.is_valid() or pick.call(i)):
				return i
	return null


func _go_to(i: Interactable, r := 0.0) -> bool:
	## Marche jusqu'à cette chose, puis se tourne vers elle.
	if i == null:
		return false
	var c := Vector2(i.pos.x, i.pos.z)
	var at: Vector2 = i.stand if i.stand != Vector2.INF else c
	main.player.go_to(at)
	await wait(func(): return main.current == i and main.player.pos2().distance_to(c) < i.radius * 0.8 or main.player.path.is_empty(), 25.0)
	main.player.stop_path()
	main.player.face_toward(i.pos)
	await pause(0.25)
	if main.current != i:
		return await _stand_by(i)
	return true


func _pass(to: String) -> bool:
	## Marche jusqu'au passage vers cette salle, et le franchit.
	var i := _thing("tunnel", func(x: Interactable) -> bool: return x.data.vers == to)
	if i == null or not await _go_to(i):
		return false
	await act()
	await wait(func(): return main._busy, 2.0)
	await wait(playing, 8.0)
	return main.inside and main.room.lieu == "grotte:" + to


func _dig_way(door: String) -> bool:
	## Donne des coups de pioche jusqu'à ce que le passage s'ouvre.
	for k in 4:
		var i := _thing("obstacle", func(x: Interactable) -> bool: return x.data.porte == door)
		if i == null:
			break
		if not await _go_to(i):
			return false
		await act()
		await pause(0.3)
		await wait(playing, 6.0)
	return Cavernes.opened(door)


func e_grotte() -> void:
	## La grotte, du casque de mineur jusqu'au nid : tout s'ouvre avec les gestes du jeu, et l'œuf éclot.
	await wait(playing, 8.0)
	for k: String in ["grotte"]:
		Jeu.state.erase(k)
		Jeu.monde.erase(k)
		Jeu.monde.pris.erase(k)
	Jeu.state.eclats = Jeu.threshold(11)
	Jeu.state.outils.erase("lampe")
	Jeu.state.bag = []
	Clock.hour = 11.0
	var door := main.batiments.threshold("grotte")
	await check("l'entree est sur l'ile, reliee aux rues", door != Vector2.INF and main.walk.connected(main.batiments.threshold("maison"), door) and Voirie.near(main.world.data, Voirie.network(main.world.data, Jeu.monde), door))
	await view(door + Vector2(0.6, 1.4), 0.0, 8.5, 0.34)
	await pause(0.6)
	await shot("grotte_entree")
	var i := _any_kind("porte")
	for c: Array in main.inter._cells.values():
		for x: Interactable in c:
			if x.data.get("lieu", "") == "grotte" or String(x.label).contains("grotte"):
				i = x
	await check("on se tient devant (%s)" % (main.current.label if main.current else "rien"), await _stand_at(i))
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	var said := await talk_through()
	await check("niveau 11 : les pierres bouchent encore le fond", not main.inside and str(said).contains("niveau 12"))
	Jeu.state.eclats = Jeu.threshold(12)
	await check("niveau 12 : le chapitre s'ouvre", not Guide.waits("entrer_grotte") and Quetes.place("pas:entrer_grotte", main) == door)
	await _stand_at(i)
	await act()
	await wait(func(): return main.inside and playing(), 8.0)
	await check("on entre dans le vestibule", main.inside and main.room.lieu == "grotte:seuil" and main.caves.cave != null)
	await pause(1.0)
	await shot("grotte_seuil")
	await wait(func(): return Guide.store().has("entrer_grotte"), 4.0)
	await check("premiere etape cochee", Guide.store().has("entrer_grotte"))
	# la fresque
	await check("la fresque est la", await _go_to(_thing("fresque")))
	await pause(0.5)
	await shot("grotte_fresque")
	await act()
	await wait(func(): return main.panel is FresquePanel, 4.0)
	await pause(0.5)
	await shot("grotte_fresque_lue")
	await shut()
	# du quartz
	var had := Jeu.total("quartz") + Jeu.total("amethyste") + Jeu.total("cristal")
	for k in 6:
		var c := _thing("cristal")
		if c == null:
			break
		await _go_to(c)
		await act()
		await pause(0.3)
		await wait(playing, 6.0)
		if k == 0:
			await shot("grotte_quartz")
	await check("les cristaux du vestibule suffisent pour une lampe (%d quartz)" % Jeu.total("quartz"), Jeu.total("quartz") >= 2 and Jeu.total("quartz") + Jeu.total("amethyste") + Jeu.total("cristal") > had)
	await check("ils ne repoussent pas tout de suite", _thing("cristal") == null)
	# l'éboulis, puis le noir
	await check("l'eboulis tombe en trois coups", await _dig_way("eboulis"))
	await pause(0.6)
	await shot("grotte_eboulis_ouvert")
	var t := _thing("tunnel", func(x: Interactable) -> bool: return x.data.vers == "galerie")
	await _go_to(t)
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	said = await talk_through()
	await check("sans lampe, on ne va pas plus loin", main.room.lieu == "grotte:seuil" and Jeu.knows("lampe") and str(said).contains("lampe"))
	Jeu.add_item("bois", 3, true)
	Jeu.add_item("minerai", 2, true)
	await wait(playing, 5.0)
	await check("la lampe se fabrique avec ce que l'on a", Besoins.sentence(Besoins.rows({"mat": Db.recettes.lampe.mat})) == "")
	for m: String in Db.recettes.lampe.mat:
		Jeu.use(m, int(Db.recettes.lampe.mat[m]))
	Jeu.state.outils.append("lampe")
	main.caves._show_lamp()
	await pause(0.4)
	await shot("grotte_lampe")
	# la galerie et l'écho
	await check("la galerie", await _pass("galerie"))
	await pause(0.8)
	await shot("grotte_galerie")
	await check("la conque", await _go_to(_thing("conque")))
	await act()
	await pause(2.4)
	await shot("grotte_echo")
	await wait(playing, 12.0)
	var tune := Cavernes.tune_of()
	await check("on a entendu la chanson", main.caves._heard and main.caves._tune == tune)
	# une fausse note d'abord
	var wrong := (tune[0] + 1) % 5
	await _go_to(_thing("cloche", func(x: Interactable) -> bool: return int(x.data.k) == wrong))
	await act()
	await wait(playing, 5.0)
	await check("une fausse note : on recommence, sans rien perdre", main.caves._at == 0 and main.caves._heard and not Cavernes.opened("echo"))
	for n in tune:
		var bell := _thing("cloche", func(x: Interactable) -> bool: return int(x.data.k) == n)
		await check("cloche %d a portee" % n, await _go_to(bell))
		await act()
		await pause(0.3)
		await wait(playing, 9.0)
	await check("la chambre de l'echo est ouverte", Cavernes.opened("echo") and int(Jeu.state.stats.get("chansons", 0)) == 1)
	await check("la chambre", await _pass("secret_echo"))
	await pause(0.8)
	await shot("grotte_chambre")
	await check("le coffre", await _go_to(_thing("coffre_grotte")))
	var coins := int(Jeu.state.songes)
	await act()
	await pause(1.6)
	await shot("grotte_coffre")
	await wait(playing, 14.0)
	await check("un carillon et des piecettes", int(Jeu.stock.get("carillon_lune", 0)) == 1 and int(Jeu.state.songes) >= coins + 600)
	await check("il ne s'ouvre qu'une fois", _thing("coffre_grotte") == null)
	await check("retour a la galerie", await _pass("galerie"))
	# le lac
	await check("le lac", await _pass("lac"))
	await pause(0.8)
	await shot("grotte_lac")
	var tear := _thing("larme")
	await check("la larme de lune, au bout du gue", await _go_to(tear))
	await pause(0.3)
	await shot("grotte_larme")
	await act()
	await pause(0.5)
	await wait(playing, 12.0)
	await check("une larme de lune", Jeu.total("larme_lune") == 1 and _thing("larme") == null)
	await check("derriere la cascade", await _pass("secret_cascade"))
	await pause(0.8)
	await shot("grotte_cascade")
	await _go_to(_thing("coffre_grotte"))
	await act()
	await pause(1.0)
	await wait(playing, 14.0)
	await check("deux morceaux de la fresque", Cavernes.secrets_found() == 2)
	await check("retour au lac", await _pass("lac"))
	# la salle des cristaux
	await check("la salle des cristaux", await _pass("cristaux"))
	await pause(0.8)
	await shot("grotte_cristaux")
	for k in 3:
		var turns := posmod(int(Cavernes.RIGHT[k]) - Cavernes.prisms()[k], 8)
		var prism := _thing("prisme", func(x: Interactable) -> bool: return int(x.data.k) == k)
		await check("prisme %d a portee" % (k + 1), await _go_to(prism))
		for n in turns:
			await act()
			await pause(0.2)
			await wait(playing, 9.0)
		if k == 1:
			await shot("grotte_prismes")
	await wait(playing, 10.0)
	await check("la porte de lune est ouverte", Cavernes.opened("lune") and int(Jeu.state.stats.get("prismes", 0)) == 1)
	await pause(0.5)
	await shot("grotte_porte_lune")
	var short := _thing("obstacle", func(x: Interactable) -> bool: return x.data.porte == "raccourci")
	await check("la pierre du raccourci", await _go_to(short))
	await act()
	await pause(0.5)
	await wait(playing, 8.0)
	await check("elle a roule", Cavernes.opened("raccourci"))
	# de quoi réchauffer l'œuf
	await check("le nid", await _pass("nid"))
	await pause(0.8)
	await shot("grotte_nid")
	await check("l'oeuf attend", Cavernes.egg_step() == 1 and await _go_to(_thing("nid")))
	Jeu.add_item("quartz", 4, true)
	Jeu.add_item("champilune", 6, true)
	for k in 3:
		await _go_to(_thing("nid"))
		await act()
		await wait(func(): return main.box.is_open(), 4.0)
		await talk_through(["Donner"])
		await pause(0.6)
		if k < 2:
			await wait(playing, 6.0)
			await check("chaleur %d" % (k + 1), Cavernes.egg_step() == k + 2)
	await pause(2.6)
	await shot("grotte_oeuf")
	await wait(func(): return main.panel is CompagnonPanel, 14.0)
	await pause(0.6)
	await shot("grotte_dragonnet_nom")
	var p := main.panel as CompagnonPanel
	await check("il est ne : a nous de choisir son nom", p != null and p.gift == "dragonnet")
	if p:
		p._name.text = "Braise"
		p.draft.n = "Braise"
		await press_node(p._ok)
	await wait(playing, 8.0)
	await check("Braise fait partie de la famille", Compagnons.current().get("n") == "Braise" and Compagnons.current().get("e") == "dragonnet" and Cavernes.egg_step() == 5)
	await wait(func(): return main.pets.pet != null and main.pets.pet.pos2().distance_to(main.player.pos2()) < 3.0, 5.0)
	await pause(0.8)
	await shot("grotte_dragonnet")
	await check("il nous suit dans la grotte", main.pets.pet != null and main.pets.pet.bete.espece == "dragonnet" and main.pets.pet.pos2().distance_to(main.player.pos2()) < 3.0)
	# le raccourci, la cachette, la fresque complète
	await check("retour aux cristaux", await _pass("cristaux"))
	await check("le raccourci mene au vestibule", await _pass("seuil"))
	await check("la paroi fendue cede", await _dig_way("fissure"))
	await check("la cachette", await _pass("secret_flair"))
	await pause(0.8)
	await shot("grotte_cachette")
	await _go_to(_thing("coffre_grotte"))
	await act()
	await pause(1.0)
	await wait(playing, 14.0)
	await check("retour au vestibule", await _pass("seuil"))
	await _go_to(_thing("fresque"))
	await pause(0.6)
	await shot("grotte_fresque_entiere")
	await act()
	await wait(func(): return main.panel is FresquePanel, 4.0)
	await pause(0.5)
	await shot("grotte_fresque_relue")
	await shut()
	await check("la fresque est complete, et Aubin a ecrit", Jeu.flag("fresque") and Jeu.state.courrier.any(func(l: Dictionary) -> bool: return l.objet == "statue_dragon"))
	# le plan
	main.caves.open_plan()
	await wait(func(): return main.panel is PlanGrottePanel, 4.0)
	await pause(0.6)
	await shot("grotte_plan")
	await shut()
	await wait(func(): return Guide.store().has("eclore"), 10.0)
	await check("le chapitre est fini", Guide.store().has("fin_grotte"))
	# dehors
	await check("la sortie", await _go_to(_thing("sortie")))
	await act()
	await wait(func(): return not main.inside and playing(), 8.0)
	await check("dehors, devant l'entree, en plein jour", not main.inside and main.player.pos2().distance_to(door) < 1.0 and main.day.mood.is_empty() and not main.caves._lamp.visible)
	await pause(1.0)
	await shot("grotte_dehors")


func e_animaux() -> void:
	## L'île terminée a ses compagnons et sa ferme ; la page du carnet les montre tous, chacun avec ses couleurs.
	await e_vitrine()
	await check("huit compagnons, onze betes", Compagnons.all().size() == 8 and Ferme.store().size() == 11)
	await wait(func(): return main.pets.pet != null, 5.0)
	await check("Biscuit nous suit", main.pets.pet != null and main.pets.pet.bete.espece == "chiot")
	await view(Vector2(-43.5, 16.5), 0.0, 9.0, 0.4)
	await pause(1.0)
	await check("la ferme est peuplee (%d batiments)" % main.farm._homes.size(), main.farm._homes.values().filter(func(h: Dictionary) -> bool: return not h.betes.is_empty()).size() >= 3)
	await shot("animaux_ferme")
	await press_icon("carnet")
	await wait(func(): return main.panel is CarnetPanel, 5.0)
	await pause(0.4)
	await shot("animaux_carnet")
	await press_tile("animaux")
	await wait(func(): return main.panel is AnimauxPanel, 5.0)
	await pause(0.6)
	await shot("animaux_compagnons")
	var p := main.panel as AnimauxPanel
	await check("un portrait chacun, et une place a prendre (%d)" % p.entries("compagnons").size(), p.entries("compagnons").size() == Compagnons.all().size() + 1)
	p.choose("c:1")
	await pause(0.4)
	await press_text("Viens avec moi")
	await pause(0.4)
	await check("Moka prend la place de Biscuit", main.pets.pet.bete.espece == "chaton" and int(Compagnons.store().avec) == 1)
	p.show_tab("ferme")
	await pause(0.5)
	await shot("animaux_ferme_page")
	await check("onze betes dans la page (%d)" % p.entries("ferme").size(), p.entries("ferme").size() == 11)
	await shut()
	await check("Moka est la, devant la maison", main.pets.pet.pos2().distance_to(main.player.pos2()) < 3.0)


func e_ferme() -> void:
	## Poulailler, poules, repas, œufs, poussin ; bergerie, tonte ; ruche, fleurs et miel.
	await wait(playing, 8.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(11) + 5)
	Jeu.state.songes = 20000
	Clock.hour = 10.0
	Saison.force_meteo = "soleil"
	main._open_panel(BoutiquePanel.new("jardinerie"))
	await pause(0.5)
	(main.panel as BoutiquePanel).show_tab("animaux")
	(main.panel as BoutiquePanel).choose("poulailler")
	await pause(0.4)
	await shot("ferme_boutique")
	await press_text("Acheter")
	await check("petit poulailler achete", Jeu.stored("poulailler") > 0)
	await shut()
	main.player.teleport(Vector2(-21.0, 14.0), Vector2(0, 1))
	main.cam.yaw = 0.0
	main.cam.snap()
	await pause(0.4)
	var id := await _place_out("poulailler", main.player.pos2() + Vector2(0, -4))
	await check("le poulailler est pose", id != "" and main.farm._homes.has(id))
	var home: Interactable = main.farm._homes[id].acte
	await _stand_by(home)
	await check("vide, il propose d'accueillir", home.label == "Accueillir une poule")
	await act()
	await wait(func(): return main.panel is BetePanel, 4.0)
	await pause(0.7)
	var p := main.panel as BetePanel
	await _swatch(p, 0, 1)
	await shot("ferme_robe")
	p.draft.n = "Mirabelle"
	p._name.text = "Mirabelle"
	var had := int(Jeu.state.songes)
	await press_node(p._ok)
	await wait(playing, 6.0)
	var hens := Ferme.folk_of(id)
	await check("Mirabelle est arrivee, pour %d piecettes" % (had - int(Jeu.state.songes)), hens.size() == 1 and Ferme.store()[hens[0]].n == "Mirabelle" and had - int(Jeu.state.songes) == 450)
	Ferme.welcome(id, 4, "Paillette")
	main.farm.refresh_all()
	await pause(1.0)
	main.cam.dist = 6.0
	await pause(0.8)
	await shot("ferme_poules")
	await check("deux poules se promenent", main.farm._homes[id].betes.size() == 2)
	await check("complet : on ne peut pas en accueillir une troisieme", Ferme.why_not(id) != "")
	# les œufs du matin
	Jeu.state.bag = []
	await _stand_by(home)
	await check("deux oeufs attendent (%s)" % home.label, home.label == "Ramasser 2 œufs")
	await act()
	await wait(func(): return Jeu.count("oeuf") == 2, 5.0)
	await wait(playing, 5.0)
	await check("deux oeufs dans le sac", Jeu.count("oeuf") == 2 and Ferme.ready_in(id) == 0)
	Jeu.add_item("ble", 5, true)
	await _stand_by(home)
	await check("elles ont faim (%s)" % home.label, home.label == "Nourrir les poules")
	await act()
	await pause(0.8)
	await shot("ferme_repas")
	await wait(playing, 6.0)
	await check("nourries, deux bles en moins", Ferme.hungry(id).is_empty() and Jeu.total("ble") == 3)
	# un câlin
	var hen: Bestiole = main.farm._homes[id].betes[hens[0]]
	hen.hold = 6.0
	await _stand_by(hen.inter)
	await act()
	await wait(func(): return int(Jeu.state.stats.get("calins", 0)) == 1, 5.0)
	await wait(playing, 5.0)
	await check("calin donne", int(Jeu.state.stats.get("calins", 0)) == 1)
	# une demi-heure passe
	Clock.tour += 1
	main.farm.renew()
	await check("nourries, elles ont pondu (%d)" % Ferme.ready_in(id), Ferme.ready_in(id) >= 2)
	await shot("ferme_oeufs")
	# la nuit, tout le monde rentre
	Clock.hour = 21.0
	await wait(func(): return main.farm._homes[id].betes.values().all(func(b: Bestiole) -> bool: return b.inside), 22.0)
	await check("la nuit, les poules rentrent", main.farm._homes[id].betes.values().all(func(b: Bestiole) -> bool: return b.inside and not b.visible))
	Clock.hour = 10.0
	await wait(func(): return main.farm._homes[id].betes.values().all(func(b: Bestiole) -> bool: return b.visible), 5.0)
	# le poulailler se déplace avec ses poules, mais ne se range pas
	await check("un poulailler habite ne se range pas", Ferme.why_stay(id) != "")
	# moutons
	var fold := await _place_out("bergerie", main.player.pos2() + Vector2(7, -3))
	await check("la bergerie est posee", fold != "")
	Ferme.welcome(fold, 0, "Pelote")
	Ferme.welcome(fold, 3, "Bouclette")
	main.farm.refresh_all()
	await pause(0.6)
	var sheep: Bestiole = main.farm._homes[fold].betes[Ferme.folk_of(fold)[0]]
	main.player.teleport(sheep.pos2() + Vector2(0, 2.4), Vector2(0, -1))
	main.cam.snap()
	await pause(0.8)
	await shot("ferme_moutons")
	sheep.hold = 8.0
	await _stand_by(sheep.inter)
	await check("sa laine est prete (%s)" % sheep.inter.label, sheep.inter.label == "Tondre Pelote")
	await act()
	await wait(func(): return Jeu.count("laine") == 1, 6.0)
	await pause(0.5)
	await shot("ferme_tonte")
	await wait(playing, 6.0)
	await check("une pelote de laine, et un mouton tout leger", Jeu.count("laine") == 1 and sheep.bete.wool < 0.1)
	# ruche
	var hive := await _place_out("ruche_bois", main.player.pos2() + Vector2(-5, 2))
	await pause(0.4)
	await check("l'essaim arrive tout seul", hive != "" and Ferme.folk_of(hive).size() == 1 and main.farm._homes[hive].essaim.size() == 5)
	for n in 6:
		Clock.tour += 1
		main.farm.renew()
	await check("du miel en six tours (%d pots, %d fleurs)" % [Ferme.ready_in(hive), Ferme.flowers_near(Vector2(Jeu.monde.poses[hive].x, Jeu.monde.poses[hive].z))], Ferme.ready_in(hive) >= 2)
	var h: Interactable = main.farm._homes[hive].acte
	await _stand_by(h)
	await pause(0.6)
	await shot("ferme_ruche")
	await act()
	await wait(func(): return Jeu.count("miel") > 0, 5.0)
	await wait(playing, 5.0)
	await check("le miel est recolte", Jeu.count("miel") >= 2)
	main.open_animals("ferme")
	await pause(0.7)
	await shot("ferme_carnet")
	await shut()
	main.open_quests("pas")
	await pause(0.5)
	await shot("ferme_chapitres")
	await shut()
	await wait(func(): return Guide.store().has("miel"), 20.0)
	await check("les etapes de la ferme se cochent", ["poulailler", "premiere_poule", "nourrir", "bergerie", "premier_mouton", "tondre", "ruche", "miel"].all(func(x: String) -> bool: return Guide.store().has(x)))
	Saison.force_meteo = ""


func e_mission() -> void:
	## Aubin raconte une histoire, on l'aide, il remercie.
	await wait(playing, 6.0)
	Jeu.state.friends["aubin"] = 44
	# son histoire à lui est finie : il ne quitte plus la mairie, c'est là qu'on vient le trouver
	await check("Aubin a quelque chose a demander", Missions.status("aubin") == "propose")
	await check("la page Quetes dit ou le trouver : %s" % Quetes.info("parler:aubin").get("desc", ""), String(Quetes.info("parler:aubin").get("desc", "")).contains("à la mairie") == Habitants.stays_in("aubin"))
	await check("et la carte montre la mairie", Quetes.place("parler:aubin", main).distance_to(main.batiments.threshold("mairie")) < 2.0 or not Habitants.stays_in("aubin"))
	await _find_aubin()
	await shot("mission_a_la_mairie")
	for k in 4:
		# il a parfois une nouvelle ou un souvenir à raconter avant : on lui reparle, comme un joueur
		await _tell_aubin(["Je peux aider", "Compte sur moi"])
		await wait(playing, 6.0)
		if Missions.current("aubin") == "aubin_1":
			break
	if main.inside:
		main._go_out()
		await wait(func(): return not main.inside and playing(), 8.0)
	await check("histoire acceptee", Missions.current("aubin") == "aubin_1")
	await check("objectif affiche : %s" % main.hud.goal.text(), main.hud.goal.text().contains("Aubin"))
	for k in 3:
		main.outside.put(Monde.poser(Jeu.monde.poses, Jeu.monde, "chaise_rustique", 6.0 + k, 14.0, 0.0))
	await pause(0.3)
	await check("histoire terminee", Missions.ready_("aubin_1"))
	var had := Jeu.stored("hamac")
	await _find_aubin()
	for k in 4:
		await _tell_aubin(["C'est fait"])
		await wait(playing, 6.0)
		if Missions.done().has("aubin_1"):
			break
	await pause(0.6)
	await shot("mission_finie")
	if main.inside:
		main._go_out()
		await wait(func(): return not main.inside and playing(), 8.0)
	await check("recompense recue", Jeu.stored("hamac") == had + 1 and Missions.done().has("aubin_1"))


func _tell_aubin(picks: Array) -> void:
	if not main.inside:
		await meet_aubin(picks)
		return
	await wait(func(): return main.current != null and main.current.kind == "habitant", 3.0)
	await act()
	await wait(func(): return main.box.is_open(), 4.0)
	await talk_through(picks)


func _find_aubin() -> void:
	## Se place devant Aubin : à son bureau s'il tient la mairie, dehors sinon.
	Clock.hour = 12.0
	main.folk.place_all()
	if Habitants.stays_in("aubin"):
		await to_desk()
		return
	_aside()
	main.player.teleport(main.aubin.pos2() + Vector2(1.2, 0.5))
	await pause(0.6)


func _aside() -> void:
	## Les autres villageois s'écartent : « Parler » s'adresse au plus proche, et l'on veut Aubin.
	for w in main.folk.all:
		if w != "aubin":
			main.folk.all[w].force_near(Vector2(20, 14), Vector2(0, 1))


func e_courrier() -> void:
	## Lire une lettre, prendre son cadeau, répondre.
	await wait(playing, 6.0)
	_aside()
	Courrier.deliver("aubin", "Un petit mot", "Cher Mika,\n\nLe vent sent la brioche.\n\nAubin", "pomme", 2)
	# la veille d'un marché ou d'un jeu, une autre lettre peut arriver juste après, et s'ouvrir la première
	Jeu.state.courrier = Jeu.state.courrier.filter(func(l: Dictionary) -> bool: return l.titre == "Un petit mot")
	await use("lettre")
	if not await wait(func(): return main.panel is CourrierPanel, 4.0):
		await act()                          # sur une machine très lente, un appui peut se perdre
		await wait(func(): return main.panel is CourrierPanel, 6.0)
	await pause(0.6)
	await shot("courrier")
	var n := Jeu.count("pomme")
	await press(func(b): return b.text.begins_with("Prendre"), "Prendre")
	await pause(0.4)
	await check("cadeau pris dans la lettre", Jeu.count("pomme") == n + 2)
	(main.panel as CourrierPanel).show_tab("ecrire")
	await pause(0.4)
	await shot("courrier_ecrire")
	await shut()


func _grab(item: String, back := 3.0) -> String:
	## Ouvre le mode construction devant un meuble de l'île et le touche ; rend son identifiant s'il suit alors le doigt.
	var id := ""
	for k: String in main.outside.store:
		if main.outside.store[k].i == item and (id == "" or main.walk.nearest_free(Vector2(main.outside.store[k].x, main.outside.store[k].z)).length() < main.walk.nearest_free(Vector2(main.outside.store[id].x, main.outside.store[id].z)).length()):
			id = k
	if id == "":
		return ""
	var o: Dictionary = main.outside.store[id]
	main.player.teleport(main.walk.nearest_free(Vector2(o.x, float(o.z) + back)), Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.snap()
	await pause(0.4)
	await press_icon("construire")
	await wait(func(): return main.chantier.active, 3.0)
	await pause(1.6)                     # la vue s'éloigne en douceur
	var spot_ := main.cam.cam.unproject_position(main.outside.transform_of(main.outside.store[id]).origin + Vector3(0, float(Db.items[item].h) * 0.45, 0))
	await tap(spot_)
	await pause(0.4)
	if main.chantier.ghost.get("id", "") != id:
		log_line("attendu : %s ; en main : %s" % [id, main.chantier.ghost.get("item", "rien")])
		return ""
	return id


func e_demandes() -> void:
	## Ce que les joueurs ont demandé : toucher le sol ne fait pas marcher, les noms s'affichent de près, tout se déplace
	## (la boîte aux lettres avec son logo, les lampes du village), les marchands restent chez eux, les fêtes se décorent seules.
	await wait(playing, 6.0)
	Saison.force_meteo = "soleil"
	on_day(AVRIL, 14.0)                  # un jour sans fête : chacun vit sa vie
	if Residents.count() == 0:
		if Residents.visitor() != "":
			main.residents._go(Residents.visitor())      # celui des jours passés reprend la mer, un autre arrive
		Clock.tour = maxi(Clock.tour, 4)
		Residents.store().prochain = Clock.today()
		await wait(func(): return Residents.visitor() != "" and main.folk.all.has(Residents.visitor()) and main.folk.all[Residents.visitor()].visible, 15.0)
	main.folk.place_all()
	await pause(0.5)
	# toucher l'herbe
	main.player.teleport(Vector2(main.walk.nearest_free(Vector2(-7.0, 4.0))), Vector2(0, 1))
	main.cam.yaw = 0.0
	main.cam.snap()
	await pause(0.5)
	var from := main.player.pos2()
	for q: Vector2 in [from + Vector2(2.2, 1.0), from + Vector2(-2.0, 2.2)]:
		await tap(screen_of(main.world.ground_pos(q.x, q.y)))
		await pause(0.6)
	await check("toucher l'ecran ne fait pas marcher (%.2f m)" % main.player.pos2().distance_to(from), main.player.pos2().distance_to(from) < 0.05)
	# les noms, de près seulement (un visiteur peut repartir pendant l'essai : on ne garde que son nom, jamais son personnage)
	var who := ""
	for turn in 10:
		for w: String in main.folk.all:
			var f: Villager = main.folk.all[w]
			if f.visible and not f.aside and f is Voisin and (who == "" or f.pos2().distance_to(from) < main.folk.all[who].pos2().distance_to(from)):
				who = w
		if who != "":
			break
		main.folk.place_all()                # le seul du jour est au café ou chez quelqu'un : une autre occupation
		await pause(0.5)
	if await check("un villageois se promene", who != ""):
		main.player.teleport(main.walk.nearest_free(main.folk.all[who].pos2() + Vector2(0.0, 2.2)), Vector2(0, -1))
		main.cam.snap()
		await check("de pres, on lit le nom de %s" % Db.habitants[who].nom, await wait(func(): return who in main.tags.named, 3.0))
		await shot("nom_villageois")
		if main.folk.all.has(who):
			main.player.teleport(main.walk.nearest_free(main.folk.all[who].pos2() + Vector2(0.0, 11.0)), Vector2(0, -1))
			await pause(0.8)
			await check("de loin, le nom s'efface", not who in main.tags.named)
	# la boite aux lettres, et son logo
	Courrier.deliver("aubin", "Encore un mot", "Cher Mika,\n\nBonne balade.\n\nAubin", "", 0)
	await pause(0.6)
	var ch := main.chantier
	# depuis la 0.27, aucun réverbère n'attend sur l'île : on en pose un, comme le ferait le joueur
	var by := Vector2(main.walk.nearest_free(main.batiments.threshold("maison") + Vector2(4.5, 6.0)))
	for ring in 12:
		for a in 12:
			var q := (by + Vector2.from_angle(a * TAU / 12.0) * ring * 0.8).snapped(Vector2(0.25, 0.25))
			if main.outside.check("reverbere", by.x, by.y, 0.0) != "" and main.outside.check("reverbere", q.x, q.y, 0.0) == "":
				by = q
	main.outside.put(Monde.poser(Jeu.monde.poses, Jeu.monde, "reverbere", by.x, by.y, 0.0))
	main.walk.rebuild_area(by, 3.0)
	for item: String in ["boite_lettres", "reverbere"]:
		var id := await _grab(item)
		if not await check("%s : le toucher le prend en main" % item, id != ""):
			if ch.active:
				await press_text("Terminer")
				await wait(playing, 5.0)
			continue
		var was := Vector2(main.outside.store[id].x, main.outside.store[id].z)
		await tap(_free_screen())
		await pause(0.5)
		if item == "boite_lettres":
			var over: Vector3 = main.mail.bubble.global_position - ch._node.global_position
			await check("le logo suit la boite que l'on deplace (%.2f m a cote)" % Vector2(over.x, over.z).length(), main.mail.bubble.visible and Vector2(over.x, over.z).length() < 0.05)
			await shot("boite_en_main")
		if not ch.ghost.ok:
			log_line("refus : " + ch.ghost.why)
		await press_node(ch.ui._ok)
		await pause(0.4)
		var o: Dictionary = main.outside.store.get(id, {})
		await check("%s deplace de %.1f m" % [item, was.distance_to(Vector2(o.x, o.z)) if not o.is_empty() else -1.0], not o.is_empty() and was.distance_to(Vector2(o.x, o.z)) > 0.4)
		await press_text("Terminer")
		await wait(playing, 5.0)
	# un objet sur le ponton
	var P := main.places.pier
	await check("on peut poser un objet sur le ponton (%s)" % main.outside.check("lampadaire", P.x + 0.5, P.y + 1.0, 0.0), main.outside.check("lampadaire", P.x + 0.5, P.y + 1.0, 0.0) == "")
	# les marchands, à toute heure : dans leur magasin tant qu'il est ouvert, puis à la pension (un lundi : pas de marché)
	var out := []
	var kept := 0
	for h in range(6, 24, 2):
		Clock.hour = float(h)
		main.folk.place_all()
		main.stalls.clear()
		main.stalls.world_ready()        # chacun est déjà arrivé là où il va
		await pause(0.15)
		for w: String in main.folk.all:
			if Habitants.stays_in(w):
				kept += 1
				var p: Vector2 = main.folk.all[w].pos2()
				if main.folk.all[w].is_visible_in_tree() and not main.batiments.covers(p.x, p.y, 0.3):
					out.append("%s a %d h" % [w, h])
	await check("les marchands sont dans leur magasin ou a la pension (%d regards, dehors : %s)" % [kept, out], kept > 8 and out.is_empty())
	Clock.hour = 14.0
	main.folk.place_all()
	# les fêtes de la vraie vie
	var before := JSON.stringify(Jeu.monde.poses) + JSON.stringify(Jeu.monde.arbres) + JSON.stringify(Jeu.monde.relief)
	for fete: String in ["noel", "halloween", "paques"]:
		Themes.force = fete
		main.meteo.refresh()
		main.deco._look = 0.0
		await check("decor de %s en place" % fete, await wait(func(): return main.deco.theme == fete and main.deco._root != null and main.deco._root.get_child_count() > 20, 10.0))
		var door := main.batiments.threshold("maison")
		await view(door + Vector2(0.6, 3.4), 0.25, 8.0, 0.34)
		await pause(0.8)
		main.news.clear()
		await shot("decor_" + fete)
	Themes.force = "aucun"
	main.meteo.refresh()
	main.deco._look = 0.0
	await check("la fete finie, tout s'enleve", await wait(func(): return main.deco.theme == "" and (main.deco._root == null or main.deco._root.get_child_count() == 0), 10.0))
	await check("et rien n'a bouge sur l'ile", before == JSON.stringify(Jeu.monde.poses) + JSON.stringify(Jeu.monde.arbres) + JSON.stringify(Jeu.monde.relief))
	Saison.force_meteo = ""


func e_interieurs() -> void:
	## Chaque lieu public, avec son habitant derrière le comptoir.
	await wait(playing, 6.0)
	Clock.hour = 11.0
	for b in ["boutique", "jardinerie", "port", "atelier", "musee", "cafe", "couture", "mairie", "salle_fetes", "loisirs", "bibliotheque", "gare", "garage", "chez_caramel", "chez_praline", "chez_truffe", "chez_sirius", "chez_colvert"]:
		main._enter_room_now(b)
		await pause(0.7)
		await shot("lieu_" + b)
		main._leave_room_now()
	await check("tous les lieux s'ouvrent", true)
	# caméra rapprochée : où que l'on aille dans une pièce, le personnage reste tout entier à l'image
	var out := []
	var tries := 0
	for b in ["maison:salon", "maison:cuisine", "maison:bureau", "boutique", "musee", "mairie", "cafe", "chez_caramel"]:
		if b.begins_with("maison:") and not Plans.has_piece(b.get_slice(":", 1)):
			continue
		main._enter_room_now(b)
		await check("%s : la camera est pres du personnage (%.1f m)" % [b, main.cam.dist], main.cam.dist < 5.7 and main.cam._dist >= main.cam.dist)
		var s := get_viewport().get_visible_rect().size
		for k in 60:
			var q := main.room.door + Vector2(randf_range(-main.room.rx, main.room.rx), randf_range(-main.room.rz * 1.8, 0.0))
			if main.room.walk.blocked(q, 0.18):
				continue
			main.player.teleport(q, Vector2(0, 1))
			main.cam.yaw = randf_range(-0.62, 0.62) if k % 3 == 0 else 0.0
			main.cam.snap()
			await get_tree().process_frame
			tries += 1
			for h: float in [0.05, 1.15]:
				var at := screen_of(main.player.global_position + Vector3(0, h, 0)) / s
				if at.x < 0.05 or at.x > 0.95 or at.y < 0.04 or at.y > 0.98:
					out.append("%s %s" % [b, at])
		main._leave_room_now()
	await check("%d places essayees, le personnage est toujours a l'image %s" % [tries, out.slice(0, 5)], tries > 150 and out.is_empty())


func e_pieces() -> void:
	## Les pièces de la maison vitrine.
	await wait(playing, 6.0)
	for p in ["salon", "cuisine", "chambre", "bain", "bureau", "cave", "grenier"]:
		main._enter_room_now("maison:" + p)
		await pause(0.6)
		await shot("piece_" + p)
		main._leave_room_now()
	await check("toutes les pieces s'ouvrent", true)


func e_gros_plans() -> void:
	## Images rapprochées pour juger les détails.
	_sky(AVRIL, "soleil", 10.0)
	await view(Vector2(-22.0, 9.0), 0.35, 6.2, 0.62)
	await shot("plan_potager")
	await view(Vector2(-22.0, 12.6), 0.9, 4.6, 0.40)
	await shot("plan_potager_bas")
	for w in ["grisou", "honore", "clapotine"]:
		var v: Voisin = main.folk.all[w]
		v.place_for_hour()
	main.folk.all.honore.force_near(Vector2(-6.0, 4.6), Vector2(1, 0.3))
	main.folk.all.brume.force_near(Vector2(-4.9, 5.0), Vector2(-1, -0.3))
	main.folk.all.honore.friend = main.folk.all.brume
	await view(Vector2(-5.4, 6.2), 0.15, 4.6, 0.30)
	await pause(3.0)
	await shot("plan_bavardage")


# --- phase 5 : boutiques, musée, carnet, fêtes, jeux, voyages -------------------------------------------------

func keeper(lieu: String, hour := 11.0) -> bool:
	## Entre dans un lieu et se place devant son tenancier, prêt à lui parler.
	await wait(playing, 8.0)
	Clock.hour = hour
	main.folk.place_all()
	main._enter_room_now(lieu)
	await pause(0.6)
	var v := main.folk.inside_who
	if v == null:
		return false
	var at: Vector2 = v.inter.stand if v.inter.stand != Vector2.INF else v.pos2() + Vector2(0, 1.6)
	main.player.teleport(at, (v.pos2() - at).normalized())
	await pause(0.4)
	return main.current != null and main.current.kind == "habitant" and main.current.data.who == v.id


func insist(choice: String, done: Callable, who := "") -> void:
	## Parle jusqu'à ce que le menu propose ce choix : les premières fois, chacun se présente d'abord. « who » : dehors, on le rattrape s'il marche.
	for k in 4:
		await wait(playing, 6.0)
		if who != "" and not main.inside and main.folk.all.has(who) and (main.current == null or k > 0):
			main.player.teleport((main.folk.all[who] as Villager).pos2() + Vector2(1.1, 0.5), Vector2(-1, -0.4).normalized())
			await pause(0.5)
		await act()
		await wait(func(): return main.box.is_open(), 5.0)
		await talk_through([choice])
		if await wait(done, 2.0):
			return


func ask_keeper(choice: String) -> bool:
	## Engage la conversation et choisit une réponse du menu ; vrai si une fenêtre s'ouvre.
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await talk_through([choice])
	return main.panel != null


func leave_shop() -> void:
	await wait(playing, 8.0)
	var b := main.room.lieu.get_slice(":", 0) if main.room else ""
	main._leave_room_now()
	# comme en sortant par la porte : on se retrouve devant
	var at := main.batiments.threshold(b) if b != "" else Vector2.INF
	if at != Vector2.INF:
		main.player.teleport(at, main.batiments.facing_of(b))
	await pause(0.3)


func e_boutique() -> void:
	## Acheter un meuble chez Grisou, vendre, puis essayer un vêtement chez Boréal.
	await check("Grisou est derriere son comptoir", await keeper("boutique"))
	await check("la boutique s'ouvre", await ask_keeper("Voir ta boutique") and main.panel is BoutiquePanel)
	await pause(0.5)
	await shot("boutique_acheter")
	var p: BoutiquePanel = main.panel
	var goods := Commerce.today("boutique").filter(func(s): return int(s.reste) > 0)
	await check("le stock du jour contient %d articles" % goods.size(), goods.size() >= 6)
	var id: String = goods[0].id
	p.choose(id)
	await pause(0.3)
	var money := int(Jeu.state.songes)
	var had := Jeu.total(id)
	await press_text("Acheter")
	await pause(0.3)
	await check("achat : %s pour %d piécettes" % [Db.item_name(id), money - int(Jeu.state.songes)], Jeu.total(id) > had and int(Jeu.state.songes) < money)
	Jeu.add_item("pomme", 5, true)
	p.show_tab("vendre")
	p.choose("pomme")
	await pause(0.3)
	await shot("boutique_vendre")
	money = int(Jeu.state.songes)
	await press_text("Vendre 1")
	await pause(0.3)
	await check("vente : %d piécettes gagnes" % (int(Jeu.state.songes) - money), int(Jeu.state.songes) > money)
	await press_icon("fermer")
	await talk_through()
	await leave_shop()
	Jeu.state.outfits.erase("sorcier")
	await check("Boreal est dans son salon", await keeper("couture"))
	await check("la collection s'ouvre", await ask_keeper("Voir la collection") and main.panel is BoutiquePanel)
	await pause(0.5)
	await shot("boutique_couture")
	(main.panel as BoutiquePanel).show_tab("vendre")
	await pause(0.4)
	await shot("boutique_revente")
	var clothes: int = Jeu.state.outfits.size()
	var gold := int(Jeu.state.songes)
	await press(func(b): return b.text.begins_with("Revendre :"), "Revendre")
	await pause(0.3)
	await check("un vetement revendu (%d piécettes)" % (int(Jeu.state.songes) - gold), Jeu.state.outfits.size() == clothes - 1 and int(Jeu.state.songes) > gold)
	await press_icon("fermer")
	await talk_through()
	await leave_shop()


func e_musee() -> void:
	## Un premier don, puis le musée complet.
	Jeu.state.musee = {}
	Jeu.state.bag = []
	for id in Musee.members("poisson") + Musee.members("insecte") + Musee.members("fossile"):
		Jeu.state.reserve.erase(id)
	for id in ["p_carpe", "i_monarque", "f_ammonite", "f_crane_reveur", "p_thon"]:
		if Db.items.has(id):
			Jeu.add_item(id, 1, true)
	var n := Musee.wanted().size()
	await check("Quasar attend au musee", await keeper("musee"))
	await check("on ne peche pas dans le musee", main.current != null and main.current.extra.all(func(e): return e[0] != "pecher"))
	await insist("Donner mes trouvailles", func() -> bool: return not Jeu.state.musee.is_empty())
	await check("%d dons enregistres" % Jeu.state.musee.size(), n >= 4 and Jeu.state.musee.size() == n)
	await pause(0.8)
	await shot("musee_premiers_dons")
	for k in Musee.KINDS:
		for id in Musee.members(k):
			Jeu.state.musee[id] = Clock.today()
	Jeu.state.musee.erase("i_cigale")
	main.museum.show_again()
	main.player.teleport(Vector2(Interieur.ORIGIN.x - 1.9, Interieur.ORIGIN.z - 0.6), Vector2(-0.6, -1))
	await pause(1.2)
	await shot("musee_hall")
	# les deux galeries : tout ce que l'on a donné y est, et chaque chose a sa place
	var o := Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	for g: Array in [["musee_mer", "poisson", "poissons"], ["musee_serre", "insecte", "insectes"]]:
		var gate: Array = main.room.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "passage" and i.data.vers == g[0])
		await check("une porte mene a la galerie des %s" % g[2], gate.size() == 1)
		if gate.is_empty():
			continue
		main.player.teleport(gate[0].stand, Vector2(0, -1))
		await pause(0.5)
		await act()
		await check("on entre dans la galerie des %s" % g[2], await wait(func(): return main.inside and main.room.lieu == g[0] and playing(), 10.0))
		var hall: SalleMusee = main.room
		var seen := {}
		for f: Dictionary in hall.fish + hall.bugs:
			seen[f.id] = true
		await check("les %s donnes sont tous la (%d)" % [g[2], seen.size()], seen.size() == Musee.count(g[1]) and Musee.members(g[1]).all(func(id: String) -> bool: return seen.has(id) == Musee.has(id)))
		await pause(1.0)
		main.news.clear()
		await shot("musee_" + g[2])
		if g[1] == "insecte":
			var spots: Array = hall.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "insecte_musee")
			await check("chaque insecte a son pot, et l'on peut s'en approcher", spots.size() == Musee.members("insecte").size() and spots.all(func(i: Interactable) -> bool: return hall.walk.ground_ok(i.stand.x, i.stand.y) and hall.walk.push_out(i.stand, 0.30).distance_to(i.stand) < 0.05))
			main.player.teleport(spots[11].stand, Vector2(0, -1))
			await pause(1.0)
			await shot("musee_pots")
			await act()
			await check("toucher un insecte ouvre sa fiche", await wait(func(): return main.panel is MuseePanel, 4.0) and (main.panel as MuseePanel).sel == spots[11].data.id)
			await pause(0.5)
			await shot("musee_fiche")
			await press_icon("fermer")
			await wait(playing, 4.0)
		else:
			main.player.teleport(o + Vector2(-5.2, -1.6), Vector2(0, -1))
			await pause(1.4)
			await check("le nom des poissons proches s'affiche", hall._names.any(func(l: Label3D) -> bool: return l.visible and l.text != ""))
			await shot("musee_vasque")
		var back: Interactable = hall.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "passage")[0]
		main.player.teleport(back.stand, Vector2(0, 1))
		await pause(0.5)
		await act()
		await check("on revient dans le hall", await wait(func(): return main.inside and main.room.lieu == "musee" and playing(), 10.0) and main.player.pos2().distance_to(gate[0].stand) < 1.6)
	main._open_panel(MuseePanel.new("poisson"))
	await pause(0.6)
	await shot("musee_visite")
	await press_icon("fermer")
	await leave_shop()


func page(what: String, n := "") -> void:
	await wait(playing, 6.0)
	main.open_page(what)
	await pause(0.7)
	await shot("carnet_" + (n if n != "" else what))


func e_aquarium() -> void:
	## La galerie des poissons, quand on a tout donné : l'eau, la lumière, et chaque poisson qui nage.
	await wait(playing, 8.0)
	for id in Musee.members("poisson"):
		Jeu.state.musee[id] = Clock.today()
	await main._go_in("musee_mer")
	await check("on entre dans la galerie des poissons", await wait(func(): return main.inside and main.room.lieu == "musee_mer" and playing(), 12.0))
	var o := Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	var hall: SalleMusee = main.room
	main.news.clear()
	for k in 3:
		main.player.teleport(o + Vector2([0.0, -7.0, 6.5][k], [1.0, -1.7, -1.7][k]), Vector2(0, -1))
		await pause(2.0)
		main.news.clear()
		await pause(0.4)
		await shot("aquarium_%d" % k)
	main.player.teleport(o + Vector2(-3.4, 3.6), Vector2(-0.6, -1))
	await pause(1.5)
	main.news.clear()
	await pause(0.4)
	await shot("aquarium_vasque")
	# chacun nage : sur trois secondes, presque tous ont bougé, et personne ne sort du bassin
	var were := hall.fish.map(func(f: Dictionary) -> Vector3: return (f.n as Node3D).position)
	await pause(3.0)
	var moved := range(hall.fish.size()).filter(func(k: int) -> bool: return (hall.fish[k].n as Node3D).position.distance_to(were[k]) > 0.10).size()
	await check("les poissons nagent (%d sur %d)" % [moved, hall.fish.size()], moved > hall.fish.size() * 0.6)
	var seen := {}
	for f: Dictionary in hall.fish:
		seen[f.id] = true
	await check("tous ceux que l'on a donnes sont la (%d)" % seen.size(), seen.size() == Musee.members("poisson").size())
	await main._go_out()
	await wait(playing, 8.0)


func e_carnet() -> void:
	## Toutes les pages du carnet.
	await wait(playing, 6.0)
	for k in 6:
		main.goals.check_all()
	main.news.clear()
	await press_icon("carnet")
	await wait(func(): return main.panel is CarnetPanel, 4.0)
	await pause(0.7)
	await shot("carnet")
	var t: Tuile = main.panel.find_children("*", "Tuile", true, false).filter(func(x): return x.get_meta("id") == "collections")[0]
	await press_node(t)
	await check("la tuile ouvre les collections", await wait(func(): return main.panel is CollectionsPanel, 4.0))
	await pause(0.7)
	await shot("carnet_collections_poissons")
	(main.panel as CollectionsPanel).show_tab("vetements")
	await pause(0.4)
	await shot("carnet_collections_vetements")
	await press_icon("fermer")
	for w in ["succes", "recettes", "habitants", "profil"]:
		await page(w)
		await press_icon("fermer")
	# les quêtes, avec les idées du jour
	await page("quetes")
	for leaf: String in ["jour", "pas", "lieux"]:
		await press(func(b): return b.get_meta("tab", "") == leaf, "onglet " + leaf)
		await pause(0.4)
		await check("l'onglet « %s » a ses lignes" % leaf, (main.panel as QuetesPanel).tab == leaf and (main.panel as QuetesPanel)._grid.get_child_count() > 0)
		await shot("carnet_quetes_" + leaf)
	await shut()
	# le téléphone : rien de ce qui est dans le carnet ; les événements, et le mois entier
	await press_node(main.hud._phone)
	await check("le telephone s'ouvre", await wait(func(): return main.panel is TelephonePanel, 6.0))
	await pause(0.5)
	await shot("carnet_telephone")
	await press_card_app("evenements")
	await check("les evenements s'ouvrent", await wait(func(): return main.panel is AffichePanel, 6.0))
	await pause(0.5)
	await shot("carnet_evenements")
	await press_text("Le mois")
	await check("le mois s'ouvre", await wait(func(): return main.panel is CalendrierPanel, 6.0))
	await pause(0.5)
	await shot("carnet_mois")
	await press_text("En ce moment")
	await check("et l'on revient a la liste", await wait(func(): return main.panel is AffichePanel, 6.0))
	await shut()
	await check("toutes les pages s'ouvrent et se ferment", await wait(playing, 6.0))
	# anniversaire et titre
	main.open_page("profil")
	await pause(0.6)
	(main.panel as ProfilPanel)._birthday()
	await pause(0.6)
	await press(func(b): return b.name == "JourPlus", "jour suivant")
	await shot("profil_anniversaire")
	await press(func(b): return b.name == "Ok", "valider la date")
	await pause(0.5)
	await check("anniversaire enregistre : %s" % str(Jeu.state.get("anniversaire", [])), Jeu.state.get("anniversaire", []).size() == 2)
	await shut()


func e_mairie() -> void:
	## Réputation, vote d'un projet, feu d'artifice.
	Jeu.state.world.erase("projets")
	Jeu.state.songes = 9000
	main._open_panel(main.town._panel())
	await pause(0.7)
	await shot("mairie_reputation")
	var p: MairiePanel = main.panel
	p.show_tab("projets")
	p.choose("bancs")
	await pause(0.3)
	var had := Jeu.stored("banc")
	await press_text("Voter le projet")
	await pause(0.3)
	await shot("mairie_projets")
	await check("projet vote, six bancs recus", Mairie.has("bancs") and Jeu.stored("banc") == had + 6)
	p.choose("artifice")
	await pause(0.3)
	await press_text("Allumer le ciel")
	await shut()
	await check("feu d'artifice prevu", int(Jeu.state.calendrier.get("artifice", -1)) == Clock.today())
	Saison.force_meteo = "soleil"
	Clock.hour = 21.5
	await view(Vector2(-9.0, 26.0), PI, 9.0, 0.10)
	await wait(func(): return main.current != null, 3.0)
	await check("on peut lever les yeux : %s" % main.current.label, main.current.kind == "ciel" or not main.current.extra.is_empty())
	main.meteo._first = true
	main.meteo.refresh()
	main.town._look_up()
	await wait(func(): return main.world.get_children().filter(func(c): return c is CPUParticles3D and c.emitting and c.amount == 110).size() >= 2, 12.0)
	await pause(0.7)
	await shot("feu_artifice")
	await talk_through()
	await wait(playing, 5.0)
	Clock.hour = 11.0
	Saison.force_meteo = ""
	main.folk.place_all()


func e_biblio() -> void:
	main._enter_room_now("bibliotheque")
	await pause(0.5)
	main._open_panel(LivresPanel.new())
	await pause(0.6)
	await shot("bibliotheque")
	(main.panel as LivresPanel).choose("cuisine")
	await pause(0.2)
	await press_text("Lire")
	await pause(0.6)
	await shot("livre_ouvert")
	var e := int(Jeu.state.eclats)
	Jeu.state.eclats = Jeu.threshold(2)      # à un niveau élevé, la recette serait déjà connue sans le livre
	Jeu.state.recettes.erase("tarte_pomme")
	for k in 3:
		await press(func(b): return b.name == "Suite", "page suivante")
		await pause(0.3)
	await check("la recette du livre est apprise", Jeu.state.recettes.has("tarte_pomme"))
	Jeu.state.eclats = e
	await press_icon("fermer")
	await leave_shop()
	# le kiosque à musique : on y choisit l'air du jardin
	var k: Interactable = null
	for c in main.inter._cells.values():
		for i: Interactable in c:
			if i.kind == "kiosque":
				k = i
	Clock.hour = 15.0
	main.player.teleport(Vector2(k.pos.x, k.pos.z) + Vector2(0.3, 0.9), Vector2(0, -1))
	await pause(0.6)
	await act()
	await wait(func(): return main.panel is ChoixPanel, 4.0)
	await shot("kiosque")
	await check("au kiosque, « Écouter » propose les airs", main.panel is ChoixPanel)
	if main.panel:
		await pause(0.6)
		await press_tile(Son.TRACKS[2][1])
		await pause(0.6)
		await check("et l'air choisi se joue", Son.chosen == Son.TRACKS[2][0])
		Son.choose("")
	await wait(playing, 5.0)


func e_jeux() -> void:
	## Les deux jeux de table du centre de loisirs.
	Jeu.state.records.erase("jeux_jour")
	await wait(playing, 6.0)
	main._open_panel(PluiePanel.new())
	await pause(0.8)
	var p: PluiePanel = main.panel
	for k in 150:                        # un téléphone d'essai lent laisse passer les premières
		if p.score >= 3 or p.over:
			break
		if p._falls.is_empty():
			await pause(0.2)
			continue
		var good := p._falls.filter(func(f): return f.k != "nuage")
		if good.size() > 0:
			var f: Dictionary = good.reduce(func(a, b): return a if a.p.y > b.p.y else b)
			await tap(p._zone.get_global_transform() * Vector2(f.p.x, p._zone.size.y - 40.0))
		await pause(0.12)
	await shot("jeu_pluie")
	await check("etoiles attrapees : %d" % p.score, p.score > 0)
	p.left = 0.2
	await wait(func(): return p.over, 4.0)
	await pause(0.4)
	await shot("jeu_pluie_fin")
	await shut()
	main._open_panel(PairesPanel.new())
	await pause(0.7)
	var q: PairesPanel = main.panel
	await tap(q.cards[0].get_global_transform() * (q.cards[0].size * 0.5))
	await pause(0.5)
	await shot("jeu_paires")
	await check("une carte se retourne", q.cards[0].up)
	for k in q.cards.size():
		if q.cards[k].done:
			continue
		for x in [q.cards[k], q.cards.filter(func(c): return c != q.cards[k] and c.id == q.cards[k].id)[0]]:
			if not x.up:
				q._flip(x)
		await pause(0.05)
	await pause(1.2)
	await shot("jeu_paires_fin")
	await check("toutes les paires trouvees", q.over)
	await shut()


func _decor_fete(fete: String) -> void:
	## Le décor d'une fête se lit et s'admire ; aucun de ses boutons ne doit rester sans effet.
	var lamps := 0
	var sign: Interactable = null
	for c in main.inter._cells.values():
		for i: Interactable in c:
			if i.enabled and String(i.data.get("pose", "")).begins_with("fete"):
				if i.kind == "lampe":
					lamps += 1
				elif i.kind == "pancarte":
					sign = i
	await check("%s : on n'eteint pas ses lampes" % fete, lamps == 0)
	if sign == null:
		return
	main.player.teleport(sign.stand, (Vector2(sign.pos.x, sign.pos.z) - sign.stand).normalized())
	await pause(0.5)
	await wait(func(): return main.current == sign, 8.0)      # un poisson, un insecte ou un passant a pu prendre le bouton un instant
	await act()
	await wait(func(): return main.box.is_open(), 4.0)
	await check("%s : la pancarte se lit" % fete, main.box.is_open())
	var said := await talk_through()
	await check("%s : elle donne la regle (%s)" % [fete, said], said == [Evenements.said(main.events.here, main.events.here.regle)])
	await wait(playing, 6.0)


func e_fetes() -> void:
	## Les sept fêtes de l'année et les rendez-vous de la semaine : décor, monde, hôte présent.
	Saison.force_meteo = "soleil"
	for id in Db.evenements:
		var e: Dictionary = Db.evenements[id]
		on_day(feast_day(id), float(e.heures[0]) + 1.0)
		main.meteo.refresh()
		main.events._t = 0.0
		await wait(func(): return main.events.here.get("id", "") == id, 5.0)
		await check("%s ouverte, %d objets de decor" % [e.nom, main.events._deco.store.size()], main.events.here.get("id", "") == id)
		var c: Vector2 = main.events.center
		await view(c + Vector2(0.4, 4.6), 0.0, 9.0, 0.36)
		await pause(1.2)
		main.news.clear()
		await pause(0.6)
		await shot("fete_" + id)
		await _decor_fete(String(e.nom))
	# la fête des lanternes se termine vraiment
	on_day(feast_day("lanternes"), 19.0)
	main.meteo.refresh()
	main.events._t = 0.0
	await wait(func(): return main.events.here.get("id", "") == "lanternes", 5.0)
	await check("lanternes cachees : %d" % main.events._hidden.size(), main.events._hidden.size() == 6)
	while not main.events._hidden.is_empty():
		var i: Interactable = main.events._hidden.values()[0][1]
		main.player.teleport(Vector2(i.pos.x + 0.7, i.pos.z), Vector2(-1, 0))
		await pause(0.25)
		await act()
		await pause(0.4)
	await check("six lanternes allumees", Evenements.progress(main.events.here) == 6)
	var h: Villager = main.folk.all[Evenements.host(main.events.here)]
	var had := Jeu.stored("souvenir_lanternes")
	main.player.teleport(Vector2(main.walk.nearest_free(h.pos2() + Vector2(0.9, 0.7))), (h.pos2() - main.player.pos2()).normalized())      # l'hôte peut être sur un pont
	await pause(0.5)
	await catch_up(h)
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await talk_through(["Parle-moi de la fête"])
	await wait(playing, 8.0)
	await check("souvenir de la fete recu", Jeu.stored("souvenir_lanternes") == had + 1 and Evenements.book(Evenements.of()).fait)
	await pause(0.5)
	await shot("fete_recompense")
	Saison.force_meteo = ""


func _camp_away() -> void:
	## Aubin nous laisse son campement quand il s'installe à la mairie, dès que rien d'autre ne se passe : tout de suite, et pas au milieu d'un
	## essai qui compare l'île avant et après.
	if Jeu.quest("pierre") == "finie" and not Jeu.creative():
		await wait(func() -> bool:
			main.town._fold_camp()
			return Jeu.flag("camp_plie"), 40.0)


func e_vraies_fetes() -> void:
	## La Saint-Valentin, le Carnaval et le 14 juillet, leur aperçu, et le calendrier de l'Avent du premier décembre au 6 janvier.
	await wait(playing, 8.0)
	Saison.force_meteo = "soleil"
	on_day(AVRIL + 1, 14.0)
	await _camp_away()
	var before := JSON.stringify(Jeu.monde.poses) + JSON.stringify(Jeu.monde.arbres) + JSON.stringify(Jeu.monde.relief)
	var was := [Jeu.monde.poses.duplicate(true), Jeu.monde.arbres.duplicate(true), Jeu.monde.relief.duplicate(true)]
	var door := main.batiments.threshold("maison")
	var up := func(f: String) -> bool: return main.deco.theme == f and main.deco._root != null and main.deco._root.get_child_count() > 20
	for fete: String in ["valentin", "carnaval", "juillet"]:
		Themes.force = fete
		main.meteo.refresh()
		main.deco._look = 0.0
		await check("decor de %s en place" % fete, await wait(up.bind(fete), 10.0))
		await check("%s : la grande decoration a sa place" % fete, main.deco._center != Vector2.INF)
		var f: Dictionary = Themes.TOUS[fete]
		await check("%s : une lettre, avec son cadeau" % fete, Jeu.state.courrier.any(func(l: Dictionary) -> bool: return l.titre == f.titre and l.get("objet", "") == f.cadeau))
		main.news.clear()
		await view(door + Vector2(0.6, 3.4), 0.25, 8.0, 0.34)
		await pause(0.8)
		await shot("decor_" + fete)
		var c: Vector2 = main.deco._center
		var to := (door - c).normalized()
		await view(main.walk.nearest_free(c + to * 3.0), atan2(to.x, to.y) + 0.3, 8.0, 0.30)
		await pause(0.6)
		main.news.clear()
		await shot("milieu_" + fete)
		await view(Vector2(-9.0, 9.0), -1.0, 11.0, 0.40)
		await shot("rue_" + fete)
		match fete:
			"valentin":
				var had := Jeu.friendship("grisou")
				Jeu.add_friendship("grisou", 3)
				await check("l'amitie compte double", Jeu.friendship("grisou") == had + 6 and Fards.offered("coeurs"))
			"carnaval":
				Jeu.state.songes = 5
				await check("les peintures sont offertes", Fards.price("dragon") == 0 and Fards.offered("arlequin"))
			"juillet":
				on_day(day_of(7, 14), 22.2)
				main.day.apply(22.2)
				await check("le 14 juillet a 22 h, le feu d'artifice", await wait(func(): return main.town._firing(), 4.0))
				await view(Vector2(-3.4, 4.5), 0.0, 14.0, 0.16)
				await pause(2.0)
				main.news.clear()
				await shot("feu_juillet")
				Clock.hour = 23.5
				await check("a 23 h, c'est fini", not main.town._firing())
				on_day(AVRIL + 1, 14.0)
				main.day.apply(14.0)
	Themes.force = "aucun"
	main.meteo.refresh()
	main.deco._look = 0.0
	await check("la fete finie, tout s'enleve", await wait(func(): return main.deco.theme == "" and (main.deco._root == null or main.deco._root.get_child_count() == 0), 10.0))
	# voir en avance, depuis le panneau
	var mail: int = Jeu.state.courrier.size()
	main.board.open("vraie:carnaval")
	await wait(func(): return main.panel is AffichePanel, 5.0)
	await pause(0.6)
	await shot("fetes_apercu")
	await press_text("Voir en avance, 2 minutes")
	await check("le Carnaval se montre en avance", await wait(up.bind("carnaval"), 10.0) and Themes.really() == "" and Fards.price("dragon") > 0)
	await check("sans lettre ni cadeau", Jeu.state.courrier.size() == mail)
	Themes.essai[1] = Time.get_ticks_msec()
	main.deco._look = 0.0
	await check("deux minutes plus tard, l'ile se rhabille", await wait(func(): return main.deco.theme == "", 10.0))
	if not await check("et rien n'a bouge sur l'ile", before == JSON.stringify(Jeu.monde.poses) + JSON.stringify(Jeu.monde.arbres) + JSON.stringify(Jeu.monde.relief)):
		for k in 3:
			_unlike(was[k], [Jeu.monde.poses, Jeu.monde.arbres, Jeu.monde.relief][k])
	# l'Avent
	var A := main.avent
	await check("en avril, pas de calendrier", A._root == null and Avent.left() == 0)
	on_day(day_of(12, 12), 15.0)
	main.meteo.refresh()
	await check("en decembre, la petite maison est la", await wait(func(): return is_instance_valid(A._root) and A.at != Vector2.INF, 10.0))
	await check("douze portes a ouvrir, et une lettre", Avent.left() == 12 and Jeu.state.courrier.any(func(l: Dictionary) -> bool: return l.titre == "Vingt-quatre petites portes"))
	var front := (door - A.at).normalized()
	await view(main.walk.nearest_free(A.at + front * 2.0), atan2(front.x, front.y) + 0.12, 7.0, 0.26)
	await pause(0.6)
	main.news.clear()
	await shot("avent")
	main.player.face_toward(Vector3(A.at.x, main.player.global_position.y, A.at.y))
	await check("on s'en approche", await wait(func(): return main.current != null and main.current.kind == "avent", 6.0))
	await act()
	await check("les portes, en grand", await wait(func(): return main.panel is AventPanel, 5.0))
	var gold := int(Jeu.state.songes)
	await press_node(main.panel.find_child("Porte1", true, false))
	await check("la premiere : 150 piecettes", int(Jeu.state.songes) == gold + 150 and Avent.opened(1))
	await press_node(main.panel.find_child("Porte1", true, false))
	await check("une seule fois", int(Jeu.state.songes) == gold + 150)
	await press_node(main.panel.find_child("Porte9", true, false))
	await check("la neuvieme : une montagne de coussins", Jeu.stored("coussins") >= 1)
	await press_node(main.panel.find_child("Porte20", true, false))
	await check("la vingtieme attend le 20", not Avent.opened(20))
	await pause(0.5)
	await shot("avent_portes")
	for k in range(2, 13):
		if not Avent.opened(k):
			main.panel._touch(k)
	await check("les douze portes sont ouvertes", Avent.left() == 0)
	await shut()
	await wait(playing, 5.0)
	await pause(0.5)
	await shot("avent_ouvertes")
	on_day(day_of(1, 3, 2028), 15.0)
	await check("le 3 janvier, tout peut encore s'ouvrir", Avent.left() == 12 and A.take(24) and Jeu.stored("boule_neige") == 1)
	on_day(day_of(1, 7, 2028), 15.0)
	await check("le 7, elle est remontee au grenier", await wait(func(): return A._root == null, 10.0) and Avent.left() == 0)
	on_day(AVRIL + 1, 11.0)
	main.meteo.refresh()
	Saison.force_meteo = ""


func day_of(month: int, day: int, year := 2027) -> int:
	return CalendrierPanel.first_of(year * 12 + month - 1) + day - 1


func e_tresor() -> void:
	## Rendez-vous de la semaine : chasse au trésor, concours, marché.
	Saison.force_meteo = "soleil"
	for d in [[AVRIL + 1, 10.0, "tresor"], [AVRIL + 2, 11.0, "concours"], [AVRIL + 5, 19.0, "marche"]]:
		on_day(d[0], d[1])
		main.events._t = 0.0
		await wait(func(): return main.events.here.get("id", "") == d[2], 5.0)
		await check("rendez-vous %s ouvert" % d[2], main.events.here.get("id", "") == d[2])
		var c: Vector2 = main.events.center
		await view(c + Vector2(0.4, 4.6), 0.0, 9.0, 0.36)
		await pause(1.0)
		await shot("semaine_" + d[2])
	Saison.force_meteo = ""


func e_course() -> void:
	## Court réellement d'un anneau à l'autre, avec le même chemin qu'un joueur pressé.
	Clock.hour = 11.0
	await wait(playing, 6.0)
	main.race.start()
	await wait(func(): return main.race.running and main.race._count <= 0.0, 12.0)
	await shot("course_depart")
	var t0 := Time.get_ticks_msec()
	while main.race.running and Time.get_ticks_msec() - t0 < 400000:
		var k := main.race.next
		var since := main.race.time
		main.player.go_to(main.race._way[k])
		# compté au chronomètre de la course, qui ralentit avec le jeu sur une machine lente
		await wait(func(): return not main.race.running or main.race.next != k or main.race.time - since > 14.0, 200.0)
		if main.race.running and main.race.next == k:
			break
		if k == 7:
			await shot("course_place")
	await check("course terminee, record %.1f s" % float(Jeu.state.records.get("course", 0.0)), float(Jeu.state.records.get("course", 0.0)) > 0.0)
	await pause(0.6)
	await shot("course_arrivee")


func e_photo() -> void:
	## Mode photo : pose, humeur, filtre, cadre, déclencheur, album.
	if DisplayServer.get_name() == "headless":
		log_line("pas d'image sans ecran : la photo se joue avec")
		return
	await wait(playing, 6.0)
	for n in Album.all():
		Album.remove(n)
	Clock.hour = 15.0
	main.player.teleport(Vector2(-7.6, 1.2), Vector2(0.2, 1))
	main.cam.yaw = 0.35
	main.cam.snap()
	await open_outside("photo")
	await check("le mode photo s'ouvre", await wait(func(): return main.photo.active, 5.0))
	await pause(0.8)
	await shot("photo_ouvert")
	var ui := main.photo.ui
	await press_icon("danse")
	await pause(0.3)
	await press_text("Coucou")
	await press_icon("visage")
	await pause(0.3)
	await press_text("Rieur")
	await pause(0.5)
	await shot("photo_pose")
	await press_icon("palette")
	await pause(0.3)
	await press_text("Soleil")
	await press_icon("scene")
	await pause(0.3)
	await press_text("Carte postale")
	await press_icon("scene")
	var yaw := main.cam.yaw
	var s := get_viewport().get_visible_rect().size
	await drag(s * Vector2(0.5, 0.5), s * Vector2(0.58, 0.47))
	await pause(0.5)
	await check("la camera tourne au doigt", absf(main.cam.yaw - yaw) > 0.05)
	await shot("photo_cadre")
	await press_node(ui._shoot)
	await wait(func(): return Album.all().size() == 1 and not ui._busy, 6.0)
	await check("la photo est dans l'album", Album.all().size() == 1)
	var im := Image.load_from_file(ProjectSettings.globalize_path("%s/%s" % [Album.DOSSIER, Album.all()[0]]))
	await check("elle montre bien quelque chose, sans les boutons (%d x %d, %d nuances)" % [im.get_width(), im.get_height(), variety(im)], variety(im) > 20 and im.get_pixel(int(im.get_width() * 0.5), im.get_height() - 4).get_luminance() > 0.9)
	im.save_jpg(out + "/album_photo.jpg", 0.9)
	await pause(1.4)
	for k in ModePhoto.FILTERS.size():
		ui._choose("filtre", k)
		await pause(0.15)
		if k in [3, 4, 6]:
			await shot("photo_filtre_%d" % k)
	ui._choose("filtre", 0)
	ui._choose("cadre", 0)
	await press_node(ui._album)
	await wait(func(): return main.layer.get_children().any(func(n): return n is AlbumPanel), 3.0)
	await pause(0.5)
	await shot("album")
	var p: AlbumPanel = main.layer.get_children().filter(func(n): return n is AlbumPanel)[0]
	await press_node(p._grid.get_child(0))
	await pause(0.4)
	await check("on la regarde en grand", p._one != "" and p._tex != null)
	await shot("album_photo_grande")
	await press_text("Supprimer")
	await press_text("Toucher encore pour supprimer")
	await pause(0.3)
	await check("supprimer demande confirmation puis efface", Album.all().is_empty())
	p.close()
	await pause(0.4)
	await press_icon("fermer")
	await check("retour au jeu", await wait(playing, 5.0) and not main.photo.active and not main.cam.photo)
	await check("le personnage reprend vie", main.player.avatar._action == "" and main.player.avatar.expression == "neutre")


func e_voyage() -> void:
	## Nérée fait traverser jusqu'à l'île aux Palmes ; on y ramasse, puis on rentre.
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(10))      # les îles s'ouvrent au niveau 10
	Jeu.add_item("perle_reve", 2, true)
	var pearls := Jeu.total("perle_reve")
	await check("Neree est au port", await keeper("port", 15.0))      # les matins de marché, elle est dehors, à son étal
	await insist("Partir en voyage", func() -> bool: return main.panel is ChoixPanel)
	await pause(0.6)
	await shot("voyage_choix")
	var home: int = Jeu.state.world.arbres.size()
	var here := [Saison.of(), Saison.label(), Saison.weather()]
	var t: Array = main.panel.find_children("*", "Tuile", true, false)
	t.sort_custom(func(a: Tuile, b: Tuile) -> bool: return a.global_position.y < b.global_position.y or a.global_position.y == b.global_position.y and a.global_position.x < b.global_position.x)
	await check("cinq iles au choix (%d)" % t.size(), t.size() == 5)
	await press_node(t[0])
	await check("arrivee sur l'ile aux Palmes", await wait(func(): return Jeu.dream() and playing(), 400.0) and main.data.id() == "palmes")
	await check("le premier voyage est offert, la maison est intacte", Jeu.total("perle_reve") == pearls and not Voyages.free_trip() and Jeu.state.world.arbres.size() == home)
	await pause(1.0)
	await shot("ile_palmes")
	await check("la saison, la date et le temps sont ceux de la maison : %s" % str(here), [Saison.of(), Saison.label(), Saison.weather()] == here)
	await check("les betes de l'ete y vivent toujours", Peche.pool("mer", Saison.of(), 12.0, "soleil").size() >= Peche.pool("mer", "ete", 12.0, "soleil").size())
	var n := int(Jeu.state.stats.picked)
	await pick("coquillage")
	await check("ramassage sur l'ile revee", int(Jeu.state.stats.picked) > n)
	await view(Vector2(3.0, 9.0), 0.9, 12.0, 0.40)
	await shot("ile_palmes_lagon")
	await main._open_map()
	await pause(0.7)
	await shot("ile_palmes_carte")
	await shut()


func e_secret() -> void:
	## La pierre donne un indice, la relique se trouve, puis on visite les deux autres îles.
	if not Jeu.dream():
		await main.travel.go("palmes")
	var L: Dictionary = main.data.layout
	main.player.teleport(Vector2(L.stele[0], L.stele[1] + 1.4), Vector2(0, -1))
	await pause(0.5)
	await act()
	await wait(func(): return main.panel is LecturePanel, 4.0)
	await pause(0.5)
	await shot("pierre_du_reveur")
	await shut()
	await check("indice affiche : %s" % main.hud.goal.text(), main.hud.goal.text().contains("secret"))
	main.player.teleport(Vector2(L.secret[0] - 1.0, L.secret[1]), Vector2(1, 0))
	await pause(0.5)
	await act()
	await wait(func(): return Jeu.stored("relique_conque") > 0, 6.0)
	await pause(0.7)
	await shot("secret_trouve")
	await check("relique trouvee", Jeu.stored("relique_conque") > 0)
	await wait(playing, 8.0)
	for id in ["givre", "feuilles"]:
		await main.travel.go(id)
		await wait(playing, 60.0)
		await pause(1.0)
		await shot("ile_" + id)
		await check("%s : la vraie saison (%s), et ses propres fleurs" % [id, Saison.of()], Saison.of() == Saison.of(Clock.today()) and Saison.suits([Voyages.ILES[id].saison]))
		await view(Vector2(main.data.layout.bassin[0], main.data.layout.bassin[1] + 8.0), 0.0, 13.0, 0.5)
		await shot("ile_%s_lac" % id)
	# retour en barque
	var P: Dictionary = main.data.layout.ponton
	main.player.teleport(Vector2(P.x, float(P.z) + 6.0), Vector2(1, 0))
	await pause(0.5)
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await talk_through(["Oui"])
	await check("retour a la maison", await wait(func(): return not Jeu.away() and playing(), 60.0) and main.data.id() == "")
	await pause(0.8)
	await shot("retour_au_ponton")
	await check("la maison et les batiments sont la", main.batiments.nodes.size() == Jeu.state.world.batiments.size())


func e_titre_retour() -> void:
	## L'île modèle a disparu de l'écran titre ; la partie s'enregistre, et reprend.
	await wait(playing, 8.0)
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Jeu.state.name = "Mika"
	Jeu.state.look = Avatar.default_look()
	Jeu.state.flags["rencontre_aubin"] = true
	Jeu.state.flags["tutoriel"] = true
	Jeu.state.songes = 321
	await _start_state()
	main.player.teleport(Vector2(30.0, 5.4))
	main.save()
	await main._back_to_title()
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 40.0)
	await pause(0.8)
	await shot("titre_sans_modele")
	var talk: Bouton = main.panel.find_child("Discord", true, false)
	await check("le Discord est a l'accueil", talk != null and talk.is_visible_in_tree())
	await press_node(talk)
	await pause(0.5)
	await shot("titre_discord")
	await check("il previent avant d'ouvrir", main.panel.find_children("*", "Question", true, false).size() == 1)
	await press_text("Pas maintenant")
	await pause(0.5)
	await check("plus d'ile modele", not main.panel.find_children("*", "Bouton", true, false).any(func(b: Bouton) -> bool: return b.text.contains("modèle")))
	await press_text("Solo")
	await check("la partie reprend", await wait(playing, 60.0) and Jeu.state.name == "Mika" and int(Jeu.state.songes) == 321)
	await check("devant chez soi, meme si l'on etait parti loin", not main.inside and main.player.pos2().distance_to(main.batiments.threshold("maison")) < 1.6)


func e_createur() -> void:
	## L'île terminée : invisible pour tout le monde, ouverte au créateur, et sans effet sur la partie.
	main.save()
	var mine := FileAccess.get_file_as_string(Jeu.path())
	Settings.set_v("createur", false)
	await main._back_to_title()
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0)
	await pause(0.8)
	var t: Titre = main.panel
	var seen := func() -> bool: return t.find_child("IleTerminee", true, false) != null
	await check("un joueur ne voit aucun bouton", not seen.call())
	for k in 5:
		await tap(t._ver.get_global_transform() * Vector2(60, 50))
	await check("cinq touchers sur la version demandent le code", await wait(func(): return not t.find_children("*", "SaisiePanel", true, false).is_empty() or t.get_children().any(func(n: Node) -> bool: return n is SaisiePanel), 4.0))
	await pause(0.5)
	await shot("createur_code")
	var p: SaisiePanel = t.get_children().filter(func(n: Node) -> bool: return n is SaisiePanel)[0]
	p._field.text = "12345678"
	p._send()
	await pause(0.3)
	await check("un mauvais code n'ouvre rien", not seen.call() and not Settings.get_v("createur"))
	p.written.emit("")                   # le vrai code n'est écrit nulle part : on passe à la suite comme s'il était bon
	p.close()
	await pause(0.6)
	await check("le bouton apparait, pour toujours sur ce telephone", seen.call() and Settings.get_v("createur"))
	await shot("createur_titre")
	await press_text("Île terminée")
	await check("on visite l'ile terminee", await wait(playing, 90.0) and Vitrine.here() and Jeu.monde.batiments.size() >= 24 and Jeu.state.name == "Mika")
	await check("chaque porte a son chemin %s" % [Voirie.lonely(main.world.data, Jeu.monde)], Voirie.lonely(main.world.data, Jeu.monde).is_empty())
	await pause(1.0)
	await shot("createur_ile")
	await view(Vector2(48, 9), -0.5, 26.0, 0.7)
	await shot("createur_est")
	await view(Vector2(-22, 11), 0.4, 24.0, 0.7)
	await shot("createur_potager")
	main._open_friends()
	await check("personne d'autre ne peut y venir", not main.panel is AmisPanel and playing())
	Jeu.state.songes = 5
	main.save()
	await check("rien ne s'enregistre", not FileAccess.file_exists(Jeu.path()))
	await main._back_to_title()
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 60.0)
	await check("la partie n'a pas bouge", Jeu.slot == "" and Jeu.state.name == "Mika" and FileAccess.get_file_as_string(Jeu.path()) == mine)
	await press_text("Solo")
	await wait(playing, 60.0)
	Settings.set_v("createur", false)


# --- réglages : famille, copies de la partie, aide ------------------------------------------------------------------------

func _settings_tab(t: String) -> ReglagesPanel:
	if not main.panel is ReglagesPanel:
		if main.panel != null and not main.panel is Titre:
			await shut()
		if not main.layer.get_children().any(func(n): return n is ReglagesPanel):
			await press_icon("reglages")
	var found := func() -> Array: return main.layer.get_children().filter(func(n): return n is ReglagesPanel and not n.is_queued_for_deletion())
	await wait(func(): return found.call().size() > 0, 5.0)
	await pause(0.5)
	await press_text(t)
	await pause(0.4)
	return found.call()[0]


func _write(p: Control, t: String) -> void:
	## Écrit dans la petite fenêtre ouverte par-dessus, puis valide.
	await wait(func(): return p.get_children().any(func(n): return n is SaisiePanel), 4.0)
	var s: SaisiePanel = p.get_children().filter(func(n): return n is SaisiePanel)[-1]
	await pause(0.4)
	s._field.text = t
	await press_node(s.body.get_node("Ok"))
	await pause(0.5)


func _toggle(p: ReglagesPanel, t: String) -> Interrupteur:
	return p._list.get_children().filter(func(n): return n is Interrupteur and n.label == t)[0]


func _reply(p: ReglagesPanel) -> String:
	return p._list.get_node("Reponse").text if is_instance_valid(p) and p._list.has_node("Reponse") else ""


func e_langues() -> void:
	## On change de langue en pleine partie, au doigt : les panneaux des magasins et les boutons d'action suivent tout de suite.
	if not Jeu.loose():
		await e_vitrine()
	var was := Langue.code()
	main.player.teleport(main.batiments.threshold("boutique") + Vector2(1.5, 5.0), Vector2(-0.2, -1.0))
	main.bugs.clear()
	main.bugs._spawn = 1e6
	await wait(func(): return playing() and main.hud._more.size() >= 2, 15.0)      # le compagnon nous rejoint : trois choses à lui dire
	var signs := main.world.find_children("Enseigne*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is Enseigne)
	for c: String in ["es", "en", "fr"]:
		await _settings_tab("Langue")
		await press(func(b: Bouton) -> bool: return b.name == "Langue_" + c, c)
		await check("%s : la langue change en pleine partie" % c, await wait(func(): return Langue.code() == c, 20.0))
		await pause(0.6)
		await shut()
		await wait(playing, 6.0)
		await wait(func(): return main.hud._act_label.visible and main.hud._more.size() >= 2, 15.0)
		await pause(0.4)
		await check("%s : les %d panneaux des magasins sont repeints" % [c, signs.size()], signs.size() >= 10 and signs.all(func(e: Enseigne) -> bool: return e.get_child_count() == 1 and e.get_child(0).get_child_count() == 3 and e._said == Langue.t(Enseigne.word(e._of))))
		var h := main.hud
		var l := h._act_label
		await check("%s : le nom de l'action tient a l'ecran (« %s »)" % [c, Langue.t(h._act_text.text)], not l.visible or l.size.x < l.get_combined_minimum_size().x + 1.0 and l.position.x + l.size.x < h.size.x)
		await check("%s : le compagnon garde son nom" % c, h._act_text.text.contains("Biscuit") and l.visible and h._act_text.atr(h._act_text.text).contains("Biscuit"))
		var tight := h._more.filter(func(b: Bouton) -> bool: return b.size.x < b._fit().x - 15.0 or b.position.x + b.size.x > h.size.x)
		await check("%s : les autres actions aussi (%s)" % [c, ", ".join(h._more.map(func(b: Bouton) -> String: return Langue.t(b.text)))], tight.is_empty())
		await shot("langue_" + c)
	Langue.choose(was)


func e_reglages() -> void:
	## Contrôle parental, copie de la partie et reprise de cette copie, aide et mentions légales.
	await e_direct()
	Settings.set_v("code_famille", "")
	Settings.set_v("multi", true)
	var p := await _settings_tab("Famille")
	await shot("reglages_famille")
	var lock: Control = p._list.get_children().filter(func(n: Node) -> bool: return n is Bouton and "code" in n.text)[0]
	await check("le code famille se voit sans faire defiler", p._sc.get_global_rect().encloses(lock.get_global_rect()))
	p._sc.scroll_vertical = 4000
	await pause(0.3)
	await shot("reglages_famille_bas")
	p._sc.scroll_vertical = 0
	await pause(0.3)
	await press_text("Protéger")
	await _write(p, "12a4")
	await check("un code famille a quatre chiffres", Settings.get_v("code_famille") == "")
	await _write(p, "4821")
	await check("code famille enregistre", String(Settings.get_v("code_famille")).length() == 64)
	if Relais.url() != "":
		Settings.set_v("ville_internet", false)
		p._refill()                      # ouverte d'office depuis la 0.14 : on part de « fermée »
		await pause(0.2)
		p._sc.ensure_control_visible(_toggle(p, "Et aussi par internet"))
		await pause(0.3)
		await press_node(_toggle(p, "Et aussi par internet"))
		await _write(p, "1111")
		await check("sans le bon code, la ville ne s'ouvre pas a internet", not Settings.get_v("ville_internet"))
		await _write(p, "4821")
		await check("avec le code, un adulte peut l'ouvrir", Settings.get_v("ville_internet"))
		Settings.set_v("ville_internet", false)
		p._sc.scroll_vertical = 0
		await pause(0.3)
	await press_node(_toggle(p, "Multijoueur"))
	await _write(p, "1111")
	await shot("reglages_code_refuse")
	await check("un mauvais code n'ouvre rien", Settings.get_v("multi"))
	await _write(p, "4821")
	await check("le bon code ferme le multijoueur", not Settings.get_v("multi"))
	await shut()
	await open_outside("amis")
	await wait(func(): return main.panel is Question, 5.0)
	await pause(0.6)
	await shot("multijoueur_ferme")
	await check("le multijoueur est bien ferme", main.panel is Question)
	await press_text("Fermer")
	await wait(playing, 5.0)
	p = await _settings_tab("Famille")
	await press_node(_toggle(p, "Multijoueur"))
	await _write(p, "4821")
	await pause(0.3)
	await press_text("Retirer")
	await _write(p, "4821")
	await check("tout est rouvert", Settings.get_v("multi") and Settings.get_v("code_famille") == "")
	MiseAJour.forced = true
	Settings.set_v("version_vue", "99.1.0.7")
	p = await _settings_tab("Infos")
	await shot("reglages_infos")
	p._sc.ensure_control_visible(p.find_child("Version", true, false))
	await pause(0.3)
	await check("les reglages proposent la nouvelle version", p.find_child("Version", true, false).text == "Télécharger la version 99.1.0")
	await shot("reglages_version")
	Settings.set_v("version_vue", "")
	MiseAJour.forced = false
	p._sc.scroll_vertical = 4000
	await pause(0.3)
	await shot("reglages_infos_bas")
	await press_text("Lire les licences")
	await pause(0.6)
	await shot("licences")
	await press_icon("fermer")
	await pause(0.5)
	# copier la partie, continuer à jouer, puis reprendre la copie
	p = await _settings_tab("Partie")
	await shot("reglages_partie")
	Jeu.state.songes = 4321
	var alone := not Fichiers.ready_()
	var copy := "living-lands_mika_jour%d.ile" % Jeu.days_here()      # le nom que le jeu donne à la copie
	log_line("FENETRE enregistrer" if not alone else "pas de fenetre de fichiers ici : copie dans les documents")
	await press_text("Copier ma partie")
	await wait(func(): return _reply(p).begins_with("Enregistré"), 20.0 if alone else 240.0)
	await check("la partie est copiee (%s)" % _reply(p), _reply(p).begins_with("Enregistré"))
	var where := _reply(p).trim_prefix("Enregistré dans ")
	await shot("partie_copiee")
	Jeu.state.songes = 7
	Jeu.state.name = "Autre"
	await press_text("Retour à l'écran titre")
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 30.0)
	await pause(1.0)
	p = await _settings_tab("Partie")
	if alone:
		var f := where.path_join(copy)
		var b := FileAccess.get_file_as_bytes(f)
		DirAccess.remove_absolute(f)
		await check("le fichier copie est complet", b.size() > 1000)
		if Jeu.import_bytes(b) == "":
			p.restored.emit()
	else:
		await press_text("Reprendre une copie")
		await pause(0.3)
		log_line("FENETRE ouvrir " + copy)
		await press_text("Remplacer")
	await wait(func(): return Jeu.state.name == "Mika" and int(Jeu.state.songes) == 4321 and not main.voile.is_open(), 10.0 if alone else 240.0)
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 40.0)
	await check("la copie a remplace la partie", Jeu.state.name == "Mika" and int(Jeu.state.songes) == 4321)
	await pause(1.0)
	await shot("partie_reprise")
	await press_text("Solo")
	await wait(playing, 40.0)
	await check("on rejoue la partie reprise", playing() and Jeu.state.name == "Mika" and int(Jeu.state.songes) == 4321)


# --- le deuxième port et la grande ville --------------------------------------------------------------------------------------

func _any_kind(kind: String) -> Interactable:
	for c in main.inter._cells.values():
		for i: Interactable in c:
			if i.kind == kind and i.enabled:
				return i
	return null


func _touch(i: Interactable, done_: Callable, step := 1.0, seconds := 8.0) -> bool:
	## S'approche et touche le bouton jusqu'à ce que cela marche : un habitant peut passer au tout dernier moment, on le salue et l'on revient.
	for k in 4:
		await _stand_at(i, step)
		await act()
		if await wait(done_, seconds):
			return true
		if main.box.is_open():
			await talk_through(["À bientôt"])
		await wait(playing, 8.0)
	return done_.call()


func _stand_at(i: Interactable, back := 1.0) -> bool:
	## Se place devant une interaction, tourné vers elle.
	var p := Vector2(i.pos.x, i.pos.z)
	var at: Vector2 = i.stand if i.stand != Vector2.INF else p + Vector2(0, back)
	if main.walk.blocked(at, 0.2):
		at = Vector2(main.walk.nearest_free(at))
	main.player.teleport(at, (p - at).normalized())
	await pause(0.5)
	return main.current == i


func e_ports() -> void:
	## Deux ports au bord de l'eau : le petit pour les îles rêvées, le grand pour la ville. Le petit attend le niveau 10, le paquebot le niveau 15.
	await wait(playing, 8.0)
	Jeu.set_flag("rencontre_aubin")
	Clock.hour = 10.0
	main.folk.place_all()
	var w := main.walk
	var hut: Dictionary = Jeu.monde.batiments.port
	await check("la maison du port a les pieds dans l'eau", main.data.height(hut.x, hut.z + 2.0) < 0.1 and Batiments.at_sea(Vector2(hut.x, hut.z)))
	await check("on va a pied de la maison aux deux ports", w.connected(main.batiments.threshold("maison"), main.batiments.threshold("port")) and w.connected(main.batiments.threshold("maison"), main.batiments.threshold("grand_port")))
	await check("chaque port est relie par une rue", Voirie.lonely(main.world.data, Jeu.monde).filter(func(b: String) -> bool: return b in ["port", "grand_port"]).is_empty())
	await view(main.batiments.threshold("port") + Vector2(-0.2, 1.4), 0.0, 11.0, 0.42)
	await shot("port_au_bord_de_l_eau")
	await view(Places.at("quai", Places.FOOT) + Vector2(0, -1.0), 0.0, 12.0, 0.44)
	main.player.go_to(Places.QUAY + Vector2(3.9, 1.0))
	await check("on monte sur le grand quai a pied", await wait(func(): return main.player.pos2().distance_to(Places.QUAY + Vector2(3.9, 1.0)) < 0.7, 14.0) and main.player.global_position.y > 1.0)
	await shot("grand_quai")
	await view(Places.QUAY + Vector2(1.0, 1.6), PI, 9.0, 0.24)
	await shot("grand_quai_paquebot")
	var i := _any_kind("paquebot")
	await check("le paquebot est amarre", i != null and is_instance_valid(main.city.ship))
	var been := int(Jeu.state.stats.get("voyages", 0))
	Jeu.state.stats["voyages"] = 0
	Jeu.state.erase("ville")
	Jeu.state.eclats = Jeu.threshold(4)
	main.cam.yaw = 0.0
	await _stand_at(_any_kind("barque"), 1.0)
	await act()
	var boat := await talk_through()
	await check("avant le niveau 10, la barque attend : %s" % str(boat), not boat.is_empty() and String(boat[-1]).contains("niveau 10") and not Jeu.dream())
	await wait(playing, 5.0)
	Jeu.state.eclats = Jeu.threshold(10) - 1
	Jeu.gain(5)
	await pause(1.2)
	await check("au niveau 10, le jeu annonce les iles a ressources", Jeu.level() == 10 and Voyages.reached() and Progres.gains_of(10).any(func(g: Dictionary) -> bool: return String(g.t).contains("ressources")))
	await shot("niveau_10")
	await wait(playing, 8.0)
	Jeu.state.stats["voyages"] = been
	await _stand_at(main.batiments.nodes[main.batiments.find("grand_port")].acts[0])
	await act()
	var said := await talk_through()
	await check("avant le niveau 15, le paquebot attend : %s" % str(said), not said.is_empty() and String(said[-1]).contains("niveau 15") and not Jeu.in_town())
	await wait(playing, 5.0)
	Jeu.state.eclats = Jeu.threshold(15) - 1
	Jeu.gain(5)
	await pause(1.2)
	await check("au niveau 15, le jeu annonce le paquebot", Jeu.level() == 15 and Progres.gains_of(15).any(func(g: Dictionary) -> bool: return String(g.t).contains("Belle-Étoile")))
	var cards: Array = ([main.news._data] + main.news._queue).filter(func(d: Array) -> bool: return not d.is_empty() and String(d[0]).begins_with("Niveau 15"))
	await check("tout est dit, en %d cartes de quatre lignes au plus" % cards.size(), cards.reduce(func(n: int, d: Array) -> int: return n + d[2].size(), 0) == Progres.gains_of(15).size() and cards.all(func(d: Array) -> bool: return d[2].size() <= Annonce.LIGNES))
	await wait(func(): return main.news.busy() and String(main.news._data[0]).begins_with("Niveau 15") and main.news._card.has_meta("la"), 30.0)
	await shot("niveau_15")


func e_traversee() -> void:
	## On embarque au doigt, le paquebot part, on arrive en ville.
	await wait(playing, 8.0)
	Jeu.set_flag("rencontre_aubin")
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(15))
	Clock.hour = 10.0
	await _stand_at(main.batiments.nodes[main.batiments.find("grand_port")].acts[0])
	await act()
	await check("la traversee est proposee", await wait(func(): return main.panel is ChoixPanel, 5.0))
	await pause(0.7)
	await shot("paquebot_choix")
	var home := JSON.stringify(Jeu.state.world.batiments, "", true)
	var h := Clock.hour
	var web := Relais.address
	Relais.address = "ws://127.0.0.1:9/ville"          # personne au bout : un essai ne va pas chez les vrais joueurs
	Settings.set_v("ville_internet", true)
	Settings.set_v("ville_internet_vu", false)
	await press_node(main.panel.find_children("*", "Tuile", true, false)[0])
	await pause(2.6)
	await shot("paquebot_depart")
	await check("arrivee a Belle-Etoile", await wait(func(): return Jeu.in_town() and (playing() or main.panel is Question), 90.0))
	await check("une seule fois, le jeu dit que la ville est ouverte a tous", await wait(func(): return main.panel is Question, 12.0))
	await pause(0.7)
	await shot("ville_question_internet")
	await press_text("Même Wi-Fi seulement")
	await check("et l'on peut refuser : plus rien ne passe par internet", await wait(playing, 6.0) and not Settings.get_v("ville_internet") and Settings.get_v("ville_internet_vu") and not main.share.web.active())
	Relais.address = web
	await pause(1.2)
	await shot("ville_arrivee")
	await check("mon ile n'a pas bouge", JSON.stringify(Jeu.state.world.batiments, "", true) == home and Jeu.home == Jeu.state.world)
	await check("en ville, il est la meme heure que chez soi (%.1f)" % h, Clock.town and absf(Clock.hour - h) < 0.5)
	await check("%d habitants connus en ville" % Citadins.book().size(), Citadins.book().size() == 22)


func _at_home() -> void:
	## Dehors, sur son île, quoi qu'ait laissé l'étape d'avant.
	await wait(playing, 8.0)
	if main.inside:
		await main._go_out("")
		await wait(playing, 15.0)
	if Jeu.in_town():
		await main.city.leave()
		await wait(func(): return not Jeu.in_town() and playing(), 90.0)
	elif Jeu.away():
		await main.travel.go("")
		await wait(func(): return not Jeu.away() and playing(), 90.0)


func _to_town(hour := 14.0) -> void:
	await wait(playing, 8.0)
	Jeu.set_flag("rencontre_aubin")
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(15))
	Jeu.state.songes = maxi(int(Jeu.state.songes), 30000)
	Settings.set_v("ville_internet_vu", true)
	if not Jeu.in_town():
		await main.city.go()
		await wait(func(): return Jeu.in_town() and playing(), 90.0)
	Clock.hour = hour                    # sans attendre l'image suivante : sinon chacun choisit encore ce qu'il faisait à l'heure d'avant
	Jeu.visite["meteo"] = "soleil"
	main.meteo.refresh()
	main.folk.place_all()
	await pause(0.8)


func e_ville() -> void:
	## Les rues, les gens, les boutiques, le coiffeur.
	await _to_town(14.0)
	var out: Array = main.folk.all.values().filter(func(v: Villager) -> bool: return v is Voisin and not (v as Voisin).away)
	await check("%d habitants dehors a 14 h" % out.size(), out.size() >= 6)
	await view(Vector2(0, 21), 0.0, 13.0, 0.30)
	await shot("ville_place")
	await view(Vector2(-14, 15.4), 0.55, 12.0, 0.26)
	await shot("ville_rue")
	await main._open_map()
	await pause(0.8)
	await shot("ville_carte")
	await shut()
	# une rencontre
	var v: Voisin = null
	for o: Voisin in out:
		if not Jeu.flag("rencontre_" + o.id) and not Citadins.keeper(o.id) and o._seat.is_empty():
			v = o
	if await check("quelqu'un a rencontrer", v != null):
		v.force_near(Vector2(main.walk.nearest_free(Vector2(3.5, 17.0))), Vector2(-0.4, 1.0))
		v._timer = 90.0
		main.player.teleport(Vector2(1.6, 18.4), Vector2(1, -0.6))
		await meet_villager(v)
		await wait(playing, 6.0)
		await check("rencontre avec %s" % v.id, Jeu.flag("rencontre_" + v.id) and Guide.townsfolk_met() >= 1)
	for who: String in Citadins.book():
		Jeu.set_flag("rencontre_" + who)      # les présentations sont faites : chacun parle de son métier
	# les boutiques
	for b: Array in [["mille_tiroirs", "Voir les tiroirs"], ["paillette", "Voir la collection"], ["casserole", "Voir la carte"], ["octave", "Voir"], ["verriere", "Voir"]]:
		if not await check("quelqu'un tient %s" % b[0], await keeper(b[0], 14.0)):
			await leave_shop()
			continue
		await shot("ville_" + b[0])
		if await check("%s ouvre sa vitrine" % b[0], await ask_keeper(b[1]) and main.panel is BoutiquePanel):
			await pause(0.6)
			await shot("ville_%s_vitrine" % b[0])
			var p: BoutiquePanel = main.panel
			var goods := Commerce.today(b[0]).filter(func(s): return int(s.reste) > 0 and not s.get("deja", false) and not s.has("niv"))
			var id: String = goods[0].id
			p.choose(id)
			await pause(0.3)
			var money := int(Jeu.state.songes)
			await press_text("Acheter")
			await pause(0.4)
			await check("%s : %s pour %d piécettes (%d articles)" % [b[0], id, money - int(Jeu.state.songes), goods.size()], int(Jeu.state.songes) < money and Guide._stat("achats_" + b[0]) >= 1)
			await press_icon("fermer")
			await talk_through()
		await leave_shop()
	# le coiffeur
	await check("Basile est au salon", await keeper("coiffeur", 14.0))
	var before := int(Jeu.state.look.hair)
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await talk_through(["Changer de coiffure"])
	if await check("le miroir du salon s'ouvre", await wait(func(): return main._creator != null, 12.0)):
		await pause(1.0)
		var c := main._creator
		var cut: int = Db.wardrobe.hair.map(func(h: Dictionary) -> String: return h.id).find("lion")
		var box: Case = c._list.find_children("*", "Case", true, false).filter(func(x: Case) -> bool: return x.get_meta("i", -1) == cut and x.tex != null and "hair_" in x.tex.resource_path)[0]
		c._scroll.ensure_control_visible(box)
		await pause(0.3)
		await tap(box.get_global_transform() * (box.size * 0.5))
		await pause(1.2)
		await shot("ville_coiffeur")
		var money := int(Jeu.state.songes)
		await press_text("Adopter")
		await wait(playing, 8.0)
		await check("nouvelle coupe, payee %d piécettes" % (money - int(Jeu.state.songes)), int(Jeu.state.look.hair) == cut and cut != before and money > int(Jeu.state.songes))
	await leave_shop()


func stand(at: Vector2, face: Vector2, kinds: Array) -> bool:
	## Se met à cet endroit jusqu'à ce que le bouton propose ce que l'on attend : un habitant ou un insecte peut passer juste devant.
	for k in 14:
		if main.box.is_open():
			await talk_through(["À bientôt"])
			await wait(playing, 8.0)
		main.player.teleport(at, face)
		await pause(0.4)
		await steady()
		if main.current != null and main.current.kind in kinds:
			return true
		main.bugs.clear()
		await pause(0.8)
	return false


func _kiosk(g: String, hard := "Facile") -> PartieRecre:
	## Au kiosque : on ouvre la fenêtre, on choisit le jeu et la difficulté avec de vraies touches, et l'on attend le départ.
	await wait(playing, 8.0)
	main.bugs.clear()                      # un insecte posé là passerait devant : « Jouer » irait sur le petit bouton d'à côté
	main.bugs._spawn = 1e6
	for again in 4:
		for k in 12:                       # un habitant passe devant le comptoir : on le laisse s'éloigner, sinon c'est à lui que l'on parle
			main.player.teleport(Vector2(main.walk.nearest_free(Recre.door())), Vector2(-0.3, -1))
			await pause(0.4)
			await steady()
			if main.current != null and main.current.kind == "recre":
				break
			await pause(0.8)
		await act()
		if await wait(func(): return main.panel is RecrePanel, 5.0):
			break
		await talk_through(["À bientôt"])      # il est passé au tout dernier moment : on le salue, et l'on revient au comptoir
		await wait(playing, 8.0)
	if not main.panel is RecrePanel:
		return null
	var p: RecrePanel = main.panel
	await pause(0.4)
	var tile: Tuile = p._games.get_children().filter(func(t: Tuile) -> bool: return t.get_meta("id") == g)[0]
	p._sc.ensure_control_visible(tile)      # en bas de la liste : on fait défiler
	await pause(0.3)
	await press_node(tile)
	await press_node(p._hards.get_node(hard))
	await shot("recre_" + g + "_choix")
	await press_node(p._go)
	await wait(func(): return main.recess.step == "jeu", 14.0)
	return main.recess.game if main.recess.step == "jeu" else null


func _recess_end(again := false) -> void:
	await press_node(button(func(x: Bouton) -> bool: return x.text == ("Encore" if again else "Terminer")))


func e_recre() -> void:
	## La récré : on cherche, on se cache, on peint la place, on rapporte un fanion. Le joueur modèle se sert des vraies touches.
	await _to_town(15.0)
	# les rochers de la ville se cassent comme chez soi (il y avait une erreur, et rien ne tombait)
	var rocks: Array = main.nature._inter.values().filter(func(r: Interactable) -> bool: return r.kind == "rocher")
	if await check("la ville a des rochers", not rocks.is_empty()):
		var laid: int = main.pickups._holder.get_child_count()
		await check("un coup de pioche, et ça tombe", main.pickups.mine(rocks[0], main.player.global_position) == "" and int(Jeu.monde.pris.rochers.get(rocks[0].data.id, 0)) == 1 and main.pickups._holder.get_child_count() > laid)
	# au bout du quai, un panneau dit à quoi l'on joue, et montre où
	main.player.teleport(Vector2(main.walk.nearest_free(Affiche.EN_VILLE + Vector2(0, 1.4))), Vector2(0, -1))
	await pause(0.5)
	await steady()
	if await check("un panneau des jeux attend au bout du quai", main.current != null and main.current.kind == "evenements"):
		await act()
		if await check("il s'ouvre", await wait(func(): return main.panel is VillePanel, 5.0)):
			await press_node(main.panel._tab_row.get_child(1))
			await check("tous les jeux y sont, le cache-cache aussi", (main.panel as VillePanel)._all.has("cherche") and (main.panel as VillePanel)._all.size() >= 30)
			(main.panel as VillePanel).choose("cherche")
			await pause(0.7)
			await shot("ville_panneau_des_jeux")
			await press_text("Voir sur la carte")
			await check("la carte montre le kiosque", await wait(func(): return main.panel is CartePanel, 6.0) and (main.panel as CartePanel).mark.size() == 3 and (main.panel as CartePanel).mark[1] == Recre.KIOSQUE and (main.panel as CartePanel).places.any(func(p: Array) -> bool: return p[1] == Recre.KIOSQUE))
			await pause(0.7)
			await shot("ville_carte_kiosque")
			await shut()
	var who: Voisin = main.folk.all.values().filter(func(v: Villager) -> bool: return v is Voisin and v.visible and not (v as Voisin).away and v.duty.is_empty() and not Citadins.keeper(v.id) and not (v as Voisin).rolling() and not main.chats.busy(v))[0]
	main.player.teleport(Vector2(main.walk.nearest_free(who.pos2() + Vector2(3.2, 0.6))))
	await check("un habitant parle des jeux quand on passe", await wait(func(): return main.chats._tell_games(), 12.0) and main.folk.all.values().any(func(v: Villager) -> bool: return v is Voisin and Causettes.ANNONCES.values().any(func(l: Array) -> bool: return (v as Voisin).words in l)))
	await pause(0.5)
	await shot("ville_habitant_annonce")
	var i := _any_kind("recre")
	if not await check("le kiosque est au bord de la place", i != null):
		return
	main.player.teleport(Vector2(main.walk.nearest_free(Recre.door())), Vector2(-0.3, -1))
	await pause(0.4)
	await check("on peut s'approcher du comptoir", main.current != null and main.current.kind == "recre")
	await check("son enseigne dit « Cache-cache »", main.recess._node.has_node("Enseigne"))
	await shot("recre_kiosque")
	# --- je cherche
	var c := await _kiosk("cherche") as CacheCache
	if await check("le cache-cache commence, les yeux fermes", c != null and c.seeking and c.count > 0.0):
		await check("douze cachettes dans le parc, toutes accessibles", c.spots.size() == 12 and c.spots.all(func(s: Dictionary) -> bool: return CacheCache.PARC.has_point(s.p) and main.walk.find_path(main.player.pos2(), s.p + Vector2(0, 1.2)).size() > 0))
		await check("cinq habitants jouent, et aucun marchand", c.hiders().size() == 5 and c.hiders().all(func(o: Copain) -> bool: return not Citadins.keeper(o.who)))
		await pause(1.2)
		await shot("recre_yeux_fermes")
		await check("on rouvre les yeux", await wait(func(): return c.count <= 0.0 and not main.player.locked, 12.0))
		await pause(0.8)
		await check("tout le monde est cache", c.hiders().all(func(o: Copain) -> bool: return not o.visible))
		await shot("recre_cherche")
		# une cachette vide, puis toutes les bonnes
		var used := c.hiders().map(func(o: Copain) -> int: return int(o.job.n))
		var empty: int = range(c.spots.size()).filter(func(n: int) -> bool: return n not in used)[0]
		await _look_in(c, empty)
		await check("une cachette vide ne donne rien", c.found == 0 and c._checked == 1)
		await wait(func(): return c._busy <= 0.0, 2.0)
		for o: Copain in c.hiders():
			await _look_in(c, o.job.n)
			await wait(func(): return c._busy <= 0.0 and o.job.trouve, 3.0)
			if c.found == 1:
				await shot("recre_trouve")
		await check("les cinq sont trouves", c.found == 5)
		await check("la partie est gagnee", await wait(func(): return main.panel is ConcertPanel, 10.0) and Recre.stars("cherche", 0) == 3)
		await pause(1.6)
		await shot("recre_resultat")
		await _recess_end()
		await check("on revient au kiosque, le parc est range", await wait(playing, 10.0) and main.player.pos2().distance_to(Recre.door()) < 1.8 and main.inter.only.is_empty() and not main.inter.all().any(func(x: Interactable) -> bool: return x.kind == "cachette"))
		await check("on peut marcher ou etaient les cachettes", main.recess.game == null and main.player.sway == 1.0)
	# --- je me cache
	c = await _kiosk("cache") as CacheCache
	if c == null:
		log_line("DBG mode %d, fenetre %s, occupe %s, dialogue %s, action %s, vise %s, joueur %s, verrou %s" % [main.mode, main.panel, main._busy, main.box.is_open(), main.current.kind if main.current else "rien", main._offered, main.player.pos2(), main.player.locked])
	if await check("un habitant compte, on peut bouger", c != null and not c.seeking and c.seeker != null and not main.player.locked):
		await check("le chercheur n'est pas un marchand", not Citadins.keeper(c.seeker.who))
		var free: Array = range(c.spots.size()).filter(func(n: int) -> bool: return not c.hiders().any(func(o: Copain) -> bool: return int(o.job.n) == n))
		free.sort_custom(func(a: int, b: int) -> bool: return c.spots[a].p.distance_to(c.seeker.at) > c.spots[b].p.distance_to(c.seeker.at))
		await _look_in(c, free[0])
		await check("on entre dans la cachette", await wait(func(): return c.hidden_in == free[0], 3.0) and not main.player.avatar.visible and main.player.locked)
		await pause(0.5)
		await shot("recre_cache")
		await act()
		await check("on en ressort", await wait(func(): return c.hidden_in < 0, 3.0) and main.player.avatar.visible and not main.player.locked)
		await wait(func(): return c._busy <= 0.0, 2.0)
		await act()
		await check("on y retourne", await wait(func(): return c.hidden_in == free[0], 3.0))
		await check("il a fini de compter", await wait(func(): return c.count <= 0.0, 18.0))
		await pause(2.0)
		await shot("recre_chercheur")
		await check("il se met a chercher", await wait(func(): return c._state in ["va", "regarde"] and c.seeker.at.distance_to(CacheCache.CAMP) > 1.0, 6.0))
		# une étoile d'or à découvert
		await wait(func(): return c._golds.size() > 0, 9.0)
		c.spots[free[0]].vu = c.t + 400.0        # le temps de l'essai, il croit avoir déjà regardé ici
		if c._golds.size() > 0:
			await act()
			await wait(func(): return c.hidden_in < 0, 3.0)
			main.player.teleport(c._golds[0].p + Vector2(0.3, 0.2))
			await check("on ramasse une etoile d'or", await wait(func(): return c.stars == 1, 3.0))
		# il nous voit : il faut courir
		var seen := false
		for q in 14:                     # il tourne la tête en marchant : on reste sous son nez
			main.player.teleport(Vector2(main.walk.nearest_free(c.seeker.at + c.seeker.face * 2.6)))
			seen = await wait(func(): return c._state == "court" or c.caught, 0.7)
			if seen:
				break
		await check("a decouvert devant lui, il nous voit", seen)
		await shot("recre_vu")
		await check("et il nous attrape", await wait(func(): return c.caught, 12.0))
		await check("le resultat s'affiche", await wait(func(): return main.panel is ConcertPanel, 12.0))
		await _recess_end(true)
		c = null
		await wait(func(): return main.recess.step == "jeu" and main.recess.game is CacheCache, 14.0)
		var d := main.recess.game as CacheCache
		if await check("« Encore » relance une partie", d != null and not d.caught):
			d.limit = 9.0
			free = range(d.spots.size()).filter(func(n: int) -> bool: return not d.hiders().any(func(o: Copain) -> bool: return int(o.job.n) == n))
			free.sort_custom(func(a: int, b: int) -> bool: return d.spots[a].p.distance_to(d.seeker.at) > d.spots[b].p.distance_to(d.seeker.at))
			for n: int in free:
				d.spots[n].vu = 0.0
			await _look_in(d, free[0])
			await check("bien cache jusqu'au bout : gagne", await wait(func(): return main.panel is ConcertPanel, 40.0) and Recre.stars("cache", 0) >= 2)
			await _recess_end()
	# --- la bataille des couleurs
	var k := await _kiosk("couleurs") as Couleurs
	if await check("la bataille des couleurs commence, quatre contre quatre", k != null and k.pals.size() == 7 and k.pals.filter(func(o: Copain) -> bool: return o.team == 0).size() == 3):
		k.limit = 26.0
		while k.running and k.t < 7.0:
			if main.player.path.is_empty():
				main.player.go_to(k.random_spot())
			await get_tree().process_frame
		await check("la place se peint (%.0f %% et %.0f %%)" % [k.part(0) * 100.0, k.part(1) * 100.0], k.part(0) > 0.06 and k.part(1) > 0.06)
		await shot("recre_couleurs")
		main.player.stop_path()
		main.player.teleport(k.random_spot(1.0))
		await pause(0.3)
		for n in 4:                        # on peut tomber sur le bord : on resaute, comme tout le monde
			main._on_jump()
			if await wait(func(): return float(k._rest.get(str(main.recess.me()), 0.0)) > 0.0, 1.5):
				break
		await check("sauter eclabousse", float(k._rest.get(str(main.recess.me()), 0.0)) > 0.0)
		await check("un seau apparait", await wait(func(): return k._bucket_at != Vector2.INF, 14.0))
		if k._bucket_at != Vector2.INF:
			await shot("recre_seau")
			main.player.teleport(k._bucket_at)      # le temps de la photo, un habitant a pu le renverser avant nous
			await check("on le renverse", await wait(func(): return k._bucket_at == Vector2.INF, 3.0))
		while k.running:
			if main.player.path.is_empty():
				main.player.go_to(k.random_spot())
			await get_tree().process_frame
		await pause(1.9)
		await shot("recre_couleurs_fin")
		await check("les scores sont justes (%d + %d sur %d)" % [k.counts[0], k.counts[1], k.free_cells], k.counts[0] == Array(k.cells).count(1) and k.counts[1] == Array(k.cells).count(2) and k.counts[0] + k.counts[1] <= k.free_cells)
		await check("le resultat de la bataille", await wait(func(): return main.panel is ConcertPanel, 8.0))
		await pause(1.2)
		await shot("recre_couleurs_resultat")
		await _recess_end()
	# --- les fanions
	var f := await _kiosk("fanions") as Fanions
	if await check("les fanions, trois contre trois", f != null and f.pals.size() == 5 and f.flags.size() == 2):
		await pause(1.0)
		await shot("recre_fanions")
		f._safe[str(main.recess.me())] = 60.0      # l'essai montre la règle, pas l'adresse du joueur
		main.player.teleport(f.flags[1].home + Vector2(-0.6, 0.3))
		await check("on prend leur fanion", await wait(func(): return f.flags[1].by == str(main.recess.me()), 3.0))
		await pause(0.6)
		await shot("recre_fanion_pris")
		main.player.teleport(Vector2(main.walk.nearest_free(JeuEquipe.CAMPS[0] + Vector2(0.8, 0.4))))
		await check("rapporte au camp, il donne un point", await wait(func(): return f.points[0] >= 1, 3.0) and f.carried == 1 and f.flags[1].by == "")
		# leur cercle est un abri tant que l'on n'a pas pris le fanion
		f._safe[str(main.recess.me())] = 0.0
		var foe: Copain = f.pals.filter(func(o: Copain) -> bool: return o.team == 1)[0]
		var nook: Vector2 = JeuEquipe.CAMPS[1] + Vector2(-1.25, 0.5)
		main.player.teleport(nook)
		for q in 12:
			foe.at = nook + Vector2(-0.75, 0.1)
			await pause(0.08)
		await check("dans leur cercle, on est a l'abri", main.player.pos2().distance_to(nook) < 0.4 and f.flags[1].by == "")
		await shot("recre_abri")
		# se faire toucher chez eux
		await wait(func(): return Fanions.ground(foe.at) == 1 and foe.frozen <= 0.0 and not Fanions.sheltered(foe.at, 1), 10.0)
		main.player.teleport(foe.at + (foe.at - (JeuEquipe.CAMPS[1] as Vector2)).normalized() * 0.35)
		await check("touche chez eux : on repart du camp", await wait(func(): return main.player.pos2().distance_to(f.my_start()[0]) < 1.2, 3.0))
		await check("et l'on peut vite rejouer", await wait(func(): return not main.player.locked, 3.0))
		f.limit = f.t + 12.0
		await check("la partie se termine", await wait(func(): return main.panel is ConcertPanel, 30.0))
		await pause(1.2)
		await shot("recre_fanions_resultat")
		await _recess_end()
	await check("tout est remis en place", await wait(playing, 10.0) and main.recess.step == "" and main.inter.only.is_empty() and main.player.avatar.visible and not main.player.locked)
	await check("les habitants sont revenus sur la place", main.folk.all.values().filter(func(v: Villager) -> bool: return v.visible).size() > 0)
	# le chapitre avance avec les victoires ; et l'on peut s'arrêter en pleine partie
	await check("le chapitre avance", Guide.store().has("jeu_cherche") and Guide.store().has("jeu_cache"))
	var z := await _kiosk("fanions")
	if z:
		await pause(0.6)
		await press_node(z._close)
		await check("la croix demande avant d'arreter", await wait(func(): return main.panel is Question, 4.0))
		await press_node(button(func(x: Bouton) -> bool: return x.text == "Arrêter"))
		await check("on se retrouve au kiosque", await wait(func(): return playing() and main.recess.step == "", 10.0) and main.recess.game == null)
	await pause(0.4)


func e_soleil() -> void:
	## « 1, 2, 3, soleil » : on court quand il dort, on se fige quand il regarde, on se fait voir une fois, et l'on finit les trois manches.
	await _to_town(16.0)
	for r in 3:
		var l: Array = UnDeuxTrois.cycles(4711, 1, r)
		await check("le soleil compte pareil sur tous les telephones (%s)" % Recre.DUR[r], l.size() > 8 and str(l) == str(UnDeuxTrois.cycles(4711, 1, r)) and str(l) != str(UnDeuxTrois.cycles(4712, 1, r)) and l.all(func(c: Dictionary) -> bool: return float(c.n[0]) < float(c.n[1]) and float(c.n[2]) < float(c.s) and float(c.b) - float(c.s) > UnDeuxTrois.TOURNE + float(UnDeuxTrois.RANGS[r].grace) + 0.85))
	var g := await _kiosk("soleil") as UnDeuxTrois
	if not await check("le grand soleil est au bout de l'avenue, et sept habitants courent avec moi", g != null and g.pals.size() == 7 and g.keys().size() == 8):
		return
	await check("tout le monde est derriere la ligne", g.pals.all(func(c: Copain) -> bool: return c.at.y > UnDeuxTrois.LIGNE) and main.player.pos2().y > UnDeuxTrois.LIGNE)
	await check("rien sur la piste ne barre la route", range(-2, 3).all(func(k: int) -> bool: return range(21, 41).all(func(z: int) -> bool: return not main.walk.blocked(Vector2(k * 1.15, z), 0.24))))
	await wait(func(): return g.t > g.t0 + 0.3, 6.0)
	await shot("soleil_dort")
	# on court pendant qu'il compte, et l'on continue quand il regarde : il nous voit
	main.hud.stick = Vector2(0, -0.95)
	await wait(func(): return main.player.pos2().y < UnDeuxTrois.LIGNE - 3.0, 12.0)
	var far := main.player.pos2().y
	await check("celui qui bouge encore est vu", await wait(func(): return g.seen == 1, 12.0))
	await shot("soleil_vu")
	main.hud.stick = Vector2.ZERO
	await check("il recule, et reste fige un instant", main.player.pos2().y > far - 6.0 and main.player.locked)
	await check("puis il repart", await wait(func(): return not main.player.locked, 3.0))
	# une image qui dure, juste quand il se retourne : on courait encore, et l'on n'a rien pu voir
	main.hud.stick = Vector2(0, -0.95)
	var edge := func() -> float: return float(g.cycle[g._i].s) - (g.t - g.t0)
	if await wait(func(): return not g._looks and edge.call() > 0.0 and edge.call() < 0.2 and main.player.speed > 1.0, 20.0):
		var late := g._i
		g.t += edge.call() + UnDeuxTrois.TOURNE + float(UnDeuxTrois.RANGS[g.rank].grace) + 0.1
		await get_tree().process_frame
		main.hud.stick = Vector2.ZERO
		await wait(func(): return g._i != late or not g._looks, 4.0)
		await check("un telephone qui se fige une seconde n'est pas puni", g.seen == 1)
	var photo := true
	var said := -1
	var eyes := g.seen
	while g.running:
		if g.round_ != said:
			said = g.round_
			log_line("soleil, manche %d" % (said + 1))
		if g.seen > eyes:
			eyes = g.seen
			log_line("vu pour la %de fois : manche %d, %.2f s apres le demi-tour, %.1f m/s, %d i/s" % [eyes, g.round_ + 1, g.t - g.t0 - float(g.cycle[g._i].s), main.player.speed, Engine.get_frames_per_second()])
		var ok: bool = g.t > g.t0 and not g._looks and g._i < g.cycle.size() and g.t - g.t0 < float(g.cycle[g._i].s) - 0.05 and not g.arrived
		main.hud.stick = Vector2(clampf(-main.player.pos2().x * 0.3, -0.4, 0.4), -0.95) if ok else Vector2.ZERO
		if photo and g._looks and g.t - g.t0 > float(g.cycle[g._i].s) + 0.5:
			photo = false
			await shot("soleil_regarde")
		await get_tree().process_frame
	main.hud.stick = Vector2.ZERO
	await check("qui s'arrete a temps n'est plus jamais vu", g.seen == 1)
	await check("trois manches, et des points (%s)" % str(g.points), g.round_ == UnDeuxTrois.MANCHES - 1 and int(g.points[g.my_key()]) >= 6)
	await check("le resultat s'affiche", await wait(func(): return main.panel is ConcertPanel, 8.0) and int(Jeu.state.stats.get("recre_soleil", 0)) == 1)
	await pause(1.6)
	await shot("soleil_resultat")
	await _recess_end()
	await check("le soleil est range, l'avenue est libre", await wait(playing, 10.0) and main.recess.game == null and main.world.get_node_or_null("GrandSoleil") == null and main.player.sway == 1.0 and not main.cam.pilot.is_valid())


func e_quiz() -> void:
	## Le grand quiz : on lit, on court sur la bonne dalle ; une erreur coûte un cœur ; on va jusqu'au bout.
	await _to_town(19.2)
	await check("cent quarante questions au moins, quatre reponses differentes a chacune", Db.quiz.size() >= 140 and Db.quiz.all(func(q: Dictionary) -> bool: return q.r.size() == 4 and q.r.all(func(a: String) -> bool: return q.r.count(a) == 1)))
	for r in 3:
		var l := GrandQuiz.draw_questions(r, [])
		await check("douze questions differentes (%s)" % Recre.DUR[r], l.size() == GrandQuiz.TOURS and l.all(func(k: int) -> bool: return l.count(k) == 1))
	var g := await _kiosk("quiz") as GrandQuiz
	if not await check("le quiz commence, quatre dalles sur l'esplanade", g != null and g._pads.size() == 4 and g.pals.size() == 7):
		return
	await check("on peut aller a pied sur chaque dalle", GrandQuiz.DALLES.all(func(p: Vector2) -> bool: return main.walk.find_path(main.player.pos2(), p).size() > 0 and not main.walk.blocked(p, 0.3)))
	await wait(func(): return g.k_ == 0, 4.0)
	await pause(1.0)
	await shot("quiz_question")
	# la première : juste. La deuxième : fausse. La troisième : nulle part.
	main.player.teleport(GrandQuiz.DALLES[g.good()] + Vector2(0.4, 0.5))
	await check("bonne reponse : je garde mes coeurs", await wait(func(): return g._judged == 0, 20.0) and g.right == 1 and int(g.hearts[g.my_key()]) == 3 and int(g.points[g.my_key()]) == 1)
	await pause(0.5)
	await shot("quiz_bonne")
	await wait(func(): return g.k_ == 1, 8.0)
	main.player.teleport(GrandQuiz.DALLES[(g.good() + 1) % 4])
	await check("mauvaise reponse : un coeur de moins", await wait(func(): return g._judged == 1, 20.0) and g.right == 1 and int(g.hearts[g.my_key()]) == 2)
	await shot("quiz_ratee")
	await wait(func(): return g.k_ == 2, 8.0)
	main.player.teleport(Vector2(main.walk.nearest_free(GrandQuiz.MILIEU)))
	await check("hors des dalles : un coeur de moins aussi", await wait(func(): return g._judged == 2, 20.0) and int(g.hearts[g.my_key()]) == 1)
	var said := -1
	while g.running:
		if g.k_ != said:
			said = g.k_
			log_line("quiz, question %d, %d encore debout" % [said + 1, g.keys().filter(func(k: String) -> bool: return g.alive(k)).size()])
		if g.k_ >= 3 and not g._shut and main.player.pos2().distance_to(GrandQuiz.DALLES[g.good()]) > 1.0:
			main.player.teleport(GrandQuiz.DALLES[g.good()] + Vector2(0.3, -0.4))
		await get_tree().process_frame
	await check("je suis encore debout, avec %d bonnes reponses" % g.right, g.alive(g.my_key()) and g.right >= 4 and g.rank_of(g.my_key()) <= 3)
	await check("ceux qui n'ont plus de coeur sont sortis du jeu", g.keys().filter(func(k: String) -> bool: return not g.alive(k)).all(func(k: String) -> bool: return g.out_at.has(k) and k in g.gone))
	await check("le resultat du quiz s'affiche", await wait(func(): return main.panel is ConcertPanel, 8.0) and int(Jeu.state.stats.get("recre_quiz", 0)) == 1)
	await pause(1.6)
	await shot("quiz_resultat")
	await _recess_end()
	await check("les dalles sont rangees", await wait(playing, 10.0) and main.recess.game == null and not main.cam.pilot.is_valid())


func e_bouchons() -> void:
	## Le concours de pêche : on lance, on remonte, la balance mesure ; à la cloche, le plus gros gagne.
	await _to_town(10.0)
	Jeu.state.outils.erase("canne")
	var g := await _kiosk("peche") as ConcoursPeche
	if not await check("le concours commence, des habitants a cote de moi", g != null and g.pals.size() >= 5):
		return
	var all := range(12).map(func(k: int) -> Vector2: return g._spot(k))
	await check("douze places au bord du quai, et de l'eau devant chacune", all.all(func(p: Vector2) -> bool: return not main.walk.blocked(p, 0.24) and main.fishing.water.shore(p, Vector2(0, 1), Peche.AU_BORD) != Vector2.INF))
	await check("sans canne a moi, on m'en prete une", not Jeu.has_tool("canne") and await wait(func(): return main.current != null and main.current.kind == "eau_peche", 5.0))
	await pause(0.6)
	await shot("concours_peche")
	var had := int(Jeu.state.stats.get("poissons", 0))
	var snapped_ := false
	for n in 2:
		main.fishing.lucky = ["p_sardine", "p_bar"][n]
		await wait(func(): return main.current != null and main.current.kind == "eau_peche" and main.mode == Main.Mode.JEU, 8.0)
		await act()
		if await wait(func(): return main.fishing.step == Peche.Etape.TOUCHE, 25.0):
			main.fishing.press(true)
			while main.fishing.step == Peche.Etape.REMONTE:
				main.fishing.held = main.fishing.tension < 0.75
				if n == 1 and main.fishing.progress > 0.5 and not snapped_:
					snapped_ = true
					await shot("concours_remonte")
				await get_tree().process_frame
		await wait(func(): return g.catches == n + 1, 20.0)
		if n == 0:
			await check("la prise montree, je suis de nouveau face a l'eau : on relance aussitot", await wait(func(): return main.current != null and main.current.kind == "eau_peche" and main.mode == Main.Mode.JEU, 3.0))
	main.fishing.lucky = ""
	await check("mes deux prises sont pesees, la plus grosse compte (%s)" % str(g.best.get(g.my_key())), g.catches == 2 and int(Jeu.state.stats.poissons) == had + 2 and g.best[g.my_key()][0] == "p_bar" and int(g.points[g.my_key()]) == roundi(float(g.best[g.my_key()][1]) * 10.0))
	await check("elles sont dans mon sac", Jeu.count("p_bar") >= 1 and Jeu.count("p_sardine") >= 1)
	await wait(playing, 8.0)
	await check("les habitants attrapent quelque chose aussi", await wait(func(): return g.pals.any(func(c: Copain) -> bool: return int(g.points["b%d" % int(c.job.k)]) > 0), 70.0))
	await shot("concours_tableau")
	g.t = ConcoursPeche.DUREE - 2.0
	await check("la cloche sonne : on range les cannes", await wait(func(): return g.stop, 8.0))
	await check("le resultat du concours s'affiche", await wait(func(): return main.panel is ConcertPanel, 24.0) and int(Jeu.state.stats.get("recre_peche", 0)) == 1)
	await pause(1.6)
	await shot("concours_resultat")
	await _recess_end()
	await check("tout est rendu : plus de canne pretee", await wait(playing, 10.0) and not main.fishing.lent and main.inter.only.is_empty())


func e_parade() -> void:
	## La parade : on décore son char à l'atelier, on fait le tour de la ville, et l'on répond au public.
	await _to_town(18.0)
	var l := Defile.line()
	var bad := []
	var x := 2.0
	while x < l.get_baked_length() - 2.0:
		var q := l.sample_baked(x)
		if main.walk.touches(q, 0.72):
			bad.append([snappedf(q.x, 0.1), snappedf(q.y, 0.1)])
		x += 0.5
	await check("les chars ont la place de passer partout (%d m de tour) %s" % [int(l.get_baked_length()), str(bad.slice(0, 8))], bad.is_empty())
	await check("le public est au bord, jamais sur la route", Defile.PUBLIC.all(func(p: Vector2) -> bool: return p.distance_to(l.get_closest_point(p)) > 1.5 and p.distance_to(l.get_closest_point(p)) < 5.0))
	var st := Defile.stops()
	await check("les groupes se suivent le long du chemin", range(1, st.size()).all(func(k: int) -> bool: return float(st[k]) > float(st[k - 1]) + Parade.AVANT + Parade.APRES))
	await check("un char abime redevient un char", Char.clean(["a", 99, -4, null]) == [0, 7, 0, 0, 0, 0, 0] and Char.clean("x").size() == 7)
	# l'atelier
	await wait(playing, 8.0)
	main.recess.open()
	await wait(func(): return main.panel is RecrePanel, 5.0)
	var p := main.panel as RecrePanel
	await pause(0.4)
	var tile: Tuile = p._games.get_children().filter(func(t: Tuile) -> bool: return t.get_meta("id") == "parade")[0]
	p._sc.ensure_control_visible(tile)
	await pause(0.3)
	await press_node(tile)
	await shot("parade_choix")
	await press_node(p._float)
	var c: CharPanel = null
	await wait(func(): return main.layer.get_children().any(func(n: Node) -> bool: return n is CharPanel), 4.0)
	for n in main.layer.get_children():
		if n is CharPanel:
			c = n
	if await check("l'atelier du char s'ouvre", c != null):
		await pause(0.6)
		for k in [0, 1, 3, 4]:
			for again in [1, 2, 1, 1, 3][k]:
				await press_node(c._rows[k].get_node("Apres"))
		await pause(0.8)
		await shot("parade_atelier")
		for f in 4:
			c.deco[0] = f
			c.deco[3] = [1, 3, 4, 5][f]
			c._show()
			await pause(0.5)
			await shot("parade_char_%d" % f)
		c.deco = [1, 5, 2, 1, 2, 2, 1]
		c._show()
		await press_node(c._ok)
		await check("mon char est garde", await wait(func(): return Char.mine() == [1, 5, 2, 1, 2, 2, 1], 3.0))
	await pause(0.5)
	await press_node(p._go)
	if not await check("la parade demarre : cinq chars", await wait(func(): return main.recess.step == "jeu", 14.0) and main.recess.game is Parade and (main.recess.game as Parade).show_.floats.size() == 5):
		return
	var g := main.recess.game as Parade
	await pause(1.5)
	await shot("parade_quai")
	var seen := {}
	while g.running:
		var a := g.asking(g._mine)
		if not a.is_empty() and not g.answered.has("%d:%d" % [a[0], a[1]]) and g._wait <= 0.0:
			if not seen.has(a[0]):
				seen[a[0]] = true
				if int(a[0]) in [0, 2, 3, 6]:
					await shot("parade_public_%d" % int(a[0]))
			g._do(int(g.asks[a[0]][a[1]]))
		await get_tree().process_frame
	await check("le public a eu tout ce qu'il voulait (%d sur %d)" % [g.good, Defile.PUBLIC.size()], g.good == Defile.PUBLIC.size() and int(g.points[g.my_key()]) >= Parade.COEURS * g.good)
	await check("je suis revenu au quai sur mon char", main.player.pos2().distance_to(l.sample_baked(l.get_baked_length())) < 2.5)
	await check("le resultat de la parade", await wait(func(): return main.panel is ConcertPanel, 10.0) and int(Jeu.state.stats.get("recre_parade", 0)) == 1)
	await pause(1.6)
	await shot("parade_resultat")
	await _recess_end()
	await check("la ville redevient comme avant", await wait(playing, 12.0) and main.world.get_node_or_null("Defile") == null and main.player.avatar.visible and not main.player.locked)
	# le samedi, les habitants défilent tout seuls
	var sat := posmod(6 - Clock.weekday(), 7)
	Clock.shift += sat * 86400.0
	Clock.hour = 18.0 + 12.0 / 3600.0
	main.recess._look = 0.0
	if Recre.rush("parade"):
		# sur le trottoir, près d'un groupe de spectateurs, face à la rue
		var at: Vector2 = Defile.PUBLIC[1]
		var road := l.get_closest_point(at)
		var out := (at - road).normalized()
		main.player.teleport(main.walk.nearest_free(at + out * 0.2 + out.orthogonal() * 1.6), -out)
		main.cam.yaw = atan2(out.x, out.y) + 0.5
		await check("le samedi a 18 h, leurs chars passent dans la rue", await wait(func(): return is_instance_valid(main.recess._seen), 6.0) and main.recess._seen.floats.size() == 5)
		await pause(2.5)
		await shot("parade_samedi")
		# planté au milieu de la route, devant le premier char : il nous écarte, il ne nous traverse pas
		var w: Defile = main.recess._seen
		var lead: Char = w.floats[0]
		main.player.teleport(Vector2(lead.to_global(Vector3(0.1, 0, 4.2)).x, lead.to_global(Vector3(0.1, 0, 4.2)).z), Vector2(0, 1))
		var deep := 9.0
		var until_ := main.recess._seen_t + 5.0
		while is_instance_valid(w) and main.recess._seen_t < until_:
			for f: Char in w.floats:
				var q := f.to_local(main.player.global_position)
				if absf(q.z) < 1.4:
					deep = minf(deep, absf(q.x))
			await get_tree().process_frame
		await check("un char ne traverse jamais quelqu'un reste sur la route (%.2f m)" % deep, deep > 0.72)
	Clock.shift -= sat * 86400.0


func _hedge_walk(g: Labyrinthe, to: Vector2i, last := Vector2.INF) -> void:
	## Marche dans les haies, d'une allée à l'autre, avec le manche.
	var l := g.maze.route(g.lab.cell(main.player.pos2()), to, g._shut())
	var pts: Array = l.map(func(c: Vector2i) -> Vector2: return g.lab.at(c))
	if last != Vector2.INF:
		pts.append(last)
	for q: Vector2 in pts:
		var t0 := g.t
		while g.running and main.player.pos2().distance_to(q) > 0.30 and g.t - t0 < 6.0:
			g.pad.stick = (q - main.player.pos2()).normalized()
			await get_tree().process_frame
	g.pad.stick = Vector2.ZERO


func e_labyrinthe() -> void:
	## Le labyrinthe du jour : l'arche, Romarin, les portes à deux avec un habitant, une clé, et la cloche au bout.
	await _to_town(15.0)
	main.player.teleport(Vector2(main.walk.nearest_free(Defis.ARCHE + Vector2(0, 1.3))), Vector2(0, -1))
	main.cam.snap()
	await pause(0.5)
	await steady()
	await shot("labyrinthe_arche")
	if not await check("l'arche du labyrinthe est dans les jardins", main.current != null and main.current.kind == "arche_labyrinthe"):
		return
	await act()
	if not await check("derriere, un jardin et son jardinier", await wait(func(): return main.inside and main.room is LieuLabyrinthe and playing(), 14.0) and (main.room as LieuLabyrinthe).hosts.has("romarin")):
		return
	await pause(0.6)
	await shot("labyrinthe_jardin")
	var lab := main.room as LieuLabyrinthe
	await check("hors d'une partie, l'entree est fermee", lab.walk.blocked(Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z + LieuLabyrinthe.SUD + 0.9), 0.22))
	main.defis.choose("labyrinthe")
	await wait(func(): return main.panel is DefiPanel, 4.0)
	await pause(0.5)
	await shot("labyrinthe_choix")
	var p := main.panel as DefiPanel
	await press_node(p._tiles[1])
	await press_node(p._go)
	if not await check("la partie commence, un habitant avec moi", await wait(func(): return main.defis.step == "jeu", 14.0) and main.defis.game is Labyrinthe and is_instance_valid((main.defis.game as Labyrinthe).helper)):
		return
	var g := main.defis.game as Labyrinthe
	await check("le plan est celui du jour, et le chemin passe par les deux portes", g.maze.gates.size() == 2 and g.maze.route(g.maze.start, g.maze.goal, [0]).is_empty() and g.maze.route(g.maze.start, g.maze.goal, [1]).is_empty())
	await pause(0.5)
	await shot("labyrinthe_entree")
	await _hedge_walk(g, g.maze.start)
	# un indice : des flèches vers la première dalle
	g._hint()
	await check("un indice montre le chemin", g.hints == Labyrinthe.INDICES - 1 and g._marks_.size() > 0)
	await pause(0.4)
	await shot("labyrinthe_indice")
	# les haies arrêtent vraiment
	var wall: Vector2i = Dedale.COTES.filter(func(d: Vector2i) -> bool: return g.maze.inside(g.maze.start + d) and not g.maze.linked(g.maze.start, g.maze.start + d))[0] if Dedale.COTES.any(func(d: Vector2i) -> bool: return g.maze.inside(g.maze.start + d) and not g.maze.linked(g.maze.start, g.maze.start + d)) else Vector2i(0, 0)
	if wall != Vector2i(0, 0):
		for k in 30:
			g.pad.stick = Vector2(wall.x, -wall.y)
			await get_tree().process_frame
		g.pad.stick = Vector2.ZERO
		await check("on ne traverse pas une haie", g.lab.cell(main.player.pos2()) == g.maze.start)
	var two: int = range(2).filter(func(k: int) -> bool: return g.maze.gates[k].genre == "deux")[0]
	await _hedge_walk(g, g.maze.gates[two].dalles[0], g.lab.at(g.maze.gates[two].dalles[0]))
	await check("je suis sur ma dalle : elle s'enfonce, la porte attend l'autre", await wait(func(): return bool(g.lab.doors[two].dalles[0].on), 3.0) and not g.lab.doors[two].open)
	await shot("labyrinthe_dalle")
	await check("l'habitant court sur l'autre dalle, et la porte s'ouvre", await wait(func(): return g.lab.doors[two].open, 40.0))
	await pause(0.5)
	var key: int = 1 - two
	await _hedge_walk(g, g.maze.gates[key].cle)
	await check("je trouve la cle", await wait(func(): return key in g.found, 3.0))
	await shot("labyrinthe_cle")
	await _hedge_walk(g, g.maze.gates[key].a)
	await check("et sa porte s'ouvre", await wait(func(): return g.lab.doors[key].open, 4.0))
	await pause(0.4)
	await shot("labyrinthe_porte")
	# une étoile d'or en passant
	if not g.maze.stars.is_empty():
		await _hedge_walk(g, g.maze.stars[0])
		await check("une etoile d'or ramassee", await wait(func(): return g.got.size() >= 1, 3.0))
	var coins := int(Jeu.state.songes)
	await _hedge_walk(g, g.maze.goal)
	await check("la cloche sonne : c'est gagne", await wait(func(): return main.panel is ConcertPanel, 16.0) and int(Jeu.state.stats.get("labyrinthes", 0)) == 1 and int(Jeu.state.songes) >= coins + Labyrinthe.PREMIER[1])
	await pause(1.6)
	await shot("labyrinthe_resultat")
	await _recess_end()
	await check("retour sur la terrasse", await wait(playing, 12.0) and main.room is LieuLabyrinthe and main.defis.step == "" and not main.drive.is_valid())
	await check("le meme jour, le meme plan", str(Dedale.of_day("2027-04-05", 2).walls()) == str(Dedale.of_day("2027-04-05", 2).walls()) and str(Dedale.of_day("2027-04-05", 2).walls()) != str(Dedale.of_day("2027-04-06", 2).walls()))
	Clock.hour = 22.5
	lab.apply(1.0, Color.WHITE)
	main.day.mood = lab.mood()
	main.day.apply(Clock.hour)
	await pause(0.5)
	await shot("labyrinthe_nuit")
	main._go_out()
	await check("on ressort devant l'arche", await wait(func(): return not main.inside and playing(), 12.0) and main.player.pos2().distance_to(Defis.ARCHE) < 4.0)


func _look_in(c: CacheCache, n: int) -> void:
	## Se met à côté d'une cachette et appuie sur le bouton.
	var at: Vector2 = c._beside(n, main.player.pos2())
	main.player.stop_path()
	main.player.teleport(at, ((c.spots[n].p as Vector2) - at).normalized())
	await wait(func(): return main.current != null and main.current.kind == "cachette" and int(main.current.data.n) == n, 3.0)
	await act()


func e_groupe() -> void:
	## Le groupe de musique : on choisit, on monte sur scène, on joue vraiment, on gagne ; puis on s'en va au milieu d'un morceau.
	await _to_town(15.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(16))
	var i := _any_kind("groupe")
	if not await check("la scene attend des musiciens", i != null):
		return
	await check("le bouton propose de monter", await stand(Vector2(1.2, -16.4), Vector2(-0.3, -1), ["groupe"]))
	await shot("groupe_scene")
	await act()
	if not await check("la fenetre du concert s'ouvre", await wait(func(): return main.panel is ScenePanel, 5.0)):
		return
	var p: ScenePanel = main.panel
	await pause(0.6)
	await press_node(p._parts.get_node("guitare"))
	await press_node(p._hards.get_node("Normal"))
	await pause(0.3)
	await shot("groupe_choix")
	var coins := int(Jeu.state.songes)
	await press_node(p._go)
	if not await check("on est sur scene", await wait(func(): return main.band.step == "jeu", 14.0)):
		return
	var b := main.band
	b.concert.alone = not OS.has_feature("essai")
	await check("quatre habitants completent le groupe", b._band.size() == 4 and b._band.values().all(func(x: Array) -> bool: return Musicien.of((x[0] as HabitantRig).base_loop, (x[0] as HabitantRig).tool_id) != ""))
	await check("la guitare est dans mes mains", main.player.avatar.tool_id == "guitare" and main.player.avatar.base_loop == "guitare")
	await wait(func(): return b.concert.t > -0.6, 8.0)
	await shot("groupe_depart")
	await _play_along(b, 9.0, "groupe_joue")
	await check("les notes touchees comptent (%d parfaites, %d bien, %d manquees)" % [b.concert.perfect, b.concert.good, b.concert.gone], b.concert.perfect + b.concert.good >= 5 and b.concert.gone <= (9 if OS.has_feature("essai") else 2))      # la photo arrête le téléphone virtuel un bon moment
	# une vraie touche, du bout du doigt
	var near := 0.17 if OS.has_feature("essai") else 0.05
	var hit := {"n": 0}
	b.concert.touched.connect(func(_l: int, _h: int) -> void: hit.n += 1)
	for k in 400:
		if hit.n > 0:
			break
		var due: Array = b.concert.notes.filter(func(n: Array) -> bool: return int(n[2]) == 0 and absf(float(n[0]) - b.concert.t) < near)
		if due.size() > 0:
			touch(b.ui.get_global_transform() * b.ui.spot(due[0][1], 0.0), true)
			await get_tree().process_frame
			touch(b.ui.get_global_transform() * b.ui.spot(due[0][1], 0.0), false)
		await get_tree().process_frame
	await check("le doigt sur la touche joue la note", hit.n >= 1)
	b.concert.skip_to(float(b.concert.song.long) - 9.0)
	await _play_along(b, 12.0)
	if not await check("le morceau se termine", await wait(func(): return main.panel is ConcertPanel, 14.0)):
		return
	await pause(1.8)
	await shot("groupe_resultat")
	await check("des etoiles et des piecettes (%d etoiles, +%d)" % [Groupe.total(), int(Jeu.state.songes) - coins], Groupe.total() >= 2 and int(Jeu.state.songes) > coins)
	await press_node(button(func(x: Bouton) -> bool: return x.text == "Rejouer"))
	await check("on rejoue sans quitter la scene", await wait(func(): return b.step == "jeu" and b.concert.running, 8.0))
	b.concert.alone = not OS.has_feature("essai")
	await pause(3.0)
	await press_node(b.ui._close)
	await check("quitter : le jeu demande", await wait(func(): return main.panel is Question, 4.0) and not b.concert.running)
	await press_node(button(func(x: Bouton) -> bool: return x.text == "Descendre"))
	await check("et l'on se retrouve devant la scene", await wait(func(): return playing() and b.step == "", 10.0) and main.player.pos2().distance_to(Groupe.FRONT) < 1.0 and main.player.avatar.tool_id == "")
	await check("les habitants sont revenus", main.folk.all.values().filter(func(v: Villager) -> bool: return v.visible).size() > 0 and b._band.is_empty())
	await pause(0.5)
	await shot("groupe_apres")


func e_metiers() -> void:
	## Trois petits métiers : on sert, on compose des bouquets, on livre à vélo. Un employé modèle joue avec les vraies touches.
	await _to_town(11.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(17))
	var j := main.jobs
	var coins := int(Jeu.state.songes)
	# la tournée du courrier
	var i := _any_kind("metier")
	await check("le chariot du courrier est en ville", i != null)
	await check("on peut faire la tournee", await stand(Metiers.CHARIOT + Vector2(0.4, 1.7), Vector2(-0.1, -1), ["metier"]))
	await shot("metier_chariot")
	await act()
	await check("trois rangs, un seul ouvert", await wait(func(): return main.panel is ChoixPanel, 5.0) and main.panel.find_children("*", "Tuile", true, false).filter(func(t: Tuile) -> bool: return t.on).size() == 1)
	await pause(0.5)
	await shot("metier_rangs")
	await press_node(main.panel.find_children("*", "Tuile", true, false)[0])
	if await check("le velo est prete", await wait(func(): return j.step == "tournee" and j.game is Tournee and (j.game as Tournee).running, 10.0) and main.player.ride.id == "velo"):
		var g := j.game as Tournee
		await check("quatre portes a livrer, assez de temps (%d s)" % int(g.limit), g.doors.size() == 4 and g.limit > 25.0 and g.limit < 200.0)
		await check("toutes sont accessibles", g.doors.all(func(d: Dictionary) -> bool: return main.walk.connected(main.player.pos2(), d.p)))
		await pause(0.8)
		await shot("metier_velo")
		var first := g.nearest()
		main.player.go_to(first.p)
		await check("en suivant la fleche, le colis est livre", await wait(func(): return first.fait, 40.0))
		await shot("metier_livre")
		while g.running and not g.nearest().is_empty():
			var d := g.nearest()
			main.player.teleport(d.p + Vector2(0.5, 0.4))
			await pause(0.35)
		await check("la paie arrive", await wait(func(): return main.panel is ConcertPanel, 6.0) and Metiers.stars("tournee", 0) >= 2)
		await pause(1.4)
		await shot("metier_paie")
		await press_node(button(func(x: Bouton) -> bool: return x.text == "Terminer"))
		await check("on rend le velo", await wait(playing, 8.0) and main.player.ride.id == "" and j.step == "")
	# les bouquets
	await _in_shop("verriere")
	i = main.room.inter.all().filter(func(x: Interactable) -> bool: return x.kind == "metier").front() if main.inside else null
	if await check("Eglantine propose de composer des bouquets", i != null):
		await _at_inside(i)
		await act()
		await wait(func(): return main.panel is ChoixPanel, 5.0)
		await press_node(main.panel.find_children("*", "Tuile", true, false)[0])
		if await check("les bouquets commencent", await wait(func(): return main.panel is BouquetsPanel and (main.panel as BouquetsPanel).running, 9.0)):
			var b := main.panel as BouquetsPanel
			await shot("metier_bouquets")
			var wrong: Array = b.kinds().filter(func(f: String) -> bool: return not b.want.has(f))
			if not wrong.is_empty():
				await press_node(b._buckets.get_node(wrong[0]))
				await check("une fleur en trop est refusee", b.faults == 1 and int(b.mine.get(wrong[0], 0)) == 0)
			while is_instance_valid(b) and b.running and b.done < b.total():
				for f: String in b.want.keys():
					if int(b.mine.get(f, 0)) < int(b.want[f]) and b._yes <= 0.0:
						if b.done < 2:
							await press_node(b._buckets.get_node(f))
						else:
							b.add(f)
						break
				await get_tree().process_frame
			await check("huit bouquets, et la paie", await wait(func(): return main.panel is ConcertPanel, 8.0) and Metiers.stars("bouquets", 0) == 3 and Metiers.open_rank("bouquets", 1))
			await press_node(button(func(x: Bouton) -> bool: return x.text == "Terminer"))
			await wait(playing, 8.0)
	# le service
	await leave_shop()
	await _in_shop("casserole")
	i = main.room.inter.all().filter(func(x: Interactable) -> bool: return x.kind == "metier").front() if main.inside else null
	if await check("Cumin prete un tablier", i != null):
		await _at_inside(i)
		await act()
		await wait(func(): return main.panel is ChoixPanel, 5.0)
		await press_node(main.panel.find_children("*", "Tuile", true, false)[0])
		if await check("le service commence", await wait(func(): return j.step == "service" and j.game is Service and (j.game as Service).running, 14.0)):
			var g := j.game as Service
			await check("douze places assises", g.seats().size() >= 10)
			await check("un client s'installe et commande", await wait(func(): return g.clients.any(func(c: Dictionary) -> bool: return c.pas == Service.Pas.ATTEND), 25.0))
			await wait(func(): return g.clients.size() >= 2, 14.0)
			await shot("metier_service")
			var u := j.ui as ServiceUI
			await check("la camera reste pres du personnage", not main.cam.pilot.is_valid() and main.cam.cam.global_position.distance_to(main.player.global_position) < main.cam.usual() + 2.5)
			await _serve_robot(g, u, "metier")
			await check("des clients servis (%d sur %d, %d perdus)" % [g.done, g.total(), g.gone], g.done >= g.total() - 2)
			await check("la paie du service", await wait(func(): return main.panel is ConcertPanel, 8.0) and Metiers.stars("service", 0) >= 2)
			await pause(1.2)
			await shot("metier_service_paie")
			await press_node(button(func(x: Bouton) -> bool: return x.text == "Terminer"))
			await check("et l'on reprend sa visite", await wait(playing, 8.0) and j.step == "" and main.inside)
	await check("des piecettes gagnees (+%d)" % (int(Jeu.state.songes) - coins), int(Jeu.state.songes) > coins + 100)
	await leave_shop()


func _serve_robot(g: Service, u: ServiceUI, name_: String) -> Dictionary:
	## Un serveur moyen : il marche avec le manche, cuisine avec le gros bouton, et ne touche à rien d'autre.
	var out := {"couper": 0, "verser": 0, "melanger": 0, "cuire": 0}
	var C := g as ServiceMaison
	var walk := main.room.walk
	var next := 0.0
	var seen := {}
	var was := ""
	var stuck := 0.0
	while is_instance_valid(g) and g.running:
		var dt := get_process_delta_time()
		next -= dt
		var pl := main.player.pos2()
		var to := Vector2.INF
		for c: Dictionary in g.waiting():
			if c.plat in g.tray:
				to = c.inter.data.at
				break
		if C != null:
			if C.raw != "" and to == Vector2.INF or C.raw != "":
				to = Vector2.INF
				for f: Dictionary in C.fires:
					if f.etat == "" and (to == Vector2.INF or pl.distance_to(f.la) < pl.distance_to(to)):
						to = f.la
			elif to == Vector2.INF:
				for f: Dictionary in C.fires:
					if f.etat == "pret" or f.etat == "cuit" and C.to_cook().is_empty() and C.prep.is_empty():
						to = f.la
				if to == Vector2.INF or not C.prep.is_empty():
					to = C._spots.planche.pieds if C.prep.is_empty() or C.step()[0] == "couper" else C._spots.bol.pieds
			var s := C.step()
			var kind := "" if s.is_empty() else String(s[0])
			if C.raw != "" and was != "feu":
				out.cuire += 1
				was = "feu"
			elif C.raw == "":
				was = ""
			if kind != "" and not C.button().is_empty() and (to == C._spots.planche.pieds or to == C._spots.bol.pieds) and pl.distance_to(to) < 0.5:
				to = Vector2.INF
				u.pad.stick = Vector2.ZERO
				if not seen.has(kind) and float(C.prep.n) > 0.3:
					seen[kind] = 1
					await pause(0.06)
					await shot("%s_%s" % [name_, kind])
				if kind == "melanger":
					if int(u.pad.keys.main.finger) < 0:
						u.pad.keys.main.finger = 5
						u.pad.hit.emit("main")
						out.melanger += 1
				elif next <= 0.0:
					next = 0.18
					u.pad.hit.emit("main")
					out[kind] += 1
			else:
				u.pad.keys.main.finger = -1
		elif to == Vector2.INF and not g.missing().is_empty() or C == null and to == Vector2.INF:
			to = g.bar
		if to != Vector2.INF:
			var path := walk.find_path(pl, walk.free_spot(to))
			var d := (path[0] if path.size() > 0 and path[0].distance_to(pl) > 0.12 else (path[1] if path.size() > 1 else to)) - pl
			u.pad.stick = d.normalized() if pl.distance_to(to) > 0.30 else Vector2.ZERO
		if g.tray.size() == 2 and not seen.has("plateau"):
			seen["plateau"] = 1
			await pause(0.2)
			await shot(name_ + "_plateau")
		if C != null and not seen.has("porte") and C.raw != "":
			seen["porte"] = 1
			await pause(0.15)
			await shot(name_ + "_saladier")
		if C != null and not seen.has("feu") and C.fires.any(func(f: Dictionary) -> bool: return f.etat == "cuit" and f.t > 1.5):
			seen["feu"] = 1
			await shot(name_ + "_feu")
		stuck = stuck + dt if g.done == 0 else 0.0
		if stuck > 130.0:
			log_line("bloque : %s plateau=%s" % [str(pl), str(g.tray)])
			break
		await get_tree().process_frame
	if is_instance_valid(u):
		u.pad.stick = Vector2.ZERO
	return out


func _in_shop(b: String) -> void:
	## Entre dans un magasin de la ville, à une heure où il est ouvert.
	await wait(playing, 8.0)
	Clock.hour = 14.0
	main.folk.place_all()
	main._enter_room_now(b)
	await wait(func(): return main.inside and playing(), 12.0)
	await pause(0.5)


func _at_inside(i: Interactable) -> void:
	var p := Vector2(i.pos.x, i.pos.z)
	main.player.teleport((main.room.walk as RoomWalk).free_spot(p), Vector2(0, -1))
	main.player.face_toward(i.pos)
	main.refresh_action()
	await wait(func(): return main.current == i, 2.0)


func _play_along(b: Groupe, seconds: float, picture := "") -> void:
	## Un musicien régulier : il frappe chaque note au bon moment.
	var from := b.concert.t
	var seen := false
	while b.step == "jeu" and is_instance_valid(b.concert) and b.concert.running and b.concert.t - from < seconds:
		for n: Array in b.concert.notes:
			if int(n[2]) == 0 and float(n[0]) <= b.concert.t + 0.03:
				b.ui.strike(int(n[1]))
		if picture != "" and not seen and b.concert.t - from > seconds * 0.7:
			seen = true
			await shot(picture)
		await get_tree().process_frame


func e_plaisirs() -> void:
	## La Grande Roue, la tour, les étoiles d'or, les jeux, les petites annonces, les sonnettes.
	await _to_town(16.0)
	for who: String in Citadins.book():
		Jeu.set_flag("rencontre_" + who)
	var i := _any_kind("roue")
	await check("on monte dans la Grande Roue", await _touch(i, func(): return main.fun.perch == "roue" and playing(), 1.2))
	var y0 := main.player.global_position.y
	await pause(6.0)
	await wait_clock(func(): return main.player.global_position.y > y0 + 0.8, 25.0)      # la roue suit la vraie horloge
	await shot("ville_grande_roue")
	await check("la nacelle s'eleve (%.1f m)" % (main.player.global_position.y - y0), main.player.global_position.y > y0 + 0.8)
	await act()
	await check("on redescend quand on veut", await wait(func(): return main.fun.perch == "" and playing(), 8.0) and main.walk.ground_ok(main.player.pos2().x, main.player.pos2().y))
	i = _any_kind("tour")
	await check("on monte en haut de la tour", await _touch(i, func(): return main.fun.perch == "tour" and playing()) and main.player.global_position.y > 15.0)
	await pause(0.8)
	await shot("ville_vue_de_la_tour")
	main.cam.yaw = 0.4
	main.cam.snap()
	await pause(0.6)
	await shot("ville_vue_de_la_tour_2")
	await act()
	await wait(func(): return main.fun.perch == "" and playing(), 8.0)
	# les étoiles d'or
	var n := Plaisirs.gold()
	i = _any_kind("etoile_or")
	await check("des etoiles d'or sont cachees (%d)" % main.fun._stars.size(), i != null and main.fun._stars.size() == Plaisirs.STARS)
	await _stand_at(i, 0.9)
	await shot("ville_etoile_or")
	await check("une etoile d'or attrapee", await _touch(i, func(): return Plaisirs.gold() == n + 1, 0.9) and main.fun._stars.size() == Plaisirs.STARS - 1)
	# les jeux de Pistache
	await check("Pistache est la", await keeper("palais_jeux", 16.0))
	await shot("ville_palais")
	await ask_keeper("On joue")
	await check("le palais propose ses jeux", await wait(func(): return main.panel is ChoixPanel, 5.0))
	await pause(0.6)
	await shot("ville_jeux_choix")
	await press_node(main.panel.find_children("*", "Tuile", true, false)[0])
	if await check("Coucou chapeau commence", await wait(func(): return main.panel is ChapeauxPanel, 10.0)):
		await pause(5.0)
		await shot("jeu_chapeaux")
		await shut()
	main._open_panel(MelodiePanel.new())
	await pause(3.0)
	await shot("jeu_melodie")
	await shut()
	await leave_shop()
	# les petites annonces
	await check("Tamaris est la", await keeper("voisins", 16.0))
	await ask_keeper("Lire les annonces")
	main.bugs._spawn = 600.0             # un insecte posé près de l'objet perdu prendrait le grand bouton (un joueur a « Ramasser » à côté)
	await check("trois annonces affichees", await wait(func(): return main.panel is ChoixPanel, 5.0) and Plaisirs.jobs().size() == Plaisirs.JOBS)
	await pause(0.6)
	await shot("ville_annonces")
	await press_node(main.panel.find_children("*", "Tuile", true, false)[0])
	await pause(0.6)
	await talk_through()
	await leave_shop()
	var j := Plaisirs.current()
	await check("une annonce acceptee : %s" % main.fun.job_text(), not j.is_empty())
	if not j.is_empty() and int(j.e) == 1:
		var lost := _any_kind("perdu")
		main.bugs.clear()
		await _stand_at(lost, 0.5)           # tout contre : derrière un mur, la place libre la plus proche serait trop loin pour se baisser
		await shot("ville_objet_perdu")
		await act()
		await pause(0.8)
		await check("objet retrouve", int(Plaisirs.current().get("e", 0)) == 2)
	if not j.is_empty():
		var money := int(Jeu.state.songes)
		var v: Voisin = main.folk.all[j.a]
		if v.away:
			v._warp(Vector2(2, 18))
			v._appear()
		v.force_near(Vector2(main.walk.nearest_free(Vector2(3.0, 17.0))), Vector2(-0.4, 1.0))
		v._timer = 90.0
		Jeu.set_flag("rencontre_" + String(j.a))
		main.player.teleport(Vector2(1.2, 18.4), Vector2(1, -0.6))
		await meet_villager(v, ["J'ai un colis", "J'ai retrouvé"])
		await wait(playing, 6.0)
		await check("annonce rendue, %d piécettes" % (int(Jeu.state.songes) - money), int(Jeu.state.songes) > money and Plaisirs.current().is_empty())
	i = _any_kind("sonnette")
	await _stand_at(i)
	await act()
	await check("on sonne a un immeuble", await wait(func(): return main.box.is_open(), 5.0))
	await talk_through()


func e_fete_ville() -> void:
	## Chaque soir, la fête : musique, lumières, danseurs, feu d'artifice.
	await _to_town(20.6)
	main.player.teleport(Vector2(0, -5.5), Vector2(0, -1))
	await check("la fete bat son plein", await wait(func(): return main.fun._show.visible and main.fun._dance.enabled, 6.0) and Citadins.party())
	main.player.teleport(Vector2(0.6, -8.6), Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.dist = 11.0
	main.cam.pitch = 0.24
	main.cam.snap()
	await pause(9.0)
	var crowd: Array = main.folk.all.values().filter(func(v: Villager) -> bool: return v is Voisin and not (v as Voisin).away and v.pos2().distance_to(Vector2(0, -13)) < 15.0)
	await check("%d habitants a la fete" % crowd.size(), crowd.size() >= 4)
	await shot("fete_de_la_ville")
	var n := Guide._stat("fete_ville")
	await main._on_emote("dance")
	await pause(1.5)
	await shot("fete_danse")
	await check("on danse avec eux", Guide._stat("fete_ville") == n + 1 and main.player.emote_loop == "dance")
	await check("la musique de la fete", Son.playing() == "musique_ville_fete")
	Clock.hour = 22.4
	await pause(5.0)
	main.cam.pitch = 0.12
	main.cam.snap()
	await pause(1.5)
	await shot("fete_feu_d_artifice")


func e_invitation() -> void:
	## Un habitant de la ville accepte de venir vivre sur l'île : il débarque au tour suivant avec ses valises.
	await _to_town(14.0)
	var who := "zephyr"
	var v: Voisin = main.folk.all[who]
	Jeu.set_flag("rencontre_" + who)
	if v.away:
		v._warp(Vector2(2, 18))
		v._appear()
	v.force_near(Vector2(main.walk.nearest_free(Vector2(3.0, 17.0))), Vector2(-0.4, 1.0))
	v._timer = 200.0
	main.player.teleport(Vector2(1.2, 18.4), Vector2(1, -0.6))
	await meet_villager(v, ["Viens habiter", "Compte sur moi"])
	await wait(playing, 6.0)
	await check("il demande d'abord un service", Missions.current(who) == who + "_0")
	var g: Dictionary = Db.missions.histoires[who + "_0"].objectif
	for k: String in g.get("apporter", {}):
		Jeu.add_item(k, int(g.apporter[k]), true)
	v._timer = 200.0
	await meet_villager(v, ["Viens habiter"])
	await wait(playing, 6.0)
	await check("service rendu", Residents.ready_to_stay(who))
	v._timer = 200.0
	await meet_villager(v, ["Viens habiter", "Marché conclu"])
	await wait(playing, 6.0)
	await check("il fait ses valises", Residents.awaited() == who)
	await shot("ville_invitation")
	# on rentre par le paquebot
	await _stand_at(_any_kind("paquebot"), -1.2)
	await act()
	await talk_through(["Oui"])
	await check("retour sur l'ile", await wait(func(): return not Jeu.in_town() and playing(), 90.0))
	await pause(1.0)
	await shot("retour_de_la_ville")
	await check("on descend sur le grand quai", main.player.pos2().distance_to(main.batiments.threshold("grand_port")) < 3.0)
	if Residents.visitor() not in ["", who]:      # lui est peut-être déjà là : la demi-heure a pu passer pendant la traversée
		main.residents._go(Residents.visitor())
	Clock.hour = 10.0
	Clock.rest()
	await check("une demi-heure plus tard, il debarque", await wait(func(): return Residents.visitor() == who, 14.0) and Residents.invited(who))
	await check("il n'est plus en ville", not Residents.at_home(who) == "" and Residents.homeless() == [who])
	await pause(1.0)
	await shot("invitation_arrivee")


func e_quetes_niveau() -> void:
	## Trois quêtes par niveau, la moitié des éclats, et jamais de dernier niveau.
	await wait(playing, 8.0)
	Jeu.set_flag("rencontre_aubin")
	Jeu.state.eclats = Jeu.threshold(12)
	Progres.refresh_trials()
	await check("trois quetes ouvertes", Progres.trials().size() == Progres.TRIALS)
	await main.open_quests()
	await pause(0.8)
	await shot("quetes_de_niveau")
	await shut()
	var g: Dictionary = Progres.trials()[0]
	var e := int(Jeu.state.eclats)
	Jeu.stat(g.k, int(g.n))
	await check("quete finie : %s, %d eclats" % [Progres.text_of(g), int(g.prix)], await wait(func(): return g.get("fait", false), 6.0) and int(Jeu.state.eclats) >= e + int(g.prix))
	await pause(0.8)
	await shot("quete_de_niveau_finie")
	Jeu.gain(Jeu.threshold(13) - int(Jeu.state.eclats))
	await pause(0.5)
	await check("au niveau 13, trois quetes a nouveau", Jeu.level() == 13 and Progres.trials().filter(func(x: Dictionary) -> bool: return not x.get("fait", false)).size() == Progres.TRIALS)
	Jeu.state.eclats = Jeu.threshold(47) - 1
	Jeu.gain(1)
	await pause(1.0)
	await shot("niveau_47")
	await check("apres le niveau 30, l'aventure continue : %s" % Progres.title_of(47), Jeu.level() == 47)


# --- la 0.15 : faim et soif, panneau, piste de rollers, lumière de minuit --------------------------------------------------------------

func e_ventre() -> void:
	## Les deux barres descendent, on mange, on boit à la fontaine ; le ventre vide, on marche moins vite.
	await wait(playing, 8.0)
	Settings.set_v("faim", true)
	Clock.hour = 11.0
	await check("les deux barres sont a l'ecran", main.hud.gauges.visible and main.hud.gauges.is_visible_in_tree())
	Jeu.state.ventre = {"faim": 0.0, "soif": 0.0}
	await pause(0.8)
	await check("ventre vide : on marche moins vite (%.2f)" % main.player.pace, main.player.pace < 0.8)
	await shot("ventre_vide")
	for x: Array in [["pomme", 3], ["pain", 1], ["jus_orange", 1]]:
		Jeu.add_item(x[0], x[1], true)
	await press_node(main.hud.gauges)
	await check("toucher les barres montre ce que l'on peut manger", await wait(func(): return main.panel is RepasPanel, 4.0))
	await pause(0.6)
	var bars := (main.panel as RepasPanel).bars
	await check("la page montre la barre de faim et la barre de soif, vides", bars.is_visible_in_tree() and bars.size.x > 300.0 and float(bars.shown[0]) < 3.0 and float(bars.shown[1]) < 3.0)
	(main.panel as RepasPanel).choose("pomme")
	await pause(0.4)
	await check("elles annoncent ce que la pomme apporte", bars.gain == Ventre.gives("pomme"))
	await shot("a_table")
	await press_text("Manger")
	await pause(1.2)
	await check("elles montent quand on mange (%.0f, %.0f)" % [bars.shown[0], bars.shown[1]], absf(float(bars.shown[0]) - Ventre.faim()) < 2.0 and float(bars.shown[0]) > 8.0 and float(bars.shown[1]) > 4.0)
	await shot("a_table_mange")
	await check("la pomme nourrit (%.0f, %.0f)" % [Ventre.faim(), Ventre.soif()], Ventre.faim() > 8.0 and Ventre.soif() > 4.0 and Jeu.total("pomme") == 2)
	if main.panel:
		await shut()
	# à la fontaine : depuis la 0.27, le jeu n'en met plus sur l'île, c'est le joueur qui pose la sienne
	var id := ""
	for t in 900:
		var q := main.player.pos2() + Vector2.from_angle(t * 2.4) * sqrt(t) * 0.7
		if main.outside.check("fontaine", q.x, q.y, 0.0) == "" and not main.walk.blocked(q + Vector2(0, 1.7), 0.3) and not main.walk.find_path(main.player.pos2(), q + Vector2(0, 1.7)).is_empty():
			id = main.outside.add({"i": "fontaine", "x": snappedf(q.x, 0.01), "z": snappedf(q.y, 0.01), "r": 0.0, "v": 0, "h": 0.0})
			break
	await check("on pose une fontaine", id != "")
	var o: Dictionary = Jeu.monde.poses[id]
	main.player.teleport(Vector2(o.x, o.z + 1.7), Vector2(0, -1))
	# un insecte se pose juste devant : « Boire » reste proposé à côté, et il marche
	var at := main.player.pos2()
	main.bugs.clear()
	main.bugs._spawn = 1e6
	main.bugs.add("i_bousier", {"p": at + Vector2(0.0, -0.45), "y": main.data.height(at.x, at.y - 0.45) + 0.02})
	await check("un insecte se pose devant la fontaine", await wait(func(): return main.current != null and main.current.kind == "insecte", 3.0))
	await check("et l'on peut quand meme boire", await wait(func(): return button(func(b: Bouton) -> bool: return b.text == "Boire") != null, 2.0))
	await shot("insecte_a_la_fontaine")
	main.bugs.clear()
	await check("a la fontaine, on peut boire", await wait(func(): return main.current != null and main.current.kind == "boire", 3.0))
	main.bugs.add("i_bousier", {"p": at + Vector2(0.0, -0.45), "y": main.data.height(at.x, at.y - 0.45) + 0.02})
	await wait(func(): return main.current != null and main.current.kind == "insecte", 3.0)
	var before := Ventre.soif()
	await press_text("Boire")
	await wait(func(): return Ventre.soif() > before + 20.0, 4.0)
	main.bugs.clear()
	main.bugs._spawn = 2.0
	await shot("a_la_fontaine")
	await check("l'eau fraiche desaltere (%.0f -> %.0f)" % [before, Ventre.soif()], Ventre.soif() > before + 20.0)
	await wait(playing, 5.0)
	await pause(0.6)
	await check("on marche de nouveau normalement", main.player.pace >= 0.99)
	await check("les etapes du chapitre se cochent", await wait(func(): return Guide.store().has("manger") and Guide.store().has("boire"), 12.0))
	Jeu.state.ventre = {"faim": 100.0, "soif": 100.0}


func e_panneau() -> void:
	## Le panneau et le portail se sont posés tout seuls ; le panneau s'ouvre, dit les heures, se déplace, et ne se range pas.
	await wait(playing, 8.0)
	Clock.hour = 10.0
	main.bugs.clear()                      # une cigale posée à côté prendrait le bouton : on l'attraperait d'abord
	main.bugs._spawn = 1e6
	var p := Affiche.spot_of("panneau_fetes")
	await check("le panneau est la, pres de la mairie (%.0f m)" % p.distance_to(main.batiments.threshold("mairie")), p != Vector2.INF and p.distance_to(main.batiments.threshold("mairie")) < 30.0)
	await check("le portail des rollers aussi", Affiche.spot_of("portail_rollers") != Vector2.INF)
	await view(p + Vector2(0.2, 1.15), 0.0, 6.0, 0.3)
	main.player.face_toward(Vector3(p.x, main.player.global_position.y, p.y))
	if await wait(func(): return main.current != null and main.current.kind in Interactions.POSES, 1.5):
		await act()                        # une fleur a poussé juste devant : on la cueille, puis le bouton revient au panneau
		await pause(0.5)
		await wait(playing, 6.0)
		main.player.face_toward(Vector3(p.x, main.player.global_position.y, p.y))
	await check("on peut le lire", await wait(func(): return main.current != null and main.current.kind == "evenements", 3.0))
	await shot("panneau")
	await act()
	await check("il s'ouvre", await wait(func(): return main.panel is AffichePanel, 4.0))
	await pause(0.7)
	await shot("panneau_page")
	var a: AffichePanel = main.panel
	await check("dix rendez-vous au moins (%d)" % a._all.size(), a._all.size() >= 10 and a._all.has("minuit") and a._all.has("rollers") and a._all.has("vraie:noel"))
	await check("la course est ouverte a 10 h", a._all.rollers.s[1])
	a.choose("rollers")
	await pause(0.4)
	await press_text("Voir sur la carte")
	await check("la carte montre la piste", await wait(func(): return main.panel is CartePanel and (main.panel as CartePanel).mark[0] == "Le Circuit Étincelle", 5.0))
	await pause(0.6)
	await shot("panneau_carte")
	await shut()
	# il se déplace, mais ne se range pas
	var id := await _grab("panneau_fetes", 2.4)
	await check("on le prend en main", id != "")
	if id != "":
		main.chantier.store_ghost()
		await pause(0.5)
		await check("il ne se range pas : tout le village s'en sert", Jeu.monde.poses.has(id))
	await _out_of_build()
	main.bugs._spawn = 0.0
	await check("une deuxieme visite n'en pose pas un autre", Jeu.monde.poses.values().filter(func(o: Dictionary) -> bool: return o.i == "panneau_fetes").size() == 1)


func _out_of_build() -> void:
	for k in 4:
		if not main.chantier.active:
			break
		if not main.chantier.ghost.is_empty():
			main.chantier.drop_ghost()
			await pause(0.3)
		await press_icon("valider")
		await pause(0.8)
	await wait(playing, 6.0)


func e_patins() -> void:
	## On passe le portail, on s'inscrit, on court, on monte sur le podium, on s'offre quelque chose, on ressort.
	await wait(playing, 8.0)
	Clock.hour = 15.0
	Jeu.state.rollers.vu = true
	var p := Affiche.spot_of("portail_rollers")
	await view(p + Vector2(0.0, 1.5), 0.0, 7.0, 0.3)
	await check("le portail propose d'entrer", await wait(func(): return main.current != null and main.current.kind == "portail", 3.0))
	await shot("portail")
	await act()
	await check("le portail propose les trois courses", await wait(func(): return main.panel is ChoixPanel and (main.panel as ChoixPanel).options.size() == 3, 5.0))
	await pause(0.5)
	await shot("trois_courses")
	await press_tile("Course de rollers")
	await check("de l'autre cote : la piste des rollers", await wait(func(): return main.inside and main.room is PisteEtincelle and playing(), 20.0))
	await pause(0.8)
	await shot("piste")
	var host_: HabitantRig = (main.room as LieuSpecial).hosts.pirouette
	var at := Vector2(host_.global_position.x, host_.global_position.z)
	await go_near(at + Vector2(0, 1.7), 0.5, 30.0)
	main.player.face_toward(host_.global_position)
	await check("Pirouette est a son comptoir", await wait(func(): return main.current != null and main.current.kind == "hote", 3.0))
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await pause(0.6)
	await shot("pirouette")
	await talk_through(["M'inscrire"], 8)
	await check("on est sur la grille", await wait(func(): return main.skates.race != null and main.skates.ui != null and main.voile.is_open(), 25.0))
	await pause(0.5)
	await shot("grille")
	await check("partez !", await wait(func(): return main.skates.step == "course", 20.0))
	var r := main.skates.race
	r.help = true
	await pause(3.0)
	r.me.energy = 1.0
	var pad: Manette = main.skates.ui.pad
	await pause(0.2)                     # le bouton s'allume à l'image suivante
	await tap(pad.get_global_transform() * pad.center("elan"))
	await check("l'elan est parti (%.1f s)" % r.me.boost, r.me.boost > 1.5)
	await pause(1.0)
	await shot("course")
	await check("on avance (%.0f m)" % r.me.s, r.me.s > 12.0)
	# la suite de la course, sans attendre les trois tours
	r.me.s = r._long * 3.0 - 26.0
	r.me.lap = 2
	for o: Dictionary in r.racers:
		if not o.moi:
			o.s = r.me.s - 5.0 - 3.0 * o.k
			o.lap = 2
	await check("la ligne d'arrivee", await wait(func(): return main.skates.step == "podium", 40.0))
	await check("le classement s'affiche", await wait(func(): return main.panel is ArriveePanel, 20.0))
	await pause(0.6)
	await shot("classement")
	var m := Rollers.mine()
	await check("premier : %d points, une victoire" % int(m.pts), int(m.dernier) == 1 and int(m.victoires) == 1 and int(m.courses) == 1 and int(m.pts) >= 100)
	await press_text("La boutique")
	await check("la boutique de Rustine", await wait(func(): return main.panel is PointsPanel, 20.0))
	await pause(0.6)
	(main.panel as PointsPanel).choose("tenue:bandeau_piste")
	await pause(0.4)
	await shot("rustine")
	var had := int(m.pts)
	await press_text("Prendre")
	await pause(0.5)
	await check("un bandeau contre 40 points", "bandeau_piste" in Jeu.state.outfits and int(m.pts) == had - 40)
	await shut()
	main._go_out()
	await check("on ressort devant le portail (%.1f m)" % main.player.pos2().distance_to(p), await wait(func(): return not main.inside and playing(), 20.0) and main.player.pos2().distance_to(p) < 4.0)
	await check("les etapes de la piste se cochent", await wait(func(): return ["voir_piste", "course_rollers", "tenue_piste"].all(func(x: String) -> bool: return Guide.store().has(x)), 20.0))


func e_minuit() -> void:
	## Minuit : la lumière, l'enlèvement, trois minutes d'ombres, l'échange, le retour au village.
	await wait(playing, 8.0)
	if main.inside:
		main._go_out()
		await wait(func(): return not main.inside and playing(), 15.0)
	Clock.hour = 22.1
	main.day.apply(22.1)
	main.lights.night = main.day.night
	var m := main.midnight
	var night := Clock.today()
	await check("la lumiere brille quelque part", await wait(m.shining, 8.0))
	var spot := m.spot
	await check("a un endroit ou l'on va a pied", not main.walk.find_path(main.batiments.threshold("mairie"), spot).is_empty())
	await view(spot + Vector2(0.6, 7.0), 0.0, 8.0, 0.14)
	await pause(0.8)
	await shot("lumiere")
	await check("le panneau et la carte la montrent", main.board.list().any(func(x: Dictionary) -> bool: return x.id == "minuit" and x.s[1] and x.lieu == spot) and m.mark()[1] == spot)
	main.player.teleport(spot + Vector2(0, 2.4), Vector2(0, -1))
	await go_near(spot, 0.5, 12.0)
	await check("on se fait aspirer", await wait(func(): return m.step == "monte" or main.inside, 6.0))
	await pause(0.7)
	await shot("aspire")
	await check("dans la grande cage", await wait(func(): return main.inside and main.room is GrandeCage and main.box.is_open(), 40.0))
	await pause(0.8)
	await shot("zouf")
	await talk_through(["Je suis prêt"], 8)
	await check("trois, deux, un", await wait(func(): return m.game != null and m.game.running, 20.0))
	Clock.hour = 23.996                  # minuit sonne pendant le combat, quinze secondes plus tard
	var g := m.game
	await wait(func(): return g.foes.any(func(f: Dictionary) -> bool: return f.born > 1.0), 10.0)
	var star: Vector2 = m.ui.pad.get_global_transform() * m.ui.pad.center("tir")
	touch(star, true)
	await check("le doigt sur l'etoile : les ombres eclatent", await wait(func(): return g.kills >= 3, 25.0))
	await shot("combat")
	g.charge = 1.0
	touch(star, false)
	await pause(0.2)
	await tap(m.ui.pad.get_global_transform() * m.ui.pad.center("nova"))
	await check("l'etoile geante part", g.charge < 0.9)
	await pause(0.3)
	await shot("etoile_geante")
	g._safe = 0.0
	g.hearts = 4
	g._wound(g.me() + Vector2(1, 0), true)
	await check("touche : un coeur de moins", g.hearts == 3)
	await pause(0.25)
	await shot("coeurs")
	# sans cœurs, on s'assoit un instant et l'on repart : on ne perd jamais
	g._safe = 0.0
	g.hearts = 1
	g._wound(g.me() + Vector2(1, 0), true)
	await check("un petit etourdissement", g.down > 0.0 and g.hearts == 0)
	await check("et l'on repart avec trois coeurs", await wait(func(): return g.hearts >= 3 and g.down <= 0.0, 12.0))
	Settings.set_v("easy", true)
	g.time = 133.0
	g._next = 8
	await check("le Roi des Ombres arrive", await wait(func(): return g.foes.any(func(f: Dictionary) -> bool: return f.kind == "roi"), 8.0))
	await pause(3.0)
	await shot("roi")
	g.time = 176.0
	await check("trois minutes, et c'est fini", await wait(func(): return Minuit.mine().parties == 1 and playing(), 30.0))
	touch(star, false)
	Settings.set_v("easy", false)
	var pts := int(Minuit.mine().pts)
	await check("%d points a echanger, on est toujours dans la cage" % pts, pts > 0 and main.room is GrandeCage)
	var purse := int(Jeu.state.songes)
	var o := Vector2(Interieur.ORIGIN.x + GrandeCage.MACHINE.x, Interieur.ORIGIN.z + GrandeCage.MACHINE.z)
	main.player.teleport(o + Vector2(0, 1.7), Vector2(0, -1))
	await check("la machine", await wait(func(): return main.current != null and main.current.kind == "machine", 3.0))
	await shot("machine")
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await talk_through(["Échanger"], 6)
	await check("%d piecettes, et retour au village" % pts, await wait(func(): return not main.inside and playing(), 40.0) and int(Jeu.state.songes) >= purse + pts)
	await check("la ou brillait la lumiere (%.1f m)" % main.player.pos2().distance_to(spot), main.player.pos2().distance_to(spot) < 6.0)
	await pause(1.0)
	await shot("retour_au_village")
	await wait_clock(func(): return Clock.hour < 5.0, 75.0)
	await check("minuit a sonne pendant le combat, et la lumiere s'est eteinte (%s)" % Clock.label(), Clock.hour < 5.0 and Clock.today() == night and Clock.civil() == night + 1 and not m.shining())
	Clock.hour = 22.6
	await pause(1.2)
	await check("une seule visite par nuit", not m.shining() and not m.available())
	await check("les etapes de la nuit se cochent", await wait(func(): return Guide.store().has("lumiere") and Guide.store().has("echange"), 20.0))
	on_day(night + 1, 22.6)
	await check("la nuit suivante, elle revient ailleurs", await wait(m.shining, 8.0) and m.spot.distance_to(spot) > 1.0)
	Clock.hour = 9.0
	await check("au matin, elle s'eteint", await wait(func(): return not m.shining(), 6.0))
	main.day.apply(9.0)


# --- le Monde des Nuages, puis la fin de l'aventure -----------------------------------------------------------------------------------

func _sky_act(kind: String, id := "") -> Interactable:
	for i: Interactable in main.clouds._acts:
		if i.kind == kind and i.enabled and (id == "" or i.data.get("id", "") == id):
			return i
	return null


func _beside(p: Vector2) -> Vector2:
	## Une place libre à côté de quelqu'un, au même niveau que lui : pas au pied de sa falaise.
	for r: float in [1.5, 1.2, 2.0, 2.6]:
		for k in 16:
			var q := p + Vector2.from_angle(PI * 0.5 + k * TAU / 16.0) * r
			if not main.walk.blocked(q, 0.22) and absf(main.walk.height(q.x, q.y) - main.walk.height(p.x, p.y)) < 0.35 and main.walk.connected(q, p):
				return q
	return Vector2(main.walk.nearest_free(p))


func _at(i: Interactable, d := 0.0) -> void:
	## Se place devant, du côté libre, prêt à agir.
	var c := Vector2(i.pos.x, i.pos.z)
	var best := Vector2(main.walk.nearest_free(c + Vector2(0, i.radius * 0.72)))
	for k in 12:
		var q := c + Vector2.from_angle(PI * 0.5 + k * TAU / 12.0) * (d if d > 0.0 else i.radius * 0.78)
		if not main.walk.blocked(q, 0.2) and main.walk.ground_ok(q.x, q.y):
			best = q
			break
	main.player.teleport(best, (c - best).normalized())
	main.refresh_action()
	await wait(func(): return main.current == i, 2.0)
	if main.current != i and main.current and main.current.kind == "insecte":
		main.bugs.clear()                # une bête s'est posée là : l'action attendue est à côté, sur un plus petit bouton
		main.refresh_action()
	if not await wait(func(): return main.current == i, 2.0):
		print("[parcours] devant %s, le bouton propose : %s (%s)" % [i.kind, main.current.kind if main.current else "rien", main.Mode.keys()[main.mode]])


func e_ciel() -> void:
	## Le train volant monte au Monde des Nuages : on arrive, on regarde, on rencontre, on achète, on récolte.
	await wait(playing, 8.0)
	Clock.hour = 10.0
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(18))
	Jeu.state.songes = maxi(int(Jeu.state.songes), 60000)
	if not Jeu.has_tool("pioche"):
		Jeu.state.outils.append("pioche")
	if main.batiments.find("gare") == "":
		Jeu.monde.batiments["gare"] = {"b": "gare", "x": 30.0, "z": -22.0, "r": 0.0, "v": 0, "j": 0}
		main.batiments.put("gare")
	await keeper("gare", 10.0)
	await shot("gare_hall")
	# le portail se passe en marchant : on pousse le joystick vers lui
	if await check("le hall a son portail", main.inside and main.room.gates.size() == 1):
		main.player.teleport(Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z) + Vector2(0.0, -0.4), Vector2(0, -1))
		main.cam.snap()
		await pause(0.4)
		main.hud.stick = Vector2(0, -0.9).rotated(main.cam.yaw)
		await wait(func(): return main._busy, 6.0)
		main.hud.stick = Vector2.ZERO
	if not await check("on arrive sur le quai du ciel", await wait(func(): return main.room is QuaiCiel and playing(), 10.0)):
		return
	await pause(0.8)
	await shot("gare_quai")
	# le chef de quai
	var chief := main.room.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "chef_quai")
	if await check("Duvet est sur le quai", chief.size() == 1):
		main.player.teleport(chief[0].stand, Vector2(0, -1))
		await wait(func(): return main.current == chief[0], 2.0)
		await act()
		await wait(func(): return main.box.is_open(), 4.0)
		await pause(0.5)
		await shot("gare_duvet")
		await talk_through(["Pas tout de suite"])
		await check("Duvet nous a parle", await wait(func(): return playing() and Jeu.flag("duvet"), 8.0))
	# le portail marche dans l'autre sens
	main.player.teleport(Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z) + Vector2(QuaiCiel.RETOUR.x, QuaiCiel.RETOUR.z) + Vector2.from_angle(deg_to_rad(24)) * 1.4, Vector2(-1, 0))
	await pause(0.3)
	main.refresh_action()
	await act()
	await check("le portail ramene au hall", await wait(func(): return main.inside and main.room.lieu == "gare" and playing(), 10.0))
	await pause(0.6)
	main._go_in("quai_ciel")
	await wait(func(): return main.room is QuaiCiel and playing(), 10.0)
	var train := main.room.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "train") if main.inside else []
	if await check("le train est a quai", train.size() == 1):
		main.player.teleport(train[0].stand + Vector2(-1.2, 1.0), Vector2(0, -1))
		await pause(0.3)
		await reach(train[0])
		await act()
	if not await check("la gare propose ses voyages", await wait(func(): return main.panel is ChoixPanel, 5.0)):
		return
	await pause(0.6)
	await shot("ciel_gare")
	await check("la gare ne va qu'aux nuages", main.panel.options.size() == 1 and main.panel.options[0][0] == Nuages.NOM)
	await check("les trois iles partent du port", main.travel._choice().options.map(func(o: Array) -> String: return o[0]) == Voyages.ILES.values().map(func(d: Dictionary) -> String: return d.nom))
	await press_node(main.panel.find_children("*", "Tuile", true, false)[0])
	await check("on est assis dans la nacelle", await wait(func(): return main.player.sitting, 8.0))
	await pause(0.7)
	await shot("train_assis")
	await check("le train nous emporte", await wait(func(): return main.player.global_position.x > Interieur.ORIGIN.x + 4.0, 8.0))
	await shot("ciel_trajet")
	await wait(func(): return main.player.global_position.x > Interieur.ORIGIN.x + 16.0, 8.0)
	await shot("train_envol")
	if not await check("arrivee au Monde des Nuages", await wait(func(): return Nuages.here() and playing(), 120.0)):
		return
	await check("on est descendu du train", not main.player.sitting and main.walk.ground_ok(main.player.pos2().x, main.player.pos2().y))
	await pause(1.0)
	await shot("ciel_arrivee")
	await check("l'aventure le note", await wait(func(): return Guide.ok("train_ciel"), 3.0))
	Clock.hour = 11.0
	await view(Vector2(0, 20.5), 0.0, 14.0, 0.30)
	await shot("ciel_place")
	await main._open_map()
	await pause(0.7)
	await shot("ciel_carte")
	await check("la carte ne montre pas l'ilot oublie", not main.panel.places.any(func(p: Array) -> bool: return "oubli" in p[0]))
	await shut()
	# les habitants
	for w: String in ["celestine"] + Celestes.RARES:
		await check("%s est la" % w, main.folk.all.has(w))
	var v: Voisin = main.folk.all.get("azur")
	if v:
		# devant le quai, où l'on a la place : ailleurs, il pouvait être en train de passer un pont
		var quay: Array = main.data.layout.lieux.quai
		v.force_near(Vector2(main.walk.nearest_free(Vector2(quay[0], float(quay[1]) + 4.6))), Vector2(0, 1))
		v._timer = 60.0
		main.player.teleport(_beside(v.pos2()), Vector2(-0.2, -1))
		await meet_villager(v)
		await wait(playing, 6.0)
		await check("on a rencontre Azur", Jeu.flag("rencontre_azur") and Celestes.met() == 1)
		main.player.teleport(Vector2(main.walk.nearest_free(v.pos2() + Vector2(0.4, 1.7))), Vector2(-0.2, -1))
		v._timer = 60.0
		await catch_up(v)
		await act()
		await wait(func(): return main.box.is_open(), 5.0)
		await talk_through(["Viens habiter"], 14)
		if await check("ses cinq conditions s'affichent", await wait(func(): return main.panel is ConfiancePanel, 4.0)):
			await pause(0.6)
			await shot("ciel_confiance")
			await check("cinq lignes", main.panel.find_children("*", "Tuile", true, false).size() == 5)
			await press_icon("fermer")
			await talk_through()
		await wait(playing, 6.0)
	for w: String in ["celestine"] + Celestes.RARES:
		Jeu.set_flag("rencontre_" + w)
	# la boutique
	if await check("Celestine tient sa boutique", await keeper("etoffes", 14.0)):
		await shot("ciel_boutique")
		if await check("elle montre ses etoffes", await ask_keeper("Voir") and main.panel is BoutiquePanel):
			await pause(0.6)
			await shot("ciel_vitrine")
			var goods := Commerce.today("etoffes").filter(func(s): return int(s.reste) > 0 and not s.get("deja", false) and not s.has("niv"))
			await check("%d articles, tous tres chers" % goods.size(), goods.size() >= 4 and goods.all(func(g: Dictionary) -> bool: return int(g.prix) >= 1500))
			main.panel.choose(goods[0].id)
			await pause(0.3)
			var money := int(Jeu.state.songes)
			await press_text("Acheter")
			await pause(0.4)
			await check("achat : %s, %d piecettes" % [goods[0].id, money - int(Jeu.state.songes)], int(Jeu.state.songes) < money and Guide._stat("achats_etoffes") == 1)
			await press_icon("fermer")
			await talk_through()
	await leave_shop()
	# les ressources
	var tree := _sky_act("cotonnier")
	await _at(tree)
	var had := Guide._stat("coton_ciel")
	await act()
	await pause(1.6)
	await shot("ciel_cotonnier")
	await check("le cotonnier donne du coton", Guide._stat("coton_ciel") > had)
	await wait(playing, 5.0)
	await act()
	await pause(0.8)
	await check("une seule fois par jour", Guide._stat("coton_ciel") <= had + 2 and main.clouds._taken(tree.data.id))
	var rock := _sky_act("cristal_ciel")
	await _at(rock)
	await act()
	await wait(func(): return main._busy, 2.0)
	await wait(playing, 8.0)
	await pause(0.6)
	await shot("ciel_cristal")
	await check("le cristal donne des eclats", Guide._stat("eclats_ciel") >= 1)
	var drop := _sky_act("goutte")
	if await check("des gouttes au pied de l'arc-en-ciel", drop != null):
		await check("on peut y aller a pied", main.walk.path_length(main.player.pos2(), Vector2(drop.pos.x, drop.pos.z)) > 0.0)
		await _at(drop, 0.6)
		await act()
		await wait(func(): return Guide._stat("gouttes_ciel") > 0, 4.0)
		await pause(0.6)
		await check("une goutte de plus", Guide._stat("gouttes_ciel") == 1)
	await _at(_sky_act("coussin_nuage"))
	await act()
	await pause(2.6)
	await shot("ciel_rebond")
	await wait(playing, 10.0)
	await check("trois bonds sur le coussin", Guide._stat("bonds_ciel") == 1)
	await _at(_sky_act("stele_ciel"))
	await act()
	await wait(func(): return main.panel is LecturePanel, 4.0)
	await pause(0.5)
	await shot("ciel_pierre")
	await shut()
	await check("la pierre est lue", Guide.ok("pierre_ciel"))


func e_vide() -> void:
	## Là-haut, personne ne tombe dans le vide et personne ne reste coincé au pied d'une falaise.
	if not Nuages.here():
		return
	await wait(playing, 6.0)
	var pl := main.player
	var suit := pl.can_swim
	Clock.hour = 12.0
	# avec la combinaison, on descendait jusque sous les nuages, près du magasin et du gros coussin
	for way: Array in [[Vector2(-6.5, -5.0), Vector2(-1, -1)], [Vector2(16.0, 5.5), Vector2(1, 1)], [Vector2(17.0, 8.0), Vector2(0, -1)]]:
		for on: bool in [true, false]:
			var from := Vector2(main.walk.nearest_free(way[0]))
			pl.can_swim = on
			pl.teleport(from, (way[1] as Vector2).normalized())
			await pause(0.3)
			main.hud.stick = (way[1] as Vector2).normalized().rotated(main.cam.yaw)
			await pause(2.2)
			main.hud.stick = Vector2.ZERO
			await pause(0.4)
			var p := pl.pos2()
			await check("on ne tombe pas du bord %s, %s combinaison (%s)" % [from, "avec" if on else "sans", p.snapped(Vector2(0.1, 0.1))], main.walk.ground_ok(p.x, p.y) and main.walk.connected(p, from))
	await shot("ciel_bord")
	pl.can_swim = suit
	# au pied de la colline, il fallait faire tout le tour pour remonter : on n'y saute plus
	for way: Array in [[Vector2(-13.0, -37.0), Vector2(-1, 0)], [Vector2(15.0, -38.5), Vector2(1, 0.4)]]:
		pl.teleport(way[0], (way[1] as Vector2).normalized())
		await pause(0.3)
		var l := pl.ahead()
		await check("pas de saut sans retour en %s" % way[0], l.is_empty() or main.walk.way_back(l.p, pl.pos2()) >= 0.0 and main.walk.way_back(l.p, pl.pos2()) < Player.RETOUR)
	# le pont arc-en-ciel : du haut de la colline jusqu'à l'îlot de Cendre, puis retour
	var top := Vector2(main.walk.nearest_free(Vector2(10.0, -36.0)))
	var isle := Vector2(main.walk.nearest_free(Vector2(37.0, -32.0)))
	pl.teleport(top, Vector2(1, 0))
	pl.go_to(isle)
	await wait(func(): return pl.pos2().x > 21.0, 12.0)
	await shot("ciel_arc")
	await check("l'arc-en-ciel mene chez Cendre", await wait(func(): return pl.pos2().distance_to(isle) < 1.2, 25.0))
	pl.go_to(top)
	await check("et on en revient", await wait(func(): return pl.pos2().distance_to(top) < 1.2, 25.0))
	# et si quelqu'un tombait malgré tout, un petit nuage le remonterait
	var sure := pl.pos2()
	pl.stop_path()
	pl.global_position = Vector3(-9.0, main.data.height(-9.0, -7.5), -7.5)
	await wait(func(): return pl.locked, 4.0)
	await pause(0.9)
	await shot("ciel_nuage_secours")
	await check("un petit nuage nous remonte", await wait(func(): return playing() and not pl.locked and pl.pos2().distance_to(sure) < 1.5, 8.0))
	await pause(0.6)
	await shot("ciel_remonte")


func e_soleils() -> void:
	## Trois petits soleils, chacun son caractère, puis l'offrande et le Grand Soleil.
	if not Nuages.here():
		return
	await wait(playing, 6.0)
	Jeu.add_item("coton_nuage", 40, true)
	Jeu.add_item("goutte_arc", 12, true)
	await _at(_sky_act("soleil", "soleil_1"))
	await shot("ciel_soleil_dort")
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await talk_through(["Oui"])
	await pause(2.0)
	await shot("ciel_soleil_leve")
	await talk_through()
	await check("Grasse Matinee est debout", await wait(func(): return Nuages.up("soleil_1") and playing(), 20.0))
	await _at(_sky_act("soleil", "soleil_2"))
	await act()
	await wait(func(): return main.box.is_open(), 5.0)
	await talk_through(["Oui"])
	await talk_through()
	await check("Petit Gouter est debout", await wait(func(): return Nuages.up("soleil_2") and playing(), 20.0))
	await _at(_sky_act("soleil", "soleil_3"))
	for g: String in ["wave", "happy", "clap"]:
		main.clouds.gesture_done(g)
		await pause(0.7)
	await wait(func(): return main.box.is_open(), 14.0)
	await talk_through()
	await check("Veilleuse est debout", await wait(func(): return Nuages.up("soleil_3") and playing(), 20.0) and Nuages.awake() == 3)
	# l'offrande
	for k: String in Nuages.OFFRANDE:
		Jeu.add_item(k, int(Nuages.OFFRANDE[k]) + 2, true)
	await _at(_sky_act("coeur"))
	await act()
	if not await check("le Grand Soleil dit ce qu'il lui faut", await wait(func(): return main.panel is OffrandePanel, 5.0)):
		return
	await pause(0.5)
	await shot("ciel_offrande")
	for t: Tuile in main.panel.find_children("*", "Tuile", true, false):
		if is_instance_valid(t) and main.panel is OffrandePanel:
			await press_node(t)
			await pause(0.25)
	await check("tout est donne", Nuages.offering_done())
	await wait(func(): return Nuages.lit(), 6.0)
	await pause(7.5)
	await shot("ciel_grand_soleil")
	await wait(func(): return main.box.is_open(), 30.0)
	await talk_through()
	await check("le Grand Soleil est leve, et donne une graine", await wait(playing, 10.0) and Nuages.lit() and Jeu.total("graine_lumiere") == 1)
	await view(Vector2(0, 21.0), 0.0, 15.0, 0.26)
	await shot("ciel_eveille")
	# de l'autre côté du Grand Soleil, la caméra passe au-dessus de lui, jamais à travers
	var c := main.data.layout.lieux.coeur as Array
	await view(Vector2(float(c[0]), float(c[1]) - 7.0), 0.0, 9.0, 0.36)
	await pause(1.6)
	await shot("ciel_derriere_le_soleil")
	var eye := main.cam.cam.global_position
	await check("la camera ne passe pas a travers le Grand Soleil", not main.batiments.others.any(func(m: Dictionary) -> bool: return Batiments.holds(m, eye, 0.1)) or main.batiments.degage.gone(main.clouds.decor.heart.node) >= 1.0)
	await check("et sa couronne ne cache pas le joueur", main.batiments.degage.gone(main.clouds.decor.heart.node) >= 1.0)
	await view(Vector2(float(c[0]), float(c[1]) + 6.0), 0.0, CameraRig.WALK, 0.40)
	await pause(1.0)
	await check("vu de devant, il est la tout entier", main.batiments.degage.gone(main.clouds.decor.heart.node) <= 0.0)


func e_baleineau() -> void:
	## La nuit, des marches de brume mènent à l'îlot oublié : quelqu'un de tout petit y joue à cache-cache.
	if not Nuages.here():
		return
	await wait(playing, 6.0)
	var nid: Array = main.data.layout.lieux.nid
	var goal := Vector2(nid[0], nid[1])
	var from := Vector2(main.walk.nearest_free(Vector2(-38.0, -4.0)))
	Clock.hour = 12.0
	main.player.teleport(from, Vector2(0, -1))
	await pause(1.0)
	await check("le jour, aucun chemin n'y mene", not main.walk.connected(from, goal))
	Clock.hour = 22.0
	await pause(2.5)
	await check("la nuit, on peut y aller a pied", main.walk.connected(from, goal))
	await view(Vector2(main.walk.nearest_free(Vector2(-37.6, -8.0))), 0.0, 10.0, 0.28)
	await shot("ciel_marches")
	var fil := _sky_act("fil")
	if await check("des fils de lumiere descendent", fil != null):
		await _at(fil, 0.6)
		await act()
		await pause(0.6)
		await check("un fil de plus", Guide._stat("fils_ciel") == 1)
	main.player.teleport(from, Vector2(0, -1))
	await pause(0.3)
	await check("on y arrive en marchant", await go_near(goal + Vector2(0.4, 1.4), 2.2, 60.0))
	await wait(func(): return Guide._stat("ilot_oublie") > 0, 3.0)
	await check("l'ilot oublie est trouve", Guide._stat("ilot_oublie") == 1)
	await shot("ciel_nid")
	var tries := 0
	while tries < 8 and main.clouds._hide < 4 and await wait(func(): return main.clouds._calf != null and main.clouds._calf.enabled, 6.0):
		tries += 1
		var i := main.clouds._calf
		var had := main.clouds._hide
		await go_near(Vector2(i.pos.x, i.pos.z), 1.2, 10.0)
		main.player.stop_path()
		main.player.face_toward(i.pos)
		var seen := await wait(func(): return main.current == i, 2.0)
		await act()
		await wait(func(): return main.clouds._hide > had, 2.0)
		if main.clouds._hide == had:
			print("[parcours] autre chose a attraper juste a cote (%s)" % seen)       # un insecte s'est posé là : on l'attrape, puis on recommence
			await wait(func(): return not main._busy, 6.0)
	await check("trouve quatre fois, en %d appuis" % tries, main.clouds._hide == 4)
	await pause(4.0)
	await shot("ciel_grande_baleine")
	if await check("il choisit de rester", await wait(func(): return main.panel is CompagnonPanel, 20.0)):
		await pause(0.5)
		await shot("ciel_baleineau_nom")
		await press_icon("fermer")
	await check("un baleineau de plus dans la famille", await wait(func(): return Compagnons.all().any(func(p: Dictionary) -> bool: return p.e == "baleineau"), 6.0) and Jeu.flag("baleineau"))
	await wait(playing, 12.0)
	await pause(2.0)
	await shot("ciel_baleineau")


func e_graine() -> void:
	## De retour : la graine a germé, on la plante, et elle grandit deux nuits de suite.
	var above := Nuages.here()
	if above:
		Jeu.store("graine_lumiere", 1)         # comme si le sac avait été plein au moment du cadeau : elle attend dans la réserve, et doit germer aussi
		# par le même train : on s'assied, il s'en va par le ciel, et l'on descend à la gare
		main.clouds.leave()
		await check("au retour aussi, on monte dans le train", await wait(func(): return main.player.sitting, 12.0))
		await pause(1.6)
		await shot("train_retour")
	if not await check("retour sur l'ile", await wait(func(): return not Jeu.away() and playing(), 90.0)):
		return
	await check("on descend a la gare", not above or main.player.pos2().distance_to(main.batiments.threshold("gare")) < 2.5)
	if Jeu.total("graine_lumiere") == 0 and Jeu.in_stock("pousse_lumiere") == 0:
		Jeu.add_item("graine_lumiere", 1, true)
		main.clouds.at_home()
	await check("la graine a germe dans la poche", await wait(func(): return Jeu.in_stock("pousse_lumiere") == 1 and Jeu.total("graine_lumiere") == 0, 6.0))
	Clock.hour = 11.0
	var at := main.board._free("arbre_lumiere", main.batiments.threshold("maison"))
	Jeu.stock.erase("pousse_lumiere")
	var id: String = main.outside.add({"i": "pousse_lumiere", "x": snappedf(at.x, 0.01), "z": snappedf(at.y, 0.01), "r": 0.0, "v": 0})
	main.walk.rebuild_area(at, 3.0)
	await check("la pousse est plantee", await wait(func(): return Guide.store().has("planter_lumiere"), 6.0))
	await view(at + Vector2(0.6, 2.2), 0.0, 6.0, 0.30)
	await shot("lumiere_pousse")
	for age: String in ["jeune_lumiere", "arbre_lumiere"]:
		Clock.rest()
		await pause(1.0)
		await check("un tour plus tard : %s" % age, Jeu.monde.poses.has(id) and Jeu.monde.poses[id].i == age and await wait(func(): return Guide.store().has(age), 6.0))
		Clock.hour = 22.0
		await view(at + Vector2(0.8, 4.4), 0.0, 9.0, 0.24)
		await shot("lumiere_" + age)
		Clock.hour = 11.0


func e_belle_nuit() -> void:
	## Les invitations, le buffet, et la dernière fête, générique compris.
	await wait(playing, 8.0)
	var id := Nuages.tree_of_light()
	if not await check("l'arbre de lumiere est la", id != ""):
		return
	var o: Dictionary = Jeu.monde.poses[id]
	var i: Interactable = main.outside._acts[id].filter(func(x: Interactable) -> bool: return x.kind == "grande_nuit")[0]
	for k in 3:                          # une trouvaille tombée tout près passe avant l'arbre : on la ramasse, et l'on recommence
		await _at(i, 1.3)
		await act()
		if await wait(func(): return main.panel is FinalePanel, 4.0):
			break
		await wait(playing, 6.0)
	if not await check("l'arbre ouvre sa page", main.panel is FinalePanel):
		return
	await pause(0.5)
	await shot("belle_nuit_page")
	var row := func(k: int) -> Tuile: return main.panel.find_children("*", "Tuile", true, false)[k]
	await press_node(row.call(0))
	await pause(0.4)
	await check("les invitations sont parties, on repond par lettre", Finale.invited() and Jeu.state.courrier.any(func(c: Dictionary) -> bool: return c.de == "azur"))
	var plats := Db.items.keys().filter(func(x: String) -> bool: return Db.items[x].type == "plat").slice(0, Finale.PLATS)
	for p: String in plats:
		Jeu.add_item(p, 1, true)
	await wait(func(): return row.call(1).on, 3.0)       # la page regarde ce que l'on a deux fois par seconde
	for k in Finale.PLATS:
		await press_node(row.call(1))
		await pause(0.25)
	await check("cinq plats sur la table", Finale.dishes().size() == Finale.PLATS and Finale.ready_())
	await shot("belle_nuit_prete")
	await shut()
	Clock.hour = 21.0
	for k in 3:
		await _at(i, 1.3)
		await act()
		if await wait(func(): return main.panel is FinalePanel, 4.0):
			break
		print("[parcours] la page ne s'ouvre pas : propose %s, mode %d, occupe %s" % ["%s « %s »" % [main.current.kind, main.current.label] if main.current else "rien", main.mode, main._busy])
		await shot("belle_nuit_page_absente")
		if main.mode == Main.Mode.DIALOGUE:
			await talk_through([], 8)
		await wait(playing, 6.0)
	if not await check("la page de la fete se rouvre le soir", main.panel is FinalePanel):
		return
	await pause(0.4)
	await press_node(row.call(2))
	await check("la fete commence", await wait(func(): return main.finale.playing and is_instance_valid(main.finale.ui) and main.voile.is_open(), 40.0))
	await pause(3.0)
	await shot("belle_nuit_titre")
	await pause(9.0)
	await shot("belle_nuit_aubin")
	await pause(30.0)
	await shot("belle_nuit_danse")
	await pause(14.0)
	await shot("belle_nuit_generique")
	await check("%d invites autour de l'arbre" % main.finale._cast.size(), main.finale._cast.size() >= mini(8, Finale.guests().size()))
	await press_text("Passer")
	await check("la fete se termine, et l'on rejoue", await wait(func(): return not main.finale.playing and playing(), 30.0))
	await check("le nuage est a nous", "nuage" in Vehicules.owned() and Vehicules.current() == "nuage")
	await check("la derniere etape est cochee", await wait(func(): return Guide.store().has("grande_nuit"), 8.0))
	await check("plus personne d'invisible", main.folk.all.values().all(func(v: Villager) -> bool: return v.is_processing()))
	Clock.hour = 12.0
	await pause(1.0)
	main.wheels.toggle()
	await pause(0.6)
	await check("on monte sur le nuage", main.wheels.riding() and main.player.hovers())
	await shot("nuage_chevauche")
	main.wheels.step_off()
	await check("et l'on en descend", not main.wheels.riding())


# --- le petit bateau ---------------------------------------------------------------------------------------------------------

func sail_to(p: Vector2, r := 2.5, timeout := 70.0) -> bool:
	## Tient la barre comme un joueur : le joystick vise l'endroit voulu, d'où que regarde la caméra.
	var t := 0.0
	while t < timeout and main.player.pos2().distance_to(p) > r and main.player.floats():
		var d := (p - main.player.pos2()).normalized()
		var f := main.cam.forward2()
		main.hud.stick = Vector2(d.dot(Vector2(-f.y, f.x)), -d.dot(f))
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.1)
	main.hud.stick = Vector2.ZERO
	return main.player.pos2().distance_to(p) <= r + 0.6


func steady() -> void:
	## Le bouton garde un instant l'action d'avant, pour le doigt déjà parti (Main._aim) : ici, on attend qu'il soit bien posé.
	var end := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() - int(main._offered[1]) < 320 and Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _giants_pass() -> void:
	## Les trois géants : on les fait venir l'un après l'autre, on les regarde, et l'on en pêche un.
	var f := main.fishing
	Settings.set_v("easy", true)
	for id: String in Peche.GEANTS:
		var s := f._add_giant(id, main.player.pos2() + main.player.dir * 11.0)
		await check("%s monte du fond" % id, await wait(func(): return float(s.k) >= 1.0, 6.0) and f.giant() == s and s.node.position.y > -0.9)
		await check("%s est tout pres, et bien visible" % id, await wait(func(): return s.p.distance_to(main.player.pos2()) < 9.0, 20.0) and float(s.mat.get_shader_parameter("force")) > 0.95 and id in Peche.sighted())
		await wait(func(): return main.news.get_child_count() == 0 or true, 0.1)
		await pause(1.5)
		await shot("mer_geant_" + id.trim_prefix("p_"))
		if id == "p_requin_baleine":
			await wait(func(): return main.current != null and main.current.kind == "eau_peche", 5.0)
			await steady()
			await act()
			await check("la ligne tombe pres de lui, il s'approche", await wait(func(): return f.step == Peche.Etape.ATTENTE and f._lure == s, 8.0))
			await check("il mord", await wait(func(): return f.step in [Peche.Etape.TOUCHE, Peche.Etape.REMONTE], 30.0))
			await shot("mer_geant_mord")
			# sans la pêche facile : on tient la ligne, et on relâche quand elle rougit ou quand il tire
			Settings.set_v("easy", false)
			var mid := get_viewport().get_visible_rect().size * 0.5
			touch(mid, true)
			await wait(func(): return f.step == Peche.Etape.REMONTE, 2.0)
			var down := [true]
			var fight := func() -> bool:
				if f.step != Peche.Etape.REMONTE:
					return true
				var want: bool = f.tension < (0.40 if not down[0] else (0.76 if f._pull <= 0.0 else 0.50))
				if want != down[0]:
					down[0] = want
					touch(mid, want)
				return false
			await wait(fight, 3.0)
			await shot("mer_geant_combat")
			await wait(fight, 60.0)
			touch(mid, false)
			await check("on le remonte, sans aide", await wait(func(): return Jeu.count(id) == 1 or main.mode == Main.Mode.CINEMATIQUE and f.step == Peche.Etape.FIN, 6.0) and int(Jeu.state.stats.get("geants_peches", 0)) == 1)
			Settings.set_v("easy", true)
			await pause(1.2)
			await shot("mer_geant_prise")
			await wait(playing, 20.0)
			await check("il est dans le sac et au carnet", Jeu.count(id) == 1 and int(Jeu.state.stats.get("geants_peches", 0)) == 1)
		else:
			s.gone = true
			await check("%s replonge" % id, await wait(func(): return not is_instance_valid(s.node), 12.0))
	Settings.set_v("easy", false)


func e_sifflet() -> void:
	## Le bateau reste où on l'a laissé ; de loin, on le siffle, et il vient tout seul au port.
	var S := main.sea
	Vehicules.store().a[Navigation.ID] = 0
	var pier: Vector2 = main.places.pier
	var spot := Vector2.INF
	for x in range(-76, -30, 3):
		for z in range(-30, 40, 5):
			if spot == Vector2.INF and Navigation.deep(main.walk, Vector2(x, z), 1.4) and not Navigation.deep(main.walk, Vector2(x + 7, z)):
				spot = Vector2(x, z)
	Navigation.store().ou = [spot.x, spot.y, 0.6]
	S._moor()
	main.player.teleport(Vector2(2.0, 6.0), Vector2(0, 1))
	await pause(1.2)
	await check("le bateau reste ou on l'a laisse (%s)" % spot, S.where()[0] == spot and is_instance_valid(S._boat) and Vector2(S._boat.position.x, S._boat.position.z).distance_to(spot) < 0.1)
	main.save()
	await check("et la partie s'en souvient", Jeu.state.mer.ou.size() == 3)
	await check("de loin, le bouton du sifflet apparait", await wait(func(): return main.hud._call.is_visible_in_tree(), 4.0))
	await shot("sifflet_bouton")
	await press_node(main.hud._call)
	await check("il prend la mer tout seul", await wait(func(): return not S._way.is_empty(), 8.0))
	var dry := 0
	for k in range(1, S._way.size() - 1):
		dry += 0 if Navigation.deep(main.walk, S._way[k], 0.5) else 1
	await check("sans jamais passer sur la terre (%d points, %d au sec)" % [S._way.size(), dry], dry == 0)
	main.player.teleport(Vector2(pier.x, pier.y + 3.0), Vector2(0, 1))
	await pause(4.0)
	await shot("sifflet_arrive")
	await check("il se range au port", await wait(func(): return S._way.is_empty(), 40.0) and Jeu.state.mer.ou.is_empty() and Vector2(S._boat.position.x, S._boat.position.z).distance_to(Vector2(pier.x - 1.9, pier.y + 10.8)) < 0.3)
	await pause(0.6)
	await check("et le bouton s'en va", not main.hud._call.visible)
	await shot("sifflet_port")


func _float_at(p: Vector2, face: Vector2) -> void:
	## Porte le bateau ailleurs en mer, sans faire tout le trajet.
	main.player.global_position = Vector3(p.x, 0.0, p.y)
	main.player.dir = face.normalized()
	main.player.rotation.y = atan2(main.player.dir.x, main.player.dir.y)
	main.player._roll = 0.0
	main.cam.snap()
	await pause(0.4)


func _go_ashore(id: String) -> bool:
	## Arrive au large d'un îlot, s'en approche à la barre, s'arrête et débarque.
	var c := Large.center(id)
	var S := main.sea
	var out: Array = S._berth(id)
	var from := Vector2(out[0], out[1])
	await _float_at(c + (from - c).normalized() * (from.distance_to(c) + 6.0), c - from)
	await sail_to(from, 0.8, 25.0)
	var ok_ := await wait(func(): return S._land.enabled and main.current == S._land, 6.0)
	if not ok_:
		# l'endroit de mouillage est un peu loin de la grève : on s'approche encore, doucement
		await sail_to(c, from.distance_to(c) - 2.0, 6.0)
		ok_ = await wait(func(): return S._land.enabled and main.current == S._land, 6.0)
	if not ok_:
		return false
	await steady()
	await act()
	return await wait(func(): return playing() and not main.player.floats() and S.islet() == id, 12.0)


func _back_aboard() -> bool:
	var S := main.sea
	var b := Vector2(S._boat.position.x, S._boat.position.z)
	var at := Vector2.INF
	for r: float in [1.6, 2.2, 2.8, 3.4, 4.0]:
		for k in 24:
			var q := b + Vector2.from_angle(k * TAU / 24.0) * r
			if at == Vector2.INF and not main.walk.blocked(q, 0.22) and main.walk.height(q.x, q.y) > 0.05:
				at = q
	main.player.teleport(at, (b - at).normalized())
	await pause(0.5)                     # le bouton montrait encore ce que l'on avait sous la main avant
	if not await wait(func(): return main.current == S._boat_i or main.current != null and main.current.extra.any(func(x: Array) -> bool: return x[0] == "bateau"), 4.0):
		return false
	await steady()
	if main.current == S._boat_i:
		await act()
	else:
		await press_text("Prendre la mer")
	return await wait(func(): return main.player.floats() and playing(), 10.0)


func e_mer() -> void:
	## Le petit bateau : l'acheter, prendre la barre, pêcher au large, sonner les huit bouées, visiter les cinq îlots, rentrer.
	await wait(playing, 8.0)
	var S := main.sea
	var P := Large.plan()
	Jeu.state.eclats = Jeu.threshold(13) + 5
	Jeu.state.songes = 500
	Jeu.set_flag("rencontre_neree")
	Settings.set_v("easy", false)
	Clock.hour = 10.0
	main.day.apply(10.0)
	var pier := Vector2(main.places.pier.x, main.places.pier.y)
	await check("il attend au bout du ponton, avec sa pancarte", is_instance_valid(S._boat) and is_instance_valid(S._sign) and S._boat_i.enabled)
	main.player.teleport(pier + Vector2(-0.2, 8.0), Vector2(-0.5, 1))
	main.cam.yaw = 0.5
	main.cam.snap()
	await pause(0.8)
	await check("on peut le regarder de pres", await wait(func(): return main.current != null and main.current.kind in ["bateau", "eau_peche", "assise"], 4.0))
	await shot("mer_ponton")
	main._act(S._boat_i)
	await check("trop tot : Neree le garde", await wait(func(): return main.box.is_open(), 5.0))
	await talk_through([], 4)
	Jeu.state.eclats = Jeu.threshold(14) + 5
	await wait(playing, 8.0)
	main._act(S._boat_i)
	await check("au niveau 14, on peut l'acheter", await wait(func(): return main.panel is BateauPanel, 5.0))
	await pause(0.5)
	await shot("mer_prix")
	await check("sans de quoi payer, on dit ce qu'il manque", Navigation.why_not().begins_with("Il manque"))
	for id: String in Navigation.fiche().mat:
		Jeu.add_item(id, int(Navigation.fiche().mat[id]), true)
	Jeu.state.songes = int(Navigation.fiche().prix) + 700
	main.panel.choose("1")
	await pause(0.3)
	await press_text("Acheter")
	await check("il est a nous, et tout est paye", Navigation.owned() and int(Jeu.state.songes) == 700 and Jeu.total("minerai") == 0 and Vehicules.color_of("bateau") == 1)
	await pause(0.4)
	await shot("mer_achete")
	main.panel.show_tab("carnet")
	await pause(0.4)
	await shot("mer_carnet_vide")
	await check("le carnet montre six ilots, huit poissons et trois geants a trouver", main.panel.entries("carnet").size() == 17)
	main.panel.close()
	await wait(playing, 5.0)
	# prendre la mer
	main.player.teleport(pier + Vector2(-0.2, 9.2), Vector2(-1, 0.3))
	await wait(func(): return main.fishing._shadows.filter(func(q: Dictionary) -> bool: return not q.gone).size() >= 4, 12.0)
	await check("« Prendre la mer »", await wait(func(): return main.current == S._boat_i and S._boat_i.label == "Prendre la mer", 5.0))
	var around: Array = main.fishing._shadows.filter(func(q: Dictionary) -> bool: return not q.gone and q.p.distance_to(main.player.pos2()) < 14.0).map(func(q: Dictionary) -> int: return q.node.get_instance_id())
	await steady()
	await act()
	await check("a bord", await wait(func(): return main.player.floats() and playing(), 8.0))
	await pause(0.5)
	await check("les poissons d'a cote sont restes (%d)" % around.size(), around.size() > 0 and around.all(func(n: int) -> bool: return is_instance_id_valid(n)))
	await pause(1.2)
	await shot("mer_a_bord")
	await check("le bouton du velo laisse la place", not main.hud._ride.visible)
	var buoy: Array = P.bouees[0]
	var clear_ := await sail_to(Vector2(buoy[0], buoy[1]), 3.0, 40.0)
	await check("on file jusqu'a la premiere bouee, et elle sonne", clear_ and S._rung.has(0))
	await shot("mer_bouee")
	await check("le chemin en mer est compte (%d m)" % int(Jeu.state.stats.get("mer", 0)), int(Jeu.state.stats.get("mer", 0)) >= 10)
	# on ne monte pas sur la plage : la coque glisse le long du bord
	await _float_at(Vector2(18.0, 50.0), Vector2(0, -1))
	await drive(Vector2(0, -1), 0.1)
	await sail_to(Vector2(18.0, 20.0), 1.0, 9.0)
	await check("la plage arrete le bateau, sans l'echouer (%.1f)" % main.player.pos2().y, Navigation.deep(main.walk, main.player.pos2(), 0.6) and main.player.pos2().y > 34.0)
	# la mer a une fin
	await _float_at(Vector2(98.0, 10.0), Vector2(1, 0))
	await sail_to(Vector2(130.0, 10.0), 1.0, 6.0)
	await check("au-dela, c'est l'ocean : on ne s'y perd pas (%.0f)" % main.player.pos2().x, main.player.pos2().x <= float(P.large.x) + 0.1)
	# pêcher au large
	await _float_at(Vector2(72.0, 40.0), Vector2(1, 0.4))
	main.cam.yaw = 0.7
	main.cam.snap()
	await check("arrete au large : « Pecher »", await wait(func(): return main.current != null and main.current.kind == "eau_peche", 5.0) and Navigation.offshore(main.walk, main.player.pos2()))
	await wait(func(): return main.fishing._shadows.any(func(s: Dictionary) -> bool: return s.kind == "large"), 6.0)
	await check("d'autres ombres nagent ici", main.fishing._shadows.any(func(s: Dictionary) -> bool: return s.kind == "large" and "large" in Db.items[s.id].eaux))
	await _giants_pass()
	main.fishing.lucky = "p_manta"
	await steady()
	await act()
	await check("la ligne est a l'eau", await wait(func(): return main.fishing.step == Peche.Etape.ATTENTE, 6.0))
	await pause(0.8)
	await shot("mer_peche")
	await check("ca mord", await wait(func(): return main.fishing.step == Peche.Etape.TOUCHE, 25.0))
	var mid := get_viewport().get_visible_rect().size * 0.5
	touch(mid, true)
	await wait(func(): return main.fishing.step == Peche.Etape.REMONTE, 2.0)
	var down := [true]
	await wait(func():
		if main.fishing.step != Peche.Etape.REMONTE:
			return true
		var want: bool = main.fishing.tension < (0.40 if not down[0] else 0.72)
		if want != down[0]:
			down[0] = want
			touch(mid, want)
		return false, 60.0)
	touch(mid, false)
	await pause(1.0)
	await shot("mer_prise")
	await wait(playing, 12.0)
	main.fishing.lucky = ""
	await check("une raie manta, comptee comme poisson du large", Jeu.count("p_manta") == 1 and int(Jeu.state.stats.get("peche_large", 0)) == 2 and Navigation.species() == 1)
	await check("et l'on s'est rassis", not main.player.ride.busy and main.player.floats())
	# le tour de l'île
	for k in range(1, P.bouees.size()):
		var q := Vector2(P.bouees[k][0], P.bouees[k][1])
		await _float_at(q + Vector2(0, 7.5), Vector2(0, -1))
		await sail_to(q, 4.5, 12.0)
		await wait(func(): return S._rung.has(k) or S._rung.is_empty(), 2.0)
		if k == 3:
			S._run += 61.0
	await check("huit cloches : le tour est fait", int(Jeu.state.stats.get("tours_mer", 0)) == 1 and float(Navigation.store().record) > 60.0)
	await wait(func(): return main.news.busy(), 6.0)
	await pause(0.4)
	await shot("mer_tour")
	# une bouteille
	await check("trois bouteilles flottent", S._bottles.size() == Navigation.BOUTEILLES)
	var bk: int = S._bottles.keys()[0]
	var bp: Vector2 = S._bottles[bk]
	var side := Vector2.ZERO
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		if side == Vector2.ZERO and Navigation.deep(main.walk, bp + d * 6.0, 1.2) and Navigation.deep(main.walk, bp + d * 3.0, 1.2):
			side = d
	await _float_at(bp + side * 6.0, -side)
	await shot("mer_bouteille")
	for turn in 3:                       # la houle la pousse : on y revient
		if S._bottles.has(bk):
			await sail_to(S._bottles[bk], 0.9, 12.0)
			await wait(func(): return not S._bottles.has(bk), 2.0)
	await check("repechee, et son message lu", int(Jeu.state.stats.get("bouteilles", 0)) == 1 and not S._bottles.has(bk))
	main.sea.decor.dolphins(main.player.pos2(), main.player.dir)
	await check("des dauphins", await wait(func(): return S.decor._dolphins.any(func(s: Dictionary) -> bool: return s.up), 6.0))
	await pause(0.45)
	await shot("mer_dauphins")
	# en mer, la partie s'enregistre au ponton
	main.save()
	await check("enregistre en mer : on reprendra au ponton", Vector2(Jeu.state.pos[0], Jeu.state.pos[1]).distance_to(S.shore_pos()) < 0.1)
	# les palmiers
	await check("on accoste chez les palmiers", await _go_ashore("palmiers"))
	await pause(0.8)
	await shot("mer_palmiers")
	await check("l'ilot est ecrit dans le carnet", int(Jeu.state.stats.get("ilot_palmiers", 0)) == 1 and Navigation.found() == 1 and Navigation.store().ou.size() == 3)
	var palm := _any_kind("cocotier")
	var nuts := _nuts()
	await _stand_at(palm, 1.0)
	main._act(palm)
	await check("un palmier secoue : deux noix tombent", await wait(func(): return _nuts() == nuts + 2, 6.0))
	var shell := _any_kind("greve")
	var what: String = shell.data.objet
	var had := Jeu.count(what)
	main._act(shell)
	await check("un tresor de greve dans le sac (%s)" % what, await wait(func(): return Jeu.count(what) == had + 1, 5.0))
	await check("on remonte a bord", await _back_aboard())
	# le phare
	await check("on accoste au phare", await _go_ashore("phare"))
	await wait(playing, 6.0)
	var door := _any_kind("phare")
	await _stand_at(door, 1.2)
	main._act(door)
	await check("il manque du verre poli", await wait(func(): return main.box.is_open(), 5.0))
	await talk_through([], 5)
	var glass := Jeu.total("verre_poli")               # la bouteille en contenait peut-être un
	Jeu.add_item("verre_poli", Navigation.VERRES, true)
	Jeu.store("verre_poli", 3)                         # une partie dans la réserve : elle compte aussi
	Clock.hour = 21.4
	main.day.apply(21.4)
	await wait(playing, 6.0)
	main._act(door)
	await talk_through(["Réparer la lampe"], 4)
	await check("la lampe se rallume", await wait(func(): return Navigation.lit(), 10.0))
	await pause(1.6)
	await shot("mer_phare")
	await wait(playing, 15.0)
	await check("la veilleuse rejoint la reserve", Jeu.in_stock("veilleuse_phare") == 1 and Jeu.total("verre_poli") == glass)
	await wait(func(): return not main.news.busy(), 12.0)
	main._act(door)
	await talk_through(["Monter"], 3)
	await check("tout en haut", await wait(func(): return not main.player.visible, 6.0))
	await pause(1.8)
	await shot("mer_la_haut")
	await wait(playing, 40.0)
	await check("redescendu", main.player.visible)
	Clock.hour = 10.5
	main.day.apply(10.5)
	await check("on remonte a bord, au phare", await _back_aboard())
	# Mamie Écaille
	await check("on accoste sur un ilot qui respire", await _go_ashore("tortue"))
	await wait(playing, 6.0)
	await wait(func(): return not main.news.busy(), 12.0)
	var head := _any_kind("mamie")
	await _stand_at(head, 1.0)
	main._act(head)
	await wait(func(): return main.box.is_open(), 6.0)
	await pause(1.2)
	await shot("mer_mamie")
	await talk_through([], 8)
	await check("elle nous a parle, et offert un tabouret", await wait(func(): return int(Jeu.state.stats.get("mamie", 0)) == 1, 5.0) and Jeu.in_stock("tabouret_tortue") == 1)
	await wait(playing, 6.0)
	await check("on remonte a bord, pres de Mamie", await _back_aboard())
	# l'épave
	await check("on accoste a l'epave", await _go_ashore("epave"))
	await wait(playing, 6.0)
	await wait(func(): return not main.news.busy(), 12.0)
	var chest := _any_kind("coffre_epave")
	await _stand_at(chest, 1.1)
	await shot("mer_epave")
	var purse := int(Jeu.state.songes)
	main._act(chest)
	await check("le coffre s'ouvre une fois par jour", await wait(func(): return int(Jeu.state.songes) > purse, 5.0) and int(Navigation.store().coffre) == Clock.today() and Jeu.in_stock("maquette_bateau") == 1)
	await wait(func(): return not main.news.busy(), 12.0)
	await wait(playing, 6.0)
	main._act(chest)
	await check("vide jusqu'a demain", await wait(func(): return main.box.is_open(), 5.0))
	await talk_through([], 4)
	await wait(playing, 6.0)
	await check("on remonte a bord, a l'epave", await _back_aboard())
	# les macareux
	await check("on accoste chez les macareux", await _go_ashore("macareux"))
	await wait(playing, 6.0)
	await wait(func(): return not main.news.busy(), 12.0)
	await pause(0.5)
	await shot("mer_macareux")
	Jeu.add_item("p_sardine", 1, true)
	var birds := _any_kind("macareux")
	main._act(birds)
	await talk_through(["Bon appétit"], 3)
	await check("un poisson contre trois plumes", await wait(func(): return Jeu.count("plume_macareux") >= 3, 6.0) and Jeu.count("p_sardine") == 0)
	await check("cinq ilots sur six", Navigation.found() == 5)
	await wait(playing, 6.0)
	# la carte marine et le carnet
	main._open_map()
	await wait(func(): return main.panel is CartePanel, 5.0)
	await pause(0.6)
	await check("la carte marine s'ouvre toute seule en mer", main.panel.marine and main.panel.sea.size() >= 6)
	await shot("mer_carte")
	await press_text("L'île")
	await pause(0.4)
	await check("et l'on revient a l'ile", not main.panel.marine)
	await shot("mer_carte_ile")
	main.panel.close()
	await wait(playing, 6.0)
	main._open_panel(BateauPanel.new("carnet"))
	await pause(0.7)
	await shot("mer_carnet")
	main.panel.close()
	await wait(playing, 6.0)
	# retour au ponton
	await check("on repart", await _back_aboard())
	await _float_at(pier + Vector2(-5.5, 15.0), Vector2(0.4, -1))
	await sail_to(pier + Vector2(-2.6, 10.4), 0.9, 15.0)
	await check("« Amarrer au ponton »", await wait(func(): return S._land.enabled and S._land.label == "Amarrer au ponton", 6.0))
	await steady()
	await act()
	await check("de retour sur les planches", await wait(func(): return playing() and not main.player.floats() and main.player.pos2().distance_to(S.shore_pos()) < 6.0, 10.0))
	await check("le bateau est a sa place", Navigation.store().ou.is_empty() and is_instance_valid(S._boat) and not is_instance_valid(S._sign))
	await pause(0.6)
	await shot("mer_retour")
	await check("le chapitre avance", Guide.store().has("bateau") and Guide.store().has("tour_ile") and Guide.store().has("vieux_phare"))
	await check("toutes les autres actions repondent de nouveau", main.inter.only.is_empty())


func _nuts() -> int:
	## Noix de coco par terre, autour du joueur.
	return main.inter._cells.values().reduce(func(n: int, c: Array) -> int: return n + c.filter(func(i: Interactable) -> bool: return i.enabled and i.kind == "objet" and String(i.data.get("id", "")) == "noix_coco" and Vector2(i.pos.x, i.pos.z).distance_to(main.player.pos2()) < 12.0).size(), 0)


func _defi_robot(g: CourseMousse) -> Callable:
	## Un coureur prudent : il vise le bloc suivant, attend son tour et saute au bord.
	var seen := {"n": 0, "chutes": 0, "repos": 0.0}
	return func() -> Array:
		var sol: SolMousse = g.lieu.sol
		var p := g.rel()
		if g.falls != int(seen.chutes):
			# tombé : il repart un peu plus tard, jamais au même instant, sinon il retombe sans fin au même endroit
			seen.chutes = g.falls
			seen.repos = g.t + randf_range(0.0, 0.5 + 0.35 * minf(g.falls, 6.0))
		if g.t < float(seen.repos) and g.ground >= 0:
			return [Vector2.ZERO, false]
		if g.touched != 0 or g.ground >= 0:
			seen.n = g.touched if g.ground < 0 else g.ground
		if g.ground < 0:
			# en l'air : il vise le milieu du bloc suivant, et s'arrête dessus
			var n := mini(int(seen.n) + 1, sol.blocs.size() - 1)
			var c := Vector2(sol.blocs[n].p.x + sol.blocs[n].d.x + sol.blocs[n].v.x * 0.25, minf(sol.blocs[n].p.z + sol.blocs[n].h.z - 0.55, sol.blocs[int(seen.n)].p.z - sol.blocs[int(seen.n)].h.z - 0.6))
			if sol.blocs[int(seen.n)].get("rond", false) and p.y > sol.blocs[int(seen.n)].p.z - sol.blocs[int(seen.n)].h.z + 0.3:
				return [seen.get("dir", Vector2(0, -1)), false]
			return [Vector2(clampf((c.x - p.x) * 2.0, -1, 1), clampf((c.y - p.y) * 1.8, -1, 0.5)).limit_length(1.0), false]
		seen.n = g.ground
		var b: Dictionary = sol.blocs[g.ground]
		var edge: float = b.p.z - (sqrt(maxf(0.0, float(b.h.x) ** 2 - (p.x - float(b.p.x)) ** 2)) if b.get("rond", false) else float(b.h.z))
		var n := mini(g.ground + 1, sol.blocs.size() - 1)
		var t: Dictionary = sol.blocs[n]
		var tx: float = t.p.x + t.d.x
		var gap: float = edge - (t.p.z + t.h.z)
		var dir := Vector2(clampf((tx - p.x) * 1.4, -1, 1) * clampf(1.0 - (p.y - edge) / 4.0, 0.25, 1.0), -1.0)
		if b.get("rond", false) or b.g == "poutre" or b.g == "tapis":
			dir.x = clampf(-p.x * 2.0, -1, 1) if b.g == "poutre" else dir.x
		for o: Dictionary in g.lieu.trace.objets:
			if o.k == "pendule" and o.p.z < p.y and p.y - o.p.z < 1.9 and p.y - o.p.z > 0.9 and (absf(LieuParcours.swing(o, g.lieu.t + 0.35)) < 0.42 or absf(LieuParcours.swing(o, g.lieu.t + 0.6)) < 0.42):
				return [Vector2(clampf(-p.x * 2.0, -1, 1), 0.0), false]
			if o.k == "boule":
				var c := LieuParcours.ball(o, g.lieu.t)
				if c.z < p.y and p.y - c.z < 2.0 and absf(c.x - p.x) < 0.95:
					return [Vector2(0, -0.5), true]
				if absf(p.y - o.p.z) < float(o.l) and p.y > o.p.z:
					dir.x = clampf((0.0 - p.x) * 1.5, -1, 1)
			if o.k == "bras":
				var q := p - Vector2(o.p.x, o.p.z)
				if q.length() < 3.7:
					# il contourne le moyeu et saute quand le bras arrive
					var way := Vector2(signf(q.x) if absf(q.x) > 0.1 else 1.0, 0)
					dir = Vector2(way.x * clampf(1.2 - absf(q.x), -1, 1), -1.0) if q.y > -0.9 else Vector2(clampf((tx - p.x) * 1.5, -1, 1), -1.0)
					for k in int(o.n):
						for ahead: float in [0.12, 0.22]:
							var a := (g.lieu.t + ahead) * float(o.v) + float(o.ph) + k * PI / int(o.n)
							if absf(q.dot(Vector2(-sin(a), -cos(a)))) < 0.55 + 0.25 * absf(float(o.v)):
								seen["dir"] = dir.limit_length(1.0)
								return [dir.limit_length(1.0), true]
		if t.has("va") and absf(tx - p.x) > 0.8 and p.y - edge < 0.75:
			return [Vector2(clampf((clampf(tx, b.p.x + b.d.x - b.h.x + 0.3, b.p.x + b.d.x + b.h.x - 0.3) - p.x) * 2.0, -1, 1), 0.0), false]
		var leap: bool = p.y - edge < 0.24 and (gap > 0.05 or float(t.p.y) > g.y + 0.3)
		return [dir.limit_length(1.0), leap]


func _in_the_way(g: CourseMousse) -> bool:
	## Une arche, une boule, un nuage ou un drapeau se trouve-t-il entre la caméra et le personnage ?
	var eye := main.cam.cam.global_position
	var to := main.player.global_position + Vector3(0, 0.75, 0)
	to = to.lerp(eye, 0.14)
	for h: Array in g.lieu._hauts:
		if not (h[0] as Node3D).visible:
			continue
		for m: MeshInstance3D in (h[0] as Node3D).find_children("*", "MeshInstance3D", true, false) + ([h[0]] if h[0] is MeshInstance3D else []):
			var inv := m.global_transform.affine_inverse()
			if m.name != "arche" and m.get_aabb().intersects_segment(inv * eye, inv * to) != null:
				log_line("DEVANT %s a t=%.1f" % [m.name, g.t])
				return true
	return false


func e_parcours() -> void:
	## Les trois tracés du Grand Parcours : un robot y arrive, on tombe sans rien perdre, et la cloche paie.
	await _to_town()
	main._go_in("parcours")
	await wait(func(): return main.inside and main.room is LieuParcours and playing(), 10.0)
	await pause(0.8)
	await shot("parcours_accueil")
	var had := int(Jeu.state.songes)
	var hunger: Dictionary = Jeu.state.get("ventre", {}).duplicate()
	for k in 3:
		if k == 2:
			Settings.set_v("faim", true)         # le plus dur se joue le ventre vide : dans un jeu, tout le monde court à la même vitesse
			Jeu.state.ventre = {"faim": 0.0, "soif": 0.0}
			await wait(func(): return main.player.pace < 0.8, 4.0)      # on arrive déjà affamé
		main.defis.begin("parcours", k)
		await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
		var g := main.defis.game as CourseMousse
		if not await check("le parcours %d demarre" % k, g != null):
			return
		if k == 2:
			await check("le ventre vide ne ralentit personne dans un jeu (%.2f)" % main.player.pace, main.player.pace == 1.0)
		if k == 0:
			await pause(0.5)
			await shot("parcours_depart")
		g.robot = _defi_robot(g)
		var last := -1
		var behind := 0
		var seen := 0
		main.hud.toast("Un petit mot pendant la partie")
		main.news.push("Une annonce pendant la partie", null)
		while is_instance_valid(g) and g.running and g.t < 240.0:
			await pause(0.5)
			if is_instance_valid(g):
				seen += 1
				behind += int(_in_the_way(g))
			if is_instance_valid(g) and g.ground >= 0 and g.ground != last and g.ground % 4 == 1:
				last = g.ground
				await shot("parcours_%d_%02d" % [k, last])
		if is_instance_valid(g):
			await pause(0.6)
			await check("arrive, on reste debout sur le dernier bloc", main.player.global_position.y > Interieur.ORIGIN.y + float(g.lieu.sol.blocs[g.lieu.trace.fin].p.y) - 0.1)
			await shot("parcours_arrivee_%d" % k)
		await check("rien ne passe devant les yeux (%d fois sur %d)" % [behind, seen], seen > 10 and behind <= 1)
		await check("aucun message pendant la partie", main.hud._toasts.get_child_count() == 0 and not main.news.busy())
		await check("le robot arrive au bout du parcours %d (%.0f s, %d chutes)" % [k, g.t if is_instance_valid(g) else -1.0, g.falls if is_instance_valid(g) else -1], not is_instance_valid(g) or g.finished)
		if is_instance_valid(g) and not g.finished:
			await main.defis._home()             # la suite se joue quand même
			await wait(playing, 8.0)
			continue
		await wait(func(): return main.panel is ConcertPanel, 8.0)
		await pause(1.6)
		await shot("parcours_resultat_%d" % k)
		await check("un temps est garde", CourseMousse.best(k) > 0.0)
		await press_text("Terminer")
		await wait(playing, 8.0)
		await pause(0.3)
	if hunger.is_empty():
		Jeu.state.erase("ventre")
	else:
		Jeu.state.ventre = hunger
	await check("la cloche a paye (%d piecettes)" % (int(Jeu.state.songes) - had), int(Jeu.state.songes) - had > 250)
	await check("on est revenu a l'accueil", main.inside and main.room is LieuParcours and main.player.pos2().distance_to(Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)) < 8.0)



func _boxe_robot(g: Boxe) -> Callable:
	return func() -> Vector2:
		var p := main.player.pos2()
		var to := g.nearest(p, g.side)
		if to == "":
			return Vector2.ZERO
		var d := g.at_of(to) - p
		if float(g.mine().jauge) >= 1.0 and d.length() < 2.2:
			g.boum()
		if d.length() < Boxe.PORTEE:
			g.strike()
		return d.normalized() * (1.0 if d.length() > 1.2 else 0.0)


func e_arene() -> void:
	## L'arène : un contre un puis deux contre deux, des manches, un gagnant, des points, une boutique qui les prend.
	await _to_town()
	main._go_in("arene")
	await wait(func(): return main.inside and main.room is LieuArene and playing(), 12.0)
	await pause(1.0)
	await shot("arene_accueil")
	var m: Dictionary = Defis.mine().arene
	for q: Array in [["boxe1", 0], ["boxe2", 1]]:
		var had := int(m.pts)
		main.defis.begin(q[0], q[1])
		await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
		var g := main.defis.game as Boxe
		if not await check("%s : le combat demarre" % q[0], g != null):
			return
		await check("%s : le bon nombre de combattants" % q[0], g.f.size() == (2 if q[0] == "boxe1" else 4))
		# la ville me donne un autre numéro en plein combat (la ligne est tombée, puis revenue) : je reste le même boxeur
		var was := [main.share.role, main.share.me, main.defis.me()]
		main.share.role = "ami"
		main.share.me = 9
		var still: bool = main.defis.me() == was[2] and not g.mine().is_empty()
		main.share.role = was[0]
		main.share.me = was[1]
		await check("%s : si la ligne tombe, je reste le meme joueur" % q[0], still)
		await pause(0.6)
		await shot("arene_%s_garde" % q[0])
		g.robot = _boxe_robot(g)
		var shots := 0
		var far := 0.0
		while is_instance_valid(g) and g.running and g.t < 260.0:
			await pause(0.4)
			if is_instance_valid(g) and g.running:
				for key: String in g.f:
					far = maxf(far, g.at_of(key).distance_to(g._center()))
				if shots < 4 and int(g.t / 4.0) > shots:
					shots += 1
					await shot("arene_%s_%d" % [q[0], shots])
		await check("%s : personne ne passe les cordes (%.2f m)" % [q[0], far], far < LieuArene.R + 0.5)
		await check("%s : une equipe gagne deux manches (%s)" % [q[0], g.score if is_instance_valid(g) else "-"], is_instance_valid(g) and maxi(g.score[0], g.score[1]) == 2)
		await wait(func(): return main.panel is ConcertPanel, 8.0)
		await pause(1.6)
		await shot("arene_%s_fin" % q[0])
		await check("%s : des points d'arene (%d)" % [q[0], int(m.pts) - had], int(m.pts) > had)
		await press_text("Terminer")
		await wait(playing, 8.0)
		await pause(0.3)
	await check("la partie finie, mon numero est rendu", main.defis.seat == 0)
	await check("les gants sont ranges", main.player.find_children("*", "Gants", true, false).is_empty() and main.player.get_node_or_null("Gants") == null)
	m.pts = 200
	main.defis.open_shop("arene")
	await pause(0.8)
	await shot("arene_boutique")
	await check("la boutique montre six prix", main.panel is PointsPanel and main.panel.goods.size() == 6)
	main.close_windows()
	await wait(playing, 5.0)


func _manoir_robot(g: Donjon) -> Callable:
	return func() -> Vector2:
		var p := g.rel()
		g.pad.keys.tir.finger = 0
		if g.war.charge >= 1.0:
			g.war.nova()
		if g.phase == "libre":
			var d := g.home.door_at(g.room)
			var to := Vector2(d.x, d.y + 0.9) if absf(p.x - d.x) > 0.35 and p.y > d.y + 0.4 else Vector2(d.x, d.y - 2.4)
			return (to - p).normalized()
		# il recule devant ce qui approche, et saute quand un cercle le menace
		var away := Vector2.ZERO
		for f: Dictionary in g.war.foes:
			if not f.dead and (f.p as Vector2).distance_to(p) < 2.6:
				away += (p - (f.p as Vector2)).normalized()
		var c: Vector2 = g.home.sol.salles[g.room].get_center()
		if p.distance_to(c) > 3.4:
			away += (c - p).normalized() * 1.2
		if away.length() > 0.8 and randf() < 0.05:
			main.player.jump()
		return away.limit_length(1.0)


func e_manoir() -> void:
	## Le manoir : cinq salles, les portes qui s'ouvrent, le coffre, la fontaine, le Baron, le partage des points.
	await _to_town()
	main._go_in("manoir")
	await wait(func(): return main.inside and main.room is LieuManoir and playing(), 12.0)
	await pause(1.0)
	await shot("manoir_accueil")
	var m: Dictionary = Defis.mine().manoir
	main.defis.begin("manoir", 0)
	await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
	var g := main.defis.game as Donjon
	if not await check("la visite commence", g != null):
		return
	var home := main.room as LieuManoir
	await check("la premiere porte est ouverte, les autres fermees", home.portes[0][3] and not home.portes[1][3] and not home.portes[4][3])
	g.robot = _manoir_robot(g)
	var seen := {}
	var lost := 0
	while is_instance_valid(g) and g.running and g.t < 900.0:
		await pause(0.5)
		if not is_instance_valid(g) or not g.running:
			break
		if g.phase == "combat" and not seen.has(g.room) and g.war.foes.size() > 2 or g.room == 5 and not g.war.baron.is_empty() and not seen.has(5):
			seen[g.room] = true
			await pause(1.2)
			await shot("manoir_salle_%d" % g.room)
			if is_instance_valid(g) and g.running and g.phase == "combat":
				await check("salle %d : la porte se referme derriere nous" % g.room, not home.portes[g.room - 1][3])
		lost = g.war.lost if is_instance_valid(g) else lost
	await check("les cinq salles sont passees (%s)" % str(seen.keys()), seen.size() == 5)
	await check("le Baron est vaincu (%.0f s, assis %d fois)" % [g.t if is_instance_valid(g) else -1.0, lost], is_instance_valid(g) and g.won)
	await shot("manoir_tresor")
	await wait(func(): return main.panel is ConcertPanel, 10.0)
	await pause(1.6)
	await shot("manoir_fin")
	await check("des points du manoir (%d)" % int(m.pts), int(m.pts) > 60)
	await press_text("Terminer")
	await wait(playing, 8.0)
	await check("retour au vestibule, portes fermees", home.here == 0 and home.portes.all(func(d: Array) -> bool: return not d[3]))
	# on s'arrête en route : les points gagnés restent
	var had := int(m.pts)
	main.defis.begin("manoir", 1)
	await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
	g = main.defis.game as Donjon
	g.pool = 50
	main.defis.ask_quit()
	await pause(0.6)
	await shot("manoir_question")
	await press_text("Arrêter")
	await wait(func(): return main.panel is ConcertPanel, 10.0)
	await press_text("Terminer")
	await wait(playing, 8.0)
	await check("partir avant la fin garde les points", int(m.pts) > had)


# --- sur la mer et dans les airs ---------------------------------------------------------------------------------------------------------

func _at_sea_work(b: String) -> void:
	## Bâtit un grand ouvrage comme un joueur : on le demande à la mairie, on choisit sa côte, on valide, on attend.
	if main.batiments.opened(b):
		return
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(int(Db.batiments[b].niv)))
	Jeu.state.songes = maxi(int(Jeu.state.songes), int(Db.batiments[b].prix) + 500)
	for m: String in Db.batiments[b].mat:
		if Jeu.total(m) < int(Db.batiments[b].mat[m]):
			Jeu.add_stock(m, int(Db.batiments[b].mat[m]))
	Ouvrages.pace = 0.002
	var p := main.town._panel()
	main._open_panel(p)
	await pause(0.5)
	p.show_tab("projets")
	p.choose("mer:" + b)
	await pause(0.4)
	await shot("mairie_" + b)
	await press_text("Choisir la place")
	await check("%s : le fantome flotte contre le rivage" % b, await wait(func(): return main.chantier.active and main.chantier.ghost.get("item", "") == b, 12.0) and main.chantier.ghost.ok)
	await pause(0.8)
	await shot("pose_" + b)
	var was := Vector2(main.chantier.ghost.x, main.chantier.ghost.z)
	main.chantier.confirm()
	await pause(0.3)
	main.chantier.close()
	await wait(playing, 8.0)
	await check("%s : en chantier" % b, main.batiments.find(b) == b and Vector2(Jeu.monde.batiments[b].x, Jeu.monde.batiments[b].z).distance_to(was) < 0.1)
	await check("%s : termine" % b, await wait(func(): return main.batiments.opened(b) and not main.batiments.nodes[b].work, 20.0))
	var foot := Vector2(Jeu.monde.batiments[b].g[0], Jeu.monde.batiments[b].g[1])
	await check("%s : on y va a pied" % b, main.walk.connected(main.batiments.threshold("maison"), foot) and not main.walk.find_path(foot, main.batiments.threshold(b)).is_empty())
	Ouvrages.pace = 1.0


func e_cargo() -> void:
	## Le quai des marchandises, niveau 25 : le bateau arrive a 8 h, ne bouge plus, vend a moitie prix, et repart a 10 h.
	await wait(playing, 8.0)
	on_day(AVRIL + 1, 7.0)
	await _at_sea_work("quai_cargo")
	var k := main.cargo
	await check("a sept heures, le quai est vide", k.state == "" and k.ship == null)
	Clock.hour = Cargo.DE - (Cargo.VENUE - 3.0) / 3600.0
	await check("juste avant huit heures, il arrive du large", await wait(func(): return k.state == "vient", 6.0))
	var o: Dictionary = Jeu.monde.batiments.quai_cargo
	view(Batiments.local2(Vector2(o.x, o.z), deg_to_rad(o.r), 1.0, 1.0), deg_to_rad(o.r) - 0.4, 17.0, 0.5)
	await pause(1.0)
	await shot("cargo_arrive")
	await check("il se range contre le quai", await wait(func(): return k.state == "quai", 90.0))
	var at := k.ship.position
	await pause(2.0)
	await check("et il ne bouge plus", k.ship.position.distance_to(at) < 0.001)
	await shot("cargo_a_quai")
	var i := near(func(x: Interactable) -> bool: return x.kind == "cargo")
	if not await check("le capitaine est sur le quai", i != null):
		return
	main.player.teleport(i.stand, (Vector2(i.pos.x, i.pos.z) - i.stand).normalized())
	await wait(func(): return main.current == i, 3.0)
	await act()
	await talk_through(["Voir la cargaison"])
	await check("la cale est ouverte", await wait(func(): return main.panel is BoutiquePanel, 6.0))
	await pause(0.5)
	await shot("cargo_vente")
	# un plat baisse moins (il se revend bien), et pas du tout le jour où Grisou en cherche
	var dish := func(s: Dictionary) -> bool: return Db.items.get(s.id, {}).get("type", "") == "plat"
	var cheap := Commerce.today("cargo").filter(func(s: Dictionary) -> bool: return s.has("promo") or dish.call(s))
	await check("tout est moins cher qu'en ville", cheap.size() == Commerce.today("cargo").size() and cheap.all(func(s: Dictionary) -> bool: return int(s.prix) <= int(s.get("promo", s.prix)) * (1.0 if not s.has("promo") else (0.81 if dish.call(s) else 0.61)) + 1))
	Jeu.state.songes = 5000
	var had := Jeu.total("bois")
	await check("on achete", Commerce.buy("cargo", "bois", 5) == "" and Jeu.total("bois") == had + 5)
	await check("les quantites valent pour la matinee", int(Commerce.today("cargo").filter(func(s: Dictionary) -> bool: return s.id == "bois")[0].reste) == 35)
	await shut()
	await wait(playing, 6.0)
	Clock.hour = Cargo.A
	await check("a dix heures, il part", await wait(func(): return k.state == "part", 6.0))
	await check("et il disparait au large", await wait(func(): return k.state == "" and k.ship == null, 90.0))
	Clock.hour = 9.0
	main.cargo.refresh()
	await check("si l'on arrive a neuf heures, il est deja la", k.state == "quai")
	Clock.hour = 15.0
	await wait(func(): return k.state == "", 90.0)


var _off := 0.0                      ## le pilote s'éloigne tout droit, encore pour ce temps-là


func _pilot(target: Vector3) -> Vector2:
	## Un pouce qui vise : le manche à tenir pour aller là. Trop près et de travers, on tournerait autour sans jamais l'atteindre :
	## comme un vrai pilote, on s'éloigne d'abord un peu.
	var f := main.flight
	var d := target - f.pos
	var e := angle_difference(f.yaw, atan2(d.x, d.z))
	if _off > 0.0:
		_off -= get_process_delta_time()
		e = 0.0
	elif absf(e) > 0.75 and Vector2(d.x, d.z).length() < 19.0:
		_off = 1.5
	return Vector2(clampf(-e * 2.2, -1.0, 1.0), clampf(-(d.y - 1.0) * 0.34, -1.0, 1.0))


func _fly_game(g: String, rank: int) -> int:
	## Joue une partie entière. Rend le nombre d'étoiles.
	var f := main.flight
	f.take_off("avion", g, rank)
	if not await check("%s : on decolle" % g, await wait(func(): return f.step == "vol" and f.game != null and f.game.running, 40.0)):
		return -1
	var m := f.game
	var shots := 0
	while is_instance_valid(m) and m.running and f.step == "vol":
		if m.target != Vector3.INF:
			f.ui.pad.stick = _pilot(m.target)
		if g == "colis" and m.left > 0:
			var at := m._fall_at()
			for r in m.rafts:
				if int(r.best) == 0 and Vector2(at.x - r.p.x, at.z - r.p.z).length() < float(r.r) * 0.45 and m.parcels.all(func(p: Dictionary) -> bool: return Vector2(p.to.x - r.p.x, p.to.z - r.p.z).length() > float(r.r)):
					m.drop()
		if g == "anneaux" and f.gauge >= 1.0 and m.t > 3.0 and absf(f.turn) < 0.2:
			f.boost()
		if m.t > 6.0 and shots == 0 or m.t > 22.0 and shots == 1:
			shots += 1
			await shot("vol_%s_%d" % [g, shots])
		await get_tree().process_frame
	var s := m.stars() if is_instance_valid(m) else -1
	log_line("%s, rang %d : %s, %d etoile(s), %.1f s sur %.1f" % [g, rank, m.score_text() if is_instance_valid(m) else "?", s, m.t if is_instance_valid(m) else 0.0, m.time if is_instance_valid(m) else 0.0])
	await check("%s : le bilan" % g, await wait(func(): return main.panel is ConcertPanel, 10.0))
	await pause(0.8)
	await shot("bilan_" + g)
	await press_text("Atterrir")
	await check("%s : de retour a l'aeroport" % g, await wait(func(): return playing() and f.step == "", 20.0) and main.player.pos2().distance_to(f.field()[0]) < 12.0)
	return s


func _regatta(perfect: float) -> int:
	## Tient la barre pendant la régate ; perfect : 1 = toujours bien orienté, moins = il hésite.
	var g := main.riddles.regatta
	var t := 0.0
	while is_instance_valid(g) and g._place == 0 and not g._stop and t < 240.0:
		var k := int(g.racers[0].k)
		if g.running and k < g.gates.size() and g.ui:
			var to: Vector2 = g.gates[k].p
			var d := (to - main.player.pos2()).normalized()
			var f := Vector2(sin(g._yaw), cos(g._yaw))
			var s := Vector2(d.dot(Vector2(-f.y, f.x)), -d.dot(f))
			g.ui.pad.stick = s.rotated(sin(t * 0.9) * (1.0 - perfect) * 1.6) * (0.55 + 0.45 * perfect)
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
	return g._place if is_instance_valid(g) else -1


func e_enigmes() -> void:
	## L'Îlot aux Énigmes : y aller en bateau, entrer, gagner les trois épreuves, ouvrir le coffre, ressortir devant la maison.
	await wait(playing, 8.0)
	on_day(AVRIL + 1, 11.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(14) + 5)
	Navigation.store()
	Vehicules.store().a[Navigation.ID] = 1
	main.sea._moor()
	var E := main.riddles
	await check("la maison est la, sur son ilot", is_instance_valid(E._house) and E._door != null and main.walk.connected(E._door.stand, Large.center("enigmes") + Vector2(0, 5.0)))
	await _float_at(Vector2(22.0, 66.0), Vector2(-1, 0))
	main.player.mount(Navigation.ID, 1)
	await check("on accoste a l'ilot", await _go_ashore("enigmes"))
	await wait(func(): return not main.news.busy(), 12.0)
	await wait(playing, 8.0)
	await view(Large.center("enigmes") + Vector2(0.6, 6.0), 0.12, 9.5, 0.34)
	await shot("enigmes_ilot")
	await reach(E._door)
	await check("la porte propose d'entrer", await wait(func(): return main.current == E._door or main.current != null and main.current.kind == "insecte", 5.0))
	main._act(E._door)               # un papillon posé juste là passerait devant
	await check("on entre chez Maitre Rebus", await wait(func(): return main.inside and playing() and main.room.lieu == "enigmes", 20.0))
	await pause(0.8)
	await shot("enigmes_piece")
	main._act(_host_i("rebus"))
	await check("il se presente", await wait(func(): return main.box.is_open(), 6.0))
	await shot("enigmes_rebus")
	await talk_through(["Plus tard"], 8)
	await check("les trois epreuves restent a faire", await wait(playing, 8.0) and Enigmes.to_do() == 3)
	# la question : on se trompe d'abord, puis on répond juste
	var ask := _in_room("enigme_question")
	main._act(ask)
	await wait(func(): return main.box.is_open(), 6.0)
	var q := _riddle()
	await pause(0.6)
	await shot("enigmes_question")
	await talk_through([q[2], "Une autre question !"], 2)
	var first: String = q[0]
	await check("une mauvaise reponse : une autre question", not Enigmes.done("question") and await wait(func(): return main.box.is_open() and _riddle()[0] not in ["", first], 6.0))
	q = _riddle()
	await talk_through([q[1]], 6)
	await check("la bonne reponse allume une lampe", await wait(func(): return Enigmes.done("question") and playing(), 10.0))
	# l'image
	main._act(_in_room("enigme_symbole"))
	await check("l'image s'ouvre", await wait(func(): return main.panel is SymbolePanel, 8.0))
	await pause(0.7)
	await shot("enigmes_image")
	var p: SymbolePanel = main.panel
	await tap(p._pic.get_global_transform() * Vector2(p.at.x + (260.0 if p.at.x < 430.0 else -260.0), p.at.y))
	await check("a cote : ce n'est pas lui", not p.won and p._wrong == 1)
	p._t = 21.0
	await pause(0.3)
	await check("au bout d'un moment, un indice", p._hint.visible)
	p._hint.pressed.emit()
	await pause(0.5)
	await shot("enigmes_indice")
	await tap(p._pic.get_global_transform() * p.at)
	await check("trouve !", p.won)
	await pause(0.5)
	await shot("enigmes_trouve")
	await check("la deuxieme lampe s'allume", await wait(func(): return Enigmes.done("symbole") and main.box.is_open(), 10.0))
	await talk_through([], 3)
	# la régate : une fois en traînant, une fois pour de bon
	await wait(playing, 10.0)
	E.race()
	await check("la regate se prepare", await wait(func(): return E.regatta != null and E.regatta.ui != null, 12.0))
	await check("les quatre bateaux sont dans l'eau, loin du sable et des quais (%s)" % [E.regatta.racers.map(func(r: Dictionary) -> Vector2: return (r.p as Vector2).snapped(Vector2(0.1, 0.1)))], E.regatta.racers.size() == 4 and E.regatta.racers.all(func(r: Dictionary) -> bool: return Navigation.deep(main.walk, r.p, 1.2)))
	await wait(func(): return E.regatta.running, 15.0)
	await shot("enigmes_depart")
	E.regatta.ui.quit.emit()
	await check("on peut abandonner", await wait(func(): return main.panel is Question, 5.0))
	await press_text("Abandonner")
	await check("et l'on se retrouve devant la porte", await wait(func(): return E.regatta == null and playing() and not main.inside, 20.0) and main.player.pos2().distance_to(E._door.stand) < 2.5)
	E.race()
	await wait(func(): return E.regatta != null and E.regatta.running, 25.0)
	get_tree().create_timer(9.0).timeout.connect(func() -> void: shot("enigmes_course"))
	var n := await _regatta(1.0)
	await check("bien mene, on arrive premier (%d, en %.0f s)" % [n, E.regatta.time if is_instance_valid(E.regatta) else -1.0], n == 1)
	await shot("enigmes_arrivee")
	await check("la troisieme lampe s'allume", await wait(func(): return Enigmes.done("course") and main.inside and main.box.is_open(), 40.0))
	await talk_through([], 3)
	await wait(playing, 10.0)
	# le trésor
	await check("les trois lampes brillent", Enigmes.ready_to_open())
	var purse := int(Jeu.state.songes)
	main._act(_in_room("enigme_coffre"))
	await pause(3.4)
	await shot("enigmes_coffre")
	await check("le gros tresor (%d piecettes de plus)" % (int(Jeu.state.songes) - purse), await wait(func(): return playing(), 15.0) and int(Jeu.state.songes) == purse + 5000 and Jeu.in_stock("chouette_or") == 1 and Jeu.in_stock("or") >= 8)
	await wait(func(): return main.news.busy(), 6.0)
	await pause(0.5)
	await shot("enigmes_tresor")
	await wait(func(): return not main.news.busy(), 20.0)
	main._act(_in_room("enigme_coffre"))
	await check("il est vide jusqu'a lundi", await wait(func(): return main.box.is_open(), 5.0) and Enigmes.to_do() == 0)
	await talk_through([], 4)
	await wait(playing, 6.0)
	main._go_out()
	await check("on ressort devant la petite maison", await wait(func(): return not main.inside and playing(), 15.0) and main.player.pos2().distance_to(E._door.stand) < 2.5)
	Enigmes.mine().semaine = Enigmes.week() - 1
	await check("une semaine plus tard : trois nouvelles epreuves, un plus petit tresor", Enigmes.to_do() == 3 and int(Enigmes.treasure().piecettes) == 1200)


func _in_room(kind: String) -> Interactable:
	for x: Interactable in main.room.inter.all():
		if x.kind == kind:
			return x
	return null


func _riddle() -> Array:
	for q: Array in Enigmes.QUESTIONS:
		if String(q[0]) in main.box._text.text:
			return q
	return ["", "", "", ""]


func e_aeroport() -> void:
	## L'aéroport, niveau 20 : le bâtir sur l'eau, rencontrer ses trois habitants, jouer aux trois jeux, acheter, voler, se poser.
	await wait(playing, 8.0)
	on_day(AVRIL + 1, 11.0)
	await _at_sea_work("aeroport")
	var f := main.flight
	await check("l'avion-ecole attend sur la piste", await wait(func(): return f._parked.has("avion"), 6.0) and not f._parked.has("helico"))
	main.player.teleport(main.batiments.threshold("aeroport"), Vector2(0, -1))
	main._knock("aeroport")
	await check("on entre dans le hall", await wait(func(): return main.inside and playing() and main.room is LieuAeroport, 20.0))
	await pause(0.8)
	await shot("aeroport_hall")
	for who: String in ["altair", "boulonne", "nuagine"]:
		var i := _host_i(who)
		if not await check("%s est la" % who, i != null):
			continue
		main.player.teleport(i.stand, (Vector2(i.pos.x, i.pos.z) - i.stand).normalized())
		await wait(func(): return main.current == i, 3.0)
		await check("%s : a portee de main" % who, main.current == i)
		await act()
		await pause(1.0)
		await shot("aeroport_" + who)
		await talk_through(["Bavarder"])
		await talk_through()
		await wait(playing, 10.0)
		await check("%s raconte un premier souvenir" % who, int(Vol.mine().get("amis", {}).get(who, {}).get("n", 0)) == 1)
	var p := AvionPanel.new(f)
	main._open_panel(p)
	await pause(0.6)
	await shot("aeroport_achat")
	Jeu.state.songes = 100
	await check("trop cher : on ne peut pas l'acheter", Vol.why_not("avion") != "" and Vol.buy("avion", 0) != "" and not Vol.owns("avion"))
	await shut()
	await wait(playing, 6.0)
	await leave_shop()
	# --- les trois jeux, avec l'avion-école
	for g: String in Vol.JEUX:
		var s := await _fly_game(g, 0)
		await check("%s : un pilote attentif gagne au moins deux etoiles (%d)" % [g, s], s >= 2)
	# --- acheter, décoller, se promener, rentrer
	Jeu.state.songes = 200000
	for k: String in ["avion", "helico"]:
		for m: String in Db.vehicules[k].mat:
			Jeu.add_stock(m, int(Db.vehicules[k].mat[m]))
	await check("on achete l'avion et l'helicoptere", Vol.buy("avion", 1) == "" and Vol.buy("helico", 0) == "" and Vol.owns("avion") and Vol.owns("helico") and int(Jeu.state.songes) == 110000)
	await check("ils attendent dehors", await wait(func(): return f._parked.has("helico"), 4.0))
	await check("et n'encombrent pas le bouton des velos", not Vehicules.owned().has("avion") and not Vehicules.owned().has("helico"))
	f.take_off("avion")
	await check("l'avion decolle", await wait(func(): return f.step == "vol", 30.0))
	var low := 1e9
	var t0 := 0.0
	while t0 < 26.0 and f.step == "vol":
		f.ui.pad.stick = _pilot(Vector3(0, 0, 0) if t0 < 15.0 else Vector3(-40, 20, -20))      # droit sur l'île, en piqué
		if absf(f.pos.x) < 79.0 and absf(f.pos.z) < 79.0 and main.data.height(f.pos.x, f.pos.z) > 0.4:
			low = minf(low, f.pos.y - main.data.height(f.pos.x, f.pos.z))
		t0 += get_process_delta_time()
		if absf(t0 - 9.0) < 0.03:
			await shot("vol_libre")
		await get_tree().process_frame
	await check("meme en pique, on passe au-dessus des toits (%.1f m)" % low, low > 5.0)
	f.ask_quit()
	await check("« Rentrer » : l'avion se pose tout seul", await wait(func(): return f.step == "" and playing(), 40.0) and main.player.pos2().distance_to(f.field()[0]) < 12.0)
	await shot("avion_rentre")
	# --- l'hélicoptère se pose sur l'île, puis rentre tout seul ; un voisin est à la deuxième place
	_settle_one()
	if not await wait(func(): return not main.pair.neighbours().is_empty(), 25.0):
		_neighbour_out()                 # ils sont tous chez eux, ou au travail : l'un d'eux sort prendre l'air
		await pause(0.5)
	var pals := main.pair.neighbours()
	await check("des voisins veulent bien monter (%s)" % str(pals), pals.size() > 0)
	if pals.size() > 0:
		main.pair.fellow = pals[0]
	f.take_off("helico")
	await check("l'helicoptere monte", await wait(func(): return f.step == "vol", 30.0))
	t0 = 0.0
	var home := main.batiments.threshold("maison")
	while t0 < 60.0 and f.step == "vol":
		var d := Vector3(home.x, f.pos.y + 1.0, home.y + 8.0) - f.pos
		var s := _pilot(f.pos + d)
		f.ui.pad.stick = Vector2(s.x, -clampf(Vector2(d.x, d.z).length() * 0.12, 0.0, 1.0) * (1.0 if absf(s.x) < 0.7 else 0.1))
		if Vector2(d.x, d.z).length() < 26.0 and not f._spot.is_empty() and not f._spot.maison:
			break
		t0 += get_process_delta_time()
		await get_tree().process_frame
	await check("il trouve ou se poser", not f._spot.is_empty())
	if pals.size() > 0:
		await check("%s est a bord (%.2f m)" % [pals[0], main.folk.all[pals[0]].global_position.distance_to(main.player.global_position)], main.pair.neighbour == pals[0] and main.folk.all[pals[0]].global_position.distance_to(main.player.global_position) < 1.0)
	await shot("helico_vol")
	f.land()
	await check("il se pose sur l'ile", await wait(func(): return f.step == "" and playing(), 30.0) and Vol.mine().heli.size() == 4)
	if pals.size() > 0:
		await check("et il descend avec nous", await wait(func(): return main.pair.neighbour == "" and main.folk.all[pals[0]].is_processing(), 4.0) and main.folk.all[pals[0]].pos2().distance_to(main.player.pos2()) < 4.0)
	await shot("helico_pose")
	await check("et l'on n'est pas coince", not main.walk.blocked(main.player.pos2(), 0.2) and main.walk.connected(main.player.pos2(), home))
	# à l'autre bout de l'île, vu de là où il s'est posé
	var set_down := Vector2(Vol.mine().heli[0], Vol.mine().heli[2])
	var ends: Array = [Vector2(-66, 6), Vector2(66, 6), Vector2(-60, -14), Vector2(60, -14)].map(func(q: Vector2) -> Vector2: return Vector2(main.walk.nearest_free(q)))
	ends.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(set_down) > b.distance_to(set_down))
	main.player.teleport(ends[0])
	await check("si l'on s'eloigne (%.0f m), il rentre a l'aeroport" % ends[0].distance_to(set_down), await wait(func(): return Vol.mine().heli.is_empty(), 60.0))


func _neighbour_out() -> void:
	for w: String in Residents.settled():
		var x := main.folk.all.get(w) as Voisin
		if x == null:
			continue
		x.away = false
		x.duty = {}
		x.visible = true
		x.force_near(Vector2(main.walk.nearest_free(main.batiments.threshold("maison") + Vector2(1.5, 2.0))), Vector2(0, 1))
		return


func _settle_one() -> String:
	## Un villageois installé, avec sa maison. Les marchands, eux, sont à leur comptoir du matin au soir.
	for w: String in Residents.ids():
		if Habitants.state(w) == "installe":
			return w
	var who: String = Residents.ids().filter(func(w: String) -> bool: return Habitants.state(w) == "" and not Citadins.is_one(w))[0]
	var b: String = Db.habitants[who].lieu
	var c := main.batiments.suggest(b, Vector2(52, 2), 0.0)
	Jeu.monde.batiments[b] = {"b": b, "x": c.x, "z": c.y, "r": 0.0, "v": 0, "j": 0}
	main.batiments.put(b)
	main.walk.build_grid()
	Jeu.state.habitants[who] = {"etat": "installe", "jour": 1}
	Jeu.set_flag("rencontre_" + who)
	Jeu.set_flag("emmenage_" + who)
	main.folk._spawn(who).place_for_hour()
	return who


func _host_i(who: String) -> Interactable:
	for x: Interactable in main.room.inter.all():
		if x.kind == "hote" and x.data.who == who:
			return x
	return null


func _wheels(l: Dictionary, choice: String) -> void:
	Jeu.state["vehicules"] = {"a": l, "choix": choice}
	main.wheels.refresh_button()


func e_remise() -> void:
	## Ton garage, niveau 6 : le demander à Aubin, choisir sa place, attendre, voir ses véhicules par la grande porte, entrer, repartir en tandem.
	await wait(playing, 8.0)
	on_day(AVRIL + 1, 11.0)
	_wheels({"skateboard": 1, "trottinette": 2, "velo": 3, "tandem": 0, "moto": 1}, "velo")
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(9))
	Jeu.state.songes = 5000
	for m: String in Db.batiments.remise.mat:
		Jeu.add_stock(m, int(Db.batiments.remise.mat[m]))
	await ask_town_hall(["Je voudrais bâtir quelque chose", "Je voudrais bâtir mon garage", "Mon garage"])
	if not await check("Aubin sort les plans du garage", await wait(func(): return main.panel is MairiePanel and main.panel.sel == "mer:remise", 6.0)):
		return
	await pause(0.5)
	await shot("garage_plans")
	Ouvrages.pace = 0.002
	await press_text("Choisir la place")
	await talk_through([], 4)
	if not await check("le garage est en main", await wait(func(): return main.chantier.active and main.chantier.ghost.get("item", "") == "remise", 14.0)):
		return
	await check("une place libre est proposee d'emblee (%s)" % main.chantier.ghost.why, main.chantier.ghost.ok)
	await pause(0.8)
	await shot("garage_pose")
	var c := Vector2.INF
	for at: Vector2 in [Vector2(30, 6), Vector2(38, 10), Vector2(24, 14), Vector2(44, 4), Vector2(52, 2), Vector2(36, -4)]:
		var q := main.batiments.suggest("remise", at, 0.0)
		if main.batiments.check("remise", q.x, q.y, 0.0) == "" and range(8).all(func(k: int) -> bool: return main.data.level(q.x, q.y + 3.0 + k) <= IslandData.SEC):
			c = q                        # pas de lac devant la porte : la photo est plus belle
			break
	if c == Vector2.INF:
		c = main.batiments.suggest("remise", Vector2(52, 2), 0.0)
	main.chantier.focus.global_position = Vector3(c.x, main.chantier.focus.global_position.y, c.y)
	main.chantier.ghost.r = 0.0
	main.chantier._move_to(c)
	await pause(0.6)
	await check("je le pose sur la plaine", main.chantier.confirm())
	await check("il a coute son prix", int(Jeu.state.songes) < 2300)
	main.chantier.close()
	await wait(playing, 8.0)
	await check("il se construit, puis il est fini", await wait(func(): return Garage.where() == "remise" and not main.batiments.nodes.remise.work, 20.0))
	Ouvrages.pace = 1.0
	await check("on ne le demande pas deux fois", not main.town.menu("aubin").any(func(o: Dictionary) -> bool: return o.vers == "action:ouvrage:remise") and "remise" not in Mairie.to_build())
	await view(main.batiments.threshold("remise") + Vector2(1.4, 1.2), 0.30, 9.5, 0.34)
	await check("trois vehicules se voient par la grande porte", await wait(func(): return main.garage._front.size() == 3, 5.0))
	await pause(0.8)
	await shot("garage_dehors")
	await check("on y va a pied", main.walk.connected(main.batiments.threshold("maison"), main.batiments.threshold("remise")))
	main._knock("remise")
	await check("on entre", await wait(func(): return main.inside and playing() and main.room.lieu == "remise", 12.0))
	await wait(func(): return not main.news.busy(), 25.0)
	await pause(1.0)
	await shot("garage_dedans")
	var l := []
	for x: Interactable in main.room.inter.all():
		if x.kind == "place_garage":
			l.append(x)
	await check("huit places, cinq prises", l.size() == 8 and l.filter(func(x: Interactable) -> bool: return x.data["la"]).size() == 5)
	for x: Interactable in l:
		await check("on peut s'approcher : %s" % x.data.id, _beside_spot(x) != Vector2.INF)
	var car: Interactable = l.filter(func(x: Interactable) -> bool: return x.data.id == "voiture")[0]
	main.player.teleport(_beside_spot(car), Vector2(0, -1))
	await wait(func(): return main.current == car, 3.0)
	await check("la voiture n'est pas encore a moi, et l'on me dit comment l'avoir (%s)" % car.label, main.current == car and "100" in Garage.how("voiture"))
	await act()
	await pause(0.6)
	await shot("garage_place_vide")
	var t: Interactable = l.filter(func(x: Interactable) -> bool: return x.data.id == "tandem")[0]
	main.player.teleport(_beside_spot(t), Vector2(0, -1))
	await wait(func(): return main.current == t, 3.0)
	await act()
	await check("la fiche du tandem s'ouvre", await wait(func(): return main.panel is VehiculesPanel and main.panel.tab == "tandem", 5.0))
	await pause(0.5)
	await shot("garage_fiche")
	await check("rien que mes vehicules", main.panel.tabs.size() == 5)
	var purse := int(Jeu.state.songes)
	main.panel.choose("2")
	await press_text("Choisir cette couleur")
	await check("repeint pour trente piecettes", Vehicules.color_of("tandem") == 2 and int(Jeu.state.songes) == purse - Vehicules.REPAINT)
	await pause(0.4)
	await press_text("Sortir avec")
	await check("dehors, et deja en selle", await wait(func(): return not main.inside and playing() and main.player.ride.id == "tandem", 20.0))
	await check("la grande porte montre les autres", await wait(func(): return main.garage._seen.size() == 4 and main.garage._seen[3] == "tandem", 4.0))
	await pause(0.6)
	await shot("garage_sortie")
	main.wheels.step_off()
	# le déplacer, comme sa maison
	await check("il se deplace", Chantier.movable("remise"))


func _beside_spot(x: Interactable) -> Vector2:
	## Un endroit où l'on tient debout, à portée de cette place, et où l'on peut aller depuis la porte.
	var c := Vector2(x.pos.x, x.pos.z)
	for r: float in [x.radius - 0.25, x.radius - 0.1]:
		for k in 24:
			var q := c + Vector2.from_angle(k * TAU / 24.0) * r
			if main.room.inter.all().any(func(o: Interactable) -> bool: return o != x and o.enabled and Vector2(o.pos.x, o.pos.z).distance_to(q) < o.radius):
				continue                     # à portée d'un autre : on ne saurait pas lequel est proposé
			var way := main.room.walk.find_path(main.room.door, q)
			if not main.room.walk.blocked(q, 0.2) and not way.is_empty() and way[-1].distance_to(q) < 0.4:
				return q
	return Vector2.INF


func _expo_says(q: Array, ok_: Callable) -> bool:
	main.expo.ask(q)
	return await wait(func(): return not main.expo.busy and main.expo._queue.is_empty() and ok_.call(), 20.0)


func e_expo() -> void:
	## Le Concours des Îles. Sans internet, on dit pourquoi ; avec le serveur d'essai, Léa inscrit son île, Mika la visite, donne quatre
	## cœurs et rentre ; le lundi, Léa gagne sa coupe, et son île se visite encore.
	await wait(playing, 8.0)
	on_day(AVRIL + 1, 11.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(12))
	Porte.web_off = fair == ""
	Settings.set_v("salon_internet", true)
	Settings.set_v("cle_expo", "")
	Caisse.server = fair
	var X := main.expo
	if fair == "":
		main.phone.go_to("concours")
		await check("la page du concours s'ouvre", await wait(func(): return main.panel is ExpoPanel, 6.0))
		await pause(0.6)
		await check("sans internet, on dit pourquoi", "internet" in X.why_not() and main.panel.find_child("Visiter", true, false) == null)
		await shot("expo_sans_internet")
		await shut()
		return
	# --- Léa inscrit la sienne : un banc rose au milieu de la plaine, et un mot écrit qui ne doit pas partir
	var me: Dictionary = Jeu.state.world.duplicate(true)
	var bench := _place_out("banc", Vector2(-4.0, 8.0))
	await check("un banc de plus", bench != "")
	Jeu.monde.poses[bench]["txt"] = "secret"
	var there := Vector2(Jeu.monde.poses[bench].x, Jeu.monde.poses[bench].z)
	Jeu.state.name = "Léa"
	Jeu.state.world.nom = "Île Mimosa"
	await check("Lea inscrit son ile (%s)" % X.trouble, await _expo_says(["inscrire"], func(): return not X.info.is_empty() and X.info.moi.size() == 5 and X.info.moi[1] == "Île Mimosa"))
	var lea: String = Settings.get_v("cle_expo")
	# --- Mika
	Settings.set_v("cle_expo", "")
	Jeu.state.world = me
	Jeu.state.name = "Mika"
	Jeu.state.world.nom = "Île aux Moules"
	X.info = {}
	await _start_state()
	var mine: String = JSON.stringify(Jeu.state.world.poses)
	main.phone.go_to("concours")
	await check("la page du concours s'ouvre", await wait(func(): return main.panel is ExpoPanel and not X.busy and not X.info.is_empty(), 15.0))
	await pause(0.6)
	await shot("expo_page")
	await check("une ile inscrite, et la mienne n'y est pas", int(X.info.inscrits) == 1 and X.info.moi.is_empty())
	await press_node(main.panel.find_child("Inscrire", true, false))
	await pause(0.5)
	await shot("expo_question")
	await press_text("Inscrire mon île")
	await check("mon ile est inscrite (%s)" % X.trouble, await wait(func(): return X.info.get("moi", []).size() == 5 and not X.busy, 15.0) and X.info.moi[0] == "Mika")
	await pause(0.5)
	await shot("expo_inscrite")
	await press_node(main.panel.find_child("Visiter", true, false))
	if not await check("on arrive chez Lea (%s)" % X.trouble, await wait(func(): return Expo.here() and playing(), 60.0)):
		return
	await pause(1.2)
	await shot("expo_arrivee")
	await check("c'est bien son ile, avec son banc", X.guest_of.nom == "Léa" and X.guest_of.ile == "Île Mimosa" and main.outside.store.values().any(func(o: Dictionary) -> bool: return o.i == "banc" and Vector2(o.x, o.z).distance_to(there) < 0.05 and not o.has("txt")))
	await check("on y va a pied", await go_near(main.walk.nearest_free(there + Vector2(0, 1.4)), 1.0, 40.0))
	await shot("expo_banc")
	await check("ni construction, ni telephone, ni cueillette", not main.hud._build.visible and Jeu.right() == 1 and not Jeu.own())
	var bag := JSON.stringify([Jeu.state.bag, Jeu.state.reserve])
	for i: Interactable in main.inter.all().filter(func(q: Interactable) -> bool: return q.enabled and q.kind in ["arbre", "fleur", "rocher", "buisson"]).slice(0, 3):
		main._act(i)
		await pause(0.3)
	await wait(playing, 4.0)
	await check("on ne prend rien chez elle", JSON.stringify([Jeu.state.bag, Jeu.state.reserve]) == bag and not main._busy)
	main._knock("boutique")
	await pause(0.4)
	await check("les portes restent fermees", not main.inside)
	await talk_through([], 4)
	await wait(playing, 6.0)
	await wait(func(): return main.expo._bar.ready_, 30.0)
	await press_node(main.expo._bar._hearts)
	if not await check("on donne ses coeurs", await wait(func(): return main.panel is CoeursPanel, 5.0)):
		return
	await press_node(main.panel.find_child("Coeur4", true, false))
	await pause(0.4)
	await shot("expo_coeurs")
	var gold := int(Jeu.state.songes)
	await press_node(main.panel.find_child("Donner", true, false))
	await check("ils sont partis (%s)" % X.trouble, await wait(func(): return int(X.guest_of.get("vote", 0)) == 4, 15.0))
	await wait(func(): return main.box.is_open() or main.mode == Main.Mode.DIALOGUE, 5.0)
	await pause(0.6)
	await shot("expo_merci")
	await talk_through(["Rentrer chez moi"], 4)
	await check("de retour chez moi", await wait(func(): return not Jeu.away() and playing(), 60.0))
	await check("ma propre ile n'a pas bouge", JSON.stringify(Jeu.state.world.poses) == mine and not Expo.here() and main.expo._bar == null)
	await check("quarante piecettes pour la visite", int(Jeu.state.songes) == gold + Expo.PAR_VISITE)
	await check("le concours le sait", await _expo_says(["voir"], func(): return int(X.info.faites) == 1 and int(X.info.a_voir) == 0))
	X.trouble = ""
	X.visit()
	await check("plus rien a voir : on le dit", await wait(func(): return X.trouble != "" and not X.busy, 15.0) and not Expo.here())
	# --- lundi, chez Léa
	var r := HTTPRequest.new()
	add_child(r)
	r.request(fair + "/expo/avance?jours=7")      # serveur tout neuf à chaque essai : son horloge ne recule pas
	await r.request_completed
	r.queue_free()
	var mika: String = Settings.get_v("cle_expo")
	Settings.set_v("cle_expo", lea)
	Jeu.state.expo["prix"] = 0
	gold = int(Jeu.state.songes)
	await check("lundi : Lea est premiere (%s)" % str(X.info.get("dernier")), await _expo_says(["voir"], func(): return X.info.dernier.size() == 4 and int(X.info.dernier[0]) == 1))
	await check("sa coupe d'or est dans la reserve, avec 3000 piecettes", Jeu.stored("coupe_ile_or") == 1 and int(Jeu.state.songes) == gold + 3000)
	await _expo_says(["voir"], func(): return true)
	await check("une seule fois (%d coupe, %d piecettes de plus)" % [Jeu.stored("coupe_ile_or"), int(Jeu.state.songes) - gold], Jeu.stored("coupe_ile_or") == 1 and int(Jeu.state.songes) < gold + 6000)
	await pause(1.0)
	await shot("expo_prix")
	Settings.set_v("cle_expo", mika)
	main.phone.go_to("concours")
	await wait(func(): return main.panel is ExpoPanel and not X.busy and X.info.podium.size() >= 1, 15.0)
	await pause(0.6)
	await shot("expo_podium")
	await press_node(main.panel.find_child("Rang1", true, false))
	await check("l'ile gagnante se visite", await wait(func(): return Expo.here() and playing(), 60.0) and X.guest_of.podium)
	await pause(1.0)
	await shot("expo_gagnante")
	await press_node(main.expo._bar._door)
	await wait(func(): return main.mode == Main.Mode.DIALOGUE, 5.0)
	await talk_through(["Oui, larguez les amarres"], 3)
	await check("et l'on rentre par le bouton", await wait(func(): return not Jeu.away() and playing(), 60.0))
	Caisse.server = ""
	Porte.web_off = true


func e_palmares() -> void:
	## Le classement mondial. Sans internet, on dit pourquoi ; avec le serveur d'essai, on regarde, on participe, on se voit, on s'en va.
	await wait(playing, 8.0)
	on_day(AVRIL + 1, 11.0)
	Settings.set_v("classement", 0)
	main._open_friends()
	if not await check("la page Amis s'ouvre", await wait(func(): return main.panel is AmisPanel, 6.0)):
		return
	await pause(0.6)
	await shot("amis_classement")
	Porte.web_off = ranking == ""
	Settings.set_v("salon_internet", true)
	Caisse.server = ranking
	await press_text("Classement mondial")
	var p: PalmaresPanel = null
	for c in main.panel.get_children():
		if c is PalmaresPanel:
			p = c
	if not await check("le classement s'ouvre", p != null):
		return
	await pause(0.8)
	if ranking == "":
		await check("sans internet, on dit pourquoi (%s)" % p._note.text, "internet" in p._note.text and p.find_child("Participer", true, false) == null)
		await shot("classement_sans_internet")
		p.close()
		await pause(0.4)
		await shut()
		return
	await check("la liste arrive (%s)" % main.hall.trouble, await wait(func(): return not main.hall.lists.get("solo", {}).is_empty(), 15.0))
	await pause(0.5)
	await shot("classement")
	var d: Dictionary = main.hall.lists.solo
	var many := int(d.joueurs)
	await check("douze joueurs, du plus avance au moins avance", many >= 12 and d.moi.is_empty() and range(1, d.tete.size()).all(func(k: int) -> bool: return d.tete[k][5] <= d.tete[k - 1][5]))
	await check("rien n'est parti sans que je le demande", not Palmares.joined())
	await press_node(p.find_child("Participer", true, false))
	await check("me voila dans la liste", await wait(func(): return not main.hall.lists.get("solo", {}).get("moi", []).is_empty(), 15.0))
	d = main.hall.lists.solo
	var mine := Avancement.points(Avancement.counts())
	await check("le serveur compte comme le telephone (%d, %d) : niveau %d, %d %%" % [int(d.moi[5]), mine, int(d.moi[3]), int(d.moi[4])], int(d.moi[5]) == mine and int(d.moi[3]) == Jeu.level() and int(d.moi[4]) == Avancement.percent(Avancement.counts()) and d.moi[2] == Jeu.state.name and int(d.joueurs) == many + 1)
	await pause(0.6)
	await shot("classement_moi")
	await press_node(p.find_child("Detail", true, false))
	await pause(0.5)
	await shot("classement_detail")
	await press_node(p.find_child("Detail", true, false))
	await press_node(p.find_child("Liste_ile", true, false))
	await wait(func(): return main.hall.lists.has("ile"), 10.0)
	await pause(0.5)
	await shot("classement_iles")
	await press_node(p.find_child("Liste_solo", true, false))
	await wait(func(): return not main.hall.busy, 10.0)
	await press_node(p.find_child("Quitter", true, false))
	await pause(0.5)
	await shot("classement_quitter")
	await press_text("Effacer ma ligne")
	await check("ma ligne est effacee", await wait(func(): return main.hall.lists.has("solo") and main.hall.lists.solo.moi.is_empty() and int(main.hall.lists.solo.joueurs) == many, 15.0) and not Palmares.joined())
	p.close()
	await pause(0.4)
	Porte.web_off = true
	Caisse.server = ""
	await shut()


func e_nouvel_an() -> void:
	## La nuit du 31 décembre : on l'annonce à midi, on compte les dix dernières secondes, le ciel s'ouvre, et chaque jour vaut une piécette.
	await wait(playing, 8.0)
	var at := func(mo: int, y: int, d: int, h: int, mi: int, s: int) -> void:
		Clock.shift += float(Time.get_unix_time_from_datetime_dict({"year": y, "month": mo, "day": d, "hour": h, "minute": mi, "second": s})) - Clock.now()
		Clock.count()
	Jeu.state.calendrier.erase("an")
	Jeu.state.calendrier.erase("an_dit")
	at.call(12, 2026, 31, 15, 0, 0)
	await check("on l'annonce dans l'apres-midi", await wait(func(): return int(Jeu.state.calendrier.get("an_dit", 0)) == 2027, 70.0))      # les autres bandeaux passent d'abord
	await pause(0.8)
	await shot("nouvel_an_annonce")
	await wait(func(): return not main.news.busy(), 25.0)
	main.player.teleport(Vector2(main.walk.nearest_free(Vector2(2.0, 6.0))), Vector2(0, -1))
	main.cam.snap()
	var purse := int(Jeu.state.songes)       # sur une machine lente, le cadeau arrive pendant que l'on regarde le ciel
	at.call(12, 2026, 31, 23, 59, 47)
	await check("le compte a rebours", await wait_clock(func(): return is_instance_valid(main.new_year._sign) and main.new_year._sign.n <= 9))
	await shot("nouvel_an_neuf")
	await wait_clock(func(): return is_instance_valid(main.new_year._sign) and main.new_year._sign.n <= 2)
	await check("aucune autre nouvelle devant", not main.news.busy())
	await shot("nouvel_an_deux")
	await check("minuit : bonne annee", await wait_clock(func(): return is_instance_valid(main.new_year._card) and NouvelAn.sky))
	await pause(1.0)
	await check("le compte s'efface", not is_instance_valid(main.new_year._sign) and not main.news.busy())
	await shot("nouvel_an_minuit")
	await check("on peut regarder le ciel", await wait_clock(func(): return main.town._sky.enabled, 8.0))
	main.town._look_up()
	await pause(4.0)
	await shot("nouvel_an_ciel")
	await pause(2.5)
	await shot("nouvel_an_ciel_2")
	await talk_through([], 6)
	await wait(playing, 8.0)
	at.call(1, 2027, 1, 0, 0, 25)
	await check("365 piecettes, une seule fois", await wait(func(): return int(Jeu.state.songes) == purse + 365, 25.0))
	await pause(0.8)
	await shot("nouvel_an_cadeau")
	await pause(3.0)
	await check("pas deux fois", int(Jeu.state.songes) == purse + 365)
	at.call(1, 2027, 1, 0, 20, 0)
	await check("un quart d'heure plus tard, le ciel se repose", await wait(func(): return not NouvelAn.sky and not main.town._sky.enabled, 6.0))


func e_balade() -> void:
	## En solo : emmener un voisin derrière soi, en tandem, à moto, en voiture.
	await wait(playing, 8.0)
	on_day(AVRIL + 1, 11.0)
	_wheels({"tandem": 0, "moto": 1, "voiture": 0, "skateboard": 0}, "tandem")
	var v: Voisin
	for w: String in main.folk.all:
		var x := main.folk.all[w] as Voisin
		if x and w != "aubin" and Habitants.state(w) == "installe" and x.visible and not x.away:
			v = x
	if not await check("un voisin est dehors", v != null):
		return
	var spot_ := Vector2(1.5, 5.5)
	v.force_near(Vector2(main.walk.nearest_free(spot_)), Vector2(0, 1))
	main.player.teleport(Vector2(main.walk.nearest_free(spot_ + Vector2(0, 1.4))), Vector2(0, -1))
	main.cam.yaw = 0.3
	main.cam.dist = 8.0
	main.cam.snap()
	Vehicules.store().choix = "skateboard"
	await check("en skateboard, personne ne monte", main.pair.menu(v.id).is_empty())
	Vehicules.store().choix = "tandem"
	await check("en tandem, on peut proposer", main.pair.menu(v.id).size() == 1)
	var heart := Jeu.friendship(v.id)
	Jeu.set_flag("rencontre_" + v.id)
	Jeu.set_flag("emmenage_" + v.id)
	main._talk(v)
	await talk_through(["Tu viens faire un tour"])
	await check("%s grimpe derriere" % v.id, await wait(func(): return main.pair.neighbour == v.id and main.player.ride.id == "tandem" and main.player.ride.guest == v, 12.0))
	await pause(0.8)
	await shot("tandem_voisin")
	var from := main.player.pos2()
	for n in 12:
		await _roll_to(Vector2(2.0, 5.0) if n % 2 == 1 else Vector2(-6.0, 5.5), 6.0)
		if main.pair._run > 42.0:
			break
	await shot("tandem_roule")
	await check("il est toujours la (%.2f m)" % v.global_position.distance_to(main.player.global_position), main.player.ride.guest == v and v.global_position.distance_to(main.player.global_position) < 0.9 and main.pair._run > 40.0)
	main.wheels.toggle("moto")
	await check("changer d'engin le depose", await wait(func(): return main.pair.neighbour == "" and v.is_processing() and main.player.ride.id == "moto", 4.0))
	await check("il est debout a cote, plus ami qu'avant (%d, %d)" % [heart, Jeu.friendship(v.id)], v.inter.enabled and not main.walk.blocked(v.pos2(), 0.12) and Jeu.friendship(v.id) > heart and from != Vector2.INF)
	for k: String in ["moto", "voiture"]:
		main.wheels.step_off()
		await pause(0.3)
		main.wheels.toggle(k)
		main.pair._sit_behind(v)
		await pause(0.4)
		await _roll_to(main.player.pos2() + Vector2(4.0, 0.0))
		await shot(k + "_voisin")
		await check("%s : il tient bon" % k, main.player.ride.guest == v)
	main.wheels.step_off()
	await check("et l'on descend", await wait(func(): return main.pair.neighbour == "" and v.is_processing(), 4.0))
	await pause(1.0)
	await shot("balade_finie")


func _roll_to(there: Vector2, seconds := 9.0) -> void:
	## Au manche, tout droit.
	var t := 0.0
	while main.player.pos2().distance_to(there) > 1.3 and t < seconds:
		var d := (there - main.player.pos2()).normalized()
		var f := main.cam.forward2()
		main.hud.stick = Vector2(d.dot(Vector2(-f.y, f.x)), -d.dot(f)) * 0.9
		t += get_process_delta_time()
		await get_tree().process_frame
	main.hud.stick = Vector2.ZERO


# --- la Galerie des Merveilles ---------------------------------------------------------------------------------------------------------

func _article(id: String) -> void:
	## Choisit un article dans la vitrine, du bout du doigt s'il est à l'écran.
	var c: Control = main.panel.find_child("Carte_" + id, true, false)
	if c == null:
		await check("l'article %s est la" % id, false)
		return
	(main.panel as GaleriePanel)._sc.ensure_control_visible(c)
	await pause(0.3)
	await tap(c.get_global_transform() * (c.size * 0.5))
	await wait(func(): return main.panel is GaleriePanel and (main.panel as GaleriePanel).sel == id, 3.0)


func _digits(code: String) -> void:
	var s: SaisiePanel = main.panel.find_children("*", "SaisiePanel", true, false)[-1]
	s._field.text = code
	await pause(0.4)
	await press_node(s.find_child("Ok", true, false))


func e_galerie() -> void:
	var fam: String = Settings.get_v("code_famille")
	Settings.set_v("code_famille", "")
	Galerie.path = "user://galerie_parcours.json"
	if FileAccess.file_exists(Galerie.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Galerie.path))
	Galerie.forget()
	await check("la Galerie est au village", main.batiments.find("galerie") != "" and main.batiments.opened("galerie"))
	main._knock("galerie")
	await check("on entre", await wait(func(): return main.inside and main.room is LieuGalerie and playing(), 20.0))
	await pause(1.5)
	await shot("galerie")
	var kinds := {}
	for x: Interactable in main.room.inter.all():
		kinds[x.kind if x.kind != "rayon" else "rayon_" + String(x.data.rayon)] = not main.room.walk.blocked(x.stand, 0.18) and not main.room.walk.find_path(main.player.pos2(), x.stand).is_empty()
	await check("tout s'atteint : Opaline, le miroir, les cinq rayons et la porte (%s)" % ", ".join(kinds.keys().filter(func(k: String) -> bool: return not kinds[k])), kinds.size() == 8 and kinds.values().all(func(v: bool) -> bool: return v))
	var i := _in_room("hote")
	main.player.teleport(i.stand, Vector2(0, -1))
	await pause(0.5)
	main._act(i)
	await wait(func(): return main.box.is_open(), 5.0)
	await pause(0.8)
	await shot("opaline")
	var said := await talk_through(["Voir les merveilles"])
	await check("Opaline previent : de vrais euros, avec un adulte", said.any(func(t: String) -> bool: return t.contains("vrais euros") and t.contains("adulte")))
	await check("la vitrine s'ouvre", await wait(func(): return main.panel is GaleriePanel, 6.0))
	var p := main.panel as GaleriePanel
	await pause(0.8)
	await check("les vetements sont la, avec leur prix", p.tab == "vetements" and p._grid.get_child_count() == Galerie.shelf("vetements").size() and p._price.text.contains("€"))
	await check("sans Google Play, on ne peut rien acheter", p._buy.text == "Bientôt")
	await press_text("Bientôt")
	await pause(0.3)
	await check("et on dit pourquoi", p._note.text.contains("Google Play") and p.find_children("*", "Question", true, false).is_empty())
	await press_text("Légendaires")
	await pause(0.4)
	await check("le filtre trie", p._grid.get_child_count() == Galerie.shelf("vetements", "legendaire").size())
	await _article("tenue_phenix")
	await pause(1.0)
	await shot("vitrine")
	await press_text("Essayer")
	await check("on l'essaie sur soi", await wait(func(): return playing() and main.marvels.trying == "tenue_phenix" and main.player.avatar.look.top[0] == Galerie.fiche("tenue_phenix").tenue[0], 6.0))
	await check("mais ce n'est pas a nous", not Jeu.state.look.top[0].begins_with("g_phenix") and not Galerie.has("tenue_phenix"))
	await pause(1.2)
	await shot("essayage")
	await wait(playing, 6.0)
	await pause(1.6)
	var m := _in_room("miroir")
	main.player.teleport(m.stand, Vector2(0, -1))
	await pause(0.4)
	main._act(m)
	await pause(0.3)
	await check("le miroir la reprend", main.marvels.trying == "" and main.player.avatar.look.top == Jeu.state.look.top)
	# --- la même chose avec un magasin : un faux, qui ne prend pas d'argent, et un faux reçu signé avec notre propre clé
	var key := Crypto.new().generate_rsa(2048)
	Galerie.key = key.save_to_string(true)
	var shop := FauxMagasin.new()
	add_child(shop)
	Caisse.store = shop
	var box: Caisse = main.marvels.caisse
	box._connect_store()
	await check("la caisse ouvre", await wait(func(): return box.state == Caisse.Etat.PRETE and Galerie.prices.size() == Galerie.all().size(), 6.0))
	var c := _in_room("rayon")
	main.player.teleport(c.stand, Vector2(0, -1))
	main.marvels.open("speciaux")
	await wait(func(): return main.panel is GaleriePanel, 6.0)
	p = main.panel as GaleriePanel
	await _article("boule_ile")
	await pause(0.4)
	await check("le bouton dit « Acheter »", p._buy.text == "Acheter" and p._price.text.begins_with("1,00"))
	Settings.set_v("achats", false)
	await press_node(p._buy)
	await pause(0.3)
	await check("achats fermes par un parent : rien ne s'ouvre", p._note.text.contains("fermés") and p.find_children("*", "Question", true, false).is_empty())
	Settings.set_v("achats", true)
	Settings.set_v("achats_max", 10)
	await _article("oeuf_dragon")
	await press_node(p._buy)
	await wait(func(): return not p.find_children("*", "Question", true, false).is_empty(), 4.0)
	await pause(0.5)
	await shot("confirmation")
	var q: Question = p.find_children("*", "Question", true, false)[0]
	await check("une question, avec le prix et l'argent reel", q._text.contains("2,00") and q._text.contains("argent réel") and q._yes.contains("2,00"))
	await press_text("Non merci")
	await pause(0.6)
	await check("« Non merci » : rien ne part", box.busy == "" and shop.list.is_empty())
	await press_node(p._buy)
	await press_text("Payer")
	await check("au premier achat, un adulte choisit un code", await wait(func(): return not p.find_children("*", "SaisiePanel", true, false).is_empty(), 4.0) and shop.list.is_empty())
	await pause(0.5)
	await shot("code")
	await _digits("12")
	await pause(0.4)
	await check("deux chiffres ne suffisent pas", Settings.get_v("code_famille") == "" and box.busy == "")
	Caisse.server = "http://127.0.0.1:9"      # le serveur du jeu ne répond pas : on signera le reçu nous-mêmes
	await _digits("4821")
	await check("le code est garde, et le paiement part", Settings.get_v("code_famille") == Settings.family_code("4821") and await wait(func(): return shop.list.size() == 1, 6.0))
	await check("sans l'accord du serveur, rien n'est donne", await wait(func(): return box.busy == "", 20.0) and not Galerie.paid("oeuf_dragon") and p._note.text.begins_with("C'est payé"))
	await pause(0.3)
	await shot("paye_pas_encore_livre")
	var sign_ := func(ids: Array, packs: Array) -> Array:
		var now := int(Time.get_unix_time_from_system() * 1000.0)
		var r := JSON.stringify({"v": 1, "compte": Galerie.number(), "emis": now, "articles": ids.map(func(x: String) -> Array: return [x, now, "GPA.ESSAI", "paye"]), "pieces": packs})
		return [r, Marshalls.raw_to_base64(Crypto.new().sign(HashingContext.HASH_SHA256, r.sha256_buffer(), key))]
	var r: Array = sign_.call(["oeuf_dragon"], [])
	box._judged({"recu": r[0], "signature": Marshalls.raw_to_base64(PackedByteArray([1, 2, 3]))}, 200)
	await check("un recu mal signe ne donne rien", not Galerie.paid("oeuf_dragon") and Jeu.stored("oeuf_dragon") == 0)
	box._judged({"recu": r[0], "signature": r[1]}, 200)
	await pause(0.6)
	await check("le recu du serveur donne l'article, une fois", Galerie.paid("oeuf_dragon") and Jeu.stored("oeuf_dragon") == 1)
	await shot("a_toi")
	await check("la case dit « À toi »", (p.find_child("Carte_oeuf_dragon", true, false) as GaleriePanel.Carte).owned and p._buy.visible == false)
	Settings.set_v("achats_max", 10)
	await press_node(_tab_of(p, "compagnons"))
	await pause(0.4)
	await _article("phenix")
	await press_node(p._buy)
	await press_text("Payer")
	await wait(func(): return not p.find_children("*", "SaisiePanel", true, false).is_empty(), 4.0)
	await pause(0.4)
	await _digits("0000")
	await pause(0.5)
	await check("un mauvais code ne paie rien", box.busy == "" and shop.list.size() == 1)
	await _digits("4821")
	await wait(func(): return shop.list.size() == 2, 6.0)
	await wait(func(): return box.busy == "", 20.0)
	r = sign_.call(["oeuf_dragon", "phenix"], [["pack1", 5500, "pieces_5", 1, "GPA.PACK"]])
	var purse := int(Jeu.state.songes)
	box._judged({"recu": r[0], "signature": r[1]}, 200)
	await pause(0.5)
	await check("un pack se verse une fois", int(Jeu.state.songes) == purse + 5500 and Galerie.waiting().filter(func(w: Array) -> bool: return w[0] == "pack").is_empty())
	await check("le plafond du mois arrete la suite", Merveilles.why_not("faon_etoile").contains("plafond"))
	await press_node(_tab_of(p, "mes"))
	await pause(0.5)
	await shot("mes_achats")
	await check("mes achats : l'historique et ses commandes", p._list.get_children().any(func(n: Node) -> bool: return n is Label and (n as Label).text.contains("GPA.PACK")))
	await shut()
	await check("le compagnon arrive : on lui choisit un nom", await wait(func(): return main.panel is CompagnonPanel, 8.0))
	await pause(1.0)
	await shot("phenix_arrive")
	await press_text("Bienvenue")
	await check("il est la, et il nous suit", await wait(func(): return playing() and Compagnons.current().get("e", "") == "phenix", 8.0))
	await leave_shop()
	await pause(1.5)
	await check("il vole a cote de nous", main.pets.pet != null and main.pets.pet.bete.espece == "phenix" and main.pets.pet.bete.atours != null)
	await shot("phenix_dehors")
	# --- on remet tout comme avant
	Caisse.store = null
	Caisse.server = ""
	Galerie.key = "?"
	Galerie.prices.clear()
	box.state = Caisse.Etat.ABSENTE
	box._play = null
	box._todo.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Galerie.path))
	Galerie.path = Galerie.PATH
	Galerie.forget()
	Settings.set_v("achats_max", 0)
	Settings.set_v("code_famille", fam)


func _tab_of(p: Node, t: String) -> Bouton:
	for b: Bouton in p.find_children("*", "Bouton", true, false):
		if b.get_meta("tab", "") == t:
			return b
	return null


# --- sous le bateau : les abysses et leur temple ---------------------------------------------------------------------------------------------

func _give_boat() -> void:
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(16) + 5)
	Vehicules.store().a[Navigation.ID] = 0
	main.sea._moor()


func _sail_out() -> void:
	## Prend la barre et se met au large, loin de tout.
	var S := main.sea
	if not S.aboard():
		main.player.teleport(Vector2(main.places.pier.x - 0.4, main.places.pier.y + 9.6), Vector2(0, 1))
		await pause(0.3)
		main._act(S._boat_i)
		await wait(func(): return S.aboard() and not main._busy, 6.0)
	var far := Vector2.INF
	for r: float in [70.0, 76.0, 82.0]:
		for a in 24:
			var q := Vector2.from_angle(a * TAU / 24.0) * r
			if far == Vector2.INF and Navigation.offshore(main.walk, q) and Large.islet_at(q, 16.0) == "" and Navigation.deep(main.walk, q, 13.0):
				far = q
	main.player.global_position = Vector3(far.x, 0, far.y)
	main.player.dir = -far.normalized()
	main.cam.yaw = atan2(far.x, far.y) + 0.4
	main.cam.snap()
	await pause(0.6)


var n_over := 0                      ## photos prises au-dessus des objets du fond


func e_remonter() -> void:
	## Sortir de l'eau, avec de vrais doigts : le bouton « Remonter », en nageant jusqu'à la surface, de loin vers son bateau, et contre un ponton.
	await wait(playing, 8.0)
	var S := main.sea
	var A := main.abyss
	if not Jeu.state.outfits.has(Plongee.SUIT):
		Jeu.state.outfits.append(Plongee.SUIT)
	_give_boat()
	await _sail_out()
	await tap(main.hud._jump.get_global_transform() * (main.hud._jump.size * 0.5))
	await check("on saute du bateau", await wait(func(): return main.player.swimming and not main._busy, 5.0))
	await pause(0.6)
	A.dive()
	await check("au fond", await wait(func(): return main.inside and main.room is LieuAbysses and playing(), 14.0))
	await pause(0.8)
	await shot("remonter_au_fond")
	await press_text("Remonter")
	await check("le doigt sur « Remonter » : on sort de l'eau", await wait(func(): return not main.inside and playing(), 9.0) and main.player.swimming)
	if main.inside:
		await A.surface()
	await pause(0.5)
	# en nageant vers le haut
	A.dive()
	await wait(func(): return main.inside and main.room is LieuAbysses and playing(), 14.0)
	await pause(0.8)
	var n := 0
	while main.inside and playing() and n < 16:
		await tap(main.hud._jump.get_global_transform() * (main.hud._jump.size * 0.5))
		await pause(0.45)
		n += 1
	await check("on nage jusqu'a la surface, et l'on sort tout seul (%d battements)" % n, await wait(func(): return not main.inside and playing(), 8.0) and main.player.swimming)
	if main.inside:
		await A.surface()
	await pause(0.5)
	# au plus profond : on insiste, et l'on remonte aussi
	A.dive()
	await wait(func(): return main.inside and main.room is LieuAbysses and playing(), 14.0)
	A.air = 30.0
	_dive_to(main.room as LieuAbysses, Vector2(float((main.room as LieuAbysses).plan_.temple[0]), float((main.room as LieuAbysses).plan_.temple[1]) + 5.0))
	await pause(0.8)
	n = 0
	while main.inside and playing() and n < 16:
		await tap(main.hud._jump.get_global_transform() * (main.hud._jump.size * 0.5))
		await pause(0.45)
		n += 1
	await check("devant le temple aussi, on remonte en insistant (%d battements)" % n, await wait(func(): return not main.inside and playing(), 8.0) and main.player.swimming)
	if main.inside:
		await A.surface()
	await pause(0.5)
	# loin du bateau
	var spot: Vector2 = S.where()[0]
	var out := (main.player.pos2() - spot).normalized()
	main.player.follow(PackedVector2Array([spot + out * 9.0]))
	await wait(func(): return main.player.pos2().distance_to(spot) > 8.0, 9.0)
	await pause(0.6)
	await shot("remonter_loin_du_bateau")
	await press_text("Remonter à bord")
	await check("de loin, « Remonter à bord » : on nage jusqu'au bateau et l'on monte", await wait(func(): return S.aboard() and not main._busy, 14.0))
	if not S.aboard():
		return
	await pause(1.2)
	# contre le ponton : trop haut pour y marcher, on se hisse
	main.player.dismount()
	S.store().ou = []
	main.inter.only = []
	S._moor()
	var P := main.places.pier
	main.player.can_swim = true
	var wet := Vector2.INF
	for k in 16:
		for x: float in [1.7, 2.1, 2.5]:
			var q := Vector2(P.x + x, P.y + 10.0 - k * 0.5)
			if wet == Vector2.INF and main.walk.swimmable(q.x, q.y) and not main.walk.touches(q, 0.3) and main.walk.floor_at(q.x, q.y) < -100.0:
				wet = q
	main.player.afloat(wet, Vector2(-1, 0))
	await pause(0.8)
	await check("a cote du ponton, dans l'eau %s" % wet, main.player.swimming)
	await check("on propose de sortir de l'eau", await wait(func(): return main.current != null and main.current.kind == "berge" or button(func(b): return b.text == "Sortir de l'eau") != null, 4.0))
	await shot("remonter_ponton")
	await tap(main.hud._jump.get_global_transform() * (main.hud._jump.size * 0.5))
	await check("le bouton de saut hisse sur le ponton", await wait(func(): return not main.player.swimming and playing(), 5.0) and main.walk.height(main.player.pos2().x, main.player.pos2().y) > 0.2)
	await pause(1.4)
	await check("au sec, dans ses vetements", String(main.player.avatar.look.get("top", ["", 0])[0]) != Plongee.SUIT or String(Jeu.state.look.top[0]) == Plongee.SUIT)
	await shot("remonter_au_sec")


func e_abysses() -> void:
	## Sauter du bateau, nager autour, remonter à bord, plonger, ramasser, respirer les bulles, manquer d'air, s'équiper chez Boréal.
	await wait(playing, 8.0)
	var S := main.sea
	var A := main.abyss
	var worn: Dictionary = Jeu.state.look.duplicate(true)
	Jeu.state.outfits.erase(Plongee.SUIT)
	_give_boat()
	await _sail_out()
	await check("au large, sur son bateau", S.aboard() and Navigation.offshore(main.walk, main.player.pos2()))
	main.hud._jump.pressed.emit()
	await pause(0.6)
	await check("sans combinaison, on reste a bord", S.aboard() and main.hud._toasts.get_child_count() > 0)
	Jeu.state.outfits.append(Plongee.SUIT)
	await pause(0.3)
	main.hud._jump.pressed.emit()
	await pause(0.35)
	await shot("abysses_saut")
	await check("on saute a l'eau", await wait(func(): return main.player.swimming and not main._busy, 5.0) and not S.aboard())
	await pause(0.8)
	var spot: Vector2 = S.where()[0]
	await check("le bateau attend la ou on l'a laisse", is_instance_valid(S._boat) and spot.distance_to(main.player.pos2()) < 4.5 and S._boat.global_position.distance_to(Vector3(spot.x, 0, spot.y)) < 0.4)
	await check("en combinaison, au large", String(main.player.avatar.look.top[0]) == Plongee.SUIT and S.at_sea())
	var offers := func() -> Array: return [main.current.label if main.current else ""] + main.hud._more.map(func(b: Bouton) -> String: return b.text)
	await wait(func(): return "Plonger" in offers.call() and "Remonter à bord" in offers.call(), 4.0)
	await check("a cote du bateau, on peut plonger ou remonter a bord (%s)" % ", ".join(offers.call()), "Plonger" in offers.call() and "Remonter à bord" in offers.call())
	await shot("abysses_a_l_eau")
	# on ne s'eloigne pas au-dela d'une douzaine de metres
	var out := (main.player.pos2() - spot).normalized()
	main.hud.stick = Vector2.ZERO
	for k in 60:
		main.player.stick = out
		main.player.path = PackedVector2Array([main.player.pos2() + out * 3.0])
		main.player._path_i = 0
		await pause(0.12)
	await check("on nage autour du bateau, pas plus loin (%.1f m)" % main.player.pos2().distance_to(spot), main.player.pos2().distance_to(spot) > 8.0 and main.player.pos2().distance_to(spot) < 12.5 and main.player.swimming)
	main.player.stop_path()
	main.player.stick = Vector2.ZERO
	await pause(0.5)
	await check("loin du bateau, le grand bouton propose de plonger", await wait(func(): return main.current != null and main.current.kind == "abysse_plonger", 3.0))
	main.save()
	var kept := Vector2(Jeu.state.pos[0], Jeu.state.pos[1])
	await check("la partie s'enregistre au ponton, pas en pleine mer", kept.distance_to(S.shore_pos()) < 0.1)
	# remonter à bord, puis replonger
	main.player.go_to(spot + out * 2.6)
	await wait(func(): return main.player.pos2().distance_to(spot) < 3.0, 8.0)
	await pause(0.3)
	main._act(S._boat_i)
	await check("on remonte a bord", await wait(func(): return S.aboard() and not main._busy, 6.0))
	await pause(1.4)
	await check("et l'on retrouve ses vetements", main.player.avatar.look.top == worn.top and main.player.ride.id == "bateau")
	await shot("abysses_remonte")
	main.hud._jump.pressed.emit()
	await wait(func(): return main.player.swimming and not main._busy, 5.0)
	await pause(0.4)
	# en bas
	main.hud.second_pressed.emit("plonger_abysse")
	await check("on plonge dans les abysses", await wait(func(): return main.inside and main.room is LieuAbysses and playing(), 12.0))
	await pause(0.8)
	var L := main.room as LieuAbysses
	if not await check("le fond de la mer est la", L != null and is_instance_valid(A.ui) and L.finds.size() == Abysses.PRISES):
		return
	await check("sans equipement : trente secondes d'air (%.0f)" % Abysses.capacity(), Abysses.capacity() == Abysses.SOUFFLE and A.air > 26.0)
	await shot("abysses_fond")
	var a0 := A.air
	await pause(1.5)
	await check("l'air baisse (%.1f -> %.1f)" % [a0, A.air], A.air < a0 - 1.0 and A.air > a0 - 2.4)
	main._open_bag()
	await pause(0.5)
	a0 = A.air
	await pause(1.2)
	await check("sac ouvert, l'air ne bouge pas", main.panel != null and is_equal_approx(A.air, a0))
	main.panel.close()
	await wait(playing, 4.0)
	# ramasser
	A.air = 30.0
	var n: int = L.finds.keys()[0]
	var id: String = L.finds[n][2]
	var had := Jeu.total(id)
	_dive_to(L, Vector2(L.finds[n][0].position.x, L.finds[n][0].position.z) + Vector2(0, 1.0))
	await check("le bouton propose de ramasser", await wait(func(): return main.current != null and main.current.kind == "abysse_prise", 4.0))
	await shot("abysses_prise")
	main._act(main.current)
	await pause(0.7)
	await check("%s est dans le sac" % id, Jeu.total(id) == had + 1 and not L.finds.has(n) and Jeu.state.collection.has(id))
	# un battement de pieds
	var y0 := main.player.global_position.y
	main.hud._jump.pressed.emit()
	await pause(0.7)
	await check("un battement de pieds : on s'eleve (%.1f m)" % (main.player.global_position.y - y0), main.player.global_position.y > y0 + 0.8)
	# une huître
	A.air = 30.0
	var k: int = range(L.clams.size()).filter(func(i: int) -> bool: return (L.clams[i][1] as Node3D).visible)[0]
	var pearl: Interactable = L.clams[k][2]
	_dive_to(L, Vector2(pearl.pos.x - Interieur.ORIGIN.x, pearl.pos.z - Interieur.ORIGIN.z) + Vector2.from_angle(1.2) * 1.3)
	await check("l'huitre geante s'ouvre", await wait(func(): return pearl.enabled, 10.0))
	await pause(0.4)
	await shot("abysses_huitre")
	had = Jeu.total("perle_noire")
	if pearl.enabled:
		main._act(pearl)
	else:
		await wait(func(): return pearl.enabled, 10.0)
		main._act(pearl)
	await pause(0.4)
	await check("une perle noire", Jeu.total("perle_noire") == had + 1 and not pearl.enabled)
	# les bulles redonnent de l'air
	A.air = 9.0
	await pause(0.4)
	await shot("abysses_peu_d_air")
	_dive_to(L, Vector2(L.vents[1].x, L.vents[1].z) + Vector2(0.9, 0.0))
	await pause(1.6)
	await check("les bulles redonnent de l'air (%.0f s)" % A.air, A.air > 20.0)
	await shot("abysses_bulles")
	# le coffre de l'épave
	A.air = 30.0
	var gold := int(Jeu.state.songes)
	_dive_to(L, Vector2(L.coffre.position.x, L.coffre.position.z) + Vector2(0.6, 1.4))
	await wait(func(): return main.current != null and main.current.kind == "abysse_epave", 4.0)
	main._act(A._chest_i())
	await pause(0.8)
	await shot("abysses_epave")
	await check("le coffre de l'epave (+%d)" % (int(Jeu.state.songes) - gold), int(Jeu.state.songes) >= gold + 160 and not A._chest_i().enabled)
	# plus d'air
	var bag := Jeu.total("perle_noire")
	A.air = 1.2
	await check("sans air, on remonte tout seul", await wait(func(): return not main.inside and playing(), 14.0))
	await pause(0.6)
	await check("a cote du bateau, sans rien perdre", main.player.swimming and S.at_sea() and main.player.pos2().distance_to(spot) < 13.0 and Jeu.total("perle_noire") == bag and not is_instance_valid(A.ui))
	await shot("abysses_surface")
	# l'équipement de Boréal
	for d in 12:
		var ids: Array = Commerce.stock("couture", d, 16, "ete", 7).map(func(x: Dictionary) -> String: return x.id)
		if d % 4 == 0:
			await check("jour %d : tout l'equipement est chez Boreal" % d, ([Abysses.CASQUE] + Abysses.BOUTEILLES).all(func(w: String) -> bool: return "tenue:" + w in ids))
	Jeu.state.outfits.append(Abysses.CASQUE)
	await check("le casque : une minute", Abysses.capacity() == 60.0)
	var more := [90.0, 180.0, 360.0]
	for i in 3:
		Jeu.state.outfits.append(Abysses.BOUTEILLES[i])
		await check("%s : %.0f secondes" % [Abysses.BOUTEILLES[i], Abysses.capacity()], Abysses.capacity() == 60.0 + more[i])
	A.dive()
	await wait(func(): return main.inside and main.room is LieuAbysses and playing(), 12.0)
	await pause(2.6)
	L = main.room as LieuAbysses
	await check("casque et bouteille sont portes", main.player.avatar.look.hat[0] == Abysses.CASQUE and main.player.avatar.look.bag[0] == Abysses.BOUTEILLES[2] and A.air > 400.0)
	await check("il nage au-dessus du fond, pas dedans", absf(main.player.avatar.position.y) < 0.3 and main.player.global_position.y > L.sol.height(main.player.global_position.x, main.player.global_position.z) + 0.8)
	main.cam.yaw = 2.6
	main.cam.snap()
	await pause(0.5)
	await shot("abysses_equipement")
	main.cam.yaw = 0.3
	main.cam.snap()
	await pause(0.4)
	await shot("abysses_bouteilles")
	await check("ce qui est pris ne revient pas tout de suite", not L.finds.has(n) and L.finds.size() == Abysses.PRISES - 1)
	await _dive_over(L)
	if "dessus" in OS.get_cmdline_user_args():
		return
	# le temple, puis retour
	_dive_to(L, Vector2(float(L.plan_.temple[0]), float(L.plan_.temple[1]) + 2.4))
	await check("devant la grande porte", await wait(func(): return main.current != null and main.current.kind == "abysse_temple", 5.0))
	await check("un petit papier attend non loin de la porte", _thing("papier") != null or int(Telephone.store().papiers.get("abysses", 0)) > 0)
	await pause(0.6)
	await shot("abysses_temple")
	main._act(main.current)
	await check("on entre dans le temple", await wait(func(): return main.inside and main.room is LieuTemple and playing(), 14.0))
	await pause(0.8)
	await check("ici, on respire et on marche", not main.player.swimming and not main.player.aloft and not is_instance_valid(A.ui) and main.player.avatar.look.hat[0] == Abysses.CASQUE)
	await shot("temple_vestibule")
	main._go_out("abysses")
	await check("retour devant le temple, bouteilles pleines", await wait(func(): return main.inside and main.room is LieuAbysses and playing(), 12.0) and A.air > 400.0 and A._zone == 3)
	await pause(0.5)
	A.ui._up.pressed.emit()
	await check("le bouton Remonter ramene a la surface", await wait(func(): return not main.inside and playing(), 12.0) and main.player.swimming)
	main._act(S._boat_i)
	await wait(func(): return S.aboard() and not main._busy, 6.0)
	await pause(1.4)
	await check("a bord, au sec, dans ses vetements", main.player.avatar.look.top == worn.top and (main.player.avatar.look.hat as Array) == (worn.hat as Array) and absf(main.player.avatar.rotation.x) < 0.1)
	# retour au port
	main.player.global_position = Vector3(S.shore_pos().x - 1.9, 0, S.shore_pos().y + 1.6)
	await pause(0.8)
	S.land(S.landing())
	await wait(func(): return not S.aboard() and not main._busy, 6.0)
	await pause(0.4)
	await check("a terre : le bouton de saut resaute", not main.player.swimming and main.walk.raft.z == 0.0)


func _dive_to(L: LieuAbysses, p: Vector2) -> void:
	## Se place au fond, à cet endroit, sans quitter la nage.
	var q := L.sol.free_spot(L._w(p))
	main.player.global_position.x = q.x
	main.player.global_position.z = q.y
	main.player.stop_path()
	main.abyss._lift = 0.0
	main.abyss._vy = 0.0
	main.abyss._height(1.0)
	main.player.dir = (L._w(p) - q).normalized() if q.distance_to(L._w(p)) > 0.1 else Vector2(0, -1)
	main.cam.yaw = 0.3
	main.cam.snap()


func _dive_over(L: LieuAbysses) -> void:
	## On passe au-dessus de tout ; ce que l'on touche nous arrête.
	var pl := main.player
	var cross := func(at: Vector2, dir: Vector2, far: float, top: float, beyond := -1.0) -> Array:
		# de part et d'autre de cet endroit, tout droit ; « top » : hauteur à prendre avant, dans le monde
		pl.stop_path()
		_dive_to(L, at - dir * far - Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z))
		await pause(0.3)
		var t := 0.0
		while pl.global_position.y < top and t < 9.0:
			main.abyss.kick()
			await pause(0.25)
			t += 0.25
		var high := pl.global_position.y
		var side := 0.0
		t = 0.0
		var shot_ := false
		var end := far if beyond < 0.0 else beyond
		while (pl.pos2() - at).dot(dir) < end and t < 9.0:
			pl.path = PackedVector2Array([pl.pos2() + dir * 3.0])
			pl._path_i = 0
			await get_tree().process_frame
			t += get_process_delta_time()
			side = maxf(side, absf((pl.pos2() - at).dot(dir.orthogonal())))
			if not shot_ and (pl.pos2() - at).dot(dir) > -0.4 and top > -90.0:
				shot_ = true
				await shot("abysses_dessus_%d" % n_over)
				n_over += 1
		pl.stop_path()
		return [(pl.pos2() - at).dot(dir) >= end, side, high]
	var one := func(kind: String) -> Dictionary: return L.sol._blocs.filter(func(b: Dictionary) -> bool: return b.n == kind)[0]
	for q: Array in [["rocher_2", 3.4, Vector2(0, -1)], ["epave", 5.4, Vector2(0.5, -0.86)], ["arche_roche", 4.0, Vector2(0, -1)], ["temple_facade", 5.2, Vector2(0, -1)]]:
		var b: Dictionary = one.call(q[0])
		if q[0] == "rocher_2":           # un rocher loin des murailles
			b = L.sol._blocs.filter(func(x: Dictionary) -> bool: return x.n == "rocher_2" and range(-9, 10).all(func(k: int) -> bool: return range(-3, 4).all(func(j: int) -> bool: return L.sol.ground_ok(x.c.x + j * 0.5, x.c.y + k * 0.5))))[0]
		main.abyss.air = 300.0
		var r: Array = await cross.call(b.c, q[2], q[1], float(b.haut) + 0.15, 1.2 if q[0] == "temple_facade" else -1.0)      # derrière le temple, c'est la falaise
		await check("%s : on nage par-dessus, tout droit (monte a %.1f m, dessus a %.1f, ecart %.2f)" % [q[0], float(r[2]), float(b.haut), float(r[1])], r[0] and float(r[1]) < 0.6)
	main.abyss.air = 300.0
	var a: Dictionary = one.call("arche_roche")
	pl.global_position.y = 0.0
	var under: Array = await cross.call(a.c, Vector2(0, -1), 4.0, -99.0)
	await check("sous l'arche, on passe aussi (ecart %.2f)" % float(under[1]), under[0] and float(under[1]) < 0.4 and pl.global_position.y < float(a.haut) - 1.5)
	# un gros rocher, sans s'elever : il arrete, puis on en fait le tour
	var rock: Dictionary = one.call("colonne")
	_dive_to(L, (rock.c as Vector2) + Vector2(0.05, 3.0) - Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z))
	await pause(2.2)
	var near := 1e9
	for k in 60:
		pl.path = PackedVector2Array([rock.c])
		pl._path_i = 0
		await pause(0.03)
		near = minf(near, pl.pos2().distance_to(rock.c))
	pl.stop_path()
	await shot("abysses_touche")
	await check("une colonne : quand on la touche, elle arrete (a %.2f m)" % near, near > 0.5 and near < 1.3)


func e_temple() -> void:
	## Le donjon sous l'eau : cinq salles, le Roi Bernard, le coffre que l'on ouvre soi-même, la récompense et le petit poulpe.
	await wait(playing, 8.0)
	if not Jeu.state.outfits.has(Plongee.SUIT):
		Jeu.state.outfits.append(Plongee.SUIT)
	_give_boat()
	Defis.mine().temple.vaincus = 0
	Jeu.state.flags.erase("poulpe")
	main._gate = [Vector2(main.places.pier.x, main.places.pier.y + 4.0), Vector2(0, 1)]
	await main._go_in("temple")
	await wait(func(): return main.inside and main.room is LieuTemple and playing(), 12.0)
	await pause(0.8)
	var home := main.room as LieuTemple
	home.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "mosaique").map(func(i: Interactable) -> void: main._act(i))
	await check("la mosaique raconte la regle du jeu", await wait(func(): return main.box.is_open(), 5.0))
	await talk_through([], 6)
	await wait(playing, 6.0)
	var door: Interactable = home.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "porte_temple")[0]
	main._act(door)
	await check("la grande porte propose deux marees", await wait(func(): return main.panel is DefiPanel and main.panel.cards.size() == 2, 6.0))
	await pause(0.6)
	await shot("temple_choix")
	await press_text("Entrer")
	await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
	var g := main.defis.game as DonjonMarin
	if not await check("le donjon commence", g != null and g.war is GardiensMarins):
		return
	# trois chutes, et tout est à refaire : un message le dit, et l'on se retrouve devant la grande porte
	g.pool = 35
	var purse := int(Jeu.state.songes)
	var paid := int(Defis.mine().temple.n)
	for k in 3:
		await wait(func(): return g.war.down <= 0.0, 6.0)
		g.war.hearts = 1
		g.war._safe = 0.0
		g.war._wound(g.rel() + Vector2(1.0, 0.0))
		await pause(0.7)
		if k == 0:
			await check("sans coeurs, on tombe assis (%s)" % main.player.avatar.base_loop, main.player.avatar.base_loop == "sit_ground")
			await shot("temple_chute")
	await check("a la troisieme chute, le donjon s'arrete", g.failed and g.war.lost == 3)
	await shot("temple_troisieme_chute")
	await check("un message dit qu'il faut recommencer", await wait(func(): return main.panel is Question, 14.0))
	var gate: Vector2 = home.door_at(0) + Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	await check("on est devant la porte du donjon (a %.1f m), debout, et elle est refermee" % main.player.pos2().distance_to(gate), main.player.pos2().distance_to(gate) < 2.2 and not home.portes[0][3] and not main.player.floored)
	await check("ce que l'on a ramasse reste a nous (+%d), et la visite ne compte pas" % (int(Jeu.state.songes) - purse), int(Jeu.state.songes) > purse and int(Defis.mine().temple.n) == paid)
	await pause(0.6)
	await shot("temple_recommencer")
	await press_text("Recommencer")
	await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
	g = main.defis.game as DonjonMarin
	await check("et l'on repart de la premiere salle, avec trois chances", g != null and not g.failed and g.room == 0 and g.war.lost == 0 and g.war.hearts == Nuee.COEURS)
	var seen := {}
	var lost := 0
	var gold := int(Jeu.state.songes)
	var pets_ := Compagnons.all().size()
	for turn in 6:
		var walk_ := _manoir_robot(g)
		var me_ := g
		g.robot = func() -> Vector2:
			if me_.phase == "coffre":
				return (Vector2(home.tresor.position.x, home.tresor.position.z) - me_.rel()).normalized()
			return walk_.call()
		while is_instance_valid(g) and g.running and g.t < 900.0 and g.phase != "coffre":
			await pause(0.5)
			if not is_instance_valid(g) or not g.running:
				break
			if g.phase == "combat" and not seen.has(g.room) and g.war.foes.size() > 2 or g.room == 5 and not g.war.baron.is_empty() and not seen.has(5):
				seen[g.room] = true
				await pause(1.2)
				await shot("temple_salle_%d" % g.room)
				if is_instance_valid(g) and g.running and g.phase == "combat":
					await check("salle %d : la coquille se referme derriere nous" % g.room, not home.portes[g.room - 1][3])
			lost = g.war.lost if is_instance_valid(g) else lost
		if is_instance_valid(g) and g.phase == "coffre":
			break
		log_line("trois chutes : le joueur d'essai recommence (%d)" % (turn + 1))
		await wait(func(): return main.panel is Question, 14.0)
		await press_text("Recommencer")
		await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
		g = main.defis.game as DonjonMarin
	await check("les cinq salles du temple sont passees (%s)" % str(seen.keys()), seen.size() == 5)
	await check("le Roi Bernard est vaincu (%.0f s, assis %d fois), son coffre attend" % [g.t if is_instance_valid(g) else -1.0, lost], is_instance_valid(g) and g.won and g.phase == "coffre" and home.tresor.visible and not home.tresor.get_meta("ouvert"))
	await shot("temple_coffre_ferme")
	await check("on va l'ouvrir soi-meme", await wait(func(): return is_instance_valid(g) and g.opened, 20.0))
	await pause(1.7)
	await shot("temple_poulpe")
	await wait(func(): return main.panel is ConcertPanel, 12.0)
	await pause(1.6)
	await shot("temple_fin")
	await check("une grosse recompense (%d piecettes)" % (int(Jeu.state.songes) - gold), int(Jeu.state.songes) >= gold + Abysses.PREMIER and Jeu.total("couronne_bernard") >= 1 and Jeu.total("perle_noire") >= 3)
	await press_text("Terminer")
	await check("le petit poulpe veut un nom", await wait(func(): return main.panel is CompagnonPanel, 10.0))
	await pause(0.8)
	await shot("temple_compagnon")
	main.panel.close()
	await wait(func(): return Compagnons.all().size() == pets_ + 1, 6.0)
	await check("il est a nous, pour toujours", Compagnons.current().get("e", "") == "poulpe" and Jeu.flag("poulpe"))
	await wait(playing, 8.0)
	# la fois suivante, le coffre est moins rempli, et le poulpe ne revient pas
	await check("la premiere fois est passee", not Abysses.first_time())
	main.defis.begin("temple", 1)
	await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
	g = main.defis.game as DonjonMarin
	g.pool = 40
	gold = int(Jeu.state.songes)
	main.defis.ask_quit()
	await pause(0.6)
	await shot("temple_question")
	await press_text("Arrêter")
	await wait(func(): return main.panel is ConcertPanel, 10.0)
	await press_text("Terminer")
	await wait(playing, 8.0)
	await check("partir avant la fin garde ce que l'on a ramasse (+%d)" % (int(Jeu.state.songes) - gold), int(Jeu.state.songes) >= gold + 40)
	main._go_out("abysses")
	await wait(func(): return main.inside and main.room is LieuAbysses and playing(), 12.0)
	await main.abyss.surface()
	await wait(func(): return not main.inside and playing(), 12.0)
	await check("de retour sur l'ile, il nous suit", await wait(func(): return main.pets.pet != null and main.pets.pet.bete != null, 6.0))
	await pause(1.5)
	await shot("temple_poulpe_ile")


# --- les deux îles du bout du monde (0.25) -----------------------------------------------------------------------------------------------------

func _cime_act(kind: String, k := -1) -> Interactable:
	var l := main.inter.all().filter(func(i: Interactable) -> bool: return i.kind == kind and (k < 0 or int(i.data.get("k", -1)) == k))
	return null if l.is_empty() else l[0]


func _cime(id: String) -> void:
	## Une île du bout du monde : on y arrive, on voit tout, on ouvre la grande porte avec trois pierres de feu.
	await wait(playing, 8.0)
	Jeu.state.calendrier["train"] = -1
	Cimes.store(id)["faits"] = []
	Jeu.state.calendrier.get_or_add("iles", {}).erase(id)
	await main.travel.go(id)
	await check("%s : on y est" % id, await wait(func(): return playing() and main.data.id() == id, 60.0))
	await pause(1.2)
	await shot("%s_arrivee" % id)
	var L: Dictionary = main.data.layout
	var from := Vector2(L.depart[0], L.depart[1])
	var gate := Vector2(L.porte[0], L.porte[1] + 1.6)
	for q: Array in [["la grande porte", gate], ["la maison", Ermites.nook(Ermites.of(id))], ["le secret", Vector2(L.secret[0], L.secret[1])], ["la pierre", Vector2(L.stele[0], L.stele[1] + 1.4)]] + range(3).map(func(k: int) -> Array: return ["point %d" % k, Vector2(L[Cimes.ILES[id].points][k][0], L[Cimes.ILES[id].points][k][1])]):
		var way := main.walk.find_path(from, q[1])
		await check("%s : on peut marcher jusqu'a %s (%d pas, a %.1f m)" % [id, q[0], way.size(), way[-1].distance_to(q[1]) if not way.is_empty() else -1.0], not way.is_empty() and way[-1].distance_to(q[1]) < 1.9)
	await check("%s : %d decors poses" % [id, int(main.cimes.get_meta("decors", 0))], int(main.cimes.get_meta("decors", 0)) > 14)
	for v: Array in [[gate + Vector2(0, 5.5), 0.0, 15.0, 0.30, "porte"], [Vector2(L.cime[0], L.cime[1]) + Vector2(0, 42), 0.0, 24.0, 0.34, "montagne"], [Vector2(L.maison[0] + 1.5, L.maison[1] + 4.2), 0.2, 11.0, 0.40, "maison"], [Vector2(L.bassin[0] + 5.0, L.bassin[1] + 6.0), -0.4, 13.0, 0.5, "bassin"], [Vector2(L.secret[0] - 1.6, L.secret[1] + 2.0), 0.3, 11.0, 0.45, "secret"]]:
		await view(v[0] if not main.walk.blocked(v[0], 0.25) else Vector2(main.walk.nearest_free(v[0])), v[1], v[2], v[3])
		await shot("%s_%s" % [id, v[4]])
	var w := Ermites.of(id)
	await check("%s : %s est la" % [id, w], main.folk.all.has(w) and main.folk.all[w].visible)
	# la porte d'abord fermée
	main.player.teleport(gate, Vector2(0, -1))
	await pause(0.6)
	main._act(_cime_act("porte_cime"))
	await check("%s : la porte dit ce qu'il faut" % id, await wait(func(): return main.box.is_open(), 5.0))
	await talk_through([], 6)
	await wait(playing, 6.0)
	Jeu.home.sac.erase("pierre_feu") if Jeu.home.has("sac") else null
	for k in 3:
		var i := _cime_act("cle_cime", k)
		var p := Vector2(i.pos.x, i.pos.z)
		main.player.teleport(p + Vector2(0, 1.7) if not main.walk.blocked(p + Vector2(0, 1.7), 0.25) else Vector2(main.walk.nearest_free(p + Vector2(0, 1.7))), Vector2(0, -1))
		await pause(0.5)
		if k == 0:
			await shot("%s_cle_avant" % id)
		Jeu.add_item("pierre_feu", 1, true)
		var had := Jeu.total("pierre_feu")
		main._act(i)
		await check("%s : point %d fait, une pierre de feu en moins" % [id, k], await wait(func(): return Cimes.lit(id) == k + 1, 9.0) and Jeu.total("pierre_feu") == had - 1)
		await pause(1.9)
		await shot("%s_porte_%d" % [id, k + 1])
		await wait(playing, 16.0)
		if k == 0:
			await shot("%s_cle_apres" % id)
	await check("%s : la porte est ouverte" % id, Cimes.opened(id) and main.cimes._open >= 0.99)
	await view(gate + Vector2(0, 3.0), 0.0, 10.0, 0.30)
	await shot("%s_porte_ouverte" % id)
	await main._open_map()
	await pause(0.8)
	await shot("%s_carte" % id)
	await shut()


func e_volcan() -> void:
	await _cime("volcan")


func _slides(what: String, at: Vector2, way: Vector2, lo: float, hi: float) -> void:
	## Court dans cette direction, lâche le joystick, et mesure jusqu'où l'élan porte.
	main.player.teleport(at, way)
	main.cam.yaw = 0.0
	main.cam.snap()
	await pause(0.3)
	await check("%s : c'est de la glace (%.2f)" % [what, main.walk.slick(at.x, at.y) if not main.inside else main.room.walk.slick(at.x, at.y)], (main.walk if not main.inside else main.room.walk).slick(at.x, at.y) > 0.3)
	var c := Vector2(170, 430)
	touch(c, true)
	for k in 10:
		move(c + way * 9.0 * (k + 1), way * 9.0)
		await pause(0.05)
	await wait(func(): return main.player.speed > 2.2, 2.0)
	log_line("%s : a %.2f m du depart, %.2f m/s, mode %s, verrou %s, manche %s" % [what, at.distance_to(main.player.pos2()), main.player.speed, main.mode, main.player.locked, main.player.stick])
	touch(c + way * 90.0, false)
	await pause(0.1)
	var p0 := main.player.pos2()
	await pause(0.25)
	var loop := main.player.avatar.base_loop
	await shot("glisse_" + what)
	await wait(func(): return main.player.speed < 0.15, 6.0)
	var d := p0.distance_to(main.player.pos2())
	await check("%s : on glisse encore de %.2f m, puis on s'arrete (%s)" % [what, d, loop], d > lo and d < hi and main.player.speed < 0.3 and loop == "equilibre")


func e_glisse() -> void:
	## Sur toute la glace du Grand Froid, on glisse : le lac, le parvis devant la grande porte, et le sol du palais.
	await wait(playing, 8.0)
	Jeu.state.calendrier["train"] = -1
	Cimes.store("froid")["faits"] = [0, 1, 2]
	await main.travel.go("froid")
	await check("au Grand Froid", await wait(func(): return playing() and main.data.id() == "froid", 60.0))
	var L: Dictionary = main.data.layout
	var gate := Vector2(L.porte[0], L.porte[1])
	await view(gate + Vector2(0, 7.5), 0.0, 9.0, 0.26)
	await pause(0.8)
	await shot("glisse_porte")
	await view(gate + Vector2(0.4, 3.6), 0.0, 5.0, 0.20)
	await shot("glisse_porte_pres")
	await _slides("parvis", gate + Vector2(-2.2, 3.2), Vector2(1, 0), 0.8, 4.5)
	await _slides("lac", Vector2(L.bassin[0] - float(L.bassin[2]) * 0.6, L.bassin[1]), Vector2(1, 0), 0.8, 4.5)
	# sur la neige, le pied tient
	var q := gate + Vector2(5.5, 9.0)
	q = Vector2(main.walk.nearest_free(q)) if main.walk.blocked(q, 0.3) else q
	await check("a cote, la neige ne glisse pas", main.walk.slick(q.x, q.y) == 0.0)
	main._go_in("glacier")
	await check("on entre au palais", await wait(func(): return main.inside and main.room is LieuGlacier and playing(), 14.0))
	await pause(0.8)
	await shot("glisse_vestibule")
	await _slides("palais", main.player.pos2() + Vector2(-2.0, -1.2), Vector2(1, 0), 0.5, 3.0)
	main._go_out("")
	await check("et l'on ressort devant la porte", await wait(func(): return not main.inside and playing(), 14.0))
	await pause(0.6)
	await shot("glisse_sortie")


func e_froid() -> void:
	await _cime("froid")


func e_lave() -> void:
	## La coulée du volcan, vue de partout : en haut, là où elle tombe, sous les ponts, dans la plaine, à la mer, de jour puis de nuit.
	await wait(playing, 8.0)
	Saison.force_meteo = "soleil"
	on_day(AVRIL, 11.0)
	Jeu.state.calendrier["train"] = -1
	await main.travel.go("volcan")
	if not await check("sur l'ile du Volcan", await wait(func(): return playing() and main.data.id() == "volcan", 60.0)):
		return
	main.news.hold = true
	var la: Lave = main.cimes.lava
	await check("la coulee : ruban, bourrelets, lueur, etincelles", la != null and ["Coulee", "Bourrelets", "Lueur", "Etincelles"].all(func(n: String) -> bool: return la.get_node_or_null(n) != null))
	var L: Dictionary = main.data.layout
	# rien ne dépasse des ponts, et l'on y passe toujours à pied
	for b: Array in L.ponts:
		var yaw := deg_to_rad(float(b[2]))
		var a1 := Vector2(b[0], b[1]) + Vector2(0, 3.6).rotated(-yaw)
		var a2 := Vector2(b[0], b[1]) + Vector2(0, -3.6).rotated(-yaw)
		await check("on passe le pont (%.0f, %.0f)" % [b[0], b[1]], main.walk.connected(a1, a2) and main.walk.path_length(a1, a2) < 12.0)
	var cam := Camera3D.new()
	cam.fov = 52.0
	cam.near = 0.1
	cam.far = 280.0
	main.add_child(cam)
	for hour: float in [11.0, 23.0]:
		Clock.hour = hour
		await pause(0.8)
		for v: Array in [[3, 5.5, 2.6, "haut"], [33, 8.5, 2.2, "chute"], [47, 6.5, 3.4, "pont"], [60, 5.0, 2.4, "plaine"], [80, 7.5, 2.6, "pente"], [104, 6.5, 3.2, "bas"], [132, 7.0, 3.0, "mer"]]:
			var k := mini(int(v[0]), la.line.size() - 3)
			var mid: Vector3 = la.line[k]
			var ahead := (la.line[k + 2] - la.line[maxi(k - 2, 0)]).normalized()
			var side := ahead.cross(Vector3.UP).normalized()
			# d'en bas de la pente, un peu de côté, à hauteur de personnage debout
			var eye := mid + ahead * float(v[1]) + side * 2.6
			eye.y = maxf(main.data.height(eye.x, eye.z), mid.y if float(v[2]) > 3.0 else -9.0) + float(v[2])
			main.player.teleport(Vector2(main.walk.nearest_free(Vector2(mid.x, mid.z) + Vector2(side.x, side.z) * 3.2)), Vector2(-side.x, -side.z))
			cam.look_at_from_position(eye, mid + Vector3(0, -0.2, 0))
			cam.make_current()
			main.news.clear()
			main.hud.visible = false
			await pause(1.6)
			main.news.clear()
			cam.make_current()
			await shot("lave_%s_%s" % [v[3], "nuit" if hour > 20.0 else "jour"])
			main.hud.visible = true
	main.cam.cam.make_current()
	cam.queue_free()
	await check("des bulles gonflent", la._bubbles.size() == Lave.BULLES)
	Saison.force_meteo = ""


func e_portes_ville() -> void:
	## En sortant de chaque bâtiment de la grande ville, on se voit : pas d'arbre ni de poteau juste devant la caméra.
	await _to_town()
	for b: String in main.batiments.nodes:
		var at := main.batiments.threshold(b)
		if at == Vector2.INF:
			continue
		var face := main.batiments.facing_of(b)
		main.player.teleport(at, face)
		main.cam.yaw = atan2(face.x, face.y) + 0.25
		main.cam.snap()
		main.news.clear()
		await pause(0.9)
		await shot("porte_%s" % b)


func e_cartes() -> void:
	## Les cartes des îles, chez Nérée : la toute dernière se voit, et elle répond au doigt.
	await wait(playing, 8.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(24))
	Jeu.state.calendrier["train"] = -1
	main._go_in("port")
	await wait(func(): return main.inside and playing(), 12.0)
	main._open_panel(main.travel._choice())
	await pause(0.6)
	await shot("voyages_choix")
	var p := main.panel as ChoixPanel
	if not await check("les cartes des iles s'ouvrent", p != null):
		return
	var view_ := p._sc.get_global_rect()
	var all: Array = p.find_children("*", "Tuile", true, false)
	for t: Tuile in all:
		var r := t.get_global_rect()
		print("[parcours] carte « %s » %s, ouverte %s ; fenetre %s" % [t.title, r, t.on, view_])
	await check("cinq iles", all.size() == Voyages.ILES.size())
	await press_tile(Voyages.ILES["froid"].nom)
	await check("la derniere carte nous emmene", await wait(func(): return Jeu.dream() and main.data.id() == "froid" and playing(), 60.0))
	await shot("voyages_froid")


func _donjon_cime(lieu: String) -> void:
	## La Forge ou le Palais de glace, du vestibule au familier que l'on baptise.
	var id := Cimes.isle_of(lieu)
	var kind: String = Cimes.ILES[id].bete
	await wait(playing, 8.0)
	if main.data.id() != id:
		Jeu.state.calendrier["train"] = -1
		await main.travel.go(id)
		await wait(func(): return playing() and main.data.id() == id, 60.0)
	Cimes.store(id)["faits"] = [0, 1, 2]
	Defis.mine()[lieu].vaincus = 0
	Jeu.state.flags.erase(kind)
	var gate: Array = main.data.layout.porte
	main.player.teleport(Vector2(main.walk.nearest_free(Vector2(gate[0], gate[1] + 1.8))), Vector2(0, -1))      # on entre par la grande porte : c'est là que l'on ressortira
	await pause(0.3)
	await main._go_in(lieu)
	await wait(func(): return main.inside and main.room is LieuTemple and playing(), 12.0)
	await pause(0.8)
	await shot(lieu + "_vestibule")
	var home := main.room as LieuTemple
	main._act(home.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "mosaique")[0])
	await check(lieu + " : l'image du vestibule raconte la regle du jeu", await wait(func(): return main.box.is_open(), 5.0))
	await talk_through([], 6)
	await wait(playing, 6.0)
	main._act(home.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "porte_temple")[0])
	await check(lieu + " : la porte propose deux niveaux", await wait(func(): return main.panel is DefiPanel and main.panel.cards.size() == 2, 6.0))
	await pause(0.6)
	await shot(lieu + "_choix")
	await press_text("Entrer")
	await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
	var g := main.defis.game as DonjonCime
	if not await check(lieu + " : le donjon commence", g != null and g.war is BetesCimes):
		return
	var seen := {}
	var gold := int(Jeu.state.songes)
	var pets_ := Compagnons.all().size()
	for turn in 8:
		var walk_ := _manoir_robot(g)
		var me_ := g
		g.robot = func() -> Vector2:
			if me_.phase == "coffre":
				return (Vector2(home.tresor.position.x, home.tresor.position.z) - me_.rel()).normalized()
			return walk_.call()
		while is_instance_valid(g) and g.running and g.t < 900.0 and g.phase != "coffre":
			await pause(0.5)
			if not is_instance_valid(g) or not g.running:
				break
			if g.phase == "combat" and not seen.has(g.room) and g.war.foes.size() > 2 or g.room == 5 and not g.war.baron.is_empty() and not seen.has(5):
				seen[g.room] = true
				await pause(1.4)
				await shot("%s_salle_%d" % [lieu, g.room])
			if g.room == 5 and is_instance_valid(g.war) and (g.war as BetesCimes)._rain.size() > 2 and not seen.has("pluie"):
				seen["pluie"] = true
				await shot(lieu + "_pluie")
			if g.room == 5 and g.war.baron.get("step", "") == "glisse" and not seen.has("glisse"):
				seen["glisse"] = true
				await shot(lieu + "_glisse")
		if is_instance_valid(g) and g.phase == "coffre":
			break
		log_line("trois chutes : le joueur d'essai recommence (%d)" % (turn + 1))
		await wait(func(): return main.panel is Question, 14.0)
		await press_text("Recommencer")
		await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
		g = main.defis.game as DonjonCime
	await check("%s : les cinq salles sont passees (%s)" % [lieu, str(seen.keys())], range(1, 6).all(func(k: int) -> bool: return seen.has(k)))
	await check("%s : %s est vaincu (%.0f s), son coffre attend" % [lieu, Cimes.ILES[id].chef, g.t if is_instance_valid(g) else -1.0], is_instance_valid(g) and g.won and g.phase == "coffre" and home.tresor.visible)
	await check(lieu + " : on va l'ouvrir soi-meme", await wait(func(): return is_instance_valid(g) and g.opened, 20.0))
	await pause(1.7)
	await shot(lieu + "_coffre")
	await wait(func(): return main.panel is ConcertPanel, 12.0)
	await pause(1.6)
	await shot(lieu + "_fin")
	var dot: Array = Cimes.DOTS[id]
	await check("%s : une grosse recompense (%d piecettes) et tout le butin" % [lieu, int(Jeu.state.songes) - gold], int(Jeu.state.songes) >= gold + Cimes.PREMIER[id] and dot.all(func(d: Array) -> bool: return Jeu.stored(d[0]) + Jeu.count(d[0]) >= int(d[1])))
	await press_text("Terminer")
	await check(lieu + " : le nouveau familier veut un nom", await wait(func(): return main.panel is CompagnonPanel, 10.0))
	await pause(0.8)
	await shot(lieu + "_familier")
	main.panel.close()
	await wait(playing, 10.0)
	await check("%s : %s nous suit" % [lieu, kind], Compagnons.all().size() == pets_ + 1 and Compagnons.all().any(func(p: Dictionary) -> bool: return p.e == kind))
	await main._go_out()
	await wait(playing, 10.0)
	var L: Dictionary = main.data.layout
	await check(lieu + " : on ressort devant la grande porte, avec lui", not main.inside and main.player.pos2().distance_to(Vector2(L.porte[0], L.porte[1])) < 4.5 and main.pets.pet != null)
	var from := main.player.pos2()
	for q: Array in [["le ponton", Vector2(L.depart[0], L.depart[1])], ["l'ermite", Quetes.place("pas:quiz_" + Ermites.of(id), main)]]:
		var way := main.walk.find_path(from, q[1])
		await check("%s : de la, on va a pied jusqu'a %s (%s, %s, bloque %s, %d pas)" % [lieu, q[0], from.snappedf(0.1), (q[1] as Vector2).snappedf(0.1), main.walk.blocked(from, 0.2), way.size()], not way.is_empty() and way[-1].distance_to(q[1]) < 3.0)
	await pause(1.5)
	await shot(lieu + "_dehors")


func e_forge() -> void:
	await _donjon_cime("forge")


func e_glacier() -> void:
	await _donjon_cime("glacier")


func _ask_hermit(who: String) -> void:
	## « Viens habiter sur mon île ! », comme un vrai joueur : on s'approche, on parle, on choisit.
	var v: Voisin = main.folk.all[who]
	v.force_near(Vector2(main.walk.nearest_free(v.pos2())), Vector2(0, 1))
	v._timer = 60.0
	main.player.teleport(_beside(v.pos2()), Vector2(-0.2, -1))
	await catch_up(v)
	await act()
	await wait(func(): return main.box.is_open(), 6.0)
	await talk_through(["Viens habiter"], 14)


var hermits := ["escarbille", "gresil"]


func e_ermites() -> void:
	## Trois séries de cinq questions : on se trompe, on attend, on réussit, et il fait ses valises.
	for who: String in hermits:
		var id := Ermites.isle(who)
		await wait(playing, 8.0)
		Jeu.state.calendrier["train"] = -1
		if main.data.id() != id:
			await main.travel.go(id)
			await wait(func(): return playing() and main.data.id() == id, 60.0)
		Jeu.state.get_or_add("ermites", {}).erase(who)
		Jeu.state.habitants.erase(who)
		Jeu.state.flags.erase("rencontre_" + who)
		Residents.store().erase("attendu")
		await pause(1.0)
		await _ask_hermit(who)
		await wait(playing, 8.0)
		await check("%s : on a fait connaissance" % who, Jeu.flag("rencontre_" + who))
		await _ask_hermit(who)
		await check("%s : les questions commencent" % who, await wait(func(): return main.panel is QuizPanel, 8.0))
		var p := main.panel as QuizPanel
		if p == null:
			continue
		await pause(0.7)
		await shot("quiz_%s_debut" % who)
		await press_text("C'est parti")
		await pause(0.4)
		await shot("quiz_%s_question" % who)
		# deux erreurs : la série est perdue jusqu'au prochain tour
		for k in 2:
			var x := Ermites.question(who, p.course)
			p._answer((int(x.bon) + 1) % 3)
			await pause(0.4)
			if k == 0:
				await shot("quiz_%s_erreur" % who)
			await press_node(p._next)
			await pause(0.4)
		await check("%s : deux erreurs, et l'on attend" % who, Ermites.done(who) == 0 and not Ermites.may_try(who) and p._step == "bilan")
		await shot("quiz_%s_rate" % who)
		await press_text("D'accord")
		await talk_through([], 8)
		await wait(playing, 8.0)
		await _ask_hermit(who)
		await check("%s : pas deux essais dans la meme demi-heure" % who, not main.panel is QuizPanel)
		await wait(playing, 8.0)
		Ermites.store(who)["rate"] = -1
		await _ask_hermit(who)
		await wait(func(): return main.panel is QuizPanel, 6.0)
		p = main.panel as QuizPanel
		if p == null:
			await check("%s : la fenetre revient" % who, false)
			continue
		await pause(0.6)
		await press_text("C'est parti")
		await pause(0.4)
		for serie in 3:
			for k in 5:
				p._answer(int(Ermites.question(who, p.course).bon))
				await pause(0.3)
				if serie == 0 and k == 1:
					await shot("quiz_%s_bonne" % who)
				await press_node(p._next)
				await pause(0.3)
			await check("%s : serie %d reussie" % [who, serie + 1], Ermites.done(who) == serie + 1)
			if serie < 2:
				await press_text("Continuer")
				await pause(0.3)
		await shot("quiz_%s_gagne" % who)
		await press_text("Alors, tu viens")
		await wait(func(): return main.panel == null and main.box.is_open(), 6.0)
		await pause(0.8)
		await shot("quiz_%s_accepte" % who)
		await talk_through(["Marché"], 10)
		await check("%s : la valise est prete, il arrive au prochain tour" % who, await wait(func(): return Residents.awaited() == who, 6.0))
		await wait(playing, 8.0)


# --- 0.25 -----------------------------------------------------------------------------------------------------------------------

func _known(n := 12) -> void:
	## Une île où l'on connaît déjà du monde, pour essayer le téléphone et la suite.
	await wait(playing, 8.0)
	for w: String in ["aubin", "grisou", "brume", "neree", "kaki", "quasar", "honore", "boreal", "clapotine", "samare", "ventose"].slice(0, n):
		Jeu.set_flag("rencontre_" + w)
	Jeu.state["started"] = true


func e_telephone() -> void:
	## Le téléphone : l'écran d'accueil, un message et sa réponse, un appel, les nouveautés, un papier caché et son code, la météo.
	await _known()
	main.nouvelles.refresh()
	await check("le bouton du telephone est a l'ecran", await wait(func(): return main.hud._phone.visible, 8.0))
	Telephone.store().fils.clear()
	Telephone.store().att.clear()
	Telephone.store().faits.clear()
	for w: String in ["grisou", "neree", "brume"]:
		await check("%s ecrit" % w, Telephone.receive(w) == w)
	Nouvelles.write("La piscine", "Avec son grand toboggan. Aubin a les plans, à la mairie.", "piscine")
	main.nouvelles.refresh()
	await check("la pastille compte ce qui attend (%d)" % main.hud._phone.badge, main.hud._phone.badge >= 4)
	await pause(0.4)
	await shot("tel_ecran")
	await press_node(main.hud._phone)
	if not await check("le telephone s'ouvre", await wait(func(): return main.panel is TelephonePanel, 6.0)):
		return
	await pause(0.6)
	await shot("tel_accueil")
	await press_card_app("messages")
	if await check("les messages s'ouvrent", await wait(func(): return main.panel is MessagesPanel, 6.0)):
		var p := main.panel as MessagesPanel
		p.choose("grisou")
		await pause(0.6)
		await shot("tel_messages")
		var t := Telephone.text_of(Telephone.store().att.grisou)
		await press_text(t.r[0][0])
		await check("on repond, et il reagit", await wait(func(): return (Telephone.store().fils.grisou as Array).size() == 3 and not Telephone.store().att.has("grisou"), 6.0))
		await pause(0.6)
		await shot("tel_reponse")
		await shut()
	for page: Array in [["nouvelles", "nouveautes"], ["codes", "codes"], ["meteo", "meteo"], ["appels", "appels"]]:
		await wait(playing, 6.0)
		main.phone.open(page[0])
		await pause(0.8)
		await shot("tel_" + page[1])
		if page[0] != "appels":
			await shut()
	var a := main.panel as AppelsPanel
	if await check("le carnet d'adresses s'ouvre", a != null):
		a.choose("kaki" if a.tab == "ile" else a.sel)
		await pause(0.3)
		await press_text("Appeler")
		await check("ça sonne", await wait(func(): return main.panel is AppelPanel, 6.0))
		await pause(0.8)
		await shot("tel_sonne")
		var q := main.panel as AppelPanel
		if q:
			await wait(func(): return q._state != "sonne", 8.0)
			await pause(1.6)
			await shot("tel_appel")
			if q._state == "parle":
				await press_text("Raconte une blague")
				await pause(1.0)
				await press_text("Je donne ma langue")
				await pause(1.4)
				await shot("tel_blague")
				await press_text("Viens me voir")
				await pause(1.4)
				await shot("tel_viens")
				if not main.phone._coming.is_empty():
					await press_text("À tout de suite")
					await wait(playing, 6.0)
					var who: String = main.phone._coming.v
					await check("%s vient nous trouver" % who, await wait(func(): return main.folk.all[who].pos2().distance_to(main.player.pos2()) < 3.2, 70.0))
					await pause(0.8)
					await shot("tel_arrive")
				else:
					await shut()
			else:
				await shut()
	await wait(playing, 8.0)


func press_card_app(id: String) -> void:
	## Touche une application du téléphone.
	for c: Case in main.panel.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is TelephonePanel.AppliCase):
		if c.get_meta("id", "") == id:
			await tap(c.get_global_transform() * (c.size * 0.5))
			return
	await check("l'application « %s »" % id, false)


func e_papier() -> void:
	## Le petit papier caché sur l'île : on le trouve à pied, et son code donne un cadeau.
	await _known()
	Telephone.store().papiers.erase("ile")
	main.phone.clear()
	main.phone.load_world()
	var n: Interactable = main.phone._notes[0] if not main.phone._notes.is_empty() else null
	if not await check("un papier est cache sur l'ile", n != null):
		return
	await check("un autre sur l'ilot de Maitre Rebus", main.phone._notes.size() == 2 and main.phone._notes[1].data.ou == "enigmes" and Vector2(main.phone._notes[1].pos.x, main.phone._notes[1].pos.z).distance_to(Large.center("enigmes")) < 8.0)
	for p: Dictionary in Db.telephone.papiers:
		await check("le papier %s : un code, un indice, un cadeau" % p.ou, Db.items.has(p.objet) and String(p.indice).length() > 10 and Telephone.plain(p.mot) != "")
	var at := Vector2(n.pos.x, n.pos.z)
	await check("on y arrive a pied", not main.walk.find_path(Main.START, at).is_empty())
	main.player.teleport(at + Vector2(0.8, 0.9), Vector2(-0.6, -0.8))
	main.cam.snap()
	await pause(1.0)
	await shot("papier")
	main.phone.act(n)
	await pause(0.8)
	await shot("papier_lu")
	await talk_through([], 8)
	await wait(playing, 8.0)
	await check("le code est note", int(Telephone.store().papiers.get("ile", 0)) == 1)
	var gold := int(Jeu.state.songes)
	main.phone.open("codes")
	await wait(func(): return main.panel is CodesPanel, 6.0)
	await press_text("Taper un code")
	await wait(func(): return main.find_child("Ok", true, false) != null, 5.0)
	var f := main.panel.find_children("*", "LineEdit", true, false)
	if await check("la case pour ecrire", f.size() == 1):
		(f[0] as LineEdit).text = "aube 77"
		await pause(0.3)
		await shot("code_tape")
		await press_text("Valider")
		await pause(1.2)
		await shot("code_bon")
		await check("le cadeau est la (%d piecettes)" % (int(Jeu.state.songes) - gold), int(Jeu.state.songes) >= gold + 600 and int(Telephone.store().papiers.ile) == 2)
		await press_text("Merci")
		await check("un code ne sert qu'une fois", not Telephone.enter_code("AUBE-77").ok)
	await pause(0.5)
	await shut()
	await wait(playing, 8.0)


func e_sentier() -> void:
	## « Me guider » : le chemin de lumière jusqu'à la quête suivie.
	await _known()
	Settings.set_v("sentier", false)
	Quetes.follow("lieu:musee" if Quetes.open_("lieu:musee") else "")
	main._refresh_goal()
	await check("le bouton « Me guider » est la", await wait(func(): return main.hud._lead.visible, 8.0))
	await pause(0.4)
	await shot("guide_bouton")
	await press_node(main.hud._lead)
	await check("le chemin s'allume", await wait(func(): return main.trail._mm.multimesh.visible_instance_count > 3, 6.0))
	await pause(0.8)
	await shot("guide_chemin")
	var goal := main.trail.target
	var way := main.walk.find_path(main.player.pos2(), goal)
	await check("il mene bien a la quete (%.0f m)" % main.trail.far, not way.is_empty() and way[-1].distance_to(goal) < 3.0)
	if not way.is_empty():
		main.player.teleport(way[maxi(0, way.size() - 2)], (goal - way[maxi(0, way.size() - 2)]).normalized())
		main.cam.snap()
		await pause(1.4)
		await shot("guide_etoile")
	await press_node(main.hud._lead)
	await check("on l'eteint pareil", await wait(func(): return main.trail._mm.multimesh.visible_instance_count == 0, 4.0))
	Quetes.follow("")
	await _to_water()


func _to_water() -> void:
	## « Me guider » mène au bord de l'eau, d'où que l'on soit : pour pêcher, et pour boire. Arrivé là, le bouton est bien proposé.
	var r := RandomNumberGenerator.new()
	r.seed = 27
	var bad := []
	var n := 0
	var slow := 0
	if not Jeu.made("canne"):
		Jeu.state.outils.append("canne")
	for k in 400:
		if n >= 24:
			break
		var p := Vector2(r.randf_range(-60.0, 60.0), r.randf_range(-66.0, 44.0))
		if not main.walk.ground_ok(p.x, p.y) or main.walk.blocked(p, 0.4) or not main.walk.connected(p, Main.START):
			continue
		n += 1
		var step: String = ["pas:boire", "pas:poisson"][n % 2] if Ventre.on() else "pas:poisson"      # sur l'île terminée, ni faim ni soif
		main.player.teleport(p, Vector2(0, 1))
		Jeu.state.ventre.soif = 50.0
		await pause(0.15)
		var t0 := Time.get_ticks_usec()
		var to := Quetes.place(step, main)
		slow = maxi(slow, int((Time.get_ticks_usec() - t0) / 1000.0))
		if to == Vector2.INF:
			bad.append("%s depuis %s : aucun endroit" % [step, p.round()])
			continue
		var way := main.walk.find_path(p, to)
		if way.is_empty() or way[-1].distance_to(to) > 1.5:
			bad.append("%s depuis %s : pas de chemin jusqu'a %s" % [step, p.round(), to.round()])
			continue
		main.player.teleport(way[-1], (to - way[-1]).normalized() if to.distance_to(way[-1]) > 0.2 else Vector2(0, 1))
		if Quetes.place(step, main).distance_to(to) > 3.0:
			bad.append("%s depuis %s : l'endroit a change en y allant" % [step, p.round()])
		var want: String = {"pas:boire": "boire", "pas:poisson": "eau_peche"}[step]
		var ok := false
		for a in (1 if want == "boire" else 8):      # pour pêcher, on se tourne vers l'eau ; pour boire, peu importe où l'on regarde
			main.player.dir = Vector2.from_angle(a * TAU / 8.0)
			main.player.rotation.y = atan2(main.player.dir.x, main.player.dir.y)
			if await wait(func(): return main.meals._place.enabled if want == "boire" else main.fishing._place.enabled, 0.5):
				ok = true
				break
			if want == "boire" and main.fishing._place.enabled and main.meals._fresh() != Vector2.INF:
				ok = true                    # la canne est proposée, et « Boire » est le petit bouton à côté
				break
		if not ok:
			bad.append("%s depuis %s : arrive en %s, rien n'est propose" % [step, p.round(), to.snapped(Vector2.ONE * 0.1)])
	await check("« Me guider » mene a l'eau depuis %d endroits, en %d ms au plus %s" % [n, slow, bad], n >= 24 and bad.is_empty())
	# toutes les berges que le guide peut montrer : d'eau douce, on y boit sans chercher ; d'eau salée, on y pêche
	var W := main.fishing.water
	var far := []
	var seen := 0
	for kind: String in W.rives:
		for b: Vector2 in W.rives[kind]:
			if not main.fishing._dry(b):
				continue
			seen += 1
			main.player.teleport(b, Vector2(0, 1))
			main.player.speed = 0.0
			var ok := main.meals._fresh() != Vector2.INF if kind in Eaux.DOUCE else range(8).any(func(k: int) -> bool: return W.shore(b, Vector2.from_angle(k * TAU / 8.0), 2.2) != Vector2.INF)
			if not ok:
				far.append("%s %s" % [kind, b.snapped(Vector2.ONE * 0.1)])
	await check("chaque berge est a portee de son eau (%d berges) %s" % [seen, far.slice(0, 12)], seen > 60 and far.is_empty())
	main.player.teleport(Main.START)
	main.cam.snap()
	await pause(0.3)


func e_bulles() -> void:
	## Au-dessus de chaque bouillon de bulles, « Plonger » se propose, quel que soit le tour, même avec un compagnon à côté.
	await wait(playing, 6.0)
	var had := Plongee.owned()
	if not had:
		Jeu.state.outfits.append(Plongee.SUIT)
	await pause(0.3)
	if Compagnons.current().is_empty():
		Compagnons.welcome_gift("chaton", 4, 1, 2, "Moka")
		Compagnons.choose(0)
		main.pets.refresh()
	var bad := []
	var n := 0
	for turn in 12:
		await main.swim.load_world()
		await pause(0.3)
		for k: int in main.swim._spots.keys():
			var at := main.swim.where(k)
			if at == Vector2.INF:
				continue
			n += 1
			var ok := false
			var seen := ""
			for d: Vector2 in [Vector2(0.4, 0.4), Vector2(-0.4, 0.4), Vector2(-0.4, -0.4), Vector2(0.4, -0.4)]:
				if main.walk.swimmable(at.x + d.x, at.y + d.y):
					main.player.teleport(at + d, -d.normalized())
					ok = await wait(func(): return main.current != null and main.current.kind == "plonge", 1.5)
					seen = main.current.kind if main.current else "rien"
					break
			if not ok:
				bad.append("%s : %s, nage %s" % [at.snapped(Vector2.ONE * 0.1), seen, main.player.swimming])
		Clock.rest()
		await pause(0.2)
	log_line("%d bouillons essayes" % n)
	main.player.teleport(Main.START)
	await pause(0.3)
	var to := Quetes.place("pas:plonger", main)
	await check("depuis la terre ferme, « Me guider » montre les bulles les plus proches (%s)" % to.round(), to != Vector2.INF and main.walk.swimmable(to.x, to.y) and main.swim._spots.values().all(func(s: Array) -> bool: return Main.START.distance_to(Vector2(s[1].x, s[1].z)) >= Main.START.distance_to(to) - 0.1))
	await check("au-dessus des bulles, on peut toujours plonger %s" % [bad], n > 20 and bad.is_empty())
	if not had:
		Jeu.state.outfits.erase(Plongee.SUIT)
	main.player.teleport(Main.START)
	await pause(0.5)


func e_duos() -> void:
	## Se taper dans la main, un câlin, une danse à deux, avec un habitant tout proche.
	await _known()
	var who := await _settle_one()
	var v: Voisin = main.folk.all.get(who)
	if v != null and not await wait(func(): return is_instance_valid(v) and v.visible and not v.is_sleeping(), 20.0):
		_neighbour_out()                 # il est chez lui, ou au travail : il sort prendre l'air
		await pause(0.5)
	if not await check("un habitant est dehors", v != null and await wait(func(): return is_instance_valid(v) and v.visible and not v.is_sleeping(), 12.0)):
		return
	for k: Array in [["tape", 0.52], ["calin", 1.5], ["danse", 2.6]]:
		v.force_near(main.player.pos2() + Vector2(1.2, 0.2), Vector2(-1, 0))
		main.player.dir = Vector2(1, 0)
		main.cam.yaw = 0.15
		await pause(0.5)
		await press_node(main.hud._emo)
		await pause(0.4)
		if k[0] == "tape":
			await shot("duo_boutons")
		await check("les gestes a deux sont proposes", main.hud._duo_row.visible)
		var had := int(Jeu.state.stats.get("gestes_deux", 0))
		await press_node(main.hud.find_child("Duo_" + String(k[0]), true, false))
		await wait(func(): return main.duos.busy, 4.0)
		await pause(0.35 + float(k[1]))
		await shot("duo_" + String(k[0]))
		await check("%s : fait a deux" % k[0], await wait(func(): return not main.duos.busy and int(Jeu.state.stats.get("gestes_deux", 0)) == had + 1, 14.0))
		await wait(playing, 6.0)
	await pause(0.5)


func e_fards() -> void:
	## Boréal peint le visage : le nuancier, la peinture qui apparaît, l'armoire qui la propose, et l'on se débarbouille.
	await _known()
	Jeu.state.songes = maxi(int(Jeu.state.songes), 6000)
	Jeu.state.fards = {}
	Jeu.state.look["fard"] = ""
	await main._go_in("couture")
	await wait(playing, 10.0)
	var b: Villager = main.folk.all.get("boreal")
	if b == null or not b.visible:
		log_line("Boreal n'est pas la a cette heure : on ouvre son nuancier directement")
	var p := FardsPanel.new(main.fards)
	main._open_panel(p)
	await pause(0.8)
	await shot("fards_nuancier")
	await check("dix-sept peintures", p.entries("").size() == Fards.TOUS.size())
	p.choose("tigre")
	await pause(0.3)
	var gold := int(Jeu.state.songes)
	await press_text("Peindre")
	await check("payee une fois (%d)" % (gold - int(Jeu.state.songes)), await wait(func(): return Fards.known("tigre"), 5.0) and gold - int(Jeu.state.songes) == int(Fards.TOUS.tigre[1]))
	await wait(playing, 6.0)
	await main._go_out()
	await wait(playing, 10.0)
	for id: String in ["tigre", "papillon", "heros", "dragon", "arcenciel", "panda", "pirate", "fleurs"]:
		main.player.avatar.look["fard"] = id
		main.player.avatar.paint(id)
		main.player.teleport(Main.START, Vector2(0.05, 1))
		main.cam.yaw = 0.05
		main.cam.dist = 3.4
		main.cam.pitch = 0.16
		main.cam.snap()
		await pause(0.35)
		await shot("fard_" + id)
	Jeu.state.look["fard"] = ""
	main.player.avatar.paint("")


func _raise(b: String, near_ := Vector2(38, 8)) -> bool:
	## Bâtit d'un coup un des grands ouvrages, là où il y a de la place.
	await wait(playing, 8.0)
	if main.batiments.find(b) != "":
		return true
	var c := Vector2.INF
	for at: Vector2 in [near_, Vector2(30, 6), Vector2(44, 4), Vector2(-34, 8), Vector2(24, 14), Vector2(52, 2), Vector2(36, -6), Vector2(-20, 14)]:
		var q := main.batiments.suggest(b, at, 0.0)
		if main.batiments.check(b, q.x, q.y, 0.0) == "":
			c = q
			break
	if not await check("une place pour %s" % b, c != Vector2.INF):
		return false
	Jeu.monde.batiments[b] = {"b": b, "x": c.x, "z": c.y, "r": 0.0, "v": 0, "j": 0}
	main.batiments.put(b)
	main.world.refresh_grass(c, 9.0)
	var th := main.batiments.threshold(b)
	main.player.teleport(th, Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.snap()
	await pause(0.6)
	await check("%s : on arrive devant a pied" % b, not main.walk.find_path(Main.START, th).is_empty())
	return true


func _push(from: Vector2, way: Vector2, sec := 1.1, yaw := 0.0) -> void:
	## Le joueur est posé là, et l'on pousse la manette droit devant lui. Un bâtiment peut être de biais : « yaw » est alors son angle.
	main.hud.stick = Vector2.ZERO
	main.player.teleport(from, way.rotated(-yaw))
	main.cam.yaw = yaw
	main.cam.snap()
	await pause(0.15)
	main.hud.stick = way
	await pause(sec)
	main.hud.stick = Vector2.ZERO
	await wait(func(): return main.player.over.is_empty() and main.player.jump_t < 0.0, 3.0)
	await pause(0.15)


func _round(b: String, hx: float, hz: float, top: float, back := true) -> void:
	## Tout autour d'un plancher : on en descend en marchant, de n'importe quel côté, puis l'on y remonte d'un bond.
	var r := main.batiments.ready_node(b)
	if not await check("%s : il est bati" % b, not r.is_empty()):
		return
	var c := Vector2(r.at.x, r.at.z)
	var yes := 0
	var tries := 0
	var bad := []
	var up := 0
	var jumps := 0
	var bad_up := []
	for s: Array in [[Vector2(0, 1), "devant"], [Vector2(0, -1), "derriere"], [Vector2(1, 0), "a droite"], [Vector2(-1, 0), "a gauche"]]:
		var way: Vector2 = s[0]
		if not back and way.y < 0.0:
			continue
		var long := hx if way.x == 0.0 else hz
		for k: float in [-0.8, -0.45, -0.1, 0.25, 0.6, 0.85]:
			var edge := c + (Vector2(k * long, way.y * hz) if way.x == 0.0 else Vector2(way.x * hx, k * long)).rotated(-float(r.yaw))
			var out := way.rotated(-float(r.yaw))
			var from := edge - out * 0.5
			if main.walk.blocked(from, 0.24) or main.walk.touches(edge + out * 0.35, 0.24):      # un meuble est posé là : on ne peut ni y être, ni y sauter
				continue
			if main.walk.height(from.x, from.y) < float(r.at.y) + top - 0.06:
				continue                         # une marche : on descend à pied
			tries += 1
			await _push(from, out)
			var q := main.player.pos2()
			var low := main.player.global_position.y < float(r.at.y) + top - 0.15
			if low and not main.walk.blocked(q, 0.15):
				yes += 1
			else:
				bad.append("%s %.2f" % [s[1], k])
				continue
			if top > 0.80 or top < 0.29:
				continue
			jumps += 1                               # … et l'on remonte
			main.player.teleport(edge + out * 0.55, -out)
			await pause(0.12)
			main.player.jump()
			await wait(func(): return main.player.over.is_empty() and main.player.jump_t < 0.0, 3.0)
			await pause(0.1)
			if absf(main.player.global_position.y - float(r.at.y) - top) < 0.08:
				up += 1
			else:
				bad_up.append("%s %.2f" % [s[1], k])
	await check("%s : on descend de partout (%d sur %d%s)" % [b, yes, tries, "" if bad.is_empty() else " ; non : " + ", ".join(bad)], tries >= 6 and yes == tries)
	if jumps > 0:
		await check("%s : on y remonte d'un bond (%d sur %d%s)" % [b, up, jumps, "" if bad_up.is_empty() else " ; non : " + ", ".join(bad_up)], up == jumps)


func e_bords() -> void:
	## La terrasse de la piscine et les autres planchers : on en descend de partout, on y remonte d'un bond, et l'on sort de l'eau du bon côté.
	if not await _raise("piscine"):
		return
	main.cam.dist = 12.0
	await _round("piscine", 4.95, 3.75, 0.46)
	var r := main.batiments.ready_node("piscine")
	var acts_ := {}
	for i: Interactable in r.acts:
		acts_[i.kind] = i
	# sortir de l'eau par le bord le plus proche, des quatre côtés
	for s: Array in [[Vector2(-2.0, 0.6), Vector2(-1, 0), "a gauche"], [Vector2(0.6, -1.1), Vector2(0, -1), "derriere"], [Vector2(3.3, 1.9), Vector2(1, 0), "a droite"], [Vector2(0.6, 2.3), Vector2(0, 1), "devant"]]:
		main.player.teleport(Vector2(acts_.baignade.pos.x, acts_.baignade.pos.z), Vector2(0, -1))
		main.pool.act(acts_.baignade)
		if not await wait(func(): return main.pool.state == "bain" and not main._busy, 6.0):
			await check("dans l'eau (%s)" % s[2], false)
			return
		main.pool._p = s[0]
		await pause(0.2)
		main.pool._leave()
		await wait(func(): return main.pool.state == "" and playing(), 5.0)
		var q := main.player.pos2() - Vector2(r.at.x, r.at.z)
		await check("on sort du bain %s (%.1f, %.1f)" % [s[2], q.x, q.y], (q - s[0]).dot(s[1]) > 0.25 and absf((q - s[0]).dot(Vector2(s[1].y, s[1].x))) < 1.2 and not main.walk.blocked(main.player.pos2(), 0.15) and absf(main.player.global_position.y - float(r.at.y) - 0.46) < 0.08)


func _park_robot(g: Skatepark, sec: float, tag := "") -> Dictionary:
	## Un joueur moyen dans le parc : il va d'une rampe à l'autre et tente une figure dès qu'il est en l'air. Ce qu'il a réussi.
	var out := {"haut": 0.0, "metres": 0.0, "arret": 0.0, "vu": {}}
	var still := 0.0
	var last := 0
	var way := 1.0
	var t0 := g.t
	while g.playing != "" and g.t - t0 < sec:
		if g.ground:
			if absf(g.p.x) > 2.6 and g.v.x * g.p.x < 0.0:
				way = -signf(g.p.x)              # il redescend : droit vers l'autre rampe
			g.ui.pad.stick = Vector2(way, clampf(-g.p.z * 0.6, -0.5, 0.5))
		elif not g.rail and g.v.y > 1.2 and g.trick.is_empty():
			g.ui.pad.stick = [Vector2.ZERO, Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)][last % 4]
			last += 1
			g._hit("figure")
			way = -signf(g.p.x) if absf(g.p.x) > 2.6 else way
		out.haut = maxf(out.haut, g.p.y)
		var q := g.p
		var t1 := g.t
		await get_tree().process_frame
		var d := Vector2(g.p.x - q.x, g.p.z - q.z).length()
		out.metres += d
		still = still + g.t - t1 if d < 0.004 and g.down <= 0.0 and g.ground else 0.0
		out.arret = maxf(out.arret, still)
		if still > 1.5:
			break
		if tag != "" and not g.trick.is_empty() and float(g.trick.t) > 0.15 and g.p.y > 1.2 and not out.vu.has(g.trick.id):
			out.vu[g.trick.id] = 1
			await shot("parc_%s_%s" % [tag, g.trick.id])
	return out


func e_skatepark() -> void:
	## Le skatepark est libre : on y entre en roulant, on saute, on fait des figures, rien n'arrête, et l'on en ressort en roulant.
	if not await _raise("skatepark"):
		return
	var g := main.skate
	var r := main.batiments.ready_node("skatepark")
	var c := Vector2(r.at.x, r.at.z)
	var up := func() -> float: return main.player.global_position.y - float(r.at.y)
	main.cam.dist = 11.0
	await pause(0.5)
	await shot("skate_parc")
	main.cam.dist = main.cam.usual()
	# à pied : les rampes et la bosse se grimpent, et l'on en redescend de partout
	Jeu.state.ventre.faim = 90.0         # le ventre vide, on marche moins vite : l'essai compte en secondes
	Jeu.state.ventre.soif = 90.0
	await pause(0.1)
	var tilt := float(r.yaw)             # Aubin le pose souvent un peu de biais
	await _push(c + Vector2(2.6, 0.0).rotated(-tilt), Vector2(1, 0), 1.6, tilt)
	await check("a pied, on monte sur la rampe (%.2f)" % up.call(), up.call() > 0.45)
	await shot("parc_pied_rampe")
	await _push(c + Vector2(1.9, 0.0).rotated(-tilt), Vector2(-1, 0), 0.55, tilt)
	await check("… et sur la bosse (%.2f, x %.2f)" % [up.call(), main.player.pos2().x - c.x], up.call() > 0.3)
	await _push(c + Vector2(0.0, 0.5).rotated(-tilt), Vector2(0, 1), 1.0, tilt)
	await check("… d'ou l'on redescend par le cote (%.2f)" % up.call(), up.call() < 0.15)
	main.player.teleport(c + Vector2(0.0, 1.55).rotated(-tilt), Vector2(0, -1).rotated(-tilt))
	await pause(0.15)
	main.player.jump()
	await wait(func(): return main.player.over.is_empty() and main.player.jump_t < 0.0, 3.0)
	await check("… et l'on saute dessus (%.2f)" % up.call(), up.call() > 0.4)
	var coins := int(Jeu.state.songes)
	for w: String in Skatepark.ROULE:
		main.player.teleport(main.batiments.threshold("skatepark") + Vector2(0, 1.6), Vector2(0, -1))
		main.cam.yaw = 0.0
		main.cam.snap()
		main.player.mount(w, 2)
		await pause(0.3)
		# le doigt se pose sur le manche, et il ne se relève plus avant d'être ressorti
		var at := Vector2(190, 560)
		await finger(at, true, 3)
		await glide(at + Vector2(0, -90), 3)
		await check("%s : on entre en roulant, sans rien toucher d'autre" % w, await wait(func(): return g.playing == "libre" and g.running, 8.0))
		await check("%s : toujours aux pieds" % w, main.player.ride.id == w)
		await check("%s : le doigt conduit encore (%s)" % [w, g.ui.stick()], g.ui.stick().y < -0.7)
		await glide(at + Vector2(90, 0), 3)
		await check("%s : … et il tourne (%s)" % [w, g.ui.stick()], g.ui.stick().x > 0.6)
		await pause(0.5)
		await shot("parc_libre_" + w)
		await glide(at, 3)
		var got := await _park_robot(g, 24.0, w)
		await check("%s : 24 secondes sans jamais rester bloque (%.0f m, arret %.1f s)" % [w, got.metres, got.arret], g.playing == "libre" and got.arret <= 1.5 and got.metres > 40.0)
		await check("%s : on s'envole (%.1f m) et l'on fait des figures (%s)" % [w, got.haut, str(g.done)], got.haut > 1.9 and g.done.size() >= 3)
		# droit sur la barre et sur les côtés de la bosse : on passe par-dessus
		for s: Array in [[Vector3(0, 0, 3.0), Vector3(0, 0, -3.4), "la barre, par devant"], [Vector3(0.1, 0, 1.75), Vector3(0, 0, -3.2), "la bosse, par le cote"], [Vector3(0.1, 0, -2.3), Vector3(0, 0, 3.2), "la bosse, par derriere"]]:
			var keep := [g.score, g.done.duplicate()]
			g._start(s[0], s[1])
			g.done = keep[1]
			g.ui.pad.stick = Vector2(0, signf(s[1].z))
			var z0: float = s[0].z
			var ok := await wait(func(): return (g.p.z - z0) * signf(s[1].z) > 1.3, 5.0)
			await check("%s : on passe %s (%.1f)" % [w, s[2], g.p.z - z0], ok)
		# dehors : en roulant vers l'entrée, toujours avec le même doigt
		g._start(Vector3(2.0, 0, 1.0), Vector3(0, 0, 2.5))
		await glide(at + Vector2(0, 90), 3)
		await check("%s : on ressort en roulant" % w, await wait(func(): return g.playing == "" and playing(), 6.0))
		await check("%s : on l'a toujours aux pieds, dehors" % w, main.player.ride.id == w and not main.walk.blocked(main.player.pos2(), 0.12))
		await pause(0.6)
		await check("%s : le doigt conduit toujours, dehors (%s)" % [w, main.hud.stick], main.hud.stick.y > 0.7 and g.playing == "")
		await shot("parc_sorti_" + w)
		await finger(at + Vector2(0, 90), false, 3)
		await pause(0.3)
		await check("%s : on leve le doigt, on s'arrete (%s)" % [w, main.hud.stick], main.hud.stick == Vector2.ZERO)
		main.player.dismount()
		await pause(0.2)
	await check("les figures rapportent (%d)" % (int(Jeu.state.songes) - coins), int(Jeu.state.songes) > coins and int(JeuIle.mine("skate").n) >= 1)
	# la caméra reste celle du joueur : même angle et même distance en entrant comme en sortant, un doigt à droite la tourne, et le manche suit le regard
	main.cam.yaw = 0.8
	main.cam.pitch = 0.5
	main.player.teleport(main.batiments.threshold("skatepark") + Vector2(0, 1.9), Vector2(0, -1))
	main.cam.snap()
	main.player.mount("skateboard", 2)
	await pause(0.4)
	var away := main.cam.cam.global_position.distance_to(main.player.global_position)
	main.player.teleport(c + Vector2(0.0, 2.3), Vector2(0, -1))
	await check("… on y roule encore", await wait(func(): return g.playing == "libre", 5.0))
	await pause(1.2)
	var away2 := main.cam.cam.global_position.distance_to(main.player.global_position)
	await check("aucun message ne vient devant les yeux pendant qu'on roule", main.hud.quiet and main.news.hold)
	await check("en entrant, la camera garde son angle et sa distance (%.2f, %.1f m puis %.1f m)" % [main.cam.yaw, away, away2], is_equal_approx(main.cam.yaw, 0.8) and absf(away2 - away) < 0.5)
	await shot("parc_camera_du_joueur")
	for s: Vector2 in [Vector2(0, -1), Vector2(1, 0)]:
		g._start(Vector3(0.0, 0, 2.2), Vector3.ZERO)
		g.ui.pad.stick = s
		await pause(0.25)
		var go := Vector2((g._at.basis * g.v).x, (g._at.basis * g.v).z)
		var eye := main.cam.forward2()
		var want := Vector2(-eye.y, eye.x) * s.x - eye * s.y
		await check("le manche suit le regard (%s : %.2f)" % [s, go.normalized().dot(want)], go.length() > 0.3 and go.normalized().dot(want) > 0.9)
	g.ui.pad.stick = Vector2.ZERO
	await finger(Vector2(980, 240), true, 5)
	for k in 6:
		move(Vector2(1000 + 20 * k, 240), Vector2(20, 0), 5)
		await get_tree().process_frame
	await finger(Vector2(1100, 240), false, 5)
	await check("un doigt a droite tourne la camera (%.2f)" % main.cam.yaw, absf(main.cam.yaw - 0.8) > 0.25)
	var turned := main.cam.yaw
	main._go_back()
	await wait(func(): return g.playing == "" and playing(), 6.0)
	await pause(0.5)
	await check("en sortant non plus, elle ne tourne pas toute seule (%.2f)" % main.cam.yaw, is_equal_approx(main.cam.yaw, turned))
	main.player.dismount()
	# à pied : un bouton prête une planche, et l'on roule aussitôt ; la croix fait sortir
	main.player.teleport(main.batiments.threshold("skatepark") + Vector2(0, -1.0), Vector2(0, -1))
	await check("a pied, on propose une planche", await wait(func(): return main.current != null and main.current.kind == "skate", 6.0))
	await shot("parc_planche")
	await act()
	await check("la planche pretee : on roule, sans page ni chrono", await wait(func(): return g.playing == "libre" and main.player.ride.id == "skateboard", 8.0) and main.panel == null)
	# un doigt posé sur la manette du parc, et la croix avec l'autre : le premier reprend le manche dehors
	var at2 := Vector2(200, 560)
	await finger(at2, true, 4)
	await glide(at2 + Vector2(80, 0), 4)
	await check("le manche du parc repond (%s)" % g.ui.stick(), g.ui.stick().x > 0.6)
	main._go_back()
	await check("la touche retour vaut la croix : dehors, a pied si la planche etait pretee (%s)" % main.player.ride.id, await wait(func(): return g.playing == "" and playing(), 6.0) and (main.player.ride.id == "" or not g.lent))
	await glide(at2 + Vector2(85, 5), 4)
	await finger(at2 + Vector2(85, 5), false, 4)
	await pause(0.4)
	await check("plus aucun doigt ne conduit (%s)" % main.hud.stick, main.hud.stick == Vector2.ZERO and main.layer.get_children().filter(func(n: Node) -> bool: return n is JeuUI).is_empty())


func _still_camera(where: String, turns: Array, shots := 0) -> void:
	## Autour de chaque bâtiment : la caméra garde le même angle et la même distance, et rien ne bouche la vue.
	var C := main.cam
	var tries := 0
	var moved := []
	var blocked_ := []
	var hills := 0
	var hid := {}
	var taken := 0
	C.pitch = 0.42
	for id: String in main.batiments.nodes:
		var r: Dictionary = main.batiments.nodes[id]
		if r.work or not r.has("masse") or (r.masse as Dictionary).is_empty():
			continue
		var half := Batiments.half_of(r.b)
		for yaw: float in turns:
			for k in 8:
				var a := k * TAU / 8.0
				var d := Vector2(sin(a), cos(a))
				var at := Vector2(r.at.x, r.at.z) + d * (half.length() + 0.45)
				if main.walk.blocked(at, 0.24):
					at = Vector2(main.walk.nearest_free(at))
					if at.distance_to(Vector2(r.at.x, r.at.z)) > half.length() + 2.5:
						continue
				main.player.teleport(at, d)
				C.yaw = yaw
				C.snap()
				await get_tree().process_frame
				tries += 1
				var eye := C.cam.global_position
				if C._lift > 0.01 or C._near < 0.99 or eye.y < main.walk.height(eye.x, eye.z) + 0.6:
					hills += 1                   # une falaise : elle seule redresse la caméra
					continue
				var want := C._focus + Vector3(sin(yaw) * cos(0.42), sin(0.42), cos(yaw) * cos(0.42)) * CameraRig.WALK
				if eye.distance_to(want) > 0.06:
					moved.append("%s %.0f° (%.2f m)" % [r.b, rad_to_deg(a), eye.distance_to(want)])
				for s: Dictionary in main.batiments.along(C._focus, eye, 2.6):
					var n: Node3D = s.get("noeud")
					var k_ := main.batiments.degage.gone(n)
					if k_ > 0.0:
						hid[String(n.name)] = 1
					if k_ < 1.0 and Degage.blocks(s, C._focus, C.cam):
						blocked_.append("%s devant %s" % [n.name, r.b])
				if taken < shots and main.batiments.degage.gone(r.node) > 0.9 and k in [3, 4, 5]:
					taken += 1
					await get_tree().process_frame
					await shot("camera_%s_%d" % [where, taken])
	await check("%s : la camera garde son angle et sa distance (%d endroits, %d au pied d'une falaise%s)" % [where, tries, hills, "" if moved.is_empty() else " ; non : " + ", ".join(moved.slice(0, 6))], tries > 20 and moved.is_empty())
	await check("%s : rien ne bouche la vue (%d batiments se sont effaces%s)" % [where, hid.size(), "" if blocked_.is_empty() else " ; non : " + ", ".join(blocked_.slice(0, 6))], blocked_.is_empty() and hid.size() > 2)
	main.player.teleport(Main.START if not Jeu.in_town() else main.player.pos2(), Vector2(0, 1))
	C.yaw = 0.0
	C.snap()
	await pause(0.5)


func _walk_by(a: Vector2, b: Vector2, what: String) -> void:
	## Marcher de là à là, caméra immobile : aucun à-coup, et le bâtiment s'en va puis revient sans clignoter.
	var C := main.cam
	C.yaw = 0.0
	C.pitch = 0.42
	main.player.teleport(a, (b - a).normalized())
	C.snap()
	await pause(0.3)
	var pitch := [9.0, -9.0]
	var dist := [99.0, -99.0]
	var flips := {}
	var was := {}
	main.hud.stick = (b - a).normalized()
	var t := 0.0
	while t < 9.0 and (main.player.pos2() - a).dot((b - a).normalized()) < a.distance_to(b):
		await get_tree().process_frame
		t += get_process_delta_time()
		var v := C.cam.global_position - C._focus
		pitch = [minf(pitch[0], asin(v.y / v.length())), maxf(pitch[1], asin(v.y / v.length()))]
		dist = [minf(dist[0], v.length()), maxf(dist[1], v.length())]
		for n: Node3D in main.batiments.degage._all:
			var on: bool = main.batiments.degage._all[n].part
			if was.get(n, false) != on:
				flips[n.name] = int(flips.get(n.name, 0)) + 1
				was[n] = on
	main.hud.stick = Vector2.ZERO
	await check("%s : en marchant, l'angle (%.3f a %.3f) et la distance (%.2f a %.2f) ne bougent pas, et rien ne clignote (%s)" % [what, pitch[0], pitch[1], dist[0], dist[1], str(flips)], pitch[1] - pitch[0] < 0.012 and dist[1] - dist[0] < 0.05 and flips.values().all(func(n: int) -> bool: return n <= 2))


func e_camera_fixe() -> void:
	## La caméra ne bouge jamais d'elle-même près d'un bâtiment, et aucun bâtiment ne bouche la vue.
	await wait(playing, 8.0)
	await _still_camera("ile", [0.0, 0.8, 2.4, -1.3], 4)
	var r: Dictionary = main.batiments.nodes[main.batiments.find("boutique")]
	var half := Batiments.half_of("boutique")
	var c := Vector2(r.at.x, r.at.z)
	await _walk_by(c + Vector2(-half.x - 5.0, -half.y - 0.8), c + Vector2(half.x + 5.0, -half.y - 0.8), "derriere la boutique")
	await _to_town(14.0)
	await _still_camera("ville", [0.0, 1.57, 3.1, -0.8], 6)
	# en mode construction et en photo : rien ne clignote, rien ne bouche
	await main.travel.go("")
	await wait(func(): return Jeu.own() and main.data.id() == "" and playing(), 60.0)
	main.chantier.open()
	await pause(0.6)
	await check("en construction, la camera reste libre", main.cam.free)
	main.chantier.close()
	await wait(playing, 5.0)


func e_piscine() -> void:
	## Se baigner, sortir, le grand toboggan, le plongeoir.
	if not await _raise("piscine"):
		return
	main.cam.dist = 14.0
	await pause(1.4)
	await check("l'eau et le canard sont la", is_instance_valid(main.pool._water) and is_instance_valid(main.pool._duck))
	await shot("piscine")
	var r := main.batiments.ready_node("piscine")
	var spots_ := {}
	for i: Interactable in r.acts:
		spots_[i.kind] = i
	await check("trois choses a y faire (%s)" % str(spots_.keys()), spots_.has("baignade") and spots_.has("toboggan") and spots_.has("plongeoir"))
	for k: String in spots_:
		var q: Interactable = spots_[k]
		var way := main.walk.find_path(main.batiments.threshold("piscine"), Vector2(q.pos.x, q.pos.z))
		await check("on arrive a pied : %s" % k, not way.is_empty() and way[-1].distance_to(Vector2(q.pos.x, q.pos.z)) < q.radius)
	main.pool.act(spots_.baignade)
	await check("dans l'eau", await wait(func(): return main.pool.state == "bain", 6.0))
	main.hud.stick = Vector2(0.7, -0.6)
	await pause(1.2)
	await shot("piscine_nage")
	main.hud.stick = Vector2.ZERO
	await pause(0.4)
	await check("le bouton propose de sortir", await wait(func(): return main.current != null and main.current.kind == "sortie_bain", 4.0))
	await act()
	await check("on ressort habille, sur la margelle", await wait(func(): return main.pool.state == "" and playing(), 6.0) and not main.walk.blocked(main.player.pos2(), 0.1))
	await pause(0.4)
	main.pool.act(spots_.toboggan)
	await wait(func(): return main.pool.state == "glisse", 8.0)
	await wait(func(): return main.pool._k > 9.0 or main.pool.state != "glisse", 6.0)
	await shot("toboggan_haut")
	await wait(func(): return main.pool._k > 27.0 or main.pool.state != "glisse", 6.0)
	await shot("toboggan_bas")
	await check("plouf", await wait(func(): return main.pool.state == "bain", 8.0) and int(Jeu.state.stats.get("glissades", 0)) >= 1)
	await pause(0.25)
	await shot("toboggan_plouf")
	await pause(0.5)
	main.pool._leave()
	await wait(func(): return main.pool.state == "" and playing(), 6.0)
	main.pool.act(spots_.plongeoir)
	await pause(1.75)
	await shot("plongeoir_saut")
	await check("plongeon", await wait(func(): return main.pool.state == "bain", 8.0) and int(Jeu.state.stats.get("plongeons_piscine", 0)) >= 1)
	await pause(0.3)
	await shot("plongeoir_eau")
	main.pool._leave()
	await check("tout est fini, on marche", await wait(func(): return main.pool.state == "" and playing(), 6.0))
	# emmené ailleurs en plein bain (un ami, une fête, « Me débloquer ») : on y arrive pour de bon, habillé, les mains libres
	main.pool.act(spots_.baignade)
	await wait(func(): return main.pool.state == "bain" and not main._busy, 6.0)
	await pause(0.3)
	var far_ := Vector2(main.walk.nearest_free(Vector2(0, 4)))
	main.player.teleport(far_)
	await check("emmene ailleurs en plein bain, le bain est fini", await wait(func(): return main.pool.state == "" and main.player.pos2().distance_to(far_) < 0.6 and main.player.is_processing() and main.inter.only.is_empty(), 3.0))
	var seats := main.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "assise" and i.label == "S'allonger")
	await check("deux transats", seats.size() == 2)


func e_ballon() -> void:
	## La montgolfière : une balade, puis le grand saut dans les anneaux.
	if not await _raise("montgolfiere"):
		return
	main.cam.dist = 15.0
	main.cam.pitch = 0.30
	await pause(1.2)
	await shot("ballon")
	var b := main.balloon
	b._begin(true)
	await wait(func(): return b.running, 14.0)
	b.ui.pad.keys.bruleur.finger = 3
	await wait(func(): return b.pos.y > 14.0, 40.0)
	await shot("ballon_monte")
	b.ui.pad.stick = Vector2(0.2, -1.0)
	await wait(func(): return b.pos.y > 24.0, 40.0)
	await shot("ballon_haut")
	b.ui.pad.stick = Vector2.ZERO
	b._hit("saut")
	await wait(func(): return b.fell > 2.5 or b.phase != "chute", 10.0)
	await shot("ballon_chute")
	await wait(func(): return b.phase == "voile" and b._open_k > 0.9, 14.0)
	await pause(0.5)
	await shot("ballon_voile")
	await check("la balade finit au sol", await wait(playing, 60.0) and int(Jeu.state.stats.get("balades_ballon", 0)) == 1)
	await check("a pied, sur la terre ferme", not main.walk.blocked(main.player.pos2(), 0.1))
	await pause(0.6)
	b._begin(false)
	await wait(func(): return b.running, 14.0)
	await wait(func(): return b.pos.y > 28.0, 30.0)
	await shot("saut_haut")
	b._hit("saut")
	await wait(func(): return b.fell > 5.0 or b.phase != "chute", 8.0)
	b._hit("saut")
	var t0 := Time.get_ticks_msec()
	var pics := 0
	while b.running and Time.get_ticks_msec() - t0 < 90000:
		# il vise l'anneau suivant, puis la cible
		var goal: Vector3 = b.target
		for x: Array in b._rings:
			if not x[2] and x[1].y < b.pos.y + 0.6:
				goal = x[1]
				break
		var want := Vector2(goal.x - b.pos.x, goal.z - b.pos.z)
		var a := angle_difference(b.yaw, atan2(want.x, want.y))
		b.ui.pad.stick = Vector2(clampf(-a * 1.6, -1, 1), clampf(-(want.length() * 0.35) * maxf(0.0, cos(a)) + 0.35, -1.0, 0.7))
		if b.phase == "voile" and pics < 2 and (pics == 0 or b.pos.y < 7.0):
			pics += 1
			await shot("saut_voile_%d" % pics)
		await get_tree().process_frame
	log_line("saut : %d points, %d anneaux, a %.1f m" % [b.score, b.through, b.landed])
	await wait(func(): return main.panel is ConcertPanel, 10.0)
	await pause(1.0)
	await shot("saut_fin")
	await check("on compte les points", int(JeuIle.mine("saut").record) == b.score and b.score > 0)
	await press_text("Terminer")
	await check("on est a pied", await wait(playing, 10.0) and not main.walk.blocked(main.player.pos2(), 0.1))


func e_ecurie() -> void:
	## Le poney arrive, on le soigne, on le monte ; un poulain boit son biberon et grandit.
	if not await _raise("ecurie"):
		return
	Jeu.state.songes = 20000
	Jeu.add_item("carotte", 6, true)
	main.cam.dist = 9.0
	await pause(1.2)
	var acts := {}
	for i: Interactable in main.batiments.ready_node("ecurie").acts:
		acts[i.kind] = i
	await check("deux choses a y faire", acts.has("poney") and acts.has("bebes"))
	for k: String in acts:
		var q: Interactable = acts[k]
		var way := main.walk.find_path(main.batiments.threshold("ecurie"), Vector2(q.pos.x, q.pos.z))
		await check("on y arrive a pied : %s" % k, not way.is_empty() and way[-1].distance_to(Vector2(q.pos.x, q.pos.z)) < q.radius)
	main.stable.act(acts.poney)
	for t in 4:
		await pause(0.6)
		if main.panel is PoneyPanel:
			break
		await tap(size_of_screen() * 0.5)
		await pause(0.8)
	await check("il faut lui trouver un nom", await wait(func(): return main.panel is PoneyPanel, 8.0))
	await pause(1.0)
	await shot("poney_nom")
	await press_text("C'est parfait")
	await check("le poney est la", await wait(func(): return Ecurie.ponies().size() == 1 and is_instance_valid(main.stable._shown.get("poney:0")), 6.0))
	await pause(1.2)
	await shot("ecurie")
	await check("on ne le monte pas encore", not Ecurie.rideable())
	for what: String in ["Lui donner à manger", "Le brosser", "Le caresser"]:
		await wait(playing, 8.0)
		main.stable.act(acts.poney)
		await wait(func(): return main.panel is ChoixPanel, 5.0)
		await pause(0.6)
		if what == "Lui donner à manger":
			await shot("poney_choix")
		await press_tile(what)
		await pause(0.7)
		if what == "Lui donner à manger":
			await shot("poney_mange")
		await wait(playing, 8.0)
	await check("un repas, une brosse, une caresse : un coeur (%d)" % int(Ecurie.row("poney:0").a), Ecurie.hearts(Ecurie.row("poney:0")) == 1 and Ecurie.rideable())
	main.stable.act(acts.poney)
	await wait(func(): return main.panel is ChoixPanel, 5.0)
	await pause(0.5)
	await press_tile("Monter")
	await check("en selle", await wait(func(): return main.player.ride.id == "poney" and playing(), 6.0) and is_instance_valid(main.player.ride.beast))
	main.cam.dist = 8.0
	await pause(0.6)
	await shot("poney_selle")
	main.hud.stick = Vector2(0.9, 0.25)
	await pause(1.6)
	await shot("poney_galop")
	main.hud.stick = Vector2.ZERO
	await pause(0.6)
	main.wheels.toggle()
	await check("on descend", await wait(func(): return main.player.ride.id == "", 4.0))
	await check("il est revenu dans sa stalle", await wait(func(): return is_instance_valid(main.stable._shown.get("poney:0")), 4.0))
	# un poulain
	main.player.teleport(main.batiments.threshold("ecurie"), Vector2(0, -1))
	var purse := int(Jeu.state.songes)
	await check("un poulain vient vivre ici, et on le paie", Ecurie.adopt_kid("poulain", 2, "Pistache") == "" and int(Jeu.state.songes) == purse - 2600)
	Ecurie.adopt_kid("agneau", 0, "Coton")
	await wait(func(): return main.stable._shown.size() == 3, 4.0)
	await pause(0.5)
	main.cam.dist = 7.5
	main.cam.snap()
	await pause(0.5)
	await shot("ecurie_petits")
	main.stable.act(acts.bebes)
	await wait(func(): return main.panel is ChoixPanel, 5.0)
	await pause(0.6)
	await shot("petits_choix")
	await press_tile("Le biberon de Pistache")
	await wait(playing, 8.0)
	await check("il a bu", int(Ecurie.row("petit:0").r) == 1 and not Ecurie.bottle("petit:0"))
	for t in 4:
		Clock.tour += 1
		Ecurie.bottle("petit:0")
	await check("cinq biberons : il est grand", Ecurie.grown("petit:0"))
	main.stable._leave("petit:0")
	await wait(playing, 6.0)
	await check("il est devenu un poney", Ecurie.ponies().size() == 2 and Ecurie.kids().size() == 1)
	await pause(1.0)
	await shot("ecurie_deux")


func size_of_screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func e_reserve() -> void:
	## La mangeoire, un animal qui s'installe, une caresse, le carnet ; puis tout le monde.
	if not await _raise("reserve"):
		return
	main.cam.dist = 13.0
	Jeu.add_item("ble", 3, true)
	await pause(1.0)
	await shot("reserve_vide")
	main.wild._open_manger()
	await wait(func(): return main.panel is ChoixPanel, 5.0)
	await pause(0.6)
	await shot("mangeoire_choix")
	await press_tile("Blé")
	await wait(playing, 6.0)
	await check("la mangeoire est pleine", int(Reserve.manger().q) == 3)
	Clock.tour += 1
	main.wild.renew()
	await check("le cerf est venu pour le ble (%s)" % str(Reserve.here()), Reserve.here() == ["cerf"])
	await wait(func(): return main.wild._lives.has("cerf"), 4.0)
	await pause(1.4)
	await shot("reserve_cerf")
	for e: String in Reserve.ESPECES:
		if not Annexes.store().has("sauvage:" + e):
			Annexes.store()["sauvage:" + e] = {"j": Clock.tour, "a": 0, "k": -9}
	main.wild.refresh()
	await check("les huit sont la", await wait(func(): return main.wild._lives.size() == 8, 4.0))
	var q := main.batiments.spot("reserve", 0.0, 1.2)
	main.player.teleport(q, Vector2(0, -1))
	main.cam.dist = 9.0
	main.cam.snap()
	await pause(5.0)
	await shot("reserve_tous")
	var out := 0
	for e: String in main.wild._lives:
		var p: Vector2 = main.wild._lives[e].p
		out += int(absf(p.x) > 4.85 or absf(p.y) > 3.65)
	await check("personne ne traverse la cloture", out == 0)
	var l: Dictionary = main.wild._lives.capybara
	var at: Vector3 = l.b.global_position
	main.player.teleport(Vector2(at.x + 0.7, at.z + 0.5))
	await pause(0.3)
	main.wild._caress("capybara")
	await pause(0.7)
	await shot("reserve_caresse")
	await wait(playing, 6.0)
	await check("il s'en souvient", int(Reserve.row("capybara").a) >= 1)
	main._open_panel(ReservePanel.new())
	await pause(1.0)
	await shot("carnet_pattes")
	main.panel.close()
	await wait(playing, 6.0)


func e_dragon() -> void:
	## Le dragonnet grandit avec l'affection, puis nous porte, au-dessus de l'eau aussi. Et les compagnons s'habillent.
	await wait(playing, 8.0)
	Jeu.state.songes = 9000
	Compagnons.store().liste = []
	Compagnons.welcome_gift("dragonnet", 13, 1, 3, "Flamme")
	Compagnons.welcome_gift("chaton", 4, 1, 2, "Moka")
	Compagnons.choose(0)
	main.pets.refresh()
	main.player.teleport(Main.START + Vector2(0, 1.5), Vector2(0, 1))
	main.cam.dist = 6.5
	main.cam.snap()
	await pause(1.0)
	await check("tout petit", Compagnons.stage(Compagnons.current()) == 0 and main.pets.pet.bete.espece == "dragonnet")
	await shot("dragon_petit")
	Compagnons.current().a = int(Db.betes.coeurs[1])
	main.pets._more(0)
	main.pets._grown_t = 0.2
	await check("a deux coeurs, il grandit", await wait(func(): return int(Compagnons.current().get("s", 0)) == 1, 9.0))
	await pause(1.4)
	await shot("dragon_jeune")
	await wait(playing, 6.0)
	Compagnons.current().a = int(Db.betes.coeurs[3])
	main.pets._more(0)
	main.pets._grown_t = 0.2
	await check("a quatre coeurs, il est grand", await wait(func(): return int(Compagnons.current().get("s", 0)) == 2 and "dragon" in Vehicules.owned(), 12.0))
	await pause(1.6)
	await shot("dragon_grand")
	await wait(playing, 10.0)
	await pause(1.0)
	main.wheels.toggle("dragon")
	await check("il nous porte", await wait(func(): return main.player.ride.id == "dragon", 4.0) and is_instance_valid(main.player.ride.beast))
	await pause(0.5)
	await check("et il n'est plus derriere", not main.pets.pet.visible)
	await shot("dragon_monte")
	main.hud.stick = Vector2(0.95, 0.3)
	await pause(1.8)
	await shot("dragon_vole")
	main.hud.stick = Vector2.ZERO
	await pause(0.5)
	main.wheels.toggle()
	await check("on descend, il nous suit de nouveau", await wait(func(): return main.player.ride.id == "" and main.pets.pet.visible, 5.0))
	# les tenues
	Compagnons.choose(1)
	main.pets.refresh()
	await pause(0.6)
	main.pets.wardrobe(1)
	await wait(func(): return main.panel is AtiferPanel, 5.0)
	await pause(1.0)
	await shot("atifer")
	var p: AtiferPanel = main.panel
	p.choose("couronne")
	await pause(0.4)
	await press_text("L'acheter")
	await check("achetee, et sur sa tete", await wait(func(): return Compagnons.all()[1].get("h", "") == "couronne", 4.0) and "couronne" in Atifer.store())
	p.choose("heros")
	await pause(0.3)
	await press_text("L'acheter")
	await pause(0.6)
	await shot("atifer_mis")
	p.close()
	await wait(playing, 6.0)
	await pause(1.2)
	await shot("chaton_habille")
	await check("ses amis le voient habille", Compagnons.dressed(Avatar.default_look()).compagnon == [Compagnons._ranks().find("chaton"), 4, 1, 2, 0, Atifer.rank("couronne"), Atifer.rank("heros")])


func e_cabane() -> void:
	## Grimper, regarder la pièce, redescendre ; puis la balançoire.
	if not await _raise("cabane", Vector2(-34, 8)):
		return
	main.cam.dist = 11.0
	await pause(1.0)
	await shot("cabane")
	main.bugs.clear()                    # un papillon devant l'échelle passerait avant elle
	await check("on propose de grimper", await wait(func(): return main.current != null and main.current.label == "Grimper", 5.0))
	await act()
	await check("dans la cabane", await wait(func(): return main.inside and main.room != null and main.room.lieu == "maison:cabane" and playing(), 12.0))
	await pause(1.0)
	await shot("cabane_dedans")
	await check("quelques meubles y sont deja", Jeu.monde.maison.pieces.cabane.poses.size() == 4)
	main._go_out("")
	await check("on redescend au pied de l'arbre", await wait(func(): return not main.inside and playing(), 12.0) and main.player.pos2().distance_to(main.batiments.threshold("cabane")) < 1.2)
	var r := main.batiments.ready_node("cabane")
	var bal: Interactable = r.acts.filter(func(i: Interactable) -> bool: return i.kind == "balancelle")[0]
	var way := main.walk.find_path(main.batiments.threshold("cabane"), Vector2(bal.pos.x, bal.pos.z))
	await check("on arrive a la balancoire", not way.is_empty() and way[-1].distance_to(Vector2(bal.pos.x, bal.pos.z)) < bal.radius)
	main.treehouse.act(bal)
	await check("assis", main.player.sitting and main.treehouse._on)
	main.cam.dist = 7.0
	for n in 14:
		await wait(func(): return absf(main.treehouse._a) < 0.3 and absf(main.treehouse._w) > 0.3, 3.0)
		main.treehouse.world_tap(Vector2.ZERO, Vector3.ZERO)
		await pause(0.35)
	await check("on monte haut (%.2f)" % main.treehouse._best, main.treehouse._best > 0.7)
	await wait(func(): return absf(main.treehouse._a) > 0.6, 4.0)
	await shot("balancoire")
	main.hud.stick = Vector2(0, 0.9)
	await pause(0.5)
	main.hud.stick = Vector2.ZERO
	await check("on descend", await wait(func(): return not main.player.sitting and playing(), 5.0) and main.player.avatar.rotation.x == 0.0 and not main.walk.blocked(main.player.pos2(), 0.1))


func e_arcade() -> void:
	## La salle de jeux : une pièce de plus, trois bornes, trois jeux qui se jouent vraiment.
	await wait(playing, 8.0)
	Jeu.monde.maison.niveau = 9
	for k: String in Plans.PIECES:
		if k != "cabane":
			Plans.open_piece(k)
	main._go_in("maison:arcade")
	await check("dans la salle de jeux", await wait(func(): return main.inside and main.room.lieu == "maison:arcade" and playing(), 12.0))
	await pause(1.0)
	await shot("salle_jeux")
	var bornes := main.room.inter.all().filter(func(i: Interactable) -> bool: return i.kind == "borne_jeu")
	await check("trois bornes", bornes.size() == 3)
	for i: Interactable in bornes:
		var way := main.room.walk.find_path(main.player.pos2(), i.stand)
		await check("on arrive devant", not way.is_empty())
	for g: String in ["casse", "train", "mouton"]:
		var b: Interactable = bornes.filter(func(i: Interactable) -> bool: return i.data.item == "borne_" + g)[0]
		main.treehouse.act(b)
		await check("%s s'ouvre" % g, await wait(func(): return main.panel is BornePanel and main.panel.game == g, 5.0))
		var p: BornePanel = main.panel
		await pause(0.8)
		await shot("borne_%s_titre" % g)
		p._start()
		var t0 := p.t
		var shots := 0
		while p.step != "fin" and p.t - t0 < 26.0:
			_play_machine(p)
			if shots == 0 and p.t - t0 > 7.0:
				shots = 1
				await shot("borne_%s" % g)
			await get_tree().process_frame
		await check("%s : des points (%d)" % [g, p.score], p.score > 0)
		while p.step != "fin":
			p.lives = 1
			p.lose()
		await pause(0.6)
		await shot("borne_%s_fin" % g)
		await check("%s : le record est garde" % g, int(Jeu.state.records.get("borne_" + g, 0)) == p.score)
		await press_text("Encore une fois")
		await check("%s : on recommence" % g, await wait(func(): return p.step in ["pret", "jeu"] and p.score == 0 and p.lives == 3, 4.0))
		p.close()
		await wait(playing, 5.0)
	main._go_out(main.room.plan.retour)
	await wait(playing, 10.0)
	main._go_out("maison:salon")
	await wait(playing, 10.0)
	main._go_out("")
	await wait(func(): return not main.inside and playing(), 12.0)


func _play_machine(p: BornePanel) -> void:
	## Un joueur correct : il vise la balle, il tourne vers le voyageur, il saute à temps.
	if p is CassePanel:
		if p.stuck and p.step == "jeu":
			var e := InputEventScreenTouch.new()
			e.pressed = false
			e.position = Vector2(p.pad * p.u, 200)
			p.touch(e)
		elif not p.balls.is_empty():
			p.goal = clampf(p.balls[0][0].x + sin(p.t * 3.0) * 1.2, p.half(), 32.0 - p.half())
	elif p is TrainPanel:
		var h: Vector2i = p.body_[0]
		var goal: Vector2i = p.gare if p.gare.x >= 0 else (p.folk.keys()[0] if not p.folk.is_empty() else h)
		var d := goal - h
		for w: Vector2i in [Vector2i(signi(d.x), 0), Vector2i(0, signi(d.y)), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
			if w != Vector2i.ZERO and w != -p.dir and h + w not in p.body_:
				p.next = w
				break
	elif p is MoutonPanel and p.step == "jeu":
		for o: Array in p.things:
			if o[1] != "trefle" and o[0] > 6.0 and o[0] - 6.0 < p.speed() * 0.30 and p.jumps == 0:
				var e := InputEventScreenTouch.new()
				e.pressed = true
				p.touch(e)
				break


func e_boutons() -> void:
	## Un gros bouton, une dalle, un portail, une haie et une lampe : tout répond à sa couleur.
	await wait(playing, 8.0)
	var c := Vector2.INF
	for n in 400:
		# un carré d'herbe bien plat, sans rien dessus
		var at := Vector2.from_angle(n * 2.4) * (8.0 + n * 0.09)
		var free := true
		for dx in range(-4, 4):
			for dz in range(-4, 4):
				free = free and not main.walk.blocked(at + Vector2(dx, dz), 0.4) and absf(main.walk.height(at.x + dx, at.y + dz) - main.walk.height(at.x, at.y)) < 0.25
		if free:
			c = at
			break
	if not await check("un endroit libre", c != Vector2.INF):
		return
	var o := main.outside
	var put_ := func(i: String, dx: float, dz: float, more := {}) -> String:
		return o.add({"i": i, "x": c.x + dx, "z": c.y + dz, "r": 0.0, "v": 0}.merged(more))
	var gate: String = put_.call("grand_portail", 0.0, -2.0)
	var hedge: String = put_.call("haie_secrete", -2.6, -2.0, {"b": 4})
	var lamp: String = put_.call("lampadaire", 2.4, -1.8, {"b": 1})
	var red: String = put_.call("gros_bouton", 1.2, 0.2)
	var slab: String = put_.call("dalle_magique", -1.8, 0.6, {"b": 4})
	main.player.teleport(c + Vector2(0.4, 1.4), Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.dist = 8.0
	main.cam.snap()
	await pause(0.8)
	await shot("boutons_fermes")
	await check("ferme : on ne passe pas", main.walk.blocked(c + Vector2(0, -2.0), 0.15) and main.walk.blocked(c + Vector2(-2.6, -2.0), 0.15))
	main.gears._press(o, red)
	await check("le rouge ouvre le portail et eteint la lampe, ou l'inverse", Mecanismes.linked(o.store, 1).size() == 2)
	if not Mecanismes.active(o.store[gate]):
		main.gears._press(o, red)
	await pause(1.2)
	await check("ouvert : on passe", not main.walk.blocked(c + Vector2(0, -2.0), 0.15) and Mecanismes.active(o.store[lamp]))
	await shot("boutons_ouvert")
	main.player.teleport(c + Vector2(-1.8, 1.6), Vector2(0, -1))
	await pause(0.3)
	main.player.teleport(c + Vector2(-1.8, 0.6), Vector2(0, -1))
	var opened := await wait(func(): return Mecanismes.active(o.store[hedge]), 3.0)
	log_line("dalle : %s, ouverte %s, dalles %s, on est a %s, dalle a %s, sous nos pieds « %s », bloque %s" % [slab, opened, str(o.slabs()), str(main.player.pos2()), str(c + Vector2(-1.8, 0.6)), main.gears._slab, main.walk.blocked(c + Vector2(-2.6, -2.0), 0.1)])
	await check("la dalle ouvre la haie bleue", opened and not main.walk.blocked(c + Vector2(-2.6, -2.0), 0.1))
	await pause(1.1)
	await shot("dalle_haie")
	var i: Interactable = o._acts[lamp][0]
	await check("la lampe propose de la relier", main.gears.extras(i).size() == 1)
	main.gears.second(i, "canal")
	await wait(func(): return main.panel is ChoixPanel, 4.0)
	await pause(0.6)
	await shot("canaux")
	await press_tile("Bleu")
	await wait(playing, 5.0)
	await check("la lampe est passee au bleu", Poses.canal(o.store[lamp]) == 4 and Mecanismes.linked(o.store, 4).size() == 2)
	var sent: Dictionary = Rustine.clean({"poses": {gate: o.store[gate], lamp: o.store[lamp]}}).get("poses", {})
	await check("tout voyage entre deux telephones", sent.has(gate) and sent[gate].get("off", false) == true and sent.has(lamp) and int(sent[lamp].get("b", 0)) == 4)
	for id: String in [gate, hedge, lamp, red, slab]:
		o.take_away(id)
		o.store.erase(id)


func _foot_robot(g: Foot) -> Callable:
	## Il court derrière le ballon, vise le but, et tire dès qu'il est dessus.
	return func() -> Vector2:
		var p := g.me_at()
		var b := g.ball.at2()
		var to := (Foot.goal_of(g.side) - b).normalized()
		var behind := b - to * 1.1
		if p.distance_to(b) < 1.5 and (b - p).normalized().dot(to) > 0.2:
			g.shoot()
			return to
		var d := (behind if (p - b).dot(to) > -0.2 else b) - p
		return d.limit_length(1.0)


func _foot_fingers(g: Foot) -> void:
	## Deux pouces à la fois : le gauche court, le droit touche « Courir », puis « Tirer ». On file plus vite, le geste se voit, on ne s'arrête pas.
	var pad: Manette = g.pad
	var x := pad.get_global_transform()
	for c in g.pals:
		c.put(g.stade.at_field(Vector2(8.0, -5.2)), Vector2(-1, 0))      # les habitants nous laissent la place
	main.player.teleport(g.stade.at_field(Vector2(-8.6, 4.6)), Vector2(1, 0))
	g.ball.put(Vector2(-3.4, 4.6))
	var from := x * Vector2(260, 470)
	touch(from, true, 1)
	await get_tree().process_frame
	move(from + Vector2(130, 0), Vector2(130, 0), 1)
	await pause(0.45)
	var plain := main.player.speed
	await tap(x * pad.center("course"), 2)
	await pause(0.35)
	var quick := main.player.speed
	await check("« Courir » accelere (%.1f puis %.1f m/s), le manche tenu" % [plain, quick], plain > 3.6 and quick > plain * 1.25 and pad.stick.x > 0.9)
	await shot("foot_course")
	await wait(func(): return g._in_reach(g.ball), 3.0)
	await tap(x * pad.center("tir"), 2)
	var slow := 99.0
	var seen := 0.0
	for k in 7:
		await pause(0.05)
		slow = minf(slow, main.player.speed)
		if main.player.avatar.on_the_run():
			seen += 0.05
	await check("le tir part en pleine course (ballon a %.1f m/s)" % g.ball.v.length(), g.ball.v.length() > 9.0)
	await check("on ne s'arrete pas pour tirer (%.1f m/s), et le geste se voit (%.2f s)" % [slow, seen], slow > 3.0 and seen >= 0.2)
	touch(from + Vector2(130, 0), false, 1)
	await pause(0.3)
	# « Tirer » touché un peu trop tôt : le tir attend le ballon
	main.player.teleport(g.stade.at_field(Vector2(-6.0, 4.6)), Vector2(1, 0))
	g.ball.put(Vector2(-3.6, 4.6))
	g.robot = func() -> Vector2: return Vector2(1, 0)
	await pause(0.15)
	await tap(x * pad.center("tir"), 2)
	await check("touche trop tot, le tir part des que le ballon est a portee", await wait(func(): return g.ball.v.length() > 9.0, 0.8))
	await check("le souffle revient", await wait(func(): return g.breath > 0.99, 8.0))


func e_stade() -> void:
	## Le Stade : l'accueil, un match complet contre des habitants, des points, la boutique ; et la façade en ville.
	await _to_town()
	var th := main.batiments.threshold("stade")
	await check("la maison au ballon est en ville", th != Vector2.INF and not main.walk.find_path(main.player.pos2(), th).is_empty())
	main.player.teleport(th + Vector2(0, 3.0), Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.dist = 11.0
	main.cam.snap()
	await pause(1.0)
	await shot("stade_facade")
	main._go_in("stade")
	await wait(func(): return main.inside and main.room is LieuStade and playing(), 14.0)
	await pause(1.0)
	await shot("stade_accueil")
	main.defis.choose("stade")
	await wait(func(): return main.panel is DefiPanel, 5.0)
	await pause(0.8)
	await shot("stade_choix")
	main.panel.close()
	await wait(playing, 5.0)
	var m: Dictionary = Defis.mine().stade
	var had := int(m.pts)
	main.defis.begin("foot", 0)
	await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
	var g := main.defis.game as Foot
	if not await check("le match demarre", g != null):
		return
	await check("trois contre trois", g.folk.size() == 6 and g.folk.values().filter(func(x: Dictionary) -> bool: return x.k == 0).size() == 3)
	await pause(0.7)
	await shot("foot_debut")
	await _foot_fingers(g)
	g.robot = _foot_robot(g)
	var shots := 0
	var out := 0.0
	var goals := 0
	while is_instance_valid(g) and g.running and g.t < 220.0:
		await pause(0.3)
		if not is_instance_valid(g) or not g.running:
			break
		out = maxf(out, maxf(absf(g.ball.p.x) - LieuStade.FX, absf(g.ball.p.z) - LieuStade.FZ))
		if g.phase == "but" and g.score[0] + g.score[1] > goals:
			goals = g.score[0] + g.score[1]
			if goals < 3:
				await shot("foot_but_%d" % goals)
		elif shots < 3 and int(g.t / 9.0) > shots:
			shots += 1
			await shot("foot_%d" % shots)
	await check("le ballon reste sur le terrain (%.2f m)" % out, out < 0.95)
	await check("on a marque (%s)" % str(g.score if is_instance_valid(g) else "-"), is_instance_valid(g) and g.score[0] + g.score[1] > 0)
	await wait(func(): return main.panel is ConcertPanel, 10.0)
	await pause(1.4)
	await shot("foot_fin")
	await check("des points du stade (%d)" % (int(m.pts) - had), int(m.pts) > had)
	await press_text("Terminer")
	await wait(playing, 8.0)
	m.pts = 500
	main.defis.open_shop("stade")
	await pause(0.8)
	await shot("stade_boutique")
	await check("tous les prix du stade", main.panel is PointsPanel and main.panel.goods.size() == Defis.prizes("stade").size() and Defis.prizes("stade").size() >= 7)
	main.close_windows()
	await wait(playing, 5.0)


# --- les maisons de jeux de la ville (0.27) ----------------------------------------------------------------------------------------------

func _house_in(h: String) -> bool:
	## La façade, l'entrée, l'accueil et le choix du jeu : la même chose pour les quatorze.
	if not Jeu.in_town():
		await _to_town()
	elif main.inside:
		await main._go_out("")
		await wait(playing, 10.0)
	var th := main.batiments.threshold(h)
	if not await check("%s : elle est en ville, et l'on y va a pied" % h, th != Vector2.INF and not main.walk.find_path(main.player.pos2(), th).is_empty()):
		return false
	main.news.clear()
	main.player.teleport(th + Vector2(0, 0.6), Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.pitch = 0.10
	main.cam.dist = 13.5
	main.cam.snap()
	await pause(0.8)
	await shot(h + "_facade")
	main._go_in(h)
	if not await check("%s : on entre" % h, await wait(func(): return main.inside and main.room is LieuDefi and main.room.lieu == h and playing(), 20.0)):
		return false
	await pause(1.0)
	await shot(h + "_accueil")
	var r := main.room as LieuDefi
	var way := Vector2.INF
	for cell: Array in r.inter._cells.values():
		for i: Interactable in cell:
			if i.kind == "sortie":
				way = Vector2(i.pos.x, i.pos.z)
	await check("%s : quelqu'un accueille, et l'on peut ressortir" % h, r.hosts.size() == 1 and way != Vector2.INF and r.walk.connected(main.player.pos2(), way - Vector2(0, 0.9)))
	return true


func _house_play(h: String, g: String, rank := 0) -> JeuMaison:
	## Ouvre le choix, puis lance une partie, seul avec des habitants.
	main.defis.choose(h)
	await wait(func(): return main.panel is DefiPanel, 5.0)
	await pause(0.7)
	await shot(h + "_choix")
	if main.panel:
		main.panel.close()
	await wait(playing, 5.0)
	main.defis.begin(g, rank)
	await wait(func(): return main.defis.game != null and main.defis.game.running, 16.0)
	var n := main.defis.game as JeuMaison
	await check("%s : la partie commence" % h, n != null)
	if n:
		await _cross(n, g)
	return n


func _cross(n: PartieRecre, g: String, stay := true) -> void:
	## La croix, au vrai doigt : elle demande, et l'on continue (ou l'on arrête).
	await wait(func(): return n._close.visible, 4.0)
	await pause(0.1)
	await tap(n._close.get_global_rect().get_center())
	await check("%s : la croix repond au doigt" % g, await wait(func(): return main.panel is Question, 2.5))
	await pause(0.35)
	await press_text("Continuer" if stay else "Arrêter")
	await wait(func(): return main.panel == null, 4.0)


func e_croix() -> void:
	## Dans chaque défi de la ville, la croix s'ouvre du premier coup, et l'on sort.
	await _to_town()
	for x: Array in [["arene", "boxe1"], ["stade", "foot"], ["parcours", "parcours"], ["manoir", "manoir"], ["labyrinthe", "labyrinthe"]]:
		await main._go_in(x[0])
		await wait(playing, 15.0)
		main.defis.begin(x[1], 0)
		await wait(func(): return main.defis.game != null and main.defis.game.running, 20.0)
		if main.defis.game == null:
			await check("%s : la partie commence" % x[1], false)
			continue
		await _cross(main.defis.game, x[1], false)
		if x[1] == "manoir":
			# ce que l'on y a gagné reste à nous : la page de la fin le dit
			await wait(func(): return main.panel is ConcertPanel, 8.0)
			await pause(1.0)
			await press_text("Terminer")
		await check("%s : et l'on en sort" % x[1], await wait(func(): return main.defis.step == "" and playing(), 12.0))
		await main._go_out("")
		await wait(playing, 15.0)


func _words_of(g: Object) -> Array:
	## Ce que ce jeu lit dans les messages des autres : [clés, mots], tirés de son propre code et de celui dont il descend.
	var keys := ["e", "p", "d", "n", "t", "b"]
	var words := []
	var s: Script = g.get_script()
	while s != null and s.resource_path != "":
		var code := FileAccess.get_file_as_string(s.resource_path)
		for m in RegEx.create_from_string("\\.(?:get|has)\\(\"([A-Za-z_0-9]{1,12})\"").search_all(code):
			if m.get_string(1) not in keys:
				keys.append(m.get_string(1))
		for m in RegEx.create_from_string("\"([a-z_]{1,14})\"").search_all(code):
			if m.get_string(1) not in words:
				words.append(m.get_string(1))
		s = s.get_base_script()
	return [keys, words]


func _absurd(w: Array, rng: RandomNumberGenerator, deep := 0) -> Variant:
	## N'importe quoi : ce qu'enverrait un jeu trafiqué ou abîmé.
	match rng.randi() % (16 if deep < 3 else 12):
		0: return null
		1: return rng.randi() % 2 == 0
		2: return -1
		3: return rng.randi() % 14
		4: return 1 << 40
		5: return rng.randf_range(-9.0, 9.0)
		6: return [INF, -INF, NAN, 1e30][rng.randi() % 4]
		7: return ""
		8: return w[1][rng.randi() % w[1].size()]
		9: return "x".repeat(rng.randi() % 400)
		10: return Vector2(rng.randf_range(-99.0, 99.0), INF if rng.randi() % 5 == 0 else 3.0)
		11:
			var b := PackedByteArray()
			for i in rng.randi() % 60:
				b.append(rng.randi() & 255)
			return b
		12: return 777
		13: return str([1, 777, 3][rng.randi() % 3])
		14:
			var l := []
			for i in rng.randi() % 7:
				l.append(_absurd(w, rng, deep + 1))
			return l
	var d := {}
	for i in rng.randi() % 6:
		var k: Variant = w[0][rng.randi() % w[0].size()] if rng.randi() % 3 > 0 else _absurd(w, rng, 4)
		d[k if k is String or k is int else "z"] = _absurd(w, rng, deep + 1)
	return d


func e_absurde() -> void:
	## Pendant chaque partie de la ville, un autre joueur au jeu trafiqué envoie des milliers de messages absurdes, qu'il mène la partie ou non :
	## rien ne casse, la croix répond toujours, et l'on reprend la main. Cet essai lit le code source : il ne marche pas sur un téléphone.
	await _to_town()
	main.news.hold = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	var l: Array = ["boxe2", "foot", "manoir", "labyrinthe", "bowling", "neige", "danse", "cuisine", "palet", "chaises", "golf", "mode", "voleur", "mystere", "dames", "quatre", "memory", "portrait",
		"cherche", "cache", "soleil", "quiz", "couleurs", "fanions", "peche", "parade"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("jeux="):
			l = Array(a.trim_prefix("jeux=").split("+"))
	for k: String in l:
		for chief: bool in [true, false]:
			var hut := Defis.JEUX.has(k)
			var door: String = Defis.JEUX[k].lieu if hut else ""
			if main.defis.house() != door:
				if main.inside:
					await main._go_out("")
					await wait(playing, 15.0)
				if door != "":
					await main._go_in(door)
					await wait(playing, 15.0)
			var eq := [1, 777] if chief else [777, 1]
			if hut:
				main.defis.begin(k, 0, eq)
			else:
				main.recess.begin(k, 0, eq)
			var game := func() -> PartieRecre: return main.defis.game if hut else main.recess.game
			var idle := func() -> bool: return (main.defis.step if hut else main.recess.step) == "" and playing()
			if not await check("%s : la partie commence" % k, await wait(func(): return game.call() != null and game.call().running, 30.0)):
				continue
			var g: PartieRecre = game.call()
			var called := "%s, %s" % [k, "je mene" if chief else "il mene"]
			log_line("%s : %d messages absurdes" % [called, await _flood(g, game, rng)])
			if is_instance_valid(g) and game.call() == g and g.running:
				await _cross(g, called, false)
			await pause(0.5)
			for q in 40:                     # la page des résultats peut tarder un peu
				if idle.call():
					break
				if main.panel is ConcertPanel:
					await pause(1.2)
					await press_text("Terminer")
				elif main.panel != null:
					main.panel.close()
				await pause(0.35)
			await check("%s : et l'on reprend la main" % k, await wait(idle, 15.0))


func _flood(g: PartieRecre, game: Callable, rng: RandomNumberGenerator) -> int:
	## Vingt messages absurdes par image, pendant 240 images. Rend le nombre envoyé.
	var w := _words_of(g)
	var sent := 0
	for f in 240:
		for j in 20:
			if not is_instance_valid(g) or game.call() != g:
				return sent
			var d := {}
			for i in rng.randi() % 7:
				d[w[0][rng.randi() % w[0].size()]] = _absurd(w, rng, 1)
			if rng.randi() % 4 > 0:
				d["e"] = ["etape", "suite", "points", "fait"][rng.randi() % 4] if rng.randi() % 3 == 0 else w[1][rng.randi() % w[1].size()]
			g.hears(777, d)
			sent += 1
		await get_tree().process_frame
	return sent


func _house_end(h: String, had: int) -> void:
	## La page de la fin, les points, le tampon, et la boutique.
	await check("%s : la page de la fin" % h, await wait(func(): return main.panel is ConcertPanel, 12.0))
	await pause(1.4)
	await shot(h + "_fin")
	var m: Dictionary = Defis.mine()[h]
	await check("%s : des points (%d), et un tampon" % [h, int(m.pts) - had], int(m.pts) > had and Passeport.has(h))
	await press_text("Terminer")
	await wait(playing, 8.0)
	if Defis.prizes(h).is_empty():
		return
	m.pts = 900
	main.defis.open_shop(h)
	await pause(0.8)
	await shot(h + "_boutique")
	await check("%s : ses prix" % h, main.panel is PointsPanel and main.panel.goods.size() >= 3)
	if main.panel:
		main.panel.close()
	await check("%s : et l'on reprend la main" % h, await wait(playing, 5.0))


func e_chaises() -> void:
	## Les chaises musicales, de la façade à la page de la fin.
	if not await _house_in("chaises"):
		return
	var had := int(Defis.mine().chaises.pts)
	var g := await _house_play("chaises", "chaises", 0) as ChaisesMusicales
	if g == null:
		return
	await check("huit dans la ronde, sept chaises", g.in_.size() == 8 and g.chairs.size() == 7)
	await pause(1.2)
	await shot("chaises_ronde")
	g.robot = func() -> Vector2:
		var p := g.me_at() - ChaisesMusicales.C
		if g.step_ == "stop":
			var k := g._free_chair(g.me_at(), 99.0)
			return (g.chairs[k][1] - g.me_at()).normalized() if k >= 0 else Vector2.ZERO
		return (Vector2(p.y, -p.x).normalized() + p.normalized() * clampf(g._near(g.chairs.size()) + 0.35 - p.length(), -1.0, 1.0)).limit_length(1.0)
	var rounds := 0
	var bad := 0.0
	while is_instance_valid(g) and g.running and g.t < 260.0:
		await pause(0.2)
		if not is_instance_valid(g) or not g.running:
			break
		if g.step_ == "musique" and g.step_t > 0.3 and g.my_key() in g.in_:
			bad = maxf(bad, g._near(g.chairs.size()) - (g.me_at() - ChaisesMusicales.C).length())
		if g.step_ == "assis" and rounds < 2:
			rounds += 1
			await shot("chaises_assis_%d" % rounds)
			await wait(func(): return not is_instance_valid(g) or g.step_ != "assis", 4.0)
	await check("personne ne triche pendant la musique (%.2f)" % bad, bad < 0.12)
	await check("il ne reste qu'un gagnant", is_instance_valid(g) and g.step_ == "fini")
	await _house_end("chaises", had)


func e_danse() -> void:
	## La piste de danse : on suit les flèches, le sol s'allume, et les points montent.
	if not await _house_in("piste_danse"):
		return
	var had := int(Defis.mine().piste_danse.pts)
	var g := await _house_play("piste_danse", "danse", 1) as PisteDeDanse
	if g == null:
		return
	g.concert.alone = true               # pas de carte son ici : le temps passe tout seul
	await check("six danseurs, et des notes (%d)" % g.concert.notes.size(), g.keys().size() == 6 and g.concert.notes.size() > 60)
	g.robot = func() -> void:
		for n: Array in g.concert.notes:
			var d := g.concert.t - float(n[0])
			if d < 0.0:
				break
			if int(n[2]) == 0 and d < 0.08 and int(float(n[0]) * 10.0) % 9 != 0:
				g.press(int(n[1]))
	await pause(6.0)
	await shot("danse_debut")
	# et au vrai doigt : les trois touches répondent
	var p := g.pad.center("haut")
	touch(p, true)
	await pause(0.1)
	await check("la touche répond au doigt", g.pad.held("haut"))
	touch(p, false)
	await pause(14.0)
	await shot("danse_milieu")
	await check("le sol s'allume (%.2f), et l'on enchaine (%d)" % [g.heat, g.best], g.heat > 0.4 and g.best >= 5)
	await wait(func(): return not is_instance_valid(g) or not g.running, 60.0)
	await check("la plupart des pas sont justes", is_instance_valid(g) and g.concert.perfect + g.concert.good > g.concert.notes.size() * 0.6)
	await _house_end("piste_danse", had)


func e_bowling() -> void:
	## Le bowling : six tours complets, des abats, des rigoles, et le compte juste.
	await check("le compte : tout en abats", Bowling.score_of([[0, 0, 10], [1, 0, 10], [2, 0, 10]]) == 60)
	await check("le compte : une reserve puis cinq", Bowling.score_of([[0, 0, 7], [0, 1, 3], [1, 0, 5], [1, 1, 2]]) == 22)
	await check("le compte : rien de special", Bowling.score_of([[0, 0, 3], [0, 1, 4], [1, 0, 0], [1, 1, 9]]) == 16)
	if not await _house_in("bowling"):
		return
	var had := int(Defis.mine().bowling.pts)
	var g := await _house_play("bowling", "bowling", 0) as Bowling
	if g == null:
		return
	await check("quatre pistes occupees, dix quilles chacune", g.lanes.size() == 4 and g.mine().pins.size() == 10)
	await pause(1.0)
	await shot("bowling_vise")
	var st := {"t": 0.0, "n": 0}
	g.robot = func(what: String) -> Variant:
		if what == "manche":
			return Vector2(sin(st.n * 1.7) * 0.4, 0) if g.phase == "vise" and not g.loading else Vector2.ZERO
		if g.phase != "vise":
			st.t = 0.0
			return false
		st.t += 1.0 / 20.0
		if st.t > 0.6 and not g.loading:
			st.n += 1
			return true
		# la flèche balance encore pendant que l'on prend des forces : on lâche quand elle vise la quille de tête
		return g.loading and (g.power < 0.6 or absf(g.aim - clampf(-g.at / 10.6, -0.08, 0.08)) > 0.010)
	var shots := 0
	while is_instance_valid(g) and g.running and g.t < 260.0:
		await pause(0.15)
		if not is_instance_valid(g) or not g.running:
			break
		if shots < 1 and g.phase == "roule" and g.mine().p.y < -4.0:
			shots += 1
			await shot("bowling_roule")
		elif shots == 1 and g.phase == "releve":
			shots += 1
			await shot("bowling_tombees")
	var notes: Array = g.mine().notes if is_instance_valid(g) else []
	log_line("mes lancers : %s ; les points %s" % [notes.map(func(n: Array) -> int: return int(n[2])), g.points if is_instance_valid(g) else {}])
	await check("six tours joues", not notes.is_empty() and int(notes[-1][0]) == 5)
	await check("des quilles tombent (%d)" % notes.reduce(func(a: int, n: Array) -> int: return a + int(n[2]), 0), notes.reduce(func(a: int, n: Array) -> int: return a + int(n[2]), 0) >= 15)
	await check("jamais plus de dix par tour", range(6).all(func(k: int) -> bool: return notes.filter(func(n: Array) -> bool: return int(n[0]) == k).reduce(func(a: int, n: Array) -> int: return a + int(n[2]), 0) <= 10))
	await _house_end("bowling", had)


func e_neige_ville() -> void:
	## La bataille de boules de neige : huit en piste, des murs, des bonshommes, et une équipe qui gagne.
	if not await _house_in("boule_neige"):
		return
	var had := int(Defis.mine().boule_neige.pts)
	var g := await _house_play("boule_neige", "neige", 0) as BatailleNeige
	if g == null:
		return
	await check("quatre contre quatre", g.sides.values().count(0) == 4 and g.sides.values().count(1) == 4)
	await pause(0.8)
	await shot("neige_debut")
	# un mur, au doigt
	await tap(g.pad.center("mur"))
	await pause(0.4)
	await check("un mur de neige est bati", g.walls.values().any(func(w: Dictionary) -> bool: return w.de == g.my_key()))
	await shot("neige_mur")
	g.robot = func() -> Vector2:
		var best := ""
		var bd := 1e9
		for key: String in g.folk:
			if g.sides[key] != g.side and float(g.folk[key].gele) <= 0.0 and g.me_at().distance_to(g.at_of(key)) < bd:
				bd = g.me_at().distance_to(g.at_of(key))
				best = key
		if best == "":
			return Vector2.ZERO
		var d := (g.at_of(best) - g.me_at()).normalized()
		if bd < 6.5 and g.main.player.dir.dot(d) > 0.5:
			g.shoot()
		return d if bd > 3.6 else d.orthogonal() * 0.7 + d * 0.15
	var shots := 0
	var out := 0.0
	while is_instance_valid(g) and g.running and g.t < 220.0:
		await pause(0.25)
		if not is_instance_valid(g) or not g.running:
			break
		out = maxf(out, g.me_at().length())
		if shots < 1 and g.t > 14.0 or shots == 1 and not g._frozen.is_empty() or shots == 2 and g.t > 60.0:
			shots += 1
			await shot("neige_%d" % shots)
	await check("personne ne sort du globe (%.2f)" % out, out <= BatailleNeige.RAYON + 0.1)
	await check("des touches des deux cotes (%s)" % [g.score if is_instance_valid(g) else "-"], is_instance_valid(g) and g.score[0] > 0 and g.score[1] > 0)
	await check("tout le monde est redevenu visible", g._frozen.is_empty() and main.player.visible)
	await _house_end("boule_neige", had)


func e_minigolf() -> void:
	## Le mini-golf : trois trous d'affilée, un vrai coup au doigt, et le compte juste.
	if not await _house_in("minigolf"):
		return
	var had := int(Defis.mine().minigolf.pts)
	var g := await _house_play("minigolf", "golf", 0) as MiniGolf
	if g == null:
		return
	await check("trois trous, quatre balles", g.course.size() == 3 and g.balls.size() == 4)
	await wait(func(): return g.my_turn(), 8.0)
	await shot("golf_trou_1")
	# au doigt : on tire en arrière, et on lâche
	var s: Dictionary = g.balls[g.my_key()]
	var p0: Vector2 = s.b.p
	var d := (g.hole.cup - p0).normalized()
	var c := main.cam.cam.unproject_position(Interieur.ORIGIN + Vector3(g._centre.x + p0.x, 0.12, g._centre.y + p0.y))
	touch(c, true)
	for i in 8:
		move(c - d * 14.0 * (i + 1), -d * 14.0)
		await pause(0.05)
	await check("la fleche suit le doigt", g._dots[0].visible)
	await shot("golf_vise")
	touch(c - d * 112.0, false)
	await pause(0.3)
	await check("la balle part, un coup compte", int(s.coups) == 1 and s.b.p.distance_to(p0) > 0.05)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen := 0
	while is_instance_valid(g) and g.running and g.t < 320.0:
		await pause(0.15)
		if not is_instance_valid(g) or not g.running:
			break
		if g.k != seen and g.my_turn():
			seen = g.k
			await shot("golf_trou_%d" % (seen + 1))
		if g.my_turn():
			var best := Vector2.ZERO
			var bv := 1e9
			for i in 40:
				var v := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.8, GolfTrou.FORT) if i % 3 else (g.hole.cup - g.balls[g.my_key()].b.p as Vector2).normalized().rotated(rng.randf_range(-0.1, 0.1)) * rng.randf_range(1.0, GolfTrou.FORT)
				var e := g.hole.value(g.hole.dry_run(g.balls[g.my_key()].b.p, v, g.step_t))
				if e < bv:
					bv = e
					best = v
			g.strike(best)
	var notes: Dictionary = {}
	if is_instance_valid(g):
		for key: String in g.balls:
			notes[g.name_key(key)] = g.balls[key].notes
	log_line("les coups : %s" % [notes])
	await check("trois trous notes pour chacun", not notes.is_empty() and notes.values().all(func(l: Array) -> bool: return l.size() == 3 and l.all(func(n: int) -> bool: return n >= 1 and n <= MiniGolf.PLUS)))
	await check("le moins de coups passe devant", is_instance_valid(g) and g.points[g.ranking()[0]] <= g.points[g.ranking()[-1]])
	await _house_end("minigolf", had)


func e_voleur() -> void:
	## Qui a volé le chapeau ? Trois manches : des missions, un vol, les phrases, le vote et la vérité.
	if not await _house_in("chapeau_vole"):
		return
	var had := int(Defis.mine().chapeau_vole.pts)
	var g := await _house_play("chapeau_vole", "voleur", 0) as VoleurDeChapeau
	if g == null:
		return
	await check("sept a la soiree, trois voleurs differents, et moi une fois", g.keys().size() == 7 and g.thieves.size() == 3 and g.thieves[0] != g.thieves[1] and g.thieves[1] != g.thieves[2] and g.my_key() in g.thieves and g.thieves[0] != g.my_key())
	g.robot = func(what: String) -> Variant:
		var me := g.my_key()
		var to := Vector2.INF
		if g.i_steal():
			if g.gone_hat < 0 and g.step_t > 6.0:
				for i in g.stands.size():
					if g.hat_at(i).distance_to(g.me_at()) < g.hat_at(0).distance_to(g.me_at()) or i == 0:
						to = g.hat_at(i)
		elif not g.todo.get(me, []).is_empty():
			to = g.station(g.todo[me][0])
		if what == "main":
			return to != Vector2.INF and g.me_at().distance_to(to) < 1.2
		if to == Vector2.INF or g.me_at().distance_to(to) < 1.1:
			return Vector2.ZERO
		var path := g.place.walk.find_path(main.player.pos2(), g.place.to_world(to))
		var n: Vector2 = path[0] if not path.is_empty() else g.place.to_world(to)
		if n.distance_to(main.player.pos2()) < 0.25 and path.size() > 1:
			n = path[1]
		return (n - main.player.pos2()).normalized()
	var seen := {}
	var talked := 0
	var voted := 0
	while is_instance_valid(g) and g.running and g.t < 460.0:
		await pause(0.2)
		if not is_instance_valid(g) or not g.running:
			break
		var tag := "%s_%d" % [g.step_, g.round_]
		if not seen.has(tag):
			seen[tag] = true
			await pause(0.5)
			if g.round_ == 0 or g.step_ == "carte" and g.i_steal():
				await shot("voleur_%s" % tag)
		if g.step_ == "parole" and talked <= g.round_ and g.step_t > 3.0 and is_instance_valid(g._ui):
			talked = g.round_ + 1
			var b: Bouton = g._ui.find_child("Phrases", true, false).get_child(0)
			await tap(b.get_global_rect().get_center())
			await pause(0.3)
			await check("manche %d : ma phrase est dite (%s)" % [g.round_ + 1, g.said], g.said.any(func(x: Array) -> bool: return x[0] == g.my_key()))
			await wait(func(): return not is_instance_valid(g) or g.step_t > 12.0 or g.step_ != "parole", 14.0)
			if g.round_ == 0:
				await shot("voleur_paroles")
		if g.step_ == "vote" and voted <= g.round_ and g.step_t > 0.6 and is_instance_valid(g._ui):
			voted = g.round_ + 1
			var cards := g._ui.find_child("Cartes", true, false)
			var k := 0
			for c: CarteJoueur in cards.get_children():
				if c.nom == g.name_key(g.thief):
					k = c.get_index()
			await tap((cards.get_child(k) as Control).get_global_rect().get_center())
			await pause(0.2)
			await check("manche %d : mon vote compte" % (g.round_ + 1), g.votes.has(g.my_key()))
	log_line("la soiree : %s ; les points %s" % [seen.keys(), g.points if is_instance_valid(g) else {}])
	await check("trois manches, et au moins deux vols", ["verdict_0", "verdict_1", "verdict_2"].all(func(x: String) -> bool: return seen.has(x)) and seen.keys().filter(func(x: String) -> bool: return x.begins_with("vote")).size() >= 2)
	await _house_end("chapeau_vole", had)


func e_mode() -> void:
	## Le podium de mode : un thème, on s'habille avec des vêtements prêtés, on défile, on donne des étoiles, et l'on retrouve ses habits.
	if not await _house_in("podium_mode"):
		return
	var had := int(Defis.mine().podium_mode.pts)
	var mine := JSON.stringify(Jeu.state.look)
	var wardrobe := JSON.stringify(Jeu.state.outfits)
	var g := await _house_play("podium_mode", "mode", 0) as DefileDeMode
	if g == null:
		return
	await pause(1.4)
	await shot("mode_theme")
	await check("on s'habille", await wait(func(): return g.step_ == "habille" and is_instance_valid(g._dress), 10.0))
	await pause(1.2)
	await shot("mode_habille")
	var th: Dictionary = DefileDeMode.THEMES[g.theme_]
	# au doigt : un onglet, puis un vêtement que l'on ne possède pas
	var tabs := g._dress._tabs.get_children()
	await check("seulement les vetements, pas le visage (%d onglets)" % tabs.size(), tabs.size() == 5)
	await tap((tabs[3] as Control).get_global_rect().get_center())
	await pause(0.5)
	var cases := g._dress._list.find_children("*", "Case", true, false)
	await check("les chapeaux sont pretes (%d)" % cases.size(), cases.size() > 20)
	await tap((cases[5] as Control).get_global_rect().get_center())
	await pause(0.5)
	await check("le mannequin le porte", g.looks[g.my_key()].hat.size() == 2 and g.model.look.hat.size() == 2)
	await shot("mode_chapeau")
	# puis une belle tenue dans le thème
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var best := {}
	var bv := -1.0
	for k in 12:
		var l := DefileDeMode.compose(th, 1.0, rng)
		if DefileDeMode.taste(l, th) > bv:
			bv = DefileDeMode.taste(l, th)
			best = l
	g._dress.look.merge({"top": best.top, "bottom": best.bottom, "shoes": best.shoes, "hat": best.hat}, true)
	await tap(g._dress._ok.get_global_rect().get_center())
	var seen := {}
	while is_instance_valid(g) and g.running and g.t < 260.0:
		await pause(0.2)
		if not is_instance_valid(g) or not g.running:
			break
		if g.step_ == "passe" and not seen.has(g.who):
			seen[g.who] = true
			await wait(func(): return not is_instance_valid(g) or g.step_t > DefileDeMode.MARCHE + 0.4, 8.0)
			if not is_instance_valid(g) or not is_instance_valid(g._ui):
				continue
			var row: HBoxContainer = g._ui.get_child(0)
			await tap((row.get_child(3) as Control).get_global_rect().get_center())
			await pause(0.3)
			if g.who == g.my_key():
				await check("ma pose", g._posed != "")
				await shot("mode_moi")
			else:
				if seen.size() <= 2:
					await shot("mode_passe_%d" % seen.size())
				await check("quatre etoiles pour %s" % g.name_key(g.who), int(g.stars.get(g.who, {}).get(g.my_key(), 0)) == 4)
		if g.step_ == "palmares" and not seen.has("fin"):
			seen["fin"] = true
			await pause(1.0)
			await shot("mode_palmares")
	await check("les six ont defile", seen.size() == 7)
	await check("j'ai retrouve mes vetements, et rien de prete n'est reste", JSON.stringify(Jeu.state.look) == mine and JSON.stringify(Jeu.state.outfits) == wardrobe and main.player.visible)
	await _house_end("podium_mode", had)


func e_grand_panneau() -> void:
	## Le grand panneau, à l'entrée de la ville : l'heure, ce qui se joue, ce qui vient, et le chemin jusqu'à la porte. Puis le passeport.
	await _to_town(15.7)
	if main.inside:                      # l'étape d'avant a pu finir dans une maison de la ville
		await main._go_out("")
		await wait(playing, 15.0)
	var B := main.board
	await check("le grand panneau est debout a l'entree", is_instance_valid(B._stand) and B._stand.get_node_or_null("Ecran") != null)
	main.cam.yaw = 0.0
	main.cam.pitch = 0.40
	main.cam.dist = CameraRig.WALK
	main.cam.snap()
	await pause(1.0)
	await wait(func(): return not main.news.busy(), 12.0)
	await shot("panneau_arrivee")
	await check("on va a pied devant", await go_near(B._read.stand, 0.8) and await wait(func(): return main.current == B._read, 3.0))
	await check("il dit l'heure qu'il est", await wait(func(): return B._ecran.time == Clock.label(), 3.0))
	var h := Maisons.of_hour()
	await check("en ce moment : la maison de l'heure", await wait(func(): return B._ecran.now.get("nom", "") == Db.batiments[h].nom, 12.0))
	await check("bientot : le concours de peche, a 16 heures", await wait(func(): return B._ecran.soon.get("nom", "") == Recre.JEUX.peche.nom, 24.0))
	await shot("panneau_de_pres")
	await check("des ballons devant la maison de l'heure", is_instance_valid(B._feast) and Vector2(B._feast.position.x, B._feast.position.z).distance_to(main.batiments.threshold(h)) < 0.1)
	# la fenêtre
	await act()
	if not await check("le programme s'ouvre", await wait(func(): return main.panel is VillePanel, 5.0)):
		return
	var p := main.panel as VillePanel
	await pause(0.5)
	await check("quatre pages", p.tabs.size() == 4)
	await check("la maison de l'heure en premier", String(p._all.keys()[0]).begins_with("heure:") and p._all.values()[0].nom == Db.batiments[h].nom)
	await shot("panneau_maintenant")
	await press_node(p._tab_row.get_child(1))
	await check("tous les jeux, les quatorze maisons comprises", Maisons.TOUTES.all(func(k: String) -> bool: return p._all.has(k)))
	await shot("panneau_jeux")
	await press_node(p._tab_row.get_child(2))
	await check("les boutiques et leurs heures", p._all.size() == 7 and String(p._all["b:verriere"].s[0]).begins_with("Ouvert"))
	await shot("panneau_boutiques")
	await press_node(p._tab_row.get_child(3))
	await check("quatorze places dans le passeport", p._grid.get_child_count() == 14)
	for k: String in ["bowling", "chaises", "mystere", "minigolf", "podium_mode"]:
		Passeport.stamp(k)
	p.show_tab("passeport")
	p.choose("bowling")
	await pause(0.4)
	await check("le tampon porte la date du jour", String(p._all.bowling.heures).contains("avril"))
	await shot("panneau_passeport")
	# « Y aller »
	p.choose("bowling")
	await pause(0.3)
	await press_text("Y aller")
	await check("le chemin s'allume, jusqu'a sa porte", await wait(func(): return main.panel == null and main.trail.led() == Db.batiments.bowling.nom and main.trail._path.size() > 0, 5.0))
	await pause(0.6)
	await check("les pas de lumiere sont au sol", main.trail._mm.multimesh.visible_instance_count > 4)
	await shot("panneau_y_aller")
	var door := main.batiments.threshold("bowling")
	await check("on y arrive a pied", await go_near(door, 0.8, 60.0))
	await check("et le chemin s'eteint : on y est", await wait(func(): return main.trail.led() == "", 3.0))
	# le chemin s'efface si l'on touche le bouton
	main.trail.lead(main.batiments.threshold("chaises"), "Les Chaises Musicales", "chaise")
	await pause(0.5)
	await check("le bouton dit ou l'on va", main.hud._lead.visible and main.hud._lead_text.text.begins_with("Les Chaises Musicales"))
	await press_node(main.hud._lead)
	await check("un doigt dessus, et il s'efface", main.trail.led() == "")
	# l'heure tourne
	Clock.hour = 16.02
	var h2 := Maisons.of_hour()
	await check("une heure plus tard, une autre maison", h2 != h)
	await check("les ballons ont change de porte", await wait(func(): return is_instance_valid(B._feast) and Vector2(B._feast.position.x, B._feast.position.z).distance_to(main.batiments.threshold(h2)) < 0.1, 4.0))
	# points doublés
	main.trail.clear()
	# le dernier tampon : la clé d'or
	for k: String in Maisons.TOUTES:
		if k != "cafe_jeux":
			Passeport.stamp(k)
	var coins := int(Jeu.state.songes)
	await check("treize tampons : pas encore", not Passeport.reward(main) and Passeport.count() == 13)
	Passeport.stamp("cafe_jeux")
	await check("quatorze : la cle d'or et les piecettes", Passeport.reward(main) and Jeu.in_stock(Passeport.CLE) == 1 and int(Jeu.state.songes) == coins + Passeport.PIECES)
	await pause(0.5)
	await shot("panneau_cle_d_or")
	await check("une seule fois", not Passeport.reward(main))
	# et du téléphone
	main.board.open_town("passeport")
	await check("du telephone aussi", await wait(func(): return main.panel is VillePanel, 4.0) and (main.panel as VillePanel).tab == "passeport")
	await pause(0.5)
	await shot("panneau_passeport_plein")
	await shut()
	# de nuit, il brille
	Clock.hour = 22.5
	main.player.teleport(Affiche.EN_VILLE + Vector2(1.5, 4.0), Vector2(-0.2, -1))
	main.cam.yaw = 0.0
	main.cam.pitch = 0.40
	main.cam.dist = CameraRig.WALK
	main.cam.snap()
	await pause(1.4)
	await check("le soir : la fete", await wait(func(): return B._ecran.now.get("nom", "") == "La fête du soir", 14.0))
	await shot("panneau_nuit")
	# de dos
	main.player.teleport(Affiche.EN_VILLE + Vector2(1.0, -5.0), Vector2(0, 1))
	Clock.hour = 11.0
	main.cam.yaw = PI
	main.cam.pitch = 0.40
	main.cam.dist = CameraRig.WALK
	main.cam.snap()
	await pause(1.0)
	await shot("panneau_de_dos")


func e_grand_chantier() -> void:
	## Le grand chantier. Sans internet, on bâtit avec les habitants ; avec le serveur d'essai, c'est la vraie ville qui bâtit, et rien ne se
	## perd quand la réponse se perd.
	Porte.web_off = true
	if not await _house_in("grand_chantier"):
		return
	Ville.store().erase("chantier")
	main.site.d = {}
	main.site.ask(["voir"])
	var S := main.site
	var r := main.room as LieuMaison
	await check("un chantier tout neuf : le trace au sol, trois ouvriers", S.d.n == 1 and int(S.d.etape) == 0 and S._crew.size() == 3 and (r.parts["tour_0"] as Node3D).visible and not (r.parts["tour_1"] as Node3D).visible)
	Jeu.state.bag = [["bois", 90], ["caillou", 90]]
	for x: Array in [[Vector2(r.info.monument[0], r.info.monument[1] + 3.3), "au pied du monument"], [Vector2(r.info.tas[0][0], r.info.tas[0][1] - 0.5), "au tas de bois"], [Vector2(r.info.tas[1][0], r.info.tas[1][1] - 0.4), "au tas de pierres"], [Vector2(r.info.plaque[0], r.info.plaque[1]), "a la plaque"]]:
		await check("on va a pied %s" % x[1], r.walk.connected(main.player.pos2(), r.to_world(x[0])) and r.walk.free_spot(r.to_world(x[0])).distance_to(r.to_world(x[0])) < 0.3)
	main.player.teleport(r.to_world(Vector2(r.info.monument[0], r.info.monument[1] + 3.3)), Vector2(0, -1))
	await pause(0.8)
	await shot("chantier_debut")
	await act()
	await check("la feuille du chantier", await wait(func(): return main.panel is MonumentPanel, 5.0))
	await pause(0.7)
	await shot("chantier_feuille")
	var had := int(Defis.mine().grand_chantier.pts)
	await press_node(main.panel.find_child("Dix0", true, false))
	await pause(0.3)
	await check("dix buches : dans le monument, et plus dans le sac", int(S.d.la[0]) == 10 and Jeu.total("bois") == 80 and int(Defis.mine().grand_chantier.pts) == had + 4)
	await check("le tampon du chantier", Passeport.has("grand_chantier"))
	await press_node(main.panel.find_child("Tout1", true, false))
	await pause(0.3)
	await check("tous les cailloux qu'il faut, pas un de plus (%s)" % [S.d.la], int(S.d.la[1]) == 20 and Jeu.total("caillou") == 70)
	await press_node(main.panel.find_child("Tout0", true, false))
	await pause(0.3)
	await check("l'etape est finie, et le reste du bois sert a la suivante (%d, %s)" % [int(S.d.etape), S.d.la], int(S.d.etape) == 1 and Jeu.total("bois") == 50 and int(S.left[0]) == 0)
	await check("pas plus de quarante par jour", S.can_give(0) == 0 and not S.give(10, 0) and Jeu.total("bois") == 50)
	await shot("chantier_etape")
	main.panel.close()
	await wait(playing, 5.0)
	await check("les fondations sont la", (r.parts["tour_1"] as Node3D).visible and not (r.parts["tour_0"] as Node3D).visible and not (r.parts["tour_2"] as Node3D).visible)
	# on finit en quelques jours
	var purse := int(Jeu.state.songes)
	for day in 12:
		if int(S.d.n) > 1:
			break
		Monument.mine()["donne"] = [0, 0]
		Jeu.state.bag = [["bois", 90], ["caillou", 90]]
		S._read_here()
		S.give(S.can_give(0), S.can_give(1))
		await pause(0.1)
		if int(S.d.etape) == 3:
			S.show_site()
			await pause(0.5)
			await shot("chantier_presque")
	await pause(0.6)
	await check("le monument est fini : mille piecettes, et le suivant commence", int(S.d.n) == 2 and S.d.quel == "fontaine" and int(Jeu.state.songes) >= purse + 1000)
	S.show_site()
	await check("une journee, on garde celui qui vient d'etre fini", (r.parts["tour_4"] as Node3D).visible and not (r.parts["echafaudage"] as Node3D).visible)
	await pause(1.0)
	await shot("chantier_fini")
	for q: String in ["fontaine", "arche"]:
		r.monument(q, 4, false)
		await pause(0.3)
		await shot("chantier_" + q)
	await check("les comptes sont ceux du serveur", Monument.needs(0, 1.5) == [36, 30] and Monument.add(Monument.begin(1, 1.0, 0.0), 24, 25) == [[24, 25], false])
	# --- avec le serveur d'essai
	if yard == "":
		log_line("chantier : pas de serveur d'essai (chantier=http://127.0.0.1:8801)")
		return
	Porte.web_off = false
	Settings.set_v("salon_internet", true)
	Caisse.server = yard
	S.absent = false
	S.d = {}
	S.ask(["voir"])
	await check("le serveur repond", await wait(func(): return not S.d.is_empty() and not S.busy, 15.0) and S.online())
	var n0 := int(S.d.la[0])
	Monument.mine()["donne"] = [0, 0]
	Jeu.state.bag = [["bois", 60], ["caillou", 60]]
	var had_bois := Jeu.total("bois")
	S.give(6, 4)
	await check("six buches et quatre cailloux partent", Monument.mine().envois.size() == 1 and Jeu.total("bois") == had_bois - 6)
	await check("la ville les a recus", await wait(func(): return Monument.mine().envois.is_empty() and not S.busy and S.given >= 10, 15.0) and int(S.d.la[0]) >= n0)
	await check("mon nom est sur la plaque", S.d.noms.any(func(x: Array) -> bool: return x[1] == Jeu.state.name))
	# la réponse se perd : le même envoi repart, et ne compte qu'une fois
	var g0 := S.given
	var j := "00112233445566%02x" % (randi() % 256)
	Monument.mine().envois[j] = [3, 0]
	S.ask(["donner", j])
	await wait(func(): return Monument.mine().envois.is_empty() and not S.busy, 15.0)
	Monument.mine().envois[j] = [3, 0]
	S.ask(["voir"])
	await wait(func(): return Monument.mine().envois.is_empty() and not S.busy, 15.0)
	await pause(0.5)
	await check("envoye deux fois, compte une seule (%d puis %d)" % [g0, S.given], S.given == g0 + 3)
	# plus d'internet au milieu : rien ne se perd
	Caisse.server = "http://127.0.0.1:9"
	var b0 := Jeu.total("bois")
	S.give(2, 0)
	await wait(func(): return not S.busy, 20.0)
	await check("sans reponse, l'envoi attend", Monument.mine().envois.size() == 1 and Jeu.total("bois") == b0 - 2 and S.trouble != "")
	Caisse.server = yard
	S.ask(["voir"])
	await check("et il part tout seul quand internet revient", await wait(func(): return Monument.mine().envois.is_empty() and not S.busy and S.trouble == "", 20.0))
	Caisse.server = ""
	Porte.web_off = true


func e_hauts_forme() -> void:
	## Les Hauts-de-Forme : l'ascenseur, l'appartement témoin, l'achat, la décoration, et l'on retrouve tout en revenant.
	if not await _house_in("hauts_forme"):
		return
	Jeu.state.erase("appart")
	Jeu.state.songes = 9000
	var r := main.room as LieuMaison
	var stand := r.to_world(Vector2(r.info.ascenseur[0], r.info.ascenseur[1]) + Vector2(0, 1.2))
	await check("l'ascenseur : on y va a pied", r.walk.connected(main.player.pos2(), stand) and not r.walk.blocked(stand, 0.2))
	main.player.teleport(stand, Vector2(0, -1))
	await pause(0.6)
	await shot("appart_ascenseur")
	await act()
	await check("ses boutons", await wait(func(): return main.panel is AscenseurPanel, 5.0))
	await pause(0.6)
	await shot("appart_boutons")
	await press_text("Visiter")
	await check("l'appartement temoin", await wait(func(): return main.inside and main.room.lieu == Appart.LIEU and playing(), 15.0) and not main.room.editable and main.room.poses.store.size() > 8)
	await check("le tampon des Hauts-de-Forme", Passeport.has("hauts_forme"))
	await pause(1.0)
	await shot("appart_temoin")
	await check("la, on ne decore pas", main.chantier.allowed() != "" and not main.hud._build.visible)
	main._go_out("hauts_forme")
	await check("on redescend devant l'ascenseur", await wait(func(): return main.inside and main.room.lieu == "hauts_forme" and playing(), 15.0) and main.player.pos2().distance_to(stand) < 1.2)
	# on l'achète, du bout du doigt
	main.flats.open_lift()
	await wait(func(): return main.panel is AscenseurPanel, 5.0)
	await pause(0.5)
	await press_text("Acheter")
	await wait(func(): return Appart.owned(), 3.0)
	await check("achete, et paye une seule fois (%d piecettes)" % int(Jeu.state.songes), Appart.owned() and int(Jeu.state.songes) in range(9000 - Appart.PRIX, 9000 - Appart.PRIX + 900))      # un succès peut tomber au même moment
	await pause(0.3)
	await shot("appart_achete")
	await press_text("On sonne")
	await check("la porte se regle", int(Appart.store().porte) == 1)
	await press_text("Monter")
	await check("chez moi", await wait(func(): return main.inside and main.room.lieu == Appart.LIEU and playing(), 15.0) and Appart.mine() and main.room.editable)
	await pause(1.2)
	await shot("appart_vide")
	await check("le concierge offre son paillasson", Jeu.in_stock("paillasson_dore") == 1)
	# on décore avec les vrais outils du chantier
	for id: String in ["canape_luxe", "tapis_luxe", "lampadaire_arc", "lit_luxe", "table_basse", "cadre_photo", "monstera"]:
		Jeu.state.reserve[id] = 3
	await check("le marteau est la", await wait(func(): return main.hud._build.visible, 3.0))
	await check("la decoration s'ouvre", main.chantier.open())
	await pause(0.8)
	for x: Array in [["tapis_luxe", 0.0, 0.4, 0.0], ["canape_luxe", 0.0, -1.5, 0.0], ["lampadaire_arc", 1.9, -1.5, 180.0], ["lit_luxe", -2.9, -0.8, 60.0], ["paillasson_dore", 0.0, 2.0, 0.0], ["monstera", 3.2, 0.2, 0.0]]:
		main.chantier.start(x[0])
		main.chantier.ghost.r = x[3]
		main.chantier._move_to(Vector2(x[1], x[2]), 0.0)
		await get_tree().process_frame
		await check("je pose : %s (%s)" % [x[0], main.chantier.ghost.get("why", "")], main.chantier.confirm())
	main.chantier.start("cadre_photo")
	main.chantier._move_to(Vector2(1.2, -3.6), 1.5)
	await get_tree().process_frame
	await check("et un cadre au mur", main.chantier.confirm())
	await pause(0.4)
	await shot("appart_decor")
	main.chantier.close()
	await wait(playing, 6.0)
	await check("sept meubles, numerotes a part de ceux de l'ile", Appart.count() == 7 and Appart.store().poses.keys().all(func(k: String) -> bool: return k.begins_with("a")))
	await pause(0.6)
	await shot("appart_meuble")
	main._go_out("hauts_forme")
	await wait(func(): return main.inside and main.room.lieu == "hauts_forme" and playing(), 15.0)
	main.flats.go_up("moi")
	await wait(func(): return main.inside and main.room.lieu == Appart.LIEU and playing(), 15.0)
	await check("en revenant, tout est a sa place", main.room.poses.store.size() == 7 and main.room.poses._e.size() >= 7)
	# la fiche qui voyage
	var b := Appart.pack(Appart.store())
	var u := Appart.unpack(b)
	await check("la fiche envoyee aux autres : %d octets, rien ne manque" % b.size(), b.size() == 3 + 7 * 15 and u.poses.size() == 7 and int(u.papier) == int(Appart.store().papier) and u.poses.values().map(func(o: Dictionary) -> String: return o.i).count("lit_luxe") == 1)
	await check("une fiche abimee est refusee", Appart.unpack(b.slice(0, 20)).is_empty() and Appart.unpack("x").is_empty() and Appart.unpack(PackedByteArray([1, 2, 200])).is_empty())
	# un objet à prêter : il revient à la réserve
	main.chantier.open()
	await pause(0.5)
	for k in 4:
		Appart.store().poses["ax%d" % k] = {"i": "monstera", "x": -1.0 + k, "z": 1.2, "r": 0.0, "v": 0, "h": 0.0}
	main.chantier.close()
	await wait(playing, 6.0)
	main.flats._settle_gifts()
	await check("dix meubles : un palmier de palace", Jeu.in_stock("palmier_palace") == 1)
	main._go_out("hauts_forme")
	await wait(func(): return main.inside and main.room.lieu == "hauts_forme" and playing(), 15.0)
	main._go_out("")
	await check("et l'on ressort en ville", await wait(func(): return not main.inside and playing(), 15.0) and not main.hud._build.visible)


func e_studio_photo() -> void:
	## Le studio de Zoom : on change le décor, on prend une pose, le compte à rebours, la photo dans l'album, puis le cadre au mur de sa maison.
	if not await _house_in("studio_photo"):
		return
	var before := Album.all().size()
	var g := await _house_play("studio_photo", "photo", 1) as StudioPhoto
	if g == null:
		return
	await wait(func(): return g.step_ == "pose", 6.0)
	await check("cinq devant la toile, et moi au milieu de la photo", g.keys().size() == 5 and g.ZONE.has_point(g.me_at()))
	await pause(1.0)
	await shot("studio_debut")
	for t: Array in [["decor", 3], ["pose", 2], ["humeur", 2], ["cadre", 1]]:
		await tap((g._tools.get_node(t[0]) as Control).get_global_rect().get_center())
		await pause(0.25)
		var b := g._row.get_child(t[1]) as Control
		g._scroll.ensure_control_visible(b)
		await pause(0.15)
		await tap(b.get_global_rect().get_center())
		await pause(0.3)
		if t[0] == "decor":
			await shot("studio_decor")
	await check("le decor, la pose et l'humeur changent au doigt", g.decor == 3 and int(g.poses[g.my_key()]) == 2 and int(g.moods[g.my_key()]) == 2)
	await shot("studio_pose")
	# on ne sort pas de la photo
	g.robot = func() -> Vector2: return Vector2(-1, 0.3)
	await pause(1.6)
	g.robot = Callable()
	await check("on reste devant la toile (%s)" % g.me_at(), g.ZONE.grow(0.25).has_point(g.me_at()))
	await tap(g._shoot.get_global_rect().get_center())
	await check("trois, deux, un", await wait(func(): return g.step_ == "compte", 2.0))
	await pause(1.2)
	await shot("studio_compte")
	await wait(func(): return g.step_ == "flash", 5.0)
	await wait(func(): return g.step_ == "pose", 5.0)
	var seen := DisplayServer.get_name() != "headless"
	await check("la photo est dans l'album", Album.all().size() == before + 1 or not seen)
	for k in 7:
		g._choose("decor", k)
		await pause(0.35)
		if k in [1, 4, 5, 6]:
			await shot("studio_%s" % g.DECORS[k][0])
	if not seen:
		# sans écran, il n'y a pas d'image à garder : on en range une autre pour la suite
		var im := Image.create(640, 288, false, Image.FORMAT_RGB8)
		im.fill(Color("#7ccfa0"))
		g.shots.append(Album.add(im))
	await pause(0.3)
	await tap(g._close.get_global_rect().get_center())
	await pause(0.5)
	await press_text("Arrêter")
	await check("la page de la fin", await wait(func(): return main.panel is ConcertPanel, 12.0))
	await pause(1.2)
	await shot("studio_fin")
	await check("le tampon du studio", Passeport.has("studio_photo"))
	await press_text("Terminer")
	await wait(playing, 8.0)
	# l'encadreur
	Jeu.state.songes = 5000
	Jeu.state.reserve.erase("cadre_photo")
	main.defis._talk("studio_photo")
	await talk_through(["Encadrer une photo"])
	await check("l'album s'ouvre pour choisir", await wait(func(): return main.panel is AlbumPanel, 6.0))
	await pause(0.6)
	var al := main.panel as AlbumPanel
	await tap((al._grid.get_child(0) as Control).get_global_rect().get_center())
	await pause(0.5)
	await shot("studio_encadrer")
	await press_text("Encadrer celle-ci")
	await pause(0.4)
	# la quête de la photo peut finir pile à ce moment-là : ce qu'elle rapporte ne fausse pas le compte
	var purse := int(Jeu.state.songes) - int(Jeu.state.stats.get("songes_gagnes", 0))
	await talk_through([Db.items.cadre_photo.nom])
	await check("le cadre est paye, et dans la reserve", await wait(func(): return Jeu.in_stock("cadre_photo") == 1, 5.0) and int(Jeu.state.songes) - int(Jeu.state.stats.get("songes_gagnes", 0)) == purse - int(Cadres.PRIX.cadre_photo))
	await wait(playing, 6.0)
	# chez soi : posé, il montre la photo choisie
	var id := "essai_cadre"
	if Jeu.monde.maison.pieces.is_empty():
		Jeu.monde.maison.pieces["salon"] = {"papier": 0, "sol": 0, "poses": {}}
	var room_: Dictionary = Jeu.monde.maison.pieces.values()[0]
	room_.poses[id] = {"i": "cadre_photo", "x": 0.0, "z": -2.8, "r": 0, "v": 1, "h": 1.5}
	await check("le cadre pose prend la photo choisie", Cadres.photo_of(id) == Album.all()[0])
	var q := Cadres.quad("cadre_photo", id)
	await check("et il la montre", String(q.get_meta("photo")) == Album.all()[0])
	q.queue_free()
	room_.poses.erase(id)
	Cadres.tidy()
	await check("repris dans le sac, il la garde pour la prochaine fois", Cadres.store().file == [Album.all()[0]])


func e_cafe_jeux() -> void:
	## Le Café des Jeux : quatre à la suite, les dames, le memory, chacun joué au doigt jusqu'au bout contre un habitant.
	if not await _house_in("cafe_jeux"):
		return
	var had := int(Defis.mine().cafe_jeux.pts)
	# --- quatre à la suite : je réfléchis comme l'habitant le plus fort, et je tape dans la grille
	var q := await _house_play("cafe_jeux", "quatre", 0) as QuatreSuite
	if q == null:
		return
	await wait(func(): return q.step_ == "manche", 6.0)
	await pause(1.0)
	await check("quatre : on est assis face a face", main.player.sitting and q.table.size() == 2 and q.pals.size() == 1)
	await shot("quatre_debut")
	var shots := 0
	var mine := 0
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(q) and q.running and Time.get_ticks_msec() - t0 < 240000:
		if q.my_turn():
			var keep := q.rank
			q.rank = 2
			q._jobs.clear()
			var m: Array = []
			while m.is_empty():
				m = q.ponder()
				await get_tree().process_frame
			q.rank = keep
			q._jobs.clear()
			var n := q.moves
			await tap(q.on_screen(q.middle(m[0])))
			mine += 1
			if not await wait(func(): return not is_instance_valid(q) or q.moves > n or q.step_ != "manche", 2.0):
				await check("quatre : mon jeton tombe dans la colonne %d" % m[0], false)
				break
			if mine == 4:
				await pause(0.12)
				await shot("quatre_tombe")
		elif q.step_ == "gagne" and shots == 0:
			shots = 1
			await pause(0.8)
			await shot("quatre_aligne")
		await pause(0.1)
	await check("quatre : la partie va jusqu'au bout (%s)" % [q.wins if is_instance_valid(q) else "-"], is_instance_valid(q) and q.wins.max() == 2 and mine > 6)
	await _house_end("cafe_jeux", had)
	# --- les dames
	had = int(Defis.mine().cafe_jeux.pts)
	var g := await _house_play("cafe_jeux", "dames", 0) as JeuDeDames
	if g == null:
		return
	await wait(func(): return g.step_ == "manche", 6.0)
	await wait(func(): return g.my_turn(), 15.0)
	await pause(0.6)
	await shot("dames_debut")
	# un pion qui ne peut pas bouger le dit
	await tap(g.on_screen(g.middle(58 if g.board[58] != 0 else 56)))
	await check("dames : un pion bloque ne se prend pas", g._sel < 0)
	shots = 0
	t0 = Time.get_ticks_msec()
	mine = 0
	while is_instance_valid(g) and g.running and Time.get_ticks_msec() - t0 < 420000:
		if g.moves > 70:
			g.still = maxi(g.still, JeuDeDames.COUPS_SANS)      # deux dames peuvent se courir après longtemps : ici, on s'arrête
		if g.my_turn():
			var keep := g.rank
			g.rank = 2
			g._jobs.clear()
			var m: Array = []
			while m.is_empty() and not g.moves_now().is_empty():
				m = g.ponder()
				await get_tree().process_frame
			g.rank = keep
			g._jobs.clear()
			if m.is_empty():
				await pause(0.3)
				continue
			var n := g.moves
			if g._sel != m[0]:
				await tap(g.on_screen(g.middle(m[0])))
			if shots == 0 and mine == 3:
				shots = 1
				await shot("dames_choix")
			await tap(g.on_screen(g.middle(m[1])))
			mine += 1
			if not await wait(func(): return not is_instance_valid(g) or g.moves > n, 2.0):
				await check("dames : mon pion va de %d a %d" % m, false)
				break
			if shots == 1 and g.taken[0] + g.taken[1] > 5:
				shots = 2
				await shot("dames_milieu")
		await pause(0.05)
	log_line("dames : pris %s, fin %s, %d coups" % [g.taken if is_instance_valid(g) else "-", g.ended_ if is_instance_valid(g) else "-", g.moves if is_instance_valid(g) else -1])
	await check("dames : la partie va jusqu'au bout", is_instance_valid(g) and g.ended_ > -2)
	await _house_end("cafe_jeux", had)
	# --- le memory
	had = int(Defis.mine().cafe_jeux.pts)
	var y := await _house_play("cafe_jeux", "memory", 0) as JeuMemory
	if y == null:
		return
	await wait(func(): return y.step_ == "manche", 6.0)
	await pause(0.6)
	await shot("memory_debut")
	shots = 0
	t0 = Time.get_ticks_msec()
	while is_instance_valid(y) and y.running and Time.get_ticks_msec() - t0 < 200000:
		if y.my_turn():
			var free_ := range(y.deck.size()).filter(func(k: int) -> bool: return y.owner_[k] < 0 and k not in y.open_)
			var k: int = free_.pick_random()
			if y.open_.size() == 1 and randf() < 0.7:
				k = free_.filter(func(o: int) -> bool: return y.deck[o] == y.deck[y.open_[0]])[0]
			var n := y.moves
			await tap(y.on_screen(y.middle(k)))
			if not await wait(func(): return not is_instance_valid(y) or y.moves > n, 2.0):
				await check("memory : la carte %d se retourne" % k, false)
				break
			if shots == 0 and y.open_.size() == 2:
				shots = 1
				await pause(0.4)
				await shot("memory_deux")
			elif shots == 1 and y.owner_.count(-1) <= 6:
				shots = 2
				await shot("memory_milieu")
		await pause(0.06)
	await check("memory : toutes les paires sont trouvees", is_instance_valid(y) and -1 not in y.owner_ and int(y.points.values().reduce(func(a: int, b: int) -> int: return a + b)) == y.deck.size() / 2)
	await _house_end("cafe_jeux", had)


func e_mystere() -> void:
	## La Chambre Close : on fouille, on lit les indices, et l'on résout les quatre mécanismes au doigt. Les erreurs comptent, le piège aussi.
	if not await _house_in("mystere"):
		return
	var had := int(Defis.mine().mystere.pts)
	var g := await _house_play("mystere", "mystere", 1) as ChambreClose
	if g == null:
		return
	await wait(func(): return g.step_ == "jeu", 6.0)
	await check("six indices dans huit cachettes, et un habitant qui cherche aussi", g.pieces.size() == 6 and g.stash.size() == 8 and g.pals.size() == 1)
	for k in 8:
		await check("cachette %d : on y va a pied" % k, g.place.walk.free_spot(g.place.to_world(g.spot(k))).distance_to(g.place.to_world(g.spot(k))) < 0.4 and g.place.walk.connected(main.player.pos2(), g.place.to_world(g.spot(k))))
	await pause(0.8)
	await shot("mystere_debut")
	# une cachette au vrai doigt
	var first: int = range(8).filter(func(k: int) -> bool: return g.stash[k] >= 0 and not g.found.has(k))[0]
	main.player.teleport(g.place.to_world(g.spot(first)), Vector2(0, -1))
	await pause(0.4)
	await shot("mystere_fouille")
	await tap(g.pad.center("main"))
	await check("un indice trouve en fouillant", await wait(func(): return g.found.get(first, "") == g.my_key(), 3.0) and g.knows(g.stash[first]))
	# puis tout le reste, lui et moi
	for turn in 30:
		var l := range(8).filter(func(k: int) -> bool: return not g.found.has(k))
		if l.is_empty():
			break
		if g._search <= 0.0:
			main.player.teleport(g.place.to_world(g.spot(l[0])), Vector2(0, -1))
			await pause(0.15)
			await tap(g.pad.center("main"))
		await pause(0.9)
	await wait(func(): return g.told.size() + g.untold().size() == g.pieces.size(), 12.0)
	await check("tous les indices sont connus (%d dits par l'habitant)" % g.told.size(), range(6).all(func(k: int) -> bool: return g.knows(k)))
	log_line("code %s, leviers %s, bougies %s, chemin %s" % [g.digits.map(func(x: String) -> int: return g.count[x]), g.levers, g.target, g.way])
	# le coffre : d'abord un mauvais code, puis le bon, touche après touche
	var ch: Array = g.place.info.coffre
	main.player.teleport(g.place.to_world(Vector2(ch[3], ch[4])), Vector2(0, -1))
	await pause(1.2)
	await shot("mystere_etageres")
	await tap(g.pad.center("main"))
	await pause(0.6)
	await shot("mystere_code")
	var ok := g._ui.find_child("Ouvrir", true, false) as Control
	await tap(ok.get_global_rect().get_center())
	await pause(0.3)
	await check("un mauvais code ne s'ouvre pas, et coute cinq secondes", not g.solved.has("coffre") and is_equal_approx(g.lost, 5.0) and not is_instance_valid(g._ui))
	await pause(0.4)
	await tap(g.pad.center("main"))
	await pause(0.5)
	for k in 3:
		for i in int(g.count[g.digits[k]]):
			await tap((g._ui.find_child("Plus%d" % k, true, false) as Control).get_global_rect().get_center())
	await tap((g._ui.find_child("Ouvrir", true, false) as Control).get_global_rect().get_center())
	await check("le bon code ouvre le coffre", await wait(func(): return g.solved.has("coffre"), 2.0))
	await pause(0.8)
	await shot("mystere_coffre")
	# les leviers : une erreur, puis le bon ordre
	var pull := func(k: int) -> void:
		main.player.teleport(g.place.to_world(Vector2(g.place.info.leviers[k][0], g.place.info.levier_la[1])), Vector2(0, -1))
		await pause(0.3)
		await tap(g.pad.center("main"))
		await pause(0.3)
	await pull.call(g.levers[2])
	await check("le mauvais levier les fait tous remonter", g.pulled.is_empty() and not g.solved.has("leviers"))
	await pause(0.7)
	for k: int in g.levers:
		await pull.call(k)
		if k == g.levers[1]:
			await shot("mystere_leviers")
	await check("dans l'ordre, ils restent en bas", await wait(func(): return g.solved.has("leviers"), 2.0))
	# les bougies
	for k in 5:
		if g.target[k]:
			main.player.teleport(g.place.to_world(Vector2(g.place.info.bougie_la[0], g.place.info.bougies[k][2])), Vector2(-1, 0))
			await pause(0.9 if k == g.target.find(true) else 0.3)
			await tap(g.pad.center("main"))
			await pause(0.3)
	await check("les bonnes bougies allument les vitraux", await wait(func(): return g.solved.has("bougies"), 2.0))
	await pause(0.6)
	await shot("mystere_bougies")
	# les dalles : le piège d'abord
	var trap := Vector2i(-1, -1)
	for x in 5:
		if Vector2i(x, 4) not in g.way:
			trap = Vector2i(x, 4)
	main.player.teleport(g.place.to_world(Vector2(g.cell_at(trap).x, 1.7)), Vector2(0, -1))
	await pause(0.3)
	g.robot = func() -> Vector2: return (g.cell_at(trap) - g.me_at()).limit_length(1.0) * 1.0 if g.cell_at(trap).distance_to(g.me_at()) > 0.1 else Vector2.ZERO
	await check("une mauvaise dalle nous renvoie en bas", await wait(func(): return g.lost > 11.0, 4.0))
	g.robot = func() -> Vector2: return Vector2.ZERO
	await pause(0.5)
	await check("devant le tapis", g.me_at().y > 1.4)
	await shot("mystere_dalles")
	var st := {"i": 0}
	g.robot = func() -> Vector2:
		if st.i >= g.way.size():
			return Vector2.ZERO
		var to := g.cell_at(g.way[st.i])
		if st.i == 0 and g.me_at().y > 1.2 and absf(to.x - g.me_at().x) > 0.12:
			return Vector2(signf(to.x - g.me_at().x), 0)
		if to.distance_to(g.me_at()) < 0.14:
			st.i += 1
		return (to - g.me_at()).normalized() * 0.7
	await wait(func(): return st.i >= g.way.size() / 2, 15.0)
	await shot("mystere_chemin")
	await check("le chemin d'etoiles mene en haut, et la porte s'ouvre", await wait(func(): return g.step_ == "porte" or g.step_ == "fini", 20.0))
	await pause(1.4)
	await shot("mystere_porte")
	g.robot = func() -> Vector2: return (Vector2(0, -5.6) - g.me_at()).limit_length(1.0)
	await _house_end("mystere", had)


func e_cuisine_folle() -> void:
	## La Cuisine en Folie : prendre, couper, cuire, servir ; les deux équipes servent, et l'on peut tout faire au doigt.
	if not await _house_in("cuisine_folle"):
		return
	var had := int(Defis.mine().cuisine_folle.pts)
	var g := await _house_play("cuisine_folle", "cuisine", 1) as CuisineEnFolie
	if g == null:
		return
	await check("deux contre deux, quatre marmites, cinq caisses chacun", g.sides.values().count(0) == 2 and g.sides.values().count(1) == 2 and g.pots.size() == 4 and g._stations(0).filter(func(s: Array) -> bool: return s[0] == "caisse").size() == 5)
	for s in 2:
		for q: Array in g._stations(s):
			await check("%s %d : on y va a pied" % [q[0], q[1]], g.place.walk.free_spot(g.place.to_world(q[2])).distance_to(g.place.to_world(q[2])) < 0.5 and g.place.walk.connected(main.player.pos2(), g.place.to_world(q[2])))
	await pause(1.0)
	await shot("cuisine_debut")
	# un plat entier au vrai doigt : la caisse, la planche, la marmite
	var need: Array = g.missing(g.pots[0]) if g.pots[0].eq == g.side else g.missing(g.pots[1])
	var k := -1
	for i in g.place.info.caisses.size():
		if g.place.info.caisses[i][3] == g.side and g.place.info.caisses[i][2] == need[0]:
			k = i
	main.player.teleport(g.place.to_world(Vector2(g.place.info.caisses[k][0], g.place.info.caisses[k][1])), Vector2(0, -1))
	await pause(0.3)
	await tap(g.pad.center("main"))
	await pause(0.3)
	await check("j'ai %s en main" % need[0], g.hands[g.my_key()] == need[0])
	await shot("cuisine_en_main")
	var b: Array = g._stations(g.side).filter(func(q: Array) -> bool: return q[0] == "planche")[0]
	main.player.teleport(g.place.to_world(b[2]), Vector2(0, -1))
	await pause(0.3)
	await tap(g.pad.center("main"))
	await pause(0.7)
	await shot("cuisine_coupe")
	await check("coupe en tranches", await wait(func(): return g.hands[g.my_key()] == need[0] + "*", 4.0))
	# puis un petit robot pour moi aussi
	var st := {"t": 0.0}
	var goal := func() -> Array:
		var me := g.my_key()
		var h: String = g.hands[me]
		var best := []
		var bd := 1e9
		var want := g._wants(g.side)
		for q: Array in g._stations(g.side):
			var a := g.can(me, q[0], q[1])
			if a == "" or a == "jette" and h != "charbon" and not g._useless(me) or a == "jette" and CuisineEnFolie.COULS.has(h):
				continue
			if a == "prend" and not g.place.info.caisses[q[1]][2] in want:
				continue
			var d: float = g.me_at().distance_to(q[2]) - (6.0 if a in ["sert", "livre"] else 0.0)
			if d < bd:
				bd = d
				best = [a, q[1], q[2]]
		return best
	g.robot = func(what: String) -> Variant:
		var b2: Array = goal.call()
		if b2.is_empty():
			return Vector2.ZERO if what == "manche" else false
		var near := g._near(g.my_key(), g.me_at())
		var there: bool = not near.is_empty() and near[0] == b2[0] and near[1] == b2[1]
		if what == "main":
			return there
		if there:
			return Vector2.ZERO
		var path := g.place.walk.find_path(main.player.pos2(), g.place.to_world(b2[2]))
		var n: Vector2 = path[0] if not path.is_empty() else g.place.to_world(b2[2])
		if n.distance_to(main.player.pos2()) < 0.25 and path.size() > 1:
			n = path[1]
		return (n - main.player.pos2()).normalized()
	var burnt := 0
	var shots := 0
	while is_instance_valid(g) and g.running and g.t < CuisineEnFolie.TEMPS + 20.0:
		await pause(0.25)
		if not is_instance_valid(g) or not g.running:
			break
		burnt += 1 if g.pots.any(func(p: Dictionary) -> bool: return p.etat == "brule") else 0
		if shots < 1 and g.pots.any(func(p: Dictionary) -> bool: return p.eq == g.side and p.etat == "pret") or shots == 1 and g.t > 70.0:
			shots += 1
			await shot("cuisine_%d" % shots)
	log_line("plats servis %s, par personne %s, brules vus %d fois" % [g.score if is_instance_valid(g) else "-", g.served if is_instance_valid(g) else "-", burnt])
	await check("les deux equipes ont servi (%s), et moi aussi" % [g.score if is_instance_valid(g) else "-"], is_instance_valid(g) and g.score[0] >= 3 and g.score[1] >= 3 and int(g.served[g.my_key()]) >= 1)
	await _house_end("cuisine_folle", had)


func e_patinoire() -> void:
	## La patinoire : on glisse librement, puis un match de palet.
	if not await _house_in("patinoire"):
		return
	var ice := main.room as LieuPatinoire
	main.player.teleport(ice.at_field(Vector2(0, 2.0)), Vector2(1, 0))
	await pause(0.3)
	var c := Vector2(170, 430)
	touch(c, true)
	for k in 10:
		move(c + Vector2(9.0 * k, 0), Vector2(9.0, 0))
		await pause(0.05)
	await pause(0.9)
	touch(c + Vector2(90, 0), false)
	await pause(0.12)
	var v0 := main.player.speed
	var p0 := main.player.pos2()
	await pause(0.5)
	await check("sur la glace, on ne s'arrete pas tout de suite (%.1f m/s, encore %.2f m)" % [v0, p0.distance_to(main.player.pos2())], p0.distance_to(main.player.pos2()) > 0.5)
	await shot("patinoire_libre")
	await wait(func(): return main.player.speed < 0.2, 6.0)
	await check("puis on s'arrete", main.player.speed < 0.3)
	var had := int(Defis.mine().patinoire.pts)
	main.defis.begin("palet", 0)
	await wait(func(): return main.defis.game != null and main.defis.game.running, 16.0)
	var g := main.defis.game as Palet
	if not await check("le match demarre", g != null):
		return
	await check("trois contre trois, et un palet plat", g.folk.size() == 6 and g.ball is Palet.Disque and g.ball.r < 0.5)
	await pause(0.7)
	await shot("palet_debut")
	g.robot = _foot_robot(g)
	var shots := 0
	var high := 0.0
	var out := 0.0
	while is_instance_valid(g) and g.running and g.t < 220.0:
		await pause(0.3)
		if not is_instance_valid(g) or not g.running:
			break
		high = maxf(high, g.ball.p.y)
		out = maxf(out, maxf(absf(g.ball.p.x) - LieuStade.FX, absf(g.ball.p.z) - LieuStade.FZ))
		if shots < 2 and int(g.t / 9.0) > shots:
			shots += 1
			await shot("palet_%d" % shots)
	await check("le palet ne quitte jamais la glace (%.2f m, %.2f m)" % [high, out], high < 0.05 and out < 0.95)
	await check("on a marque (%s)" % str(g.score if is_instance_valid(g) else "-"), is_instance_valid(g) and g.score[0] + g.score[1] > 0)
	await _house_end("patinoire", had)


func e_ballon_or() -> void:
	## Le ballon d'or : il arrive à la cinquantième victoire ; on le sort de son sac, on court dedans, on tire, on marque, on le ramasse. Il ne
	## se perd ni dans l'eau, ni au loin.
	await _at_home()
	main.news.hold = true
	Jeu.state.outils.erase("ballon_or")
	Defis.mine().stade.gagnes = 49
	await check("quarante-neuf victoires ne suffisent pas", not BallonOr.give())
	Defis.mine().stade.gagnes = 50
	main.golden.world_ready()
	await check("la cinquantieme donne le ballon", BallonOr.owned() and not BallonOr.give())
	main.golden.announce()
	main.news.hold = false
	await pause(1.2)
	await shot("ballon_or_annonce")
	main.news.hold = true
	# un grand pré plat
	var at := Vector2(50.0, 4.0)
	for k in 200:
		var q := Vector2(34.0 + (k % 20) * 1.2, -8.0 + (k / 20) * 2.0)
		if range(12).all(func(n: int) -> bool: return not main.walk.blocked(q + Vector2.from_angle(n * TAU / 12.0) * 4.0, 0.4) and not main.walk.blocked(q + Vector2.from_angle(n * TAU / 12.0) * 2.0, 0.4)):
			at = q
			break
	main.player.teleport(at, Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.snap()
	await pause(0.4)
	# depuis le sac
	await main._open_bag("outils")
	await pause(0.5)
	var p := main.panel as SacPanel
	await check("il est avec les outils", p != null and p.entries("outils").any(func(e: Dictionary) -> bool: return e.get("id", "") == "ballon_or"))
	p.choose("ballon_or")
	await pause(0.4)
	await shot("ballon_or_sac")
	await press_text("Faire apparaître")
	await check("il apparait", await wait(func(): return main.golden.mine != null and playing(), 4.0))
	var b: BallonOr.Balle = main.golden.mine
	await wait(func(): return absf(b.v.y) < 0.3 and b.base() - main.walk.height(b.p.x, b.p.z) < 0.03, 4.0)
	await check("il se pose dans l'herbe (%.2f m)" % (b.base() - main.walk.height(b.p.x, b.p.z)), absf(b.base() - main.walk.height(b.p.x, b.p.z)) < 0.06)
	await shot("ballon_or_pose")
	await check("le bouton dit « Tirer », et l'on peut le ramasser", await wait(func(): return main.current != null and main.current.kind == "ballon_or", 3.0))
	# courir dedans
	b.put(main.player.pos2() + Vector2(0, -1.1))
	var from := b.at2()
	main.hud.stick = Vector2(0, -1).rotated(main.cam.yaw)
	await pause(0.8)
	await check("on le pousse en courant (%.1f m)" % b.at2().distance_to(from), b.at2().distance_to(from) > 1.6)
	# tirer sans s'arrêter
	await wait(func(): return main.current != null and main.current.kind == "ballon_or", 2.0)
	main._on_action()
	await pause(0.12)
	await check("on tire en courant (ballon a %.1f m/s, joueur a %.1f m/s)" % [b.v.length(), main.player.speed], b.v.length() > 7.0 and main.player.speed > 2.5)
	await shot("ballon_or_tir")
	main.hud.stick = Vector2.ZERO
	await wait(func(): return b.v.length() < 0.2, 9.0)
	# un but
	b.put(at + Vector2(0, -1.0))
	main.player.teleport(at, Vector2(0, -1))
	var net := main.outside.add({"i": "but_ile", "x": at.x, "z": at.y - 3.7, "r": 0.0})
	await pause(0.5)
	var goals := int(Jeu.state.stats.get("buts_or", 0))
	main.player.stick = Vector2.ZERO
	main.golden.shoot(b, false)
	await check("BUT dans le filet de l'ile", await wait(func(): return int(Jeu.state.stats.get("buts_or", 0)) > goals, 4.0))
	await shot("ballon_or_but")
	await pause(0.8)
	await check("le filet l'arrete", b.at2().distance_to(at + Vector2(0, -3.7)) < 2.2)
	main.outside.take_away(net)
	# contre un mur : il rebondit, il ne traverse pas
	var home: Dictionary = main.batiments.nodes.maison
	var wall := main.batiments.threshold("maison")
	b.put(wall + Vector2(0, 1.2))
	b.v = Vector3(0, 0, -9.0)
	await pause(0.5)
	await check("il rebondit contre la maison", not main.batiments.covers(b.p.x, b.p.z, -0.3) and b.p.z > float(home.at.z))
	# à l'eau : il flotte, puis il revient
	var sea := Vector2.INF
	for k in 60:
		var q := Vector2(0, 30.0 + k * 0.5)
		if main.walk.depth(q.x, q.y) > 0.6 and main.walk.floor_at(q.x, q.y) < -100.0:
			sea = q
			break
	if await check("la mer n'est pas loin", sea != Vector2.INF):
		main.player.teleport(Vector2(main.walk.nearest_free(sea)), Vector2(0, 1))
		b.put(sea, 1.0)
		await check("il flotte", await wait(func(): return b.wet > 0.3, 3.0) and b.p.y > IslandData.SEA_LEVEL - 0.1)
		await shot("ballon_or_eau")
		await check("il revient a nos pieds", await wait(func(): return b.wet == 0.0 and b.at2().distance_to(main.player.pos2()) < 2.5, 6.0))
	# trop loin : il rentre dans la poche
	main.player.teleport(at, Vector2(0, -1))
	b.put(Vector2(main.walk.nearest_free(at + Vector2(-60.0, 0.0))))
	await check("trop loin, il rentre tout seul", await wait(func(): return main.golden.mine == null, 5.0))
	# le ramasser
	main.golden.take_out()
	await pause(0.9)
	b = main.golden.mine
	b.put(main.player.pos2() + main.player.dir * 0.7)
	await wait(func(): return main.current != null and main.current.kind == "ballon_or", 3.0)
	await shot("ballon_or_ramasser")
	main._on_second("poche")
	await check("dans la poche", await wait(func(): return main.golden.mine == null, 2.0) and BallonOr.owned())
	await pause(0.5)
	await check("plus de bouton", main.current == null or main.current.kind != "ballon_or")
	# en ville, il reste dans la poche
	await check("pas en ville, ni dedans", main.golden.why_not() == "")


func _colosse_robot(g: Colosse) -> Callable:
	return func() -> Vector2:
		var p := g.me_at()
		for w: Dictionary in g._waves:
			var gap := p.distance_to(w.p) - float(w.r)
			if gap > 0.2 and gap < 1.0:
				main.player.jump()
		for q: Dictionary in g._tires:
			if p.distance_to(q.p) < 1.5:
				main.player.jump()
		if g.act_ == "poing" and g.act_t < 1.15 and p.distance_to(g.spot) < 2.5:
			return (p - g.spot).normalized() if p.distance_to(g.spot) > 0.05 else Vector2(1, 0)
		if g.act_ == "charge" and g.act_t < 2.6:
			var d := (g.spot - g.at).normalized().orthogonal()
			if absf((p - g.at).dot(d)) < 2.1:
				return d * signf((p - g.at).dot(d) + 0.01)
		var b := g.nearest_ball(p)
		var to := (g.at - b.at2()).normalized()
		if p.distance_to(b.at2()) < 1.55:
			g.shoot()
			return Vector2.ZERO
		return (b.at2() - to * 1.1 - p).limit_length(1.0)


func e_colosse() -> void:
	## Le dimanche : le Colosse. Le combat va jusqu'au bout, et la première victoire donne un petit Colosse.
	await _to_town()
	main._go_in("stade")
	await wait(func(): return main.inside and main.room is LieuStade and playing(), 14.0)
	var m: Dictionary = Defis.mine().stade
	main.defis.begin("colosse", 0)
	await wait(func(): return main.defis.game != null and main.defis.game.running, 14.0)
	var g := main.defis.game as Colosse
	if not await check("le combat demarre", g != null):
		return
	await check("cinq contre lui", g.folk.size() == 5 and g.balls.size() == 3)
	await pause(0.8)
	await shot("colosse_debut")
	g._coups = ["poing", "pneus"]        # ses coups sont tirés au sort : on lui fait commencer par les deux que l'on vérifie
	g.robot = _colosse_robot(g)
	var seen := {}
	var tried := {}                      # même un coup vite interrompu compte
	while is_instance_valid(g) and g.running and g.t < 280.0:
		await pause(0.12)
		if not is_instance_valid(g) or not g.running:
			break
		tried[g.act_] = true
		if g.act_ != "" and not seen.has(g.act_) and g.act_t > (0.7 if g.act_ in ["poing", "pneus", "charge"] else 0.4):
			seen[g.act_] = true
			await shot("colosse_%s" % g.act_)
		elif not g._waves.is_empty() and not seen.has("onde") and float(g._waves[0].r) > 2.4:
			seen["onde"] = true
			await shot("colosse_onde")
	# battu très vite, il n'a parfois pas le temps du deuxième : celui-là attend encore son tour
	await check("il a tout essaye (%s)" % str(tried.keys()), tried.has("pneus") and (tried.has("poing") or is_instance_valid(g) and g._coups.has("poing")))
	await check("il s'ecroule (%d / %d)" % [g.pv if is_instance_valid(g) else -1, g.pv_max if is_instance_valid(g) else 0], is_instance_valid(g) and g.pv <= 0)
	await wait(func(): return main.panel is ConcertPanel, 10.0)
	await pause(1.4)
	await shot("colosse_fin")
	await check("premiere victoire : le petit Colosse", int(m.colosses) == 1 and Jeu.in_stock("statue_colosse") == 1)
	await press_text("Terminer")
	await wait(playing, 8.0)


func e_concours() -> void:
	## Le concours des compagnons : on s'inscrit chez Brume, trois épreuves, un podium, une cocarde.
	await wait(playing, 8.0)
	Jeu.state.eclats = Jeu.threshold(12)
	Compagnons.store().liste = []
	Compagnons.welcome_gift("chaton", 4, 1, 2, "Moka")
	Compagnons.choose(0)
	main.pets.refresh()
	await check("le concours est ouvert", Champions.open_())
	await check("on a un compagnon", not Compagnons.current().is_empty())
	await check("la proposition se fait chez Brume", main.contest.menu(Habitants.keeper(Compagnons.SHOP)).size() == 1)
	seed(7)
	main.contest.start(Champions.EPREUVES)
	var g := main.contest
	if not await check("la course demarre", await wait(func(): return g.playing == "course" and g.running, 20.0)):
		return
	await shot("concours_depart")
	var shots := 0
	while g.playing == "course" and g.running and g.t < 60.0:
		var me: Dictionary = g.gang[0]
		var h := Champions.hurdle_at(int(me.next) % Champions.HAIES) + floorf(float(int(me.next)) / Champions.HAIES)
		var gap := (h - float(me.s)) * g._length(1)
		if gap < 1.08 and gap > 0.5:
			g._hit("saut")
		if shots < 3 and g.t > 3.0 + shots * 4.0:
			shots += 1
			await shot("concours_course_%d" % shots)
		else:
			await get_tree().process_frame
	await check("huit haies passees sur douze (%d)" % g._clean, g._clean >= 8)
	await check("le classement s'affiche", await wait(func(): return main.panel is ClassementPanel, 10.0))
	await pause(0.9)
	await shot("concours_classement")
	main.panel.close()
	await check("la grace demarre", await wait(func(): return g.playing == "grace" and g.running, 14.0))
	shots = 0
	while g.playing == "grace" and g.running and g.t < 90.0:
		if g._show < 0.0 and g._rest <= 0.0 and g._at < g._seq.size() and g._act_t < 0.35:
			g._hit(g._seq[g._at])
			if shots == 1:
				shots = 2
				await pause(0.2)
				await shot("concours_grace_geste")
		elif g._show >= 0.0 and shots == 0 and g._show > 1.3:
			shots = 1
			await shot("concours_grace_regarde")
		await get_tree().process_frame
	await check("sans faute a la grace (%d sur %d)" % [g._good, g._tries], g._good == g._tries and g._good == 18)
	await wait(func(): return main.panel is ClassementPanel, 10.0)
	main.panel.close()
	await check("le lancer demarre", await wait(func(): return g.playing == "rapporte" and g.running, 14.0))
	shots = 0
	while g.playing == "rapporte" and g.running and g.t < 90.0:
		if g._fly.is_empty():
			var want := (g._goal_x() + 5.4) / 14.2
			if absf(g._power - want) < 0.03:
				g._hit("lance")
				if shots == 0:
					shots = 1
					await pause(0.5)
					await shot("concours_lancer")
		await get_tree().process_frame
	await check("la balle rapportee trois fois (%s)" % str(g._dist), g._dist.size() == 3 and g.score >= 75)
	var had := int(Jeu.state.songes)
	await check("la page de fin", await wait(func(): return main.panel is ConcertPanel, 26.0))
	await pause(1.2)
	await shot("concours_fin")
	await check("on a gagne (%s)" % str(g.totals), int(g.totals[0]) == int(g.totals.max()))
	await check("la cocarde d'or est rangee", Jeu.in_stock("cocarde_or") == 1 and int(Jeu.state.songes) > had)
	await press_text("Terminer")
	await wait(playing, 10.0)
	await check("on est au bord du pre, et l'on peut sortir", main.inside and main.room is LieuPre)
	await shot("concours_apres")
	await main._go_out("")
	await check("retour sur l'ile", await wait(func(): return not main.inside and playing(), 12.0))


func e_restaurant() -> void:
	## Mon restaurant : la carte, un plat du jour, un petit service avec les habitants de l'ile, la paie, la caisse.
	Jeu.state.eclats = Jeu.threshold(18)
	Jeu.state.songes = 3000
	for r: String in Db.recettes:
		if Db.recettes[r].get("lieu", "") == "cuisine" and int(Db.recettes[r].get("niv", 0)) <= 12 and r not in Jeu.state.recettes:
			Jeu.state.recettes.append(r)
	if not await _raise("restaurant"):
		return
	await pause(0.5)
	await shot("restaurant_dehors")
	main._go_in("restaurant")
	if not await check("on entre", await wait(func(): return main.inside and main.room.lieu == "restaurant" and playing(), 14.0)):
		return
	await pause(0.8)
	await shot("restaurant_dedans")
	var e := main.eatery
	await check("une carte de trois plats au moins (%s)" % str(Restaurant.card()), Restaurant.card().size() >= 3)
	await check("des habitants viendront (%d)" % Restaurant.guests().size(), Restaurant.guests().size() >= 6)
	e.open()
	await pause(0.7)
	await shot("restaurant_menu")
	main.panel.close()
	await wait(playing, 5.0)
	e._open_card()
	await pause(0.7)
	await shot("restaurant_carte")
	main.panel.close()
	await wait(playing, 5.0)
	var dish: String = Restaurant.card()[0]
	Jeu.add_item(dish, 2)
	e._open_day()
	await wait(func(): return main.panel is ChoixPanel, 4.0)
	await pause(0.5)
	await press_node(main.panel.find_children("*", "Tuile", true, false)[0])
	await check("le plat du jour est choisi", await wait(func(): return Restaurant.store().jour == dish, 4.0) and Jeu.total(dish) == 1)
	await wait(playing, 5.0)
	var had := int(Jeu.state.songes)
	e.serve(0)
	if not await check("le service commence", await wait(func(): return e.game != null and e.game.running, 16.0)):
		return
	var g := e.game
	var u := e.ui
	await check("la camera reste pres du personnage, comme d'habitude", not main.cam.pilot.is_valid() and main.cam.cam.global_position.distance_to(main.player.global_position) < main.cam.usual() + 2.5)
	await wait(func(): return g.clients.size() >= 1, 20.0)
	await shot("restaurant_service")
	var got := await _serve_robot(g, u, "restaurant")
	await check("en cuisine : couper (%d), verser (%d), melanger (%d), cuire (%d), rien de brule (%d)" % [got.couper, got.verser, got.melanger, got.cuire, g.burnt], got.couper >= 3 and got.melanger >= 3 and got.cuire >= 1 and g.burnt == 0)
	await check("des clients servis en s'approchant, sans bouton (%d sur %d, %d partis, %.0f s)" % [g.done, g.total(), g.gone, g.t], g.done >= g.total() - 1)
	await check("la page de fin", await wait(func(): return main.panel is ConcertPanel, 10.0))
	await pause(1.2)
	await shot("restaurant_fin")
	await press_text("Terminer")
	await wait(playing, 8.0)
	await check("des clients contents, des piecettes (+%d), une etoile (%d)" % [int(Jeu.state.songes) - had, Restaurant.stars()], int(Jeu.state.songes) > had and int(Restaurant.store().clients) >= 4)
	Restaurant.store()["caisse"] = Clock.tour - 5
	had = int(Jeu.state.songes)
	e._collect()
	await check("la caisse se vide une fois", int(Jeu.state.songes) > had and Restaurant.takings() == 0)
	await main._go_out("")
	await check("on ressort devant", await wait(func(): return not main.inside and playing(), 12.0))


func _dive_robot(g: SousMarin) -> Callable:
	## Il va se placer à la hauteur de la prochaine bête, éteint le phare pour les timides, et déclenche quand la photo est belle.
	return func() -> Vector2:
		var next := ""
		var gap := 1e9
		for e: String in g.there:
			var k: float = float(g.place_.beasts[e].d) - g.d
			if k > -2.0 and k < gap and int(g.shots.get(e, 0)) < 3:
				gap = k
				next = e
		if next == "":
			return Vector2.ZERO
		if LieuFosse.shy(next) == g.lamp and gap < 24.0:
			g._hit("phare")
		if g.target == next and g._wait <= 0.0 and (g.quality >= 0.6 or gap < 5.0):
			g._hit("photo")
		var p: Vector3 = g.place_.beasts[next].node.position
		var m := g.place_.on_way(g.d)
		var to := Vector2(p.x - m.x, p.y - m.y) - g.off
		return Vector2(clampf(to.x, -1.0, 1.0), clampf(-to.y, -1.0, 1.0)) * (0.7 if gap < 40.0 else 0.0)


func e_fosse() -> void:
	## La visite en sous-marin : les trois fosses, quinze bêtes, le carnet, un souvenir par fosse.
	await wait(playing, 8.0)
	Jeu.state.eclats = Jeu.threshold(14)
	Jeu.state.songes = 4000
	Jeu.state["fosse"] = {"vus": {}, "n": 0, "sans": [2, 2, 2], "dons": []}
	var g := main.dive
	await check("Neree propose la visite", g.menu("neree").size() == 1)
	var p := g._panel()
	main._open_panel(p)
	await pause(0.7)
	await shot("fosse_choix")
	await check("une seule fosse ouverte, le premier billet est offert", p.options[0][4] and not p.options[1][4] and not p.options[2][4])
	p.close()
	await wait(playing, 5.0)
	var who := await _settle_one()
	for r in 3:
		await check("fosse %d ouverte" % (r + 1), SousMarin.unlocked(r))
		Jeu.state.fosse.sans = [2, 2, 2]
		var had := int(Jeu.state.songes)
		g.start(r, who if r == 0 else "")
		if not await check("on plonge dans la fosse %d" % (r + 1), await wait(func(): return g.playing == "fosse" and g.running, 24.0)):
			return
		await check("cinq betes de sortie", g.there.size() == 5)
		g.robot = _dive_robot(g)
		var taken := {}
		var deep := 0
		# les arches : on passe dessous, et la roche ne se met jamais entre la caméra et nous
		var rocks: Array = g.place_.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and (n as MeshInstance3D).mesh == Modeles.mesh("abysses", "arche_roche")).map(func(n: MeshInstance3D) -> Array: return [n, n.mesh.generate_triangle_mesh()])
		var hid := 0
		var arches := {}
		while g.playing == "fosse" and g.running and g.t < 200.0:
			for q: Array in rocks:
				var inv: Transform3D = (q[0] as MeshInstance3D).global_transform.affine_inverse()
				var hit: Dictionary = (q[1] as TriangleMesh).intersect_segment(inv * main.cam.cam.global_position, inv * (g.sub.global_position + Vector3(0, 0.4, 0)))
				hid += 0 if hit.is_empty() else 1
			if g.place_.under_arch(g.d) > 0.98 and not arches.has(int(g.d / 40.0)):
				arches[int(g.d / 40.0)] = true
				await shot("fosse_arche_%d" % g.d)
			elif g.target != "" and not taken.has(g.target) and g.quality > 0.45:
				taken[g.target] = true
				await shot("fosse_%s" % g.target)
			elif int(g.d / 60.0) > deep:
				deep += 1
				await shot("fosse_%d_%d" % [r + 1, deep])
			else:
				await get_tree().process_frame
		log_line("fosse %d : %s, %d s, billet et gains %d" % [r + 1, str(g.shots), roundi(g.t), int(Jeu.state.songes) - had])
		await check("aucune arche ne nous a caches (%d arches, %d images)" % [rocks.size(), hid], hid == 0 and rocks.size() == g.place_._arches.size())
		await check("les cinq betes photographiees (%s)" % str(g.shots.keys()), g.shots.size() == 5)
		await check("la page de fin", await wait(func(): return main.panel is ConcertPanel, 10.0))
		await pause(1.1)
		await shot("fosse_%d_fin" % (r + 1))
		await press_text("Terminer")
		await check("on remonte sur l'ile, visible, a sa place", await wait(func(): return not main.inside and playing() and main.player.visible, 14.0))
		await check("le souvenir est range (%s)" % SousMarin.DONS[r], Jeu.in_stock(SousMarin.DONS[r]) == 1)
		await wait(playing, 5.0)
	await check("quinze betes au carnet", SousMarin.seen() == 15)
	main._open_panel(CarnetFossePanel.new())
	await pause(0.8)
	await shot("fosse_carnet")
	main.panel.close()
	await wait(playing, 5.0)


# --- les histoires entre habitants ----------------------------------------------------------------------------------------------------------

func _tale_talk(who: String, choice: String, was: int, id: String) -> bool:
	## Va trouver cette personne (à son comptoir, ou dehors) et choisit sa réponse, comme un joueur.
	var done_ := func() -> bool: return Feuilleton.done_steps(id) != was or Feuilleton.current() != id
	if Habitants.stays_in(who):
		if main.inside and (main.room.lieu.get_slice(":", 0) != ("mairie" if who == "aubin" else String(Db.habitants[who].lieu))):
			await leave_shop()
		if not main.inside:
			await keeper("mairie" if who == "aubin" else String(Db.habitants[who].lieu), 14.0)      # l'après-midi : le matin, c'est parfois jour de marché
	else:
		if main.inside:
			await leave_shop()
		var v: Villager = main.folk.all[who]
		# les autres s'écartent, là où il n'est pas : au même endroit, on parlerait à n'importe lequel des deux
		var away_ := Vector2(20, 14) if v.pos2().distance_to(Vector2(20, 14)) > 8.0 else Vector2(-14, 10)
		for w: String in main.folk.all:
			if w != who:
				main.folk.all[w].force_near(away_, Vector2(0, 1))
		main.player.teleport(v.pos2() + Vector2(1.1, 0.5), Vector2(-1, -0.4).normalized())
		await pause(0.6)
	await insist(choice, done_, who)
	return done_.call()


func _hush() -> void:
	## Laisse passer toutes les annonces : trois secondes de suite sans bannière.
	var calm := 0
	for n in 90:
		main.news._queue.clear()
		calm = 0 if main.news.busy() else calm + 1
		if calm >= 3:
			return
		await pause(1.0)


func _tale(id: String, skip := false) -> void:
	## Une histoire, du premier mot à la dernière scène.
	if id == "tulipes" and Marchands.market_day() and main.stalls.stalls.has("jardinerie"):
		# jour de marché : Brume est dehors, derrière son étal, et on lui parle là
		var i: Interactable = main.stalls.stalls.jardinerie.i
		await _stand_at(i)
		await check("a l'etal, on peut aussi parler", await wait(func(): return main.current == i and main.hud._more.any(func(b: Bouton) -> bool: return b.text == "Parler"), 5.0))
		await shot("conte_etal")
	var h := Feuilleton.story(id)
	await check("« %s » est dans les quetes" % h.titre, "conte:" + id in Quetes.todo() and Quetes.open_("conte:" + id))
	var purse := int(Jeu.state.songes)
	var love: Array = h.qui.map(func(w: String) -> int: return Jeu.friendship(w))
	for k in (h.etapes as Array).size():
		var s := Feuilleton.step(id)
		var q := Quetes.info("conte:" + id)
		var at := Quetes.place("conte:" + id, main)
		await check("etape %d, « %s » : on sait ou aller (%s)" % [k + 1, s.t, at], at != Vector2.INF and q.court == s.t and String(q.desc).length() > 10)
		if s.has("ou"):
			if main.inside:
				await leave_shop()
			await wait(func(): return not main.tales._acts.is_empty(), 6.0)
			var i: Interactable = main.tales._acts[0] if not main.tales._acts.is_empty() else null
			if not await check("le rendez-vous est pose", i != null):
				return
			main.player.teleport(main.walk.nearest_free(at), Vector2(0, 1))
			await pause(0.4)
			await check("on y va a pied", await _go_to(i))
			if s.k == "cherche":
				await shot("conte_%s_%d" % [id, k + 1])
				await act()
				await talk_through()
				await check("trouve", await wait(func(): return Feuilleton.done_steps(id) == k + 1, 5.0))
			else:
				await act()
				await check("la scene commence", await wait(func(): return main.tales.playing and main.voile.is_open() and is_instance_valid(main.tales.ui), 15.0))
				await check("%d personnes sont la" % main.tales._cast.size(), main.tales._cast.size() >= s.avec.size() + 2)
				var aside: Array = main.tales._put_by.duplicate()
				log_line("rangés le temps de la scène : %s" % str(aside.map(func(x: String) -> String: return main.outside.store[x].i)))
				if skip:
					await pause(3.0)
					await press_text("Passer")
				else:
					for n in 60:
						if not main.tales.playing:
							break
						if is_instance_valid(main.tales.ui):
							await shot("conte_%s_scene_%02d" % [id, n])
						await pause(3.4)
				await check("la scene se termine, et l'on rejoue", await wait(func(): return not main.tales.playing and playing(), 60.0))
				await check("ce qui genait la vue est revenu (%d)" % aside.size(), main.tales._put_by.is_empty() and aside.all(func(x: String) -> bool: return not main.outside._e.has(x) or not main.outside._e[x].hidden))
		else:
			if s.k == "apporte":
				for i: String in Jeu.state.reserve.keys() + Db.items.keys():
					if s.quoi.has(i) or s.quoi.keys().any(func(t: String) -> bool: return t.begins_with("@") and Db.items[i].type == t.trim_prefix("@")):
						Jeu.remove_item(i, Jeu.count(i))
						Jeu.state.reserve.erase(i)
				await check("sans rien, on le dit", main.tales.menu(s.qui).size() == 1 and main.tales.menu(s.qui)[0].t == "De quoi as-tu besoin ?")
				for t: String in s.quoi:
					var what: String = t if not t.begins_with("@") else Db.items.keys().filter(func(i: String) -> bool: return Db.items[i].type == t.trim_prefix("@"))[0]
					Jeu.add_item(what, int(s.quoi[t]), true)
				await check("avec tout, c'est pret", Besoins.ready_(Quetes.info("conte:" + id).besoins))
			await check("%s : « %s »" % [s.qui, s.choix], await _tale_talk(s.qui, s.choix, k, id))
	await wait(playing, 8.0)
	await check("l'histoire est finie", Feuilleton.over(id) if id != Feuilleton.BROUILLE else Jeu.state.get("brouille", {}).is_empty())
	await check("on est recompense (%d piecettes)" % (int(Jeu.state.songes) - purse), int(Jeu.state.songes) - purse >= int(h.gain.songes))
	await check("ils nous aiment plus", h.qui.all(func(w: String) -> bool: return Jeu.friendship(w) > int(love[h.qui.find(w)]) or Jeu.friendship(w) >= Jeu.hearts_max() * 20))
	await pause(0.5)
	await shot("conte_%s_fin" % id)


func e_histoires() -> void:
	## Honoré et Grisou, la surprise de Samare, les tulipes de Brume, le mariage de Quasar, puis une petite brouille entre voisins.
	await wait(playing, 6.0)
	if main.inside:
		await leave_shop()
	for w: String in Habitants.order():
		Jeu.state.habitants[w] = {"etat": "installe", "jour": 1}
		Jeu.set_flag("rencontre_" + w)
		Jeu.set_flag("emmenage_" + w)
	Jeu.state.quests["pierre"] = "finie"
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(15))
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(16))
	main.folk.place_all()
	await _hush()                        # tout ce que l'on vient d'ouvrir d'un coup s'annonce : ce n'est pas le sujet
	var ids: Array = Db.feuilletons.histoires.keys()
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("conte="):
			only = a.trim_prefix("conte=")
	for id: String in ids:
		if only != "" and id != only:
			Jeu.state.stats["conte_" + id] = (Db.feuilletons.histoires[id].etapes as Array).size()
			continue
		Jeu.state.calendrier.erase("conte")
		on_day(AVRIL + 7 + ids.find(id), 11.0)
		await pause(6.0)                 # un nouveau jour : ce qui commence s'annonce d'abord
		await _hush()
		if not await check("« %s » commence toute seule" % id, await wait(func(): return Feuilleton.current() == id, 15.0)):
			log_line("attente : « %s », en cours « %s », niveau %d, jour %s / %d, la : %s, scene %s" % [Feuilleton.waiting(), Feuilleton.current(), Jeu.level(), Jeu.state.calendrier.get("conte"), Clock.today(), Db.feuilletons.histoires[id].qui.map(func(w: String) -> String: return "%s %s %s" % [w, Habitants.state(w), Jeu.flag("rencontre_" + w)]), main.tales.playing])
			continue
		await pause(0.6)
		await shot("conte_%s_debut" % id)
		await wait(func(): return not main.news.busy(), 20.0)
		await _tale(id, id == "tulipes" and only == "")
		await _hush()
		Jeu.state.calendrier[Feuilleton.BROUILLE] = Clock.today()
		main.tales._look = 0.0
		await pause(2.5)
		await check("pas deux histoires le meme jour", Feuilleton.current() == "")
	if only == "":
		await check("Brume et Quasar en parlent", Db.dialogues.brume.conversations.any(func(c: Dictionary) -> bool: return c.id == "brume_noces0" and main.dlg.ok(c.si)))
	if only in ["", "brouille"]:
		var a := _settle_one()
		var b: String = Residents.ids().filter(func(w: String) -> bool: return Habitants.state(w) == "" and not Citadins.is_one(w))[0]
		var lb: String = Db.habitants[b].lieu
		var c := main.batiments.suggest(lb, Vector2(44, -6), 0.0)
		Jeu.monde.batiments[lb] = {"b": lb, "x": c.x, "z": c.y, "r": 0.0, "v": 0, "j": 0}
		main.batiments.put(lb)
		main.walk.build_grid()
		Jeu.state.habitants[b] = {"etat": "installe", "jour": 1}
		Jeu.set_flag("rencontre_" + b)
		Jeu.set_flag("emmenage_" + b)
		main.folk._spawn(b).place_for_hour()
		Jeu.state.calendrier.erase(Feuilleton.BROUILLE)
		on_day(AVRIL + 14, 11.0)
		await pause(6.0)
		await _hush()
		if await check("une petite brouille entre %s et %s" % [a, b], await wait(func(): return Feuilleton.current() == Feuilleton.BROUILLE, 15.0)):
			await wait(func(): return not main.news.busy(), 20.0)
			await _tale(Feuilleton.BROUILLE)
	if main.inside:
		await leave_shop()


# --- le marché des joueurs -------------------------------------------------------------------------------------------------------------

func _stall_tab(t: String) -> void:
	for b: Node in (main.panel as LivrePanel)._tab_row.get_children():
		if b.get_meta("tab", "") == t and not b.is_queued_for_deletion():
			await press_node(b as Control)
			break
	await pause(0.35)


func _market_says(q: Array, ok_: Callable) -> bool:
	main.bazaar.ask(q)
	return await wait(func(): return not main.bazaar.busy and main.bazaar._queue.is_empty() and ok_.call(), 20.0)


func e_marche_joueurs() -> void:
	## Le marché des joueurs, rue de l'ouest. Sans internet, les habitants vendent et achètent ; avec le serveur d'essai, Léa pose ses
	## tomates, Mika les lui achète, et chacun reçoit ce qui lui revient, une seule fois.
	Porte.web_off = true
	await _to_town(11.0)
	var B := main.bazaar
	var S := Marche
	var purse := int(Jeu.state.songes)
	# --- les règles
	await check("quatre-vingts denrees au moins, et pas un outil (%d)" % S.goods().size(), S.goods().size() >= 80 and not S.goods().has("hache") and S.goods().has("tomate"))
	await check("jamais moins que la boutique, jamais plus du double", S.goods().keys().all(func(id: String) -> bool:
		var l := S.prices(id)
		return l.size() == 5 and int(l[0]) == S.least(id) and int(l[4]) == S.most(id) and range(1, 5).all(func(k: int) -> bool: return int(l[k]) >= int(l[k - 1]))))
	await check("les trois premiers prix plaisent aux habitants, les deux autres non", S.wanted("tomate", S.prices("tomate")[2]) and not S.wanted("tomate", S.prices("tomate")[3]))
	await check("ce qui vient d'internet est remis au propre", S.clean_lots([[1, "tomate", 5, 999999], [2, "hache", 1, 10], "x", [3, "tomate"], [4, "pomme", -3, -8]]) == [[1, "tomate", 5, S.most("tomate"), 0], [4, "pomme", 1, S.least("pomme"), 0]])
	for p: Array in S.PLACES:
		var at: Vector2 = p[0] + Vector2(p[1] * 1.35, 0)
		await check("on peut venir devant l'etal (%.1f, %.1f)" % [at.x, at.y], not main.walk.blocked(at, 0.3) and main.walk.connected(main.player.pos2(), at))
		var back: Vector2 = p[0] + Vector2(-p[1] * 0.98, 0)
		await check("et se tenir derriere", not main.walk.blocked(back, 0.24))
	await check("la parade ne passe pas par la", S.PLACES.all(func(p: Array) -> bool: return Defile.line().get_closest_point(p[0]).distance_to(p[0]) > 2.6))
	# --- les étals des habitants
	var folk := B.townsfolk()
	await check("cinq habitants vendent aujourd'hui, a des prix permis", folk.size() == S.HABITANTS and folk.all(func(e: Dictionary) -> bool: return e.lots.size() >= 2 and e.lots.all(func(l: Array) -> bool: return int(l[3]) >= S.least(l[1]) and int(l[3]) <= S.most(l[1]))))
	await check("le premier se tient derriere son etal", not S.post(folk[0].habitant).is_empty() and S.post(folk[2].habitant).is_empty())
	await go_near(Vector2(-31.6, 9.8), 0.8, 90.0)
	main.cam.yaw = 0.0
	await pause(1.6)
	await shot("marche_entree")
	var k := 4
	await go_near(S.PLACES[k][0] + Vector2(S.PLACES[k][1] * 1.35, 0), 0.5, 40.0)
	await pause(0.5)
	await shot("marche_etal")
	await act()
	if not await check("son etal s'ouvre", await wait(func(): return main.panel is MarchePanel, 5.0)):
		return
	await pause(0.6)
	await shot("marche_acheter")
	var mp := main.panel as MarchePanel
	var first: Dictionary = B.at_stall(k)
	await check("ses marchandises viennent d'abord", mp.sel.begins_with(first.id + "/"))
	var l0: Array = first.lots[0]
	Jeu.state.songes = 5000
	mp.refresh()
	await pause(0.3)
	var had := Jeu.total(l0[1])
	await press_node(mp._btns.get_child(0) as Control)
	await pause(0.3)
	await check("une piece achetee, au prix ecrit", Jeu.total(l0[1]) == had + 1 and int(Jeu.state.songes) == 5000 - int(l0[3]))
	await check("il en reste une de moins", (int(l0[2]) == 1 and B.at_stall(k).lots[0][0] != l0[0]) or int(B.at_stall(k).lots[0][2]) == int(l0[2]) - 1)
	Jeu.state.songes = 0
	await check("sans piecettes, on dit ce qu'il manque", "manque" in B.buy(B.at_stall(k), B.at_stall(k).lots[0], 1) and int(Jeu.state.songes) == 0)
	# --- mon étal
	Jeu.add_item("tomate", 12, true)
	var toms := Jeu.total("tomate")
	await _stall_tab("etal")
	await shot("marche_mon_etal_vide")
	await check("six places libres", mp._grid.get_child_count() == S.LOTS)
	await press_node(mp._btns.get_child(0) as Control)
	await check("on passe a la vente", mp.tab == "vendre")
	for c: Case in mp._grid.get_children():
		if c.get_meta("id", "") == "tomate":
			mp._sc.ensure_control_visible(c)
			await pause(0.2)
			await press_node(c)
	await pause(0.3)
	await shot("marche_vendre")
	await check("cinq tomates, au bon prix", mp.sel == "tomate" and mp._n == 5 and mp._prix == 2)
	await press_node(mp._text.find_child("Combien", true, false).get_node("Plus") as Control)
	await pause(0.2)
	await press_node(mp._text.find_child("Prix", true, false).get_node("Plus") as Control)
	await pause(0.2)
	await check("six tomates, un peu plus cher", mp._n == 6 and mp._prix == 3)
	await shot("marche_trop_cher")
	await press_node(mp._text.find_child("Prix", true, false).get_node("Moins") as Control)
	await pause(0.2)
	await press_node(mp._btns.get_child(0) as Control)
	await pause(0.4)
	await check("elles quittent le sac et sont sur mon etal", Jeu.total("tomate") == toms - 6 and B.my_lots().size() == 1 and B.my_lots()[0][1] == "tomate" and int(B.my_lots()[0][2]) == 6 and mp.tab == "etal")
	await shot("marche_mon_etal")
	await press_node(mp._btns.get_child(0) as Control)
	await pause(0.3)
	await check("je les reprends", Jeu.total("tomate") == toms and B.my_lots().is_empty())
	await check("une fortune pour une tomate : non", B.sell("tomate", 2, 99999) and int(B.my_lots()[0][3]) == S.most("tomate"))
	await check("ni vingt et une a la fois, ni ce que l'on n'a pas", not B.sell("tomate", 21, 30) and not B.sell("courge", 99, 90))
	B.sell("tomate", 4, S.prices("tomate")[1])
	await shut()
	await go_near(S.PLACES[0][0] + Vector2(S.PLACES[0][1] * 1.35, 0), 0.5, 40.0)
	await pause(0.5)
	await shot("marche_le_mien")
	# une demi-journée plus tard
	for l: Array in S.mine().ici:
		l[4] = int(l[4]) - 13 * 3600
	var gold := int(Jeu.state.songes)
	B._locals()
	await check("une demi-journee plus tard, les habitants ont achete le lot raisonnable", int(Jeu.state.songes) == gold + 4 * int(S.prices("tomate")[1]) and B.my_lots().size() == 1)
	await pause(1.2)
	await shot("marche_vendu")
	for l: Array in S.mine().ici:
		l[4] = int(l[4]) - 5 * 86400
	B._locals()
	await check("cinq jours plus tard, l'autre revient", B.my_lots().is_empty() and Jeu.total("tomate") == toms - 4)
	Jeu.state.songes = maxi(purse, int(Jeu.state.songes))
	if fair == "":
		return
	# --- avec le serveur : Léa pose six tomates
	Porte.web_off = false
	Settings.set_v("salon_internet", true)
	Caisse.server = fair
	Settings.set_v("cle_marche", "")
	S.mine()["envois"] = {}
	Jeu.state.name = "Léa"
	var n0 := Jeu.total("tomate")
	await check("Lea pose six tomates (%s)" % B.trouble, B.sell("tomate", 6, 40) and await wait(func(): return not B.busy and B._queue.is_empty() and B.mine_.size() == 1, 20.0))
	await check("elles ont quitte son sac, rien en chemin", Jeu.total("tomate") == n0 - 6 and S.mine().envois.is_empty())
	var lea: String = Settings.get_v("cle_marche")
	# la réponse s'est perdue : le jeton dit que l'envoi était bien arrivé
	S.mine().envois["0123456789abcdef"] = ["tomate", 2, 40]
	await _market_says(["voir"], func(): return true)
	await check("un envoi jamais arrive revient dans le sac", S.mine().envois.is_empty() and Jeu.total("tomate") == n0 - 4)
	# Mika
	Settings.set_v("cle_marche", "")
	Jeu.state.name = "Mika"
	Jeu.state.songes = 1000
	B.mine_ = []
	S.mine()["recus"] = []
	await check("Mika voit l'etal de Lea", await _market_says(["voir"], func(): return B.stalls.size() == 1 and B.stalls[0].nom == "Léa"))
	await go_near(S.PLACES[1][0] + Vector2(S.PLACES[1][1] * 1.35, 0), 0.5, 40.0)
	await pause(0.8)
	await shot("marche_etal_de_lea")
	await act()
	await wait(func(): return main.panel is MarchePanel and not B.busy, 8.0)
	mp = main.panel as MarchePanel
	await pause(0.5)
	await shot("marche_chez_lea")
	n0 = Jeu.total("tomate")
	var spent := [0]
	var ear := func(_all: int, d: int) -> void: spent[0] -= mini(0, d)      # une étape de quête peut offrir des piécettes au même moment
	Jeu.songes_changed.connect(ear)
	await press_node(mp._btns.get_child(1) as Control)
	await check("il lui achete les six (%s)" % B.trouble, await wait(func(): return not B.busy and B._queue.is_empty() and Jeu.total("tomate") == n0 + 6, 20.0))
	await check("pour deux cent quarante piecettes, et l'etal est vide (%d)" % spent[0], spent[0] == 240 and B.stalls.is_empty())
	await _market_says(["voir"], func(): return true)
	await check("le colis ne compte qu'une fois", Jeu.total("tomate") == n0 + 6 and spent[0] == 240)
	Jeu.songes_changed.disconnect(ear)
	await shut()
	# Léa revient
	Settings.set_v("cle_marche", lea)
	Jeu.state.name = "Léa"
	gold = int(Jeu.state.songes)
	var won := int(S.mine().gagne)
	await _market_says(["voir"], func(): return true)
	await check("Lea recoit ses piecettes (%d, et %d en tout ; %s)" % [int(Jeu.state.songes) - gold, int(S.mine().gagne) - won, B.trouble], int(S.mine().gagne) == won + 240 and int(Jeu.state.songes) >= gold + 240)
	await pause(1.0)
	await shot("marche_lea_a_vendu")
	await _market_says(["voir"], func(): return true)
	await check("une seule fois", int(S.mine().gagne) == won + 240 and B.mine_.is_empty())
	Caisse.server = ""
	Porte.web_off = true


# --- outil : ce que l'on voit par l'envers (hors des groupes d'essai ; voir tests/envers.gd) -----------------------------------------

func e_fonds() -> void:
	## Ce que l'on voit autour de chaque pièce : de face, puis en tournant la caméra à gauche et à droite. « salles=boutique+port » en choisit.
	await wait(playing, 8.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(30))
	for w: String in Db.habitants:
		Jeu.set_flag("rencontre_" + w)
	main.news.hold = true
	var l: Array = Db.interieurs.keys() + ["maison"]
	var night := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("salles="):
			l = Array(a.trim_prefix("salles=").split("+"))
		night = night or a == "nuit=1"
	var sides := "0gd"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("cotes="):
			sides = a.trim_prefix("cotes=")
	Clock.hour = 22.0 if night else 11.0
	for where: String in l:
		if main.inside:
			main._leave_room_now()
			await pause(0.2)
		await wait(playing, 6.0)
		main._go_in(where)
		if not await check("%s : on entre" % where, await wait(func(): return main.inside and playing(), 10.0)):
			continue
		await check("%s : son decor est la" % where, where.get_slice(":", 0) in LieuSpecial.NOMS or main.room.get_node_or_null("Alentours") != null)
		main.news.clear()
		await pause(0.8)
		for turn: Array in [["0", 0.0], ["g", -0.75], ["d", 0.75]]:
			if not String(turn[0]) in sides:
				continue
			main.cam.yaw = turn[1]
			main.cam.snap()
			await pause(0.25)
			await shot("fond_%s_%s%s" % [where.replace(":", "-"), turn[0], "_nuit" if night else ""])
	if main.inside:
		main._leave_room_now()
	await wait(playing, 6.0)


func e_envers() -> void:
	## Fait le tour de chaque monde et de chaque salle, et photographie l'envers de tout. « mondes=ile+ville+palmes » en choisit quelques-uns.
	await wait(playing, 8.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(30))
	for w: String in Db.habitants:
		Jeu.set_flag("rencontre_" + w)
	main.news.hold = true
	var eye := preload("res://tests/envers.gd").new(main, out)
	var l := ["ile", "salles", "palmes", "feuilles", "givre", "volcan", "froid", Nuages.ID, "ville"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mondes="):
			l = Array(a.trim_prefix("mondes=").split("+"))
	for m: String in l:
		log_line("envers : " + m)
		match m:
			"ile":
				pass
			"salles":
				await _envers_rooms(eye)
				continue
			"ville":
				if Jeu.away():
					await main.travel.go("")
				await _to_town(14.0)
			_:
				await main.travel.go(m)
				await wait(func(): return main.data.id() == m and playing(), 200.0)
		await pause(1.5)
		await _envers_round(eye, m)
	eye.finish()


func _land_faults(area: Rect2) -> Array:
	## Ce qu'un joueur appellerait un bug, dans cette partie de l'île : pic ou trou d'un seul point, eau qui tient en l'air, sol étiré sans
	## roche, objet ou maison qui flotte ou s'enfonce, tuile trouée. Rend une liste de phrases.
	var D := main.world.data
	var te := main.terrain
	var out := []
	var lo := te.node_at(area.position).clamp(Vector2i(4, 4), Vector2i(D.n - 5, D.n - 5))
	var hi := te.node_at(area.end).clamp(Vector2i(4, 4), Vector2i(D.n - 5, D.n - 5))
	var near := [1, -1, D.n, -D.n]
	for j in range(lo.y, hi.y + 1):
		for i in range(lo.x, hi.x + 1):
			var k := j * D.n + i
			var mine: bool = absf(D.heights[k] - te._base[k]) > 0.004 or absf(D.water[k] - te._water0[k]) > 0.004
			if not mine:
				continue
			var h := D.heights[k]
			var at := te.pos_of(Vector2i(i, j))
			if not is_finite(h) or h < -5.0 or h > 13.0:
				out.append("hauteur folle %.1f en %s" % [h, at])
				continue
			var above := 0
			var below := 0
			var rim := false                 # au bord d'un lac : ce que l'on voit à côté, c'est l'eau, pas son fond
			for o: int in near:
				above += 1 if h - maxf(D.heights[k + o], D.water[k + o]) > 0.45 else 0
				rim = rim or D.water[k + o] > IslandData.SEC and absf(h - D.water[k + o]) < 0.30
				below += 1 if D.heights[k + o] - h > 0.45 else 0
			if (above == 4 or above == 3 and rim) and not te._busy_spot(at) and not te._planted(k, false, h - 1.0):      # un objet, ou le coin d'une maison, garde son bout de terre
				out.append("pic en %s (%.2f)" % [at, h])
			if below == 4 and D.water[k] <= IslandData.SEC and not te._planted(k, false, h + 1.0):      # sous une maison ou un pont, le sol garde sa hauteur
				out.append("trou en %s (%.2f)" % [at, h])
			if D.water[k] > IslandData.SEC and D.water[k] > h + 0.02:
				for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := k + o.y * D.n + o.x
					if D.water[q] > IslandData.SEC or D.heights[q] >= D.water[k] - 0.10:
						continue
					# au bord du vide, une cascade (memes conditions qu'EauDouce.find_falls) ; sinon, l'eau s'arrete en l'air
					if D.heights[q] > D.water[k] - 0.12 or not EauDouce.drops(D, i, j, o, D.water[k]):
						out.append("l'eau tient en l'air en %s (eau %.2f, sol voisin %.2f)" % [at, D.water[k], D.heights[q]])
						break
			if D.slope(at.x, at.y) > 1.9 and D.zones[k] not in [IslandData.Zone.ROCHE, IslandData.Zone.EAU, IslandData.Zone.BERGE] and D.water[k] <= IslandData.SEC:
				out.append("pente sans roche en %s (%.1f)" % [at, D.slope(at.x, at.y)])
	for l: Array in [["arbres", main.nature.trees], ["buissons", main.nature.bushes]]:
		for id: String in l[1]:
			var n: Node3D = l[1][id]
			if area.has_point(Vector2(n.position.x, n.position.z)) and absf(n.position.y - D.height(n.position.x, n.position.z)) > 0.12:
				out.append("%s %s ne touche pas le sol (%.2f)" % [l[0], id, n.position.y - D.height(n.position.x, n.position.z)])
	for id: String in Jeu.monde.batiments:
		var o: Dictionary = Jeu.monde.batiments[id]
		var c := Vector2(o.x, o.z)
		if Batiments.on_water(o.b) or o.b in Village.A_L_EAU or o.b == "grotte" or not area.grow(4.0).has_point(c) or not main.batiments.nodes.has(id):
			continue                         # la grotte est adossee a sa falaise
		var y: float = main.batiments.nodes[id].node.position.y
		var hf := Batiments.half_of(o.b) * 0.8
		for q: Vector2 in [Vector2.ZERO, Vector2(hf.x, 0), Vector2(-hf.x, 0), Vector2(0, hf.y), Vector2(0, -hf.y)]:
			var w := Batiments.local2(c, deg_to_rad(o.r), q.x, q.y)
			if absf(D.height(w.x, w.y) - y) > 0.76 or D.level(w.x, w.y) > IslandData.SEC:      # un bâtiment accepte 75 cm de pente (Batiments.check)
				out.append("%s : le sol a bouge dessous (%.2f en %s)" % [o.b, D.height(w.x, w.y) - y, w])
				break
	return out


func _land_map(at: Vector2, h0: PackedFloat32Array, w0: PackedFloat32Array) -> void:
	## Le terrain autour d'un defaut, avant et apres le geste : hauteurs en decimetres, l'eau entre parentheses.
	var D := main.world.data
	var c := main.terrain.node_at(at)
	for j in range(c.y - 5, c.y + 6):
		var a := ""
		var b := ""
		for i in range(c.x - 6, c.x + 7):
			var k := j * D.n + i
			a += ("(%3d)" if w0[k] > IslandData.SEC else " %3d ") % roundi((w0[k] if w0[k] > IslandData.SEC else h0[k]) * 10.0)
			b += ("(%3d)" if D.water[k] > IslandData.SEC else " %3d ") % roundi((D.water[k] if D.water[k] > IslandData.SEC else D.heights[k]) * 10.0)
		log_line("  %s   |   %s" % [a, b])


func _tile_holes() -> Array:
	## Vue du ciel, chaque tuile de sol retouchée couvre tout son carré : on la quadrille, et chaque case doit avoir de la terre.
	var out := []
	var grid := 32
	var spot := Vector2(0.31, 0.57)          # jamais pile sur la diagonale d'un carreau
	for t: Vector2i in main.terrain._tiles:
		var mi: MeshInstance3D = main.terrain._tiles[t]
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			out.append("tuile %s vide" % t)
			continue
		var o := Vector2(t) * Terrain.TILE - Vector2.ONE * main.world.data.size * 0.5
		var cell := float(Terrain.TILE) / grid
		var full := PackedByteArray()
		full.resize(grid * grid)
		var f: PackedVector3Array = mi.mesh.get_faces()
		for k in range(0, f.size(), 3):
			var a := Vector2(f[k].x, f[k].z)
			var b := Vector2(f[k + 1].x, f[k + 1].z)
			var c := Vector2(f[k + 2].x, f[k + 2].z)
			if absf((b - a).cross(c - a)) < 0.0001:
				continue
			var lo := ((a.min(b).min(c) - o) / cell - spot).ceil()
			var hi := ((a.max(b).max(c) - o) / cell - spot).floor()
			for y in range(maxi(int(lo.y), 0), mini(int(hi.y), grid - 1) + 1):
				for x in range(maxi(int(lo.x), 0), mini(int(hi.x), grid - 1) + 1):
					if full[y * grid + x] == 0 and Geometry2D.point_is_inside_triangle(o + (Vector2(x, y) + spot) * cell, a, b, c):
						full[y * grid + x] = 1
		for y in grid:                       # tout au bord de la carte, en pleine mer, il n'y a pas de fond
			for x in grid:
				var q := o + (Vector2(x, y) + spot) * cell
				if maxf(absf(q.x), absf(q.y)) > main.world.data.size * 0.5 - 2.5:
					full[y * grid + x] = 1
		var holes := full.count(0)
		if holes > 0:
			out.append("tuile %s : %d trous sur %d" % [t, holes, grid * grid])
	return out


func e_poids() -> void:
	## Ce que le téléphone doit dessiner, partout sur l'île et en ville : appels et triangles, à la caméra de promenade, dans quatre directions.
	## « niveau=0 » : la qualité graphique. Rend les pires vues, pour savoir quoi alléger. Il faut une image : pas de sens sans écran.
	await wait(playing, 10.0)
	Saison.force_meteo = "soleil"
	var level := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("niveau="):
			level = int(a.trim_prefix("niveau="))
	Settings.set_v("quality", level)
	await pause(1.0)
	Clock.hour = 11.0
	var seen := []
	var look := func(p: Vector2, k: int) -> Vector2i:
		main.player.teleport(Vector2(main.walk.nearest_free(p)), Vector2(sin(k * PI * 0.5), cos(k * PI * 0.5)))
		main.cam.yaw = k * PI * 0.5
		main.cam.pitch = 0.40
		main.cam.dist = CameraRig.WALK
		main.cam.snap()
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var measure := func(name_: String, p: Vector2) -> void:
		for k in 4:
			var m: Vector2i = await look.call(p, k)
			seen.append([m.x, m.y, "%s %s vers %d" % [name_, p, k * 90], p, k])
	var detail := func(p: Vector2, k: int) -> void:
		## De quoi cette vue est faite : on cache chaque famille à son tour, puis chaque enfant des plus lourdes.
		var base: Vector2i = await look.call(p, k)
		log_line("  DETAIL %s vers %d : %d k, %d appels" % [p, k * 90, base.x / 1000, base.y])
		var l := []
		var todo := main.world.get_children() + main.get_children()
		for i in todo.size():
			if not is_instance_valid(todo[i]):
				continue
			var n: Node = todo[i]
			if n == main.world or not n is Node3D or not n.visible or n is Camera3D or n == main.cam:
				continue
			n.visible = false
			var m: Vector2i = await look.call(p, k)
			n.visible = true
			if base.x - m.x > 9000 or base.y - m.y > 9:
				l.append([base.x - m.x, base.y - m.y, String(n.name) if n.get_script() == null else "%s (%s)" % [n.name, String(n.get_script().resource_path).get_file()], n])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for q: Array in l:
			log_line("      %4d k %3d appels : %s" % [q[0] / 1000, q[1], q[2]])
			if q[0] > 60000:
				var sub := []
				var all: Array = q[3].get_children()
				for i in all.size():
					if not is_instance_valid(all[i]):
						continue
					var c: Node = all[i]
					if not c is Node3D or not c.visible:
						continue
					c.visible = false
					var m: Vector2i = await look.call(p, k)
					c.visible = true
					if base.x - m.x > 5000:
						sub.append([base.x - m.x, base.y - m.y, c.name])
				sub.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
				for s: Array in sub.slice(0, 9):
					log_line("             %4d k %3d appels : %s" % [s[0] / 1000, s[1], s[2]])
	var tell := func(what: String) -> void:
		var sum := Vector2.ZERO
		for s: Array in seen:
			sum += Vector2(s[0], s[1]) / seen.size()
		seen.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		log_line("POIDS %s, qualite %d : %d vues, en moyenne %d k triangles et %d appels ; au plus %d k" % [what, level, seen.size(), sum.x / 1000.0, sum.y, seen[0][0] / 1000])
		for s: Array in seen.slice(0, 6):
			log_line("   %4d k triangles, %3d appels : %s" % [s[0] / 1000, s[1], s[2]])
		if "detail=1" in OS.get_cmdline_user_args():
			for s: Array in seen.slice(0, 2):
				await detail.call(s[3], s[4])
		seen.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
		log_line("   le plus d'appels : %d (%s)" % [seen[0][1], seen[0][2]])
		seen.clear()
	for z in range(-84, 40, 14):
		for x in range(-84, 90, 21):
			if main.world.data.height(x, z) > 0.4 and main.walk.nearest_free(Vector2(x, z)).x < 9000:
				await measure.call("ile", Vector2(x, z))
	await tell.call("de l'ile")
	await _to_town(11.0)
	for z in range(-40, 44, 14):
		for x in range(-48, 50, 16):
			if main.world.data.height(x, z) > 0.4 and main.walk.nearest_free(Vector2(x, z)).x < 9000:
				await measure.call("ville", Vector2(x, z))
	await tell.call("de la ville")
	Saison.force_meteo = ""


func e_modeler_vitesse() -> void:
	## Combien de temps l'image se fige à chaque geste, sur l'île terminée : tenir une forme au-dessus d'une place prise, la poser, tracer, annuler,
	## déplacer une maison d'un bout à l'autre. Le jeu doit rendre la main en moins d'une demi-seconde sur cette machine.
	await wait(playing, 10.0)
	var ch := main.chantier
	await check("le mode construction s'ouvre", ch.open())
	await pause(0.6)
	var worst := {}
	var note := func(what: String, t0: int) -> void:
		var ms := (Time.get_ticks_usec() - t0) * 0.001
		if ms > float(worst.get(what, [0.0])[0]):
			worst[what] = [ms]
	for spot: Vector2 in [Vector2(12, -52), Vector2(-50, -4), Vector2(44, -6), Vector2(-20, -44), Vector2(60, -30)]:
		for f: Array in Formes.LISTE:
			for size in [0, 2]:
				ch.brush_size = size
				ch.focus.global_position = Vector3(spot.x, main.world.data.height(spot.x, spot.y), spot.y)
				var t := Time.get_ticks_usec()
				ch.start_shape(f[0])
				note.call("prendre une forme", t)
				t = Time.get_ticks_usec()
				ch._move_to(spot)
				note.call("la tenir", t)
				if not ch.ghost.ok:
					t = Time.get_ticks_usec()
					ch.let_go()
					note.call("la lacher sur une place prise", t)
				if ch.ghost.ok:
					t = Time.get_ticks_usec()
					ch.confirm()
					note.call("poser %s" % f[0], t)
					main.terrain.finish()
					await get_tree().process_frame
					t = Time.get_ticks_usec()
					ch.undo()
					note.call("annuler une forme", t)
					main.terrain.finish()
				else:
					ch.drop_ghost()
				await get_tree().process_frame
		for tool: String in ["etage1", "eau", "chemin"]:
			ch.brush_size = 1
			ch.set_tool(tool, 2)
			ch._begin()
			ch._stroke_from = spot
			ch._stroke_level = main.world.data.height(spot.x, spot.y)
			ch._stroke_box = Rect2()
			ch._path = PackedVector2Array()
			for k in 22:
				var p := spot + Vector2(k * 0.4 - 4.4, sin(k * 0.3) * 1.5)
				var t1 := Time.get_ticks_usec()
				if tool == "chemin":
					var old := main.terrain.paint(p, 2, ch.radius())
					for key in old:
						ch._cur.chemins[key] = old[key]
					ch._stroke_box = ch._grow(ch._stroke_box, p)
				else:
					ch._trace(p)
				note.call("suivre le doigt", t1)
			var t := Time.get_ticks_usec()
			ch.end_stroke()
			note.call("trait : " + tool, t)
			main.terrain.finish()
			ch.set_tool("")
			t = Time.get_ticks_usec()
			if ch.can_undo():
				ch.undo()
			note.call("annuler un trait", t)
			main.terrain.finish()
			await get_tree().process_frame
	for id: String in ["boutique", "cafe", "gare"]:
		if not Jeu.monde.batiments.has(id):
			continue
		for to: Vector2 in [Vector2(20, -52), Vector2(-48, -46)]:
			ch.pick("batiments", id)
			ch._move_to(to)
			if not ch.ghost.ok:
				ch.let_go()
			if ch.ghost.ok:
				var t := Time.get_ticks_usec()
				ch.confirm()
				note.call("deplacer une maison au loin", t)
				await get_tree().process_frame
				t = Time.get_ticks_usec()
				ch.undo()
				note.call("la remettre", t)
			else:
				ch.drop_ghost()
			await get_tree().process_frame
	for id: String in ["boutique", "cafe", "salle_fetes", "mairie", "musee"]:
		if not Jeu.monde.batiments.has(id):
			continue
		for on: String in ["cafe", "bibliotheque", "restaurant", "couture"]:      # lâché en plein sur un autre bâtiment : il cherche une place autour
			if on == id or not Jeu.monde.batiments.has(on):
				continue
			ch.pick("batiments", id)
			var p := Vector2(Jeu.monde.batiments[on].x, Jeu.monde.batiments[on].z)
			var t := Time.get_ticks_usec()
			ch._move_to(p)
			note.call("tenir une maison", t)
			t = Time.get_ticks_usec()
			ch.let_go()
			note.call("lacher une maison sur une autre", t)
			ch.drop_ghost()
			await get_tree().process_frame
	for b: String in ["skatepark", "piscine", "ecurie", "restaurant", "montgolfiere", "cabane", "aeroport", "quai_cargo"]:
		for from: Vector2 in [Vector2(0, 0), Vector2(-50, -4), Vector2(30, -56)]:
			ch.drop_ghost()
			ch.focus.global_position = Vector3(from.x, main.world.data.height(from.x, from.y), from.y)
			var t := Time.get_ticks_usec()
			ch.start_building(b)
			note.call("choisir un batiment", t)
			note.call("   dont %s" % b, t)
			ch.drop_ghost()
			await get_tree().process_frame
	for list: String in ["poses", "arbres", "rochers", "buissons", "fleurs", "ponts"]:
		var src: Dictionary = main.outside.store if list == "poses" else Jeu.monde[list]
		var ids: Array = src.keys()
		for i in mini(12, ids.size()):
			var id: String = ids[i * ids.size() / mini(12, ids.size())]
			if list == "poses" and not Db.items.has(src[id].i):
				continue
			ch.pick(list, id)
			var on: Dictionary = Jeu.monde.batiments[["cafe", "maison", "boutique"][i % 3]]
			var t := Time.get_ticks_usec()
			ch._move_to(Vector2(on.x, on.z))
			note.call("tenir : " + list, t)
			t = Time.get_ticks_usec()
			ch.let_go()
			note.call("lacher sur une maison : " + list, t)
			ch.drop_ghost()
			await get_tree().process_frame
	ch.close()
	var l: Array = worst.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return worst[a][0] > worst[b][0])
	for k: String in l:
		log_line("   %5.0f ms : %s" % [worst[k][0], k])
	# une machine d'essai partagée à plusieurs peut aller trois fois moins vite : on ne s'inquiète que d'un vrai gel
	await check("aucun geste ne fige l'image (%s, %.0f ms)" % [l[0], worst[l[0]][0]], worst[l[0]][0] < 1500.0)


func e_modeler_dessins() -> void:
	## Ce qu'un joueur dessine pour de bon : une rivière qui descend du plateau jusqu'à la plaine, un étang au bord de la falaise, un ruisseau
	## qui tourne autour d'une butte, une terrasse à flanc de falaise. Chaque dessin est cherché à la loupe, puis photographié.
	await wait(playing, 6.0)
	Saison.force_meteo = "soleil"
	var ch := main.chantier
	await check("le mode construction s'ouvre", ch.open())
	await pause(0.6)
	var draw := func(tool: String, size: int, pts: Array) -> void:
		ch.brush_size = size
		ch.focus.global_position = Vector3(pts[0].x, main.world.data.height(pts[0].x, pts[0].y), pts[0].y)
		ch.set_tool(tool)
		ch._begin()
		ch._stroke_from = pts[0]
		ch._stroke_level = main.world.data.height(pts[0].x, pts[0].y)
		ch._stroke_box = Rect2()
		ch._path = PackedVector2Array()
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			for n in maxi(1, ceili(a.distance_to(b) / 0.4)):
				ch._trace(a.lerp(b, n / maxf(1.0, ceilf(a.distance_to(b) / 0.4))))
		ch.end_stroke()
		ch.set_tool("")
	var scenes := [
		["du_plateau_a_la_plaine", [["eau", 1, [Vector2(14, -27), Vector2(18, -31), Vector2(20, -35), Vector2(24, -40), Vector2(31, -44)]]], Vector2(21, -35)],
		["riviere_dans_la_pente", [["eau", 0, [Vector2(8, -47), Vector2(8, -40), Vector2(3, -37), Vector2(-5, -38)]]], Vector2(5, -39)],
		["etang_au_bord", [["eau", 2, [Vector2(-14, -33), Vector2(-17, -35), Vector2(-20, -34)]]], Vector2(-18, -36)],
		["butte_et_ruisseau", [["etage1", 2, [Vector2(-44, -48), Vector2(-40, -47)]], ["eau", 0, [Vector2(-50, -50), Vector2(-46, -43.6), Vector2(-40, -43), Vector2(-35, -47), Vector2(-36, -52)]]], Vector2(-42, -46)],
		["terrasse_a_flanc", [["etage1", 1, [Vector2(-26, -24), Vector2(-27, -30), Vector2(-26, -36)]], ["eau", 0, [Vector2(-20, -27), Vector2(-25, -28), Vector2(-31, -28)]]], Vector2(-27, -29)],
		["deux_rivieres", [["eau", 1, [Vector2(40, -60), Vector2(44, -50), Vector2(40, -42)]], ["eau", 1, [Vector2(34, -50), Vector2(42, -51), Vector2(52, -48)]]], Vector2(43, -50)]]
	var ends_dry := func(s: Array) -> Array:
		## Les chutes de plus d'un mètre qui finissent sur un sol sec, sauf là où quelque chose est posé au pied.
		var D := main.world.data
		var te := main.terrain
		return EauDouce.find_falls(D, Rect2i(te.node_at((s[2] as Vector2) - Vector2(16, 16)), Vector2i(64, 64))).filter(func(f: Dictionary) -> bool:
			var q := Vector2(f.pied.x, f.pied.z)
			var side := Vector2(-f.dir.y, f.dir.x) * maxf(float(f.large) * 0.5 - 0.35, 0.1)
			return f.haut.y - f.pied.y > 1.2 and D.level(q.x, q.y) <= IslandData.SEC and D.level(q.x + f.dir.x * 0.5, q.y + f.dir.y * 0.5) <= IslandData.SEC and not [q, q + f.dir * 0.45, q + f.dir * 0.45 + side, q + f.dir * 0.45 - side].any(te._busy_spot)).map(func(f: Dictionary) -> Vector3: return f.pied)
	for s: Array in scenes:
		var before: Array = ends_dry.call(s)      # l'étape d'avant a pu laisser les siennes
		for g: Array in s[1]:
			draw.call(g[0], g[1], g[2])
			main.terrain.finish()
			await get_tree().process_frame
		var l := _land_faults(Rect2((s[2] as Vector2) - Vector2(16, 16), Vector2(32, 32)))
		await check("%s : aucun defaut %s" % [s[0], l.slice(0, 4)], l.is_empty())
		var dry: Array = ends_dry.call(s).filter(func(p: Vector3) -> bool: return not before.any(func(q: Vector3) -> bool: return q.distance_to(p) < 0.8))
		await check("%s : chaque cascade finit dans l'eau %s" % [s[0], dry.map(func(p: Vector3) -> Vector3: return p.snapped(Vector3.ONE * 0.1))], dry.is_empty())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("voir="):       # « voir=-14,-37 » : les hauteurs et l'eau autour de cet endroit, pour comprendre
			for s: String in a.trim_prefix("voir=").split("+"):
				var n0 := main.terrain.node_at(Vector2(float(s.get_slice(",", 0)), float(s.get_slice(",", 1))))
				for j in range(n0.y - 8, n0.y + 9):
					var row := ""
					for i in range(n0.x - 11, n0.x + 12):
						var k := j * main.world.data.n + i
						var w := main.world.data.water[k]
						row += ("%4d" % roundi(main.world.data.heights[k] * 100.0)) + (("~%-4d" % roundi(w * 100.0)) if w > IslandData.SEC else "     ")
					log_line("%6.1f %s" % [main.terrain.pos_of(Vector2i(0, j)).y, row])
	ch.close()
	await wait(playing, 6.0)
	await pause(1.0)
	main.layer.visible = false
	for s: Array in scenes:
		var q: Vector2 = s[2]
		var g3 := Vector3(q.x, main.world.data.height(q.x, q.y), q.y)
		main.player.teleport(Vector2(main.walk.nearest_free(q + Vector2(0, 12))), Vector2(0, -1))
		for a: float in [0.5, 2.1, 3.7, 5.3]:
			var d := Vector2.from_angle(a)
			main.cam.set_shot(Vector3(g3.x + d.x * 9.0, maxf(g3.y, main.world.data.height(q.x + d.x * 9.0, q.y + d.y * 9.0)) + 5.0, g3.z + d.y * 9.0), g3, 48.0)
			main.cam.shot_now()
			await pause(0.5)
			await shot("%s_%d" % [s[0], int(a)])
		main.cam.set_shot(Vector3(g3.x, g3.y + 17.0, g3.z + 4.0), g3, 46.0)
		main.cam.shot_now()
		await pause(0.5)
		await shot("%s_dessus" % s[0])
		main.cam.clear_shot(true)
	main.layer.visible = true
	Saison.force_meteo = ""


func e_modeler_hasard() -> void:
	## Un joueur qui remodèle son île n'importe comment : formes, traits, pinceaux, annulations, maisons déplacées. Après chaque geste, on
	## cherche ce qui ressemblerait à un bug. « graine=3 gestes=300 ».
	var seed_ := 1
	var many := 160
	for a in OS.get_cmdline_user_args():
		if a.begins_with("graine="):
			seed_ = int(a.trim_prefix("graine="))
		elif a.begins_with("gestes="):
			many = int(a.trim_prefix("gestes="))
	await wait(playing, 6.0)
	Saison.force_meteo = "soleil"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var ch := main.chantier
	await check("le mode construction s'ouvre", ch.open())
	await pause(0.6)
	var W := Jeu.monde
	var relief0 := JSON.stringify([W.relief, W.eau], "", true)
	var done := {}
	var refused := 0
	var bugs := []
	var slow := 0.0
	var seen := {}
	var spots := []                      # où regarder de près, à la fin
	for a in OS.get_cmdline_user_args():
		if a.begins_with("voir="):       # « voir=20.5,-33+1.5,-22.5 » : photographier aussi ces endroits-là
			for s: String in a.trim_prefix("voir=").split("+"):
				spots.append(Vector2(float(s.get_slice(",", 0)), float(s.get_slice(",", 1))))
	for g in many:
		var c := Vector2(rng.randf_range(-58.0, 58.0), rng.randf_range(-36.0, 27.0)) if rng.randf() < 0.5 else Vector2(rng.randf_range(-96.0, 96.0), rng.randf_range(-92.0, 27.0))      # les terres de la 0.27 aussi
		var h0 := main.world.data.heights.duplicate()
		var w0 := main.world.data.water.duplicate()
		ch.focus.global_position = Vector3(c.x, main.world.data.height(c.x, c.y), c.y)
		ch.brush_size = rng.randi_range(0, 2)
		var r := rng.randf()
		var what := ""
		var t0 := Time.get_ticks_usec()
		if r < 0.42:
			what = Formes.LISTE[rng.randi_range(0, Formes.LISTE.size() - 1)][0]
			ch.start_shape(what)
			ch.ghost.r = rng.randi_range(0, 7) * 45.0
			ch._move_to(c)
			if not ch.ghost.ok:
				ch.let_go()
			if ch.ghost.ok:
				ch.confirm()
			else:
				refused += 1
				what = ""
				ch.drop_ghost()
		elif r < 0.84:
			what = ["etage0", "etage1", "etage1", "etage2", "etage3", "eau", "eau", "terre", "chemin", "gomme"][rng.randi_range(0, 9)]
			ch.set_tool(what, rng.randi_range(0, 7))
			# un trait qui part dans une direction et tourne un peu, comme un doigt
			var p := c
			var dir := rng.randf_range(0.0, TAU)
			var bend := rng.randf_range(-0.35, 0.35) if rng.randf() < 0.7 else 0.52
			ch._begin()
			ch._stroke_from = p
			ch._stroke_level = main.world.data.height(p.x, p.y)
			ch._stroke_box = Rect2()
			ch._path = PackedVector2Array()
			for n in rng.randi_range(3, 26):
				if what in Chantier.SHAPES:
					ch._trace(p)
				elif what in ["chemin", "gomme"]:
					var old := main.terrain.paint(p, ch.style if what == "chemin" else -1, ch.radius())
					for key in old:
						if not ch._cur.chemins.has(key):
							ch._cur.chemins[key] = old[key]
					if not old.is_empty():
						ch._stroke_box = ch._grow(ch._stroke_box, p)
				p += Vector2.from_angle(dir) * 0.5
				dir += bend
			ch.end_stroke()
			ch.set_tool("")
		elif r < 0.92 and ch.can_undo():
			what = "annuler"
			ch.undo()
		else:
			var l: Array = W.batiments.keys()
			var id: String = l[rng.randi_range(0, l.size() - 1)]
			if not W.batiments[id].b in Village.A_L_EAU:
				what = "deplacer " + id
				ch.pick("batiments", id)
				ch._move_to(c)
				if not ch.ghost.ok:
					ch.let_go()
				if ch.ghost.ok:
					ch.confirm()
				else:
					refused += 1
					what = ""
					ch.drop_ghost()
		var ms := (Time.get_ticks_usec() - t0) * 0.001      # le geste lui-même ; son dessin se fait ensuite sur un autre cœur
		main.terrain.finish()
		if ms > 900.0:
			log_line("geste %d lent : %s, taille %d, en %s, %.0f ms (et %.0f ms de dessin)" % [g, what, ch.brush_size, c.snapped(Vector2.ONE * 0.1), ms, (Time.get_ticks_usec() - t0) * 0.001 - ms])
		slow = maxf(slow, ms)
		if g % 4 == 0:
			await get_tree().process_frame
		if what == "":
			continue
		done[what.get_slice(" ", 0)] = int(done.get(what.get_slice(" ", 0), 0)) + 1
		var l2 := _land_faults(Rect2(c - Vector2(16, 16), Vector2(32, 32))).filter(func(m: String) -> bool: return not seen.has(m))
		for m: String in l2:
			seen[m] = true                   # chaque defaut n'est dit qu'une fois, au geste qui l'a fait
		if not l2.is_empty() and bugs.size() < 40:
			bugs.append("geste %d (%s, taille %d, en %s) : %s" % [g, what, ch.brush_size, c.snapped(Vector2.ONE * 0.1), l2.slice(0, 4)])
			log_line(bugs[-1])
			var spot := (l2[0] as String).get_slice("(", 1).get_slice(")", 0).split(",")
			if spot.size() == 2:
				spots.append(Vector2(float(spot[0]), float(spot[1])))
				_land_map(spots[-1], h0, w0)
	log_line("graine %d : %s ; refuses : %d ; au pire %.0f ms" % [seed_, done, refused, slow])
	await pause(0.5)
	main.terrain.finish()
	await check("graine %d : %d gestes, aucun defaut (%d)" % [seed_, many, bugs.size()], bugs.is_empty())
	var holes := _tile_holes()
	await check("graine %d : %d tuiles, aucune trouee %s" % [seed_, main.terrain._tiles.size(), holes.slice(0, 4)], holes.is_empty())
	# enregistrer, relire : la même île
	var h1 := main.world.data.heights.duplicate()
	var w1 := main.world.data.water.duplicate()
	ch.close()
	await wait(playing, 6.0)
	Jeu.save_game()
	Jeu.load_game()
	await _start_state()
	main.terrain.finish()
	var far := 0.0
	var wet := 0.0
	for k in h1.size():
		far = maxf(far, absf(h1[k] - main.world.data.heights[k]))
		wet = maxf(wet, absf(w1[k] - main.world.data.water[k]))
	await check("graine %d : relue a l'identique (%.3f, %.3f)" % [seed_, far, wet], far < 0.012 and wet < 0.012)
	for k in mini(spots.size(), 6):
		var q: Vector2 = spots[k]
		var g3 := Vector3(q.x, main.world.data.height(q.x, q.y), q.y)
		main.player.teleport(Vector2(main.walk.nearest_free(q + Vector2(0, 7))), Vector2(0, -1))
		for a in 4:
			var d := Vector2.from_angle(a * PI * 0.5 + 0.6)
			main.cam.set_shot(g3 + Vector3(d.x, 0.62, d.y) * 6.0, g3, 40.0)
			main.cam.shot_now()
			await pause(0.5)
			await shot("defaut_%d_%d" % [k, a])
		main.cam.clear_shot(true)
	if relief0 == "":
		log_line("rien")
	Saison.force_meteo = ""


func _world_census() -> Dictionary:
	## Tout ce qui est accroché au monde affiché : nom -> combien. Sert à voir ce qui reste d'un voyage à l'autre.
	var d := {}
	for n: Node in main.world.get_children():
		var k := String(n.name)
		if k.begins_with("@"):
			k = n.get_class() + (":" + String(n.get_script().resource_path.get_file()) if n.get_script() else "")
		d[k] = int(d.get(k, 0)) + 1
	return d


func e_va_et_vient() -> void:
	## On part et l'on revient, deux fois, de chaque monde : rien de là-bas ne reste sur l'île, et la mémoire ne grossit pas.
	await wait(playing, 8.0)
	Saison.force_meteo = "soleil"
	on_day(AVRIL, 11.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(30))
	for w: String in Db.habitants:
		Jeu.set_flag("rencontre_" + w)
	main.news.hold = true
	var worlds: Array = ["ville", Nuages.ID, "palmes", "volcan", "froid", "feuilles", "givre"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mondes="):
			worlds = Array(a.trim_prefix("mondes=").split("+"))
	# un premier aller-retour à blanc : tout ce qui se prépare une fois pour toutes est prêt
	await main.travel.go("palmes")
	await main.travel.go("")
	await wait(playing, 60.0)
	await pause(1.5)
	var first := _world_census()
	var nodes0 := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var mem0 := Performance.get_monitor(Performance.MEMORY_STATIC)
	for turn in 2:
		for m: String in worlds:
			if m == "ville":
				await _to_town(14.0)
			else:
				Jeu.state.calendrier["train"] = -1
				await main.travel.go(m)
			await wait(playing, 120.0)
			await pause(0.6)
			if m == "ville":
				await main.city.leave() if main.city.has_method("leave") else await main.travel.go("")
			await main.travel.go("") if Jeu.away() else null
			await wait(playing, 120.0)
			await pause(1.2)
			var now := _world_census()
			var extra := []
			for k: String in now:
				if int(now[k]) > int(first.get(k, 0)) and not k.contains("villager") and not k.contains("voisin") and not k.contains("bestiole") and not k.contains("animal"):
					extra.append("%s ×%d" % [k, int(now[k]) - int(first.get(k, 0))])
			await check("retour de %s : rien ne reste sur l'ile %s" % [m, extra], extra.is_empty() and not Jeu.away())
	await pause(1.0)
	var nodes1 := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	log_line("noeuds %d puis %d, orphelins %d, memoire %.1f puis %.1f Mo" % [nodes0, nodes1, orphans, mem0 / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	await check("le nombre de noeuds ne grossit pas (%d puis %d)" % [nodes0, nodes1], nodes1 < nodes0 * 1.04 + 120)


func e_revoir() -> void:
	## Reprend, en couleurs normales, des photos de la chasse aux trous : « vues=ile_103_3+ville_016_0 noms=/…/noms.json ».
	await wait(playing, 8.0)
	Jeu.state.eclats = maxi(int(Jeu.state.eclats), Jeu.threshold(30))
	main.news.hold = true
	var want := []
	var from := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("vues="):
			want = Array(a.trim_prefix("vues=").split("+"))
		elif a.begins_with("noms="):
			from = Db.read_json(a.trim_prefix("noms=")).photos
	var here := "ile"
	var cam := Camera3D.new()
	cam.fov = 52.0
	cam.near = 0.1
	cam.far = 280.0
	main.add_child(cam)
	for n: String in want:
		var w := n.get_slice("_", 0)
		if w != here:
			if w == "ville":
				if Jeu.away():
					await main.travel.go("")
				await _to_town(14.0)
			elif w == "ile":
				await main.travel.go("")
			else:
				await main.travel.go(w)
			await wait(playing, 200.0)
			here = w
			await pause(1.0)
		var p: Array = from[n]
		cam.look_at_from_position(Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]))
		main.player.teleport(main.walk.nearest_free(Vector2(p[0], p[2])), Vector2(0, 1))
		cam.make_current()
		main.hud.visible = false
		await pause(0.6)
		cam.make_current()
		await shot("revoir_" + n)
		main.hud.visible = true
	main.cam.cam.make_current()
	cam.queue_free()


func _envers_round(eye: RefCounted, m: String) -> void:
	var half: float = main.data.size * 0.5 - 8.0
	eye.on()
	var k := 0
	var z := -half
	while z <= half:
		var x := -half
		while x <= half:
			var h := main.data.height(x, z)
			if h > 0.06:
				k += 1
				for turn in 4:
					var a := (turn + 0.25 * (k % 4)) * PI * 0.5
					var f := Vector3(sin(a), 0, cos(a))
					var at := Vector3(x, h, z)
					var from := at - f * 1.0 + Vector3(0, 3.0, 0)
					if main.batiments.covers(from.x, from.z, 1.4) or main.data.height(from.x, from.z) > from.y - 0.8:
						continue                 # l'œil serait dans un mur ou sous une falaise
					await eye.snap("%s_%03d_%d" % [m, k, turn], from, at + f * 5.0 + Vector3(0, 0.6, 0))
			x += 9.0
		z += 9.0
	eye.off()


func _envers_rooms(eye: RefCounted) -> void:
	for where: String in Db.interieurs.keys() + ["maison", "grotte"] + LieuSpecial.NOMS.keys():
		if main.inside:
			main._leave_room_now()
			await pause(0.3)
		await wait(playing, 6.0)
		main._go_in(where)
		if not await wait(func(): return main.inside and playing(), 10.0):
			continue
		await pause(0.6)
		var c: Vector3 = main.cam.cam.global_position
		var t := main.player.global_position + Vector3(0, 0.6, 0)
		eye.on()
		for k in 5:
			var d := (c - t).rotated(Vector3.UP, (k - 2) * 0.35)
			await eye.snap("salle_%s_%d" % [where.replace(":", "-"), k], t + d, t)
		eye.off()
	if main.inside:
		main._leave_room_now()
		await wait(playing, 6.0)
