class_name Groupe
extends Systeme
## Le groupe de musique : sur la Scène des Étoiles, chacun prend un instrument et l'on joue ensemble.
## Trois morceaux écrits pour le jeu (tools/art/groupe_musique.py). Les instruments que personne ne prend sont tenus par des habitants.
## À plusieurs, le premier monté choisit le morceau et donne le départ ; chaque téléphone joue sa propre musique, au même moment.

const FRONT := Vector2(0, -16.7)     ## au pied de la scène
const ZONE := Rect2(-5.4, -23.6, 10.8, 7.4)
## instrument -> [place, regard]
const PLACES := {
	"flute": [Vector2(0.0, -19.3), Vector2(0.0, 1.0)],
	"guitare": [Vector2(-2.85, -19.5), Vector2(0.24, 1.0)],
	"basse": [Vector2(2.95, -19.5), Vector2(-0.24, 1.0)],
	"batterie": [Vector2(-1.6, -21.86), Vector2(0.05, 1.0)],
	"clavier": [Vector2(1.8, -21.72), Vector2(-0.05, 1.0)],
}
## qui prend un instrument resté libre, par ordre de préférence. Les marchands, eux, restent dans leur magasin
const TENUS_PAR := {"batterie": ["braise", "nougat"], "basse": ["bergamote", "reglisse"], "guitare": ["safran", "pepin"], "clavier": ["zephyr", "grenadine"], "flute": ["ondine", "myrtille"]}
const PAIE := [20, 45, 80, 120]      ## piécettes, selon les étoiles
const DUR := [1.0, 1.25, 1.5]
const PLEINS := 4                    ## concerts payés en entier chaque jour ; ensuite, on joue surtout pour le plaisir
## étoiles de scène en tout -> cadeau
const CADEAUX := [[6, "guitare_etoile"], [14, "ampli_etoile"], [26, "basse_lune"], [45, "disque_etoiles"]]
const REJOINT := 7                   ## « je suis prêt, j'attends le départ »

var step := ""                       ## « », entree, attente, jeu, fin
var part := ""                       ## mon instrument
var song := ""
var hard := 1
var lead := true                     ## c'est moi qui choisis le morceau et donne le départ
var concert: Concert
var ui: GroupeUI

var _spot: Interactable
var _band := {}                      ## instrument -> [HabitantRig, qui]
var _hidden: Array[Villager] = []
var _with: Array = []                ## les joueurs partis avec moi
var _boss := -1
var _alone := 0.0
var _slow := 0.0
var _t := 0.0
var _note := 0.0
var _y := 0.0
var _asked := false


# --- ce que l'on a déjà fait ---------------------------------------------------------------------------------------------------------

static func mine() -> Dictionary:
	return Ville.store().get_or_add("groupe", {"etoiles": {}, "joues": 0, "jour": "", "n": 0, "instruments": [], "cadeaux": 0})


static func stars(s: String, p: String) -> int:
	return int(mine().get("etoiles", {}).get("%s:%s" % [s, p], 0))


static func total() -> int:
	return mine().get("etoiles", {}).values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)


# --- la scène -----------------------------------------------------------------------------------------------------------------------

func clear() -> void:
	if step != "":
		_clear()
	if _spot:
		main.inter.remove(_spot)
	_spot = null


func load_world() -> void:
	if not Jeu.in_town():
		return
	_y = main.data.height(0.0, -16.0)
	_spot = main.inter.add(Interactable.make("groupe", Vector3(0, _y + 0.5, -18.6), 3.6, "Monter sur scène", "note", {}, 3))


func act(i: Interactable) -> bool:
	if i.kind != "groupe":
		return false
	if not Jeu.open("scene") and not Jeu.loose():
		Son.play("refus", -8.0)
		main.hud.toast("Au niveau %d, tu pourras jouer avec le groupe" % int(Db.cles.scene), Style.icon("note"))
		return true
	open()
	return true


func menu(who: String) -> Array:
	## Ondine chante là tous les soirs, Safran gratte sa guitare : ils invitent volontiers.
	if who in ["ondine", "safran"] and Jeu.in_town() and not main.inside and (Jeu.open("scene") or Jeu.loose()):
		return [{"t": "On joue ensemble ?", "vers": "action:concert"}]
	return []


func dialogue(n: String) -> bool:
	if n != "concert":
		return false
	main.dlg._finish()
	main.fun._after(open)
	return true


func open() -> void:
	Son.play("ui_ouvrir", -5.0)
	var p := ScenePanel.new(self)
	var pick := {}
	p.ready_to_play.connect(func(s: String, q: String, h: int, wait: bool) -> void: pick.merge({"s": s, "q": q, "h": h, "w": wait}))
	main._open_panel(p)
	await p.closed
	if not pick.is_empty():
		await get_tree().process_frame
		await begin(pick.s, pick.q, pick.h, pick.w)


# --- qui est là ----------------------------------------------------------------------------------------------------------------------

func code() -> int:
	## Trois petits bits, avec ma place et mon geste : 1 à 3, j'attends des musiciens pour ce morceau ; 4 à 6, je le joue ; 7, je suis prêt.
	match step:
		"attente":
			return _index(song) + 1 if lead else REJOINT
		"jeu":
			return _index(song) + 4
	return 0


static func _index(s: String) -> int:
	var l := Concert.songs()
	for k in l.size():
		if l[k].id == s:
			return k
	return 0


func mates() -> Array:
	## Les autres joueurs sur scène : [{id, nom, code, instrument}].
	var out := []
	if main.share.role == "":
		return out
	for id: int in main.share.friends:
		var a: Ami = main.share.friends[id].get("noeud") if is_instance_valid(main.share.friends[id].get("noeud")) else null
		if a == null or not is_instance_valid(a) or a.lieu != "":
			continue
		var c := int(a.state.get("etat", 0)) >> 5
		if c > 0:
			out.append({"id": id, "nom": a.nom, "code": c, "instrument": Musicien.of(a.state.get("pose", ""), a.state.get("outil", ""))})
	return out


func taken() -> Array:
	return mates().map(func(m: Dictionary) -> String: return m.instrument)


func leader() -> Dictionary:
	## Celui qui attend des musiciens, s'il y en a un : {nom, morceau}.
	for m: Dictionary in mates():
		if m.code in [1, 2, 3]:
			return {"id": m.id, "nom": m.nom, "song": Concert.songs()[m.code - 1].id}
	return {}


func with_friends() -> bool:
	return main.share.role != ""


func _who(p: String, used: Array) -> String:
	var here: Array = main.folk.all.keys().filter(func(w: String) -> bool: return Citadins.townie(w) and not Citadins.keeper(w) and w not in used)
	for w: String in TENUS_PAR[p]:
		if w in here:
			return w
	var booked := []
	for q: String in TENUS_PAR:
		if q != p:
			booked.append_array(TENUS_PAR[q])
	for w: String in here:
		if w not in booked:
			return w
	for w: String in TENUS_PAR[p]:
		if w not in used:
			return w
	return "mimosa"


func lineup(me: String) -> String:
	var by := {}
	for m: Dictionary in mates():
		by[m.instrument] = m.nom
	var l := []
	var used := []
	for p: String in Musicien.PISTES:
		if p == me:
			continue
		var n: String = by.get(p, "")
		if n == "":
			var w := _who(p, used)
			used.append(w)
			n = Db.habitants[w].nom
		l.append("%s (%s)" % [n, String(Musicien.NOMS[p]).to_lower()])
	return "Avec toi : " + ", ".join(l) + "."


# --- monter sur scène ------------------------------------------------------------------------------------------------------------------

func begin(s: String, p: String, h: int, wait := false) -> void:
	if step != "" or not Jeu.in_town() or main.inside or main._busy:
		return
	step = "entree"
	song = s
	part = p
	hard = h
	mine().merge({"morceau": s, "instrument": p, "dur": h}, true)
	var led := leader()
	lead = led.is_empty() or not wait
	_boss = int(led.get("id", -1)) if not lead else -1
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.hud.set_visible_hud(false)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.4)
	if step != "entree" or not Jeu.in_town():
		return
	if main.wheels.riding():
		main.wheels.step_off()
	main.player.teleport(PLACES[p][0], PLACES[p][1])
	Musicien.play(main.player.avatar, p, 0.5)
	main.player.emote_loop = Musicien.JEU[p][0]
	main.player.emote_pace = 0.5
	main.player.avatar.set_expression("content", 3.0)
	_fill()
	_t = 0.0
	main.cam.pilot = _eye
	main.fun.shine(true)
	ui = GroupeUI.new()
	ui.quit.connect(_ask_quit)
	ui.start.connect(_start)
	main.layer.add_child(ui)
	main.layer.move_child(ui, main.hud.get_index() + 1)
	Son.music("", 0.5)
	_tune()
	if wait:
		step = "attente"
		_alone = 0.0
		ui.lead = lead
		ui.waiting = true
		_crew()
	await main.voile.open(0.5)
	if not wait and step == "entree":
		_play()


func _tune() -> void:
	## Le morceau se prépare : on voit son titre, et l'on entend la piste de chacun.
	if is_instance_valid(concert):
		concert.queue_free()
	concert = Concert.new()
	add_child(concert)
	concert.setup(song, part, hard, float(mine().get("retard", 0.0)))
	ui.follow(concert)
	concert.ended.connect(_over, CONNECT_ONE_SHOT)
	concert.touched.connect(_on_touched)


func _start() -> void:
	if step == "attente" and lead:
		_play()


func _play() -> void:
	step = "jeu"
	_with = mates().filter(func(m: Dictionary) -> bool: return lead and m.code == REJOINT or m.id == _boss or m.code == REJOINT)
	ui.waiting = false
	_pace(float(concert.song.bpm) / 100.0)
	concert.go()


func _pace(k: float) -> void:
	main.player.avatar.play_loop(Musicien.JEU[part][0], 0.25, k)
	main.player.emote_loop = Musicien.JEU[part][0]
	main.player.emote_pace = k
	for p: String in _band:
		(_band[p][0] as HabitantRig).play_loop(Musicien.JEU[p][0], 0.25, k)


func _fill() -> void:
	## Les habitants prennent les instruments restés libres. Ceux qui flânaient sur la scène descendent le temps du morceau.
	var gone: Array = [part] + taken()
	for p: String in _band.keys():
		if p in gone:
			_band[p][0].queue_free()
			_band.erase(p)
	var used: Array = _band.values().map(func(b: Array) -> String: return b[1])
	for p: String in Musicien.PISTES:
		if p in gone or _band.has(p):
			continue
		var w := _who(p, used)
		used.append(w)
		var r := HabitantRig.new()
		main.world.add_child(r)
		r.build(Db.habitants[w])
		var at: Vector2 = PLACES[p][0]
		r.global_position = Vector3(at.x, main.walk.height(at.x, at.y), at.y)
		r.rotation.y = atan2(PLACES[p][1].x, PLACES[p][1].y)
		r.set_expression("rieur" if absi(hash(w)) % 2 == 0 else "content", 600.0)
		Musicien.play(r, p, 0.5)
		_band[p] = [r, w]
	for w: String in main.folk.all:
		var v: Villager = main.folk.all[w]
		if v.visible and (w in used or ZONE.has_point(v.pos2())) and v not in _hidden:
			_hidden.append(v)
	for v in _hidden:
		if is_instance_valid(v):
			v.visible = false


func _crew() -> void:
	## Qui joue avec moi, dit sous la scène pendant l'attente.
	var names := mates().map(func(m: Dictionary) -> String: return "%s (%s)" % [m.nom, String(Musicien.NOMS.get(m.instrument, "?")).to_lower()])
	ui.crew = ", ".join(names) if names.size() > 0 else "Personne pour l'instant. Les habitants jouent en attendant tes amis."


# --- pendant le morceau -----------------------------------------------------------------------------------------------------------------

func _eye(delta: float) -> Array:
	_t += delta
	var a := sin(_t * 0.21) * 0.13
	return [Vector3(sin(a) * 9.4, _y + 3.5 + 0.12 * sin(_t * 0.33), -20.6 + cos(a) * 9.4), Vector3(0, _y + 0.05, -20.7), 43.0]


func _process(delta: float) -> void:
	if step == "":
		return
	for v in _hidden:
		if is_instance_valid(v):
			v.visible = false
	_slow -= delta
	_note -= delta
	if _note <= 0.0:
		_note = randf_range(0.7, 1.5)
		main.fx.burst("note", Vector3(randf_range(-3.6, 3.6), _y + randf_range(2.0, 3.0), -19.8), 2)
	if _slow > 0.0:
		return
	_slow = 0.3
	if step == "attente":
		_fill()
		_crew()
		_listen(0.3)


func _listen(delta: float) -> void:
	## Celui qui attend regarde ce que fait le meneur : changer de morceau, donner le départ, ou s'en aller.
	var l := mates()
	var heads := l.filter(func(m: Dictionary) -> bool: return m.code in [1, 2, 3])
	if lead:
		# deux meneurs en même temps : le premier arrivé en ville garde la main
		if heads.any(func(m: Dictionary) -> bool: return m.id < main.share.me):
			lead = false
			_boss = heads[0].id
	else:
		if heads.size() > 0:
			_alone = 0.0
			_boss = heads[0].id
			_take_song(heads[0].code - 1)
		else:
			var on := l.filter(func(m: Dictionary) -> bool: return m.id == _boss and m.code in [4, 5, 6])
			if on.size() > 0:
				_take_song(on[0].code - 4)
				ui.lead = lead
				_play()
				return
			_alone += delta
			if _alone > 1.5 and not l.any(func(m: Dictionary) -> bool: return m.code in [4, 5, 6] or m.code == REJOINT and m.id < main.share.me):
				lead = true              # le meneur est parti : à moi de donner le départ
	if ui.lead != lead:
		ui.lead = lead
		ui.waiting = true


func _take_song(k: int) -> void:
	var s: String = Concert.songs()[clampi(k, 0, Concert.songs().size() - 1)].id
	if s != song:
		song = s
		_tune()


func _on_touched(_lane: int, how: int) -> void:
	if how == 2 and concert.combo % 10 == 0:
		var at: Vector2 = PLACES[part][0]
		main.fx.burst("etoile", Vector3(at.x, _y + 2.1, at.y), 10)
		main.player.avatar.set_expression("rieur", 2.0)


func _ask_quit() -> void:
	if _asked:
		return
	if step == "attente":
		_leave()
		return
	if step != "jeu":
		return
	_asked = true
	concert.hold(true)
	var q := Question.new("Quitter la scène ?", "Ce morceau ne comptera pas. Tu pourras le rejouer quand tu veux.", "Descendre", "Continuer")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main.layer.add_child(q)
	main.panel = q
	await q.closed
	main.panel = null
	_asked = false
	if step != "jeu":
		return
	if said.ok:
		_leave()
	else:
		concert.hold(false)


# --- la fin ---------------------------------------------------------------------------------------------------------------------------

func _over() -> void:
	if step != "jeu":
		return
	step = "fin"
	mine()["retard"] = snappedf(concert.lag(), 0.001)
	var g := _score()
	ui.big("Bravo !", 1.8)
	Son.play("bravo", -2.0)
	main.player.emote_loop = ""
	for r: CharacterRig in [main.player.avatar] + _band.values().map(func(b: Array) -> CharacterRig: return b[0]):
		r.hold_tool("")
		r.play_loop("idle", 0.2)
		r.play_action("happy")
		r.set_expression("rieur", 6.0)
	for k in 3:
		main.fx.burst(["etoile", "petale", "coeur"][k], Vector3([-2.4, 2.4, 0.0][k], _y + 2.7, -19.2), 16)
		await main._wait(0.35)
		if step != "fin":
			return
	await main._wait(0.8)
	if step != "fin":
		return
	ui.visible = false
	var p := ConcertPanel.new(g)
	var next := {"encore": false}
	p.again.connect(func() -> void: next.encore = true)
	main.layer.add_child(p)
	main.panel = p
	await p.closed
	main.panel = null
	if step != "fin":
		return
	main.save()
	if next.encore:
		await _again()
	else:
		await _leave()


func _again() -> void:
	## On garde sa place. Seul, on repart tout de suite ; à plusieurs, on attend que chacun soit prêt.
	Musicien.play(main.player.avatar, part, 0.5)
	main.player.emote_loop = Musicien.JEU[part][0]
	main.player.emote_pace = 0.5
	for p: String in _band:
		Musicien.play(_band[p][0], p, 0.5)
	var others := mates()
	ui.visible = true
	_tune()
	if others.is_empty():
		step = "entree"
		_play()
		return
	var led := leader()
	lead = led.is_empty()
	_boss = int(led.get("id", -1))
	_alone = 0.0
	step = "attente"
	ui.lead = lead
	ui.waiting = true
	_fill()
	_crew()


func _score() -> Dictionary:
	## Ce que rapporte le morceau. Même raté, il rapporte un peu : on a joué.
	var m := mine()
	var s := concert.score()
	var n := Concert.stars_for(s)
	var key := "%s:%s" % [song, part]
	var had := int(m.etoiles.get(key, 0))
	m.etoiles[key] = maxi(had, n)
	m.joues = int(m.joues) + 1
	if m.jour != Plaisirs.today():
		m.jour = Plaisirs.today()
		m.n = 0
	m.n = int(m.n) + 1
	var pay := float(PAIE[n]) * float(DUR[hard - 1])
	var l := [["note", "%d parfait%s, %d bien, %d manquée%s" % [concert.perfect, "s" if concert.perfect > 1 else "", concert.good, concert.gone, "s" if concert.gone > 1 else ""]]]
	if concert.top >= 10:
		l.append(["eclat", "%d notes à la suite" % concert.top])
	if _with.size() > 0:
		pay *= 1.0 + 0.25 * mini(_with.size(), 2)
		l.append(["amis", "Avec %s : un quart de plus" % _with[0].nom if _with.size() == 1 else "À %d sur scène : moitié plus" % (_with.size() + 1)])
		Jeu.stat("concerts_amis")
	if int(m.n) > PLEINS:
		pay *= 0.35
		l.append(["chrono", "Déjà %d concerts aujourd'hui : on joue pour le plaisir" % PLEINS])
	var coins := roundi(pay)
	Jeu.earn(coins)
	Jeu.stat("concerts")
	if n >= 2:
		Jeu.stat("beaux_concerts")
	if part not in m.instruments:
		m.instruments.append(part)
		Jeu.stat("instruments_scene")
	if n > had:
		Jeu.stat("etoiles_scene", n - had)
		l.append(["etoile", "%d étoile%s de scène sur %d" % [total(), "s" if total() > 1 else "", Concert.songs().size() * Musicien.PISTES.size() * 3]])
	var gold := Plaisirs.win(n)
	if gold > 0:
		l.append(["etoile", "%d étoile%s d'or pour le Palais des Jeux" % [gold, "s" if gold > 1 else ""]])
	while int(m.cadeaux) < CADEAUX.size() and total() >= int(CADEAUX[int(m.cadeaux)][0]):
		var id: String = CADEAUX[int(m.cadeaux)][1]
		m.cadeaux = int(m.cadeaux) + 1
		Jeu.add_item(id, 1, true)
		l.append(["cadeau", "Cadeau du groupe : %s" % Db.items[id].nom])
	Jeu.gain(Jeu.share(0.003 + 0.003 * n, 2))
	return {"nom": concert.song.nom, "instrument": part, "etoiles": n, "record": n > had and had > 0, "part": s, "piecettes": coins, "lignes": l}


func _leave() -> void:
	if step in ["", "sortie"]:
		return
	step = "sortie"
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.4)
	if step != "sortie":
		return
	_clear()
	main.player.teleport(FRONT, Vector2(0, -1))
	main.cam.snap()
	main._busy = false
	main.save()
	await main.voile.open(0.45)
	main._start_controls()
	main.refresh_action()


func _clear() -> void:
	## Range tout : la musique, les habitants, la caméra.
	step = ""
	main.cam.pilot = Callable()
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	if is_instance_valid(concert):
		concert.stop()
		concert.queue_free()
	concert = null
	for p: String in _band:
		if is_instance_valid(_band[p][0]):
			_band[p][0].queue_free()
	_band.clear()
	for v in _hidden:
		if is_instance_valid(v):
			v.visible = true
	_hidden.clear()
	_with.clear()
	_boss = -1
	main.player.emote_loop = ""
	main.player.avatar.hold_tool("")
	main.player.avatar.play_loop("idle", 0.2)
	main.player.locked = false
	main.fun.shine(false)
	main.hud.set_visible_hud(true)
