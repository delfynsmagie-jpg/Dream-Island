class_name Liaison
extends RefCounted
## Le fil entre les téléphones (ENet, en UDP) : ouvrir, rejoindre, envoyer, recevoir. Ne connaît rien au jeu.

signal joined(id: int)               ## côté hôte : un téléphone de plus. Côté ami : l'hôte a répondu (numéro 1)
signal left(id: int, why: int)
signal message(id: int, kind: int, data: Variant)

const RATE_MAX := 260                ## messages par seconde et par téléphone : au-delà, on raccroche

var hosting := false
var port := 0

var _c: ENetConnection
var _peers := {}
var _next := 2
var _rate := {}
var _bye := 0


func active() -> bool:
	return _c != null


func far(_id: int) -> bool:
	## Vrai si ce joueur est au bout d'internet : les nouvelles vont et viennent moins vite.
	return false


func host(from := Protocole.PORT, room := Protocole.JOUEURS + 3) -> Error:
	## Ouvre l'île. Si la porte est prise par un autre jeu, on essaie les suivantes.
	close()
	for k in 6:
		var c := ENetConnection.new()
		if c.create_host_bound("*", from + k, room, Protocole.Voie.size()) == OK:
			_c = c
			port = from + k
			hosting = true
			return OK
	return ERR_CANT_CREATE


func join(address: String, p := Protocole.PORT) -> Error:
	close()
	var c := ENetConnection.new()
	var e := c.create_host(1, Protocole.Voie.size())
	if e != OK:
		return e
	var peer := c.connect_to_host(address, p, Protocole.Voie.size())
	if peer == null:
		c.destroy()
		return ERR_CANT_CONNECT
	_c = c
	port = p
	hosting = false
	_adopt(peer, 1)
	return OK


func _adopt(peer: ENetPacketPeer, id: int) -> void:
	peer.set_meta("id", id)
	peer.set_timeout(32, 5000, 12000)
	_peers[id] = peer


func close(why := 0) -> void:
	## Raccroche proprement : les autres sont prévenus tout de suite.
	if _c == null:
		return
	for id in _peers:
		var p: ENetPacketPeer = _peers[id]
		if p.is_active():
			p.peer_disconnect_now(why)
	_c.flush()
	_c.destroy()
	_c = null
	_peers.clear()
	_rate.clear()
	hosting = false


func drop(id: int, why := 0) -> void:
	## Raccroche avec un seul téléphone, une fois ses derniers messages partis.
	if _peers.has(id):
		(_peers[id] as ENetPacketPeer).peer_disconnect_later(why)


func address_of(id: int) -> String:
	return (_peers[id] as ENetPacketPeer).get_remote_address() if _peers.has(id) and (_peers[id] as ENetPacketPeer).is_active() else ""


func delay_of(id: int) -> int:
	## Aller-retour, en millisecondes.
	return int((_peers[id] as ENetPacketPeer).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) if _peers.has(id) else 0


func send(id: int, kind: int, data: Variant, lane := Protocole.Voie.SURE) -> void:
	if _peers.has(id):
		_put(_peers[id], Protocole.pack(kind, data), lane)


func send_all(kind: int, data: Variant, ids: Array, lane := Protocole.Voie.SURE) -> void:
	if ids.is_empty() or _c == null:
		return
	var b := Protocole.pack(kind, data)
	for id: int in ids:
		if _peers.has(id):
			_put(_peers[id], b, lane)


func _put(p: ENetPacketPeer, b: PackedByteArray, lane: int) -> void:
	if p.is_active() and p.get_state() == ENetPacketPeer.STATE_CONNECTED:
		p.send(lane, b, ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT if lane == Protocole.Voie.VIVE else ENetPacketPeer.FLAG_RELIABLE)


func flush() -> void:
	if _c:
		_c.flush()


func poll() -> void:
	## À appeler à chaque image.
	for k in 400:
		if _c == null:
			return
		var ev := _c.service(0)
		match int(ev[0]):
			ENetConnection.EVENT_CONNECT:
				var p: ENetPacketPeer = ev[1]
				if hosting:
					_adopt(p, _next)
					_next += 1
				# ENet peut jeter des messages rapides de lui-même quand le délai s'allonge (Wi-Fi capricieux, téléphone
				# qui peine). Les nôtres sont petits, et chacun remplace le précédent : on les laisse tous partir.
				p.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)
				joined.emit(int(p.get_meta("id", 0)))
			ENetConnection.EVENT_DISCONNECT:
				var id := int((ev[1] as ENetPacketPeer).get_meta("id", 0))
				_peers.erase(id)
				_rate.erase(id)
				left.emit(id, int(ev[2]))
			ENetConnection.EVENT_RECEIVE:
				_receive(ev[1])
			ENetConnection.EVENT_ERROR:
				push_warning("Liaison : erreur du réseau")
				return
			_:
				return


func _receive(p: ENetPacketPeer) -> void:
	var id := int(p.get_meta("id", 0))
	while p.get_available_packet_count() > 0:
		var b := p.get_packet()
		if not _peers.has(id):
			return
		if hosting and _too_many(id):
			drop(id, Protocole.Raison.TROP)
			return
		var m := Protocole.unpack(b)
		if m.is_empty():
			continue
		message.emit(id, m[0], m[1])
		if _c == null:
			return


func _too_many(id: int) -> bool:
	var now := Time.get_ticks_msec()
	var r: Array = _rate.get_or_add(id, [now, 0])
	if now - int(r[0]) > 1000:
		r[0] = now
		r[1] = 0
	r[1] = int(r[1]) + 1
	return int(r[1]) > RATE_MAX
