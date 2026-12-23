class_name Recherche
extends RefCounted
## Trouve les îles ouvertes tout près, sans rien demander au joueur : même Wi-Fi ou partage de connexion.
## L'hôte s'annonce ; l'ami appelle. Certains téléphones ignorent les annonces à la ronde :
## l'ami frappe donc aussi à chaque adresse de son réseau, une par une.

signal changed

const APPEL := "ILE?"
const ICI := "ILE!"
const SILENCE := 6.0                 ## secondes sans nouvelles avant d'oublier une île

var found := {}                      ## adresse:porte -> {nom, hote, joueurs, version, adresse, port, vu}

var _s: PacketPeerUDP
var _sign := Callable()              ## côté hôte : ce que l'île annonce
var _t := 0.0
var _clock := 0.0
var _queue: PackedStringArray = []
var _lock: Object


static func addresses() -> PackedStringArray:
	## Adresses de ce téléphone sur les réseaux proches (IPv4 privées).
	var out := PackedStringArray()
	for a in IP.get_local_addresses():
		if is_near(a) and not out.has(a):
			out.append(a)
	return out


static func is_near(a: String) -> bool:
	var p := a.split(".")
	if p.size() != 4:
		return false
	var x := int(p[0])
	var y := int(p[1])
	return x == 10 or x == 192 and y == 168 or x == 172 and y >= 16 and y < 32 or x == 169 and y == 254


func announce(what: Callable) -> bool:
	## Côté hôte : répond aux appels et se signale de temps en temps.
	stop()
	_sign = what
	_s = PacketPeerUDP.new()
	_s.set_broadcast_enabled(true)
	if _s.bind(Protocole.PORT_RECHERCHE, "0.0.0.0") != OK and _s.bind(0, "0.0.0.0") != OK:
		_s = null
		return false
	_multicast(true)
	return true


func listen() -> bool:
	## Côté ami : appelle à la ronde et écoute les réponses.
	stop()
	_sign = Callable()
	found.clear()
	_s = PacketPeerUDP.new()
	_s.set_broadcast_enabled(true)
	if _s.bind(Protocole.PORT_ECOUTE, "0.0.0.0") != OK and _s.bind(0, "0.0.0.0") != OK:
		_s = null
		return false
	_multicast(true)
	_t = 0.0
	return true


func stop() -> void:
	if _s:
		_s.close()
		_s = null
	_queue.clear()
	_multicast(false)


func active() -> bool:
	return _s != null


func poll(delta: float) -> void:
	if _s == null:
		return
	_clock += delta
	_t -= delta
	if _sign.is_valid():
		_host_side()
	else:
		_friend_side()


func _host_side() -> void:
	while _s.get_available_packet_count() > 0:
		var b := _s.get_packet()
		var ip := _s.get_packet_ip()
		var p := _s.get_packet_port()
		if b.get_string_from_utf8() == APPEL:
			_say(ip, p)
	if _t <= 0.0:
		_t = 1.6
		_say("255.255.255.255", Protocole.PORT_ECOUTE)
		for a in addresses():
			_say(_around(a), Protocole.PORT_ECOUTE)


static func _around(a: String) -> String:
	## Adresse « tout le monde » du réseau : 192.168.1.23 donne 192.168.1.255.
	return a.left(a.rfind(".")) + ".255"


func _say(ip: String, p: int) -> void:
	if _s.set_dest_address(ip, p) == OK:
		_s.put_packet((ICI + JSON.stringify(_sign.call())).to_utf8_buffer())


func _friend_side() -> void:
	if _t <= 0.0:
		_t = 2.5
		_call("255.255.255.255")
		for a in addresses():
			_call(_around(a))
			var stem := a.left(a.rfind(".") + 1)
			for k in range(1, 255):
				if stem + str(k) != a:
					_queue.append(stem + str(k))
		_call("127.0.0.1")
	# 24 adresses par image : tout le voisinage en moins d'une seconde, sans engorger le Wi-Fi
	for k in mini(24, _queue.size()):
		_call(_queue[_queue.size() - 1])
		_queue.remove_at(_queue.size() - 1)
	while _s.get_available_packet_count() > 0:
		var b := _s.get_packet()
		_hear(b, _s.get_packet_ip())
	for k in found.keys():
		if _clock - float(found[k].vu) > SILENCE:
			found.erase(k)
			changed.emit()


func _call(ip: String) -> void:
	if _s.set_dest_address(ip, Protocole.PORT_RECHERCHE) == OK:
		_s.put_packet(APPEL.to_utf8_buffer())


func _hear(b: PackedByteArray, ip: String) -> void:
	if b.size() > 600:
		return
	var t := b.get_string_from_utf8()
	if not t.begins_with(ICI):
		return
	var j := JSON.new()
	if j.parse(t.trim_prefix(ICI)) != OK or not j.data is Dictionary:
		return
	var d: Dictionary = j.data
	var one := {
		"nom": Protocole.text(d.get("nom"), 24), "hote": Protocole.text(d.get("hote"), Protocole.NOM_MAX), "joueurs": Protocole.num(d.get("joueurs"), 1, Protocole.JOUEURS, 1),
		"version": Protocole.text(d.get("version"), 16), "cle": Protocole.text(d.get("cle"), 24), "adresse": ip, "port": Protocole.num(d.get("port"), 1024, 65535, Protocole.PORT), "vu": _clock,
	}
	if one.hote == "" or Filtre.refuse(one.hote) != "" or Filtre.refuse(one.nom) != "":
		return
	# un hôte peut répondre par deux chemins (sa propre adresse et celle du réseau) : une seule ligne par île
	for k in found.keys():
		if found[k].cle == one.cle and k != "%s:%d" % [ip, one.port]:
			if ip == "127.0.0.1" or not is_near(ip):
				found[k].vu = _clock
				return
			found.erase(k)
	var key := "%s:%d" % [ip, one.port]
	var fresh: bool = not found.has(key) or found[key].joueurs != one.joueurs or found[key].nom != one.nom
	found[key] = one
	if fresh:
		changed.emit()


func _multicast(on: bool) -> void:
	## Android coupe les annonces à la ronde pour économiser la batterie : on demande à les garder, le temps de se trouver.
	if not on:
		if _lock:
			_lock.release()
			_lock = null
		return
	if _lock or not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return
	var wifi: Object = Engine.get_singleton("AndroidRuntime").getApplicationContext().getSystemService("wifi")
	if wifi == null or JavaClassWrapper.get_exception() != null:
		return
	_lock = wifi.createMulticastLock("ile")
	if _lock:
		_lock.setReferenceCounted(false)
		_lock.acquire()
	if JavaClassWrapper.get_exception() != null:
		_lock = null
