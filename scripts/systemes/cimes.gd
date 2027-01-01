class_name Cimes
extends Systeme
## Les deux îles du bout du monde. Au Volcan, trois braseros éteints ; au Grand Froid, trois cloches prises dans la glace. Une pierre de feu
## pour chacun, et la grande porte s'ouvre : derrière, un donjon, son roi, un coffre et un nouveau familier (voir LieuForge, LieuGlacier).
## Le relief vient de tools/art/cimes_sol.py, le décor de tools/art/cimes.py. Ce qui est fait reste fait.
##
## Jeu.state.cimes = {volcan: {faits: [rangs des braseros rallumés]}, froid: {faits: [rangs des cloches libérées]}}

const CLES := 3                      ## braseros, ou cloches
const BOIS := 8                      ## sans pierre de feu, un petit feu de bois suffit
const ILES := {
	"volcan": {
		"lieu": "forge", "fichier": "volcan", "points": "braseros", "bete": "dragon_feu", "chef": "Sire Fournaise", "seuil": [1.6, 3.2],
		"ouvert": "La porte du volcan est ouverte !", "reste": "Brasero rallumé ! Il en reste %d.", "but": "Braseros rallumés : %d sur 3",
		"ferme": ["La grande porte du volcan. Trois anneaux de pierre l'entourent. Ils sont éteints.", "Trois braseros, quelque part sur l'île, doivent brûler en même temps. Une pierre de feu pour chacun, et la porte s'ouvrira."],
		"froid": ["Un grand brasero, froid depuis très longtemps.", "Il lui faut une pierre de feu : de petits cailloux sombres, avec des fentes qui luisent. Il y en a partout sur cette île. Huit bûches feraient aussi l'affaire."],
		"sol": {"herbe_a": Color("#3b3640"), "herbe_b": Color("#5e545c"), "sable_a": Color("#5a5058"), "sable_b": Color("#3d3540"), "terre": Color("#a8603f"), "roche_a": Color("#241f2c"), "roche_b": Color("#6b5c66"),
			"brin_herbe_a": Color("#6b4a3a"), "brin_herbe_b": Color("#b0703f"), "brin_pointe": Color("#e8a850")},
	},
	"froid": {
		"lieu": "glacier", "fichier": "froid", "points": "blocs", "bete": "yeti", "chef": "Le Roi Glaglagla", "seuil": [-1.2, 3.4],
		"ouvert": "La porte de la montagne est ouverte !", "reste": "Cloche libérée ! Il en reste %d.", "but": "Cloches libérées : %d sur 3",
		"ferme": ["La grande porte de la montagne. Trois étoiles y attendent, sans lumière.", "Les trois cloches du Nord sont prises dans la glace, quelque part sur l'île. Une pierre de feu pour chacune, et la porte s'ouvrira."],
		"froid": ["Un énorme bloc de glace. Il y a une cloche dedans.", "Il faut du feu : une pierre de feu, comme on en trouve sur l'île du Volcan. Huit bûches feraient aussi l'affaire."],
		"sol": {},
	},
}
const ROUGE := Color("#ff9a4a")
const GLACE := Color("#a8e4ff")
const PARVIS := Vector2(3.0, 2.9)    ## devant la porte de la montagne : à quelle distance, et de quel rayon

var _acts: Array[Interactable] = []
var _node: Node3D
var lava: Lave                       ## la coulée du volcan, quand on y est
var _keys: Array[Dictionary] = []    ## les trois braseros, ou les trois cloches : {pos, feu, bloc, cloche, act}
var _marks: Array[MeshInstance3D] = []      ## les trois lumières de la porte
var _doors: Array[MeshInstance3D] = []
var _open := 0.0
var _busy := false
var _t := 0.0
var _walls: Array[int] = []
var _solid := {}


# --- règles (sans affichage) -----------------------------------------------------------------------------------------------------

static func is_one(id: String) -> bool:
	return ILES.has(id)


static func here() -> String:
	## L'île du bout du monde où l'on se trouve, « » ailleurs.
	var id: String = Jeu.visite.get("reve", "")
	return id if ILES.has(id) else ""


static func isle_of(lieu: String) -> String:
	for id: String in ILES:
		if ILES[id].lieu == lieu:
			return id
	return ""


static func rock(kind: String, w: IslandWorld) -> Mesh:
	## Le rocher de cette île : au volcan, du basalte où le feu dort encore.
	return Modeles.mesh("volcan", kind.replace("rocher", "roc_")) if here() == "volcan" and kind.begins_with("rocher") else w.meshes[kind]


static func store(id: String) -> Dictionary:
	return Jeu.state.get_or_add("cimes", {}).get_or_add(id, {"faits": []})


static func lit(id: String) -> int:
	return (store(id).faits as Array).size()


static func opened(id: String) -> bool:
	return lit(id) >= CLES


static func wins(id: String) -> int:
	## Fois où son roi a été battu.
	return int(Defis.mine()[ILES[id].lieu].vaincus)


static func sky(w: String) -> String:
	## Au Grand Froid, la pluie n'a jamais le temps d'arriver : il neige. Au Volcan, c'est la neige qui n'y arrive pas.
	match here():
		"froid":
			return "neige" if w in ["pluie", "orage", "nuages"] else w
		"volcan":
			return "nuages" if w == "neige" else w
	return w


static func look(l: String) -> String:
	## La saison que l'on y voit : l'hiver toute l'année d'un côté, l'été de l'autre.
	return {"froid": "hiver", "volcan": "ete"}.get(here(), l)


static func spot_of(what: String, m: Main) -> Vector2:
	## L'endroit d'une quête : le port quand on est chez soi, le bon coin de l'île quand on y est.
	var id := here()
	if id == "":
		return m.batiments.threshold("port")
	var l: Dictionary = m.data.layout
	match what:
		"cles":
			var from := m.player.pos2()
			var best := Vector2.INF
			for k in CLES:
				var p: Array = l[ILES[id].points][k]
				var q := Vector2(p[0], p[1])
				if not _done(id, k) and (best == Vector2.INF or from.distance_to(q) < from.distance_to(best)):
					best = q
			return best if best != Vector2.INF else Vector2(l.porte[0], l.porte[1] + 1.6)
		"ermite":
			var w := Ermites.of(id)
			return m.folk.all[w].pos2() if m.folk.all.has(w) else Ermites.nook(w)
	return Vector2(l.porte[0], l.porte[1] + 1.6)


func on_map() -> Array:
	## Ce que la carte montre en plus : la grande porte, les trois braseros ou les trois cloches, la source.
	var id := here()
	var l: Dictionary = main.data.layout
	var out := [["La grande porte", Vector2(l.porte[0], l.porte[1] + 1.0), "porte"], ["Chez %s" % Db.habitants[Ermites.of(id)].nom, Vector2(l.maison[0], l.maison[1]), "maison"]]
	for k in CLES:
		var c: Array = l[ILES[id].points][k]
		out.append([("Brasero rallumé" if _done(id, k) else "Brasero éteint") if id == "volcan" else ("Cloche libérée" if _done(id, k) else "Cloche dans la glace"), Vector2(c[0], c[1]), "braise" if id == "volcan" else "cloche"])
	if id == "volcan":
		out.append(["La source chaude", Vector2(l.bassin[0], l.bassin[1]), "goutte"])
	return out


# --- le décor ------------------------------------------------------------------------------------------------------------------------

func clear() -> void:
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()
	_keys.clear()
	_marks.clear()
	_doors.clear()
	_walls.clear()
	main.walk.ponds.clear()
	if _node:
		_node.queue_free()
		_node = null
		lava = null
	if not _solid.is_empty():
		main.batiments.others.erase(_solid)
		_solid = {}


func load_world() -> void:
	var id := here()
	if id == "":
		return
	var L: Dictionary = main.data.layout
	_node = Node3D.new()
	_node.name = "Cime"
	main.world.add_child(_node)
	var glow := Modeles.objet({"lueur_jour": 1.0})
	var hot := Modeles.objet({"lueur_jour": 1.0, "lueur": Color("#ff8a3c")})
	var gate := Vector2(L.porte[0], L.porte[1])
	var peak := Vector2(L.cime[0], L.cime[1])
	var y0 := main.data.height(gate.x, gate.y + 1.5)
	# la montagne : si la caméra se retrouve dedans, elle s'en va en entier, avec ses coulées
	var top := Vector3(peak.x, y0 - 0.25, peak.y)
	var mount := _put(id, "cime", top, 0.0, hot if id == "volcan" else null)
	if id == "volcan":
		var flow := _put(id, "coulees", top, 0.0, Lave.matter("flanc"))
		flow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flow.reparent(mount)
	_solid = Batiments.solid("cime_" + id, top, 0.0, mount)
	if not _solid.is_empty():
		main.batiments.others.append(_solid)
	main.walk.add_circle(peak.x, peak.y, 9.2)
	for k in 9:
		var a := lerpf(0.12, PI - 0.12, k / 8.0)
		if absf(cos(a)) > 0.24:
			main.walk.add_circle(peak.x + cos(a) * 9.0, peak.y + sin(a) * 9.0, 2.2)
	_gate(id, gate, y0, glow)
	_keys_of(id, L, glow)
	if id == "volcan":
		_lava(L)
		_smoke(Vector3(peak.x, y0 + 15.6, peak.y))
		_put(id, "cratere", Vector3(peak.x, y0 - 0.25, peak.y), 0.0, hot)
		main.lights.put("cratere", Vector3(peak.x, y0 + 17.0, peak.y), ROUGE, 2.2, 14.0, 0.5)
	else:
		_ice(L)
	_home_of(id, L, glow)
	_dressing(id, L, glow)


func _put(file: String, mesh: String, p: Vector3, yaw := 0.0, mat: Material = null, s := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh(file, mesh)
	mi.material_override = mat if mat else main.world.objet_mat
	mi.position = p
	mi.rotation.y = yaw
	mi.scale = s
	mi.layers = 1 | 2
	_node.add_child(mi)
	return mi


func _act(i: Interactable) -> Interactable:
	_acts.append(main.inter.add(i))
	return i


func _gate(id: String, p: Vector2, y: float, glow: ShaderMaterial) -> void:
	## La façade, ses deux battants et ses trois lumières.
	_put(id, "facade", Vector3(p.x, y, p.y), 0.0, glow)
	_put(id, "vestibule", Vector3(p.x, y, p.y), 0.0, LieuSpecial.neon()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # la galerie, derrière les battants
	for s: float in [-1.0, 1.0]:
		# le battant de droite est l'image de celui de gauche dans un miroir : ses ferrures et son anneau sont du bon côté
		_doors.append(_put(id, "battant", Vector3(p.x + s * 1.36, y, p.y + 0.18), 0.0, glow, Vector3(-s, 1.0, 1.0)))
		main.walk.add_circle(p.x + s * (2.1 if id == "volcan" else 2.45), p.y + (0.15 if id == "volcan" else 0.35), 0.80 if id == "volcan" else 0.95)
	_walls.append(main.walk.add_box(p.x, p.y - 0.10, 1.5, 0.35))
	for k in CLES:
		var at: Vector3 = [Vector3(-1.62, 1.75, 0.80), Vector3(0, 4.02, 0.78), Vector3(1.62, 1.75, 0.80)][k] if id == "volcan" else [Vector3(-1.52, 3.72, 0.74), Vector3(0, 4.50, 0.74), Vector3(1.52, 3.72, 0.74)][k]
		var m := _put(id, "rune" if id == "volcan" else "etoile", Vector3(p.x, y, p.y) + at, 0.0, Modeles.objet({"lueur_jour": 1.0}), Vector3.ONE * (1.05 if id == "volcan" else 1.0))
		_marks.append(m)
		_mark(k, k < lit(id))
	_open = 1.0 if opened(id) else 0.0
	_swing()
	var i := Interactable.make("porte_cime", Vector3(p.x, y + 1.0, p.y + 0.5), 2.3, "Entrer" if opened(id) else "Regarder la porte", "porte", {}, 3)
	i.stand = p + Vector2(0, 1.5)
	_act(i)
	main.lights.put("porte_cime", Vector3(p.x, y + 2.2, p.y + 1.6), ROUGE if id == "volcan" else GLACE, 1.3, 6.0, 0.3)
	if opened(id):
		_hall_light(id)


func _hall_light(id: String) -> void:
	## La lueur de la galerie, quand la porte est ouverte.
	var l: Array = main.data.layout.porte
	main.lights.put("galerie_cime", Vector3(l[0], main.data.height(l[0], l[1] + 1.5) + 1.7, l[1] - 2.2), ROUGE if id == "volcan" else GLACE, 1.6, 5.5, 0.25)


func _mark(k: int, on: bool) -> void:
	var id := here()
	var m: ShaderMaterial = _marks[k].material_override
	var c := (ROUGE if id == "volcan" else Color("#fff0a8")) if on else Color("#3d3444") if id == "volcan" else Color("#5f7aa6")
	m.set_shader_parameter("lueur", c)
	m.set_shader_parameter("lueur_force", 1.5 if on else 0.55)


func _swing() -> void:
	var a := smoothstep(0.0, 1.0, _open) * deg_to_rad(104.0)
	_doors[0].rotation.y = a
	_doors[1].rotation.y = -a


func _keys_of(id: String, L: Dictionary, glow: ShaderMaterial) -> void:
	for k in CLES:
		var c: Array = L[ILES[id].points][k]
		var p := main.world.ground_pos(c[0], c[1])
		var d := {"pos": p, "k": k}
		if id == "volcan":
			_put(id, "brasero", p, k * 0.7, null)
			var f := Poses.flame_node()
			f.position = p + Vector3(0, 1.0, 0)
			f.scale = Vector3.ONE * 1.7
			_node.add_child(f)
			d["feu"] = f
			main.walk.add_circle(p.x, p.z, 0.78)
		else:
			d["cloche"] = _put(id, "cloche", p, 0.4 * (k - 1), glow)
			var b := _put(id, "bloc", p, 0.5 * k, _frost())
			d["bloc"] = b
			main.walk.add_circle(p.x, p.z, 0.86)
		var i := Interactable.make("cle_cime", p + Vector3(0, 0.7, 0), 2.0, "", "", {"k": k}, 2)
		d["act"] = _act(i)
		_keys.append(d)
		_key_state(k)


func _key_state(k: int) -> void:
	## L'état d'un brasero ou d'une cloche, tel que la partie s'en souvient.
	var id := here()
	var d := _keys[k]
	var on := _done(id, k)
	var i: Interactable = d.act
	if id == "volcan":
		(d.feu as Node3D).visible = on
		i.label = "Se réchauffer" if on else "Rallumer le brasero"
		i.icon = "braise"
		if on:
			main.lights.put("brasero_cime%d" % k, d.pos + Vector3(0, 1.7, 0), ROUGE, 1.9, 7.0, 0.35, true)
	else:
		(d.bloc as Node3D).visible = not on
		i.label = "Sonner la cloche" if on else "Faire fondre la glace"
		i.icon = "etoile" if on else "neige"


static func _done(id: String, k: int) -> bool:
	return (store(id).faits as Array).any(func(n: Variant) -> bool: return int(n) == k)


func _frost() -> StandardMaterial3D:
	## La glace des blocs : on devine la cloche au travers.
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.72, 0.90, 1.0, 0.62)
	m.vertex_color_use_as_albedo = false
	m.roughness = 0.12
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.rim = 0.8
	m.emission_enabled = true
	m.emission = Color("#5fa8e0")
	m.emission_energy_multiplier = 0.22
	return m


func _lava(L: Dictionary) -> void:
	## La coulée (voir Lave) suit le lit creusé dans la terre, de la montagne à la mer. On ne la traverse que par les ponts.
	var pts: Array = L.lave
	lava = Lave.new()
	_node.add_child(lava)
	var last := lava.flow(pts, L.ponts, main.data.height, main.fx)
	# les ponts d'abord : là, rien ne barre le passage
	var spans: Array[Vector2] = []
	for b: Array in L.ponts:
		var c := Vector2(b[0], b[1])
		var yaw := deg_to_rad(float(b[2]))
		spans.append(c)
		for j in 6:
			var o := Vector2(0, -2.5 + j).rotated(-yaw)
			_put("volcan", "pont", Vector3(c.x + o.x, float(b[3]) + 0.02, c.y + o.y), yaw, null, Vector3(1.0, 1.0, 1.02))
		var y := float(b[3]) + 0.06
		main.walk.add_floor(c.x, c.y, 1.0, 3.1, yaw, func(_x: float, _z: float) -> float: return y)
		for s: float in [-1.0, 1.0]:
			var o := Vector2(s * 1.16, 0).rotated(-yaw)
			main.walk.add_box(c.x + o.x, c.y + o.y, 0.14, 2.5, yaw)
	for k in range(0, last + 1, 3):
		var p := Vector2(pts[k][0], pts[k][1])
		if spans.all(func(c: Vector2) -> bool: return c.distance_to(p) > 2.35):
			main.walk.add_circle(p.x, p.y, 1.90)      # jusqu'au milieu du bourrelet
	for k in range(6, last, 22):
		main.lights.put("lave%d" % k, Vector3(pts[k][0], float(pts[k][2]) + 1.5, pts[k][1]), Color("#ff7a30"), 1.5, 7.0, 0.35)
	# là où elle touche la mer, l'eau siffle
	var e: Array = pts[mini(last, pts.size() - 1)]
	_steam(Vector3(e[0], 0.15, e[1]), 2.2, 10, Color(0.94, 0.94, 0.97, 0.42), 1.5)
	var b2: Array = L.bassin
	_steam(Vector3(b2[0], float(L.niveau_bassin) + 0.1, b2[1]), float(b2[2]) * 0.62, 9, Color(1, 1, 1, 0.30), 0.55)
	_act(Interactable.make("source_cime", Vector3(b2[0] + float(b2[2]) + 0.35, float(L.niveau_bassin) + 0.4, b2[1]), 1.6, "Tremper les pieds", "goutte", {}, 1))


func _steam(p: Vector3, wide: float, n: int, c: Color, up: float) -> CPUParticles3D:
	var q := CPUParticles3D.new()
	q.amount = n
	q.lifetime = 4.2
	q.preprocess = 4.2
	q.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	q.emission_sphere_radius = wide
	q.direction = Vector3.UP
	q.spread = 14.0
	q.gravity = Vector3(0.10, 0.12, 0.02)
	q.initial_velocity_min = up * 0.5
	q.initial_velocity_max = up
	q.scale_amount_min = 0.7
	q.scale_amount_max = 1.5
	q.mesh = main.fx._quad(1.5, main.fx._sprite_mat("p_doux"))
	q.color = c
	q.color_ramp = main.fx._fade()
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = p
	_node.add_child(q)
	return q


func _smoke(p: Vector3) -> void:
	## Le panache, tout là-haut, et quelques étincelles.
	var s := _steam(p, 1.6, 16, Color(0.42, 0.36, 0.42, 0.62), 2.1)
	s.name = "Panache"
	s.lifetime = 8.0
	s.preprocess = 8.0
	s.gravity = Vector3(0.34, 0.10, 0.04)
	s.scale_amount_min = 1.6
	s.scale_amount_max = 3.6
	var e := _steam(p, 1.4, 12, Color("#ffb45a"), 3.4)
	e.lifetime = 2.6
	e.mesh = main.fx._quad(0.30, main.fx._sprite_mat("p_doux", true))
	e.gravity = Vector3(0.3, -1.1, 0)
	e.spread = 32.0


func _ice(L: Dictionary) -> void:
	## Le lac gelé : on marche dessus.
	var b: Array = L.bassin
	var y := float(L.niveau_bassin) + 0.10
	var r := float(b[2])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(0, 0))
	st.add_vertex(Vector3(b[0], y, b[1]))
	for k in n:
		var a := TAU * k / n
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1, 0))
		st.add_vertex(Vector3(b[0] + cos(a) * r * 1.22, y, b[1] + sin(a) * r * 1.14))
	for k in n:
		st.add_index(0)
		st.add_index(1 + k)
		st.add_index(1 + (k + 1) % n)
	var mi := MeshInstance3D.new()
	mi.name = "Glace"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/glace.gdshader")
	m.set_shader_parameter("bruit", preload("res://assets/textures/bruit.png"))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | 2
	_node.add_child(mi)
	for k in 6:
		# un disque, en six bandes qui se croisent
		var a := PI * k / 6.0
		main.walk.add_floor(b[0], b[1], r * 1.08, r * 0.31, a, func(_x: float, _z: float) -> float: return y)
	main.walk.ponds.append(Vector3(b[0], b[1], r * 1.10))
	_forecourt(Vector2(L.porte[0], L.porte[1] + PARVIS.x), PARVIS.y)


func _forecourt(c: Vector2, r: float) -> void:
	## Le parvis gelé, devant la grande porte : un miroir de glace posé sur la neige, où l'on arrive en glissant.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 9
	var n := 44
	for i in rings + 1:
		for k in n:
			var a := TAU * k / n
			var q := r * i / rings * (1.0 + 0.05 * sin(a * 3.0 + 0.7) + 0.03 * sin(a * 7.0))
			var x := c.x + cos(a) * q * 1.12
			var z := c.y + sin(a) * q * 0.92
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(float(i) / rings, 0))
			st.add_vertex(Vector3(x, main.data.height(x, z) + 0.035, z))
	for i in rings:
		for k in n:
			var p := i * n + k
			var q := i * n + (k + 1) % n
			for v: int in [p, p + n, q + n, p, q + n, q]:
				st.add_index(v)
	var mi := MeshInstance3D.new()
	mi.name = "Parvis"
	mi.mesh = st.commit()
	mi.material_override = (_node.get_node("Glace") as MeshInstance3D).material_override
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | 2
	_node.add_child(mi)
	main.walk.ponds.append(Vector3(c.x, c.y, r * 0.93))
	main.world.refresh_grass(c, r * 1.1)          # rien ne pousse à travers la glace


func _home_of(id: String, L: Dictionary, glow: ShaderMaterial) -> void:
	## La maison de l'ermite : la forge d'Escarbille, l'igloo de Grésil.
	var c: Array = L.maison
	var p := main.world.ground_pos(c[0], c[1])
	if id == "volcan":
		_put(id, "forge", p, deg_to_rad(26.0), glow)
		main.walk.add_box(p.x, p.z, 1.55, 1.05, deg_to_rad(26.0))
		main.lights.put("forge", p + Vector3(0.6, 1.3, 1.3), ROUGE, 1.7, 6.0, 0.4, true)
	else:
		_put(id, "igloo", p + Vector3(0, 0.02, 0), deg_to_rad(-20.0), glow)
		main.walk.add_circle(p.x, p.z, 1.95)
		_put(id, "traineau", p + Vector3(3.0, 0.0, 1.0), deg_to_rad(40.0))
		main.walk.add_circle(p.x + 3.0, p.z + 1.0, 0.62)
		main.lights.put("igloo", p + Vector3(-0.8, 0.8, 2.2), Color("#ffd48a"), 1.4, 5.0, 0.2)


func _dressing(id: String, L: Dictionary, glow: ShaderMaterial) -> void:
	## Ce qui pousse là-bas : des arbres brûlés, des orgues de basalte et des fumerolles ; ou des stalagmites, une arche et de drôles de bonshommes.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var kinds: Array = [["colonnes_1", 0.95, 5], ["colonnes_2", 1.35, 4], ["colonnes_3", 0.72, 5], ["arbre_brule_1", 0.30, 6], ["arbre_brule_2", 0.30, 6], ["fumerolle", 0.62, 5]] if id == "volcan" else [["stalagmites_1", 0.82, 6], ["stalagmites_2", 1.20, 4], ["stalagmites_3", 0.55, 7], ["bonhomme", 0.85, 3]]
	var taken: Array[Vector3] = []
	for k: String in ["arbres", "rochers"]:
		for o: Dictionary in L[k]:
			taken.append(Vector3(o.x, o.z, 1.1))
	for q: Array in L.trouvailles + L.rivage:
		taken.append(Vector3(q[0], q[1], 0.6))
	for k: String in ["depart", "secret", "stele", "porte", "maison"]:
		taken.append(Vector3(L[k][0], L[k][1], 3.4))
	taken.append(Vector3(L.cime[0], L.cime[1], 11.6))
	if id == "froid":
		taken.append(Vector3(L.porte[0], L.porte[1] + PARVIS.x, PARVIS.y * 1.2))      # le parvis gelé reste libre
	taken.append(Vector3(L.bassin[0], L.bassin[1], float(L.bassin[2]) + 1.0))
	taken.append(Vector3(L.ponton.x, L.ponton.z, 3.0))
	for q: Array in L[ILES[id].points]:
		taken.append(Vector3(q[0], q[1], 2.0))
	for q: Array in L.get("lave", []):
		taken.append(Vector3(q[0], q[1], 1.9))
	for way: Array in L.chemins:
		for q: Array in way:
			taken.append(Vector3(q[0], q[1], 1.35))
	var n := 0
	for kind: Array in kinds:
		for c in int(kind[2]):
			for go in 60:
				var p := Vector2(rng.randf_range(-36, 36), rng.randf_range(-33, 30))
				var r: float = kind[1]
				if main.data.height(p.x, p.y) < 0.95 or not main.walk.ground_ok(p.x, p.y) or not main.walk.ground_ok(p.x + r, p.y) or not main.walk.ground_ok(p.x - r, p.y) or not main.walk.ground_ok(p.x, p.y + r) or not main.walk.ground_ok(p.x, p.y - r):
					continue
				if taken.any(func(t: Vector3) -> bool: return Vector2(t.x, t.y).distance_to(p) < t.z + r):
					continue
				taken.append(Vector3(p.x, p.y, r + 0.7))
				var s := rng.randf_range(0.82, 1.18)
				var at := main.world.ground_pos(p.x, p.y)
				_put(id, kind[0], at, rng.randf() * TAU if kind[0] != "bonhomme" else rng.randf_range(-0.7, 0.7), glow if kind[0] in ["fumerolle", "stalagmites_1", "stalagmites_2", "stalagmites_3"] else null, Vector3.ONE * s)
				main.walk.add_circle(p.x, p.y, r * s)
				if kind[0] == "fumerolle":
					_steam(at + Vector3(0, 0.35, 0), 0.25, 5, Color(0.92, 0.88, 0.90, 0.40), 1.1)
				n += 1
				break
	if id == "froid":
		var d: Array = L.chemins[0][5]
		_put(id, "arche", main.world.ground_pos(d[0], d[1]), 0.0, glow)
		for s: float in [-1.0, 1.0]:
			main.walk.add_circle(float(d[0]) + s * 2.72, d[1], 0.62)
	set_meta("decors", n)


func _process(delta: float) -> void:
	if _node == null or main.inside:
		return
	_t += delta
	for d in _keys:
		if d.has("feu") and (d.feu as Node3D).visible:
			var k := _t * 7.0 + float(d.k) * 2.0
			(d.feu as Node3D).scale = 1.7 * Vector3(1.0 + 0.06 * sin(k * 1.7), 1.0 + 0.13 * sin(k) + 0.06 * sin(k * 2.3), 1.0 + 0.06 * cos(k * 1.9))
			(d.feu as Node3D).rotation.y += delta * 0.8


# --- ce que l'on y fait ---------------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"cle_cime":
			_key(int(i.data.k))
		"porte_cime":
			_door()
		"source_cime":
			_soak(i)
		_:
			return false
	return true


func _key(k: int) -> void:
	var id := here()
	if id == "" or _busy or main._busy:
		return
	if _done(id, k):
		if id == "volcan":
			main.player.avatar.set_expression("content", 4.0)
			main.player.avatar.play_action("clap")
			main.fx.burst("etincelle", _keys[k].pos + Vector3(0, 1.5, 0), 10)
			Son.play("feu", -8.0)
		else:
			_ring(k)
		return
	var by := "pierre_feu" if Jeu.total("pierre_feu") > 0 else ("bois" if Jeu.total("bois") >= BOIS else "")
	if by == "":
		main._narrate(ILES[id].froid)
		return
	_busy = true
	main._busy = true
	main.player.locked = true
	Jeu.use(by, 1 if by == "pierre_feu" else BOIS)
	main.player.face_toward(_keys[k].pos)
	main.player.avatar.play_action("pickup")
	await main._wait(0.45)
	if here() != id:
		_busy = false
		return
	Settings.vibrate(35)
	store(id).faits.append(k)
	Jeu.stat("cles_cimes")
	Jeu.gain(Jeu.share(0.01, 6))
	if id == "volcan":
		Son.play("feu", 0.0)
		Son.play("elan", -6.0, 0.7)
		_key_state(k)
		var f: Node3D = _keys[k].feu
		f.scale = Vector3.ONE * 0.05
		for n in 3:
			main.fx.burst("etincelle", _keys[k].pos + Vector3(randf_range(-0.3, 0.3), 1.3, randf_range(-0.3, 0.3)), 14)
	else:
		var b: Node3D = _keys[k].bloc
		Son.play("goutte", -2.0)
		var tw := create_tween()
		tw.tween_property(b, "scale", Vector3(1.12, 0.02, 1.12), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		for n in 5:
			main.fx.burst("eau", _keys[k].pos + Vector3(randf_range(-0.7, 0.7), 1.3 - n * 0.24, randf_range(-0.7, 0.7)), 10)
			Son.play("goutte", -6.0, randf_range(0.8, 1.2))
			await main._wait(0.28)
		_key_state(k)
		_ring(k)
	await main._wait(0.9)
	await _show_gate(id)
	_busy = false
	main.save()
	main._refresh_goal()


func _ring(k: int) -> void:
	Son.play("cloches", -3.0, [0.84, 1.0, 1.18][k])
	Settings.vibrate(20)
	main.fx.burst("etoile", _keys[k].pos + Vector3(0, 1.3, 0), 12)
	var c: Node3D = _keys[k].cloche
	var tw := create_tween()
	for a: float in [0.16, -0.13, 0.09, -0.05, 0.0]:
		tw.tween_property(c, "rotation:z", a, 0.17).set_trans(Tween.TRANS_SINE)


func _show_gate(id: String) -> void:
	## Au loin, une lumière de plus s'allume sur la grande porte. À la troisième, elle s'ouvre.
	if here() != id or main.inside:
		main._free()
		return
	var L: Dictionary = main.data.layout
	var p := main.world.ground_pos(L.porte[0], L.porte[1])
	p.y = _doors[0].position.y
	main.mode = Main.Mode.CINEMATIQUE
	main.hud.set_visible_hud(false)
	main.cam.set_shot(p + Vector3(2.2, 3.0, 9.4), p + Vector3(0, 2.3, 0), 46.0)
	await main._wait(0.75)
	var n := lit(id)
	_mark(clampi(n - 1, 0, CLES - 1), true)
	Son.play("magie", -3.0, 0.8 + 0.12 * n)
	main.fx.burst("etoile", _marks[clampi(n - 1, 0, CLES - 1)].global_position + Vector3(0, 0, 0.3), 14)
	await main._wait(0.8)
	if opened(id):
		Son.play("eboulis", -6.0, 0.7)
		Son.play("grande_porte", -1.0)
		Settings.vibrate(70)
		_hall_light(id)
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void:
			_open = v
			_swing(), _open, 1.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		for k in 4:
			main.fx.burst("poussiere" if id == "volcan" else "neige", p + Vector3(randf_range(-1.4, 1.4), 0.3, 0.9), 12)
			await main._wait(0.42)
		await main._wait(0.5)
		for a in _acts:
			if a.kind == "porte_cime":
				a.label = "Entrer"
	main.cam.clear_shot(true)
	main._busy = false
	main._start_controls()
	main.refresh_action()
	if opened(id):
		main.news.push(ILES[id].ouvert, Style.icon("porte"), [[Style.icon("porte"), "%s t'attend au bout de cinq salles" % ILES[id].chef], [Style.icon("cadeau"), "Un grand coffre, et quelqu'un qui dort dedans"]], Style.CORAIL if id == "volcan" else Style.CIEL)
	else:
		main.hud.toast(ILES[id].reste % (CLES - lit(id)), Style.icon("etoile"))


func _door() -> void:
	var id := here()
	if _busy or main._busy:
		return
	if not opened(id):
		main._narrate((ILES[id].ferme as Array) + ([] if lit(id) == 0 else [ILES[id].but % lit(id) + "."]))
		return
	main._go_in(ILES[id].lieu)


func _soak(i: Interactable) -> void:
	## Un moment au chaud : on en ressort de très bonne humeur.
	if _busy or main._busy:
		return
	_busy = true
	main.player.face_toward(i.pos + Vector3(-2, 0, 0))
	main.player.avatar.play_action("happy")
	main.player.avatar.set_expression("rieur", 5.0)
	Son.play("plouf", -6.0, 1.2)
	main.fx.burst("bulle", i.pos + Vector3(-0.5, 0, 0), 14)
	if int(store("volcan").get("bain", -1)) != Clock.tour:
		store("volcan")["bain"] = Clock.tour
		Jeu.stat("bains_chauds")
		Jeu.gain(Jeu.share(0.002, 2))
		main.hud.toast("Trente-huit degrés. Le bonheur exact.", Style.icon("goutte"))
	await main._wait(1.2)
	_busy = false


# --- le donjon, et ce que l'on en rapporte ------------------------------------------------------------------------------------------------------

const PREMIER := {"volcan": 6000, "froid": 8000}
const COFFRES := {"volcan": [1500, 2600], "froid": [1900, 3300]}
const BUTINS := {
	"volcan": [["obsidienne", 3], ["pierre_feu", 3], ["fleur_braise", 3], ["opale_feu", 1], ["or", 1], ["cristal", 1]],
	"froid": [["glace_bleue", 3], ["fleur_givre", 3], ["plume_neige", 3], ["perle_givre", 1], ["cristal", 2], ["larme_lune", 1]],
}
const DOTS := {"volcan": [["obsidienne", 5], ["pierre_feu", 4], ["opale_feu", 2], ["masque_fournaise", 1]], "froid": [["glace_bleue", 5], ["plume_neige", 4], ["perle_givre", 2], ["couronne_glaglagla", 1]]}


static func first_time(id: String) -> bool:
	return wins(id) == 0


func _gift_waits(id: String) -> bool:
	## Son roi est battu, mais le familier n'a pas encore de nom.
	return not first_time(id) and not Jeu.flag(ILES[id].bete) and not Jeu.guest() and not Jeu.state.get("vitrine", false)


func reward(n: Donjon, tired: bool) -> Dictionary:
	## Les piécettes ramassées en chemin, et, si le roi est battu, son coffre.
	var id := isle_of(Defis.JEUX[n.kind].lieu)
	var coins := float(n.share())
	var l := []
	Jeu.stat("forges" if id == "volcan" else "glaciers")
	if n.won:
		var first := first_time(id)
		var chest := float(PREMIER[id] if first else COFFRES[id][n.rank]) * (1.0 if first or not tired else 0.35)
		coins += chest
		l.append(["coffre", "Le coffre : %d piécettes" % roundi(chest)])
		if first:
			var words := []
			for g: Array in DOTS[id]:
				_got(g[0], int(g[1]))
				if Db.items[g[0]].type != "meuble":
					words.append(Besoins.some(g[0], int(g[1])))
			l.append(["cadeau", "%s, et aussi : %s" % ["Le casque de Sire Fournaise" if id == "volcan" else "La couronne du Roi Glaglagla", ", ".join(words)]])
			l.append(["patte", "Un petit dragon de feu, qui ne veut plus te quitter" if id == "volcan" else "Un yéti de neige, qui ne veut plus te quitter"])
		else:
			var bag: Array = (BUTINS[id] as Array).duplicate(true)
			var words := []
			for k in (4 if n.rank == 1 else 3) if not tired else 1:
				var g: Array = bag.pop_at(randi() % bag.size())
				_got(g[0], int(g[1]))
				words.append(Besoins.some(g[0], int(g[1])))
			l.append(["cadeau", "Et aussi : %s" % ", ".join(words)])
		Jeu.stat("fournaises" if id == "volcan" else "glaglaglas")
		Jeu.stat("rois_cimes")
	Jeu.earn(roundi(coins))
	Jeu.gain(Jeu.share(0.006 + (0.014 + 0.004 * n.rank if n.won else 0.0), 3))
	if tired and n.won:
		l.append(["chrono", "Déjà trois visites aujourd'hui : le coffre se remplit moins vite"])
	return {"piecettes": roundi(coins), "lignes": l}


func _got(item: String, n: int) -> void:
	Jeu.add_item(item, n, true)


func waiting(lieu: String) -> bool:
	return _gift_waits(isle_of(lieu))


func meet(lieu: String) -> void:
	## Il dormait dans le coffre. On lui choisit un nom, et il nous suit partout.
	var id := isle_of(lieu)
	var kind: String = ILES[id].bete
	Jeu.set_flag(kind)
	main.pets.open_gift(kind, func() -> void: pass)


func world_ready() -> void:
	# le jeu s'est fermé juste avant de lui donner un nom : il n'est pas oublié
	if not Jeu.state.started or not Jeu.own() or Jeu.away():
		return
	for id: String in ILES:
		if _gift_waits(id):
			_welcome_back.call_deferred(id)
			return


func _welcome_back(id: String) -> void:
	for k in 200:
		if main.mode == Main.Mode.JEU and not main._busy and main.panel == null:
			break
		await main._wait(0.2)
	if _gift_waits(id) and main.mode == Main.Mode.JEU and not main._busy and main.panel == null:
		meet(ILES[id].lieu)


static func quest_here() -> String:
	## Sur l'île du Volcan ou du Grand Froid : la quête qui s'y joue, avec ses pastilles et « Me guider ».
	var id := here()
	if id == "" or not Settings.get_v("guide") and Quetes.followed() == "":
		return ""
	for q: String in [Quetes.main_one()] + Quetes.todo():
		var k := q.trim_prefix("pas:")
		if q.begins_with("pas:") and Guide.PAS.has(k) and String(Guide.PAS[k][3]).begins_with("cime:") and String(Guide.CHAPITRES[Guide.chapter_of(k)][0]) == id and not Guide.waits(k):
			return q
	return ""


func goal_text() -> String:
	## Sur l'île, ce qu'il reste à faire.
	var id := here()
	if id == "":
		return ""
	if not opened(id):
		return ILES[id].but % lit(id)
	if first_time(id):
		return "Entre dans %s : %s t'attend" % ["le volcan" if id == "volcan" else "la montagne", String(ILES[id].chef).replace("Le Roi", "le Roi")]
	return ""
