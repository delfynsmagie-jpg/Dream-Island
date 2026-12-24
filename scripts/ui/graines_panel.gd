class_name GrainesPanel
extends LivrePanel
## Choisir quoi semer : durée, soif et saison de chaque culture.

signal sown(seed_: String, all: bool)

var _free := 1                       ## places libres dans la parcelle
var _plot := {}                      ## réglages de la parcelle : sous la serre, tout est de saison


func _init(free := 1, plot := {}) -> void:
	super("Que veux-tu semer ?", Vector2(1160, 640))
	_free = free
	_plot = plot
	side_w = 390.0


func entries(_t: String) -> Array:
	var out := []
	for id: String in Db.items:
		if Db.items[id].type == "graine" and Jeu.total(id) > 0:
			out.append({"id": id, "tex": Db.icon(id), "n": Jeu.total(id), "marque": "soleil" if _plot.has("abri") or Saison.of() in Db.cultures[Db.items[id].culture].saisons else ""})
	return out


func sheet(id: String) -> Dictionary:
	var c: String = Db.items[id].culture
	var cu: Dictionary = Db.cultures[c]
	var season := Saison.of()
	var good: bool = _plot.has("abri") or season in cu.saisons
	var d := int(cu.jours) * (1 if good else 2)
	var n := mini(_free, Jeu.total(id))
	var b := [["Semer ici", Style.MENTHE, "graine", func() -> void: sown.emit(id, false)]]
	if n > 1:
		b.append([("Semer toute la parcelle (%d)" if n == _free else "Semer %d plants") % n, Style.CIEL, "plus", func() -> void: sown.emit(id, true)])
	return {"tex": Db.icon(c), "nom": cu.nom, "sous": "Prêt dans %d jour%s" % [d, "s" if d > 1 else ""], "desc": cu.conseil, "lignes": [
		[Style.icon("main"), "%d à %d par plant, %d piécettes pièce" % [int(cu.n[0]), int(cu.n[1]), int(Db.items[c].valeur)], true, Style.LAVANDE],
		[Style.icon("soleil"), "Aime : " + ", ".join(cu.saisons.map(func(s: String) -> String: return Saison.NOMS[s].to_lower())), true, Color("#f7b531")],
		[Style.icon("feuille"), "En pleine saison !" if good else "Hors saison : deux fois plus lent", true, Style.MENTHE if good else Style.PECHE],
	], "boutons": b}
