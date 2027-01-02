class_name PartieRecre
extends Control
## Ce que tous les jeux de la récré ont en commun : le temps, les copains, l'affichage. Le jeu lui-même est dans une sous-classe.
## À plusieurs, un seul téléphone mène la partie (`boss`) : il fait bouger les habitants et compte les points ; les autres montrent ce qu'il dit.

signal ended

const SOLEIL := Color("#ffb52e")
const LUNE := Color("#7b6cf0")
const EQUIPES := ["Les Soleils", "Les Lunes"]

var main: Main
var recess: Parties
var kind := ""
var rank := 0
var t := 0.0
var limit := 90.0
var running := false
var boss := true
var feast := false                   ## commencée dans la maison de l'heure : les points comptent double
var crew: Array = []                 ## numéros des vrais joueurs, moi compris ; seul : [mon numéro]
var pals: Array[Copain] = []
var marks: Array[Node3D] = []        ## objets posés le temps du jeu
var word_y := 154.0                  ## hauteur des grands mots, sous la pastille
var plate := 330.0                   ## largeur de la pastille du haut
var shut := false                    ## les yeux fermés : rien d'autre à l'écran
var acts: Array = ["rien"]           ## ce que le gros bouton propose encore pendant la partie

var _close: Bouton
var _word := ""
var _word_t := 0.0
var _word_col := Color.WHITE
var _clock := 0.0


func setup(r: Parties, d: Dictionary) -> void:
	recess = r
	main = r.main
	kind = d.k
	rank = d.r
	boss = d.get("mene", true)
	crew = d.get("eq", [r.me()])
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = Style.theme()
	_close = Bouton.cross(func() -> void: recess.ask_quit(), 70.0)
	add_child(_close)
	_prepare(d)


func go() -> void:
	running = true
	main.player.pace = 1.0               # le ventre vide ou un plat « Pied léger » ne comptent pas dans un jeu (voir Repas.tick, qui s'arrête parfois)


func alone() -> bool:
	return crew.size() < 2


# --- à écrire dans chaque jeu ---------------------------------------------------------------------------------------------------------

func _prepare(_d: Dictionary) -> void:
	pass


func _turn(_delta: float) -> void:
	pass


func hears(_from: int, _d: Dictionary) -> void:
	pass


func left_by(id: int) -> void:
	## Un joueur s'en va au milieu de la partie.
	crew.erase(id)


func may_go_on() -> bool:
	## Celui qui mène s'en va : un autre téléphone peut-il prendre la suite ?
	return false


func lead() -> void:
	## C'est à moi de mener, maintenant. Chaque jeu reprend ici ce que seul celui qui mène savait.
	boss = true


func result() -> Dictionary:
	## {etoiles, part (0 à 1), mot, lignes, gagne}
	return {"etoiles": 0, "part": 0.0, "mot": "", "lignes": [], "gagne": false}


# --- derrière la porte d'une maison (voir PartieDefi et JeuMaison) : la place de départ, le manche, le regard, la fin ---------------------

func start_at() -> Array:
	return [main.player.pos2(), Vector2(0, -1)]


func drive() -> Vector2:
	return Vector2.ZERO


func camera(_delta: float) -> Array:
	return []


func hold(_on: bool) -> void:
	pass


func quit_text() -> String:
	return ""


func keeps() -> bool:
	return false


func tune() -> String:
	return ""


func finish_scene(_res: Dictionary) -> void:
	pass


func cheers(_c: Copain, _res: Dictionary) -> bool:
	## Cet habitant saute-t-il de joie à la fin ?
	return true


func townsfolk() -> Array:
	## Les habitants pris par la partie : on ne les croise pas aussi dans la rue.
	return pals.map(func(c: Copain) -> String: return c.who)


func my_start() -> Array:
	## [ma place au départ, où je regarde] ; vide : devant le kiosque.
	return []


func covers(_p: Vector2) -> bool:
	## Un passant qui flâne ici gênerait la partie.
	return false


func _paint() -> void:
	pass


# --- le temps qui passe ------------------------------------------------------------------------------------------------------------------

func paused() -> bool:
	## Seul, ouvrir son sac ou la carte arrête le jeu. À plusieurs, il continue pour tout le monde.
	return alone() and (main.mode != Main.Mode.JEU or main._busy)


func veiled() -> bool:
	## Seul, quand autre chose occupe l'écran, l'affichage du jeu s'efface.
	return main.mode != Main.Mode.JEU and alone()


func _process(delta: float) -> void:
	delta = minf(delta, 0.1)             # un téléphone qui peine garde quand même la bonne heure
	_clock += delta
	_word_t -= delta
	if running and not paused():
		t += delta
		_turn(delta)
	elif not running:
		for c in pals:
			if is_instance_valid(c):
				c.step(delta)
	_close.visible = cross_on()
	_close.size = _close.custom_minimum_size
	_close.position = cross_at()
	queue_redraw()


func cross_on() -> bool:
	## La croix se voit-elle ? Il n'y a qu'une réponse par image : cachée puis remontrée, elle oublierait le doigt posé dessus.
	return running and main.mode == Main.Mode.JEU and not shut


func cross_at() -> Vector2:
	return Vector2(size.x * 0.5 + plate * 0.5 + 14.0, Style.safe_margins(self).y + 54.0 - _close.size.y * 0.5)


func over() -> void:
	if running:
		running = false
		ended.emit()


func left() -> float:
	return maxf(0.0, limit - t)


func _exit_tree() -> void:
	for c in pals:
		if is_instance_valid(c):
			c.queue_free()
	pals.clear()
	for n in marks:
		if is_instance_valid(n):
			n.queue_free()
	marks.clear()


# --- outils ------------------------------------------------------------------------------------------------------------------------------

func thing(what: String, p: Vector2, yaw := 0.0, up := 0.0) -> Node3D:
	## Pose un modèle de la récré au sol.
	var n := MeshInstance3D.new()
	n.mesh = Modeles.mesh("recre", what)
	n.material_override = Modeles.objet({"lueur_jour": 0.5})
	n.layers = 1 | 4
	n.visibility_range_end = 70.0
	main.world.add_child(n)
	n.position = Vector3(p.x, main.walk.height(p.x, p.y) + up, p.y)
	n.rotation.y = yaw
	marks.append(n)
	return n


func ring(col: Color, r := 0.5) -> MeshInstance3D:
	## Un anneau de couleur aux pieds de quelqu'un.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in 33:
		var a := TAU * k / 32.0
		for q: float in [r - 0.09, r]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(cos(a) * q, 0.05, sin(a) * q))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func friend(id: int) -> Ami:
	var a: Variant = main.share.pals().get(id, {}).get("noeud")
	return a if a is Ami and is_instance_valid(a) else null


func spot_of(id: int) -> Vector2:
	## Où se trouve ce joueur en ce moment.
	if id == recess.me():
		return main.player.pos2()
	var a := friend(id)
	return a.pos2() if a else Vector2(9999, 9999)


func name_of(id: int) -> String:
	if id == recess.me():
		return Jeu.state.name
	return String(main.share.pals().get(id, {}).get("nom", "?"))


func say(text: String, seconds := 1.8, col := Color.WHITE) -> void:
	_word = text
	_word_t = seconds
	_word_col = col


# --- affichage ----------------------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	if main == null or veiled():
		return
	_bubbles()
	_tags()
	_paint()
	if _word_t > 0.0:
		_text(Style.F_TITRE, _word, Vector2(size.x * 0.5, Style.safe_margins(self).y + word_y), 36, Color(_word_col, clampf(_word_t * 3.0, 0.0, 1.0)))


func _tags() -> void:
	pass                                 ## les noms au-dessus des têtes : dessinés d'abord, ils passent sous les pastilles et les tableaux


func _text(f: Font, s: String, p: Vector2, px: int, col: Color) -> void:
	var w := f.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string_outline(f, p - Vector2(w * 0.5, 0), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, 10, Color(0.16, 0.13, 0.32, 0.85 * col.a))
	draw_string(f, p - Vector2(w * 0.5, 0), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _plate(w: float) -> Vector2:
	## La grande pastille du haut de l'écran ; rend son centre.
	var m := Style.safe_margins(self)
	plate = w
	draw_style_box(Style.box(Color(Style.CREME, 0.96), 40, 0, 6), Rect2(size.x * 0.5 - w * 0.5, m.y + 10, w, 88))
	return Vector2(size.x * 0.5, m.y + 54.0)


func _dial(c: Vector2) -> void:
	## Le temps qui reste, dans un anneau qui se vide.
	var hurry := left() < 12.0 and running
	draw_arc(c, 30, -PI * 0.5, -PI * 0.5 + TAU * clampf(left() / limit, 0.0, 1.0), 48, Style.CORAIL if hurry else Style.LAVANDE, 8.0, true)
	var s := str(ceili(left()))
	var w := Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	draw_string(Style.F_TITRE, c + Vector2(-w * 0.5, 9), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Style.CORAIL if hurry else Style.NUIT)


func _count(at: Vector2, icon: String, s: String, col := Style.CORAIL) -> float:
	draw_texture_rect(Style.icon(icon), Rect2(at.x, at.y - 22, 44, 44), false, col)
	draw_string(Style.F_TITRE, at + Vector2(54, 13), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Style.NUIT)
	return 54.0 + Style.F_TITRE.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x


func _pointer(to: Vector2, col: Color, text := "", from := 128.0) -> void:
	## Une flèche qui tourne autour du joueur et montre un endroit.
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := main.player.global_position + Vector3(0, 0.6, 0)
	if cam.is_position_behind(p):
		return
	var o := cam.unproject_position(p)
	var way := (to - main.player.pos2()).normalized()
	var dir := (cam.unproject_position(p + Vector3(way.x, 0, way.y) * 1.2) - o).normalized()
	if dir.length() < 0.5:
		return
	var at := o + dir * (from + 8.0 * sin(_clock * 6.0))
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([at + dir * 34, at - dir * 16 + side * 28, at - dir * 4, at - dir * 16 - side * 28]), Color(0.16, 0.13, 0.32, 0.75))
	draw_colored_polygon(PackedVector2Array([at + dir * 27, at - dir * 11 + side * 21, at - dir * 1, at - dir * 11 - side * 21]), col)
	if text != "":
		_text(Style.F_TITRE, text, at + dir * 62 + Vector2(0, 10), 26, Color.WHITE)


func over_head(p: Vector3) -> Vector2:
	## Où cela tombe à l'écran, ou loin dehors si c'est derrière nous.
	var cam := get_viewport().get_camera_3d()
	return Vector2(-9999, -9999) if cam == null or cam.is_position_behind(p) else cam.unproject_position(p)


func _bubbles() -> void:
	for c in pals:
		if is_instance_valid(c) and c.visible and c.words_left > 0.0:
			_bubble(over_head(c.global_position + Vector3(0, 1.62, 0)), c.words, clampf(c.words_left * 4.0, 0.0, 1.0))


func _bubble(p: Vector2, s: String, fade := 1.0) -> void:
	if not Rect2(Vector2.ZERO, size).grow(40.0).has_point(p):
		return
	var px := Style.ts(23)
	var w := Style.F_FORT.get_string_size(Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var r := Rect2(p.x - w * 0.5 - 16, p.y - px - 26, w + 32, px + 20)
	draw_style_box(Style.box(Color(Style.CREME, 0.97 * fade), 18, 0, 4), r)
	draw_colored_polygon(PackedVector2Array([Vector2(p.x - 9, r.end.y - 1), Vector2(p.x + 9, r.end.y - 1), Vector2(p.x, r.end.y + 11)]), Color(Style.CREME, 0.97 * fade))
	draw_string(Style.F_FORT, Vector2(r.position.x + 16, r.end.y - 14), Langue.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Style.NUIT, fade))
