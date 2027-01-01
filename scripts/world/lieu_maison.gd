class_name LieuMaison
extends LieuDefi
## L'intérieur d'une maison de jeux de Belle-Étoile. Tout vient des données (data/maisons.json, écrit avec les modèles par tools/art/maisons.py) :
## les murs, le décor, les obstacles, l'accueil, les prix, les lumières et le public. Le jeu, lui, apporte ses propres objets.

static var _book := {}

var info := {}                       ## la fiche de la salle
var parts := {}                      ## nom -> MeshInstance3D du décor fixe
var shown: Array[MeshInstance3D] = []      ## les pièces d'exposition, rangées pendant une partie
var _turning := []                   ## [nœud, tours par seconde]
var _t := 0.0


static func book() -> Dictionary:
	if _book.is_empty():
		_book = Db.read_json("res://data/maisons.json")
	return _book


static func open(where: String) -> LieuSpecial:
	return LieuPatinoire.new() if where == "patinoire" else LieuMaison.new() as LieuSpecial


func mood() -> Dictionary:
	var m: Dictionary = info.humeur
	var d: Array = m.get("dir", [-0.34, 0.84, 0.42])
	return {"ciel": Color(m.ciel), "sol": Color(m.sol), "bord": Color(m.bord), "soleil": Color(m.soleil), "force": float(m.force), "fond": Color(m.fond), "dir": Vector3(d[0], d[1], d[2])}


func _place() -> void:
	info = book()[lieu]
	var d: Array = info.dim
	view = info.vue
	rx = d[0]
	rz = d[1]
	haut = d[2]
	front = d[3]
	var P := Vector2(ORIGIN.x, ORIGIN.z)
	walk.origin = P
	walk.rx = rx
	walk.rz = rz
	walk.front = front
	walk.square = not info.has("anneau")
	door = P + Vector2(info.porte[0], info.porte[1])
	var file := "maison_" + lieu
	var tints_ := Maisons.tints(lieu)
	for f: Array in info.fixes:
		parts[f[0]] = show_mesh(file, f[0], Vector3.ZERO, 0.0, tints_, f[1])
	for a: Array in info.get("aussi", []):
		# un meuble pris dans un autre modèle, avec ses propres couleurs
		show_mesh(a[0].get_slice("/", 0), a[0].get_slice("/", 1), Vector3(a[1], a[2], a[3]), deg_to_rad(a[4]), {"teinte_a": Color(a[5]), "teinte_b": Color(a[6]), "teinte_c": Color(a[7])} if a.size() > 7 else {})
	for b: Array in info.get("boites", []):
		walk.add_box(P.x + b[0], P.y + b[1], b[2], b[3], deg_to_rad(b[4]) if b.size() > 4 else 0.0)
	for c: Array in info.get("ronds", []):
		walk.add_circle(P.x + c[0], P.y + c[1], c[2])
	if info.has("anneau"):
		# une salle ronde, ouverte du côté de la caméra : [rayon, épaisseur, demi-angle de l'ouverture]
		var a: Array = info.anneau
		for k in 84:
			var w := TAU * k / 84.0
			if absf(wrapf(w, -PI, PI)) > float(a[2]):
				walk.add_circle(P.x + sin(w) * a[0], P.y + cos(w) * a[0], a[1])
	if info.has("ciel"):
		var sky := {"soleil_dir": Vector3(-0.42, 0.55, -0.60).normalized(), "lune_dir": Vector3(0, -1, 0), "etoiles": 0.0}
		for k: String in info.ciel:
			sky[k] = Color(info.ciel[k]) if info.ciel[k] is String else info.ciel[k]
		dome(sky)
	for t: Array in info.get("tourne", []):
		var n := show_mesh(file, t[0], Vector3(t[1], t[2], t[3]), 0.0, tints_, false)
		parts[t[0]] = n
		_turning.append([n, float(t[4])])
	if info.has("comptoir"):
		var c: Array = info.comptoir
		counter(Vector3(c[0], 0, c[1]), deg_to_rad(c[2]), tints_, Maisons.host(lieu))
	if info.has("etagere") and Maisons.INFO[lieu].has("prix"):
		var c: Array = info.etagere
		prizes(Vector3(c[0], 0, c[1]), deg_to_rad(c[2]), {"teinte_a": tints_.teinte_c, "teinte_b": tints_.teinte_b, "teinte_c": tints_.teinte_a})
	way_out(Vector3(info.sortie[0], 0, info.sortie[1]))
	if info.has("ascenseur"):
		_lift(Vector2(info.ascenseur[0], info.ascenseur[1]), tints_)
	if info.has("monument"):
		_site()
	if info.has("public"):
		crowd(info.public, Vector3.ZERO, lieu.hash())
	for e: Array in info.get("expo", []):
		# ce que l'on voit quand personne ne joue : [pièce, x, y, z, degrés, teinte] (voir stock)
		shown.append(prop(e[0], Vector3(e[1], e[2], e[3]), deg_to_rad(e[4]) if e.size() > 4 else 0.0, {"teinte_a": Color(e[5])} if e.size() > 5 else {}))
	for k in info.get("lumieres", []).size():
		var l: Array = info.lumieres[k]
		lights.put("lampe%d" % k, ORIGIN + Vector3(l[0], l[1], l[2]), Color(l[3]), l[4], l[5])


func _lift(p: Vector2, tints_: Dictionary) -> void:
	## La porte dorée de l'ascenseur, au fond du hall.
	for s: float in [1.0, -1.0]:
		var leaf := show_mesh("maison_" + lieu, "porte_or", Vector3(p.x, 0, p.y), 0.0, tints_)
		leaf.scale.x = s
	var i := Interactable.make("ascenseur", ORIGIN + Vector3(p.x, 1.1, p.y + 0.5), 2.0, "L'ascenseur", "fleche_h", {}, 2)
	i.stand = to_world(p + Vector2(0, 1.15))
	inter.add(i)
	lights.put("ascenseur", ORIGIN + Vector3(p.x, 2.9, p.y + 1.1), Color("#ffe3a8"), 1.1, 4.5)


func arrival(from: String) -> Array:
	## De retour d'un appartement, on sort de l'ascenseur.
	if from == Appart.LIEU and info.has("ascenseur"):
		return [to_world(Vector2(info.ascenseur[0], info.ascenseur[1]) + Vector2(0, 1.3)), Vector2(0, 1)]
	return super(from)


func _site() -> void:
	## Le monument de la ville, pièce par pièce, et de quoi en apporter : devant le monument, aux deux tas, et à la plaque.
	var c := Vector3(info.monument[0], 0, info.monument[1])
	for q: String in Monument.QUELS:
		for k in 5:
			var n := prop("%s_%d" % [q, k], c)
			n.visible = false
			parts["%s_%d" % [q, k]] = n
	parts["echafaudage"] = prop("echafaudage", c + Vector3(-1.9, 0, 1.9), deg_to_rad(38.0))
	for x: Array in [[Vector2(c.x, c.z + 3.3), 1.4, "Apporter des matériaux", "marteau"], [Vector2(info.tas[0][0], info.tas[0][1] - 0.5), 1.3, "Apporter des bûches", "main"], [Vector2(info.tas[1][0], info.tas[1][1] - 0.4), 1.3, "Apporter des cailloux", "main"], [Vector2(info.plaque[0], info.plaque[1]), 1.3, "Lire la plaque", "lire"]]:
		var p: Vector2 = x[0]
		var i := Interactable.make("chantier_ville", ORIGIN + Vector3(p.x, 0.9, p.y), x[1], x[2], x[3], {}, 1)
		i.stand = to_world(p)
		inter.add(i)


func monument(quel: String, stage: int, busy: bool) -> void:
	## Ce qui est construit : 0, le tracé au sol ; puis une pièce de plus à chaque étape ; 4, c'est fini.
	for q: String in Monument.QUELS:
		for k in 5:
			(parts["%s_%d" % [q, k]] as Node3D).visible = q == quel and (k == 0 and stage == 0 or k > 0 and k <= stage)
	(parts["echafaudage"] as Node3D).visible = busy


func prop(n: String, at := Vector3.ZERO, yaw := 0.0, tints_ := {}, shade := true) -> MeshInstance3D:
	## Une pièce du modèle de cette maison, pour le jeu qui s'y joue ; « fichier/pièce » la prend ailleurs.
	var own := not n.contains("/")
	return show_mesh("maison_" + lieu if own else n.get_slice("/", 0), n if own else n.get_slice("/", 1), at, yaw, Maisons.tints(lieu).merged(tints_, true), shade)


func stock(on: bool) -> void:
	## Range les pièces d'exposition pendant une partie, puis les remet.
	for m in shown:
		m.visible = on


func to_world(p: Vector2) -> Vector2:
	return p + Vector2(ORIGIN.x, ORIGIN.z)


func to_room(p: Vector2) -> Vector2:
	return p - Vector2(ORIGIN.x, ORIGIN.z)


func _process(delta: float) -> void:
	_t += delta
	cheer(delta)
	for t: Array in _turning:
		(t[0] as Node3D).rotate_y(t[1] * TAU * delta)
