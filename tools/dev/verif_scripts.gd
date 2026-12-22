extends Node
## Charge tous les scripts du projet avec les modules globaux actifs et signale ceux qui ne compilent pas.
## godot --headless --path . res://tools/dev/verif_scripts.tscn

func _ready() -> void:
	var bad := 0
	var total := 0
	for dir in ["res://scripts", "res://tests", "res://tools/dev"]:
		for f in _all(dir):
			total += 1
			var s: Script = load(f)
			if s == null or not s.can_instantiate():
				bad += 1
				print("ECHEC ", f)
	print("SCRIPTS verifies=%d echecs=%d" % [total, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _all(d: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(d):
		if f.ends_with(".gd"):
			out.append(d + "/" + f)
	for s in DirAccess.get_directories_at(d):
		out.append_array(_all(d + "/" + s))
	return out
