class_name Residents
extends Systeme
## Les villageois : chaque mercredi et chaque samedi, un visiteur différent arrive en bateau et loge à la cabane, au bord de l'eau
## (voir Visiteurs). On lui parle, on lui rend un petit service,
## et on peut lui proposer de rester. Cinq maisons au plus ; pour accueillir quelqu'un d'autre, il faut une place libre.

const MAX := 5
const ARRIVEES := [3, 6]             ## jours où débarque un nouveau visiteur (3 : mercredi, 6 : samedi) ; il reste jusqu'au suivant
const TENT := 3                      ## emplacement réservé, à l'entrée de la plaine de l'est
## Ceux de Belle-Étoile ne viennent jamais tout seuls : il faut les rencontrer en ville, puis les inviter. Celui que l'on
## attend est noté dans store().attendu.

var _t := 3.0


static func ids() -> Array:
	return Db.habitants.keys().filter(func(w: String) -> bool: return Db.habitants[w].get("voisin", false))


static func is_one(who: String) -> bool:
	return Db.habitants.has(who) and Db.habitants[who].get("voisin", false)


static func store() -> Dictionary:
	return Jeu.state.get_or_add("visiteurs", {"qui": "", "jour": 0, "prochain": 0, "vus": {}})


static func invited(who: String) -> bool:
	return bool(Jeu.state.habitants.get(who, {}).get("invite", false))


static func settled() -> Array:
	## Ceux qui ont leur maison, ou qui attendent qu'on la pose.
	return ids().filter(func(w: String) -> bool: return at_home(w) == "installe" or invited(w) or awaited() == w)


static func at_home(who: String) -> String:
	## Où il en est sur l'île, même quand on est en ville.
	return Jeu.state.habitants.get(who, {}).get("etat", "") if Jeu.abroad() else Habitants.state(who)


static func awaited() -> String:
	## Le citadin qui a dit oui et qui débarque au prochain tour, « » sinon.
	return store().get("attendu", "")


static func count() -> int:
	return settled().size()


static func visitor() -> String:
	## Le visiteur de la semaine, « » s'il n'y a personne.
	var w: String = store().qui
	return w if w != "" and Habitants.state(w) == "tente" else ""


static func days_left() -> int:
	## Jours de visite restants, aujourd'hui compris.
	return maxi(1, next_arrival(int(store().jour)) - Clock.today())


static func next_arrival(n: int) -> int:
	## Le premier jour d'arrivée après celui-là.
	for k in range(1, 8):
		if Clock.weekday(n + k) in ARRIVEES:
			return n + k
	return n + 7


static func ready_to_stay(who: String) -> bool:
	return Missions.store().histoires.get(who + "_0", {}).get("etat", "") == "finie"


static func next_one(day: int) -> String:
	## Le prochain à passer : d'abord ceux que l'on n'a jamais vus, puis les plus anciens visiteurs.
	var v := store()
	var free := ids().filter(func(w: String) -> bool: return Habitants.state(w) == "" and not Citadins.is_one(w))
	if free.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|visiteur" % [int(Jeu.state.world.graine), day])
	var never := free.filter(func(w: String) -> bool: return not v.vus.has(w))
	if not never.is_empty():
		return never[rng.randi_range(0, never.size() - 1)]
	free.sort_custom(func(a: String, b: String) -> bool: return int(v.vus[a]) < int(v.vus[b]))
	return free[0]


func world_ready() -> void:
	_check()


func new_date() -> void:
	_check()


func tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or main.inside or main.chantier.active or Jeu.away():
		return
	_t = 4.0
	_check()


func _check() -> void:
	## Départ de celui qui a fini sa visite, arrivée du suivant.
	if Jeu.away() or Jeu.creative() or not Jeu.flag("rencontre_aubin") or Jeu.state.get("vitrine", false):
		return
	var v := store()
	for who: String in ids():
		var h: Dictionary = Jeu.state.habitants.get(who, {})
		if h.get("part", 0) and Clock.tour >= int(h.part):
			_leave_home(who)
	var w: String = v.qui
	if w != "":
		if Habitants.state(w) != "tente":
			v.qui = ""
		elif not invited(w) and Clock.today() >= next_arrival(int(v.jour)) and not main.talk_with:
			_go(w)
	if v.qui == "" and awaited() != "" and Clock.tour > int(v.get("dit", 0)) and not main.inside:
		var w2 := awaited()
		v.erase("attendu")
		if Habitants.state(w2) == "":
			_arrive(w2, true)
	elif v.qui == "" and Clock.today() >= int(v.prochain) and (Clock.tour >= 3 or not v.vus.is_empty()) and not main.inside:
		var who := next_one(Clock.today())
		if who != "":
			_arrive(who)


func _arrive(who: String, moving := false) -> void:
	var v := store()
	v.qui = who
	v.jour = Clock.today()
	v.prochain = next_arrival(Clock.today())
	v.vus[who] = Clock.today()
	Jeu.state.habitants[who] = {"etat": "tente", "jour": Clock.today(), "tente": TENT}
	if moving:
		Jeu.state.habitants[who]["invite"] = true
	var n := main.folk._spawn(who)
	main.welcome.arrive(who, n)
	Son.play("depart", -8.0)
	if moving:
		main.news.push("%s débarque avec ses valises !" % Db.habitants[who].nom, CourrierPanel.face(who), [[null, "Il ne manque que sa maison. Aubin a les plans, à la mairie."], [null, "En attendant, la cabane des visiteurs, au bord de l'eau, lui va très bien."]], Color.WHITE, 5.0)
		main.save()
		return
	main.news.push("Un visiteur sur l'île !", CourrierPanel.face(who), [[null, "%s arrive en bateau. Il y a de la lumière à la cabane, au bord de l'eau." % ("%s, %s," % [Db.habitants[who].nom, String(Db.habitants[who].espece).to_lower()] if Jeu.flag("rencontre_" + who) else "Quelqu'un")], [null, "Va lui parler : il pourrait rester…"]], Color.WHITE, 5.0)
	main.save()


func _go(who: String) -> void:
	## La visite est finie : la barque repart, une lettre reste.
	var name_: String = Db.habitants[who].nom
	var met := Jeu.flag("rencontre_" + who)
	var v := main.folk.let_go(who)
	Jeu.state.habitants.erase(who)
	Missions.forget(who)
	store().qui = ""
	main.welcome.leave(v)
	if met:
		Courrier.deliver(who, "Merci pour la visite", Courrier.fill("{nom},\n\nMa route continue, mais ton île m'a plu. Si une place se libère un jour, je repasserai par là.\n\n%s" % name_))
	main.hud.toast("%s a repris la mer" % (name_ if met else "Le visiteur"), Style.icon("ancre"))


func farewell(who: String) -> void:
	## Le joueur demande à un villageois de laisser sa place : départ au prochain tour.
	Jeu.state.habitants[who]["part"] = Clock.tour + 1
	main.hud.toast("%s fait ses valises : départ dans %s" % [Db.habitants[who].nom, Clock.after()], Style.icon("ancre"))


func _leave_home(who: String) -> void:
	var b: String = Db.habitants[who].lieu
	var id := main.batiments.find(b)
	if id != "":
		var o: Dictionary = Jeu.state.world.batiments[id]
		main.batiments.take_away(id)
		Jeu.state.world.batiments.erase(id)
		main.walk.rebuild_area(Vector2(o.x, o.z), 6.0)
		main.world.refresh_grass(Vector2(o.x, o.z), 6.0)
	if main.folk.all.has(who):
		main.folk._remove(who)
	Jeu.state.habitants.erase(who)
	Missions.forget(who)
	Courrier.deliver(who, "Au revoir, et merci", Courrier.fill("{nom},\n\nJ'ai rangé ma maison dans une valise, et ma valise dans un bateau. Je garde un galet de ta plage dans ma poche.\n\nOn se reverra. Les îles, c'est petit.\n\n%s" % Db.habitants[who].nom), "bouquet", 1)
	main.save()


# --- conversation ------------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	if is_one(who) and Jeu.abroad():
		return [{"t": "Viens habiter sur mon île !" if awaited() != who else "Alors, tu viens ?", "vers": "action:inviter"}]
	if not is_one(who) or not Jeu.own():
		return []
	if Habitants.state(who) == "tente":
		return [{"t": "Et si tu restais ?" if not invited(who) else "Et ta maison ?", "vers": "action:rester"}]
	return []


func dialogue(n: String) -> bool:
	var who := main.dlg.who
	match n:
		"inviter":
			if Celestes.rare(who) and awaited() != who and not Celestes.trusted(who):
				main.dialogue_panel(ConfiancePanel.new(who), String({"aurore": "Prends ton temps. Moi, j'ai tous les matins du monde.", "lyra": "Reviens quand ce sera fait. Je saurai.", "cendre": "Je bous d'impatience ! Littéralement !", "azur": "Rien ne presse, petit. J'attends depuis huit cents ans."}.get(who, "")))
				return true
			if Ermites.is_one(who) and awaited() != who and not Ermites.passed(who):
				_quiz(who)
				return true
			main.dlg._open(_ask_in_town(who))
			return true
		"inviter:oui":
			if not main.share.orders.obey("attendu", [who], 0):
				main.dlg._open(_word("Ah, ton île vient de se remplir ? Tant pis. Une prochaine fois !"))
				return true
			if Salon.on():
				(Salon.card().get_or_add("ordres", []) as Array).append(["attendu", [who]])      # les autres l'apprendront au retour
			Jeu.add_friendship(who, 10)
			Jeu.gain(25)
			Jeu.stat("invite_ville")
			Son.play("quete", -4.0)
			main.save()
			main.dlg._open(_word("Je fais ma valise. Laisse-moi une petite demi-heure, et je débarque sur ton île !"))
			return true
		"rester":
			main.dlg._open(_ask(who))
			return true
		"rester:oui":
			_stay(who)
			return true
		"rester:places":
			main.dialogue_panel(PlacesPanel.new(self), "C'est toi qui vois. Je ne suis pas pressé." if Db.habitants[who].espece in ["Chien", "Cerf", "Canard", "Koala", "Loup"] else "C'est toi qui vois. Je ne suis pas pressée.")
			return true
	return false


func _stay(who: String) -> void:
	if not await main.share.orders.ask("reste", [who]):
		main.dlg._open(_word("Oh. Il n'y a plus de place, je crois. Une autre fois !"))
		return
	Jeu.add_friendship(who, 10)
	Jeu.gain(25)
	main._refresh_goal()
	main.save()
	main.dlg._open(_word("%s" % _where_to_ask()))


static func homeless() -> Array:
	## Villageois invités dont la maison reste à poser.
	return ids().filter(func(w: String) -> bool: return invited(w) and Habitants.state(w) == "tente" and not Quetes.built(Db.habitants[w].lieu))


func _where_to_ask() -> String:
	return "Pour ma maison, c'est Aubin qui a les plans, à la mairie. Il te laissera choisir l'endroit." if main.batiments.opened("mairie") else "Pour ma maison, il faudra une mairie : c'est là qu'on garde les plans. Je peux attendre."


static func _word(t: String) -> Dictionary:
	return {"id": "r", "priorite": 0, "si": {}, "une_fois": false, "papote": false, "noeuds": {"debut": {"dit": t, "expr": "content", "anim": "nod"}}}


func _ask_in_town(who: String) -> Dictionary:
	## « Viens habiter sur mon île ! » : une première histoire ensemble, une place libre, et l'affaire est faite.
	if awaited() == who:
		return _word("Ma valise est prête. Je l'ai refaite trois fois. J'arrive dans %s, sans faute !" % Clock.after())
	if awaited() != "":
		return _word("Tu attends déjà %s, non ? Chacun son bateau. Reparle-m'en après." % Db.habitants[awaited()].nom)
	if not Ermites.is_one(who) and not ready_to_stay(who):
		var c := main.quests.conversation(who)
		if Missions.status(who) != "":
			return c
		return _word("On se connaît à peine ! Reviens bavarder un peu, d'abord.")
	if count() >= MAX:
		return _word("Cinq villageois, cinq maisons : ton île est au complet. Si une place se libère un jour, pense à moi.")
	return _chain_yes(who, "Marché conclu !", "inviter:oui")


func _quiz(who: String) -> void:
	## « Tu veux que je vienne ? » : trois séries de cinq questions.
	var f := Ermites.sheet(who)
	if not Ermites.may_try(who):
		main.dlg._open(_word(String(f.attend).replace("{temps}", Clock.after())))
		return
	var p := QuizPanel.new(who, f.intro if Ermites.done(who) == 0 and not Jeu.flag("quiz_" + who) else f.encore)
	p.set_meta("suite", func() -> void:
		# les trois séries sont réussies : il se décide tout de suite
		main.dlg._open(_ask_in_town(who) if p.get_meta("gagne", false) else _word(f.conseil if Ermites.done(who) == 2 else "Reviens quand tu veux. Je ne bouge pas.")))
	main.dialogue_panel(p, "")
	Jeu.set_flag("quiz_" + who)


func _ask(who: String) -> Dictionary:
	## Réponse à « Et si tu restais ? » : un petit service d'abord, puis une place libre.
	if invited(who):
		return {"id": "r", "priorite": 0, "si": {}, "une_fois": false, "papote": false, "noeuds": {"debut": {"dit": "Mes cartons sont prêts ! " + _where_to_ask(), "expr": "content", "anim": "nod"}}}
	if not ready_to_stay(who):
		var c := main.quests.conversation(who)
		if not c.is_empty():
			return c
	if count() >= MAX:
		return {"id": "r", "priorite": 0, "si": {}, "une_fois": false, "papote": false, "noeuds": {
			"debut": {"dit": "J'aimerais bien… Mais regarde : cinq maisons, cinq villageois. L'île est au complet.", "expr": "triste", "suite": "b"},
			"b": {"dit": "Si quelqu'un voulait voyager un peu, je prendrais sa place avec plaisir.", "expr": "pensif", "choix": [{"t": "Voir les villageois", "vers": "action:rester:places"}, {"t": "Une autre fois"}]}}}
	return _chain_yes(who, "Je m'occupe de ta maison !", "rester:oui")


static func _chain_yes(who: String, yes: String, to: String) -> Dictionary:
	## Il hésite, il accepte, et le joueur confirme.
	var l: Array = Db.dialogues[who].rester
	var nodes := {}
	for i in l.size():
		var n := Db._line(l[i])
		if i < l.size() - 1:
			n["suite"] = "l%d" % (i + 1)
		else:
			n["choix"] = [{"t": yes, "vers": "action:" + to}, {"t": "Finalement, plus tard"}]
		nodes["debut" if i == 0 else "l%d" % i] = n
	return {"id": "r", "priorite": 0, "si": {}, "une_fois": false, "papote": false, "noeuds": nodes}


func _place_house(who: String) -> void:
	## Fin de la conversation, puis mode construction avec la maison déjà en main.
	main.dlg._finish()
	for k in 40:
		if main.mode == Main.Mode.JEU and not main._busy:
			break
		await main.get_tree().create_timer(0.1).timeout
	if main.inside:
		# on sort de la mairie pour choisir l'endroit
		main._go_out()
		for k in 80:
			if main.mode == Main.Mode.JEU and not main._busy and not main.inside:
				break
			await main.get_tree().create_timer(0.1).timeout
	if main.chantier.open("batiment"):
		main.chantier.start_building(Db.habitants[who].lieu)
		main.chantier.ui.say("Glisse la maison %s où tu veux, puis valide" % Style.de(Db.habitants[who].nom), 6.0)
