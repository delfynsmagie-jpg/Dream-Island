class_name GolfTrou
extends RefCounted
## Un trou du mini-golf, sans image : les murs, l'eau, le sable, les bosses, et ce qui bouge. Tout vient de data/golf.json, écrit en même temps
## que les modèles (tools/art/golf.py). La balle est un dictionnaire : {p, v, y, etat, dt, der}. Mesures depuis le milieu du trou, z vers nous.

const BALLE := 0.07
const COUPE := 0.118
const PAS := 1.0 / 120.0
const CASE := 0.5                    ## les murs sont rangés par case : on ne regarde que ceux d'à côté
const G := 7.0                       ## ce que la pente pèse sur une balle qui roule
const TROP_VITE := 2.5               ## au-delà, la balle saute par-dessus la coupe
const FORT := 7.2                    ## la vitesse du coup le plus fort
const MAILLE := 0.24

static var _book := {}

var d := {}
var cup := Vector2.ZERO
var _cells := {}                     ## case -> [[a, b], …]
var _lawn := []                      ## [bord, [vides]] : les contours, prêts à servir
var _water: Array[PackedVector2Array] = []
var _sand: Array[PackedVector2Array] = []
var _way := {}                       ## maille -> distance à la coupe, en contournant les murs


static func book() -> Dictionary:
	if _book.is_empty():
		_book = Db.read_json("res://data/golf.json")
	return _book


static func count() -> int:
	return book().trous.size()


func _init(n: int, c := 0) -> void:
	d = book().trous[n]
	cup = _v(d.coupes[c % d.coupes.size()])
	for s: Dictionary in d.sol:
		_lawn.append([_poly(s.bord), s.vides.map(func(v: Array) -> PackedVector2Array: return _poly(v))])
	for l: Array in d.eau:
		_water.append(_poly(l))
	for l: Array in d.sable:
		_sand.append(_poly(l))
	for w: Array in d.murs:
		var a := Vector2(w[0], w[1])
		var b := Vector2(w[2], w[3])
		var lo := ((a.min(b) - Vector2.ONE * 0.15) / CASE).floor()
		var hi := ((a.max(b) + Vector2.ONE * 0.15) / CASE).floor()
		for i in range(int(lo.x), int(hi.x) + 1):
			for j in range(int(lo.y), int(hi.y) + 1):
				var k := Vector2i(i, j)
				if not _cells.has(k):
					_cells[k] = []
				_cells[k].append([a, b])


static func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


static func _poly(l: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in l:
		out.append(_v(p))
	return out


func start() -> Vector2:
	return _v(d.depart)


func ball(p := Vector2.INF) -> Dictionary:
	var at := start() if p == Vector2.INF else p
	return {"p": at, "v": Vector2.ZERO, "y": height(at), "etat": "arret", "dt": 0.0, "der": at, "vers": []}


func inside(p: Vector2) -> bool:
	## Sur le gazon, et non dans un mur.
	for s: Array in _lawn:
		if Geometry2D.is_point_in_polygon(p, s[0]) and not s[1].any(func(v: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, v)):
			return true
	return false


func wet(p: Vector2) -> bool:
	for l in _water:
		if Geometry2D.is_point_in_polygon(p, l):
			return true
	return false


func sandy(p: Vector2) -> bool:
	for l in _sand:
		if Geometry2D.is_point_in_polygon(p, l):
			return true
	return false


func height(p: Vector2) -> float:
	for b: Array in d.bosses:
		var r := p.distance_to(Vector2(b[0], b[1]))
		if r < float(b[2]):
			return _rise(b, r)
	return 0.0


static func _rise(b: Array, r: float) -> float:
	var h := float(b[3])
	var crater := float(book().cratere)
	if b[4] == "dome":
		return h * 0.5 * (1.0 + cos(PI * r / float(b[2])))
	return h * (1.0 - (r - crater) / (float(b[2]) - crater)) if r > crater else h - 0.20 * (1.0 - r / crater)


func slope(p: Vector2) -> Vector2:
	## Ce que la pente ajoute à la vitesse, chaque seconde.
	for b: Array in d.bosses:
		var o := p - Vector2(b[0], b[1])
		var r := o.length()
		if r < float(b[2]) and r > 0.001:
			return o / r * (_rise(b, r) - _rise(b, r + 0.02)) / 0.02 * G
	return Vector2.ZERO


# --- ce qui bouge ------------------------------------------------------------------------------------------------------------------------------

func mover(m: Dictionary, t: float) -> Dictionary:
	## Où en est cet obstacle à cet instant : {p, v} pour ce qui roule, {ferme, a (angle ou hauteur)} pour ce qui s'ouvre.
	var a := _v(m.a)
	var b := _v(m.b)
	match m.t:
		"canard", "pendule":
			var w := TAU * t / float(m.p)
			return {"p": a.lerp(b, 0.5 - 0.5 * cos(w)), "v": (b - a) * 0.5 * sin(w) * TAU / float(m.p), "sens": signf(sin(w))}
		"pales":
			var f := fposmod(t / float(m.p) * float(m.n), 1.0)
			return {"ferme": minf(f, 1.0 - f) * 2.0 < float(m.part), "a": TAU * t / float(m.p)}
	var q := fposmod(t / float(m.p), 1.0)
	var up := smoothstep(float(m.part), float(m.part) + 0.07, q) * (1.0 - smoothstep(0.93, 1.0, q))
	return {"ferme": up < 0.35, "a": up}


# --- la balle ----------------------------------------------------------------------------------------------------------------------------------

func hit(b: Dictionary, v: Vector2) -> void:
	b.der = b.p
	b.v = v.limit_length(FORT)
	b.etat = "roule"
	b.dt = 0.0


func roll(b: Dictionary, delta: float, t: float) -> String:
	## Fait rouler la balle ; rend ce qui vient de se passer : « », mur, plot, eau, dedans, arret, tuyau, sort, mobile.
	var said := ""
	var n := maxi(1, ceili(delta / PAS))
	var dt := delta / n
	for k in n:
		if b.etat == "arret" or b.etat == "dedans" or b.etat == "eau":
			break
		var s := _step(b, dt, t + dt * k)
		if s != "":
			said = s
	return said


func _step(b: Dictionary, dt: float, t: float) -> String:
	b.dt = float(b.dt) + dt
	if b.etat == "tuyau":
		var w: Array = b.vers
		if float(b.dt) > 0.75:
			b.p = Vector2(w[2], w[3])
			b.v = Vector2(w[4], w[5]) * maxf(1.5, float(b.elan) * 0.82)
			b.etat = "roule"
			b.dt = 0.0
			return "sort"
		return ""
	var p: Vector2 = b.p
	var v: Vector2 = b.v
	var push := slope(p)
	v += push * dt
	var sp := v.length()
	var slow := (4.2 + 1.4 * sp if sandy(p) else 0.55 + 0.42 * sp) * dt
	if sp <= slow and push.length() < 0.6:
		b.v = Vector2.ZERO
		b.etat = "arret"
		b.y = height(p)
		return "arret"
	v = v * maxf(0.0, 1.0 - slow / maxf(sp, 0.0001))
	p += v * dt
	var said := ""
	for w: Array in _cells.get(Vector2i((p / CASE).floor()), []):
		var r := _bounce(p, v, w[0], w[1])
		if not r.is_empty():
			p = r[0]
			v = r[1]
			if r[2] > 0.25:
				said = "mur"
	for c: Array in d.plots:
		var o := p - Vector2(c[0], c[1])
		var reach := float(c[2]) + BALLE
		if o.length() < reach:
			var nrm := o.normalized() if o.length() > 0.001 else Vector2.RIGHT
			p = Vector2(c[0], c[1]) + nrm * reach
			if v.dot(nrm) < 0.0:
				v = v.bounce(nrm)
				v = v.normalized() * clampf(v.length() * 1.02, 1.5, FORT)
				said = "plot"
	for m: Dictionary in d.mobiles:
		var s := mover(m, t)
		if s.has("ferme"):
			if s.ferme:
				var r := _bounce(p, v, _v(m.a), _v(m.b))
				if not r.is_empty():
					p = r[0]
					v = r[1]
					said = "mobile"
		else:
			var o: Vector2 = p - s.p
			var reach := float(m.r) + BALLE
			if o.length() < reach:
				var nrm := o.normalized() if o.length() > 0.001 else Vector2.RIGHT
				p = s.p + nrm * reach
				var rel: Vector2 = v - s.v
				if rel.dot(nrm) < 0.0:
					v = (rel - nrm * rel.dot(nrm) * 1.7 + s.v).limit_length(FORT)
					said = "mobile"
	for w: Array in d.tuyaux:
		if p.distance_to(Vector2(w[0], w[1])) < 0.24:
			b.etat = "tuyau"
			b.vers = w
			b.elan = v.length()
			b.dt = 0.0
			b.p = p
			b.v = Vector2.ZERO
			return "tuyau"
	b.p = p
	b.v = v
	b.y = height(p)
	var far := p.distance_to(cup)
	if far < COUPE and v.length() < TROP_VITE:
		b.etat = "dedans"
		b.v = Vector2.ZERO
		b.p = cup
		return "dedans"
	if far < COUPE + 0.02 and v.length() >= TROP_VITE:
		b.v = v * 0.985                  # elle a sauté par-dessus
	if wet(p):
		b.etat = "eau"
		b.v = Vector2.ZERO
		return "eau"
	return said


func _bounce(p: Vector2, v: Vector2, a: Vector2, b: Vector2) -> Array:
	## Contre ce mur : [place, vitesse, choc], ou rien.
	var c := Geometry2D.get_closest_point_to_segment(p, a, b)
	var o := p - c
	var l := o.length()
	if l >= BALLE:
		return []
	var nrm := o / l if l > 0.0005 else (b - a).orthogonal().normalized()
	var k := -v.dot(nrm)
	if k <= 0.0:
		return [c + nrm * BALLE, v, 0.0]
	return [c + nrm * BALLE, (v + nrm * k * 1.76) * 0.985, k]


# --- pour les habitants : par où passer --------------------------------------------------------------------------------------------------

func way(p: Vector2) -> float:
	## La distance jusqu'à la coupe en suivant le gazon.
	if _way.is_empty():
		_survey()
	var k := Vector2i((p / MAILLE).round())
	var best := 1e6
	for i in range(-1, 2):
		for j in range(-1, 2):
			var q := k + Vector2i(i, j)
			if _way.has(q):
				best = minf(best, float(_way[q]) + (Vector2(q) * MAILLE).distance_to(p))
	return best


func _free(p: Vector2) -> bool:
	if not inside(p) or wet(p):
		return false
	return not d.murs.any(func(w: Array) -> bool: return Geometry2D.get_closest_point_to_segment(p, Vector2(w[0], w[1]), Vector2(w[2], w[3])).distance_to(p) < BALLE)


func _survey() -> void:
	var open := {}
	for i in range(-24, 25):
		for j in range(-14, 15):
			if _free(Vector2(i, j) * MAILLE):
				open[Vector2i(i, j)] = true
	var goal := Vector2i((cup / MAILLE).round())
	var line: Array[Vector2i] = []
	for i in range(-1, 2):
		for j in range(-1, 2):
			var q := goal + Vector2i(i, j)
			if open.has(q):
				_way[q] = (Vector2(q) * MAILLE).distance_to(cup)
				line.append(q)
	while not line.is_empty():
		var next: Array[Vector2i] = []
		for c in line:
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				var q: Vector2i = c + o
				var n := float(_way[c]) + Vector2(o).length() * MAILLE
				if open.has(q) and n < float(_way.get(q, 1e9)) - 0.001:
					_way[q] = n
					next.append(q)
		# un tuyau raccourcit le chemin : de son entrée, on ressort de l'autre côté
		for w: Array in d.tuyaux:
			var out := Vector2i((Vector2(w[2] + w[4] * 0.3, w[3] + w[5] * 0.3) / MAILLE).round())
			var gate := Vector2i((Vector2(w[0], w[1]) / MAILLE).round())
			if _way.has(out) and open.has(gate) and float(_way[out]) + 0.5 < float(_way.get(gate, 1e9)) - 0.001:
				_way[gate] = float(_way[out]) + 0.5
				next.append(gate)
		line = next


func dry_run(p: Vector2, v: Vector2, t: float, seconds := 7.0) -> Dictionary:
	## Joue ce coup à blanc : où la balle finirait.
	var b := ball(p)
	hit(b, v)
	var k := 0.0
	while k < seconds and b.etat in ["roule", "tuyau"]:
		_step(b, 1.0 / 60.0 if (b.v as Vector2).length() < 3.5 else PAS, t + k)
		k += 1.0 / 60.0 if (b.v as Vector2).length() < 3.5 else PAS
	return b


func value(b: Dictionary) -> float:
	## Ce que vaut une balle arrêtée là : plus c'est petit, mieux c'est.
	if b.etat == "dedans":
		return -5.0
	if b.etat == "eau":
		return way(b.der) + 2.5
	return way(b.p) + (1.2 if sandy(b.p) else 0.0)
