class_name Fouilles
extends Systeme
## Fouilles : chaque jour, la terre est grattée à quelques endroits. À la pelle, on y trouve des fossiles, des songes,
## des minerais. Le trou creusé reste ouvert jusqu'au lendemain, ou jusqu'à ce qu'on le rebouche.

const PER_DAY := 8
const WEIGHT := [48.0, 26.0, 11.0, 4.0]
const HEAP := Vector3(0.66, 0.0, 0.10)          ## le petit tas de terre, à côté du trou (voir tools/art/creuse.py)

var _marks := {}                     ## là où creuser : rang -> [nœud, interaction, obstacles, place]
var _holes := {}                     ## trous ouverts : de même
static var _flat: ArrayMesh
static var _mats := {}


func clear() -> void:
	for k: int in _marks.keys():
		_forget(_marks, k)
	for k: int in _holes.keys():
		_forget(_holes, k)


func load_world() -> void:
	clear()
	if Jeu.guest():
		for k: String in Jeu.visite.get("fentes", {}):
			set_crack(int(k), Jeu.visite.fentes[k])
		return
	if not Jeu.open("fouilles") or Jeu.in_town() or Nuages.here():        # ni pavés de la ville, ni coton : rien à y creuser
		return                           # on ne creuse pas dans les rues
	for d: Array in spots(Clock.tour):
		if not Jeu.monde.pris.get("fouilles", []).has(d[0]):
			_put(d[0], d[1])
	for k: String in Jeu.monde.pris.get("trous", {}):
		var t: Array = Jeu.monde.pris.trous[k]
		_open(int(k), Vector2(t[0], t[1]))


func renew(_quiet := false) -> void:
	var before := (_marks.values() + _holes.values()).map(func(m: Array) -> Vector2: return m[3])
	load_world()
	for p: Vector2 in before + (_marks.values() + _holes.values()).map(func(m: Array) -> Vector2: return m[3]):
		main.world.refresh_grass(p, 0.6)


func cracks() -> Dictionary:
	## Endroits à creuser et trous ouverts, pour les amis : numéro -> place, suivie de 1 pour un trou.
	var out := {}
	for k: int in _marks:
		var p: Vector2 = _marks[k][3]
		out[str(k)] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]
	for k: int in _holes:
		var p: Vector2 = _holes[k][3]
		out[str(k)] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01), 1]
	return out


func closed(k: String) -> Array:
	## Place d'un endroit pas encore creusé ; vide sinon.
	var c: Array = cracks().get(k, [])
	return c if c.size() == 2 else []


func dig_out(k: int) -> void:
	## La terre grattée devient un vrai trou, chez nous comme pour les amis.
	if not _marks.has(k):
		return
	var p: Vector2 = _marks[k][3]
	if not Jeu.guest():
		Jeu.monde.pris.get_or_add("trous", {})[str(k)] = [snappedf(p.x, 0.01), snappedf(p.y, 0.01)]
	set_crack(k, [p.x, p.y, 1])


func set_crack(k: int, v: Variant) -> void:
	## Un endroit à creuser apparaît, devient un trou, ou disparaît.
	_forget(_marks, k)
	_forget(_holes, k)
	if v is Array and v.size() == 2:
		_put(k, Vector2(v[0], v[1]))
	elif v is Array and v.size() == 3:
		_open(k, Vector2(v[0], v[1]))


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
		if main.walk.blocked(p, 1.0) or main.batiments.covers(p.x, p.y, 1.0) or main.garden.covers(p.x, p.y) or main.walk.floor_at(p.x, p.y) > -100.0:
			continue
		var ok := true
		for z_ in main.reserved_spots():
			ok = ok and p.distance_to(z_[0]) > float(z_[1]) + 0.3
		for o in out:
			ok = ok and p.distance_to(o[1]) > 7.0
		if ok:
			out.append([out.size(), p])
	return out


func covers(x: float, z: float) -> bool:
	## Terre à nu : l'herbe n'y pousse pas.
	for all: Dictionary in [_marks, _holes]:
		for k: int in all:
			var p: Vector2 = all[k][3]
			if Vector2(x, z).distance_squared_to(p) < 0.30:
				return true
	return false


func follow_ground(area: Rect2) -> void:
	## Le sol a été remodelé : ce qui dort dessous suit le mouvement, ou se décale là où l'on peut encore creuser.
	for k: int in _marks.keys():
		var p: Vector2 = _marks[k][3]
		if area.has_point(p):
			_forget(_marks, k)
			var q := _firm_near(p)
			if q != Vector2.INF:
				_put(k, q)
	for k: int in _holes.keys():
		var p: Vector2 = _holes[k][3]
		if not area.has_point(p):
			continue
		if _diggable(p):
			_open(k, p)
		else:
			_forget(_holes, k)
			if not Jeu.guest():
				Jeu.monde.pris.get("trous", {}).erase(str(k))


func _diggable(p: Vector2) -> bool:
	var D := main.world.data
	return D.zone(p.x, p.y) in [IslandData.Zone.HERBE, IslandData.Zone.SABLE] and D.height(p.x, p.y) > 0.35 and D.slope(p.x, p.y) < 0.4 and D.level(p.x, p.y) <= IslandData.SEC


func _firm_near(p: Vector2) -> Vector2:
	if _diggable(p):
		return p
	for r: float in [1.5, 3.0, 4.5, 6.0, 8.0]:
		for a in 12:
			var q := p + Vector2.from_angle(a * TAU / 12.0) * r
			if _diggable(q) and not main.walk.blocked(q, 0.8) and not main.batiments.covers(q.x, q.y, 1.0):
				return q
	return Vector2.INF


func _put(k: int, p: Vector2) -> void:
	## La terre a été grattée ici : un petit trou, des mottes autour. Quelque chose dort dessous.
	var mi := _lay("motte", k, p)
	mi.visibility_range_end = 40.0
	mi.add_child(_hollow(p, false))
	_marks[k] = [mi, main.inter.add(Interactable.make("fouille", main.world.ground_pos(p.x, p.y), 1.05, "Creuser", "pelle", {"n": k, "p": p}, 1)), [], p]


func _open(k: int, p: Vector2) -> void:
	## Le vrai trou, avec la terre posée à côté. Il reste ouvert jusqu'au lendemain, ou jusqu'à ce qu'on le rebouche.
	_forget(_holes, k)
	var mi := _lay("bord", k, p)
	mi.visibility_range_end = 40.0
	mi.add_child(_hollow(p, true))
	var it: Interactable = null
	if not Jeu.guest():
		it = main.inter.add(Interactable.make("trou", main.world.ground_pos(p.x, p.y), 1.0, "Reboucher", "pelle", {"n": k, "p": p}, -1))
	var heap := mi.to_global(HEAP)
	_holes[k] = [mi, it, [main.walk.add_circle(p.x, p.y, 0.30), main.walk.add_circle(heap.x, heap.z, 0.16)], p]
	main.walk.rebuild_area(p, 1.2)


func _forget(from: Dictionary, k: int) -> void:
	## Retire une marque ou un trou, son bouton et ses obstacles.
	if not from.has(k):
		return
	var h: Array = from[k]
	from.erase(k)
	h[0].queue_free()
	if h[1]:
		main.inter.remove(h[1])
	for s: int in h[2]:
		main.walk.remove_shape(s)
	if not h[2].is_empty():
		main.walk.rebuild_area(h[3], 1.2)


func _sandy(p: Vector2) -> bool:
	return main.world.data.zone(p.x, p.y) == IslandData.Zone.SABLE


func _lay(mesh: String, k: int, p: Vector2) -> MeshInstance3D:
	## Pose un modèle sur le sol, penché comme lui.
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh("creuse", mesh)
	mi.material_override = _soil(_sandy(p))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | 2
	var n := main.world.data.normal(p.x, p.y)
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, float(hash(k) % 6)), main.world.ground_pos(p.x, p.y) + n * 0.014)
	main.world.add_child(mi)
	return mi


func _hollow(p: Vector2, deep: bool) -> MeshInstance3D:
	## Le creux : un disque plat dont la matière calcule la profondeur.
	var hole := MeshInstance3D.new()
	hole.mesh = _disc()
	hole.scale = Vector3.ONE * (1.0 if deep else 0.42)
	hole.material_override = _hole_mat(_sandy(p), deep)
	hole.position.y = 0.012
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hole.layers = 1 | 2
	hole.visibility_range_end = 34.0
	return hole


static func _soil(sand: bool) -> ShaderMaterial:
	return _mat("res://shaders/creuse.gdshader", {"sable": float(sand)})


static func _hole_mat(sand: bool, deep: bool) -> ShaderMaterial:
	return _mat("res://shaders/trou.gdshader", {"sable": float(sand), "creux": 0.34 if deep else 0.42})


static func _mat(file: String, values: Dictionary) -> ShaderMaterial:
	var key := file + str(values)
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(file)
		for v: String in values:
			m.set_shader_parameter(v, values[v])
		_mats[key] = m
	return _mats[key]


static func _disc() -> ArrayMesh:
	## Disque plat, caché sous le bourrelet de terre.
	if _flat:
		return _flat
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 24:
		for q: Vector2 in [Vector2.ZERO, Vector2.from_angle(k * TAU / 24.0), Vector2.from_angle((k + 1) * TAU / 24.0)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q.x, 0.0, q.y) * 0.365)
	_flat = st.commit()
	return _flat


static func treasure(rng: RandomNumberGenerator, known: Dictionary) -> Array:
	## Ce qui dort sous la terre : [genre, identifiant, quantité]. Les fossiles encore inconnus sortent plus souvent.
	var r := rng.randf()
	if r < 0.45:
		var list := []
		for id: String in Db.items:
			if Db.items[id].type == "fossile":
				list.append([id, WEIGHT[int(Db.items[id].rarete)] * (1.0 if known.has(id) else 1.9)])
		return ["objet", Peche.pick(rng, list), 1]
	if r < 0.60:
		return ["songes", "", 20 * rng.randi_range(4, 11)]
	if r < 0.96:
		var what: String = Pickups.draw(rng, [["argile", 38], ["minerai", 34], ["caillou", 18], ["cristal", 10]])
		return ["objet", what, 1 if what == "cristal" else rng.randi_range(2, 4)]
	return ["objet", "poussiere_etoile", 1]


func act(i: Interactable) -> bool:
	if i.kind == "trou":
		_refill(i)
		return true
	if i.kind != "fouille":
		return false
	if not Jeu.has_tool("pelle"):
		Son.play("refus", -8.0)
		main.hud.toast("Quelque chose dort là-dessous. Il faudrait une pelle.", Db.icon("pelle"))
		return true
	_dig(i)
	return true


func _refill(i: Interactable) -> void:
	## Deux coups de pelle, et l'herbe n'en saura rien.
	if not Jeu.has_tool("pelle"):
		Son.play("refus", -8.0)
		return
	main._busy = true
	var pl := main.player
	pl.locked = true
	pl.avatar.hold_tool("pelle")
	pl.avatar.play_action("dig")
	await main._wait(0.45)
	Son.play("creuser", -5.0, 0.86)
	main.fx.burst("terre", i.pos + Vector3(0, 0.1, 0), 10)
	var n := int(i.data.n)
	Jeu.monde.pris.get("trous", {}).erase(str(n))
	_forget(_holes, n)
	main.world.refresh_grass(Vector2(i.pos.x, i.pos.z), 0.6)
	await main._wait(0.45)
	pl.avatar.hold_tool("")
	main.refresh_action()
	main._free()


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
		if k == 1:
			dig_out(int(i.data.n))
		await main._wait(0.48)
	pl.avatar.hold_tool("")
	Jeu.wear("pelle")
	var n := int(i.data.n)
	if not Jeu.monde.pris.get_or_add("fouilles", []).has(n):
		Jeu.monde.pris.fouilles.append(n)
	Jeu.stat("fouilles")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|%d|tresor" % [int(Jeu.monde.graine), Clock.tour, n])
	var t := treasure(rng, Jeu.state.collection)
	Jeu.stat("trous")
	if t[0] == "songes":
		main.fx.burst("etoile", i.pos + Vector3(0, 0.3, 0), 14)
		Son.play("songes", -3.0)
		Jeu.earn(int(t[2]))
		main.news.push("Un petit trésor !", Style.icon("songe"), [[null, "%d piécettes enfouies par une pie prévoyante" % int(t[2])]], Style.SOLEIL)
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
