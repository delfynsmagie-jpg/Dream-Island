class_name Duel
extends Systeme
## Jouer ensemble aux petits jeux de l'île : skatepark, grand saut, avion, salle de jeux, lumière de minuit… Un ami est là ? Avant de commencer,
## on choisit « Avec Léa » ou « Tout seul ». L'invité reçoit une carte, et tout le monde part en même temps, chacun sur son téléphone. Pendant la
## partie, on voit le score des autres ; à la fin, qui a gagné.

const DIT := 1.6                     ## l'annonce est redite toutes les secondes et demie
const MAX := 5
const PATIENCE := 45.0               ## à la fin, on n'attend pas les autres plus longtemps
const BONUS := 40                    ## piécettes pour le vainqueur d'un duel

var step := ""                       ## « », « attente », « jeu »
var room := {}                       ## {g: le jeu, a: ce qu'il faut savoir en plus, chef, eq: [les joueurs]}
var offer := {}                      ## ce qu'un ami vient d'ouvrir : {id, g, a, eq, t}
var scores := {}                     ## numéro -> [points, a-t-il fini ?]

var _wait_ui: AttenteRecre
var _invite: InviteRecre
var _board: DuelUI
var _tell := 0.0
var _silent := 0.0
var _said := {}
var _last := -1
var _going := false


static func games() -> Dictionary:
	## jeu -> [nom, pictogramme]
	return {"skate": ["Le skatepark", "skateboard"], "saut": ["Le grand saut", "parachute"], "vol": ["Les jeux de l'aéroport", "avion"], "arcade": ["La borne d'arcade", "jeu"],
		"minuit": ["La lumière de minuit", "lune"], "regate": ["La régate", "ancre"], "concours": ["Le concours des animaux", "coupe"], "voyage": ["Partir en voyage", "ancre"]}


static func label(g: String, a: String) -> Array:
	## Le nom et le pictogramme de ce que l'on propose ; pour un voyage, l'endroit où l'on va.
	return ["%s, tous ensemble" % Ensemble.name_of(a), Ensemble.icon_of(a)] if g == "voyage" else games()[g]


func me() -> int:
	return main.share.my_number()


func pals() -> Array:
	## Les amis qui sont là, et qui peuvent jouer.
	return main.share.pals().keys().filter(func(id: int) -> bool: return main.share.pals()[id].has("noeud") and main.share.pals()[id].get("etat", "joue") == "joue")


func can() -> bool:
	return main.share.together() and not Jeu.in_town() and step == ""


func racing() -> bool:
	return step == "jeu"


func name_of(id: int) -> String:
	return Jeu.state.name if id == me() else String(main.share.pals().get(id, {}).get("nom", "?"))


static func names(l: Array) -> String:
	## « Léa », « Léa et Tom », « Léa, Tom et Zoé ».
	if l.size() < 2:
		return String(l[0]) if l.size() == 1 else ""
	return "%s et %s" % [", ".join(l.slice(0, -1)), l[-1]]


func _tell_all(d: Dictionary) -> void:
	main.share.live_say(d.merged({"m": "duel"}))


# --- avant de jouer -------------------------------------------------------------------------------------------------------------------------

func ask(g: String, alone: Callable, plus := "") -> void:
	## Au moment de commencer un jeu : s'il y a un ami, on demande avec qui. « alone » : comme d'habitude, tout seul.
	if not can():
		alone.call()
		return
	var with := await who(games()[g][0])
	if with == 1:
		open(g, plus)
	elif with == 0:
		alone.call()


func who(title: String, line := "", alone := "Comme d'habitude.") -> int:
	## 1 : avec les amis ; 0 : tout seul ; -1 : on ferme la page.
	while main.panel != null or main._busy:
		await main.get_tree().process_frame
	var l := pals().map(name_of)
	var together_ := "Avec %s" % (l[0] if l.size() == 1 else "mes amis")
	var said := {"n": -1}
	var p := ChoixPanel.new(title, ("%s %s là. " % [names(l), "est" if l.size() == 1 else "sont"]) + (line if line != "" else "Vous pouvez jouer ensemble : tout le monde part en même temps, et l'on voit le score de chacun."), Vector2(960, 520))
	p.leaves = true
	p.options.append([together_, "On l'invite, et l'on part ensemble." if l.size() == 1 else "On les invite, et l'on part ensemble.", "amis", func() -> void: said.n = 1, true, Style.MENTHE])
	p.options.append(["Tout seul", alone, "profil", func() -> void: said.n = 0, true, Style.CIEL])
	main._open_panel(p)
	await p.closed
	await main.get_tree().process_frame
	return said.n


func open(g: String, plus := "") -> void:
	if not can():
		return
	step = "attente"
	room = {"g": g, "a": plus, "chef": me(), "eq": [me()]}
	_tell = 0.0
	Son.play("message", -6.0)
	_show()


func _show() -> void:
	if _wait_ui == null:
		_wait_ui = AttenteRecre.new()
		_wait_ui.leave.connect(leave)
		_wait_ui.start.connect(_start)
		main.layer.add_child(_wait_ui)
		main.layer.move_child(_wait_ui, main.hud.get_index() + 1)
	_wait_ui.show_room({"titre": "%s, à plusieurs" % games()[room.g][0] if room.g != "voyage" else label(room.g, room.a)[0], "attend": "On prévient tes amis. Touche « C'est parti ! » quand tout le monde est inscrit."}, room.chef == me(), room.eq.map(name_of))


func leave() -> void:
	if step == "attente":
		_tell_all({"e": "part"})
	_end()


func _end() -> void:
	step = ""
	room = {}
	scores = {}
	_last = -1
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null
	if is_instance_valid(_board):
		_board.queue_free()
	_board = null


func _drop() -> void:
	if is_instance_valid(_invite):
		_invite.queue_free()
	_invite = null


func _free() -> bool:
	return main.mode == Main.Mode.JEU and main.panel == null and not main._busy and not main.at_play() and step == "" and not _going and main.rally.step == "" and main.defis.step == ""


func _spread(from: int) -> void:
	## Un ami propose un jeu : une carte au bas de l'écran, d'où que l'on soit.
	if not _free():
		_said[from] = Time.get_ticks_msec() + 4000
		return
	_said[from] = Time.get_ticks_msec() + 60000
	Son.play("message", -6.0)
	_drop()
	_invite = InviteRecre.new(name_of(from), label(offer.g, offer.a)[0], label(offer.g, offer.a)[1], true)
	_invite.answered.connect(func(yes: bool) -> void:
		_drop()
		if yes:
			join(from))
	main.layer.add_child(_invite)
	main.layer.move_child(_invite, main.hud.get_index() + 1)


func join(from: int) -> void:
	if step != "" or offer.get("id", 0) != from or main._busy or _going:
		main.hud.toast("Cette partie est déjà commencée", Style.icon("chrono"))
		return
	if offer.g == "concours" and Compagnons.current().is_empty():
		main.hud.toast("Viens avec un compagnon qui te suit : c'est lui qui participe", Style.icon("patte"))
		return
	if offer.g == "voyage" and main.both.lacks(offer.a) > 0:
		main.hud.toast("%s s'ouvre au niveau %d : continue ton aventure, tu y es presque" % [Ensemble.name_of(offer.a), main.both.lacks(offer.a)], Style.icon("verrou"))
		return
	step = "attente"
	_silent = 0.0
	_tell = 0.0
	room = {"g": offer.g, "a": offer.a, "chef": from, "eq": [from, me()]}
	_tell_all({"e": "viens", "a": from})
	_show()


# --- le départ ----------------------------------------------------------------------------------------------------------------------------------

func _start() -> void:
	if step != "attente" or room.chef != me() or main._busy or main.mode != Main.Mode.JEU or main.panel != null:
		return
	if room.eq.size() < 2:
		main.hud.toast("Personne n'est encore inscrit. Patiente un peu, ou annule", Style.icon("amis"))
		return
	if room.g == "voyage":
		room["cle"] = Crypto.new().generate_random_bytes(16).hex_encode()      # le mot de passe de notre rendez-vous, là-bas
	_tell_all({"e": "pars", "g": room.g, "a": room.a, "eq": room.eq, "cle": room.get("cle", "")})
	_run()


func _run() -> void:
	if room.g == "voyage":
		var to: String = room.a
		var key := String(room.get("cle", ""))
		_end()
		main.both.depart(to, key)
		return
	step = "jeu"
	scores = {}
	_last = -1
	for id: int in room.eq:
		scores[id] = [0, false]
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null
	_board = DuelUI.new()
	_board.duel = self
	main.layer.add_child(_board)
	_going = true
	if main.inside and room.g != "arcade":
		await main._go_out("")
		while main._busy:
			await main.get_tree().process_frame
	_going = false
	if step != "jeu":
		return
	match String(room.g):
		"skate":
			main.skate.play("skate")
		"saut":
			main.balloon._begin(false)
		"vol":
			main.flight.start_together(room.a)
		"arcade":
			main.treehouse.play_together(room.a)
		"minuit":
			main.midnight.play_together()
		"concours":
			main.contest.start(Array(String(room.a).split(",")))
		"regate":
			main.riddles.race(room.chef != me())
	_watch()


func _watch() -> void:
	## Le jeu n'a pas pu démarrer (on était occupé) : on ne reste pas inscrit pour toujours.
	var t := 0.0
	while step == "jeu" and t < 12.0 and not main.at_play() and main.mode == Main.Mode.JEU:
		await main.get_tree().process_frame
		t += main.get_process_delta_time()
	if step == "jeu" and t >= 12.0:
		quit()


# --- pendant et après ------------------------------------------------------------------------------------------------------------------------------

func points(n: int) -> void:
	## Mon score, tel qu'il est maintenant. Les autres l'apprennent deux fois par seconde, et je le redis de temps en temps : celui qui
	## entre en jeu un peu après les autres le voit aussi.
	if step != "jeu":
		return
	scores[me()] = [n, false]
	if _tell <= 0.0 and n != _last or _tell < -2.5 and n != 0:
		_tell = 0.5
		_last = n
		_tell_all({"e": "pts", "n": n})


func quit() -> void:
	## J'arrête avant la fin.
	if step == "jeu":
		_tell_all({"e": "fuit"})
	_end()


func settle(n: int) -> Array:
	## C'est fini pour moi : j'attends les autres un moment, puis les places. Rend les lignes à ajouter à la page de fin.
	if step != "jeu":
		return []
	scores[me()] = [n, true]
	_tell_all({"e": "fini", "n": n})
	var t := 0.0
	while step == "jeu" and t < PATIENCE and scores.values().any(func(s: Array) -> bool: return not s[1]):
		if is_instance_valid(_board):
			_board.waiting = true
		await main.get_tree().process_frame
		t += main.get_process_delta_time()
	if step != "jeu":
		return []
	var l := scores.keys()
	l.sort_custom(func(a: int, b: int) -> bool: return int(scores[a][0]) > int(scores[b][0]) or int(scores[a][0]) == int(scores[b][0]) and a < b)
	var out := []
	if l.size() > 1:
		var first: int = scores[l[0]][0]
		var even: bool = l.size() > 1 and int(scores[l[1]][0]) == first
		Jeu.stat("duels")
		if l[0] == me() and not even:
			Jeu.stat("duels_gagnes")
			Jeu.earn(BONUS)
			out.append(["coupe", "Tu gagnes devant %s ! +%d piécettes" % [names(l.slice(1).map(name_of)), BONUS]])
		elif even and first == int(scores[me()][0]):
			out.append(["amis", "Égalité ! Il faudra recommencer"])
		else:
			out.append(["amis", "%s gagne cette fois" % name_of(l[0])])
		for id: int in l:
			if id != me():
				out.append(["profil", "%s : %d points" % [name_of(id), int(scores[id][0])]])
	var again := room.duplicate()
	_end()
	_again = again
	return out


var _again := {}                     ## la partie qui vient de finir : « Encore » la rouvre


func replay() -> bool:
	## « Encore » : celui qui avait ouvert rouvre ; les autres sont prévenus dès qu'il l'a fait. Faux si l'on jouait seul.
	var r := _again
	_again = {}
	if r.is_empty() or not main.share.together():
		return false
	if int(r.chef) == me():
		open.call_deferred(r.g, r.a)
	else:
		_said.clear()
		main.hud.toast("Dès que %s relance une partie, on te le dit" % name_of(int(r.chef)), Style.icon("amis"))
	return true


func tick(delta: float) -> void:
	_tell -= delta
	if not offer.is_empty():
		offer.t = float(offer.t) - delta
		if float(offer.t) <= 0.0:
			offer = {}
			_drop()
	if step == "" or not main.share.together():
		if step != "":
			if step == "attente":
				main.hud.toast("Ton ami est reparti", Style.icon("amis"))
				_end()
			else:
				for id: int in scores:
					if id != me():
						scores[id][1] = true
		return
	if step != "attente":
		for id: int in scores:
			if id != me() and not main.share.pals().has(id):
				scores[id][1] = true     # parti : on ne l'attend plus
		return
	if room.chef == me():
		if _tell <= 0.0:
			_tell = DIT
			_tell_all({"e": "ouvert", "g": room.g, "a": room.a, "eq": room.eq})
		return
	_silent += delta
	if _silent > DIT * 5.0 or not main.share.pals().has(room.chef):
		main.hud.toast("La partie a été annulée", Style.icon("chrono"))
		_end()
	elif _tell <= 0.0 and me() not in room.eq:
		_tell = DIT
		_tell_all({"e": "viens", "a": room.chef})


func _process(delta: float) -> void:
	if main != null and main.mode != Main.Mode.JEU and step != "":
		tick(delta)                      # pendant une partie, le monde n'avance pas ; le duel, si


func hears(from: int, d: Dictionary) -> void:
	## Un mot d'un autre joueur. Rien n'est cru sur parole.
	if not main.share.pals().has(from) or Jeu.in_town():
		return
	match Protocole.text(d.get("e"), 8):
		"ouvert":
			var g := Protocole.text(d.get("g"), 12)
			var eq := Protocole.list(d.get("eq"), MAX).filter(func(x: Variant) -> bool: return x is int)
			if not games().has(g) or from not in eq:
				return
			var about := Protocole.text(d.get("a"), 24)
			if g == "voyage" and about != Ensemble.VILLE and about != Nuages.ID and not Voyages.ILES.has(about):
				return
			offer = {"id": from, "g": g, "a": about, "eq": eq, "t": DIT * 3.0}
			if step == "attente" and room.chef == from:
				_silent = 0.0
				if room.eq != eq:
					room.eq = eq
					_show()
			elif step == "attente" and room.chef == me() and room.eq.size() == 1 and from < me() and room.g == g:
				_end()                   # chacun attendait l'autre : on rejoint le premier
				join(from)
			elif step == "" and eq.size() < MAX and Time.get_ticks_msec() > int(_said.get(from, 0)):
				_spread(from)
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
				main.hud.toast("%s a annulé la partie" % name_of(from), Style.icon("chrono"))
				_end()
		"pars":
			if offer.get("id", 0) == from:
				offer = {}
				_drop()
			if step == "attente" and room.chef == from:
				var eq := Protocole.list(d.get("eq"), MAX).filter(func(x: Variant) -> bool: return x is int)
				if me() in eq and from in eq and not main._busy:
					room.eq = eq
					room["cle"] = Protocole.text(d.get("cle"), 40)
					_run()
				else:
					_end()
		"pts":
			if step == "jeu" and scores.has(from) and not scores[from][1]:
				scores[from][0] = Protocole.num(d.get("n"), 0, 9999999)
		"fini":
			if step == "jeu" and scores.has(from):
				scores[from] = [Protocole.num(d.get("n"), 0, 9999999), true]
		"fuit":
			if step == "jeu" and scores.has(from):
				scores[from][1] = true
				main.hud.toast("%s a arrêté" % name_of(from), Style.icon("amis"))
