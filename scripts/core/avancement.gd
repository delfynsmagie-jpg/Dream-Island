class_name Avancement
extends RefCounted
## Où l'on en est dans tout le jeu : des points d'aventure, un pourcentage, et le détail. Le niveau compte, et tout ce que l'on a fait :
## quêtes, bâtiments, voisins, trouvailles, musée, succès, courses…
##
## La table est dans data/avancement.json. Le serveur du classement a la même et refait le calcul lui-même (serveur/src/classement.js) :
## l'essai t_avancement vérifie que les deux vont ensemble, et qu'aucun total n'est faux.

static var _rules := {}


static func rules() -> Dictionary:
	if _rules.is_empty():
		_rules = Db.read_json("res://data/avancement.json")
	return _rules


static func totals() -> Dictionary:
	## Le plus que l'on puisse faire de chaque sorte, compté dans les données du jeu.
	var found := 0
	for id: String in Db.collections:
		if id not in ["meubles", "vetements"]:
			found += Db.items.keys().filter(func(k: String) -> bool: return _in(id, k)).size()
	# trois étoiles au plus par jeu et par difficulté, au kiosque de la récré, dans les métiers, dans les airs et sur scène
	var stars := 3 * (Recre.JEUX.size() * Recre.DUR.size() + Metiers.LISTE.size() * Metiers.RANGS.size() + Vol.JEUX.size() * Vol.RANGS.size()) + int(Db.succes.scene_4.n)
	return {
		"quetes": Guide.steps().size(), "chapitres": Guide.CHAPITRES.size(), "batiments": kinds().size(), "maison": int(Db.succes.maison_2.n),
		"voisins": Residents.MAX, "coeurs": Db.habitants.size() * 5, "especes": found, "musee": Musee.members("poisson").size() + Musee.members("insecte").size() + Musee.members("fossile").size(),
		"objets": Db.items.keys().filter(func(k: String) -> bool: return _in("meubles", k)).size(), "tenues": Db.wardrobe["items"].filter(func(w: Dictionary) -> bool: return w.has("prix") and not w.has("pour")).size(), "succes": Db.succes.size(),
		"compagnons": Db.betes.places.size() + Db.betes.especes.values().filter(func(e: Dictionary) -> bool: return e.get("cadeau", false)).size(), "vehicules": Db.vehicules.size(), "courses": 300, "etoiles": stars,
	}


static func _in(col: String, k: String) -> bool:
	var it: Dictionary = Db.items[k]
	return it.type in Db.collections[col].type and (it.type != "plant" or it.has("fleur")) and not it.has("cache")


static func kinds() -> Array:
	## Les bâtiments qui comptent : ceux que l'on construit soi-même. Le reste du village est là dès le premier jour, et les maisons des
	## voisins sont comptées avec eux.
	return ChantierUI.OUVRAGES


static func counts() -> Dictionary:
	## Ce que l'on a fait, sorte par sorte, dans la partie en cours.
	var guide := Guide.store()
	var open := {}
	for o: Dictionary in Jeu.home.batiments.values():
		if o.b in kinds():
			open[o.b] = true
	var found := 0
	for id: String in Db.collections:
		if id not in ["meubles", "vetements"]:
			found += Db.items.keys().filter(func(k: String) -> bool: return _in(id, k) and Progres.known(k)).size()
	var stars: int = Recre.total() + Metiers.total() + Groupe.total() + Vol.mine().etoiles.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)
	return {
		"quetes": Guide.steps().filter(func(s: String) -> bool: return guide.has(s)).size(),
		"chapitres": range(Guide.CHAPITRES.size()).filter(func(k: int) -> bool: return Guide.chapter_done(k) == Guide.CHAPITRES[k][4].size()).size(),
		"batiments": open.size(), "maison": int(Jeu.home.maison.niveau), "voisins": Residents.count(),
		"coeurs": Db.habitants.keys().reduce(func(a: int, w: String) -> int: return a + mini(5, Jeu.hearts(w)), 0),
		"especes": found, "musee": Jeu.state.musee.size(), "objets": Db.items.keys().filter(func(k: String) -> bool: return _in("meubles", k) and Progres.known(k)).size(),
		"tenues": Jeu.state.outfits.filter(func(w: String) -> bool: return Db.wardrobe_item(w).has("prix")).size(), "succes": Jeu.state.succes.keys().filter(func(s: String) -> bool: return Db.succes.has(s)).size(),
		"compagnons": Compagnons.store().liste.size(), "vehicules": Vehicules.store().a.size(),
		"courses": Rollers.SORTES.reduce(func(a: int, s: String) -> int: return a + mini(100, int(Rollers.book(s).victoires)), 0), "etoiles": stars,
	}


static func points(c: Dictionary, eclats := -1) -> int:
	## Les points d'aventure : cent par niveau, et ce que vaut chaque chose faite.
	var e := int(Jeu.state.eclats) if eclats < 0 else eclats
	var n := 1
	while e >= Jeu.threshold(n + 1):
		n += 1
	var r := rules()
	var sum := (n - 1) * int(r.niveau) + int(float((e - Jeu.threshold(n)) * int(r.niveau)) / float(Jeu.threshold(n + 1) - Jeu.threshold(n)))
	for s: Dictionary in r.sortes:
		sum += clampi(int(c.get(s.id, 0)), 0, int(s.max)) * int(s.pts)
	return sum


static func percent(c: Dictionary) -> int:
	## Ce que l'on a déjà fait de tout ce que le jeu contient, en %. Le niveau, lui, n'a pas de fin : il n'entre pas ici.
	var done := 0
	var all := 0
	for s: Dictionary in rules().sortes:
		done += clampi(int(c.get(s.id, 0)), 0, int(s.max)) * int(s.pts)
		all += int(s.max) * int(s.pts)
	return int(float(done * 100) / float(all))


static func ready() -> bool:
	## L'île terminée et l'île créative donnent tout d'avance : elles ne comptent pas.
	return Jeu.state.started and not Jeu.loose() and not Jeu.creative()
