class_name Skatepark
extends JeuIle
## Le skatepark, à bâtir sur son île : soixante secondes de planche. Les deux rampes lancent en l'air, la bosse aussi, et la barre se glisse.
## En l'air, « Figure » : la direction du manche choisit laquelle. Enchaîner sans tomber multiplie les points.

const G := 9.8
const FIGURES := {
	"attrape": {"nom": "Attrapé", "t": 0.40, "pts": 40}, "retourne": {"nom": "Retourné", "t": 0.44, "pts": 60},
	"vrille": {"nom": "Vrille", "t": 0.56, "pts": 80}, "salto": {"nom": "Salto", "t": 0.70, "pts": 130},
}
const ENCHAINE := 2.8                ## secondes au sol avant que l'enchaînement ne s'arrête

var d := {}                          ## la géométrie du parc (data/domaines.json)
var p := Vector3.ZERO                ## place du joueur, dans le repère du parc
var v := Vector3.ZERO
var ground := true
var rail := false
var down := 0.0                      ## assis par terre après une chute : secondes qu'il reste
var trick := {}                      ## {id, t} : la figure en cours
var chain: Array = []                ## les figures de l'enchaînement
var bank := 0                        ## ses points, avant multiplication
var calm := 0.0
var done := {}                       ## figure -> combien de fois réussie
var best_chain := 0

var _at := Transform3D.IDENTITY
var _yaw := 0.0
var _dir := Vector2(1, 0)
var _tilt := Basis.IDENTITY
var _slide := 0.0
var _board: Node3D


func _setup() -> void:
	d = Db.read_json("res://data/domaines.json").skatepark


func act(i: Interactable) -> bool:
	if i.kind != "skate":
		return false
	var c := ChoixPanel.new("Le skatepark", "Soixante secondes. Prends de l'élan sur une rampe, envole-toi, et touche « Figure ». Record : %d points." % int(mine("skate").record), Vector2(1000, 420))
	c.options.append(["À planche", "On te la prête si tu n'en as pas. Élan, rampes, barre et figures.", "skateboard", func() -> void: main.duel.ask("skate", play.bind("skate")), true, Style.MENTHE])
	c.options.append(["Plus tard", "Le parc ne ferme jamais.", "fermer", func() -> void: pass, true, Style.SABLE.darkened(0.12)])
	main._open_panel(c)
	return true


func _title() -> String:
	return "Le skatepark"


func _music() -> String:
	return "musique_course"


func height(x: float, z: float) -> float:
	## Le sol du parc, d'après les mêmes mesures que son dessin.
	var ax := absf(x)
	if absf(z) <= float(d.larg):
		if ax > float(d.x0):
			var k := minf(ax - float(d.x0), float(d.long))
			return float(d.r) - sqrt(float(d.r) * float(d.r) - k * k)
	var b: Array = d.box
	if absf(z) <= float(b[3]) and ax < float(b[0]):
		return float(b[2]) * clampf((float(b[0]) - ax) / (float(b[0]) - float(b[1])), 0.0, 1.0)
	return 0.0


func _stage() -> void:
	limit = 60.0
	marks = [350, 1100, 2400]
	var r := main.batiments.ready_node("skatepark")
	_at = Transform3D(Basis(Vector3.UP, r.yaw), r.at + Vector3(0, float(d.y), 0).rotated(Vector3.UP, r.yaw))
	p = Vector3(-2.4, 0, -1.9)
	v = Vector3(2.0, 0, 0)
	ground = true
	rail = false
	down = 0.0
	trick = {}
	chain.clear()
	bank = 0
	done = {}
	best_chain = 0
	_dir = Vector2(1, 0)
	_tilt = Basis.IDENTITY
	main.player.mount("skateboard", 1)
	main.player.avatar.set_expression("content", 90.0)
	ui.pad.tip = "Glisse pour avancer"
	ui.pad.add_key("figure", "eclat", Style.CORAIL, 78, Vector2(112, 118), "Figure")
	ui.pad.add_key("saut", "saut", Style.CIEL, 60, Vector2(272, 96), "Saut")
	ui.pad.hit.connect(_hit)
	main.cam.pilot = _camera
	_arch(false)
	_place()


func _arch(on: bool) -> void:
	## L'arche d'entrée se retire pendant la partie : rien ne passe devant les yeux.
	var a: Node3D = main.batiments.ready_node("skatepark").get("mobiles", {}).get("arche")
	if is_instance_valid(a):
		a.visible = on


func _camera(_delta: float) -> Array:
	# de face, un peu au-dessus : on voit les deux rampes, et l'on suit le joueur de loin
	var o := Vector3(clampf(p.x, -4.0, 4.0) * 0.34, 5.6 + maxf(0.0, p.y - 1.6) * 0.30, 9.0)
	var a := Vector3(clampf(p.x, -4.5, 4.5) * 0.50, 0.75 + maxf(0.0, p.y - 1.2) * 0.45, -0.25)
	return [_at * o, _at * a, 47.0]


func _hit(id: String) -> void:
	if not running or down > 0.0:
		return
	if id == "saut":
		if ground:
			_leave(3.7 + 0.12 * Vector2(v.x, v.z).length())
			Son.play("saut", -5.0)
		elif rail:
			rail = false
			_leave(3.4)
			Son.play("saut", -5.0)
	elif id == "figure":
		if ground:
			_leave(3.7)
		if not trick.is_empty() and float(trick.t) < float(FIGURES[trick.id].t) * 0.55:
			return
		if not trick.is_empty():
			_land_trick()
		rail = false
		var s := ui.stick()
		var k := "vrille"
		if s.length() > 0.45:
			k = "salto" if s.y < -0.55 else ("attrape" if s.y > 0.55 else "retourne")
		trick = {"id": k, "t": 0.0, "sens": 1.0 if v.x >= 0.0 else -1.0}
		Son.play("elan", -9.0, 1.2)
		if k == "attrape":
			main.player.avatar.play_action("planche", 0.08)


func _leave(up: float) -> void:
	ground = false
	v.y = up


func _frame(delta: float) -> void:
	if down > 0.0:
		down -= delta
		if down <= 0.0:
			main.player.avatar.stop_action()
			main.player.mount("skateboard", 1)
		_place()
		return
	var s := ui.stick()
	var want := Vector2(s.x, s.y)
	if rail:
		_grind(delta)
	elif ground:
		_roll(delta, want)
	else:
		_fly(delta, want)
	if not trick.is_empty():
		trick.t = float(trick.t) + delta
		if float(trick.t) >= float(FIGURES[trick.id].t):
			_land_trick()
	# l'enchaînement s'éteint si l'on roule trop longtemps sans rien faire
	if ground and not chain.is_empty():
		calm += delta
		if calm > ENCHAINE:
			_cash()
	ui.line = "×%d  ·  %d" % [chain.size(), bank] if not chain.is_empty() else ""
	ui.gauge = 1.0 - calm / ENCHAINE if not chain.is_empty() else -1.0
	_place()


func _roll(delta: float, want: Vector2) -> void:
	## Au sol, on suit la pente : u est la vitesse le long de la surface.
	var gx := (height(p.x + 0.02, p.z) - height(p.x - 0.02, p.z)) / 0.04
	var slope := clampf(atan(gx), -1.35, 1.35)
	var u := v.x / maxf(cos(slope), 0.2) if absf(slope) > 0.02 else v.x
	u += (want.x * 8.2 - G * 0.92 * sin(slope)) * delta
	v.z += want.y * 7.4 * delta
	var drag := 0.42 if want.length() > 0.2 else 0.85
	u -= u * drag * delta
	v.z -= v.z * (drag + 0.5) * delta
	u = clampf(u, -7.4, 7.4)
	v.z = clampf(v.z, -4.2, 4.2)
	v.x = u * cos(slope)
	var nx := p.x + v.x * delta
	var nz := clampf(p.z + v.z * delta, -float(d.larg) - 0.35, float(d.larg) + 0.25)
	var lip := float(d.x0) + float(d.long) - 0.04
	# le haut de la rampe : on s'envole, droit vers le ciel
	if absf(nx) >= lip and absf(p.z) <= float(d.larg) and absf(u) > 1.2 and signf(u) == signf(nx):
		p.x = signf(nx) * lip
		p.y = float(d.haut)
		v = Vector3(-signf(nx) * 0.35, absf(u) * 0.97, v.z * 0.6)
		ground = false
		Son.play("saut", -6.0, 0.9)
		return
	if absf(nx) >= lip or absf(nz) > float(d.larg) and absf(nx) > float(d.x0) - 0.1:
		v.x = -v.x * 0.25
		nx = clampf(nx, -lip, lip) if absf(nz) <= float(d.larg) else signf(nx) * (float(d.x0) - 0.12)
	# la bosse : on y monte par les pentes, ses côtés arrêtent
	var b: Array = d.box
	var was := height(p.x, p.z)
	var now := height(nx, nz)
	if now > was + 0.16:
		if absf(p.z) > float(b[3]):
			v.z = -v.z * 0.4
			nz = p.z
		else:
			v.x = -v.x * 0.3
			nx = p.x
		now = height(nx, nz)
	elif was > now + 0.10 or was > 0.3 and now < was - 0.02 and absf(v.x) > 3.6 and absf(nx) < float(b[0]) and absf(nz) <= float(b[3]) and signf(v.x) == signf(nx):
		ground = false                   # au bout de la bosse, assez vite : on décolle
		v.y = clampf(absf(u) * 0.46, 0.6, 3.4)
	p.x = nx
	p.z = nz
	if ground:
		p.y = now
	if Vector2(v.x, v.z).length() > 0.5:
		_dir = Vector2(v.x, v.z).normalized()
	_tilt = _tilt.slerp(Basis(Vector3(0, 0, 1), slope), 1.0 - exp(-delta * 16.0)).orthonormalized()
	_slide += Vector2(v.x, v.z).length() * delta
	if _slide > 1.6:
		_slide = 0.0
		Son.play("roule", -21.0, randf_range(0.9, 1.15))


func _fly(delta: float, want: Vector2) -> void:
	v.y -= G * delta
	v.x += want.x * 1.6 * delta
	v.z += want.y * 1.6 * delta
	var lip := float(d.x0) + float(d.long) - 0.05
	p += v * delta
	p.x = clampf(p.x, -lip, lip)
	p.z = clampf(p.z, -float(d.larg) + 0.05, float(d.larg) + 0.25)
	var r: Array = d.rampe
	if v.y < 0.0 and absf(p.z - float(r[2])) < 0.34 and p.x > float(r[0]) - 0.1 and p.x < float(r[1]) + 0.1 and p.y < float(r[3]) + 0.22 and p.y > float(r[3]) - 0.25 and absf(v.x) > 0.8:
		_on_rail()
		return
	var h := height(p.x, p.z)
	if p.y > h:
		return
	p.y = h
	ground = true
	var steep := absf(p.x) > float(d.x0) + 0.5
	var fell: bool = not trick.is_empty() and float(trick.t) < float(FIGURES[trick.id].t) * 0.80
	if fell:
		_fall()
		return
	if not trick.is_empty():
		_land_trick()
	if steep:
		v.x = -signf(p.x) * clampf(absf(v.y) * 0.80, 1.4, 7.0)      # la rampe rend l'élan
	v.y = 0.0
	calm = 0.0 if not chain.is_empty() else calm
	Son.play("chute", -13.0, 1.25)
	main.fx.burst("poussiere", _at * p + Vector3(0, 0.05, 0), 3)


func _on_rail() -> void:
	var r: Array = d.rampe
	rail = true
	ground = false
	p.y = float(r[3]) + 0.03
	p.z = float(r[2])
	v = Vector3(signf(v.x) * clampf(absf(v.x), 2.2, 4.6), 0, 0)
	_slide = 0.0
	Son.play("glissade", -8.0, 1.3)
	if not trick.is_empty():
		_land_trick()


func _grind(delta: float) -> void:
	var r: Array = d.rampe
	p.x += v.x * delta
	_slide += absf(v.x) * delta
	if randf() < delta * 18.0:
		main.fx.burst("etincelle", _at * p, 1)
	if p.x < float(r[0]) or p.x > float(r[1]):
		rail = false
		v.y = 1.6
		_add("Glisse", 25 + roundi(_slide * 28.0))


func _land_trick() -> void:
	var f: Dictionary = FIGURES[trick.id]
	var again := chain.count(f.nom)
	trick = {}
	done[f.nom] = int(done.get(f.nom, 0)) + 1
	Jeu.stat("figures_skate")
	_add(f.nom, maxi(10, roundi(float(f.pts) / (1.0 + 0.6 * again))))


func _add(name_: String, pts: int) -> void:
	chain.append(name_)
	bank += pts
	calm = 0.0
	ui.pop("%s +%d" % [Langue.t(name_), pts], _at * p + Vector3(0, 1.1, 0), Color("#ffe08a") if chain.size() < 4 else Color("#ff9ec0"), 32 + mini(chain.size(), 6) * 2)
	Son.play("prendre", -7.0, 1.0 + 0.08 * mini(chain.size(), 9))


func _cash() -> void:
	## L'enchaînement est fini : on encaisse, multiplié par sa longueur.
	var k := mini(chain.size(), 8)
	var pts := roundi(bank * (1.0 + 0.25 * (k - 1)))
	score += pts
	best_chain = maxi(best_chain, chain.size())
	if chain.size() > 1:
		ui.pop("+%d" % pts, _at * p + Vector3(0, 1.6, 0), Color("#a8f0d6"), 44)
		Son.play("songes", -8.0)
	chain.clear()
	bank = 0
	calm = 0.0


func _fall() -> void:
	trick = {}
	score += bank                        # une chute fait perdre la multiplication, jamais les points déjà faits
	chain.clear()
	bank = 0
	down = 1.15
	v = Vector3.ZERO
	Son.play("aie", -6.0)
	Settings.vibrate(40)
	ui.pop("Oups !", _at * p + Vector3(0, 1.2, 0), Color("#ffb0a0"), 40)
	main.fx.burst("etoile", _at * p + Vector3(0, 1.0, 0), 5)
	main.player.dismount()
	main.player.avatar.play_loop("sit_ground", 0.08)
	main.player.avatar.set_expression("surpris", 1.2)


func finish(word := "Fini !") -> void:
	if running and not chain.is_empty():
		_cash()
		ui.score = score
	super(word)


func _lines() -> Array:
	var l := []
	var n: int = done.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	l.append(["eclat", "%d figure%s réussie%s" % [n, "s" if n > 1 else "", "s" if n > 1 else ""]])
	if best_chain > 1:
		l.append(["alliance", "Meilleur enchaînement : %d figures" % best_chain])
	if score > int(Jeu.state.stats.get("record_skate", 0)):
		Jeu.state.stats["record_skate"] = score
	return l


func _place() -> void:
	## Pose le joueur et sa planche dans le parc.
	var pl := main.player
	var yaw := atan2(_dir.x, _dir.y)
	var b := _at.basis * _tilt * Basis(Vector3.UP, yaw)
	if not ground and not rail:
		b = _at.basis * Basis(Vector3.UP, yaw)
	var mid := Vector3(0, 0.55, 0)
	var o := Transform3D(b, _at * p)
	if not trick.is_empty():
		var k := smoothstep(0.0, 1.0, float(trick.t) / float(FIGURES[trick.id].t)) * TAU
		var turn := Basis.IDENTITY
		match trick.id:
			"vrille":
				turn = Basis(Vector3.UP, k * float(trick.sens))
			"salto":
				turn = Basis(Vector3.RIGHT, -k)
			"retourne":
				turn = Basis(Vector3.BACK, k * float(trick.sens))
		o = o * Transform3D(Basis.IDENTITY, mid) * Transform3D(turn, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -mid)
	pl.global_transform = o
	pl.dir = Vector2(sin(yaw + _at.basis.get_euler().y), cos(yaw + _at.basis.get_euler().y))
	if pl.ride.id != "":
		pl.ride.speed = Vector2(v.x, v.z).length() if ground else 2.0
		pl.ride.pushing = ground and ui != null and ui.stick().length() > 0.3 and pl.ride.speed < 3.0
		pl.ride.roll(get_process_delta_time())


func _idle(_delta: float) -> void:
	v = Vector3.ZERO if not running else v
	_place()


func _strike() -> void:
	_arch(true)
	main.player.dismount()
	main.player.avatar.stop_action()
	main.player.avatar.set_expression("neutre")
	main.player.transform.basis = Basis.IDENTITY
	var s := main.batiments.spot("skatepark", 0.0, float(d.hz) + 0.7)
	main.player.teleport(s if s != Vector2.INF else Main.START, (main.batiments.spot("skatepark", 0, 0) - s).normalized() * -1.0 if s != Vector2.INF else Vector2(0, 1))
	main.wheels.refresh_button()
