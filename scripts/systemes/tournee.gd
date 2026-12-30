class_name Tournee
extends Control
## La tournée du courrier : un vélo prêté, des colis, des portes marquées d'une étoile dans toute la ville. L'ordre est libre, le temps est compté.
## On joue avec les commandes habituelles ; ce nœud est aussi son affichage : temps, colis restants, flèche vers la porte la plus proche.

signal ended

const VITESSE := 4.4                 ## mètres par seconde, en ville, avec les virages
## apprenti, confirmé, maître : colis, marge sur le meilleur temps
const RANGS := [[4, 1.85], [6, 1.5], [8, 1.22]]
const PRES := 2.1

var main: Main
var rank := 0
var doors: Array = []                ## {p, nom, noeud, fait}
var t := 0.0
var limit := 60.0
var running := false
var done := 0
var _arrow := 0.0
var _word := ""
var _word_t := 0.0
var _slow := 0.0


func setup(m: Main, r: int, from: Vector2) -> void:
	main = m
	rank = r
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	var spots := addresses().filter(func(a: Dictionary) -> bool: return a.p.distance_to(from) > 16.0 and main.walk.connected(from, a.p))
	spots.shuffle()
	var people: Array = Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.townie(w) and not Citadins.keeper(w))
	people.shuffle()
	for a: Dictionary in spots:
		if doors.size() >= int(RANGS[rank][0]):
			break
		if doors.all(func(d: Dictionary) -> bool: return d.p.distance_to(a.p) > 13.0):
			doors.append({"p": a.p, "nom": Db.habitants[people[doors.size() % people.size()]].nom, "fait": false, "noeud": _mark(a.p)})
	limit = best_time(from) * float(RANGS[rank][1]) + 6.0


func addresses() -> Array:
	## Toutes les portes de la ville : immeubles et magasins.
	var out := []
	for id: String in Jeu.monde.batiments:
		var o: Dictionary = Jeu.monde.batiments[id]
		if o.b in ["scene", "grande_roue", "fontaine_etoile", "grande_tour", "grand_port"] or not Db.points.has(o.b):
			continue
		var s := Batiments.threshold_of(o.b)
		var p := Batiments.local2(Vector2(o.x, o.z), deg_to_rad(o.r), s.x, s.y + 0.55)
		if not main.walk.blocked(p, 0.3):
			out.append({"id": id, "p": p})
	return out


func best_time(from: Vector2) -> float:
	## Le temps d'un bon livreur : toujours la porte la plus proche.
	var left := doors.map(func(d: Dictionary) -> Vector2: return d.p)
	var at := from
	var l := 0.0
	while not left.is_empty():
		left.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(at) < b.distance_to(at))
		var road := main.walk.path_length(at, left[0])
		l += road if road > 0.0 else at.distance_to(left[0]) * 1.4
		at = left.pop_front()
	return l / VITESSE + 1.2 * doors.size()


func _mark(p: Vector2) -> Node3D:
	var n := Node3D.new()
	main.world.add_child(n)
	n.position = Vector3(p.x, main.walk.height(p.x, p.y), p.y)
	for what: String in ["balise", "colis"]:
		var m := MeshInstance3D.new()
		m.name = what
		m.mesh = Modeles.mesh("metiers", what)
		m.material_override = Modeles.objet()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if what == "colis":
			m.position.y = 1.25
			m.scale = Vector3.ONE * 1.35
		n.add_child(m)
	return n


func go() -> void:
	running = true


func stop() -> void:
	running = false
	for d: Dictionary in doors:
		if is_instance_valid(d.noeud):
			d.noeud.queue_free()


func _exit_tree() -> void:
	stop()


func nearest() -> Dictionary:
	var best := {}
	var bd := 1e9
	for d: Dictionary in doors:
		var l: float = d.p.distance_to(main.player.pos2())
		if not d.fait and l < bd:
			bd = l
			best = d
	return best


func _process(delta: float) -> void:
	_word_t -= delta
	_arrow += delta
	for d: Dictionary in doors:
		if not d.fait and is_instance_valid(d.noeud):
			(d.noeud.get_node("balise") as Node3D).rotation.y += delta * 0.7
			var c := d.noeud.get_node("colis") as Node3D
			c.rotation.y += delta * 1.4
			c.position.y = 1.25 + 0.10 * sin(_arrow * 2.6 + d.p.x)
	if running and main.mode == Main.Mode.JEU and not main._busy:
		t += minf(delta, 0.1)
		for d: Dictionary in doors:
			if not d.fait and d.p.distance_to(main.player.pos2()) < PRES:
				_deliver(d)
		if done >= doors.size() or t >= limit:
			running = false
			ended.emit()
	queue_redraw()


func _deliver(d: Dictionary) -> void:
	d.fait = true
	done += 1
	Son.play("sonnette", -5.0)
	Son.play("songes", -9.0, 1.0 + 0.05 * done)
	Settings.vibrate(20)
	main.fx.burst("etoile", d.noeud.position + Vector3(0, 1.2, 0), 14)
	var tw: Tween = (d.noeud as Node3D).create_tween()
	tw.tween_property(d.noeud, "scale", Vector3.ONE * 0.05, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(d.noeud.queue_free)
	_word = "%s : merci !" % d.nom
	_word_t = 1.8


func score() -> float:
	## Livrer compte pour l'essentiel ; le temps qui reste fait la différence.
	var k := float(done) / maxi(1, doors.size())
	return clampf(k * 0.66 + (clampf((limit - t) / limit * 1.35, 0.0, 0.34) if k >= 1.0 else 0.0), 0.0, 1.0)


func lines() -> Array:
	var l := [["cadeau", "%d colis livré%s sur %d" % [done, "s" if done > 1 else "", doors.size()]]]
	l.append(["chrono", "%d secondes d'avance" % int(limit - t) if done >= doors.size() else "Le temps est écoulé"])
	return l


func _text(f: Font, s: String, at: Vector2, px: int, col: Color) -> void:
	var w := f.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string_outline(f, at - Vector2(w * 0.5, 0), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, 9, Color(0.16, 0.13, 0.32, 0.85 * col.a))
	draw_string(f, at - Vector2(w * 0.5, 0), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _draw() -> void:
	if main == null or main.mode != Main.Mode.JEU:
		return
	var m := Style.safe_margins(self)
	var c := Vector2(size.x * 0.5, m.y + 56.0)
	var left := maxf(0.0, limit - t)
	var hurry := left < 15.0
	draw_style_box(Style.box(Color(Style.CREME, 0.96), 40, 0, 6), Rect2(c.x - 128, m.y + 10, 256, 88))
	draw_arc(c - Vector2(78, 2), 30, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / limit, 0.0, 1.0), 48, Style.CORAIL if hurry else Style.LAVANDE, 8.0, true)
	var ts := str(ceili(left))
	var tw := Style.F_TITRE.get_string_size(Langue.t(ts), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	draw_string(Style.F_TITRE, c - Vector2(78 + tw * 0.5, -7), Langue.t(ts), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Style.CORAIL if hurry else Style.NUIT)
	draw_texture_rect(Style.icon("cadeau"), Rect2(c.x - 34, m.y + 32, 44, 44), false, Style.CORAIL)
	draw_string(Style.F_TITRE, Vector2(c.x + 20, m.y + 66), Langue.t("%d/%d" % [done, doors.size()]), HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Style.NUIT)
	if _word_t > 0.0:
		_text(Style.F_TITRE, _word, Vector2(size.x * 0.5, m.y + 150.0), 34, Color(1, 1, 1, clampf(_word_t * 3.0, 0.0, 1.0)))
	var d := nearest()
	var cam := get_viewport().get_camera_3d()
	if d.is_empty() or cam == null:
		return
	# la flèche tourne autour du joueur et montre la porte la plus proche
	var pl := main.player.global_position + Vector3(0, 0.6, 0)
	var far := (d.p as Vector2).distance_to(main.player.pos2())
	if cam.is_position_behind(pl):
		return
	var o := cam.unproject_position(pl)
	var way: Vector2 = ((d.p as Vector2) - main.player.pos2()).normalized()
	var ahead := cam.unproject_position(pl + Vector3(way.x, 0, way.y) * 1.2)
	var dir := (ahead - o).normalized()
	if dir.length() < 0.5:
		return
	var at := o + dir * (128.0 + 8.0 * sin(_arrow * 6.0))
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([at + dir * 34, at - dir * 16 + side * 28, at - dir * 4, at - dir * 16 - side * 28]), Color(0.16, 0.13, 0.32, 0.75))
	draw_colored_polygon(PackedVector2Array([at + dir * 27, at - dir * 11 + side * 21, at - dir * 1, at - dir * 11 - side * 21]), Color("#ffd45e"))
	_text(Style.F_TITRE, "%d m" % roundi(far), at + dir * 62 + Vector2(0, 10), 26, Color.WHITE)
