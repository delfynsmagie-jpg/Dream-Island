class_name Meteo
extends Systeme
## Le temps qu'il fait : ciel, brume, pluie, neige, vent, éclairs, et ce que les saisons changent à l'île.

signal changed(weather: String)

## couverture grise, brume, force du vent, part de pluie ou de neige
const AIR := {
	"soleil": [0.0, 0.0, 1.0, 0.0], "nuages": [0.62, 0.05, 1.15, 0.0], "pluie": [0.82, 0.16, 1.35, 0.75], "orage": [1.0, 0.22, 2.0, 1.0],
	"brouillard": [0.42, 1.0, 0.55, 0.0], "neige": [0.52, 0.24, 0.8, 0.8], "vent": [0.20, 0.0, 2.5, 0.0],
}
const DROPS := 620

var now := "soleil"
var season := "printemps"
var look := ""                       ## la saison que l'on voit : une fête peut en changer
var gray := 0.0
var haze := 0.0
var wind := 1.0
var fall := 0.0
var snow := 0.0
var flash := 0.0

var _node: MultiMeshInstance3D
var _mat: ShaderMaterial
var _leaves: MultiMeshInstance3D
var _leaf_mat: ShaderMaterial
var _bolt := 9.0
var _first := true
var _slot := -1                      ## tranche de la journée déjà regardée (voir Saison.slot)
var _look := 0.0
var warm := false                    ## derrière l'écran de chargement : tout montrer une fois


func _setup() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/precipitation.gdshader")
	_node = _swarm(DROPS, _mat)
	_leaf_mat = _mat.duplicate()
	_leaf_mat.set_shader_parameter("genre", 2.0)
	_leaf_mat.set_shader_parameter("boite", Vector3(24, 8, 24))
	_leaves = _swarm(56, _leaf_mat)


func _swarm(n: int, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	mm.mesh = q
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in n:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), float(i) / n))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-900, -100, -900), Vector3(1800, 300, 1800))
	node.visible = false
	add_child(node)
	return node


func load_world() -> void:
	_first = true
	refresh()


func new_date() -> void:
	refresh()


func refresh() -> void:
	## Relit saison et météo ; le changement visuel est progressif, sauf au chargement.
	var theme: String = main.deco.theme
	_slot = Saison.slot()
	season = Saison.of()
	var w := Themes.sky(Saison.weather(), theme)
	var seen := Cimes.look(Themes.look(season, theme))
	if seen != look or _first:
		look = seen
		_season_look()
	if w != now or _first:
		now = w
		_precipitation()
		changed.emit(w)
	if _first:
		_first = false
		_ease(1.0)
		_push()


func _season_look() -> void:
	RenderingServer.global_shader_parameter_set("automne", 1.0 if look == "automne" else 0.0)
	RenderingServer.global_shader_parameter_set("ete", 1.0 if look == "ete" else 0.0)
	RenderingServer.global_shader_parameter_set("teinte_herbe", {"printemps": Color(1.0, 1.0, 1.0), "ete": Color(1.05, 1.0, 0.86), "automne": Color(1.28, 0.93, 0.62), "hiver": Color(0.94, 0.98, 1.02)}[look])
	var c: Array = {"printemps": ["#ffc6d9", "#fff0f5"], "ete": ["#cfe88a", "#a9d86a"], "automne": ["#f29a3c", "#d9563a"], "hiver": ["#ffffff", "#ffffff"]}[look]
	_leaf_mat.set_shader_parameter("teinte", Color(c[0]))
	_leaf_mat.set_shader_parameter("teinte_b", Color(c[1]))


func gentle() -> bool:
	## À Noël et au Grand Froid, quelques flocons tombent toujours, même par beau temps ; au Volcan, ce sont des étincelles qui montent.
	return (main.deco.theme == "noel" or Cimes.here() != "") and now not in ["pluie", "orage", "neige"]


func _precipitation() -> void:
	if gentle() and Cimes.here() == "volcan":
		_mat.set_shader_parameter("genre", 1.0)
		_mat.set_shader_parameter("chute", Vector3(0.45, 0.62, 0.20))
		_mat.set_shader_parameter("taille", Vector2(0.020, 0.020))
		_mat.set_shader_parameter("teinte", Color(1.0, 0.62, 0.24, 0.95))
		_mat.set_shader_parameter("teinte_b", Color(0.55, 0.48, 0.52, 0.80))
	elif now == "neige" or gentle():
		_mat.set_shader_parameter("genre", 1.0)
		_mat.set_shader_parameter("chute", Vector3(0.5, -1.35, 0.25))
		_mat.set_shader_parameter("taille", Vector2(0.034, 0.034))
		_mat.set_shader_parameter("teinte", Color(1, 1, 1, 0.92))
		_mat.set_shader_parameter("teinte_b", Color(0.92, 0.96, 1.0, 0.80))
	elif now in ["pluie", "orage"]:
		var o := now == "orage"
		_mat.set_shader_parameter("genre", 0.0)
		_mat.set_shader_parameter("chute", Vector3(3.6 if o else 1.3, -17.0 if o else -14.0, 1.2 if o else 0.4))
		_mat.set_shader_parameter("taille", Vector2(0.010, 0.44 if o else 0.34))
		_mat.set_shader_parameter("teinte", Color(0.78, 0.87, 1.0, 0.50))
		_mat.set_shader_parameter("teinte_b", Color(0.92, 0.96, 1.0, 0.62))


func _ease(k: float) -> void:
	var a: Array = AIR[now]
	gray = lerpf(gray, a[0], k)
	# à Halloween, une brume légère se lève avec la nuit
	haze = lerpf(haze, maxf(a[1], 0.34 * main.day.night if main.deco.theme == "halloween" else 0.0), k)
	wind = lerpf(wind, a[2], k)
	fall = lerpf(fall, 0.34 if gentle() else a[3], k)
	snow = lerpf(snow, ((0.86 if Cimes.here() == "froid" else 0.94) if now == "neige" else (0.86 if main.deco.theme == "noel" or Cimes.here() == "froid" else 0.78)) if look == "hiver" else 0.0, k)


func _process(delta: float) -> void:
	if main == null or main.world == null:
		return
	_look -= delta
	if _look <= 0.0:
		_look = 5.0
		if Saison.slot() != _slot:
			refresh()
	_ease(1.0 - exp(-delta * 0.5))
	flash = maxf(0.0, flash - delta * 3.2)
	if now == "orage" and main.mode == Main.Mode.JEU:
		_bolt -= delta
		if _bolt <= 0.0:
			_bolt = randf_range(9.0, 24.0)
			_strike()
	_push()


func _strike() -> void:
	## Éclair doux, un seul à la fois (jamais de clignotement), puis le tonnerre selon la distance.
	var far := randf_range(0.5, 2.6)
	if Settings.get_v("effects") and not main.inside:
		flash = 0.75
	get_tree().create_timer(far).timeout.connect(func() -> void: Son.play("tonnerre", -3.0 - far * 3.0 - (8.0 if main.inside else 0.0), randf_range(0.88, 1.08)))


func _push() -> void:
	var outside := not main.inside
	main.day.gray = gray if outside else 0.0
	main.day.haze = haze if outside else 0.0
	main.day.flash = flash
	RenderingServer.global_shader_parameter_set("neige", snow if outside else 0.0)
	RenderingServer.global_shader_parameter_set("wind", Vector4(0.8, 0.3, wind, 0.0))
	var fx: bool = outside and Settings.get_v("effects") and main.mode != Main.Mode.CHARGEMENT
	var cam := get_viewport().get_camera_3d()
	if warm and cam:
		_node.visible = true
		_leaves.visible = true
		for m: ShaderMaterial in [_mat, _leaf_mat]:
			m.set_shader_parameter("centre", cam.global_position - cam.global_basis.z * 5.0)
			m.set_shader_parameter("force", 1.0)
		return
	_node.visible = fx and fall > 0.03 and (now in ["pluie", "orage", "neige"] or gentle()) and cam != null
	if _node.visible:
		var c := cam.global_position - cam.global_basis.z * 7.0
		_mat.set_shader_parameter("centre", Vector3(c.x, cam.global_position.y + 0.5, c.z))
		_mat.set_shader_parameter("force", fall * float(Settings.q().fx) * Settings.allege.effects() / 1.3)
	var loose := {"printemps": 0.12, "ete": 0.0, "automne": 0.45, "hiver": 0.0}.get(look, 0.0) as float + (0.5 if now == "vent" and look != "hiver" else 0.0)
	_leaves.visible = fx and loose > 0.05 and cam != null
	if _leaves.visible:
		_leaf_mat.set_shader_parameter("centre", Vector3(cam.global_position.x, cam.global_position.y + 1.0, cam.global_position.z) - cam.global_basis.z * 9.0)
		_leaf_mat.set_shader_parameter("chute", Vector3(0.9 * wind, -0.55, 0.35 * wind))
		_leaf_mat.set_shader_parameter("taille", Vector2(0.045, 0.075))
		_leaf_mat.set_shader_parameter("force", loose * float(Settings.q().fx) * Settings.allege.effects() / 1.3)


func sounds(d: Dictionary) -> void:
	## Ajoute pluie et vent à l'ambiance du lieu.
	var k := 0.32 if main.inside else 1.0
	if now in ["pluie", "orage"]:
		d["pluie"] = (0.75 if now == "pluie" else 1.0) * k
		d["oiseaux"] = float(d.get("oiseaux", 0.0)) * 0.15
		d["grillons"] = float(d.get("grillons", 0.0)) * 0.2
	if now in ["vent", "orage"]:
		d["vent"] = 0.85 * k
	elif now == "neige":
		d["vent"] = 0.22 * k
		d["oiseaux"] = 0.0
	if season == "hiver":
		d["grillons"] = 0.0
		d["oiseaux"] = float(d.get("oiseaux", 0.0)) * 0.4
