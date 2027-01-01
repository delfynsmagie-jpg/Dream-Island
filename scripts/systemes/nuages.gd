class_name Nuages
extends Accueil
## Le Monde des Nuages. Le train volant y mène autant qu'on veut, à partir du niveau 18 : sept îlots de coton, trois petits soleils qui
## dorment, un Grand Soleil à rallumer, des ressources que l'on ne trouve nulle part ailleurs, et un secret que l'on ne voit que la nuit.
## Le plan vient de tools/art/nuages.py, le décor est dans CielDecor, les habitants dans Celestes.

const ID := "nuages"
const NOM := "Le Monde des Nuages"
const FICHE := {
	"nom": NOM, "saison": "printemps", "secret": "",
	"desc": "Tout en haut de la ligne. On y marche sur du coton, et trois soleils y dorment encore.",
	"arrivee": "Le train monte encore. Les nuages passent dessous, un par un.",
	"butin": {"rivage_n": 0, "rivage": [["plume_aurore", 1]], "trouvailles_n": 13, "trouvailles": [["plume_aurore", 62], ["poussiere_etoile", 24], ["coton_nuage", 14]], "champignons_n": 0, "rochers": [["eclat_soleil", 1]]},
}
const FILS := 7                      ## fils de lumière, la nuit, à chaque tour
const GOUTTES := 4                   ## gouttes d'arc-en-ciel, à chaque tour
const SOLEILS := ["soleil_1", "soleil_2", "soleil_3"]
const NOMS := {"soleil_1": "Grasse Matinée", "soleil_2": "Petit Goûter", "soleil_3": "Veilleuse"}
const COTON := 6                     ## pour refaire l'oreiller de Grasse Matinée
const COULEURS := 3                  ## gouttes à rendre à Petit Goûter
const GESTES := 3                    ## gestes différents devant Veilleuse
## ce que demande le Grand Soleil pour se rallumer
const OFFRANDE := {"coton_nuage": 15, "eclat_soleil": 10, "plume_aurore": 8, "goutte_arc": 5, "fil_lumiere": 6}

var decor: CielDecor
var folk_ready := false
var _acts: Array[Interactable] = []
var _threads := {}                   ## numéro -> [nœud, interactable]
var _drops := {}
var _busy := false
var _look := 0.0
var _sure := Vector2.INF             ## dernier endroit sûr sous les pieds du joueur
var _adrift := 0.0                   ## depuis combien de temps il n'a plus rien de sûr sous les pieds
var _back := false                   ## on vient d'arriver chez soi : voir si la graine a germé
var _song := 0.0
var _seen_gestures := {}
var _near := ""
var _hide := 0                       ## parties de cache-cache gagnées contre le baleineau
var _calf: Interactable


# --- l'état --------------------------------------------------------------------------------------------------------------------

## Ce que chacun a fait pour soi (ses visites, sa récolte du jour) est ici. Ce que l'on a réussi pour de bon (un soleil réveillé, une
## offrande) est dans les compteurs de la partie : dans une partie privée, tout le monde les partage, sans rien de plus.

static func store() -> Dictionary:
	return Jeu.state.nuages


static func _stat(k: String) -> int:
	return int(Jeu.state.stats.get(k, 0))


static func spot_of(k: String, m: Main) -> Vector2:
	## L'endroit d'une quête du ciel : la gare quand on est en bas, le bon îlot quand on est là-haut.
	if not here():
		return m.batiments.threshold("gare")
	var l: Dictionary = m.data.layout.lieux
	var from := m.player.pos2()
	var near := func(spots: Array) -> Vector2:
		var best := Vector2.INF
		for p: Vector2 in spots:
			if best == Vector2.INF or from.distance_to(p) < from.distance_to(best):
				best = p
		return best
	match k:
		"celestine":
			return m.folk.all[k].pos2() if m.folk.all.has(k) and m.folk.all[k].visible else m.batiments.threshold("etoffes")
		"rares":
			# d'abord ceux que l'on ne connaît pas encore
			var left := Celestes.RARES.filter(func(w: String) -> bool: return m.folk.all.has(w) and not Jeu.flag("rencontre_" + w))
			if left.is_empty():
				left = Celestes.RARES.filter(func(w: String) -> bool: return m.folk.all.has(w))
			return near.call(left.map(func(w: String) -> Vector2: return m.folk.all[w].pos2()))
		"cotonniers", "cristaux", "gouttes", "fils":
			var kind: String = {"cotonniers": "cotonnier", "cristaux": "cristal_ciel", "gouttes": "goutte", "fils": "fil"}[k]
			var p: Vector2 = near.call(m.clouds._acts.filter(func(i: Interactable) -> bool: return i.kind == kind and i.enabled and not m.clouds._taken(i.data.id)).map(func(i: Interactable) -> Vector2: return Vector2(i.pos.x, i.pos.z)))
			return p if p != Vector2.INF or k != "gouttes" else Vector2(l.cendre[0], l.cendre[1])
	return Vector2(l[k][0], l[k][1]) if l.has(k) else Vector2.INF


static func reached() -> bool:
	return Jeu.open("nuages") or int(store().visites) > 0


static func here() -> bool:
	return Jeu.visite.get("reve", "") == ID


static func up(id: String) -> bool:
	## Ce petit soleil est-il debout ?
	return _stat("reveil_" + id) > 0


static func awake() -> int:
	return SOLEILS.filter(up).size()


static func lit() -> bool:
	return _stat("grand_soleil") > 0


static func given(id: String) -> int:
	return mini(_stat("don_" + id), int(OFFRANDE[id]))


static func offering_done() -> bool:
	return OFFRANDE.keys().all(func(k: String) -> bool: return given(k) >= int(OFFRANDE[k]))


func on_map() -> Array:
	## Les repères de la carte : [[nom, endroit, icône], …]. L'îlot oublié n'y figure qu'une fois trouvé.
	var l: Dictionary = main.data.layout.lieux
	var out := [["Le train", Vector2(l.quai[0], float(l.quai[1]) + 2.0), "gare"], ["Aux Étoffes du Ciel", main.batiments.threshold("etoffes"), "cintre"], ["Le Grand Soleil", Vector2(l.coeur[0], l.coeur[1]), "soleil"]]
	for id: String in SOLEILS:
		out.append([NOMS[id] if up(id) else "Un petit soleil qui dort", Vector2(l[id][0], l[id][1]), "etoile" if up(id) else "lune"])
	for w: String in Celestes.RARES:
		if main.folk.all.has(w) and not Jeu.flag("rencontre_" + w):
			out.append(["Quelqu'un", main.folk.all[w].pos2(), "tete"])
	if _stat("ilot_oublie") > 0:
		out.append(["L'îlot oublié", Vector2(l.nid[0], l.nid[1]), "coeur"])
	return out


func _today() -> Dictionary:
	## Ce qui a déjà été pris là-haut depuis le dernier tour.
	var s := store()
	if int(s.jour) != Clock.tour:
		s.jour = Clock.tour
		s.pris = []
	return s


func _taken(id: String) -> bool:
	return id in _today().pris


func _take(id: String) -> void:
	_today().pris.append(id)


# --- partir, revenir ------------------------------------------------------------------------------------------------------------------

func _duvet() -> void:
	## Le chef de quai : il dit ce qu'il faut savoir, puis propose de monter.
	var first := not Jeu.flag("duvet")
	var lines := []
	if first:
		lines = ["Bienvenue sur le quai du ciel ! Moi, c'est Duvet. Le train est en coton, les rails sont en lumière, et moi, je suis à l'heure.", "Tu entres par la petite porte, tu t'assieds, et le train t'emmène."]
	elif not reached():
		lines = ["Le Monde des Nuages, c'est tout là-haut. Le train t'y conduira à partir du niveau %d." % int(Db.cles.nuages)]
	elif lit():
		lines = [["Depuis que le Grand Soleil est debout, la locomotive ronronne. Écoute…", "Là-haut, il fait doré toute la journée. Je n'ai jamais vendu autant de billets. Ils sont gratuits, remarque."].pick_random()]
	elif QuaiCiel.moment() == "nuit":
		lines = ["La nuit, les lampions-étoiles montrent le chemin. Personne ne s'est jamais perdu. Enfin, pas longtemps."]
	else:
		lines = [["Attention à la fermeture de la petite porte ! Elle est timide, elle ne claque pas.", "Le train ne fait pas « tchou-tchou ». Il fait « fff… ». C'est du coton.", "Si tu vois un nuage en forme de train, c'est un train."].pick_random()]
	if not first:
		lines.append("On embarque ?")
	var k := await ask("duvet", lines, ["Oui, en voiture !", "Pas tout de suite"], "content")
	if first and k >= 0:
		Jeu.set_flag("duvet")
	if k == 0 and place() is QuaiCiel:
		await main.get_tree().process_frame
		for i: Interactable in main.room.inter.all():
			if i.kind == "train" and not act(i):
				main.travel.act(i)           # à plusieurs, c'est lui qui explique


func act(i: Interactable) -> bool:
	match i.kind:
		"chef_quai":
			_duvet()
		"train":
			if Jeu.guest() and not Jeu.partner():
				return false             # chez un ami, Voyages propose de partir tous ensemble
			Son.play("ui_ouvrir", -5.0)
			main._open_panel(_choice())
		"train_ciel":
			main._ask("Le train t'attend, il a tout son temps. On rentre sur l'île ?", [{"t": "Oui, en voiture !"}, {"t": "Encore un peu"}], func(k: int) -> void:
				if k == 0:
					leave())
		"soleil":
			_sun(i)
		"coeur":
			_heart()
		"cotonnier":
			_shake(i)
		"cristal_ciel":
			_mine(i)
		"goutte":
			_drop(i)
		"fil":
			_thread(i)
		"coussin_nuage":
			_bounce(i)
		"stele_ciel":
			_read()
		"telescope_ciel":
			_look_far()
		"nid_ciel":
			_nest()
		_:
			return false
	return true


func _choice() -> ChoixPanel:
	## La gare des nuages ne va qu'aux nuages. Les îles à ressources, c'est au port.
	var p := ChoixPanel.new("La gare des nuages", "Le train y monte autant que tu veux, et il te ramène quand tu veux.", Vector2(1080, 420))
	p.leaves = true
	var txt: String = FICHE.desc
	if not reached():
		txt = "Le train n'y monte pas encore. Il attend que tu sois au niveau %d." % int(Db.cles.nuages)
	elif lit():
		txt = "Le Grand Soleil est debout. On t'attend là-haut."
	p.options.append([NOM, txt, load("res://assets/textures/carte_nuages.png"), func() -> void: rise(), reached(), Style.SOLEIL])
	return p


func at_platform() -> TrainNuages:
	## Le train qui attend, là où l'on est : au quai de la gare, ou à celui du Monde des Nuages.
	if main.inside:
		return (main.room as QuaiCiel).train if main.room is QuaiCiel else null
	return decor.train if is_instance_valid(decor) else null


func _through_gate() -> void:
	## Les portails de nuages se passent en marchant, tout simplement.
	if main._busy or main.mode != Main.Mode.JEU or main.room == null or main.room.gates.is_empty():
		return
	var to := main.room.gate_at(main.player.global_position)
	if to != "":
		main._go_in(to)


func train_music(on: bool) -> void:
	if on:
		Son.play("train_ciel", -9.0)


func rise(now := false) -> void:
	if _busy:
		return
	if not now and main.duel.can() and not Jeu.dream():
		while main.mode == Main.Mode.DIALOGUE or main.panel != null:
			await main.get_tree().process_frame
		main.both.ask(ID, func() -> void: rise(true))
		return
	_busy = true
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await main.get_tree().process_frame
	await main.travel.go(ID, true)
	_busy = false


func leave() -> void:
	if _busy:
		return
	_busy = true
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await main.get_tree().process_frame
	await main.travel.go("", true)
	_busy = false


func arrive() -> void:
	## La première fois, le voile s'ouvre sur tout le pays ; ensuite, on descend simplement du train.
	var s := store()
	s.visites = int(s.visites) + 1
	Jeu.stat("nuages")
	var first := int(s.visites) == 1
	var q: Array = main.data.layout.lieux.quai
	main.player.teleport(Vector2(q[0], float(q[1]) + 1.9), Vector2(0, -1))
	main.cam.yaw = 0.0
	main.cam.snap()
	if not first:
		await main.voile.open(0.9)
		return
	main.player.visible = false
	var at := Vector3(0, 3.0, 30)
	main.cam.set_shot(Vector3(-26, 19, 58), at + Vector3(-4, 0, -6), 52.0)
	main.cam.shot_now()
	await main.voile.open(1.4)
	Son.play("decouverte", -4.0)
	for shot: Array in [[Vector3(24, 13, 44), Vector3(0, 3, 6), 50.0, 3.4], [Vector3(-6, 6.5, 21), Vector3(0, 3.0, 11), 44.0, 3.0], [Vector3(3.6, 3.0, 50.6), Vector3(0, 2.0, 46.4), 44.0, 1.4]]:
		main.cam.set_shot(shot[0], shot[1], shot[2])
		await main._wait(shot[3])
	main.player.visible = true
	main.player.avatar.set_expression("surpris", 3.0)
	main.player.avatar.play_action("surprise")
	main.fx.burst("etoile", main.player.global_position + Vector3(0, 0.6, 0), 18)
	await main._wait(1.3)
	main.cam.clear_shot()
	Jeu.gain(60)
	main.news.push(NOM, Style.icon("nuage"), [[Style.icon("chemin"), "Un pont mène à la place du Grand Soleil"], [Style.icon("gare"), "Le train te ramène quand tu veux"]], Color("#ffd36b"), 6.0)


# --- construire le décor --------------------------------------------------------------------------------------------------------------

func clear() -> void:
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()
	_threads.clear()
	_drops.clear()
	_near = ""
	_calf = null
	if is_instance_valid(decor):
		decor.take_down()
		decor.queue_free()
	decor = null


func load_world() -> void:
	if main.data.id() != ID:
		return
	decor = CielDecor.new()
	main.world.add_child(decor)
	await decor.build(main)
	for id: String in SOLEILS:
		if up(id):
			decor.wake(id, true)
	if lit():
		decor.wake_heart(true)
	decor.dawn(_warmth())
	_hide = 0
	decor.show_baby(not Jeu.flag("baleineau"))
	var L: Dictionary = main.data.layout
	var at := func(k: String, up := 0.0) -> Vector3: return main.world.ground_pos(L.lieux[k][0], L.lieux[k][1]) + Vector3(0, up, 0)
	_put(Interactable.make("train_ciel", at.call("quai", 0.16) + Vector3(0, 0, 3.4), 1.7, "Rentrer sur l'île", "gare", {}, 0))
	for id: String in SOLEILS:
		if not up(id):
			_put(Interactable.make("soleil", at.call(id), 2.5, "S'approcher", "etoile", {"id": id}, 1))
	if not lit():
		_put(Interactable.make("coeur", at.call("coeur"), 4.0, "Le Grand Soleil", "etoile", {}, 1))
	for id: String in decor.trees:
		var t: Node3D = decor.trees[id]
		_put(Interactable.make("cotonnier", t.position, 1.15 * t.scale.x + 0.35, "Secouer", "main", {"id": id}, 0))
	for id: String in decor.crystals:
		_dim(id)
		_put(Interactable.make("cristal_ciel", decor.crystals[id].position, 1.25, "Casser", "pioche", {"id": id}, 0))
	_put(Interactable.make("coussin_nuage", at.call("coussin"), 1.7, "Rebondir", "saut", {}, 0))
	_put(Interactable.make("telescope_ciel", at.call("telescope"), 1.2, "Regarder", "oeil", {}, 1))
	var s: Vector3 = at.call("stele")
	var glow := Modeles.objet({"lueur": Color("#ffe08a"), "lueur_jour": 0.6, "lueur_force": 0.9})
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh("decors", "pierre_aube")
	mi.material_override = glow
	mi.position = s
	mi.rotation.y = -0.4
	mi.scale = Vector3.ONE * 0.62
	mi.layers = 1 | 2
	decor.add_child(mi)
	decor._solid(s.x, s.z, 0.74)
	_put(Interactable.make("stele_ciel", s, 1.7, "Lire la pierre", "livre", {}, 1))
	var tel := MeshInstance3D.new()
	tel.mesh = Modeles.item("telescope")
	tel.material_override = Modeles.tinted("telescope", 1)
	tel.position = at.call("telescope")
	tel.rotation.y = deg_to_rad(-150.0)
	tel.layers = 1 | 2
	decor.add_child(tel)
	decor._solid(tel.position.x, tel.position.z, 0.40)
	if not Jeu.flag("baleineau"):
		var h: Vector3 = at.call("nid")
		_calf = main.inter.add(Interactable.make("nid_ciel", h, 1.9, "Tendre la main", "coeur", {}, 2), true)
		_acts.append(_calf)


func world_ready() -> void:
	_look = 0.0
	_adrift = 0.0
	if main.data.id() == ID:
		_drops_today()                  # les chemins sont prêts : avant, les gouttes tombaient hors du monde
	_sure = Vector2(main.data.layout.lieux.quai[0], main.data.layout.lieux.quai[1] + 1.9) if main.data.id() == ID else Vector2.INF
	_seen_gestures.clear()
	_back = main.data.id() == "" and not main.data.town()


func _put(i: Interactable) -> Interactable:
	_acts.append(main.inter.add(i))
	return i


func _remove(i: Interactable) -> void:
	_acts.erase(i)
	main.inter.remove(i)


func _warmth() -> float:
	return clampf(awake() * 0.18 + (0.46 if lit() else 0.0), 0.0, 1.0)


# --- à chaque instant --------------------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	if _back and not main.inside:
		_back = false                    # de retour chez soi : la graine a germé pendant le voyage
		at_home()
	if main.inside:
		_through_gate()
	if not is_instance_valid(decor) or main.inside:
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		var dark := CielDecor.night()
		if dark and _threads.is_empty():
			_threads_tonight()
		elif not dark and not _threads.is_empty():
			for k: String in _threads.keys():
				_lose(k)
		_whereabouts()
		_watch_over()
	for k: String in _threads:
		var n: Node3D = _threads[k][0]
		n.position.y = float(n.get_meta("y")) + sin(Time.get_ticks_msec() * 0.0016 + n.position.x) * 0.10
		n.rotation.y += delta * 1.1
	# la baleine chante, la nuit, quand elle passe
	_song -= delta
	if _song <= 0.0 and CielDecor.night() and decor.whale.position.distance_to(main.player.global_position) < 46.0:
		_song = randf_range(16.0, 26.0)
		Son.play("chant_baleine", -7.0, randf_range(0.94, 1.06))


func _firm(p: Vector2) -> bool:
	## Du solide sous les pieds, ou l'eau du lac. En marchant, on revient toujours par où l'on est venu, et les sauts sans retour sont
	## refusés d'avance (Player._comes_back) : ici, seul le vide compte.
	return main.walk.swimmable(p.x, p.y) or main.walk.ground_ok(p.x, p.y)


func _watch_over() -> void:
	## Personne ne reste en bas. Les bords et les sauts sont déjà gardés ; si quelqu'un se retrouvait malgré tout dans le vide, un
	## petit nuage le remonterait là où il marchait l'instant d'avant.
	var pl := main.player
	if main.walk.building or _busy or main._busy or pl.locked or pl.aloft or pl.sitting or not pl.over.is_empty() or main.mode != Main.Mode.JEU:
		_adrift = 0.0
		return
	if _firm(pl.pos2()):
		_sure = pl.pos2()
		_adrift = 0.0
	else:
		_adrift += 0.4
		if _adrift > 0.7:
			_adrift = 0.0
			_lift()
	for w: String in main.folk.all:
		var v: Villager = main.folk.all[w]
		if v.visible and not main.walk.ground_ok(v.global_position.x, v.global_position.z):
			v.place_for_hour()


func _lift() -> void:
	## Le petit nuage qui remonte les étourdis.
	var pl := main.player
	main._busy = true
	pl.locked = true
	pl.stop_path()
	var to := Vector2(main.walk.nearest_free(_sure)) if main.walk.blocked(_sure, 0.2) else _sure
	var from := pl.global_position
	var land := main.world.ground_pos(to.x, to.y)
	land.y = main.walk.height(to.x, to.y)
	var puff := decor.place("nuage_4", from - Vector3(0, 0.35, 0), 0.0, 0.05)
	Son.play("rebond", -5.0, 1.2)
	pl.avatar.set_expression("surpris", 2.5)
	pl.avatar.play_action("jump")
	var tw := main.create_tween()
	tw.tween_property(puff, "scale", Vector3.ONE * 0.62, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float) -> void:
		var k := smoothstep(0.0, 1.0, t)
		var p := from.lerp(land, k) + Vector3(0, sin(k * PI) * 1.9, 0)
		pl.global_position = p
		puff.position = p - Vector3(0, 0.35, 0), 0.0, 1.0, 1.5)
	tw.tween_property(puff, "scale", Vector3.ONE * 0.05, 0.3)
	await tw.finished
	puff.queue_free()
	var back := pl.dir
	pl.teleport(to, back)
	pl.avatar.set_expression("content", 2.0)
	main.fx.burst("etoile", land + Vector3(0, 0.4, 0), 10)
	pl.locked = false
	main._busy = false
	main.hud.toast("Un petit nuage t'a remonté", Style.icon("nuage"))


func _whereabouts() -> void:
	## Le nom de l'îlot où l'on arrive, une fois par visite.
	var L: Dictionary = main.data.layout
	var p := main.player.pos2()
	for k: Array in [["coeur", 9.0, "La place du Grand Soleil"], ["soleil_1", 11.0, "Le Bois de Coton"], ["soleil_2", 10.0, "Le Lac de Lumière"], ["soleil_3", 11.0, "La Colline aux Étoiles"], ["cendre", 6.0, "L'îlot de l'Arc"], ["nid", 4.5, "L'îlot oublié"]]:
		if _near != k[0] and p.distance_to(Vector2(L.lieux[k[0]][0], L.lieux[k[0]][1])) < float(k[1]):
			_near = k[0]
			main.hud.toast(k[2], Style.icon("nuage"))
			if k[0] == "nid" and _stat("ilot_oublie") == 0:
				Jeu.stat("ilot_oublie")
				Jeu.gain(80)
				Son.play("decouverte", -3.0)
				main.save()


# --- récolter ----------------------------------------------------------------------------------------------------------------------------

func _shake(i: Interactable) -> void:
	var id: String = i.data.id
	var t: Node3D = decor.trees[id]
	main.player.face_toward(t.position)
	main.player.avatar.play_action("shake")
	Son.play("arbre", -6.0, 1.25)
	Settings.vibrate(25)
	var tw := decor.create_tween()
	for a: float in [0.07, -0.06, 0.04, -0.02, 0.0]:
		tw.tween_property(t, "rotation:z", a, 0.09)
	main.fx.burst("coton", t.position + Vector3(0, 2.3 * t.scale.y, 0), 12)
	if _taken(id):
		main.hud.toast("Il refait son coton : reviens dans %s" % Clock.after(), Style.icon("chrono"))
		return
	_take(id)
	var n := 1 + int(absi(hash("%s|%d" % [id, Clock.tour])) % 5 < 2)
	for k in n:
		main.pickups.let_fall("coton_nuage", t.position + Vector3(cos(k * 2.4) * 0.8, 2.2 * t.scale.y, sin(k * 2.4) * 0.8), t.position, main.player.global_position, k, n)
	Jeu.stat("coton_ciel", n)
	Jeu.gain(1)


func regrow() -> void:
	## Un tour passe pendant que l'on est là-haut : le coton repousse, les cristaux grandissent, l'arc-en-ciel laisse d'autres gouttes.
	if not is_instance_valid(decor):
		return
	for id: String in decor.crystals:
		_dim(id)
	_drops_today()
	if not main.inside and main.mode == Main.Mode.JEU:
		main.hud.toast("Les nuages se sont regarnis", Style.icon("nuage"))


func _dim(id: String) -> void:
	## Un cristal déjà cassé est tout petit, jusqu'au prochain tour.
	var c: Node3D = decor.crystals[id]
	var full := float(main.data.layout.rochers[int(id.substr(1))].s)
	c.scale = Vector3.ONE * full * (0.42 if _taken(id) else 1.0)


func _mine(i: Interactable) -> void:
	var id: String = i.data.id
	var c: Node3D = decor.crystals[id]
	if _taken(id):
		main.hud.toast("Il repousse déjà : encore %s" % Clock.after(), Style.icon("chrono"))
		return
	if not Jeu.has_tool("pioche"):
		main.hud.toast("Il te faut une pioche", Db.icon("pioche"))
		Son.play("refus", -8.0)
		return
	main._busy = true
	main.player.locked = true
	main.player.face_toward(c.position)
	main.player.avatar.hold_tool("pioche")
	for k in 3:
		main.player.avatar.play_action("hack" if main.player.avatar.has_anim("hack") else "shake")
		await main._wait(0.34)
		if not is_instance_valid(c):
			main.player.avatar.hold_tool("")
			main._free()
			return
		Son.play("cristal", -5.0 + k, 0.95 + 0.12 * k)
		main.fx.burst("etoile", c.position + Vector3(0, 0.6, 0), 8 + k * 6)
		var tw := decor.create_tween()
		tw.tween_property(c, "rotation:x", 0.07, 0.05)
		tw.tween_property(c, "rotation:x", 0.0, 0.12)
		await main._wait(0.30)
	main.player.avatar.hold_tool("")
	Jeu.wear("pioche")
	_take(id)
	_dim(id)
	var n := 1 + int(absi(hash("%s|%d" % [id, Clock.tour])) % 3 == 0)
	for k in n:
		main.pickups.let_fall("eclat_soleil", c.position + Vector3(0, 0.7, 0), c.position, main.player.global_position, k, n)
	Jeu.stat("eclats_ciel", n)
	Jeu.gain(2)
	main._free()
	main.refresh_action()


func _drops_today() -> void:
	## Là où l'arc-en-ciel touche terre, il laisse quelques gouttes à chaque tour.
	var c := Vector2(main.data.layout.lieux.cendre[0], main.data.layout.lieux.cendre[1])
	for k in GOUTTES:
		var id := "g%d" % k
		if _taken(id) or _drops.has(id):
			continue
		var p := c + Vector2.from_angle(2.6 + k * 0.95) * (3.0 + 0.7 * (k % 2))
		p = Vector2(main.walk.nearest_free(p))
		var n := _float("goutte_arc", p, 0.42, 4.4)
		_drops[id] = [n, _put(Interactable.make("goutte", main.world.ground_pos(p.x, p.y), 1.2, "Recueillir", "goutte", {"id": id}, 1))]


func _float(item: String, p: Vector2, up: float, s: float) -> Node3D:
	var n := Node3D.new()
	n.position = main.world.ground_pos(p.x, p.y) + Vector3(0, up, 0)
	n.set_meta("y", n.position.y)
	var mi := Modeles.show(item, Modeles.objet({"lueur_jour": 0.9, "lueur_force": 1.1}))
	mi.scale = Vector3.ONE * s
	n.add_child(mi)
	decor.add_child(n)
	var ring := Pickups.ring(main.world.ground_pos(p.x, p.y), main.world.data.normal(p.x, p.y))
	decor.add_child(ring)
	n.tree_exited.connect(ring.queue_free)
	return n


func _drop(i: Interactable) -> void:
	_catch(i, _drops, "goutte_arc", "gouttes_ciel")


func _threads_tonight() -> void:
	## La nuit, les étoiles filantes laissent pendre des fils de lumière un peu partout.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fils|%d|%d" % [int(Jeu.state.world.graine), Clock.tour])
	var spots: Array = [Vector2(6, 17), Vector2(-9, 4), Vector2(-31, 14), Vector2(-41, 9), Vector2(30, 16), Vector2(42, 12), Vector2(5, -31), Vector2(-6, -32), Vector2(9, -25), Vector2(4, 37), Vector2(-34, 20), Vector2(28, 8)]
	for k in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var tmp: Vector2 = spots[k]
		spots[k] = spots[j]
		spots[j] = tmp
	# il passe avant l'insecte, le caillou ou la porte qui se trouverait juste dessous : au matin, il n'est plus là
	for k in FILS:
		var id := "f%d" % k
		if _taken(id):
			continue
		var p := Vector2(main.walk.nearest_free(spots[k] + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0))))
		_threads[id] = [_float("fil_lumiere", p, 0.34, 6.6), _put(Interactable.make("fil", main.world.ground_pos(p.x, p.y), 1.25, "Attraper", "etoile", {"id": id}, 3))]
	if not _threads.is_empty():
		main.hud.toast("Des fils de lumière descendent du ciel", Db.icon("fil_lumiere"))


func _lose(k: String) -> void:
	_threads[k][0].queue_free()
	_remove(_threads[k][1])
	_threads.erase(k)


func _thread(i: Interactable) -> void:
	_catch(i, _threads, "fil_lumiere", "fils_ciel")


func _catch(i: Interactable, from: Dictionary, item: String, stat: String) -> void:
	var id: String = i.data.id
	if not from.has(id):
		return
	var n: Node3D = from[id][0]
	from.erase(id)
	_remove(i)
	_take(id)
	main.player.face_toward(n.position)
	main.player.avatar.play_action("pickup")
	Son.play("cristal", -6.0, 1.4)
	main.fx.burst("etoile", n.position, 14)
	n.queue_free()
	Jeu.add_item(item, 1)
	Jeu.stat(stat)
	Jeu.gain(3)
	main.refresh_action()


# --- les trois soleils -----------------------------------------------------------------------------------------------------------------------

func _sun(i: Interactable) -> void:
	var id: String = i.data.id
	match id:
		"soleil_1":
			var got := Jeu.total("coton_nuage")
			if got < COTON:
				main._narrate(["Un petit soleil dort en boule. Son bonnet lui tombe sur les yeux.", "Son oreiller est tout plat. À chaque ronflement, il se cogne le menton.", "Avec %d cotons de nuage, on pourrait le regonfler. Tu en as %d. Les cotonniers du bois se secouent, comme les pommiers." % [COTON, got]])
			else:
				main._ask("Son oreiller est tout plat. Tu le regonfles avec %d cotons de nuage ?" % COTON, [{"t": "Oui, tout doucement"}, {"t": "Pas maintenant"}], func(k: int) -> void:
					if k == 0 and Jeu.use("coton_nuage", COTON):
						await _wake(id, ["L'oreiller gonfle. Le petit soleil soupire, s'étire… et ouvre un œil.", "« Déjà demain ? » Il s'appelle Grasse Matinée."]))
		"soleil_2":
			var got := Jeu.total("goutte_arc")
			if got < COULEURS:
				main._narrate(["Un petit soleil dort au milieu du lac, tout pâle. On dirait qu'il a déteint.", "Il marmonne dans son sommeil : « … du rouge… un peu de bleu… »", "Il lui faudrait %d gouttes d'arc-en-ciel. Tu en as %d. On dit que l'arc-en-ciel en laisse tomber là où il touche terre, au bout du pont de couleurs." % [COULEURS, got]])
			else:
				main._ask("Il est tout pâle. Tu lui donnes %d gouttes d'arc-en-ciel ?" % COULEURS, [{"t": "Oui, une par une"}, {"t": "Pas maintenant"}], func(k: int) -> void:
					if k == 0 and Jeu.use("goutte_arc", COULEURS):
						await _wake(id, ["Le rouge revient aux joues, le doré au front. Il renifle. Il a faim.", "« C'est l'heure du goûter ? » Il s'appelle Petit Goûter."]))
		"soleil_3":
			var n := _seen_gestures.size()
			main._narrate(["Un petit soleil dort en haut de la colline, un œil à moitié ouvert. Il fait semblant.", "Il voudrait bien se lever, mais il s'ennuie. Fais-le rire : %d gestes différents devant lui, avec le bouton du sourire.%s" % [GESTES, " Il en a déjà vu %d." % n if n > 0 else ""]])


func gesture_done(k: String) -> void:
	## Le joueur vient de faire un geste : Veilleuse regarde peut-être.
	if not is_instance_valid(decor) or up("soleil_3") or _busy:
		return
	var c: Array = main.data.layout.lieux.soleil_3
	if main.player.pos2().distance_to(Vector2(c[0], c[1])) > 4.6:
		return
	_seen_gestures[k] = true
	var n := _seen_gestures.size()
	Son.play("rire", -7.0, 1.3)
	main.fx.burst("etoile", decor.suns.soleil_3.node.position + Vector3(0, 0.7, 0), 6 + n * 5)
	if n < GESTES:
		main.hud.toast("Il a gloussé ! Encore %d geste%s différent%s" % [GESTES - n, "s" if GESTES - n > 1 else "", "s" if GESTES - n > 1 else ""], Style.icon("joie"))
		return
	await main._wait(1.0)
	_wake("soleil_3", ["Il pouffe, il se tient les rayons, il n'en peut plus. Voilà, il est debout.", "« Encore ! » Il s'appelle Veilleuse, et il ne dormait pas du tout."])


func _wake(id: String, lines: Array) -> void:
	## Le réveil : la caméra regarde, le soleil monte, le pays se réchauffe.
	if up(id) or not is_instance_valid(decor):
		return
	_busy = true
	while main.mode == Main.Mode.DIALOGUE:
		await main.get_tree().process_frame
	main._busy = true
	main.player.locked = true
	Jeu.stat("reveil_" + id)
	for i in _acts.duplicate():
		if i.kind == "soleil" and i.data.id == id:
			_remove(i)
	var s: Dictionary = decor.suns[id]
	var at: Vector3 = s.base
	main.player.face_toward(at)
	main.hud.set_visible_hud(false)
	main.cam.set_shot(at + Vector3(2.6, 1.3, 5.2), at + Vector3(0, 0.5, 0), 42.0)
	await main._wait(0.8)
	Son.play("soleil_leve", -3.0)
	var warm := _warmth() - 0.18
	decor.wake(id)
	for k in 5:
		main.fx.burst("etoile", s.node.position + Vector3(0, 0.3, 0), 12)
		await main._wait(0.35)
	main.cam.set_shot(at + Vector3(4.2, 2.6, 9.6), at + Vector3(0, 4.4, 0), 50.0)
	decor.create_tween().tween_method(decor.dawn, warm, _warmth(), 3.0)
	await main._wait(3.2)
	main.player.avatar.set_expression("rieur", 3.0)
	main.player.avatar.play_action("happy")
	Jeu.stat("soleils_ciel")
	Jeu.gain(70)
	Jeu.earn(600)
	main.save()
	main.cam.clear_shot()
	main.hud.set_visible_hud(true)
	main._free()
	_busy = false
	main._narrate(lines, func(_k: int) -> void:
		main.news.push("%s est debout" % NOMS[id], Style.icon("etoile"), [[Style.icon("songe"), "+ 600 piécettes"], [null, "Plus que %d petit%s soleil%s à réveiller" % [3 - awake(), "s" if awake() < 2 else "", "s" if awake() < 2 else ""] if awake() < 3 else "Les trois petits soleils brillent. Le Grand Soleil a bougé dans son sommeil."]], Color("#ffd36b"), 5.0)
		main._refresh_goal())


# --- le Grand Soleil ------------------------------------------------------------------------------------------------------------------------

func _heart() -> void:
	if awake() < 3:
		main._narrate(["Un soleil immense dort au milieu de la place, les joues tièdes.", "Il ne se lèvera pas seul. Trois petits soleils dorment encore : dans le bois à l'ouest, sur le lac à l'est, et en haut de la colline au nord." if awake() == 0 else "Il ne se lèvera pas seul. Il manque encore %d petit%s soleil%s." % [3 - awake(), "s" if awake() < 2 else "", "s" if awake() < 2 else ""]])
		return
	Son.play("ui_ouvrir", -5.0)
	main._open_panel(OffrandePanel.new(self))


func give(id: String) -> int:
	## Donne au Grand Soleil tout ce que l'on a de cette ressource, dans la limite de ce qu'il lui manque.
	var n := mini(Jeu.total(id), int(OFFRANDE[id]) - given(id))
	if n <= 0 or not Jeu.use(id, n):
		return 0
	Jeu.stat("don_" + id, n)
	Jeu.gain(4)
	main.save()
	return n


func ceremony() -> void:
	## Tout est réuni : le Grand Soleil se lève.
	if lit() or not offering_done() or _busy:
		return
	_busy = true
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await main.get_tree().process_frame
	Jeu.stat("grand_soleil")
	main._busy = true
	main.player.locked = true
	main.hud.set_visible_hud(false)
	for i in _acts.duplicate():
		if i.kind == "coeur":
			_remove(i)
	var c: Vector3 = decor.heart.base
	main.player.teleport(Vector2(c.x + 0.6, c.z + 5.4), Vector2(0, -1))
	Son.music("", 1.0)
	main.cam.set_shot(c + Vector3(3.4, 1.2, 8.6), c + Vector3(0, 0.4, 0), 44.0)
	await main._wait(1.2)
	# les offrandes montent en spirale
	var things: Array[Node3D] = []
	var k := 0
	for id: String in OFFRANDE:
		for j in 3:
			var mi := Modeles.show(id, Modeles.objet({"lueur_jour": 1.0}))
			mi.scale = Vector3.ONE * 2.2
			decor.add_child(mi)
			things.append(mi)
			k += 1
	var turn := decor.create_tween()
	turn.tween_method(func(t: float) -> void:
		for j in things.size():
			var a := j * TAU / things.size() + t * 7.0
			var r := lerpf(4.6, 0.2, smoothstep(0.25, 1.0, t))
			things[j].position = c + Vector3(cos(a) * r, -1.2 + t * 2.6 + sin(a * 2.0) * 0.3 * (1.0 - t), sin(a) * r)
			things[j].rotation.y = a * 2.0, 0.0, 1.0, 5.0)
	Son.play("soleil_leve", -4.0, 0.8)
	await turn.finished
	for m in things:
		m.queue_free()
	Son.play("grand_soleil", 0.0)
	main.fx.burst("etoile", c, 60)
	Settings.vibrate(120)
	decor.wake_heart()
	decor.create_tween().tween_method(decor.dawn, 0.54, 1.0, 4.5)
	main.cam.set_shot(c + Vector3(5.6, 3.6, 13.5), c + Vector3(0, 3.0, 0), 50.0)
	for j in 8:
		main.fx.burst("etoile", c + Vector3(randf_range(-2, 2), 1.0 + j * 0.5, randf_range(-1, 1)), 18)
		await main._wait(0.45)
	main.player.avatar.set_expression("rieur", 5.0)
	main.player.avatar.play_action("happy")
	main.cam.set_shot(c + Vector3(-20, 15, 34), c + Vector3(0, 2.0, -6), 54.0)
	await main._wait(4.2)
	main.cam.clear_shot()
	Jeu.gain(300)
	Jeu.earn(5000)
	Jeu.add_item("trone_soleil", 1, true)
	Jeu.add_item("graine_lumiere", 1, true)
	main.save()
	main.hud.set_visible_hud(true)
	main._free()
	_busy = false
	main._narrate(["Le Grand Soleil bâille si fort que trois nuages s'envolent. Puis il te regarde.", "« J'ai rêvé d'une petite île, tout en bas, où quelqu'un ramassait des branches. C'était toi. »", "Il souffle dans tes mains une graine tiède. « Plante-la chez toi. Il y fera toujours un peu matin. »"], func(_k: int) -> void:
		main.news.push("Le Grand Soleil est levé", Style.icon("etoile"), [[Style.icon("songe"), "+ 5 000 piécettes"], [Db.icon("graine_lumiere"), "Une graine de lumière, à planter sur ton île"], [Db.icon("trone_soleil"), "Le Trône du Grand Soleil"]], Color("#ffd36b"), 7.0)
		main._refresh_goal())


# --- s'amuser, chercher ----------------------------------------------------------------------------------------------------------------------

func _bounce(i: Interactable) -> void:
	## Le gros coussin : un bond immense, deux tours sur soi-même, et vue sur tout le pays.
	if main._busy:
		return
	main._busy = true
	main.player.locked = true
	var at := i.pos + Vector3(0, 0.72, 0)
	var from := main.player.global_position
	main.player.avatar.play_action("jump")
	var tw := main.create_tween()
	tw.tween_method(func(t: float) -> void: main.player.global_position = from.lerp(at, t) + Vector3(0, sin(t * PI) * 0.7, 0), 0.0, 1.0, 0.45)
	await tw.finished
	for hop: Array in [[1.6, 0.75], [3.2, 1.05], [6.4, 1.55]]:
		Son.play("rebond", -4.0, 1.25 - 0.12 * float(hop[0]) / 2.0)
		main.player.avatar.play_action("jump")
		var sq := decor.create_tween()
		sq.tween_property(decor.cushion, "scale", Vector3(1.42, 0.90, 1.42), 0.10)
		sq.tween_property(decor.cushion, "scale", Vector3.ONE * 1.25, 0.30).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		var up := main.create_tween()
		up.tween_method(func(t: float) -> void:
			main.player.global_position = at + Vector3(0, sin(t * PI) * float(hop[0]), 0)
			main.player.avatar.rotation.y = t * TAU * (1.0 if hop[0] < 3.0 else 2.0), 0.0, 1.0, hop[1])
		if hop[0] > 6.0:
			main.player.avatar.set_expression("rieur", 2.0)
			main.fx.burst("etoile", at, 24)
		await up.finished
	main.player.avatar.rotation.y = 0.0
	var p := Vector2(main.walk.nearest_free(Vector2(i.pos.x + 0.3, i.pos.z + 2.0)))
	var down := main.create_tween()
	var land := main.world.ground_pos(p.x, p.y)
	down.tween_method(func(t: float) -> void: main.player.global_position = at.lerp(land, t) + Vector3(0, sin(t * PI) * 0.8, 0), 0.0, 1.0, 0.5)
	await down.finished
	main.player.teleport(p, Vector2(0, 1))
	Jeu.stat("bonds_ciel")
	if CielDecor.night() and _stat("ilot_oublie") == 0:
		main.hud.hint("De là-haut, tu as cru voir des marches briller, au nord-ouest", 5.0)
	main._free()
	main.refresh_action()


func _read() -> void:
	Son.play("ui_ouvrir", -6.0)
	Jeu.stat("pierre_ciel")
	main._open_panel(LecturePanel.new("La pierre du ciel", "Ceux d'en haut ont écrit ceci, avant de s'endormir :\n\nLe premier Rêveur a rêvé la terre, puis il a levé la tête, et il a rêvé le reste.\nIl y mit un Grand Soleil, et trois petits pour lui tenir compagnie.\nQuand plus personne ne leva la tête, les soleils s'endormirent, l'un après l'autre.\n\nAu dos, d'une autre écriture :\n\nLa Grande Dormeuse fait le tour du monde pour retrouver son petit. Il s'est caché, et il a gagné.\nLe jour, il n'y a rien à voir. La nuit, depuis le bois, regarde vers le nord : le vide a des marches."))
	main._refresh_goal()


func _look_far() -> void:
	## La longue-vue de la colline montre l'îlot oublié : de jour, rien ; de nuit, une lueur.
	if main._busy:
		return
	main._busy = true
	main.player.locked = true
	main.hud.set_visible_hud(false)
	var c: Array = main.data.layout.lieux.nid
	var g := main.world.ground_pos(c[0], c[1])
	await main.voile.close(0.3)
	main.player.visible = false
	main.cam.set_shot(Vector3(-9.6, 8.6, -35.6), g + Vector3(0, 1.0, 0), 13.0)
	main.cam.shot_now()
	await main.voile.open(0.4)
	Jeu.stat("longue_vue_ciel")
	await main._wait(3.6)
	await main.voile.close(0.3)
	main.player.visible = true
	main.cam.clear_shot(true)
	await main.voile.open(0.3)
	main.hud.set_visible_hud(true)
	main._free()
	main._narrate(["Un îlot, tout seul, avec un petit nid de laine. Et quelque chose bouge dedans.", "Des marches de brume partent du bois, à l'ouest. On les devine à peine."] if CielDecor.night() else ["Un îlot, là-bas, au nord-ouest. Aucun pont n'y mène.", "On dirait qu'il attend la nuit pour montrer quelque chose."])


func _nest() -> void:
	## Le petit de la grande baleine. Il joue à cache-cache : il faut le retrouver trois fois avant qu'il se laisse approcher.
	if _busy or Jeu.flag("baleineau") or not is_instance_valid(decor.baby):
		return
	main.player.face_toward(decor.baby.position)
	_hide += 1
	Son.play("petite_baleine", -2.0, 0.94 + 0.06 * _hide)
	main.fx.burst("etoile", decor.baby.position, 14)
	if _hide >= 4:
		await _befriend()
		return
	main.player.avatar.play_action("surprise")
	main.hud.toast(["", "Un tout petit baleineau ! Il a filé se cacher", "Trouvé ! Il en redemande", "Encore ! Cette fois, il n'est pas allé bien loin"][_hide], Style.icon("joie"))
	# il plonge dans le coton, et ressort ailleurs sur l'îlot
	var c := Vector2(main.data.layout.lieux.nid[0], main.data.layout.lieux.nid[1])
	var from: Vector3 = decor.baby.position
	var best := Vector2.INF
	for k in 12:
		var q := c + Vector2.from_angle(_hide * 2.4 + k * 0.52) * (2.5 - 0.1 * k)
		if not main.walk.blocked(q, 0.25) and q.distance_to(Vector2(from.x, from.z)) > 1.6 and main.walk.connected(main.player.pos2(), q):
			best = q
			break
	if best == Vector2.INF:
		best = c
	var to := main.world.ground_pos(best.x, best.y) + Vector3(0, 0.62, 0)
	_calf.enabled = false
	main.refresh_action()
	decor.move_baby(from, to, 1.3)
	await main._wait(1.35)
	if _calf != null:
		_calf.pos = to - Vector3(0, 0.62, 0)
		_calf.label = "Trouvé !"
		_calf.enabled = true


func _befriend() -> void:
	## La grande baleine passe, tout bas : elle a compris. Le petit choisit de rester avec celui qui l'a trouvé.
	_busy = true
	main._busy = true
	main.player.locked = true
	main.hud.set_visible_hud(false)
	var b: Vector3 = decor.baby.position
	var side := Vector3(2.2, 0.9, 3.0)
	main.cam.set_shot(b + side, b + Vector3(0, 0.1, 0), 40.0)
	await main._wait(1.2)
	main.player.avatar.set_expression("rieur", 5.0)
	main.fx.burst("coeur", b + Vector3(0, 0.3, 0), 10)
	Son.play("petite_baleine", 0.0, 1.1)
	await main._wait(1.4)
	main.cam.set_shot(b + Vector3(1.4, 0.5, 4.4), b + Vector3(-1.5, 4.6, -7.0), 52.0)
	decor.call_whale(b + Vector3(0, 7.5, -9.0), 7.0)
	Son.play("chant_baleine", 0.0)
	await main._wait(5.2)
	_remove(_calf)
	_calf = null
	Jeu.set_flag("baleineau")
	Jeu.stat("baleineaux")
	Jeu.gain(150)
	Jeu.add_item("statue_baleine", 1, true)
	main.save()
	main.cam.clear_shot()
	main.hud.set_visible_hud(true)
	main._free()
	_busy = false
	main.pets.open_gift("baleineau", func() -> void:
		if is_instance_valid(decor):
			decor.show_baby(false))


# --- la graine de lumière, sur l'île ------------------------------------------------------------------------------------------------

const AGES := ["pousse_lumiere", "jeune_lumiere", "arbre_lumiere"]


static func tree_of_light() -> String:
	## Numéro de l'arbre de lumière posé sur son île, quel que soit son âge ; « » s'il n'y en a pas.
	for id: String in Jeu.home.poses:
		if Jeu.home.poses[id].i in AGES:
			return id
	return ""


static func age_of_light() -> int:
	## 0 : pas encore plantée ; 1 : une pousse ; 2 : un jeune arbre ; 3 : le grand arbre.
	var best := 0
	for o: Dictionary in Jeu.home.poses.values():
		best = maxi(best, AGES.find(o.i) + 1)
	return best


func at_home() -> void:
	## De retour sur l'île : la graine a germé pendant le voyage, et ce qui est planté a poussé pendant la nuit.
	if Jeu.away() and not Jeu.partner() or Jeu.creative() or Jeu.dream():
		return
	if Jeu.total("graine_lumiere") > 0 and Jeu.use("graine_lumiere", 1):      # le sac plein, elle attend dans la réserve : elle germe aussi
		Jeu.add_item("pousse_lumiere", 1, true)
		main.news.push("La graine a germé dans ta poche", Db.icon("pousse_lumiere"), [[Style.icon("construire"), "Touche « Construire », puis « Décorer »"], [Style.icon("deplacer"), "Pose la pousse dehors, où tu veux : ce sera un grand arbre"]], Color("#ffd36b"), 8.0)
		main.save()
	_grow()


func _grow() -> void:
	## Une nuit, et la pousse devient un jeune arbre ; une autre, et c'est le grand arbre. Celui qui anime l'île s'en occupe.
	var since := int(Guide.store().get("planter_lumiere", -1))
	if since < 0 or Jeu.guest():
		return
	var id := tree_of_light()
	if id == "":
		return
	var o: Dictionary = Jeu.home.poses[id]
	var want := clampi(Clock.tour - since, 0, 2)
	if want <= AGES.find(o.i):
		return
	o.i = AGES[want]
	o["v"] = 0
	if Jeu.visite.is_empty():
		main.outside.refresh(id)
		main.walk.rebuild_area(Vector2(o.x, o.z), 3.0)
		main.fx.burst("etoile", main.world.ground_pos(o.x, o.z) + Vector3(0, 1.0, 0), 24)
	main.news.push("L'arbre de lumière a grandi" if want == 2 else "La pousse de lumière a grandi", Db.icon(AGES[want]), [[null, "La nuit, on le voit de toute l'île." if want == 2 else "Au prochain tour, ce sera un grand arbre : encore %s." % Clock.after()]], Color("#ffd36b"), 5.0)


func renew(_quiet := false) -> void:
	if not Jeu.dream():
		at_home()


# --- ce qu'il reste à faire là-haut ------------------------------------------------------------------------------------------------

static func played_here(id: String) -> bool:
	## Cette quête se joue-t-elle dans le ciel ?
	var k := id.trim_prefix("pas:")
	return id.begins_with("pas:") and Guide.PAS.has(k) and (String(Guide.PAS[k][3]).begins_with("ciel:") or k == "plume_ciel")


static func quest_here() -> String:
	## Là-haut, le rappel suit la quête que l'on a choisie si elle s'y joue, sinon la première qui s'y joue.
	if not Settings.get_v("guide") and Quetes.followed() == "":
		return ""
	for id: String in [Quetes.main_one()] + Quetes.todo():
		if played_here(id):
			return id
	return ""


func goal_text() -> String:
	## Le rappel, en haut de l'écran, quand aucune quête n'occupe déjà la place.
	if awake() < 3:
		return "Un petit soleil dort encore" if awake() == 2 else "%d petits soleils dorment encore" % (3 - awake())
	if not lit():
		var left := OFFRANDE.keys().filter(func(k: String) -> bool: return given(k) < int(OFFRANDE[k]))
		return "Le Grand Soleil attend encore %s" % ", ".join(left.map(func(k: String) -> String: return "%d %s" % [int(OFFRANDE[k]) - given(k), Db.item_name(k).to_lower()]))
	if CielDecor.night() and _stat("ilot_oublie") == 0 and _stat("pierre_ciel") > 0:
		return "La nuit, depuis le bois, le vide a des marches"
	return ""
