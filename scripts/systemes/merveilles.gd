class_name Merveilles
extends Accueil
## La Galerie des Merveilles : Opaline et ses paroles, la vitrine, l'essayage devant le miroir, l'achat (question, code des parents,
## puis Google) et la livraison sur l'île. La caisse elle-même est dans scripts/net/caisse.gd.

const LIEU := "galerie"
const NOUVEAU := "opaline_vue"       ## on a déjà parlé à Opaline

var caisse: Caisse
var trying := ""                     ## l'article que l'on essaie, le temps de rester dans la salle
var panel: GaleriePanel
var _fresh: Array[String] = []       ## achetés à l'instant : ils se livrent tout seuls
var _said := 0


func _setup() -> void:
	super()
	caisse = Caisse.new()
	caisse.name = "Caisse"
	add_child(caisse)
	caisse.bought.connect(_on_bought)


func world_ready() -> void:
	if Caisse.possible():
		caisse.start()                   # un achat commencé hier peut attendre qu'on le finisse
	deliver()


func act(i: Interactable) -> bool:
	if place() == null or main.room.lieu != LIEU:
		return false
	match i.kind:
		"hote":
			_talk()
		"rayon":
			open(String(i.data.rayon))
		"miroir":
			_mirror()
		_:
			return false
	return true


func tick(_delta: float) -> void:
	var a := main.player.avatar.atours
	main.hud.legend = a != null and a.legend()
	Atours.dark = 1.0 if main.inside else main.day.night


func room_left() -> void:
	if trying != "":
		_give_back(true)


# --- Opaline -------------------------------------------------------------------------------------------------------------------------

const BAVARDAGES := [
	["Le chapeau-bocal ? Le poisson est faux. Enfin, je crois. Il me regarde bizarrement."],
	["Une étoile est tombée dans mon arrosoir, un soir. Depuis, les cristaux poussent tout seuls."],
	["Mon grand-père vendait des boutons. Rien que des boutons. Il disait : « Commence petit. »", "J'ai commencé par un dragon. Il est parti avec les boutons."],
	["Le phénix a peur des souris. Je te l'ai dit ? Il ne faut pas le lui répéter."],
	["J'habite au-dessus de la boutique. Le matin, je descends en glissant sur la rampe. Personne ne me voit. Toi non plus."],
	["Tu sais ce qui est le plus joli, ici ? Les gens qui regardent en ouvrant la bouche."],
	["Le lustre a soixante-douze gouttes. Je les ai comptées pendant l'orage."],
	["On me demande souvent si tout cela est vrai. Je réponds : touche. Et puis je retire ma main."],
]


func _talk() -> void:
	var first := not Jeu.flag(NOUVEAU)
	var hello := ["Ah, te revoilà ! J'ai tout changé de place. Presque tout."] if not first else [
		"Oh, une visite ! Entre, entre. Attention au tapis, il est chatouilleux.",
		"Je suis Opaline. Je garde ici les merveilles que l'on ne trouve nulle part ailleurs.",
		"Regarder, c'est gratuit. Essayer aussi. Pour emporter, il faut de vrais euros : ça se demande à un adulte."]
	Jeu.set_flag(NOUVEAU)
	while true:
		match await ask("opaline", hello, ["Voir les merveilles", "Comment ça marche ?", "Bavarder", "À plus tard"]):
			0:
				open.call_deferred("vetements")
				return
			1:
				await ask("opaline", ["Chaque chose a son prix, écrit dessous. Les merveilles vont de cinquante centimes à cinq euros. Les coffres de piécettes montent plus haut.",
					"Rien ici ne te rend plus fort. C'est joli, c'est tout. C'est déjà beaucoup.",
					"Ce que tu achètes est à toi, dans toutes tes îles. Je note tout dans « Mes achats ».",
					"Et un adulte peut fermer ma caisse, ou lui mettre un plafond : Réglages, Famille."], [], "pensif")
			2:
				await ask("opaline", BAVARDAGES[(_said + Clock.today()) % BAVARDAGES.size()], [], ["rieur", "content", "reveur"][_said % 3])
				_said += 1
			_:
				await ask("opaline", ["Reviens quand tu veux. J'habite juste au-dessus."])
				return
		hello = ["Autre chose ?"]
		if place() == null:
			return


# --- la vitrine ------------------------------------------------------------------------------------------------------------------------

func open(tab := "vetements") -> void:
	if main.mode != Main.Mode.JEU:
		return
	Son.play("ui_ouvrir", -6.0)
	panel = GaleriePanel.new(tab)
	panel.caisse = caisse
	panel.in_room = place() != null
	panel.wanted.connect(_want)
	panel.tried.connect(_try)
	panel.fetched.connect(_fetch)
	panel.restored.connect(caisse.restore)
	panel.closed.connect(func() -> void:
		panel = null
		_after.call_deferred())
	main._open_panel(panel)
	caisse.start()


func _after() -> void:
	## La fenêtre se ferme : un compagnon tout neuf attend peut-être son nom.
	await get_tree().process_frame
	for id in _fresh.duplicate():
		if Galerie.fiche(id).has("bete") and main.mode == Main.Mode.JEU and not Jeu.away():
			_fresh.erase(id)
			_welcome(id)
			return


# --- essayer sur soi ----------------------------------------------------------------------------------------------------------------------

func _try(id: String) -> void:
	## On se voit avec, dans la salle. Personne d'autre ne le voit, et rien n'est à nous : en sortant, on le rend.
	trying = id
	panel.close()
	var pl := main.player
	pl.avatar.apply_look(Etalage.outfit(id, Jeu.state.look))
	pl.face_toward(pl.global_position + Vector3(0, 0, 4))
	Son.play("cristal", -8.0, 1.2)
	main.fx.burst("etincelle", pl.global_position + Vector3(0, 0.7, 0), 14)
	pl.avatar.set_expression("content", 4.0)
	await main._wait(0.35)
	if trying != id or place() == null:
		return
	if not pl.avatar.wonder():
		pl.avatar.play_action("turn_pose")
	main.hud.toast("Tu essaies : %s. Touche le miroir pour le rendre." % Galerie.fiche(id).nom, Style.icon("miroir"))


func _give_back(quiet := false) -> void:
	trying = ""
	main.player.avatar.apply_look(Jeu.state.look)
	if not quiet:
		Son.play("cristal", -10.0, 0.9)
		main.hud.toast("Rendu. Merci d'avoir fait attention.", Style.icon("miroir"))


func _mirror() -> void:
	if trying != "":
		_give_back()
		return
	var pl := main.player
	pl.face_toward(pl.global_position + Vector3(0, 0, 4))
	if not pl.avatar.wonder():
		pl.avatar.play_action("turn_pose")
		pl.avatar.set_expression("content", 3.0)


# --- acheter --------------------------------------------------------------------------------------------------------------------------------

static func why_not(id: String) -> String:
	## Ce que les parents ont décidé. « » : rien ne s'y oppose.
	if not bool(Settings.get_v("achats")):
		return "Les achats sont fermés. Un adulte peut les ouvrir dans Réglages, Famille."
	var top := int(Settings.get_v("achats_max")) * 100
	if top > 0 and Galerie.spent() + int(Galerie.fiche(id).cents) > top:
		return "Le plafond du mois serait dépassé : %s sur %s déjà dépensés. Il se règle dans Réglages, Famille." % [Galerie.euros(Galerie.spent()), Galerie.euros(top)]
	return ""


func _want(id: String) -> void:
	## Trois étapes avant l'argent : la question avec le prix, le code d'un adulte, puis la fenêtre de Google.
	var no := why_not(id)
	if no != "":
		panel.say(no, false)
		return
	var a := Galerie.fiche(id)
	var q := Question.new("Acheter pour de vrai ?", "%s, %s.\nC'est de l'argent réel, payé avec Google Play. Si tu n'es pas adulte, demande d'abord." % [a.nom, Galerie.price(id)], "Payer %s" % Galerie.price(id), "Non merci")
	q.name = "Achat"
	q.answered.connect(func(ok: bool) -> void:
		if ok and is_instance_valid(panel):
			ask_code(panel, func() -> void: caisse.buy(id)))
	panel.add_child(q)


static func ask_code(host_: Node, then: Callable) -> void:
	## Le code des parents. Au tout premier achat, il faut en choisir un.
	if Settings.get_v("code_famille") == "":
		var s := SaisiePanel.new("Le code d'un adulte", "", "4 chiffres", 4, "Premier achat : un adulte choisit un code et le garde pour lui. Il sera demandé à chaque achat.")
		s.name = "Code"
		s.digits = true
		s.check = func(t: String) -> String: return "" if RegEx.create_from_string("^[0-9]{4}$").search(t) else "Il faut quatre chiffres"
		s.written.connect(func(t: String) -> void:
			Settings.set_v("code_famille", Settings.family_code(t))
			then.call())
		host_.add_child(s)
	elif Settings.get_v("achats_code"):
		ReglagesPanel.with_code(host_, then)
	else:
		then.call()


func _on_bought(id: String) -> void:
	_fresh.append(id)
	if is_instance_valid(panel):
		panel.refresh()
		if panel.sel == id:
			panel.cheer()
		panel.say("C'est à toi ! Merci de la part d'Opaline.", true)
	deliver()
	if panel == null:
		_after()


# --- livrer ---------------------------------------------------------------------------------------------------------------------------------

func deliver() -> void:
	## Verse les packs payés, et range les meubles que l'on vient d'acheter. Dans une autre partie, on les demande dans « Mes achats ».
	if not Jeu.state.started or main.mode == Main.Mode.TITRE:
		return
	for w: Array in Galerie.waiting():
		match w[0]:
			"pack":
				if Galerie.receive(w, Jeu.save_game):
					main.news.push("%s : versé" % Galerie.fiche(w[3]).nom, Style.icon("songe"), [[Style.icon("songe"), "%s dans ta bourse" % Besoins.coins(int(w[2]))]], Color(Galerie.rarity(w[3])[1]))
			"objet":
				if String(w[1]) in _fresh:
					_fresh.erase(String(w[1]))
					_store(String(w[1]))


func _store(id: String) -> void:
	if Galerie.receive(["objet", id], Jeu.save_game) or Galerie.again(id):
		var a := Galerie.fiche(id)
		main.news.push("%s est à toi" % a.nom, GaleriePanel.picture(id), [[Db.icon(a.objet), "Dans ta réserve : pose-le où tu veux"]], Color(Galerie.rarity(id)[1]))


func _fetch(id: String) -> void:
	## « Le recevoir ici » : l'exemplaire de cette île-ci.
	if Jeu.away() or not Galerie.has(id):
		return
	if Galerie.fiche(id).has("objet"):
		_store(id)
		panel.refresh()
		panel.say("Il est dans ta réserve.", true)
	else:
		_fresh.append(id)
		panel.close()


func _welcome(id: String) -> void:
	## Un compagnon de la Galerie arrive : on lui choisit un nom, sauf s'il en avait déjà un.
	var a := Galerie.fiche(id)
	var gone: Dictionary = Galerie.here().get("partis", {})
	Galerie.here().recus[id] = 1
	if gone.has(id):
		Compagnons.all().append(gone[id])
		Compagnons.store()["avec"] = Compagnons.all().size() - 1
		gone.erase(id)
		main.pets.refresh()
		main.save()
		main.pets._introduce()
		return
	main.pets.open_gift(a.bete, func() -> void: main.save())
