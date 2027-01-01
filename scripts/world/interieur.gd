class_name Interieur
extends Node3D
## Une pièce ronde : murs, sol, ouvertures, aménagement et objets posés.
## La même classe sert à la maison du joueur (modifiable) et à tous les lieux publics (décrits par des données).

const ORIGIN := Vector3(600, 0, 0)
const OPEN := 48.0                   ## l'avant est ouvert pour la caméra, de part et d'autre de cet angle

var lieu := ""                       ## « maison:salon », « boutique »…
var plan := {}
var editable := false
var walk := RoomWalk.new()
var inter := Interactions.new()
var lights: Lumieres
var poses: Poses
var rx := 2.75
var rz := 2.53
var haut := 2.70
var front := 1.95                    ## bord avant du plancher
var door := Vector2.ZERO             ## où l'on arrive, dans le monde
var wall_free: Array = []            ## ouvertures des murs : [point du mur, demi-largeur]
var viewer: Node3D
var moved: Array = []                ## meubles poussés à cause de travaux

var _wall_mat: ShaderMaterial
var _floor_mat: ShaderMaterial
var _windows: Array[ShaderMaterial] = []
var _base: OmniLight3D


func build(where: String, who: Node3D) -> void:
	lieu = where
	viewer = who
	position = ORIGIN
	plan = Plans.of(where)
	editable = plan.get("libre", false)
	var t: Dictionary = Db.props.pieces[plan.taille]
	rx = t.rx
	rz = t.rz
	haut = t.h
	front = rz * 0.77
	walk.origin = Vector2(ORIGIN.x, ORIGIN.z)
	walk.rx = rx - 0.30
	walk.rz = rz - 0.31
	walk.front = front - 0.17
	lights = Lumieres.new()
	lights.count = 6
	lights.viewer = who
	add_child(lights)
	_shell()
	_openings()
	_props()
	_back()
	_base = OmniLight3D.new()
	_base.position = Vector3(0, haut - 0.4, 0.3)
	_base.light_color = Color("#ffdcae")
	_base.omni_range = maxf(rx, rz) * 1.7
	_base.omni_attenuation = 0.9
	add_child(_base)
	poses = Poses.new()
	add_child(poses)
	poses.position = -ORIGIN             # les objets posés sont placés en coordonnées du monde
	poses.setup(walk, inter, lights, self)
	poses.viewer = who
	poses.decor = lieu == Appart.LIEU and not editable      # chez un autre, on s'assoit et l'on regarde
	_exit()
	poses.load_store(_store())
	if editable and (Jeu.visite.is_empty() or lieu == Appart.LIEU):
		_tidy()
	walk.build_grid()


func _tidy() -> void:
	## Après des travaux, une porte peut s'ouvrir derrière un meuble : on le pousse un peu, sinon il va à la réserve.
	moved.clear()
	for id in poses.store.keys():
		if not poses.store.has(id) or poses.store[id].get("s", "") != "":
			continue
		var o: Dictionary = poses.store[id]
		if not Db.items.has(o.i) or poses.check(o.i, o.x, o.z, o.r, id, float(o.get("h", 0.0))) == "":
			continue
		var riders := poses.passengers(id)
		var from := Vector2(o.x, o.z)
		var to := _free_place(o, id)
		moved.append(o.i)
		if to.is_empty():
			for k in riders + [id]:
				var item: String = poses.store[k].i
				poses.take_away(k)
				poses.store.erase(k)
				Jeu.state.reserve[item] = Jeu.stored(item) + 1
			continue
		poses.take_away(id)
		o.merge(to, true)
		poses.put(id)
		for k in riders:
			poses.take_away(k)
			poses.store[k].x += to.x - from.x
			poses.store[k].z += to.z - from.y
			poses.put(k)


func _free_place(o: Dictionary, id: String) -> Dictionary:
	## Place libre la plus proche pour un objet, sans changer son orientation.
	var c := Vector2(o.x, o.z)
	if Db.items[o.i].lieu == "mur":
		var a := wall_angle(c)
		for k in range(1, 60):
			for s: float in [1.0, -1.0]:
				var t := wall_at(a + s * k * 3.0)
				var w := snap_wall(Vector2(t.origin.x, t.origin.z))
				if poses.check(o.i, w.x, w.z, w.r, id, float(o.get("h", 0.0))) == "":
					return w
		return {}
	for r in range(1, 26):
		for k in 24:
			var p := c + Vector2.from_angle(k * TAU / 24.0) * r * 0.125
			if poses.check(o.i, p.x, p.y, o.r, id) == "":
				return {"x": snappedf(p.x, 0.01), "z": snappedf(p.y, 0.01)}
	return {}


func sheet() -> Dictionary:
	## La fiche de la pièce : papier, sol, dessin, meubles. La maison appartient à l'île ; l'appartement, à celui qui l'habite.
	return Appart.sheet() if lieu == Appart.LIEU else Jeu.monde.maison.pieces[piece()]


func numbers() -> Dictionary:
	## Ce qui donne leur numéro aux meubles que l'on pose ici.
	return Appart.store() if lieu == Appart.LIEU else Jeu.monde


func _store() -> Dictionary:
	if editable or lieu == Appart.LIEU:
		return sheet().poses
	var d := {}
	for k in plan.get("meubles", []).size():
		var m: Array = plan.meubles[k]
		var r := {"i": m[0], "x": m[1], "z": m[2], "r": m[3]}
		if m.size() > 4:
			r["v"] = int(m[4])
		if m.size() > 5:
			r["h"] = m[5]
		d["f%d" % k] = r
	return d


func piece() -> String:
	## Nom de la pièce de la maison (« salon », « cuisine »…).
	return lieu.get_slice(":", 1) if lieu.contains(":") else ""


# --- murs et sol ----------------------------------------------------------------------------------------

static func wall_params(i: int) -> Dictionary:
	var p: Dictionary = Db.papiers.papiers[clampi(i, 0, Db.papiers.papiers.size() - 1)]
	return {"plancher": false, "genre": int(p.genre), "lambris": float(p.lambris), "couleur_a": Color(p.a), "couleur_b": Color(p.b), "motif": Color(p.m)}


static func floor_params(i: int) -> Dictionary:
	var p: Dictionary = Db.papiers.sols[clampi(i, 0, Db.papiers.sols.size() - 1)]
	return {"plancher": true, "genre": int(p.genre), "bois_a": Color(p.a), "bois_b": Color(p.b)}


func _shader(params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/interieur.gdshader")
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _shell() -> void:
	var look := look_of()
	_wall_mat = _shader(wall_params(look[0]))
	_floor_mat = _shader(floor_params(look[1]))
	var mi := MeshInstance3D.new()
	mi.name = "Piece"
	mi.mesh = Modeles.mesh("pieces", "piece_" + String(plan.taille))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # l'ombre des poutres dessinait des traits noirs sur le sol
	var frame := Modeles.objet()
	show_drawing(drawing())
	for i in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(i)
		var n := sm.resource_name if sm else ""
		mi.set_surface_override_material(i, _wall_mat if n == "mur" else (_floor_mat if n == "plancher" else frame))
	add_child(mi)


func look_of() -> Array:
	## [papier peint, revêtement de sol]
	if editable or lieu == Appart.LIEU:
		var p := sheet()
		return [int(p.papier), int(p.sol)]
	return [int(plan.get("papier", 0)), int(plan.get("sol", 0))]


func drawing() -> String:
	## Dessin du joueur répété sur les murs de cette pièce, « » s'il n'y en a pas.
	return Motifs.clean(sheet().get("dessin", "")) if editable else ""


func show_drawing(code: String) -> void:
	var on := code != "" and (not Jeu.guest() or Motifs.shown() or lieu == Appart.LIEU)
	_wall_mat.set_shader_parameter("dessin_on", 1.0 if on else 0.0)
	if on:
		_wall_mat.set_shader_parameter("dessin", Motifs.texture(code))


func show_look(wall: int, ground: int) -> void:
	## Change le décor immédiatement (essai ou achat).
	for pair in [[_wall_mat, wall_params(wall)], [_floor_mat, floor_params(ground)]]:
		for k in pair[1]:
			pair[0].set_shader_parameter(k, pair[1][k])


func _back() -> void:
	## Derrière la pièce : le ciel, et tout autour un petit bout de pays à l'image du lieu (voir Alentours).
	# une grande boîte tout autour : le dessin est calculé à l'écran, aucun bord ne se voit, où que la caméra regarde
	var back := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(120, 120, 120)
	back.mesh = q
	var bm := ShaderMaterial.new()
	bm.shader = preload("res://shaders/fond.gdshader")
	bm.render_priority = -10
	back.material_override = bm
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(back)
	Alentours.round_room(self, bm)


# --- murs : repères -------------------------------------------------------------------------------------

func wall_at(deg: float, off := 0.10) -> Transform3D:
	## Point du mur à un angle donné (0 = devant, 90 = à droite, 180 = au fond), tourné vers la pièce.
	var q := deg_to_rad(deg)
	var p := Vector3(sin(q) * (rx - off), 0, cos(q) * (rz - off))
	return Transform3D(Basis(Vector3.UP, atan2(-p.x / (rx * rx), -p.z / (rz * rz))), p)


func wall_angle(p: Vector2) -> float:
	## Angle du mur le plus proche d'un point de la pièce, en degrés de 0 à 360.
	return fposmod(rad_to_deg(atan2(p.x / rx, p.y / rz)), 360.0)


func snap_wall(p: Vector2, off := 0.10) -> Dictionary:
	## Accroche un point au mur : position et angle.
	var a := clampf(wall_angle(p), OPEN, 360.0 - OPEN)
	var t := wall_at(a, off)
	return {"x": t.origin.x, "z": t.origin.z, "r": rad_to_deg(t.basis.get_euler().y)}


func on_wall(p: Vector2) -> bool:
	var a := wall_angle(p)
	return absf(Vector2(p.x / (rx - 0.10), p.y / (rz - 0.10)).length() - 1.0) < 0.05 and a > OPEN - 1.0 and a < 361.0 - OPEN


func wall_top() -> float:
	return haut - 0.12


func contains(p: Vector2) -> bool:
	## Vrai si ce point (dans le repère de la pièce) est à l'intérieur des murs.
	return p.y <= front - 0.02 and Vector2(p.x / (rx - 0.05), p.y / (rz - 0.05)).length() <= 1.0


func _w(p: Vector2) -> Vector2:
	return p + Vector2(ORIGIN.x, ORIGIN.z)


# --- ouvertures et aménagement --------------------------------------------------------------------------

func _tints() -> Dictionary:
	var t: Array = plan.get("teintes", ["#e58a72", "#c79a6b", "#ffe3a0"])
	return {"teinte_a": Color(t[0]), "teinte_b": Color(t[1]), "teinte_c": Color(t[2])}


func _put(prop: String, tr: Transform3D, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = prop
	var fiche: Dictionary = Db.props.objets.get(prop, {})
	if fiche.has("glb"):
		# une pièce de la gare des nuages : du coton qui respire, et le reste qui brille un peu
		mi.mesh = Modeles.mesh(fiche.glb, fiche.piece)
		for k in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(k)
			mi.set_surface_override_material(k, cotton() if sm and sm.resource_name == "nuage" else Modeles.objet({"lueur_jour": 0.62, "lueur_force": 0.95}))
	else:
		mi.mesh = Modeles.mesh("props", prop)
		mi.material_override = mat
	mi.transform = tr
	add_child(mi)
	return mi


static func cotton() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/nuage.gdshader")
	m.set_shader_parameter("souffle", 0.012)
	return m


var gates: Array = []                ## portails où l'on entre simplement en marchant : [repère du portail, où il mène]

func _gate() -> void:
	## Le portail de nuages : une arche de coton, une nappe de lumière, et l'on passe à travers.
	var g: Array = plan.get("portail", [])
	if g.is_empty():
		return
	var tr := Transform3D(Basis(Vector3.UP, deg_to_rad(g[2])), Vector3(g[0], 0, g[1]))
	open_gate(tr, g[3], g[4])


func _galleries() -> void:
	## Les grandes portes du musée : [x, z, angle, où elle mène, ce qu'elle annonce, image, couleur, lueur].
	for g: Array in plan.get("galeries", []):
		var tr := Transform3D(Basis(Vector3.UP, deg_to_rad(g[2])), Vector3(g[0], 0, g[1]))
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh("musee", "porte_galerie")
		mi.material_override = LieuSpecial.neon({"teinte_a": Color(g[6]), "teinte_c": Color(g[7])})
		mi.transform = tr
		add_child(mi)
		var s := Sprite3D.new()
		s.texture = Style.icon(g[5])
		s.pixel_size = 0.0036
		s.modulate = Color("#fff4dd")
		s.shaded = false
		s.position = Vector3(0, 3.06, 0.22)
		mi.add_child(s)
		for k: float in [-1.0, 0.0, 1.0]:
			var c := tr * Vector3(1.0 * k, 0, -0.1)
			walk.add_circle(ORIGIN.x + c.x, ORIGIN.z + c.z, 0.42)
		var out := tr * Vector3(0, 0, 1.25)
		var it := Interactable.make("passage", ORIGIN + tr * Vector3(0, 0.9, 0.35), 1.6, g[4], g[5], {"vers": g[3]}, 2)
		it.stand = _w(Vector2(out.x, out.z))
		inter.add(it)


func open_gate(tr: Transform3D, to: String, text: String) -> void:
	var mi := _put("portail_ciel", tr, null)
	mi.add_child(QuaiCiel.veil_of_clouds())
	for s: float in [-1.0, 1.0]:
		var c := tr * Vector3(1.62 * s, 0, 0)
		walk.add_circle(ORIGIN.x + c.x, ORIGIN.z + c.z, 0.44)
	var out := tr * Vector3(0, 0, 1.35)
	var it := Interactable.make("passage", ORIGIN + tr * Vector3(0, 0.9, 0.3), 1.55, text, "etoile", {"vers": to}, 1)
	it.stand = _w(Vector2(out.x, out.z))
	inter.add(it)
	lights.put("portail", ORIGIN + tr * Vector3(0, 1.5, 0.5), Color("#ffe3f0"), 1.25, 5.5, 0.25)
	gates.append([tr, to])


func gate_at(p: Vector3) -> String:
	## Quelqu'un est-il en train de traverser une nappe de lumière ? Rend l'endroit où elle mène.
	for g: Array in gates:
		var q: Vector3 = (g[0] as Transform3D).affine_inverse() * (p - ORIGIN)
		if absf(q.x) < 1.02 and q.z < 0.32 and q.z > -0.55:
			return g[1]
	return ""


func _openings() -> void:
	for f in plan.get("fenetres", []):
		var t := wall_at(f[0], 0.12)
		t.origin.y = haut * 0.58
		var m := Modeles.objet(_tints())
		m.set_shader_parameter("teinte_a", Color(plan.get("rideaux", "#f4a7a0")))
		m.set_shader_parameter("teinte_c", Color(plan.get("rideaux", "#f4a7a0")))
		m.set_shader_parameter("lueur_jour", 1.0)
		_windows.append(m)
		_put("fenetre%d" % int(f[1]), t, m)
		wall_free.append([Vector2(t.origin.x, t.origin.z), 0.72 if int(f[1]) != 2 else 1.10])
	for d in plan.get("portes", []):
		var kind: String = d[2] if d.size() > 2 else "porte_int"
		var t := wall_at(d[0], 0.12 if kind == "porte_int" else 0.05)
		_put(kind, t, Modeles.objet(_tints()))
		var deep := 0.72 if kind == "porte_int" else 1.25
		var stand := t * Vector3(0, 0, deep)
		var it := Interactable.make("passage", ORIGIN + t * Vector3(0, 0.9, 0.25), 1.35, Plans.label(d[1]), {"escalier_haut": "monter", "escalier_bas": "descendre"}.get(kind, "porte"), {"vers": d[1]}, 1)
		it.stand = _w(Vector2(stand.x, stand.z))
		inter.add(it)
		if kind != "porte_int":
			var c := t * Vector3(0, 0, 0.42 if kind == "escalier_haut" else 0.60)
			walk.add_box(ORIGIN.x + c.x, ORIGIN.z + c.z, 0.54, 0.40 if kind == "escalier_haut" else 0.55, t.basis.get_euler().y)
		wall_free.append([Vector2(t.origin.x, t.origin.z), 0.62])
	for m in plan.get("murs", []):
		var t := wall_at(m[1], 0.10)
		t.origin.y = float(m[2])
		_put(m[0], t, Modeles.objet(_tints()))
		wall_free.append([Vector2(t.origin.x, t.origin.z), float(Db.props.objets[m[0]].taille[0]) * 0.5])


func _props() -> void:
	_gate()
	_galleries()
	for p in plan.get("props", []):
		var o: Dictionary = Db.props.objets[p[0]]
		var yaw := deg_to_rad(p[3])
		if o.get("suspendu", false):         # accroché très haut, à sa place exacte : personne ne s'y cogne
			_put(p[0], Transform3D(Basis(Vector3.UP, yaw), Vector3(p[1], 0, p[2])), null)
			continue
		var y := haut - 2.35 if o.get("plafond", false) else 0.0
		_put(p[0], Transform3D(Basis(Vector3.UP, yaw), Vector3(p[1], y, p[2])), Modeles.objet(_tints()))
		if o.get("plafond", false):
			continue
		var c := _w(Vector2(p[1], p[2]))
		if o.get("rond", false):
			walk.add_circle(c.x, c.y, o.rayon)
		else:
			var hf: Array = o.get("boite", [float(o.taille[0]) * 0.5, float(o.taille[1]) * 0.5])
			walk.add_box(c.x, c.y, hf[0], hf[1], yaw)
		for s in o.get("assise", []):
			var at := Poses.local2(c, yaw, s[0], s[1])
			inter.add(Interactable.make("assise", Vector3(at.x, 0, at.y), 1.05, "S'asseoir", "assis", {"face": Vector2(sin(yaw), cos(yaw)), "y": float(s[3]), "at": at, "sol": false}, 0))
	for p: Array in plan.get("places", []):      # le garage : un plateau rond par véhicule (voir Garage)
		walk.add_circle(ORIGIN.x + float(p[1]), ORIGIN.z + float(p[2]), float(p[3]) * 0.96)
	for a in plan.get("actions", []):
		var i := Interactable.make(a[0], ORIGIN + Vector3(a[1], 0.6, a[2]), a[3], a[4], a[5], a[6] if a.size() > 6 else {}, 2)
		inter.add(i)


func _exit() -> void:
	var z := front - 0.42
	door = _w(Vector2(0.0, z - 0.12))
	var back: String = plan.get("retour", "")
	inter.add(Interactable.make("sortie", ORIGIN + Vector3(0, 0, z + 0.14), 0.95, "Sortir" if back == "" else String(plan.get("mot", Plans.label(back))), "porte" if back == "" else ("descendre" if plan.has("mot") else "fleche_g"), {"vers": back}, 1)).stand = door
	var mat := MeshInstance3D.new()
	mat.mesh = Modeles.mesh("interieur", "tapis")
	mat.material_override = Modeles.objet({"teinte_a": Color("#e58a72")})
	mat.position = Vector3(0, 0.0, z + 0.06)
	mat.scale = Vector3(0.46, 0.9, 0.24)
	add_child(mat)
	poses.reserved = [[door, 0.42]]
	for i in inter._cells.values():
		for x in i:
			if x.kind == "passage":
				poses.reserved.append([x.stand, 0.45])


func arrival(from: String) -> Array:
	## Où apparaître : devant la porte de la pièce d'où l'on vient, sinon à l'entrée. [position, direction]
	for list in inter._cells.values():
		for x in list:
			if x.kind == "passage" and x.data.vers == from:
				var c := Vector2(ORIGIN.x, ORIGIN.z)
				return [x.stand, (c - x.stand).normalized()]
	return [door, Vector2(0, -1)]


func open_spot() -> Vector2:
	## Endroit dégagé près du centre, face à la caméra (pour s'habiller).
	for r in [0.0, 0.3, 0.6, 0.9, 1.2, 1.6]:
		for k in 8:
			var p := _w(Vector2(-0.15, 0.25) + Vector2.from_angle(k * TAU / 8.0) * r)
			if not walk.blocked(p, 0.30):
				return p
	return door


func apply(night: float, sky: Color) -> void:
	## Les fenêtres montrent la couleur du ciel ; une veilleuse prend le relais le soir.
	for m in _windows:
		m.set_shader_parameter("lueur", sky.lerp(Color("#fff6e0"), 0.25 * (1.0 - night)))
	lights.night = night
	# plus il y a de lampes allumées, plus la veilleuse s'efface
	_base.light_energy = night * maxf(0.25, 0.95 - 0.16 * lights.size()) * (1.0 if editable else 1.25)
	_base.visible = night > 0.03
