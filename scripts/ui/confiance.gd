class_name ConfiancePanel
extends ChoixPanel
## Les cinq conditions d'un être rare, chacune avec son avancée. Rien de caché, rien au hasard.

var who := ""


func _init(w: String) -> void:
	var h: Dictionary = Db.habitants[w]
	super("La confiance %s" % Style.de(h.nom), "Pour qu'elle vienne vivre sur ton île, il faut les cinq. Rien ne presse : ce qui est fait reste fait." if w in ["aurore", "lyra"] else "Pour qu'il vienne vivre sur ton île, il faut les cinq. Rien ne presse : ce qui est fait reste fait.", Vector2(1260, 700))
	who = w
	stay = true
	for t: Dictionary in Celestes.terms(w):
		var done: bool = int(t.a) >= int(t.n)
		options.append([t.t, "C'est fait !" if done else "%d sur %d" % [int(t.a), int(t.n)], t.tex, func() -> void: pass, true, Style.MENTHE if done else Style.LAVANDE])


func _build() -> void:
	super()
	var k := 0
	for t: Dictionary in Celestes.terms(who):
		var tile: Tuile = _list.get_child(k)
		tile.mark = "valider" if int(t.a) >= int(t.n) else ""
		k += 1
