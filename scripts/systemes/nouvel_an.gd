class_name NouvelAn
extends Systeme
## La dernière nuit de l'année, à la vraie heure : dix secondes comptées en grand, puis un quart d'heure de feu d'artifice, sur l'île
## comme à Belle-Étoile. Qui dormait n'a rien perdu : la première semaine de janvier, une piécette l'attend pour chaque jour de l'année.
## (Les fusées sont celles de la mairie, voir Mairie._firing.)

const COMPTE := 10.0
const FEU := 900.0                   ## durée du feu d'artifice, en secondes
const VEILLE := 43200.0              ## on l'annonce dès midi, la veille
const SEMAINE := 7.0 * 86400.0

static var sky := false              ## le ciel de minuit est en fête
static var minute := false           ## le compte, puis « Bonne année », tiennent l'écran : les autres nouvelles attendent leur tour

var _sign: CompteRebours
var _look := 1.0
var _cheered := 0                    ## l'année déjà fêtée
var _card: Fanfare
var _card_t := 0.0


static func year() -> int:
	## L'année qui commence, ou qui vient de commencer.
	return int(Time.get_datetime_dict_from_unix_time(int(Clock.now()) + 182 * 86400).year)


static func left() -> float:
	## Secondes avant elle ; négatif quand elle est déjà là.
	return float(Time.get_unix_time_from_datetime_dict({"year": year(), "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0})) - Clock.now()


static func days() -> int:
	## Combien de jours elle compte.
	var y := year()
	return 366 if y % 4 == 0 and (y % 100 != 0 or y % 400 == 0) else 365


func _process(delta: float) -> void:
	if main == null:
		return
	if is_instance_valid(_card):
		_card_t -= delta
		if _card_t <= 0.0:
			_card.leave()
			_card = null
	_look -= delta
	if _look > 0.0:
		return
	var l := left()
	_look = 0.05 if absf(l) < 30.0 else 1.0
	sky = l <= 0.0 and l > -FEU
	var seen: bool = main.mode in [Main.Mode.JEU, Main.Mode.DIALOGUE] and Jeu.state.get("started", false)      # une course garde tout l'écran
	minute = seen and l < COMPTE + 2.0 and l > -8.5
	if seen and l > 0.0 and l <= COMPTE:
		_count(ceili(l))
	elif is_instance_valid(_sign):
		_sign.queue_free()
		_sign = null
	if not seen:
		return
	if l <= 0.0 and l > -20.0:
		if _cheered != year():
			_cheered = year()
			_cheer()
	elif l <= -20.0 and l > -SEMAINE:
		_gift()
	elif l > 60.0 and l < VEILLE:
		_announce()


func _free() -> bool:
	return main.mode == Main.Mode.JEU and not main._busy and main.panel == null and not main.player.locked and not main.news.busy()


func _announce() -> void:
	var c: Dictionary = Jeu.state.calendrier
	if int(c.get("an_dit", 0)) == year() or not _free():
		return
	c["an_dit"] = year()
	main.news.push("Ce soir, à minuit", Style.icon("eclat"), [[Style.icon("chrono"), "On compte les dix dernières secondes de l'année, tous ensemble"], [Style.icon("oeil"), "Puis un grand feu d'artifice, sur l'île et à Belle-Étoile"]], Style.SOLEIL, 7.0)


func _count(n: int) -> void:
	if not is_instance_valid(_sign):
		_sign = CompteRebours.new()
		_sign.word = "Bientôt %d…" % year()
		main.layer.add_child(_sign)
		main.layer.move_child(_sign, main.hud.get_index() + 1)
	if _sign.n != n:
		_sign.n = n
		Son.play("tic", 0.0, 0.8 if n > 3 else 1.0)
		if n <= 3:
			Settings.vibrate(20)


func _cheer() -> void:
	## Minuit !
	_card = Fanfare.new("Bonne année %d !" % year(), "Sors vite : le ciel est en fête" if main.inside else "Lève les yeux : le ciel est en fête")
	_card_t = 8.0
	main.layer.add_child(_card)
	main.layer.move_child(_card, main.hud.get_index() + 1)
	Son.play("cloches", -2.0)
	Son.play("bravo", -3.0)
	Settings.vibrate(60)
	main.player.avatar.set_expression("rieur", 8.0)
	var p := main.player.global_position
	for k in 3:
		main.fx.burst(["etoile", "petale", "coeur"][k], p + Vector3([-0.8, 0.8, 0.0][k], 1.7, 0.2), 16)
	if main.inside:
		return
	# les voisins tout proches s'en réjouissent aussi
	var near: Array = main.folk.all.values().filter(func(v: Variant) -> bool: return v is Voisin and v.visible and not v.away and v.global_position.distance_to(p) < 18.0)
	for v: Voisin in near.slice(0, 5):
		v.react("happy")
		v.say("Bonne année !", 4.0)


func _gift() -> void:
	## Une fois par partie : une piécette pour chaque jour qui vient.
	var c: Dictionary = Jeu.state.calendrier
	if int(c.get("an", 0)) == year() or not _free() or Jeu.guest() and not Jeu.partner() or Jeu.loose():
		return
	c["an"] = year()
	Jeu.earn(days())
	Son.play("quete", -4.0)
	main.news.push("Bonne année %d !" % year(), Style.icon("cadeau"), [[Style.icon("songe"), "%d piécettes : une pour chaque jour de l'année" % days()]], Style.SOLEIL, 6.0)
	main.save()


func clear() -> void:
	if is_instance_valid(_sign):
		_sign.queue_free()
	_sign = null
	minute = false
