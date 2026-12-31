class_name GrandPrix
extends Node3D
## Une course du Circuit Étincelle : six coureurs, trois tours, en rollers, en voiture ou à moto. Chacun est décrit par sa distance
## depuis le départ et son écart au milieu de la piste ; à l'intérieur d'un virage le chemin est vraiment plus court. L'image ne fait
## que suivre.

signal lap_done(n: int)
signal crossed(place: int)           ## le joueur passe la ligne d'arrivée
signal bumped(what: String)

const TOURS := 3
## v : vitesse du joueur, eux : celle des autres ; elan et repos : durée du turbo et temps de recharge ; glisse, pied, prise, dehors :
## de côté, à quelle vitesse on y arrive, l'adhérence, et ce que pousse un virage ; choc : longueur et largeur d'un coureur ;
## rampe : demi-longueur, demi-largeur, hauteur, puis envol et sa durée ; vue : recul lent, recul rapide, hauteur, visée devant, hauteur visée
const REGLES := {
	"roller": {"v": 8.45, "eux": 7.72, "elan": 3.0, "repos": 10.0, "turbo": 1.34, "plaque": 1.26, "bord": 0.42, "glisse": 4.6, "pied": 5.0, "prise": 9.0, "dehors": 0.050,
		"acc": [9.5, 4.6], "frein": 6.5, "choc": [1.05, 0.86], "rampe": [1.45, 1.45, 0.62, 0.95, 0.86], "saut": [0.78, 0.62], "vue": [3.7, 4.6, 1.95, 3.4, 0.86], "champ": [50.0, 61.0],
		"grille": [1.6, 1.25, 1.5], "canon": 5.0, "ligne": [9.0, 30.0, 2.3, 2.9], "plot": 0.56, "etoile": 0.85, "plaque_l": 1.15, "fin": 4.2},
	"voiture": {"v": 17.0, "eux": 15.6, "elan": 2.2, "repos": 9.0, "turbo": 1.28, "plaque": 1.22, "bord": 0.70, "glisse": 7.6, "pied": 9.0, "prise": 7.0, "dehors": 0.030,
		"acc": [17.0, 8.0], "frein": 11.0, "choc": [1.80, 1.24], "rampe": [2.2, 2.2, 0.72, 1.05, 0.92], "saut": [], "vue": [5.0, 6.4, 2.45, 5.6, 0.90], "champ": [54.0, 68.0],
		"grille": [2.4, 2.2, 2.3], "canon": 10.0, "ligne": [17.0, 44.0, 3.4, 4.3], "plot": 0.86, "etoile": 1.20, "plaque_l": 1.55, "fin": 8.0, "derape": true, "pente": 0.25},
	"moto": {"v": 14.2, "eux": 13.0, "elan": 2.4, "repos": 9.5, "turbo": 1.30, "plaque": 1.24, "bord": 0.48, "glisse": 6.4, "pied": 7.5, "prise": 8.0, "dehors": 0.036,
		"acc": [14.0, 6.6], "frein": 9.5, "choc": [1.70, 0.92], "rampe": [2.0, 1.7, 1.05, 1.85, 1.30], "saut": [0.85, 0.72], "vue": [4.5, 5.6, 2.25, 4.8, 0.95], "champ": [52.0, 65.0],
		"grille": [2.1, 1.8, 1.8], "canon": 8.5, "ligne": [13.0, 38.0, 2.7, 3.4], "plot": 0.66, "etoile": 1.05, "plaque_l": 1.45, "fin": 7.0, "figure": 0.52, "pente": 0.35}}
const MINI := [0.0, 0.60, 1.00, 1.50]     ## ce que rend un dérapage, selon sa charge
const CHARGE := [0.55, 1.20, 2.00]        ## et le temps qu'il faut tenir

var fx: Effects                      ## d'où viennent fumée et poussière (facultatif)
var piste: LieuCircuit
var track: Circuit
var rules: Dictionary = REGLES.roller
var kind := "roller"
var racers: Array[Dictionary] = []
var me := {}
var steer := 0.0                     ## voulu par le joueur, de -1 (gauche) à 1 (droite)
var running := false
var time := 0.0
var stars := 0                       ## étoiles attrapées par le joueur
var help := false                    ## conduite aidée (réglage « simplifié »)
var hard := 0.0                      ## de 0 à 1 : les autres progressent avec nos victoires

var _long := 175.0
var _taken := {}                     ## étoile -> heure où elle revient
var _down := {}                      ## plot renversé -> heure où il se relève
var _cones: Array[Node3D] = []
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _fov := 50.0
var _back := 3.7
var _side := 0.0
var _high := 0.0
var _swing := 0.0                    ## après l'arrivée, la caméra passe devant
var _rng := RandomNumberGenerator.new()


func setup(p: LieuCircuit, runners: Array) -> void:
	## runners : [{nom, fiche} ou {nom, look} pour le joueur], dans l'ordre de la grille.
	piste = p
	track = p.track
	kind = p.sort()
	rules = REGLES[kind]
	_long = track.long
	_back = rules.vue[0]
	_fov = rules.champ[0]
	_rng.randomize()
	_cones = piste.cones
	for k in runners.size():
		_add(k, runners[k])
	_place_all(0.016)
	snap_camera()


func _add(k: int, d: Dictionary) -> void:
	var node := Node3D.new()
	add_child(node)
	var rig: CharacterRig
	if d.has("look"):
		rig = Avatar.new()
		node.add_child(rig)
		(rig as Avatar).apply_look(d.look)
	else:
		rig = HabitantRig.new()
		node.add_child(rig)
		(rig as HabitantRig).build(d.fiche)
	var ride := Monture.new()
	ride.avatar = rig
	node.add_child(ride)
	ride.ride(kind, int(d.get("couleur", k)))
	var g: Array = rules.grille
	var r := {"nom": d.nom, "k": k, "node": node, "rig": rig, "ride": ride, "s": -float(g[0]) - float(g[1]) * k, "u": [-float(g[2]), 0.0, float(g[2])][k % 3] * (1.0 if k < 3 else 0.8) + (0.0 if k < 3 else 0.35), "v": 0.0, "vu": 0.0, "energy": 0.0, "boost": 0.0,
		"pad": 0.0, "trip": 0.0, "air": -1.0, "air_t": 0.6, "y0": 0.0, "h": 0.65, "lift": 0.0, "lap": 0, "end": -1.0, "place": 0, "moi": d.get("moi", d.has("look")), "qui": int(d.get("qui", 0)), "loin": d.get("loin", false), "net": {}, "skill": float(d.get("force", 0.5)), "want": 0.0, "think": 0.0, "side": _rng.randf_range(-1.2, 1.2) * track.large / 3.6, "was": 0.0,
		"hold": false, "slide": 0.0, "charge": 0.0, "yaw": 0.0, "head": 0.0, "tilt": 0.0, "trick": -1.0, "figure": "", "sens": 1.0}
	racers.append(r)
	if r.moi:
		me = r
	if fx and kind != "roller":
		r["fumee"] = fx.trail(Color(0.96, 0.96, 1.0, 0.60) if kind == "voiture" else Color(0.88, 0.66, 0.42, 0.62), 0.42 if kind == "voiture" else 0.34)
		add_child(r.fumee)


func go(good_start := false) -> void:
	running = true
	time = 0.0
	for r in racers:
		r.v = 1.5
		r.energy = 0.35 if r.moi else _rng.randf_range(0.1, 0.5)
	if good_start:
		me.pad = 1.3
		me.v = rules.canon


func boost() -> bool:
	## Le turbo : quelques secondes d'élan, une fois la jauge pleine.
	if not running or me.energy < 1.0 or me.end >= 0.0:
		return false
	me.boost = rules.elan
	me.energy = 0.0
	Jeu.stat("elans")
	return true


func jump() -> bool:
	## À terre, un petit saut (rollers et moto). En l'air, à moto : une figure.
	if not running or me.trip > 0.0:
		return false
	if me.air >= 0.0:
		return trick()
	if rules.saut.is_empty():
		return false
	_hop(me, rules.saut[0], rules.saut[1])
	return true


func trick() -> bool:
	## Une figure : elle ne part que s'il reste le temps de la finir. Réussie, elle relance la moto quand elle retombe.
	if not can_trick(me):
		return false
	_show_off(me, steer)
	return true


func can_trick(r: Dictionary) -> bool:
	return rules.has("figure") and running and r.air >= 0.0 and r.trick < 0.0 and (1.0 - r.air) * r.air_t > float(rules.figure) + 0.04


func _show_off(r: Dictionary, way: float) -> void:
	r.trick = 0.0
	r.figure = "vrille" if absf(way) > 0.35 else "salto"
	r.sens = signf(way) if absf(way) > 0.35 else 1.0


func hold(on: bool) -> void:
	## Le bouton « Dérapage », tenu ou lâché.
	if not me.is_empty():
		me.hold = on


func charge_of(r: Dictionary) -> int:
	## Ce que vaut le dérapage en cours : 0 rien, puis 1, 2 ou 3.
	var n := 0
	for c: float in CHARGE:
		if r.slide != 0.0 and r.charge >= c:
			n += 1
	return n


func _hop(r: Dictionary, h: float, t: float) -> void:
	r.air = 0.0
	r.air_t = t
	r.h = h
	r.y0 = r.lift


func place_of(r: Dictionary) -> int:
	if r.end >= 0.0:
		return r.place
	var n := 1
	for o in racers:
		if o != r and (o.end >= 0.0 or o.s > r.s):
			n += 1
	return n


func order() -> Array:
	var l := racers.duplicate()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return place_of(a) < place_of(b))
	return l


func lap_of(r: Dictionary) -> int:
	return clampi(int(floorf(maxf(r.s, 0.0) / _long)) + 1, 1, TOURS)


func _process(delta: float) -> void:
	var d := minf(delta, 0.05)
	var left := minf(delta, 0.25)
	# un téléphone qui peine garde la même course : on avance par petits pas
	while left > 0.0001:
		var h := minf(left, 1.0 / 45.0)
		_step(h)
		left -= h
	_place_all(d)


# --- la course ---------------------------------------------------------------------------------------------------------------

func _step(h: float) -> void:
	if running:
		time += h
	for r in racers:
		if running and r.loin:
			_drive_far(r, h)
		elif running:
			_drive(r, h)
	if running:
		_bump(h)
	for i: int in _taken.keys():
		if time > _taken[i]:
			_taken.erase(i)
			if is_instance_valid(piste.stars[i]):
				piste.stars[i].visible = true
	for i: int in _down.keys():
		if time > _down[i]:
			_down.erase(i)
			_cones[i].visible = true


func _drive(r: Dictionary, h: float) -> void:
	var over: bool = r.end >= 0.0
	var k := track.bend(r.s)
	var turn := 0.0
	if r.moi and not over:
		turn = steer
		if help:
			turn = clampf(steer + (_line(r, k) - r.u) * 0.22, -1.0, 1.0)
	else:
		turn = _think(r, k, h)
	for q: String in ["boost", "pad", "trip"]:
		r[q] = maxf(0.0, r[q] - h)
	if r.boost <= 0.0 and not over:
		r.energy = minf(1.0, r.energy + h / float(rules.repos))
	if rules.has("derape"):
		turn = _slide(r, turn, h)
	# l'allure
	var top: float = rules.v if r.moi else float(rules.eux) * lerpf(0.955, 1.045, r.skill) * lerpf(1.0, 1.055, hard)
	if not r.moi:
		# les autres nous attendent un peu, ou s'accrochent : la course reste serrée
		var gap: float = _pack() - r.s
		top *= 1.0 + clampf(gap / 60.0, -0.045, 0.060)
	if r.boost > 0.0:
		top *= rules.turbo
	if r.pad > 0.0:
		top *= rules.plaque
	if r.trip > 0.0:
		top *= 0.46
	if r.slide != 0.0:
		top *= 0.975
	if rules.has("pente"):
		top *= 1.0 - clampf(track.slope(r.s) * float(rules.pente), -0.08, 0.08)      # ça tire dans les côtes, ça file dans les descentes
	if absf(r.u) > track.large - float(rules.bord) - 0.22:
		top *= 0.88                      # on frotte la bordure
	if over:
		top = lerpf(r.v, rules.fin, 0.02)
	r.v = move_toward(r.v, top, h * (float(rules.acc[0]) if r.v < top and (r.boost > 0.0 or r.pad > 0.0) else (float(rules.acc[1]) if r.v < top else float(rules.frein))))
	# de côté : on glisse, et un virage pousse vers l'extérieur
	var grip := 3.2 if r.air >= 0.0 else float(rules.prise)
	r.vu = lerpf(r.vu, turn * float(rules.glisse) * clampf(r.v / float(rules.pied), 0.2, 1.0), 1.0 - exp(-h * grip))
	r.u += r.vu * h + k * r.v * r.v * float(rules.dehors) * h
	var lim := track.large - float(rules.bord)
	if absf(r.u) > lim:
		r.u = clampf(r.u, -lim, lim)
		r.vu *= -0.25
	var from: float = r.s
	r.s += r.v / clampf(1.0 + k * r.u, 0.62, 1.55) * h
	_ground(r, h)
	if over:
		return
	_meet(r, from)
	var lap := int(floorf(r.s / _long))
	if lap > r.lap:
		r.lap = lap
		if lap >= TOURS:
			_finish(r)
		elif r.moi:
			lap_done.emit(lap + 1)


func _pack() -> float:
	## Où en sont les joueurs : à plusieurs, les habitants se règlent sur leur peloton.
	var l := racers.filter(func(o: Dictionary) -> bool: return int(o.qui) > 0 and not o.get("parti", false))
	return float(me.s) if l.size() < 2 else l.reduce(func(a: float, o: Dictionary) -> float: return a + float(o.s), 0.0) / l.size()


func far(r: Dictionary, l: Array) -> void:
	## Ce qu'un autre téléphone dit de ce coureur : distance, écart, vitesse, et ce qu'il fait.
	if l.size() != 4:
		return
	r.net = {"s": Protocole.real(l[0], -40.0, _long * (TOURS + 2)), "u": Protocole.real(l[1], -track.large, track.large), "v": Protocole.real(l[2], 0.0, 60.0)}
	var f := Protocole.num(l[3], 0, 127)
	r.boost = maxf(r.boost, 0.3) if f & 1 else 0.0
	r.pad = maxf(r.pad, 0.3) if f & 2 else 0.0
	r.trip = maxf(r.trip, 0.3) if f & 4 else 0.0
	r.slide = -1.0 if f & 8 else (1.0 if f & 16 else 0.0)
	if f & 32 and r.air < 0.0 and not rules.saut.is_empty() and not _on_ramp(r):
		_hop(r, rules.saut[0], rules.saut[1])
	if f & 64 and r.air >= 0.0 and r.trick < 0.0 and can_trick(r):
		_show_off(r, 1.0)


func _on_ramp(r: Dictionary) -> bool:
	return track.list("rampes").any(func(p: Array) -> bool: return absf(track.ahead(r.s, float(p[0]))) < float(rules.rampe[0]) * 2.2)


func _drive_far(r: Dictionary, h: float) -> void:
	## Un coureur conduit ailleurs : on prolonge ce que l'on sait de lui, et l'on rattrape l'écart en douceur.
	for q: String in ["boost", "pad", "trip"]:
		r[q] = maxf(0.0, r[q] - h)
	if r.net.is_empty():
		return
	var n: Dictionary = r.net
	n.s = float(n.s) + float(n.v) * h
	r.v = lerpf(r.v, float(n.v), 1.0 - exp(-h * 8.0))
	r.s += r.v * h
	r.s = float(n.s) if absf(float(n.s) - r.s) > 14.0 else lerpf(r.s, float(n.s), 1.0 - exp(-h * 5.0))
	var u: float = r.u
	r.u = lerpf(r.u, float(n.u), 1.0 - exp(-h * 9.0))
	r.vu = lerpf(r.vu, (r.u - u) / maxf(h, 0.001), 0.2)
	_ground(r, h)
	r.lap = maxi(r.lap, int(floorf(r.s / _long)))
	if r.end < 0.0 and int(r.qui) == 0 and r.s >= TOURS * _long:
		_finish(r)


func stop_me() -> void:
	## La course est finie pour tout le monde : même si je n'ai pas passé la ligne, je m'arrête là.
	if me.end < 0.0:
		_finish(me)


func _slide(r: Dictionary, turn: float, h: float) -> float:
	## Le dérapage : on tient le bouton en tournant, la voiture se met de travers et serre le virage. Quand on lâche, un petit turbo,
	## d'autant plus fort que l'on a tenu longtemps.
	var can: bool = r.hold and r.trip <= 0.0 and r.air < 0.0 and r.end < 0.0 and r.v > float(rules.v) * 0.5
	if r.slide == 0.0:
		if can and absf(turn) > 0.22:
			r.slide = signf(turn)
			r.charge = 0.0
			if r.moi:
				bumped.emit("derape")
		return turn
	if not can:
		var n := charge_of(r)
		if n > 0 and r.trip <= 0.0 and r.end < 0.0:
			r.pad = maxf(r.pad, MINI[n])
			if r.moi:
				Jeu.stat("derapages")
				bumped.emit("mini%d" % n)
		r.slide = 0.0
		r.charge = 0.0
		return turn
	var was := charge_of(r)
	r.charge += h * (0.72 + 0.45 * clampf(turn * r.slide, -0.6, 1.0))
	if r.moi and charge_of(r) > was:
		bumped.emit("charge%d" % charge_of(r))
	return clampf(turn * 0.70 + r.slide * 0.52, -1.25, 1.25)


func _finish(r: Dictionary) -> void:
	var n := 1
	for o in racers:
		if o.end >= 0.0:
			n += 1
	r.place = n
	r.end = time
	r.boost = 0.0
	if r.moi:
		crossed.emit(n)


func close_ranks() -> void:
	## Le joueur est arrivé : les derniers reçoivent le temps qu'ils auraient fait.
	var rest := racers.filter(func(r: Dictionary) -> bool: return r.end < 0.0)
	rest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s > b.s)
	var n := racers.size() - rest.size()
	for r: Dictionary in rest:
		n += 1
		r.place = n
		r.end = time + maxf(0.2, (TOURS * _long - r.s) / maxf(float(rules.eux), 1.0))


func _ground(r: Dictionary, h: float) -> void:
	## Hauteur au-dessus de la piste : tremplins, sauts et figures.
	var base := 0.0
	var J: Array = rules.rampe
	for p: Array in track.list("rampes"):
		var ds := track.ahead(r.s, float(p[0]))        # distance qui reste jusqu'au milieu du tremplin
		if absf(ds) < J[0] and absf(r.u - float(p[1])) < J[1]:
			var t := (float(J[0]) - ds) / (2.0 * float(J[0]))
			base = float(J[2]) * pow(clampf(t, 0.0, 1.0), 1.7)
			if t > 0.93 - 0.5 * r.v * h / float(J[0]) and r.air < 0.0 and r.v > 3.0:
				_hop(r, J[3], J[4])
				r.y0 = base
				r["envol"] = true
				if r.moi:
					bumped.emit("tremplin")
				elif rules.has("figure") and _rng.randf() < 0.25 + 0.5 * r.skill:
					_show_off(r, _rng.randf_range(-1.0, 1.0))
	if r.trick >= 0.0:
		r.trick = minf(1.0, r.trick + h / float(rules.figure))
	if r.air >= 0.0:
		r.air += h / r.air_t
		var a: float = r.air
		r.lift = lerpf(r.y0, 0.0, a) + r.h * 4.0 * a * (1.0 - a)
		if a >= 1.0 or r.lift < base and a > 0.5:
			r.air = -1.0
			r.lift = base
			if r.get("envol", false):
				r.pad = maxf(r.pad, 0.75)      # bien retomber donne un petit élan
				r["envol"] = false
			var done: bool = r.trick >= 1.0
			r.trick = -1.0
			if done:
				r.pad = maxf(r.pad, 1.35)
				r.energy = minf(1.0, r.energy + 0.22)
			if r.moi:
				if done:
					Jeu.stat("figures")
				bumped.emit("figure" if done else "pose")
	else:
		r.lift = move_toward(r.lift, base, h * 6.0) if base < r.lift else base


func _ahead(s: float, target: float) -> float:
	return track.ahead(s, target)


func _meet(r: Dictionary, from: float) -> void:
	## Ce que l'on croise entre deux pas : plaques d'élan, plots, flaques, étoiles.
	var step: float = r.s - from
	var pads := track.list("elans")
	for i in pads.size():
		var e: Array = pads[i]
		if r.lift < 0.25 and absf(track.ahead(r.s, float(e[0]))) < 1.6 + step * 0.5 and absf(r.u - float(e[1])) < float(rules.plaque_l):
			if r.pad < 0.4 and r.moi:
				bumped.emit("elan")
				piste.pads[i].set_shader_parameter("eveil", 1.0)
				piste.create_tween().tween_property(piste.pads[i], "shader_parameter/eveil", 0.0, 0.5)
			r.pad = maxf(r.pad, 0.95)
	var cones := track.list("plots")
	for i in cones.size():
		var c: Array = cones[i]
		if not _down.has(i) and _passed(from, r.s, float(c[0])) and absf(r.u - float(c[1])) < float(rules.plot) and r.lift < 0.42:
			_down[i] = time + 9.0
			_cones[i].visible = false
			_trip(r, 0.75, "plot")
	for c: Array in track.list("huiles"):
		if r.trip <= 0.0 and _passed(from, r.s, float(c[0])) and absf(r.u - float(c[1])) < 1.05 and r.lift < 0.20:
			_trip(r, 0.85, "huile")
	if not r.moi:
		return
	var l := track.list("etoiles")
	for i in l.size():
		var c: Array = l[i]
		if not _taken.has(i) and absf(track.ahead(r.s, float(c[0]))) < 0.75 + step * 0.5 and absf(r.u - float(c[1])) < float(rules.etoile) and r.lift < 1.2:
			_taken[i] = time + 7.0
			piste.stars[i].visible = false
			stars += 1
			if r.boost <= 0.0:
				r.energy = minf(1.0, r.energy + 0.16)
			bumped.emit("etoile")


func _trip(r: Dictionary, t: float, what: String) -> void:
	r.trip = t
	r["bute"] = what
	r["bute_t"] = t
	if r.rig.anim.has_animation("surprise") and kind == "roller":
		r.rig.play_action("surprise")
	if r.moi:
		bumped.emit(what)


func _passed(a: float, b: float, target: float) -> bool:
	return track.ahead(a, target) >= 0.0 and track.ahead(b, target) < 0.0 and b - a < 5.0


func _bump(h: float) -> void:
	## Deux coureurs ne se traversent pas : ils s'écartent, et celui de derrière lève le pied.
	var L: float = rules.choc[0]
	var W: float = rules.choc[1]
	for i in racers.size():
		for j in range(i + 1, racers.size()):
			var a := racers[i]
			var b := racers[j]
			var ds: float = b.s - a.s
			var du: float = b.u - a.u
			if absf(ds) > L or absf(du) > W or absf(a.lift - b.lift) > 0.7:
				continue
			var way := signf(du) if absf(du) > 0.02 else (1.0 if i % 2 else -1.0)
			var push := (W - absf(du)) * 5.0 * h
			a.u -= way * push * (0.35 if a.moi else 1.0)
			b.u += way * push * (0.35 if b.moi else 1.0)
			var behind := a if ds > 0.0 else b
			if behind.loin:
				continue
			if absf(du) < W * 0.52 and absf(ds) > L * 0.33:
				behind.v = minf(behind.v, (b if ds > 0.0 else a).v + 0.25)


func _line(r: Dictionary, k: float) -> float:
	## La bonne trajectoire : l'intérieur du virage qui vient, en évitant plots, flaques et bordures.
	var L: Array = rules.ligne
	var k2 := track.bend(r.s + float(L[0]))
	var goal := clampf(-(k * 0.6 + k2) * float(L[1]), -float(L[2]), float(L[2])) + float(r.side)
	var see := float(L[0]) * 0.9
	for c: Array in track.list("plots"):
		var ds := track.ahead(r.s, float(c[0]))
		if ds > 0.0 and ds < see and absf(goal - float(c[1])) < float(rules.plot) * 1.7:
			goal = float(c[1]) + float(rules.plot) * (1.95 if goal > float(c[1]) else -1.95)
	for c: Array in track.list("huiles"):
		var ds := track.ahead(r.s, float(c[0]))
		if ds > 0.0 and ds < see and absf(goal - float(c[1])) < 1.5:
			goal = float(c[1]) + (1.9 if goal > float(c[1]) else -1.9)
	return clampf(goal, -float(L[3]), float(L[3]))


func _think(r: Dictionary, k: float, h: float) -> float:
	## Les autres coureurs : trajectoire, dépassements, élans et petits sauts.
	r.think -= h
	if r.think <= 0.0:
		r.think = _rng.randf_range(0.20, 0.45)
		if _rng.randf() < 0.08:
			r.side = _rng.randf_range(-1.3, 1.3) * track.large / 3.6
		var goal := _line(r, k)
		for e: Array in track.list("elans"):
			var ds := track.ahead(r.s, float(e[0]))
			if ds > 1.0 and ds < float(rules.ligne[0]) * 1.55 and _rng.randf() < 0.30 + 0.5 * r.skill:
				goal = float(e[1])
		var W: float = rules.choc[1]
		for o in racers:
			if o != r and o.s > r.s and o.s - r.s < float(rules.choc[0]) * 3.2 and absf(o.u - goal) < W * 1.05 and o.v < r.v + 0.4:
				goal = o.u + W * (1.45 if goal >= o.u and o.u < 2.0 or o.u < -2.0 else -1.45)
		r.want = clampf(goal, -float(rules.ligne[3]) - 0.1, float(rules.ligne[3]) + 0.1)
		if r.energy >= 1.0 and absf(k) < 0.035 and _rng.randf() < 0.10 + 0.14 * r.skill:
			r.boost = float(rules.elan) * 0.8
			r.energy = 0.0
		if rules.has("derape"):
			# les bons pilotes dérapent dans les longs virages
			var k2 := track.bend(r.s + 6.0)
			r.hold = absf(k2) > 0.045 and (r.hold or _rng.randf() < 0.15 + 0.55 * r.skill)
	return clampf((r.want - r.u) * 0.9 - r.vu * 0.10, -1.0, 1.0)


# --- l'image ---------------------------------------------------------------------------------------------------------------------

func _place_all(delta: float) -> void:
	for r in racers:
		var p := track.at(r.s, r.u, r.lift)
		var yaw := track.heading(r.s) - clampf(r.vu / maxf(r.v, 3.0), -0.5, 0.5)
		var ride: Monture = r.ride
		# de travers dans un dérapage, en toupie sur une flaque
		r.yaw = lerpf(r.yaw, -r.slide * 0.46, 1.0 - exp(-delta * 8.0))
		var spin := 0.0
		if kind != "roller" and r.trip > 0.0:
			var t := 1.0 - float(r.trip) / maxf(float(r.get("bute_t", 0.75)), 0.1)
			spin = smoothstep(0.0, 1.0, t) * TAU if r.get("bute", "") == "huile" and kind == "voiture" else sin(t * PI * 3.0) * 0.30 * (1.0 - t)
		r.node.position = p
		r.head = lerp_angle(r.get("head", yaw), yaw, 1.0 - exp(-delta * 12.0)) if r.was != 0.0 else yaw
		if rules.has("pente"):
			r.tilt = lerpf(r.tilt, -atan(track.slope(r.s)), 1.0 - exp(-delta * (10.0 if r.air < 0.0 else 3.0)))
		r.node.rotation = Vector3(r.tilt, r.head + r.yaw + spin, 0.0)
		ride.speed = r.v
		ride.pushing = r.v > 0.6 and r.air < 0.0 and r.boost <= 0.0
		ride.turning = lerpf(ride.turning, angle_difference(yaw, r.was) / maxf(delta, 0.004) * 0.5 + r.vu * 0.28, 1.0 - exp(-delta * 9.0)) if r.was != 0.0 else 0.0
		ride.air = r.air
		ride.stunt = [r.figure, r.trick, r.sens] if r.trick >= 0.0 else []
		ride.wheelie = 1.0 if r.boost > 0.0 and r.air < 0.0 and r.boost > float(rules.elan) - 0.9 else 0.0
		r.was = yaw if yaw != 0.0 else 0.0001
		ride.roll(delta)
		if r.has("fumee"):
			_smoke(r)
	_clear_view()


func _clear_view() -> void:
	## Un concurrent qui passe tout contre la caméra boucherait l'écran : on ne le montre plus tant qu'il y est.
	if _eye == Vector3.ZERO or _look.is_equal_approx(_eye):
		return
	var v := Transform3D(Basis.looking_at(_look - _eye), _eye).affine_inverse()
	for r in racers:
		if r.moi:
			continue
		var p: Vector3 = v * (r.node as Node3D).to_global(Vector3(0, 0.55, 0))
		var near := 1.75 if kind == "roller" else 2.15
		(r.node as Node3D).visible = -p.z > (near + 0.30 if not (r.node as Node3D).visible else near) or -p.z < -1.6


func _smoke(r: Dictionary) -> void:
	## Ce que soulèvent les roues arrière : la fumée d'un dérapage, dont la couleur dit la charge ; la poussière du canyon.
	var p: CPUParticles3D = r.fumee
	var back := Vector3(-r.slide * 0.42, 0.08, -0.62)
	p.position = r.node.transform * back
	if kind == "voiture":
		p.emitting = running and r.air < 0.0 and (r.slide != 0.0 or r.trip > 0.0)
		p.color = [Color(0.96, 0.96, 1.0, 0.55), Color(0.45, 0.78, 1.0, 0.85), Color(1.0, 0.66, 0.26, 0.9), Color(1.0, 0.44, 0.74, 0.95)][charge_of(r)]
	else:
		p.emitting = running and r.air < 0.0 and r.v > float(rules.v) * 0.4


func eye(delta: float) -> Array:
	## La caméra court derrière le joueur ; après l'arrivée, elle passe devant lui.
	var V: Array = rules.vue
	var ease_ := 1.0 - exp(-delta * 9.0)
	var fast := clampf((float(me.v) - float(rules.v) * 0.71) / (float(rules.v) * 0.59), 0.0, 1.0)
	if me.end >= 0.0:
		_swing = move_toward(_swing, 1.0, delta * 0.8)
	_back = lerpf(_back, lerpf(V[0], V[1], fast), 1.0 - exp(-delta * 2.6))
	_side = lerpf(_side, me.u, 1.0 - exp(-delta * 6.0))
	_high = lerpf(_high, me.lift, 1.0 - exp(-delta * 7.0))
	# le long de la piste, la caméra colle au coureur ; elle n'est souple que de côté et en hauteur
	var a := piste.to_global(track.at(me.s - _back, _side * 0.80, float(V[2]) + _high * 0.35))
	var b := piste.to_global(track.at(me.s + float(V[3]), _side * 0.88, float(V[4]) + _high * 0.5))
	if _swing > 0.0:
		var w := smoothstep(0.0, 1.0, _swing)
		a = a.lerp(piste.to_global(track.at(me.s + float(V[0]) * 1.19, me.u - 1.6, 1.5)), w)
		b = b.lerp(piste.to_global(track.at(me.s, me.u, 0.95 + me.lift)), w)
	_eye = a if _swing <= 0.0 else _eye.lerp(a, ease_)
	_look = b if _swing <= 0.0 else _look.lerp(b, 1.0 - exp(-delta * 13.0))
	var F: Array = rules.champ
	_fov = lerpf(_fov, lerpf(F[0], F[1], fast) if not Settings.get_v("reduce_motion") else float(F[0]) + 2.0, 1.0 - exp(-delta * 4.0))
	return [_eye, _look, _fov]


func snap_camera() -> void:
	var V: Array = rules.vue
	_side = me.u
	_eye = piste.to_global(track.at(me.s - _back, _side * 0.80, V[2]))
	_look = piste.to_global(track.at(me.s + float(V[3]), _side * 0.88, V[4]))
	_fov = rules.champ[0]
