class_name Skatepark
extends JeuIle
## Le skatepark, à bâtir sur son île : il est libre. On y entre en roulant, et les rampes, la bosse et la barre servent tout de suite, aussi
## longtemps que l'on veut, sans bouton ni chrono ; on en ressort en roulant vers l'entrée. À pied, on y monte et l'on y saute aussi, et un
## bouton prête une planche. En l'air, « Figure » : la direction du manche choisit laquelle. Enchaîner sans tomber multiplie les points, et ce
## que l'on a réussi rapporte quelques piécettes en sortant.

const G := 9.8
const ROULE := ["roller", "skateboard", "trottinette"]      ## ce avec quoi l'on fait des figures
const FIGURES := {
	"attrape": {"nom": "Attrapé", "t": 0.40, "pts": 40}, "retourne": {"nom": "Retourné", "t": 0.44, "pts": 60},
	"vrille": {"nom": "Vrille", "t": 0.56, "pts": 80}, "salto": {"nom": "Salto", "t": 0.70, "pts": 130},
}
const ENCHAINE := 2.8                ## secondes au sol avant que l'enchaînement ne s'arrête
const PORTE := 3.38                  ## devant : plus loin, on est ressorti du parc

static var _park := {}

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
var lent := false                    ## la planche est prêtée : on la rend en sortant
var wheels := ["skateboard", 1]      ## ce que l'on a aux pieds, et sa couleur

var _at := Transform3D.IDENTITY
var _look := 0.0
var _out := false                    ## on vient de sortir : il faut s'éloigner un peu avant de rentrer
var _blend := 1.0                    ## la caméra glisse jusqu'à sa place, 0 à 1
var _eye := Vector3.ZERO
var _aim := Vector3.ZERO
var _dir := Vector2(1, 0)
var _tilt := Basis.IDENTITY
var _slide := 0.0


static func park() -> Dictionary:
	## Les mesures du parc, les mêmes que celles de son dessin.
	if _park.is_empty():
		_park = Db.read_json("res://data/domaines.json").skatepark
	return _park


static func ground_at(k_: Dictionary, x: float, z: float) -> float:
	## Le sol du parc : ses deux rampes et sa bosse.
	var ax := absf(x)
	if absf(z) <= float(k_.larg):
		if ax > float(k_.x0):
			var k := minf(ax - float(k_.x0), float(k_.long))
			return float(k_.r) - sqrt(float(k_.r) * float(k_.r) - k * k)
	var b: Array = k_.box
	if absf(z) <= float(b[3]) and ax < float(b[0]):
		return float(b[2]) * clampf((float(b[0]) - ax) / (float(b[0]) - float(b[1])), 0.0, 1.0)
	return 0.0


func height(x: float, z: float) -> float:
	return ground_at(d, x, z)


func _setup() -> void:
	d = park()


func _title() -> String:
	return "Le skatepark"


func act(i: Interactable) -> bool:
	if i.kind != "skate":
		return false
	_borrow()
	return true


# --- entrer et sortir --------------------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.08
	if playing != "" or main.mode != Main.Mode.JEU or main._busy or main.inside or main.panel != null or main.player.ride.id not in ROULE or main.player.sitting or not main.player.over.is_empty() or main.at_play() or main.recess.step == "jeu" or main.pair.carried():
		return
	var r := main.batiments.ready_node("skatepark")
	if r.is_empty():
		_out = false
		return
	_place_park(r)
	var q := _at.affine_inverse() * main.player.global_position
	if absf(q.x) < float(d.x0) + 0.4 and absf(q.z) < float(d.larg) + 0.35 and not main.chantier.active:
		if _out:
			return
		var w := Vector3(main.player.dir.x, 0, main.player.dir.y) * maxf(main.player.speed, 1.2)
		_roll_in(q, _at.basis.inverse() * w, main.player.ride.id, false)
	elif absf(q.x) > float(d.x0) + 1.0 or absf(q.z) > PORTE + 0.35:
		_out = false


func _borrow() -> void:
	## « Prendre une planche » : la sienne si l'on en a une, sinon celle du parc.
	await get_tree().process_frame
	var r := main.batiments.ready_node("skatepark")
	if playing != "" or main._busy or main.mode != Main.Mode.JEU or r.is_empty() or main.pair.carried():
		return
	_place_park(r)
	if main.player.sitting:
		main._stand_up()
	main.wheels.step_off()
	var q := _at.affine_inverse() * main.player.global_position
	_roll_in(Vector3(clampf(q.x, -2.0, 2.0), 0, 1.75), Vector3(0.6, 0, -1.2), "skateboard", "skateboard" not in Vehicules.owned())


func _roll_in(q: Vector3, go: Vector3, id: String, borrowed: bool) -> void:
	lent = borrowed
	wheels = [id, Vehicules.color_of(id) if not borrowed else 1]
	playing = "libre"
	t = 0.0
	score = 0
	done = {}
	limit = 0.0
	marks = [350, 1100, 2400]
	main.mode = Main.Mode.CINEMATIQUE
	main.player.stop_path()
	ui = JeuUI.new()
	ui.icon = "eclat"
	ui.quit.connect(roll_out.bind(true))
	main.layer.add_child(ui)
	main.layer.move_child(ui, main.hud.get_index() + 1)
	ui.pad.tip = "Glisse pour avancer"
	ui.pad.add_key("figure", "eclat", Style.CORAIL, 78, Vector2(112, 118), "Figure")
	ui.pad.add_key("saut", "saut", Style.CIEL, 60, Vector2(272, 96), "Saut")
	ui.pad.hit.connect(_hit)
	main.hud.lend(ui.pad)                # le doigt qui dirigeait continue de diriger
	main.hud.set_visible_hud(false)
	main.player.set_process(false)
	_eye = main.cam.cam.global_position
	_aim = _eye - main.cam.cam.global_transform.basis.z * 7.0
	_blend = 0.0
	_start(Vector3(clampf(q.x, -4.0, 4.0), 0, clampf(q.z, -float(d.larg) + 0.1, float(d.larg) + 0.3)), Vector3(clampf(go.x, -5.0, 5.0), 0, clampf(go.z, -3.6, 3.6)))
	main.cam.pilot = _camera
	_arch(false)
	if not Jeu.flag("skate_vu"):
		Jeu.set_flag("skate_vu")
		ui.big("Prends de l'élan !", Color("#ffe08a"), 1.8)
	running = true


func _start(at: Vector3, go: Vector3) -> void:
	## Sur ses roulettes, ici, avec cet élan.
	p = at
	p.y = height(p.x, p.z)
	v = go
	ground = true
	rail = false
	down = 0.0
	trick = {}
	chain.clear()
	bank = 0
	_dir = Vector2(go.x, go.z).normalized() if go.length() > 0.1 else Vector2(0, -1)
	_tilt = Basis.IDENTITY
	main.player.mount(wheels[0], int(wheels[1]))
	main.player.avatar.set_expression("content", 90.0)
	_place()


func roll_out(crossed := false) -> void:
	## On ressort en roulant par l'entrée, sans rien lâcher ; ou par la croix, et l'on se retrouve devant le parc.
	if playing == "":
		return
	var keep := Vector2(v.x, v.z).length() if ground else 1.5
	var at := _at * Vector3(p.x, 0, maxf(p.z, PORTE + 0.05) if not crossed else float(d.hz) + 0.7)
	var way := (_at.basis * (Vector3(_dir.x, 0, _dir.y) if not crossed else Vector3(0, 0, 1))).normalized()
	var fallen := down > 0.0
	var pay_ := _pay()
	_put_away()
	_out = true
	main.cam.yaw = _at.basis.get_euler().y
	main.cam.snap()
	main.player.avatar.stop_action()
	main.player.avatar.set_expression("neutre")
	var spot := Vector2(at.x, at.z)
	main.player.teleport(spot if not main.walk.blocked(spot, 0.15) else Vector2(main.walk.nearest_free(spot)), Vector2(way.x, way.z))
	if lent or fallen:
		main.player.dismount()
	elif not crossed:
		main.player._roll = minf(keep, 4.0)
	main._start_controls()
	main.wheels.refresh_button()
	main.refresh_action()
	if pay_ != "":
		main.hud.toast(pay_, Style.icon("skateboard"))
		main.save()


func _pay() -> String:
	## Ce que l'on vient de réussir, en une phrase, et les piécettes qui vont avec. « » s'il n'y a pas de quoi en parler.
	if not chain.is_empty():
		_cash()
	var n: int = done.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	if score < int(marks[0]):
		return ""
	var g := reward("skate", score, [])
	return "%d figure%s, %d points : +%d piécettes" % [n, "s" if n > 1 else "", score, g.piecettes]


func _put_away() -> void:
	running = false
	playing = ""
	down = 0.0
	if is_instance_valid(ui):
		if main.hud.take_back(ui.pad):
			ui.visible = false           # le doigt s'était posé sur cette manette : elle attend qu'il se lève
			ui.pad.empty.connect(ui.queue_free)
		else:
			ui.queue_free()
	ui = null
	_arch(true)
	main.cam.pilot = Callable()
	main.player.transform.basis = Basis.IDENTITY
	main.player.ride.stunt = []
	main.player.set_process(true)


func clear() -> void:
	if playing != "":
		_put_away()
		main.player.dismount()


func _place_park(r: Dictionary) -> void:
	_at = Transform3D(Basis(Vector3.UP, r.yaw), r.at + Vector3(0, float(d.y), 0))


func _arch(on: bool) -> void:
	## L'arche d'entrée se retire tant que l'on roule : rien ne passe devant les yeux.
	var a: Node3D = main.batiments.ready_node("skatepark").get("mobiles", {}).get("arche") if is_instance_valid(main.batiments.ready_node("skatepark").get("mobiles", {}).get("arche")) else null
	if is_instance_valid(a):
		a.visible = on


# --- rouler ------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	super(delta)
	if main != null:
		_lean_pals(delta)
	if playing != "" and Engine.get_process_frames() % 30 == 0 and main.batiments.ready_node("skatepark").is_empty():
		roll_out(true)                   # un ami vient de déplacer le parc


func _lean_pals(delta: float) -> void:
	## Les amis qui roulent ici suivent la pente, eux aussi.
	var l: Dictionary = main.share.pals()
	if l.is_empty() or main.inside:
		return
	var r := main.batiments.ready_node("skatepark")
	for f: Dictionary in l.values():
		var a: Ami = f.get("noeud") if is_instance_valid(f.get("noeud")) else null
		if not is_instance_valid(a) or a.ride.id not in ROULE:
			continue
		var want := Basis.IDENTITY
		if not r.is_empty():
			var to := Transform3D(Basis(Vector3.UP, r.yaw), r.at + Vector3(0, float(d.y), 0))
			var q := to.affine_inverse() * a.global_position
			if absf(q.x) < 5.4 and absf(q.z) < 3.4 and q.y < height(q.x, q.z) + 0.14:
				var turned := to.basis * Basis(Vector3.BACK, _slope(q)) * to.basis.inverse()
				want = (a.global_basis.orthonormalized().inverse() * turned * a.global_basis.orthonormalized()).orthonormalized()
		a.ride.plane = a.ride.plane.slerp(want, 1.0 - exp(-delta * 14.0)).orthonormalized() if not (want == Basis.IDENTITY and a.ride.plane.is_equal_approx(Basis.IDENTITY)) else Basis.IDENTITY


func _slope(q: Vector3) -> float:
	return clampf(atan((height(q.x + 0.02, q.z) - height(q.x - 0.02, q.z)) / 0.04), -1.35, 1.35)


func _camera(delta: float) -> Array:
	# de face, un peu au-dessus : on voit les deux rampes, et l'on suit le joueur de loin
	var o := Vector3(clampf(p.x, -4.0, 4.0) * 0.34, 5.6 + maxf(0.0, p.y - 1.6) * 0.30, 9.0)
	var a := Vector3(clampf(p.x, -4.5, 4.5) * 0.50, 0.75 + maxf(0.0, p.y - 1.2) * 0.45, -0.25)
	if _blend < 1.0:
		_blend = minf(1.0, _blend + delta * 1.7)
		var k := smoothstep(0.0, 1.0, _blend)
		return [_eye.lerp(_at * o, k), _aim.lerp(_at * a, k), lerpf(42.0, 47.0, k)]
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
		if k != "attrape":
			main.player.avatar.action_started.emit(k)      # les amis la voient aussi (voir Ami.gesture)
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
			main.player.mount(wheels[0], int(wheels[1]))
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
	if playing == "":
		return                               # on vient de ressortir du parc en roulant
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
	var slope := _slope(p)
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
	var nz := maxf(p.z + v.z * delta, -float(d.larg) - 0.35)
	if nz > PORTE:
		if want.y > 0.25:                # on ne ressort que si on le veut : le manche pousse vers l'entrée
			p.z = nz
			roll_out()
			return
		nz = PORTE
		v.z = minf(0.0, -v.z * 0.25)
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
	# la bosse : on y monte par les pentes ; par ses côtés, d'un petit saut
	var b: Array = d.box
	var was := height(p.x, p.z)
	var now := height(nx, nz)
	var bar: Array = d.rampe
	if (p.z - float(bar[2])) * (nz - float(bar[2])) <= 0.0 and absf(nx) < float(bar[1]) + 0.1 and absf(v.z) > 0.5:
		_leave(3.3)                      # la barre en travers : un petit saut passe par-dessus, elle n'arrête personne
		Son.play("saut", -9.0, 1.1)
		return
	if now > was + 0.16 and now < was + 0.62 and Vector2(v.x, v.z).length() > 1.1:
		_leave(3.5)                      # le côté de la bosse : on saute dessus
		Son.play("saut", -9.0, 1.1)
		return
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
	v.z += want.y * (1.6 if trick.is_empty() else 0.0) * delta      # pendant une figure, le manche dit laquelle, il ne pousse plus
	v.z -= v.z * 0.9 * delta
	var lip := float(d.x0) + float(d.long) - 0.05
	var back := p
	p += v * delta
	p.x = clampf(p.x, -lip, lip)
	p.z = clampf(p.z, -float(d.larg) + 0.05, float(d.larg) + 0.45)
	var r: Array = d.rampe
	if v.y < 0.0 and absf(p.z - float(r[2])) < 0.34 and p.x > float(r[0]) - 0.1 and p.x < float(r[1]) + 0.1 and p.y < float(r[3]) + 0.22 and p.y > float(r[3]) - 0.25 and absf(v.x) > 0.8:
		_on_rail()
		return
	var h := height(p.x, p.z)
	if v.y > 0.0 and p.y < h - 0.10:     # contre la bosse, on monte d'abord, on avance ensuite
		p.x = back.x
		p.z = back.z
		h = height(p.x, p.z)
	if p.y > h or v.y > 0.0 and p.y > h - 0.02:
		return
	p.y = h
	ground = true
	var steep := absf(p.x) > float(d.x0) + 0.5
	var fell: bool = not trick.is_empty() and float(trick.t) < float(FIGURES[trick.id].t) * 0.62
	if fell:
		_fall()
		return
	if not trick.is_empty():
		_land_trick()
	if steep:
		# la rampe rend presque tout l'élan : vers le haut si l'on arrivait de face, vers le bas si l'on retombait
		var a := _slope(p)
		var along := v.x * cos(a) + v.y * sin(a)
		v.x = signf(along) * clampf(lerpf(absf(along), Vector2(v.x, v.y).length(), 0.75), 1.4, 7.2) * cos(a)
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
	var m := mine("skate")
	if chain.size() > 1 and pts > int(m.get("chaine", 0)):
		if int(m.get("chaine", 0)) > 0:
			ui.big("Ton plus bel enchaînement !", Color("#a8f0d6"), 1.4)
			Son.play("bravo", -8.0)
		m["chaine"] = pts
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
