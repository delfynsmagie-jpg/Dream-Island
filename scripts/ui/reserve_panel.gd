class_name ReservePanel
extends LivrePanel
## Le carnet des pattes : qui vit à la réserve, qui n'est pas encore venu, et les indices que chacun laisse derrière lui.


func _init() -> void:
	super("Le carnet des pattes", Vector2(1180, 660))
	side_w = 470.0
	cell = Vector2(146, 146)
	tabs = [["tous", "%d animaux sur %d" % [Reserve.here().size(), Reserve.ESPECES.size()], "reserve"]]
	tab = "tous"


func entries(_t: String) -> Array:
	return Reserve.ESPECES.keys().map(func(e: String) -> Dictionary:
		var known := not Reserve.row(e).is_empty()
		return {"id": e, "tex": Db.icon("bete_" + e) if known else Style.icon("patte"), "teinte": Color.WHITE if known else Color("#b9b2cc"), "cap": Reserve.ESPECES[e].nom if known else "?"})


func sheet(e: String) -> Dictionary:
	var f: Dictionary = Reserve.ESPECES[e]
	if Reserve.row(e).is_empty():
		return {"tex": Style.icon("patte"), "teinte": Color("#b9b2cc"), "nom": "Pas encore venu", "sous": "Un indice, dans l'herbe", "desc": f.indice, "lignes": [[Style.icon("epi"), "Trouve ce qu'il aime, et mets-le dans la mangeoire"]]}
	var n := Reserve.hearts(e)
	var h: Array = f.debout
	var l := [[Style.icon("coeur"), "%d cœur%s sur 3" % [n, "s" if n > 1 else ""], true, Color("#ff7f97")],
		[Style.icon("manger"), "Il adore : %s" % ", ".join(f.aime.map(func(id: String) -> String: return "les fleurs" if id == "fleur" else Db.item_name(id).to_lower()))],
		[Style.icon("soleil" if float(h[0]) < float(h[1]) else "lune"), "Réveillé de %d h à %d h" % [int(h[0]), int(h[1])]]]
	if int(Reserve.row(e).get("k", -9)) == Clock.tour:
		l.append([Style.icon("chrono"), "Une autre caresse comptera dans %s" % Clock.after()])
	return {"tex": Db.icon("bete_" + e), "nom": f.nom, "sous": "Il vit ici, et le portail est ouvert" if e != "tortue" else "Elle vit ici, et le portail est ouvert", "desc": f.sait, "lignes": l}
