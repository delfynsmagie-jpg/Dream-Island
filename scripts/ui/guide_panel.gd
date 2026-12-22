class_name GuidePanel
extends LivrePanel
## Les premiers pas : ce que l'on peut faire sur l'île, étape par étape.


func _init() -> void:
	super("Premiers pas  %d / %d" % [Guide.done_count(), Guide.PAS.size()], Vector2(1260, 670))
	side_w = 470.0
	tabs = [["pas", "Premiers pas", "etoile"]]
	sel = Guide.next()


func entries(_t: String) -> Array:
	var out := []
	for p: Array in Guide.PAS:
		var ok: bool = Guide.store().has(p[0])
		out.append({"id": p[0], "tex": Guide.icon_of(p[0]), "marque": "valider" if ok else ""})
	return out


func sheet(id: String) -> Dictionary:
	for p: Array in Guide.PAS:
		if p[0] == id:
			var ok: bool = Guide.store().has(id)
			var b := []
			if id == Guide.next():
				var on: bool = Settings.get_v("guide")
				b.append(["Ne plus afficher à l'écran" if on else "Afficher à l'écran", Style.SABLE, "oeil", func() -> void:
					Settings.set_v("guide", not on)
					refresh()])
			return {"tex": Guide.icon_of(id), "nom": p[1], "sous": "C'est fait" if ok else ("Prochaine étape" if id == Guide.next() else "Quand tu voudras"), "desc": p[2],
				"lignes": [] if ok else [[Style.icon("songe"), "%d songes" % Guide.SONGES], [Style.icon("etoile"), "%d éclats" % Guide.ECLATS]], "boutons": b}
	return {}
