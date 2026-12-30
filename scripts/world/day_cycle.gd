class_name DayCycle
extends Node3D
## Soleil, lune, couleurs du ciel et de la lumière selon l'heure (0 à 24).
## Les teintes sont décrites par des images clés ; tout le reste est interpolé.

## heure : zénith, horizon, lueur, force de la lueur, lumière, énergie, ambiance ciel, ambiance sol, nuage clair, nuage ombre, étoiles, nuit
const KEYS := [
	[0.0, "#141a45", "#2b3a78", "#3f4a92", 0.15, "#9db1ff", 0.52, "#7885d2", "#555a9f", "#5e6db3", "#333f7e", 1.0, 1.0],
	[4.6, "#1d2558", "#4a5196", "#8a6fae", 0.45, "#9daaf7", 0.47, "#7a84ce", "#5a5a9e", "#7a7fc0", "#454c8a", 0.85, 0.95],
	[5.8, "#5a6cb8", "#f7b9a6", "#ff9d7c", 0.95, "#ffb394", 0.56, "#9c96cf", "#8a7198", "#ffd3c4", "#a58cbb", 0.25, 0.45],
	[7.0, "#6fa5ea", "#ffe0c2", "#ffc28d", 0.80, "#ffdcb4", 1.02, "#b6bde8", "#b49ba2", "#fff0e2", "#c5bddd", 0.0, 0.0],
	[9.5, "#4e92ee", "#cfeafd", "#fff0cf", 0.45, "#fff0d2", 0.92, "#bccaf4", "#bcaea6", "#ffffff", "#c6d6f2", 0.0, 0.0],
	[13.0, "#3f86ec", "#c4e6fd", "#fff6de", 0.35, "#fff5e0", 0.90, "#bccbf6", "#c2b5aa", "#ffffff", "#c8d8f4", 0.0, 0.0],
	[16.5, "#4a8be6", "#d9e9f6", "#ffe6b8", 0.55, "#ffe9c2", 0.85, "#bdc4ec", "#c0aca0", "#fffaf0", "#c9cfe8", 0.0, 0.0],
	[18.8, "#5f78cc", "#ffcf9e", "#ffab62", 0.95, "#ffc68c", 0.98, "#aea6d6", "#a98592", "#ffe2c0", "#b79fc0", 0.0, 0.0],
	[20.0, "#4b539f", "#f79f8b", "#ff7f5f", 0.95, "#ffa886", 0.68, "#958dca", "#8c6b92", "#f9b3a4", "#7f6ca6", 0.12, 0.35],
	[21.2, "#262f70", "#6a62ab", "#a96aa0", 0.50, "#a0abf3", 0.46, "#7e87cf", "#605ea0", "#7f7cc0", "#454a8a", 0.70, 0.90],
	[24.0, "#141a45", "#2b3a78", "#3f4a92", 0.15, "#9db1ff", 0.52, "#7885d2", "#555a9f", "#5e6db3", "#333f7e", 1.0, 1.0],
]
## au-dessus des nuages, l'aurore ne finit jamais : rose et or le jour, lilas la nuit, et toujours quelques étoiles
const KEYS_NUAGES := [
	[0.0, "#2a2470", "#8d72d6", "#ff9edb", 0.42, "#c3baff", 0.60, "#a29aee", "#8d76cc", "#b7a2ec", "#6a5cb8", 1.0, 0.86],
	[4.6, "#3a3488", "#b18ae0", "#ffb0d0", 0.55, "#cfc2ff", 0.60, "#aaa0ee", "#9c80cc", "#ceb0ee", "#7c6ac4", 0.9, 0.78],
	[6.4, "#6f86e6", "#ffc4c0", "#ffb48c", 0.95, "#ffd0b4", 0.80, "#c4b8f2", "#c69cc4", "#ffe2dc", "#c3a4dc", 0.35, 0.30],
	[8.5, "#7aa2fb", "#ffdbe2", "#ffe2ac", 0.90, "#ffeccc", 0.92, "#cfc8fa", "#dcbede", "#fffaf6", "#dccaf2", 0.16, 0.0],
	[13.0, "#78a8ff", "#ffe2e8", "#ffeebc", 0.80, "#fff2da", 0.92, "#d2ccfb", "#e0c4e0", "#ffffff", "#dfd0f5", 0.12, 0.0],
	[17.0, "#7a94f2", "#ffd0cc", "#ffd48e", 0.95, "#ffe0b8", 0.92, "#ccbff4", "#d8b0d0", "#fff0e6", "#d4b8ea", 0.18, 0.0],
	[19.4, "#6a63cf", "#ffa9b4", "#ff9a80", 0.98, "#ffc0a6", 0.80, "#b8a6ea", "#b88ac4", "#ffc9cc", "#a486d4", 0.45, 0.30],
	[21.4, "#3a3088", "#9a78d8", "#ff9ed4", 0.55, "#c9beff", 0.60, "#a69cee", "#927aca", "#c2a8ec", "#7264c0", 0.95, 0.80],
	[24.0, "#2a2470", "#8d72d6", "#ff9edb", 0.42, "#c3baff", 0.60, "#a29aee", "#8d76cc", "#b7a2ec", "#6a5cb8", 1.0, 0.86],
]
const SUNRISE := 5.9
const SUNSET := 20.4

var hour := 10.0
var night := 0.0
var sun: DirectionalLight3D
var rim := 1.0                       ## force du liseré de lumière autour des formes, selon la qualité
var env: Environment
var sky_dome: MeshInstance3D
var sky_mat: ShaderMaterial
var water_mats: Array[ShaderMaterial] = []
var sky_color := Color.WHITE
var indoor := false:                 ## vrai dans la maison : lumière d'intérieur, ciel et brume masqués
	set(v):
		indoor = v
		sky_dome.visible = not v
		env.fog_enabled = not v
		apply(hour)

var gray := 0.0                      ## couverture nuageuse (météo)
var haze := 0.0                      ## brouillard
var flash := 0.0                     ## lueur d'un éclair

var _parsed := []
var _skies := {}                     ## les deux ciels, prêts à l'emploi : celui de l'île, et celui d'au-dessus des nuages
var above := false:                  ## on se promène au-dessus des nuages
	set(v):
		above = v
		_parsed = _skies[v]
		apply(hour)


func _ready() -> void:
	for up: bool in [true, false]:
		_skies[up] = []
		for k in KEYS_NUAGES if up else KEYS:
			var row := []
			for v in k:
				row.append(Color(v) if v is String else float(v))
			_skies[up].append(row)
	_parsed = _skies[false]
	sun = DirectionalLight3D.new()
	sun.name = "Soleil"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.directional_shadow_fade_start = 0.82
	sun.shadow_bias = 0.045
	sun.shadow_normal_bias = 3.0
	sun.shadow_opacity = 0.92
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 215.0
	env.fog_depth_curve = 1.25
	env.fog_density = 0.85
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sky_dome = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 235.0
	sm.height = 470.0
	sm.radial_segments = 24
	sm.rings = 14
	sky_dome.mesh = sm
	sky_dome.layers = 1 << 9
	sky_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky_dome.extra_cull_margin = 1000.0
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/ciel.gdshader")
	sky_mat.set_shader_parameter("nuages", preload("res://assets/textures/ciel.png"))
	sky_dome.material_override = sky_mat
	add_child(sky_dome)
	apply(hour)


func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		sky_dome.global_position = Vector3(cam.global_position.x, 0.0, cam.global_position.z)


func apply(h: float) -> void:
	hour = fposmod(h, 24.0)
	var a: Array = _parsed[0]
	var b: Array = _parsed[1]
	for i in _parsed.size() - 1:
		if hour >= _parsed[i][0] and hour <= _parsed[i + 1][0]:
			a = _parsed[i]
			b = _parsed[i + 1]
			break
	var t := smoothstep(0.0, 1.0, (hour - a[0]) / maxf(0.001, b[0] - a[0]))
	# un ciel couvert rapproche toutes les teintes d'un gris bleuté, plus ou moins clair selon l'heure
	var c := func(i: int) -> Color:
		var x: Color = a[i].lerp(b[i], t)
		if gray < 0.01:
			return x
		var l := x.get_luminance()
		var veil := Color(l * 0.90, l * 0.97, l * 1.10)
		return x.lerp(veil, gray * (0.72 if i <= 3 else 0.55)) * lerpf(1.0, 0.86 if i <= 2 else 0.94, gray)
	var f := func(i: int) -> float: return lerpf(a[i], b[i], t)
	night = f.call(12)
	# course du soleil d'est en ouest ; la lune prend le relais la nuit
	var day_k := (hour - SUNRISE) / (SUNSET - SUNRISE)
	var is_day := day_k > 0.0 and day_k < 1.0
	var sun_dir := _arc(clampf(day_k, -0.06, 1.06), 0.92)
	var nh := fposmod(hour - SUNSET, 24.0) / (24.0 - (SUNSET - SUNRISE))
	var moon_dir := _arc(lerpf(0.16, 0.84, clampf(nh, 0.0, 1.0)), 0.80)
	var dir := sun_dir if is_day else moon_dir
	var edge := 1.0
	if is_day:
		edge = smoothstep(0.0, 0.05, day_k) * smoothstep(1.0, 0.95, day_k)
	else:
		edge = smoothstep(0.0, 0.08, nh) * smoothstep(1.0, 0.92, nh)
	# le soleil rasant ferait des ombres interminables : on garde un angle minimal
	var light_dir := dir
	light_dir.y = maxf(light_dir.y, 0.34)
	light_dir = light_dir.normalized()
	sun.look_at_from_position(light_dir * 50.0, Vector3.ZERO, Vector3.UP if absf(light_dir.y) < 0.98 else Vector3.FORWARD)
	sun.light_color = c.call(5)
	sun.light_energy = f.call(6) * lerpf(0.25, 1.0, edge) * lerpf(1.0, 0.62, gray) * lerpf(1.0, 0.72, haze) + flash * 0.9
	sun.shadow_opacity = lerpf(0.92, 0.45, gray)
	var horizon: Color = c.call(2)
	env.background_color = horizon
	env.fog_light_color = horizon
	env.fog_depth_begin = lerpf(45.0, 5.0, haze)
	env.fog_depth_end = lerpf(215.0, 62.0, haze)
	env.fog_depth_curve = lerpf(1.25, 0.85, haze)
	env.fog_density = lerpf(0.85, 0.96, haze)
	RenderingServer.global_shader_parameter_set("amb_sky", c.call(7))
	RenderingServer.global_shader_parameter_set("amb_ground", c.call(8))
	RenderingServer.global_shader_parameter_set("rim_tint", (c.call(5) as Color).lerp(horizon, 0.5) * rim)
	RenderingServer.global_shader_parameter_set("night", night)
	Enseigne.dim(night)
	sky_color = (c.call(1) as Color).lerp(horizon, 0.45)
	sky_mat.set_shader_parameter("zenith", c.call(1))
	sky_mat.set_shader_parameter("horizon", horizon)
	var glow: Color = c.call(3)
	glow.a = f.call(4)
	sky_mat.set_shader_parameter("lueur", glow)
	sky_mat.set_shader_parameter("nuage_clair", c.call(9))
	sky_mat.set_shader_parameter("nuage_ombre", c.call(10))
	sky_mat.set_shader_parameter("etoiles", float(f.call(11)) * (1.0 - gray * 0.9) * (1.0 - haze * 0.8))
	sky_mat.set_shader_parameter("couverture", lerpf(0.5, 1.75, gray))
	sky_mat.set_shader_parameter("voile", haze * 0.92)
	sky_mat.set_shader_parameter("eclair", flash)
	sky_mat.set_shader_parameter("soleil_dir", sun_dir)
	sky_mat.set_shader_parameter("lune_dir", moon_dir)
	# l'eau reprend les couleurs du ciel
	var tint: Color = (c.call(7) as Color).lerp(c.call(5), 0.45)
	var lum := Color.WHITE.lerp(tint, 0.55 + 0.45 * night) * lerpf(1.0, 0.62, night)
	lum.a = 1.0
	for m in water_mats:
		m.set_shader_parameter("ciel_h", horizon)
		m.set_shader_parameter("ciel_z", c.call(1))
		m.set_shader_parameter("soleil", (c.call(5) as Color) * lerpf(1.0, 0.7, night) * edge)
		m.set_shader_parameter("soleil_dir", dir)
		m.set_shader_parameter("lumiere", lum)
	if indoor:
		_apply_indoor()


var mood := {}                       ## salle de la grotte, lieu à part : ses propres couleurs d'ombre ; vide partout ailleurs


func refresh() -> void:
	## Un lieu dont la lumière change à chaque pas : les abysses.
	if indoor:
		_apply_indoor()


func _apply_indoor() -> void:
	env.fog_enabled = mood.has("brume")
	if not mood.is_empty():
		sun.look_at_from_position((mood.get("dir", Vector3(-0.30, 0.90, 0.42)) as Vector3) * 50.0, Vector3.ZERO)
		sun.light_color = mood.soleil
		sun.light_energy = mood.force
		env.background_color = mood.fond
		RenderingServer.global_shader_parameter_set("amb_sky", mood.ciel)
		RenderingServer.global_shader_parameter_set("amb_ground", mood.sol)
		RenderingServer.global_shader_parameter_set("rim_tint", (mood.bord as Color) * rim)
		RenderingServer.global_shader_parameter_set("night", float(mood.get("nuit", 1.0)))
		if mood.has("brume"):
			# un lieu à ciel ouvert : le lointain se fond dans l'horizon
			env.fog_depth_begin = mood.brume[0]
			env.fog_depth_end = mood.brume[1]
			env.fog_light_color = mood.brume[2]
			env.fog_depth_curve = 1.0
			env.fog_density = mood.brume[3]
		return
	## Lumière stable venant de l'ouverture : claire le jour, chaude et tamisée la nuit.
	sun.look_at_from_position(Vector3(-0.42, 0.86, 0.62) * 50.0, Vector3.ZERO)
	sun.light_color = Color("#fff1d8").lerp(Color("#a9b0f2"), night)
	sun.light_energy = lerpf(0.60, 0.28, night)
	env.background_color = Color("#8f86c9").lerp(Color("#2a2350"), night)
	RenderingServer.global_shader_parameter_set("amb_sky", Color("#d9d3ee").lerp(Color("#8d83b8"), night))
	RenderingServer.global_shader_parameter_set("amb_ground", Color("#d2b6a0").lerp(Color("#86687c"), night))
	RenderingServer.global_shader_parameter_set("rim_tint", Color("#ffe9c8").lerp(Color("#c9a9d8"), night) * rim)


func _arc(k: float, height: float) -> Vector3:
	var a := k * PI
	return Vector3(cos(a), sin(a) * height + 0.02, sin(a) * 0.42 + 0.10).normalized()
