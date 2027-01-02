class_name Degage
extends RefCounted
## Rien ne gêne la caméra. Elle ne monte, ne tourne et ne s'approche jamais d'elle-même à cause d'un bâtiment : c'est le bâtiment collé à
## l'objectif, ou posé tout près, entre elle et le joueur, qui s'en va EN ENTIER le temps que l'on passe. L'ombre que lui fait le soleil reste au
## sol ; la tache à son pied, sur un petit téléphone, s'en va avec lui. Il revient aussitôt. Jamais de trou ni de cercle : vu d'un peu plus loin, un bâtiment reste plein, et derrière lui on est caché.
## Les arbres, les buissons et les meubles font de même (feuillage.gdshaderinc, Lots.clear_view).

const FOND := 0.22                   ## secondes pour s'en aller, ou pour revenir
const PRES := 4.6                    ## au-delà de cette distance de l'objectif, un bâtiment ne gêne plus la vue : il cache seulement ce qui est derrière lui
const MOITIE := 3                    ## ou s'il prend autant de ces huit endroits de l'image : un toit qui remplit le bas de l'écran gêne déjà
const COINS: Array[Vector2] = [Vector2(-0.80, -0.62), Vector2(-0.36, -0.62), Vector2(0.36, -0.62), Vector2(0.80, -0.62), Vector2(-0.80, 0.10), Vector2(-0.36, 0.10), Vector2(0.36, 0.10), Vector2(0.80, 0.10)]
const FONDS: Array[float] = [5.3, 4.2, 3.1, 2.1, 1.1]

static var _clear := {}              ## matière pleine -> la même, qui sait s'en aller

var _all := {}                       ## nœud du bâtiment -> {s, k : combien il est parti (0 à 1), part, pieces, mats}
var _look := 0
var _told := []                      ## ce que le sol sait déjà (voir tell)


func gone(n: Node3D) -> float:
	## Combien ce bâtiment est parti, de 0 à 1 : ses guirlandes s'en vont avec lui.
	return float(_all[n].k) if _all.has(n) else 0.0


func look(list: Array, focus: Vector3, cam: Camera3D, delta: float, inside_only := false) -> void:
	## À chaque image : qui gêne, qui revient. « list » : les bâtiments près du regard (Batiments.along). delta >= 1 : tout de suite, sans fondu.
	var now := delta >= 1.0
	_look -= 1
	if now or _look <= 0:
		_look = 3
		for s: Dictionary in list:
			var n: Node3D = s.get("noeud") if is_instance_valid(s.get("noeud")) else null
			if not is_instance_valid(n) or not n.is_visible_in_tree():
				continue
			var was: bool = _all.has(n) and _all[n].part
			if blocks(s, focus, cam, was, inside_only):
				if not _all.has(n):
					_all[n] = {"s": s, "k": 0.0, "pieces": [], "mats": []}
				_all[n].part = true
				_all[n].vu = true
		for n in _all:
			if not _all[n].get("vu", false):
				_all[n].part = false
			_all[n].vu = false
	if _all.is_empty():
		return
	for n in _all.keys():
		if not is_instance_valid(n):
			_all.erase(n)
			continue
		var e: Dictionary = _all[n]
		var k := move_toward(float(e.k), 1.0 if e.part else 0.0, 1.0 if now else delta / FOND)
		if k != float(e.k):
			_wear(n, e, k)
		if k <= 0.0 and not e.part:
			_all.erase(n)


func tell(ground: ShaderMaterial) -> void:
	## Le sol oublie la tache au pied des deux bâtiments les plus effacés : sans la maison, elle ferait un cadre noir dans l'herbe.
	var l := []
	for n in _all:
		if float(_all[n].k) > 0.0:
			l.append([float(_all[n].k), _all[n].s])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var say := []
	for i in 2:
		var s: Dictionary = l[i][1] if i < l.size() else {}
		var half: Vector2 = s.get("demi", Vector2.ONE * float(s.get("large", 0.0)))
		say.append(Vector4(s.at.x, s.at.z, half.x, half.y) if not s.is_empty() else Vector4.ZERO)
		say.append(Vector3(s.cos, s.sin, l[i][0]) if not s.is_empty() else Vector3(1, 0, 0))
	if say == _told:
		return
	_told = say
	for i in 4:
		ground.set_shader_parameter(["parti_a", "parti_a_k", "parti_b", "parti_b_k"][i], say[i])


static func blocks(s: Dictionary, focus: Vector3, cam: Camera3D, was := false, inside_only := false) -> bool:
	## Ce bâtiment gêne-t-il la vue ? « was » : il est déjà parti, et il lui faut un peu plus de place pour revenir, sinon il clignoterait.
	var eye := cam.global_position
	if Batiments.holds(s, eye, 1.5 if was else 0.9, 0.9 if was else 0.45):
		return true
	if inside_only or Batiments.holds(s, focus, 0.15):
		return false                     # le joueur est dessous, ou sur son perron : un kiosque, une gare
	var to := focus - eye
	var d := to.length()
	var reach := minf(PRES + (0.5 if was else 0.0), d - 1.0)
	for i in range(1, 10):
		if Batiments.holds(s, eye + to * (reach * i / 9.0 / d)):
			return true
	var b := cam.global_transform.basis
	var h := tan(deg_to_rad(cam.fov * 0.5))
	var v := cam.get_viewport().get_visible_rect().size
	var w := h * v.x / maxf(v.y, 1.0)
	var n := 0
	for c in COINS:
		var way := b.x * (c.x * w) + b.y * (c.y * h) - b.z
		for f in FONDS:
			if f < d and Batiments.holds(s, eye + way * f):
				n += 1
				break
	return n >= (MOITIE - 1 if was else MOITIE)


# --- s'en aller, revenir ------------------------------------------------------------------------------------------------------------------

func _wear(n: Node3D, e: Dictionary, k: float) -> void:
	var before := float(e.k)
	e.k = k
	if before <= 0.0 and k > 0.0:
		_gather(n, e)
	for m: ShaderMaterial in e.mats:
		m.set_shader_parameter("part", k)
	for p: Array in e.pieces:
		var g: GeometryInstance3D = p[0] if is_instance_valid(p[0]) else null
		if not is_instance_valid(g):
			continue
		if k <= 0.0:
			if g.material_override == p[4]:
				g.material_override = p[1]
			g.cast_shadow = p[2]
			g.layers = p[3]
		elif k >= 1.0 or p[4] == null and k > 0.5:
			if int(p[2]) == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				g.layers = 0                 # ni image, ni ombre : il n'en avait pas
			else:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		else:
			g.cast_shadow = p[2]
			g.layers = p[3]
			if p[4] != null:
				g.material_override = p[4]


func _gather(n: Node3D, e: Dictionary) -> void:
	## Tout ce qui fait ce bâtiment : ses murs, son enseigne, ses vitres, sa fumée…
	e.pieces = []
	e.mats = []
	var twin := {}
	var all_: Array = n.find_children("*", "GeometryInstance3D", true, false)
	if n is GeometryInstance3D:
		all_.append(n)
	for g: GeometryInstance3D in all_:
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or _alive(g, n):
			continue
		var mat := g.material_override
		if mat is ShaderMaterial and not twin.has(mat):
			twin[mat] = clear_of(mat)
			if twin[mat] != null:
				e.mats.append(twin[mat])
		e.pieces.append([g, mat, g.cast_shadow, g.layers, twin.get(mat)])


static func _alive(g: Node, top: Node) -> bool:
	## Un personnage ou un animal qui vit là ne s'en va pas avec les murs.
	var p := g.get_parent()
	while p != null and p != top:
		if p is CharacterRig or p is Bete:
			return true
		p = p.get_parent()
	return false


static func sample(p: Vector3) -> MeshInstance3D:
	## Au chargement : un petit morceau de cette matière, dessiné une fois, pour que la première maison s'en aille sans à-coup.
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh("outils", "bouchon")
	mi.material_override = clear_of(Modeles.objet({"teinte_a": Color.WHITE}))
	(mi.material_override as ShaderMaterial).set_shader_parameter("part", 0.4)
	mi.position = p
	return mi


static func clear_of(m: ShaderMaterial) -> ShaderMaterial:
	## La même matière, qui sait s'en aller. Rien pour celles qui n'ont pas cette version : elles disparaissent au milieu du fondu.
	if m.shader == null or m.shader.resource_path != "res://shaders/objet.gdshader":
		return null
	var c: ShaderMaterial = m.duplicate()
	c.shader = preload("res://shaders/objet_efface.gdshader")
	return c
