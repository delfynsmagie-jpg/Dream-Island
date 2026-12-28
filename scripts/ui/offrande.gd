class_name OffrandePanel
extends ChoixPanel
## Ce que demande le Grand Soleil, une ligne par ressource. Ce que l'on donne reste donné ; on revient quand on veut.

const OU := {
	"coton_nuage": "Secoue les cotonniers",
	"eclat_soleil": "Casse les cristaux dorés à la pioche",
	"plume_aurore": "Par terre, sur tous les îlots",
	"goutte_arc": "Au pied de l'arc-en-ciel, chaque jour",
	"fil_lumiere": "La nuit, de 20 h à 6 h, un peu partout",
}

var sky: Nuages


func _init(n: Nuages) -> void:
	super("Le Grand Soleil", "Il se lèvera quand il aura tout ce qu'il lui faut. Touche une ligne pour donner ce que tu as : ce qui est donné reste donné.", Vector2(1060, 690))
	sky = n
	stay = true
	for id: String in Nuages.OFFRANDE:
		var r := _row(id)
		options.append([r[0], r[1], Db.icon(id), func() -> void: _give(id), r[2], Style.SOLEIL])


func _row(id: String) -> Array:
	var g := Nuages.given(id)
	var n := int(Nuages.OFFRANDE[id])
	var got := Jeu.total(id)
	if g >= n:
		return ["%s : %d sur %d" % [Db.item_name(id), n, n], "C'est complet. Merci !", false]
	return ["%s : %d sur %d" % [Db.item_name(id), g, n], "Tu en as %d : touche pour donner." % got if got > 0 else "%s." % OU[id], got > 0]


func _build() -> void:
	super()
	_mark()


func _mark() -> void:
	var k := 0
	for id: String in Nuages.OFFRANDE:
		var t: Tuile = _list.get_child(k)
		var r := _row(id)
		t.title = r[0]
		t.text = r[1]
		t.on = r[2]
		t.mark = "valider" if Nuages.given(id) >= int(Nuages.OFFRANDE[id]) else ""
		t.queue_redraw()
		k += 1


func _give(id: String) -> void:
	var n := sky.give(id)
	if n <= 0:
		Son.play("refus", -8.0)
		return
	Son.play("cristal", -4.0, 1.1)
	Settings.vibrate(25)
	_mark()
	if Nuages.offering_done():
		close()
		sky.ceremony()
