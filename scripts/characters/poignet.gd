class_name Poignet
extends SkeletonModifier3D
## Le poignet : dans chaque geste, l'outil part du bon côté. Sans lui, la canne pointait derrière la tête, et la hache frappait en l'air.

## angle de l'outil vu de profil au fil du geste : [instant de 0 à 1, degrés]. 0 = dressé, 90 = droit devant, 180 = vers le sol, négatif = par-dessus l'épaule
const GESTES := {
	"cast": {"canne": [[0.0, 46.0], [0.26, -58.0], [0.36, -66.0], [0.53, 74.0], [0.70, 46.0], [1.0, 50.0]]},
	"fish": {"canne": [[0.0, 50.0], [0.5, 54.0], [1.0, 50.0]]},
	"reel": {"canne": [[0.0, 34.0], [0.25, 22.0], [0.5, 34.0], [0.75, 22.0], [1.0, 34.0]]},
	"net": {"filet": [[0.0, 46.0], [0.20, -52.0], [0.26, -60.0], [0.43, 112.0], [0.52, 104.0], [0.74, 106.0], [1.0, 46.0]]},
	"hack": {
		"hache": [[0.0, 51.0], [0.26, -58.0], [0.33, -64.0], [0.44, 88.0], [0.52, 74.0], [0.66, 80.0], [1.0, 51.0]],
		"pioche": [[0.0, 51.0], [0.26, -58.0], [0.33, -64.0], [0.44, 108.0], [0.52, 92.0], [0.66, 98.0], [1.0, 51.0]],
		"marteau": [[0.0, 60.0], [0.26, -40.0], [0.33, -46.0], [0.44, 100.0], [0.52, 84.0], [0.66, 90.0], [1.0, 60.0]],
	},
}
const PENCHE := [11.0, 34.0]         ## il penche un peu à droite, et davantage quand il passe à côté de la tête
const FONDU := 0.12                  ## secondes pour quitter la tenue ordinaire, ou y revenir

var rig: CharacterRig

var _w := 0.0
var _hand := -1
var _angle := 0.0


static func at(keys: Array, k: float) -> float:
	## Entre deux repères, on glisse sans à-coup.
	for i in range(1, keys.size()):
		if k <= float(keys[i][0]):
			return lerpf(float(keys[i - 1][1]), float(keys[i][1]), smoothstep(float(keys[i - 1][0]), float(keys[i][0]), k))
	return float(keys[-1][1])


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	var tool: MeshInstance3D = rig._tool if rig else null
	if sk == null or tool == null or not tool.visible or rig.tool_id == "":
		_w = 0.0
		return
	var now := String(rig.anim.assigned_animation)          # même figé pour une photo
	var keys: Array = GESTES.get(now, {}).get(rig.tool_id.trim_suffix("_or"), [])
	if not keys.is_empty():
		_angle = at(keys, rig.anim.current_animation_position / maxf(rig.anim.current_animation_length, 0.01))
	elif _w <= 0.0:
		return
	_w = move_toward(_w, 0.0 if keys.is_empty() else 1.0, delta / FONDU)
	if _hand < 0:
		_hand = sk.find_bone("RightHand")
	var hand := (rig.global_basis.orthonormalized().inverse() * sk.global_basis.orthonormalized() * sk.get_bone_global_pose(_hand).basis.orthonormalized()).orthonormalized()
	var want := Basis(Vector3.BACK, deg_to_rad(lerpf(PENCHE[0], PENCHE[1], clampf(-_angle / 55.0, 0.0, 1.0)))) * Basis(Vector3.RIGHT, deg_to_rad(_angle)) * CharacterRig.edge(rig.tool_id)
	var plain := CharacterRig.grip(rig.tool_id).get_rotation_quaternion()
	tool.basis = Basis(plain.slerp((hand.inverse() * want).orthonormalized().get_rotation_quaternion(), smoothstep(0.0, 1.0, _w)))
