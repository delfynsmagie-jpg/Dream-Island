extends Node
## Réglages du joueur (graphismes, son, commandes, confort). Enregistrés à part de la partie.

signal changed(key: String)

const PATH := "user://reglages.cfg"
const QUALITY_NAMES := ["Économique", "Normal", "Ultra"]
const QUALITY_TEXTS := [
	"Le plus fluide, et il ménage la batterie. Moins d'herbe, d'ombres et d'effets.",
	"Le bon équilibre entre beauté et fluidité. Pour presque tous les téléphones.",
	"Le plus beau : ombres fines, herbe épaisse, rayons de soleil, mer détaillée. Pour un téléphone puissant.",
]
## échelle 3D, anticrénelage, ombres (taille, portée, filtre), herbe, particules, halo, distance des arbres détaillés et des fleurs,
## lumières, netteté des textures (négatif : plus fines), liseré de lumière, finesse de l'eau, couleurs
const QUALITY := [
	{"scale": 0.62, "msaa": 0, "shadow": 1024, "shadow_dist": 22.0, "filter": 0, "grass": 0.0, "fx": 0.4, "glow": false, "lod": 2.6, "leaf": 10.0, "flowers": 28.0, "lights": 4, "biais": 0.6, "rim": 0.8, "finesse": 0.0, "eclat": 1.0},
	{"scale": 0.86, "msaa": 1, "shadow": 2048, "shadow_dist": 32.0, "filter": 2, "grass": 0.55, "fx": 0.8, "glow": false, "lod": 1.4, "leaf": 17.0, "flowers": 42.0, "lights": 6, "biais": 0.0, "rim": 1.0, "finesse": 1.0, "eclat": 1.0},
	{"scale": 1.0, "msaa": 2, "shadow": 4096, "shadow_dist": 54.0, "filter": 4, "grass": 1.45, "fx": 1.6, "glow": true, "lod": 0.45, "leaf": 36.0, "flowers": 80.0, "lights": 14, "biais": -0.6, "rim": 1.9, "finesse": 2.0, "eclat": 1.10},
]

const DEFAULTS := {
	"quality": 1, "quality_auto": true, "qualite3": false, "conseil_vu": false, "shadows": true, "shadows_auto": true, "effects": true, "fps": 60, "fps_auto": true,
	"vol_master": 0.9, "vol_music": 0.65, "vol_amb": 0.8, "vol_sfx": 0.9,
	"control": 1, "cam_speed": 1.0, "cam_invert": false, "vibration": true, "left_handed": false,
	"text_scale": 1.0, "reduce_motion": false, "show_fps": false, "easy": false, "faim": true, "guide": true, "sentier": false, "allees": true, "createur": false,
	"moi": "", "ecrire": true, "dessins": true, "accueil": 2, "accueil_multi": 3, "amis": {}, "bloques": [],
	"multi": true, "ville_multi": true, "ville_internet": true, "ville_internet_vu": false, "salon_internet": true, "net14": false, "code_famille": "",
	"nouveautes": true, "version_vue": "", "version_quand": 0.0, "neuf_lu": "", "discord": true,
	"achats": true, "achats_code": true, "achats_max": 0, "langue": "",
	"classement": 0, "cle_classement": "", "cle_expo": "", "cle_marche": "",
	"ile_amis": true, "porte": "", "porte_vue": false, "contacts": {}, "retires": [],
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


	if not values.qualite3:
		# 0.22 : trois qualités au lieu de quatre. « Élevé » devient « Normal », « Ultra » reste « Ultra »
		values.quality = [0, 1, 1, 2][clampi(int(values.quality), 0, 3)]
		values.qualite3 = true


func _ready() -> void:
	apply_fps()
	if not Langue.LANGUES.has(values.langue):
		# premier lancement : la langue du téléphone, si le jeu la parle. Une partie déjà commencée reste en français
		var phone := OS.get_locale_language()
		var fresh := not FileAccess.file_exists(PATH) and (OS.has_feature("mobile") or OS.has_feature("web")) and not OS.has_feature("essai")
		values.langue = phone if fresh and phone in Langue.ready_ones() else "fr"
	Langue.begin(values.langue)          # Main la met en place avant d'afficher le premier mot


func _exit_tree() -> void:
	Langue.close()


func speak(c: String, after := Callable()) -> void:
	## Changer de langue sans figer l'image : tout change d'un coup, quand elle est lue.
	if c == Langue.code() or Langue.reading():
		return
	set_v("langue", c)
	Langue.begin(c)
	while Langue.reading():
		await get_tree().process_frame
	Langue.settle()
	Navigateur.speak(c)
	if after.is_valid():
		after.call()


func me() -> String:
	## Numéro tiré au hasard, propre à ce téléphone : il permet à un ami de nous reconnaître, ou de nous bloquer.
	if values.moi == "":
		values.moi = Crypto.new().generate_random_bytes(9).hex_encode()
		save()
	return values.moi


func family_code(code: String) -> String:
	## Empreinte du code famille : le code lui-même n'est écrit nulle part.
	return ("famille|%s|%s" % [code, me()]).sha256_text() if code != "" else ""


func fit_glitter() -> void:
	## Moins de petites formes autour des merveilles quand le téléphone peine. Compte pour celles qui s'allument ensuite.
	Eclat.thin = clampf(float(q().fx) * 0.72, 0.4, 1.0) if values.effects else 0.4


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
	return QUALITY[clampi(int(values.quality), 0, 2)]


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
	vp.texture_mipmap_bias = c.biais
	fit_glitter()
	RenderingServer.global_shader_parameter_set("finesse", c.finesse)
	RenderingServer.directional_shadow_atlas_set_size(c.shadow, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(c.filter)


func mismatch(vp: Viewport, env: Environment, sun: DirectionalLight3D) -> Array:
	## Ce qui ne correspond pas à la qualité choisie. Vide : tout est bien appliqué.
	var c := q()
	var out := []
	for x: Array in [["msaa", vp.msaa_3d, [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][c.msaa]], ["détail", vp.mesh_lod_threshold, c.lod], ["textures", vp.texture_mipmap_bias, c.biais],
			["halo", env.glow_enabled, c.glow], ["portée des ombres", sun.directional_shadow_max_distance, c.shadow_dist], ["ombres", sun.shadow_enabled, values.shadows]]:
		if (absf(float(x[1]) - float(x[2])) > 0.01):
			out.append("%s : %s au lieu de %s" % x)
	return out


func vibrate(ms: int) -> void:
	if values.vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
