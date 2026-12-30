class_name Vitrine
extends RefCounted
## L'île terminée : tout y est débloqué et construit. Elle sert aux tests, aux outils, et au créateur du jeu, qui la visite
## depuis l'écran titre pour voir ce qui a changé. Personne d'autre ne voit ce bouton : il apparaît seulement sur un téléphone
## où le code du créateur a été tapé (cinq touchers sur le numéro de version). Le code n'est pas ici, seulement son empreinte.
## La visite n'enregistre rien et ne touche à aucune partie.

const SLOT := "_vitrine"
const EMPREINTE := "3834a0aa69d14868921dc628f1743a9b706615c3a934d1f0336f1d6969b12211"
const TOURS := 4000


static func opens(code: String) -> bool:
	## Est-ce le bon code ? Les espaces, les tirets et les minuscules ne comptent pas.
	var h := "island-crossing|" + code.to_upper().replace(" ", "").replace("-", "")
	for i in TOURS:
		h = h.sha256_text()
	return h == EMPREINTE


static func here() -> bool:
	return Jeu.slot == SLOT


## pièces meublées : objet, x, z, angle, couleur, hauteur (au mur)
const PIECES := {
	"salon": {"papier": 8, "sol": 8, "m": [["tapis_scandinave", 0.0, 0.25, 0], ["canape_angle", 0.0, -1.65, 0, 1], ["table_basse", 0.0, 0.15, 0], ["fauteuil_club", 1.36, 0.28, 270, 2], ["coussins", -1.23, 0.44, 90, 1], ["cheminee", -1.89, -2.01, 34], ["bibliotheque_haute", 1.75, -2.1, -28], ["lampadaire_arc", 1.32, -1.17, 180], ["horloge_pied", -2.4, 1.35, 70], ["monstera", 2.35, 1.4, 0], ["bocal_poisson", 0.25, 0.15, 0], ["cadres_photos", 1.08, -2.8, -16, 0, 1.75], ["tableau_mer", -1.0, -2.82, 15, 0, 1.75]]},
	"cuisine": {"papier": 24, "sol": 3, "m": [["evier", -0.9, -1.94, 14], ["cuisiniere", 0.15, -2.1, 0], ["refrigerateur", 1.15, -1.85, -24], ["plan_travail", 1.95, -0.95, -60], ["table_mediterraneen", 0.1, 0.35, 0], ["chaise_mediterraneen", -0.75, 0.35, 90], ["chaise_mediterraneen", 0.95, 0.35, 270], ["corbeille_fruits", -0.08, 0.25, 0], ["grille_pain", 0.3, 0.48, 10, 1], ["tapis_rustique", 0.1, 0.35, 0], ["micro_ondes", 1.83, -1.2, -60], ["machine_cafe", 2.12, -0.65, -60], ["plante_suspendue", -0.94, -2.27, 19, 0, 1.75]]},
	"chambre": {"papier": 3, "sol": 12, "m": [["lit_fantaisie", -1.0, -0.94, 16], ["armoire_reve", 0.95, -1.8, -20], ["coiffeuse", 1.95, 0.35, -78, 3], ["tapis_nuage", 0.3, 0.5, 0], ["table_nuit", -2.05, -0.75, 60], ["lampe_bulles", -2.05, -0.75, 0], ["nounours", -0.04, -1.77, 0], ["boule_facettes", -2.0, 0.75, 0], ["attrape_reves", -1.22, -2.16, 26, 0, 1.75], ["guirlande_lumineuse", 1.14, -2.19, -24, 0, 2.1]]},
	"bain": {"papier": 23, "sol": 7, "m": [["baignoire", -0.9, -1.55, 18], ["lavabo", 0.55, -2.05, -8], ["douche", 1.5, -1.45, -38], ["toilettes", 2.0, -0.3, -80], ["machine_laver", -2.05, 0.05, 80], ["panier_linge", -1.75, 0.75, 60], ["tapis_nuage", 0.2, 0.5, 0, 1], ["porte_serviettes", 1.85, 0.85, -80], ["miroir_soleil", 0.88, -2.29, -18, 0, 1.85]]},
	"bureau": {"papier": 13, "sol": 14, "m": [["table_moderne", -0.2, -1.55, 0, 1], ["chaise_bureau", -0.2, -0.85, 180, 1], ["ordinateur", -0.2, -1.6, 0], ["machine_ecrire", 1.95, -0.5, -70], ["etagere_luxe", 1.35, -1.75, -32], ["bibliotheque_haute", -1.6, -1.65, 36], ["globe", 1.9, 0.2, 0], ["tapis_luxe", 0.1, 0.4, 0], ["chevalet", 1.5, 0.95, -40], ["lampe_luxe", -1.95, 0.55, 0], ["malle_voyage", -1.9, -0.4, 80], ["carte_tresor", -1.02, -2.24, 21, 0, 1.75], ["gouvernail", 0.94, -2.27, -19, 0, 1.75]]},
	"cave": {"papier": 14, "sol": 11, "m": [["borne_arcade", -2.2, -1.5, 45], ["flipper", -1.35, -1.95, 22], ["distributeur_bonbons", -0.55, -2.5, 0], ["bar", 1.55, -1.75, -30], ["tabouret_bar", 1.1, -1.25, 150], ["tabouret_bar", 1.7, -0.95, 150], ["billard", -1.2, 0.1, 90, 1], ["baby_foot", 1.35, 0.55, 90], ["boule_facettes", 2.75, -0.5, 0], ["television", 0.45, -2.45, 0], ["neon_etoile", -1.23, -2.75, 19, 0, 1.8], ["affiche_cinema", 1.32, -2.72, -20, 0, 1.6]]},
	"grenier": {"papier": 20, "sol": 0, "m": [["lits_superposes", -1.75, -1.19, 24], ["tipi", 1.95, -1.15, -24], ["tapis_soleil", 0.1, 0.45, 0], ["petit_train", 0.1, 0.45, 0], ["maison_poupee", 0.75, -2.35, -8], ["nounours", -0.3, -2.1, 0], ["robot", 1.15, 0.55, -40], ["cheval_bascule", 2.5, 0.5, -60], ["arbre_chat", -2.6, 0.35, 70], ["batterie", 1.79, 1.28, -50], ["guitare", -2.0, 1.2, 50], ["lampe_lune", -0.95, 0.9, 0]]},
}


static func quiet_day() -> void:
	## Pour la visite : plus aucune quête à l'écran.
	for s: String in Guide.steps():
		Guide.store()[s] = 1


static func everything(s: Dictionary) -> void:
	## Tout ce qui se gagne ailleurs que sur l'île : les véhicules, la mer, les abysses, les nuages, la grande ville, les airs. Ce qui
	## s'ajoute au jeu s'ajoute ici : l'essai t_vitrine_complete refuse une version où il manque quelque chose.
	s.vehicules = {"a": {"roller": 1}, "choix": "velo"}
	for id: String in Db.vehicules:
		s.vehicules.a.get_or_add(id, 0)
	# la mer : six îlots visités, le vieux phare rallumé, le tour de l'île fait
	for id: String in Large.plan().ilots:
		Navigation.store().vus[id] = Clock.today()
		s.stats["ilot_" + id] = 1
	s.world["phare"] = 1
	Navigation.store().record = 96.0
	s.stats.merge({"mer": 4000, "tours_mer": 3, "coffres_mer": 1, "macareux": 1, "geants_peches": 3, "sauts_mer": 5, "coffres_enigmes": 2, "ilot_enigmes": 1}, true)
	# les abysses : tout l'équipement, tous les endroits, le Roi Bernard vaincu
	for z: Array in LieuAbysses.ZONES:
		Abysses.store().vues[z[0]] = Clock.today()
	Abysses.store().fond = 60
	s.stats.merge({"abysses": 12, "abysse_prises": 60, "abysses_fond": 3, "perles_noires": 6, "coffres_epave": 2, "temples": 3, "bernards": 2}, true)
	Defis.mine().temple.vaincus = 2
	# le Monde des Nuages : les trois soleils debout, l'offrande faite, le Grand Soleil allumé
	for k: String in Nuages.SOLEILS:
		s.stats["reveil_" + k] = 1
	for k: String in Nuages.OFFRANDE:
		s.stats["don_" + k] = int(Nuages.OFFRANDE[k])
	s.stats.merge({"grand_soleil": 1, "pierre_ciel": 1, "nuages": 8, "baleineaux": 1, "dragonnets": 1}, true)
	s.nuages.visites = 8
	for w: String in Celestes.RARES:
		s.flags["rencontre_" + w] = true
	# les points à dépenser, et les étoiles qui ouvrent les niveaux difficiles
	s.rollers.merge({"pts": 3000, "courses": 12, "victoires": 5, "vu": true}, true)
	s.minuit.merge({"pts": 3000, "parties": 6, "ombres": 400}, true)
	Defis.mine().arene.pts = 1500
	Defis.mine().manoir.pts = 2500
	s.stats.merge({"villes": 5, "parcours": 6, "combats_gagnes": 4, "barons": 2, "vols": 6, "etoiles_vol": 27, "rangs_metiers": 6, "instruments_scene": 5, "beaux_concerts": 4, "concerts": 6}, true)
	for k in 3:
		Defis.mine().parcours.temps[str(k)] = [28.0, 41.0, 55.0][k]
		for j: String in Metiers.LISTE:
			Metiers.mine().etoiles["%s:%d" % [j, k]] = 3
		for j: String in Recre.JEUX:
			Recre.mine().etoiles["%s:%d" % [j, k]] = 3
		for j: String in Vol.JEUX:
			Vol.mine().etoiles["%s:%d" % [j, k]] = 3
	for f: String in ["poulpe", "baleineau", "temple_vu", "saut_du_bateau", "air_des_bulles", "en_mer", "saut_montre", "saut_falaise"]:
		s.flags[f] = true


const AILLEURS := ["tente", "boite_lettres", "panneau_fetes", "portail_rollers", "pousse_lumiere", "jeune_lumiere"]      ## ils viennent tout seuls, ou ont déjà grandi


static func outdoors() -> Array:
	## Tous les objets d'extérieur que l'île terminée doit montrer.
	return Db.items.keys().filter(func(id: String) -> bool:
		var it: Dictionary = Db.items[id]
		return it.type == "meuble" and it.get("lieu", "") == "dehors" and it.get("saison", "") == "" and id not in AILLEURS)


static func buildings() -> Array:
	## Tous les bâtiments que l'on peut avoir sur son île (les maisons des villageois à part : l'île en accueille cinq).
	var out: Array = Db.village.batiments.keys()
	for b: String in Db.read_json("res://data/batiments.json"):
		if b not in out:
			out.append(b)
	return out


static func missing() -> Array:
	## Ce qui manquerait à l'Île terminée : un bâtiment, un véhicule, un vêtement, un compagnon… Vide quand tout y est.
	var out := []
	var w: Dictionary = Jeu.state.world
	var there: Array = w.batiments.values().map(func(o: Dictionary) -> String: return o.b)
	for b: String in buildings():
		if b not in there:
			out.append("bâtiment %s" % b)
	if there.filter(func(b: String) -> bool: return b.begins_with("chez_")).size() < 5:
		out.append("cinq maisons de villageois")
	if int(w.maison.niveau) < Plans.TRAVAUX.size() - 1:
		out.append("la maison à son dernier agrandissement")
	for p: String in Plans.PIECES:
		if not w.maison.pieces.has(p):
			out.append("pièce %s" % p)
		elif PIECES.has(p) and (w.maison.pieces[p].poses as Dictionary).size() < 6:
			out.append("pièce %s presque vide" % p)
	var shown := {}
	for o: Dictionary in w.poses.values():
		shown[o.i] = true
	for id: String in outdoors():
		if not shown.has(id):
			out.append("objet d'extérieur %s" % id)
	for id: String in Db.vehicules:
		if not Jeu.state.vehicules.a.has(id):
			out.append("véhicule %s" % id)
	for o: Dictionary in Db.wardrobe["items"]:
		if o.has("verrou") and not Jeu.state.outfits.has(o.id):
			out.append("vêtement %s" % o.id)
	for r: String in Db.recettes:
		if not Jeu.knows(r):
			out.append("recette %s" % r)
	for id: String in Db.items:
		var it: Dictionary = Db.items[id]
		if it.type == "outil" and not Jeu.state.outils.has(id) or it.type == "meuble" and int(Jeu.state.reserve.get(id, 0)) < 1 or it.type in ["poisson", "insecte", "fossile"] and not Jeu.state.musee.has(id):
			out.append("%s %s" % [it.type, id])
	for k: String in Db.betes.especes:
		if Db.betes.especes[k].get("cadeau", false) and not Db.betes.especes[k].get("galerie", false) and not Jeu.state.compagnons.liste.any(func(c: Dictionary) -> bool: return c.e == k):
			out.append("compagnon %s" % k)
	for id: String in Large.plan().ilots:
		if not Navigation.store().vus.has(id):
			out.append("îlot %s" % id)
	if int(w.get("phare", 0)) == 0 or not Nuages.lit() or not Nuages.offering_done() or Abysses.first_time():
		out.append("le phare, le Grand Soleil ou le temple")
	for s: String in Guide.steps():
		if not Guide.store().has(s) and not Guide.ok(s):
			out.append("étape %s" % s)
	return out


static func prepare() -> void:
	## Écrit une île vitrine toute neuve dans l'état courant.
	Jeu.state = Jeu.new_state()
	var s := Jeu.state
	s.vitrine = true
	s.started = true
	s.created = Time.get_datetime_string_from_system()
	s.name = "Alix"
	s.look = Avatar.default_look().merged({"corps": "f", "skin": 2, "hair": 3, "hair_color": 1, "eye_color": 3, "top": ["robe", 0], "hat": ["couronne", 0], "shoes": ["bottes", 0]}, true)
	s.world = Db.read_json("res://data/vitrine.json")
	Jeu._whole_numbers(s.world)
	Jeu._fill(s.world, Monde.vide(1))
	Monde.parceller(s.world)
	Monde.liberer(s.world)               # le camp d'Aubin et la boîte aux lettres
	s.eclats = Jeu.threshold(Jeu.LEVEL_ALL)
	s.vu_niveau = Jeu.LEVEL_ALL
	s.songes = 60000
	s.bag_size = 40
	s.styles = Db.styles.keys()
	for id: String in Db.succes:         # ici, on se promène : pas de pluie de récompenses
		s.succes[id] = 1
	s.records["succes_vus"] = Db.succes.size()
	for id: String in Db.items:
		var it: Dictionary = Db.items[id]
		match it.type:
			"outil":
				s.outils.append(id)
			"meuble":
				s.reserve[id] = 2
			"plant":
				s.reserve[id] = 3
			"pousse":
				s.reserve[id] = 4
			"graine", "jardin":
				s.reserve[id] = 12
			"matiere", "magie":
				s.reserve[id] = 60
			"poisson", "insecte", "fossile":
				s.collection[id] = {"n": 1, "j": 1}
				if it.has("taille_cm"):
					s.collection[id]["max"] = float(it.taille_cm[0] + it.taille_cm[1]) * 0.5
				s.musee[id] = 1
			"legume", "fruit", "plat":
				s.reserve[id] = 6
				s.collection[id] = {"n": 1, "j": 1}
	for r: String in Db.recettes:
		s.recettes.append(r)
	for w: Dictionary in Db.wardrobe["items"]:
		if w.has("verrou"):
			s.outfits.append(w.id)
	s.quests["pierre"] = "finie"
	s.compagnons = {"liste": [{"e": "chiot", "p": 0, "v": 1, "c": 1, "n": "Biscuit", "j": 1, "a": 120}, {"e": "chaton", "p": 5, "v": 0, "c": 3, "n": "Moka", "j": 1, "a": 70}, {"e": "nuageon", "p": 11, "v": 0, "c": 2, "n": "Bulle", "j": 1, "a": 40}, {"e": "dragonnet", "p": 13, "v": 1, "c": 0, "n": "Braise", "j": 1, "a": 80}, {"e": "baleineau", "p": 10, "v": 0, "c": 2, "n": "Écume", "j": 1, "a": 60}, {"e": "poulpe", "p": 21, "v": 10, "c": 12, "n": "Ventouse", "j": 1, "a": 60}], "avec": 0}
	s.world["grotte"] = {"p0": Cavernes.RIGHT[0], "p1": Cavernes.RIGHT[1], "p2": Cavernes.RIGHT[2]}
	for k: String in Cavernes.DOORS:
		s.world.grotte[k] = Cavernes.DOORS[k]
	for k: String in Cavernes.CHESTS.values():
		s.world.grotte[k] = 1
	s["grotte"] = {"salles": Grotte.NAMES.duplicate(), "oeuf": 5}
	s["motifs"] = {"liste": [0, 7, 1, 4, 6].map(func(k: int) -> Dictionary: return {"n": Db.motifs.modeles[k].nom, "d": Db.motifs.modeles[k].d}), "choix": 0}
	var turn := 0
	for id: String in s.world.poses:         # chaque drapeau et chaque chevalet montre un dessin différent
		if Db.items[s.world.poses[id].i].has("dessin"):
			s.world.poses[id]["m"] = Db.motifs.modeles[[0, 8, 4, 10, 6, 1][turn % 6]].d
			turn += 1
	everything(s)
	for f in ["rencontre_aubin", "tutoriel", "premieres_graines", "lettre_bienvenue", "lettre_compagnon", "dragonnet", "fresque"]:
		s.flags[f] = true
	for who: String in Db.habitants:
		# tous les commerçants, et les cinq villageois qui ont leur maison ici
		if Citadins.is_one(who) or Db.habitants[who].get("voisin", false) and not s.world.batiments.has(Db.habitants[who].lieu):
			continue
		s.flags["rencontre_" + who] = true
		s.flags["emmenage_" + who] = true
		s.habitants[who] = {"etat": "installe", "jour": Clock.today() - 3}
		s.friends[who] = 64
	for p: String in PIECES:
		if not s.world.maison.pieces.has(p):
			continue
		var room: Dictionary = s.world.maison.pieces[p]
		room.papier = PIECES[p].papier
		room.sol = PIECES[p].sol
		room.poses = {}
		for m: Array in PIECES[p].m:
			var top := Poses.support_in(room.poses, m[0], Vector2(m[1], m[2]))      # un petit objet se pose sur le meuble du dessous
			var id := Monde.poser(room.poses, s.world, m[0], m[1], m[2], m[3], int(m[4]) if m.size() > 4 else 0, float(m[5]) if m.size() > 5 else (0.0 if top.is_empty() else float(top[1])))
			if not top.is_empty():
				room.poses[id]["s"] = top[0]
	Clock.tour = 3
	s.day = 3
