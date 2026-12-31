class_name LieuPre
extends LieuStade
## Le Pré des champions : le terrain du concours des compagnons. Un rond pour la grâce, des haies pour la course, une table de jury, un podium,
## et tout le village dans les gradins.

const HERBE := {"teinte_a": Color("#f2849a"), "teinte_b": Color("#ffd166"), "teinte_c": Color("#8fd08a")}

var hurdles: Array[Node3D] = []
var judges: Array[HabitantRig] = []


func tints() -> Dictionary:
	return HERBE


func ground_color() -> Color:
	return Color("#a8d68e")


func mood() -> Dictionary:
	return {"ciel": Color("#e4f4ff"), "sol": Color("#a8d08a"), "bord": Color("#fff0c8"), "soleil": Color("#fff4dc"), "force": 1.04, "fond": Color("#a9dcf7"), "dir": Vector3(-0.36, 0.84, 0.40)}


func _place() -> void:
	super()
	for g in goals:
		g.queue_free()
	goals.clear()
	for n: String in ["lignes"]:
		var old := get_node_or_null(n)
		if old:
			old.queue_free()
	screen.text = "Le Pré des champions"
	screen.pixel_size = 0.0062
	small.text = ""


func _welcome() -> void:
	## La table du jury, au fond ; le podium, à côté ; la sortie, devant.
	show_mesh("lieu_stade", "table_jury", C + Vector3(0, 0, -FZ + 1.05), 0.0, tints())
	show_mesh("lieu_stade", "podium", C + Vector3(7.4, 0, -FZ + 1.3), 0.0, tints())
	show_mesh("lieu_stade", "tapis_grace", C + Vector3(-6.6, 0.012, -1.6), 0.0, tints(), false)
	for k in 5:
		var h := show_mesh("lieu_stade", "haie", C + Vector3(-5.6 + k * 2.8, 0, 3.6), PI * 0.5, tints())
		hurdles.append(h)
	for k in 6:
		show_mesh("lieu_stade", "plot", C + Vector3(-9.2 + k * 3.7, 0, 5.1), 0.0, tints())
	way_out(Vector3(0, 0, 7.6), "Retourner chez Brume")
	var o := Vector2(ORIGIN.x + C.x, ORIGIN.z + C.z)
	walk.add_box(o.x, o.y - FZ + 1.05, 1.7, 0.5)
	walk.add_box(o.x + 7.4, o.y - FZ + 1.3, 1.7, 0.6)


func bench(who: Array) -> void:
	## Le jury : trois habitants derrière la table.
	for r in judges:
		if is_instance_valid(r):
			r.queue_free()
	judges.clear()
	for k in mini(3, who.size()):
		var r := HabitantRig.new()
		add_child(r)
		r.build(Db.habitants[who[k]])
		r.dress(Saison.of())
		r.position = C + Vector3(-1.05 + k * 1.05, 0, -FZ + 0.42)
		r.play_loop("idle", 0.0)
		judges.append(r)
