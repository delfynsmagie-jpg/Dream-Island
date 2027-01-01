class_name Relais
extends Liaison
## Le même fil entre les téléphones, mais par internet, pour se retrouver à Belle-Étoile sans être sur le même Wi-Fi. Les
## téléphones ne se connaissent pas : un petit serveur (dossier « serveur ») leur passe les messages sans les lire ni les
## garder. C'est lui qui donne les numéros ; le premier arrivé porte le 1 et anime la ville, comme sur un Wi-Fi.

## Le même fil sert aux parties privées : on ne frappe alors qu'à la porte dont on connaît le code, et le serveur garde l'île pour
## le moment où plus personne n'est dedans.

signal opened(id: int)               ## la porte s'ouvre : 1 anime, les autres suivent
signal cut(code: int)                ## plus de fil de ce côté-ci (voir les codes ci-dessous)
signal kept(rev: int)                ## le serveur a bien rangé l'île (-1 : il n'en a pas voulu)
signal fetched(b: PackedByteArray)   ## l'île que gardait le serveur, vide s'il n'en a pas
signal freed(ville: String)          ## on attendait devant une ville pleine : une place s'est libérée, et elle nous est gardée une minute

const REPRISE := 4001                ## celui qui animait la ville est parti : chacun revient, le premier prend la suite
const FERME := 4002                  ## les rencontres par internet sont fermées pour tout le monde
const COMPLET := 4003                ## toutes les villes sont pleines
const TROP := 4004                   ## ce téléphone parle trop
const VIDE := 4005                   ## personne n'a (encore) ouvert d'île avec ce code
const RENVOI := 4100                 ## renvoyé par celui qui anime : 4100 + Protocole.Raison
const PERDU := 0                     ## coupé, ou jamais joint

const PING := 3.0                    ## signe de vie : le serveur y répond tout seul
const KNOCK := 8.0                   ## sans réponse à la porte après ce temps-là, on renonce
const DEAF := 11.0                   ## plus rien du serveur : la liaison est coupée
const MUTE := 7.0                    ## plus rien de celui qui anime : son téléphone s'est éteint
const FULL := 20000                  ## octets en attente de départ : on saute les états, le prochain les remplacera
const BIG := 46000                   ## le serveur raccroche au-delà de 48 Ko
const LOT := 255                     ## premier octet d'un message trop gros pour partir d'un coup : une île entière, en morceaux
const PART := 40000                  ## une île à garder part par morceaux de cette taille

static var address := "?"            ## « wss://… » ; vide : les rencontres par internet n'existent pas

static var apart := 0                ## des villes à part, pour les essais : ils ne croisent pas de vrais joueurs

var private := false                 ## vrai : une partie privée ; faux : la grande ville
var calm := false                    ## une ligne où l'on attend, sans jouer : moins de signes de vie (le serveur en veut un toutes les neuf secondes)
var mute := MUTE:                    ## combien de temps celui qui anime peut se taire (voir Appels, où il parle peu)
	set(v):
		if v != mute:
			mute = v
			_lead_heard = Time.get_ticks_msec()      # on recompte à partir de maintenant
var garde := {}                      ## ce que le serveur a en réserve pour cette île : {rev, taille, tour, v, maj}, vide s'il n'a rien
var ville := ""                      ## nom de la ville où l'on est, pour pouvoir l'éviter
var queued := false                  ## on attend dehors, devant une ville pleine : pas encore de numéro, et c'est normal
var sent := 0                        ## messages envoyés depuis le début : le serveur gratuit en accepte beaucoup, pas une infinité

var _w: WebSocketPeer
var _me := 0
var _ids := {}                       ## côté animation : ceux qui sont là
var _since := 0
var _heard := 0
var _lead_heard := 0
var _asked := 0
var _delay := 0
var _pass := ""                      ## clé reçue en arrivant : elle rend sa ville à celui dont le réseau a changé
var _closing: Array = []             ## lignes qui finissent de raccrocher : [prise, depuis]
var _room := ""                      ## partie privée : la porte où l'on frappe
var _parts := {}                     ## l'île que le serveur est en train de nous rendre
var _parts_n := 0
var _lots := {}                      ## messages en morceaux qui arrivent : expéditeur -> {n, m}
var _lot := 0


func _init(for_island := false) -> void:
	private = for_island


func far(_id: int) -> bool:
	return true


static func url() -> String:
	if address == "?":
		address = String(Db.read_json("res://data/serveur.json").get("ville", ""))
	return address


static func room() -> int:
	## Tous ceux dont le jeu se comprend vont dans la même ville (voir Protocole.common).
	if apart > 0:
		return apart
	return Protocole.common()


static func base() -> String:
	## L'adresse du serveur, sans « /ville » au bout.
	return url().trim_suffix("/ville")


func active() -> bool:
	return _w != null


func host(_from := 0, _room := 0) -> Error:
	return ERR_UNAVAILABLE               # c'est le serveur qui décide de qui anime : on frappe, voir knock()


func join(_address: String, _p := 0) -> Error:
	return ERR_UNAVAILABLE


func knock(avoid: Array = [], more := {}) -> Error:
	## Frappe à la porte de la ville. La réponse arrive par « opened », ou « cut ». « more » : « vers » une ville et aucune autre, « groupe »
	## et « jeton » quand on arrive à plusieurs, « attend » pour patienter dehors (voir serveur/src/index.js).
	var to := "%s?p=%d" % [url(), room()]
	if not avoid.is_empty():
		to += "&evite=" + ",".join(PackedStringArray(avoid.slice(-8)))
	for k: String in more:
		to += "&%s=%s" % [k, str(more[k]).uri_encode()]
	return _call(to)


func knock_at(room_: String, visitor := false) -> Error:
	## Frappe à la porte d'une partie privée (voir Salon.room). Un visiteur n'en a que le code : il ne l'anime pas à la place de
	## celui qui est en train de l'ouvrir.
	if room_ != _room:
		_pass = ""
	_room = room_
	return _call("%s/ile?n=%s&p=%d%s" % [base(), room_, Protocole.NUMERO, "&visite=1" if visitor else ""])


func _call(to: String) -> Error:
	close()
	if url() == "":
		return ERR_UNCONFIGURED
	var w := WebSocketPeer.new()
	w.inbound_buffer_size = 1 << 18
	w.outbound_buffer_size = 1 << 18
	if _pass != "":
		to += "&cle=" + _pass.uri_encode()
	var e := w.connect_to_url(to)
	if e != OK:
		return e
	_w = w
	_since = Time.get_ticks_msec()
	_heard = _since
	return OK


func close(_why := 0) -> void:
	if _w:
		if _w.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_w.close(1000)
			_closing.append([_w, Time.get_ticks_msec()])
		else:
			_w.close(-1)
	_w = null
	_me = 0
	queued = false
	garde = {}
	_parts.clear()
	ville = ""
	hosting = false
	_ids.clear()
	_rate.clear()
	_lots.clear()


func sweep() -> void:
	## Une ligne se ferme proprement si on l'écoute encore un instant.
	for k in range(_closing.size() - 1, -1, -1):
		var w: WebSocketPeer = _closing[k][0]
		w.poll()
		if w.get_ready_state() == WebSocketPeer.STATE_CLOSED or Time.get_ticks_msec() - int(_closing[k][1]) > 2000:
			_closing.remove_at(k)


func drop(id: int, why := 0) -> void:
	if hosting and _ids.has(id):
		_w.send_text(JSON.stringify({"t": "renvoie", "id": id, "r": why}))


func address_of(id: int) -> String:
	return "relais:%d" % id              # chacun la sienne : l'adresse d'un joueur ne sort pas du serveur


func delay_of(_id: int) -> int:
	return _delay


func send(id: int, kind: int, data: Variant, lane := Protocole.Voie.SURE) -> void:
	send_all(kind, data, [id], lane)


func send_all(kind: int, data: Variant, ids: Array, lane := Protocole.Voie.SURE) -> void:
	if _w == null or _me == 0 or ids.is_empty() or _w.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if lane == Protocole.Voie.VIVE and _w.get_current_outbound_buffered_amount() > FULL:
		return
	var b := Protocole.pack(kind, data)
	if b.size() > BIG - 4096:
		var n := ceili(b.size() / float(PART))
		if n > 24:
			push_warning("Relais : message trop gros (%d octets), genre %d" % [b.size(), kind])
			return
		_lot = _lot % 250 + 1
		for k in n:
			var m := PackedByteArray([LOT, _lot, k, n])
			m.append_array(b.slice(k * PART, (k + 1) * PART))
			_send_raw(m, ids)
		return
	_send_raw(b, ids)


func _send_raw(b: PackedByteArray, ids: Array) -> void:
	if hosting:
		# un seul envoi pour tout le monde : le serveur le recopie
		var to := ids.filter(func(id: int) -> bool: return _ids.has(id))
		if to.is_empty():
			return
		var head := PackedByteArray()
		head.resize(1 + 4 * to.size())
		head[0] = to.size()
		for k in to.size():
			head.encode_u32(1 + 4 * k, to[k])
		head.append_array(b)
		b = head
	if b.size() > BIG:
		push_warning("Relais : message trop gros (%d octets)" % b.size())
		return
	_w.send(b, WebSocketPeer.WRITE_MODE_BINARY)
	sent += 1


func flush() -> void:
	pass                                 # chaque message part dès qu'il est écrit


# --- l'île que garde le serveur ---------------------------------------------------------------------------------------------------

func keep(b: PackedByteArray, tour: int) -> bool:
	## Celui qui anime confie l'île au serveur. La réponse arrive par « kept ».
	if not hosting or _w == null or _w.get_ready_state() != WebSocketPeer.STATE_OPEN or b.is_empty():
		return false
	var n := ceili(b.size() / float(PART))
	if n > 250:
		return false
	_w.send_text(JSON.stringify({"t": "range", "n": n, "taille": b.size(), "tour": tour, "v": Jeu.VERSION}))
	for k in n:
		var m := PackedByteArray([0, k])
		m.append_array(b.slice(k * PART, (k + 1) * PART))
		_w.send(m, WebSocketPeer.WRITE_MODE_BINARY)
	return true


func fetch() -> void:
	## Demande l'île gardée. Elle arrive par « fetched ».
	_parts.clear()
	_parts_n = 0
	if hosting and _w:
		_w.send_text(JSON.stringify({"t": "donne"}))


func forget_kept() -> void:
	## Le code a changé, ou la partie est effacée : derrière cette porte-ci, il n'y a plus rien.
	if hosting and _w:
		_w.send_text(JSON.stringify({"t": "oublie"}))


func _hear_part(b: PackedByteArray) -> void:
	if b.size() < 3 or b[1] == 0 or b[0] >= b[1]:
		return
	_parts_n = b[1]
	_parts[int(b[0])] = b.slice(2)
	if _parts.size() < _parts_n:
		return
	var out := PackedByteArray()
	for k in _parts_n:
		out.append_array(_parts.get(k, PackedByteArray()))
	_parts.clear()
	fetched.emit(out)


func poll() -> void:
	if _w == null:
		return
	_w.poll()
	var now := Time.get_ticks_msec()
	for k in 400:
		if _w == null or _w.get_ready_state() != WebSocketPeer.STATE_OPEN or _w.get_available_packet_count() == 0:
			break
		var b := _w.get_packet()
		_heard = now
		if _w.was_string_packet():
			_order(b.get_string_from_utf8(), now)
		else:
			_hear(b, now)
	if _w == null:
		return
	match _w.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			if now - _since > int(KNOCK * 1000.0):
				_end(PERDU)
		WebSocketPeer.STATE_OPEN:
			if now - _asked > int((PING * 2.0 if calm else PING) * 1000.0):
				_asked = now
				_w.send_text("ping")
			if now - _heard > int((DEAF * 2.0 if calm else DEAF) * 1000.0) or _me == 0 and not queued and now - _since > int(KNOCK * 1000.0) or _me > 1 and now - _lead_heard > int(mute * 1000.0):
				_end(PERDU)
		WebSocketPeer.STATE_CLOSED:
			_end(_w.get_close_code() if _w.get_close_code() >= 4000 else PERDU)


func _order(t: String, now: int) -> void:
	## Ce que dit le serveur lui-même, en petits textes.
	if t == "pong":
		_delay = now - _asked
		return
	var j := JSON.new()
	if j.parse(t) != OK:
		return
	var d := Protocole.dict(j.data)
	match d.get("t"):
		"bienvenue":
			if _me != 0:
				return
			_me = Protocole.num(d.get("id"), 1, 1 << 30, 1)
			hosting = _me == 1
			ville = Protocole.text(d.get("ville"), 16)
			_pass = Protocole.text(d.get("cle"), 40)
			var g := Protocole.dict(d.get("garde"))
			if not g.is_empty():
				garde = {"rev": Protocole.num(g.get("rev"), 0, 1 << 40), "taille": Protocole.num(g.get("taille"), 0, 1 << 30), "tour": Protocole.num(g.get("tour"), 0, 1 << 30), "v": Protocole.num(g.get("v"), 0, 9999), "maj": Protocole.num(g.get("maj"), 0, 1 << 50)}
			_lead_heard = now
			opened.emit(_me)
		"arrive":
			var id := Protocole.num(d.get("id"), 0, 1 << 30)
			if hosting and id > 1 and not _ids.has(id):
				_ids[id] = true
				joined.emit(id)
		"part":
			var id := Protocole.num(d.get("id"), 0, 1 << 30)
			if _ids.erase(id):
				_rate.erase(id)
				left.emit(id, Protocole.num(d.get("r"), 0, 99))
		"adieu":
			_end(Protocole.num(d.get("c"), 0, 9999))
		"gardee":
			kept.emit(Protocole.num(d.get("rev"), -1, 1 << 40, -1))
		"vide":
			fetched.emit(PackedByteArray())
		"attend":
			queued = true
		"place":
			freed.emit(Protocole.text(d.get("ville"), 16))


func _hear(b: PackedByteArray, now: int) -> void:
	## Ce que se disent les téléphones : même vérification que sur un Wi-Fi.
	var from := 1
	if hosting:
		if b.size() < 6:
			return
		from = b.decode_u32(0)
		if from == 0 and private:
			_hear_part(b.slice(4))       # le serveur lui-même : l'île qu'il gardait
			return
		if b.size() < 10:
			return
		if not _ids.has(from):
			return
		if _too_many(from):
			drop(from, Protocole.Raison.TROP)
			return
		b = b.slice(4)
	else:
		_lead_heard = now
	if b.size() > 4 and b[0] == LOT:
		b = _gather(from, b)
		if b.is_empty():
			return
	var m := Protocole.unpack(b)
	if not m.is_empty():
		message.emit(from, m[0], m[1])


func _gather(from: int, b: PackedByteArray) -> PackedByteArray:
	## Recolle un gros message. Un seul à la fois et par expéditeur : un morceau d'un autre envoi repart de zéro.
	if b[3] == 0 or b[3] > 24 or b[2] >= b[3]:
		return PackedByteArray()
	var l: Dictionary = _lots.get(from, {})
	if l.get("lot") != b[1] or l.get("n") != b[3]:
		l = {"lot": b[1], "n": b[3], "m": {}}
		_lots[from] = l
	l.m[int(b[2])] = b.slice(4)
	if l.m.size() < int(l.n):
		return PackedByteArray()
	var out := PackedByteArray()
	for k in int(l.n):
		out.append_array(l.m[k])
	_lots.erase(from)
	return out


func _end(code: int) -> void:
	close()
	cut.emit(code)
