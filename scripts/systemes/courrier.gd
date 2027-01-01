class_name Courrier
extends Systeme
## Boîte aux lettres : mots des habitants, annonces de fêtes, cartes d'anniversaire, lettres des amis.

const MAX := 60
const CADEAUX := {
	"aubin": {"2": ["poussiere_etoile", 1], "4": ["lampe_lune", 1], "6": ["perle_reve", 1]}, "grisou": {"2": ["confiture", 1], "4": ["peluche", 1], "6": ["cerf_volant", 1]},
	"brume": {"2": ["graine_fraise", 3], "4": ["pousse_cerisier", 1], "6": ["bonsai", 1]}, "neree": {"2": ["coquillage_nacre", 1], "4": ["p_sole", 1], "6": ["tableau_mer", 1]},
	"kaki": {"2": ["minerai", 3], "4": ["cristal", 1], "6": ["brasero", 1]}, "quasar": {"2": ["f_feuille_fossile", 1], "4": ["f_ambre", 1], "6": ["statue_lune", 1]},
	"honore": {"2": ["tarte_pomme", 1], "4": ["gateau_etoile", 1], "6": ["service_the", 1]}, "boreal": {"2": ["flocon", 3], "4": ["miroir_pied", 1], "6": ["statue_etoile", 1]},
	"clapotine": {"2": ["guirlande", 1], "4": ["bouquet", 1], "6": ["piano", 1]}, "samare": {"2": ["jus_orange", 2], "4": ["compote", 2], "6": ["pouf", 1]},
	"caramel": {"2": ["branche", 5], "4": ["cerf_volant", 1], "6": ["cheval_bascule", 1]}, "praline": {"2": ["cerise", 3], "4": ["boite_musique", 1], "6": ["machine_ecrire", 1]},
	"nimbus": {"2": ["fibre", 6], "4": ["pouf", 1], "6": ["fauteuil_nuage", 1]}, "sorbier": {"2": ["champignon", 3], "4": ["pile_livres", 1], "6": ["gramophone", 1]},
	"colvert": {"2": ["coquillage_eventail", 2], "4": ["terrarium", 1], "6": ["tableau_mer", 1]}, "eucalypte": {"2": ["compote", 1], "4": ["plante_reve", 1], "6": ["lit_japonais", 1]},
	"truffe": {"2": ["bouquet", 1], "4": ["miroir_soleil", 1], "6": ["piano", 1]}, "sirius": {"2": ["poussiere_etoile", 1], "4": ["lampe_lune", 1], "6": ["telescope", 1]},
	"biscotte": {"2": ["pain", 2], "4": ["corbeille_fruits", 1], "6": ["service_the", 1]}, "ventose": {"2": ["minerai", 2], "4": ["tonneau", 1], "6": ["globe", 1]},
	"zephyr": {"2": ["branche", 6], "4": ["argile", 6], "6": ["neon_etoile", 1]}, "pepin": {"2": ["pain", 2], "4": ["pile_livres", 1], "6": ["coffre_tresor", 1]},
	"ondine": {"2": ["coquillage_nacre", 2], "4": ["boite_musique", 1], "6": ["harpe", 1]}, "safran": {"2": ["jus_orange", 2], "4": ["ballon_plage", 1], "6": ["trampoline", 1]},
	"bergamote": {"2": ["cerise", 4], "4": ["lampe_lune", 1], "6": ["boule_facettes", 1]}, "braise": {"2": ["caillou", 8], "4": ["brasero", 1], "6": ["cheminee", 1]},
	# les commerçants de la grande ville : leurs lettres prennent le bateau
	"cannelle": {"2": ["bois", 5], "4": ["coucou", 1], "6": ["fauteuil_club", 1]}, "garance": {"2": ["tissu", 2], "4": ["miroir_soleil", 1], "6": ["paravent", 1]},
	"basile": {"2": ["fibre", 8], "4": ["coquillage_nacre", 2], "6": ["coiffeuse", 1]}, "cumin": {"2": ["pain", 2], "4": ["graine_tomate", 4], "6": ["chaise_luxe", 1]},
	"octave": {"2": ["coquillage_eventail", 2], "4": ["boite_musique", 1], "6": ["guitare", 1]}, "eglantine": {"2": ["graine_tournesol", 3], "4": ["bouquet", 1], "6": ["pousse_cerisier", 1]},
	"pistache": {"2": ["pop_corn", 2], "4": ["distributeur_bonbons", 1], "6": ["flipper", 1]}, "tamaris": {"2": ["chocolat_chaud", 1], "4": ["plante_reve", 1], "6": ["horloge_murale", 1]},
	# ceux d'en haut : leurs lettres descendent toutes seules
	"celestine": {"2": ["coton_nuage", 4], "4": ["tissu", 3], "6": ["mobile_etoiles", 1]}, "aurore": {"2": ["plume_aurore", 2], "4": ["eclat_soleil", 3], "6": ["boite_musique", 1]},
	"lyra": {"2": ["fil_lumiere", 2], "4": ["poussiere_etoile", 1], "6": ["telescope", 1]}, "cendre": {"2": ["eclat_soleil", 2], "4": ["brasero", 1], "6": ["cheminee", 1]},
	"azur": {"2": ["goutte_arc", 2], "4": ["globe", 1], "6": ["service_the", 1]},
	# les deux du bout du monde : leurs lettres arrivent avec Nérée
	"escarbille": {"2": ["pierre_feu", 2], "4": ["lampe_lave", 1], "6": ["statue_salamandre", 1]}, "gresil": {"2": ["plume_neige", 2], "4": ["lampe_aurore", 1], "6": ["bonhomme_eternel", 1]},
}

const LIFT := 1.42                   ## hauteur du logo, juste au-dessus de la boîte

var bubble: Bulle
var _box := ""                       ## numéro de la boîte aux lettres sur l'île


func _setup() -> void:
	bubble = Bulle.new()
	add_child(bubble)


static func deliver(from: String, title: String, text: String, item := "", n := 1) -> void:
	Jeu.state.courrier.push_front({"de": from, "jour": Clock.today(), "titre": title, "texte": text, "objet": item, "n": n, "lu": false})
	# les plus vieilles lettres lues, sans cadeau en attente, laissent la place
	var l: Array = Jeu.state.courrier
	var k := l.size() - 1
	while l.size() > MAX and k > 0:
		if l[k].lu and l[k].objet == "":
			l.remove_at(k)
		k -= 1


static func unread() -> int:
	return Jeu.state.courrier.filter(func(c: Dictionary) -> bool: return not c.lu).size()


static func sender(from: String) -> String:
	if Db.habitants.has(from):
		return Db.habitants[from].nom
	return {"songes": "Les gens des rêves", "ile": "Le bureau des fêtes"}.get(from, from)


const REDIT := [                     ## ce qui a changé de nom depuis : les lettres déjà reçues le disent aussi
	["Une pension pour les marchands", "Une maison pour les marchands"],
	["Les marchands ont enfin une vraie maison : la Pension des Chapeaux,", "Les marchands ont enfin un vrai toit : la Maison des marchands,"],
	["Le soir, si c'est fermé, il y a une cloche à la Pension des Chapeaux. Sonne. Doucement.", "Le soir, quand c'est fermé, c'est fermé : on rentre dormir à la Maison des marchands. Repasse le lendemain, on aura les idées claires."],
]


static func reword() -> void:
	for l: Dictionary in Jeu.state.courrier:
		if String(l.texte).contains("Pension des Chapeaux"):
			for r: Array in REDIT:
				l.titre = String(l.titre).replace(r[0], r[1])
				l.texte = String(l.texte).replace(r[0], r[1])


func load_world() -> void:
	reword()
	if not Jeu.flag("lettre_bienvenue") and Jeu.state.started:
		Jeu.set_flag("lettre_bienvenue")
		deliver("songes", "Bienvenue", Db.dialogues.lettre)
	if Jeu.flag("vraie_heure") and not Jeu.flag("lettre_heure") and Jeu.flag("rencontre_aubin"):
		Jeu.set_flag("lettre_heure")
		deliver("aubin", "À la vraie heure", fill("{nom},\n\nJ'ai réglé la grande horloge sur ta montre. Quand il fait nuit chez toi, il fait nuit ici. Quand c'est l'hiver chez toi, il neige sur l'île.\n\nLes arbres, les rochers, le potager et les animaux n'attendent pas demain : ils se regarnissent toutes les demi-heures, même quand tu n'es pas là. Une sieste dans ton lit, et c'est tout de suite.\n\nUn magasin est fermé ? Il y a une sonnette. Ils font semblant de râler, mais ils adorent ça.\n\nAubin"))
		main.news.push("À la vraie heure", Style.icon("chrono"), [[null, "Jour, nuit, date et saison : tout suit ton téléphone"], [Style.icon("feuille"), "L'île se regarnit toutes les demi-heures"], [Style.icon("lettre"), "Aubin t'explique tout dans une lettre"]], Style.CIEL, 7.0)
	if Jeu.flag("ile_nord") and not Jeu.flag("lettre_nord") and Jeu.flag("rencontre_aubin"):
		Jeu.set_flag("lettre_nord")
		deliver("aubin", "Deux plaines de plus", fill("{nom},\n\nCe matin, je suis allé me baigner au nord. Il n'y avait plus d'eau. Il y avait de l'herbe.\n\nL'île s'est étirée : deux grandes plaines, de chaque côté de la falaise. De quoi bâtir tout ce que tu as en tête. Rien de ce que tu avais posé n'a bougé, j'ai mesuré avec un mètre. Enfin, avec un bâton.\n\nAubin"))
		main.news.push("L'île a grandi !", Style.icon("carte"), [[null, "Deux nouvelles plaines au nord, à gauche et à droite de la falaise"], [Style.icon("construire"), "De la place pour bâtir. Rien de ce qui était là n'a bougé"]])
	if Jeu.flag("ile_large") and not Jeu.flag("lettre_large") and Jeu.flag("rencontre_aubin"):
		Jeu.set_flag("lettre_large")
		deliver("aubin", "Derrière la falaise", fill("{nom},\n\nJe suis allé me promener derrière la falaise. D'habitude, je m'arrête au bout de trois pas, parce qu'il y a la mer. Ce matin, j'ai marché dix minutes.\n\nL'île s'est encore étirée ! Au nord, il y a maintenant une grande prairie, un lac, un petit bois, et du sable tout autour. Il y a aussi plus de terre à l'est et à l'ouest. De quoi bâtir, planter, ou courir sans raison.\n\nRien de ce que tu avais posé n'a bougé. Les îlots, eux, ont reculé un peu. Poliment.\n\nAubin"))
		main.news.push("L'île a encore grandi !", Style.icon("carte"), [[null, "Une grande prairie au nord, derrière la falaise, avec un lac"], [Style.icon("construire"), "Plus de place à l'est et à l'ouest aussi. Rien de ce qui était là n'a bougé"]], Style.MENTHE, 7.0)
	if Jeu.flag("ile_nue") and not Jeu.flag("lettre_nue") and Jeu.flag("rencontre_aubin"):
		Jeu.set_flag("lettre_nue")
		deliver("aubin", "Ton île, de A à Z", fill("{nom},\n\nJ'avais mis des réverbères, des bancs et des bacs à fleurs un peu partout. Trop partout. C'est ton île : c'est à toi de la décorer.\n\nJ'ai tout rangé dans ta réserve. C'est à toi, maintenant. Tu les mets où tu veux, ou tu ne les mets pas.\n\nEt j'ai posé des roulettes sous les bâtiments. Tous. Même la mairie. J'étais dedans. Touche « Construire », puis un bâtiment : il se déplace.\n\nAubin"))
		main.news.push("Ton île, de A à Z", Style.icon("construire"), [[Style.icon("maison"), "Tous les bâtiments se déplacent, les magasins aussi"], [Style.icon("ranger"), "Le décor posé par le jeu est dans ta réserve : il est à toi"]], Style.MENTHE, 7.0)
	if Jeu.flag("ile_agrandie") and not Jeu.flag("lettre_ile"):
		Jeu.set_flag("lettre_ile")
		deliver("aubin", "L'île a grandi !", fill("{nom},\n\nL'île s'est étirée dans son sommeil. Maintenant, il y a deux grandes plaines, une à l'est et une à l'ouest. De la place pour des magasins, des maisons, et même une sieste très longue.\n\nAutre bonne nouvelle : j'ai posé un établi devant ta porte. Tu peux y fabriquer une hache, une pelle, une canne à pêche…\n\nEt dans le mode construction, un nouvel onglet permet de dessiner des falaises et des rivières.\n\nAubin"))
	bubble.visible = false


func _follow() -> bool:
	## Le logo fait partie de la boîte aux lettres : il la suit partout, même pendant qu'on la déplace.
	var g: Dictionary = main.chantier.ghost
	if g.get("item", "") == "boite_lettres" and is_instance_valid(main.chantier._node):
		bubble.global_position = main.chantier._node.global_position + Vector3(0, LIFT, 0)
		return true
	var store: Dictionary = main.outside.store
	if not store.has(_box) or store[_box].i != "boite_lettres":
		_box = ""
		for id: String in store:
			if store[id].i == "boite_lettres":
				_box = id
				break
	if _box == "":
		return false
	bubble.global_position = main.outside.transform_of(store[_box]).origin + Vector3(0, LIFT, 0)
	return true


static func writers() -> Array:
	## Ceux qui peuvent écrire : les habitants de l'île, puis les amis restés dans la grande ville.
	return Habitants.present() + Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.is_one(w) and not Citadins.on_island(w) and Jeu.flag("rencontre_" + w))


func renew(quiet := false) -> void:
	## À chaque tour : les réponses aux lettres du joueur, puis deux lettres au plus. Les tours rattrapés n'en apportent pas :
	## personne n'a envie de rentrer chez soi devant une pile de courrier.
	for a: Dictionary in Jeu.state.get("reponses", []):
		deliver(a.de, "Réponse", fill(a.texte))
	Jeu.state["reponses"] = []
	if quiet:
		return
	var sent := 0
	for who: String in writers():
		var l: Dictionary = Db.dialogues[who].get("lettres", {})
		for h: String in l:
			if sent < 2 and Jeu.hearts(who) >= int(h) and not Jeu.flag("lettre_%s_%s" % [who, h]):
				Jeu.set_flag("lettre_%s_%s" % [who, h])
				var g: Array = CADEAUX[who][h]
				deliver(who, l[h][0], fill(l[h][1]), g[0], int(g[1]))
				sent += 1
		# à trois cœurs, chacun confie une recette qu'il ne donne qu'à ses amis
		if sent < 2 and Jeu.hearts(who) >= 3 and not Jeu.flag("plan_" + who):
			Jeu.set_flag("plan_" + who)
			var plan := Jeu.learn_from("ami:" + who)
			if plan != "":
				deliver(who, "Un plan rien que pour toi", fill("{nom},\n\n%s\n\nRecette apprise : %s.\n\n%s" % [Db.secretes[plan].mot, Db.item_name(plan), Db.habitants[who].nom]))
				sent += 1
	_cake()
	_ring()


func new_date() -> void:
	## Un vrai jour commence : ce qui se prépare pour demain.
	var n := Clock.today() + 1
	var fest := Fetes.of(n)
	if not fest.is_empty() and Jeu.level() >= 3:
		var host: String = fest.hote if Habitants.state(fest.hote) == "installe" else "aubin"
		deliver(host, "Demain : %s" % fest.nom, "%s\n\n%s\n\nDe %d h à %d h." % [Evenements.said(fest, fest.desc, n), Evenements.said(fest, fest.regle, n), int(fest.heures[0]), int(fest.heures[1])])
	var b := Fetes.birthday(n)
	if b != "" and Habitants.state(b) == "installe":
		deliver("ile", "Demain, c'est la fête de %s" % Db.habitants[b].nom, "Un petit mot, une petite attention : ce jour-là, tout compte double.\n\nLe bureau des fêtes")
	_cake()
	_ring()


func _cake() -> void:
	## L'anniversaire du joueur, une fois par an.
	var year := int(Clock.date().year)
	if Fetes.my_birthday() and int(Jeu.state.records.get("mon_anniv", 0)) != year:
		Jeu.state.records["mon_anniv"] = year
		deliver("ile", "Joyeux anniversaire !", fill("Cher {nom},\n\nToute l'île s'est levée en chuchotant. Voici un gâteau. Il a failli ne pas arriver : Honoré était de corvée de livraison.\n\nTous les habitants"), "gateau", 1)


func _ring() -> void:
	if unread() > 0:
		main.hud.toast("Tu as du courrier", Style.icon("lettre"))


static func fill(t: String) -> String:
	var me: String = Jeu.state.name if Jeu.state.name != "" else "toi"
	return t.replace("{nom}", me).replace("{NOM}", me.to_upper())


func act(i: Interactable) -> bool:
	if i.kind != "lettre":
		return false
	Son.play("ui_ouvrir", -5.0)
	var p := CourrierPanel.new()
	p.wrote.connect(_reply)
	main._open_panel(p)
	return true


func _reply(who: String, text: String, gift: String) -> void:
	## Une lettre envoyée fait toujours plaisir ; la réponse arrive au tour suivant.
	var l: Array = Jeu.state.get("reponses", [])
	if l.any(func(a: Dictionary) -> bool: return a.de == who):
		main.hud.toast("%s a déjà une lettre de toi à lire" % Db.habitants[who].nom, Style.icon("lettre"))
		return
	var taste := "neutre"
	if gift != "" and Jeu.use(gift, 1):
		main.dlg.who = who
		taste = main.dlg.taste(gift)
		Jeu.stat("gifts")
	Jeu.add_friendship(who, 3 + (0 if gift == "" else {"adore": 8, "aime": 5, "neutre": 3, "naime_pas": 1}[taste]))
	var words := "Ta lettre est accrochée au-dessus de mon lit." if text.length() < 60 else "J'ai lu ta lettre deux fois. Puis une troisième, pour le plaisir."
	var thanks: String = "" if gift == "" else "\n\n" + String(Db.dialogues[who].cadeau[taste][0]).replace("{objet_min}", Db.with_article(gift)).replace("{objet}", Db.item_name(gift))
	l.append({"de": who, "texte": "Cher {nom},\n\n%s%s\n\n%s" % [words, thanks, Db.habitants[who].nom]})
	Jeu.state["reponses"] = l
	Jeu.stat("lettres")
	Jeu.gain(3)
	Son.play("message", -4.0)
	main.hud.toast("Lettre postée pour %s" % Db.habitants[who].nom, Style.icon("lettre"))


func _process(delta: float) -> void:
	if main and main.chantier.active:
		tick(delta)                      # en mode construction, le logo reste au-dessus de sa boîte


func tick(_delta: float) -> void:
	if main.inside or Jeu.away():
		bubble.visible = false
	elif unread() > 0 and _follow():
		bubble.show_icon(Style.icon("lettre"), Style.CORAIL, 0.5)
