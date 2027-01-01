class_name Relief
extends RefCounted
## Dessin du sol remodelé par le joueur : falaises à pic au tracé lissé, lèvre d'herbe nette, berges régulières.
## Tout part des points de l'île, un tous les 50 cm. Le long d'une falaise, chaque point glisse jusqu'à un tracé
## adouci : plus aucune dent ne suit les carreaux de la grille, et deux tuiles voisines tombent toujours d'accord.

const SEC := IslandData.SEC
const MUR := 0.5                     ## dénivelé entre deux points voisins à partir duquel c'est une falaise
const RECUL := 0.12                  ## demi-épaisseur d'une falaise vue du ciel, en mètres
const BERGE := 0.75                  ## une rive plus basse que ça au-dessus de l'eau n'est pas une falaise
const NET := 1.3                     ## au-delà, c'est une falaise quoi qu'il y ait autour ; en dessous, seulement si la marche est seule et nette
const FLOU: Array[float] = [0.0625, 0.25, 0.375, 0.25, 0.0625]
const PENTE: Array[float] = [-0.125, -0.25, 0.0, 0.25, 0.125]


static func wall(d: IslandData, a: int, b: int) -> bool:
	## Y a-t-il une falaise du joueur entre deux points voisins de la grille ?
	var ha := d.heights[a]
	var hb := d.heights[b]
	if absf(ha - hb) <= MUR or d.base.is_empty() or ha == d.base[a] and hb == d.base[b]:
		return false
	var low := a if ha < hb else b
	if d.water[low] > SEC and maxf(ha, hb) < d.water[low] + BERGE:
		return false
	# contre une falaise d'origine, tout reste d'un seul tenant : elle est en pente, et une paroi posée dessus dépassait en éclats
	if absf(ha - hb) < NET * 1.7 and (flank(d, a) or flank(d, b)):
		return false
	if absf(ha - hb) > NET:
		return true
	# la pente continue dans le même sens avant ou après cette marche : c'est un versant raide, peint en roche d'un seul tenant. Le couper en
	# petites parois donnait des éclats de pierre séparés par des bandes d'herbe
	var o := b - a
	var way := signf(hb - ha)
	if (ha - d.heights[a - o]) * way > MUR * 0.7 or (d.heights[b + o] - hb) * way > MUR * 0.7:
		return false
	# le talus derrière la rive d'une rivière creusée dans une pente : sa hauteur change à chaque pas, la roche n'y venait que par plaques
	for q: int in [low - 1, low + 1, low - d.n, low + d.n]:
		if d.water[q] > SEC and absf(d.heights[low] - d.water[q]) < 0.30:
			return false
	return true


static func flank(d: IslandData, k: int) -> bool:
	## Ce point est-il sur le flanc d'une falaise ou d'une colline d'origine, que personne n'a touché ?
	var n := d.n
	var b := d.base
	if d.heights[k] != b[k] or k < 2 * n + 2 or k >= n * n - 2 * n - 2:
		return false
	return absf(b[k + 2] - b[k - 2]) + absf(b[k + 2 * n] - b[k - 2 * n]) > 1.2


static func slide(hs: PackedFloat32Array, n: int, k: int, low: float, high: float) -> Vector4:
	## Où passe la falaise tout près d'un point : (direction du haut x, z ; distance au tracé en pas de grille,
	## positive du côté haut ; 0 si le tracé n'est pas net).
	var inv := 1.0 / maxf(high - low, 0.01)
	var f := 0.0
	var gx := 0.0
	var gz := 0.0
	for v in 5:
		var row := k + (v - 2) * n - 2
		var wv := FLOU[v]
		var dv := PENTE[v]
		for u in 5:
			var p := ((hs[row + u] - low) * inv - 0.2) * 1.6667
			if p <= 0.0:
				continue
			p = minf(p, 1.0)
			f += p * FLOU[u] * wv
			gx += p * PENTE[u] * wv
			gz += p * FLOU[u] * dv
	var g := sqrt(gx * gx + gz * gz)
	if g < 0.09:
		return Vector4(gx / maxf(g, 0.001), gz / maxf(g, 0.001), 0.0, 0.0)
	return Vector4(gx / g, gz / g, (f - 0.5) / g, 1.0)


static func trace(d: IslandData, p: Vector2, low: float, high: float) -> Vector3:
	## La même mesure en un endroit quelconque : (direction du haut, distance au tracé en mètres), INF sans tracé.
	var u := (p.x + d.size * 0.5) / d.step
	var v := (p.y + d.size * 0.5) / d.step
	var i0 := clampi(roundi(u), 4, d.n - 5)
	var j0 := clampi(roundi(v), 4, d.n - 5)
	var f := 0.0
	var gx := 0.0
	var gz := 0.0
	var sum := 0.0
	for j in range(j0 - 3, j0 + 4):
		for i in range(i0 - 3, i0 + 4):
			var dx := i - u
			var dz := j - v
			var w := exp(-0.5 * (dx * dx + dz * dz))
			sum += w
			var q := clampf(((d.heights[j * d.n + i] - low) / maxf(high - low, 0.01) - 0.2) * 1.6667, 0.0, 1.0)
			f += w * q
			gx += w * q * dx
			gz += w * q * dz
	var g := Vector2(gx, gz) / sum
	if g.length() < 0.09:
		return Vector3(0, 0, INF)
	return Vector3(g.normalized().x, g.normalized().y, (f / sum - 0.5) / g.length() * d.step)


static func bounds(d: IslandData, k: int) -> Vector2:
	## Pied et sommet des falaises qui touchent un point ; sa propre hauteur des deux côtés s'il n'y en a pas.
	var h := d.heights[k]
	var out := Vector2(h, h)
	for q: int in [k - 1, k + 1, k - d.n, k + d.n]:
		if wall(d, k, q):
			out = Vector2(minf(out.x, d.heights[q]), maxf(out.y, d.heights[q]))
	return out


static func shift(d: IslandData, k: int) -> Vector2:
	## De combien un point de la grille glisse, en mètres, pour rejoindre le bord d'une falaise.
	var i := k % d.n
	var j := k / d.n
	if i < 3 or j < 3 or i > d.n - 4 or j > d.n - 4:
		return Vector2.ZERO
	var b := bounds(d, k)
	var h := d.heights[k]
	if (b.x < h) == (b.y > h):
		return Vector2.ZERO              # ni lèvre ni pied, ou une marche étroite entre deux falaises
	var s := slide(d.heights, d.n, k, b.x, b.y)
	if s.w == 0.0:
		return Vector2.ZERO
	return Vector2(s.x, s.y) * clampf((RECUL / d.step if b.x < h else -RECUL / d.step) - s.z, -0.62, 0.62) * d.step


static func bank(water: PackedFloat32Array, n: int, k: int) -> Vector3:
	## Rive la plus proche d'un point : (direction de l'eau x, z ; distance en pas de grille, positive dans l'eau).
	var f := 0.0
	var gx := 0.0
	var gz := 0.0
	for v in 5:
		var row := k + (v - 2) * n - 2
		for u in 5:
			if water[row + u] > SEC:
				f += FLOU[u] * FLOU[v]
				gx += PENTE[u] * FLOU[v]
				gz += FLOU[u] * PENTE[v]
	var g := sqrt(gx * gx + gz * gz)
	if g < 0.09:
		return Vector3(0, 0, 3.0 if f > 0.5 else -3.0)
	return Vector3(gx / g, gz / g, (f - 0.5) / g)


static func tile(d: IslandData, ao: PackedByteArray, o: Vector2i, per: int) -> Array:
	## Maillage d'une tuile remodelée. COLOR.r : 1 au sol, 0 sur une paroi ; COLOR.a : ombre douce.
	## UV2 : au sol (présence de l'eau, 0) ; sur une paroi (mètres sous la lèvre, mètres au-dessus du pied).
	var hs := d.heights
	var water := d.water
	var n := d.n
	var step := d.step
	var half := d.size * 0.5
	var m := per + 3                     # un rang de marge de chaque côté, puis une jupe
	var cnt := m * m
	var ks := PackedInt32Array()
	var low := PackedFloat32Array()
	var high := PackedFloat32Array()
	var kind := PackedByteArray()        # 1 : lèvre, 2 : pied, 3 : les deux
	var side := PackedVector2Array()     # vers le haut de la falaise
	var riv := PackedFloat32Array()
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cols := PackedColorArray()
	ks.resize(cnt)
	low.resize(cnt)
	high.resize(cnt)
	kind.resize(cnt)
	side.resize(cnt)
	riv.resize(cnt)
	verts.resize(cnt)
	norms.resize(cnt)
	uvs.resize(cnt)
	uv2.resize(cnt)
	cols.resize(cnt)
	var r := RECUL / step
	var wet := false
	for b in m:
		var j := clampi(o.y - 1 + b, 3, n - 4)
		for a in m:
			var i := clampi(o.x - 1 + a, 3, n - 4)
			var k := j * n + i
			var q := b * m + a
			ks[q] = k
			wet = wet or water[k] > SEC
			var h := hs[k]
			var g0 := hs[k - 1]
			var g1 := hs[k + 1]
			var g2 := hs[k - n]
			var g3 := hs[k + n]
			var x := i * step - half
			var z := j * step - half
			if maxf(maxf(g0, g1), maxf(g2, g3)) - h <= MUR and h - minf(minf(g0, g1), minf(g2, g3)) <= MUR:
				verts[q] = Vector3(x, h, z)
				norms[q] = Vector3(g0 - g1, 2.0 * step, g2 - g3).normalized()
				uvs[q] = Vector2(x / d.size + 0.5, z / d.size + 0.5)
				cols[q] = Color(1, 1, 1, ao[k] / 255.0)
				continue
			var l := h
			var u := h
			# pentes du sol, sans regarder par-dessus une falaise
			var gx := 0.0
			var gz := 0.0
			for e in 4:
				var s := k + (-1 if e == 0 else 1 if e == 1 else -n if e == 2 else n)
				var g := hs[s]
				var dh := g - h
				if (dh > MUR or dh < -MUR) and wall(d, k, s):
					l = minf(l, g)
					u = maxf(u, g)
				elif e == 0:
					gx += dh
				elif e == 1:
					gx -= dh
				elif e == 2:
					gz += dh
				else:
					gz -= dh
			low[q] = l
			high[q] = u
			var shade := ao[k] / 255.0
			var normal := Vector3(gx, 2.0 * step, gz)
			if l < h or u > h:
				var both := l < h and u > h
				kind[q] = 3 if both else (1 if l < h else 2)
				var s := slide(hs, n, k, l, u)
				side[q] = Vector2(s.x, s.y)
				if not both and s.w > 0.0:
					var go := clampf((r if l < h else -r) - s.z, -0.62, 0.62) * step
					x += s.x * go
					z += s.y * go
				if l < h:
					normal += Vector3(-s.x, 0.0, -s.y) * 0.30      # la lèvre s'arrondit un peu
				if u > h:
					shade *= 0.74
			verts[q] = Vector3(x, h, z)
			norms[q] = normal.normalized()
			uvs[q] = Vector2(x / d.size + 0.5, z / d.size + 0.5)
			cols[q] = Color(1, 1, 1, shade)
	if wet or _wet_around(water, n, ks[0], m):
		_spread(water, n, ks, m, riv)
		for q in cnt:
			uv2[q] = Vector2(riv[q], 0.0)
	var idx := PackedInt32Array()
	var lips := {}
	var feet := {}
	for b in m - 1:
		for a in m - 1:
			var q := b * m + a
			# la diagonale relie les deux coins de même hauteur : la paroi passe toujours du bord au pied, et le bord de l'eau reste lisse
			var across := absf(verts[q].y - verts[q + m + 1].y) < absf(verts[q + 1].y - verts[q + m].y)
			if kind[q] + kind[q + 1] + kind[q + m] + kind[q + m + 1] == 0:
				idx.append(q)
				idx.append(q + 1)
				idx.append(q + m + 1 if across else q + m)
				idx.append(q if across else q + 1)
				idx.append(q + m + 1)
				idx.append(q + m)
				continue
			for t in 2:
				var tri := PackedInt32Array([q, q + 1, q + m])
				if across:
					tri[2 if t == 0 else 1] = q + m + 1
				elif t == 1:
					tri = PackedInt32Array([q + 1, q + m + 1, q + m])
				var top := maxf(verts[tri[0]].y, maxf(verts[tri[1]].y, verts[tri[2]].y))
				var bottom := minf(verts[tri[0]].y, minf(verts[tri[1]].y, verts[tri[2]].y))
				var cut := (top + bottom) * 0.5
				var is_wall := false
				if top - bottom > MUR:
					var up := false
					var down := false
					for c in tri:
						up = up or verts[c].y > cut and kind[c] & 1
						down = down or verts[c].y <= cut and kind[c] & 2
					is_wall = up and down
				if not is_wall:
					idx.append_array(tri)
					continue
				for c in tri:
					var is_lip := verts[c].y > cut
					var known: Dictionary = lips if is_lip else feet
					if not known.has(c):
						known[c] = verts.size()
						var tall := (verts[c].y - minf(low[c], bottom)) if is_lip else (maxf(high[c], top) - verts[c].y)
						verts.append(verts[c])
						var face := -side[c]
						if face == Vector2.ZERO:
							var f := (verts[tri[2]] - verts[tri[0]]).cross(verts[tri[1]] - verts[tri[0]])
							face = Vector2(f.x, f.z).normalized()
						norms.append(Vector3(face.x, 0.20, face.y).normalized())
						uvs.append(uvs[c])
						uv2.append(Vector2(0.0, tall) if is_lip else Vector2(tall, 0.0))
						cols.append(Color(0, 1, 1, 0.96 if is_lip else 0.60))
					idx.append(known[c])
	# jupe : le bord de la tuile plonge sous sa voisine
	for e in 4:
		var last := -1
		var last_low := -1
		for c in m:
			var q: int = [c, c * m + m - 1, (m - 1) * m + m - 1 - c, (m - 1 - c) * m][e]
			var under := verts.size()
			verts.append(verts[q] - Vector3(0, 0.5, 0))
			norms.append(norms[q])
			uvs.append(uvs[q])
			uv2.append(uv2[q])
			cols.append(cols[q])
			if last >= 0:
				idx.append_array(PackedInt32Array([last, last_low, q, q, last_low, under]))
			last = q
			last_low = under
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


static func plain(d: IslandData, ao: PackedByteArray, o: Vector2i, per: int) -> Array:
	## Tuile encore d'origine, dans une dalle dont une autre partie a changé : un point sur deux suffit.
	var st := 2
	var m := per / st + 1 + 4            # deux rangs de marge de chaque côté, le dernier plonge
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	verts.resize(m * m)
	norms.resize(m * m)
	uvs.resize(m * m)
	cols.resize(m * m)
	var hs := d.heights
	var n := d.n
	for a in m:
		for b in m:
			var i := clampi(o.x + (clampi(a - 2, -1, m - 4)) * st, 1, n - 2)
			var j := clampi(o.y + (clampi(b - 2, -1, m - 4)) * st, 1, n - 2)
			var k := j * n + i
			var skirt := a == 0 or b == 0 or a == m - 1 or b == m - 1
			var q := b * m + a
			var x := i * d.step - d.size * 0.5
			var z := j * d.step - d.size * 0.5
			verts[q] = Vector3(x, hs[k] - (0.5 if skirt else 0.0), z)
			norms[q] = Vector3(hs[k - 1] - hs[k + 1], 2.0 * d.step, hs[k - n] - hs[k + n]).normalized()
			uvs[q] = Vector2(x / d.size + 0.5, z / d.size + 0.5)
			cols[q] = Color(1, 1, 1, ao[k] / 255.0)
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
	return arr


static func touched(d: IslandData, water0: PackedFloat32Array, o: Vector2i, per: int) -> bool:
	## Le joueur a-t-il changé quelque chose dans cette tuile, ou juste à côté ?
	for j in range(maxi(o.y - 3, 0), mini(o.y + per + 4, d.n)):
		for k in range(j * d.n + maxi(o.x - 3, 0), j * d.n + mini(o.x + per + 4, d.n)):
			if d.heights[k] != d.base[k] or d.water[k] != water0[k]:
				return true
	return false


static func work(d: IslandData, ao: PackedByteArray, water0: PackedFloat32Array, per: int, soil: Array, wet: Dictionary, falls: Array, again: bool) -> Dictionary:
	## Tout le travail de dessin d'un coup de pinceau. Il se fait sur un autre cœur, avec une copie figée de l'île.
	## soil : tuiles de sol ; wet : tuiles d'eau ; falls : cascades connues ; again : les chercher de nouveau.
	var out := {"sol": {}, "eau": {}, "chutes": null}
	for t: Vector2i in soil:
		out.sol[t] = tile(d, ao, t * per, per) if touched(d, water0, t * per, per) else plain(d, ao, t * per, per)
	if again:
		var fresh := EauDouce.find_falls(d)
		out.chutes = fresh
		for f: Dictionary in EauDouce.differ(falls, fresh):
			for t: Vector2i in EauDouce.tiles_near(d, f):
				wet[t] = true
		falls = fresh
	for t: Vector2i in wet:
		out.eau[t] = EauDouce.surface(d, falls, t)
	return out


static func _wet_around(water: PackedFloat32Array, n: int, k0: int, m: int) -> bool:
	## De l'eau juste au bord de la tuile ?
	for c in range(-2, m + 2):
		for off in [-2, -1, m, m + 1]:
			for k: int in [k0 + off * n + c, k0 + c * n + off]:
				if k >= 0 and k < water.size() and water[k] > SEC:
					return true
	return false


static func _spread(water: PackedFloat32Array, n: int, ks: PackedInt32Array, m: int, out: PackedFloat32Array) -> void:
	## Présence de l'eau, adoucie : 1 au milieu d'une rivière, un demi sur la rive, 0 plus loin.
	var rows := PackedFloat32Array()
	rows.resize(m * (m + 4))
	for b in m + 4:
		for a in m:
			var k := ks[clampi(b - 2, 0, m - 1) * m + a] + (b - 2 - clampi(b - 2, 0, m - 1)) * n
			if k < 2 or k > water.size() - 3:
				continue
			var s := 0.375 if water[k] > SEC else 0.0
			if water[k - 1] > SEC:
				s += 0.25
			if water[k + 1] > SEC:
				s += 0.25
			if water[k - 2] > SEC:
				s += 0.0625
			if water[k + 2] > SEC:
				s += 0.0625
			rows[b * m + a] = s
	for b in m:
		for a in m:
			var c := b * m + a
			out[c] = (rows[c] + rows[c + 4 * m]) * 0.0625 + (rows[c + m] + rows[c + 3 * m]) * 0.25 + rows[c + 2 * m] * 0.375
