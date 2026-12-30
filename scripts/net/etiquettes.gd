class_name Etiquettes
extends Control
## Prénoms et bulles de texte au-dessus des amis et des habitants, dessinés à plat pour rester lisibles de loin.

const REACH := 30.0
const CLOSE := 5.6                   ## à cette distance, le nom d'un habitant s'affiche tout seul
const NAMES := 5                     ## noms d'habitants lisibles à la fois, les plus proches d'abord
const MOST := 3                      ## conversations d'habitants lisibles à la fois : au-delà, on ne lit plus rien
const LIFT := 190.0                  ## de combien une bulle peut monter pour laisser les autres lisibles

var main: Main
var share: Partage
var mine := ""                       ## mon dernier message
var mine_left := 0.0
var _placed: Array[Rect2] = []       ## ce qui est déjà pris à l'écran, pendant que l'on dessine
var _todo: Array = []                ## bulles à dessiner : [cadre, tête de celui qui parle, texte, opacité, taille des lettres]
var named := []                      ## habitants dont le nom est affiché en ce moment (pour les essais)
var _near := {}                      ## habitant -> 0 à 1 : son nom apparaît et s'efface en douceur
var _kept := {}                      ## habitants dont on montre les mots : ils les gardent jusqu'à la fin de leur phrase


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func say(t: String) -> void:
	mine = t
	mine_left = clampf(3.0 + t.length() * 0.07, 3.5, 9.0)


func _process(delta: float) -> void:
	mine_left = maxf(0.0, mine_left - delta)
	_look_around(delta)
	visible = share != null and (share.role != "" or not share.trip.here().is_empty() or _chatter() or not _near.is_empty()) and main.mode in [Main.Mode.JEU, Main.Mode.DIALOGUE] and main.voile.is_open()
	if visible:
		queue_redraw()


func _look_around(delta: float) -> void:
	## Qui est assez près pour que l'on lise son nom ? Pendant un dialogue, la bulle le dit déjà.
	var l: Array = []
	if main.folk != null and main.player != null and main.mode == Main.Mode.JEU:
		var at := main.player.global_position
		for v: Villager in main.folk.all.values():
			if v.is_visible_in_tree() and not v.aside and v != main.talk_with and v.global_position.distance_to(at) < CLOSE:
				l.append([v.global_position.distance_to(at), v.id])
		l.sort()
	named = l.slice(0, NAMES).map(func(x: Array) -> String: return x[1])
	for w: String in named:
		_near[w] = minf(1.0, float(_near.get(w, 0.0)) + delta * 5.0)
	for w: String in _near.keys():
		if not w in named:
			_near[w] = float(_near[w]) - delta * 4.0
			if _near[w] <= 0.0:
				_near.erase(w)


func _chatter() -> bool:
	return main.folk != null and main.folk.all.values().any(func(v: Villager) -> bool: return v is Voisin and (v as Voisin).words_left > 0.0)


func _draw() -> void:
	var cam := main.cam.cam
	_placed = main.hud.covered() if main.hud.visible else ([] as Array[Rect2])
	_todo.clear()
	if share.role != "" or not share.trip.here().is_empty():
		_draw_friends(cam)
	_draw_folk(cam)
	_draw_names(cam)
	# les pointes d'abord : celle d'une bulle montée passe derrière les autres et désigne toujours celui qui parle
	for b: Array in _todo:
		var r: Rect2 = b[0]
		var c := Vector2(clampf(b[1].x, r.position.x + 24.0, r.end.x - 24.0), r.end.y)
		var tip := Vector2(clampf(b[1].x, c.x - 60.0, c.x + 60.0), maxf(b[1].y, c.y + 12.0))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -2), c + Vector2(10, -2), tip]), Color(Style.CREME, 0.97 * b[3]))
	for b: Array in _todo:
		var r: Rect2 = b[0]
		draw_style_box(Style.box(Color(Style.CREME, 0.97 * b[3]), 22, 0, 8), r)
		draw_multiline_string(Style.F_TEXTE, r.position + Vector2(18, 10 + Style.F_TEXTE.get_ascent(b[4])), Langue.t(b[2]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 36.0, b[4], -1, Color(Style.NUIT, b[3]))


func _draw_folk(cam: Camera3D) -> void:
	## Ce que se disent les habitants, quand on est assez près pour l'entendre. Dans une foule, les plus proches seulement :
	## une phrase commencée reste jusqu'au bout, et aucune bulle n'en couvre une autre.
	var l: Array = main.folk.all.values().filter(func(v: Villager) -> bool: return v is Voisin and (v as Voisin).words_left > 0.0 and v.is_visible_in_tree() and v != main.talk_with and v.global_position.distance_to(main.player.global_position) < Causettes.NEAR)
	var was := _kept
	_kept = {}
	var order := func(v: Voisin) -> float: return v.global_position.distance_to(main.player.global_position) - (100.0 if was.get(v.id, "") == v.words else 0.0)
	l.sort_custom(func(a: Voisin, b: Voisin) -> bool: return order.call(a) < order.call(b))
	for v: Voisin in l:
		if _kept.size() >= MOST:
			break
		if _bubble(cam, v.global_position + Vector3(0, 0.12, 0), v.words, v.words_left, false):
			_kept[v.id] = v.words


func _draw_names(cam: Camera3D) -> void:
	## Le nom de chaque habitant tout proche, au-dessus de sa tête. Celui qui parle a déjà sa bulle.
	var order := _near.keys().filter(func(w: String) -> bool: return main.folk.all.has(w) and not _kept.has(w))
	order.sort_custom(func(a: String, b: String) -> bool: return named.find(a) < named.find(b) if a in named and b in named else a in named)
	for w: String in order:
		var v: Villager = main.folk.all[w]
		if not v.is_visible_in_tree():
			continue
		var head := v.global_position + Vector3(0, 1.30 * v.rig.scale.y, 0)
		if cam.is_position_behind(head):
			continue
		var p := cam.unproject_position(head)
		if v.bubble.visible:
			p.y = minf(p.y, cam.unproject_position(v.bubble.global_position + Vector3(0, 0.16, 0)).y)      # au-dessus de sa petite icône
		var fs := Style.ts(23)
		var t: String = Db.habitants[w].nom
		var wide := Style.F_FORT.get_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 28.0
		var r := stack(Rect2(p + Vector2(-wide * 0.5, -fs * 1.6), Vector2(wide, fs * 1.6)), _placed, 88.0)
		if r.size == Vector2.ZERO or not Rect2(Vector2.ZERO, size).intersects(r):
			continue
		_placed.append(r.grow(3.0))
		var k: float = _near[w]
		draw_style_box(Style.box(Color(Style.CREME, 0.94 * k), 15, 0, 5 if k > 0.9 else 0), r)
		draw_string(Style.F_FORT, Vector2(r.position.x + 14.0, r.end.y - fs * 0.47), Langue.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Style.NUIT, k))


func _draw_friends(cam: Camera3D) -> void:
	if mine_left > 0.0 and main.mode == Main.Mode.JEU:
		_bubble(cam, main.player.global_position, mine, mine_left)
	for f: Dictionary in share.friends.values() + share.trip.here():
		var a: Ami = f.get("noeud")
		if a == null or not a.visible or a.aside:
			continue                     # caché pendant une partie de cache-cache, son nom le trahirait
		var head := a.global_position + Vector3(0, 1.42 if a.ride.id == "" else 1.60, 0)
		var d := head.distance_to(cam.global_position)
		if d > REACH or cam.is_position_behind(head):
			continue
		var p := cam.unproject_position(head)
		var fade := clampf((REACH - d) / 6.0, 0.0, 1.0)
		if a.words_left > 0.0:
			_bubble(cam, a.global_position, a.words, a.words_left)
		else:
			_name(p, a, fade)


func _name(p: Vector2, a: Ami, fade: float) -> void:
	var fs := Style.ts(22)
	var w := Style.F_FORT.get_string_size(Langue.t(a.nom), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var ic := ""
	if int(a.state.get("etat", 0)) & Ami.Etat.CHANTIER:
		ic = "marteau"
	elif int(a.state.get("etat", 0)) & Ami.Etat.OCCUPE:
		ic = "parler"
	var iw := 28.0 if ic != "" else 0.0
	var r := Rect2(p + Vector2(-(w + iw) * 0.5 - 12.0, -fs * 1.55), Vector2(w + iw + 24.0, fs * 1.55))
	draw_style_box(Style.box(Color(Style.NUIT, 0.62 * fade), 16, 0, 0), r)
	draw_string(Style.F_FORT, Vector2(r.position.x + 12.0, r.end.y - fs * 0.44), Langue.t(a.nom), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, fade))
	if ic != "":
		draw_texture_rect(Style.icon(ic), Rect2(Vector2(r.end.x - 34.0, r.get_center().y - 12.0), Vector2(24, 24)), false, Color(1, 1, 1, fade))


func _bubble(cam: Camera3D, who: Vector3, t: String, left: float, always := true) -> bool:
	## Choisit la place d'une bulle. « always » : même s'il n'y en a plus (un ami, ou soi). Renvoie si on la verra.
	var head := who + Vector3(0, 1.46, 0)
	if cam.is_position_behind(head):
		return false
	var p := cam.unproject_position(head)
	if not always and not Rect2(Vector2.ZERO, size).grow(30.0).has_point(p):
		return false                     # on ne voit pas celui qui parle
	var fs := Style.ts(24)
	var room := minf(360.0, size.x * 0.4)
	var s := Style.F_TEXTE.get_multiline_string_size(Langue.t(t), HORIZONTAL_ALIGNMENT_CENTER, room, fs)
	s.x = minf(room, maxf(s.x, 40.0))
	var k := clampf(left / 0.25, 0.0, 1.0)
	var r := Rect2(p + Vector2(-s.x * 0.5 - 18.0, -s.y - 34.0), s + Vector2(36, 22))
	r.position.x = clampf(r.position.x, 10.0, size.x - r.size.x - 10.0)
	r.position.y = maxf(r.position.y, 88.0)      # jamais sur l'heure ni sur la bourse
	r = beside(r, p.x, main.hud.covered() if main.hud.visible else ([] as Array[Rect2]), size.x)
	var free := stack(r, _placed, 88.0)
	if free.size == Vector2.ZERO and not always:
		return false
	r = free if free.size != Vector2.ZERO else r
	_placed.append(r.grow(5.0))
	_todo.append([r, p, t, k, fs])
	return true


static func stack(r: Rect2, placed: Array[Rect2], top: float) -> Rect2:
	## Monte une bulle au-dessus de celles qui la gênent. Sans place à portée, un rectangle vide.
	var out := r
	for k in placed.size() + 1:
		var y := INF
		for o in placed:
			if o.intersects(out):
				y = minf(y, o.position.y)
		if y == INF:
			return out
		out.position.y = y - r.size.y - 1.0
		if out.position.y < top or r.position.y - out.position.y > LIFT:
			return Rect2()
	return Rect2()


static func beside(r: Rect2, tail: float, taken: Array[Rect2], wide: float) -> Rect2:
	## Écarte une bulle de ce qui est déjà à l'écran : sur le côté si celui qui parle y est encore dessous, sinon plus bas.
	for o in taken:
		if not o.intersects(r):
			continue
		var left := o.get_center().x < wide * 0.5
		var x := o.end.x if left else o.position.x - r.size.x
		if absf(x + r.size.x * 0.5 - tail) < r.size.x * 0.5 - 24.0 and x >= 10.0 and x + r.size.x <= wide - 10.0:
			r.position.x = x
		else:
			r.position.y = o.end.y
	return r
