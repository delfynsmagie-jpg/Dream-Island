class_name Porte
extends RefCounted
## La porte d'une partie privée : y entrer, y revenir, et prendre la suite quand celui qui l'anime s'en va. La partie n'appartient
## à aucun téléphone. On cherche toujours dans le même ordre :
##   1. quelqu'un l'anime sur le même Wi-Fi : on le rejoint ;
##   2. quelqu'un l'anime au bout d'internet : on le rejoint aussi ;
##   3. personne : on l'anime soi-même, avec la plus récente des deux copies, celle du serveur ou la sienne.

const PATIENCE := 1.9                ## on écoute ce temps-là sur le Wi-Fi avant de croire que personne n'y est
const OPENING := 7.0                 ## un code tout neuf : celui qui l'a donné finit peut-être d'ouvrir, on refrappe pendant ce temps-là
const LONGEST := 9.0                 ## sans réponse d'internet après ce temps-là, on fait sans
const RANG := 1.6                    ## quand l'animateur disparaît, chacun attend un peu plus que le précédent avant de prendre la suite
const KEEP := 60.0                   ## l'île part sur le serveur toutes les minutes, si elle a changé
const AGAIN := [6.0, 15.0, 30.0, 60.0, 120.0]          ## internet ne répond pas : on y retourne de moins en moins souvent
const LOOK := 3.0                    ## l'animateur regarde si un autre n'anime pas la même île juste à côté

static var wifi_off := false         ## les essais : faire comme si chacun était chez soi
static var web_off := false          ## les essais automatiques ne parlent jamais au vrai serveur

var share: Partage
var scout := Recherche.new()
var busy := false                    ## on cherche, on entre, ou l'on prend la suite
var held: Array = []                 ## ceux qui se présentent pendant que l'île se prépare : [numéro, message]
var early: Array = []                ## ceux dont le téléphone arrive avant que l'île soit ouverte

var _door := ""                      ## réponse du serveur : « », « 1 » (à nous d'animer), « n » (quelqu'un anime), « x » (rien)
var _why := 0                        ## son code, quand il refuse
var _bytes = null                    ## l'île qu'il nous rend
var _keep_t := 0.0
var _kept := 0                       ## empreinte du dernier envoi
var _sending := 0
var _web_t := 0.0
var _fails := 0
var _look_t := 0.0
var _slept := 0
var _stop := false


func setup(s: Partage) -> void:
	share = s
	var w := share.tress
	w.opened.connect(func(id: int, _garde: Variant) -> void: _on_door("1" if id == 1 else "n", 0))
	w.cut.connect(_on_cut)
	w.web.fetched.connect(func(b: PackedByteArray) -> void: _bytes = b)
	w.web.kept.connect(_on_kept)


static func web_allowed() -> bool:
	return not web_off and Relais.url() != "" and Settings.get_v("multi") and Settings.get_v("salon_internet")


func code_room() -> String:
	return Salon.room(share.code)


# --- chercher ------------------------------------------------------------------------------------------------------------------

func seek(id: String, code: String, patience := PATIENCE, visitor := false) -> Dictionary:
	## Où est cette partie ? {"ou": "wifi", "f": île trouvée} ; {"ou": "web"} ; {"ou": "ici"} : le serveur nous laisse l'animer ;
	## {"ou": "seul"} : personne, et pas d'internet ; {"ou": "vide"} : aucune île n'a ce code (visiteur) ; {"ou": "non", "r": raison}. Le fil d'internet reste ouvert pour « web » et « ici ».
	share.tress.close()
	share.use(share.tress)
	scout.listen()
	_door = ""
	_why = 0
	if not web_allowed() or share.tress.knock(Salon.room(code), visitor) != OK:
		_door = "x"
	var t := 0.0
	var again := 0.0
	var tree := share.get_tree()
	while not _stop:
		await tree.process_frame
		t += minf(share.get_process_delta_time(), 0.12)
		scout.poll(share.get_process_delta_time())
		share.tress.web.poll()
		var f := nearby(id)
		if not f.is_empty():
			return {"ou": "wifi", "f": f}
		if t < patience and not (_door == "n" and t > 1.0):
			continue
		if _door == "x" and _why == Relais.VIDE:
			again += minf(share.get_process_delta_time(), 0.12)
			if t > OPENING or scout.found.values().any(func(o: Dictionary) -> bool: return o.get("salon", "") != "" and Protocole.same_version(o.version)):
				share.tress.close_web()
				return {"ou": "vide"}
			if again > 1.7:
				again = 0.0
				_door = ""
				_why = 0
				if share.tress.knock(Salon.room(code), true) != OK:
					_door = "x"
			continue
		if _door == "n":
			return {"ou": "web"}
		if _door == "1":
			return {"ou": "ici"}
		if _door == "x" or t > LONGEST:
			if _why == Relais.COMPLET:
				return {"ou": "non", "r": Protocole.Raison.COMPLET}
			share.tress.close_web()
			return {"ou": "seul"}
	return {"ou": "non", "r": 0}


func nearby(id: String) -> Dictionary:
	## Cette partie, animée par un autre téléphone sur le même Wi-Fi.
	if id == "" or wifi_off:
		return {}
	var s := Salon.sign(id)
	var best := {}
	for f: Dictionary in scout.found.values():
		if f.get("salon", "") == s and f.cle != share._key and Protocole.same_version(f.version) and (best.is_empty() or _better(f, best)):
			best = f
	return best


static func _better(a: Dictionary, b: Dictionary) -> bool:
	return int(a.tour) > int(b.tour) or int(a.tour) == int(b.tour) and String(a.cle) < String(b.cle)


func _on_door(what: String, code: int) -> void:
	_door = what
	_why = code
	if busy or share.role != "hote" or share.link != share.tress:
		return
	# on animait déjà, et la porte d'internet vient (enfin) de s'ouvrir
	if what == "1":
		_fails = 0
		_kept = 0
		_keep_t = 1.0
		if newer(share.tress.web.garde):
			_catch_up.call_deferred()
	elif what == "n":
		give_way.call_deferred()


func _on_cut(code: int) -> void:
	_door = "x"
	_why = code
	_sending = 0
	if share.role == "ami" and share.link == share.tress and share.by_web():
		if code >= Relais.RENVOI:
			share._on_left(1, code - Relais.RENVOI)
		elif share.stage in ["joue", "ile", "appel", "retour"]:
			share._on_left(1, 0)
	elif share.role == "hote":
		_web_t = AGAIN[mini(_fails, AGAIN.size() - 1)]
		_fails += 1


# --- entrer ---------------------------------------------------------------------------------------------------------------------

func enter(p: Dictionary) -> String:
	## Entre dans une partie privée : {slot, id, code} si l'on y est déjà venu, {code} sinon. Renvoie « », ou ce qui ne va pas.
	if busy:
		return "On y va déjà."
	var card: Dictionary = p.duplicate()
	if String(card.get("id", "")) == "":
		var known := Salon.by_code(card.code)
		if known != "":
			card = {"slot": known, "id": Jeu.peek(known).salon.id, "code": card.code}
	busy = true
	_stop = false
	var from := Jeu.slot
	if String(card.get("slot", "")) != "" and Jeu.slot_exists(card.slot):
		Jeu.use_slot(card.slot)          # on s'y présente avec le prénom et la tenue que l'on y a
	var why := await _enter(card)
	busy = false
	scout.stop()
	if why != "":
		share.tress.close()
		share.use(share.wifi)
		if Jeu.slot != from:
			Jeu.use_slot(from)
	return why


func _enter(p: Dictionary) -> String:
	var r := await seek(p.get("id", ""), p.code, PATIENCE, p.get("slot", "") == "")
	if _stop:
		return "Annulé."
	if r.ou == "non":
		return Protocole.RAISONS.get(int(r.r), "La partie n'a pas répondu.")
	if p.get("id", "") == "" and r.ou in ["seul", "ici", "vide"]:
		# première venue : on ne connaît pas encore le signe de l'île. On propose notre code à celles du Wi-Fi, une par une
		for f: Dictionary in ([] if wifi_off else scout.found.values()):
			if f.get("salon", "") != "" and Protocole.same_version(f.version) and await _try(f, p.code):
				return ""
		if _stop:
			return "Annulé."
	match String(r.ou):
		"wifi":
			return "" if await _try(r.f, p.code) else "Ton ami n'a pas répondu. Réessaie dans un instant."
		"web":
			share.tress.follow_web()
			share.role = "ami"
			share.stage = "appel"
			share._call = {"adresse": "", "port": 0, "code": p.code, "t": 20.0, "essais": 9}
			return "" if await _landed() else (share.refused_why if share.refused_why != "" else "Ton ami n'a pas répondu. Réessaie dans un instant.")
		"ici":
			var g: Dictionary = share.tress.web.garde
			if g.is_empty() and p.get("slot", "") == "":
				return "Aucune partie n'a ce code. Vérifie-le avec ton ami."
			return await _open(p, g)
	if r.ou == "vide":
		return "Aucune partie n'a ce code. Vérifie-le avec ton ami."
	if p.get("slot", "") == "":
		return "On ne trouve pas cette partie. Il faut internet, ou le même Wi-Fi que ton ami."
	return await _open(p, {})


func _try(f: Dictionary, code: String) -> bool:
	## Frappe chez quelqu'un du même Wi-Fi.
	share.refused_why = ""
	if share.tress.join(f.adresse, int(f.port)) != OK:
		return false
	share.role = "ami"
	share.stage = "appel"
	share._call = {"adresse": f.adresse, "port": int(f.port), "code": code, "t": Partage.WAIT, "essais": 0}
	return await _landed()


func _landed() -> bool:
	## Vrai dès que l'île arrive ; la suite (l'installer, accoster) se fait toute seule.
	var quiet := 0.0
	while share.role == "ami" and share.stage in ["appel", "retour"]:
		await share.get_tree().process_frame
		quiet = quiet + minf(share.get_process_delta_time(), 0.12) if not share.link.active() else 0.0
		if quiet > 1.5 and share.role == "ami" and share.stage in ["appel", "retour"]:
			share._go_home(Protocole.Raison.PERDUE)      # la ligne s'est fermée sans un mot : on n'attend pas pour toujours
	return share.role == "ami"


func _open(p: Dictionary, garde: Dictionary) -> String:
	## Personne n'y est : on ouvre l'île soi-même, avec la copie la plus récente.
	var got := {}
	if not garde.is_empty() and (p.get("slot", "") == "" or newer(garde, Jeu.peek(p.slot).get("salon", {}))):
		if int(garde.v) > Jeu.VERSION:
			return "Un ami y joue avec une version plus récente. Mets d'abord ton jeu à jour."
		got = await _fetch()
		if got.is_empty() and p.get("slot", "") == "":
			return "L'île n'est pas bien arrivée. Réessaie dans un instant."
	if p.get("slot", "") == "":
		var id := String(Salon.clean_card(got.salon).id)
		if Salon.mask(Settings.me()) in Salon.clean_card(got.salon).bannis:
			return Protocole.RAISONS[Protocole.Raison.BLOQUE]
		p["slot"] = Salon.slot_of(id)
	if Jeu.slot == p.slot and Jeu.has_save:
		pass
	elif not Jeu.slot_exists(p.slot):
		Jeu.join_salon(String(Salon.clean_card(got.salon).id), bool(got.etat.world.get("creatif", 0)))
	else:
		Jeu.use_slot(p.slot)
	if not got.is_empty():
		_adopt(got)
	Jeu.save_game()
	share.main.host_from_title("")
	return ""


func newer(garde: Dictionary, card: Dictionary = Salon.card()) -> bool:
	## La copie du serveur contient des choses que la nôtre ignore.
	return not garde.is_empty() and int(garde.rev) > int(card.get("rev", 0))


func _fetch() -> Dictionary:
	_bytes = null
	share.tress.web.fetch()
	var t := 0.0
	while _bytes == null and t < 12.0 and share.tress.web.active():
		await share.get_tree().process_frame
		t += minf(share.get_process_delta_time(), 0.12)
		share.tress.web.poll()
	var d := Salon.from_bytes(_bytes) if _bytes is PackedByteArray else {}
	return d if not d.is_empty() and Salon.readable(d) else {}


func _adopt(d: Dictionary) -> void:
	## L'île gardée devient la nôtre. Si l'on avait beaucoup joué de son côté pendant ce temps, la nôtre l'emporte.
	var told := Salon.told()
	var rev := int(share.tress.web.garde.get("rev", 0))
	if not Salon.card().is_empty() and int(Jeu.state.day) > Protocole.num(d.get("jour"), 0, 999999) and int(Salon.card().get("seul", 0)) == 1:
		Salon.card()["rev"] = rev
		return
	Salon.adopt(d)
	Salon.card()["rev"] = rev
	if not told.is_empty() and not Jeu.state.world.has("creatif"):
		Avancee.accept({}, told, true)
	Salon.forget_told()


func cancel() -> void:
	_stop = true
	if share.role == "ami" and share.stage in ["appel", "retour"]:
		share.hang_up()


# --- pendant que l'on anime --------------------------------------------------------------------------------------------------------

func opened() -> void:
	## L'île vient de s'ouvrir ici.
	_keep_t = 4.0
	_kept = 0
	_sending = 0
	_look_t = LOOK
	_web_t = 0.0
	_fails = 0
	scout.listen()


func frame(delta: float) -> void:
	if busy or share.role != "hote" or share.link != share.tress or not Salon.on():
		return
	scout.poll(delta)
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = LOOK
		var f := nearby(String(Salon.card().id))
		if not f.is_empty() and _better(f, {"tour": Salon.card().tour, "cle": share._key}):
			give_way.call_deferred()
			return
	var w := share.tress.web
	if not w.active():
		_web_t -= delta
		if _web_t <= 0.0 and web_allowed():
			_web_t = 60.0
			if share.tress.knock(code_room()) != OK:
				_on_cut(0)
		return
	if not web_allowed():
		share.tress.close_web()
		return
	_keep_t -= delta
	if _keep_t <= 0.0 and w.hosting and not share.main._busy:
		_keep_t = KEEP
		push()


func push() -> void:
	## Confie l'île au serveur, si elle a changé depuis la dernière fois.
	var w := share.tress.web
	if not w.active() or not w.hosting or Jeu.guest() or not Salon.on() or _sending > 0 or newer(w.garde):
		return
	var d := Salon.pack()
	var mark := hash([d.etat, d.salon.gens, d.salon.code])
	if mark == _kept:
		return
	if w.keep(Salon.to_bytes(d), int(Salon.card().tour)):
		_sending = mark


func _on_kept(rev: int) -> void:
	if _sending == 0:
		return
	if rev > 0 and Salon.on():
		_kept = _sending
		Salon.card()["rev"] = rev
		Salon.card()["seul"] = 0
		share.tress.web.garde = {"rev": rev, "taille": 0, "tour": int(Salon.card().tour), "v": Jeu.VERSION, "maj": 0}
		Salon.forget_told()
	_sending = 0


func alone() -> bool:
	## Vrai quand ce que l'on réussit n'est encore connu que de ce téléphone.
	return Salon.on() and share.stage != "joue" and not (share.role == "hote" and share.tress.web.active() and share.tress.web.hosting)


func paused() -> void:
	## Le téléphone passe à autre chose : l'île part tout de suite sur le serveur, au cas où l'on ne reviendrait pas.
	_slept = Time.get_ticks_msec()
	if share.role == "hote" and share.link == share.tress:
		push()
		share.tress.web.poll()


func _catch_up() -> void:
	## On animait sans internet, et l'île a vécu ailleurs entre-temps : on la reprend là où elle en est, et l'on y raconte la nôtre.
	if busy or share.role != "hote" or share.main._busy or Jeu.away():
		_door = "1"
		share.tress.close_web()
		_web_t = 5.0
		return
	busy = true
	var got := await _fetch()
	if not got.is_empty() and share.role == "hote":
		await _curtain(true)
		if Jeu.guest():
			Salon.settle()
		_adopt(got)
		share.tress.wifi.send_all(Protocole.M.FIN, {"r": Protocole.Raison.RELAIS}, share.tress.wifi._peers.keys())
		share.tress.wifi.flush()
		for id: int in share.friends.keys():
			share.see_off(id, true)
		await _show_again()
		await _curtain(false)
	busy = false
	_kept = 0


func give_way() -> void:
	## Un autre téléphone anime déjà cette île : on lui laisse la main, et l'on continue chez lui.
	if busy or share.role != "hote" or Jeu.away():
		return
	if share.main._busy or share.main.mode == Main.Mode.CHARGEMENT:
		await share.get_tree().create_timer(2.0).timeout
		if share.role == "hote" and not busy and not Jeu.away():
			give_way()
		return
	share.main.save()
	share.link.send_all(Protocole.M.FIN, {"r": Protocole.Raison.RELAIS}, share.friends.keys())
	share.link.flush()
	lost(true, 0)


# --- l'animateur n'est plus là ------------------------------------------------------------------------------------------------------

func rank() -> int:
	## Combien d'amis passent avant nous pour prendre la suite.
	return share.friends.keys().filter(func(id: int) -> bool: return id != 1 and id < share.me).size()


func lost(told: bool, place := -1) -> void:
	## La liaison est tombée, ou l'animateur a dit au revoir. On le retrouve, on en trouve un autre, ou l'on prend la suite.
	if busy:
		return
	busy = true
	_stop = false
	var k := rank() if place < 0 else place
	var id := String(Salon.card().get("id", ""))
	var code := String(Salon.card().get("code", ""))
	if Jeu.guest():
		share.main.save()
	share.drop_all()
	share.role = "ami"
	share.stage = "retour"
	share._call = {}                     # on cherche encore où frapper
	share.main.hud.hint("On garde l'île ouverte…" if told else "La liaison a sauté. On se retrouve…", 25.0)
	share.changed.emit()
	if k > 0 or not told:
		await share.get_tree().create_timer(0.4 + (0.6 if told else 1.0) * mini(k, 4)).timeout
	var tries := 1 if told else 2
	var where := {}
	while tries > 0 and not _stop:
		tries -= 1
		where = await seek(id, code, 0.8 + RANG * k if told else 2.2 + RANG * k)
		if where.ou in ["wifi", "web"]:
			share.role = "ami"
			share.stage = "retour"
			if where.ou == "web":
				share.tress.follow_web()
				share._call = {"adresse": "", "port": 0, "code": code, "t": 9.0, "essais": 9}
			elif share.tress.join(where.f.adresse, int(where.f.port)) == OK:
				share._call = {"adresse": where.f.adresse, "port": int(where.f.port), "code": code, "t": 5.0, "essais": 9}
			if await _landed():
				busy = false
				scout.stop()
				share.main.hud.clear_hint()
				return
			if share.refused_for in [Protocole.Raison.BLOQUE, Protocole.Raison.RETIRE, Protocole.Raison.COMPLET]:
				busy = false
				scout.stop()
				share.leave_visit(Protocole.RAISONS[share.refused_for])
				return
			tries = maxi(tries, 0)
		elif where.ou == "ici" or where.ou == "seul" and tries == 0:
			break
	scout.stop()
	share.main.hud.clear_hint()
	if not _stop and share.main.mode != Main.Mode.TITRE:
		await _take_over()
	busy = false
	_serve()


func _take_over() -> void:
	## C'est à ce téléphone d'animer l'île. Il en a une copie entière : tout le monde la retrouve comme elle était.
	var main := share.main
	while main._busy:
		await main.get_tree().process_frame
	if _stop or Jeu.dream() or main.mode == Main.Mode.TITRE:
		return                           # parti en voyage, ou en ville, pendant que l'on cherchait : l'île se retrouvera au retour
	await _curtain(true)
	var late := Ouvrages.skew
	Salon.settle()
	var turn := int(Salon.open_card().tour) + 1
	Clock.guided = false
	Clock.home()                         # désormais, c'est à la montre de ce téléphone que l'île vit
	Ouvrages.skew = 0.0
	for o: Dictionary in Ouvrages._records():
		o["fin"] = int(o.fin) - roundi(late)
	share.stage = ""
	share.role = ""
	if newer(share.tress.web.garde):
		var got := await _fetch()
		if not got.is_empty():
			_adopt(got)
	Salon.card()["tour"] = maxi(turn, int(Salon.card().tour))
	share.open_island()
	await _show_again()
	main.save()
	await _curtain(false)
	main.hud.toast("C'est ton téléphone qui garde l'île ouverte", Style.icon("ile"))


func _show_again() -> void:
	## L'île de tous, reconstruite d'après la copie de ce téléphone. On reste où l'on était, si la place est libre.
	var main := share.main
	var at := main.player.pos2()
	JeuxAmis.tidy(Jeu.monde)
	await main.travel.show_island("")
	if not main.walk.blocked(at, 0.2) and main.data.id() == "":
		main.player.teleport(at)
		main.cam.snap()


func _curtain(shut: bool) -> void:
	var main := share.main
	if shut:
		main._busy = true
		main.player.locked = true
		main.voile.aim(Vector2(0.5, 0.5))
		await main.voile.close(0.5)
		main.mode = Main.Mode.CINEMATIQUE
		main.close_windows()
		main.hud.set_visible_hud(false)
		if main.player.sitting:
			main.player.stand_up()
		if main.inside:
			main._leave_room_now()
		return
	await main.voile.open(0.7)
	main._busy = false
	main._start_controls()
	main.refresh_action()
	main._refresh_goal()


func _serve() -> void:
	## L'île est prête : ceux qui attendaient devant la porte entrent.
	var l := held
	held = []
	for x: Array in l:
		if share.friends.has(x[0]) and share.friends[x[0]].etat == "inconnu":
			share._greet(x[0], x[1])


# --- partir un moment, revenir ---------------------------------------------------------------------------------------------------------

func step_out() -> void:
	## On quitte l'île pour un voyage ou la grande ville. Les autres y restent : l'un d'eux l'anime s'il le faut.
	if not Salon.on() or share.role == "":
		return
	if Jeu.guest():
		share._flush_deeds()
		share.link.flush()
		Salon.settle()
		Clock.guided = false
		Clock.home()
		Ouvrages.skew = 0.0
	else:
		push()
	share.close()


func come_back() -> bool:
	## De retour, derrière le voile : vrai si des amis animent l'île (elle s'installe toute seule), faux si l'on rentre chez soi.
	if not Salon.on() or not Settings.get_v("multi"):
		return false
	busy = true
	_stop = false
	var c := Salon.card()
	var r := await seek(String(c.id), String(c.code), 1.4)
	var joined := false
	if r.ou == "wifi":
		joined = await _try(r.f, c.code)
	elif r.ou == "web":
		share.tress.follow_web()
		share.role = "ami"
		share.stage = "appel"
		share._call = {"adresse": "", "port": 0, "code": c.code, "t": 12.0, "essais": 9}
		joined = await _landed()
	elif r.ou == "ici" and newer(share.tress.web.garde):
		var got := await _fetch()
		if not got.is_empty():
			_adopt(got)
	scout.stop()
	busy = false
	if not joined:
		share.role = ""
		share.stage = ""
	return joined
