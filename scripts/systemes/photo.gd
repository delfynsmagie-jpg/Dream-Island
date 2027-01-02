class_name ModePhoto
extends Systeme
## Mode photo : la caméra se libère, le personnage prend la pose, les habitants proches sourient.

const POSES := [
	["idle", "Naturel", 0.0, true], ["wave", "Coucou", 0.45, false], ["happy", "Joie", 0.40, false], ["dance", "Danse", 0.30, true], ["clap", "Bravo", 0.35, true], ["surprise", "Oh !", 0.40, false],
	["think", "Pensif", 0.5, true], ["sit_ground", "Assis", 0.0, true], ["sleep", "Sieste", 0.0, true], ["show", "Regarde !", 0.55, false], ["give", "Tiens !", 0.5, false], ["flute", "Musique", 0.3, true],
]
const MOODS := [["neutre", "Calme"], ["content", "Content"], ["rieur", "Rieur"], ["surpris", "Surpris"], ["reveur", "Rêveur"], ["pensif", "Pensif"], ["gene", "Timide"], ["triste", "Triste"], ["fache", "Boudeur"], ["dort", "Endormi"]]
const FILTERS := ["Naturel", "Soleil", "Menthe", "Rêve", "Sépia", "Noir et blanc", "Vieux film"]
const FRAMES := ["Sans cadre", "Carte postale", "Étoiles", "Cinéma"]
const FRIENDS := 6.5                 ## les habitants plus proches que cela regardent l'objectif

var active := false
var ui: PhotoUI
var gaze := true                     ## le personnage regarde l'objectif
var pose := 0

var _saved := []
var _clock := false
var _t := 0.0


func open() -> void:
	if active or main.mode != Main.Mode.JEU or main._busy:
		return
	active = true
	main.mode = Main.Mode.MENU
	main.player.locked = true
	main.player.stop_path()
	main.hud.release_all()
	main.hud.set_visible_hud(false)
	main.news.hold = true
	Clock.running = false
	Son.play("ui_ouvrir", -4.0)
	var c := main.cam
	_saved = [c.yaw, c.pitch, c.dist, c.height_off]
	c.photo = true
	c.dist = minf(c.dist, 4.6)
	c.pitch = minf(c.pitch, 0.26)
	c.height_off = 0.72
	pose = 0
	gaze = true
	ui = PhotoUI.new()
	ui.photo = self
	main.layer.add_child(ui)
	_call_friends(true)


func close() -> void:
	if not active:
		return
	active = false
	if ui:
		ui.queue_free()
		ui = null
	var c := main.cam
	c.photo = false
	c.yaw = _saved[0] if c.indoor else c.yaw
	c.pitch = _saved[1]
	c.dist = _saved[2]
	c.height_off = _saved[3]
	main.player.avatar.stop_action()
	main.player.avatar.look_forward()
	main.player.avatar.set_expression("neutre")
	main.news.hold = false
	_call_friends(false)
	if main.mode == Main.Mode.MENU:
		main._start_controls()


func clear() -> void:
	close()


func set_pose(k: int) -> void:
	## Pose du personnage. Sur un véhicule, il garde les mains sur le guidon.
	if main.wheels.riding() or main.player.sitting:
		return
	pose = k
	var p: Array = POSES[k]
	var a := main.player.avatar
	if k == 0:
		a.stop_action()
		a.play_loop("idle")
	else:
		a.hold_pose(p[0], p[2])


func turn(sens: float) -> void:
	if not main.player.sitting:
		main.player.rotation.y += sens * PI / 8.0


func _process(delta: float) -> void:
	if not active:
		return
	var eye := main.cam.cam.global_position
	if gaze:
		main.player.avatar.look_toward(eye)
	else:
		main.player.avatar.look_forward()
	_t -= delta
	if _t <= 0.0:
		_t = 0.6
		_call_friends(true)


func _near() -> Array:
	var out := []
	for v: Villager in (main.folk.all.values() + ([main.folk.inside_who] if main.inside and main.folk.inside_who else [])).filter(func(x: Variant) -> bool: return is_instance_valid(x)):
		if v.visible and not v.is_sleeping() and v.pos2().distance_to(main.player.pos2()) < FRIENDS and not v in out:
			out.append(v)
	return out


func _call_friends(on: bool) -> void:
	## Les habitants proches se tournent vers l'objectif et sourient.
	var eye := main.cam.cam.global_position
	for v: Villager in _near():
		if on:
			v.rig.look_toward(eye)
			if v.rig.expression in ["neutre", "pensif"]:
				v.rig.set_expression("content", 3.0)
		else:
			v.rig.look_forward()


func shoot() -> String:
	## Prend la photo : les boutons s'effacent, le filtre et le cadre restent. Rend son nom, ou « ».
	if Album.full():
		return ""
	ui.bare(true)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := main.get_viewport().get_texture().get_image()
	ui.bare(false)
	Son.play("photo", -2.0)
	Settings.vibrate(25)
	var n := Album.add(im)
	if n != "":
		Jeu.stat("photos")
	return n
