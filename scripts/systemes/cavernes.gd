class_name Cavernes
extends Systeme
## La grotte sous l'île : ce qui s'ouvre, ce qui se cueille, l'écho qui chante, les prismes qui se renvoient la lumière,
## et ce qui dort tout au fond. Ce qui est ouvert (passages, coffres) appartient à l'île (Jeu.monde.grotte) et se partage avec
## les amis ; ce que l'on y vit pour soi (salles vues, œuf, chanson du jour) appartient au joueur (Jeu.state.grotte).

const START := "seuil"
const DOORS := {"eboulis": 3, "fissure": 3, "raccourci": 1, "lune": 1, "echo": 1}      ## clé dans l'île -> coups ou gestes pour l'ouvrir
const WAYS := {"seuil>galerie": "eboulis", "seuil>secret_flair": "fissure", "seuil>cristaux": "raccourci", "cristaux>seuil": "raccourci", "cristaux>nid": "lune", "galerie>secret_echo": "echo"}
const SECRETS := ["secret_flair", "secret_echo", "secret_cascade"]
const GIFTS := {"secret_flair": ["geode_geante", 500], "secret_echo": ["carillon_lune", 600], "secret_cascade": ["vasque_lune", 700]}      ## coffre -> objet unique, piécettes
const CHESTS := {"secret_flair": "k_flair", "secret_echo": "k_echo", "secret_cascade": "k_cascade"}      ## coffre -> sa clé dans l'île : il s'ouvre une fois pour toutes
const HITS := 2                      ## coups de pioche qu'un cristal supporte chaque jour
const STEP := 45.0                   ## un prisme tourne d'un huitième de tour
const RIGHT := [3, 6, 2]             ## orientation qui convient, pour chaque prisme
const NOTES := [0.667, 0.75, 0.84, 1.0, 1.122]                         ## la gamme des cloches, de la plus grave à la plus aiguë
const BELLS := ["#4F7FE8", "#3FC0B0", "#8FD65E", "#F2B84B", "#F07A9E"]
const EGG := [["quartz", 4], ["champilune", 6], ["larme_lune", 1]]     ## ce qui réchauffe l'œuf, une chose après l'autre

var cave: Grotte                     ## la salle où l'on est, ou rien
var _lamp: OmniLight3D
var _hand: MeshInstance3D
var _things := {}                    ## élément affiché : « c0 », « m2 »… -> {node, i, shape}
var _blocks := {}                    ## passage fermé : clé -> {node, i, shape}
var _bells: Array[Dictionary] = []
var _tune: Array[int] = []           ## chanson en cours
var _heard := false
var _at := 0
var _heads: Array[Node3D] = []
var _beams: Array[MeshInstance3D] = []
var _push := 0.0
var _friend_lamps: Array[OmniLight3D] = []
var _drip := 4.0


# --- règles (sans affichage) -------------------------------------------------------------------------------------

static func reached() -> bool:
	## La grotte s'ouvre à un niveau donné ; qui y est déjà entré garde le passage.
	return Jeu.open("grotte") or not Jeu.guest() and not mine().salles.is_empty()


func sounds() -> Dictionary:
	## Ce que l'on entend : le lac et sa cascade, un peu de vent à l'entrée.
	if cave == null:
		return {}
	match cave.salle:
		"lac": return {"cascade": 0.50, "riviere": 0.16}
		"secret_cascade": return {"cascade": 0.26}
		"seuil": return {"vent": 0.14, "vagues": 0.05}
		"nid": return {"feu": 0.10}
	return {"riviere": 0.05}


static func world() -> Dictionary:
	return Jeu.monde.get_or_add("grotte", {})


static func mine() -> Dictionary:
	return Jeu.state.get_or_add("grotte", {"salles": [], "oeuf": 0})


static func opened(door: String) -> bool:
	return int(world().get(door, 0)) >= int(DOORS.get(door, 1))


static func way_open(from: String, to: String) -> bool:
	var k: String = WAYS.get(from + ">" + to, "")
	return k == "" or opened(k)


static func has_lamp() -> bool:
	return Jeu.has_tool("lampe") or Jeu.creative()


static func taken(key: String) -> int:
	return int(Jeu.monde.pris.get("grotte", {}).get(key, 0))


static func most(key: String) -> int:
	## Combien de fois par jour cet élément donne quelque chose. 0 : il n'existe pas.
	var s := key.get_slice(":", 0)
	var what := key.get_slice(":", 1)
	var f := Grotte.info(s)
	if f.is_empty() or what == "":
		return 0
	if what == "larme":
		return 1 if f.points.has("larme") else 0
	var n := what.substr(1)
	if not n.is_valid_int() or int(n) < 0:
		return 0
	match what.left(1):
		"c": return HITS if int(n) < f.cristaux.size() else 0
		"m": return 1 if int(n) < f.champis.size() else 0
	return 0


static func where(key: String) -> Vector2:
	## Place d'un élément dans sa salle.
	var f := Grotte.info(key.get_slice(":", 0))
	var what := key.get_slice(":", 1)
	var p: Array = f.points.larme if what == "larme" else (f.cristaux if what.left(1) == "c" else f.champis)[int(what.substr(1))]
	return Vector2(p[0], p[1])


static func loot(key: String, hit: int) -> Array:
	## Ce que donne un cristal : le même résultat sur tous les téléphones, ce jour-là.
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%d|%s|%d" % [int(Jeu.monde.graine), Clock.tour, key, hit])
	var s := key.get_slice(":", 0)
	var k := r.randf()
	if k < (0.10 if s in ["cristaux", "nid"] else 0.04):
		return ["cristal", 1]
	if s in ["cristaux", "nid", "secret_flair"]:
		return ["amethyste", 1 if k < 0.7 else 2] if k < 0.82 else ["quartz", 2]
	return ["quartz", 1 if k < 0.6 else 2] if k < 0.88 else ["amethyste", 1]


static func tune_of(day := -1) -> Array[int]:
	## La chanson de l'écho. Celle du passage ne dépend que de l'île ; ensuite, il en apprend une nouvelle chaque jour.
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|echo|%d" % [int(Jeu.monde.graine), day])
	var out: Array[int] = []
	for k in (4 if day < 0 else 5):
		var n := r.randi_range(0, 4)
		if k > 0 and n == out[-1]:
			n = (n + 1 + r.randi_range(0, 2)) % 5
		out.append(n)
	return out


static func prisms() -> Array[int]:
	var out: Array[int] = []
	for k in 3:
		out.append(int(world().get("p%d" % k, 0)) % 8)
	return out


static func _targets() -> Array[Vector2]:
	## Les prismes, puis la lentille de la porte.
	var P: Dictionary = Grotte.info("cristaux").points
	var out: Array[Vector2] = []
	for p: Array in P.prismes:
		out.append(Vector2(p[0], p[1]))
	out.append(Vector2(P.lentille[0], P.lentille[1]))
	return out


static func heading(k: int, turn: int) -> Vector2:
	## Direction du rayon qui sort du prisme k. La bonne orientation vise exactement le suivant.
	var t := _targets()
	var d := (t[k + 1] - t[k]).normalized()
	return d.rotated(deg_to_rad((turn - int(RIGHT[k])) * STEP))


static func beams(turns: Array[int]) -> Array:
	## Trajet de la lumière : [[départ, direction, prisme touché ou -1, longueur]…]. Le premier prisme est toujours éclairé.
	var t := _targets()
	var out := []
	var at := 0
	var seen := {}
	while at < 3 and not seen.has(at):
		seen[at] = true
		var d := heading(at, turns[at])
		var next := -1
		var far := 1e9
		for j in t.size():
			if j == at:
				continue
			var v := t[j] - t[at]
			var along := v.dot(d)
			if along > 0.4 and absf(v.cross(d)) < 0.26 and along < far:
				far = along
				next = j
		out.append([t[at], d, next, far])
		if next < 0:
			break
		at = next
	return out


static func solved(turns: Array[int]) -> bool:
	var b := beams(turns)
	return not b.is_empty() and b[-1][2] == 3


static func fair(key: String, old: int, new_: int, right: int) -> bool:
	## Ce qu'un ami peut changer dans la grotte de l'île : ouvrir, un coup à la fois, et tourner les prismes. Jamais refermer.
	if right < Protocole.Droit.RAMASSER:
		return false
	if DOORS.has(key) or key in CHESTS.values():
		return new_ == old + 1 and new_ <= int(DOORS.get(key, 1))
	return key in ["p0", "p1", "p2"] and new_ >= 0 and new_ < 8


static func beside(key: String, lieu: String) -> bool:
	## Depuis quelle salle peut-on toucher à cela ?
	var s := lieu.get_slice(":", 1)
	if not Grotte.is_cave(lieu):
		return false
	if key in ["p0", "p1", "p2", "lune", "raccourci"]:
		return s == "cristaux"
	if key in CHESTS.values():
		return CHESTS.get(s, "") == key
	return s == {"eboulis": "seuil", "fissure": "seuil", "echo": "galerie"}.get(key, "?")


static func egg_step() -> int:
	## 0 : pas encore trouvé ; 1 à 3 : ce qu'il attend ; 4 : prêt à éclore ; 5 : éclos.
	return int(mine().get("oeuf", 0))


static func secrets_found() -> int:
	return CHESTS.values().filter(func(k: String) -> bool: return opened(k)).size()


# --- entrer et sortir -------------------------------------------------------------------------------------------------

func _setup() -> void:
	_lamp = OmniLight3D.new()
	_lamp.name = "Lampe"
	_lamp.light_color = Color("#ffd9a0")
	_lamp.omni_range = 7.0
	_lamp.omni_attenuation = 1.05
	_lamp.visible = false
	add_child(_lamp)
	for k in 2:
		var l := OmniLight3D.new()
		l.light_color = Color("#ffd2a0")
		l.light_energy = 1.1
		l.omni_range = 4.6
		l.visible = false
		add_child(l)
		_friend_lamps.append(l)


func room_ready(r: Interieur) -> void:
	cave = r as Grotte
	_things.clear()
	_blocks.clear()
	_bells.clear()
	_heads.clear()
	_beams.clear()
	_tune.clear()
	_heard = false
	_at = 0
	_push = 0.0
	_show_lamp()
	if cave == null:
		return
	for to: String in cave.fiche.sorties:
		if to != "":
			_way(to)
	for k in cave.fiche.cristaux.size():
		_crystal(k)
	for k in cave.fiche.champis.size():
		_mushroom(k)
	match cave.salle:
		"seuil": _mural()
		"galerie": _choir()
		"lac": _lake()
		"cristaux": _mirrors()
		"nid": _nest()
	if cave.salle in SECRETS:
		_chest()
	cave.walk.build_grid()
	_visit()


func room_left() -> void:
	cave = null
	for id: int in main.share.friends:       # leur lampe reste dans la grotte, elle aussi
		var f: Ami = main.share.friends[id].get("noeud")
		var held: Node3D = f.avatar.skeleton.get_node_or_null("Lanterne/Lampe") if f and f.avatar else null
		if held:
			held.visible = false
	_things.clear()
	_blocks.clear()
	_bells.clear()
	_heads.clear()
	_beams.clear()
	_show_lamp()


func clear() -> void:
	room_left()


func _visit() -> void:
	## Première visite d'une salle : on la nomme, et elle compte.
	var m := mine()
	if cave.salle in m.salles:
		main.hud.toast(cave.fiche.nom, Style.icon("grotte"))
		return
	m.salles.append(cave.salle)
	Jeu.stat("salles_grotte")
	Jeu.gain(8 if cave.salle in SECRETS else 5)
	var words: String = {"seuil": "L'air sent la pluie et la pierre. Quelque part, une goutte compte les secondes.", "galerie": "Ils ont poussé sans soleil, alors ils en ont inventé un.",
		"lac": "L'eau est si calme que les étoiles de pierre s'y regardent.", "cristaux": "Chaque cristal garde un peu de lumière, au cas où.", "nid": "Il fait bon, ici. Presque comme sous une couverture.",
		"secret_flair": "Personne n'était venu depuis très, très longtemps.", "secret_echo": "L'écho garde ses plus belles chansons pour cette pièce.", "secret_cascade": "De ce côté, la cascade murmure au lieu de crier."}[cave.salle]
	main.news.push(cave.fiche.nom, Style.icon("grotte"), [[null, words]] + ([] if cave.salle in SECRETS else [[Style.icon("carte"), "Le plan de la grotte s'est complété"]]), Color(cave.fiche.couleurs[0]), 4.0)
	main.save()


func _drop(key: String, from: Dictionary) -> void:
	## Retire un élément affiché, son action et son obstacle.
	var t: Dictionary = from.get(key, {})
	if t.is_empty():
		return
	if t.get("i"):
		cave.inter.remove(t.i)
	if t.has("shape"):
		cave.walk.remove_shape(t.shape)
	if is_instance_valid(t.get("node")):
		t.node.queue_free()
	from.erase(key)
	main.refresh_action()


# --- la lampe -----------------------------------------------------------------------------------------------------------

func _show_lamp() -> void:
	var on := cave != null and has_lamp()
	_lamp.visible = on
	if on and _hand == null:
		_hand = _lantern(main.player.avatar)
	if _hand:
		_hand.visible = on


static func _lantern(a: Avatar) -> MeshInstance3D:
	## Une lampe d'explorateur dans la main gauche.
	var b := BoneAttachment3D.new()
	b.name = "Lanterne"
	a.skeleton.add_child(b)
	b.bone_name = "LeftHand"
	var mi := MeshInstance3D.new()
	mi.name = "Lampe"
	mi.mesh = Modeles.mesh("grotte_decor", "lanterne")
	mi.layers = 1 | 4
	mi.position = Vector3(0.012, -0.045, 0.02)
	for i in mi.mesh.get_surface_count():
		var sm := mi.mesh.surface_get_material(i)
		mi.set_surface_override_material(i, Grotte.glow() if sm and sm.resource_name == "lumineux" else Modeles.objet({"lueur_jour": 1.0}))
	b.add_child(mi)
	return mi


static func _hang(mi: MeshInstance3D, yaw: float, t: float) -> void:
	## Une anse pend toujours vers le bas.
	mi.global_rotation = Vector3(sin(t * 1.9) * 0.05, yaw, sin(t * 2.3) * 0.06)


func tick(delta: float) -> void:
	if cave == null:
		return
	_walk_through(delta)
	_drip -= delta
	if _drip <= 0.0:
		_drip = randf_range(2.6, 8.0)
		Son.play("goutte", randf_range(-22.0, -14.0), randf_range(0.82, 1.25))


func _process(_delta: float) -> void:
	if cave == null:
		for l in _friend_lamps:
			if l.visible:
				l.visible = false
		return
	var t := Time.get_ticks_msec() * 0.001
	var a := main.player.avatar
	if _lamp.visible:
		var side := main.player.global_basis * Vector3(0.24, 0.55, 0.16)
		_lamp.global_position = main.player.global_position + side
		_lamp.light_energy = 1.75 + 0.10 * sin(t * 7.0) + 0.06 * sin(t * 17.0)
		if _hand and is_instance_valid(a):
			_hang(_hand, main.player.global_rotation.y, t)
	var k := 0
	for id: int in main.share.friends:
		var f: Ami = main.share.friends[id].get("noeud")
		if f == null or f.avatar == null:
			continue
		var here := f.visible and f.lieu == cave.lieu
		var held: MeshInstance3D = f.avatar.skeleton.get_node_or_null("Lanterne/Lampe")
		if here and held == null:
			held = _lantern(f.avatar)
		if held:
			held.visible = here
			if here:
				_hang(held, f.global_rotation.y, t)
		if here and k < _friend_lamps.size():
			_friend_lamps[k].visible = true
			_friend_lamps[k].global_position = f.global_position + Vector3(0, 0.6, 0.2)
			k += 1
	for j in range(k, _friend_lamps.size()):
		_friend_lamps[j].visible = false


# --- passages -------------------------------------------------------------------------------------------------------------

func _way(to: String) -> void:
	## Un passage : le tunnel s'il est ouvert, sinon ce qui le bouche.
	var e: Array = cave.fiche.sorties[to]
	var o := Grotte.out_dir(e)
	var yaw := atan2(-o.x, -o.y)
	var at := cave.spot(e[0], e[1])
	var door: String = WAYS.get(cave.salle + ">" + to, "")
	var stand := cave.stand_at(e)
	if to == "secret_cascade" or cave.salle == "secret_cascade" and to == "lac":
		pass
	if door == "" or opened(door):
		var i := Interactable.make("tunnel", Grotte.ORIGIN + at + Vector3(o.x, 0, o.y) * 0.45 + Vector3(0, 0.7, 0), 1.25, _way_name(to), "grotte", {"vers": to}, 1)
		i.stand = stand
		_blocks[to] = {"i": cave.inter.add(i)}
		if door == "raccourci" and cave.salle == "cristaux":
			cave.put("rocher_rond", at + Vector3(o.y, 0, -o.x) * 1.75 - Vector3(o.x, 0, o.y) * 0.5 + Vector3(0, 0.82, 0), yaw + 0.9)
		elif door == "lune":
			cave.put("porte_lune", at + Vector3(o.y, 0, -o.x) * -1.92 + Vector3(0, 0.02, 0), yaw)
		return
	var n := int(world().get(door, 0))
	var node: MeshInstance3D
	var label := ""
	var icon := "pioche"
	match door:
		"eboulis":
			node = cave.put("eboulis_%d" % (3 - n), at + Vector3(o.x, 0, o.y) * 0.25, yaw)
			label = "Dégager l'éboulis"
		"fissure":
			node = cave.put("fissure", at - Vector3(o.x, 0, o.y) * 0.12, yaw)
			label = "Casser la paroi fendue"
		"raccourci":
			node = cave.put("rocher_rond", at + Vector3(o.x, 0, o.y) * 0.10 + Vector3(0, 0.82, 0), yaw)
			label = "Pousser la pierre"
			icon = "main"
		"lune":
			node = cave.put("porte_lune", at + Vector3(o.x, 0, o.y) * 0.05, yaw)
			label = "Regarder la porte"
			icon = "recherche"
		"echo":
			node = cave.put("rideau", at + Vector3(o.x, 0, o.y) * 0.12, yaw)
			label = "Écarter les racines"
			icon = "main"
	var i := Interactable.make("obstacle", Grotte.ORIGIN + at + Vector3(0, 0.8, 0), 1.45, label, icon, {"porte": door, "vers": to}, 1)
	i.stand = stand
	var c := Vector2(Grotte.ORIGIN.x + e[0], Grotte.ORIGIN.z + e[1]) + o * 0.30
	_blocks[to] = {"node": node, "i": cave.inter.add(i), "shape": cave.walk.add_box(c.x, c.y, 0.95, 0.42, yaw)}


func _way_name(to: String) -> String:
	if to == "secret_cascade" and to not in mine().salles:
		return "Derrière la cascade"
	return String(Grotte.info(to).nom)


func _walk_through(delta: float) -> void:
	## Marcher vers le fond d'un tunnel suffit pour passer dans la salle suivante.
	if main._busy or main.player.locked or main.player.stick.length() < 0.35:
		_push = 0.0
		return
	var p := main.player.pos2() - Vector2(Grotte.ORIGIN.x, Grotte.ORIGIN.z)
	for to: String in _blocks:
		if _blocks[to].i.kind != "tunnel":
			continue
		var e: Array = cave.fiche.sorties[to]
		var o := Grotte.out_dir(e)
		var q := p - Vector2(e[0], e[1])
		if q.dot(o) > 0.05 and absf(q.cross(o)) < 0.9 and main.player.dir.dot(o) > 0.45:
			_push += delta
			if _push > 0.16:
				_push = 0.0
				_go(to)
			return
	_push = 0.0


func _go(to: String) -> void:
	if not has_lamp() and to != START:
		main.player.stop_path()
		Son.play("refus", -8.0)
		var first := not Jeu.knows("lampe") or not Jeu.flag("grotte_noir")
		Jeu.set_flag("grotte_noir")
		Jeu.learn("lampe")
		var t := Besoins.sentence(Besoins.rows({"mat": Db.recettes.lampe.mat}))
		main._narrate(["Au-delà, il fait noir comme dans un encrier. Même les murs marchent à tâtons.", ("Tu as une idée : une lampe avec un cristal dedans. Tu as de quoi la fabriquer à l'établi !" if t == "" else "Une lampe avec un cristal dedans, voilà ce qu'il te faut. À l'établi. %s pour la fabriquer." % t)] if first else [
			"Sans lampe, on ne voit même pas ses pieds. %s" % ("Tu as de quoi la fabriquer à l'établi !" if t == "" else t + " pour la fabriquer, à l'établi.")])
		return
	main._go_in("grotte:" + to)


# --- ce qui se récolte -------------------------------------------------------------------------------------------------------

func _tint(k: int) -> Array:
	var c: Array = cave.fiche.couleurs
	var other: Array = [["#7A4FD6", "#E2C8FF"], ["#3E8FE0", "#C8F4FF"], ["#E0689E", "#FFDCEB"]][k % 3]
	return [Color(c[0]), Color(c[1])] if k % 4 != 3 else [Color(other[0]), Color(other[1])]


func _crystal(k: int) -> void:
	var key := "%s:c%d" % [cave.salle, k]
	if taken(key) >= HITS:
		return
	var c: Array = cave.fiche.cristaux[k]
	var col := _tint(k)
	var node := cave.put("cristal_%d" % int(c[2]), cave.spot(c[0], c[1], -0.02), deg_to_rad(c[3]), col[0], col[1], 1.25 if taken(key) == 0 else 0.85)
	var i := Interactable.make("cristal", Grotte.ORIGIN + cave.spot(c[0], c[1], 0.3), 1.15, "Extraire", "pioche", {"key": key, "k": k}, 2)
	cave.lights.put(key, Grotte.ORIGIN + cave.spot(c[0], c[1], 0.45), col[1], 0.55, 2.1, 1.0)
	_things["c%d" % k] = {"node": node, "i": cave.inter.add(i), "shape": cave.walk.add_circle(Grotte.ORIGIN.x + c[0], Grotte.ORIGIN.z + c[1], 0.24)}


func _mushroom(k: int) -> void:
	var key := "%s:m%d" % [cave.salle, k]
	if taken(key) >= 1:
		return
	var c: Array = cave.fiche.champis[k]
	var node := cave.put("champi_%d" % int(c[2]), cave.spot(c[0], c[1]), deg_to_rad(c[3]))
	var i := Interactable.make("champilune", Grotte.ORIGIN + cave.spot(c[0], c[1], 0.15), 1.05, "Cueillir", "main", {"key": key, "k": k}, 2)
	_things["m%d" % k] = {"node": node, "i": cave.inter.add(i)}


func act(i: Interactable) -> bool:
	match i.kind:
		"tunnel":
			_go(i.data.vers)
		"obstacle":
			_clear_way(i)
		"cristal":
			_mine(i)
		"champilune":
			_pick(i)
		"larme":
			_take_tear(i)
		"conque":
			_listen()
		"cloche":
			_strike(i.data.k)
		"prisme":
			_turn(i.data.k)
		"fresque":
			_look_at_mural()
		"plan_grotte":
			open_plan()
		"coffre_grotte":
			_open_chest(i)
		"nid":
			_warm()
		_:
			return false
	return true


func _allowed() -> bool:
	## Chez un ami, il faut son accord pour prendre ou ouvrir quoi que ce soit.
	if not Jeu.guest() or Jeu.right() >= Protocole.Droit.RAMASSER:
		return true
	Son.play("refus", -8.0)
	main.hud.toast("%s n'a pas ouvert la cueillette" % main.share.host_name, Style.icon("bouclier"))
	return false


func _count(key: String) -> void:
	Jeu.monde.pris.get_or_add("grotte", {})[key] = taken(key) + 1


func _mine(i: Interactable) -> void:
	if not _allowed() or main._lacks("pioche", "détacher un cristal"):
		return
	var key: String = i.data.key
	var got := loot(key, taken(key))
	if not Jeu.can_add(got[0]):
		main.hud.toast("Ton sac est plein", Style.icon("sac_dos"))
		return
	var k: int = i.data.k
	main._busy = true
	main.player.locked = true
	if await main.share.claim("grotte", key) <= 0 or taken(key) >= HITS or not _things.has("c%d" % k):
		main._free()
		return
	await main._use_tool("pioche", func() -> String:
		_count(key)
		Son.play("cristal", -3.0, randf_range(0.92, 1.1))
		var at := i.pos
		main.fx.burst("etoile", at + Vector3(0, 0.15, 0), 12)
		Jeu.add_item(got[0], int(got[1]))
		main._float_icon(Db.icon(got[0]), at + Vector3(0, 0.7, 0))
		Jeu.discover(got[0])
		Jeu.stat("cristaux", int(got[1]))
		Jeu.gain(2)
		_refresh("c%d" % k)
		return "")
	main.save()


func _pick(i: Interactable) -> void:
	if not _allowed():
		return
	if not Jeu.can_add("champilune"):
		main.hud.toast("Ton sac est plein", Style.icon("sac_dos"))
		return
	var key: String = i.data.key
	main._busy = true
	main.player.locked = true
	if await main.share.claim("grotte", key) > 0 and taken(key) < 1:
		main.player.avatar.play_action("pickup")
		await main._wait(0.36)
		_count(key)
		Son.play("cueillir", -4.0, 0.9)
		main.fx.burst("etoile", i.pos + Vector3(0, 0.2, 0), 7)
		Jeu.add_item("champilune", 1)
		Jeu.discover("champilune")
		Jeu.stat("champilunes")
		Jeu.gain(1)
		main._float_icon(Db.icon("champilune"), i.pos + Vector3(0, 0.6, 0))
		_refresh("m%d" % int(i.data.k))
		await main._wait(0.25)
	main._free()


func _refresh(t: String) -> void:
	## Un cristal entamé ou un champignon cueilli, ici ou par un ami.
	if cave == null:
		return
	cave.lights.drop("%s:%s" % [cave.salle, t])
	_drop(t, _things)
	if t == "larme":
		_tear()
	elif t.left(1) == "c":
		_crystal(int(t.substr(1)))
	else:
		_mushroom(int(t.substr(1)))


func refresh(key: String) -> void:
	## L'île a changé (un ami, l'hôte, un nouveau jour) : on remet la salle au propre si elle est affichée.
	if cave == null:
		return
	if key.contains(":"):
		if key.get_slice(":", 0) == cave.salle:
			_refresh(key.get_slice(":", 1))
	elif DOORS.has(key):
		for to: String in _blocks.keys():
			if WAYS.get(cave.salle + ">" + to, "") == key:
				_drop(to, _blocks)
				_way(to)
		cave.walk.build_grid()
	elif key in CHESTS.values():
		if CHESTS.get(cave.salle, "") == key and opened(key):
			_drop("coffre", _things)
	elif key in ["p0", "p1", "p2"] and cave.salle == "cristaux":
		_shine(false)


func friend_did(key: String, old: int) -> void:
	## Côté hôte : un ami vient d'ouvrir quelque chose. Ce que contenait un coffre rejoint la réserve de l'île.
	if key in CHESTS.values() and old < 1 and opened(key):
		var s: String = CHESTS.find_key(key)
		Jeu.add_item(GIFTS[s][0], 1, true)
	refresh(key)


func renew(_quiet := false) -> void:
	if cave == null:
		return
	for t: String in _things.keys():
		_drop(t, _things)
	for k in cave.fiche.cristaux.size():
		_crystal(k)
	for k in cave.fiche.champis.size():
		_mushroom(k)
	_tear()


# --- ouvrir un passage -------------------------------------------------------------------------------------------------------

func _clear_way(i: Interactable) -> void:
	var door: String = i.data.porte
	match door:
		"lune":
			main._narrate(["Une meule de pierre, un croissant de lune, et pas de poignée.", "Juste à côté, un cristal dans un anneau semble attendre quelque chose. De la lumière, peut-être."])
			return
		"echo":
			Son.play("refus", -10.0)
			main._narrate(["Les racines se resserrent, comme si elles boudaient.", "Près d'elles, une vieille coquille de pierre fredonne. On dit que l'écho n'ouvre qu'à ceux qui connaissent sa chanson."])
			return
	if not _allowed():
		return
	if door == "raccourci":
		if cave.salle != "cristaux":
			Son.play("refus", -8.0)
			main._narrate(["Tu pousses. Rien. Tu pousses plus fort. Toujours rien.", "La pierre est calée de l'autre côté. Il doit y avoir un autre chemin."])
			return
		await _roll(i)
		return
	if main._lacks("pioche", "dégager ce passage"):
		return
	await main._use_tool("pioche", func() -> String:
		if opened(door):
			return ""
		world()[door] = int(world().get(door, 0)) + 1
		main.share.hurry()
		Son.play("eboulis", -2.0, randf_range(0.92, 1.08))
		main.fx.burst("poussiere", i.pos - Vector3(0, 0.4, 0), 14)
		if not opened(door):
			refresh(door)
		return "")
	if opened(door):
		await _reveal(i, "La voie est libre" if door == "eboulis" else "Un passage secret !")
	main.save()


func _reveal(i: Interactable, words: String) -> void:
	## Le dernier bloc tombe : on montre le passage.
	main._busy = true
	main.player.locked = true
	var to: String = i.data.vers
	Son.play("eboulis", 0.0, 0.85)
	main.fx.burst("poussiere", i.pos, 26)
	refresh(i.data.porte)
	Jeu.stat("passages")
	Jeu.gain(12)
	main.fx.burst("etoile", i.pos + Vector3(0, 0.3, 0), 16)
	Son.play("quete", -4.0)
	main.hud.toast(words, Style.icon("grotte"))
	await main._wait(0.6)
	main._free()
	main.refresh_action()
	if to == "secret_flair":
		Jeu.stat("secrets_grotte")


func _roll(i: Interactable) -> void:
	## La grosse pierre roule sur le côté : le raccourci restera ouvert.
	main._busy = true
	main.player.locked = true
	main.player.face_toward(i.pos)
	main.player.avatar.play_action("shake")
	Son.play("rouler", -2.0)
	var node: Node3D = _blocks[i.data.vers].node
	var e: Array = cave.fiche.sorties[i.data.vers]
	var o := Grotte.out_dir(e)
	var side := Vector3(o.y, 0, -o.x)
	var tw := main.create_tween().set_parallel()
	tw.tween_property(node, "position", node.position + side * 1.75 - Vector3(o.x, 0, o.y) * 0.6, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT).set_delay(0.25)
	tw.tween_property(node, "rotation:z", node.rotation.z - 2.0, 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT).set_delay(0.25)
	await main._wait(1.9)
	world()["raccourci"] = 1
	main.share.hurry()
	Jeu.stat("passages")
	Jeu.gain(12)
	refresh("raccourci")
	Son.play("quete", -4.0)
	main.hud.toast("Un raccourci vers le vestibule", Style.icon("grotte"))
	main._free()
	main.save()


# --- l'écho et ses cloches -------------------------------------------------------------------------------------------------------

func _choir() -> void:
	var c: Array = cave.fiche.points.conque
	cave.put("conque", cave.spot(c[0], c[1], -0.05), deg_to_rad(c[2]))
	cave.lights.put("conque", Grotte.ORIGIN + cave.spot(float(c[0]) - 0.1, float(c[1]) + 0.8, 1.0), Color("#bdf6ff"), 0.34, 3.2, 1.0)
	cave.inter.add(Interactable.make("conque", Grotte.ORIGIN + cave.spot(c[0], c[1], 0.8), 1.65, "Écouter l'écho", "note", {}, 2))
	for k in cave.fiche.points.cloches.size():
		var b: Array = cave.fiche.points.cloches[k]
		var col := Color(BELLS[k])
		var node := cave.put("cloche", cave.spot(b[0], b[1], -0.02), k * 1.3, col, col.lerp(Color.WHITE, 0.55), b[2])
		cave.inter.add(Interactable.make("cloche", Grotte.ORIGIN + cave.spot(b[0], b[1], 0.6 * float(b[2])), 0.95 + 0.25 * float(b[2]), "Faire tinter", "note", {"k": k}, 1))
		_bells.append({"node": node, "col": col, "k": float(b[2])})


func _ring(k: int) -> void:
	## Une cloche tinte : son, lueur et rebond.
	if k >= _bells.size():
		return
	var b: Dictionary = _bells[k]
	Son.play("cloche_lune", -2.0, NOTES[k])
	var node: MeshInstance3D = b.node
	var m := node.get_surface_override_material(0) as ShaderMaterial
	var tw := main.create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("force", v), 3.4, 1.0, 0.75)
	tw.tween_property(node, "scale", Vector3.ONE * float(b.k), 0.45).from(Vector3(1.10, 0.86, 1.10) * float(b.k)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	main.fx.burst("etoile", node.global_position + Vector3(0, 0.75 * float(b.k), 0), 5)


func _song_due() -> bool:
	## Y a-t-il encore une chanson à apprendre aujourd'hui ?
	return not opened("echo") or int(mine().get("chant", 0)) != Clock.tour


func _listen() -> void:
	## L'écho chante : les cloches s'allument l'une après l'autre.
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	if not _song_due():
		Son.play("cloche_lune", -8.0, NOTES[2] * 0.5)
		main._free()
		main._narrate(["L'écho reprend son souffle. Il aura une nouvelle chanson dans %s." % Clock.after()])
		return
	_tune = tune_of(Clock.tour if opened("echo") else -1)
	_at = 0
	var mid := Grotte.ORIGIN + cave.spot(-0.6, -2.4, 0.4)
	main.cam.set_shot(mid + Vector3(0.6, 3.4, 5.4), mid, 46.0)
	await main._wait(0.8)
	for n in _tune:
		if cave == null:
			return
		_ring(n)
		await main._wait(0.62)
	_heard = true
	await main._wait(0.35)
	main.cam.clear_shot()
	main.hud.toast("À toi : fais tinter les %d cloches dans le même ordre" % _tune.size(), Style.icon("note"))
	main._free()


func _strike(k: int) -> void:
	main._busy = true
	main.player.locked = true
	main.player.avatar.play_action("pickup")
	await main._wait(0.18)
	_ring(k)
	await main._wait(0.22)
	if _heard and _song_due():
		if _tune[_at] == k:
			_at += 1
			if _at >= _tune.size():
				await _sung()
				return
		else:
			_at = 0
			if _tune[0] == k:
				_at = 1
			await main._wait(0.25)
			Son.play("rate", -8.0)
			main.hud.toast("Presque ! On reprend au début. L'écho veut bien rechanter", Style.icon("note"))
	main._free()


func _sung() -> void:
	## La chanson est juste.
	_heard = false
	await main._wait(0.35)
	for n in _tune:
		_ring(n)
		await main._wait(0.16)
	if not opened("echo"):
		if not _allowed():
			main._free()
			return
		world()["echo"] = 1
		main.share.hurry()
		var node: Node3D = _blocks["secret_echo"].node
		var at := Grotte.ORIGIN + node.position
		main.cam.set_shot(at + Vector3(0.4, 2.0, 4.2), at + Vector3(0, 0.9, 0), 44.0)
		await main._wait(0.9)
		Son.play("racines", -2.0)
		var tw := main.create_tween().set_parallel()
		tw.tween_property(node, "position:y", node.position.y + 1.7, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(node, "scale:x", 0.55, 1.2).set_trans(Tween.TRANS_QUAD)
		await main._wait(1.35)
		mine()["chant"] = Clock.tour
		refresh("echo")
		main.fx.burst("etoile", at + Vector3(0, 1.0, 0), 24)
		Son.play("bravo", -3.0)
		Jeu.stat("chansons")
		Jeu.stat("passages")
		Jeu.stat("secrets_grotte")
		Jeu.gain(25)
		await main._wait(1.2)
		main.cam.clear_shot()
		main.hud.toast("L'écho t'ouvre sa chambre", Style.icon("grotte"))
	else:
		mine()["chant"] = Clock.tour
		Son.play("bravo", -4.0)
		main.fx.burst("etoile", main.player.global_position + Vector3(0, 1.2, 0), 18)
		Jeu.stat("chansons")
		Jeu.gain(8)
		Jeu.add_item("champilune", 2)
	main._free()
	main.save()


# --- les prismes et la porte de lune -------------------------------------------------------------------------------------------------

const HEAD := 0.86                   ## hauteur des rayons au-dessus du pied des prismes


func _mirrors() -> void:
	var P: Dictionary = cave.fiche.points
	for k in P.prismes.size():
		var p: Array = P.prismes[k]
		cave.put("prisme_socle", cave.spot(p[0], p[1]))
		var head := cave.put("prisme_tete", cave.spot(p[0], p[1], 0.86))
		_heads.append(head)
		cave.lights.put("prisme%d" % k, Grotte.ORIGIN + cave.spot(p[0], float(p[1]) + 0.3, 1.5), Color("#cfe6ff"), 0.0, 3.4, 1.0)
		cave.inter.add(Interactable.make("prisme", Grotte.ORIGIN + cave.spot(p[0], p[1], 0.8), 1.25, "Tourner le prisme", "tourner", {"k": k}, 2))
	cave.put("lentille", cave.spot(P.lentille[0], P.lentille[1]), 0.0)
	# le puits de lumière qui tombe toujours sur le premier prisme
	var first := cave.spot(P.prismes[0][0], P.prismes[0][1], 1.15)
	var shaft := _beam()
	(shaft.material_override as ShaderMaterial).set_shader_parameter("couleur", Color("#ffeec0"))
	_aim_beam(shaft, first + Vector3(-0.35, 4.6, -0.5), first, 0.62)
	_shine(false)


func _beam() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rayon.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cave.add_child(mi)
	return mi


func _aim_beam(mi: MeshInstance3D, a: Vector3, b: Vector3, wide: float) -> void:
	## Tend une lame de lumière entre deux points, tournée vers la caméra autant que possible.
	var d := b - a
	var y := d.normalized()
	var face := Vector3(0, 0.75, 1).normalized()
	var x := y.cross(face).normalized()
	var z := x.cross(y)
	mi.transform = Transform3D(Basis(x * wide, y * d.length(), z), (a + b) * 0.5)
	(mi.material_override as ShaderMaterial).set_shader_parameter("longueur", d.length())


func _shine(fresh: bool) -> void:
	## Recalcule le trajet de la lumière d'après l'orientation des prismes.
	var turns := prisms()
	for k in _heads.size():
		var d := heading(k, turns[k])
		var yaw := atan2(d.x, d.y)
		if fresh:
			main.create_tween().tween_property(_heads[k], "rotation:y", _heads[k].rotation.y + wrapf(yaw - _heads[k].rotation.y, -PI, PI), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_heads[k].rotation.y = yaw
	for b in _beams:
		b.queue_free()
	_beams.clear()
	for k in 3:
		cave.lights.set_energy("prisme%d" % k, 0.0, 1.0)
	var way := beams(turns)
	for l: Array in way:
		var from: Vector2 = l[0]
		var to: Vector2 = from + (l[1] as Vector2) * float(l[3])
		if int(l[2]) < 0:
			to = _wall_after(from, l[1])
		var k := _targets().find(from)
		cave.lights.set_energy("prisme%d" % k, 1.1, 1.0)
		var mi := _beam()
		var h := 1.17
		_aim_beam(mi, cave.spot(from.x, from.y, h), cave.spot(to.x, to.y, h if int(l[2]) >= 0 else 1.0), 0.34)
		_beams.append(mi)


func _wall_after(p: Vector2, d: Vector2) -> Vector2:
	var w := cave.walk as GrotteWalk
	var o := Vector2(Grotte.ORIGIN.x, Grotte.ORIGIN.z)
	var t := 0.6
	while t < 20.0 and w.away(o + p + d * t) > -0.12:
		t += 0.12
	return p + d * t


func _turn(k: int) -> void:
	if opened("lune"):
		main.hud.toast("La porte de lune est ouverte pour de bon", Style.icon("grotte"))
		return
	if not _allowed():
		return
	main._busy = true
	main.player.locked = true
	main.player.avatar.play_action("pickup")
	await main._wait(0.15)
	world()["p%d" % k] = (prisms()[k] + 1) % 8
	main.share.hurry()
	Son.play("cristal", -6.0, 0.8 + 0.12 * k)
	_shine(true)
	await main._wait(0.38)
	if solved(prisms()):
		await _open_moon()
	main._free()


func _open_moon() -> void:
	## La lumière touche la lentille : la meule roule, et l'air chaud sort.
	world()["lune"] = 1
	main.share.hurry()
	var node: Node3D = _blocks["nid"].node
	var at := Grotte.ORIGIN + node.position
	main.cam.set_shot(at + Vector3(1.6, 2.4, 5.6), at + Vector3(0.4, 0.9, 0), 46.0)
	Son.play("magie", -3.0)
	await main._wait(1.3)
	Son.play("rouler", 0.0, 0.85)
	var tw := main.create_tween().set_parallel()
	tw.tween_property(node, "position:x", node.position.x - 1.92, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "rotation:z", node.rotation.z + 1.9, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await main._wait(2.1)
	refresh("lune")
	main.fx.burst("etoile", at + Vector3(0, 1.0, 0), 30)
	Son.play("bravo", -2.0)
	Jeu.stat("passages")
	Jeu.stat("prismes")
	Jeu.gain(35)
	await main._wait(1.1)
	main.cam.clear_shot()
	main.news.push("La porte de lune est ouverte", Style.icon("grotte"), [[null, "Un souffle tiède en sort. Ça sent la pierre chaude et le lait."]], Color("#9f86e8"), 4.0)
	main.save()


# --- le lac ------------------------------------------------------------------------------------------------------------------------------

func _lake() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(16.0, 9.6)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lac_grotte.gdshader")
	mi.material_override = m
	mi.position = Vector3(0.8, -0.15, -1.6)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cave.add_child(mi)
	var c: Array = cave.fiche.points.cascade
	cave.put("cascade", Vector3(c[0], -0.12, c[1]))
	cave.lights.put("cascade", Grotte.ORIGIN + Vector3(c[0], 1.6, float(c[1]) + 1.2), Color("#a8ecff"), 1.0, 4.4, 1.0)
	_tear()


func _tear() -> void:
	## La larme de lune : une seule par jour, sur l'îlot.
	if cave.salle != "lac" or taken("lac:larme") >= 1:
		return
	var p: Array = cave.fiche.points.larme
	var at := cave.spot(p[0], p[1], 0.32)
	var node := MeshInstance3D.new()
	node.mesh = Modeles.mesh("grotte_sac", "larme_lune")
	node.position = at
	node.scale = Vector3.ONE * 1.5
	cave.add_child(node)
	var glow := Grotte.glow(Color("#b9d4ff"), Color("#f7fbff"), node.mesh.get_aabb().size.y)
	glow.set_shader_parameter("plein", 0.62)
	node.material_override = glow
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "position:y", at.y + 0.10, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "position:y", at.y, 1.6).set_trans(Tween.TRANS_SINE)
	cave.lights.put("lac:larme", Grotte.ORIGIN + at + Vector3(0, 0.25, 0), Color("#e6f4ff"), 0.9, 2.8, 1.0)
	_things["larme"] = {"node": node, "i": cave.inter.add(Interactable.make("larme", Grotte.ORIGIN + at, 1.15, "Prendre la larme de lune", "etoile", {"key": "lac:larme"}, 3))}


func _take_tear(i: Interactable) -> void:
	if not _allowed():
		return
	if not Jeu.can_add("larme_lune"):
		main.hud.toast("Ton sac est plein", Style.icon("sac_dos"))
		return
	main._busy = true
	main.player.locked = true
	if await main.share.claim("grotte", i.data.key) > 0 and taken(i.data.key) < 1:
		_count(i.data.key)
		_refresh("larme")
		var first := Jeu.discover("larme_lune")
		Jeu.add_item("larme_lune", 1, true)
		Jeu.stat("larmes")
		Jeu.gain(6)
		if first:
			await main.celebrate("larme_lune", "", true)
		else:
			main.player.avatar.play_action("pickup")
			Son.play("prise", -4.0)
			main._float_icon(Db.icon("larme_lune"), i.pos + Vector3(0, 0.6, 0))
			main.hud.toast("Une larme de lune", Db.icon("larme_lune"))
			await main._wait(0.5)
	main._free()
	main.save()


# --- la fresque et les coffres --------------------------------------------------------------------------------------------------------------

func _mural() -> void:
	## Au fond du vestibule, une histoire peinte dont il manque des morceaux ; et le plan de la grotte.
	var p: Array = cave.fiche.points.fresque
	var at := cave.spot(p[0], p[1], 0.0)
	var slab := cave.put("fresque", at)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fresque.gdshader")
	m.set_shader_parameter("image", load("res://assets/textures/fresque.png"))
	m.set_shader_parameter("roche", load("res://assets/textures/roche.png"))
	for k in 3:
		m.set_shader_parameter("morceau_%d" % k, 1.0 if opened(CHESTS[SECRETS[k]]) else 0.0)
	for i in slab.mesh.get_surface_count():
		var sm := slab.mesh.surface_get_material(i)
		if sm and sm.resource_name == "image":
			slab.set_surface_override_material(i, m)
	cave.lights.put("fresque", Grotte.ORIGIN + at + Vector3(0, 1.3, 1.1), Color("#ffe6b8"), 0.40 + 0.14 * secrets_found(), 3.6, 1.0)
	var i := Interactable.make("fresque", Grotte.ORIGIN + at + Vector3(0, 0.7, 0.25), 1.95, "Regarder la fresque", "livre", {}, 1)
	i.stand = Vector2(Grotte.ORIGIN.x + float(p[0]) + 1.15, Grotte.ORIGIN.z + float(p[1]) + 1.25)      # un peu de côté : on ne la cache pas
	cave.inter.add(i)


func _look_at_mural() -> void:
	Son.play("ui_ouvrir", -6.0)
	main._open_panel(FresquePanel.new())
	# complète pour la première fois : le village offre une statue, une seule pour l'île
	if secrets_found() == SECRETS.size() and not Jeu.flag("fresque") and not Jeu.guest():
		Jeu.set_flag("fresque")
		Jeu.gain(40)
		Jeu.stat("fresques")
		Courrier.deliver("aubin", "La fresque de la grotte", "Tu as retrouvé les trois morceaux !\n\nJ'ai relu trois fois ta description, et j'ai regardé le sol sous mes pattes d'un autre œil. Il est tiède, tu sais.\n\nLes villageois se sont cotisés pour cette statue. Pose-la où tu veux, mais qu'elle voie la mer.", "statue_dragon")
	main._refresh_goal()


func _chest() -> void:
	var p: Array = cave.fiche.points.coffre
	var at := cave.spot(p[0], p[1])
	var full := not opened(CHESTS[cave.salle])
	var mi := Modeles.show("coffre_tresor")
	mi.position = at
	cave.add_child(mi)
	cave.lights.put("coffre", Grotte.ORIGIN + at + Vector3(0, 1.35, 1.25), Color("#ffe0a0"), 0.42 if full else 0.16, 3.4, 1.0)
	if full:
		_things["coffre"] = {"i": cave.inter.add(Interactable.make("coffre_grotte", Grotte.ORIGIN + at + Vector3(0, 0.4, 0.2), 1.35, "Ouvrir le coffre", "cadeau", {}, 3))}


func _open_chest(i: Interactable) -> void:
	## Un coffre s'ouvre une fois pour toutes : un objet que l'on ne trouve que là, pour l'île, des piécettes pour celui qui
	## l'ouvre, et un morceau de la fresque.
	if not _allowed():
		return
	var g: Array = GIFTS[cave.salle]
	var key: String = CHESTS[cave.salle]
	main._busy = true
	main.player.locked = true
	main.player.face_toward(i.pos)
	main.player.avatar.play_action("pickup")
	Son.play("cadeau", -3.0)
	await main._wait(0.5)
	if opened(key):
		main._free()                         # un ami a été plus rapide
		refresh(key)
		return
	world()[key] = 1
	main.share.hurry()
	refresh(key)
	main.fx.burst("etoile", i.pos + Vector3(0, 0.5, 0), 24)
	if not Jeu.guest():
		Jeu.add_item(g[0], 1, true)          # chez un ami, c'est l'hôte qui le range dans la réserve de l'île
	Jeu.earn(int(g[1]))
	Jeu.stat("coffres")
	Jeu.gain(30)
	await main.celebrate(g[0], "", true)
	main._free()
	main.news.push("Un morceau de la fresque", Style.icon("grotte"), [[Style.icon("songe"), "%d piécettes" % int(g[1])], [Db.icon(g[0]), Db.item_name(g[0])], [Style.icon("livre"), "%d morceau%s sur 3. Va voir la fresque du vestibule." % [secrets_found(), "x" if secrets_found() > 1 else ""]]], Style.SOLEIL, 4.5)
	main.save()


# --- le nid ------------------------------------------------------------------------------------------------------------------------------------

func _nest() -> void:
	var p: Array = cave.fiche.points.nid
	var at := cave.spot(p[0], p[1])
	cave.put("nid", at)
	cave.lights.put("nid", Grotte.ORIGIN + at + Vector3(0, 1.1, 0.8), Color("#ffb070"), 1.5, 4.6, 1.0, true)
	if egg_step() >= 5:
		return
	if egg_step() == 0:
		mine()["oeuf"] = 1
		Jeu.stat("oeuf_trouve")
	var egg := cave.put("oeuf", at + Vector3(0, 0.10, 0), 0.4, Color.WHITE, Color.WHITE, 1.35)
	egg.rotation.z = 0.10
	_things["oeuf"] = {"node": egg, "i": cave.inter.add(Interactable.make("nid", Grotte.ORIGIN + at + Vector3(0, 0.5, 0.4), 1.75, "Réchauffer l'œuf", "coeur", {}, 3))}
	_wobble()


func _wobble() -> void:
	## Plus il a chaud, plus il remue.
	var t: Dictionary = _things.get("oeuf", {})
	if t.is_empty() or not is_instance_valid(t.node):
		return
	var egg: Node3D = t.node
	var k := egg_step()
	var tw := egg.create_tween().set_loops()
	tw.tween_interval(maxf(0.5, 4.2 - k * 1.0))
	for a: float in [0.05, -0.05, 0.03, 0.0]:
		tw.tween_property(egg, "rotation:z", 0.10 + a * (0.6 + k * 0.6), 0.09)


func _warm() -> void:
	## Trois choses réchauffent l'œuf, l'une après l'autre. Puis il éclot, et l'on choisit son nom.
	if Jeu.flag("dragonnet") or egg_step() >= 5:
		return
	var step := egg_step()
	if step >= 4:
		await _hatch()
		return
	var want: Array = EGG[step - 1]
	var have := Jeu.total(want[0])
	var words: Array = [["Un œuf ! Il est grand comme une citrouille, et couvert d'étoiles.", "Il est à peine tiède. Des quartz gardent la chaleur : %d autour de lui, et il serait mieux." % int(want[1])], ["L'œuf a remué. Il renifle, de l'intérieur.", "On dirait qu'il a faim de lumière. %d champilunes feraient un joli nid qui brille." % int(want[1])], ["Il tape. Trois petits coups, puis plus rien.", "Il ne lui manque qu'une chose : un peu de lune. Il en tombe une larme par jour, sur l'îlot du lac."]][step - 1]
	if have < int(want[1]) and not Jeu.creative():
		Son.play("ronron", -8.0, 1.3)
		main._narrate(words + ["Il te manque %s." % ("%d × %s" % [int(want[1]) - have, Db.item_name(want[0]).to_lower()])])
		return
	main._ask(words[1], [{"t": "Donner %s" % ("%d × %s" % [int(want[1]), Db.item_name(want[0]).to_lower()])}, {"t": "Pas maintenant"}], func(k: int) -> void:
		if k == 0:
			_give(want))


func _give(want: Array) -> void:
	if not Jeu.creative() and not Jeu.use(want[0], int(want[1])):
		return
	main._busy = true
	main.player.locked = true
	main.player.avatar.play_action("give")
	await main._wait(0.45)
	var at: Vector3 = _things.oeuf.node.global_position
	main._float_icon(Db.icon(want[0]), at + Vector3(0, 0.9, 0))
	main.fx.burst("coeur", at + Vector3(0, 0.6, 0), 8)
	main.fx.burst("etoile", at + Vector3(0, 0.6, 0), 12)
	Son.play("ronron", -2.0, 1.2)
	mine()["oeuf"] = egg_step() + 1
	Jeu.stat("chaleurs")
	Jeu.gain(12)
	_wobble()
	await main._wait(0.9)
	main._free()
	main.save()
	if egg_step() >= 4:
		await _hatch()
	else:
		main.hud.toast(["", "", "L'œuf a remué !", "Quelque chose tape, à l'intérieur"][egg_step()], Style.icon("coeur"))


func _hatch() -> void:
	main._busy = true
	main.player.locked = true
	var egg: Node3D = _things.oeuf.node
	var at := egg.global_position
	# de profil, du côté où le joueur ne cache pas l'œuf
	var side := -1.0 if main.player.global_position.x > at.x else 1.0
	main.cam.set_shot(at + Vector3(side * 2.1, 1.25, 1.9), at + Vector3(0, 0.38, 0.1), 40.0)
	main.player.face_toward(at)
	await main._wait(0.8)
	for k in 5:
		Son.play("oeuf_craque", -4.0 + k, 0.9 + 0.08 * k)
		var tw := main.create_tween()
		for a: float in [0.10, -0.10, 0.05, 0.0]:
			tw.tween_property(egg, "rotation:z", 0.10 + a * (1.0 + k * 0.3), 0.07)
		await main._wait(0.62 - 0.07 * k)
	main.fx.burst("etoile", at + Vector3(0, 0.4, 0), 40)
	Son.play("bravo", 0.0)
	_drop("oeuf", _things)
	var baby := Bete.make("dragonnet", Compagnons.colors_of({"p": Compagnons.fiche("dragonnet").robe[0], "v": Compagnons.fiche("dragonnet").robe[1], "c": 0}), 1.0)
	cave.add_child(baby)
	baby.position = at - Grotte.ORIGIN
	baby.rotation.y = 0.25
	baby.joy = 1.0
	baby.hop(3)
	Son.play("ronron", -2.0, 1.4)
	mine()["oeuf"] = 5
	Jeu.set_flag("dragonnet")
	Jeu.stat("dragonnets")
	Jeu.gain(60)
	main.save()
	await main._wait(1.8)
	main.cam.clear_shot()
	main._free()
	main.pets.open_gift("dragonnet", func() -> void:
		if is_instance_valid(baby):
			baby.queue_free())


# --- le plan ----------------------------------------------------------------------------------------------------------------------------------

func open_plan() -> void:
	Son.play("ui_ouvrir", -6.0)
	main._open_panel(PlanGrottePanel.new(cave.salle if cave else ""))


static func hint() -> String:
	## Un mot sur ce qui attend, sans tout dire.
	var seen: Array = mine().salles
	if not has_lamp():
		return "Il fait noir plus loin. Une lampe serait utile"
	if not opened("eboulis"):
		return "Un éboulis bouche la galerie. Une pioche en viendrait à bout"
	if "cristaux" in seen and not opened("lune"):
		return "La lumière doit rebondir d'un prisme à l'autre, jusqu'à la lentille"
	if "galerie" in seen and not opened("echo"):
		return "L'écho chante. Il aimerait que quelqu'un chante avec lui"
	if "nid" in seen and egg_step() < 5:
		return "Un œuf attend un peu de chaleur, tout au fond"
	if "seuil" in seen and "secret_flair" not in seen:
		return "À l'ouest du vestibule, la roche sonne creux"
	if "lac" in seen and "secret_cascade" not in seen:
		return "La cascade du lac cache peut-être quelque chose"
	return "" if seen.size() >= Grotte.NAMES.size() else "Il reste des salles à découvrir"
