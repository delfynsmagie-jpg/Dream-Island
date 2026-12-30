class_name GardiensMarins
extends OmbresManoir
## Les gardiens du temple : crabes sauteurs, poissons-globes qui crachent des bulles, méduses, oursins qui roulent, homards en gilet,
## et le Roi Bernard dans sa coquille. Les mêmes façons de bouger que les ombres du manoir, avec leurs vraies couleurs.

const BETES := {
	"goutte": {"pv": 1, "v": 1.7, "pts": 2, "r": 0.42, "h": 0.40, "mesh": "crabe", "file": "temple", "k": 0.98, "a": "#f2694e", "b": "#fff1dc"},
	"cracheur": {"pv": 2, "v": 1.35, "pts": 4, "r": 0.46, "h": 0.46, "mesh": "globe", "file": "temple", "k": 1.05, "a": "#ffc34a", "b": "#ff9a6a"},
	"chauve": {"pv": 1, "v": 2.5, "pts": 3, "r": 0.42, "h": 0.20, "mesh": "meduse", "file": "temple", "k": 1.20, "a": "#ff9ae0", "b": "#ffd0f2"},
	"piquante": {"pv": 3, "v": 1.2, "pts": 4, "r": 0.48, "h": 0.46, "mesh": "oursin", "file": "temple", "k": 1.12, "a": "#5a4bc4", "b": "#a88cff"},
	"dodue": {"pv": 9, "v": 0.95, "pts": 12, "r": 0.76, "h": 0.95, "mesh": "homard", "file": "temple", "k": 1.02, "a": "#3f8fd0", "b": "#cfe6f5"},
	"baron": {"pv": 150, "v": 1.0, "pts": 80, "r": 1.25, "h": 1.35, "mesh": "bernard", "file": "temple", "k": 0.98, "a": "#ffffff", "b": "#ffffff"},
}
const TROUPES := {
	1: [["Les crabes sauteurs !", {"goutte": 5}], ["Et les méduses descendent", {"goutte": 3, "chauve": 2}]],
	2: [["Des poissons-globes ! Gare aux bulles", {"cracheur": 2, "goutte": 3}], ["Ça flotte de partout", {"chauve": 4, "goutte": 2}], ["Encore des bulles", {"cracheur": 2, "chauve": 2, "goutte": 2}]],
	3: [["Les oursins roulent : saute !", {"piquante": 2, "goutte": 3}], ["Attention aux geysers", {"cracheur": 2, "chauve": 3}], ["Tout le bassin s'en mêle", {"piquante": 3, "goutte": 3}]],
	4: [["Un homard en gilet !", {"dodue": 1, "goutte": 3}], ["Il a prévenu ses amis", {"piquante": 2, "chauve": 3, "cracheur": 1}], ["Et voilà son cousin", {"dodue": 1, "chauve": 2, "goutte": 2}]],
	5: [["Le Roi Bernard !", {"baron": 1}]],
}


func _init() -> void:
	anew = 4                             # ici, trois chutes suffisent à tout recommencer : on se relève un peu plus solide


func kinds() -> Dictionary:
	return BETES


func waves() -> Dictionary:
	return TROUPES


func _build(_kind: String, s: Dictionary) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var body := MeshInstance3D.new()
	body.mesh = Modeles.mesh(s.file, s.mesh)
	node.add_child(body)
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/gardien.gdshader")
	skin.set_shader_parameter("teinte_a", Color(s.a))
	skin.set_shader_parameter("teinte_b", Color(s.b))
	for i in body.mesh.get_surface_count():
		body.set_surface_override_material(i, skin)
	var none: Array[MeshInstance3D] = []
	return {"node": node, "body": body, "skin": skin, "wings": none}


func _new_ball() -> MeshInstance3D:
	## Une grosse bulle, au lieu d'une boule d'ombre.
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.24
	s.height = 0.48
	s.radial_segments = 16
	s.rings = 9
	mi.mesh = s
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bulle_ronde.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
