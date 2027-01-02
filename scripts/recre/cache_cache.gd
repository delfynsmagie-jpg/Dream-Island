class_name CacheCache
extends PartieRecre
## Le cache-cache dans le parc de Belle-Étoile. Deux façons de jouer : on cherche les autres, ou l'on se cache et un habitant nous cherche.
## On se cache dans quelque chose : un buisson, un tonneau, un carton, un tas de feuilles, une petite tente. Rien n'est caché ailleurs.
## À plusieurs, celui qui lance la partie la mène ; les autres se cachent.

const PARC := Rect2(-51.5, -43.0, 43.0, 20.0)      ## au nord des maisons : de plus près, leurs toits cacheraient tout
const CAMP := Vector2(-24.5, -28.6)
const SORTES := ["buisson", "tonneau", "carton", "feuilles", "tente"]
## facile, normal, difficile : cachettes, copains cachés, durée quand on cherche, durée quand on se cache ; puis le chercheur : son allure, sa vue, son angle,
## le temps qu'il réfléchit entre deux cachettes, et combien il en ouvre avant de tomber sur un vrai joueur (être trouvé d'entrée, ce n'est pas du jeu)
const RANGS := [
	{"places": 12, "copains": 5, "cherche": 125.0, "cache": 60.0, "v": 2.25, "vue": 5.0, "angle": 28.0, "pense": 2.0, "loin": 6},
	{"places": 14, "copains": 6, "cherche": 120.0, "cache": 75.0, "v": 2.5, "vue": 5.7, "angle": 31.0, "pense": 1.5, "loin": 5},
	{"places": 16, "copains": 7, "cherche": 115.0, "cache": 90.0, "v": 2.9, "vue": 6.8, "angle": 36.0, "pense": 0.9, "loin": 3},
]
const COMPTE := [6.0, 14.0]          ## le chercheur compte : seul, il ferme les yeux six secondes ; pour se cacher, on en a quatorze
const PRES := 1.75                   ## on ouvre une cachette de cette distance
const ATTRAPE := 1.05
const ETOILES := 5                   ## étoiles d'or à oser ramasser quand on se cache
const RIRES := ["Hi hi !", "Chut…", "Hé hé…", "Pfff…"]

var seeking := true                  ## c'est moi qui cherche
var spots: Array[Dictionary] = []    ## {p, k, n, i, qui, vu, id}
var hidden_in := -1                  ## la cachette où je suis
var caught := false
var count := 6.0                     ## le chercheur compte encore
var seeker: Copain
var found := 0
var stars := 0                       ## étoiles d'or ramassées
var where := {}                      ## joueur -> cachette où il est, -1 dehors
var out := {}                        ## joueurs trouvés
var spying := false                  ## il m'a vu

var _golds: Array[Dictionary] = []   ## {p, n, id}
var _gold_id := 0
var _gold_in := 3.0
var _far := 0.0
var _giggle := 4.0
var _move_in := 17.0
var _push := 0.0
var _state := "compte"               ## chercheur habitant : compte, va, regarde, court
var _aim := -1
var _look := 0.0
var _seen := {}                      ## joueur -> secondes sous les yeux du chercheur
var _lost := 0.0
var _hunted := 0
var _last := Vector2.ZERO
var _repath := 0.0
var _cone: MeshInstance3D
var _cone_mesh: ImmediateMesh
var _limits: MeshInstance3D
var _busy := 0.0
var _checked := 0
var _opened := 0                     ## cachettes que l'habitant a déjà ouvertes
var _tell := 0.0


func covers(p: Vector2) -> bool:
	return PARC.grow(1.0).has_point(p)


func _prepare(d: Dictionary) -> void:
	acts = ["cachette"]
	word_y = 196.0
	seeking = kind == "cherche" and boss
	var r: Dictionary = RANGS[rank]
	limit = float(r.cherche if kind == "cherche" else r.cache)
	count = COMPTE[0] if kind == "cherche" and alone() else COMPTE[1]
	var l: Array = d.get("places", [])
	if l.is_empty():
		l = draw_places(main, int(r.places))
	for s: Array in l:
		_add_spot(Vector2(s[0], s[1]), clampi(int(s[2]), 0, SORTES.size() - 1), float(s[3]))
	for id: int in crew:
		where[id] = -1
	_chalk()
	var who: Array = d.get("qui", [])
	if who.is_empty():
		who = recess.players(int(r.copains) + 1)
	if kind == "cache":
		seeker = Copain.make(main, who[0], CAMP, Vector2(0.2, -1))
		seeker.pace = float(r.v)
		pals.append(seeker)
		_cone_mesh = ImmediateMesh.new()
		_cone = MeshInstance3D.new()
		_cone.mesh = _cone_mesh
		_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		_cone.material_override = m
		main.world.add_child(_cone)
		marks.append(_cone)
	# les copains se cachent, chacun dans la sienne ; à plusieurs, il y en a moins, mais il y en a toujours
	var n: int = d.get("nb", maxi(2, int(r.copains) - maxi(0, crew.size() - 1)))
	var places: Array = d.get("ou", [])
	if places.is_empty():
		places = range(spots.size())
		places.shuffle()
	for k in mini(n, mini(who.size() - 1, places.size() - 2)):
		var a := TAU * k / maxf(1.0, n) + 0.4
		var at := CAMP + Vector2(sin(a), cos(a)) * 1.9
		if main.walk.blocked(at, 0.25):
			at = CAMP + Vector2(sin(a), cos(a)) * 1.1
		var c := Copain.make(main, who[k + 1], at, -Vector2(sin(a), cos(a)))
		c.job = {"n": int(places[k]), "trouve": false}
		c.pace = randf_range(3.7, 4.4)
		pals.append(c)


func hiders() -> Array:
	return pals.filter(func(c: Copain) -> bool: return c != seeker)


func total() -> int:
	## Ceux qu'il faut trouver : les copains et les vrais joueurs qui se cachent.
	return hiders().size() + (crew.size() - 1 if kind == "cherche" else crew.size())


# --- les cachettes ------------------------------------------------------------------------------------------------------------------------

static func draw_places(m: Main, n: int) -> Array:
	## Des endroits libres du parc, bien espacés, que l'on peut tous rejoindre à pied. Jamais deux fois les mêmes.
	var l := []
	for wide: float in [5.6, 4.6, 3.6]:
		for t_ in 500:
			if l.size() >= n:
				break
			var p := Vector2(randf_range(PARC.position.x + 1.5, PARC.end.x - 1.5), randf_range(PARC.position.y + 1.5, PARC.end.y - 1.5))
			if p.distance_to(CAMP) < 5.5 or m.walk.blocked(p, 0.95) or l.any(func(s: Array) -> bool: return Vector2(s[0], s[1]).distance_to(p) < wide):
				continue
			if m.data.street(p.x, p.y) == 0 or not m.walk.connected(CAMP, p) or not _room_around(m, p):
				continue
			l.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01), l.size() % SORTES.size(), snappedf(randf_range(-0.6, 0.6), 0.01)])
	return l


static func _room_around(m: Main, p: Vector2) -> bool:
	## On peut s'en approcher d'au moins cinq côtés sur huit : personne ne reste coincé en sortant.
	var n := 0
	for k in 8:
		if not m.walk.blocked(p + Vector2.from_angle(TAU * k / 8.0) * 1.15, 0.25):
			n += 1
	return n >= 5


func _add_spot(p: Vector2, k: int, yaw: float) -> void:
	var node := thing(SORTES[k], p, yaw)
	# un cercle de lumière au sol : on reconnaît de loin ce dans quoi on peut se cacher
	var light := Pickups.ring(node.position, main.data.normal(p.x, p.y))
	light.scale = Vector3(1.75, 1.0, 1.75)
	main.world.add_child(light)
	marks.append(light)
	var i := main.inter.add(Interactable.make("cachette", node.position + Vector3(0, 0.5, 0), PRES, "Regarder" if seeking else "Se cacher", "oeil", {"n": spots.size()}, 2))
	i.enabled = false
	spots.append({"p": p, "k": k, "n": node, "i": i, "qui": null, "vu": -99.0, "id": main.walk.add_circle(p.x, p.y, 0.46)})
	main.walk.rebuild_area(p, 1.4)


func _exit_tree() -> void:
	for s in spots:
		main.inter.remove(s.i)
		main.walk.remove_shape(s.id)
		main.walk.rebuild_area(s.p, 1.4)
	spots.clear()
	for id: int in where:
		var a := friend(id)
		if a:
			a.aside = false
	if hidden_in >= 0:
		main.player.avatar.visible = true
		main.player.locked = false
	super()


func _chalk() -> void:
	## Les limites du parc, à la craie.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	var r := PARC
	var q := 3.0
	for c: Array in [[r.position + Vector2(q, q), PI], [Vector2(r.end.x - q, r.position.y + q), PI * 1.5], [r.end - Vector2(q, q), 0.0], [Vector2(r.position.x + q, r.end.y - q), PI * 0.5]]:
		for k in 7:
			pts.append(c[0] + Vector2.from_angle(float(c[1]) + PI * 0.5 * k / 6.0) * q)
	var l := 0.0
	for k in pts.size():
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % pts.size()]
		var n := maxi(1, ceili(a.distance_to(b) / 0.5))
		var side := (b - a).normalized().orthogonal() * 0.055
		for j in n:
			l += 1.0
			if int(l) % 3 == 0:
				continue
			var u := a.lerp(b, float(j) / n)
			var v := a.lerp(b, float(j + 1) / n)
			if main.walk.depth(u.x, u.y) > 0.0 or main.walk.depth(v.x, v.y) > 0.0:
				continue
			var y0 := main.data.height(u.x, u.y) + 0.05
			var y1 := main.data.height(v.x, v.y) + 0.05
			for w: Vector3 in [Vector3(u.x + side.x, y0, u.y + side.y), Vector3(v.x + side.x, y1, v.y + side.y), Vector3(v.x - side.x, y1, v.y - side.y), Vector3(u.x + side.x, y0, u.y + side.y), Vector3(v.x - side.x, y1, v.y - side.y), Vector3(u.x - side.x, y0, u.y - side.y)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(w)
	_limits = MeshInstance3D.new()
	_limits.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color("#fff6d8")
	_limits.material_override = m
	_limits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.world.add_child(_limits)
	marks.append(_limits)


func _open_spots(on: bool) -> void:
	for s in spots:
		s.i.enabled = on


# --- le départ -------------------------------------------------------------------------------------------------------------------------------

func go() -> void:
	super()
	for c: Copain in hiders():
		c.go(_beside(c.job.n, c.at))
		c.mood("rieur", 6.0)
	if seeking:
		main.player.locked = true
		main.player.face_toward(main.player.global_position + Vector3(0, 0, -1))
	else:
		_open_spots(true)
		if seeker:
			seeker.say("Je compte…", 2.0)
	_giggle = 5.0


func _beside(n: int, from: Vector2) -> Vector2:
	## Où se mettre pour ouvrir cette cachette, en venant d'ici.
	var p: Vector2 = spots[n].p
	var way := main.walk.approach(from, p, 1.35)
	return way[-1] if way.size() > 0 else Vector2(main.walk.nearest_free(p))


func _scatter(delta: float) -> void:
	## Pendant que l'on compte, chacun file à sa place.
	for c: Copain in hiders():
		if c.job.trouve:
			c.step(delta)
			continue
		c.step(delta)
		if c.visible and c.arrived() and c.goal != Vector2.INF:
			_vanish(c)


func _vanish(c: Copain) -> void:
	c.stop()
	c.visible = false
	c.put(spots[c.job.n].p, c.face)
	_wiggle(c.job.n, 0.7)


func _wiggle(n: int, k := 1.0) -> void:
	## La cachette frémit : quelqu'un vient d'y entrer, ou se retient de rire.
	var node: Node3D = spots[n].n if is_instance_valid(spots[n].n) else null
	if not is_instance_valid(node):
		return
	var tw := node.create_tween()
	for a: float in [0.10, -0.09, 0.06, -0.04, 0.0]:
		tw.tween_property(node, "rotation:z", a * k, 0.075)
	if spots[n].k in [0, 3]:
		main.fx.burst("feuille", node.position + Vector3(0, 0.8, 0), int(5 * k) + 1)


# --- pendant le jeu ----------------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)
	if count > 0.0:
		t = 0.0                          # le temps ne court qu'une fois le compte fini
		var was := ceili(count)
		count -= delta
		if ceili(count) != was and count > 0.0:
			Son.play("tic", -7.0, 1.0 if ceili(count) > 3 else 1.3)
		_scatter(delta)
		if count <= 0.0:
			_ready_or_not()
	else:
		_scatter(delta)
		if seeking:
			_seek(delta)
	if not seeking:
		_hide(delta)
	if seeker:
		if boss:
			_prowl(delta)
		else:
			seeker.follow(seeker.job.get("p", seeker.at), delta)
		_draw_cone()
	_bounds(delta)
	for g in _golds:
		(g.n as Node3D).rotation.y += delta * 2.2
		(g.n as Node3D).position.y = float(g.y) + 0.09 * sin(_clock * 3.0 + float(g.id))
	if boss:
		_lead(delta)
	for id: int in where:
		var a := friend(id)
		if a:
			a.aside = int(where[id]) >= 0 and not out.has(id)


func _ready_or_not() -> void:
	for c: Copain in hiders():
		if c.visible and not c.job.trouve:
			_vanish(c)
	if seeking:
		main.player.locked = false
		_open_spots(true)
		say("J'arrive !", 1.6, SOLEIL)
	elif seeker:
		seeker.say("J'arrive !", 2.2)
		seeker.hop()
		_state = "va"
	else:
		say("Chut… on te cherche !", 1.8, SOLEIL)
	Son.play("sonnette", -5.0)


func _lead(delta: float) -> void:
	## Celui qui mène : les étoiles, la fin, et des nouvelles pour les autres.
	if count <= 0.0:
		if kind == "cache" or not alone():
			_gold_in -= delta
			if _gold_in <= 0.0 and _golds.size() < (1 if alone() else 2):
				_gold_in = 6.5
				_drop_gold()
		if kind == "cherche" and found >= total():
			_finish()
		elif kind == "cache" and crew.all(func(id: int) -> bool: return out.has(id)):
			_finish()
		elif t >= limit:
			_finish()
	if not alone():
		_tell -= delta
		if _tell <= 0.0:
			_tell = 0.16 if seeker else 1.0
			recess.tell({"e": "suite", "t": snappedf(t, 0.1), "c": snappedf(maxf(count, 0.0), 0.1), "p": [snappedf(seeker.at.x, 0.01), snappedf(seeker.at.y, 0.01)] if seeker else [], "s": _state})


func _finish() -> void:
	if not alone():
		recess.tell({"e": "fini", "o": out.keys(), "f": found})
	over()


func over() -> void:
	if running and hidden_in >= 0:
		_come_out(false)
	super()


# --- je cherche ----------------------------------------------------------------------------------------------------------------------------------

func use(i: Interactable) -> void:
	## Le bouton d'action, devant une cachette.
	if not running or _busy > 0.0 or caught:
		return
	var n := int(i.data.n)
	if seeking:
		if count <= 0.0:
			_open(n)
	elif hidden_in == n:
		_come_out(true)
	else:
		_go_in(n)


func _open(n: int) -> void:
	_busy = 0.55
	_checked += 1
	spots[n].vu = t
	main.player.face_toward(spots[n].n.position)
	main.player.avatar.play_action("wave" if main.player.avatar.has_anim("wave") else "happy")
	_wiggle(n, 1.0)
	Son.play("cueillir", -6.0)
	await main._wait(0.32)
	if not running or not is_inside_tree():
		return
	var who: Array = hiders().filter(func(c: Copain) -> bool: return not c.job.trouve and not c.visible and c.job.n == n)
	var real: Array = where.keys().filter(func(id: int) -> bool: return int(where[id]) == n and not out.has(id))
	if who.is_empty() and real.is_empty():
		say(["Personne…", "Raté !", "Rien ici…", "Vide !"][randi() % 4], 1.0)
		Son.play("refus", -13.0)
		return
	for c: Copain in who:
		_catch_pal(c)
	for id: int in real:
		_catch_player(id)


func _catch_pal(c: Copain) -> void:
	## Un copain est trouvé : il sort d'un bond et rentre au camp.
	c.job.trouve = true
	found += 1
	var by: Vector2 = main.player.pos2() if seeking else seeker.at if seeker else spot_of(crew[0])
	var p: Vector2 = spots[c.job.n].p
	c.put(p, by - p)
	c.visible = true
	c.hop(0.8)
	c.mood("surpris", 1.2)
	c.say(["Trouvé !", "Oh non !", "Bien vu !", "Tu m'as eu !", "Déjà ?"][randi() % 5], 2.0)
	main.fx.burst("etoile", c.global_position + Vector3(0, 1.0, 0), 14)
	Son.play("carillon", -4.0, 1.0 + 0.05 * found)
	Son.babble(Db.habitants[c.who].voix, 3)
	Settings.vibrate(20)
	var a := TAU * found / 8.0
	c.pace = 2.6
	c.go(Vector2(main.walk.nearest_free(CAMP + Vector2(sin(a), cos(a)) * 1.8)))
	if boss and not alone():
		recess.tell({"e": "copain", "q": c.who})


func _catch_player(id: int) -> void:
	out[id] = snappedf(t, 0.1)
	found += 1
	where[id] = -1
	Son.play("carillon", -3.0)
	if id == recess.me():
		_caught()
	else:
		say("%s est trouvé !" % name_of(id), 1.8, SOLEIL)
		var a := friend(id)
		if a:
			main.fx.burst("etoile", a.global_position + Vector3(0, 1.0, 0), 14)
	if boss and not alone():
		recess.tell({"e": "pris", "i": id})


func _seek(delta: float) -> void:
	# de vrais joueurs qui courent d'une cachette à l'autre : on peut les attraper au vol
	for id: int in crew:
		if id != recess.me() and not out.has(id) and int(where.get(id, -1)) < 0 and spot_of(id).distance_to(main.player.pos2()) < ATTRAPE:
			_catch_player(id)
	# un copain qui change de place se laisse attraper aussi
	for c: Copain in hiders():
		if not c.job.trouve and c.visible and c.at.distance_to(main.player.pos2()) < ATTRAPE:
			_catch_pal(c)
	_giggle -= delta
	if _giggle <= 0.0:
		_giggle = randf_range([4.5, 7.0, 10.0][rank], [7.0, 10.0, 15.0][rank])
		var c := _nearest_hidden(16.0)
		if c:
			_wiggle(c.job.n, 0.8)
			Son.play("rire", -7.0 - 0.5 * (spots[c.job.n].p as Vector2).distance_to(main.player.pos2()), randf_range(1.05, 1.35))
			if rank < 2:
				spots[c.job.n]["mot"] = [RIRES[randi() % RIRES.size()], 1.6]
	for s in spots:
		if s.has("mot"):
			s.mot[1] = float(s.mot[1]) - delta
			if float(s.mot[1]) <= 0.0:
				s.erase("mot")
	if rank > 0:
		_move_in -= delta
		if _move_in <= 0.0:
			_move_in = randf_range(13.0, 20.0) - 3.0 * rank
			_sneak()


func _nearest_hidden(reach := 99.0) -> Copain:
	var best: Copain = null
	for c: Copain in hiders():
		if c.job.trouve or c.visible:
			continue
		var d: float = (spots[c.job.n].p as Vector2).distance_to(main.player.pos2())
		if d < reach:
			reach = d
			best = c
	return best


func _sneak() -> void:
	## Un copain que l'on ne regarde pas change de cachette en courant.
	var l: Array = hiders().filter(func(c: Copain) -> bool: return not c.job.trouve and not c.visible and (spots[c.job.n].p as Vector2).distance_to(main.player.pos2()) > 10.0)
	if l.is_empty():
		return
	var c: Copain = l[randi() % l.size()]
	var used := hiders().map(func(o: Copain) -> int: return -1 if o.job.trouve else int(o.job.n))
	used.append_array(where.values())
	var free: Array = range(spots.size()).filter(func(n: int) -> bool: return n not in used and (spots[n].p as Vector2).distance_to(main.player.pos2()) > 7.0)
	if free.is_empty():
		return
	var from: int = c.job.n
	free.sort_custom(func(a: int, b: int) -> bool: return (spots[a].p as Vector2).distance_to(spots[from].p) < (spots[b].p as Vector2).distance_to(spots[from].p))
	c.put(_beside(from, spots[free[0]].p))
	c.visible = true
	c.job.n = free[0]
	c.pace = 3.9
	c.go(_beside(free[0], c.at))
	c.say("Tap tap tap…", 1.6)
	if rank == 1:
		say("Quelqu'un change de cachette !", 1.8, SOLEIL)
	Son.play("pas_herbe_1", -4.0)


func heat() -> int:
	## 0 froid, 1 tiède, 2 chaud, 3 brûlant.
	var c := _nearest_hidden()
	var d := 99.0 if c == null else (spots[c.job.n].p as Vector2).distance_to(main.player.pos2())
	for id: int in where:
		if int(where[id]) >= 0 and not out.has(id):
			d = minf(d, (spots[where[id]].p as Vector2).distance_to(main.player.pos2()))
	return 3 if d < 3.2 else 2 if d < 6.5 else 1 if d < 11.0 else 0


# --- je me cache ------------------------------------------------------------------------------------------------------------------------------------

func _go_in(n: int) -> void:
	if spots[n].p.distance_to(main.player.pos2()) > PRES + 0.4:
		return
	if hiders().any(func(c: Copain) -> bool: return not c.job.trouve and int(c.job.n) == n and (not c.visible or count > 0.0)) or where.keys().any(func(id: int) -> bool: return int(where[id]) == n and id != recess.me()):
		say("Chut ! Il y a déjà quelqu'un", 1.4)
		spots[n]["mot"] = ["Occupé !", 1.4]
		Son.play("refus", -9.0)
		_wiggle(n, 0.6)
		return
	_busy = 0.35
	hidden_in = n
	where[recess.me()] = n
	main.player.locked = true
	main.player.stop_path()
	main.player.face_toward(spots[n].n.position)
	main.player.avatar.visible = false
	spots[n].i.label = "Sortir"
	spots[n].i.icon = "porte"
	_push = 0.0
	_wiggle(n)
	Son.play("cueillir", -4.0)
	main.refresh_action()
	main.cam.pilot = _peek
	_say_where()


func _come_out(loud: bool) -> void:
	if hidden_in < 0:
		return
	var n := hidden_in
	hidden_in = -1
	where[recess.me()] = -1
	_busy = 0.3
	spots[n].i.label = "Se cacher"
	spots[n].i.icon = "oeil"
	main.player.avatar.visible = true
	main.player.locked = false
	main.cam.pilot = Callable()
	if loud:
		_wiggle(n, 0.7)
		Son.play("cueillir", -8.0, 1.2)
	main.refresh_action()
	_say_where()


func _say_where() -> void:
	if not alone():
		recess.tell({"e": "dans", "n": hidden_in})


func _peek(_delta: float) -> Array:
	## Bien caché, on voit plus large : assez pour guetter celui qui cherche.
	var p := main.player.global_position
	var yaw := main.cam.yaw
	return [p + Vector3(sin(yaw) * 7.4, 12.2, cos(yaw) * 7.4), p + Vector3(0, 0.3, 0), 48.0]


func _hide(delta: float) -> void:
	for s in spots:
		if s.has("mot"):
			s.mot[1] = float(s.mot[1]) - delta
			if float(s.mot[1]) <= 0.0:
				s.erase("mot")
	if hidden_in >= 0:
		# pousser franchement le joystick, c'est vouloir courir
		_push = _push + delta if main.hud.stick.length() > 0.6 else 0.0
		if _push > 0.28:
			_come_out(true)
	elif not caught:
		var me := main.player.pos2()
		for g in _golds.duplicate():
			if (g.p as Vector2).distance_to(me) < 0.95:
				_take_gold(g, recess.me())


func _caught() -> void:
	if caught:
		return
	if hidden_in >= 0:
		_come_out(false)
	caught = true
	_open_spots(false)
	main.refresh_action()
	main.player.avatar.set_expression("surpris", 2.0)
	main.player.avatar.play_action("happy")
	main.fx.burst("etoile", main.player.global_position + Vector3(0, 1.0, 0), 16)
	Settings.vibrate(60)
	if alone():
		say("Trouvé !", 2.0, SOLEIL)
	else:
		say("Trouvé ! Regarde la suite", 3.0, SOLEIL)


func _drop_gold() -> void:
	## Une étoile d'or apparaît dans l'herbe, loin de celui qui cherche.
	if stars + _golds.size() >= ETOILES + 3:
		return
	var from: Vector2 = seeker.at if seeker else main.player.pos2()
	for k in 60:
		var p := Vector2(randf_range(PARC.position.x + 2.0, PARC.end.x - 2.0), randf_range(PARC.position.y + 2.0, PARC.end.y - 2.0))
		if p.distance_to(from) < 8.0 or p.distance_to(main.player.pos2()) > 17.0 and k < 40 and kind == "cache" or main.walk.blocked(p, 0.45) or not main.walk.connected(CAMP, p) or spots.any(func(s: Dictionary) -> bool: return (s.p as Vector2).distance_to(p) < 2.2):
			continue
		_gold_id += 1
		_show_gold(_gold_id, p)
		if not alone():
			recess.tell({"e": "or", "n": _gold_id, "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]})
		return


func _show_gold(id: int, p: Vector2) -> void:
	var n := MeshInstance3D.new()
	n.mesh = JeuxAmis.star_mesh()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#ffd24a")
	m.emission_enabled = true
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 0.55
	m.roughness = 0.35
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.world.add_child(n)
	var y := main.walk.height(p.x, p.y) + 0.72
	n.position = Vector3(p.x, y, p.y)
	marks.append(n)
	_golds.append({"id": id, "p": p, "n": n, "y": y})
	main.fx.burst("etincelle", n.position, 8)
	if not seeking:
		Son.play("tic", -9.0, 1.7)


func _take_gold(g: Dictionary, id: int) -> void:
	if not g in _golds:
		return
	_golds.erase(g)
	main.fx.burst("etoile", (g.n as Node3D).position, 12)
	(g.n as Node3D).queue_free()
	if id != recess.me():
		return
	stars += 1
	Son.play("prendre", -3.0, 1.0 + 0.08 * stars)
	Settings.vibrate(15)
	if not alone():
		recess.tell({"e": "prise", "n": g.id})


func _bounds(delta: float) -> void:
	## Hors du parc, on n'est plus dans le jeu : on prévient, puis celui qui se cache est trouvé.
	if count > 0.0 or caught:
		return
	if PARC.grow(1.2).has_point(main.player.pos2()):
		_far = 0.0
		return
	_far += delta
	if _word_t <= 0.0:
		say("Reviens dans le parc !", 1.0, Color("#ffd0c4"))
	if _far > 7.0 and not seeking and boss:
		_catch_player(recess.me())
		if alone():
			over()


# --- l'habitant qui cherche ---------------------------------------------------------------------------------------------------------------------------

func _prowl(delta: float) -> void:
	if count > 0.0:
		seeker.frozen = 0.1
		seeker.step(delta)
		return
	_repath -= delta
	_watch(delta)
	match _state:
		"va":
			seeker.pace = float(RANGS[rank].v)
			if _aim < 0:
				_choose()
			elif seeker.arrived():
				_state = "regarde"
				_look = 0.95
				seeker.face = ((spots[_aim].p as Vector2) - seeker.at).normalized()
				seeker.say("Hmm…", 1.0)
		"regarde":
			_look -= delta
			if _look <= 0.0 and _aim >= 0:
				var n := _aim
				_aim = -1
				_look = float(RANGS[rank].pense)
				_opened += 1
				_check(n)
			elif _look <= 0.0 and running:
				_state = "va"
		"court":
			_chase(delta)
	if running:
		seeker.step(delta)


func _choose() -> void:
	## Il va voir la prochaine cachette : plutôt une proche qu'il n'a pas encore ouverte. Il ne sait pas où l'on est.
	var best := -1
	var bs := 1e9
	for n in spots.size():
		if _opened < int(RANGS[rank].loin) and where.values().has(n):
			continue
		var ago := t - float(spots[n].vu)
		var s: float = (spots[n].p as Vector2).distance_to(seeker.at) + randf_range(0.0, 9.0) + (26.0 * clampf(1.0 - ago / 45.0, 0.0, 1.0) if float(spots[n].vu) > -50.0 else 0.0)
		if s < bs:
			bs = s
			best = n
	_aim = best
	seeker.go(_beside(best, seeker.at))


func _check(n: int) -> void:
	spots[n].vu = t
	_wiggle(n, 1.0)
	Son.play("cueillir", -9.0 if seeker.at.distance_to(main.player.pos2()) > 9.0 else -4.0)
	if not alone():
		recess.tell({"e": "ouvre", "n": n})
	var hit := false
	for c: Copain in hiders():
		if not c.job.trouve and not c.visible and int(c.job.n) == n:
			_catch_pal(c)
			hit = true
	for id: int in where.keys():
		if int(where[id]) == n and not out.has(id):
			_catch_player(id)
			hit = true
	if hit:
		seeker.say("Trouvé !", 1.6)
		seeker.hop(0.5)
	else:
		seeker.say(["Personne…", "Pas là !", "Rien ici…"][randi() % 3], 1.2)
	if caught and alone():
		await main._wait(1.2)
		if is_inside_tree():
			over()


func sees(p: Vector2) -> bool:
	## Dans son regard, sans rien entre lui et moi.
	var d := p - seeker.at
	var l := d.length()
	if l > float(RANGS[rank].vue) or l > 1.2 and seeker.face.angle_to(d) > deg_to_rad(float(RANGS[rank].angle)) or l > 1.2 and seeker.face.angle_to(d) < -deg_to_rad(float(RANGS[rank].angle)):
		return false
	for k in range(1, int(l / 0.45)):
		var q := seeker.at + d * (k * 0.45 / l)
		if main.walk.blocked(q, 0.02) and q.distance_to(p) > 0.5:
			return false
	return true


func _watch(delta: float) -> void:
	## Qui est sous ses yeux ? Il lui faut un petit moment pour être sûr.
	var best := 0
	var bd := 1e9
	for id: int in crew:
		if out.has(id):
			continue
		var p := spot_of(id)
		if int(where.get(id, -1)) < 0 and sees(p):
			_seen[id] = float(_seen.get(id, 0.0)) + delta
			if float(_seen[id]) > 0.38 and p.distance_to(seeker.at) < bd:
				bd = p.distance_to(seeker.at)
				best = id
		else:
			_seen[id] = maxf(0.0, float(_seen.get(id, 0.0)) - delta * 0.6)
	if best != 0 and _state != "court":
		_state = "court"
		_hunted = best
		_lost = 0.0
		_repath = 0.0
		seeker.say("Je te vois !", 1.6)
		seeker.hop(0.35)
		seeker.frozen = 0.35             # le temps de réagir : on a une chance de filer
		if best == recess.me():
			Son.play("gong", -6.0, 1.4)
			Settings.vibrate(35)
		elif not alone():
			recess.tell({"e": "vu", "i": best})
	spying = _state == "court" and _hunted == recess.me()


func _chase(delta: float) -> void:
	var id := _hunted
	if out.has(id) or not id in crew:
		_state = "va"
		_aim = -1
		return
	seeker.pace = float(RANGS[rank].v) * 1.32
	var inside := int(where.get(id, -1))
	if inside >= 0:
		# il s'est glissé dans une cachette sous nos yeux
		if _lost < 0.9:
			_aim = inside
			seeker.go(_beside(inside, seeker.at))
			_state = "va"
		else:
			_state = "va"
			_aim = -1
		return
	var p := spot_of(id)
	if sees(p):
		_lost = 0.0
		_last = p
	else:
		_lost += delta
	if p.distance_to(seeker.at) < ATTRAPE:
		_catch_player(id)
		seeker.say("Attrapé !", 1.6)
		seeker.hop(0.5)
		_state = "va"
		_aim = -1
		if caught and alone():
			seeker.stop()
			await main._wait(1.2)
			if is_inside_tree():
				over()
		return
	if _lost > 1.7:
		seeker.say("Où est-il passé ?", 1.8)
		_state = "va"
		_aim = -1
		return
	if _repath <= 0.0:
		_repath = 0.3
		seeker.go(_last)


func _draw_cone() -> void:
	## Son regard, dessiné au sol : dedans, il nous voit.
	_cone_mesh.clear_surfaces()
	if count > 0.0:
		return
	var state: String = _state if boss else String(seeker.job.get("s", "va"))
	var col := Color("#ff8d78", 0.46) if state == "court" else Color("#ffe08a", 0.38)
	var r := float(RANGS[rank].vue)
	var w := deg_to_rad(float(RANGS[rank].angle))
	var f := Vector2(sin(seeker.rotation.y), cos(seeker.rotation.y)).angle()
	_cone_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(a: float, d: float, alpha: float) -> void:
		var q := seeker.at + Vector2.from_angle(f + a) * d
		_cone_mesh.surface_set_color(Color(col, col.a * alpha))
		_cone_mesh.surface_add_vertex(Vector3(q.x, main.walk.height(q.x, q.y) + 0.07, q.y))
	for k in 8:
		var a0 := lerpf(-w, w, k / 8.0)
		var a1 := lerpf(-w, w, (k + 1) / 8.0)
		for j in 5:
			var d0 := lerpf(0.35, r, j / 5.0)
			var d1 := lerpf(0.35, r, (j + 1) / 5.0)
			var e0 := 1.0 - 0.75 * j / 5.0
			var e1 := 1.0 - 0.75 * (j + 1) / 5.0
			pt.call(a0, d0, e0)
			pt.call(a1, d0, e0)
			pt.call(a1, d1, e1)
			pt.call(a0, d0, e0)
			pt.call(a1, d1, e1)
			pt.call(a0, d1, e1)
	_cone_mesh.surface_end()


# --- à plusieurs ------------------------------------------------------------------------------------------------------------------------------------------

func hears(from: int, d: Dictionary) -> void:
	match Protocole.text(d.get("e"), 12):
		"dans":
			where[from] = Protocole.num(d.get("n"), -1, spots.size() - 1, -1)
		"suite":
			if not boss:
				t = Protocole.real(d.get("t"), 0.0, limit)
				var c := Protocole.real(d.get("c"), 0.0, COMPTE[1])
				if absf(c - count) > 0.8:
					count = maxf(c, 0.01)
				var p := Protocole.list(d.get("p"), 2)
				if seeker and p.size() == 2:
					seeker.job["p"] = Vector2(Protocole.metre(p[0]), Protocole.metre(p[1]))
					seeker.job["s"] = Protocole.text(d.get("s"), 10)
					if seeker.job.s != "court":
						spying = false
		"copain":
			var w := Protocole.text(d.get("q"), 24)
			for c: Copain in hiders():
				if c.who == w and not c.job.trouve:
					_catch_pal(c)
		"pris":
			var id := Protocole.num(d.get("i"), 0, 1 << 30)
			if id in crew and not out.has(id) and not boss:
				_catch_player(id)
		"ouvre":
			var n := Protocole.num(d.get("n"), 0, spots.size() - 1, -1)
			if n >= 0:
				_wiggle(n)
		"vu":
			spying = Protocole.num(d.get("i"), 0, 1 << 30) == recess.me()
			if spying:
				Son.play("gong", -6.0, 1.4)
				Settings.vibrate(35)
		"or":
			var p := Protocole.list(d.get("p"), 2)
			if not boss and p.size() == 2:
				_show_gold(Protocole.num(d.get("n"), 0, 999), Vector2(Protocole.metre(p[0]), Protocole.metre(p[1])))
		"prise":
			for g in _golds.duplicate():
				if int(g.id) == Protocole.num(d.get("n"), 0, 999, -1):
					_take_gold(g, from)
		"fini":
			if not boss:
				over()


func left_by(id: int) -> void:
	where.erase(id)
	out.erase(id)
	super(id)


# --- le résultat ---------------------------------------------------------------------------------------------------------------------------------------------

func result() -> Dictionary:
	var l := []
	var n := 0
	if seeking:
		var all := found >= total()
		n = 3 if all and left() > limit * 0.33 else 2 if all else 1 if found >= ceili(total() * 0.6) else 0
		l.append(["oeil", "%d caché%s trouvé%s sur %d" % [found, "s" if found > 1 else "", "s" if found > 1 else "", total()]])
		l.append(["chrono", "%d secondes d'avance" % int(left()) if all else "Le temps est écoulé"])
		return {"etoiles": n, "part": float(found) / maxi(1, total()), "mot": "trouvés", "lignes": l, "gagne": all}
	var stay := 1.0 if not caught else clampf(float(out.get(recess.me(), t)) / limit, 0.0, 1.0)
	n = (3 if stars >= 4 else 2) if not caught else 1 if stay >= 0.55 else 0
	l.append(["oeil", "Personne ne t'a trouvé !" if not caught else "Trouvé après %d secondes" % int(stay * limit)])
	l.append(["etoile", "%d étoile%s d'or ramassée%s" % [stars, "s" if stars > 1 else "", "s" if stars > 1 else ""]])
	return {"etoiles": n, "part": stay, "mot": "du temps bien caché", "lignes": l, "gagne": not caught}


# --- affichage -------------------------------------------------------------------------------------------------------------------------------------------------

func _paint() -> void:
	shut = seeking and count > 0.0
	if seeking and count > 0.0 and running:
		_lids()
		return
	if seeking and count <= 0.0 and _clock_open() < 1.0:
		_lids()
	var c := _plate(330.0 if seeking else 356.0)
	if count > 0.0:
		var s := "Cache-toi !  %d" % ceili(count)
		var w := Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
		draw_string(Style.F_TITRE, c + Vector2(-w * 0.5, 14), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Style.CORAIL)
	elif seeking:
		_dial(c - Vector2(112, 0))
		_count(c - Vector2(60, 0), "oeil", "%d/%d" % [found, total()])
		if rank < 2 and found < total():
			var h := heat()
			var s: String = ["Froid", "Tiède", "Chaud !", "Brûlant !"][h]
			_text(Style.F_TITRE, s, Vector2(size.x * 0.5, Style.safe_margins(self).y + 136.0), 30, [Color("#a9d4ff"), Color("#ffe7a8"), Color("#ffb46b"), Color("#ff7a5c")][h])
	else:
		_dial(c - Vector2(124, 0))
		_count(c - Vector2(72, 0), "etoile", str(stars), Color("#ffc53d"))
		var left_ := hiders().filter(func(o: Copain) -> bool: return not o.job.trouve).size() + crew.filter(func(id: int) -> bool: return not out.has(id) and (kind == "cache" or id != crew[0])).size()
		_count(c + Vector2(44, 0), "oeil", str(left_), Style.LAVANDE)
	for s in spots:
		if s.has("mot"):
			_bubble(over_head((s.n as Node3D).position + Vector3(0, 1.45, 0)), s.mot[0])
	if seeker and count <= 0.0 and not caught:
		var p := over_head(seeker.global_position + Vector3(0, 0.8, 0))
		if not Rect2(Vector2.ZERO, size).grow(-70.0).has_point(p):
			_pointer(seeker.at, Color("#ff7a5c") if spying else Color("#ffe08a"), "%d m" % roundi(seeker.at.distance_to(main.player.pos2())))
		if spying and _state == "court" or spying and not boss:
			_text(Style.F_TITRE, "Il t'a vu ! Cours !", Vector2(size.x * 0.5, Style.safe_margins(self).y + 142.0), 36, Color("#ff7a5c"))
	elif seeking and count <= 0.0 and _far > 0.0:
		_pointer(CAMP, Color("#ffe08a"))


func _clock_open() -> float:
	## Les paupières se rouvrent en une demi-seconde.
	return clampf(-count / 0.5, 0.0, 1.0)


func _lids() -> void:
	## Les yeux fermés : deux paupières, et le compte.
	var k := 1.0 - _clock_open() if count <= 0.0 else clampf((COMPTE[0 if alone() else 1] - count) / 0.45, 0.0, 1.0)
	if count <= 0.0:
		count -= get_process_delta_time()
	var h := size.y * 0.5 * k
	var up := PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0)])
	var down := PackedVector2Array([Vector2(0, size.y), Vector2(size.x, size.y)])
	for j in 25:
		var u := 1.0 - j / 24.0
		var bow := sin(u * PI) * 46.0 * (1.0 - k * 0.6)
		up.append(Vector2(size.x * u, maxf(1.0, h + 4.0 - bow * (1.0 - k) * 3.0 + bow * 0.3)))
		down.append(Vector2(size.x * u, minf(size.y - 1.0, size.y - h - 4.0 + bow * (1.0 - k) * 3.0 + bow * 0.3)))
	draw_colored_polygon(up, Color("#3b2f63"))
	draw_colored_polygon(down, Color("#352a5a"))
	if k > 0.9 and count > 0.0:
		for j in 9:
			var x := size.x * (0.14 + 0.09 * j)
			var y := size.y * 0.5 + sin((0.14 + 0.09 * j) * PI) * 14.0
			draw_line(Vector2(x, y), Vector2(x + (x / size.x - 0.5) * 34.0, y + 34.0), Color("#1f1838"), 7.0, true)
		_text(Style.F_TITRE, str(ceili(count)), Vector2(size.x * 0.5, size.y * 0.36), 150, SOLEIL)
		_text(Style.F_FORT, "Tu comptes, ils se cachent…", Vector2(size.x * 0.5, size.y * 0.36 + 62.0), 32, Color.WHITE)
