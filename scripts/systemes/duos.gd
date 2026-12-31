class_name Duos
extends Systeme
## Les gestes à deux : se taper dans la main, se serrer fort, danser main dans la main. Avec un habitant tout proche, il suffit de demander ;
## avec un ami, il doit dire oui. Chacun fait un pas vers l'autre, et l'on part ensemble.

## geste -> [nom, pictogramme, écart entre les deux, durée]
const TOUS := {"tape": ["Tape là !", "tape", 0.66, 1.10], "calin": ["Un câlin", "coeur", 0.47, 2.60], "danse": ["Danser à deux", "danse", 0.74, 6.4]}
const PRES := 2.3
const MOTS := {
	"tape": ["Et tac !", "Dans le mille !", "Encore ! … Non, ma patte.", "Ça, c'est de l'équipe !", "Aïe ! … Recommence !"],
	"calin": ["Ça tombe bien, j'en avais besoin.", "Tu sens le soleil.", "Oh… Merci.", "Je garde celui-là pour ce soir.", "On devrait faire ça plus souvent."],
	"danse": ["Un, deux, et… mes pieds !", "Tu danses bien !", "Encore une, et j'arrête. Peut-être.", "La tête me tourne, et j'adore ça."],
}

var busy := false

var _card: CarteDemande
var _wait := {}                      ## ce que l'on a proposé : {a: ami, k: geste, t: secondes}
var _deaf := {}


static func open_() -> bool:
	return Jeu.open("gestes") or Jeu.loose()


func partner() -> Dictionary:
	## Le plus proche avec qui faire un geste : {qui, nom, noeud, ami}. Vide s'il n'y a personne.
	var out := {}
	if not open_() or main.player.sitting or main.player.floats() or main.pair.carried():
		return out
	var p := main.player.pos2()
	var best := PRES
	for id: int in main.share.friends:
		var a: Ami = main.share.friends[id].get("noeud")
		if a == null or a.lieu != (main.room.lieu if main.inside and main.room else "") or a.pos2().distance_to(p) >= best or main.share.friends[id].etat != "joue":
			continue
		best = a.pos2().distance_to(p)
		out = {"qui": id, "nom": main.share.friends[id].nom, "noeud": a, "ami": true}
	for w: String in main.folk.all:
		var v: Villager = main.folk.all[w]
		if not v.visible or v is Voisin and ((v as Voisin).is_sleeping() or (v as Voisin).rolling() or (v as Voisin)._is_seated()):
			continue
		var d := v.pos2().distance_to(p)
		if d < best and absf(v.global_position.y - main.player.global_position.y) < 0.9:
			best = d
			out = {"qui": w, "nom": Db.habitants[w].nom, "noeud": v, "ami": false}
	return out


func ask(kind: String) -> void:
	## Le bouton du geste, dans la bulle des sourires.
	var o := partner()
	if o.is_empty() or busy or main.mode != Main.Mode.JEU or main._busy:
		main.hud.toast("Approche-toi d'un habitant ou d'un ami", Style.icon("amis"), Style.NUIT)
		return
	if not o.ami:
		_with_neighbour(o, kind)
		return
	if not _wait.is_empty():
		return
	_wait = {"a": int(o.qui), "k": kind, "t": 20.0}
	main.share.one_word({"j": "duo", "a": int(o.qui), "k": kind})
	main.hud.toast("On demande à %s" % o.nom, Style.icon("amis"))


func tick(delta: float) -> void:
	if not _wait.is_empty():
		_wait.t = float(_wait.t) - delta
		if float(_wait.t) <= 0.0:
			_wait = {}


# --- avec un habitant ---------------------------------------------------------------------------------------------------------------

func _with_neighbour(o: Dictionary, kind: String) -> void:
	var v: Villager = o.noeud
	busy = true
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.wheels.step_off()
	v.begin_talk()
	await _face(v, kind)
	await _play(main.player.avatar, v.rig, v, kind, true)
	if is_instance_valid(v):
		v.end_talk()
		v.say(MOTS[kind][randi() % MOTS[kind].size()], 2.6)
	# un peu d'amitié, une fois par demi-heure et par habitant : le reste, c'est pour le plaisir
	var s: Dictionary = Jeu.state.get_or_add("duos", {})
	if int(s.get(o.qui, -1)) != Clock.tour:
		s[o.qui] = Clock.tour
		Jeu.add_friendship(o.qui, 2)
	_done(kind)


func _done(kind: String) -> void:
	Jeu.stat({"tape": "tapes", "calin": "calins_deux", "danse": "danses_deux"}[kind])
	Jeu.stat("gestes_deux")
	busy = false
	main._busy = false
	main.player.locked = false
	main.player.emote_loop = ""
	main.goals.check_all()


func _face(v: Node3D, kind: String) -> void:
	## Chacun fait un pas : l'un en face de l'autre, à la bonne distance.
	var a := main.player.pos2()
	var b := Vector2(v.global_position.x, v.global_position.z)
	var d := (b - a).normalized() if a.distance_to(b) > 0.05 else main.player.dir
	var gap: float = TOUS[kind][2]
	var mid := (a + b) * 0.5
	var pa := mid - d * gap * 0.5
	var pb := mid + d * gap * 0.5
	if not main.inside and (main.walk.blocked(pa, 0.12) or main.walk.blocked(pb, 0.12)):
		pa = a
		pb = a + d * gap
	main.player.dir = d
	var tw := create_tween().set_parallel()
	tw.tween_method(func(p: Vector2) -> void: main.player.place(p), a, pa, 0.30)
	if v is Villager:
		tw.tween_method(func(p: Vector2) -> void: _put(v, p, -d), b, pb, 0.30)
	await tw.finished


func _put(v: Villager, p: Vector2, dir: Vector2) -> void:
	if not is_instance_valid(v):
		return
	v.global_position = Vector3(p.x, main.walk.height(p.x, p.y) if not main.inside else v.global_position.y, p.y)
	v.rotation.y = lerp_angle(v.rotation.y, atan2(dir.x, dir.y), 0.5)


func _play(a: CharacterRig, b: CharacterRig, other: Node3D, kind: String, both: bool) -> void:
	## Les deux bougent ensemble ; le bruit et les étincelles tombent quand les mains se touchent.
	var mid := (main.player.global_position + other.global_position) * 0.5 + Vector3(0, 0.86, 0)
	main.player.avatar.set_expression("rieur", 3.0)
	if b:
		b.set_expression("rieur", 3.0)
	if kind == "danse":
		a.play_loop("duo_danse", 0.2)
		main.player.emote_loop = "duo_danse"
		if both and b:
			b.play_loop("duo_danse", 0.2)
		var t := 0.0
		var centre := (main.player.pos2() + Vector2(other.global_position.x, other.global_position.z)) * 0.5
		var r := main.player.pos2() - centre
		var yaw := main.player.dir.angle()
		while t < float(TOUS.danse[3]) and is_instance_valid(other):
			var dt := get_process_delta_time()
			t += dt
			# on tourne tout doucement autour du milieu, main dans la main
			var turn := smoothstep(0.0, 1.0, t) * t * 0.62
			main.player.place(centre + r.rotated(turn))
			main.player.dir = Vector2.from_angle(yaw + turn)
			if other is Villager:
				_put(other, centre - r.rotated(turn), -main.player.dir)
			if fmod(t, 1.6) < dt:
				main.fx.burst("note", mid + Vector3(0, 0.5, 0), 2)
			await get_tree().process_frame
		a.play_loop("idle", 0.25)
		if both and is_instance_valid(b):
			b.play_loop("idle", 0.25)
		return
	a.play_action(kind)
	if both and b:
		b.play_action(kind)
	if kind == "tape":
		await get_tree().create_timer(0.50).timeout
		Son.play("tape", -2.0, randf_range(0.95, 1.08))
		Settings.vibrate(25)
		main.fx.burst("etoile", mid, 7)
		await get_tree().create_timer(0.66).timeout
	else:
		await get_tree().create_timer(0.85).timeout
		Son.play("coeur", -5.0)
		main.fx.burst("coeur", mid + Vector3(0, 0.35, 0), 6)
		await get_tree().create_timer(1.75).timeout


# --- avec un ami -----------------------------------------------------------------------------------------------------------------------

func hears(from: int, d: Dictionary) -> void:
	if not main.share.friends.has(from) or main.share.friends[from].get("noeud") == null:
		return
	var nom: String = main.share.friends[from].nom
	if d.has("oui"):
		if _wait.is_empty() or int(_wait.a) != from:
			return
		var k: String = _wait.k
		_wait = {}
		if Protocole.yes(d.oui):
			_with_friend(from, k, _spot(d), true)
		else:
			main.hud.toast("%s est occupé" % nom if Protocole.yes(d.get("occupe", false)) else "%s préfère plus tard" % nom, Style.icon("amis"))
		return
	var kind := Protocole.text(d.get("k"), 8)
	if not TOUS.has(kind):
		return
	if is_instance_valid(_card) or busy or main.mode != Main.Mode.JEU or main._busy or main.at_play() or Time.get_ticks_msec() - int(_deaf.get(from, -1000000)) < 60000:
		main.share.one_word({"j": "duo", "a": from, "oui": false, "occupe": true})
		return
	_card = CarteDemande.new({"tape": "%s te tend la main", "calin": "%s voudrait un câlin", "danse": "%s t'invite à danser"}[kind] % nom, {"tape": "Tape dedans !", "calin": "Un gros.", "danse": "Main dans la main."}[kind], TOUS[kind][1], "D'accord", "Non merci")
	_card.answered.connect(func(yes: bool) -> void:
		if is_instance_valid(_card):
			_card.queue_free()
		_card = null
		if not yes or not main.share.friends.has(from) or main.share.friends[from].get("noeud") == null:
			_deaf[from] = Time.get_ticks_msec()
			main.share.one_word({"j": "duo", "a": from, "oui": false})
			return
		# celui qui accepte choisit les deux places, pour que chacun voie la même chose
		var a := main.player.pos2()
		var b: Vector2 = main.share.friends[from].noeud.pos2()
		if a.distance_to(b) > 4.0:
			main.share.one_word({"j": "duo", "a": from, "oui": false, "occupe": true})
			return
		main.share.one_word({"j": "duo", "a": from, "oui": true, "x": snappedf((a.x + b.x) * 0.5, 0.01), "z": snappedf((a.y + b.y) * 0.5, 0.01), "r": snappedf((b - a).angle(), 0.01)})
		_with_friend(from, kind, {"m": (a + b) * 0.5, "r": (b - a).angle()}, false))
	main.layer.add_child(_card)
	main.layer.move_child(_card, main.hud.get_index() + 1)
	Son.play("visite", -6.0)


func _spot(d: Dictionary) -> Dictionary:
	return {"m": Vector2(Protocole.real(d.get("x"), -400.0, 400.0), Protocole.real(d.get("z"), -400.0, 400.0)), "r": Protocole.real(d.get("r"), -7.0, 7.0)}


func _with_friend(from: int, kind: String, at: Dictionary, first: bool) -> void:
	## Chacun joue sa moitié sur son téléphone ; l'autre la voit arriver par le réseau.
	if busy or main._busy:
		return
	busy = true
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.wheels.step_off()
	var d := Vector2.from_angle(float(at.r)) * (-1.0 if first else 1.0)
	var to: Vector2 = at.m - d * float(TOUS[kind][2]) * 0.5
	if to.distance_to(main.player.pos2()) < 3.0:
		main.player.dir = d
		var tw := create_tween()
		tw.tween_method(func(p: Vector2) -> void: main.player.place(p), main.player.pos2(), to, 0.35)
		await tw.finished
	else:
		await get_tree().create_timer(0.35).timeout
	main.share.hurry()
	if kind != "danse":
		main.share._spread_gesture(kind)
	var a: Ami = main.share.friends.get(from, {}).get("noeud")
	if a != null:
		await _play(main.player.avatar, a.avatar, a, kind, false)
	_done(kind)
