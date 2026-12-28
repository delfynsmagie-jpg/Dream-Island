class_name EauDouce
extends Node3D
## Rivières, bassins et cascades, construits à partir du niveau d'eau de chaque point de l'île.
## La même règle sert à la rivière d'origine et à celles que le joueur creuse : là où le sol
## contient l'eau, une surface ; là où il se dérobe, une cascade qui épouse la falaise.

const TILE := 32                     ## points par tuile (16 m)
const DROP := 0.55                   ## dénivelé à partir duquel l'eau tombe
const SEC := IslandData.SEC
const SH_EAU := preload("res://shaders/eau_douce.gdshader")
const SH_CHUTE := preload("res://shaders/cascade.gdshader")
const AUTOUR: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

var data: IslandData
var mat: ShaderMaterial
var fall_mat: ShaderMaterial
var falls: Array[Dictionary] = []    ## cascades : {pied: Vector3, haut: Vector3, large: float, dir: Vector2}
var _tiles := {}
var _fall_nodes: Array[Node3D] = []


func setup(d: IslandData, waves: Texture2D) -> void:
	data = d
	mat = ShaderMaterial.new()
	mat.shader = SH_EAU
	mat.set_shader_parameter("vagues", waves)
	fall_mat = ShaderMaterial.new()
	fall_mat.shader = SH_CHUTE
	fall_mat.set_shader_parameter("vagues", waves)
	await rebuild()


func rebuild() -> void:
	## Tout refaire : au chargement ou après une annulation.
	for t in _tiles:
		_tiles[t].queue_free()
	_tiles.clear()
	await _find_falls()
	var seen := {}
	for k in data.water.size():
		if k & 4095 == 0 and Souffle.due():
			await Souffle.wait()
		if data.water[k] > SEC:
			var t := Vector2i(k % data.n, k / data.n) / TILE
			seen[t] = true
			# une surface déborde d'un point sur la tuile voisine
			if (k % data.n) % TILE == 0:
				seen[t - Vector2i(1, 0)] = true
			if (k / data.n) % TILE == 0:
				seen[t - Vector2i(0, 1)] = true
	for t: Vector2i in seen:
		_build_tile(t)
		if Souffle.due():
			await Souffle.wait()


func refresh(lo: Vector2i, hi: Vector2i, with_falls := true) -> void:
	## Refait les tuiles qui touchent un rectangle de points de grille.
	if with_falls:
		_find_falls()
	var m := 6
	for i in range(floori((lo.x - m) / float(TILE)), floori((hi.x + m) / float(TILE)) + 1):
		for j in range(floori((lo.y - m) / float(TILE)), floori((hi.y + m) / float(TILE)) + 1):
			_build_tile(Vector2i(i, j))


func _level(i: int, j: int) -> float:
	## Niveau de la surface en un point ; un point sec reprend celui de l'eau voisine si le sol la retient.
	if i < 0 or j < 0 or i >= data.n or j >= data.n:
		return SEC
	var k := j * data.n + i
	var w := data.water[k]
	if w > SEC:
		return w
	var h := data.heights[k]
	var best := SEC
	for o in AUTOUR:
		var a := i + o.x
		var b := j + o.y
		if a < 0 or b < 0 or a >= data.n or b >= data.n:
			continue
		var q := data.water[b * data.n + a]
		if q > SEC and h >= q - 0.04 and h < q + 2.5:
			best = maxf(best, q)
	return best


func _build_tile(t: Vector2i) -> void:
	var o := t * TILE
	var n := TILE + 1
	var lv := PackedFloat32Array()
	lv.resize(n * n)
	var any := false
	for b in n:
		for a in n:
			var l := _level(o.x + a, o.y + b)
			lv[b * n + a] = l
			any = any or l > SEC
	if not any:
		if _tiles.has(t):
			_tiles[t].queue_free()
			_tiles.erase(t)
		return
	var near: Array[Dictionary] = []
	var c := (Vector2(o) + Vector2(TILE, TILE) * 0.5) * data.step - Vector2(data.size, data.size) * 0.5
	for f in falls:
		if Vector2(f.pied.x, f.pied.z).distance_to(c) < TILE * data.step * 0.75 + 5.0:
			near.append(f)
	var idx := PackedInt32Array()
	var carved := data.base.size() == data.heights.size()
	var map := PackedInt32Array()
	map.resize(n * n)
	map.fill(-1)
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var uv2 := PackedVector2Array()
	for b in TILE:
		for a in TILE:
			var q := [b * n + a, b * n + a + 1, (b + 1) * n + a + 1, (b + 1) * n + a]
			var lo := 1e9
			var hi := -1e9
			for k: int in q:
				lo = minf(lo, lv[k])
				hi = maxf(hi, lv[k])
			if lo <= SEC or hi - lo > DROP:
				continue
			for k: int in q:
				if map[k] < 0:
					map[k] = verts.size()
					var i := clampi(o.x + k % n, 0, data.n - 1)
					var j := clampi(o.y + k / n, 0, data.n - 1)
					var g := j * data.n + i
					var to := Relief.shift(data, g) if carved and data.heights[g] != data.base[g] else Vector2.ZERO      # jusqu'au bord de la falaise
					var p := Vector3(i * data.step - data.size * 0.5 + to.x, lv[k], j * data.step - data.size * 0.5 + to.y)
					verts.append(p)
					var foam := 0.0
					var ring := 99.0
					for f in near:
						if absf(f.pied.y - p.y) < 0.4:
							var d := Vector2(p.x - f.pied.x, p.z - f.pied.z)
							var side := maxf(absf(d.dot(Vector2(-f.dir.y, f.dir.x))) - f.large * 0.45, 0.0)
							ring = minf(ring, Vector2(side, d.dot(f.dir)).length())
					foam = smoothstep(2.1, 0.3, ring)
					cols.append(Color(data.flow.decode_s8(g * 2) / 254.0 + 0.5, data.flow.decode_s8(g * 2 + 1) / 254.0 + 0.5, clampf((lv[k] - data.heights[g]) / 0.5, 0.0, 1.0), foam))
					uv2.append(Vector2(smoothstep(0.015, 0.09, lv[k]), minf(ring, 9.0)))
			for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
				idx.append(map[v])
	if verts.is_empty():
		if _tiles.has(t):
			_tiles[t].queue_free()
			_tiles.erase(t)
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi: MeshInstance3D = _tiles.get(t)
	if mi == null:
		mi = MeshInstance3D.new()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_tiles[t] = mi
	mi.mesh = mesh


# --- cascades -------------------------------------------------------------------------------------------

func _surface(i: int, j: int) -> float:
	var k := clampi(j, 0, data.n - 1) * data.n + clampi(i, 0, data.n - 1)
	return data.water[k] if data.water[k] > SEC else data.heights[k]


func _find_falls() -> void:
	## Bords où l'eau rencontre le vide, mis bout à bout pour former des nappes.
	for m in _fall_nodes:
		m.queue_free()
	_fall_nodes.clear()
	falls.clear()
	var links := {}                      # coin de grille -> [[coin suivant, direction du vide, niveau], …]
	var n := data.n
	for k in data.water.size():
		var w := data.water[k]
		if w <= 0.3:
			if k & 4095 == 0 and Souffle.due():
				await Souffle.wait()
			continue
		var i := k % n
		var j := k / n
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := (j + o.y) * n + i + o.x
			if q < 0 or q >= data.water.size() or data.heights[q] > w - 0.12 or data.water[q] > w - DROP:
				continue
			# le sol doit vraiment se dérober, pas seulement former une petite cuvette
			if _surface(i + o.x * 3, j + o.y * 3) > w - DROP:
				continue
			var c := Vector2(i, j) + Vector2(o) * 0.5
			var s := Vector2(-o.y, o.x) * 0.5
			var a := Vector2i(((c - s) * 2.0).round())
			var b := Vector2i(((c + s) * 2.0).round())
			var cut := Relief.wall(data, k, q)
			links.get_or_add(a, []).append([b, Vector2(o), w, data.heights[q] if cut else INF, data.heights[k]])
			links.get_or_add(b, []).append([a, Vector2(o), w, data.heights[q] if cut else INF, data.heights[k]])
	var done := {}
	for start: Vector2i in links:
		if done.has(start):
			continue
		# on remonte à une extrémité, puis on suit le bord
		var end := start
		var prev := Vector2i(99999, 0)
		var guard := 0
		while guard < 400:
			guard += 1
			var go := Vector2i(99999, 0)
			for l in links[end]:
				if l[0] != prev and l[0] != end:
					go = l[0]
					break
			if go.x == 99999 or go == start:
				break
			prev = end
			end = go
		var line := PackedVector2Array()
		var dir := Vector2.ZERO
		var lv := 0.0
		var foot := -INF                 # pied et bord de la falaise, si c'est une paroi du joueur
		var brink := INF
		var cur := end
		prev = Vector2i(99999, 0)
		guard = 0
		while guard < 400 and not done.has(cur):
			guard += 1
			done[cur] = true
			line.append(Vector2(cur) * 0.5 * data.step - Vector2(data.size, data.size) * 0.5)
			var go := Vector2i(99999, 0)
			for l in links[cur]:
				if l[0] != prev and not done.has(l[0]):
					go = l[0]
				dir += l[1]
				lv = maxf(lv, l[2])
				foot = maxf(foot, l[3])
				brink = minf(brink, l[4])
			if go.x == 99999:
				break
			prev = cur
			cur = go
		if line.size() >= 2 and dir.length() > 0.1:
			_build_fall(line, dir.normalized(), lv, foot, brink)


func _build_fall(line: PackedVector2Array, dir: Vector2, level: float, ground := INF, brink := INF) -> void:
	## ground, brink : pied et bord d'une paroi du joueur ; l'eau s'en détache et tombe en arc. INF : elle épouse la pente naturelle.
	# les marches de la grille sont adoucies, puis le bord est découpé en colonnes régulières
	for pass_ in 3:
		var l2 := line.duplicate()
		for i in range(1, line.size() - 1):
			l2[i] = (line[i - 1] + line[i] * 2.0 + line[i + 1]) * 0.25
		line = l2
	var t0 := (line[1] - line[0]).normalized()
	var t1 := (line[-1] - line[-2]).normalized()
	line[0] -= t0 * 0.16
	line[-1] += t1 * 0.16
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i].distance_to(line[i - 1])
	var cols_n := clampi(ceili(total / 0.24), 5, 70)
	var rows := 18
	var sheer := ground < level - DROP and ground > -90.0
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var foot := Vector3.ZERO
	var head := Vector3.ZERO
	var low := 1e9
	for c in cols_n + 1:
		var s := total * c / cols_n
		var p := line[-1]
		var tan_ := t1
		var run := 0.0
		for i in range(1, line.size()):
			var d := line[i].distance_to(line[i - 1])
			if run + d >= s or i == line.size() - 1:
				p = line[i - 1].lerp(line[i], clampf((s - run) / maxf(d, 0.001), 0.0, 1.0))
				tan_ = (line[i] - line[i - 1]).normalized()
				break
			run += d
		var out := Vector2(-tan_.y, tan_.x)
		if out.dot(dir) < 0.0:
			out = -out
		# une petite chute tombe droit ; un long rideau suit la courbe de la falaise
		out = dir if total < 5.0 else (out + dir * 0.6).normalized()
		var side := 2.0 * c / cols_n - 1.0
		var path := PackedVector3Array()
		if sheer:
			var e := Relief.trace(data, p, ground, brink)
			if e.z != INF:
				p += Vector2(e.x, e.y) * clampf(Relief.RECUL - e.z, -0.45, 0.45)
				out = (Vector2(-e.x, -e.y) + dir * 0.35).normalized()
			_arc(path, p, out, level)
		# sinon, on descend le long du sol jusqu'à l'eau d'en bas
		var y := level
		var t := -0.55 if not sheer else 99.0
		while t < 7.0:
			var q := p + out * t
			var g := data.height(q.x, q.y)
			var w := data.level(q.x, q.y)
			var want := maxf(g + 0.05 + 0.07 * (1.0 - side * side), level if t < 0.0 else -99.0)
			var land := w > SEC and w < level - DROP and g < w
			if land:
				want = w + 0.02
			y = minf(y, want) if want > g + 0.02 else maxf(g + 0.04, minf(y, want))
			y = maxf(y, g + 0.03)
			path.append(Vector3(q.x, y, q.y))
			if t > 0.4 and (land or data.slope(q.x, q.y) < 0.22 and y < level - DROP):
				# l'eau plonge un peu sous la surface : pas de bord visible en bas
				path.append(Vector3(q.x + out.x * 0.16, y - 0.10, q.y + out.y * 0.16))
				break
			t += 0.11
		var len_ := PackedFloat32Array([0.0])
		for i in range(1, path.size()):
			len_.append(len_[-1] + path[i].distance_to(path[i - 1]))
		var k := 0
		for r in rows + 1:
			var want_ := len_[-1] * r / rows
			while k < path.size() - 2 and len_[k + 1] < want_:
				k += 1
			verts.append(path[k].lerp(path[k + 1], clampf((want_ - len_[k]) / maxf(len_[k + 1] - len_[k], 0.0001), 0.0, 1.0)))
			uvs.append(Vector2(s, want_))
			cols.append(Color(float(r) / rows, 1, 1, 1.0 - pow(absf(side), 5.0)))
		foot += path[-2]
		head += Vector3(p.x, level, p.y)
		low = minf(low, path[-2].y)
	foot /= cols_n + 1
	head /= cols_n + 1
	foot.y = low
	var idx := PackedInt32Array()
	for c in cols_n:
		for r in rows:
			var q := c * (rows + 1) + r
			idx.append_array(PackedInt32Array([q, q + 1, q + rows + 1, q + 1, q + rows + 2, q + rows + 1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = fall_mat
	mi.sorting_offset = 0.5              # dessinée après la surface qu'elle rejoint
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_fall_nodes.append(mi)
	falls.append({"pied": foot, "haut": head, "large": total, "dir": dir})
	_mist(foot, dir, total)


func _arc(path: PackedVector3Array, p: Vector2, out: Vector2, level: float) -> void:
	## L'eau glisse jusqu'à la lèvre, bascule, puis tombe en s'écartant un peu de la paroi.
	var far := p + out * 1.05
	var w := data.level(far.x, far.y)
	var low := w if w > SEC and w < level - DROP else data.height(far.x, far.y) + 0.02
	if low > level - 0.3:
		low = level - 0.3
	var tall := level - low
	var reach := clampf(0.26 + tall * 0.10, 0.34, 0.75)
	for t: float in [-0.50, -0.34, -0.20, -0.08]:
		path.append(Vector3(p.x + out.x * t, level + 0.012 - 0.02 * smoothstep(-0.3, 0.0, t), p.y + out.y * t))
	for i in 15:
		var u := i / 14.0
		var x := reach * u
		path.append(Vector3(p.x + out.x * x, level - 0.008 - tall * u * u * (0.80 + 0.20 * u), p.y + out.y * x))
	path.append(Vector3(p.x + out.x * (reach + 0.10), low - 0.12, p.y + out.y * (reach + 0.10)))


func _mist(at: Vector3, dir: Vector2, wide: float) -> void:
	## Gouttelettes et brume au pied de la chute.
	var c := CPUParticles3D.new()
	c.amount = clampi(roundi(9.0 + wide * 5.0), 10, 34)
	c.lifetime = 1.1
	c.local_coords = true
	c.position = at + Vector3(dir.x * 0.1, 0.05, dir.y * 0.1)
	c.rotation.y = atan2(dir.x, dir.y)
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(wide * 0.42, 0.04, 0.18)
	c.direction = Vector3(0, 1.0, 0.55)
	c.spread = 26.0
	c.initial_velocity_min = 0.7
	c.initial_velocity_max = 1.6
	c.gravity = Vector3(0, -2.4, 0)
	c.scale_amount_min = 0.35
	c.scale_amount_max = 1.0
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	c.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = preload("res://assets/textures/p_doux.png")
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	q.material = m
	c.mesh = q
	c.visibility_range_end = 34.0
	add_child(c)
	_fall_nodes.append(c)


func nearest_fall(p: Vector2) -> float:
	## Distance à la cascade la plus proche (pour le bruit de l'eau).
	var d := 999.0
	for f in falls:
		d = minf(d, p.distance_to(Vector2(f.pied.x, f.pied.z)))
	return d
