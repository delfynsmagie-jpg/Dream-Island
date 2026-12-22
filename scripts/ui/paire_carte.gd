class_name PaireCarte
extends Case
## Une carte du jeu des paires : elle se retourne sur elle-même.

var id := ""
var up := false
var done := false

var _k := 0.0
var _glow := 0.0


func _init(i := "") -> void:
	super(Vector2(100, 100))
	id = i
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	var want := 1.0 if up else 0.0
	if _k != want or done and _glow < 1.0:
		_k = move_toward(_k, want, delta * 5.0)
		_glow = move_toward(_glow, 1.0 if done else 0.0, delta * 3.0)
		queue_redraw()


func _draw() -> void:
	var front := _k > 0.5
	var w := absf(cos(_k * PI))
	draw_set_transform(Vector2(size.x * 0.5 * (1.0 - w), 0), 0.0, Vector2(maxf(w, 0.02), 1.0))
	var r := Rect2(Vector2.ZERO, size).grow(-3)
	if front:
		draw_style_box(Style.box(Color.WHITE.lerp(Color("#e3f7ec"), _glow), 22, 0, 0, 4, Style.SABLE.lerp(Style.MENTHE, _glow)), r)
		var d := minf(r.size.x, r.size.y) - 18.0
		draw_texture_rect(Db.icon(id), Rect2(r.get_center() - Vector2.ONE * d * 0.5, Vector2.ONE * d), false)
	else:
		draw_style_box(Style.box(Style.LAVANDE, 22, 0, 0, 4, Style.LAVANDE.lightened(0.35)), r)
		var d := minf(r.size.x, r.size.y) * 0.48
		draw_texture_rect(Style.icon("etoile"), Rect2(r.get_center() - Vector2.ONE * d * 0.5, Vector2.ONE * d), false, Color(1, 1, 1, 0.55))
	draw_set_transform(Vector2.ZERO)
