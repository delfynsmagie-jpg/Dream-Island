class_name Relais
extends Liaison
## Le même fil entre les téléphones, mais par internet, pour se retrouver à Belle-Étoile sans être sur le même Wi-Fi. Les
## téléphones ne se connaissent pas : un petit serveur (dossier « serveur ») leur passe les messages sans les lire ni les
## garder. C'est lui qui donne les numéros ; le premier arrivé porte le 1 et anime la ville, comme sur un Wi-Fi.

signal opened(id: int)               ## la ville nous ouvre : 1 l'anime, les autres la suivent
signal cut(code: int)                ## plus de fil de ce côté-ci (voir les codes ci-dessous)

const REPRISE := 4001                ## celui qui animait la ville est parti : chacun revient, le premier prend la suite
const FERME := 4002                  ## les rencontres par internet sont fermées pour tout le monde
const COMPLET := 4003                ## toutes les villes sont pleines
const TROP := 4004                   ## ce téléphone parle trop
const RENVOI := 4100                 ## renvoyé par celui qui anime : 4100 + Protocole.Raison
const PERDU := 0                     ## coupé, ou jamais joint

const PING := 3.0                    ## signe de vie : le serveur y répond tout seul
const KNOCK := 8.0                   ## sans réponse à la porte après ce temps-là, on renonce
const DEAF := 11.0                   ## plus rien du serveur : la liaison est coupée
const MUTE := 7.0                    ## plus rien de celui qui anime : son téléphone s'est éteint
const FULL := 20000                  ## octets en attente de départ : on saute les états, le prochain les remplacera
const BIG := 46000                   ## le serveur raccroche au-delà de 48 Ko

static var address := "?"            ## « wss://… » ; vide : les rencontres par internet n'existent pas

static var apart := 0                ## des villes à part, pour les essais : ils ne croisent pas de vrais joueurs

var ville := ""                      ## nom de la ville où l'on est, pour pouvoir l'éviter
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


static func url() -> String:
	if address == "?":
		address = String(Db.read_json("res://data/serveur.json").get("ville", ""))
	return address


static func room() -> int:
	## Chaque version du jeu a ses villes : 0.11.2 donne 112, 1.4.0 donne 1040.
	if apart > 0:
		return apart
	var p := Protocole.version().split(".")
	return int(p[0]) * 1000 + int(p[1]) * 10 + int(p[2]) if p.size() >= 3 else 1


func active() -> bool:
	return _w != null


func host(_from := 0, _room := 0) -> Error:
	return ERR_UNAVAILABLE               # c'est le serveur qui décide de qui anime : on frappe, voir knock()


func join(_address: String, _p := 0) -> Error:
	return ERR_UNAVAILABLE


func knock(avoid: Array = []) -> Error:
	## Frappe à la porte. La réponse arrive par « opened », ou « cut ».
	close()
	if url() == "":
		return ERR_UNCONFIGURED
	var w := WebSocketPeer.new()
	w.inbound_buffer_size = 1 << 17
	w.outbound_buffer_size = 1 << 17
	var to := "%s?p=%d" % [url(), room()]
	if not avoid.is_empty():
		to += "&evite=" + ",".join(PackedStringArray(avoid.slice(-8)))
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
	ville = ""
	hosting = false
	_ids.clear()
	_rate.clear()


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
		push_warning("Relais : message trop gros (%d octets), genre %d" % [b.size(), kind])
		return
	_w.send(b, WebSocketPeer.WRITE_MODE_BINARY)
	sent += 1


func flush() -> void:
	pass                                 # chaque message part dès qu'il est écrit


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
			if now - _asked > int(PING * 1000.0):
				_asked = now
				_w.send_text("ping")
			if now - _heard > int(DEAF * 1000.0) or _me == 0 and now - _since > int(KNOCK * 1000.0) or _me > 1 and now - _lead_heard > int(MUTE * 1000.0):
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


func _hear(b: PackedByteArray, now: int) -> void:
	## Ce que se disent les téléphones : même vérification que sur un Wi-Fi.
	var from := 1
	if hosting:
		if b.size() < 10:
			return
		from = b.decode_u32(0)
		if not _ids.has(from):
			return
		if _too_many(from):
			drop(from, Protocole.Raison.TROP)
			return
		b = b.slice(4)
	else:
		_lead_heard = now
	var m := Protocole.unpack(b)
	if not m.is_empty():
		message.emit(from, m[0], m[1])


func _end(code: int) -> void:
	close()
	cut.emit(code)
