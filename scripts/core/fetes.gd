class_name Fetes
extends RefCounted
## Fêtes et anniversaires. Une fête revient chaque année, on peut toujours en rattraper une l'année suivante.


static func of(day := -1) -> Dictionary:
	## Fête du jour, ou {} : fiche de data/evenements.json avec son identifiant.
	var y := Saison.year_day(day)
	for id: String in Db.evenements:
		if int(Db.evenements[id].jour) == y:
			var e: Dictionary = Db.evenements[id].duplicate()
			e["id"] = id
			return e
	return {}


static func birthdays(day := -1) -> Array:
	## Habitants dont c'est l'anniversaire : avec trente personnes sur l'île, deux d'entre elles peuvent partager leur jour.
	var here := Habitants.present()
	if Saison.real() and day < 0:
		var d := Saison.date()
		return here.filter(func(id: String) -> bool: return int(Db.habitants[id].anniversaire[0]) == int(d.month) and int(Db.habitants[id].anniversaire[1]) == int(d.day))
	var y := Saison.year_day(day)
	return here.filter(func(id: String) -> bool: return int(Db.habitants[id].get("anniv_jeu", 0)) == y)


static func birthday(day := -1) -> String:
	## Celui dont c'est l'anniversaire (le premier, s'ils sont deux), ou « ».
	var l := birthdays(day)
	return l[0] if not l.is_empty() else ""


static func my_birthday() -> bool:
	## L'anniversaire du joueur, s'il l'a indiqué dans son profil (jour et mois, jamais l'année).
	var a: Array = Jeu.state.get("anniversaire", [])
	if a.size() != 2:
		return false
	var d := Saison.date()
	return int(a[0]) == int(d.month) and int(a[1]) == int(d.day)


static func open_now(e: Dictionary) -> bool:
	return not e.is_empty() and Clock.is_between(float(e.heures[0]), float(e.heures[1]))
