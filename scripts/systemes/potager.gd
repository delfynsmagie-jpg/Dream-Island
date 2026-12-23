class_name Potager
extends Systeme
## Potager : carrés bêchés, semis, arrosage, récolte. Rien ne meurt : une plante assoiffée attend, c'est tout.
## Les fleurs voisines d'une même espèce se croisent la nuit et donnent des couleurs rares.

const CELLS_MAX := 140
const FLOWERS_MAX := 260
const CROSS_REACH := 1.2
const FIRST_SEEDS := {"graine_salade": 4, "graine_carotte": 4, "graine_tomate": 3}

var _lots: Lots
var _soil := {}                      ## carré -> exemplaire de terre
var _plant := {}                     ## carré -> exemplaire de plante
var _acts := {}                      ## carré -> interaction
var _cells := {}                     ## Vector2i -> vrai : réponse rapide pour l'herbe
var _mat: ShaderMaterial
static var _soil_mesh: ArrayMesh


func _setup() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/terre.gdshader")
	_lots = Lots.new()
	_lots.cell = 24.0
	main.world.add_child(_lots)
	Jeu.level_up.connect(func(_l: int) -> void: _welcome())


func clear() -> void:
	for k in _acts:
		main.inter.remove(_acts[k])
	_acts.clear()
	_soil.clear()
	_plant.clear()
	_cells.clear()
	_lots.clear()


func load_world() -> void:
	clear()
	for k: String in Jeu.monde.champs:
		_put(k)
	_welcome()


func _welcome() -> void:
	## Premières graines offertes à l'ouverture du potager.
	if Jeu.state.started and Jeu.open("potager") and not Jeu.flag("premieres_graines"):
		Jeu.set_flag("premieres_graines")
		for g: String in FIRST_SEEDS:
			Jeu.state.reserve[g] = Jeu.stored(g) + int(FIRST_SEEDS[g])
		Jeu.inventory_changed.emit()


# --- règles (sans affichage, vérifiées par les tests) ----------------------------------------------------

static func cell(k: String) -> Vector2i:
	return Vector2i(int(k.get_slice(",", 0)), int(k.get_slice(",", 1)))


static func wet(rec: Dictionary, day: int) -> bool:
	## La terre est-elle encore humide ce jour-là ? Certaines cultures gardent l'eau plus longtemps.
	if not rec.has("e"):
		return false
	var n := int(Db.cultures[rec.c].soif) if rec.get("c", "") != "" else 1
	return day - int(rec.e) < n


static func ripe(rec: Dictionary) -> bool:
	return rec.get("c", "") != "" and float(rec.get("g", 0.0)) >= float(Db.cultures[rec.c].jours)


static func stage(rec: Dictionary) -> int:
	## 0 vide, 1 semis, 2 jeune plant, 3 mûr.
	if rec.get("c", "") == "":
		return 0
	return 3 if ripe(rec) else (2 if float(rec.get("g", 0.0)) >= 1.0 else 1)


static func one_day(rec: Dictionary, season: String, was_wet: bool) -> void:
	## Une nuit passe : la plante grandit si la terre était humide, deux fois plus lentement hors de sa saison.
	if rec.get("c", "") == "" or not was_wet:
		return
	var cu: Dictionary = Db.cultures[rec.c]
	rec["g"] = minf(float(rec.get("g", 0.0)) + (1.0 if season in cu.saisons else 0.5), float(cu.jours))


static func days_left(rec: Dictionary, season: String) -> int:
	var cu: Dictionary = Db.cultures[rec.c]
	return ceili((float(cu.jours) - float(rec.get("g", 0.0))) / (1.0 if season in cu.saisons else 0.5))


static func yield_of(rec: Dictionary, season: String, seed_: int, green := false) -> int:
	var cu: Dictionary = Db.cultures[rec.c]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return rng.randi_range(int(cu.n[0]), int(cu.n[1])) + (1 if season in cu.saisons and rng.randf() < 0.5 else 0) + (1 if green else 0)


static func cross(species: String, a: int, b: int) -> int:
	## Couleur née de deux fleurs voisines, ou -1.
	for c: Array in Db.fleurs[species].croise:
		if (a == int(c[0]) and b == int(c[1])) or (a == int(c[1]) and b == int(c[0])):
			return int(c[2])
	return -1


func thirsty(k: String) -> bool:
	var rec: Dictionary = Jeu.monde.champs[k]
	return rec.get("c", "") != "" and not ripe(rec) and not wet(rec, Clock.day)


# --- carrés ------------------------------------------------------------------------------------------------

func covers(x: float, z: float) -> bool:
	return _cells.has(Vector2i(roundi(x), roundi(z)))


func can_till(c: Vector2i) -> bool:
	var D := main.world.data
	var p := Vector2(c)
	if _cells.has(c) or _cells.size() >= CELLS_MAX or D.zone(p.x, p.y) != IslandData.Zone.HERBE or D.height(p.x, p.y) < 0.25 or D.slope(p.x, p.y) > 0.5:
		return false
	if main.walk.floor_at(p.x, p.y) > -100.0 or main.batiments.covers(p.x, p.y, 0.75) or main.walk.hit(p, Vector2(0.46, 0.46), 0.0) != WalkMap.NONE:
		return false
	for z_ in main.reserved_spots():
		if p.distance_to(z_[0]) < float(z_[1]) + 0.4:
			return false
	for f in Jeu.monde.fleurs:
		if absf(Jeu.monde.fleurs[f].x - p.x) < 0.62 and absf(Jeu.monde.fleurs[f].z - p.y) < 0.62:
			return false
	return true


func till(p: Vector2) -> Dictionary:
	## Bêche le carré visé. Renvoie { carré : null } s'il a été créé (pour pouvoir annuler).
	var c := Vector2i(p.round())
	if not can_till(c):
		return {}
	var k := "%d,%d" % [c.x, c.y]
	Jeu.monde.champs[k] = {}
	_put(k)
	main.fx.burst("terre", main.world.ground_pos(c.x, c.y) + Vector3(0, 0.1, 0), 6)
	return {k: null}


func untill(p: Vector2) -> Dictionary:
	## Rend le carré à l'herbe ; ce qui y poussait redevient une graine dans la réserve.
	var c := Vector2i(p.round())
	var k := "%d,%d" % [c.x, c.y]
	if not Jeu.monde.champs.has(k):
		return {}
	var old: Dictionary = Jeu.monde.champs[k].duplicate(true)
	if old.get("c", "") != "":
		var g := "graine_" + String(old.c)
		Jeu.state.reserve[g] = Jeu.stored(g) + 1
	_drop(k)
	Jeu.monde.champs.erase(k)
	return {k: old}


func restore(k: String, rec: Variant) -> void:
	## Annulation : remet le carré dans son état d'avant.
	if Jeu.monde.champs.has(k):
		_drop(k)
		Jeu.monde.champs.erase(k)
	if rec != null:
		if rec.get("c", "") != "":
			var g := "graine_" + String(rec.c)
			if Jeu.stored(g) > 0:
				Jeu._take_store(g, 1)
		Jeu.monde.champs[k] = rec
		_put(k)


func follow_ground(area: Rect2) -> void:
	for k: String in Jeu.monde.champs:
		if area.has_point(Vector2(cell(k))):
			_drop(k)
			_put(k)


func _put(k: String) -> void:
	var c := cell(k)
	_cells[c] = true
	var p := main.world.ground_pos(c.x, c.y)
	var n := main.world.data.normal(c.x, c.y)
	var tr := Transform3D(Basis(Quaternion(Vector3.UP, n)), p)
	_soil[k] = _lots.add(soil_mesh(), _mat, tr, Color(0, 0, 0), 46.0, false)
	_acts[k] = main.inter.add(Interactable.make("champ", p + Vector3(0, 0.05, 0), 1.05, "", "graine", {"k": k}, 0))
	refresh(k)


func _drop(k: String) -> void:
	_cells.erase(cell(k))
	_lots.remove(_soil.get(k))
	_lots.remove(_plant.get(k))
	_soil.erase(k)
	_plant.erase(k)
	if _acts.has(k):
		main.inter.remove(_acts[k])
		_acts.erase(k)


func refresh(k: String) -> void:
	## Remet à jour la terre, la plante et l'action proposée.
	var rec: Dictionary = Jeu.monde.champs[k]
	var damp := wet(rec, Clock.day) or Saison.raining()
	_lots.set_custom(_soil[k], Color(1.0 if damp else 0.0, 0, 0))
	_lots.remove(_plant.get(k))
	_plant.erase(k)
	var st := stage(rec)
	var i: Interactable = _acts[k]
	i.priority = 0
	i.icon = "graine"
	i.label = "Semer"
	if st == 0:
		return
	var cu: Dictionary = Db.cultures[rec.c]
	var mesh := Modeles.mesh("cultures", "semis" if st == 1 else "%s_%s" % [rec.c, "mur" if st == 3 else "jeune"])
	var g := clampf(float(rec.get("g", 0.0)) / float(cu.jours), 0.0, 1.0)
	var s := 1.0 if st == 3 else (lerpf(0.72, 1.05, g) if st == 2 else 1.0)
	var c := cell(k)
	_plant[k] = _lots.add(mesh, main.world.objet_mat, Transform3D(Basis(Vector3.UP, float(absi(hash(k)) % 628) * 0.01).scaled(Vector3.ONE * s), main.world.ground_pos(c.x, c.y) + Vector3(0, 0.04, 0)), Color.WHITE, 40.0)
	if st == 3:
		i.label = "Récolter"
		i.icon = "main"
		i.priority = 1
	elif not damp:
		i.label = "Arroser"
		i.icon = "arrosoir"
		i.priority = 1
	else:
		var d := days_left(rec, Saison.of())
		i.label = "%s : encore %d jour%s" % [cu.nom, d, "s" if d > 1 else ""]
		i.icon = "oeil"


func refresh_all() -> void:
	for k: String in Jeu.monde.champs:
		if _acts.has(k):
			refresh(k)


static func soil_mesh() -> ArrayMesh:
	## Carré de terre d'un mètre : trois sillons, bords arrondis qui rentrent dans le sol.
	if _soil_mesh:
		return _soil_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 13
	var y := func(u: float, v: float) -> float:
		var e := maxf(absf(u), absf(v)) * 2.0
		var corner := maxf(0.0, Vector2(maxf(absf(u) - 0.36, 0.0), maxf(absf(v) - 0.36, 0.0)).length() - 0.10)
		return 0.050 + 0.026 * cos(u * TAU * 3.0) - 0.085 * smoothstep(0.80, 1.0, e) - corner * 1.2
	for j in n:
		for i in n:
			var u := float(i) / (n - 1) - 0.5
			var v := float(j) / (n - 1) - 0.5
			var e := 0.02
			var nx: float = (y.call(u - e, v) - y.call(u + e, v)) / (2.0 * e)
			var nz: float = (y.call(u, v - e) - y.call(u, v + e)) / (2.0 * e)
			st.set_normal(Vector3(nx, 1.0, nz).normalized())
			st.set_color(Color(1, 1, 1, 0.5 + 0.5 * cos(u * TAU * 3.0)))
			st.add_vertex(Vector3(u * 0.99, y.call(u, v), v * 0.99))
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			for q in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
				st.add_index(q)
	_soil_mesh = st.commit()
	return _soil_mesh


# --- actions ------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	if i.kind != "champ":
		return false
	var k: String = i.data.k
	var rec: Dictionary = Jeu.monde.champs[k]
	if Jeu.right() < Protocole.Droit.CONSTRUIRE and not (Jeu.right() == Protocole.Droit.RAMASSER and stage(rec) in [1, 2]):
		main.hud.toast("Ce potager est celui %s" % Style.de(main.share.host_name), Style.icon("graine"))
		return true
	match stage(rec):
		0:
			var last := String(Jeu.state.records.get("graine", ""))
			if last != "" and Jeu.total(last) > 0:
				_sow([k], last)
			else:
				_choose_seed(k)
		3:
			_harvest(i, k)
		_:
			if thirsty(k) and not Saison.raining():
				_water(i, Vector2(cell(k)))
			else:
				main.hud.toast(String(Db.cultures[rec.c].conseil), Db.icon("graine_" + String(rec.c)))
	return true


func extras(i: Interactable) -> Array:
	var out := []
	if i.kind == "fleur" and Jeu.has_tool("arrosoir") and not Jeu.dream() and Jeu.right() >= Protocole.Droit.RAMASSER and int(Jeu.monde.fleurs.get(i.data.slot, {}).get("e", -9)) != Clock.day and not Saison.raining():
		out.append(["arroser", "Arroser", "arrosoir"])
	if i.kind != "champ" or Jeu.right() < Protocole.Droit.CONSTRUIRE:
		return out
	var rec: Dictionary = Jeu.monde.champs[i.data.k]
	if stage(rec) == 0:
		var last := String(Jeu.state.records.get("graine", ""))
		if last != "" and Jeu.total(last) > 0:
			out.append(["graines", "Autre graine", "graine"])
	elif stage(rec) < 3 and Jeu.total("engrais") > 0:
		out.append(["engrais", "Engrais (%d)" % Jeu.total("engrais"), "eclat"])
	return out


func second(i: Interactable, kind: String) -> bool:
	match kind:
		"graines":
			_choose_seed(i.data.k)
		"engrais":
			_feed(i)
		"arroser":
			_water(i, Vector2(i.pos.x, i.pos.z))
		_:
			return false
	return true


func _choose_seed(k: String) -> void:
	if not Jeu.state.reserve.keys().any(_is_seed) and not Jeu.state.bag.any(func(s: Array) -> bool: return _is_seed(s[0])):
		Son.play("refus", -8.0)
		main.hud.toast("Il te faut des graines : Brume en vend, et les buissons en cachent", Style.icon("graine"))
		return
	Son.play("ui_ouvrir", -6.0)
	var free: Array = Jeu.monde.champs.keys().filter(func(q: String) -> bool: return stage(Jeu.monde.champs[q]) == 0 and Vector2(cell(q)).distance_to(Vector2(cell(k))) < 7.0)
	free.sort_custom(func(a: String, b: String) -> bool: return Vector2(cell(a)).distance_squared_to(Vector2(cell(k))) < Vector2(cell(b)).distance_squared_to(Vector2(cell(k))))
	var p := GrainesPanel.new(free.size())
	p.sown.connect(func(seed_: String, all: bool) -> void:
		Jeu.state.records["graine"] = seed_
		p.close()
		_sow(free if all else [k], seed_))
	main._open_panel(p)


static func _is_seed(id: String) -> bool:
	return Db.items.get(id, {}).get("type", "") == "graine"


func _sow(cells: Array, seed_: String) -> void:
	main._busy = true
	main.player.locked = true
	main.player.avatar.play_action("pickup")
	await main._wait(0.30)
	var n := 0
	for k: String in cells:
		if stage(Jeu.monde.champs.get(k, {"c": "salade", "g": 9})) != 0 or not Jeu.use(seed_, 1):
			continue
		var rec: Dictionary = Jeu.monde.champs[k]
		rec["c"] = Db.items[seed_].culture
		rec["g"] = 0.0
		rec["j"] = Clock.day
		refresh(k)
		n += 1
		main.fx.burst("terre", _acts[k].pos, 4)
	Son.play("semer", -3.0)
	Jeu.stat("semis", n)
	Jeu.gain(mini(n, 6))
	main.refresh_action()
	await main._wait(0.25)
	main._free()


func _water(i: Interactable, at: Vector2) -> void:
	## Un coup d'arrosoir couvre les carrés et les fleurs tout autour.
	if not Jeu.has_tool("arrosoir"):
		Son.play("refus", -8.0)
		main.hud.toast("Il te faut un arrosoir : l'établi sait en faire", Db.icon("arrosoir"))
		return
	main._busy = true
	main.player.locked = true
	main.player.face_toward(i.pos)
	main.player.avatar.hold_tool("arrosoir")
	main.player.avatar.play_action("pour")
	await main._wait(0.35)
	Son.play("arroser", -3.0)
	for s in 3:
		main.fx.burst("eau", i.pos + Vector3(randf_range(-0.4, 0.4), 0.55, randf_range(-0.4, 0.4)), 7)
		await main._wait(0.14)
	var n := 0
	for k: String in Jeu.monde.champs:
		if Vector2(cell(k)).distance_to(at) < 1.6 and thirsty(k):
			Jeu.monde.champs[k]["e"] = Clock.day
			refresh(k)
			n += 1
	for f: String in Jeu.monde.fleurs:
		var o: Dictionary = Jeu.monde.fleurs[f]
		if Vector2(o.x, o.z).distance_to(at) < 1.6 and int(o.get("e", -9)) != Clock.day:
			o["e"] = Clock.day
			n += 1
			main.fx.burst("eau", main.world.ground_pos(o.x, o.z) + Vector3(0, 0.35, 0), 2)
	if n > 0:
		Jeu.stat("arrosages", n)
		Jeu.gain(1)
	await main._wait(0.25)
	main.player.avatar.hold_tool("")
	main.refresh_action()
	main._free()


func _feed(i: Interactable) -> void:
	var rec: Dictionary = Jeu.monde.champs[i.data.k]
	if not Jeu.use("engrais", 1):
		return
	rec["g"] = minf(float(rec.get("g", 0.0)) + 1.0, float(Db.cultures[rec.c].jours))
	Son.play("semer", -3.0, 1.2)
	main.fx.burst("etoile", i.pos + Vector3(0, 0.3, 0), 10)
	main.player.avatar.play_action("give")
	refresh(i.data.k)
	main.refresh_action()


func _harvest(i: Interactable, k: String) -> void:
	main._busy = true
	main.player.locked = true
	main.player.avatar.play_action("pickup")
	await main._wait(0.30)
	var rec: Dictionary = Jeu.monde.champs[k]
	if ripe(rec):
		var cu: Dictionary = Db.cultures[rec.c]
		var id: String = rec.c
		var n := yield_of(rec, Saison.of(), hash("%s|%d|%d" % [k, int(rec.get("j", 0)), Clock.day]), Effets.on("main_verte"))
		if cu.has("repousse"):
			rec["g"] = float(cu.jours) - float(cu.repousse)
		else:
			for f in ["c", "g", "j"]:
				rec.erase(f)
		refresh(k)
		Son.play("recolter", -3.0)
		main.fx.burst("feuille", i.pos + Vector3(0, 0.3, 0), 6)
		Jeu.discover(id, 0.0, n)
		Jeu.add_item(id, n)
		Jeu.stat("recoltes", n)
		Jeu.gain(2)
	main.refresh_action()
	await main._wait(0.22)
	main._free()


# --- la nuit --------------------------------------------------------------------------------------------------

func new_day() -> void:
	var y := Clock.day - 1
	var rained := false
	for s in 3:
		rained = rained or Saison.raining(y, s)
	var season := Saison.of()
	for k: String in Jeu.monde.champs:
		var rec: Dictionary = Jeu.monde.champs[k]
		one_day(rec, season, rained or wet(rec, y))
	refresh_all()
	var born := _cross_all(y, rained)
	if not born.is_empty() and Jeu.visite.is_empty():
		Jeu.stat("croisements", born.size())
		var rare := born.filter(func(f: String) -> bool: return int(Jeu.monde.fleurs[f].c) >= 4)
		if not rare.is_empty():
			var o: Dictionary = Jeu.monde.fleurs[rare[0]]
			main.news.push("Une fleur rare a éclos !", Db.icon("fl_%s_%d" % [o.t, int(o.c)]), [[null, "%s %s : tes fleurs se sont croisées cette nuit." % [Db.fleurs[o.t].nom, Db.fleurs[o.t].couleurs[int(o.c)][0]]]])
			Jeu.gain(8)
		else:
			main.hud.toast("Une fleur a poussé cette nuit", Style.icon("fleur"))


func _cross_all(day: int, rained: bool) -> Array:
	## Les fleurs voisines d'une même espèce donnent parfois naissance à une nouvelle, surtout si on les a arrosées.
	var out := []
	var F: Dictionary = Jeu.monde.fleurs
	var ids := F.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|fleurs" % [int(Jeu.monde.graine), day])
	var season := Saison.of(day)
	for x in ids.size():
		if out.size() >= 4 or F.size() >= FLOWERS_MAX:
			break
		var a: Dictionary = F[ids[x]]
		if not season in Db.fleurs[a.t].saisons or not a.has("p") and int(a.get("e", -9)) != day:
			continue                     # les fleurs sauvages ne se multiplient que si on s'en occupe
		for y in ids.size():
			var b: Dictionary = F[ids[y]]
			if x == y or b.t != a.t or Vector2(a.x - b.x, a.z - b.z).length() > CROSS_REACH:
				continue
			var watered := rained or int(a.get("e", -9)) == day or int(b.get("e", -9)) == day
			if rng.randf() > (0.42 if watered else 0.10):
				break
			var spot := _empty_near(Vector2(a.x + b.x, a.z + b.z) * 0.5, rng)
			if spot == Vector2.INF:
				break
			var c := cross(a.t, int(a.c), int(b.c))
			var id := Monde.numero(Jeu.monde)
			F[id] = {"t": a.t, "c": c if c >= 0 else int(a.c), "x": snappedf(spot.x, 0.01), "z": snappedf(spot.y, 0.01), "p": 1}
			main.nature.put("fleur", id)
			out.append(id)
			break
	return out


func _empty_near(p: Vector2, rng: RandomNumberGenerator) -> Vector2:
	var D := main.world.data
	for t in 12:
		var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.45, 1.05)
		if D.zone(q.x, q.y) != IslandData.Zone.HERBE or covers(q.x, q.y) or main.batiments.covers(q.x, q.y, 0.4) or main.walk.hit(q, Vector2(0.14, 0.14), 0.0) != WalkMap.NONE:
			continue
		var free := true
		for f in Jeu.monde.fleurs:
			if Vector2(Jeu.monde.fleurs[f].x, Jeu.monde.fleurs[f].z).distance_to(q) < 0.36:
				free = false
				break
		if free:
			return q
	return Vector2.INF
