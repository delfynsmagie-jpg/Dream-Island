class_name PartieDefi
extends PartieRecre
## Ce que les jeux des maisons de défis ont en commun : le lieu autour de nous, une manette à eux, leur caméra.

var place: LieuDefi
var pad: Manette
var held := false                    ## une question est ouverte ; seul, tout s'arrête
var _eye := Vector3.INF


func setup(r: Parties, d: Dictionary) -> void:
	place = r.place() as LieuDefi
	super(r, d)
	move_child(_close, -1)


func add_pad(tip: String) -> void:
	pad = Manette.new()
	pad.tip = tip
	add_child(pad)


func start_at() -> Array:
	## Où l'on se place, et vers où l'on regarde.
	return [Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z), Vector2(0, -1)]


func paused() -> bool:
	return held and alone()


func hold(on: bool) -> void:
	held = on
	pad.frozen = on


func drive() -> Vector2:
	## Le manche, dans le sens de l'écran.
	if not running or held or not may_move():
		return Vector2.ZERO
	var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	return k.limit_length(1.0) if k != Vector2.ZERO else pad.stick


func may_move() -> bool:
	return true


func quit_text() -> String:
	return "Cette partie ne comptera pas. Tu pourras recommencer tout de suite."


func keeps() -> bool:
	## Vrai si ce qui est gagné reste gagné quand on s'arrête avant la fin.
	return false


func finish_scene(res: Dictionary) -> void:
	## La petite fête de la fin.
	pad.frozen = true
	pad.visible = false
	main.player.stop_path()
	main.player.avatar.play_action("happy")
	main.player.avatar.set_expression("rieur" if res.gagne else "content", 5.0)


func camera(_delta: float) -> Array:
	return []


func rel() -> Vector2:
	return main.player.pos2() - Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)


func cross_on() -> bool:
	return running


func cross_at() -> Vector2:
	var m := Style.safe_margins(self)
	return Vector2(m.x + 8.0, m.y + 4.0)                 # en haut à gauche, comme dans toutes les courses


func _draw() -> void:
	if main == null:
		return
	_bubbles()
	_tags()
	_paint()
	if _word_t > 0.0 and big_word():
		_text(Style.F_TITRE, _word, Vector2(size.x * 0.5, Style.safe_margins(self).y + word_y), 44, Color(_word_col, clampf(_word_t * 3.0, 0.0, 1.0)))


func big_word() -> bool:
	return true


func tune() -> String:
	## L'air qui accompagne la partie en ce moment.
	return ""
