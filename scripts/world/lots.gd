class_name Lots
extends Node3D
## Objets répétés, regroupés par modèle et par dalle de terrain : un seul appel de dessin par groupe.
## On peut ajouter, déplacer ou retirer un exemplaire sans reconstruire le reste.

class Lot:
	var node: MultiMeshInstance3D
	var mm: MultiMesh
	var list: Array[Exemplaire] = []

class Exemplaire:
	var lot: Lot
	var at := -1
	var tr := Transform3D()
	var custom := Color.WHITE
	var hidden := false

const HIDDEN := Vector3(0.0001, 0.0001, 0.0001)

var cell := 20.0
var with_colors := false             ## la matière des fleurs attend aussi une couleur par exemplaire
var range_scale := 1.0

var _lots := {}


func clear() -> void:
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
		lot.mm.use_colors = with_colors
		lot.mm.use_custom_data = true
		lot.mm.mesh = mesh
		lot.node = MultiMeshInstance3D.new()
		lot.node.multimesh = lot.mm
		lot.node.material_override = mat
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
	if with_colors:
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
