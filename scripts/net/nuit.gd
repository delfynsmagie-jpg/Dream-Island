class_name Nuit
extends RefCounted
## Dormir à plusieurs. Quelqu'un se couche : on demande aux autres. Dès que tout le monde a dit oui, la nuit passe pour tous au même
## instant, et l'on se réveille ensemble. Un seul « pas maintenant », ou un trop long silence, et chacun continue sa soirée.

const PATIENCE := 45.0
const MORNING := 14.0                ## sans nouvelles du matin après ce temps-là, on rouvre les yeux quand même

var share: Partage
var until := -1.0                    ## l'heure demandée ; moins de zéro : personne ne se couche
var by := 0
var yes := {}

var _t := 0.0
var _panel: Question
var _asked := {}                     ## côté joueur : la question qui attend qu'il ait les mains libres
var _dark := false
var _day := {}                       ## le matin, tel que l'annonce celui qui anime


func _init(s: Partage) -> void:
	share = s


func asleep() -> bool:
	return _dark


func forget() -> void:
	## La partie s'arrête : plus personne n'attend personne.
	until = -1.0
	yes.clear()
	_asked = {}
	_day = {"stop": true}
	_shut()


# --- celui qui anime ----------------------------------------------------------------------------------------------------------------

func _everyone() -> Array:
	return [0] + share._playing()


func _name(id: int) -> String:
	return String(Jeu.state.name) if id == 0 else String(share.friends.get(id, {}).get("nom", "Quelqu'un"))


func wish(from: int, h: float) -> bool:
	## Quelqu'un se couche, ou répond oui.
	if _dark or Settings.get_v("clock_real"):
		return false
	if until < 0.0:
		until = h
		by = from
		yes = {}
		_t = PATIENCE
	yes[from] = true
	_tell_all()
	return true


func wake(from: int) -> bool:
	if until < 0.0 or _dark:
		return false
	until = -1.0
	yes = {}
	_send({"g": "non", "nom": _name(from)}, from)
	return true


func frame(delta: float) -> void:
	_offer()
	if until < 0.0 or share.role != "hote" or _dark:
		return
	yes.erase(-1)
	for id: int in yes.keys():
		if id != 0 and not share.friends.has(id):
			yes.erase(id)
	if yes.is_empty():
		until = -1.0
		_send({"g": "non", "nom": ""}, -1)
		return
	_t -= delta
	if _t <= 0.0:
		until = -1.0
		yes = {}
		_send({"g": "tard"}, -1)
		return
	if _everyone().all(func(id: int) -> bool: return yes.has(id)):
		_pass()


func _tell_all() -> void:
	var miss := _everyone().filter(func(id: int) -> bool: return not yes.has(id)).map(func(id: int) -> String: return _name(id))
	for id: int in _everyone():
		_one(id, {"g": "qui", "nom": _name(by), "h": until, "oui": yes.has(id), "n": yes.size(), "tous": _everyone().size(), "reste": miss.slice(0, 6)})


func _one(id: int, d: Dictionary) -> void:
	if id == 0:
		hear(d)
	else:
		share.link.send(id, Protocole.M.NUIT, d)


func _send(d: Dictionary, except: int) -> void:
	for id: int in _everyone():
		if id != except:
			_one(id, d)
	if except == 0:
		_shut()


func _pass() -> void:
	## La nuit passe : le temps avance ici, une seule fois, et tout le monde se réveille avec le même matin.
	var h := until
	until = -1.0
	yes = {}
	_send({"g": "dors"}, 0)
	_dark = true
	await _close_eyes()
	var d := Clock.tour
	Clock.sleep_until(h)
	Ouvrages.rest()
	share.main.works.check()
	share.main.folk.place_all()
	share.main.meteo.refresh()
	share.main.save()
	share.hurry()
	await share.main._wait(0.5)
	var morning := {"g": "jour", "j": Clock.tour, "h": Clock.hour, "neuf": Clock.tour != d}
	_send(morning, 0)
	share.gate.push()
	await _open_eyes(morning)


# --- chacun ---------------------------------------------------------------------------------------------------------------------------

func hear(d: Dictionary) -> void:
	match d.get("g"):
		"qui":
			var l := Protocole.list(d.get("reste"), 6).map(func(x: Variant) -> String: return Protocole.text(x, Protocole.NOM_MAX))
			_asked = {"nom": Protocole.text(d.get("nom"), Protocole.NOM_MAX), "h": Protocole.real(d.get("h"), 0.0, 24.0, 7.0), "oui": Protocole.yes(d.get("oui")), "reste": l, "neuf": true}
			_offer()
		"non", "tard":
			_shut()
			_asked = {}
			var who := Protocole.text(d.get("nom"), Protocole.NOM_MAX)
			share.main.hud.toast("%s n'a pas encore sommeil" % who if who != "" else "Personne ne dort pour l'instant", Style.icon("lune"))
		"dors":
			if not _dark:
				_dark = true
				_day = {}
				_asked = {}
				_sleep()
		"jour":
			_day = {"h": Protocole.real(d.get("h"), 0.0, 24.0, 7.0), "j": Protocole.num(d.get("j"), 1, 999999, 1), "neuf": Protocole.yes(d.get("neuf"))}


func _sleep() -> void:
	await _close_eyes()
	var t := 0.0
	while _day.is_empty() and t < MORNING and share.role == "ami":
		await share.get_tree().process_frame
		t += share.get_process_delta_time()
	if _day.has("h"):
		Clock.hour = _day.h
	share.main.save()
	await _open_eyes(_day)


static func when(h: float) -> String:
	return "jusqu'au matin" if h < 9.0 else "jusqu'à midi" if h < 15.0 else "jusqu'au soir"


func _offer() -> void:
	## La question s'affiche dès que le joueur a les mains libres.
	if _asked.is_empty() or _dark or not _asked.get("neuf", false):
		return
	var main := share.main
	if is_instance_valid(_panel) and _panel._want:
		if _asked.oui or not _panel.get_meta("attend"):
			_panel.close()               # la question a changé : on la remplace dès qu'elle est refermée
		return
	if main.mode != Main.Mode.JEU or main._busy or main.panel != null:
		return
	_asked["neuf"] = false
	var h: float = _asked.h
	if _asked.oui:
		_panel = Question.new("On s'endort…", "On attend encore %s." % Assemblee._and(_asked.reste) if not _asked.reste.is_empty() else "Tout le monde est couché.", "Attendre", "Se relever")
	else:
		_panel = Question.new("On dort aussi ?", "%s voudrait dormir %s. Quand tout le monde a dit oui, la nuit passe pour vous tous." % [_asked.nom, when(h)], "Oui, bonne nuit", "Pas maintenant")
	var mine: bool = _asked.oui
	_panel.set_meta("attend", mine)
	_panel.answered.connect(func(ok: bool) -> void:
		if ok and not mine:
			share.orders.ask("dodo", [h])
		elif not ok:
			_asked = {}
			share.orders.ask("debout"))
	main._open_panel(_panel)


func _shut() -> void:
	if is_instance_valid(_panel) and _panel._want:
		_panel.close()
	_panel = null


func _close_eyes() -> void:
	var main := share.main
	_shut()
	while main._busy:
		await main.get_tree().process_frame
	main._busy = true
	main.player.locked = true
	if main.chantier.active:
		main.chantier.close()
	Son.play("dodo", -3.0)
	Son.music("", 1.2)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(1.1)
	main.mode = Main.Mode.CINEMATIQUE
	main.close_windows()
	main.hud.set_visible_hud(false)


func _open_eyes(d: Dictionary) -> void:
	var main := share.main
	if d.has("stop"):
		_dark = false                    # la partie s'est arrêtée pendant la nuit : quelqu'un d'autre s'occupe du voile
		main._busy = false
		return
	Ventre.night()
	main.day.apply(Clock.hour)
	if main.inside:
		main.room.apply(main.day.night, main.day.sky_color)
	if main.player.sitting:
		main.player.stand_up()
	await main.voile.say("Jour %d. Vous vous réveillez ensemble." % int(d.get("j", Clock.tour)) if d.get("neuf", false) else "Quelques heures plus tard…", 1.4)
	await main.voile.open(0.9)
	main.player.avatar.set_expression("content", 3.0)
	_dark = false
	main._busy = false
	main._start_controls()
	main.refresh_action()
