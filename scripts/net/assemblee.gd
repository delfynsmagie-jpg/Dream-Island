class_name Assemblee
extends RefCounted
## Se retrouver à Belle-Étoile. Sur le même Wi-Fi, les joueurs qui sont en ville se voient sans code ni invitation : le premier
## arrivé anime la ville (ses habitants, pour tout le monde), les autres le rejoignent. S'il rentre chez lui, un autre prend la
## suite aussitôt, sans rien demander à personne. Chacun garde son sac, ses piécettes et sa partie. On n'y parle qu'avec des
## phrases toutes faites, et l'on peut ne plus voir quelqu'un d'un seul geste.

const CODE := "BELLE-ETOILE"         ## le même pour tous : la ville est ouverte, ce sont ses règles qui protègent
const SEEK := 1.7                    ## on écoute ce temps-là avant d'animer la ville soi-même
const AGAIN := 2.8                   ## et celui-ci après une coupure : un autre joueur a peut-être déjà pris la suite
const ANSWER := 4.0
const AVOID := 25.0                  ## une ville qui n'a pas voulu de nous, ou ne répond pas : on la laisse tranquille
const LOOK := 2.0                    ## celui qui anime regarde de temps en temps si une autre ville s'est ouverte à côté

static var anywhere := false         ## pour les essais : se retrouver même sans Wi-Fi, entre deux jeux du même appareil

var share: Partage
var on := false
var step := ""                       ## « », « cherche », « appel », « anime », « suit »
var scout := Recherche.new()         ## guette les autres villes pendant que l'on anime la sienne

var _t := 0.0
var _avoid := {}                     ## clé d'une ville -> jusqu'à quand (ms)
var _target := {}


func setup(s: Partage) -> void:
	share = s


# --- questions simples -----------------------------------------------------------------------------------------------------

static func allowed() -> bool:
	## Ouvert par les parents (Réglages, Famille), et un Wi-Fi sous la main.
	return Settings.get_v("multi") and Settings.get_v("ville_multi") and Jeu.state.get("started", false) and not Jeu.state.get("vitrine", false) and (anywhere or not Recherche.addresses().is_empty())


static func loose_slot() -> bool:
	## Une partie où tout est gratuit : ses objets ne s'échangent pas en ville.
	return bool(Jeu.state.get("world", {}).get("creatif", 0)) or bool(Jeu.state.get("vitrine", false))


static func mask(moi: String) -> String:
	## Un signe pour se reconnaître d'une fois sur l'autre, sans montrer son vrai numéro à des inconnus.
	return ("ville|" + moi).sha256_text().left(16) if moi != "" else ""


static func muted(sign_: String) -> bool:
	return sign_ != "" and ("v:" + sign_) in Settings.get_v("bloques")


func others() -> Array:
	## Les joueurs présents, sauf soi : [{id, nom, noeud…}].
	return share.friends.keys().filter(func(id: int) -> bool: return share.friends[id].etat == "joue")


func can_trade(id: int) -> bool:
	return not on or not loose_slot() and not bool(share.friends.get(id, {}).get("libre", false))


# --- arriver, repartir -------------------------------------------------------------------------------------------------------

func enter() -> void:
	if on or not Jeu.in_town() or not allowed():
		return
	share.close()
	on = true
	_avoid.clear()
	_seek(SEEK)


func stop() -> void:
	## On quitte la ville, ou un parent vient de fermer les rencontres.
	if not on:
		return
	on = false
	step = ""
	_target = {}
	scout.stop()


func waiting() -> bool:
	return on and step in ["cherche", "appel"]


func _seek(t: float) -> void:
	step = "cherche"
	_t = t
	scout.listen()                       # on repart de zéro : seules les réponses fraîches comptent


func _best() -> Dictionary:
	## La ville à rejoindre : la même version, de la place, et la plus petite clé. Tout le monde choisit ainsi la même.
	var now := Time.get_ticks_msec()
	var best := {}
	for f: Dictionary in scout.found.values():
		if int(f.ville) != 1 or f.cle == "" or f.cle == share._key or not Protocole.same_version(f.version) or int(_avoid.get(f.cle, 0)) > now or muted(f.signe):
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
			if f.is_empty():
				_host()
			else:
				_join(f)
		"appel":
			refused()
		"anime":
			_t = LOOK
			var f := _best()
			if not f.is_empty() and String(f.cle) < share._key:
				# deux villes s'étaient ouvertes en même temps : la nôtre rejoint l'autre, avec tout son monde
				share.link.send_all(Protocole.M.FIN, {"r": Protocole.Raison.DEMENAGE}, share.friends.keys())
				share.link.flush()
				share.hang_up()
				_join(f)


func _host() -> void:
	## Personne d'autre : c'est ce téléphone qui anime la ville, pour ceux qui viendront.
	if share.link.host(Protocole.PORT, Protocole.EN_VILLE + 3) != OK:
		_t = 15.0
		return
	step = "anime"
	_t = LOOK
	share.role = "hote"
	share.me = 1
	share.host_name = Jeu.state.name
	share.code = CODE
	share._key = Crypto.new().generate_random_bytes(6).hex_encode()
	share.search.announce(share._sign)
	share.main.folk.recast()
	share._tell()


func _join(f: Dictionary) -> void:
	_target = f
	step = "appel"
	_t = ANSWER
	share.role = "ami"
	share.stage = "appel"
	share._call = {"adresse": f.adresse, "port": int(f.port), "code": CODE, "t": 60.0, "essais": 0}
	if share.link.join(f.adresse, int(f.port)) != OK:
		refused()


func refused(_why := 0) -> void:
	## Pas de réponse, ville pleine, autre version… : on ne le montre pas, on cherche ailleurs, ou l'on anime la sienne.
	if _target.has("cle"):
		_avoid[_target.cle] = Time.get_ticks_msec() + int(AVOID * 1000.0)
	share.hang_up()
	_seek(0.5)


func regroup(told: bool) -> void:
	## Celui qui animait la ville est parti (ou s'est tu). Le plus ancien des autres prend la suite ; chacun le retrouve.
	var ids := share.friends.keys().filter(func(id: int) -> bool: return id != 1)
	var first: bool = ids.is_empty() or share.me < int(ids.min())
	if told and _target.has("cle"):
		_avoid[_target.cle] = Time.get_ticks_msec() + int(AVOID * 1000.0)
	share.hang_up()
	share.main.folk.recast()
	_seek(0.1 if told and first else AGAIN)


# --- celui qui anime ------------------------------------------------------------------------------------------------------------

func player_row(id: int) -> Array:
	## Un joueur, tel qu'on le présente aux autres : [numéro, prénom, tenue, signe, partie libre].
	if id == 1:
		return [1, String(Jeu.state.name), Jeu.state.look, mask(Settings.me()), loose_slot()]
	var f: Dictionary = share.friends[id]
	return [id, f.nom, f.look, f.get("signe", ""), bool(f.get("libre", false))]


func welcome(id: int) -> void:
	## Ce que reçoit un joueur qui arrive : qui est là, quels habitants sont en ville, et l'heure exacte.
	var list := [player_row(1)]
	for k in share._playing():
		list.append(player_row(k))
	share.link.send(id, Protocole.M.ILE, {"ville": 1, "toi": id, "hote": String(Jeu.state.name), "nom": share.friends[id].nom, "instant": Clock.world_hours() + Clock.skew, "gens": Citadins.book().keys(), "joueurs": list})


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
	Clock.skew = clampf(Protocole.real(d.get("instant"), 0.0, 1.0e10, Clock.world_hours()) - Clock.world_hours(), -48.0, 48.0)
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
		share.main.hud.toast("%s %s en ville !" % [_and(who), "est" if who.size() == 1 else "sont"], Style.icon("amis"))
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
