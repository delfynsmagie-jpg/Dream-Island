class_name Terrain
extends Node3D
## Sol modifiable : chemins peints, falaises, rivières, relief retouché et ponts posés par le joueur.
## Les données tiennent dans la partie : « i,j » -> style de chemin, « i,j » -> centimètres ajoutés au relief,
## « i,j » -> niveau de l'eau en centimètres (0 : l'eau d'origine a été rebouchée).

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
	{"nom": "Terre battue", "son": "terre", "niv": 1}, {"nom": "Pavés ronds", "son": "pierre", "niv": 1},
	{"nom": "Briques", "son": "pierre", "niv": 1}, {"nom": "Planches", "son": "bois", "niv": 1},
	{"nom": "Dalles étoilées", "son": "pierre", "niv": 6}, {"nom": "Sable fin", "son": "sable", "niv": 2},
	{"nom": "Mosaïque", "son": "pierre", "niv": 5}, {"nom": "Gravier", "son": "terre", "niv": 3},
]
## hauteurs des étages : la plaine, puis trois terrasses
const ETAGES: Array[float] = [1.25, 3.15, 5.05, 6.95]
const DOUX := 0.75                   ## pente du raccord quand le sol n'est qu'un peu plus haut ou plus bas
const COTE := 70                     ## on ne remodèle ni la plage ni les falaises de bord de mer (décimètres)
const RETRAIT := 0.30                ## l'eau creusée affleure un peu sous l'herbe
const PONTS := {"pont_bois": {"nom": "Pont de bois", "prix": 200, "mat": {"bois": 8}, "niv": 3, "temps": 60}, "pont_pierre": {"nom": "Pont de pierre", "prix": 400, "mat": {"caillou": 18}, "niv": 4, "temps": 90}, "pont_lune": {"nom": "Pont de lune", "prix": 1200, "mat": {"bois": 10, "cristal": 1}, "niv": 8, "temps": 150}}

var world: IslandWorld
var walk: WalkMap
var data: IslandData
var lights: Lumieres
## le pont né avec l'île : il se déplace comme les autres, mais ne se construit pas
const PONT_ORIGINE := "pont_origine"
var bridges := {}

var _base: PackedFloat32Array
var _zones0: PackedByteArray         ## sols d'origine
var _zones: PackedByteArray          ## sols après falaises et rivières, avant les chemins
var _water0: PackedFloat32Array
var _flow0: PackedByteArray
var _mask: Image                     ## R = point remodelé, G = sable au bord de l'eau, B = plus de chemin d'origine
var _mask_tex: ImageTexture
var _ao: PackedByteArray
var _img: Image
var _tex: ImageTexture
var _tiles := {}                     ## tuile -> MeshInstance3D
var _slabs := {}                     ## dalle -> vrai si remplacée par des tuiles
var _paint_dirty := false
var _mask_dirty := false
var _had_water := false              ## l'île affichée avait des eaux creusées : à refaire en changeant de partie
var _todo := {}                      ## tuiles de sol à redessiner
var _todo_wet := {}                  ## tuiles d'eau à redessiner
var _todo_falls := false             ## cascades à chercher de nouveau
var _job := -1                       ## dessin en cours sur un autre cœur
var _box: Array = [null]


func setup(w: IslandWorld, wm: WalkMap, l: Lumieres) -> void:
	world = w
	walk = wm
	data = w.data
	lights = l
	_keep_original()
	_ao = FileAccess.get_file_as_bytes("res://data/ile_ao.bin")
	_fit()
	world.sol_mat.set_shader_parameter("motifs", load("res://assets/textures/chemins.png"))


func _fit() -> void:
	## Les deux images du sol (les chemins, les retouches) ont un point par point du terrain : une île plus grande ou plus petite a les siennes.
	if _img != null and _tex.get_width() == data.n:
		return
	_mask = Image.create(data.n, data.n, false, Image.FORMAT_RGB8)
	_mask_tex = ImageTexture.create_from_image(_mask)
	world.sol_mat.set_shader_parameter("retouches", _mask_tex)
	_img = Image.create(data.n, data.n, false, Image.FORMAT_RG8)
	_tex = ImageTexture.create_from_image(_img)
	world.sol_mat.set_shader_parameter("chemins", _tex)


func change(d: IslandData) -> void:
	## Une autre île s'affiche : on oublie les retouches et on repart de son relief à elle.
	_forget_job()
	for k in _tiles:
		_tiles[k].queue_free()
	_tiles.clear()
	_slabs.clear()
	data = d
	_keep_original()
	_fit()


func _keep_original() -> void:
	_base = data.heights.duplicate()
	_zones0 = data.zones.duplicate()
	_zones = data.zones.duplicate()
	_water0 = data.water.duplicate()
	_flow0 = data.flow.duplicate()
	data.base = _base


func load_world() -> void:
	## Remet le sol d'origine puis applique les retouches de l'île affichée.
	_forget_job()
	data.heights = _base.duplicate()
	_zones = _zones0.duplicate()
	data.zones = _zones.duplicate()
	data.water = _water0.duplicate()
	data.flow = _flow0.duplicate()
	_img.fill(Color(0, 0, 0))
	_streets()
	_mask.fill(Color(0, 0, 0))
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
	_straighten()
	for key in Jeu.monde.eau:
		data.water[_index(key)] = float(Jeu.monde.eau[key]) * 0.01 if int(Jeu.monde.eau[key]) > 0 else IslandData.SEC
	_plane_all()
	var wet: bool = not Jeu.monde.eau.is_empty()
	var changed := {}
	for list: Dictionary in [Jeu.monde.relief, Jeu.monde.eau]:
		for key in list:
			var c := _ij(key)
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					changed[c + Vector2i(dx, dy)] = true
	for c in changed:
		_reground(c)
	if not changed.is_empty():
		data.zones = _zones.duplicate()
		_mask_tex.update(_mask)
	world.sol_mat.set_shader_parameter("retouche", 0.0 if changed.is_empty() else 1.0)
	for key in Jeu.monde.chemins:
		_mark(_ij(key), int(Jeu.monde.chemins[key]))
	_flush()
	if wet:
		_user_flow()
	if wet or _had_water:
		await world.eaux.rebuild()
	_had_water = wet
	for key in Jeu.monde.relief:
		_want_slab(_slab_of(_ij(key)))
	await _draw_all()
	for id in Jeu.monde.ponts:
		put_bridge(id)


func _straighten() -> void:
	## Avant la 0.14, le bord d'une falaise s'étalait sur plusieurs points, d'où ses dents. Une seule fois par partie,
	## chaque point resté entre deux étages rejoint le plus proche ; rampes, collines et rives ne bougent pas.
	var w := Jeu.monde
	if int(w.get("net", 0)) > 0:
		return
	w["net"] = 1
	var next := {}
	for key: String in w.relief:
		var c := _ij(key)
		if c.x < 3 or c.y < 3 or c.x > data.n - 4 or c.y > data.n - 4 or w.eau.has(key):
			continue
		var k := c.y * data.n + c.x
		var h := data.heights[k]
		var under := -INF
		var above := INF
		var sheer := false
		for i in range(-2, 3):
			for j in range(-2, 3):
				var q := k + j * data.n + i
				var g := data.heights[q]
				var firm := g == _base[q]
				for e in ETAGES:
					firm = firm or absf(g - e) < 0.012
				if absi(i) + absi(j) == 1:
					sheer = sheer or absf(g - h) > 0.45
				if not firm:
					continue
				if g <= h + 0.012:
					under = maxf(under, g)
				if g >= h - 0.012:
					above = minf(above, g)
		if not sheer or under == -INF or above == INF or above - h < 0.02 or h - under < 0.02 or above - under < 0.8:
			continue
		var slope := false                # sur une rampe, le sol monte régulièrement d'un côté et reste égal de l'autre
		for o: int in [1, data.n]:
			var u := data.heights[k + o] - h
			var v := h - data.heights[k - o]
			var across := data.n if o == 1 else 1
			var x := data.heights[k + across]
			var y := data.heights[k - across]
			var edge := absf(maxf(x, y) - above) < 0.02 and h - minf(x, y) > 0.1 or absf(minf(x, y) - under) < 0.12 and maxf(x, y) - h > 0.1
			slope = slope or not edge and u * v > 0.0 and absf(u) > 0.03 and absf(v) > 0.03 and absf(u) < 0.45 and absf(v) < 0.45
		if not slope:
			next[key] = above if above - h < h - under else under
	for key: String in next:
		var k := _index(key)
		var cm := roundi((float(next[key]) - _base[k]) * 100.0)
		data.heights[k] = _base[k] + cm * 0.01
		if cm == 0:
			w.relief.erase(key)
		else:
			w.relief[key] = cm


func _plane_all() -> void:
	## Une seule fois par partie : les pics et les bouts de falaise laissés par les anciennes versions s'en vont (voir Rabot).
	var w := Jeu.monde
	if int(w.get("net", 0)) >= 2 or data.id() != "":
		return
	w["net"] = 2
	var near := {}
	for list: Dictionary in [w.relief, w.eau]:
		for key: String in list:
			var k := _index(key)
			for i in range(-3, 4):
				for j in range(-3, 4):
					near[k + j * data.n + i] = true
	if near.is_empty():
		return
	var r := Rabot.clean(data, _water0, near, COTE, 26, _planted)
	for k: int in r.sol:
		set_height("%d,%d" % [k % data.n, k / data.n], roundi((float(r.sol[k]) - _base[k]) * 100.0))
	for k: int in r.eau:
		set_water("%d,%d" % [k % data.n, k / data.n], _water_note(k, r.eau[k]))


func _flank0(k: int) -> bool:
	## Le flanc d'une falaise d'origine, loin des maisons, de l'eau d'origine et de la plage.
	var n := data.n
	if k < 6 * n + 6 or k >= n * n - 6 * n - 6 or _base[k] < 0.9:
		return false
	if absf(_base[k + 2] - _base[k - 2]) + absf(_base[k + 2 * n] - _base[k - 2 * n]) < 1.2:
		return false
	for o: int in [0, 4, -4, 4 * n, -4 * n]:
		if _water0[k + o] > IslandData.SEC or _base[k + o] < 0.6:
			return false
	return Batiments.at(pos_of(Vector2i(k % n, k / n)), 2.5).is_empty()


func _water_note(k: int, lv: float) -> Variant:
	## Ce que l'on écrit dans la partie pour ce niveau d'eau.
	return null if absf(lv - _water0[k]) < 0.006 else (roundi(lv * 100.0) if lv > IslandData.SEC else 0)


func _planted(k: int, wet: bool, to: float) -> bool:
	## Ce point porte-t-il quelque chose ? On n'inonde pas ce que le joueur a installé, et le sol d'une maison ou d'un bout de pont
	## ne bouge que pour revenir à la hauteur de la maison ou du pont.
	var p := pos_of(Vector2i(k % data.n, k / data.n))
	if wet and _busy_spot(p):
		return true
	var here := _things_near(p)
	for house: Dictionary in here.maisons:
		if Batiments.spans(house, p, 0.35):
			return _leaves(k, to, data.height(house.x, house.z))
	for o: Dictionary in here.ponts:
		if p.distance_to(Vector2(o.x, o.z)) < float(o.l) * 0.5 + 0.9:
			return _leaves(k, to, float(o.y) - 0.06)
	return false


func _leaves(k: int, to: float, level: float) -> bool:
	## Passer à cette hauteur éloignerait-il ce point du niveau de la maison ou du pont d'à côté ?
	return absf(to - level) > maxf(0.32, absf(data.heights[k] - level) - 0.40)


func _busy_spot(p: Vector2) -> bool:
	## Quelque chose est-il posé là ?
	for o: Array in _things_near(p).objets:
		if p.distance_squared_to(o[0]) < float(o[1]):
			return true
	return false


const COIN := 8.0
const VIDE := {"objets": [], "maisons": [], "ponts": []}
var _things := {}                    ## par carré de 8 m, ce qui est posé là. Le rabot le demande pour chaque point : relire toute l'île à chaque fois figeait l'image
var _things_at := -1                 ## l'image pour laquelle ce relevé est vrai


func _things_near(p: Vector2) -> Dictionary:
	if _things_at != Engine.get_process_frames():
		_list_things()
	return _things.get(Vector2i((p / COIN).floor()), VIDE)


func _list_things() -> void:
	## Range tout ce qui est posé sur l'île par carrés. Refait à chaque image, et au début de chaque rabotage.
	_things.clear()
	_things_at = Engine.get_process_frames()
	for list: String in ["poses", "arbres", "buissons", "rochers", "fleurs", "batiments", "ponts"]:
		for o: Dictionary in Jeu.monde.get(list, {}).values():
			if not o.has("x"):
				continue
			var c := Vector2(o.x, o.z)
			var reach := 1.0
			var wide := 1.0              # jusqu'où il peut compter, pour le retrouver depuis le carré d'à côté
			if list == "batiments":
				reach = 4.6
				wide = maxf(4.6, Batiments.half_of(o.b).length() + 1.0)
			elif list == "ponts":
				reach = float(o.l) * 0.5 + 1.0
				wide = reach
			var lo := Vector2i(((c - Vector2(wide, wide)) / COIN).floor())
			var hi := Vector2i(((c + Vector2(wide, wide)) / COIN).floor())
			for i in range(lo.x, hi.x + 1):
				for j in range(lo.y, hi.y + 1):
					var s := Vector2i(i, j)
					if not _things.has(s):
						_things[s] = {"objets": [], "maisons": [], "ponts": []}
					_things[s].objets.append([c, reach * reach])
					if list == "batiments" or list == "ponts":
						_things[s]["maisons" if list == "batiments" else "ponts"].append(o)


func plane(box: Rect2) -> Dictionary:
	## À la fin d'un geste : rabote les alentours ; rend les anciennes valeurs, pour l'annulation.
	_list_things()
	var near := _reworked(box)
	var out := {"relief": {}, "eau": {}}
	for tour in 4:
		if near.is_empty():
			break
		var r := Rabot.clean(data, _water0, near, COTE, 12, _planted)
		var next := {}
		var wet := {}
		for k: int in r.sol:
			next[Vector2i(k % data.n, k / data.n)] = r.sol[k]
		for k: int in r.eau:
			wet[Vector2i(k % data.n, k / data.n)] = r.eau[k]
		var old := _apply(next, wet)
		for w: String in old:
			for key: String in old[w]:
				if not out[w].has(key):
					out[w][key] = old[w][key]
		# ce qui vient de changer tout au bord de ce que l'on regardait laissait un trou, ou de l'eau en l'air, un pas plus loin : on y regarde aussi
		var more := {}
		for w: Dictionary in [old.relief, old.eau]:
			for key: String in w:
				var k := _index(key)
				if near.has(k + 2) and near.has(k - 2) and near.has(k + data.n * 2) and near.has(k - data.n * 2):
					continue
				for a in range(-3, 4):
					for b in range(-3, 4):
						more[k + b * data.n + a] = true
		near = more
	return out


func _reworked(box: Rect2) -> Dictionary:
	## Les points remodelés de ce rectangle, et ceux qui en sont à trois pas. Seuls les points du bord s'étendent : ceux du milieu n'ajouteraient rien.
	var lo := node_at(box.position).max(Vector2i(5, 5))
	var hi := node_at(box.end).min(Vector2i(data.n - 6, data.n - 6))
	var near := {}
	if hi.x < lo.x or hi.y < lo.y:
		return near
	var w := hi.x - lo.x + 3             # une marge d'un point tout autour
	var made := PackedByteArray()
	made.resize(w * (hi.y - lo.y + 3))
	for j in range(lo.y, hi.y + 1):
		var at := (j - lo.y + 1) * w + 1
		for k in range(j * data.n + lo.x, j * data.n + hi.x + 1):
			if absf(data.heights[k] - _base[k]) >= 0.004 or absf(data.water[k] - _water0[k]) >= 0.004:
				made[at] = 1
			at += 1
	for j in range(lo.y, hi.y + 1):
		for i in range(lo.x, hi.x + 1):
			var at := (j - lo.y + 1) * w + i - lo.x + 1
			if made[at] == 0:
				continue
			var k := j * data.n + i
			near[k] = true
			if made[at - 1] + made[at + 1] + made[at - w] + made[at + w] + made[at - w - 1] + made[at - w + 1] + made[at + w - 1] + made[at + w + 1] == 8:
				continue
			for a in range(-3, 4):
				for b in range(-3, 4):
					near[k + b * data.n + a] = true
	return near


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
	return Voirie.style(int(Jeu.monde.chemins.get("%d,%d" % [c.x, c.y], -1)))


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


func can_pave(c: Vector2i) -> bool:
	## Un chemin peut-il passer par ce point de grille ?
	var k := c.y * data.n + c.x
	return _zones[k] in [IslandData.Zone.HERBE, IslandData.Zone.CHEMIN, IslandData.Zone.SABLE] and data.heights[k] >= 0.2 and data.water[k] <= IslandData.SEC


func set_cell(key: String, style: int) -> void:
	## Remet un point de chemin tel quel (annulation).
	if style < 0:
		Jeu.monde.chemins.erase(key)
	else:
		Jeu.monde.chemins[key] = style


func _streets() -> void:
	## Les rues d'une ville sont dessinées d'avance : on les copie d'un bloc. Autour, le style déborde d'une case, sans tracé,
	## pour que le bord reste net.
	if not data.town():
		return
	var b := PackedByteArray()
	b.resize(data.n * data.n * 2)
	for k in data.streets.size():
		var s := data.streets[k]
		if s == 0:
			continue
		b[k * 2] = 255
		b[k * 2 + 1] = s * 8
		for d: int in [-1, 1, -data.n, data.n]:
			var q := k + d
			if q >= 0 and q < data.streets.size() and data.streets[q] == 0:
				b[q * 2 + 1] = s * 8
	_img = Image.create_from_data(data.n, data.n, false, Image.FORMAT_RG8, b)


func repaint_all() -> void:
	_img.fill(Color(0, 0, 0))
	_streets()
	data.zones = _zones.duplicate()
	for key in Jeu.monde.chemins:
		_mark(_ij(key), int(Jeu.monde.chemins[key]))
	_flush()


func repaint_keys(keys: Array) -> void:
	## Redessine les chemins autour de ces points-là seulement : toute l'île d'un coup, c'est un dixième de seconde.
	if data.town() or keys.size() > 2000:
		repaint_all()
		return
	var squares := {}
	for key: String in keys:
		var c := _ij(key)
		var s := c / 16
		squares[s] = (squares[s] as Rect2i).expand(c) if squares.has(s) else Rect2i(c, Vector2i.ZERO)
	for s: Vector2i in squares:
		var r: Rect2i = squares[s]
		_repaint(Rect2i(r.position - Vector2i.ONE, r.size + Vector2i(3, 3)))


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
	if _zones[c.y * data.n + c.x] in [IslandData.Zone.EAU, IslandData.Zone.ROCHE]:
		return                           # le chemin attend sous l'eau ou contre la falaise
	style = Voirie.style(style)         # une allée tracée par le jeu se dessine comme une autre
	if style == ERASER and _zones[c.y * data.n + c.x] == IslandData.Zone.BERGE:
		return                           # l'herbe repeinte ne recouvre pas le sable d'une nouvelle rive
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
	world.sol_mat.set_shader_parameter("peint", 1.0 if not Jeu.monde.chemins.is_empty() or data.town() else 0.0)
	_paint_dirty = false


func _process(_delta: float) -> void:
	if _paint_dirty:
		_flush()
	if _mask_dirty:
		_mask_dirty = false
		_mask_tex.update(_mask)
		world.sol_mat.set_shader_parameter("retouche", 1.0)
	if _job >= 0 and WorkerThreadPool.is_task_completed(_job):
		_deliver()
	if _job < 0 and not (_todo.is_empty() and _todo_wet.is_empty() and not _todo_falls):
		_send()


# --- dessin sur un autre cœur ---------------------------------------------------------------------------
# Le doigt change des nombres ; les maillages se font à côté, avec une copie figée de l'île, et arrivent une
# ou deux images plus tard. Rien ne se fige, même sur un petit téléphone.

func _send() -> void:
	var d := data.frozen()
	var ao := _ao
	var water0 := _water0
	var soil := _todo.keys()
	var wet := _todo_wet
	var falls := world.eaux.falls.duplicate()
	var again := _todo_falls
	_todo = {}
	_todo_wet = {}
	_todo_falls = false
	var out: Array = [null]
	_box = out
	_job = WorkerThreadPool.add_task(func() -> void: out[0] = Relief.work(d, ao, water0, int(TILE / d.step), soil, wet, falls, again), true, "Relief")


func _deliver() -> void:
	## Le dessin est prêt : on l'accroche.
	WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1
	var r: Dictionary = _box[0]
	_box = [null]
	for t: Vector2i in r.sol:
		_show_tile(t, r.sol[t])
	for s: Vector2i in _slabs:
		if not _slabs[s] and _covered(s):
			_slabs[s] = true
			_slab_node(s).visible = false        # la dalle d'origine s'efface quand ses quatre tuiles sont là
	for t: Vector2i in r.eau:
		world.eaux.show_surface(t, r.eau[t])
	if r.chutes != null:
		world.eaux.show_falls(r.chutes)


func finish() -> void:
	## Termine tout de suite le dessin en attente (essais, photos, fin de partie).
	while _job >= 0 or not (_todo.is_empty() and _todo_wet.is_empty() and not _todo_falls):
		if _job < 0:
			_send()
		_deliver()


func _draw_all() -> void:
	## Au chargement : on attend que tout soit dessiné, en laissant passer les images.
	while Souffle.on and (_job >= 0 or not (_todo.is_empty() and _todo_wet.is_empty() and not _todo_falls)):
		if _job < 0:
			_send()
		if WorkerThreadPool.is_task_completed(_job):
			_deliver()
		else:
			await Souffle.wait()
	finish()


func _forget_job() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
	_job = -1
	_box = [null]
	_todo = {}
	_todo_wet = {}
	_todo_falls = false


func _exit_tree() -> void:
	_forget_job()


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
		_after_shape(c - Vector2i(r, r), c + Vector2i(r, r), false)
	return before


func _soft(k: int) -> bool:
	return _zones[k] in [IslandData.Zone.HERBE, IslandData.Zone.CHEMIN, IslandData.Zone.SABLE] and _base[k] > 0.5 and data.water[k] <= IslandData.SEC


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
	_after_shape(lo, hi, true)


func _refresh_ground(lo: Vector2i, hi: Vector2i) -> void:
	## Refait les tuiles d'un rectangle de points ; le tracé lissé des falaises regarde un peu plus loin.
	lo -= Vector2i(5, 5)
	hi += Vector2i(5, 5)
	var s0 := _slab_of(lo)
	var s1 := _slab_of(hi)
	for i in range(s0.x, s1.x + 1):
		for j in range(s0.y, s1.y + 1):
			_want_slab(Vector2i(i, j))
	var a := Vector2i((Vector2(lo) * data.step / TILE).floor())
	var b := Vector2i((Vector2(hi) * data.step / TILE).floor())
	for i in range(a.x, b.x + 1):
		for j in range(a.y, b.y + 1):
			if _slabs.has(Vector2i((Vector2(i, j) * TILE / SLAB).floor())):
				_todo[Vector2i(i, j)] = true
	var mid := (lo + hi) / 2
	reshaped.emit(pos_of(mid), maxi(hi.x - lo.x, hi.y - lo.y) * 0.5 * data.step)


func _want_slab(s: Vector2i) -> void:
	## La dalle d'origine, simplifiée, laissera la place à quatre tuiles régulières.
	if _slabs.has(s) or _slab_node(s) == null:
		return
	_slabs[s] = false
	for t in _tiles_of(s):
		_todo[t] = true


func _tiles_of(s: Vector2i) -> Array[Vector2i]:
	return [s * 2, s * 2 + Vector2i(1, 0), s * 2 + Vector2i(0, 1), s * 2 + Vector2i(1, 1)]


func _covered(s: Vector2i) -> bool:
	return _tiles_of(s).all(func(t: Vector2i) -> bool: return _tiles.has(t))


func _show_tile(t: Vector2i, arr: Array) -> void:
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


# --- falaises, rivières et rampes -------------------------------------------------------------------------

func map_image() -> Image:
	## Ce que le joueur a changé, vu du ciel : un pixel par point. Rien si l'île est encore d'origine.
	if Jeu.monde.relief.is_empty() and Jeu.monde.eau.is_empty() and Jeu.monde.chemins.is_empty():
		return null
	var im := Image.create(data.n, data.n, false, Image.FORMAT_RGBA8)
	var paths: Array[Color] = [Color("#e6c48f"), Color("#cfc8d8"), Color("#d98f73"), Color("#c99a68"), Color("#dcd3ee"), Color("#f2dca4"), Color("#9ed3d6"), Color("#c8c2cc")]
	for list: Dictionary in [Jeu.monde.relief, Jeu.monde.eau, Jeu.monde.chemins]:
		for key in list:
			var c := _ij(key)
			var k := c.y * data.n + c.x
			var h := data.heights[k]
			var col := Color("#a9da83").lerp(Color("#6fb573"), clampf((h - 1.0) / 6.5, 0.0, 1.0))
			if data.water[k] > IslandData.SEC:
				col = Color("#7cc9e4")
			elif _zones[k] == IslandData.Zone.ROCHE:
				col = Color("#b9aed0")
			elif int(Jeu.monde.chemins.get(key, -1)) in range(paths.size()):
				col = paths[int(Jeu.monde.chemins[key])]
			im.set_pixelv(c, col)
	return im


func editable(k: int) -> bool:
	## La plage et la côte gardent leur forme ; tout l'intérieur de l'île se remodèle.
	return data.coast.size() == _base.size() and data.coast[k] >= COTE


func _reground(c: Vector2i) -> void:
	## Nature du sol d'un point après falaises et rivières, et retouche de son dessin.
	if c.x < 1 or c.y < 1 or c.x > data.n - 2 or c.y > data.n - 2:
		return
	var n := data.n
	var k := c.y * n + c.x
	var mod := absf(data.heights[k] - _base[k]) > 0.004 or data.water[k] != _water0[k]
	var near := 0.0
	var close := mod
	for o in SIDES:
		var q := k + o.y * n + o.x
		if data.water[q] > IslandData.SEC and absf(data.heights[k] - data.water[q]) < Relief.BERGE:      # pas de sable en haut d'une falaise
			near = maxf(near, 0.92 if o.x == 0 or o.y == 0 else 0.78)
		close = close or absf(data.heights[q] - _base[q]) > 0.004 or data.water[q] != _water0[q]
	var wet := data.water[k] > IslandData.SEC
	var steep := Vector2(data.heights[k + 1] - data.heights[k - 1], data.heights[k + n] - data.heights[k - n]).length() / (2.0 * data.step)
	var z := _zones0[k]
	if close:
		if wet:
			z = IslandData.Zone.EAU
		elif steep > 1.0:
			z = IslandData.Zone.ROCHE
		elif near > 0.0:
			z = IslandData.Zone.BERGE
		elif z in [IslandData.Zone.EAU, IslandData.Zone.BERGE, IslandData.Zone.ROCHE]:
			z = IslandData.Zone.HERBE if data.heights[k] > 0.0 else IslandData.Zone.EAU
	_zones[k] = z
	var moved := absf(data.heights[k] - _base[k]) > 0.55
	if close and not wet and near == 0.0 and c.x > 2 and c.y > 2 and c.x < n - 3 and c.y < n - 3:
		# deuxième rang : le sable s'efface en douceur au lieu de suivre les carreaux de la grille
		for o: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var q := k + o.y * n + o.x
			if data.water[q] > IslandData.SEC and absf(data.heights[k] - data.water[q]) < Relief.BERGE:
				near = 0.40
	# le flanc d'une falaise d'origine que l'on n'a pas touché garde sa pierre : sinon un coin d'herbe s'ouvrait entre elle et la paroi neuve
	var old := not mod and near == 0.0 and _zones0[k] == IslandData.Zone.ROCHE
	_mask.set_pixelv(c, Color(1.0 if close and not old else 0.0, 1.0 if wet else near, 1.0 if close and (wet or steep > 1.0 or moved or near > 0.0) else 0.0))


func set_water(key: String, v: Variant) -> void:
	## Niveau de l'eau d'un point : centimètres, 0 pour reboucher, null pour l'eau d'origine.
	var k := _index(key)
	if v == null:
		Jeu.monde.eau.erase(key)
		data.water[k] = _water0[k]
	else:
		Jeu.monde.eau[key] = int(v)
		data.water[k] = float(v) * 0.01 if int(v) > 0 else IslandData.SEC


func _apply(next: Dictionary, wet: Dictionary) -> Dictionary:
	## Écrit de nouvelles hauteurs et de nouveaux niveaux d'eau ; rend les anciens, pour l'annulation.
	var out := {"relief": {}, "eau": {}}
	var lo := Vector2i(9999, 9999)
	var hi := Vector2i(-1, -1)
	var moved := {}
	for c: Vector2i in next:
		var k: int = c.y * data.n + c.x
		if absf(float(next[c]) - data.heights[k]) < 0.0065:
			continue
		var key := "%d,%d" % [c.x, c.y]
		out.relief[key] = int(Jeu.monde.relief.get(key, 0))
		set_height(key, roundi((float(next[c]) - _base[k]) * 100.0))
		moved[c] = true
		lo = lo.min(c)
		hi = hi.max(c)
	for c: Vector2i in wet:
		var k: int = c.y * data.n + c.x
		var w: float = wet[c]
		if absf(w - data.water[k]) < 0.004:
			continue
		var key := "%d,%d" % [c.x, c.y]
		out.eau[key] = Jeu.monde.eau.get(key)
		set_water(key, null if absf(w - _water0[k]) < 0.006 else (roundi(w * 100.0) if w > IslandData.SEC else 0))
		moved[c] = true
		lo = lo.min(c)
		hi = hi.max(c)
	if hi.x >= 0:
		_after_shape(lo, hi, not out.eau.is_empty(), moved)
	return out


func _after_shape(lo: Vector2i, hi: Vector2i, water: bool, moved := {}) -> void:
	## Remet d'accord sols, dessins, maillages et eau dans un rectangle de points ; moved : les seuls qui ont changé, s'ils sont connus.
	if moved.is_empty():
		for i in range(lo.x - 2, hi.x + 3):
			for j in range(lo.y - 2, hi.y + 3):
				_reground(Vector2i(i, j))
	else:
		var around := {}
		for c: Vector2i in moved:
			for i in range(-2, 3):
				for j in range(-2, 3):
					around[c + Vector2i(i, j)] = true
		for c: Vector2i in around:
			_reground(c)
	_mask_dirty = true
	_repaint(Rect2i(lo - Vector2i(2, 2), hi - lo + Vector2i(5, 5)))
	_refresh_ground(lo, hi)
	if water or not _wet_near(lo, hi).is_empty():
		for t: Vector2i in EauDouce.tiles_in(lo, hi):
			_todo_wet[t] = true
		_had_water = true


func _wet_near(lo: Vector2i, hi: Vector2i) -> Array:
	for i in range(maxi(lo.x - 3, 0), mini(hi.x + 4, data.n)):
		for j in range(maxi(lo.y - 3, 0), mini(hi.y + 4, data.n)):
			if data.water[j * data.n + i] > IslandData.SEC:
				return [Vector2i(i, j)]
	return []


func settle_water() -> void:
	## À la fin d'un geste : courant, cascades et poissons.
	_user_flow()
	_todo_falls = true


func _along(a: Vector2, b: Vector2, r: float) -> Dictionary:
	## Points de grille à moins de r mètres d'un trait : point -> distance.
	var out := {}
	var lo := node_at(a.min(b) - Vector2(r, r))
	var hi := node_at(a.max(b) + Vector2(r, r))
	for i in range(maxi(lo.x, 2), mini(hi.x, data.n - 3) + 1):
		for j in range(maxi(lo.y, 2), mini(hi.y, data.n - 3) + 1):
			var c := Vector2i(i, j)
			var q := pos_of(c)
			var d := q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)) if a != b else q.distance_to(a)
			if d <= r:
				out[c] = d
	return out


func _band(a: Vector2, b: Vector2, radius: float, margin: float) -> Dictionary:
	## Points le long d'un trait : point -> distance au bord de la bande, négative dedans.
	var out := _along(a, b, radius + margin)
	for c: Vector2i in out:
		out[c] -= radius
	return out


func inside(poly: PackedVector2Array, margin: float) -> Dictionary:
	## Points d'un contour fermé, et de ses abords : point -> distance au bord, négative dedans.
	var out := {}
	for k in poly.size():
		var some := _along(poly[k], poly[(k + 1) % poly.size()], margin)
		for c: Vector2i in some:
			out[c] = minf(out.get(c, INF), some[c])
	var lo := poly[0]
	var hi := poly[0]
	for v in poly:
		lo = lo.min(v)
		hi = hi.max(v)
	var c0 := node_at(lo)
	var c1 := node_at(hi)
	for i in range(maxi(c0.x, 2), mini(c1.x, data.n - 3) + 1):
		for j in range(maxi(c0.y, 2), mini(c1.y, data.n - 3) + 1):
			var c := Vector2i(i, j)
			if Geometry2D.is_point_in_polygon(pos_of(c), poly):
				out[c] = -maxf(0.01, out.get(c, margin))
	return out


func cliff(a: Vector2, b: Vector2, level: int, radius: float, blocked := Callable()) -> Dictionary:
	return raise(_band(a, b, radius, 0.9), ETAGES[level], blocked)


func raise(near: Dictionary, target: float, blocked := Callable()) -> Dictionary:
	## Met une zone à la hauteur d'un étage ; ses bords tombent à pic. Un sol à peine plus haut
	## ou plus bas se raccorde en pente douce, et les fentes d'un seul point entre deux gestes se referment.
	var next := {}
	var wet := {}
	for c: Vector2i in near.keys():
		var k := c.y * data.n + c.x
		var d := maxf(near[c], 0.0)
		var h := data.heights[k]
		if absf(h - target) < 0.0065 and data.water[k] <= IslandData.SEC:
			continue
		if not editable(k) or (blocked.is_valid() and blocked.call(pos_of(c), target if d <= 0.0 else INF)):
			near.erase(c)
			continue
		if d <= 0.0:
			next[c] = target
			if data.water[k] > IslandData.SEC:
				wet[c] = IslandData.SEC
		elif absf(h - target) < 0.62 and data.water[k] <= IslandData.SEC:
			var soft := clampf(h, target - d * DOUX, target + d * DOUX)
			if absf(soft - h) > 0.0065:
				next[c] = soft
	if next.is_empty():
		return _apply(next, wet)
	var around := _around(next, near)
	for c: Vector2i in around:
		if next.has(c) or data.water[c.y * data.n + c.x] > IslandData.SEC:
			continue
		for o: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			if absf(_planned(next, c + o) - target) < 0.02 and absf(_planned(next, c - o) - target) < 0.02:
				next[c] = target
				break
	_trim(next, around)
	return _apply(next, wet)


func _around(some: Dictionary, near: Dictionary) -> Dictionary:
	## Points à moins de deux pas de ceux qui changent, parmi ceux que le geste a le droit de toucher.
	var out := {}
	for c: Vector2i in some:
		for i in range(-2, 3):
			for j in range(-2, 3):
				var q := c + Vector2i(i, j)
				if near.has(q):
					out[q] = true
	return out


func _trim(next: Dictionary, near: Dictionary) -> void:
	## Une arête large d'un seul point ne tient pas debout : elle descend au niveau de ses voisins.
	var cut := {}
	for c: Vector2i in near:
		var h := _planned(next, c)
		if h == _base[c.y * data.n + c.x]:
			continue
		for o: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			var a := _planned(next, c + o)
			var b := _planned(next, c - o)
			if h - a > Relief.MUR and h - b > Relief.MUR:
				cut[c] = maxf(a, b)
				break
	next.merge(cut, true)


func _planned(next: Dictionary, c: Vector2i) -> float:
	return next[c] if next.has(c) else data.heights[c.y * data.n + c.x]


func water_levels(points: PackedVector2Array, reach: float) -> PackedFloat32Array:
	## Le niveau de l'eau tout au long d'un trait, décidé d'avance : un trait qui rejoint une rivière ou un étang prend son niveau dès le début,
	## au lieu de finir par une marche dans l'eau. Là où le sol change vraiment de hauteur, le niveau change aussi : ce sera une cascade.
	var out := PackedFloat32Array()
	var known: Array[bool] = []
	var cur := INF
	for p in points:
		var near := [false]
		var own := water_level(p, reach, near)
		var g := data.height(p.x, p.y)
		if near[0] or cur == INF or absf(cur + RETRAIT - g) >= 0.80:
			cur = own
		out.append(cur)
		known.append(near[0])
	cur = INF
	for k in range(points.size() - 1, -1, -1):
		if not known[k] and cur != INF and absf(cur + RETRAIT - data.height(points[k].x, points[k].y)) < 0.80 and absf(out[k] - cur) <= EauDouce.DROP:
			out[k] = cur
		cur = out[k]
	return out


func water_level(p: Vector2, reach: float, near_one := []) -> float:
	## Niveau que prendrait l'eau creusée ici : celui de l'eau voisine (near_one[0] devient vrai), sinon juste sous l'herbe.
	var k := data.node(p.x, p.y)
	if not near_one.is_empty():
		near_one[0] = data.water[k] > IslandData.SEC
	if data.water[k] > IslandData.SEC:
		return data.water[k]
	var g := data.heights[k]
	var best := g - RETRAIT
	var found := -1.0
	var bd := 1e9
	var near := _along(p, p, reach)
	for c: Vector2i in near:
		var q := c.y * data.n + c.x
		var w := data.water[q]
		if w > IslandData.SEC and absf(w + RETRAIT - g) < 0.80 and near[c] < bd:
			bd = near[c]
			found = w
		elif w <= IslandData.SEC and absf(data.heights[q] - g) < 0.40:
			best = minf(best, data.heights[q] - RETRAIT * 0.7)
	if not near_one.is_empty():
		near_one[0] = found >= 0.0
	return best if found < 0.0 else found


func dig(a: Vector2, b: Vector2, radius: float, blocked := Callable(), level := INF) -> Dictionary:
	return soak(_band(a, b, radius, 1.4), water_level(b, radius + 1.0) if level == INF else level, blocked)


func hillside(k: int) -> bool:
	## Le flanc d'une colline ou d'une falaise d'origine : trop en pente pour garder de l'eau à plat. Le bord net d'un étage, lui, n'en est pas un.
	var hs := data.heights
	var n := data.n
	if k < 2 * n + 2 or k >= n * n - 2 * n - 2:
		return true
	if Vector2(hs[k + 2] - hs[k - 2], hs[k + 2 * n] - hs[k - 2 * n]).length() < 1.05:
		return false
	for o: int in [1, n]:
		for e in range(-2, 2):
			if absf(hs[k + o * (e + 1)] - hs[k + o * e]) > Relief.MUR * 1.3:
				return false
	return true


func soak(near: Dictionary, lv: float, blocked := Callable()) -> Dictionary:
	## Creuse une rivière ou un bassin dans cette zone. Le fond descend en pente régulière depuis la rive :
	## le bord de l'eau reste une belle courbe, sans marches.
	var next := {}
	var wet := {}
	var after := data.water.duplicate()
	for c: Vector2i in near.keys():
		var k := c.y * data.n + c.x
		var h := data.heights[k]
		var old := data.water[k]
		# un autre étage : la falaise reste, c'est elle qui fera la cascade
		if not editable(k) or (blocked.is_valid() and blocked.call(pos_of(c))) or absf((old if old > IslandData.SEC else h) - lv) > (0.80 if old > IslandData.SEC else 1.05) or old <= IslandData.SEC and hillside(k):
			near.erase(c)
			continue
		if near[c] <= 0.0 and old <= IslandData.SEC:
			wet[c] = lv
			after[k] = lv
	# près de la plage, le sol ne se remodèle pas : si la rive ne peut pas retenir l'eau, l'eau recule d'un pas
	for tour in 8:
		var back: Array[Vector2i] = []
		for c: Vector2i in wet:
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := (c.y + o.y) * data.n + c.x + o.x
				if not near.has(c + o) and after[q] <= IslandData.SEC and data.heights[q] < lv - 0.06 and data.heights[q] > lv - 0.9:
					back.append(c)
					break
		for c in back:
			wet.erase(c)
			after[c.y * data.n + c.x] = IslandData.SEC
		if back.is_empty():
			break
	for c: Vector2i in _around(wet, near):      # seules les rives proches de l'eau nouvelle bougent
		var k := c.y * data.n + c.x
		var s := Relief.bank(after, data.n, k).z * data.step
		if after[k] > IslandData.SEC:
			next[c] = minf(data.heights[k], after[k] - _depth(s))
		elif s > -0.8 or after[k + 1] > IslandData.SEC or after[k - 1] > IslandData.SEC or after[k + data.n] > IslandData.SEC or after[k - data.n] > IslandData.SEC:
			# la rive : jamais plus haute que la pente voulue, ni si basse que l'eau déborderait
			var up := maxf(0.04, -0.06 - 0.95 * s)
			next[c] = clampf(data.heights[k], lv + minf(up, RETRAIT * 0.6), lv + up)
	return _apply(next, wet)


static func _depth(s: float) -> float:
	## Profondeur de l'eau à s mètres de la rive.
	return clampf(0.08 + 0.95 * s, 0.16, 0.58)


func fill(a: Vector2, b: Vector2, radius: float, blocked := Callable()) -> Dictionary:
	return dry(_band(a, b, radius, 1.4), blocked)


func sharpen(near: Dictionary, blocked := Callable()) -> Dictionary:
	## Avant un trait qui entaille une falaise d'origine : ici, son flanc en pente devient un bord net, le haut d'un côté, le pied de l'autre,
	## chacun à la hauteur du sol voisin. L'eau va ainsi jusqu'au bord et tombe d'un seul coup, et aucun pilier de pierre ne reste debout.
	var next := {}
	var n := data.n
	for c: Vector2i in near:
		var k := c.y * n + c.x
		if data.heights[k] != _base[k] or data.water[k] > IslandData.SEC or not editable(k) or not _flank0(k) or blocked.is_valid() and blocked.call(pos_of(c)):
			continue
		var e := _edges0(k)
		if e.y - e.x > 1.5:
			next[c] = e.y if _base[k] > (e.x + e.y) * 0.5 else e.x
	return _apply(next, {})


func _edges0(k: int) -> Vector2:
	## Le pied et le haut de la falaise d'origine, autour de ce point.
	var e := Vector2(_base[k], _base[k])
	for j in range(-5, 6):
		for q in range(k + j * data.n - 5, k + j * data.n + 6):
			e = Vector2(minf(e.x, _base[q]), maxf(e.y, _base[q]))
	return Vector2(maxf(e.x, 0.9), e.y)


func restore(near: Dictionary, blocked := Callable()) -> Dictionary:
	## Rend à cette zone le sol et l'eau du tout début.
	var next := {}
	var wet := {}
	for c: Vector2i in near:             # le bord net qu'un trait avait donné à la falaise (sharpen) redevient sa pente, si plus rien ne le touche
		var k := c.y * data.n + c.x
		if near[c] <= 0.0 or data.heights[k] == _base[k] or data.water[k] > IslandData.SEC or not _flank0(k) or blocked.is_valid() and blocked.call(pos_of(c), _base[k]):
			continue
		var alone := true
		for j in range(-3, 4):
			for i in range(-3, 4):
				var o := c + Vector2i(i, j)
				var q := o.y * data.n + o.x
				alone = alone and (absf(data.heights[q] - _base[q]) < 0.004 and data.water[q] == _water0[q] or near.get(o, 9.0) <= 0.0 or data.water[q] <= IslandData.SEC and _flank0(q))
		if alone:
			next[c] = _base[k]
	for c: Vector2i in near:
		var k := c.y * data.n + c.x
		if near[c] > 0.0 or not editable(k) or (blocked.is_valid() and blocked.call(pos_of(c), _base[k])):
			continue
		if absf(data.heights[k] - _base[k]) > 0.004:
			next[c] = _base[k]
		if absf(data.water[k] - _water0[k]) > 0.004:
			wet[c] = _water0[k]
	return _apply(next, wet)


func dry(near: Dictionary, blocked := Callable()) -> Dictionary:
	## Rebouche l'eau de cette zone, remet le sol à hauteur de berge et redonne une belle rive à ce qui reste.
	var next := {}
	var wet := {}
	var lv := IslandData.SEC
	for c: Vector2i in near:
		if near[c] <= 0.6:
			lv = maxf(lv, data.water[c.y * data.n + c.x])
	if lv <= IslandData.SEC:
		return {"relief": {}, "eau": {}}
	var after := data.water.duplicate()
	for c: Vector2i in near.keys():
		var k := c.y * data.n + c.x
		var w := data.water[k]
		if not editable(k) or (blocked.is_valid() and blocked.call(pos_of(c))) or (w > IslandData.SEC and absf(w - lv) > 0.8) or Relief.bank(data.water, data.n, k).z < -1.6:
			near.erase(c)
			continue
		if w > IslandData.SEC and near[c] <= 0.0:
			wet[c] = IslandData.SEC
			after[k] = IslandData.SEC
	for c: Vector2i in near:
		var k := c.y * data.n + c.x
		var h := data.heights[k]
		var s := Relief.bank(after, data.n, k).z * data.step
		if after[k] > IslandData.SEC:
			next[c] = maxf(h, after[k] - _depth(s))
		elif wet.has(c) or h > lv - 0.45 and h < lv + RETRAIT:
			next[c] = maxf(h, lv + minf(RETRAIT, maxf(0.04, -0.06 - 0.95 * s)))
	return _apply(next, wet)


func ramp(a: Vector2, b: Vector2, radius: float, blocked := Callable()) -> Dictionary:
	## Rampe douce entre deux points de hauteurs différentes. { "non": raison } si c'est impossible.
	var ha := data.height(a.x, a.y)
	var hb := data.height(b.x, b.y)
	var l := a.distance_to(b)
	if data.level(a.x, a.y) > IslandData.SEC or data.level(b.x, b.y) > IslandData.SEC:
		return {"non": "Une rampe commence et finit au sec"}
	if absf(ha - hb) < 0.6:
		return {"non": "Trace la rampe du bas vers le haut d'une falaise"}
	if absf(ha - hb) / maxf(l, 0.1) > 0.66:
		return {"non": "Trop raide : commence plus loin de la falaise"}
	var next := {}
	var wet := {}
	var near := _along(a, b, radius + 0.9)
	var ab := (b - a) / (l * l)
	for c: Vector2i in near:
		var k := c.y * data.n + c.x
		var q := pos_of(c)
		if not editable(k) or (blocked.is_valid() and blocked.call(q)):
			continue
		var t := (q - a).dot(ab)
		if t < 0.0 or t > 1.0:
			continue
		var hr := lerpf(ha, hb, t)
		var d := maxf(near[c] - radius, 0.0)
		var h := data.heights[k]
		var want := hr if d <= 0.0 else (clampf(h, hr - d * DOUX, hr + d * DOUX) if absf(h - hr) < 0.62 else h)
		if want != h:
			next[c] = want
			if data.water[k] > IslandData.SEC:
				wet[c] = IslandData.SEC
	_trim(next, near)
	return _apply(next, wet)


func _user_flow() -> void:
	## Courant des eaux creusées : chaque point coule vers la cascade ou la rivière la plus proche.
	data.flow = _flow0.duplicate()
	var n := data.n
	var mine := {}
	for key in Jeu.monde.eau:
		if int(Jeu.monde.eau[key]) > 0:
			mine[_index(key)] = true
	if mine.is_empty():
		return
	var dist := {}
	var queue: Array[int] = []
	for k: int in mine:
		var w := data.water[k]
		for o in [1, -1, n, -n]:
			var q: int = k + o
			var drop: bool = data.heights[q] < w - 0.12 and maxf(data.water[q], data.heights[q]) < w - EauDouce.DROP
			var river: bool = not mine.has(q) and data.water[q] > IslandData.SEC and Vector2(_flow0.decode_s8(q * 2), _flow0.decode_s8(q * 2 + 1)).length() > 14.0
			if drop or river:
				dist[k] = 0
				queue.append(k)
				break
	var at := 0
	while at < queue.size():
		var k := queue[at]
		at += 1
		for o in [1, -1, n, -n]:
			var q: int = k + o
			if mine.has(q) and not dist.has(q) and data.water[q] > data.water[k] - 0.3:
				dist[q] = int(dist[k]) + 1
				queue.append(q)
	for k: int in dist:
		var v := Vector2.ZERO
		for o in SIDES:
			var q := k + o.y * n + o.x
			if dist.has(q):
				v += Vector2(o).normalized() * float(int(dist[k]) - int(dist[q]))
			elif data.water[q] > IslandData.SEC and int(dist[k]) < 2 or data.water[q] <= IslandData.SEC and data.heights[q] < data.water[k] - 0.5:
				v += Vector2(o).normalized() * 0.8
		if v.length() > 0.1:
			v = v.normalized() * (0.18 + 0.55 * exp(-float(int(dist[k])) / 26.0))
			data.flow.encode_s8(k * 2, roundi(v.x * 127.0))
			data.flow.encode_s8(k * 2 + 1, roundi(v.y * 127.0))


func tile_count() -> int:
	return _tiles.size()


# --- ponts ------------------------------------------------------------------------------------------------

static func bridge_info(s: String) -> Dictionary:
	return PONTS.get(s, {"nom": "Vieux pont", "prix": 0, "mat": {"bois": 4}, "niv": 1, "temps": 0})


static func is_bridge(s: String) -> bool:
	return PONTS.has(s) or s == PONT_ORIGINE


static func bridge_mesh(s: String) -> Mesh:
	return Modeles.mesh("decors", "pont") if s == PONT_ORIGINE else Modeles.mesh("terrain", s)


static func bridge_length(s: String) -> float:
	## Longueur du modèle, avant qu'on l'étire jusqu'aux deux rives.
	return 6.6 if s == PONT_ORIGINE else 6.0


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
	return Transform3D(Basis(Vector3.UP, deg_to_rad(o.r)).scaled_local(Vector3(float(o.l) / bridge_length(o.s), 1, 1)), Vector3(o.x, o.y, o.z))


func put_bridge(id: String) -> void:
	var o: Dictionary = Jeu.monde.ponts[id]
	var mi := MeshInstance3D.new()
	mi.mesh = bridge_mesh(o.s)
	mi.material_override = world.objet_mat
	mi.transform = bridge_transform(o)
	mi.layers = 1 | 2
	add_child(mi)
	if Ouvrages.left(o) > 0.0:
		# en travaux : on voit où il passera, mais on ne traverse pas encore
		mi.material_override = _draft_mat()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bridges[id] = {"node": mi, "shapes": [], "floor": null, "work": true}
		return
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


static var _draft: StandardMaterial3D


static func _draft_mat() -> StandardMaterial3D:
	if _draft == null:
		_draft = StandardMaterial3D.new()
		_draft.vertex_color_use_as_albedo = true
		_draft.albedo_color = Color(1.0, 0.95, 0.82, 0.48)
		_draft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_draft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _draft


func _drop_bridge(id: String) -> void:
	var r: Dictionary = bridges.get(id, {})
	if r.is_empty():
		return
	for s in r.shapes:
		walk.remove_shape(s)
	if r.floor != null:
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
