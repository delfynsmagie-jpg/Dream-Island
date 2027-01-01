class_name Recre
extends Parties
## La récré de Belle-Étoile : un kiosque coiffé d'une casquette, sur la place, où l'on choisit un jeu.
## Cache-cache dans le parc (chercher ou se cacher), bataille des couleurs et fanions sur la place, « 1, 2, 3, soleil » sur l'avenue, grand quiz
## sur l'esplanade, concours de pêche au bout du quai, et la parade des chars. Des habitants complètent toujours les parties.
## À plusieurs, l'un ouvre la partie, les autres le rejoignent au kiosque. Celui qui l'ouvre la mène ; la ville passe ses messages.

const KIOSQUE := Vector2(-11.0, 14.9)
const JEUX := {
	"cherche": {"nom": "Cache-cache : je cherche", "icone": "oeil", "dit": "Ils se cachent dans le parc. À toi de tous les trouver.",
		"aide": "Tu fermes les yeux, ils filent se cacher. Regarde dans les buissons, les tonneaux, les cartons, les tas de feuilles et les tentes. Tends l'oreille : ils ont du mal à ne pas rire."},
	"cache": {"nom": "Cache-cache : je me cache", "icone": "tente", "dit": "Un habitant te cherche. Tiens jusqu'au bout sans te faire voir.",
		"aide": "Choisis une cachette avant la fin du compte. La lumière au sol montre ce qu'il regarde. S'il approche, sors et cours ailleurs. Ose ramasser les étoiles d'or quand il a le dos tourné."},
	"soleil": {"nom": "1, 2, 3, soleil", "icone": "soleil", "dit": "Un soleil géant, sur l'avenue. Cours tant qu'il dort, fige-toi quand il regarde.",
		"aide": "Le soleil compte jusqu'à trois, côté lune : cours vers lui. À « Soleil ! », il se retourne : lâche tout et ne bouge plus. S'il te voit bouger, tu recules. Trois manches, et des points pour ceux qui le touchent."},
	"quiz": {"nom": "Le grand quiz", "icone": "question", "dit": "Une question, quatre dalles : cours sur la bonne réponse. Le dernier debout gagne.",
		"aide": "Lis la question, puis cours te placer sur la dalle de ta réponse avant la fin du temps. Tu as trois cœurs : une erreur, un cœur de moins. Sans cœur, on peut encore répondre, pour les points."},
	"couleurs": {"nom": "La bataille des couleurs", "icone": "pinceau", "dit": "Deux équipes, une place à peindre. La couleur qui couvre le plus gagne.",
		"aide": "La place se peint sous tes pieds. Saute pour éclabousser. Renverse le seau quand il apparaît. Dans la peinture des autres, on avance moins vite."},
	"fanions": {"nom": "Les fanions", "icone": "drapeau", "dit": "Prends le fanion d'en face et rapporte-le dans ton camp.",
		"aide": "Chez toi, touche ceux d'en face : ils repartent de leur camp. Chez eux, évite-les : leur cercle est un abri tant que tu n'as pas pris le fanion. Le premier à trois gagne."},
	"peche": {"nom": "Le concours de pêche", "icone": "poisson", "dit": "Cinq minutes au bout du quai. Le plus gros poisson gagne.",
		"aide": "Lance ta ligne dans la mer, et ferre quand le bouchon plonge. La balance mesure chaque prise : seule la plus grosse compte. Les grandes ombres donnent les grands poissons, mais elles tirent plus fort. Ta canne est prêtée."},
	"parade": {"nom": "La parade", "icone": "parade", "dit": "Décore ton char, et fais le tour de la ville sous les confettis.",
		"aide": "Choisis ton char et ce qui le décore : tout est prêté. Il avance tout seul. Quand le public montre une bulle, donne-lui ce qu'il demande : un coup de klaxon, des confettis ou un grand salut. Il t'envoie des cœurs."},
}
## chaque jour, l'heure où tout le monde se retrouve : ce jeu-là compte double. La parade, elle, n'a la sienne que le samedi
const HEURES := {"peche": [16.0, 17.0], "soleil": [17.0, 18.0], "parade": [18.0, 19.0], "quiz": [19.0, 20.0]}
const LARGE := 1.15                  ## demi-largeur et demi-longueur d'un char, avec ce qu'il faut pour un passant
const LONG := 1.75
const SAMEDI := 180.0                ## ce jour-là, à cette heure, les habitants défilent : un cortège toutes les trois minutes
const DUR := ["Facile", "Normal", "Difficile"]
const PAIE := [15, 40, 75, 110]      ## piécettes, selon les étoiles
const FOIS := [1.0, 1.25, 1.5]
const PLEINS := 5                    ## parties payées en entier chaque jour ; ensuite, on joue surtout pour le plaisir
## étoiles en tout -> cadeau
const CADEAUX := [[5, "fanion_soleils"], [12, "fanion_lunes"], [21, "cabane_carton"], [32, "sifflet_or"], [44, "soleil_dormeur"], [58, "tapis_reponses"], [72, "char_parade"]]
const EQUIPIERS := {"cherche": 6, "cache": 6, "couleurs": 8, "fanions": 6, "soleil": 12, "quiz": 12, "peche": 12, "parade": 12}      ## vrais joueurs au plus dans une partie
const CHACUN := ["soleil", "quiz", "peche", "parade"]      ## chacun y joue pour soi
const DIT := 1.4                     ## secondes entre deux annonces d'une partie ouverte

var step := ""                       ## « », attente, entree, jeu, fin
var game: PartieRecre
var room := {}                       ## partie ouverte où j'attends : {g, r, chef, eq, contre}

var _stand: Interactable
var _node: Node3D
var _offer := {}                     ## partie ouverte par un autre : {id, g, r, eq, t}
var _wait_ui: AttenteRecre
var _tell := 0.0
var _silent := 0.0
var _hidden: Array[Villager] = []
var _hush := 0.0
var _used: Array = []
var _said_offer := {}
var _invite: InviteRecre
var _look := 3.0                     ## le samedi soir, on guette la parade


# --- ce que l'on a déjà fait ---------------------------------------------------------------------------------------------------------------

static func mine() -> Dictionary:
	return Ville.store().get_or_add("recre", {"etoiles": {}, "jour": "", "n": 0, "faits": 0, "cadeaux": 0})


static func stars(g: String, r: int) -> int:
	return int(mine().etoiles.get("%s:%d" % [g, r], 0))


static func total() -> int:
	return mine().etoiles.values().reduce(func(a: int, b: Variant) -> int: return a + int(b), 0)


static func most() -> int:
	## Toutes les étoiles du kiosque.
	return JEUX.size() * DUR.size() * 3


static func rush(g: String) -> bool:
	## Est-ce l'heure de ce jeu-là ? Alors, tout y compte double.
	if not HEURES.has(g) or g == "parade" and Clock.weekday() != 6:
		return false
	return Clock.hour >= float(HEURES[g][0]) and Clock.hour < float(HEURES[g][1])


static func open_to_me() -> bool:
	return Jeu.open("recre") or Jeu.loose()


func playing() -> bool:
	return step == "jeu"


# --- le kiosque -----------------------------------------------------------------------------------------------------------------------------

func clear() -> void:
	_stop_watching()
	if step != "":
		_clear()
	if _stand:
		main.inter.remove(_stand)
	_stand = null
	if is_instance_valid(_node):
		_node.queue_free()               # sans cela, le kiosque de la ville restait planté sur l'île du joueur au retour
	_node = null
	_offer = {}
	_drop_invite()


func load_world() -> void:
	if not Jeu.in_town():
		return
	_node = Node3D.new()
	_node.name = "Kiosque"
	main.world.add_child(_node)
	_node.position = Vector3(KIOSQUE.x, main.data.height(KIOSQUE.x, KIOSQUE.y), KIOSQUE.y)
	_node.rotation.y = deg_to_rad(22.0)
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("recre", "kiosque")
	m.material_override = Modeles.objet({"lueur_jour": 0.4})
	m.layers = 1 | 4
	m.visibility_range_end = 75.0
	_node.add_child(m)
	_node.add_child(Enseigne.make("recre"))      # sans elle, on ne devinait pas que le cache-cache était là
	main.walk.add_circle(KIOSQUE.x, KIOSQUE.y, 1.32)
	var side := _node.transform * Vector3(-1.62, 0, 0.62)
	main.walk.add_circle(side.x, side.z, 0.40)
	side = _node.transform * Vector3(1.42, 0, 0.42)
	main.walk.add_circle(side.x, side.z, 0.36)
	# au comptoir, et devant les passants : quand un habitant flânait là, le bouton disait « Parler », et l'on ne pouvait plus jouer
	var c := (door() - KIOSQUE) * 0.62
	_stand = Interactable.make("recre", _node.position + Vector3(c.x, 0.8, c.y), 2.1, "Jouer à la récré", "jeu", {}, 3)
	_stand.stand = door()
	main.inter.add(_stand)


static func door() -> Vector2:
	## Devant le comptoir.
	return KIOSQUE + Vector2(sin(deg_to_rad(22.0)), cos(deg_to_rad(22.0))) * 2.15


func act(i: Interactable) -> bool:
	if i.kind == "cachette":
		if game is CacheCache:
			(game as CacheCache).use(i)
		return true
	if i.kind != "recre":
		return false
	if not open_to_me():
		Son.play("refus", -8.0)
		main.hud.toast("Au niveau %d, tu pourras jouer à la récré" % int(Db.cles.recre), Style.icon("jeu"))
		return true
	open()
	return true


func _spread(from: int, g: String) -> void:
	## Quelqu'un cherche des joueurs : tous ceux qui sont en ville l'apprennent, et peuvent le rejoindre d'où ils sont.
	Son.play("message", -7.0)
	if not _free():
		_said_offer[from] = Time.get_ticks_msec() + 25000      # occupé : on le redira tout à l'heure
		main.hud.toast("%s ouvre une partie au kiosque : %s" % [_name(from), JEUX[g].nom], Style.icon("jeu"))
		return
	_said_offer[from] = Time.get_ticks_msec() + 90000
	_drop_invite()
	_invite = InviteRecre.new(_name(from), "%s, %s" % [JEUX[g].nom, String(DUR[_offer.r]).to_lower()], JEUX[g].icone)
	_invite.answered.connect(func(yes: bool) -> void:
		_drop_invite()
		if yes:
			_join())
	main.layer.add_child(_invite)
	main.layer.move_child(_invite, main.hud.get_index() + 1)


func _free() -> bool:
	## Rien d'autre en cours : on peut lui montrer une invitation.
	return step == "" and main.mode == Main.Mode.JEU and main.panel == null and not main._busy and not main.inside and main.band.step == "" and main.jobs.step == ""


func _drop_invite() -> void:
	if is_instance_valid(_invite):
		_invite.queue_free()
	_invite = null


func join_soon() -> void:
	## Depuis le panneau des jeux : on le referme, puis on rejoint.
	await get_tree().process_frame
	if step == "" and not main._busy:
		_join()


func offer() -> Dictionary:
	## La partie qu'un autre joueur a ouverte, si l'on peut encore la rejoindre.
	return _offer if not _offer.is_empty() and (_offer.eq as Array).size() < int(EQUIPIERS[_offer.g]) else {}


func open() -> void:
	if step != "" or main._busy:
		return
	Son.play("ui_ouvrir", -5.0)
	var p := RecrePanel.new(self)
	var pick := {}
	p.chosen.connect(func(g: String, r: int, how: String, against: bool) -> void: pick.merge({"g": g, "r": r, "h": how, "c": against}))
	main._open_panel(p)
	await p.closed
	if pick.is_empty():
		return
	await get_tree().process_frame
	match pick.h:
		"seul":
			await begin(pick.g, pick.r)
		"ouvrir":
			_open_room(pick.g, pick.r, pick.c)
		"rejoindre":
			_join()


# --- attendre ses amis -----------------------------------------------------------------------------------------------------------------------

func _open_room(g: String, r: int, against: bool) -> void:
	step = "attente"
	room = {"g": g, "r": r, "chef": me(), "eq": [me()], "contre": against}
	_show_wait()


func _join() -> void:
	_drop_invite()
	var o := offer()
	if o.is_empty():
		main.hud.toast("Cette partie vient de commencer sans toi", Style.icon("amis"))
		return
	step = "attente"
	room = {"g": o.g, "r": o.r, "chef": o.id, "eq": o.eq, "contre": false}
	_silent = 0.0
	_show_wait()


func _twin(from: int) -> void:
	## Deux amis ont ouvert une partie en même temps : le dernier arrivé en ville rejoint le premier, sinon chacun attendrait l'autre.
	var o := offer()
	if o.is_empty() or int(o.id) != from:
		return
	var since: int = room.get_or_add("deux", Time.get_ticks_msec())
	if from < me() or Time.get_ticks_msec() - since > 5000:
		tell({"e": "part"})
		_end_wait()
		_join()
		main.hud.toast("%s avait ouvert une partie : vous voilà ensemble" % _name(from), Style.icon("amis"))


func _show_wait() -> void:
	_tell = 0.0
	if _wait_ui == null:
		_wait_ui = AttenteRecre.new()
		_wait_ui.leave.connect(_leave_room)
		_wait_ui.start.connect(_start_room)
		main.layer.add_child(_wait_ui)
		main.layer.move_child(_wait_ui, main.hud.get_index() + 1)
	_wait_ui.show_room(room, room.chef == me(), room.eq.map(_name))


func _name(id: int) -> String:
	return Jeu.state.name if id == me() else String(main.share.friends.get(id, {}).get("nom", "?"))


func _leave_room() -> void:
	if step != "attente":
		return
	tell({"e": "part"})
	_end_wait()


func _end_wait() -> void:
	step = ""
	room = {}
	if _wait_ui:
		_wait_ui.queue_free()
	_wait_ui = null


func _start_room() -> void:
	if step != "attente" or room.chef != me() or main._busy or main.mode != Main.Mode.JEU:
		return
	await begin(room.g, room.r, room.eq, room.contre)


func _wait_turn(delta: float) -> void:
	_tell -= delta
	if main.inside or not Jeu.in_town() or main.share.role == "":
		_end_wait()
		return
	if room.chef == me():
		if _tell <= 0.0:
			_tell = DIT
			tell({"e": "ouvert", "g": room.g, "r": room.r, "eq": room.eq})
	else:
		_silent += delta
		if _tell <= 0.0:
			_tell = DIT
			tell({"e": "viens", "a": room.chef, "char": Char.mine()} if room.g == "parade" else {"e": "viens", "a": room.chef})
		if _silent > 6.0:
			main.hud.toast("La partie n'est plus ouverte", Style.icon("amis"))
			_end_wait()


# --- jouer -------------------------------------------------------------------------------------------------------------------------------------

func begin(g: String, r: int, eq: Array = [], against := false) -> void:
	## Prépare la partie, la dit à ceux qui sont là, et l'on y va.
	if step not in ["", "attente"] or main._busy or not Jeu.in_town() or main.inside or not JEUX.has(g):
		return
	if eq.is_empty():
		eq = [me()]
	eq = eq.duplicate()
	var d := {"k": g, "r": r, "eq": eq}
	match g:
		"cherche", "cache":
			var f: Dictionary = CacheCache.RANGS[r]
			d["places"] = CacheCache.draw_places(main, int(f.places))
			var order := range(d.places.size())
			order.shuffle()
			d["ou"] = order
			d["qui"] = players(int(f.copains) + 1)
			d["nb"] = maxi(2, int(f.copains) - (eq.size() - 1))
		"soleil", "quiz", "peche", "parade":
			if g == "parade":
				d["chars"] = (room.get("chars", {}) as Dictionary).duplicate()
				d.chars[me()] = Char.mine()
			d["graine"] = randi() % 1000000
			d["qui"] = players(12)
			if g == "quiz":
				var seen: Array = mine().get_or_add("vues", [])
				d["q"] = GrandQuiz.draw_questions(r, seen)
				mine()["vues"] = (seen + d.q).slice(-GrandQuiz.VUES)
		_:
			var camps := {}
			for k in eq.size():
				camps[eq[k]] = (k % 2) if against else 0
			d["camps"] = camps
			d["qui"] = players(8)
	if eq.size() > 1:
		tell({"e": "pars", "d": d})
	await _run(d)


func _run(d: Dictionary) -> void:
	seat = int(d.eq[0]) if d.eq.size() == 1 else me()
	if _wait_ui:
		_wait_ui.queue_free()
		_wait_ui = null
	room = {}
	step = "entree"
	main.close_windows()
	main.news.clear()
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.stop_path()
	main.hud.stick = Vector2.ZERO
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	if step != "entree":
		return
	if main.inside or not Jeu.in_town():
		_clear()
		return
	if main.player.sitting:
		main._stand_up()
	if main.wheels.riding():
		main.wheels.step_off()
	d["mene"] = d.eq[0] == me()
	_stop_watching()
	var n := _make(d.k)
	game = n
	main.layer.add_child(n)
	main.layer.move_child(n, main.hud.get_index() + 1)
	n.setup(self, d)
	_used = n.townsfolk()
	_quiet()
	var at: Array = _place(n, d)
	main.player.teleport(at[0], at[1])
	main.cam.yaw = 0.0
	main.cam.snap()
	main.inter.only = n.acts
	main.refresh_action()
	main.hud.set_visible_hud(true)
	main.hud.set_bare(true)
	await main.voile.open(0.4)
	for k in [3, 2, 1]:
		if step != "entree":
			return
		n.say(str(k), 0.62, PartieRecre.SOLEIL)
		Son.play("tic", -3.0)
		await main._wait(0.62)
	if step != "entree":
		return
	Son.play("depart", -4.0)
	step = "jeu"
	main._busy = false
	main._start_controls()
	main.refresh_action()
	Son.music("musique_course", 0.6)
	n.go()
	await n.ended
	if step == "jeu":
		await _over(n)


static func _make(g: String) -> PartieRecre:
	match g:
		"cherche", "cache":
			return CacheCache.new()
		"couleurs":
			return Couleurs.new()
		"soleil":
			return UnDeuxTrois.new()
		"quiz":
			return GrandQuiz.new()
		"peche":
			return ConcoursPeche.new()
		"parade":
			return Parade.new()
	return Fanions.new()


func _place(n: PartieRecre, d: Dictionary) -> Array:
	var own := n.my_start()
	if not own.is_empty():
		return own
	var k: int = (d.eq as Array).find(me())
	var p := CacheCache.CAMP + Vector2(0.0, 1.3) + Vector2([0.0, -1.1, 1.1, -2.1, 2.1, 0.0][k % 6], 0.9 if k == 5 else 0.0)
	return [Vector2(main.walk.nearest_free(p)), Vector2(0, -1) if d.k == "cherche" and k == 0 else Vector2(0, 1)]


func _quiet() -> void:
	## Ceux qui jouent ne sont plus en promenade ; ceux qui passaient par là s'écartent le temps du jeu.
	for w: String in main.folk.all:
		var v: Villager = main.folk.all[w]
		if v.visible and v not in _hidden and (w in _used or _in_the_way(v.pos2())):
			_hidden.append(v)
	for v in _hidden:
		if is_instance_valid(v):
			v.visible = false


func _in_the_way(p: Vector2) -> bool:
	return is_instance_valid(game) and game.covers(p)


func _process(delta: float) -> void:
	if main == null:
		return
	if not _offer.is_empty():
		_offer.t = float(_offer.t) - delta
		if float(_offer.t) <= 0.0:
			_offer = {}
	if is_instance_valid(_invite):
		if step != "" or main.inside or offer().is_empty():
			_drop_invite()
		else:
			_invite.visible = main.mode == Main.Mode.JEU and main.panel == null
	if is_instance_valid(_seen):
		_watching(delta)
	else:
		_look -= delta
		if _look <= 0.0:
			_look = 2.0
			_saturday()
	if step == "attente":
		_wait_turn(delta)
	elif step in ["entree", "jeu", "fin"]:
		_hush -= delta
		if _hush <= 0.0:
			_hush = 0.4
			_quiet()
		if step == "jeu" and (main.inside or not Jeu.in_town()):
			_clear()


func ask_quit() -> void:
	## Le bouton « retour », ou la croix : on peut toujours s'arrêter.
	if step != "jeu" or main.panel != null or game == null or not game.running:
		return
	var q := Question.new("Arrêter la partie ?", "Elle ne comptera pas. Tu pourras en refaire une quand tu veux.", "Arrêter", "Continuer")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main._open_panel(q)
	await q.closed
	if said.ok and step == "jeu":
		if game and not game.alone():
			tell({"e": "part"})
		await _home()


# --- la fin -------------------------------------------------------------------------------------------------------------------------------------

func _over(n: PartieRecre) -> void:
	step = "fin"
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.stop_path()
	main.hud.stick = Vector2.ZERO
	main.close_windows()
	var res := n.result()
	Son.play("bravo" if res.gagne else "gong", -3.0)
	main.player.avatar.play_action("happy")
	main.player.avatar.set_expression("rieur" if res.gagne else "content", 5.0)
	for c in n.pals:
		if is_instance_valid(c) and c.visible and n.cheers(c, res):
			c.stop()
			c.hop(0.5)
			c.mood("rieur", 5.0)
	await main._wait(3.0 if n is Couleurs else 1.7)
	if step != "fin":
		return
	var card := _score(n, res)
	var g := n.kind
	var r := n.rank
	var eq := n.crew.duplicate()
	n.visible = false
	var p := ConcertPanel.new(card)
	var next := {"encore": false}
	p.again.connect(func() -> void: next.encore = true)
	main.layer.add_child(p)
	main.panel = p
	await p.closed
	main.panel = null
	main.save()
	if step != "fin":
		return
	if next.encore and eq.size() < 2:
		_clear(false)
		main._busy = false
		main.mode = Main.Mode.JEU
		await begin(g, r)
		return
	await _home()
	if next.encore and step == "" and Jeu.in_town():
		# à plusieurs, on se retrouve au kiosque : le même ouvre, les autres le rejoignent dès qu'il est prêt
		if eq[0] == me():
			_open_room(g, r, false)
		else:
			_said_offer.erase(eq[0])
			await main._wait(1.5)
			if step == "" and not offer().is_empty():
				_join()


func _score(n: PartieRecre, res: Dictionary) -> Dictionary:
	var m := mine()
	var k := int(res.etoiles)
	var key := "%s:%d" % [n.kind, n.rank]
	var had := int(m.etoiles.get(key, 0))
	m.etoiles[key] = maxi(had, k)
	m.faits = int(m.faits) + 1
	if m.jour != Plaisirs.today():
		m.jour = Plaisirs.today()
		m.n = 0
	m.n = int(m.n) + 1
	var pay := float(PAIE[k]) * float(FOIS[n.rank])
	var l: Array = res.lignes
	if not n.alone():
		pay *= 1.25
		l.append(["amis", "Entre amis : un quart de plus"])
		Jeu.stat("recres_amis")
	if rush(n.kind):
		pay *= 2.0
		l.append(["chrono", "C'est l'heure : tout compte double"])
	if int(m.n) > PLEINS:
		pay *= 0.35
		l.append(["chrono", "Déjà %d parties aujourd'hui : on joue pour le plaisir" % PLEINS])
	var coins := roundi(pay)
	Jeu.earn(coins)
	Jeu.stat("recres")
	Jeu.stat("recre_" + n.kind)
	if res.gagne:
		Jeu.stat("recres_gagnees")
		Jeu.stat("gagne_" + n.kind)
	if k > had:
		Jeu.stat("etoiles_recre", k - had)
		l.append(["etoile", "%d étoile%s de récré sur %d" % [total(), "s" if total() > 1 else "", most()]])
	while int(m.cadeaux) < CADEAUX.size() and total() >= int(CADEAUX[int(m.cadeaux)][0]):
		var id: String = CADEAUX[int(m.cadeaux)][1]
		m.cadeaux = int(m.cadeaux) + 1
		Jeu.add_item(id, 1, true)
		l.append(["cadeau", "Cadeau du kiosque : %s" % Db.items[id].nom])
	Jeu.gain(Jeu.share(0.003 + 0.003 * k, 2))
	var out := {"nom": "%s, %s" % [JEUX[n.kind].nom, String(DUR[n.rank]).to_lower()], "etoiles": k, "record": k > had and had > 0, "part": res.part, "piecettes": coins, "lignes": l, "non": "Terminer", "mot": res.mot}
	if res.has("gros"):
		out["gros"] = res.gros
	return out


func _home() -> void:
	## Retour devant le kiosque.
	step = "sortie"
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	if step != "sortie":
		return
	_clear()
	main._busy = true
	main.player.teleport(Vector2(main.walk.nearest_free(door())), Vector2(-0.2, -1))
	main.cam.snap()
	await main.voile.open(0.4)
	main._busy = false
	main._start_controls()
	main.refresh_action()


func _clear(all := true) -> void:
	step = ""
	seat = 0
	room = {}
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null
	if is_instance_valid(game):
		game.queue_free()
		game.get_parent().remove_child(game)      # il range ses objets tout de suite, pas à l'image suivante
	game = null
	main.inter.only = []
	main.cam.pilot = Callable()
	main.player.locked = false
	main.player.sway = 1.0
	main.player.avatar.visible = true
	for v in _hidden:
		if is_instance_valid(v):
			v.visible = true
	_hidden.clear()
	_used = []
	main.hud.set_bare(false)
	if all:
		main.hud.set_visible_hud(true)
		main._busy = false


# --- à plusieurs ----------------------------------------------------------------------------------------------------------------------------------

func tell(d: Dictionary) -> void:
	main.share.recess_say(d)


func hears(from: int, d: Dictionary) -> void:
	## Un mot d'un autre joueur de la ville. Rien n'est cru sur parole : chaque nombre est borné, chaque nom vérifié.
	if d.has("m"):
		main.share.live_hears(from, d)   # cela concerne un donjon, un jeu à deux, ou ce qui vit autour de nous
		return
	if not main.share.friends.has(from) or not Jeu.in_town():
		return
	match Protocole.text(d.get("e"), 12):
		"ouvert":
			var g := Protocole.text(d.get("g"), 12)
			var eq := Protocole.list(d.get("eq"), 12).filter(func(x: Variant) -> bool: return x is int)
			if not JEUX.has(g) or from not in eq:
				return
			_offer = {"id": from, "g": g, "r": Protocole.num(d.get("r"), 0, 2), "eq": eq, "t": DIT * 3.0}
			if step == "attente" and room.chef == from:
				_silent = 0.0
				room.g = g
				room.r = _offer.r
				room.eq = eq
				_show_wait()
			elif step == "attente" and room.chef == me() and room.eq.size() == 1:
				_twin(from)
			elif step == "" and open_to_me() and Time.get_ticks_msec() > int(_said_offer.get(from, 0)):
				_spread(from, g)
		"viens":
			if step == "attente" and room.chef == me() and Protocole.num(d.get("a"), 0, 1 << 30) == me() and from not in room.eq and room.eq.size() < int(EQUIPIERS[room.g]):
				room.eq.append(from)
				if room.g == "parade":
					room.get_or_add("chars", {})[from] = Char.clean(d.get("char"))
				_tell = 0.0
				Son.play("message", -6.0)
				_show_wait()
		"part":
			if from == _seen_of:
				_stop_watching()
			_gone(from)
		"pars":
			_said_offer.erase(from)      # sa partie commence : la prochaine qu'il ouvrira sera une nouvelle invitation
			var o := checked(from, me(), Protocole.dict(d.get("d")))
			if _offer.get("id", 0) == from:
				_offer = {}
			if not o.is_empty() and step == "attente" and room.chef == from and not main._busy:
				_run(o)
			elif step == "attente" and room.chef == from:
				_end_wait()
			elif o.is_empty() and step == "":
				_watch(from, Protocole.dict(d.get("d")))
		_:
			if from == _seen_of and is_instance_valid(_seen):
				_see(d)
			if game and step in ["entree", "jeu", "fin"] and from in game.crew:
				game.hears(from, d)


static func checked(from: int, mine_: int, d: Dictionary) -> Dictionary:
	## La partie qu'annonce celui qui mène, remise au propre. Vide si quelque chose ne va pas.
	var g := Protocole.text(d.get("k"), 12)
	var eq := Protocole.list(d.get("eq"), 12).filter(func(x: Variant) -> bool: return x is int)
	if not JEUX.has(g) or eq.size() < 2 or eq.size() > int(EQUIPIERS[g]) or eq[0] != from or mine_ not in eq:
		return {}
	var who := Protocole.list(d.get("qui"), 12).filter(func(w: Variant) -> bool: return w is String and Citadins.townie(w))
	var o := {"k": g, "r": Protocole.num(d.get("r"), 0, 2), "eq": eq, "qui": who}
	if g in ["cherche", "cache"]:
		var l := []
		for s: Variant in Protocole.list(d.get("places"), 20):
			if s is Array and s.size() == 4:
				var p := Vector2(Protocole.real(s[0], -80, 80), Protocole.real(s[1], -80, 80))
				if CacheCache.PARC.has_point(p):
					l.append([p.x, p.y, Protocole.num(s[2], 0, CacheCache.SORTES.size() - 1), Protocole.real(s[3], -PI, PI)])
		var order := Protocole.list(d.get("ou"), 20).filter(func(x: Variant) -> bool: return x is int and x >= 0 and x < l.size())
		if l.size() < 6 or order.size() != l.size() or who.size() < 3:
			return {}
		o.merge({"places": l, "ou": order, "nb": Protocole.num(d.get("nb"), 1, 8, 2)})
	elif g in CHACUN:
		if who.size() < 12:
			return {}
		o["graine"] = Protocole.num(d.get("graine"), 0, 999999)
		if g == "quiz":
			o["q"] = Protocole.list(d.get("q"), GrandQuiz.TOURS).filter(func(x: Variant) -> bool: return x is int and x >= 0 and x < Db.quiz.size())
			if (o.q as Array).size() != GrandQuiz.TOURS:
				return {}
		elif g == "parade":
			var given := Protocole.dict(d.get("chars"))
			o["chars"] = {}
			for id: int in eq:
				o.chars[id] = Char.clean(given.get(id))
	else:
		var camps := {}
		var given := Protocole.dict(d.get("camps"))
		for id: int in eq:
			camps[id] = Protocole.num(given.get(id), 0, 1)
		if who.size() < 8:
			return {}
		o["camps"] = camps
	return o


func _gone(id: int) -> void:
	_said_offer.erase(id)
	if _offer.get("id", 0) == id:
		_offer = {}
	if step == "attente":
		if room.chef == id:
			main.hud.toast("La partie n'est plus ouverte", Style.icon("amis"))
			_end_wait()
		elif id in room.eq:
			room.eq.erase(id)
			_show_wait()
	elif game and step in ["entree", "jeu"] and id in game.crew:
		var chief: bool = game.crew[0] == id
		var n := _name(id)
		game.left_by(id)
		if chief and not game.boss:
			if step != "jeu" or not relay(game, n):
				main.hud.toast("%s est parti : la partie s'arrête" % n, Style.icon("amis"))
				_home()
		elif step == "jeu":
			game.say("%s est parti" % n, 2.0, Color("#ffe08a"))


# --- regarder passer la parade -----------------------------------------------------------------------------------------------------------------------

var _seen: Defile                    ## un cortège que l'on voit depuis le trottoir
var _seen_of := 0                    ## qui le mène ; 0 : les habitants, le samedi
var _seen_t := 0.0
var _seen_who: Array = []


func _watch(from: int, d: Dictionary) -> void:
	## D'autres joueurs défilent : dans la rue, on voit passer leurs chars.
	if main.inside or not Jeu.in_town() or Protocole.text(d.get("k"), 12) != "parade":
		return
	var eq := Protocole.list(d.get("eq"), 12).filter(func(x: Variant) -> bool: return x is int)
	if eq.size() < 2 or me() in eq:
		return
	var o := checked(from, eq[1], d)
	if o.is_empty():
		return
	var g := RandomNumberGenerator.new()
	g.seed = ("parade:%d" % int(o.graine)).hash()
	var chars := []
	for id: int in eq:
		var a: Variant = main.share.friends.get(id, {}).get("noeud")
		if not a is Ami:
			return
		chars.append({"deco": o.chars[id], "look": (a as Ami).avatar.look.duplicate(true), "id": id})
	for w: String in (o.qui as Array).slice(0, maxi(0, (5 if eq.size() <= 5 else 12) - eq.size())):
		chars.append({"deco": Char.draw(g), "habitant": w})
	_show_parade(from, chars)
	_seen_t = -2.4


func _show_parade(from: int, chars: Array) -> void:
	_stop_watching()
	_seen = Defile.new()
	_seen.setup(main, chars)
	_seen_of = from
	_seen_who = chars
	for c: Dictionary in chars:
		if c.has("id"):
			var a: Variant = main.share.friends.get(c.id, {}).get("noeud")
			if a is Ami:
				(a as Ami).aside = true
	_used = chars.filter(func(c: Dictionary) -> bool: return c.has("habitant")).map(func(c: Dictionary) -> String: return c.habitant)


func _see(d: Dictionary) -> void:
	match Protocole.text(d.get("e"), 12):
		"suite":
			var at := Protocole.real(d.get("t"), 0.0, 400.0)
			_seen_t = at if absf(at - _seen_t) > 0.6 else lerpf(_seen_t, at, 0.2)
		"geste":
			_seen.act_of(Protocole.num(d.get("k"), 0, 11) if d.has("k") else 0, Protocole.num(d.get("g"), 0, 2))
		"fini":
			_seen_t = maxf(_seen_t, Defile.lasts() + Parade.FIN)


func _watching(delta: float) -> void:
	## Le cortège avance ; il s'efface quand il est passé, ou quand on entre quelque part.
	if step != "" or main.inside or not Jeu.in_town():
		_stop_watching()
		return
	_seen_t += delta
	_seen.show_at(clampf(_seen_t, 0.0, Defile.lasts()), delta)
	_make_way(delta)
	_hush -= delta
	if _hush <= 0.0:
		_hush = 0.4
		_quiet()
		if _seen_of == 0 and randf() < 0.5:
			_seen.act_of(randi() % _seen.floats.size(), randi() % 3)
	if _seen_t > Defile.lasts() + Parade.FIN:
		_stop_watching()


func _make_way(delta: float) -> void:
	## Un char arrive sur nous : on s'écarte sur le côté, il ne nous traverse jamais.
	var p := main.player
	if p.locked or p.sitting or p.swimming or not p.visible:
		return
	for f: Char in _seen.floats:
		var d := f.to_local(p.global_position)
		if absf(d.x) > LARGE or d.z > LONG + 0.9 or d.z < -LONG:
			continue
		var side := signf(d.x) if absf(d.x) > 0.05 else 1.0
		var out := f.global_basis.x * side
		var to := main.walk.slide(p.pos2(), Vector2(out.x, out.z) * minf(LARGE - absf(d.x), delta * 3.4), Player.RADIUS)
		p.global_position.x = to.x
		p.global_position.z = to.y
		return


func _stop_watching() -> void:
	if not is_instance_valid(_seen):
		return
	for c: Dictionary in _seen_who:
		if c.has("id"):
			var a: Variant = main.share.friends.get(c.id, {}).get("noeud")
			if a is Ami:
				(a as Ami).aside = false
	_seen.queue_free()
	_seen = null
	_seen_of = 0
	_seen_who = []
	_used = []
	for v in _hidden:
		if is_instance_valid(v):
			v.visible = true
	_hidden.clear()


func _saturday() -> void:
	## Le samedi, de 18 h à 19 h, les habitants sortent leurs chars. Le même cortège, à la même minute, sur tous les téléphones.
	if step != "" or main.inside or not Jeu.in_town() or not rush("parade") or is_instance_valid(_seen) or main.mode != Main.Mode.JEU:
		return
	var s := fmod(Clock.hour * 3600.0, SAMEDI)
	if s > Defile.lasts() - 20.0:
		return
	var g := RandomNumberGenerator.new()
	g.seed = ("samedi:%s:%d" % [Plaisirs.today(), floori(Clock.hour * 3600.0 / SAMEDI)]).hash()
	var l: Array = Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.townie(w) and not Citadins.keeper(w))
	l.sort()
	var chars := []
	for k in 5:
		chars.append({"deco": Char.draw(g), "habitant": l.pop_at(g.randi_range(0, l.size() - 1))})
	_show_parade(0, chars)
	_seen_t = s


func drop(id: int) -> void:
	## Ce joueur a quitté la ville.
	if id == _seen_of and id != 0:
		_stop_watching()
	_gone(id)
	main.defis.drop(id)
	main.flats.drop(id)


func leave() -> void:
	## Plus de liaison.
	main.defis.leave()
	_offer = {}
	_said_offer = {}
	_drop_invite()
	if step == "attente":
		_end_wait()
	elif game and not game.alone() and step in ["entree", "jeu"]:
		if game.boss:
			for id: int in game.crew.duplicate():
				if id != game.crew[0]:
					game.left_by(id)
		else:
			_home()
