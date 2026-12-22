class_name IslandData
extends RefCounted
## Relief, sols et disposition d'une île. Aucune dépendance à l'affichage :
## la même classe pourra tourner sur un serveur pour vérifier les déplacements.

enum Zone { HERBE, SABLE, CHEMIN, ROCHE, EAU, BERGE }

const SEA_LEVEL := 0.0
const WADE_DEPTH := -0.16      ## profondeur maximale où l'on peut marcher (bord de mer)
const MAX_SLOPE := 1.05

var layout := {}
var size := 160.0
var step := 0.5
var n := 321
var heights: PackedFloat32Array
var zones: PackedByteArray


static func load_default() -> IslandData:
	var d := IslandData.new()
	d.layout = Db.read_json("res://data/ile.json")
	d.size = d.layout.taille
	d.step = d.layout.pas
	d.n = int(d.layout.n)
	d.heights = FileAccess.get_file_as_bytes("res://data/ile_relief.bin").to_float32_array()
	d.zones = FileAccess.get_file_as_bytes("res://data/ile_zones.bin")
	return d


func height(x: float, z: float) -> float:
	var u := clampf((x + size * 0.5) / step, 0.0, n - 1.001)
	var v := clampf((z + size * 0.5) / step, 0.0, n - 1.001)
	var i := int(u)
	var j := int(v)
	var fu := u - i
	var fv := v - j
	var k := j * n + i
	var a := heights[k]
	var b := heights[k + 1]
	var c := heights[k + n]
	var d := heights[k + n + 1]
	return lerpf(lerpf(a, b, fu), lerpf(c, d, fu), fv)


func zone(x: float, z: float) -> int:
	var i := clampi(roundi((x + size * 0.5) / step), 0, n - 1)
	var j := clampi(roundi((z + size * 0.5) / step), 0, n - 1)
	return zones[j * n + i]


func normal(x: float, z: float) -> Vector3:
	var e := 0.4
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()


func slope(x: float, z: float) -> float:
	var e := 0.5
	return Vector2(height(x + e, z) - height(x - e, z), height(x, z + e) - height(x, z - e)).length() / (2.0 * e)


func is_ground(x: float, z: float) -> bool:
	## Vrai si l'on peut se tenir ici sans tenir compte des objets.
	var h := height(x, z)
	if h < WADE_DEPTH:
		return false
	if zone(x, z) == Zone.EAU and h > 0.2 and _fresh_depth(x, z) > 0.30:
		return false
	return slope(x, z) < MAX_SLOPE


func _fresh_depth(x: float, z: float) -> float:
	## Profondeur approximative de l'eau douce : creux par rapport aux berges proches.
	var h := height(x, z)
	var m := h
	for o in [Vector2(2.2, 0), Vector2(-2.2, 0), Vector2(0, 2.2), Vector2(0, -2.2)]:
		m = maxf(m, height(x + o.x, z + o.y))
	return m - h
