class_name Monture
extends Node3D
## Un véhicule et sa posture : modèle, roues qui tournent, pédales, inclinaison dans les virages.
## Le même nœud sert au joueur et à ses amis en multijoueur.

const LEAN_MAX := 0.34

static var _taught := false

var avatar: CharacterRig
var _size := Vector3.ONE               ## taille du pilote : chaque habitant a la sienne
var id := ""
var spec := {}
var speed := 0.0
var turning := 0.0                   ## vitesse de rotation, en radians par seconde : positive quand on tourne à droite
var pushing := false                 ## le joueur accélère

var air := -1.0                      ## en plein saut : de 0 à 1 ; sinon -1
var busy := false                    ## à bord, il s'est levé pour pêcher : le bateau tangue, mais ne lui dicte plus sa posture

var bank := 0.0                      ## en l'air : penché dans le virage…
var nose := 0.0                      ## … et le nez levé (voir Vol)
var power := 1.0                     ## régime de l'hélice
var stunt: Array = []                ## une figure en l'air, à moto ou au skatepark : [« salto », « vrille » ou « retourne », où l'on en est (0 à 1), le sens]
var plane := Basis.IDENTITY          ## la pente sous les roues : une rampe du skatepark (voir Skatepark)
var wheelie := 0.0                   ## à moto, la roue avant voudrait se lever
var _up := 0.0
var auto := false                    ## l'appareil d'un ami : ces angles se devinent de sa route
var _high := 0.0
var _spins: Array = []               ## hélices et rotors : [nom, pièce]

var guest: Node3D                    ## celui que l'on emmène : son nœud…
var guest_rig: CharacterRig          ## … et son personnage
var _extra: MeshInstance3D           ## le siège que l'on ne monte que pour lui

var beast: Bete                       ## le poney ou le dragon : pas de roues, des pattes
var coat: Array = []                 ## sa robe, quand ce n'est pas celle de la fiche : [pelage, ventre, collier]
var _fly := 0.0                      ## le dragon : 0 au sol, 1 en vol

var _wheels: Array[MeshInstance3D] = []
var _crank: MeshInstance3D
var _crank2: MeshInstance3D          ## le tandem a deux pédaliers
var _boots: Array[Node3D] = []
var _spin := 0.0
var _lean := 0.0
var _beat := 0.0
var _t := 0.0
var _wake: MeshInstance3D            ## le sillage du bateau
var _foam := 0.0


static func teach(a: CharacterRig) -> void:
	## Ajoute les postures de conduite aux animations de l'avatar (une seule fois : la bibliothèque est partagée).
	var lib := a.anim.get_animation_library("")
	if _taught and lib.has_animation("volant"):
		return
	var inst: Node = load("res://assets/models/conduite.glb").instantiate()
	var from: AnimationLibrary = (inst.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library("")
	for n in from.get_animation_list():
		if not lib.has_animation(n):
			lib.add_animation(n, from.get_animation(n))
	inst.free()
	_taught = true


func ride(k: String, color := 0) -> void:
	get_off()
	id = k
	spec = Db.vehicules[k]
	teach(avatar)
	_size = avatar.scale
	var c: Array = spec["var"][posmod(color, spec["var"].size())]
	var mat := Modeles.objet({"teinte_a": Color(c[0]), "teinte_b": Color(c[1]), "teinte_c": Color(c[2]), "lueur_jour": 0.35})
	if spec.has("bete"):
		_saddle_up(color, c)
	elif k == "roller":
		if avatar is Avatar:
			(avatar as Avatar).show_shoes(false)
		for bone: String in ["LeftFoot", "RightFoot"]:
			var at := BoneAttachment3D.new()
			avatar.skeleton.add_child(at)
			at.bone_name = bone
			var rest: Vector3 = avatar.skeleton.get_bone_global_rest(avatar.skeleton.find_bone(bone)).origin
			at.add_child(_piece("roller", mat, Vector3(0, -rest.y - float(spec.h), 0)))
			_boots.append(at)
	else:
		add_child(_piece(k, mat))
		for w: Array in spec.roues:
			var r := _piece(k + "_roue", mat, Vector3(w[2] if w.size() > 2 else 0.0, w[0], w[1]))      # une voiture a ses quatre roues
			_wheels.append(r)
			add_child(r)
		for p: Array in spec.get("pieces", []):
			var r := _piece(p[0], mat, Vector3(p[1], p[2], p[3]))
			_spins.append([p[0], r])
			add_child(r)
		if spec.has("pedalier"):
			_crank = _piece(k + "_pedalier", mat, Vector3(0, spec.pedalier[0], spec.pedalier[1]))
			add_child(_crank)
		if spec.has("pedalier2"):
			_crank2 = _piece(k + "_pedalier", mat, Vector3(0, spec.pedalier2[0], spec.pedalier2[1]))
			add_child(_crank2)
	set_meta("mat", mat)
	_lean = 0.0
	_up = 0.0
	wheelie = 0.0
	stunt = []
	plane = Basis.IDENTITY
	busy = false
	if k == "bateau":
		add_child(_piece("cale", Modeles.masque_eau()))
		_trail()
	_pose(0.0)


func _saddle_up(color: int, c: Array) -> void:
	## Une monture vivante. Un ami peut avoir la sienne : sa robe arrive avec son allure (voir coat).
	var kinds: Array = spec.bete
	beast = Bete.make(kinds[posmod(color, kinds.size())], coat if coat.size() == 3 else c, float(spec.echelle))
	add_child(beast)
	beast.position.z = float(spec.get("avance", 0.0))
	_fly = 0.0


static func alive(k: String) -> bool:
	return k != "" and Db.vehicules[k].has("bete")


static func two(k: String) -> bool:
	## Peut-on y monter à deux ?
	return k != "" and Db.vehicules[k].has("place2")


func carry(n: Node3D, rig: CharacterRig) -> void:
	## Quelqu'un monte derrière. Tant qu'il y est, c'est le véhicule qui tient sa place.
	if guest == n:
		return
	drop()
	guest = n
	guest_rig = rig
	teach(rig)
	if id == "voiture":
		_extra = _piece("voiture_place2", get_meta("mat"))
		add_child(_extra)
	_pose(_lean)


func drop() -> void:
	guest = null
	guest_rig = null
	if is_instance_valid(_extra):
		_extra.queue_free()
	_extra = null


func _trail() -> void:
	## L'écume derrière le bateau. Elle reste à plat sur l'eau, même quand la coque se balance ; la nuit, le plancton l'allume.
	_wake = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4.4, 7.6)
	_wake.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sillage.gdshader")
	m.set_shader_parameter("vagues", preload("res://assets/textures/eau_vagues.png"))
	m.set_shader_parameter("force", 0.0)
	_wake.material_override = m
	_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake.top_level = true
	add_child(_wake)


func _piece(n: String, mat: Material, p := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh(String(spec.get("fichier", "vehicules")), n)
	mi.material_override = mat
	mi.position = p
	mi.layers = 1 | 4
	return mi


func get_off() -> void:
	if id == "":
		return
	id = ""
	for c in get_children():
		c.queue_free()
	for b in _boots:
		b.queue_free()
	_boots.clear()
	_wheels.clear()
	_spins.clear()
	_crank = null
	_crank2 = null
	_wake = null
	beast = null
	drop()
	if avatar is Avatar:
		(avatar as Avatar).show_shoes(true)
	avatar.transform = Transform3D(Basis.from_scale(_size), Vector3.ZERO)
	transform = Transform3D.IDENTITY
	avatar.play_loop("idle", 0.2)


func roll(delta: float) -> void:
	## À chaque image, une fois la vitesse connue.
	if id == "":
		return
	_spin += speed * delta / maxf(float(spec.get("rayon", 0.03)), 0.02)
	for w in _wheels:
		w.rotation.x = _spin
		if id == "voiture" and w.position.z > 0.0:
			w.rotation.y = lerpf(w.rotation.y, clampf(-turning * 0.16, -0.45, 0.45), 1.0 - exp(-delta * 10.0))      # les roues avant tournent
	for s: Array in _spins:
		var turn := delta * (9.0 + 26.0 * power)
		match s[0]:
			"helice":
				s[1].rotation.z += turn
			"rotor":
				s[1].rotation.y += turn * 0.62
			_:
				s[1].rotation.x += turn
	if spec.get("air", false) and auto:
		var y := (get_parent() as Node3D).global_position.y
		bank = lerpf(bank, clampf(turning * 0.5, -0.6, 0.6), 1.0 - exp(-delta * 4.0))
		nose = lerpf(nose, clampf((y - _high) / maxf(delta, 0.001) * 0.07, -0.5, 0.5), 1.0 - exp(-delta * 3.0))
		_high = y
	var k := clampf(speed / float(spec.v), 0.0, 1.0)
	# vers l'intérieur du virage ; une moto se couche davantage, une voiture se penche un peu de l'autre côté
	var most := LEAN_MAX * (1.35 if id == "moto" else 1.0)
	_lean = lerpf(_lean, clampf(turning * k * 0.17, -most, most) * (-0.16 if id == "voiture" else 1.0), 1.0 - exp(-delta * 7.0))
	_up = lerpf(_up, wheelie * 0.36, 1.0 - exp(-delta * (7.0 if wheelie > 0.0 else 4.5)))
	if is_instance_valid(beast):
		_trot(delta, k)
	_animate(delta, k)
	_pose(_lean)
	if _wake:
		var g := (get_parent() as Node3D).global_transform
		_wake.global_transform = Transform3D(g.basis.orthonormalized(), Vector3(g.origin.x, 0.055, g.origin.z)).translated_local(Vector3(0, 0, -4.1))
		_foam = lerpf(_foam, k, 1.0 - exp(-delta * 2.4))
		(_wake.material_override as ShaderMaterial).set_shader_parameter("force", _foam)


func _trot(delta: float, k: float) -> void:
	## Ses pattes suivent la vitesse. Lancé, ou au-dessus de l'eau, le dragon quitte le sol.
	var up := 0.0
	if spec.get("vole", false):
		up = clampf((k - 0.62) / 0.26, 0.0, 1.0)
		if get_parent() is Player and (get_parent() as Player).over_water():
			up = 1.0
		if air >= 0.0:
			up = 1.0
	_fly = lerpf(_fly, up, 1.0 - exp(-delta * (3.4 if up > _fly else 2.2)))
	beast.fly = _fly
	beast.speed = speed * (1.0 - _fly * 0.75)
	if speed > 0.4:
		beast.look_away()


func _pose(lean: float) -> void:
	## Le véhicule et son pilote penchent ensemble autour du contact avec le sol.
	var tilt := Transform3D(Basis(Vector3.BACK, lean), Vector3.ZERO)
	if id == "nuage":
		# il flotte : un lent balancement, et le nez qui se lève quand il file
		tilt = Transform3D(Basis(Vector3.BACK, lean * 1.2 + sin(_t * 1.1) * 0.025) * Basis(Vector3.RIGHT, sin(_t * 1.7) * 0.02 - clampf(speed / 7.0, 0.0, 1.0) * 0.07), Vector3(0, sin(_t * 1.9) * 0.028, 0))
	var seat := Vector3(0, float(spec.h), 0)
	if id == "bateau":
		# la houle : il roule, il tangue, et il lève le nez quand il file
		tilt = Transform3D(Basis(Vector3.BACK, lean * 1.5 + sin(_t * 1.25) * 0.034) * Basis(Vector3.RIGHT, sin(_t * 1.65 + 0.7) * 0.026 - clampf(speed / 6.5, 0.0, 1.0) * 0.055), Vector3(0, sin(_t * 1.45) * 0.022 + clampf(speed / 6.5, 0.0, 1.0) * 0.03, 0))
		seat = Vector3(0, float(spec.h), float(spec.siege)) if not busy else Vector3(0, float(spec.h), 0.06)
	if spec.get("air", false):
		tilt = Transform3D(Basis(Vector3.BACK, bank + sin(_t * 1.3) * 0.012) * Basis(Vector3.RIGHT, -nose + sin(_t * 1.7 + 1.0) * 0.010), Vector3.ZERO)
		seat = Vector3(0, float(spec.h), float(spec.siege))
	if air >= 0.0:
		# le nez se lève, puis tout se remet à plat avant de toucher le sol
		tilt = tilt * Transform3D(Basis(Vector3.RIGHT, -0.42 * sin(minf(air * 1.5, 1.0) * PI) + 0.10 * sin(clampf(air * 1.5 - 0.5, 0.0, 1.0) * PI)), Vector3.ZERO)
	if id == "moto":
		if absf(_up) > 0.002:
			# la roue avant se lève : tout bascule autour de la roue arrière
			var back := Vector3(0, 0, float(spec.roues[1][1]))
			tilt = tilt * Transform3D(Basis.IDENTITY, back) * Transform3D(Basis(Vector3.RIGHT, -_up), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -back)
	if not stunt.is_empty():
		# un salto arrière, ou une vrille sur soi-même, autour du milieu de la moto ou du pilote
		var c := Vector3(0, 0.55, 0)
		var t := smoothstep(0.0, 1.0, float(stunt[1])) * TAU
		var b := Basis(Vector3.RIGHT, -t)
		if stunt[0] == "vrille":
			b = Basis(Vector3.UP, -t * float(stunt[2]))
		elif stunt[0] == "retourne":
			b = Basis(Vector3.BACK, t * float(stunt[2]))
		tilt = Transform3D(Basis.IDENTITY, c) * Transform3D(b, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -c) * tilt
	if plane != Basis.IDENTITY:
		tilt = Transform3D(plane, Vector3.ZERO) * tilt
	if is_instance_valid(beast):
		# il se couche dans les virages en vol, à peine au galop ; le cavalier suit le mouvement du dos
		var gait := beast.sway() * beast.scale.y
		tilt = Transform3D(Basis(Vector3.BACK, lean * lerpf(0.35, 1.5, _fly)) * Basis(Vector3.RIGHT, sin(_t * 1.6) * 0.03 * _fly), Vector3(0, _fly * (0.62 + sin(_t * 2.3) * 0.05), 0)) * (Transform3D.IDENTITY if air < 0.0 else Transform3D(Basis(Vector3.RIGHT, -0.24 * sin(air * PI)), Vector3.ZERO))
		seat.y += gait
	var place: Array = spec.get("place", [0, 0, 0])
	if is_instance_valid(guest) and spec.has("place1"):
		place = spec.place1                  # à deux dans l'hélicoptère, le pilote se pousse un peu
	seat += Vector3(place[0], place[1], place[2])
	transform = tilt
	avatar.transform = tilt * Transform3D(Basis.from_scale(_size), seat)
	if is_instance_valid(guest) and is_inside_tree():
		var q: Array = spec.place2
		var g := (get_parent() as Node3D).global_transform * tilt * Transform3D(Basis.IDENTITY, Vector3(q[0], q[1], q[2]))
		guest.global_transform = Transform3D(g.basis.orthonormalized(), g.origin)


func _animate(delta: float, k: float) -> void:
	_t += delta
	if avatar.in_action() or busy:
		return
	_beat += delta
	var n := ""
	var rate := 1.0
	match id:
		"velo", "tandem":
			n = "velo" if pushing or k > 0.75 else "velo_libre"
			rate = clampf(0.45 + k * 0.75, 0.5, 1.2)
		"bateau", "avion", "helico":
			n = "sit"
		"poney", "dragon":
			n = "galop" if k > 0.45 else "cheval"
			rate = 0.75 + k * 0.35 if k > 0.45 else 1.0
		"voiture":
			n = "volant"
			rate = 0.7 + k
		"moto":
			n = "moto" if speed > 0.5 else "moto_arret"      # arrêté, il se redresse
			rate = 0.7 + k if speed > 0.5 else 1.0
		"nuage":
			n = "skate"                  # debout, comme sur une planche : c'est le nuage qui travaille
		"roller":
			n = "patin" if pushing and speed > 0.4 else "patin_repos"
			rate = clampf(0.65 + k * 0.45, 0.7, 1.1)
		_:
			# deux poussées pour prendre de la vitesse, puis une de temps en temps
			var push := pushing and (k < 0.80 or fmod(_beat, 2.6) < 0.8)
			var stem := "trott" if id == "trottinette" else "skate"
			n = stem + "_pousse" if push else stem
			rate = clampf(0.8 + k * 0.35, 0.8, 1.15) if push else 1.0
	avatar.play_loop(n, 0.22, rate)
	if is_instance_valid(guest_rig) and not guest_rig.in_action():
		var q: String = spec.place2[3]
		guest_rig.play_loop(n if q == "velo" else q, 0.22, rate if q == "velo" else 1.0)
	if _crank2:
		_crank2.rotation.x = _crank.rotation.x
	if _crank and String(avatar.anim.current_animation) == "velo":
		var l := avatar.anim.current_animation_length
		_crank.rotation.x = lerp_angle(_crank.rotation.x, avatar.anim.current_animation_position / l * TAU, 1.0 - exp(-delta * 30.0))
	elif _crank:
		_crank.rotation.x = lerp_angle(_crank.rotation.x, 0.6, 1.0 - exp(-delta * 10.0))
