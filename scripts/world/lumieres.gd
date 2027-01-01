class_name Lumieres
extends Node3D
## Lumières de la nuit : autant de lampes que l'on veut, mais seules les plus proches éclairent vraiment.

class Point:
	var p := Vector3.ZERO
	var c := Color.WHITE
	var e := 1.0
	var r := 5.0
	var jour := 0.0                  ## force gardée en plein jour (feu, cheminée)
	var flamme := false

var count := 8
var night := 0.0
var viewer: Node3D

var _points := {}
var _pool: Array[OmniLight3D] = []
var _held: Array[String] = []
var _k: Array[float] = []
var _want := {}
var _next := 0.0
var _t := 0.0


func put(key: String, p: Vector3, c: Color, e: float, r: float, jour := 0.0, flamme := false) -> void:
	var x := Point.new()
	x.p = p
	x.c = c
	x.e = e
	x.r = r
	x.jour = jour
	x.flamme = flamme
	_points[key] = x
	_next = 0.0


func move(key: String, p: Vector3) -> void:
	## Une lampe qui se promène : seule sa place change.
	if _points.has(key):
		_points[key].p = p


func drop(key: String) -> void:
	_points.erase(key)
	_next = 0.0


func has(key: String) -> bool:
	return _points.has(key)


func clear() -> void:
	_points.clear()


func size() -> int:
	return _points.size()


func set_energy(key: String, e: float, jour := 0.0) -> void:
	if _points.has(key):
		_points[key].e = e
		_points[key].jour = jour


func _process(delta: float) -> void:
	_t += delta
	_next -= delta
	if _next <= 0.0:
		_next = 0.25
		_choose()
	for i in _pool.size():
		var key := _held[i]
		var on: bool = key != "" and _points.has(key) and _want.has(key)
		_k[i] = move_toward(_k[i], 1.0 if on else 0.0, delta * 3.0)
		var l := _pool[i]
		if key == "" or not _points.has(key) or _k[i] <= 0.0:
			l.visible = false
			if not on:
				_held[i] = ""
				_k[i] = 0.0
			continue
		var x: Point = _points[key]
		var f := maxf(night, x.jour)
		if x.flamme:
			f *= 0.88 + 0.12 * sin(_t * 11.0 + x.p.x) + 0.06 * sin(_t * 23.0 + x.p.z)
		l.global_position = x.p
		l.light_energy = x.e * f * _k[i]
		l.visible = l.light_energy > 0.02


func _choose() -> void:
	## Garde les lampes les plus proches du joueur et donne une vraie lumière à chacune.
	while _pool.size() < count:
		var l := OmniLight3D.new()
		l.omni_attenuation = 1.2
		l.visible = false
		add_child(l)
		_pool.append(l)
		_held.append("")
		_k.append(0.0)
	while _pool.size() > count:
		_pool.pop_back().queue_free()
		_held.pop_back()
		_k.pop_back()
	_want.clear()
	if viewer == null or not viewer.is_inside_tree():
		return
	var at := viewer.global_position
	var near := []
	for key in _points:
		var x: Point = _points[key]
		if maxf(night, x.jour) < 0.03 or x.e <= 0.0:
			continue
		var d := x.p.distance_to(at)
		if d < 34.0:
			near.append([d, key])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(count, near.size()):
		_want[near[i][1]] = true
	for key in _want:
		if _held.has(key):
			continue
		for i in _held.size():
			if _held[i] == "":
				_held[i] = key
				var x: Point = _points[key]
				_pool[i].light_color = x.c
				_pool[i].omni_range = x.r
				break


func lit() -> int:
	var n := 0
	for l in _pool:
		n += 1 if l.visible else 0
	return n
