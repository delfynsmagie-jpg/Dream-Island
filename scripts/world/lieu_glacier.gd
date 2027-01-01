class_name LieuGlacier
extends LieuTemple
## Le Palais de glace, au cœur de la grande montagne : cinq salles où tout glisse et tout tinte, jusqu'à celle du Roi Glaglagla.

const SALLES_GLACE := [
	["Le vestibule de givre", 12.0, 10.0, 0.0, 2],
	["La salle des glaçons", 10.0, 10.0, -1.0, 1],
	["La galerie des miroirs", 12.0, 10.0, 1.0, 3],
	["La cour des courants d'air", 12.0, 12.0, -1.0, 2],
	["La chambre des flocons", 10.0, 10.0, 1.0, 2],
	["La salle du Roi Glaglagla", 14.0, 14.0, 0.0, -1],
]
const TONS := {"teinte_a": Color("#6f9fe0"), "teinte_b": Color("#e4f3ff"), "teinte_c": Color("#ffe6a0")}


func _place() -> void:
	set_look(SALLES_GLACE, "glacier", TONS, Color("#cfeaff"))
	_raise()
	walk.frozen = 0.75                   # tout le sol est en glace : on y glisse, sans que le donjon en devienne trop dur


func _outside() -> void:
	## La montagne est pleine de neige, même à l'intérieur.
	Alentours.round_field(self, "glacier", grounds(), -0.45)


func mood() -> Dictionary:
	return {"ciel": Color("#b8d6f6"), "sol": Color("#7f9fd0"), "bord": Color("#e6f8ff"), "soleil": Color("#e4f0ff"), "force": 0.84, "fond": Color("#14244c"), "dir": Vector3(-0.34, 0.84, 0.44)}


func tale() -> Array:
	return ["Un vitrail de glace. Un roi tout rond y chante, la bouche grande ouverte. Autour de lui, tout le monde se bouche les oreilles.",
		"« Garde le doigt sur l'étoile : ta baguette vise toute seule. Vide la salle, et la porte s'ouvre. »",
		"« Saute par-dessus les cercles rouges, les boules de neige et les jets glacés. La fontaine rend tous les cœurs. »",
		"« Trois chutes, et la grande porte se referme. Il faut alors tout reprendre depuis la première salle. »",
		"« Au bout trône le Roi Glaglagla. Quand il a froid, il glisse. Son coffre est à qui le bat. »"]


func words() -> Array:
	return ["Lire le vitrail", "Ressortir de la montagne", ""]


func glow_colors() -> Array:
	return [Color("#cfeaff"), Color("#a8e0ff"), Color("#ffe9b0")]
