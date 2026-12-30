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

const CODE := "BELLE-ETOILE"         ## le même pour tous : la ville est ouverte, ce sont ses règles qui protègent
const SEEK := 1.7                    ## on écoute ce temps-là avant d'animer la ville soi-même
const AGAIN := 2.8                   ## et celui-ci après une coupure : un autre joueur a peut-être déjà pris la suite
const ANSWER := 4.0
const AVOID := 25.0                  ## une ville qui n'a pas voulu de nous, ou ne répond pas : on la laisse tranquille
const AVOID_LONG := 900.0            ## celle de quelqu'un qui ne veut plus nous voir : bien plus longtemps
const WEB_AGAIN := [60.0, 180.0, 600.0]                ## internet ne répond pas : on réessaie de moins en moins souvent
const ALONE := 90.0                  ## seul dans une ville ouverte par internet : on va voir si la première a de la place
const LOOK := 2.0                    ## celui qui anime regarde de temps en temps si une autre ville s'est ouverte à côté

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


func setup(s: Partage) -> void:
	share = s
	share.web.opened.connect(_web_opened)
	share.web.cut.connect(_web_cut)


# --- questions simples -----------------------------------------------------------------------------------------------------

static func allowed() -> bool:
	## Ouvert par les parents (Réglages, Famille), et un Wi-Fi sous la main, ou internet s'ils l'ont permis.
	return Settings.get_v("multi") and Settings.get_v("ville_multi") and Jeu.state.get("started", false) and not Jeu.state.get("vitrine", false) and (anywhere or web_allowed() or not Recherche.addresses().is_empty())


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

func enter(near := "") -> void:
	## « near » : la ville où un ami nous attend, « 51234-2 ». On ne s'arrête pas dans celles d'avant, même s'il y reste de la place.
	if on or not Jeu.in_town() or not allowed():
		return
	share.close()
	on = true
	token = Crypto.new().generate_random_bytes(8).hex_encode()
	_avoid.clear()
	var n := near.get_slice("-", 1).to_int() if near.get_slice_count("-") == 2 and near.get_slice("-", 0).to_int() == Relais.room() else 1
	for k in range(1, clampi(n, 1, 60)):
		_avoid["r:%d-%d" % [Relais.room(), k]] = Time.get_ticks_msec() + int(AVOID * 1000.0)
	_web_after = 0
	_web_fails = 0
	_seek(0.05 if web_allowed() else SEEK)      # par internet d'abord : tous les joueurs du jeu sont dans la même ville


func stop() -> void:
	## On quitte la ville, ou un parent vient de fermer les rencontres.
	if not on:
		return
	on = false
	step = ""
	_target = {}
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
				if others().is_empty() and _alone > ALONE and not share.web.ville.ends_with("-1"):
					share.hang_up()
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
	if share.link.host(Protocole.PORT, Protocole.EN_VILLE + 3) != OK:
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
	if share.web.knock(away.map(func(k: String) -> String: return k.substr(2))) != OK:
		_web_failed()


func _web_opened(id: int) -> void:
	if not on or step != "internet":
		share.web.close()
		return
	_web_fails = 0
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
			_seek(AGAIN)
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
	share.hang_up()
	share.main.folk.recast()
	_seek(0.1 if told and first else AGAIN)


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
