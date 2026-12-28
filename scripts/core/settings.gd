extends Node
## Réglages du joueur (graphismes, son, commandes, confort). Enregistrés à part de la partie.

signal changed(key: String)

const PATH := "user://reglages.cfg"
const QUALITY_NAMES := ["Économique", "Moyen", "Élevé", "Ultra"]
## échelle 3D, anticrénelage, ombres (taille, portée, filtre), herbe, particules, halo, distance des arbres détaillés et des fleurs
const QUALITY := [
	{"scale": 0.62, "msaa": 0, "shadow": 1024, "shadow_dist": 24.0, "filter": 0, "grass": 0.0, "fx": 0.4, "glow": false, "lod": 2.5, "leaf": 10.0, "flowers": 30.0, "lights": 4},
	{"scale": 0.80, "msaa": 1, "shadow": 2048, "shadow_dist": 30.0, "filter": 2, "grass": 0.45, "fx": 0.7, "glow": false, "lod": 1.6, "leaf": 15.0, "flowers": 38.0, "lights": 6},
	{"scale": 1.0, "msaa": 1, "shadow": 2048, "shadow_dist": 38.0, "filter": 3, "grass": 0.85, "fx": 1.0, "glow": true, "lod": 1.0, "leaf": 22.0, "flowers": 52.0, "lights": 8},
	{"scale": 1.0, "msaa": 2, "shadow": 4096, "shadow_dist": 46.0, "filter": 4, "grass": 1.25, "fx": 1.3, "glow": true, "lod": 0.6, "leaf": 30.0, "flowers": 64.0, "lights": 12},
]

const DEFAULTS := {
	"quality": 1, "quality_auto": true, "shadows": true, "shadows_auto": true, "effects": true, "fps": 60, "fps_auto": true,
	"vol_master": 0.9, "vol_music": 0.65, "vol_amb": 0.8, "vol_sfx": 0.9,
	"control": 1, "cam_speed": 1.0, "cam_invert": false, "vibration": true, "left_handed": false,
	"clock_real": false, "text_scale": 1.0, "reduce_motion": false, "show_fps": false, "easy": false, "faim": true, "guide": true, "allees": true, "createur": false,
	"moi": "", "ecrire": true, "dessins": true, "accueil": 2, "accueil_multi": 3, "amis": {}, "bloques": [],
	"multi": true, "ville_multi": true, "ville_internet": true, "ville_internet_vu": false, "salon_internet": true, "net14": false, "code_famille": "",
	"nouveautes": true, "version_vue": "", "version_quand": 0.0,
}

var values := DEFAULTS.duplicate()


func _enter_tree() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k in DEFAULTS:
			var v = cfg.get_value("reglages", k, DEFAULTS[k])
			if typeof(v) == typeof(DEFAULTS[k]) or (v is int and DEFAULTS[k] is float) or (v is float and DEFAULTS[k] is int):
				values[k] = v
	if not values.net14:
		# jusqu'à la 0.13, la ville ne s'ouvrait à internet que sur un oui. On ne revient jamais sur un non, ni sur le choix d'un parent
		if not values.ville_internet and not values.ville_internet_vu and values.code_famille == "":
			values.ville_internet = true
		# toucher l'écran ne fait plus marcher : la manette seulement, sauf si on le redemande dans les réglages
		if int(values.control) == 0:
			values.control = 1
		values.net14 = true


func _ready() -> void:
	apply_fps()


func me() -> String:
	## Numéro tiré au hasard, propre à ce téléphone : il permet à un ami de nous reconnaître, ou de nous bloquer.
	if values.moi == "":
		values.moi = Crypto.new().generate_random_bytes(9).hex_encode()
		save()
	return values.moi


func family_code(code: String) -> String:
	## Empreinte du code famille : le code lui-même n'est écrit nulle part.
	return ("famille|%s|%s" % [code, me()]).sha256_text() if code != "" else ""


func get_v(key: String) -> Variant:
	return values[key]


func set_v(key: String, v: Variant) -> void:
	if values[key] == v:
		return
	values[key] = v
	if key == "fps":
		apply_fps()
	save()
	changed.emit(key)


func choose(key: String, v: Variant) -> void:
	## Choix fait par le joueur dans les réglages : le jeu n'y touchera plus tout seul.
	if DEFAULTS.has(key + "_auto"):
		values[key + "_auto"] = false
	set_v(key, v)
	save()


func save() -> void:
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("reglages", k, values[k])
	cfg.save(PATH)


func q() -> Dictionary:
	return QUALITY[clampi(int(values.quality), 0, 3)]


var allege := Allege.new()           ## allègement du moment, quand l'appareil peine


func apply_relief(vp: Viewport) -> void:
	vp.scaling_3d_scale = maxf(0.5, float(q().scale) * allege.scale())


func apply_fps() -> void:
	Engine.max_fps = int(values.fps)


func apply_viewport(vp: Viewport) -> void:
	var c := q()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	apply_relief(vp)
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][c.msaa]
	vp.mesh_lod_threshold = c.lod
	RenderingServer.directional_shadow_atlas_set_size(c.shadow, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(c.filter)


func vibrate(ms: int) -> void:
	if values.vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
