class_name HeadLook
extends SkeletonModifier3D
## Tourne la tête, un peu le buste et les yeux vers une cible, par-dessus l'animation en cours.

const MAX_YAW := deg_to_rad(68.0)
const MAX_PITCH := deg_to_rad(26.0)

var eye_offset := Vector2.ZERO
var weight := 0.0

var _target := Vector3.ZERO
var _has_target := false
var _yaw := 0.0
var _pitch := 0.0
var _head := -1
var _chest := -1


func set_target(p: Vector3) -> void:
	_target = p
	_has_target = true


func clear_target() -> void:
	_has_target = false


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _head < 0:
		_head = sk.find_bone("Head")
		_chest = sk.find_bone("Chest")
	var want_yaw := 0.0
	var want_pitch := 0.0
	var on := 0.0
	if _has_target:
		var inv := sk.global_transform.affine_inverse()
		var head_pos := sk.get_bone_global_pose(_head).origin
		var d := inv * _target - head_pos
		var yaw := atan2(d.x, d.z)
		if absf(yaw) < deg_to_rad(112.0):
			on = 1.0
			want_yaw = clampf(yaw, -MAX_YAW, MAX_YAW)
			want_pitch = clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -MAX_PITCH, MAX_PITCH)
			eye_offset = eye_offset.lerp(Vector2(clampf(yaw - _yaw, -1.0, 1.0) * 1.4, clampf(-want_pitch * 1.2, -0.8, 0.8)), 1.0 - exp(-delta * 10.0))
	if on == 0.0:
		eye_offset = eye_offset.lerp(Vector2.ZERO, 1.0 - exp(-delta * 6.0))
	var k := 1.0 - exp(-delta * 7.0)
	_yaw = lerpf(_yaw, want_yaw, k)
	_pitch = lerpf(_pitch, want_pitch, k)
	if absf(_yaw) + absf(_pitch) < 0.002:
		return
	var qc := Quaternion(Vector3.UP, _yaw * 0.26)
	sk.set_bone_pose_rotation(_chest, qc * sk.get_bone_pose_rotation(_chest))
	var qh := Quaternion(Vector3.UP, _yaw * 0.70) * Quaternion(Vector3.RIGHT, _pitch * 0.85)
	sk.set_bone_pose_rotation(_head, qh * sk.get_bone_pose_rotation(_head))
