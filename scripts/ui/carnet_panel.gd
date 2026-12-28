class_name CarnetPanel
extends Panneau
## Le carnet : une page de garde d'où l'on ouvre tout le reste.

signal go(what: String)

const PAGES := [
	["quetes", "Quêtes", "drapeau", "#6cc9ad"], ["carte", "Carte", "carte", "#4fb3a5"], ["histoires", "Histoires", "quete", "#ff8d78"], ["objectifs", "Idées du jour", "valider", "#8cc4f4"], ["potager", "Mon potager", "graine", "#6fb36b"], ["succes", "Succès", "medaille", "#f2b33d"],
	["animaux", "Mes animaux", "patte", "#f0806e"], ["dessins", "Mes dessins", "palette", "#5aa9c9"], ["collections", "Collections", "etoile", "#8f7ee6"], ["recettes", "Recettes", "marteau", "#c9763a"], ["calendrier", "Calendrier", "calendrier", "#f79ab5"], ["evenements", "Événements", "chrono", "#7f9cf0"], ["habitants", "Habitants", "tete", "#e8683c"],
	["profil", "Profil", "profil", "#5fb98a"], ["amis", "Amis", "amis", "#6b9be6"], ["photo", "Photo", "camera", "#a57ad8"], ["reglages", "Réglages", "reglages", "#8a86a6"],
]

var badges := {}
var closed_pages := []               ## pages à cacher

var _grid: GridContainer


func _init() -> void:
	super("Carnet " + Style.de(String(Jeu.state.name)), Vector2(1180, 650))


func _build() -> void:
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	body.add_child(_grid)
	for p: Array in PAGES:
		if p[0] in closed_pages or p[0] == "dessins" and not Motifs.reached():
			continue
		var t := Tuile.new(Vector2(200, 140), p[1], "", Style.icon(p[2]), Color(p[3]))
		t.wide = false
		t.badge = int(badges.get(p[0], 0))
		t.set_meta("id", p[0])
		t.pressed.connect(func() -> void:
			close()
			go.emit(p[0]))
		_grid.add_child(t)


func _layout() -> void:
	super()
	if _grid == null:
		return
	var n := _grid.get_child_count()
	var cols := 4 if n <= 12 or n == 16 else 5
	var rows := ceili(n / float(cols))
	_grid.columns = cols
	_grid.position = Vector2.ZERO
	var s := Vector2((body.size.x - 12.0 * (cols - 1)) / cols, (body.size.y - 12.0 * (rows - 1)) / rows)
	for t: Tuile in _grid.get_children():
		t.custom_minimum_size = s.floor()
