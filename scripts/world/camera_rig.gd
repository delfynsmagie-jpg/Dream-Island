class_name CameraRig
extends Node3D
## Caméra qui suit le joueur : rotation, zoom, plans de dialogue et d'essayage.

const PITCH_MIN := 0.10
const PITCH_MAX := 1.12
const DIST_MIN := 3.4
const DIST_MAX := 14.0

var cam: Camera3D
var target: Node3D
var walk: WalkMap
var yaw := 0.35
var pitch := 0.42
var dist := 7.6
var height_off := 0.78
var indoor := false                 ## pièce : angle limité, la caméra vise entre la pièce et le joueur
var room_center := Vector3.ZERO
var reduce := false                 ## réduit les mouvements (réglage de confort)

var _focus := Vector3.ZERO
var _yaw := 0.35
var _pitch := 0.42
var _dist := 7.6
var _shot := {}                ## plan imposé (dialogue) : {pos, at, fov}
var _k := 0.0
var _fov := 42.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.near = 0.12
	cam.far = 280.0
	cam.fov = _fov
	cam.cull_mask = 0xFFFFF & ~(1 << 10)
	add_child(cam)
	cam.make_current()


func enter_room(center: Vector3) -> void:
	_saved = [yaw, pitch, dist]
	indoor = true
	room_center = center
	yaw = 0.0
	pitch = 0.46
	dist = 7.2


func leave_room() -> void:
	indoor = false
	if _saved.size() == 3:
		yaw = _saved[0]
		pitch = _saved[1]
		dist = _saved[2]


func _goal() -> Vector3:
	var p := target.global_position + Vector3(0, height_off, 0)
	return p.lerp(room_center + Vector3(0, 0.95, -0.25), 0.62) if indoor else p


func snap() -> void:
	_focus = _goal()
	_yaw = yaw
	_pitch = pitch
	_dist = dist
	_place(1.0)


func rotate_by(dx: float, dy: float) -> void:
	yaw -= dx
	pitch = clampf(pitch + dy, PITCH_MIN, PITCH_MAX)
	if indoor:
		yaw = clampf(yaw, -0.62, 0.62)
		pitch = clampf(pitch, 0.22, 0.95)


func zoom_by(f: float) -> void:
	dist = clampf(dist * f, DIST_MIN if not indoor else 4.4, DIST_MAX if not indoor else 9.0)


func set_shot(pos: Vector3, at: Vector3, fov := 34.0) -> void:
	_shot = {"pos": pos, "at": at, "fov": fov}


func clear_shot(now := false) -> void:
	_shot = {}
	if now:
		_k = 0.0


func shot_now() -> void:
	## Coupe franche vers le plan demandé (pendant un fondu).
	_k = 1.0


func _process(delta: float) -> void:
	if target == null:
		return
	var k := 1.0 - exp(-delta * 9.0)
	_focus = _focus.lerp(_goal(), 1.0 - exp(-delta * 11.0))
	_yaw = lerp_angle(_yaw, yaw, k)
	_pitch = lerpf(_pitch, pitch, k)
	_dist = lerpf(_dist, dist, 1.0 - exp(-delta * 7.0))
	var want := 0.0 if _shot.is_empty() else 1.0
	_k = move_toward(_k, want, delta * (1.9 if not reduce else 100.0))
	_place(delta)


func _place(_delta: float) -> void:
	var dir := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	var d := _dist
	var pos := _focus + dir * d
	if walk and not indoor:
		# reste au-dessus du sol : on se rapproche si une falaise gêne
		for i in 8:
			var need := walk.height(pos.x, pos.z) + 0.45
			if pos.y >= need and pos.y > 0.5:
				break
			d *= 0.88
			pos = _focus + dir * d
		pos.y = maxf(pos.y, maxf(walk.height(pos.x, pos.z) + 0.40, 0.55))
	var tr := Transform3D(Basis.IDENTITY, pos).looking_at(_focus)
	var fov := _fov
	if _k > 0.0 and (not _shot.is_empty() or _k > 0.0):
		if not _shot.is_empty():
			_last = Transform3D(Basis.IDENTITY, _shot.pos).looking_at(_shot.at)
			_last_fov = _shot.fov
		var e := smoothstep(0.0, 1.0, _k)
		tr = tr.interpolate_with(_last, e)
		fov = lerpf(_fov, _last_fov, e)
	cam.global_transform = tr
	cam.fov = fov


var _saved := []
var _last := Transform3D()
var _last_fov := 34.0


func forward2() -> Vector2:
	var f := -cam.global_basis.z
	return Vector2(f.x, f.z).normalized()
