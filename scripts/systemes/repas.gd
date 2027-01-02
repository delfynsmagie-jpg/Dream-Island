class_name Repas
extends Systeme
## Faim et soif pendant la partie : le temps qui passe, les petites alertes, l'allure quand on a le ventre vide, et l'eau
## fraîche que l'on boit partout où il y en a : rivière, étang, fontaine, puits.

const LEGER := 1.15                  ## un plat « Pied léger » fait courir un peu plus vite

var _place: Interactable
var _told := [0, 0]                  ## alerte déjà donnée pour chaque jauge : 0 rien, 1 petit creux, 2 vide
var _look := 0.0
var _busy := false
var _spring := Vector2.INF           ## la grande fontaine de la ville


func _setup() -> void:
	_place = Interactable.make("boire", Vector3.ZERO, 1.6, "Boire", "goutte", {}, -1)
	_place.enabled = false
	main.inter.add(_place)
	main.hud.gauges.pressed.connect(open)


func load_world() -> void:
	_told = [0, 0]
	_spring = Vector2.INF
	var id := main.batiments.find("fontaine_etoile") if Jeu.in_town() else ""
	if id != "":
		var c: Vector3 = main.batiments.nodes[id].node.global_position
		_spring = Vector2(c.x, c.z)


func open() -> void:
	## Les jauges se touchent : on voit d'un coup ce que l'on peut manger.
	if main.mode != Main.Mode.JEU or main._busy:
		return
	var p := RepasPanel.new()
	p.eaten.connect(swallow)
	main._open_panel(p)


func swallow(id: String) -> void:
	## Quelque chose vient d'être mangé, depuis le sac ou depuis cette page.
	var g := Ventre.take(id)
	var drink: bool = Ventre.gives(id)[1] > Ventre.gives(id)[0]
	Son.play("boire" if drink else "manger", -3.0)
	main.player.avatar.set_expression("rieur", 2.0)
	main.fx.burst("eau" if drink else "etoile", main.player.global_position + Vector3(0, 0.9, 0), 6)
	for k in 2:
		if g[k] > 0.5:
			main.hud.gauges.pulse(k)
	var e := Effets.start(id)
	Jeu.stat("bouchees")             # « repas » compte déjà ceux des bêtes de la ferme
	main.hud.toast(e if e != "" else ("Que c'est bon ! %s" if not drink else "Quelle fraîcheur ! %s") % Db.item_name(id), Db.icon(id))
	_check(true)


func tick(delta: float) -> void:
	# dans un jeu, tout le monde court à la même vitesse : le ventre vide, certains sauts du Grand Parcours étaient trop longs. Un plat
	# « Pied léger » ne sert que dans la course de l'île, et seul
	var game: bool = main.at_play() or main.recess.step == "jeu"
	var light: bool = Effets.on("pied_leger") and (not game or main.race.running and not main.race.friends)
	main.player.pace = (LEGER if light else 1.0) * (Ventre.LENT if Ventre.empty() and not game else 1.0)
	if not Ventre.on():
		if _place.enabled:
			_place.enabled = false
			main.refresh_action()
		return
	var p := main.player
	var effort := 0.55 if main.inside else 1.0
	if p.swimming:
		effort = 1.5
	elif p.speed > 2.6 and p.ride == null:
		effort = 1.35
	Ventre.pass_time(minf(delta, 0.5), effort)
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_check()
		_offer()


func _check(quiet := false) -> void:
	var v := [Ventre.faim(), Ventre.soif()]
	for k in 2:
		var step := 2 if v[k] <= 0.5 else (1 if v[k] < Ventre.BAS else 0)
		if step > _told[k] and not quiet:
			main.hud.gauges.pulse(k)
			Son.play("ventre" if k == 0 else "bulle", -8.0)
			main.player.avatar.set_expression("pensif", 2.0)
			main.hud.toast([["Tu as un petit creux", "Tu as le ventre vide : tu marches moins vite"], ["Tu commences à avoir soif", "Tu as très soif : tu marches moins vite"]][k][step - 1], Style.icon(["manger", "goutte"][k]))
			if not Jeu.flag("faim_expliquee"):
				Jeu.set_flag("faim_expliquee")
				main.news.push("Un creux, une soif ?", Style.icon("manger"), [[Style.icon("manger"), "Touche les deux barres, en haut, pour manger"], [Style.icon("goutte"), "L'eau de la rivière et des fontaines est gratuite"], [Style.icon("coeur"), "Ce n'est jamais grave : tu marches juste moins vite"]], Style.PECHE, 7.0)
		_told[k] = step


func _offer() -> void:
	## Au bord de l'eau douce, quand on a un peu soif : « Boire ».
	var was := _place.enabled
	_place.enabled = false
	if not main.inside and not main.player.swimming and _thirsty() and main.fishing.water != null and not main.fishing._place.enabled:
		var q := _fresh()
		if q != Vector2.INF:
			var p := main.player.pos2()
			var at := p + (q - p).limit_length(1.0)
			_place.pos = Vector3(at.x, main.player.global_position.y, at.y)
			_place.data["eau"] = q
			_place.enabled = true
	if was != _place.enabled:
		main.refresh_action()


func _thirsty() -> bool:
	## La toute première fois, on peut boire même sans avoir soif : c'est une étape de l'aventure.
	return Ventre.soif() < 92.0 or int(Jeu.state.stats.get("gorgees", 0)) == 0


func spring() -> Vector2:
	## La grande fontaine de la ville, quand on y est.
	return _spring


func _fresh() -> Vector2:
	## Bord d'eau douce devant soi, ou juste à côté ; la mer, elle, ne se boit pas.
	if _spring != Vector2.INF and _spring.distance_to(main.player.pos2()) < 5.2:
		return _spring
	var p := main.player.pos2()
	# devant soi ; et si l'on s'est arrêté, tout près aussi, à côté ou derrière : on se tournera vers elle
	for d: Array in [[0.0, 1.9]] if main.player.speed > 0.6 else [[0.0, 1.9], [PI, 1.5], [PI * 0.5, 1.5], [-PI * 0.5, 1.5]]:
		var q := main.fishing.water.shore(p, main.player.dir.rotated(d[0]), d[1])
		if q != Vector2.INF and main.fishing.water.kind(q) in Eaux.DOUCE:
			return q
	return Vector2.INF


func extras(i: Interactable) -> Array:
	var out := []
	if i.kind == "boire" and i.data.has("pose") and Db.items[i.data.item].has("lum"):
		out.append(["eclairer", "Allumer" if i.data.de.store[i.data.pose].get("off", false) else "Éteindre", "ampoule"])
	if Ventre.on() and _thirsty() and (i.kind == "eau_peche" and _fresh() != Vector2.INF or i.kind == "eau"):
		out.append(["boire", "Boire", "goutte"])
	return out


func second(i: Interactable, k: String) -> bool:
	if k == "eclairer":
		main._toggle_lamp(i)
		return true
	if k != "boire":
		return false
	sip(i.data.get("eau", Vector2(i.pos.x, i.pos.z)))
	return true


func act(i: Interactable) -> bool:
	if i.kind != "boire":
		return false
	sip(i.data.get("eau", Vector2(i.pos.x, i.pos.z)))
	return true


func sip(at: Vector2) -> void:
	## On se penche, on boit dans ses mains.
	if _busy:
		return
	_busy = true
	main._busy = true
	var p := main.player
	p.locked = true
	p.stop_path()
	p.face_toward(Vector3(at.x, p.global_position.y, at.y))
	p.avatar.play_action("pick")
	await main._wait(0.35)
	Son.play("boire", -4.0)
	main.fx.burst("eau", Vector3(at.x, p.global_position.y + 0.15, at.y).lerp(p.global_position + Vector3(0, 0.2, 0), 0.35), 7)
	var g := Ventre.drink()
	main.hud.gauges.pulse(1)
	Jeu.stat("gorgees")
	await main._wait(0.45)
	p.avatar.set_expression("content", 1.6)
	if g[1] > 0.5 and Ventre.soif() > 99.0:
		main.hud.toast("Plus soif du tout", Style.icon("goutte"))
	_check(true)
	p.locked = false
	main._busy = false
	_busy = false
	main.refresh_action()
