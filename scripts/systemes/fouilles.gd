class_name Fouilles
extends Systeme
## Fouilles : chaque jour, quelques fentes en étoile s'ouvrent dans le sol. À la pelle, on y trouve des fossiles,
## des songes, des minerais, parfois une recette ou une bouteille.

const PER_DAY := 4
const WEIGHT := [48.0, 26.0, 11.0, 4.0]

var _marks := {}                     ## rang -> [nœud, interaction]
static var _star: ArrayMesh


func clear() -> void:
	for k in _marks:
		_marks[k][0].queue_free()
		main.inter.remove(_marks[k][1])
	_marks.clear()


func load_world() -> void:
	clear()
	if Jeu.guest():
		for k: String in Jeu.visite.get("fentes", {}):
			_put(int(k), Vector2(Jeu.visite.fentes[k][0], Jeu.visite.fentes[k][1]))
		return
	if not Jeu.open("fouilles"):
		return
	for d: Array in spots(Clock.day):
		if not Jeu.monde.pris.get("fouilles", []).has(d[0]):
			_put(d[0], d[1])


func new_day() -> void:
	load_world()


func cracks() -> Dictionary:
	## Fentes encore fermées, pour les amis : numéro -> place.
	var out := {}
	for k: int in _marks:
		var p: Vector2 = _marks[k][1].data.p
		out[str(k)] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]
	return out


func set_crack(k: int, v: Variant) -> void:
	## Chez un ami : une fente apparaît, ou quelqu'un vient de la creuser.
	if _marks.has(k):
		_marks[k][0].queue_free()
		main.inter.remove(_marks[k][1])
		_marks.erase(k)
	if v is Array and v.size() == 2:
		_put(k, Vector2(v[0], v[1]))


func _setup() -> void:
	Jeu.level_up.connect(func(l: int) -> void:
		if l == int(Db.cles.fouilles):
			load_world())


func spots(day: int) -> Array:
	## Emplacements du jour, tirés de la graine : [[rang, position], …].
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|fouilles" % [int(Jeu.monde.graine), day])
	var D := main.world.data
	var out := []
	for t in 400:
		if out.size() >= PER_DAY:
			break
		var p := Vector2(rng.randf_range(-38, 38), rng.randf_range(-36, 34))
		if D.zone(p.x, p.y) not in [IslandData.Zone.HERBE, IslandData.Zone.SABLE] or D.height(p.x, p.y) < 0.35 or D.slope(p.x, p.y) > 0.4:
			continue
		if main.walk.blocked(p, 0.45) or main.batiments.covers(p.x, p.y, 1.0) or main.garden.covers(p.x, p.y) or main.walk.floor_at(p.x, p.y) > -100.0:
			continue
		var ok := true
		for z_ in main.reserved_spots():
			ok = ok and p.distance_to(z_[0]) > float(z_[1]) + 0.3
		for o in out:
			ok = ok and p.distance_to(o[1]) > 9.0
		if ok:
			out.append([out.size(), p])
	return out


func _put(k: int, p: Vector2) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = star_mesh()
	mi.material_override = main.world.objet_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := main.world.data.normal(p.x, p.y)
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, hash(k) % 6), main.world.ground_pos(p.x, p.y) + n * 0.02)
	mi.visibility_range_end = 40.0
	main.world.add_child(mi)
	_marks[k] = [mi, main.inter.add(Interactable.make("fouille", main.world.ground_pos(p.x, p.y), 1.05, "Creuser", "pelle", {"n": k, "p": p}, 1))]


static func star_mesh() -> ArrayMesh:
	## Petite bosse de terre fendue en étoile : cinq lézardes sombres qui rayonnent.
	if _star:
		return _star
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := func(r: float) -> float: return 0.085 * (1.0 - pow(r / 0.46, 2.0))
	var put := func(p: Vector2, up: float, col: Color) -> void:
		var r := p.length()
		st.set_normal(Vector3(p.x * 0.8, 1.0, p.y * 0.8).normalized())
		st.set_color(col)
		st.add_vertex(Vector3(p.x, h.call(r) + up, p.y))
	var earth := Color(0.60, 0.44, 0.31, 1.0)
	var rim := Color(0.52, 0.47, 0.28, 0.8)
	var rings := [0.0, 0.16, 0.31, 0.46]
	for i in 3:
		for k in 20:
			var a0 := k * TAU / 20.0
			var a1 := (k + 1) * TAU / 20.0
			var ca: Color = earth if i < 2 else earth
			var cb: Color = earth if i < 1 else (earth.lerp(rim, 0.5) if i == 1 else rim)
			var q := [Vector2(sin(a0), cos(a0)) * rings[i], Vector2(sin(a1), cos(a1)) * rings[i], Vector2(sin(a0), cos(a0)) * rings[i + 1], Vector2(sin(a1), cos(a1)) * rings[i + 1]]
			for n in ([0, 3, 2] if i == 0 else [0, 3, 2, 0, 1, 3]):
				put.call(q[n], 0.0, ca if n < 2 else cb)
	var dark := Color(0.17, 0.11, 0.14, 1.0)
	for k in 5:
		var a := k * TAU / 5.0
		var d := Vector2(sin(a), cos(a))
		var s := Vector2(d.y, -d.x)
		# lézarde en deux temps : large au centre, fine au bout
		var pts := [Vector2.ZERO, d * 0.13 + s * 0.060, d * 0.13 - s * 0.060, d * 0.25 + s * 0.030, d * 0.25 - s * 0.022, d * 0.375 + s * 0.02]
		for t in [[0, 1, 2], [1, 4, 2], [1, 3, 4], [3, 5, 4]]:
			for n in t:
				put.call(pts[n], 0.010, dark)
	_star = st.commit()
	return _star


static func treasure(rng: RandomNumberGenerator, known: Dictionary) -> Array:
	## Ce que cache une fente : [genre, identifiant, quantité]. Les fossiles encore inconnus sortent plus souvent.
	var r := rng.randf()
	if r < 0.72:
		var list := []
		for id: String in Db.items:
			if Db.items[id].type == "fossile":
				list.append([id, WEIGHT[int(Db.items[id].rarete)] * (1.0 if known.has(id) else 1.9)])
		return ["objet", Peche.pick(rng, list), 1]
	if r < 0.84:
		return ["songes", "", 20 * rng.randi_range(4, 11)]
	if r < 0.95:
		return ["objet", ["minerai", "cristal", "argile"][rng.randi_range(0, 2)], rng.randi_range(1, 3)]
	return ["objet", "poussiere_etoile", 1]


func act(i: Interactable) -> bool:
	if i.kind != "fouille":
		return false
	if not Jeu.has_tool("pelle"):
		Son.play("refus", -8.0)
		main.hud.toast("Quelque chose dort là-dessous. Il faudrait une pelle.", Db.icon("pelle"))
		return true
	_dig(i)
	return true


func _dig(i: Interactable) -> void:
	main._busy = true
	var pl := main.player
	pl.locked = true
	if await main.share.claim("fouilles", str(int(i.data.n))) <= 0:
		main._free()
		return
	pl.avatar.hold_tool("pelle")
	for k in 2:
		pl.avatar.play_action("dig")
		await main._wait(0.42)
		Son.play("creuser", -3.0, 0.95 + 0.1 * k)
		Settings.vibrate(30)
		main.fx.burst("terre", i.pos + Vector3(0, 0.1, 0), 12)
		await main._wait(0.48)
	pl.avatar.hold_tool("")
	var n := int(i.data.n)
	if not Jeu.monde.pris.get_or_add("fouilles", []).has(n):
		Jeu.monde.pris.fouilles.append(n)
	Jeu.stat("fouilles")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|%d|tresor" % [int(Jeu.monde.graine), Clock.day, n])
	var t := treasure(rng, Jeu.state.collection)
	set_crack(n, null)
	main.inter.remove(i)
	Jeu.stat("trous")
	if t[0] == "songes":
		main.fx.burst("etoile", i.pos + Vector3(0, 0.3, 0), 14)
		Son.play("songes", -3.0)
		Jeu.earn(int(t[2]))
		main.news.push("Un petit trésor !", Style.icon("songe"), [[null, "%d songes enfouis par une pie prévoyante" % int(t[2])]], Style.SOLEIL)
		main.refresh_action()
		main._free()
		return
	var id: String = t[1]
	var fossil: bool = Db.items[id].type == "fossile"
	var first := Jeu.discover(id, 0.0, int(t[2]))
	if fossil:
		Jeu.stat("fossiles")
		Jeu.gain(5 + int(Db.items[id].rarete) * 5 + (12 if first else 0))
	else:
		Jeu.gain(3)
	main.mode = Main.Mode.CINEMATIQUE
	main.hud.set_visible_hud(false)
	await main.celebrate(id, "×%d" % int(t[2]) if int(t[2]) > 1 else "", first and fossil, false)
	Jeu.add_item(id, int(t[2]), true)
	main.refresh_action()
	main._busy = false
	main._start_controls()


func menu(_who: String) -> Array:
	return []
