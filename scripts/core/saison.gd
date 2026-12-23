class_name Saison
extends RefCounted
## Calendrier de l'île : saisons, météo, jours de fête. Tout se déduit du jour et de la graine de l'île,
## si bien que deux amis sur la même île voient le même temps.

const NOMS := {"printemps": "Printemps", "ete": "Été", "automne": "Automne", "hiver": "Hiver"}
const ORDRE := ["printemps", "ete", "automne", "hiver"]
const LONG := 7                      ## jours de jeu par saison
const METEOS := {
	"soleil": "Grand soleil", "nuages": "Nuageux", "pluie": "Pluie", "orage": "Orage", "brouillard": "Brouillard", "neige": "Neige", "vent": "Grand vent",
}
const POIDS := {
	"printemps": [["soleil", 46], ["nuages", 22], ["pluie", 20], ["brouillard", 6], ["vent", 6]],
	"ete": [["soleil", 62], ["nuages", 13], ["pluie", 8], ["orage", 11], ["vent", 6]],
	"automne": [["soleil", 34], ["nuages", 21], ["pluie", 19], ["brouillard", 12], ["vent", 14]],
	"hiver": [["soleil", 36], ["nuages", 17], ["neige", 35], ["brouillard", 8], ["vent", 4]],
}

static var force_meteo := ""         ## pour les essais et le mode photo


static func real() -> bool:
	return bool(Settings.get_v("clock_real"))


static func date() -> Dictionary:
	## Date réelle, avec une journée qui commence à 5 h comme dans le jeu.
	return Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60 - 5 * 3600))


static func year_day(day := -1) -> int:
	## Jour de l'année du jeu, de 1 à 28. Avec l'heure réelle, on ramène la vraie date à ce calendrier.
	if real() and day < 0:
		var d := date()
		var season := ORDRE.find(of())
		# position dans la vraie saison, ramenée à sept jours
		var m: int = (int(d.month) - 3 + 12) % 3
		return season * LONG + clampi(int((m * 30 + int(d.day) - 1) / 13.0), 0, LONG - 1) + 1
	return (maxi(day if day >= 0 else Clock.day, 1) - 1) % (LONG * 4) + 1


static func of(day := -1) -> String:
	if day < 0 and Jeu.visite.has("saison"):
		return Jeu.visite.saison         # une île rêvée vit toujours la même saison
	if real() and day < 0:
		return ORDRE[((int(date().month) - 3 + 12) % 12) / 3]
	return ORDRE[(year_day(day) - 1) / LONG]


static func day_in(day := -1) -> int:
	## Rang du jour dans sa saison, de 1 à 7.
	return (year_day(day) - 1) % LONG + 1


static func slot(hour := -1.0) -> int:
	## Matin, après-midi, soir et nuit : le temps peut changer trois fois par jour.
	var h := hour if hour >= 0.0 else Clock.hour
	return 0 if h >= 5.0 and h < 12.0 else (1 if h >= 12.0 and h < 18.0 else 2)


static func weather(day := -1, s := -1) -> String:
	if force_meteo != "":
		return force_meteo
	if day < 0 and Jeu.visite.has("meteo"):
		return Jeu.visite.meteo          # chez un ami, il fait le temps de chez lui
	var d := day if day >= 0 else Clock.day
	var k := s if s >= 0 else slot()
	var season := of(day)
	var e := Fetes.of(d)
	if not e.is_empty():
		return "neige" if season == "hiver" else "soleil"
	if d <= 2 and not real():
		return "soleil"
	var g := int(Jeu.monde.graine) if Jeu.monde else 1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|temps" % [g, d if not real() else Clock._real_day()])
	var w := Pickups.draw(rng, POIDS[season])
	# le temps du matin tient souvent toute la journée
	for i in k:
		if rng.randf() < 0.38:
			w = Pickups.draw(rng, POIDS[season])
	return w


static func raining(day := -1, s := -1) -> bool:
	return weather(day, s) in ["pluie", "orage"]


static func icon(hour := -1.0) -> Texture2D:
	## Icône du temps qu'il fait, soleil ou lune compris.
	var w := weather()
	if w in ["soleil"]:
		var m := Clock.moment()
		return Style.icon("aube" if m == "aube" else ("lune" if m == "nuit" else "soleil"))
	return Style.icon({"nuages": "nuage", "brouillard": "brouillard"}.get(w, w))


static func color(w := "") -> Color:
	if w == "":
		w = weather()
	if w == "soleil":
		return {"aube": Color("#ff9f7a"), "nuit": Style.LAVANDE}.get(Clock.moment(), Color("#f7b531"))
	return {"nuages": Color("#8fa0c8"), "pluie": Color("#5b9be0"), "orage": Color("#8c6fd8"), "brouillard": Color("#a7aebf"), "neige": Color("#7cc4ea"), "vent": Color("#63b8a6")}[w]


static func label(day := -1) -> String:
	if day < 0 and Jeu.visite.has("date"):
		return Jeu.visite.date
	if day < 0 and Jeu.visite.has("saison"):
		return NOMS[Jeu.visite.saison]
	return "%s %d" % [NOMS[of(day)], day_in(day)]
