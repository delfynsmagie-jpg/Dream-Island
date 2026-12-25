class_name Etiquettes
extends Control
## Prénoms et bulles de texte au-dessus des amis, dessinés à plat pour rester lisibles de loin.

const REACH := 30.0

var main: Main
var share: Partage
var mine := ""                       ## mon dernier message
var mine_left := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func say(t: String) -> void:
	mine = t
	mine_left = clampf(3.0 + t.length() * 0.07, 3.5, 9.0)


func _process(delta: float) -> void:
	mine_left = maxf(0.0, mine_left - delta)
	visible = share != null and (share.role != "" or _chatter()) and main.mode in [Main.Mode.JEU, Main.Mode.DIALOGUE] and main.voile.is_open()
	if visible:
		queue_redraw()


func _chatter() -> bool:
	return main.folk != null and main.folk.all.values().any(func(v: Villager) -> bool: return v is Voisin and (v as Voisin).words_left > 0.0)


func _draw() -> void:
	var cam := main.cam.cam
	for v: Villager in main.folk.all.values():
		# ce que se disent les villageois, quand on est assez près pour l'entendre
		if v is Voisin and (v as Voisin).words_left > 0.0 and v.is_visible_in_tree() and v != main.talk_with and v.global_position.distance_to(main.player.global_position) < Causettes.NEAR:
			_bubble(cam, v.global_position + Vector3(0, 0.12, 0), (v as Voisin).words, (v as Voisin).words_left)
	if share.role == "":
		return
	if mine_left > 0.0 and main.mode == Main.Mode.JEU:
		_bubble(cam, main.player.global_position, mine, mine_left)
	for id: int in share.friends:
		var a: Ami = share.friends[id].get("noeud")
		if a == null or not a.visible:
			continue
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
	var w := Style.F_FORT.get_string_size(a.nom, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var ic := ""
	if int(a.state.get("etat", 0)) & Ami.Etat.CHANTIER:
		ic = "marteau"
	elif int(a.state.get("etat", 0)) & Ami.Etat.OCCUPE:
		ic = "parler"
	var iw := 28.0 if ic != "" else 0.0
	var r := Rect2(p + Vector2(-(w + iw) * 0.5 - 12.0, -fs * 1.55), Vector2(w + iw + 24.0, fs * 1.55))
	draw_style_box(Style.box(Color(Style.NUIT, 0.62 * fade), 16, 0, 0), r)
	draw_string(Style.F_FORT, Vector2(r.position.x + 12.0, r.end.y - fs * 0.44), a.nom, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, fade))
	if ic != "":
		draw_texture_rect(Style.icon(ic), Rect2(Vector2(r.end.x - 34.0, r.get_center().y - 12.0), Vector2(24, 24)), false, Color(1, 1, 1, fade))


func _bubble(cam: Camera3D, who: Vector3, t: String, left: float) -> void:
	var head := who + Vector3(0, 1.46, 0)
	if cam.is_position_behind(head):
		return
	var p := cam.unproject_position(head)
	var fs := Style.ts(24)
	var room := minf(360.0, size.x * 0.4)
	var s := Style.F_TEXTE.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, room, fs)
	s.x = minf(room, maxf(s.x, 40.0))
	var k := clampf(left / 0.25, 0.0, 1.0)
	var r := Rect2(p + Vector2(-s.x * 0.5 - 18.0, -s.y - 34.0), s + Vector2(36, 22))
	r.position.x = clampf(r.position.x, 10.0, size.x - r.size.x - 10.0)
	r.position.y = maxf(r.position.y, 88.0)      # jamais sur l'heure ni sur la bourse
	r = beside(r, p.x, main.hud.covered() if main.hud.visible else ([] as Array[Rect2]), size.x)
	draw_style_box(Style.box(Color(Style.CREME, 0.97 * k), 22, 0, 8), r)
	var c := Vector2(clampf(p.x, r.position.x + 24.0, r.end.x - 24.0), r.end.y)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-10, -2), c + Vector2(10, -2), c + Vector2(0, 12)]), Color(Style.CREME, 0.97 * k))
	draw_multiline_string(Style.F_TEXTE, r.position + Vector2(18, 10 + Style.F_TEXTE.get_ascent(fs)), t, HORIZONTAL_ALIGNMENT_CENTER, s.x, fs, -1, Color(Style.NUIT, k))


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
