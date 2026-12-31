class_name NouvellesPanel
extends LivrePanel
## Tout ce qui est arrivé, du plus récent au plus ancien : ce qui s'ouvre, ce qui commence, ce qui attend.

var tel: Telephone


func _init(t: Telephone) -> void:
	super("Nouveautés", Vector2(1330, 684))
	tel = t
	side_w = 520.0
	cell = Vector2(620, 104)


func entries(_t: String) -> Array:
	return range((Nouvelles.store().l as Array).size()).map(func(k: int) -> Dictionary: return {"id": str(k)})


func empty_text(_t: String) -> String:
	return "Rien de neuf pour l'instant. Dès que quelque chose s'ouvre ou commence, c'est écrit ici."


func new_cell(e: Dictionary) -> Case:
	var n: Dictionary = Nouvelles.store().l[int(e.id)]
	var c := Tuile.new(cell, n.t, Telephone.when(int(n.j), float(n.h)), Style.icon(n.i), Style.CORAIL if not n.lu else Style.LAVANDE)
	c.badge = 0 if n.lu else 1
	return c


func sheet(id: String) -> Dictionary:
	var n: Dictionary = Nouvelles.store().l[int(id)]
	if not n.lu:
		n["lu"] = true
		tel.main.nouvelles.refresh()
	var b := []
	var to: String = n.get("o", "")
	if to != "":
		b.append(["Aller voir", Style.MENTHE, "valider", func() -> void:
			close()
			tel.go_to.call_deferred(to)])
	return {"tex": Style.icon(n.i), "teinte": Style.CORAIL, "nom": n.t, "sous": Telephone.when(int(n.j), float(n.h)), "desc": n.x, "boutons": b}


func close() -> void:
	Nouvelles.read_all()
	tel.main.nouvelles.refresh()
	super()
