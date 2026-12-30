class_name Accueil
extends Systeme
## Base des lieux à part : ceux qui y accueillent parlent, posent une question, et l'on répond.

var _speaker: HabitantRig


func _setup() -> void:
	main.box.line_finished.connect(func() -> void:
		if is_instance_valid(_speaker):
			_speaker.set_talking(false)
			_speaker.play_loop("idle", 0.3))


func place() -> LieuSpecial:
	return main.room as LieuSpecial if main.inside and main.room is LieuSpecial else null


func rig_of(id: String) -> HabitantRig:
	## Le personnage à qui l'on parle. Dehors (sur un quai…), le système dit lui-même où il se tient.
	var where := place()
	return where.hosts.get(id) as HabitantRig if where else null


func ask(id: String, lines: Array, options := [], expr := "content") -> int:
	## L'hôte dit ces phrases, l'une après l'autre ; les réponses viennent avec la dernière. Rend le numéro choisi, -1 s'il n'y en a pas.
	var where := place()
	var rig := rig_of(id)
	if rig == null or main.mode != Main.Mode.JEU and main.mode != Main.Mode.DIALOGUE:
		return -1
	var f: Dictionary = Db.hotes[id]
	main.mode = Main.Mode.DIALOGUE
	main.player.locked = true
	main.player.stop_path()
	Clock.running = false
	main.hud.set_visible_hud(false)
	main.pending = null
	var at := rig.global_position
	main.player.face_toward(at)
	var out := Vector3(sin(rig.rotation.y), 0, cos(rig.rotation.y))
	var side := Vector3(out.z, 0, -out.x) * (1.0 if at.x < Interieur.ORIGIN.x else -1.0)
	main.cam.set_shot(at + out * 2.75 + side * 1.15 + Vector3(0, 1.62, 0), at + out * 0.35 + side * 0.08 + Vector3(0, 0.86, 0), 36.0)
	main.box.open(f.nom, Color(f.couleur))
	rig.set_expression(expr)
	var pick := -1
	for k in lines.size():
		var t: String = lines[k]
		var last := k == lines.size() - 1
		main.box.say(t, options.map(func(o: String) -> Dictionary: return {"t": o}) if last else [])
		rig.play_loop("talk", 0.25)
		rig.set_talking(true)
		_speaker = rig
		Son.babble(f.voix, clampi(int(t.length() / 3.4), 3, 26))
		pick = await main.box.advanced
		if place() != where or not is_instance_valid(rig):
			break                        # le lieu s'est refermé pendant la conversation
	if is_instance_valid(rig):
		rig.set_talking(false)
		rig.play_loop("idle", 0.3)
		rig.set_expression("neutre")
	_speaker = null
	main.box.close()
	main.cam.clear_shot()
	if place() == where:
		main._start_controls()
	return pick
