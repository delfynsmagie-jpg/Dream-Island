class_name Plans
extends RefCounted
## Plans des pièces : la maison du joueur se calcule d'après son niveau, les lieux publics viennent des données.

## pièces de la maison, dans l'ordre où elles s'ouvrent : nom, niveau de maison, d'où l'on y entre
const PIECES := {
	"salon": {"nom": "Salon", "niveau": 1, "icone": "maison"},
	# la cuisine est livrée avec ses fourneaux : on peut y cuisiner tout de suite
	"cuisine": {"nom": "Cuisine", "niveau": 3, "de": "salon", "a": 242.0, "icone": "manger", "papier": 23, "sol": 6, "m": [["cuisiniere", 0.15, -2.1, 0, 0]]},
	"chambre": {"nom": "Chambre", "niveau": 4, "de": "salon", "a": 118.0, "icone": "lit", "papier": 0, "sol": 0},
	"bain": {"nom": "Salle de bain", "niveau": 5, "de": "chambre", "a": 118.0, "icone": "goutte", "papier": 23, "sol": 7},
	"bureau": {"nom": "Bureau", "niveau": 6, "de": "cuisine", "a": 242.0, "icone": "livre", "papier": 1, "sol": 2},
	"cave": {"nom": "Cave", "niveau": 7, "de": "salon", "a": 276.0, "porte": "escalier_bas", "icone": "descendre", "papier": 14, "sol": 11},
	"grenier": {"nom": "Grenier", "niveau": 8, "de": "salon", "a": 84.0, "porte": "escalier_haut", "icone": "monter", "papier": 17, "sol": 0},
	# la salle de jeux et la cabane arrivent avec quelques meubles : objet, x, z, angle, couleur (et hauteur, au mur)
	"arcade": {"nom": "Salle de jeux", "niveau": 9, "de": "cave", "a": 118.0, "icone": "borne", "papier": 13, "sol": 14, "m": [
		["borne_casse", -1.35, -1.62, 22, 0], ["borne_train", -0.32, -1.98, 6, 0], ["borne_mouton", 0.72, -1.90, -12, 0], ["pouf", -0.95, 0.35, 0, 1], ["pouf", 0.55, 0.55, 0, 2]]},
	"cabane": {"nom": "Cabane", "niveau": 0, "ouvrage": "cabane", "icone": "cabane", "papier": 17, "sol": 0, "m": [
		["tapis_reve", 0.0, 0.15, 0, 0], ["coussins", -1.15, -1.25, 30, 0], ["lanterne_papier", 1.45, -1.25, 0, 0], ["globe", 1.55, 0.35, -40, 0]]},
}
const FOURNEAUX := ["cuisiniere", "four_pierre", "barbecue"]      ## ce qui sert à cuisiner

## agrandissements demandés à la mairie : niveau de maison -> piécettes, matériaux, niveau d'île, texte
const TRAVAUX := [
	{}, {},
	{"nom": "Un salon plus grand", "prix": 250, "mat": {"bois": 8, "caillou": 6}, "niv": 2},
	{"nom": "Une cuisine", "prix": 450, "mat": {"bois": 10, "argile": 4}, "niv": 3},
	{"nom": "Une chambre", "prix": 650, "mat": {"bois": 14, "fibre": 8}, "niv": 4},
	{"nom": "Une salle de bain", "prix": 900, "mat": {"argile": 12, "minerai": 2}, "niv": 5},
	{"nom": "Un bureau", "prix": 1200, "mat": {"bois": 18, "minerai": 3}, "niv": 6},
	{"nom": "Une cave", "prix": 1600, "mat": {"caillou": 26, "bois": 12}, "niv": 7},
	{"nom": "Un grenier", "prix": 2000, "mat": {"bois": 28, "cristal": 1}, "niv": 8},
	{"nom": "Une salle de jeux", "prix": 2600, "mat": {"bois": 24, "minerai": 10, "cristal": 2}, "niv": 10},
]


## maisons des villageois, demandées à la mairie : la première est à portée de tous, les suivantes un peu plus chères
const MAISONS := [
	{"prix": 100, "mat": {"bois": 6, "caillou": 4}, "temps": 120},
	{"prix": 200, "mat": {"bois": 10, "caillou": 8}, "temps": 180},
	{"prix": 350, "mat": {"bois": 14, "caillou": 10, "argile": 4}, "temps": 240},
	{"prix": 500, "mat": {"bois": 18, "caillou": 14, "argile": 8}, "temps": 300},
	{"prix": 700, "mat": {"bois": 22, "caillou": 18, "minerai": 4}, "temps": 420},
]


static func cost(b: String) -> Dictionary:
	## Ce que demande un bâtiment : {nom, niv, prix, mat, temps}. Pour une maison, cela dépend de celles déjà posées.
	var d: Dictionary = Db.batiments[b]
	if not d.get("voisin", false):
		return d
	var n: int = Jeu.monde.batiments.values().filter(func(o: Dictionary) -> bool: return o.b != b and Db.batiments[o.b].get("voisin", false)).size()
	return {"nom": d.nom, "niv": 1}.merged(MAISONS[mini(n, MAISONS.size() - 1)])


static func of(lieu: String) -> Dictionary:
	if lieu == Appart.LIEU:
		return Appart.plan()
	if Grotte.is_cave(lieu):
		return {"taille": "S", "retour": ""}
	if not lieu.begins_with("maison"):
		return Db.interieurs.get(lieu, {"taille": "S"})
	var p := lieu.get_slice(":", 1)
	var big: bool = p == "salon" and int(Jeu.monde.maison.niveau) >= 2 or p in ["cave", "grenier"]
	var plan := {"taille": "M" if big else "S", "libre": true, "fenetres": [], "portes": [], "teintes": ["#7fb3a6", "#c79a6b", "#ffe3a0"]}
	if p != "cave":
		plan.fenetres.append([180.0, 0 if p in ["salon", "chambre", "bain"] else 1])
	if p == "cabane":
		plan.fenetres.append([118.0, 0])
	elif p != "salon":
		plan["retour"] = "maison:" + String(PIECES[p].de)
	for k in PIECES:
		if PIECES[k].get("de", "") == p and has_piece(k):
			plan.portes.append([PIECES[k].a, "maison:" + k, PIECES[k].get("porte", "porte_int")])
	return plan


static func has_piece(p: String) -> bool:
	if PIECES.get(p, {}).has("ouvrage"):
		return Cabane.built()
	return PIECES.has(p) and int(Jeu.monde.maison.niveau) >= int(PIECES[p].niveau)


static func open_piece(p: String) -> void:
	## Crée une pièce toute neuve dans la partie.
	if Jeu.monde.maison.pieces.has(p):
		return
	var poses := {}
	var l: Array = PIECES[p].get("m", [])
	for k in l.size():
		# des numéros fixes : deux téléphones qui ouvrent la même pièce y trouvent les mêmes meubles
		poses["d%d" % k] = {"i": l[k][0], "x": l[k][1], "z": l[k][2], "r": l[k][3], "v": l[k][4]}
		if l[k].size() > 5:
			poses["d%d" % k]["h"] = l[k][5]
	Jeu.monde.maison.pieces[p] = {"papier": int(PIECES[p].get("papier", 0)), "sol": int(PIECES[p].get("sol", 0)), "poses": poses}


static func stove() -> bool:
	## A-t-on de quoi cuisiner, chez soi ou dehors ?
	var on := func(l: Dictionary) -> bool: return l.values().any(func(o: Dictionary) -> bool: return o.i in FOURNEAUX)
	return on.call(Jeu.monde.poses) or Jeu.monde.maison.pieces.values().any(func(r: Dictionary) -> bool: return on.call(r.poses))


static func label(lieu: String) -> String:
	if lieu.begins_with("maison:"):
		return String(PIECES[lieu.get_slice(":", 1)].nom)
	if Grotte.is_cave(lieu):
		return String(Grotte.info(lieu.get_slice(":", 1)).nom)
	return Db.batiments[lieu].nom if Db.batiments.has(lieu) else "Sortir"
