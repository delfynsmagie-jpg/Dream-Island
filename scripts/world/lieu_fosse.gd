class_name LieuFosse
extends LieuSpecial
## La grande fosse, que l'on visite en sous-marin : un long couloir de roche qui descend. Trois fosses, trois ambiances ; le relief et ce qui
## y pousse viennent de data/fosse.json, le même que celui des modèles (tools/art/fosse.py). Ici, il n'y a que le décor et les bêtes ;
## le sous-marin, le phare et les photos sont dans SousMarin.

const FOSSES := ["Le balcon des méduses", "Le cimetière des bateaux", "La plaine noire"]
const FONDS := [200, 600, 1000]      ## la profondeur annoncée, en mètres
const HAUT := 4.6                    ## on navigue à cette hauteur au-dessus du fond
const VUE := 58.0
const TRANCHE := 24.0
const HUMEURS := [
	{"ciel": Color("#6a94d8"), "sol": Color("#2c5a92"), "bord": Color("#a8e0ff"), "soleil": Color("#a8d4ff"), "force": 0.52, "fond": Color("#175a90"), "b0": 7.0, "b1": 52.0},
	{"ciel": Color("#4f86a0"), "sol": Color("#1f4a58"), "bord": Color("#9fe6d8"), "soleil": Color("#a0dccc"), "force": 0.36, "fond": Color("#0d3a4c"), "b0": 6.0, "b1": 46.0},
	{"ciel": Color("#5058a8"), "sol": Color("#241f56"), "bord": Color("#9aa8ff"), "soleil": Color("#8f98ff"), "force": 0.20, "fond": Color("#0a0c2c"), "b0": 5.0, "b1": 40.0},
]
## ce que l'on vient voir : [espèce, à combien de mètres du départ, côté, hauteur]
const LA := [
	[["nautile", 30.0, 3.2, 0.6], ["raie_lune", 62.0, 0.0, 2.2], ["tortue_luth", 94.0, -3.0, 0.8], ["meduse_reine", 128.0, 3.4, 1.8], ["lune_geante", 164.0, -5.2, 0.6]],
	[["crabe_geant", 38.0, 4.2, 0.0], ["pieuvre_dumbo", 70.0, -3.2, 0.4], ["baudroie", 100.0, 3.4, 0.0], ["requin_baleine", 134.0, 0.0, 4.6], ["coelacanthe", 168.0, 4.6, -0.6]],
	[["lanternes_nuee", 32.0, -3.0, 0.8], ["regalec_geant", 66.0, 3.6, 1.6], ["calmar_geant", 102.0, -4.2, 1.2], ["cachalot", 138.0, 6.0, 3.2], ["sourire", 172.0, 0.0, 0.8]],
]

static var _data := {}
static var route := 0                ## la fosse que l'on visite : à régler avant d'entrer

var plan_ := {}
var beasts := {}                     ## espèce -> {node, mat, d: distance, side, up, r: rayon, seen…}
var _floor: Array[ShaderMaterial] = []
var _snow: MeshInstance3D
var _arches: Array[float] = []       ## à quelle distance du départ se trouve chaque arche


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Db.read_json("res://data/fosse.json")
	return _data


static func length() -> float:
	return float(data().long)


# --- le relief --------------------------------------------------------------------------------------------------------------------------

func axis(d: float) -> Vector3:
	## Le milieu du couloir à « d » mètres du départ : x, hauteur du fond, demi-largeur.
	var l: Array = plan_.axe
	var k := clampf(d / 2.0, 0.0, l.size() - 1.001)
	var i := int(k)
	var a: Array = l[i]
	var b: Array = l[i + 1]
	var u := k - i
	return Vector3(lerpf(a[0], b[0], u), lerpf(a[1], b[1], u), lerpf(a[2], b[2], u))


func height(x: float, z: float) -> float:
	## Hauteur du fond, mesurée depuis l'entrée.
	var g: Array = plan_.h
	var fx := clampf((x + 28.0) / 2.0, 0.0, (g[0] as Array).size() - 1.001)
	var fz := clampf((12.0 - z) / 2.0, 0.0, g.size() - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	return (lerpf(lerpf(g[j][i], g[j][i + 1], u), lerpf(g[j + 1][i], g[j + 1][i + 1], u), v)) * 0.1


func on_way(d: float, side := 0.0, up := 0.0) -> Vector3:
	## Une place dans le couloir : distance, côté, hauteur par rapport au chemin du sous-marin.
	var a := axis(d)
	return Vector3(a.x + side, a.y + HAUT + up, -d)


func under_arch(d: float) -> float:
	## 1 : on passe sous une arche, ou la caméra, six mètres derrière, y est encore. 0 : elle est loin. Dessous, on tient le milieu.
	var k := 0.0
	for a: float in _arches:
		k = maxf(k, smoothstep(a - 17.0, a - 7.0, d) * (1.0 - smoothstep(a + 11.0, a + 18.0, d)))
	return k


func ahead(d: float) -> Vector3:
	return (on_way(d + 2.5) - on_way(d - 2.5)).normalized()


# --- le décor ---------------------------------------------------------------------------------------------------------------------------

func _place() -> void:
	outdoors = true
	view = [8.0, 0.3]
	plan_ = data().fosses[route]
	for k in 4:
		var mi := show_mesh("fosse_%d" % (route + 1), "sol_%d" % (k + 1), Vector3.ZERO, 0.0, {}, false)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/abysse_sol.gdshader")
		m.set_shader_parameter("vagues", preload("res://assets/textures/eau_vagues.png"))
		m.set_shader_parameter("jour", 1.0 if route == 0 else 0.0)
		mi.material_override = m
		_floor.append(m)
	_plants()
	_props()
	_dust()
	_beasts()
	door = Vector2(ORIGIN.x, ORIGIN.z)


func mood() -> Dictionary:
	var h: Dictionary = HUMEURS[route]
	var m := {"nuit": 1.0, "dir": Vector3(-0.22, 0.94, 0.26), "force": h.force}
	for k: String in ["ciel", "sol", "bord", "soleil", "fond"]:
		m[k] = h[k]
	m["brume"] = [h.b0, h.b1, h.fond, 1.0]
	return m


func _tr(q: Array, sink := 0.05) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[2]))).scaled(Vector3.ONE * float(q[3])), Vector3(q[0], height(q[0], q[1]) - sink, q[1]))


func _crowd(n: String, list: Array, mat: Material, tints: Array) -> void:
	var bands := {}
	for q: Array in list:
		(bands.get_or_add(floori(float(q[1]) / TRANCHE), []) as Array).append(q)
	for b: int in bands:
		var l: Array = bands[b]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = not tints.is_empty()
		mm.mesh = Modeles.mesh("abysses", n)
		mm.instance_count = l.size()
		var mid := Vector3(l[0][0], height(l[0][0], l[0][1]), l[0][1])
		for i in l.size():
			var t := _tr(l[i])
			t.origin -= mid
			mm.set_instance_transform(i, t)
			if mm.use_colors:
				mm.set_instance_color(i, Color(tints[(i * 5 + b * 3 + n.length()) % tints.size()]))
		var mi := MultiMeshInstance3D.new()
		mi.name = n
		mi.multimesh = mm
		mi.position = mid
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = VUE + 14.0
		add_child(mi)


func _plants() -> void:
	var soft := {}
	for n: String in plan_.plantes:
		var flex: float = {"varech": 0.030, "varech_2": 0.042, "touffe": 0.30, "anemone": 0.12, "lanternes": 0.045, "lanternes_v": 0.045, "corail_eventail": 0.020}.get(n, 0.0)
		if not soft.has(flex):
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/abysse_plante.gdshader")
			m.set_shader_parameter("lueur_jour", 1.0)
			m.set_shader_parameter("souplesse", flex)
			m.set_shader_parameter("ecart", 0.0)
			m.set_shader_parameter("teinte_a", Color.WHITE if n != "anemone" else Color("#ff8fb0"))
			m.set_shader_parameter("teinte_b", Color("#8f6fd8"))
			soft[flex] = m
		_crowd(n, plan_.plantes[n], soft[flex], LieuAbysses.TEINTES.get(n, []))
		if LieuAbysses.LAMPES.has(n):
			for i in plan_.plantes[n].size():
				var q: Array = plan_.plantes[n][i]
				lights.put("%s%d" % [n, i], ORIGIN + Vector3(q[0], height(q[0], q[1]) + 1.3 * float(q[3]), q[1]), LieuAbysses.LAMPES[n], 1.4, 6.5)
	var stone := neon()
	for n: String in plan_.roches:
		_crowd(n, plan_.roches[n], stone, [])


func _props() -> void:
	for q: Array in plan_.decor:
		var t := {"teinte_a": Color("#b0596a"), "teinte_b": Color("#c9b48c"), "teinte_c": Color("#6f4f44")} if q[1] == "epave" else {}
		var mi := show_mesh(q[0], q[1], Vector3(q[2], q[3], q[4]), float(q[5]), t, false)
		mi.scale = Vector3.ONE * float(q[6])
		mi.visibility_range_end = VUE + 16.0
		if q[1] == "arche_roche":
			mi.scale.z *= 0.55               # une arche, pas un tunnel : elle ne reste pas longtemps devant la caméra
			_arches.append(-float(q[4]))
		if q[1] == "epave":
			mi.rotation.z = 0.16
			mi.rotation.x = -0.10
		elif q[1] == "ancre":
			mi.rotation.x = -0.42
		elif q[1] == "cheminee":
			_smoke(mi.position + Vector3(0, 2.4 * float(q[6]), 0), float(q[6]))


func _smoke(at: Vector3, k: float) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 9
	ball.rings = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = ball
	mm.instance_count = 26
	for i in 26:
		var a := i * 2.4
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a), 0, sin(a)) * (0.05 + 0.17 * sqrt(i / 26.0))))
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), fposmod(i * 0.37, 1.0), 0.6 + 0.4 * fposmod(i * 0.77, 1.0), 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = at
	mi.scale = Vector3.ONE * k
	mi.custom_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 12, 4))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = VUE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bulles.gdshader")
	mi.material_override = m
	add_child(mi)
	lights.put("fumee%d" % int(-at.z), ORIGIN + at + Vector3(0, 0.6, 0), Color("#ffb070"), 1.6, 7.5)


func _dust() -> void:
	## Les points clairs qui dérivent partout : la « neige » des grands fonds.
	var quad := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 260:
		var c := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		for u: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3(u.x, u.y, k * 0.01))
			uv.append(u)
			col.append(c)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = col
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_snow = MeshInstance3D.new()
	_snow.mesh = quad
	var dm := ShaderMaterial.new()
	dm.shader = preload("res://shaders/plancton.gdshader")
	_snow.material_override = dm
	_snow.custom_aabb = AABB(Vector3(-400, -400, -400), Vector3(800, 800, 800))
	_snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_snow)


# --- les bêtes --------------------------------------------------------------------------------------------------------------------------

## espèce -> [fichier, modèle, nage, longueur, ampleur, allure, taille, rayon pour la photo]
const CORPS := {
	"nautile": ["fosse", "nautile", 0, 1.0, 0.0, 1.0, 1.15, 1.4], "raie_lune": ["fosse", "raie_lune", 3, 2.2, 0.85, 1.5, 1.25, 2.4],
	"tortue_luth": ["fosse", "tortue_luth", 3, 1.7, 0.55, 1.9, 1.25, 1.7], "meduse_reine": ["fosse", "meduse_reine", 4, 3.2, 0.30, 1.4, 1.35, 2.2],
	"lune_geante": ["geants", "lune_geante", 1, 4.6, 0.25, 0.9, 1.0, 2.8], "crabe_geant": ["fosse", "crabe_geant", 6, 1.8, 0.16, 1.7, 1.0, 2.2],
	"pieuvre_dumbo": ["fosse", "pieuvre_dumbo", 7, 1.0, 0.34, 1.7, 1.15, 1.6], "baudroie": ["abysses", "baudroie", 1, 2.2, 0.14, 2.6, 1.7, 1.6],
	"requin_baleine": ["geants", "requin_baleine", 1, 9.0, 0.75, 1.0, 1.0, 4.6], "coelacanthe": ["fosse", "coelacanthe", 1, 3.2, 0.22, 1.5, 1.15, 1.8],
	"lanternes_nuee": ["abysses", "petit_poisson", 0, 1.0, 0.0, 1.0, 1.0, 2.0], "regalec_geant": ["geants", "regalec_geant", 1, 9.5, 0.9, 1.3, 0.9, 4.2],
	"calmar_geant": ["fosse", "calmar_geant", 5, 4.4, 0.42, 1.2, 1.0, 4.2], "cachalot": ["fosse", "cachalot", 2, 9.6, 0.65, 0.9, 1.0, 5.0],
	"sourire": ["fosse", "sourire", 0, 1.0, 0.0, 1.0, 1.0, 1.9],
}


func _beasts() -> void:
	for q: Array in LA[route]:
		var c: Array = CORPS[q[0]]
		var root := Node3D.new()
		root.name = q[0]
		add_child(root)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/fosse_bete.gdshader")
		m.set_shader_parameter("nage", c[2])
		m.set_shader_parameter("longueur", c[3])
		m.set_shader_parameter("ampleur", c[4])
		m.set_shader_parameter("allure", c[5])
		m.set_shader_parameter("graine", float(q[1]) * 0.37)
		m.set_shader_parameter("lueur", [0.75, 0.9, 1.25][route])
		if q[0] == "lanternes_nuee":
			m.set_shader_parameter("teinte_a", Color("#9af0ff"))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = Modeles.mesh(c[0], c[1])
			mm.instance_count = 46
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = m
			mi.custom_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 6, 8))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
		else:
			var mi := MeshInstance3D.new()
			mi.mesh = Modeles.mesh(c[0], c[1])
			mi.material_override = m
			mi.scale = Vector3.ONE * float(c[6])
			mi.extra_cull_margin = 3.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
		if q[0] == "baudroie":
			# sa petite lampe, au bout de sa canne : ce modèle-là regarde vers +Z
			root.get_child(0).rotation.y = PI * 0.5
		beasts[q[0]] = {"node": root, "mat": m, "d": float(q[1]), "side": float(q[2]), "up": float(q[3]), "r": float(c[7]), "show": 1.0}
		if q[0] in ["meduse_reine", "baudroie", "lanternes_nuee", "calmar_geant", "sourire", "raie_lune"]:
			lights.put("bete_" + String(q[0]), ORIGIN + on_way(float(q[1])), {"meduse_reine": Color("#ff9ad0"), "baudroie": Color("#ffe58f"), "lanternes_nuee": Color("#8fe8ff"), "calmar_geant": Color("#ffb08a"), "sourire": Color("#ffe9a0"), "raie_lune": Color("#9fd0ff")}[q[0]], 1.5, 8.0)
	if route == 2:
		var tiny := show_mesh("fosse", "petit_malin", Vector3(0, -50, 0), 0.0, {}, false)
		beasts.sourire["petit"] = tiny


func only(there: Array) -> void:
	## Qui est de sortie aujourd'hui : la bête rare ne vient pas à chaque fois.
	for e: String in beasts.keys():
		beasts[e].node.visible = e in there
		beasts[e]["la"] = e in there


static func shy(e: String) -> bool:
	## Celles que le phare fait fuir : elles ne se montrent que dans le noir.
	return e in ["baudroie", "lanternes_nuee", "sourire"]


func place(e: String, t: float, sub: Vector3, d: float, lamp: float, delta: float) -> void:
	## Où est cette bête, ce qu'elle fait, et si on la voit. « sub » : le sous-marin, « d » : sa distance, « lamp » : la force du phare.
	var b: Dictionary = beasts[e]
	var n: Node3D = b.node
	if not b.get("la", true) or absf(float(b.d) - d) > 62.0:
		n.visible = false
		return
	n.visible = true
	var at := on_way(b.d, b.side, b.up)
	var yaw := 0.0                       # tête vers +X
	var near := clampf(1.0 - (float(b.d) - d) / 34.0, 0.0, 1.6)      # 0 : loin devant ; 1 : on y est
	match e:
		"nautile":
			at += Vector3(sin(t * 0.4) * 0.9, sin(t * 0.9) * 0.5, 0)
			yaw = -PI * 0.5 + 0.7 + sin(t * 0.4) * 0.4
		"raie_lune":
			at += Vector3(lerpf(-11.0, 11.0, clampf(near * 0.86 - 0.18, 0.0, 1.0)), sin(t * 0.6) * 0.4, 0)
			yaw = -0.35 + sin(t * 0.3) * 0.15
			n.rotation.z = 0.0
		"tortue_luth":
			# elle nous accompagne un moment
			at = on_way(maxf(float(b.d), minf(d + 7.0, float(b.d) + 26.0)), b.side + sin(t * 0.5) * 0.8, float(b.up) + sin(t * 0.7) * 0.4)
			var f := ahead(clampf(d + 7.0, float(b.d), float(b.d) + 26.0))
			yaw = atan2(-f.z, f.x)
		"meduse_reine":
			at.y += sin(t * 0.7) * 0.8
			yaw = -PI * 0.5 + 0.3 + sin(t * 0.25) * 0.5
		"lune_geante":
			at += Vector3(sin(t * 0.2) * 1.2, sin(t * 0.35) * 0.6, 0)
			yaw = -PI * 0.5 + 0.9 + sin(t * 0.2) * 0.3
		"crabe_geant":
			at.y = height(at.x + sin(t * 0.25) * 1.4, at.z) + 1.36
			at.x += sin(t * 0.25) * 1.4
			yaw = -PI * 0.5 - 0.25
		"pieuvre_dumbo":
			at += Vector3(sin(t * 0.5) * 1.4, sin(t * 1.1) * 0.7, cos(t * 0.5) * 0.8)
			yaw = -PI * 0.5 + sin(t * 0.4) * 0.5
		"baudroie":
			at += Vector3(sin(t * 0.45) * 1.8, sin(t * 0.8) * 0.3, cos(t * 0.45) * 1.0)
			yaw = -PI * 0.5 + cos(t * 0.45) * 0.7
		"requin_baleine":
			at.z += lerpf(-16.0, 30.0, clampf(near * 0.7, 0.0, 1.0))
			at.x += sin(t * 0.25) * 1.6
			yaw = -PI * 0.5 + cos(t * 0.25) * 0.10
		"coelacanthe":
			at += Vector3(sin(t * 0.3) * 0.7, sin(t * 0.6) * 0.3, 0)
			yaw = -PI * 0.5 - 0.9
		"lanternes_nuee":
			at.y += sin(t * 0.5) * 0.4
			_swarm(n.get_child(0), t, lamp)
		"regalec_geant":
			at += Vector3(sin(t * 0.3) * 0.8, sin(t * 0.4) * 0.5, lerpf(-6.0, 9.0, clampf(near * 0.7, 0.0, 1.0)))
			yaw = -PI * 0.5 + 0.35
		"calmar_geant":
			# curieux : il se tourne vers nous et s'approche
			at = at.lerp(sub + (at - sub).normalized() * 6.4, 0.45 * smoothstep(0.55, 1.0, near))
			var g := sub - at
			yaw = atan2(-g.z, g.x) + 0.45
			at.y += sin(t * 0.6) * 0.4
		"cachalot":
			at.z += lerpf(-20.0, 34.0, clampf(near * 0.72, 0.0, 1.0))
			at.x += lerpf(4.0, -3.0, clampf(near * 0.7, 0.0, 1.0))
			yaw = -PI * 0.5 - 0.16
		"sourire":
			at += Vector3(sin(t * 0.6) * 0.5, sin(t * 0.9) * 0.3, 0)
			yaw = -PI * 0.5
	n.position = at
	n.rotation.y = yaw
	lights.move("bete_" + e, ORIGIN + at + Vector3(0, 0.6, 0)) if lights.has_method("move") else null
	# les timides s'effacent quand on les éclaire
	var seen := 1.0
	if shy(e):
		seen = 1.0 - smoothstep(0.15, 0.6, lamp)
	b.show = move_toward(float(b.show), seen, delta * 1.6)
	(b.mat as ShaderMaterial).set_shader_parameter("montre", b.show)
	if e == "sourire":
		var tiny: Node3D = b.petit
		tiny.visible = float(b.show) < 0.6
		tiny.position = at + Vector3(0, -0.1, 0)
		tiny.rotation.y = yaw + sin(t * 5.0) * 0.25


func _swarm(mi: MultiMeshInstance3D, t: float, lamp: float) -> void:
	var wide := 1.0 + 1.6 * smoothstep(0.15, 0.8, lamp)
	for i in mi.multimesh.instance_count:
		var a := i * 2.4 + t * (0.55 + 0.12 * (i % 3))
		var r := (0.7 + 1.9 * fposmod(i * 0.618, 1.0)) * wide
		var p := Vector3(cos(a) * r, sin(i * 1.9 + t * 0.7) * 1.3 * wide, sin(a) * r)
		mi.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a).scaled(Vector3.ONE * (1.5 + 0.8 * fposmod(i * 0.37, 1.0))), p))


func spot(e: String) -> Vector3:
	## Le milieu de la bête, dans le monde.
	var b: Dictionary = beasts[e]
	return ORIGIN + (b.node as Node3D).position + Vector3(0, {"meduse_reine": -0.4, "crabe_geant": 0.1}.get(e, 0.1), 0)
