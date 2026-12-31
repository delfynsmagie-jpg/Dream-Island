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
	"valentin": {"nom": "La Saint-Valentin", "saison": "", "icone": "coeur", "couleur": "#e8506b", "dates": "du 11 au 14 février", "cadeau": "lampe_coeur", "titre": "Joyeuse Saint-Valentin !",
		"mot": "{nom},\n\nCe matin, un grand cœur de roses a poussé tout près de chez toi, avec un banc pour deux. Personne ne sait qui l'a planté. Tout le monde rougit quand on demande.\n\nJusqu'au 14 février au soir, l'amitié compte double : c'est le moment d'offrir un cadeau, ou de bavarder.\n\nTes affaires n'ont pas bougé. Voici une lampe : elle s'allume quand on pense à quelqu'un.\n\nToute l'île ",
		"plus": [["coeur", "L'amitié compte double"], ["maquillage", "Boréal peint des petits cœurs"]]},
	"carnaval": {"nom": "Le Carnaval", "saison": "", "icone": "masque", "couleur": "#8f5bd6", "dates": "du jeudi gras au mardi gras", "cadeau": "masque_mural", "titre": "C'est Carnaval !",
		"mot": "{nom},\n\nQui es-tu ? Avec ce masque, on ne t'a pas reconnu. Nous non plus, on ne se reconnaît plus. On s'est dit bonjour deux fois.\n\nIl y a des confettis dans les rues, des ballons aux portes, et des beignets qui ne font pas grossir les masques. Boréal offre la peinture de visage à tout le monde jusqu'au mardi gras.\n\nTes affaires n'ont pas bougé. Ce masque-là est pour ton mur.\n\nToute l'île ",
		"plus": [["maquillage", "Les peintures de visage sont offertes, chez Boréal"], ["joie", "Des confettis tombent quand tu fais un geste"]]},
	"juillet": {"nom": "Le 14 juillet", "saison": "", "icone": "fusee", "couleur": "#3d6fd0", "dates": "du 10 au 14 juillet", "cadeau": "lampion_bal", "titre": "Ce soir, on danse !",
		"mot": "{nom},\n\nOn a tendu des fanions de maison en maison, et planté un mât avec des lampions. Quelqu'un a apporté de la pastèque. On ne sait pas qui, mais merci.\n\nLe 13 et le 14 juillet, à 22 h, lève les yeux : grand feu d'artifice.\n\nTes affaires n'ont pas bougé. Et ce lampion-là, il est pour chez toi.\n\nToute l'île ",
		"plus": [["fusee", "Feu d'artifice le 13 et le 14, à 22 h"], ["maquillage", "Boréal peint en trois couleurs"]]},
}

static var force := ""               ## pour les essais : « noel », « halloween », « paques »… ou « aucun »
static var essai := []               ## un aperçu demandé par le joueur : [fête, instant où il finit]
const APERCU := 120.0                ## secondes


static func now() -> String:
	## Fête à montrer en ce moment, ou « » : celle du jour, ou l'aperçu que l'on a demandé.
	return essai[0] if trying() else really()


static func really() -> String:
	## La fête du jour, la vraie. Les cadeaux et les bonus ne connaissent qu'elle.
	if force != "":
		return "" if force == "aucun" else force
	return on(Clock.date(Clock.civil()))


static func trying() -> bool:
	return not essai.is_empty() and Time.get_ticks_msec() < int(essai[1])


static func try_on(id: String) -> void:
	essai = [id, Time.get_ticks_msec() + int(APERCU * 1000.0)]


static func on(d: Dictionary) -> String:
	var day := int(d.day)
	if int(d.month) == 12 and day >= 25:
		return "noel"
	if int(d.month) == 10 and day >= 25:
		return "halloween"
	if int(d.month) == 7 and day >= 10 and day <= 14:
		return "juillet"
	var e := easter(int(d.year))
	var left := _days(d) - _days({"year": d.year, "month": e[0], "day": e[1]})
	if left >= -7 and left <= 1:
		return "paques"
	if left >= -52 and left <= -47:
		return "carnaval"                # quand il tombe sur la Saint-Valentin, c'est lui qui défile
	return "valentin" if int(d.month) == 2 and day >= 11 and day <= 14 else ""


static func first(id: String, y: int) -> Dictionary:
	## Le premier jour de cette fête, cette année-là.
	if id == "valentin":
		for day in range(11, 14):        # certaines années, le Carnaval défile encore le 11, le 12 ou le 13
			if on({"year": y, "month": 2, "day": day}) == id:
				return {"year": y, "month": 2, "day": day}
		return {"year": y, "month": 2, "day": 14}
	var fixed: Dictionary = {"noel": [12, 25], "halloween": [10, 25], "juillet": [7, 10]}
	if fixed.has(id):
		return {"year": y, "month": fixed[id][0], "day": fixed[id][1]}
	var e := easter(y)
	return Time.get_datetime_dict_from_unix_time((_days({"year": y, "month": e[0], "day": e[1]}) - (7 if id == "paques" else 52)) * 86400 + 43200)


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
	## Ce que l'on voit de la saison : la neige à Noël, les feuilles rousses à Halloween, le vert tendre à Pâques. Les autres la gardent.
	return TOUS[theme].saison if TOUS.has(theme) and TOUS[theme].saison != "" else season


static func sky(weather: String, theme: String) -> String:
	## À Noël, la pluie devient de la neige. Pour le potager et la pêche, rien ne change.
	return "neige" if theme == "noel" and weather in ["pluie", "orage"] else weather
