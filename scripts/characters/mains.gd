class_name Mains
extends SkeletonModifier3D
## Les deux mains vont où on le leur demande : sous un plateau, sur un couteau, autour d'une cuillère. Les jambes continuent ce qu'elles
## faisaient : on marche avec son plateau. Une main sans but fait ce que dit le geste en cours.

const FONDU := 0.14                  ## secondes pour y aller, ou pour revenir
const COTES := ["Left", "Right"]

var goal := {"Left": Vector3.INF, "Right": Vector3.INF}      ## dans le monde

var _w := {"Left": 0.0, "Right": 0.0}
var _at := {"Left": Vector3.ZERO, "Right": Vector3.ZERO}
var _os := {}


static func of(rig: CharacterRig) -> Mains:
	## Celles de ce personnage ; on les lui donne la première fois.
	for n in rig.skeleton.get_children():
		if n is Mains:
			return n
	var m := Mains.new()
	rig.skeleton.add_child(m)
	return m


func hold(left: Vector3, right: Vector3) -> void:
	goal.Left = left
	goal.Right = right


func rest() -> void:
	goal.Left = Vector3.INF
	goal.Right = Vector3.INF


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _os.is_empty():
		for c: String in COTES:
			_os[c] = [sk.find_bone(c + "UpperArm"), sk.find_bone(c + "LowerArm"), sk.find_bone(c + "Hand")]
	for c: String in COTES:
		var on: bool = goal[c] != Vector3.INF
		_w[c] = move_toward(float(_w[c]), 1.0 if on else 0.0, delta / FONDU)
		if on:
			_at[c] = sk.global_transform.affine_inverse() * (goal[c] as Vector3)
		if float(_w[c]) > 0.0 and int(_os[c][2]) >= 0:
			_reach(sk, _os[c], _at[c], smoothstep(0.0, 1.0, float(_w[c])), 1.0 if c == "Left" else -1.0)


func _reach(sk: Skeleton3D, b: Array, to: Vector3, w: float, side: float) -> void:
	## L'épaule et le coude se plient pour que la main arrive là ; trop loin, le bras se tend vers elle.
	var s := sk.get_bone_global_pose(b[0]).origin
	var l1 := s.distance_to(sk.get_bone_global_pose(b[1]).origin)
	var l2 := sk.get_bone_global_pose(b[1]).origin.distance_to(sk.get_bone_global_pose(b[2]).origin)
	var d := to - s
	var far := clampf(d.length(), absf(l1 - l2) + 0.004, l1 + l2 - 0.002)
	var way := d.normalized()
	var k := clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1.0, 1.0)
	var out := Vector3(side * 0.75, -0.70, -0.25)           # le coude part vers le bas et vers l'extérieur
	out = (out - way * out.dot(way)).normalized()
	_aim(sk, b[0], b[1], s + way * l1 * k + out * l1 * sqrt(1.0 - k * k), w)
	_aim(sk, b[1], b[2], s + way * far, w)


static func _aim(sk: Skeleton3D, bone: int, child: int, to: Vector3, w: float) -> void:
	var g := sk.get_bone_global_pose(bone)
	var from := (sk.get_bone_global_pose(child).origin - g.origin).normalized()
	var want := (to - g.origin).normalized()
	if from.is_zero_approx() or want.is_zero_approx() or from.dot(want) < -0.9999:
		return
	var turn := Quaternion.IDENTITY.slerp(Quaternion(from, want), w)
	var b := Basis(turn) * g.basis.orthonormalized()
	var up := sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.orthonormalized()
	sk.set_bone_pose_rotation(bone, (up.inverse() * b).get_rotation_quaternion())
