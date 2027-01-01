class_name LieuGalerie
extends LieuSpecial
## La Galerie des Merveilles : Opaline à son comptoir, une alcôve pour les tenues, une autre pour les compagnons, deux îlots de socles
## qui tournent, le coffre aux piécettes et un grand miroir. Ce qui est exposé, ce sont les vrais articles, et cela change tous les jours.

const FOND := -4.6
const VITRINE := 0.92                ## place d'un article sur son socle, en mètres
## rayon -> [où est sa plaque, angle, où l'on se tient]
const COINS := {
	"vetements": [Vector3(-5.70, 0, -1.95), 0.22, Vector2(-4.55, -1.55)],
	"compagnons": [Vector3(5.70, 0, -1.95), -0.22, Vector2(4.55, -1.55)],
	"meubles": [Vector3(-3.55, 0, 2.05), 0.45, Vector2(-3.0, 1.15)],
	"speciaux": [Vector3(3.55, 0, 2.05), -0.45, Vector2(3.0, 1.15)],
	"pieces": [Vector3(2.72, 0.52, -1.98), -0.20, Vector2(2.1, -0.15)],
}

var _turn: Array[Node3D] = []        ## ce qui tourne sur son socle
var _dolls: Array[Avatar] = []
var _beasts: Array[Bete] = []
var _lustre: Node3D
var _t := 0.0
var _mood := 3.0


func mood() -> Dictionary:
	return {"ciel": Color("#fff0e2"), "sol": Color("#e2c6d2"), "bord": Color("#ffe9c0"), "soleil": Color("#fff0d8"), "force": 0.86, "fond": Color("#3a2f66"), "dir": Vector3(-0.08, 0.80, 0.60)}


static func of_day(day := -1) -> Dictionary:
	## Ce qu'Opaline a sorti aujourd'hui : le même choix pour tout le monde.
	var r := RandomNumberGenerator.new()
	r.seed = (Clock.today() if day < 0 else day) * 7919 + 17
	var pick := func(list: Array, n: int) -> Array:
		var l: Array = list.map(func(a: Dictionary) -> Array: return [r.randf(), a.id])
		l.sort()
		return l.slice(0, n).map(func(x: Array) -> String: return x[1])
	var beasts: Array = pick.call(Galerie.shelf("compagnons", "legendaire"), 1)
	beasts.append_array(pick.call(Galerie.shelf("compagnons").filter(func(a: Dictionary) -> bool: return a.id not in beasts), 2))
	var gems: Array = pick.call(Galerie.shelf("speciaux").filter(func(a: Dictionary) -> bool: return a.has("objet")), 2)
	gems.append_array(pick.call(Galerie.shelf("speciaux").filter(func(a: Dictionary) -> bool: return a.has("tenue")), 1))
	return {"tenues": pick.call(Galerie.shelf("vetements", "legendaire"), 2), "betes": beasts, "meubles": pick.call(Galerie.shelf("meubles"), 3), "speciaux": gems}


func _place() -> void:
	var w := SallesWalk.new()
	walk = w
	w.origin = Vector2(ORIGIN.x, ORIGIN.z)
	w.salles = [Rect2(-6.3, -4.2, 12.6, 8.2)]
	view = [6.0, 0.33]
	rx = 6.3
	rz = 4.2
	haut = 5.0
	front = 4.0
	door = _w(Vector2(0, 3.0))
	dome({"zenith": Color("#2b2458"), "horizon": Color("#54408e"), "lueur": Color(1.0, 0.70, 0.86, 0.25), "nuage_clair": Color("#f7c6dc"), "nuage_ombre": Color("#8a6fb8"),
		"soleil_dir": Vector3(-0.42, -0.2, -0.60).normalized(), "lune_dir": Vector3(0.35, 0.62, -0.70).normalized(), "etoiles": 1.0, "couverture": 0.30})
	_piece("salle", Vector3.ZERO)
	Alentours.round_field(self, "galerie", Vector4(6.35, 4.3, 4.05, 1.0))
	for x: float in [-4.32, 0.0, 4.32]:
		var half := 1.72 if x == 0.0 else 1.50
		_piece("rideau_g", Vector3(x - half - 0.16, 0, FOND + 0.36))
		_piece("rideau_d", Vector3(x + half + 0.16, 0, FOND + 0.36))
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	for x: float in [-6.35, -2.25, 2.25, 6.35]:
		walk.add_circle(P.x + x, P.y + FOND + 0.22, 0.26)
	_lustre = _piece("lustre", Vector3(0, 2.62, -1.1), 0.0, {}, false)
	_lustre.scale = Vector3.ONE * 0.92
	_piece("tapis", Vector3(0, 0.004, 2.35), 0.0, {}, false)
	# Opaline
	_piece("comptoir", Vector3(0, 0, -2.35)).scale.y = 0.80
	walk.add_box(P.x, P.y - 2.55, 1.80, 0.50, 0.0)
	var step := MeshInstance3D.new()     # une marche derrière le comptoir : on voit bien son visage
	step.mesh = LieuParcours.shape(Vector3(0.95, 0.19, 0.42), Color("#7A55B8"), 0.03)
	step.material_override = neon()
	step.position = Vector3(0, 0.19, -3.40)
	add_child(step)
	host("opaline", Vector3(0, 0.38, -3.38), 0.0)
	var i := Interactable.make("hote", ORIGIN + Vector3(0, 0.85, -3.3), 2.75, "Parler à %s" % Db.hotes.opaline.nom, "parler", {"who": "opaline"}, 3)
	i.stand = _w(Vector2(0, -1.45))
	inter.add(i)
	var day := of_day()
	_clothes(day.tenues)
	_creatures(day.betes)
	_island(day.meubles, -1.0)
	_island(day.speciaux, 1.0)
	# le coffre aux piécettes, et le miroir en face
	_piece("coffre_pieces", Vector3(2.62, 0, -1.45), -0.30)
	walk.add_box(P.x + 2.62, P.y - 1.45, 0.78, 0.46, -0.30)
	var glint := Eclat.make("etincelles", 0.62, Color("#ffe08a"), Color.WHITE, 9)
	glint.position = Vector3(2.62, 0.72, -1.45)
	add_child(glint)
	_piece("miroir", Vector3(-2.38, 0, -3.55), 0.12)
	walk.add_box(P.x - 2.38, P.y - 3.55, 0.56, 0.24, 0.12)
	var m := Interactable.make("miroir", ORIGIN + Vector3(-2.38, 0.95, -3.35), 1.75, "Se regarder", "miroir", {}, 2)
	m.stand = _w(Vector2(-2.38, -2.15))
	inter.add(m)
	for s: float in [-1.0, 1.0]:
		_piece("fauteuil", Vector3(2.35 * s, 0, 3.05), -s * 0.75)
		walk.add_circle(P.x + 2.35 * s, P.y + 3.05, 0.52)
	for k: String in COINS:
		_plate(k)
	# la lumière : le lustre, les alcôves et les appliques
	for q: Array in [["lustre", Vector3(0, 2.5, -0.6), "#ffd9a0", 0.85, 7.5], ["tenues", Vector3(-4.32, 2.1, -2.4), "#ffc2d4", 0.70, 4.0], ["betes", Vector3(4.32, 2.1, -2.4), "#c4e0ff", 0.70, 4.0],
			["opaline", Vector3(0, 2.3, -2.4), "#e2c8ff", 0.42, 3.4], ["gauche", Vector3(-5.9, 1.9, 1.1), "#ffd39a", 0.80, 4.6], ["droite", Vector3(5.9, 1.9, 1.1), "#ffd39a", 0.80, 4.6]]:
		lights.put("g_" + String(q[0]), ORIGIN + q[1], Color(q[2]), q[3], q[4], 1.0)
	_way_out(Vector3(0, 0, 3.72))


func _piece(n: String, at: Vector3, a := 0.0, tints := {}, shade := true) -> MeshInstance3D:
	return show_mesh("galerie_salle", n, at, a, {"teinte_a": Color("#C73E6B"), "teinte_b": Color("#FFF3EC"), "teinte_c": Color("#7A55B8")}.merged(tints, true), shade)


func _plate(k: String) -> void:
	## La petite plaque dorée d'un rayon : son icône et son nom. On touche, on regarde tout ce qu'il y a.
	var c: Array = COINS[k]
	var r: Array = Galerie.data().rayons.filter(func(x: Array) -> bool: return x[0] == k)[0]
	var p := _piece("plaque", c[0], c[1])
	p.scale = Vector3.ONE * 1.22
	if c[0].y == 0.0:
		walk.add_circle(ORIGIN.x + c[0].x, ORIGIN.z + c[0].z, 0.17)
	else:                                # celle des pièces dépasse derrière le coffre, à hauteur d'épaules
		walk.add_box(ORIGIN.x + c[0].x, ORIGIN.z + c[0].z, 0.70, 0.18, c[1])
	var l := Label3D.new()
	l.text = "Objets\nspéciaux" if k == "speciaux" else r[1]
	l.font = Style.F_FORT
	l.font_size = 72
	l.line_spacing = -26.0
	l.pixel_size = minf(0.0026, 0.60 / Style.F_FORT.get_multiline_string_size(Langue.t(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x) * (0.72 if k == "speciaux" else 1.0)
	l.outline_size = 0
	l.shaded = false
	l.modulate = Color("#fff3d0")
	l.position = Vector3(0.09, 0.89, 0.034)
	p.add_child(l)
	var s := Sprite3D.new()
	s.texture = Style.icon(r[2])
	s.pixel_size = 0.18 / s.texture.get_width()
	s.shaded = false
	s.modulate = Color("#ffe08a")
	s.position = Vector3(-0.31, 0.89, 0.034)
	p.add_child(s)
	var i := Interactable.make("rayon", ORIGIN + c[0] + Vector3(0, 0.75, 0), 1.7, "Voir : %s" % r[1].to_lower(), r[2], {"rayon": k}, 2)
	i.stand = _w(c[2])
	inter.add(i)


func _clothes(list: Array) -> void:
	## Deux mannequins de porcelaine, en tenue légendaire.
	_piece("estrade", Vector3(-4.32, 0, -3.25))
	walk.add_box(ORIGIN.x - 4.32, ORIGIN.z - 3.25, 1.30, 0.72, 0.0)
	for k in list.size():
		var a := Avatar.new()
		a.position = Vector3(-4.32 + (-0.62 if k == 0 else 0.62), 0.17, -3.30)
		a.rotation.y = 0.20 if k == 0 else -0.10
		add_child(a)
		a.apply_look(Etalage.outfit(list[k]))
		a.porcelain()
		a.play_loop("idle", 0.0)
		_dolls.append(a)


func _creatures(list: Array) -> void:
	## Trois petits, sur leurs coussins. Le légendaire au milieu.
	_piece("estrade", Vector3(4.32, 0, -3.25))
	walk.add_box(ORIGIN.x + 4.32, ORIGIN.z - 3.25, 1.30, 0.72, 0.0)
	for k in list.size():
		var kind: String = Galerie.fiche(list[k]).bete
		var x: float = [0.0, -0.80, 0.80][k]
		var c := MeshInstance3D.new()
		c.mesh = LieuParcours.shape(Vector3(0.31, 0.06, 0.26), [Color("#C73E6B"), Color("#7A55B8"), Color("#3FA9C8")][k], 0.05)
		c.material_override = neon()
		c.position = Vector3(4.32 + x, 0.23, -3.25 + (0.0 if k == 0 else 0.12))
		add_child(c)
		var f: Dictionary = Db.betes.especes[kind]
		var b := Bete.make(kind, Compagnons.colors_of({"p": f.robe[0], "v": f.robe[1], "c": f.robe[2]}), 1.0)
		b.position = c.position + Vector3(0, 0.05, 0)
		b.rotation.y = -x * 0.35
		b.shine()
		add_child(b)
		_beasts.append(b)


func _island(list: Array, side: float) -> void:
	## Trois socles qui tournent, leur anneau de la couleur de la rareté.
	var spots := [Vector3(5.35 * side, 0, 0.05), Vector3(4.45 * side, 0, 1.15), Vector3(5.45 * side, 0, 2.25)]
	for k in list.size():
		var at: Vector3 = spots[k]
		var a := Galerie.fiche(list[k])
		_piece("socle", at)
		_piece("anneau", at + Vector3(0, 0.605, 0), 0.0, {"teinte_a": Color(Galerie.rarity(a.id)[1])}, false)
		walk.add_circle(ORIGIN.x + at.x, ORIGIN.z + at.z, 0.60)
		var n := Node3D.new()
		n.position = at + Vector3(0, 0.62, 0)
		add_child(n)
		n.add_child(Etalage.piece(a, VITRINE))
		_turn.append(n)


func _way_out(at: Vector3) -> void:
	var s := Sprite3D.new()
	s.texture = Style.icon("porte")
	s.pixel_size = 0.0048
	s.modulate = Color("#ffe08a")
	s.shaded = false
	s.axis = Vector3.AXIS_Y
	s.position = at + Vector3(0, 0.040, 0)
	add_child(s)
	var i := Interactable.make("sortie", ORIGIN + at + Vector3(0, 0.6, 0), 1.25, "Sortir", "porte", {"vers": ""}, 1)
	i.stand = _w(Vector2(0, at.z - 0.6))
	inter.add(i)


func _process(delta: float) -> void:
	_t += delta
	for n in _turn:
		n.rotation.y += delta * 0.55
	if _lustre:
		_lustre.rotation.y = sin(_t * 0.25) * 0.4
	for k in _dolls.size():
		_dolls[k].rotation.y = (0.20 if k == 0 else -0.10) + sin(_t * 0.32 + k * 2.0) * 0.42
	_mood -= delta
	if _mood <= 0.0 and not _beasts.is_empty():
		_mood = randf_range(1.8, 4.0)
		var b: Bete = _beasts.pick_random()
		b.pose = [Bete.Pose.DEBOUT, Bete.Pose.ASSIS, Bete.Pose.COUCHE, Bete.Pose.DEBOUT].pick_random()
		if b.pose == Bete.Pose.DEBOUT and randf() < 0.5:
			b.hop(2)
	if viewer == null:
		return
	var p := viewer.global_position
	for h: HabitantRig in hosts.values():
		if h.global_position.distance_to(p) < 5.2:
			h.look_toward(p + Vector3(0, 0.85, 0))
		else:
			h.look_forward()
	for b in _beasts:
		if b.global_position.distance_to(p) < 2.6:
			b.look_at_point(p + Vector3(0, 0.8, 0))
		else:
			b.look_away()
