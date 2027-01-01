class_name QuatreSuite
extends JeuTable
## Quatre à la suite : on laisse tomber son jeton dans une colonne, et le premier qui en aligne quatre gagne la manche. Deux manches pour
## gagner la partie. Un coup, c'est le numéro de la colonne.

const W := 7
const H := 6
const P := 84.0
const M := 26.0
const A_GAGNER := 2
const ORDRE := [3, 2, 4, 1, 5, 0, 6]
const POIDS := [0, 1, 2, 4, 2, 1, 0]
const PROFONDEUR := [1, 3, 5]        ## combien de coups d'avance, selon la difficulté
const DISTRAIT := [0.34, 0.12, 0.0]
const GRAVITE := 3400.0
const LOIN := 1 << 24

var grid := PackedByteArray()        ## sept colonnes de six, du bas vers le haut : 0 vide, 1 ou 2
var wins := [0, 0]
var round_ := 0
var line: Array = []                 ## les jetons alignés
var first := 0
var _falls: Array = []               ## [colonne, rangée, côté, hauteur, vitesse]
var _col := -1                       ## la colonne sous le doigt
var _tex: Array = []
var _front: Texture2D
var _jobs: Array = []
var _best := {}


func _prepare(d: Dictionary) -> void:
	mat_size = Vector2(W * P + 2 * M, H * P + 2 * M + 34.0 + 62.0)
	unit = "manche"
	_sit_down(d, 2)
	first = int(d.get("gr", 0)) % 2
	_tex = [load("res://assets/ui/cafe/jeton_0.png"), load("res://assets/ui/cafe/jeton_1.png")]
	_front = load("res://assets/ui/cafe/quatre.png")
	grid.resize(W * H)


func go() -> void:
	super()
	if boss:
		order("manche", {"n": 0, "f": first})


func _begin_step(n: String, d: Dictionary) -> void:
	match n:
		"manche":
			round_ = Protocole.num(d.get("n"), 0, 20)
			turn = Protocole.num(d.get("f"), 0, 1)
			grid.fill(0)
			line.clear()
			_falls.clear()
			_jobs.clear()
			_plan = []
			moves = round_ * 1000
			turn_t = 0.0
			if round_ > 0:
				say("Manche %d" % (round_ + 1), 1.4, Color("#ffe08a"))
			Son.play("roule", -9.0, 1.3)
		"fini":
			over()


# --- les règles -------------------------------------------------------------------------------------------------------------------------------------------

static func height_of(g: PackedByteArray, c: int) -> int:
	for r in H:
		if g[c * H + r] == 0:
			return r
	return H


static func line_from(g: PackedByteArray, c: int, r: int) -> Array:
	## Les jetons alignés avec celui-ci, s'ils sont au moins quatre.
	var who := g[c * H + r]
	var out := []
	for d: Array in [[1, 0], [0, 1], [1, 1], [1, -1]]:
		var l := [Vector2i(c, r)]
		for s: int in [-1, 1]:
			var x := c + int(d[0]) * s
			var y := r + int(d[1]) * s
			while x >= 0 and x < W and y >= 0 and y < H and g[x * H + y] == who:
				l.append(Vector2i(x, y))
				x += int(d[0]) * s
				y += int(d[1]) * s
		if l.size() >= 4:
			for v: Vector2i in l:
				if v not in out:
					out.append(v)
	return out


func legal(m: Array) -> bool:
	return m.size() == 1 and int(m[0]) >= 0 and int(m[0]) < W and line.is_empty() and height_of(grid, m[0]) < H


func done(m: Array) -> void:
	var c: int = m[0]
	var r := height_of(grid, c)
	grid[c * H + r] = turn + 1
	_falls.append([c, r, turn, -P * 0.9, 0.0])
	_slow = sqrt(2.0 * (P * (H - r) + P * 0.4) / GRAVITE) + 0.16
	_jobs.clear()
	line = line_from(grid, c, r)
	if line.is_empty():
		turn = 1 - turn
	else:
		_slow += 0.1


func full_grid() -> bool:
	return 0 not in grid


func state() -> Array:
	return [Array(grid), wins, round_]


func adopt(s: Array) -> void:
	if s.size() != 3:
		return
	var g := Protocole.list(s[0], W * H)
	if g.size() != W * H:
		return
	for k in W * H:
		grid[k] = Protocole.num(g[k], 0, 2)
	_falls.clear()
	line = []
	for c in W:
		for r in H:
			if grid[c * H + r] != 0 and line.is_empty():
				line = line_from(grid, c, r)
	var w := Protocole.list(s[1], 2)
	if w.size() == 2:
		wins = [Protocole.num(w[0], 0, 9), Protocole.num(w[1], 0, 9)]


func _turn(delta: float) -> void:
	for f: Array in _falls:
		var floor_ := P * (H - 1 - int(f[1]))
		f[4] = float(f[4]) + GRAVITE * delta
		f[3] = float(f[3]) + float(f[4]) * delta
		if float(f[3]) >= floor_:
			f[3] = floor_
			if float(f[4]) > 260.0:
				Son.play("poser", -5.0 if float(f[4]) > 600.0 else -14.0, 1.0 + 0.06 * int(f[1]))
				f[4] = -float(f[4]) * 0.22
			else:
				f[4] = INF
	_falls = _falls.filter(func(f: Array) -> bool: return f[4] != INF)
	super(delta)


func _lead(_delta: float) -> void:
	if step_ != "manche" or _slow > 0.0:
		return
	if line.is_empty() and not full_grid():
		return
	# la manche est finie : on la savoure, puis on passe à la suite
	if not _told.has("fin%d" % round_):
		_told["fin%d" % round_] = step_t
		if not line.is_empty():
			order("gagne", {"k": turn, "w": [wins[0] + (1 if turn == 0 else 0), wins[1] + (1 if turn == 1 else 0)]})
		else:
			order("gagne", {"k": -1, "w": wins})


func _enter(n: String, d: Dictionary) -> void:
	if n == "gagne":
		# on reste devant le plateau : ce n'est pas une autre étape pour l'affichage
		step_ = n
		step_t = 0.0
		var k := Protocole.num(d.get("k"), -1, 1)
		var w := Protocole.list(d.get("w"), 2)
		if w.size() == 2:
			wins = [Protocole.num(w[0], 0, 9), Protocole.num(w[1], 0, 9)]
		for s in 2:
			if s < table.size():
				points[table[s]] = wins[s]
				_fresh[table[s]] = _clock
		if k < 0:
			say("La grille est pleine : égalité", 2.0, Color("#c9d2ff"))
		else:
			say("Quatre à la suite : %s !" % ("bravo" if table[k] == my_key() else name_key(table[k])), 2.2, Color("#ffe08a"))
			Son.play("succes" if table[k] == my_key() else "carillon", -3.0)
			react(k, true)
			react(1 - k, false)
			place.joy = 0.8
		return
	super(n, d)


func _process(delta: float) -> void:
	super(delta)
	if boss and running and step_ == "gagne" and step_t > 3.0:
		if wins.max() >= A_GAGNER or round_ >= 4:
			order("fini")
		else:
			order("manche", {"n": round_ + 1, "f": (first + round_ + 1) % 2})


# --- l'habitant réfléchit ---------------------------------------------------------------------------------------------------------------------------------

func ponder() -> Array:
	## Un coup à la fois par image : ça ne fait jamais saccader le téléphone.
	if _jobs.is_empty():
		_best = {"v": -2 * LOIN, "m": -1}
		for c: int in ORDRE:
			if height_of(grid, c) < H:
				_jobs.append(c)
		if _jobs.is_empty():
			return []
		if randf() < float(DISTRAIT[rank]):
			var c: int = _jobs.pick_random()
			_jobs.clear()
			return [c]
	var until := Time.get_ticks_usec() + 5000
	while not _jobs.is_empty() and Time.get_ticks_usec() < until:
		var c: int = _jobs.pop_front()
		var v := _worth_of(c)
		if v > int(_best.v):
			_best = {"v": v, "m": c}
	return [_best.m] if _jobs.is_empty() else []


func _bits(who: int) -> int:
	## Les jetons d'un côté, en un seul nombre : sept bits par colonne.
	var b := 0
	for c in W:
		for r in H:
			if grid[c * H + r] == who:
				b |= 1 << (c * 7 + r)
	return b


func _worth_of(c: int) -> int:
	var me := _bits(turn + 1)
	var all := me | _bits(2 - turn)
	var mv := (all + (1 << (c * 7))) & (63 << (c * 7))
	if won(me | mv):
		return 1 << 20
	return -_look_ahead(all ^ me, all | mv, -int(POIDS[c]), int(PROFONDEUR[rank]), -LOIN, -int(_best.v) if int(_best.v) > -LOIN else LOIN)


static func won(b: int) -> bool:
	for s: int in [1, 7, 6, 8]:
		var m := b & (b >> s)
		if m & (m >> (2 * s)):
			return true
	return false


static func _look_ahead(me: int, all: int, score: int, depth: int, alpha: int, beta: int) -> int:
	## Ce que vaut la position pour celui qui doit jouer.
	if depth <= 0:
		return score
	var any := false
	for c: int in ORDRE:
		var col := 63 << (c * 7)
		if all & (32 << (c * 7)):
			continue
		any = true
		var mv := (all + (1 << (c * 7))) & col
		if won(me | mv):
			return 100000 + depth
		var v := -_look_ahead(all ^ me, all | mv, -(score + int(POIDS[c])), depth - 1, -beta, -alpha)
		if v >= beta:
			return v
		alpha = maxi(alpha, v)
	return alpha if any else 0


# --- le doigt et le dessin -----------------------------------------------------------------------------------------------------------------------------------

func column_at(p: Vector2) -> int:
	var c := floori((p.x - M) / P)
	return c if c >= 0 and c < W and p.y > -40.0 else -1


func middle(c: int) -> Vector2:
	return Vector2(M + P * (c + 0.5), 62.0 + M + P * 2.5)


func _on_mat(p: Vector2, down: bool, _moving: bool) -> void:
	var c := column_at(p)
	if down:
		if c != _col and c >= 0 and my_turn():
			Son.play("tic", -12.0, 1.2)
		_col = c if my_turn() else -1
	else:
		if _col >= 0 and c == _col:
			if legal([c]):
				Settings.vibrate(14)
				play([c])
			elif my_turn():
				say("Cette colonne est pleine", 1.2)
		_col = -1


func _slot(c: int, y: float) -> Vector2:
	return Vector2(M + P * (c + 0.5), 62.0 + M + P * 0.5 + y)


func _draw_mat() -> void:
	# les jetons d'abord, la grille par-dessus : ils tombent derrière
	var back := Rect2(6, 62.0 + 6.0, W * P + 2 * M - 12.0, H * P + 2 * M - 12.0)
	mat.draw_style_box(Style.box(Color("#dff3ec"), 28, 0, 0), back)
	var moving := {}
	for f: Array in _falls:
		moving[Vector2i(f[0], f[1])] = true
	for c in W:
		for r in H:
			var s := int(grid[c * H + r])
			if s and not moving.has(Vector2i(c, r)):
				_disc(_slot(c, P * (H - 1 - r)), s - 1, 1.0)
	for f: Array in _falls:
		_disc(_slot(f[0], f[3]), f[2], 1.0)
	mat.draw_texture_rect(_front, Rect2(0, 62.0, W * P + 2 * M, H * P + 2 * M + 34.0), false)
	if not line.is_empty() and _falls.is_empty():
		var g := 0.5 + 0.5 * sin(_clock * 7.0)
		for v: Vector2i in line:
			mat.draw_arc(_slot(v.x, P * (H - 1 - v.y)), 36.0, 0, TAU, 44, Color(1, 1, 1, 0.55 + 0.45 * g), 6.0, true)
	if my_turn():
		var k := _col if _col >= 0 else 3
		var y := 62.0 - 32.0 + 4.0 * sin(_clock * 4.0)
		if _col >= 0:
			mat.draw_style_box(Style.box(Color(1, 1, 1, 0.16), 20, 0, 0), Rect2(M + P * k + 3.0, 62.0 + M, P - 6.0, P * H))
		_disc(Vector2(M + P * (k + 0.5), y), turn, 0.72, 1.0 if _col >= 0 else 0.75)


func _disc(p: Vector2, s: int, k: float, a := 1.0) -> void:
	var r := 42.0 * k
	mat.draw_texture_rect(_tex[s], Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, a))


func token(k: int) -> Texture2D:
	return _tex[k]


func tally(k: int) -> String:
	return "%d manche%s" % [wins[k], "s" if wins[k] > 1 else ""]


func _paint() -> void:
	if step_ == "gagne":
		_say_plate("%d à %d" % wins, 300.0)
		for k in table.size():
			_seat_plate(k)
		return
	super()


func result() -> Dictionary:
	var s := maxi(0, table.find(my_key()))
	return duel_result(wins[s], wins[1 - s], ["Gagné !", "Perdu, de peu", "Égalité !"], [["jeu", "Manches : %d pour toi, %d pour %s" % [wins[s], wins[1 - s], name_key(table[1 - s]) if quits == "" else "l'autre"]]])
