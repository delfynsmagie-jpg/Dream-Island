class_name ServiceMaison
extends Service
## Le service chez soi : mes clients, ce sont les habitants de l'île, et ma carte, ce sont les plats que je sais cuisiner.

const TOURS := [[6, 74.0, 36.0, 5, 2], [9, 84.0, 31.0, 5, 3], [13, 96.0, 27.0, 5, 3]]      ## clients, durée, patience, –, place sur le plateau

var card: Array = []                 ## les plats de ma carte
var star := ""                       ## le plat du jour : il fait plaisir à tout le monde
var fed := {}                        ## habitant -> servi


func open(m: Main, r: int, dishes: Array, day_dish: String) -> void:
	card = dishes
	star = day_dish
	setup(m, r)
	bar = room.walk.free_spot(Vector2(Interieur.ORIGIN.x - 1.55, Interieur.ORIGIN.z - 1.35))
	_who = Restaurant.guests()
	_who.shuffle()


func total() -> int:
	return TOURS[rank][0]


func duration() -> float:
	return TOURS[rank][1]


func menu() -> Array:
	return card


func room_on_tray() -> int:
	return TOURS[rank][4]


func patience() -> float:
	return TOURS[rank][2]


func tip_for(c: Dictionary, q: float) -> int:
	## Un bon plat vaut plus cher ; le plat du jour, une fois et demie.
	fed[c.qui] = true
	var worth := 2.0 + minf(float(Db.items.get(c.plat, {}).get("valeur", 40)) * 0.045, 6.0)
	return roundi(q * worth * (1.5 if c.plat == star else 1.0))
