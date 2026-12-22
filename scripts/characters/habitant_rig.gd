class_name HabitantRig
extends CharacterRig
## Corps d'un habitant animal, entièrement décrit par sa fiche dans data/habitants.json.

const EXTRAS := ["echarpe_hiver", "collier_ete"]      ## morceaux de tenue réservés à une saison

const SH_FUR := preload("res://shaders/fur.gdshader")
const SH_FACE := preload("res://shaders/face_fur.gdshader")
const SH_SKY := preload("res://shaders/sky_fur.gdshader")

var fiche := {}

var _parts := {}


func build(f: Dictionary) -> void:
	fiche = f
	setup_from(load(f.modele))
	scale = Vector3.ONE * float(f.get("echelle", 1.0))
	var fur := ShaderMaterial.new()
	fur.shader = SH_FUR
	fur.set_shader_parameter("fur_main", Color(f.visage.dos))
	fur.set_shader_parameter("fur_dark", Color(f.visage.sombre))
	face_mat = _face_material(f.visage)
	var sky := ShaderMaterial.new()
	sky.shader = SH_SKY
	var cc: Array = f.ciel_couleurs
	for i in 4:
		sky.set_shader_parameter(["sky_a", "sky_b", "sky_c", "sky_d"][i], Color(cc[i]))
	for mi: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 1 | 4
		_parts[String(mi.name)] = mi
		var outfit: Dictionary = f.tenue.get(String(mi.name), {})
		for i in mi.mesh.get_surface_count():
			var sm: Material = mi.mesh.surface_get_material(i)
			match sm.resource_name if sm else "":
				"face": mi.set_surface_override_material(i, face_mat)
				"sky_fur": mi.set_surface_override_material(i, sky)
				"cloth": mi.set_surface_override_material(i, Avatar.cloth_material({"colors": [outfit], "scale": outfit.get("scale", 7.0)}, 0))
				_: mi.set_surface_override_material(i, fur)
	dress("")


func dress(season: String) -> void:
	## Les habitants s'habillent selon la saison : écharpe en hiver, collier de fleurs en été.
	var on: Array = fiche.get("saisons", {}).get(season, [])
	for n in EXTRAS:
		if _parts.has(n):
			_parts[n].visible = n in on
	if _parts.has("foulard"):
		_parts.foulard.visible = on.is_empty()


func _face_material(v: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH_FACE
	m.set_shader_parameter("fur_tex", load(v.texture))
	m.set_shader_parameter("face_size", float(v.taille))
	m.set_shader_parameter("back_color", Color(v.dos))
	m.set_shader_parameter("eye_pos", Vector2(v.oeil_pos[0], v.oeil_pos[1]))
	m.set_shader_parameter("eye_size", Vector2(v.oeil_taille[0], v.oeil_taille[1]))
	m.set_shader_parameter("eye_shape", Vector2(v.oeil_forme[0], v.oeil_forme[1]))
	m.set_shader_parameter("eye_tilt", float(v.oeil_incline))
	m.set_shader_parameter("lash_style", int(v.cils))
	m.set_shader_parameter("iris_color", Color(v.iris))
	m.set_shader_parameter("lash_color", Color(v.cil))
	m.set_shader_parameter("brow_color", Color(v.sourcil))
	m.set_shader_parameter("mouth_color", Color(v.bouche))
	m.set_shader_parameter("blush_color", Color(v.joue))
	m.set_shader_parameter("mouth_pos", Vector3(v.bouche_pos[0], v.bouche_pos[1], v.bouche_pos[2]))
	m.set_shader_parameter("mouth_style", int(v.bouche_style))
	base_smile = float(v.sourire)
	base_blush = float(v.joues)
	base_lid = float(v.paupiere)
	base_brow = Vector4(v.sourcils[0], v.sourcils[1], v.sourcils[2], v.sourcils[3])
	base_brow_y = float(v.sourcils_pos[1])
	return m


func _brow_x() -> float:
	return float(fiche.visage.sourcils_pos[0])
