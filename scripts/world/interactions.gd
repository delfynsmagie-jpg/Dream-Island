class_name Interactions
extends RefCounted
## Index spatial des interactions : trouve la plus pertinente devant le joueur.

const CELL := 4.0
const HOLD := 0.4                    ## avance de l'action déjà affichée, en mètres

var only: Array = []                 ## pendant un jeu, seuls ces genres comptent ; vide : tous

var _cells := {}
var _moving: Array[Interactable] = []
const POSES := ["objet", "fleur", "greve", "fouille", "goutte", "fil"]      ## ce qui est posé par terre et disparaît une fois pris


func add(i: Interactable, moving := false) -> Interactable:
	if moving:
		_moving.append(i)
	else:
		_cells.get_or_add(_key(i.pos), []).append(i)
	return i


func remove(i: Interactable) -> void:
	i.enabled = false
	_moving.erase(i)
	var c: Array = _cells.get(_key(i.pos), [])
	c.erase(i)


func all() -> Array:
	var out := []
	for c: Array in _cells.values():
		out.append_array(c)
	return out + _moving


func _key(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


func best(p: Vector3, facing: Vector2, keep: Interactable = null, but := "") -> Interactable:
	## L'action à proposer. Celle qui est déjà affichée garde un petit avantage : devant une porte, près d'un habitant, le bouton
	## ne change pas sous le doigt au moment où on le touche. « but » : un genre à ignorer.
	var res: Interactable = null
	var bs := 1e9
	var who: Interactable = null         # la personne que l'on regarde, tout près
	var ws := 1e9
	for i in _near(p):
		var d := Vector2(i.pos.x - p.x, i.pos.z - p.z)
		var l := d.length()
		if l > i.radius or absf(i.pos.y - p.y) > 2.2 or but != "" and i.kind == but:
			continue
		var f := facing.dot(d / l) if l > 0.35 else 1.0
		var s := l - i.priority * 0.6 + (1.0 - f) * 0.55
		if l < 0.75 and f > 0.5 and i.kind in POSES:
			s -= 1.5                     # on est dessus et on le regarde : il se ramasse, puis il laisse la place à ce qui est derrière
		if i.kind == "habitant" and l < 1.6 and f > 0.6 and s < ws:
			ws = s
			who = i
		if i == keep:
			s -= HOLD
		if s < bs:
			bs = s
			res = i
	# quelqu'un se tient devant un arbre ou un rocher : c'est à lui que l'on s'adresse, même si le bouton disait déjà « Secouer »
	if who and res != who and res.priority <= 0 and ws < bs + HOLD:
		return who
	return res


func closest(p: Vector3, kind: String) -> Interactable:
	## La plus proche de ce genre, parmi celles que l'on atteint d'ici.
	var res: Interactable = null
	var bd := 1e9
	for i in _near(p):
		var l := Vector2(i.pos.x - p.x, i.pos.z - p.z).length()
		if i.kind == kind and l <= i.radius and l < bd:
			bd = l
			res = i
	return res


func nearest(p: Vector3, kind: String) -> Interactable:
	## La plus proche de ce genre sur toute l'île, même loin.
	var res: Interactable = null
	var bd := 1e9
	for i: Interactable in all():
		if i.kind == kind and i.enabled:
			var l := Vector2(i.pos.x - p.x, i.pos.z - p.z).length()
			if l < bd:
				bd = l
				res = i
	return res


func at_point(p: Vector3, tolerance := 0.9) -> Interactable:
	## Interaction la plus proche d'un point touché à l'écran.
	var res: Interactable = null
	var bd := 1e9
	for i in _near(p):
		var l := Vector2(i.pos.x - p.x, i.pos.z - p.z).length()
		var reach := maxf(tolerance, minf(i.radius, 1.5) * 0.75) + i.priority * 0.15
		if l < reach and l < bd:
			bd = l
			res = i
	return res


func pick(cam: Camera3D, screen: Vector2, ground: Vector3, tolerance: float) -> Interactable:
	## Interaction dont le dessin à l'écran passe le plus près du doigt.
	var res: Interactable = null
	var bd := tolerance
	for i in _near(ground):
		var span: Vector2 = {"arbre": Vector2(0.3, 1.9), "habitant": Vector2(0.2, 1.15), "porte": Vector2(-0.2, 0.7), "pierre": Vector2(0.2, 1.8), "telescope": Vector2(0.2, 1.1), "armoire": Vector2(-0.5, 0.9), "lit": Vector2(-0.1, 0.4)}.get(i.kind, Vector2(0.0, 0.25))
		var best_i := 1e9
		for k in 5:
			var w := i.pos + Vector3(0, lerpf(span.x, span.y, k / 4.0), 0)
			if cam.is_position_behind(w):
				continue
			best_i = minf(best_i, cam.unproject_position(w).distance_to(screen))
		best_i -= i.priority * 8.0
		if best_i < bd:
			bd = best_i
			res = i
	return res


func _near(p: Vector3) -> Array[Interactable]:
	var out: Array[Interactable] = []
	var k := _key(p)
	for x in range(-1, 2):
		for z in range(-1, 2):
			for i in _cells.get(k + Vector2i(x, z), []):
				if i.enabled and (only.is_empty() or i.kind in only):
					out.append(i)
	for i in _moving:
		if i.enabled and (only.is_empty() or i.kind in only):
			out.append(i)
	return out
