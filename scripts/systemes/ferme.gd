class_name Ferme
extends Systeme
## La ferme : poulaillers, bergerie et ruches. On y accueille des bêtes, on les nourrit, on les câline ; elles donnent des
## œufs, de la laine et du miel. Personne n'a jamais faim : une bête oubliée broute de l'herbe et donne un peu moins.
##
## Le bâtiment est un objet posé comme un autre (Jeu.monde.poses) ; ses habitants sont rangés à part, dans
## Jeu.monde.betes : « numéro du bâtiment:rang » -> {e espèce, c robe, n nom, a amitié, j arrivée, m dernier repas,
## k dernier câlin, p prêt (œufs, crans de laine, pots), g reste de miel, b naissance d'un poussin}

const LIMIT := {"poule": 12, "mouton": 6, "abeille": 4}      ## par île, pour qu'elle reste fluide
const EGGS := 3                      ## une poule garde au plus trois œufs
const WOOL := 4                      ## crans de laine avant la tonte
const POTS := 4                      ## pots de miel par essaim
const CHICK_DAYS := 3                ## tours avant qu'un poussin soit grand
const REPAS := 8                     ## un bon repas tient huit tours : quatre heures
const HEARTS := [8, 20, 40, 70, 110]
const BEES := 7.0                    ## les abeilles butinent les fleurs jusqu'à cette distance
const REACH := {"poule": 3.1, "poussin": 2.4, "mouton": 4.2}
const SEEN := 46.0                   ## au-delà, les bêtes ne sont plus dessinées

var _homes := {}                     ## bâtiment affiché -> {tr, item, acte, betes {clé: Bestiole}, signes [nœuds], essaim [nœuds]}
var _voice := 5.0
var _t := 0.0
var _hidden := {}
var _busy := false


# --- règles (sans affichage) -----------------------------------------------------------------------------------

static func store() -> Dictionary:
	return Jeu.monde.get_or_add("betes", {})


static func home_info(item: String) -> Dictionary:
	return Db.items.get(item, {}).get("ferme", {})


static func is_home(item: String) -> bool:
	return not home_info(item).is_empty()


static func fiche(species: String) -> Dictionary:
	return Db.betes.ferme.get("poule" if species == "poussin" else species, {})


static func owner(k: String) -> String:
	return k.get_slice(":", 0)


static func rank(k: String) -> int:
	return int(k.get_slice(":", 1))


static func homes(species := "") -> Array:
	## Bâtiments posés, de la plus ancienne à la plus récente.
	return Jeu.monde.poses.keys().filter(func(id: String) -> bool:
		var f := home_info(Jeu.monde.poses[id].i)
		return not f.is_empty() and (species == "" or f.espece == species))


static func folk_of(id: String) -> Array:
	## Clés des bêtes qui vivent dans ce bâtiment.
	var out := store().keys().filter(func(k: String) -> bool: return owner(k) == id)
	out.sort()
	return out


static func count(species: String) -> int:
	return store().values().filter(func(r: Dictionary) -> bool: return r.e == species or species == "poule" and r.e == "poussin").size()


static func room_left_in(id: String) -> int:
	var f := home_info(Jeu.monde.poses.get(id, {}).get("i", ""))
	return 0 if f.is_empty() else int(f.place) - folk_of(id).size()


static func free_rank(id: String) -> int:
	var used := folk_of(id).map(rank)
	var n := 0
	while n in used:
		n += 1
	return n


static func species_of(id: String) -> String:
	return home_info(Jeu.monde.poses.get(id, {}).get("i", "")).get("espece", "")


static func open_for(species: String) -> bool:
	return Jeu.open(fiche(species).cle)


static func why_not(id: String) -> String:
	## Pourquoi ne peut-on pas accueillir une bête ici ? « » si l'on peut.
	var s := species_of(id)
	if s == "" or s == "abeille":
		return "Les abeilles s'installent toutes seules."
	if not open_for(s):
		return "%s au niveau %d." % ["Les poules arrivent" if s == "poule" else "Les moutons arrivent", int(Db.cles[fiche(s).cle])]
	if room_left_in(id) <= 0:
		return "Il n'y a plus de place ici."
	if count(s) >= int(LIMIT[s]):
		return "L'île compte déjà %d %s : c'est le maximum." % [count(s), "poules" if s == "poule" else "moutons"]
	return ""


static func price(species: String) -> int:
	return 0 if Jeu.creative() else int(fiche(species).prix)


static func welcome(id: String, coat: int, name_: String) -> String:
	## Accueille une bête. « » si c'est fait, sinon la raison.
	var why := why_not(id)
	var s := species_of(id)
	if why == "":
		why = Compagnons.name_error(name_)
	if why == "" and int(Jeu.state.songes) < price(s):
		why = "Il te manque %s." % Besoins.coins(price(s) - int(Jeu.state.songes))
	if why != "":
		return why
	if price(s) > 0:
		Jeu.spend(price(s))
	store()["%s:%d" % [id, free_rank(id)]] = {"e": s, "c": clampi(coat, 0, fiche(s).robes.size() - 1), "n": name_.strip_edges(), "a": 0, "j": Clock.tour, "p": WOOL if s == "mouton" else 1}
	Jeu.stat("betes")
	Jeu.stat("accueil_" + s)
	Jeu.gain(Jeu.share(0.03, 12))
	return ""


static func hearts(r: Dictionary) -> int:
	return HEARTS.filter(func(n: int) -> bool: return int(r.get("a", 0)) >= n).size()


static func colors_of(r: Dictionary) -> Array:
	if r.e == "poussin":
		return ["#FFD85C", "#FFE58A", ""]
	var l: Array = fiche(r.e).robes
	return l[clampi(int(r.get("c", 0)), 0, l.size() - 1)].slice(1)


static func size_of(r: Dictionary) -> float:
	if r.e == "poussin":
		return 1.0 + 0.16 * clampi(Clock.tour - int(r.get("b", Clock.tour)), 0, CHICK_DAYS)
	return 1.12 if r.e == "poule" else 1.22


static func fed(r: Dictionary, tour: int) -> bool:
	return tour - int(r.get("m", -99)) < REPAS


static func hungry(id: String) -> Array:
	return folk_of(id).filter(func(k: String) -> bool: return store()[k].e != "abeille" and not fed(store()[k], Clock.tour))


static func meal_for(species: String) -> String:
	## Ce que l'on possède et qu'elle mange, dans l'ordre de ses goûts ; à goût égal, le moins cher. « » s'il n'y a rien.
	for what: String in fiche(species).mange:
		var best := ""
		for id: String in Db.items:
			if (id == what or Db.items[id].type == what) and Jeu.total(id) > 0 and (best == "" or int(Db.items[id].valeur) < int(Db.items[best].valeur)):
				best = id
		if best != "":
			return best
	return ""


static func feed(id: String) -> Dictionary:
	## Nourrit tous ceux qui n'ont pas encore mangé, tant qu'il y a de quoi. {n, objets {id: nombre}}
	var out := {"n": 0, "objets": {}}
	for k: String in hungry(id):
		var r: Dictionary = store()[k]
		if not Jeu.creative():
			var m := meal_for(r.e)
			if m == "" or not Jeu.use(m, 1):
				break
			out.objets[m] = int(out.objets.get(m, 0)) + 1
		r["m"] = Clock.tour
		r["a"] = int(r.get("a", 0)) + 1
		out.n += 1
	return out


static func ready_in(id: String) -> int:
	## Ce qui attend d'être ramassé au bâtiment : œufs ou pots. La laine, elle, se tond sur le mouton.
	return folk_of(id).reduce(func(n: int, k: String) -> int: return n + (int(store()[k].get("p", 0)) if store()[k].e in ["poule", "abeille"] else 0), 0)


static func can_shear(r: Dictionary) -> bool:
	return r.e == "mouton" and int(r.get("p", 0)) >= WOOL


static func fleece(r: Dictionary) -> int:
	return 1 + int(hearts(r) >= 2) + int(hearts(r) >= 5)


static func grow(r: Dictionary, day: int, seed_: int, flowers := 0, winter := false) -> void:
	## Un tour passe. « day » est le tour qui commence.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var ate := fed(r, day - 1)
	match String(r.e):
		"poussin":
			if day - int(r.get("b", day)) >= CHICK_DAYS:
				r["e"] = "poule"
				r["p"] = 1
				r.erase("b")
		"poule":
			var n := 1 if ate or posmod(day + seed_, 3) == 0 else 0
			if ate and hearts(r) >= 4 and rng.randf() < 0.40:
				n += 1
			r["p"] = mini(EGGS, int(r.get("p", 0)) + n)
		"mouton":
			r["p"] = mini(WOOL, int(r.get("p", 0)) + (2 if ate else 1))
		"abeille":
			var g := float(r.get("g", 0.0)) + (0.34 + 0.9 * minf(flowers, 18.0) / 18.0) * (0.4 if winter else 1.0)
			var most: int = POTS * int(r.get("s", 1))
			r["p"] = mini(most, int(r.get("p", 0)) + int(g) * int(r.get("s", 1)))
			r["g"] = snappedf(g - int(g), 0.01)


static func flowers_near(c: Vector2) -> int:
	var n := 0
	for f: Dictionary in Jeu.monde.fleurs.values():
		if Vector2(f.x, f.z).distance_to(c) < BEES:
			n += 1
	return n


static func why_not_hatch(id: String) -> String:
	## Peut-on faire couver un œuf ici ?
	var why := why_not(id)
	if why != "":
		return why
	if not folk_of(id).any(func(k: String) -> bool: return store()[k].e == "poule" and hearts(store()[k]) >= 2):
		return "Il faut une poule qui t'aime déjà bien : deux cœurs."
	if Jeu.total("oeuf") < 1:
		return "Il faut un œuf."
	return ""


static func hatch(id: String, r: RandomNumberGenerator) -> String:
	## Un œuf reste au chaud : demain, un poussin. Il devient une poule en trois jours, avec la robe d'une poule de la maison.
	if why_not_hatch(id) != "" or not Jeu.use("oeuf", 1):
		return ""
	var hens := folk_of(id).filter(func(k: String) -> bool: return store()[k].e == "poule")
	var taken := store().values().map(func(x: Dictionary) -> String: return x.get("n", ""))
	var names: Array = fiche("poule").noms.filter(func(n: String) -> bool: return n not in taken)
	var k := "%s:%d" % [id, free_rank(id)]
	var coat := int(store()[hens[r.randi_range(0, hens.size() - 1)]].c) if r.randf() < 0.75 else r.randi_range(0, fiche("poule").robes.size() - 1)
	store()[k] = {"e": "poussin", "c": coat, "n": names[r.randi_range(0, names.size() - 1)] if not names.is_empty() else "Piou", "a": 4, "j": Clock.tour, "b": Clock.tour, "p": 0}
	Jeu.stat("poussins")
	return k


static func too_many(item: String) -> String:
	## Limite douce, pour que l'île reste fluide.
	var s: String = home_info(item).espece
	var n: int = homes(s).reduce(func(a: int, id: String) -> int: return a + int(home_info(Jeu.monde.poses[id].i).place), 0)
	return "" if n + int(home_info(item).place) <= int(LIMIT[s]) else "Il y a déjà assez de place pour toutes les bêtes de l'île"


static func fair(old: Variant, new_: Variant, right: int, day: int) -> bool:
	## Ce changement venu d'un ami est-il honnête ? Nourrir et câliner avec le droit de ramasser ; récolter et accueillir avec
	## celui de construire. Personne n'invente d'œufs, et personne ne fait disparaître une bête.
	if not new_ is Dictionary:
		return false
	var b: Dictionary = new_
	if old == null or (old as Dictionary).is_empty():
		return right >= Protocole.Droit.CONSTRUIRE and int(b.get("a", 0)) <= 4 and (int(b.get("p", 0)) <= (WOOL if b.e == "mouton" else 1)) and b.e != "abeille"
	var a: Dictionary = old
	if a.e != b.e or int(a.get("c", 0)) != int(b.get("c", 0)) or int(a.get("j", 0)) != int(b.get("j", 0)) or int(a.get("b", 0)) != int(b.get("b", 0)) or int(a.get("s", 1)) != int(b.get("s", 1)):
		return false
	if int(b.get("a", 0)) - int(a.get("a", 0)) not in range(0, 5) or int(b.get("m", 0)) > day or int(b.get("k", 0)) > day:
		return false
	if right >= Protocole.Droit.CONSTRUIRE:
		return int(b.get("p", 0)) <= int(a.get("p", 0))
	return right >= Protocole.Droit.RAMASSER and int(b.get("p", 0)) == int(a.get("p", 0)) and a.get("n", "") == b.get("n", "")


static func clean(v: Dictionary) -> Variant:
	## Une bête reçue d'un autre téléphone, remise au propre, ou rien.
	if not v.get("e") in ["poule", "poussin", "mouton", "abeille"]:
		return null
	var n := Protocole.text(v.get("n"), Compagnons.NAME_MAX)
	if Filtre.refuse(n) != "":
		n = "Sans nom"
	var out := {"e": String(v.e), "c": Protocole.num(v.get("c"), 0, 31), "n": n, "a": Protocole.num(v.get("a"), 0, 9999), "j": Protocole.num(v.get("j"), 0, 999999), "p": Protocole.num(v.get("p"), 0, 99)}
	for f: String in ["m", "k", "b", "s"]:
		if v.has(f):
			out[f] = Protocole.num(v[f], 0, 999999)
	if v.has("g"):
		out["g"] = Protocole.real(v.g, 0.0, 1.0)
	return out


# --- affichage : appelé par Poses quand un bâtiment arrive, part ou change de place ---------------------------------------

func _setup() -> void:
	main.outside.farm = self
	Jeu.level_up.connect(func(_l: int) -> void: _swarm_in())


func clear() -> void:
	for id: String in _homes.keys():
		drop_home(id)
	_hidden.clear()


func load_world() -> void:
	clear()
	for id: String in main.outside.store:
		if is_home(main.outside.store[id].i):
			put_home(id)
	_swarm_in()


func _swarm_in() -> void:
	## Une ruche posée attire son essaim dès que l'on a le niveau.
	if Jeu.guest() or not Jeu.state.started or not open_for("abeille"):
		return
	for id in homes("abeille"):
		if folk_of(id).is_empty():
			store()["%s:0" % id] = {"e": "abeille", "c": 0, "n": "Les abeilles", "a": 0, "j": Clock.tour, "p": 0, "s": int(home_info(Jeu.monde.poses[id].i).place)}
			refresh("%s:0" % id)


func home_time() -> bool:
	return not Clock.is_between(6.3, 20.0) or Saison.raining()


func put_home(id: String) -> void:
	drop_home(id)
	var o: Dictionary = main.outside.store[id]
	var it: Dictionary = Db.items[o.i]
	var tr := main.outside.transform_of(o)
	var hf := Poses.half_of(it)
	var front := tr * Vector3(0, 0, hf.y + 0.9)
	var i := Interactable.make("ferme", tr.origin + Vector3(0, 0.6, 0), hf.length() + 0.95, "", "patte", {"id": id}, 1)
	i.stand = Vector2(front.x, front.z) if not main.walk.blocked(Vector2(front.x, front.z), 0.2) else Vector2.INF
	main.inter.add(i)
	_homes[id] = {"tr": tr, "item": o.i, "acte": i, "betes": {}, "signes": [], "essaim": []}
	for k: String in folk_of(id):
		_show(k)
	_signs(id)
	_swarm_in()


func drop_home(id: String) -> void:
	if not _homes.has(id):
		return
	var h: Dictionary = _homes[id]
	main.inter.remove(h.acte)
	for k: String in h.betes.keys():
		_hide(k)
	for l: Array in [h.signes, h.essaim]:
		for n: Node3D in l:
			n.queue_free()
	_homes.erase(id)


func hide_home(id: String, on: bool) -> void:
	## Bâtiment soulevé en mode construction : ses habitants attendent, et réapparaissent à sa nouvelle place.
	if not _homes.has(id):
		return
	if on:
		_hidden[id] = true
	else:
		_hidden.erase(id)
	for l: Array in [_homes[id].betes.values(), _homes[id].signes, _homes[id].essaim]:
		for n: Node3D in l:
			n.visible = not on


func covers(x: float, z: float) -> bool:
	## On ne creuse pas sous une maison habitée.
	for id: String in _homes:
		if folk_of(id).is_empty():
			continue
		var l: Vector3 = (_homes[id].tr as Transform3D).affine_inverse() * Vector3(x, 0, z)
		var hf := Poses.half_of(Db.items[_homes[id].item]) + Vector2(0.5, 0.5)
		if absf(l.x) < hf.x and absf(l.z) < hf.y:
			return true
	return false


func _show(k: String) -> void:
	var id := owner(k)
	if not _homes.has(id):
		return
	_hide(k)
	var r: Dictionary = store()[k]
	var h: Dictionary = _homes[id]
	if r.e == "abeille":
		if h.essaim.is_empty():
			for n in 5:
				var m := MeshInstance3D.new()
				m.mesh = Modeles.mesh("compagnie", "abeille")
				m.material_override = main.world.objet_mat
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.visibility_range_end = 20.0
				main.world.add_child(m)
				h.essaim.append(m)
		return
	var b := Bestiole.new()
	main.world.add_child(b)
	b.setup(k, r.e, colors_of(r), size_of(r), main.walk)
	b.bete.body.visibility_range_end = SEEN
	b.inter = Interactable.make("bete", Vector3.ZERO, 1.25, "", "patte", {"k": k}, -1)
	main.inter.add(b.inter, true)
	h.betes[k] = b
	_situate(b, h, rank(k))
	_label(k)


func _situate(b: Bestiole, h: Dictionary, n: int) -> void:
	var tr: Transform3D = h.tr
	var hf := Poses.half_of(Db.items[h.item])
	var out := tr * Vector3(0, 0, hf.y + 1.5)
	b.center = Vector2(out.x, out.z)
	b.reach = REACH.get(b.kind, 3.0)
	var d: Vector3
	if b.kind == "mouton":
		d = tr * Vector3((n % 3 - 1) * 0.78, 0, 0.12 + 0.18 * (n % 2))      # couchés sur la paille, sous l'abri
		b.dir = Vector2(tr.basis.z.x, tr.basis.z.z).rotated((n % 3 - 1) * 0.35).normalized()
	else:
		d = tr * Vector3(-0.18, 0, hf.y + 0.12)
	b.door = Vector2(d.x, d.z)
	if home_time():
		b.sleep_now()
		return
	var at := b.center
	for t in 12:
		var q := b.center + Vector2.from_angle(n * 2.1 + t * 1.3) * (0.4 + 0.18 * t)
		if not main.walk.blocked(q, 0.2):
			at = q
			break
	b.place(at)


func _hide(k: String) -> void:
	var h: Dictionary = _homes.get(owner(k), {})
	if h.is_empty() or not h.betes.has(k):
		return
	var b: Bestiole = h.betes[k]
	main.inter.remove(b.inter)
	b.queue_free()
	h.betes.erase(k)


func refresh(k: String) -> void:
	## Une bête est arrivée, a grandi, a mangé ou vient d'être tondue.
	var id := owner(k)
	if not _homes.has(id):
		return
	var h: Dictionary = _homes[id]
	if not store().has(k):
		_hide(k)
	else:
		var r: Dictionary = store()[k]
		var b: Bestiole = h.betes.get(k)
		if b == null or b.kind != r.e:
			_show(k)
		else:
			_label(k)
	_signs(id)


func _label(k: String) -> void:
	var b: Bestiole = _homes.get(owner(k), {}).get("betes", {}).get(k)
	if b == null:
		return
	var r: Dictionary = store()[k]
	var shear := can_shear(r) and Jeu.right() >= Protocole.Droit.CONSTRUIRE
	b.inter.label = ("Tondre %s" if shear else "Câliner %s") % r.get("n", "")
	b.inter.icon = "ciseaux" if shear else "patte"
	b.inter.priority = 1 if shear else -1
	if r.e == "mouton":
		b.bete.wool = clampf(float(r.get("p", 0)) / WOOL, 0.0, 1.0)


func _signs(id: String) -> void:
	## Ce qui est prêt se voit de loin : les œufs dans la paille, les pots au pied de la ruche. L'action du bâtiment suit.
	var h: Dictionary = _homes.get(id, {})
	if h.is_empty():
		return
	for n: Node3D in h.signes:
		n.queue_free()
	h.signes = []
	var s := species_of(id)
	var n := ready_in(id)
	var hf := Poses.half_of(Db.items[h.item])
	for k in mini(n, 6):
		var m := MeshInstance3D.new()
		m.mesh = Modeles.mesh("ferme", "oeuf" if s == "poule" else "miel")
		m.material_override = main.world.objet_mat
		m.visibility_range_end = 26.0
		main.world.add_child(m)
		var l := Vector3(0.34 + 0.13 * (k % 3), 0, hf.y + 0.10 + 0.15 * (k / 3)) if s == "poule" else Vector3(hf.x + 0.10 + 0.17 * (k / 3), 0, 0.22 - 0.19 * (k % 3))
		var at: Vector3 = h.tr * l
		m.position = Vector3(at.x, main.walk.data.height(at.x, at.z), at.z)
		m.rotation.y = k * 1.9
		m.scale = Vector3.ONE * (1.35 if s == "poule" else 1.1)
		h.signes.append(m)
	var i: Interactable = h.acte
	var build := Jeu.right() >= Protocole.Droit.CONSTRUIRE
	i.priority = 1
	if not open_for(s):
		i.label = "%s : niveau %d" % [Db.item_name(h.item), int(Db.cles[fiche(s).cle])]
		i.icon = "verrou"
	elif n > 0 and build:
		i.label = ("Ramasser l'œuf" if n == 1 else "Ramasser %d œufs" % n) if s == "poule" else ("Récolter le miel" if n == 1 else "Récolter %d pots de miel" % n)
		i.icon = "oeuf" if s == "poule" else "abeille"
		i.priority = 2
	elif folk_of(id).is_empty():
		i.label = "Accueillir une poule" if s == "poule" else "Accueillir un mouton"
		i.icon = "poule" if s == "poule" else "mouton"
	elif not hungry(id).is_empty():
		i.label = "Nourrir les poules" if s == "poule" else "Nourrir les moutons"
		i.icon = "epi"
	else:
		i.label = {"poule": "Voir les poules", "mouton": "Voir les moutons", "abeille": "Voir les abeilles"}[s]
		i.icon = {"poule": "poule", "mouton": "mouton", "abeille": "abeille"}[s]


func refresh_all() -> void:
	for id: String in _homes:
		for k: String in folk_of(id):
			var b: Bestiole = _homes[id].betes.get(k)
			if store()[k].e != "abeille" and (b == null or b.kind != store()[k].e):
				_show(k)
			else:
				_label(k)
		for k: String in _homes[id].betes.keys():
			if not store().has(k):
				_hide(k)
		_signs(id)


func _process(delta: float) -> void:
	if _homes.is_empty() or main.inside and not main.share.company():
		return
	_t += delta
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var home := home_time()
	var pl := main.player.pos2()
	var rush := main.player.speed > 3.4 and not main.inside
	var near: Bestiole = null
	var best := 9.0
	for id: String in _homes:
		if _hidden.has(id):
			continue
		var h: Dictionary = _homes[id]
		var far := eye.global_position.distance_to((h.tr as Transform3D).origin)
		if far > SEEN + 12.0:
			continue
		for k: String in h.betes:
			var b: Bestiole = h.betes[k]
			b.life(delta, home, far)
			var d := b.pos2().distance_to(pl)
			if rush and d < 0.95:
				b.scare(pl)
			if d < best and b.visible:
				best = d
				near = b
			if d < 2.2 and main.player.speed < 0.3 and not b.inside:
				b.bete.look_at_point(main.player.global_position + Vector3(0, 0.8, 0))
			else:
				b.bete.look_away()
		if not h.essaim.is_empty() and far < 22.0:
			_buzz(h, home)
	_voice -= delta
	if _voice <= 0.0:
		_voice = randf_range(5.0, 12.0)
		if near and not near.inside and main.mode == Main.Mode.JEU and not main.inside:
			Son.play("piou" if near.kind == "poussin" else fiche(near.kind).cri, -13.0 - best * 1.3, randf_range(0.92, 1.1))


func _buzz(h: Dictionary, home: bool) -> void:
	## Cinq abeilles suffisent à faire un essaim : elles vont et viennent entre la ruche et les fleurs.
	var tr: Transform3D = h.tr
	var out := not home and Saison.of() != "hiver"
	var swarm: Array = h.essaim
	for n in swarm.size():
		var m: MeshInstance3D = swarm[n]
		m.visible = out
		if not out:
			continue
		var t := _t * (0.55 + 0.09 * n) + n * 2.3
		var r := 0.75 + 0.55 * sin(t * 0.61 + n)
		var p := tr * Vector3(cos(t) * r, 0.0, 0.35 + sin(t * 1.13) * r)
		p.y = tr.origin.y + 0.75 + 0.30 * sin(t * 1.7 + n) + 0.03 * sin(_t * 17.0 + n)
		var d := p - m.position
		m.position = p
		if d.length() > 0.001:
			m.rotation.y = atan2(d.x, d.z)


# --- actions --------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"ferme":
			_tend(i.data.id)
		"bete":
			_approach(i.data.k)
		_:
			return false
	return true


func extras(i: Interactable) -> Array:
	if i.kind != "ferme" or not open_for(species_of(i.data.id)):
		return []
	var id: String = i.data.id
	var out := []
	if i.icon != "epi" and not hungry(id).is_empty() and Jeu.right() >= Protocole.Droit.RAMASSER:
		out.append(["nourrir", "Nourrir", "epi"])
	if i.icon not in ["poule", "mouton", "abeille"] or not folk_of(id).is_empty() and i.icon == "oeuf":
		out.append(["voir_betes", "Voir", {"poule": "poule", "mouton": "mouton", "abeille": "abeille"}[species_of(id)]])
	return out


func second(i: Interactable, kind: String) -> bool:
	match kind:
		"nourrir":
			if not main.share.refuse(i):
				_feed(i.data.id)
		"voir_betes":
			main.open_animals("ferme", i.data.id)
		_:
			return false
	return true


func _tend(id: String) -> void:
	## Le geste le plus utile du moment : ramasser, accueillir, nourrir, ou simplement regarder.
	var s := species_of(id)
	if not open_for(s):
		Son.play("refus", -8.0)
		main.hud.toast("%s au niveau %d" % [{"poule": "Les poules arrivent", "mouton": "Les moutons arrivent", "abeille": "Les abeilles s'installeront"}[s], int(Db.cles[fiche(s).cle])], Style.icon("verrou"))
		return
	var build := Jeu.right() >= Protocole.Droit.CONSTRUIRE
	if ready_in(id) > 0 and build:
		_collect(id)
	elif folk_of(id).is_empty() and build:
		main.open_newcomer(id)
	elif not hungry(id).is_empty() and Jeu.right() >= Protocole.Droit.RAMASSER:
		_feed(id)
	else:
		main.open_animals("ferme", id)


func _collect(id: String) -> void:
	## Œufs ou miel : tout ce qui est prêt, tant que le sac a de la place.
	var s := species_of(id)
	_start(_homes[id].acte.pos)
	main.player.avatar.play_action("pickup")
	await main._wait(0.42)
	var n := 0
	var gold := 0
	var full := false
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d|%d|%s|dore" % [int(Jeu.monde.graine), Clock.tour, id])
	for k: String in folk_of(id):
		var x: Dictionary = store()[k]
		if x.e not in ["poule", "abeille"]:
			continue
		while int(x.get("p", 0)) > 0 and not full:
			var item := "oeuf" if s == "poule" else "miel"
			if s == "poule" and hearts(x) >= 5 and r.randf() < 0.05:
				item = "oeuf_dore"
			if Jeu.add_item(item, 1, true) < 1:
				full = true
				break
			x["p"] = int(x.p) - 1
			n += 1
			gold += int(item == "oeuf_dore")
			Jeu.discover(item)
		main.share.hurry()
	if n > 0:
		Jeu.stat("oeufs" if s == "poule" else "miels", n)
		Son.play("prise", -5.0)
		main._float_icon(Db.icon("oeuf" if s == "poule" else "miel"), main.player.global_position + Vector3(0, 1.3, 0))
		main.hud.toast(("%d œuf%s tout frais" if s == "poule" else "%d pot%s de miel") % [n, "s" if n > 1 else ""], Db.icon("oeuf" if s == "poule" else "miel"))
		Jeu.gain(mini(6, n))
	if gold > 0:
		Jeu.stat("oeufs_dores", gold)
		Son.play("bravo", -4.0)
		main.fx.burst("etoile", main.player.global_position + Vector3(0, 1.2, 0), 18)
		main.news.push("Un œuf doré !", Db.icon("oeuf_dore"), [[null, "Il brillait au milieu des autres. La poule fait comme si de rien n'était."]], Style.SOLEIL, 4.0)
	if full:
		main.hud.toast("Ton sac est plein", Style.icon("sac_dos"))
	_signs(id)
	main.save()
	await main._wait(0.25)
	main._free()


func _start(at: Vector3) -> void:
	main._busy = true
	main.player.locked = true
	main.player.face_toward(at)


func _feed(id: String) -> void:
	var s := species_of(id)
	if meal_for(s) == "" and not Jeu.creative():
		Son.play("refus", -8.0)
		main.hud.toast("Il faut %s. Le potager en donne, et les buissons aussi." % fiche(s).repas, Style.icon("epi"))
		return
	_start(_homes[id].acte.pos)
	main.player.avatar.play_action("give")
	await main._wait(0.45)
	var got := feed(id)
	var foods := PackedStringArray()
	for it: String in got.objets:
		foods.append("%d × %s" % [int(got.objets[it]), Db.item_name(it).to_lower()])
		main._float_icon(Db.icon(it), main.player.global_position + main.player.global_basis.z * 0.5 + Vector3(0, 0.9, 0))
	Son.play("semer", -6.0)
	Jeu.stat("repas", got.n)
	main.share.hurry()
	for k: String in folk_of(id):
		var b: Bestiole = _homes[id].betes.get(k)
		if b and b.visible and not b.inside:
			b.bete.eating = true
			b._goal = Vector2.INF
			b._wait = 4.0
			main.fx.burst("coeur", b.global_position + Vector3(0, 0.6, 0), 2)
	Son.play(fiche(s).cri, -8.0)
	if got.n > 0:
		main.hud.toast("Tout le monde a mangé%s" % (" : " + ", ".join(foods) if not foods.is_empty() else ""), Style.icon("epi"))
	refresh_all()
	main.save()
	await main._wait(0.5)
	main._free()


func _approach(k: String) -> void:
	## Un câlin, ou la tonte quand la laine est prête.
	if not store().has(k) or not _homes.has(owner(k)):
		return
	var r: Dictionary = store()[k]
	var b: Bestiole = _homes[owner(k)].betes.get(k)
	if b == null:
		return
	if Jeu.right() < Protocole.Droit.RAMASSER:
		main.hud.toast("%s te regarde passer" % r.n, Style.icon("patte"))
		return
	b.hold = 2.4
	b.bete.eating = false
	if not b.inside:
		b.bete.pose = Bete.Pose.DEBOUT
		b.dir = (main.player.pos2() - b.pos2()).normalized()
	_start(b.global_position)
	if can_shear(r) and Jeu.right() >= Protocole.Droit.CONSTRUIRE:
		await _shear(k, r, b)
	else:
		main.player.avatar.play_action("pickup")
		main.player.avatar.set_expression("content", 2.0)
		await main._wait(0.42)
		var fresh := int(r.get("k", -9)) != Clock.tour
		var before := hearts(r)
		r["k"] = Clock.tour
		if fresh:
			r["a"] = int(r.get("a", 0)) + 2
		Jeu.stat("calins")
		Son.play("piou" if r.e == "poussin" else fiche(r.e).cri, -5.0)
		if is_instance_valid(b):
			b.bete.hop(1)
			main.fx.burst("coeur", b.global_position + Vector3(0, float(b.bete.infos.h) * 1.2, 0), 7 if fresh else 3)
		if hearts(r) > before:
			main.news.push("%s t'aime encore plus" % r.n, Style.icon("coeur"), [[Style.icon("coeur"), "%d cœur%s sur 5" % [hearts(r), "s" if hearts(r) > 1 else ""]]], Style.PECHE)
	main.share.hurry()
	refresh(k)
	main.save()
	await main._wait(0.5)
	main._free()


func _shear(k: String, r: Dictionary, b: Bestiole) -> void:
	var n := fleece(r)
	if not Jeu.can_add("laine"):
		main.hud.toast("Ton sac est plein", Style.icon("sac_dos"))
		return
	main.player.avatar.play_action("pickup")
	Son.play("ciseaux", -4.0)
	await main._wait(0.35)
	main.fx.burst("neige", b.global_position + Vector3(0, 0.5, 0), 14)
	await main._wait(0.35)
	r["p"] = 0
	r["a"] = int(r.get("a", 0)) + 1
	n = Jeu.add_item("laine", n, true)
	Jeu.discover("laine")
	Jeu.stat("laines")
	Jeu.gain(4)
	if is_instance_valid(b):
		b.bete.wool = 0.0
		b.bete.hop(2)
		main.fx.burst("neige", b.global_position + Vector3(0, 0.5, 0), 14)
	Son.play("bele", -4.0)
	main._float_icon(Db.icon("laine"), main.player.global_position + Vector3(0, 1.3, 0))
	main.hud.toast("%s se sent tout léger : %d pelote%s de laine" % [r.n, n, "s" if n > 1 else ""], Db.icon("laine"))


static func why_stay(id: String) -> String:
	## Un bâtiment habité se déplace, mais ne se range pas : personne ne dort dans une réserve.
	if species_of(id) == "abeille":
		return "Récolte d'abord le miel, puis range la ruche" if ready_in(id) > 0 else ""
	return "Des bêtes vivent ici : tu peux déplacer leur maison, pas la ranger" if not folk_of(id).is_empty() else ""


static func leave(id: String) -> void:
	## La ruche s'en va dans la réserve : l'essaim reviendra quand elle sera reposée.
	for k: String in folk_of(id):
		store().erase(k)


func give_back(k: String) -> void:
	## Confie une bête à Brume : elle retrouve une grande prairie, et la place se libère.
	if not store().has(k):
		return
	store().erase(k)
	refresh(k)
	main.share.hurry()
	main.save()


func renew(quiet := false) -> void:
	var gone := []
	for k: String in store().keys():
		var o: Dictionary = Jeu.monde.poses.get(owner(k), {})
		if o.is_empty() or not is_home(o.i):
			gone.append(k)
			continue
		var r: Dictionary = store()[k]
		var was: String = r.e
		grow(r, Clock.tour, hash("%d|%d|%s|bete" % [int(Jeu.monde.graine), Clock.tour, k]), flowers_near(Vector2(o.x, o.z)) if was == "abeille" else 0, Saison.of() == "hiver")
		if was == "poussin" and r.e == "poule" and Jeu.visite.is_empty() and not quiet:
			main.hud.toast("%s est devenue une belle poule" % r.n, Style.icon("poule"))
	for k: String in gone:
		store().erase(k)
	if quiet:
		return
	refresh_all()
	var n: int = homes("poule").reduce(func(a: int, id: String) -> int: return a + ready_in(id), 0)
	if n > 0 and Jeu.visite.is_empty():
		main.hud.toast("Au poulailler, %s" % ("%d œufs t'attendent" % n if n > 1 else "un œuf t'attend"), Style.icon("oeuf"))
