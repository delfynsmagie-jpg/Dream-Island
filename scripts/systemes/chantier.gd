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
const NETTE := 1.1                   ## autour d'un trait qui entaille une falaise d'origine, elle est coupée net sur autant de mètres
const TILE_SPEED := 0.95             ## mètres par seconde levés ou creusés au centre du pinceau

var active := false
var ui: ChantierUI
var ghost := {}                      ## objet en cours de pose : {genre, item, x, z, r, v, h, id?, ok, why}
var tool := ""                       ## « », « chemin », « gomme », « etage0..3 », « eau », « terre », « lever », « creuser », « aplanir »
var style := 0
var brush_size := 1
var focus := Node3D.new()

var _undo: Array = []
var _cur := {}
var _node: MeshInstance3D
var _plate: MeshInstance3D
var _plate_mat: StandardMaterial3D
var _shape_mat: StandardMaterial3D   ## les formes transparentes de « Modeler l'île »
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
	_shape_mat = StandardMaterial3D.new()
	_shape_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shape_mat.vertex_color_use_as_albedo = true
	_shape_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shape_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shape_mat.disable_fog = true
	_shape_mat.render_priority = 4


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
	if main.inside and main.room.lieu == Appart.LIEU:
		return "" if Appart.mine() else ("Ici, c'est %s qui décore" % Appart.name_ if Appart.host != Appart.TEMOIN else "L'appartement témoin se regarde. Le tien, tu le décoreras comme tu veux")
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
	_begin()
	var back := free_stuck()
	if back.is_empty() and _aside.is_empty():
		_cur = {}
	else:
		var spots := PackedVector2Array()
		for list: String in _cur.listes:
			for id: String in _cur.listes[list]:
				for o: Variant in [_cur.listes[list][id], _store(list).get(id)]:
					if o is Dictionary and o.has("x"):
						spots.append(Vector2(o.x, o.z))
		_settle_spots(spots)
		_commit()
		ui.say(_back_now(back), 5.0)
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

func _begin(same_place := false) -> void:
	## same_place : la forme que l'on pose vient d'être essayée ici même, ce qui protège cet endroit est déjà connu.
	if not same_place:
		_unfirm()
	_held = 0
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
	_near.clear()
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
	_near.clear()
	var u: Dictionary = _undo.pop_back()
	var area := Rect2()
	var spots := PackedVector2Array()
	for list in u.listes:
		var src := _store(list)
		for id in u.listes[list]:
			if src.has(id):
				spots.append(Vector2(src[id].x, src[id].z))
				_hide(list, id)
				src.erase(id)
			var rec = u.listes[list][id]
			if rec != null:
				src[id] = rec
			if rec != null or list == "reperes":      # un repère sans place écrite retourne là où il est né
				var o := _record(list, id)
				spots.append(Vector2(o.x, o.z))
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
			spots.append(main.terrain.pos_of(main.terrain._ij(k)))
		main.terrain.repaint_keys(u.chemins.keys())
	if not u.relief.is_empty() or not u.eau.is_empty():
		for k in u.relief:
			main.terrain.set_height(k, int(u.relief[k]))
			area = _grow(area, main.terrain.pos_of(main.terrain._ij(k)))
		for k in u.eau:
			main.terrain.set_water(k, u.eau[k])
			area = _grow(area, main.terrain.pos_of(main.terrain._ij(k)))
		main.terrain.refresh_keys(u.relief.keys() + u.eau.keys())
		main.terrain.settle_water()
		_settle(area)
		_follow_ground(area.grow(2.0))
		if not u.eau.is_empty():
			main.fishing.water_changed()
		var done := area.grow(2.0)
		spots = PackedVector2Array(Array(spots).filter(func(q: Vector2) -> bool: return not done.has_point(q)))      # ceux-là viennent d'être refaits
	_settle_spots(spots)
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
	return poses().store if list == "poses" else Jeu.monde.get_or_add(list, {})


func _record(list: String, id: String) -> Dictionary:
	## Un élément de l'île. Un repère qui n'a jamais bougé n'est pas écrit dans la partie : il est là où il est né.
	return Places.mark(id) if list == "reperes" and not _store(list).has(id) else _store(list)[id]


# --- les repères : les deux ports, la Pierre d'aube, la cabane des visiteurs ----------------------------------------------------------

const NOMS_REPERES := {"quai": "Le grand port", "ponton": "Le premier port", "pierre": "La Pierre d'aube", "cabane": "La cabane des visiteurs"}


func _see_mark(id: String, on: bool) -> void:
	## Montre ou cache un repère, avec ce qui fait bloc avec lui, pendant qu'on le promène.
	for n: Node3D in main.places.own_of(id).get("nodes", []):
		n.visible = on
	if id == "cabane" and not main.batiments.cabin.is_empty():
		main.batiments.cabin.node.visible = on
	var b := _house_in(id)
	if b != "" and main.batiments.nodes.has(b):
		main.batiments.nodes[b].node.visible = on
	if id == "quai" and is_instance_valid(main.city.ship):
		main.city.ship.visible = on
		main.city._gang.visible = on
	if id == "ponton" and main.sea._boat != null and is_instance_valid(main.sea._boat) and Navigation.store().ou.is_empty():
		main.sea._boat.visible = on


func _house_in(id: String) -> String:
	## Numéro du bâtiment qui fait bloc avec ce repère, « » s'il est ailleurs.
	var b: String = Places.DEDANS.get(id, "")
	var bid := main.batiments.find(b) if b != "" else ""
	if bid == "" or b == "port" and not Batiments.at_sea(Vector2(Jeu.monde.batiments[bid].x, Jeu.monde.batiments[bid].z)):
		return ""
	return bid


func _own_mark(id: String) -> Dictionary:
	## Ses propres obstacles et planchers : ils ne se gênent pas eux-mêmes.
	var r: Dictionary = main.places.own_of(id)
	var b := _house_in(id)
	var h: Dictionary = main.batiments.nodes.get(b, {})
	return {"shapes": r.get("shapes", []) + h.get("shapes", []), "floors": r.get("floors", []) + h.get("floors", []), "bati": b}


func move_mark(id: String) -> void:
	## Ce repère vient de changer de place : on le rebâtit là où il est, avec ce qui fait bloc avec lui.
	if id == "cabane":
		main.welcome.rebuild()
		return
	main.places.put_mark(id)
	var b: String = Places.DEDANS.get(id, "")
	var bid := main.batiments.find(b) if b != "" else ""
	if bid != "" and main.batiments.nodes.has(bid):
		main.batiments.refresh(bid)
	if id == "quai":
		main.city.moor()
	elif id == "ponton":
		main.sea._moor()


func _why_mark() -> String:
	if ghost.item in Places.DEDANS:
		return main.batiments.check_port(ghost.item, ghost, _own_mark(ghost.item))
	var c := Vector2(ghost.x, ghost.z)
	var D := main.world.data
	var half := _half()
	for i in 5:
		for j in 5:
			var q := Batiments.local2(c, deg_to_rad(ghost.r), half.x * (i - 2) * 0.5, half.y * (j - 2) * 0.5)
			var no := D.unfit(q.x, q.y)
			if no != "" or main.walk.floor_at(q.x, q.y) > -100.0:
				return no if no != "" else "Il faut un sol bien sec"
			if absf(D.height(q.x, q.y) - D.height(c.x, c.y)) > 0.45:
				return "Le sol penche trop. Aplanis-le ou cherche plus loin"
	var ign := poses().passing_shapes.duplicate()
	for k in (main.batiments.cabin.get("shapes", []) if ghost.item == "cabane" else main.places.own_of(ghost.item).get("shapes", [])):
		ign[k] = true
	if main.walk.hit(c, half, deg_to_rad(ghost.r), ign) != WalkMap.NONE:
		return "Un arbre, un objet ou un bâtiment gêne"
	for z_ in main.batiments.reserved():
		if c.distance_to(z_[0]) < float(z_[1]) + maxf(half.x, half.y):
			return "Laisse le passage libre devant la porte"
	return ""


func _dress_mark() -> void:
	_node.mesh = null
	var add := func(file: String, mesh: String, at: Vector3, turn := 0.0, mat: Material = null) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh(file, mesh)
		mi.material_override = mat if mat else main.world.objet_mat
		mi.position = at
		mi.rotation.y = turn
		_node.add_child(mi)
	var bid := _house_in(ghost.item)
	var look: Material = Batiments.material(Places.DEDANS.get(ghost.item, ""), int(Jeu.monde.batiments[bid].get("v", 0))) if bid != "" else null
	match ghost.item:
		"quai":
			add.call("ville_decor", "quai_ile", Vector3.ZERO)
			if bid != "":
				add.call("bat_grand_port", "grand_port", Vector3(Places.OFFICE.x, Places.DECK, Places.OFFICE.y), 0.0, look)
			add.call("ville_decor", "paquebot", Vector3(Places.SHIP.x, -0.05, Places.SHIP.y), 0.0, Modeles.objet(Ville.TINTS))
		"ponton":
			add.call("decors", "ponton", Vector3(0, Places.JETTY, -0.8))
			add.call("decors", "barque", Vector3(-2.05, 0.28, 6.6))
			if bid != "":
				add.call("bat_port", "port", Vector3(Places.HUT_AT.x, Places.JETTY, Places.HUT_AT.y), deg_to_rad(270.0), look)
				add.call("ville_decor", "socle_port", Vector3(Places.HUT_AT.x, Places.JETTY, Places.HUT_AT.y), deg_to_rad(270.0))
		"pierre":
			add.call("decors", "pierre_aube", Vector3.ZERO, 0.3, main.places.stone_mat)
		"cabane":
			add.call("bat_cabane", "cabane", Vector3.ZERO, 0.0, main.batiments.cabin.get("mat", null))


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
		"reperes":
			move_mark(id)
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
		"reperes":
			pass                             # il se rebâtit d'un bloc quand il a trouvé sa place
		_:
			if list == "arbres":
				main.pickups.unhang(id)
			main.nature.take_away(_kind_of_list(list), id)


static func _grow(r: Rect2, p: Vector2) -> Rect2:
	return Rect2(p, Vector2(0.01, 0.01)) if r.size == Vector2.ZERO else r.expand(p)


func _settle_spots(spots: PackedVector2Array, extra := 5.0) -> void:
	## La même chose que _settle, pour des endroits éloignés les uns des autres : par petits carrés. Le grand rectangle qui les contient tous
	## refaisait la moitié de l'île quand on déplaçait une maison loin de sa place, et l'image se figeait.
	if spots.is_empty():
		return
	if main.inside:
		main.room.walk.build_grid()
		return
	var squares := {}
	for p in spots:
		var c := Vector2i((p / 12.0).floor())
		squares[c] = (squares[c] as Rect2).expand(p) if squares.has(c) else Rect2(p, Vector2.ZERO)
	if squares.size() > 16:              # toute l'île d'un coup (on annule « Tout enlever ») : la carte se refait à côté, sans figer l'image
		main.walk.build_aside(true)
		for c: Vector2i in squares:
			var a: Rect2 = squares[c]
			main.world.refresh_grass(a.get_center(), a.size.length() * 0.5 + extra)
		squares.clear()
	for c: Vector2i in squares:
		var a: Rect2 = squares[c]
		main.walk.rebuild_box(a.grow(extra))
		main.world.refresh_grass(a.get_center(), a.size.length() * 0.5 + extra)
	main.outside.reserved = main.batiments.reserved()
	main.deco.touch()
	main.avent.touch()


func _settle(area: Rect2, extra := 5.0) -> void:
	## Remet d'accord chemins, herbe et zones réservées autour de ce qui a changé.
	if area.size == Vector2.ZERO:
		return
	if main.inside:
		main.room.walk.build_grid()
		return
	main.walk.rebuild_box(area.grow(extra))
	main.world.refresh_grass(area.get_center(), area.size.length() * 0.5 + extra)
	main.outside.reserved = main.batiments.reserved()
	main.deco.touch()
	main.avent.touch()


static func _reach_of(g: Dictionary) -> float:
	## Jusqu'où l'on sent, tout autour, ce que l'on vient de poser ou de retirer.
	return maxf(5.0, Batiments.half_of(g.item).length() + 2.0) if g.genre == "batiment" else 5.0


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
	if Batiments.on_water(b):
		main.cam.dist = maxf(main.cam.dist, 26.0)
		var o := main.batiments.suggest_sea(b, Vector2(focus.global_position.x, focus.global_position.z))
		var at := Vector2(o.get("x", focus.global_position.x), o.get("z", focus.global_position.z))
		ghost = {"genre": "batiment", "item": b, "x": at.x, "z": at.y, "r": o.get("r", 0.0), "v": 0, "h": 0.0, "ok": false, "why": ""}
		_dress()
		_place()
		_glide_to(at)
		return
	var r := snappedf(rad_to_deg(main.cam.yaw), 22.5)
	# le fantôme se présente d'emblée sur une place libre, la plus proche possible
	var from := Vector2(focus.global_position.x, focus.global_position.z)
	var c := main.batiments.suggest(b, from, r)
	for turn: float in [45.0, -45.0, 90.0, -90.0, 180.0]:
		if main.batiments.check(b, c.x, c.y, r) == "":
			break
		r += turn                        # pas de place dans ce sens : on essaie en tournant la maison
		c = main.batiments.suggest(b, from, r)
	if main.batiments.check(b, c.x, c.y, r) != "":
		# rien de tout à fait libre : la place la plus proche où seuls des arbres ou des objets gênent. Ils reviendront dans la réserve.
		r = snappedf(rad_to_deg(main.cam.yaw), 22.5)
		_pretend(_loose_things())
		for turn: float in [0.0, 45.0, 45.0, 45.0]:
			r += turn
			c = main.batiments.suggest(b, from, r, true)
			if main.batiments.check(b, c.x, c.y, r) == "":
				break
		_pretend([])
	ghost = {"genre": "batiment", "item": b, "x": c.x, "z": c.y, "r": r, "v": 0, "h": 0.0, "ok": false, "why": ""}
	_dress()
	_move_to(c)
	_glide_to(c)


func _glide_to(c: Vector2) -> void:
	## La vue accompagne le fantôme quand il se présente loin du centre de l'écran.
	var to := Vector3(c.x, focus.global_position.y, c.y)
	if focus.global_position.distance_to(to) > 3.0:
		create_tween().tween_property(focus, "global_position", to, 0.55).set_trans(Tween.TRANS_SINE)


func _keep_in_sight() -> void:
	## Ce que l'on tient vient de glisser hors de l'image, ou sous le catalogue : la vue va jusqu'à lui. Sinon, elle ne bouge pas.
	if main.inside:
		return                           # une pièce tient tout entière à l'image
	var s := main.get_viewport().get_visible_rect().size
	var p := ghost_screen()
	if p == Vector2.INF or not Rect2(70.0, 70.0, s.x - 140.0, s.y - 340.0).has_point(p):
		_glide_to(Vector2(ghost.x, ghost.z))


func start_bridge(kind: String) -> void:
	drop_ghost()
	tool = ""
	var c := focus.global_position
	ghost = {"genre": "pont", "item": kind, "x": c.x, "z": c.z, "r": 0.0, "v": 0, "h": 0.0, "ok": false, "why": ""}
	_dress()
	_move_to(Vector2(c.x, c.z))


func start_shape(id: String) -> void:
	## Une forme toute prête : elle se présente au milieu de l'écran, sur une place libre si possible.
	drop_ghost()
	tool = ""
	_unfirm()
	var g := main.ground_under(main.get_viewport().get_visible_rect().size * Vector2(0.5, 0.40))
	if g == Vector3.INF:
		g = focus.global_position
	ghost = {"genre": "forme", "item": id, "x": g.x, "z": g.z, "r": snappedf(rad_to_deg(main.cam.yaw), 45.0), "v": 0, "h": 0.0, "ok": false, "why": ""}
	_node.material_override = _shape_mat
	_node.visible = true
	var c := Vector2(g.x, g.z)
	_move_to(c)
	if not ghost.ok and id != "rampe":
		for ring in range(1, 9):
			for k in 10:
				ghost.x = snappedf(c.x + cos(TAU * k / 10.0) * ring * 1.5, GRID_OUT)
				ghost.z = snappedf(c.y + sin(TAU * k / 10.0) * ring * 1.5, GRID_OUT)
				if _why_shape() == "":
					_place()
					_glide_to(Vector2(ghost.x, ghost.z))
					return
		_move_to(c)


func next_size() -> void:
	brush_size = (brush_size + 1) % 3
	if ghost.get("genre", "") == "forme":
		_move_to(Vector2(ghost.x, ghost.z))
	state_changed.emit()


func pick(list: String, id: String) -> void:
	## Reprend un élément déjà en place pour le déplacer.
	drop_ghost()
	tool = ""
	var o: Dictionary = _record(list, id)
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
		"reperes":
			ghost = {"genre": "repere", "item": id, "x": o.x, "z": o.z, "r": o.r, "v": 0, "h": 0.0, "id": id}
			main.cam.dist = maxf(main.cam.dist, 20.0 if id in Places.DEDANS else main.cam.dist)
			_see_mark(id, false)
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
	return {"meuble": "poses", "batiment": "batiments", "pont": "ponts", "arbre": "arbres", "buisson": "buissons", "rocher": "rochers", "fleur": "fleurs", "repere": "reperes"}[ghost.genre]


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
			"repere":
				_see_mark(id, true)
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
			elif Db.items[ghost.item].has("photo"):
				_node.add_child(Cadres.quad(ghost.item, ghost.get("id", "")))
		"batiment":
			var b: String = ghost.item
			_node.mesh = Modeles.mesh("maison", "maison") if b == "maison" else Modeles.mesh("bat_" + b, b)
			_node.material_override = Batiments.material(b, ghost.v)
			if b == "grotte":
				var rock := MeshInstance3D.new()
				rock.mesh = Modeles.mesh("bat_grotte", "grotte_roche")
				rock.material_override = Batiments._cliff_rock()
				_node.add_child(rock)
		"pont":
			_node.mesh = Terrain.bridge_mesh(ghost.item)
			_node.material_override = main.world.objet_mat
		"repere":
			_dress_mark()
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
		"repere":
			return {"quai": Vector2(7.6, 4.5), "ponton": Vector2(1.1, 5.6), "pierre": Vector2(1.8, 1.8), "cabane": Vector2(1.44, 1.95)}[ghost.item]
		"fleur":
			return Vector2(0.22, 0.22)
	return Vector2(0.55, 0.55)


var _aim := Vector2.ZERO             ## ce que le doigt montre, avant que l'objet ne s'aligne


func _move_to(p: Vector2, h := 0.0) -> void:
	## Déplace le fantôme : aimantation douce, puis vérification.
	if ghost.is_empty():
		return
	var g := GRID_IN if main.inside else GRID_OUT
	_aim = p
	ghost.x = snappedf(p.x, g)
	ghost.z = snappedf(p.y, g)
	if ghost.genre == "forme" and ghost.item == "rampe":
		_lean(p)
	if ghost.genre == "batiment" and Batiments.on_water(ghost.item):
		ghost.merge(main.batiments.berth(ghost.item, p, ghost.get("id", "")), true)      # il se range tout seul contre le rivage
	if ghost.genre == "repere" and ghost.item in Places.DEDANS:
		ghost.merge(main.batiments.berth_port(ghost.item, p, _own_mark(ghost.item)), true)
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
	if ghost.genre == "forme":
		_show_shape()
		state_changed.emit()
		return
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
		"repere":
			y = 0.0 if ghost.item in Places.DEDANS else y
			_node.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(ghost.x, y, ghost.z))
			y = {"quai": Places.DECK, "ponton": Places.JETTY}.get(ghost.item, y)
		"pont":
			var k := float(ghost.get("l", 5.0)) / Terrain.bridge_length(ghost.item)
			y = float(ghost.get("y", 1.1))
			_node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(k, 1, 1)), Vector3(ghost.x, y, ghost.z))
		_:
			var s := 1.0
			if ghost.has("id"):
				var rec: Dictionary = Jeu.monde[list_of()][ghost.id]
				s = float(rec.get("s", 1.0)) * (Monde.taille_arbre(rec, Clock.tour) if ghost.genre == "arbre" else 1.0)
			elif ghost.genre == "arbre":
				s = 0.30
			_node.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3.ONE * s), Vector3(ghost.x, y, ghost.z))
	# place libre : le cadre reste au sol ; place prise : il passe devant tout, en rouge
	_plate_mat.no_depth_test = not ghost.ok or main.inside
	_plate_mat.albedo_color = (Color(0.36, 0.86, 0.60, 0.85) if _away.is_empty() else Color(1.0, 0.80, 0.34, 0.85)) if ghost.ok else Color(1.0, 0.36, 0.32, 0.72)
	var away := _away.filter(func(q: Array) -> bool: return not _needed(q))
	ghost["note"] = back_words(away.map(func(q: Array) -> String: return _store(q[0])[q[1]].i if q[0] == "poses" else item_of(_kind_of_list(q[0]), _store(q[0])[q[1]])), true)
	if away.size() < _away.size() and ghost.note == "":
		ghost["note"] = "L'établi fera un petit pas de côté"
	if ghost.genre == "batiment":
		hf += Vector2(0.32, 0.32)
	_plate.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(hf.x * 2.0, 1, hf.y * 2.0)), Vector3(ghost.x, y + 0.03, ghost.z) + o)
	if ghost.genre == "meuble" and Db.items[ghost.item].lieu == "mur":
		_plate.visible = false
	_node.set_meta("lift", 0.0)
	state_changed.emit()


# --- faire de la place : ce qui gêne revient dans la réserve ----------------------------------------------------------------------------

const TAILLES := {"arbres": 0.42, "buissons": 0.50, "rochers": 0.52, "fleurs": 0.12}

var _away: Array = []                ## ce qui gêne là où l'on veut poser : [[liste, identifiant], …]
var _aside: Array = []               ## ce qui vient de faire un pas de côté, au lieu d'aller dans la réserve


func why() -> String:
	## Raison pour laquelle on ne peut pas valider ici, ou « ». Un objet, une plante ou un rocher n'empêche rien : il reviendra dans la réserve.
	_away = []
	var no := _why_as_it_is()
	if no == "" or ghost.genre in ["forme", "pont"] or not fence.is_empty():
		return no
	var l := _in_the_way()
	if l.is_empty():
		return no
	_pretend(l)
	var again := _why_as_it_is()
	_pretend([])
	if again == "":
		_away = l
	return again


func _pretend(l: Array) -> void:
	## La vérification fait comme si tout cela était déjà rangé.
	var ids := {}
	var shapes := {}
	for q: Array in l:
		ids[q[1]] = true
		if q[0] == "poses":
			for s in poses()._shapes.get(q[1], []):
				shapes[s] = true
		elif main.nature._shape.has(q[1]):
			shapes[main.nature._shape[q[1]]] = true
	poses().passing = ids
	poses().passing_shapes = shapes
	main.batiments.passing = ids
	main.batiments.passing_shapes = shapes


func _footprints() -> Array:
	## La place que va prendre ce que l'on tient : [[centre, demi-tailles, angle], …].
	var c := Vector2(ghost.x, ghost.z)
	var yaw := deg_to_rad(ghost.r)
	match ghost.genre:
		"meuble":
			var it: Dictionary = Db.items[ghost.item]
			return [] if it.lieu == "mur" or ghost.has("s") else [[c, Poses._solid_half(it) + Vector2(0.02, 0.02), yaw]]
		"batiment":
			if Batiments.on_water(ghost.item):
				return []
			var s := Batiments.threshold_of(ghost.item)
			return [[c, Batiments.half_of(ghost.item) + Vector2(0.27, 0.27), yaw], [Batiments.local2(c, yaw, s.x, s.y), Vector2(0.62, 0.62), yaw]]
		"repere":
			if ghost.item in Places.DEDANS:
				var out := []
				for z: Array in Places.LAND:
					if z[0] == ghost.item:
						out.append([Places.from(ghost, z[1]), z[2], yaw])
				out.append([Places.from(ghost, Places.FOOT if ghost.item == "quai" else Vector2(0, -1.3)), Vector2(0.9, 0.9), yaw])
				return out
			return [[c, _half() + Vector2(0.1, 0.1), yaw]]
		"arbre":
			return [[c, Vector2(1.1, 1.1), 0.0]]
		"buisson", "rocher":
			return [[c, Vector2(0.56, 0.56), 0.0]]
	return [[c, Vector2(0.24, 0.24), 0.0]]


func _in_the_way() -> Array:
	var out := []
	var P := poses()
	var me: String = ghost.get("id", "")
	var flat: bool = ghost.genre == "meuble" and Db.items[ghost.item].get("plat", false)
	for f: Array in _footprints():
		var far: float = (f[1] as Vector2).length()
		for id: String in _close_to("poses", f[0], far + Poses.widest()):
			if not P.store.has(id):
				continue
			var o: Dictionary = P.store[id]
			if id == me or me != "" and o.get("s", "") == me or not Db.items.has(o.i) or out.has(["poses", id]):
				continue
			var it: Dictionary = Db.items[o.i]
			var hf := Poses._solid_half(it)
			var at := Vector2(o.x, o.z)
			if at.distance_to(f[0]) >= far + hf.length():
				continue                     # d'abord la distance : le reste est bien plus long à demander, et l'île compte des centaines d'objets
			if it.lieu == "mur" or it.get("plat", false) != flat and ghost.genre != "batiment" or o.get("s", "") != "" or stays(id, o):
				continue
			if WalkMap.boxes_touch(f[0], f[1], f[2], at, hf.max(Vector2(0.05, 0.05)), deg_to_rad(o.r)):
				out.append(["poses", id])
		if main.inside or flat:
			continue
		for list: String in TAILLES:
			var r: float = TAILLES[list]
			for id: String in _close_to(list, f[0], far + r * 1.5):
				if not Jeu.monde[list].has(id):
					continue
				var o: Dictionary = Jeu.monde[list][id]
				var at := Vector2(o.x, o.z)
				if id != me and at.distance_to(f[0]) < far + r * 1.5 and WalkMap.boxes_touch(f[0], f[1], f[2], at, Vector2(r, r), 0.0) and not out.has([list, id]):
					out.append([list, id])
	return out


const PARAGES := 8.0
var _near := {}                      ## liste -> carré de 8 m -> numéros : ce qui est posé ou pousse là. Relire toute l'île à chaque mouvement du doigt la figeait
var _near_key: Array = []


func _close_to(list: String, c: Vector2, reach: float) -> Array:
	## Ce qui se trouve dans les parages d'un endroit, dans cette liste. Le tri se refait dès que quelque chose est posé, retiré ou déplacé.
	var all := _store(list)
	if main.inside:
		return all.keys()
	var key := [main.walk.version, poses().store.size()]
	for l: String in TAILLES:
		key.append(Jeu.monde[l].size())
	if key != _near_key:
		_near.clear()
		_near_key = key
	if not _near.has(list):
		var squares := {}
		for id: String in all:
			var s := Vector2i((Vector2(all[id].x, all[id].z) / PARAGES).floor())
			if not squares.has(s):
				squares[s] = []
			squares[s].append(id)
		_near[list] = squares
	var out := []
	var lo := Vector2i(((c - Vector2(reach, reach)) / PARAGES).floor())
	var hi := Vector2i(((c + Vector2(reach, reach)) / PARAGES).floor())
	for i in range(lo.x, hi.x + 1):
		for j in range(lo.y, hi.y + 1):
			out.append_array((_near[list] as Dictionary).get(Vector2i(i, j), []))
	return out


func _loose_things() -> Array:
	## Tout ce qui peut revenir dans la réserve, sur toute l'île.
	var out := []
	var P := poses()
	for id: String in P.store:
		if Db.items.has(P.store[id].i) and not stays(id, P.store[id]) and not _needed(["poses", id]):
			out.append(["poses", id])
	for list: String in TAILLES:
		for id: String in Jeu.monde[list]:
			out.append([list, id])
	return out


func _needed(q: Array) -> bool:
	## Le seul établi de l'île : sans lui, plus rien ne se fabrique. Il se décale, il ne va jamais tout seul dans la réserve.
	if q[0] != "poses" or main.inside or not fence.is_empty() or main.outside.store.get(q[1], {}).get("i", "") != "etabli":
		return false
	return main.outside.store.values().filter(func(o: Dictionary) -> bool: return o.i == "etabli").size() == 1


func _back_now(back: Array) -> String:
	## Ce qui est revenu dans la réserve, et ce qui s'est seulement décalé.
	var out := back_words(back)
	if not _aside.is_empty():
		out += ("" if out == "" else ". ") + "%s : un petit pas de côté, ça gênait" % Db.items[_aside[0]].nom
	_aside = []
	return out


func stays(id: String, o: Dictionary) -> bool:
	## Ce que l'on ne range jamais tout seul : la boîte aux lettres, le panneau, la maison des bêtes, la tente où Aubin dort encore.
	if main.inside:
		return false
	return o.i in GARDES or o.i == "tente" and Jeu.quest("pierre") != "finie" or main.farm.why_stay(id) != ""


func put_away(l: Array) -> Array:
	## Range tout cela dans la réserve, avec ce qui est posé dessus. Rien n'est perdu, et l'on peut annuler. Rend les noms.
	var names := []
	for q: Array in l:
		var src := _store(q[0])
		if not src.has(q[1]):
			continue
		var ids := [q[1]]
		if q[0] == "poses":
			ids.append_array(poses().passengers(q[1]))
		for k: String in ids:
			var item: String = src[k].i if q[0] == "poses" else item_of(_kind_of_list(q[0]), src[k])
			_note(q[0], k)
			_note_reserve(item)
			if q[0] == "poses" and not main.inside and Potager.is_plot(item):
				_keep_crops(k)
			_hide(q[0], k)
			src.erase(k)
			Jeu.add_stock(item, 1)
			names.append(item)
	if not names.is_empty():
		Jeu.inventory_changed.emit()
	return names


static func back_words(names: Array, soon := false) -> String:
	## « Ton banc gênait : il est revenu dans ta réserve. »
	if names.is_empty():
		return ""
	var kinds := {}                      # par nom, comme on le lit : trois sortes de rochers, c'est « Rocher ×3 »
	for n: String in names:
		kinds[Db.items[n].nom] = int(kinds.get(Db.items[n].nom, 0)) + 1
	var said := "%d objets" % names.size()
	if kinds.size() <= 2:
		said = " et ".join(kinds.keys().map(func(k: String) -> String: return k if int(kinds[k]) == 1 else "%s ×%d" % [k, kinds[k]]))
	if soon:
		return "Pour faire de la place, ceci reviendra dans ta réserve : %s" % said
	return "%s : revenu dans ta réserve, ça gênait" % said if names.size() == 1 else "%s : revenus dans ta réserve, ça gênait" % said


func _why_as_it_is() -> String:
	var id: String = ghost.get("id", "")
	if not fence.is_empty() and Vector2(ghost.x, ghost.z).distance_to(fence.c) > float(fence.r):
		return "C'est hors de ton coin"
	match ghost.genre:
		"forme":
			return _why_shape()
		"meuble":
			return poses().check(ghost.item, ghost.x, ghost.z, ghost.r, id, ghost.h)
		"repere":
			return _why_mark()
		"batiment":
			if id == "" and not _afford(cost_of(ghost.item)):
				return Besoins.sentence(Besoins.rows(cost_of(ghost.item)))
			return main.batiments.check(ghost.item, ghost.x, ghost.z, ghost.r, id)
		"pont":
			if id == "" and not _afford(Terrain.bridge_info(ghost.item)):
				return Besoins.sentence(Besoins.rows(Terrain.bridge_info(ghost.item)))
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
	var ign := poses().passing_shapes.duplicate()
	var gone := poses().passing
	if main.nature._shape.has(id):
		ign[main.nature._shape[id]] = true
	if main.walk.hit(p, Vector2(r, r), 0.0, ign) != WalkMap.NONE:
		return "Quelque chose pousse ou se trouve déjà ici"
	for z_ in main.reserved_spots():
		if p.distance_to(z_[0]) < float(z_[1]) + r * 0.6:
			return "Laisse le passage libre ici"
	for f in Jeu.monde.fleurs:
		if f != id and not gone.has(f) and Vector2(Jeu.monde.fleurs[f].x, Jeu.monde.fleurs[f].z).distance_to(p) < (0.32 if ghost.genre == "fleur" else r + 0.15):
			return "Une fleur pousse déjà ici"
	if gone.is_empty() and main.garden.covers(p.x, p.y):
		return "Il y a un potager ici"
	if ghost.genre == "arbre":
		for k in Jeu.monde.arbres:
			if k != id and not gone.has(k) and Vector2(Jeu.monde.arbres[k].x, Jeu.monde.arbres[k].z).distance_to(p) < 1.5:
				return "Un arbre a besoin de place"
	return ""


func free_for(kind: String, item: String, p: Vector2, id := "") -> bool:
	## Cette plante, cet arbre ou ce rocher peut-il aller là ?
	var held := ghost
	ghost = {"genre": kind, "item": item, "x": p.x, "z": p.y, "r": 0.0}
	var no := _why_nature(id)
	ghost = held
	return no == ""


static func cost_of(b: String) -> Dictionary:
	return Plans.cost(b)


func _afford(c: Dictionary) -> bool:
	return Jeu.loose() or int(Jeu.state.songes) >= int(c.prix) and Jeu.has_all(c.mat)


func turn(sens := 1) -> void:
	if ghost.is_empty() or (ghost.genre == "meuble" and Db.items[ghost.item].lieu == "mur") or ghost.genre == "batiment" and Batiments.on_water(ghost.item) or ghost.genre == "repere" and ghost.item in Places.DEDANS:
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
	if ghost.genre == "forme":
		return _confirm_shape()
	var fresh := not ghost.has("id")
	if fresh and ghost.genre not in ["batiment", "pont"] and Jeu.in_stock(ghost.item) <= 0:
		return false
	_begin()
	var list := list_of()
	var src := _store(list)
	var id: String = ghost.get("id", "")
	var area := _grow(Rect2(), Vector2(ghost.x, ghost.z))
	if fresh:
		id = Monde.numero(main.room.numbers() if main.inside else Jeu.monde) if ghost.genre != "batiment" else String(ghost.item)
	var steps := _away.filter(_needed)   # l'établi se décalera, une fois la place prise
	var back := put_away(_away.filter(func(q: Array) -> bool: return q not in steps))      # le reste nous revient
	_aside = []
	_note(list, id)
	var rec := {}
	_was = {}
	if not fresh:
		rec = _record(list, id).duplicate(true)
		_was = rec.duplicate()
		area = _grow(area, Vector2(rec.x, rec.z))
	var door0 := Vector2.INF             # là où l'allée arrivait, avant qu'un port ne parte avec sa maison
	if ghost.genre == "repere":
		var bid := _house_in(ghost.item)
		if bid != "":
			door0 = Voirie.door_of(Jeu.monde.batiments[bid])
			_note("batiments", bid)
			Jeu.monde.batiments[bid].merge(Places.house_of(ghost.item, ghost), true)
		for q: Vector2 in [Vector2(-9, -9), Vector2(9, 9)]:
			area = _grow(_grow(area, Vector2(rec.x, rec.z) + q), Vector2(ghost.x, ghost.z) + q)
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
				rec["fixe"] = 2          # un cadeau du village ressort de la réserve : il compte comme le nôtre, mais ne se vend pas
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
				rec["j"] = Clock.tour if not Jeu.loose() else 0
				if int(rec.j) > 0:
					Ouvrages.begin(rec, Ouvrages.seconds_for(cost_of(ghost.item)))
		"pont":
			rec.merge(ghost.at, true)
			rec["s"] = ghost.item
			if fresh and not Jeu.loose():
				Ouvrages.begin(rec, Ouvrages.seconds_for(Terrain.PONTS[ghost.item]))
		"repere":
			pass
		"arbre":
			if fresh:
				rec = {"t": Db.items[ghost.item].arbre, "s": snappedf(randf_range(0.90, 1.08), 0.01), "j": Clock.tour}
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
		if ghost.genre == "batiment" and Batiments.on_water(ghost.item):
			var way := main.batiments.gangway(ghost.item, Vector2(rec.x, rec.z), deg_to_rad(rec.r))
			rec["g"] = [snappedf(way.bout.x, 0.1), snappedf(way.bout.y, 0.1)]      # le pied de sa passerelle : la rue y va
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
	var beside := PackedVector2Array()   # la boîte aux lettres, l'établi qui s'est décalé
	if post != "":
		poses().put(post)
		beside.append(Vector2(src_poses()[post].x, src_poses()[post].z))
		area = _grow(area, beside[-1])
	for q: Array in steps:
		if _step_aside(q[1]):
			_aside.append(main.outside.store[q[1]].i)
			beside.append(Vector2(main.outside.store[q[1]].x, main.outside.store[q[1]].z))
			area = _grow(area, beside[-1])
		else:
			back.append_array(put_away([q]))
	var far: bool = not fresh and not main.inside and ghost.genre != "repere" and Vector2(_was.x, _was.z).distance_to(Vector2(ghost.x, ghost.z)) > 14.0
	if far:                              # loin de son ancienne place : chaque bout pour lui
		_settle_spots(PackedVector2Array([Vector2(_was.x, _was.z), Vector2(ghost.x, ghost.z)]), _reach_of(ghost))
		_settle_spots(beside, 3.0)
	else:
		_settle(area, _reach_of(ghost))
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
	elif door0 != Vector2.INF and fence.is_empty():
		picked += _alley(door0)
	_commit()
	_away = []
	if not (back.is_empty() and _aside.is_empty()) and ui:
		ui.say(_back_now(back), 4.0)
	elif picked > 0 and ui:
		ui.say("%d fleur%s dans ta réserve" % [picked, "s rangées" if picked > 1 else " rangée"], 3.0)
	Son.play("poser" if ghost.genre not in ["batiment", "repere"] else "marteau", -2.0, randf_range(0.95, 1.05))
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
	"portail_rollers": ["Garde-le dehors, où tu veux : c'est l'entrée du circuit", "circuit"],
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
	var spots := PackedVector2Array()
	for k: String in r.cases:
		if not _cur.chemins.has(k):
			_cur.chemins[k] = r.cases[k]
		spots.append(main.terrain.pos_of(main.terrain._ij(k)))
	_settle_spots(spots, 2.0)
	return _store_flowers_on(r.trace)


func _store_flowers_on(trace: PackedVector2Array) -> int:
	## Les fleurs qui poussaient sur le tracé d'une allée.
	if trace.is_empty():
		return 0
	var around := Rect2(trace[0], Vector2.ZERO)
	for p in trace:
		around = around.expand(p)
	around = around.grow(0.55)
	var line := Array(trace)
	var n := 0
	for id: String in Jeu.monde.fleurs.keys():
		var q := Vector2(Jeu.monde.fleurs[id].x, Jeu.monde.fleurs[id].z)
		if around.has_point(q) and line.any(func(p: Vector2) -> bool: return absf(q.x - p.x) < 0.55 and absf(q.y - p.y) < 0.55):
			_store_flower(id)
			n += 1
	return n


func _store_flowers(c: Vector2, hf: Vector2, yaw: float) -> int:
	## Les fleurs qui poussaient là partent dans la réserve : rien n'est perdu, et l'on peut annuler.
	var n := 0
	for id: String in Jeu.monde.fleurs.keys():
		var f: Dictionary = Jeu.monde.fleurs[id]
		var l := (Vector2(f.x, f.z) - c).rotated(yaw)
		if absf(l.x) >= hf.x + 0.10 or absf(l.y) >= hf.y + 0.10:
			continue
		_store_flower(id)
		n += 1
	return n


func _store_flower(id: String) -> void:
	var item := item_of("fleur", Jeu.monde.fleurs[id])
	_note("fleurs", id)
	_note_reserve(item)
	_hide("fleurs", id)
	Jeu.monde.fleurs.erase(id)
	Jeu.add_stock(item, 1)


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
	if not ghost.has("id") or ghost.genre == "repere" or ghost.genre == "batiment" and not Jeu.creative():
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
			var c: Dictionary = Terrain.bridge_info(item)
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
	var wide := _reach_of(ghost)
	ghost = {}
	_node.visible = false
	_plate.visible = false
	_settle(area, wide)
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
	var goals := {"le ponton": Places.at("ponton", Vector2(0, 6.0)), "la Pierre d'aube": Places.at("pierre", Vector2(1.2, 1.9))}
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


const GLISSE := {"forme": [9.0, 0.75], "batiment": [8.0, 0.75], "arbre": [3.0, 0.5], "pont": [5.0, 0.5]}      ## jusqu'où cela glisse, et par quels pas


func let_go() -> void:
	## Le doigt se lève sur une place prise : ce que l'on tient glisse tout seul jusqu'à la place libre la plus proche. Le bouton vert marche toujours.
	if ghost.is_empty() or ghost.ok or ghost.genre == "batiment" and Batiments.on_water(ghost.item):
		return
	if ghost.genre == "forme" and ghost.item == "rampe" or ghost.genre == "meuble" and Db.items[ghost.item].lieu == "mur":
		return
	var c := Vector2(ghost.x, ghost.z)
	var h: float = ghost.get("h", 0.0)
	var was: String = ghost.why
	var from := _node.transform
	if ghost.genre == "repere" and ghost.item in Places.DEDANS:
		_seek_berth()
		return
	var g := GRID_IN if main.inside else GRID_OUT
	var way: Array = GLISSE.get(ghost.genre, [2.0, 0.25])
	if main.inside:
		way = [1.6, 0.2]
	if ghost.genre == "meuble":
		ghost.h = 0.0
		ghost.erase("s")
	if ghost.genre == "batiment":
		main.batiments.searching(true, ghost.get("id", ""))
	var found := _slide_free(c, way, g)
	main.batiments.searching(false)
	if not found:
		_move_to(c, h)
		return
	_keep_in_sight()
	_slide_from(from)
	if ui and String(ghost.get("note", "")) == "":
		ui.say(aside_words(was), 3.2)      # ce qui va revenir dans la réserve est plus important : il passe devant
	elif ui:
		ui.hush()


func _slide_free(c: Vector2, way: Array, g: float) -> bool:
	## La place libre la plus proche, en cercles de plus en plus larges. Vrai si ce que l'on tient s'y est posé.
	for ring in range(1, int(way[0] / way[1]) + 1):
		var n := maxi(8, mini(24, ring * 6))
		for k in n:
			var q := (c + Vector2.from_angle(TAU * k / n) * ring * float(way[1])).snapped(Vector2(g, g))
			ghost.x = q.x
			ghost.z = q.y
			if why() != "":
				continue
			_move_to(q)
			if ghost.ok:
				return true
	return false


func _seek_berth() -> void:
	## Le doigt s'est levé là où le port ne tient pas : on cherche la bonne place la plus proche, un bout de plage par image, sans à-coup.
	var id: String = ghost.item
	var aim := _aim
	var own := _own_mark(id)
	var from := _node.transform
	for k: float in Batiments.LE_LONG:
		if ghost.get("item", "") != id or _aim != aim or ghost.ok:
			return                           # on l'a repris en main, ou lâché
		var got := main.batiments.berth_along(id, aim, k, own)
		if not got.is_empty() and got[1]:
			ghost.merge(got[0], true)
			_place()
			_keep_in_sight()
			if ghost.ok:
				_slide_from(from)
			return
		await main.get_tree().process_frame


static func aside_words(was: String) -> String:
	## « Je l'ai décalé un peu : un bâtiment est trop près. »
	var no := was.get_slice(" : ", 0)
	return "Je l'ai décalé un peu : %s" % (no.left(1).to_lower() + no.substr(1))


func _slide_from(from: Transform3D) -> void:
	## On voit l'objet glisser vers sa nouvelle place, au lieu de sauter.
	Son.play("tourner", -6.0, 0.9)
	var to := _node.transform
	_node.transform = from
	var t := _node.create_tween()
	t.tween_method(func(k: float) -> void:
		if not ghost.is_empty() and _node.visible:
			_node.position = from.origin.lerp(to.origin, k)
			_node.set_meta("lift", 0.0), 0.0, 1.0, 0.16).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void:
		if not ghost.is_empty():
			_node.position = to.origin
			_node.set_meta("lift", 0.0))


# --- rien ne reste coincé -------------------------------------------------------------------------------------------------------------

func free_stuck() -> Array:
	## Ce qui est coincé dans un mur, sous l'eau ou contre une falaise nous revient. Rend les noms.
	if main.inside or not fence.is_empty() or Jeu.right() < Protocole.Droit.CONSTRUIRE:
		return []
	var D := main.world.data
	var l := []
	var ground := func(x: float, z: float) -> bool:
		var w := D.level(x, z)
		return w > IslandData.SEC and w - D.height(x, z) > 0.04 or D.slope(x, z) > 0.95
	for id: String in main.outside.store:
		var o: Dictionary = main.outside.store[id]
		if not Db.items.has(o.i) or o.get("s", "") != "" or main.walk.floor_at(o.x, o.z) > -100.0:
			continue
		if ground.call(o.x, o.z) or main.batiments.covers(o.x, o.z, -0.10):
			l.append(["poses", id])
	for list: String in TAILLES:
		for id: String in Jeu.monde[list]:
			var o: Dictionary = Jeu.monde[list][id]
			if main.batiments.covers(o.x, o.z, -0.10) or list != "rochers" and ground.call(o.x, o.z):
				l.append([list, id])
	return _set_free(l)


func _set_free(l: Array) -> Array:
	## La boîte aux lettres, le panneau et la maison des bêtes ne vont pas dans la réserve : ils font un pas de côté.
	var out := []
	_aside = []
	for q: Array in l:
		if q[0] == "poses" and (stays(q[1], main.outside.store[q[1]]) or _needed(q)):
			if _step_aside(q[1]):
				_aside.append(main.outside.store[q[1]].i)
			elif not stays(q[1], main.outside.store[q[1]]):
				out.append(q)
		else:
			out.append(q)
	return put_away(out)


func _step_aside(id: String) -> bool:
	var o: Dictionary = main.outside.store[id]
	var home := main.batiments.threshold("maison")
	if home == Vector2.INF:
		home = Main.START
	for ring in range(1, 40):
		var n := mini(28, 6 + ring * 2)
		for k in n:
			var q := (Vector2(o.x, o.z) + Vector2.from_angle(TAU * k / n) * ring * 0.5).snapped(Vector2(GRID_OUT, GRID_OUT))
			if main.outside.check(o.i, q.x, q.y, o.r, id) != "" or not main.walk.connected(home, q + Vector2(0, 0.9)):
				continue
			_note("poses", id)
			_hide("poses", id)
			o.x = q.x
			o.z = q.y
			_show("poses", id)
			main.outside.refresh(id)
			return true
	return false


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
		return
	if not fence.is_empty() and (hit[0] != "poses" or int(poses().store[hit[1]].get("pret", 0)) != int(fence.qui)):
		Son.play("refus", -8.0)
		if ui:
			ui.say("Celui-là n'est pas dans ta malle")
		return
	if Jeu.guest() and not Jeu.creative() and not Jeu.partner() and hit[0] in ["batiments", "ponts", "reperes"]:
		Son.play("refus", -8.0)
		if ui:
			ui.say("Les bâtiments et les ponts, c'est l'affaire de %s" % main.share.host_name)
		return
	pick(hit[0], hit[1])


static func movable(_b: String) -> bool:
	## Tout se déplace : sa maison, les boutiques, la mairie, la gare… Les deux ports partent avec leur quai (voir « reperes »).
	return true


func find_at(screen: Vector2) -> Array:
	## Élément dont le dessin passe le plus près du doigt : [liste, numéro]. Tout se prend : les objets d'abord, puis les bâtiments, les ponts
	## et les ports, et enfin la verdure et les rochers, pour qui vise bien.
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
			var block := ""
			for m: String in Places.DEDANS:
				if _house_in(m) == id:
					block = m
			test.call("batiments" if block == "" else "reperes", id if block == "" else block, p + Vector3(0, 0.6, 0), p + Vector3(0, 2.6, 0), 46.0)
	if main.places.visible:
		for m: Array in [["quai", Vector3(-6, 1.3, 0)], ["quai", Vector3(0, 1.3, 0)], ["quai", Vector3(6, 1.3, 0)], ["quai", Vector3(-9, 2.6, 8.85)], ["quai", Vector3(-1, 2.6, 8.85)], ["quai", Vector3(7, 2.6, 8.85)], ["ponton", Vector3(0, 0.7, 1)], ["ponton", Vector3(0, 0.7, 5)], ["ponton", Vector3(0, 0.7, 9)]]:
			var q := Places.at(m[0], Vector2(m[1].x, m[1].z))
			var p := Vector3(q.x, m[1].y, q.y)
			if p.distance_to(cam.global_position) < 50.0:
				test.call("reperes", m[0], p, p + Vector3(0, 0.4, 0), 24.0)
		var st := Places.at("pierre")
		var sp := main.world.ground_pos(st.x, st.y)
		if sp.distance_to(cam.global_position) < 42.0:
			test.call("reperes", "pierre", sp + Vector3(0, 0.2, 0), sp + Vector3(0, 1.8, 0), 34.0)
		if not main.batiments.cabin.is_empty() and main.batiments.cabin.at.distance_to(cam.global_position) < 42.0:
			test.call("reperes", "cabane", main.batiments.cabin.at + Vector3(0, 0.5, 0), main.batiments.cabin.at + Vector3(0, 2.2, 0), 34.0)
	if fence.is_empty():
		# la verdure et les rochers : il faut viser plus juste, pour ne pas les prendre à la place d'un objet
		for l: Array in [["arbres", 1.5, -22.0], ["buissons", 0.5, -18.0], ["rochers", 0.6, -14.0 if not ui or ui.tab != "roche" else 34.0], ["fleurs", 0.25, -34.0]]:
			for id: String in Jeu.monde[l[0]]:
				var o: Dictionary = Jeu.monde[l[0]][id]
				if absf(float(o.x) - cam.global_position.x) > 34.0 or absf(float(o.z) - cam.global_position.z) > 34.0:
					continue
				var p := main.world.ground_pos(o.x, o.z)
				test.call(l[0], id, p + Vector3(0, 0.05, 0), p + Vector3(0, l[1], 0), l[2])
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
		_path = PackedVector2Array()
	if tool in SHAPES:
		_trace(p)                        # rien ne bouge encore : on voit où ça va, et c'est fait quand le doigt se lève
		return
	_show_brush(g)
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
var _path := PackedVector2Array()    ## le trait en cours, sur l'île


func _trace(p: Vector2) -> void:
	## Suit le doigt et montre, en transparence, ce que le trait va donner.
	if not _path.is_empty() and _path[-1].distance_to(p) < 0.16:
		return
	_path.append(p)
	_plate.visible = false
	var loop := Formes.closes(_path)
	var poly := Formes.stroke(_path, radius(), loop)
	if poly.size() < 3:
		return
	var D := main.world.data
	var part := {"p": poly, "y": func(e: Vector2) -> float: return maxf(D.height(e.x, e.y), D.level(e.x, e.y)) + 0.07, "c": Formes.EAU if tool == "eau" else Formes.PLAT}
	if tool in ["etage1", "etage2", "etage3"]:
		var low := INF
		for e in poly:
			low = minf(low, D.height(e.x, e.y))
		part = {"p": poly, "y": Terrain.ETAGES[int(tool.right(1))] + 0.03, "bas": low - 0.1, "c": Formes.HERBE, "m": Formes.PAROI}
	_node.mesh = Formes.ghost([part])
	_node.material_override = _shape_mat
	_node.transform = Transform3D()
	_node.set_meta("lift", 0.0)
	_node.visible = true
	_shape_mat.albedo_color = Color.WHITE
	_shape_mat.no_depth_test = tool in ["eau", "terre", "etage0"]


func _draw_path() -> void:
	## Le doigt se lève : le trait est remis au propre, puis la falaise ou l'eau se fait d'un seul coup.
	_node.visible = false
	if _path.is_empty():
		return
	var te := main.terrain
	var q := Formes.clean(_path)
	var p: PackedVector2Array = q.p
	_path = PackedVector2Array()
	var wide := Formes.stroke(p, radius(), q.rond)
	if tool != "terre" and wide.size() >= 3:
		_merge(te.sharpen(te.inside(wide, NETTE), _fixed_ground))
	_worked = 0
	if q.rond:
		var poly := Formes.stroke(p, radius(), true)
		var c := Vector2.ZERO
		for e in poly:
			c += e / poly.size()
			_stroke_box = _grow(_stroke_box, e)
		match tool:
			"eau":
				_merge(te.soak(te.inside(poly, Formes.MARGE), te.water_level(c, 1.6), _fixed_ground))
			"terre":
				_merge(te.dry(te.inside(poly, Formes.MARGE), _fixed_ground))
			_:
				_merge(te.raise(te.inside(poly, 0.9), Terrain.ETAGES[int(tool.right(1))], _fixed_ground))
	else:
		var from := p[0]
		_stroke_box = _grow(_stroke_box, from)
		var stops := PackedVector2Array()
		for k in maxi(1, p.size() - 1):
			var to := p[mini(k + 1, p.size() - 1)]
			var steps := maxi(1, ceili(p[k].distance_to(to) / 1.2))
			for n in range(1, steps + 1):
				stops.append(p[k].lerp(to, float(n) / steps))
		var levels := te.water_levels(stops, radius() + 1.0) if tool == "eau" else PackedFloat32Array()
		var at := 0
		for k in maxi(1, p.size() - 1):
			var to := p[mini(k + 1, p.size() - 1)]
			var steps := maxi(1, ceili(from.distance_to(to) / 1.2))
			var a := from
			for n in range(1, steps + 1):
				var b := from.lerp(to, float(n) / steps)
				match tool:
					"eau":
						_merge(te.dig(a, b, radius(), _fixed_ground, levels[at]))
						at += 1
					"terre":
						_merge(te.fill(a, b, radius(), _fixed_ground))
					_:
						_merge(te.cliff(a, b, int(tool.right(1)), radius(), _fixed_ground))
				a = b
			from = to
			_stroke_box = _grow(_stroke_box, to)
	_nothing()
	if not (_cur.relief.is_empty() and _cur.eau.is_empty()):
		Son.play("bulle" if tool == "eau" else "terrain", -5.0, randf_range(0.9, 1.0))
		Settings.vibrate(16)


# --- les formes toutes prêtes ------------------------------------------------------------------------------------

func _lean(p: Vector2) -> void:
	## Une rampe cherche la falaise la plus proche et se tourne vers elle.
	var D := main.world.data
	var best := {}
	for k in 24:
		var dir := Vector2.from_angle(TAU * k / 24.0)
		for n in 15:
			var a := p + dir * (n * 0.25 - 0.5)
			var b := a + dir * 0.8
			var dh := D.height(b.x, b.y) - D.height(a.x, a.y)
			if dh > 1.2 and D.level(a.x, a.y) <= IslandData.SEC:
				if best.is_empty() or absf(n * 0.25 - 0.5) < best.d:
					best = {"d": absf(n * 0.25 - 0.5), "at": a + dir * 0.4, "dir": dir, "low": D.height(a.x, a.y), "high": D.height(b.x, b.y)}
				break
	ghost.erase("run")
	if best.is_empty():
		return
	var at: Vector2 = best.at
	var way: Vector2 = best.dir
	for turn in 2:
		var tr := Relief.trace(D, at, best.low, best.high)
		if tr.z == INF or absf(tr.z) > 1.2:
			break
		way = Vector2(tr.x, tr.y)
		at -= way * tr.z
	ghost.x = at.x
	ghost.z = at.y
	ghost.r = rad_to_deg(atan2(-way.x, -way.y))
	ghost["run"] = clampf((float(best.high) - float(best.low)) / Formes.MONTE, 3.4, 13.0)


func _why_shape() -> String:
	## Une forme est posée tout entière, ou pas du tout : c'est pour ça qu'elle est toujours propre.
	var D := main.world.data
	var te := main.terrain
	var c := Vector2(ghost.x, ghost.z)
	var id: String = ghost.item
	var ground := D.height(c.x, c.y)
	ghost["sol"] = ground
	if id == "rampe" and not ghost.has("run"):
		return "Approche-la d'une falaise : elle se tournera toute seule"
	var parts := Formes.placed(id, brush_size, c, deg_to_rad(ghost.r), float(ghost.get("run", 0.0)))
	var gentle: bool = id in Formes.DOUCES
	if parts[0].g == "haut":
		var up := -1
		for k in Terrain.ETAGES.size():
			if Terrain.ETAGES[k] > ground + 0.9:
				up = k
				break
		if up < 0:
			return "C'est déjà tout en haut : trois étages, pas plus"
		ghost["haut"] = Terrain.ETAGES[up]
		ghost["run"] = (Terrain.ETAGES[up] - ground) / Formes.MONTE
		parts = Formes.placed(id, brush_size, c, deg_to_rad(ghost.r), float(ghost.run))
	var soft := 0
	for l: Dictionary in parts:
		var poly: PackedVector2Array = l.p if l.has("p") else Formes.strip(l.a, l.b, float(l.r) + 0.2)
		var lo := poly[0]
		var hi := poly[0]
		for v in poly:
			lo = lo.min(v)
			hi = hi.max(v)
		var c0 := te.node_at(lo)
		var c1 := te.node_at(hi)
		var level := te.water_level(l.at, 1.6) if l.g == "eau" and not l.has("haute") else 0.0
		for pas: int in [4, 1]:              # un point sur seize d'abord : une place prise se voit tout de suite, sans la regarder en entier
			for i in range(c0.x + pas / 2, c1.x + 1, pas):
				for j in range(c0.y + pas / 2, c1.y + 1, pas):
					var q := te.pos_of(Vector2i(i, j))
					if not Geometry2D.is_point_in_polygon(q, poly):
						continue
					var k := j * D.n + i
					if i < 3 or j < 3 or i > D.n - 4 or j > D.n - 4 or not te.editable(k):
						if gentle:
							continue
						return "Trop près du bord de l'île"
					soft += 1
					if gentle:
						continue
					var no := _firm_why(q)
					if no != "":
						return no
					if l.g == "eau" and not l.has("haute") and D.water[k] <= IslandData.SEC and (absf(D.heights[k] - level) > 1.05 or te.hillside(k)):
						return "Il faut un sol à la même hauteur partout"
	if gentle and soft == 0:
		return "La plage garde sa forme"
	for l: Dictionary in parts:
		if l.g == "rampe":
			var foot := D.height(l.a.x, l.a.y)
			if D.level(l.a.x, l.a.y) > IslandData.SEC:
				return "Le bas de la rampe tomberait dans l'eau"
			if absf(foot - (ground if id == "montee" else D.height((l.a as Vector2).lerp(l.b, 0.35).x, (l.a as Vector2).lerp(l.b, 0.35).y))) > 0.5:
				return "Il faut un peu de place devant, au pied de la falaise"
	return ""


func _show_shape() -> void:
	## Le fantôme d'une forme, à la hauteur qu'elle aura.
	var D := main.world.data
	var c := Vector2(ghost.x, ghost.z)
	var yaw := deg_to_rad(ghost.r)
	var ground: float = ghost.get("sol", D.height(c.x, c.y))
	var top: float = float(ghost.get("haut", ground + 1.9)) - ground
	var at := func(e: Vector2) -> Vector2: return Formes.to_world(e, c, yaw)
	var on := func(e: Vector2) -> float:
		var w: Vector2 = at.call(e)
		return maxf(D.height(w.x, w.y), D.level(w.x, w.y)) - ground + 0.08
	var parts := []
	for l: Dictionary in Formes.layers(ghost.item, brush_size, float(ghost.get("run", 0.0))):
		match l.g:
			"haut":
				parts.append({"p": l.p, "y": top + 0.03, "bas": -0.6, "c": Formes.HERBE, "m": Formes.PAROI})
			"eau":
				if l.has("haute"):
					var on_top: Array = Geometry2D.intersect_polygons(l.p, parts[0].p)
					if not on_top.is_empty():
						parts.append({"p": on_top[0], "y": top + 0.08, "c": Formes.EAU})
				else:
					parts.append({"p": l.p, "y": on if parts.is_empty() else 0.08, "c": Formes.EAU})
			"rampe":
				var a: Vector2 = l.a
				var b: Vector2 = l.b
				var wa: Vector2 = at.call(a)
				var wb: Vector2 = at.call(b)
				var ya := D.height(wa.x, wa.y) - ground
				var yb := top if ghost.item == "montee" else D.height(wb.x, wb.y) - ground
				parts.append({"p": Formes.strip(a, b, l.r), "y": func(e: Vector2) -> float: return lerpf(ya, yb, clampf((e - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)) + 0.06, "bas": minf(ya, yb) - 0.4, "c": Formes.SABLE, "m": Formes.PAROI})
			_:
				parts.append({"p": l.p, "y": on, "c": Formes.PLAT})
	_node.mesh = Formes.ghost(parts)
	_node.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, ground, c.y))
	_node.set_meta("lift", 0.0)
	_node.visible = true
	_plate.visible = false
	_shape_mat.albedo_color = Color.WHITE if ghost.ok else Color(1.0, 0.50, 0.46, 0.92)
	_shape_mat.no_depth_test = parts.all(func(q: Dictionary) -> bool: return not q.has("bas"))


func _confirm_shape() -> bool:
	## La forme se fait d'un seul coup, telle qu'on la voyait.
	var te := main.terrain
	var D := main.world.data
	var g := ghost
	var high: float = g.get("haut", 0.0)
	var stay := func(q: Vector2, to := INF) -> bool: return D.height(q.x, q.y) > high + 0.3 or _fixed_ground(q, to)
	_begin(true)
	_stroke_box = Rect2()
	if g.item != "origine":
		for l: Dictionary in Formes.placed(g.item, brush_size, Vector2(g.x, g.z), deg_to_rad(g.r), float(g.get("run", 0.0))):
			_merge(te.sharpen(te.inside(l.p if l.has("p") else Formes.strip(l.a, l.b, l.r), NETTE), _fixed_ground))
	_worked = 0
	for l: Dictionary in Formes.placed(g.item, brush_size, Vector2(g.x, g.z), deg_to_rad(g.r), float(g.get("run", 0.0))):
		for e: Vector2 in (l.p if l.has("p") else PackedVector2Array([l.a, l.b])):
			_stroke_box = _grow(_stroke_box, e)
		match l.g:
			"haut":
				_merge(te.raise(te.inside(l.p, 0.9), high, stay))
			"eau":
				_merge(te.soak(te.inside(l.p, Formes.MARGE), high - Terrain.RETRAIT if l.has("haute") else te.water_level(l.at, 1.6), _fixed_ground))
			"rampe":
				var r := te.ramp(l.a, l.b, l.r, _fixed_ground)
				if not r.has("non"):
					_merge(r)
			"plaine":
				_merge(te.dry(te.inside(l.p, Formes.MARGE), _fixed_ground))
				_merge(te.raise(te.inside(l.p, 0.9), Terrain.ETAGES[0], _fixed_ground))
			"origine":
				_merge(te.restore(te.inside(l.p, 2.0), _fixed_ground))
	_nothing()
	ghost = {}
	_node.visible = false
	if _cur.relief.is_empty() and _cur.eau.is_empty():
		_cur = {}
		Son.play("refus", -6.0)
		if ui:
			ui.say("Ici, il n'y a rien à changer")
		state_changed.emit()
		return false
	Son.play("terrain", -3.0)
	if not _cur.eau.is_empty():
		Son.play("bulle", -5.0, 0.9)
	Settings.vibrate(22)
	var c := main.world.ground_pos(g.x, g.z)
	for k in 5:
		main.fx.burst("poussiere", c + Vector3(cos(k * 1.26), 0.1, sin(k * 1.26)) * 2.0, 4)
	if ui:
		ui.say("C'est fait ! La flèche, en haut, annule si ça ne te plaît pas", 3.5)
	_land(1.6)
	state_changed.emit()
	return true


func _nothing() -> void:
	## Le trait n'a rien pu changer : la falaise d'origine que l'on avait préparée pour lui reprend sa pente.
	if _worked > 0 or _cur.relief.is_empty() and _cur.eau.is_empty():
		return
	for k: String in _cur.relief:
		main.terrain.set_height(k, int(_cur.relief[k]))
	for k: String in _cur.eau:
		main.terrain.set_water(k, _cur.eau[k])
	main.terrain.refresh_keys(_cur.relief.keys() + _cur.eau.keys())
	_cur.relief.clear()
	_cur.eau.clear()


func _merge(old: Dictionary) -> void:
	_worked += old.relief.size() + old.eau.size()
	for list: String in ["relief", "eau"]:
		for key in old[list]:
			if not _cur[list].has(key):
				_cur[list][key] = old[list][key]


func _tidy(area: Rect2) -> Array:
	## Ce qui se retrouve dans l'eau ou contre une falaise nous revient. Rend les noms.
	var D := main.world.data
	var lost := func(x: float, z: float) -> bool:
		var w := D.level(x, z)
		return w > IslandData.SEC and w - D.height(x, z) > 0.04 or D.slope(x, z) > 0.95
	var l := []
	for list: String in ["poses", "arbres", "buissons", "rochers", "fleurs"]:
		var src: Dictionary = main.outside.store if list == "poses" else Jeu.monde[list]
		for id: String in src:
			var o: Dictionary = src[id]
			if (list != "poses" or o.get("s", "") == "") and area.has_point(Vector2(o.x, o.z)) and lost.call(o.x, o.z):
				l.append([list, id])
	return _set_free(l)


var _firm := {}                      ## réponses de _firm_why déjà connues pendant ce geste
var _corners := {}                   ## par carré de 8 m : [bâtiments, zones des repères et des ponts] qui pourraient protéger un de ses points
var _pens: Array = []                ## les enclos des animaux
var _held := 0                       ## points protégés rencontrés pendant ce geste
var _worked := 0                     ## points que le trait lui-même a changés, sans compter la falaise d'origine préparée pour lui


func _fixed_ground(q: Vector2, to := INF) -> bool:
	## Endroits dont le sol ne bouge pas. Rien ne bouge pendant un geste : chaque point n'est regardé qu'une fois.
	## to : la hauteur voulue. Un bout de falaise coincé contre la maison ou le pont a le droit de revenir à leur hauteur.
	var D := main.world.data
	if _firm_why(q) == "":
		return false
	var k := D.node(q.x, q.y)
	_held += 1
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
	return main.terrain._base[D.node(q.x, q.y)]          # une rue : elle a le droit de retrouver sa hauteur du début


func _unfirm() -> void:
	## Quelque chose a pu bouger : ce qui protège chaque endroit sera regardé de nouveau.
	_firm.clear()
	_corners.clear()
	_near.clear()
	_pens = main.systems.filter(func(s: Object) -> bool: return s.has_method("covers") and not s is Fouilles and not s is Potager)      # un endroit à creuser suit le sol ; un potager aussi, ou revient dans la réserve


func _corner(q: Vector2) -> Array:
	## Ce qui pourrait protéger un point de ce coin-là. Sans ce tri, chaque point d'une forme interrogeait toutes les maisons de l'île.
	var cell := Vector2i((q / 8.0).floor())
	if not _corners.has(cell):
		var c := (Vector2(cell) + Vector2(0.5, 0.5)) * 8.0
		var houses := []
		for o: Dictionary in Jeu.monde.batiments.values():
			if c.distance_to(Vector2(o.x, o.z)) < 5.7 + Batiments.half_of(o.b).length() + 2.6:
				houses.append(o)
		var zones := []
		for z_: Array in main.places.keep_clear():
			zones.append([z_[0], float(z_[1]) + 0.9, "Cet endroit reste comme il est : essaie un peu plus loin"])
		for o: Dictionary in Jeu.monde.ponts.values():
			zones.append([Vector2(o.x, o.z), float(o.l) * 0.5 + 1.6, "Trop près d'un pont : éloigne un peu la forme"])
		_corners[cell] = [houses, zones.filter(func(z_: Array) -> bool: return c.distance_to(z_[0]) < 5.7 + float(z_[1]))]
	return _corners[cell]


func _firm_why(q: Vector2) -> String:
	## Bâtiments, rues, repères et abords des ponts : ce qui protège cet endroit, ou « ». Chaque point n'est regardé qu'une fois.
	var k := main.world.data.node(q.x, q.y)
	if _firm.has(k):
		return _firm[k]
	var near := _corner(q)
	var no := ""
	for o: Dictionary in near[0]:
		if Batiments.spans(o, q, 1.0):
			no = "Trop près d'un bâtiment : éloigne un peu la forme"
			break
	if no == "" and _street(k):
		no = "Une rue passe ici : garde-la libre"
	if no == "":
		for z_: Array in near[1]:
			if q.distance_to(z_[0]) < float(z_[1]):
				no = z_[2]
				break
	if no == "" and _pens.any(func(s: Object) -> bool: return s.covers(q.x, q.y)):
		no = "Tes animaux habitent ici : déplace d'abord leur maison"
	_firm[k] = no
	return no


func _street(k: int) -> bool:
	## La grand-rue du village passe-t-elle à cet endroit, ou juste à côté ? Personne ne la coupe. Les allées, elles, savent passer ailleurs (_reroute).
	var n := main.world.data.n
	for o: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if main.terrain._zones0[k + o.y * n + o.x] == IslandData.Zone.CHEMIN and int(Jeu.monde.chemins.get("%d,%d" % [k % n + o.x, k / n + o.y], -1)) < 0:
			return true
	return false


func _show_brush(g: Vector3) -> void:
	var r := radius()
	_plate.visible = true
	_plate_mat.no_depth_test = true
	_plate_mat.albedo_color = Color(1.0, 0.95, 0.72, 0.85)
	_plate.transform = Transform3D(Basis().scaled(Vector3(r * 2, 1, r * 2)), g + Vector3(0, 0.05, 0))


func _end_stroke() -> void:
	if _stroke_from == Vector2.INF:
		return
	_stroke_from = Vector2.INF
	_plate.visible = false
	if tool in SHAPES:
		_draw_path()
	if _cur.chemins.is_empty() and _cur.relief.is_empty() and _cur.eau.is_empty():
		if _held > 0 and ui:
			ui.say("Le sol des maisons et des rues ne bouge pas", 3.0)
		elif tool == "eau" and ui:
			ui.say("C'est trop en pente pour garder l'eau. Aplanis d'abord, ou essaie un peu plus loin", 3.5)
		_cur = {}
		return
	_land(radius())


func _box_all() -> void:
	## Le rabot, ou un bassin, a pu retoucher un peu plus loin que le doigt.
	for list: String in ["relief", "eau"]:
		for key: String in _cur[list]:
			_stroke_box = _stroke_box.expand(main.terrain.pos_of(main.terrain._ij(key)))


func _water_rim() -> Dictionary:
	## Les points à un mètre de l'eau que ce geste vient de poser.
	var te := main.terrain
	var D := main.world.data
	var out := {}
	for key: String in _cur.eau:
		if D.water[te._index(key)] > IslandData.SEC:
			var c := te._ij(key)
			for i in range(-2, 3):
				for j in range(-2, 3):
					out[c + Vector2i(i, j)] = 0.0
	return out


func _drop_dry(dug: Array) -> bool:
	## Le rabot a pu déplacer une chute : un bassin où plus rien ne tombe se rebouche.
	var te := main.terrain
	var D := main.world.data
	var lo := te.node_at(_stroke_box.position) - Vector2i(3, 3)
	var hi := te.node_at(_stroke_box.end) + Vector2i(4, 4)
	var falls := EauDouce.find_falls(D, Rect2i(lo, hi - lo))
	var any_ := false
	for b: Array in dug:
		if falls.any(func(f: Dictionary) -> bool: return Vector2(f.pied.x, f.pied.z).distance_to(b[0]) < float(f.large) * 0.5 + float(b[2]) * 0.5 + 0.8):
			continue
		for key: String in b[1].relief:
			te.set_height(key, int(b[1].relief[key]))
		for key: String in b[1].eau:
			te.set_water(key, b[1].eau[key])
		te.refresh_keys(b[1].relief.keys() + b[1].eau.keys())
		any_ = true
	return any_


func _basins() -> Array:
	## L'eau que l'on vient de poser tombe d'une falaise sur un sol sec : elle se creuse un petit bassin au pied, toute seule. Jamais sous ce
	## qui est posé là, ni sur la plage ; et seulement pour l'eau de ce geste, sinon on ne pourrait plus reboucher le bassin.
	## Rend [[milieu, anciennes valeurs, largeur de la chute], …].
	var te := main.terrain
	var D := main.world.data
	var fresh := PackedVector2Array()
	for key: String in _cur.eau:
		if D.water[te._index(key)] > IslandData.SEC:
			fresh.append(te.pos_of(te._ij(key)))
	if fresh.is_empty():
		return []
	var lo := te.node_at(_stroke_box.position) - Vector2i(3, 3)
	var hi := te.node_at(_stroke_box.end) + Vector2i(4, 4)
	var out := []
	for f: Dictionary in EauDouce.find_falls(D, Rect2i(lo, hi - lo)):
		var foot := Vector2(f.pied.x, f.pied.z)
		var head := Vector2(f.haut.x, f.haut.z)
		var mid: Vector2 = foot + f.dir * 0.45
		var across := Vector2(-f.dir.y, f.dir.x) * maxf(float(f.large) * 0.5 - 0.35, 0.1)
		var under := [foot, mid, mid + across, mid - across]      # toute la largeur de la chute, pas seulement son milieu
		var g := INF
		for p: Vector2 in under:
			g = minf(g, D.height(p.x, p.y) if D.level(p.x, p.y) <= IslandData.SEC else INF)
		if g == INF or g < 0.8 or float(f.haut.y) - g < 0.9:      # déjà dans l'eau, ou sur la plage, ou une toute petite marche
			continue
		if not Array(fresh).any(func(p: Vector2) -> bool: return p.distance_to(head) < float(f.large) * 0.5 + 1.0):
			continue
		if under.any(func(p: Vector2) -> bool: return D.level(p.x, p.y) <= IslandData.SEC and te._busy_spot(p)):
			continue
		var old := te.soak(te._band(mid - across, mid + across, 0.95, 1.4), te.water_level(mid, 1.6), _fixed_ground)
		if not (old.eau as Dictionary).is_empty():
			out.append([mid, old, f.large])
		_merge(old)
	return out


func _land(wide: float) -> void:
	## La fin d'un geste : tout ce qui se trouve autour s'accorde au nouveau sol, puis le geste entre dans l'historique.
	var land: bool = not _cur.relief.is_empty() or not _cur.eau.is_empty()
	var away := []
	if land:
		_merge(main.terrain.plane(_stroke_box.grow(wide + 1.6)))      # ni pic ni pointe derrière le doigt
		_box_all()
		for tour in 2:                   # l'eau a pu s'étendre jusqu'à un autre bout de la falaise d'origine : il est coupé net, lui aussi
			var cut := main.terrain.sharpen(_water_rim(), _fixed_ground)
			if cut.relief.is_empty():
				break
			_merge(cut)
			_box_all()
			_merge(main.terrain.plane(_stroke_box.grow(wide + 1.6)))
			_box_all()
		var dug := _basins()
		if not dug.is_empty():
			_box_all()
			_merge(main.terrain.plane(_stroke_box.grow(wide + 1.6)))
			if _drop_dry(dug):
				_merge(main.terrain.plane(_stroke_box.grow(wide + 1.6)))
			_box_all()
		away = _tidy(_stroke_box.grow(wide + 2.2))
		if not away.is_empty():
			_merge(main.terrain.plane(_stroke_box.grow(wide + 1.6)))      # ce qui tenait un bout de terre debout n'est plus là
			_box_all()                       # et ce qui est planté tout près suit ce dernier changement
	_settle(_stroke_box, wide + 4.4)     # d'abord la carte des passages : tout le reste demande si une place est libre
	if land:
		_follow_ground(_stroke_box.grow(wide + 2.2))
		main.terrain.settle_water()
		if not _cur.eau.is_empty():
			main.fishing.water_changed()
		_reroute(_stroke_box.grow(wide + 2.2))
	var shaped: bool = land or not _cur.chemins.is_empty()
	_commit()
	if shaped:
		Jeu.stat("modelages")
	if not (away.is_empty() and _aside.is_empty()) and ui:
		ui.say(_back_now(away), 4.0)
	elif land and _held > 40 and tool in SHAPES and ui:
		ui.say("Le sol des maisons et des rues ne bouge pas", 3.0)
	# l'île est à lui : on prévient, on ne défait rien
	var shut := blocked_place() if land else _cut_off
	if shut != "" and shut != _cut_off and ui:
		ui.say("À pied, on ne peut plus aller vers %s : pense à un pont ou à une rampe" % shut, 5.0)
	_cut_off = shut


func _reroute(area: Rect2) -> int:
	## Les allées suivent le nouveau relief : ce qui tombe à l'eau ou contre une falaise s'efface, et chaque porte retrouve un chemin.
	if not Voirie.wanted():
		return 0
	var D := main.world.data
	var cut := PackedStringArray()
	var spots := PackedVector2Array()
	for key: String in Jeu.monde.chemins.keys():
		if int(Jeu.monde.chemins[key]) < Voirie.AUTO:
			continue
		var p := main.terrain.pos_of(main.terrain._ij(key))
		if not area.has_point(p) or not _cur.relief.has(key) and not _cur.eau.has(key) and D.unfit(p.x, p.y) == "" and D.slope(p.x, p.y) < 0.75:
			continue
		if not _cur.chemins.has(key):
			_cur.chemins[key] = int(Jeu.monde.chemins[key])
		main.terrain.set_cell(key, -1)
		cut.append(key)
		spots.append(p)
	if cut.is_empty():
		return 0
	main.terrain.repaint_keys(cut)
	_settle_spots(spots, 1.0)            # seulement là : refaire toute la carte figeait l'image plusieurs secondes
	return _alley(Vector2.INF)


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
	main.pickups.follow(area)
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
