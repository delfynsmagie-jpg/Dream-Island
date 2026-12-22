class_name Terrain
extends Node3D
## Sol modifiable : chemins peints, relief retouché et ponts posés par le joueur.
## Les données tiennent dans la partie : « i,j » -> style de chemin, « i,j » -> centimètres ajoutés au relief.

signal reshaped(center: Vector2, radius: float)

const TILE := 16                     ## côté d'une tuile de sol retouchée, en mètres
const SLAB := 32.0                   ## côté d'une dalle d'origine
const MAX_UP := 3.0
const MAX_DOWN := 1.6
const MAX_STEP := 0.42               ## écart de hauteur permis entre deux points voisins (0,5 m)
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const FLOOR := 0.42                  ## on ne creuse jamais jusqu'à la mer
const ERASER := 15                   ## style « herbe » : efface aussi les chemins d'origine
const STYLES := [
	{"nom": "Terre battue", "son": "terre", "niv": 3}, {"nom": "Pavés ronds", "son": "pierre", "niv": 3},
	{"nom": "Briques", "son": "pierre", "niv": 5}, {"nom": "Planches", "son": "bois", "niv": 4},
	{"nom": "Dalles étoilées", "son": "pierre", "niv": 14}, {"nom": "Sable fin", "son": "sable", "niv": 6},
	{"nom": "Mosaïque", "son": "pierre", "niv": 12}, {"nom": "Gravier", "son": "terre", "niv": 8},
]
const PONTS := {"pont_bois": {"nom": "Pont de bois", "prix": 400, "mat": {"bois": 12}, "niv": 10}, "pont_pierre": {"nom": "Pont de pierre", "prix": 700, "mat": {"caillou": 24}, "niv": 11}, "pont_lune": {"nom": "Pont de lune", "prix": 1200, "mat": {"bois": 10, "cristal": 2}, "niv": 16}}

var world: IslandWorld
var walk: WalkMap
var data: IslandData
var lights: Lumieres
var bridges := {}

var _base: PackedFloat32Array
var _zones: PackedByteArray
var _ao: PackedByteArray
var _img: Image
var _tex: ImageTexture
var _tiles := {}                     ## tuile -> MeshInstance3D
var _slabs := {}                     ## dalle -> vrai si remplacée par des tuiles
var _paint_dirty := false


func setup(w: IslandWorld, wm: WalkMap, l: Lumieres) -> void:
	world = w
	walk = wm
	data = w.data
	lights = l
	_base = data.heights.duplicate()
	_zones = data.zones.duplicate()
	_ao = FileAccess.get_file_as_bytes("res://data/ile_ao.bin")
	_img = Image.create(data.n, data.n, false, Image.FORMAT_RG8)
	_tex = ImageTexture.create_from_image(_img)
	world.sol_mat.set_shader_parameter("chemins", _tex)
	world.sol_mat.set_shader_parameter("motifs", load("res://assets/textures/chemins.png"))


func load_world() -> void:
	## Remet le sol d'origine puis applique les retouches de l'île affichée.
	data.heights = _base.duplicate()
	data.zones = _zones.duplicate()
	_img.fill(Color(0, 0, 0))
	for k in _tiles:
		_tiles[k].queue_free()
	_tiles.clear()
	for s in _slabs:
		_slab_node(s).visible = true
	_slabs.clear()
	for id in bridges.keys():
		_drop_bridge(id)
	for key in Jeu.monde.relief:
		data.heights[_index(key)] = _base[_index(key)] + float(Jeu.monde.relief[key]) * 0.01
	for key in Jeu.monde.chemins:
		_mark(_ij(key), int(Jeu.monde.chemins[key]))
	_flush()
	var touched := {}
	for key in Jeu.monde.relief:
		touched[_slab_of(_ij(key))] = true
	for s in touched:
		_replace_slab(s)
	for id in Jeu.monde.ponts:
		put_bridge(id)


# --- repères ------------------------------------------------------------------------------------------

func _ij(key: String) -> Vector2i:
	var p := key.split(",")
	return Vector2i(int(p[0]), int(p[1]))


func _index(key: String) -> int:
	var c := _ij(key)
	return c.y * data.n + c.x


func node_at(p: Vector2) -> Vector2i:
	return Vector2i(((p + Vector2(data.size, data.size) * 0.5) / data.step).round())


func pos_of(c: Vector2i) -> Vector2:
	return Vector2(c) * data.step - Vector2(data.size, data.size) * 0.5


func _slab_of(c: Vector2i) -> Vector2i:
	return Vector2i((Vector2(c) * data.step / SLAB).floor())


func _slab_node(s: Vector2i) -> Node3D:
	return world.get_node_or_null("Sol/dalle_%d_%d" % [s.x, s.y])


# --- chemins ------------------------------------------------------------------------------------------

func style_at(p: Vector2) -> int:
	## Style peint à cet endroit, -1 si rien n'a été peint.
	var c := node_at(p)
	return int(Jeu.monde.chemins.get("%d,%d" % [c.x, c.y], -1))


func paint(p: Vector2, style: int, radius: float) -> Dictionary:
	## Peint (ou efface, avec -1) un disque. Renvoie les anciennes valeurs changées : { « i,j » : style }.
	var before := {}
	var c := node_at(p)
	var r := ceili(radius / data.step) + 1
	for i in range(c.x - r, c.x + r + 1):
		for j in range(c.y - r, c.y + r + 1):
			var q := Vector2i(i, j)
			if i < 1 or j < 1 or i > data.n - 2 or j > data.n - 2 or pos_of(q).distance_to(p) > radius:
				continue
			var k := j * data.n + i
			if _zones[k] not in [IslandData.Zone.HERBE, IslandData.Zone.CHEMIN, IslandData.Zone.SABLE] or data.heights[k] < 0.2:
				continue
			var key := "%d,%d" % [i, j]
			var old := int(Jeu.monde.chemins.get(key, -1))
			# la gomme cache aussi les chemins d'origine sous l'herbe
			var want := style
			if style < 0 and _zones[k] == IslandData.Zone.CHEMIN:
				want = ERASER
			if old == want:
				continue
			before[key] = old
			set_cell(key, want)
	if not before.is_empty():
		_repaint(Rect2i(c - Vector2i(r + 1, r + 1), Vector2i(r * 2 + 3, r * 2 + 3)))
	return before


func set_cell(key: String, style: int) -> void:
	## Remet un point de chemin tel quel (annulation).
	if style < 0:
		Jeu.monde.chemins.erase(key)
	else:
		Jeu.monde.chemins[key] = style


func repaint_all() -> void:
	_img.fill(Color(0, 0, 0))
	data.zones = _zones.duplicate()
	for key in Jeu.monde.chemins:
		_mark(_ij(key), int(Jeu.monde.chemins[key]))
	_flush()


func _repaint(r: Rect2i) -> void:
	r = r.intersection(Rect2i(0, 0, data.n, data.n))
	_img.fill_rect(r, Color(0, 0, 0))
	for i in range(r.position.x, r.end.x):
		for j in range(r.position.y, r.end.y):
			data.zones[j * data.n + i] = _zones[j * data.n + i]
	# un point de marge : les styles débordent d'une case pour habiller le bord du tracé
	for i in range(r.position.x - 1, r.end.x + 1):
		for j in range(r.position.y - 1, r.end.y + 1):
			var key := "%d,%d" % [i, j]
			if Jeu.monde.chemins.has(key):
				_mark(Vector2i(i, j), int(Jeu.monde.chemins[key]))
	_paint_dirty = true


func _mark(c: Vector2i, style: int) -> void:
	var g := float(style + 1) * 8.0 / 255.0
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var q := c + Vector2i(dx, dy)
			if q.x < 0 or q.y < 0 or q.x >= data.n or q.y >= data.n:
				continue
			var old := _img.get_pixelv(q)
			if dx == 0 and dy == 0:
				_img.set_pixelv(q, Color(1.0, g, 0))
			elif old.r < 0.5:
				_img.set_pixelv(q, Color(0.0, g, 0))
	data.zones[c.y * data.n + c.x] = IslandData.Zone.CHEMIN if style != ERASER else IslandData.Zone.HERBE


func _flush() -> void:
	_tex.update(_img)
	world.sol_mat.set_shader_parameter("peint", 1.0 if not Jeu.monde.chemins.is_empty() else 0.0)
	_paint_dirty = false


func _process(_delta: float) -> void:
	if _paint_dirty:
		_flush()


# --- relief ---------------------------------------------------------------------------------------------

func brush(p: Vector2, mode: String, radius: float, strength: float, target := 0.0, blocked := Callable()) -> Dictionary:
	## Lève, creuse ou aplanit doucement un disque de terrain.
	## Renvoie les anciennes valeurs changées : { « i,j » : centimètres }.
	var before := {}
	var c := node_at(p)
	var r := ceili(radius / data.step) + 1
	var next := {}
	for i in range(c.x - r, c.x + r + 1):
		for j in range(c.y - r, c.y + r + 1):
			if i < 2 or j < 2 or i > data.n - 3 or j > data.n - 3:
				continue
			var q := pos_of(Vector2i(i, j))
			var d := q.distance_to(p) / radius
			var k := j * data.n + i
			if d >= 1.0 or not _soft(k) or (blocked.is_valid() and blocked.call(q)):
				continue
			var f := 1.0 - d * d * (3.0 - 2.0 * d)
			var h := data.heights[k]
			match mode:
				"lever":
					h += strength * f
				"creuser":
					h -= strength * f
				"aplanir":
					h = lerpf(h, target, clampf(strength * 2.6 * f, 0.0, 1.0))
			next[Vector2i(i, j)] = clampf(h, maxf(_base[k] - MAX_DOWN, minf(FLOOR, data.heights[k])), _base[k] + MAX_UP)
	# pente limitée : un point qui monte ne dépasse pas ses voisins de plus d'une marche, un point qui
	# descend non plus ; aucun ne revient en deçà de sa hauteur actuelle, une pente naturelle ne bouge donc pas
	for pass_ in 6:
		var moved := false
		for q: Vector2i in next:
			var now := data.heights[q.y * data.n + q.x]
			var h: float = next[q]
			for o in SIDES:
				var nb: Vector2i = q + o
				var hn: float = next.get(nb, data.heights[nb.y * data.n + nb.x])
				if h > now:
					h = maxf(now, minf(h, hn + MAX_STEP * o.length()))
				elif h < now:
					h = minf(now, maxf(h, hn - MAX_STEP * o.length()))
			if h != next[q]:
				next[q] = h
				moved = true
		if not moved:
			break
	for q in next:
		var k: int = q.y * data.n + q.x
		if absf(next[q] - data.heights[k]) < 0.004:
			continue
		var key := "%d,%d" % [q.x, q.y]
		before[key] = int(Jeu.monde.relief.get(key, 0))
		set_height(key, roundi((float(next[q]) - _base[k]) * 100.0))
	if not before.is_empty():
		_refresh_ground(c, r)
	return before


func _soft(k: int) -> bool:
	return _zones[k] in [IslandData.Zone.HERBE, IslandData.Zone.CHEMIN, IslandData.Zone.SABLE] and _base[k] > 0.5


func set_height(key: String, cm: int) -> void:
	if cm == 0:
		Jeu.monde.relief.erase(key)
	else:
		Jeu.monde.relief[key] = cm
	data.heights[_index(key)] = _base[_index(key)] + cm * 0.01


func refresh_keys(keys: Array) -> void:
	## Redessine le sol autour de points remis à leur place (annulation).
	if keys.is_empty():
		return
	var lo := Vector2i(9999, 9999)
	var hi := Vector2i(-1, -1)
	for k in keys:
		lo = lo.min(_ij(k))
		hi = hi.max(_ij(k))
	_refresh_ground((lo + hi) / 2, maxi(hi.x - lo.x, hi.y - lo.y) / 2 + 2)


func _refresh_ground(c: Vector2i, r: int) -> void:
	var fresh := {}
	for i in [c.x - r - 1, c.x, c.x + r + 1]:
		for j in [c.y - r - 1, c.y, c.y + r + 1]:
			var s := _slab_of(Vector2i(i, j))
			if not _slabs.has(s) and _slab_node(s):
				_replace_slab(s)
				fresh[s] = true
	var a := Vector2i((Vector2(c - Vector2i(r + 2, r + 2)) * data.step / TILE).floor())
	var b := Vector2i((Vector2(c + Vector2i(r + 2, r + 2)) * data.step / TILE).floor())
	for i in range(a.x, b.x + 1):
		for j in range(a.y, b.y + 1):
			var t := Vector2i(i, j)
			if _tiles.has(t) and not fresh.has(Vector2i((Vector2(t) * TILE / SLAB).floor())):
				_build_tile(t)
	reshaped.emit(pos_of(c), r * data.step)


func _replace_slab(s: Vector2i) -> void:
	## La dalle d'origine, simplifiée, laisse la place à quatre tuiles régulières.
	var n := _slab_node(s)
	if n == null:
		return
	n.visible = false
	_slabs[s] = true
	for i in 2:
		for j in 2:
			_build_tile(Vector2i(s.x * 2 + i, s.y * 2 + j))


func _build_tile(t: Vector2i) -> void:
	var per := int(TILE / data.step)
	var o := t * per
	# précision fine seulement là où le relief a changé
	var fine := false
	for i in range(o.x - 1, o.x + per + 2):
		for j in range(o.y - 1, o.y + per + 2):
			var k := clampi(j, 0, data.n - 1) * data.n + clampi(i, 0, data.n - 1)
			if data.heights[k] != _base[k]:
				fine = true
				break
		if fine:
			break
	var st := 1 if fine else 2
	var m := per / st + 1 + 4            # deux rangs de marge de chaque côté, le dernier plonge
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	verts.resize(m * m)
	norms.resize(m * m)
	uvs.resize(m * m)
	cols.resize(m * m)
	var hs := data.heights
	var n := data.n
	for a in m:
		for b in m:
			var i := clampi(o.x + (clampi(a - 2, -1, m - 4)) * st, 1, n - 2)
			var j := clampi(o.y + (clampi(b - 2, -1, m - 4)) * st, 1, n - 2)
			var k := j * n + i
			var h := hs[k]
			var skirt := a == 0 or b == 0 or a == m - 1 or b == m - 1
			var q := b * m + a
			var x := i * data.step - data.size * 0.5
			var z := j * data.step - data.size * 0.5
			verts[q] = Vector3(x, h - (0.5 if skirt else 0.0), z)
			norms[q] = Vector3(hs[k - 1] - hs[k + 1], 2.0 * data.step, hs[k - n] - hs[k + n]).normalized()
			uvs[q] = Vector2(x / data.size + 0.5, z / data.size + 0.5)
			cols[q] = Color(1, 1, 1, _ao[k] / 255.0)
	var idx := PackedInt32Array()
	idx.resize((m - 1) * (m - 1) * 6)
	var w := 0
	for a in m - 1:
		for b in m - 1:
			var q := b * m + a
			for v in [q, q + 1, q + m, q + 1, q + m + 1, q + m]:
				idx[w] = v
				w += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi: MeshInstance3D = _tiles.get(t)
	if mi == null:
		mi = MeshInstance3D.new()
		mi.material_override = world.sol_mat
		mi.layers = 1 | 2
		add_child(mi)
		_tiles[t] = mi
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mesh.get_aabb().size.y > 1.6 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func tile_count() -> int:
	return _tiles.size()


# --- ponts ------------------------------------------------------------------------------------------------

func find_crossing(p: Vector2, r_deg: float) -> Dictionary:
	## Cherche les deux berges de part et d'autre d'un point d'eau, dans la direction demandée.
	var yaw := deg_to_rad(r_deg)
	var d := Vector2(cos(yaw), -sin(yaw))
	if data.zone(p.x, p.y) != IslandData.Zone.EAU and data.zone(p.x, p.y) != IslandData.Zone.BERGE:
		return {"non": "Pose-le au-dessus de la rivière"}
	var ends := []
	for s: float in [-1.0, 1.0]:
		var found := Vector2.INF
		var t := 0.0
		while t < 5.2:
			t += 0.15
			var q := p + d * s * t
			if data.zone(q.x, q.y) not in [IslandData.Zone.EAU, IslandData.Zone.BERGE] and data.is_ground(q.x, q.y):
				found = q + d * s * 0.45
				break
		if found == Vector2.INF:
			return {"non": "La rive est trop loin ou trop raide"}
		ends.append(found)
	var a: Vector2 = ends[0]
	var b: Vector2 = ends[1]
	var ya := data.height(a.x, a.y)
	var yb := data.height(b.x, b.y)
	var l := a.distance_to(b)
	if l < 3.0 or l > 8.6:
		return {"non": "La rivière est trop large ici"}
	if absf(ya - yb) > 0.45 or minf(ya, yb) < 0.25:
		return {"non": "Les deux rives ne sont pas à la même hauteur"}
	var c := (a + b) * 0.5
	var g: Dictionary = data.layout.pont
	if c.distance_to(Vector2(g.x, g.z)) < 5.0:
		return {"non": "Il y a déjà un pont tout près"}
	for id in Jeu.monde.ponts:
		if Vector2(Jeu.monde.ponts[id].x, Jeu.monde.ponts[id].z).distance_to(c) < 3.6:
			return {"non": "Il y a déjà un pont tout près"}
	for e in ends:
		if walk.hit(e, Vector2(0.7, 0.7), yaw) != WalkMap.NONE:
			return {"non": "Quelque chose gêne sur la rive"}
	return {"x": snappedf(c.x, 0.01), "z": snappedf(c.y, 0.01), "r": r_deg, "l": snappedf(l, 0.01), "y": snappedf(maxf(ya, yb) + 0.06, 0.01)}


static func arch(x: float, l: float) -> float:
	return 0.38 * (1.0 - pow(2.0 * x / l, 2.0))


func bridge_transform(o: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(o.r)).scaled_local(Vector3(float(o.l) / 6.0, 1, 1)), Vector3(o.x, o.y, o.z))


func put_bridge(id: String) -> void:
	var o: Dictionary = Jeu.monde.ponts[id]
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh("terrain", o.s)
	mi.material_override = world.objet_mat
	mi.transform = bridge_transform(o)
	mi.layers = 1 | 2
	add_child(mi)
	var yaw := deg_to_rad(o.r)
	var l := float(o.l)
	var y := float(o.y)
	var r := {"node": mi, "shapes": [], "floor": walk.add_floor(o.x, o.z, l * 0.5 + 0.30, 0.80, yaw, func(x: float, _z: float) -> float: return y + maxf(arch(x, l), -0.10))}
	for s in [-1, 1]:
		var q: Vector2 = Batiments.local2(Vector2(o.x, o.z), yaw, 0.0, 0.93 * s)
		r.shapes.append(walk.add_box(q.x, q.y, l * 0.46, 0.07, yaw))
	if o.s == "pont_lune" and lights:
		lights.put("pont" + id, Vector3(o.x, y + 1.3, o.z), Color("#ffe0b0"), 1.2, 5.0)
	bridges[id] = r


func _drop_bridge(id: String) -> void:
	var r: Dictionary = bridges.get(id, {})
	if r.is_empty():
		return
	for s in r.shapes:
		walk.remove_shape(s)
	walk.remove_floor(r.floor)
	lights.drop("pont" + id)
	r.node.queue_free()
	bridges.erase(id)


func clear_bridges() -> void:
	for id in bridges.keys():
		_drop_bridge(id)


func remove_bridge(id: String) -> void:
	_drop_bridge(id)
	Jeu.monde.ponts.erase(id)
