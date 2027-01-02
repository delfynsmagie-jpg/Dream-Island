class_name Assemblee
extends RefCounted
## Se retrouver à Belle-Étoile. Sur le même Wi-Fi, les joueurs qui sont en ville se voient sans code ni invitation : le premier
## arrivé anime la ville (ses habitants, pour tout le monde), les autres le rejoignent. S'il rentre chez lui, un autre prend la
## suite aussitôt, sans rien demander à personne. Chacun garde son sac, ses piécettes et sa partie. On n'y parle qu'avec des
## phrases toutes faites, et l'on peut ne plus voir quelqu'un d'un seul geste.
##
## Si un adulte l'a permis (Réglages, Famille), la ville s'ouvre aussi aux joueurs qui ne sont pas là, par internet (Relais).
## C'est là que l'on va d'abord : tous les joueurs du jeu sont dans la même ville, et une deuxième n'ouvre que lorsqu'elle est
## pleine. Sans internet, ou si un adulte l'a fermé, on se retrouve entre joueurs du même Wi-Fi.
##
## Vingt joueurs par ville, et quatre de ces places ne vont qu'à des amis. Une partie privée arrive ensemble : le premier choisit une ville
## où tout le monde tient, les autres l'y retrouvent. On rejoint un ami là où il est (voir Visites) ; si sa ville est pleine, il choisit :
## en ouvrir une autre tous les deux, ou rester, et l'on est prévenu dès qu'une place se libère. En créatif, la ville n'a pas de joueurs.

const CODE := "BELLE-ETOILE"         ## le même pour tous : la ville est ouverte, ce sont ses règles qui protègent
const SEEK := 1.7                    ## on écoute ce temps-là avant d'animer la ville soi-même
const AGAIN := 2.8                   ## et celui-ci après une coupure : un autre joueur a peut-être déjà pris la suite
const ANSWER := 4.0
const AVOID := 25.0                  ## une ville qui n'a pas voulu de nous, ou ne répond pas : on la laisse tranquille
const AVOID_LONG := 900.0            ## celle de quelqu'un qui ne veut plus nous voir : bien plus longtemps
const WEB_AGAIN := [60.0, 180.0, 600.0]                ## internet ne répond pas : on réessaie de moins en moins souvent
const ALONE := 90.0                  ## seul dans une ville ouverte par internet : on va voir si la première a de la place
const LOOK := 2.0                    ## celui qui anime regarde de temps en temps si une autre ville s'est ouverte à côté
const PATIENCE := 900000             ## on attend une place devant une ville pleine un quart d'heure, pas plus (ms)

signal settled(ville: String)        ## on est dans une ville, par internet : voici son nom

static var anywhere := false         ## pour les essais : se retrouver même sans Wi-Fi, entre deux jeux du même appareil

var share: Partage
var on := false
var step := ""                       ## « », « cherche », « appel », « anime », « suit »
var scout := Recherche.new()         ## guette les autres villes pendant que l'on anime la sienne

var token := ""                      ## prouve à celui qui anime que c'est bien nous qui revenons ; nouveau à chaque voyage

var _t := 0.0
var _avoid := {}                     ## clé d'une ville -> jusqu'à quand (ms) ; « r:… » pour celles d'internet
var _target := {}
var _web_after := 0                  ## internet n'a pas répondu : pas avant cet instant (ms)
var _web_fails := 0
var _alone := 0.0

var city := ""                       ## le nom de la ville où l'on est, par internet : « 19-2 »
var line := Relais.new()             ## la file d'attente, devant une ville pleine
var _to := ""                        ## la ville où quelqu'un nous attend : celle-là, et aucune autre
var _ticket := ""                    ## le signe qui nous y garde une place : celui de notre groupe, ou celui qu'un ami nous a donné
var _band := 1                       ## combien nous arrivons ensemble
var _who := {}                       ## celui que l'on rejoint : {nom, fil et id (un ami de la partie), ou cle (un ami de la liste)}
var _wait := {}                      ## la place que l'on attend : {ville, jeton, nom, fin, encore}
var _card: CarteDemande


func setup(s: Partage) -> void:
	share = s
	share.web.opened.connect(_web_opened)
	share.web.cut.connect(_web_cut)
	line.calm = true
	line.freed.connect(_line_free)
	line.cut.connect(func(code: int) -> void:
		if not _wait.is_empty():
			if code == Relais.COMPLET:
				_wait = {}               # déjà dix personnes devant la porte
			else:
				_wait.encore = 6.0)


# --- questions simples -----------------------------------------------------------------------------------------------------

static func allowed() -> bool:
	## Ouvert par les parents (Réglages, Famille), et un Wi-Fi sous la main, ou internet s'ils l'ont permis.
	return Settings.get_v("multi") and Settings.get_v("ville_multi") and Jeu.state.get("started", false) and not Jeu.state.get("vitrine", false) and not Jeu.state.get("world", {}).get("creatif", 0) and (anywhere or web_allowed() or not Recherche.addresses().is_empty())


static func web_allowed() -> bool:
	return Relais.url() != "" and Settings.get_v("ville_internet")


static func loose_slot() -> bool:
	## Une partie où tout est gratuit : ses objets ne s'échangent pas en ville.
	return bool(Jeu.state.get("world", {}).get("creatif", 0)) or bool(Jeu.state.get("vitrine", false))


static func mask(moi: String) -> String:
	## Un signe pour se reconnaître d'une fois sur l'autre, sans montrer son vrai numéro à des inconnus.
	return ("ville|" + moi).sha256_text().left(16) if moi != "" else ""


static func muted(sign_: String) -> bool:
	## Caché en ville, ou bloqué un jour sur une île : dans ce cas on connaît son numéro, et son signe s'en déduit.
	return sign_ != "" and Settings.get_v("bloques").any(func(x: String) -> bool: return x == "v:" + sign_ or not x.begins_with("v:") and mask(x) == sign_)


func others() -> Array:
	## Les joueurs présents, sauf soi : [{id, nom, noeud…}].
	return share.friends.keys().filter(func(id: int) -> bool: return share.friends[id].etat == "joue")


func can_trade(id: int) -> bool:
	return not on or not loose_slot() and not bool(share.friends.get(id, {}).get("libre", false))


# --- arriver, repartir -------------------------------------------------------------------------------------------------------

func enter(near := "", ticket := "", who := {}) -> void:
	## « near » : la ville où un ami nous attend, « 19-2 » ; « ticket » : ce qui nous y garde une place ; « who » : cet ami (voir _who).
	if on or not Jeu.in_town() or not allowed():
		return
	share.close()
	on = true
	token = Crypto.new().generate_random_bytes(8).hex_encode()
	_avoid.clear()
	_plan(near, ticket, who)
	_web_after = 0
	_web_fails = 0
	_seek(0.05 if web_allowed() else SEEK)      # par internet d'abord : tous les joueurs du jeu sont dans la même ville


static func named(v: String) -> bool:
	## Un nom de ville où l'on peut se rendre : notre version, et un numéro raisonnable.
	return v.get_slice_count("-") == 2 and v.get_slice("-", 0) == str(Relais.room()) and v.get_slice("-", 1).is_valid_int() and v.get_slice("-", 1).to_int() in range(1, 61)


static func fresh_ticket() -> String:
	return Crypto.new().generate_random_bytes(9).hex_encode()


static func band_ticket() -> String:
	## Le même pour tous ceux d'une partie privée, et personne d'autre ne peut le deviner.
	var c := Salon.card()
	return ("groupe|%s|%s" % [c.get("id", ""), c.get("code", "")]).sha256_text().left(20)


func _plan(near := "", ticket := "", who := {}) -> void:
	_to = near if named(near) else ""
	_ticket = ticket
	_who = who if _to != "" else {}
	_band = 1
	if _to == "" and Salon.on():
		# ceux d'une partie privée restent ensemble : où est le premier, ou combien serons-nous ?
		_ticket = band_ticket()
		var f := share.calls.gathered()
		if not f.is_empty() and named(f.v):
			_to = f.v
			_who = {"nom": f.nom, "fil": true, "id": f.id}
		else:
			_band = clampi(share.calls.online().size() + 1, 1, Protocole.JOUEURS)


func go_to(v: String, ticket := "", who := {}) -> void:
	## On est déjà en ville : on passe dans une autre, où quelqu'un nous attend.
	if not on:
		enter(v, ticket, who)
		return
	if not named(v) or v == city and share.by_web():
		return
	_leave_here()
	_plan(v, ticket, who)
	_seek(0.05)


func move_together(n: int, ticket: String) -> String:
	## On change de ville à plusieurs : une ville où tout le monde tient, et les autres places sont retenues. Rend son nom, vide si l'on n'a pas pu.
	var was := city
	_leave_here()
	_avoid["r:" + was] = Time.get_ticks_msec() + int(AVOID * 1000.0)
	_plan()
	_to = ""
	_who = {}
	_band = n
	_ticket = ticket
	_seek(0.05)
	var end := Time.get_ticks_msec() + 14000
	while on and Time.get_ticks_msec() < end and not (step in ["anime", "suit"] and share.by_web()):
		await share.get_tree().process_frame
	return city if on and share.by_web() and city != was else ""


func _leave_here() -> void:
	## On s'en va de cette ville-ci sans en rentrer : ceux qui restent sur le même Wi-Fi nous suivent.
	if share.hosting() and not share.by_web() and not share.friends.is_empty():
		share.link.send_all(Protocole.M.FIN, {"r": Protocole.Raison.DEMENAGE}, share.friends.keys())
		share.link.flush()
	share.hang_up()
	share.main.folk.recast()
	city = ""
	_avoid.clear()
	_web_after = 0
	_web_fails = 0


func stop() -> void:
	## On quitte la ville, ou un parent vient de fermer les rencontres.
	if not on:
		return
	on = false
	step = ""
	city = ""
	_to = ""
	_who = {}
	_target = {}
	_drop_card()
	scout.stop()


func waiting() -> bool:
	return on and step in ["cherche", "internet", "appel"]


func _seek(t: float) -> void:
	step = "cherche"
	_t = t
	scout.listen()                       # on repart de zéro : seules les réponses fraîches comptent


func _best() -> Dictionary:
	## La ville à rejoindre : la même version, de la place, et la plus petite clé. Tout le monde choisit ainsi la même.
	var now := Time.get_ticks_msec()
	var best := {}
	for f: Dictionary in scout.found.values():
		if int(f.ville) != 1 or f.cle == "" or f.cle == share._key or int(f.sig) != Protocole.common() or int(_avoid.get(f.cle, 0)) > now or muted(f.signe):
			continue
		if int(f.joueurs) + (share.players() if step == "anime" else 1) > Protocole.EN_VILLE:
			continue
		if best.is_empty() or String(f.cle) < String(best.cle):
			best = f
	return best


func frame(delta: float) -> void:
	_line_frame(delta)
	if is_instance_valid(_card):
		_card.visible = share.visits._free()
	if not on:
		return
	scout.poll(delta)
	_t -= delta
	if _t > 0.0:
		return
	match step:
		"cherche":
			var f := _best()
			if web_allowed() and Time.get_ticks_msec() >= _web_after:
				_dial()
			elif not f.is_empty():
				_join(f)
			else:
				_host()
		"internet":
			_web_failed()
		"appel":
			refused()
		"anime":
			_t = LOOK
			var f := _best()
			if share.by_web() or web_allowed():
				_alone = _alone + LOOK if others().is_empty() else 0.0
			if share.by_web():
				# seul par internet : quelqu'un de la maison est peut-être arrivé sur le Wi-Fi, ou la première ville a de la place
				if others().is_empty() and _alone > ALONE and not share.web.ville.ends_with("-1") and not is_instance_valid(_card):
					share.hang_up()
					_to = ""
					_band = 1
					_seek(0.05)
			elif not f.is_empty() and String(f.cle) < share._key:
				# deux villes s'étaient ouvertes en même temps : la nôtre rejoint l'autre, avec tout son monde
				share.link.send_all(Protocole.M.FIN, {"r": Protocole.Raison.DEMENAGE}, share.friends.keys())
				share.link.flush()
				share.hang_up()
				_join(f)
			elif web_allowed() and Time.get_ticks_msec() >= _web_after:
				if not others().is_empty():
					share.link.send_all(Protocole.M.FIN, {"r": Protocole.Raison.DEMENAGE}, share.friends.keys())      # tout le monde y va
					share.link.flush()
				share.hang_up()              # internet est peut-être revenu
				_seek(0.05)


func _host() -> void:
	## Personne d'autre : c'est ce téléphone qui anime la ville, pour ceux qui viendront.
	if Navigateur.on() or share.link.host(Protocole.PORT, Protocole.EN_VILLE + 3) != OK:      # une page web n'a pas le droit d'ouvrir une porte sur le Wi-Fi
		_t = 15.0
		return
	_lead()
	share.search.announce(share._sign)


func _lead() -> void:
	step = "anime"
	_t = LOOK
	_alone = 0.0
	share.role = "hote"
	share.me = 1
	share.host_name = Jeu.state.name
	share.code = CODE
	share._key = Crypto.new().generate_random_bytes(6).hex_encode()
	share.main.folk.recast()
	share._tell()


# --- par internet ----------------------------------------------------------------------------------------------------------------

func _dial() -> void:
	## Personne de la maison : on demande au serveur s'il y a du monde en ville.
	step = "internet"
	_t = Relais.KNOCK + 1.0
	share.use(share.web)
	var now := Time.get_ticks_msec()
	var away := _avoid.keys().filter(func(k: String) -> bool: return k.begins_with("r:") and int(_avoid[k]) > now)
	var more := {}
	if _to != "":
		more = {"vers": _to, "jeton": _ticket}
	elif _band > 1:
		more = {"groupe": _band, "jeton": _ticket}
	if share.web.knock(away.map(func(k: String) -> String: return k.substr(2)), more) != OK:
		_web_failed()


func _web_opened(id: int) -> void:
	if not on or step != "internet":
		share.web.close()
		return
	_web_fails = 0
	city = share.web.ville
	_to = ""
	_band = 1
	if city == _wait.get("ville", ""):
		stop_waiting()                   # nous y voilà
	settled.emit(city)
	if id == 1:
		_lead()
		return
	_target = {"cle": "r:" + share.web.ville}
	step = "appel"
	_t = ANSWER * 2.0
	share.role = "ami"
	share.stage = "appel"
	share._call = {"adresse": "", "port": 0, "code": CODE, "t": 60.0, "essais": 0}


func _web_cut(code: int) -> void:
	## Le serveur a raccroché, ou ne répond plus.
	if not on:
		return
	match step:
		"suit":
			if code >= Relais.RENVOI:
				refused(code - Relais.RENVOI)
				share.main.folk.recast()
			else:
				regroup(code == Relais.REPRISE)
		"anime":
			share.hang_up()
			_to = city                   # le fil est tombé, pas la ville : on y revient, notre place y est gardée un instant
			_ticket = ""
			_seek(AGAIN)
		"internet" when code == Relais.COMPLET and _to != "":
			# sa ville est pleine : on entre dans une autre en attendant, et on lui demande ce qu'il préfère
			var full := _to
			var who := _who
			share.hang_up()
			_plan()
			_to = ""
			_who = {}
			_seek(0.05)
			if not who.is_empty():
				_ask_room(full, who)
		"appel" when code >= Relais.RENVOI:
			refused(code - Relais.RENVOI)
		"appel" when code == Relais.REPRISE:
			share.hang_up()
			_seek(0.3)
		_:
			_web_failed(code)


func _web_failed(code := Relais.PERDU) -> void:
	## Pas d'internet, serveur fermé ou plein : on n'en parle pas au joueur, et la ville vit sur le Wi-Fi comme d'habitude.
	_web_after = Time.get_ticks_msec() + int(1000.0 * (WEB_AGAIN[-1] if code == Relais.FERME else WEB_AGAIN[mini(_web_fails, WEB_AGAIN.size() - 1)]))
	_web_fails += 1
	share.hang_up()
	_seek(SEEK)


func _join(f: Dictionary) -> void:
	_target = f
	step = "appel"
	_t = ANSWER
	share.role = "ami"
	share.stage = "appel"
	share._call = {"adresse": f.adresse, "port": int(f.port), "code": CODE, "t": 60.0, "essais": 0}
	if share.link.join(f.adresse, int(f.port)) != OK:
		refused()


func refused(why := 0) -> void:
	## Pas de réponse, ville pleine, autre version… : on ne le montre pas, on cherche ailleurs, ou l'on anime la sienne.
	if _target.has("cle"):
		_avoid[_target.cle] = Time.get_ticks_msec() + int((AVOID_LONG if why == Protocole.Raison.BLOQUE else AVOID) * 1000.0)
	share.hang_up()
	_seek(0.5)


func regroup(told: bool) -> void:
	## Celui qui animait la ville est parti (ou s'est tu). Le plus ancien des autres prend la suite ; chacun le retrouve.
	var ids := share.friends.keys().filter(func(id: int) -> bool: return id != 1)
	var first: bool = ids.is_empty() or share.me < int(ids.min())
	if told and _target.has("cle") and not share.by_web():
		_avoid[_target.cle] = Time.get_ticks_msec() + int(AVOID * 1000.0)      # son annonce traîne peut-être encore
	_to = city if share.by_web() else ""      # tout le monde revient dans la même ville : le serveur y garde nos places un instant
	_ticket = ""
	_who = {}
	_band = 1
	share.hang_up()
	share.main.folk.recast()
	_seek(0.1 if told and first else AGAIN)


# --- une ville pleine --------------------------------------------------------------------------------------------------------------

func _ask_room(v: String, who: Dictionary) -> void:
	## La ville de cet ami est pleine. C'est lui qui choisit : en changer avec nous, ou rester.
	share.main.hud.toast("La ville de %s est pleine. On lui demande…" % who.nom, Style.icon("amis"))
	if who.get("fil", false):
		share.calls.say(int(who.id), {"place": {"q": 1}})
	elif String(who.get("cle", "")) != "":
		share.visits.ask(who.cle, "plein", who.nom)
	else:
		wait_for(v, who.nom)


func asked(from: int, f: Dictionary, d: Dictionary) -> void:
	## Par le fil de la partie privée : un ami ne peut pas entrer dans notre ville ; ou voici la réponse de celui que l'on voulait rejoindre.
	if d.has("q"):
		crowded(String(f.nom), func(r: Dictionary) -> void: share.calls.say(from, {"place": r}))
	else:
		answered(String(f.nom), d)


func crowded(nom: String, reply: Callable) -> void:
	## « Léo veut te rejoindre, mais ta ville est pleine. » La réponse repart par « reply » : {ville, jeton} ou {reste}.
	if not on or not share.by_web() or is_instance_valid(_card):
		reply.call({"reste": city})
		return
	_card = CarteDemande.new("%s veut te rejoindre, mais ta ville est pleine" % nom, "Vous pouvez en ouvrir une autre, tous les deux. Ou tu restes, et il attend une place.", "amis", "On change de ville ensemble", "Je reste")
	_card.answered.connect(func(yes: bool) -> void:
		_drop_card()
		if not yes or not on:
			reply.call({"reste": city})
			return
		var t := fresh_ticket()
		var was := city
		var v: String = await move_together(2, t)
		if v != "":
			share.main.hud.toast("Te voilà dans une autre ville. %s arrive" % nom, Style.icon("amis"))
		reply.call({"ville": v, "jeton": t} if v != "" else {"reste": was}))
	share.main.layer.add_child(_card)
	share.main.layer.move_child(_card, share.main.hud.get_index() + 1)
	Son.play("visite", -6.0)


func answered(nom: String, d: Dictionary) -> void:
	## Il a choisi.
	var v := Protocole.text(d.get("ville"), 16)
	var stay := Protocole.text(d.get("reste"), 16)
	if named(v):
		share.main.hud.toast("%s change de ville avec toi : on y va !" % nom, Style.icon("amis"))
		share.visits.go_town(v, Protocole.text(d.get("jeton"), 40), {"nom": nom})
	elif named(stay):
		wait_for(stay, nom)


func wait_for(v: String, nom: String) -> void:
	## On attend qu'une place se libère dans cette ville. On joue pendant ce temps-là, et l'on est prévenu.
	stop_waiting()
	if not named(v) or not web_allowed():
		return
	_wait = {"ville": v, "jeton": fresh_ticket(), "nom": nom, "fin": Time.get_ticks_msec() + PATIENCE, "encore": 0.0}
	share.main.hud.toast("%s reste dans sa ville. On te prévient dès qu'une place se libère" % nom, Style.icon("chrono"))


func stop_waiting() -> void:
	_wait = {}
	line.close()


func _line_frame(delta: float) -> void:
	line.sweep()
	if _wait.is_empty():
		return
	if Time.get_ticks_msec() > int(_wait.fin) or not web_allowed():
		stop_waiting()
		return
	if line.active():
		line.poll()
		return
	_wait.encore = float(_wait.encore) - delta
	if _wait.encore <= 0.0:
		_wait.encore = 8.0
		line.knock([], {"vers": _wait.ville, "attend": 1, "jeton": _wait.jeton})


func _line_free(_v: String) -> void:
	## Une place s'est libérée, et elle est à nous pendant une minute.
	if _wait.is_empty() or is_instance_valid(_card):
		return
	var w := _wait
	_card = CarteDemande.new("Une place s'est libérée dans la ville de %s" % w.nom, "Elle est gardée pour toi pendant une minute.", "amis", "J'y vais", "Plus tard")
	_card._left = 55.0
	_card.answered.connect(func(yes: bool) -> void:
		_drop_card()
		stop_waiting()
		if yes:
			share.visits.go_town(w.ville, w.jeton, {"nom": w.nom}))
	share.main.layer.add_child(_card)
	share.main.layer.move_child(_card, share.main.hud.get_index() + 1)
	Son.play("message", -4.0)
	Settings.vibrate(25)


func _drop_card() -> void:
	if is_instance_valid(_card):
		_card.queue_free()
	_card = null


# --- celui qui anime ------------------------------------------------------------------------------------------------------------

func player_row(id: int) -> Array:
	## Un joueur, tel qu'on le présente aux autres : [numéro, prénom, tenue, signe, partie libre].
	if id == 1:
		return [1, String(Jeu.state.name), Compagnons.dressed(Jeu.state.look), mask(Settings.me()), loose_slot()]
	var f: Dictionary = share.friends[id]
	return [id, f.nom, f.look, f.get("signe", ""), bool(f.get("libre", false))]


func welcome(id: int) -> void:
	## Ce que reçoit un joueur qui arrive : qui est là, quels habitants sont en ville, et l'heure exacte.
	var list := [player_row(1)]
	for k in share._playing():
		list.append(player_row(k))
	share.link.send(id, Protocole.M.ILE, {"ville": 1, "toi": id, "hote": String(Jeu.state.name), "nom": share.friends[id].nom, "instant": Clock.now(), "gens": Citadins.book().keys(), "joueurs": list})


func part(a: int, b: int) -> void:
	## Ces deux-là ne se voient plus : chacun disparaît des yeux de l'autre.
	for x: Array in [[a, b], [b, a]]:
		if x[0] == 1:
			share.see_off(x[1], true)
		else:
			share.link.send(x[0], Protocole.M.DEPART, {"id": x[1], "cache": true})


# --- celui qui arrive --------------------------------------------------------------------------------------------------------------

func arrive(d: Dictionary) -> void:
	if step != "appel" or Protocole.num(d.get("ville"), 0, 9) != 1:
		return
	step = "suit"
	share.stage = "joue"
	share._silence = 0.0
	share.me = Protocole.num(d.get("toi"), 2, 1 << 30, 2)
	share.host_name = Protocole.text(d.get("hote"), Protocole.NOM_MAX)
	if share.host_name == "" or Filtre.refuse(share.host_name) != "":
		share.host_name = "Quelqu'un"
	# l'heure de la ville est celle du premier arrivé : quelques secondes d'écart entre deux téléphones, pas plus
	Clock.follow(Protocole.real(d.get("instant"), 0.0, 1.0e11, Clock.now()))
	Citadins.set_book(Protocole.list(d.get("gens"), 64))
	for p: Variant in Protocole.list(d.get("joueurs"), Protocole.EN_VILLE):
		if p is Array and p.size() == 5:
			share._newcomer({"id": p[0], "nom": p[1], "look": p[2], "signe": p[3], "libre": p[4], "deja": true})
	share.link.send(1, Protocole.M.PRET, {})
	share._spread_look()
	share.main.folk.recast()
	Jeu.stat("retrouvailles")
	var who := others().map(func(id: int) -> String: return share.friends[id].nom)
	if not who.is_empty():
		Son.play("visite", -5.0)
		share.main.hud.toast(("%s est en ville !" if who.size() == 1 else "%s sont en ville !") % _and(who), Style.icon("amis"))
	share._tell()


static func _and(l: Array) -> String:
	## « Léo », « Léo et Mia », « Léo, Mia et 3 autres ».
	if l.size() == 1:
		return l[0]
	if l.size() <= 3:
		return ", ".join(PackedStringArray(l.slice(0, -1))) + " et " + String(l[-1])
	return "%s, %s et %d autres" % [l[0], l[1], l.size() - 2]


func vanish(id: int) -> void:
	## « Ne plus voir ce joueur » : tout de suite, et les prochaines fois aussi. Lui non plus ne nous voit plus.
	var s: String = share.friends.get(id, {}).get("signe", "")
	if s != "":
		var l: Array = Settings.get_v("bloques").duplicate()
		if not ("v:" + s) in l:
			l.append("v:" + s)
		Settings.set_v("bloques", l)
	_hide(id)


func _hide(id: int) -> void:
	if share.hosting():
		if id != 1:
			# chez celui qui anime la ville, il n'y a pas de place pour deux qui s'évitent : l'autre ira animer la sienne
			share.link.send(id, Protocole.M.NON, {"r": Protocole.Raison.BLOQUE})
			share.link.drop(id, Protocole.Raison.BLOQUE)
			share.see_off(id, true)
	elif id == 1:
		_avoid[_target.get("cle", "")] = Time.get_ticks_msec() + 3600000
		share.hang_up()
		share.main.folk.recast()
		_seek(0.5)
	else:
		share.link.send(1, Protocole.M.DEMANDE, {"cache": id})
		share.see_off(id, true)


func hears(id: int, d: Dictionary) -> void:
	## Côté animation : un joueur ne veut plus en voir un autre.
	var other := Protocole.num(d.get("cache"), 0, 1 << 30)
	if share.friends.has(other) and other != id:
		part(id, other)
