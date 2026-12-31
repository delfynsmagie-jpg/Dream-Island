class_name Parties
extends Accueil
## Base des modules qui animent des parties : la récré du kiosque et les maisons de défis. Un jeu ne connaît que ces quatre gestes.


var seat := 0                        ## mon numéro, gardé tout le temps d'une partie ; 0 : pas de partie


func me() -> int:
	## La ville peut m'en donner un autre au beau milieu d'une partie (la ligne tombe, puis revient) : dans la partie, je reste le même joueur.
	if seat > 0:
		return seat
	return maxi(1, main.share.my_number()) if main.share.role != "" or main.share.trip.on else 1


func players(n: int) -> Array:
	## Des habitants pour compléter la partie. Ceux qui tiennent un magasin y restent.
	var l: Array = Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.townie(w) and not Citadins.keeper(w))
	l.shuffle()
	return l.slice(0, n)


func tell(_d: Dictionary) -> void:
	## Un mot à ceux qui jouent avec nous.
	pass


func ask_quit() -> void:
	pass
