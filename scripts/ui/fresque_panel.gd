class_name FresquePanel
extends Panneau
## La fresque du vestibule, vue de près : la peinture, et ce qu'elle raconte morceau par morceau.

const TROUVE := ["La bête est toute petite. Elle sort d'un œuf bleu, et des enfants lui chantent quelque chose.", "Elle a grandi. Elle porte les Rêveurs d'une étoile à l'autre, et personne n'a peur.", "Elle se couche dans la mer. Elle a sommeil. Alors ils plantent des arbres sur son dos, pour lui faire une couverture."]
const MANQUE := ["Il manque un morceau. À l'ouest d'ici, la roche sonne creux.", "Il manque un morceau. On distingue quand même une note de musique.", "Il manque un morceau. Il reste une trace d'eau qui tombe."]
const COTE := ["À gauche", "Au centre", "À droite"]

var _paint: ColorRect
var _sc: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	super("La fresque du vestibule", Vector2(1300, 660))


func _build() -> void:
	_paint = ColorRect.new()
	_paint.name = "Peinture"
	_paint.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fresque_plate.gdshader")
	m.set_shader_parameter("image", load("res://assets/textures/fresque.png"))
	m.set_shader_parameter("roche", load("res://assets/textures/roche.png"))
	_paint.material = m
	body.add_child(_paint)
	_sc = Panneau.scroll()
	body.add_child(_sc)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 14)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sc.add_child(_list)
	_say("Quelqu'un a peint une histoire ici, il y a très longtemps.", Style.NUIT_DOUX, Style.F_TEXTE)
	for k in 3:
		var here := Cavernes.opened(Cavernes.CHESTS[Cavernes.SECRETS[k]])
		m.set_shader_parameter("morceau_%d" % k, 1.0 if here else 0.0)
		_say(COTE[k], Style.CORAIL if here else Style.NUIT_DOUX, Style.F_SOUS, 25)
		_say(TROUVE[k] if here else MANQUE[k], Style.NUIT if here else Style.NUIT_DOUX, Style.F_TEXTE)
	if Cavernes.secrets_found() == 3:
		_say("« Quand elle rêve, l'île flotte. »", Style.LAVANDE, Style.F_SOUS, 27)


func _say(t: String, c: Color, f: Font, s := 23) -> void:
	var l := Style.label(t, s, c, f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(l)


func _layout() -> void:
	super()
	if _paint == null:
		return
	var w := minf(body.size.x * 0.60, body.size.y * 1.88)
	_paint.size = Vector2(w, w / 1.88)
	_paint.position = Vector2(0, (body.size.y - _paint.size.y) * 0.5)
	_sc.position = Vector2(w + 28, 0)
	_sc.size = Vector2(body.size.x - w - 28, body.size.y)
