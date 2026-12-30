class_name GaleriePanel
extends Panneau
## La vitrine de la Galerie : à gauche l'article tourne en vrai, sur nous s'il se porte ; à droite, tous ceux du rayon. Regarder et
## essayer ne coûte rien. Un achat se confirme toujours, prix écrit, et le code des parents passe avant Google.

signal wanted(article: String)       ## l'acheter
signal tried(article: String)        ## l'essayer sur soi, dans la salle
signal fetched(article: String)      ## l'avoir aussi sur cette île
signal restored                      ## retrouver ses achats

const MES := "mes"
const FILTRES := [["", "Tous"], ["classique", "Classiques"], ["rare", "Rares"], ["epique", "Épiques"], ["legendaire", "Légendaires"]]
const CARTE := Vector2(170, 214)

var tab := "vetements"
var rarity := ""
var sel := ""
var caisse: Caisse                   ## la caisse, ou rien (essais, aperçus)
var in_room := true                  ## on est dans la Galerie : on peut essayer sur soi

var _tabs: HBoxContainer
var _filters: HBoxContainer
var _sc: ScrollContainer
var _grid: GridContainer
var _list: VBoxContainer             ## « Mes achats » : des lignes plutôt que des cases
var _stage: Control
var _view: SubViewportContainer
var _vp: SubViewport
var _cam: Camera3D
var _sun: DirectionalLight3D
var _shown := {}                     ## ce que l'on voit : voir Etalage.whole
var _pivot: Node3D
var _back: MeshInstance3D
var _round: ShaderMaterial
var _base: Node3D
var _turn := 0.35
var _held := 0.0
var _t := 0.0
var _name: Label
var _what: Label
var _desc: Label
var _price: Label
var _note: Label
var _buy: Bouton
var _try: Bouton
var _said := 0.0


class Carte:
	extends Case
	## Une case de la Galerie : l'image, le nom, et le prix sur un ruban de la couleur de la rareté.
	var nom := ""
	var prix := ""
	var hue := Color.WHITE
	var stars := 1
	var owned := false

	func _draw_case() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-4)
		draw_style_box(Style.box(Color.WHITE, 26, 0, 0, 5 if selected else 3, Style.LAVANDE if selected else hue.lerp(Style.SABLE, 0.35)), r)
		var pic := Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, 100))
		if tex and tex.get_width() > tex.get_height():
			draw_texture_rect(tex, pic, false)
		else:
			draw_style_box(Style.box(hue.lerp(Color("#2f2958"), 0.5), 20, 0, 0), pic)
			if tex:
				draw_texture_rect(tex, Rect2(pic.get_center() - Vector2(34, 34), Vector2(68, 68)), false)
		for k in stars:
			draw_texture_rect(Style.icon("etoile"), Rect2(pic.position + Vector2(6 + 17 * k, 6), Vector2(16, 16)), false, hue)
		var fs := 19
		var w := r.size.x - 14.0
		var lines := Style.F_FORT.get_multiline_string_size(Langue.t(nom), HORIZONTAL_ALIGNMENT_CENTER, w, fs, 2).y
		draw_multiline_string(Style.F_FORT, Vector2(r.position.x + 7, pic.end.y + 2 + Style.F_FORT.get_ascent(fs) + maxf(0.0, (54.0 - lines) * 0.5)), Langue.t(nom), HORIZONTAL_ALIGNMENT_CENTER, w, fs, 2, Style.NUIT)
		var tag := Rect2(r.position + Vector2(8, r.size.y - 38), Vector2(r.size.x - 16, 30))
		draw_style_box(Style.box(Style.MENTHE if owned else hue, 15, 0, 0), tag)
		var t := "À toi" if owned else prix
		draw_string(Style.F_TITRE, Vector2(tag.position.x, tag.get_center().y + 7), Langue.t(t), HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, 21, Color.WHITE)


func _init(first := "") -> void:
	super("La Galerie des Merveilles", Vector2(1500, 690))
	if first != "":
		tab = first


func _build() -> void:
	_stage = Control.new()
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.draw.connect(_draw_stage)
	body.add_child(_stage)
	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.name = "Apercu"
	_view.gui_input.connect(_spin)
	body.add_child(_view)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.add_child(_vp)
	_cam = Camera3D.new()
	_cam.fov = 28.0
	_vp.add_child(_cam)
	_back = Etalage.backdrop(_cam, Style.LAVANDE, 1.52)
	_round = ShaderMaterial.new()
	_round.shader = preload("res://shaders/coins_ronds.gdshader")
	_view.material = _round
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e9e2ff")
	env.environment.ambient_light_energy = 0.66
	_vp.add_child(env)
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color("#fff0d8")
	_sun.light_energy = 1.05
	_sun.rotation_degrees = Vector3(-38, 34, 0)
	_vp.add_child(_sun)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	_name = Style.title("", 30)
	_what = Style.label("", 21, Style.CORAIL, Style.F_FORT)
	_desc = Style.label("", 21, Style.NUIT_DOUX)
	_price = Style.title("", 34, Style.NUIT)
	_note = Style.label("", 20, Style.NUIT_DOUX, Style.F_FORT)
	for l: Label in [_name, _what, _desc, _price, _note]:
		l.mouse_filter = MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		body.add_child(l)
	for l: Label in [_desc, _note]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_buy = Bouton.pill("Acheter", Style.CORAIL, "", 25)
	_buy.name = "Acheter"
	_buy.pressed.connect(_on_buy)
	body.add_child(_buy)
	_try = Bouton.pill("Essayer", Style.LAVANDE, "miroir", 25)
	_try.name = "Essayer"
	_try.pressed.connect(func() -> void: tried.emit(sel))
	body.add_child(_try)
	_tabs = HBoxContainer.new()
	_tabs.name = "Rayons"
	_tabs.add_theme_constant_override("separation", 8)
	body.add_child(_tabs)
	_filters = HBoxContainer.new()
	_filters.name = "Raretes"
	_filters.add_theme_constant_override("separation", 6)
	body.add_child(_filters)
	_sc = Panneau.scroll()
	_sc.name = "Defilement"
	body.add_child(_sc)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = MOUSE_FILTER_PASS
	_sc.add_child(box)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	box.add_child(_grid)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_list)
	if caisse:
		caisse.changed.connect(refresh)
		caisse.said.connect(say)
	refresh()
	_layout.call_deferred()              # les textes qui passent à la ligne ne connaissent leur largeur qu'ensuite


func show_tab(t: String) -> void:
	tab = t
	sel = ""
	_sc.scroll_vertical = 0
	refresh()


func _shelf() -> Array:
	if tab == MES:
		return Galerie.all().filter(func(a: Dictionary) -> bool: return not a.has("piecettes") and Galerie.has(a.id))
	return Galerie.shelf(tab, rarity)


func refresh() -> void:
	## Relit tout : onglets, filtres, cases, fiche. La sélection et la place dans la liste restent.
	_show_tabs()
	for c in _grid.get_children() + _list.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var list := _shelf()
	if not list.any(func(a: Dictionary) -> bool: return a.id == sel):
		sel = list[0].id if not list.is_empty() else ""
	for a: Dictionary in list:
		var c := Carte.new(CARTE)
		c.set_meta("id", a.id)
		c.name = "Carte_" + String(a.id)
		c.nom = a.nom if not a.has("piecettes") else "%s\n%s" % [a.nom, group(int(a.piecettes))]
		c.prix = Galerie.price(a.id)
		c.hue = Color(Galerie.rarity(a.id)[1])
		c.stars = Galerie.data().raretes.keys().find(a.rarete) + 1
		c.owned = Galerie.has(a.id) and not a.has("piecettes")
		c.tex = picture(a.id)
		c.selected = a.id == sel
		c.pressed.connect(func() -> void: choose(a.id))
		_grid.add_child(c)
	if tab == MES:
		_mine()
	elif list.is_empty():
		_line("Rien de cette rareté dans ce rayon.", 24)
	_show_sheet()
	_layout()


static func group(n: int) -> String:
	## 62000 -> « 62 000 »
	var s := str(n)
	return s if n < 1000 else s.left(-3) + "\u202f" + s.right(3)


static func picture(id: String) -> Texture2D:
	var p := "res://assets/icons/galerie/%s.png" % Galerie.fiche(id).get("image", id)
	return load(p) if ResourceLoader.exists(p) else Style.icon("eclat")


func _show_tabs() -> void:
	for c in _tabs.get_children() + _filters.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	for d: Array in Galerie.data().rayons + [[MES, "Mes achats", "sac"]]:
		var b: Bouton
		if d[0] == tab:
			b = Bouton.pill(d[1], Style.LAVANDE, d[2], 23)
			b.icon_size = 34.0
			b.custom_minimum_size = Vector2(b._fit().x - 10, 64)
		else:
			b = Bouton.disc(d[2], 64.0, Style.SABLE, Style.NUIT_DOUX)
			b.pressed.connect(func() -> void: show_tab(d[0]))
		b.set_meta("tab", d[0])
		_tabs.add_child(b)
	if tab == MES:
		return
	for f: Array in FILTRES:
		var hue := Color(Galerie.data().raretes[f[0]][1]) if f[0] != "" else Style.NUIT_DOUX
		var on: bool = f[0] == rarity
		var b := Bouton.pill(f[1], hue if on else Color("#efe6da"), "", 20)
		b.ink = Color.WHITE if on else hue.darkened(0.15)
		b.custom_minimum_size = Vector2(b._fit().x - 26, 50)
		b.set_meta("rarete", f[0])
		b.pressed.connect(func() -> void:
			rarity = f[0]
			_sc.scroll_vertical = 0
			refresh())
		_filters.add_child(b)


func choose(id: String) -> void:
	sel = id
	for c: Carte in _grid.get_children():
		c.selected = c.get_meta("id") == id
	_show_sheet()
	_layout()


# --- la fiche ---------------------------------------------------------------------------------------------------------------------

func _show_sheet() -> void:
	var a := Galerie.fiche(sel)
	for c: Control in [_name, _what, _desc, _price, _buy, _try]:
		c.visible = not a.is_empty()
	_show_piece(a)
	if a.is_empty():
		_price.text = ""
		if _said <= 0.0:
			_note.text = "Opaline garde la page prête."
		return
	var r := Galerie.rarity(sel)
	_name.text = a.nom
	_what.text = "%s  ·  %s" % [a.genre if not a.has("piecettes") else group(int(a.piecettes)) + " piécettes", r[0]]
	_what.add_theme_color_override("font_color", Color(r[1]).darkened(0.12))
	_desc.text = a.desc
	var own := Galerie.has(sel) and not a.has("piecettes")
	_price.text = "" if own else Galerie.price(sel)
	_try.visible = in_room and a.has("tenue") and not own
	var b := _button(a, own)
	_buy.set_text(b[0])
	_buy.color = b[1]
	_buy.enabled = b[2]
	_buy.set_meta("quoi", b[3])
	_buy.visible = b[0] != ""
	if _said <= 0.0:
		_note.text = b[4]
		_note.add_theme_color_override("font_color", Style.NUIT_DOUX)


func _button(a: Dictionary, own: bool) -> Array:
	## [texte, couleur, actif, ce qu'il fait, petite ligne dessous]
	if own:
		if a.has("tenue"):
			return ["", Style.MENTHE, true, "", "Il est à toi : ouvre ton dressing, à la maison."]
		if Jeu.away() or Vitrine.here() and a.has("objet"):
			return ["", Style.MENTHE, true, "", "Dans ta réserve." if Vitrine.here() else "À toi. Il t'attend sur ton île."]
		if a.has("bete"):
			var here_: bool = Compagnons.all().any(func(p: Dictionary) -> bool: return p.e == a.bete)
			return ["" if here_ else "Le faire venir", Style.MENTHE, true, "venir", "Il vit déjà avec toi." if here_ else "À toi, et il n'est pas encore venu ici."]
		var n := Galerie.around(a.objet)
		return ["" if n > 0 else "Le recevoir ici", Style.MENTHE, true, "venir", "Dans ta réserve, ou déjà posé chez toi." if n > 0 else "À toi, et il n'est pas encore sur cette île."]
	if caisse == null or caisse.state in [Caisse.Etat.ABSENTE, Caisse.Etat.FERMEE]:
		return ["Bientôt", Color("#b9b0c8"), true, "bientot", "La caisse n'est pas encore ouverte. Regarder et essayer, c'est déjà possible, et c'est gratuit."]
	if caisse.busy == sel:
		return ["Un instant…", Color("#b9b0c8"), false, "", "Google Play s'occupe du paiement."]
	if caisse.waiting.has(sel):
		return ["En attente", Color("#b9b0c8"), false, "", "Ton paiement n'est pas encore fini. L'article arrivera tout seul."]
	match caisse.state:
		Caisse.Etat.OUVRE:
			return ["Un instant…", Color("#b9b0c8"), false, "", "On ouvre la caisse."]
		Caisse.Etat.HORS_LIGNE:
			return ["Réessayer", Style.LAVANDE, true, "ouvrir", "Pas de réseau. Tu peux tout regarder en attendant."]
	if not Galerie.prices.has(sel):
		return ["Bientôt", Color("#b9b0c8"), true, "bientot", "Cet article n'est pas encore en vente."]
	return ["Acheter", Style.CORAIL, caisse.busy == "", "acheter", "Elles iront dans cette partie, une fois." if a.has("piecettes") else "Une fois acheté, il est à toi dans toutes tes îles."]


func _on_buy() -> void:
	match String(_buy.get_meta("quoi", "")):
		"acheter":
			_said = 0.0             # la phrase d'avant (« les achats sont fermés ») ne reste pas derrière la question
			_show_sheet()
			wanted.emit(sel)
		"venir":
			fetched.emit(sel)
		"ouvrir":
			caisse.start()
		"bientot":
			say("Les achats ouvriront avec la version du Google Play. Rien n'est à payer pour l'instant.", true)


func say(text: String, good: bool) -> void:
	_said = 6.0
	_note.text = text
	_note.add_theme_color_override("font_color", Color("#2f8f73") if good else Color("#b8483c"))
	if not good:
		Son.play("refus", -8.0)
	_layout()


func cheer() -> void:
	## C'est à nous : l'aperçu fait la fête.
	var e := Eclat.make("gerbe", 0.7, Color("#ffe08a"), Color("#ff9fd0"), 30)
	_vp.add_child(e)
	var t := e.create_tween()
	t.tween_interval(3.0)
	t.tween_callback(e.queue_free)
	if _shown.has("avatar"):
		(_shown.avatar as Avatar).play_action("happy")
	if _shown.has("bete"):
		(_shown.bete as Bete).hop(4)
	Son.play("bravo", -4.0)


# --- mes achats --------------------------------------------------------------------------------------------------------------------

func _line(t: String, px := 21, col := Style.NUIT_DOUX) -> Label:
	var l := Style.label(t, px, col, Style.F_FORT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = MOUSE_FILTER_IGNORE
	_list.add_child(l)
	return l


func _mine() -> void:
	## Ce que l'on a acheté, avec la date, le prix et le numéro de commande de Google.
	var h := Galerie.history()
	if Vitrine.here():
		_line("Sur l'île terminée, tout est à essayer. Rien n'a été acheté.", 23)
	elif h.is_empty():
		_line("Tu n'as rien acheté ici. Tout ce que tu prendras sera noté sur cette page.", 24)
	else:
		_list.add_child(Style.title("Historique", 25))
		for x: Array in h:
			var d := Time.get_datetime_dict_from_unix_time(int(float(x[0]) / 1000.0) + Time.get_time_zone_from_system().bias * 60)
			var a := Galerie.fiche(x[1])
			_line("%02d/%02d/%d  ·  %s  ·  %s%s\nCommande %s" % [d.day, d.month, d.year, a.get("nom", x[1]), Galerie.euros(int(a.get("cents", 0))), "  ·  remboursé" if x[3] != "paye" else "", x[2]], 20)
	if caisse and caisse.state == Caisse.Etat.PRETE:
		var b := Bouton.pill("Retrouver mes achats", Style.CIEL, "refaire", 24)
		b.name = "Retrouver"
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.pressed.connect(func() -> void: restored.emit())
		_list.add_child(b)
		_line("Nouveau téléphone, ou jeu réinstallé ? Avec le même compte Google, tes articles reviennent.", 20)


# --- l'aperçu ----------------------------------------------------------------------------------------------------------------------

func _look() -> Dictionary:
	var l: Dictionary = Jeu.state.get("look", {})
	return l.duplicate(true) if not l.is_empty() else Avatar.default_look()


func _show_piece(a: Dictionary) -> void:
	if _shown.get("id", "") == a.get("id", ""):
		return
	for c in _pivot.get_children():
		_pivot.remove_child(c)
		c.queue_free()
	_shown = {}
	_stage.queue_redraw()
	if a.is_empty():
		return
	_shown = Etalage.whole(a, _look())
	_shown["id"] = a.id
	var n: Node3D = _shown.n
	_pivot.add_child(n)
	_pivot.position = Vector3.ZERO
	_turn = Etalage.facing(a)
	var walks: bool = _shown.get("marche", false)
	if _base:
		_base.queue_free()
	var hue := Color(Galerie.rarity(a.id)[1])
	_base = Etalage.podium(1.9 if walks else float(_shown.w), hue)
	_vp.add_child(_base)
	(_back.material_override as ShaderMaterial).set_shader_parameter("teinte", hue)
	if _shown.has("avatar"):
		(_shown.avatar as Avatar).apply_look((_shown.avatar as Avatar).look)
		(_shown.avatar as Avatar).set_expression("content")
		(_shown.avatar as Avatar).play_loop("walk" if walks else "idle", 0.0)
	Etalage.frame(_shown, a, _cam)


func _spin(e: InputEvent) -> void:
	if e is InputEventScreenDrag or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += e.relative.x * 0.012
		_held = 2.5


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	_held = maxf(0.0, _held - delta)
	if _said > 0.0:
		_said -= delta
		if _said <= 0.0:
			_show_sheet()
	if _shown.is_empty():
		return
	if _shown.get("marche", false):
		# un tour sur place : on voit ce que l'effet laisse derrière soi
		var a := _t * 1.15
		var n: Node3D = _shown.n
		n.position = Vector3(cos(a), 0, -sin(a)) * 0.62
		n.rotation.y = a + PI
	elif _shown.has("avatar"):
		_pivot.rotation.y = _turn + sin(_t * 0.5) * 0.35
	else:
		if _held <= 0.0:
			_turn += delta * (0.45 if not _shown.has("bete") else 0.0)
		_pivot.rotation.y = _turn + (sin(_t * 0.6) * 0.25 if _shown.has("bete") else 0.0)


func _draw_stage() -> void:
	var hue := Color(Galerie.rarity(sel)[1]) if sel != "" else Style.LAVANDE
	var r := Rect2(Vector2.ZERO, _stage.size)
	_stage.draw_style_box(Style.box(hue.lerp(Color.WHITE, 0.35), 36, 0, 0), r)


static func _tall(l: Label, w: float) -> float:
	return l.get_theme_font("font").get_multiline_string_size(Langue.t(l.text), HORIZONTAL_ALIGNMENT_LEFT, w, l.get_theme_font_size("font_size")).y


func _layout() -> void:
	super()
	if _grid == null:
		return
	var w := 452.0
	var h := body.size.y
	# les textes peuvent être agrandis dans les réglages, ou plus longs dans une autre langue : l'image leur laisse la place
	var k := Style.ts(100) / 100.0
	var name_h := 38.0 * k
	var what_h := 28.0 * k
	var desc_h := maxf(58.0, _tall(_desc, w - 12.0))
	var note_y := h + 8.0 - maxf(56.0, _tall(_note, w - 8.0))
	var by := note_y - 68.0
	var sh := clampf(by - name_h - what_h - desc_h - 8.0, 150.0, 312.0)
	_stage.position = Vector2(0, -10)
	_stage.size = Vector2(w, sh)
	_view.position = Vector2(8, -2)
	_view.size = Vector2(w - 16, sh - 16)
	_round.set_shader_parameter("taille", _view.size)
	var y := sh - 6.0
	_name.position = Vector2(0, y)
	_name.size = Vector2(w, name_h)
	_what.position = Vector2(0, y + name_h)
	_what.size = Vector2(w, what_h)
	_desc.position = Vector2(6, y + name_h + what_h)
	_desc.size = Vector2(w - 12, desc_h)
	_price.visible = _price.text != ""
	var row: Array = [_price, _try, _buy].filter(func(c: Control) -> bool: return c.visible)
	for b: Bouton in [_try, _buy]:
		b.custom_minimum_size = b._fit() - Vector2(18, 6)
		b.size = b.custom_minimum_size
	var pw := Style.F_TITRE.get_string_size(Langue.t(_price.text), HORIZONTAL_ALIGNMENT_LEFT, -1, Style.ts(34)).x
	_price.size = Vector2(pw + 6, 66)
	var total := 0.0
	for c: Control in row:
		total += c.size.x + 14.0
	var x := (w - total + 14.0) * 0.5
	for c: Control in row:
		c.position = Vector2(x, by)
		x += c.size.x + 14.0
	_note.position = Vector2(4, note_y)
	_note.size = Vector2(w - 8, h + 8.0 - note_y)
	var gx := w + 26.0
	_tabs.position = Vector2(gx, -10)
	_filters.position = Vector2(gx, 62)
	_filters.visible = tab != MES
	var top := 122.0 if tab != MES else 66.0
	_sc.position = Vector2(gx, top)
	_sc.size = Vector2(body.size.x - gx, h - top + 8.0)
	_grid.columns = maxi(1, int((_sc.size.x - 12.0 + 8.0) / (CARTE.x + 8.0)))
	_list.custom_minimum_size.x = _sc.size.x - 18.0
	_stage.queue_redraw()
