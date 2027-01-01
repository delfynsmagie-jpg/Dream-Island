class_name EcranVille
extends Control
## L'image du grand panneau, à l'entrée de Belle-Étoile : l'heure, la date, qui est là, ce qui se joue en ce moment et ce qui vient.
## On ne la redessine que lorsqu'un mot change.

const SIZE := Vector2i(880, 500)
const FOND := Color("#2a2352")
const FOND_B := Color("#423893")
const VERT := Color("#2f9e78")
const JAUNE := Color("#f4b93c")

var time := ""
var day := ["", ""]                  ## « vendredi », « 1er janvier »
var people := 1
var now := {}                        ## {nom, note, icone} ; vide : rien pour l'instant
var soon := {}
var sky: Texture2D
var sky_tint := Color.WHITE


func _init() -> void:
	size = SIZE
	mouse_filter = MOUSE_FILTER_IGNORE


func key() -> String:
	## Ce qui est écrit : la même clé, la même image.
	return "%s|%s|%d|%s|%s|%s" % [time, day, people, now, soon, TranslationServer.get_locale()]


func _fit(f: Font, t: String, big: int, w: float, least := 24) -> int:
	var full := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	return big if full <= w else maxi(least, int(floorf(big * w / full)))


func _draw() -> void:
	var S := Vector2(SIZE)
	draw_rect(Rect2(Vector2.ZERO, S), FOND)
	for k in 24:
		draw_rect(Rect2(0, S.y * k / 24.0, S.x, S.y / 24.0 + 1.0), FOND_B.lerp(FOND, k / 23.0))
	# de petites étoiles, toujours aux mêmes endroits
	for k in 26:
		var p := Vector2(fposmod(k * 211.7 + 37.0, S.x), fposmod(k * 97.3 + 11.0, 150.0))
		draw_circle(p, 1.6 + (k % 3) * 0.8, Color(1, 1, 1, 0.20 + 0.10 * (k % 4)), true, -1, true)
	# l'heure, en très grand
	draw_string(Style.F_TITRE, Vector2(34, 128), time, HORIZONTAL_ALIGNMENT_LEFT, -1, 134, Color.WHITE)
	var right := S.x - 34.0
	if sky:
		draw_texture_rect(sky, Rect2(right - 96.0, 18.0, 92.0, 92.0), false, sky_tint)
		right -= 118.0
	var x0 := 34.0 + Style.F_TITRE.get_string_size(time, HORIZONTAL_ALIGNMENT_LEFT, -1, 134).x + 30.0
	var w := right - x0
	for k in 2:
		var fs := _fit(Style.F_TITRE, day[k], 46, w)
		draw_string(Style.F_TITRE, Vector2(x0, 58.0 + 50.0 * k), day[k], HORIZONTAL_ALIGNMENT_RIGHT, w, fs, Color("#ffe3a0") if k == 0 else Color.WHITE)
	if people > 1:
		var t := Langue.t("%d joueurs en ville") % people
		draw_string(Style.F_FORT, Vector2(x0, 142.0), t, HORIZONTAL_ALIGNMENT_RIGHT, S.x - 34.0 - x0, _fit(Style.F_FORT, t, 30, S.x - 34.0 - x0), Color("#b9f0d6"))
	_row(Rect2(22, 160, S.x - 44, 158), VERT, Color.WHITE, Langue.t("En ce moment"), now, Langue.t("La ville est toute calme"))
	_row(Rect2(22, 328, S.x - 44, 158), JAUNE, Color("#3d2f63"), Langue.t("Bientôt"), soon, Langue.t("À demain !"))


func _row(r: Rect2, col: Color, ink: Color, head: String, e: Dictionary, none: String) -> void:
	draw_style_box(Style.box(col, 40, 0, 0), r)
	draw_style_box(Style.box(Color(1, 1, 1, 0.12), 34, 0, 0), Rect2(r.position + Vector2(6, 5), Vector2(r.size.x - 12, r.size.y * 0.42)))
	var x := r.position.x + 32.0
	var w := r.size.x - 64.0
	if not e.is_empty():
		var c := r.position + Vector2(r.size.y * 0.5 + 4.0, r.size.y * 0.5)
		draw_circle(c, 62.0, Color.WHITE, true, -1, true)
		draw_texture_rect(Style.icon(e.icone), Rect2(c - Vector2.ONE * 42.0, Vector2.ONE * 84.0), false, col.darkened(0.12))
		x = c.x + 84.0
		w = r.end.x - 28.0 - x
	draw_string(Style.F_FORT, Vector2(x, r.position.y + 36.0), head.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w, 27, Color(ink, 0.85))
	var t := Langue.t(String(e.get("nom", none)))
	var fs := _fit(Style.F_TITRE, t, 58, w, 34)
	draw_string(Style.F_TITRE, Vector2(x, r.position.y + 90.0), t, HORIZONTAL_ALIGNMENT_LEFT, w, fs, ink)
	var n := Langue.t(String(e.get("note", "")))
	draw_string(Style.F_FORT, Vector2(x, r.position.y + 134.0), n, HORIZONTAL_ALIGNMENT_LEFT, w, _fit(Style.F_FORT, n, 34, w), Color(ink, 0.95))
