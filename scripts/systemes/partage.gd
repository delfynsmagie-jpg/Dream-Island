class_name Partage
extends Systeme
## Multijoueur local : ouvrir son île à des amis tout proches, ou se promener sur la leur. Cinq joueurs au plus.
## Pas de compte, pas de serveur : les téléphones se parlent directement, en Wi-Fi ou par un partage de connexion.
##
## L'hôte garde son île et décide de tout ce qui la concerne (heure, habitants, ramassage, constructions).
## Chaque ami garde son sac, ses piécettes et sa tenue sur son propre téléphone.

signal changed                       ## joueurs, droits ou étape de la connexion
signal failed(text: String)

const STATE_EVERY := 0.07            ## états des joueurs : quatorze fois par seconde
const TETE := 12                     ## octets avant la liste des joueurs : l'heure (8), l'instant de l'envoi (2), les deux nombres
const FOLK_EVERY := 3                ## habitants : un envoi sur trois
const WEB_EVERY := 0.2               ## par internet : cinq fois par seconde, et les habitants une fois sur deux
const WEB_STILL := 1.0               ## par internet, on ne répète pas ce qui n'a pas bougé, sauf une fois par seconde
const WAIT := 9.0                    ## secondes d'attente avant de rappeler
const CALLS := 3                     ## appels avant de renoncer : un téléphone qui peine peut mettre du temps à répondre
const QUIET := 20.0                  ## on tente de se retrouver pendant ce temps-là après une coupure
const TRIES := 5                     ## codes faux avant une pause
const REACH := 7.0                   ## distance maximale entre un ami et ce qu'il ramasse
const LOADING := 60.0                ## le temps d'afficher son île, celui qui nous reçoit n'a rien à nous dire : se taire n'est pas partir
const PATIENCE := 4.0                ## secondes d'attente d'une réponse de l'hôte, sans compter les images trop longues
const EXTRAS := ["reserve", "habitants", "musee", "sol", "fentes", "fete", "divers", "progres", "garage"]

var role := ""                       ## « », « hote » ou « ami »
var stage := ""                      ## côté ami : « appel », « ile », « joue », « retour »
var wifi := Liaison.new()            ## d'un téléphone à l'autre
var web := Relais.new()              ## par internet, seulement pour la grande ville
var tress := Tresse.new()            ## Wi-Fi et internet à la fois, pour une partie privée
var bridge := Relais.new(true)       ## par internet, le temps qu'un ami vienne en visite sur l'île solo (voir Visites)
var link: Liaison = wifi             ## celui qui sert en ce moment
var search := Recherche.new()
var gate := Porte.new()              ## entrer dans une partie privée, y revenir, prendre la suite
var night := Nuit.new(self)          ## dormir à plusieurs
var orders := Ordres.new(self)       ## ce que l'on décide pour toute l'île
var town := Assemblee.new()          ## à Belle-Étoile, les joueurs du même Wi-Fi se retrouvent tout seuls
var code := ""
var friends := {}                    ## numéro -> {nom, look, moi, droit, etat, noeud, …} (sans soi)
var me := 1                          ## son propre numéro : l'hôte est toujours 1
var host_name := ""
var welcome := Protocole.Droit.RAMASSER                 ## droit donné à qui n'est jamais venu

static var party := {}               ## la fête en cours, telle que la voit celui qui anime : {id, x, z, prive, h}

var _patch := Rustine.new()
var _key := ""
var _turn := 0
var _soon := false                   ## une différence attend : on regarde tout, tout de suite
var _state_t := 0.0
var _beat := 0
var _told := {}                      ## derniers états envoyés : sorte -> [octets, instant]
var _far_same := PackedByteArray()
var _far_t := 0
var _same := PackedByteArray()       ## ce que disait le dernier « _everyone », sans les heures
var _rhythm := Cadence.new()         ## côté ami : à-coups de ce qui vient de l'hôte
var _nonce := {}
var _wrong := {}                     ## adresse -> [essais, jusqu'à quand]
var _call := {}                      ## côté ami : {adresse, port, code, t}
var _q := 0
var _answers := {}
var _asked := {}                     ## demandes en cours : numéro -> « liste:clé »
var _late := {}                      ## demandes abandonnées : si l'hôte finit par dire oui, on lui rend la chose
var _granted := {}                   ## « liste:numéro » accordé : l'effet se joue ici, pas dans la rustine
var _meanwhile := {}                 ## ce que l'hôte nous a dit de la même chose pendant ce temps-là : à appliquer juste après
var _queue: Array = []               ## rustines reçues pendant que l'île se construit
var _silence := 0.0
var _broken := 0                     ## la liaison est tombée pendant que l'île se construisait : raison à donner
var _trades := Trocs.new()
var trip := Rencontre.new()          ## les amis de la partie que l'on croise pendant un voyage
var calls := Appels.new()            ## les amis de la partie, où qu'ils soient : on peut les inviter
var visits := Visites.new()          ## la liste d'amis : demander à venir, dire oui ou plus tard
var far_room := ""                   ## la porte tirée au hasard où l'ami invité nous rejoint
var _far_tries := 0
var own_level := 0                   ## mon niveau à moi, dans ma partie : en visite, Jeu.level() est celui de l'île
var _from_far := false               ## on est en visite chez un ami de la liste : au retour, on reprend sa partie là où elle en était
var refused_why := ""                ## partie privée : pourquoi la porte est restée fermée
var refused_for := 0
var _done := {}                      ## réponses à nos ordres : numéro -> fait, ou non


func _setup() -> void:
	for l: Liaison in [wifi, web, tress, bridge]:
		l.joined.connect(_on_joined)
		l.left.connect(_on_left)
		l.message.connect(_on_message)
	_trades.setup(self)
	town.setup(self)
	gate.setup(self)
	trip.setup(self)
	calls.setup(self)
	visits.setup(self)
	bridge.cut.connect(_bridge_cut)
	main.tags.share = self
	main.pickups.shaken.connect(func(kind: String, id: String) -> void: _spread_effect(kind, id))
	main.player.avatar.action_started.connect(func(n: String) -> void: _spread_gesture(n))
	Jeu.look_changed.connect(func() -> void: _spread_look())
	Jeu.exploit.connect(_on_deed)


func load_world() -> void:
	if role == "":
		_trades.all_back()               # le jeu s'est peut-être fermé au milieu d'un envoi


# --- questions simples ----------------------------------------------------------------------------------------------

func hosting() -> bool:
	return role == "hote"


func pals() -> Dictionary:
	## Ceux avec qui l'on joue en ce moment, où que l'on soit : sur l'île, en ville, ou croisés en voyage. numéro -> {nom, noeud, …}
	return trip.friends if role == "" and trip.on else friends


func my_number() -> int:
	return trip._me if role == "" and trip.on else me


func together() -> bool:
	## Quelqu'un d'autre est là, en chair et en os.
	return pals().values().any(func(f: Dictionary) -> bool: return f.has("noeud"))


func company() -> bool:
	## Vrai quand au moins un ami est sur l'île que l'on héberge.
	return role == "hote" and friends.values().any(func(f: Dictionary) -> bool: return f.etat == "joue")


func players() -> int:
	return 0 if role == "" else 1 + friends.values().filter(func(f: Dictionary) -> bool: return f.etat == "joue").size()


func here() -> String:
	return main.room.lieu if main.inside else ""


func on_map() -> Array:
	var out := []
	for f: Dictionary in friends.values():
		var a: Ami = f.get("noeud")
		if a and a.lieu == "":
			out.append([f.nom, a.pos2(), Style.icon("profil")])
	return out + trip.on_map()


func seated_at(at: Vector2) -> bool:
	for f: Dictionary in friends.values():
		var a: Ami = f.get("noeud")
		if a and a.visible and int(a.state.get("etat", 0)) & Ami.Etat.ASSIS and a.pos2().distance_to(at) < 0.45:
			return true
	return false


func hurry() -> void:
	## Quelque chose vient de changer sur l'île : l'envoyer sans attendre son tour.
	_soon = true


# --- ouvrir et fermer son île ------------------------------------------------------------------------------------------

func open_island() -> bool:
	if role != "":
		return role == "hote"
	if not Jeu.state.started or Jeu.away():
		return false
	var private: bool = Jeu.multi() and not Jeu.state.get("vitrine", false)
	if private:
		use(tress)
	if link.host() != OK:
		use(wifi)
		failed.emit("Impossible d'ouvrir l'île : le Wi-Fi est peut-être coupé.")
		return false
	role = "hote"
	me = 1
	host_name = Jeu.state.name
	code = String(Salon.open_card().code) if private else "%04d" % randi_range(1000, 9999)
	_key = Crypto.new().generate_random_bytes(6).hex_encode()
	welcome = clampi(int(Settings.get_v("accueil_multi" if Jeu.multi() else "accueil")), 1, 3)
	search.announce(_sign)
	_patch.forget()
	_patch.learn(_sections(), _read)
	Clock.shared = true
	DisplayServer.screen_set_keep_on(true)
	if private:
		gate.opened()
		for id: int in gate.early:
			_on_joined(id)               # il était déjà devant la porte
		gate.early.clear()
	_tell()
	return true


func open_far() -> bool:
	## Ouvre l'île solo à un ami de la liste, par internet, derrière une porte tirée au hasard que lui seul reçoit. Elle se referme
	## toute seule après son départ (voir Visites).
	if role != "" or not Jeu.state.started or Jeu.away() or Jeu.multi() or Vitrine.here():
		return false
	far_room = Crypto.new().generate_random_bytes(20).hex_encode()
	use(bridge)
	if bridge.knock_at(far_room) == OK:
		var t := 0.0
		while t < 8.0 and bridge.active() and not bridge.hosting and role == "":
			await get_tree().process_frame
			t += minf(get_process_delta_time(), 0.12)
	if role != "" or not bridge.hosting:
		bridge.close()
		if role == "":
			use(wifi)
		return false
	role = "hote"
	me = 1
	_far_tries = 0
	host_name = Jeu.state.name
	code = "%04d" % randi_range(1000, 9999)
	_key = Crypto.new().generate_random_bytes(6).hex_encode()
	welcome = 1                          # rien prendre, rien déplacer, tant qu'on ne l'a pas permis
	_patch.forget()
	_patch.learn(_sections(), _read)
	Clock.shared = true
	DisplayServer.screen_set_keep_on(true)
	_tell()
	return true


func _bridge_cut(code_: int) -> void:
	## La ligne d'une visite est tombée. Celui qui reçoit rouvre la même porte ; l'ami y refrappe tout seul.
	if link != bridge:
		return
	if role == "ami":
		_on_left(1, code_ - Relais.RENVOI if code_ >= Relais.RENVOI else 0)
		return
	if role != "hote":
		return
	for id: int in friends.keys():
		_say_bye(id)
	_far_tries += 1
	if _far_tries > 5 or code_ in [Relais.FERME, Relais.TROP]:
		close("La liaison a sauté")
		return
	await get_tree().create_timer(1.2 * _far_tries).timeout
	if role == "hote" and link == bridge and not bridge.active():
		bridge.knock_at(far_room)


func _sign() -> Dictionary:
	## Ce que l'île annonce aux téléphones voisins : juste de quoi la reconnaître.
	if town.on:
		return {"nom": Ville.NOM, "hote": host_name, "joueurs": players(), "version": Protocole.version(), "cle": _key, "port": link.port, "sig": Protocole.common(), "ville": 1, "m": Assemblee.mask(Settings.me())}
	return {"nom": Mairie.island_name(), "hote": host_name, "joueurs": players(), "version": Protocole.version(), "cle": _key, "port": link.port, "s": Salon.sign(String(Salon.card().id)) if link == tress and Salon.on() else "", "tour": int(Salon.card().get("tour", 0))}


func close(text := "") -> void:
	## Referme l'île (hôte) ou quitte celle de l'ami. Chacun garde ce qu'il a ramassé.
	if role == "" and stage == "" and not town.on:
		return
	var was := role
	var met := town.on
	var private := link == tress
	if role == "hote":
		if private:
			gate.push()                  # l'île attend ses amis sur le serveur ; ceux qui restent la gardent ouverte entre eux
		link.send_all(Protocole.M.FIN, {"r": Protocole.Raison.RELAIS if private else Protocole.Raison.FERMEE}, friends.keys())
		link.flush()
	town.stop()
	gate.cancel()
	hang_up()
	if was == "ami" and not met:
		Clock.guided = false
		Clock.home()                     # chacun chez soi, à l'heure de son téléphone
		if not private:                  # d'une partie privée, on repart avec la copie de l'île : ses tours restent les bons
			Ouvrages.skew = 0.0
			Jeu.read_clock()
	_tell()
	if text != "" and main.mode != Main.Mode.TITRE:
		main.hud.toast(text, Style.icon("wifi"))


func drop_all() -> void:
	## Partie privée : la liaison tombe, mais l'île reste sous nos yeux.
	_trades.cancel_all()
	main.games.leave()
	main.recess.leave()
	night.forget()
	tress.close()
	search.stop()
	for id in friends.keys():
		_forget_friend(id)
	friends.clear()
	Clock.shared = false
	_queue.clear()
	_granted.clear()
	_meanwhile.clear()
	_answers.clear()
	_late.clear()
	_asked.clear()
	_done.clear()


func hang_up() -> void:
	## Raccroche et oublie tout le monde, sans rien changer d'autre.
	_trades.cancel_all()
	main.games.leave()
	main.recess.leave()
	night.forget()
	link.close(Protocole.Raison.FERMEE)
	use(wifi)
	search.stop()
	for id in friends.keys():
		_forget_friend(id)
	friends.clear()
	role = ""
	stage = ""
	code = ""
	Clock.shared = false
	_queue.clear()
	_granted.clear()
	_meanwhile.clear()
	_answers.clear()
	_late.clear()
	_asked.clear()
	if main.inside:
		main.world.process_mode = Node.PROCESS_MODE_DISABLED


func use(l: Liaison) -> void:
	## Wi-Fi ou internet. Par internet, les nouvelles arrivent moins souvent et moins régulièrement : on montre un passé un
	## peu plus lointain, pour que tout le monde continue de marcher sans à-coups.
	link = l
	_pace()


func every() -> float:
	## Le temps entre deux nouvelles. Par internet, plus on est nombreux, plus on les espace : vingt téléphones qui parlent cinq fois par seconde, c'est
	## trop pour le petit serveur, et pour les plus vieux téléphones. Le mouvement reste lisse : il est montré avec un peu plus de retard.
	if not by_web():
		return STATE_EVERY
	return WEB_EVERY if players() <= 8 else (0.28 if players() <= 14 else 0.36)


var _paced := 0.0


func _pace_again() -> void:
	## On est plus nombreux, ou moins : les figurines des autres joueurs se montrent avec le bon retard.
	if absf(every() - _paced) > 0.001 and by_web():
		_paced = every()
		Ami.late = 0.45 + (_paced - WEB_EVERY) * 1.8
		Ami.calm = _paced


func _pace() -> void:
	_paced = every()
	Ami.late = 0.45 + (_paced - WEB_EVERY) * 1.8 if by_web() else 0.14
	Ami.calm = _paced if by_web() else 0.0
	_rhythm = Cadence.new()
	Figurant.late = 0.80 if by_web() else 0.30
	_told.clear()


func by_web() -> bool:
	## Vrai si nos nouvelles viennent d'internet. Celui qui anime une partie privée, lui, a les deux fils (voir Tresse).
	return link in [web, bridge] or link == tress and not tress.hosting and tress.far(1)


func _slow(id: int, f: Dictionary) -> bool:
	## Ce joueur est au bout d'internet, pour nous ou pour celui qui anime.
	return by_web() or (link.far(id) if role == "hote" else int(f.noeud.state.get("etat", 0)) & Ami.Etat.LOIN != 0)


func see_off(id: int, quiet := false) -> void:
	## Ce joueur n'est plus là, pour nous.
	if not friends.has(id):
		return
	if not quiet:
		main.hud.toast(("%s a repris le paquebot" if town.on else "%s a repris la mer") % friends[id].nom, Style.icon("ancre"))
	_trades.drop(id)
	main.games.drop(id)
	main.recess.drop(id)
	_forget_friend(id)
	friends.erase(id)
	_tell()


func _tell() -> void:
	_pace_again()
	Recherche.keep_awake(company() or role == "ami" and stage == "joue")
	main.hud.set_session(players())
	changed.emit()


func _process(delta: float) -> void:
	search.poll(delta)
	web.sweep()
	tress.web.sweep()
	bridge.sweep()
	town.frame(delta)
	gate.frame(delta)
	trip.frame(delta)
	calls.frame(delta)
	visits.frame(delta)
	night.frame(delta)
	if not link.active() and stage != "retour" or gate.busy and stage == "retour" and not link.active():
		return
	for r: Relais in [web, tress.web, bridge]:
		r.mute = Relais.MUTE if stage == "joue" else LOADING
	link.poll()
	if role == "hote":
		_host_frame(delta)
	elif role == "ami":
		_guest_frame(delta)


func _host_frame(delta: float) -> void:
	var on := _playing()
	for id in friends.keys():
		if friends[id].etat == "inconnu":
			friends[id].t += delta
			if friends[id].t > 6.0:
				if gate.busy:
					continue             # l'île se prépare encore : il attend devant la porte
				link.drop(id, Protocole.Raison.PERDUE)      # il ne s'est jamais présenté
				friends.erase(id)
	if friends.is_empty():
		return
	_state_t -= delta
	if _state_t <= 0.0 and not on.is_empty():
		_state_t = every()
		_beat += 1
		var b := _everyone()
		if link == tress:
			# ceux de la maison à chaque fois, ceux d'internet une fois sur trois, et seulement si quelque chose a bougé
			link.send_all(Protocole.M.ETATS, b, on.filter(func(id: int) -> bool: return not link.far(id)), Protocole.Voie.VIVE)
			var away := on.filter(func(id: int) -> bool: return link.far(id))
			if not away.is_empty() and _beat % FOLK_EVERY == 0 and (_same != _far_same or Time.get_ticks_msec() - _far_t > int(WEB_STILL * 1000.0)):
				_far_same = _same.duplicate()
				_far_t = Time.get_ticks_msec()
				link.send_all(Protocole.M.ETATS, b, away, Protocole.Voie.VIVE)
		elif _worth(_same, b[11]):
			link.send_all(Protocole.M.ETATS, b, on, Protocole.Voie.VIVE)
	if town.on:
		return                           # la ville est la même pour tous : rien de ce qu'on y fait ne la change
	var out := {}
	var all := _sections()
	if _soon:
		_soon = false
		out = _patch.scan(all, _read)
	else:
		# une section par image : l'île entière est relue en moins d'une seconde, sans à-coup
		_turn = (_turn + 1) % all.size()
		out = _patch.scan([all[_turn]], _read)
	if not out.is_empty():
		_send_patch(out)


func _guest_frame(delta: float) -> void:
	match stage:
		"appel", "retour":
			if _call.is_empty():
				return
			_call.t -= delta
			if _call.t <= 0.0:
				_lost()
		"joue":
			_silence += delta
			_state_t -= delta
			_deed_t -= delta
			if _deed_t <= 0.0:
				_deed_t = 0.3
				_flush_deeds()
			if _state_t <= 0.0:
				_state_t = every()
				var b := Protocole.write_state(my_state())
				if _worth(b):
					link.send(1, Protocole.M.MOI, _dated(b), Protocole.Voie.VIVE)
			if town.on:
				return
			if Jeu.right() >= Protocole.Droit.RAMASSER or main.games.step == "deco":
				var all := Rustine.names(Jeu.visite, false)
				var out := {}
				if _soon:
					_soon = false
					out = _patch.scan(all, _read)
				else:
					_turn = (_turn + 1) % all.size()
					out = _patch.scan([all[_turn]], _read)
				if not out.is_empty():
					link.send(1, Protocole.M.BATIR, out)


static func _dated(b: PackedByteArray, at := Cadence.stamp()) -> PackedByteArray:
	## Un état et l'heure de son départ (deux octets), sur une copie : l'original sert encore à comparer.
	b = b.duplicate()
	b.resize(b.size() + 2)
	b.encode_u16(b.size() - 2, at)
	return b


func _worth(b: PackedByteArray, sort := 0) -> bool:
	## Par internet, rien ne se perd en route : inutile de répéter ce qui n'a pas bougé.
	var now := Time.get_ticks_msec()
	var last: Array = _told.get(sort, [])
	if by_web() and not last.is_empty() and b == last[0] and now - int(last[1]) < int(WEB_STILL * 1000.0):
		return false
	_told[sort] = [b, now]
	return true


func _playing(except := 0) -> Array:
	return friends.keys().filter(func(id: int) -> bool: return friends[id].etat == "joue" and id != except)


# --- ce que l'on voit de l'île, section par section ------------------------------------------------------------------------

func _sections() -> Array:
	return Rustine.names(Jeu.monde) + EXTRAS + (["etat"] if Salon.on() else [])


func _read(section: String) -> Dictionary:
	if role == "hote" and (section in EXTRAS or section == "etat"):
		match section:
			"etat":
				return Salon.mirror()
			"reserve":
				var out := {}
				for id: String in Jeu.state.reserve:
					if Db.items.has(id) and (Db.items[id].type in Jeu.TO_RESERVE or link == tress):
						out[id] = int(Jeu.state.reserve[id])
				return out
			"progres":
				return Avancee.view()
			"habitants":
				return main.folk.places()
			"musee":
				return Jeu.state.musee
			"sol":
				return main.pickups.ground
			"fentes":
				return main.digs.cracks()
			"fete":
				return main.events.scenery()
			"garage":
				return Garage.fleet()
			"divers":
				return {"creatif": Jeu.creative(), "saison": Saison.of(), "meteo": Saison.weather(), "date": Saison.label(), "nom": Jeu.monde.get("nom", ""), "pierre": Jeu.quest("pierre") in ["reveillee", "finie"], "etoiles": str(Pickups.star_line()), "phare": int(Jeu.monde.get("phare", 0)) > 0}
	return Rustine.view(Jeu.monde, section)


func _send_patch(out: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	var same := []                       # ceux qui reçoivent exactement la même chose
	for id: int in friends:
		var f: Dictionary = friends[id]
		if not f.etat in ["charge", "joue"]:
			continue
		# la réserve ne regarde que ceux qui ont le droit de construire
		var hide := out.has("reserve") and int(f.droit) < Protocole.Droit.CONSTRUIRE and link != tress
		var said: Dictionary = f.get("dit", {})
		if not hide and said.is_empty():
			same.append(id)
			_sent(f, out, now)
			continue
		var mine := {}
		for s: String in out:
			if s == "reserve" and hide:
				continue
			if not said.has(s):
				mine[s] = out[s]
				continue
			# ce qu'il vient de faire lui-même ne lui revient pas : son geste serait rejoué, et son « annuler » perdu
			var d := {}
			for k: String in out[s]:
				if not said[s].has(k) or said[s][k] != hash(out[s][k]):
					d[k] = out[s][k]
				said[s].erase(k)
			if said[s].is_empty():
				said.erase(s)
			if not d.is_empty():
				mine[s] = d
		if not mine.is_empty():
			link.send(id, Protocole.M.RUSTINE, {"s": mine, "j": Clock.tour})
			_sent(f, mine, now)
	if not same.is_empty():
		link.send_all(Protocole.M.RUSTINE, {"s": out, "j": Clock.tour}, same)


func _sent(f: Dictionary, patch: Dictionary, now: int) -> void:
	## Retient quelques secondes ce qui vient de partir vers cet ami.
	var l: Array = f.get_or_add("envois", [])
	l.append([now, patch])
	while l.size() > 0 and now - int(l[0][0]) > 4000:
		l.pop_front()


func _knows(f: Dictionary, patch: Dictionary) -> void:
	## Ce travail vient de lui : il l'a déjà sous les yeux. Sauf si nous lui avons envoyé autre chose au même endroit
	## juste avant : les deux messages se sont croisés, et il faut lui redire ce qui a été gardé.
	var now := Time.get_ticks_msec()
	var late: Array = f.get("envois", []).filter(func(e: Array) -> bool: return now - int(e[0]) < 3000)
	var said: Dictionary = f.get_or_add("dit", {})
	for s: String in patch:
		for k: String in patch[s]:
			if late.any(func(e: Array) -> bool: return e[1].has(s) and e[1][s].has(k)):
				if said.has(s):
					said[s].erase(k)
				continue
			said.get_or_add(s, {})[k] = hash(patch[s][k])


# --- la récré, en ville -------------------------------------------------------------------------------------------------------

const RECRE_MAX := 2600              ## octets : une partie de cache-cache annoncée tient largement dedans
const RECRE_DEBIT := 30              ## messages par seconde et par joueur

func live_say(d: Dictionary) -> void:
	## Un mot à tous ceux qui sont là, sur l'île, en ville ou en voyage : ce qui bouge, un donjon, un jeu à plusieurs (voir live_hears).
	if role == "" and trip.on:
		trip.play(d)
	else:
		recess_say(d)


func live_hears(from: int, d: Dictionary) -> void:
	match Protocole.text(d.get("m"), 8):
		"defi":
			main.defis.hears(from, d)
		"vif":
			main.alive.hears(from, d)
		"duel":
			main.duel.hears(from, d)
		"scene":
			main.tales.hears(d)
		"ballon":
			main.golden.hears(from, d)
		"voisin":
			main.flats.hears(from, d)


func recess_say(d: Dictionary) -> void:
	## Un mot à tous ceux de la ville, ou de l'île : celui qui l'anime le passe aux autres.
	if role == "" or link == null:
		return
	if hosting():
		link.send_all(Protocole.M.JEU, d.merged({"de": me}), _playing())
	elif role == "ami" and stage == "joue":
		link.send(1, Protocole.M.JEU, d)


func race_say(d: Dictionary) -> void:
	## Un mot d'une course entre amis, à tous ceux qui sont sur l'île (voir Rallye).
	if town.on or link == null:
		return
	if hosting():
		link.send_all(Protocole.M.JEU, d.merged({"de": me}), _playing())
	elif role == "ami" and stage == "joue":
		link.send(1, Protocole.M.JEU, d)


func _race_pass(id: int, d: Dictionary) -> void:
	## L'hôte le passe aux autres, signé du vrai numéro de son auteur ; ni pavés, ni rafales.
	var f: Dictionary = friends.get(id, {})
	if f.get("etat", "") != "joue" or var_to_bytes(d).size() > 900:
		return
	var now := Time.get_ticks_msec()
	if now - int(f.get("recre_t", 0)) > 1000:
		f["recre_t"] = now
		f["recre_n"] = 0
	f["recre_n"] = int(f.get("recre_n", 0)) + 1
	if int(f.recre_n) > RECRE_DEBIT:
		return
	d = d.duplicate()
	d["de"] = id
	link.send_all(Protocole.M.JEU, d, _playing(id))
	main.rally.hears(id, d)


func one_word(d: Dictionary) -> void:
	## Un mot pour un seul joueur (« a » : son numéro) : devenir amis, monter à bord.
	if hosting():
		_to_one(me, d)
	elif role == "ami" and stage == "joue":
		link.send(1, Protocole.M.JEU, d)


func _to_one(from: int, d: Dictionary) -> bool:
	## Ce qui ne regarde qu'un seul joueur ne passe pas à tout le monde.
	if not d.get("j") is String:
		return false                     # « j » dit de quel mot il s'agit ; dans un jeu, ce peut être n'importe quoi d'autre
	var to := Protocole.num(d.get("a"), 0, 1 << 30)
	if to == me:
		if from != me:
			_word_for_me(from, d)
	elif to in _playing() and var_to_bytes(d).size() < 400:
		link.send(to, Protocole.M.JEU, d.merged({"de": from}, true))
	return true


func _word_for_me(from: int, d: Dictionary) -> void:
	match Protocole.text(d.get("j"), 8):
		"ami":
			if town.on:
				visits.town_hears(from, d)
		"place":
			main.pair.hears(from, d)
		"duo":
			main.duos.hears(from, d)
		"fosse":
			main.dive.hears(from, d)


func _recess_pass(id: int, d: Dictionary) -> void:
	## On signe le message du vrai numéro de son auteur, et l'on ne passe ni les pavés, ni les rafales.
	var f: Dictionary = friends.get(id, {})
	if f.get("etat", "") != "joue" or d.is_empty() or var_to_bytes(d).size() > RECRE_MAX:
		return
	var now := Time.get_ticks_msec()
	if now - int(f.get("recre_t", 0)) > 1000:
		f["recre_t"] = now
		f["recre_n"] = 0
	f["recre_n"] = int(f.get("recre_n", 0)) + 1
	if int(f.recre_n) > RECRE_DEBIT:
		return
	if _to_one(id, d):
		return
	d = d.duplicate()
	d["de"] = id
	link.send_all(Protocole.M.JEU, d, _playing(id))
	main.recess.hears(id, d)


# --- états ---------------------------------------------------------------------------------------------------------------

func my_state() -> Dictionary:
	var pl := main.player
	var etat := 0
	if pl.sitting:
		etat |= Ami.Etat.ASSIS
	if pl.ride.pushing:
		etat |= Ami.Etat.POUSSE
	if main.chantier.active:
		etat |= Ami.Etat.CHANTIER
	elif main.mode in [Main.Mode.MENU, Main.Mode.DIALOGUE]:
		etat |= Ami.Etat.OCCUPE
	etat |= main.band.code() << 5            # sur scène : j'attends des musiciens, ou je joue (voir Groupe.code)
	if main.pair.carried():                  # un ami nous emmène : tout le monde nous voit derrière lui
		return {"lieu": "", "p": pl.global_position, "a": fposmod(pl.rotation.y, TAU), "v": pl.speed, "pose": "sit", "outil": "", "visage": pl.avatar.expression, "roule": Equipage.PASSAGER, "teinte": main.pair.driver % 12, "etat": 0}
	var wheels := pl.ride.id if main.skates.step != "course" or main.skates.race == null else main.skates.race.kind
	return {
		"lieu": here(), "p": pl.global_position - (Interieur.ORIGIN if main.inside else Vector3.ZERO), "a": fposmod(pl.rotation.y, TAU), "v": pl.speed,
		"pose": pl.avatar.base_loop if pl.avatar.base_loop in Protocole.BOUCLES else "idle", "outil": pl.avatar.tool_id, "visage": pl.avatar.expression,
		"roule": main.balloon.carried() if main.balloon.carried() > 0 else Db.vehicules.keys().find(wheels) + 1, "teinte": Vehicules.color_of(wheels) if wheels != "" else 0, "etat": etat,
	}


func _everyone() -> PackedByteArray:
	## L'heure de l'île (date comprise), l'instant de l'envoi, les joueurs, puis les habitants (un envoi sur trois).
	var b := PackedByteArray()
	b.resize(TETE)
	b.encode_double(0, Clock.now())
	var now := Cadence.stamp()
	b.encode_u16(8, now)
	var n := 1
	var rows := PackedByteArray([1, 0])      # le numéro sur deux octets : dans une ville où il passe du monde, on dépasse vite deux cent cinquante-cinq
	var mine := Protocole.write_state(my_state())
	_same = mine.duplicate()
	rows.append_array(_dated(mine, now))
	for id in _playing():
		var a: Ami = friends[id].get("noeud")
		if a and not a.state.is_empty():
			n += 1
			rows.append(id & 0xFF)
			rows.append((id >> 8) & 0xFF)
			var s := Protocole.write_state(a.state)
			if link.far(id):
				s[14] = s[14] | Ami.Etat.LOIN
			_same.append(id & 0xFF)
			_same.append_array(s)
			rows.append_array(_dated(s, int(friends[id].get("quand", 0))))
	b[10] = n
	b.append_array(rows)
	var m := 0
	if _beat % (2 if by_web() else FOLK_EVERY) == 0:
		var names := Db.habitants.keys()
		for who: String in main.folk.all:
			m += 1
			var s := Protocole.write_state(_folk_state(main.folk.all[who]))
			b.append(names.find(who))
			b.append_array(s)
			_same.append_array(s)
	b[11] = m
	return b


func _folk_state(v: Villager) -> Dictionary:
	var gone: bool = v.get("away") == true or v.get("in_room") == true or v.has_meta("bureau")
	var pose := v.rig.base_loop
	return {
		"lieu": "", "p": v.global_position if not gone else Vector3.ZERO, "a": fposmod(v.rotation.y, TAU), "pose": pose if pose in Protocole.BOUCLES else "idle",
		"outil": v.rig.tool_id, "visage": v.rig.expression, "etat": 1 if gone else 0,
		"roule": Db.vehicules.keys().find((v as Voisin).ride.id) + 1 if v is Voisin and (v as Voisin).rolling() else 0, "teinte": Esprit.vehicle(v.id)[1] if v is Voisin else 0,
	}


func _hear_states(b: PackedByteArray) -> void:
	if b.size() < TETE or stage != "joue":
		return
	_silence = 0.0
	var now := Time.get_ticks_msec() / 1000.0
	var ago := maxf(_rhythm.late(b.decode_u16(8), now), 0.0) if by_web() else 0.0
	var h := b.decode_double(0)
	if is_finite(h):
		Clock.follow(h)
	var at := TETE
	for k in b[10]:
		if at + 19 > b.size():
			return
		var id := b.decode_u16(at)
		if id != me and friends.has(id) and friends[id].get("noeud"):
			_push(friends[id], Protocole.read_state(b, at + 2), b.decode_u16(at + 17), now, id != 1)
		at += 19
	var names := Db.habitants.keys()
	for k in b[11]:
		if at + 16 > b.size():
			return
		var who: String = names[mini(b[at], names.size() - 1)]
		var v: Villager = main.folk.all.get(who)
		if v is Figurant:
			(v as Figurant).push(Protocole.read_state(b, at + 1), ago)
		at += 16
	_place_friends()


func _push(f: Dictionary, s: Dictionary, stamp: int, now: float, relayed: bool) -> void:
	## L'état d'un joueur, rangé à l'heure où il est parti de chez lui. Sur un Wi-Fi, il est là presque aussitôt : rien à corriger.
	f["quand"] = stamp
	var a: Ami = f.noeud
	a.slow = link == tress and (by_web() or int(s.get("etat", 0)) & Ami.Etat.LOIN != 0 or role == "hote" and link.far(a.id))
	if not by_web() and not a.slow:
		a.push(s)
		return
	if not f.has("rythme"):
		f["rythme"] = Cadence.new()
	a.relayed = relayed
	var ago: float = f.rythme.late(stamp, now)
	if ago >= 0.0:
		a.push(s, ago)


func _place_friends() -> void:
	## Seuls les amis qui sont au même endroit que nous sont affichés.
	var h := here()
	for f: Dictionary in pals().values():
		var a: Ami = f.get("noeud")
		if a == null:
			continue
		var show: bool = a.lieu == h and h != Minuit.LIEU and main.defis.same_visit(a.id) and (h != Appart.LIEU or main.flats.with_me(a.id)) and not a.state.is_empty() and main.mode != Main.Mode.TITRE      # chacun sa cage ; au donjon, on ne voit que son équipe
		var where := main.room.get_instance_id() if main.inside else 0
		if show != a.visible or show and int(a.get_meta("salle", -1)) != where:
			a.visible = show
			a.inter.enabled = show
			main.inter.remove(a.inter)
			if main.room:
				main.room.inter.remove(a.inter)
			if show:
				a.inter.enabled = true
				(main.room.inter if main.inside else main.inter).add(a.inter, true)
			a.set_meta("salle", where)


func room_ready(_r: Interieur) -> void:
	_place_friends()


func room_left() -> void:
	_place_friends.call_deferred()


# --- arrivées et départs ---------------------------------------------------------------------------------------------------

func _on_joined(id: int) -> void:
	if role == "" and link == tress:
		gate.early.append(id)
		return
	if role == "hote":
		_nonce[id] = Crypto.new().generate_random_bytes(8).hex_encode()
		friends[id] = {"nom": "", "look": {}, "moi": "", "droit": 1, "etat": "inconnu", "t": 0.0}
		link.send(id, Protocole.M.QUI, {"n": _nonce[id], "p": Protocole.NUMERO, "v": Protocole.version()})


func _on_left(id: int, why: int) -> void:
	if role == "hote":
		_say_bye(id)
		return
	if role != "ami":
		return
	if town.on:
		if stage == "joue":
			town.regroup(why in [Protocole.Raison.FERMEE, Protocole.Raison.DEMENAGE])
		else:
			town.refused(why)
		return
	if link == tress and (why == 0 or why in [Protocole.Raison.PERDUE, Protocole.Raison.RELAIS, Protocole.Raison.FERMEE]):
		if stage == "ile":
			_broken = Protocole.Raison.PERDUE
		elif stage == "joue":
			gate.lost(why in [Protocole.Raison.RELAIS, Protocole.Raison.FERMEE])      # une partie privée ne ferme pas : quelqu'un prend la suite
		elif by_web():
			_go_home(Protocole.Raison.PERDUE)
		else:
			_lost()
		return
	if why != 0 and why != Protocole.Raison.PERDUE:
		_go_home(why)
	elif stage == "ile":
		_broken = Protocole.Raison.PERDUE
	elif stage == "joue":
		_reach_again()
	elif stage == "appel":
		_lost()


func _say_bye(id: int) -> void:
	if not friends.has(id):
		return
	var f: Dictionary = friends[id]
	var was: bool = f.etat == "joue"
	_trades.drop(id)
	main.games.drop(id)
	main.recess.drop(id)
	_forget_friend(id)
	friends.erase(id)
	_nonce.erase(id)
	if was:
		link.send_all(Protocole.M.DEPART, {"id": id}, _playing())
		main.hud.toast(("%s a repris le paquebot" if town.on else "%s a repris la mer") % f.nom, Style.icon("ancre"))
		Son.play("depart", -10.0)
		if not company() and main.inside:
			main.world.process_mode = Node.PROCESS_MODE_DISABLED
	_tell()


func _forget_friend(id: int) -> void:
	var a: Ami = friends.get(id, {}).get("noeud")
	if a:
		for w in main.folk.all:
			if main.folk.all[w].partner == a:
				main.folk.hold(w, null)
		main.inter.remove(a.inter)
		if main.room:
			main.room.inter.remove(a.inter)
		a.queue_free()
		friends[id].erase("noeud")


func _make_friend(id: int, nom: String, l: Dictionary) -> void:
	var a := Ami.new()
	main.add_child(a)
	a.setup(id, nom, l)
	friends[id]["noeud"] = a


func _on_message(id: int, kind: int, data: Variant) -> void:
	if role == "hote":
		if friends.has(id):
			_host_hears(id, kind, data)
	elif role == "ami":
		_guest_hears(kind, data)


# --- côté hôte --------------------------------------------------------------------------------------------------------------

func _host_hears(id: int, kind: int, data: Variant) -> void:
	var f: Dictionary = friends[id]
	if f.etat == "inconnu":
		if kind == Protocole.M.BONJOUR:
			if gate.busy:
				gate.held.append([id, Protocole.dict(data)])
				return
			_greet(id, Protocole.dict(data))
		return
	if town.on:
		# en ville, personne n'a rien à demander à celui qui l'anime, sinon de ne plus voir quelqu'un
		if kind == Protocole.M.DEMANDE:
			town.hears(id, Protocole.dict(data))
			return
		if kind == Protocole.M.JEU:
			_recess_pass(id, Protocole.dict(data))
			return
		if kind in [Protocole.M.BATIR, Protocole.M.EXPLOIT, Protocole.M.EFFET, Protocole.M.ORDRE]:
			return
		if kind == Protocole.M.TROC and not _fair(id, Protocole.dict(data)):
			return
	match kind:
		Protocole.M.PRET:
			if f.etat == "charge":
				_let_in(id)
		Protocole.M.MOI:
			if data is PackedByteArray and data.size() >= 17 and f.has("noeud"):
				_push(f, Protocole.read_state(data), data.decode_u16(15), Time.get_ticks_msec() / 1000.0, false)
				_place_friends()
		Protocole.M.DEMANDE:
			_answer(id, Protocole.dict(data))
		Protocole.M.BATIR:
			_receive_work(id, data)
		Protocole.M.EXPLOIT:
			if f.etat == "joue" and int(f.droit) >= Protocole.Droit.RAMASSER and not Jeu.creative():
				var far_deeds := link == tress and Protocole.yes(Protocole.dict(data).get("loin"))
				if Avancee.accept(f, Protocole.list(Protocole.dict(data).get("l"), 900 if far_deeds else 400), far_deeds) > 0:
					hurry()
		Protocole.M.GESTE:
			_relay_gesture(id, Protocole.text(Protocole.dict(data).get("n"), 16))
		Protocole.M.TENUE:
			f.look = Protocole.look(Protocole.dict(data).get("l"))
			if f.has("noeud"):
				f.noeud.wear(f.look)
			link.send_all(Protocole.M.TENUE, {"id": id, "l": f.look}, _playing(id))
		Protocole.M.PHRASE:
			_relay_words(id, Protocole.dict(data))
		Protocole.M.PARLE:
			_hold(f, Protocole.text(Protocole.dict(data).get("qui"), 16), Protocole.yes(Protocole.dict(data).get("on")))
		Protocole.M.EFFET:
			var d := Protocole.dict(data)
			_relay_effect(id, Protocole.text(d.get("g"), 12), Protocole.text(d.get("id"), 24))
		Protocole.M.ORDRE:
			_obey(id, Protocole.dict(data))
		Protocole.M.TROC:
			_trades.host_hears(id, Protocole.dict(data))
		Protocole.M.JEU:
			if Protocole.dict(data).get("c") is String:
				_race_pass(id, Protocole.dict(data))
			elif Protocole.dict(data).has("m"):
				_recess_pass(id, Protocole.dict(data))
			elif not _to_one(id, Protocole.dict(data)):
				main.games.host_hears(id, Protocole.dict(data))


func _hold(f: Dictionary, who: String, on: bool) -> void:
	## Un joueur parle à un habitant, un seul à la fois : personne ne peut arrêter toute la ville d'un coup.
	var a: Ami = f.get("noeud")
	var before: Villager = main.folk.all.get(f.get("avec", ""))
	if before and before.partner == a and (on or f.avec == who):
		main.folk.hold(f.avec, null)
		f.avec = ""
	if on and a:
		main.folk.hold(who, a)
		f["avec"] = who


func _fair(id: int, d: Dictionary) -> bool:
	## Une partie où tout est gratuit n'offre rien et n'échange rien en ville : sinon, plus rien n'aurait de valeur.
	var to := Protocole.num(d.get("a"), 0, 1 << 30)
	var free: bool = friends[id].get("libre", false) or (Assemblee.loose_slot() if to == 1 else bool(friends.get(to, {}).get("libre", false)))
	if not free or not d.get("g") in ["don", "invite"]:
		return true
	_trades._to(id, {"g": "rate", "u": Protocole.text(d.get("u"), 40)} if d.g == "don" else {"g": "non"})
	return false


func _greet(id: int, d: Dictionary) -> void:
	## Un téléphone se présente : version, code, prénom, place libre. Tout est vérifié ici, jamais chez lui.
	var ip := link.address_of(id)
	var who := Protocole.text(d.get("moi"), 40)
	var nom := Protocole.text(d.get("nom"), Protocole.NOM_MAX)
	var token := Protocole.text(d.get("jeton"), 32)
	var why := Protocole.Raison.AUCUNE
	var w: Array = _wrong.get(ip, [0, 0])
	if Time.get_ticks_msec() < int(w[1]):
		why = Protocole.Raison.TROP
	elif Protocole.num(d.get("p"), 0, 999) != Protocole.NUMERO or (Protocole.num(d.get("sig"), 0, 99999) != Protocole.common() if town.on else not Protocole.same_version(Protocole.text(d.get("v"), 16))):
		why = Protocole.Raison.VERSION
	elif who in Settings.get_v("bloques") or town.on and Assemblee.muted(who) or link == tress and Salon.mask(who) in Salon.card().get("bannis", []):
		why = Protocole.Raison.BLOQUE
	elif Protocole.text(d.get("preuve"), 40) != Protocole.proof(code, _nonce.get(id, ""), who):
		why = Protocole.Raison.CODE
		w = [int(w[0]) + 1, 0]
		if int(w[0]) >= TRIES:
			w = [0, Time.get_ticks_msec() + 60000]
		_wrong[ip] = w
	elif nom == "" or Filtre.refuse(nom) != "":
		why = Protocole.Raison.NOM
	else:
		# le même téléphone qui revient après une coupure prend la place de l'ancienne liaison. En ville, il le prouve par un
		# jeton que celui qui anime est seul à connaître : le signe, lui, est montré à tout le monde
		for k in friends.keys():
			if k != id and (friends[k].get("jeton", "") == token and token != "" if town.on else friends[k].moi == who and who != ""):
				link.drop(k, Protocole.Raison.PERDUE)
				_say_bye(k)
		if friends.size() > (Protocole.EN_VILLE if town.on else Protocole.JOUEURS) - 1:
			why = Protocole.Raison.COMPLET
	if why != Protocole.Raison.AUCUNE:
		link.send(id, Protocole.M.NON, {"r": why})
		link.drop(id, why)
		friends.erase(id)
		return
	_wrong.erase(ip)
	var same := [Jeu.state.name] + friends.values().map(func(f: Dictionary) -> String: return f.nom)
	if nom in same:
		nom = nom.left(Protocole.NOM_MAX - 2) + " 2"
	if town.on:
		friends[id].merge({"nom": nom, "look": Protocole.look(d.get("look")), "moi": who, "droit": 1, "etat": "charge", "signe": who, "jeton": token, "libre": Protocole.yes(d.get("libre"))}, true)
		town.welcome(id)
		return
	var known: Dictionary = Settings.get_v("amis").get(who, {})
	friends[id].merge({"nom": nom, "look": Protocole.look(d.get("look")), "moi": who, "droit": clampi(int(known.get("droit_multi" if Jeu.multi() else "droit", welcome)), 1, 3), "etat": "charge"}, true)
	if link == tress:
		friends[id].droit = Salon.right_of(who)
	elif link == bridge:
		friends[id].droit = Visites.right_of(who)
	_send_island(id)


func _send_island(id: int) -> void:
	var f: Dictionary = friends[id]
	var plus := {}
	for s: String in EXTRAS:
		if s != "reserve" or int(f.droit) >= Protocole.Droit.CONSTRUIRE or link == tress:
			plus[s] = _read(s)
	if link == tress:
		plus["etat"] = _read("etat")
	var monde := {}
	for s: String in Rustine.names(Jeu.monde):
		monde[s] = Rustine.view(Jeu.monde, s)
	var list := [[1, String(Jeu.state.name), Compagnons.dressed(Jeu.state.look), 3]]
	for k in _playing():
		list.append([k, friends[k].nom, friends[k].look, int(friends[k].droit)])
	link.send(id, Protocole.M.ILE, {"salon": Salon.public() if link == tress else {}, "toi": id, "droit": int(f.droit), "graine": int(Jeu.monde.graine), "maire": String(Jeu.monde.get("maire", Jeu.state.name)), "hote": String(Jeu.state.name), "nom": f.nom,
		"jour": Clock.tour, "heure": Clock.now(), "instant": Ouvrages.now(), "monde": monde, "plus": plus, "joueurs": list}, Protocole.Voie.ILE)


func _let_in(id: int) -> void:
	var f: Dictionary = friends[id]
	f.etat = "joue"
	_make_friend(id, f.nom, f.look)
	link.send_all(Protocole.M.ARRIVEE, {"id": id, "nom": f.nom, "look": f.look, "droit": int(f.droit), "signe": f.get("signe", ""), "libre": f.get("libre", false)}, _playing(id))
	# d'autres ont pu accoster pendant que son île se construisait : on les lui présente aussi
	for k: int in _playing(id):
		link.send(id, Protocole.M.ARRIVEE, {"id": k, "nom": friends[k].nom, "look": friends[k].look, "droit": int(friends[k].droit), "signe": friends[k].get("signe", ""), "libre": friends[k].get("libre", false), "deja": true})
	if town.on:
		if main.inside:
			main.world.process_mode = Node.PROCESS_MODE_INHERIT      # les habitants vivent aussi pour ceux qui sont dehors
		Son.play("visite", -5.0)
		main.hud.toast("%s arrive en ville" % f.nom, Style.icon("amis"))
		Jeu.stat("retrouvailles")
		_tell()
		return
	# rencontré : il reste dans la liste d'amis, avec le droit qu'on lui a donné
	_remember(f)
	if link == tress:
		Salon.note_guest(f.moi, f.nom, int(f.droit))
	if main.inside:
		main.world.process_mode = Node.PROCESS_MODE_INHERIT
	Son.play("visite", -4.0)
	main.news.push("%s arrive sur l'île !" % f.nom, Style.icon("amis"), [[null, "Un bateau vient d'accoster au ponton."]], Style.MENTHE, 4.0)
	Jeu.stat("visiteurs")
	main.save()
	_tell()


func set_right(id: int, level: int) -> void:
	## L'hôte change ce qu'un ami peut faire. Le choix est retenu pour ses prochaines visites.
	if not hosting() or not friends.has(id):
		return
	var f: Dictionary = friends[id]
	f.droit = clampi(level, 1, 3)
	if link == tress:
		Salon.note_guest(f.moi, f.nom, f.droit)
		link.send_all(Protocole.M.DROITS, {"id": id, "d": int(f.droit)}, _playing(id))
	_remember(f)
	link.send(id, Protocole.M.DROITS, {"d": int(f.droit), "reserve": _read("reserve") if int(f.droit) == Protocole.Droit.CONSTRUIRE or link == tress else {}})
	changed.emit()


func _remember(f: Dictionary) -> void:
	## Le carnet d'amis reste sur ce téléphone, à part des parties : trente personnes au plus.
	if link == bridge:
		visits.learn(Visites.key_of(f.moi), f.nom, f.moi)
		visits.set_right(Visites.key_of(f.moi), int(f.droit))
		return
	var all: Dictionary = Settings.get_v("amis").duplicate()
	var card: Dictionary = all.get(f.moi, {}).duplicate()
	card.merge({"nom": f.nom, "droit" if not Jeu.multi() else "droit_multi": int(f.droit), "vu": int(Time.get_unix_time_from_system())}, true)
	card.get_or_add("droit", int(f.droit))
	all[f.moi] = card
	while all.size() > 30:
		var old: String = all.keys()[0]
		for k: String in all:
			if int(all[k].vu) < int(all[old].vu):
				old = k
		all.erase(old)
	Settings.set_v("amis", all)


func set_welcome(level: int) -> void:
	welcome = clampi(level, 1, 3)
	if Salon.on():
		Salon.card()["accueil"] = welcome
	Settings.set_v("accueil" if role == "hote" and not Jeu.multi() else "accueil_multi", welcome)
	changed.emit()


static func block(who: String, nom: String, on: bool) -> void:
	## Un joueur bloqué ne peut plus entrer, même avec le bon code. On peut revenir sur sa décision.
	var l: Array = Settings.get_v("bloques").duplicate()
	var all: Dictionary = Settings.get_v("amis").duplicate()
	if on and not who in l:
		l.append(who)
		if not all.has(who):
			all[who] = {"nom": nom, "droit": 1, "vu": int(Time.get_unix_time_from_system())}
	elif not on:
		l.erase(who)
	Settings.set_v("bloques", l)
	Settings.set_v("amis", all)


func kick(id: int, and_block := false) -> void:
	if not hosting() or not friends.has(id):
		return
	var f: Dictionary = friends[id]
	if and_block and f.moi != "" and link == tress:
		var out := Salon.mask(f.moi)
		if not out in Salon.card().bannis:
			Salon.card().bannis.append(out)
	elif and_block and f.moi != "":
		block(f.moi, f.nom, true)
	link.send(id, Protocole.M.FIN, {"r": Protocole.Raison.RETIRE})
	link.drop(id, Protocole.Raison.RETIRE)
	_say_bye(id)
	main.save()


func _answer(id: int, d: Dictionary) -> void:
	## « Puis-je prendre ceci ? » L'hôte regarde, note, puis répond : la même chose ne se ramasse jamais deux fois.
	var f: Dictionary = friends[id]
	if d.has("rends"):
		var back := Protocole.num(d.rends, 0, 1 << 30)
		if f.get("pris", {}).has(back):
			_take_back(f.pris[back])
			f.pris.erase(back)
			hurry()
		return
	var q := Protocole.num(d.get("q"), 0, 1 << 30)
	var list := Protocole.text(d.get("l"), 16)
	var key := Protocole.text(d.get("id"), 24)
	var there = main.pickups.ground.get("%s:%s" % [list, key]) if not list in ["fouilles", "plongee"] else main.digs.closed(key) if list == "fouilles" else null
	var r := _grant(id, list, key)
	for k in 5:
		if r[0] or not r[2]:
			break
		await get_tree().create_timer(0.2).timeout      # trop loin ? Son dernier pas est peut-être encore en route : on lui laisse le temps d'arriver
		if not friends.has(id) or not hosting():
			return
		r = _grant(id, list, key)
	if r[0]:
		# de quoi remettre la chose en place si sa réponse arrive trop tard
		var l: Dictionary = f.get_or_add("pris", {})
		l[q] = [list, key, there]
		if l.size() > 6:
			l.erase(l.keys()[0])
	link.send(id, Protocole.M.REPONSE, {"q": q, "ok": r[0], "v": r[1], "reste": r[2]})
	if r[0]:
		hurry()


func _take_back(what: Array) -> void:
	## L'ami n'a pas pu garder ce qu'on lui avait accordé (téléphone figé, réponse trop tardive) : tout revient sur l'île.
	var list: String = what[0]
	var key: String = what[1]
	var pris: Dictionary = Jeu.monde.pris
	match list:
		"rivage", "trouvailles", "champignons":
			pris[list].erase(int(key))
			if what[2] is Array:
				main.pickups.lay("%s:%s" % [list, key], what[2])
		"fouilles":
			pris.get_or_add("fouilles", []).erase(int(key))
			pris.get_or_add("trous", {}).erase(key)
			main.digs.set_crack(int(key), what[2])
		"plongee":
			pris.get_or_add("plongee", []).erase(int(key))
			main.swim.load_world()
		"fleurs":
			pris.fleurs.erase(key)
			if main.nature._flower.has(key):
				main.nature._refresh_flower(key)
		"fruits", "bois", "rochers", "buissons", "grotte":
			var n := int(pris.get_or_add(list, {}).get(key, 0)) - 1
			if n > 0:
				pris[list][key] = n
			else:
				pris[list].erase(key)
			if list == "fruits":
				main.pickups.hang(key)
			elif list == "grotte":
				main.caves.refresh(key)


func _grant(id: int, list: String, key: String) -> Array:
	## [accordé, valeur à jour, refusé alors qu'il en reste : il est trop loin, ou il n'en a pas le droit].
	var pris: Dictionary = Jeu.monde.pris
	var a: Ami = friends[id].get("noeud")
	if int(friends[id].droit) < Protocole.Droit.RAMASSER or a == null:
		return [false, 0, true]
	var near := func(p: Vector2) -> bool: return a.lieu == "" and minf(a.pos2().distance_to(p), a.last2().distance_to(p)) < REACH
	match list:
		"rivage", "trouvailles", "champignons":
			var k := "%s:%s" % [list, key]
			if not main.pickups.ground.has(k):
				return [false, 1, false]
			var v: Array = main.pickups.ground[k]
			if not near.call(Vector2(v[1], v[2])):
				return [false, 0, true]
			main.pickups.forget(k)
			if not pris[list].has(int(key)):
				pris[list].append(int(key))
			return [true, 1, false]
		"fouilles":
			var c := main.digs.closed(key)
			if c.is_empty():
				return [false, 1, false]
			if not near.call(Vector2(c[0], c[1])):
				return [false, 0, true]
			main.digs.dig_out(int(key))
			pris.get_or_add("fouilles", []).append(int(key))
			return [true, 1, false]
		"plongee":
			var at := main.swim.where(int(key))
			if at == Vector2.INF:
				return [false, 1, false]
			if not near.call(at):
				return [false, 0, true]
			pris.get_or_add("plongee", []).append(int(key))
			main.swim.close(int(key))
			return [true, 1, false]
		"fleurs":
			var o: Dictionary = Jeu.monde.fleurs.get(key, {})
			if o.is_empty() or pris.fleurs.has(key):
				return [false, 1, false]
			if not near.call(Vector2(o.x, o.z)):
				return [false, 0, true]
			main.nature.pick_flower(key)
			return [true, 1, false]
		"fruits", "bois":
			var o: Dictionary = Jeu.monde.arbres.get(key, {})
			var most := 1 if list == "fruits" else Pickups.WOOD_HITS
			var n := int(pris[list].get(key, 0))
			if o.is_empty():
				return [false, most, false]
			if Monde.taille_arbre(o, Clock.tour) < 1.0:
				return [false, 0, false]
			if n >= most:
				return [false, n, false]
			if not near.call(Vector2(o.x, o.z)):
				return [false, n, true]
			pris[list][key] = n + 1
			if list == "fruits":
				main.pickups.unhang(key)
			return [true, n + 1, false]
		"grotte":
			# un cristal, un champilune ou la larme de lune : il faut être dans la bonne salle, et tout près
			var most := Cavernes.most(key)
			var n := Cavernes.taken(key)
			if most == 0 or n >= most:
				return [false, n, false]
			var spot := Cavernes.where(key) + Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
			if a.lieu != "grotte:" + key.get_slice(":", 0) or minf(a.pos2().distance_to(spot), a.last2().distance_to(spot)) > REACH:
				return [false, n, true]
			pris.get_or_add("grotte", {})[key] = n + 1
			main.caves.refresh(key)
			return [true, n + 1, false]
		"rochers", "buissons":
			var o: Dictionary = Jeu.monde[list].get(key, {})
			var most := Pickups.ROCK_HITS if list == "rochers" else 1
			var n := int(pris[list].get(key, 0))
			if o.is_empty():
				return [false, most, false]
			if n >= most:
				return [false, n, false]
			if not near.call(Vector2(o.x, o.z)):
				return [false, n, true]
			pris[list][key] = n + 1
			return [true, n + 1, false]
	return [false, 0, false]


func _receive_work(id: int, data: Variant) -> void:
	## Un ami a construit, jardiné ou allumé une lampe. On vérifie, on applique, et tout le monde le voit.
	var f: Dictionary = friends[id]
	var free := (Jeu.creative() or link == tress) and int(f.droit) >= Protocole.Droit.CONSTRUIRE
	var patch := Rustine.clean(data, free)
	var no := {}
	for s: String in patch.keys():
		for k: String in patch[s].keys():
			var lent := main.games.lent(id, k, patch[s][k]) if s == "poses" else -1
			if lent == 0 or lent < 0 and not _allowed(f, s, k, patch[s][k]):
				no.get_or_add(s, []).append(k)
				patch[s].erase(k)
	var bill := _bill(patch) if not Jeu.creative() else {}
	if bill.values().any(func(n: int) -> bool: return n > 0) and bill.keys().any(func(it: String) -> bool: return bill[it] > Jeu.stored(it)):
		# il manque des objets dans la réserve : rien n'est posé
		for s: String in patch:
			if s in Rustine.LISTS or s.begins_with("piece:"):
				no.get_or_add(s, []).append_array(patch[s].keys())
				patch[s] = {}
		bill = {}
	for item: String in bill:
		Jeu.add_stock(item, -int(bill[item]))
	if Rustine.size(patch) > 0:
		main.chantier.forget_undo(patch)
		apply(patch)
		_knows(f, patch)
		main.save()
	if not no.is_empty():
		# ce qui est refusé revient comme avant sur son téléphone
		var back := {}
		for s: String in no:
			var live := _read(s)
			var d := {}
			for k: String in no[s]:
				d[k] = live.get(k)
			back[s] = d
		link.send(id, Protocole.M.REFUS, {"s": back})
	hurry()


func _allowed(f: Dictionary, s: String, k: String, v: Variant) -> bool:
	var right := int(f.droit)
	if s == "grotte":
		# on n'ouvre que ce que l'on a devant soi, et un coup à la fois
		var who: Ami = f.get("noeud")
		return who != null and v != null and Cavernes.beside(k, who.lieu) and Cavernes.fair(k, int(Cavernes.world().get(k, 0)), int(v), right)
	if s == "betes":
		# une bête ne vit que dans un bâtiment qui a de la place pour elle, et personne ne l'emmène
		var home: Dictionary = _read("poses").get(Ferme.owner(k), {})
		var had: Variant = _read(s).get(k)
		return not home.is_empty() and v is Dictionary and Ferme.fair(had, v, right, Clock.tour) and Ferme.rank(k) < int(Ferme.home_info(home.i).get("place", 0)) and (had != null or Ferme.room_left_in(Ferme.owner(k)) > 0)
	if s == "annexes":
		return Annexes.fair(_read(s).get(k), v, right) or v == null and right >= Protocole.Droit.CONSTRUIRE and k.begins_with("petit:")
	if s == "poses" and Ferme.folk_of(k).size() > 0 and not (v is Dictionary and v.get("i") == _read(s).get(k, {}).get("i")):
		return false                     # un bâtiment habité se déplace, mais ne se range pas
	if s == "poses" and v == null and _read(s).get(k, {}).get("i", "") in Chantier.GARDES:
		return false                     # la boîte aux lettres, le panneau et le portail se déplacent, mais ne disparaissent pas
	if right >= Protocole.Droit.CONSTRUIRE:
		if s == "champs":
			# on ne sème que dans une parcelle qui existe, et à un rang qui existe
			var o: Dictionary = _read("poses").get(Potager.owner(k), {})
			return v == null or not o.is_empty() and Potager.is_plot(o.i) and Potager.rank(k) < Potager.size_of(o.i)
		if Jeu.creative() and s in ["batiments", "ponts"]:
			return true
		if s == "reperes":
			return v is Dictionary and (Jeu.creative() or link == tress)      # un port se déplace, il ne disparaît pas
		if link == tress and s in ["batiments", "ponts", "maison"]:
			return _may_build(s, k, v)
		return s in Rustine.CELLS or s.begins_with("piece:") and Jeu.monde.maison.pieces.has(s.trim_prefix("piece:")) or s in ["arbres", "buissons", "rochers", "fleurs", "poses"]
	if right < Protocole.Droit.RAMASSER or not v is Dictionary:
		return false
	# sans le droit de construire : arroser et allumer, rien d'autre
	return only_care(s, k, _read(s).get(k), v)


func _may_build(s: String, k: String, v: Variant) -> bool:
	## Dans une partie privée, chacun bâtit comme chez soi, avec les mêmes limites que celui qui anime.
	if s == "maison":
		return k.get_slice(":", 0) in ["papier", "sol", "dessin"] and Jeu.monde.maison.pieces.has(k.get_slice(":", 1))
	var had: Dictionary = _read(s).get(k, {})
	if s == "ponts":
		return true
	if had.is_empty():
		return v is Dictionary and v.b != "maison" and Chantier.movable(v.b) and main.batiments.find(v.b) == ""
	if v == null:
		return false                     # une maison se déplace, elle ne disparaît pas
	return v.b == had.b and Chantier.movable(had.b)


static func only_care(s: String, k: String, old: Variant, new_: Variant) -> bool:
	## Vrai si ce changement n'est qu'un soin : arroser, allumer ou éteindre. Les deux versions passent par la même mise au
	## propre : l'ami a reçu des nombres arrondis, les nôtres peuvent avoir plus de décimales ou être entiers.
	var x: Variant = Rustine.record(s, k, old)
	var y: Variant = Rustine.record(s, k, new_)
	if not x is Dictionary or not y is Dictionary:
		return false
	var a: Dictionary = x.duplicate()
	var b: Dictionary = y.duplicate()
	if s == "champs" and not b.has("h"):
		a.erase("h")                     # arracher les herbes folles est aussi un soin ; en ajouter, non
	for e: String in (["e"] if s in ["champs", "fleurs"] else (["off"] if s == "poses" or s.begins_with("piece:") else [])):
		a.erase(e)
		b.erase(e)
	return a == b and (s in ["champs", "fleurs", "poses"] or s.begins_with("piece:"))


func _bill(patch: Dictionary) -> Dictionary:
	## Objets à sortir de la réserve (positif) ou à y remettre (négatif) pour accepter ce travail.
	var out := {}
	for s: String in patch:
		if not (s in ["arbres", "buissons", "rochers", "fleurs", "poses"] or s.begins_with("piece:")):
			continue
		var live := _read(s)
		for k: String in patch[s]:
			var was := _item_of(s, live.get(k))
			var now := _item_of(s, patch[s][k])
			if was != now:
				if was != "":
					out[was] = int(out.get(was, 0)) - 1
				if now != "":
					out[now] = int(out.get(now, 0)) + 1
	return out


func _item_of(s: String, o: Variant) -> String:
	if not o is Dictionary or o.is_empty() or o.has("pret"):
		return ""                        # rien, ou un objet prêté : il ne vient pas de la réserve
	return o.i if s == "poses" or s.begins_with("piece:") else main.chantier.item_of(Chantier._kind_of_list(s), o)


# --- appliquer une rustine à l'île affichée --------------------------------------------------------------------------------------

func apply(patch: Dictionary) -> void:
	var w := Jeu.monde
	var area := Rect2()
	var shape := []
	var wet := false
	var paint := false
	for s: String in patch:
		for k: String in patch[s]:
			var v = patch[s][k]
			if role == "ami":
				_patch.note(s, k, v)     # chez l'hôte, au contraire, la différence doit repartir vers tous les amis
			match s:
				"arbres", "buissons", "rochers", "fleurs", "poses", "batiments", "ponts", "reperes":
					area = _swap(s, k, v, area)
				"champs":
					if v == null:
						w.champs.erase(k)
					else:
						w.champs[k] = v
					main.garden.refresh(k)
				"grotte":
					var old := int(Cavernes.world().get(k, 0))
					Rustine.write(w, s, k, v)
					main.caves.friend_did(k, old)
				"betes":
					if v == null:
						w.betes.erase(k)
					else:
						w.betes[k] = v
					main.farm.refresh(k)
				"annexes":
					if v == null:
						Annexes.store().erase(k)
					else:
						Annexes.store()[k] = v
					main.stable.refresh(k)
					main.wild.refresh(k)
				"chemins":
					main.terrain.set_cell(k, int(v) if v != null else -1)
					area = Chantier._grow(area, main.terrain.pos_of(main.terrain._ij(k)))
					paint = true
				"relief":
					main.terrain.set_height(k, int(v) if v != null else 0)
					area = Chantier._grow(area, main.terrain.pos_of(main.terrain._ij(k)))
					shape.append(k)
				"eau":
					main.terrain.set_water(k, v)
					area = Chantier._grow(area, main.terrain.pos_of(main.terrain._ij(k)))
					shape.append(k)
					wet = true
				"maison":
					Rustine.write(w, s, k, v)
					if k == "niveau":
						main.batiments.refresh("maison")
						area = Chantier._grow(area, main.batiments.door)
					elif main.inside and main.room.lieu == "maison:" + k.get_slice(":", 1):
						var l: Dictionary = w.maison.pieces[k.get_slice(":", 1)]
						main.room.show_look(int(l.papier), int(l.sol))
						main.room.show_drawing(main.room.drawing())
				_:
					_apply_rest(s, k, v)
	if paint:
		main.terrain.repaint_all()
	if not shape.is_empty():
		main.terrain.refresh_keys(shape)
		main.terrain.settle_water()
	if area.size != Vector2.ZERO:
		var c := area.get_center()
		var r := area.size.length() * 0.5 + 5.0
		if area.get_area() > 2500.0 and shape.is_empty():
			main.walk.build_aside(true)      # un ami a tout enlevé, ou tout remis : la moitié de l'île a changé d'un coup
		else:
			main.walk.rebuild_area(c, r)
		main.world.refresh_grass(c, r)
		main.outside.reserved = main.batiments.reserved()
		main.deco.touch()
		main.chantier._unfirm()              # une maison ou un pont de plus : la forme que l'on tient en tiendra compte
	if not shape.is_empty():
		main.chantier._follow_ground(area.grow(2.0))      # une fois la carte des passages à jour : elle dit ce qui est sous l'eau
		if wet:
			main.fishing.water_changed()
	if area.size != Vector2.ZERO:
		if not main.inside and not main.chantier.active and not main.player.swimming and not main.player.sitting and main.walk.blocked(main.player.pos2(), 0.18):
			var q := main.walk.nearest_free(main.player.pos2())
			if q.x < 9000:
				main.player.teleport(Vector2(q))
	if main.chantier.active:
		Jeu.inventory_changed.emit()
	main.refresh_action()


func _swap(s: String, k: String, v: Variant, area: Rect2) -> Rect2:
	## Remplace un élément de l'île : l'ancien disparaît, le nouveau apparaît.
	var src: Dictionary = main.outside.store if s == "poses" else Jeu.monde[s]
	var old: Dictionary = src.get(k, {})
	if v is Dictionary and old == v:
		return area
	if main.chantier.ghost.get("id", "") == k and main.chantier.list_of() == s:
		main.chantier.drop_ghost()           # quelqu'un d'autre vient de prendre cet objet
	if not old.is_empty():
		var a := old.duplicate()
		var b: Dictionary = (v as Dictionary).duplicate() if v is Dictionary else {}
		if s == "poses" and v is Dictionary:
			a.erase("off")
			b.erase("off")
			if a == b:
				main.outside.set_lamp(k, not bool(v.get("off", false)))
				src[k] = v
				return area
		if s == "fleurs" and v is Dictionary:
			a.erase("e")
			b.erase("e")
			if a == b:
				src[k] = v
				return area
		area = Chantier._grow(area, Vector2(old.x, old.z))
	match s:
		"poses":
			if src.has(k):
				main.outside.take_away(k)
				src.erase(k)
			if v is Dictionary:
				src[k] = v
				main.outside.put(k)
		"batiments":
			if src.has(k):
				main.batiments.take_away(k)
				src.erase(k)
			if v is Dictionary:
				src[k] = v
				main.batiments.put(k)
		"ponts":
			main.terrain._drop_bridge(k)
			src.erase(k)
			if v is Dictionary:
				src[k] = v
				main.terrain.put_bridge(k)
		"reperes":
			if v is Dictionary:
				src[k] = v
				main.chantier.move_mark(k)
		_:
			var kind := Chantier._kind_of_list(s)
			if src.has(k):
				if s == "arbres":
					main.pickups.unhang(k)
				main.nature.take_away(kind, k)
				src.erase(k)
			if v is Dictionary:
				src[k] = v
				main.nature.put(kind, k)
				if s == "arbres":
					main.pickups.hang(k)
	if v is Dictionary:
		area = Chantier._grow(area, Vector2(v.x, v.z))
	return area


func _apply_rest(s: String, k: String, v: Variant) -> void:
	## Meubles d'une pièce, ramassage du jour et tout ce que l'hôte nous raconte de son île.
	if s.begins_with("piece:"):
		var d := Rustine.view(Jeu.monde, s)
		if d.get(k) == v and v != null:
			return
		var shown: bool = main.inside and main.room.lieu == "maison:" + s.trim_prefix("piece:")
		if shown and d.has(k):
			main.room.poses.take_away(k)
		Rustine.write(Jeu.monde, s, k, v)
		if shown and v != null:
			main.room.poses.put(k)
		if shown:
			main.room.walk.build_grid()
		return
	if s.begins_with("pris:"):
		var list := s.trim_prefix("pris:")
		if _granted.has("%s:%s" % [list, k]):
			_meanwhile["%s:%s" % [list, k]] = v      # l'hôte a peut-être frappé le même rocher : son compte aura le dernier mot
			return
		Rustine.write(Jeu.monde, s, k, v)
		match list:
			"fruits":
				if main.nature.trees.has(k):
					main.pickups.hang(k)
			"fleurs":
				if main.nature._flower.has(k):
					main.nature._refresh_flower(k)
			"plongee":
				if v == null:
					main.swim.load_world()
				else:
					main.swim.close(int(k))
			"grotte":
				main.caves.refresh(k)
		return
	if role != "ami":
		return
	match s:
		"sol":
			if _granted.has(k):
				return
			if v is Array and v.size() == 4 and Db.items.has(v[0]):
				Jeu.visite.sol[k] = v
				main.pickups.lay(k, v)
			else:
				Jeu.visite.sol.erase(k)
				main.pickups.forget(k)
		"fentes":
			if v != null:
				Jeu.visite.fentes[k] = v
			else:
				Jeu.visite.fentes.erase(k)
			if not _granted.has("fouilles:" + k) or v is Array and v.size() == 3:
				main.digs.set_crack(int(k), v)
		"reserve":
			if v != null and Db.items.has(k):
				Jeu.visite.get_or_add("reserve", {})[k] = Protocole.num(v, 0, 99999)
			elif Jeu.visite.has("reserve"):
				Jeu.visite.reserve.erase(k)
		"habitants":
			if v is Dictionary and Db.habitants.has(k):
				Jeu.visite.habitants[k] = v
			else:
				Jeu.visite.habitants.erase(k)
			main.folk.guest_change(k)
		"musee":
			if v != null:
				Jeu.visite.musee[k] = v
				main.museum.show_again()
		"fete":
			if v is Dictionary:
				Jeu.visite.fete[k] = v
			else:
				Jeu.visite.fete.erase(k)
			main.events.show_scenery.call_deferred()
		"garage":
			if v != null:
				Jeu.visite.garage[k] = v
			else:
				Jeu.visite.garage.erase(k)
		"etat":
			Salon.hear(k, v)
			if k.begins_with("h:") or k in ["projets", "travaux", "visiteurs"]:
				main._refresh_goal()
		"progres":
			_hear_progress(k, v)
		"divers":
			_apply_news(k, v)


var _deeds := {}                     ## réussites à envoyer à l'hôte : « genre:clé » -> nombre
var _deed_t := 0.0


func _on_deed(genre: String, k: String, n: int) -> void:
	## Ce que l'on réussit chez un ami compte pour son île : on le lui dit, plusieurs choses à la fois.
	if gate.alone() and not Jeu.creative():
		Salon.note(genre, k, n)
	if role != "ami" or stage != "joue" or not Jeu.guest() or Jeu.creative() or Jeu.right() < Protocole.Droit.RAMASSER:
		return
	if genre == "t" and k in Avancee.PRIVE or genre == "f" and not k.begins_with("rencontre_"):
		return
	if genre in ["o", "f", "r", "c", "d", "z"]:
		_deeds[[genre, k]] = 1
	elif genre in ["m", "v", "q"]:
		_flush_deeds()
		_deeds[[genre, k]] = n
	else:
		_deeds[[genre, k]] = int(_deeds.get([genre, k], 0)) + n


func _flush_deeds() -> void:
	if _deeds.is_empty():
		return
	var l := []
	for x: Array in _deeds:
		l.append([x[0], x[1], _deeds[x]])
	_deeds.clear()
	link.send(1, Protocole.M.EXPLOIT, {"l": l})


func _hear_progress(k: String, v: Variant) -> void:
	## L'île vient de retenir quelque chose : une étape, un succès, un niveau. On le fête aussi de ce côté.
	if Jeu.creative():
		return
	var id := k.substr(2)
	var fresh := v != null
	if k.begins_with("g:"):
		fresh = fresh and not Guide.store().has(id)
	elif k.begins_with("s:"):
		fresh = fresh and not Jeu.state.succes.has(id)
	var before := Jeu.level()
	Avancee.put(k, v)
	for l in range(before + 1, Jeu.level() + 1):
		Jeu.level_up.emit(l)
	if not fresh:
		pass
	elif k.begins_with("g:") and Guide.PAS.has(id):
		var c: Array = Guide.CHAPITRES[Guide.chapter_of(id)]
		main.guide.celebrate(id, Guide.chapter_done(Guide.chapter_of(id)) >= c[4].size())
	elif k.begins_with("s:") and Db.succes.has(id):
		main.goals.celebrate(id)
	elif k.begins_with("v:"):
		main.wheels.refresh_button()
	if k[0] in ["g", "m", "d", "q", "o", "e"]:
		main._refresh_goal()


func _apply_news(k: String, v: Variant) -> void:
	match k:
		"saison":
			if v in Saison.ORDRE:
				Jeu.visite["saison"] = v
				main.meteo.refresh()
				main.folk.dress()
		"meteo":
			if Saison.METEOS.has(v):
				Jeu.visite["meteo"] = v
				main.meteo.refresh()
		"date":
			Jeu.visite["date"] = Protocole.text(v, 24)
		"nom":
			Jeu.visite["nom"] = Protocole.text(v, 24)
		"etoiles":
			Jeu.visite["etoiles"] = clampf(Protocole.text(v, 8).to_float(), 0.8, 1.0)
			main.pickups.hang_all()
		"phare":
			Jeu.visite["phare"] = 1 if Protocole.yes(v) else 0
		"pierre":
			main.places.set_stone_awake(Protocole.yes(v))


# --- côté ami -----------------------------------------------------------------------------------------------------------------

func join_far(salle: String, with_code: String, nom: String) -> void:
	## En visite chez un ami de la liste, qui vient de dire oui.
	if salle.length() != 40 or with_code == "":
		return
	close()
	host_name = nom
	use(bridge)
	role = "ami"
	stage = "appel"
	_call = {"salle": salle, "adresse": "", "port": 0, "code": with_code, "t": 14.0, "essais": 0}
	if main.mode == Main.Mode.JEU:
		main.hud.toast("On largue les amarres…", Style.icon("ancre"))
	if _dial() != OK:
		_go_home(Protocole.Raison.PERDUE)
		return
	changed.emit()


func _dial() -> Error:
	return bridge.knock_at(_call.salle, true) if link == bridge else link.join(_call.adresse, _call.port)


func join(address: String, port: int, with_code: String) -> void:
	close()
	if with_code.length() == Salon.LONG:
		use(tress)
	if link.join(address, port) != OK:
		failed.emit("Cette adresse ne répond pas.")
		return
	role = "ami"
	stage = "appel"
	_call = {"adresse": address, "port": port, "code": with_code, "t": WAIT, "essais": 0}
	changed.emit()


## En ville, celui qui anime est peut-être un inconnu. On n'écoute de lui que ce qui montre les gens : ni l'avancée, ni les outils,
## ni les bâtiments, ni le calendrier de personne ne passent par là.
const TOWN_HEARS := [Protocole.M.QUI, Protocole.M.NON, Protocole.M.FIN, Protocole.M.ILE, Protocole.M.ETATS, Protocole.M.ARRIVEE, Protocole.M.DEPART,
	Protocole.M.GESTE, Protocole.M.TENUE, Protocole.M.BAVARDE, Protocole.M.PHRASE, Protocole.M.TROC, Protocole.M.JEU]


func _guest_hears(kind: int, data: Variant) -> void:
	if town.on and (not kind in TOWN_HEARS or stage != "joue" and not kind in TOWN_HEARS.slice(0, 4)):
		return
	var d := Protocole.dict(data)
	match kind:
		Protocole.M.QUI:
			if stage in ["appel", "retour"]:
				var who := Assemblee.mask(Settings.me()) if town.on else Settings.me()      # à un inconnu, un signe et rien d'autre
				link.send(1, Protocole.M.BONJOUR, {"p": Protocole.NUMERO, "v": Protocole.version(), "sig": Protocole.common(), "preuve": Protocole.proof(_call.code, Protocole.text(d.get("n"), 40), who), "moi": who, "nom": Jeu.state.name, "look": Jeu.guest_look() if not Jeu.multi() and not town.on and link != tress else Jeu.state.look, "libre": Assemblee.loose_slot(), "jeton": town.token if town.on else ""})
		Protocole.M.NON:
			if town.on:
				town.refused(Protocole.num(d.get("r"), 0, 99))
			else:
				_go_home(Protocole.num(d.get("r"), 0, 99))
		Protocole.M.FIN:
			if town.on:
				town.regroup(true)
			elif link == tress and Protocole.num(d.get("r"), 0, 99) == Protocole.Raison.RELAIS:
				if stage == "ile":
					_broken = Protocole.Raison.RELAIS
				elif stage == "joue":
					gate.lost(true)
				else:
					_go_home(Protocole.Raison.PERDUE)
			else:
				_go_home(Protocole.num(d.get("r"), 0, 99, Protocole.Raison.FERMEE))
		Protocole.M.ILE:
			if town.on:
				town.arrive(d)
			elif stage in ["appel", "retour"] and not d.has("ville"):
				_arrive(d)
		Protocole.M.ETATS:
			if data is PackedByteArray:
				_hear_states(data)
		Protocole.M.RUSTINE:
			if stage == "joue":
				_hear_patch(d)
			elif stage == "ile":
				_queue.append(d)
		Protocole.M.REFUS:
			if stage == "joue":
				_hear_patch(d)
				Son.play("refus", -8.0)
				main.hud.toast("%s n'a pas pu garder ce changement" % host_name, Style.icon("stop"))
		Protocole.M.REPONSE:
			var q := Protocole.num(d.get("q"), 0, 1 << 30)
			if _late.has(q):
				_late.erase(q)
				if Protocole.yes(d.get("ok")):
					link.send(1, Protocole.M.DEMANDE, {"rends": q})
			else:
				_answers[q] = [Protocole.yes(d.get("ok")), Protocole.num(d.get("v"), 0, 99), Protocole.yes(d.get("reste"))]
				# la nouvelle « ce n'est plus sur l'île » suit de près, parfois dans la même image : elle ne doit pas
				# effacer l'objet avant que le geste en cours ne l'ait mis dans le sac
				if Protocole.yes(d.get("ok")) and _asked.has(q):
					_granted[_asked[q]] = true
		Protocole.M.ARRIVEE:
			_newcomer(d)
		Protocole.M.DEPART:
			see_off(Protocole.num(d.get("id"), 0, 1 << 30), Protocole.yes(d.get("cache")))
		Protocole.M.GESTE:
			var a: Ami = friends.get(Protocole.num(d.get("id"), 0, 1 << 30), {}).get("noeud")
			var n := Protocole.text(d.get("n"), 16)
			if a and n in Protocole.GESTES:
				a.gesture(n)
		Protocole.M.TENUE:
			var id := Protocole.num(d.get("id"), 0, 1 << 30)
			if friends.has(id) and friends[id].has("noeud"):
				friends[id].look = Protocole.look(d.get("l"))
				friends[id].noeud.wear(friends[id].look)
		Protocole.M.BAVARDE:
			var v: Villager = main.folk.all.get(Protocole.text(d.get("q"), 16))
			var t := Protocole.text(d.get("t"), 160)
			if v is Figurant and Causettes.known(t, friends.values().map(func(f: Dictionary) -> String: return f.nom) + [host_name, String(Jeu.state.name)]):
				(v as Figurant).say(t, Protocole.real(d.get("s"), 0.0, 8.0, 3.0))
		Protocole.M.PHRASE:
			_hear_words(Protocole.num(d.get("id"), 0, 1 << 30), d)
		Protocole.M.FAIT:
			_done[Protocole.num(d.get("q"), 0, 1 << 30)] = Protocole.yes(d.get("ok"))
		Protocole.M.NUIT:
			if stage == "joue":
				night.hear(d)
		Protocole.M.DROITS:
			if d.has("id"):
				var other := Protocole.num(d.id, 0, 1 << 30)
				if friends.has(other):
					friends[other].droit = Protocole.num(d.get("d"), 1, 3, 3)
					changed.emit()
				return
			_hear_right(Protocole.num(d.get("d"), 1, 3, 1), Protocole.dict(d.get("reserve")))
		Protocole.M.EFFET:
			var a: Ami = friends.get(Protocole.num(d.get("id_"), 0, 1 << 30), {}).get("noeud")
			if a and not main.inside:
				main.pickups.echo(Protocole.text(d.get("g"), 12), Protocole.text(d.get("id"), 24), a.global_position)
		Protocole.M.TROC:
			_trades.guest_hears(d)
		Protocole.M.JEU:
			if d.has("j"):
				_word_for_me(Protocole.num(d.get("de"), 0, 1 << 30), d)
			elif town.on:
				main.recess.hears(Protocole.num(d.get("de"), 0, 1 << 30), d)
			elif d.get("c") is String:       # « c » écrit : un mot de la course au circuit ; une liste, c'est l'équipe d'un jeu entre amis
				main.rally.hears(Protocole.num(d.get("de"), 0, 1 << 30), d)
			elif d.has("m"):
				if stage == "joue":
					live_hears(Protocole.num(d.get("de"), 0, 1 << 30), d)
			elif stage == "joue":
				main.games.hears(1, d)


func _hear_patch(d: Dictionary) -> void:
	if not Jeu.guest():
		return                           # une nouvelle de l'île d'un ami n'a de sens que chez lui
	var day := Protocole.num(d.get("j"), 0, 999999, Clock.tour)
	var patch := Rustine.clean_host(d.get("s"))
	var fresh := day != Clock.tour and d.has("j")
	if fresh:
		Clock.tour = day
		Clock.count()
	main.chantier.forget_undo(patch)
	apply(patch)
	if fresh:
		_morning()


func _morning() -> void:
	## L'île de l'ami vient de se renouveler : ce qui en dépend se remet à jour, le reste arrive par les rustines.
	main.nature.renew()
	for id in main.batiments.renew():
		main.walk.rebuild_area(Vector2(main.batiments.nodes[id].at.x, main.batiments.nodes[id].at.z), 6.0)
	main.garden.refresh_all()
	main.pickups.hang_all()              # ce que portent les arbres change à chaque tour
	main.meteo.refresh()
	if Jeu.partner():
		main.mail.renew()


func _newcomer(d: Dictionary) -> void:
	var id := Protocole.num(d.get("id"), 1, 1 << 30)
	if id == me or friends.has(id) or friends.size() >= Protocole.EN_VILLE:
		return
	friends[id] = {"nom": Protocole.text(d.get("nom"), Protocole.NOM_MAX), "look": Protocole.look(d.get("look")), "moi": "", "droit": Protocole.num(d.get("droit"), 1, 3, 1), "etat": "joue", "signe": Protocole.text(d.get("signe"), 16), "libre": Protocole.yes(d.get("libre"))}
	if town.on and (Filtre.refuse(friends[id].nom) != "" or friends[id].nom == ""):
		friends[id].nom = "Quelqu'un"
	if town.on and Assemblee.muted(friends[id].signe):
		town._hide(id)                   # on a choisi de ne plus le voir : il ne nous verra pas non plus
		return
	_make_friend(id, friends[id].nom, friends[id].look)
	if not Protocole.yes(d.get("deja")):
		Son.play("visite", -6.0)
		main.hud.toast(("%s arrive en ville" if town.on else "%s arrive sur l'île") % friends[id].nom, Style.icon("amis"))
	_tell()


func _hear_right(level: int, reserve: Dictionary) -> void:
	if not Jeu.guest():
		return
	Jeu.visite["droit"] = level
	Jeu.visite.erase("reserve")
	if level >= Protocole.Droit.CONSTRUIRE or link == tress:
		Jeu.visite["reserve"] = _clean_reserve(reserve, link == tress)
	if level < Protocole.Droit.CONSTRUIRE and main.chantier.active and main.chantier.fence.is_empty():
		main.chantier.close()
	_patch.learn(Rustine.names(Jeu.visite, false), _read)
	main.refresh_action()
	main.hud.toast({1: "%s te laisse te promener", 2: "%s te laisse ramasser et pêcher", 3: "%s te laisse construire"}[level] % host_name, Style.icon("cle"))
	changed.emit()


static func _clean_reserve(v: Variant, all_ := false) -> Dictionary:
	var out := {}
	for id in Protocole.dict(v):
		if id is String and Db.items.has(id) and (Db.items[id].type in Jeu.TO_RESERVE or all_):
			out[id] = Protocole.num(v[id], 0, 99999)
	return out


func _arrive(d: Dictionary) -> void:
	## L'île de l'ami est arrivée : on la vérifie, on la construit, puis on accoste.
	var again := stage == "retour"
	stage = "ile"
	_broken = 0
	if not again and main.mode != Main.Mode.TITRE:
		main.save()
	changed.emit()
	me = Protocole.num(d.get("toi"), 2, 1 << 30, 2)
	host_name = Protocole.text(d.get("hote"), Protocole.NOM_MAX)
	if Filtre.refuse(host_name) != "":
		host_name = "ton ami"
	var private := Salon.clean_card(d.get("salon")) if link == tress else {}
	_from_far = link == bridge
	var w := Monde.vide(Protocole.num(d.get("graine"), 0, 1 << 30, 1))
	w.maison.pieces["salon"] = {"papier": 0, "sol": 0, "poses": {}}
	var all := Protocole.dict(d.get("monde"))
	var clean := Rustine.clean_host(all)
	for s: String in clean:
		for k: String in clean[s]:
			Rustine.write(w, s, k, clean[s][k])
	var plus := Protocole.dict(d.get("plus"))
	w["n"] = 1000
	w["marque"] = "j%d_%d_" % [me, randi() % 1000]
	w["droit"] = Protocole.num(d.get("droit"), 1, 3, 1)
	if not private.is_empty():
		w["chez"] = 1
	w["maire"] = Protocole.text(d.get("maire"), Protocole.NOM_MAX)
	for k: String in ["habitants", "musee", "sol", "fentes", "fete"]:
		w[k] = Protocole.dict(plus.get(k)).duplicate(true)
	w["garage"] = Rustine.clean_host({"garage": plus.get("garage")}).get("garage", {})
	if w.droit >= Protocole.Droit.CONSTRUIRE or w.has("chez"):
		w["reserve"] = _clean_reserve(plus.get("reserve"), w.has("chez"))
	var more := Protocole.dict(plus.get("divers"))
	w["nom"] = Protocole.text(more.get("nom"), 24)
	w["saison"] = more.saison if more.get("saison") in Saison.ORDRE else "printemps"
	w["meteo"] = more.meteo if Saison.METEOS.has(more.get("meteo")) else "soleil"
	w["date"] = Protocole.text(more.get("date"), 24)
	w["etoiles"] = clampf(Protocole.text(more.get("etoiles"), 8).to_float(), 0.8, 1.0)
	w["phare"] = 1 if Protocole.yes(more.get("phare")) else 0
	if Protocole.yes(more.get("creatif")):
		w["creatif"] = 1
	elif not w.batiments.has("maison"):
		stage = "appel"
		_go_home(Protocole.Raison.PERDUE)
		return
	Son.play("quete", -8.0)
	main._busy = true
	main.player.locked = true
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.6)
	main.mode = Main.Mode.CINEMATIQUE
	main.close_windows()
	main.hud.set_visible_hud(false)
	if main.player.sitting:
		main.player.stand_up()
	var from := main.player.pos2()
	if main.inside:
		main._leave_room_now()
	for id in friends.keys():
		_forget_friend(id)
	friends.clear()
	Jeu.visite = w
	if w.has("chez"):
		Jeu.visite = {}
		Jeu.join_salon(private.id, w.has("creatif"))
		Jeu.visite = w
		Salon.hear_card(private)
		var state_: Dictionary = Rustine.clean_host({"etat": plus.get("etat")}).get("etat", {})
		Jeu.state["habitants"] = {}
		for k: String in state_:
			Salon.hear(k, state_[k])
		Jeu.state.merge({"visiteurs": {"qui": "", "jour": 0, "prochain": 0, "vus": {}}})
	elif not again:
		# son solo reste où il en est : il emporte ses piécettes, son sac et ses tenues, et trouve l'avancée de l'île
		own_level = Jeu.level()
		Jeu.be_guest(w.has("creatif"))
	if w.has("creatif"):
		Avancee.unlock(Jeu.state)
	else:
		var told: Dictionary = Rustine.clean_host({"progres": plus.get("progres")}).get("progres", {})
		Avancee.adopt(told)
	_deeds.clear()
	Clock.guided = true
	Clock.running = false
	Ouvrages.skew = 0.0
	Ouvrages.skew = Protocole.real(d.get("instant"), 0.0, 4.0e9, Ouvrages.now()) - Ouvrages.now()      # les chantiers suivent son horloge
	Clock.tour = Protocole.num(d.get("jour"), 1, 999999, 1)
	Clock.follow(Protocole.real(d.get("heure"), 0.0, 1.0e11, Clock.now()))
	Clock.count()
	main.player.visible = true
	main.player.avatar.apply_look(Jeu.state.look)
	await main.travel.show_island("")
	if again and not main.walk.blocked(from, 0.2):
		main.player.teleport(from)
		main.cam.snap()
	main.places.set_stone_awake(Protocole.yes(more.get("pierre")))
	main.events.show_scenery()
	for p in Protocole.list(d.get("joueurs"), Protocole.JOUEURS):
		if p is Array and p.size() == 4:
			_quiet_newcomer(p)
	_patch.forget()
	_patch.learn(Rustine.names(w, false), _read)
	stage = "joue"
	if _broken != 0:
		if link == tress and _broken in [Protocole.Raison.PERDUE, Protocole.Raison.RELAIS]:
			await main.voile.open(0.4)
			main._busy = false
			main._start_controls()
			gate.lost(_broken == Protocole.Raison.RELAIS)
			return
		_go_home(_broken)
		return
	_silence = 0.0
	link.send(1, Protocole.M.PRET, {})
	_pace()
	_spread_look()
	if w.has("chez"):
		_tell_far()
	for q: Dictionary in _queue:
		_hear_patch(q)
	_queue.clear()
	DisplayServer.screen_set_keep_on(true)
	Jeu.stat("visites")
	if not again:
		await main.voile.say("Bienvenue sur %s." % (w.nom if w.nom != "" else "l'île " + Style.de(host_name)), 1.6)
	await main.voile.open(0.9)
	main._busy = false
	if stage == "joue":
		main._start_controls()
		main.refresh_action()
		main._refresh_goal()
		if not again:
			if w.has("chez"):
				main.news.push(String(w.nom) if w.nom != "" else "Partie privée", Style.icon("amis"), [[Style.icon("cle"), RIGHTS[int(w.droit)][1] if int(w.droit) < 3 else "Tu peux tout faire, comme dans ta partie à toi"], [Style.icon("ile"), "L'île reste ouverte, même quand quelqu'un s'en va"]], Style.CIEL, 5.0)
			else:
				main.news.push("Chez %s" % host_name, Style.icon("amis"), [[Style.icon("cle"), RIGHTS[int(w.droit)][1]], [Style.icon("ancre"), "La barque te ramène quand tu veux"]], Style.CIEL, 5.0)
	_tell()


const RIGHTS := {
	1: ["Se promener", "Tu peux te promener et discuter"],
	2: ["Ramasser", "Tu peux ramasser, pêcher et arroser"],
	3: ["Construire", "Tu peux aussi construire avec la réserve de l'île"],
}


func _quiet_newcomer(p: Array) -> void:
	var id := Protocole.num(p[0], 1, 1 << 30)
	if id != me and not friends.has(id):
		friends[id] = {"nom": Protocole.text(p[1], Protocole.NOM_MAX), "look": Protocole.look(p[2]), "moi": "", "droit": Protocole.num(p[3], 1, 3, 1), "etat": "joue"}
		_make_friend(id, friends[id].nom, friends[id].look)


func _lost() -> void:
	## Pas de réponse, ou liaison coupée pour de bon.
	if town.on:
		town.refused()
		return
	if link == tress and by_web():
		_go_home(Protocole.Raison.PERDUE)
		return
	if stage == "retour" and int(_call.essais) < 4 or stage == "appel" and int(_call.essais) < CALLS - 1:
		_call.essais = int(_call.essais) + 1
		_call.t = QUIET / 5.0 if stage == "retour" else WAIT
		_dial()
		return
	_go_home(Protocole.Raison.PERDUE)


func _reach_again() -> void:
	## Coupure en pleine partie (tunnel, écran éteint…) : on frappe à nouveau à la porte, sans rien dire au joueur trop vite.
	stage = "retour"
	main.games.leave()
	main.recess.leave()
	_call.t = QUIET / 5.0
	_call.essais = 0
	main.hud.hint("La liaison a sauté. On retente…", QUIET)
	for f: Dictionary in friends.values():
		if f.get("noeud"):
			f.noeud.visible = false
	if _dial() != OK:
		_go_home(Protocole.Raison.PERDUE)
	changed.emit()


func _go_home(why: int) -> void:
	## Retour chez soi : le titre si l'on n'était pas encore arrivé, sinon un petit trajet.
	if stage == "ile":
		_broken = why                    # l'île se construit : on finit, puis on repart
		return
	var text: String = Protocole.RAISONS.get(why, Protocole.RAISONS[Protocole.Raison.PERDUE])
	if link == tress and gate.busy:
		refused_why = text               # la porte décide de la suite : une autre adresse, internet, ou l'animer soi-même
		refused_for = why
		tress.close()
		role = ""
		stage = ""
		return
	var there := Jeu.guest()
	close()
	failed.emit(text)
	if there:
		main.hud.clear_hint()
		await leave_visit(text)
	elif main.mode == Main.Mode.JEU:
		main.hud.toast(text, Style.icon("ancre"))


func ask_leave() -> void:
	main._ask("On rentre à la maison ?", [{"t": "Oui, larguez les amarres"}, {"t": "Encore un peu"}], func(k: int) -> void:
		if k == 0:
			go_back())


func go_back() -> void:
	## L'ami choisit de partir.
	if role == "ami" and stage == "joue":
		_flush_deeds()                   # ses dernières réussites comptent aussi
		link.flush()
		if link == tress:
			main.save()                  # avec l'île de tous, telle qu'elle est à cet instant
	close()
	leave_visit("")


func go_home_first() -> void:
	## On quitte l'île de l'ami pour repartir aussitôt de chez soi : la partie se rouvre toute seule.
	_from_far = true
	go_back()
	_from_far = true


func leave_visit(text: String) -> void:
	if not Jeu.guest():
		return
	main.save()
	main._busy = true
	main.player.locked = true
	Son.play("depart", -6.0)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.6)
	main.mode = Main.Mode.CINEMATIQUE
	main.close_windows()
	main.hud.set_visible_hud(false)
	if main.player.sitting:
		main.player.stand_up()
	main._busy = false
	if text != "":
		await main.voile.say(text, 2.4)
	var far := _from_far
	_from_far = false
	await main._back_to_title()
	if far:
		await main.resume_home()         # d'une visite, on rentre droit chez soi


# --- demander à l'hôte ------------------------------------------------------------------------------------------------------------

func claim(list: String, key: String) -> int:
	## Avant de ramasser quelque chose chez un ami, on demande : deux joueurs ne prennent jamais la même chose.
	## 1 : accordé. 0 : il ne reste plus rien ici. -1 : pas de réponse, ou refusé alors qu'il en reste (trop loin) ; rien ne tombe.
	if role != "ami" or town.on:
		hurry.call_deferred()
		return 1
	if stage != "joue":
		return -1
	_q += 1
	var q := _q
	_asked[q] = "%s:%s" % [list, key]
	link.send(1, Protocole.M.DEMANDE, {"q": q, "l": list, "id": key})
	var waited := 0.0
	while not _answers.has(q) and waited < PATIENCE and stage == "joue":
		await get_tree().process_frame
		waited += minf(get_process_delta_time(), 0.12)
	var r: Array = _answers.get(q, [false, -1, false])
	if not _answers.has(q):
		_late[q] = true
	_answers.erase(q)
	_asked.erase(q)
	if stage != "joue":
		return -1
	if int(r[1]) < 0 or r[2] and not r[0]:       # pas de réponse, ou refusé alors qu'il en reste : rien ne tombe ici non plus
		main.hud.toast("%s ne répond pas, réessaie" % host_name, Style.icon("wifi"))
		return -1
	var pris: Dictionary = Jeu.visite.pris
	if r[0]:
		# le geste qui suit comptera lui-même ce coup-ci
		var tag := "%s:%s" % [list, key]
		_granted[tag] = true
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			_granted.erase(tag)
			if _meanwhile.has(tag) and stage == "joue":
				_apply_rest("pris:" + list, key, _meanwhile[tag])
			_meanwhile.erase(tag))
		if list in ["bois", "rochers", "grotte"]:
			if int(r[1]) > 1:
				pris.get_or_add(list, {})[key] = int(r[1]) - 1
			else:
				pris.get_or_add(list, {}).erase(key)
		elif list in Rustine.MARKS:
			pris[list].erase(key)
	elif list in Rustine.MARKS and int(r[1]) > 0:
		pris.get_or_add(list, {})[key] = int(r[1])
		if list == "grotte":
			main.caves.refresh(key)          # quelqu'un est passé avant nous : il n'y a plus rien ici
	elif list in ["rivage", "trouvailles", "champignons"]:
		main.pickups.forget("%s:%s" % [list, key])
		main.hud.toast("Quelqu'un vient de le prendre", Style.icon("main"))
	return 1 if r[0] else 0


func demand(what: String, args: Array) -> bool:
	## Demande à celui qui anime de faire quelque chose pour l'île, et attend sa réponse.
	if role != "ami" or stage != "joue" or town.on:
		return false
	_flush_deeds()
	_q += 1
	var q := _q
	link.send(1, Protocole.M.ORDRE, {"q": q, "f": what, "a": args})
	var waited := 0.0
	while not _done.has(q) and waited < PATIENCE * 1.5 and stage == "joue":
		await get_tree().process_frame
		waited += minf(get_process_delta_time(), 0.12)
	var ok: bool = _done.get(q, false)
	_done.erase(q)
	return ok


func _obey(id: int, d: Dictionary) -> void:
	## Un ami décide quelque chose pour l'île : on vérifie qu'il en a le droit et que c'est possible, puis on le fait.
	var what := Protocole.text(d.get("f"), 12)
	var ok := link == tress and orders.allowed(id, what) and orders.obey(what, Protocole.list(Salon.tidy(d.get("a")), 6), id)
	if friends.has(id):
		link.send(id, Protocole.M.FAIT, {"q": Protocole.num(d.get("q"), 0, 1 << 30), "ok": ok})
	if ok:
		hurry()


func _tell_far() -> void:
	## Ce que l'on a réussi loin d'ici (en ville, en voyage, sans réseau) compte aussi pour l'île.
	var l := Salon.told()
	if not l.is_empty() and not Jeu.creative():
		link.send(1, Protocole.M.EXPLOIT, {"l": l, "loin": true})
	Salon.forget_told()
	for it: String in Jeu.state.get("a_donner", {}):
		Jeu._put_away(it, int(Jeu.state.a_donner[it]))
	Jeu.state.erase("a_donner")
	if not Jeu.state.records.has("surprises"):
		Jeu.state.records["surprises"] = range(2, Jeu.level() + 1)      # il arrive en cours de route : les surprises commencent avec le prochain niveau
	var todo: Array = Salon.card().get("ordres", [])
	Salon.card()["ordres"] = []
	for o: Variant in todo:
		if o is Array and o.size() == 2:
			orders.ask(String(o[0]), o[1])


func new_code(fresh: String) -> bool:
	## Le code change : ceux qui sont là le reçoivent aussitôt, l'ancien n'ouvre plus rien.
	if fresh.length() != Salon.LONG or not Salon.on():
		return false
	if tress.web.active() and tress.web.hosting:
		tress.web.forget_kept()
	Salon.card()["code"] = fresh
	Salon.card()["rev"] = 0
	code = fresh
	if role == "hote":
		tress.close_web()
		gate.opened()
		hurry()
	main.save()
	changed.emit()
	return true


func talk(who: String, on: bool) -> void:
	if role == "ami" and stage == "joue":
		link.send(1, Protocole.M.PARLE, {"qui": who, "on": on})


func refuse(i: Interactable) -> bool:
	## Chez un ami : ce qui n'est pas permis est expliqué, jamais ignoré en silence. Dans une partie privée, tout est à tous.
	if not Jeu.guest() or Jeu.partner():
		return false
	if i.kind in ["objet", "fleur", "arbre", "rocher", "buisson", "fouille", "insecte", "eau_peche", "lampe", "plonge"] and Jeu.right() < Protocole.Droit.RAMASSER:
		Son.play("refus", -8.0)
		main.hud.toast("%s n'a pas ouvert la cueillette" % host_name, Style.icon("bouclier"))
		return true
	var words: String = {
		"lettre": "C'est le courrier %s. Même les îles ont droit à leurs secrets." % Style.de(host_name),
		"lit": "Le lit %s a l'air très moelleux. On ne s'endort pas chez les gens, ils finissent par éteindre la lumière." % Style.de(host_name),
		"mairie": "Le registre de l'île appartient à %s." % host_name,
		"fete": "Les fêtes d'ici, c'est %s qui les organise. Glisse-lui l'idée !" % host_name,
		"borne": "La borne de course attend l'habitant de l'île. Demande à %s de lancer un départ." % host_name,
	}.get(i.kind, "")
	if words == "":
		return false
	main._narrate([words])
	return true


# --- gestes, tenues, effets, paroles ------------------------------------------------------------------------------------------------

func _spread_gesture(n: String) -> void:
	if role == "" and n in Protocole.GESTES:
		trip.gesture(n)
	if role == "" or not n in Protocole.GESTES:
		return
	if role == "ami":
		if stage == "joue":
			link.send(1, Protocole.M.GESTE, {"n": n})
	else:
		link.send_all(Protocole.M.GESTE, {"id": 1, "n": n}, _playing())


func _relay_gesture(id: int, n: String) -> void:
	if not n in Protocole.GESTES or not friends[id].has("noeud"):
		return
	friends[id].noeud.gesture(n)
	link.send_all(Protocole.M.GESTE, {"id": id, "n": n}, _playing(id))


func _spread_look() -> void:
	if role == "":
		trip.show_look()
	elif role == "ami" and stage == "joue":
		link.send(1, Protocole.M.TENUE, {"l": Compagnons.dressed(Jeu.state.look)})
	elif role == "hote":
		link.send_all(Protocole.M.TENUE, {"id": 1, "l": Compagnons.dressed(Jeu.state.look)}, _playing())


func show_look() -> void:
	## Le compagnon a changé : les amis le voient aussi.
	_spread_look()


func tell_words(who: String, text: String, secs: float) -> void:
	## Ce que dit un villageois se lit aussi chez les amis.
	if role == "hote" and company():
		link.send_all(Protocole.M.BAVARDE, {"q": who, "t": text, "s": secs}, _playing())


func _spread_effect(kind: String, id: String) -> void:
	if town.on:
		return                           # les arbres de la ville sont à chacun
	if role == "ami" and stage == "joue":
		link.send(1, Protocole.M.EFFET, {"g": kind, "id": id})
	elif role == "hote":
		link.send_all(Protocole.M.EFFET, {"id_": 1, "g": kind, "id": id}, _playing())


func _relay_effect(from: int, kind: String, id: String) -> void:
	if not kind in ["arbre", "bois", "rocher", "buisson"] or not friends[from].has("noeud"):
		return
	if not main.inside:
		main.pickups.echo(kind, id, friends[from].noeud.global_position)
	link.send_all(Protocole.M.EFFET, {"id_": from, "g": kind, "id": id}, _playing(from))


const PHRASES := ["Coucou !", "Suis-moi !", "J'arrive !", "Attends-moi !", "Regarde ça !", "Merci !", "Bravo !", "Trop beau !", "On pêche ?", "On construit ?", "On fait la course ?", "Par ici !", "Oui !", "Non merci", "Désolé !", "À bientôt !",
	"On danse ?", "On monte dans la roue ?", "On va en haut de la tour ?", "On fait les boutiques ?"]
const EN_VILLE := [0, 1, 2, 3, 4, 5, 6, 7, 11, 12, 13, 14, 15, 16, 17, 18, 19]      ## celles qui ont un sens à Belle-Étoile


func say(k: int, text := "") -> String:
	## Dit une phrase toute faite, ou un court message. Renvoie la raison d'un refus.
	if text != "" and town.on:
		return "En ville, on se parle avec les phrases toutes faites."
	if text != "":
		var why := Filtre.refuse(text)
		if why != "":
			return why
	var d := {"t": text.left(Protocole.PHRASE_MAX)} if text != "" else {"k": k}
	main.tags.say(text if text != "" else PHRASES[k])
	if role == "":
		trip.say(d)
	elif role == "ami" and stage == "joue":
		link.send(1, Protocole.M.PHRASE, d)
	elif role == "hote":
		d["id"] = 1
		link.send_all(Protocole.M.PHRASE, d, _playing())
	return ""


func _relay_words(id: int, d: Dictionary) -> void:
	## L'hôte repasse chaque message au filtre avant de le montrer ou de le transmettre.
	var now := Time.get_ticks_msec()
	if now - int(friends[id].get("parle", 0)) < 700:
		return
	friends[id]["parle"] = now
	var t := _words(d)
	if t == "" or town.on and not d.has("k"):
		return
	_hear_words(id, d)
	link.send_all(Protocole.M.PHRASE, {"id": id, "k": d.k} if d.has("k") else {"id": id, "t": t}, _playing(id))


static func _words(d: Dictionary) -> String:
	if d.has("k"):
		return PHRASES[Protocole.num(d.k, 0, PHRASES.size() - 1)]
	var t := Protocole.text(d.get("t"), Protocole.PHRASE_MAX)
	return t if t != "" and Filtre.refuse(t) == "" else ""


func _hear_words(id: int, d: Dictionary) -> void:
	var a: Ami = friends.get(id, {}).get("noeud")
	var t := _words(d)
	if a == null or t == "" or d.has("t") and (town.on or not Settings.get_v("ecrire")):
		return
	a.say(t)
	Son.play("message", -8.0)
	if not a.visible:
		main.hud.toast("%s : %s" % [a.nom, t], Style.icon("message"))


func meet(id: int) -> void:
	## On s'approche d'un ami : saluer, offrir, échanger.
	if friends.has(id):
		main._open_panel(AmiPanel.new(self, id))

