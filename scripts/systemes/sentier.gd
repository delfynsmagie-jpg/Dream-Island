class_name Sentier
extends Systeme
## « Me guider » : des pas de lumière au sol, du joueur jusqu'à l'endroit de la quête suivie, et une étoile qui flotte au-dessus. On ne se
## perd plus. Le bouton est à côté du rappel de la quête ; le choix reste d'une fois sur l'autre.

const PAS_ := 1.05                   ## écart entre deux lumières
const LOIN := 17.0                   ## on n'éclaire que le bout de chemin devant soi
const N := 18
## une étape qui se fait avec un bouton de l'écran, et non quelque part : on montre lequel
const BOUTONS := {"poser": "construire", "parcelle": "construire", "meubler": "construire", "modeler": "construire", "pont": "construire", "planter_lumiere": "construire", "mur_dessin": "construire", "telephone": "telephone", "appel": "telephone",
	"photo": "telephone", "danser": "emote", "rouler": "vehicule", "balade": "vehicule", "manger": "jauges", "dessiner": "carnet", "talks": "", "photos": "telephone", "dessins": "carnet", "dessins_poses": "construire", "roule": "vehicule", "a_deux": "vehicule",
	"bouchees": "jauges", "fleurs_plantees": "construire"}

var target := Vector2.INF            ## où l'on va ; INF : rien à montrer
var far := 0.0                       ## distance qu'il reste, en suivant le chemin

var _led := {}                       ## un endroit choisi à la main (grand panneau, passeport) : {at, nom, icone, carte}. Il passe avant la quête

var _mm: MultiMeshInstance3D
var _star: Node3D
var _path := PackedVector2Array()
var _from := Vector2.INF
var _t := 0.0
var _k := 0.0


static func on() -> bool:
	return Settings.get_v("sentier")


func _setup() -> void:
	_mm = MultiMeshInstance3D.new()
	_mm.name = "PasDeLumiere"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _step_mesh()
	mm.instance_count = N
	mm.visible_instance_count = 0
	_mm.multimesh = mm
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 60, 800))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 2
	_mm.material_override = mat
	main.world.add_child(_mm)
	_star = Node3D.new()
	_star.name = "EtoileDeQuete"
	var m := MeshInstance3D.new()
	m.mesh = _star_mesh()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color("#ffd23f")
	ms.emission_enabled = true
	ms.emission = Color("#ffb21a")
	ms.emission_energy_multiplier = 0.55
	ms.roughness = 0.4
	m.material_override = ms
	_star.add_child(m)
	_star.visible = false
	main.world.add_child(_star)
	main.hud.guide_pressed.connect(toggle)


static func _step_mesh() -> ArrayMesh:
	## Un chevron bien rond, cerné d'orange : on voit d'un coup d'œil dans quel sens aller, sur l'herbe comme sur les pavés.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: Array in [[0.075, 0.0, Color(0.92, 0.42, 0.10, 0.85)], [0.0, 0.012, Color.WHITE]]:
		var g: float = layer[0]
		for s: float in [-1.0, 1.0]:
			var a := Vector3(0.0, layer[1], 0.27 + g)
			var b := Vector3(0.0, layer[1], 0.06 - g * 0.9)
			var c := Vector3(s * (0.27 + g * 0.8), layer[1], -0.02 + g * 0.55)
			var d := Vector3(s * (0.27 + g * 0.8), layer[1], -0.23 - g * 0.75)
			for v: Vector3 in [a, c, b, b, c, d]:
				st.set_normal(Vector3.UP)
				st.set_color(layer[2])
				st.add_vertex(v)
	return st.commit()


static func _star_mesh() -> ArrayMesh:
	## Une étoile bien dodue, à cinq branches.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var ring := []
	for k in 10:
		var r := 0.34 if k % 2 == 0 else 0.17
		var a := PI * 0.5 + k * TAU / 10.0
		ring.append(Vector3(cos(a) * r, sin(a) * r, 0.0))
	for s: float in [-1.0, 1.0]:
		for k in 10:
			var a: Vector3 = ring[k]
			var b: Vector3 = ring[(k + 1) % 10]
			for v: Vector3 in ([Vector3(0, 0, 0.13 * s), b, a] if s > 0.0 else [Vector3(0, 0, 0.13 * s), a, b]):
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func clear() -> void:
	_hide()
	_led = {}
	target = Vector2.INF


func lit() -> bool:
	## Les pas de lumière sont-ils allumés ? Ils le sont toujours quand on a demandé à aller quelque part.
	return on() or not _led.is_empty()


func lead(at: Vector2, name_: String, icon := "guide") -> void:
	## « Y aller » : le chemin mène à cet endroit, et non plus à la quête, jusqu'à ce que l'on y soit ou que l'on touche le bouton.
	_led = {"at": at, "nom": name_, "icone": icon, "carte": main.data.id()}
	_t = 1.0
	look()
	if main.inside:
		main.hud.toast("En sortant, suis les lumières : %s" % name_, Style.icon(icon), Style.MENTHE)
		return
	_walk()
	main.hud.toast("Suis les lumières : %s" % name_, Style.icon(icon), Style.MENTHE)


func led() -> String:
	return _led.get("nom", "")


func _follow() -> void:
	## L'endroit choisi : on y est, ou on a changé d'île.
	if _led.carte != main.data.id():
		_led = {}
		return
	var near := main.player.pos2().distance_to(_led.at) < 2.3
	if main.inside:
		if _led.get("pres", false):
			_led = {}                    # on est entré là où l'on voulait
		return
	_led["pres"] = main.player.pos2().distance_to(_led.at) < 5.0
	if near:
		main.hud.toast("Te voilà : %s" % _led.nom, Style.icon(_led.icone), Style.MENTHE)
		Son.play("borne_ok", -9.0)
		_led = {}


func _hide() -> void:
	_mm.multimesh.visible_instance_count = 0
	_star.visible = false
	_path.clear()


func toggle() -> void:
	if not _led.is_empty():
		_led = {}
		_hide()
		look()
		main.hud.toast("Le chemin est effacé", Style.icon("guide"), Style.NUIT)
		Son.play("tic", -8.0, 0.9)
		return
	var lost := target == Vector2.INF    # le chemin n'était pas à l'écran : le bouton le montre, il ne l'éteint pas
	_t = 0.0
	look()
	if target == Vector2.INF and not main.inside:
		explain()
		return
	Settings.set_v("sentier", not on() or lost)
	look()
	if on() and target == Vector2.INF:
		main.hud.toast(why(), Style.icon("guide"), Style.NUIT)
	Son.play("tic", -8.0, 1.2 if on() else 0.9)


func explain() -> void:
	## Cette quête ne se passe nulle part : on dit comment faire, et l'on montre le bouton à toucher.
	var id := quest()
	var step := id.get_slice(":", 1)
	Son.play("tic", -8.0, 1.2)
	if Guide.PAS.has(step) and Guide.PAS[step][3] == "etabli" and Quetes.bench(main) == Vector2.INF and Jeu.stored("etabli") > 0 and Jeu.own():
		# l'établi a été rangé : on dit où il est, et comment le ressortir
		main.news.push("Ton établi est dans ta réserve", Db.icon("etabli"), [[Style.icon("construire"), "Touche « Construire », puis pose-le où tu veux, dehors"]], Style.LAVANDE, 8.0)
		main.hud.point_at("construire")
		return
	if BOUTONS.get(step, "") != "" and main.hud.point_at(BOUTONS[step]):
		var q := Quetes.info(id)
		main.news.push(q.nom, q.tex, [[null, Guide.PAS[step][1] if Guide.PAS.has(step) else q.desc]], Style.LAVANDE, 8.0)
	else:
		main.open_quests("faire", id)


func quest() -> String:
	## La quête que l'on suit à l'écran, là où l'on est.
	if main.data.id() == Nuages.ID and Nuages.quest_here() != "":
		return Nuages.quest_here()
	if main.data.town() and Quetes.in_town_one() != "":
		return Quetes.in_town_one()
	if Cimes.quest_here() != "":
		return Cimes.quest_here()
	return Quetes.main_one()


func why() -> String:
	## Pourquoi rien ne s'allume : cette quête se fait partout, ou ailleurs.
	if main.inside:
		return "Sors d'abord : le chemin commence dehors"
	return "Cette quête se fait n'importe où : lis-la en touchant le rappel"


func find() -> Vector2:
	## L'endroit à montrer pour la quête suivie ; INF s'il n'y en a pas.
	if not _led.is_empty() and not main.inside:
		return _led.at
	if main.inside or not Jeu.state.started or Jeu.guest() and not Jeu.partner():
		return Vector2.INF
	var id := quest()
	if id == "":
		return Vector2.INF
	var p := Quetes.place(id, main)
	if p != Vector2.INF:
		return p
	if id.begins_with("mission:"):
		return _missing(id.get_slice(":", 1))
	return Vector2.INF


func _missing(id: String) -> Vector2:
	## Ce qu'un habitant attend encore : l'arbre qui en porte, le rocher, l'étal du magasin… le plus proche.
	for b: Dictionary in Quetes.mission_needs(id):
		if int(b.a) >= int(b.n):
			continue
		var it: String = b.get("id", "")
		var kinds := {"bois": "arbre", "caillou": "rocher", "minerai": "rocher", "argile": "rocher", "fibre": "buisson", "branche": "objet"}
		if kinds.has(it):
			var i := main.inter.nearest(main.player.global_position, kinds[it])
			if i != null:
				return Vector2(i.pos.x, i.pos.z)
	return Vector2.INF


func look() -> void:
	if not _led.is_empty():
		_follow()
	target = find()
	main.hud.show_guide(target != Vector2.INF, lit(), far, not main.inside and quest() != "" and (not Jeu.guest() or Jeu.partner()), led())


func tick(delta: float) -> void:
	_t -= delta
	_k = fposmod(_k + delta * 1.5, 1.0)
	if main.mode != Main.Mode.JEU or main.at_play():
		_hide()
		main.hud.show_guide(false, on(), 0.0)
		return
	if _t <= 0.0:
		_t = 1.0 if _led.is_empty() else 0.25
		look()
		if lit() and target != Vector2.INF:
			_walk()
	if not lit() or target == Vector2.INF:
		if _star.visible or _mm.multimesh.visible_instance_count > 0:
			_hide()
		return
	if _from.distance_to(main.player.pos2()) > 1.6:
		_walk()
	_draw(delta)


func _walk() -> void:
	_from = main.player.pos2()
	_path = main.walk.find_path(_from, target)
	far = 0.0
	var last := _from
	for p in _path:
		far += last.distance_to(p)
		last = p
	far += last.distance_to(target)
	main.hud.show_guide(true, true, far, false, led())


func _draw(_delta: float) -> void:
	var mm := _mm.multimesh
	var here := main.player.pos2()
	var n := 0
	if far > 3.0:
		# on repart du joueur : les lumières glissent vers le but, une vague de clarté les parcourt
		var pts := PackedVector2Array([here])
		if _path.is_empty():
			pts.append(here + (target - here).limit_length(6.0))      # de l'eau entre nous : au moins la direction
		else:
			pts.append_array(_path)
		var at := 1.1 + _k * PAS_
		var done := 0.0
		for i in range(1, pts.size()):
			var a := pts[i - 1]
			var b := pts[i]
			var d := a.distance_to(b)
			if d < 0.01:
				continue
			var dir := (b - a) / d
			while at <= done + d and n < N and at < LOIN:
				var p := a + dir * (at - done)
				var y := maxf(main.walk.height(p.x, p.y), main.walk.water_y(p.x, p.y) if main.walk.depth(p.x, p.y) > 0.05 else -100.0) + 0.15
				var u := clampf((at - 1.1) / (LOIN - 1.1), 0.0, 1.0)
				var s := 1.0 + 0.16 * sin((at - _k * 2.0) * 1.3)
				mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)).scaled(Vector3.ONE * s), Vector3(p.x, y, p.y)))
				mm.set_instance_color(n, Color(1.0, 0.80, 0.24, 0.95 * minf(1.0, (at - 1.1) * 1.2 + 0.15) * (1.0 - u * u)))
				n += 1
				at += PAS_
			done += d
			if at >= LOIN or n >= N:
				break
	mm.visible_instance_count = n
	_star.visible = here.distance_to(target) < 46.0
	if _star.visible:
		var t := Time.get_ticks_msec() * 0.001
		_star.position = Vector3(target.x, main.walk.height(target.x, target.y) + 2.65 + sin(t * 2.4) * 0.14, target.y)
		_star.rotation.y = t * 1.3
