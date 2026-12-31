class_name Besoins
extends RefCounted
## Ce qu'il faut pour construire ou fabriquer quelque chose, ce que l'on a déjà, ce qu'il manque, et où le trouver.
## Une seule façon de l'écrire pour l'établi, le mode construction, les quêtes et le rappel à l'écran.

const OR := Color("#f7b531")
## au singulier, au pluriel
const NOMS := {
	"bois": ["bûche", "bûches"], "branche": ["branche", "branches"], "caillou": ["caillou", "cailloux"], "fibre": ["fibre d'herbe", "fibres d'herbe"],
	"argile": ["motte d'argile", "mottes d'argile"], "minerai": ["minerai", "minerais"], "cristal": ["cristal de rêve", "cristaux de rêve"],
	"poussiere_etoile": ["poussière d'étoile", "poussières d'étoile"], "songes": ["piécette", "piécettes"], "engrais": ["engrais", "engrais"],
	"flocon": ["flocon", "flocons"], "coquillage_nacre": ["coquillage de nacre", "coquillages de nacre"], "champignon": ["champignon", "champignons"],
	"quartz": ["quartz rose", "quartz roses"], "amethyste": ["améthyste", "améthystes"], "champilune": ["champilune", "champilunes"], "larme_lune": ["larme de lune", "larmes de lune"],
	"@poisson": ["poisson au choix", "poissons au choix"], "@fruit": ["fruit au choix", "fruits au choix"], "@fleur": ["fleur au choix", "fleurs au choix"], "@legume": ["légume au choix", "légumes au choix"], "@insecte": ["insecte au choix", "insectes au choix"],
}
const SORTES := {"@poisson": "poisson", "@fruit": "pomme", "@fleur": "fleur", "@legume": "graine", "@insecte": "insecte"}


static func some(id: String, n: int) -> String:
	## « 3 bûches », « 1 caillou », « 2 × noix de coco ».
	if NOMS.has(id):
		return "%d %s" % [n, NOMS[id][1 if n > 1 else 0]]
	return "%d × %s" % [n, Db.item_name(id).to_lower()] if n > 1 else "1 %s" % Db.item_name(id).to_lower()


static func coins(n: int) -> String:
	return some("songes", n)


static func rows(c: Dictionary) -> Array:
	## Coût {niv, outil, mat, prix} -> [{id, tex, nom, a, n, teinte}, …]. Le niveau et l'outil ne sont cités que s'ils manquent.
	var out := []
	if int(c.get("niv", 0)) > Jeu.level():
		out.append({"id": "niv", "tex": Style.icon("etoile"), "nom": "Niveau", "a": Jeu.level(), "n": int(c.niv), "teinte": Style.LAVANDE})
	if c.has("outil") and not Jeu.has_tool(c.outil):
		out.append({"id": "outil:" + String(c.outil), "tex": Db.icon(c.outil), "nom": Db.item_name(c.outil), "a": 0, "n": 1, "teinte": Color.WHITE})
	for m: String in c.get("mat", {}):
		out.append({"id": m, "tex": Style.icon(SORTES[m]) if SORTES.has(m) else Db.icon(m), "nom": _title(m), "a": Jeu.total(m), "n": int(c.mat[m]), "teinte": Style.LAVANDE if SORTES.has(m) else Color.WHITE})
	if int(c.get("prix", 0)) > 0:
		out.append({"id": "songes", "tex": Style.icon("songe"), "nom": "Piécettes", "a": int(Jeu.state.songes), "n": int(c.prix), "teinte": OR})
	return out


static func _title(m: String) -> String:
	if NOMS.has(m) and m.begins_with("@"):
		return String(NOMS[m][0]).left(1).to_upper() + String(NOMS[m][0]).substr(1)
	return Db.item_name(m)


static func ready_(list: Array) -> bool:
	return list.all(func(r: Dictionary) -> bool: return r.a >= r.n)


static func sentence(list: Array) -> String:
	## « Il te manque 3 bûches, 2 cailloux et 50 piécettes », ou « » si tout est là.
	var lack := PackedStringArray()
	var lv := 0
	for r: Dictionary in list:
		if r.a >= r.n:
			continue
		if r.id == "niv":
			lv = r.n
		elif String(r.id).begins_with("outil:"):
			lack.append(Db.with_article(String(r.id).trim_prefix("outil:")))
		else:
			lack.append(some(r.id, int(r.n) - int(r.a)) if NOMS.has(r.id) or Db.items.has(r.id) else "%d × %s" % [int(r.n) - int(r.a), String(r.nom).to_lower()])
	var t := ""
	if not lack.is_empty():
		t = "Il te manque " + (lack[0] if lack.size() == 1 else ", ".join(lack.slice(0, -1)) + " et " + lack[-1])
	if lv > 0:
		t = "Il faut le niveau %d" % lv if t == "" else "Il faut le niveau %d. %s" % [lv, t]
	return t


static func lines(list: Array) -> Array:
	## Lignes pour une fiche : [[image, texte, ok, teinte, « il en manque 3 : où les trouver »], …].
	var out := []
	for r: Dictionary in list:
		var ok: bool = r.a >= r.n
		var hint := ""
		if not ok:
			var w := where(r.id)
			if r.id == "niv":
				hint = w
			elif String(r.id).begins_with("outil:"):
				hint = "Il te le manque. " + w
			else:
				hint = "Il en manque %d%s" % [int(r.n) - int(r.a), " : " + w if w != "" else ""]
		out.append([r.tex, "%s  %d / %d" % [r.nom, r.a, r.n], ok, r.teinte, hint])
	return out


static func where(id: String) -> String:
	## Où trouver ce qui manque, selon ce que le joueur sait déjà faire.
	match id:
		"niv":
			var need := Jeu.threshold(Jeu.level() + 1) - int(Jeu.state.eclats)
			return "encore %d éclat%s pour le niveau %d. Ramasse, pêche, construis, rends service : tout en rapporte" % [need, "s" if need > 1 else "", Jeu.level() + 1]
		"songes":
			return "vends tes trouvailles à la Boutique, rends service, creuse la terre grattée" if _has("boutique") else "suis les quêtes, rends service aux habitants, creuse la terre grattée"
		"bois":
			return "approche-toi d'un arbre, puis « Couper du bois »" if Jeu.has_tool("hache") else "fabrique d'abord une hache à l'établi, puis coupe du bois aux arbres"
		"branche":
			return "par terre au pied des arbres, ou secoue-les"
		"caillou":
			return "par terre au pied des rochers, ou casse-les à la pioche" if Jeu.has_tool("pioche") else "par terre au pied des rochers. Avec une pioche, tu pourras aussi les casser"
		"fibre":
			return "fouille les buissons, regarde dans l'herbe"
		"argile":
			return "au pied des rochers, ou sous la terre grattée, à la pelle"
		"minerai":
			return "casse des rochers à la pioche" if Jeu.has_tool("pioche") else "fabrique une pioche à l'établi, puis casse des rochers"
		"or":
			return "dans les rochers, à la pioche. C'est rare : environ une fois sur seize" if Jeu.has_tool("pioche") else "fabrique une pioche à l'établi, puis casse des rochers. L'or est rare"
		"cristal":
			return "il se cache dans les rochers et sous la terre grattée. Il est rare" + (" ; Kaki en vend à l'Atelier" if _has("atelier") else "")
		"poussiere_etoile":
			return "la nuit, secoue un arbre où tourne une étoile"
		"flocon":
			return "l'hiver, quand il neige"
		"champignon":
			return "à l'ombre des sapins"
		"pomme_de_pin":
			return "secoue les sapins"
		"engrais":
			return "à la Jardinerie, ou fabrique-le à l'établi"
		"oeuf":
			return "au poulailler, toutes les demi-heures"
		"laine":
			return "tonds un mouton de ta bergerie"
		"quartz", "amethyste":
			return "dans la grotte, au pied de la falaise, à la pioche" + ("" if id == "quartz" else ". Surtout dans la salle des cristaux") if Cavernes.reached() else "sous l'île. On en saura plus au niveau %d" % int(Db.cles.grotte)
		"champilune":
			return "dans la grotte : ils poussent au pied des parois, et brillent" if Cavernes.reached() else "sous l'île. On en saura plus au niveau %d" % int(Db.cles.grotte)
		"larme_lune":
			return "sur l'îlot du lac, dans la grotte : une seule à la fois"
		"miel":
			return "à la ruche, surtout s'il y a des fleurs autour"
		"coton_nuage", "eclat_soleil", "plume_aurore", "goutte_arc", "fil_lumiere":
			if not Nuages.reached():
				return "tout là-haut, dans le Monde des Nuages. Le train y monte au niveau %d" % int(Db.cles.nuages)
			return "au Monde des Nuages : " + String({"coton_nuage": "secoue les cotonniers, les arbres roses", "eclat_soleil": "casse les cristaux dorés à la pioche", "plume_aurore": "elles sont par terre, sur tous les îlots", "goutte_arc": "au pied de l'arc-en-ciel, quatre à la fois", "fil_lumiere": "la nuit, de 20 h à 6 h, il en descend sept du ciel"}[id])
		"verre_poli", "bois_flotte", "plume_macareux":
			if not Navigation.owned():
				return "en mer. Il te faut un petit bateau : Nérée en vend un" + ("" if Navigation.open() else ", au niveau %d" % Navigation.level())
			return {"verre_poli": "au Rocher du Phare, sur la grève, et parfois dans les bouteilles à la mer", "bois_flotte": "sur la grève des îlots, surtout près de l'épave",
				"plume_macareux": "au Rocher aux Macareux. Contre un poisson, ils t'en laissent trois"}[id]
		"corail_lumineux", "eponge_abysse", "ecaille_abysse", "cristal_marin", "encre_etoile", "perle_noire":
			if not Navigation.owned():
				return "tout au fond de la mer. Il te faut un petit bateau : Nérée en vend un" + ("" if Navigation.open() else ", au niveau %d" % Navigation.level())
			return "au fond de la mer, dans " + String({"corail_lumineux": "le jardin de corail", "eponge_abysse": "la forêt de varech", "ecaille_abysse": "la plaine des lanternes", "cristal_marin": "la plaine des lanternes",
				"encre_etoile": "la plaine des lanternes et près du temple", "perle_noire": "les grandes huîtres violettes"}[id]) + ". Va au large, saute de ton bateau et plonge"
		"pierre_feu", "obsidienne", "fleur_braise", "opale_feu", "glace_bleue", "fleur_givre", "plume_neige", "perle_givre":
			var isle := "volcan" if id in ["pierre_feu", "obsidienne", "fleur_braise", "opale_feu"] else "froid"
			if not Voyages.opens(isle):
				return ("sur l'île du Volcan. Nérée t'y emmène au niveau %d" if isle == "volcan" else "sur l'île du Grand Froid. Nérée t'y emmène au niveau %d") % int(Db.cles[isle])
			var how: String = {"pierre_feu": "de petits cailloux sombres qui luisent, un peu partout par terre", "obsidienne": "par terre, sur la plage, et dans les rochers, à la pioche", "fleur_braise": "elles poussent un peu partout dans la cendre",
				"opale_feu": "très rare, par terre ou dans les rochers", "glace_bleue": "par terre, sur la plage, et dans les rochers, à la pioche", "fleur_givre": "elles poussent un peu partout dans la neige", "plume_neige": "par terre, dans la neige et sur la plage",
				"perle_givre": "très rare, par terre ou dans les rochers"}[id]
			return ("sur l'île du Volcan : %s" if isle == "volcan" else "sur l'île du Grand Froid : %s") % how
		"@fruit":
			return "secoue les arbres"
		"@poisson":
			return "va pêcher"
		"@insecte":
			return "attrape-les au filet"
		"@fleur":
			return "cueille-les dans l'herbe"
		"@legume":
			return "sème et récolte au potager"
	if id.begins_with("outil:"):
		return "Fabrique-le à l'établi, devant ta maison"
	var it: Dictionary = Db.items.get(id, {})
	match it.get("type", ""):
		"fruit":
			return "secoue les arbres" if Nature.FRUIT.values().has(id) or id == "cerise" else "sème et récolte au potager"
		"legume":
			return "sème et récolte au potager"
		"plage":
			if id in ["algue", "oursin", "corail", "perle_mer"]:
				return "plonge là où l'eau fait des bulles, avec une combinaison"
			return "sur la plage, au bord de l'eau"
		"fleur":
			return "cueille-les dans l'herbe"
		"poisson":
			return "va pêcher"
		"insecte":
			return "attrape-le au filet"
		"fossile":
			return "creuse la terre grattée"
		"plat", "produit":
			return "cuisine-le aux fourneaux" if Db.recettes.get(id, {}).get("lieu", "cuisine") == "cuisine" else "fabrique-le à la table du jardinier"
		"graine":
			return "à la Jardinerie, ou dans les buissons" if Jeu.level() >= int(Db.cultures[it.culture].niv) else "Brume en vendra au niveau %d" % int(Db.cultures[it.culture].niv)
		"meuble":
			if it.get("cat", "") in ["potager", "ferme"]:
				return "à la Jardinerie ou à l'établi"
			if it.has("nuee"):
				return "à l'établi, avec ce que l'on récolte au Monde des Nuages"
			return "à l'établi ou à la Boutique"
	return ""


static func _has(b: String) -> bool:
	for id: String in Jeu.home.batiments:
		if Jeu.home.batiments[id].b == b and not Batiments.building(Jeu.home.batiments[id]):
			return true
	return false


static func chips(list: Array, dark := true, px := 21) -> HBoxContainer:
	## Rangée « image 2/5 » : vert quand c'est bon, rouge quand il en manque.
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for r: Dictionary in list:
		var ok: bool = r.a >= r.n
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", Style.box(Color(1, 1, 1, 0.94) if dark else Color(Style.SABLE, 0.7), 14, 0, 0, 3, Style.MENTHE if ok else Style.CORAIL))
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := MarginContainer.new()
		for side in ["left", "right"]:
			m.add_theme_constant_override("margin_" + side, 8)
		for side in ["top", "bottom"]:
			m.add_theme_constant_override("margin_" + side, 3)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := TextureRect.new()
		t.texture = r.tex
		t.modulate = r.teinte
		t.custom_minimum_size = Vector2(px + 9, px + 9)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(t)
		var l := Style.label("%d/%d" % [mini(int(r.a), int(r.n)) if r.id == "songes" else int(r.a), int(r.n)], px, Color("#2f8a68") if ok else Color("#cf4f42"), Style.F_FORT)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(l)
		m.add_child(row)
		c.add_child(m)
		h.add_child(c)
	return h
