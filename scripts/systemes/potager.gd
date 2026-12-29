class_name Potager
extends Systeme
## Potager : des parcelles que l'on achète et que l'on pose où l'on veut. Chaque plant a sa culture : semis, arrosage,
## croissance, mauvaises herbes, récolte. Rien ne meurt : une plante assoiffée attend, c'est tout.
## Les fleurs voisines d'une même espèce se croisent la nuit et donnent des couleurs rares.
##
## La parcelle est un objet posé comme un autre (Jeu.monde.poses) ; ce qui y pousse est rangé à part, dans
## Jeu.monde.champs : « numéro de la parcelle:rang du plant » -> {c culture, g jours de croissance, j jour du semis, e dernier
## arrosage, h herbes folles}. Déplacer une parcelle emporte donc ses plants. Un emplacement vide n'est pas écrit.

const PLOTS_MAX := 40
const CELLS_MAX := 240
const FLOWERS_MAX := 260
const CROSS_REACH := 1.2
const FIRST_SEEDS := {"graine_salade": 4, "graine_carotte": 4, "graine_tomate": 3}
const FIRST_PLOT := "parcelle_2"
const GORGEE := 8                    ## un arrosage suffit pour huit tours (quatre heures), et davantage pour les plantes sobres
const WEEDS := 0.10                  ## chance qu'une herbe folle pousse la nuit au pied d'un plant
const SCARECROW := 6.0               ## un épouvantail tient les herbes folles à distance

var _lots: Lots
var _soil := {}                      ## plant -> exemplaire de terre
var _plant := {}                     ## plant -> exemplaire de plante
var _weed := {}                      ## plant -> exemplaire d'herbes folles
var _acts := {}                      ## plant -> interaction
var _at := {}                        ## plant -> place dans le monde
var _grown := {}                     ## plant -> avancement affiché
var _plots := {}                     ## parcelle affichée -> ses plants
var _cells := {}                     ## demi-mètres couverts : réponse rapide pour l'herbe
var _mat: ShaderMaterial
var _t := 0.0
static var _soil_mesh: ArrayMesh


func _setup() -> void:
	_mat = soil_material()
	_lots = Lots.new()
	_lots.cell = 24.0
	main.world.add_child(_lots)
	main.outside.plots = self
	Jeu.level_up.connect(func(_l: int) -> void: _welcome())


static func soil_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/terre.gdshader")
	return m


func clear() -> void:
	for k in _acts:
		main.inter.remove(_acts[k])
	for d: Dictionary in [_acts, _soil, _plant, _weed, _at, _grown, _cells, _plots]:
		d.clear()
	_lots.clear()


func load_world() -> void:
	## Les objets posés s'affichent d'abord ; les parcelles déjà en place reçoivent ici leurs plants.
	clear()
	for id: String in main.outside.store:
		if is_plot(main.outside.store[id].i):
			put_plot(id)
	_welcome()


func _welcome() -> void:
	## Première parcelle et premières graines, offertes à l'ouverture du potager.
	if not Jeu.state.started or not Jeu.open("potager"):
		return
	if not Jeu.flag("premieres_graines"):
		Jeu.set_flag("premieres_graines")
		for g: String in FIRST_SEEDS:
			Jeu._put_away(g, int(FIRST_SEEDS[g]))
		Jeu.inventory_changed.emit()
	if not Jeu.flag("premiere_parcelle"):
		Jeu.set_flag("premiere_parcelle")
		Jeu._put_away(FIRST_PLOT, 1)
		Jeu.inventory_changed.emit()


func _process(delta: float) -> void:
	## Les plants grandissent sous les yeux du joueur, tout doucement, tant que la terre est humide.
	_t += delta
	if _t < 9.0 or main.inside or main.chantier.active:
		return
	_t = 0.0
	for k: String in _acts:
		if absf(part(k) - float(_grown.get(k, 0.0))) > 0.03:
			refresh(k)


# --- règles (sans affichage, vérifiées par les tests) ----------------------------------------------------

static func is_plot(item: String) -> bool:
	return Db.items.get(item, {}).has("parcelle")


static func plot_info(item: String) -> Dictionary:
	return Db.items.get(item, {}).get("parcelle", {})


static func size_of(item: String) -> int:
	## Nombre de plants d'une parcelle.
	var p := plot_info(item)
	return int(p.nx) * int(p.nz) if not p.is_empty() else 0


static func local_of(item: String, n: int) -> Vector3:
	## Place d'un plant, dans le repère de sa parcelle.
	var p := plot_info(item)
	return Vector3((n % int(p.nx)) - (int(p.nx) - 1) * 0.5, float(p.get("haut", 0.0)), (n / int(p.nx)) - (int(p.nz) - 1) * 0.5)


static func owner(k: String) -> String:
	return k.get_slice(":", 0)


static func rank(k: String) -> int:
	return int(k.get_slice(":", 1))


static func keys_of(id: String, item: String) -> Array:
	return range(size_of(item)).map(func(n: int) -> String: return "%s:%d" % [id, n])


static func wet(rec: Dictionary, tour: int, p := {}) -> bool:
	## La terre est-elle encore humide à ce tour-là ? Certaines cultures et certaines parcelles gardent l'eau plus longtemps.
	if p.has("arrose"):
		return true
	if not rec.has("e"):
		return false
	var n := int(Db.cultures[rec.c].soif) if rec.get("c", "") != "" else 1
	return tour - int(rec.e) < (n + int(p.get("eau", 0))) * GORGEE


static func in_season(rec: Dictionary, season: String, p := {}) -> bool:
	return p.has("abri") or season in Db.cultures[rec.c].saisons


static func pace(rec: Dictionary, season: String, p := {}) -> float:
	## Tours gagnés à chaque tour : moitié moins hors saison, et moitié moins au milieu des herbes folles.
	return (1.0 if in_season(rec, season, p) else 0.5) * (0.5 if rec.has("h") else 1.0)


static func ripe(rec: Dictionary) -> bool:
	return rec.get("c", "") != "" and float(rec.get("g", 0.0)) >= float(Db.cultures[rec.c].jours)


static func stage(rec: Dictionary) -> int:
	## 0 vide, 1 semis, 2 jeune plant, 3 mûr.
	if rec.get("c", "") == "":
		return 0
	return 3 if ripe(rec) else (2 if float(rec.get("g", 0.0)) >= 1.0 else 1)


static func one_day(rec: Dictionary, season: String, was_wet: bool, p := {}) -> void:
	## Un tour passe : la plante grandit si la terre était humide.
	if rec.get("c", "") == "" or not was_wet:
		return
	rec["g"] = minf(float(rec.get("g", 0.0)) + pace(rec, season, p), float(Db.cultures[rec.c].jours))


static func days_left(rec: Dictionary, season: String, p := {}) -> int:
	return ceili((float(Db.cultures[rec.c].jours) - float(rec.get("g", 0.0))) / pace(rec, season, p) - 0.001)


static func yield_of(rec: Dictionary, season: String, seed_: int, green := false, p := {}) -> int:
	var cu: Dictionary = Db.cultures[rec.c]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	return rng.randi_range(int(cu.n[0]), int(cu.n[1])) + (1 if in_season(rec, season, p) and rng.randf() < 0.5 else 0) + (1 if green else 0) + int(p.get("riche", 0))


static func cross(species: String, a: int, b: int) -> int:
	## Couleur née de deux fleurs voisines, ou -1.
	for c: Array in Db.fleurs[species].croise:
		if (a == int(c[0]) and b == int(c[1])) or (a == int(c[1]) and b == int(c[0])):
			return int(c[2])
	return -1


static func unlocked(c: String) -> bool:
	return Jeu.level() >= int(Db.cultures[c].get("niv", 1))


static func seeds_open(level: int) -> Array:
	## Cultures que l'on peut trouver ou acheter à ce niveau.
	return Db.cultures.keys().filter(func(c: String) -> bool: return int(Db.cultures[c].get("niv", 1)) <= level)


# --- lecture de l'île ---------------------------------------------------------------------------------------

static func store() -> Dictionary:
	return Jeu.monde.champs


static func rec(k: String) -> Dictionary:
	return Jeu.monde.champs.get(k, {})


static func plot_of(k: String) -> Dictionary:
	## Réglages de la parcelle qui porte ce plant (terre noire, serre, goutte-à-goutte…).
	var o: Dictionary = Jeu.monde.poses.get(owner(k), {})
	return plot_info(o.i) if not o.is_empty() else {}


static func damp(k: String) -> bool:
	## La terre est-elle humide maintenant ? La pluie arrose tout, sauf sous la serre.
	var p := plot_of(k)
	return wet(rec(k), Clock.tour, p) or Saison.raining() and not p.has("abri")


static func thirsty(k: String) -> bool:
	return rec(k).get("c", "") != "" and not ripe(rec(k)) and not damp(k)


static func part(k: String) -> float:
	## Avancement de 0 à 1, au fil des minutes : c'est ce que l'on voit et ce que l'on lit.
	var r := rec(k)
	if r.get("c", "") == "":
		return 0.0
	if ripe(r):
		return 1.0
	var g := float(r.get("g", 0.0))
	if damp(k):
		g += pace(r, Saison.of(), plot_of(k)) * (1.0 - float(Clock.next_in()) / Clock.TOUR)
	return clampf(g / float(Db.cultures[r.c].jours), 0.02, 0.97)


static func plots() -> Array:
	## Parcelles posées, de la plus ancienne à la plus récente.
	return Jeu.monde.poses.keys().filter(func(id: String) -> bool: return is_plot(Jeu.monde.poses[id].i))


static func sum_up(id: String) -> Dictionary:
	## Résumé d'une parcelle : {n plants possibles, seme, mur, soif, herbes, cultures {id: nombre}}.
	var out := {"n": 0, "seme": 0, "mur": 0, "soif": 0, "herbes": 0, "cultures": {}}
	for k: String in keys_of(id, Jeu.monde.poses[id].i):
		out.n += 1
		var r := rec(k)
		if r.get("c", "") == "":
			continue
		out.seme += 1
		out.mur += int(ripe(r))
		out.soif += int(thirsty(k))
		out.herbes += int(r.has("h"))
		out.cultures[r.c] = int(out.cultures.get(r.c, 0)) + 1
	return out


func pos_of(k: String) -> Vector2:
	if not _at.has(k):
		return Vector2.INF
	var o: Vector3 = _at[k].origin
	return Vector2(o.x, o.z)


func covers(x: float, z: float) -> bool:
	return _cells.has(Vector2i(roundi(x * 2.0), roundi(z * 2.0)))


static func too_many(item: String) -> String:
	## Limite douce, pour que l'île reste fluide.
	var n := 0
	var k := 0
	for o: Dictionary in Jeu.monde.poses.values():
		if is_plot(o.i):
			n += 1
			k += size_of(o.i)
	return "Le potager est déjà immense" if n >= PLOTS_MAX or k + size_of(item) > CELLS_MAX else ""


# --- affichage : appelé par Poses quand une parcelle arrive, part ou change de place --------------------------

func put_plot(id: String) -> void:
	var o: Dictionary = main.outside.store[id]
	drop_plot(id)
	var tr := main.outside.transform_of(o)
	var p := plot_info(o.i)
	var hx := int(p.nx) * 0.5 + 0.05
	var hz := int(p.nz) * 0.5 + 0.05
	for i in ceili(hx * 4.0) + 1:
		for j in ceili(hz * 4.0) + 1:
			var q := tr * Vector3(lerpf(-hx, hx, float(i) / ceili(hx * 4.0)), 0, lerpf(-hz, hz, float(j) / ceili(hz * 4.0)))
			var c := Vector2i(roundi(q.x * 2.0), roundi(q.z * 2.0))
			_cells[c] = id
	_plots[id] = keys_of(id, o.i)
	for k: String in _plots[id]:
		var at := tr * Transform3D(Basis(), local_of(o.i, rank(k)))
		_at[k] = at
		_soil[k] = _lots.add(soil_mesh(), _mat, at, Color(0, 1.0 if p.has("riche") else 0.0, 0), 46.0, false)
		var i := Interactable.make("champ", at.origin + Vector3(0, 0.05, 0), 1.55 if p.has("abri") or p.has("haut") else 1.05, "", "graine", {"k": k}, 0)
		_acts[k] = main.inter.add(i)
		refresh(k)


func drop_plot(id: String) -> void:
	if not _plots.has(id):
		return
	for k: String in _plots[id]:
		for d: Dictionary in [_soil, _plant, _weed]:
			_lots.remove(d.get(k))
			d.erase(k)
		main.inter.remove(_acts[k])
		_acts.erase(k)
		_at.erase(k)
		_grown.erase(k)
	_plots.erase(id)
	for c: Vector2i in _cells.keys():
		if _cells[c] == id:
			_cells.erase(c)


func hide_plot(id: String, on: bool) -> void:
	## Parcelle soulevée en mode construction : la terre et les plants suivent le fantôme.
	for k: String in _plots.get(id, []):
		for d: Dictionary in [_soil, _plant, _weed]:
			_lots.show_one(d.get(k), not on)


static func dress(node: Node3D, item: String, id := "") -> void:
	## Terre et plants d'une parcelle, sous forme de simples images 3D : pour le fantôme et les vignettes.
	var m := soil_material()
	for n in size_of(item):
		var mi := MeshInstance3D.new()
		mi.mesh = soil_mesh()
		mi.material_override = m
		mi.position = local_of(item, n)
		node.add_child(mi)
		var r := rec("%s:%d" % [id, n]) if id != "" else {}
		if r.get("c", "") != "":
			var pl := MeshInstance3D.new()
			pl.mesh = mesh_of(r.c, part("%s:%d" % [id, n]))
			pl.material_override = Modeles.objet({})
			pl.position = mi.position + Vector3(0, 0.04, 0)
			node.add_child(pl)


static func mesh_of(c: String, k: float) -> Mesh:
	return Modeles.mesh("cultures", "semis") if k < 0.2 else Modeles.mesh(Db.cultures[c].get("glb", "cultures"), "%s_%s" % [c, "mur" if k >= 1.0 else "jeune"])


func forget(id: String) -> Dictionary:
	## La parcelle est rangée : ses plants redeviennent des graines. Rend ce qui y poussait, pour pouvoir annuler.
	var out := {}
	for k: String in store().keys():
		if owner(k) == id:
			out[k] = store()[k].duplicate(true)
			store().erase(k)
	return out


func refresh(k: String) -> void:
	## Remet à jour la terre, la plante et l'action proposée.
	if not _acts.has(k):
		return
	var r := rec(k)
	var p := plot_of(k)
	var wet_now := damp(k)
	_lots.set_custom(_soil[k], Color(1.0 if wet_now else 0.0, 1.0 if p.has("riche") else 0.0, 0))
	for d: Dictionary in [_plant, _weed]:
		_lots.remove(d.get(k))
		d.erase(k)
	var st := stage(r)
	var i: Interactable = _acts[k]
	i.priority = 0
	i.icon = "graine"
	i.label = "Semer"
	_grown[k] = 0.0
	if st == 0:
		var last := String(Jeu.state.records.get("graine", ""))
		if last != "" and Jeu.total(last) > 0 and Db.items.has(last):
			i.label = "Semer : %s" % String(Db.cultures[Db.items[last].culture].nom).to_lower()
		return
	var cu: Dictionary = Db.cultures[r.c]
	var g := part(k)
	_grown[k] = g
	var s := 1.22 if st == 3 else (1.0 if g < 0.2 else lerpf(0.60, 1.25, g))
	var turn := Basis(Vector3.UP, float(absi(hash(k)) % 628) * 0.01)
	_plant[k] = _lots.add(mesh_of(r.c, g if st < 3 else 1.0), main.world.objet_mat, _at[k] * Transform3D(turn.scaled(Vector3.ONE * s), Vector3(0, 0.04, 0)), Color.WHITE, 40.0)
	if r.has("h"):
		_weed[k] = _lots.add(Modeles.mesh("jardin_plants", "herbes"), main.world.objet_mat, _at[k] * Transform3D(turn, Vector3(0, 0.03, 0)), Color.WHITE, 32.0, false)
	if st == 3:
		i.label = "Récolter"
		i.icon = "main"
		i.priority = 2
	elif r.has("h"):
		i.label = "Désherber"
		i.icon = "feuille"
		i.priority = 2
	elif not wet_now:
		i.label = "Arroser"
		i.icon = "arrosoir"
		i.priority = 2
	else:
		var d := days_left(r, Saison.of(), p)
		i.label = "%s : %d %%, encore %s" % [cu.nom, roundi(g * 100.0), Clock.after(d)]
		i.icon = "oeil"


func refresh_all() -> void:
	for k: String in _acts.keys():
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
		return 0.050 + 0.026 * cos(u * TAU * 3.0) - 0.018 * smoothstep(0.80, 1.0, e)      # les carrés se touchent : pas d'herbe entre deux plants
	for j in n:
		for i in n:
			var u := float(i) / (n - 1) - 0.5
			var v := float(j) / (n - 1) - 0.5
			var e := 0.02
			var nx: float = (y.call(u - e, v) - y.call(u + e, v)) / (2.0 * e)
			var nz: float = (y.call(u, v - e) - y.call(u, v + e)) / (2.0 * e)
			st.set_normal(Vector3(nx, 1.0, nz).normalized())
			st.set_color(Color(1, 1, 1, 0.5 + 0.5 * cos(u * TAU * 3.0)))
			st.add_vertex(Vector3(u * 1.01, y.call(u, v), v * 1.01))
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
	var r := rec(k)
	var care: bool = Jeu.right() == Protocole.Droit.RAMASSER and stage(r) in [1, 2]
	if Jeu.right() < Protocole.Droit.CONSTRUIRE and not care:
		main.hud.toast("Ce potager est celui %s" % Style.de(main.share.host_name), Style.icon("graine"))
		return true
	match stage(r):
		0:
			var last := String(Jeu.state.records.get("graine", ""))
			if last != "" and Jeu.total(last) > 0:
				_sow([k], last)
			else:
				_choose_seed(k)
		3:
			_harvest(i, [k])
		_:
			if r.has("h"):
				_pull(i, k)
			elif thirsty(k):
				_water(i, pos_of(k))
			else:
				main.open_garden(owner(k))
	return true


func extras(i: Interactable) -> Array:
	var out := []
	if i.kind == "fleur" and Jeu.has_tool("arrosoir") and not Jeu.dream() and Jeu.right() >= Protocole.Droit.RAMASSER and int(Jeu.monde.fleurs.get(i.data.slot, {}).get("e", -9)) != Clock.tour and not Saison.raining():
		out.append(["arroser", "Arroser", "arrosoir"])
	if i.kind != "champ" or Jeu.right() < Protocole.Droit.CONSTRUIRE:
		return out
	var k: String = i.data.k
	var r := rec(k)
	match stage(r):
		0:
			var last := String(Jeu.state.records.get("graine", ""))
			if last != "" and Jeu.total(last) > 0:
				out.append(["graines", "Autre graine", "graine"])
		3:
			var n := _same(k, func(q: String) -> bool: return ripe(rec(q))).size()
			if n > 1:
				out.append(["tout", "Tout récolter (%d)" % n, "main"])
		_:
			if Jeu.total("engrais") > 0:
				out.append(["engrais", "Engrais (%d)" % Jeu.total("engrais"), "eclat"])
	return out


func second(i: Interactable, kind: String) -> bool:
	match kind:
		"graines":
			_choose_seed(i.data.k)
		"engrais":
			_feed(i)
		"tout":
			_harvest(i, _same(i.data.k, func(q: String) -> bool: return ripe(rec(q))))
		"arroser":
			_water(i, Vector2(i.pos.x, i.pos.z))
		_:
			return false
	return true


func _same(k: String, ok: Callable) -> Array:
	## Plants de la même parcelle, le plus proche d'abord.
	var out: Array = _plots.get(owner(k), []).filter(ok)
	var c := pos_of(k)
	out.sort_custom(func(a: String, b: String) -> bool: return pos_of(a).distance_squared_to(c) < pos_of(b).distance_squared_to(c))
	return out


func _choose_seed(k: String) -> void:
	if not Jeu.pantry.keys().any(_is_seed) and not Jeu.state.bag.any(func(s: Array) -> bool: return _is_seed(s[0])):
		Son.play("refus", -8.0)
		main.hud.toast("Il te faut des graines : Brume en vend, et les buissons en cachent", Style.icon("graine"))
		return
	Son.play("ui_ouvrir", -6.0)
	var free := _same(k, func(q: String) -> bool: return stage(rec(q)) == 0)
	var p := GrainesPanel.new(free.size(), plot_of(k))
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
		if not _acts.has(k) or stage(rec(k)) != 0 or not Jeu.use(seed_, 1):
			continue
		var r: Dictionary = store().get_or_add(k, {})
		r["c"] = Db.items[seed_].culture
		r["g"] = 0.0
		r["j"] = Clock.tour
		n += 1
		main.fx.burst("terre", _acts[k].pos, 4)
	refresh_all()
	Son.play("semer", -3.0)
	Jeu.stat("semis", n)
	Jeu.gain(mini(n, 6))
	main.refresh_action()
	await main._wait(0.25)
	main._free()


func _water(i: Interactable, at: Vector2) -> void:
	## Un coup d'arrosoir couvre toute la parcelle, et les fleurs tout autour.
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
	var id: String = owner(i.data.k) if i.kind == "champ" else ""
	for k: String in _acts:
		if (owner(k) == id or pos_of(k).distance_to(at) < 1.6) and thirsty(k):
			store()[k]["e"] = Clock.tour
			refresh(k)
			n += 1
			if owner(k) == id:
				main.fx.burst("eau", _acts[k].pos + Vector3(0, 0.4, 0), 2)
	for f: String in Jeu.monde.fleurs:
		var o: Dictionary = Jeu.monde.fleurs[f]
		if Vector2(o.x, o.z).distance_to(at) < 1.6 and int(o.get("e", -9)) != Clock.tour:
			o["e"] = Clock.tour
			n += 1
			main.fx.burst("eau", main.world.ground_pos(o.x, o.z) + Vector3(0, 0.35, 0), 2)
	if n > 0:
		Jeu.wear("arrosoir")
		Jeu.stat("arrosages", n)
		Jeu.gain(1)
	await main._wait(0.25)
	main.player.avatar.hold_tool("")
	main.refresh_action()
	main._free()


func _pull(i: Interactable, k: String) -> void:
	## Arrache les herbes folles : le plant respire, et l'on garde un peu de fibre.
	main._busy = true
	main.player.locked = true
	main.player.face_toward(i.pos)
	main.player.avatar.play_action("pickup")
	await main._wait(0.30)
	var n := 0
	for q: String in _same(k, func(x: String) -> bool: return rec(x).has("h")):
		store()[q].erase("h")
		refresh(q)
		n += 1
		main.fx.burst("feuille", _acts[q].pos + Vector3(0, 0.15, 0), 5)
	Son.play("recolter", -5.0, 1.15)
	if n > 0:
		Jeu.stat("desherbages", n)
		Jeu.gain(1)
		if Jeu.own():
			Jeu.add_item("fibre", mini(n, 3))
	main.refresh_action()
	await main._wait(0.22)
	main._free()


func _feed(i: Interactable) -> void:
	var r := rec(i.data.k)
	if stage(r) in [0, 3] or not Jeu.use("engrais", 1):
		return
	r["g"] = minf(float(r.get("g", 0.0)) + 1.0, float(Db.cultures[r.c].jours))
	Son.play("semer", -3.0, 1.2)
	main.fx.burst("etoile", i.pos + Vector3(0, 0.3, 0), 10)
	main.player.avatar.play_action("give")
	refresh(i.data.k)
	main.refresh_action()


func _harvest(i: Interactable, keys: Array) -> void:
	main._busy = true
	main.player.locked = true
	main.player.face_toward(i.pos)
	main.player.avatar.play_action("pickup")
	await main._wait(0.30)
	var got := {}
	for k: String in keys:
		var r := rec(k)
		if not ripe(r) or not _acts.has(k):
			continue
		var cu: Dictionary = Db.cultures[r.c]
		var id: String = r.c
		var n := yield_of(r, Saison.of(), hash("%s|%d|%d" % [k, int(r.get("j", 0)), Clock.tour]), Effets.on("main_verte"), plot_of(k))
		if cu.has("repousse"):
			r["g"] = float(cu.jours) - float(cu.repousse)
			r.erase("h")
		else:
			store().erase(k)
		refresh(k)
		main.fx.burst("feuille", _acts[k].pos + Vector3(0, 0.3, 0), 6)
		got[id] = int(got.get(id, 0)) + n
		Jeu.gain(2)
		if keys.size() > 1:
			Son.play("recolter", -5.0, randf_range(0.95, 1.12))
			await main._wait(0.07)
	if keys.size() == 1:
		Son.play("recolter", -3.0)
	for id: String in got:
		Jeu.discover(id, 0.0, int(got[id]))
		Jeu.add_item(id, int(got[id]))
		Jeu.stat("recoltes", int(got[id]))
	main.refresh_action()
	await main._wait(0.22)
	main._free()


# --- à chaque tour --------------------------------------------------------------------------------------------------

func renew(quiet := false) -> void:
	## Ce qui a eu de l'eau grandit. Un tour rattrapé au retour (« quiet ») ne fait ni herbes folles, ni annonces.
	var y := Clock.tour - 1
	var rained := Saison.raining()
	var season := Saison.of()
	var guards := []                     # épouvantails
	for o: Dictionary in Jeu.monde.poses.values():
		if o.i == "epouvantail":
			guards.append(Vector2(o.x, o.z))
	for k: String in store().keys():
		var p := plot_of(k)
		if p.is_empty():
			store().erase(k)             # la parcelle n'existe plus
			continue
		var r: Dictionary = store()[k]
		if rained and not p.has("abri"):
			r["e"] = Clock.tour          # la pluie arrose, comme l'arrosoir
		one_day(r, season, rained and not p.has("abri") or wet(r, y, p), p)
		if not quiet and stage(r) in [1, 2] and not r.has("h") and weed_tonight(k, Clock.tour, int(Jeu.monde.graine), p, pos_of(k), guards):
			r["h"] = 1
	if quiet:
		return
	refresh_all()
	var born := _cross_all(y, rained)
	if not born.is_empty() and Jeu.visite.is_empty():
		Jeu.stat("croisements", born.size())
		var rare := born.filter(func(f: String) -> bool: return int(Jeu.monde.fleurs[f].c) >= 4)
		if not rare.is_empty():
			var o: Dictionary = Jeu.monde.fleurs[rare[0]]
			main.news.push("Une fleur rare a éclos !", Db.icon("fl_%s_%d" % [o.t, int(o.c)]), [[null, "%s %s : tes fleurs se sont croisées." % [Db.fleurs[o.t].nom, Db.fleurs[o.t].couleurs[int(o.c)][0]]]])
			Jeu.gain(8)
		else:
			main.hud.toast("Une nouvelle fleur a poussé", Style.icon("fleur"))
	var ready_ := store().values().filter(ripe).size()
	if ready_ > 0 and Jeu.visite.is_empty():
		main.hud.toast("Au potager, %s" % ("%d plants sont mûrs" % ready_ if ready_ > 1 else "un plant est mûr"), Style.icon("graine"))


static func weed_tonight(k: String, day: int, seed_: int, p: Dictionary, at: Vector2, guards: Array) -> bool:
	## Une herbe folle, de temps en temps ; jamais sous la serre ni près d'un épouvantail.
	if p.has("abri") or at != Vector2.INF and guards.any(func(g: Vector2) -> bool: return g.distance_to(at) < SCARECROW):
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|%s|herbes" % [seed_, day, k])
	return rng.randf() < WEEDS


func _cross_all(day: int, rained: bool) -> Array:
	## Les fleurs voisines d'une même espèce donnent parfois naissance à une nouvelle, surtout si on les a arrosées.
	var out := []
	var F: Dictionary = Jeu.monde.fleurs
	var ids := F.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|fleurs" % [int(Jeu.monde.graine), day])
	var season := Saison.of()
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
