class_name Feuilleton
extends Finale
## Les histoires entre habitants : une brouille, une fête surprise, un mariage. On les suit étape par étape, comme une quête, et elles
## finissent par une scène à laquelle on assiste. Une seule à la fois, et jamais deux le même jour. Entre les grandes histoires, de petites
## brouilles éclatent de temps en temps entre deux voisins.
##
## L'avancée tient dans des compteurs (Jeu.stat) : « conte_<nom> » compte les étapes faites, « brouille_pas » celles des petites brouilles.
## Dans une partie privée, ils se partagent donc comme tout le reste.

const REPOS := 3                     ## jours entre deux petites brouilles
const NIV_PETITE := 6
const BROUILLE := "brouille"
const PIECES := 250                  ## ce que rapporte une petite brouille réglée
const PUBLIC := {"paix": 5, "surprise": 12, "noces": 16}      ## spectateurs, au plus
const PLACE := {"paix": 2.3, "surprise": 3.2, "noces": 3.8}   ## rayon qu'il faut autour de la scène

var _acts: Array[Interactable] = []
var _things: Array[Node3D] = []
var _mark := ""                      ## l'étape dont les repères sont posés
var _look := 2.0
var _genre := ""
var _pair: Array = []
var _petals := 0.0


# --- où en est l'histoire --------------------------------------------------------------------------------------------------------------

static func mine() -> bool:
	## Ces histoires se vivent chez soi, ou dans une partie que l'on partage. En simple visite, on regarde.
	return not Jeu.creative() and not Jeu.in_town() and (not Jeu.guest() or Jeu.partner())


static func story(id: String) -> Dictionary:
	return _small() if id == BROUILLE else Db.feuilletons.histoires.get(id, {})


static func done_steps(id: String) -> int:
	var st: Dictionary = Jeu.state.stats
	return int(st.get("brouille_pas", 0)) % 3 if id == BROUILLE else int(st.get("conte_" + id, 0))


static func over(id: String) -> bool:
	return id != BROUILLE and done_steps(id) >= (Db.feuilletons.histoires[id].etapes as Array).size()


static func current() -> String:
	## L'histoire en cours, « » s'il n'y en a pas.
	if not mine():
		return ""
	for id: String in Db.feuilletons.histoires:
		if not over(id) and (Jeu.flag("conte_" + id) or done_steps(id) > 0) and _here(Db.feuilletons.histoires[id].qui):
			return id
	return BROUILLE if not _small().is_empty() else ""


static func step(id := "") -> Dictionary:
	if id == "":
		id = current()
	if id == "" or over(id):
		return {}
	var h := story(id)
	return h.etapes[done_steps(id)] if not h.is_empty() else {}


static func _here(who: Array) -> bool:
	return who.all(func(w: String) -> bool: return Habitants.state(w) == "installe" and Jeu.flag("rencontre_" + w))


static func _small() -> Dictionary:
	## La petite brouille en cours, écrite pour ces deux voisins-là ; vide s'il n'y en a pas.
	var b: Dictionary = Jeu.state.get(BROUILLE, {})
	if b.is_empty() or not _here([b.a, b.b]):
		return {}
	var p: Dictionary = Db.feuilletons.petites[posmod(int(b.i), Db.feuilletons.petites.size())]
	var na: String = Db.habitants[b.a].nom
	var nb: String = Db.habitants[b.b].nom
	var say := func(l: Array) -> Array: return l.map(func(t: String) -> String: return t.replace("{a}", na).replace("{b}", nb))
	return {"titre": p.titre, "icone": "message", "qui": [b.a, b.b], "annonce": "%s et %s se sont fâchés. Va voir %s." % [na, nb, na], "etapes": [
		{"k": "parle", "qui": b.a, "t": "Demander à %s ce qui ne va pas" % na, "choix": "Quelque chose ne va pas ?", "dit": say.call(p.a)},
		{"k": "parle", "qui": b.b, "t": "En parler à %s" % nb, "choix": "Il faut que l'on parle de %s" % na, "dit": say.call(p.b)},
		{"k": "apporte", "qui": b.a, "t": "Réconcilier %s et %s" % [na, nb], "quoi": p.quoi, "choix": "C'est de la part de %s" % nb, "manque": "Tu as vu %s ? … Non, rien. Je ne demande rien.|triste" % nb, "dit": say.call(p.fin)}],
		"gain": {"songes": PIECES, "amitie": 8}}


static func waiting() -> String:
	## La prochaine histoire qui peut commencer ; « » s'il faut encore attendre.
	if not mine() or current() != "" or Jeu.quest("pierre") != "finie" or int(Jeu.state.calendrier.get("conte", -1)) == Clock.today():
		return ""
	for id: String in Db.feuilletons.histoires:
		var h: Dictionary = Db.feuilletons.histoires[id]
		if not over(id) and Jeu.level() >= int(h.niv) and _here(h.qui) and (not h.has("apres") or over(h.apres)):
			return id
	if Jeu.level() >= NIV_PETITE and _friends().size() >= 2 and Clock.today() - int(Jeu.state.calendrier.get(BROUILLE, -99)) >= REPOS:
		return BROUILLE
	return ""


static func _friends() -> Array:
	return Residents.settled().filter(func(w: String) -> bool: return Jeu.flag("rencontre_" + w) and not Celestes.is_one(w))


func begin(id: String) -> void:
	## Une histoire commence : on l'apprend par une bannière, par une lettre, et elle s'inscrit dans les quêtes.
	if id == BROUILLE:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d|%d|brouille" % [int(Jeu.monde.graine), int(Jeu.state.stats.get("brouille_pas", 0))])
		var l := _friends()
		var a: String = l.pop_at(rng.randi_range(0, l.size() - 1))
		Jeu.state[BROUILLE] = {"a": a, "b": l[rng.randi_range(0, l.size() - 1)], "i": int(Jeu.state.stats.get("brouille_pas", 0)) / 3}
	else:
		Jeu.set_flag("conte_" + id)
	var h := story(id)
	var lines := []
	for w: String in h.qui:
		lines.append([CourrierPanel.face(w), String(Db.habitants[w].nom)])
	lines.append([Style.icon("quete"), String(step(id).t)])
	Son.play("message", -4.0)
	main.news.push(h.titre, Style.icon(h.icone), lines, Style.CORAIL, 7.0)
	if id != BROUILLE:
		Courrier.deliver("aubin", h.titre, Courrier.fill("{nom},\n\n%s\n\nMoi, je suis maire. Je sais couper des rubans. Mais recoller des amis, c'est toi qui sais faire.\n\nAubin" % h.annonce))
	main.save()
	_marks()
	main._refresh_goal()


func _advance(id: String) -> void:
	## Une étape de plus, et peut-être la dernière.
	var h := story(id)
	var last := done_steps(id) >= (h.etapes as Array).size() - 1
	Jeu.stat("brouille_pas" if id == BROUILLE else "conte_" + id)
	Jeu.gain(Jeu.share(0.02, 10))
	if last:
		_thanks(id, h)
	else:
		Son.play("message", -6.0)
		main.hud.toast(String(step(id).t), Style.icon("quete"))
	main.save()
	_marks()
	main._refresh_goal()


func _thanks(id: String, h: Dictionary) -> void:
	var lines := []
	var g: Dictionary = h.gain
	Jeu.earn(int(g.songes))
	lines.append([Style.icon("songe"), "%d piécettes" % int(g.songes)])
	if g.has("objet"):
		Jeu.add_item(g.objet, 1, true)
		lines.append([Db.icon(g.objet), Db.item_name(g.objet)])
	for w: String in h.qui:
		Jeu.add_friendship(w, int(g.amitie))
	lines.append([Style.icon("coeur"), "%s et %s t'aiment encore plus" % [Db.habitants[h.qui[0]].nom, Db.habitants[h.qui[1]].nom]])
	Jeu.gain(Jeu.share(0.04 if id == BROUILLE else 0.10, 20))
	Jeu.stat("reconciliations")
	if id == BROUILLE:
		Jeu.state.erase(BROUILLE)
		Jeu.state.calendrier[BROUILLE] = Clock.today()
	else:
		Jeu.state.calendrier["conte"] = Clock.today()
		Jeu.set_flag("conte_%s_fini" % id)
	Son.play("quete", -3.0)
	main.news.push(h.titre, Style.icon(h.icone), lines, Color("#ffd36b"), 7.0)


# --- parler ----------------------------------------------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	var id := current()
	var s := step(id)
	if s.is_empty():
		return []
	if s.k == "scene":
		return [{"t": s.bouton, "vers": "action:conte"}] if who in s.avec.slice(0, 2) else []
	if s.get("qui", "") != who:
		return []
	return [{"t": s.choix if s.k != "apporte" or Jeu.has_all(s.quoi) else "De quoi as-tu besoin ?", "vers": "action:conte"}]


func dialogue(n: String) -> bool:
	if n == "conte":
		var id := current()
		var s := step(id)
		if s.is_empty():
			return false
		if s.k == "scene":
			main.dlg._finish()
			play(id)
		elif s.k == "apporte" and not Jeu.has_all(s.quoi):
			main.dlg._open(Db._chain("m", [s.manque], {}, 0, false, {}))
		else:
			main.dlg._open(Db._chain("m", s.dit, {}, 0, false, {"action": "conte:suite:%s:%d" % [id, done_steps(id)]}))
		return true
	if n.begins_with("conte:suite:"):
		var id := n.get_slice(":", 2)
		if id != current() or done_steps(id) != int(n.get_slice(":", 3)):
			return true                      # un ami vient de faire cette étape
		var s := step(id)
		if s.k == "apporte" and not Jeu.use_all(s.quoi):
			return true
		_advance(id)
		return true
	return false


static func wants(who: String) -> bool:
	## A-t-il quelque chose à nous dire, dans l'histoire en cours ? Une petite icône le montre au-dessus de sa tête.
	var s := step()
	return not s.is_empty() and (s.get("qui", "") == who or s.k == "scene" and who in s.avec.slice(0, 2))


# --- les endroits de l'histoire ----------------------------------------------------------------------------------------------------------

func load_world() -> void:
	_mark = ""
	_look = 2.0


func world_ready() -> void:
	_marks()


func clear() -> void:
	super()
	_wipe()


func _wipe() -> void:
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()
	for n in _things:
		if is_instance_valid(n):
			n.queue_free()
	_things.clear()
	_mark = ""


func tick(delta: float) -> void:
	_look -= delta
	if _look > 0.0 or playing:
		return
	_look = 2.0
	if Jeu.loose() or Jeu.dream() or not mine():
		return
	_marks()
	if main.inside or main.mode != Main.Mode.JEU or main.news.busy():
		return
	var id := waiting()
	if id != "":
		begin(id)


static func spot(main_: Main, s := {}) -> Vector2:
	## Où se passe cette étape ; INF quand c'est chez quelqu'un.
	if s.is_empty():
		s = step()
	if not s.has("ou"):
		return Vector2.INF
	var p: Vector2 = main_.batiments.spot(s.ou[0], float(s.ou[1]), float(s.ou[2]))
	return p if p != Vector2.INF else main_.batiments.threshold(s.ou[0])


func _marks() -> void:
	## Pose l'objet à trouver, ou le rendez-vous, au pied du bon bâtiment.
	var id := current()
	var s := step(id)
	var key := "%s:%d" % [id, done_steps(id)] if not s.is_empty() and s.has("ou") and Jeu.own() else ""
	if key == _mark:
		return
	_wipe()
	if key == "":
		return
	var at := spot(main, s)
	if at == Vector2.INF:
		return                               # le bâtiment est en travaux : on réessaiera
	_mark = key
	_c = main.world.ground_pos(at.x, at.y)
	at = _room_near(at, 0.9 if s.k == "cherche" else 1.4)
	var p := main.world.ground_pos(at.x, at.y)
	if s.k == "cherche":
		var n := Node3D.new()
		main.world.add_child(n)
		n.position = p
		n.rotation.y = 0.6
		n.add_child(Modeles.show(s.objet))
		_things.append(n)
	_acts.append(main.inter.add(Interactable.make("conte", p + Vector3(0, 0.5, 0), 1.9, s.bouton, "message" if s.k == "cherche" else "coeur", {"id": id, "pas": done_steps(id)}, 4)))


func act(i: Interactable) -> bool:
	if i.kind != "conte":
		return false
	var id: String = i.data.id
	if id != current() or done_steps(id) != int(i.data.pas):
		_marks()
		return true
	main.player.face_toward(i.pos)
	var s := step(id)
	if s.k == "scene":
		play(id)
	else:
		main._narrate(s.dit, func(_k: int) -> void: _advance(id))
	return true


static func on_map() -> Array:
	return []


# --- la scène ----------------------------------------------------------------------------------------------------------------------------

func play(id: String, from := {}) -> void:
	## Le dénouement. « from » : la même scène, vue par un ami qui se trouve sur l'île ; elle se joue au même endroit pour tout le monde.
	if playing:
		return
	var s: Dictionary = (Db.feuilletons.histoires[id].etapes as Array)[-1] if not from.is_empty() else step(id)
	if s.is_empty() or s.k != "scene":
		return
	playing = true
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await get_tree().process_frame
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.pending = null
	main.wheels.step_off()
	main.hud.set_visible_hud(false)
	Son.music("", 1.0)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.9)
	if main.inside:
		main._leave_room_now()
	_wipe()
	var at := spot(main, s) if from.is_empty() else Vector2(float(from.x), float(from.z))
	_genre = s.genre
	_pair = s.avec
	_c = main.world.ground_pos(at.x, at.y)
	if from.is_empty():
		at = _room_near(at, PLACE[_genre])
		_c = main.world.ground_pos(at.x, at.y)
		_small_view()
		main.share.live_say({"m": "scene", "id": id, "x": at.x, "z": at.y, "a": atan2(_f.x, _f.z), "k": _k})
	else:
		_f = Vector3(sin(float(from.a)), 0, cos(float(from.a)))
		_s = Vector3(_f.z, 0, -_f.x)
		_k = float(from.k)
	await _dress_set(s)
	await _tell(s.dit)
	await main.voile.close(0.9)
	_strike()
	_genre = ""
	_petals = 0.0
	if from.is_empty() and id == current():
		_advance(id)
	await main._frames(3)
	await main.voile.open(0.9)
	main._free()
	main._start_controls()
	main.refresh_action()
	playing = false
	_marks()


func hears(d: Dictionary) -> void:
	## Un ami assiste à une scène sur l'île où nous sommes tous les deux : si l'on est libre, on la voit aussi.
	var id := Protocole.text(d.get("id"), 16)
	if playing or not Db.feuilletons.histoires.has(id) or Jeu.dream():
		return
	var h: Dictionary = Db.feuilletons.histoires[id]
	var x: Variant = d.get("x")
	var z: Variant = d.get("z")
	if not (x is float or x is int) or not (z is float or z is int) or not main.walk.ground_ok(float(x), float(z)):
		return
	if main.mode != Main.Mode.JEU or main.inside or main.panel != null or main._busy or main.wheels.riding() or not main.voile.is_open():
		main.hud.toast("%s : la fête commence %s" % [h.titre, "devant la mairie" if id == "noces" else "sans toi, mais on te racontera"], Style.icon(h.icone))
		return
	play(id, {"x": float(x), "z": float(z), "a": float(Protocole.real(d.get("a"), -7.0, 7.0)), "k": float(Protocole.real(d.get("k"), 0.4, 1.0))})


func _room_near(at: Vector2, wide: float) -> Vector2:
	## L'endroit le plus dégagé autour de ce point : on ne joue pas une scène au milieu des bancs et des pots de fleurs.
	var best := at
	var most := -1e9
	for ring: Array in [[0.0, 1], [1.2, 8], [2.4, 10], [3.8, 12], [5.4, 14], [7.2, 16]]:
		for n in int(ring[1]):
			var p := at + Vector2.from_angle(n * TAU / float(ring[1])) * float(ring[0])
			if not main.walk.ground_ok(p.x, p.y) or main.walk.blocked(p, 0.3) or not main.walk.connected(main.player.pos2(), p):
				continue
			_c = main.world.ground_pos(p.x, p.y)
			var free := 0.0
			for r: float in [0.45, 0.75, 1.0]:
				for k in 10:
					var q := p + Vector2.from_angle(k * TAU / 10.0) * wide * r
					free += (1.0 if _free_at(Vector3(q.x, 0, q.y)) else 0.0) * (1.4 - 0.5 * r)
			var note := free - float(ring[0]) * 0.55
			if note > most:
				most = note
				best = p
	return best


func _small_view() -> void:
	## Le côté d'où l'on voit le mieux ces quelques personnes. La façade du bâtiment fait un joli fond : on la préfère derrière elles.
	var least := 1e9
	for near: float in [1.0, 0.82, 0.66]:
		for n in 16:
			var turn := wrapf(n * TAU / 16.0, -PI, PI)
			var f := Vector3(0, 0, 1).rotated(Vector3.UP, turn)
			var s := Vector3(f.z, 0, -f.x)
			var cost := (1.0 - near) * 7.0 + absf(turn) * 0.5
			for d: Array in [[-2.2, 2.4, 6.6], [2.4, 1.9, 5.6], [0.0, 3.4, 8.6], [1.2, 1.4, 3.6], [-1.2, 1.4, 3.6]]:
				var eye := _c + (s * float(d[0]) + f * float(d[2])) * near + Vector3(0, d[1], 0)
				for x: float in [0.0, -1.6, 1.6]:
					cost += _walls(eye, _c + s * x + Vector3(0, 0.9, 0)) * (3.0 if x == 0.0 else 1.4)
				cost += main.cam.sight(eye, _c + Vector3(0, 0.8, 0)) * 1.2
			for q: Vector3 in [_c + s * 0.8, _c - s * 0.8, _c + f * 1.4 + s * 1.6, _c - f * 1.6, _c + s * 2.0, _c - s * 2.0]:
				cost += 0.0 if _free_at(q) else 1.6
			if cost < least:
				least = cost
				_f = f
				_k = near
	_s = Vector3(_f.z, 0, -_f.x)


func _open_view() -> void:
	## Un réverbère en plein milieu de l'image gâcherait la scène : ce qui est grand, du côté de la caméra, se range le temps de la jouer.
	for id: String in main.outside.store.keys():
		var p: Dictionary = main.outside.store[id]
		var d := Vector3(float(p.x) - _c.x, 0.0, float(p.z) - _c.z)
		var ahead := d.dot(_f)
		if float(Db.items[p.i].h) > 1.0 and ahead > 0.9 and ahead < 10.5 and absf(d.dot(_s)) < 1.4 + ahead * 0.8:
			main.outside.hide_one(id, true)
			_put_by.append(id)


func _dress_set(s: Dictionary) -> void:
	## Pendant que le voile est fermé : la place se vide, chacun prend la sienne, le décor arrive.
	_t = 0.0
	_next = 1e9
	_sky_was = Saison.force_meteo
	Saison.force_meteo = "soleil"
	if not Clock.is_between(8.0, 20.0):
		main.scene_hour = 18.6               # la nuit, on allume : une scène que l'on ne voit pas n'est pas une scène
	for w: String in main.folk.all:
		var v: Villager = main.folk.all[w]
		_hidden.append([v, v.visible])
		v.visible = false
		v.set_process(false)
	_open_view()
	_set = Node3D.new()
	main.world.add_child(_set)
	var there: Array = s.avec.duplicate()
	for l: Array in s.dit:
		if not String(l[0]).begins_with("!") and l[0] != "" and l[0] not in there and (Jeu.flag("rencontre_" + String(l[0])) or l[0] == "aubin"):
			there.append(l[0])
	for w: String in guests():
		if there.size() >= int(PUBLIC[_genre]) + s.avec.size():
			break
		if w not in there and not (Celestes.is_one(w) or Ermites.is_one(w)):
			there.append(w)
	_stand_all(there)
	_props()
	var pl := main.player
	var at := _c + (_s * -1.75 + _f * 0.75 if _genre != "noces" else _s * -1.75 + _f * 0.55)
	if not _free_at(at):
		at = _c + _f * 1.7 - _s * 0.9
	pl.teleport(Vector2(at.x, at.z), Vector2(_c.x - at.x, _c.z - at.z).normalized())
	pl.avatar.play_loop("idle", 0.0)
	ui = GeneriqueUI.new()
	main.layer.add_child(ui)
	main.cam.pilot = _camera
	await main._frames(4)


func _stand(who: String, p: Vector3, to: Vector3) -> void:
	p.y = main.walk.height(p.x, p.z)
	var rig := HabitantRig.new()
	_set.add_child(rig)
	rig.build(Db.habitants[who])
	rig.dress(Themes.look(Saison.of(), main.deco.theme))
	rig.position = p
	var d := to - p
	rig.rotation.y = atan2(d.x, d.z)
	rig.play_loop("idle", 0.0)
	rig.anim.seek(fposmod(_cast.size() * 0.37, 1.0), true)
	rig.set_expression("content")
	_cast[who] = rig


func _stand_all(list: Array) -> void:
	## Les deux premiers au milieu, presque face à face ; les autres en demi-cercle derrière eux, ou des deux côtés de l'allée.
	var gap := 0.62
	for k in list.size():
		var w: String = list[k]
		if k < 2 and (_genre != "surprise" or k == 0):
			var side := -1.0 if k == 0 else 1.0
			var p := _c + _s * side * gap + (_f * 0.30 if _genre == "noces" else Vector3.ZERO)
			if _genre == "surprise":
				p = _c + _f * 0.55
			_stand(w, p, (_c - _s * side * gap * 0.6 + _f * 1.5) if _genre != "surprise" else _c + _f * 5.0)
	var spots: Array[Vector3] = []
	if _genre == "noces":
		_stand("aubin", _c - _f * 0.42, _c + _f * 5.0)
		for row in 4:
			for col in 3:
				for side: float in [-1.0, 1.0]:
					spots.append(_c + _s * side * (1.75 + col * 0.72) + _f * (1.0 - row * 0.78))
	else:
		for ring: Array in [[2.0, 7, 1.7], [2.8, 9, 1.7], [3.6, 11, 1.6]]:
			for n in int(ring[1]):
				spots.append(_c + (-_f).rotated(Vector3.UP, lerpf(-float(ring[2]), float(ring[2]), (n + 0.5) / float(ring[1]))) * float(ring[0]))
	var me := _c + _s * -1.75 + _f * (0.55 if _genre == "noces" else 0.75)
	spots = spots.filter(func(q: Vector3) -> bool: return _free_at(q) and q.distance_to(me) > 0.75 and _cast.values().all(func(r: Node3D) -> bool: return Vector2(r.position.x - q.x, r.position.z - q.z).length() > 0.66))
	var n := 0
	for w: String in list:
		if _cast.has(w):
			continue
		if n >= spots.size():
			return
		_stand(w, spots[n], _c + _f * 0.4)
		n += 1


func _put(id: String, p: Vector3, turn := 0.0, tall := 1.0, tint := 0) -> Node3D:
	p.y = main.walk.height(p.x, p.z)
	var n := MeshInstance3D.new()
	n.mesh = Modeles.item(id)
	n.material_override = Modeles.tinted(id, tint)
	n.position = p
	n.rotation.y = atan2(_f.x, _f.z) + turn
	n.scale = Vector3.ONE * tall
	_set.add_child(n)
	return n


func _props() -> void:
	match _genre:
		"noces":
			_put("arche_fleurie", _c - _f * 0.95, 0.0, 1.25)
			for side: float in [-1.0, 1.0]:
				_put("lampions", _c + _s * side * 2.6 - _f * 2.3, 0.0, 1.15, 0 if side < 0.0 else 2)
				_put("pot_fleurs", _c + _s * side * 1.12 - _f * 0.7, 0.0, 1.1, 1)
			_feast(_c + _s * 2.5 + _f * 1.9)
		"surprise":
			_put("lampions", _c - _s * 1.5 - _f * 1.7, 0.25, 1.15)
			_put("lampions", _c + _s * 1.5 - _f * 1.7, -0.25, 1.15, 2)
			_feast(_c + _s * 1.75 + _f * 0.5)


func _feast(p: Vector3) -> void:
	## La table, avec le gâteau.
	if not _free_at(p):
		p = _c - _s * 2.6 + _f * 1.9
	if not _free_at(p):
		return
	for r: HabitantRig in _cast.values():
		if Vector2(r.position.x - p.x, r.position.z - p.z).length() < 0.75:
			return
	var t := _put(TABLE, p)
	var cake := MeshInstance3D.new()
	cake.mesh = Modeles.item("gateau")
	cake.material_override = Modeles.tinted("gateau", 0)
	cake.position = Vector3(0, 0.47, 0)
	cake.scale = Vector3.ONE * 1.5
	t.add_child(cake)


func _wide(secs: float, turn := 1.0) -> void:
	## Tout le monde à l'image.
	var far := 1.25 if _genre != "paix" else 1.0
	_glide([_at(-2.2 * turn, 2.3 * far, 6.4 * _k * far), _at(0, 0.75, 0), 38.0], [_at(1.9 * turn, 1.9 * far, 5.6 * _k * far), _at(0, 0.8, 0), 37.0], secs)


func _tell(lines: Array) -> void:
	Son.music("musique_cafe" if _genre == "paix" else ("musique_soir" if _genre == "noces" else ""), 0.8)
	if _genre == "surprise":
		for w: String in _cast:
			_cast[w].visible = w == _pair[0]
		main.player.visible = false
	_wide(6.0)
	main.cam.snap()
	await main.voile.open(1.2)
	await _hold(0.8)
	var turn := -1.0
	for l: Array in lines:
		if not is_instance_valid(ui) or ui.skipped:
			break
		match String(l[0]):
			"!titre":
				ui.title(l[1], l[2], 3.2)
				_wide(4.4, turn)
				await _hold(4.2)
			"!surprise":
				await _surprise()
			"!coeurs":
				Son.play("cadeau", -5.0)
				main.fx.burst("coeur", _c + Vector3(0, 1.15, 0), 16)
				await _hold(0.6)
			"!cloches":
				Son.play("cloches", -3.0)
				_wide(5.0, turn)
				await _hold(1.2)
			"!petales":
				_petals = 9.0
				main.fx.burst("coeur", _c + Vector3(0, 1.3, 0), 22)
				_cast[_pair[0]].set_expression("rieur")
				_cast[_pair[1]].set_expression("rieur")
				await _hold(1.4)
			"!clap":
				ui.say("", "")
				_wide(float(l[1]) + 0.4, turn)
				await _all("clap", "rieur", 0.04)
				main.player.avatar.play_loop("clap", 0.3)
				await _hold(float(l[1]))
				await _all("idle", "rieur", 0.0)
			"!danse":
				ui.say("", "")
				Son.music("musique_fete", 0.6)
				if Clock.is_between(19.0, 6.0) and _genre == "noces":
					_next = 0.0
				_all("fete", "rieur", 0.0)
				main.player.avatar.play_loop("dance", 0.3)
				main.player.avatar.set_expression("rieur", 60.0)
				main.fx.burst("confettis", _c + Vector3(0, 2.4, 0), 44)
				_glide([_at(-2.6, 1.7, 5.2 * _k), _at(0, 0.8, 0), 40.0], [_at(3.0, 3.2, 8.0 * _k), _at(0, 0.8, 0), 44.0], float(l[1]))
				await _hold(float(l[1]))
			"":
				_wide(float(l[3]) + 0.6, turn)
				ui.say("", l[1], Color("#ffe08a"))
				await _hold(float(l[3]))
			_:
				await _says(l[0], l[1], float(l[3]), l[2])
		turn = -turn
	if is_instance_valid(ui):
		ui.say("", "")


func _surprise() -> void:
	## Ils surgissent tous à la fois.
	_wide(3.6)
	await _hold(0.9)
	if not is_instance_valid(ui) or ui.skipped:
		return
	Son.play("bravo", -2.0)
	Son.music("musique_fete", 0.4)
	main.player.visible = true
	for w: String in _cast:
		var r: HabitantRig = _cast[w]
		if w == _pair[0]:
			r.set_expression("surpris")
			r.play_action("surprise")
			continue
		r.visible = true
		r.scale *= 0.3
		create_tween().tween_property(r, "scale", r.scale / 0.3, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		r.play_loop("clap", 0.1)
		r.set_expression("rieur")
	main.player.avatar.play_loop("clap", 0.1)
	ui.title("Surprise !", "Bonne fête, %s !" % Db.habitants[_pair[0]].nom, 2.8)
	main.fx.burst("confettis", _c + Vector3(0, 2.2, 0), 60)
	await _hold(3.2)
	for r: HabitantRig in _cast.values():
		r.play_loop("idle", 0.4)
	main.player.avatar.play_loop("idle", 0.4)


func _process(delta: float) -> void:
	super(delta)
	if _petals > 0.0 and playing and is_instance_valid(_set):
		var was := _petals
		_petals -= delta
		if int(was * 3.0) != int(_petals * 3.0):
			main.fx.burst("petale", _c + _s * randf_range(-1.8, 1.8) + _f * randf_range(-0.6, 1.4) + Vector3(0, 2.3, 0), 7)
