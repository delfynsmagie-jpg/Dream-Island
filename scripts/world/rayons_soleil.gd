class_name RayonsSoleil
extends Node3D
## Les rayons du soleil à travers les arbres, le matin et en fin d'après-midi. En qualité Ultra seulement : ailleurs, rien n'est créé.

const COMBIEN := 14
const PRES := 6.0
const LOIN := 30.0

var nature: Nature
var _beams: Array[MeshInstance3D] = []
var _look := 0.0
var _force := 0.0


func turn(on: bool) -> void:
	if on == not _beams.is_empty():
		return
	for b in _beams:
		b.queue_free()
	_beams.clear()
	if not on:
		return
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	for i in COMBIEN:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/rayon_soleil.gdshader")
		m.set_shader_parameter("graine", fmod(i * 0.618, 1.0))
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_beams.append(mi)
	_look = 0.0


static func strength(hour: float) -> float:
	## Plein quand le soleil est bas, presque rien à midi, rien la nuit.
	return smoothstep(6.0, 7.6, hour) * smoothstep(12.0, 9.0, hour) + smoothstep(14.0, 16.4, hour) * smoothstep(20.2, 18.8, hour)


func update(delta: float, p: Vector3, eye: Vector3, sun: Vector3, hour: float, clear: float) -> void:
	## « sun » : vers où va la lumière. « clear » : 1 par ciel dégagé, 0 sous les nuages.
	if _beams.is_empty():
		return
	_force = move_toward(_force, strength(hour) * clear, delta * 0.5)
	visible = _force > 0.02
	if not visible:
		return
	_look -= delta
	if _look <= 0.0:
		_look = 1.6
		_place(p)
	var axis := -sun.normalized()
	for b in _beams:
		if not b.visible:
			continue
		var side := axis.cross(eye - b.position).normalized()
		b.basis = Basis(side, axis, side.cross(axis)) * Basis.from_scale(b.get_meta("taille"))
		(b.material_override as ShaderMaterial).set_shader_parameter("force", _force * 0.34)


func _place(p: Vector3) -> void:
	var near: Array = []
	for i: Interactable in nature._inter.values():
		if i.kind == "arbre" and not i.data.get("jeune", false):
			var d := i.pos.distance_to(p)
			if d > PRES and d < LOIN:
				near.append([d, i])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in _beams.size():
		var b := _beams[k]
		b.visible = k < near.size()
		if b.visible:
			var i: Interactable = near[k][1]
			var h := absf(hash(i.data.tree) % 1000) / 1000.0
			b.position = Vector3(i.pos.x + (h - 0.5) * 1.8, i.pos.y + 1.7, i.pos.z + 1.1 - h)
			b.set_meta("taille", Vector3(1.5 + h * 1.6, 5.6, 1.0))
