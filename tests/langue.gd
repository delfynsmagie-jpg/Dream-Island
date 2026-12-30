extends Node
## Essai des langues : la phrase affichée est-elle retrouvée, trous compris ? Combien de temps cela prend-il ?
##	godot --headless --path . res://tests/langue.tscn -- xx

var ok := 0
var bad := 0


func check(what: String, yes: bool) -> void:
	if yes:
		ok += 1
	else:
		bad += 1
		if bad < 60:
			print("ECHEC ", what)


func _ready() -> void:
	var code := "xx"
	for a in OS.get_cmdline_user_args():
		code = a
	var t0 := Time.get_ticks_usec()
	Langue.choose(code)
	print("chargement : %d ms, %d phrases, %d modeles, %d sans mot" % [(Time.get_ticks_usec() - t0) / 1000, Langue.current._exact.size(), Langue.current._models.size(), Langue.current._loose.size()])
	var fr: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/langues/fr.json"))
	var hole := RegEx.create_from_string(Langue.TROU)
	var slow := 0.0
	var worst := ""
	var total := 0.0
	var n := 0
	for s: String in fr:
		if hole.search(s) == null:
			continue
		# on remplit chaque trou comme le ferait le jeu
		var out := ""
		var at := 0
		for h in hole.search_all(s):
			out += s.substr(at, h.get_start() - at)
			at = h.get_end()
			var g := h.get_string()
			out += "12" if g[-1] == "d" else ("3.5" if g[-1] == "f" else ("Zoé" if n % 2 else "la canne à pêche"))
		out = (out + s.substr(at)).replace("%%", "%")
		var t1 := Time.get_ticks_usec()
		var r := Langue.current._find(out, 0)
		var ms := (Time.get_ticks_usec() - t1) / 1000.0
		total += ms
		n += 1
		if ms > slow:
			slow = ms
			worst = out
		check("« %s » -> « %s »" % [out.left(90), String(r[0]).left(90)], r[1])
	print("modeles essayes %d, moyenne %.3f ms, le pire %.2f ms (%s)" % [n, total / maxf(1, n), slow, worst.left(80)])
	print("LANGUE reussis=%d echecs=%d" % [ok, bad])
	get_tree().quit(1 if bad else 0)
