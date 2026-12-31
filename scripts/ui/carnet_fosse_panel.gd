class_name CarnetFossePanel
extends LivrePanel
## Le carnet des abysses : les quinze bêtes de la grande fosse, et la plus belle photo que l'on a de chacune.


func _init() -> void:
	super("Le carnet des abysses", Vector2(1180, 680))
	side_w = 470.0
	cell = Vector2(130, 130)
	for r in 3:
		tabs.append([str(r), LieuFosse.FOSSES[r], ["bulles", "ancre", "lune"][r]])
	tab = "0"


func entries(which: String) -> Array:
	return SousMarin.of_route(int(which)).map(func(e: String) -> Dictionary:
		var n := int(SousMarin.book().vus.get(e, 0))
		return {"id": e, "tex": Db.icon("fosse_" + e) if n > 0 else Style.icon("camera"), "teinte": Color.WHITE if n > 0 else Color("#b9b2cc"), "cap": "%d sur 3" % n if n > 0 else "?"})


func sheet(e: String) -> Dictionary:
	var f: Array = SousMarin.ESPECES[e]
	var n := int(SousMarin.book().vus.get(e, 0))
	var l := [[Style.icon("carte"), f[2]]]
	if LieuFosse.shy(e):
		l.append([Style.icon("ampoule"), "Elle n'aime pas la lumière : éteins le phare"])
	if n == 0:
		return {"tex": Style.icon("camera"), "teinte": Color("#b9b2cc"), "nom": "Pas encore photographié", "sous": "Un indice", "desc": "", "lignes": l}
	l.push_front([Style.icon("etoile"), ["Photo un peu floue", "Jolie photo", "Photo splendide"][n - 1], n == 3, Color("#f7b531")])
	return {"tex": Db.icon("fosse_" + e), "nom": f[0], "sous": "Il ne vient pas à chaque visite" if e in SousMarin.RARES else "On le voit à chaque visite", "desc": f[1], "lignes": l}
