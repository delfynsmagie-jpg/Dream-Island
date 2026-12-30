extends Control
## Dans un navigateur : joue toutes les musiques l'une après l'autre, puis revient aux premières, et écrit ce que les sons occupent en
## mémoire. Sans la réparation de outils_web/ranger.py, chaque musique jouée y restait pour toujours, et un iPhone finissait par fermer la page.

const PAUSE := 3.2


func _ready() -> void:
	var l := Label.new()
	l.text = "Musiques, une par une"
	add_child(l)
	var tunes := []
	for f in DirAccess.get_files_at("res://assets/audio"):
		var n := f.get_basename().get_basename()
		if n.begins_with("musique_") and n not in tunes:
			tunes.append(n)
	tunes.sort()
	await get_tree().create_timer(9.0).timeout           # le premier toucher ouvre le son
	for n: String in tunes + tunes.slice(0, 4):
		Son.music(n, 0.2)
		await get_tree().create_timer(PAUSE).timeout
		var mo := 0.0
		if OS.has_feature("web"):
			mo = float(JavaScriptBridge.eval("(globalThis.memoire_sons||0)/1e6"))
		printerr("SONS %s : %.0f Mo depliés" % [n, mo])
	printerr("SONS fini, %d musiques" % tunes.size())
