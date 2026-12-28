class_name Fetes
extends RefCounted
## Fêtes et anniversaires, à la vraie date. Il y a une fête chaque dimanche ; celle que l'on a manquée revient deux semaines après.


## Chaque dimanche, une fête de la saison, l'une puis l'autre
const DIMANCHES := {"printemps": ["fleurs", "peche"], "ete": ["musique", "peche"], "automne": ["recoltes", "lanternes"], "hiver": ["neige", "voeux"]}


static func of(n := -1) -> Dictionary:
	## Fête de ce jour-là, ou {} : fiche de data/evenements.json avec son identifiant.
	var d := n if n >= 0 else Clock.today()
	if Clock.weekday(d) != 7:
		return {}
	var l: Array = DIMANCHES[Saison.of(d)]
	var id: String = l[posmod(Clock.week(d), l.size())]
	var e: Dictionary = Db.evenements[id].duplicate()
	e["id"] = id
	return e


static func birthdays(n := -1) -> Array:
	## Habitants dont c'est l'anniversaire.
	var d := Clock.date(n)
	return Habitants.present().filter(func(id: String) -> bool:
		var a: Array = Db.habitants[id].anniversaire
		return int(a[0]) == int(d.month) and int(a[1]) == int(d.day))


static func birthday(n := -1) -> String:
	## Celui dont c'est l'anniversaire (le premier, s'ils sont deux), ou « ».
	var l := birthdays(n)
	return l[0] if not l.is_empty() else ""


static func my_birthday() -> bool:
	## L'anniversaire du joueur, s'il l'a indiqué dans son profil (jour et mois, jamais l'année).
	var a: Array = Jeu.state.get("anniversaire", [])
	if a.size() != 2:
		return false
	var d := Clock.date()
	return int(a[0]) == int(d.month) and int(a[1]) == int(d.day)


static func open_now(e: Dictionary) -> bool:
	return not e.is_empty() and Clock.is_between(float(e.heures[0]), float(e.heures[1]))
