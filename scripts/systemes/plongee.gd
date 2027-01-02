class_name Plongee
extends Systeme
## Nager et plonger. Avec la combinaison de Boréal, on traverse rivières et lacs, on longe la côte, et l'on plonge là où
## l'eau fait des bulles. La tenue s'enfile toute seule en eau profonde, et l'on retrouve ses vêtements sur la rive.

const SUIT := "combinaison"
const PER_DAY := 16
## [objet, chances] : en mer, puis en eau douce
const SEA := [["algue", 30], ["coquillage_nacre", 14], ["oursin", 16], ["corail", 15], ["etoile_de_mer", 10], ["perle_mer", 5], ["bouteille", 4], ["cristal", 6]]
const FRESH := [["algue", 26], ["argile", 20], ["caillou", 12], ["minerai", 18], ["cristal", 10], ["bois_flotte", 10], ["perle_mer", 4]]

var _spots := {}                     ## rang -> [interaction, position, prochain bouillon, bulles]
var _ball: SphereMesh
var _m := 0.0                        ## mètres nagés, pas encore comptés
var _dry := 0.0
var _told := false
var _bank: Interactable              ## « Sortir de l'eau », dès qu'une rive ou un ponton est à portée de bras
var _dry_spot := Vector2.INF
var _seek := 0.0


func _setup() -> void:
	main.player.water.connect(_on_water)
	main.player.fell.connect(func() -> void: main.fx.burst("poussiere", main.player.global_position + Vector3(0, 0.08, 0), 12))
	_ball = SphereMesh.new()
	_ball.radius = 0.5
	_ball.height = 1.0
	_ball.radial_segments = 14
	_ball.rings = 7
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.93, 0.99, 1.0, 0.72)
	m.rim_enabled = false
	_ball.material = m
	_bank = Interactable.make("berge", Vector3.ZERO, 1.0, "Sortir de l'eau", "fleche_h", {}, 0)
	_bank.enabled = false
	main.inter.add(_bank, true)


func clear() -> void:
	for k in _spots.keys():
		close(k)


func _froth(p: Vector3) -> Node3D:
	## Le bouillon qui signale une trouvaille : sept bulles qui gonflent et éclatent à tour de rôle.
	var n := Node3D.new()
	for k in 7:
		var b := MeshInstance3D.new()
		b.mesh = _ball
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visibility_range_end = 40.0
		var a := k * 2.4
		b.position = Vector3(cos(a), 0.0, sin(a)) * (0.08 + 0.055 * k)
		b.scale = Vector3.ONE * 0.001        # elle gonflera dans _process : sans cela, de loin, on voyait sept boules d'un mètre sur la mer
		n.add_child(b)
	main.fx.add_child(n)
	n.global_position = p
	return n


func load_world() -> void:
	clear()
	if Jeu.dream():
		return
	var got: Array = taken()
	var w := Jeu.monde
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|plongee" % [int(w.graine), Clock.tour])
	var places := []
	for t in 9000:
		if places.size() >= PER_DAY:
			break
		_try(main.walk, rng, places)
		if Souffle.due():
			await Souffle.wait()
			if not is_same(w, Jeu.monde):
				return                   # une autre île est arrivée entre-temps
	for s: Array in places:
		if got.has(int(s[0])):
			continue
		var p: Vector2 = s[1]
		var y := main.walk.water_y(p.x, p.y)
		var i := Interactable.make("plonge", Vector3(p.x, y, p.y), 1.35, "Plonger", "nager", {"n": s[0], "mer": s[2]}, 4)      # avant le bateau amarré juste à côté, qui garde son petit bouton
		_spots[s[0]] = [main.inter.add(i), Vector3(p.x, y, p.y), randf() * 2.0, _froth(Vector3(p.x, y, p.y))]


func world_ready() -> void:
	if _spots.is_empty():
		load_world()


func renew(_quiet := false) -> void:
	load_world()


static func taken() -> Array:
	## Bulles déjà fouillées aujourd'hui sur cette île, par qui que ce soit.
	return Jeu.monde.pris.get_or_add("plongee", [])


func closest(p: Vector2) -> Vector2:
	## Les bulles les plus proches, même quand on est encore sur la rive ; INF s'il n'y en a plus avant le prochain tour.
	var best := Vector2.INF
	for s: Array in _spots.values():
		var q := Vector2(s[1].x, s[1].z)
		if p.distance_to(q) < p.distance_to(best):
			best = q
	return best


func where(n: int) -> Vector2:
	## Place d'une bulle encore à prendre ; INF sinon.
	if not _spots.has(n):
		return Vector2.INF
	var p: Vector3 = _spots[n][1]
	return Vector2(p.x, p.z)


func close(n: int) -> void:
	if _spots.has(n):
		main.inter.remove(_spots[n][0])
		_spots[n][3].queue_free()
		_spots.erase(n)


static func spots(w: WalkMap, seed_: int, day: int) -> Array:
	## Endroits du jour : [[rang, position, en mer ?], …], tous accessibles à la nage depuis une rive.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|plongee" % [seed_, day])
	var out := []
	for t in 9000:
		if out.size() >= PER_DAY:
			break
		_try(w, rng, out)
	return out


static func _try(w: WalkMap, rng: RandomNumberGenerator, out: Array) -> void:
	## Un tirage : l'endroit est gardé s'il est en eau calme, libre, et accessible à la nage.
	var lim := w.data.size * 0.5 - 6.0
	var p := Vector2(rng.randf_range(-lim, lim), rng.randf_range(-lim, lim))
	var sea := w.data.level(p.x, p.y) <= IslandData.SEC
	if w.data.id() == "" and Large.islet_at(p, 13.0) != "":
		return                           # un îlot n'est pas une rive : on n'y va qu'en bateau
	if not w.by_shore(p.x, p.y) or w.depth(p.x, p.y) < (0.8 if sea else 0.34) or w.touches(p, 0.6) or w.floor_at(p.x, p.y) > -100.0 or not _still_water(w, p):
		return
	if sea and out.filter(func(s: Array) -> bool: return s[2]).size() >= PER_DAY - 5 or out.any(func(s: Array) -> bool: return (s[1] as Vector2).distance_to(p) < (9.0 if sea else 4.0)):
		return
	var near := false
	for a in 16:
		for r: float in [4.0, 8.0, 12.0]:
			var q := p + Vector2.from_angle(a * TAU / 16.0) * r
			if w.ground_ok(q.x, q.y) and w.swim_clear(q, p):
				near = true
				break
		if near:
			break
	if near:
		out.append([out.size(), p, sea])


static func _still_water(w: WalkMap, p: Vector2) -> bool:
	## Loin du bord d'une cascade : on ne plonge pas en équilibre au-dessus du vide.
	for a in 8:
		for r: float in [1.0, 2.0]:
			var q := p + Vector2.from_angle(a * TAU / 8.0) * r
			if not w.calm(q.x, q.y):
				return false
	return true


static func owned() -> bool:
	return Jeu.state.outfits.has(SUIT)


static func suit(look: Dictionary) -> Dictionary:
	## La même personne, en combinaison.
	var l := look.duplicate(true)
	l["top"] = look.top if look.get("top", []).size() == 2 and look.top[0] == SUIT else [SUIT, 0]
	for s: String in ["shoes", "hat", "bag", "neck", "glasses", "jewel"]:
		l[s] = []
	return l


func dressed() -> Dictionary:
	## Ce que l'on porte dans l'eau : la combinaison, et au large tout l'équipement que l'on possède.
	return Abysses.gear(Jeu.state.look) if main.sea.at_sea() else suit(Jeu.state.look)


func _on_water(entered: bool) -> void:
	var p := main.player.global_position
	main.fx.burst("eau", Vector3(p.x, main.walk.water_y(p.x, p.z) + 0.05, p.z), 14)
	Son.play("plouf", -6.0)
	if entered:
		main.player.avatar.hold_tool("")
		main.player.avatar.apply_look(dressed())
		_dry = 0.0
	else:
		_dry = 1.1
	main.fishing._place.enabled = false
	main.refresh_action()


func _process(delta: float) -> void:
	var pl := main.player
	if pl == null:
		return
	pl.can_swim = owned() and not main.inside
	if main.abyss.below():
		_dry = 0.0                       # au fond de la mer, c'est lui qui s'occupe de la tenue
		return
	if _dry > 0.0 and not pl.swimming:
		_dry -= delta
		if _dry <= 0.0:
			pl.avatar.apply_look(Jeu.state.look)
	if main.inside:
		return
	if pl.swimming:
		_m += pl.speed * delta
		if _m >= 2.0:
			_m -= 2.0
			Jeu.stat("nage", 2)
	var now := Time.get_ticks_msec() * 0.001
	var eye := main.cam.cam.global_position
	for k in _spots:
		var s: Array = _spots[k]
		if eye.distance_squared_to(s[1]) < 1700.0:      # d'où l'on regarde : en mode construction, la vue s'en va loin du personnage
			for j in 7:
				var b: MeshInstance3D = s[3].get_child(j)
				var t := fposmod(now * 0.75 + j * 0.37 + k * 0.11, 1.0)
				b.position.y = -0.06 + 0.16 * t
				b.scale = Vector3.ONE * (0.09 + 0.022 * (j % 3)) * (1.0 + 0.5 * t) * (1.0 - smoothstep(0.88, 1.0, t)) * smoothstep(0.0, 0.2, t) + Vector3.ONE * 0.001
		(s[0] as Interactable).enabled = pl.swimming
		s[2] -= delta
		if s[2] <= 0.0:
			s[2] = randf_range(0.5, 1.1)
			var far := pl.global_position.distance_to(s[1])
			if far < 34.0:
				main.fx.burst("bulle", s[1] + Vector3(randf_range(-0.25, 0.25), 0.02, randf_range(-0.25, 0.25)), 5)
			if far < 5.0 and not pl.can_swim and not _told and main.mode == Main.Mode.JEU:
				_told = true
				main.hud.toast("Des bulles… Avec une combinaison de Boréal, tu pourrais plonger", Style.icon("nager"))


func act(i: Interactable) -> bool:
	match i.kind:
		"plonge":
			_dive(i)
		"berge":
			climb()
		_:
			return false
	return true


# --- sortir de l'eau ---------------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_seek -= delta
	if _seek > 0.0:
		return
	_seek = 0.15
	var was := _bank.enabled
	_dry_spot = bank() if not main.inside and main.player.swimming and not main.player.locked else Vector2.INF
	_bank.enabled = _dry_spot != Vector2.INF
	if _bank.enabled:
		_bank.pos = main.player.global_position + Vector3(main.player.dir.x, 0, main.player.dir.y) * 0.4
	if was != _bank.enabled:
		main.refresh_action()


func bank(reach := 2.6) -> Vector2:
	## L'endroit au sec le plus proche où l'on peut se hisser d'ici : une rive, un quai, un ponton. De préférence devant soi. INF s'il n'y en a pas.
	var w := main.walk
	var p := main.player.pos2()
	if w == null or w.data == null:
		return Vector2.INF
	var y0 := w.water_y(p.x, p.y)
	var best := Vector2.INF
	var bs := 1e9
	for r: float in [0.8, 1.2, 1.6, 2.1, 2.6, 3.2]:
		if r > reach + 0.01:
			break
		for k in 16:
			var d := Vector2.from_angle(k * TAU / 16.0)
			var q := p + d * r
			var s := r + (1.0 - main.player.dir.dot(d)) * 0.5
			if s >= bs or w.blocked(q, 0.24):
				continue
			var deck := w.floor_at(q.x, q.y)
			var h := w.height(q.x, q.y)
			if h < y0 + 0.02 or h > y0 + 1.5 or deck < -100.0 and w.depth(q.x, q.y) > 0.05:
				continue
			bs = s
			best = q
	return best


func climb(q := Vector2.INF) -> void:
	## On se hisse au sec d'un petit bond.
	var pl := main.player
	if q == Vector2.INF:
		q = bank(3.2)
	if q == Vector2.INF or not pl.swimming or main._busy or pl.locked or main.inside:
		return
	main._busy = true
	pl.locked = true
	pl.stop_path()
	pl.face_toward(Vector3(q.x, 0, q.y))
	var from := pl.pos2()
	pl._wet(false)
	Son.play("saut", -5.0)
	await pl.hop(q, main.walk.height(q.x, q.y), 0.5, 0.44)
	pl.aloft = false
	pl.teleport(q, (q - from).normalized())
	Son.play("poser", -7.0)
	pl.locked = false
	main._busy = false
	_bank.enabled = false
	main.refresh_action()


func hop_out() -> void:
	## Le bouton de saut, dans l'eau : on remonte sur son bateau s'il est tout près, sinon sur la rive, sinon on nage vers le bateau.
	var S := main.sea
	var near: float = main.player.pos2().distance_to(S._hull()) if S._boat_i != null and S.owned() and not S.store().ou.is_empty() else INF
	var q := bank(3.2)
	if near < 3.2 or q == Vector2.INF and near < INF and S.at_sea():
		S.board()
	elif q != Vector2.INF:
		climb(q)
	else:
		main.fx.burst("eau", main.player.global_position + Vector3(0, 0.4, 0), 8)
		main.hud.hint("Nage vers le bord : le bouton te fera sortir de l'eau", 3.0)


func _dive(i: Interactable) -> void:
	var pl := main.player
	if not pl.swimming:
		return
	main._busy = true
	pl.locked = true
	pl.stop_path()
	if await main.share.claim("plongee", str(int(i.data.n))) <= 0:
		main._free()
		return
	pl.face_toward(i.pos)
	pl.diving = true
	pl.avatar.play_loop("swim", 0.15, 1.6)
	main.fx.burst("eau", i.pos, 16)
	Son.play("plouf", -3.0)
	var tw := create_tween()
	tw.tween_property(pl.avatar, "position:y", -0.95, 0.55).set_ease(Tween.EASE_IN)
	for k in 5:
		await main._wait(0.22)
		main.fx.burst("bulle", i.pos + Vector3(randf_range(-0.2, 0.2), 0.0, randf_range(-0.2, 0.2)), 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|%d|plonge" % [int(Jeu.monde.graine), Clock.tour, int(i.data.n)])
	var id := Pickups.draw(rng, SEA if i.data.mer else FRESH)
	var up := create_tween()
	up.tween_property(pl.avatar, "position:y", 0.0, 0.4).set_ease(Tween.EASE_OUT)
	await up.finished
	pl.diving = false
	main.fx.burst("eau", i.pos, 14)
	Son.play("plouf", -5.0, 1.15)
	if not taken().has(int(i.data.n)):
		taken().append(int(i.data.n))
	close(int(i.data.n))
	Jeu.discover(id, 0.0, 1)
	Jeu.add_item(id, 1)
	Jeu.stat("plongees")
	Jeu.gain(4)
	Son.play("quete" if id == "perle_mer" else "recolter", -4.0)
	main.refresh_action()
	await main._wait(0.2)
	main._free()
