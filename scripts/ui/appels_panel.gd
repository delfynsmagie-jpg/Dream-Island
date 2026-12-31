class_name AppelsPanel
extends LivrePanel
## Le carnet d'adresses du téléphone : tous ceux que l'on connaît. On touche un visage, on appelle.

var tel: Telephone


func _init(t: Telephone) -> void:
	super("Appels", Vector2(1260, 670))
	tel = t
	side_w = 460.0
	tabs = [["ile", "Mon île", "maison"], ["ailleurs", "Ailleurs", "paquebot"]]
	if Telephone.contacts().filter(func(w: String) -> bool: return not Telephone.far(w)).is_empty():
		tab = "ailleurs"


func entries(t: String) -> Array:
	return Telephone.contacts().filter(func(w: String) -> bool: return Telephone.far(w) == (t == "ailleurs")).map(func(w: String) -> Dictionary: return {"id": w, "tex": CourrierPanel.face(w), "cap": Db.habitants[w].nom})


func empty_text(_t: String) -> String:
	return "Personne ici pour l'instant. Parle aux habitants que tu croises : leur numéro s'ajoute tout seul."


func sheet(id: String) -> Dictionary:
	var h: Dictionary = Db.habitants[id]
	var up := tel.awake(id)
	var l := [[Style.icon("lune" if not up else "valider"), "Dort en ce moment" if not up else "Répond en ce moment", true, Style.NUIT_DOUX if not up else Style.MENTHE]]
	return {"tex": CourrierPanel.face(id), "nom": h.nom, "sous": "%d cœur%s" % [Jeu.hearts(id), "s" if Jeu.hearts(id) > 1 else ""], "desc": "%s, %s." % [h.nom, h.metier], "lignes": l,
		"boutons": [["Appeler", Style.MENTHE, "telephone", func() -> void:
			close()
			tel.call_one.call_deferred(id)]]}
