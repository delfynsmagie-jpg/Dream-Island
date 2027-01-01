class_name Appels
extends RefCounted
## S'appeler entre amis d'une même partie privée, où que chacun soit : l'un en ville, l'autre resté sur l'île. Ce fil ne raconte que
## deux choses, qui joue en ce moment et où ; et il porte les invitations : « viens, on t'attend à l'arène ».
##
## Comme en voyage (voir Rencontre), il passe par le petit serveur, derrière une porte que seul le code de la partie permet de trouver.
## Le premier arrivé porte le numéro 1 et passe les mots des autres ; s'il s'en va, un autre prend la suite. Il ne sert qu'aux
## parties privées : en solo, on ne connaît personne d'avance, et la ville s'occupe du reste.

const PORTE := "appels"
const BATTE := 8.0                   ## secondes entre deux signes de vie du numéro 1
const SOURD := 30.0                  ## sans lui pendant ce temps-là, on se rappelle
const AGAIN := [1.5, 4.0, 10.0, 30.0, 60.0, 120.0]
const POLI := 7.0                    ## quelqu'un qui ne se présente pas n'entre pas
const LIEUX := {"ile": "sur l'île", "ville": "en ville", "nuages": "dans les nuages", "voyage": "en voyage"}
const M := Protocole.M

var share: Partage
var web := Relais.new(true)
var on := false
var friends := {}                    ## numéro -> {nom, moi, signe (le sien, en ville), sig (sa version), ou, v (le nom de sa ville)}
var _room := ""
var _me := 0
var _wait := 0.0
var _tries := 0
var _look := 0.0
var _beat := 0.0
var _said := ""


func setup(s: Partage) -> void:
	share = s
	web.mute = SOURD
	web.opened.connect(_opened)
	web.cut.connect(_cut)
	web.joined.connect(func(id: int) -> void: friends[id] = {"t": 0.0})
	web.left.connect(_left)
	web.message.connect(_hears)


static func where() -> String:
	if Jeu.in_town():
		return "ville"
	return "nuages" if Nuages.here() else ("voyage" if Jeu.dream() else "ile")


func city() -> String:
	## La ville où je suis, parmi toutes celles qui sont ouvertes : les amis de la partie m'y retrouvent.
	return share.web.ville if Jeu.in_town() and share.town.on else ""


func gathered() -> Dictionary:
	## Un ami de la partie déjà en ville, par internet ; vide s'il n'y a personne.
	for id: int in online():
		if friends[id].ou == "ville" and String(friends[id].get("v", "")) != "" and int(friends[id].sig) == Protocole.common():
			return friends[id].merged({"id": id})
	return {}


func wanted() -> bool:
	return Rencontre.allowed() and Jeu.state.get("started", false) and share.main.mode != Main.Mode.TITRE


func online() -> Array:
	## Ceux de la partie qui jouent en ce moment : [numéro…], sans soi.
	return friends.keys().filter(func(id: int) -> bool: return friends[id].has("nom")) if on and _me > 0 else []


func knows(sign_: String) -> bool:
	## Ce joueur croisé en ville est-il un ami de la partie ?
	return sign_ != "" and online().any(func(id: int) -> bool: return friends[id].signe == sign_)


# --- la ligne --------------------------------------------------------------------------------------------------------------------

func frame(delta: float) -> void:
	web.sweep()
	_look -= delta
	if _look <= 0.0:
		_look = 1.0
		var want := wanted()
		var room := Rencontre.door(PORTE) if want else ""
		if want and (not on or room != _room):
			leave()
			on = true
			_room = room
			_tries = 0
			_wait = 0.4
		elif not want and on:
			leave()
	if not on:
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0 and web.knock_at(_room) != OK:
			_later()
		return
	web.poll()
	if _me == 0:
		return
	if _me == 1:
		for id: int in friends.keys():
			if not friends[id].has("nom"):
				friends[id].t = float(friends[id].t) + delta
				if friends[id].t > POLI:
					web.drop(id, Protocole.Raison.PERDUE)
					friends.erase(id)
	_beat -= delta
	var here := where()
	var v := city()
	if here + v != _said or _me == 1 and _beat <= 0.0:
		_said = here + v
		_beat = BATTE
		if _me == 1:
			web.send_all(M.MOI, {"id": 1, "ou": here, "v": v}, online())
		else:
			web.send(1, M.MOI, {"ou": here, "v": v})


func leave() -> void:
	on = false
	_wait = 0.0
	_me = 0
	friends.clear()
	web.close()


func _later() -> void:
	_wait = AGAIN[mini(_tries, AGAIN.size() - 1)] * randf_range(0.85, 1.25)
	_tries += 1


func _opened(id: int) -> void:
	_me = id
	_tries = 0
	_said = where() + city()
	_beat = BATTE
	friends.clear()
	if id > 1:
		web.send(1, M.BONJOUR, _card())


func _cut(code: int) -> void:
	_me = 0
	friends.clear()
	if on:
		if code in [Relais.COMPLET, Relais.FERME]:
			_tries = AGAIN.size()
		elif code == Relais.REPRISE:
			_tries = 0
		_later()


func _card() -> Dictionary:
	return {"nom": String(Jeu.state.name), "moi": Salon.mask(Settings.me()), "signe": Assemblee.mask(Settings.me()), "sig": Protocole.common(), "ou": where(), "v": city(), "cle": Visites.key() if Visites.allowed() else ""}


static func read(d: Dictionary) -> Dictionary:
	## Une carte de visite, remise au propre ; vide si l'on n'en veut pas.
	var nom := Protocole.text(d.get("nom"), Protocole.NOM_MAX)
	var who := Protocole.text(d.get("moi"), 40)
	if nom == "" or Filtre.refuse(nom) != "" or who == "" or who in Salon.card().get("bannis", []) or Settings.get_v("bloques").any(func(x: String) -> bool: return Salon.mask(x) == who):
		return {}
	return {"nom": nom, "moi": who, "signe": Protocole.text(d.get("signe"), 16), "sig": Protocole.num(d.get("sig"), 0, 1 << 20), "ou": place(d.get("ou")), "v": Protocole.text(d.get("v"), 16), "cle": Visites.clean(d.get("cle"))}


static func place(v: Variant) -> String:
	var t := Protocole.text(v, 8)
	return t if LIEUX.has(t) else "ile"


func _left(id: int, _why: int) -> void:
	if friends.erase(id):
		web.send_all(M.DEPART, {"id": id}, online())


func say(to: int, d: Dictionary) -> void:
	## Un mot pour un seul ami : une invitation, ou sa réponse.
	if _me == 0 or not friends.has(to):
		return
	if _me == 1:
		web.send(to, M.JEU, d.merged({"de": 1}, true))
	else:
		web.send(1, M.JEU, d.merged({"a": to}, true))


func _hears(from: int, kind: int, data: Variant) -> void:
	var d := Protocole.dict(data)
	if _me == 1:
		if not friends.has(from):
			return
		var f: Dictionary = friends[from]
		if not f.has("nom"):
			if kind == M.BONJOUR:
				_welcome(from, d)
			return
		match kind:
			M.MOI:
				f.ou = place(d.get("ou"))
				f["v"] = Protocole.text(d.get("v"), 16)
				web.send_all(M.MOI, {"id": from, "ou": f.ou, "v": f.v}, online().filter(func(k: int) -> bool: return k != from))
			M.JEU:
				var now := Time.get_ticks_msec()
				if now - int(f.get("mot", 0)) < 250 or var_to_bytes(d).size() > 600:
					return
				f["mot"] = now
				var to := Protocole.num(d.get("a"), 0, 1 << 30)
				if to == 1:
					_ring(from, d)
				elif friends.get(to, {}).has("nom"):
					web.send(to, M.JEU, d.merged({"de": from}, true))
		return
	var id := Protocole.num(d.get("id"), 0, 1 << 30)
	match kind:
		M.ARRIVEE:
			var c := read(d)
			if id > 0 and id != _me and not c.is_empty() and friends.size() < Protocole.JOUEURS + 2:
				friends[id] = c
				share.visits.learn(c.cle, c.nom)      # ceux d'une partie privée se retrouvent dans la liste d'amis
		M.DEPART:
			friends.erase(id)
		M.MOI:
			if friends.has(id):
				friends[id].ou = place(d.get("ou"))
				friends[id]["v"] = Protocole.text(d.get("v"), 16)
		M.JEU:
			_ring(Protocole.num(d.get("de"), 0, 1 << 30), d)


func _welcome(id: int, d: Dictionary) -> void:
	var c := read(d)
	if c.is_empty() or online().size() >= Protocole.JOUEURS + 1:
		web.drop(id, Protocole.Raison.BLOQUE)
		friends.erase(id)
		return
	for k: int in friends.keys():        # il revient par un autre réseau : son ancienne ligne ne compte plus
		if k != id and friends[k].get("moi", "") == c.moi:
			friends.erase(k)
			web.send_all(M.DEPART, {"id": k}, online())
	friends[id] = c
	share.visits.learn(c.cle, c.nom)
	var mine := _card()
	mine["id"] = 1
	web.send(id, M.ARRIVEE, mine)
	for k: int in online():
		if k != id:
			web.send(id, M.ARRIVEE, friends[k].merged({"id": k}))
			web.send(k, M.ARRIVEE, c.merged({"id": id}))


func _ring(from: int, d: Dictionary) -> void:
	if not friends.get(from, {}).has("nom"):
		return
	if d.has("place"):                   # sa ville est pleine, il voudrait nous y rejoindre ; ou la réponse à la même question
		share.town.asked(from, friends[from], Protocole.dict(d.get("place")))
		return
	share.main.defis.called(from, friends[from], d, true)
