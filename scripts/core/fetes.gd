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


static func birthday(day := -1) -> String:
	## Habitant dont c'est l'anniversaire, ou « ».
	if Saison.real() and day < 0:
		var d := Saison.date()
		for id: String in Habitants.present():
			var a: Array = Db.habitants[id].anniversaire
			if int(a[0]) == int(d.month) and int(a[1]) == int(d.day):
				return id
		return ""
	var y := Saison.year_day(day)
	for id: String in Habitants.present():
		if int(Db.habitants[id].get("anniv_jeu", 0)) == y:
			return id
	return ""


static func my_birthday() -> bool:
	## L'anniversaire du joueur, s'il l'a indiqué dans son profil (jour et mois, jamais l'année).
	var a: Array = Jeu.state.get("anniversaire", [])
	if a.size() != 2:
		return false
	var d := Saison.date()
	return int(a[0]) == int(d.month) and int(a[1]) == int(d.day)


static func open_now(e: Dictionary) -> bool:
	return not e.is_empty() and Clock.is_between(float(e.heures[0]), float(e.heures[1]))
