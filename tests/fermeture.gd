extends Node
## Quitter le jeu dans une autre langue : le programme doit se fermer sans erreur (code de sortie 0).
##	godot --headless --path . res://tests/fermeture.tscn -- en


func _ready() -> void:
	for c in OS.get_cmdline_user_args():
		Langue.begin(c)
		Langue.settle()
		print("LANGUE %s : %s" % [c, Langue.t("Oui")])
	await get_tree().process_frame
	get_tree().quit()
