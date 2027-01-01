class_name Immeuble
extends Systeme
## Les Hauts-de-Forme : l'ascenseur, l'appartement que l'on achète, et les voisins. Un joueur de la ville peut monter chez un autre si sa
## porte est ouverte, ou sonner. La fiche de l'appartement est envoyée à celui qui entre, et elle est remise au propre à l'arrivée.

const ATTENTE := 24.0                ## on ne fait pas le pied de grue plus longtemps devant une porte

var doors := {}                      ## joueur -> sa porte : 0 ouverte, 1 on sonne, 2 fermée
var at := {}                         ## joueur -> chez qui il est : « » s'il n'est dans aucun appartement
var ringing := 0                     ## on attend la réponse de ce joueur
var panel: AscenseurPanel

var _wait := 0.0
var _watch := 0.0
var _told := 0                       ## ce que les visiteurs ont déjà vu de chez nous
var _asked := {}                     ## joueur -> quand il a sonné
var _q: Question
var _quiet := {}


func tell(d: Dictionary) -> void:
	main.share.live_say(d.merged({"m": "voisin"}))


func mates() -> Dictionary:
	return main.share.pals() if Jeu.in_town() else {}


func name_of(id: int) -> String:
	return String(mates().get(id, {}).get("nom", "?"))


func me() -> int:
	return main.share.my_number()


static func home_key(id: int) -> String:
	return "j%d" % id


func where_i_am() -> String:
	## L'appartement où je suis, dit d'une façon que tout le monde comprend.
	if not main.inside or main.room == null or main.room.lieu != Appart.LIEU:
		return ""
	return home_key(me()) if Appart.mine() else Appart.host


func with_me(id: int) -> bool:
	## Ce joueur est-il dans le même appartement que moi ?
	return where_i_am() != "" and at.get(id, "") == where_i_am()


# --- l'ascenseur ---------------------------------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	if i.kind != "ascenseur":
		return false
	open_lift()
	return true


func open_lift() -> void:
	if main.panel != null or main._busy:
		return
	if not mates().is_empty():
		tell({"e": "qui"})
	Son.play("sonnette", -6.0, 1.3)
	panel = AscenseurPanel.new()
	panel.flats = self
	main._open_panel(panel)


func go_up(who: String, sheet := {}, name_ := "") -> void:
	## Monte chez soi, à l'appartement témoin, ou chez un joueur dont on a reçu la fiche.
	if main._busy:
		return
	Appart.host = who
	Appart.name_ = name_
	Appart.copy = Appart.show_flat() if who == Appart.TEMOIN else sheet
	if is_instance_valid(panel):
		panel.close()
		await get_tree().process_frame
	Son.play("grande_porte", -8.0, 1.5)
	main._go_in(Appart.LIEU)


func ask_in(id: int) -> void:
	## Demande à entrer : la porte est ouverte, ou il faut que l'autre réponde.
	if ringing != 0 or not mates().has(id):
		return
	ringing = id
	_wait = ATTENTE if int(doors.get(id, 0)) == 1 else 7.0
	tell({"e": "entrer", "q": id})
	Son.play("sonnette", -3.0)
	if is_instance_valid(panel):
		panel.refresh()


func buy() -> bool:
	if Appart.owned():
		return false
	if not Appart.buy():
		Son.play("refus", -6.0)
		main.hud.toast("Il te manque %d piécettes" % (Appart.PRIX - int(Jeu.state.songes)), Style.icon("songe"))
		return false
	Son.play("succes", -3.0)
	main.save()
	return true


func set_door(k: int) -> void:
	Jeu.state.appart["porte"] = k
	if not mates().is_empty():
		tell({"e": "ici", "p": k})
	main.save()


# --- en entrant, en sortant ------------------------------------------------------------------------------------------------------------------------------

func room_ready(r: Interieur) -> void:
	Appart.here = r.lieu == Appart.LIEU
	_say_where()
	if not Appart.here:
		return
	if Maisons.has("hauts_forme") and Passeport.stamp("hauts_forme"):
		main.news.push("Nouveau tampon : Les Hauts-de-Forme", Style.icon("tampon"), [[Style.icon("passeport"), "Ton passeport de la ville : %d / %d" % [Passeport.count(), Maisons.TOUTES.size()]]], Style.SOLEIL)
		_reward.call_deferred()
	if Appart.mine():
		_told = hash(Appart.store())
		if Appart.count() == 0 and not Jeu.flag("appart_vide"):
			Jeu.set_flag("appart_vide")
			main.news.push("Bienvenue chez toi", Style.icon("cle"), [[Style.icon("marteau"), "Le marteau, en haut, ouvre la décoration"], [Style.icon("reserve"), "Tu poses ce que tu as dans ta réserve, comme à la maison"], [Style.icon("porte"), "Dans l'ascenseur, tu choisis si ta porte est ouverte"]], Style.LAVANDE, 7.0)
		_visit_of_the_day()
	elif Appart.host != Appart.TEMOIN:
		main.news.push("Chez %s" % Appart.name_, Style.icon("maison"), [[Style.icon("coeur"), "Tu aimes ? Laisse-lui un cœur, dans l'ascenseur"]], Style.ROSE if "ROSE" in Style else Style.CORAIL, 4.0)
	_settle_gifts.call_deferred()


func _reward() -> void:
	await main._wait(2.0)
	Passeport.reward(main)


func room_left() -> void:
	if not Appart.here:
		return
	Appart.here = false
	_settle_gifts()
	if not mates().is_empty():
		tell({"e": "chez", "q": ""})


func _say_where() -> void:
	if not mates().is_empty():
		tell({"e": "chez", "q": where_i_am()})


func _settle_gifts() -> void:
	## Les cadeaux du concierge, quand l'appartement se remplit.
	while Appart.gift() != "":
		var id := Appart.take_gift()
		main.news.push("Un cadeau de Monsieur Paillasson", Db.icon(id), [[Style.icon("cadeau"), "%s : dans ta réserve" % Db.items[id].nom], [Style.icon("meuble"), "Plus l'appartement est meublé, plus le concierge est généreux"]], Style.SOLEIL, 5.0)
		Son.play("cadeau", -3.0)


func _visit_of_the_day() -> void:
	## Seul aussi, on a de la visite : chaque jour, un habitant de la ville passe voir, si l'appartement est un peu meublé.
	var s := Appart.store()
	if Appart.count() < 5 or String(s.get("jour", "")) == Plaisirs.today():
		return
	s["jour"] = Plaisirs.today()
	s["coeurs"] = int(s.get("coeurs", 0)) + 1
	var l: Array = Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.townie(w))
	var who: String = l[absi(hash(Plaisirs.today())) % l.size()]
	main.hud.toast("%s est passé voir : un cœur de plus pour ton appartement" % Db.habitants[who].nom, Style.icon("coeur"))


func heart(id: int) -> void:
	## Un cœur pour l'appartement de ce joueur, une fois par jour.
	var k := "%s|%s" % [name_of(id), Plaisirs.today()]
	if _quiet.has(k):
		main.hud.toast("Tu lui as déjà laissé un cœur aujourd'hui", Style.icon("coeur"))
		return
	_quiet[k] = true
	tell({"e": "coeur", "q": id})
	Son.play("coeur", -3.0)
	main.hud.toast("Un cœur pour %s" % name_of(id), Style.icon("coeur"))


# --- les voisins ---------------------------------------------------------------------------------------------------------------------------------------------

func hears(from: int, d: Dictionary) -> void:
	if not mates().has(from):
		return
	match Protocole.text(d.get("e"), 8):
		"qui":
			if Appart.owned():
				tell({"e": "ici", "q": from, "p": int(Appart.store().porte)})
			if where_i_am() != "":
				tell({"e": "chez", "q": where_i_am()})
		"ici":
			doors[from] = Protocole.num(d.get("p"), 0, 2)
			if is_instance_valid(panel):
				panel.refresh()
		"chez":
			var was := String(at.get(from, ""))
			at[from] = Protocole.text(d.get("q"), 12)
			if at[from] != "" and at[from] != was and at[from] == where_i_am():
				tell({"e": "chez", "q": where_i_am()})       # il vient d'entrer : il doit savoir que je suis là
				if Appart.mine():
					main.hud.toast("%s entre chez toi" % name_of(from), Style.icon("porte"))
			main.share._place_friends()
		"entrer":
			if Protocole.num(d.get("q"), 0, 1 << 30) == me():
				_someone_rings(from)
		"fiche":
			_got_sheet(from, d)
		"non":
			if Protocole.num(d.get("q"), 0, 1 << 30) == me() and ringing == from:
				_give_up("%s n'ouvre pas pour l'instant" % name_of(from))
		"coeur":
			if Protocole.num(d.get("q"), 0, 1 << 30) == me() and Appart.owned():
				var s := Appart.store()
				var k := "%s|%s" % [name_of(from).left(24), Plaisirs.today()]
				if not s.amis.has(k):
					if s.amis.size() > 200:
						s.amis.clear()
					s.amis[k] = 1
					s["coeurs"] = int(s.get("coeurs", 0)) + 1
					main.hud.toast("%s adore ton appartement" % name_of(from), Style.icon("coeur"))
					Son.play("coeur", -5.0)


func _someone_rings(from: int) -> void:
	if not Appart.owned() or int(Appart.store().porte) == 2:
		tell({"e": "non", "q": from})
		return
	if int(Appart.store().porte) == 0:
		_send_to(from)
		return
	if Time.get_ticks_msec() - int(_asked.get(from, -60000)) < 20000 or is_instance_valid(_q) or main.mode != Main.Mode.JEU or main.panel != null or main._busy:
		tell({"e": "non", "q": from})
		return
	_asked[from] = Time.get_ticks_msec()
	Son.play("sonnette", -1.0)
	_q = Question.new("Dring !", "%s sonne à la porte de ton appartement." % name_of(from), "Laisser entrer", "Pas maintenant")
	var said := {"ok": false}
	_q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main._open_panel(_q)
	await _q.closed
	_q = null
	if mates().has(from):
		if said.ok:
			_send_to(from)
		else:
			tell({"e": "non", "q": from})


func _send_to(id: int) -> void:
	tell({"e": "fiche", "q": id, "b": Appart.pack(Appart.store())})


func _got_sheet(from: int, d: Dictionary) -> void:
	var s := Appart.unpack(d.get("b"))
	if s.is_empty():
		return
	if Protocole.num(d.get("q"), 0, 1 << 30) == me() and ringing == from:
		ringing = 0
		if main.inside and main.room != null and main.room.lieu in ["hauts_forme", Appart.LIEU]:
			go_up(home_key(from), s, name_of(from))
	elif Appart.here and Appart.host == home_key(from) and not main._busy:
		# il redécore pendant que l'on est chez lui : on le voit
		Appart.copy = s
		main.room.show_look(int(s.papier), int(s.sol))
		if main.player.sitting:
			main._stand_up()
		main.room.poses.load_store(s.poses)
		main.room.walk.build_grid()


func _give_up(why: String) -> void:
	ringing = 0
	main.hud.toast(why, Style.icon("porte"))
	if is_instance_valid(panel):
		panel.refresh()


func tick(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	if main == null:
		return
	if ringing != 0:
		_wait -= delta
		if _wait <= 0.0 or not mates().has(ringing):
			_give_up("Personne ne répond")
	if not Appart.here:
		return
	_watch -= delta
	if _watch > 0.0:
		return
	_watch = 1.6
	if Appart.mine() and not at.is_empty():
		var h := hash(Appart.store())
		if h != _told and at.keys().any(func(id: int) -> bool: return mates().has(id) and at[id] == where_i_am()):
			_told = h
			tell({"e": "fiche", "q": 0, "b": Appart.pack(Appart.store())})
	elif Appart.host.begins_with("j") and not mates().has(int(Appart.host.trim_prefix("j"))) and not main._busy and main.mode == Main.Mode.JEU:
		# il est parti de la ville : son appartement se referme, et l'on redescend
		main.hud.toast("%s est parti : on redescend" % Appart.name_, Style.icon("porte"))
		main._go_in("hauts_forme")


func drop(id: int) -> void:
	doors.erase(id)
	at.erase(id)
	if is_instance_valid(panel):
		panel.refresh()


func clear() -> void:
	doors.clear()
	at.clear()
	ringing = 0
	_asked.clear()
