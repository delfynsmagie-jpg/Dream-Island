class_name LieuForge
extends LieuTemple
## La Forge du volcan : cinq salles de basalte et de braise derrière la grande porte, jusqu'à celle de Sire Fournaise.

const SALLES_FORGE := [
	["L'antre", 12.0, 10.0, 0.0, 2],
	["La salle des enclumes", 10.0, 10.0, 1.0, 2],
	["La galerie des braises", 12.0, 10.0, -1.0, 3],
	["Le parquet des flammes", 12.0, 12.0, 1.0, 1],
	["La chambre des soufflets", 10.0, 10.0, 0.0, 1],
	["La salle de Sire Fournaise", 14.0, 14.0, 0.0, -1],
]
const TONS := {"teinte_a": Color("#c8492e"), "teinte_b": Color("#5e5568"), "teinte_c": Color("#ffb04a")}


func _place() -> void:
	set_look(SALLES_FORGE, "forge", TONS, Color("#ffb060"))
	_raise()


var lake: Lave


func _outside() -> void:
	## La Forge flotte au cœur du volcan : un lac de lave tout autour, et des orgues de basalte qui en sortent.
	lake = Lave.new()
	add_child(lake)
	lake.lake(Vector2(150, 190), Vector3(0, -0.95, -26.0), Effects.here)
	Alentours.round_field(self, "forge", grounds(), -1.10)


func mood() -> Dictionary:
	return {"ciel": Color("#e0a08a"), "sol": Color("#8a4a4e"), "bord": Color("#ffb27a"), "soleil": Color("#ffd2b0"), "force": 0.86, "fond": Color("#2a1018"), "dir": Vector3(-0.34, 0.84, 0.44)}


func tale() -> Array:
	return ["Une fresque de suie et d'or. Un seigneur en armure, assis sur un tas de charbon. Il a l'air de s'ennuyer.",
		"« Garde le doigt sur l'étoile : ta baguette vise toute seule. Vide la salle, et la porte s'ouvre. »",
		"« Saute par-dessus les cercles rouges, les boules de feu et les jets de flammes. La fontaine rend tous les cœurs. »",
		"« Trois chutes, et la grande porte se referme. Il faut alors tout reprendre depuis la première salle. »",
		"« Au bout trône Sire Fournaise. Il a volé un soufflet, et bien d'autres choses. Son coffre est à qui le bat. »"]


func words() -> Array:
	return ["Lire la fresque", "Ressortir du volcan", ""]


func glow_colors() -> Array:
	return [Color("#ffb878"), Color("#ff9a5a"), Color("#ffc070")]
