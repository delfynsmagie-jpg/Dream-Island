class_name Dialogue
extends RefCounted
## Moteur de dialogues, sans interface : choisit une conversation, déroule les répliques, applique les effets.

signal ended
signal action(name: String)

const QUOI := ["Alors, quoi de neuf ?", "Qu'est-ce qui t'amène ?", "Je suis tout ouïe.", "Tu tombes bien !", "Dis-moi tout."]

var who := ""
var conv := {}
var node := {}
var over := true
var more := Callable()               ## choix ajoutés au menu par les systèmes de jeu : more(who) -> [{t, vers}, …]

var at_desk := false                 ## vrai quand on parle à Aubin dans sa mairie

var _rng := RandomNumberGenerator.new()
var _recent: Array[String] = []


func _init() -> void:
	_rng.randomize()


func start(w: String) -> void:
	who = w
	over = false
	if Jeu.guest() and not Jeu.partner() or Jeu.creative():
		start_id("menu")                 # chez un ami, on bavarde et on rend service ; l'histoire d'Aubin se vit avec l'hôte
		return
	var c := _pick(false)
	if at_desk and int(c.get("priorite", 0)) < 80:
		c = _menu_of(w)                  # à son bureau, on vient pour une affaire : ses choix tout de suite, le reste dehors
	_open(c)


func _menu_of(w: String) -> Dictionary:
	for c in Db.dialogues[w].conversations:
		if c.id == "menu":
			return c
	return {}


func start_papote() -> void:
	_open(_pick(true))


func start_id(cid: String) -> void:
	for c in Db.dialogues[who].conversations:
		if c.id == cid:
			_open(c)
			return
	_finish()


func say_once(text: String, expr := "content", anim := "") -> void:
	## Réplique isolée (réaction à un cadeau, par exemple).
	conv = {"id": "", "noeuds": {}, "une_fois": false}
	node = {"dit": text, "expr": expr, "anim": anim}
	over = false


func _pick(papote: bool) -> Dictionary:
	var best := []
	var bp := -1
	for c in Db.dialogues[who].conversations:
		if bool(c.papote) != papote:
			continue
		if c.une_fois and Jeu.flag("vu_" + c.id):
			continue
		if not ok(c.si):
			continue
		if papote:
			best.append(c)
		elif c.priorite > bp:
			bp = c.priorite
			best = [c]
	if best.is_empty():
		return {}
	if papote:
		# évite de répéter les dernières conversations ; les secrets passent en premier
		var secrets := best.filter(func(c): return c.une_fois)
		if not secrets.is_empty():
			return secrets[0]
		var fresh := best.filter(func(c): return not _recent.has(c.id))
		if fresh.is_empty():
			_recent.clear()
			fresh = best
		var worn := fresh.filter(func(c): return c.si.has("porte") or c.si.has("heure"))
		if not worn.is_empty() and _rng.randf() < 0.55:
			fresh = worn
		var c: Dictionary = fresh[_rng.randi_range(0, fresh.size() - 1)]
		_recent.append(c.id)
		if _recent.size() > 9:
			_recent.pop_front()
		return c
	return best[0]


func ok(si: Dictionary) -> bool:
	for k in si:
		var v = si[k]
		match k:
			"drapeau":
				if not Jeu.flag(v):
					return false
			"sans_drapeau":
				if Jeu.flag(v):
					return false
			"quete":
				if Jeu.quest(v[0]) != v[1]:
					return false
			"heure":
				if not Clock.is_between(v[0], v[1]):
					return false
			"coeurs":
				if Jeu.hearts(who) < int(v):
					return false
			"objets":
				for id in v:
					if count_like(id) < int(v[id]):
						return false
			"porte":
				if not wears(v):
					return false
			"etat":
				# la tente et la pendaison de crémaillère se vivent sur l'île, pas en ville
				if Habitants.state(who) != v or Jeu.abroad():
					return false
			"installe":
				if Habitants.state(v) != "installe":
					return false
			"saison":
				if Saison.of() != v:
					return false
			"meteo":
				if not v.has(Saison.weather()):
					return false
			"anniversaire":
				if who not in Fetes.birthdays():
					return false
			"mon_anniversaire":
				if not Fetes.my_birthday():
					return false
			"sans_jour":
				# une seule fois dans la journée
				if int(Jeu.state.calendrier.get(v, -1)) == Clock.today():
					return false
			"niveau":
				if Jeu.level() < int(v):
					return false
	return true


static func count_like(id: String) -> int:
	if not id.ends_with("*"):
		return Jeu.count(id)
	var n := 0
	for i in Db.items:
		if i.begins_with(id.trim_suffix("*")):
			n += Jeu.count(i)
	return n


static func wears(item: String) -> bool:
	for slot in Jeu.state.look:
		var v = Jeu.state.look[slot]
		if v is Array and v.size() == 2 and v[0] == item:
			return true
	return false


func _open(c: Dictionary) -> void:
	if c.is_empty():
		_finish()
		return
	conv = c
	if c.une_fois:
		Jeu.set_flag("vu_" + c.id)
	_go("debut")


func _go(key: String) -> void:
	if key.begins_with("action:"):
		var a := key.trim_prefix("action:")
		if a == "menu":
			start_id("menu")
		else:
			action.emit(a)
		return
	if not conv.noeuds.has(key):
		_finish()
		return
	node = conv.noeuds[key]
	_apply(node.get("effets", {}))


func text() -> String:
	return format(node.get("dit", ""))


func choices() -> Array:
	var l: Array = node.get("choix", []).filter(func(c): return ok(c.get("si", {})))
	if conv.get("id", "") == "menu" and not l.is_empty() and more.is_valid():
		# les propositions du moment se glissent avant « À bientôt »
		return l.slice(0, -1) + more.call(who) + [l[-1]]
	return l


func next(choice := -1) -> void:
	if over:
		return
	var ch := choices()
	if ch.size() > 0:
		if choice < 0 or choice >= ch.size():
			return
		_apply(ch[choice].get("effets", {}))
		if ch[choice].has("vers"):
			_go(ch[choice].vers)
		else:
			_finish()
	elif node.has("suite"):
		_go(node.suite)
	else:
		_finish()


func _finish() -> void:
	over = true
	node = {}
	ended.emit()


func _apply(e: Dictionary) -> void:
	for k in e:
		var v = e[k]
		match k:
			"drapeau":
				Jeu.set_flag(v)
			"amitie":
				Jeu.add_friendship(who, int(v))
			"quete":
				Jeu.set_quest(v[0], v[1])
			"donne":
				Jeu.add_item(v[0], int(v[1]))
			"tenue":
				if not Jeu.state.outfits.has(v):
					Jeu.state.outfits.append(v)
				action.emit("tenue:" + Jeu.twin(v))
			"prend":
				for id in v:
					_take_like(id, int(v[id]))
			"jour":
				Jeu.state.calendrier[v] = Clock.today()
			"songes":
				Jeu.earn(int(v))
			"action":
				action.emit(str(v))


func _take_like(id: String, n: int) -> void:
	if not id.ends_with("*"):
		Jeu.remove_item(id, n)
		return
	# on prend d'abord les plus courants pour laisser les rares au joueur
	var ids := Db.items.keys().filter(func(i): return i.begins_with(id.trim_suffix("*")))
	ids.sort_custom(func(a, b): return Db.items[a].valeur < Db.items[b].valeur)
	for i in ids:
		var k := mini(n, Jeu.count(i))
		if k > 0:
			Jeu.remove_item(i, k)
			n -= k
		if n <= 0:
			return


func format(t: String) -> String:
	if t.contains("{salut}"):
		t = t.replace("{salut}", _any(Db.dialogues[who].salut[Clock.moment()]))
	if t.contains("{aurevoir}"):
		t = t.replace("{aurevoir}", _any(Db.dialogues[who].aurevoir))
	if t.contains("{quoi}"):
		t = t.replace("{quoi}", _any(QUOI))
	var me: String = Jeu.state.name if Jeu.state.name != "" else "toi"
	return t.replace("{nom}", me).replace("{NOM}", me.to_upper())


func _any(a: Array) -> String:
	return a[_rng.randi_range(0, a.size() - 1)]


# --- cadeaux ----------------------------------------------------------------------------------

func taste(id: String) -> String:
	var f: Dictionary = Db.habitants[who]
	if f.aime.has(id):
		return "adore"
	if f.n_aime_pas.has(id):
		return "naime_pas"
	if f.aime_types.has(Db.items[id].type):
		return "aime"
	return "neutre"


func give(id: String) -> String:
	## Offre un objet : renvoie le goût ("adore", "aime", "neutre", "naime_pas" ou "deja").
	if not Db.giftable(id) or not Jeu.use(id, 1):
		return ""
	Jeu.stat("gifts")
	var g := taste(id)
	var lines: Dictionary = Db.dialogues[who].cadeau
	var same_day: bool = int(Jeu.state.gifts.get(who, -1)) == Clock.today()
	if same_day:
		say_once(format(_any(lines.deja)), "gene")
		return "deja"
	Jeu.state.gifts[who] = Clock.today()
	Jeu.add_friendship(who, int({"adore": 16, "aime": 10, "neutre": 5, "naime_pas": 1}[g]) * (2 if who in Fetes.birthdays() else 1))
	var it_ := Db.with_article(id)
	var t: String = _any(lines[g]).replace("{objet_min}", it_).replace("{objet}", it_.left(1).to_upper() + it_.substr(1))
	say_once(format(t), {"adore": "rieur", "aime": "content", "neutre": "content", "naime_pas": "gene"}[g], {"adore": "happy", "aime": "nod", "neutre": "nod", "naime_pas": ""}[g])
	return g
