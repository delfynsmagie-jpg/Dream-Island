class_name Finale
extends Systeme
## La plus belle nuit : la dernière fête de l'aventure, sous l'arbre de lumière. On envoie les invitations, on dresse le buffet, puis,
## dès 20 h, toute l'île est là : ceux qui, d'habitude, ne quittent jamais leur comptoir, les villageois, et ceux d'en haut.
## Une fois le générique passé, la partie continue, et l'on peut revivre cette nuit quand on veut.

const HEURES := [20.0, 4.0]
const PLATS := 5
const INVITES := 22                  ## personnages montrés à la fois, au plus
const TABLE := "table_luxe"
## ce que chacun a écrit dans le livre d'or
const SIGNATURES := {
	"aubin": "Il y avait trois cailloux et beaucoup de vent. Merci pour tout le reste.", "grisou": "J'ai fermé la boutique pour toi. Ne le dis pas aux clients.",
	"brume": "J'ai signé tout petit, en bas. Mais c'est bien moi.", "neree": "LA MER EST CONTENTE ! MOI AUSSI ! (J'écris comme je parle.)",
	"kaki": "Cette île, je l'ai explorée trois fois. Elle change chaque matin. C'est de la triche.", "quasar": "Pièce unique. À conserver bien à l'abri de l'oubli.",
	"honore": "J'ai goûté à tout. Deux fois. Par respect.", "boreal": "Quelle allure ! L'île, bien sûr. Et toi aussi, un peu.",
	"clapotine": "J'ai dansé, j'ai chanté, j'ai pleuré. Puis dans l'autre sens.", "samare": "Arrivée première à la signature !", "ventose": "Arrivé deuxième. J'avais un lacet.",
	"caramel": "C'EST LA MEILLEURE ÎLE DU MONDE ! J'en ai vu une autre, en photo.", "praline": "J'ai corrigé deux fautes dans ce livre. De rien.", "nimbus": "Je signerai demain. Bonne nui",
	"sorbier": "Une île est un poème où l'on peut marcher.", "colvert": "C'était pas mal. (C'était très bien.)", "eucalypte": "Rien ne presse. J'ai mis une heure à signer.",
	"truffe": "Enfin une fête à ma hauteur.", "sirius": "Je savais que tu y arriverais. Je l'avais lu dans une flaque.", "biscotte": "Reprends un biscuit. Et reviens me voir.",
	"celestine": "J'ai cousu une étoile dans ta poche. Cherche bien.", "aurore": "Merci d'avoir réveillé le matin. Tout doucement.", "lyra": "J'ai recompté les étoiles, ce soir. Il y en avait une de plus.",
	"cendre": "J'ai ri si fort que j'ai rallumé les bougies !", "azur": "Huit cents ans, et voilà ma plus belle nuit.",
	"escarbille": "J'ai laissé refroidir la forge pour venir. Ça n'arrive jamais. Voilà.", "gresil": "Hrmf. J'ai signé avec mes moufles. C'est bien moi quand même.",
}
const AUTRE := "Une nuit comme celle-là, ça ne rentre pas dans une valise. Alors je reste."
const REPONSES := [
	["grisou", "J'y serai", "Une fête ? Avec un buffet ?\n\nJe ferme la boutique tout de suite. Enfin non, pas tout de suite. Enfin, si.\n\nGrisou"],
	["quasar", "Réponse officielle", "Je viendrai.\n\nJ'apporterai mon carnet, pour noter à quoi ressemble une île heureuse. Le musée n'a encore rien là-dessus.\n\nQuasar"],
	["azur", "Une lettre tombée du ciel", "Je n'ai pas quitté mon nuage depuis huit cents ans.\n\nGarde-moi une part de gâteau. Une grande. Je suis un grand dragon.\n\nAzur"],
]

var ui: GeneriqueUI
var playing := false

var _cast := {}                      ## habitant -> HabitantRig
var _set: Node3D                     ## tout le décor de la scène
var _sky: CielDecor                  ## prête ses modèles : la baleine, les petits soleils
var _whale: Node3D
var _suns: Array[Node3D] = []
var _tree := ""
var _c := Vector3.ZERO               ## au pied de l'arbre
var _f := Vector3(0, 0, 1)           ## de l'arbre vers la caméra
var _s := Vector3(1, 0, 0)
var _k := 1.0                        ## on se rapproche quand la place manque
var _shot := []                      ## [départ, arrivée, depuis, durée]
var _t := 0.0
var _next := 1e9                     ## prochaine fusée
var _hidden: Array = []
var _put_by: Array = []              ## objets rangés le temps de la scène, parce qu'ils passeraient devant l'objectif


# --- où l'on en est ----------------------------------------------------------------------------------------------------------------

static func _stat(k: String) -> int:
	return int(Jeu.state.stats.get(k, 0))


static func invited() -> bool:
	return _stat("invitations") > 0 or Jeu.creative()


static func lived() -> bool:
	return _stat("grande_nuit") > 0


static func dishes() -> Array:
	## Les plats déjà posés sur la table du buffet.
	return Db.items.keys().filter(func(i: String) -> bool: return Db.items[i].type == "plat" and _stat("table_" + i) > 0)


static func spare() -> Array:
	## Les plats que l'on a et qui manquent encore au buffet, les plus simples d'abord.
	var l := Db.items.keys().filter(func(i: String) -> bool: return Db.items[i].type == "plat" and Jeu.total(i) > 0 and _stat("table_" + i) == 0)
	l.sort_custom(func(a: String, b: String) -> bool: return int(Db.items[a].valeur) < int(Db.items[b].valeur))
	return l


static func ready_() -> bool:
	return invited() and (dishes().size() >= PLATS or Jeu.creative())


static func tonight() -> bool:
	return Clock.is_between(HEURES[0], HEURES[1])


static func guests() -> Array:
	## Tous ceux que l'on connaît : Aubin, les marchands, les villageois, et ceux d'en haut.
	var out := ["aubin"]
	for w: String in Habitants.order() + Residents.settled() + ["celestine"] + Celestes.RARES:
		if w not in out and Db.habitants.has(w) and (Residents.is_one(w) and not Celestes.is_one(w) or Celestes.is_one(w) or Jeu.flag("rencontre_" + w)):
			out.append(w)
	return out


# --- sous l'arbre --------------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"grande_nuit":
			main.player.face_toward(i.pos)
			if Jeu.away() and not Jeu.partner():
				main._narrate(["Un arbre de lumière. Il fredonne tout bas, dans une langue d'étoile."])
				return true
			Son.play("ui_ouvrir", -5.0)
			main._open_panel(FinalePanel.new(self))
			return true
		"livre_or":
			Son.play("ui_ouvrir", -6.0)
			main._open_panel(LecturePanel.new("Le livre d'or", signatures()))
			return true
	return false


static func signatures() -> String:
	var out := PackedStringArray()
	for w: String in guests():
		out.append("%s\n— %s" % [SIGNATURES.get(w, AUTRE), Db.habitants[w].nom])
	return "\n\n".join(out)


func invite() -> void:
	## Une lettre pour chacun, et trois réponses dans la boîte.
	if _stat("invitations") > 0:
		return
	Jeu.stat("invitations")
	Jeu.gain(40)
	Son.play("cadeau", -3.0)
	for r: Array in REPONSES:
		Courrier.deliver(r[0], r[1], r[2])
	main.save()


func serve() -> String:
	## Pose sur la table un plat que l'on n'y a pas encore mis. Rend son nom, « » si l'on n'en a pas.
	var l := spare()
	if l.is_empty() or dishes().size() >= PLATS or not Jeu.use(l[0], 1):
		return ""
	Jeu.stat("table_" + String(l[0]))
	Jeu.gain(15)
	main.save()
	return l[0]


# --- la fête ---------------------------------------------------------------------------------------------------------------------------

func start(tree := "") -> void:
	if playing:
		return
	playing = true
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await get_tree().process_frame
	_tree = tree if tree != "" else Nuages.tree_of_light()
	if main.inside or _tree == "" or not Jeu.monde.poses.has(_tree):
		playing = false
		return
	var first := not lived()
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.pending = null
	main.wheels.step_off()
	main.hud.set_visible_hud(false)
	Clock.running = false
	Son.music("", 1.2)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(1.0)
	await _prepare()
	await _scenes(first)
	await main.voile.close(1.1)
	_strike()
	if first:
		_gifts()
	Jeu.stat("grande_nuit")
	main.save()
	await main._frames(3)
	await main.voile.open(1.0)
	main._free()
	main._start_controls()
	main.refresh_action()
	playing = false
	if first:
		main.news.push("Ton nuage à toi", Style.icon("nuage"), [[Style.icon("cadeau"), "Un cadeau du Grand Soleil"], [Style.icon("roller"), "Touche le bouton du véhicule pour monter dessus : il passe même au-dessus de l'eau"]], Color("#ffd36b"), 9.0)
		main.news.push("L'histoire est finie, l'île continue", Style.icon("etoile"), [[null, "Demain, il y aura encore des poissons, des fleurs et des gens à qui dire bonjour."]], Color("#c3aef5"), 7.0)


func _gifts() -> void:
	Vehicules.store().a["nuage"] = 0
	Vehicules.store().choix = "nuage"
	Jeu.exploit.emit("v", "nuage", 0)
	Jeu.stat("vehicules")
	Jeu.gain(400)
	Jeu.earn(10000)
	for w: String in guests():
		if Jeu.flag("rencontre_" + w):
			Jeu.add_friendship(w, 10)


func _prepare() -> void:
	## Pendant que le voile est fermé : la place se vide, le décor arrive, chacun prend la sienne.
	_t = 0.0
	_sky_was = Saison.force_meteo
	Saison.force_meteo = "soleil"
	main.scene_hour = 22.6
	await Modeles.fetch([], ["res://assets/models/nuages.glb", Son.path_of("musique_finale")], Callable())
	for w: String in main.folk.all:
		var v: Villager = main.folk.all[w]
		_hidden.append([v, v.visible])
		v.visible = false
		v.set_process(false)
	for p: Dictionary in Compagnons.all():
		pass
	var o: Dictionary = Jeu.monde.poses[_tree]
	_c = main.world.ground_pos(float(o.x), float(o.z))
	_look_for_room()
	_set = Node3D.new()
	main.world.add_child(_set)
	_seat_everyone()
	_table()
	_heavens()
	var pl := main.player
	var at := _c + _f * 2.5 - _s * 0.35
	pl.teleport(Vector2(at.x, at.z), Vector2(_f.x, _f.z))
	pl.avatar.play_loop("idle", 0.0)
	ui = GeneriqueUI.new()
	main.layer.add_child(ui)
	main.cam.pilot = _camera
	await main._frames(4)


var _sky_was := ""


func _look_for_room() -> void:
	## Le côté d'où l'arbre se voit le mieux : on essaie les points de vue de la scène tout autour, et l'on garde celui où le moins de
	## murs et de feuillages passent devant. Au besoin, tout se joue d'un peu plus près.
	var least := 1e9
	for near: float in [1.0, 0.8, 0.62]:
		for n in 16:
			var turn := wrapf(n * TAU / 16.0, -PI, PI)
			var f := Vector3(0, 0, 1).rotated(Vector3.UP, turn)
			var s := Vector3(f.z, 0, -f.x)
			var cost := absf(turn) * 0.8 + (1.0 - near) * 9.0
			for d: Array in [[-3.0, 6.4, 15.5], [1.2, 3.4, 9.6], [-4.4, 1.5, 4.6], [4.6, 1.7, 4.2], [1.6, 1.0, 8.4], [2.6, 2.6, 8.6]]:
				var eye := _c + (s * float(d[0]) + f * float(d[2])) * near + Vector3(0, d[1], 0)
				for x: float in [0.0, -3.4, 3.4]:
					cost += _walls(eye, _c + s * x + Vector3(0, 1.4, 0)) * (3.0 if x == 0.0 else 1.6)
				if d[1] < 3.0:
					cost += main.cam.sight(eye, _c + f * 1.2 + Vector3(0, 1.0, 0)) * 1.2
			for spot: Vector3 in [_c + f * 2.4, _c + f * 2.4 + s * 2.6, _c - f * 2.6, _c + s * 3.0, _c - s * 3.0]:
				cost += 0.0 if _free_at(spot) else 2.0
			if cost < least:
				least = cost
				_f = f
				_k = near
	_s = Vector3(_f.z, 0, -_f.x)


func _walls(eye: Vector3, at: Vector3, wide := 0.35) -> int:
	## Combien de pas du regard passent à travers un bâtiment, sur douze.
	var all := main.batiments.along(eye, at, 0.5)
	var n := 0
	if not all.is_empty():
		for k in 12:
			var q := eye.lerp(at, k / 13.0)
			if all.any(func(s: Dictionary) -> bool: return Batiments.holds(s, q, wide, 0.2)):
				n += 1
	return n


func _clear(eye: Vector3, at: Vector3) -> Vector3:
	## Ce point de vue, rapproché tant qu'un mur le bouche ou qu'un toit tout proche mange un bord de l'image.
	for t: float in [1.0, 0.88, 0.76, 0.64, 0.52, 0.42]:
		var q := at.lerp(eye, t)
		if _walls(q, at, 0.25) == 0 and (t < 0.6 or not _edges(q, at)):
			return q
	return eye


func _edges(eye: Vector3, at: Vector3) -> bool:
	## Y a-t-il un bâtiment juste devant la caméra, sur les côtés ?
	var d := (at - eye).normalized()
	for turn: float in [-0.62, -0.42, 0.42, 0.62]:
		var way := d.rotated(Vector3.UP, turn)
		var all := main.batiments.along(eye, eye + way * 4.0, 0.5)
		for k in 9 if not all.is_empty() else 0:
			var q := eye + way * (0.4 + 0.45 * k)
			if all.any(func(s: Dictionary) -> bool: return Batiments.holds(s, q, 0.15, 0.1)):
				return true
	return false


func _seat_everyone() -> void:
	## Trois demi-cercles derrière l'arbre, ouverts vers la caméra. Aubin est devant, à côté du joueur.
	var list := guests().slice(0, INVITES)
	var spots: Array[Vector3] = []
	for ring: Array in [[2.7, 9, 2.25], [4.0, 12, 2.15], [5.3, 14, 1.9], [6.6, 14, 1.7]]:
		for n in int(ring[1]):
			var a := lerpf(-float(ring[2]), float(ring[2]), (n + 0.5) / float(ring[1]))
			var p := _c + (-_f).rotated(Vector3.UP, a) * float(ring[0])
			if _free_at(p) and spots.all(func(q: Vector3) -> bool: return q.distance_to(p) > 0.95):
				spots.append(Vector3(p.x, main.walk.height(p.x, p.z), p.z))
	for k in list.size():
		var who: String = list[k]
		var p := _c + _f * 2.35 + _s * 0.75
		if who != "aubin":
			if spots.is_empty():
				break
			# d'abord les premiers rangs, en passant d'un côté à l'autre
			p = spots.pop_at(0 if k % 2 == 1 or spots.size() < 6 else mini(spots.size() - 1, 8 - (k % 8)))
		p.y = main.walk.height(p.x, p.z)
		var rig := HabitantRig.new()
		_set.add_child(rig)
		rig.build(Db.habitants[who])
		rig.dress(Themes.look(Saison.of(), main.deco.theme))
		rig.position = p
		var to := _c + _f * 5.0 - p
		rig.rotation.y = atan2(to.x, to.z)
		rig.play_loop("idle", 0.0)
		rig.anim.seek(fposmod(k * 0.37, 1.0), true)
		rig.set_expression("content")
		if k > 9:
			for mi: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cast[who] = rig


func _free_at(p: Vector3) -> bool:
	return main.walk.ground_ok(p.x, p.z) and not main.walk.blocked(Vector2(p.x, p.z), 0.24) and absf(main.walk.height(p.x, p.z) - _c.y) < 1.2


func _table() -> void:
	## Le buffet, sur le côté, avec les plats que l'on a vraiment apportés.
	var p := _c + _s * 2.75 + _f * 2.2
	if not _free_at(p):
		p = _c - _s * 2.75 + _f * 2.2
	if not _free_at(p):
		return
	p.y = main.walk.height(p.x, p.z)
	var n := Node3D.new()
	_set.add_child(n)
	n.position = p
	n.rotation.y = atan2(_f.x, _f.z)
	var t := MeshInstance3D.new()
	t.mesh = Modeles.item(TABLE)
	t.material_override = Modeles.tinted(TABLE, 0)
	n.add_child(t)
	var l := dishes()
	for k in mini(l.size(), 7):
		var mi := Modeles.show(l[k])
		var a := k * TAU / maxf(l.size(), 1.0)
		mi.scale = Vector3.ONE * 1.25
		mi.position = Vector3(sin(a) * 0.29, 0.47 - mi.mesh.get_aabb().position.y * 1.25, cos(a) * 0.29) if l.size() > 1 else Vector3(0, 0.47, 0)
		n.add_child(mi)


func _heavens() -> void:
	## Deux aurores au loin, la grande baleine, et les trois petits soleils descendus pour l'occasion.
	_sky = CielDecor.new()
	_sky.set_process(false)
	_set.add_child(_sky)
	for k in 2:
		var veil := MeshInstance3D.new()
		veil.mesh = CielDecor._ribbon(150.0, 34.0)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/voile_aurore.gdshader")
		m.set_shader_parameter("phase", k * 2.7)
		if k == 1:
			m.set_shader_parameter("bas", Color("#7fd8ff"))
			m.set_shader_parameter("haut", Color("#ff9ad8"))
		veil.material_override = m
		veil.position = _c - _f * (84.0 + k * 14.0) + _s * (-16.0 + k * 30.0) + Vector3(0, 12.0 + k * 7.0, 0)
		veil.rotation.y = atan2(_f.x, _f.z)
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veil.extra_cull_margin = 12.0
		_sky.add_child(veil)
	_whale = Node3D.new()
	_whale.visible = false
	_sky.add_child(_whale)
	var w := _sky.place("baleine", Vector3.ZERO, 0.0, 1.0, _whale)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.extra_cull_margin = 3.0
	for k in Nuages.awake():
		var n := Node3D.new()
		n.position = _c + [_s * -3.6 + Vector3(0, 4.6, 0), _s * 3.7 + Vector3(0, 5.0, 0), _f * -1.4 + Vector3(0, 6.5, 0)][k]
		n.rotation.y = atan2(_f.x, _f.z)
		n.scale = Vector3.ONE * 0.72
		_sky.add_child(n)
		_sky.place("soleil_rit", Vector3.ZERO, 0.0, 1.15, n)
		n.set_meta("rayons", _sky.place("rayons", Vector3(0, 0, -0.12), 0.0, 1.25, n))
		n.set_meta("y", n.position.y)
		_suns.append(n)


func _strike() -> void:
	## On range tout : le décor disparaît, chacun retourne à ses affaires.
	main.cam.pilot = Callable()
	main.cam.clear_shot(true)
	main.scene_hour = -1.0
	Saison.force_meteo = _sky_was
	_next = 1e9
	_shot = []
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	if is_instance_valid(_set):
		_set.queue_free()
	_set = null
	_sky = null
	_whale = null
	_suns.clear()
	_cast.clear()
	for h: Array in _hidden:
		if is_instance_valid(h[0]):
			h[0].visible = h[1]
			h[0].set_process(true)
	_hidden.clear()
	for id: String in _put_by:
		if main.outside.store.has(id):
			main.outside.hide_one(id, false)
	_put_by.clear()
	main.player.avatar.stop_action()
	main.player.avatar.play_loop("idle", 0.0)
	Son.music("", 1.5)


func clear() -> void:
	if playing and is_instance_valid(_set):
		_strike()
		playing = false


# --- la mise en scène --------------------------------------------------------------------------------------------------------------------

func _camera(delta: float) -> Array:
	## Chaque plan glisse d'un point de vue à un autre, sans à-coup.
	if _shot.is_empty():
		return [_c + _f * 12.0 * _k + Vector3(0, 5.0, 0), _c + Vector3(0, 2.0, 0), 46.0]
	_shot[2] += delta
	var u := smoothstep(0.0, 1.0, clampf(float(_shot[2]) / float(_shot[3]), 0.0, 1.0))
	var a: Array = _shot[0]
	var b: Array = _shot[1]
	var eye: Vector3 = (a[0] as Vector3).lerp(b[0], u)
	eye.y = maxf(eye.y, main.walk.height(eye.x, eye.z) + 0.45)
	return [eye, (a[1] as Vector3).lerp(b[1], u), lerpf(a[2], b[2], u)]


func _at(side: float, up: float, front: float) -> Vector3:
	## Un point autour de l'arbre : à droite, en haut, vers la caméra.
	return _c + _s * side + _f * front + Vector3(0, up, 0)


func _glide(a: Array, b: Array, secs: float) -> void:
	for v: Array in [a, b]:
		v[0] = _clear(v[0], v[1])
	_shot = [a, b, 0.0, secs]


func _part(eye: Vector3, who: Node3D) -> void:
	## Personne ne se tient entre la caméra et celui qui parle.
	var face := who.global_position
	for r: Node3D in _cast.values() + [main.player]:
		r.visible = r == who or not CameraRig.blocks(r.global_position, eye, [face]) and r.global_position.distance_to(eye) > 1.25


func _hold(secs: float) -> void:
	## Attend, sauf si l'on a touché « Passer ».
	var t := 0.0
	while t < secs and is_instance_valid(ui) and not ui.skipped:
		await get_tree().process_frame
		t += get_process_delta_time()


func _says(who: String, text: String, secs: float, expr := "content") -> void:
	var rig: HabitantRig = _cast.get(who)
	if rig == null or not is_instance_valid(ui) or ui.skipped:
		return
	var p := rig.position
	var out := Vector3(sin(rig.rotation.y), 0, cos(rig.rotation.y))
	var side := Vector3(out.z, 0, -out.x) * (1.0 if (p - _c).dot(_s) < 0.0 else -1.0)
	var high := 0.92 * float(Db.habitants[who].get("echelle", 1.0))
	_glide([p + out * 2.7 + side * 0.9 + Vector3(0, high + 0.35, 0), p + side * 0.10 + Vector3(0, high - 0.05, 0), 36.0], [p + out * 2.4 + side * 0.5 + Vector3(0, high + 0.28, 0), p + side * 0.06 + Vector3(0, high - 0.03, 0), 35.0], secs)
	_part((_shot[0][0] as Vector3).lerp(_shot[1][0], 0.5), rig)
	rig.set_expression(expr)
	rig.play_loop("talk", 0.25)
	rig.set_talking(true)
	Son.babble(Db.habitants[who].voix, clampi(int(text.length() / 3.4), 3, 26))
	ui.say(Db.habitants[who].nom, text, Color(Db.habitants[who].couleur))
	await _hold(secs)
	for r: Node3D in (_cast.values() + [main.player]).filter(func(x: Variant) -> bool: return is_instance_valid(x)):
		r.visible = true
	if is_instance_valid(rig):
		rig.set_talking(false)
		rig.play_loop("idle", 0.3)


func _all(loop: String, expr: String, gap := 0.06) -> void:
	var k := 0
	for w: String in _cast:
		var rig: HabitantRig = _cast[w]
		rig.play_loop(loop if loop != "fete" else ["dance", "clap", "dance"][k % 3], 0.35, 0.94 + 0.04 * (k % 4))
		rig.set_expression(expr)
		k += 1
		if gap > 0.0 and is_instance_valid(ui) and not ui.skipped:
			await _hold(gap)


func _voice() -> String:
	## Un villageois parle au nom de tous ; à défaut, le premier marchand.
	for w: String in _cast:
		if Residents.is_one(w) and not Celestes.is_one(w):
			return w
	return "grisou" if _cast.has("grisou") else (_cast.keys()[-1] if _cast.size() > 1 else "aubin")


func _scenes(first: bool) -> void:
	Son.music("musique_finale", 0.6)
	_glide([_at(-3.0, 6.4, 15.5 * _k), _at(0, 2.7, 0), 48.0], [_at(1.2, 3.4, 9.6 * _k), _at(0, 1.9, 0), 44.0], 8.0)
	main.cam.snap()
	await main.voile.open(1.8)
	ui.title("La plus belle nuit", Mairie.island_name(), 3.6)
	await _hold(4.6)
	ui.say("", "Ils sont tous venus. Même ceux qui ne quittent jamais leur comptoir.", Color("#ffe08a"))
	await _hold(3.8)
	await _says("grisou", "J'ai mis un mot sur ma porte : « Fermé pour cause de bonheur ».", 4.6, "rieur")
	await _says("aubin", "Quand tu es arrivé, il y avait trois cailloux, une tente, et beaucoup de vent.", 5.2)
	await _says("aubin", "Regarde, maintenant.", 2.6, "rieur")
	if not ui.skipped:
		ui.say("", "")
		_glide([_at(-4.4, 1.5, 4.6 * _k), _at(-1.0, 1.1, -0.8), 40.0], [_at(4.6, 1.7, 4.2 * _k), _at(1.2, 1.1, -0.8), 40.0], 7.0)
		await _all("clap", "rieur", 0.05)
		await _hold(4.6)
	var v := _voice()
	if v not in ["grisou", "aubin"]:
		await _says(v, "Et puis, on est bien ici. On est même très bien.", 4.0, "rieur")
	await _says("azur", "En huit cents ans, je n'avais jamais vu une île se réveiller.", 4.8, "content")
	await _says("celestine", "Chut… Écoutez. Là-haut.", 3.0, "surpris")
	if not ui.skipped:
		_all("lookout", "surpris", 0.0)
		main.player.avatar.play_loop("lookout", 0.3)
		main.player.avatar.set_expression("reveur", 9.0)
		ui.say("", "La Grande Dormeuse a ouvert un œil, et elle a fait un détour.", Color("#c3aef5"))
		_whale.visible = true
		_whale.set_meta("t", 0.0)
		Son.play("chant_baleine", 1.0)
		_glide([_at(1.6, 1.0, 8.4 * _k), _at(-3.0, 8.0, -14.0), 58.0], [_at(-0.6, 1.2, 8.8 * _k), _at(4.0, 8.4, -14.0), 58.0], 9.5)
		await _hold(9.5)
	if not ui.skipped:
		ui.say("Aubin", "Alors ? Qu'est-ce qu'on attend ?", Color(Db.habitants.aubin.couleur))
		_next = 0.0
		_all("fete", "rieur", 0.0)
		main.player.avatar.play_loop("dance", 0.3)
		main.player.avatar.set_expression("rieur", 60.0)
		_glide([_at(-2.0, 2.0, 7.4 * _k), _at(0, 1.5, 0), 42.0], [_at(2.6, 2.6, 8.6 * _k), _at(0, 2.2, 0), 46.0], 7.5)
		await _hold(3.4)
		ui.say("", "")
		await _hold(4.1)
	if not ui.skipped:
		ui.roll(credits())
		var long: float = ui.length
		_glide([_at(0, 3.0, 11.0 * _k), _at(0, 3.4, 0), 48.0], [_at(4.0, 17.0, 26.0 * _k), _at(0, 6.0, -8.0), 56.0], long)
		await _hold(long + 0.6)
	if first and is_instance_valid(ui) and not ui.skipped:
		ui.title("Et demain ?", "Demain, il y aura des framboises.", 3.4)
		await _hold(4.2)


func tick(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	if not playing or not is_instance_valid(_set):
		return
	_t += delta
	for k in _suns.size():
		var n := _suns[k]
		n.position.y = float(n.get_meta("y")) + sin(_t * 1.1 + k * 2.1) * 0.22
		(n.get_meta("rayons") as Node3D).rotation.z = _t * 0.3
	if is_instance_valid(_whale) and _whale.visible:
		var u := float(_whale.get_meta("t", 0.0)) + delta / 13.0
		_whale.set_meta("t", u)
		_whale.position = _c - _f * 27.0 + _s * lerpf(-40.0, 44.0, u) + Vector3(0, 12.5 + sin(u * PI) * 2.6, 0)
		_whale.rotation = Vector3(-cos(u * PI) * 0.12, atan2(_s.x, _s.z) - 0.18, 0)
		if u >= 1.0:
			_whale.visible = false
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(0.45, 1.25)
		var p := _c - _f * randf_range(24.0, 40.0) + _s * randf_range(-22.0, 22.0)
		main.town._rocket(Vector3(p.x, _c.y, p.z), randf_range(13.0, 22.0), 1.2)


# --- le générique ------------------------------------------------------------------------------------------------------------------------

static func credits() -> Array:
	## [genre, texte] ; genres : logo, titre, texte, petit, vide.
	var st: Dictionary = Jeu.state.stats
	var n := func(k: String) -> int: return int(st.get(k, 0))
	var out := [["logo", ""], ["vide", ""], ["petit", "Une île rêvée par"], ["titre", String(Jeu.state.name)], ["vide", ""], ["petit", "Avec"]]
	var row := PackedStringArray()
	for w: String in guests():
		if Celestes.is_one(w):
			continue
		row.append(Db.habitants[w].nom)
		if row.size() == 3:
			out.append(["texte", "     ".join(row)])
			row.clear()
	if not row.is_empty():
		out.append(["texte", "     ".join(row)])
	out.append_array([["vide", ""], ["petit", "Tout là-haut"], ["texte", "Célestine     Aurore     Lyra"], ["texte", "Cendre     Azur"], ["texte", "Grasse Matinée     Petit Goûter     Veilleuse"], ["texte", "La Grande Dormeuse     Le Grand Soleil"]])
	var pets := Compagnons.all().map(func(p: Dictionary) -> String: return String(p.get("n", "")))
	pets = pets.filter(func(x: String) -> bool: return x != "")
	if not pets.is_empty():
		out.append_array([["vide", ""], ["petit", "À quatre pattes, ou à peu près"]])
		for k in range(0, pets.size(), 3):
			out.append(["texte", "     ".join(PackedStringArray(pets.slice(k, k + 3)))])
	out.append_array([["vide", ""], ["petit", "En %d jour%s, tu as" % [Jeu.days_here(), "s" if Jeu.days_here() > 1 else ""]]])
	for r: Array in [["steps", "marché %s", 1000.0], ["poissons", "pêché %d poissons", 1.0], ["insectes", "attrapé %d insectes", 1.0], ["recoltes", "récolté %d légumes", 1.0], ["fabriques", "fabriqué %d objets", 1.0], ["gifts", "offert %d cadeaux", 1.0], ["talks", "bavardé %d fois", 1.0], ["danses", "dansé %d fois", 1.0]]:
		var v: int = n.call(r[0])
		if r[0] == "steps":
			out.append(["texte", r[1] % ("%d mètres" % v if v < 2000 else "%d kilomètres" % (v / 1000))])
		elif v > 1:
			out.append(["texte", r[1] % v])
	out.append_array([["vide", ""], ["vide", ""], ["petit", "Merci d'avoir réveillé tout ce petit monde."], ["titre", "Merci d'avoir joué"], ["vide", ""], ["vide", ""]])
	return out
