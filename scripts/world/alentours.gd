class_name Alentours
extends Node3D
## Ce que l'on voit autour d'une pièce ou d'un terrain : un petit bout de pays à son image, au lieu d'un fond vide. Le sol est un seul
## disque dessiné par un shader ; les choses posées dessus viennent des modèles du jeu, par lots. Tout est écrit dans data/alentours.json :
## le thème de chaque lieu, puis, pour chaque thème, son sol, son ciel, ce qui se voit « devant » et ce qui est « semé » autour.

const SOLS := ["herbe", "paves", "planches", "sable", "eau", "terre", "asphalte", "neige", "lave", "nuage", "dalles", "etoiles", "balles"]
const BAS := -0.10                   ## la pièce est posée dessus : son plancher dépasse un peu

static var _data := {}
static var _mats := {}

var placed := []                     ## [quoi, où, taille] : tout ce qui est posé autour (relu par les essais)


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Db.read_json("res://data/alentours.json")
	return _data


static func theme_of(where: String) -> String:
	## « maison:salon » et « maison:cuisine » partagent le même jardin. Un lieu sans thème garde le fond étoilé.
	var l: Dictionary = data().lieux
	return l.get(where, l.get(where.get_slice(":", 0), ""))


static func round_room(r: Interieur, back: ShaderMaterial) -> Alentours:
	## Autour d'une pièce ronde, ouverte devant.
	var t := theme_of(r.lieu)
	if t == "":
		return null
	var a := Alentours.new()
	a.name = "Alentours"
	r.add_child(a)
	a._build(data().themes[t], Vector4(r.rx, r.rz, r.front, 0.0), back, hash(r.lieu))
	return a


static func round_field(r: Node3D, theme: String, rect: Vector4, low := BAS) -> Alentours:
	## Autour d'un terrain ou d'une grande salle : rect = demi-largeur, bord du fond, bord de devant (tous deux comptés depuis le milieu du
	## lieu). Le ciel, lui, appartient au lieu.
	var a := Alentours.new()
	a.name = "Alentours"
	a._low = low
	r.add_child(a)
	a._build(data().themes[theme], Vector4(rect.x, rect.y, rect.z, 1.0), null, hash(theme))
	return a


var _low := BAS


func _build(t: Dictionary, room: Vector4, back: ShaderMaterial, seed_: int) -> void:
	_sky(t, back)
	_ground(t, room)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var lots := {}                       # chose -> [[place, angle, taille, teinte], …]
	var taken := []                      # [centre, rayon] : rien ne se chevauche
	for c: Array in t.get("devant", []):
		# [quoi, angle autour de la pièce (0 devant, 90 à droite, -90 à gauche), distance au mur, orientation, taille, teinte]
		for side: float in ([1.0, -1.0] if String(c[0]).ends_with("*") else [1.0]):
			var what := String(c[0]).trim_suffix("*")
			var p := edge(room, float(c[1]) * side, float(c[2]))
			var k := float(c[4]) if c.size() > 4 else 1.0
			lots.get_or_add(what, []).append([p, float(c[3]) * side, k, int(c[5]) if c.size() > 5 else 0])
			taken.append([p, reach_of(what) * k])
	for c: Array in t.get("poses", []):
		# [quoi, x, z, orientation, taille, teinte, hauteur] : une place exacte ; « * » : la même en face, comme dans un miroir
		for side: float in ([1.0, -1.0] if String(c[0]).ends_with("*") else [1.0]):
			var what := String(c[0]).trim_suffix("*")
			var p := Vector2(float(c[1]) * side, float(c[2]))
			var k := float(c[4]) if c.size() > 4 else 1.0
			lots.get_or_add(what, []).append([p, float(c[3]) * side, k, int(c[5]) if c.size() > 5 else 0, float(c[6]) if c.size() > 6 else 0.0])
			taken.append([p, reach_of(what) * k])
	for c: Array in t.get("semis", []):
		# [quoi, combien, du mur, jusqu'où, taille mini, taille maxi, teinte ou -1 pour varier]
		var n := int(c[1])
		for i in n:
			for essai in 12:
				var sector: Array = t.get("secteur", [0, 180])
				var deg := rng.randf_range(float(sector[0]), float(sector[1])) * (1.0 if rng.randf() < 0.5 else -1.0)
				var d := lerpf(float(c[2]), float(c[3]), sqrt(rng.randf()))
				var k := rng.randf_range(float(c[4]), float(c[5]))
				var r := reach_of(c[0]) * k
				# devant, sur le passage de la caméra, seulement ce qui est tout petit
				if absf(deg) < 40.0 and height_of(c[0]) * k > 0.45:
					continue
				var p := edge(room, deg, d)
				if taken.any(func(q: Array) -> bool: return p.distance_to(q[0]) < float(q[1]) + r * 0.7):
					continue
				lots.get_or_add(c[0], []).append([p, rng.randf_range(0.0, 360.0), k, int(c[6]) if c.size() > 6 and int(c[6]) >= 0 else rng.randi() % 7])
				if r > 0.16:
					taken.append([p, r])
				break
	for what: String in lots:
		_lot(what, lots[what])


static func edge(room: Vector4, deg: float, d: float) -> Vector2:
	## Un point à cette distance du mur, à cet angle autour de la pièce.
	if room.w > 0.5:                     # un terrain rectangulaire : centre, demi-tailles
		var u := Vector2(sin(deg_to_rad(deg)), cos(deg_to_rad(deg)))
		var half := Vector2(room.x, (room.z + room.y) * 0.5)
		var s := minf(half.x / maxf(absf(u.x), 0.001), half.y / maxf(absf(u.y), 0.001))
		return Vector2(0, (room.z - room.y) * 0.5) + u * (s + d)
	var q := deg_to_rad(deg)
	var e := Vector2(sin(q) * room.x, cos(q) * room.y)
	var n := Vector2(e.x / (room.x * room.x), e.y / (room.y * room.y)).normalized()
	if e.y > room.z:                     # le bord avant est droit
		e = Vector2(e.x, room.z)
		n = Vector2(n.x * 0.5, 1.0).normalized()
	return e + n * d


# --- le sol et le ciel --------------------------------------------------------------------------------------------------------------------

func _sky(t: Dictionary, back: ShaderMaterial) -> void:
	if back == null or not t.has("ciel"):
		return
	var c: Array = t.ciel
	back.set_shader_parameter("centre_jour", Color(c[0]))
	back.set_shader_parameter("bord_jour", Color(c[1]))
	back.set_shader_parameter("etoiles_jour", float(t.get("etoiles", 0.0)))
	if c.size() > 2:
		back.set_shader_parameter("centre_nuit", Color(c[2]))
		back.set_shader_parameter("bord_nuit", Color(c[3]))


func _ground(t: Dictionary, room: Vector4) -> void:
	if not t.has("sol"):                 # la Forge a déjà le sien : un lac de lave
		return
	var m := MeshInstance3D.new()
	m.name = "Sol"
	var pm := PlaneMesh.new()
	var far := float(t.get("loin", 15.0)) + maxf(room.x, room.y) - 2.75
	pm.size = Vector2.ONE * (far * 2.3)
	pm.subdivide_width = 6
	pm.subdivide_depth = 6
	m.mesh = pm
	m.position = Vector3(0, _low, 0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := ShaderMaterial.new()
	g.shader = preload("res://shaders/alentours.gdshader")
	g.render_priority = -9
	g.set_shader_parameter("bruit", preload("res://assets/textures/bruit.png"))
	g.set_shader_parameter("motif", SOLS.find(String(t.sol[0])))
	for k in 3:
		g.set_shader_parameter(["teinte_a", "teinte_b", "teinte_c"][k], Color(t.sol[k + 1]))
	g.set_shader_parameter("piece", room)
	g.set_shader_parameter("loin", far)
	g.set_shader_parameter("pres", far * float(t.get("pres", 0.48)))
	if t.has("bande"):                   # [couleur, largeur, « piste »]
		g.set_shader_parameter("bande", Color(t.bande[0]))
		g.set_shader_parameter("large", float(t.bande[1]))
		g.set_shader_parameter("piste", 1.0 if t.bande.size() > 2 else 0.0)
	if t.has("gazon"):                   # [couleur, à partir de quelle distance]
		g.set_shader_parameter("gazon", Color(t.gazon[0]))
		g.set_shader_parameter("des", float(t.gazon[1]))
	m.material_override = g
	add_child(m)


# --- les choses ---------------------------------------------------------------------------------------------------------------------------

static func mesh_of(what: String) -> Mesh:
	## « fichier/modèle », ou un objet du catalogue.
	return Modeles.mesh(what.get_slice("/", 0), what.get_slice("/", 1)) if what.contains("/") else Modeles.item(what)


static func height_of(what: String) -> float:
	return mesh_of(what).get_aabb().end.y


static func reach_of(what: String) -> float:
	var s := mesh_of(what).get_aabb().size
	return maxf(s.x, s.z) * 0.5


static func material_of(what: String, mesh: Mesh) -> Material:
	## Chaque famille a déjà sa matière dans le jeu : feuillage, fleurs, coton des nuages, meubles à palette, décors.
	var n := mesh.surface_get_material(0).resource_name if mesh.get_surface_count() > 0 and mesh.surface_get_material(0) else ""
	var key := n if n in ["feuillage", "fleur", "nuage", "herbe"] else ("meuble" if not what.contains("/") else "objet")
	if not _mats.has(key):
		var m: ShaderMaterial
		match key:
			"feuillage":
				m = ShaderMaterial.new()
				m.shader = IslandWorld.SH_LEAF
				m.set_shader_parameter("espece", 2.0)
			"fleur":
				m = ShaderMaterial.new()
				m.shader = IslandWorld.SH_FLEUR
			"nuage":
				m = Interieur.cotton()
			"meuble":
				m = Poses.material()
			_:
				m = Modeles.objet({"teinte_a": Color("#e58a72"), "teinte_b": Color("#fff6e0"), "teinte_c": Color("#ffd166")})
		_mats[key] = m
	return _mats[key]


func _lot(what: String, list: Array) -> void:
	var mesh := mesh_of(what)
	if mesh == null:
		push_warning("Alentours : modèle inconnu, " + what)
		return
	var it: Dictionary = Db.items.get(what, {})
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true                 # sans couleur par exemplaire, le moteur mobile dessine tout en noir
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		var o: Array = list[i]
		placed.append([what, o[0], o[2]])
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(float(o[1]))).scaled_local(Vector3.ONE * float(o[2])), Vector3((o[0] as Vector2).x, _low + (float(o[4]) if o.size() > 4 else 0.0), (o[0] as Vector2).y)))
		var c := Color(1, 1, 1, 1)
		if it.has("fleur"):
			c = Color(it.couleur)
		elif it.get("type", "") == "meuble":
			c = Poses.custom_of(what, int(o[3]))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, c)
	var mi := MultiMeshInstance3D.new()
	mi.name = what.replace("/", "_")
	mi.multimesh = mm
	mi.material_override = material_of(what, mesh)
	# une petite herbe n'a pas besoin d'ombre ; un arbre ou un banc, si
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if height_of(what) > 0.34 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
