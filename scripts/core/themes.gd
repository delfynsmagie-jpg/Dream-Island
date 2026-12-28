class_name Themes
extends RefCounted
## Les fêtes de la vraie vie. Le calendrier du téléphone décide seul : l'île s'habille le premier matin et se déshabille
## le dernier soir. C'est du décor, rien de plus : rien n'est ajouté à la partie, et rien n'y bouge.

const TOUS := {
	"noel": {"nom": "Noël", "saison": "hiver", "icone": "neige", "couleur": "#e0453f", "dates": "du 25 au 31 décembre", "cadeau": "sapin_lumineux", "titre": "Joyeux Noël !",
		"mot": "{nom},\n\nCette nuit, il a neigé des rubans. Les toits sont blancs, les portes ont mis leur couronne, et il y a un grand sapin tout près de chez toi.\n\nTout restera en place jusqu'au 31 décembre. Tes affaires, elles, n'ont pas bougé d'un millimètre.\n\nJ'ai glissé un petit sapin dans l'enveloppe. Il a fallu une grande enveloppe.\n\nToute l'île"},
	"halloween": {"nom": "Halloween", "saison": "automne", "icone": "lune", "couleur": "#e8763a", "dates": "du 25 au 31 octobre", "cadeau": "citrouille", "titre": "Joyeux Halloween !",
		"mot": "{nom},\n\nCe matin, les citrouilles souriaient déjà. Le soir, les fantômes sortent : ils sont très timides, alors approche doucement.\n\nTout restera en place jusqu'au 31 octobre, puis chacun rentrera dans son grenier. Tes affaires n'ont pas bougé.\n\nVoici une citrouille. Elle promet de ne rien dire.\n\nToute l'île"},
	"paques": {"nom": "Pâques", "saison": "printemps", "icone": "fleur", "couleur": "#e58aa8", "dates": "la semaine de Pâques", "cadeau": "oeuf_fleuri", "titre": "Joyeuses Pâques !",
		"mot": "{nom},\n\nLes cloches sont passées très tôt. Elles ont semé des œufs partout, accroché des fanions aux toits, et taillé des lapins dans les buis.\n\nTout restera en place jusqu'au lundi de Pâques. Tes affaires n'ont pas bougé.\n\nCet œuf-là est pour toi. Il n'a pas encore éclos. On attend.\n\nToute l'île"},
}

static var force := ""               ## pour les essais : « noel », « halloween », « paques » ou « aucun »


static func now() -> String:
	## Fête en cours aujourd'hui, ou « ».
	if force != "":
		return "" if force == "aucun" else force
	return on(Time.get_date_dict_from_system())


static func on(d: Dictionary) -> String:
	var day := int(d.day)
	if int(d.month) == 12 and day >= 25:
		return "noel"
	if int(d.month) == 10 and day >= 25:
		return "halloween"
	var e := easter(int(d.year))
	var left := _days(d) - _days({"year": d.year, "month": e[0], "day": e[1]})
	return "paques" if left >= -7 and left <= 1 else ""


static func easter(y: int) -> Array:
	## Dimanche de Pâques : [mois, jour] (calcul grégorien de Meeus).
	var a := y % 19
	var b := y / 100
	var c := y % 100
	var h := (19 * a + b - b / 4 - (b - (b + 8) / 25 + 1) / 3 + 15) % 30
	var l := (32 + 2 * (b % 4) + 2 * (c / 4) - h - c % 4) % 7
	var m := (a + 11 * h + 22 * l) / 451
	var s := h + l - 7 * m + 114
	return [s / 31, s % 31 + 1]


static func _days(d: Dictionary) -> int:
	return int(Time.get_unix_time_from_datetime_dict({"year": int(d.year), "month": int(d.month), "day": int(d.day), "hour": 12, "minute": 0, "second": 0}) / 86400)


static func look(season: String, theme: String) -> String:
	## Ce que l'on voit de la saison : la neige à Noël, les feuilles rousses à Halloween, le vert tendre à Pâques.
	return TOUS[theme].saison if TOUS.has(theme) else season


static func sky(weather: String, theme: String) -> String:
	## À Noël, la pluie devient de la neige. Pour le potager et la pêche, rien ne change.
	return "neige" if theme == "noel" and weather in ["pluie", "orage"] else weather
