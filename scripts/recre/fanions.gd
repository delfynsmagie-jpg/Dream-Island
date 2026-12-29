class_name Fanions
extends JeuEquipe
## Le jeu des fanions : va prendre celui de l'autre équipe, dans son camp, et rapporte-le dans le tien.
## Chez toi, tu peux toucher ceux d'en face ; chez eux, c'est toi qui peux être touché : on repart alors de son camp.

const TOUCHE := 0.86
const PRISE := 1.15
const ARRIVE := 1.45
const BUT := 3
const RANGS := [{"eux": 3.05, "nous": 3.55, "garde": 2.6}, {"eux": 3.55, "nous": 3.5, "garde": 3.1}, {"eux": 3.95, "nous": 3.45, "garde": 3.6}]

var flags: Array[Dictionary] = []    ## 0 : celui des Soleils, 1 : celui des Lunes. {n, home, at, by}
var points := [0, 0]
var carried := 0                     ## fanions que j'ai rapportés
var touched := 0                     ## adversaires que j'ai touchés

var _safe := {}                      ## clé -> secondes où l'on ne peut pas être touché
var _still := {}                     ## vrais joueurs renvoyés au camp : secondes d'attente
var _shake := [0.0, 0.0]
var _seen := ""


func _prepare(d: Dictionary) -> void:
	per_team = 3
	limit = 120.0
	super(d)


func _field(_d: Dictionary) -> void:
	for k in 2:
		thing(["camp_soleil", "camp_lune"][k], CAMPS[k], 0.0, 0.012)
		var home: Vector2 = CAMPS[k] + Vector2(-0.55 if k == 0 else 0.55, -0.45)
		var n := thing(["fanion_soleil", "fanion_lune"][k], home, 0.0 if k == 0 else PI)
		flags.append({"n": n, "home": home, "at": home, "by": ""})
	for c in pals:
		c.pace = float(RANGS[rank]["nous" if c.team == side else "eux"])
	for k in 2:
		var l := pals.filter(func(c: Copain) -> bool: return c.team == k)
		for j in l.size():
			(l[j] as Copain).job = {"garde": j == 0 and l.size() > 1, "t": 0.0, "cote": 1.0 if randf() < 0.5 else -1.0, "k": pals.find(l[j])}
	_line()


func _start(k: int, j: int) -> Vector2:
	return CAMPS[k] + Vector2(1.7 if k == 0 else -1.7, [0.0, -1.9, 1.9][j % 3])


func _line() -> void:
	## La ligne du milieu, à la craie.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		var z := TROU + 0.2
		while z < R:
			var y := main.walk.height(C.x, C.y + s * z) + 0.05
			for q: Vector2 in [Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0.06, 0.5), Vector2(-0.06, 0), Vector2(0.06, 0.5), Vector2(-0.06, 0.5)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(C.x + q.x, y, C.y + s * (z + q.y)))
			z += 0.8
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color("#fff6d8")
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.world.add_child(n)
	marks.append(n)


func go() -> void:
	super()
	say("Va prendre le fanion %s !" % ("des Lunes" if side == 0 else "des Soleils"), 2.6, COULEURS[1 - side])


static func ground(p: Vector2) -> int:
	## Chez qui est-on ici ?
	return 0 if p.x < C.x else 1


# --- pendant le jeu ------------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	for l: Dictionary in [_safe, _still]:
		for q: String in l:
			l[q] = maxf(0.0, float(l[q]) - delta)
	var me := str(recess.me())
	var held: bool = flags[1 - side].by == me
	main.player.sway = 0.88 if held else 1.0
	if float(_still.get(me, 0.0)) <= 0.0 and main.player.locked and not main._busy:
		main.player.locked = false
	var blink := float(_safe.get(me, 0.0)) > 0.0 and fmod(_clock, 0.24) < 0.09
	main.player.avatar.visible = not blink
	if boss:
		for c in pals:
			_think(c, delta)
		_apart(delta)
		_rules()
		_spread(delta)
		if t >= limit:
			_finish()
	else:
		_drift(delta)
	_carry(delta)


func _finish() -> void:
	if not alone():
		_tell_flags()
		recess.tell({"e": "fini"})
	over()


func over() -> void:
	main.player.sway = 1.0
	main.player.avatar.visible = true
	main.player.locked = false
	super()


func _exit_tree() -> void:
	main.player.sway = 1.0
	main.player.avatar.visible = true
	super()


func _carry(delta: float) -> void:
	## Le fanion suit celui qui le porte, à l'épaule.
	for k in 2:
		var f := flags[k]
		var n: Node3D = f.n
		if not is_instance_valid(n):
			continue
		if f.by == "":
			var y := main.walk.height(f.at.x, f.at.y)
			n.position = n.position.lerp(Vector3(f.at.x, y, f.at.y), 1.0 - exp(-delta * 10.0))
			n.rotation = Vector3(0, lerp_angle(n.rotation.y, 0.0 if k == 0 else PI, 1.0 - exp(-delta * 8.0)), 0.05 * sin(_clock * 2.0 + k))
			continue
		var b := _body(f.by)
		if b == null:
			continue
		var back := b.global_basis.z * -0.22
		n.position = b.global_position + back + Vector3(0, 0.16 + 0.05 * absf(sin(_clock * 9.0)), 0)
		n.rotation = Vector3(-0.32, b.rotation.y - PI * 0.5, 0.0)


func _body(key: String) -> Node3D:
	if key.begins_with("b"):
		var k := int(key.trim_prefix("b"))
		return pals[k] if k < pals.size() else null
	return main.player if key == str(recess.me()) else friend(int(key))


func name_key(key: String) -> String:
	if key.begins_with("b"):
		return pals[int(key.trim_prefix("b"))].nom
	return name_of(int(key))


# --- les règles : chez celui qui mène ---------------------------------------------------------------------------------------------------------

func _rules() -> void:
	var all := bodies()
	# toucher : on est vulnérable chez les autres
	for a: Array in all:
		if ground(a[2]) == a[1] or float(_safe.get(a[0], 0.0)) > 0.0 or float(_still.get(a[0], 0.0)) > 0.0 or a[3] and (a[3] as Copain).frozen > 0.0:
			continue
		for b: Array in all:
			if b[1] == a[1] or float(_still.get(b[0], 0.0)) > 0.0 or b[3] and (b[3] as Copain).frozen > 0.0:
				continue
			if (a[2] as Vector2).distance_to(b[2]) < TOUCHE:
				_tag(a, b)
				break
	# prendre, rapporter
	for a: Array in all:
		var foe := 1 - int(a[1])
		var f := flags[foe]
		if f.by == "" and (a[2] as Vector2).distance_to(f.at) < PRISE and not (a[3] and (a[3] as Copain).frozen > 0.0) and float(_still.get(a[0], 0.0)) <= 0.0:
			_take(foe, a[0])
		elif f.by == a[0] and (a[2] as Vector2).distance_to(CAMPS[a[1]]) < ARRIVE:
			_score_for(int(a[1]), a[0])
			if not running:
				return


func _tag(a: Array, b: Array) -> void:
	## « a » s'est fait toucher par « b » : il repart de son camp, et le fanion qu'il portait rentre chez lui.
	var key: String = a[0]
	for k in 2:
		if flags[k].by == key:
			flags[k].by = ""
			flags[k].at = flags[k].home
	_safe[key] = 2.6
	_tagged(key, b[0])
	if not alone():
		_tell_flags()
		recess.tell({"e": "touche", "q": key, "p": b[0]})


func _tagged(key: String, by: String) -> void:
	var me := str(recess.me())
	var n := _body(key)
	if n:
		main.fx.burst("etoile", n.global_position + Vector3(0, 0.9, 0), 12)
	if by == me:
		touched += 1
		say("Touché !", 1.2, COULEURS[side])
		Son.play("prise", -3.0)
		Settings.vibrate(20)
	if key.begins_with("b"):
		var c := pals[int(key.trim_prefix("b"))]
		c.mood("surpris", 1.4)
		c.say(["Oh !", "Zut !", "Flûte !"][randi() % 3], 1.2)
		if boss:
			c.put(_start(c.team, int(c.job.k)), Vector2(1 if c.team == 0 else -1, 0))
			c.frozen = 1.3
			c.hop(0.4)
	elif key == me:
		_safe[me] = 2.6
		_still[me] = 0.9
		main.player.locked = true
		main.player.stop_path()
		main.player.teleport(my_start()[0], my_start()[1])
		main.player.avatar.set_expression("surpris", 1.6)
		main.cam.snap()
		say("Touché ! On repart du camp", 1.8, Color("#ffd0c4"))
		Son.play("chute", -5.0)
		Settings.vibrate(45)
	else:
		_still[key] = 0.9


func _take(k: int, key: String) -> void:
	flags[k].by = key
	_grabbed(k, key)
	if not alone():
		_tell_flags()


func _grabbed(k: int, key: String) -> void:
	_shake[k] = 0.6
	if key == str(recess.me()):
		say("Tu l'as ! Rapporte-le !", 2.2, COULEURS[side])
		Son.play("decouverte", -4.0)
		Settings.vibrate(25)
	elif k == side:
		say("%s vole votre fanion !" % name_key(key), 2.0, Color("#ff9b85"))
		Son.play("gong", -8.0, 1.3)
	else:
		say("%s a leur fanion !" % name_key(key), 1.8, COULEURS[side])
		Son.play("tic", -4.0, 1.5)


func _score_for(k: int, key: String) -> void:
	points[k] += 1
	flags[1 - k].by = ""
	flags[1 - k].at = flags[1 - k].home
	_scored(k, key)
	if not alone():
		_tell_flags()
		recess.tell({"e": "point", "k": k, "q": key})
	if points[k] >= BUT:
		_finish()


func _scored(k: int, key: String) -> void:
	var n := _body(key)
	if n:
		main.fx.burst("etoile", n.global_position + Vector3(0, 1.0, 0), 20)
		main.fx.burst("petale", n.global_position + Vector3(0, 1.4, 0), 12)
	if key == str(recess.me()):
		carried += 1
	say("Un point pour %s !" % EQUIPES[k].to_lower().replace("les soleils", "les Soleils").replace("les lunes", "les Lunes"), 2.2, COULEURS[k])
	Son.play("bravo" if k == side else "gong", -5.0)
	for c in pals:
		if c.team == k:
			c.mood("rieur", 2.0)
			c.hop(0.4)


# --- les habitants --------------------------------------------------------------------------------------------------------------------------------

func _think(c: Copain, delta: float) -> void:
	var key := "b%d" % int(c.job.k)
	var foe := 1 - c.team
	var mine := flags[c.team]
	var theirs := flags[foe]
	var speed := 1.0
	var to: Vector2
	c.job.t = float(c.job.t) - delta
	if theirs.by == key:
		# il l'a : retour au camp, en évitant tout le monde
		to = _round(c, CAMPS[c.team])
		speed = 0.88
	elif mine.by != "" and (c.job.garde or ground(_at(mine.by)) == c.team and c.at.distance_to(_at(mine.by)) < 7.0):
		# on nous vole : on court après
		to = _at(mine.by)
		if ground(c.at) != c.team:
			to = _round(c, CAMPS[c.team])
	elif c.job.garde:
		to = _guard(c)
		speed = float(RANGS[rank].garde) / 3.4 if c.team != side else 1.0
	elif theirs.by != "":
		# un équipier le porte : on l'accompagne
		to = _round(c, C + Vector2(0, 7.2 * float(c.job.cote)) if ground(c.at) == c.team else CAMPS[c.team])
	else:
		to = _round(c, theirs.at)
	var dir := (to - c.at).normalized() if to.distance_to(c.at) > 0.25 else Vector2.ZERO
	if ground(c.at) != c.team:
		dir = _dodge(c, dir)
	c.steer(dir, speed, delta)


func _at(key: String) -> Vector2:
	if key.begins_with("b"):
		return pals[int(key.trim_prefix("b"))].at
	return spot_of(int(key))


func _round(c: Copain, to: Vector2) -> Vector2:
	## On contourne la fontaine et les bancs ; de temps en temps, on change de côté.
	if float(c.job.t) <= 0.0:
		c.job.t = randf_range(3.0, 6.0)
		if ground(c.at) == c.team and randf() < 0.5:
			c.job.cote = -float(c.job.cote)
	if ground(c.at) != ground(to) and absf(c.at.x - C.x) > 1.2:
		to = C + Vector2(0, (6.6 + 1.6 * sin(float(c.job.k) * 2.4)) * float(c.job.cote))
	if c.goal == Vector2.INF or c.goal.distance_to(to) > 0.8:
		c.job["voie"] = main.walk.find_path(c.at, to)
		c.goal = to
	var way: PackedVector2Array = c.job.get("voie", PackedVector2Array())
	while way.size() > 1 and way[0].distance_to(c.at) < 0.5:
		way.remove_at(0)
	c.job["voie"] = way
	return way[0] if way.size() > 0 else to


func _guard(c: Copain) -> Vector2:
	## Le gardien reste devant le fanion ; il sort à la rencontre de celui qui approche.
	var best := Vector2.INF
	var bd := 6.4 if c.team != side or rank == 0 else 7.2
	for b: Array in bodies():
		if b[1] == c.team or ground(b[2]) != c.team or float(_safe.get(b[0], 0.0)) > 0.5:
			continue
		var l := (b[2] as Vector2).distance_to(CAMPS[c.team])
		if l < bd:
			bd = l
			best = b[2]
	if best != Vector2.INF:
		return best
	return CAMPS[c.team] + Vector2((2.5 if c.team == 0 else -2.5), 1.9 * sin(_clock * 0.9 + c.team * 2.0))


func _dodge(c: Copain, dir: Vector2) -> Vector2:
	## Chez les autres, on s'écarte de ceux qui viennent nous toucher.
	var away := Vector2.ZERO
	for b: Array in bodies():
		if b[1] == c.team:
			continue
		var d := c.at - (b[2] as Vector2)
		var l := d.length()
		if l < 3.0 and l > 0.01:
			away += d / l * (3.0 - l) / 3.0 * 1.5
	# et l'on reste sur la place
	var o := c.at - C
	if o.length() > R - 1.0:
		away -= o.normalized() * 0.9
	if o.length() < TROU + 1.0:
		away += o.normalized() * 0.9
	return (dir + away).normalized() if (dir + away).length() > 0.1 else dir


# --- à plusieurs -----------------------------------------------------------------------------------------------------------------------------------

func _tell_flags() -> void:
	recess.tell({"e": "fan", "f": [flags[0].by, flags[1].by], "s": points})


func hears(_from: int, d: Dictionary) -> void:
	if boss:
		return
	match Protocole.text(d.get("e"), 12):
		"suite":
			_follow_boss(d)
		"fan":
			var f := Protocole.list(d.get("f"), 2)
			var s := Protocole.list(d.get("s"), 2)
			if f.size() == 2 and s.size() == 2:
				for k in 2:
					var by := Protocole.text(f[k], 16)
					if by != "" and _body(by) == null:
						by = ""
					if by != flags[k].by:
						flags[k].by = by
						flags[k].at = flags[k].home
						if by != "":
							_grabbed(k, by)
					points[k] = Protocole.num(s[k], 0, BUT)
		"touche":
			var q := Protocole.text(d.get("q"), 16)
			if _body(q) != null:
				_tagged(q, Protocole.text(d.get("p"), 16))
		"point":
			var q := Protocole.text(d.get("q"), 16)
			if _body(q) != null:
				_scored(Protocole.num(d.get("k"), 0, 1), q)
		"fini":
			over()


func left_by(id: int) -> void:
	for k in flags.size():
		if flags[k].by == str(id):
			flags[k].by = ""
	super(id)


# --- le résultat --------------------------------------------------------------------------------------------------------------------------------------

func result() -> Dictionary:
	var a: int = points[side]
	var b: int = points[1 - side]
	var win := a > b
	var n := 3 if win and a - b >= 2 else 2 if win else 1 if a == b or a > 0 else 0
	var l := [["equipe", "%s gagnent" % EQUIPES[side if win else 1 - side] if a != b else "Égalité ! Personne ne perd"], ["drapeau", "Score : %d à %d" % [a, b]]]
	if carried > 0 or touched > 0:
		l.append(["eclat", "Toi : %d fanion%s rapporté%s, %d touché%s" % [carried, "s" if carried > 1 else "", "s" if carried > 1 else "", touched, "s" if touched > 1 else ""]])
	return {"etoiles": n, "part": clampf(float(a) / BUT, 0.0, 1.0), "mot": "", "gros": "%d à %d" % [a, b], "lignes": l, "gagne": win}


# --- affichage ------------------------------------------------------------------------------------------------------------------------------------------

func _paint() -> void:
	var c := _plate(420.0)
	_dial(c)
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		_emblem(c + Vector2(s * 166.0, 0), k, 25.0)
		var n := str(points[k])
		var w := Style.F_TITRE.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		draw_string(Style.F_TITRE, c + Vector2(s * 98.0 - w * 0.5, 17), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, COULEURS[k].darkened(0.25) if k == 0 else COULEURS[k])
	if not running:
		return
	var me := str(recess.me())
	var held: bool = flags[1 - side].by == me
	var thief: String = flags[side].by
	if held:
		_pointer(CAMPS[side], COULEURS[side], "ton camp")
	elif thief != "":
		var p := _at(thief)
		if p.distance_to(main.player.pos2()) > 1.6:
			_pointer(p, Color("#ff7a5c"), "ton fanion")
	elif flags[1 - side].by == "":
		if flags[1 - side].at.distance_to(main.player.pos2()) > 2.4:
			_pointer(flags[1 - side].at, COULEURS[1 - side], "fanion")
