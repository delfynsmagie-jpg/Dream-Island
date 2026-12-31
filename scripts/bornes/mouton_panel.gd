class_name MoutonPanel
extends BornePanel
## Saute-mouton : il court tout seul, on le fait sauter. Un appui court, un petit saut ; un second appui en l'air, un deuxième saut.

const MOUTON := [["..www.www...", ".wwwwwwwwkk.", "wwwwwwwwwkok", "wwwwwwwwwkkk", ".wwwwwwww...", "..k.k..k.k..", "..k....k...."], ["..www.www...", ".wwwwwwwwkk.", "wwwwwwwwwkok", "wwwwwwwwwkkk", ".wwwwwwww...", "...kk..kk...", "...k....k..."]]
const TREFLE := [".gg.gg.", "ggggggg", ".ggggg.", "ggggggg", ".gg.gg.", "...g...", "..g...."]
const LUNE := ["..####..", ".##o....", "##o.....", "##o.....", "##o.....", "##oo..#.", ".##oo##.", "..####.."]
const SOL := 13.0

var y := 0.0                         ## hauteur au-dessus de l'herbe
var v := 0.0
var jumps := 0
var way := 0.0                       ## chemin parcouru
var things: Array = []               ## [x, genre, hauteur, largeur, pris]
var next_ := 12.0
var safe := 0.0
var held := false


func _init() -> void:
	super("mouton")


func help() -> String:
	return "Touche pour sauter. Touche encore en l'air pour sauter plus haut."


func begin() -> void:
	way = 0.0
	respawn()


func respawn() -> void:
	y = 0.0
	v = 0.0
	jumps = 0
	things.clear()
	next_ = 14.0
	safe = 1.2


func speed() -> float:
	return minf(9.0 + way * 0.012, 17.0)


func touch(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		held = e.pressed
		if e.pressed and jumps < 2 and step == "jeu":
			v = 13.5 if jumps == 0 else 11.5
			jumps += 1
			Son.play("borne_bip", -9.0, 0.9 + 0.3 * jumps)


func play(delta: float) -> void:
	safe = maxf(0.0, safe - delta)
	var s := speed()
	way += s * delta
	v -= (28.0 if held and v > 0.0 else 40.0) * delta
	y += v * delta
	if y <= 0.0:
		y = 0.0
		v = 0.0
		jumps = 0
	next_ -= s * delta
	if next_ <= 0.0:
		_more()
	for i in range(things.size() - 1, -1, -1):
		var o: Array = things[i]
		o[0] -= s * delta
		if o[0] < -3.0:
			things.remove_at(i)
			continue
		var near := absf(o[0] - 6.0)
		if o[1] == "trefle":
			if near < 1.2 and absf((y + 0.8) - o[2]) < 1.3:
				add(15, Vector2(6, SOL - o[2]), Color("#8fe0c0"))
				Son.play("borne_ok", -9.0, 1.2)
				things.remove_at(i)
		elif near < 0.42 + o[3] * 0.5 and y < o[2] - 0.35 and safe <= 0.0:
			burst(Vector2(6, SOL - 0.6), Color.WHITE, 14)
			lose()
			return
		elif not o[4] and o[0] < 5.0:
			o[4] = true
			add(10, Vector2(6.0, SOL - 3.0))


func _more() -> void:
	## Une barrière, un buisson, ou deux barrières de suite ; et des trèfles en l'air, pour les gourmands.
	var x := size_.x + 1.5
	var k := randf()
	if k < 0.50:
		things.append([x, "barriere", 1.35, 0.5, false])
	elif k < 0.76:
		things.append([x, "buisson", 1.05, 1.8, false])
	elif way > 160.0:
		things.append([x, "barriere", 1.35, 0.5, false])
		things.append([x + 1.9, "barriere", 1.35, 0.5, false])
	else:
		things.append([x, "meule", 1.9, 1.5, false])
	if randf() < 0.6:
		var h := randf_range(2.6, 5.0)
		for n in randi_range(2, 4):
			things.append([x + 4.0 + n * 1.5, "trefle", h + sin(n * 0.9) * 0.6, 1.0, false])
	next_ = randf_range(8.0, 13.0) + speed() * 0.32


func paint() -> void:
	# la lune, les collines, l'herbe
	pic(sprite("lune", LUNE, {"#": "#fff6d0", "o": "#ffe9a0"}), Vector2(27, 4.4), 2.6)
	for k in 14:
		if fmod(t + k * 0.37, 2.4) > 0.3:
			box(Vector2(fposmod(k * 6.1 + 2.0, size_.x), 3.0 + fposmod(k * 2.9, 5.0)), Vector2.ONE * 0.12, Color(1, 1, 1, 0.45))
	for k in 6:
		var x := fposmod(k * 7.0 - way * 0.18, size_.x + 8.0) - 4.0
		box(Vector2(x, SOL - 0.6 - (k % 3) * 0.5), Vector2(6.0, 3.2 + (k % 3)), Color("#2c2a66"))
	box(Vector2(size_.x * 0.5, SOL + 1.6), Vector2(size_.x, 3.2), Color("#3e8e6e"))
	for k in 18:
		box(Vector2(fposmod(k * 2.1 - way, size_.x + 2.0) - 1.0, SOL + 0.25), Vector2(0.5, 0.35), Color("#6db56a"))
	for o: Array in things:
		match o[1]:
			"barriere":
				for s: int in [-1, 1]:
					box(Vector2(o[0] + s * 0.36, SOL - 0.68), Vector2(0.20, 1.36), Color("#ffe0b0"))
				for q: float in [0.45, 0.95]:
					box(Vector2(o[0], SOL - q), Vector2(1.1, 0.20), Color("#ffb35c"))
			"buisson":
				box(Vector2(o[0], SOL - 0.40), Vector2(1.9, 0.80), Color("#6db56a"))
				box(Vector2(o[0], SOL - 0.80), Vector2(1.2, 0.50), Color("#8ed07e"))
			"meule":
				box(Vector2(o[0], SOL - 0.90), Vector2(1.6, 1.8), Color("#ffd35c"))
				box(Vector2(o[0], SOL - 0.90), Vector2(1.6, 0.22), Color("#e0a03a"))
			"trefle":
				pic(sprite("trefle", TREFLE, {"g": "#8fe0c0"}), Vector2(o[0], SOL - o[2]), 0.95)
	if safe > 0.0 and fmod(t, 0.2) < 0.1:
		return
	var f := 0 if y > 0.0 else int(way * 0.9) % 2
	pic(sprite("mouton%d" % f, MOUTON[f], {"w": "#ffffff", "k": "#4a4470", "o": "#ffffff"}), Vector2(6.0, SOL - 0.72 - y), 1.62, false, clampf(-v * 0.018, -0.35, 0.35))
