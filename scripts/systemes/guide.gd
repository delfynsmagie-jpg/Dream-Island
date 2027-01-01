class_name Guide
extends Systeme
## Le fil de l'aventure : des chapitres, dans l'ordre, et dans chacun quelques étapes. Chaque chapitre fait découvrir un
## lieu ou un savoir-faire, et se termine par un cadeau. Une étape se coche toute seule dès qu'elle est faite, même en
## avance : on n'est jamais bloqué, et il y a toujours une prochaine étape.

## identifiant -> [titre, explication, icône, lieu où aller (ou « »)]
const PAS := {
	"hache": ["Fabriquer une hache", "L'établi est devant ta maison, à gauche de la porte. Touche-le, choisis la hache, puis « Fabriquer ».", "hache", "etabli"],
	"bois": ["Couper du bois", "Approche-toi d'un arbre et choisis « Couper du bois ». Chaque coup fait tomber une bûche, l'arbre reste debout.", "bois", ""],
	"pioche": ["Fabriquer une pioche", "À l'établi, comme la hache. Elle casse les rochers.", "pioche", "etabli"],
	"roche": ["Casser un rocher", "Approche-toi d'un rocher et choisis « Frapper ». On y trouve cailloux, argile, minerai, et parfois un cristal.", "caillou", ""],

	"voir_boutique": ["Rencontrer Grisou", "Le chat au béret tient la Boutique. Il s'y trouve une partie de la journée, sinon il se promène tout près.", "boutique", "boutique"],
	"vendre": ["Vendre trois trouvailles", "Entre dans la Boutique, va au comptoir, onglet « Vendre ». Fruits, coquillages, branches : tout se vend.", "vendre", "boutique"],
	"meuble": ["Acheter un meuble", "À la Boutique, onglet « Acheter ». Les articles changent chaque jour.", "meuble", "boutique"],
	"poser": ["Poser un objet", "Le bouton « Construire », en haut de l'écran, ouvre ta réserve. Choisis un objet, glisse-le, puis valide.", "construire", ""],

	"manger": ["Manger quelque chose", "Les deux barres, en haut de l'écran, disent si tu as faim ou soif. Touche-les : tout ce qui se mange dans ton sac apparaît. Un fruit suffit.", "pomme", ""],
	"boire": ["Boire de l'eau fraîche", "Au bord de la rivière, à la fontaine ou au puits, choisis « Boire ». C'est toujours gratuit. L'eau de mer, elle, est trop salée.", "goutte", ""],

	"panneau": ["Lire le panneau des événements", "Il est tout près de la mairie, avec une horloge sur le toit. Tout ce qui se fête y est écrit, avec l'heure et l'endroit.", "calendrier", "panneau_fetes"],
	"lumiere": ["Entrer dans la lumière de minuit", "Chaque nuit, de 22 h à minuit, une lumière descend quelque part sur l'île. La carte montre où. Marche dedans, et laisse-toi porter.", "eclat", ""],
	"ombres": ["Faire éclater 60 ombres", "Dans la grande cage, garde le doigt sur l'étoile : la baguette vise toute seule. Toi, tu bouges. Tu n'as pas fini ? La lumière revient chaque nuit.", "etoile", ""],
	"echange": ["Échanger tes points", "Après les trois minutes, va voir la machine ou le Capitaine Zouf : chaque point devient une piécette, et tu rentres chez toi.", "echange", ""],

	"etal": ["Aller au marché", "Le mercredi, le samedi et le dimanche, de 8 h à midi, tous les marchands de l'île sortent leur étal devant leur boutique. Approche-toi de l'un d'eux.", "etal", "boutique"],
	"achat_marche": ["Faire tes courses au marché", "Achète trois choses aux étals. Les marchands y vendent la même chose que dedans, mais on se croise, et on bavarde.", "panier", "boutique"],

	"voir_garage": ["Rencontrer Ventôse", "La tortue la plus rapide de l'île vend tout ce qui roule.", "ventose", "garage"],
	"vehicule": ["Acheter un véhicule", "Trottinette, vélo, rollers ou skateboard : entre dans le magasin et touche celui qui te plaît.", "velo", "garage"],
	"rouler": ["Rouler 200 mètres", "Dehors, touche le bouton du véhicule pour monter dessus, puis en avant !", "trottinette", ""],

	"remise": ["Construire ton garage", "Aubin a les plans, à la mairie : choisis « Je voudrais bâtir… », puis ton garage. Tu le poses où tu veux, et tous tes véhicules y ont leur place.", "voiture", "remise"],
	"sortie_garage": ["Repartir de ton garage", "Entre, approche-toi d'un véhicule, et choisis « Sortir avec ». La grande porte s'ouvre, et tu es déjà en selle.", "velo", "remise"],
	"engin_deux": ["Avoir un engin à deux places", "Le tandem est chez Ventôse. La voiture et la moto du Circuit Étincelle, ton bateau, ton avion et ton hélicoptère ont aussi une deuxième place.", "tandem", "garage"],
	"balade": ["Emmener quelqu'un", "Choisis ton engin à deux places, parle à un voisin et propose-lui « Tu viens faire un tour ? ». Un ami en visite, lui, monte tout seul derrière toi.", "amis", ""],

	"voir_piste": ["Passer le portail du circuit", "Une grande arche arc-en-ciel, avec une étoile tout en haut. Traverse-la entre 8 h et 22 h, puis choisis ta course.", "circuit", "portail_rollers"],
	"course_rollers": ["Finir une course", "Au comptoir, inscris-toi. Trois tours, cinq habitants, et toi. Tout est prêté.", "drapeau", "portail_rollers"],
	"elan": ["Prendre trois élans", "Pendant la course, « Élan » ou « Turbo » te fait filer. Il se recharge tout seul, et chaque étoile ramassée le remplit un peu.", "chrono", "portail_rollers"],
	"tenue_piste": ["Choisir un cadeau au circuit", "Chaque course rapporte des points, même la dernière place. Chaque piste a sa boutique, et les points servent dans les trois. Le Grand Prix, de 14 h à 18 h, double tout.", "cintre", "portail_rollers"],
	"course_voiture": ["Finir une course de voitures", "Au portail du circuit, choisis les voitures. Klaxon t'inscrit, et la voiture est prêtée.", "voiture", "portail_rollers"],
	"derapage": ["Réussir trois dérapages", "En voiture, tiens « Dérapage » en tournant, puis lâche : la voiture bondit.", "derapage", "portail_rollers"],
	"course_moto": ["Finir une course de motos", "Au portail du circuit, choisis les motos. Béquille t'inscrit, et la moto est prêtée.", "moto", "portail_rollers"],
	"figure": ["Réussir trois figures", "À moto, décolle sur une bosse et touche « Figure ! » pendant que tu es en l'air.", "etoile", "portail_rollers"],

	"voir_port": ["Rencontrer Nérée", "La loutre du port parle fort, mais elle sait tout de la mer.", "ancre", "port"],
	"canne": ["Fabriquer une canne à pêche", "À l'établi. Les fibres se trouvent en fouillant les buissons.", "canne", "etabli"],
	"poisson": ["Pêcher un poisson", "Une ombre dans l'eau ? Place-toi face à elle et choisis « Pêcher ». Quand le bouchon plonge, touche l'écran.", "poisson", ""],
	"achat_port": ["Acheter quelque chose au port", "Au comptoir du port : coquillages, bouteilles et souvenirs de la mer.", "panier", "port"],

	"voir_couture": ["Rencontrer Boréal", "Le pingouin couturier a ouvert une maison sous une grande capeline rose.", "cintre", "couture"],
	"vetement": ["Acheter un vêtement", "À la maison de couture, onglet « Acheter ». Boréal rachète aussi ce que tu ne portes plus.", "cintre", "couture"],
	"tenue": ["Changer de tenue", "Chez toi, touche l'armoire pour choisir comment tu t'habilles.", "chapeau", "maison"],

	"voir_musee": ["Rencontrer Quasar", "Le hérisson savant veut une chose de chaque sorte pour son musée.", "musee", "musee"],
	"filet": ["Fabriquer un filet à papillons", "À l'établi.", "filet", "etabli"],
	"insecte": ["Attraper un insecte", "Papillons sur les fleurs, scarabées sur les troncs : avance doucement, sinon ils s'envolent.", "insecte", ""],
	"pelle": ["Fabriquer une pelle", "À l'établi.", "pelle", "etabli"],
	"fouille": ["Creuser la terre grattée", "Par endroits, la terre est grattée autour d'un petit trou. Creuse là : un fossile, de l'argile ou une surprise.", "fossile", "fouille"],
	"don": ["Offrir cinq pièces au musée", "Au musée, choisis « Donner mes trouvailles » : poissons, insectes et fossiles.", "medaille", "musee"],

	"maison": ["Agrandir ta maison", "Va voir Aubin à la mairie, de 7 h à 22 h, et choisis « Je voudrais agrandir ma maison ».", "maison", "mairie"],
	"meubler": ["Poser trois meubles chez toi", "À l'intérieur, touche le bouton « Construire » et choisis dans ta réserve.", "lit", "maison"],

	"adopter": ["Adopter un compagnon", "Un chiot, un chaton et un lapin dorment dans le panier de Brume, à la jardinerie. Entre, choisis celui qui te plaît, puis son nom et ses couleurs.", "patte", "jardinerie"],
	"caliner": ["Câliner ton compagnon", "Arrête-toi près de lui : le bouton « Câliner » apparaît. Trois câlins comptent pour votre amitié, puis trois autres une demi-heure plus tard.", "coeur", ""],
	"balle": ["Jouer à la balle", "Dehors, à côté de lui, choisis « Lancer la balle ». Il court, il la rapporte, et il en redemande.", "balle", ""],
	"panier": ["Lui faire un lit", "Le panier de compagnon se fabrique à l'établi, et Brume en vend. Pose-le dans ton salon : ceux qui restent à la maison y dorment la nuit.", "panier_compagnon", ""],
	"flair": ["Suivre son flair", "En promenade, il s'arrête parfois devant un coin de terre et t'appelle. Rejoins-le vite : il a trouvé quelque chose.", "recherche", ""],
	"deux_coeurs": ["Gagner deux cœurs avec lui", "Câlins, balle et bons repas, encore et encore. Rien ne presse : il t'aime déjà, il apprend juste à le montrer.", "coeur", ""],

	"voisin": ["Inviter un villageois", "Chaque mercredi et chaque samedi, un nouveau visiteur arrive en bateau. Il loge à la cabane, au bord de l'eau, à l'est du ponton. Rends-lui service, puis propose-lui de rester.", "tente", "visiteur"],
	"maison_voisin": ["Bâtir sa maison", "Va à la mairie et choisis « Je voudrais bâtir une maison ». Aubin te laisse choisir l'endroit, puis les travaux commencent.", "maison", "mairie"],

	"voir_jardinerie": ["Rencontrer Brume", "La lapine timide tient la jardinerie, sous un chapeau de paille.", "fleur", "jardinerie"],
	"parcelle": ["Poser une parcelle de terre", "Une parcelle t'attend dans ta réserve. « Construire », puis « Décorer », onglet « Potager » : pose-la où tu veux.", "champ", ""],
	"graine": ["Acheter des graines", "À la jardinerie, onglet « Graines et plants ». Une petite étoile soleil montre celles qui aiment la saison.", "graine", "jardinerie"],
	"semer": ["Semer au potager", "Approche-toi de ta parcelle, touche la terre et choisis une graine. Tu peux remplir toute la parcelle d'un coup.", "graine", "potager"],
	"arroser": ["Arroser tes plants", "L'arrosoir se fabrique à l'établi. Un coup arrose toute la parcelle ; la terre devient sombre.", "arrosoir", "potager"],
	"recolter": ["Récolter un légume", "Les plants poussent en une heure ou deux, même quand tu ne joues pas, tant que la terre est humide. « Mon potager », dans le carnet, dit où ils en sont.", "panier", "potager"],

	"voir_atelier": ["Rencontrer Kaki", "La panda roux exploratrice vend des matériaux et des outils.", "marteau", "atelier"],
	"materiau": ["Acheter un matériau", "À l'atelier : bûches, cailloux, argile, fibres, minerai. Pratique quand il en manque un peu.", "minerai", "atelier"],
	"pont": ["Construire un pont", "« Construire », puis « Modeler l'île », onglet « Ponts ». Il enjambe la rivière où tu veux.", "pont", ""],

	"voir_cafe": ["Rencontrer Honoré", "L'ours gourmand cuisine toujours trop. Tant mieux.", "manger", "cafe"],
	"gouter": ["Acheter un plat", "Au Café, le menu change chaque jour. Un bon plat donne un petit coup de pouce.", "gateau", "cafe"],
	"cuisiner": ["Cuisiner un plat", "Il faut une cuisine : c'est le deuxième agrandissement de ta maison, à la mairie. Ensuite, touche les fourneaux.", "manger", "maison"],

	"poulailler": ["Poser un poulailler", "Brume vend un petit poulailler à la jardinerie, onglet « Animaux », et l'établi sait en fabriquer. Pose-le dehors, avec un peu d'herbe autour.", "poulailler", "jardinerie"],
	"premiere_poule": ["Accueillir une poule", "Touche ton poulailler, puis choisis sa robe et son nom. Brume l'amène en brouette.", "poule", "ferme:poule"],
	"nourrir": ["Nourrir tes poules", "Du blé, du maïs ou n'importe quelles graines. Une poule bien nourrie pond toutes les demi-heures ; sinon, elle picore de l'herbe et prend son temps.", "epi", "ferme:poule"],
	"cinq_oeufs": ["Ramasser cinq œufs", "Ils t'attendent au pied du poulailler, toutes les demi-heures. On en fait des omelettes, des flans et des madeleines.", "oeuf", "ferme:poule"],

	"dessiner": ["Peindre un dessin", "Ouvre le carnet à dessin : il est dans ton carnet, page « Mes dessins », et sur le chevalet de Boréal. Pars d'une toile vide ou d'un modèle, puis touche « Garder ».", "crayon", "couture"],
	"porter_dessin": ["Porter ton dessin", "Boréal a toujours un tee-shirt à dessin en vitrine. Achète-le, puis choisis « Porter » dans ton carnet à dessin.", "cintre", "couture"],
	"poser_dessin": ["Mettre un dessin sur un objet", "L'établi sait faire un tapis, un tableau et un drapeau à dessin. Pose-en un, touche-le, et choisis ce qu'il montre.", "tapis_motif", "etabli"],
	"mur_dessin": ["Peindre un mur", "Chez toi, touche « Construire », puis les papiers peints : la première carte met ton dessin sur tous les murs de la pièce.", "pinceau", "maison"],

	"bergerie": ["Poser une bergerie", "Brume en a le plan, et l'établi aussi. Il lui faut de la place : trois pas de large, sur un sol bien plat.", "bergerie", "jardinerie"],
	"premier_mouton": ["Accueillir un mouton", "Touche la bergerie, puis choisis sa laine et son nom.", "mouton", "ferme:mouton"],
	"tondre": ["Tondre un mouton", "Quand sa laine est bien ronde, le bouton « Tondre » apparaît. Elle repousse en une heure s'il mange bien.", "ciseaux", "ferme:mouton"],

	"ruche": ["Poser une ruche", "Brume vend une ruche de paille et une ruche à étages. Les abeilles arrivent toutes seules, dès qu'elle est posée.", "abeille", "jardinerie"],
	"fleurs_ruche": ["Fleurir autour de la ruche", "Dix fleurs à moins de sept mètres : les abeilles travaillent bien plus vite. Plante-les tout près, ou déplace la ruche vers un massif.", "fleur", "ferme:abeille"],
	"miel": ["Récolter un pot de miel", "Quand un pot est prêt, il apparaît au pied de la ruche. Pain d'épices, tisane, bougies : le miel sert à tout.", "miel", "ferme:abeille"],

	"entrer_grotte": ["Entrer dans la grotte", "Au pied de la falaise, au nord du village, un gros rocher porte un casque de mineur. Les pierres qui bouchaient l'entrée ont bougé.", "grotte", "grotte"],
	"lampe": ["Fabriquer une lampe", "Au-delà du vestibule, on n'y voit rien. Détache du quartz à la pioche, dans l'entrée, puis fabrique la lampe d'explorateur à l'établi.", "lampe", "etabli"],
	"eboulis": ["Dégager l'éboulis", "Des pierres bouchent un passage, dans le vestibule. Trois bons coups de pioche, et la voie est libre.", "pioche", "grotte"],
	"melodie": ["Chanter avec l'écho", "Dans la galerie des champignons, écoute la grande conque. Puis fais tinter les cinq cloches dans le même ordre.", "note", "grotte"],
	"miroirs": ["Ouvrir la porte de lune", "Dans la salle des cristaux, tourne les trois prismes : la lumière doit sauter de l'un à l'autre, jusqu'à la lentille.", "cristal", "grotte"],
	"chaleur": ["Réchauffer l'œuf", "Derrière la porte de lune, un œuf attend un peu de chaleur. Il aime le quartz, les champilunes, et les larmes de lune de l'îlot du lac.", "oeuf", "grotte"],
	"eclore": ["Voir éclore l'œuf", "Quand il a tout ce qu'il lui faut, pose la main dessus. Et prépare un joli nom.", "coeur", "grotte"],

	"deux_parcelles": ["Agrandir ton potager", "Brume vend d'autres parcelles : longues, grandes, surélevées, et plus tard la serre. Pose-en une deuxième.", "champ", "jardinerie"],
	"cinq_cultures": ["Récolter cinq légumes différents", "De nouvelles graines arrivent avec les niveaux. Les buissons en cachent aussi.", "panier", "potager"],
	"table_jardin": ["Poser une table du jardinier", "Brume en vend une, et l'établi sait la fabriquer. Elle se pose dehors ou chez toi.", "table_jardinier", "jardinerie"],
	"transformer": ["Transformer une récolte", "Touche la table du jardinier : le blé devient farine, les tomates du coulis. Ça se vend mieux, et ça se cuisine.", "farine", ""],

	"combinaison": ["Acheter une combinaison", "Boréal en a toujours une en vitrine, à la maison de couture. Avec elle, l'eau n'arrête plus personne.", "cintre", "couture"],
	"nager": ["Nager 60 mètres", "Avance simplement dans l'eau : la combinaison s'enfile toute seule. On peut traverser la rivière sans pont.", "nager", ""],
	"plonger": ["Plonger trois fois", "Des bulles à la surface ? Nage jusque-là et choisis « Plonger ». Il y a des trésors au fond, en mer comme en rivière.", "goutte", ""],

	"voir_salle": ["Rencontrer Clapotine", "La grenouille artiste répète à la salle des fêtes.", "joie", "salle_fetes"],
	"danser": ["Danser", "Touche le bouton des gestes, puis la danse. Les habitants tout proches te suivent.", "danse", ""],
	"voir_loisirs": ["Rencontrer Samare", "L'écureuil sportive tient le centre de jeux.", "jeu", "loisirs"],
	"jouer": ["Jouer une partie", "Au centre de jeux : rythme, mémoire ou pluie d'étoiles.", "chrono", "loisirs"],
	"lire": ["Lire un livre", "La bibliothèque est ouverte à tous. Touche une étagère.", "livre", "bibliotheque"],

	"modeler": ["Modeler l'île", "« Construire », puis « Modeler l'île ». Choisis une forme toute prête et glisse-la où tu veux, ou dessine avec le doigt.", "relief", ""],
	"trois_voisins": ["Accueillir trois villageois", "Un nouveau visiteur arrive chaque mercredi et chaque samedi. Chacun a besoin de sa maison. Ceux de Belle-Étoile peuvent venir aussi, si tu les invites.", "tete", "visiteur"],
	"voyage": ["Partir en voyage", "À partir du niveau 10, la barque du port t'emmène sur trois îles pleines de ressources. Un aller-retour est offert toutes les demi-heures. Entre deux, c'est une perle de rêve, et le port en vend.", "gare", "port"],

	"pepite": ["Trouver une pépite d'or", "Les rochers en cachent, mais c'est rare. Frappe-les tous : ils se regarnissent toutes les demi-heures.", "or", ""],
	"outil_or": ["Fabriquer un outil doré", "À l'établi, avec des pépites. Un outil ordinaire finit par casser. Un outil doré, jamais.", "hache_or", "etabli"],

	"bateau": ["Avoir ton propre bateau", "Au bout du ponton, un petit bateau attend un vrai marin. Touche-le, ou demande « Le petit bateau » à Nérée. Il faut du bois, de la fibre, du minerai et des piécettes.", "ancre", "ponton"],
	"en_mer": ["Naviguer 200 mètres", "Au bout du ponton, touche ton bateau, puis « Prendre la mer ». Il se dirige comme quand tu marches. Pour descendre, approche-toi d'un rivage et touche « Débarquer ».", "vent", "ponton"],
	"deux_ilots": ["Découvrir deux îlots", "Six îlots se cachent autour de l'île. Sur la carte, une loupe montre chacun d'eux. Va jusque-là en bateau, et débarque.", "ile", "ilot"],
	"peche_large": ["Pêcher un poisson du large", "Loin du bord, arrête ton bateau et touche « Pêcher ». D'autres poissons vivent là-bas, qui ne viennent jamais près de la plage.", "canne", "ponton"],
	"tour_ile": ["Faire le tour de l'île", "Huit bouées à cloche flottent autour de l'île. Passe tout près de chacune, dans l'ordre que tu veux : elles jouent une petite gamme.", "chrono", "ponton"],
	"vieux_phare": ["Rallumer le vieux phare", "Il est sur un îlot, au sud-est. Pour refaire sa lampe, il faut six verres polis : la mer en laisse sur sa grève, et dans les bouteilles qui flottent.", "ampoule", "phare"],

	"sauter_bateau": ["Sauter de ton bateau", "Au large, touche le bouton de saut : ton bateau t'attend, et tu nages tout autour. Il te faut la combinaison de Boréal.", "saut", "ponton"],
	"plonger_abysses": ["Plonger dans les abysses", "Une fois dans l'eau, à côté de ton bateau, touche « Plonger ». La barre bleue dit combien d'air il te reste. Vide, elle te fait remonter tout seul : tu ne perds rien.", "descendre", "ponton"],
	"prises_abysses": ["Rapporter dix trouvailles du fond", "Corail lumineux, éponges, grandes écailles, cristaux marins, encre étoilée : cela ne pousse que là. Les bulles des cheminées redonnent de l'air.", "cristal", "ponton"],
	"equipement": ["T'équiper pour plonger", "Boréal vend un casque et trois bouteilles d'air. Ils s'ajoutent, et se mettent tout seuls quand tu plonges.", "bulles", "couture"],
	"temple_englouti": ["Trouver le temple englouti", "Tout au fond, derrière la plaine des lanternes, deux gardiens de pierre attendent devant une grande porte ronde.", "recherche", "ponton"],
	"roi_bernard": ["Vaincre le Roi Bernard", "Dans le temple, on respire. Vide les cinq salles, réveille le Roi Bernard, puis va ouvrir son coffre. Quelqu'un dort dedans.", "coffre", "ponton"],

	"ilot_enigmes": ["Trouver l'Îlot aux Énigmes", "Au sud de l'île, une fumée monte en forme de point d'interrogation. Vas-y en bateau, et entre dans la petite maison.", "ile", "enigmes"],
	"premiere_lampe": ["Réussir une épreuve", "Maître Rébus en a trois : une régate, une question, et un symbole caché dans une image. Chaque réussite allume une lampe sur son coffre.", "ampoule", "enigmes"],
	"coffre_rebus": ["Ouvrir le grand coffre", "Quand les trois lampes brillent, touche le coffre. Le premier trésor est énorme. Ensuite, trois nouvelles épreuves arrivent chaque lundi.", "coffre", "enigmes"],

	"paquebot": ["Prendre le paquebot", "Il est amarré au Grand Port, au bout de la plage, à l'ouest. À partir du niveau 15, il t'emmène à Belle-Étoile, la grande ville, autant de fois que tu veux.", "paquebot", "grand_port"],
	"citadins": ["Faire connaissance avec trois citadins", "À Belle-Étoile, tout le monde a quelque chose à raconter. Approche-toi et parle-leur.", "parler", "grand_port"],
	"achat_ville": ["Faire les boutiques en ville", "Meubles de tous les styles, haute couture, fleurs rares, instruments : achète quelque chose dans une boutique de Belle-Étoile.", "boutique", "grand_port"],
	"roue": ["Monter dans la Grande Roue", "Au nord-est de la ville. On s'assoit, et l'on regarde.", "etoile", "grand_port"],
	"fete_ville": ["Danser à la fête", "Chaque soir de 20 h à 1 h, devant la grande tour. Personne ne juge.", "danse", "grand_port"],
	"jeu_cherche": ["Trouver tout le monde", "À Belle-Étoile, au bord de la place, un kiosque porte l'enseigne « Cache-cache et jeux ». Choisis « Je cherche », puis regarde dans les buissons, les tonneaux et les cartons du parc.", "oeil", "grand_port"],
	"jeu_cache": ["Rester introuvable", "Au kiosque de la récré, choisis « Je me cache ». La lumière au sol montre ce que le chercheur regarde : tiens jusqu'au bout.", "tente", "grand_port"],
	"jeu_couleurs": ["Gagner la bataille des couleurs", "Au kiosque de la récré. La place se peint sous tes pieds : cours, saute, renverse le seau. L'équipe qui couvre le plus gagne.", "pinceau", "grand_port"],
	"jeu_fanions": ["Gagner aux fanions", "Au kiosque de la récré. Prends le fanion d'en face et rapporte-le dans ton camp, sans te faire toucher.", "drapeau", "grand_port"],
	"jeu_soleil": ["Arriver au soleil", "Au kiosque de la récré, choisis « 1, 2, 3, soleil ». Avance quand il dort. Quand il ouvre les yeux, ne bouge plus.", "soleil", "grand_port"],
	"jeu_quiz": ["Jouer au grand quiz", "Au kiosque de la récré. Une question, quatre dalles : cours sur la bonne réponse avant la fin du temps.", "question", "grand_port"],
	"jeu_peche": ["Participer au concours de pêche", "Au kiosque de la récré. Cinq minutes au bout du quai, avec une canne prêtée. La balance ne garde que ta plus grosse prise.", "poisson", "grand_port"],
	"jeu_parade": ["Défiler dans la parade", "Au kiosque de la récré. Décore ton char, puis donne au public ce qu'il demande : klaxon, confettis ou grand salut.", "parade", "grand_port"],
	"labyrinthe": ["Sonner la cloche du labyrinthe", "Au nord de Belle-Étoile, derrière une arche de verdure. Il change chaque matin. La cloche est au milieu.", "labyrinthe", "grand_port"],
	"labyrinthe_grand": ["Aller plus loin dans les haies", "Finis un labyrinthe normal ou difficile : une clé à trouver, et des portes à ouvrir à deux. Si tu es seul, un habitant t'accompagne.", "cle", "grand_port"],
	"etal_ville": ["Poser un lot sur ton étal", "À Belle-Étoile, dans la rue de l'ouest, c'est le marché des joueurs. Ton étal est le premier. Poses-y ce que tu as récolté, et choisis le prix.", "etal", "grand_port"],
	"achat_etal": ["Acheter à un autre étal", "Au même endroit, les autres joueurs et les habitants vendent leurs récoltes et leurs plats.", "panier", "grand_port"],
	"parcours": ["Finir le Grand Parcours", "À Belle-Étoile, une maison entière est devenue une course d'obstacles. Saute, glisse, tiens l'équilibre : à l'arrivée, des piécettes.", "sauter", "grand_port"],
	"arene": ["Gagner un combat à l'arène", "À Belle-Étoile, on se bat avec des gants en mousse, à un contre un ou à deux contre deux. Les points s'échangent sur place.", "gant", "grand_port"],
	"manoir": ["Battre le baron du manoir", "Le Manoir des Ombres est à Belle-Étoile. Suis le couloir, fais éclater les ombres, et tout au bout, le baron t'attend. Seul, ou à deux ou trois.", "fantome", "grand_port"],
	"concert": ["Jouer un morceau en entier", "La Scène des Étoiles est devant la grande tour. Monte dessus, choisis un morceau et un instrument, puis frappe les grosses touches quand les notes arrivent dessus.", "note", "grand_port"],
	"deux_etoiles": ["Gagner deux étoiles", "Deux étoiles sur un même morceau. Commence par « Facile » : plus tu frappes au bon moment, plus les étoiles se remplissent.", "etoile", "grand_port"],
	"trois_instruments": ["Essayer trois instruments", "Batterie, basse, guitare, clavier ou flûte : chacun joue ses notes à lui. Avec des amis, chacun prend le sien.", "guitare", "grand_port"],
	"service": ["Servir au restaurant", "À Belle-Étoile, entre à La Casserole d'Étoiles et mets le tablier, près du bar. Passe devant le bar pour prendre les plats, puis approche-toi de celui qui les a commandés.", "manger", "grand_port"],
	"bouquets": ["Composer des bouquets", "À La Verrière, Églantine a trop de commandes. Regarde le bouquet demandé, et fais le même, fleur par fleur.", "fleur", "grand_port"],
	"tournee": ["Faire la tournée du courrier", "Un chariot plein de colis attend près du quai, à côté de la Maison des Voisins. On te prête un vélo : suis la flèche, passe sur chaque étoile.", "lettre", "grand_port"],
	"rang_confirme": ["Passer au rang suivant", "Deux étoiles dans un métier, et le rang « Confirmé » s'ouvre : plus de monde, et une meilleure paie.", "medaille", "grand_port"],
	"invite_ville": ["Inviter un citadin sur ton île", "Six habitants de Belle-Étoile rêvent d'une île. Deviens leur ami, puis choisis « Viens habiter sur mon île ».", "tente", "grand_port"],

	"voyage_volcan": ["Aller sur l'île du Volcan", "Au port, demande à Nérée de partir en voyage : une quatrième île est sortie de la brume. Un aller-retour est offert toutes les demi-heures.", "braise", "cime:port"],
	"trois_braseros": ["Rallumer les trois braseros", "Il faut une pierre de feu pour chacun : de petits cailloux sombres qui luisent, partout sur l'île du Volcan. La carte montre les braseros.", "pierre_feu", "cime:cles"],
	"sire_fournaise": ["Vaincre Sire Fournaise", "Passe la grande porte du volcan. Vide les cinq salles de la Forge, bats Sire Fournaise, puis va ouvrir son coffre. Quelqu'un dort dedans.", "coffre", "cime:porte"],
	"quiz_escarbille": ["Convaincre Escarbille", "Dis-lui « Viens habiter sur mon île ! ». Elle pose trois séries de cinq questions. La dernière est sur elle : bavarde un peu avant, elle raconte tout.", "escarbille", "cime:ermite"],

	"voyage_froid": ["Aller sur l'île du Grand Froid", "Au port, demande à Nérée de partir en voyage. C'est la cinquième île, avec l'énorme montagne.", "neige", "cime:port"],
	"trois_cloches": ["Libérer les trois cloches", "Elles sont prises dans de gros blocs de glace. Une pierre de feu pour chacune, et la glace fond. Huit bûches marchent aussi. La carte montre les blocs.", "cloche", "cime:cles"],
	"roi_glaglagla": ["Vaincre le Roi Glaglagla", "Passe la grande porte de la montagne. Vide les cinq salles du Palais de glace, bats le Roi Glaglagla, puis va ouvrir son coffre. Quelqu'un dort dedans.", "coffre", "cime:porte"],
	"quiz_gresil": ["Convaincre Grésil", "Dis-lui « Viens habiter sur mon île ! ». Il pose trois séries de cinq questions. La dernière est sur lui : il grogne, mais il raconte tout.", "gresil", "cime:ermite"],

	"aeroport": ["Construire l'aéroport", "À la mairie, choisis « Je voudrais bâtir… », puis l'aéroport. Il se pose sur l'eau, contre le rivage.", "avion", "aeroport"],
	"jeu_vol": ["Jouer dans les airs", "Dans le hall de l'aéroport, le Commandant Altaïr propose trois jeux : les anneaux, les colis et les ballons. L'avion est prêté.", "avion", "aeroport"],
	"etoiles_vol": ["Gagner cinq étoiles de vol", "Chaque jeu en donne jusqu'à trois, dans chaque difficulté. Boulonne et Nuagine ont de bons conseils.", "etoile", "aeroport"],

	"quai_cargo": ["Construire le quai des marchandises", "À la mairie, choisis « Je voudrais bâtir… », puis le quai. Il se pose sur l'eau, contre le rivage.", "cargo", "quai_cargo"],
	"achat_cargo": ["Acheter au gros bateau", "Chaque matin de 8 h à 10 h, le Capitaine Bourlingue vend sa cargaison à moitié prix. À 10 h pile, il repart.", "songe", "quai_cargo"],

	"telephone": ["Ouvrir ton téléphone", "Le petit téléphone, à droite de l'écran. Tes messages, tes amis, tes photos, les nouveautés et les événements sont dedans.", "telephone", ""],
	"appel": ["Appeler un habitant", "Dans le téléphone, touche « Appels », puis choisis quelqu'un. Il décroche, et il peut même venir te voir.", "parler", ""],
	"photo": ["Prendre une photo", "Dans le téléphone, touche « Photo ». Cadre, puis appuie. Tes photos restent dans l'album.", "camera", ""],

	"cabane": ["Construire ta cabane", "À la mairie, choisis « Je voudrais bâtir… », puis la cabane. Tu la poses où tu veux, dans l'herbe.", "cabane", "cabane"],
	"balancoire": ["Faire de la balançoire", "Elle pend sous ta cabane. Touche-la, et laisse-toi aller.", "joie", "cabane"],

	"skatepark": ["Construire le skatepark", "À la mairie, choisis « Je voudrais bâtir… », puis le skatepark. Deux grandes rampes, une bosse, une barre : tu choisis où.", "skateboard", "skatepark"],
	"figures_skate": ["Réussir dix figures", "Entre au skatepark sur ta planche ou tes rollers, ou prends une planche à l'entrée. Élance-toi sur une rampe, et touche « Figure » en l'air.", "etoile", "skatepark"],

	"piscine": ["Construire la piscine", "À la mairie, choisis « Je voudrais bâtir… », puis la piscine. Un bassin, un plongeoir, et un très grand toboggan.", "piscine", "piscine"],
	"glissade": ["Descendre le grand toboggan", "Approche-toi de son échelle, monte, et laisse-toi glisser.", "nager", "piscine"],

	"salle_jeux": ["Ajouter la salle de jeux", "C'est une pièce de plus chez toi, avec trois bornes d'arcade. À la mairie, choisis « Je voudrais agrandir ma maison ».", "borne", "mairie"],
	"borne": ["Jouer sur une borne", "Chez toi, dans la salle de jeux, touche une borne d'arcade. Chacune a son jeu et son record.", "borne", "maison"],

	"habiller": ["Habiller ton compagnon", "Brume a cousu des chapeaux et des capes, à la jardinerie. Achète ce qui lui va, puis mets-le-lui.", "chapeau", "jardinerie"],
	"concours_betes": ["Inscrire ton compagnon au concours", "Brume l'organise à la jardinerie : la course, les sauts et la grâce. Demande-lui « Le concours des compagnons ».", "coupe", "jardinerie"],

	"montgolfiere": ["Construire la montgolfière", "À la mairie, choisis « Je voudrais bâtir… », puis la montgolfière. Il lui faut un coin bien dégagé.", "ballon", "montgolfiere"],
	"balade_ballon": ["Monter au-dessus de l'île", "Touche la nacelle, et laisse-toi porter. Tout en haut, on voit la mer des quatre côtés.", "ballon", "montgolfiere"],
	"parachute": ["Sauter en parachute", "De là-haut, saute. Dirige-toi vers la cible : plus on se pose près du milieu, plus on gagne.", "parachute", "montgolfiere"],

	"ecurie": ["Construire l'écurie", "À la mairie, choisis « Je voudrais bâtir… », puis l'écurie. Trois places pour des poneys, et un coin bien chaud pour les petits.", "fer", "ecurie"],
	"poney": ["Accueillir un poney", "Touche l'écurie, choisis sa robe et son nom. Brosse-le, donne-lui à manger : quand il te fait confiance, il te porte partout.", "poney", "ecurie"],
	"petit": ["Accueillir un bébé animal", "Un poulain, un agneau, un poussin : choisis-le à l'écurie, et donne-lui ses biberons. Il grandira.", "biberon", "ecurie"],

	"sous_marin": ["Visiter les abysses en sous-marin", "Au port, demande à Nérée « Visiter les abysses en sous-marin ». La première visite est offerte, et il y a deux places.", "sousmarin", "port"],
	"fosse_entiere": ["Photographier toute une fosse", "Chaque profondeur a ses animaux. Quand tu les as tous en photo, Nérée t'offre un souvenir.", "camera", "port"],

	"foot": ["Jouer au foot géant", "Au stade de Belle-Étoile, à trois contre trois. Cours dans le ballon, il roule devant toi. « Tirer » l'envoie fort.", "foot", "grand_port"],
	"colosse": ["Affronter le Colosse", "Il ne vient que le dimanche, au stade de Belle-Étoile. À cinq, on lui tire des ballons géants dessus.", "couronne", "grand_port"],

	"restaurant": ["Construire ton restaurant", "À la mairie, choisis « Je voudrais bâtir… », puis ton restaurant. Six tables, une cuisine, et ta carte à toi.", "restaurant", "restaurant"],
	"service_maison": ["Faire ton premier service", "Entre dans ton restaurant et touche la caisse. Écris ta carte avec les plats que tu sais cuisiner, puis lance un petit service : tu coupes, tu mélanges, tu fais cuire, et tu sers en t'approchant.", "manger", "restaurant"],
	"vingt_clients": ["Servir vingt clients", "Un service après l'autre. Chaque client content parle de toi aux autres.", "medaille", "restaurant"],

	"reserve": ["Construire la réserve", "À la mairie, choisis « Je voudrais bâtir… », puis la réserve. Un grand enclos, une mare, un abri, et beaucoup de calme.", "patte", "reserve"],
	"mangeoire": ["Remplir la mangeoire", "Dans la réserve, touche la mangeoire et partage ce que tu as récolté. Les animaux sauvages le sentent de loin.", "pomme", "reserve"],
	"trois_sauvages": ["Voir arriver trois animaux sauvages", "Ils s'installent tout seuls, l'un après l'autre, tant que la mangeoire est pleine. Approche-toi doucement.", "oeil", "reserve"],

	"train_ciel": ["Monter au Monde des Nuages", "Entre dans la gare des nuages, en haut de la falaise, et passe le grand portail au fond. Sur le quai, monte dans le train : à partir du niveau 18, il t'emmène au Monde des Nuages, autant de fois que tu veux.", "gare", "gare"],
	"voir_celestine": ["Rencontrer Célestine", "Elle coud des habits en nuage aux Étoffes du Ciel, la boutique à l'ouest de la grande place. Suis le pont depuis le quai du train.", "cintre", "ciel:celestine"],
	"rencontre_rares": ["Rencontrer les quatre êtres rares", "Aurore, Lyra, Cendre et Azur ont chacun leur îlot. Ils y sont toujours, de jour comme de nuit. La carte montre où.", "tete", "ciel:rares"],

	"soleil_1": ["Réveiller Grasse Matinée", "Ce petit soleil dort dans le Bois de Coton, à l'ouest, sur un oreiller tout plat. Secoue les cotonniers, les arbres roses, et rapporte-lui six cotons.", "coton_nuage", "ciel:soleil_1"],
	"soleil_2": ["Réveiller Petit Goûter", "Il dort sur le Lac de Lumière, à l'est, et il a perdu ses couleurs. Recueille trois gouttes au pied de l'arc-en-ciel, au nord-est, puis donne-les-lui.", "goutte_arc", "ciel:soleil_2"],
	"soleil_3": ["Réveiller Veilleuse", "Il est tout en haut de la Colline aux Étoiles, au nord, et il fait semblant de dormir. Touche le bouton du sourire et fais trois gestes différents devant lui.", "joie", "ciel:soleil_3"],

	"coton_ciel": ["Récolter vingt cotons de nuage", "Secoue les cotonniers du bois, à l'ouest. Chacun donne un ou deux cotons, puis en refait d'autres en une demi-heure.", "coton_nuage", "ciel:cotonniers"],
	"eclat_ciel": ["Casser les cristaux dorés", "Il faut douze éclats de soleil. Les cristaux poussent sur tous les îlots : trois coups de pioche, et ils repoussent en une demi-heure.", "eclat_soleil", "ciel:cristaux"],
	"plume_ciel": ["Ramasser huit plumes d'aurore", "Elles tombent un peu partout sur les îlots, comme les coquillages sur ta plage.", "plume_aurore", ""],
	"goutte_ciel": ["Recueillir huit gouttes d'arc-en-ciel", "L'arc-en-ciel touche terre sur l'îlot du nord-est, et y laisse quatre gouttes à chaque demi-heure.", "goutte_arc", "ciel:gouttes"],
	"fil_ciel": ["Attraper six fils de lumière", "La nuit, de 20 h à 6 h, des fils brillants descendent du ciel sur tous les îlots. Il y en a sept à la fois.", "fil_lumiere", "ciel:fils"],
	"atelier_ciel": ["Fabriquer un objet des nuages", "À l'établi de ton île : lanterne, pouf, lampe, canapé… Tout se fait avec ce que tu rapportes de là-haut.", "lanterne_nuage", "etabli"],

	"coeurs_ciel": ["Gagner deux cœurs là-haut", "Choisis Aurore, Lyra, Cendre ou Azur. Bavarde avec lui chaque jour, et offre-lui ce qu'il aime.", "coeur", "ciel:rares"],
	"histoire_ciel": ["Vivre une de leurs histoires", "Quand tu parles à l'un d'eux, choisis « Je peux aider ? ». Il te raconte, et te demande un service.", "quete", "ciel:rares"],
	"confiance_ciel": ["Gagner leur confiance", "Choisis « Viens habiter sur mon île ! » auprès de l'un d'eux : ses cinq conditions s'affichent. Remplis-en deux. Avec les cinq, il viendra vivre chez toi.", "etoile", "ciel:rares"],

	"pierre_ciel": ["Lire la pierre du ciel", "Une pierre qui brille, sur la grande place. Elle raconte ce que faisait le Grand Soleil, avant de s'endormir.", "livre", "ciel:stele"],
	"offrande": ["Commencer l'offrande", "Touche le Grand Soleil, au milieu de la place : il te montre les cinq choses qu'il lui faut. Donne-lui en entier l'une des cinq.", "main", "ciel:coeur"],
	"grand_soleil": ["Rallumer le Grand Soleil", "Il lui faut les cinq offrandes au complet. Ce que tu donnes reste donné : reviens autant de fois que tu veux.", "soleil", "ciel:coeur"],

	"planter_lumiere": ["Planter la graine de lumière", "De retour sur ton île, elle a germé dans ta poche. Touche « Construire », puis « Décorer », et pose la pousse dehors, où tu veux.", "pousse_lumiere", ""],
	"jeune_lumiere": ["La regarder grandir", "Une petite demi-heure, et la pousse devient un jeune arbre. Pour aller plus vite, dors dans ton lit.", "jeune_lumiere", "arbre_lumiere"],
	"arbre_lumiere": ["Voir le grand arbre de lumière", "Encore une demi-heure, ou une bonne sieste. Le soir, on l'aperçoit de toute l'île.", "arbre_lumiere", "arbre_lumiere"],

	"inviter_tous": ["Inviter tout le monde", "Touche l'arbre de lumière, puis « Envoyer les invitations ». Une lettre part pour chacun, même pour ceux d'en haut.", "lettre", "arbre_lumiere"],
	"buffet": ["Dresser le buffet", "Cinq plats différents, à poser sous l'arbre de lumière. Ta cuisine en fait, et le Café d'Honoré en vend.", "gateau", "arbre_lumiere"],
	"grande_nuit": ["Vivre la plus belle nuit", "Tout est prêt. À partir de 20 h, touche l'arbre de lumière et choisis « Que la fête commence ! ».", "etoile", "arbre_lumiere"],
}
## ce que l'on bâtit soi-même : Aubin en a les plans, à la mairie
const PROJETS := ["remise", "cabane", "skatepark", "piscine", "montgolfiere", "ecurie", "restaurant", "aeroport", "reserve", "quai_cargo"]
const EN_VILLE := ["mille_tiroirs", "paillette", "casserole", "octave", "verriere"]      ## là où l'on achète, en ville
## [identifiant, nom, icône, cadeau de fin, étapes]
const CHAPITRES := [
	["outils", "Premiers outils", "marteau", ["lampadaire", 2], ["hache", "bois", "pioche", "roche"]],
	["boutique", "La Boutique de Grisou", "boutique", ["banc", 2], ["voir_boutique", "vendre", "meuble", "poser"]],
	["creux", "Un petit creux", "manger", ["nappe", 1], ["manger", "boire"]],
	["telephone", "Allô, l'île ?", "telephone", ["cabine_telephone", 1], ["telephone", "appel", "photo"]],
	["port", "L'appel de la mer", "ancre", ["telescope", 1], ["voir_port", "canne", "poisson", "achat_port"]],
	["couture", "Du fil et des boutons", "cintre", ["miroir_pied", 1], ["voir_couture", "vetement", "tenue"]],
	["musee", "Les trésors de Quasar", "musee", ["globe", 1], ["voir_musee", "filet", "insecte", "pelle", "fouille", "don"]],
	["maison", "Une maison à toi", "maison", ["horloge_pied", 1], ["maison", "meubler"]],
	["minuit", "La lumière de minuit", "eclat", ["lampe_lune", 1], ["panneau", "lumiere", "ombres", "echange"]],
	["compagnon", "Un ami à quatre pattes", "patte", ["niche", 1], ["adopter", "caliner", "balle", "panier", "flair", "deux_coeurs"]],
	["voisin", "Un voisin de plus", "tete", ["table_pique_nique", 1], ["voisin", "maison_voisin"]],
	["garage", "Tout ce qui roule", "velo", ["borne_etoile", 2], ["voir_garage", "vehicule", "rouler"]],
	["piste", "Le Circuit Étincelle", "circuit", ["cerf_volant", 1], ["voir_piste", "course_rollers", "elan", "tenue_piste"]],
	["jardin", "Le jardin de Brume", "fleur", ["arche_fleurie", 1], ["voir_jardinerie", "parcelle", "graine", "semer", "arroser", "recolter"]],
	["atelier", "Du solide", "marteau", ["totem", 1], ["voir_atelier", "materiau", "pont"]],
	["cafe", "À table !", "manger", ["corbeille_fruits", 1], ["voir_cafe", "gouter", "cuisiner"]],
	["marche", "Jour de marché", "etal", ["panier_moisson", 1], ["etal", "achat_marche"]],
	["remise", "Un toit pour tes roues", "voiture", ["borne_essence", 1], ["remise", "sortie_garage"]],
	["poules", "Cot cot !", "poule", ["abreuvoir", 1], ["poulailler", "premiere_poule", "nourrir", "cinq_oeufs"]],
	["dessin", "Un coup de pinceau", "palette", ["chevalet", 1], ["dessiner", "porter_dessin", "poser_dessin", "mur_dessin"]],
	["cabane", "Là-haut, dans les branches", "cabane", ["nichoir", 2], ["cabane", "balancoire"]],
	["potager", "Un vrai potager", "champ", ["epouvantail", 1], ["deux_parcelles", "cinq_cultures", "table_jardin", "transformer"]],
	["plongee", "Sous la surface", "nager", ["planche_surf", 1], ["combinaison", "nager", "plonger"]],
	["or", "La ruée vers l'or", "pioche", ["coffre_tresor", 1], ["pepite", "outil_or"]],
	["moutons", "Compter les moutons", "mouton", ["pouf_mouton", 1], ["bergerie", "premier_mouton", "tondre"]],
	["skatepark", "Ça glisse !", "skateboard", ["panier_basket", 1], ["skatepark", "figures_skate"]],
	["bolides", "Pied au plancher", "voiture", ["pile_pneus", 1], ["course_voiture", "derapage", "course_moto", "figure"]],
	["piscine", "Tout le monde à l'eau !", "piscine", ["ballon_plage", 1], ["piscine", "glissade"]],
	["fete", "Rire et danser", "joie", ["gramophone", 1], ["voir_salle", "danser", "voir_loisirs", "jouer", "lire"]],
	["reve", "Une île à ton idée", "ile", ["statue_etoile", 1], ["modeler", "trois_voisins", "voyage"]],
	["arcade", "Encore une petite partie", "borne", ["flipper", 1], ["salle_jeux", "borne"]],
	["abeilles", "Le secret du miel", "abeille", ["bougies_miel", 2], ["ruche", "fleurs_ruche", "miel"]],
	["a_deux", "En route, à deux !", "tandem", ["tabouret_piston", 2], ["engin_deux", "balade"]],
	["concours_betes", "Le plus beau, c'est le tien", "coupe", ["arbre_chat", 1], ["habiller", "concours_betes"]],
	["grotte", "Sous l'île, le rêve continue", "grotte", ["lanterne_cristal", 2], ["entrer_grotte", "lampe", "eboulis", "melodie", "miroirs", "chaleur", "eclore"]],
	["montgolfiere", "Plus haut que les arbres", "ballon", ["girouette_macareux", 1], ["montgolfiere", "balade_ballon", "parachute"]],
	["ecurie", "Au petit trot", "poney", ["cheval_bascule", 1], ["ecurie", "poney", "petit"]],
	["sous_marin", "Un sous-marin tout jaune", "sousmarin", ["bocal_poisson", 1], ["sous_marin", "fosse_entiere"]],
	["large", "Prendre le large", "ancre", ["cloche_bord", 1], ["bateau", "en_mer", "deux_ilots", "peche_large", "tour_ile", "vieux_phare"]],
	["enigmes", "Les énigmes de Maître Rébus", "recherche", ["echiquier", 1], ["ilot_enigmes", "premiere_lampe", "coffre_rebus"]],
	["abysses", "Trente mètres sous le bateau", "bulles", ["lanterne_abysse", 2], ["sauter_bateau", "plonger_abysses", "prises_abysses", "equipement", "temple_englouti", "roi_bernard"]],
	["ville", "Belle-Étoile", "paquebot", ["mini_tour", 1], ["paquebot", "citadins", "achat_ville", "roue", "fete_ville", "invite_ville"]],
	["recre", "À la récré", "jeu", ["tapis_couleurs", 1], ["jeu_cherche", "jeu_cache", "jeu_couleurs", "jeu_fanions"]],
	["bazar", "Ton étal en ville", "etal", ["charrette", 1], ["etal_ville", "achat_etal"]],
	["grands_jeux", "Toute la ville joue", "soleil", ["tourniquet", 1], ["jeu_soleil", "jeu_quiz", "jeu_peche", "jeu_parade"]],
	["labyrinthe", "Perdu, retrouvé", "labyrinthe", ["buis_lapin", 1], ["labyrinthe", "labyrinthe_grand"]],
	["defis", "Les trois maisons de défis", "gant", ["borne_arcade", 1], ["parcours", "arene", "manoir"]],
	["stade", "Un ballon plus grand que toi", "foot", ["but_foot", 2], ["foot", "colosse"]],
	["volcan", "Au pays des braises", "braise", ["torche_volcan", 2], ["voyage_volcan", "trois_braseros", "sire_fournaise", "quiz_escarbille"]],
	["scene", "La Scène des Étoiles", "note", ["micro_scene", 1], ["concert", "deux_etoiles", "trois_instruments"]],
	["metiers", "Un métier pour de vrai", "sac_dos", ["cloche_service", 1], ["service", "bouquets", "tournee", "rang_confirme"]],
	["restaurant", "Chez toi, on mange bien", "restaurant", ["service_the", 1], ["restaurant", "service_maison", "vingt_clients"]],
	["train", "Le train des nuages", "nuage", ["lanterne_nuage", 2], ["train_ciel", "voir_celestine", "rencontre_rares"]],
	["soleils", "Trois soleils endormis", "soleil", ["lampe_soleil", 1], ["soleil_1", "soleil_2", "soleil_3"]],
	["moisson", "La moisson d'en haut", "panier", ["pouf_nuage", 2], ["coton_ciel", "eclat_ciel", "plume_ciel", "goutte_ciel", "fil_ciel", "atelier_ciel"]],
	["ciel_amis", "Ceux d'en haut", "coeur", ["balancelle_nuage", 1], ["coeurs_ciel", "histoire_ciel", "confiance_ciel"]],
	["ciel_coeur", "Le Grand Soleil", "etoile", ["fontaine_lumiere", 1], ["pierre_ciel", "offrande", "grand_soleil"]],
	["graine", "Une graine de lumière", "graine", ["arche_arc", 1], ["planter_lumiere", "jeune_lumiere", "arbre_lumiere"]],
	["froid", "Le grand silence blanc", "neige", ["bonhomme_eternel", 1], ["voyage_froid", "trois_cloches", "roi_glaglagla", "quiz_gresil"]],
	["airs", "Par-dessus la mer", "avion", ["malle_voyage", 1], ["aeroport", "jeu_vol", "etoiles_vol"]],
	["reserve", "Les timides de la réserve", "patte", ["bain_oiseaux", 1], ["reserve", "mangeoire", "trois_sauvages"]],
	["marchandises", "Moitié prix, avant dix heures", "cargo", ["gouvernail", 1], ["quai_cargo", "achat_cargo"]],
	["belle_nuit", "La plus belle nuit", "scene", ["livre_or", 1], ["inviter_tous", "buffet", "grande_nuit"]],
]
## chapitre -> clé de niveau : tant qu'elle est fermée, ses étapes attendent et la suite passe devant
const CLES := {"telephone": "telephone", "cabane": "cabane", "skatepark": "skatepark", "piscine": "piscine", "arcade": "arcade", "concours_betes": "concours_betes", "montgolfiere": "montgolfiere", "ecurie": "ecurie", "sous_marin": "sous_marin", "stade": "foot",
	"restaurant": "restaurant", "reserve": "reserve", "volcan": "volcan", "froid": "froid", "remise": "remise", "a_deux": "tandem", "compagnon": "compagnon", "poules": "ferme", "moutons": "moutons", "abeilles": "ruches", "grotte": "grotte", "large": "bateau", "enigmes": "enigmes", "abysses": "bateau", "defis": "defis", "airs": "aeroport", "marchandises": "quai_cargo", "dessin": "motifs", "recre": "recre", "bazar": "marche_joueurs", "grands_jeux": "grands_jeux", "labyrinthe": "labyrinthe", "scene": "scene", "metiers": "metiers", "train": "nuages", "soleils": "nuages", "moisson": "nuages",
	"ciel_amis": "nuages", "ciel_coeur": "nuages", "graine": "nuages", "belle_nuit": "nuages"}
## ce que l'on récolte là-haut : étape -> [ce que l'on compte, combien, objet, texte]
const MOISSON := {
	"coton_ciel": ["coton_ciel", 20, "coton_nuage", "Cotons récoltés"], "eclat_ciel": ["eclats_ciel", 12, "eclat_soleil", "Éclats récoltés"], "plume_ciel": ["plumes_ciel", 8, "plume_aurore", "Plumes ramassées"],
	"goutte_ciel": ["gouttes_ciel", 8, "goutte_arc", "Gouttes recueillies"], "fil_ciel": ["fils_ciel", 6, "fil_lumiere", "Fils attrapés"],
}
const SONGES := 40
const ECLATS := 22
const ECLATS_FIN := 30               ## à la fin d'un chapitre : les chapitres mènent, à eux seuls, autour du niveau 10
const BONUS := 150                   ## piécettes à la fin d'un chapitre, avec le cadeau

var _t := 0.0


static func store() -> Dictionary:
	return Jeu.state.get_or_add("guide", {})


static func steps() -> Array:
	## Toutes les étapes, dans l'ordre des chapitres.
	var out := []
	for c: Array in CHAPITRES:
		out.append_array(c[4])
	return out


static func chapter_of(step: String) -> int:
	for k in CHAPITRES.size():
		if step in CHAPITRES[k][4]:
			return k
	return -1


static func chapter_done(k: int) -> int:
	return CHAPITRES[k][4].filter(func(s: String) -> bool: return store().has(s)).size()


static func icon_of(id: String) -> Texture2D:
	var i: String = PAS[id][2] if PAS.has(id) else "etoile"
	if Db.habitants.has(i):
		return CourrierPanel.face(i)
	return Db.icon(i) if Db.items.has(i) else Style.icon(i)


static func _stat(k: String) -> int:
	return int(Jeu.state.stats.get(k, 0))


static func ok(id: String) -> bool:
	## Cette étape est-elle faite ? On regarde la partie, jamais la façon d'y arriver.
	var w: Dictionary = Jeu.home
	match id:
		"hache", "pioche", "canne", "filet", "pelle", "lampe":
			return Jeu.made(id)
		"bois":
			return _stat("bois") > 0
		"roche":
			return _stat("roches") > 0
		"voir_boutique", "voir_garage", "voir_port", "voir_couture", "voir_musee", "voir_jardinerie", "voir_atelier", "voir_cafe", "voir_loisirs", "voir_salle":
			var b := id.trim_prefix("voir_") if id != "voir_salle" else "salle_fetes"
			return Jeu.flag("rencontre_" + Habitants.keeper(b))
		"vendre":
			return _stat("vendus") >= 3
		"meuble":
			return _stat("achats_boutique") > 0
		"poser":
			return _stat("poses") > 0
		"vehicule":
			return not Vehicules.wheels().is_empty()
		"rouler":
			return _stat("roule") >= 200
		"poisson":
			return _stat("poissons") > 0
		"achat_port":
			return _stat("achats_port") > 0
		"vetement":
			return _stat("achats_couture") > 0
		"tenue":
			return _stat("tenues") > 0
		"insecte":
			return _stat("insectes") > 0
		"fouille":
			return _stat("fouilles") > 0
		"don":
			return Jeu.state.musee.size() >= 5
		"maison":
			return int(w.maison.niveau) > 1 or w.maison.has("travaux")
		"meubler":
			return furnished() >= 3
		"voisin":
			return Residents.count() > 0
		"maison_voisin":
			return houses() >= 1
		"trois_voisins":
			return houses() >= 3
		"graine":
			return _stat("achats_jardinerie") > 0
		"combinaison":
			return Plongee.owned()
		"nager":
			return _stat("nage") >= 60
		"plonger":
			return _stat("plongees") >= 3
		"adopter":
			return _stat("compagnons") > 0
		"caliner":
			return _stat("caresses") > 0
		"balle":
			return _stat("balles") > 0
		"flair":
			return _stat("flair") > 0
		"panier":
			return owns_placed("panier_compagnon")
		"deux_coeurs":
			return Compagnons.best_hearts() >= 2
		"poulailler", "bergerie", "ruche":
			return not farms({"poulailler": "poule", "bergerie": "mouton", "ruche": "abeille"}[id]).is_empty()
		"premiere_poule":
			return _stat("accueil_poule") + _stat("poussins") > 0
		"premier_mouton":
			return _stat("accueil_mouton") > 0
		"nourrir":
			return _stat("repas") > 0
		"cinq_oeufs":
			return _stat("oeufs") >= 5
		"tondre":
			return _stat("laines") > 0
		"fleurs_ruche":
			return hive_flowers() >= HIVE_FLOWERS
		"miel":
			return _stat("miels") > 0
		"dessiner":
			return _stat("dessins") > 0
		"porter_dessin":
			return _stat("dessins_portes") > 0
		"poser_dessin":
			return _stat("dessins_poses") > 0
		"mur_dessin":
			return _stat("dessins_murs") > 0
		"entrer_grotte":
			return _stat("salles_grotte") > 0
		"eboulis":
			return int(w.get("grotte", {}).get("eboulis", 0)) >= int(Cavernes.DOORS.eboulis)
		"melodie":
			return _stat("chansons") > 0
		"miroirs":
			return int(w.get("grotte", {}).get("lune", 0)) > 0
		"chaleur":
			return _stat("chaleurs") > 0
		"eclore":
			return _stat("dragonnets") > 0
		"parcelle":
			return not Potager.plots().is_empty()
		"semer":
			return _stat("semis") > 0
		"arroser":
			return _stat("arrosages") > 0
		"deux_parcelles":
			return Potager.plots().size() >= 2
		"cinq_cultures":
			return crops_known() >= 5
		"table_jardin":
			return owns_placed("table_jardinier")
		"transformer":
			return _stat("transformes") > 0
		"recolter":
			return _stat("recoltes") > 0
		"materiau":
			return _stat("achats_atelier") > 0
		"pont":
			return Monde.ponts_a_nous(w) > 0
		"gouter":
			return _stat("achats_cafe") > 0
		"cuisiner":
			return _stat("plats") > 0
		"danser":
			return _stat("danses") > 0
		"jouer":
			return _stat("parties") > 0
		"lire":
			return _stat("livres") > 0
		"modeler":
			return _stat("modelages") > 0
		"voyage":
			return _stat("voyages") > 0
		"manger":
			return _stat("bouchees") > 0 or not Settings.get_v("faim")
		"boire":
			return _stat("gorgees") > 0 or not Settings.get_v("faim")
		"panneau":
			return _stat("panneau") > 0
		"lumiere":
			return _stat("nuits") > 0
		"ombres":
			return _stat("ombres") >= 60
		"echange":
			return _stat("piecettes_minuit") > 0
		"voir_piste":
			return _stat("piste") > 0
		"course_rollers":
			return _stat("courses") > 0
		"elan":
			return _stat("elans") >= 3
		"tenue_piste":
			return _stat("achats_piste") > 0
		"course_voiture":
			return _stat("courses_voiture") > 0
		"derapage":
			return _stat("derapages") >= 3
		"course_moto":
			return _stat("courses_moto") > 0
		"figure":
			return _stat("figures") >= 3
		"paquebot":
			return _stat("villes") > 0
		"citadins":
			return townsfolk_met() >= 3
		"achat_ville":
			return EN_VILLE.any(func(b: String) -> bool: return _stat("achats_" + b) > 0)
		"roue", "fete_ville", "invite_ville", "pierre_ciel", "grand_soleil", "grande_nuit":
			return _stat(id) > 0
		"bateau":
			return Navigation.owned()
		"en_mer":
			return _stat("mer") >= 200
		"deux_ilots":
			return Navigation.found() >= 2
		"peche_large":
			return _stat("peche_large") > 0
		"tour_ile":
			return _stat("tours_mer") > 0
		"vieux_phare":
			return Navigation.lit()
		"etal":
			return _stat("etals") > 0
		"achat_marche":
			return _stat("achats_marche") >= 3
		"pepite":
			return _stat("pepites") > 0
		"outil_or":
			return _stat("outils_or") > 0
		"ilot_enigmes", "parcours", "achat_cargo":
			return _stat("achats_cargo" if id == "achat_cargo" else id) > 0
		"premiere_lampe":
			return _stat("epreuve_course") + _stat("epreuve_question") + _stat("epreuve_symbole") > 0
		"coffre_rebus":
			return _stat("coffres_enigmes") > 0
		"sauter_bateau":
			return _stat("sauts_mer") > 0
		"plonger_abysses":
			return _stat("abysses") > 0
		"prises_abysses":
			return _stat("abysse_prises") >= 10
		"equipement":
			return Abysses.equipped() or _stat("temples") > 0
		"temple_englouti":
			return _stat("abysses_fond") > 0
		"roi_bernard":
			return _stat("bernards") > 0
		"voyage_volcan", "voyage_froid":
			return Jeu.state.calendrier.get("iles", {}).has(id.trim_prefix("voyage_"))
		"trois_braseros":
			return Cimes.opened("volcan")
		"trois_cloches":
			return Cimes.opened("froid")
		"sire_fournaise":
			return _stat("fournaises") > 0
		"roi_glaglagla":
			return _stat("glaglaglas") > 0
		"quiz_escarbille", "quiz_gresil":
			return Ermites.passed(id.trim_prefix("quiz_"))
		"arene":
			return _stat("combats_gagnes") > 0
		"manoir":
			return _stat("barons") > 0
		"sortie_garage":
			return _stat("sorties_garage") > 0
		"engin_deux":
			return Vehicules.store().a.keys().any(Monture.two)
		"balade":
			return _stat("a_deux") > 0
		"telephone":
			return _stat("telephone") > 0
		"appel":
			return _stat("appels") > 0
		"photo":
			return _stat("photos") > 0
		"balancoire":
			return _stat("balancoires") > 0
		"figures_skate":
			return _stat("figures_skate") >= 10
		"glissade":
			return _stat("glissades") > 0
		"salle_jeux":
			return int(w.maison.niveau) >= int(Plans.PIECES.arcade.niveau)
		"borne":
			return _stat("bornes") > 0
		"concours_betes":
			return _stat("concours_betes") > 0
		"balade_ballon":
			return _stat("balades_ballon") > 0
		"parachute":
			return _stat("sauts_parachute") > 0
		"poney":
			return _stat("poneys") > 0
		"petit":
			return _stat("petits") > 0
		"sous_marin":
			return _stat("visites_fosse") > 0
		"habiller":
			return _stat("atours_compagnons") > 0
		"fosse_entiere":
			return _stat("fosses_completes") > 0
		"foot":
			return _stat("matchs") > 0
		"colosse":
			return _stat("combats_colosse") > 0
		"service_maison":
			return _stat("services_maison") > 0
		"vingt_clients":
			return _stat("clients_servis") >= 20
		"mangeoire":
			return _stat("mangeoires") > 0
		"trois_sauvages":
			return maxi(_stat("sauvages"), Reserve.here().size()) >= 3
		"aeroport", "quai_cargo", "remise", "cabane", "skatepark", "piscine", "montgolfiere", "ecurie", "restaurant", "reserve":
			return w.batiments.values().any(func(o: Dictionary) -> bool: return o.b == id)
		"jeu_vol":
			return _stat("vol_anneaux") + _stat("vol_colis") + _stat("vol_ballons") > 0
		"etoiles_vol":
			return _stat("etoiles_vol") >= 5
		"jeu_cherche", "jeu_cache", "jeu_couleurs", "jeu_fanions", "jeu_soleil":
			return _stat("gagne_" + id.trim_prefix("jeu_")) > 0
		"jeu_quiz", "jeu_peche", "jeu_parade":
			return _stat("recre_" + id.trim_prefix("jeu_")) > 0      # ceux-là comptent dès que l'on a joué
		"labyrinthe":
			return _stat("labyrinthes") > 0
		"labyrinthe_grand":
			return _stat("labyrinthe_1") + _stat("labyrinthe_2") > 0
		"etal_ville":
			return _stat("lots_bazar") > 0
		"achat_etal":
			return _stat("achats_bazar") > 0
		"concert":
			return _stat("concerts") > 0
		"deux_etoiles":
			return _stat("beaux_concerts") > 0
		"trois_instruments":
			return _stat("instruments_scene") >= 3
		"service", "bouquets", "tournee":
			return _stat("metier_" + id) > 0
		"rang_confirme":
			return _stat("rangs_metiers") > 0
		"train_ciel":
			return _stat("nuages") > 0
		"voir_celestine":
			return Jeu.flag("rencontre_celestine")
		"rencontre_rares":
			return Celestes.met() >= Celestes.RARES.size()
		"soleil_1", "soleil_2", "soleil_3":
			return Nuages.up(id)
		"coton_ciel", "eclat_ciel", "plume_ciel", "goutte_ciel", "fil_ciel":
			return _stat(MOISSON[id][0]) >= int(MOISSON[id][1])
		"atelier_ciel":
			return _stat("fabriques_ciel") > 0
		"coeurs_ciel":
			return Celestes.best_hearts() >= 2
		"histoire_ciel":
			return Celestes.stories() > 0
		"confiance_ciel":
			return Celestes.best_kept() >= 2
		"offrande":
			return Nuages.OFFRANDE.keys().any(func(k: String) -> bool: return Nuages.given(k) >= int(Nuages.OFFRANDE[k]))
		"planter_lumiere":
			return Nuages.age_of_light() >= 1
		"jeune_lumiere":
			return Nuages.age_of_light() >= 2
		"arbre_lumiere":
			return Nuages.age_of_light() >= 3
		"inviter_tous":
			return Finale.invited()
		"buffet":
			return Finale.dishes().size() >= Finale.PLATS
	return false


const HIVE_FLOWERS := 10


static func farms(species: String) -> Array:
	## Bâtiments de ferme posés sur sa propre île.
	return Jeu.home.poses.values().filter(func(o: Dictionary) -> bool: return Ferme.home_info(o.i).get("espece", "") == species)


static func hive_flowers() -> int:
	## Fleurs autour de la ruche la mieux entourée.
	var best := 0
	for h: Dictionary in farms("abeille"):
		var c := Vector2(h.x, h.z)
		best = maxi(best, Jeu.home.fleurs.values().filter(func(f: Dictionary) -> bool: return Vector2(f.x, f.z).distance_to(c) < Ferme.BEES).size())
	return best


static func townsfolk_met() -> int:
	return Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.townie(w) and Jeu.flag("rencontre_" + w)).size()


static func crops_known() -> int:
	return Db.cultures.keys().filter(func(c: String) -> bool: return Progres.known(c)).size()


static func owns_placed(item: String) -> bool:
	## Cet objet est-il posé quelque part, dehors ou chez soi ?
	var w: Dictionary = Jeu.home
	if w.poses.values().any(func(o: Dictionary) -> bool: return o.i == item):
		return true
	return w.maison.pieces.values().any(func(p: Dictionary) -> bool: return p.get("poses", {}).values().any(func(o: Dictionary) -> bool: return o.i == item))


static func houses() -> int:
	## Maisons de villageois déjà posées.
	return Jeu.home.batiments.values().filter(func(o: Dictionary) -> bool: return Db.batiments[o.b].get("voisin", false)).size()


static func furnished() -> int:
	## Meubles posés chez soi par le joueur, en plus de ceux du premier matin.
	var n := -Monde.CHAMBRE.size()
	for p: String in Jeu.home.maison.pieces:
		n += Jeu.home.maison.pieces[p].poses.size()
	return maxi(0, n)


static func next() -> String:
	## Première étape qui reste à faire, ou « » quand l'aventure est finie. Celles qui attendent leur heure, ou un niveau, laissent
	## passer les autres : à l'heure réelle, personne ne doit veiller jusqu'à 22 h pour que l'histoire continue.
	var tonight := ""
	var later := ""
	for s: String in steps():
		if store().has(s):
			continue
		if waits(s):
			if later == "":
				later = s
		elif not asleep(s):
			return s
		elif tonight == "":
			tonight = s
	return tonight if tonight != "" else later


static func soon() -> String:
	## Première étape qui n'attend plus qu'un niveau.
	for s: String in steps():
		if not store().has(s) and waits(s):
			return s
	return ""


static func next_in(chapter: String) -> String:
	## Première étape qui reste dans ce chapitre.
	for c: Array in CHAPITRES:
		if c[0] == chapter:
			for s: String in c[4]:
				if not store().has(s):
					return s
	return ""


static func hours_of(s: String) -> Array:
	## Les heures de la vraie journée où cette étape peut se faire ; [] si c'est à toute heure.
	match s:
		"lumiere", "ombres", "echange":
			return Minuit.HEURES
		"voir_piste", "course_rollers", "elan", "tenue_piste", "course_voiture", "derapage", "course_moto", "figure":
			return Rollers.HEURES
		"fete_ville":
			return Citadins.PARTY
		"fil_ciel":
			return CielDecor.NUIT
		"etal", "achat_marche":
			return [Marchands.DE, Marchands.A]
		"achat_cargo":
			return [Cargo.DE, Cargo.A]
		"grande_nuit":
			return Finale.HEURES
	return []


static func asleep(s: String) -> bool:
	## Cette étape attend-elle son heure ?
	var h := hours_of(s)
	if s in ["etal", "achat_marche"] and not Marchands.market_day() or s == "colosse" and not Defis.colosse_day():
		return true
	return not h.is_empty() and not Clock.is_between(float(h[0]), float(h[1]))


static func waits(s: String) -> bool:
	## Cette étape n'attend-elle plus qu'un niveau ? En attendant, ce sont les quêtes de niveau qui montrent le chemin.
	if s == "voyage":
		return not Voyages.reached()
	var k := chapter_of(s)
	var c: String = CHAPITRES[k][0] if k >= 0 else ""
	if c == "ville":
		return not Ville.reachable()
	return CLES.has(c) and not Jeu.open(CLES[c])


static func level_of(s: String) -> int:
	## Niveau qui ouvre cette étape, 0 si elle ne dépend d'aucun.
	if s == "voyage":
		return int(Db.cles.voyages)
	var k := chapter_of(s)
	var c: String = CHAPITRES[k][0] if k >= 0 else ""
	return int(Db.cles.ville) if c == "ville" else (int(Db.cles[CLES[c]]) if CLES.has(c) else 0)


static func done_count() -> int:
	return steps().filter(func(s: String) -> bool: return store().has(s)).size()


func load_world() -> void:
	## Partie commencée avant les chapitres : ce qui est déjà fait se coche sans cérémonie, une seule fois.
	if Jeu.away() or store().has("chapitres") or not Jeu.flag("rencontre_aubin"):
		return
	store()["chapitres"] = Clock.tour
	for s: String in steps():
		if ok(s) and not store().has(s):
			store()[s] = Clock.tour
	for k in CHAPITRES.size():
		if chapter_done(k) == CHAPITRES[k][4].size():
			store()["fin_" + String(CHAPITRES[k][0])] = Clock.tour


func tick(delta: float) -> void:
	_t += delta
	if _t < 0.6:
		return
	_t = 0.0
	if Jeu.away() and not Jeu.abroad() or Jeu.loose() or not Jeu.flag("rencontre_aubin"):
		return
	if not store().has("chapitres"):
		store()["chapitres"] = Clock.tour
	for s: String in steps():
		if not store().has(s) and ok(s):
			_done(s)
			return


func _done(s: String) -> void:
	## Une étape de faite : récompense, puis la suite. Le chapitre fini, un cadeau rejoint la réserve.
	store()[s] = Clock.tour
	var k := chapter_of(s)
	var c: Array = CHAPITRES[k]
	var end: bool = chapter_done(k) >= c[4].size() and not store().has("fin_" + String(c[0]))
	if end:
		store()["fin_" + String(c[0])] = Clock.tour
		Jeu.add_stock(c[3][0], int(c[3][1]))
	Jeu.gain(Jeu.share(0.04, ECLATS) + (Jeu.share(0.05, ECLATS_FIN) if end else 0))
	celebrate(s, end)


func celebrate(s: String, end: bool) -> void:
	## Annonce une étape franchie, et donne sa récompense à chacun de ceux qui sont sur l'île.
	var k := chapter_of(s)
	if k < 0:
		return
	var c: Array = CHAPITRES[k]
	Jeu.earn(SONGES + (BONUS if end else 0))
	var after := next()
	var follow := [[icon_of(after), "Ensuite : %s" % Style.low(PAS[after][0])]] if after != "" else [[Style.icon("etoile"), "L'aventure est complète. L'île est à toi !"]]
	if not end:
		main.news.push("C'est fait : %s" % Style.low(PAS[s][0]), icon_of(s), [[Style.icon("songe"), Besoins.coins(SONGES)]] + follow, Style.MENTHE)
	else:
		Son.play("succes", -4.0)
		main.news.push("Chapitre %d terminé : %s" % [k + 1, c[1]], Style.icon(c[2]), [[Style.icon("songe"), Besoins.coins(SONGES + BONUS)], [Db.icon(c[3][0]), "Cadeau : %s" % (("%d × " % int(c[3][1]) if int(c[3][1]) > 1 else "") + Db.item_name(c[3][0]).to_lower())]] + follow, Style.SOLEIL, 6.0)
	main._refresh_goal()
