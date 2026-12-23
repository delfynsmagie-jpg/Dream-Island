class_name Vitrine
extends RefCounted
## « Île vitrine » : une partie à part où tout est débloqué et construit, pour tout essayer sans attendre.
## Elle vit dans son propre fichier et n'écrase jamais la vraie partie.

const SLOT := "_vitrine"

## pièces meublées : objet, x, z, angle, couleur, hauteur (au mur)
const PIECES := {
	"salon": {"papier": 8, "sol": 8, "m": [["tapis_scandinave", 0.0, 0.25, 0], ["canape_scandinave", 0.0, -1.75, 0], ["table_scandinave", 0.0, 0.2, 0], ["pouf", -1.35, 0.35, 90], ["pouf", 1.35, 0.35, 270, 1], ["cheminee", -1.7, -2.1, 26], ["bibliotheque_haute", 1.65, -2.15, -26], ["plante_reve", 2.35, 1.4, 0], ["horloge_pied", -2.4, 1.35, 70], ["tableau_mer", 0.95, -2.8, 0, 0, 1.75], ["tableau_montagne", -0.95, -2.8, 0, 0, 1.75], ["service_the", 0.0, 0.2, 0]]},
	"cuisine": {"papier": 24, "sol": 3, "m": [["evier", -0.95, -2.0, 14], ["cuisiniere", 0.15, -2.1, 0], ["refrigerateur", 1.15, -1.85, -24], ["plan_travail", 1.95, -0.95, -60], ["table_mediterraneen", 0.1, 0.35, 0], ["chaise_mediterraneen", -0.75, 0.35, 90], ["chaise_mediterraneen", 0.95, 0.35, 270], ["corbeille_fruits", 0.1, 0.35, 0], ["tapis_rustique", 0.1, 0.35, 0]]},
	"chambre": {"papier": 3, "sol": 12, "m": [["lit_fantaisie", -1.05, -1.0, 16], ["armoire_reve", 0.95, -1.8, -20], ["commode_fantaisie", 1.95, 0.55, -78], ["tapis_fantaisie", 0.3, 0.5, 0], ["lampe_fantaisie", -2.1, 0.45, 60], ["peluche", 0.35, 0.75, 0], ["boite_musique", 1.95, 0.55, -78], ["guirlande", -0.2, -2.4, 0, 0, 2.1]]},
	"bain": {"papier": 23, "sol": 7, "m": [["baignoire", -0.9, -1.55, 18], ["lavabo", 0.75, -2.0, -14], ["toilettes", 1.75, -1.25, -48], ["porte_serviettes", -2.1, 0.1, 80], ["tapis_minimaliste", 0.2, 0.5, 0], ["monstera", 1.9, 0.75, 0], ["miroir_soleil", 0.55, -2.45, 0, 0, 1.85]]},
	"bureau": {"papier": 13, "sol": 14, "m": [["bureau", -0.2, -1.55, 0], ["chaise_luxe", -0.2, -0.85, 180], ["etagere_luxe", 1.35, -1.75, -32], ["bibliotheque_haute", -1.6, -1.65, 36], ["globe", 1.9, 0.2, 0], ["machine_ecrire", -0.2, -1.55, 0], ["tapis_luxe", 0.1, 0.4, 0], ["chevalet", 1.5, 0.95, -40], ["lampe_luxe", -1.95, 0.55, 0]]},
	"cave": {"papier": 14, "sol": 11, "m": [["tonneau", -2.1, -1.6, 0], ["tonneau", -1.5, -2.0, 0, 1], ["coffre", 0.0, -2.3, 0], ["piano", 1.4, -1.3, -30], ["tabouret_reve", 0.7, -0.4, 150], ["tapis_rustique", -0.3, 0.5, 0], ["gramophone", -2.3, 0.4, 80], ["bougies", 0.0, -2.3, 0], ["canape_rustique", -0.5, -0.6, 0]]},
	"grenier": {"papier": 20, "sol": 0, "m": [["telescope", 1.5, -1.3, -30], ["lit_japonais", -1.6, -1.1, 18], ["tapis_reve", 0.2, 0.4, 0], ["pile_livres", 0.6, 0.6, 20], ["fauteuil_nuage", 0.0, -1.9, 0], ["cheval_bascule", 2.3, 0.5, -60], ["terrarium", 2.1, -0.4, 0], ["lampe_lune", -2.5, 0.6, 0], ["machine_ecrire", -0.8, 0.9, 20]]},
}


static func prepare() -> void:
	## Écrit une île vitrine toute neuve dans l'état courant.
	Jeu.state = Jeu.new_state()
	var s := Jeu.state
	s.vitrine = true
	s.started = true
	s.created = Time.get_datetime_string_from_system()
	s.name = "Alix"
	s.look = Avatar.default_look().merged({"skin": 2, "hair": 3, "hair_color": 1, "eye_color": 3, "top": ["robe", 0], "hat": ["couronne", 0], "shoes": ["bottes", 0]}, true)
	s.world = Db.read_json("res://data/vitrine.json")
	Jeu._whole_numbers(s.world)
	Jeu._fill(s.world, Monde.vide(1))
	s.eclats = Jeu.threshold(Jeu.LEVEL_MAX)
	s.vu_niveau = Jeu.LEVEL_MAX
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
	s.vehicules = {"a": {"trottinette": 0, "velo": 0, "roller": 1, "skateboard": 0}, "choix": "velo"}
	for f in ["rencontre_aubin", "tutoriel", "premieres_graines", "lettre_bienvenue"]:
		s.flags[f] = true
	for who: String in Db.habitants:
		# tous les commerçants, et les cinq villageois qui ont leur maison ici
		if Db.habitants[who].get("voisin", false) and not s.world.batiments.has(Db.habitants[who].lieu):
			continue
		s.flags["rencontre_" + who] = true
		s.flags["emmenage_" + who] = true
		s.habitants[who] = {"etat": "installe", "jour": 1}
		s.friends[who] = 64
	for p: String in PIECES:
		if not s.world.maison.pieces.has(p):
			continue
		var room: Dictionary = s.world.maison.pieces[p]
		room.papier = PIECES[p].papier
		room.sol = PIECES[p].sol
		room.poses = {}
		for m: Array in PIECES[p].m:
			Monde.poser(room.poses, s.world, m[0], m[1], m[2], m[3], int(m[4]) if m.size() > 4 else 0, float(m[5]) if m.size() > 5 else 0.0)
	Clock.day = 3
	Clock.hour = 10.0
	s.day = 3
	s.hour = 10.0
