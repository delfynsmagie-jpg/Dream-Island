class_name Plaisirs
extends Systeme
## Ce que l'on fait à Belle-Étoile : la fête du soir, la Grande Roue, la vue du haut de la tour, la chasse aux étoiles d'or,
## les petites annonces, les jeux de Pistache et les sonnettes des immeubles. Rien n'est obligatoire, rien ne se perd.

const STARS := 8                     ## étoiles d'or cachées en ville, chaque jour (le vrai jour : la même chasse pour tous)
const BONUS := 6                     ## pour qui les trouve toutes
const PER_DAY := 20                  ## étoiles d'or gagnées au jeu par jour ; ensuite, on joue pour le plaisir
const JOBS := 3                      ## petites annonces par jour
const TOUR := 63.0                   ## durée d'un tour de roue, en secondes
const FLOOR_ := Vector2(0, -12)      ## milieu de l'esplanade, où l'on danse
const TEINTES := [Color("#ff6f91"), Color("#ffd166"), Color("#6cc9ff"), Color("#9b7bff"), Color("#6fe0a8"), Color("#ff9f5a")]
## lots à échanger contre des étoiles d'or, chez Pistache : [objet, prix]
const LOTS := [
	["ballon_plage", 6], ["quilles", 8], ["peluche", 10], ["cible", 10], ["robot", 14], ["cheval_bascule", 16], ["nounours", 18], ["petit_train", 20], ["distributeur_bonbons", 24], ["lampe_bulles", 26],
	["neon_etoile", 30], ["boule_facettes", 34], ["mini_paquebot", 40], ["flipper", 45], ["mini_roue", 50], ["borne_arcade", 55],
]
## sonnettes des immeubles, quand personne n'est là
const PERSONNE := [
	"Dring… Personne. Le paillasson dit « bienvenue », c'est déjà gentil.", "Dring… Un chien de garde répond : « Il n'y a personne. » Puis il rougit.", "Dring… Une fenêtre s'ouvre, une plante s'y penche, et se referme.",
	"Dring… On entend une radio qui chante toute seule.", "Dring… Une petite voix : « Je n'ouvre pas, je suis en chaussettes ! »", "Dring… Ça sent la soupe. Personne ne vient, mais ça sent très bon.",
	"Dring… Une étiquette : « Partis danser. » Elle date d'hier. Et d'avant-hier.", "Dring… L'ascenseur descend, s'ouvre, soupire et remonte.",
]

var perch := ""                      ## « roue » ou « tour » quand le joueur y est monté
var _cabin := -1
var _time := 0.0
var _from := Vector2.ZERO
var _acts: Array[Interactable] = []
var _node: Node3D
var _stars := {}                     ## numéro -> [nœud, interaction]
var _spots: Array = []
var _show: Node3D                    ## lumières de la fête
var _discs: Array[MeshInstance3D] = []
var _beams: Array[MeshInstance3D] = []
var _dance: Interactable
var _lost: Array = []                ## [nœud, interaction] de l'objet perdu à retrouver
var _t := 0.0
var _slow := 0.0
var _note := 0.0

static var _hides: Array = []


# --- mise en place ---------------------------------------------------------------------------------------------------------

func clear() -> void:
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()
	_stars.clear()
	_discs.clear()
	_beams.clear()
	_lost.clear()
	_dance = null
	_show = null
	perch = ""
	_cabin = -1
	if _node:
		_node.queue_free()
		_node = null


func load_world() -> void:
	if not Jeu.in_town():
		return
	_node = Node3D.new()
	_node.name = "Plaisirs"
	main.world.add_child(_node)
	var g := main.world.ground_pos(41.0, -28.35)
	_act(Interactable.make("roue", g + Vector3(0, 0.6, 0), 1.7, "Monter dans la roue", "etoile", {}, 2))
	_dance = _act(Interactable.make("piste", main.world.ground_pos(FLOOR_.x, FLOOR_.y) + Vector3(0, 0.4, 0), 7.0, "Danser", "danse", {}, -2))
	_dance.enabled = false
	_party_lights()
	_hang_stars()
	_drop_lost()


func _act(i: Interactable) -> Interactable:
	_acts.append(main.inter.add(i))
	return i


static func hides() -> Array:
	## Cachettes de la ville, choisies une fois pour toutes (tools/dev/trajets_ville.gd).
	if _hides.is_empty():
		_hides = Db.read_json("res://data/iles/ville_cachettes.json")
	return _hides


static func today() -> String:
	return Time.get_date_string_from_system()


# --- actions -----------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"roue":
			_ride()
		"tour":
			_climb(i)
		"piste":
			main._on_emote("dance")
		"etoile_or":
			_take_star(i)
		"perdu":
			_take_lost()
		"sonnette":
			_ring(i)
		"annonces":
			Son.play("ui_ouvrir", -5.0)
			main._open_panel(_board())
		"palais":
			Son.play("ui_ouvrir", -5.0)
			main._open_panel(_games())
		"lots":
			Son.play("ui_ouvrir", -5.0)
			main._open_panel(_prizes())
		"menu":
			_shop("casserole")
		"ecouter":
			main._jukebox(i)
		"coiffer":
			main._open_dressing(i, true)
		_:
			return false
	return true


func _shop(b: String) -> void:
	Son.play("ui_ouvrir", -5.0)
	main._open_panel(BoutiquePanel.new(b))


func menu(who: String) -> Array:
	var out := []
	match who:
		"pistache":
			if Jeu.in_town():
				out.append({"t": "On joue ?", "vers": "action:palais"})
				out.append({"t": "Échanger mes étoiles d'or", "vers": "action:lots"})
		"basile":
			if Jeu.in_town() and main.inside:
				out.append({"t": "Changer de coiffure", "vers": "action:coiffer"})
		"tamaris":
			if Jeu.in_town():
				out.append({"t": "Lire les annonces", "vers": "action:annonces"})
	var j := job_for(who)
	if not j.is_empty():
		out.push_front({"t": "J'ai un colis pour toi !" if j.g == "colis" else "J'ai retrouvé ce que tu cherchais !", "vers": "action:livrer"})
	return out


func dialogue(n: String) -> bool:
	match n:
		"palais":
			main.dialogue_panel(_games(), "Quel panache ! On recommence ?")
		"lots":
			main.dialogue_panel(_prizes(), "Reviens avec les poches pleines d'étoiles !")
		"annonces":
			main.dialogue_panel(_board(), "Merci de t'intéresser aux voisins, {nom}.".format({"nom": Jeu.state.name}))
		"coiffer":
			main.dlg._finish()
			_after(func() -> void: main._open_dressing(null, true))
		"livrer":
			_deliver(main.dlg.who)
		_:
			return false
	return true


func _after(what: Callable) -> void:
	## Une fois la conversation refermée.
	while main.mode == Main.Mode.DIALOGUE or main.panel != null or main._busy:
		await main.get_tree().process_frame
	if main.mode == Main.Mode.JEU:
		what.call()


# --- la Grande Roue et la tour : on s'assied là-haut, et la vue est à soi ------------------------------------------------------

func _ride() -> void:
	if main.city.cabins.is_empty():
		return
	await _lift(func() -> void:
		# la nacelle la plus basse
		var low := 0
		for k in main.city.cabins.size():
			if main.city.cabins[k].global_position.y < main.city.cabins[low].global_position.y:
				low = k
		_cabin = low
		perch = "roue"
		_time = 0.0
		_follow()
		main.cam.yaw = 0.35
		main.cam.pitch = 0.20
		main.cam.dist = 6.5)
	Jeu.stat("roue")
	main.hud.hint("Glisse ton doigt pour regarder partout. « Descendre » quand tu veux.", 6.0)


func _climb(i: Interactable) -> void:
	var top: float = Db.points.grande_tour.sommet
	await _lift(func() -> void:
		perch = "tour"
		var at := main.batiments.nodes[i.data.id].node.global_position as Vector3
		main.player.sit_at(at + Vector3(0, top, 2.05), Vector2(0, 1), true)
		main.cam.yaw = PI
		main.cam.pitch = 0.28
		main.cam.dist = 7.5)
	Jeu.stat("tour")
	main.hud.hint("Toute la ville est à tes pieds. Glisse ton doigt pour la regarder.", 6.0)


func _lift(place: Callable) -> void:
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.wheels.step_off()
	_from = main.player.pos2()
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.5)
	main._seat = null
	place.call()
	main.cam.snap()
	Son.play("magie", -10.0)
	await main.voile.open(0.6)
	main._busy = false
	main.player.locked = false
	main.refresh_action()


func _follow() -> void:
	## Assis dans sa nacelle, il monte avec elle.
	var c: Node3D = main.city.cabins[_cabin]
	var p := c.global_transform * Vector3(0, -1.52, 0.02)
	if not main.player.sitting:
		main.player.sit_at(p, Vector2(0, 1))
	main.player.global_position = p
	main.player._y = p.y


func step_down() -> void:
	## Redescendre : la touche « Se lever », ou la fin du tour.
	if perch == "" or main._busy:
		return
	var was := perch
	main._busy = true
	main.player.locked = true
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.45)
	perch = ""
	_cabin = -1
	main.hud.clear_hint()
	main.player.stand_up(_from)
	main.player.dir = Vector2(0, 1)
	main.cam.yaw = 0.0 if was == "roue" else PI
	main.cam.pitch = 0.36
	main.cam.dist = CameraRig.WALK
	main.cam.snap()
	await main.voile.open(0.5)
	main._busy = false
	main.player.locked = false
	main.refresh_action()


# --- la fête du soir ------------------------------------------------------------------------------------------------------------

func _party_lights() -> void:
	## Des ronds de couleur qui tournent sur la piste, des faisceaux au-dessus de la scène : aucune vraie lampe, rien qui pèse.
	_show = Node3D.new()
	_show.visible = false
	_node.add_child(_show)
	var y := main.world.data.height(FLOOR_.x, FLOOR_.y) + 0.045
	for k in 8:
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2.ONE * (4.2 if k % 2 == 0 else 3.0)
		mi.mesh = q
		mi.material_override = _glow(TEINTES[k % TEINTES.size()], load("res://assets/textures/p_doux.png"), 0.55)
		mi.position = Vector3(FLOOR_.x, y + k * 0.004, FLOOR_.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_show.add_child(mi)
		_discs.append(mi)
	for k in 4:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.5
		c.bottom_radius = 0.06
		c.height = 17.0
		c.radial_segments = 12
		c.rings = 1
		c.cap_top = false
		c.cap_bottom = false
		mi.mesh = c
		mi.material_override = _glow(TEINTES[(k * 2 + 1) % TEINTES.size()], null, 0.13)
		var pivot := Node3D.new()
		pivot.position = Vector3([-4.6, -1.8, 1.8, 4.6][k], y + 5.0, -20.6)
		mi.position.y = 8.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mi)
		_show.add_child(pivot)
		_beams.append(mi)


static func _glow(col: Color, tex: Texture2D, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col, a)
	m.albedo_texture = tex
	m.disable_receive_shadows = true
	return m


func _process(delta: float) -> void:
	if _node == null:
		return
	_t += delta
	if perch == "roue" and _cabin >= 0 and _cabin < main.city.cabins.size():
		_follow()
		_time += delta
		if _time > TOUR and not main._busy and main.mode == Main.Mode.JEU:
			step_down()
	for k: int in _stars:
		var n: Node3D = _stars[k][0]
		n.rotation.y += delta * 1.6
		n.position.y = float(n.get_meta("y")) + sin(_t * 2.0 + k) * 0.08
	if not _lost.is_empty():
		_lost[0].rotation.y += delta
	if _show and _show.visible and not main.inside:
		for k in _discs.size():
			var a := _t * (0.32 + 0.05 * k) * (1.0 if k % 2 == 0 else -1.0) + k * 0.9
			var r := 4.6 + 2.3 * sin(_t * 0.5 + k * 1.7)
			_discs[k].position.x = FLOOR_.x + cos(a) * r
			_discs[k].position.z = FLOOR_.y + 0.6 + sin(a) * r * 0.82
			(_discs[k].material_override as StandardMaterial3D).albedo_color.a = 0.42 + 0.22 * sin(_t * 4.2 + k * 2.1)
		for k in _beams.size():
			_beams[k].get_parent().rotation = Vector3(0.30 + 0.24 * sin(_t * 0.7 + k * 1.3), 0, 0.36 * sin(_t * 0.55 + k * 2.0))


func shine(on: bool) -> void:
	## Les lumières de la scène, allumées aussi pour un concert en plein jour.
	if _show:
		_show.visible = on or Citadins.party()


func tick(delta: float) -> void:
	if not Jeu.in_town():
		return
	_slow -= delta
	_note -= delta
	if _slow > 0.0:
		return
	_slow = 0.5
	_ring_hours()
	var on := Citadins.party()
	if _show.visible != on:
		_show.visible = on
		_dance.enabled = on
		main._refresh_goal()
		main.refresh_action()
		if on and main.player.pos2().distance_to(FLOOR_) < 60.0 and not main.inside:
			Son.play("gong", -10.0)
			main.hud.toast("La fête commence devant la tour !", Style.icon("note"))
	if on and not main.inside and _note <= 0.0 and main.player.pos2().distance_to(FLOOR_) < 26.0:
		_note = randf_range(1.2, 2.4)
		var y := main.world.data.height(0, -18)
		main.fx.burst("note", Vector3(randf_range(-5.4, 5.4), y + randf_range(1.6, 3.0), -19.0), 3)
		if randf() < 0.35:
			main.fx.burst(["petale", "etoile"][randi() % 2], Vector3(randf_range(-6.0, 6.0), y + 4.2, randf_range(-16.0, -8.0)), 8)


var _hour := -1


func _ring_hours() -> void:
	## La grande tour sonne quelques heures de la journée ; plus on en est loin, plus c'est doux.
	var h := int(Clock.hour)
	if h == _hour:
		return
	var before := _hour
	_hour = h
	if before < 0 or not h in [0, 8, 12, 16, 20] or main.inside:
		return
	var d := main.player.pos2().distance_to(Vector2(0, -32))
	Son.play("cloches", -9.0 - d * 0.14)


static func music(p: Vector2, h: float) -> String:
	## L'air de la ville : la fête quand on en est proche, sinon la promenade ou la nuit.
	if Citadins.party() and p.distance_to(FLOOR_) < (52.0 if Son.playing() == "musique_ville_fete" else 44.0):
		return "musique_ville_fete"
	return "musique_ville_nuit" if h >= 20.4 or h < 6.0 else "musique_ville"


# --- la chasse aux étoiles d'or ---------------------------------------------------------------------------------------------------

static func hunt() -> Dictionary:
	## La chasse du jour : celles que l'on a déjà trouvées.
	var c: Dictionary = Ville.store().get_or_add("chasse", {})
	if c.get("jour", "") != today():
		c["jour"] = today()
		c["l"] = []
		c["jeux"] = 0
	return c


static func gold() -> int:
	return int(Ville.store().get("or", 0))


static func win(n: int) -> int:
	## Étoiles d'or gagnées au jeu, dans la limite du jour. Renvoie ce qui est vraiment gagné.
	var c := hunt()
	var k := clampi(PER_DAY - int(c.get("jeux", 0)), 0, n)
	c["jeux"] = int(c.get("jeux", 0)) + k
	Ville.store()["or"] = gold() + k
	return k


func _hang_stars() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash("etoiles d'or " + today())
	var pool := hides().duplicate()
	_spots.clear()
	for k in mini(STARS, pool.size()):
		_spots.append(pool.pop_at(r.randi_range(0, pool.size() - 1)))
	var got: Array = hunt().l
	for k in _spots.size():
		if got.has(k):
			continue
		var g := main.world.ground_pos(_spots[k][0], _spots[k][1]) + Vector3(0, 0.75, 0)
		var n := MeshInstance3D.new()
		n.mesh = JeuxAmis.star_mesh()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("#ffcf4d")
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.position = g
		n.set_meta("y", g.y)
		n.visibility_range_end = 38.0
		_node.add_child(n)
		_stars[k] = [n, _act(Interactable.make("etoile_or", g, 1.35, "Attraper l'étoile d'or", "etoile", {"n": k}, 3))]


func _take_star(i: Interactable) -> void:
	var k := int(i.data.n)
	if not _stars.has(k):
		return
	var c := hunt()
	c.l.append(k)
	main.fx.burst("etoile", i.pos, 16)
	Son.play("magie", -4.0)
	main.player.avatar.play_action("happy")
	_stars[k][0].queue_free()
	main.inter.remove(i)
	_acts.erase(i)
	_stars.erase(k)
	Ville.store()["or"] = gold() + 1
	Jeu.stat("etoiles_or")
	var n: int = c.l.size()
	if n >= STARS:
		Ville.store()["or"] = gold() + BONUS
		Jeu.earn(150)
		Jeu.gain(Jeu.share(0.05, 25))
		main.news.push("Toutes les étoiles d'or du jour !", Style.icon("etoile"), [[Style.icon("etoile"), "%d étoiles d'or de plus" % BONUS], [Style.icon("songe"), "150 piécettes"], [Style.icon("cadeau"), "Pistache les échange contre des lots, au Palais des Jeux"]], Style.SOLEIL, 6.0)
	else:
		main.hud.toast("Étoile d'or ! %d sur %d aujourd'hui" % [n, STARS], Style.icon("etoile"))
	main.refresh_action()


# --- le Palais des Jeux -----------------------------------------------------------------------------------------------------------

func _games() -> ChoixPanel:
	var left := maxi(0, PER_DAY - int(hunt().get("jeux", 0)))
	var p := ChoixPanel.new("Le Palais des Jeux", "Toujours gratuit. %s" % ("Encore %d étoiles d'or à gagner aujourd'hui." % left if left > 0 else "Tu as gagné toutes les étoiles d'or du jour : la suite, c'est pour le plaisir !"), Vector2(1120, 660))
	p.leaves = true
	var r: Dictionary = Jeu.state.records
	var rec := func(k: String, unit: String) -> String: return " Record : %d%s." % [int(r[k]), unit] if r.has(k) else ""
	p.options = [
		["Coucou chapeau", "Des chapeaux sortent partout. Touche-les vite, mais laisse les hérissons tranquilles !" + String(rec.call("chapeaux", "")), "chapeau", func() -> void: _launch(ChapeauxPanel.new()), true, Style.CORAIL],
		["La mélodie d'Octave", "Écoute, retiens, rejoue. La chanson s'allonge à chaque tour." + String(rec.call("melodie", " notes")), "note", func() -> void: _launch(MelodiePanel.new()), true, Style.LAVANDE],
		["Pluie d'étoiles", "Glisse le panier, évite les nuages gris." + String(rec.call("pluie", "")), "etoile", func() -> void: _launch(PluiePanel.new()), true, Style.SOLEIL],
		["Les paires de l'île", "Retrouve les images jumelles." + String(rec.call("paires", " coups")), "carte", func() -> void: _launch(PairesPanel.new()), true, Style.MENTHE],
	]
	return p


func _launch(p: Panneau) -> void:
	await main._wait(0.25)
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await main.get_tree().process_frame
	main._open_panel(p)


func _prizes() -> ChoixPanel:
	var p := ChoixPanel.new("Les lots de Pistache", "Tu as %d étoile%s d'or. On en trouve cachées en ville, et on en gagne au Palais des Jeux. Elles ne s'achètent pas." % [gold(), "s" if gold() > 1 else ""], Vector2(1160, 680))
	for l: Array in LOTS:
		var id: String = l[0]
		p.options.append([Db.item_name(id), "%d étoiles d'or%s" % [int(l[1]), "  ·  tu en as déjà" if Jeu.total(id) > 0 else ""], Db.icon(id), func() -> void: _swap(id, int(l[1])), gold() >= int(l[1]), Style.CREME])
	return p


func _swap(id: String, price: int) -> void:
	if gold() < price:
		return
	Ville.store()["or"] = gold() - price
	Jeu.add_item(id, 1, true)
	Son.play("bravo", -4.0)
	main.news.push(Db.item_name(id), Db.icon(id), [[Style.icon("cadeau"), "Un lot de Pistache, rangé dans ta réserve"]], Style.SOLEIL, 4.0)
	main.save()


# --- les petites annonces ------------------------------------------------------------------------------------------------------------

static func jobs() -> Array:
	## Les annonces du moment. Celle que l'on a prise reste valable tant qu'elle n'est pas finie.
	var b: Dictionary = Ville.store().get_or_add("annonces", {"jour": -1, "l": []})
	if int(b.jour) == Clock.tour:
		return b.l
	b.jour = Clock.tour
	b.l = b.l.filter(func(j: Dictionary) -> bool: return int(j.e) in [1, 2])
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%d|annonces" % [int(Jeu.home.graine), Clock.tour])
	var folk := Citadins.book().keys().filter(func(w: String) -> bool: return not Citadins.keeper(w) and not b.l.any(func(j: Dictionary) -> bool: return j.a == w))
	var kinds := ["colis", "perdu", "colis", "perdu"]
	while b.l.size() < JOBS and not folk.is_empty():
		var g: String = kinds.pop_at(r.randi_range(0, kinds.size() - 1))
		var who: String = folk.pop_at(r.randi_range(0, folk.size() - 1))
		b.l.append({"g": g, "a": who, "e": 0, "n": r.randi_range(0, 9999), "prix": 110 + 10 * r.randi_range(0, 7)})
	return b.l


static func current() -> Dictionary:
	for j: Dictionary in Ville.store().get("annonces", {}).get("l", []):
		if int(j.e) in [1, 2]:
			return j
	return {}


static func job_for(who: String) -> Dictionary:
	## Ce que l'on rapporte à cet habitant, {} sinon.
	if not Jeu.in_town():
		return {}
	var j := current()
	return j if not j.is_empty() and j.a == who and int(j.e) == 2 else {}


const OBJETS := ["un chapeau", "un parapluie", "un carnet", "une écharpe", "un trousseau de clés", "une chaussette", "un cerf-volant"]
const LETTRES := ["un colis qui fait « ding »", "une boîte entourée de ruban", "une lettre parfumée", "un paquet tout mou", "un gâteau à livrer à plat", "une plante qui a peur du noir"]


static func thing(j: Dictionary) -> String:
	var l: Array = OBJETS if j.g == "perdu" else LETTRES
	return l[int(j.n) % l.size()]


func _board() -> ChoixPanel:
	var p := ChoixPanel.new("Les petites annonces", "Un service à la fois. De nouvelles annonces toutes les demi-heures, et aucune n'attend de réponse : c'est toi qui vois.", Vector2(1080, 620))
	var busy := not current().is_empty()
	for j: Dictionary in jobs():
		var f: Dictionary = Db.habitants[j.a]
		var t: String = ("%s attend %s" if j.g == "colis" else "%s a perdu %s") % [f.nom, thing(j)]
		var d: String = ["%d piécettes. %s" % [int(j.prix), "À remettre en main propre." if j.g == "colis" else "C'est tombé quelque part en ville."], "En cours.", "Il ne reste qu'à le lui porter.", "C'est fait. Merci !"][int(j.e)]
		p.options.append([t, d, CourrierPanel.face(j.a), func() -> void: _take_job(j), int(j.e) == 0 and not busy, Color.WHITE])
	return p


func _take_job(j: Dictionary) -> void:
	j.e = 2 if j.g == "colis" else 1
	Son.play("quete", -6.0)
	_drop_lost()
	main._refresh_goal()                 # le rappel, en haut de l'écran, dit où chercher
	main.save()


func job_text() -> String:
	var j := current()
	if j.is_empty():
		return ""
	var nom: String = Db.habitants[j.a].nom
	if int(j.e) == 1:
		return "%s a perdu %s, %s" % [nom, thing(j), _where(j)]
	return "Porter %s à %s, %s" % [thing(j), nom, _whereabouts(j.a)]


func _where(j: Dictionary) -> String:
	var h: Array = hides()[int(j.n) % hides().size()]
	return district(Vector2(h[0], h[1]))


func _whereabouts(who: String) -> String:
	var v: Voisin = main.folk.all.get(who) as Voisin
	if v == null:
		return "quelque part en ville"
	if v.away:
		return "sûrement à l'intérieur" if v.chez != "" else "chez lui ou chez elle : sonne à l'immeuble %s" % Db.batiments[Jeu.monde.batiments[v.home].b].chapeau if Jeu.monde.batiments.has(v.home) else "à l'intérieur"
	return district(v.pos2())


static func district(p: Vector2) -> String:
	## Un coin de la ville, dit simplement.
	if p.y > 37.0:
		return "sur le quai, " + ("près du paquebot" if absf(p.x) < 14.0 else ("à l'ouest" if p.x < 0.0 else "à l'est"))
	if p.distance_to(Vector2(0, 9)) < 14.0:
		return "près de la fontaine"
	if p.distance_to(FLOOR_) < 11.0:
		return "devant la scène"
	if p.distance_to(Citadins.WHEEL) < 14.0:
		return "près de la Grande Roue"
	if p.y < -20.0:
		return "dans les jardins du nord, " + ("à l'ouest" if p.x < -8.0 else ("à l'est" if p.x > 8.0 else "derrière la tour"))
	return ("à l'ouest" if p.x < 0.0 else "à l'est") + " de la grande place, " + ("rue du haut" if p.y < 3.0 else "rue du milieu")


func _drop_lost() -> void:
	## L'objet perdu attend dans une cachette de la ville.
	if not _lost.is_empty():
		main.inter.remove(_lost[1])
		_acts.erase(_lost[1])
		_lost[0].queue_free()
		_lost.clear()
	var j := current()
	if _node == null or j.is_empty() or int(j.e) != 1:
		return
	var h: Array = hides()[int(j.n) % hides().size()]
	var g := main.world.ground_pos(h[0], h[1])
	var n := Modeles.show("caisse")
	n.scale = Vector3.ONE * 0.55
	n.position = g + Vector3(0, 0.05, 0)
	_node.add_child(n)
	_lost = [n, _act(Interactable.make("perdu", g + Vector3(0, 0.4, 0), 1.5, "Ramasser", "main", {}, 4))]


func _take_lost() -> void:
	var j := current()
	if j.is_empty() or int(j.e) != 1:
		return
	j.e = 2
	Son.play("cueillir", -4.0)
	main.player.avatar.play_action("pickup")
	_drop_lost()
	main._refresh_goal()
	main.refresh_action()
	main.hud.toast("Trouvé ! Il ne reste qu'à voir %s" % Db.habitants[j.a].nom, Style.icon("valider"))
	main.save()


func _pay(j: Dictionary) -> void:
	j.e = 3
	Jeu.earn(int(j.prix))
	Jeu.gain(Jeu.share(0.04, 18))
	Jeu.stat("annonces")
	Jeu.add_friendship(j.a, 6)
	main._refresh_goal()
	main.save()


func _deliver(who: String) -> void:
	var j := job_for(who)
	if j.is_empty():
		main.dlg._finish()
		return
	_pay(j)
	Son.play("bravo", -6.0)
	var l: Array = Db.dialogues[who].get("merci_demande", ["Merci beaucoup !"])
	main.dlg._open(Db._chain("livre", [String(l[randi() % l.size()]) + "|rieur|happy", "Tiens, c'est pour toi : %d piécettes. Et un grand sourire, il est gratuit.|content" % int(j.prix)], {}, 0, false, {}))


# --- les sonnettes ------------------------------------------------------------------------------------------------------------------------

func _ring(i: Interactable) -> void:
	Son.play("declic", -4.0, 1.3)
	var who := Citadins.tenant(i.data.id)
	var v: Voisin = main.folk.all.get(who) as Voisin if who != "" else null
	if v == null or not v.away or v.chez != "":
		main._narrate([PERSONNE[randi() % PERSONNE.size()]])
		return
	var f: Dictionary = v.fiche
	var j := job_for(who)
	if not j.is_empty():
		_pay(j)
		Son.play("bravo", -6.0)
		var l: Array = Db.dialogues[who].get("merci_demande", ["Merci beaucoup !"])
		main._narrate(["Dring… La porte s'entrouvre : c'est %s." % f.nom, "« %s »" % String(l[randi() % l.size()]).format({"nom": Jeu.state.name}), "Tu reçois %d piécettes, et la porte se referme en souriant." % int(j.prix)])
		return
	if v._slot_for(Clock.hour) == Voisin.Moment.DODO:
		var z: Array = Db.dialogues[who].dort
		main._narrate(["Dring… Derrière la porte, on entend quelqu'un dormir.", "« %s »" % z[randi() % z.size()]])
		return
	var hello: Array = Db.dialogues[who].salut[Clock.moment()]
	main._narrate(["Dring… Une voix dans l'interphone : c'est %s." % (f.nom if Jeu.flag("rencontre_" + who) else "quelqu'un que tu ne connais pas encore"), "« %s »" % String(hello[randi() % hello.size()]).format({"nom": Jeu.state.name, "NOM": String(Jeu.state.name).to_upper()}), "« Je sors bientôt ! On se retrouve en bas ? »"])
