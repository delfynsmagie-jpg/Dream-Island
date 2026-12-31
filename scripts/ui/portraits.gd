class_name Portraits
extends RefCounted
## Le vrai portrait d'un compagnon, avec ses couleurs à lui : une petite photo prise une seule fois, puis gardée.

const SIDE := 256
const KEPT := 10                     ## photos gardées ; la plus ancienne laisse sa place

static var _shots := {}              ## « espèce:pelage:ventre:collier » -> SubViewport


static func of(p: Dictionary) -> Texture2D:
	var key := "%s:%d:%d:%d:%s" % [Compagnons.kind_of(p), int(p.get("p", 0)), int(p.get("v", 0)), int(p.get("c", 0)), "+".join(Compagnons.wears(p))]
	var shot: SubViewport = _shots.get(key)
	if shot == null:
		shot = _take(p)
		if _shots.size() >= KEPT:
			var old: String = _shots.keys()[0]
			_shots[old].queue_free()
			_shots.erase(old)
	else:
		_shots.erase(key)            # la plus récente passe à la fin
	_shots[key] = shot
	return shot.get_texture()


static func _take(p: Dictionary) -> SubViewport:
	var vp := SubViewport.new()
	vp.name = "Portrait"
	vp.size = Vector2i.ONE * SIDE
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var beast := Bete.make(Compagnons.kind_of(p), Compagnons.colors_of(p), 1.0)
	vp.add_child(beast)
	Atifer.dress(beast, Compagnons.wears(p))
	beast.rotation_degrees.y = 32.0
	beast.set_process(false)
	beast.settle()
	if beast.magic:
		beast.magic.visible = false      # une lumière qui s'ajoute n'a pas de contour : sur un fond vide, elle ferait des carrés noirs
	# même cadrage que les vignettes du jeu
	var h := beast.height()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(h, float(beast.infos.long)) * 1.22
	vp.add_child(cam)
	var at := Vector3(0, h * 0.5, 0)
	if beast.infos.has("nage") and Compagnons.fiche(p.e).has("galerie"):
		at.y = float(beast.infos.hb) - (0.07 if p.e == "meduse" else 0.0)
		cam.size = maxf(float(beast.infos.long) * 1.12, 0.52 if p.e == "meduse" else 0.44)
	cam.look_at_from_position(at + Vector3(0, 0.26, 1).normalized() * 3.0, at)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e4e6ff")
	env.environment.ambient_light_energy = 0.86
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 1.2
	sun.rotation_degrees = Vector3(-38, 34, 0)
	vp.add_child(sun)
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(vp)
	_again(vp)
	return vp


static func _again(vp: SubViewport) -> void:
	## Une seconde photo, un instant plus tard : la toute première peut être prise avant que la bête ait fini de prendre la pose.
	for k in 5:
		await (Engine.get_main_loop() as SceneTree).process_frame
	if is_instance_valid(vp):
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
