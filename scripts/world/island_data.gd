class_name IslandData
extends RefCounted
## Relief, sols et disposition d'une île. Aucune dépendance à l'affichage :
## la même classe pourra tourner sur un serveur pour vérifier les déplacements.

enum Zone { HERBE, SABLE, CHEMIN, ROCHE, EAU, BERGE }

const SEA_LEVEL := 0.0
const WADE_DEPTH := -0.16      ## profondeur maximale où l'on peut marcher (bord de mer)
const MAX_SLOPE := 1.05
const SEC := -100.0            ## pas d'eau douce à cet endroit

var layout := {}
var size := 160.0
var step := 0.5
var n := 321
var heights: PackedFloat32Array
var base: PackedFloat32Array   ## relief d'origine, avant les retouches du joueur (vide : île qui ne se remodèle pas)
var zones: PackedByteArray
var water: PackedFloat32Array  ## niveau de l'eau douce, point par point (SEC = sol sec)
var flow: PackedByteArray      ## courant : deux octets signés par point (x, z)
var coast: PackedByteArray     ## distance au rivage en décimètres, vers l'intérieur des terres
var streets: PackedByteArray   ## rues d'origine d'une ville : numéro de style + 1, 0 ailleurs (vide sur une île sans rue)


func frozen() -> IslandData:
	## Copie figée, à lire depuis un autre cœur. De vraies copies : deux noms pour le même tableau verraient les mêmes changements.
	var d := IslandData.new()
	d.layout = layout
	d.size = size
	d.step = step
	d.n = n
	d.heights = heights.duplicate()
	d.base = base
	d.zones = zones.duplicate()
	d.water = water.duplicate()
	d.flow = flow.duplicate()
	d.coast = coast
	d.streets = streets
	return d


func _load_water(stem: String) -> void:
	water = FileAccess.get_file_as_bytes(stem + "_eau.bin").to_float32_array()
	flow = FileAccess.get_file_as_bytes(stem + "_courant.bin")
	if water.size() != n * n:
		water.resize(n * n)
		water.fill(SEC)
	if flow.size() != n * n * 2:
		flow.resize(n * n * 2)
		flow.fill(0)


static func load_default() -> IslandData:
	var d := IslandData.new()
	d.layout = Db.read_json("res://data/ile.json")
	d.size = d.layout.taille
	d.step = d.layout.pas
	d.n = int(d.layout.n)
	d.heights = FileAccess.get_file_as_bytes("res://data/ile_relief.bin").to_float32_array()
	d.zones = FileAccess.get_file_as_bytes("res://data/ile_zones.bin")
	d.coast = FileAccess.get_file_as_bytes("res://data/ile_cote.bin")
	d._load_water("res://data/ile")
	return d


static func load_dream(id: String) -> IslandData:
	## Île rêvée : même grille que l'île principale, autre relief.
	var d := IslandData.new()
	d.layout = Db.read_json("res://data/iles/%s.json" % id)
	d.size = d.layout.taille
	d.step = d.layout.pas
	d.n = int(d.layout.n)
	d.heights = FileAccess.get_file_as_bytes("res://data/iles/%s_relief.bin" % id).to_float32_array()
	d.zones = FileAccess.get_file_as_bytes("res://data/iles/%s_zones.bin" % id)
	d._load_water("res://data/iles/%s" % id)
	if FileAccess.file_exists("res://data/iles/%s_rues.bin" % id):
		d.streets = FileAccess.get_file_as_bytes("res://data/iles/%s_rues.bin" % id)
	return d


func abyss() -> bool:
	## Vrai au Monde des Nuages : autour des îlots, ce n'est pas la mer mais le vide. On ne s'y baigne pas, on n'y descend pas.
	return id() == Nuages.ID


func town() -> bool:
	## Vrai dans la grande ville : des rues, des trottoirs, et une île plus vaste que les autres.
	return not streets.is_empty()


func street(x: float, z: float) -> int:
	## Style du sol d'une rue de la ville, -1 ailleurs.
	return streets[node(x, z)] - 1 if not streets.is_empty() else -1


const TERRE := Rect2(-96.0, -78.0, 192.0, 126.0)      ## la grande île, d'une côte à l'autre, avec un peu de mer autour (essai t_terre)


func reach() -> int:
	## Demi-côté de la carte des déplacements, en mètres.
	return 108 if id() == "" else (70 if town() else int(layout.get("portee", 50)))


func id() -> String:
	## « » pour l'île principale, sinon l'identifiant de l'île rêvée.
	return layout.get("id", "")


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


func node(x: float, z: float) -> int:
	## Numéro du point de grille le plus proche.
	return clampi(roundi((z + size * 0.5) / step), 0, n - 1) * n + clampi(roundi((x + size * 0.5) / step), 0, n - 1)


func level(x: float, z: float) -> float:
	## Niveau de l'eau douce à cet endroit, ou SEC.
	return water[node(x, z)]


func shore(x: float, z: float) -> float:
	## Distance au rivage, en mètres.
	return coast[node(x, z)] * 0.1 if coast.size() == n * n else clampf(38.0 - Vector2(x, z).length(), 0.0, 25.0)


func unfit(x: float, z: float, low := 0.25, rock := false) -> String:
	## Pourquoi l'on ne peut rien poser ici (hors de la carte, eau, roche), ou « ». « rock » : la roche convient.
	if absf(x) > size * 0.5 - 2.0 or absf(z) > size * 0.5 - 2.0:
		return "C'est trop loin de l'île"
	var zo := zone(x, z)
	if height(x, z) < low or zo == Zone.EAU or level(x, z) > height(x, z) + 0.02:
		return "Il faut un sol bien sec"
	return "La roche est trop dure ici" if zo == Zone.ROCHE and not rock else ""


func current(x: float, z: float) -> Vector2:
	var k := node(x, z) * 2
	return Vector2(flow.decode_s8(k), flow.decode_s8(k + 1)) / 127.0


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
	var w := level(x, z)
	if w > SEC and w - h > 0.26:
		return false
	return slope(x, z) < MAX_SLOPE
