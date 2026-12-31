class_name Rallye
extends Systeme
## Les courses du Circuit Étincelle contre ses amis. L'un ouvre la course au comptoir, les autres sont prévenus et rejoignent d'où ils sont ;
## des habitants complètent la grille. Chacun conduit sur son téléphone et dit aux autres où il est ; celui qui a ouvert conduit aussi les
## habitants, et c'est lui qui donne le classement final, pour que tout le monde voie le même podium.

const MAX := 6
const DIT := 2.0                     ## l'annonce est redite toutes les deux secondes
const PAS := 0.12                    ## et la place sur la piste, huit fois par seconde
const PATIENCE := 24.0               ## après le premier arrivé, on n'attend pas les autres plus longtemps

var step := ""                       ## « », « attente », « course »
var room := {}                       ## {s: la course, chef: qui l'a ouverte, eq: [les joueurs]}
var offer := {}                      ## la course qu'un ami vient d'ouvrir : {id, s, eq, t}
var grid: Array = []                 ## la grille de départ : [numéro d'un joueur ou nom d'habitant, …, couleur]
var final: Array = []                ## les places, dites par le chef : numéros de grille, du premier au dernier

var _race: GrandPrix
var _wait_ui: AttenteRecre
var _invite: InviteRecre
var _tell := 0.0
var _silent := 0.0
var _said := {}
var _first := -1.0                   ## depuis combien de temps le premier joueur est arrivé
var _going := false
var _there := {}                     ## ceux dont la piste est déjà affichée


func me() -> int:
	return main.share.me


func can() -> bool:
	## Une partie privée, sur l'île, avec au moins un ami.
	return main.share.role != "" and not Jeu.in_town() and not crew().is_empty()


func crew() -> Array:
	return main.share.friends.keys().filter(func(id: int) -> bool: return main.share.friends[id].etat == "joue")


func racing() -> bool:
	return step == "course" and is_instance_valid(_race)


func say(d: Dictionary) -> void:
	main.share.race_say(d)


func _name(id: int) -> String:
	return Jeu.state.name if id == me() else String(main.share.friends.get(id, {}).get("nom", "?"))


# --- se retrouver ------------------------------------------------------------------------------------------------------------------------

func open(sort: String) -> void:
	## Au comptoir : on ouvre la course, et l'on attend.
	if step != "" or not can():
		return
	step = "attente"
	room = {"s": sort, "chef": me(), "eq": [me()]}
	_tell = 0.0
	Son.play("message", -6.0)
	_show()


func _titled() -> Dictionary:
	return {"titre": "%s, entre amis" % Rollers.NOMS[room.s], "attend": "On prévient tes amis. Tu peux partir quand tu veux : des habitants complètent la grille."}


func _show() -> void:
	if _wait_ui == null:
		_wait_ui = AttenteRecre.new()
		_wait_ui.leave.connect(leave)
		_wait_ui.start.connect(_start)
		main.layer.add_child(_wait_ui)
		main.layer.move_child(_wait_ui, main.hud.get_index() + 1)
	_wait_ui.show_room(_titled(), room.chef == me(), room.eq.map(_name))


func leave() -> void:
	if step == "attente":
		say({"c": "part"})
	_end()


func _end() -> void:
	step = ""
	room = {}
	grid = []
	final = []
	_first = -1.0
	_race = null
	_going = false
	_there = {}
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null


func _drop() -> void:
	if is_instance_valid(_invite):
		_invite.queue_free()
	_invite = null


func _spread(from: int, sort: String) -> void:
	## Un ami ouvre une course : une carte au bas de l'écran, d'où que l'on soit sur l'île.
	if main.mode != Main.Mode.JEU or main.panel != null or main._busy or main.at_play() or main.dive.playing != "":
		_said[from] = Time.get_ticks_msec() + 12000
		return
	_said[from] = Time.get_ticks_msec() + 90000
	Son.play("message", -6.0)
	_drop()
	_invite = InviteRecre.new(_name(from), "%s, au Circuit Étincelle" % Rollers.NOMS[sort], sort)
	_invite.answered.connect(func(yes: bool) -> void:
		_drop()
		if yes:
			join(from))
	main.layer.add_child(_invite)
	main.layer.move_child(_invite, main.hud.get_index() + 1)


func join(from: int) -> void:
	if step != "" or offer.get("id", 0) != from or main._busy or _going:
		main.hud.toast("Cette course est déjà partie", Style.icon("chrono"))
		return
	var sort: String = offer.s
	_going = true
	main.wheels.step_off()
	if main.inside and (main.skates.track() == null or main.skates.sort_here() != sort):
		if not LieuSpecial.is_one(main.room.lieu):
			await main._go_out("")
	if main.skates.track() == null or main.skates.sort_here() != sort:
		await main._go_in(Rollers.LIEUX[sort])
	_going = false
	if main.skates.track() == null or offer.get("id", 0) != from:
		main.hud.toast("Cette course est déjà partie", Style.icon("chrono"))
		return
	step = "attente"
	_silent = 0.0
	room = {"s": sort, "chef": from, "eq": [from, me()]}
	say({"c": "viens", "a": from})
	_show()


# --- le départ ---------------------------------------------------------------------------------------------------------------------------

func _start() -> void:
	if step != "attente" or room.chef != me() or main._busy or main.mode != Main.Mode.JEU or main.panel != null:
		return
	var l: Array = []
	var ai := main.skates.rivals()
	var humans: Array = room.eq.duplicate()
	humans.shuffle()
	for q: Dictionary in ai.slice(0, MAX - humans.size()):
		l.append([Db.habitants.find_key(q.fiche), snappedf(float(q.force), 0.01), l.size() % 6])
	for id: int in humans:
		l.append([id, 0.0, l.size() % 6])
	say({"c": "pars", "s": room.s, "g": l})
	_run(l)


func _run(l: Array) -> void:
	step = "course"
	grid = l
	final = []
	_first = -1.0
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null
	main.skates.start(_runners())


func _runners() -> Array:
	var out: Array = []
	for q: Array in grid:
		if q[0] is int:
			var a: Ami = main.share.friends.get(q[0], {}).get("noeud")
			var look: Dictionary = Jeu.state.look if q[0] == me() else (a.avatar.look if a else Avatar.default_look())
			out.append({"nom": _name(q[0]), "look": look, "couleur": int(q[2]), "moi": q[0] == me(), "qui": q[0], "loin": q[0] != me()})
		else:
			out.append({"nom": Db.habitants[q[0]].nom, "fiche": Db.habitants[q[0]], "force": float(q[1]), "couleur": int(q[2]), "loin": room.chef != me()})
	return out


func bind(r: GrandPrix) -> void:
	_race = r


func all_ready() -> void:
	## Un téléphone affiche la piste plus vite qu'un autre : chacun dit qu'il est prêt et attend les autres, dix secondes au plus. Les
	## feux s'allument alors en même temps pour tout le monde.
	_there[me()] = true
	var t0 := Time.get_ticks_msec()
	var next := t0
	while racing() and Time.get_ticks_msec() - t0 < 10000 and not grid.all(func(q: Array) -> bool: return not q[0] is int or _there.has(q[0]) or not main.share.friends.has(q[0])):
		if Time.get_ticks_msec() >= next:
			next += 400
			say({"c": "pret"})
			if next - t0 > 1500 and main.skates.ui:
				main.skates.ui.big("On attend les autres…", Color.WHITE, 0.5)
		await main.get_tree().process_frame
	if racing():
		say({"c": "pret"})


func checked(from: int, d: Dictionary) -> Array:
	## La grille annoncée, remise au propre ; vide si quelque chose ne va pas.
	var out: Array = []
	for q: Variant in Protocole.list(d.get("g"), MAX):
		if not q is Array or q.size() != 3:
			return []
		var c := Protocole.num(q[2], 0, 5)
		if q[0] is int:
			if q[0] != me() and not main.share.friends.has(q[0]):
				return []
			out.append([q[0], 0.0, c])
		elif q[0] is String and Db.habitants.has(q[0]):
			out.append([q[0], Protocole.real(q[1], 0.0, 1.0), c])
		else:
			return []
	var who := out.map(func(q: Array) -> Variant: return q[0])
	return out if out.size() == MAX and me() in who and from in who else []


# --- en course ---------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if main == null:
		return
	if not offer.is_empty():
		offer.t = float(offer.t) - delta
		if float(offer.t) <= 0.0:
			offer = {}
	if step == "":
		return
	if main.share.role == "" or Jeu.in_town():
		_end()
		return
	if step == "attente":
		_wait(delta)
	elif racing():
		_race_on(delta)
	elif main.skates.step == "":
		_end()


func _wait(delta: float) -> void:
	_tell -= delta
	if main.skates.track() == null or main.skates.sort_here() != room.s:
		if not main._busy:
			leave()
		return
	if room.chef == me():
		var here: Array = room.eq.filter(func(id: int) -> bool: return id == me() or main.share.friends.has(id))
		if here.size() != room.eq.size():
			room.eq = here
			_show()
		if crew().is_empty():
			leave()
			main.hud.toast("Ton ami est reparti", Style.icon("amis"))
			return
		if _tell <= 0.0:
			_tell = DIT
			say({"c": "ouvert", "s": room.s, "eq": room.eq})
	else:
		_silent += delta
		if _silent > DIT * 5.0 or not main.share.friends.has(room.chef):
			main.hud.toast("La course a été annulée", Style.icon("chrono"))
			_end()
			return
		if _tell <= 0.0 and me() not in room.eq:
			_tell = DIT
			say({"c": "viens", "a": room.chef})


static func pack(r: Dictionary) -> Array:
	## Un coureur, en quelques nombres : distance, écart, vitesse, et ce qu'il est en train de faire.
	var f := int(r.boost > 0.0) | int(r.pad > 0.0) << 1 | int(r.trip > 0.0) << 2 | int(r.slide < 0.0) << 3 | int(r.slide > 0.0) << 4 | int(r.air >= 0.0) << 5 | int(r.trick >= 0.0) << 6
	return [snappedf(r.s, 0.01), snappedf(r.u, 0.01), snappedf(r.v, 0.01), f]


func _race_on(delta: float) -> void:
	_tell -= delta
	for k in _race.racers.size():
		var r: Dictionary = _race.racers[k]
		if int(r.qui) > 0 and int(r.qui) != me() and not main.share.friends.has(int(r.qui)) and not r.get("parti", false):
			r["parti"] = true
			r.node.visible = false
			main.hud.toast("%s a quitté la course" % r.nom, Style.icon("amis"))
	if room.chef != me() and not main.share.friends.has(room.chef):
		# celui qui menait est parti : le plus petit numéro qui reste prend le relais
		var left := _race.racers.filter(func(r: Dictionary) -> bool: return int(r.qui) > 0 and not r.get("parti", false)).map(func(r: Dictionary) -> int: return r.qui)
		room.chef = left.min()
		if room.chef == me():
			for r in _race.racers:
				if int(r.qui) == 0:
					r.loin = false
	if not _race.running:
		return
	if _tell <= 0.0:
		_tell = PAS
		var d := {"c": "la", "p": pack(_race.me)}
		if room.chef == me():
			d["x"] = range(_race.racers.size()).filter(func(k: int) -> bool: return int(_race.racers[k].qui) == 0).map(func(k: int) -> Array: return [k] + pack(_race.racers[k]))
		say(d)
	if room.chef == me() and final.is_empty():
		var humans := _race.racers.filter(func(r: Dictionary) -> bool: return int(r.qui) > 0 and not r.get("parti", false))
		var home := humans.filter(func(r: Dictionary) -> bool: return float(r.end) >= 0.0)
		if not home.is_empty():
			_first = maxf(0.0, _first) + delta
			if home.size() == humans.size() and _first > 1.2 or _first > PATIENCE:
				_close()


func _close() -> void:
	## Le classement, pour tout le monde : ceux qui sont arrivés, dans l'ordre de leur temps ; puis les autres, selon leur avance.
	var l := range(_race.racers.size())
	l.sort_custom(func(a: int, b: int) -> bool:
		var x: Dictionary = _race.racers[a]
		var y: Dictionary = _race.racers[b]
		if x.get("parti", false) != y.get("parti", false):
			return y.get("parti", false)
		if (float(x.end) >= 0.0) != (float(y.end) >= 0.0):
			return float(x.end) >= 0.0
		return float(x.end) < float(y.end) if float(x.end) >= 0.0 else float(x.s) > float(y.s))
	final = l
	say({"c": "ordre", "o": l})
	say({"c": "ordre", "o": l})
	_settle_now()


func _settle_now() -> void:
	if racing() and float(_race.me.end) < 0.0:
		_race.stop_me()


func home(t: float) -> void:
	## Je passe la ligne : mon temps, pour les autres.
	say({"c": "fini", "t": snappedf(t, 0.01)})


func settle() -> void:
	## Après l'arrivée : on attend les derniers, puis chacun prend la place que le chef a dite.
	var r := _race
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(r) and final.is_empty() and Time.get_ticks_msec() - t0 < int((PATIENCE + 8.0) * 1000.0):
		if main.skates.ui:
			main.skates.ui.big("On attend les autres…", Color.WHITE, 0.5)
		await main.get_tree().process_frame
	if not is_instance_valid(r):
		return
	r.close_ranks()
	if final.size() == r.racers.size():
		var last := 0.0
		for k in final.size():
			var q: Dictionary = r.racers[final[k]]
			q.place = k + 1
			q.end = maxf(float(q.end), last + 0.01)      # les temps suivent toujours les places
			last = q.end


func over() -> void:
	## Le podium est passé : la course est rangée.
	if step == "course":
		_end()


func again(boss: bool) -> void:
	## « Encore » : celui qui avait ouvert rouvre ; les autres le rejoignent dès qu'il l'a fait.
	if boss:
		open(main.skates.sort_here())
	else:
		_said.clear()
		main.hud.toast("Dès que la prochaine course s'ouvre, on te le dit", Style.icon("amis"))


# --- ce que disent les autres ------------------------------------------------------------------------------------------------------------

func hears(from: int, d: Dictionary) -> void:
	if not main.share.friends.has(from) or Jeu.in_town():
		return
	match Protocole.text(d.get("c"), 8):
		"ouvert":
			var s := Protocole.text(d.get("s"), 8)
			var eq := Protocole.list(d.get("eq"), MAX).filter(func(x: Variant) -> bool: return x is int)
			if s not in Rollers.SORTES or from not in eq:
				return
			offer = {"id": from, "s": s, "eq": eq, "t": DIT * 3.0}
			if step == "attente" and room.chef == from:
				_silent = 0.0
				if room.eq != eq:
					room.eq = eq
					_show()
			elif step == "attente" and room.chef == me() and room.eq.size() == 1 and from < me():
				# deux courses ouvertes en même temps : la sienne gagne, on la rejoint
				_end()
				if s == main.skates.sort_here():
					join(from)
			elif step == "" and eq.size() < MAX and Time.get_ticks_msec() > int(_said.get(from, 0)):
				_spread(from, s)
		"viens":
			if step == "attente" and room.chef == me() and Protocole.num(d.get("a"), 0, 1 << 30) == me() and from not in room.eq and room.eq.size() < MAX:
				room.eq.append(from)
				_tell = 0.0
				Son.play("message", -6.0)
				_show()
		"part":
			if offer.get("id", 0) == from:
				offer = {}
				_drop()
			if step == "attente" and room.chef == me():
				room.eq.erase(from)
				_show()
			elif step == "attente" and room.chef == from:
				main.hud.toast("%s a annulé la course" % _name(from), Style.icon("chrono"))
				_end()
		"pars":
			if offer.get("id", 0) == from:
				offer = {}
				_drop()
			if step == "attente" and room.chef == from and not main._busy:
				var l := checked(from, d)
				if l.is_empty() or Protocole.text(d.get("s"), 8) != room.s:
					_end()
				else:
					_run(l)
		"pret":
			if step != "":
				_there[from] = true
		"la":
			if racing():
				_hear_place(from, d)
		"fini":
			if racing():
				for r in _race.racers:
					if int(r.qui) == from and float(r.end) < 0.0:
						r.end = Protocole.real(d.get("t"), 1.0, 900.0)
						r.place = 1 + _race.racers.filter(func(o: Dictionary) -> bool: return o != r and float(o.end) >= 0.0).size()
		"ordre":
			if racing() and room.chef == from and final.is_empty():
				var o := Protocole.list(d.get("o"), MAX).filter(func(x: Variant) -> bool: return x is int and x >= 0 and x < _race.racers.size())
				var one := {}
				for k: int in o:
					one[k] = true
				if one.size() == _race.racers.size():
					final = o
					_settle_now()


func _hear_place(from: int, d: Dictionary) -> void:
	for r in _race.racers:
		if int(r.qui) == from:
			_race.far(r, Protocole.list(d.get("p"), 4))
	if room.chef != from:
		return
	for q: Variant in Protocole.list(d.get("x"), MAX):
		if q is Array and q.size() == 5 and q[0] is int and q[0] >= 0 and q[0] < _race.racers.size() and int(_race.racers[q[0]].qui) == 0:
			_race.far(_race.racers[q[0]], q.slice(1))
