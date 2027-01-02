class_name Recherche
extends RefCounted
## Trouve les îles ouvertes tout près, sans rien demander au joueur : même Wi-Fi ou partage de connexion.
## L'hôte s'annonce ; l'ami appelle. Certains téléphones ignorent les annonces à la ronde :
## l'ami frappe donc aussi à chaque adresse de son réseau, une par une.

signal changed

const APPEL := "ILE?"
const ICI := "ILE!"
const SILENCE := 6.0                 ## secondes sans nouvelles avant d'oublier une île
## Une adresse où personne n'habite garde notre petit mot trois secondes, et une prise n'en tient qu'environ 250 : au-delà, le moteur attend
## sans rien faire d'autre, et l'image se fige. Le porte à porte se partage donc entre plusieurs prises, loin de cette limite.
const PAR_PRISE := 90
const PRISES := 12
const LIBRE := 4000                  ## millisecondes après son dernier appel, une prise ne tient plus rien
## réseaux à laisser tranquilles : données mobiles, réseaux privés virtuels, faux réseaux du système
const AILLEURS := ["lo", "rmnet", "rev_rmnet", "ccmni", "ccemni", "pdp", "ppp", "wwan", "qmi", "seth", "vsim", "tun", "tap", "ipsec", "v4-", "clat", "dummy", "sit", "ip6", "nan", "aware"]

var found := {}                      ## adresse:porte -> {nom, hote, joueurs, version, adresse, port, vu, ville, signe}

var _s: PacketPeerUDP
var _doors: Array = []               ## les prises du porte à porte : [prise, ce qu'elle tient, son dernier appel]
var _sign := Callable()              ## côté hôte : ce que l'île annonce
var _t := 0.0
var _clock := 0.0
var _queue: PackedStringArray = []
var _round := 0
var _lock: Object
static var _fast: Object             ## Wi-Fi réveillé le temps d'une partie à plusieurs


static func addresses() -> PackedStringArray:
	## Adresses de ce téléphone sur les réseaux proches (IPv4 privées), Wi-Fi ou partage de connexion.
	var out := PackedStringArray()
	for i: Dictionary in IP.get_local_interfaces():
		if not is_far(String(i.get("name", "")).to_lower()):
			for a: String in i.get("addresses", []):
				if is_near(a) and not out.has(a):
					out.append(a)
	return out


static func is_far(card: String) -> bool:
	## Ce réseau sort de la pièce (données mobiles…) : on n'y cherche personne.
	return AILLEURS.any(func(p: String) -> bool: return card.begins_with(p))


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
	_round = 0
	return true


func stop() -> void:
	if _s:
		_s.close()
		_s = null
	for d: Array in _doors:
		d[0].close()
	_doors.clear()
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
		_t = 2.0
		_round += 1
		# porte à porte aux tours 1, 2, 4, 8… puis tous les huit tours : de moins en moins souvent, pour la batterie
		var door := _queue.is_empty() and (_round & (_round - 1) == 0 or _round % 8 == 0)
		_call("255.255.255.255")
		for a in addresses():
			_call(_around(a))
			if door:
				var stem := a.left(a.rfind(".") + 1)
				for k in range(1, 255):
					if stem + str(k) != a:
						_queue.append(stem + str(k))
		for k in found:
			_call(found[k].adresse)          # celles que l'on connaît déjà : sont-elles toujours ouvertes ?
		_call("127.0.0.1")
	# 24 adresses par image : tout le voisinage en moins d'une seconde, sans engorger le Wi-Fi
	for k in mini(24, _queue.size()):
		var by := _door()
		if by == null:
			break                        # toutes les prises sont pleines : on reprendra dans un instant
		_call(_queue[_queue.size() - 1], by)
		_queue.remove_at(_queue.size() - 1)
	_ears(_s)
	for d: Array in _doors:
		_ears(d[0])
	for k in found.keys():
		if _clock - float(found[k].vu) > SILENCE:
			found.erase(k)
			changed.emit()


func _ears(s: PacketPeerUDP) -> void:
	while s.get_available_packet_count() > 0:
		var b := s.get_packet()
		_hear(b, s.get_packet_ip())


func _door() -> PacketPeerUDP:
	## Une prise qui a encore de la place ; rien si toutes sont pleines.
	var now := Time.get_ticks_msec()
	for d: Array in _doors:
		if now - int(d[2]) > LIBRE:
			d[1] = 0
		if int(d[1]) < PAR_PRISE:
			d[1] = int(d[1]) + 1
			d[2] = now
			return d[0]
	var s := PacketPeerUDP.new()
	if _doors.size() >= PRISES or s.bind(0, "0.0.0.0") != OK:
		return null
	_doors.append([s, 1, now])
	return s


func _call(ip: String, by := _s) -> void:
	if by.set_dest_address(ip, Protocole.PORT_RECHERCHE) == OK:
		by.put_packet(APPEL.to_utf8_buffer())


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
		"nom": Protocole.text(d.get("nom"), 24), "hote": Protocole.text(d.get("hote"), Protocole.NOM_MAX), "joueurs": Protocole.num(d.get("joueurs"), 1, Protocole.EN_VILLE, 1), "ville": Protocole.num(d.get("ville"), 0, 1), "signe": Protocole.text(d.get("m"), 16),
		"version": Protocole.text(d.get("version"), 16), "cle": Protocole.text(d.get("cle"), 24), "sig": Protocole.num(d.get("sig"), 0, 99999), "salon": Protocole.text(d.get("s"), 16), "tour": Protocole.num(d.get("tour"), 0, 1 << 30), "adresse": ip, "port": Protocole.num(d.get("port"), 1024, 65535, Protocole.PORT), "vu": _clock,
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
	if _lock:
		return
	var wifi := _wifi()
	if wifi == null:
		return
	_lock = wifi.createMulticastLock("ile")
	if _lock:
		_lock.setReferenceCounted(false)
		_lock.acquire()
	if JavaClassWrapper.get_exception() != null:
		_lock = null


static func _wifi() -> Object:
	if not OS.has_feature("android") or not Engine.has_singleton("AndroidRuntime"):
		return null
	var w: Object = Engine.get_singleton("AndroidRuntime").getApplicationContext().getSystemService("wifi")
	return w if JavaClassWrapper.get_exception() == null else null


static func keep_awake(on: bool) -> void:
	## Entre deux messages, le Wi-Fi d'Android s'assoupit et les amis avancent par à-coups.
	## On lui demande de rester réactif, seulement pendant une partie à plusieurs.
	if not on:
		if _fast:
			_fast.release()
			_fast = null
		return
	if _fast:
		return
	var wifi := _wifi()
	if wifi == null:
		return
	# WIFI_MODE_FULL_LOW_LATENCY à partir d'Android 10, WIFI_MODE_FULL_HIGH_PERF avant
	_fast = wifi.createWifiLock(4 if int(OS.get_version()) >= 10 else 3, "ile")
	if JavaClassWrapper.get_exception() != null:
		_fast = null
	if _fast:
		_fast.setReferenceCounted(false)
		_fast.acquire()
		if JavaClassWrapper.get_exception() != null:
			_fast = null
