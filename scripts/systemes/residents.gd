class_name Residents
extends Systeme
## Les villageois : chaque semaine, un visiteur différent plante sa tente. On lui parle, on lui rend un petit service,
## et on peut lui proposer de rester. Cinq maisons au plus ; pour accueillir quelqu'un d'autre, il faut une place libre.

const MAX := 5
const STAY := 2                      ## jours passés sous la tente
const WEEK := 7                      ## un nouveau visiteur tous les sept jours
const TENT := 3                      ## emplacement réservé, à l'entrée de la plaine de l'est

var _t := 3.0


static func ids() -> Array:
	return Db.habitants.keys().filter(func(w: String) -> bool: return Db.habitants[w].get("voisin", false))


static func is_one(who: String) -> bool:
	return Db.habitants.has(who) and Db.habitants[who].get("voisin", false)


static func store() -> Dictionary:
	return Jeu.state.get_or_add("visiteurs", {"qui": "", "jour": 0, "prochain": 2, "vus": {}})


static func invited(who: String) -> bool:
	return bool(Jeu.state.habitants.get(who, {}).get("invite", false))


static func settled() -> Array:
	## Ceux qui ont leur maison, ou qui attendent qu'on la pose.
	return ids().filter(func(w: String) -> bool: return Habitants.state(w) == "installe" or invited(w))


static func count() -> int:
	return settled().size()


static func visitor() -> String:
	## Le visiteur de la semaine, « » s'il n'y a personne.
	var w: String = store().qui
	return w if w != "" and Habitants.state(w) == "tente" else ""


static func days_left() -> int:
	## Jours de visite restants, aujourd'hui compris.
	return maxi(1, int(store().jour) + STAY - Clock.day)


static func ready_to_stay(who: String) -> bool:
	return Missions.store().histoires.get(who + "_0", {}).get("etat", "") == "finie"


static func next_one(day: int) -> String:
	## Le prochain à passer : d'abord ceux que l'on n'a jamais vus, puis les plus anciens visiteurs.
	var v := store()
	var free := ids().filter(func(w: String) -> bool: return Habitants.state(w) == "")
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


func new_day() -> void:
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
		if h.get("part", 0) and Clock.day >= int(h.part):
			_leave_home(who)
	var w: String = v.qui
	if w != "":
		if Habitants.state(w) != "tente":
			v.qui = ""
		elif not invited(w) and Clock.day >= int(v.jour) + STAY and not main.talk_with:
			_go(w)
	if v.qui == "" and Clock.day >= int(v.prochain) and Clock.is_between(6.0, 21.0) and not main.inside:
		var who := next_one(Clock.day)
		if who != "":
			_arrive(who)


func _arrive(who: String) -> void:
	var v := store()
	v.qui = who
	v.jour = Clock.day
	v.prochain = Clock.day + WEEK
	v.vus[who] = Clock.day
	Jeu.state.habitants[who] = {"etat": "tente", "jour": Clock.day, "tente": TENT}
	var n := main.folk._spawn(who)
	n.force_near(n.tent, Vector2(0.2, 1.0))
	Son.play("depart", -8.0)
	main.news.push("Un visiteur sur l'île !", CourrierPanel.face(who), [[null, "%s a planté sa tente à l'est du camp d'Aubin." % ("%s, %s," % [Db.habitants[who].nom, String(Db.habitants[who].espece).to_lower()] if Jeu.flag("rencontre_" + who) else "Quelqu'un")], [null, "Va lui parler : il pourrait rester…"]], Color.WHITE, 5.0)
	main.save()


func _go(who: String) -> void:
	## La visite est finie : la tente se replie, une lettre reste.
	var name_: String = Db.habitants[who].nom
	var met := Jeu.flag("rencontre_" + who)
	main.folk._remove(who)
	main.folk._tents.erase(who)
	Jeu.state.habitants.erase(who)
	Missions.forget(who)
	store().qui = ""
	if met:
		Courrier.deliver(who, "Merci pour la visite", Courrier.fill("{nom},\n\nMa route continue, mais ton île m'a plu. Si une place se libère un jour, je repasserai par là.\n\n%s" % name_))
	main.hud.toast("%s a repris la mer" % (name_ if met else "Le visiteur"), Style.icon("ancre"))


func farewell(who: String) -> void:
	## Le joueur demande à un villageois de laisser sa place : départ demain matin.
	Jeu.state.habitants[who]["part"] = Clock.day + 1
	main.hud.toast("%s fera ses valises demain matin" % Db.habitants[who].nom, Style.icon("ancre"))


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
	if not is_one(who) or Jeu.away():
		return []
	if Habitants.state(who) == "tente":
		return [{"t": "Et si tu restais ?" if not invited(who) else "Et ta maison ?", "vers": "action:rester"}]
	return []


func dialogue(n: String) -> bool:
	var who := main.dlg.who
	match n:
		"rester":
			main.dlg._open(_ask(who))
			return true
		"rester:oui":
			Jeu.state.habitants[who]["invite"] = true
			Jeu.add_friendship(who, 10)
			Jeu.gain(25)
			main._refresh_goal()
			main.save()
			main.dlg._open(_word("%s" % _where_to_ask()))
			return true
		"rester:places":
			main.dialogue_panel(PlacesPanel.new(self), "C'est toi qui vois. Je ne suis pas pressé." if Db.habitants[who].espece in ["Chien", "Cerf", "Canard", "Koala", "Loup"] else "C'est toi qui vois. Je ne suis pas pressée.")
			return true
	return false


static func homeless() -> Array:
	## Villageois invités dont la maison reste à poser.
	return ids().filter(func(w: String) -> bool: return invited(w) and Habitants.state(w) == "tente" and not Quetes.built(Db.habitants[w].lieu))


func _where_to_ask() -> String:
	return "Pour ma maison, c'est Aubin qui a les plans, à la mairie. Il te laissera choisir l'endroit." if main.batiments.opened("mairie") else "Pour ma maison, il faudra une mairie : c'est là qu'on garde les plans. Je peux attendre."


static func _word(t: String) -> Dictionary:
	return {"id": "r", "priorite": 0, "si": {}, "une_fois": false, "papote": false, "noeuds": {"debut": {"dit": t, "expr": "content", "anim": "nod"}}}


func _ask(who: String) -> Dictionary:
	## Réponse à « Et si tu restais ? » : un petit service d'abord, puis une place libre.
	var d: Dictionary = Db.dialogues[who]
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
	var l: Array = d.rester
	var nodes := {}
	for i in l.size():
		var n := Db._line(l[i])
		if i < l.size() - 1:
			n["suite"] = "l%d" % (i + 1)
		else:
			n["choix"] = [{"t": "Je m'occupe de ta maison !", "vers": "action:rester:oui"}, {"t": "Finalement, plus tard"}]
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
