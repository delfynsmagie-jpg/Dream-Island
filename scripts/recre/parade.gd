class_name Parade
extends JeuChacun
## La parade : chacun sur son char décoré, on fait le tour de la ville sous les confettis. Devant chaque groupe du public, une bulle dit ce qu'il
## attend : un coup de klaxon, des confettis, ou un grand salut. Bien répondu, il envoie des cœurs.
## Les chars avancent tout seuls, à la même heure sur tous les téléphones (voir Defile) ; on ne s'envoie que ses gestes et ses cœurs.

const GESTES := [["klaxon", "sifflet", "Klaxon"], ["confettis", "joie", "Confettis"], ["salut", "salut", "Saluer"]]
const RECUL := 5.2                   ## la caméra suit le char à cette distance, sur le même chemin : devant le char suivant, au-dessus de lui
const AVANT := 7.2                   ## mètres avant le groupe où il commence à demander
const APRES := 1.4
const COEURS := 10
const VITE_ := 5                     ## en plus, quand on répond tout de suite
const FIN := 2.6                     ## le temps du bouquet final
## facile, normal, difficile : demandes par groupe ; ce que font les habitants
const RANGS := [{"n": 1, "eux": 0.55}, {"n": 2, "eux": 0.68}, {"n": 3, "eux": 0.82}]

var show_: Defile
var rows: Array = []                 ## dans l'ordre du cortège, la clé de chacun
var pad: Manette
var asks: Array = []                 ## groupe -> [geste, geste…]
var answered := {}                   ## « groupe:n » -> vrai
var good := 0
var late := 0

var _mine := 0                       ## mon rang dans le cortège
var _wait := 0.0
var _eye := Vector3.INF
var _bots := {}                      ## « char:groupe » déjà compté
var _end := false
var _hid: Array = []


func _prepare(d: Dictionary) -> void:
	full = 5 if crew.size() <= 5 else 12
	limit = Defile.lasts() + FIN
	plate = 420.0
	word_y = 176.0
	# ici, les habitants sont sur leurs chars : pas de copains à pied
	var bots: Array = d.get("qui", []).slice(0, maxi(0, full - crew.size()))
	if bots.size() < full - crew.size():
		bots = recess.players(full - crew.size())
	var g := RandomNumberGenerator.new()
	g.seed = ("parade:%d" % int(d.get("graine", 0))).hash()
	var chars := []
	var given: Dictionary = d.get("chars", {})
	for id: int in crew:
		rows.append(str(id))
		chars.append({"deco": Char.mine() if id == recess.me() else Char.clean(given.get(id, [])), "look": _look_of(id), "id": id})
	for k in bots.size():
		rows.append("b%d" % k)
		chars.append({"deco": Char.draw(g), "habitant": bots[k]})
	_mine = rows.find(my_key())
	show_ = Defile.new()
	show_.setup(main, chars)
	marks.append(show_)
	for key: String in rows:
		points[key] = 0
	for k in Defile.PUBLIC.size():
		asks.append(range(int(RANGS[rank].n)).map(func(_j: int) -> int: return g.randi_range(0, 2)))
	main.player.avatar.visible = false
	for id: int in crew:
		var a := friend(id)
		if a:
			a.aside = true
			_hid.append(a)
	pad = Manette.new()
	pad.stick_off = true
	pad.add_key("klaxon", GESTES[0][1], Style.CORAIL, 74, Vector2(112, 300), GESTES[0][2])
	pad.add_key("confettis", GESTES[1][1], Style.SOLEIL.darkened(0.04), 84, Vector2(132, 116), GESTES[1][2])
	pad.add_key("salut", GESTES[2][1], Style.CIEL, 70, Vector2(310, 96), GESTES[2][2])
	pad.hit.connect(func(id: String) -> void: _do(["klaxon", "confettis", "salut"].find(id)))
	pad.visible = false
	add_child(pad)
	move_child(pad, 0)
	main.cam.pilot = _camera
	_ride()


func _look_of(id: int) -> Dictionary:
	if id == recess.me():
		return main.player.avatar.look.duplicate(true)
	var a := friend(id)
	return a.avatar.look.duplicate(true) if a else main.player.avatar.look.duplicate(true)


func keys() -> Array:
	return rows.duplicate()          # le classement trie ce qu'on lui donne ; l'ordre du cortège, lui, ne bouge pas


func body(key: String) -> Node3D:
	var k := rows.find(key)
	return show_.floats[k] if k >= 0 else null


func name_key(key: String) -> String:
	if key.begins_with("b"):
		return Db.habitants[show_.who[rows.find(key)].habitant].nom
	return name_of(int(key))


func townsfolk() -> Array:
	return show_.who.filter(func(c: Dictionary) -> bool: return c.has("habitant")).map(func(c: Dictionary) -> String: return c.habitant)


func my_start() -> Array:
	var tr := show_.spot(_mine, 0.0)
	return [tr.origin, tr.x]


func covers(p: Vector2) -> bool:
	## Personne au milieu de la route.
	var q := Defile.line().get_closest_point(p)
	return p.distance_to(q) < 1.7


func cheers(_c: Copain, _res: Dictionary) -> bool:
	return false


func go() -> void:
	super()
	main.hud.set_visible_hud(false)
	pad.visible = true
	say("En avant la parade !", 2.2, SOLEIL)


func _exit_tree() -> void:
	for a: Variant in _hid:
		if is_instance_valid(a):
			(a as Ami).aside = false
	_hid.clear()
	super()


func _camera(delta: float) -> Array:
	## Au-dessus du chemin que mon char vient de suivre, un peu de côté : on le voit en entier, le suivant devant, et le public qui arrive.
	var f := show_.floats[_mine]
	var p := f.position
	var d := Vector3(sin(f.rotation.y), 0, cos(f.rotation.y))
	var s := show_.at(_mine, t)
	var l := Defile.line()
	var q := l.sample_baked(maxf(0.0, s - RECUL))
	var from := Vector3(q.x, p.y, q.y)
	if s < RECUL:
		var q2 := l.sample_baked(1.0)
		from -= Vector3(q2.x - q.x, 0, q2.y - q.y).normalized() * (RECUL - s)
	var way := (p - from).normalized()
	var to := from - Vector3(way.z, 0, -way.x) * 1.5 + Vector3(0, 4.5, 0)
	_eye = to if _eye == Vector3.INF or _eye.distance_to(to) > 14.0 else _eye.lerp(to, 1.0 - exp(-delta * 2.4))
	return [_eye, p + d * 1.5 + Vector3(0, 1.4, 0), 56.0]


func _ride() -> void:
	## Le vrai joueur suit son char : la ville autour de lui reste la bonne, et les autres savent où il est.
	var f := show_.floats[_mine]
	main.player.teleport(Vector2(f.position.x, f.position.z), Vector2(sin(f.rotation.y), cos(f.rotation.y)))
	main.player.locked = true


# --- pendant la parade ------------------------------------------------------------------------------------------------------------------------------

func asking(k: int) -> Array:
	## Ce que demande le public à ce char en ce moment : [groupe, numéro de la demande, avancée de 0 à 1], ou rien.
	var s := show_.at(k, t)
	var n: int = RANGS[rank].n
	for g in Defile.PUBLIC.size():
		var x := s - (float(Defile.stops()[g]) - AVANT)
		var long := AVANT + APRES
		if x >= 0.0 and x < long:
			var u := x / long * n
			return [g, mini(int(u), n - 1), fposmod(u, 1.0)]
	return []


func _process(delta: float) -> void:
	super(delta)
	if not running and is_instance_valid(show_):
		show_.show_at(t, minf(delta, 0.1))


func _turn(delta: float) -> void:
	show_.show_at(minf(t, Defile.lasts()), delta)
	_ride()
	_wait = maxf(0.0, _wait - delta)
	if boss:
		_others()
		_spread(delta)
	if t >= Defile.lasts() and not _end:
		_end = true
		say("Bravo ! Quelle parade !", 2.4, SOLEIL)
		Son.play("artifice", -4.0)
		for k in show_.floats.size():
			main.fx.burst("confettis", show_.floats[k].position + Vector3(0, 2.4, 0), 24)
	if boss and t >= limit:
		if not alone():
			recess.tell({"e": "fini", "p": points})
		over()


func _do(g: int) -> void:
	## Un geste : on le fait toujours ; s'il est attendu, le public répond.
	if not running or _wait > 0.0 or g < 0:
		return
	_wait = 0.45
	show_.act_of(_mine, g)
	if not alone():
		recess.tell({"e": "geste", "g": g})
	var a := asking(_mine)
	if a.is_empty() or answered.has("%d:%d" % [a[0], a[1]]):
		return
	if int(asks[a[0]][a[1]]) != g:
		say("Le public voulait autre chose", 1.1, Color("#ffd0c4"))
		Son.play("borne_rate", -9.0)
		return
	answered["%d:%d" % [a[0], a[1]]] = true
	good += 1
	var n := COEURS + (VITE_ if float(a[2]) < 0.45 else 0)
	give(my_key(), n)
	say("+%d" % n if n > COEURS else "+%d, bravo !" % n, 1.0, Color("#ffb3c8"))
	Son.play("coeur", -3.0, 1.0 + 0.03 * mini(good, 12))
	Settings.vibrate(20)
	var p: Vector2 = Defile.PUBLIC[a[0]]
	main.fx.burst("coeur", Vector3(p.x, main.walk.height(p.x, p.y) + 1.5, p.y), 12)
	main.fx.burst("confettis", Vector3(p.x, main.walk.height(p.x, p.y) + 1.9, p.y), 14)
	if not boss:
		recess.tell({"e": "coeurs", "n": int(points[my_key()])})
	elif not alone():
		recess.tell({"e": "points", "p": points})


func _others() -> void:
	## Les habitants aussi répondent au public, plus ou moins bien.
	for k in rows.size():
		if not String(rows[k]).begins_with("b"):
			continue
		var a := asking(k)
		if a.is_empty() or float(a[2]) < 0.35 or _bots.has("%d:%d:%d" % [k, a[0], a[1]]):
			continue
		_bots["%d:%d:%d" % [k, a[0], a[1]]] = true
		if randf() < float(RANGS[rank].eux):
			var g := int(asks[a[0]][a[1]])
			give(rows[k], COEURS + (VITE_ if randf() < 0.4 else 0))
			show_.act_of(k, g)
			if not alone():
				recess.tell({"e": "geste", "g": g, "k": k, "p": points})


# --- à plusieurs ----------------------------------------------------------------------------------------------------------------------------------

func hears(from: int, d: Dictionary) -> void:
	match Protocole.text(d.get("e"), 12):
		"suite":
			if not boss:
				_follow_boss(d)
		"geste":
			var k := rows.find(str(from))
			if from == int(crew[0]) and d.has("k"):
				k = Protocole.num(d.get("k"), 0, rows.size() - 1)
				hear_points(d.get("p"))
			show_.act_of(k, Protocole.num(d.get("g"), 0, 2))
		"coeurs":
			if boss and running:
				# pas plus que ce que le public a pu demander jusqu'ici
				var most: int = int(RANGS[rank].n) * (COEURS + VITE_) * Defile.PUBLIC.size()
				var n := Protocole.num(d.get("n"), 0, most)
				if n > int(points.get(str(from), 0)):
					give(str(from), mini(n, int(points.get(str(from), 0)) + COEURS + VITE_))
					recess.tell({"e": "points", "p": points})
		"points":
			if not boss:
				var mine := int(points.get(my_key(), 0))
				hear_points(d.get("p"))
				points[my_key()] = maxi(mine, int(points[my_key()]))
		"fini":
			if not boss and running:
				over()


func left_by(id: int) -> void:
	## Son char continue, tout seul : le cortège ne se déforme pas.
	crew.erase(id)


func lead() -> void:
	super()
	for k in rows.size():                # ce que le public demande en ce moment aux habitants a déjà été compté
		var a := asking(k)
		if not a.is_empty():
			_bots["%d:%d:%d" % [k, a[0], a[1]]] = true


# --- le résultat -------------------------------------------------------------------------------------------------------------------------------------

func result() -> Dictionary:
	var all := int(RANGS[rank].n) * Defile.PUBLIC.size()
	var part := float(good) / all
	var k := rank_of(my_key())
	var s := 3 if part >= 0.85 else 2 if part >= 0.60 else 1 if part >= 0.30 else 0
	var l := [["coeur", "%d cœur%s du public" % [int(points[my_key()]), "s" if int(points[my_key()]) > 1 else ""]]]
	l.append(["amis", "%d demande%s sur %d" % [good, "s" if good > 1 else "", all]])
	l.append_array(podium("cœur").slice(0, 2))
	return {"etoiles": s, "part": part, "mot": "", "gros": "Coup de cœur du public !" if k == 1 else place_big(k, rows.size()), "lignes": l, "gagne": k == 1}


# --- affichage -----------------------------------------------------------------------------------------------------------------------------------------

func _paint() -> void:
	var c := _plate(420.0)
	draw_texture_rect(Style.icon("coeur"), Rect2(c.x - 180, c.y - 24, 48, 48), false, Color("#ff7f97"))
	draw_string(Style.F_TITRE, Vector2(c.x - 122, c.y + 13), str(int(points.get(my_key(), 0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Style.NUIT)
	# le tour de la ville, et où j'en suis
	var a := c.x - 24.0
	var b := c.x + 176.0
	draw_line(Vector2(a, c.y), Vector2(b, c.y), Color(Style.NUIT, 0.14), 11.0, true)
	var long := Defile.line().get_baked_length() - Defile.depart()
	for g in Defile.PUBLIC.size():
		var q := clampf((float(Defile.stops()[g]) - Defile.depart()) / long, 0.0, 1.0)
		var done := range(int(RANGS[rank].n)).all(func(j: int) -> bool: return answered.has("%d:%d" % [g, j]))
		draw_circle(Vector2(lerpf(a, b, q), c.y), 8.0, Color("#ff7f97") if done else Color(Style.NUIT, 0.22), true, -1.0, true)
	var me := clampf((show_.at(_mine, t) - Defile.depart()) / long, 0.0, 1.0)
	draw_circle(Vector2(lerpf(a, b, me), c.y), 14.0, Color.WHITE, true, -1.0, true)
	draw_circle(Vector2(lerpf(a, b, me), c.y), 10.5, Style.LAVANDE, true, -1.0, true)
	if running:
		_demand()
	_board()


func _demand() -> void:
	## La bulle du public : ce qu'il attend de moi, et le temps pour le faire.
	var x := asking(_mine)
	for k: Dictionary in pad.keys.values():
		k.on = true
	if x.is_empty() or answered.has("%d:%d" % [x[0], x[1]]):
		return
	var g := int(asks[x[0]][x[1]])
	var p: Vector2 = Defile.PUBLIC[x[0]]
	var at := over_head(Vector3(p.x, main.walk.height(p.x, p.y) + 2.0, p.y))
	at.x = clampf(at.x, 370.0, size.x - 420.0)      # ni sous le tableau, ni sous les boutons
	at.y = clampf(at.y, 210.0, size.y * 0.62)
	var z := 1.0 + 0.06 * sin(_clock * 9.0)
	var r := 58.0 * z
	var col: Color = pad.keys[["klaxon", "confettis", "salut"][g]].col
	draw_colored_polygon(PackedVector2Array([at + Vector2(-18, r - 8), at + Vector2(18, r - 8), at + Vector2(0, r + 26)]), Style.CREME)
	draw_circle(at, r + 6.0, Style.CREME, true, -1.0, true)
	draw_arc(at, r + 1.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - float(x[2])), 48, col, 8.0, true)
	draw_circle(at, r - 9.0, col, true, -1.0, true)
	draw_texture_rect(Style.icon(GESTES[g][1]), Rect2(at - Vector2(32, 32) * z, Vector2(64, 64) * z), false, Color.WHITE)
	_text(Style.F_TITRE, String(GESTES[g][2]) + " !", at + Vector2(0, -r - 22.0), 30, Color.WHITE)
