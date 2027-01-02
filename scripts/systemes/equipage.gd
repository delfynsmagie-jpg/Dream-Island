class_name Equipage
extends Systeme
## Monter à deux : derrière un ami, en tandem, à moto, en voiture, en bateau, en avion ou en hélicoptère. Et en solo, emmener un voisin
## faire un tour.
##
## Celui que l'on emmène colle au véhicule de l'autre, sur son téléphone comme sur celui de tous. Le réseau n'en sait presque rien : dans
## son état, « véhicule » vaut PASSAGER, « teinte » rappelle qui conduit, et chacun voit bien derrière qui il est.

const PASSAGER := 250
const PRES := 2.3                    ## pour monter, il faut être tout près, et l'autre presque arrêté
const LENT := 1.6
const ATTENTE := 16.0                ## l'appareil attend son passager ce temps-là, puis il décolle
const MOTS := ["En avant !", "Oh là là, ça décoiffe !", "On voit tout, d'ici !", "Plus vite ! Enfin, pas trop.", "Je n'ai pas peur. Pas du tout.", "Attention au virage…", "On repasse devant chez moi ?", "C'est la plus belle journée de la semaine.",
	"Si j'avais su, j'aurais pris une écharpe.", "Tu conduis drôlement bien !"]

var driver := 0                      ## l'ami qui nous emmène, 0 sinon
var neighbour := ""                  ## le voisin assis derrière nous
var awaited := 0                     ## l'ami que l'on attend avant de décoller
var fellow := ""                     ## en solo, le voisin qui s'installe à l'arrière de l'avion

var _promise := 0                    ## « oui, je monte » : dès que son appareil est là, on y est
var _promise_t := 0.0
var _card: CarteDemande
var _who := ""                       ## l'habitant à qui l'on parle
var _run := 0.0                      ## mètres parcourus avec lui
var _say := 0.0
var _eye := Vector3.INF
var _cam_yaw := 0.0
var _named := {}                     ## amis dont le bouton dit « Monter avec… »
var _asked := {}                     ## en ville, on demande avant de monter : {ami: l'instant de la dernière demande}
var _deaf := {}                      ## … et celui qui a dit non n'est pas redemandé tout de suite


# --- où est assis chacun ----------------------------------------------------------------------------------------------------------

static func mine(k: String) -> bool:
	return Monture.two(k)


func carried() -> bool:
	return driver != 0


func _ami(id: int) -> Ami:
	var n: Variant = main.share.friends.get(id, {}).get("noeud")
	return n if is_instance_valid(n) else null


func passenger() -> int:
	## L'ami assis derrière nous, 0 s'il n'y a personne.
	var g: Variant = main.player.ride.guest if main.player.ride else null      # un ami parti entre-temps ne se range plus dans une variable de ce genre
	return (g as Ami).id if is_instance_valid(g) and g is Ami else 0


func _process(delta: float) -> void:
	## Même en vol, quand le reste du jeu attend : chacun reste assis à sa place.
	if main == null:
		return
	if main.share.role != "":
		_seat_friends()
	if neighbour != "":
		_tour(delta)


func tick(delta: float) -> void:
	_labels()
	if driver != 0:
		_along()
	elif _promise != 0:
		_promise_t -= delta
		var a := _ami(_promise)
		if _promise_t <= 0.0 or not main.share.friends.has(_promise):
			_promise = 0
		elif a and Monture.two(a.ride.id) and a.ride.spec.get("air", false) and not is_instance_valid(a.ride.guest) and main.mode == Main.Mode.JEU and not main._busy:
			_get_in(_promise)


func _seat_friends() -> void:
	## Les amis que quelqu'un emmène : on les assoit derrière lui.
	for id: int in main.share.friends:
		var a := _ami(id)
		if a == null or a.state.is_empty():
			continue
		if int(a.state.get("roule", 0)) != PASSAGER:
			if a.aboard:
				_let_go(a)
			continue
		if is_instance_valid(a.aboard) and a.aboard.guest == a and Monture.two(a.aboard.id):
			a.inter.enabled = false      # assis derrière quelqu'un, il ne cache pas la porte devant laquelle on s'arrête
			continue
		a.aboard = null
		var m := _whose(a)
		if m == null:
			continue
		m.carry(a, a.avatar)
		a.aboard = m
		if m == main.player.ride:
			main.hud.toast("%s est à bord" % a.nom, Style.icon("amis"))
			Son.play("poser", -8.0)


func _let_go(a: Ami) -> void:
	if is_instance_valid(a.aboard) and a.aboard.guest == a:
		a.aboard.drop()
	a.aboard = null
	a.avatar.transform = Transform3D.IDENTITY
	a.rotation = Vector3(0, a.rotation.y, 0)
	a.inter.enabled = a.visible


func _whose(a: Ami) -> Monture:
	## Le véhicule à deux places le plus proche de là où il dit être ; « teinte » départage.
	var at := Ami.world_pos(a.state)
	var all := {main.share.me: main.player.ride}
	for k: int in main.share.friends:
		if _ami(k) and _ami(k) != a:
			all[k] = _ami(k).ride
	var best: Monture
	var far := 14.0
	for k: int in all:
		var m: Monture = all[k]
		if m == null or not Monture.two(m.id) or is_instance_valid(m.guest) and m.guest != a:
			continue
		var d := (m.get_parent() as Node3D).global_position.distance_to(at) - (5.0 if k % 12 == int(a.state.get("teinte", 0)) else 0.0)
		if d < far:
			far = d
			best = m
	return best


func _labels() -> void:
	## Le bouton d'un ami arrêté sur un engin à deux places dit « Monter avec… ».
	for id: int in main.share.friends:
		var a := _ami(id)
		if a == null:
			continue
		var on := _can_climb(id)
		if on == _named.get(id, false):
			continue
		_named[id] = on
		a.inter.label = "Monter avec %s" % a.nom if on else a.nom
		a.inter.icon = "amis" if not on else "ancre" if a.ride.id == Navigation.ID else a.ride.id
		a.inter.radius = PRES if on else 1.7


func _can_climb(id: int, slow := LENT) -> bool:
	var a := _ami(id)
	return a != null and a.lieu == "" and a.visible and Monture.two(a.ride.id) and not is_instance_valid(a.ride.guest) and a.speed < slow and driver == 0 and not a.ride.spec.get("air", false) \
		and main.mode == Main.Mode.JEU and not main.player.floats() and (main.race == null or not main.race.running)


func act(i: Interactable) -> bool:
	# le bouton fait ce qu'il dit : « Monter avec… » reste vrai même si l'ami a bougé d'un cheveu entre-temps
	if i.kind == "ami" and not i.data.has("voyage") and (_can_climb(i.data.ami) or _named.get(i.data.ami, false) and _can_climb(i.data.ami, LENT * 4.0)):
		if main.share.town.on:
			ask(i.data.ami)
		else:
			climb(i.data.ami)
		return true
	return false


func ask(id: int) -> void:
	## Dans la grande ville, tout le monde ne se connaît pas : on demande d'abord.
	if Time.get_ticks_msec() - int(_asked.get(id, -100000)) < 40000:
		main.hud.toast("Attends sa réponse", Style.icon("amis"))
		return
	_asked[id] = Time.get_ticks_msec()
	main.share.one_word({"j": "place", "a": id, "k": "derriere"})
	main.hud.toast("On demande à %s" % main.share.friends[id].nom, Style.icon("amis"))


# --- être emmené --------------------------------------------------------------------------------------------------------------------

func climb(id: int) -> void:
	var a := _ami(id)
	if a == null or driver != 0:
		return
	main.wheels.step_off()
	if main.player.ride.id != "":
		return
	if main.player.sitting:
		main._stand_up()
	main.player.stop_path()
	main.player.stick = Vector2.ZERO
	driver = id
	_promise = 0
	a.ride.carry(main.player, main.player.avatar)
	main.player.aboard = a.ride
	main.player.sitting = true
	main.player.avatar.hold_tool("")
	if a.ride.spec.get("air", false):
		_eye = Vector3.INF
		_cam_yaw = main.player.rotation.y
		main.cam.pilot = _camera
	Son.play("poser", -6.0)
	Settings.vibrate(20)
	Jeu.stat("a_deux")
	main.share.hurry()
	main.wheels.refresh_button()
	main.refresh_action()
	if not Jeu.flag("a_deux_vu"):
		Jeu.set_flag("a_deux_vu")
		main.hud.toast("Accroche-toi ! « Descendre » te repose au sol", Style.icon("amis"))


func _get_in(id: int) -> void:
	## L'avion est en bout de piste : on y monte, d'où que l'on soit sur l'île.
	_promise = 0
	main._busy = true
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	if main.inside:
		main._leave_room_now()
	main._busy = false
	if _ami(id) and Monture.two(_ami(id).ride.id):
		climb(id)
	await main.voile.open(0.4)


func _along() -> void:
	var a := _ami(driver)
	if a == null or not Monture.two(a.ride.id) or a.ride.guest != main.player:
		get_down(true)


func quay() -> Vector2:
	## Assis dans le bateau d'un ami : où sauter à terre d'ici. Vector2.INF si la terre est trop loin.
	var a := _ami(driver)
	return main.sea.landing() if a and a.ride.id == Navigation.ID else Vector2.INF


func high() -> bool:
	## Trop haut, ou au-dessus de l'eau : on ne descend pas là.
	if quay() != Vector2.INF:
		return false
	var p := main.player.global_position
	return p.y > main.data.height(p.x, p.z) + 1.6 or main.walk.nearest_free(Vector2(p.x, p.z)).x > 999 or main.data.height(p.x, p.z) < IslandData.SEA_LEVEL - 0.3 and main.walk.floor_at(p.x, p.z) < -100.0


func get_down(forced := false) -> void:
	## On descend à côté de l'engin. « forced » : c'est l'autre qui s'est arrêté, ou qui n'est plus là.
	if driver == 0:
		return
	var a := _ami(driver)
	if not forced and (high() or a and a.speed > 3.5):
		Son.play("refus", -8.0)
		main.hud.toast("Attends que l'on soit arrêté, sur la terre ferme", Style.icon("ancre"))
		return
	var land := quay()
	if a and a.ride.guest == main.player:
		a.ride.drop()
	driver = 0
	var p := main.player
	var yaw := p.rotation.y
	p.aboard = null
	p.sitting = false
	p.rotation = Vector3(0, yaw, 0)
	p.avatar.transform = Transform3D.IDENTITY
	main.cam.pilot = Callable()
	var at := p.pos2()
	var side := Vector2(cos(yaw), -sin(yaw))
	var spot := land
	for c: Vector2 in [at - side * 0.8, at + side * 0.8, at - Vector2(sin(yaw), cos(yaw)) * 0.95, at]:
		if spot == Vector2.INF and not main.walk.blocked(c, 0.2):
			spot = c
			break
	if spot == Vector2.INF:
		spot = Vector2(main.walk.nearest_free(at))
	if absf(spot.x) > 999.0:
		spot = Main.START                # l'autre a disparu au-dessus de la mer : on se retrouve sur la plage
	p.teleport(spot, Vector2(sin(yaw), cos(yaw)))
	p.avatar.play_loop("idle", 0.2)
	main.cam.snap()
	main.share.hurry()
	main.wheels.refresh_button()
	main.refresh_action()


func _camera(delta: float) -> Array:
	## En l'air, on regarde derrière l'appareil, comme celui qui le pilote.
	var a := _ami(driver)
	if a == null:
		return [main.cam.cam.global_position, main.player.global_position, 52.0]
	var pos := a.global_position
	_cam_yaw = lerp_angle(_cam_yaw, a.rotation.y, 1.0 - exp(-delta * 3.0))
	var f := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw))
	var want := pos - f * 7.9 + Vector3(0, 4.1, 0)
	if _eye == Vector3.INF:
		_eye = want
	_eye = _eye.lerp(want, 1.0 - exp(-delta * 7.0))
	if maxf(absf(_eye.x), absf(_eye.z)) < main.data.size * 0.5 - 1.0:
		_eye.y = maxf(_eye.y, main.data.height(_eye.x, _eye.z) + 1.4)
	return [_eye, pos + f * 5.0 + Vector3(0, 1.15, 0), 52.0]


# --- inviter à bord ------------------------------------------------------------------------------------------------------------------

func here() -> Array:
	## Les amis que l'on peut emmener en l'air : ceux qui sont sur la même île.
	return main.share.friends.keys().filter(func(id: int) -> bool: return _ami(id) != null and main.share.friends[id].etat == "joue" and not main.share.town.on)


func invite(id: int, k: String) -> void:
	## « Tu montes ? » L'appareil part au bout de la piste, et il l'attend un moment.
	awaited = id
	main.share.one_word({"j": "place", "a": id, "k": k})
	main.hud.toast("On demande à %s" % main.share.friends[id].nom, Style.icon("amis"))


func hears(from: int, d: Dictionary) -> void:
	if not main.share.friends.has(from):
		return
	var nom: String = main.share.friends[from].nom
	if d.has("oui"):
		_answer(from, nom, Protocole.yes(d.oui), Protocole.yes(d.get("occupe", false)))
		return
	var k := Protocole.text(d.get("k"), 12)
	var behind := k == "derriere"
	if behind and Time.get_ticks_msec() - int(_deaf.get(from, -1000000)) < 180000:
		main.share.one_word({"j": "place", "a": from, "oui": false})
		return
	if not behind and not k in ["avion", "helico"] or is_instance_valid(_card) or main.mode != Main.Mode.JEU or main._busy or driver != 0 \
			or behind and (not Monture.two(main.player.ride.id) or main.player.ride.guest != null) or not behind and main.player.floats():
		main.share.one_word({"j": "place", "a": from, "oui": false, "occupe": true})
		return
	if behind:
		_card = CarteDemande.new("%s veut monter derrière toi" % nom, "Tu conduis, il ou elle s'accroche.", main.player.ride.id, "D'accord", "Non merci")
	else:
		_card = CarteDemande.new("%s t'emmène faire un tour" % nom, "En avion, au-dessus de l'île." if k == "avion" else "En hélicoptère, au-dessus de l'île.", k, "Monter à bord", "Non merci")
	_card.answered.connect(func(yes: bool) -> void:
		if is_instance_valid(_card):
			_card.queue_free()
		_card = null
		main.share.one_word({"j": "place", "a": from, "oui": yes})
		if not yes:
			_deaf[from] = Time.get_ticks_msec()
		elif not behind:
			_promise = from
			_promise_t = 30.0)
	main.layer.add_child(_card)
	main.layer.move_child(_card, main.hud.get_index() + 1)
	Son.play("visite", -6.0)


func _answer(from: int, nom: String, yes: bool, busy: bool) -> void:
	if from == awaited:
		# notre invité, au pied de l'appareil
		if not yes:
			awaited = 0
			main.hud.toast(("%s est occupé pour l'instant" if busy else "%s préfère rester au sol") % nom, Style.icon("amis"))
	elif _asked.has(from):
		# celui derrière qui l'on voulait monter
		_asked.erase(from) if yes else _asked.set(from, Time.get_ticks_msec())
		var a := _ami(from)
		if not yes:
			main.hud.toast(("%s est occupé pour l'instant" if busy else "%s préfère rouler seul") % nom, Style.icon("amis"))
		elif _can_climb(from) and a.global_position.distance_to(main.player.global_position) < 9.0:
			climb(from)
		else:
			main.hud.toast("%s est d'accord : rapproche-toi" % nom, Style.icon("amis"))


func aboard_yet() -> bool:
	return awaited == 0 or passenger() == awaited or not main.share.friends.has(awaited)


# --- en solo, un voisin derrière soi ------------------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	_who = who
	if main.share.role != "" or main.inside or Jeu.away() or neighbour != "" or not Monture.two(Vehicules.current()) or main.wheels.why_not() != "" or Habitants.state(who) != "installe":
		return []
	return [{"t": "Tu viens faire un tour ?", "vers": "action:tour"}]


func dialogue(n: String) -> bool:
	if n != "tour":
		return false
	take.call_deferred(_who)
	return true


func take(who: String) -> void:
	## On sort l'engin, et le voisin grimpe derrière.
	main.dlg._finish()
	for n in 90:                         # la conversation finit de se fermer
		if main.mode == Main.Mode.JEU and not main._busy:
			break
		await main.get_tree().process_frame
	var v := main.folk.all.get(who) as Voisin
	if v == null or main.mode != Main.Mode.JEU or neighbour != "":
		return
	if not main.wheels.riding() or not Monture.two(main.player.ride.id):
		if main.wheels.riding():
			main.wheels.step_off()
		main.wheels.toggle(Vehicules.current())
	if not Monture.two(main.player.ride.id):
		return
	_sit_behind(v)
	main.hud.toast("En route ! Range ton engin pour le déposer", Style.icon(main.player.ride.id))


func _sit_behind(v: Voisin) -> void:
	v._stop_effects()
	v.set_process(false)
	v.inter.enabled = false
	neighbour = v.id
	_run = 0.0
	_say = 1.2
	main.player.ride.carry(v, v.rig)
	Jeu.stat("a_deux")


func neighbours() -> Array:
	## En solo, ceux qui monteraient bien dans l'avion : les voisins installés, les meilleurs amis d'abord.
	if main.share.role != "" or Jeu.away() or neighbour != "":
		return []
	var l: Array = main.folk.all.keys().filter(func(w: String) -> bool:
		var v := main.folk.all[w] as Voisin
		return v != null and Habitants.state(w) == "installe" and v.visible and not v.away and v.duty.is_empty())
	l.sort_custom(func(a: String, b: String) -> bool: return Jeu.friendship(a) > Jeu.friendship(b))
	return l.slice(0, 3)


func strap_in() -> void:
	## Le pilote vient de s'installer : le voisin invité prend la place arrière.
	var v := main.folk.all.get(fellow) as Voisin if fellow != "" else null
	fellow = ""
	if v and neighbour == "" and Monture.two(main.player.ride.id):
		_sit_behind(v)


func _tour(delta: float) -> void:
	var v := main.folk.all.get(neighbour) as Voisin
	if v == null or main.player.ride.guest != v or not Monture.two(main.player.ride.id):
		_drop_off()
		return
	_run += main.player.ride.speed * delta
	v.words_left = maxf(0.0, v.words_left - delta)
	v.inter.pos = v.global_position
	_say -= delta
	if _say <= 0.0:
		_say = randf_range(9.0, 15.0)
		if main.player.ride.speed > 1.5 or _run < 1.0:
			v.say(MOTS[0] if _run < 1.0 else MOTS[randi_range(1, MOTS.size() - 1)], 2.8)
			v.rig.set_expression("rieur", 3.0)


func _drop_off() -> void:
	## Le voisin descend, content, à côté de nous.
	var who := neighbour
	neighbour = ""
	var v := main.folk.all.get(who) as Voisin
	if v == null:
		return
	if main.player.ride.guest == v:
		main.player.ride.drop()
	var yaw := main.player.rotation.y
	var at := main.player.pos2()
	var spot := at
	for c: Vector2 in [Vector2(cos(yaw), -sin(yaw)) * 1.0, Vector2(-cos(yaw), sin(yaw)) * 1.0, Vector2(-sin(yaw), -cos(yaw)) * 1.1]:
		if not main.walk.blocked(at + c, 0.22):
			spot = at + c
			break
	if spot == at:
		spot = Vector2(main.walk.nearest_free(at + Vector2(0.6, 0)))
	v.rig.transform = Transform3D(Basis.from_scale(v.rig.scale), Vector3.ZERO)
	v.rotation = Vector3(0, yaw, 0)
	v._warp(spot)
	v.inter.enabled = true
	v.set_process(true)
	v.mode = Villager.Mode.CHOOSING
	v.react("happy")
	if _run > 40.0:
		var day := Clock.today()
		var seen: Dictionary = Jeu.state.get_or_add("tours", {})
		if int(seen.get(who, -1)) != day:
			seen[who] = day
			Jeu.add_friendship(who, 6)
			v.say("Merci pour la balade !", 2.6)


func clear() -> void:
	if driver != 0:
		get_down(true)
	if neighbour != "":
		_drop_off()
	_named.clear()
	_asked.clear()
	awaited = 0
	fellow = ""
	_promise = 0
