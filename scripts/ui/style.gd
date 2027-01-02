class_name Style
extends RefCounted
## Charte de l'interface : couleurs, polices, panneaux et boutons ronds et doux.

const NUIT := Color("#3b3560")
const NUIT_DOUX := Color("#6d6694")
const CREME := Color("#fff8ea")
const SABLE := Color("#f6e7cd")
const CORAIL := Color("#ff8d78")
const PECHE := Color("#ffc08a")
const SOLEIL := Color("#ffd166")
const MENTHE := Color("#6cc9ad")
const CIEL := Color("#8cc4f4")
const LAVANDE := Color("#8f7ee6")
const ROSE := Color("#f79ab5")

const F_TITRE := preload("res://assets/fonts/Fredoka-SemiBold.ttf")
const F_SOUS := preload("res://assets/fonts/Fredoka-Medium.ttf")
const F_TEXTE := preload("res://assets/fonts/Nunito-Bold.ttf")
const F_FORT := preload("res://assets/fonts/Nunito-ExtraBold.ttf")

static var _icons := {}
static var lost: Array[String] = []  ## les pictogrammes demandés qui n'existent pas : vide, sinon les essais échouent
static var _theme: Theme


static func game_name() -> String:
	## Le nom du jeu vient d'un seul endroit : les réglages du projet.
	return ProjectSettings.get_setting("application/config/name")


static func low(t: String) -> String:
	## Sans majuscule au début, pour finir une phrase ; les noms propres gardent la leur.
	return t.left(1).to_lower() + t.substr(1)


static func fill(t: String, words: Dictionary) -> String:
	## Remplit « {j} », « {a} »… et fait l'élision devant un prénom : « le potager d'Alix », « ce qu'Alix a posé ».
	for k: String in words:
		if de(String(words[k])).begins_with("d'"):
			t = t.replace("de {%s}" % k, "d'{%s}" % k).replace("que {%s}" % k, "qu'{%s}" % k)
	return t.format(words)


static func de(nom: String) -> String:
	## « de Mika », « d'Alix » : l'élision devant une voyelle.
	return ("d'" if nom.left(1).to_lower() in "aàâeéèêiîïoôuùûyh" else "de ") + nom


static func ts(px: int) -> int:
	return int(round(px * float(Settings.get_v("text_scale"))))


static func icon(n: String) -> Texture2D:
	if not _icons.has(n):
		var p := "res://assets/icons/%s.png" % n
		if not ResourceLoader.exists(p):     # mieux vaut une étoile qu'un trou ; les essais, eux, refusent la moindre image perdue
			push_error("Pictogramme inconnu : « %s »" % n)
			lost.append(n)
			p = "res://assets/icons/etoile.png"
		_icons[n] = load(p)
	return _icons[n]


static func tint_of(tex: Texture2D) -> Color:
	## Les pictogrammes sont blancs : on les teinte sur fond clair. Les vignettes d'objets gardent leurs couleurs.
	return LAVANDE if tex and String(tex.resource_path).get_base_dir().ends_with("icons") else Color.WHITE


static func box(col: Color, radius := 28, pad := 18, shadow := 10, border := 0, bcol := Color.WHITE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	s.set_content_margin_all(pad)
	s.anti_aliasing_size = 1.2
	if shadow > 0:
		s.shadow_color = Color(0.16, 0.13, 0.32, 0.22)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, shadow * 0.45)
	if border > 0:
		s.set_border_width_all(border)
		s.border_color = bcol
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = F_TEXTE
	t.default_font_size = 26
	t.set_color("font_color", "Label", NUIT)
	t.set_stylebox("panel", "Panel", box(CREME))
	t.set_stylebox("panel", "PanelContainer", box(CREME))
	# barre de défilement discrète
	var grab := box(Color(NUIT, 0.28), 6, 0, 0)
	var track := box(Color(NUIT, 0.07), 6, 5, 0)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(k, "VScrollBar", grab)
	t.set_stylebox("scroll", "VScrollBar", track)
	# curseurs
	var bar := box(Color(NUIT, 0.16), 8, 0, 0)
	bar.content_margin_top = 8
	bar.content_margin_bottom = 8
	var fill := box(LAVANDE, 8, 0, 0)
	fill.content_margin_top = 8
	fill.content_margin_bottom = 8
	t.set_stylebox("slider", "HSlider", bar)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	var knob := _disc(44, Color.WHITE, LAVANDE)
	for k in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(k, "HSlider", knob)
	# champ de texte
	t.set_stylebox("normal", "LineEdit", box(Color.WHITE, 22, 18, 0, 4, SABLE))
	t.set_stylebox("focus", "LineEdit", box(Color.WHITE, 22, 18, 0, 4, LAVANDE))
	t.set_color("font_color", "LineEdit", NUIT)
	t.set_color("font_placeholder_color", "LineEdit", Color(NUIT, 0.38))
	t.set_color("caret_color", "LineEdit", LAVANDE)
	t.set_font("font", "LineEdit", F_SOUS)
	t.set_font_size("font_size", "LineEdit", 34)
	_theme = t
	return t


static func _disc(d: int, a: Color, ring: Color) -> ImageTexture:
	var im := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var c := (d - 1) * 0.5
	for y in d:
		for x in d:
			var r := Vector2(x - c, y - c).length()
			var col := a if r < c - 6.0 else ring
			col.a = clampf(c - r + 0.5, 0.0, 1.0)
			im.set_pixel(x, y, col)
	return ImageTexture.create_from_image(im)


static func label(text: String, size := 26, col := NUIT, font: Font = F_TEXTE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", ts(size))
	l.add_theme_color_override("font_color", col)
	l.set_meta("px", size)
	return l


static func rescale(root: Node) -> void:
	## Le réglage « Taille du texte » vient de changer : les textes déjà affichés suivent aussitôt.
	for l: Label in root.find_children("*", "Label", true, false):
		if l.has_meta("px"):
			l.add_theme_font_size_override("font_size", ts(int(l.get_meta("px"))))


static func title(text: String, size := 40, col := NUIT) -> Label:
	return label(text, size, col, F_TITRE)


static func safe_margins(c: Control) -> Vector4:
	## Marges à respecter (encoche, coins arrondis), en unités d'interface : gauche, haut, droite, bas.
	var win := DisplayServer.window_get_size()
	if win.x <= 0 or not OS.has_feature("mobile"):
		return Vector4(26, 18, 26, 20)
	var safe := DisplayServer.get_display_safe_area()
	var vis := c.get_viewport_rect().size
	var k := vis.x / float(win.x)
	return Vector4(maxf(26.0, safe.position.x * k + 10.0), maxf(18.0, safe.position.y * k + 6.0), maxf(26.0, (win.x - safe.end.x) * k + 10.0), maxf(20.0, (win.y - safe.end.y) * k + 6.0))
