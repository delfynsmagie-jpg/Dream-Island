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
	salles = PIECES
	fichier = "temple"
	teintes = COULEURS
	lueur = Color("#ffe6a0")
	super()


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
	var i := Interactable.make("mosaique", ORIGIN + at + Basis(Vector3.UP, yaw) * Vector3(0, 0.9, 0.4), 1.9, "Lire la mosaïque", "lire", {}, 2)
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
	way_out(Vector3(0, 0, 4.8), "Retourner dans les abysses", "abysses")


func _things() -> void:
	super()
	var c := rects()[5].get_center()
	walk.add_box(ORIGIN.x + c.x, ORIGIN.z + c.y - 6.25, 1.46, 1.05)      # le lit de nacre du Roi Bernard est bien plus large que le trône du Baron
	for k in 3:
		lights.put("vestibule%d" % k, ORIGIN + Vector3([-4.0, 4.2, 0.0][k], 2.2, [0.4, 0.4, -3.6][k]), Color("#bff2ff"), 1.3, 6.5)
	lights.put("fontaine", ORIGIN + Vector3(rects()[4].get_center().x, 1.6, rects()[4].get_center().y), Color("#a8f4ff"), 1.5, 6.0)
	lights.put("trone", ORIGIN + Vector3(rects()[5].get_center().x, 2.6, rects()[5].position.y + 2.0), Color("#ffd98a"), 1.7, 8.5)
