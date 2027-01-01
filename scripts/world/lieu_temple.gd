class_name LieuTemple
extends LieuManoir
## Le temple englouti, tout au fond des abysses. On y respire : l'air y est resté depuis toujours. Un vestibule, puis cinq salles,
## chacune fermée par une grande coquille, jusqu'à celle du Roi Bernard.

const PIECES := [
	["Le vestibule", 12.0, 10.0, 0.0, 2],
	["La salle des mosaïques", 10.0, 10.0, -1.0, 2],
	["La galerie des hublots", 12.0, 10.0, 1.0, 1],
	["Le bassin aux geysers", 12.0, 12.0, -1.0, 3],
	["La chambre des échos", 10.0, 10.0, 0.0, 1],
	["La salle du Roi Bernard", 14.0, 14.0, 0.0, -1],
]
const COULEURS := {"teinte_a": Color("#ff9f8a"), "teinte_b": Color("#cfeaf6"), "teinte_c": Color("#ffe08a")}


func _place() -> void:
	set_look(PIECES, "temple", COULEURS, Color("#ffe6a0"))
	_raise()


func set_look(rooms: Array, file: String, tints: Dictionary, light: Color) -> void:
	salles = rooms
	fichier = file
	teintes = tints
	lueur = light


func _raise() -> void:
	## Les murs, les portes et les meubles, comme au manoir.
	super._place()


func _outside() -> void:
	## Dehors, c'est le fond de la mer : du sable bleu, des coraux, des algues.
	Alentours.round_field(self, "temple", grounds(), -0.45)


func tale() -> Array:
	## Ce que raconte la vieille image du vestibule : comment l'on joue.
	return ["Mille petits carreaux racontent une histoire. Un poulpe couronné, un roi très frileux, et une grande coquille.",
		"« Garde le doigt sur l'étoile : ta baguette vise toute seule. Vide la salle, et la coquille s'ouvre. »",
		"« Saute par-dessus les cercles rouges, les bulles et les geysers. La fontaine rend tous les cœurs. »",
		"« Trois chutes, et la grande porte se referme. Il faut alors tout reprendre depuis la première salle. »",
		"« Au bout dort le Roi Bernard. Réveille-le poliment : il laisse son coffre à qui le bat. »"]


func words() -> Array:
	## L'image à lire, la sortie, et où elle mène.
	return ["Lire la mosaïque", "Retourner dans les abysses", "abysses"]


func glow_colors() -> Array:
	## Vestibule, fontaine, trône.
	return [Color("#bff2ff"), Color("#a8f4ff"), Color("#ffd98a")]


func mood() -> Dictionary:
	return {"ciel": Color("#a6d2ea"), "sol": Color("#5a86b4"), "bord": Color("#c4f6ff"), "soleil": Color("#d4efff"), "force": 0.84, "fond": Color("#0c1c40"), "dir": Vector3(-0.34, 0.84, 0.44)}


func _hall() -> void:
	## Personne ne nous accueille, sinon une vieille mosaïque qui raconte tout.
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	var at := Vector3(-4.3, 0, 0.6)
	var yaw := deg_to_rad(38)
	var m := show_mesh(fichier, "pan_portrait", at, yaw, teintes)
	m.scale = Vector3(0.86, 0.80, 0.86)
	walk.add_box(P.x + at.x, P.y + at.z, 0.90, 0.20, yaw)
	var i := Interactable.make("mosaique", ORIGIN + at + Basis(Vector3.UP, yaw) * Vector3(0, 0.9, 0.4), 1.9, words()[0], "lire", {}, 2)
	var s := at + Basis(Vector3.UP, yaw) * Vector3(0, 0, 1.2)
	i.stand = P + Vector2(s.x, s.z)
	inter.add(i)
	for x: float in [-1.0, 1.0]:
		show_mesh(fichier, "armure", Vector3(x * 2.0, 0, -3.8), -x * 0.35, teintes)
		walk.add_circle(P.x + x * 2.0, P.y - 3.8, 0.42)
	var d := door_at(0)
	var go := Interactable.make("porte_temple", ORIGIN + Vector3(d.x, 1.0, d.y + 0.5), 2.1, "Ouvrir la grande porte", "porte", {}, 3)
	go.stand = P + d + Vector2(0, 1.3)
	inter.add(go)
	way_out(Vector3(0, 0, 4.8), words()[1], words()[2])


func _things() -> void:
	super()
	var c := rects()[5].get_center()
	walk.add_box(ORIGIN.x + c.x, ORIGIN.z + c.y - 6.25, 1.46, 1.05)      # le lit de nacre du Roi Bernard est bien plus large que le trône du Baron
	for k in 3:
		lights.put("vestibule%d" % k, ORIGIN + Vector3([-4.0, 4.2, 0.0][k], 2.2, [0.4, 0.4, -3.6][k]), glow_colors()[0], 1.3, 6.5)
	lights.put("fontaine", ORIGIN + Vector3(rects()[4].get_center().x, 1.6, rects()[4].get_center().y), glow_colors()[1], 1.5, 6.0)
	lights.put("trone", ORIGIN + Vector3(rects()[5].get_center().x, 2.6, rects()[5].position.y + 2.0), glow_colors()[2], 1.7, 8.5)
