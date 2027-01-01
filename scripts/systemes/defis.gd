class_name Defis
extends Parties
## Les maisons de défis de Belle-Étoile (l'arène Boum, le manoir des Ombres, le Grand Parcours et le Stade), et les donjons du bout du monde :
## le temple englouti, la Forge du volcan, le Palais de glace. Partout où l'on est avec un ami, sur l'île, en ville ou en voyage, on y joue ensemble.
## On y joue seul, ou avec les joueurs de la ville : l'un ouvre, les autres le rejoignent d'où ils sont. Celui qui ouvre mène la partie.
## L'arène et le manoir donnent des points, à échanger sur place. Le parcours donne des piécettes.

const JEUX := {
	"parcours": {"lieu": "parcours", "nom": "Le Grand Parcours", "icone": "sauter", "max": 1},
	"boxe1": {"lieu": "arene", "nom": "Un contre un", "icone": "gant", "max": 2},
	"boxe2": {"lieu": "arene", "nom": "Deux contre deux", "icone": "gant", "max": 4},
	"foot": {"lieu": "stade", "nom": "Le foot géant", "icone": "foot", "max": 6},
	"colosse": {"lieu": "stade", "nom": "Le Colosse du dimanche", "icone": "couronne", "max": 5},
	"manoir": {"lieu": "manoir", "nom": "Le manoir des Ombres", "icone": "fantome", "max": 3},
	"temple": {"lieu": "temple", "nom": "Le temple englouti", "icone": "bulles", "max": 3},      # au fond des abysses, pas en ville
	"forge": {"lieu": "forge", "nom": "La Forge du volcan", "icone": "braise", "max": 3},      # au bout du monde, chez Nérée
	"glacier": {"lieu": "glacier", "nom": "Le Palais de glace", "icone": "neige", "max": 3},
	"labyrinthe": {"lieu": "labyrinthe", "nom": "Le labyrinthe du jour", "icone": "labyrinthe", "max": 4},      # sous l'arche de verdure, au nord de la ville
	# les maisons de jeux de la ville (voir Maisons) ; « monde » : combien l'on est au moins, habitants compris
	"bowling": {"lieu": "bowling", "nom": "Le bowling", "icone": "quille", "max": 6, "monde": 4},
	"neige": {"lieu": "boule_neige", "nom": "La bataille de boules de neige", "icone": "globe_neige", "max": 12, "monde": 8},
	"danse": {"lieu": "piste_danse", "nom": "La piste de danse", "icone": "danse", "max": 12, "monde": 6},
	"cuisine": {"lieu": "cuisine_folle", "nom": "La cuisine en folie", "icone": "toque", "max": 8, "monde": 4},
	"palet": {"lieu": "patinoire", "nom": "Le palet", "icone": "patin_glace", "max": 6, "monde": 6},
	"chaises": {"lieu": "chaises", "nom": "Les chaises musicales", "icone": "chaise", "max": 12, "monde": 8},
	"golf": {"lieu": "minigolf", "nom": "Le mini-golf", "icone": "golf", "max": 6, "monde": 4},
	"mode": {"lieu": "podium_mode", "nom": "Le défilé", "icone": "podium", "max": 12, "monde": 6},
	"voleur": {"lieu": "chapeau_vole", "nom": "Qui a volé le chapeau ?", "icone": "melon", "max": 12, "monde": 7},
	"mystere": {"lieu": "mystere", "nom": "La Chambre Close", "icone": "cadenas", "max": 4, "monde": 2},
	"dames": {"lieu": "cafe_jeux", "nom": "Les dames", "icone": "dames", "max": 2, "monde": 2},
	"quatre": {"lieu": "cafe_jeux", "nom": "Quatre à la suite", "icone": "jeu", "max": 2, "monde": 2},
	"memory": {"lieu": "cafe_jeux", "nom": "Le memory", "icone": "carte", "max": 4, "monde": 2},
	"portrait": {"lieu": "studio_photo", "nom": "Le portrait", "icone": "profil", "max": 12, "monde": 1},
	"photo": {"lieu": "studio_photo", "nom": "La photo de groupe", "icone": "camera", "max": 12, "monde": 5},
}
const HAIES := [[3, "cloche_labyrinthe"], [12, "arche_haie"]]      ## labyrinthes terminés -> ce qu'offre Romarin
const ARCHE := Vector2(16.4, -33.6)  ## l'entrée du jardin, au bord de l'allée qui mène à la Grande Roue
const SEULS := ["temple", "forge", "glacier"]      ## ces donjons-là donnent des piécettes et un coffre : chacun le sien, même à plusieurs
## le panneau du départ : [facile, ce qu'on y trouve, difficile, ce que ça change]
const ENTREES := {
	"temple": ["Marée basse", "Cinq salles, puis le Roi Bernard. Trois chutes, et l'on recommence.", "Grande marée", "Des gardiens plus nombreux et plus coriaces."],
	"forge": ["Feu doux", "Cinq salles, puis Sire Fournaise. Trois chutes, et l'on recommence.", "Feu d'enfer", "Des braises plus nombreuses et plus coriaces."],
	"glacier": ["Temps frais", "Cinq salles, puis le Roi Glaglagla. Trois chutes, et l'on recommence.", "Grand froid", "Des monstres plus nombreux et plus coriaces."],
}
const HOTES := {"parcours": "ressort", "arene": "edredon", "manoir": "chandelle", "stade": "crampon", "labyrinthe": "romarin"}
const RANGS := ["Facile", "Normal", "Difficile"]
const NUITS := ["Nuit calme", "Nuit de tempête"]
const MAREES := ["Marée basse", "Grande marée"]
const PLEINS := {"parcours": 5, "arene": 8, "stade": 7, "manoir": 4, "temple": 3, "forge": 3, "glacier": 3, "labyrinthe": 4}      ## parties payées en entier chaque jour ; ensuite, on joue surtout pour le plaisir
const DIT := 1.4
const OFFRE := 6500                  ## millisecondes : sans nouvelles depuis ce temps-là, une partie n'est plus ouverte
const PATIENCE := 26000              ## et l'on cherche ce temps-là, en ville, l'ami qui nous attend
## objet -> points
const PRIX := {
	"arene": [["tapis_ring", 45], ["sac_frappe", 60], ["gong_salon", 85], ["peluche_edredon", 130], ["ceinture_champion", 210], ["gants_or", 320]],
	"stade": [["echarpe_stade", 40], ["ballon_geant", 80], ["banc_touche", 110], ["but_ile", 130], ["tableau_score", 150], ["coupe_stade", 260], ["statue_colosse", 420]],
	"manoir": [["tapis_manoir", 60], ["chandelier_ombre", 90], ["coffre_manoir", 140], ["portrait_baron", 190], ["armure_peluche", 260], ["fontaine_coeurs", 380], ["trone_baron", 520]],
}
const RAYONS := {"arene": ["Les prix de l'arène", "points d'arène"], "stade": ["Les prix du stade", "points du stade"], "manoir": ["Les trésors du manoir", "points du manoir"]}

var step := ""                       ## « », attente, entree, jeu, fin, sortie
var game: PartieRecre                ## une PartieDefi, ou un JeuMaison : tous deux répondent aux mêmes questions
var room := {}                       ## partie ouverte où j'attends : {g, r, chef, eq, titre, attend}

var _offers := {}                    ## parties ouvertes par d'autres : numéro -> {id, g, r, eq, vue}. L'heure est celle de la montre : une maison
                                     ## lourde à charger fige l'image plusieurs secondes, et l'on croyait la partie refermée
var _call := {}                      ## quelqu'un m'invite, moi : {id, fil, nom, signe, g, r, ville, fin}
var _way := {}                       ## l'invitation que j'ai acceptée : je suis en route
var _sent := {}                      ## ceux que j'ai invités : signe -> [« invite », « arrive » ou « non », jusqu'à quand]
var _wait_ui: AttenteRecre
var _invite: InviteRecre
var _ring: InviteRecre               ## l'invitation pour moi seul
var _choice: DefiPanel
var _tell := 0.0
var _silent := 0.0
var _show_t := 0.0
var _said_offer := {}
var _asked := false
var _met := {}


# --- ce que l'on a déjà fait ---------------------------------------------------------------------------------------------------------------

static func mine() -> Dictionary:
	var m: Dictionary = Ville.store().get_or_add("defis", {})
	m.get_or_add("parcours", {"temps": {}, "finis": 0, "jour": "", "n": 0})
	m.get_or_add("arene", {"pts": 0, "gagnes": 0, "joues": 0, "jour": "", "n": 0})
	m.get_or_add("stade", {"pts": 0, "gagnes": 0, "joues": 0, "colosses": 0, "jour": "", "n": 0})
	m.get_or_add("manoir", {"pts": 0, "vaincus": 0, "visites": 0, "jour": "", "n": 0, "record": 0})
	m.get_or_add("labyrinthe", {"temps": {}, "du_jour": {}, "finis": 0, "joues": 0, "jour": "", "n": 0, "record": {}})
	for h: String in SEULS:
		m.get_or_add(h, {"vaincus": 0, "visites": 0, "jour": "", "n": 0})
	for h: String in Maisons.TOUTES:
		m.get_or_add(h, {"pts": 0, "gagnes": 0, "joues": 0, "jour": "", "n": 0})
	return m


static func hosts(h: String) -> String:
	return Maisons.host(h) if Maisons.has(h) else HOTES[h]


static func prizes(h: String) -> Array:
	return Maisons.INFO[h].get("prix", []) if Maisons.has(h) else PRIX.get(h, [])


static func shelf(h: String) -> Array:
	## [le nom du rayon, ce que l'on y dépense]
	return Maisons.INFO[h].get("rayon", ["", ""]) if Maisons.has(h) else RAYONS[h]


static func paid(h: String) -> int:
	## Combien de parties sont payées en entier chaque jour, dans cette maison.
	return int(Maisons.INFO[h].pleins) if Maisons.has(h) else int(PLEINS[h])


static func colosse_day() -> bool:
	## Le Colosse vient le dimanche, toute la journée. Dans l'île terminée, il est toujours là.
	return Jeu.creative() or Jeu.state.get("vitrine", false) or Clock.weekday() == 7


static func today(house: String) -> int:
	## La combientième partie de la journée dans cette maison ; la compte.
	var m: Dictionary = mine()[house]
	if m.jour != Plaisirs.today():
		m.jour = Plaisirs.today()
		m.n = 0
	m.n = int(m.n) + 1
	return int(m.n)


func playing() -> bool:
	return step == "jeu"


func house() -> String:
	return place().lieu if place() is LieuDefi else ""


func mates() -> Dictionary:
	## Ceux qui sont là : les joueurs de la ville, les amis sur l'île, ou ceux que l'on a retrouvés en voyage.
	return main.share.pals()


func friends_here() -> bool:
	return main.share.together()


func same_visit(id: int) -> bool:
	## Pendant la visite d'un donjon, on ne voit que ceux de son équipe : les autres y sont pour leur propre visite.
	return house() not in SEULS or not is_instance_valid(game) or step not in ["entree", "jeu", "fin"] or id in game.crew


func _shared(h: String) -> bool:
	## Cette maison-là se joue-t-elle à plusieurs, ici et maintenant ?
	return h != "parcours" and (Jeu.in_town() or h in SEULS and friends_here())


# --- à l'accueil -----------------------------------------------------------------------------------------------------------------------------

static func title(h: String) -> String:
	return Db.batiments[h].nom if Db.batiments.has(h) else LieuSpecial.NOMS[h]


func room_ready(r: Interieur) -> void:
	if r is LieuTemple and r.lieu != "temple":
		if not Jeu.flag(r.lieu + "_vu"):
			Jeu.set_flag(r.lieu + "_vu")
			main.news.push(LieuSpecial.NOMS[r.lieu], Style.icon(JEUX[r.lieu].icone), [[Style.icon("lire"), "%s, près de l'entrée, explique tout" % ("La fresque" if r.lieu == "forge" else "Le vitrail")], [Style.icon("porte"), "Ouvre la grande porte pour entrer dans le donjon."]], Style.CORAIL if r.lieu == "forge" else Style.CIEL)
	elif r is LieuTemple:
		if not Jeu.flag("temple_vu"):
			Jeu.set_flag("temple_vu")
			main.news.push("Le temple englouti", Style.icon("descendre"), [[Style.icon("bulles"), "Ici, on respire. Prends ton temps."], [Style.icon("porte"), "Ouvre la grande porte pour entrer dans le donjon."]], Style.CIEL)
	elif r is LieuDefi and not r is LieuPre and not _met.has(r.lieu):
		_met[r.lieu] = true
		main.news.push(title(r.lieu), Style.icon(Db.batiments[r.lieu].icone if Db.batiments.has(r.lieu) else "labyrinthe"), [[Style.icon("parler"), String(Maisons.INFO[r.lieu].mot) if Maisons.has(r.lieu) and Maisons.INFO[r.lieu].has("mot") else "Parle à %s, au comptoir, pour jouer" % Db.hotes[hosts(r.lieu)].nom]], Style.CORAIL)


func room_left() -> void:
	if step == "attente":
		_leave_room()
	elif step != "":
		_clear()


var _arch: Node3D
var _way_in: Interactable


func load_world() -> void:
	## Dans les jardins de la ville, une arche de verdure : le labyrinthe est derrière.
	if not Jeu.in_town():
		return
	_arch = Node3D.new()
	_arch.name = "ArcheLabyrinthe"
	main.world.add_child(_arch)
	_arch.position = main.world.ground_pos(ARCHE.x, ARCHE.y)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/haie.gdshader")
	m.set_shader_parameter("feuilles", preload("res://assets/textures/haie.png"))
	m.set_shader_parameter("teinte_a", LieuLabyrinthe.FEUILLES[Saison.of()])
	m.set_shader_parameter("teinte_b", LieuLabyrinthe.FLEURS[Saison.of()])
	var put := func(n: String, at: Vector3, yaw: float) -> void:
		var x := MeshInstance3D.new()
		x.mesh = Modeles.mesh("lieu_labyrinthe", n)
		x.material_override = m
		x.position = at
		x.rotation.y = yaw
		x.visibility_range_end = 80.0
		_arch.add_child(x)
	put.call("arche", Vector3.ZERO, 0.0)
	# quelques haies de part et d'autre, et derrière : on devine le jardin
	for s: int in [-1, 1]:
		main.walk.add_circle(ARCHE.x + s * 1.42, ARCHE.y, 0.46)
		put.call("haie_a", Vector3(s * 2.95, 0, 0), 0.0)
		put.call("boule", Vector3(s * 4.15, 0, 0), 0.0)
		put.call("haie_b", Vector3(s * 4.15, 0, -1.15), PI * 0.5)
		put.call("boule", Vector3(s * 4.15, 0, -2.35), 0.6)
		put.call("haie_a", Vector3(s * 2.95, 0, -2.35), PI)
		put.call("haie_b", Vector3(s * 1.15, 0, -2.35), 0.0)
		put.call("boule", Vector3(s * 1.15, 0, -2.35), 1.1)
	main.walk.add_box(ARCHE.x, ARCHE.y - 1.9, 4.5, 0.72)
	for s: int in [-1, 1]:
		main.walk.add_box(ARCHE.x + s * 3.1, ARCHE.y - 0.5, 1.35, 0.82)
	_arch.add_child(Enseigne.make("labyrinthe"))
	_way_in = Interactable.make("arche_labyrinthe", _arch.position + Vector3(0, 0.9, 0.3), 1.9, "Entrer dans le labyrinthe", "labyrinthe", {}, 2)
	_way_in.stand = ARCHE + Vector2(0, 1.25)
	main.inter.add(_way_in)


func clear() -> void:
	if _way_in:
		main.inter.remove(_way_in)
	_way_in = null
	if is_instance_valid(_arch):
		_arch.queue_free()
	_arch = null


func act(i: Interactable) -> bool:
	if i.kind == "arche_labyrinthe":
		if not (Jeu.open("labyrinthe") or Jeu.loose()):
			Son.play("refus", -8.0)
			main.hud.toast("Au niveau %d, Romarin t'ouvrira le labyrinthe" % int(Db.cles.labyrinthe), Style.icon("labyrinthe"))
			return true
		main._go_in("labyrinthe")
		return true
	var h := house()
	if h == "" or step != "" and step != "attente":
		return false
	match i.kind:
		"hote":
			_talk(h)
		"etagere":
			open_shop(h)
		"panneau_chrono", "porte_temple":
			choose(h)
		"mosaique":
			_mosaic()
		_:
			return false
	return true


func _talk(h: String) -> void:
	if step == "attente":
		main.hud.toast("Ta partie est ouverte : on attend les autres joueurs", Style.icon("amis"))
		return
	var who := hosts(h)
	var first: bool = int(mine()[h].get("vus", 0)) == 0
	mine()[h]["vus"] = 1
	if Maisons.has(h):
		await _talk_house(h, who, first)
		return
	var hello: Array = {
		"parcours": ["Boing ! Ressort, professeur de sauts. Tout est en mousse ici, même les murs, même mon petit déjeuner." if first else "Boing ! Te revoilà. La mousse a gardé la forme de tes fesses.", "On part ?"],
		"stade": ["Tuuut ! Crampon, arbitre. Règle numéro un : le ballon est plus gros que toi, alors c'est lui qui a raison." if first else "Tuuut ! Te revoilà. Tu as %d points du stade." % int(mine().stade.pts), "C'est dimanche. Le Colosse s'échauffe derrière les vestiaires. Tu l'entends ?" if colosse_day() else "On joue ?"],
		"arene": ["Bienvenue à l'arène Boum ! Moi, c'est Édredon, l'arbitre. Les gants sont en mousse : on tombe assis, jamais mal." if first else "Ah, mon champion ! Tu as %d points d'arène." % int(mine().arene.pts), "On enfile les gants ?"],
		"labyrinthe": ["Ah, de la visite ! Romarin, jardinier. Je retaille tout le labyrinthe chaque nuit. Même moi, le matin, je m'y perds." if first else "Te revoilà ! J'ai tout retaillé cette nuit. Ne me demande pas le chemin.", "On entre ?"],
		"manoir": ["Bonsoir. Dame Chandelle, gouvernante. Le Baron Courant-d'Air a encore invité ses ombres, et elles ne s'essuient pas les pieds." if first else "Bonsoir. Tu as %d points du manoir. Les ombres, elles, ont recommencé." % int(mine().manoir.pts), "Veux-tu les chasser jusqu'à la dernière porte ?"],
	}[h]
	var l := ["Jouer", "Comment ça marche ?", "Pas maintenant"] if h in ["parcours", "labyrinthe"] else ["Jouer", "Les récompenses", "Comment ça marche ?", "Pas maintenant"]
	var pick := await ask(who, hello, l)
	if pick < 0 or place() == null:
		return
	match l[pick]:
		"Jouer":
			choose(h)
		"Les récompenses":
			open_shop(h)
		"Comment ça marche ?":
			await ask(who, {
				"labyrinthe": ["Au cœur des haies, il y a une cloche d'or. Trouve-la, et sonne !", "Certaines portes veulent deux personnes, chacune sur sa dalle, en même temps. Seul, quelqu'un t'accompagne. D'autres portes veulent leur clé : elle a la même couleur.", "Le plan se dessine en haut à droite. Et si tu tournes en rond, demande un indice. Demain, tout aura changé."],
				"parcours": ["Cours, et touche « Saute ! » au bord de chaque bloc. Un bloc qui tremble va tomber : n'y reste pas.", "Saute par-dessus les boudins qui tournent. Passe quand le gros coussin s'éloigne.", "Si tu tombes, la mousse te renvoie au dernier drapeau. Au bout, sonne la cloche : tu gagnes des piécettes."],
				"stade": ["Cours dans le ballon, il roule devant toi. « Tirer » l'envoie fort, et s'il est à peu près dans l'axe du but, il y va tout seul. « Courir », touché une fois, te fait filer : ton pouce reste libre pour tirer.", "« En cloche », il passe par-dessus tout le monde. Trois joueurs par équipe : des habitants complètent. Cinq buts, et c'est gagné. Cinquante matchs gagnés, et le Ballon d'or est à toi, pour jouer sur ton île.", "Le dimanche, le Colosse prend le terrain. À cinq, on lui tire des ballons dessus. Quand il s'assoit, étourdi, ça compte double !"],
				"arene": ["Approche-toi et touche le gros gant : ça part tout seul dans la bonne direction. Au troisième coup de suite, il s'envole !", "Saute au bon moment et tu évites le coup. Quand l'étoile est pleine, touche-la : c'est le Grand Boum.", "Plus de cœurs, et l'on s'assoit. La première équipe à deux manches gagne, et reçoit le plus de points."],
				"manoir": ["Garde le doigt sur l'étoile : ta baguette vise toute seule. Vide la salle, et la porte s'ouvre.", "Saute par-dessus les cercles rouges et les boules. La fontaine au milieu du chemin rend tous les cœurs.", "Au bout, le Baron. À deux ou à trois, il est plus coriace, mais il lâche bien plus de points, et vous partagez."],
			}[h], ["Compris !"])


func _talk_house(h: String, who: String, first: bool) -> void:
	## L'hôte d'une maison de jeux : il dit bonjour, puis on joue, on échange ses points, ou il explique.
	var i: Dictionary = Maisons.INFO[h]
	var hello: Array = [i.bonjour[0] if first else i.bonjour[1], i.question]
	var l := ["Jouer"] if i.has("cartes") else []
	if i.has("prix"):
		l.append("Les récompenses")
		if not first and int(mine()[h].pts) > 0:
			hello.insert(1, "Tu as %d %s." % [int(mine()[h].pts), i.rayon[1]])
	if h == "studio_photo":
		l = ["Faire une photo", "Encadrer une photo"]
	elif h == "hauts_forme":
		l = ["Prendre l'ascenseur"]
	elif h == "grand_chantier":
		l.push_front("Apporter des matériaux")
	l.append_array(["Comment ça marche ?", "Pas maintenant"])
	var pick := await ask(who, hello, l)
	if pick < 0 or place() == null:
		return
	match l[pick]:
		"Jouer", "Faire une photo":
			choose(h)
		"Encadrer une photo":
			await _frame_photo(who)
		"Prendre l'ascenseur":
			main.flats.open_lift()
		"Apporter des matériaux":
			main.site.open_panel()
		"Les récompenses":
			open_shop(h)
		"Comment ça marche ?":
			await ask(who, i.regles, ["Compris !"])


func _frame_photo(who: String) -> void:
	## Zoom encadre une photo de l'album : au mur, ou sur un chevalet. C'est payé en piécettes.
	if Album.all().is_empty():
		await ask(who, ["Ton album est vide. Un cadre sans photo, c'est une fenêtre qui s'ennuie. Fais d'abord une photo !"], ["D'accord !"])
		return
	var got := {"n": ""}
	var p := AlbumPanel.new()
	p.pick = "Encadrer celle-ci"
	p.picked.connect(func(n: String) -> void: got.n = n)
	main._open_panel(p)
	await p.closed
	await get_tree().process_frame
	if got.n == "" or place() == null:
		return
	var l: Array = Cadres.PRIX.keys()
	var pick := await ask(who, ["Très bon choix. Ça mérite un beau cadre."], l.map(func(id: String) -> String: return "%s : %d piécettes" % [Db.items[id].nom, int(Cadres.PRIX[id])]) + ["Finalement, non"])
	if pick < 0 or pick >= l.size():
		return
	if not Jeu.spend(int(Cadres.PRIX[l[pick]])):
		await ask(who, ["Il te manque quelques piécettes. La photo, elle, ne bougera pas. C'est son métier."], ["Je reviendrai"])
		return
	Cadres.order(l[pick], got.n)
	Son.play("decouverte", -3.0)
	main.hud.toast("%s : dans ta réserve" % Db.items[l[pick]].nom, Db.icon(l[pick]))
	main.save()


func _mosaic() -> void:
	## La vieille mosaïque du vestibule raconte comment l'on joue.
	main._narrate((place() as LieuTemple).tale())


func choose(h: String) -> void:
	## Le panneau où l'on choisit son défi.
	if step != "" or main._busy or main.panel != null:
		return
	var games := []
	var p := panel_of(h, games)
	if _shared(h):
		p.together(_together(h)[0], _together(h)[1])
		_choice = p
	var got := {}
	p.chosen.connect(func(k: int, r: int, how: String) -> void: got.merge({"k": k, "r": r, "h": how}))
	main._open_panel(p)
	await p.closed
	_choice = null
	if got.is_empty() or place() == null:
		return
	await get_tree().process_frame
	var g: String = games[got.k]
	var r: int = Maisons.rank_of(h, got.k, got.r) if Maisons.has(h) else (got.k if h not in ["arene", "stade"] else got.r)
	match got.h:
		"seul":
			await begin(g, r)
		"ouvrir":
			_open_room(g, r)
		"rejoindre":
			_join(int(offer(0, h).get("id", 0)))


func panel_of(h: String, games: Array) -> DefiPanel:
	## Les défis de cette maison, prêts à choisir ; « games » reçoit le jeu de chaque ligne.
	var p: DefiPanel
	if Maisons.has(h):
		return Maisons.panel(h, games)
	match h:
		"parcours":
			var l := []
			for k in 3:
				var a := CourseMousse.aims(k)
				var b := CourseMousse.best(k)
				l.append([LieuParcours.NOMS_NIVEAU[k], ["Pour s'échauffer. Le chemin est large.", "Des coussins, un tapis et du vent.", "Tout va vite, et tout est petit."][k], "sauter", [Style.MENTHE, Style.CIEL, Style.CORAIL][k],
					"Jusqu'à %d piécettes. Trois étoiles : moins de %d s. %s" % [roundi(CourseMousse.PAIE[k] * 1.5), int(a[0]), "Ton meilleur temps : %s" % CourseMousse.clock_text(b) if b > 0.0 else "Première arrivée : un bonus."]])
				games.append("parcours")
			p = DefiPanel.new(Db.batiments[h].nom, l)
			p.solo = "Courir !"
			p.pick = clampi(mine().parcours.temps.size(), 0, 2)
		"arene":
			p = DefiPanel.new(Db.batiments[h].nom, [["Un contre un", "Toi, un adversaire, et tout le public.", "gant", Style.CORAIL, "Seul, tu affrontes un habitant. À plusieurs, un vrai joueur de la ville."], ["Deux contre deux", "En équipe, dos à dos ou coude à coude.", "amis", Style.CIEL, "Des habitants complètent les équipes. Avec tes amis, c'est encore mieux."]], RANGS)
			games.append_array(["boxe1", "boxe2"])
		"stade":
			var today_ := colosse_day()
			p = DefiPanel.new(Db.batiments[h].nom, [["Le foot géant", "Trois contre trois, un ballon plus grand que toi.", "foot", Style.MENTHE, "Cinq buts pour gagner. Des habitants complètent les équipes. Avec tes amis, c'est encore mieux." if BallonOr.owned() else "Cinq buts pour gagner. Des habitants complètent les équipes. Ballon d'or : %d / %d matchs gagnés." % [BallonOr.won(), BallonOr.MATCHS]],
				["Le Colosse", "Un géant de quatre mètres, et cinq contre lui." if today_ else "Il ne vient que le dimanche.", "couronne", Style.CORAIL, "Tire des ballons sur lui, saute les ondes de choc, et relève tes coéquipiers." if today_ else "Il se repose dans les vestiaires. Reviens dimanche : il aura faim de victoire."]], RANGS)
			if not today_:
				p.shut = [1]
			games.append_array(["foot", "colosse"])
		"manoir":
			p = DefiPanel.new(Db.batiments[h].nom, [["Nuit calme", "Cinq salles, puis le Baron.", "fantome", Style.LAVANDE, "À deux ou à trois, les ombres sont plus nombreuses et plus coriaces, et les points se partagent."], ["Nuit de tempête", "Les mêmes, mais très énervés.", "eclat", Style.CORAIL, "Presque deux fois plus de points. Il vaut mieux connaître le chemin."]])
			games.append_array(["manoir", "manoir"])
		"labyrinthe":
			var l := []
			for k in 3:
				var z := Dedale.of_day(Plaisirs.today(), k)
				var b := Labyrinthe.best(k)
				var fresh := not labyrinth_done(k)
				l.append([Labyrinthe.NOMS[k], ["Une porte à deux.", "Une porte à deux, et une clé à trouver.", "Deux portes à deux, une clé, et beaucoup d'impasses."][k], "labyrinthe", [Style.MENTHE, Style.CIEL, Style.CORAIL][k],
					"%s Trois étoiles : moins de %s. %s" % ["Le premier passage du jour rapporte %d piécettes." % (Labyrinthe.PAIE[k] + Labyrinthe.PREMIER[k]) if fresh else "Déjà trouvé aujourd'hui.", Labyrinthe.round_time(Labyrinthe.par(z, 3)), "Ton meilleur temps : %s" % CourseMousse.clock_text(b) if b > 0.0 else ""]])
				games.append("labyrinthe")
			p = DefiPanel.new(title(h), l)
			p.solo = "Entrer"
			p.pick = clampi(mine().labyrinthe.temps.size(), 0, 2)
		"temple", "forge", "glacier":
			var first := Abysses.first_time() if h == "temple" else Cimes.first_time(Cimes.isle_of(h))
			var chest: int = Abysses.CHESTS[0] if h == "temple" else Cimes.COFFRES[Cimes.isle_of(h)][0]
			var e: Array = ENTREES[h]
			p = DefiPanel.new(LieuSpecial.NOMS[h], [[e[0], e[1], JEUX[h].icone, Style.CORAIL if h == "forge" else Style.CIEL, "Au bout : un grand coffre%s." % (" et une surprise qui dort dedans" if first else ", avec %d piécettes" % chest)],
				[e[2], e[3], "eclat", Style.LAVANDE, "Au bout : le grand coffre, bien plus rempli."]])
			p.solo = "Entrer"
			games.append_array([h, h])
	return p


func _together(h: String) -> Array:
	## Ce que propose le bouton « à plusieurs » en ce moment, et sinon pourquoi il n'y est pas.
	var o := offer(0, h)
	if not o.is_empty():
		return ["Rejoindre %s" % _name(o.id), ""]
	if not Jeu.in_town():
		var l := mates().keys().filter(func(id: int) -> bool: return mates()[id].has("noeud")).map(_name)
		return ["Avec %s" % l[0] if l.size() == 1 else "Avec mes amis", ""] if not l.is_empty() else ["", ""]
	if main.share.role != "":
		return ["Jouer à plusieurs", ""]
	if not Settings.get_v("multi") or not Settings.get_v("ville_multi"):
		return ["", "Pour jouer à plusieurs, un parent peut rouvrir les rencontres dans Réglages, Famille."]
	if not Assemblee.allowed():
		return ["", "Pour jouer à plusieurs, il faut du Wi-Fi ou internet."]
	return ["", "On cherche les autres joueurs de la ville… Un petit instant."]


func open_shop(h: String) -> void:
	if prizes(h).is_empty() or main.panel != null or main._busy:
		return
	var m: Dictionary = mine()[h]
	var p := PointsPanel.new(shelf(h)[0], prizes(h), shelf(h)[1], "etoile")
	p.word = "Payé en %s" % shelf(h)[1]
	p.purse = func() -> int: return int(m.pts)
	p.pay = func(n: int) -> bool:
		if int(m.pts) < n:
			return false
		m.pts = int(m.pts) - n
		return true
	p.bought.connect(func(_id: String) -> void:
		Jeu.stat("achats_defis")
		main.save())
	main._open_panel(p)


# --- attendre les autres --------------------------------------------------------------------------------------------------------------------------

func offer(from := 0, h := "") -> Dictionary:
	## Une partie que l'on peut encore rejoindre : celle de ce joueur, ou la première venue, celle d'un ami d'abord. « h » : dans cette maison.
	var now := Time.get_ticks_msec()
	var best := {}
	for id: int in _offers.keys():
		var o: Dictionary = _offers[id]
		if now - int(o.vue) > OFFRE or not mates().has(id):
			_offers.erase(id)
		elif (from == 0 or id == from) and (h == "" or JEUX[o.g].lieu == h) and (o.eq as Array).size() < int(JEUX[o.g].max):
			if best.is_empty() or _dear(id) and not _dear(best.id) or _dear(id) == _dear(best.id) and id < int(best.id):
				best = o
	return best


func _sign_of(id: int) -> String:
	return String(mates().get(id, {}).get("signe", ""))


func _dear(id: int) -> bool:
	## Un ami de ma partie privée, croisé en ville.
	return main.share.calls.knows(_sign_of(id))


func _titled(d: Dictionary) -> Dictionary:
	d["titre"] = JEUX[d.g].nom if d.g != "manoir" else "Le manoir, %s" % NUITS[clampi(d.r, 0, 1)].to_lower()
	if d.g in SEULS:
		d["titre"] = "%s, %s" % [JEUX[d.g].nom, String(ENTREES[d.g][0 if int(d.r) == 0 else 2]).to_lower()]
	if not Jeu.in_town():
		d["attend"] = "On prévient tes amis. Touche « C'est parti ! » quand tout le monde est là."
		return d
	d["attend"] = "Invite tes amis, ou pars quand tu veux%s. Les joueurs de la ville sont prévenus." % (" : des habitants complètent" if d.g != "manoir" else "")
	return d


func _open_room(g: String, r: int) -> void:
	step = "attente"
	room = _titled({"g": g, "r": r, "chef": me(), "eq": [me()]})
	_show_wait()


func join_soon(from := 0) -> void:
	## Depuis le grand panneau : on le referme, puis on rejoint.
	await get_tree().process_frame
	if step == "" and not main._busy:
		_join(from)


func all_offers() -> Array:
	## Toutes les parties ouvertes par d'autres, une par joueur qui attend.
	return _offers.keys().map(func(id: int) -> Dictionary: return offer(id)).filter(func(o: Dictionary) -> bool: return not o.is_empty())


func _join(from := 0) -> void:
	_drop_invite()
	var o := offer(from)
	if o.is_empty():
		main.hud.toast("Cette partie vient de commencer sans toi", Style.icon("amis"))
		return
	from = int(o.id)
	var where: String = JEUX[o.g].lieu
	tell({"e": "arrive", "a": from})     # il voit que l'on arrive, et il nous attend
	if house() != where:
		if main.inside:                  # d'un magasin, on ressort d'abord : après la partie, on se retrouvera devant sa porte
			await main._go_out("")
		await main._go_in(where)
	# la maison peut mettre plusieurs secondes à s'ouvrir : on attend qu'il redise que sa partie est ouverte
	var late := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < late and (main._busy or offer(from).is_empty()):
		await main.get_tree().process_frame
	o = offer(from)
	if house() != where or step != "":
		return
	if o.is_empty():
		main.hud.toast("%s a commencé sans toi" % _name(from) if mates().has(from) else "La partie n'est plus ouverte", Style.icon("amis"))
		return
	_sit(o)


func _sit(o: Dictionary) -> void:
	## On prend place dans la partie d'un autre.
	step = "attente"
	room = _titled({"g": o.g, "r": o.r, "chef": o.id, "eq": o.eq})
	_silent = 0.0
	_show_wait()


func _twin(from: int) -> void:
	## Deux amis ont ouvert une partie en même temps, dans la même maison : chacun attendait l'autre, et personne ne partait. Le dernier
	## arrivé en ville rejoint le premier. S'ils n'ont pas choisi le même jeu, le panneau propose de le rejoindre.
	var o := offer(from, JEUX[room.g].lieu)
	if o.is_empty() or o.g != room.g:
		return
	var since: int = room.get_or_add("deux", Time.get_ticks_msec())
	if from < me() or Time.get_ticks_msec() - since > 5000:      # un jeu d'une version d'avant ne sait pas nous rejoindre : on y va
		_swap(from)
		main.hud.toast("%s avait ouvert la même partie : vous voilà ensemble" % _name(from), Style.icon("amis"))


func _swap(from: int) -> void:
	## On laisse sa propre partie pour celle d'un autre.
	var o := offer(from)
	if step != "attente" or o.is_empty():
		return
	tell({"e": "part"})
	_end_wait()
	_sit(o)


# --- inviter, être invité ----------------------------------------------------------------------------------------------------------------------------

func _people() -> Array:
	## Ceux que l'on peut inviter : d'abord les amis de la partie privée, où qu'ils soient, puis les autres joueurs de la ville.
	## [{signe, id, fil, nom, ou, ami, etat}]
	var calls := main.share.calls
	var seen := {}
	var out := []
	var now := Time.get_ticks_msec()
	var put := func(x: Dictionary) -> void:
		var s: Array = _sent.get(x.signe, ["", 0])
		x["etat"] = s[0] if now < int(s[1]) else String(x.get("etat", ""))
		out.append(x)
	if not Jeu.in_town():
		for id: int in mates():
			if id not in room.eq and mates()[id].has("noeud"):
				put.call({"signe": "n%d" % id, "id": id, "fil": false, "nom": _name(id), "ou": "ici", "ami": true})
		return out.slice(0, 6)
	for id: int in main.share.town.others():
		seen[_sign_of(id)] = true
		if id not in room.eq:
			put.call({"signe": _sign_of(id), "id": id, "fil": false, "nom": _name(id), "ou": "ville", "ami": _dear(id)})
	for id: int in calls.online():
		var f: Dictionary = calls.friends[id]
		if not seen.has(f.signe):
			put.call({"signe": f.signe, "id": id, "fil": true, "nom": f.nom, "ou": f.ou, "ami": true, "etat": "" if int(f.sig) == Protocole.common() else "version"})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.ami and not b.ami)
	return out.slice(0, 6)


func invite(sign_: String) -> void:
	if step != "attente" or room.chef != me():
		return
	for x: Dictionary in _people():
		if x.signe == sign_ and x.etat in ["", "non"]:
			var d := {"e": "invite", "g": room.g, "r": room.r}
			if x.fil:
				main.share.calls.say(x.id, d.merged({"ou": main.share.web.ville}))
			else:
				tell(d.merged({"a": x.id}))
			_sent[sign_] = ["invite", Time.get_ticks_msec() + 25000]
			Son.play("message", -8.0)
			_show_t = 0.0
			return


func called(from: int, f: Dictionary, d: Dictionary, far: bool) -> void:
	## Un mot pour moi seul, venu de la ville ou du fil des amis (voir Appels) : une invitation, ou la réponse à la mienne.
	var now := Time.get_ticks_msec()
	var e := Protocole.text(d.get("e"), 12)
	match e:
		"invite":
			var g := Protocole.text(d.get("g"), 12)
			if not JEUX.has(g) or int(JEUX[g].max) < 2:
				return
			var c := {"id": from, "fil": far, "nom": String(f.nom), "signe": String(f.get("signe", "")), "g": g, "r": Protocole.num(d.get("r"), 0, 2), "ville": Protocole.text(d.get("ou"), 16), "fin": now + 90000}
			if step in ["entree", "jeu", "fin"] or not _way.is_empty():
				_reply(c, "non")
			elif _call.is_empty() or _call.signe == c.signe:
				_call = c
				Son.play("message", -5.0)
				Settings.vibrate(25)
		"arrive", "non":
			_sent[String(f.get("signe", "")) if Jeu.in_town() or far else "n%d" % from] = [e, now + (60000 if e == "arrive" else 9000)]
			_show_t = 0.0
			if step == "attente":
				Son.play("message" if e == "arrive" else "refus", -8.0)


func _reply(c: Dictionary, e: String) -> void:
	if c.fil:
		main.share.calls.say(c.id, {"e": e})
	else:
		tell({"e": e, "a": c.id})


func _what(g: String) -> String:
	return "%s, à l'arène" % JEUX[g].nom if g.begins_with("boxe") else ("%s, au stade" % JEUX[g].nom if g == "foot" else String(JEUX[g].nom))


func _answer_frame() -> void:
	## L'invitation attend que l'on soit disponible : elle ne se met jamais devant une course, un dialogue ou un panneau.
	if _call.is_empty():
		if is_instance_valid(_ring):
			_ring.queue_free()
		_ring = null
		return
	var free := step in ["", "attente"] and _way.is_empty() and main.recess.step in ["", "attente"] and main.mode == Main.Mode.JEU and main.panel == null and not main._busy and main.jobs.step == "" and not main.at_play()
	if is_instance_valid(_ring):
		_ring.visible = free
		return
	if Time.get_ticks_msec() > int(_call.fin):
		_call = {}
		return
	if not free:
		return
	if _call.g not in SEULS and not Jeu.in_town() and main.data.id() != "":
		if not _call.has("dit"):
			_call["dit"] = true
			_call.fin = Time.get_ticks_msec() + 240000
			main.hud.toast("%s t'attend à Belle-Étoile. Rentre sur ton île pour y aller" % _call.nom, Style.icon("amis"))
		return
	if _call.g not in SEULS and not Jeu.in_town() and not Ville.reachable():
		main.hud.toast("%s t'invite à Belle-Étoile, mais le paquebot n'embarque qu'au niveau %d" % [_call.nom, Ville.open_level()], Style.icon("amis"))
		_reply(_call, "non")
		_call = {}
		return
	_drop_invite()
	_ring = InviteRecre.new(_call.nom, _what(_call.g), JEUX[_call.g].icone, true)
	_ring.answered.connect(func(yes: bool) -> void:
		var c := _call
		_call = {}
		if is_instance_valid(_ring):
			_ring.queue_free()
		_ring = null
		if c.is_empty():
			return
		if yes:
			_accept(c)
		else:
			_reply(c, "non"))
	main.layer.add_child(_ring)
	main.layer.move_child(_ring, main.hud.get_index() + 1)


func _accept(c: Dictionary) -> void:
	## On y va : du magasin d'à côté, ou de son île, tout droit. Puis on prend place dans la partie de celui qui nous attend.
	if step == "attente":
		_leave_room()
	if main.recess.step == "attente":
		main.recess._leave_room()
	_way = c
	_reply(c, "arrive")
	_said_offer.clear()
	if c.g in SEULS:
		var t := Time.get_ticks_msec() + 9000
		while offer(c.id).is_empty() and Time.get_ticks_msec() < t:
			await main.get_tree().process_frame
		_way = {}
		if step == "":
			await _join(c.id)
		return
	if not Jeu.in_town() and not await main.city.rush(c.ville, "%s t'attend %s…" % [c.nom, "à Belle-Étoile" if Maisons.has(JEUX[c.g].lieu) else ("à l'arène" if c.g != "manoir" else "au manoir")]):
		_way = {}
		main.hud.toast("Pas moyen de partir en ville maintenant", Style.icon("ancre"))
		return
	var late := Time.get_ticks_msec() + PATIENCE
	var id := _host_of(c.signe)
	while id == 0 and Time.get_ticks_msec() < late and Jeu.in_town():
		await main.get_tree().process_frame
		id = _host_of(c.signe)
	_way = {}
	if id == 0 or step != "":
		if step == "" and Jeu.in_town():
			main.hud.toast("%s n'attend plus de joueurs" % c.nom, Style.icon("amis"))
		return
	await _join(id)


func _host_of(sign_: String) -> int:
	for id: int in _offers.keys():
		if sign_ != "" and _sign_of(id) == sign_ and not offer(id).is_empty():
			return id
	return 0


func _show_wait() -> void:
	_tell = 0.0
	if _wait_ui == null:
		_wait_ui = AttenteRecre.new()
		_wait_ui.leave.connect(_leave_room)
		_wait_ui.start.connect(_start_room)
		_wait_ui.invited.connect(invite)
		_wait_ui.swapped.connect(_swap)
		main.layer.add_child(_wait_ui)
		main.layer.move_child(_wait_ui, main.hud.get_index() + 1)
	_wait_ui.show_room(room, room.chef == me(), room.eq.map(_name))
	_show_t = 0.0


func _list_people() -> void:
	## Qui est là, qui arrive, qui l'on peut encore appeler.
	if not is_instance_valid(_wait_ui) or room.chef != me():
		return
	var other := {}
	if room.eq.size() == 1:
		other = offer(0, JEUX[room.g].lieu)
	_wait_ui.show_people(_people() if room.eq.size() < int(JEUX[room.g].max) else [], [] if other.is_empty() or other.g == room.g else [other.id, "%s : %s" % [_name(other.id), JEUX[other.g].nom]])


func _name(id: int) -> String:
	return Jeu.state.name if id == me() else String(mates().get(id, {}).get("nom", "?"))


func _leave_room() -> void:
	if step != "attente":
		return
	tell({"e": "part"})
	_end_wait()


func _end_wait() -> void:
	step = ""
	room = {}
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null


func _start_room() -> void:
	if step != "attente" or room.chef != me() or main._busy or main.mode != Main.Mode.JEU:
		return
	await begin(room.g, room.r, room.eq)


func _wait_turn(delta: float) -> void:
	_tell -= delta
	if house() != JEUX[room.g].lieu or not friends_here() and not Jeu.in_town():
		_leave_room()
		if not friends_here():
			main.hud.toast("Ton ami est reparti", Style.icon("amis"))
		return
	_show_t -= delta
	if _show_t <= 0.0:
		_show_t = 0.6
		_list_people()
	if room.chef == me():
		if _tell <= 0.0:
			_tell = DIT
			tell({"e": "ouvert", "g": room.g, "r": room.r, "eq": room.eq})
		return
	_silent += delta
	if _tell <= 0.0:
		_tell = DIT
		tell({"e": "viens", "a": room.chef})
	if _silent > 6.0:
		main.hud.toast("La partie n'est plus ouverte", Style.icon("amis"))
		_end_wait()


func _spread(from: int, g: String) -> void:
	## Quelqu'un cherche des joueurs : tous ceux qui sont en ville l'apprennent.
	if not _call.is_empty() or is_instance_valid(_choice):
		return                           # une invitation pour moi seul passe avant ; et le panneau ouvert, lui, propose déjà « Rejoindre »
	Son.play("message", -7.0)
	var what := _what(g)
	if not _free():
		_said_offer[from] = Time.get_ticks_msec() + 25000
		main.hud.toast("%s cherche des joueurs : %s" % [_name(from), what], Style.icon(JEUX[g].icone))
		return
	_said_offer[from] = Time.get_ticks_msec() + 90000
	_drop_invite()
	_invite = InviteRecre.new(_name(from), what, JEUX[g].icone)
	_invite.answered.connect(func(yes: bool) -> void:
		_drop_invite()
		if yes:
			_join(from))
	main.layer.add_child(_invite)
	main.layer.move_child(_invite, main.hud.get_index() + 1)


func _free() -> bool:
	return step == "" and main.recess.step == "" and main.mode == Main.Mode.JEU and main.panel == null and not main._busy and (not main.inside or house() != "" or not Jeu.in_town()) and not main.at_play() and main.band.step == "" and main.jobs.step == ""


func _drop_invite() -> void:
	if is_instance_valid(_invite):
		_invite.queue_free()
	_invite = null


# --- jouer -----------------------------------------------------------------------------------------------------------------------------------------

func begin(g: String, r: int, eq: Array = []) -> void:
	if step not in ["", "attente"] or main._busy or house() != JEUX[g].lieu:
		return
	_sent.clear()
	eq = eq.duplicate() if not eq.is_empty() else [me()]
	var d := {"k": g, "r": r, "eq": eq, "gr": randi() % 100000}
	if g.begins_with("boxe"):
		var camps := {}
		for k in eq.size():
			camps[eq[k]] = k if g == "boxe1" else k / 2
		d["camps"] = camps
		d["qui"] = players(4)
	elif g in ["foot", "colosse", "palet"]:
		# à deux ou trois amis, on est dans la même équipe ; à partir de quatre, on se partage
		var camps := {}
		for k in eq.size():
			camps[eq[k]] = 0 if eq.size() <= 3 or g == "colosse" else k % 2
		d["camps"] = camps
		d["qui"] = players(6)
	elif g == "labyrinthe":
		d["jour"] = Plaisirs.today()
	elif Maisons.has(JEUX[g].lieu):
		d["qui"] = players(maxi(0, int(JEUX[g].monde) - eq.size()))
	if eq.size() > 1:
		tell({"e": "pars", "d": d})
	await _run(d)


func _run(d: Dictionary) -> void:
	seat = int(d.eq[0]) if d.eq.size() == 1 else me()
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null
	room = {}
	var here := place()
	step = "entree"
	main.close_windows()
	main.news.clear()
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.stop_path()
	main.player.locked = false
	main.hud.set_visible_hud(false)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.32)
	if step != "entree" or place() != here:
		_clear()
		return
	if main.player.sitting:
		main.player.stand_up()
	d["mene"] = d.eq[0] == me()
	var n: PartieRecre = Maisons.make(d.k) if Maisons.has(JEUX[d.k].lieu) else Labyrinthe.new() if d.k == "labyrinthe" else CourseMousse.new() if d.k == "parcours" else (Boxe.new() if String(d.k).begins_with("boxe") else Foot.new() if d.k == "foot" else Colosse.new() if d.k == "colosse" else (DonjonMarin.new() if d.k == "temple" else (DonjonCime.new() if d.k in SEULS else Donjon.new())))
	game = n
	main.layer.add_child(n)
	main.layer.move_child(n, main.hud.get_index() + 1)
	n.feast = Jeu.in_town() and Maisons.feast(JEUX[d.k].lieu)
	n.setup(self, d)
	var at := n.start_at()
	main.player.teleport(at[0], at[1])
	main.cam.pilot = n.camera
	main.drive = n.drive
	await main._frames(2)
	await main.voile.open(0.4)
	for k in [3, 2, 1]:
		if step != "entree":
			return
		n.say(str(k), 0.62, PartieRecre.SOLEIL)
		Son.play("tic", -3.0)
		await main._wait(0.62)
	if step != "entree":
		return
	Son.play("depart" if d.k == "parcours" else "gong", -3.0)
	step = "jeu"
	Clock.running = true
	n.go()
	await n.ended
	if step == "jeu" and game == n:
		await _over(n)


func _process(delta: float) -> void:
	if main == null:
		return
	if is_instance_valid(_invite):
		if step != "" or offer().is_empty():
			_drop_invite()
		else:
			_invite.visible = main.mode == Main.Mode.JEU and main.panel == null
	_answer_frame()
	if is_instance_valid(_choice) and house() != "":
		var l := _together(house())
		_choice.together(l[0], l[1])     # un ami arrive en ville pendant que l'on choisit : le bouton apparaît
	if step == "attente":
		_wait_turn(delta)


func ask_quit() -> void:
	if step != "jeu" or _asked or game == null or not game.running:
		return
	_asked = true
	var n := game
	n.hold(true)
	var q := Question.new("Arrêter ici ?", n.quit_text(), "Arrêter", "Continuer")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main.layer.add_child(q)
	main.panel = q
	await q.closed
	main.panel = null
	_asked = false
	if game != n or step != "jeu":
		return
	if not said.ok:
		n.hold(false)
		return
	if not n.alone():
		tell({"e": "part"})
	if n.keeps():
		n.over()                         # au manoir, les points déjà gagnés restent
	else:
		await _home()


# --- la fin ------------------------------------------------------------------------------------------------------------------------------------------

func _over(n: PartieRecre) -> void:
	step = "fin"
	if n is DonjonMarin and (n as DonjonMarin).failed:
		await _shut_out(n)
		return
	var res := n.result()
	n.finish_scene(res)
	Son.play("bravo" if res.gagne else "gong", -3.0)
	await main._wait(2.0)
	if step != "fin":
		return
	var card := _score(n, res)
	var g := n.kind
	var r := n.rank
	var eq := n.crew.duplicate()
	n.visible = false
	var p := ConcertPanel.new(card)
	var next := {"encore": false}
	p.again.connect(func() -> void: next.encore = true)
	main.layer.add_child(p)
	main.panel = p
	await p.closed
	main.panel = null
	main.save()
	if step != "fin":
		return
	await _home()
	if Maisons.has(JEUX[g].lieu) and Passeport.reward(main):
		return
	if g == "temple" and main.abyss.waiting():
		main.abyss.meet_octopus()        # le petit poulpe attend devant le coffre : on fait connaissance avant de rejouer
		return
	if g in ["forge", "glacier"] and main.cimes.waiting(g):
		main.cimes.meet(g)               # et de même pour le dragon de feu et le yéti
		return
	if next.encore and step == "" and house() == JEUX[g].lieu:
		if eq.size() < 2:
			await begin(g, r)
		elif eq[0] == me():
			_open_room(g, r)
		else:
			_said_offer.erase(eq[0])
			await main._wait(1.6)
			if step == "" and not offer(eq[0]).is_empty():
				_join(eq[0])


func _shut_out(n: DonjonMarin) -> void:
	## Trop de chutes dans le donjon sous l'eau : il se referme. On se retrouve devant sa grande porte, et un message le dit.
	var g := n.kind
	var r := n.rank
	var coins := int((main.abyss.reward(n, true) if g == "temple" else main.cimes.reward(n, true)).piecettes)      # ce que l'on a ramassé en chemin est à nous ; la visite ne compte pas
	main.save()
	var d := (place() as LieuTemple).door_at(0)
	await _home(Vector2(Interieur.ORIGIN.x + d.x, Interieur.ORIGIN.z + d.y + 1.6))
	if step != "" or place() == null:
		return
	main.player.avatar.set_expression("pensif", 3.0)
	var word := "Trois chutes : le donjon s'est refermé. On repart de la première salle. Tu gardes tes %d piécettes." % coins if coins > 0 else "Trois chutes : le donjon s'est refermé. On repart de la première salle."
	var q := Question.new("Il faut recommencer", word, "Recommencer", "Plus tard")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main._open_panel(q)
	await q.closed
	if not said.ok:
		return
	await get_tree().process_frame
	if step == "" and house() == JEUX[g].lieu:
		await begin(g, r)


func _score(n: PartieRecre, res: Dictionary) -> Dictionary:
	var h: String = JEUX[n.kind].lieu
	var m: Dictionary = mine()[h]
	var nth := today(h)
	var l: Array = res.lignes
	var out := {"nom": title(h), "etoiles": int(res.etoiles), "record": false, "part": 1.0, "piecettes": 0, "lignes": l, "non": "Terminer", "mot": "", "gros": res.mot}
	var tired := nth > paid(h)
	if h == "parcours":
		if not res.gagne:
			return out
		var pay: float = float(CourseMousse.PAIE[n.rank]) * float([1.0, 1.0, 1.25, 1.5][int(res.etoiles)])
		var had := CourseMousse.best(n.rank)
		if tired:
			pay *= 0.35
			l.append(["chrono", "Déjà %d courses aujourd'hui : on court pour le plaisir" % int(PLEINS[h])])
		if had <= 0.0:
			pay += CourseMousse.PAIE[n.rank] * 1.5
			l.append(["cadeau", "Première arrivée : +%d piécettes" % roundi(CourseMousse.PAIE[n.rank] * 1.5)])
		if had <= 0.0 or n.t < had:
			m.temps[str(n.rank)] = snappedf(n.t, 0.1)
			out.record = had > 0.0
		var c := n as CourseMousse
		l.append(["sauter", "Aucune chute, bravo !" if c.falls == 0 else "%d plongeon%s dans la mousse" % [c.falls, "s" if c.falls > 1 else ""]])
		m.finis = int(m.finis) + 1
		out.piecettes = roundi(pay)
		Jeu.earn(roundi(pay))
		Jeu.stat("parcours")
		Jeu.stat("parcours_%d" % n.rank)
		Jeu.gain(Jeu.share(0.004 + 0.002 * n.rank, 2))
		(place() as LieuParcours).refresh_board()
		return out
	if h == "labyrinthe":
		_score_maze(n as Labyrinthe, res, m, l, out, tired)
		return out
	if h in SEULS:
		m.visites = int(m.visites) + 1
		var got: Dictionary = main.abyss.reward(n, tired) if h == "temple" else main.cimes.reward(n, tired)
		m.vaincus = int(m.vaincus) + (1 if res.gagne else 0)
		l.append_array(got.lignes)
		out.piecettes = int(got.piecettes)
		return out
	if Maisons.has(h) and not Maisons.INFO[h].has("prix"):
		Maisons.scored(n, res, m, l)     # au studio, on ne gagne pas de points : on garde des souvenirs
		if not n.alone():
			Jeu.stat("defis_amis")
		return out
	var pts := float(res.points)
	if tired:
		pts *= 0.35
		l.append(["chrono", "Beaucoup de parties aujourd'hui : on joue pour le plaisir"])
	if pts > 0.0 and (n.feast or Maisons.feast(h)):      # commencée ou finie à la bonne heure : une partie à cheval compte aussi
		pts *= 2.0
		l.append(["eclat", "La maison de l'heure : points doublés !"])
	m.pts = int(m.pts) + roundi(pts)
	out["points"] = true
	out.piecettes = roundi(pts)
	l.append(["sac_dos", "Tu as maintenant %d %s" % [int(m.pts), shelf(h)[1]]])
	if Maisons.has(h):
		Maisons.scored(n, res, m, l)
	elif h == "stade":
		m.joues = int(m.joues) + 1
		if n is Colosse:
			Jeu.stat("combats_colosse")
			if res.gagne:
				m.colosses = int(m.colosses) + 1
				Jeu.stat("colosses")
				if int(m.colosses) == 1:
					Jeu.add_stock("statue_colosse", 1)
					l.append(["cadeau", "Ta première victoire : un petit Colosse à poser chez toi !"])
			Jeu.gain(Jeu.share(0.006 + (0.014 if res.gagne else 0.0), 3))
		else:
			m.gagnes = int(m.gagnes) + (1 if res.gagne else 0)
			Jeu.stat("matchs")
			if res.gagne:
				Jeu.stat("matchs_gagnes")
				if BallonOr.give():
					l.append(["cadeau", "Cinquante matchs gagnés : le Ballon d'or est à toi !"])
					main.golden.announce.call_deferred()
				elif not BallonOr.owned():
					l.append(BallonOr.line())
			if int((n as Foot).mine().but) > 0:
				Jeu.stat("buts", int((n as Foot).mine().but))
			Jeu.gain(Jeu.share(0.004 + (0.004 if res.gagne else 0.0), 2))
	elif h == "arene":
		m.joues = int(m.joues) + 1
		m.gagnes = int(m.gagnes) + (1 if res.gagne else 0)
		Jeu.stat("combats")
		if res.gagne:
			Jeu.stat("combats_gagnes")
		Jeu.gain(Jeu.share(0.003 + (0.003 if res.gagne else 0.0), 2))
	else:
		m.visites = int(m.visites) + 1
		m.vaincus = int(m.vaincus) + (1 if res.gagne else 0)
		out.record = roundi(pts) > int(m.record) and int(m.record) > 0
		m.record = maxi(int(m.record), roundi(pts))
		Jeu.stat("manoirs")
		if res.gagne:
			Jeu.stat("barons")
		Jeu.gain(Jeu.share(0.006 + (0.010 if res.gagne else 0.0), 3))
	if not n.alone():
		Jeu.stat("defis_amis")
	return out


static func labyrinth_done(r: int) -> bool:
	## Ce jardin-là est-il déjà trouvé aujourd'hui ?
	return mine().labyrinthe.du_jour.get(str(r), "") == Plaisirs.today()


func _score_maze(n: Labyrinthe, res: Dictionary, m: Dictionary, l: Array, out: Dictionary, tired: bool) -> void:
	## Le labyrinthe paie en piécettes : la cloche, les étoiles d'or, et un beau supplément la première fois de la journée.
	m.joues = int(m.joues) + 1
	var pay := float(n.got.size() * Labyrinthe.ETOILE)
	if res.gagne:
		var r := str(n.rank)
		pay += float(Labyrinthe.PAIE[n.rank]) * (0.35 if tired else 1.0) * float([1.0, 1.0, 1.2, 1.5][int(res.etoiles)])
		if not labyrinth_done(n.rank):
			m.du_jour[r] = Plaisirs.today()
			pay += Labyrinthe.PREMIER[n.rank]
			l.append(["cadeau", "Première fois aujourd'hui : +%d piécettes" % Labyrinthe.PREMIER[n.rank]])
		elif tired:
			l.append(["chrono", "Beaucoup de parties aujourd'hui : on joue pour le plaisir"])
		var had := float(m.temps.get(r, 0.0))
		if float(res.temps) > 0.0 and (had <= 0.0 or float(res.temps) < had):
			m.temps[r] = snappedf(float(res.temps), 0.1)
			out.record = had > 0.0
		m.finis = int(m.finis) + 1
		while int(m.get("cadeaux", 0)) < HAIES.size() and int(m.finis) >= int(HAIES[int(m.get("cadeaux", 0))][0]):
			var id: String = HAIES[int(m.get("cadeaux", 0))][1]
			m["cadeaux"] = int(m.get("cadeaux", 0)) + 1
			Jeu.add_item(id, 1, true)
			l.append(["cadeau", "Cadeau de Romarin : %s" % Db.items[id].nom])
		Jeu.stat("labyrinthes")
		Jeu.stat("labyrinthe_%d" % n.rank)
		Jeu.gain(Jeu.share(0.006 + 0.003 * n.rank, 3))
	if not n.alone():
		pay *= 1.25
		l.append(["amis", "Entre amis : un quart de plus"])
		Jeu.stat("defis_amis")
	out.piecettes = roundi(pay)
	Jeu.earn(roundi(pay))
	if place() is LieuLabyrinthe:
		(place() as LieuLabyrinthe).refresh_board()


func _home(at := Vector2.INF) -> void:
	## Retour à l'accueil, près du comptoir, ou à l'endroit demandé.
	step = "sortie"
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.32)
	if step != "sortie":
		return
	_clear()
	var here := place()
	if here == null:
		await main.voile.open(0.3)
		return
	main._busy = true
	var P := Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	if at != Vector2.INF:
		main.player.teleport(here.walk.free_spot(at), Vector2(0, -1))
	else:
		main.player.teleport(here.walk.free_spot(here.door - Vector2(0, 1.2)) if here.door.distance_to(P) < 40.0 else here.door, Vector2(0, -1))
	here.frame(main.cam)
	main.cam.snap()
	await main._frames(2)
	await main.voile.open(0.4)
	main._busy = false
	main.hud.set_visible_hud(true)
	main._start_controls()
	main.refresh_action()


func _clear() -> void:
	step = ""
	seat = 0
	room = {}
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null
	if is_instance_valid(game):
		game.get_parent().remove_child(game)      # il range ses objets tout de suite, pas à l'image suivante
		game.queue_free()
	game = null
	main.cam.pilot = Callable()
	main.drive = Callable()
	main.player.locked = false
	main.player.aloft = false
	main.player.floored = false
	main.player.avatar.visible = true
	main._busy = false


# --- à plusieurs ----------------------------------------------------------------------------------------------------------------------------------------

func tell(d: Dictionary) -> void:
	main.share.live_say(d.merged({"m": "defi"}))


func hears(from: int, d: Dictionary) -> void:
	## Un mot d'un autre joueur de la ville. Rien n'est cru sur parole.
	if not mates().has(from):
		return
	match Protocole.text(d.get("e"), 12):
		"ouvert":
			var g := Protocole.text(d.get("g"), 12)
			if g not in SEULS and not Jeu.in_town():
				return
			var eq := Protocole.list(d.get("eq"), 12).filter(func(x: Variant) -> bool: return x is int)
			if not JEUX.has(g) or int(JEUX[g].max) < 2 or from not in eq:
				return
			var o := {"id": from, "g": g, "r": Protocole.num(d.get("r"), 0, 2), "eq": eq, "vue": Time.get_ticks_msec()}
			_offers[from] = o
			if step == "attente" and room.chef == from:
				_silent = 0.0
				if g == room.g:
					var same: bool = room.eq == eq and int(room.r) == int(o.r)
					room.r = o.r
					room.eq = eq
					if not same:
						_show_wait()
			elif step == "attente" and room.chef == me() and room.eq.size() == 1:
				_twin(from)
			elif step == "" and _way.is_empty() and Time.get_ticks_msec() > int(_said_offer.get(from, 0)):
				_spread(from, g)
		"invite", "arrive", "non":
			if Protocole.num(d.get("a"), 0, 1 << 30) == me():
				called(from, mates()[from], d, false)
		"viens":
			if step == "attente" and room.chef == me() and Protocole.num(d.get("a"), 0, 1 << 30) == me() and from not in room.eq and room.eq.size() < int(JEUX[room.g].max):
				room.eq.append(from)
				_sent.erase(_sign_of(from))
				_tell = 0.0
				Son.play("message", -6.0)
				_show_wait()
		"part":
			_gone(from)
		"pars":
			_said_offer.erase(from)      # sa partie commence : la prochaine qu'il ouvrira sera une nouvelle invitation
			var o := checked(from, me(), Protocole.dict(d.get("d")))
			_offers.erase(from)
			if step == "attente" and room.chef == from:
				if not o.is_empty() and not main._busy and house() == JEUX[o.k].lieu:
					_run(o)
				else:
					_end_wait()
		_:
			if game and step in ["entree", "jeu", "fin"] and from in game.crew:
				game.hears(from, d)


static func checked(from: int, mine_: int, d: Dictionary) -> Dictionary:
	## La partie qu'annonce celui qui mène, remise au propre. Vide si quelque chose ne va pas.
	var g := Protocole.text(d.get("k"), 12)
	var eq := Protocole.list(d.get("eq"), 12).filter(func(x: Variant) -> bool: return x is int)
	if not JEUX.has(g) or eq.size() < 2 or eq.size() > int(JEUX[g].max) or eq[0] != from or mine_ not in eq:
		return {}
	var o := {"k": g, "r": Protocole.num(d.get("r"), 0, 2), "eq": eq, "gr": Protocole.num(d.get("gr"), 0, 100000)}
	if g.begins_with("boxe") or g in ["foot", "colosse", "palet"]:
		var camps := {}
		var given := Protocole.dict(d.get("camps"))
		for id: int in eq:
			camps[id] = Protocole.num(given.get(id), 0, 1)
		var who := Protocole.list(d.get("qui"), 6).filter(func(w: Variant) -> bool: return w is String and Citadins.townie(w))
		if who.size() < 4:
			return {}
		o.merge({"camps": camps, "qui": who})
	elif Maisons.has(JEUX[g].lieu):
		o["qui"] = Protocole.list(d.get("qui"), 12).filter(func(w: Variant) -> bool: return w is String and Citadins.townie(w))
	elif g == "labyrinthe":
		# le jour de celui qui mène : d'un pays à l'autre, il peut être déjà demain
		var day := Protocole.text(d.get("jour"), 10)
		if not day.is_valid_filename() or day.length() != 10 or absf(Time.get_unix_time_from_datetime_string(day) - Time.get_unix_time_from_datetime_string(Plaisirs.today())) > 90000.0:
			return {}
		o["jour"] = day
	return o


func _gone(id: int) -> void:
	_said_offer.erase(id)
	_offers.erase(id)
	if step == "attente":
		if room.chef == id:
			main.hud.toast("La partie n'est plus ouverte", Style.icon("amis"))
			_end_wait()
		elif id in room.eq:
			room.eq.erase(id)
			_show_wait()
	elif game and step in ["entree", "jeu"] and id in game.crew:
		var chief: bool = game.crew[0] == id
		var n := _name(id)
		game.left_by(id)
		if chief and not game.boss:
			if step == "jeu" and relay(game, n):
				return
			main.hud.toast("%s est parti : la partie s'arrête" % n, Style.icon("amis"))
			if game.keeps() and step == "jeu":
				game.over()
			else:
				_home()
		else:
			game.say("%s est parti" % n, 2.0, Color("#ffe08a"))


func drop(id: int) -> void:
	## Ce joueur a quitté la ville.
	_gone(id)


func leave() -> void:
	## Plus de liaison.
	_offers.clear()
	_said_offer = {}
	_sent.clear()
	if not _call.is_empty() and not _call.fil:
		_call = {}
	_drop_invite()
	if step == "attente":
		_end_wait()
	elif game and not game.alone() and step in ["entree", "jeu"]:
		for id: int in game.crew.duplicate():
			if id != me():
				if game.boss:
					game.left_by(id)
		if not game.boss:
			if game.keeps() and step == "jeu":
				game.over()
			else:
				_home()
