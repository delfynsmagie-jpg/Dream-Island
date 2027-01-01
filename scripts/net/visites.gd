class_name Visites
extends RefCounted
## Rejoindre l'île d'un ami depuis la liste d'amis, sans lui demander de code.
##
## Chacun a une porte à lui : dix signes tirés au hasard, que seuls ses amis connaissent. Tant qu'il joue, son téléphone écoute derrière.
## On y frappe pour demander à devenir son ami, ou à venir. Rien ne s'ouvre sans son accord : une carte s'affiche, il touche « D'accord »
## ou « Plus tard ». S'il est d'accord, son île s'ouvre derrière une autre porte, neuve à chaque fois, et l'ami y entre en visite : il se
## promène, sans rien prendre ni déplacer, sauf si on l'y autorise.
##
## Les amis d'une partie privée se retrouvent dans la liste tout seuls (voir Appels). Les autres s'ajoutent avec leur code d'ami, ou en
## ville, quand les deux sont d'accord.

signal told(what: String, d: Dictionary)      ## où en est notre demande (voir DIT)
signal changed                       ## la liste d'amis a bougé

const LONG := 10                     ## signes d'un code d'ami
const MOST := 40                     ## amis au plus, sur ce téléphone
const SOURD := 60.0
const AGAIN := [2.0, 6.0, 20.0, 60.0, 180.0]
const POLI := 6.0                    ## quelqu'un qui ne dit pas ce qu'il veut n'attend pas derrière la porte
const REPONSE := 40.0                ## secondes laissées pour répondre
const PAUSE := 60000                 ## après un « plus tard », le même ami attend une minute avant de redemander
static var seul := 45.0               ## l'île ouverte pour un ami se referme un moment après le départ du dernier
const M := Protocole.M
const OU := {"ville": "est à Belle-Étoile, la grande ville", "nuages": "est dans les nuages", "voyage": "est en voyage", "visite": "est en visite chez un ami"}
const DIT := {
	"internet": "Internet ne répond pas. Réessaie dans un instant.",
	"absent": "%s ne joue pas en ce moment.",
	"silence": "%s n'a pas répondu. Il faut parfois attendre un peu.",
	"tard": "%s préfère plus tard.",
	"occupe": "%s ne peut pas répondre en ce moment. Réessaie dans un instant.",
	"inconnu": "Tu n'es pas encore dans la liste d'amis de %s.",
	"version": "%s n'a pas la même version du jeu. Mettez-le à jour tous les deux.",
	"complet": "Il y a déjà cinq joueurs sur l'île de %s.",
	"wifi": "%s joue en ville, mais pas par internet. On ne peut pas le rejoindre d'ici.",
	"reste": "%s préfère rester dans sa ville. On te prévient dès qu'une place se libère."}

var share: Partage
var door := Relais.new(true)         ## notre porte : on l'anime, les autres y frappent
var knock := Relais.new(true)        ## la porte d'un ami, où l'on frappe
var on := false
var asking := {}                     ## notre demande : {cle, nom, veut, t}
var _me := 0
var _wait := 0.0
var _tries := 0
var _look := 0.0
var _guests := {}                    ## ceux qui sont derrière notre porte : numéro -> {t, nom, cle, moi, veut}
var _queue: Array = []               ## demandes à montrer : [numéro…]
var _later := {}                     ## clé -> instant avant lequel on ne redemande pas
var _card: CarteDemande
var _alone := 0.0
var _town := {}                      ## demandes d'amitié en ville : [numéro, jusqu'à quand]


func setup(s: Partage) -> void:
	share = s
	door.mute = SOURD
	door.calm = true
	knock.mute = SOURD
	door.opened.connect(_opened)
	door.cut.connect(_cut)
	door.joined.connect(func(id: int) -> void: _guests[id] = {"t": 0.0})
	door.left.connect(_gone)
	door.message.connect(_hears)
	knock.opened.connect(_at_their_door)
	knock.cut.connect(func(_code: int) -> void: _end("absent"))
	knock.message.connect(_reply_from)


# --- la porte de chacun ---------------------------------------------------------------------------------------------------------

static func key() -> String:
	## Notre code d'ami. Il ne sert qu'à frapper chez nous : on peut en changer quand on veut.
	if clean(Settings.get_v("porte")) == "":
		fresh_key()
	return Settings.get_v("porte")


static func fresh_key() -> void:
	var t := ""
	for b in Crypto.new().generate_random_bytes(LONG * 2):
		if t.length() < LONG and b < 256 - 256 % Salon.LETTRES.length():
			t += Salon.LETTRES[b % Salon.LETTRES.length()]
	while t.length() < LONG:
		t += Salon.LETTRES[randi() % Salon.LETTRES.length()]
	Settings.set_v("porte", t)


static func clean(v: Variant) -> String:
	## Un code d'ami tapé ou reçu, remis au propre ; vide s'il ne va pas.
	var t := Protocole.text(v, 24).to_upper().replace("-", "").replace(" ", "")
	if t.length() != LONG:
		return ""
	for c in t:
		if not c in Salon.LETTRES:
			return ""
	return t


static func show(k: String) -> String:
	return k.left(LONG / 2) + "-" + k.substr(LONG / 2)


static func room(k: String) -> String:
	return ("porte|" + k).sha1_text()


static func allowed() -> bool:
	## Ouvert par les parents (Réglages, Famille), et internet permis pour jouer entre amis.
	return Settings.get_v("multi") and Settings.get_v("ile_amis") and Settings.get_v("salon_internet") and Relais.url() != "" and not Porte.web_off


# --- la liste d'amis ------------------------------------------------------------------------------------------------------------

static func friends() -> Dictionary:
	return Settings.get_v("contacts")


static func list() -> Array:
	## Les clés des amis, du plus récemment vu au plus ancien ; ceux que l'on a bloqués à la fin.
	var all := friends()
	var ids := all.keys()
	ids.sort_custom(func(a: String, b: String) -> bool:
		var x: Dictionary = all[a]
		var y: Dictionary = all[b]
		return not x.get("bloque", false) if x.get("bloque", false) != y.get("bloque", false) else int(x.vu) > int(y.vu))
	return ids


static func known(k: String) -> bool:
	return friends().has(k) and not friends()[k].get("bloque", false)


static func blocked(k: String) -> bool:
	return friends().get(k, {}).get("bloque", false)


func learn(k: String, nom: String, moi := "", by_hand := false) -> void:
	## Un ami de plus, ou des nouvelles de lui. « by_hand » : on vient de le choisir ; sinon, quelqu'un que l'on a retiré ne revient pas.
	if clean(k) == "" or k == key() or nom == "" or Filtre.refuse(nom) != "":
		return
	var all: Dictionary = friends().duplicate(true)
	var out: Array = Settings.get_v("retires").duplicate()
	if k in out and not by_hand:
		return
	out.erase(k)
	var before := key_of(moi)
	if before != "" and before != k and all.has(before):
		all[k] = all[before]             # il a changé de code : c'est toujours lui
		all.erase(before)
	var c: Dictionary = all.get(k, {"droit": 1, "bloque": false})
	var was := c.duplicate()
	if before != "" and before != k:
		was.erase("nom")                 # à retenir, même si rien d'autre n'a bougé
	c["nom"] = nom
	if moi != "":
		c["moi"] = moi
	c["vu"] = int(Time.get_unix_time_from_system())
	all[k] = c
	while all.size() > MOST:
		var old: String = all.keys()[0]
		for q: String in all:
			if int(all[q].vu) < int(all[old].vu) and not all[q].get("bloque", false):
				old = q
		all.erase(old)
	if was.get("nom", "") != nom or was.get("moi", "") != c.get("moi", "") or absi(int(was.get("vu", 0)) - int(c.vu)) > 60:
		Settings.set_v("contacts", all)
		Settings.set_v("retires", out)
		changed.emit()


func forget(k: String) -> void:
	var all: Dictionary = friends().duplicate(true)
	all.erase(k)
	Settings.set_v("contacts", all)
	Settings.set_v("retires", (Settings.get_v("retires") + [k]).slice(-60))
	changed.emit()


func set_blocked(k: String, yes: bool) -> void:
	var all: Dictionary = friends().duplicate(true)
	if all.has(k):
		all[k]["bloque"] = yes
		Settings.set_v("contacts", all)
		changed.emit()


func set_right(k: String, level: int) -> void:
	## Ce que cet ami peut faire quand il vient : se promener (1), ramasser (2), construire (3).
	var all: Dictionary = friends().duplicate(true)
	if all.has(k):
		all[k]["droit"] = clampi(level, 1, 3)
		Settings.set_v("contacts", all)
		changed.emit()


static func key_of(moi: String) -> String:
	for k: String in friends():
		if moi != "" and friends()[k].get("moi", "") == moi:
			return k
	return ""


static func right_of(moi: String) -> int:
	return clampi(int(friends().get(key_of(moi), {}).get("droit", 1)), 1, 3)


# --- écouter derrière sa porte --------------------------------------------------------------------------------------------------

static func where() -> String:
	if Jeu.in_town():
		return "ville"
	if Nuages.here():
		return "nuages"
	if Jeu.guest():
		return "visite" if not Jeu.partner() else "partie"
	if Jeu.dream():
		return "voyage"
	return "partie" if Jeu.multi() else "ile"


func wanted() -> bool:
	return allowed() and Jeu.state.get("started", false) and share.main.mode != Main.Mode.TITRE and not Vitrine.here() and (not friends().is_empty() or Settings.get_v("porte_vue"))


func sleep() -> void:
	## Le jeu passe derrière : plus personne n'écoute à la porte, on le dit au serveur.
	leave()
	_look = 1.0


func frame(delta: float) -> void:
	door.sweep()
	knock.sweep()
	_look -= delta
	if _look <= 0.0:
		_look = 1.0
		var want := wanted()
		if want and not on:
			on = true
			_tries = 0
			_wait = 0.6
		elif not want and on:
			leave()
	_ask_frame(delta)
	_close_if_empty(delta)
	if not on:
		return
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0 and door.knock_at(room(key())) != OK:
			_try_later()
		return
	door.poll()
	if _me != 1:
		return
	for id: int in _guests.keys():
		if not _guests[id].has("veut"):
			_guests[id].t = float(_guests[id].t) + delta
			if _guests[id].t > POLI:
				door.drop(id, Protocole.Raison.PERDUE)
				_guests.erase(id)
	_show_next(delta)


func leave() -> void:
	on = false
	_wait = 0.0
	_me = 0
	_guests.clear()
	_queue.clear()
	_drop_card()
	door.close()


func renew() -> void:
	## Un code d'ami tout neuf : l'ancien ne mène plus nulle part. Nos amis, eux, le reçoivent la prochaine fois que l'on joue ensemble.
	fresh_key()
	leave()
	changed.emit()


func _try_later() -> void:
	_wait = AGAIN[mini(_tries, AGAIN.size() - 1)] * randf_range(0.85, 1.25)
	_tries += 1


func _opened(id: int) -> void:
	_me = id
	_guests.clear()
	_queue.clear()
	if id == 1:
		_tries = 0
	else:
		# un ancien fil de ce téléphone finit de se refermer : on revient dans un instant prendre sa place
		door.close()
		_me = 0
		_try_later()


func _cut(_code: int) -> void:
	_me = 0
	_guests.clear()
	_queue.clear()
	_drop_card()
	if on:
		_try_later()


func _gone(id: int, _why: int) -> void:
	_guests.erase(id)
	if _queue.has(id):
		if _queue[0] == id:
			_drop_card()
		_queue.erase(id)


static func read(d: Dictionary) -> Dictionary:
	## Qui frappe, et ce qu'il veut ; vide si l'on n'en veut pas.
	var nom := Protocole.text(d.get("nom"), Protocole.NOM_MAX)
	var k := clean(d.get("cle"))
	var veut := Protocole.text(d.get("veut"), 8)
	if nom == "" or Filtre.refuse(nom) != "" or k == "" or not veut in ["ami", "venir", "ville", "plein"]:
		return {}
	return {"nom": nom, "cle": k, "moi": Protocole.text(d.get("moi"), 40), "v": Protocole.text(d.get("v"), 16), "veut": veut}


func _hears(from: int, kind: int, data: Variant) -> void:
	if kind != M.BONJOUR or not _guests.has(from) or _guests[from].has("veut"):
		return
	var c := read(Protocole.dict(data))
	if c.is_empty() or c.cle == key() or blocked(c.cle) or c.moi in Settings.get_v("bloques"):
		_no(from, "tard")                # on ne dit pas à quelqu'un qu'il est bloqué
		return
	_guests[from].merge(c, true)
	if Time.get_ticks_msec() < int(_later.get(c.cle, 0)):
		_no(from, "tard")
		return
	if c.veut == "ami":
		if known(c.cle):
			_friends_now(from)
			return
	elif not known(c.cle):
		_no(from, "inconnu")
		return
	elif not Protocole.same_version(c.v):
		_no(from, "version")
		return
	elif c.veut in ["ville", "plein"]:
		learn(c.cle, c.nom, c.moi)
		_to_town(from, c)
		return
	else:
		learn(c.cle, c.nom, c.moi)
		var at := where()
		if OU.has(at):
			_no(from, "ailleurs", {"ou": at})
			return
		if share.players() >= Protocole.JOUEURS:
			_no(from, "complet")
			return
	_queue.append(from)
	_guests[from].t = 0.0
	door.send(from, M.MOI, {"attend": true, "nom": String(Jeu.state.name)})


func _to_town(id: int, c: Dictionary) -> void:
	## Un ami veut nous retrouver à Belle-Étoile. La ville est à tout le monde : on lui dit laquelle. Si elle est pleine, c'est à nous de choisir.
	var town := share.town
	if not Jeu.in_town():
		_no(id, "ailleurs", {"ou": where()})
	elif not share.by_web() or town.city == "":
		_no(id, "wifi")
	elif c.veut == "ville" and share.players() < Protocole.EN_VILLE:
		door.send(id, M.JEU, {"ville": town.city})
		_guests.erase(id)
	else:
		door.send(id, M.MOI, {"attend": true, "nom": String(Jeu.state.name)})
		town.crowded(c.nom, func(r: Dictionary) -> void:
			if _guests.has(id):
				door.send(id, M.JEU, {"place": r})
				_guests.erase(id))


func _no(id: int, why: String, plus := {}) -> void:
	door.send(id, M.NON, {"r": why}.merged(plus))
	_guests.erase(id)
	_queue.erase(id)


func _friends_now(id: int) -> void:
	var c: Dictionary = _guests[id]
	learn(c.cle, c.nom, c.moi, true)
	door.send(id, M.JEU, {"ami": true, "nom": String(Jeu.state.name)})
	_guests.erase(id)


func _free() -> bool:
	var m := share.main
	return m.mode == Main.Mode.JEU and not m._busy and m.panel == null and not m.player.locked


func _show_next(delta: float) -> void:
	## Une demande à la fois, quand on a la main.
	for id: int in _queue.duplicate():
		_guests[id].t = float(_guests[id].t) + delta
		if _guests[id].t > REPONSE:
			if _queue[0] == id:
				_drop_card()
			_no(id, "silence" if _guests[id].get("vu", false) else "occupe")
	if _card:
		_card.visible = _free()
		return
	if _queue.is_empty() or not _free():
		return
	var id: int = _queue[0]
	var c: Dictionary = _guests[id]
	c["vu"] = true
	if c.veut == "ami":
		_card = CarteDemande.new("%s voudrait être ton ami" % c.nom, "Vous pourrez demander à vous rendre visite.", "amis", "D'accord")
	elif Jeu.multi():
		_card = CarteDemande.new("%s voudrait venir jouer" % c.nom, "Dans votre partie privée, comme avec le code.", "amis", "D'accord")
	else:
		var l := right_of(c.moi)
		_card = CarteDemande.new("%s voudrait venir sur ton île" % c.nom, ["Pour se promener, sans rien prendre ni déplacer.", "Pour se promener, ramasser, pêcher et arroser.", "Pour se promener, ramasser, et construire avec ta réserve."][l - 1], "ile", "D'accord")
	_card.answered.connect(func(yes: bool) -> void:
		_drop_card()
		_queue.erase(id)
		if not _guests.has(id):
			return
		if not yes:
			_later[c.cle] = Time.get_ticks_msec() + PAUSE
			_no(id, "tard")
		elif c.veut == "ami":
			_friends_now(id)
			share.main.hud.toast("%s est maintenant ton ami" % c.nom, Style.icon("amis"))
		else:
			_open_for(id))
	share.main.layer.add_child(_card)
	share.main.layer.move_child(_card, share.main.hud.get_index() + 1)
	Son.play("visite", -6.0)


func _drop_card() -> void:
	if is_instance_valid(_card):
		_card.queue_free()
	_card = null


func _open_for(id: int) -> void:
	## D'accord : l'île s'ouvre, derrière une porte que seul cet ami connaît. Dans une partie privée, c'est son code que l'on donne.
	if Jeu.multi():
		if Salon.on():
			door.send(id, M.JEU, {"oui": true, "partie": String(Salon.card().code)})
			_guests.erase(id)
		else:
			_no(id, "occupe")
		return
	if share.role == "" and not await share.open_far():
		_no(id, "internet")
		return
	if share.role != "hote" or share.link != share.bridge:
		_no(id, "occupe")
		return
	_alone = 0.0
	if _guests.has(id):
		door.send(id, M.JEU, {"oui": true, "salle": share.far_room, "code": share.code})
		_guests.erase(id)


func _close_if_empty(delta: float) -> void:
	if share.role != "hote" or share.link != share.bridge:
		return
	_alone = 0.0 if share.friends.values().any(func(f: Dictionary) -> bool: return f.etat in ["charge", "joue"]) else _alone + delta
	if _alone > seul:
		_alone = 0.0
		share.close()                    # le dernier est parti : l'île redevient toute à soi


# --- frapper chez un ami --------------------------------------------------------------------------------------------------------

func ask(k: String, veut: String, nom := "") -> void:
	## « ami » : demander à être dans sa liste ; « venir » : demander à venir sur son île. La suite arrive par « told ».
	stop_asking()
	asking = {"cle": k, "veut": veut, "nom": nom if nom != "" else String(friends().get(k, {}).get("nom", "")), "t": 12.0}
	if not allowed() or k == key() or knock.knock_at(room(k), true) != OK:
		_end("internet")


func stop_asking() -> void:
	asking = {}
	knock.close()


func words(what: String, d := {}) -> String:
	## La réponse, en français.
	var who := String(asking.get("nom", "")) if asking.get("nom", "") != "" else "Ce joueur"
	if what == "ailleurs":
		return "%s %s. Réessaie un peu plus tard." % [who, OU.get(String(d.get("ou", "")), "n'est pas sur son île")]
	var t: String = DIT.get(what, DIT.silence)
	return t % who if "%s" in t else t


func _at_their_door(id: int) -> void:
	if id == 1:
		_end("absent")
		return
	var veut := String(asking.get("veut", "venir"))
	# notre numéro ne se donne qu'à un ami chez qui l'on va : c'est lui qui retient ce que l'on peut y faire
	knock.send(1, M.BONJOUR, {"nom": String(Jeu.state.name), "cle": key(), "moi": Settings.me() if veut != "ami" else "", "v": Protocole.version(), "veut": veut})
	if not asking.is_empty():
		asking.t = 14.0


func _ask_frame(delta: float) -> void:
	if asking.is_empty():
		return
	knock.poll()
	if asking.is_empty():
		return
	asking.t = float(asking.t) - delta
	if asking.t <= 0.0:
		_end("silence")


func _end(what: String, d := {}) -> void:
	if asking.is_empty():
		return
	var text := words(what, d)
	var a := asking
	asking = {}
	knock.close()
	told.emit(what, d.merged({"texte": text, "cle": a.cle, "veut": a.veut}))


func _reply_from(_id: int, kind: int, data: Variant) -> void:
	if asking.is_empty():
		return
	var d := Protocole.dict(data)
	match kind:
		M.MOI:
			var nom := Protocole.text(d.get("nom"), Protocole.NOM_MAX)
			if nom != "" and Filtre.refuse(nom) == "":
				asking.nom = nom
			asking.t = REPONSE + (26.0 if asking.veut in ["ville", "plein"] else 10.0)
			told.emit("attend", {"nom": asking.nom})
		M.NON:
			var where_ := Protocole.text(d.get("ou"), 12)
			_end("en_ville" if where_ == "ville" and asking.veut == "venir" else Protocole.text(d.get("r"), 12), {"ou": where_, "nom": asking.nom})
		M.JEU:
			if Protocole.yes(d.get("ami")):
				var nom := Protocole.text(d.get("nom"), Protocole.NOM_MAX)
				if nom != "" and Filtre.refuse(nom) == "":
					asking.nom = nom
				learn(asking.cle, asking.nom, "", true)
				_end("ami", {"nom": nom})
			elif asking.veut in ["ville", "plein"]:
				var a := asking
				if d.has("place"):
					var r := Protocole.dict(d.get("place"))
					_end("oui" if Assemblee.named(Protocole.text(r.get("ville"), 16)) else "reste")
					share.town.answered(String(a.nom), r)
				else:
					_end("oui")
					go_town(Protocole.text(d.get("ville"), 16), "", {"nom": a.nom, "cle": a.cle})
			elif Protocole.yes(d.get("oui")) and asking.veut == "venir":
				var salle := Protocole.text(d.get("salle"), 40)
				var partie := Protocole.text(d.get("partie"), Salon.LONG)
				var code := Protocole.text(d.get("code"), 8)
				var a := asking
				_end("oui", {})
				_go(a, salle, code, partie)


func _go(a: Dictionary, salle: String, code: String, partie: String) -> void:
	## Il est d'accord : on y va, d'où que l'on soit. Sa propre partie est enregistrée avant de partir.
	var m := share.main
	while m._busy:
		await m.get_tree().process_frame
	if partie != "":
		if m.mode == Main.Mode.TITRE:
			var f := AmisPanel.new(share, "mes")
			m.layer.add_child(f)
			f.enter({"code": partie})
		else:
			m.enter_from_game.call_deferred({"code": partie})
		return
	if m.mode != Main.Mode.TITRE and (Jeu.slot != "" or Jeu.away() or share.role != ""):
		m.save()
		await m._back_to_title()
		while not m.voile.is_open():
			await m.get_tree().process_frame
	share.join_far(salle, code, String(a.nom))


static func no_town() -> String:
	## Ce qui nous empêche de prendre le paquebot, dit simplement. Vide : on peut partir.
	if not Ville.reachable():
		return "Le paquebot pour Belle-Étoile t'embarque à partir du niveau %d" % Ville.open_level()
	if not Assemblee.allowed():
		return "Ici, la ville se visite sans les autres joueurs" if Jeu.creative() else "Les rencontres en ville sont fermées. Elles se rouvrent dans Réglages, Famille"
	return ""


func go_town(v: String, ticket: String, who: Dictionary) -> void:
	## Retrouver un ami à Belle-Étoile, dans sa ville à lui, d'où que l'on soit.
	var m := share.main
	while m._busy:
		await m.get_tree().process_frame
	if not Assemblee.named(v):
		return
	if Jeu.in_town():
		m.hud.toast("On rejoint %s…" % who.nom, Style.icon("amis"))
		share.town.go_to(v, ticket, who)
		return
	var no := "Ouvre d'abord ta partie, puis touche encore « Rejoindre »" if m.mode == Main.Mode.TITRE else no_town()
	if no == "" and not await m.city.rush(v, "%s t'attend à Belle-Étoile…" % who.nom, ticket, who):
		no = "Rentre d'abord sur ton île, puis touche encore « Rejoindre »"
	if no != "":
		m.hud.toast(no, Style.icon("ancre"))


# --- en ville -------------------------------------------------------------------------------------------------------------------

func town_ask(id: int) -> void:
	## À Belle-Étoile : proposer à ce joueur de devenir amis. Son code ne nous arrive que s'il est d'accord.
	_town[id] = Time.get_ticks_msec() + 60000
	share.one_word({"j": "ami", "a": id, "cle": key()})


func town_hears(from: int, d: Dictionary) -> void:
	var k := clean(d.get("cle"))
	var f: Dictionary = share.friends.get(from, {})
	if k == "" or f.is_empty() or blocked(k):
		return
	var nom := String(f.nom)
	if Protocole.yes(d.get("oui")):
		if Time.get_ticks_msec() < int(_town.get(from, 0)):
			_town.erase(from)
			learn(k, nom, "", true)
			share.main.hud.toast("%s est maintenant ton ami" % nom, Style.icon("amis"))
			Son.play("succes", -8.0)
		return
	if known(k):
		learn(k, nom)
		_town_yes(from)
		return
	if _card or not _free() or Time.get_ticks_msec() < int(_later.get(k, 0)):
		return
	_card = CarteDemande.new("%s voudrait être ton ami" % nom, "Vous pourrez demander à vous rendre visite.", "amis", "D'accord")
	_card.answered.connect(func(yes: bool) -> void:
		_drop_card()
		_later[k] = Time.get_ticks_msec() + PAUSE
		if yes:
			learn(k, nom, "", true)
			_town_yes(from)
			share.main.hud.toast("%s est maintenant ton ami" % nom, Style.icon("amis")))
	share.main.layer.add_child(_card)
	share.main.layer.move_child(_card, share.main.hud.get_index() + 1)
	Son.play("visite", -6.0)


func _town_yes(id: int) -> void:
	share.one_word({"j": "ami", "a": id, "oui": true, "cle": key()})
