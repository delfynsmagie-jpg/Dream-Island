class_name Defis
extends Parties
## Les trois maisons de défis de Belle-Étoile : l'arène Boum, le manoir des Ombres et le Grand Parcours.
## On y joue seul, ou avec les joueurs de la ville : l'un ouvre, les autres le rejoignent d'où ils sont. Celui qui ouvre mène la partie.
## L'arène et le manoir donnent des points, à échanger sur place. Le parcours donne des piécettes.

const JEUX := {
	"parcours": {"lieu": "parcours", "nom": "Le Grand Parcours", "icone": "sauter", "max": 1},
	"boxe1": {"lieu": "arene", "nom": "Un contre un", "icone": "gant", "max": 2},
	"boxe2": {"lieu": "arene", "nom": "Deux contre deux", "icone": "gant", "max": 4},
	"manoir": {"lieu": "manoir", "nom": "Le manoir des Ombres", "icone": "fantome", "max": 3},
	"temple": {"lieu": "temple", "nom": "Le temple englouti", "icone": "bulles", "max": 1},      # au fond des abysses, pas en ville
}
const HOTES := {"parcours": "ressort", "arene": "edredon", "manoir": "chandelle"}
const RANGS := ["Facile", "Normal", "Difficile"]
const NUITS := ["Nuit calme", "Nuit de tempête"]
const MAREES := ["Marée basse", "Grande marée"]
const PLEINS := {"parcours": 5, "arene": 8, "manoir": 4, "temple": 3}      ## parties payées en entier chaque jour ; ensuite, on joue surtout pour le plaisir
const DIT := 1.4
## objet -> points
const PRIX := {
	"arene": [["tapis_ring", 45], ["sac_frappe", 60], ["gong_salon", 85], ["peluche_edredon", 130], ["ceinture_champion", 210], ["gants_or", 320]],
	"manoir": [["tapis_manoir", 60], ["chandelier_ombre", 90], ["coffre_manoir", 140], ["portrait_baron", 190], ["armure_peluche", 260], ["fontaine_coeurs", 380], ["trone_baron", 520]],
}
const RAYONS := {"arene": ["Les prix de l'arène", "points d'arène"], "manoir": ["Les trésors du manoir", "points du manoir"]}

var step := ""                       ## « », attente, entree, jeu, fin, sortie
var game: PartieDefi
var room := {}                       ## partie ouverte où j'attends : {g, r, chef, eq, titre, attend}

var _offer := {}                     ## partie ouverte par un autre : {id, g, r, eq, t}
var _wait_ui: AttenteRecre
var _invite: InviteRecre
var _tell := 0.0
var _silent := 0.0
var _said_offer := {}
var _asked := false
var _met := {}


# --- ce que l'on a déjà fait ---------------------------------------------------------------------------------------------------------------

static func mine() -> Dictionary:
	var m: Dictionary = Ville.store().get_or_add("defis", {})
	m.get_or_add("parcours", {"temps": {}, "finis": 0, "jour": "", "n": 0})
	m.get_or_add("arene", {"pts": 0, "gagnes": 0, "joues": 0, "jour": "", "n": 0})
	m.get_or_add("manoir", {"pts": 0, "vaincus": 0, "visites": 0, "jour": "", "n": 0, "record": 0})
	m.get_or_add("temple", {"vaincus": 0, "visites": 0, "jour": "", "n": 0})
	return m


static func today(house: String) -> int:
	## La combientième partie de la journée dans cette maison ; la compte.
	var m: Dictionary = mine()[house]
	if m.jour != Plaisirs.today():
		m.jour = Plaisirs.today()
		m.n = 0
	m.n = int(m.n) + 1
	return int(m.n)


func playing() -> bool:
	return step == "jeu"


func house() -> String:
	return place().lieu if place() is LieuDefi else ""


func friends_here() -> bool:
	return main.share.role != "" and main.share.friends.size() > 0 and Jeu.in_town()


# --- à l'accueil -----------------------------------------------------------------------------------------------------------------------------

static func title(h: String) -> String:
	return Db.batiments[h].nom if Db.batiments.has(h) else LieuSpecial.NOMS[h]


func room_ready(r: Interieur) -> void:
	if r is LieuTemple:
		if not Jeu.flag("temple_vu"):
			Jeu.set_flag("temple_vu")
			main.news.push("Le temple englouti", Style.icon("descendre"), [[Style.icon("bulles"), "Ici, on respire. Prends ton temps."], [Style.icon("porte"), "Ouvre la grande porte pour entrer dans le donjon."]], Style.CIEL)
	elif r is LieuDefi and not _met.has(r.lieu):
		_met[r.lieu] = true
		main.news.push(Db.batiments[r.lieu].nom, Style.icon(Db.batiments[r.lieu].icone), [[Style.icon("parler"), "Parle à %s, au comptoir, pour jouer" % Db.hotes[HOTES[r.lieu]].nom]], Style.CORAIL)


func room_left() -> void:
	if step == "attente":
		_leave_room()
	elif step != "":
		_clear()


func act(i: Interactable) -> bool:
	var h := house()
	if h == "" or step != "" and step != "attente":
		return false
	match i.kind:
		"hote":
			_talk(h)
		"etagere":
			open_shop(h)
		"panneau_chrono", "porte_temple":
			choose(h)
		"mosaique":
			_mosaic()
		_:
			return false
	return true


func _talk(h: String) -> void:
	if step == "attente":
		main.hud.toast("Ta partie est ouverte : on attend les autres joueurs", Style.icon("amis"))
		return
	var who: String = HOTES[h]
	var first: bool = int(mine()[h].get("vus", 0)) == 0
	mine()[h]["vus"] = 1
	var hello: Array = {
		"parcours": ["Boing ! Ressort, professeur de sauts. Tout est en mousse ici, même les murs, même mon petit déjeuner." if first else "Boing ! Te revoilà. La mousse a gardé la forme de tes fesses.", "On part ?"],
		"arene": ["Bienvenue à l'arène Boum ! Moi, c'est Édredon, l'arbitre. Les gants sont en mousse : on tombe assis, jamais mal." if first else "Ah, mon champion ! Tu as %d points d'arène." % int(mine().arene.pts), "On enfile les gants ?"],
		"manoir": ["Bonsoir. Dame Chandelle, gouvernante. Le Baron Courant-d'Air a encore invité ses ombres, et elles ne s'essuient pas les pieds." if first else "Bonsoir. Tu as %d points du manoir. Les ombres, elles, ont recommencé." % int(mine().manoir.pts), "Veux-tu les chasser jusqu'à la dernière porte ?"],
	}[h]
	var l := ["Jouer", "Comment ça marche ?", "Pas maintenant"] if h == "parcours" else ["Jouer", "Les récompenses", "Comment ça marche ?", "Pas maintenant"]
	var pick := await ask(who, hello, l)
	if pick < 0 or place() == null:
		return
	match l[pick]:
		"Jouer":
			choose(h)
		"Les récompenses":
			open_shop(h)
		"Comment ça marche ?":
			await ask(who, {
				"parcours": ["Cours, et touche « Saute ! » au bord de chaque bloc. Un bloc qui tremble va tomber : n'y reste pas.", "Saute par-dessus les boudins qui tournent. Passe quand le gros coussin s'éloigne.", "Si tu tombes, la mousse te renvoie au dernier drapeau. Au bout, sonne la cloche : tu gagnes des piécettes."],
				"arene": ["Approche-toi et touche le gros gant : ça part tout seul dans la bonne direction. Au troisième coup de suite, il s'envole !", "Saute au bon moment et tu évites le coup. Quand l'étoile est pleine, touche-la : c'est le Grand Boum.", "Plus de cœurs, et l'on s'assoit. La première équipe à deux manches gagne, et reçoit le plus de points."],
				"manoir": ["Garde le doigt sur l'étoile : ta baguette vise toute seule. Vide la salle, et la porte s'ouvre.", "Saute par-dessus les cercles rouges et les boules. La fontaine au milieu du chemin rend tous les cœurs.", "Au bout, le Baron. À deux ou à trois, il est plus coriace, mais il lâche bien plus de points, et vous partagez."],
			}[h], ["Compris !"])


func _mosaic() -> void:
	## La vieille mosaïque du vestibule raconte comment l'on joue.
	main._narrate(["Mille petits carreaux racontent une histoire. Un poulpe couronné, un roi très frileux, et une grande coquille.",
		"« Garde le doigt sur l'étoile : ta baguette vise toute seule. Vide la salle, et la coquille s'ouvre. »",
		"« Saute par-dessus les cercles rouges, les bulles et les geysers. La fontaine rend tous les cœurs. »",
		"« Trois chutes, et la grande porte se referme. Il faut alors tout reprendre depuis la première salle. »",
		"« Au bout dort le Roi Bernard. Réveille-le poliment : il laisse son coffre à qui le bat. »"])


func choose(h: String) -> void:
	## Le panneau où l'on choisit son défi.
	if step != "" or main._busy or main.panel != null:
		return
	var p: DefiPanel
	var games := []
	match h:
		"parcours":
			var l := []
			for k in 3:
				var a := CourseMousse.aims(k)
				var b := CourseMousse.best(k)
				l.append([LieuParcours.NOMS_NIVEAU[k], ["Pour s'échauffer. Le chemin est large.", "Des coussins, un tapis et du vent.", "Tout va vite, et tout est petit."][k], "sauter", [Style.MENTHE, Style.CIEL, Style.CORAIL][k],
					"Jusqu'à %d piécettes. Trois étoiles : moins de %d s. %s" % [roundi(CourseMousse.PAIE[k] * 1.5), int(a[0]), "Ton meilleur temps : %s" % CourseMousse.clock_text(b) if b > 0.0 else "Première arrivée : un bonus."]])
				games.append("parcours")
			p = DefiPanel.new(Db.batiments[h].nom, l)
			p.solo = "Courir !"
			p.pick = clampi(mine().parcours.temps.size(), 0, 2)
		"arene":
			p = DefiPanel.new(Db.batiments[h].nom, [["Un contre un", "Toi, un adversaire, et tout le public.", "gant", Style.CORAIL, "Seul, tu affrontes un habitant. À plusieurs, un vrai joueur de la ville."], ["Deux contre deux", "En équipe, dos à dos ou coude à coude.", "amis", Style.CIEL, "Des habitants complètent les équipes. Avec tes amis, c'est encore mieux."]], RANGS)
			games = ["boxe1", "boxe2"]
		"manoir":
			p = DefiPanel.new(Db.batiments[h].nom, [["Nuit calme", "Cinq salles, puis le Baron.", "fantome", Style.LAVANDE, "À deux ou à trois, les ombres sont plus nombreuses et plus coriaces, et les points se partagent."], ["Nuit de tempête", "Les mêmes, mais très énervés.", "eclat", Style.CORAIL, "Presque deux fois plus de points. Il vaut mieux connaître le chemin."]])
			games = ["manoir", "manoir"]
		"temple":
			var first := Abysses.first_time()
			p = DefiPanel.new("Le temple englouti", [["Marée basse", "Cinq salles, puis le Roi Bernard. Trois chutes, et l'on recommence.", "bulles", Style.CIEL, "Au bout : un grand coffre%s." % (" et une surprise qui dort dedans" if first else ", avec %d piécettes" % Abysses.CHESTS[0])],
				["Grande marée", "Des gardiens plus nombreux et plus coriaces.", "eclat", Style.LAVANDE, "Au bout : le grand coffre, bien plus rempli."]])
			p.solo = "Entrer"
			games = ["temple", "temple"]
	var o := offer()
	if h not in ["parcours", "temple"]:
		if not o.is_empty() and JEUX[o.g].lieu == h:
			p.many = "Rejoindre %s" % _name(o.id)
		elif friends_here():
			p.many = "Jouer à plusieurs"
		else:
			p.why = "Pour jouer à plusieurs, il faut un autre joueur en ville en ce moment."
	var got := {}
	p.chosen.connect(func(k: int, r: int, how: String) -> void: got.merge({"k": k, "r": r, "h": how}))
	main._open_panel(p)
	await p.closed
	if got.is_empty() or place() == null:
		return
	await get_tree().process_frame
	var g: String = games[got.k]
	var r: int = got.k if h != "arene" else got.r
	match got.h:
		"seul":
			await begin(g, r)
		"ouvrir":
			_open_room(g, r)
		"rejoindre":
			_join()


func open_shop(h: String) -> void:
	if not PRIX.has(h) or main.panel != null or main._busy:
		return
	var m: Dictionary = mine()[h]
	var p := PointsPanel.new(RAYONS[h][0], PRIX[h], RAYONS[h][1], "etoile")
	p.word = "Payé en %s" % RAYONS[h][1]
	p.purse = func() -> int: return int(m.pts)
	p.pay = func(n: int) -> bool:
		if int(m.pts) < n:
			return false
		m.pts = int(m.pts) - n
		return true
	p.bought.connect(func(_id: String) -> void:
		Jeu.stat("achats_defis")
		main.save())
	main._open_panel(p)


# --- attendre les autres --------------------------------------------------------------------------------------------------------------------------

func offer() -> Dictionary:
	## La partie qu'un autre joueur a ouverte, si l'on peut encore la rejoindre.
	return _offer if not _offer.is_empty() and (_offer.eq as Array).size() < int(JEUX[_offer.g].max) else {}


func _titled(d: Dictionary) -> Dictionary:
	d["titre"] = JEUX[d.g].nom if d.g != "manoir" else "Le manoir, %s" % NUITS[clampi(d.r, 0, 1)].to_lower()
	d["attend"] = "Les joueurs de la ville sont prévenus. Tu peux partir quand tu veux%s." % (" : des habitants complètent" if d.g != "manoir" else "")
	return d


func _open_room(g: String, r: int) -> void:
	step = "attente"
	room = _titled({"g": g, "r": r, "chef": me(), "eq": [me()]})
	_show_wait()


func join_soon() -> void:
	## Depuis le panneau des jeux : on le referme, puis on rejoint.
	await get_tree().process_frame
	if step == "" and not main._busy:
		_join()


func _join() -> void:
	_drop_invite()
	var o := offer()
	if o.is_empty():
		main.hud.toast("Cette partie vient de commencer sans toi", Style.icon("amis"))
		return
	var where: String = JEUX[o.g].lieu
	if house() != where:
		await main._go_in(where)
		await main._wait(0.2)
		if house() != where or offer().is_empty() or step != "":
			return
		o = offer()
	step = "attente"
	room = _titled({"g": o.g, "r": o.r, "chef": o.id, "eq": o.eq})
	_silent = 0.0
	_show_wait()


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
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null


func _start_room() -> void:
	if step != "attente" or room.chef != me() or main._busy or main.mode != Main.Mode.JEU:
		return
	await begin(room.g, room.r, room.eq)


func _wait_turn(delta: float) -> void:
	_tell -= delta
	if house() != JEUX[room.g].lieu or main.share.role == "":
		_leave_room()
		return
	if room.chef == me():
		if _tell <= 0.0:
			_tell = DIT
			tell({"e": "ouvert", "g": room.g, "r": room.r, "eq": room.eq})
		return
	_silent += delta
	if _tell <= 0.0:
		_tell = DIT
		tell({"e": "viens", "a": room.chef})
	if _silent > 6.0:
		main.hud.toast("La partie n'est plus ouverte", Style.icon("amis"))
		_end_wait()


func _spread(from: int, g: String) -> void:
	## Quelqu'un cherche des joueurs : tous ceux qui sont en ville l'apprennent.
	Son.play("message", -7.0)
	var what: String = "%s, à l'arène" % JEUX[g].nom if g != "manoir" else JEUX[g].nom
	if not _free():
		_said_offer[from] = Time.get_ticks_msec() + 25000
		main.hud.toast("%s cherche des joueurs : %s" % [_name(from), what], Style.icon(JEUX[g].icone))
		return
	_said_offer[from] = Time.get_ticks_msec() + 90000
	_drop_invite()
	_invite = InviteRecre.new(_name(from), what, JEUX[g].icone)
	_invite.answered.connect(func(yes: bool) -> void:
		_drop_invite()
		if yes:
			_join())
	main.layer.add_child(_invite)
	main.layer.move_child(_invite, main.hud.get_index() + 1)


func _free() -> bool:
	return step == "" and main.recess.step == "" and main.mode == Main.Mode.JEU and main.panel == null and not main._busy and (not main.inside or house() != "") and main.band.step == "" and main.jobs.step == ""


func _drop_invite() -> void:
	if is_instance_valid(_invite):
		_invite.queue_free()
	_invite = null


# --- jouer -----------------------------------------------------------------------------------------------------------------------------------------

func begin(g: String, r: int, eq: Array = []) -> void:
	if step not in ["", "attente"] or main._busy or house() != JEUX[g].lieu:
		return
	eq = eq.duplicate() if not eq.is_empty() else [me()]
	var d := {"k": g, "r": r, "eq": eq, "gr": randi() % 100000}
	if g.begins_with("boxe"):
		var camps := {}
		for k in eq.size():
			camps[eq[k]] = k if g == "boxe1" else k / 2
		d["camps"] = camps
		d["qui"] = players(4)
	if eq.size() > 1:
		tell({"e": "pars", "d": d})
	await _run(d)


func _run(d: Dictionary) -> void:
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null
	room = {}
	var here := place()
	step = "entree"
	main.close_windows()
	main.news.clear()
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.stop_path()
	main.player.locked = false
	main.hud.set_visible_hud(false)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.32)
	if step != "entree" or place() != here:
		_clear()
		return
	if main.player.sitting:
		main.player.stand_up()
	d["mene"] = d.eq[0] == me()
	var n: PartieDefi = CourseMousse.new() if d.k == "parcours" else (Boxe.new() if String(d.k).begins_with("boxe") else (DonjonMarin.new() if d.k == "temple" else Donjon.new()))
	game = n
	main.layer.add_child(n)
	main.layer.move_child(n, main.hud.get_index() + 1)
	n.setup(self, d)
	var at := n.start_at()
	main.player.teleport(at[0], at[1])
	main.cam.pilot = n.camera
	main.drive = n.drive
	await main._frames(2)
	await main.voile.open(0.4)
	for k in [3, 2, 1]:
		if step != "entree":
			return
		n.say(str(k), 0.62, PartieRecre.SOLEIL)
		Son.play("tic", -3.0)
		await main._wait(0.62)
	if step != "entree":
		return
	Son.play("depart" if d.k == "parcours" else "gong", -3.0)
	step = "jeu"
	Clock.running = true
	n.go()
	await n.ended
	if step == "jeu" and game == n:
		await _over(n)


func _process(delta: float) -> void:
	if main == null:
		return
	if not _offer.is_empty():
		_offer.t = float(_offer.t) - delta
		if float(_offer.t) <= 0.0:
			_offer = {}
	if is_instance_valid(_invite):
		if step != "" or offer().is_empty():
			_drop_invite()
		else:
			_invite.visible = main.mode == Main.Mode.JEU and main.panel == null
	if step == "attente":
		_wait_turn(delta)


func ask_quit() -> void:
	if step != "jeu" or _asked or game == null or not game.running:
		return
	_asked = true
	var n := game
	n.hold(true)
	var q := Question.new("Arrêter ici ?", n.quit_text(), "Arrêter", "Continuer")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main.layer.add_child(q)
	main.panel = q
	await q.closed
	main.panel = null
	_asked = false
	if game != n or step != "jeu":
		return
	if not said.ok:
		n.hold(false)
		return
	if not n.alone():
		tell({"e": "part"})
	if n.keeps():
		n.over()                         # au manoir, les points déjà gagnés restent
	else:
		await _home()


# --- la fin ------------------------------------------------------------------------------------------------------------------------------------------

func _over(n: PartieDefi) -> void:
	step = "fin"
	if n is DonjonMarin and (n as DonjonMarin).failed:
		await _shut_out(n)
		return
	var res := n.result()
	n.finish_scene(res)
	Son.play("bravo" if res.gagne else "gong", -3.0)
	await main._wait(2.0)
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
	await _home()
	if g == "temple" and main.abyss.waiting():
		main.abyss.meet_octopus()        # le petit poulpe attend devant le coffre : on fait connaissance avant de rejouer
		return
	if next.encore and step == "" and house() == JEUX[g].lieu:
		if eq.size() < 2:
			await begin(g, r)
		elif eq[0] == me():
			_open_room(g, r)
		else:
			_said_offer.erase(eq[0])
			await main._wait(1.6)
			if step == "" and not offer().is_empty():
				_join()


func _shut_out(n: DonjonMarin) -> void:
	## Trop de chutes dans le donjon sous l'eau : il se referme. On se retrouve devant sa grande porte, et un message le dit.
	var g := n.kind
	var r := n.rank
	var coins := int(main.abyss.reward(n, true).piecettes)      # ce que l'on a ramassé en chemin est à nous ; la visite ne compte pas
	main.save()
	var d := (place() as LieuTemple).door_at(0)
	await _home(Vector2(Interieur.ORIGIN.x + d.x, Interieur.ORIGIN.z + d.y + 1.6))
	if step != "" or place() == null:
		return
	main.player.avatar.set_expression("pensif", 3.0)
	var word := "Trois chutes : le donjon s'est refermé. On repart de la première salle. Tu gardes tes %d piécettes." % coins if coins > 0 else "Trois chutes : le donjon s'est refermé. On repart de la première salle."
	var q := Question.new("Il faut recommencer", word, "Recommencer", "Plus tard")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main._open_panel(q)
	await q.closed
	if not said.ok:
		return
	await get_tree().process_frame
	if step == "" and house() == JEUX[g].lieu:
		await begin(g, r)


func _score(n: PartieDefi, res: Dictionary) -> Dictionary:
	var h: String = JEUX[n.kind].lieu
	var m: Dictionary = mine()[h]
	var nth := today(h)
	var l: Array = res.lignes
	var out := {"nom": title(h), "etoiles": int(res.etoiles), "record": false, "part": 1.0, "piecettes": 0, "lignes": l, "non": "Terminer", "mot": "", "gros": res.mot}
	var tired := nth > int(PLEINS[h])
	if h == "parcours":
		if not res.gagne:
			return out
		var pay: float = float(CourseMousse.PAIE[n.rank]) * float([1.0, 1.0, 1.25, 1.5][int(res.etoiles)])
		var had := CourseMousse.best(n.rank)
		if tired:
			pay *= 0.35
			l.append(["chrono", "Déjà %d courses aujourd'hui : on court pour le plaisir" % int(PLEINS[h])])
		if had <= 0.0:
			pay += CourseMousse.PAIE[n.rank] * 1.5
			l.append(["cadeau", "Première arrivée : +%d piécettes" % roundi(CourseMousse.PAIE[n.rank] * 1.5)])
		if had <= 0.0 or n.t < had:
			m.temps[str(n.rank)] = snappedf(n.t, 0.1)
			out.record = had > 0.0
		var c := n as CourseMousse
		l.append(["sauter", "Aucune chute, bravo !" if c.falls == 0 else "%d plongeon%s dans la mousse" % [c.falls, "s" if c.falls > 1 else ""]])
		m.finis = int(m.finis) + 1
		out.piecettes = roundi(pay)
		Jeu.earn(roundi(pay))
		Jeu.stat("parcours")
		Jeu.stat("parcours_%d" % n.rank)
		Jeu.gain(Jeu.share(0.004 + 0.002 * n.rank, 2))
		(place() as LieuParcours).refresh_board()
		return out
	if h == "temple":
		m.visites = int(m.visites) + 1
		var got: Dictionary = main.abyss.reward(n, tired)
		m.vaincus = int(m.vaincus) + (1 if res.gagne else 0)
		l.append_array(got.lignes)
		out.piecettes = int(got.piecettes)
		return out
	var pts := float(res.points)
	if tired:
		pts *= 0.35
		l.append(["chrono", "Beaucoup de parties aujourd'hui : on joue pour le plaisir"])
	m.pts = int(m.pts) + roundi(pts)
	out["points"] = true
	out.piecettes = roundi(pts)
	l.append(["sac_dos", "Tu as maintenant %d %s" % [int(m.pts), RAYONS[h][1]]])
	if h == "arene":
		m.joues = int(m.joues) + 1
		m.gagnes = int(m.gagnes) + (1 if res.gagne else 0)
		Jeu.stat("combats")
		if res.gagne:
			Jeu.stat("combats_gagnes")
		Jeu.gain(Jeu.share(0.003 + (0.003 if res.gagne else 0.0), 2))
	else:
		m.visites = int(m.visites) + 1
		m.vaincus = int(m.vaincus) + (1 if res.gagne else 0)
		out.record = roundi(pts) > int(m.record) and int(m.record) > 0
		m.record = maxi(int(m.record), roundi(pts))
		Jeu.stat("manoirs")
		if res.gagne:
			Jeu.stat("barons")
		Jeu.gain(Jeu.share(0.006 + (0.010 if res.gagne else 0.0), 3))
	if not n.alone():
		Jeu.stat("defis_amis")
	return out


func _home(at := Vector2.INF) -> void:
	## Retour à l'accueil, près du comptoir, ou à l'endroit demandé.
	step = "sortie"
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.32)
	if step != "sortie":
		return
	_clear()
	var here := place()
	if here == null:
		await main.voile.open(0.3)
		return
	main._busy = true
	var P := Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	if at != Vector2.INF:
		main.player.teleport(here.walk.free_spot(at), Vector2(0, -1))
	else:
		main.player.teleport(here.walk.free_spot(here.door - Vector2(0, 1.2)) if here.door.distance_to(P) < 40.0 else here.door, Vector2(0, -1))
	here.frame(main.cam)
	main.cam.snap()
	await main._frames(2)
	await main.voile.open(0.4)
	main._busy = false
	main.hud.set_visible_hud(true)
	main._start_controls()
	main.refresh_action()


func _clear() -> void:
	step = ""
	room = {}
	if is_instance_valid(_wait_ui):
		_wait_ui.queue_free()
	_wait_ui = null
	if is_instance_valid(game):
		game.get_parent().remove_child(game)      # il range ses objets tout de suite, pas à l'image suivante
		game.queue_free()
	game = null
	main.cam.pilot = Callable()
	main.drive = Callable()
	main.player.locked = false
	main.player.aloft = false
	main.player.floored = false
	main.player.avatar.visible = true
	main._busy = false


# --- à plusieurs ----------------------------------------------------------------------------------------------------------------------------------------

func tell(d: Dictionary) -> void:
	main.share.recess_say(d.merged({"m": "defi"}))


func hears(from: int, d: Dictionary) -> void:
	## Un mot d'un autre joueur de la ville. Rien n'est cru sur parole.
	if not main.share.friends.has(from) or not Jeu.in_town():
		return
	match Protocole.text(d.get("e"), 12):
		"ouvert":
			var g := Protocole.text(d.get("g"), 12)
			var eq := Protocole.list(d.get("eq"), 4).filter(func(x: Variant) -> bool: return x is int)
			if not JEUX.has(g) or int(JEUX[g].max) < 2 or from not in eq:
				return
			_offer = {"id": from, "g": g, "r": Protocole.num(d.get("r"), 0, 2), "eq": eq, "t": DIT * 3.0}
			if step == "attente" and room.chef == from:
				_silent = 0.0
				if g == room.g:
					room.r = _offer.r
					room.eq = eq
					_show_wait()
			elif step == "" and Time.get_ticks_msec() > int(_said_offer.get(from, 0)):
				_spread(from, g)
		"viens":
			if step == "attente" and room.chef == me() and Protocole.num(d.get("a"), 0, 1 << 30) == me() and from not in room.eq and room.eq.size() < int(JEUX[room.g].max):
				room.eq.append(from)
				_tell = 0.0
				Son.play("message", -6.0)
				_show_wait()
		"part":
			_gone(from)
		"pars":
			_said_offer.erase(from)      # sa partie commence : la prochaine qu'il ouvrira sera une nouvelle invitation
			var o := checked(from, me(), Protocole.dict(d.get("d")))
			if _offer.get("id", 0) == from:
				_offer = {}
			if step == "attente" and room.chef == from:
				if not o.is_empty() and not main._busy and house() == JEUX[o.k].lieu:
					_run(o)
				else:
					_end_wait()
		_:
			if game and step in ["entree", "jeu", "fin"] and from in game.crew:
				game.hears(from, d)


static func checked(from: int, mine_: int, d: Dictionary) -> Dictionary:
	## La partie qu'annonce celui qui mène, remise au propre. Vide si quelque chose ne va pas.
	var g := Protocole.text(d.get("k"), 12)
	var eq := Protocole.list(d.get("eq"), 4).filter(func(x: Variant) -> bool: return x is int)
	if not JEUX.has(g) or eq.size() < 2 or eq.size() > int(JEUX[g].max) or eq[0] != from or mine_ not in eq:
		return {}
	var o := {"k": g, "r": Protocole.num(d.get("r"), 0, 2), "eq": eq, "gr": Protocole.num(d.get("gr"), 0, 100000)}
	if g.begins_with("boxe"):
		var camps := {}
		var given := Protocole.dict(d.get("camps"))
		for id: int in eq:
			camps[id] = Protocole.num(given.get(id), 0, 1)
		var who := Protocole.list(d.get("qui"), 6).filter(func(w: Variant) -> bool: return w is String and Citadins.townie(w))
		if who.size() < 4:
			return {}
		o.merge({"camps": camps, "qui": who})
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
			main.hud.toast("%s est parti : la partie s'arrête" % n, Style.icon("amis"))
			if game.keeps() and step == "jeu":
				game.over()
			else:
				_home()
		else:
			game.say("%s est parti" % n, 2.0, Color("#ffe08a"))


func drop(id: int) -> void:
	## Ce joueur a quitté la ville.
	_gone(id)


func leave() -> void:
	## Plus de liaison.
	_offer = {}
	_said_offer = {}
	_drop_invite()
	if step == "attente":
		_end_wait()
	elif game and not game.alone() and step in ["entree", "jeu"]:
		for id: int in game.crew.duplicate():
			if id != me():
				if game.boss:
					game.left_by(id)
		if not game.boss:
			if game.keeps() and step == "jeu":
				game.over()
			else:
				_home()
