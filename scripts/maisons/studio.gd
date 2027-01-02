class_name StudioPhoto
extends JeuMaison
## Le studio de Zoom : un décor, des poses, et souriez ! On bouge devant la toile, chacun choisit sa pose et son humeur, et n'importe qui
## lance le compte à rebours. Chaque téléphone prend alors sa propre photo, et la range dans son album.

const DECORS := [["plage", "La plage"], ["mer", "Sous la mer"], ["foret", "La forêt"], ["chateau", "Le château"], ["espace", "L'espace"], ["nuages", "Les nuages"], ["neige", "La neige"], ["fete", "La fête"]]
const COMPTE := 3.3
const ECLAIR := 1.7
const OUTILS := [["decor", "scene", "Décor"], ["pose", "danse", "Pose"], ["humeur", "visage", "Humeur"], ["filtre", "palette", "Couleurs"], ["cadre", "cadre", "Cadre"]]
const ZONE := Rect2(-2.2, -5.95, 4.4, 1.35)          ## devant la toile, là où la photo nous voit

var decor := 0
var poses := {}                      ## clé -> sa pose
var moods := {}
var filter := 0
var frame := 1
var shots: Array = []                ## les photos prises pendant cette séance
var tab := ""

var _cloth: MeshInstance3D
var _tint: ColorRect
var _deco: Control
var _flash: ColorRect
var _tools: HBoxContainer
var _strip: PanelContainer
var _row: HBoxContainer
var _scroll: ScrollContainer
var _shoot: Bouton
var _bare := false
var _beat := 0
var _snapped := false


func _prepare(d: Dictionary) -> void:
	full = maxi(crew.size(), int(Defis.JEUX[recess_kind(d)].monde))
	limit = 36000.0
	word_y = 150.0
	unit = "photo"
	_fill(d, _spot)
	for key: String in keys():
		poses[key] = 0
		moods[key] = 1
	for k in pals.size():
		_restyle("b%d" % k)
	_tint = ColorRect.new()
	_tint.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_tint.mouse_filter = MOUSE_FILTER_IGNORE
	_tint.visible = false
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/photo.gdshader")
	_tint.material = m
	add_child(_tint)
	_deco = Control.new()
	_deco.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_deco.mouse_filter = MOUSE_FILTER_IGNORE
	_deco.draw.connect(func() -> void: PhotoUI.paint_frame(_deco, frame, "Belle-Étoile", Saison.label()))
	add_child(_deco)
	add_pad("Glisse pour te placer")
	_build_ui()
	_hang(0)
	place.joy = 0.2


func recess_kind(d: Dictionary) -> String:
	var k := Protocole.text(d.get("k"), 12)
	return k if Defis.JEUX.has(k) else "photo"


func _spot(k: int) -> Vector2:
	## Deux rangs, en quinconce : le premier arrivé au milieu, les suivants de part et d'autre, les derniers derrière.
	var n := mini(6, full)
	var j := k % 6
	var side := ceili(j * 0.5) * (1 if j % 2 == 1 else -1)
	return Vector2(side * minf(0.84, 4.1 / maxf(1.0, n)) - (0.35 if n % 2 == 0 else 0.0) + (0.38 if k >= 6 else 0.0), -4.95 if k < 6 else -5.65)


func start_at() -> Array:
	return [place.to_world(_spot(maxi(0, seat_of(my_key())))), Vector2(0, 1)]


func go() -> void:
	super()
	if boss:
		order("pose")


func may_go_on() -> bool:
	return true


func keeps() -> bool:
	return not shots.is_empty()


func quit_text() -> String:
	return "On range l'appareil ? Tu n'as pas encore fait de photo." if shots.is_empty() else ("Ta photo est dans ton album." if shots.size() == 1 else "Tes %d photos sont dans ton album." % shots.size())


# --- les commandes -------------------------------------------------------------------------------------------------------------------------------

func _build_ui() -> void:
	_tools = HBoxContainer.new()
	_tools.name = "Outils"
	_tools.add_theme_constant_override("separation", 12)
	add_child(_tools)
	for t_: Array in OUTILS:
		var b := Bouton.disc(t_[1], 78.0, Style.CREME, Style.NUIT)
		b.name = t_[0]
		b.pressed.connect(func() -> void: show_tab("" if tab == t_[0] else t_[0]))
		_tools.add_child(b)
	_shoot = Bouton.disc("camera", 132.0, Style.CORAIL, Color.WHITE)
	_shoot.name = "Photo"
	_shoot.pressed.connect(_press)
	add_child(_shoot)
	_strip = PanelContainer.new()
	_strip.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.95), 30, 10, 8))
	_strip.visible = false
	add_child(_strip)
	_scroll = ScrollContainer.new()
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	_strip.add_child(_scroll)
	_row = HBoxContainer.new()
	_row.name = "Choix"
	_row.add_theme_constant_override("separation", 8)
	_scroll.add_child(_row)
	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_flash)


func _list(what: String) -> Array:
	match what:
		"decor":
			return DECORS.map(func(x: Array) -> String: return x[1])
		"pose":
			return ModePhoto.POSES.map(func(x: Array) -> String: return x[1])
		"humeur":
			return ModePhoto.MOODS.map(func(x: Array) -> String: return x[1])
		"filtre":
			return ModePhoto.FILTERS
		"cadre":
			return ModePhoto.FRAMES
	return []


func _now(what: String) -> int:
	return {"decor": decor, "pose": poses.get(my_key(), 0), "humeur": moods.get(my_key(), 1), "filtre": filter, "cadre": frame}.get(what, 0)


func show_tab(what: String) -> void:
	tab = what
	for b: Bouton in _tools.get_children():
		b.color = Style.LAVANDE if b.name == what else Style.CREME
		b.ink = Color.WHITE if b.name == what else Style.NUIT
		b.queue_redraw()
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_strip.visible = what != ""
	var names := _list(what)
	for k in names.size():
		var b := Bouton.pill(names[k], Style.SABLE, "", 24)
		b.custom_minimum_size = Vector2(b._fit().x - 22.0, 66)
		b.pressed.connect(func() -> void: _choose(what, k))
		_row.add_child(b)
	_mark()


func _mark() -> void:
	var l := _row.get_children()
	for k in l.size():
		l[k].color = Style.LAVANDE if k == _now(tab) else Style.SABLE
		l[k].ink = Color.WHITE if k == _now(tab) else Style.NUIT
		l[k].queue_redraw()


func _choose(what: String, k: int) -> void:
	match what:
		"decor":
			act({"a": "decor", "i": k})
		"pose":
			act({"a": "pose", "i": k})
		"humeur":
			act({"a": "humeur", "i": k})
		"filtre":
			filter = k
			_tint.visible = k > 0
			(_tint.material as ShaderMaterial).set_shader_parameter("mode", k)
		"cadre":
			frame = k
			_deco.queue_redraw()
	_mark()


func _press() -> void:
	## N'importe qui peut lancer le compte à rebours.
	if not running or held or step_ != "pose":
		return
	if Album.full():
		Son.play("refus", -6.0)
		say("Ton album est plein : fais d'abord un peu de place", 2.4, Color("#ffb0a0"))
		return
	act({"a": "photo"})


# --- ce que font les autres --------------------------------------------------------------------------------------------------------------------------

func _did(key: String, d: Dictionary) -> void:
	match Protocole.text(d.get("a"), 8):
		"decor":
			_hang(Protocole.num(d.get("i"), 0, DECORS.size() - 1))
			if key != my_key():
				say("%s change le décor : %s" % [name_key(key), DECORS[decor][1].to_lower()], 1.8)
		"pose":
			poses[key] = Protocole.num(d.get("i"), 0, ModePhoto.POSES.size() - 1)
			_strike(key)
		"humeur":
			moods[key] = Protocole.num(d.get("i"), 0, ModePhoto.MOODS.size() - 1)
			_strike(key)
		"photo":
			if boss and step_ == "pose":
				order("compte", {"d": decor})


func _hang(k: int) -> void:
	## Change la toile de fond.
	decor = k
	if is_instance_valid(_cloth):
		marks.erase(_cloth)
		_cloth.queue_free()
		Son.play("toile", -6.0)
	var f: Array = place.info.fond
	_cloth = put("fond_" + String(DECORS[k][0]), Vector3(f[0], f[1], f[2]), 0.0, {}, false)
	if tab == "decor":
		_mark()


func rig_of(key: String) -> CharacterRig:
	if key == my_key():
		return main.player.avatar
	var c := bot(key)
	if c:
		return c.rig
	var a := friend(int(key))
	return a.avatar if a else null


func _strike(key: String) -> void:
	## Il prend sa pose, et son air.
	var r := rig_of(key)
	if r == null:
		return
	var p: Array = ModePhoto.POSES[int(poses.get(key, 0))]
	if int(poses.get(key, 0)) == 0:
		r.stop_action()
	else:
		r.hold_pose(p[0], p[2])
	r.set_expression(ModePhoto.MOODS[int(moods.get(key, 1))][0], 9999.0)


func _restyle(key: String) -> void:
	## Un habitant choisit lui-même sa pose.
	poses[key] = [0, 1, 2, 4, 5, 9][randi() % 6]
	moods[key] = [1, 2, 2, 3, 1][randi() % 5]


func _begin_step(n: String, d: Dictionary) -> void:
	match n:
		"pose":
			_bare = false
			_snapped = false
			for k in pals.size():
				_strike("b%d" % k)
		"compte":
			_beat = 4
			_hang_if(Protocole.num(d.get("d"), 0, DECORS.size() - 1))
			show_tab("")
			main.player.stop_path()
			for key: String in keys():
				_strike(key)
		"flash":
			_snap()


func _hang_if(k: int) -> void:
	if k != decor:
		_hang(k)


func _turn(delta: float) -> void:
	# on bouge : la pose s'oublie, puis elle revient quand on s'arrête
	var v := drive()
	if step_ == "pose" and v.length() > 0.1 and int(poses[my_key()]) != 0:
		main.player.avatar.stop_action()
		_told["bouge"] = true
	elif _told.get("bouge", false) and v.length() <= 0.1 and main.player.speed < 0.05:
		_told.erase("bouge")
		_strike(my_key())
	_face_all(delta)
	match step_:
		"compte":
			var n := ceili(COMPTE - 0.3 - step_t)
			if n != _beat and n >= 1:
				_beat = n
				say(str(n), 0.85, Color("#ffe08a"))
				Son.play("tic", -3.0, 1.0 + 0.1 * (3 - n))
			elif n < 1 and _beat > 0:
				_beat = 0
				say("Souriez !", 0.5, Color("#ffe08a"))
			if boss and step_t >= COMPTE:
				order("flash")
		"flash":
			if boss and step_t >= ECLAIR:
				for k in pals.size():
					_restyle("b%d" % k)
				order("pose")
	if boss:
		for c in pals:
			c.step(delta)
		_spread(delta)
	else:
		for c in pals:
			c.follow(c.job.get("p", c.at), delta)


func _face_all(_delta: float) -> void:
	## Tout le monde regarde l'objectif, sauf celui qui marche.
	var eye := main.get_viewport().get_camera_3d().global_position
	for key: String in keys():
		var b := body(key)
		var r := rig_of(key)
		if b == null or r == null:
			continue
		if key == my_key() and drive().length() > 0.1:
			r.look_forward()
			continue
		if key == my_key() or key.begins_with("b"):
			var to := Vector2(eye.x - b.global_position.x, eye.z - b.global_position.z)
			b.rotation.y = lerp_angle(b.rotation.y, atan2(to.x, to.y), 0.16)
			var f := Vector2(sin(b.rotation.y), cos(b.rotation.y))
			if key == my_key():
				main.player.dir = f
			else:
				bot(key).face = f
		r.look_toward(eye)


func drive() -> Vector2:
	## On reste devant la toile.
	var v := super()
	if step_ == "compte" or step_ == "flash":
		return Vector2.ZERO
	var q := me_at() + v * 0.42          # il lui faut un petit élan pour s'arrêter
	if q.x <= ZONE.position.x and v.x < 0.0 or q.x >= ZONE.end.x and v.x > 0.0:
		v.x = 0.0
	if q.y <= ZONE.position.y and v.y < 0.0 or q.y >= ZONE.end.y and v.y > 0.0:
		v.y = 0.0
	return v


# --- la photo --------------------------------------------------------------------------------------------------------------------------------------------

func _snap() -> void:
	## Tout s'efface, sauf les couleurs et le cadre : l'écran devient la photo.
	if _snapped:
		return
	_snapped = true
	_bare = true
	_word_t = 0.0
	_layout_ui()
	queue_redraw()
	for k in 2:
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var im := main.get_viewport().get_texture().get_image()
	_bare = false
	Son.play("photo", -2.0)
	Son.play("flash", -8.0)
	Settings.vibrate(25)
	_flash.color.a = 0.95
	create_tween().tween_property(_flash, "color:a", 0.0, 0.5)
	var n := Album.add(im) if im != null and not im.is_empty() and not Album.full() else ""
	if n == "":
		say("La photo n'a pas pu être gardée", 2.0, Color("#ffb0a0"))
		return
	shots.append(n)
	Cadres.store()["derniere"] = n
	Jeu.stat("photos")
	Jeu.stat("photos_studio")
	place.joy = 1.0
	_fly(Album.texture(n, true))


func _fly(tex: Texture2D) -> void:
	## La photo toute fraîche se montre, puis file dans l'album.
	if tex == null:
		return
	var p := Control.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.size = Vector2(460, 460.0 * tex.get_height() / tex.get_width()) + Vector2(26, 26)
	p.pivot_offset = p.size * 0.5
	p.position = (size - p.size) * 0.5
	p.draw.connect(func() -> void:
		p.draw_style_box(Style.box(Color.WHITE, 14, 0, 12), Rect2(Vector2.ZERO, p.size))
		p.draw_texture_rect(tex, Rect2(Vector2(13, 13), p.size - Vector2(26, 26)), false))
	add_child(p)
	p.rotation = -0.05
	var tw := create_tween()
	tw.tween_property(p, "scale", Vector2.ONE, 0.2).from(Vector2.ONE * 1.3)
	tw.tween_interval(1.0)
	tw.tween_property(p, "position", Vector2(size.x - 200.0, -p.size.y), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(p, "scale", Vector2.ONE * 0.1, 0.4)
	tw.tween_callback(p.queue_free)
	tw.tween_callback(func() -> void: say("Dans ton album !", 1.4, Color("#ffe08a")))


# --- l'écran --------------------------------------------------------------------------------------------------------------------------------------------------

func camera(delta: float) -> Array:
	# assez près pour que la toile remplisse l'image, quelle que soit la forme de l'écran
	var wide := size.x / maxf(1.0, size.y)
	var far := 6.1
	var fov := clampf(rad_to_deg(2.0 * atan(3.12 / (far * maxf(1.0, wide)))), 20.0, 42.0)
	return glide(Vector3(0, 1.30, -6.39 + far), Vector3(0, 1.00, -6.39), fov, delta, 5.0)


func tune() -> String:
	return "boutique"


func finish_scene(res: Dictionary) -> void:
	_bare = true
	_layout_ui()
	_deco.visible = false
	_tint.visible = false
	main.player.avatar.stop_action()
	super(res)


func _process(delta: float) -> void:
	super(delta)
	_layout_ui()


func cross_on() -> bool:
	return running and not _bare and step_ != "flash"


func _layout_ui() -> void:
	if not is_instance_valid(_tools):
		return
	var m := Style.safe_margins(self)
	var on := running and not _bare and step_ != "flash"
	_tools.visible = on and step_ == "pose"
	_shoot.visible = on and step_ == "pose"
	_strip.visible = on and tab != "" and step_ == "pose"
	pad.visible = on and step_ == "pose"
	_deco.visible = running and (step_ == "flash" or step_ == "compte" or tab == "cadre")
	_tools.reset_size()
	_tools.position = Vector2((size.x - _tools.size.x) * 0.5, size.y - m.w - 90.0)
	_shoot.position = Vector2(size.x - m.z - 158.0, size.y - m.w - 176.0)
	_shoot.size = _shoot.custom_minimum_size
	if _strip.visible:
		_scroll.custom_minimum_size = Vector2(minf(_row.get_combined_minimum_size().x, size.x - 420.0 - m.x - m.z), 66)
		_strip.reset_size()
		_strip.position = Vector2((size.x - _strip.size.x) * 0.5, _tools.position.y - _strip.size.y - 12.0)


func _tags() -> void:
	if step_ == "pose" and not _bare:
		_names(1.62)


func _paint() -> void:
	if _bare or step_ == "flash":
		return
	if step_ == "pose":
		_say_plate(("%s veut une photo avec toi !" % name_key("b0") if pals.size() == 1 else "En place, et prenez la pose !") if shots.is_empty() else ("Une photo dans ton album" if shots.size() == 1 else "%d photos dans ton album" % shots.size()), 560.0)


func result() -> Dictionary:
	var l := [["cadre", "Une photo rangée dans ton album" if shots.size() == 1 else "%d photos rangées dans ton album" % shots.size()], ["camera", "Zoom peut aussi l'encadrer, pour l'accrocher chez toi"]]
	if crew.size() > 1:
		l.append(["amis", "Chacun a gardé la sienne"])
	return {"etoiles": 3, "part": 1.0, "mot": "Souriez, c'est dans la boîte !", "lignes": l, "gagne": true, "points": 0}


func cheers(_c: Copain, _res: Dictionary) -> bool:
	return true
