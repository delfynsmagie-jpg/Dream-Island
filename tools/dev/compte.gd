extends Node
## Compte ce que contient le jeu, pour la documentation : aucun chiffre n'y est écrit de mémoire.

func _ready() -> void:
	var types := {}
	for id: String in Db.items:
		types[Db.items[id].type] = int(types.get(Db.items[id].type, 0)) + 1
	print("OBJETS ", Db.items.size(), " ", types)
	var clothes := {}
	for o: Dictionary in Db.wardrobe.items:
		clothes[o.slot] = int(clothes.get(o.slot, 0)) + 1
	print("VETEMENTS ", Db.wardrobe.items.size(), " ", clothes)
	print("COIFFURES ", Db.wardrobe.hair.size(), " PEAUX ", Db.wardrobe.skins.size(), " YEUX ", Db.wardrobe.eyes.size())
	print("BATIMENTS ", Db.batiments.size(), " HABITANTS ", Db.habitants.size(), " VEHICULES ", Db.vehicules.size())
	print("RECETTES ", Db.recettes.size(), " dont secretes ", Db.secretes.size())
	print("FAUNE ", Db.items.keys().filter(func(k: String) -> bool: return k.begins_with("p_")).size(), " poissons, ", Db.items.keys().filter(func(k: String) -> bool: return k.begins_with("i_")).size(), " insectes")
	var pages := {}
	for k: String in Db.collections:
		pages[k] = Db.collections[k].size()
	print("COLLECTIONS ", pages)
	print("MISSIONS ", Db.missions.histoires.size(), " histoires, ", Db.missions.demandes.size(), " demandes")
	print("SUCCES ", Db.succes.size(), " OBJECTIFS ", Db.objectifs.jour.size(), "+", Db.objectifs.semaine.size())
	print("FETES ", Db.evenements.size())
	get_tree().quit()
