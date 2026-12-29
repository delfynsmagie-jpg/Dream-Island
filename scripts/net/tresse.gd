class_name Tresse
extends Liaison
## Les deux fils à la fois, pour une partie privée : le Wi-Fi pour ceux de la maison, internet pour ceux qui sont loin. Celui qui
## anime l'île tient les deux bouts ; ses amis n'en tiennent qu'un. Vu d'ici, chacun a simplement son numéro.

signal opened(id: int, garde: Variant)      ## la porte du serveur s'ouvre : 1, c'est à nous d'animer ; « garde » : ce qu'il a en réserve
signal cut(code: int)                ## plus de fil avec le serveur (voir Relais)

var wifi := Liaison.new()
var web := Relais.new(true)

var _to := {}                        ## notre numéro -> [fil, le sien là-bas]
var _back := [{}, {}]                ## pour chaque fil : numéro là-bas -> notre numéro
var _mine := 2
var _early: Array = []               ## côté ami : ce que l'animateur a dit avant que l'on ait choisi son fil
var _by := 0                         ## côté ami : 1 par le Wi-Fi, 2 par internet, 0 aucun


func _init() -> void:
	for k in 2:
		var l: Liaison = [wifi, web][k]
		l.joined.connect(func(id: int) -> void: _on_joined(k, id))
		l.left.connect(func(id: int, why: int) -> void: _on_left(k, id, why))
		l.message.connect(func(id: int, kind: int, data: Variant) -> void: _on_message(k, id, kind, data))
	web.opened.connect(func(id: int) -> void: opened.emit(id, web.garde))
	web.cut.connect(_on_cut)


func active() -> bool:
	return wifi.active() or web.active()


func far(id: int) -> bool:
	return _by == 2 if not hosting else _to.has(id) and _to[id][0] == web


func host(from := Protocole.PORT, room := Protocole.JOUEURS + 3) -> Error:
	## On anime : la porte du Wi-Fi s'ouvre. Celle d'internet s'ouvre à part (knock), quand il y en a. Dans un navigateur, il n'y a
	## que celle d'internet : une page web n'a pas le droit de parler aux téléphones voisins.
	if not Navigateur.on() and wifi.host(from, room) != OK and not web.hosting:
		return ERR_CANT_CREATE
	port = wifi.port
	hosting = true
	_by = 0
	return OK


func knock(room: String, visitor := false) -> Error:
	return web.knock_at(room, visitor)


func follow_web() -> void:
	## Quelqu'un d'autre anime, au bout d'internet : ce fil-là devient le nôtre.
	wifi.close()
	hosting = false
	_by = 2
	var l := _early
	_early = []
	for m: Array in l:
		message.emit.call_deferred(m[0], m[1], m[2])


func join(address: String, p := Protocole.PORT) -> Error:
	close()
	_by = 1
	port = p
	return wifi.join(address, p)


func close(why := 0) -> void:
	wifi.close(why)
	web.close(why)
	_to.clear()
	_back = [{}, {}]
	hosting = false
	_by = 0
	_early.clear()


func close_web() -> void:
	## Seul le fil d'internet s'en va ; ceux du Wi-Fi restent.
	for id: int in _to.keys():
		if _to[id][0] == web:
			_forget(id)
			left.emit(id, Protocole.Raison.PERDUE)
	web.close()


func drop(id: int, why := 0) -> void:
	if _to.has(id):
		(_to[id][0] as Liaison).drop(_to[id][1], why)


func address_of(id: int) -> String:
	return (_to[id][0] as Liaison).address_of(_to[id][1]) if _to.has(id) else ""


func delay_of(id: int) -> int:
	if not hosting:
		return (web if _by == 2 else wifi).delay_of(1)
	return (_to[id][0] as Liaison).delay_of(_to[id][1]) if _to.has(id) else 0


func send(id: int, kind: int, data: Variant, lane := Protocole.Voie.SURE) -> void:
	send_all(kind, data, [id], lane)


func send_all(kind: int, data: Variant, ids: Array, lane := Protocole.Voie.SURE) -> void:
	if not hosting:
		if _by > 0 and 1 in ids:
			(web if _by == 2 else wifi).send(1, kind, data, lane)
		return
	var near := []
	var far_ := []
	for id: int in ids:
		if _to.has(id):
			(near if _to[id][0] == wifi else far_).append(_to[id][1])
	if not near.is_empty():
		wifi.send_all(kind, data, near, lane)
	if not far_.is_empty():
		web.send_all(kind, data, far_, lane)


func flush() -> void:
	wifi.flush()


func poll() -> void:
	wifi.poll()
	web.poll()


func _on_joined(k: int, id: int) -> void:
	if not hosting:
		joined.emit(id)                  # l'hôte a répondu
		return
	# un petit numéro libre : il voyage sur un seul octet, et ne revient pas à quelqu'un d'autre avant longtemps
	for n in 250:
		_mine = _mine + 1 if _mine < 250 else 2
		if not _to.has(_mine):
			break
	_to[_mine] = [[wifi, web][k], id]
	_back[k][id] = _mine
	joined.emit(_mine)


func _on_left(k: int, id: int, why: int) -> void:
	if not hosting:
		if _by == k + 1:
			left.emit(id, why)
		return
	if _back[k].has(id):
		var n: int = _back[k][id]
		_forget(n)
		left.emit(n, why)


func _forget(n: int) -> void:
	var x: Array = _to.get(n, [])
	if not x.is_empty():
		_back[0 if x[0] == wifi else 1].erase(x[1])
		_to.erase(n)


func _on_message(k: int, id: int, kind: int, data: Variant) -> void:
	if not hosting:
		if _by == k + 1:
			message.emit(id, kind, data)
		elif _by == 0 and k == 1 and _early.size() < 20:
			_early.append([id, kind, data])
	elif _back[k].has(id):
		message.emit(_back[k][id], kind, data)


func _on_cut(code: int) -> void:
	if hosting:
		for n: int in _to.keys():
			if _to[n][0] == web:
				_forget(n)
				left.emit(n, Protocole.Raison.PERDUE)
	cut.emit(code)
