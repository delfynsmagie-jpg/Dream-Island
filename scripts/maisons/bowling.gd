class_name Bowling
extends JeuMaison
## Le bowling : six tours, deux boules par tour. Chacun a sa piste et joue à son rythme. Le téléphone de chaque joueur fait rouler sa boule ;
## les autres voient la même, et le même nombre de quilles tombées. Un abat ou une réserve compte double au tour d'après.

const TOURS := 6
const R := 0.17                      ## la boule
const Q := 0.088                     ## une quille, au sol
const HAUT := 0.51
const FILE := 0.305                  ## écart entre deux quilles
const TETE := -8.55                  ## la quille de tête
const DEPART := 2.05
const FORCE := [7.5, 15.5]
const ADRESSE := [0.60, 0.74, 0.86]  ## les habitants
const VITE := 25.0                   ## à plusieurs : secondes pour viser, puis la boule part toute seule
const PATIENCE := 60.0               ## et si plus rien ne bouge, la partie se termine avec ceux qui ont fini

var lanes := {}                      ## clé -> {x, quilles, boule, …}
var aim := 0.0                       ## l'angle du lancer
var at := 0.0                        ## où l'on se place, de -0,4 à 0,4
var power := 0.0
var loading := false
var phase := "vise"                  ## vise, roule, releve, attend, fini
var _arrow: MeshInstance3D
var _swing := 0.0
var _rise := 0.0
var _aimed := 0.0                    ## depuis combien de temps je vise
var _quiet := 0.0                    ## depuis combien de temps plus personne ne lance


func _prepare(d: Dictionary) -> void:
	full = clampi(maxi(4, crew.size()), 4, 6)
	limit = 3600.0
	word_y = 184.0
	unit = "quille"
	add_pad("Glisse pour te placer")
	pad.add_key("tir", "quille", Style.CORAIL, 96, Vector2(140, 142), "Garde le doigt")
	_fill(d, func(k: int) -> Vector2: return Vector2(_lane_x(k), 2.75))
	rings(0.42)
	for key: String in keys():
		_add_lane(key, _lane_x(seat_of(key)))
	_arrow = put("fleche", Vector3.ZERO, 0.0, {}, false)
	place.joy = 0.3


func _lane_x(k: int) -> float:
	## Les pistes du milieu d'abord : la mienne est toujours bien en vue.
	return ([2, 3, 1, 4, 0, 5][k % 6] - 2.5) * 1.56


func start_at() -> Array:
	return [place.to_world(Vector2(_lane_x(seat_of(my_key())), 2.75)), Vector2(0, -1)]


func _add_lane(key: String, x: float) -> void:
	var l := {"x": x, "pins": [], "ball": null, "p": Vector2.ZERO, "v": Vector2.ZERO, "spin": 0.0, "roll": 0.0, "go": false, "tour": 0, "jet": 0, "notes": [], "first": 0, "wait": 0.0, "sure": -1, "gutter": 0, "think": randf_range(1.0, 3.5), "calme": 0.0}
	for r in 4:
		for c in r + 1:
			var p := Vector2(x + (c - r * 0.5) * FILE, TETE - r * FILE * 0.866)
			l.pins.append({"n": put("quille", Vector3(p.x, 0, p.y)), "o": p, "p": p, "v": Vector2.ZERO, "tilt": 0.0, "dir": Vector2.RIGHT, "down": false, "gone": false})
	l.ball = put("boule", Vector3(x, 0, DEPART), 0.0, {"teinte_a": tint(key)})
	lanes[key] = l
	_reset(l, true)


func _reset(l: Dictionary, all: bool) -> void:
	## Les quilles reviennent : toutes, ou seulement celles qui tiennent encore debout.
	for q: Dictionary in l.pins:
		if all:
			q.down = false
			q.gone = false
		if not q.gone and not q.down:
			q.p = q.o
			q.v = Vector2.ZERO
			q.tilt = 0.0
		else:
			q.gone = true
		(q.n as Node3D).visible = not q.gone
		_pose_pin(q)
	l.p = Vector2(l.x, DEPART)
	l.v = Vector2.ZERO
	l.go = false
	l.gutter = 0
	(l.ball as Node3D).visible = true
	(l.ball as Node3D).position = Vector3(l.x, 0.0, DEPART)


func _pose_pin(q: Dictionary) -> void:
	var n: Node3D = q.n
	var ax := Vector3(q.dir.y, 0, -q.dir.x)
	n.transform = Transform3D(Basis(ax.normalized(), float(q.tilt)) if q.tilt > 0.001 else Basis.IDENTITY, Vector3(q.p.x, 0.02 + 0.06 * sin(clampf(q.tilt, 0.0, PI * 0.5)), q.p.y))


# --- mon lancer -----------------------------------------------------------------------------------------------------------------------------

func mine() -> Dictionary:
	return lanes[my_key()]


func may_move() -> bool:
	return false


func _turn(delta: float) -> void:
	var l := mine()
	var k := _stick()
	if phase == "vise":
		_aimed += delta
		if not alone() and _aimed > VITE and not loading:
			power = 0.6                  # à plusieurs, on ne fait pas attendre les autres toute la vie
			_throw()
			return
		if not loading:
			at = clampf(at + k.x * delta * 0.55, -0.38, 0.38)
			aim = clampf(aim + (-k.y if absf(k.y) > 0.4 else 0.0) * 0.0, -0.1, 0.1)
		_swing += delta
		aim = sin(_swing * (1.15 + 0.25 * rank)) * 0.085      # la flèche balance : on lâche au bon moment
		var down := pad.held("tir") or robot.is_valid() and bool(robot.call("charge"))
		if down and not loading:
			loading = true
			power = 0.0
			Son.play("elan", -12.0, 0.8)
		if loading:
			power = minf(1.0, power + delta * 0.95)
			if not down:
				_throw()
		pad.keys.tir.gauge = 1.0 if not loading else power
		pad.keys.tir["assez"] = 0.0
		main.player.place(place.to_world(Vector2(l.x + at, 2.75)))
		main.player.dir = Vector2(0, -1)
	elif phase == "roule" and l.go and absf(k.x) > 0.2:
		l.spin = clampf(float(l.spin) + k.x * delta * 0.9, -0.55, 0.55)      # un tout petit peu d'effet
	_arrow.visible = phase == "vise"
	_arrow.position = Vector3(l.x + at, 0.03, 1.55)
	_arrow.rotation.y = -aim
	_arrow.scale = Vector3(1, 1, 0.8 + power * 0.9 if loading else 0.8)
	for key: String in lanes:
		_run(key, lanes[key], delta)
	_rise = maxf(0.0, _rise - delta)
	if boss:
		for n in pals.size():
			_think("b%d" % n, delta)
		_quiet += delta
		var done := lanes.values().filter(func(x: Dictionary) -> bool: return int(x.tour) >= TOURS).size()
		if step_ != "fini" and (done == lanes.size() or done > 0 and not alone() and _quiet > PATIENCE):
			var all := {}
			for key: String in lanes:
				all[key] = _flat(lanes[key])
			order("fini", {"c": all})
	for c in pals:
		c.step(delta)


func _stick() -> Vector2:
	if held:
		return Vector2.ZERO
	if robot.is_valid():
		return robot.call("manche")
	var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	return k if k != Vector2.ZERO else pad.stick


func _throw() -> void:
	loading = false
	phase = "roule"
	_aimed = 0.0
	var l := mine()
	l.spin = 0.0
	main.player.avatar.play_action("throw" if main.player.avatar.has_anim("throw") else "tir", 0.06, 1.2)
	_launch(my_key(), at, aim, lerpf(FORCE[0], FORCE[1], maxf(0.12, power)))
	act({"a": "lance", "x": snappedf(at, 0.001), "r": snappedf(aim, 0.0001), "f": snappedf(power, 0.001), "c": _flat(l), "q": _fallen(l) if int(l.jet) == 1 else 0})
	Settings.vibrate(20)


func _launch(key: String, x: float, angle: float, force: float) -> void:
	var l: Dictionary = lanes[key]
	l.p = Vector2(l.x + x, DEPART)
	l.v = Vector2(sin(angle), -cos(angle)) * force
	l.go = true
	l.gutter = 0
	l.sure = -1
	l.calme = 0.0
	Son.play("lancer", -8.0 if key == my_key() else -18.0, 0.8)


func _did(key: String, d: Dictionary) -> void:
	if key == my_key() or not lanes.has(key):
		return
	var l: Dictionary = lanes[key]
	match Protocole.text(d.get("a"), 8):
		"lance":
			_far_throw(key, l, d)
		"tombe":
			_far_count(key, l, d)


# --- les pistes des autres ------------------------------------------------------------------------------------------------------------------
# Chaque message porte tout le carnet de la piste : un mot perdu ou en retard ne décale rien, le suivant remet tout d'accord.

static func _flat(l: Dictionary) -> Array:
	var o := []
	for n: Array in l.notes:
		o.append_array(n)
	return o


static func _fallen(l: Dictionary) -> int:
	var m := 0
	for k in 10:
		if l.pins[k].down or l.pins[k].gone:
			m |= 1 << k
	return m


static func book(v: Variant) -> Array:
	## Un carnet reçu, remis au propre : [[tour, boule, quilles]…]. [[-1, 0, 0]] s'il ne tient pas debout.
	var l := Protocole.list(v, TOURS * 6)
	var out := []
	var want := [0, 0]
	var left := 10
	if l.size() % 3 != 0:
		return [[-1, 0, 0]]
	for k in range(0, l.size(), 3):
		var n := [Protocole.num(l[k], 0, TOURS), Protocole.num(l[k + 1], 0, 2), Protocole.num(l[k + 2], 0, 11)]
		if n[0] != want[0] or n[1] != want[1] or int(n[2]) > left or int(n[0]) >= TOURS:
			return [[-1, 0, 0]]
		out.append(n)
		want = next_of(out)
		left = 10 if want[1] == 0 else 10 - int(n[2])
	return out


static func next_of(notes: Array) -> Array:
	## [tour, boule] de ce qui vient après ces lancers-là.
	if notes.is_empty():
		return [0, 0]
	var n: Array = notes[-1]
	return [int(n[0]), 1] if int(n[1]) == 0 and int(n[2]) < 10 else [int(n[0]) + 1, 0]


func _align(key: String, l: Dictionary, notes: Array, mask: int) -> void:
	## Cette piste en est là : on s'y met d'un coup, quoi que l'on ait vu jusqu'ici.
	var to := next_of(notes)
	l.notes = notes
	points[key] = score_of(notes)
	l.tour = to[0]
	l.jet = to[1]
	l.first = int(notes[-1][2]) if to[1] == 1 else 0
	for k in 10:
		l.pins[k].down = false
		l.pins[k].gone = to[1] == 1 and mask & 1 << k != 0
	l["tout"] = to[1] == 0
	l.wait = 0.0
	l.sure = -1
	l.erase("carnet")
	_reset(l, false)


func _far_throw(key: String, l: Dictionary, d: Dictionary) -> void:
	var notes := book(d.get("c"))
	if not notes.is_empty() and int(notes[0][0]) < 0 or int(next_of(notes)[0]) >= TOURS:
		return
	if l.go or float(l.wait) > 0.0 or l.notes != notes:
		_align(key, l, notes, Protocole.num(d.get("q"), 0, 1023))
	l.spin = 0.0
	_launch(key, Protocole.real(d.get("x"), -0.4, 0.4), Protocole.real(d.get("r"), -0.12, 0.12), lerpf(FORCE[0], FORCE[1], maxf(0.12, Protocole.real(d.get("f"), 0.0, 1.0))))


func _far_count(key: String, l: Dictionary, d: Dictionary) -> void:
	## Le compte de celui qui a lancé fait foi : ses quilles à lui.
	var notes := book(d.get("c"))
	if notes.is_empty() or int(notes[0][0]) < 0:
		return
	var mask := Protocole.num(d.get("q"), 0, 1023)
	if l.go:
		l.sure = mask
		l["carnet"] = notes
	elif l.notes != notes:
		_align(key, l, notes, mask)      # on a manqué sa boule : on voit au moins ce qu'elle a fait


# --- la boule et les quilles ------------------------------------------------------------------------------------------------------------------

func _run(key: String, l: Dictionary, delta: float) -> void:
	var own := key == my_key() or key.begins_with("b") and boss
	if l.go:
		var n := maxi(1, ceili(delta / 0.006))
		for k in n:
			_physics(l, delta / n, key)
		var b: Node3D = l.ball
		b.position = Vector3(l.p.x, -0.06 if l.gutter != 0 else 0.0, l.p.y)
		l.roll = float(l.roll) + l.v.length() * delta / R
		b.basis = Basis(Vector3.RIGHT, -fposmod(float(l.roll), TAU)) * Basis.IDENTITY
		b.position.y += R - (Basis(Vector3.RIGHT, -fposmod(float(l.roll), TAU)) * Vector3(0, R, 0)).y if false else 0.0
		for q: Dictionary in l.pins:
			if q.down or q.tilt > 0.0:
				_pose_pin(q)
		if l.p.y < -11.6:
			b.visible = false
			l.calme = float(l.calme) + delta
			if float(l.calme) > 1.15 and (own or int(l.sure) >= 0):
				_count_pins(key, l)
	elif float(l.wait) > 0.0:
		l.wait = float(l.wait) - delta
		if float(l.wait) <= 0.0:
			_ready_again(key, l)


func _physics(l: Dictionary, dt: float, key: String) -> void:
	l.v.x += float(l.spin) * dt * 1.6
	l.p += l.v * dt
	if l.gutter == 0:
		var off: float = l.p.x - float(l.x)
		if absf(off) > 0.53 and l.p.y > TETE - 1.4:
			l.gutter = signi(int(signf(off)))
			l.p.x = float(l.x) + l.gutter * 0.645
			l.v.x = 0.0
			l.spin = 0.0
			if key == my_key():
				say("Dans la rigole…", 1.1, Color("#c9d2ff"))
				Son.play("refus", -10.0)
	else:
		l.v.x = 0.0
	var hit := false
	for q: Dictionary in l.pins:
		if q.gone:
			continue
		# la boule contre une quille
		if l.gutter == 0 and l.p.y > -11.2:
			var d: Vector2 = q.p - l.p
			var reach := R + Q if not q.down else R + Q * 0.6
			if d.length() < reach and d.length() > 0.0001:
				var nrm := d.normalized()
				var rel: float = (l.v - q.v).dot(nrm)
				if rel > 0.0:
					q.v += nrm * rel * 1.35
					l.v -= nrm * rel * 0.16
					hit = true
				q.p = l.p + nrm * reach
				_fall(q)
		if q.v.length_squared() > 0.0004:
			q.p += q.v * dt
			q.v *= exp(-dt * 2.4)
			for o: Dictionary in l.pins:
				if o == q or o.gone:
					continue
				var d: Vector2 = o.p - q.p
				# une quille qui tombe balaie plus large, du côté où elle part
				var reach := Q * 2.0
				if q.down and not o.down:
					var along := d.dot(q.dir)
					if along > 0.0 and along < HAUT * sin(minf(float(q.tilt), PI * 0.5)) and absf(d.cross(q.dir)) < Q * 1.7:
						o.v += q.dir * maxf(0.5, q.v.length() * 0.55)
						_fall(o)
						hit = true
						continue
				if d.length() < reach and d.length() > 0.0001:
					var nrm := d.normalized()
					var rel: float = (q.v - o.v).dot(nrm)
					if rel > 0.0:
						o.v += nrm * rel * 0.86
						q.v -= nrm * rel * 0.72
						if rel > 0.5:
							_fall(o)
							hit = true
		if q.down:
			q.tilt = minf(PI * 0.5, float(q.tilt) + dt * (3.0 + float(q.tilt) * 9.0))
	if hit and _clock - float(l.get("son", -1.0)) > 0.09:
		l["son"] = _clock
		if l.v.length() > 2.5 and _clock - float(l.get("fracas", -9.0)) > 1.5:
			l["fracas"] = _clock
			Son.play("quilles", -2.0 if key == my_key() else -14.0, randf_range(0.95, 1.06))
		else:
			Son.play("golf_mur", -7.0 if key == my_key() else -18.0, randf_range(1.1, 1.6))


func _fall(q: Dictionary) -> void:
	if q.down:
		return
	q.down = true
	q.dir = q.v.normalized() if q.v.length() > 0.05 else Vector2.from_angle(randf() * TAU)
	q.tilt = 0.06


func _count_pins(key: String, l: Dictionary) -> void:
	## Combien sont tombées ? On note, on dit le score, et l'on relève.
	var own := key == my_key() or key.begins_with("b") and boss
	var mask := 0
	if own:
		for k in 10:
			if l.pins[k].down or l.pins[k].gone:
				mask |= 1 << k
	else:
		mask = int(l.sure)
		for k in 10:
			if mask & 1 << k and not l.pins[k].down:
				l.pins[k].down = true
				l.pins[k].gone = true
			elif not mask & 1 << k:
				l.pins[k].down = false
				l.pins[k].tilt = 0.0
	var total := 0
	for k in 10:
		total += 1 if mask & 1 << k else 0
	var fell := total - int(l.first)
	l.go = false
	l.sure = -1
	l.calme = 0.0
	_note(key, l, fell, total)
	if l.has("carnet"):
		l.notes = l.carnet
		l.erase("carnet")
		points[key] = score_of(l.notes)
	_quiet = 0.0
	if not own:
		return
	if key == my_key():
		act({"a": "tombe", "q": mask, "c": _flat(l)})
	elif not alone():
		recess.tell({"e": "habitant", "k": key, "a": "tombe", "q": mask, "c": _flat(l)})


func _note(key: String, l: Dictionary, fell: int, total: int) -> void:
	var me := key == my_key()
	(l.notes as Array).append([int(l.tour), int(l.jet), fell])
	points[key] = score_of(l.notes)
	_fresh[key] = _clock
	var strike: bool = int(l.jet) == 0 and total == 10
	var spare: bool = int(l.jet) == 1 and total == 10
	if strike or spare:
		var b := body(key)
		if b is Copain:
			(b as Copain).hop(0.5)
			(b as Copain).mood("rieur", 2.0)
		for c in 3 if me else 1:
			burst("confettis", Vector3(l.x, 1.0, -8.6), 14)
		place.joy = 1.0
	if me:
		if strike:
			say("ABAT !", 1.6, Color("#ffe08a"))
			main.player.avatar.play_action("hourra")
			Son.play("bravo", -3.0)
		elif spare:
			say("Réserve !", 1.4, Color("#9eeaff"))
			main.player.avatar.play_action("happy")
			Son.play("prendre", -3.0)
		elif fell > 0:
			say("%d quille%s" % [fell, "s" if fell > 1 else ""], 1.2)
		else:
			say("Aucune…", 1.2, Color("#c9d2ff"))
			main.player.avatar.set_expression("triste", 1.5)
	l.first = total
	if strike or int(l.jet) == 1:
		l.tour = int(l.tour) + 1
		l.jet = 0
		l.first = 0
		l["tout"] = true
	else:
		l.jet = 1
		l["tout"] = false
	l.wait = 1.3
	if me:
		phase = "releve"


func _ready_again(key: String, l: Dictionary) -> void:
	_reset(l, l.tout)
	l.think = randf_range(0.8, 2.4)
	if key == my_key():
		at = 0.0
		phase = "vise" if int(l.tour) < TOURS else "attend"
		if phase == "attend":
			say("Terminé ! On attend les autres", 2.0, Color("#ffe08a"))


static func score_of(notes: Array) -> int:
	## Les règles de toujours, en six tours : un abat ajoute les deux boules suivantes, une réserve ajoute la suivante.
	var s := 0
	for k in notes.size():
		var n: Array = notes[k]
		s += int(n[2])
		var full_: bool = int(n[1]) == 0 and int(n[2]) == 10
		var half: bool = int(n[1]) == 1 and k > 0 and int(n[2]) + int(notes[k - 1][2]) == 10
		if (full_ or half) and k + 1 < notes.size():
			s += int(notes[k + 1][2])
		if full_ and k + 2 < notes.size():
			s += int(notes[k + 2][2])
	return s


# --- les habitants ------------------------------------------------------------------------------------------------------------------------

func _think(key: String, delta: float) -> void:
	var l: Dictionary = lanes[key]
	if l.go or float(l.wait) > 0.0 or int(l.tour) >= TOURS:
		return
	l.think = float(l.think) - delta
	if float(l.think) > 0.0:
		return
	# il vise la quille de tête, ou le milieu de ce qui reste, et se trompe un peu
	var up: Array = l.pins.filter(func(q: Dictionary) -> bool: return not q.gone and not q.down)
	var c := Vector2.ZERO
	for q: Dictionary in up:
		c += q.o
	c = c / maxf(1.0, up.size())
	var x := clampf((c.x - float(l.x)) * 0.5 + randf_range(-0.04, 0.04), -0.35, 0.35)
	var miss: float = (1.0 - float(ADRESSE[rank])) * 0.10
	var to := Vector2(c.x - float(l.x) + (0.06 if up.size() == 10 else 0.0) - x, TETE - DEPART)
	var angle := clampf(atan2(to.x, -to.y) + randf_range(-miss, miss), -0.1, 0.1)
	var f := randf_range(0.55, 0.95)
	l.think = 99.0
	_launch(key, x, angle, lerpf(FORCE[0], FORCE[1], f))
	var b := bot(key)
	if b:
		b.rig.play_action("tir", 0.06, 1.1)
	if not alone():
		recess.tell({"e": "habitant", "k": key, "a": "lance", "x": x, "r": angle, "f": f, "c": _flat(l), "q": _fallen(l) if int(l.jet) == 1 else 0})


func _more(_from: int, chief: bool, d: Dictionary) -> void:
	if Protocole.text(d.get("e"), 12) != "habitant" or not chief or boss:
		return
	var key := Protocole.text(d.get("k"), 6)
	if not key.begins_with("b") or not lanes.has(key):
		return
	if Protocole.text(d.get("a"), 8) == "tombe":
		_far_count(key, lanes[key], d)
	else:
		_far_throw(key, lanes[key], d)
		var b := bot(key)
		if b:
			b.rig.play_action("tir", 0.06, 1.1)


func hear_points(_v: Variant) -> void:
	pass                                 # chacun recompte d'après les quilles : rien à croire sur parole


func _begin_step(n: String, d: Dictionary) -> void:
	if n == "fini":
		if not boss:
			# le dernier mot de celui qui mène : la même page de fin pour tout le monde
			var all := Protocole.dict(d.get("c"))
			for key: String in lanes:
				var notes := book(all.get(key))
				if not notes.is_empty() and int(notes[0][0]) >= 0:
					lanes[key].notes = notes
					points[key] = score_of(notes)
		over()


func left_by(id: int) -> void:
	var l: Dictionary = lanes.get(str(id), {})
	if not l.is_empty():
		(l.ball as Node3D).visible = false
		lanes.erase(str(id))
	super(id)


func camera(delta: float) -> Array:
	var l := mine()
	if phase == "roule" and l.go and l.p.y < -1.5:
		return glide(Vector3(l.x + 0.25, 1.9, maxf(l.p.y + 3.4, -5.6)), Vector3(l.x, 0.25, -8.9), 46.0, delta, 3.4)
	if phase == "releve":
		return glide(Vector3(l.x + 0.25, 1.9, -5.6), Vector3(l.x, 0.25, -8.9), 46.0, delta, 3.0)
	return glide(Vector3(l.x + 0.5, 2.25, 5.6), Vector3(l.x + 0.1, 0.45, -3.2), 47.0, delta, 3.2)


func tune() -> String:
	return "ville_fete"


func _extra(pts: float, l: Array) -> float:
	var s := 0
	for n: Array in mine().notes:
		s += 1 if int(n[1]) == 0 and int(n[2]) == 10 else 0
	if s > 0:
		l.append(["quille", "%d abat%s : +%d points" % [s, "s" if s > 1 else "", s * 3]])
	return pts + s * 3.0


func _paint() -> void:
	var l := mine()
	var c := _plate(640.0)
	_text_in(Style.F_FORT, "Tour %d / %d" % [mini(int(l.tour) + 1, TOURS), TOURS], Vector2(c.x - 250.0, c.y - 14.0), 22, Style.NUIT_DOUX)
	_text_in(Style.F_TITRE, str(int(points[my_key()])), Vector2(c.x - 250.0, c.y + 18.0), 32, Style.CORAIL)
	# la feuille de score : deux boules par tour
	for t_ in TOURS:
		var r := Rect2(c.x - 176.0 + t_ * 80.0, c.y - 32.0, 74.0, 64.0)
		draw_style_box(Style.box(Color(Style.LAVANDE, 0.30) if t_ == int(l.tour) else Color(Style.NUIT, 0.08), 14, 0, 0), r)
		var a := ""
		var b := ""
		var sum := 0
		for n: Array in l.notes:
			if int(n[0]) == t_:
				sum += int(n[2])
				if int(n[1]) == 0:
					a = "✕" if int(n[2]) == 10 else str(int(n[2]))
				else:
					b = "/" if sum == 10 else str(int(n[2]))
		if a == "✕":
			_cross(r.get_center(), 15.0, Style.CORAIL)
		else:
			_text_in(Style.F_TITRE, a, r.get_center() + Vector2(-17.0, 0), 27, Style.NUIT)
			if b == "/":
				draw_line(r.get_center() + Vector2(8, 15), r.get_center() + Vector2(27, -15), Style.CIEL.darkened(0.2), 6.0, true)
			else:
				_text_in(Style.F_TITRE, b, r.get_center() + Vector2(18.0, 0), 27, Style.NUIT)
	_board("", 6)


func _tags() -> void:
	_names(1.62)


func _cross(c: Vector2, r: float, col: Color) -> void:
	draw_line(c - Vector2(r, r), c + Vector2(r, r), col, 7.0, true)
	draw_line(c + Vector2(-r, r), c + Vector2(r, -r), col, 7.0, true)
