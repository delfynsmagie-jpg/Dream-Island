class_name Lots
extends Node3D
## Objets répétés, regroupés par modèle et par dalle de terrain : un seul appel de dessin par groupe.
## On peut ajouter, déplacer ou retirer un exemplaire sans reconstruire le reste.

class Lot:
	var node: MultiMeshInstance3D
	var mm: MultiMesh
	var list: Array[Exemplaire] = []
	var base: Material                    ## matière habituelle
	var clear: ShaderMaterial             ## la même matière, qui sait effacer un exemplaire ; un lot n'a la sienne que s'il en a besoin
	var own: ShaderMaterial
	var half := Vector3.ZERO              ## demi-taille du modèle
	var mid := Vector2.ZERO               ## centre de la dalle

class Exemplaire:
	var lot: Lot
	var at := -1
	var tr := Transform3D()
	var custom := Color.WHITE
	var hidden := false

const HIDDEN := Vector3(0.0001, 0.0001, 0.0001)
const LENS := 0.95                   ## plus près que cela de l'objectif, un objet s'efface, en entier

var cell := 20.0
var range_scale := 1.0

var _lots := {}


func _untie() -> void:
	## Chaque exemplaire connaît son lot, et chaque lot ses exemplaires : si l'on ne les détache pas, ils restent en mémoire pour toujours.
	for l: Lot in _lots.values():
		for e: Exemplaire in l.list:
			e.lot = null
			e.at = -1
		l.list.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_untie()


func clear() -> void:
	_untie()
	for k in _lots:
		_lots[k].node.queue_free()
	_lots.clear()


func add(mesh: Mesh, mat: Material, tr: Transform3D, custom := Color.WHITE, reach := 60.0, shadow := true) -> Exemplaire:
	var key := "%d|%d|%d|%d" % [mesh.get_instance_id(), floori(tr.origin.x / cell), floori(tr.origin.z / cell), mat.get_instance_id()]
	var lot: Lot = _lots.get(key)
	if lot == null:
		lot = Lot.new()
		lot.mm = MultiMesh.new()
		lot.mm.transform_format = MultiMesh.TRANSFORM_3D
		# toujours présentes : sans couleur d'exemplaire, le moteur « Compatibility » dessine le lot en noir
		lot.mm.use_colors = true
		lot.mm.use_custom_data = true
		lot.mm.mesh = mesh
		lot.node = MultiMeshInstance3D.new()
		lot.node.multimesh = lot.mm
		lot.node.material_override = mat
		lot.base = mat
		lot.mid = (Vector2(floorf(tr.origin.x / cell), floorf(tr.origin.z / cell)) + Vector2(0.5, 0.5)) * cell
		lot.node.layers = 1 | 2
		lot.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lot.node.set_meta("reach", reach)
		lot.node.visibility_range_end = reach * range_scale + cell * 0.5
		add_child(lot.node)
		_lots[key] = lot
	var e := Exemplaire.new()
	e.lot = lot
	e.tr = tr
	e.custom = custom
	e.at = lot.list.size()
	lot.list.append(e)
	if lot.list.size() > lot.mm.instance_count:
		lot.mm.instance_count = maxi(4, lot.list.size() * 2)
		for x in lot.list:
			_write(x)
	else:
		_write(e)
	lot.mm.visible_instance_count = lot.list.size()
	return e


func _write(e: Exemplaire) -> void:
	var tr := e.tr if not e.hidden else Transform3D(Basis.from_scale(HIDDEN), e.tr.origin)
	e.lot.mm.set_instance_transform(e.at, tr)
	e.lot.mm.set_instance_custom_data(e.at, e.custom)
	e.lot.mm.set_instance_color(e.at, Color.WHITE)


func remove(e: Exemplaire) -> void:
	## Le dernier exemplaire du lot prend la place libérée.
	if e == null or e.at < 0:
		return
	var l := e.lot
	var last: Exemplaire = l.list[-1]
	l.list[e.at] = last
	last.at = e.at
	l.list.pop_back()
	if last != e:
		_write(last)
	e.at = -1
	l.mm.visible_instance_count = l.list.size()


func set_custom(e: Exemplaire, c: Color) -> void:
	e.custom = c
	_write(e)


func set_transform_of(e: Exemplaire, tr: Transform3D) -> void:
	e.tr = tr
	_write(e)


func show_one(e: Exemplaire, on: bool) -> void:
	if e and e.hidden == on:
		e.hidden = not on
		_write(e)


func clear_view(eye: Vector3) -> bool:
	## Un objet contre l'objectif remplirait l'image : il s'efface en entier. Tous les autres restent entiers, même devant le joueur.
	## Renvoie vrai tant qu'il y en a un.
	var any_ := false
	for l: Lot in _lots.values():
		if l.clear == null:
			continue
		var near: Exemplaire = null
		var part := 0.0
		var r := l.half.length() + LENS
		if absf(l.mid.x - eye.x) < r + cell * 0.5 and absf(l.mid.y - eye.z) < r + cell * 0.5:
			for e: Exemplaire in l.list:
				var c := eye - e.tr.origin
				if e.hidden or absf(c.x) > r or absf(c.z) > r or c.y > l.half.y * 2.0 + LENS or c.y < -LENS:
					continue
				# de l'objectif à la boîte de l'objet, tournée comme lui
				var q := (e.tr.basis.orthonormalized().inverse() * c - Vector3(0, l.half.y, 0)).abs() - l.half
				var k := smoothstep(LENS, LENS * 0.35, q.max(Vector3.ZERO).length())
				if k > part:
					part = k
					near = e
		_wear(l, near, part)
		any_ = any_ or near != null
	return any_


func warm(on: bool) -> void:
	## Au chargement : tout est dessiné une fois avec la matière qui s'efface, pour qu'elle soit prête le jour venu.
	for l: Lot in _lots.values():
		if l.clear != null:
			l.node.material_override = l.clear if on else l.base


func clear_none() -> void:
	for l: Lot in _lots.values():
		_wear(l, null, 0.0)


func _wear(l: Lot, e: Exemplaire, part: float) -> void:
	var m := l.base
	if e != null:
		if l.own == null:
			l.own = l.clear.duplicate()
		var o := e.tr.origin
		l.own.set_shader_parameter("parti", Vector4(o.x, o.y, o.z, part))
		m = l.own
	if l.node.material_override != m:
		l.node.material_override = m


func set_reach(k: float, shadows := true) -> void:
	## Distances d'affichage selon le niveau graphique.
	range_scale = k
	for key in _lots:
		var n: MultiMeshInstance3D = _lots[key].node
		n.visibility_range_end = float(n.get_meta("reach")) * k + cell * 0.5
		if not shadows:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func draws() -> int:
	var n := 0
	for k in _lots:
		n += 1 if not _lots[k].list.is_empty() else 0
	return n
