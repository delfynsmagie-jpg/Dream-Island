class_name Plans
extends RefCounted
## Plans des pièces : la maison du joueur se calcule d'après son niveau, les lieux publics viennent des données.

## pièces de la maison, dans l'ordre où elles s'ouvrent : nom, niveau de maison, d'où l'on y entre
const PIECES := {
	"salon": {"nom": "Salon", "niveau": 1, "icone": "maison"},
	"cuisine": {"nom": "Cuisine", "niveau": 3, "de": "salon", "a": 242.0, "icone": "manger", "papier": 23, "sol": 6},
	"chambre": {"nom": "Chambre", "niveau": 4, "de": "salon", "a": 118.0, "icone": "lit", "papier": 0, "sol": 0},
	"bain": {"nom": "Salle de bain", "niveau": 5, "de": "chambre", "a": 118.0, "icone": "goutte", "papier": 23, "sol": 7},
	"bureau": {"nom": "Bureau", "niveau": 6, "de": "cuisine", "a": 242.0, "icone": "livre", "papier": 1, "sol": 2},
	"cave": {"nom": "Cave", "niveau": 7, "de": "salon", "a": 276.0, "porte": "escalier_bas", "icone": "bas", "papier": 14, "sol": 11},
	"grenier": {"nom": "Grenier", "niveau": 8, "de": "salon", "a": 84.0, "porte": "escalier_haut", "icone": "haut", "papier": 17, "sol": 0},
}
## agrandissements proposés par Kaki : niveau de maison -> songes, matériaux, niveau d'île, texte
const TRAVAUX := [
	{}, {},
	{"nom": "Un salon plus grand", "prix": 600, "mat": {"bois": 12, "caillou": 8}, "niv": 7},
	{"nom": "Une cuisine", "prix": 900, "mat": {"bois": 14, "argile": 8}, "niv": 8},
	{"nom": "Une chambre", "prix": 1200, "mat": {"bois": 18, "fibre": 10}, "niv": 9},
	{"nom": "Une salle de bain", "prix": 1500, "mat": {"argile": 18, "minerai": 3}, "niv": 11},
	{"nom": "Un bureau", "prix": 1900, "mat": {"bois": 22, "minerai": 4}, "niv": 13},
	{"nom": "Une cave", "prix": 2400, "mat": {"caillou": 34, "bois": 12}, "niv": 15},
	{"nom": "Un grenier", "prix": 3000, "mat": {"bois": 34, "cristal": 2}, "niv": 17},
]


static func of(lieu: String) -> Dictionary:
	if not lieu.begins_with("maison"):
		return Db.interieurs.get(lieu, {"taille": "S"})
	var p := lieu.get_slice(":", 1)
	var big: bool = p == "salon" and int(Jeu.monde.maison.niveau) >= 2 or p in ["cave", "grenier"]
	var plan := {"taille": "M" if big else "S", "libre": true, "fenetres": [], "portes": [], "teintes": ["#7fb3a6", "#c79a6b", "#ffe3a0"]}
	if p != "cave":
		plan.fenetres.append([180.0, 0 if p in ["salon", "chambre", "bain"] else 1])
	if p != "salon":
		plan["retour"] = "maison:" + String(PIECES[p].de)
	for k in PIECES:
		if PIECES[k].get("de", "") == p and has_piece(k):
			plan.portes.append([PIECES[k].a, "maison:" + k, PIECES[k].get("porte", "porte_int")])
	return plan


static func has_piece(p: String) -> bool:
	return PIECES.has(p) and int(Jeu.monde.maison.niveau) >= int(PIECES[p].niveau)


static func open_piece(p: String) -> void:
	## Crée une pièce toute neuve dans la partie.
	if not Jeu.monde.maison.pieces.has(p):
		Jeu.monde.maison.pieces[p] = {"papier": int(PIECES[p].get("papier", 0)), "sol": int(PIECES[p].get("sol", 0)), "poses": {}}


static func label(lieu: String) -> String:
	if lieu.begins_with("maison:"):
		return String(PIECES[lieu.get_slice(":", 1)].nom)
	return Db.batiments[lieu].nom if Db.batiments.has(lieu) else "Sortir"
