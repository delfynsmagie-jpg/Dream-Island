class_name RegistrePanel
extends LivrePanel
## Le registre de la Maison des marchands : qui tient quoi, à quelles heures, et où chacun se trouve en ce moment.
## On n'y réveille personne : une boutique fermée est fermée.

var main: Main


func _init(m: Main) -> void:
	main = m
	super("Maison des marchands", Vector2(1140, 640))
	side_w = 420.0
	cell = Vector2(150, 150)


func entries(_t: String) -> Array:
	return main.stalls.crew().filter(func(w: String) -> bool: return Commerce.SHOPS.has(Db.habitants[w].lieu)).map(func(w: String) -> Dictionary:
		return {"id": w, "tex": CourrierPanel.face(w), "teinte": Color(Db.habitants[w].get("couleur", "#8f7ee6")), "marque": "lit" if main.stalls.home(w) else ""})


func sheet(id: String) -> Dictionary:
	var h: Dictionary = Db.habitants[id]
	var b: String = h.lieu
	var hours := Marchands.hours(b)
	var l := [[Style.icon("chrono"), "Boutique ouverte de %d h à %s" % [int(hours[0]), "minuit" if int(hours[1]) == 24 else "%d h" % (int(hours[1]) % 24)], true]]
	if b in Marchands.BOUTIQUES:
		l.append([Style.icon("boutique"), "Au marché le mercredi, le samedi et le dimanche, de 8 h à midi", true])
	var now := "Au travail, dans sa boutique."
	if main.stalls.home(id):
		now = "De retour ici pour la nuit. Sa boutique rouvre à %d h." % Marchands.opens(b)
	elif main.stalls.at_stall(id):
		now = "À son étal, devant sa boutique."
	return {"tex": CourrierPanel.face(id), "teinte": Color(h.get("couleur", "#8f7ee6")), "nom": h.nom, "sous": Db.batiments[b].nom, "desc": now, "lignes": l, "boutons": []}


func empty_text(_t: String) -> String:
	return "Personne n'a encore pris de chambre ici."
