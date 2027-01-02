class_name Vol
extends Accueil
## L'aéroport et tout ce qui vole : l'avion-école et ses trois jeux, l'avion et l'hélicoptère que l'on s'achète pour survoler l'île.
## On ne tombe jamais : l'appareil se redresse tout seul au-dessus des toits, et il rentre toujours à bon port.

const LIEU := "aeroport"
const PLAFOND := 32.0
const JEUX := ["anneaux", "colis", "ballons"]
const NOMS := {"anneaux": "Les anneaux du ciel", "colis": "Le courrier volant", "ballons": "La chasse aux ballons"}
const ICONES := {"anneaux": "eclat", "colis": "cadeau", "ballons": "balle"}
const REGLES := {"anneaux": "Un tour de l'île en passant dans tous les anneaux, l'un après l'autre.", "colis": "Lâche un colis au-dessus de chaque radeau. Plus c'est au milieu, plus ça compte.",
	"ballons": "Éclate le plus de ballons possible. Ceux qui ont une étoile valent cinq points."}
const RANGS := ["Facile", "Normal", "Difficile"]
const PAIE := [70, 120, 190]
const PLEINS := 3                    ## parties par jour et par jeu payées en entier
const ECOLE := 4                     ## la couleur de l'avion-école
const VITE := {"avion": 12.0, "helico": 9.0}
const ELAN := 2.6                    ## secondes d'élan
const LOIN := 45.0                   ## l'hélicoptère laissé plus loin que cela rentre tout seul

var step := ""                       ## « », « decolle », « vol », « pose »
var kind := "avion"
var lent := false                    ## c'est l'avion-école
var game: MissionVol
var ui: VolUI

var pos := Vector3.ZERO
var yaw := 0.0
var v := 0.0
var climb := 0.0
var turn := 0.0
var gauge := 1.0                     ## l'élan disponible
var rush := 0.0                      ## élan en cours, en secondes

var _t := 0.0
var _eye := Vector3.ZERO
var _cam_yaw := 0.0
var _path := []                      ## la descente : quatre points
var _long := 1.0
var _spot := {}                      ## où l'hélicoptère peut se poser : {p, y, maison}
var _look := 0.0
var _said := 0.0
var _parked := {}                    ## appareil -> [nœud, obstacle]
var _acts: Array[Interactable] = []
var _shown := []
var _engine: AudioStreamPlayer
var _asked := false
var _far := 0.0


# --- règles --------------------------------------------------------------------------------------------------------------------

static func mine() -> Dictionary:
	return Jeu.state.get_or_add("vol", {"heli": [], "records": {}, "etoiles": {}, "jour": -1, "fois": {}, "vus": {}, "vols": 0})


static func owns(k: String) -> bool:
	return Vehicules.store().a.has(k)


static func open_level() -> int:
	return int(Db.batiments[LIEU].niv)


static func why_not(k: String) -> String:
	## Ce qui empêche d'acheter cet appareil. « » : on peut.
	var f: Dictionary = Db.vehicules[k]
	if Jeu.loose():
		return ""
	if Jeu.level() < int(f.niv):
		return "Disponible au niveau %d" % int(f.niv)
	if int(Jeu.state.songes) < int(f.prix):
		return "Il manque %d piécettes" % (int(f.prix) - int(Jeu.state.songes))
	for id: String in f.mat:
		if Jeu.total(id) < int(f.mat[id]):
			return "Il manque %d %s" % [int(f.mat[id]) - Jeu.total(id), Db.item_name(id).to_lower()]
	return ""


static func buy(k: String, color: int) -> String:
	## Achète l'appareil, ou le repeint. « » si c'est fait, sinon la raison.
	if owns(k):
		if Vehicules.color_of(k) == color:
			return "C'est déjà sa couleur"
		if not Jeu.loose() and not Jeu.spend(Vehicules.REPAINT):
			return "Il manque %d piécettes" % (Vehicules.REPAINT - int(Jeu.state.songes))
		Vehicules.store().a[k] = color
		return ""
	var no := why_not(k)
	if no != "":
		return no
	if not Jeu.loose():
		for id: String in Db.vehicules[k].mat:
			Jeu.use(id, int(Db.vehicules[k].mat[id]))
		Jeu.spend(int(Db.vehicules[k].prix))
	Vehicules.store().a[k] = color
	Jeu.exploit.emit("v", k, color)
	Jeu.stat("appareils")
	Jeu.gain(60)
	return ""


static func times(g: String) -> int:
	## Combien de fois ce jeu a déjà été joué aujourd'hui.
	var m := mine()
	if int(m.jour) != Clock.civil():
		m.jour = Clock.civil()
		m.fois = {}
	return int(m.fois.get(g, 0))


func built() -> bool:
	return main.data != null and main.data.id() == "" and main.batiments.opened(LIEU)


func field() -> Array:
	## [milieu de l'aéroport, angle, hauteur du sol]
	var o: Dictionary = Jeu.monde.batiments[main.batiments.find(LIEU)]
	return [Vector2(o.x, o.z), deg_to_rad(float(o.r)), float(Db.points[LIEU].eau)]


func _on(x: float, z: float, up := 0.0) -> Vector3:
	var f := field()
	var p := Batiments.local2(f[0], f[1], x, z)
	return Vector3(p.x, float(f[2]) + up, p.y)


func _along() -> Vector2:
	## Le sens de la piste.
	var a: float = field()[1]
	return Vector2(cos(a), -sin(a))


# --- les appareils au sol ---------------------------------------------------------------------------------------------------------

func _setup() -> void:
	super()
	_engine = AudioStreamPlayer.new()
	_engine.bus = "Effets" if AudioServer.get_bus_index("Effets") >= 0 else "Master"
	add_child(_engine)


func clear() -> void:
	if step != "":
		_stop_now()
	for k: String in _parked.keys():
		_unpark(k)
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()
	_shown = []


func world_ready() -> void:
	_look = 0.0
	refresh()


func _state() -> Array:
	return [built(), field() if built() else [], owns("avion"), Vehicules.color_of("avion"), owns("helico"), Vehicules.color_of("helico"), mine().heli.duplicate()]


func refresh() -> void:
	## Range chaque appareil à sa place.
	clear()
	_shown = _state()
	if not built():
		return
	var P: Dictionary = Db.points[LIEU]
	var a: float = field()[1]
	_park("avion", _on(P.avion[0], P.avion[1]), a + deg_to_rad(float(P.avion[2])), Vehicules.color_of("avion") if owns("avion") else ECOLE)
	_act("decoller" if owns("avion") else "ecole", _on(P.avion[0], P.avion[1], 0.7), 2.5, "Décoller" if owns("avion") else "Jouer dans les airs", "avion", "avion", _on(P.avion[0] - 1.35, P.avion[1] + 1.5))
	if owns("helico"):
		var h: Array = mine().heli
		if h.size() == 4:
			_park("helico", Vector3(h[0], h[1], h[2]), float(h[3]), Vehicules.color_of("helico"))
			_act("decoller", Vector3(h[0], float(h[1]) + 0.7, h[2]), 2.4, "Décoller", "helico", "helico")
		else:
			_park("helico", _on(P.heli[0], P.heli[1]), a + deg_to_rad(float(P.heli[2])), Vehicules.color_of("helico"))
			_act("decoller", _on(P.heli[0], P.heli[1], 0.7), 2.4, "Décoller", "helico", "helico")


func _act(kind_: String, at: Vector3, r: float, text: String, icon: String, k: String, stand := Vector3.INF) -> void:
	var i := Interactable.make(kind_, at, r, text, icon, {"k": k}, 1)
	if stand != Vector3.INF:
		i.stand = Vector2(stand.x, stand.z)
	_acts.append(main.inter.add(i))


func _park(k: String, at: Vector3, a: float, color: int) -> void:
	var n := Vehicules.model(k, color)
	main.world.add_child(n)
	n.position = at
	n.rotation.y = a
	_parked[k] = [n, main.walk.add_box(at.x, at.z, 0.62 if k == "avion" else 0.72, 1.35, a)]
	main.walk.rebuild_area(Vector2(at.x, at.z), 3.0)


func _unpark(k: String) -> void:
	if not _parked.has(k):
		return
	var n: Node3D = _parked[k][0] if is_instance_valid(_parked[k][0]) else null
	if is_instance_valid(n):
		n.queue_free()
	main.walk.remove_shape(_parked[k][1])
	_parked.erase(k)


func tick(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.6
	if _shown != _state():
		refresh()
	if step == "" and not main.inside and mine().heli.size() == 4:
		var h: Array = mine().heli
		_far = _far + 0.6 if main.player.pos2().distance_to(Vector2(h[0], h[2])) > LOIN else 0.0
		if _far > 20.0:
			_far = 0.0
			mine().heli = []
			main.hud.toast("Boulonne a ramené ton hélicoptère à l'aéroport", Style.icon("helico"))
			refresh()


# --- à l'aéroport ----------------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"ecole":
			choose()
			return true
		"decoller":
			if i.data.k == "avion":
				_plane_menu()
			else:
				_heli_menu()
			return true
		"hote":
			if place() is LieuAeroport:
				_talk(i.data.who)
				return true
		"departs":
			choose()
			return true
	return false


func _plane_menu() -> void:
	main._ask("Ton avion est prêt. Où va-t-on ?", [{"t": "Se promener au-dessus de l'île"}, {"t": "Jouer dans les airs"}] + _seats() + [{"t": "Rester au sol"}], func(k: int) -> void:
		if k == 0:
			take_off("avion")
		elif k == 1:
			choose()
		else:
			_with(k - 2, "avion"))


func _heli_menu() -> void:
	## Seul au monde, on décolle tout de suite ; sinon, on peut emmener quelqu'un.
	if _seats().is_empty():
		take_off("helico")
		return
	main._ask("Les pales sont prêtes.", [{"t": "Décoller"}] + _seats() + [{"t": "Rester au sol"}], func(k: int) -> void:
		if k == 0:
			take_off("helico")
		else:
			_with(k - 1, "helico"))


func _seats() -> Array:
	## À qui proposer la deuxième place : les amis présents ou, en solo, les voisins.
	var l := []
	for id: int in main.pair.here().slice(0, 3):
		l.append({"t": "Emmener %s" % main.share.friends[id].nom})
	for w: String in main.pair.neighbours():
		l.append({"t": "Emmener %s" % Db.habitants[w].nom})
	return l


func _with(n: int, k: String) -> void:
	var friends := main.pair.here().slice(0, 3)
	var folk := main.pair.neighbours()
	if n < friends.size():
		main.pair.invite(friends[n], k)
		take_off(k)
	elif n - friends.size() < folk.size():
		main.pair.fellow = folk[n - friends.size()]
		take_off(k)


func room_ready(r: Interieur) -> void:
	if r is LieuAeroport and not mine().vus.has("hall"):
		mine().vus["hall"] = 1
		main.news.push("Bienvenue à l'aéroport !", Style.icon("avion"), [[Style.icon("parler"), "Le Commandant Altaïr prête son avion : trois jeux dans les airs"], [Style.icon("helico"), "Boulonne vend un avion et un hélicoptère"]], Style.CORAIL)


func choose() -> void:
	## Trois jeux, trois difficultés, toujours avec un avion : le sien, ou celui de l'école.
	var cards := JEUX.map(func(g: String) -> Array:
		var best := 0
		for r in 3:
			best = maxi(best, int(mine().etoiles.get("%s%d" % [g, r], 0)))
		return [NOMS[g], REGLES[g], ICONES[g], {"anneaux": Color("#ffc94d"), "colis": Color("#6cc9ad"), "ballons": Color("#f0705e")}[g], "%d étoile%s sur 3" % [best, "s" if best > 1 else ""]])
	var p := DefiPanel.new("Jouer dans les airs", cards, RANGS)
	p.solo = "Décoller"
	p.chosen.connect(func(k: int, r: int, _how: String) -> void: main.duel.ask("vol", take_off.bind("avion", JEUX[k], r), "%s:%d" % [JEUX[k], r]))
	main._open_panel(p)


func start_together(what: String) -> void:
	## La même mission que mes amis, au même moment, chacun dans son avion.
	var jeu := what.get_slice(":", 0)
	if jeu in JEUX:
		take_off("avion", jeu, clampi(int(what.get_slice(":", 1)), 0, 2))


# --- décoller --------------------------------------------------------------------------------------------------------------------------------

func take_off(k: String, jeu := "", rank := 0) -> void:
	for n in 40:                         # la fenêtre du choix finit de se fermer
		if main.mode == Main.Mode.JEU and not main._busy:
			break
		await main.get_tree().create_timer(0.05).timeout
	if step != "" or main._busy or not built():
		return
	_t = 0.0                             # les freins restent serrés tant que la piste n'est pas en vue
	step = "decolle"
	kind = k
	lent = k == "avion" and not owns("avion")
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.wheels.step_off()
	main.hud.set_visible_hud(false)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	if main.inside:
		main._leave_room_now()
	if step != "decolle":
		return
	_unpark(k)
	for i in _acts:
		i.enabled = false
	_seat()
	var d := _along()
	yaw = atan2(d.x, d.y)
	_t = 0.0
	v = 0.0
	climb = 0.0
	turn = 0.0
	gauge = 1.0
	rush = 0.0
	if k == "avion":
		pos = _on(-7.6, float(Db.points[LIEU].piste[1]))
	else:
		var h: Array = mine().heli
		var P: Dictionary = Db.points[LIEU]
		pos = Vector3(h[0], h[1], h[2]) if h.size() == 4 else _on(P.heli[0], P.heli[1])
		yaw = float(h[3]) if h.size() == 4 else float(field()[1]) + deg_to_rad(float(P.heli[2]))
	_board()
	ui = VolUI.new()
	ui.vol = self
	main.layer.add_child(ui)
	main.layer.move_child(ui, main.hud.get_index() + 1)
	ui.quit.connect(ask_quit)
	if jeu != "":
		game = MissionVol.new()
		main.world.add_child(game)
		game.setup(self, jeu, rank)
		game.ended.connect(_over)
		ui.bind(game)
	_cam_yaw = yaw
	_eye = Vector3.INF
	main.cam.pilot = _camera
	_apply(0.0)
	Son.play("corne", -16.0, 1.6)
	await main.voile.open(0.45)
	if step != "decolle":
		return
	if game:
		for n in 3:
			ui.big(str(3 - n), Color("#ffe08a"), 0.7)
			Son.play("tic", -2.0, 0.9)
			await main._wait(0.72)
			if step != "decolle":
				return
		ui.big("En piste !", Color("#a8ffd0"), 1.0)
	if main.pair.awaited != 0:
		# un ami a dit oui : on l'attend au bout de la piste, moteur en marche
		var t := main.pair.ATTENTE
		ui.big("On attend %s" % main.share.friends.get(main.pair.awaited, {}).get("nom", "ton ami"), Color("#ffe08a"), 2.0)
		while t > 0.0 and not main.pair.aboard_yet():
			await main.get_tree().process_frame
			if step != "decolle":
				return
			t -= main.get_process_delta_time()
		main.pair.awaited = 0
	_t = 0.001                           # les freins sont lâchés
	Jeu.stat("vols")
	mine().vols = int(mine().vols) + 1
	if not mine().vus.has("aide_" + k) and game == null:
		mine().vus["aide_" + k] = 1
		ui.say("Le manche tourne, monte et descend. « Rentrer » te ramène à l'aéroport" if k == "avion" else "Le manche avance et tourne. Les flèches montent et descendent. « Se poser » quand le bouton est vert", 8.0)


func _seat() -> void:
	## Installe le joueur aux commandes.
	var p := main.player
	p.swimming = false
	p.sitting = true
	p.aloft = true
	p.set_process(false)
	p.mount(kind, ECOLE if lent else Vehicules.color_of(kind))
	p.avatar.play_loop("sit", 0.0)
	main.pair.strap_in()


func _board() -> void:
	_engine.stream = Son.stream("moteur_avion" if kind == "avion" else "pales", true)
	_engine.volume_db = -40.0
	_engine.pitch_scale = 0.6
	_engine.play()


# --- voler ------------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if step == "" or main == null:
		return
	delta = minf(delta, 0.05)
	match step:
		"decolle":
			if _t > 0.0:
				_t += delta
				_rise(delta)
		"vol":
			if game != null and game.running:
				main.duel.points(game.tally())
			if not _asked:
				if kind == "avion":
					_glide(delta)
				else:
					_hover(delta)
				if game:
					game.fly(delta)
				_edges(delta)
		"pose":
			_t += delta
			_down(delta)
	if step != "":
		_apply(delta)


func _fwd() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


func _rise(delta: float) -> void:
	if kind == "avion":
		# la course sur la piste, puis le nez se lève
		v = move_toward(v, VITE.avion, delta * 7.5)
		pos += _fwd() * v * delta
		if _t > 1.35:
			climb = lerpf(climb, 5.2, 1.0 - exp(-delta * 2.4))
			pos.y += climb * delta
		if _t > 3.0:
			step = "vol"
	else:
		climb = lerpf(climb, 4.6 if _t > 0.7 else 0.0, 1.0 - exp(-delta * 2.0))
		pos.y += climb * delta
		if _t > 2.6 and pos.y > _low() - 0.6 or _t > 5.0:
			step = "vol"
	if step == "vol":
		main._busy = false
		main.player.locked = true
		if game:
			game.go()


func _low() -> float:
	## Plus bas que cela, on frôlerait un toit, un arbre ou les vagues.
	var out := 1.7
	var f := _fwd()
	for d: float in [0.0, 5.0, 10.0, 15.0]:
		var q := pos + f * d * clampf(v / 9.0, 0.3, 1.7)
		if maxf(absf(q.x), absf(q.z)) < main.data.size * 0.5 - 1.0:
			var h := main.data.height(q.x, q.z)
			if h > 0.05:
				out = maxf(out, h + (8.0 if kind == "avion" else 7.4))
	var c: Vector2 = field()[0]
	if Vector2(pos.x, pos.z).distance_to(c) < 13.5:
		out = maxf(out, 9.4)
	if main.cargo.state != "" and is_instance_valid(main.cargo.ship) and Vector2(pos.x, pos.z).distance_to(Vector2(main.cargo.ship.position.x, main.cargo.ship.position.z)) < 12.0:
		out = maxf(out, 9.0)
	return out


func _stick() -> Vector2:
	var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	return k.limit_length(1.0) if k != Vector2.ZERO else (ui.pad.stick if is_instance_valid(ui) else Vector2.ZERO)


func _glide(delta: float) -> void:
	var s := _stick()
	if rush > 0.0:
		rush = maxf(0.0, rush - delta)
	else:
		gauge = minf(1.0, gauge + delta / 7.0)
	turn = lerpf(turn, s.x * 1.20, 1.0 - exp(-delta * 4.2))
	yaw -= turn * delta
	var up := -s.y * 6.4
	climb = lerpf(climb, _kept(up), 1.0 - exp(-delta * (3.6 if pos.y > _low() - 0.5 else 8.0)))
	v = lerpf(v, VITE.avion * (1.62 if rush > 0.0 else 1.0), 1.0 - exp(-delta * 2.2))
	pos += _fwd() * v * delta + Vector3(0, climb * delta, 0)


func _hover(delta: float) -> void:
	var s := _stick()
	turn = lerpf(turn, s.x * 1.55, 1.0 - exp(-delta * 5.0))
	yaw -= turn * delta
	v = lerpf(v, -s.y * VITE.helico * (1.0 if s.y < 0.0 else 0.55), 1.0 - exp(-delta * 1.9))
	var up := 0.0
	if ui.pad.held("haut") or Input.is_key_pressed(KEY_E):
		up += 5.0
	if ui.pad.held("bas") or Input.is_key_pressed(KEY_A):
		up -= 5.0
	climb = lerpf(climb, _kept(up), 1.0 - exp(-delta * 3.4))
	pos += _fwd() * v * delta + Vector3(0, climb * delta, 0)
	_spot = _landing()


func _kept(up: float) -> float:
	## Ce que l'appareil accepte : jamais trop bas, jamais trop haut.
	var low := _low()
	if pos.y < low + 1.6 and up < 0.0:
		up *= clampf((pos.y - low) / 1.6, 0.0, 1.0)
	if pos.y < low:
		up = maxf(up, minf((low - pos.y) * 3.2, 13.0))
	if pos.y > PLAFOND - 2.0:
		up = minf(up, (PLAFOND - pos.y) * 1.4)
	return up


func _edges(delta: float) -> void:
	## Au bout du ciel, l'appareil fait doucement demi-tour.
	_said = maxf(0.0, _said - delta)
	var lim: Dictionary = Large.plan().large
	var out := maxf(absf(pos.x) / (float(lim.x) + 12.0), absf(pos.z) / (float(lim.z) + 12.0))
	if out < 1.0:
		return
	var home := atan2(-pos.x, -pos.z)
	yaw = rotate_toward(yaw, home, delta * (1.5 + (out - 1.0) * 8.0))
	if out > 1.08:
		pos.x = clampf(pos.x, -(float(lim.x) + 12.0) * 1.08, (float(lim.x) + 12.0) * 1.08)
		pos.z = clampf(pos.z, -(float(lim.z) + 12.0) * 1.08, (float(lim.z) + 12.0) * 1.08)
	if _said <= 0.0 and is_instance_valid(ui):
		_said = 9.0
		ui.say("Plus loin, il n'y a que des nuages : demi-tour !", 3.5)


func boost() -> bool:
	if step != "vol" or kind != "avion" or gauge < 1.0 or rush > 0.0:
		return false
	rush = ELAN
	gauge = 0.0
	Son.play("elan", -3.0)
	return true


func _apply(delta: float) -> void:
	## Le joueur, son appareil, le bruit du moteur.
	var p := main.player
	p.global_position = pos
	p.rotation.y = yaw
	p.dir = Vector2(sin(yaw), cos(yaw))
	p.speed = absf(v)
	p.ride.speed = absf(v)
	p.ride.turning = 0.0
	p.ride.bank = turn * (0.55 if kind == "avion" else 0.22)
	p.ride.nose = atan2(climb, maxf(v, 7.0)) * 0.95 if kind == "avion" else -v * 0.030
	p.ride.power = 1.0 if step != "decolle" or _t > 0.0 else 0.45
	if delta > 0.0:
		p.ride.roll(delta)
	RenderingServer.global_shader_parameter_set("player_pos", pos)
	if _engine.playing:
		var want := (-11.0 if kind == "avion" else -9.0) + (2.0 if rush > 0.0 else 0.0)
		if step == "pose" and _t > _long:
			want = -36.0
		_engine.volume_db = lerpf(_engine.volume_db, want, 1.0 - exp(-delta * 2.6))
		_engine.pitch_scale = lerpf(_engine.pitch_scale, (0.86 + absf(v) * 0.013 + climb * 0.012) if step != "decolle" or _t > 0.0 else 0.66, 1.0 - exp(-delta * 3.0))


func _camera(delta: float) -> Array:
	_cam_yaw = lerp_angle(_cam_yaw, yaw, 1.0 - exp(-delta * (3.6 if kind == "avion" else 3.0)))
	var f := Vector3(sin(_cam_yaw), 0, cos(_cam_yaw))
	var back := 7.6 if kind == "avion" else 8.4
	var up := 2.7 if kind == "avion" else 3.5
	var want := pos - f * back + Vector3(0, up + 1.1 - clampf(climb, -5.0, 5.0) * 0.16, 0)
	if _eye == Vector3.INF:
		_eye = want
	_eye.x = want.x
	_eye.z = want.z
	_eye.y = lerpf(_eye.y, want.y, 1.0 - exp(-delta * 6.0))
	if maxf(absf(_eye.x), absf(_eye.z)) < main.data.size * 0.5 - 1.0:
		_eye.y = maxf(_eye.y, main.data.height(_eye.x, _eye.z) + 1.4)
	return [_eye, pos + f * 5.0 + Vector3(0, 1.15 + climb * 0.10, 0), 52.0 + (9.0 * clampf(rush / 0.5, 0.0, 1.0) if rush > 0.0 else 0.0)]


# --- se poser ---------------------------------------------------------------------------------------------------------------------------------

func _landing() -> Dictionary:
	## Sous l'hélicoptère : une place plate et libre, ou sa plate-forme.
	var P: Dictionary = Db.points[LIEU]
	var home := _on(P.heli[0], P.heli[1])
	if Vector2(pos.x - home.x, pos.z - home.z).length() < 4.2:
		return {"p": Vector2(home.x, home.z), "y": home.y, "maison": true}
	var w := main.walk
	for r: float in [0.0, 1.2, 2.2]:
		for k in (1 if r == 0.0 else 8):
			var q := Vector2(pos.x, pos.z) + Vector2.from_angle(k * TAU / 8.0) * r
			if maxf(absf(q.x), absf(q.y)) > main.data.reach() - 3.0 or w.floor_at(q.x, q.y) > -100.0 or main.batiments.covers(q.x, q.y, 1.6) or w.touches(q, 1.35):
				continue
			var y := main.data.height(q.x, q.y)
			var ok := y > 0.12 and main.data.is_ground(q.x, q.y)
			for a in 6:
				var c := q + Vector2.from_angle(a * TAU / 6.0) * 1.25
				ok = ok and main.data.is_ground(c.x, c.y) and absf(main.data.height(c.x, c.y) - y) < 0.34 and w.floor_at(c.x, c.y) < -100.0
			if ok and not main.garden.covers(q.x, q.y):
				return {"p": q, "y": y, "maison": false}
	return {}


func land() -> void:
	## « Rentrer » en avion, « Se poser » en hélicoptère.
	if step != "vol" or _asked or game != null:
		return
	if kind == "helico":
		if _spot.is_empty():
			Son.play("refus", -8.0)
			ui.say("Il faut un endroit plat, sans arbre ni maison", 3.0)
			return
		step = "pose"
		_t = 0.0
		_long = clampf((pos.y - float(_spot.y)) / 3.6, 1.0, 4.5)
		_path = [pos, Vector3(_spot.p.x, _spot.y, _spot.p.y)]
		return
	await _approach()


func _approach() -> void:
	var d3 := Vector3(_along().x, 0, _along().y)
	var touch := _on(-7.4, float(Db.points[LIEU].piste[1]))
	step = "pose"
	_t = -100.0
	if pos.distance_to(touch) > 55.0 or d3.dot(_fwd()) < 0.2 or (pos - touch).dot(d3) > -14.0:
		# trop loin, ou dans le mauvais sens : un nuage passe, et la piste est devant nous
		main.voile.aim(Vector2(0.5, 0.5))
		await main.voile.close(0.35)
		if step != "pose":
			return
		pos = touch - d3 * 40.0 + Vector3(0, 11.0, 0)
		yaw = atan2(d3.x, d3.z)
		_cam_yaw = yaw
		_eye = Vector3.INF
		turn = 0.0
		main.voile.open(0.4)
	_path = [pos, pos + _fwd() * 14.0, touch - d3 * 16.0 + Vector3(0, 3.6, 0), touch]
	_long = clampf(pos.distance_to(touch) / 11.5, 2.0, 5.5)
	_t = 0.0


func _down(delta: float) -> void:
	if _t < 0.0:
		pos += _fwd() * v * delta        # le nuage passe : on continue tout droit
		return
	if kind == "helico":
		var k := clampf(_t / _long, 0.0, 1.0)
		var s := smoothstep(0.0, 1.0, k)
		var was := pos.y
		pos = Vector3(lerpf(_path[0].x, _path[1].x, minf(1.0, s * 1.8)), lerpf(_path[0].y, _path[1].y, s), lerpf(_path[0].z, _path[1].z, minf(1.0, s * 1.8)))
		climb = (pos.y - was) / maxf(delta, 0.001)
		v = lerpf(v, 0.0, 1.0 - exp(-delta * 3.0))
		turn = lerpf(turn, 0.0, 1.0 - exp(-delta * 4.0))
		if _t > _long + 0.7:
			_t = -1e9
			_get_off()
		return
	if _t <= _long:
		var k := _t / _long
		var was := pos
		pos = (_path[0] as Vector3).bezier_interpolate(_path[1], _path[2], _path[3], k)
		var m := pos - was
		if Vector2(m.x, m.z).length() > 0.01:
			var to := atan2(m.x, m.z)
			turn = lerpf(turn, clampf(-angle_difference(yaw, to) / maxf(delta, 0.001), -1.2, 1.2), 1.0 - exp(-delta * 4.0))
			yaw = to
		climb = lerpf(climb, m.y / maxf(delta, 0.001), 1.0 - exp(-delta * 6.0))
		v = lerpf(v, 10.0, 1.0 - exp(-delta * 2.0))
		if _t + delta > _long:
			Son.play("poser", -2.0, 0.8)
			main.fx.burst("poussiere", pos, 10)
			v = 9.5
	else:
		# les roues ont touché : on freine
		climb = 0.0
		turn = 0.0
		pos.y = float(field()[2])
		v = move_toward(v, 0.0, delta * 6.2)
		var d := _along()
		yaw = lerp_angle(yaw, atan2(d.x, d.y), 1.0 - exp(-delta * 8.0))
		pos += _fwd() * v * delta
		if v <= 0.05 and _t < 1e8:
			_t = 1e9
			_get_off()


func _get_off(quick := false) -> void:
	## On coupe le moteur, on descend, et l'on range l'appareil.
	var at := Vector2.INF
	var face := Vector2(0, 1)
	if kind == "helico" and not quick:
		mine().heli = [] if _spot.get("maison", false) else [snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01), snappedf(yaw, 0.01)]
	if not quick:
		await main._wait(0.35)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	if step == "":
		return
	if kind == "helico" and mine().heli.size() == 4:
		var side := Vector2(cos(yaw), -sin(yaw))
		at = Vector2(pos.x, pos.z) + side * 1.55
		if main.walk.blocked(at, 0.24):
			at = main.walk.nearest_free(at)
		face = -side
	else:
		var P: Dictionary = Db.points[LIEU]
		var q := _on(P.avion[0] - 1.35, P.avion[1] + 1.5) if kind == "avion" else _on(P.heli[0] - 1.9, P.heli[1] + 1.6)
		at = Vector2(q.x, q.z)
		var c := _on(P.avion[0], P.avion[1]) if kind == "avion" else _on(P.heli[0], P.heli[1])
		face = (Vector2(c.x, c.z) - at).normalized()
	_stop_now()
	refresh()
	main.player.teleport(at, face)
	main.cam.yaw = atan2(face.x, face.y) + 0.3
	main.cam.dist = CameraRig.WALK
	main.cam.snap()
	main.save()
	await main._frames(2)
	await main.voile.open(0.45)
	main._start_controls()
	main.refresh_action()


func _stop_now() -> void:
	## Tout de suite, sans cérémonie : le joueur retrouve ses pieds.
	step = ""
	_asked = false
	main.cam.pilot = Callable()
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null
	if is_instance_valid(game):
		game.queue_free()
	game = null
	_engine.stop()
	var p := main.player
	p.dismount()
	p.ride.bank = 0.0
	p.ride.nose = 0.0
	p.sitting = false
	p.aloft = false
	p.locked = false
	p.set_process(true)
	p.avatar.play_loop("idle", 0.0)
	main._busy = false
	for i in _acts:
		i.enabled = true


# --- les jeux ---------------------------------------------------------------------------------------------------------------------------------------

func ask_quit() -> void:
	if step != "vol" or _asked:
		return
	if game == null:
		if kind == "helico" and _spot.is_empty():
			_home_by_air()
		else:
			land()
		return
	_asked = true
	ui.pad.frozen = true
	var q := Question.new("Arrêter le jeu ?", "Tu rentres à l'aéroport. Cette partie ne comptera pas.", "Arrêter", "Continuer")
	var said := {"ok": false}
	q.answered.connect(func(ok: bool) -> void: said.ok = ok)
	main.layer.add_child(q)
	main.panel = q
	await q.closed
	main.panel = null
	_asked = false
	if step != "vol" or game == null:
		return
	ui.pad.frozen = false
	if said.ok:
		await _get_off(true)


func _home_by_air() -> void:
	## L'hélicoptère rentre se poser sur sa plate-forme.
	step = "pose"
	_t = -100.0
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	if step != "pose":
		return
	var P: Dictionary = Db.points[LIEU]
	var c := _on(P.heli[0], P.heli[1])
	pos = c + Vector3(0, 9.0, 0)
	yaw = float(field()[1]) + deg_to_rad(float(P.heli[2]))
	_cam_yaw = yaw
	_eye = Vector3.INF
	v = 0.0
	_spot = {"p": Vector2(c.x, c.z), "y": c.y, "maison": true}
	_path = [pos, c]
	_long = 2.6
	main.voile.open(0.4)
	_t = 0.0


func _over() -> void:
	## Le temps est écoulé, ou tout est fait : le bilan, puis la piste.
	var g := game
	ui.pad.frozen = true
	ui.big("Terminé !", Color("#a8ffd0"), 2.0)
	Son.play("bravo" if g.stars() > 0 else "gong", -3.0)
	await main._wait(1.8)
	if step != "vol" or game != g:
		return
	var others := await main.duel.settle(g.tally())
	if step != "vol" or game != g:
		return
	var card := _score(g)
	card.lignes = others + card.lignes
	var jeu := g.kind
	var rank := g.rank
	_asked = true
	var p := ConcertPanel.new(card)
	var next := {"encore": false}
	p.again.connect(func() -> void: next.encore = true)
	main.layer.add_child(p)
	main.panel = p
	await p.closed
	main.panel = null
	_asked = false
	if step != "vol":
		return
	await _get_off(true)
	if next.encore and main.duel.replay():
		return
	if next.encore and step == "":
		await take_off("avion", jeu, rank)


func _score(g: MissionVol) -> Dictionary:
	var m := mine()
	var key := "%s%d" % [g.kind, g.rank]
	var s := g.stars()
	var nth := times(g.kind) + 1
	m.fois[g.kind] = nth
	var l: Array = g.lines()
	var pay: float = float(PAIE[g.rank]) * float([0.25, 0.6, 1.0, 1.4][s])
	if nth > PLEINS:
		pay *= 0.35
		l.append(["chrono", "Déjà %d parties aujourd'hui : on vole pour le plaisir" % PLEINS])
	var had := int(m.etoiles.get(key, 0))
	if s >= 2 and had < 2:
		pay += PAIE[g.rank] * 1.5
		l.append(["cadeau", "Première belle réussite : +%d piécettes" % roundi(PAIE[g.rank] * 1.5)])
	m.etoiles[key] = maxi(had, s)
	var best := float(m.records.get(key, 0.0))
	var mark := g.mark()
	var better: bool = best <= 0.0 or (mark < best if g.kind == "anneaux" and s == 3 else mark > best and g.kind != "anneaux")
	var fresh := best > 0.0 and better
	if better and (g.kind != "anneaux" or s == 3):
		m.records[key] = snappedf(mark, 0.1)
	Jeu.earn(roundi(pay))
	Jeu.stat("vol_" + g.kind)
	Jeu.stat("etoiles_vol", s)
	Jeu.gain(Jeu.share(0.004 + 0.003 * g.rank + 0.002 * s, 2))
	return {"nom": NOMS[g.kind], "etoiles": s, "record": fresh, "part": 1.0, "piecettes": roundi(pay), "lignes": l, "non": "Atterrir", "mot": "", "gros": ["On recommence ?", "Joli vol !", "Superbe !", "Vol parfait !"][s]}


# --- ceux de l'aéroport -------------------------------------------------------------------------------------------------------------------------------

func _talk(who: String) -> void:
	var first: bool = not mine().vus.has(who)
	mine().vus[who] = 1
	match who:
		"altair":
			var hello := ["Commandant Altaïr. Ici, on ne dit pas « monter », on dit « décoller ».", "Je prête l'avion-école à qui veut apprendre. Il est jaune, il est têtu, et il n'a jamais perdu personne."] if first else [_pick(ALTAIR)]
			match await ask("altair", hello, ["Jouer dans les airs", "Comment on pilote ?", "Bavarder", "À plus tard"]):
				0:
					choose()
				1:
					await ask("altair", ["Le manche à droite, on tourne à droite. Le manche en haut, on monte. Le reste, l'avion le sait déjà.", "On ne peut pas tomber : au-dessus des toits, il se redresse tout seul. L'élan, c'est pour rattraper le temps perdu.", "Et si tu achètes le tien, tu décolles quand tu veux. Boulonne s'occupe de ça."])
				2:
					await _chat("altair")
		"boulonne":
			var hello := ["Salut ! Boulonne. Si ça vole, c'est moi. Si ça ne vole plus, c'est moi aussi.", "J'ai un biplan et un hélicoptère à vendre. Ils coûtent très cher. Ils les valent."] if first else [_pick(BOULONNE)]
			match await ask("boulonne", hello, ["Voir les appareils", "Bavarder", "À plus tard"]):
				0:
					main._open_panel(AvionPanel.new(self))
				1:
					await _chat("boulonne")
		"nuagine":
			var hello := ["Ici Nuagine, tour de contrôle. Je parle aux avions. Ils répondent rarement, mais ils écoutent très bien.", "Tes meilleurs vols, je les note tous dans mon grand cahier."] if first else [_pick(NUAGINE)]
			match await ask("nuagine", hello, ["Mes meilleurs vols", "Quel temps fait-il là-haut ?", "Bavarder", "À plus tard"]):
				0:
					await ask("nuagine", _book())
				1:
					await ask("nuagine", [_weather()])
				2:
					await _chat("nuagine")


static func _pick(l: Array) -> String:
	return l[randi() % l.size()]


static func _book() -> Array:
	var out := []
	for g: String in JEUX:
		var l := []
		for r in 3:
			var k := "%s%d" % [g, r]
			if mine().etoiles.has(k):
				var best := float(mine().records.get(k, 0.0))
				l.append("%s, %d étoile%s%s" % [RANGS[r].to_lower(), int(mine().etoiles[k]), "s" if int(mine().etoiles[k]) > 1 else "", "" if best <= 0.0 else (" en %s" % CourseMousse.clock_text(best) if g == "anneaux" else ", record %d points" % int(best))])
		out.append("%s : %s." % [NOMS[g], " ; ".join(l) if not l.is_empty() else "la page est encore blanche"])
	return out


static func _weather() -> String:
	match Saison.weather():
		"pluie", "orage":
			return "Il pleut. En l'air, la pluie tombe pareil, mais on la voit arriver de plus loin. Prends un chapeau."
		"neige":
			return "Il neige. Les flocons se prennent pour des étoiles, et les étoiles laissent dire."
		"brume":
			return "De la brume. On vole à l'oreille, tout doucement, et l'île apparaît comme une surprise."
	return ["Grand beau. On verrait un macareux éternuer à l'autre bout de la mer.", "Ciel dégagé, vent léger, et un nuage en forme de théière au nord.", "Beau temps ! Le soleil a demandé si tu venais."][Clock.civil() % 3]


const ALTAIR := ["Le ciel est vide. C'est le moment.", "Ah, mon élève préféré. Je dis ça à tout le monde, mais là je le pense.", "L'avion jaune t'a réclamé. Il a fait « pouf » deux fois.", "Boucle ta ceinture. Et tes lacets. Et ton courage."]
const BOULONNE := ["Attention, ne touche pas à ça. Ni à ça. Ça, tu peux.", "J'ai trouvé une vis en trop. C'est rarement bon signe.", "L'hélicoptère, c'est un moulin qui a décidé de partir en vacances.", "Mes mains sont pleines de graisse, je te salue avec le coude."]
const NUAGINE := ["Tour à visiteur, tour à visiteur, je vous vois. Vous avez de jolies chaussures.", "Chut. J'écoute un nuage.", "Rien à signaler, sauf toi.", "On m'a demandé l'heure à la radio. J'ai répondu « oui »."]

## ce que chacun raconte, un peu plus chaque jour ; à la fin, un souvenir
const RECITS := {
	"altair": [["J'ai appris à voler sur un toit. Enfin, depuis un toit. Ma mère criait beaucoup."], ["Mon premier avion avait trois roues et une demi-aile. J'ai atterri dans une mare. Les canards ont applaudi."],
		["Un jour, je me suis perdu dans le brouillard. J'ai suivi une odeur de crêpes, et je suis tombé pile sur un aéroport."], ["Tu sais pourquoi mon écharpe est blanche ? Pour que Nuagine me retrouve quand j'oublie d'allumer la radio."],
		["J'ai fait le tour du monde une fois. C'était très beau. Au retour, l'île m'a paru encore plus jolie."], ["Tu écoutes bien, toi. Tiens. C'est la maquette de mon premier avion, celui de la mare. Il est mieux chez toi que dans mon tiroir."]],
	"boulonne": [["Petite, je démontais les réveils. Ils sonnaient mieux après. Pas à la bonne heure, mais mieux."], ["Le secret d'un bon moteur ? Lui parler gentiment, et cacher la plus grosse clé."],
		["Une hirondelle a fait son nid dans une hélice. On a attendu tout le printemps. Altaïr a volé à pied."], ["J'ai peur en avion. Ne le répète pas. C'est pour ça que je serre si bien les boulons."],
		["Hier, j'ai fait un petit tour. Les yeux fermés, mais un tour quand même. C'est grâce à toi, je crois."], ["Cadeau ! C'est l'hélice du nid. Je l'ai polie. Pose-la près d'une fenêtre, elle porte bonheur aux oiseaux."]],
	"nuagine": [["Je suis née un jour de grand vent. Mon berceau a fait trois maisons avant de s'arrêter."], ["Chaque avion a sa voix. Celui d'Altaïr dit « ronron ». Le tien dira peut-être « youpi »."],
		["La nuit, quand personne ne vole, je lis des histoires à la radio. On ne sait jamais qui écoute."], ["Une fois, quelqu'un a répondu. Une toute petite voix, très loin. Elle a dit : « encore »."],
		["Depuis, je laisse toujours la lampe de la tour allumée. Au cas où elle passerait."], ["J'ai quelque chose pour toi : un globe du ciel. On voit tous les nuages que j'ai connus. Le tien est tout en haut."]],
}
const SOUVENIRS := {"altair": "maquette_avion", "boulonne": "helice_bonheur", "nuagine": "globe_ciel"}


func _chat(who: String) -> void:
	## Un souvenir par jour. On revient, on se connaît mieux.
	var m: Dictionary = mine().get_or_add("amis", {}).get_or_add(who, {"n": 0, "jour": -1})
	var tale: Array = RECITS[who]
	if int(m.jour) == Clock.civil():
		await ask(who, [["J'ai encore plein d'histoires, mais une par jour. Sinon, il n'en restera plus.", "Reviens demain, je te raconterai la suite.", "Demain, je te dirai le reste. Le suspense, c'est important."][randi() % 3]])
		return
	if int(m.n) >= tale.size():
		await ask(who, [["Tu connais déjà toute ma vie. Il va falloir que j'en vive une autre.", "C'est bien, de se connaître. On n'est plus obligés de parler.", "Assieds-toi, on regarde le ciel."][randi() % 3]])
		return
	m.jour = Clock.civil()
	m.n = int(m.n) + 1
	await ask(who, tale[int(m.n) - 1], [], "rieur" if int(m.n) % 2 == 0 else "content")
	Jeu.gain(Jeu.share(0.004, 2))
	if int(m.n) >= tale.size():
		var id: String = SOUVENIRS[who]
		if Db.items.has(id):
			Jeu.add_item(id, 1, true)
			Son.play("cadeau", -3.0)
			main.news.push("%s et toi, vous êtes amis" % Db.hotes[who].nom, Db.icon(id), [[Db.icon(id), "%s : dans ta réserve" % Db.item_name(id)]], Color(Db.hotes[who].couleur))
		Jeu.stat("amis_aeroport")
	else:
		main.hud.toast("Tu connais un peu mieux %s : %d sur %d" % [Db.hotes[who].nom, int(m.n), tale.size()], Style.icon("coeur"))
	main.save()


func on_map() -> Array:
	if not built():
		return []
	var out := []
	if owns("helico") and mine().heli.size() == 4:
		out.append(["Ton hélicoptère", Vector2(mine().heli[0], mine().heli[2]), "helico"])
	return out
