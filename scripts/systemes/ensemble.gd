class_name Ensemble
extends Systeme
## Partir en voyage à plusieurs : l'un choisit où l'on va, les autres reçoivent une carte et disent oui d'un toucher. Tout le monde quitte l'île
## en même temps, et l'on se retrouve là-bas (voir Rencontre). La visite s'arrête là : chacun part de chez soi, et rentre chez soi.
## Destinations : le nom d'une île à ressources, « nuages », ou « ville ».

const VILLE := "ville"

var _busy := false


static func name_of(to: String) -> String:
	return Ville.NOM if to == VILLE else String(Voyages.sheet(to).nom)


static func icon_of(to: String) -> String:
	return "paquebot" if to == VILLE else ("nuage" if to == Nuages.ID else "ancre")


static func missing(to: String, own := 0) -> int:
	## Le niveau qu'il me faudrait pour y aller, 0 si je peux. Chez un ami, le niveau est celui de son île : ici, on regarde le mien.
	var mine := own if own > 0 else Jeu.level()
	var key: String = "ville" if to == VILLE else ("nuages" if to == Nuages.ID else String(Voyages.ILES[to].get("cle", "voyages")))
	var need := int(Db.cles.get(key, 1))
	return 0 if mine >= need or Jeu.creative() else need


func ask(to: String, alone: Callable) -> void:
	## Au moment de partir : s'il y a un ami, on demande avec qui.
	if not main.duel.can() or Jeu.dream():
		alone.call()
		return
	var with := await main.duel.who(name_of(to), "On part en même temps, et l'on se retrouve là-bas.", "Tes amis restent sur l'île, et toi, tu pars." if Salon.on() else "La visite s'arrête : chacun rentre chez soi, et tu pars de ton côté.")
	if with == 1:
		main.duel.open("voyage", to)
	elif with == 0:
		if Salon.on():
			alone.call()
		else:
			depart(to, "")


func depart(to: String, key: String) -> void:
	## On quitte l'île que l'on partage, puis on part de chez soi. « key » : le mot de passe de notre rendez-vous ; vide, on part seul.
	if _busy:
		return
	_busy = true
	if not Salon.on():
		main.voile.aim(Vector2(0.5, 0.5))
		if Jeu.guest():
			main.share.go_home_first()
		else:
			await main._wait(0.8)        # celui qui recevait laisse partir les autres d'abord
			main.share.close("")
		if not await _at_home():
			_busy = false
			return
	main.share.trip.pass_key = key
	if to == VILLE:
		main.city.go()
	elif to == Nuages.ID:
		await main.travel.go(Nuages.ID, true)
	elif Voyages.ILES.has(to):
		main.travel.leave_for(to, true)
	_busy = false


func lacks(to: String) -> int:
	return missing(to, main.share.own_level if Jeu.guest() and not Jeu.partner() else 0)


func _at_home() -> bool:
	## Vrai quand on est de retour sur sa propre île, prêt à repartir.
	var t := 0.0
	while t < 60.0:
		await main.get_tree().process_frame
		t += minf(main.get_process_delta_time(), 0.12)
		if not Jeu.guest() and main.share.role == "" and main.mode == Main.Mode.JEU and not main._busy and main.panel == null and main.voile.is_open() and not Jeu.dream():
			await main._wait(0.25)
			return true
	return false
