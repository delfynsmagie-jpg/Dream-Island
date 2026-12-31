class_name Saison
extends RefCounted
## La vraie saison et le temps qu'il fait. La saison vient de la date du téléphone ; la météo se déduit du jour et de l'heure. Il n'y a
## qu'un seul ciel : chez soi, en ville, sur les trois îles, dans les nuages et chez un ami, c'est la même saison et le même temps.

const NOMS := {"printemps": "Printemps", "ete": "Été", "automne": "Automne", "hiver": "Hiver"}
const ORDRE := ["printemps", "ete", "automne", "hiver"]
const METEOS := {
	"soleil": "Grand soleil", "nuages": "Nuageux", "pluie": "Pluie", "orage": "Orage", "brouillard": "Brouillard", "neige": "Neige", "vent": "Grand vent",
}
const POIDS := {
	"printemps": [["soleil", 46], ["nuages", 22], ["pluie", 20], ["brouillard", 6], ["vent", 6]],
	"ete": [["soleil", 62], ["nuages", 13], ["pluie", 8], ["orage", 11], ["vent", 6]],
	"automne": [["soleil", 34], ["nuages", 21], ["pluie", 19], ["brouillard", 12], ["vent", 14]],
	"hiver": [["soleil", 36], ["nuages", 17], ["neige", 35], ["brouillard", 8], ["vent", 4]],
}

const MOIS := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
const JOURS := ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"]
const CIEL := 2612                   ## le même pour tout le monde
const TRANCHE := 2.0                 ## heures : le temps peut changer douze fois dans la journée

static var force_meteo := ""         ## pour les essais et le mode photo
static var force := ""               ## pour les essais : une autre saison que celle du téléphone


static func of(n := -1) -> String:
	## La saison de ce jour-là (numéro de Clock.today) ; celle d'aujourd'hui, si l'on ne dit rien.
	if n < 0 and Jeu.visite.has("saison"):
		return Jeu.visite.saison         # chez un ami, celle de son téléphone
	if force != "":
		return force
	return ORDRE[((int(Clock.date(n).month) - 3 + 12) % 12) / 3]


static func climate() -> String:
	## Les trois îles et les nuages gardent, en plus de la vraie saison, leurs poissons, leurs insectes et leurs fleurs à eux : c'est la
	## saison qu'ils aiment. Ailleurs, « ».
	return Voyages.sheet(Jeu.visite.reve).get("saison", "") if Jeu.dream() and not Jeu.in_town() else ""


static func suits(seasons: Array, now := "") -> bool:
	## Ce qui aime ces saisons-là se trouve-t-il ici en ce moment ?
	return (now if now != "" else of()) in seasons or climate() in seasons


static func slot(hour := -1.0) -> int:
	## Rang de la tranche de la journée, à partir de 5 h.
	return int(fposmod((hour if hour >= 0.0 else Clock.hour) - Clock.MORNING, 24.0) / TRANCHE)


static func weather(n := -1, s := -1) -> String:
	## Le temps qu'il fait là où l'on est. Au Volcan et au Grand Froid, le ciel est le même, mais ce qui en tombe change (voir Cimes.sky).
	return Cimes.sky(_weather(n, s))


static func _weather(n: int, s: int) -> String:
	if force_meteo != "":
		return force_meteo
	if n < 0 and Jeu.visite.has("meteo"):
		return Jeu.visite.meteo          # chez un ami, il fait le temps de chez lui
	var d := n if n >= 0 else Clock.today()
	var k := s if s >= 0 else slot()
	if n < 0 and Clock.tour <= 4 and Fetes.of(d).is_empty():
		return "soleil"                  # les deux premières heures d'une île, il fait toujours beau
	return sky(d, k)


static func sky(n: int, s: int) -> String:
	## Le temps d'un jour donné, le même partout et pour tous. Il tient souvent plusieurs tranches de suite.
	var season := of(n)
	if not Fetes.of(n).is_empty():
		return "neige" if season == "hiver" else "soleil"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|temps" % [CIEL, n])
	var w := Pickups.draw(rng, POIDS[season])
	for i in s:
		if rng.randf() < 0.34:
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


static func label(n := -1) -> String:
	## La date, en petit : « 28 décembre ». Celle du jour change à minuit, comme sur tous les téléphones.
	if n < 0 and Jeu.visite.has("date"):
		return Jeu.visite.date
	return words(n if n >= 0 else Clock.civil())


static func words(n := -1) -> String:
	var d := Clock.date(n)
	return "%s %s" % ["1er" if int(d.day) == 1 else str(int(d.day)), MOIS[int(d.month) - 1]]


static func when(n: int) -> String:
	## Un jour passé, comme on le dit : « aujourd'hui », « hier », « le 21 décembre ».
	var ago := Clock.today() - n
	return "aujourd'hui" if ago <= 0 else ("hier" if ago == 1 else "le " + words(n))


static func brief(n: int) -> String:
	## Le plus court, sous une vignette : « 29 déc. ».
	var d := Clock.date(n)
	return "%d %s" % [int(d.day), ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."][int(d.month) - 1]]


static func ahead(n: int) -> String:
	## Un jour à venir : « aujourd'hui », « demain », « samedi », puis « dimanche 10 janvier ».
	var d := n - Clock.civil()
	if d <= 0:
		return "aujourd'hui"
	var day: String = JOURS[Clock.weekday(n) - 1]
	return "demain" if d == 1 else (day if d < 7 else "%s %s" % [day, words(n)])


static func cap(t: String) -> String:
	## Avec une majuscule : « demain » devient « Demain ».
	return t.left(1).to_upper() + t.substr(1)
