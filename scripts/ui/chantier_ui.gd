class_name ChantierUI
extends Control
## Interface du mode construction : catalogue en bas, commandes autour de l'objet, gestes sur le terrain.

## dehors, deux métiers : poser des objets et modeler l'île. Les maisons se demandent à la mairie, qui ouvre « bati »
const MODES := [["decor", "Décorer", "meuble"], ["ile", "Modeler l'île", "ile"]]
const EN_MER := ["aeroport", "quai_cargo"]      ## les grands ouvrages : ils se posent sur la mer, contre le rivage
const OUVRAGES := ["remise", "cabane", "skatepark", "piscine", "montgolfiere", "ecurie", "restaurant", "reserve"] + EN_MER              ## ce que l'on commande à la mairie, pièce par pièce : son garage, l'aéroport, le quai
const LIBRE := ["bati", "Bâtir", "maison"]      ## troisième métier, sur une île créative
const OUT := {
	"decor": [["mobilier", "Mobilier", "meuble"], ["deco", "Décor", "fontaine"], ["jeux", "Jeux", "jeu"], ["lumiere", "Lumières", "ampoule"], ["cloture", "Clôtures", "cloture"], ["nature", "Plantes", "fleur"], ["potager", "Potager", "champ"], ["ferme", "Animaux", "patte"]],
	"ile": [["forme", "Formes toutes prêtes", "formes"], ["dessin", "Dessiner au doigt", "falaise"], ["chemin", "Sols et chemins", "chemin"], ["roche", "Rochers", "rocher"], ["pont", "Ponts", "pont"]],
	"bati": [["batiment", "Bâtiments", "maison"]],
}
const SHAPES := {
	"dessin": [["etage1", "Falaise", "Dessine une falaise d'un étage : un tour complet remplit l'intérieur"], ["etage2", "2 étages", "Dessine une falaise de deux étages"], ["etage3", "3 étages", "Dessine une falaise de trois étages"],
		["etage0", "Plaine", "Ramène le sol à la hauteur de la plaine"], ["eau", "Eau", "Dessine une rivière ou un étang ; au bord d'une falaise, l'eau tombe en cascade"], ["terre", "Reboucher", "Passe sur l'eau pour la remplacer par de l'herbe"],
		["lever", "Colline", "Garde le doigt posé pour gonfler une colline"], ["creuser", "Creuser", "Garde le doigt posé pour creuser"], ["aplanir", "Adoucir", "Garde le doigt posé pour adoucir"]],
}
const DESSINS := {"rampe": "rampe", "meandre": "riviere", "plaine": "plaine"}      ## les autres formes : « f_ » et leur nom
const TAILLES := ["Petit", "Moyen", "Grand"]
const SHAPE_ICONS := {"etage0": "plaine", "eau": "riviere", "terre": "combler"}
const IN := [["siege", "Sièges et lits", "lit"], ["table", "Tables et rangements", "meuble"], ["deco", "Décor", "pot"], ["jeux", "Jeux", "jeu"], ["lumiere", "Lumières", "ampoule"], ["mur", "Au mur", "cadre"], ["tapis", "Tapis", "tapis"], ["plantes", "Plantes", "fleur"], ["cuisine", "Cuisine et bain", "manger"], ["ferme", "Animaux", "patte"], ["papier", "Papiers peints", "palette"], ["sol", "Sols", "aplanir"]]
## ce que montre chaque rayon. Tout ce que l'on peut posséder doit s'y trouver, dehors comme dedans (essai t_rayons)
const CATS := {
	"mobilier": ["mobilier", "assise", "table", "rangement", "cuisine", "lit", "tapis"], "deco": ["deco", "saison"], "jeux": ["jeux"], "lumiere": ["lumiere"], "cloture": ["cloture"], "nature": ["nature"], "potager": ["potager"], "ferme": ["ferme"],
	"siege": ["assise", "lit"], "table": ["table", "rangement", "mobilier"], "mur": ["mur"], "tapis": ["tapis"], "cuisine": ["cuisine", "bain"], "plantes": ["nature", "potager"],
}
const SHEET := 196.0

var chantier: Chantier
var tab := ""
var job := "decor"

var _tabs: HBoxContainer
var _cards: HBoxContainer
var _scroll: ScrollContainer
var _sheet: Control
var _bar: HBoxContainer
var _ok: Bouton
var _warned := {}
var _turn: Bouton
var _color: Bouton
var _keep: Bouton
var _no: Bouton
var _done: Bouton
var _undo: Bouton
var _left: Bouton
var _right: Bouton
var _size: Bouton
var _status: PanelContainer
var _status_text: Label
var _needs: HBoxContainer            ## ce que coûte la construction en main : ce que l'on a, ce qu'il manque
var _asked := ""                     ## bâtiment encore fermé dont on lit le coût
var _title: Label
var _modes: HBoxContainer
var _touches := {}
var _pinch := 0.0
var _twist := 0.0
var _dragging := false
var _moved := 0.0
var _painting := false
var _finger := Vector2.ZERO
var _message := ""
var _message_t := 0.0
var _soft := false                   ## ce message n'est qu'une description
var _gone := false
var _look := []                      ## papier et sol en cours d'essai
static var _swatches := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Style.theme()
	_sheet = Control.new()
	_sheet.mouse_filter = MOUSE_FILTER_STOP
	_sheet.draw.connect(func() -> void: _sheet.draw_style_box(Style.box(Color(Style.CREME, 0.97), 38, 0, 14), Rect2(Vector2.ZERO, _sheet.size + Vector2(0, 60))))
	add_child(_sheet)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	_sheet.add_child(_tabs)
	_scroll = ScrollContainer.new()
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	_sheet.add_child(_scroll)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 6)
	_scroll.add_child(_cards)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 10)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bar)
	_no = _disc("fermer", Style.CREME, Style.NUIT, func() -> void: chantier.drop_ghost())
	_keep = _disc("ranger", Style.PECHE, Color.WHITE, func() -> void: chantier.store_ghost())
	_color = _disc("palette", Style.LAVANDE, Color.WHITE, func() -> void: chantier.recolor())
	_turn = _disc("tourner", Style.CIEL, Color.WHITE, func() -> void: chantier.turn())
	_ok = _disc("valider", Style.MENTHE, Color.WHITE, func() -> void: _validate())
	_ok.silent = true
	for b in [_no, _keep, _color, _turn, _ok]:
		_bar.add_child(b)
	_done = Bouton.pill("Terminer", Style.MENTHE, "valider", 28)
	_done.sound = "ui_fermer"
	_done.pressed.connect(_leave_mode)
	add_child(_done)
	_undo = _disc("annuler", Style.CREME, Style.NUIT, func() -> void: chantier.undo(), 76.0)
	add_child(_undo)
	_left = _disc("fleche_g", Style.CREME, Style.NUIT, func() -> void: _spin(-1), 72.0)
	add_child(_left)
	_right = _disc("fleche_d", Style.CREME, Style.NUIT, func() -> void: _spin(1), 72.0)
	add_child(_right)
	_size = Bouton.pill(TAILLES[chantier.brush_size], Style.SOLEIL, "plus", 26)
	_size.pressed.connect(func() -> void: chantier.next_size())
	add_child(_size)
	_title = Style.title("Construction", 34, Color.WHITE)
	_title.add_theme_color_override("font_outline_color", Color(Style.NUIT, 0.75))
	_title.add_theme_constant_override("outline_size", 10)
	_title.mouse_filter = MOUSE_FILTER_IGNORE
	_title.visible = chantier.main.inside
	add_child(_title)
	_modes = HBoxContainer.new()
	_modes.add_theme_constant_override("separation", 8)
	_modes.visible = not chantier.main.inside and chantier.fence.is_empty()
	add_child(_modes)
	_status = PanelContainer.new()
	_status.add_theme_stylebox_override("panel", Style.box(Color(Style.NUIT, 0.80), 22, 12, 0))
	_status.mouse_filter = MOUSE_FILTER_IGNORE
	_status_text = Style.label("", 23, Color.WHITE, Style.F_FORT)
	_status_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = MOUSE_FILTER_IGNORE
	col.add_child(_status_text)
	_needs = HBoxContainer.new()
	_needs.alignment = BoxContainer.ALIGNMENT_CENTER
	_needs.mouse_filter = MOUSE_FILTER_IGNORE
	col.add_child(_needs)
	_status.add_child(col)
	add_child(_status)
	resized.connect(_layout)
	chantier.state_changed.connect(_refresh)
	Jeu.inventory_changed.connect(_fill)
	show_tab("malle" if not chantier.fence.is_empty() else ("mobilier" if not chantier.main.inside else "siege"))
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.22)


func _disc(ic: String, col: Color, ink: Color, f: Callable, d := 84.0) -> Bouton:
	var b := Bouton.disc(ic, d, col, ink)
	b.pressed.connect(f)
	return b


func tabs() -> Array:
	if not chantier.fence.is_empty():
		return [["malle", String(chantier.fence.nom), "coffre"]]
	var l: Array = IN if chantier.main.inside else OUT[job]
	# chez un ami, on arrange et on modèle ; ce qui se paie reste son affaire
	return l.filter(func(t: Array) -> bool: return t[0] not in (["papier", "sol"] if Jeu.creative() else ["papier", "sol", "pont"])) if Jeu.guest() and not Jeu.partner() else l


func locked_level(t: String) -> int:
	## Niveau auquel un onglet s'ouvre, 0 s'il l'est déjà.
	var k: String = {"chemin": "chemins", "dessin": "relief", "forme": "relief", "pont": "ponts", "batiment": "boutique"}.get(t, "")
	return 0 if k == "" or Jeu.open(k) or Jeu.loose() else int(Db.cles[k])


func show_job(j: String) -> void:
	job = j
	chantier.drop_ghost()
	show_tab(OUT[j][0][0])


func show_tab(t: String) -> void:
	tab = t
	if not chantier.main.inside:
		for j: String in OUT:
			if OUT[j].any(func(d: Array) -> bool: return d[0] == t):
				job = j
		for c in _modes.get_children():
			_modes.remove_child(c)
			c.queue_free()
		for m: Array in MODES + ([LIBRE] if Jeu.creative() else []):
			var on: bool = m[0] == job
			var b := Bouton.pill(m[1], Style.CORAIL if on else Style.CREME, m[2], 24)
			if not on:
				b.ink = Style.NUIT
				b.pressed.connect(func() -> void: show_job(m[0]))
			b.name = "Metier_" + m[0]
			_modes.add_child(b)
		if Menage.new(chantier.main).why_not() == "":
			var empty_ := Bouton.pill("Tout enlever", Style.CREME, "ranger", 24)
			empty_.ink = Style.NUIT
			empty_.name = "ToutEnlever"
			empty_.pressed.connect(ask_clear)
			_modes.add_child(empty_)
		if chantier.main.cam.free:
			# pour modeler, on regarde l'île de plus haut : les toits ne cachent plus le sol
			chantier.main.cam.pitch = 1.18 if job == "ile" else 0.98
			chantier.main.cam.dist = 17.5 if job == "ile" else 13.0
	if chantier.tool != "":
		chantier.set_tool("")
	_restore_look()
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	var named: bool = tabs().size() < 9      # chaque onglet dit son nom quand il y a la place
	for d in tabs():
		var on: bool = d[0] == tab
		var b := Bouton.pill(d[1], Style.LAVANDE if on else Style.SABLE, d[2], 22 if on else 20) if on or named else Bouton.disc(d[2], 62.0, Style.SABLE, Style.NUIT_DOUX)
		if on or named:
			b.icon_size = 32.0 if on else 27.0
			b.custom_minimum_size = Vector2(b._fit().x - 12, 62)
		if not on:
			b.ink = Style.NUIT_DOUX
			b.pressed.connect(func() -> void: show_tab(d[0]))
		_tabs.add_child(b)
	_fill()
	_refresh()


func _fill() -> void:
	## Remplit le catalogue de l'onglet : uniquement ce que l'on possède (ou ce que l'on peut bâtir).
	if _gone:
		return
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	var empty := ""
	match tab:
		"chemin":
			for k in Terrain.STYLES.size():
				var st: Dictionary = Terrain.STYLES[k]
				var c := _card(_swatch(k), func() -> void: chantier.set_tool("chemin", k), "chemin%d" % k)
				_lock(c, int(st.niv))
			_card(Style.icon("gomme"), func() -> void: chantier.set_tool("gomme"), "gomme").tint = Style.NUIT_DOUX
		"forme":
			for f: Array in Formes.LISTE:
				var c := _card(Style.icon(DESSINS.get(f[0], "f_" + f[0])), func() -> void:
					chantier.start_shape(f[0])
					say(f[2], 4.0), f[0], Vector2(148, 108))
				c.tint = Style.NUIT_DOUX
				c.cap = f[1]
				_lock(c, locked_level(tab))
		"dessin":
			for r: Array in SHAPES[tab]:
				var c := _card(Style.icon(SHAPE_ICONS.get(r[0], r[0])), func() -> void:
					chantier.set_tool(r[0])
					say(r[2], 4.0), r[0], Vector2(148, 108))
				c.tint = Style.NUIT_DOUX
				c.cap = r[1]
				_lock(c, locked_level(tab))
		"pont":
			for k in Terrain.PONTS:
				var c := _card(Db.icon(k), func() -> void: chantier.start_bridge(k), k)
				_price_tag(c, Terrain.PONTS[k], k)
		"batiment":
			if Jeu.creative():
				# tout le village est au choix : chaque bâtiment se pose une fois
				for b: String in ["maison"] + Quetes.ORDRE + Residents.ids().map(func(w: String) -> String: return Db.habitants[w].lieu):
					if Db.points.has(b) and not Quetes.built(b) and chantier.main.batiments.find(b) == "":
						var c := _card(Db.icon("bat_" + b), func() -> void:
							chantier.start_building(b)
							say(Db.batiments[b].nom, 3.0), b, Vector2(124, 108))
						c.set_meta("nom", Db.batiments[b].nom)
				if _cards.get_child_count() == 0:
					empty = "Tout est bâti ! Touche un bâtiment pour le déplacer ou le retirer."
				if empty != "":
					var l := Style.label(empty, 24, Style.NUIT_DOUX)
					l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					_cards.add_child(l)
				_layout()
				return
			# une seule maison à la fois : celle que l'on vient de demander à la mairie
			for w: String in Residents.homeless():
				var b: String = Db.habitants[w].lieu
				var c := _card(Db.icon("bat_" + b), func() -> void: chantier.start_building(b), b, Vector2(124, 108))
				_price_tag(c, Plans.cost(b), b)
			# son garage, et les grands ouvrages sur la mer
			for b: String in OUVRAGES:
				if Db.points.has(b) and chantier.main.batiments.find(b) == "":
					var c := _card(Db.icon("bat_" + b), func() -> void:
						chantier.start_building(b)
						say(("%s : glisse le long de la côte, il se range tout seul" if b in EN_MER else "%s : glisse, tourne, puis valide") % Db.batiments[b].nom, 5.0), b, Vector2(124, 108))
					c.set_meta("nom", Db.batiments[b].nom)
					_price_tag(c, Plans.cost(b), b)
					_lock(c, int(Db.batiments[b].niv))
			if _cards.get_child_count() == 0:
				empty = "Aucune maison à bâtir pour l'instant. Touche une maison pour la déplacer."
		"papier", "sol":
			var list: Array = Db.papiers.papiers if tab == "papier" else Db.papiers.sols
			if tab == "papier":
				_drawing_card()
			for k in list.size():
				var p: Dictionary = list[k]
				var c := Case.new(Vector2(96, 104))
				c.swatch = [Color(p.a), Color(p.b)] as Array[Color]
				c.selected = chantier.main.room.look_of()[0 if tab == "papier" else 1] == k
				c.set_meta("key", "%s%d" % [tab, k])
				c.pressed.connect(func() -> void: _try_look(k))
				_cards.add_child(c)
				_lock(c, int(p.niv))
		_:
			var ids: Array = Jeu.stock.keys().filter(func(id): return Db.items.has(id) and _fits(Db.items[id]))
			ids.sort_custom(func(a, b): return Db.items[a].nom < Db.items[b].nom)
			for id in ids:
				var c := _card(Db.icon(id), func() -> void:
					chantier.start(id)
					_hint_item(id), id)
				c.count = Jeu.in_stock(id) if not Jeu.creative() else 0
			if ids.is_empty() and tab == "malle":
				empty = "Ta malle est vide : tout est posé. Touche un objet pour le déplacer."
			elif ids.is_empty() and tab == "potager" and (not Jeu.guest() or Jeu.partner()):
				empty = "Brume vend des parcelles à la jardinerie, et l'établi en fabrique. Touche une parcelle posée pour la déplacer."
			elif ids.is_empty() and tab == "ferme" and (not Jeu.guest() or Jeu.partner()):
				empty = "Brume vend poulailler, bergerie, ruche et paniers à la jardinerie. Touche-en un déjà posé pour le déplacer."
			elif ids.is_empty() and tab == "roche" and (not Jeu.guest() or Jeu.partner()):
				empty = "Kaki vend des rochers à l'atelier. Touche un rocher que tu as posé pour le déplacer."
			elif ids.is_empty():
				empty = "Rien de ce genre dans ta réserve. Fabrique, achète, ou touche un objet posé." if not Jeu.guest() or Jeu.partner() else "Rien de ce genre dans la réserve de %s. Touche un objet posé pour le déplacer." % chantier.main.share.host_name
	if empty != "":
		var l := Style.label(empty, 24, Style.NUIT_DOUX)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_cards.add_child(l)
	_layout()


func _fits(it: Dictionary) -> bool:
	if tab == "malle":
		return true
	if it.type in ["plant", "pousse"]:
		return tab == ("roche" if it.get("nature", "") == "rocher" else "nature") and not chantier.main.inside
	if it.type != "meuble" or not CATS.get(tab, []).has(it.cat):
		return false
	return it.lieu != "dehors" if chantier.main.inside else it.lieu in ["dehors", "partout"]


func _card(tex: Texture2D, f: Callable, key: String, s := Vector2(108, 108)) -> Case:
	var c := Case.new(s)
	c.tex = tex
	c.set_meta("key", key)
	c.pressed.connect(f)
	_cards.add_child(c)
	return c


func _lock(c: Case, level: int) -> void:
	if Jeu.level() < level and not Jeu.loose():
		c.locked = true
		c.cap = "Niv. %d" % level


func _price_tag(c: Case, cost: Dictionary, key: String) -> void:
	## Vert : on peut bâtir. Sinon la carte reste à toucher, et dit ce qu'il manque.
	if Jeu.loose():
		return
	if Jeu.level() < int(cost.niv):
		c.dim = true
		c.cap = "Niv. %d" % int(cost.niv)
		for f in c.pressed.get_connections():
			c.pressed.disconnect(f.callable)
		c.pressed.connect(func() -> void:
			chantier.drop_ghost()
			_asked = key
			_message_t = 0.0
			_refresh())
	elif Besoins.ready_(Besoins.rows(cost)):
		c.mark = "valider"


static func _swatch(k: int) -> Texture2D:
	## Aperçu d'un style de chemin, tiré de la texture du sol.
	if not _swatches.has(k):
		var arr: TextureLayered = load("res://assets/textures/chemins.png")
		var im := arr.get_layer_data(k)
		if im == null:
			return null                  # sans carte graphique (essais automatiques), pas d'aperçu
		if im.is_compressed():
			im.decompress()
		im.clear_mipmaps()
		_swatches[k] = ImageTexture.create_from_image(im)
	return _swatches[k]


func _hint_item(id: String) -> void:
	say("%s : %s" % [Db.item_name(id), Db.items[id].desc], 3.4)
	_soft = true


func say(text: String, seconds := 2.6) -> void:
	_asked = ""
	_message = text
	_message_t = seconds
	_soft = false
	_refresh()


func hush() -> void:
	## Le message en cours laisse la place à l'aide du moment.
	_message_t = 0.0
	_refresh()


# --- tout enlever --------------------------------------------------------------------------------------------------------------------

var _clearing := false               ## le jeu enlève tout : les doigts attendent
var _verdict: PanelContainer         ## « Garder l'île vide » ou « Remettre comme avant »


func ask_clear() -> void:
	## On demande toujours avant : toute la décoration va partir d'un coup.
	if _clearing:
		return
	chantier.drop_ghost()
	chantier.set_tool("")
	var m := Menage.new(chantier.main)
	var n := m.things().size()
	var f := m.flowers().size()
	var p := ChoixPanel.new("Tout enlever ?", "Tu es sûr de vouloir enlever tous les objets posés sur ton île ? Ils iront dans ta réserve : rien n'est vendu ni perdu. Ta maison, les bâtiments, les arbres et les rochers restent.", Vector2(1000, 640))
	p.options.append(["Oui, enlever tous mes objets", "%d objets. Les fleurs et les chemins ne bougent pas" % n if n > 1 else ("Un seul objet" if n == 1 else "Il n'y a aucun objet à enlever"), "ranger", func() -> void: clear_island(false), n > 0, Style.CORAIL])
	p.options.append(["Oui, et aussi les fleurs et les chemins", "%d objets et %d fleurs, et de l'herbe partout" % [n, f], "plaine", func() -> void: clear_island(true), n + f + m.paths() > 0, Style.PECHE])
	if Menage.can_go_back():
		p.options.append(["Remettre comme avant", "Chaque objet retrouve la place qu'il avait avant que tu enlèves tout", "annuler", bring_back, true, Style.LAVANDE])
	p.options.append(["Non, je garde tout", "Rien ne bouge", "fermer", func() -> void: pass, true, Style.CIEL])
	add_child(p)


func clear_island(all: bool) -> void:
	_clearing = true
	_drop_verdict()
	say("J'enlève tout…", 60.0)
	var m := chantier.main
	m.cam.pitch = 1.05
	m.cam.dist = 25.0
	await get_tree().create_timer(0.35).timeout
	var got := Menage.new(m).run(all)
	Son.play("ranger", -2.0)
	Settings.vibrate(30)
	_clearing = false
	_message_t = 0.0
	say("C'est fait : %d objets dans ta réserve. À toi de décorer !" % int(got.objets) if not all else "C'est fait : %d objets et %d fleurs dans ta réserve. À toi de décorer !" % [int(got.objets), int(got.fleurs)], 9.0)
	_ask_verdict()
	_fill()


func _ask_verdict() -> void:
	_drop_verdict()
	_verdict = PanelContainer.new()
	_verdict.add_theme_stylebox_override("panel", Style.box(Color(Style.CREME, 0.97), 34, 14, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var keep := Bouton.pill("Garder l'île vide", Style.MENTHE, "valider", 26)
	keep.pressed.connect(func() -> void:
		Menage.new(chantier.main).keep()
		_drop_verdict()
		hush())
	h.add_child(keep)
	var no := Bouton.pill("Remettre comme avant", Style.PECHE, "annuler", 26)
	no.pressed.connect(bring_back)
	h.add_child(no)
	_verdict.add_child(h)
	add_child(_verdict)
	_verdict.reset_size()
	_verdict.position = Vector2((size.x - _verdict.size.x) * 0.5, _status.position.y - _verdict.size.y - 12.0)


func _drop_verdict() -> void:
	if is_instance_valid(_verdict):
		_verdict.queue_free()
	_verdict = null


func bring_back() -> void:
	_drop_verdict()
	var n := Menage.new(chantier.main).go_back()
	Son.play("ui_fermer", -4.0)
	say("Tout est revenu comme avant" if n > 0 else "Il n'y a rien à remettre", 4.0)
	_fill()


# --- papiers peints ---------------------------------------------------------------------------------------

func _owned(k: int) -> bool:
	return Jeu.flag("%s_%d" % [tab, k]) or int((Db.papiers.papiers if tab == "papier" else Db.papiers.sols)[k].prix) == 0


func _drawing_card() -> void:
	## Première carte des papiers peints : un de ses propres dessins, répété sur tout le mur.
	var c := Case.new(Vector2(96, 104))
	var now := chantier.main.room.drawing()
	c.selected = now != ""
	c.set_meta("key", "dessin")
	c.set_meta("nom", "Un de mes dessins")
	if now != "":
		var p := Motifs.picture(now, 66.0, 2.0)
		p.position = Vector2(15, 19)
		p.size = Vector2(66, 66)
		c.add_child(p)
	else:
		c.tex = Style.icon("palette")
		c.tint = Style.CORAIL
	c.pressed.connect(func() -> void:
		if not Motifs.reached():
			Son.play("refus", -8.0)
			say("Le carnet à dessin s'ouvre au niveau %d" % int(Db.cles.motifs))
			return
		var w := DessinsPanel.new("Quel dessin sur les murs ?", "Mettre au mur", now)
		w.main_ = chantier.main
		w.picked.connect(_put_drawing)
		add_child(w))
	_cards.add_child(c)
	_lock(c, int(Db.cles.motifs))


func _put_drawing(code: String) -> void:
	var r := chantier.main.room
	r.sheet()["dessin"] = code
	r.show_drawing(code)
	chantier._dirty = true
	Jeu.stat("dessins_murs")
	Son.play("pinceau", -3.0)
	say("Ton dessin est au mur. Choisis un papier peint pour l'enlever")
	show_tab("papier")


func _try_look(k: int) -> void:
	## Essaie un papier ou un sol ; il n'est payé qu'une fois, ensuite il sert partout.
	var r := chantier.main.room
	if _look.is_empty():
		_look = r.look_of()
	_look[0 if tab == "papier" else 1] = k
	r.show_look(_look[0], _look[1])
	for c in _cards.get_children():
		c.selected = c.get_meta("key", "") == "%s%d" % [tab, k]
	if _owned(k):
		_adopt()
	_refresh()


func _adopt() -> void:
	var p := chantier.main.room.sheet()
	p[tab] = _look[0 if tab == "papier" else 1]
	if tab == "papier" and String(p.get("dessin", "")) != "":
		p["dessin"] = ""                 # vide plutôt qu'effacé : les amis l'apprennent aussi
		chantier.main.room.show_drawing("")
	chantier._dirty = true
	_look = []
	Son.play("pinceau", -3.0)


func _buy_look() -> void:
	var k: int = _look[0 if tab == "papier" else 1]
	var o: Dictionary = (Db.papiers.papiers if tab == "papier" else Db.papiers.sols)[k]
	if not Jeu.loose() and not Jeu.spend(int(o.prix)):
		Son.play("refus", -6.0)
		say("Il te manque %d piécettes" % (int(o.prix) - int(Jeu.state.songes)))
		return
	Jeu.set_flag("%s_%d" % [tab, k])
	Son.play("songes", -4.0)
	_adopt()
	say("%s : c'est posé" % o.nom)


func _restore_look() -> void:
	if not _look.is_empty() and chantier.main.room:
		var l := chantier.main.room.look_of()
		chantier.main.room.show_look(l[0], l[1])
	_look = []


# --- état et disposition ------------------------------------------------------------------------------------

func _leave_mode() -> void:
	## « Terminer » avec quelque chose en main : on prévient une fois, au lieu de l'abandonner en silence.
	if _clearing:
		return
	if not chantier.ghost.is_empty() and chantier.ghost != _warned:
		_warned = chantier.ghost
		Son.play("refus", -8.0)
		say("Tu tiens encore quelque chose : valide ou annule d'abord", 3.5)
		return
	chantier.close()


func _validate() -> void:
	if not _look.is_empty():
		_buy_look()
		return
	if not chantier.confirm() and not chantier.ghost.is_empty():
		say(chantier.ghost.why)


func _refresh() -> void:
	if _gone or not is_inside_tree():
		return
	var g := chantier.ghost
	var on := not g.is_empty()
	var trying := not _look.is_empty()
	_bar.visible = on or trying
	_no.visible = on
	_keep.visible = on and g.has("id") and g.genre != "repere" and (g.genre != "batiment" or Jeu.creative())
	_color.visible = on and chantier.has_colors()
	_turn.visible = on and not (g.genre == "batiment" and Batiments.on_water(g.item)) and not (g.genre == "repere" and g.item in Places.DEDANS) and not (g.genre == "meuble" and Db.items[g.item].lieu == "mur") and not (g.genre == "forme" and g.item in ["butte", "etang", "rampe", "plaine", "origine"])
	_ok.color = Style.MENTHE if trying or (on and g.ok) else Color("#c9c3d8")
	_ok.queue_redraw()
	_undo.enabled = chantier.can_undo()
	_size.visible = chantier.tool != "" or on and g.genre == "forme"
	if _size.text != TAILLES[chantier.brush_size]:
		_size.set_text(TAILLES[chantier.brush_size])
		_layout.call_deferred()
	for c in _cards.get_children():
		if c is Case and tab not in ["papier", "sol"]:
			var k: String = c.get_meta("key", "")
			c.selected = on and k == g.item or chantier.tool != "" and k == (chantier.tool if chantier.tool != "chemin" else "chemin%d" % chantier.style)
	var t := ""
	var bill := {}
	if on:
		_asked = ""
	if on and not g.has("id") and g.genre in ["batiment", "pont"] and not Jeu.loose():
		bill = Plans.cost(g.item) if g.genre == "batiment" else Terrain.PONTS[g.item]
	elif _asked != "":
		bill = Terrain.PONTS[_asked]
	for c in _needs.get_children():
		_needs.remove_child(c)
		c.queue_free()
	var rows := Besoins.rows(bill) if not bill.is_empty() else []
	_needs.visible = not rows.is_empty()
	if not rows.is_empty():
		_needs.add_child(Besoins.chips(rows, true, 23))
	if _asked != "":
		t = "%s : %s" % [bill.nom, Besoins.sentence(rows).left(1).to_lower() + Besoins.sentence(rows).substr(1)]
	elif _message_t > 0.0 and not (_soft and on and (g.why != "" or g.get("note", "") != "")):
		t = _message                     # la description d'un objet s'efface devant un avertissement
	elif on and g.why != "":
		t = g.why
	elif on and g.get("note", "") != "":
		t = g.note
	elif trying:
		var o: Dictionary = (Db.papiers.papiers if tab == "papier" else Db.papiers.sols)[_look[0 if tab == "papier" else 1]]
		t = "%s : %d piécettes pour l'adopter" % [o.nom, int(o.prix)]
	elif on and g.genre == "forme":
		t = "%s : glisse-la où tu veux, puis touche le bouton vert" % Formes.info(g.item)[1]
	elif on and g.genre == "repere":
		t = ("%s : glisse le long de la côte, il se range tout seul. Puis valide" if g.item in Places.DEDANS else "%s : glisse, tourne, puis valide") % Chantier.NOMS_REPERES[g.item]
	elif on and g.genre in ["batiment", "pont"] and (Jeu.creative() or g.has("id")):
		t = ("%s : glisse le long de la côte, il se range tout seul. Puis valide" if g.genre == "batiment" and Batiments.on_water(g.item) else "%s : glisse, tourne, puis valide") % (Db.batiments[g.item].nom if g.genre == "batiment" else Terrain.bridge_info(g.item).nom)
	elif on and g.genre == "batiment" and not g.has("id"):
		t = _offer(Plans.cost(g.item))
	elif on and g.genre == "pont" and not g.has("id"):
		t = _offer(Terrain.PONTS[g.item])
	elif on:
		t = "Glisse l'objet, tourne-le, puis valide"
	elif chantier.tool == "gomme":
		t = "Passe le doigt pour effacer un chemin (deux doigts pour bouger)"
	elif chantier.tool == "chemin":
		t = "%s : dessine avec le doigt (deux doigts pour bouger)" % Terrain.STYLES[chantier.style].nom
	elif chantier.tool in ["terre", "etage0"]:
		t = "Passe le doigt, puis lâche (deux doigts pour bouger)"
	elif chantier.tool in Chantier.SHAPES:
		t = "Dessine, puis lâche. Un tour complet remplit l'intérieur (deux doigts pour bouger)"
	elif chantier.tool != "":
		t = "Garde le doigt posé (deux doigts pour bouger)"
	elif tab == "forme":
		t = "Choisis une forme en bas, glisse-la sur l'île, puis touche le bouton vert"
	elif tab == "dessin":
		t = "Choisis un outil, puis dessine sur l'île avec le doigt"
	elif tab == "potager":
		t = "Choisis une parcelle, pose-la où tu veux, puis sème dedans"
	elif tab == "ferme":
		t = "Choisis un bâtiment ou un panier, puis pose-le où tu veux"
	elif tab == "roche":
		t = "Choisis un rocher en bas, ou touche un rocher que tu as posé"
	else:
		t = "Touche ce que tu veux déplacer : meuble, bâtiment, arbre, rocher… ou choisis un objet en bas"
	_status_text.text = t
	_place_bar()


static func _offer(c: Dictionary) -> String:
	## On a tout : ce que l'on bâtit, et le temps que ça prendra.
	return "%s : %s de travaux. Choisis l'endroit, puis valide" % [c.nom, Ouvrages.text(Ouvrages.seconds_for(c))]


func _layout() -> void:
	if not is_inside_tree():
		return
	var m := Style.safe_margins(self)
	_sheet.size = Vector2(size.x - m.x - m.z + 12, SHEET + m.w)
	_sheet.position = Vector2(m.x - 6, size.y - SHEET - m.w)
	_tabs.position = Vector2(22, 10)
	_tabs.size = Vector2(_sheet.size.x - 44, 62)
	_scroll.position = Vector2(20, 80)
	_scroll.size = Vector2(_sheet.size.x - 40, 112)
	_done.size = _done.custom_minimum_size
	_done.position = Vector2(size.x - m.z - _done.size.x, m.y)
	_undo.position = Vector2(_done.position.x - 92, m.y - 2)
	_title.position = Vector2(m.x + 6, m.y + 2)
	_modes.reset_size()
	_modes.position = Vector2(m.x, m.y)
	_left.position = Vector2(m.x, size.y * 0.42)
	_right.position = Vector2(m.x + 84, size.y * 0.42)
	_size.size = _size.custom_minimum_size
	_size.position = Vector2(size.x - m.z - _size.size.x, size.y * 0.40)
	_place_bar()


func _place_bar() -> void:
	_status.reset_size()
	_status.position = Vector2((size.x - _status.size.x) * 0.5, _sheet.position.y - _status.size.y - 10)
	_bar.reset_size()
	var c := chantier.ghost_screen()
	var p := Vector2((size.x - _bar.size.x) * 0.5, _status.position.y - _bar.size.y - 8)
	if chantier.ghost.get("genre", "") in ["batiment", "forme"]:
		p.x = size.x - Style.safe_margins(self).z - _bar.size.x      # à droite : ce que l'on pose reste bien visible
	elif c != Vector2.INF:
		p = Vector2(c.x - _bar.size.x * 0.5, c.y + 62.0)
		if p.y + _bar.size.y > _status.position.y - 6:
			p.y = c.y - _bar.size.y - 120.0
	_bar.position = Vector2(clampf(p.x, 12.0, size.x - _bar.size.x - 12.0), clampf(p.y, 96.0, _status.position.y - _bar.size.y - 6.0))
	if chantier.ghost.get("genre", "") == "forme":
		_size.position.y = minf(size.y * 0.40, _bar.position.y - _size.size.y - 10.0)


func _spin(sens: int) -> void:
	var c := chantier.main.cam
	if c.indoor:
		c.yaw = clampf(c.yaw + sens * 0.31, -0.62, 0.62)
	else:
		c.yaw = snappedf(c.yaw + sens * PI * 0.25, PI * 0.125)


func close() -> void:
	_gone = true
	_restore_look()
	mouse_filter = MOUSE_FILTER_IGNORE
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.18)
	t.tween_callback(queue_free)


func _process(delta: float) -> void:
	if _gone:
		return
	if _message_t > 0.0:
		_message_t -= delta
		if _message_t <= 0.0:
			_refresh()
	if _painting and _touches.size() == 1:
		chantier.stroke(_finger, delta)
	if not chantier.ghost.is_empty() and not [_no, _keep, _color, _turn, _ok].any(func(b: Bouton) -> bool: return b._down):
		_place_bar()                     # elle suit ce que l'on tient, mais ne se dérobe jamais sous le doigt


# --- gestes ---------------------------------------------------------------------------------------------------

func _limit() -> Rect2:
	var m := chantier.main
	if m.inside:
		return Rect2(Interieur.ORIGIN.x - m.room.rx * 0.6, -m.room.rz * 0.6, m.room.rx * 1.2, m.room.rz * 1.2)
	return IslandData.TERRE              # toute l'île, les terres du nord comprises


func _gui_input(e: InputEvent) -> void:
	if _gone or _clearing:
		return
	if e is InputEventScreenTouch:
		_down(e.index, e.position) if e.pressed else _up(e.index, e.position)
		accept_event()
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position, e.relative)
		accept_event()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_down(0, e.position) if e.pressed else _up(0, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			chantier.main.cam.zoom_by(0.92)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			chantier.main.cam.zoom_by(1.08)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag(0, e.position, e.relative)


func _down(i: int, p: Vector2) -> void:
	_touches[i] = p
	if _touches.size() == 1:
		_moved = 0.0
		_finger = p
		var g := chantier.ghost_screen()
		_dragging = g != Vector2.INF and g.distance_to(p) < 110.0
		if chantier.tool != "":
			_painting = true
	else:
		if _painting:
			_painting = false
			chantier.end_stroke()
		_dragging = false
		var v := _touches.values()
		_pinch = v[0].distance_to(v[1])
		_twist = (v[1] - v[0]).angle()
		_moved = 99.0


func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	if not _touches.has(i):
		return
	_touches[i] = p
	_moved += rel.length()
	if _touches.size() >= 2:
		var v := _touches.values()
		var d: float = v[0].distance_to(v[1])
		if _pinch > 10.0 and d > 10.0:
			chantier.main.cam.zoom_by(clampf(_pinch / d, 0.85, 1.18))
		_pinch = d
		var a: float = (v[1] - v[0]).angle()
		if not chantier.main.inside:
			chantier.main.cam.yaw += angle_difference(_twist, a)
		_twist = a
		chantier.main.cam.pan(rel * 0.5, _limit())
	elif _painting:
		_finger = p
	elif _dragging:
		if _moved > 8.0:
			chantier.drag_ghost(p - Vector2(0, 26))
	elif _moved > 10.0:
		chantier.main.cam.pan(rel, _limit())


func _up(i: int, p: Vector2) -> void:
	if _touches.size() == 1 and _touches.has(i):
		if _painting:
			_painting = false
			chantier.end_stroke()
		elif _moved < 14.0:
			chantier.tap(p)
			chantier.let_go()
		elif _dragging:
			chantier.let_go()
	_touches.erase(i)
	if _touches.is_empty():
		_dragging = false
