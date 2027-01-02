class_name JeuxAmis
extends Systeme
## Jouer ensemble sur la même île : course à pied ou sur roues, chasse aux étoiles, concours de décoration.
## L'hôte lance, compte et départage ; chaque téléphone n'affiche que ce qu'il annonce.
## Rien à gagner que l'on ne puisse avoir autrement : quelques songes, et le plaisir d'avoir joué.

const GAMES := {
	"course": {"nom": "Course aux étoiles", "icone": "chrono", "texte": "Dix-sept anneaux, du belvédère au ponton. À pied, tous ensemble."},
	"roues": {"nom": "Course sur roues", "icone": "trottinette", "texte": "Même parcours, avec ton véhicule. On prête un skateboard à qui n'en a pas."},
	"etoiles": {"nom": "Chasse aux étoiles", "icone": "etoile", "texte": "Deux minutes pour ramasser le plus d'étoiles tombées sur l'île. Les roses comptent triple."},
	"deco": {"nom": "Concours de décoration", "icone": "palette", "texte": "Un thème, une malle d'objets prêtés, quatre minutes. Puis chacun note les autres."},
}
const THEMES := [
	{"nom": "Le pique-nique idéal", "malle": ["nappe", "corbeille_fruits", "gateau", "service_the", "tabouret_souche", "tabouret_souche", "parasol", "bouquet", "lampions", "jardiniere", "pouf", "pouf", "brouette", "panier_moisson"]},
	{"nom": "Un salon sous les étoiles", "malle": ["canape_fantaisie", "bouquet", "lampe_lune", "bougies", "borne_etoile", "borne_etoile", "telescope", "table_fantaisie", "pile_livres", "pouf", "pouf", "lampe_reve", "gramophone", "statue_lune"]},
	{"nom": "Le jardin secret", "malle": ["arche_fleurie", "banc", "bassin", "haie", "haie", "haie", "pot_fleurs", "pot_soleil", "nichoir", "lanterne_sol", "lanterne_sol", "rocher_moussu", "jardiniere", "statue_etoile"]},
	{"nom": "La fête d'anniversaire", "malle": ["table_pique_nique", "gateau", "lampions", "lampions", "peluche", "cheval_bascule", "cerf_volant", "boite_musique", "bouquet", "pouf", "pouf", "nappe", "borne_etoile", "corbeille_fruits"]},
	{"nom": "Un marché du dimanche", "malle": ["etal", "etal", "tonneau", "caisse", "caisse", "corbeille_fruits", "panier_moisson", "brouette", "citrouille", "lanterne_sol", "pot_fleurs", "pot_soleil", "epouvantail", "parasol"]},
	{"nom": "Le campement des amis", "malle": ["feu", "rondin", "rondin", "tabouret_souche", "tabouret_souche", "table_souche", "lanterne_sol", "lanterne_sol", "hamac", "telescope", "caisse", "service_the", "pile_livres", "totem"]},
	{"nom": "Les vacances à la mer", "malle": ["chaise_longue", "chaise_longue", "parasol", "bac_sable", "table_tropical", "chaise_tropical", "lampe_tropical", "corbeille_fruits", "barque_fleurie", "monstera", "cerf_volant", "totem", "barbecue", "pot_soleil"]},
	{"nom": "Le petit café du coin", "malle": ["table_mediterraneen", "table_mediterraneen", "chaise_mediterraneen", "chaise_mediterraneen", "chaise_mediterraneen", "service_the", "gateau", "parasol", "jardiniere", "jardiniere", "lampions", "bougies", "pot_fleurs", "corbeille_fruits"]},
]
const PATIENCE := 15.0               ## secondes pour répondre à une invitation
const HUNT := 120.0
const STARS := 28
const PLACE := 20.0
const DECO := 240.0
const LOOK := 9.0                    ## temps passé devant chaque coin décoré
const PLOT := 4.2
const PRIZES := [60, 45, 35, 30, 30]
const COLORS := [Color("#ff8d78"), Color("#8f7ce8"), Color("#8cc4f5"), Color("#ffb37a"), Color("#63c9a4")]

var kind := ""                       ## jeu en cours, ou proposé
var step := ""                       ## « invite », « jeu », « coin », « deco », « vote »
var crew: Array = []                 ## numéros des joueurs engagés, dans l'ordre du départ
var score := {}                      ## numéro -> points, anneaux ou étoiles données
var left := 0.0
var theme := {}
var plots := {}                      ## numéro -> place du coin décoré
var showing := 0                     ## coin que l'on note en ce moment

var _asked := {}                     ## côté hôte : réponses à l'invitation
var _done := {}                      ## arrivées de la course : numéro -> secondes, ou -1 si abandon
var _taken := {}
var _notes := {}
var _queue: Array = []
var _first := 0.0
var _clock := 0.0
var _call := {}                      ## côté ami : invitation à montrer dès que l'on est disponible
var _podium := {}                    ## classement à montrer dès que l'on est disponible
var _stars: Array = []               ## [nœud, place, valeur]
var _rings := {}
var _board: Tableau
var _vote: Control


func _setup() -> void:
	_board = Tableau.new()
	_board.games = self
	main.layer.add_child(_board)
	main.layer.move_child(_board, 1)


static func tidy(w: Dictionary) -> void:
	## Des objets prêtés sont restés sur l'île (jeu fermé en plein concours) : ils repartent.
	for id: String in w.poses.keys():
		if w.poses[id].has("pret"):
			w.poses.erase(id)


func clear() -> void:
	if step != "" and step != "invite":
		stop("")


func me() -> int:
	return main.share.me


func playing() -> bool:
	return step in ["jeu", "coin", "deco", "vote"] and me() in crew


func name_of(id: int) -> String:
	return Jeu.state.name if id == me() else String(main.share.friends.get(id, {}).get("nom", "?"))


# --- lancer une partie : côté hôte -----------------------------------------------------------------------------------

func propose(k: String) -> void:
	if not main.share.company() or step != "":
		return
	if Jeu.monde.batiments.is_empty() or not GAMES.has(k):
		return
	kind = k
	step = "invite"
	left = PATIENCE
	crew = [1]
	_asked = {}
	for id: int in main.share._playing():
		_asked[id] = 0
		main.share.link.send(id, Protocole.M.JEU, {"e": "invite", "k": k})
	main.hud.hint("%s : on attend la réponse de tes amis" % GAMES[k].nom, PATIENCE)


func _begin() -> void:
	main.hud.clear_hint()
	for id: int in _asked:
		if _asked[id] == 1 and main.share.friends.has(id):
			crew.append(id)
	if crew.size() < 2:
		_reset()
		main.hud.toast("Personne n'est disponible pour l'instant", Style.icon("amis"))
		return
	score = {}
	_done = {}
	_taken = {}
	_notes = {}
	plots = {}
	_first = 0.0
	_clock = 0.0
	for id: int in crew:
		score[id] = 0
	var d := {}
	match kind:
		"course", "roues":
			d["way"] = main.race.free_way()
		"etoiles":
			d["stars"] = _draw_stars()
		"deco":
			d["theme"] = randi() % THEMES.size()
	_tell({"e": "pars", "k": kind, "c": crew, "d": d})


func _tell(d: Dictionary) -> void:
	## Annonce quelque chose à tous les joueurs engagés, soi compris.
	for id: int in crew.duplicate():
		if id == 1:
			hears(1, d)
		elif main.share.friends.has(id):
			main.share.link.send(id, Protocole.M.JEU, d)


func _to_host(d: Dictionary) -> void:
	if main.share.hosting():
		host_hears(1, d)
	elif main.share.role == "ami":
		main.share.link.send(1, Protocole.M.JEU, d)


func _draw_stars() -> Array:
	## Des étoiles partout où l'on peut marcher depuis la maison, bien espacées. Une sur cinq est rose.
	var out := []
	var from := main.batiments.threshold("maison")
	for t in 900:
		if out.size() >= STARS:
			break
		var p := Vector2(randf_range(-60.0, 60.0), randf_range(-34.0, 34.0))
		if main.walk.blocked(p, 0.4) or out.any(func(s: Array) -> bool: return Vector2(s[0], s[1]).distance_to(p) < 6.0) or not main.walk.connected(from, p):
			continue
		out.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01), 3 if out.size() % 5 == 4 else 1])
	return out


func host_hears(id: int, d: Dictionary) -> void:
	## Ce que disent les joueurs. L'hôte vérifie tout : un numéro inconnu ou hors du jeu est ignoré.
	var e := Protocole.text(d.get("e"), 12)
	if e in ["oui", "non"]:
		if step == "invite" and _asked.has(id):
			_asked[id] = 1 if e == "oui" else -1
		return
	if not id in crew or step == "":
		return
	match e:
		"anneau":
			if step == "jeu" and kind in ["course", "roues"]:
				score[id] = Protocole.num(d.get("n"), int(score.get(id, 0)), Course.WAY.size())
				_tell({"e": "points", "s": score})
		"arrive":
			if step == "jeu" and kind in ["course", "roues"] and not _done.has(id):
				# le temps annoncé doit coller à celui de l'hôte, à deux secondes près
				var t := Protocole.real(d.get("t"), 0.0, 999.0)
				_done[id] = snappedf(clampf(t, _clock - 5.0, _clock), 0.1)
				if _first <= 0.0:
					_first = _clock
				score[id] = Course.WAY.size()
				_tell({"e": "points", "s": score})
		"lache":
			if not _done.has(id):
				_done[id] = -1.0
		"etoile":
			var n := Protocole.num(d.get("n"), 0, _stars.size() - 1, -1)
			if step == "jeu" and kind == "etoiles" and n >= 0 and not _taken.has(n):
				_taken[n] = id
				score[id] = int(score.get(id, 0)) + int(_stars[n][2])
				_tell({"e": "prise", "n": n, "i": id, "s": score})
		"coin":
			var p := Protocole.list(d.get("p"), 2)
			if step == "coin" and p.size() == 2:
				plots[id] = Vector2(Protocole.real(p[0], -70, 70), Protocole.real(p[1], -40, 45))
		"note":
			var n := Protocole.num(d.get("n"), 1, 5)
			if step == "vote" and showing != 0 and id != showing and n > 0:
				_notes.get_or_add(showing, {})[id] = n


func _host_turn(delta: float) -> void:
	left -= delta
	_clock += delta
	match step:
		"invite":
			if left <= 0.0 or not _asked.values().has(0):
				_begin()
		"jeu":
			if kind == "etoiles":
				if left <= 0.0 or _taken.size() >= _stars.size():
					_close()
			elif crew.all(func(id: int) -> bool: return _done.has(id)) or _first > 0.0 and _clock - _first > 60.0 or _clock > 260.0:
				_close()
		"coin":
			if left < -1.5:
				for id: int in crew:
					if not plots.has(id):
						plots[id] = main.player.pos2() if id == 1 else (main.share.friends[id].noeud as Ami).pos2()
				var out := {}
				for id: int in plots:
					out[id] = [plots[id].x, plots[id].y]
				_tell({"e": "deco", "p": out})
		"deco":
			if left <= 0.0:
				_queue = crew.duplicate()
				_next_view()
		"vote":
			if left <= 0.0:
				_next_view()


func _next_view() -> void:
	_queue = _queue.filter(func(id: int) -> bool: return id in crew)
	if _queue.is_empty():
		_close()
		return
	_tell({"e": "vue", "i": _queue.pop_front()})


func _close() -> void:
	## Fin de la partie : on classe, on annonce, on range.
	var rows := []
	match kind:
		"course", "roues":
			var order := crew.duplicate()
			order.sort_custom(func(a: int, b: int) -> bool:
				var ta := float(_done.get(a, -1.0))
				var tb := float(_done.get(b, -1.0))
				if ta >= 0.0 and tb >= 0.0:
					return ta < tb
				return ta >= 0.0 if (ta >= 0.0) != (tb >= 0.0) else int(score[a]) > int(score[b]))
			for id: int in order:
				var t := float(_done.get(id, -1.0))
				rows.append([id, name_of(id), Course.text_time(t) if t >= 0.0 else "%d anneaux" % int(score[id]), t])
		"etoiles":
			var order := crew.duplicate()
			order.sort_custom(func(a: int, b: int) -> bool: return int(score[a]) > int(score[b]))
			for id: int in order:
				rows.append([id, name_of(id), "%d étoile%s" % [score[id], "s" if int(score[id]) > 1 else ""], -int(score[id])])
		"deco":
			var mean := {}
			for id: int in crew:
				var l: Array = _notes.get(id, {}).values()
				mean[id] = l.reduce(func(a: int, b: int) -> int: return a + b, 0) / float(maxi(1, l.size()))
			var order := crew.duplicate()
			order.sort_custom(func(a: int, b: int) -> bool: return mean[a] > mean[b])
			for id: int in order:
				rows.append([id, name_of(id), ("%.1f étoiles sur 5" % mean[id]).replace(".", ","), -snappedf(mean[id], 0.1)])
	_tell({"e": "fin", "k": kind, "r": rows})
	var others: Array = main.share._playing().filter(func(id: int) -> bool: return not id in crew)
	if not rows.is_empty():
		main.share.link.send_all(Protocole.M.JEU, {"e": "info", "t": "%s gagne : %s" % [rows[0][1], GAMES[kind].nom.to_lower()]}, others)
	_reset()


func _take_back(id: int) -> void:
	## Les objets prêtés quittent l'île (ceux d'un joueur, ou tous).
	var gone := {}
	for k: String in Jeu.monde.poses:
		var p := int(Jeu.monde.poses[k].get("pret", 0))
		if p != 0 and (id == 0 or p == id):
			gone[k] = null
	if not gone.is_empty():
		main.share.apply({"poses": gone})
		main.share.hurry()


func lent(id: int, k: String, v: Variant) -> int:
	## Un ami pose, déplace ou range un objet : 1 si c'est un objet prêté dans son coin, 0 si c'est interdit,
	## -1 si cela n'a rien à voir avec le concours.
	var old = Jeu.monde.poses.get(k)
	var was := int(old.get("pret", 0)) if old is Dictionary else 0
	var now := int(v.get("pret", 0)) if v is Dictionary else 0
	if was == 0 and now == 0:
		return -1
	if step != "deco" or was not in [0, id] or v != null and now != id or was == 0 and old != null:
		return 0
	if v == null:
		return 1
	var used := 0
	for q: String in Jeu.monde.poses:
		if q != k and int(Jeu.monde.poses[q].get("pret", 0)) == id and Jeu.monde.poses[q].i == v.i:
			used += 1
	return 1 if used < THEMES[int(theme.n)].malle.count(v.i) and plots.has(id) and (plots[id] as Vector2).distance_to(Vector2(v.x, v.z)) <= PLOT + 0.6 else 0


func drop(id: int) -> void:
	## Un joueur a quitté l'île.
	_asked.erase(id)
	if not id in crew:
		return
	crew.erase(id)
	score.erase(id)
	if not main.share.hosting() or step in ["", "invite"]:
		return
	if kind == "deco":
		_take_back(id)
	if crew.size() < 2:
		_tell({"e": "stop", "t": "Il n'y a plus assez de joueurs"})
	else:
		_tell({"e": "equipe", "c": crew, "s": score})


# --- ce que voit chaque joueur ------------------------------------------------------------------------------------------

func hears(_from: int, d: Dictionary) -> void:
	var e := Protocole.text(d.get("e"), 12)
	match e:
		"invite":
			var k := Protocole.text(d.get("k"), 12)
			if GAMES.has(k) and step == "":
				_call = {"k": k, "t": PATIENCE - 1.0}
				Son.play("message", -4.0)
		"pars":
			_start(d)
		"points", "equipe":
			if d.has("c"):
				crew = Protocole.list(d.c, Protocole.JOUEURS).filter(func(x: Variant) -> bool: return x is int)
			_read_score(d.get("s"))
		"prise":
			_read_score(d.get("s"))
			_star_gone(Protocole.num(d.get("n"), 0, 999, -1), Protocole.num(d.get("i"), 0, 1 << 30))
		"deco":
			_start_deco(Protocole.dict(d.get("p")))
		"vue":
			_look_at(Protocole.num(d.get("i"), 0, 1 << 30))
		"fin":
			_end(d)
		"stop":
			stop(Protocole.text(d.get("t"), 60))
		"info":
			main.hud.toast(Protocole.text(d.get("t"), 60), Style.icon("coupe"))


func _read_score(v: Variant) -> void:
	for id in Protocole.dict(v):
		if id is int:
			score[id] = Protocole.num(v[id], 0, 9999)
	_board.queue_redraw()


func _start(d: Dictionary) -> void:
	kind = Protocole.text(d.get("k"), 12)
	crew = Protocole.list(d.get("c"), Protocole.JOUEURS).filter(func(x: Variant) -> bool: return x is int)
	if not GAMES.has(kind) or not me() in crew:
		kind = ""
		return
	var data := Protocole.dict(d.get("d"))
	_call = {}
	score = {}
	for id: int in crew:
		score[id] = 0
	main.close_windows()
	main.news.clear()
	main.hud.clear_hint()
	match kind:
		"course", "roues":
			step = "jeu"
			left = 0.0
			var way: Array[Vector2] = []
			for p in Protocole.list(data.get("way"), 40):
				if p is Array and p.size() == 2:
					way.append(Vector2(Protocole.metre(p[0]), Protocole.metre(p[1])))
			main.race.start_with(way, crew.find(me()), crew.size(), kind == "roues")
		"etoiles":
			step = "jeu"
			left = HUNT
			_go_out()
			_show_stars(Protocole.list(data.get("stars"), 60))
			main.hud.hint("Cours ramasser les étoiles ! Les roses comptent triple.", 5.0)
			Son.play("gong", -4.0)
		"deco":
			step = "coin"
			left = PLACE
			theme = {"n": Protocole.num(data.get("theme"), 0, THEMES.size() - 1)}
			_go_out()
			main.news.push(THEMES[int(theme.n)].nom, Style.icon("palette"), [[Style.icon("drapeau"), "Place-toi là où tu veux décorer"], [Style.icon("coffre"), "Une malle d'objets prêtés t'attend"]], Style.LAVANDE, 6.0)
			main.hud.hint("Choisis ton coin : va à l'endroit que tu veux décorer", PLACE)
	_board.queue_redraw()


func _go_out() -> void:
	## Tout se joue dehors.
	if main.inside:
		main._leave_room_now()
	if main.player.sitting:
		main._stand_up()
	main._start_controls()


func _process(delta: float) -> void:
	if main == null or main.share == null or main.share.role == "":
		return
	if not _call.is_empty():
		_call.t -= delta
		if _call.t <= 0.0:
			_call = {}
		elif main.mode == Main.Mode.JEU and not main._busy and main.panel == null:
			_ask(_call.k)
			_call = {}
	if not _podium.is_empty() and main.mode == Main.Mode.JEU and not main._busy and main.panel == null:
		main._open_panel(PodiumPanel.new(self, _podium))
		_podium = {}
	if step == "":
		return
	if main.share.hosting():
		_host_turn(delta)
	else:
		left -= delta
	match step:
		"jeu":
			if kind == "etoiles":
				_hunt(delta)
		"coin":
			if left <= 0.0 and not plots.has(me()):
				plots[me()] = main.player.pos2()
				_to_host({"e": "coin", "p": [main.player.pos2().x, main.player.pos2().y]})


func _ask(k: String) -> void:
	var q := Question.new("%s lance : %s" % [main.share.host_name, GAMES[k].nom.to_lower()], GAMES[k].texte, "Je joue !", "Pas cette fois")
	q.answered.connect(func(ok: bool) -> void: _to_host({"e": "oui" if ok else "non"}))
	main._open_panel(q)


# --- course ------------------------------------------------------------------------------------------------------------------

func ring(n: int) -> void:
	_to_host({"e": "anneau", "n": n})


func arrived(t: float) -> void:
	_to_host({"e": "arrive", "t": t})
	main.hud.hint("Bien joué ! On attend les autres à l'arrivée", 60.0)


func gave_up() -> void:
	if playing():
		_to_host({"e": "lache"})


# --- chasse aux étoiles --------------------------------------------------------------------------------------------------------

static var _mesh: ArrayMesh


static func star_mesh() -> ArrayMesh:
	if _mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring := []
		for k in 10:
			ring.append(Vector3(sin(k * PI / 5.0), cos(k * PI / 5.0), 0.0) * (0.34 if k % 2 == 0 else 0.17))
		for side: float in [1.0, -1.0]:
			for k in 10:
				var a: Vector3 = ring[k]
				var b: Vector3 = ring[(k + 1) % 10]
				var tip := Vector3(0, 0, 0.13 * side)
				var tri := [tip, a, b] if side < 0.0 else [tip, b, a]
				var n := ((tri[2] - tri[0]) as Vector3).cross(tri[1] - tri[0]).normalized()
				for v: Vector3 in tri:
					st.set_normal(n)
					st.add_vertex(v)
		_mesh = st.commit()
	return _mesh


func _show_stars(l: Array) -> void:
	_clear_stars()
	for s in l:
		if not s is Array or s.size() != 3:
			continue
		var p := Vector2(Protocole.metre(s[0]), Protocole.metre(s[1]))
		var worth := Protocole.num(s[2], 1, 3, 1)
		var n := MeshInstance3D.new()
		n.mesh = star_mesh()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#ffd24a") if worth == 1 else Color("#ff86c0")
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 0.55
		m.roughness = 0.35
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.world.add_child(n)
		n.position = Vector3(p.x, main.walk.height(p.x, p.y) + 0.75, p.y)
		n.scale = Vector3.ONE * (1.0 if worth == 1 else 1.25)
		_stars.append([n, p, worth])


func _clear_stars() -> void:
	for s: Array in _stars:
		if is_instance_valid(s[0]):
			s[0].queue_free()
	_stars.clear()


func _hunt(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var at := main.player.pos2()
	for k in _stars.size():
		var n: MeshInstance3D = _stars[k][0] if is_instance_valid(_stars[k][0]) else null
		if not is_instance_valid(n) or not n.visible:
			continue
		n.rotation.y = t * 1.8 + k
		n.position.y += sin(t * 2.6 + k) * 0.0025
		if not main.inside and (_stars[k][1] as Vector2).distance_to(at) < 0.95 and main.mode == Main.Mode.JEU:
			# elle disparaît tout de suite chez nous ; l'hôte dira à qui elle revient
			n.visible = false
			main.fx.burst("etoile", n.position, 10)
			Son.play("tic", -2.0, 1.0 + randf() * 0.3)
			Settings.vibrate(18)
			_to_host({"e": "etoile", "n": k})


func _star_gone(k: int, who: int) -> void:
	if k < 0 or k >= _stars.size():
		return
	var n: MeshInstance3D = _stars[k][0] if is_instance_valid(_stars[k][0]) else null
	if is_instance_valid(n):
		if n.visible and who != me():
			main.fx.burst("etoile", n.position, 6)
		n.visible = false


# --- concours de décoration -------------------------------------------------------------------------------------------------------

func _start_deco(p: Dictionary) -> void:
	step = "deco"
	left = DECO
	plots = {}
	for id in p:
		var v := Protocole.list(p[id], 2)
		if id is int and v.size() == 2:
			plots[id] = Vector2(Protocole.metre(v[0]), Protocole.metre(v[1]))
	_draw_plots()
	if not plots.has(me()):
		return
	var kit := {}
	for it: String in THEMES[int(theme.n)].malle:
		if Db.items.has(it):
			kit[it] = int(kit.get(it, 0)) + 1
	Jeu.malle = kit
	main.chantier.fence = {"c": plots[me()], "r": PLOT, "qui": me(), "nom": THEMES[int(theme.n)].nom}
	main.close_windows()
	main.hud.clear_hint()
	main._start_controls()
	Son.play("gong", -4.0)
	main.chantier.open()


func _draw_plots() -> void:
	## Un cercle au sol, à la couleur de chaque joueur.
	for id in _rings:
		_rings[id].queue_free()
	_rings.clear()
	for id: int in plots:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in 65:
			var a := TAU * k / 64.0
			for r: float in [PLOT - 0.06, PLOT + 0.06]:
				var q: Vector2 = plots[id] + Vector2(cos(a), sin(a)) * r
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(q.x, main.walk.height(q.x, q.y) + 0.06, q.y))
		var n := MeshInstance3D.new()
		n.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = color_of(id)
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.world.add_child(n)
		_rings[id] = n


func color_of(id: int) -> Color:
	return COLORS[maxi(0, crew.find(id)) % COLORS.size()]


func _end_deco() -> void:
	Jeu.malle = null
	main.chantier.fence = {}
	if main.chantier.active:
		main.chantier.close()


func _look_at(id: int) -> void:
	## La caméra s'arrête devant le coin de quelqu'un : tout le monde le regarde, les autres le notent.
	if step == "deco":
		_end_deco()
		main.close_windows()
	step = "vote"
	left = LOOK
	showing = id
	main.mode = Main.Mode.CINEMATIQUE
	main.player.locked = true
	main.hud.set_visible_hud(false)
	var c: Vector2 = plots.get(id, main.player.pos2())
	var g := Vector3(c.x, main.walk.height(c.x, c.y) + 0.5, c.y)
	# on tourne autour jusqu'à trouver une vue dégagée
	var best := 0.0
	var clear_ := 99
	for k in 8:
		var a := k * PI / 4.0
		var n := main._hidden(g + Vector3(sin(a) * 9.0, 5.4, cos(a) * 9.0), g)
		if n < clear_:
			clear_ = n
			best = a
	main.cam.set_shot(g + Vector3(sin(best) * 9.0, 5.4, cos(best) * 9.0), g, 44.0)
	_vote_ui()
	Son.play("ui_ouvrir", -6.0)
	_board.queue_redraw()


func _vote_ui() -> void:
	if _vote:
		_vote.queue_free()
	_vote = Control.new()
	_vote.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.layer.add_child(_vote)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.name = "Etoiles"
	_vote.add_child(h)
	var mine := showing == me()
	var t := Style.title("Le coin %s" % Style.de(name_of(showing)) if not mine else "Ton coin : les autres te notent", 40, Color.WHITE)
	t.add_theme_color_override("font_outline_color", Style.NUIT)
	t.add_theme_constant_override("outline_size", 14)
	t.name = "Titre"
	_vote.add_child(t)
	if not mine:
		for k in 5:
			var b := Bouton.disc("etoile", 88.0, Style.CREME, Style.NUIT_DOUX)
			b.set_meta("note", k + 1)
			b.pressed.connect(func() -> void:
				_to_host({"e": "note", "n": k + 1})
				for o in h.get_children():
					var on: bool = int(o.get_meta("note")) <= k + 1
					o.color = Style.SOLEIL if on else Style.CREME
					o.ink = Color.WHITE if on else Style.NUIT_DOUX
					o.queue_redraw())
			h.add_child(b)
	await get_tree().process_frame
	if _vote == null or not is_instance_valid(h):
		return
	var s := _vote.size
	h.position = Vector2((s.x - h.size.x) * 0.5, s.y - h.size.y - 28.0)
	t.position = Vector2((s.x - t.size.x) * 0.5, h.position.y - t.size.y - 14.0)


# --- fin ------------------------------------------------------------------------------------------------------------------------------

func _end(d: Dictionary) -> void:
	var rows := []
	for r in Protocole.list(d.get("r"), Protocole.JOUEURS):
		if r is Array and r.size() == 4 and r[0] is int:
			rows.append([r[0], Protocole.text(r[1], Protocole.NOM_MAX), Protocole.text(r[2], 30), Protocole.real(r[3], -9999, 9999)])
	var k := kind
	var colors := {}
	for id: int in crew:
		colors[id] = color_of(id)
	stop("")
	if rows.is_empty() or not GAMES.has(k):
		return
	var rank := 0
	for i in rows.size():
		if rows[i][0] == me():
			rank = i
			while rank > 0 and rows[rank - 1][3] == rows[i][3]:
				rank -= 1                 # même résultat, même place
	Jeu.stat("jeux_amis")
	Son.play("bravo", -2.0)
	_podium = {"k": k, "r": rows, "gain": Loisirs.pay(PRIZES[rank]), "couleurs": colors}


func stop(text: String) -> void:
	## Range tout ce que le jeu affichait et rend la main.
	var was := step
	if was == "":
		return
	var racing := main.race.running
	step = ""
	if kind == "deco" and main.share.hosting():
		_take_back(0)                    # de quelque façon que le concours se termine, la malle repart
	if racing:
		main.race.stop("")
	_end_deco()
	_clear_stars()
	for id in _rings:
		_rings[id].queue_free()
	_rings.clear()
	if _vote:
		_vote.queue_free()
		_vote = null
	if was == "vote":
		main.cam.clear_shot(true)
		main._start_controls()
	main.hud.clear_hint()
	if text != "":
		main.hud.toast(text, Style.icon("amis"))
	if not main.share.hosting():
		_reset()
	_board.queue_redraw()


func _reset() -> void:
	step = ""
	kind = ""
	crew = []
	showing = 0
	plots = {}
	_asked = {}
	_board.queue_redraw()


func leave() -> void:
	## La liaison se ferme : plus de jeu, plus d'invitation.
	stop("")
	_reset()
	_call = {}
	_podium = {}


class Tableau extends Control:
	## Bandeau du haut : temps restant, joueurs et points.
	var games: JeuxAmis
	var _t := 0.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t -= delta
		var on := games.playing()
		if on != visible:
			visible = on
		if on and _t <= 0.0:
			_t = 0.2
			queue_redraw()

	func _draw() -> void:
		if not games.playing():
			return
		var fs := Style.ts(23)
		var y := 16.0
		var chips := []
		var w := 0.0
		for id: int in games.crew:
			var points := "" if games.kind == "deco" else str(int(games.score.get(id, 0)))
			var t := games.name_of(id) + ("  " + points if points != "" else "")
			var tw := Style.F_FORT.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			chips.append([t, tw, games.color_of(id)])
			w += tw + 44.0
		var x := (size.x - w) * 0.5
		for c: Array in chips:
			var r := Rect2(x, y, c[1] + 34.0, fs + 18.0)
			draw_style_box(Style.box(c[2], 18, 0, 4), r)
			draw_string(Style.F_FORT, Vector2(r.position.x + 17.0, r.end.y - fs * 0.42 - 2.0), Langue.t(c[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
			x += c[1] + 44.0
		if games.left > 0.0 and games.step != "vote":
			var big := Style.ts(44)
			var t := "%d:%02d" % [int(ceilf(games.left)) / 60, int(ceilf(games.left)) % 60]
			var tw := Style.F_TITRE.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
			var p := Vector2((size.x - tw) * 0.5, y + fs + 24.0 + big * 0.85)
			draw_string_outline(Style.F_TITRE, p, Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, big, 14, Style.NUIT)
			draw_string(Style.F_TITRE, p, Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color.WHITE if games.left > 10.0 else Style.SOLEIL)
