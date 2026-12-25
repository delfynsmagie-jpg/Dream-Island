class_name Trocs
extends RefCounted
## Cadeaux et échanges entre amis. Les objets offerts sont mis de côté avant de voyager : ils arrivent chez l'un ou
## reviennent chez l'autre, jamais les deux. L'hôte fait l'arbitre, même quand il est l'un des deux joueurs.

signal moved                         ## l'échange en cours a changé

const SLOTS := 6
const NO := ["outil", "amelioration"]                   ## ce qui ne se donne pas
const PATIENCE := 8.0

var share: Partage
var with := 0                        ## partenaire de l'échange en cours, 0 si aucun
var mine: Array = []                 ## [[objet, nombre], …]
var theirs: Array = []
var ready_me := false
var ready_them := false
var asked := 0                       ## on attend la réponse de cet ami

var _deals := {}                     ## côté hôte : numéro de joueur -> {a, b, la, lb, ra, rb, etape, oka, okb}
var _n := 0


func setup(s: Partage) -> void:
	share = s


static func can_give(id: String) -> bool:
	return Db.items.has(id) and Db.items[id].type not in NO


static func clean(v: Variant) -> Array:
	## Liste d'objets reçue d'un autre téléphone : objets connus, quantités raisonnables, six lignes au plus.
	var out := []
	for x in Protocole.list(v, SLOTS):
		if x is Array and x.size() == 2 and x[0] is String and can_give(x[0]):
			var n := Protocole.num(x[1], 0, 99)
			if n > 0:
				out.append([String(x[0]), n])
	return out


# --- mise de côté -------------------------------------------------------------------------------------------------------

func _aside(list: Array) -> String:
	## Sort les objets du sac et les garde à part. « » s'il en manque un.
	for x: Array in list:
		if Jeu.total(x[0]) < int(x[1]):
			return ""
	for x: Array in list:
		Jeu.use(x[0], int(x[1]))
	_n += 1
	var u := "t%d_%d" % [_n, Time.get_ticks_msec()]
	Jeu.state.get_or_add("en_route", {})[u] = list.duplicate(true)
	share.main.save()
	return u


func _done(u: String) -> void:
	## Bien arrivés : on les oublie.
	Jeu.state.get_or_add("en_route", {}).erase(u)
	share.main.save()


func _back(u: String) -> void:
	## Pas arrivés : ils reviennent dans le sac.
	var l: Array = Jeu.state.get_or_add("en_route", {}).get(u, [])
	Jeu.state.en_route.erase(u)
	for x: Array in l:
		Jeu.add_item(x[0], int(x[1]), true)
	share.main.save()


func all_back() -> void:
	## Au démarrage : le jeu s'est peut-être fermé au milieu d'un envoi.
	for u: String in Jeu.state.get_or_add("en_route", {}).keys():
		_back(u)


func _receive(l: Array) -> void:
	for x: Array in l:
		Jeu.add_item(x[0], int(x[1]))
	share.main.save()


# --- acheminement ---------------------------------------------------------------------------------------------------------

func _to_host(d: Dictionary) -> void:
	if share.hosting():
		host_hears(1, d)
	else:
		share.link.send(1, Protocole.M.TROC, d)


func _to(id: int, d: Dictionary) -> void:
	if id == 1:
		guest_hears(d)
	else:
		share.link.send(id, Protocole.M.TROC, d)


func _name(id: int) -> String:
	return share.friends.get(id, {}).get("nom", "Ton ami")


# --- cadeaux ------------------------------------------------------------------------------------------------------------------

func gift(to: int, item: String, n: int) -> void:
	var u := _aside([[item, n]])
	if u == "":
		return
	_to_host({"g": "don", "a": to, "l": [[item, n]], "u": u})
	share.main.player.avatar.play_action("give")
	Son.play("cadeau", -4.0)
	share.main.hud.toast("%s pour %s" % [Db.item_name(item) + (" ×%d" % n if n > 1 else ""), _name(to)], Db.icon(item))
	# sans nouvelles, le cadeau revient
	share.get_tree().create_timer(PATIENCE).timeout.connect(func() -> void:
		if Jeu.state.get("en_route", {}).has(u):
			_back(u)
			share.main.hud.toast("Ton cadeau est revenu dans ton sac", Style.icon("cadeau")))


# --- échanges : ce que voit chaque joueur ---------------------------------------------------------------------------------------

func invite(to: int) -> void:
	asked = to
	_to_host({"g": "invite", "a": to})
	share.main.hud.toast("Invitation envoyée à %s" % _name(to), Style.icon("echange"))


func answer(yes: bool) -> void:
	_said_yes = yes
	_to_host({"g": "oui" if yes else "non"})


func offer(list: Array) -> void:
	mine = clean(list)
	ready_me = false
	ready_them = false
	_to_host({"g": "offre", "l": mine})
	moved.emit()


func set_ready(on: bool) -> void:
	ready_me = on
	_to_host({"g": "pret", "on": on})
	moved.emit()


func leave() -> void:
	if with != 0:
		_to_host({"g": "quitte"})
	_reset()


func _reset() -> void:
	with = 0
	mine = []
	theirs = []
	ready_me = false
	ready_them = false
	_lot = ""
	_agreed = []
	_said_yes = false
	moved.emit()


var _lot := ""                       ## objets de l'échange, mis de côté le temps de la confirmation
var _agreed: Array = []              ## ce qu'il y avait en face au moment où l'on a validé : on ne reçoit rien d'autre
var _from := 0                       ## le dernier à nous avoir invité
var _said_yes := false               ## et l'on vient d'accepter
var _gift_at := -9999                ## dernier cadeau reçu en ville (ms)


func guest_hears(d: Dictionary) -> void:
	match d.get("g"):
		"don":
			var l := clean(d.get("l"))
			var from := Protocole.num(d.get("de"), 0, 1 << 30)
			if l.is_empty() or share.town.on and (not share.friends.has(from) or Time.get_ticks_msec() - _gift_at < 1000):
				return                       # sans réponse, il revient à celui qui l'offrait
			_gift_at = Time.get_ticks_msec()
			_receive(l)
			_to_host({"g": "recu", "a": from, "u": Protocole.text(d.get("u"), 40)})
			Son.play("cadeau", -3.0)
			share.main.fx.burst("coeur", share.main.player.global_position + Vector3(0, 1.3, 0), 6)
			share.main.news.push("Un cadeau %s !" % Style.de(_name(from)), Db.icon(l[0][0]), [[null, "%s, tout droit dans ton sac." % (Db.item_name(l[0][0]) + (" ×%d" % l[0][1] if l[0][1] > 1 else ""))]], Style.CORAIL, 4.0)
			Jeu.stat("cadeaux_recus")
		"recu":
			_done(Protocole.text(d.get("u"), 40))
			Jeu.stat("cadeaux_amis")
		"rate":
			var u := Protocole.text(d.get("u"), 40)
			if Jeu.state.get("en_route", {}).has(u):
				_back(u)
		"invite":
			var from := Protocole.num(d.get("de"), 0, 1 << 30)
			if with != 0 or not share.friends.has(from):
				answer(false)
				return
			_from = from
			Son.play("message", -4.0)
			share.main.invited(from)
		"ouvre":
			var who := Protocole.num(d.get("avec"), 1, 1 << 30)
			if who != asked and not (_said_yes and who == _from):
				_to_host({"g": "quitte"})    # on n'a rien demandé, ni rien accepté
				return
			_reset()
			asked = 0
			with = who
			share.main.open_trade()
		"non":
			if asked != 0:
				share.main.hud.toast("%s n'est pas disponible pour l'instant" % _name(asked), Style.icon("echange"))
			asked = 0
		"offre":
			theirs = clean(d.get("l"))
			ready_me = false
			ready_them = false
			moved.emit()
		"pret":
			ready_them = Protocole.yes(d.get("on"))
			moved.emit()
		"bloque":
			if with == 0 or not ready_me:
				_to_host({"g": "pris", "ok": false})      # on n'a pas (ou plus) validé : rien ne sort du sac
				return
			_agreed = theirs.duplicate(true)
			_lot = _aside(mine) if not mine.is_empty() else "vide"
			_to_host({"g": "pris", "ok": _lot != ""})
		"conclu":
			if _lot == "" or clean(d.get("l")) != _agreed:
				guest_hears({"g": "annule"})      # ce n'est pas ce qui était sur la table
				return
			if _lot != "vide":
				_done(_lot)
			_lot = ""
			_receive(_agreed)
			Jeu.stat("echanges")
			Son.play("echange", -2.0)
			share.main.news.push("Échange conclu", Style.icon("echange"), [[null, "Tout est dans ton sac."]], Style.MENTHE, 3.0)
			_reset()
		"annule":
			if _lot != "vide" and _lot != "":
				_back(_lot)
			_lot = ""
			if with != 0:
				share.main.hud.toast("Échange annulé", Style.icon("echange"))
			_reset()


# --- l'hôte, arbitre ----------------------------------------------------------------------------------------------------------------

func _present(id: int) -> bool:
	return id == 1 or share.friends.has(id) and share.friends[id].etat == "joue"


func _deal_of(id: int) -> Dictionary:
	return _deals.get(id, {})


func host_hears(from: int, d: Dictionary) -> void:
	var to := Protocole.num(d.get("a"), 0, 1 << 30)
	match d.get("g"):
		"don":
			var l := clean(d.get("l"))
			var u := Protocole.text(d.get("u"), 40)
			if to == from or not _present(to) or l.is_empty():
				_to(from, {"g": "rate", "u": u})
			else:
				_to(to, {"g": "don", "de": from, "l": l, "u": u})
		"recu":
			if _present(to):
				_to(to, {"g": "recu", "u": Protocole.text(d.get("u"), 40)})
		"invite":
			if to == from or not _present(to) or _deals.has(to) or _deals.has(from):
				_to(from, {"g": "non"})
				return
			var deal := {"a": from, "b": to, "la": [], "lb": [], "ra": false, "rb": false, "etape": "invite", "oka": false, "okb": false}
			_deals[from] = deal
			_deals[to] = deal
			_to(to, {"g": "invite", "de": from})
		"oui", "non":
			var deal := _deal_of(from)
			if deal.is_empty() or deal.etape != "invite" or deal.b != from:
				return
			if d.g == "oui":
				deal.etape = "table"
				_to(deal.a, {"g": "ouvre", "avec": deal.b})
				_to(deal.b, {"g": "ouvre", "avec": deal.a})
			else:
				_to(deal.a, {"g": "non"})
				_end(deal)
		"offre":
			var deal := _deal_of(from)
			if deal.is_empty() or deal.etape != "table":
				return
			deal["la" if deal.a == from else "lb"] = clean(d.get("l"))
			deal.ra = false
			deal.rb = false
			_to(_other(deal, from), {"g": "offre", "l": deal["la" if deal.a == from else "lb"]})
		"pret":
			var deal := _deal_of(from)
			if deal.is_empty() or deal.etape != "table":
				return
			deal["ra" if deal.a == from else "rb"] = Protocole.yes(d.get("on"))
			_to(_other(deal, from), {"g": "pret", "on": Protocole.yes(d.get("on"))})
			if deal.ra and deal.rb:
				# premier temps : chacun met ses objets de côté
				deal.etape = "bloque"
				_to(deal.a, {"g": "bloque"})
				_to(deal.b, {"g": "bloque"})
		"pris":
			var deal := _deal_of(from)
			if deal.is_empty() or deal.etape != "bloque":
				return
			if not Protocole.yes(d.get("ok")):
				_cancel(deal)
				return
			deal["oka" if deal.a == from else "okb"] = true
			if deal.oka and deal.okb:
				# deuxième temps : tout le monde est prêt, les objets changent de main
				_end(deal)
				_to(deal.a, {"g": "conclu", "l": deal.lb})
				_to(deal.b, {"g": "conclu", "l": deal.la})
		"quitte":
			var deal := _deal_of(from)
			if not deal.is_empty():
				_cancel(deal)


static func _other(deal: Dictionary, id: int) -> int:
	return deal.b if deal.a == id else deal.a


func _end(deal: Dictionary) -> void:
	_deals.erase(deal.a)
	_deals.erase(deal.b)


func _cancel(deal: Dictionary) -> void:
	_end(deal)
	for id: int in [deal.a, deal.b]:
		if _present(id):
			_to(id, {"g": "annule"})


func drop(id: int) -> void:
	## Un joueur s'en va : ses échanges s'arrêtent, les objets rentrent chez eux.
	if share.hosting():
		var deal := _deal_of(id)
		if not deal.is_empty():
			_end(deal)
			if _present(_other(deal, id)):
				_to(_other(deal, id), {"g": "annule"})
	elif with == id:
		guest_hears({"g": "annule"})


func cancel_all() -> void:
	_deals.clear()
	if with != 0:
		guest_hears({"g": "annule"})
	asked = 0
	if Jeu.state.get("en_route", {}).size() > 0:
		all_back()
