class_name Fiche
extends RefCounted
## Fiche d'une trouvaille : où, quand, record, anecdote. Une seule façon de l'écrire pour le musée, les collections et le sac.

const RARETE := ["Commun", "Peu commun", "Rare", "Très rare"]
const VIE := {"fleur": "sur les fleurs", "tronc": "sur les troncs", "sol": "dans l'herbe", "eau": "près de l'eau douce", "nuit": "dans l'air du soir", "pluie": "sous la pluie"}
const LIEUX := {"mer": "la mer", "riviere": "la rivière", "lac": "le lac", "etang": "l'étang du plateau", "large": "les eaux du large", "geant": "les eaux sombres"}


static func hours(h: Array) -> String:
	if int(h[0]) == 0 and int(h[1]) == 24:
		return "À toute heure"
	return "De %d h à %s" % [int(h[0]), "minuit" if int(h[1]) in [0, 24] else "%d h" % int(h[1])]


static func seasons(s: Array) -> String:
	if s.size() >= 4:
		return "Toute l'année"
	var out := PackedStringArray()
	for x: String in s:
		out.append(String(Saison.NOMS[x]).to_lower())
	var t := " et ".join(out) if out.size() < 3 else "%s, %s et %s" % [out[0], out[1], out[2]]
	return t.left(1).to_upper() + t.substr(1)


static func habitat(it: Dictionary) -> String:
	if it.has("eaux"):
		var out := PackedStringArray()
		for x: String in it.eaux:
			out.append(LIEUX[x])
		var t := "Dans " + " ou ".join(out) if out.size() < 4 else "Dans toutes les eaux"
		if it.eaux == ["large"]:
			t = "Au large, depuis un bateau"
		elif it.eaux == ["geant"]:
			t = "Dans les eaux sombres, loin de l'île, en bateau. Il ne passe que rarement"
		return t + (" (%s)" % ", ".join(PackedStringArray(it.meteo.map(func(m: String) -> String: return String(Saison.METEOS[m]).to_lower()))) if not it.meteo.is_empty() else "")
	if it.has("vie"):
		return String(VIE[it.vie]).left(1).to_upper() + String(VIE[it.vie]).substr(1)
	return ""


static func lines(id: String) -> Array:
	## Lignes pour une fiche : [[image, texte], …].
	var it: Dictionary = Db.items.get(id, {})
	var out := []
	var h := habitat(it)
	if h != "":
		out.append([Style.icon("poisson" if it.type == "poisson" else "feuille"), h])
	if it.type in ["poisson", "insecte"]:
		out.append([Style.icon("calendrier"), seasons(it.saisons)])
		out.append([Style.icon("chrono"), hours(it.heures)])
		if it.saisons.size() < 4:
			for k: String in Voyages.ILES:
				if Voyages.ILES[k].saison in it.saisons and (it.type != "poisson" or it.eaux.any(func(e: String) -> bool: return e in Voyages.EAUX[k])):
					out.append([Style.icon("ile"), "Toute l'année sur " + String(Voyages.ILES[k].nom).left(1).to_lower() + String(Voyages.ILES[k].nom).substr(1)])
	if it.type == "fossile":
		out.append([Style.icon("pelle"), "Là où la terre a été grattée"])
	if it.has("rarete"):
		out.append([Style.icon("etoile"), RARETE[int(it.rarete)]])
	var c: Dictionary = Jeu.state.collection.get(id, {})
	if not c.is_empty() and it.type in ["poisson", "insecte", "fossile"]:
		if c.has("max") and it.type == "poisson":
			out.append([Style.icon("coupe"), "Ton record : %s cm" % str(c.max).replace(".", ",")])
		out.append([Style.icon("main"), "%d trouvé%s, le premier %s" % [int(c.n), "s" if int(c.n) > 1 else "", Saison.when(int(c.j))]])
	return out
