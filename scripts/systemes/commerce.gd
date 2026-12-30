class_name Commerce
extends Systeme
## Boutiques : stock du jour tiré de la graine de l'île, achats, ventes, articles exposés sur les podiums.
## Les prix sont affichés partout, rien n'est tiré au sort après paiement.

const SHOPS := {
	"boutique": {"titre": "Chez Grisou", "aime": [], "phrase": "Ouvert, sauf quand c'est fermé."},
	"jardinerie": {"titre": "La jardinerie de Brume", "aime": ["legume", "produit", "fleur", "plante", "plant", "graine"], "phrase": "Les graines préfèrent qu'on leur parle doucement."},
	"port": {"titre": "Le comptoir du port", "aime": ["poisson", "plage"], "phrase": "Tout ce qui sent la mer vaut son pesant de piécettes !"},
	"atelier": {"titre": "L'atelier de Kaki", "aime": ["matiere"], "phrase": "Du solide. Le reste, c'est de la décoration."},
	"musee": {"titre": "La boutique du musée", "aime": ["insecte", "fossile"], "phrase": "Je n'achète que ce que le musée possède déjà, bien sûr."},
	"cafe": {"titre": "La carte d'Honoré", "aime": ["fruit", "plat", "legume", "produit"], "phrase": "Goûte. Non, vraiment, goûte."},
	"couture": {"titre": "Maison Boréal", "aime": [], "phrase": "On n'achète pas un vêtement, on l'adopte."},
	"marche": {"titre": "Le marché nocturne", "aime": [], "phrase": "Ce qui se vend sous les lampions ne se vend pas ailleurs."},
	# la grande ville
	"mille_tiroirs": {"titre": "Aux Mille Tiroirs", "aime": ["meuble"], "phrase": "Tous les styles, tous les jours. On trouve même ce que l'on ne cherchait pas."},
	"paillette": {"titre": "Maison Paillette", "aime": [], "phrase": "Une collection que l'on ne voit qu'ici. Tiens-toi droit, elle te regarde."},
	"casserole": {"titre": "La Casserole d'Étoiles", "aime": ["legume", "poisson", "produit", "plat"], "phrase": "Il n'y a que des grandes portions."},
	"octave": {"titre": "Chez Octave", "aime": [], "phrase": "Tout ce qui fait du bruit gentiment."},
	"verriere": {"titre": "La Verrière", "aime": ["fleur", "plant", "graine", "pousse"], "phrase": "Des couleurs que l'on ne trouve pas dehors."},
	# le bateau de marchandises (voir Cargo)
	"cargo": {"titre": "La Bonne Affaire", "aime": [], "phrase": "Monté du bateau ce matin. Moitié prix, ou presque."},
	# le Monde des Nuages
	"etoffes": {"titre": "Les Étoffes du Ciel", "aime": [], "phrase": "Tissé là-haut, cousu à la main, et cher : il n'y en a pas deux dans le ciel."},
}
const DRAPERS := ["couture", "paillette", "etoffes"]      ## là où l'on n'achète et ne revend que des vêtements
const TYPES := {"poisson": "les poissons", "insecte": "les insectes", "fruit": "les fruits", "legume": "les légumes", "plage": "les coquillages", "matiere": "les matériaux", "fleur": "les fleurs", "plat": "les plats cuisinés", "produit": "les bocaux et la farine"}
const SEA := ["barque_fleurie", "aquarium", "telescope", "tableau_mer", "tonneau", "chaise_longue", "parasol", "hamac", "phare", "cabine_plage", "planche_surf", "casiers", "ancre", "chateau_sable", "piscine", "ballon_plage",
	"voile_ombrage", "chariot_glaces", "gouvernail", "coffre_tresor", "carte_tresor", "cloture_corde", "bocal_poisson"]      ## objets de bord de mer, au comptoir du port
const NIGHT := ["lampe_lune", "statue_etoile", "statue_lune", "borne_etoile", "arche_fleurie", "totem", "boite_musique", "bonsai", "gramophone", "pergola", "boule_facettes", "geode", "champignon_geant", "lampe_bulles", "neon_etoile",
	"fontaine_bambou", "lanterne_pierre", "attrape_reves", "statue_renard"]      ## ce qui brille sous les lampions du marché
const MUSIC := ["piano", "piano_queue", "gramophone", "guitare", "batterie", "harpe", "boite_musique", "peluche", "nounours", "cheval_bascule", "horloge_pied", "coucou", "berceau", "globe"]      ## chez Octave, avec les jouets
const GOOD := 1.2                    ## un commerçant paie mieux ce qu'il connaît
const HOT := 1.5                     ## type recherché du jour, chez Grisou

var _shown: Array = []               ## nœuds exposés dans la pièce ouverte
var _stands := []                    ## [pièce, interaction] posés avec les articles exposés


# --- règles (sans affichage) ---------------------------------------------------------------------------------

static func _rng(tag: String, day: int, seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%d|%s" % [seed_, day, tag])
	return r


static func _pull(r: RandomNumberGenerator, list: Array) -> Variant:
	return list.pop_at(r.randi_range(0, list.size() - 1))


static func deck(tag: String, ids: Array, n: int, day: int, seed_: int) -> Array:
	## Vitrine qui tourne : tout le catalogue défile avant que rien ne revienne, et jamais deux jours de suite le même article.
	n = mini(n, maxi(1, ids.size() / 2))
	if ids.size() <= 1:
		return ids.duplicate()
	var key := {}
	for id: String in ids:
		key[id] = hash("%d|%s|%s" % [seed_, tag, id])
	var ring := ids.duplicate()
	ring.sort_custom(func(a: String, b: String) -> bool: return key[a] < key[b] if key[a] != key[b] else a < b)
	return range(n).map(func(k: int) -> String: return ring[(day * n + k) % ring.size()])


static func stock(shop: String, day: int, level: int, season: String, seed_: int) -> Array:
	## Articles du jour : [{id, prix, n, promo}, …]. Le même jour donne toujours la même vitrine.
	var r := _rng("stock " + shop, day, seed_)
	var out := []
	match shop:
		"boutique":
			var list := Db.items.keys().filter(func(id: String) -> bool:
				var it: Dictionary = Db.items[id]
				return it.type == "meuble" and int(it.niv) <= level + 2 and it.cat not in ["saison", "potager", "ferme"] and common(it))
			for id: String in deck("boutique", list, 14, day, seed_):
				out.append(_item(id, 2))
			if not out.is_empty():
				# une bonne affaire par jour, au vrai prix barré
				var k := r.randi_range(0, out.size() - 1)
				out[k]["promo"] = out[k].prix
				out[k].prix = int(out[k].prix * 0.7)
			for id: String in Db.items:
				if Db.items[id].type == "meuble" and Db.items[id].cat == "saison" and (Db.items[id].get("saison", "") == season):
					out.append(_item(id, 2))
			var next := Db.styles.keys().filter(func(s: String) -> bool: return int(Db.styles[s].niv) > level)
			next.sort_custom(func(a: String, b: String) -> bool: return int(Db.styles[a].niv) < int(Db.styles[b].niv))
			if not next.is_empty() and level >= 4:
				out.append({"id": "style:" + next[0], "prix": 400 + 90 * int(Db.styles[next[0]].niv), "n": 1})
		"jardinerie":
			# toutes les graines de saison que l'on connaît, trois autres au hasard pour la serre, et la prochaine à découvrir
			var good := []
			var rest := []
			for c: String in Potager.seeds_open(level):
				(good if season in Db.cultures[c].saisons else rest).append("graine_" + c)
			for id: String in good:
				out.append(_item(id, 40))
			for k in 3:
				if not rest.is_empty():
					out.append(_item(_pull(r, rest), 20))
			var later: Array = Db.cultures.keys().filter(func(c: String) -> bool: return int(Db.cultures[c].niv) > level)
			later.sort_custom(func(a: String, b: String) -> bool: return int(Db.cultures[a].niv) < int(Db.cultures[b].niv))
			if not later.is_empty():
				out.append(_item("graine_" + later[0], 40).merged({"niv": int(Db.cultures[later[0]].niv)}))
			out.append(_item("engrais", 20))
			# les parcelles sont toujours là ; celles des niveaux suivants se laissent admirer
			for id: String in Db.items:
				if Db.items[id].get("cat", "") in ["potager", "ferme"]:
					var s := _item(id, 6)
					if int(Db.items[id].niv) > level:
						s["niv"] = int(Db.items[id].niv)
					out.append(s)
			var sap := Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].type == "pousse")
			for k in 3:
				out.append(_item(_pull(r, sap), 2))
			for t: String in Db.fleurs:
				if season in Db.fleurs[t].saisons:
					out.append(_item("fl_%s_%d" % [t, r.randi_range(0, 3)], 6))
			out.append(_item(["nat_buisson", "nat_buisson_fleuri", "nat_buisson_baies"][r.randi_range(0, 2)], 3))
		"port":
			if level >= int(Db.cles.voyages) or Voyages.reached():
				out.append({"id": "perle_reve", "prix": 480, "n": 1})
			for id in ["coquillage_nacre", "bois_flotte", "bouteille"]:
				out.append(_item(id, 3))
			var sea := SEA.filter(func(id: String) -> bool: return int(Db.items[id].niv) <= level + 3)
			for id: String in deck("port", sea, 6, day, seed_):
				out.append(_item(id, 1))
		"atelier":
			for m in [["bois", 20], ["caillou", 20], ["argile", 12], ["fibre", 15], ["minerai", 6], ["cristal", 1]]:
				out.append(_item(m[0], m[1]))
			out.append({"id": "nat_rocher%d" % r.randi_range(1, 3), "prix": 120, "n": 2})
			for t in ["hache", "pelle", "arrosoir", "canne", "pioche", "filet"]:
				out.append({"id": t, "prix": 260, "n": 1})
		"cafe":
			var menu := Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].type == "plat" and common(Db.items[id]))
			for id: String in deck("cafe", menu, 6, day, seed_):
				out.append({"id": id, "prix": maxi(30, int(Db.items[id].valeur * 1.6)), "n": 4})
			var fruits := ["poire", "orange", "peche", "citron", "cerise", "fraise"]
			for k in 3:
				out.append(_item(_pull(r, fruits), 5))
		"couture":
			var list: Array = Db.wardrobe["items"].filter(func(w: Dictionary) -> bool: return Jeu.suits(w) and w.has("prix") and int(w.prix) > 0 and not w.has("ville") and not w.has("nuee") and (not w.has("saison") or w.saison == season))
			if not list.is_empty():
				out.append({"id": "tenue:" + Plongee.SUIT, "prix": int(Db.wardrobe_item(Plongee.SUIT).prix), "n": 1})      # toujours là
				if level >= Navigation.level():
					for w: String in [Abysses.CASQUE] + Abysses.BOUTEILLES:
						out.append({"id": "tenue:" + w, "prix": int(Db.wardrobe_item(w).prix), "n": 1})      # et de quoi respirer au fond
				if Jeu.open("motifs"):
					out.append({"id": "tenue:" + Motifs.TEE, "prix": int(Db.wardrobe_item(Motifs.TEE).prix), "n": 1})
				list = list.filter(func(w: Dictionary) -> bool: return w.id not in [Plongee.SUIT, Motifs.TEE, Abysses.CASQUE] + Abysses.BOUTEILLES)
			for id: String in deck("couture", list.map(func(w: Dictionary) -> String: return w.id), 14, day, seed_):
				out.append({"id": "tenue:" + id, "prix": int(Db.wardrobe_item(id).prix), "n": 1})
		"musee":
			for id in ["globe", "terrarium", "machine_ecrire", "tableau_ciel"]:
				out.append(_item(id, 1))
		"marche":
			var rare := []
			for t: String in Db.fleurs:
				for c in [4, 5]:
					rare.append("fl_%s_%d" % [t, c])
			for k in 3:
				out.append({"id": _pull(r, rare), "prix": 220, "n": 2})
			out.append({"id": "poussiere_etoile", "prix": 260, "n": 2})
			out.append({"id": "cristal", "prix": 180, "n": 3})
			var deco := NIGHT.duplicate()
			for id: String in deck("marche", deco, 6, day, seed_):
				out.append(_item(id, 1))
		"mille_tiroirs":
			# un grand magasin : tous les styles et tous les niveaux, dix-huit meubles par jour, deux bonnes affaires
			var all := Db.items.keys().filter(func(id: String) -> bool:
				var it: Dictionary = Db.items[id]
				return it.type == "meuble" and it.cat not in ["saison", "potager", "ferme"] and common(it))
			for id: String in deck("mille_tiroirs", all, 18, day, seed_):
				out.append(_item(id, 3))
			for k in 2:
				var i := (r.randi_range(0, 8) + k * 9) % maxi(1, out.size())
				out[i]["promo"] = out[i].prix
				out[i].prix = int(out[i].prix * 0.75)
			var next := Db.styles.keys().filter(func(s: String) -> bool: return int(Db.styles[s].niv) > level)
			next.sort_custom(func(a: String, b: String) -> bool: return int(Db.styles[a].niv) < int(Db.styles[b].niv))
			for s: String in next.slice(0, 2):
				out.append({"id": "style:" + s, "prix": 400 + 90 * int(Db.styles[s].niv), "n": 1})
		"paillette":
			# la collection de la maison d'abord, puis quelques pièces venues d'ailleurs
			var own: Array = Db.wardrobe["items"].filter(func(w: Dictionary) -> bool: return Jeu.suits(w) and w.has("ville")).map(func(w: Dictionary) -> String: return w.id)
			for id: String in deck("paillette", own, 9, day, seed_):
				out.append({"id": "tenue:" + id, "prix": int(Db.wardrobe_item(id).prix), "n": 1})
			var others: Array = Db.wardrobe["items"].filter(func(w: Dictionary) -> bool: return Jeu.suits(w) and w.has("prix") and int(w.prix) > 0 and not w.has("ville") and not w.has("nuee") and not w.has("saison") and w.id not in [Plongee.SUIT, Motifs.TEE]).map(func(w: Dictionary) -> String: return w.id)
			for id: String in deck("paillette_plus", others, 7, day, seed_):
				out.append({"id": "tenue:" + id, "prix": int(Db.wardrobe_item(id).prix), "n": 1})
		"etoffes":
			# huit pièces par jour, toutes célestes : en deux jours, on a vu la collection entière
			var sky: Array = Db.wardrobe["items"].filter(func(w: Dictionary) -> bool: return Jeu.suits(w) and w.has("nuee")).map(func(w: Dictionary) -> String: return w.id)
			for id: String in deck("etoffes", sky, 8, day, seed_):
				out.append({"id": "tenue:" + id, "prix": int(Db.wardrobe_item(id).prix), "n": 1})
		"cargo":
			# en gros, et à moitié prix. Les quantités sont pour toute la matinée : le bateau ne revient que demain.
			var half := func(id: String, n: int, k := 0.5) -> void:
				var full: int = Db.price(id)
				out.append({"id": id, "prix": maxi(1, int(full * k)), "n": n, "promo": full})
			for m: Array in [["bois", 40], ["caillou", 40], ["fibre", 40], ["argile", 25], ["minerai", 15], ["or", 2]]:
				half.call(m[0], m[1])
			var rare := [["cristal", 3], ["quartz", 4], ["amethyste", 3], ["poussiere_etoile", 2], ["plume_macareux", 4], ["coquillage_nacre", 3], ["bois_flotte", 12], ["engrais", 15]]
			for k in 4:
				var m: Array = _pull(r, rare)
				half.call(m[0], m[1])
			var wares := Db.items.keys().filter(func(id: String) -> bool:
				var it: Dictionary = Db.items[id]
				return it.type == "meuble" and int(it.niv) <= level + 6 and it.cat not in ["saison", "potager", "ferme"] and common(it))
			for id: String in deck("cargo", wares, 9, day, seed_):
				half.call(id, 3, 0.6)
			var clothes: Array = Db.wardrobe["items"].filter(func(w: Dictionary) -> bool: return Jeu.suits(w) and w.has("prix") and int(w.prix) > 0 and not w.has("ville") and not w.has("nuee") and not w.has("saison") and w.id not in [Plongee.SUIT, Motifs.TEE])
			for id: String in deck("cargo_habits", clothes.map(func(w: Dictionary) -> String: return w.id), 5, day, seed_):
				var full := int(Db.wardrobe_item(id).prix)
				out.append({"id": "tenue:" + id, "prix": int(full * 0.6), "n": 1, "promo": full})
			var grains := Potager.seeds_open(level)
			for k in 4:
				if not grains.is_empty():
					half.call("graine_" + String(_pull(r, grains)), 20)
			for id: String in deck("cargo_vivres", Db.items.keys().filter(func(x: String) -> bool: return Db.items[x].type == "plat" and common(Db.items[x])), 4, day, seed_):
				# un plat se revend bien : à moitié prix, on s'enrichirait à ne rien faire. Moins un cinquième, sauf le jour où Grisou en cherche
				var full := maxi(30, int(Db.items[id].valeur * 1.6))
				if hot(day, seed_) == "plat":
					out.append({"id": id, "prix": full, "n": 6})
				else:
					out.append({"id": id, "prix": int(full * 0.8), "n": 6, "promo": full})
			for id: String in deck("cargo_arbres", Db.items.keys().filter(func(x: String) -> bool: return Db.items[x].type == "pousse"), 3, day, seed_):
				half.call(id, 4)
		"casserole":
			var menu := Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].type == "plat" and common(Db.items[id]))
			for id: String in deck("casserole", menu, 10, day, seed_):
				out.append({"id": id, "prix": maxi(30, int(Db.items[id].valeur * 1.6)), "n": 6})
		"octave":
			var toys := Db.items.keys().filter(func(id: String) -> bool:
				return Db.items[id].type == "meuble" and common(Db.items[id]) and (Db.items[id].cat == "jeux" or id in MUSIC))
			for id: String in deck("octave", toys, 14, day, seed_):
				out.append(_item(id, 2))
		"verriere":
			# des couleurs rares, toutes saisons confondues, et de grandes plantes
			var rare := []
			for t: String in Db.fleurs:
				for c in [4, 5]:
					rare.append("fl_%s_%d" % [t, c])
			for id: String in deck("verriere", rare, 6, day, seed_):
				out.append({"id": id, "prix": 200, "n": 3})
			for t: String in Db.fleurs:
				out.append(_item("fl_%s_%d" % [t, r.randi_range(0, 3)], 8))
			var green := Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].type == "meuble" and Db.items[id].cat == "nature" and common(Db.items[id]))
			for id: String in deck("verriere_vert", green, 6, day, seed_):
				out.append(_item(id, 2))
			for id: String in deck("verriere_arbres", Db.items.keys().filter(func(x: String) -> bool: return Db.items[x].type == "pousse"), 4, day, seed_):
				out.append(_item(id, 3))
	return out


static func common(it: Dictionary) -> bool:
	## Ce qui peut passer dans une vitrine ordinaire : ni pièce unique, ni meuble du Monde des Nuages, qui se fabrique et ne se vend pas.
	return not it.has("exclu") and not it.has("nuee")


static func _item(id: String, n: int) -> Dictionary:
	return {"id": id, "prix": Db.price(id), "n": n}


static func hot(day: int, seed_: int) -> String:
	## Ce que Grisou recherche aujourd'hui.
	var r := _rng("recherche", day, seed_)
	return TYPES.keys()[r.randi_range(0, TYPES.size() - 1)]


static func wardrobe_for_sale() -> Array:
	## Vêtements que Boréal reprend : achetés un jour, et pas portés en ce moment.
	return Jeu.state.outfits.filter(func(w: String) -> bool: return int(Db.wardrobe_item(w).get("prix", 0)) > 0 and not Dialogue.wears(w)).map(func(w: String) -> String: return "tenue:" + w)


static func clothes_price(id: String) -> int:
	return maxi(5, int(Db.wardrobe_item(id.trim_prefix("tenue:")).get("prix", 0)) / 2)


static func sell_clothes(id: String) -> int:
	## Revend un vêtement à moitié prix. Il pourra revenir en vitrine.
	if not id in wardrobe_for_sale():
		return 0
	Jeu.state.outfits.erase(id.trim_prefix("tenue:"))
	Jeu.earn(clothes_price(id))
	Jeu.stat("vendus")
	return clothes_price(id)


static func sellable(id: String) -> bool:
	return Db.items.has(id) and Db.items[id].type not in ["outil", "amelioration"] and int(Db.items[id].valeur) > 0


static func spare(id: String) -> int:
	## Combien on peut en vendre : les meubles du village rangés dans la réserve appartiennent au village.
	return maxi(0, Jeu.total(id) - (Village.lent(Jeu.home, id) if Db.items[id].type == "meuble" else 0))


static func offer(id: String, shop: String) -> int:
	## Ce que l'on reçoit pour un exemplaire dans cette boutique.
	var it: Dictionary = Db.items[id]
	var k := 1.0
	if it.type in SHOPS[shop].aime:
		k = GOOD
	if shop == "boutique" and it.type == hot(Clock.today(), int(Jeu.home.graine)):
		k = HOT
	return maxi(1, int(round(int(it.valeur) * k)))


static func bought(shop: String) -> Dictionary:
	## Quantités déjà achetées dans cette boutique. La vitrine change chaque vrai jour ; les rayons, eux, se remplissent à chaque tour.
	if shop == "cargo":
		# la cale ne se remplit pas toutes les demi-heures : une matinée, une cargaison
		var c: Dictionary = Jeu.state.get_or_add("cargo", {})
		if int(c.get("jour", -1)) != Clock.civil():
			c["jour"] = Clock.civil()
			c["pris"] = {}
		return c.pris
	var b: Dictionary = Jeu.state.boutique
	if int(b.get("jour", -1)) != Clock.tour:
		b.clear()
		b["jour"] = Clock.tour
	return b.get_or_add(shop, {})


static func today(shop: String) -> Array:
	## Vitrine du jour, avec ce qu'il en reste.
	var out := stock(shop, Clock.today(), Jeu.level(), Saison.of(), int(Jeu.home.graine))
	var got := bought(shop)
	for s: Dictionary in out:
		s["reste"] = maxi(0, int(s.n) - int(got.get(s.id, 0)))
		if owned(s.id):
			s.reste = 0
			s["deja"] = true
	return out


static func owned(id: String) -> bool:
	if id.begins_with("tenue:"):
		return Jeu.state.outfits.has(id.trim_prefix("tenue:"))
	if id.begins_with("style:"):
		return Jeu.state.styles.has(id.trim_prefix("style:"))
	return Db.items.get(id, {}).get("type", "") == "outil" and Jeu.has_tool(id)


static func buy(shop: String, id: String, n := 1) -> String:
	## Achète. Renvoie « » si tout va bien, sinon la raison.
	for s: Dictionary in today(shop):
		if s.id != id:
			continue
		if s.get("deja", false):
			return "Tu l'as déjà"
		if s.has("niv"):
			return "Ce sera au niveau %d" % int(s.niv)
		if int(s.reste) < n:
			return "Il n'y en a plus. On en remet dans %s" % Clock.after() if shop != "cargo" else "Il n'y en a plus ce matin. Demain, la cale sera pleine"
		if not Jeu.spend(int(s.prix) * n):
			return "Il te manque %d piécettes" % (int(s.prix) * n - int(Jeu.state.songes))
		var got := bought(shop)
		got[id] = int(got.get(id, 0)) + n
		if id.begins_with("tenue:"):
			Jeu.state.outfits.append(id.trim_prefix("tenue:"))
			if id == "tenue:" + Plongee.SUIT:
				Jeu.exploit.emit("c", Plongee.SUIT, 1)
		elif id.begins_with("style:"):
			Jeu.state.styles.append(id.trim_prefix("style:"))
		else:
			Jeu.add_item(id, n, true)
		Jeu.stat("achats", n)
		Jeu.stat("achats_" + shop, n)          # les quêtes demandent d'essayer chaque magasin
		if shop in Marchands.BOUTIQUES and Marchands.market() and not Clock.town:
			Jeu.stat("achats_marche", n)       # ces matins-là, tout se vend dehors
		Jeu.stat("depenses", int(s.prix) * n)
		return ""
	return "Cet article n'est pas en vitrine"


static func sell(shop: String, id: String, n: int) -> int:
	## Vend depuis le sac puis la réserve. Renvoie les songes gagnés.
	if not sellable(id) or n <= 0:
		return 0
	var k := mini(n, spare(id))
	var gain := offer(id, shop) * k
	if k <= 0 or not Jeu.use(id, k):
		return 0
	Jeu.earn(gain)
	Jeu.stat("vendus", k)
	return gain


static func name_of(id: String) -> String:
	if id.begins_with("tenue:"):
		return Db.wardrobe_item(id.trim_prefix("tenue:")).name
	if id.begins_with("style:"):
		return "Carnet : style %s" % Db.styles[id.trim_prefix("style:")].nom
	return Db.item_name(id)


static func icon_of(id: String) -> Texture2D:
	if id.begins_with("tenue:"):
		return load("res://assets/icons/tenue/%s.png" % id.trim_prefix("tenue:"))
	if id.begins_with("style:"):
		return Db.icon("chaise_" + id.trim_prefix("style:"))
	return Db.icon(id)


static func desc_of(id: String) -> String:
	if id.begins_with("tenue:"):
		var w := Db.wardrobe_item(id.trim_prefix("tenue:"))
		return String(w.get("desc", "Coupe %s, %d couleurs au choix." % [String(w.cat).to_lower(), w.colors.size()]))
	if id.begins_with("style:"):
		var s: Dictionary = Db.styles[id.trim_prefix("style:")]
		return "%s Huit recettes de meubles, tout de suite, sans attendre le niveau %d." % [s.desc, int(s.niv)]
	return Db.items[id].desc


# --- dans la boutique ---------------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	var b: String = Db.habitants[who].lieu
	if not SHOPS.has(b) or Habitants.state(who) != "installe":
		return []
	if b == "musee" and not main.inside and not main.stalls.at_stall(who):
		return []
	return [{"t": {"cafe": "Voir la carte", "couture": "Voir la collection", "atelier": "Acheter des matériaux", "casserole": "Voir la carte", "paillette": "Voir la collection", "etoffes": "Voir la collection", "mille_tiroirs": "Voir les tiroirs"}.get(b, "Voir ta boutique"), "vers": "action:boutique"}]


func dialogue(n: String) -> bool:
	if n != "boutique":
		return false
	var who := main.dlg.who
	var words: Array = Db.dialogues[who].get("boutique", [])
	main.dialogue_panel(BoutiquePanel.new(Db.habitants[who].lieu), String(words[randi() % words.size()]) if not words.is_empty() else "Merci de ta visite !")
	return true


func act(i: Interactable) -> bool:
	match i.kind:
		"podium":
			var p := BoutiquePanel.new(i.data.shop)
			p.sel = i.data.id
			Son.play("ui_ouvrir", -6.0)
			p.closed.connect(func() -> void: room_ready(main.room) if main.inside and main.room else null)
			main._open_panel(p)
			return true
		"cabine":
			main._open_dressing(i)
			return true
	return false


func room_ready(r: Interieur) -> void:
	## Expose les articles du jour sur les podiums (et les tenues sur les mannequins).
	room_left()
	if r == null or not SHOPS.has(r.lieu) or r.lieu == "musee":
		return
	var list := today(r.lieu).filter(func(s: Dictionary) -> bool: return not String(s.id).contains(":") and not s.has("niv") and Db.items[s.id].type not in ["outil"] and Db.items[s.id].get("cat", "") != "potager")
	# le plus beau d'abord
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.prix) > int(b.prix))
	var k := 0
	for p: Array in r.plan.get("props", []):
		if p[0] != "podium" or k >= list.size():
			continue
		var s: Dictionary = list[k]
		k += 1
		_expose(r, s, Vector3(p[1], 0.17, p[2]))


func _expose(r: Interieur, s: Dictionary, at: Vector3) -> void:
	var it: Dictionary = Db.items[s.id]
	var mesh := Modeles.item(s.id)
	if mesh == null:
		return
	var node := Node3D.new()
	node.position = Interieur.ORIGIN + at
	main.add_child(node)
	var mi := Modeles.show(s.id)
	var bb := mesh.get_aabb()
	var wide := maxf(bb.size.x, bb.size.z)
	var k := clampf(1.0 / maxf(wide, 0.01), 0.35, 2.4 if it.type != "meuble" else 1.0)
	k = minf(k, 1.35 / maxf(bb.size.y, 0.01))
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(-bb.get_center().x * k, -bb.position.y * k, -bb.get_center().z * k)
	mi.visible = int(s.reste) > 0
	node.add_child(mi)
	node.set_meta("tourne", true)
	_shown.append(node)
	var i := Interactable.make("podium", Interieur.ORIGIN + Vector3(at.x, 0.4, at.z), 1.45, "%s : %d piécettes" % [Db.item_name(s.id), int(s.prix)] if int(s.reste) > 0 else "Déjà vendu", "songe", {"shop": r.lieu, "id": s.id}, 1)
	r.inter.add(i)
	_stands.append([r, i])


func room_left() -> void:
	for n in _shown:
		if is_instance_valid(n):
			n.queue_free()
	_shown.clear()
	for s: Array in _stands:             # sinon chaque passage en boutique ajouterait un bouton de plus
		if is_instance_valid(s[0]):
			s[0].inter.remove(s[1])
	_stands.clear()


func _process(delta: float) -> void:
	for n: Node3D in _shown:
		n.rotation.y += delta * 0.45
