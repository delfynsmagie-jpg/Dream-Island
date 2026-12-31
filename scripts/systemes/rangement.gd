class_name Rangement
extends RefCounted
## « Ranger mon île » : chaque objet rejoint son coin (jardin, salon dehors, jeux, animaux, statues), en rangs bien droits, tournés comme la maison.
## Rien n'est vendu ni perdu : on garde, ou l'on remet tout comme avant.
## Tout se calcule dans le repère de la maison : « u » vers la droite, « v » devant la porte.

const RAYON := 18.0                  ## « autour de ma maison », en mètres
const PAS := 0.5                     ## maille du relevé du terrain
const DEMI := 56                     ## le relevé va jusqu'à 28 m de chaque côté
const COULOIR := 1.75                ## demi-largeur laissée libre devant la porte
const BORD := 0.60                   ## marge autour d'un coin
const PLANCHES := 3
const SABLE := 5

const DU_JARDIN := ["table_jardinier", "epouvantail", "brouette", "serre", "treillis", "reserve_buches", "tonneau"]
const DE_LA_FERME := ["abreuvoir", "gamelles", "panier_compagnon", "niche", "tunnel_jeu", "nichoir", "bain_oiseaux", "botte_foin"]
const SUR_LA_TABLE := ["service_the", "bouquet", "corbeille_fruits", "gateau", "bougies", "bougies_miel", "bonsai", "terrarium", "boite_musique", "veilleuse_phare", "lampe_lune", "grille_pain", "machine_cafe"]
const LISTES := ["poses", "fleurs", "arbres", "buissons", "rochers"]

var main: Main
var ch: Chantier
var c := Vector2.ZERO                ## la maison
var turn := 0.0
var yaw := 0.0
var half := Vector2.ZERO
var step := Vector2.ZERO             ## le pas de la porte

var _hand := {}                      ## ce que l'on tient pendant le rangement : id → son enregistrement
var _hard := PackedByteArray()       ## 1 : on ne pose rien ici
var _own := PackedByteArray()        ## 1 : sol peint par le joueur, où l'on ne sème pas
var _high := PackedFloat32Array()
var _sat := PackedInt32Array()
var _sat_own := PackedInt32Array()
var _done: Array = []                ## les coins déjà placés
var _n := DEMI * 2 + 1


func _init(m: Main) -> void:
	main = m
	ch = m.chantier


# --- avant de commencer ---------------------------------------------------------------------------------------------------------

func why_not() -> String:
	if main.inside:
		return "Sors d'abord : je range ce qui est dehors"
	if Jeu.right() < Protocole.Droit.CONSTRUIRE:
		return "Ici, c'est ton ami qui décore"
	if main.batiments.find("maison") == "":
		return "Pose d'abord ta maison : je range autour d'elle"
	return ""


func _look() -> void:
	var o: Dictionary = Jeu.monde.batiments[main.batiments.find("maison")]
	c = Vector2(o.x, o.z)
	turn = float(o.r)
	yaw = deg_to_rad(turn)
	half = Batiments.half_of("maison")
	step = Batiments.threshold_of("maison")


func at(u: float, v: float) -> Vector2:
	return Batiments.local2(c, yaw, u, v)


func _loc(p: Vector2) -> Vector2:
	return (p - c).rotated(yaw)


static func ours(o: Dictionary) -> bool:
	## Ce que le joueur a posé lui-même. Le mobilier du village, la boîte aux lettres et le panneau restent où ils sont.
	return Db.items.has(o.i) and not o.has("fixe") and not o.has("pret") and o.i not in Chantier.GARDES and o.i != "tente" and o.get("s", "") == ""


func things(everywhere := false) -> Array:
	_look()
	var out := []
	for id: String in main.outside.store:
		var o: Dictionary = main.outside.store[id]
		var p := Vector2(o.x, o.z)
		if ours(o) and (everywhere or p.distance_to(c) < RAYON) and main.walk.floor_at(p.x, p.y) < -100.0:
			out.append(id)
	return out


# --- les coins ---------------------------------------------------------------------------------------------------------------------

func _item(id: String) -> String:
	return _hand[id].i


func _half(id: String) -> Vector2:
	var it: Dictionary = Db.items[_item(id)]
	var h := Poses.half_of(it)
	return h if it.get("plat", false) else h.max(Poses._solid_half(it) * 0.5)


func _bulk(id: String) -> float:
	var h := _half(id)
	return h.x * h.y * 4.0 + float(Db.items[_item(id)].get("h", 0.5)) * 0.55


static func family(item: String) -> String:
	var it: Dictionary = Db.items[item]
	if it.has("parcelle"):
		return "potager"
	if it.has("ferme"):
		return "ferme"
	if item in DU_JARDIN:
		return "potager+"
	if item in DE_LA_FERME:
		return "ferme+"
	match String(it.get("cat", "")):
		"jeux":
			return "jeux"
		"assise", "table", "mobilier", "cuisine", "tapis":
			return "salon"
		"lumiere":
			return "lumieres"
		"cloture":
			return "clotures" if it.has("rang") else "jardin"
	return "jardin"


func _line(ids: Array, gap: float) -> Dictionary:
	## Une rangée : le plus grand au milieu, puis un à droite, un à gauche…
	var order := []
	for k in ids.size():
		if k % 2 == 1:
			order.append(ids[k])
		else:
			order.push_front(ids[k])
	var w := -gap
	var h := 0.0
	for id: String in order:
		w += _half(id).x * 2.0 + gap
		h = maxf(h, _half(id).y * 2.0)
	var l := []
	var u := -w * 0.5
	for id: String in order:
		l.append([id, u + _half(id).x, 0.0, 0.0])
		u += _half(id).x * 2.0 + gap
	return {"w": w, "h": h, "l": l}


func _beside(sets: Array, gap: float) -> Dictionary:
	## Des ensembles côte à côte.
	var w := -gap
	var h := 0.0
	for s: Dictionary in sets:
		w += s.w + gap
		h = maxf(h, s.h)
	var l := []
	var u := -w * 0.5
	for s: Dictionary in sets:
		for q: Array in s.l:
			l.append([q[0], u + s.w * 0.5 + q[1], q[2], q[3]])
		u += s.w + gap
	return {"w": w, "h": h, "l": l}


func _stack(bands: Array, aisle: float) -> Dictionary:
	## Des rangées l'une devant l'autre, du fond vers l'avant.
	var w := 0.0
	var h := -aisle
	for b: Dictionary in bands:
		w = maxf(w, b.w)
		h += b.h + aisle
	var l := []
	var v := -h * 0.5
	for b: Dictionary in bands:
		for q: Array in b.l:
			l.append([q[0], q[1], v + b.h * 0.5 + q[2], q[3]])
		v += b.h + aisle
	return {"w": w, "h": h, "l": l}


func _sorted(ids: Array) -> Array:
	## Les grands d'abord ; deux objets pareils se suivent, et se retrouvent donc face à face de chaque côté.
	var l := ids.duplicate()
	l.sort_custom(func(a: String, b: String) -> bool:
		var d := _bulk(a) - _bulk(b)
		return d > 0.0 if absf(d) > 0.005 else (_item(a) < _item(b) if _item(a) != _item(b) else a < b))
	return l


func _bands(ids: Array, wide: float, gap := 0.45) -> Array:
	var out := []
	var row := []
	var w := 0.0
	for id: String in _sorted(ids):
		var s := _half(id).x * 2.0
		if not row.is_empty() and w + gap + s > wide:
			out.append(_line(row, gap))
			row = []
			w = 0.0
		w += s + (gap if not row.is_empty() else 0.0)
		row.append(id)
	if not row.is_empty():
		out.append(_line(row, gap))
	return out


func _wide(ids: Array, slack := 2.6) -> float:
	var a := 0.0
	for id: String in ids:
		a += (_half(id).x * 2.0 + 0.4) * (_half(id).y * 2.0 + 0.6)
	return clampf(sqrt(a * slack), 2.6, 9.5)


func _table_set(t: String, seats: Array, under: String, shade: String) -> Dictionary:
	## Une table et ses chaises, tournées vers elle ; une nappe dessous, un parasol au coin.
	var th := _half(t)
	var l := [[t, 0.0, 0.0, 0.0]]
	var e := th
	var ways := [[Vector2(-1, 0), 90.0], [Vector2(1, 0), -90.0], [Vector2(0, -1), 0.0], [Vector2(0, 1), 180.0]]
	for k in seats.size():
		var s := _half(seats[k])
		var d: Vector2 = ways[k][0]
		var far := (th.x if d.x != 0.0 else th.y) + s.y + 0.10
		l.append([seats[k], d.x * far, d.y * far, ways[k][1]])
		if d.x != 0.0:
			e.x = maxf(e.x, far + s.y)
		else:
			e.y = maxf(e.y, far + s.y)
	if under != "":
		l.append([under, 0.0, 0.0, 0.0])
		e = e.max(_half(under))
	if shade != "":
		var q := Vector2(th.x + 0.42, -th.y - 0.42)
		l.append([shade, q.x, q.y, 0.0])
		e = e.max(q.abs() + Vector2(0.2, 0.2))
	return {"w": e.x * 2.0, "h": e.y * 2.0, "l": l}


func _salon(ids: Array) -> Array:
	## Le salon dehors : canapés et bancs au fond, tables et chaises au milieu, chaises longues devant. Rend un coin, ou plusieurs s'il y a beaucoup de tables.
	var tables := []
	var low := []
	var chairs := []
	var sofas := []
	var flats := []
	var shades := []
	var others := []
	for id: String in _sorted(ids):
		var it: Dictionary = Db.items[_item(id)]
		if it.get("plat", false):
			flats.append(id)
		elif _item(id) == "parasol":
			shades.append(id)
		elif it.cat == "table":
			if _half(id).y < 0.30:
				low.append(id)
			else:
				tables.append(id)
		elif it.cat == "assise" and float(it.taille[0]) < 0.72:
			chairs.append(id)
		elif it.cat == "assise" or _item(id) in ["banc", "rondin", "banc_touche"]:
			sofas.append(id)
		elif it.cat == "cuisine" and it.get("petit", false):
			others.append(id)
		else:
			others.append(id)
	if tables.is_empty() and not low.is_empty() and sofas.is_empty():
		tables = low
		low = []
	chairs.sort_custom(func(a: String, b: String) -> bool: return _item(a) < _item(b) if _item(a) != _item(b) else a < b)
	var sets := []
	for k in tables.size():
		var share_ := mini(4, ceili(float(chairs.size()) / (tables.size() - k)))
		var mine := chairs.slice(0, share_)
		chairs = chairs.slice(share_)
		sets.append(_table_set(tables[k], mine, flats.pop_back() if not flats.is_empty() else "", shades.pop_back() if not shades.is_empty() else ""))
	others.append_array(shades)
	others.append_array(flats)
	var out := []
	var parts := maxi(1, ceili(maxf(sets.size() / 4.0, (sofas.size() + others.size()) / 12.0)))
	for p in parts:
		var bands := []
		var s := _share(sofas, p, parts)
		if not s.is_empty():
			bands.append_array(_bands(s, maxf(5.0, _wide(s)), 0.40))
			var t := _share(low, p, parts)
			if not t.is_empty():
				bands.append(_line(t, 1.3))
		var g := _share(sets, p, parts)
		for k in range(0, g.size(), 2 if g.size() == 4 else 3):
			bands.append(_beside(g.slice(k, k + (2 if g.size() == 4 else 3)), 0.8))
		var o := _share(others, p, parts)
		if not o.is_empty():
			bands.append_array(_bands(o, maxf(5.0, _wide(o))))
		var r := _share(chairs, p, parts)
		if not r.is_empty():
			bands.append_array(_bands(r, 6.0, 0.40))
		if not bands.is_empty():
			out.append(_corner("salon", _stack(bands, 0.65), PLANCHES))
	return out


static func _share(l: Array, p: int, parts: int) -> Array:
	## La part numéro « p » d'une liste, un sur « parts ».
	return range(l.size()).filter(func(k: int) -> bool: return k % parts == p).map(func(k: int) -> Variant: return l[k])


static func _corner(nom: String, m: Dictionary, floor_ := -1) -> Dictionary:
	m["nom"] = nom
	m["sol"] = floor_
	m["haies"] = []
	return m


func _corners(ids: Array) -> Array:
	var f := {}
	for id: String in ids:
		(f.get_or_add(family(_item(id)), []) as Array).append(id)
	for k: String in ["potager", "ferme"]:
		if f.has(k + "+") and not f.has(k):
			(f.get_or_add("jardin", []) as Array).append_array(f[k + "+"])
			f.erase(k + "+")
	var out := []
	if f.has("salon"):
		out.append_array(_salon(f.salon))
	if f.has("potager"):
		var bands := []
		var plots := _bands(f.potager, clampf(_wide(f.potager, 1.9), 4.0, 10.5), 0.75)
		if f.has("potager+"):
			bands.append_array(_bands(f["potager+"], maxf(5.0, (plots[0] as Dictionary).w), 0.6))
		bands.append_array(plots)
		out.append(_corner("potager", _stack(bands, 0.85)))
	if f.has("ferme"):
		var bands := _bands(f.ferme, clampf(_wide(f.ferme, 3.4), 5.0, 11.0), 1.0)
		if f.has("ferme+"):
			bands.append_array(_bands(f["ferme+"], 7.0, 0.6))
		out.append(_corner("ferme", _stack(bands, 1.1)))
	for d: Array in [["jeux", 9, 0.85, 0.95, SABLE], ["jardin", 13, 0.55, 0.75, -1]]:
		var l := _sorted(f.get(d[0], []))
		var parts := ceili(l.size() / float(d[1]))
		for p in parts:
			var mine := _share(l, p, parts)
			out.append(_corner(d[0], _stack(_bands(mine, _wide(mine), d[2]), d[3]), d[4]))
	_hedges(out, f.get("clotures", []))
	for m: Dictionary in out:
		m["lampes"] = []
	_lamps_left = _sorted(f.get("lumieres", []))
	return out


var _lamps_left: Array = []
var _hedge_left: Array = []          ## les clôtures qui bordent l'allée de la maison


func _hedges(corners: Array, ids: Array) -> void:
	## Les clôtures entourent le potager, puis la ferme, puis le reste. Un tour complet si l'on en a assez, sinon le fond et les côtés.
	var kinds := {}
	for id: String in ids:
		(kinds.get_or_add(_item(id), []) as Array).append(id)
	var stacks: Array = kinds.values()
	stacks.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	_hedge_left = []
	var want := corners.filter(func(m: Dictionary) -> bool: return m.nom in ["potager", "ferme", "jardin"])
	want.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return ["potager", "ferme", "jardin"].find(a.nom) < ["potager", "ferme", "jardin"].find(b.nom))
	for m: Dictionary in want:
		if stacks.is_empty():
			break
		var l: Array = stacks[0]
		var long := float(Db.items[_item(l[0])].rang)
		var thick := float(Db.items[_item(l[0])].taille[1])
		var nb := ceili((m.w + 1.1) / long)
		var ns := ceili((m.h + 0.9) / long)
		var w := nb * long
		var h := ns * long + thick
		if l.size() < nb:
			continue                     # pas de quoi faire le fond : elles serviront ailleurs
		var plan := []
		for k in nb:
			plan.append([(-w + long) * 0.5 + long * k, -h * 0.5, 0.0])
		var sides := mini(ns, (l.size() - nb) >> 1)
		for k in sides:
			for s: float in [-1.0, 1.0]:
				plan.append([s * w * 0.5, -h * 0.5 + thick + long * (k + 0.5), 90.0])
		var front := l.size() - plan.size()
		if sides == ns and front >= 2 and nb >= 4:
			# devant, on laisse l'entrée au milieu
			var each := mini((nb - 2) >> 1, front >> 1)
			for k in each:
				for s: float in [-1.0, 1.0]:
					plan.append([s * (w - long - 2.0 * thick - 2.0 * long * k) * 0.5, h * 0.5, 0.0])
		for k in plan.size():
			(m.haies as Array).append([l[k], plan[k][0], plan[k][1], plan[k][2]])
		m["bw"] = w + thick
		m["bh"] = h + thick
		stacks[0] = l.slice(plan.size())
		if (stacks[0] as Array).is_empty():
			stacks.remove_at(0)
		else:
			stacks.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	for l: Array in stacks:
		_hedge_left.append_array(l)


# --- le relevé du terrain -------------------------------------------------------------------------------------------------------------

func _survey() -> void:
	## Où peut-on poser quelque chose ? Un point tous les demi-mètres, dans le repère de la maison.
	var D := main.world.data
	_hard.resize(_n * _n)
	_own.resize(_n * _n)
	_high.resize(_n * _n)
	var most := D.size * 0.5 - 2.0
	var ux := at(1.0, 0.0) - c
	var uz := at(0.0, 1.0) - c
	for j in _n:
		if j % 28 == 27:
			await main.get_tree().process_frame      # l'écran continue de bouger
		var row := c + uz * ((j - DEMI) * PAS)
		for i in _n:
			var p := row + ux * ((i - DEMI) * PAS)
			var k := j * _n + i
			_own[k] = 0
			_hard[k] = 1
			if absf(p.x) > most or absf(p.y) > most:
				_high[k] = -9.0
				continue
			var h := D.height(p.x, p.y)
			_high[k] = h
			var q := D.node(p.x, p.y)
			var z := D.zones[q]
			if h < 0.25 or z == IslandData.Zone.EAU or z == IslandData.Zone.ROCHE or D.water[q] > h + 0.02:
				continue
			if z == IslandData.Zone.CHEMIN:
				@warning_ignore("integer_division")
				var paint := int(Jeu.monde.chemins.get("%d,%d" % [q % D.n, q / D.n], -1))
				if paint < 0 or paint >= Voirie.AUTO:
					continue
				_own[k] = 1
			_hard[k] = 0
	# les pentes, d'après les hauteurs voisines
	for j in range(1, _n - 1):
		for i in range(1, _n - 1):
			var k := j * _n + i
			if _hard[k] == 0 and maxf(absf(_high[k + 1] - _high[k - 1]), absf(_high[k + _n] - _high[k - _n])) > 0.34 * PAS * 2.0:
				_hard[k] = 1
	for id: String in Jeu.monde.batiments:
		var o: Dictionary = Jeu.monde.batiments[id]
		_block_turned(Vector2(o.x, o.z), Batiments.half_of(o.b) + Vector2(0.85, 0.85), deg_to_rad(float(o.r)))
	for f: Dictionary in main.walk.floors:
		if (f.c as Vector2).distance_to(c) < 44.0:
			_block_turned(f.c, Vector2(f.hw, f.hd) + Vector2(0.3, 0.3), f.rot)
	_block(Vector2(0, (half.y + 9.0) * 0.5 + 0.5), Vector2(COULOIR, (9.0 - half.y) * 0.5 + 1.0))
	_block(Vector2.ZERO, half + Vector2(0.9, 0.9))
	for z_ in main.reserved_spots():
		_block(_loc(z_[0]), Vector2(z_[1], z_[1]) * 0.9 + Vector2(0.2, 0.2))
	for id: String in main.outside.store:          # ce qui ne bouge pas
		var o: Dictionary = main.outside.store[id]
		if Db.items.has(o.i) and not Db.items[o.i].get("plat", false):
			_block(_loc(Vector2(o.x, o.z)), Vector2.ONE * Poses._solid_half(Db.items[o.i]).length() + Vector2(0.35, 0.35))
	_count()


func _block_turned(p: Vector2, h: Vector2, r: float) -> void:
	## Un rectangle posé de travers, donné dans le monde.
	var m := _loc(p)
	var far := h.length()
	var a := yaw - r                     # l'angle entre les deux repères
	for j in range(maxi(0, floori((m.y - far) / PAS) + DEMI), mini(_n - 1, ceili((m.y + far) / PAS) + DEMI) + 1):
		for i in range(maxi(0, floori((m.x - far) / PAS) + DEMI), mini(_n - 1, ceili((m.x + far) / PAS) + DEMI) + 1):
			var l := (Vector2(i - DEMI, j - DEMI) * PAS - m).rotated(-a)
			if absf(l.x) < h.x and absf(l.y) < h.y:
				_hard[j * _n + i] = 1


func _block(q: Vector2, h: Vector2) -> void:
	for j in range(maxi(0, floori((q.y - h.y) / PAS) + DEMI), mini(_n - 1, ceili((q.y + h.y) / PAS) + DEMI) + 1):
		for i in range(maxi(0, floori((q.x - h.x) / PAS) + DEMI), mini(_n - 1, ceili((q.x + h.x) / PAS) + DEMI) + 1):
			_hard[j * _n + i] = 1


func _count() -> void:
	## Sommes cumulées : savoir si un grand rectangle est libre ne coûte alors que quatre lectures.
	var m := _n + 1
	_sat.resize(m * m)
	_sat_own.resize(m * m)
	for i in m:
		_sat[i] = 0
		_sat_own[i] = 0
	for j in _n:
		var a := 0
		var b := 0
		_sat[(j + 1) * m] = 0
		_sat_own[(j + 1) * m] = 0
		for i in _n:
			a += _hard[j * _n + i]
			b += _own[j * _n + i]
			_sat[(j + 1) * m + i + 1] = _sat[j * m + i + 1] + a
			_sat_own[(j + 1) * m + i + 1] = _sat_own[j * m + i + 1] + b


static func _sum(s: PackedInt32Array, m: int, i0: int, j0: int, i1: int, j1: int) -> int:
	return s[j1 * m + i1] - s[j0 * m + i1] - s[j1 * m + i0] + s[j0 * m + i0]


func _nature_in(q: Vector2, h: Vector2) -> Array:
	## Arbres, buissons et rochers de ce rectangle : ils feront un pas de côté.
	var out := []
	for list: String in ["arbres", "buissons", "rochers"]:
		var r: float = Chantier.TAILLES[list] + 0.15
		for id: String in Jeu.monde[list]:
			var o: Dictionary = Jeu.monde[list][id]
			var l := _loc(Vector2(o.x, o.z)) - q
			if absf(l.x) < h.x + r and absf(l.y) < h.y + r:
				out.append([list, id])
	return out


func _shade(q: Vector2, h: Vector2) -> int:
	## Combien d'arbres, juste à côté, cacheraient ce coin sous leurs feuilles.
	var n := 0
	for id: String in Jeu.monde.arbres:
		var o: Dictionary = Jeu.monde.arbres[id]
		var l := _loc(Vector2(o.x, o.z)) - q
		if absf(l.x) < h.x + 1.2 and l.y > -h.y - 0.2 and l.y < h.y + 2.4:
			n += 1
	return n


func _seat(m: Dictionary, reach := INF) -> bool:
	## Cherche la meilleure place pour ce coin : près de la maison, bien aligné, plutôt devant ou sur les côtés que caché derrière.
	## « reach » : plus loin que cela de la maison, mieux vaut le partager.
	var w := maxf(m.w, m.get("bw", 0.0)) + BORD * 2.0
	var h := maxf(m.h, m.get("bh", 0.0)) + BORD * 2.0
	var ni := ceili(w / PAS)
	var nj := ceili(h / PAS)
	var s := _n + 1
	var found := []
	var near := INF
	var level := 0.30 if m.nom in ["potager", "ferme"] else 0.55
	for j0 in range(0, _n - nj):
		if j0 % 40 == 39:
			await main.get_tree().process_frame
		for i0 in range(0, _n - ni):
			if _sum(_sat, s, i0, j0, i0 + ni + 1, j0 + nj + 1) > 0 or m.nom == "potager" and _sum(_sat_own, s, i0, j0, i0 + ni + 1, j0 + nj + 1) > 0:
				continue
			var q := Vector2(i0 - DEMI + ni * 0.5, j0 - DEMI + nj * 0.5) * PAS
			var away := (q.abs() - Vector2(w, h) * 0.5 - half).max(Vector2.ZERO)
			var cost := away.x + away.y + q.length() * 0.10
			if absf(q.x) < half.x + w * 0.5 and q.y < 0.0:
				cost += 5.0              # derrière la maison, on ne le verrait pas
			elif q.y < -half.y:
				cost += 1.5
			if m.nom == "salon" and q.y < half.y:
				cost += 2.0              # le salon, plutôt devant
			if cost < near + 9.0:
				near = minf(near, cost)
				found.append([cost + _off_line(q, w, h) * 0.5, q])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var best := []
	var least := INF
	for f: Array in found.slice(0, 90):
		if float(f[0]) >= least:
			break
		if not _flat(f[1], w, h, level):
			continue
		var trees := _nature_in(f[1], Vector2(w, h) * 0.5)
		var cost: float = f[0] + trees.size() * 0.9 + _shade(f[1], Vector2(w, h) * 0.5) * 0.6
		if cost < least:
			least = cost
			best = [f[1], trees]
	if best.is_empty():
		return false
	var gap := ((best[0] as Vector2).abs() - Vector2(w, h) * 0.5 - half).max(Vector2.ZERO)
	if gap.length() > reach:
		return false
	m["u"] = (best[0] as Vector2).x
	m["v"] = (best[0] as Vector2).y
	m["ew"] = w
	m["eh"] = h
	m["gene"] = best[1]
	_done.append(m)
	_block(best[0], Vector2(w, h) * 0.5 + Vector2(0.30, 0.30))
	_count()
	return true


func _off_line(q: Vector2, w: float, h: float) -> float:
	## Zéro quand un bord du coin tombe juste en face d'un bord de la maison ou d'un autre coin.
	var du := INF
	var dv := INF
	var boxes := [[Vector2.ZERO, half]]
	for m: Dictionary in _done:
		boxes.append([Vector2(m.u, m.v), Vector2(m.ew, m.eh) * 0.5 - Vector2(BORD, BORD)])
	var e := Vector2(w, h) * 0.5 - Vector2(BORD, BORD)
	for b: Array in boxes:
		var o: Vector2 = b[0]
		var x: Vector2 = b[1]
		dv = minf(dv, minf(absf(q.y + e.y - o.y - x.y), absf(q.y - e.y - o.y + x.y)))
		du = minf(du, minf(absf(q.x + e.x - o.x - x.x), absf(q.x - e.x - o.x + x.x)))
	return minf(minf(du, dv), 3.0)


func _flat(q: Vector2, w: float, h: float, most: float) -> bool:
	var lo := INF
	var hi := -INF
	for a in 5:
		for b in 5:
			var i := clampi(roundi((q.x + w * (a / 4.0 - 0.5)) / PAS) + DEMI, 0, _n - 1)
			var j := clampi(roundi((q.y + h * (b / 4.0 - 0.5)) / PAS) + DEMI, 0, _n - 1)
			lo = minf(lo, _high[j * _n + i])
			hi = maxf(hi, _high[j * _n + i])
	return hi - lo < most


# --- ranger ---------------------------------------------------------------------------------------------------------------------------

func run(everywhere := false) -> Dictionary:
	## Range tout, d'un seul geste. Rend {n : objets rangés, coins, reserve : noms de ce qui n'a pas trouvé de place}.
	var ids := things(everywhere)
	var before := {"tour": Clock.tour, "chemins": {}}
	for list: String in LISTES:
		before[list] = {}
	ch._begin()
	_hand = {}
	_done = []
	var riders := {}
	for id: String in ids:
		riders[id] = main.outside.passengers(id)
		for k: String in [id] + (riders[id] as Array):
			before.poses[k] = _short(main.outside.store[k])
			ch._note("poses", k)
			_hand[k] = main.outside.store[k]
	for k: String in _hand:
		ch._hide("poses", k)
		main.outside.store.erase(k)
	main.outside.reserved = main.batiments.reserved()
	await _survey()
	# les grands coins d'abord : ils sont les plus difficiles à loger
	var todo := _corners(ids)
	var rank := {"salon": 0, "potager": 1, "ferme": 2, "jardin": 3, "jeux": 4}
	todo.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return rank[a.nom] < rank[b.nom] if a.nom != b.nom else a.w * a.h > b.w * b.h)
	var lost := []
	while not todo.is_empty():
		var m: Dictionary = todo.pop_front()
		await main.get_tree().process_frame
		var l: Array = (m.l as Array).map(func(q: Array) -> String: return q[0])
		var cuts := int(m.get("coupe", 0))
		if await _seat(m, 11.0 if cuts < 2 and l.size() >= 6 else INF):
			continue
		for q: Array in m.haies:
			_hedge_left.append(q[0])
		if l.size() < 2:
			lost.append_array(l)
			continue
		# trop grand pour la place qu'il y a près de la maison : on le partage en deux
		for p in 2:
			var mine := _share(l, p, 2)
			var parts := _salon(mine) if m.nom == "salon" else [_corner(m.nom, _stack(_bands(mine, _wide(mine), 0.6 if m.nom != "ferme" else 1.0), 0.75 if m.nom != "ferme" else 1.1), m.sol)]
			for part: Dictionary in parts:
				part["coupe"] = cuts + 1
				todo.push_front(part)
	# la nature qui gêne fait un pas de côté
	var wild := []
	for m: Dictionary in _done:
		wild.append_array(m.gene)
	var flowers := _flowers_around(everywhere)
	for q: Array in wild + flowers.map(func(id: String) -> Array: return ["fleurs", id]):
		var src: Dictionary = Jeu.monde[q[0]]
		if not src.has(q[1]):
			continue
		before[q[0]][q[1]] = _short(src[q[1]])
		ch._note(q[0], q[1])
		ch._hide(q[0], q[1])
		_hand[q[1]] = src[q[1]]
		src.erase(q[1])
	_floors(before)
	for m: Dictionary in _done:
		for q: Array in m.l + m.haies:
			if not _put(q[0], Vector2(float(m.u) + q[1], float(m.v) + q[2]), q[3]):
				lost.append(q[0])
	_hedge_front(lost)
	_lamps(lost)
	_dress_tables(lost)
	for id: String in lost.duplicate():
		if _anywhere(id):
			lost.erase(id)
	_paths(before)
	_flower_beds(flowers)
	for q: Array in wild:
		_step_away(q[0], q[1])
	# ce qui était posé sur un meuble l'a suivi
	for id: String in ids:
		for k: String in riders[id]:
			if _hand.has(k):
				_follow(k, id, before.poses)
	var back := []
	for k: String in _hand.keys():
		var item: String = _hand[k].i if _hand[k].has("i") else ""
		if item != "":
			back.append(item)
		else:
			for q: Array in wild:
				if q[1] == k:
					item = Chantier.item_of(Chantier._kind_of_list(q[0]), _hand[k])
			if item == "":
				item = Chantier.item_of("fleur", _hand[k])
		ch._note_reserve(item)
		if _hand[k].has("i") and Potager.is_plot(item):
			ch._keep_crops(k)
		Jeu.add_stock(item, 1)
	_hand = {}
	Jeu.monde["avant_rangement"] = before
	_settle(before)
	ch._commit()
	Jeu.inventory_changed.emit()
	return {"n": ids.size(), "coins": _done.map(func(m: Dictionary) -> String: return m.nom), "reserve": back}


func _settle(before: Dictionary) -> void:
	## Le sol, l'herbe et les chemins à pied s'accordent, là où quelque chose a changé seulement.
	var points := []
	for list: String in LISTES:
		var src := ch._store(list)
		for id: String in before.get(list, {}):
			points.append(Vector2(before[list][id].x, before[list][id].z))
			if src.has(id):
				points.append(Vector2(src[id].x, src[id].z))
	var box := Rect2i()
	for key: String in before.get("chemins", {}):
		var q := main.terrain._ij(key)
		box = Rect2i(q, Vector2i.ONE) if box.size == Vector2i.ZERO else box.expand(q).expand(q + Vector2i.ONE)
	if box.size != Vector2i.ZERO:
		main.terrain._repaint(box.grow(2))
	main.walk.rebuild_spots(points)
	var area := Rect2()
	for p: Vector2 in points:
		area = Chantier._grow(area, p)
	main.world.refresh_grass(area.get_center(), area.size.length() * 0.5 + 1.0)
	main.outside.reserved = main.batiments.reserved()
	main.deco.touch()
	main.avent.touch()


static func _short(o: Dictionary) -> Dictionary:
	return o.duplicate(true)


func _put(id: String, q: Vector2, a: float) -> bool:
	## Pose un objet à cet endroit du repère de la maison, à quelques centimètres près.
	if not _hand.has(id):
		return true
	var item := _item(id)
	var r := snappedf(fposmod(turn + a, 360.0), 0.1)
	for d: Vector2 in [Vector2.ZERO, Vector2(0.12, 0), Vector2(-0.12, 0), Vector2(0, 0.12), Vector2(0, -0.12), Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
		var p := at(q.x + d.x, q.y + d.y)
		p = Vector2(snappedf(p.x, 0.01), snappedf(p.y, 0.01))
		if main.outside.check(item, p.x, p.y, r, id) != "":
			continue
		var rec: Dictionary = _hand[id]
		rec.x = p.x
		rec.z = p.y
		rec.r = r
		rec["h"] = 0.0
		rec.erase("s")
		_hand.erase(id)
		main.outside.store[id] = rec
		ch._show("poses", id)
		return true
	return false


func _anywhere(id: String) -> bool:
	## Une petite place, le plus près possible de la maison.
	if not _hand.has(id):
		return true
	var h := _half(id)
	var cells := []
	for j in _n:
		for i in _n:
			if _hard[j * _n + i] == 0:
				var q := Vector2(i - DEMI, j - DEMI) * PAS
				cells.append([q.length() + (4.0 if q.y < -half.y else 0.0), q])
	cells.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k: Array in cells.slice(0, 700):
		if _put(id, k[1], 0.0):
			_block(k[1], h + Vector2(0.35, 0.35))
			return true
	return false


func _hedge_front(lost: Array) -> void:
	## Les clôtures qui restent bordent la cour, de chaque côté de l'allée.
	var l := _hedge_left.filter(func(id: String) -> bool: return _hand.has(id))
	l.sort_custom(func(a: String, b: String) -> bool: return _item(a) < _item(b) if _item(a) != _item(b) else a < b)
	var v := half.y + 0.75
	var u := half.x + 0.55
	var side := 0
	var reach := [0.0, 0.0]
	for id: String in l:
		var long := float(Db.items[_item(id)].rang)
		var ok := false
		for turn_ in 2:
			var s := 1.0 if side == 0 else -1.0
			var q := Vector2(s * (u + reach[side] + long * 0.5), v)
			if reach[side] < 6.0 and _free_at(q) and _put(id, q, 0.0):
				reach[side] += long
				ok = true
			side = 1 - side
			if ok:
				break
		if not ok:
			lost.append(id)


func _free_at(q: Vector2) -> bool:
	var i := roundi(q.x / PAS) + DEMI
	var j := roundi(q.y / PAS) + DEMI
	return i >= 0 and j >= 0 and i < _n and j < _n and (_hard[j * _n + i] == 0 or absf(q.x) < half.x + 7.0 and absf(q.y - half.y) < 1.3 and not _in_corner(q))


func _street(q: Vector2) -> bool:
	## La grand-rue ou la place du village.
	var D := main.world.data
	var p := at(q.x, q.y)
	var k := D.node(p.x, p.y)
	@warning_ignore("integer_division")
	return D.zone(p.x, p.y) == IslandData.Zone.CHEMIN and not Jeu.monde.chemins.has("%d,%d" % [k % D.n, k / D.n])


func _in_corner(q: Vector2, m := 0.0) -> bool:
	for k: Dictionary in _done:
		if absf(q.x - k.u) < k.ew * 0.5 + m and absf(q.y - k.v) < k.eh * 0.5 + m:
			return true
	return false


func _lamps(lost: Array) -> void:
	## Deux par deux le long de l'allée, puis aux coins de chaque ensemble.
	var l := _lamps_left.filter(func(id: String) -> bool: return _hand.has(id))
	var spots := []
	for k in 4:
		var row := []
		for s: float in [-1.0, 1.0]:
			var q := Vector2(s * 1.55, step.y + 0.9 + k * 2.3)
			if not _street(q):
				row.append(q)
		if row.size() < 2:
			break                        # l'allée rejoint la rue : plus loin, c'est la place de tout le monde
		spots.append_array(row)
	for m: Dictionary in _done:
		for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			spots.append(Vector2(float(m.u) + q.x * (float(m.ew) * 0.5 - 0.18), float(m.v) + q.y * (float(m.eh) * 0.5 - 0.18)))
	# les plus grands, et ceux que l'on a en double, passent d'abord : l'allée est symétrique
	var many := {}
	for id: String in l:
		many[_item(id)] = int(many.get(_item(id), 0)) + 1
	var tall := func(id: String) -> bool: return float(Db.items[_item(id)].get("h", 0.0)) > 0.75
	l.sort_custom(func(a: String, b: String) -> bool:
		var ka := (100 if tall.call(a) else 0) + (50 if int(many[_item(a)]) > 1 else 0) + mini(int(many[_item(a)]), 40)
		var kb := (100 if tall.call(b) else 0) + (50 if int(many[_item(b)]) > 1 else 0) + mini(int(many[_item(b)]), 40)
		return ka > kb if ka != kb else (_item(a) < _item(b) if _item(a) != _item(b) else a < b))
	for id: String in l:
		var ok := false
		for k in spots.size():
			if _put(id, spots[k], 0.0):
				spots.remove_at(k)
				ok = true
				break
		if not ok:
			lost.append(id)


func _dress_tables(lost: Array) -> void:
	## Un bouquet, un gâteau, une bougie : une jolie chose au milieu de chaque table qui n'a rien.
	for m: Dictionary in _done:
		if m.nom != "salon":
			continue
		for q: Array in m.l:
			var t: String = q[0]
			if not main.outside.store.has(t) or not Db.items[main.outside.store[t].i].has("surface") or not main.outside.passengers(t).is_empty():
				continue
			for id: String in lost.duplicate():
				if _hand.has(id) and _item(id) in SUR_LA_TABLE:
					_on_top(id, t)
					lost.erase(id)
					break


func _on_top(id: String, t: String) -> void:
	var o: Dictionary = main.outside.store[t]
	var rec: Dictionary = _hand[id]
	rec.x = o.x
	rec.z = o.z
	rec.r = o.r
	rec["h"] = float(Db.items[o.i].surface)
	rec["s"] = t
	_hand.erase(id)
	main.outside.store[id] = rec
	ch._show("poses", id)


func _follow(k: String, id: String, was: Dictionary) -> void:
	## Un petit objet suit le meuble sur lequel il est posé.
	if not main.outside.store.has(id):
		return
	var o0: Dictionary = was[id]
	var o1: Dictionary = main.outside.store[id]
	var rec: Dictionary = _hand[k]
	var t0 := Transform2D(-deg_to_rad(float(o0.r)), Vector2(o0.x, o0.z))
	var t1 := Transform2D(-deg_to_rad(float(o1.r)), Vector2(o1.x, o1.z))
	var q: Vector2 = t1 * (t0.affine_inverse() * Vector2(rec.x, rec.z))
	rec.x = snappedf(q.x, 0.01)
	rec.z = snappedf(q.y, 0.01)
	rec.r = fposmod(float(rec.r) + float(o1.r) - float(o0.r), 360.0)
	_hand.erase(k)
	main.outside.store[k] = rec
	ch._show("poses", k)


# --- les fleurs et la nature -----------------------------------------------------------------------------------------------------------

func _flowers_around(everywhere: bool) -> Array:
	## Les fleurs que le joueur a plantées autour de chez lui, et celles qui poussent là où l'on range.
	var out := []
	for id: String in Jeu.monde.fleurs:
		var o: Dictionary = Jeu.monde.fleurs[id]
		var p := Vector2(o.x, o.z)
		var q := _loc(p)
		if o.has("p") and (everywhere and p.distance_to(c) < 28.0 or p.distance_to(c) < RAYON) or _in_corner(q, 0.15) or absf(q.x) < 1.2 and q.y > half.y and q.y < half.y + 8.0:
			out.append(id)
	return out


func _flower_beds(ids: Array) -> void:
	## Deux massifs devant la maison, de chaque côté de la porte : trois rangs, par espèce et par couleur.
	var l := ids.filter(func(id: String) -> bool: return _hand.has(id))
	l.sort_custom(func(a: String, b: String) -> bool:
		var x: Dictionary = _hand[a]
		var y: Dictionary = _hand[b]
		return String(x.t) < String(y.t) if x.t != y.t else (int(x.c) < int(y.c) if int(x.c) != int(y.c) else a < b))
	var spots := []
	for k in 16:
		for row in 3:
			for s: float in [-1.0, 1.0]:
				spots.append(Vector2(s * (COULOIR + 0.45 + k * 0.5), half.y + 1.35 + row * 0.5))
	for k in range(16, 0, -1):               # au-delà, le long des côtés
		for s: float in [-1.0, 1.0]:
			spots.append(Vector2(s * (half.x + 0.95), half.y - k * 0.5))
	if l.is_empty():
		return
	spots = spots.filter(func(q: Vector2) -> bool: return not _in_corner(q, 0.1))
	for id: String in l:
		while not spots.is_empty() and not ch.free_for("fleur", Chantier.item_of("fleur", _hand[id]), at(spots[0].x, spots[0].y)):
			spots.pop_front()
		for k in mini(1, spots.size()):
			if _plant("fleurs", id, at(spots[k].x, spots[k].y)):
				spots.remove_at(k)
				break


func _plant(list: String, id: String, p: Vector2) -> bool:
	var rec: Dictionary = _hand[id]
	var kind := Chantier._kind_of_list(list)
	if not ch.free_for(kind, Chantier.item_of(kind, rec), p):
		return false
	rec.x = snappedf(p.x, 0.01)
	rec.z = snappedf(p.y, 0.01)
	_hand.erase(id)
	Jeu.monde[list][id] = rec
	ch._show(list, id)
	return true


func _step_away(list: String, id: String) -> void:
	## Un arbre, un buisson ou un rocher se retrouve juste à côté du coin que l'on a rangé.
	if not _hand.has(id):
		return
	var from := _loc(Vector2(_hand[id].x, _hand[id].z))
	for ring in range(1, 60):
		var n := mini(30, 6 + ring * 2)
		for k in n:
			var q := from + Vector2.from_angle(TAU * k / n) * ring * 0.4
			if absf(q.x) < COULOIR + 0.4 and q.y > 0.0 and q.y < 12.0 or _in_corner(q, 0.55) or q.abs().x < half.x + 1.2 and q.abs().y < half.y + 1.2:
				continue
			if _plant(list, id, at(q.x, q.y)):
				return


# --- les sols et les allées --------------------------------------------------------------------------------------------------------------

func _cell(p: Vector2, style: int, before: Dictionary) -> void:
	var D := main.world.data
	var q := D.node(p.x, p.y)
	if D.zones[q] not in [IslandData.Zone.HERBE, IslandData.Zone.SABLE, IslandData.Zone.CHEMIN] or D.heights[q] < 0.2:
		return
	@warning_ignore("integer_division")
	var key := "%d,%d" % [q % D.n, q / D.n]
	var was := int(Jeu.monde.chemins.get(key, -1))
	if was == style or D.zones[q] == IslandData.Zone.CHEMIN and was < 0:
		return                           # la grand-rue garde son pavé
	if not (before.chemins as Dictionary).has(key):
		before.chemins[key] = was
	if not ch._cur.chemins.has(key):
		ch._cur.chemins[key] = was
	main.terrain.set_cell(key, style)


func _floors(before: Dictionary) -> void:
	## Un plancher sous le salon, du sable sous les jeux.
	var D := main.world.data
	for m: Dictionary in _done:
		if m.sol < 0:
			continue
		var e := Vector2(m.w, m.h) * 0.5 + Vector2(0.42, 0.42)
		for a in range(-ceili(e.length() / D.step), ceili(e.length() / D.step) + 1):
			for b in range(-ceili(e.length() / D.step), ceili(e.length() / D.step) + 1):
				var mid := at(m.u, m.v)
				var node := (mid / D.step).round() * D.step + Vector2(a, b) * D.step
				var q := _loc(node) - Vector2(m.u, m.v)
				if absf(q.x) < e.x and absf(q.y) < e.y:
					_cell(node, m.sol, before)


func _paths(before: Dictionary) -> void:
	## De chaque coin, une allée toute droite rejoint celle de la maison.
	var D := main.world.data
	var here := step.y + 0.9
	for m: Dictionary in _done:
		var out := Vector2(m.u, float(m.v) + float(m.eh) * 0.5 + 0.15)
		var line := [out - Vector2(0, 0.35)]
		if out.y >= here - 0.6:
			line.append(Vector2(out.x, maxf(out.y + 0.35, here)))
			line.append(Vector2(0, maxf(out.y + 0.35, here)))
		else:
			var side := signf(out.x) * (half.x + 1.45)
			line.append(Vector2(out.x, out.y + 0.35))
			line.append(Vector2(side, out.y + 0.35))
			line.append(Vector2(side, here))
			line.append(Vector2(0, here))
		var trace := []
		var clear := true
		for i in line.size() - 1:
			var steps := maxi(1, ceili((line[i] as Vector2).distance_to(line[i + 1]) / 0.25))
			for s in steps + 1:
				var q: Vector2 = (line[i] as Vector2).lerp(line[i + 1], float(s) / steps)
				var p := at(q.x, q.y)
				if i > 0 and _in_corner(q, -0.35) or D.unfit(p.x, p.y) != "" or main.batiments.covers(p.x, p.y, 0.25):
					clear = false
				trace.append(p)
		if not clear:
			trace = _walk_way(at(out.x, out.y + 0.1))
		var seen := {}
		for p: Vector2 in trace:
			for a in range(-2, 3):
				for b in range(-2, 3):
					var node := (p / D.step).round() * D.step + Vector2(a, b) * D.step
					if node.distance_to(p) >= 0.62 or seen.has(node):
						continue
					seen[node] = true
					if not main.batiments.covers(node.x, node.y, 0.05) and not _in_corner(_loc(node), -0.30):
						_cell(node, Voirie.AUTO + Voirie.PAVE, before)


func _walk_way(from: Vector2) -> Array:
	## Le chemin à pied, du coin jusqu'à la première rue ou allée.
	var D := main.world.data
	var out := []
	var path: PackedVector2Array = main.walk.find_path(from, at(step.x, step.y + 0.2))
	var a := from
	for b: Vector2 in path:
		var steps := maxi(1, ceili(a.distance_to(b) / 0.25))
		for s in steps:
			var p := a.lerp(b, float(s) / steps)
			if out.size() > 4 and D.zone(p.x, p.y) == IslandData.Zone.CHEMIN:
				return out
			out.append(p)
		a = b
	return out


# --- remettre comme avant ----------------------------------------------------------------------------------------------------------------

static func can_go_back() -> bool:
	return Jeu.monde.has("avant_rangement")


func go_back() -> int:
	## Chaque chose retrouve la place qu'elle avait avant le rangement.
	if not can_go_back():
		return 0
	_look()
	var b: Dictionary = Jeu.monde.avant_rangement
	ch._begin()
	var n := 0
	for list: String in LISTES:
		var src := ch._store(list)
		var was: Dictionary = b.get(list, {})
		for id: String in was:
			ch._note(list, id)
			if src.has(id):
				ch._hide(list, id)
			else:
				var item: String = was[id].i if list == "poses" else Chantier.item_of(Chantier._kind_of_list(list), was[id])
				if Jeu.in_stock(item) <= 0:
					continue             # vendu ou offert depuis
				ch._note_reserve(item)
				Jeu.add_stock(item, -1)
			src[id] = (was[id] as Dictionary).duplicate(true)
			n += 1
		for id: String in was:
			if src.has(id):
				ch._show(list, id)
	for key: String in b.get("chemins", {}):
		ch._cur.chemins[key] = int(Jeu.monde.chemins.get(key, -1))
		main.terrain.set_cell(key, int(b.chemins[key]))
	Jeu.monde.erase("avant_rangement")
	_settle(b)
	ch._commit()
	Jeu.inventory_changed.emit()
	return n


func keep() -> void:
	## « Garder » : on oublie l'ancien désordre.
	Jeu.monde.erase("avant_rangement")
	ch._dirty = true
