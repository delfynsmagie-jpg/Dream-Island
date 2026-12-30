class_name Tuile
extends Case
## Grande carte tactile : image, titre, une ou deux lignes de texte. Se glisse dans une liste qui défile.

var title := ""
var text := ""
var color := Style.LAVANDE
var badge := 0
var wide := true                     ## image à gauche ; sinon image au-dessus du titre
var tone := Style.NUIT_DOUX          ## couleur de la petite ligne
var on := true                       ## faux : possible à lire, mais pas à choisir


func _init(s := Vector2(400, 118), t := "", d := "", ic: Texture2D = null, c := Style.LAVANDE) -> void:
	super(s)
	title = t
	text = d
	tex = ic
	color = c


func needed(w: float) -> float:
	## Hauteur qu'il faut pour tout écrire sur cette largeur : les textes peuvent être agrandis dans les réglages.
	var room := w - (124.0 if tex else 26.0) - 18.0
	var lines := Style.F_TEXTE.get_multiline_string_size(Langue.t(text), HORIZONTAL_ALIGNMENT_LEFT, room, Style.ts(20), 3).y if text != "" else 0.0
	return Style.ts(26) * 1.15 + lines + 20.0


func title_size(base: int, w: float) -> int:
	## Un titre trop long pour sa tuile s'écrit un peu plus petit, jamais coupé tant que c'est lisible.
	var full := Style.F_TITRE.get_string_size(Langue.t(title), HORIZONTAL_ALIGNMENT_LEFT, -1, base).x
	return base if full <= w else maxi(int(base * 0.72), int(floorf(base * w / full)))


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size).grow(-4)
	var ink := Style.NUIT if on else Color(Style.NUIT, 0.45)
	draw_style_box(Style.box(Color.WHITE if on else Color(Style.SABLE, 0.5), 28, 0, 0, 5 if selected else 3, Style.LAVANDE if selected else Color(Style.SABLE, 0.95)), r)
	var white: bool = tex != null and Style.tint_of(tex) != Color.WHITE
	if wide:
		var d := minf(r.size.y - 22.0, 92.0)
		var b := Rect2(r.position + Vector2(12, (r.size.y - d) * 0.5), Vector2(d, d))
		if tex:
			if white:
				draw_style_box(Style.box(color if on else Color(color, 0.4), 24, 0, 0), b)
				draw_texture_rect(tex, b.grow(-d * 0.20), false, Color.WHITE)
			else:
				draw_texture_rect(tex, b, false, Color(1, 1, 1, 1.0 if on else 0.4))
		var x := b.end.x + 16.0 if tex else r.position.x + 22.0
		var w := r.end.x - x - 14.0
		var fs := Style.ts(26)
		var ts_ := Style.ts(20)
		var lines := Style.F_TEXTE.get_multiline_string_size(Langue.t(text), HORIZONTAL_ALIGNMENT_LEFT, w, ts_, 3).y if text != "" else 0.0
		var y := r.position.y + (r.size.y - fs * 1.15 - lines) * 0.5 + fs * 0.92
		draw_string(Style.F_TITRE, Vector2(x, y), Langue.t(title), HORIZONTAL_ALIGNMENT_LEFT, w, title_size(fs, w), ink)
		if text != "":
			draw_multiline_string(Style.F_TEXTE, Vector2(x, y + ts_ * 1.25), Langue.t(text), HORIZONTAL_ALIGNMENT_LEFT, w, ts_, 3, Color(tone, 1.0 if on else 0.6))
		if mark != "":
			draw_circle(b.position + Vector2(8, 8), 17, Style.MENTHE if mark == "valider" else Style.CORAIL, true, -1, true)
			draw_texture_rect(Style.icon(mark), Rect2(b.position + Vector2(-4, -4), Vector2(24, 24)), false, Color.WHITE)
	else:
		var fs := Style.ts(24)
		var d := minf(r.size.y - fs * 1.4 - 26.0, 84.0)
		var c := Vector2(r.get_center().x, r.position.y + 14.0 + d * 0.5)
		if tex:
			if white:
				draw_circle(c, d * 0.5, color if on else Color(color, 0.4), true, -1, true)
				draw_texture_rect(tex, Rect2(c - Vector2.ONE * d * 0.30, Vector2.ONE * d * 0.60), false, Color.WHITE)
			else:
				draw_texture_rect(tex, Rect2(c - Vector2.ONE * d * 0.55, Vector2.ONE * d * 1.1), false, Color.WHITE)
		fs = title_size(fs, r.size.x - 10.0)
		var w := Style.F_TITRE.get_string_size(Langue.t(title), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(Style.F_TITRE, Vector2(c.x - w * 0.5, r.end.y - 16.0), Langue.t(title), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		if mark != "":
			draw_circle(r.position + Vector2(26, 26), 17, Style.MENTHE if mark == "valider" else Style.CORAIL, true, -1, true)
			draw_texture_rect(Style.icon(mark), Rect2(r.position + Vector2(14, 14), Vector2(24, 24)), false, Color.WHITE)
	if badge > 0:
		var p := Vector2(r.end.x - 14, r.position.y + 14)
		draw_circle(p, 17, Style.CORAIL, true, -1, true)
		var s := str(badge)
		var w := Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		draw_string(Style.F_TITRE, p + Vector2(-w * 0.5, 7), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
