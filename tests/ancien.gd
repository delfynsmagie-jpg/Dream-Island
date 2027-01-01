extends RefCounted
## Remet une partie d'aujourd'hui dans l'état d'une ancienne version, pour vérifier qu'elle se rouvre sans rien perdre.


static func cadre(w: Dictionary) -> void:
	## Avant la 0.27 : les cases (chemins, falaises, eaux) portent leur ancien numéro, et rien ne pousse sur les terres neuves.
	var off := (int(Db.ile.n) - Monde.ANCIEN) / 2
	w.erase("cadre")
	w.erase("large")
	for l: String in ["chemins", "relief", "eau"]:
		var out := {}
		for k: String in w[l]:
			var c := Vector2i(int(k.get_slice(",", 0)) - off, int(k.get_slice(",", 1)) - off)
			if mini(c.x, c.y) >= 0 and maxi(c.x, c.y) < Monde.ANCIEN:
				out["%d,%d" % [c.x, c.y]] = w[l][k]
		w[l] = out
	pousses(w, "avant4")


static func pousses(w: Dictionary, from: String) -> void:
	## Ce que cet agrandissement-là a fait pousser n'existe pas encore.
	for k: String in ["arbres", "buissons", "rochers", "fleurs"]:
		for id: String in w[k].keys():
			if int(id.substr(1)) >= int(Db.ile[from][k]):
				w[k].erase(id)
