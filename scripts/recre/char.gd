class_name Char
extends Node3D
## Un char de la parade : sa forme, sa couleur, ce que l'on accroche devant, au-dessus et sur les côtés, son klaxon et ses confettis.
## Il se résume en sept nombres, que l'on garde dans la sauvegarde et que l'on envoie aux amis (voir clean).

const ROUE := 0.235                  ## rayon d'une roue
## forme : où l'on s'assoit, où se pose ce qui est devant, au-dessus, sur les côtés (et sa taille), la largeur de ce qui va sur les côtés
const FORMES := [
	{"id": "cabriolet", "nom": "Cabriolet", "siege": Vector3(0, 0.50, -0.30), "devant": Vector3(0, 0.98, 1.12), "dessus": Vector3(0, 0.66, -0.98), "taille": 1.0, "cote": Vector3(0.66, 0.62, 0.0), "image": "voiture"},
	{"id": "gateau", "nom": "Gâteau", "siege": Vector3(0, 1.00, -0.25), "devant": Vector3(0, 0.62, 1.30), "dessus": Vector3(0, 0.40, -1.02), "taille": 1.0, "cote": Vector3(0.64, 0.44, 0.0), "image": "gateau"},
	{"id": "bateau", "nom": "Bateau à roulettes", "siege": Vector3(0, 0.55, -0.30), "devant": Vector3(0, 1.10, 1.28), "dessus": Vector3(0, 0.60, -1.16), "taille": 1.0, "cote": Vector3(0.66, 0.70, -0.12), "image": "ancre"},
	{"id": "escargot", "nom": "Escargot", "siege": Vector3(0, 0.56, 0.42), "devant": Vector3(0, 0.34, 1.46), "dessus": Vector3(0, 1.62, -0.52), "taille": 0.80, "cote": Vector3(0.47, 0.86, -0.20), "image": "main"},
]
## nom, couleur, sa claire, sa vive
const COULEURS := [
	["Coquelicot", Color("#f0564f"), Color("#fff1dc"), Color("#ffc23d")], ["Ciel", Color("#5b9be8"), Color("#eef6ff"), Color("#ff8fb1")],
	["Menthe", Color("#52bd92"), Color("#f1fff6"), Color("#ffb52e")], ["Lilas", Color("#9a7bea"), Color("#f6efff"), Color("#7fe0d0")],
	["Soleil", Color("#ffc23d"), Color("#fff9e6"), Color("#f0705e")], ["Bonbon", Color("#ff86b0"), Color("#fff0f6"), Color("#7db8f2")],
	["Chocolat", Color("#8a5f4a"), Color("#f8e6d0"), Color("#ff8fb1")], ["Nuit", Color("#4a4a8f"), Color("#dfe3ff"), Color("#ffd166")],
]
const DEVANT := [["", "Rien", "fermer"], ["couronne", "Couronne de fleurs", "fleur"], ["grand_noeud", "Grand nœud", "style"], ["gros_yeux", "Gros yeux", "oeil"], ["coeur_avant", "Cœur", "coeur"], ["trompettes", "Trompettes", "sifflet"]]
const DESSUS := [["", "Rien", "fermer"], ["arche_ballons", "Arche de ballons", "ballon"], ["grappe_ballons", "Ballons", "parade"], ["etoile_geante", "Étoile géante", "etoile"], ["parasol", "Parasol", "parachute"], ["arc_ciel", "Arc-en-ciel", "nuage"], ["drapeaux", "Drapeaux", "drapeau"]]
const COTES := [["", "Rien", "fermer"], ["fanions", "Fanions", "drapeau"], ["fleurs", "Fleurs", "fleur"], ["lampions", "Lampions", "lune"], ["rubans", "Rubans", "style"], ["etoiles", "Étoiles", "etoile"]]
const KLAXONS := [["corne", "Corne"], ["sonnette", "Sonnette"], ["sifflet", "Sifflet"], ["couine", "Couic"], ["ocarina", "Ocarina"], ["rire", "Rire"]]
const CONFETTIS := [["etoile", "Étoiles"], ["coeur", "Cœurs"], ["petale", "Pétales"], ["feuille", "Feuilles"], ["note", "Notes"], ["bulle", "Bulles"]]

var deco: Array = []
var rig: Node3D                      ## celui qui est à bord
var speed := 0.0

var _axles: Array[Node3D] = []
var _body: Node3D
var _t := 0.0
var _hop := 0.0


static func sizes() -> Array:
	return [FORMES.size(), COULEURS.size(), DEVANT.size(), DESSUS.size(), COTES.size(), KLAXONS.size(), CONFETTIS.size()]


static func clean(d: Variant) -> Array:
	## Sept nombres, chacun dans sa liste : ce qui vient d'un autre téléphone ne peut pas dire autre chose.
	var l := Protocole.list(d, 7)
	var n := sizes()
	return range(7).map(func(k: int) -> int: return Protocole.num(l[k] if k < l.size() else 0, 0, int(n[k]) - 1))


static func draw(g: RandomNumberGenerator) -> Array:
	## Un char au hasard, pour un habitant : toujours décoré.
	var n := sizes()
	return range(7).map(func(k: int) -> int: return g.randi_range(1 if k in [2, 3, 4] else 0, int(n[k]) - 1))


static func mine() -> Array:
	return clean(Ville.store().get_or_add("char", [0, 0, 1, 1, 1, 0, 0]))


static func keep(d: Array) -> void:
	Ville.store()["char"] = clean(d)


func paint(d: Array) -> void:
	## Monte le char d'après ses sept nombres.
	deco = clean(d)
	var had := rig
	if is_instance_valid(had) and had.get_parent():
		had.get_parent().remove_child(had)
	if is_instance_valid(_body):
		remove_child(_body)
		_body.queue_free()
	_axles.clear()
	_body = Node3D.new()
	add_child(_body)
	var f: Dictionary = FORMES[deco[0]]
	var c: Array = COULEURS[deco[1]]
	var m := LieuSpecial.neon({"teinte_a": c[1], "teinte_b": c[2], "teinte_c": c[3], "lueur_jour": 0.55})
	_piece(f.id, m, Vector3.ZERO)
	if f.id != "escargot":
		for z: float in [0.82, -0.82]:
			var a := Node3D.new()
			_body.add_child(a)
			a.position = Vector3(0, ROUE, z)
			_piece("essieu", m, Vector3.ZERO, a)
			_axles.append(a)
	if deco[2] > 0:
		_piece(DEVANT[deco[2]][0], m, f.devant)
	if deco[3] > 0:
		_piece(DESSUS[deco[3]][0], m, f.dessus).scale = Vector3.ONE * float(f.taille)
	if deco[4] > 0:
		for s: int in [1, -1]:
			var side := _piece(COTES[deco[4]][0], m, Vector3(f.cote.x * s, f.cote.y, f.cote.z))
			side.rotation.y = 0.0 if s > 0 else PI
			if f.id == "escargot":
				side.scale = Vector3(1, 1, 0.66)
	if is_instance_valid(had):
		seat(had)


func _piece(n: String, m: Material, at: Vector3, home: Node3D = null) -> MeshInstance3D:
	var x := MeshInstance3D.new()
	x.mesh = Modeles.mesh("parade", n)
	x.material_override = m
	x.position = at
	if n not in ["cabriolet", "gateau", "bateau", "escargot"]:
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # l'ombre de la caisse suffit : douze chars peuvent se suivre
	(home if home else _body).add_child(x)
	return x


func seat(who: Node3D) -> void:
	## Quelqu'un monte à bord : un joueur (Avatar) ou un habitant (HabitantRig).
	rig = who
	_body.add_child(who)
	who.position = FORMES[deco[0]].siege
	who.rotation = Vector3.ZERO
	for g: Node in who.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	who.call("play_loop", "sit", 0.0)


func salute() -> void:
	if rig:
		rig.call("play_action", "wave")


func bounce() -> void:
	_hop = 1.0


func roll(delta: float) -> void:
	## Les roues tournent, la caisse se balance un peu.
	_t += delta
	for a in _axles:
		a.rotation.x = fposmod(a.rotation.x + speed * delta / ROUE, TAU)
	_hop = move_toward(_hop, 0.0, delta * 2.6)
	var go := clampf(speed / 2.0, 0.0, 1.0)
	var snail: bool = not deco.is_empty() and deco[0] == 3
	_body.position.y = absf(sin(_t * 6.2)) * 0.016 * go + sin(_hop * PI) * 0.16
	_body.rotation.z = sin(_t * 3.1) * 0.012 * go
	_body.scale = Vector3(1, 1, 1.0 + sin(_t * 4.4) * 0.035 * go) if snail else Vector3.ONE
