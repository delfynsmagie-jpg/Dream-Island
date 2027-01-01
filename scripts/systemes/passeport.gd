class_name Passeport
extends RefCounted
## Le passeport de la ville : un tampon la première fois que l'on joue dans chacune des maisons de Belle-Étoile. Rien ne presse, il n'a pas
## de date limite. Quand les quatorze y sont, la ville donne sa clé d'or.

const CLE := "cle_ville"
const PIECES := 2500


static func store() -> Dictionary:
	return Ville.store().get_or_add("passeport", {})


static func has(h: String) -> bool:
	return store().has(h)


static func count() -> int:
	return Maisons.TOUTES.filter(func(h: String) -> bool: return has(h)).size()


static func full() -> bool:
	return count() >= Maisons.TOUTES.size()


static func stamp(h: String) -> bool:
	## Le tampon de cette maison. Faux si on l'avait déjà.
	if not Maisons.has(h) or has(h):
		return false
	store()[h] = Plaisirs.today()
	Jeu.stat("tampons")
	return true


static func reward(main: Main) -> bool:
	## Les quatorze tampons y sont : la clé d'or, une seule fois.
	if not full() or Ville.store().get("cle", false):
		return false
	Ville.store()["cle"] = true
	Jeu.add_item(CLE, 1, true)
	Jeu.earn(PIECES)
	Son.play("bravo", -2.0)
	main.news.push("La clé d'or de Belle-Étoile", Style.icon("cle"), [[Style.icon("passeport"), "Les quatorze tampons y sont : ton passeport est complet !"], [Style.icon("cadeau"), "La ville te donne sa clé d'or. Pose-la où tu veux, elle brille toute seule."], [Style.icon("songe") if ResourceLoader.exists("res://assets/icons/songe.png") else Style.icon("etoile"), "Et %d piécettes" % PIECES]], Style.SOLEIL, 9.0)
	main.save()
	return true
