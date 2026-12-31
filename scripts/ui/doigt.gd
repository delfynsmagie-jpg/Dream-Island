class_name Doigt
extends Control
## « C'est ici » : deux cercles qui s'élargissent autour d'un bouton de l'écran, et une flèche qui rebondit au-dessus ou au-dessous. On s'en
## sert quand une quête se fait avec un bouton, et non quelque part sur l'île. Le doigt passe à travers : rien n'est jamais bloqué.

const DUREE := 7.0

var target: Control
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func show_on(b: Control) -> void:
	target = b
	_t = 0.0
	visible = true
	queue_redraw()


func stop() -> void:
	target = null
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _t > DUREE or not is_instance_valid(target) or not target.is_visible_in_tree():
		stop()
		return
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(target):
		return
	var c := get_global_transform().affine_inverse() * (target.get_global_transform() * (target.size * 0.5))
	var r := maxf(target.size.x, target.size.y) * 0.5
	if target.size.x > target.size.y * 1.8:
		r = target.size.y * 0.9
	var all := clampf(minf(_t * 4.0, (DUREE - _t) * 2.0), 0.0, 1.0)
	for k in 2:
		var u := fposmod(_t * 0.85 + k * 0.5, 1.0)
		draw_arc(c, r + 4.0 + u * 34.0, 0.0, TAU, 48, Color(1.0, 0.82, 0.24, (1.0 - u) * 0.95 * all), 8.0 * (1.0 - u * 0.5), true)
	# la flèche vient du milieu de l'écran : elle ne sort jamais du bord
	var side := 1.0 if c.y < size.y * 0.5 else -1.0
	var tip := c + Vector2(0, side * (r + 16.0 + absf(sin(_t * 4.4)) * 14.0))
	var pts := PackedVector2Array([tip, tip + Vector2(-26, side * 34), tip + Vector2(-10, side * 34), tip + Vector2(-10, side * 72), tip + Vector2(10, side * 72), tip + Vector2(10, side * 34), tip + Vector2(26, side * 34)])
	var out := pts.duplicate()
	out.append(tip)
	draw_colored_polygon(pts, Color(1.0, 0.82, 0.24, all))
	draw_polyline(out, Color(0.36, 0.22, 0.10, 0.9 * all), 4.0, true)
