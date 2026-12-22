class_name Effets
extends RefCounted
## Petits effets des plats : ils durent quelques minutes de vraie vie et ne donnent jamais d'avantage obligatoire.

const NOMS := {
	"pied_leger": ["Pied léger", "Tu cours un peu plus vite."],
	"bonne_etoile": ["Bonne étoile", "Les trouvailles rares pointent plus souvent le bout de leur nez."],
	"main_verte": ["Main verte", "Les récoltes donnent un peu plus."],
	"patience": ["Patience", "Poissons et insectes se laissent approcher plus facilement."],
}


static func start(id: String) -> String:
	## Applique l'effet d'un plat. Renvoie sa phrase, ou « » si le plat n'en a pas.
	var it: Dictionary = Db.items.get(id, {})
	if not it.has("effet"):
		return ""
	var now := Time.get_unix_time_from_system()
	Jeu.state.effets[it.effet[0]] = now + float(it.effet[1]) * 60.0
	return "%s : %s" % NOMS[it.effet[0]]


static func on(e: String) -> bool:
	return float(Jeu.state.effets.get(e, 0.0)) > Time.get_unix_time_from_system()


static func left(e: String) -> int:
	## Secondes restantes.
	return maxi(0, int(float(Jeu.state.effets.get(e, 0.0)) - Time.get_unix_time_from_system()))
