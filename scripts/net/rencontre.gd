class_name Rencontre
extends RefCounted
## Se voir en voyage. Quand deux amis de la même partie privée sont en même temps au Monde des Nuages, ou sur la même île à
## ressources, ils s'y retrouvent. Chacun garde son voyage à lui (ses arbres, ses récoltes, ses rencontres) : seuls les personnages se
## rejoignent, avec leurs véhicules, leurs gestes et leurs phrases.
##
## Le fil passe par le petit serveur des parties privées, derrière une porte que seul le code de la partie permet de trouver. Le
## premier arrivé porte le numéro 1 et fait passer les nouvelles ; s'il rentre, les autres se rappellent aussitôt.

const MOVES := 0.16                  ## secondes entre deux nouvelles quand on bouge
const STILL := 2.0                   ## et quand rien ne bouge : juste de quoi dire que l'on est là
const AGAIN := [1.0, 3.0, 8.0, 20.0, 45.0]
const SHY := 6.0                     ## quelqu'un qui ne se présente pas n'entre pas
const M := Protocole.M

var share: Partage
var pass_key := ""                   ## partis d'une simple visite : le mot de passe que l'on s'est donné avant de quitter l'île (voir Ensemble)
var web := Relais.new(true)
var on := false
var friends := {}                    ## numéro -> {nom, look, moi, noeud, rythme, quand, parle}
var _room := ""
var _me := 0
var _wait := 0.0
var _tries := 0
var _t := 0.0
var _quiet := 0.0
var _last := PackedByteArray()


func setup(s: Partage) -> void:
	share = s
	web.opened.connect(_opened)
	web.cut.connect(_cut)
	web.joined.connect(_joined)
	web.left.connect(_left)
	web.message.connect(_hears)


static func door(where: String) -> String:
	## La porte où frapper : quarante signes tirés du code de la partie, que l'on ne peut pas remonter.
	var c := Salon.card()
	return ("voyage|%s|%s|%s" % [c.get("id", ""), c.get("code", ""), where]).sha1_text()


static func allowed() -> bool:
	return Salon.on() and web_ok()


static func web_ok() -> bool:
	return not Porte.web_off and Relais.url() != "" and Settings.get_v("multi") and Settings.get_v("salon_internet")


func here() -> Array:
	## Les amis que l'on voit : [{nom, noeud…}].
	return friends.values().filter(func(f: Dictionary) -> bool: return f.has("noeud"))


# --- partir, rentrer ----------------------------------------------------------------------------------------------------------

func enter(where: String) -> void:
	leave()
	if where == "":
		pass_key = ""                    # de retour chez soi : la promenade à plusieurs est finie
	if where == "" or not (allowed() or pass_key != "" and web_ok()):
		return
	on = true
	_room = door(where) if pass_key == "" else ("ensemble|%s|%s" % [pass_key, where]).sha1_text()
	_tries = 0
	_wait = 0.2


func leave() -> void:
	on = false
	_wait = 0.0
	web.close()
	_forget_all()


func frame(delta: float) -> void:
	web.sweep()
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
	for id: int in friends.keys():
		var f: Dictionary = friends[id]
		if _me == 1 and not f.has("noeud"):
			f["t"] = float(f.get("t", 0.0)) + delta
			if f.t > SHY:
				web.drop(id, Protocole.Raison.PERDUE)
				friends.erase(id)
	_t -= delta
	_quiet += delta
	if _t <= 0.0:
		_t = MOVES
		_send_state()


func _later() -> void:
	_wait = AGAIN[mini(_tries, AGAIN.size() - 1)] * randf_range(0.85, 1.25)
	_tries += 1


func _opened(id: int) -> void:
	_me = id
	_tries = 0
	_last = PackedByteArray()
	if id > 1:
		web.send(1, M.BONJOUR, _card())


func _cut(code: int) -> void:
	_me = 0
	_forget_all()
	if on:
		if code in [Relais.COMPLET, Relais.FERME]:
			_tries = AGAIN.size()
		elif code == Relais.REPRISE:
			_tries = 0
		_later()


func _card() -> Dictionary:
	return {"p": Protocole.NUMERO, "sig": Protocole.common(), "nom": String(Jeu.state.name), "look": Compagnons.dressed(Jeu.state.look), "moi": Salon.mask(Settings.me())}


# --- qui est là ----------------------------------------------------------------------------------------------------------------

func _joined(id: int) -> void:
	if _me == 1:
		friends[id] = {"t": 0.0}


func _left(id: int, _why: int) -> void:
	if friends.has(id):
		_gone(id)
		web.send_all(M.DEPART, {"id": id}, _known())


func _known(but := 0) -> Array:
	return friends.keys().filter(func(id: int) -> bool: return id != but and friends[id].has("noeud"))


func _present(id: int, d: Dictionary) -> bool:
	## Vérifie une carte de visite, puis fait apparaître son personnage.
	var nom := Protocole.text(d.get("nom"), Protocole.NOM_MAX)
	var who := Protocole.text(d.get("moi"), 40)
	if nom == "" or Filtre.refuse(nom) != "" or who in Salon.card().get("bannis", []) or Settings.get_v("bloques").any(func(x: String) -> bool: return Salon.mask(x) == who):
		return false
	var a := Ami.new()
	share.main.add_child(a)
	a.setup(id, nom, Protocole.look(d.get("look")))
	a.slow = true
	a.relayed = _me > 1 and id > 1
	a.inter.data["voyage"] = true
	friends[id] = {"nom": nom, "look": a.look, "moi": who, "noeud": a, "rythme": Cadence.new()}
	share.main.hud.toast("%s est là aussi !" % nom, Style.icon("amis"))
	Son.play("visite", -6.0)
	_changed()
	return true


func _gone(id: int) -> void:
	var f: Dictionary = friends.get(id, {})
	friends.erase(id)
	if f.has("noeud"):
		_remove(f.noeud)
		share.main.hud.toast("%s continue sa route" % f.nom, Style.icon("amis"))
	share.main.defis.drop(id)            # il quitte aussi le donjon où l'on était ensemble
	_changed()


func _remove(a: Ami) -> void:
	if is_instance_valid(a):
		share.main.inter.remove(a.inter)
		if share.main.room:
			share.main.room.inter.remove(a.inter)
		a.queue_free()


func _forget_all() -> void:
	_me = 0
	for f: Dictionary in friends.values():
		if f.has("noeud"):
			_remove(f.noeud)
	friends.clear()
	_changed()


func _changed() -> void:
	if share and share.main and share.main.hud and share.role == "":
		share.main.hud.set_session(here().size() + 1 if on and not here().is_empty() else 0)


# --- les nouvelles ---------------------------------------------------------------------------------------------------------------

func _send_state() -> void:
	var s := Protocole.write_state(share.my_state())      # dehors, sur la même île, ou dans le même donjon
	if _me > 1:
		if s != _last or _quiet > STILL:
			_last = s
			_quiet = 0.0
			web.send(1, M.MOI, _dated(s, Cadence.stamp()), Protocole.Voie.VIVE)
		return
	var to := _known()
	if to.is_empty():
		return
	var rows := PackedByteArray([1])
	rows.append_array(_dated(s, Cadence.stamp()))
	var same := s.duplicate()
	for id: int in to:
		var f: Dictionary = friends[id]
		if f.has("brut"):
			rows.append(id & 0xFF)
			rows.append_array(_dated(f.brut, int(f.quand)))
			same.append_array(f.brut)
	if same != _last or _quiet > STILL:
		_last = same
		_quiet = 0.0
		web.send_all(M.ETATS, rows, to, Protocole.Voie.VIVE)


static func _dated(s: PackedByteArray, at: int) -> PackedByteArray:
	var b := s.duplicate()
	b.resize(17)
	b.encode_u16(15, at)
	return b


func _push(id: int, b: PackedByteArray, at: int) -> void:
	var f: Dictionary = friends.get(id, {})
	if not f.has("noeud") or b.size() < at + 17:
		return
	var s := Protocole.read_state(b, at)
	var stamp := b.decode_u16(at + 15)
	f["brut"] = b.slice(at, at + 15)
	f["quand"] = stamp
	var ago: float = f.rythme.late(stamp, Time.get_ticks_msec() / 1000.0)
	if s.is_empty() or ago < 0.0:
		return
	var a: Ami = f.noeud
	a.push(s, ago)
	share._place_friends()


func _hears(from: int, kind: int, data: Variant) -> void:
	var d := Protocole.dict(data)
	if _me == 1:
		if not friends.has(from):
			return
		if not friends[from].has("noeud"):
			if kind == M.BONJOUR:
				_welcome(from, d)
			return
		match kind:
			M.MOI:
				if data is PackedByteArray:
					_push(from, data, 0)
			M.GESTE:
				_gesture(from, Protocole.text(d.get("n"), 12))
			M.PHRASE:
				_words(from, d)
			M.TENUE:
				friends[from].look = Protocole.look(d.get("l"))
				friends[from].noeud.wear(friends[from].look)
				web.send_all(M.TENUE, {"id": from, "l": friends[from].look}, _known(from))
			M.JEU:
				_pass(from, d)
		return
	var id := Protocole.num(d.get("id"), 0, 1 << 30)
	match kind:
		M.NON:
			web.close()
			_cut(Relais.COMPLET)
		M.ARRIVEE:
			if id > 0 and id != _me and not friends.has(id) and friends.size() < Protocole.JOUEURS + 2:
				_present(id, d)
		M.DEPART:
			_gone(id)
		M.ETATS:
			if data is PackedByteArray:
				var b: PackedByteArray = data
				for at in range(0, b.size() - 17, 18):
					for k: int in friends:
						if k & 0xFF == b[at]:
							_push(k, b, at + 1)
		M.GESTE:
			_gesture(id, Protocole.text(d.get("n"), 12))
		M.PHRASE:
			_words(id, d)
		M.JEU:
			var who := Protocole.num(d.get("de"), 0, 1 << 30)
			if friends.get(who, {}).has("noeud"):
				share.live_hears(who, d)
		M.TENUE:
			if friends.has(id):
				friends[id].look = Protocole.look(d.get("l"))
				friends[id].noeud.wear(friends[id].look)


func _welcome(id: int, d: Dictionary) -> void:
	## Côté numéro 1 : un ami frappe. Même version, même partie, de la place : il entre.
	if Protocole.num(d.get("p"), 0, 9999) != Protocole.NUMERO or Protocole.num(d.get("sig"), 0, 99999) != Protocole.common() or _known().size() >= Protocole.JOUEURS - 1 or not _present(id, d):
		web.send(id, M.NON, {"r": Protocole.Raison.VERSION})
		web.drop(id, Protocole.Raison.VERSION)
		friends.erase(id)
		return
	var f: Dictionary = friends[id]
	var me := _card()
	me["id"] = 1
	web.send(id, M.ARRIVEE, me)
	for k: int in _known(id):
		web.send(id, M.ARRIVEE, {"id": k, "nom": friends[k].nom, "look": friends[k].look, "moi": friends[k].moi})
	web.send_all(M.ARRIVEE, {"id": id, "nom": f.nom, "look": f.look, "moi": f.moi}, _known(id))
	_last = PackedByteArray()


# --- gestes et paroles --------------------------------------------------------------------------------------------------------------

func _gesture(id: int, n: String) -> void:
	if not n in Protocole.GESTES or not friends.get(id, {}).has("noeud"):
		return
	friends[id].noeud.gesture(n)
	if _me == 1:
		web.send_all(M.GESTE, {"id": id, "n": n}, _known(id))


func _words(id: int, d: Dictionary) -> void:
	## Chacun repasse les messages au filtre avant de les montrer ; le numéro 1, avant de les transmettre aussi.
	if not friends.get(id, {}).has("noeud"):
		return
	var f: Dictionary = friends[id]
	var now := Time.get_ticks_msec()
	if now - int(f.get("parle", 0)) < 700:
		return
	f["parle"] = now
	var t := Protocole.text(d.get("t"), Protocole.PHRASE_MAX)
	if d.has("k"):
		t = Partage.PHRASES[Protocole.num(d.get("k"), 0, Partage.PHRASES.size() - 1)]
	elif t == "" or Filtre.refuse(t) != "" or not Settings.get_v("ecrire"):
		return
	f.noeud.say(t)
	Son.play("message", -10.0)
	if _me == 1:
		web.send_all(M.PHRASE, {"id": id, "k": d.k} if d.has("k") else {"id": id, "t": t}, _known(id))


func gesture(n: String) -> void:
	_tell(M.GESTE, {"n": n})


func say(d: Dictionary) -> void:
	_tell(M.PHRASE, d)


func show_look() -> void:
	_tell(M.TENUE, {"l": Compagnons.dressed(Jeu.state.look)})


func _tell(kind: int, d: Dictionary) -> void:
	if not on or _me == 0:
		return
	if _me > 1:
		web.send(1, kind, d)
	else:
		d["id"] = 1
		web.send_all(kind, d, _known())


func play(d: Dictionary) -> void:
	## Un mot d'un jeu à plusieurs, ou de ce qui vit autour de nous (voir Partage.live_say).
	if not on or _me == 0:
		return
	if _me > 1:
		web.send(1, M.JEU, d)
	else:
		web.send_all(M.JEU, d.merged({"de": 1}), _known())


func _pass(id: int, d: Dictionary) -> void:
	## Le numéro 1 le passe aux autres, signé du vrai numéro de son auteur ; ni pavés, ni rafales.
	var f: Dictionary = friends[id]
	if not d.has("m") or var_to_bytes(d).size() > Partage.RECRE_MAX:
		return
	var now := Time.get_ticks_msec()
	if now - int(f.get("jeu_t", 0)) > 1000:
		f["jeu_t"] = now
		f["jeu_n"] = 0
	f["jeu_n"] = int(f.get("jeu_n", 0)) + 1
	if int(f.jeu_n) > Partage.RECRE_DEBIT:
		return
	d = d.duplicate()
	d["de"] = id
	web.send_all(M.JEU, d, _known(id))
	share.live_hears(id, d)


func on_map() -> Array:
	return here().filter(func(f: Dictionary) -> bool: return f.noeud.visible).map(func(f: Dictionary) -> Array: return [f.nom, f.noeud.pos2(), Style.icon("profil")])


func meet(id: int) -> void:
	## On s'approche d'un ami croisé en voyage : on se fait coucou.
	if friends.get(id, {}).has("noeud"):
		share.main.player.face_toward(friends[id].noeud.global_position)
		share.main.player.avatar.play_action("wave")
		gesture("wave")
