extends Node3D
## Essai pour navigateur (index.html?essai=palier=1) : ouvre le jeu morceau par morceau et le raconte. Quand l'image tombe en panne
## sur un téléphone, la dernière ligne du journal dit à quel moment.

var _t0 := 0


func _ready() -> void:
	Porte.web_off = true
	_t0 = Time.get_ticks_msec()
	_say("moteur seul : %s, %s, fenêtre %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), DisplayServer.window_get_size()])
	await _breathe(40)
	_say("quarante images sans rien")
	var cam := Camera3D.new()
	cam.position = Vector3(0, 7, 12)
	cam.rotation.x = -0.45
	add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.4, 0)
	add_child(sun)
	var cube := MeshInstance3D.new()
	cube.mesh = BoxMesh.new()
	add_child(cube)
	await _breathe(40)
	_say("un cube")
	sun.shadow_enabled = true
	await _breathe(20)
	_say("son ombre")
	var files := Modeles.needed(Jeu.monde)
	for f: String in files:
		Modeles.all(f)
		await _breathe(2)
		_say("ouvert : %s" % f)
	cube.queue_free()
	for f: String in files:
		var shown := []
		var d := Modeles.all(f)
		for n: String in d:
			var m := MeshInstance3D.new()
			m.mesh = d[n]
			m.position = Vector3((shown.size() % 9 - 4) * 1.6, 0, -float(shown.size() / 9) * 1.6)
			add_child(m)
			shown.append(m)
		await _breathe(4)
		_say("montré : %s (%d)" % [f, shown.size()])
		for m: Node in shown:
			m.queue_free()
	await _breathe(10)
	_say("PALIERS_FINIS")


func _say(t: String) -> void:
	print("[palier] %5.1f s  %s, %d Mo" % [(Time.get_ticks_msec() - _t0) / 1000.0, t, OS.get_static_memory_usage() / 1048576])


func _breathe(n: int) -> void:
	for k in n:
		await get_tree().process_frame
