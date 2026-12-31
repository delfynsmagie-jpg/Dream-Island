class_name TrainPanel
extends BornePanel
## Le petit train : il avance tout seul, on lui montre le chemin. Chaque voyageur ajoute un wagon ; plus on est long en rentrant en gare,
## plus ça rapporte. Sortir d'un côté fait rentrer de l'autre : on ne se cogne qu'à ses propres wagons.

const LOCO := ["..##....", ".####.#.", ".#oo####", "########", "########", ".*.**.*."]
const VOYAGEUR := [".hhhh.", "hhhhhh", ".ssss.", ".soso.", "cccccc", ".c..c."]
const CHEVEUX := ["#c0603a", "#3e3a56", "#ffd35c", "#8f7ee6"]
const HABITS := ["#ff8d78", "#8fe0c0", "#8fb4ff", "#ffb35c"]
const BUT := 4                       ## wagons qu'il faut pour que la gare ouvre

var body_: Array = []                ## cases, de la locomotive au dernier wagon
var dir := Vector2i(1, 0)
var next := Vector2i(1, 0)
var folk := {}                       ## case -> rang du voyageur
var gare := Vector2i(-1, -1)
var tick_ := 0.0
var laps := 0
var _from := Vector2.INF
var _cols: Array = []


func _init() -> void:
	size_ = Vector2(28, 14)
	super("train")


func help() -> String:
	return "Glisse le doigt là où il doit tourner. Rentre en gare avec au moins quatre wagons."


func begin() -> void:
	laps = 0
	respawn()


func respawn() -> void:
	body_ = [Vector2i(6, 7), Vector2i(5, 7)]
	_cols = [0]
	dir = Vector2i(1, 0)
	next = dir
	folk.clear()
	gare = Vector2i(-1, -1)
	tick_ = 0.0
	for k in 3:
		_passenger()


func _free_cell() -> Vector2i:
	for n in 80:
		var c := Vector2i(randi_range(1, int(size_.x) - 2), randi_range(2, int(size_.y) - 2))
		if c not in body_ and not folk.has(c) and c != gare and (c - (body_[0] as Vector2i)).length() > 3.0:
			return c
	return Vector2i(1, 2)


func _passenger() -> void:
	folk[_free_cell()] = randi() % 4


func touch(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		_from = e.position if e.pressed else Vector2.INF
		return
	if not (e is InputEventScreenDrag or e is InputEventMouseMotion) or _from == Vector2.INF:
		return
	var d: Vector2 = e.position - _from
	if d.length() < 26.0:
		return
	_from = e.position
	var w := Vector2i(int(signf(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, int(signf(d.y)))
	if w != -dir:
		next = w


func pace() -> float:
	return maxf(0.105, 0.185 - 0.006 * laps - 0.0014 * body_.size())


func play(delta: float) -> void:
	tick_ += delta
	if tick_ < pace():
		return
	tick_ = 0.0
	dir = next
	var h: Vector2i = body_[0] + dir
	h.x = posmod(h.x, int(size_.x))
	h.y = 2 + posmod(h.y - 2, int(size_.y) - 2)
	if h in body_.slice(0, -1):
		burst(Vector2(h) + Vector2(0.5, 0.5), Color("#ff8d78"), 14)
		lose()
		return
	body_.push_front(h)
	if folk.has(h):
		_cols.append(int(folk[h]))
		folk.erase(h)
		add(5 * _cols.size(), Vector2(h) + Vector2(0.5, 0))
		Son.play("borne_bip", -7.0, 1.0 + 0.05 * _cols.size())
		_passenger()
		if _cols.size() > BUT and gare.x < 0:
			gare = _free_cell()
			Son.play("borne_ok", -8.0)
	else:
		body_.pop_back()
	if h == gare:
		# tout le monde descend : plus le train était long, mieux c'est
		var n := _cols.size()
		laps += 1
		add(n * n * 4, Vector2(h) + Vector2(0.5, -0.5), Color("#8fe0c0"))
		burst(Vector2(h) + Vector2(0.5, 0.5), Color("#ffe27a"), 18)
		Son.play("borne_ok", -2.0)
		body_ = body_.slice(0, 2)
		_cols = [0]
		gare = Vector2i(-1, -1)


func _tile(c: Vector2i) -> Vector2:
	return Vector2(c) + Vector2(0.5, 0.5)


func paint() -> void:
	for y in range(2, int(size_.y)):
		for x in int(size_.x):
			if (x + y) % 2 == 0:
				box(Vector2(x + 0.5, y + 0.5), Vector2.ONE, Color(1, 1, 1, 0.025))
	if gare.x >= 0:
		var g := _tile(gare)
		box(g, Vector2(1.7, 1.3), Color("#ffe27a") if fmod(t, 0.6) < 0.4 else Color("#fff6d0"))
		box(g + Vector2(0, 0.22), Vector2(0.8, 0.86), ENCRE)
		word(Langue.t("Gare"), g + Vector2(0, -1.05), 20, Color("#ffe27a"))
	for c: Vector2i in folk:
		var k: int = folk[c]
		pic(sprite("voyageur%d" % k, VOYAGEUR, {"h": CHEVEUX[k], "s": "#ffd9b8", "o": "#3e3a56", "c": HABITS[k]}), _tile(c) + Vector2(0, sin(t * 5.0 + c.x) * 0.06), 1.05)
	for i in range(body_.size() - 1, 0, -1):
		var p := _tile(body_[i])
		box(p, Vector2(0.86, 0.80), Color(HABITS[int(_cols[mini(i - 1, _cols.size() - 1)]) % 4]))
		box(p + Vector2(0, -0.12), Vector2(0.48, 0.28), Color("#fff6d0"))
	var head := _tile(body_[0])
	pic(sprite("loco", LOCO, {"#": "#ffffff", "o": "#6cc9e0", "*": "#ff8d78"}), head, 1.12, dir.x < 0, 0.0 if dir.x != 0 else (PI * 0.5 if dir.y > 0 else -PI * 0.5))
