class_name ProfilPanel
extends Panneau
## Profil du joueur : portrait vivant, titre, phrase, anniversaire et chiffres de l'île.

const MOIS := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
const FONDS := [["#ffd9b0", "#ff9f8a"], ["#c8ecff", "#7fb7f0"], ["#d9f5dc", "#6cc9ad"], ["#e6dcff", "#8f7ee6"], ["#ffe6a8", "#f7b531"], ["#ffd6e4", "#f79ab5"], ["#4a4378", "#2b2650"], ["#cfd8e6", "#8a9ab8"]]

var _view: SubViewportContainer
var _vp: SubViewport
var _avatar: Avatar
var _frame: Control
var _sc: ScrollContainer
var _list: VBoxContainer
var _t := 0.0
var _turn := 0.0


func _init() -> void:
	super("Mon profil", Vector2(1240, 680))


func _build() -> void:
	_frame = Control.new()
	_frame.mouse_filter = MOUSE_FILTER_IGNORE
	_frame.draw.connect(_draw_frame)
	body.add_child(_frame)
	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.name = "Portrait"
	_view.gui_input.connect(_spin)
	body.add_child(_view)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.add_child(_vp)
	var cam := Camera3D.new()
	cam.fov = 28.0
	cam.position = Vector3(0, 0.78, 3.7)
	_vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3(0, 0.66, 0))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e4e6ff")
	env.environment.ambient_light_energy = 0.62
	_vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 1.05
	sun.rotation_degrees = Vector3(-38, 34, 0)
	_vp.add_child(sun)
	_avatar = Avatar.new()
	_vp.add_child(_avatar)
	_avatar.apply_look(Jeu.state.look)
	_avatar.play_loop("idle", 0.0)
	_avatar.set_expression("content", 9999.0)
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_list)
	_fill()


func _layout() -> void:
	super()
	if _frame == null:
		return
	var w := 372.0
	_frame.position = Vector2.ZERO
	_frame.size = Vector2(w, body.size.y)
	_view.position = Vector2(8, 8)
	_view.size = Vector2(w - 16, body.size.y - 96)
	_sc.position = Vector2(w + 26, 0)
	_sc.size = Vector2(body.size.x - w - 26, body.size.y)
	_frame.queue_redraw()


func _draw_frame() -> void:
	var r := Rect2(Vector2.ZERO, _frame.size)
	var c: Array = FONDS[int(Jeu.state.profil.get("fond", 0)) % FONDS.size()]
	_frame.draw_style_box(Style.box(Color(c[1]), 34, 0, 0), r)
	_frame.draw_style_box(Style.box(Color(c[0]), 28, 0, 0), Rect2(Vector2(8, 8), Vector2(r.size.x - 16, r.size.y - 92)))
	for k in 9:
		var p := Vector2(30.0 + fposmod(k * 137.5, r.size.x - 60.0), 26.0 + fposmod(k * 71.3, r.size.y * 0.55))
		_frame.draw_texture_rect(Style.icon("etoile"), Rect2(p, Vector2.ONE * (12 + k % 3 * 7)), false, Color(1, 1, 1, 0.35))
	var dark: bool = Color(c[1]).get_luminance() < 0.25
	var ink := Color.WHITE if dark else Style.NUIT
	var n: String = Jeu.state.name
	var fs := 32
	var w := Style.F_TITRE.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_frame.draw_string(Style.F_TITRE, Vector2((r.size.x - w) * 0.5, r.size.y - 46), n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
	var t := title_of()
	w = Style.F_FORT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	_frame.draw_string(Style.F_FORT, Vector2((r.size.x - w) * 0.5, r.size.y - 18), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(ink, 0.85))


static func title_of() -> String:
	var t: String = Jeu.state.profil.get("titre", "")
	return t if t != "" else String(Db.niveaux[Jeu.level() - 1].titre)


func _spin(e: InputEvent) -> void:
	if e is InputEventScreenDrag or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += e.relative.x * 0.012


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	if _avatar:
		_avatar.rotation.y = _turn + sin(_t * 0.5) * 0.12


static func summary() -> Array:
	## Chiffres du profil : [[icône, texte, valeur], …]. Les mêmes sont montrés aux amis en visite.
	var s: Dictionary = Jeu.state
	var r := Progres.reputation()
	return [
		["etoile", "Niveau", "%d, %s" % [Jeu.level(), Db.niveaux[Jeu.level() - 1].titre]],
		["eclat", "Éclats", str(int(s.eclats)) + ("" if Jeu.level() >= Jeu.LEVEL_MAX else " / %d" % Jeu.threshold(Jeu.level() + 1))],
		["calendrier", "Île née le", _date(String(s.created))],
		["chrono", "Jours passés ici", str(int(s.stats.days))],
		["mairie", "Réputation", "%d étoile%s sur 5" % [int(r.etoiles), "s" if int(r.etoiles) > 1 else ""]],
		["tete", "Commerçants", "%d sur %d" % [Habitants.order().filter(func(w: String) -> bool: return Habitants.state(w) != "").size() + 1, Habitants.order().size() + 1]],
		["maison", "Villageois", "%d sur %d" % [Residents.count(), Residents.MAX]],
		["maison", "Bâtiments construits", str(Progres.value("calc:batiments"))],
		["poisson", "Poissons découverts", _of("poissons")], ["insecte", "Insectes découverts", _of("insectes")], ["fossile", "Fossiles découverts", _of("fossiles")],
		["meuble", "Meubles collectionnés", _of("meubles")], ["cintre", "Vêtements", _of("vetements")],
		["medaille", "Succès", "%d sur %d" % [Db.succes.keys().filter(func(id: String) -> bool: return s.succes.has(id)).size(), Db.succes.size()]],
	]


static func _of(c: String) -> String:
	var v := Progres.count_of(c)
	return "%d sur %d" % [v.x, v.y]


static func _date(iso: String) -> String:
	## « 2026-12-22T18:00:00 » -> « 22 décembre 2026 »
	var p := iso.get_slice("T", 0).split("-")
	return "%d %s %s" % [int(p[2]), MOIS[clampi(int(p[1]) - 1, 0, 11)], p[0]] if p.size() == 3 else "un matin"


func _fill() -> void:
	var keep := _sc.scroll_vertical
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var p: Dictionary = Jeu.state.profil
	_edit("Prénom", String(Jeu.state.name), "profil", _name)
	_edit("Titre", title_of(), "medaille", _title)
	_edit("Phrase", String(p.get("phrase", "")) if String(p.get("phrase", "")) != "" else "Quelques mots sur toi", "message", _phrase)
	var a: Array = Jeu.state.get("anniversaire", [])
	_edit("Anniversaire", "%d %s" % [int(a[1]), MOIS[int(a[0]) - 1]] if a.size() == 2 else "Jour et mois, jamais l'année", "gateau", _birthday)
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 6)
	f.add_child(_cap("Fond"))
	for k in FONDS.size():
		var c := Case.new(Vector2(56, 56))
		c.swatch.assign([Color(FONDS[k][0]), Color(FONDS[k][1])])
		c.selected = k == int(p.get("fond", 0))
		c.pressed.connect(func() -> void:
			p["fond"] = k
			_frame.queue_redraw()
			_fill())
		f.add_child(c)
	_list.add_child(f)
	for l: Array in summary():
		_list.add_child(_stat(l))
	_sc.set_deferred("scroll_vertical", keep)


func _cap(t: String) -> Label:
	var l := Style.label(t, 22, Style.NUIT_DOUX, Style.F_FORT)
	l.custom_minimum_size.x = 190
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	return l


func _edit(t: String, value: String, ic: String, f: Callable) -> void:
	var c := Tuile.new(Vector2(_sc.size.x - 16 if _sc.size.x > 100 else 720.0, 84), value, t, Style.icon(ic), Style.LAVANDE)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.set_meta("id", t)
	c.pressed.connect(f)
	_list.add_child(c)


func _stat(l: Array) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	var i := TextureRect.new()
	i.texture = Style.icon(l[0])
	i.modulate = Style.LAVANDE
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.custom_minimum_size = Vector2(36, 36)
	i.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(i)
	var a := Style.label(l[1], 23, Style.NUIT_DOUX)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(a)
	var b := Style.label(l[2], 23, Style.NUIT, Style.F_FORT)
	b.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(b)
	var pad := Control.new()
	pad.custom_minimum_size.x = 14
	h.add_child(pad)
	return h


func _name() -> void:
	var p := SaisiePanel.new("Prénom", String(Jeu.state.name), "Ton prénom ou un surnom", 14, "C'est ainsi que les habitants t'appelleront. Évite ton nom de famille.")
	p.check = func(t: String) -> String: return "Il faut au moins une lettre" if t == "" else Filtre.refuse(t)
	p.written.connect(func(t: String) -> void:
		Jeu.state.name = t
		_frame.queue_redraw()
		_fill())
	add_child(p)


func _phrase() -> void:
	var p := SaisiePanel.new("Phrase", String(Jeu.state.profil.get("phrase", "")), "J'aime les orages d'été", 60, "Visible par tes amis. Pas d'adresse ni de numéro.")
	p.check = Filtre.refuse
	p.written.connect(func(t: String) -> void:
		Jeu.state.profil["phrase"] = t
		_fill())
	add_child(p)


func _title() -> void:
	var p := ChoixPanel.new("Ton titre", "Les titres se gagnent avec les niveaux et les succès.")
	var list := [String(Db.niveaux[Jeu.level() - 1].titre)] + Progres.titles()
	for k in list.size():
		var t: String = list[k]
		p.options.append([t, "Titre de ton niveau" if k == 0 else "Gagné avec un succès", "etoile" if k == 0 else "medaille", func() -> void:
			Jeu.state.profil["titre"] = "" if k == 0 else t
			_frame.queue_redraw()
			_fill()])
	add_child(p)


func _birthday() -> void:
	var p := DatePanel.new(Jeu.state.get("anniversaire", []))
	p.picked.connect(func(d: Array) -> void:
		Jeu.state["anniversaire"] = d
		_fill())
	add_child(p)
