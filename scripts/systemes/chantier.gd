class_name Chantier
extends Systeme
## Mode construction : poser, déplacer, tourner, colorer et ranger les objets ; peindre des chemins ;
## modeler le relief ; bâtir ponts et bâtiments. Chaque geste peut être annulé.

signal state_changed

const UNDO_MAX := 20
const GRID_OUT := 0.25
const GRID_IN := 0.125
const BRUSH := [0.55, 0.95, 1.6]
const RELIEF_BRUSH := [1.7, 2.5, 3.6]
const SHAPE_BRUSH := [1.0, 1.7, 2.8]           ## falaises et rivières
const SHAPES := ["etage0", "etage1", "etage2", "etage3", "eau", "terre"]
const TILE_SPEED := 0.95             ## mètres par seconde levés ou creusés au centre du pinceau

var active := false
var ui: ChantierUI
var ghost := {}                      ## objet en cours de pose : {genre, item, x, z, r, v, h, id?, ok, why}
var tool := ""                       ## « », « chemin », « gomme », « etage0..3 », « eau », « terre », « rampe », « lever », « creuser », « aplanir »
var style := 0
var brush_size := 1
var focus := Node3D.new()

var _undo: Array = []
var _cur := {}
var _node: MeshInstance3D
var _plate: MeshInstance3D
var _plate_mat: StandardMaterial3D
var _stroke_from := Vector2.INF
var _stroke_level := 0.0
var _stroke_box := Rect2()
var _dirty := false


var fence := {}                      ## concours : {c: centre, r: rayon, qui: numéro du joueur, nom: thème}


func _setup() -> void:
	add_child(focus)
	_node = MeshInstance3D.new()
	_node.layers = 1 | 2
	_node.visible = false
	add_child(_node)
	_plate = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	_plate.mesh = pm
	_plate_mat = StandardMaterial3D.new()
	_plate_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_plate_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_plate_mat.disable_fog = true
	_plate_mat.albedo_texture = _frame()
	_plate_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_plate.material_override = _plate_mat
	_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plate.visible = false
	add_child(_plate)


static func _frame() -> Texture2D:
	## Cadre arrondi : bord net, intérieur léger. Il montre la place prise au sol.
	var im := Image.create(96, 96, true, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var q := (Vector2(x + 0.5, y + 0.5) - Vector2(48, 48)).abs() - Vector2(34, 34)
			var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - 12.0
			var a := clampf(0.5 - d, 0.0, 1.0) * lerpf(0.42, 1.0, clampf(d + 6.5, 0.0, 1.0))
			im.set_pixel(x, y, Color(1, 1, 1, a))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func clear() -> void:
	if active:
		close()
	_undo.clear()


func poses() -> Poses:
	return main.room.poses if main.inside else main.outside


func allowed() -> String:
	## Peut-on construire ici et maintenant ? « » si oui.
	if not fence.is_empty():
		return "Le concours se passe dehors" if main.inside else ""
	if not Jeu.open("construire"):
		return "Le mode construction s'ouvre au niveau %d" % int(Db.cles.construire)
	if Jeu.dream():
		return "Une île rêvée reste comme on l'a rêvée"
	if Jeu.right() < Protocole.Droit.CONSTRUIRE:
		return "Ici, c'est ton ami qui décore"
	if main.inside and not main.room.editable:
		return "Cette pièce appartient à tout le monde"
	return ""


# --- entrer et sortir -----------------------------------------------------------------------------------

func open(tab := "") -> bool:
	if active or main.mode != Main.Mode.JEU or main._busy:
		return false
	var no := allowed()
	if no != "":
		Son.play("refus", -6.0)
		main.hud.toast(no, Style.icon("verrou"))
		return false
	if main.player.sitting:
		main._stand_up()
	main.wheels.step_off()
	active = true
	_dirty = false
	main.mode = Main.Mode.MENU
	main.player.locked = true
	main.player.stop_path()
	Clock.running = false
	main.news.hold = true
	main.hud.set_visible_hud(false)
	Son.play("ui_ouvrir", -4.0)
	focus.global_position = main.player.global_position if not main.inside else Interieur.ORIGIN + Vector3(0, 0, 0.1)
	if not fence.is_empty():
		focus.global_position = main.world.ground_pos(fence.c.x, fence.c.y)
	main.cam.start_free(focus, main.inside)
	ui = ChantierUI.new()
	ui.chantier = self
	main.layer.add_child(ui)
	if tab != "":
		ui.show_tab(tab)
	return true


func close() -> void:
	if not active:
		return
	drop_ghost()
	_end_stroke()
	active = false
	tool = ""
	_undo.clear()
	if ui:
		ui.close()
		ui = null
	main.cam.stop_free()
	_free_player()
	Clock.running = true
	main.news.hold = false
	main.refresh_action()
	if _dirty:
		main.save()
	main._start_controls()


func _free_player() -> void:
	## Si un objet a été posé sur le joueur, on le décale vers la case libre la plus proche.
	var p := main.player.pos2()
	if main.player.walk.blocked(p, 0.2):
		var q := main.player.walk.nearest_free(p)
		if q.x < 9000:
			main.player.teleport(main.room.walk.origin + Vector2(q) * RoomWalk.STEP if main.inside else Vector2(q))
	else:
		main.player.teleport(p)


# --- annulation -------------------------------------------------------------------------------------------

func _begin() -> void:
	_firm.clear()
	_cur = {"listes": {}, "reserve": {}, "songes": int(Jeu.state.songes), "chemins": {}, "relief": {}, "eau": {}, "champs": {}}


func _note(list: String, id: String) -> void:
	## Retient l'état d'un élément avant de le changer.
	var l: Dictionary = _cur.listes.get_or_add(list, {})
	if not l.has(id):
		var src := _store(list)
		l[id] = src[id].duplicate(true) if src.has(id) else null


func _note_reserve(item: String) -> void:
	if not _cur.reserve.has(item):
		_cur.reserve[item] = Jeu.in_stock(item)


func _seal() -> void:
	## Range le geste dans l'historique. Songes et réserve y sont notés en différences :
	## à plusieurs, un ami a pu prendre ou rendre des objets entre-temps.
	for item in _cur.reserve:
		_cur.reserve[item] = Jeu.in_stock(item) - int(_cur.reserve[item])
	_cur.songes = int(Jeu.state.songes) - int(_cur.songes)
	_undo.append(_cur)
	if _undo.size() > UNDO_MAX:
		_undo.pop_front()
	_cur = {}


func _commit() -> void:
	_seal()
	_dirty = true
	main.share.hurry()
	state_changed.emit()


func forget_undo(patch: Dictionary) -> void:
	## Un ami vient de toucher à ces éléments : les annuler maintenant abîmerait son travail.
	for k in range(_undo.size() - 1, -1, -1):
		var u: Dictionary = _undo[k]
		for s: String in patch:
			var mine: Dictionary = u.get(s, {}) if s in Rustine.CELLS or s == "champs" else u.listes.get("poses" if s.begins_with("piece:") else s, {})
			if patch[s].keys().any(func(id: String) -> bool: return mine.has(id)):
				_undo.remove_at(k)
				break


func can_undo() -> bool:
	return not _undo.is_empty()


func undo() -> void:
	if _undo.is_empty():
		return
	drop_ghost()
	var u: Dictionary = _undo.pop_back()
	var area := Rect2()
	for list in u.listes:
		var src := _store(list)
		for id in u.listes[list]:
			if src.has(id):
				area = _grow(area, Vector2(src[id].x, src[id].z))
				_hide(list, id)
				src.erase(id)
			var rec = u.listes[list][id]
			if rec != null:
				src[id] = rec
				area = _grow(area, Vector2(rec.x, rec.z))
				_show(list, id)
	for item in u.reserve:
		Jeu.add_stock(item, -int(u.reserve[item]))
	Jeu.state.songes = maxi(0, int(Jeu.state.songes) - int(u.songes))
	for k in u.champs:
		Jeu.monde.champs[k] = u.champs[k]
		main.garden.refresh(k)
	if not u.chemins.is_empty():
		for k in u.chemins:
			main.terrain.set_cell(k, int(u.chemins[k]))
			area = _grow(area, main.terrain.pos_of(main.terrain._ij(k)))
		main.terrain.repaint_all()
	if not u.relief.is_empty() or not u.eau.is_empty():
		for k in u.relief:
			main.terrain.set_height(k, int(u.relief[k]))
			area = _grow(area, main.terrain.pos_of(main.terrain._ij(k)))
		for k in u.eau:
			main.terrain.set_water(k, u.eau[k])
			area = _grow(area, main.terrain.pos_of(main.terrain._ij(k)))
		main.terrain.refresh_keys(u.relief.keys() + u.eau.keys())
		main.terrain.settle_water()
		_follow_ground(area.grow(2.0))
		if not u.eau.is_empty():
			main.fishing.water_changed()
	_settle(area)
	Jeu.inventory_changed.emit()
	Son.play("ui_fermer", -4.0)
	state_changed.emit()


func _keep_crops(id: String) -> void:
	## Une parcelle s'en va dans la réserve : ce qui y poussait redevient des graines, et l'on peut annuler.
	var was := main.garden.forget(id)
	for k: String in was:
		_cur.champs[k] = was[k]
		if was[k].get("c", "") != "":
			var g := "graine_" + String(was[k].c)
			_note_reserve(g)
			Jeu.add_stock(g, 1)


func _store(list: String) -> Dictionary:
	return poses().store if list == "poses" else Jeu.monde[list]


static func _kind_of_list(list: String) -> String:
	return {"arbres": "arbre", "buissons": "buisson", "rochers": "rocher", "fleurs": "fleur"}.get(list, "")


func _show(list: String, id: String) -> void:
	match list:
		"poses":
			poses().put(id)
		"batiments":
			main.batiments.put(id)
		"ponts":
			main.terrain.put_bridge(id)
		_:
			main.nature.put(_kind_of_list(list), id)
			if list == "arbres":
				main.pickups.hang(id)


func _hide(list: String, id: String) -> void:
	match list:
		"poses":
			poses().take_away(id)
		"batiments":
			main.batiments.take_away(id)
		"ponts":
			main.terrain._drop_bridge(id)
		_:
			if list == "arbres":
				main.pickups.unhang(id)
			main.nature.take_away(_kind_of_list(list), id)


static func _grow(r: Rect2, p: Vector2) -> Rect2:
	return Rect2(p, Vector2(0.01, 0.01)) if r.size == Vector2.ZERO else r.expand(p)


func _settle(area: Rect2, extra := 5.0) -> void:
	## Remet d'accord chemins, herbe et zones réservées autour de ce qui a changé.
	if area.size == Vector2.ZERO:
		return
	if main.inside:
		main.room.walk.build_grid()
		return
	var c := area.get_center()
	var r := area.size.length() * 0.5 + extra
	main.walk.rebuild_area(c, r)
	main.world.refresh_grass(c, r)
	main.outside.reserved = main.batiments.reserved()
	main.deco.touch()


# --- fantôme -------------------------------------------------------------------------------------------------

func genre_of(item: String) -> String:
	## Famille d'un objet à poser : meuble, arbre, fleur, buisson, rocher.
	var it: Dictionary = Db.items[item]
	if it.type == "pousse":
		return "arbre"
	if it.has("fleur"):
		return "fleur"
	return it.get("nature", "meuble")


func start(item: String, v := 0) -> void:
	## Prend un objet de la réserve : son fantôme apparaît au centre de l'écran.
	drop_ghost()
	tool = ""
	var c := main.ground_under(main.get_viewport().get_visible_rect().size * Vector2(0.5, 0.44))
	if c == Vector3.INF:
		c = focus.global_position
	var g := genre_of(item)
	ghost = {"genre": g, "item": item, "x": c.x, "z": c.z, "r": 0.0, "v": v, "h": 0.0, "ok": false, "why": ""}
	if main.inside:
		ghost.x -= Interieur.ORIGIN.x
		ghost.z -= Interieur.ORIGIN.z
	else:
		ghost.r = snappedf(rad_to_deg(main.cam.yaw), 45.0)
	if g == "meuble" and Db.items[item].lieu == "mur":
		ghost.h = 1.55
	_dress()
	_move_to(Vector2(ghost.x, ghost.z), ghost.h)


func start_building(b: String) -> void:
	drop_ghost()
	tool = ""
	main.cam.dist = maxf(main.cam.dist, 18.5)      # un peu de recul pour voir où va le bâtiment
	var r := snappedf(rad_to_deg(main.cam.yaw), 22.5)
	# le fantôme se présente d'emblée sur une place libre, la plus proche possible
	var from := Vector2(focus.global_position.x, focus.global_position.z)
	var c := main.batiments.suggest(b, from, r)
	for turn: float in [45.0, -45.0, 90.0, -90.0, 180.0]:
		if main.batiments.check(b, c.x, c.y, r) == "":
			break
		r += turn                        # pas de place dans ce sens : on essaie en tournant la maison
		c = main.batiments.suggest(b, from, r)
	ghost = {"genre": "batiment", "item": b, "x": c.x, "z": c.y, "r": r, "v": 0, "h": 0.0, "ok": false, "why": ""}
	_dress()
	_move_to(c)
	_glide_to(c)


func _glide_to(c: Vector2) -> void:
	## La vue accompagne le fantôme quand il se présente loin du centre de l'écran.
	var to := Vector3(c.x, focus.global_position.y, c.y)
	if focus.global_position.distance_to(to) > 3.0:
		create_tween().tween_property(focus, "global_position", to, 0.55).set_trans(Tween.TRANS_SINE)


func start_bridge(kind: String) -> void:
	drop_ghost()
	tool = ""
	var c := focus.global_position
	ghost = {"genre": "pont", "item": kind, "x": c.x, "z": c.z, "r": 0.0, "v": 0, "h": 0.0, "ok": false, "why": ""}
	_dress()
	_move_to(Vector2(c.x, c.z))


func pick(list: String, id: String) -> void:
	## Reprend un élément déjà en place pour le déplacer.
	drop_ghost()
	tool = ""
	var o: Dictionary = _store(list)[id]
	match list:
		"poses":
			ghost = {"genre": "meuble", "item": o.i, "x": o.x, "z": o.z, "r": o.r, "v": int(o.get("v", 0)), "h": float(o.get("h", 0.0)), "id": id}
			poses().hide_one(id, true)
			for k in poses().passengers(id):
				poses().hide_one(k, true)
		"batiments":
			ghost = {"genre": "batiment", "item": o.b, "x": o.x, "z": o.z, "r": o.r, "v": int(o.get("v", 0)), "h": 0.0, "id": id}
			main.cam.dist = maxf(main.cam.dist, 18.5)
			main.batiments.nodes[id].node.visible = false
		"ponts":
			ghost = {"genre": "pont", "item": o.s, "x": o.x, "z": o.z, "r": o.r, "v": 0, "h": 0.0, "id": id}
			main.terrain.bridges[id].node.visible = false
		_:
			var kind := _kind_of_list(list)
			ghost = {"genre": kind, "item": item_of(kind, o), "x": o.x, "z": o.z, "r": float(o.get("r", 0.0)), "v": 0, "h": 0.0, "id": id}
			main.nature.hide_one(kind, id, true)
			if kind == "arbre":
				main.pickups.hide_hung()
	ghost["ok"] = true
	ghost["why"] = ""
	_dress()
	_place()
	Son.play("tourner", -4.0)
	state_changed.emit()


static func item_of(kind: String, o: Dictionary) -> String:
	match kind:
		"arbre":
			return "pousse_" + String(o.t)
		"fleur":
			return "fl_%s_%d" % [o.t, int(o.c)]
	return "nat_" + String(o.t)


func list_of() -> String:
	return {"meuble": "poses", "batiment": "batiments", "pont": "ponts", "arbre": "arbres", "buisson": "buissons", "rocher": "rochers", "fleur": "fleurs"}[ghost.genre]


func drop_ghost() -> void:
	## Abandonne le geste en cours : un objet déplacé reprend sa place.
	if ghost.is_empty():
		return
	if ghost.has("id"):
		var id: String = ghost.id
		match ghost.genre:
			"meuble":
				if poses().store.has(id):
					poses().hide_one(id, false)
					for k in poses().passengers(id):
						poses().hide_one(k, false)
			"batiment":
				if main.batiments.nodes.has(id):
					main.batiments.nodes[id].node.visible = true
			"pont":
				if main.terrain.bridges.has(id):
					main.terrain.bridges[id].node.visible = true
			_:
				if Jeu.monde[list_of()].has(id):
					main.nature.hide_one(ghost.genre, id, false)
	ghost = {}
	_node.visible = false
	_plate.visible = false
	for c in _node.get_children():
		c.queue_free()
	state_changed.emit()


func _dress() -> void:
	## Donne au fantôme l'apparence de l'objet.
	for c in _node.get_children():
		c.queue_free()
	_node.scale = Vector3.ONE
	match ghost.genre:
		"meuble":
			_node.mesh = Modeles.item(ghost.item)
			_node.material_override = Modeles.tinted(ghost.item, ghost.v)
			if Potager.is_plot(ghost.item):
				Potager.dress(_node, ghost.item, ghost.get("id", ""))
			if Db.items[ghost.item].has("dessin"):
				# celui qui était déjà dessus, sinon le dernier choisi dans le carnet
				var rec: Dictionary = poses().store.get(ghost.get("id", ""), {})
				var code := Motifs.clean(rec.get("m", ""))
				_node.add_child(Motifs.quad(ghost.item, ghost.v, code if code != "" else Motifs.code_now()))
		"batiment":
			var b: String = ghost.item
			_node.mesh = Modeles.mesh("maison", "maison") if b == "maison" else Modeles.mesh("bat_" + b, b)
			_node.material_override = Batiments.material(b, ghost.v, false)
			if b == "grotte":
				var rock := MeshInstance3D.new()
				rock.mesh = Modeles.mesh("bat_grotte", "grotte_roche")
				rock.material_override = Batiments._cliff_rock()
				_node.add_child(rock)
		"pont":
			_node.mesh = Modeles.mesh("terrain", ghost.item)
			_node.material_override = main.world.objet_mat
		"fleur":
			var it: Dictionary = Db.items[ghost.item]
			_node.mesh = null
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = Modeles.item(ghost.item)
			mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D())
			mm.set_instance_color(0, Color.WHITE)
			mm.set_instance_custom_data(0, Color(it.couleur))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.material_override = main.nature._flower_mat
			_node.add_child(mi)
		"arbre", "buisson":
			_node.mesh = null
			var holder := Node3D.new()
			var t: String = Db.items[ghost.item].get("arbre", Db.items[ghost.item].get("t", ""))
			main.world._plant(holder, Nature.MODELE.get(t, t))
			main.nature._apply_detail(holder, 60.0)
			_node.add_child(holder)
		_:
			_node.mesh = Modeles.item(ghost.item)
			_node.material_override = main.world.objet_mat
	_node.visible = true
	_plate.visible = true


func _half() -> Vector2:
	match ghost.genre:
		"meuble":
			return Poses.half_of(Db.items[ghost.item])
		"batiment":
			return Batiments.half_of(ghost.item)
		"pont":
			return Vector2(float(ghost.get("l", 5.0)) * 0.5, 0.95)
		"fleur":
			return Vector2(0.22, 0.22)
	return Vector2(0.55, 0.55)


func _move_to(p: Vector2, h := 0.0) -> void:
	## Déplace le fantôme : aimantation douce, puis vérification.
	if ghost.is_empty():
		return
	var g := GRID_IN if main.inside else GRID_OUT
	ghost.x = snappedf(p.x, g)
	ghost.z = snappedf(p.y, g)
	if ghost.genre == "meuble":
		var it: Dictionary = Db.items[ghost.item]
		if it.lieu == "mur" and main.inside:
			var w := main.room.snap_wall(p)
			ghost.x = w.x
			ghost.z = w.z
			ghost.r = w.r
			ghost.h = clampf(snappedf(h, 0.1), 0.35 + float(it.h), main.room.wall_top() - float(it.h) - 0.01)
		else:
			ghost.h = 0.0
			if it.has("rang"):
				_snap_row(it)
			var sup := poses().support_at(ghost.item, Vector2(ghost.x, ghost.z), ghost.get("id", ""))
			ghost.erase("s")
			if not sup.is_empty():
				ghost.h = sup[1]
				ghost["s"] = sup[0]
	_place()


func _snap_row(it: Dictionary) -> void:
	## Les clôtures s'accrochent bout à bout.
	var l := float(it.rang) * 0.5
	var c := Vector2(ghost.x, ghost.z)
	var yaw := deg_to_rad(ghost.r)
	var best := 0.5
	var shift := Vector2.ZERO
	for id in poses().store:
		var o: Dictionary = poses().store[id]
		if id == ghost.get("id", "") or not Db.items[o.i].has("rang") or Vector2(o.x, o.z).distance_to(c) > 2.6:
			continue
		var ol := float(Db.items[o.i].rang) * 0.5
		for a in [-1.0, 1.0]:
			for b in [-1.0, 1.0]:
				var mine := Poses.local2(c, yaw, l * a, 0.0)
				var its := Poses.local2(Vector2(o.x, o.z), deg_to_rad(o.r), ol * b, 0.0)
				if mine.distance_to(its) < best:
					best = mine.distance_to(its)
					shift = its - mine
	ghost.x += shift.x
	ghost.z += shift.y


func _place() -> void:
	## Met à jour l'affichage du fantôme et son verdict.
	ghost.why = why()
	ghost.ok = ghost.why == ""
	var o := Vector3(Interieur.ORIGIN.x, 0, Interieur.ORIGIN.z) if main.inside else Vector3.ZERO
	var yaw := deg_to_rad(ghost.r)
	var hf := _half()
	var y := 0.0 if main.inside else main.world.data.height(ghost.x, ghost.z)
	match ghost.genre:
		"meuble":
			_node.transform = poses().transform_of({"i": ghost.item, "x": ghost.x, "z": ghost.z, "r": ghost.r, "h": ghost.h})
			y = _node.transform.origin.y if Db.items[ghost.item].lieu != "mur" else 0.0
		"batiment":
			y = main.batiments.level_y(ghost.item, Vector2(ghost.x, ghost.z), yaw)
			_node.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(ghost.x, y, ghost.z))
		"pont":
			var k := float(ghost.get("l", 5.0)) / 6.0
			y = float(ghost.get("y", 1.1))
			_node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(k, 1, 1)), Vector3(ghost.x, y, ghost.z))
		_:
			var s := 1.0
			if ghost.has("id"):
				var rec: Dictionary = Jeu.monde[list_of()][ghost.id]
				s = float(rec.get("s", 1.0)) * (Monde.taille_arbre(rec, Clock.day) if ghost.genre == "arbre" else 1.0)
			elif ghost.genre == "arbre":
				s = 0.30
			_node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3.ONE * s), Vector3(ghost.x, y, ghost.z))
	# place libre : le cadre reste au sol ; place prise : il passe devant tout, en rouge
	_plate_mat.no_depth_test = not ghost.ok or main.inside
	_plate_mat.albedo_color = Color(0.36, 0.86, 0.60, 0.85) if ghost.ok else Color(1.0, 0.36, 0.32, 0.72)
	if ghost.genre == "batiment":
		hf += Vector2(0.32, 0.32)
	_plate.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(hf.x * 2.0, 1, hf.y * 2.0)), Vector3(ghost.x, y + 0.03, ghost.z) + o)
	if ghost.genre == "meuble" and Db.items[ghost.item].lieu == "mur":
		_plate.visible = false
	_node.set_meta("lift", 0.0)
	state_changed.emit()


func why() -> String:
	## Raison pour laquelle on ne peut pas valider ici, ou « ».
	var id: String = ghost.get("id", "")
	if not fence.is_empty() and Vector2(ghost.x, ghost.z).distance_to(fence.c) > float(fence.r):
		return "C'est hors de ton coin"
	match ghost.genre:
		"meuble":
			return poses().check(ghost.item, ghost.x, ghost.z, ghost.r, id, ghost.h)
		"batiment":
			if id == "" and not _afford(cost_of(ghost.item)):
				return Besoins.sentence(Besoins.rows(cost_of(ghost.item)))
			return main.batiments.check(ghost.item, ghost.x, ghost.z, ghost.r, id)
		"pont":
			if id == "" and not _afford(Terrain.PONTS[ghost.item]):
				return Besoins.sentence(Besoins.rows(Terrain.PONTS[ghost.item]))
			var saved: Dictionary = {}
			if id != "":
				saved = Jeu.monde.ponts[id]
				Jeu.monde.ponts.erase(id)
			var f := main.terrain.find_crossing(Vector2(ghost.x, ghost.z), ghost.r)
			if id != "":
				Jeu.monde.ponts[id] = saved
			if f.has("non"):
				return f.non
			ghost["at"] = f
			ghost["l"] = f.l
			ghost["y"] = f.y
			return ""
	return _why_nature(id)


func _why_nature(id: String) -> String:
	if main.inside:
		return "Ça se plante dehors"
	var p := Vector2(ghost.x, ghost.z)
	var D := main.world.data
	var zone := D.zone(p.x, p.y)
	var t: String = Db.items[ghost.item].get("arbre", "")
	var no := D.unfit(p.x, p.y, 0.15)
	if no != "" or main.walk.floor_at(p.x, p.y) > -100.0:
		return no if no != "" else "Il faut un sol bien sec"
	if ghost.genre != "rocher" and zone == IslandData.Zone.CHEMIN:
		return "C'est un chemin"
	if zone == IslandData.Zone.SABLE and ghost.genre in ["arbre", "fleur", "buisson"] and t != "palmier":
		return "Seuls les palmiers aiment le sable"
	if D.slope(p.x, p.y) > 0.75:
		return "Le sol penche trop"
	if main.batiments.covers(p.x, p.y, 0.7):
		return "Un bâtiment est trop près"
	var r := {"arbre": 0.42, "buisson": 0.50, "rocher": 0.52, "fleur": 0.10}[ghost.genre] as float
	var ign := {}
	if main.nature._shape.has(id):
		ign[main.nature._shape[id]] = true
	if main.walk.hit(p, Vector2(r, r), 0.0, ign) != WalkMap.NONE:
		return "Quelque chose pousse ou se trouve déjà ici"
	for z_ in main.reserved_spots():
		if p.distance_to(z_[0]) < float(z_[1]) + r * 0.6:
			return "Laisse le passage libre ici"
	for f in Jeu.monde.fleurs:
		if f != id and Vector2(Jeu.monde.fleurs[f].x, Jeu.monde.fleurs[f].z).distance_to(p) < (0.32 if ghost.genre == "fleur" else r + 0.15):
			return "Une fleur pousse déjà ici"
	if main.garden.covers(p.x, p.y):
		return "Il y a un potager ici"
	if ghost.genre == "arbre":
		for k in Jeu.monde.arbres:
			if k != id and Vector2(Jeu.monde.arbres[k].x, Jeu.monde.arbres[k].z).distance_to(p) < 1.5:
				return "Un arbre a besoin de place"
	return ""


static func cost_of(b: String) -> Dictionary:
	return Plans.cost(b)


func _afford(c: Dictionary) -> bool:
	return Jeu.loose() or int(Jeu.state.songes) >= int(c.prix) and Jeu.has_all(c.mat)


func turn(sens := 1) -> void:
	if ghost.is_empty() or (ghost.genre == "meuble" and Db.items[ghost.item].lieu == "mur"):
		return
	var step: float = {"batiment": 22.5, "pont": 15.0}.get(ghost.genre, 45.0)
	ghost.r = fposmod(ghost.r + step * sens, 360.0)
	Son.play("tourner", -3.0, 1.0 + 0.1 * sens)
	_move_to(Vector2(ghost.x, ghost.z), ghost.h)


func has_colors() -> bool:
	if ghost.is_empty():
		return false
	if ghost.genre == "meuble":
		return Db.items[ghost.item]["var"].size() > 1
	return ghost.genre == "batiment"


func recolor() -> void:
	if not has_colors():
		return
	var n: int = Db.items[ghost.item]["var"].size() if ghost.genre == "meuble" else Db.points[ghost.item]["var"].size()
	ghost.v = (int(ghost.v) + 1) % n
	Son.play("tourner", -4.0, 1.3)
	_dress()
	_place()


func confirm() -> bool:
	## Valide la position du fantôme.
	if ghost.is_empty():
		return false
	if not ghost.ok:
		Son.play("refus", -6.0)
		state_changed.emit()
		return false
	var fresh := not ghost.has("id")
	if fresh and ghost.genre not in ["batiment", "pont"] and Jeu.in_stock(ghost.item) <= 0:
		return false
	_begin()
	var list := list_of()
	var src := _store(list)
	var id: String = ghost.get("id", "")
	var area := _grow(Rect2(), Vector2(ghost.x, ghost.z))
	if fresh:
		id = Monde.numero(Jeu.monde) if ghost.genre != "batiment" else String(ghost.item)
	_note(list, id)
	var rec := {}
	_was = {}
	if not fresh:
		rec = src[id].duplicate(true)
		_was = src[id].duplicate()
		area = _grow(area, Vector2(rec.x, rec.z))
	var riders := {}
	if ghost.genre == "meuble" and not fresh:
		# les petits objets posés dessus suivent le meuble
		var t0 := Transform2D(-deg_to_rad(rec.r), Vector2(rec.x, rec.z))
		var t1 := Transform2D(-deg_to_rad(ghost.r), Vector2(ghost.x, ghost.z))
		for k in poses().passengers(id):
			_note("poses", k)
			var q: Vector2 = t1 * (t0.affine_inverse() * Vector2(src[k].x, src[k].z))
			riders[k] = {"x": snappedf(q.x, 0.01), "z": snappedf(q.y, 0.01), "r": fposmod(float(src[k].r) + float(ghost.r) - float(rec.r), 360.0)}
	match ghost.genre:
		"meuble":
			rec["i"] = ghost.item
			rec["v"] = ghost.v
			rec["h"] = snappedf(ghost.h, 0.01)
			if fresh and not main.inside and not Jeu.creative() and Village.lent(Jeu.monde, ghost.item) > 0:
				rec["fixe"] = 1          # un meuble du village ressort de la réserve
			if not fence.is_empty():
				rec["pret"] = int(fence.qui)
			if ghost.has("s"):
				rec["s"] = ghost.s
			else:
				rec.erase("s")
		"batiment":
			rec["b"] = ghost.item
			rec["v"] = ghost.v
			if fresh:
				rec["j"] = Clock.day if not Jeu.loose() else 0
				if int(rec.j) > 0:
					Ouvrages.begin(rec, Ouvrages.seconds_for(cost_of(ghost.item)))
		"pont":
			rec.merge(ghost.at, true)
			rec["s"] = ghost.item
			if fresh and not Jeu.loose():
				Ouvrages.begin(rec, Ouvrages.seconds_for(Terrain.PONTS[ghost.item]))
		"arbre":
			if fresh:
				rec = {"t": Db.items[ghost.item].arbre, "s": snappedf(randf_range(0.90, 1.08), 0.01), "j": Clock.day}
		"fleur":
			if fresh:
				rec = {"t": Db.items[ghost.item].fleur, "c": int(Db.items[ghost.item].c)}
		_:
			if fresh:
				rec = {"t": Db.items[ghost.item].t, "s": 1.0}
	if ghost.genre != "pont":
		rec["x"] = snappedf(ghost.x, 0.01)
		rec["z"] = snappedf(ghost.z, 0.01)
		rec["r"] = snappedf(ghost.r, 0.1)
	# paiement
	if fresh:
		if ghost.genre in ["batiment", "pont"]:
			var c: Dictionary = cost_of(ghost.item) if ghost.genre == "batiment" else Terrain.PONTS[ghost.item]
			if not Jeu.loose():
				for m in c.mat:
					_note_reserve(m)
				Jeu.spend(int(c.prix))
				Jeu.use_all(c.mat)
		else:
			_note_reserve(ghost.item)
			Jeu.add_stock(ghost.item, -1)
	else:
		_hide(list, id)
	src[id] = rec
	var post := _post_follows(rec) if ghost.genre == "batiment" and ghost.item == "maison" else ""
	var shut_was := blocked_place() if main.inside else ""
	var picked := 0
	if not main.inside and fence.is_empty() and (ghost.genre == "batiment" or ghost.genre == "meuble" and not Db.items[ghost.item].get("plat", false) and not Db.items[ghost.item].has("rang")):
		picked = _store_flowers(Vector2(ghost.x, ghost.z), Batiments.half_of(ghost.item) if ghost.genre == "batiment" else Poses.half_of(Db.items[ghost.item]), deg_to_rad(ghost.r))
	_show(list, id)
	for k in riders:
		src[k].merge(riders[k], true)
		poses().refresh(k)
	if post != "":
		poses().put(post)
		area = _grow(area, Vector2(src_poses()[post].x, src_poses()[post].z))
	_settle(area)
	# dans la maison, rien ne doit condamner une porte. Dehors, chacun pose ses affaires où il veut.
	var shut := blocked_place() if main.inside else ""
	if shut != "" and shut_was == "":
		var why_ := "Ça bloquerait le passage vers %s" % shut
		_seal()
		var keep := ghost.duplicate()
		undo()
		ghost = keep
		if ghost.has("id"):
			pick(list, ghost.id)
			ghost.merge({"x": keep.x, "z": keep.z, "r": keep.r, "v": keep.v}, true)
		else:
			_dress()
		_place()
		ghost.ok = false
		ghost.why = why_
		_plate_mat.no_depth_test = true
		_plate_mat.albedo_color = Color(1.0, 0.36, 0.32, 0.72)
		Son.play("refus", -6.0)
		state_changed.emit()
		return false
	if ghost.genre == "batiment" and fence.is_empty():
		picked += _alley(Voirie.door_of({"b": ghost.item, "x": _was.x, "z": _was.z, "r": _was.r}) if not fresh else Vector2.INF)
	_commit()
	if picked > 0 and ui:
		ui.say("%d fleur%s dans ta réserve" % [picked, "s rangées" if picked > 1 else " rangée"], 3.0)
	Son.play("poser" if ghost.genre != "batiment" else "marteau", -2.0, randf_range(0.95, 1.05))
	Settings.vibrate(18)
	var at := _node.global_position
	if not main.inside:
		main.fx.burst("poussiere", at + Vector3(0, 0.1, 0), 5)
	if fresh and ghost.genre in ["batiment", "pont"] and rec.has("fin") and ui:
		ui.say("Les travaux commencent ! Prêt dans %s" % Ouvrages.text(Ouvrages.left(rec)), 4.5)
	if fresh and fence.is_empty():
		Jeu.stat("poses")
		if ghost.genre == "fleur":
			Jeu.stat("fleurs_plantees")
			Jeu.monde.fleurs[id]["p"] = 1     # plantée à la main : elle pourra se croiser
		Jeu.gain({"batiment": 40, "pont": 15}.get(ghost.genre, 1))
	_after_confirm(fresh)
	return true


var _was := {}                       ## où se trouvait l'élément que l'on déplace


## ce qui se déplace mais ne se range pas : tout le village s'en sert
const GARDES := {
	"boite_lettres": ["Garde-la dehors, où tu veux : le facteur la cherche tous les matins", "lettre"],
	"panneau_fetes": ["Garde-le dehors, où tu veux : tout le village vient y lire les fêtes", "calendrier"],
	"portail_rollers": ["Garde-le dehors, où tu veux : c'est l'entrée de la piste", "roller"],
}


func src_poses() -> Dictionary:
	return main.outside.store


func _post_follows(now: Dictionary) -> String:
	## La boîte aux lettres suit sa maison quand elle est restée devant. Rend son numéro si elle a bougé.
	if _was.is_empty():
		if Jeu.monde.poses.values().any(func(o: Dictionary) -> bool: return o.i == "boite_lettres"):
			return ""
		var made := Monde.boite(Jeu.monde)       # première maison d'une île créative
		(_cur.listes.get_or_add("poses", {}) as Dictionary)[made] = null
		return made
	for id: String in src_poses():
		var o: Dictionary = src_poses()[id]
		if o.i != "boite_lettres":
			continue
		var l := (Vector2(o.x, o.z) - Vector2(_was.x, _was.z)).rotated(deg_to_rad(float(_was.r)))
		if l.length() > 7.0:
			return ""
		_note("poses", id)
		_hide("poses", id)
		var turn := float(now.r) - float(_was.r)
		var at := Batiments.local2(Vector2(now.x, now.z), deg_to_rad(float(now.r)), l.x, l.y)
		var best := at
		for ring in 10:
			var found := false
			for k in (1 if ring == 0 else 12):
				var q := at + Vector2.from_angle(k * TAU / 12.0) * ring * 0.45
				if poses().check("boite_lettres", q.x, q.y, float(o.r) + turn, id) == "" and not main.batiments.covers(q.x, q.y, 0.3):
					best = q
					found = true
					break
			if found:
				break
		o["x"] = snappedf(best.x, 0.01)
		o["z"] = snappedf(best.y, 0.01)
		o["r"] = snappedf(fposmod(float(o.r) + turn, 360.0), 0.1)
		return id
	return ""


func _alley(old_door: Vector2) -> int:
	## L'allée suit son bâtiment : l'ancienne s'efface, la nouvelle rejoint la rue la plus proche. Rend les fleurs rangées.
	if not Voirie.wanted():
		return 0
	var r := Voirie.refresh(main, Jeu.monde, old_door)
	if r.cases.is_empty():
		return 0
	var area := Rect2()
	for k: String in r.cases:
		if not _cur.chemins.has(k):
			_cur.chemins[k] = r.cases[k]
		area = _grow(area, main.terrain.pos_of(main.terrain._ij(k)))
	var n := 0
	for p: Vector2 in r.trace:
		n += _store_flowers(p, Vector2(0.45, 0.45), 0.0)
	_settle(area, 2.0)
	return n


func _store_flowers(c: Vector2, hf: Vector2, yaw: float) -> int:
	## Les fleurs qui poussaient là partent dans la réserve : rien n'est perdu, et l'on peut annuler.
	var n := 0
	for id: String in Jeu.monde.fleurs.keys():
		var f: Dictionary = Jeu.monde.fleurs[id]
		var l := (Vector2(f.x, f.z) - c).rotated(yaw)
		if absf(l.x) >= hf.x + 0.10 or absf(l.y) >= hf.y + 0.10:
			continue
		var item := item_of("fleur", f)
		_note("fleurs", id)
		_note_reserve(item)
		_hide("fleurs", id)
		Jeu.monde.fleurs.erase(id)
		Jeu.add_stock(item, 1)
		n += 1
	return n


func _after_confirm(fresh: bool) -> void:
	## Pose en série : tant qu'il en reste, le fantôme avance d'une place.
	var item: String = ghost.item
	var g := ghost.duplicate()
	ghost.erase("id")
	ghost = {}
	_node.visible = false
	_plate.visible = false
	if fresh and g.genre not in ["batiment", "pont"] and Jeu.in_stock(item) > 0:
		var step := _next_step(g)
		ghost = {"genre": g.genre, "item": item, "x": g.x, "z": g.z, "r": g.r, "v": g.v, "h": g.h, "ok": false, "why": ""}
		_dress()
		_move_to(Vector2(g.x, g.z) + step, g.h)
	Jeu.inventory_changed.emit()
	state_changed.emit()


func _next_step(g: Dictionary) -> Vector2:
	var yaw := deg_to_rad(g.r)
	var w := 0.6
	if g.genre == "meuble":
		var it: Dictionary = Db.items[g.item]
		w = float(it.get("rang", float(it.taille[0]) + 0.12))
	elif g.genre == "arbre":
		w = 2.0
	return Vector2(cos(yaw), -sin(yaw)) * w


func store_ghost() -> void:
	## Range l'objet sélectionné dans la réserve.
	if ghost.is_empty():
		return
	if not ghost.has("id") or ghost.genre == "batiment" and not Jeu.creative():
		drop_ghost()
		return
	if ghost.genre == "meuble" and not main.inside:
		var why := main.farm.why_stay(ghost.id)
		if ghost.item in GARDES and not Jeu.creative():
			why = GARDES[ghost.item][0]
		elif ghost.item == "tente" and not Jeu.creative() and Jeu.quest("pierre") != "finie":
			why = "Aubin dort encore dans cette tente : déplace-la si tu veux"
		if why != "":
			Son.play("refus", -6.0)
			main.hud.toast(why, Style.icon(GARDES[ghost.item][1] if ghost.item in GARDES else {"tente": "tente"}.get(ghost.item, "patte")))
			return
	_begin()
	var list := list_of()
	var id: String = ghost.id
	var src := _store(list)
	var o: Dictionary = src[id]
	var area := _grow(Rect2(), Vector2(o.x, o.z))
	var ids := [id]
	if ghost.genre == "meuble":
		ids.append_array(poses().passengers(id))
	for k in ids:
		_note(list, k)
		var item: String = src[k].i if ghost.genre == "meuble" else ghost.item
		if ghost.genre == "meuble" and not main.inside and Potager.is_plot(item):
			_keep_crops(k)
		if ghost.genre == "meuble" and not main.inside and Ferme.is_home(item):
			main.farm.leave(k)
		_hide(list, k)
		src.erase(k)
		if ghost.genre == "pont":
			var c: Dictionary = Terrain.PONTS[item]
			for m in c.mat:
				_note_reserve(m)
				Jeu.add_stock(m, int(c.mat[m]))
				if Jeu.guest():
					Jeu.exploit.emit("i", m, int(c.mat[m]))
			Jeu.state.songes = int(Jeu.state.songes) + int(c.prix) / 2
		elif ghost.genre != "batiment":
			_note_reserve(item)
			Jeu.add_stock(item, 1)
	var ghost_was: String = ghost.genre
	ghost = {}
	_node.visible = false
	_plate.visible = false
	_settle(area)
	if ghost_was == "batiment":
		_alley(Voirie.door_of(o))
	_commit()
	Son.play("ranger", -3.0)
	Jeu.inventory_changed.emit()
	state_changed.emit()


func blocked_place() -> String:
	## Nom d'un lieu devenu inaccessible à pied, ou « ».
	if main.inside:
		var r := main.room
		for list in r.inter._cells.values():
			for i in list:
				if i.kind == "passage":
					var path := r.walk.find_path(r.door, i.stand)
					if path.is_empty() or path[-1].distance_to(i.stand) > 0.5:
						return "la porte"
		return ""
	var from := main.batiments.threshold("maison")
	if from == Vector2.INF:
		from = Main.START                # île créative : la maison n'est peut-être pas encore là
	var L := main.world.data.layout
	var goals := {"le ponton": Vector2(L.ponton.x, 34.0), "la Pierre d'aube": Vector2(L.belvedere.x + 1.2, L.belvedere.z + 1.9)}
	for id in Jeu.monde.batiments:
		var b: String = Jeu.monde.batiments[id].b
		if b != "maison":
			var o: Dictionary = Jeu.monde.batiments[id]
			var s := Batiments.threshold_of(b)
			goals[Db.batiments[b].nom] = Batiments.local2(Vector2(o.x, o.z), deg_to_rad(o.r), s.x, s.y)
	for g in goals:
		if not main.walk.connected(from, goals[g]):
			return g
	return ""


# --- toucher -------------------------------------------------------------------------------------------------

func point(screen: Vector2) -> Dictionary:
	## Endroit visé par le doigt, dans le repère du lieu : {p, h}.
	if main.inside and not ghost.is_empty() and ghost.genre == "meuble" and Db.items[ghost.item].lieu == "mur":
		return _wall_point(screen)
	var g := main.ground_under(screen)
	if g == Vector3.INF:
		return {}
	var p := Vector2(g.x, g.z)
	if main.inside:
		p -= Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	return {"p": p, "h": 0.0}


func _wall_point(screen: Vector2) -> Dictionary:
	## Avance le long du regard jusqu'au mur du fond.
	var o := main.cam.cam.project_ray_origin(screen) - Interieur.ORIGIN
	var d := main.cam.cam.project_ray_normal(screen)
	var r := main.room
	var was_in := false
	var t := 0.0
	while t < 40.0:
		var q := o + d * t
		var n := Vector2(q.x / (r.rx - 0.1), q.z / (r.rz - 0.1)).length()
		if n < 1.0:
			was_in = true
		if was_in and (n >= 1.0 or q.y <= 0.1):
			return {"p": Vector2(q.x, q.z), "h": q.y}
		t += 0.05
	return {}


func drag_ghost(screen: Vector2) -> void:
	var g := point(screen)
	if not g.is_empty():
		_move_to(g.p, g.h)


func ghost_screen() -> Vector2:
	if ghost.is_empty():
		return Vector2.INF
	var p := _node.global_position + Vector3(0, 0.35, 0)
	return main.cam.cam.unproject_position(p) if not main.cam.cam.is_position_behind(p) else Vector2.INF


func tap(screen: Vector2) -> void:
	## Toucher : déplace le fantôme, ou choisit ce qui se trouve sous le doigt.
	if tool != "":
		return
	if not ghost.is_empty():
		drag_ghost(screen)
		return
	var hit := find_at(screen)
	if hit.is_empty():
		if ui and fence.is_empty() and not main.inside and _shop_under(screen):
			Son.play("refus", -8.0)
			ui.say("Les boutiques font partie du village : elles restent le long des rues")
		return
	if not fence.is_empty() and (hit[0] != "poses" or int(poses().store[hit[1]].get("pret", 0)) != int(fence.qui)):
		Son.play("refus", -8.0)
		if ui:
			ui.say("Celui-là n'est pas dans ta malle")
		return
	if Jeu.guest() and not Jeu.creative() and not Jeu.partner() and hit[0] in ["batiments", "ponts"]:
		Son.play("refus", -8.0)
		if ui:
			ui.say("Les bâtiments et les ponts, c'est l'affaire de %s" % main.share.host_name)
		return
	pick(hit[0], hit[1])


static func movable(b: String) -> bool:
	## Sa maison et celles des villageois se déplacent. Les boutiques et les lieux publics restent où le village les a mis,
	## sauf sur une île créative, où c'est le joueur qui les a posés.
	return b != "grand_port" and (Jeu.creative() or b == "maison" or Db.batiments[b].get("voisin", false))


func _shop_under(screen: Vector2) -> bool:
	var cam := main.cam.cam
	for id: String in Jeu.monde.batiments:
		if movable(Jeu.monde.batiments[id].b) or not main.batiments.nodes.has(id):
			continue
		var p: Vector3 = main.batiments.nodes[id].at
		if p.distance_to(cam.global_position) < 50.0 and not cam.is_position_behind(p):
			var q := Geometry2D.get_closest_point_to_segment(screen, cam.unproject_position(p + Vector3(0, 0.6, 0)), cam.unproject_position(p + Vector3(0, 2.6, 0)))
			if q.distance_to(screen) < 110.0:
				return true
	return false


func find_at(screen: Vector2) -> Array:
	## Élément dont le dessin passe le plus près du doigt : [liste, numéro]. Tous les meubles, ceux du village compris, les
	## maisons et les ponts : les boutiques, la verdure et les rochers d'origine restent à leur place.
	var cam := main.cam.cam
	var best := []
	var bd := [74.0]                     # un tableau : une fonction locale ne modifie pas une variable simple
	var P := poses()
	var test := func(list: String, id: String, a: Vector3, b: Vector3, bonus: float) -> void:
		if cam.is_position_behind(a):
			return
		# un grand réverbère au pied de la caméra : son sommet passe derrière elle, et sa projection n'a plus de sens
		var deep := func(p: Vector3) -> float: return (p - cam.global_position).dot(-cam.global_basis.z)
		var da: float = deep.call(a)
		var db: float = deep.call(b)
		if db < 0.6:
			if da < 0.8:
				return
			b = a.lerp(b, (da - 0.6) / (da - db))
		var q := Geometry2D.get_closest_point_to_segment(screen, cam.unproject_position(a), cam.unproject_position(b))
		var d := q.distance_to(screen) - bonus
		if d < bd[0]:
			bd[0] = d
			best.assign([list, id])
	for id in P.store:
		var o: Dictionary = P.store[id]
		var it: Dictionary = Db.items[o.i]
		var tr := P.transform_of(o)
		if tr.origin.distance_to(cam.global_position) > 42.0:
			continue
		var top := tr.origin + Vector3(0, float(it.h) if it.lieu != "mur" else 0.0, 0)
		var px := cam.unproject_position(tr.origin).distance_to(cam.unproject_position(tr.origin + cam.global_basis.x * minf(Poses.half_of(it).x, 1.0)))
		test.call("poses", id, tr.origin, top, minf(px, 60.0) * (0.35 if it.get("plat", false) else 0.8) + (10.0 if it.get("petit", false) else 0.0))
	if main.inside:
		return best
	for id in Jeu.monde.batiments:
		if not main.batiments.nodes.has(id) or not movable(Jeu.monde.batiments[id].b):
			continue
		var p: Vector3 = main.batiments.nodes[id].at
		if p.distance_to(cam.global_position) < 50.0:
			test.call("batiments", id, p + Vector3(0, 0.6, 0), p + Vector3(0, 2.6, 0), 46.0)
	if ui and ui.tab == "roche":
		for id: String in Jeu.monde.rochers:
			if id.begins_with("r"):
				continue                 # rocher d'origine : il se casse à la pioche, il ne se déplace pas
			var o: Dictionary = Jeu.monde.rochers[id]
			var p := main.world.ground_pos(o.x, o.z)
			if p.distance_to(cam.global_position) < 42.0:
				test.call("rochers", id, p, p + Vector3(0, 0.6, 0), 34.0)
	for id in Jeu.monde.ponts:
		var o: Dictionary = Jeu.monde.ponts[id]
		var p := Vector3(o.x, float(o.y), o.z)
		test.call("ponts", id, p, p + Vector3(0, 0.5, 0), 30.0)
	return best


# --- pinceaux --------------------------------------------------------------------------------------------------

func set_tool(t: String, st := 0) -> void:
	drop_ghost()
	tool = t
	style = st
	state_changed.emit()


func radius() -> float:
	if tool == "rampe":
		return [0.9, 1.25, 1.8][brush_size]
	if tool in SHAPES:
		return SHAPE_BRUSH[brush_size]
	return (BRUSH if tool in ["chemin", "gomme"] else RELIEF_BRUSH)[brush_size]


func stroke(screen: Vector2, delta: float) -> void:
	## Un coup de pinceau à l'endroit visé (chemin, gomme ou relief).
	var g := main.ground_under(screen)
	if g == Vector3.INF or main.inside:
		return
	var p := Vector2(g.x, g.z)
	if _stroke_from == Vector2.INF:
		_begin()
		_stroke_from = p
		_stroke_level = main.world.data.height(p.x, p.y)
		_stroke_box = Rect2()
		_ramp_from = p
		_shaped = false
	_show_brush(g)
	if tool == "rampe":
		_ramp_to = p                     # la rampe se pose quand le doigt se lève
		return
	if tool in SHAPES:
		_shape(p)
		return
	if tool in ["chemin", "gomme"]:
		var n := maxi(1, ceili(_stroke_from.distance_to(p) / 0.3))
		for k in range(1, n + 1):
			var q := _stroke_from.lerp(p, float(k) / n)
			var old := main.terrain.paint(q, style if tool == "chemin" else -1, radius())
			for key in old:
				if not _cur.chemins.has(key):
					_cur.chemins[key] = old[key]
			if not old.is_empty():
				_stroke_box = _grow(_stroke_box, q)
		if _t_sound <= 0.0:
			_t_sound = 0.13
			Son.play("pinceau", -10.0, randf_range(0.9, 1.1))
	else:
		var old := main.terrain.brush(p, tool, radius(), TILE_SPEED * minf(delta, 0.1), _stroke_level, _fixed_ground)
		for key in old:
			if not _cur.relief.has(key):
				_cur.relief[key] = old[key]
		if not old.is_empty():
			_stroke_box = _grow(_stroke_box, p)
			if _t_sound <= 0.0:
				_t_sound = 0.42
				Son.play("terrain", -8.0, randf_range(0.9, 1.1))
	_stroke_from = p


var _t_sound := 0.0
var _ramp_from := Vector2.INF
var _ramp_to := Vector2.INF
var _shaped := false


func _shape(p: Vector2) -> void:
	## Falaise ou eau le long du doigt, sans refaire deux fois le même endroit.
	if _shaped and _stroke_from.distance_to(p) < 0.14:
		return
	var steps := maxi(1, ceili(_stroke_from.distance_to(p) / 1.2))
	var from := _stroke_from
	for k in range(1, steps + 1):
		var q := _stroke_from.lerp(p, float(k) / steps)
		var old: Dictionary
		match tool:
			"eau":
				old = main.terrain.dig(from, q, radius(), _fixed_ground)
			"terre":
				old = main.terrain.fill(from, q, radius(), _fixed_ground)
			_:
				old = main.terrain.cliff(from, q, int(tool.right(1)), radius(), _fixed_ground)
		_merge(old)
		if not (old.relief.is_empty() and old.eau.is_empty()):
			_stroke_box = _grow(_stroke_box, q)
			if _t_sound <= 0.0:
				_t_sound = 0.30
				Son.play("bulle" if tool == "eau" else "terrain", -8.0, randf_range(0.8, 1.0))
				Settings.vibrate(12)
		from = q
	_shaped = true
	_stroke_from = p


func _merge(old: Dictionary) -> void:
	for list: String in ["relief", "eau"]:
		for key in old[list]:
			if not _cur[list].has(key):
				_cur[list][key] = old[list][key]


func _tidy(area: Rect2) -> int:
	## Ce qui se retrouve dans l'eau ou contre une falaise part dans la réserve.
	var D := main.world.data
	var n := 0
	var lost := func(x: float, z: float) -> bool:
		var w := D.level(x, z)
		return w > IslandData.SEC and w - D.height(x, z) > 0.04 or D.slope(x, z) > 0.95
	for list: String in ["poses", "arbres", "buissons", "rochers", "fleurs"]:
		var src: Dictionary = main.outside.store if list == "poses" else Jeu.monde[list]
		for id: String in src.keys():
			if not src.has(id):
				continue
			var o: Dictionary = src[id]
			if not area.has_point(Vector2(o.x, o.z)) or not lost.call(o.x, o.z):
				continue
			var ids := [id]
			if list == "poses":
				ids.append_array(main.outside.passengers(id))
			for k: String in ids:
				var item: String = src[k].i if list == "poses" else item_of(_kind_of_list(list), src[k])
				_note(list, k)
				_note_reserve(item)
				if list == "poses" and Potager.is_plot(item):
					_keep_crops(k)
				_hide(list, k)
				src.erase(k)
				Jeu.add_stock(item, 1)
				n += 1
	if n > 0:
		Jeu.inventory_changed.emit()
	return n


var _firm := {}                      ## réponses de _fixed_ground déjà connues pendant ce geste


func _fixed_ground(q: Vector2, to := INF) -> bool:
	## Endroits dont le sol ne bouge pas. Rien ne bouge pendant un geste : chaque point n'est regardé qu'une fois.
	## to : la hauteur voulue. Un bout de falaise coincé contre la maison ou le pont a le droit de revenir à leur hauteur.
	var D := main.world.data
	var k := D.node(q.x, q.y)
	if not _firm.has(k):
		_firm[k] = _is_firm(q)
	if not _firm[k]:
		return false
	if to == INF or D.water[k] > IslandData.SEC:
		return true
	var level := _level_beside(q)
	return absf(to - level) > maxf(0.32, absf(D.heights[k] - level) - 0.40)


func _level_beside(q: Vector2) -> float:
	## Hauteur du sol sous ce qui protège cet endroit : maison, repère ou pont.
	var D := main.world.data
	var house := Batiments.at(q, 1.0)
	if not house.is_empty():
		return D.height(house.x, house.z)
	for z_ in main.places.keep_clear():
		if q.distance_to(z_[0]) < float(z_[1]) + 0.9:
			return D.height(z_[0].x, z_[0].y)
	for id in Jeu.monde.ponts:
		var o: Dictionary = Jeu.monde.ponts[id]
		if q.distance_to(Vector2(o.x, o.z)) < float(o.l) * 0.5 + 1.6:
			return float(o.y) - 0.06
	return 9999.0


func _is_firm(q: Vector2) -> bool:
	## Bâtiments, repères et abords des ponts.
	if main.batiments.covers(q.x, q.y, 1.0):
		return true
	for z_ in main.places.keep_clear():
		if q.distance_to(z_[0]) < float(z_[1]) + 0.9:
			return true
	for id in Jeu.monde.ponts:
		var o: Dictionary = Jeu.monde.ponts[id]
		if q.distance_to(Vector2(o.x, o.z)) < float(o.l) * 0.5 + 1.6:
			return true
	for s in main.systems:
		if s.has_method("covers") and not s is Fouilles and s.covers(q.x, q.y):
			return true                      # un endroit à creuser, lui, suit le sol : pas de trou au milieu d'une terrasse
	return false


func _show_brush(g: Vector3) -> void:
	var r := radius()
	_plate.visible = true
	_plate_mat.no_depth_test = true
	_plate_mat.albedo_color = Color(1.0, 0.95, 0.72, 0.85)
	if tool == "rampe" and _ramp_from != Vector2.INF:
		# aperçu : une bande du point de départ jusqu'au doigt
		var a := _ramp_from
		var b := Vector2(g.x, g.z)
		var ha := main.world.data.height(a.x, a.y)
		var l := maxf(a.distance_to(b), 0.2)
		var ok_ := absf(g.y - ha) > 0.6 and absf(g.y - ha) / l <= 0.66
		_plate_mat.albedo_color = Color(0.36, 0.86, 0.60, 0.9) if ok_ else Color(1.0, 0.72, 0.32, 0.9)
		var mid := Vector3((a.x + b.x) * 0.5, (ha + g.y) * 0.5 + 0.12, (a.y + b.y) * 0.5)
		_plate.transform = Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y)) * Basis(Vector3.RIGHT, -atan2(g.y - ha, l)) * Basis.from_scale(Vector3(r * 2, 1, l)), mid)
		return
	_plate.transform = Transform3D(Basis().scaled(Vector3(r * 2, 1, r * 2)), g + Vector3(0, 0.05, 0))


func _end_stroke() -> void:
	if _stroke_from == Vector2.INF:
		return
	_stroke_from = Vector2.INF
	_plate.visible = false
	if tool == "rampe":
		var r: Dictionary = main.terrain.ramp(_ramp_from, _ramp_to, radius(), _fixed_ground) if _ramp_to != Vector2.INF else {"non": "Glisse du bas vers le haut de la falaise"}
		_ramp_to = Vector2.INF
		if r.has("non"):
			_cur = {}
			Son.play("refus", -6.0)
			if ui:
				ui.say(r.non)
			return
		_merge(r)
		_stroke_box = Rect2(_ramp_from, Vector2(0.01, 0.01))
		for key in _cur.relief:
			_stroke_box = _stroke_box.expand(main.terrain.pos_of(main.terrain._ij(key)))
		Son.play("terrain", -5.0)
	if _cur.chemins.is_empty() and _cur.relief.is_empty() and _cur.eau.is_empty():
		_cur = {}
		return
	var land: bool = not _cur.relief.is_empty() or not _cur.eau.is_empty()
	var away := 0
	if land:
		_merge(main.terrain.plane(_stroke_box.grow(radius() + 1.6)))      # ni pic ni pointe derrière le doigt
		away = _tidy(_stroke_box.grow(radius() + 2.2))
		_follow_ground(_stroke_box.grow(radius() + 2.2))
		main.terrain.settle_water()
		if not _cur.eau.is_empty():
			main.fishing.water_changed()
	_settle(_stroke_box, radius() + 2.4)
	var shaped: bool = land or not _cur.chemins.is_empty()
	_commit()
	if shaped:
		Jeu.stat("modelages")
	if away > 0 and ui:
		ui.say("%d objet%s rangé%s dans ta réserve" % [away, "s" if away > 1 else "", "s" if away > 1 else ""])
	# l'île est à lui : on prévient, on ne défait rien
	var shut := blocked_place() if land else _cut_off
	if shut != "" and shut != _cut_off and ui:
		ui.say("À pied, on ne peut plus aller vers %s : pense à un pont ou à une rampe" % shut, 5.0)
	_cut_off = shut


var _cut_off := ""                   ## lieu que l'on ne peut plus rejoindre à pied, déjà signalé


func end_stroke() -> void:
	_end_stroke()


func _follow_ground(area: Rect2) -> void:
	## Objets, plantes et trouvailles suivent le relief retouché.
	for id in main.outside.store.keys():
		var o: Dictionary = main.outside.store[id]
		if area.has_point(Vector2(o.x, o.z)):
			main.outside.refresh(id)
	for list in ["arbres", "buissons", "rochers", "fleurs"]:
		for id in Jeu.monde[list]:
			var o: Dictionary = Jeu.monde[list][id]
			if area.has_point(Vector2(o.x, o.z)):
				_hide(list, id)
				_show(list, id)
	main.pickups.refresh()
	for s in main.systems:
		if s.has_method("follow_ground"):
			s.follow_ground(area)


func _process(delta: float) -> void:
	if not active:
		return
	_t_sound -= delta
	if not ghost.is_empty() and _node.visible:
		# léger flottement : on voit que l'objet n'est pas encore posé
		var k := 0.035 + 0.02 * sin(Time.get_ticks_msec() * 0.006)
		_node.position.y += k - _node.get_meta("lift", 0.0)
		_node.set_meta("lift", k)
