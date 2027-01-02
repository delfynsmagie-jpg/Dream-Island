class_name CarnetPanel
extends Panneau
## Le carnet : soi et son île. Ce qui touche aux autres et au dehors (amis, photos, événements) est dans le téléphone ; la carte et les
## réglages ont leur bouton en haut de l'écran. Une page ne se trouve jamais à deux endroits (essai « t_doubles »).

signal go(what: String)

const COLS := 3
## [page, nom, pictogramme, couleur, ce que l'on y trouve]
const PAGES := [
	["quetes", "Quêtes", "drapeau", "#6cc9ad", "À faire, idées du jour et chapitres"], ["succes", "Succès", "medaille", "#f2b33d", "Ce que tu as réussi, et la suite"], ["collections", "Collections", "etoile", "#8f7ee6", "Poissons, insectes, fossiles, fleurs…"],
	["recettes", "Recettes", "marteau", "#c9763a", "Tout ce que tu sais fabriquer"], ["potager", "Mon potager", "graine", "#6fb36b", "Ce qui pousse, et où"], ["animaux", "Mes animaux", "patte", "#f0806e", "Tes compagnons et ta ferme"],
	["dessins", "Mes dessins", "palette", "#5aa9c9", "Tes motifs, à porter ou à poser"], ["habitants", "Habitants", "tete", "#e8683c", "Leurs cœurs et ce qu'ils aiment"], ["profil", "Profil", "profil", "#5fb98a", "Ton prénom, ton titre, tes chiffres"],
]
## le téléphone n'arrive qu'au niveau 2 : jusque-là, ces trois pages attendent ici
const EN_ATTENDANT := [
	["evenements", "Événements", "calendrier", "#ffb648", "Ce qui se passe, et quand"], ["amis", "Amis", "amis", "#6b9be6", "Jouer à plusieurs"], ["photo", "Photo", "camera", "#a57ad8", "Garder un souvenir"],
]
const RAPPELS := 3                   ## fois où l'on rappelle où sont passées ces trois pages

var badges := {}

var _grid: GridContainer
var _hint: HBoxContainer


func _init() -> void:
	super("Carnet " + Style.de(String(Jeu.state.name)), Vector2(1180, 650))


static func pages() -> Array:
	## Les pages à montrer maintenant.
	var out := PAGES.filter(func(p: Array) -> bool: return p[0] != "dessins" or Motifs.reached())
	return out if Telephone.open_() else out + EN_ATTENDANT


func _build() -> void:
	_grid = GridContainer.new()
	_grid.columns = COLS
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	body.add_child(_grid)
	for p: Array in pages():
		var t := Tuile.new(Vector2(300, 120), p[1], p[4], Style.icon(p[2]), Color(p[3]))
		t.badge = int(badges.get(p[0], 0))
		t.set_meta("id", p[0])
		t.pressed.connect(func() -> void:
			close()
			go.emit(p[0]))
		_grid.add_child(t)
	var seen := int(Jeu.state.records.get("carnet_rappel", 0))
	if Telephone.open_() and seen < RAPPELS:
		Jeu.state.records["carnet_rappel"] = seen + 1
		_hint = HBoxContainer.new()
		_hint.name = "Rappel"
		_hint.alignment = BoxContainer.ALIGNMENT_CENTER
		_hint.add_theme_constant_override("separation", 10)
		_hint.mouse_filter = MOUSE_FILTER_IGNORE
		var i := TextureRect.new()
		i.texture = Style.icon("telephone")
		i.modulate = Style.CIEL.darkened(0.12)
		i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		i.custom_minimum_size = Vector2(36, 36)
		i.mouse_filter = MOUSE_FILTER_IGNORE
		_hint.add_child(i)
		var l := Style.label("Amis, photos et événements sont dans ton téléphone. La carte et les réglages sont en haut de l'écran.", 22, Style.NUIT_DOUX, Style.F_FORT)
		l.mouse_filter = MOUSE_FILTER_IGNORE
		_hint.add_child(l)
		body.add_child(_hint)


func _layout() -> void:
	super()
	if _grid == null:
		return
	var low := 0.0
	if _hint:
		_hint.reset_size()
		var k := minf(1.0, body.size.x / maxf(_hint.size.x, 1.0))      # une langue plus bavarde s'écrit un peu plus petit
		_hint.scale = Vector2(k, k)
		_hint.position = Vector2((body.size.x - _hint.size.x * k) * 0.5, body.size.y - _hint.size.y * k + 6.0)
		low = _hint.size.y * k + 2.0
	var rows := ceili(_grid.get_child_count() / float(COLS))
	var s := Vector2((body.size.x - 12.0 * (COLS - 1)) / COLS, (body.size.y - low - 12.0 * (rows - 1)) / rows)
	_grid.position = Vector2.ZERO
	for t: Tuile in _grid.get_children():
		t.custom_minimum_size = s.floor()
