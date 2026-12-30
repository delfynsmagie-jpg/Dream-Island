class_name OmbresManoir
extends Nuee
## Les ombres du manoir. Mêmes règles que dans la grande cage, mais salle après salle, et le Baron Courant-d'Air tout au bout.
## À plusieurs, le meneur les fait bouger ; les autres montrent ce qu'il dit, tirent pour de vrai et surveillent leurs propres cœurs.

signal cleared
signal say_wave(text: String)

const BARON := {"baron": {"pv": 130, "v": 1.05, "pts": 80, "r": 0.98, "h": 1.45, "mesh": "baron", "file": "defis", "k": 0.92}}
## salle -> vagues ; chaque vague : ce qu'on lit, et qui vient
const VAGUES_SALLE := {
	1: [["Des gouttes d'ombre !", {"goutte": 5}], ["Et ça vole", {"goutte": 3, "chauve": 2}]],
	2: [["Les portraits se vident", {"chauve": 3, "goutte": 3}], ["Celles-là crachent", {"cracheur": 2, "goutte": 3}], ["Encore une petite visite", {"chauve": 2, "cracheur": 1, "goutte": 3}]],
	3: [["Attention, ça pique", {"piquante": 2, "goutte": 3}], ["Gare aux flammes froides", {"cracheur": 2, "chauve": 3}], ["La vaisselle s'en mêle", {"piquante": 2, "cracheur": 1, "goutte": 3}]],
	4: [["Un gros dodu !", {"dodue": 1, "goutte": 3}], ["Tout le salon !", {"piquante": 2, "chauve": 3, "cracheur": 1}], ["Et son cousin", {"dodue": 1, "chauve": 2, "goutte": 2}]],
	5: [["Le Baron Courant-d'Air !", {"baron": 1}]],
}

var home: LieuManoir
var donjon: Donjon
var boss := true
var crew := 1                        ## combien nous sommes
var room := 0
var lost := 0                        ## fois où l'on s'est assis
var baron := {}

var _waves: Array = []
var _wands := {}                     ## joueur -> sa baguette, dans sa main, vue d'ici
var _next_id := 1
var _all := {}


func setup(m: Main, p: LieuSpecial) -> void:
	super(m, p)
	for id: int in donjon.crew:
		var a := donjon.friend(id) if id != donjon.recess.me() else null
		if a and a.avatar:
			_wands[id] = _give_wand(a.avatar)
	if donjon.crew.size() > 1:
		_far_star = blue(Modeles.mesh("piste", "etoile_bonus"))


func leave() -> void:
	for id: int in _wands.keys():
		drop_wand(id)
	super()


func drop_wand(id: int) -> void:
	if _wands.has(id) and is_instance_valid(_wands[id]):
		_wands[id].get_parent().queue_free()
	_wands.erase(id)


func fired(from: Vector3, dir: Vector3) -> void:
	donjon.tell_shot(from, dir)


func shot_of(id: int, from: Vector3, dir: Vector3) -> void:
	## Un ami vient de tirer : son étoile part de sa baguette, telle qu'on la voit ici.
	var at := from
	if _wands.has(id) and is_instance_valid(_wands[id]):
		var w: Vector3 = _wands[id].global_position - Interieur.ORIGIN
		if w.distance_to(from) < 2.5:
			at = w
	if running:
		_star(at, dir, true)
		Son.play("tir", -17.0, randf_range(0.80, 0.92))


func nova() -> bool:
	var ok := super()
	if ok:
		donjon.tell_nova()
	return ok


func nova_of(p: Vector2) -> void:
	## L'étoile géante d'un ami.
	if running and p.length() < 400.0:
		_ring(p, 5.6, 0.45, Color("#ffe58a"), true)
		main.fx.burst("etoile", Interieur.ORIGIN + Vector3(p.x, 0.9, p.y), 26)
		Son.play("etoile_geante", -9.0)


func kinds() -> Dictionary:
	if _all.is_empty():
		_all = SORTES.merged(BARON)
	return _all


func waves() -> Dictionary:
	return VAGUES_SALLE


func area() -> Rect2:
	return home.sol.salles[clampi(room, 0, home.sol.salles.size() - 1)]


func hold_in(p: Vector2, r: float) -> Vector2:
	var a := area().grow(-r - 0.15)
	return Vector2(clampf(p.x, a.position.x, a.end.x), clampf(p.y, a.position.y, a.end.y))


func outside(p: Vector2, _more: float) -> bool:
	return not area().grow(-0.05).has_point(p) and home.sol.room_of(p) != home.here


func spot() -> Vector2:
	var a := area().grow(-1.3)
	var at := a.get_center()
	for k in 16:
		at = Vector2(randf_range(a.position.x, a.end.x), randf_range(a.position.y, a.end.y))
		if donjon.all_spots().all(func(p: Vector2) -> bool: return p.distance_to(at) > 3.4) and not home.walk.touches(at + home.walk.origin, 0.5):
			break
	return at


func prey(p: Vector2) -> Vector2:
	var best := me()
	var bd := 1e9
	for q: Vector2 in donjon.standing():
		if q.distance_to(p) < bd:
			bd = q.distance_to(p)
			best = q
	return best


func left() -> float:
	return 999.0


func wake(k: int) -> void:
	## La salle k s'éveille.
	room = k
	_waves = (waves().get(k, []) as Array).duplicate(true)
	_queue.clear()
	_call_wave()


func _call_wave() -> void:
	if _waves.is_empty():
		return
	var w: Array = _waves.pop_front()
	say_wave.emit(w[0])
	Son.play("vague_ombres", -4.0)
	if not boss:
		return
	var at := time + 0.3
	for kind: String in w[1]:
		var n := int(w[1][kind])
		if kind not in LOURDS:
			n = roundi(n * (1.0 + 0.55 * (crew - 1)) * (1.0 + 0.35 * hard))
		elif kind == "dodue":
			n += crew - 1
		for i in n:
			_queue.append([at, kind])
			at += 0.26


func _spawns(_h: float) -> void:
	if not boss or room == 0:
		return
	while not _queue.is_empty() and _queue[0][0] <= time and _alive() < FOULE:
		var kind: String = _queue.pop_front()[1]
		_spawn(kind, Vector2(area().get_center().x, area().position.y + 3.2) if kind == "baron" else Vector2.INF)
	if _queue.is_empty() and _alive() == 0:
		if _waves.is_empty():
			room = 0
			cleared.emit()
		else:
			donjon.tell_wave(waves()[room].size() - _waves.size())
			_call_wave()


func _spawn(kind: String, at := Vector2.INF) -> Dictionary:
	var f := super(kind, at)
	f["id"] = _next_id
	_next_id += 1
	if kind in LOURDS or kind == "piquante":
		f.pv = ceili(float(f.pv) * (1.0 + 0.55 * (crew - 1)))
		f.max = f.pv
	if kind == "baron":
		f["phase"] = 0
		f["yaw0"] = 0.0
		baron = f
		Son.play("ombre_grogne", 0.0, 0.7)
	return f


# --- le Baron --------------------------------------------------------------------------------------------------------------------------

func other(f: Dictionary, way: Vector2, d: float, v: float) -> void:
	var part := float(f.pv) / float(f.max)
	var ph := 0 if part > 0.66 else (1 if part > 0.33 else 2)
	if ph > int(f.phase):
		f.phase = ph
		f.step = "colere"
		f.t = 1.3
		say_wave.emit(donjon.mots().colere[ph])
		donjon.tell_word(ph)
		Son.play("ombre_grogne", 0.0, 0.62)
	match f.step:
		"colere":
			f.to = Vector2.ZERO
			if f.t <= 0.0:
				for k in 2 + ph + (crew - 1):
					_spawn("goutte" if k % 3 != 2 else "chauve", hold_in((f.p as Vector2) + Vector2.from_angle(f.ph + k * 2.2) * 2.4, 0.8))
				f.step = ""
				f.t = 1.2
		"leve":
			f.to = Vector2.ZERO
			if f.t <= 0.0:
				Son.play("eboulis", -4.0, 0.8)
				Settings.vibrate(25)
				main.fx.burst("poussiere", Interieur.ORIGIN + Vector3(f.p.x, 0.2, f.p.y), 18)
				shock(f.p, 3.5)
				f.step = "repos"
				f.t = 1.1
		"tourne":
			# une spirale de boules
			f.to = Vector2.ZERO
			f.n += 1
			if f.t <= 0.0:
				f.step = "repos"
				f.t = 1.0
			elif int(f.n) % 9 == 0:
				var a := float(f.ph) * 2.6
				for k in 2 + ph:
					_spit(f, Vector2.from_angle(a + k * TAU / (2 + ph)))
		"vise":
			f.to = Vector2.ZERO
			if f.t <= 0.0:
				for a: float in ([-0.32, 0.0, 0.32] if ph < 2 else [-0.6, -0.3, 0.0, 0.3, 0.6]):
					_spit(f, way.rotated(a))
				f.step = "repos"
				f.t = 0.8
		"elan":
			f.to = Vector2.ZERO
			f.cap = way
			if f.t <= 0.0:
				f.step = "charge"
				f.t = 0.95
				Son.play("lancer", -3.0, 0.6)
		"charge":
			f.to = (f.cap as Vector2) * 7.2
			if f.t <= 0.0:
				f.step = "repos"
				f.t = 1.3
		"repos":
			f.to = Vector2.ZERO
			if f.t <= 0.0:
				f.step = ""
				f.t = randf_range(0.5, 1.2) * (1.0 - 0.2 * ph)
		_:
			f.to = way * v * (1.0 + 0.25 * ph) if d > 1.4 else Vector2.ZERO
			if f.t <= 0.0:
				if d < 3.0:
					f.step = "leve"
					f.t = 0.85
					_ring(f.p, 3.4, 0.85, Color("#ff7f8f"))
				else:
					f.step = [["vise", "tourne"], ["vise", "tourne", "elan"], ["tourne", "elan", "vise", "elan"]][ph].pick_random()
					f.t = {"vise": 0.55, "tourne": 2.2, "elan": 0.7}[f.step]
					f.cap = way


# --- à plusieurs ---------------------------------------------------------------------------------------------------------------------------

func shock(p: Vector2, reach: float) -> void:
	super(p, reach)
	donjon.tell_shock(p, reach)


func _ring(p: Vector2, r: float, seconds: float, col: Color, out := false) -> void:
	super(p, r, seconds, col, out)
	if boss and not out and r > 2.0:
		donjon.tell_ring(p, r, seconds)


func _spit(f: Dictionary, way: Vector2) -> void:
	super(f, way)
	if boss:
		donjon.tell_ball(f, way)


func _hit(f: Dictionary, n: int) -> void:
	if boss:
		var was: bool = f.dead
		super(f, n)
		if f.dead and not was:
			donjon.tell_gone(f)
		return
	f.flash = 1.0
	Son.play("tic", -12.0, 1.5)
	if charge < 1.0:
		charge = minf(1.0, charge + 0.02)
	donjon.tell_hit(int(f.get("id", 0)), n)


func _wound(from: Vector2, high := false) -> void:
	var before := down
	super(from, high)
	if down > 0.0 and before <= 0.0:
		lost += 1


func _live(f: Dictionary, h: float) -> void:
	if boss or f.dead or not f.has("net"):
		super(f, h)
		return
	# chez les autres : l'ombre suit ce que dit le meneur
	f.born = maxf(float(f.born), 0.6) + h
	var node: Node3D = f.node
	node.visible = true
	f.skin.set_shader_parameter("efface", 1.0 - clampf((float(f.born) - 0.6) / 0.35, 0.0, 1.0))
	f.flash = maxf(0.0, float(f.flash) - h * 6.0)
	f.skin.set_shader_parameter("touche", f.flash)
	f.ph += h
	var was: Vector2 = f.p
	f.p = (f.p as Vector2).lerp(f.net, 1.0 - exp(-h * 9.0)) if (f.p as Vector2).distance_to(f.net) < 4.0 else f.net
	f.v = ((f.p as Vector2) - was) / maxf(h, 0.001)
	f.y = lerpf(f.y, f.ny, 1.0 - exp(-h * 12.0))
	f.yaw = lerp_angle(f.yaw, f.nyaw, 1.0 - exp(-h * 9.0))
	node.position = Vector3(f.p.x, f.y, f.p.y)
	node.rotation.y = f.yaw
	node.scale = Vector3.ONE * float(f.s.k) * (1.0 + 0.12 * float(f.flash))
	for k in f.wings.size():
		f.wings[k].rotation.z = sin(f.ph * 15.0) * 0.65
	if running and me().distance_to(f.p) < float(f.s.r) + 0.24 and (f.kind != "chauve" or f.y < 0.75):
		_wound(f.p, f.kind == "chauve")


const ORDRE := ["goutte", "cracheur", "chauve", "piquante", "dodue", "roi", "baron"]

func pack() -> PackedByteArray:
	## Toutes les ombres, dix octets chacune.
	var l := foes.filter(func(f: Dictionary) -> bool: return not f.dead and f.born > 0.4)
	var b := PackedByteArray()
	b.resize(l.size() * 10)
	for k in l.size():
		var f: Dictionary = l[k]
		b.encode_u16(k * 10, int(f.id) & 0xffff)
		b[k * 10 + 2] = ORDRE.find(f.kind)
		b.encode_s16(k * 10 + 3, roundi(f.p.x * 100.0))
		b.encode_s16(k * 10 + 5, roundi(f.p.y * 100.0))
		b[k * 10 + 7] = clampi(roundi(float(f.y) * 60.0), 0, 255)
		b[k * 10 + 8] = posmod(roundi(float(f.yaw) / TAU * 256.0), 256)
		b[k * 10 + 9] = clampi(ceili(float(f.pv) / float(f.max) * 255.0), 1, 255)
	return b


func unpack(b: PackedByteArray) -> void:
	var seen := {}
	for k in mini(b.size() / 10, 40):
		var id := b.decode_u16(k * 10)
		var kind: String = ORDRE[mini(b[k * 10 + 2], ORDRE.size() - 1)]
		var p := Vector2(b.decode_s16(k * 10 + 3), b.decode_s16(k * 10 + 5)) / 100.0
		seen[id] = true
		var f := by_id(id)
		if f.is_empty():
			f = super._spawn(kind, p)
			f["id"] = id
			if kind == "baron":
				f["phase"] = 0
				baron = f
		f["net"] = p
		f["ny"] = b[k * 10 + 7] / 60.0
		f["nyaw"] = b[k * 10 + 8] / 256.0 * TAU
		f["part"] = b[k * 10 + 9] / 255.0
	for f in foes:
		if not f.dead and not seen.has(int(f.get("id", 0))) and f.has("net"):
			burst(f)


func by_id(id: int) -> Dictionary:
	for f in foes:
		if int(f.get("id", 0)) == id and not f.dead:
			return f
	return {}


func burst(f: Dictionary) -> void:
	## Chez les autres : elle éclate en étoiles.
	f.dead = true
	kills += 1
	combo += 1
	best = maxi(best, combo)
	_combo_t = 2.4
	if charge < 1.0:
		charge = minf(1.0, charge + 1.0 / 16.0)
	main.fx.burst("etoile", Interieur.ORIGIN + Vector3(f.p.x, float(f.y) + float(f.s.h), f.p.y), 9 if f.kind not in LOURDS else 26)
	Son.play("ombre_eclate", -5.0, 0.7 if f.kind in LOURDS else randf_range(0.92, 1.12))


func ball_from(p: Vector2, way: Vector2, high: float) -> void:
	## Une boule lancée chez le meneur, vue d'ici.
	super._spit({"p": p, "s": {"h": high, "r": 0.4}}, way)


func ring_from(p: Vector2, r: float, seconds: float) -> void:
	super._ring(p, r, seconds, Color("#ff7f8f"))


func jet(p: Vector2) -> void:
	## Une flamme froide nous touche.
	_wound(p)


func stop_all() -> void:
	running = false
	firing = false
	_queue.clear()
	_waves.clear()
	for f in foes:
		if not f.dead:
			f.dead = true
			main.fx.burst("etoile", Interieur.ORIGIN + Vector3(f.p.x, 0.8, f.p.y), 8)
	for b in _balls:
		b.on = false
		b.node.visible = false
