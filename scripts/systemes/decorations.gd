class_name Decorations
extends Systeme
## L'île décorée pour les fêtes de la vraie vie (voir Themes) : guirlandes sur les toits et de réverbère en réverbère,
## couronnes aux portes, grand sapin, citrouilles ou œufs. Tout est dessiné à côté de la partie : rien n'est posé, rien ne
## bouge, rien n'est enregistré. Les obstacles sont « souples » : ils arrêtent les pas, jamais la construction.

const CELL := 26.0                   ## les lots sont rangés par carrés : ceux que l'on ne voit pas ne sont pas dessinés
const SPACING := 0.36                ## entre deux ampoules
const TEINTES := {
	"noel": ["#ff5a4e", "#ffc94a", "#5ed07a", "#5aa8ff", "#ff8ad0", "#fff0c8"],
	"halloween": ["#ff9a3c", "#b06cff", "#ffb84a", "#8cf06a"],
	"paques": ["#f7a8c0", "#8ccbf0", "#fbe08a", "#a8dda0", "#c9b2f2", "#ffc79a"],
	"valentin": ["#ff6f91", "#ffb3c7", "#fff0f3", "#ff4f6d", "#ffc4a8"],
	"carnaval": ["#f4c430", "#8f5bd6", "#3fbf8a", "#f2622e", "#3fa3e8", "#f06aa8"],
	"juillet": ["#5b8cff", "#fff6e8", "#ff5a5f"],
}
## papier et ruban des cadeaux, coquille et motifs des œufs : couleur principale, puis le numéro du duo
const PAPIERS := {
	"noel": [["#e0453f", 1], ["#3fa66a", 1], ["#5e8fe0", 0], ["#f6c64b", 3], ["#f29ab4", 0], ["#fffdf6", 3], ["#8e6bd6", 1]],
	"halloween": [["#7a55b8", 1], ["#e8763a", 0]],
	"paques": [["#f7a8c0", 0], ["#8ccbf0", 1], ["#fbe08a", 2], ["#a8dda0", 3], ["#c9b2f2", 4], ["#ffc79a", 5], ["#ff8fa6", 1], ["#6fc3b8", 0]],
	"valentin": [["#e8506b", 0], ["#f58fae", 1], ["#fff1f4", 2], ["#ff8a7a", 0], ["#ffd3df", 3]],
	"carnaval": [["#f4c430", 0], ["#8f5bd6", 1], ["#3fbf8a", 2], ["#f2622e", 3], ["#3fa3e8", 4], ["#f06aa8", 5]],
	"juillet": [["#3d6fd0", 0], ["#fffdf6", 1], ["#e5484d", 2]],
}
const DUOS := {
	"noel": [["#fffdf6", "#f6c64b"], ["#f6c64b", "#fffdf6"], ["#3fa66a", "#fffdf6"], ["#e0453f", "#fffdf6"]],
	"halloween": [["#fff1d6", "#7a55b8"], ["#f6c64b", "#3a3048"]],
	"paques": [["#fffdf6", "#fbe08a"], ["#fffdf6", "#f7a8c0"], ["#f7a8c0", "#fffdf6"], ["#fffdf6", "#c9b2f2"], ["#fbe08a", "#fffdf6"], ["#fffdf6", "#8ccbf0"]],
	"valentin": [["#fff1f4", "#ffd166"], ["#fff1f4", "#e8506b"], ["#e8506b", "#fff1f4"], ["#f58fae", "#e8506b"]],
	"carnaval": [["#8f5bd6", "#3fbf8a"], ["#f4c430", "#f06aa8"], ["#f2622e", "#fff6e0"], ["#3fa3e8", "#f4c430"], ["#f06aa8", "#fff6e0"], ["#3fbf8a", "#f4c430"]],
	"juillet": [["#fffdf6", "#e5484d"], ["#3d6fd0", "#e5484d"], ["#fffdf6", "#3d6fd0"]],
}
const CABLES := {"noel": "#2f6b4c", "halloween": "#3a3048", "paques": "#f4ead6", "valentin": "#ffe3ea", "carnaval": "#fff1c8", "juillet": "#f4ead6"}
const FANIONS := ["paques", "carnaval", "juillet"]      ## des fanions sur les toits, au lieu d'ampoules
const POSTES := ["reverbere", "lampadaire"]

var theme := ""                      ## fête affichée en ce moment, « » le reste de l'année

var _root: Node3D
var _lots := {}                      ## « modèle|carré » -> [modèle, [[place, couleur], …]]
var _bulbs := {}                     ## carré -> [[place, teinte, phase], …]
var _cables: Array = []              ## lignes à tendre : [points, sapin]
const PORTEURS := 128                ## sapins et bâtiments habillés, numéro 0 compris (la même taille que « fond » dans les matières de fête)

var _bearer := 0                     ## sapin ou bâtiment que l'on habille en ce moment (0 : aucun)
var _bearers: Array = []             ## dans l'ordre des numéros : [place, taille] du sapin, ou [nom du bâtiment]
var _fades := PackedFloat32Array()   ## combien chacun s'est effacé, collé à la caméra
var _glass: Array[ShaderMaterial] = []
var _shapes: Array = []              ## obstacles souples, et leur place : [numéro, centre]
var _taken: Array = []               ## places prises par ce qui n'arrête pas les pas
var _ghosts: Array = []
var _bats: Array = []
var _rng := RandomNumberGenerator.new()
var _late := -1.0
var _look := 4.0
var _t := 0.0
var _mats := {}
var _center := Vector2.INF
var _tried := ""                     ## fête montrée pour voir, avant l'heure

static var _toits := {}
static var _infos := {}


# --- quand --------------------------------------------------------------------------------------------------------------

func here() -> String:
	## Fête à afficher là où l'on est : l'île (la sienne ou celle d'un ami) et la grande ville. Les îles rêvées gardent leur saison.
	return Themes.now() if main.world.data.id() in ["", "ville"] else ""


func clear() -> void:
	_forget()
	theme = here()


func load_world() -> void:
	theme = here()
	_build()


func world_ready() -> void:
	_greet()


func preview(id: String) -> void:
	## L'île s'habille tout de suite, pour deux minutes : juste pour voir. Ni lettre, ni cadeau, ni bonus.
	if not Themes.TOUS.has(id) or Themes.really() != "" or main.world.data.id() not in ["", "ville"]:
		return
	Themes.try_on(id)
	_look = 0.05
	main.hud.toast("%s, en avance, pour deux minutes" % Themes.TOUS[id].nom, Style.icon(Themes.TOUS[id].icone))


func touch() -> void:
	## Quelque chose a changé sur l'île : le décor se rangera autour, un instant plus tard.
	if theme != "":
		_late = 0.7


func _process(delta: float) -> void:
	if main == null or main.world == null:
		return
	_t += delta
	if _late > 0.0 and not main.chantier.active:
		_late -= delta
		if _late <= 0.0:
			rebuild()
	_look -= delta
	if _look <= 0.0:
		_look = 5.0
		if main.mode == Main.Mode.JEU and not main.inside and not main.chantier.active and here() != theme:
			_change()
	if theme != "" and not main.inside and _root:
		_follow_firs()
		if theme == "halloween":
			_haunt(delta)


func _follow_firs() -> void:
	## Un sapin ou une maison contre la caméra s'efface en entier : ses boules, ses guirlandes et son étoile s'en vont avec lui.
	var changed := false
	var eye := main.cam.cam.global_position
	for i in _bearers.size():
		var f := 0.0
		if _bearers[i][0] is Vector3:
			f = IslandWorld.tree_fade(_bearers[i][0], _bearers[i][1], eye, main.player.global_position)
		elif main.batiments.nodes.has(_bearers[i][0]):
			f = main.batiments.degage.gone(main.batiments.nodes[_bearers[i][0]].node)
		if absf(_fades[i + 1] - f) > 0.01:
			_fades[i + 1] = f
			changed = true
	if changed:
		_tell_glass()


func _tell_glass() -> void:
	for m in _glass:
		m.set_shader_parameter("fond", _fades)


func _change() -> void:
	## Minuit vient de sonner : une fête commence, ou se range.
	var was := theme
	theme = here()
	rebuild()
	main.meteo.refresh()
	main.folk.dress()
	if theme != "":
		_tried = theme if Themes.trying() else ""
		_greet()
	elif was != "":
		main.news.push("Les décorations sont rangées", Style.icon("cadeau"), [[null, "La fête est finie. L'île a retrouvé son allure de tous les jours, à l'année prochaine !" if _tried != was else "C'était un aperçu. Pour de vrai, c'est %s." % Themes.TOUS[was].dates]], Style.LAVANDE, 5.0)


func _greet() -> void:
	## Une lettre et un petit cadeau, une seule fois par fête et par an.
	if theme == "" or theme != Themes.really() or not Jeu.own() or Jeu.creative() or not Jeu.flag("rencontre_aubin") or Jeu.in_town():
		return
	var y := int(Clock.date(Clock.civil()).year)
	var key := "fete_" + theme
	if int(Jeu.state.records.get(key, 0)) == y:
		return
	Jeu.state.records[key] = y
	var f: Dictionary = Themes.TOUS[theme]
	Courrier.deliver("ile", f.titre, Courrier.fill(f.mot), f.cadeau, 1)
	var lines := [[null, "L'île s'est décorée toute seule, %s." % f.dates], [Style.icon("cadeau"), "Un cadeau t'attend dans ta boîte aux lettres."]]
	for x: Array in f.get("plus", []):
		lines.append([Style.icon(x[0]), x[1]])
	main.news.push(f.titre, Style.icon(f.icone), lines, Color(f.couleur), 6.0)
	main.save()


# --- construire ------------------------------------------------------------------------------------------------------------

func rebuild() -> void:
	var spots := _shapes.map(func(s: Array) -> Vector2: return s[1])
	_forget()
	_build()
	for s: Array in _shapes:
		spots.append(s[1])
	for p: Vector2 in spots:
		main.walk.rebuild_area(p, 1.6)


func _forget() -> void:
	for s: Array in _shapes:
		main.walk.soft.erase(s[0])
		main.walk.remove_shape(s[0])
	_shapes.clear()
	_ghosts.clear()
	_bats.clear()
	_taken.clear()
	main.lights.drop("fete")
	if _root:
		_root.queue_free()
		_root = null


func _build() -> void:
	if theme == "":
		return
	if _toits.is_empty():
		_toits = Db.read_json("res://data/avant_toits.json")
		_infos = Db.read_json("res://data/fetes.json")
	_root = Node3D.new()
	_root.name = "Fete"
	main.world.add_child(_root)
	_lots.clear()
	_bulbs.clear()
	_cables.clear()
	_bearers.clear()
	_bearer = 0
	_rng.seed = hash("%s|%d|fete" % [theme, int(Jeu.monde.graine)])
	_middle()
	_roofs()
	_doors()
	_lamps()
	if theme == "noel":
		_firs()
	_ground()
	if theme == "halloween":
		_creatures()
	_flush()


static func model(n: String) -> Mesh:
	return Modeles.mesh("fetes", n)


static func paint(t: String) -> ShaderMaterial:
	## La matière des décors de cette fête, avec ses duos de couleurs.
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fete.gdshader")
	var l := PackedColorArray()
	for d: Array in DUOS[t]:
		l.append(Color(d[0]))
		l.append(Color(d[1]))
	while l.size() < 12:
		l.append(Color.WHITE)
	m.set_shader_parameter("duo", l)
	return m


func _material() -> ShaderMaterial:
	if not _mats.has(theme):
		_mats[theme] = paint(theme)
	return _mats[theme]


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func _add(n: String, tr: Transform3D, paper := -1) -> void:
	## Un exemplaire de plus : « paper » choisit ses couleurs.
	var l: Array = PAPIERS[theme]
	var c: Array = l[posmod(paper if paper >= 0 else _rng.randi(), l.size())]
	var k := Color(c[0])
	var key := "%s|%s" % [n, _cell(tr.origin)]
	(_lots.get_or_add(key, [n, []])[1] as Array).append([tr, Color(k.r, k.g, k.b, float(c[1]) + 16.0 * _bearer)])


func _bulb(p: Vector3, k: int, s := 1.0, blink := 1.0) -> void:
	var l: Array = TEINTES[theme]
	(_bulbs.get_or_add(_cell(p), []) as Array).append([p, Color(l[posmod(k, l.size())]), s, blink, _bearer])


func _flush() -> void:
	for key: String in _lots:
		var n: String = _lots[key][0]
		var l: Array = _lots[key][1]
		var mesh := model(n)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = l.size()
		for i in l.size():
			mm.set_instance_transform(i, l[i][0])
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, l[i][1])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var h := mesh.get_aabb().size.y
		mi.material_override = _material()
		mi.layers = 1 | 2
		mi.visibility_range_end = 34.0 + CELL * 0.5 if h < 0.5 else (60.0 if h < 1.3 else 90.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if h > 0.3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(mi)
	var lit := ShaderMaterial.new()
	lit.shader = preload("res://shaders/ampoule.gdshader")
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://shaders/halo.gdshader")
	glow.set_shader_parameter("tache", preload("res://assets/textures/p_doux.png"))
	var quad := QuadMesh.new()
	quad.size = Vector2(0.46, 0.46)
	for c: Vector2i in _bulbs:
		var l: Array = _bulbs[c]
		for halo in ([false, true] if int(Settings.q().get("fx", 1.0) * 10.0) > 4 else [false]):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = quad if halo else model("ampoule")
			mm.instance_count = l.size()
			for i in l.size():
				var at: Vector3 = l[i][0]
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(l[i][2])), at + (Vector3(0, -0.05, 0) if halo else Vector3.ZERO)))
				mm.set_instance_color(i, l[i][1])
				mm.set_instance_custom_data(i, Color(fposmod(at.x * 0.37 + at.z * 0.61 + at.y, 1.0), l[i][3], float(l[i][4]), 0))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = glow if halo else lit
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 62.0 if halo else 74.0
			_root.add_child(mi)
	_glass = [_material(), lit, glow]
	_string()
	_fades.clear()
	_fades.resize(PORTEURS)
	_tell_glass()


func _string() -> void:
	## Les câbles des guirlandes, tous en un seul maillage très léger.
	if _cables.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.011
	for c: Array in _cables:
		var line: PackedVector3Array = c[0]
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			var d := (b - a).normalized()
			var u := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
			var v := u.cross(d)
			for k in 3:
				var o0 := (u * cos(k * TAU / 3.0) + v * sin(k * TAU / 3.0))
				var o1 := (u * cos((k + 1) * TAU / 3.0) + v * sin((k + 1) * TAU / 3.0))
				for q: Array in [[a, o0], [b, o0], [b, o1], [a, o0], [b, o1], [a, o1]]:
					st.set_normal(q[1])
					st.set_uv(Vector2(c[1], 0))
					st.add_vertex(q[0] + q[1] * r)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/cable.gdshader")
	m.set_shader_parameter("teinte", Color(CABLES[theme]))
	_glass.append(m)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)


# --- les bâtiments -----------------------------------------------------------------------------------------------------------

func _roofs() -> void:
	## Une guirlande tout autour de chaque toit, accrochée tous les quatre points.
	for id: String in main.batiments.nodes:
		var r: Dictionary = main.batiments.nodes[id]
		var ring: Array = _toits.get(r.b, {}).get("toit", [])
		if r.work or ring.is_empty():
			continue
		var tr := Transform3D(Basis(Vector3.UP, r.yaw), r.at)
		var line := PackedVector3Array()
		for p: Array in ring:
			line.append(tr * Vector3(p[0], p[1], p[2]))
		line.append(line[0])
		_bear(id)
		_hang(line, 0.11, absi(hash(id)))
		_bearer = 0


func _hang(line: PackedVector3Array, sag: float, k0: int) -> void:
	## Répartit ampoules ou fanions le long d'une ligne, avec un léger creux entre deux attaches.
	var pts := _even(line, SPACING)
	var n := pts.size()
	var swag := PackedVector3Array()
	for i in n:
		swag.append(pts[i] - Vector3(0, sag * sin(PI * fposmod(i, 4.0) / 4.0), 0))
	_cables.append([swag, _bearer])
	for i in n - 1:
		if theme == "valentin" and i % 3 == 1:
			_add("petit_coeur", Transform3D(Basis(Vector3.UP, atan2((swag[i + 1] - swag[i]).z, -(swag[i + 1] - swag[i]).x)), swag[i] - Vector3(0, 0.02, 0)), i / 3 + k0)
		elif theme in FANIONS:
			var d := swag[i + 1] - swag[i]
			d.y = 0.0
			d = d.normalized()
			_add("fanion", Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), (swag[i] + swag[i + 1]) * 0.5 - Vector3(0, 0.015, 0)), i + k0)
		else:
			_bulb(swag[i], i + k0)


static func _even(line: PackedVector3Array, step: float) -> PackedVector3Array:
	## La même ligne, en pas égaux.
	var l := 0.0
	for i in line.size() - 1:
		l += line[i].distance_to(line[i + 1])
	var n := maxi(2, roundi(l / step))
	var out := PackedVector3Array()
	var i := 0
	var done := 0.0
	for k in n + 1:
		var want := l * k / n
		while i < line.size() - 2 and done + line[i].distance_to(line[i + 1]) < want:
			done += line[i].distance_to(line[i + 1])
			i += 1
		var seg := line[i].distance_to(line[i + 1])
		out.append(line[i].lerp(line[i + 1], clampf((want - done) / maxf(seg, 0.0001), 0.0, 1.0)))
	return out


func _bear(id: String) -> void:
	## Ce que l'on accroche maintenant est porté par ce bâtiment, et s'en ira avec lui.
	var l := _bearers.map(func(b: Array) -> bool: return b[0] is String and b[0] == id)
	_bearer = l.find(true) + 1
	if _bearer == 0 and _bearers.size() < PORTEURS - 1:
		_bearers.append([id, 1.0])
		_bearer = _bearers.size()


func _doors() -> void:
	## Une couronne à chaque porte, et de quoi accueillir de part et d'autre.
	for id: String in main.batiments.nodes:
		var r: Dictionary = main.batiments.nodes[id]
		var d: Array = _toits.get(r.b, {}).get("porte", [])
		if r.work or d.is_empty():
			continue
		var tr := Transform3D(Basis(Vector3.UP, r.yaw), r.at)
		var turn := atan2(float(d[3]), float(d[4]))
		var out := Vector3(sin(turn), 0, cos(turn))
		_bear(id)
		_add("couronne_" + theme, tr * Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * 0.94), Vector3(d[0], 1.30, d[2]) + out * 0.03))
		if theme == "halloween":
			_add("toile", tr * Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * 0.8), Vector3(float(d[0]) - 0.66, 2.02, d[2]) + out * 0.05))
		_bearer = 0
		var s := Batiments.threshold_of(r.b)
		for side: float in [-1.0, 1.0]:
			var p := Batiments.local2(Vector2(r.at.x, r.at.z), r.yaw, s.x + side * 1.12, s.y - 0.30)
			var face: float = r.yaw + _rng.randf_range(-0.3, 0.3)
			match theme:
				"noel":
					_put("sucre", p, r.yaw + (PI if side < 0.0 else 0.0), 0.10)
				"halloween":
					_put("citrouille_" + ["a", "b", "c"][_rng.randi() % 3], p, face, 0.20, _rng.randf_range(0.85, 1.25))
				"paques":
					_put("panier_oeufs" if side < 0.0 else "moulinet", p, face, 0.20 if side < 0.0 else 0.06, 0.8 if side < 0.0 else 1.25)
				"valentin":
					_put("bouquet_roses", p, r.yaw, 0.17, 1.05)
				"carnaval":
					_put("ballons", p, face, 0.14, 0.95)
				"juillet":
					_put("drapeaux", p, r.yaw, 0.16, 1.05)
			# contre le mur, un peu plus loin
			var q := Batiments.local2(Vector2(r.at.x, r.at.z), r.yaw, s.x + side * 1.62, Batiments.half_of(r.b).y + 0.42)
			match theme:
				"noel":
					_put("paquet_" + ["a", "b", "c"][_rng.randi() % 3], q, face, 0.22, _rng.randf_range(0.8, 1.05))
				"halloween":
					_put("bougies" if side > 0.0 else "citrouille_b", q, face, 0.16, 0.85)
				"paques":
					_put("oeuf_" + ["a", "b", "c", "d"][_rng.randi() % 4], q, face, 0.13, _rng.randf_range(1.1, 1.5))
				"valentin":
					_put("ballon_coeur" if side > 0.0 else "enveloppe", q, r.yaw, 0.16, 1.0)
				"carnaval":
					_put("tambour" if side > 0.0 else "beignets", q, face, 0.22, 0.95)
				"juillet":
					_put("lampion_pied" if side > 0.0 else "fusees", q, r.yaw, 0.16 if side > 0.0 else 0.26, 1.0)


# --- les rues ---------------------------------------------------------------------------------------------------------------------

func _lamps() -> void:
	## Un nœud sur chaque réverbère, et des guirlandes de l'un à l'autre quand rien ne gêne.
	var posts: Array = []
	for id: String in main.outside.store:
		var o: Dictionary = main.outside.store[id]
		if o.i in POSTES:
			posts.append([Vector2(o.x, o.z), main.outside.transform_of(o).origin.y, float(o.r), 0])
	posts.sort_custom(func(a: Array, b: Array) -> bool: return a[0].x + a[0].y * 0.37 < b[0].x + b[0].y * 0.37)
	for p: Array in posts:
		var at := Vector3(p[0].x, p[1] + 1.52, p[0].y)
		var yaw := deg_to_rad(p[2])
		_add("noeud", Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 0.95), at + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.10)), 0 if theme != "paques" else -1)
	for i in posts.size():
		for j in range(i + 1, posts.size()):
			var a: Vector2 = posts[i][0]
			var b: Vector2 = posts[j][0]
			var d := a.distance_to(b)
			if d < 3.5 or d > 11.0 or posts[i][3] >= 2 or posts[j][3] >= 2 or not _clear_line(a, b):
				continue
			posts[i][3] += 1
			posts[j][3] += 1
			var from := Vector3(a.x, posts[i][1] + 2.02, a.y)
			var to := Vector3(b.x, posts[j][1] + 2.02, b.y)
			var line := PackedVector3Array()
			for k in 25:
				var u := k / 24.0
				line.append(from.lerp(to, u) - Vector3(0, (0.10 + d * 0.035) * 4.0 * u * (1.0 - u), 0))
			_hang(line, 0.0, i)
	# au pied des réverbères
	for p: Array in posts:
		var best := Vector2.INF
		for k in 8:
			var q: Vector2 = p[0] + Vector2.from_angle(k * TAU / 8.0 + 0.4) * 0.58
			if _free(q, 0.24) and (best == Vector2.INF or main.world.data.zone(q.x, q.y) == IslandData.Zone.HERBE):
				best = q
		if best == Vector2.INF:
			continue
		var yaw := _rng.randf() * TAU
		match theme:
			"noel":
				_put("paquet_" + ["a", "b", "c"][_rng.randi() % 3], best, yaw, 0.20, _rng.randf_range(0.7, 0.95))
			"halloween":
				_put("citrouille_" + ["a", "b", "c"][_rng.randi() % 3], best, yaw, 0.20, _rng.randf_range(0.8, 1.15))
			"paques":
				_put("oeuf_" + ["a", "b", "c", "d"][_rng.randi() % 4], best, yaw, 0.12, _rng.randf_range(1.0, 1.4))
			"valentin":
				_put("ballon_coeur", best, yaw, 0.12, _rng.randf_range(0.9, 1.1))
			"carnaval":
				_put("ballons", best, yaw, 0.13, _rng.randf_range(0.9, 1.1))
			"juillet":
				_put("drapeaux", best, yaw, 0.14, _rng.randf_range(0.95, 1.15))


func _clear_line(a: Vector2, b: Vector2) -> bool:
	## Une guirlande ne traverse ni un bâtiment ni un arbre.
	var n := ceili(a.distance_to(b) / 0.7)
	for k in range(1, n):
		var p := a.lerp(b, float(k) / n)
		if main.batiments.covers(p.x, p.y, 0.75):
			return false
	for t: Dictionary in Jeu.monde.arbres.values():
		if Geometry2D.get_closest_point_to_segment(Vector2(t.x, t.z), a, b).distance_to(Vector2(t.x, t.z)) < 1.5:
			return false
	return true


# --- la grande décoration, près de la maison --------------------------------------------------------------------------------------------

func _middle() -> void:
	var from := main.batiments.threshold("maison")
	if Jeu.in_town():
		var L: Dictionary = main.world.data.layout
		from = Vector2(L.esplanade[0], L.esplanade[1]) if L.has("esplanade") else Vector2.ZERO
	elif from == Vector2.INF:
		from = Main.START
	_center = _site(from, {"noel": 1.95, "valentin": 1.75, "carnaval": 1.55, "juillet": 1.65}.get(theme, 1.35))
	if _center == Vector2.INF:
		return
	var g := main.world.ground_pos(_center.x, _center.y)
	var back := (from - _center).normalized()
	var yaw := atan2(back.x, back.y)
	match theme:
		"noel":
			_fir(g, yaw)
			for k in 9:
				var a := yaw + (k - 4) * 0.62 + _rng.randf_range(-0.1, 0.1)
				_put("paquet_" + ["a", "b", "c"][k % 3], _center + Vector2(sin(a), cos(a)) * _rng.randf_range(1.25, 1.75), _rng.randf() * TAU, 0.20, _rng.randf_range(0.85, 1.25), k)
			var s := _near(_center, 3.0, 5.5, 0.75)
			if s != Vector2.INF:
				var look := atan2(from.x - s.x, from.y - s.y)
				_put("traineau", s, look - PI * 0.5, 0.62, 1.25)
				var ahead := Vector2(sin(look), cos(look))
				for k in 2:
					_put("renne", s + ahead * 1.65 + Vector2(ahead.y, -ahead.x) * (k - 0.5) * 0.85, look - PI * 0.5, 0.26, 1.0)
		"halloween":
			_put("grosse_citrouille", _center, yaw, 0.95, 1.15)
			for k in 9:
				var a := yaw + (k - 4) * 0.55
				_put(["citrouille_a", "bougies", "citrouille_c", "citrouille_b"][k % 4], _center + Vector2(sin(a), cos(a)) * _rng.randf_range(1.5, 1.95), a, 0.20, _rng.randf_range(0.9, 1.4))
			var s := _near(_center, 2.6, 4.5, 0.5)
			if s != Vector2.INF:
				_put("chaudron", s, yaw, 0.40, 1.1)
		"paques":
			_put("grand_oeuf", _center, yaw, 0.95, 1.1)
			for k in 10:
				var a := yaw + (k - 4.5) * 0.6
				_put("panier_oeufs" if k % 5 == 2 else "oeuf_" + ["a", "b", "c", "d"][k % 4], _center + Vector2(sin(a), cos(a)) * _rng.randf_range(1.45, 1.9), a, 0.14, _rng.randf_range(1.0, 1.6), k)
			for k in 2:
				var s := _near(_center, 2.6, 4.6, 0.35)
				if s != Vector2.INF:
					_put("lapin_buis", s, atan2(_center.x - s.x, _center.y - s.y), 0.28, 1.15)
		"valentin":
			_put("grand_coeur", _center, yaw, 0.0, 1.0)
			for side: float in [-1.16, 1.16]:
				_solid(_center + Vector2(cos(yaw), -sin(yaw)) * side, 0.28)
			for k in 8:
				var a := yaw + (k - 3.5) * 0.50
				_put(["bouquet_roses", "ballon_coeur", "enveloppe"][k % 3], _center + Vector2(sin(a), cos(a)) * _rng.randf_range(1.75, 2.15), yaw + _rng.randf_range(-0.4, 0.4), 0.17, _rng.randf_range(0.95, 1.2), k)
			for k in 2:
				var s := _near(_center, 2.8, 4.8, 0.35)
				if s != Vector2.INF:
					_put("coeur_buis", s, yaw, 0.28, 1.1)
		"carnaval":
			_put("grand_masque", _center, yaw, 1.10, 1.0)
			for k in 10:
				var a := yaw + (k - 4.5) * 0.55
				_put(["ballons", "confettis", "tambour", "beignets", "confettis"][k % 5], _center + Vector2(sin(a), cos(a)) * _rng.randf_range(1.6, 2.2), a, 0.20 if k % 5 != 1 and k % 5 != 4 else 0.05, _rng.randf_range(0.95, 1.2), k)
		"juillet":
			_put("grand_bal", _center, yaw, 0.16, 1.0)
			for k in 7:
				var a := yaw + (k - 3) * 0.72
				_put(["lampion_pied", "table_fete", "drapeaux", "fusees"][k % 4], _center + Vector2(sin(a), cos(a)) * _rng.randf_range(1.75, 2.35), yaw + _rng.randf_range(-0.5, 0.5), [0.16, 0.36, 0.16, 0.28][k % 4], _rng.randf_range(0.95, 1.1), k)
	main.lights.put("fete", g + Vector3(back.x * 1.2, 1.7, back.y * 1.2), Color({"noel": "#ffdca0", "halloween": "#ff9a4a", "paques": "#ffe6c0", "valentin": "#ffc4cf", "carnaval": "#ffe0a0", "juillet": "#ffe6b8"}[theme]), {"noel": 1.7, "halloween": 1.6, "paques": 0.8, "valentin": 1.5, "carnaval": 1.5, "juillet": 1.9}[theme], 8.0)


func _site(from: Vector2, r: float, apart := 0.0) -> Vector2:
	## Place dégagée la plus proche de la porte, à l'écart de l'allée. « apart » : loin de tout ce que l'on touche déjà (boîte aux lettres, banc…),
	## pour que le bouton ne se trompe pas.
	var others := main.inter.all().filter(func(i: Interactable) -> bool: return i.enabled and i.kind not in ["objet", "fleur", "insecte"] and Vector2(i.pos.x, i.pos.z).distance_to(from) < 22.0) if apart > 0.0 else []
	for ring in 14:
		for k in 16:
			var c := from + Vector2.from_angle(k * TAU / 16.0 + 0.3) * (4.2 + ring * 0.9)
			var front := c + (from - c).normalized() * 1.4
			if others.any(func(i: Interactable) -> bool: return Vector2(i.pos.x, i.pos.z).distance_to(front) < apart):
				continue
			if _free(c, r) and main.world.data.zone(c.x, c.y) != IslandData.Zone.CHEMIN and main.world.data.slope(c.x, c.y) < 0.18:
				return c
	return Vector2.INF


func _near(c: Vector2, rmin: float, rmax: float, r: float) -> Vector2:
	for k in 40:
		var p := c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(rmin, rmax)
		if _free(p, r) and main.world.data.slope(p.x, p.y) < 0.3:
			return p
	return Vector2.INF


func _fir(g: Vector3, yaw: float) -> void:
	## Le grand sapin : un vrai sapin de l'île, ses boules, sa guirlande en spirale et son étoile.
	var s := 1.28
	var holder := Node3D.new()
	holder.position = g
	holder.rotation.y = yaw
	holder.scale = Vector3.ONE * s
	main.world._plant(holder, "sapin")
	_root.add_child(holder)
	main.nature._apply_detail(holder, 60.0)
	_solid(Vector2(g.x, g.z), 0.95)
	_borne(g, s)
	_trim(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), g), 1.0, true)
	var i := _infos.sapin as Dictionary
	_add("etoile_sapin", Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 1.15), g + Vector3(0, float(i.haut) * s - 0.10, 0)))
	_bearer = 0


func _borne(g: Vector3, s: float) -> void:
	## Ce que l'on accroche maintenant s'effacera avec ce sapin, s'il colle à la caméra.
	_bearer = 0
	if _bearers.size() < PORTEURS - 1:
		_bearers.append([g, s])
		_bearer = _bearers.size()


func _trim(tr: Transform3D, k: float, balls: bool) -> void:
	var i := _infos.sapin as Dictionary
	var line := PackedVector3Array()
	for p: Array in i.guirlande:
		line.append(tr * (Vector3(p[0], p[1], p[2]) * Vector3(1.02, 1, 1.02)))
	_cables.append([line, _bearer])
	var n := 0
	for p: Vector3 in _even(line, 0.30 / k):
		_bulb(p, n, 1.0)
		n += 1
	if balls:
		for p: Array in i.boules:
			_add("boule", Transform3D(Basis().scaled(Vector3.ONE * 1.15), tr * (Vector3(p[0], p[1], p[2]) * Vector3(1.05, 1, 1.05)) - Vector3(0, 0.05, 0)))


func _firs() -> void:
	## Les sapins les plus proches de la maison ont droit à leur guirlande.
	var from := _center if _center != Vector2.INF else Main.START
	var l: Array = Jeu.monde.arbres.keys().filter(func(id: String) -> bool: return Jeu.monde.arbres[id].t == "sapin" and Monde.taille_arbre(Jeu.monde.arbres[id], Clock.tour) >= 1.0)
	l.sort_custom(func(a: String, b: String) -> bool: return Vector2(Jeu.monde.arbres[a].x, Jeu.monde.arbres[a].z).distance_squared_to(from) < Vector2(Jeu.monde.arbres[b].x, Jeu.monde.arbres[b].z).distance_squared_to(from))
	for id: String in l.slice(0, 10 if int(Settings.get_v("quality")) > 0 else 5):
		var o: Dictionary = Jeu.monde.arbres[id]
		var g := main.world.ground_pos(o.x, o.z)
		_borne(g, float(o.get("s", 1.0)))
		_trim(Transform3D(Basis(Vector3.UP, deg_to_rad(float(o.get("r", 0.0)))).scaled(Vector3.ONE * float(o.get("s", 1.0))), g), 0.72, false)
	_bearer = 0


# --- par terre -----------------------------------------------------------------------------------------------------------------------------

func _ground() -> void:
	## De petites surprises semées autour du village, toujours hors du chemin.
	var from := _center if _center != Vector2.INF else Main.START
	var few := 0.55 if int(Settings.get_v("quality")) == 0 else 1.0
	var list: Array = {
		"noel": [["renne", 5, 0.28, 1.0], ["bonhomme", 8, 0.32, 1.15], ["sucre", 12, 0.10, 1.0], ["paquet_a", 7, 0.22, 1.0], ["paquet_c", 7, 0.20, 0.95]],
		"halloween": [["citrouille_a", 14, 0.22, 1.1], ["citrouille_b", 12, 0.22, 1.0], ["citrouille_c", 14, 0.22, 1.15], ["bougies", 9, 0.16, 1.0], ["chaudron", 3, 0.38, 1.0]],
		"paques": [["oeuf_a", 14, 0.12, 1.2], ["oeuf_b", 14, 0.12, 1.1], ["oeuf_c", 14, 0.12, 1.15], ["oeuf_d", 14, 0.12, 1.2], ["lapin_buis", 7, 0.28, 1.05], ["panier_oeufs", 6, 0.24, 0.9], ["moulinet", 14, 0.05, 1.2]],
		"valentin": [["coeur_buis", 7, 0.28, 1.0], ["ballon_coeur", 12, 0.14, 1.05], ["enveloppe", 12, 0.18, 1.05], ["bouquet_roses", 12, 0.16, 1.05]],
		"carnaval": [["confettis", 16, 0.05, 1.15], ["ballons", 13, 0.14, 1.05], ["tambour", 7, 0.24, 1.0], ["beignets", 5, 0.26, 1.0]],
		"juillet": [["drapeaux", 10, 0.16, 1.05], ["lampion_pied", 11, 0.15, 1.05], ["fusees", 6, 0.28, 1.0], ["table_fete", 4, 0.40, 1.0]],
	}[theme]
	for l: Array in list:
		var left := roundi(int(l[1]) * few)
		for t in int(l[1]) * 14:
			if left <= 0:
				break
			var p := from + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * 46.0
			if main.world.data.zone(p.x, p.y) != IslandData.Zone.HERBE or not _free(p, float(l[2]) + 0.22) or main.world.data.slope(p.x, p.y) > 0.45:
				continue
			left -= 1
			_put(l[0], p, _rng.randf() * TAU, l[2], float(l[3]) * _rng.randf_range(0.88, 1.15))


func _free(p: Vector2, r: float) -> bool:
	var D := main.world.data
	if D.zone(p.x, p.y) not in [IslandData.Zone.HERBE, IslandData.Zone.CHEMIN, IslandData.Zone.SABLE] or main.walk.blocked(p, r) or main.walk.floor_at(p.x, p.y) > -100.0:
		return false
	if main.batiments.covers(p.x, p.y, r + 0.10) or main.garden.covers(p.x, p.y):
		return false
	for z: Array in main.reserved_spots():
		if p.distance_to(z[0]) < float(z[1]) + r - 0.10:
			return false
	for t: Array in _taken:
		if p.distance_to(t[0]) < float(t[1]) + r:
			return false
	return true


func _put(n: String, p: Vector2, yaw: float, r: float, s := 1.0, paper := -1) -> void:
	## Pose une décoration au sol, si la place est libre.
	if not _free(p, r * 0.9) and p != _center:
		return
	var tr := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), main.world.ground_pos(p.x, p.y) - Vector3(0, 0.02, 0))
	if n == "bonhomme":
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.item("bonhomme_neige")
		mi.material_override = Modeles.tinted("bonhomme_neige", _rng.randi() % 3)
		mi.transform = tr
		mi.layers = 1 | 2
		mi.visibility_range_end = 60.0
		_root.add_child(mi)
	else:
		_add(n, tr, paper)
	if r >= 0.09:
		_solid(p, r)
	else:
		_taken.append([p, r + 0.1])


func _solid(p: Vector2, r: float) -> void:
	var id := main.walk.add_circle(p.x, p.y, r)
	main.walk.soft[id] = true
	_shapes.append([id, p])


# --- les fantômes et les chauves-souris ------------------------------------------------------------------------------------------------------------

func _creatures() -> void:
	var from := _center if _center != Vector2.INF else Main.START
	for k in 7:
		var p := _near(from, 6.0, 34.0, 0.5)
		if p == Vector2.INF:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = model("fantome")
		var m := _material().duplicate() as ShaderMaterial
		m.set_shader_parameter("lueur", Color("#dfe8ff"))
		m.set_shader_parameter("voile", 1.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 40.0
		_root.add_child(mi)
		_ghosts.append({"n": mi, "m": m, "home": p, "a": _rng.randf() * TAU, "w": _rng.randf_range(0.16, 0.30) * (1.0 if k % 2 else -1.0), "v": 1.0, "peur": 0.0})
	for k in 10:
		var mi := MeshInstance3D.new()
		mi.mesh = model("chauve_souris")
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			mi.set_surface_override_material(s, Modeles.wing_material() if src and src.resource_name == "aile" else _material())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * _rng.randf_range(0.9, 1.3)
		mi.visibility_range_end = 60.0
		_root.add_child(mi)
		var c := from + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(2.0, 26.0)
		_bats.append({"n": mi, "c": c, "r": _rng.randf_range(2.6, 6.0), "a": _rng.randf() * TAU, "w": _rng.randf_range(0.5, 1.0) * (1.0 if k % 2 else -1.0), "y": _rng.randf_range(3.2, 5.6)})


func _haunt(delta: float) -> void:
	## La nuit, les fantômes flânent. Très timides : si l'on s'approche, ils s'effacent un moment.
	var night: float = main.day.night
	var pl := main.player.pos2()
	for g: Dictionary in _ghosts:
		var n: MeshInstance3D = g.n
		g.a += delta * g.w
		var p: Vector2 = g.home + Vector2(cos(g.a), sin(g.a * 1.3)) * 1.5
		var d := p.distance_to(pl)
		g.peur = maxf(0.0, g.peur - delta)
		if d < 1.9 and g.peur <= 0.0 and night > 0.5 and g.v < 0.5 and main.mode == Main.Mode.JEU:
			g.peur = 7.0
			main.fx.burst("etoile", n.position + Vector3(0, 0.6, 0), 8)
			Son.play("magie", -12.0, 1.5)
		g.v = move_toward(g.v, 0.0 if night > 0.45 and g.peur <= 0.0 else 1.0, delta * (2.6 if g.peur > 0.0 else 0.5))
		n.visible = g.v < 0.99
		if not n.visible:
			continue
		g.m.set_shader_parameter("voile", g.v)
		n.position = Vector3(p.x, main.walk.height(p.x, p.y) + 0.28 + sin(_t * 1.6 + g.a) * 0.10, p.y)
		var to := pl - p if d < 7.0 else Vector2(-sin(g.a), cos(g.a)) * signf(g.w)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(to.x, to.y), 1.0 - exp(-delta * 3.0))
		n.rotation.z = sin(_t * 1.1 + g.a * 2.0) * 0.08
	for b: Dictionary in _bats:
		var n: MeshInstance3D = b.n
		n.visible = night > 0.25
		if not n.visible:
			continue
		b.a += delta * b.w
		var p: Vector2 = Vector2(cos(b.a), sin(b.a)) * float(b.r) + b.c
		n.position = Vector3(p.x, maxf(main.world.data.height(b.c.x, b.c.y), 0.0) + b.y + sin(b.a * 3.0) * 0.6, p.y)
		n.rotation.y = -b.a + (0.0 if b.w > 0.0 else PI)
		n.rotation.z = 0.35 * signf(b.w)
