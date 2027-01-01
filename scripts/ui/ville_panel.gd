class_name VillePanel
extends LivrePanel
## Le programme de Belle-Étoile, en quatre pages : ce qui se passe et ce qui vient, tous les jeux, les boutiques, et le passeport de la ville.
## On l'ouvre au grand panneau, à l'entrée de la ville, ou depuis le téléphone. « Y aller » allume un chemin de lumière jusqu'à la porte.

signal show_place(p: Vector2, name_: String, icon: String)

const PAGES := [["maintenant", "En ce moment", "chrono"], ["jeux", "Tous les jeux", "jeu"], ["boutiques", "Les boutiques", "boutique"], ["passeport", "Passeport", "passeport"]]
const PLUS_TARD := 16                ## lignes de la première page : au-delà, on ne lit plus

var main_: Main

var _all := {}
var _t := 0.0
var _clock: Label


func _init(m: Main, page := "") -> void:
	super("Belle-Étoile", Vector2(1330, 684))
	main_ = m
	side_w = 470.0
	tabs = PAGES
	tab = page if page != "" else PAGES[0][0]
	_read()


func _build() -> void:
	_clock = Style.label("", 30, Style.NUIT, Style.F_TITRE)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(_clock)
	super()


func show_tab(t: String) -> void:
	tab = t
	_read()
	super(t)


func _read() -> void:
	_all.clear()
	var b := main_.board
	match tab:
		"maintenant":
			for o: Dictionary in b.waiting():
				_all[o.id] = {"id": o.id, "nom": o.nom, "tex": Style.icon(o.icone), "couleur": o.couleur, "heures": "%s attend des joueurs" % o.qui, "s": ["%d sur %d : rejoins la partie !" % [o.n, o.max], true, 0.0],
					"desc": "", "lignes": [[Style.icon("amis"), "%d joueur%s, %d au plus" % [o.n, "s" if o.n > 1 else "", o.max]]], "lieu": o.lieu, "repere": o.icone, "go": o.go}
			var n := 0
			for e: Dictionary in b.agenda():
				if n >= PLUS_TARD:
					break
				n += 1
				_all[e.id] = {"id": e.id, "nom": e.nom, "tex": Style.icon(e.icone), "couleur": e.couleur, "heures": "", "s": [e.note, e.ok and e.dans <= 0.0, 0.0], "desc": e.desc, "lignes": [], "lieu": e.lieu, "repere": e.icone}
		"jeux":
			for e: Dictionary in b.here():
				_all[e.id] = e
		"boutiques":
			for e: Dictionary in b.shops():
				_all[e.id] = e
		_:
			for h: String in Maisons.TOUTES:
				_all[h] = _stamp_sheet(h)


func _stamp_sheet(h: String) -> Dictionary:
	var x: Dictionary = Db.batiments[h]
	var got := Passeport.has(h)
	return {"id": h, "nom": x.nom, "tex": Style.icon(x.icone), "couleur": Affiche.tone_of(h), "heures": "Tamponné le %s" % Passeport.date_of(h) if got else "Pas encore de tampon", "s": ["", got, 0.0], "desc": x.desc,
		"lignes": [[Style.icon("valider"), "Ton tampon est là"] if got else [Style.icon("tampon"), Passeport.how(h)]], "lieu": main_.batiments.threshold(h) if Jeu.in_town() else Vector2.INF, "repere": x.icone, "tampon": true}


func entries(_t2: String) -> Array:
	return _all.keys().map(func(id: String) -> Dictionary: return {"id": id})


func new_cell(e: Dictionary) -> Case:
	var x: Dictionary = _all[e.id]
	if x.has("tampon"):
		return TamponCase.new(cell, x.nom, x.tex, x.couleur, x.s[1], String(e.id).hash())
	var c := Tuile.new(cell, x.nom, _words(x), x.tex, x.couleur)
	c.tone = Color("#2f8a68") if x.s[1] else Style.NUIT_DOUX
	return c


func _words(x: Dictionary) -> String:
	return x.s[0] if x.heures == "" else "%s\n%s" % [x.heures, x.s[0]]


func empty_text(_t2: String) -> String:
	return "Rien pour l'instant."


func sheet(id: String) -> Dictionary:
	if not _all.has(id):
		return {}
	var x: Dictionary = _all[id]
	var l := []
	if x.s[0] != "":
		l.append([Style.icon("chrono"), x.s[0], true, Style.MENTHE if x.s[1] else Style.CORAIL])
	l.append_array(x.lignes)
	var b := []
	if x.has("tampon"):
		var n := Passeport.count()
		l.append([Style.icon("cle"), "%d tampon%s sur %d. Au dernier, la ville t'offre sa clé d'or" % [n, "s" if n > 1 else "", Maisons.TOUTES.size()] if not Passeport.full() else "Passeport complet : la clé d'or est à toi !", true, Style.SOLEIL.darkened(0.08)])
	if x.has("go"):
		b.append(["Rejoindre", Style.MENTHE, "amis", func() -> void:
			close()
			(x.go as Callable).call(), true])
	if x.lieu != Vector2.INF and Jeu.in_town():
		b.append(["Y aller", Style.MENTHE if b.is_empty() else Style.CIEL, "guide", func() -> void:
			close()
			main_.trail.lead.call_deferred(x.lieu, x.nom, x.repere), true])
		if not main_.inside:
			b.append(["Voir sur la carte", Style.CIEL if b.size() < 2 else Style.LAVANDE, "carte", func() -> void:
				close()
				show_place.emit.call_deferred(x.lieu, x.nom, x.repere), true])
	return {"tex": x.tex, "teinte": x.couleur, "nom": x.nom, "sous": x.heures, "desc": x.desc, "lignes": l, "boutons": b}


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	if _clock and _clock.text != Clock.label():
		_clock.text = Clock.label()
		_place_clock()
	if _t < 2.0 or _grid == null:
		return
	_t = 0.0
	if tab == "passeport":
		return
	var was := _all.keys()
	_read()
	if _all.keys() != was:
		refresh()
		return
	for c: Case in _grid.get_children():
		if c is Tuile and c.has_meta("id"):
			var t := _words(_all[c.get_meta("id")])
			if (c as Tuile).text != t:
				(c as Tuile).text = t
				c.queue_redraw()


func _place_clock() -> void:
	if _clock == null:
		return
	_clock.reset_size()
	_clock.position = Vector2(card.size.x - _clock.size.x - 84.0, 34.0)


func _layout() -> void:
	if body and _grid:
		var w := maxf(320.0, body.size.x - side_w - 24.0 - 14.0)
		if tab == "passeport":
			cell = Vector2(floorf((w - 24.0) / 4.0), 176.0)
		else:
			cell = Vector2(w, maxf(104.0, Style.ts(26) * 1.2 + Style.ts(20) * (2.9 if tab != "maintenant" else 2.4) + 22.0))
		for c: Case in _grid.get_children():
			c.custom_minimum_size = cell
	super()
	_place_clock()


## Une page du passeport : un cadre en pointillés, puis, quand on y a joué, le tampon de la maison, un peu de travers comme un vrai.
class TamponCase extends Case:
	var title := ""
	var color := Style.LAVANDE
	var got := false
	var lean := 0.0

	func _init(s: Vector2, t: String, ic: Texture2D, c: Color, has: bool, seed_: int) -> void:
		super(s)
		title = t
		tex = ic
		color = c
		got = has
		lean = deg_to_rad(float(posmod(seed_, 23)) - 11.0)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-4)
		draw_style_box(Style.box(Color("#fffaf0"), 24, 0, 0, 5 if selected else 3, Style.LAVANDE if selected else Color(Style.SABLE, 0.95)), r)
		var fs := Style.ts(20)
		var t := Langue.t(title)
		var w := r.size.x - 14.0
		var full := Style.F_TITRE.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var two := full > w * 1.02
		var words := Style.F_TITRE.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 2).y if two else fs * 1.2
		var c := Vector2(r.get_center().x, r.position.y + (r.size.y - words - 8.0) * 0.5 + 2.0)
		var d := minf(r.size.y - words - 18.0, r.size.x - 20.0) * 0.5
		if got:
			draw_set_transform(c, lean)
			var ink := color.darkened(0.06)
			draw_arc(Vector2.ZERO, d - 2.0, 0.0, TAU, 48, ink, 5.0, true)
			draw_arc(Vector2.ZERO, d - 10.0, 0.0, TAU, 48, Color(ink, 0.75), 2.0, true)
			for k in 16:
				var a := k * TAU / 16.0
				draw_circle(Vector2.from_angle(a) * (d - 6.0), 1.8, ink, true, -1, true)
			draw_texture_rect(tex, Rect2(-Vector2.ONE * d * 0.50, Vector2.ONE * d), false, ink)
			draw_set_transform(Vector2.ZERO)
		else:
			for k in 20:
				draw_arc(c, d - 3.0, k * TAU / 20.0, (k + 0.55) * TAU / 20.0, 5, Color(Style.NUIT_DOUX, 0.35), 3.0, true)
			draw_texture_rect(tex, Rect2(c - Vector2.ONE * d * 0.46, Vector2.ONE * d * 0.92), false, Color(Style.NUIT_DOUX, 0.28))
		var y := r.end.y - words - 6.0 + fs * 0.92
		draw_multiline_string(Style.F_TITRE, Vector2(r.position.x + 7.0, y), t, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 2, Style.NUIT if got else Style.NUIT_DOUX)
