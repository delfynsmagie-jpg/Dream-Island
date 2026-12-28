extends Node
## Mesure les images trop longues du lancement jusqu'à l'écran titre, puis pendant ses premières secondes.
## godot --path . res://tests/demarrage.tscn -- [seuil=40] [apres=8] [partie=chemin]

var main: Main
var limit := 40.0
var after := 8.0
var _last := 0
var _list := []
var _title := 0
var _t0 := 0
var _played := 0
var _in := 0


func _ready() -> void:
	process_priority = -100
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seuil="):
			limit = float(a.trim_prefix("seuil="))
		elif a.begins_with("apres="):
			after = float(a.trim_prefix("apres="))
	_t0 = Time.get_ticks_msec()
	_last = Time.get_ticks_usec()
	main = load("res://scenes/main.tscn").instantiate()
	print("SCENE %.0f ms" % ((Time.get_ticks_usec() - _last) / 1000.0))
	_last = Time.get_ticks_usec()
	add_child(main)


func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	var where := "titre" if main.mode == Main.Mode.TITRE else String(main.stage)
	if _played > 0:
		where = "entree en jeu" if _in == 0 else "en jeu"
	_list.append([where, ms])
	if main.mode == Main.Mode.TITRE and _title == 0:
		_title = Time.get_ticks_msec()
	if _title > 0 and _played == 0 and Time.get_ticks_msec() - _title > after * 1000.0:
		if Jeu.has_save:
			# « Solo » : l'île de l'accueil est déjà la bonne, on entre sans la reconstruire
			_played = Time.get_ticks_msec()
			(main.panel as Titre)._leave((main.panel as Titre).resume)
		else:
			_report()
	elif _played > 0:
		if main.mode == Main.Mode.JEU and _in == 0:
			_in = Time.get_ticks_msec()
		if _in > 0 and Time.get_ticks_msec() - _in > 5000 or Time.get_ticks_msec() - _played > 60000:
			_report()


func _report() -> void:
	set_process(false)
	var by := {}
	var order := []
	for f: Array in _list:
		if not by.has(f[0]):
			by[f[0]] = [0, 0.0, 0.0, 0]
			order.append(f[0])
		by[f[0]][0] += 1
		by[f[0]][1] += f[1]
		by[f[0]][2] = maxf(by[f[0]][2], f[1])
		by[f[0]][3] += 1 if f[1] > limit else 0
	for f: Array in _list:
		if f[1] > limit:
			print("    longue %5.0f ms  %s" % [f[1], f[0]])
	print("  accueil : %d appels, %d triangles" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	print("DEMARRAGE titre apres %.1f s" % ((_title - _t0) / 1000.0))
	for k: String in order:
		print("  %-28s %4d images %7.0f ms  la pire %5.0f ms  trop longues %d" % [k, by[k][0], by[k][1], by[k][2], by[k][3]])
	if _in > 0:
		var p := main.player.pos2()
		print("  en jeu apres %.1f s : tour %d, %.1f h, %d habitants, %d batiments, trajet jusqu'a la mairie %s, sans chemin %s" % [(_in - _played) / 1000.0, Clock.tour, Clock.hour, main.folk.all.size(), main.batiments.nodes.size(), main.walk.connected(p, main.batiments.threshold("mairie")), Voirie.lonely(main.world.data, Jeu.monde)])
	get_tree().quit()
