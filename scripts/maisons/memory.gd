class_name JeuMemory
extends JeuTable
## Le memory : on retourne deux cartes. Pareilles ? Elles sont à soi, et l'on rejoue. De un à quatre joueurs ; les cartes sont les mêmes
## sur tous les téléphones. Un coup, c'est le numéro d'une carte.

const C := 132.0
const E := 10.0
const TAILLES := [[4, 3], [5, 4], [6, 5]]
const SOUVIENT := [0.42, 0.66, 0.90]  ## ce que retient un habitant
const IMAGES := ["pomme", "cerise", "citron", "fraise", "pasteque", "citrouille", "carotte", "tulipe", "tournesol", "champignon", "miel", "i_coccinelle", "i_machaon", "i_escargot", "i_libellule", "p_clown", "p_hippocampe", "p_pieuvre", "p_crabe", "p_meduse", "etoile_de_mer", "coquillage_nacre", "cristal", "plume_aurore"]

var cols := 5
var rows := 4
var deck: Array = []                 ## carte -> image
var owner_ := []                     ## carte -> à qui elle est, ou -1
var open_: Array = []                ## les cartes retournées en ce moment
var closing := 0.0                   ## elles vont se refermer
var _turned := {}                    ## carte -> de 0 (dos) à 1 (image)
var _memo := {}                      ## habitant -> {carte: image}
var _dos: Texture2D
var _face: Texture2D
var _pics := {}


func _prepare(d: Dictionary) -> void:
	cols = TAILLES[rank][0]
	rows = TAILLES[rank][1]
	mat_size = Vector2(cols * (C + E) + 8.0, rows * (C + E) + 8.0)
	unit = "paire"
	_sit_down(d, 2)
	var g := RandomNumberGenerator.new()
	g.seed = int(d.get("gr", 0)) * 31 + 7
	var l: Array = ChambreClose._mix(IMAGES.filter(func(i: String) -> bool: return ResourceLoader.exists("res://assets/icons/objets/%s.png" % i)), g).slice(0, cols * rows / 2)
	deck = ChambreClose._mix(l + l, g)
	for k in deck.size():
		owner_.append(-1)
		_turned[k] = 0.0
		_pics[deck[k]] = load("res://assets/icons/objets/%s.png" % deck[k])
	_dos = load("res://assets/ui/cafe/dos.png")
	_face = load("res://assets/ui/cafe/face.png")
	turn = int(d.get("gr", 0)) % maxi(1, table.size())


func go() -> void:
	super()
	if boss:
		order("manche", {"f": turn})


func _begin_step(n: String, d: Dictionary) -> void:
	match n:
		"manche":
			turn = Protocole.num(d.get("f"), 0, maxi(0, table.size() - 1))
			turn_t = 0.0
			Son.play("roule", -9.0, 1.5)
		"gagne":
			var w := ranking()
			if not w.is_empty():
				var tie: bool = w.size() > 1 and worth(w[0]) == worth(w[1])
				say("Toutes les paires sont trouvées !" if tie else ("Tu as la meilleure mémoire !" if w[0] == my_key() else "%s a la meilleure mémoire !" % name_key(w[0])), 2.6, Color("#ffe08a"))
			Son.play("succes", -3.0)
		"fini":
			over()


# --- les règles -----------------------------------------------------------------------------------------------------------------------------------------------------

func legal(m: Array) -> bool:
	if m.size() != 1 or int(m[0]) < 0 or int(m[0]) >= deck.size():
		return false
	# la carte d'avant se referme encore chez moi, et déjà plus chez l'autre : on la range tout de suite
	return owner_[m[0]] < 0 and (open_.size() == 2 or int(m[0]) not in open_)


func done(m: Array) -> void:
	if open_.size() == 2:
		_shut()
	var k: int = m[0]
	open_.append(k)
	Son.play("tic", -4.0, 1.25)
	for key: String in table:
		# chaque habitant retient ce qu'il voit, plus ou moins
		if bot(key) and randf() < float(SOUVIENT[rank]):
			_memo.get_or_add(key, {})[k] = deck[k]
	_slow = 0.34
	if open_.size() < 2:
		return
	var key: String = table[turn]
	if deck[open_[0]] == deck[open_[1]]:
		for c: int in open_:
			owner_[c] = turn
		open_ = []
		give(key, 1)
		_slow = 0.75
		Son.play("carillon", -5.0, 1.1)
		react(turn, true)
		if key == my_key():
			say("Une paire ! Rejoue", 1.1, Color("#ffe08a"))
			Settings.vibrate(20)
	else:
		closing = 1.15
		_slow = 1.2
		_pass()


func _pass() -> void:
	## Au suivant, en sautant ceux qui sont partis.
	for k in table.size():
		turn = (turn + 1) % table.size()
		if table[turn] not in gone:
			return


func _shut() -> void:
	closing = 0.0
	open_ = []


func state() -> Array:
	return [owner_, open_]


func adopt(s: Array) -> void:
	if s.size() != 2:
		return
	var o := Protocole.list(s[0], deck.size())
	if o.size() == deck.size():
		for k in deck.size():
			owner_[k] = Protocole.num(o[k], -1, table.size() - 1)
	open_ = Protocole.list(s[1], 2).map(func(x: Variant) -> int: return Protocole.num(x, 0, deck.size() - 1))
	closing = 1.0 if open_.size() == 2 else 0.0


func _turn(delta: float) -> void:
	if closing > 0.0:
		closing -= delta
		if closing <= 0.0:
			_shut()
	for k in deck.size():
		_turned[k] = move_toward(float(_turned[k]), 1.0 if owner_[k] >= 0 or k in open_ else 0.0, delta * 5.0)
	super(delta)


func _lead(_delta: float) -> void:
	if step_ == "gagne":
		if step_t > 2.8:
			order("fini")
	elif step_ == "manche" and _slow <= 0.0:
		if -1 not in owner_:
			order("gagne")
		elif table[turn] in gone:
			_pass()
			turn_t = 0.0


func ponder() -> Array:
	var key: String = table[turn]
	var memo: Dictionary = _memo.get(key, {})
	var hid := range(deck.size()).filter(func(k: int) -> bool: return owner_[k] < 0 and (open_.size() == 2 or k not in open_))
	if hid.is_empty():
		return []
	if open_.size() == 1:
		for k: int in hid:
			if memo.get(k, "") == deck[open_[0]]:
				return [k]
		var new := hid.filter(func(k: int) -> bool: return not memo.has(k))
		return [(new if not new.is_empty() else hid).pick_random()]
	# une paire déjà vue ?
	for a: int in hid:
		if memo.has(a):
			for b: int in hid:
				if b != a and memo.get(b, "") == memo[a]:
					return [a]
	var new := hid.filter(func(k: int) -> bool: return not memo.has(k))
	return [(new if not new.is_empty() else hid).pick_random()]


# --- le doigt et le dessin ---------------------------------------------------------------------------------------------------------------------------------------------

func middle(k: int) -> Vector2:
	return Vector2(4.0 + (C + E) * (k % cols + 0.5), 4.0 + (C + E) * (k / cols + 0.5))


func _on_mat(p: Vector2, down: bool, moving: bool) -> void:
	if not down or moving or not my_turn():
		return
	for k in deck.size():
		if Rect2(middle(k) - Vector2(C, C) * 0.5, Vector2(C, C)).has_point(p):
			if owner_[k] < 0 and k not in open_:
				Settings.vibrate(10)
				play([k])
			return


func _draw_mat() -> void:
	for k in deck.size():
		var q := middle(k)
		var f: float = _turned[k]
		var w := absf(cos(PI * f))
		var up := f > 0.5
		var mine_: int = owner_[k]
		var lift := -10.0 * sin(PI * f)
		var r := Rect2(q + Vector2(-C * 0.5 * maxf(w, 0.04), -C * 0.5 + lift), Vector2(C * maxf(w, 0.04), C))
		mat.draw_texture_rect(_face if up else _dos, r, false, Color(1, 1, 1, 0.50 if mine_ >= 0 and f >= 1.0 else 1.0))
		if up:
			var s := C * 0.66
			mat.draw_texture_rect(_pics[deck[k]], Rect2(q + Vector2(-s * 0.5 * w, -s * 0.5 + lift - 3.0), Vector2(s * w, s)), false, Color(1, 1, 1, 0.60 if mine_ >= 0 and f >= 1.0 else 1.0))
			if mine_ >= 0 and f >= 1.0:
				mat.draw_circle(q + Vector2(C * 0.34, -C * 0.36), 12.0, side_color(mine_), true, -1, true)
				mat.draw_arc(q + Vector2(C * 0.34, -C * 0.36), 12.0, 0, TAU, 24, Color.WHITE, 3.0, true)


func tally(k: int) -> String:
	var n := int(points.get(table[k], 0))
	return "%d paire%s" % [n, "s" if n > 1 else ""]


func _headline() -> String:
	return "Retourne une deuxième carte" if my_turn() and open_.size() == 1 else ("Retourne une carte" if my_turn() else "")


func left_by(id: int) -> void:
	super(id)
	if table.size() > 2 and table[turn] in gone:
		_shut()


func _praise(k: int, n: int) -> String:
	return "La meilleure mémoire !" if k == 1 else super(k, n)


func result() -> Dictionary:
	if quits != "":
		return duel_result(1.0, 0.0, ["Gagné !", "", ""], [["carte", "Tu as trouvé %d paires" % int(points.get(my_key(), 0))]])
	return super()
