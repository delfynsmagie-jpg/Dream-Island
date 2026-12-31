class_name Garage
extends Systeme
## Ton garage, à bâtir où l'on veut : chaque véhicule y a son plateau, on le regarde, on le repeint, et l'on repart avec lui.
## De dehors, on en voit trois par la grande porte. Chez un ami en visite, ce sont les siens. (Le « garage » des fichiers est la boutique
## de Ventôse ; celui-ci s'y appelle « remise ».)

const LIEU := "remise"
const RANG := ["voiture", "moto", "tandem", "nuage", "velo", "trottinette", "skateboard", "roller"]      ## du plus voyant au plus petit
const PETITS := ["velo", "trottinette", "skateboard", "roller"]

var _seen := []                      ## ce que montre la grande porte
var _front: Array[Node3D] = []
var _shown: Array[Node3D] = []       ## dedans, plateaux et véhicules
var _spots: Array = []
var _cloud: Node3D
var _t := 0.0
var _wave := 0.0


static func where() -> String:
	## Le numéro du garage dans l'île, « » s'il n'y en a pas encore, ou s'il est en chantier.
	for id: String in Jeu.home.get("batiments", {}):
		if Jeu.home.batiments[id].b == LIEU and not Batiments.building(Jeu.home.batiments[id]):
			return id
	return ""


static func visiting() -> bool:
	## En visite chez un ami : on regarde ses véhicules, on n'y touche pas.
	return Jeu.guest() and not Jeu.partner()


static func fleet() -> Dictionary:
	## Ce qui est rangé là : {véhicule: couleur}. Le bateau est au ponton, l'avion et l'hélicoptère à l'aéroport.
	if visiting():
		var g: Variant = Jeu.home.get("garage", {})
		var out := {}
		for id: String in RANG:
			if g is Dictionary and g.has(id):
				out[id] = int(g[id])
		return out
	var mine := {}
	for id: String in Vehicules.wheels():
		mine[id] = Vehicules.color_of(id)
	return mine


static func how(id: String) -> String:
	## Comment avoir celui qui manque.
	match id:
		"voiture", "moto":
			return "Elle se gagne au Circuit Étincelle, avec %d victoires. Tu en as %d" % [Rollers.CENT, mini(int(Rollers.book(id).victoires), Rollers.CENT)]
		"nuage":
			return "Un cadeau du Grand Soleil, tout en haut du Monde des Nuages"
	var v: Dictionary = Db.vehicules[id]
	var lock := Vehicules.locked(id)
	return "Chez Ventôse, au niveau %d : %d piécettes" % [lock, int(v.prix)] if lock > 0 else "Chez Ventôse : %d piécettes" % int(v.prix)


# --- vu de dehors ------------------------------------------------------------------------------------------------------------------

func world_ready() -> void:
	_seen = []


func clear() -> void:
	_seen = []
	_front.clear()                       # partis avec leur bâtiment


func tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or main.inside:
		return
	_t = 0.6
	var id := where() if main.data.id() == "" and not Jeu.in_town() else ""
	var node: Node3D = main.batiments.nodes.get(id, {}).get("node") if id != "" else null
	var f := fleet()
	var now := [node.get_instance_id() if node else 0, f, Vehicules.current(), Vehicules.riding_now(main)]
	if now == _seen:
		return
	_seen = now
	for n in _front:
		if is_instance_valid(n):
			n.queue_free()
	_front.clear()
	if node:
		_fill(node, f)


func _fill(node: Node3D, f: Dictionary) -> void:
	## Le plus beau au milieu, deux petits de chaque côté. Celui que l'on conduit n'est pas là, évidemment.
	var l: Array = RANG.filter(func(k: String) -> bool: return f.has(k) and k != String(_seen[3]))
	if l.is_empty():
		return
	var mid: String = l[0]
	var sides: Array = PETITS.filter(func(k: String) -> bool: return l.has(k) and k != mid).slice(0, 2)
	_park(node, mid, int(f[mid]), Vector3(0, 0.04, 1.42 if mid == "voiture" else 1.30), 0.0)
	for k in sides.size():
		_park(node, sides[k], int(f[sides[k]]), Vector3(-1.12 if k == 0 else 1.08, 0.04, 1.35 if k == 0 else 1.55), 0.12 if k == 0 else -0.14)


func _park(node: Node3D, id: String, color: int, at: Vector3, turn: float) -> void:
	var n := Vehicules.model(id, color)
	n.position = at
	n.rotation.y = turn
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.visibility_range_end = 46.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(n)
	_front.append(n)


# --- dedans --------------------------------------------------------------------------------------------------------------------------

func room_ready(r: Interieur) -> void:
	room_left()
	if r == null or r.lieu != LIEU:
		return
	var f := fleet()
	for p: Array in r.plan.get("places", []):
		var id: String = p[0]
		var here := f.has(id)
		if visiting() and not here:
			continue
		var at := Interieur.ORIGIN + Vector3(p[1], 0, p[2])
		var stand := MeshInstance3D.new()
		stand.mesh = Modeles.mesh("remise", "plateau" if here else "plateau_vide")
		stand.material_override = Modeles.objet({"lueur_jour": 0.62, "lueur_force": 0.95})
		stand.scale = Vector3(p[3], 1.0, p[3])
		stand.position = at
		stand.rotation.y = deg_to_rad(p[4])
		main.add_child(stand)
		_shown.append(stand)
		var n := Vehicules.model(id, int(f.get(id, 0)))
		n.position = at + Vector3(0, 0.09 + (0.10 if id == "nuage" else 0.0), 0)
		n.rotation.y = deg_to_rad(p[4])
		main.add_child(n)
		_shown.append(n)
		if id == "nuage":
			_cloud = n
		if not here:
			_fade(n)
		var v: Dictionary = Db.vehicules[id]
		var i := Interactable.make("place_garage", at + Vector3(0, 0.5, 0), float(p[3]) + 0.80, String(v.nom) if here else "%s : pas encore" % v.nom, Vehicules.ICONS[id] if here else "verrou", {"id": id, "la": here}, 1)
		r.inter.add(i)
		_spots.append([r, i])


static func _fade(n: Node3D) -> void:
	## Pas encore à nous : une silhouette, pour donner envie.
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.80, 0.78, 1.0, 0.30)
	for k: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		k.material_override = m
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func room_left() -> void:
	for n in _shown:
		if is_instance_valid(n):
			n.queue_free()
	_shown.clear()
	for s: Array in _spots:
		if is_instance_valid(s[0]):
			s[0].inter.remove(s[1])
	_spots.clear()
	_cloud = null


func _process(delta: float) -> void:
	if is_instance_valid(_cloud):
		_wave += delta
		_cloud.position.y = 0.19 + sin(_wave * 1.6) * 0.035


func act(i: Interactable) -> bool:
	if i.kind != "place_garage":
		return false
	var id: String = i.data.id
	if visiting() and i.data["la"]:
		# toute son île est à nous le temps de la visite : ses véhicules aussi. On ne les repeint pas, c'est tout.
		main._ask("%s te prête %s. On sort avec ?" % [main.share.host_name if main.share.host_name != "" else "Ton ami", String(Db.vehicules[id].nom).to_lower()], [{"t": "Oui, en route !"}, {"t": "Pas maintenant"}], func(k: int) -> void:
			if k == 0:
				Vehicules.store().a[id] = int(fleet().get(id, 0))
				leave(id))
	elif visiting():
		Son.play("ui_ouvrir", -8.0)
		main.hud.toast("C'est à %s. On regarde avec les yeux" % main.share.host_name if main.share.host_name != "" else "On regarde avec les yeux", Style.icon(Vehicules.ICONS[id]))
	elif not i.data["la"]:
		Son.play("refus", -9.0)
		main.hud.toast(how(id), Style.icon(Vehicules.ICONS[id]))
	else:
		Son.play("ui_ouvrir", -6.0)
		var p := VehiculesPanel.new(id, true)
		p.taken.connect(leave)
		p.closed.connect(func() -> void:
			if main.inside and main.room:
				room_ready(main.room))
		main._open_panel(p)
	return true


func leave(id: String) -> void:
	## « Sortir avec » : la grande porte s'ouvre, et l'on est déjà en selle.
	Vehicules.store().choix = id
	for k in 60:                         # la fenêtre finit de se fermer
		if main.mode == Main.Mode.JEU and not main._busy and main.panel == null:
			break
		await main.get_tree().process_frame
	if not main.inside:
		return
	main._go_out("")
	for k in 200:
		if main.mode == Main.Mode.JEU and not main._busy and not main.inside:
			break
		await main.get_tree().process_frame
	if not main.inside and not main.wheels.riding():
		main.wheels.toggle(id)
		Jeu.stat("sorties_garage")
