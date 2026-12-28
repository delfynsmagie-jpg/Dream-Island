class_name Systeme
extends Node
## Base des modules de jeu (construction, potager, pêche, boutiques…).
## Main leur passe la main au bon moment ; chacun ne s'occupe que de son sujet.

var main: Main


func setup(m: Main) -> void:
	main = m
	_setup()


func _setup() -> void:
	pass


func load_world() -> void:
	## L'île affichée vient d'être (re)construite.
	pass


func world_ready() -> void:
	## Tout est en place et les chemins sont calculés : les habitants peuvent bouger.
	pass


func menu(_who: String) -> Array:
	## Choix à ajouter au menu d'un habitant : [{t, vers}, …].
	return []


func world_tap(_screen: Vector2, _ground: Vector3) -> bool:
	## Le joueur touche le monde. Rendre vrai si ce module s'en charge.
	return false


func dialogue(_n: String) -> bool:
	## Une action vient d'un dialogue. Rendre vrai si ce module s'en charge.
	return false


func clear() -> void:
	## L'île va changer : retirer ses affichages et ses actions.
	pass


func renew(_quiet := false) -> void:
	## L'île se renouvelle : un tour de plus (voir Clock). « quiet » : un tour rattrapé au retour, qui en précède un autre.
	pass


func new_date() -> void:
	## Un vrai jour commence, à 5 h.
	pass


func act(_i: Interactable) -> bool:
	## Une action vient d'être demandée. Rendre vrai si ce module s'en charge.
	return false


func extras(_i: Interactable) -> Array:
	## Actions secondaires à proposer : [[genre, texte, icône], …].
	return []


func second(_i: Interactable, _kind: String) -> bool:
	## Une action secondaire a été choisie.
	return false


func tick(_delta: float) -> void:
	## Appelé à chaque image pendant le jeu.
	pass


func room_ready(_r: Interieur) -> void:
	## Le joueur vient d'entrer dans une pièce.
	pass


func room_left() -> void:
	pass
