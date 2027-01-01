class_name JeuDeDames
extends JeuTable
## Les dames, sur huit cases par huit. Un pion avance d'une case en diagonale et prend en sautant, devant ou derrière ; prendre est
## obligatoire, et l'on continue tant qu'il y a à prendre. Arrivé au bout, il devient une dame : elle glisse aussi loin qu'elle veut.
## Un coup, c'est [d'où, vers où]. Les cases vont de 0 à 63, de haut en bas ; le premier joueur est en bas.

const P := 70.0
const M := 24.0
const VIDE := 0
const COUPS_SANS := 40               ## autant de coups sans rien prendre ni avancer : égalité
const RALLONGE := [0, 1, 2]          ## après sa réponse, combien de coups on regarde encore
const DISTRAIT := [0.34, 0.10, 0.0]
const LOIN := 1 << 24

var board := PackedByteArray()       ## 1 et 2 : les pions ; 3 et 4 : les dames
var must := -1                       ## ce pion doit encore prendre
var still := 0                       ## depuis combien de coups rien n'a changé
var taken := [0, 0]
var ended_ := -2                     ## qui a gagné : 0, 1, ou -1 pour une égalité

var _sel := -1
var _tex := {}
var _wood: Texture2D
var _slides: Array = []              ## [pièce, d'où, vers où, avancement, devient une dame]
var _puffs: Array = []               ## [pièce, case, depuis quand]
var _jobs: Array = []
var _best := {}
var _last: Array = []


func _prepare(d: Dictionary) -> void:
	mat_size = Vector2(8 * P + 2 * M, 8 * P + 2 * M + 10.0)
	unit = "pion"
	_sit_down(d, 2)
	for k in 2:
		_tex[k + 1] = load("res://assets/ui/cafe/pion_%d.png" % k)
		_tex[k + 3] = load("res://assets/ui/cafe/dame_%d.png" % k)
	_wood = load("res://assets/ui/cafe/damier.png")
	board = opening()
	turn = int(d.get("gr", 0)) % 2


func go() -> void:
	super()
	if boss:
		order("manche", {"f": turn})


static func opening() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(64)
	for i in 64:
		if (i % 8 + i / 8) % 2 == 1:
			if i / 8 < 3:
				b[i] = 2
			elif i / 8 > 4:
				b[i] = 1
	return b


func _begin_step(n: String, d: Dictionary) -> void:
	match n:
		"manche":
			turn = Protocole.num(d.get("f"), 0, 1)
			turn_t = 0.0
		"gagne":
			ended_ = Protocole.num(d.get("k"), -1, 1)
			for s in 2:
				if s < table.size():
					points[table[s]] = taken[s]
			if ended_ < 0:
				say("Égalité : plus personne ne peut gagner", 2.4, Color("#c9d2ff"))
			else:
				say("%s gagne la partie !" % name_key(table[ended_]) if table[ended_] != my_key() else "Tu gagnes la partie !", 2.6, Color("#ffe08a"))
				Son.play("succes" if table[ended_] == my_key() else "carillon", -3.0)
				react(ended_, true)
				react(1 - ended_, false)
		"fini":
			over()


# --- les règles ------------------------------------------------------------------------------------------------------------------------------------------------

static func side_at(b: PackedByteArray, i: int) -> int:
	## À qui est cette pièce : 0 ou 1, ou -1 si la case est vide.
	return -1 if b[i] == VIDE else (int(b[i]) - 1) % 2


static func jumps(b: PackedByteArray, i: int) -> Array:
	## Ce que cette pièce peut prendre : [d'où, vers où, la case prise].
	var out := []
	var s := side_at(b, i)
	var x := i % 8
	var y := i / 8
	var queen := b[i] > 2
	for dx: int in [-1, 1]:
		for dy: int in [-1, 1]:
			var u := x + dx
			var v := y + dy
			if queen:
				while u >= 0 and u < 8 and v >= 0 and v < 8 and b[v * 8 + u] == VIDE:
					u += dx
					v += dy
			if u < 0 or u > 7 or v < 0 or v > 7:
				continue
			var j := v * 8 + u
			if b[j] == VIDE or side_at(b, j) == s:
				continue
			u += dx
			v += dy
			while u >= 0 and u < 8 and v >= 0 and v < 8 and b[v * 8 + u] == VIDE:
				out.append([i, v * 8 + u, j])
				if not queen:
					break
				u += dx
				v += dy
	return out


static func slides(b: PackedByteArray, i: int) -> Array:
	## Où elle peut aller sans rien prendre.
	var out := []
	var queen := b[i] > 2
	var up := -1 if side_at(b, i) == 0 else 1
	for dx: int in [-1, 1]:
		for dy: int in [-1, 1]:
			if not queen and dy != up:
				continue
			var u := i % 8 + dx
			var v := i / 8 + dy
			while u >= 0 and u < 8 and v >= 0 and v < 8 and b[v * 8 + u] == VIDE:
				out.append([i, v * 8 + u, -1])
				if not queen:
					break
				u += dx
				v += dy
	return out


static func all_moves(b: PackedByteArray, s: int, only := -1) -> Array:
	## Tous les coups permis : s'il y a à prendre, on prend.
	var j := []
	for i in 64:
		if b[i] != VIDE and side_at(b, i) == s and (only < 0 or only == i):
			j.append_array(jumps(b, i))
	if not j.is_empty() or only >= 0:
		return j
	for i in 64:
		if b[i] != VIDE and side_at(b, i) == s:
			j.append_array(slides(b, i))
	return j


static func after(b: PackedByteArray, m: Array) -> Array:
	## Le plateau après ce coup, et la pièce qui doit encore prendre (ou -1).
	var n := b.duplicate()
	var i: int = m[0]
	var j: int = m[1]
	var was := int(n[i])
	n[j] = was
	n[i] = VIDE
	if int(m[2]) >= 0:
		n[m[2]] = VIDE
	var crowned := was < 3 and j / 8 == (0 if was == 1 else 7)
	if crowned:
		n[j] = was + 2
	return [n, j if int(m[2]) >= 0 and not crowned and not jumps(n, j).is_empty() else -1]


func moves_now() -> Array:
	return all_moves(board, turn, must)


func _full(m: Array) -> Array:
	## Le coup, avec la pièce qu'il prend ; vide s'il n'est pas permis.
	if m.size() == 2:
		for x: Array in moves_now():
			if x[0] == m[0] and x[1] == m[1]:
				return x
	return []


func legal(m: Array) -> bool:
	return ended_ == -2 and not _full(m).is_empty()


func done(m: Array) -> void:
	var x := _full(m)
	var was := int(board[x[0]])
	var r := after(board, x)
	if int(x[2]) >= 0:
		taken[turn] += 1
		points[table[turn]] = taken[turn]
		_fresh[table[turn]] = _clock
		_puffs.append([int(board[x[2]]), x[2], 0.0])
		react(turn, true)
		react(1 - turn, false)
		still = 0
	elif was < 3:
		still = 0
	else:
		still += 1
	board = r[0]
	must = r[1]
	_last = [x[0], x[1]]
	_slides.append([was, x[0], x[1], 0.0, int(board[x[1]]) != was])
	_slow = 0.34
	_sel = -1
	_jobs.clear()
	Son.play("poser", -4.0, 0.9 if int(x[2]) < 0 else 1.25)
	if must < 0:
		turn = 1 - turn
	elif table[turn] == my_key():
		_sel = must
	if int(board[x[1]]) != was:
		Son.play("carillon", -6.0, 1.2)
		say("Une dame !", 1.3, Color("#ffe08a"))


func state() -> Array:
	return [Array(board), must, taken, still]


func adopt(s: Array) -> void:
	if s.size() != 4:
		return
	var b := Protocole.list(s[0], 64)
	if b.size() != 64:
		return
	for i in 64:
		board[i] = Protocole.num(b[i], 0, 4)
	must = Protocole.num(s[1], -1, 63)
	var k := Protocole.list(s[2], 2)
	if k.size() == 2:
		taken = [Protocole.num(k[0], 0, 12), Protocole.num(k[1], 0, 12)]
	still = Protocole.num(s[3], 0, 999)
	_slides.clear()
	_sel = -1


func _lead(_delta: float) -> void:
	if step_ == "gagne":
		if step_t > 3.2:
			order("fini")
	elif step_ == "manche" and _slow <= 0.0:
		if still >= COUPS_SANS:
			order("gagne", {"k": -1})
		elif moves_now().is_empty():
			order("gagne", {"k": 1 - turn})


func _turn(delta: float) -> void:
	for s: Array in _slides:
		s[3] = float(s[3]) + delta / 0.26
	_slides = _slides.filter(func(s: Array) -> bool: return float(s[3]) < 1.0)
	for p: Array in _puffs:
		p[2] = float(p[2]) + delta
	_puffs = _puffs.filter(func(p: Array) -> bool: return float(p[2]) < 0.5)
	super(delta)


# --- l'habitant réfléchit -----------------------------------------------------------------------------------------------------------------------------------------

static func worth_of_board(b: PackedByteArray, s: int) -> int:
	var v := 0
	for i in 64:
		if b[i] == VIDE:
			continue
		var w := 0
		var y := i / 8
		if b[i] > 2:
			w = 330
		else:
			w = 100 + 4 * (7 - y if b[i] == 1 else y)
			if y == (7 if b[i] == 1 else 0):
				w += 9                   # la dernière rangée garde la maison
		w += [0, 2, 4, 6, 6, 4, 2, 0][i % 8]
		v += w if side_at(b, i) == s else -w
	return v


static func search(b: PackedByteArray, s: int, only: int, depth: int, alpha: int, beta: int, more := 5) -> int:
	## Ce que vaut la position pour ce côté. On ne s'arrête jamais au milieu d'une prise.
	var l := all_moves(b, s, only)
	if l.is_empty():
		return -20000 - depth
	if depth <= 0 and (int(l[0][2]) < 0 or more <= 0):
		return worth_of_board(b, s)
	for m: Array in l:
		var r := after(b, m)
		var v := 0
		if int(r[1]) >= 0:
			v = search(r[0], s, r[1], depth, alpha, beta, more)
		else:
			v = -search(r[0], 1 - s, -1, depth - 1, -beta, -alpha, more - 1 if depth <= 0 else more)
		if v >= beta:
			return v
		alpha = maxi(alpha, v)
	return alpha


func ponder() -> Array:
	## On regarde un coup et une réponse à la fois, quelques millièmes de seconde par image.
	if _jobs.is_empty():
		var l := moves_now()
		if l.is_empty():
			return []
		if l.size() == 1 or randf() < float(DISTRAIT[rank]):
			var x: Array = l.pick_random()
			return [x[0], x[1]]
		l.shuffle()
		_best = {"v": -2 * LOIN, "m": []}
		for x: Array in l:
			var r := after(board, x)
			if int(r[1]) >= 0:
				_jobs.append({"m": x, "b": r[0], "only": r[1], "l": [], "v": 2 * LOIN, "encore": true})
			else:
				_jobs.append({"m": x, "b": r[0], "only": -1, "l": all_moves(r[0], 1 - turn), "v": 2 * LOIN, "encore": false})
	var until := Time.get_ticks_usec() + 5000
	while not _jobs.is_empty() and Time.get_ticks_usec() < until:
		var j: Dictionary = _jobs[0]
		if j.encore:
			# il doit encore prendre : on regarde la suite d'un seul coup
			j.v = search(j.b, turn, j.only, 1 + int(RALLONGE[rank]), -LOIN, LOIN)
			j.l = []
		elif j.l.is_empty() and int(j.v) == 2 * LOIN:
			j.v = 20000                  # l'autre ne peut plus bouger : c'est gagné
		else:
			var y: Array = j.l.pop_front()
			var r := after(j.b, y)
			var v := 0
			if int(r[1]) >= 0:
				v = -search(r[0], 1 - turn, r[1], int(RALLONGE[rank]) + 1, -LOIN, LOIN)
			else:
				v = search(r[0], turn, -1, RALLONGE[rank], -LOIN, LOIN)
			j.v = mini(int(j.v), v)
			if int(j.v) <= int(_best.v):
				j.l = []                 # pas mieux que ce que l'on a déjà
		if j.l.is_empty():
			if int(j.v) > int(_best.v):
				_best = {"v": int(j.v), "m": [j.m[0], j.m[1]]}
			_jobs.pop_front()
	return _best.m if _jobs.is_empty() else []


# --- le doigt et le dessin --------------------------------------------------------------------------------------------------------------------------------------------

func flipped() -> bool:
	## Chacun voit ses pions en bas.
	return table.find(my_key()) == 1


func middle(i: int) -> Vector2:
	var k := 63 - i if flipped() else i
	return Vector2(M + P * (k % 8 + 0.5), M + P * (k / 8 + 0.5))


func square_at(p: Vector2) -> int:
	var x := floori((p.x - M) / P)
	var y := floori((p.y - M) / P)
	if x < 0 or x > 7 or y < 0 or y > 7:
		return -1
	return 63 - (y * 8 + x) if flipped() else y * 8 + x


func _on_mat(p: Vector2, down: bool, moving: bool) -> void:
	if not down or moving or not my_turn():
		return
	var i := square_at(p)
	if i < 0:
		return
	var l := moves_now()
	if _sel >= 0 and l.any(func(m: Array) -> bool: return m[0] == _sel and m[1] == i):
		Settings.vibrate(14)
		play([_sel, i])
		return
	if l.any(func(m: Array) -> bool: return m[0] == i):
		_sel = i
		Son.play("tic", -8.0, 1.1)
	elif board[i] != VIDE and side_at(board, i) == turn:
		_sel = -1
		say("Tu dois prendre : touche un pion qui brille" if not l.is_empty() and int(l[0][2]) >= 0 else "Celui-ci ne peut pas bouger", 1.7, Color("#ffe08a"))
		Son.play("refus", -10.0)
	elif must < 0:
		_sel = -1


func _draw_mat() -> void:
	mat.draw_texture_rect(_wood, Rect2(0, 0, mat_size.x, mat_size.y), false)
	for i: int in _last:
		mat.draw_rect(Rect2(middle(i) - Vector2(P, P) * 0.5, Vector2(P, P)), Color(1.0, 0.88, 0.45, 0.30))
	var mine_ := my_turn()
	var l := moves_now() if mine_ else []
	var g := 0.5 + 0.5 * sin(_clock * 5.0)
	if mine_:
		var starts := {}
		for m: Array in l:
			starts[m[0]] = true
		for i: int in starts:
			mat.draw_circle(middle(i) + Vector2(0, 2), 33.0, Color(1.0, 0.88, 0.45, (0.38 + 0.30 * g) if _sel < 0 or i == _sel else 0.22), true, -1, true)
	var moving := {}
	for s: Array in _slides:
		moving[s[2]] = true
	for i in 64:
		if board[i] != VIDE and not moving.has(i):
			_piece(board[i], middle(i) + (Vector2(0, -5.0 - 3.0 * g) if i == _sel else Vector2.ZERO), 1.08 if i == _sel else 1.0)
	for p: Array in _puffs:
		var k: float = float(p[2]) / 0.5
		_piece(p[0], middle(p[1]) + Vector2(0, -26.0 * k), 1.0 + 0.25 * k, 1.0 - k)
	for s: Array in _slides:
		var k := smoothstep(0.0, 1.0, float(s[3]))
		_piece(s[0], middle(s[1]).lerp(middle(s[2]), k) + Vector2(0, -22.0 * sin(PI * k)), 1.0 + 0.14 * sin(PI * k))
	if mine_ and _sel >= 0:
		for m: Array in l:
			if m[0] == _sel:
				mat.draw_circle(middle(m[1]), 13.0 + 2.5 * g, Color(1.0, 0.97, 0.80, 0.95), true, -1, true)
				if int(m[2]) >= 0:
					mat.draw_arc(middle(m[2]), 33.0, 0, TAU, 40, Color(Style.CORAIL, 0.55 + 0.45 * g), 5.0, true)


func _piece(k: int, p: Vector2, s := 1.0, a := 1.0) -> void:
	var w := Vector2(66.0, 72.0) * s
	mat.draw_texture_rect(_tex[k], Rect2(p - Vector2(w.x * 0.5, w.y * 0.48), w), false, Color(1, 1, 1, a))


func side_color(k: int) -> Color:
	return [Color("#e0b27a"), Color("#8a5240")][k % 2]


func token(k: int) -> Texture2D:
	return _tex[k + 1]


func tally(k: int) -> String:
	return "%d pris" % taken[k]


func _headline() -> String:
	return "Encore ! Continue de prendre" if my_turn() and must >= 0 else ("Prendre est obligatoire" if my_turn() and not moves_now().is_empty() and int(moves_now()[0][2]) >= 0 else "")


func result() -> Dictionary:
	var s := maxi(0, table.find(my_key()))
	var won := 1.0 if ended_ == s else (0.0 if ended_ >= 0 else 0.5)
	var r := duel_result(won, 1.0 - won, ["Gagné !", "Perdu, mais bien joué", "Égalité !"], [["dames", "Pions pris : %d par toi, %d par %s" % [taken[s], taken[1 - s], name_key(table[1 - s]) if quits == "" else "l'autre"]]])
	if not r.gagne and ended_ >= 0:
		r.etoiles = 2 if taken[s] >= 6 else 1
	return r
