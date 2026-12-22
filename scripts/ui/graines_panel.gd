class_name GrainesPanel
extends LivrePanel
## Choisir quoi semer : durée, soif et saison de chaque culture.

signal sown(seed_: String, all: bool)

var _free := 1


func _init(free := 1) -> void:
	super("Que veux-tu semer ?", Vector2(1120, 620))
	_free = free


func entries(_t: String) -> Array:
	var out := []
	for id: String in Db.items:
		if Db.items[id].type == "graine" and Jeu.total(id) > 0:
			out.append({"id": id, "tex": Db.icon(id), "n": Jeu.total(id), "marque": "soleil" if Saison.of() in Db.cultures[Db.items[id].culture].saisons else ""})
	return out


func sheet(id: String) -> Dictionary:
	var c: String = Db.items[id].culture
	var cu: Dictionary = Db.cultures[c]
	var season := Saison.of()
	var good: bool = season in cu.saisons
	var d := int(cu.jours) * (1 if good else 2)
	var n := mini(_free, Jeu.total(id))
	var b := [["Semer ici", Style.MENTHE, "graine", func() -> void: sown.emit(id, false)]]
	if n > 1:
		b.append(["Semer %d carrés" % n, Style.CIEL, "plus", func() -> void: sown.emit(id, true)])
	return {"tex": Db.icon(c), "nom": cu.nom, "sous": "Prêt dans %d jours" % d, "desc": cu.conseil, "lignes": [
		[Style.icon("soleil"), "Aime : " + ", ".join(cu.saisons.map(func(s: String) -> String: return Saison.NOMS[s].to_lower())), true, Color("#f7b531")],
		[Style.icon("feuille"), "En pleine saison !" if good else "Hors saison : deux fois plus lent", true, Style.MENTHE if good else Style.PECHE],
	], "boutons": b}
