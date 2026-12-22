class_name DatePanel
extends Panneau
## Choisir un jour et un mois. L'année n'est jamais demandée.

signal picked(date: Array)

var month := 1
var day := 1

var _m: Label
var _d: Label
var _row: Array[Bouton] = []


func _init(value := []) -> void:
	super("Ton anniversaire", Vector2(820, 430))
	if value.size() == 2:
		month = int(value[0])
		day = int(value[1])


func _build() -> void:
	_d = Style.title("", 46)
	_m = Style.title("", 46)
	for l in [_d, _m]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = MOUSE_FILTER_IGNORE
		body.add_child(l)
	for k in 4:
		var b := Bouton.disc(["fleche_g", "fleche_d"][k % 2], 76, Style.SABLE, Style.NUIT)
		b.name = ["JourMoins", "JourPlus", "MoisMoins", "MoisPlus"][k]
		var by: int = -1 if k % 2 == 0 else 1
		b.pressed.connect(func() -> void: _move(by if k < 2 else 0, by if k > 1 else 0))
		_row.append(b)
		body.add_child(b)
	var ok := Bouton.pill("C'est ce jour-là", Style.MENTHE, "gateau", 28)
	ok.name = "Ok"
	ok.pressed.connect(func() -> void:
		picked.emit([month, day])
		close())
	body.add_child(ok)
	var no := Bouton.pill("Ne pas le dire", Style.SABLE.darkened(0.05), "fermer", 24)
	no.name = "Non"
	no.ink = Style.NUIT
	no.pressed.connect(func() -> void:
		picked.emit([])
		close())
	body.add_child(no)
	_move(0, 0)


static func days_in(m: int) -> int:
	return [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]


func _move(d: int, m: int) -> void:
	month = posmod(month - 1 + m, 12) + 1
	day = posmod(mini(day, days_in(month)) - 1 + d, days_in(month)) + 1
	_d.text = str(day)
	_m.text = ProfilPanel.MOIS[month - 1]


func _layout() -> void:
	super()
	if _d == null:
		return
	var w := body.size.x
	var y := 54.0
	_row[0].position = Vector2(30, y)
	_d.position = Vector2(112, y + 4)
	_d.size = Vector2(90, 66)
	_row[1].position = Vector2(208, y)
	_row[2].position = Vector2(w - 418, y)
	_m.position = Vector2(w - 338, y + 4)
	_m.size = Vector2(230, 66)
	_row[3].position = Vector2(w - 102, y)
	var ok: Bouton = body.get_node("Ok")
	var no: Bouton = body.get_node("Non")
	ok.size = ok.custom_minimum_size
	no.size = no.custom_minimum_size
	ok.position = Vector2(w * 0.5 + 8, body.size.y - ok.size.y - 6)
	no.position = Vector2(w * 0.5 - no.size.x - 8, body.size.y - no.size.y - 6)
