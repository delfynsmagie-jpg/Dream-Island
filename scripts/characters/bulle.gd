class_name Bulle
extends Node3D
## Petite bulle au-dessus d'une tête (ou d'une boîte aux lettres) : une icône suffit pour comprendre.

static var _round: ImageTexture

var _back: Sprite3D
var _icon: Sprite3D
var _t := 0.0
var _on := 0.0


func _init() -> void:
	_back = _sprite(_disc(), Color("#fffaf0"), 0.0042, 0)
	_icon = _sprite(null, Style.NUIT_DOUX, 0.0021, 1)
	visible = false


func _sprite(tex: Texture2D, col: Color, px: float, prio: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.modulate = col
	s.pixel_size = px
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.render_priority = prio + 2
	s.no_depth_test = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	add_child(s)
	return s


static func _disc() -> Texture2D:
	if _round == null:
		var n := 80
		var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x - n * 0.5 + 0.5, (y - n * 0.44 + 0.5) * 1.08).length()
				var a := clampf(33.0 - d, 0.0, 1.0)
				# petite pointe vers le bas
				if y > n * 0.72 and absf(x - n * 0.5) < (n * 0.94 - y) * 0.55:
					a = 1.0
				im.set_pixel(x, y, Color(1, 1, 1, a * 0.95))
		_round = ImageTexture.create_from_image(im)
	return _round


func show_icon(tex: Texture2D, tint := Style.NUIT_DOUX, seconds := 2.4) -> void:
	_icon.texture = tex
	_icon.modulate = tint
	_icon.pixel_size = 0.155 / maxf(tex.get_width(), 1.0)
	_t = seconds
	visible = true


func hide_icon() -> void:
	_t = 0.0


func _process(delta: float) -> void:
	_t -= delta
	_on = move_toward(_on, 1.0 if _t > 0.0 else 0.0, delta * 6.0)
	visible = _on > 0.01
	scale = Vector3.ONE * (0.4 + 0.6 * ease(_on, 0.35)) * (0.001 if _on < 0.02 else 1.0)
