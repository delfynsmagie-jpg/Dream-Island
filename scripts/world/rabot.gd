class_name Rabot
extends RefCounted
## Rabote le terrain remodelé : pas de pic, pas de bout de falaise oublié, pas de langue de terre en pointe.
## Une règle, partout la même : chaque sol (un étage, ou l'eau) doit être large d'un mètre au moins, et couvrir quelques mètres carrés.
## Ce qui est trop mince ou trop petit rejoint le sol d'à côté. Rampes, collines, côte et falaises d'origine ne bougent pas.
## Appelé au premier chargement d'une vieille partie, puis à la fin de chaque geste (voir Terrain.plane).

const SEC := IslandData.SEC
const RESTE := 7                     ## un bout de pente trop petit pour être une rampe
const EAU := 9
const LIBRE := 10                    ## côte, falaise d'origine, grande pente : s'accorde avec tous ses voisins
const PENTE := 11
const INCONNU := 255
const RAMPE := 12                    ## points d'une pente, au moins, pour que c'en soit une
const LOIN := 9                      ## pas de grille, au plus, jusqu'au sol que l'on rejoint
const TOURS := 24
const MARCHE := 0.42                 ## d'un point au suivant, au-delà, ce n'est plus le même sol

static var _spirals := {}


static func clean(d: IslandData, water0: PackedFloat32Array, points: Dictionary, coast: int, least: int, lock := Callable()) -> Dictionary:
	## points : numéros des points à surveiller. least : le plus petit morceau qui a le droit de rester, en points.
	## lock(k, eau, hauteur) : vrai si ce point doit rester comme il est.
	## Rend { sol: {point: hauteur}, eau: {point: niveau, ou SEC} } sans toucher à « d ».
	var n := d.n
	var hs := d.heights.duplicate()
	var ws := d.water.duplicate()
	var base := d.base
	var shore := d.coast
	var sol := {}
	var eau := {}
	var none := {"sol": sol, "eau": eau}
	var watched := PackedByteArray()
	watched.resize(n * n)
	var zone := PackedInt32Array()
	for k: int in points:
		if k > 12 * n and k < n * (n - 12) and k % n > 11 and k % n < n - 12 and watched[k] == 0 and shore[k] >= coast:
			watched[k] = 1
			zone.append(k)
	if zone.is_empty():
		return none
	zone.sort()
	var ring := PackedInt32Array([1, -1, n, -n, n + 1, n - 1, 1 - n, -n - 1])
	var spiral := _spiral(n)
	_floors(hs, ws, base, shore, n, zone, coast, sol)
	var raw := PackedByteArray()         # sorte de sol de chaque point
	raw.resize(n * n)
	raw.fill(INCONNU)
	var known := PackedInt32Array()
	for k in zone:
		for j in range(-2, 3):
			for q in range(k + j * n - 2, k + j * n + 3):
				if raw[q] == INCONNU:
					raw[q] = _sort(hs, ws, base, shore, n, q, coast)
					known.append(q)
	var kind := _slopes(raw, known, n)
	var solid := PackedInt32Array()      # carré d'un mètre d'un seul sol : numéro du tour, positif si oui, négatif si non
	solid.resize(n * n)
	var thin := PackedByteArray()
	thin.resize(n * n)
	var active := zone
	var rising := false                  # d'abord ce qui dépasse descend, ensuite les creux trop étroits se comblent : jamais l'un puis l'autre
	for tour in range(1, TOURS + 1):
		# 1. ce qu'aucun carré d'un mètre ne couvre ; quand il n'y en a plus, ce qui est trop petit
		var list := PackedInt32Array()
		for k in active:
			var mine := kind[k]
			if mine == LIBRE:
				continue
			var held := false
			if mine != RESTE:
				for e in range(-1, 8):
					var c := k if e < 0 else k + ring[e]
					var its := kind[c]
					if its == LIBRE:
						held = e < 4 and absf(hs[c] - hs[k]) <= MARCHE
					elif its == mine and (absf(ws[c] - ws[k]) <= 0.40 if mine == EAU else absf(hs[c] - hs[k]) <= MARCHE * 1.35):
						if absi(solid[c]) != tour:
							solid[c] = tour
							for o in 8:
								var q := c + ring[o]
								var s := kind[q]
								if s == INCONNU:
									continue
								if not (absf(ws[q] - ws[c]) <= 0.40 if its == EAU and s == EAU else (s == its or s == LIBRE) and its != EAU and absf(hs[q] - hs[c]) <= (MARCHE if o < 4 else MARCHE * 1.35)):
									solid[c] = -tour
									break
						held = solid[c] > 0
					if held:
						break
			if held:
				continue
			var near := absf(hs[k] - base[k]) > 0.004 or absf(ws[k] - water0[k]) > 0.004
			for e in 8:
				if near:
					break
				var c := k + ring[e]
				near = absf(hs[c] - base[c]) > 0.004 or absf(ws[c] - water0[c]) > 0.004
			if near:
				list.append(k)
		if list.is_empty() or tour == 1:
			list = _small(hs, ws, kind, raw, base, shore, n, coast, zone, least, list)
		for k in list:
			thin[k] = 1
		# 2. chacun rejoint l'autre sol le plus proche ; là où l'eau n'a pas le droit de venir, le sol sec le plus proche
		var moved := PackedInt32Array()
		for k in list:
			var was_wet := ws[k] > SEC
			if was_wet and absf(ws[k] - water0[k]) < 0.004:
				continue                 # une rivière d'origine garde ses méandres
			var s := _other(hs, ws, kind, thin, spiral, k, rising, was_wet and rising)
			if s >= 0 and ws[s] > SEC and (_leaks(hs, ws, watched, n, k, ws[s]) or lock.is_valid() and lock.call(k, true, ws[s])):
				s = _other(hs, ws, kind, thin, spiral, k, rising, true)      # ce qui est posé là reste au sec, et la dernière rive avant la plage aussi
				if s >= 0 and absf(hs[k] - hs[s]) > 0.9:
					continue             # le premier sol sec est à l'étage du dessous : mieux vaut une rive étroite qu'un trou au bord de l'eau
			if s < 0:
				continue
			var wet := ws[s] > SEC
			var to := hs[s]
			if wet:
				# un rocher au milieu de l'eau descend d'abord au ras de la rive ; au tour d'après, l'eau passe dessus
				to = ws[s] + 0.2 if hs[k] - ws[s] > 0.95 else minf(hs[k], ws[s] - 0.25)
			elif was_wet and absf(to - ws[k]) > 1.05:
				to = ws[k] + 0.25        # au pied d'une falaise, on rebouche à hauteur de rive
			elif not was_wet and hs[k] - to > 0.6 and absi(s % n - k % n) + absi(s / n - k / n) > 3 and _shore(ws, n, k, to) > SEC:
				continue                 # une rive étroite, et le sol d'en dessous est loin : la descendre ferait un puits au bord de l'eau
			elif not was_wet and absf(to - hs[k]) < 0.0065:
				continue
			elif not was_wet and rising and to - hs[k] > MARCHE:
				var beside := 0          # un creux se comble depuis ses bords ; un point ne monte jamais tout seul
				for e in 4:
					beside += 1 if ws[k + ring[e]] <= SEC and absf(hs[k + ring[e]] - to) <= MARCHE else 0
				if beside < 2:
					continue
			if lock.is_valid() and lock.call(k, wet and to < ws[s], to):
				continue
			if wet and to < ws[s]:
				eau[k] = ws[s]
				ws[k] = ws[s]
			elif was_wet:
				eau[k] = SEC
				ws[k] = SEC
			sol[k] = to
			hs[k] = to
			moved.append(k)
		for k in list:
			thin[k] = 0
		if moved.is_empty():
			if rising:
				break
			moved = _perched(hs, ws, water0, n, zone, sol, eau, lock)
			rising = moved.is_empty()
			active = zone
			if rising:
				continue
		# 3. au tour suivant, on ne regarde plus que les alentours de ce qui a changé
		for k in moved:
			for q: int in [k, k + 1, k - 1, k + n, k - n]:
				if raw[q] != INCONNU:
					raw[q] = _sort(hs, ws, base, shore, n, q, coast)
		kind = _slopes(raw, known, n)
		if moved.size() > 200:
			active = zone
			continue
		var next := PackedInt32Array()
		var seen := {}
		for k in moved:
			for j in range(-3, 4):
				for q in range(k + j * n - 3, k + j * n + 4):
					if watched[q] == 1 and not seen.has(q):
						seen[q] = true
						next.append(q)
		active = next
	_islets(hs, ws, water0, base, watched, n, zone, sol, eau, lock)
	_banks(d, hs, ws, water0, n, zone, sol, lock)
	# pour finir, ce qui dépasserait encore tout seul redescend, et un puits d'un seul point se comble
	for tour in 6:
		var last := {}
		for k in zone:
			var mine := absf(hs[k] - base[k]) > 0.004 or absf(ws[k] - water0[k]) > 0.004
			if mine or absf(hs[k + 1] - base[k + 1]) > 0.004 or absf(hs[k - 1] - base[k - 1]) > 0.004 or absf(hs[k + n] - base[k + n]) > 0.004 or absf(hs[k - n] - base[k - n]) > 0.004:
				var to := lonely(hs, ws, n, k) if mine else INF
				if to == INF:
					to = hollow(hs, ws, n, k)
				if to < INF and not (lock.is_valid() and lock.call(k, false, to)):
					last[k] = to
		for k: int in last:
			hs[k] = last[k]
			sol[k] = last[k]
		if last.is_empty():
			break
	_teeth(hs, ws, base, water0, n, zone, sol, lock)
	_hold(hs, ws, base, water0, watched, n, zone, sol, eau, lock)
	return {"sol": sol, "eau": eau}


static func _teeth(hs: PackedFloat32Array, ws: PackedFloat32Array, base: PackedFloat32Array, water0: PackedFloat32Array, n: int, zone: PackedInt32Array, sol: Dictionary, lock: Callable) -> void:
	## Le bord d'un lac d'où l'eau tombe de part et d'autre gardait parfois un piquet de terre d'un seul point, sans rive à ses côtés : il s'en va,
	## et la cascade tombe d'un seul tenant.
	var gone := func(k: int) -> bool: return absf(hs[k] - base[k]) > 0.004 or absf(ws[k] - water0[k]) > 0.004
	var sides := [1, -1, n, -n]
	for tour in 4:
		var next := {}
		for k in zone:
			if ws[k] > SEC:
				continue
			var lv := SEC                # le lac que ce point retient
			var to := -INF               # le plus haut des sols d'en bas
			var near := gone.call(k) as bool
			for o: int in sides:
				if ws[k + o] > SEC and absf(hs[k] - ws[k + o]) < 1.05 and hs[k] > ws[k + o] - 0.10:
					lv = maxf(lv, ws[k + o])
				near = near or gone.call(k + o)
			if lv <= SEC or not near:
				continue
			var alone_ := true
			for o: int in sides:
				if ws[k + o] > SEC and lv - ws[k + o] < 0.40:
					continue
				var h := hs[k + o] if ws[k + o] <= SEC else ws[k + o] + 0.04
				alone_ = alone_ and h < lv - 0.10 and h < hs[k] - 0.45
				to = maxf(to, h)
			if not alone_ or to == -INF:
				continue
			for o: int in sides:         # de chaque côté où il y a le lac, l'eau tomberait-elle vraiment ?
				if ws[k - o] > SEC and lv - ws[k - o] < 0.40:
					alone_ = alone_ and EauDouce.tumbles(to, maxf(hs[k + o], ws[k + o]), maxf(hs[k + o * 2], ws[k + o * 2]), ws[k - o])
			if alone_ and not (lock.is_valid() and lock.call(k, false, to)):
				next[k] = to
		for k: int in next:
			hs[k] = next[k]
			sol[k] = next[k]
		if next.is_empty():
			break


static func _hold(hs: PackedFloat32Array, ws: PackedFloat32Array, base: PackedFloat32Array, water0: PackedFloat32Array, watched: PackedByteArray, n: int, zone: PackedInt32Array, sol: Dictionary, eau: Dictionary, lock: Callable) -> void:
	## Dernière sûreté : là où rien ne retient l'eau, la rive monte ; si l'on n'a pas le droit d'y toucher (une maison, la plage), c'est l'eau qui recule.
	for tour in 6:
		var back := PackedInt32Array()
		for k in zone:
			if ws[k] <= SEC:
				continue
			var born := absf(ws[k] - water0[k]) < 0.004      # une eau d'origine : avec sa rive d'origine, c'est peut-être une cascade
			for o: int in [1, -1, n, -n]:
				var q := k + o
				if born and absf(hs[q] - base[q]) < 0.004:
					continue
				if ws[q] > SEC or hs[q] >= ws[k] - 0.10 or EauDouce.tumbles(hs[q], maxf(hs[q + o], ws[q + o]), maxf(hs[q + o * 2], ws[q + o * 2]), ws[k]):
					continue
				var to := ws[k] + 0.05
				if watched[q] == 1 and not (lock.is_valid() and lock.call(q, false, to)):
					hs[q] = to
					sol[q] = to
				elif not born:
					back.append(k)
					break
		for k in back:
			hs[k] = ws[k] + 0.05
			sol[k] = hs[k]
			ws[k] = SEC
			eau[k] = SEC
		if back.is_empty():
			break


static func _sort(hs: PackedFloat32Array, ws: PackedFloat32Array, base: PackedFloat32Array, shore: PackedByteArray, n: int, k: int, coast: int) -> int:
	## De quel sol est ce point : l'eau, un étage, une pente, ou rien de net.
	if ws[k] > SEC:
		return EAU
	if shore[k] < coast:
		return LIBRE
	var h := hs[k]
	var firm := h == base[k]
	for t in 2:
		var o := 1 if t == 0 else n
		var a := hs[k + o] - h
		var b := h - hs[k - o]
		# une rampe ou le flanc d'une colline : ça monte d'un côté, ça descend de l'autre, sans à-pic
		if a * b > 0.0025 and absf(a) > 0.05 and absf(b) > 0.05 and absf(a) <= Relief.MUR and absf(b) <= Relief.MUR and ws[k + o] <= SEC and ws[k - o] <= SEC:
			return LIBRE if firm else PENTE
		# la paroi d'une falaise d'origine
		if firm and (absf(a) > 0.30 and hs[k + o] == base[k + o] or absf(b) > 0.30 and hs[k - o] == base[k - o]):
			return LIBRE
	return clampi(roundi((h - 1.25) / 1.9), 0, 3)


static func _slopes(raw: PackedByteArray, known: PackedInt32Array, n: int) -> PackedByteArray:
	## Une grande pente est une rampe ou une colline : on n'y touche pas. Une toute petite n'est qu'un reste.
	var kind := raw.duplicate()
	for k in known:
		if kind[k] != PENTE:
			continue
		var piece := PackedInt32Array([k])
		kind[k] = RESTE
		var open := false                # elle continue hors de ce que l'on regarde
		var at := 0
		while at < piece.size():
			var c := piece[at]
			at += 1
			for q: int in [c + 1, c - 1, c + n, c - n]:
				if kind[q] == PENTE:
					kind[q] = RESTE
					piece.append(q)
				elif kind[q] == INCONNU:
					open = true
		if open or piece.size() >= RAMPE:
			for c in piece:
				kind[c] = LIBRE
	return kind


static func _small(hs: PackedFloat32Array, ws: PackedFloat32Array, kind: PackedByteArray, raw: PackedByteArray, base: PackedFloat32Array, shore: PackedByteArray, n: int, coast: int, zone: PackedInt32Array, least: int, list: PackedInt32Array) -> PackedInt32Array:
	## Ajoute à la liste ce qui tient debout, mais ne couvre pas assez de sol.
	var out := list.duplicate()
	var seen := {}                       # vrai : grand morceau
	for k in list:
		seen[k] = false
	for k in zone:
		if kind[k] == LIBRE or kind[k] == RESTE or seen.has(k):
			continue
		var mine := kind[k]
		var piece := PackedInt32Array([k])
		var inside := {k: true}
		var big := false
		var at := 0
		while at < piece.size() and not big:
			var c := piece[at]
			at += 1
			for q: int in [c + 1, c - 1, c + n, c - n]:
				if inside.has(q) or seen.has(q) and not seen[q]:
					continue
				var s := kind[q] if kind[q] != INCONNU else _sort(hs, ws, base, shore, n, q, coast)
				var flat := absf(ws[q] - ws[c]) <= 0.40 if mine == EAU and s == EAU else mine != EAU and s != EAU and absf(hs[q] - hs[c]) <= Relief.MUR
				if not flat:
					continue
				if s == LIBRE or s == PENTE or seen.has(q):
					big = true
					break
				if s == mine:
					inside[q] = true
					piece.append(q)
			big = big or piece.size() >= least
		for c in piece:
			seen[c] = big
			if not big and kind[c] != INCONNU:
				out.append(c)
	return out


static func _perched(hs: PackedFloat32Array, ws: PackedFloat32Array, water0: PackedFloat32Array, n: int, zone: PackedInt32Array, sol: Dictionary, eau: Dictionary, lock: Callable) -> PackedInt32Array:
	## Un bassin en haut d'une falaise a besoin de rives. S'il se vide de presque tous les côtés, il redevient de la terre ferme.
	var out := PackedInt32Array()
	var seen := {}
	for k in zone:
		if ws[k] <= SEC or seen.has(k):
			continue
		var piece := PackedInt32Array([k])
		seen[k] = true
		var at := 0
		var rim := 0
		var gap := 0
		while at < piece.size() and piece.size() < 1500:
			var c := piece[at]
			at += 1
			for q: int in [c + 1, c - 1, c + n, c - n]:
				if ws[q] > SEC and absf(ws[q] - ws[c]) <= 0.40:
					if not seen.has(q):
						seen[q] = true
						piece.append(q)
					continue
				rim += 1
				gap += 1 if maxf(ws[q], hs[q]) < ws[c] - Relief.BERGE else 0
		if rim == 0 or gap < rim * 0.45:
			continue
		for c in piece:
			var to := ws[c] + Terrain.RETRAIT
			if absf(ws[c] - water0[c]) < 0.004 or lock.is_valid() and lock.call(c, false, to):
				continue
			ws[c] = SEC
			hs[c] = to
			eau[c] = SEC
			sol[c] = to
			out.append(c)
	return out


static func _other(hs: PackedFloat32Array, ws: PackedFloat32Array, kind: PackedByteArray, thin: PackedByteArray, spiral: PackedInt32Array, k: int, rising: bool, dry: bool) -> int:
	## Le point solide le plus proche d'un autre sol : plus haut quand on comble, plus bas quand on abaisse. -1 s'il n'y en a pas.
	var here := ws[k] - 0.10 if ws[k] > SEC else hs[k]
	for o in spiral:
		var q := k + o
		var s := kind[q]
		if s >= LIBRE or s == RESTE or thin[q] == 1 or dry and s == EAU:
			continue
		var there := ws[q] - 0.10 if s == EAU else hs[q]
		if (there > here + 0.05) if rising else (there < here - 0.05):
			return q
	return -1


static func _spiral(n: int) -> PackedInt32Array:
	## Les points autour d'un autre, du plus proche au plus lointain.
	if not _spirals.has(n):
		var l: Array[Vector2i] = []
		for j in range(-LOIN, LOIN + 1):
			for i in range(-LOIN, LOIN + 1):
				if i * i + j * j > 0 and i * i + j * j <= LOIN * LOIN:
					l.append(Vector2i(i, j))
		l.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.length_squared() < b.length_squared())
		var out := PackedInt32Array()
		for o in l:
			out.append(o.y * n + o.x)
		_spirals[n] = out
	return _spirals[n]


static func _floors(hs: PackedFloat32Array, ws: PackedFloat32Array, base: PackedFloat32Array, shore: PackedByteArray, n: int, zone: PackedInt32Array, coast: int, sol: Dictionary) -> void:
	## Près d'un à-pic, un point resté entre deux étages rejoint le plus proche : une falaise n'a pas de demi-marche.
	var next := {}
	for k in zone:
		var h := hs[k]
		if absf(h - base[k]) < 0.30 or _sort(hs, ws, base, shore, n, k, coast) >= EAU:
			continue
		var best := base[k] if base[k] > 0.5 else INF
		for e in Terrain.ETAGES:
			if absf(e - h) < absf(best - h):
				best = e
		if absf(best - h) < 0.12:
			continue
		var sheer := false
		for j in range(-2, 3):
			for i in range(-2, 2):
				var q := k + j * n + i
				var r := k + i * n + j
				sheer = sheer or absf(hs[q] - hs[q + 1]) > Relief.MUR or absf(hs[r] - hs[r + n]) > Relief.MUR
		if sheer:
			next[k] = best
	for k: int in next:
		hs[k] = next[k]
		sol[k] = next[k]


static func _banks(d: IslandData, hs: PackedFloat32Array, ws: PackedFloat32Array, water0: PackedFloat32Array, n: int, zone: PackedInt32Array, sol: Dictionary, lock: Callable) -> void:
	## Redonne une rive régulière à toute eau creusée : le fond descend en pente douce, le bord devient une courbe.
	var next := {}
	for k in zone:
		var lv := SEC
		var dug := false
		var mine := absf(hs[k] - d.base[k]) > 0.004
		var bd := 99
		for j in range(-3, 4):
			for i in range(-3, 4):
				var q := k + j * n + i
				if ws[q] > SEC and i * i + j * j < bd:
					bd = i * i + j * j
					lv = ws[q]
					mine = mine or absf(ws[q] - water0[q]) > 0.004
				dug = dug or absf(ws[q] - water0[q]) > 0.004
		if lv <= SEC or not dug or not mine:      # une rive d'origine, au bord d'une eau d'origine, reste comme elle est : c'est peut-être une cascade
			continue
		for q: int in [k + 1, k - 1, k + n, k - n]:      # entre deux eaux presque au même niveau, la rive retient la plus haute
			if ws[q] > lv and ws[q] - lv <= EauDouce.DROP and absf(ws[q] - water0[q]) > 0.004:
				lv = ws[q]
		var h := hs[k]
		if absf(h - lv) > 1.05:
			continue                     # un autre étage : c'est la falaise qui borde l'eau
		var s := Relief.bank(ws, n, k).z * 0.5
		var want := h
		if ws[k] > SEC:
			want = minf(h, ws[k] - clampf(0.08 + 0.95 * s, 0.16, 0.58))
		elif s > -0.8 or ws[k + 1] > SEC or ws[k - 1] > SEC or ws[k + n] > SEC or ws[k - n] > SEC:      # au bout d'une crique d'un seul point aussi
			var up := maxf(0.04, -0.06 - 0.95 * s)
			want = clampf(h, lv + minf(up, 0.18), lv + up)
		if absf(want - h) > 0.0065 and not (lock.is_valid() and lock.call(k, false, want)):
			next[k] = want
	for k: int in next:
		hs[k] = next[k]
		sol[k] = next[k]


static func _shore(ws: PackedFloat32Array, n: int, k: int, to: float) -> float:
	## Le niveau de l'eau qui touche ce point et passerait au-dessus de lui s'il descendait là. SEC s'il n'y en a pas.
	var lv := SEC
	for q: int in [k + 1, k - 1, k + n, k - n]:
		if ws[q] > to + 0.1:
			lv = maxf(lv, ws[q])
	return lv


static func _leaks(hs: PackedFloat32Array, ws: PackedFloat32Array, watched: PackedByteArray, n: int, k: int, lv: float) -> bool:
	## De l'eau à ce niveau déborderait-elle vers un sol que l'on n'a pas le droit de relever, comme la plage ?
	for q: int in [k + 1, k - 1, k + n, k - n]:
		if watched[q] == 0 and ws[q] <= SEC and hs[q] < lv - 0.06 and hs[q] > lv - 0.9:
			return true
	return false


static func _islets(hs: PackedFloat32Array, ws: PackedFloat32Array, water0: PackedFloat32Array, base: PackedFloat32Array, watched: PackedByteArray, n: int, zone: PackedInt32Array, sol: Dictionary, eau: Dictionary, lock: Callable) -> void:
	## Là où une rivière neuve en rejoint une autre, la vieille rive laissait un chapelet de mottes d'un seul point au milieu de l'eau : elles fondent.
	var gone := func(k: int) -> bool: return absf(hs[k] - base[k]) > 0.004 or absf(ws[k] - water0[k]) > 0.004
	for tour in 5:
		var next := {}
		for k in zone:
			if ws[k] > SEC:
				continue
			var wet := 0
			var lv := SEC
			for q: int in [k + 1, k - 1, k + n, k - n]:
				if ws[q] > SEC and absf(hs[k] - ws[q]) < 0.7:
					wet += 1
					lv = maxf(lv, ws[q])
			if wet >= 3 and (gone.call(k) or gone.call(k + 1) or gone.call(k - 1) or gone.call(k + n) or gone.call(k - n)) and not _leaks(hs, ws, watched, n, k, lv) and not (lock.is_valid() and lock.call(k, true, lv - 0.25)):
				next[k] = lv
		for k: int in next:
			ws[k] = next[k]
			eau[k] = next[k]
			hs[k] = minf(hs[k], ws[k] - 0.25)
			sol[k] = hs[k]
		if next.is_empty():
			break


static func lonely(hs: PackedFloat32Array, ws: PackedFloat32Array, n: int, k: int) -> float:
	## Un point qui dépasse seul, trois voisins sur quatre en contrebas, ou une petite bosse : la hauteur où il devrait être. INF s'il tient debout.
	if ws[k] > SEC:
		return INF
	var low := 0
	var to := -INF
	var all := -INF
	for q: int in [k + 1, k - 1, k + n, k - n]:
		var h := maxf(hs[q], ws[q] + 0.2)
		all = maxf(all, h)
		if hs[k] - hs[q] > Relief.MUR:
			low += 1
			to = maxf(to, h)
	if low >= 3 and to < hs[k] - 0.01:
		return to
	return all if all < hs[k] - 0.26 else INF


static func hollow(hs: PackedFloat32Array, ws: PackedFloat32Array, n: int, k: int) -> float:
	## Un puits d'un seul point, trois voisins sur quatre bien plus hauts, ou une petite fosse : la hauteur où il devrait être. INF s'il n'y en a pas.
	if ws[k] > SEC:
		return INF
	var high := 0
	var to := INF
	for q: int in [k + 1, k - 1, k + n, k - n]:
		var h := maxf(hs[q], ws[q] + 0.04)
		high += 1 if h - hs[k] > Relief.MUR else 0
		to = minf(to, h)
	if not (high >= 3 and to > hs[k] + 0.01 or to > hs[k] + 0.26):
		return INF
	var lv := _shore(ws, n, k, to)       # comblé à moitié, il laisserait l'eau d'à côté en l'air : il monte alors jusqu'à la retenir
	return lv + 0.05 if lv > SEC and lv - to < 0.9 else to


static func alone(d: IslandData, water0: PackedFloat32Array) -> Array[int]:
	## Tous les points remodelés qui dépassent seuls, sur l'île entière (pour les essais).
	var out: Array[int] = []
	for j in range(12, d.n - 12):
		for k in range(j * d.n + 12, j * d.n + d.n - 12):
			if (absf(d.heights[k] - d.base[k]) > 0.004 or absf(d.water[k] - water0[k]) > 0.004) and lonely(d.heights, d.water, d.n, k) < INF:
				out.append(k)
	return out
