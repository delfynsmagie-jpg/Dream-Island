class_name LieuPatinoire
extends LieuStade
## La Patinoire de Belle-Étoile : le même terrain qu'au stade, mais en glace, sous un grand toit de bois. On y joue au palet, et le reste du temps
## la glace est à tout le monde : on glisse, on ne s'arrête pas tout de suite, et nos lames laissent une trace.

const GLACE := {"teinte_a": Color("#4fa8e0"), "teinte_b": Color("#ffffff"), "teinte_c": Color("#f0705e")}

func tints() -> Dictionary:
	return GLACE


func file_of(part: String) -> String:
	return "maison_patinoire" if part in ["pelouse", "lignes", "bords", "but"] else "lieu_stade"


func mood() -> Dictionary:
	return {"ciel": Color("#e6f3ff"), "sol": Color("#bcd6ea"), "bord": Color("#fff0d8"), "soleil": Color("#fff6ea"), "force": 0.96, "fond": Color("#33406e"), "dir": Vector3(-0.30, 0.88, 0.36)}


func _ground() -> void:
	## Un hall : des murs de planches, de hautes fenêtres givrées, des guirlandes. Rien à voir dehors, on est à l'intérieur.
	show_mesh("maison_patinoire", "hall", Vector3.ZERO, 0.0, tints(), false)
	show_mesh("maison_patinoire", "decor", Vector3.ZERO, 0.0, tints(), true)


func _welcome() -> void:
	counter(Vector3(-6.4, 0, 5.4), deg_to_rad(34), {"teinte_a": Color("#4fa8e0"), "teinte_b": Color("#ffffff"), "teinte_c": Color("#f0705e")}, Maisons.host("patinoire"))
	prizes(Vector3(6.6, 0, 5.2), deg_to_rad(-36), {"teinte_a": Color("#f0705e"), "teinte_b": Color("#ffffff"), "teinte_c": Color("#4fa8e0")})
	way_out(Vector3(0, 0, 7.6))


func _fence() -> void:
	## La barrière de devant s'ouvre au milieu : on entre sur la glace par là.
	var o := Vector2(ORIGIN.x + C.x, ORIGIN.z + C.z)
	walk.add_box(o.x, o.y - FZ - 0.30, FX + 0.6, 0.20)
	for s: int in [-1, 1]:
		walk.add_box(o.x + s * (FX * 0.5 + 0.95), o.y + FZ + 0.30, FX * 0.5 - 0.35, 0.20)
		walk.add_box(o.x + s * (FX + 0.36), o.y, 0.22, FZ + 0.5)
	walk.add_box(o.x, o.y - FZ - 3.0, FX + 4.0, 2.2)
	walk.rinks.append(Rect2(o.x - FX - 0.2, o.y - FZ - 0.1, FX * 2.0 + 0.4, FZ * 2.0 + 0.2))      # la glace : voir WalkMap.slick
