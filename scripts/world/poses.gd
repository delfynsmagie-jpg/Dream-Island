class_name Poses
extends Node3D
## Objets posés par le joueur, dehors ou dans une pièce : affichage par lots, obstacles, sièges, lumières et actions.

signal changed

const MAX_OUT := 800
const MAX_ROOM := 120
const ACTIONS := {
	"etabli": ["Fabriquer", "marteau", 2], "reserve": ["Ouvrir la réserve", "coffre", 1], "habits": ["S'habiller", "cintre", 2], "lit": ["Dormir", "lit", 1],
	"musique": ["Écouter", "note", 1], "telescope": ["Observer", "oeil", 1], "pancarte": ["Lire", "lire", 1], "eau": ["Puiser", "goutte", 1], "boire": ["Boire", "goutte", 1], "evenements": ["Lire les événements", "calendrier", 2], "portail": ["Aller à la Piste Étincelle", "roller", 2], "cuisine": ["Cuisiner", "manger", 2], "conserve": ["Transformer", "marteau", 2],
	"lettre": ["Courrier", "lettre", 1], "trampoline": ["Rebondir", "saut", 1], "arcade": ["Jouer", "jeu", 1], "borne_jeu": ["Jouer", "borne", 1], "bouton": ["Appuyer", "bouton", 1], "porte_auto": ["Ouvrir", "porte", 1], "dalle": ["Choisir sa couleur", "palette", -1], "dessin": ["Choisir le dessin", "palette", 1],
	"grande_nuit": ["L'arbre de lumière", "etoile", 1], "livre_or": ["Lire", "livre", 1], "photo": ["Choisir la photo", "cadre", 1],
}

static var _mat: ShaderMaterial
static var _mat_clear: ShaderMaterial                  ## la même, qui sait effacer un meuble collé à l'objectif
static var _pal := {}

var store := {}                      ## objets posés : numéro -> {i, x, z, r, v, h, s, off}
var walk: WalkMap
var inter: Interactions
var lights: Lumieres
var room: Interieur                  ## pièce concernée, ou rien si l'on est dehors
var origin := Vector2.ZERO           ## décalage de la pièce dans le monde
var prefix := "p"                    ## préfixe des lumières, pour ne pas mélanger dehors et dedans
var reserved: Array = []             ## zones à laisser libres (portes) : [centre, rayon]
var lots: Lots
var shadows := true
var _slabs: Array = []               ## dalles magiques posées
var _doors := {}                     ## porte -> où elle en est (0 fermée, 1 ouverte), pour qu'elle bouge au lieu de sauter
var decor := false                   ## décor de fête : on le lit, on s'y assoit, mais on n'y change rien
var viewer: Node3D                   ## le joueur, que les meubles ne doivent pas cacher
var plots: Potager = null            ## le potager, prévenu quand une parcelle arrive, part ou change de place
var farm: Ferme = null               ## la ferme, prévenue de la même façon pour ses bâtiments
var whole := false                   ## plan choisi exprès (on dort) : aucun meuble ne s'efface

var _e := {}
var _shapes := {}
var _mine := {}                      ## tous nos obstacles, pour les reconnaître d'un coup
var passing := {}                    ## objets que l'on va ranger : la vérification fait comme s'ils n'étaient déjà plus là
var passing_shapes := {}             ## et les arbres, rochers et buissons, par numéro d'obstacle
var _acts := {}
var _extra := {}                     ## pièces animées (ailes de moulin) et flammes
var _magic := {}                     ## merveilles de la Galerie : ce qui brille et ce qui vole autour
var _t := 0.0
var _look := 0.0

const TINTS := 864                   ## couleurs différentes de tous les meubles réunis (taille du tableau du shader)


func setup(w: WalkMap, it: Interactions, l: Lumieres, r: Interieur = null) -> void:
	walk = w
	inter = it
	lights = l
	room = r
	if r:
		origin = Vector2(r.position.x, r.position.z)
		prefix = "q"
	lots = Lots.new()
	lots.cell = 24.0 if r == null else 200.0
	add_child(lots)


# --- couleurs -------------------------------------------------------------------------------------

static func material() -> ShaderMaterial:
	## Une seule matière pour tous les meubles : chaque exemplaire porte des numéros de couleur.
	if _mat == null:
		var cols := PackedColorArray([Color("#ffcc6b"), Color.WHITE])
		_pal = {"#ffcc6b": 0, "#ffffff": 1}
		for id in Db.items:
			var it: Dictionary = Db.items[id]
			if it.type != "meuble":
				continue
			for v in it["var"]:
				for c in v:
					_index(String(c).to_lower(), cols)
			if it.has("lum"):
				_index(String(it.lum[5]).to_lower(), cols)
		cols.resize(TINTS)
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shaders/objet_lot.gdshader")
		_mat.set_shader_parameter("palette", cols)
		_mat_clear = ShaderMaterial.new()
		_mat_clear.shader = preload("res://shaders/objet_lot_traversant.gdshader")
		_mat_clear.set_shader_parameter("palette", cols)
	return _mat


static func _index(c: String, cols: PackedColorArray) -> void:
	if not _pal.has(c):
		_pal[c] = cols.size()
		cols.append(Color(c))


static func palette_size() -> int:
	material()
	return _pal.size()


static func custom_of(item: String, v: int, off := false) -> Color:
	## Couleurs et lumière d'un exemplaire, sous forme de numéros de palette.
	material()
	var it: Dictionary = Db.items[item]
	var c := [1, 1, 1]
	var list: Array = it.get("var", [])
	if not list.is_empty():
		c = (list[posmod(v, list.size())] as Array).map(func(x): return _pal[String(x).to_lower()])
	var w := -1.0
	if it.has("lum") and not off:
		w = float(_pal[String(it.lum[5]).to_lower()]) + (0.5 if it.has("jour") else 0.0)
	elif not it.has("lum"):
		w = 0.0
	return Color(c[0], c[1], c[2], w)


# --- géométrie ------------------------------------------------------------------------------------

static func half_of(it: Dictionary) -> Vector2:
	## Demi-dimensions au sol.
	return Vector2(it.taille[0], it.taille[1]) * 0.5


static func local2(o: Vector2, yaw: float, x: float, z: float) -> Vector2:
	return o + Vector2(x * cos(yaw) + z * sin(yaw), -x * sin(yaw) + z * cos(yaw))


func ground(x: float, z: float) -> float:
	return 0.0 if room else walk.data.height(x, z)


func transform_of(p: Dictionary) -> Transform3D:
	## Position dans le monde d'un objet posé, assis proprement sur le sol même en pente.
	var it: Dictionary = Db.items[p.i]
	var yaw := deg_to_rad(p.r)
	var c := Vector2(p.x, p.z)
	var h := float(p.get("h", 0.0))
	if room:
		return Transform3D(Basis(Vector3.UP, yaw), Vector3(origin.x + c.x, h + _lift(p, it), origin.y + c.y))
	if p.get("s", "") != "" and store.has(p.s):
		# posé sur un meuble : il repose exactement sur son plateau
		var under: Dictionary = store[p.s]
		return Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, transform_of(under).origin.y + float(Db.items[under.i].get("surface", h)), c.y))
	var y := walk.data.height(c.x, c.y)
	var b := Basis(Vector3.UP, yaw)
	var deck := walk.floor_at(c.x, c.y)
	if deck > y:
		return Transform3D(b, Vector3(c.x, deck + h + _lift(p, it) + (0.015 if it.get("plat", false) else 0.0), c.y))
	if it.has("rang"):
		# les clôtures suivent la pente
		var a := local2(c, yaw, -0.5 * float(it.rang), 0.0)
		var d := local2(c, yaw, 0.5 * float(it.rang), 0.0)
		var ya := walk.data.height(a.x, a.y)
		var yd := walk.data.height(d.x, d.y)
		b.x += Vector3(0, (yd - ya) / float(it.rang), 0)
		y = (ya + yd) * 0.5
	elif it.get("plat", false):
		b = Basis(Quaternion(Vector3.UP, walk.data.normal(c.x, c.y))) * b
		y += 0.015
	elif it.has("parcelle"):
		# la terre suit la pente du sol ; seuls les bords dépassent
		b = Basis(Quaternion(Vector3.UP, _lean(c, yaw, half_of(it)))) * b
	elif h == 0.0:
		var hf := half_of(it) * 0.8
		var lo := y
		for k in [Vector2(hf.x, hf.y), Vector2(-hf.x, hf.y), Vector2(hf.x, -hf.y), Vector2(-hf.x, -hf.y)]:
			var q := local2(c, yaw, k.x, k.y)
			lo = minf(lo, walk.data.height(q.x, q.y))
		y = maxf(lerpf(lo, y, 0.35), y - 0.22)
	return Transform3D(b, Vector3(c.x, y + h + _lift(p, it), c.y))


func _lean(c: Vector2, yaw: float, hf: Vector2) -> Vector3:
	## Pente moyenne du sol sous un objet large.
	var a := local2(c, yaw, hf.x, 0.0)
	var d := local2(c, yaw, -hf.x, 0.0)
	var e := local2(c, yaw, 0.0, hf.y)
	var f := local2(c, yaw, 0.0, -hf.y)
	var u := Vector3(a.x - d.x, walk.data.height(a.x, a.y) - walk.data.height(d.x, d.y), a.y - d.y)
	var v := Vector3(e.x - f.x, walk.data.height(e.x, e.y) - walk.data.height(f.x, f.y), e.y - f.y)
	return v.cross(u).normalized()


func _lift(p: Dictionary, it: Dictionary) -> float:
	## Deux tapis superposés ne clignotent pas : chacun a son petit décalage.
	return 0.002 * (hash(p.get("id", "")) % 6) if it.get("plat", false) else 0.0


# --- charger, poser, retirer ------------------------------------------------------------------------

func load_store(s: Dictionary) -> void:
	clear()
	store = s
	for id in store.keys():
		if Db.items.has(store[id].i):
			put(id)
		if Souffle.due():
			await Souffle.wait()


func clear() -> void:
	for id in _e.keys() + _magic.keys():
		take_away(id)
	lots.clear()
	store = {}


func put(id: String) -> void:
	## Affiche un objet inscrit dans la partie et installe ses obstacles et actions.
	var p: Dictionary = store[id]
	p["id"] = id
	var it: Dictionary = Db.items[p.i]
	var tr := transform_of(p)
	var h := float(it.h)
	var reach := 34.0 if h < 0.5 else (55.0 if h < 1.2 else 95.0)
	if it.has("assise"):
		reach = maxf(reach, 66.0)        # on voit les habitants jusqu'à 58 m : leur siège ne doit pas disparaître avant eux
	if it.has("neon"):
		material()
	else:
		var e := lots.add(Modeles.item(p.i), material(), tr, custom_of(p.i, int(p.get("v", 0)), p.get("off", false)), reach, shadows and not it.get("plat", false))
		_e[id] = e
		if e.lot.clear == null and h > 0.25:
			var hf := half_of(it)
			e.lot.half = Vector3(hf.x, h * 0.5, hf.y)
			e.lot.clear = _mat_clear
	if it.get("dalle", false) and id not in _slabs:
		_slabs.append(id)
	_obstacles(id, p, it)
	_actions(id, p, it, tr)
	_light(id, p, it, tr)
	_moving(id, p, it, tr)
	if it.has("neon") or it.has("magie"):
		var n := wonder(p.i, int(p.get("v", 0)), not p.get("off", false), reach)
		n.transform = tr
		add_child(n)
		_magic[id] = n
	if plots and it.has("parcelle"):
		plots.put_plot(id)
	if farm and it.has("ferme"):
		farm.put_home(id)


func _obstacles(id: String, p: Dictionary, it: Dictionary) -> void:
	if it.get("plat", false) or it.lieu == "mur" or float(p.get("h", 0.0)) > 0.05:
		return
	if it.has("parcelle") and not it.parcelle.has("haut") and not it.parcelle.has("abri"):
		return                           # on marche entre les plants
	var c := Vector2(p.x, p.z) + origin
	var yaw := deg_to_rad(p.r)
	var out := []
	if it.has("porte"):
		for k: Array in it.piliers:
			var q := local2(c, yaw, k[0], k[1])
			out.append(walk.add_circle(q.x, q.y, 0.14))
		if not p.get("off", false):
			out.append(walk.add_box(c.x, c.y, it.barre[0], it.barre[1], yaw))
	elif it.has("arche"):
		for s in [-1, 1]:
			var q := local2(c, yaw, float(it.arche) * s, 0.0)
			out.append(walk.add_circle(q.x, q.y, 0.10))
	elif it.has("piliers"):
		for k in it.piliers:
			var q := local2(c, yaw, k[0], k[1])
			out.append(walk.add_circle(q.x, q.y, 0.09))
	elif it.has("boite"):
		out.append(walk.add_box(c.x, c.y, it.boite[0], it.boite[1], yaw))
	elif it.get("rond", false):
		out.append(walk.add_circle(c.x, c.y, float(it.get("rayon", maxf(it.taille[0], it.taille[1]) * 0.46))))
	elif it.get("petit", false):
		out.append(walk.add_circle(c.x, c.y, maxf(0.08, minf(it.taille[0], it.taille[1]) * 0.42)))
	else:
		var hf := half_of(it)
		out.append(walk.add_box(c.x, c.y, maxf(0.05, hf.x - 0.03), maxf(0.05, hf.y - 0.03), yaw))
	_shapes[id] = out
	for s: int in out:
		_mine[s] = true


func _actions(id: String, p: Dictionary, it: Dictionary, tr: Transform3D) -> void:
	var c := Vector2(p.x, p.z) + origin
	var yaw := deg_to_rad(p.r)
	var out := []
	var g := tr.origin
	for s in it.get("assise", []):
		var at := local2(c, yaw, s[0], s[1])
		var face := yaw + deg_to_rad(s[2])
		# un canapé profond : la place du milieu se prend encore depuis le bord
		var reach := maxf(1.05, half_of(it).y - float(s[1]) + 0.36)
		out.append(Interactable.make("assise", Vector3(at.x, g.y, at.y), reach, "S'asseoir", "assis", {"face": Vector2(sin(face), cos(face)), "y": g.y + float(s[3]), "at": at, "sol": false, "pose": id}, 0))
	var a: String = it.get("action", "")
	if p.i in Plans.FOURNEAUX:
		a = "cuisine"
	if ACTIONS.has(a):
		var front := local2(c, yaw, 0.0, half_of(it).y + 0.42)
		var i := Interactable.make(a, g + Vector3(0, minf(float(it.h) * 0.5, 0.8), 0), half_of(it).y + 1.15, ACTIONS[a][0], ACTIONS[a][1], {"pose": id, "de": self, "yaw": yaw, "item": p.i}, ACTIONS[a][2])
		if a == "porte_auto" and p.get("off", false):
			i.label = "Fermer"
		if a == "lit":
			front = local2(c, yaw, half_of(it).x + 0.32, 0.4)
			if walk.blocked(front, 0.18):
				front = local2(c, yaw, -half_of(it).x - 0.32, 0.4)
			i.data["lit"] = float(it.get("lit", 0.5))
			i.data["at"] = local2(c, yaw, 0.0, 0.02)
			i.data["vue"] = it.get("vue", [1.5, 2.1, 2.6])
			i.radius = 1.5
		i.stand = front
		out.append(i)
	elif it.has("lum") and a == "" and it.get("assise", []).is_empty() and not decor:
		var i := Interactable.make("lampe", g + Vector3(0, minf(float(it.h) * 0.4, 0.7), 0), half_of(it).length() + 0.62, "Allumer" if p.get("off", false) else "Éteindre", "ampoule", {"pose": id, "de": self}, -1)
		out.append(i)
	for i in out:
		inter.add(i)
	_acts[id] = out


func _light(id: String, p: Dictionary, it: Dictionary, tr: Transform3D) -> void:
	if not it.has("lum") or lights == null:
		return
	if p.get("off", false):
		lights.drop(prefix + id)
		return
	var l: Array = it.lum
	lights.put(prefix + id, tr * Vector3(l[0], l[1], l[2]), Color(l[5]), l[3], l[4], float(it.get("jour", 0.0)), it.has("flamme"))


func _moving(id: String, p: Dictionary, it: Dictionary, tr: Transform3D) -> void:
	if it.has("bouge"):
		_mecha(id, p, it, tr)
		return
	if it.has("tourne"):
		var m := MeshInstance3D.new()
		m.mesh = Modeles.mesh(it.glb, it.tourne[0])
		m.material_override = Modeles.tinted(p.i, int(p.get("v", 0)))
		m.transform = tr * Transform3D(Basis(), Vector3(it.tourne[1], it.tourne[2], it.tourne[3]))
		m.layers = 1 | 2
		m.visibility_range_end = 90.0
		# tour sur soi-même : autour de l'axe avant (moulin, ventilateur) ou debout (phare, boule à facettes)
		var t: Array = it.tourne
		m.set_meta("roue", (Vector3.UP if t.size() > 4 and t[4] == "y" else Vector3.BACK) * (float(t[5]) if t.size() > 5 else 0.9))
		add_child(m)
		_extra[id] = m
	elif it.has("dessin"):
		# le dessin choisi, sinon une étoile ; chez un ami, seulement si le réglage des parents le permet
		var code := Motifs.clean(p.get("m", ""))
		if code == "" or Jeu.guest() and not Motifs.shown():
			code = Db.motifs.modeles[0].d
		var m := Motifs.quad(p.i, int(p.get("v", 0)), code)
		m.transform = tr * m.transform
		add_child(m)
		_extra[id] = m
	elif it.has("photo"):
		var m := Cadres.quad(p.i, id)
		m.transform = tr * m.transform
		add_child(m)
		_extra[id] = m
	elif it.has("voile"):
		var v := PisteEtincelle.veil()
		v.transform = tr
		add_child(v)
		_extra[id] = v
	elif it.has("flamme") and not p.get("off", false):
		var m := flame_node()
		m.position = tr * Vector3(it.flamme[0], it.flamme[1], it.flamme[2])
		m.set_meta("k", float(it.flamme[3]))
		add_child(m)
		_extra[id] = m


const CANAUX := ["#b9b2cc", "#e8504a", "#ffc83a", "#5fbf6a", "#4f93ea", "#9a6fe0", "#ffffff"]      ## la couleur qui relie un bouton à ce qu'il commande


static func canal(p: Dictionary) -> int:
	## Un bouton ou une porte sont rouges tant que l'on n'a rien choisi ; une lampe n'écoute personne.
	return int(p.get("b", 1 if Db.items[p.i].get("action", "") in ["bouton", "porte_auto"] or Db.items[p.i].get("dalle", false) else 0))


func _mecha(id: String, p: Dictionary, it: Dictionary, tr: Transform3D) -> void:
	## Ce qui bouge : la tête d'un bouton, les battants d'un portail, une haie qui descend, une étagère qui glisse.
	var g := Node3D.new()
	g.transform = tr
	var parts: Array = it.bouge if it.bouge[0] is Array else [it.bouge]
	var mat: Material = Modeles.tinted(p.i, int(p.get("v", 0)))
	if not it.has("porte"):
		mat = Modeles.objet({"teinte_c": Color(CANAUX[canal(p)]), "lueur_jour": 0.4})
	for k: Array in parts:
		var m := MeshInstance3D.new()
		m.mesh = Modeles.mesh(it.glb, k[0])
		m.material_override = mat
		m.position = Vector3(k[1], k[2], k[3])
		m.set_meta("base", m.position)
		m.layers = 1 | 2
		m.visibility_range_end = 80.0
		g.add_child(m)
	add_child(g)
	_extra[id] = g
	if not it.has("porte"):
		return
	var goal := 1.0 if p.get("off", false) else 0.0
	var from: float = _doors.get(id, goal)
	_doors[id] = goal
	_door(g, it.porte, from)
	if absf(goal - from) > 0.01 and is_inside_tree():
		var tw := g.create_tween()
		tw.tween_method(func(k: float) -> void: _door(g, it.porte, k), from, goal, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


static func _door(g: Node3D, kind: String, k: float) -> void:
	for n in g.get_child_count():
		var m: Node3D = g.get_child(n)
		var base: Vector3 = m.get_meta("base")
		match kind:
			"battants":
				m.rotation.y = (-1.75 if n == 0 else 1.75) * k
			"descend":
				m.position = base - Vector3(0, 1.22 * k, 0)
				m.visible = k < 0.98
			"glisse":
				m.position = base + Vector3(1.12 * k, 0, 0.16 * minf(1.0, k * 6.0))


func slabs() -> Array:
	## Les dalles posées ici, tenues à jour par put et take_away : on les regarde plusieurs fois par seconde.
	return _slabs


func press(id: String) -> void:
	## La tête du bouton s'enfonce, puis remonte.
	var g: Node3D = _extra.get(id)
	if g == null or g.get_child_count() == 0:
		return
	var m: Node3D = g.get_child(0)
	var base: Vector3 = m.get_meta("base", m.position)
	var tw := m.create_tween()
	tw.tween_property(m, "position", base - Vector3(0, 0.034, 0), 0.07)
	tw.tween_property(m, "position", base, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func wonder(item: String, v: int, on := true, reach := 0.0) -> Node3D:
	## Une merveille de la Galerie : elle brille de ses propres couleurs, de jour comme de nuit, et ses effets vivent autour d'elle.
	var it: Dictionary = Db.items[item]
	var n := Node3D.new()
	n.name = "Merveille"
	if it.has("neon"):
		var m := MeshInstance3D.new()
		m.name = "Corps"
		m.mesh = Modeles.item(item)
		var c := Modeles.colors(item, v)
		m.material_override = LieuSpecial.neon({"teinte_a": c[0], "teinte_b": c[1], "teinte_c": c[2], "lueur_jour": float(it.neon) if on else 0.0, "lueur_force": 1.0 if on else 0.12})
		m.layers = 1 | 2
		m.visibility_range_end = reach
		n.add_child(m)
	if it.has("magie") and on:
		n.add_child(Eclat.of_item(it.magie))
	return n


static func display(item: String, v := 0) -> Node3D:
	## Un exemplaire entier, hors de toute île : son corps, ce qui tourne, sa flamme et ses effets. Pour la Galerie et ses aperçus.
	var it: Dictionary = Db.items[item]
	var n := wonder(item, v)
	if not it.has("neon"):
		var m := MeshInstance3D.new()
		m.name = "Corps"
		m.mesh = Modeles.item(item)
		m.material_override = Modeles.tinted(item, v, 0.8)
		n.add_child(m)
	if it.has("tourne"):
		var t: Array = it.tourne
		var m := MeshInstance3D.new()
		m.name = "Tourne"
		m.mesh = Modeles.mesh(it.glb, t[0])
		m.material_override = Modeles.tinted(item, v, 1.0)
		m.position = Vector3(t[1], t[2], t[3])
		n.add_child(m)
		var turn := m.create_tween().set_loops()
		turn.tween_property(m, "rotation:y" if t.size() > 4 and t[4] == "y" else "rotation:z", TAU, TAU / absf(float(t[5]) if t.size() > 5 else 0.9)).from(0.0)
	if it.has("flamme"):
		var m := flame_node()
		m.position = Vector3(it.flamme[0], it.flamme[1], it.flamme[2])
		m.scale = Vector3.ONE * float(it.flamme[3])
		n.add_child(m)
		var beat := m.create_tween().set_loops()
		beat.tween_property(m, "scale:y", float(it.flamme[3]) * 1.18, 0.21)
		beat.tween_property(m, "scale:y", float(it.flamme[3]) * 0.92, 0.17)
	return n


static var _flame: ArrayMesh
static var _flame_mat: ShaderMaterial


static func flame_mesh() -> ArrayMesh:
	## Une goutte de feu, bien ronde : large en bas, fine en haut, 0,62 m.
	if _flame == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		const TOURS := 11
		const COTES := 14
		for r in TOURS + 1:
			var h := float(r) / TOURS
			var wide := 0.168 * pow(maxf(sin(PI * pow(h * 0.96 + 0.04, 0.62)), 0.0), 0.85)
			for c in COTES:
				st.add_vertex(Vector3(cos(TAU * c / COTES) * wide, h * 0.62, sin(TAU * c / COTES) * wide))
		for r in TOURS:
			for c in COTES:
				var q := r * COTES + c
				var s := r * COTES + (c + 1) % COTES
				for v: int in [q, s, q + COTES, s, s + COTES, q + COTES]:
					st.add_index(v)
		st.generate_normals()
		_flame = st.commit()
		_flame_mat = ShaderMaterial.new()
		_flame_mat.shader = preload("res://shaders/flamme.gdshader")
	return _flame


static func flame_node() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = flame_mesh()
	m.material_override = _flame_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 60.0
	return m


func take_away(id: String) -> void:
	## Retire l'affichage d'un objet (la partie est modifiée par l'appelant).
	lots.remove(_e.get(id))
	_e.erase(id)
	_slabs.erase(id)
	for s in _shapes.get(id, []):
		walk.remove_shape(s)
		_mine.erase(s)
	_shapes.erase(id)
	for i: Interactable in _acts.get(id, []):
		i.data["parti"] = true           # qui était assis dessus se relève
		inter.remove(i)
	_acts.erase(id)
	for d: Dictionary in [_extra, _magic]:
		if d.has(id):
			d[id].queue_free()
			d.erase(id)
	if lights:
		lights.drop(prefix + id)
	if plots:
		plots.drop_plot(id)
	if farm:
		farm.drop_home(id)


func refresh(id: String) -> void:
	take_away(id)
	put(id)


func add(rec: Dictionary) -> String:
	## Inscrit et affiche un nouvel objet.
	var id := Monde.numero(Jeu.monde)
	if Db.items[rec.i].has("dessin") and not rec.has("m") and not Motifs.all().is_empty():
		rec["m"] = Motifs.code_now()         # le dernier dessin choisi s'y met tout seul
	store[id] = rec
	put(id)
	changed.emit()
	return id


func remove(id: String) -> Dictionary:
	var rec: Dictionary = store.get(id, {})
	take_away(id)
	store.erase(id)
	changed.emit()
	return rec


func hide_one(id: String, on: bool) -> void:
	lots.show_one(_e.get(id), not on)
	for i: Interactable in _acts.get(id, []):
		i.data["en_main"] = on           # soulevé en mode construction : personne n'y reste assis
	for d: Dictionary in [_extra, _magic]:
		if d.has(id):
			d[id].visible = not on
	if plots:
		plots.hide_plot(id, on)
	if farm:
		farm.hide_home(id, on)


func set_lamp(id: String, on: bool) -> void:
	var p: Dictionary = store[id]
	if on:
		p.erase("off")
	else:
		p["off"] = true
	refresh(id)


func shape_ids(id: String) -> Dictionary:
	var d := {}
	for s in _shapes.get(id, []):
		d[s] = true
	return d


func shapes_of(item: String) -> Array:
	## Obstacles de tous les exemplaires de cet objet.
	var out := []
	for id: String in store:
		if store[id].i == item:
			out.append_array(_shapes.get(id, []))
	return out


func closest(item: String, p: Vector2) -> Vector2:
	## Exemplaire allumé le plus proche de cet objet ; très loin s'il n'y en a pas.
	var best := Vector2(9999, 9999)
	for id: String in store:
		var o: Dictionary = store[id]
		if o.i == item and not o.get("off", false) and p.distance_squared_to(Vector2(o.x, o.z)) < p.distance_squared_to(best):
			best = Vector2(o.x, o.z)
	return best


func passengers(id: String) -> Array:
	## Petits objets posés sur un meuble.
	return store.keys().filter(func(k): return store[k].get("s", "") == id)


# --- règles de pose -------------------------------------------------------------------------------

static var _widest := 0.0


static func widest() -> float:
	## Demi-diagonale du plus grand objet du jeu : au-delà, inutile de comparer deux objets.
	if _widest == 0.0:
		for id: String in Db.items:
			if Db.items[id].type == "meuble":
				_widest = maxf(_widest, half_of(Db.items[id]).length())
	return _widest


func support_at(item: String, c: Vector2, ignore := "") -> Array:
	## Meuble sous un petit objet : [numéro, hauteur], ou vide si l'on pose par terre.
	return support_in(store, item, c, ignore)


static func support_in(list: Dictionary, item: String, c: Vector2, ignore := "") -> Array:
	## La même règle, sur n'importe quelle liste d'objets posés.
	if not Db.items[item].get("petit", false):
		return []
	var far := widest()
	for id in list:
		var p: Dictionary = list[id]
		if absf(float(p.x) - c.x) > far or absf(float(p.z) - c.y) > far or id == ignore or not Db.items.has(p.i):
			continue
		var it: Dictionary = Db.items[p.i]
		if not it.has("surface") or p.get("s", "") != "":
			continue
		var l := (c - Vector2(p.x, p.z)).rotated(deg_to_rad(p.r))
		var hf := half_of(it) - Vector2(0.06, 0.06)
		var on: bool = Vector2(l.x / hf.x, l.y / hf.y).length() < 1.0 if it.get("rond", false) else absf(l.x) < hf.x and absf(l.y) < hf.y
		if on:
			return [id, float(it.surface)]
	return []


func check(item: String, x: float, z: float, r: float, ignore := "", h := 0.0) -> String:
	## Peut-on poser cet objet ici ? Renvoie « » si oui, sinon la raison en clair.
	var it: Dictionary = Db.items[item]
	var c := Vector2(x, z)
	var yaw := deg_to_rad(r)
	var hf := half_of(it)
	if store.size() - (1 if ignore != "" else 0) >= (MAX_ROOM if room else MAX_OUT):
		return "Il y a déjà beaucoup d'objets ici"
	if it.lieu == "dehors" and room:
		return "Cet objet se pose dehors"
	if it.lieu in ["dedans", "mur"] and room == null:
		return "Cet objet se pose dans la maison"
	if it.lieu == "mur":
		return _check_wall(it, c, h, ignore)
	if room:
		for k in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			if not room.contains(local2(c, yaw, hf.x * 0.96 * k.x, hf.y * 0.96 * k.y)):
				return "Ça dépasse du mur"
	else:
		var why := _check_ground(it, c, yaw, hf)
		if why != "":
			return why
	var sup := support_at(item, c, ignore)
	var plat: bool = it.get("plat", false)
	var far := hf.length() + widest()
	for id in store:
		var p: Dictionary = store[id]
		if absf(float(p.x) - x) > far or absf(float(p.z) - z) > far:
			continue
		if id == ignore or p.get("s", "") == ignore and ignore != "" or not Db.items.has(p.i) or passing.has(id) or passing.has(p.get("s", "")):
			continue
		var o: Dictionary = Db.items[p.i]
		if o.lieu == "mur":
			continue
		var oplat: bool = o.get("plat", false)
		if plat != oplat or not sup.is_empty() and id == sup[0]:
			continue
		if plat and oplat and room:
			continue                  # les tapis peuvent se chevaucher dans la maison
		if (p.get("s", "") != "") != (not sup.is_empty()):
			if p.get("s", "") != "" or not sup.is_empty():
				continue              # l'un est sur un meuble, l'autre par terre
		var a := Vector2(p.x, p.z)
		var m := 0.03 if not it.has("rang") or not o.has("rang") else 0.09
		if a.distance_to(c) < hf.length() + half_of(o).length() and _overlap(it, c, yaw, o, a, deg_to_rad(p.r), m):
			return "Il y a déjà quelque chose ici"
	if it.has("parcelle") and room == null:
		var many := Potager.too_many(item) if ignore == "" else ""
		if many != "":
			return many
	if it.has("ferme") and room == null and ignore == "":
		var many := Ferme.too_many(item)
		if many != "":
			return many
	if room == null and not plat and sup.is_empty():
		if walk.hit(c, _solid_half(it), yaw, _mine if passing_shapes.is_empty() else _mine.merged(passing_shapes)) != WalkMap.NONE:       # les nôtres sont déjà vérifiés juste au-dessus
			return "Un arbre, un rocher ou un bâtiment gêne"
	if not plat and sup.is_empty():
		for z_ in reserved:
			var l: Vector2 = (z_[0] - origin - c).rotated(yaw)
			var q := Vector2(clampf(l.x, -hf.x, hf.x), clampf(l.y, -hf.y, hf.y))
			if l.distance_to(q) < float(z_[1]):
				return "Laisse le passage libre devant la porte"
	return ""


static func _solid_half(it: Dictionary) -> Vector2:
	## Encombrement réel au sol (le pied d'un parasol est plus petit que sa toile).
	if it.has("boite"):
		return Vector2(it.boite[0], it.boite[1])
	if it.has("rayon"):
		return Vector2(it.rayon, it.rayon)
	return half_of(it)


static func _overlap(a: Dictionary, ca: Vector2, ra: float, b: Dictionary, cb: Vector2, rb: float, m: float) -> bool:
	var ha := _solid_half(a) - Vector2(m, m)
	var hb := _solid_half(b) - Vector2(m, m)
	if a.get("rond", false) and b.get("rond", false):
		return ca.distance_to(cb) < maxf(ha.x, ha.y) + maxf(hb.x, hb.y)
	return WalkMap.boxes_touch(ca, ha.max(Vector2(0.02, 0.02)), ra, cb, hb.max(Vector2(0.02, 0.02)), rb)


func _check_ground(it: Dictionary, c: Vector2, yaw: float, hf: Vector2) -> String:
	var lo := INF
	var hi := -INF
	var e := hf.max(Vector2(0.12, 0.12))
	var decks := 0
	for k in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var q := local2(c, yaw, e.x * k.x, e.y * k.y)
		var y := walk.data.height(q.x, q.y)
		var deck := walk.floor_at(q.x, q.y)
		if deck > y:
			decks += 1                   # un quai, un pont, un plancher : on peut y poser ses affaires aussi
			y = deck
		else:
			var no := walk.data.unfit(q.x, q.y, 0.10, not it.has("parcelle") and not it.has("ferme"))
			if no != "":
				return no
		lo = minf(lo, y)
		hi = maxf(hi, y)
	if decks > 0 and (decks < 5 or it.has("parcelle") or it.has("ferme") or hi - lo > 0.25):
		return "Il faut que tout l'objet tienne sur le plancher" if not it.has("parcelle") and not it.has("ferme") else "Il faut de la vraie terre"
	if it.has("parcelle") and walk.data.zone(c.x, c.y) == IslandData.Zone.CHEMIN:
		return "C'est un chemin"
	if it.has("parcelle"):
		# la terre doit épouser le sol : pas de bosse au milieu
		var mid := walk.data.height(c.x, c.y)
		if absf(mid - (lo + hi) * 0.5) > 0.12 + hf.length() * 0.02 or hi - lo > 0.16 * hf.length() + 0.14:
			return "Il faut un sol bien plat"
	if hi - lo > (1.05 if it.has("rang") else 0.55 + hf.length() * 0.12):
		return "Le sol penche trop"
	return ""


func _check_wall(it: Dictionary, c: Vector2, h: float, ignore: String) -> String:
	if room == null or not room.on_wall(c):
		return "Cet objet s'accroche au mur"
	if h - float(it.h) < 0.35 or h + float(it.h) > room.wall_top():
		return "Trop haut ou trop bas"
	for z_ in room.wall_free:
		if absf(z_[0].x - c.x) + absf(z_[0].y - c.y) < z_[1] + float(it.taille[0]) * 0.5:
			return "Il y a déjà une ouverture ici"
	for id in store:
		if id == ignore or not Db.items.has(store[id].i):
			continue
		var p: Dictionary = store[id]
		var o: Dictionary = Db.items[p.i]
		if o.lieu != "mur":
			continue
		if Vector2(p.x, p.z).distance_to(c) < (float(it.taille[0]) + float(o.taille[0])) * 0.48 and absf(float(p.get("h", 0.0)) - h) < float(it.h) + float(o.h):
			return "Il y a déjà quelque chose ici"
	return ""


# --- animation --------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_look -= delta
	if _look <= 0.0 and viewer:
		_look = 0.1
		var cam := get_viewport().get_camera_3d()
		var rig := cam.get_parent() as CameraRig if cam else null
		if whole or rig and (rig.free or rig.photo):
			lots.clear_none()                # on construit ou on photographie : chaque meuble reste entier
		elif cam and lots.clear_view(cam.global_position):
			_look = 0.0                      # l'effacement suit la caméra à chaque image
	for id in _extra:
		var m: Node3D = _extra[id]
		if m.has_meta("roue"):
			var turn: Vector3 = m.get_meta("roue")
			m.rotate_object_local(turn.normalized(), delta * turn.length())
		elif m.has_meta("k"):
			var k: float = m.get_meta("k")
			m.scale = Vector3(1.0 + sin(_t * 9.0) * 0.06, 1.0 + sin(_t * 12.7) * 0.10 + sin(_t * 7.3) * 0.06, 1.0 + cos(_t * 8.1) * 0.06) * k
			m.rotation.y = _t * 1.7


func set_detail(k: float, with_shadows: bool) -> void:
	shadows = with_shadows
	lots.set_reach(k, with_shadows)
