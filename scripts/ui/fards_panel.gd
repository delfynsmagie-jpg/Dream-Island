class_name FardsPanel
extends LivrePanel
## Le nuancier de Boréal : dix-sept visages. Une peinture apprise se remet autant de fois que l'on veut.

var sys: Fards
var done := ""                       ## ce que l'on a choisi, « rien » pour se débarbouiller


func _init(s: Fards) -> void:
	super("Peintures de visage", Vector2(1260, 670))
	sys = s
	side_w = 440.0
	cell = Vector2(140, 140)
	sel = String(Jeu.state.look.get("fard", ""))


func entries(_t: String) -> Array:
	return Fards.TOUS.keys().map(func(id: String) -> Dictionary: return {"id": id, "tex": Fards.icon(id), "verrou": not Fards.known(id) and not Fards.offered(id),
		"marque": "valider" if Jeu.state.look.get("fard", "") == id else ""})


func sheet(id: String) -> Dictionary:
	var f: Array = Fards.TOUS[id]
	var on: bool = Jeu.state.look.get("fard", "") == id
	var b := []
	var l := []
	if on:
		b.append(["Se débarbouiller", Style.SABLE.darkened(0.05), "goutte", func() -> void: _take("rien")])
	elif Fards.known(id):
		b.append(["Remettre", Style.MENTHE, "maquillage", func() -> void: _take(id)])
	elif Fards.offered(id):
		var rich: bool = int(Jeu.state.songes) >= int(f[1])
		l.append([Style.icon("songe"), Besoins.coins(int(f[1])), rich, Besoins.OR])
		b.append(["Peindre", Style.MENTHE, "maquillage", func() -> void: _take(id), rich])
	else:
		l.append([Style.icon("verrou"), Fards.when(id), false])
	if not on and Jeu.state.look.get("fard", "") != "":
		b.append(["Se débarbouiller", Style.SABLE.darkened(0.05), "goutte", func() -> void: _take("rien")])
	return {"tex": Fards.icon(id), "nom": f[0], "sous": "Tu la connais" if Fards.known(id) else "", "desc": "À remettre quand tu veux, ici ou devant ton armoire." if Fards.known(id) else "Une fois apprise, elle est à toi : tu la remets quand tu veux.", "lignes": l, "boutons": b}


func _take(id: String) -> void:
	if id != "rien" and not sys.learn(id):
		Son.play("refus", -6.0)
		return
	done = id
	close()
