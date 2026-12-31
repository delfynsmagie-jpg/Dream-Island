class_name CassePanel
extends BornePanel
## Casse-nuages : la raquette suit le doigt, la balle dégage le ciel. Un nuage doré cache un cadeau ; quand tout est bleu, une autre vague arrive.

const NUAGE := ["..####..", ".######.", "########", "########", ".#.##.#."]
const TEINTES := ["#8fb4ff", "#b9a5ee", "#f2849a", "#ffb35c", "#8fe0c0"]

var pad := 16.0
var goal := 16.0
var wide := 0.0                      ## raquette élargie, en secondes
var balls: Array = []                ## [endroit, vitesse]
var bricks: Array = []               ## [endroit, coups, couleur, cadeau]
var falls: Array = []                ## [endroit, genre]
var wave := 0
var stuck := true                    ## la balle attend sur la raquette


func _init() -> void:
	super("casse")


func help() -> String:
	return "Glisse le doigt pour bouger la raquette, touche pour lancer la balle."


func begin() -> void:
	wave = 0
	pad = 16.0
	goal = 16.0
	_wave()
	respawn()


func respawn() -> void:
	balls = [[Vector2(pad, 14.1), Vector2.ZERO]]
	falls.clear()
	wide = 0.0
	stuck = true


func _wave() -> void:
	bricks.clear()
	wave += 1
	for r in mini(3 + wave / 2, 5):
		for k in 9:
			if wave % 3 == 2 and (k + r) % 4 == 3 or wave % 3 == 0 and (k == 4 and r > 0):
				continue
			var gold: bool = (k * 7 + r * 5 + wave * 3) % 11 == 0
			bricks.append([Vector2(3.2 + k * 3.2, 3.4 + r * 1.35), 2 if r == 0 and wave > 1 else 1, r % TEINTES.size(), gold])


func half() -> float:
	return 3.3 if wide > 0.0 else 2.2


func touch(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouse:
		goal = clampf(e.position.x / u, half(), size_.x - half())
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed and stuck and step == "jeu":
		stuck = false
		balls[0][1] = Vector2(0.45 if randf() < 0.5 else -0.45, -1.0).normalized() * _speed()
		Son.play("borne_ok", -10.0)


func _speed() -> float:
	return minf(12.0 + wave * 0.9, 18.0)


func play(delta: float) -> void:
	wide = maxf(0.0, wide - delta)
	pad = lerpf(pad, clampf(goal, half(), size_.x - half()), 1.0 - exp(-delta * 22.0))
	if stuck:
		balls[0][0] = Vector2(pad, 14.1)
		return
	for i in range(balls.size() - 1, -1, -1):
		_ball(balls[i], delta)
		if balls[i][0].y > size_.y + 0.6:
			balls.remove_at(i)
	for i in range(falls.size() - 1, -1, -1):
		falls[i][0].y += 4.6 * delta
		var p: Vector2 = falls[i][0]
		if absf(p.y - 14.6) < 0.7 and absf(p.x - pad) < half() + 0.5:
			_gift(falls[i][1])
			falls.remove_at(i)
		elif p.y > size_.y + 1.0:
			falls.remove_at(i)
	if balls.is_empty():
		lose()
	elif bricks.is_empty():
		add(100, Vector2(16, 7))
		Son.play("borne_ok", -3.0)
		_wave()
		respawn()


func _ball(b: Array, delta: float) -> void:
	var p: Vector2 = b[0] + b[1] * delta
	var v: Vector2 = b[1]
	if p.x < 0.35 or p.x > size_.x - 0.35:
		p.x = clampf(p.x, 0.35, size_.x - 0.35)
		v.x = -v.x
		Son.play("borne_bip", -16.0, 0.8)
	if p.y < 1.9:
		p.y = 1.9
		v.y = absf(v.y)
		Son.play("borne_bip", -16.0, 0.9)
	if v.y > 0.0 and p.y > 14.25 and p.y < 15.0 and absf(p.x - pad) < half() + 0.3:
		# le bord de la raquette renvoie de côté, le milieu tout droit
		var k := clampf((p.x - pad) / half(), -1.0, 1.0)
		v = Vector2(k * 1.15, -1.0).normalized() * _speed()
		p.y = 14.25
		Son.play("borne_bip", -10.0)
	for i in range(bricks.size() - 1, -1, -1):
		var c: Vector2 = bricks[i][0]
		var d := p - c
		if absf(d.x) < 1.45 and absf(d.y) < 0.78:
			if absf(d.x) / 1.45 > absf(d.y) / 0.78:
				v.x = absf(v.x) * signf(d.x)
			else:
				v.y = absf(v.y) * signf(d.y)
			_hit(i)
			break
	b[0] = p
	b[1] = v


func _hit(i: int) -> void:
	var b: Array = bricks[i]
	b[1] -= 1
	Son.play("borne_bip", -8.0, 1.2 + 0.1 * float(b[2]))
	if int(b[1]) > 0:
		return
	add(10, b[0], Color(TEINTES[b[2]]))
	burst(b[0], Color(TEINTES[b[2]]))
	if b[3]:
		falls.append([b[0], ["large", "double", "coeur"][(score / 10) % 3]])
	bricks.remove_at(i)


func _gift(kind: String) -> void:
	Son.play("borne_ok", -5.0)
	match kind:
		"large":
			wide = 12.0
		"double":
			var b: Array = balls[0]
			balls.append([b[0], Vector2(-b[1].x if absf(b[1].x) > 1.0 else 5.0, b[1].y)])
		_:
			if lives < VIES:
				lives += 1
			else:
				add(50, Vector2(pad, 13.0))


func paint() -> void:
	for k in 7:
		box(Vector2(fposmod(k * 5.3 + 1.0, size_.x), 2.4 + fposmod(k * 3.7, 11.0)), Vector2.ONE * 0.12, Color(1, 1, 1, 0.30))
	for b: Array in bricks:
		var tex := sprite("nuage", NUAGE, {"#": "#ffffff"})
		var c := Color("#ffe27a") if b[3] else Color(TEINTES[b[2]])
		var s := Vector2(2.75, 1.16) * u
		_zone.draw_texture_rect(tex, Rect2((b[0] as Vector2) * u - s * 0.5, s), false, c.lightened(0.35) if int(b[1]) > 1 else c)
	for f: Array in falls:
		var ic: String = {"large": "echange", "double": "bulles", "coeur": "coeur"}[f[1]]
		box(f[0], Vector2(1.3, 1.3), Color("#ffe27a"))
		_zone.draw_texture_rect(Style.icon(ic), Rect2((f[0] as Vector2) * u - Vector2.ONE * 0.5 * u, Vector2.ONE * u), false, ENCRE)
	box(Vector2(pad, 14.75), Vector2(half() * 2.0, 0.55), Color("#ffffff"))
	box(Vector2(pad, 14.9), Vector2(half() * 2.0 - 0.5, 0.25), Color("#ff8d78"))
	for b: Array in balls:
		box(b[0], Vector2(0.62, 0.62), Color("#ffffff"))
	if stuck and step == "jeu" and fmod(t, 0.9) < 0.6:
		word(Langue.t("Touche pour lancer"), Vector2(16, 11.4), 24, Color("#8fe0c0"))
