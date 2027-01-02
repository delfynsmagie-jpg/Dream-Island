class_name ServiceMaison
extends Service
## Le service chez soi : mes clients sont les habitants de l'île, et ma carte, les plats que je sais faire. Ici, on cuisine pour de vrai. Derrière
## le plan de travail, on coupe, on verse, on mélange, avec un seul gros bouton ; on pose sur le feu, ça cuit, et l'on reprend quand c'est
## prêt, rien qu'en s'approchant ; puis on porte le plat à celui qui l'attend. La recette est celle du jeu : les mêmes ingrédients.

## clients, durée, patience, –, place sur le plateau
const TOURS := [[6, 156.0, 76.0, 5, 2], [9, 200.0, 70.0, 5, 3], [13, 250.0, 66.0, 5, 3]]
const AU_PLAN := 0.95                ## mètres : on est au plan de travail
const AU_FEU := 0.62
const TOURNE := 1.5                  ## secondes à mélanger
const CUIT := 6.5                    ## secondes sur le feu
const DORE := 6.5                    ## et l'on a ce temps-là pour le reprendre au meilleur moment…
const BRULE := 17.0                  ## … puis jusque-là avant qu'il ne brûle
const GESTE := 0.55                  ## après un geste, les mains restent en place ce temps-là

var card: Array = []                 ## les plats de ma carte
var star := ""                       ## le plat du jour : il fait plaisir à tout le monde
var fed := {}                        ## habitant -> servi
var wish := ""                       ## le plat que l'on veut faire d'abord (on a touché sa commande)
var prep := {}                       ## ce que l'on prépare : {d: le plat, l: les gestes, k: où l'on en est, n: part du geste faite}
var raw := ""                        ## le plat préparé, dans le saladier que l'on porte
var passe: Array = []                ## plats finis, posés sur le plan de travail
var fires: Array = []                ## {la, pot, etat: « », cuit, pret, brule, d, t, n: ce que l'on voit}
var burnt := 0

var _cares := {}                     ## plat -> le soin mis à chacun
var _board: Node3D                   ## le plan de travail : la planche, le couteau, le saladier
var _spots := {}                     ## planche, bol, passe -> place dans le monde, et où l'on se tient
var _knife: MeshInstance3D
var _bowl: MeshInstance3D
var _spoon: MeshInstance3D
var _inside: MeshInstance3D          ## ce qu'il y a dans le saladier
var _item: Decoupe
var _load: Node3D                    ## le saladier que l'on porte
var _load_in: MeshInstance3D
var _posed: Array[MeshInstance3D] = []
var _busy := 0.0                     ## les mains sont au travail
var _chop := 1.0                     ## le couteau qui tombe : 0 en haut, 1 revenu
var _swirl := 0.0
var _lean := 0.0
var _tint := Color.WHITE
var _holding := false


func open(m: Main, r: int, dishes: Array, day_dish: String) -> void:
	card = dishes
	star = day_dish
	setup(m, r)
	_who = Restaurant.guests()
	_who.shuffle()
	_kitchen()
	bar = _spots.planche.pieds


func total() -> int:
	return TOURS[rank][0]


func duration() -> float:
	return TOURS[rank][1]


func menu() -> Array:
	return card


func room_on_tray() -> int:
	return TOURS[rank][4]


func patience() -> float:
	return TOURS[rank][2]


func tip_for(c: Dictionary, q: float) -> int:
	## Un bon plat vaut plus cher ; le plat du jour, une fois et demie.
	fed[c.qui] = true
	var worth := 2.0 + minf(float(Db.items.get(c.plat, {}).get("valeur", 40)) * 0.045, 6.0)
	return roundi(q * worth * 1.25 * (1.5 if c.plat == star else 1.0))


# --- la recette ------------------------------------------------------------------------------------------------------------------------

static func whole(i: String) -> String:
	## Un ingrédient que l'on peut montrer : « n'importe quel poisson » devient un bar.
	return "bar" if i == "@poisson" else i


static func cuts(i: String) -> bool:
	## Cela se coupe ; le reste (farine, œufs, miel…) se verse.
	return i == "@poisson" or i != "ble" and String(Db.items.get(i, {}).get("type", "")) in ["fruit", "legume", "plante", "plage", "poisson"]


static func steps(d: String) -> Array:
	## Les gestes d'un plat, d'après sa recette : [[« couper », quoi, combien de coups], [« verser », quoi, 1], [« melanger », « », 1]].
	var mat: Dictionary = Db.recettes.get(d, {}).get("mat", {})
	var l := mat.keys().filter(cuts)
	var out := []
	for i: String in l:
		out.append(["couper", whole(i), 3 if l.size() < 3 else 2])
	for i: String in mat:
		if not cuts(i):
			out.append(["verser", i, 1])
	out.append(["melanger", "", 1])
	return out


static func fire(d: String) -> String:
	## Ce qui va sur le feu : cocotte, poêle ou plat à four ; « » si cela se mange froid.
	return String(Db.recettes.get(d, {}).get("feu", ""))


# --- la cuisine ------------------------------------------------------------------------------------------------------------------------

func _mesh(n: String, parent: Node3D, tints := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh("cuisine_resto", n)
	mi.material_override = Modeles.objet(tints)
	parent.add_child(mi)
	return mi


func _kitchen() -> void:
	## Les postes sont dans la fiche de la pièce : [x, z, hauteur, angle, puis où l'on se tient].
	var K: Dictionary = room.plan.cuisine
	_board = Node3D.new()
	room.add_child(_board)
	for k: String in ["planche", "bol", "passe"]:
		var s: Array = K[k]
		var tr := Transform3D(Basis(Vector3.UP, deg_to_rad(s[3])), Vector3(s[0], s[2], s[1]))
		_spots[k] = {"tr": tr, "pieds": Vector2(Interieur.ORIGIN.x + float(s[4]), Interieur.ORIGIN.z + float(s[5])) if s.size() > 4 else Vector2.INF}
	_mesh("planche", _board).transform = _spots.planche.tr
	_knife = _mesh("couteau", _board)
	_bowl = _mesh("saladier", _board, {"teinte_a": Color("#8fd0e8")})
	_bowl.transform = _spots.bol.tr
	_inside = _mesh("contenu", _bowl)
	_inside.visible = false
	_spoon = _mesh("cuillere", _board)
	_spoon.scale = Vector3.ONE * 0.86
	for s: Array in K.feux:
		fires.append({"la": Vector2(Interieur.ORIGIN.x + float(s[4]), Interieur.ORIGIN.z + float(s[5])), "pot": Vector3(s[0], s[2], s[1]), "yaw": deg_to_rad(s[3]), "etat": "", "d": "", "t": 0.0, "n": null, "dans": null})
	_load = Node3D.new()
	main.player.add_child(_load)
	_mesh("saladier", _load, {"teinte_a": Color("#8fd0e8")}).scale = Vector3.ONE * 0.82
	_load_in = _mesh("contenu", _load)
	_load_in.position.y = 0.085
	_load_in.scale = Vector3.ONE * 0.78
	_load.visible = false
	_tidy_board()


func _exit_tree() -> void:
	super()
	for n: Node in [_board, _load].filter(func(x: Variant) -> bool: return is_instance_valid(x)):
		n.queue_free()
	for f: Dictionary in fires:
		if is_instance_valid(f.n):
			f.n.queue_free()
	if is_instance_valid(main) and main.player:
		main.player.avatar.position = Vector3.ZERO


func _tidy_board() -> void:
	## Le couteau couché près de la planche, la cuillère dans le saladier.
	var s: Transform3D = _spots.planche.tr
	_knife.transform = s * Transform3D(Basis(Vector3.UP, deg_to_rad(78.0)) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.20, 0.050, -0.06))
	_put_spoon(0.6)


func _put_spoon(a: float) -> void:
	var s: Transform3D = _spots.bol.tr
	_spoon.transform = s * Transform3D((Basis(Vector3.UP, PI * 0.5 + sin(a) * 0.35)).scaled(Vector3.ONE * 0.86), Vector3(cos(a) * 0.055, 0.030, sin(a) * 0.045 - 0.01))


# --- ce qu'il faut faire --------------------------------------------------------------------------------------------------------------

func _covered() -> Array:
	## Les plats déjà faits, ou en train de l'être.
	var l := tray + passe
	if not prep.is_empty():
		l.append(prep.d)
	if raw != "":
		l.append(raw)
	for f: Dictionary in fires:
		if f.etat in ["cuit", "pret"]:
			l.append(f.d)
	return l


func to_cook() -> Array:
	## Les commandes dont personne ne s'occupe encore, la plus ancienne d'abord.
	var have := _covered()
	var out := []
	for c: Dictionary in waiting():
		if c.plat in have:
			have.remove_at(have.find(c.plat))
		else:
			out.append(c.plat)
	return out


func next_order() -> String:
	var l := to_cook()
	if l.is_empty():
		return ""
	return wish if wish in l else String(l[0])


func state_of(c: Dictionary) -> String:
	## Où en est la commande de ce client : « », fait, feu, pret, plateau.
	var k := waiting().filter(func(o: Dictionary) -> bool: return o.plat == c.plat).map(func(o: Dictionary) -> String: return o.qui).find(c.qui)
	var l := []
	for d: String in tray:
		if d == c.plat:
			l.append("plateau")
	for d: String in passe:
		if d == c.plat:
			l.append("pret")
	for f: Dictionary in fires:
		if f.d == c.plat and f.etat == "pret":
			l.append("pret")
	for f: Dictionary in fires:
		if f.d == c.plat and f.etat == "cuit":
			l.append("feu")
	if raw == c.plat or not prep.is_empty() and prep.d == c.plat:
		l.append("fait")
	return l[k] if k >= 0 and k < l.size() else ""


func at_board() -> bool:
	var p := main.player.pos2()
	return minf(p.distance_to(_spots.planche.pieds), p.distance_to(_spots.bol.pieds)) < AU_PLAN


func step() -> Array:
	return prep.l[prep.k] if not prep.is_empty() and int(prep.k) < prep.l.size() else []


func button() -> Dictionary:
	## Ce que fait le gros bouton, ici et maintenant ; vide s'il n'y a rien à faire.
	if not running or raw != "" or not at_board():
		return {}
	var s := step()
	if s.is_empty():
		return {}
	match s[0]:
		"couper":
			return {"cap": "Couper", "tex": Style.icon("couteau"), "col": Style.CORAIL}
		"verser":
			return {"cap": "Ajouter", "tex": Db.icon(s[1]), "col": Style.MENTHE}
	return {"cap": "Mélanger", "tex": Style.icon("melanger"), "col": Style.SOLEIL}


func goal() -> Dictionary:
	## Où aller maintenant : {la: un endroit du monde, ic: un pictogramme}. Vide si l'on y est déjà, ou s'il n'y a rien à faire.
	for c: Dictionary in waiting():
		if c.plat in tray:
			return {"la": head(c) + Vector3(0, 0.3, 0), "ic": "cloche"}
	if raw != "":
		var best := {}
		for f: Dictionary in fires:
			if f.etat == "" and (best.is_empty() or main.player.pos2().distance_to(f.la) < main.player.pos2().distance_to(best.la)):
				best = f
		return {"la": Interieur.ORIGIN + best.pot + Vector3(0, 0.45, 0), "ic": "braise"} if not best.is_empty() else {}
	if tray.size() < room_on_tray():
		for f: Dictionary in fires:
			if f.etat == "pret":
				return {"la": Interieur.ORIGIN + f.pot + Vector3(0, 0.95, 0), "ic": "main"}
	if (not prep.is_empty() or next_order() != "") and not at_board():
		return {"la": Interieur.ORIGIN + (_spots.planche.tr as Transform3D).origin + Vector3(0, 0.55, 0), "ic": "couteau" if prep.is_empty() or step()[0] == "couper" else "melanger"}
	return {}


# --- à chaque image -------------------------------------------------------------------------------------------------------------------

func _work(delta: float) -> void:
	main.player.pace = VITE
	_hand -= delta
	_busy -= delta
	_simmer(delta)
	_gesture(delta)
	if _hand > 0.0:
		return
	if _serve() or _at_fires():
		return
	if at_board():
		if not passe.is_empty() and tray.size() < room_on_tray() and _wanted_from_passe():
			return
		if prep.is_empty() and raw == "":
			_begin(next_order())


func _begin(d: String) -> void:
	if d == "":
		return
	prep = {"d": d, "l": steps(d), "k": 0, "n": 0.0}
	if wish == d:
		wish = ""
	_tint = Color("#fff3d8")
	_inside.visible = false
	_lay_next()
	Son.play("poser", -9.0, 1.2)


func _lay_next() -> void:
	## L'ingrédient suivant arrive sur la planche.
	var s := step()
	if is_instance_valid(_item):
		_item.queue_free()
	_item = null
	if s.is_empty() or s[0] != "couper":
		return
	_item = Decoupe.make(s[1], s[2])
	_board.add_child(_item)
	_item.transform = (_spots.planche.tr as Transform3D) * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.036, 0.02))
	_item.scale = Vector3.ONE * 0.2
	_item.create_tween().tween_property(_item, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func press() -> void:
	## Le gros bouton.
	var s := step()
	if button().is_empty() or _hand > 0.0:
		return
	main.player.stop_path()
	_busy = GESTE
	match s[0]:
		"couper":
			if is_instance_valid(_item):
				_chop = 0.0
				Son.play("hachoir", -5.0, randf_range(0.95, 1.08))
				Settings.vibrate(12)
				var over_ := _item.cut()
				main.fx.burst("feuille" if Decoupe.hue(s[1]).g > Decoupe.hue(s[1]).r else "etincelle", _item.global_position + Vector3(0, 0.06, 0), 2)
				prep.n = float(_item.n) / _item.strokes
				if over_:
					_hand = 0.24
					_drop(s[1])
		"verser":
			_hand = 0.26
			var mi := Modeles.show(s[1])
			var b := mi.mesh.get_aabb().size
			room.add_child(mi)
			mi.scale = Vector3.ONE * (0.15 / maxf(maxf(b.x, b.y), maxf(b.z, 0.01)))
			var from := main.player.global_transform * Vector3(0.0, 0.62, 0.20)
			var to := Interieur.ORIGIN + (_spots.bol.tr as Transform3D).origin + Vector3(0, 0.09, 0)
			var k0 := mi.scale
			var tw := mi.create_tween()
			tw.tween_method(func(k: float) -> void:
				mi.global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.20, 0)
				mi.rotation = Vector3(k * 2.6, k * 1.4, 0)
				mi.scale = k0 * lerpf(1.0, 0.5, maxf(0.0, k - 0.7) / 0.3), 0.0, 1.0, 0.34)
			tw.tween_callback(func() -> void:
				main.fx.burst("neige" if s[1] in ["farine", "sucre", "ble"] else "etincelle", to, 5)
				Son.play("plouf", -12.0, 1.5)
				mi.queue_free())
			_mixed(s[1])
			_done_step()
		"melanger":
			_stir(0.16)


func hold(on: bool) -> void:
	## Le doigt est-il posé sur le gros bouton ? Cela suffit pour mélanger.
	_holding = on and not step().is_empty() and step()[0] == "melanger" and _hand <= 0.0 and at_board()


func let_go() -> void:
	## On s'en va en plein geste : les mains lâchent tout.
	_holding = false
	_busy = 0.0


func _drop(i: String) -> void:
	## Coupé : les morceaux sautent dans le saladier.
	var it := _item
	_item = null
	it.jump_to(Interieur.ORIGIN + (_spots.bol.tr as Transform3D).origin + Vector3(0, 0.07, 0))
	Son.play("prendre", -9.0, 1.25)
	_mixed(i)
	_done_step()


func _mixed(i: String) -> void:
	## Le saladier se remplit, et prend la couleur de ce que l'on y met.
	var parts: int = prep.l.size()
	_tint = _tint.lerp(Decoupe.hue(i), 0.62 if not _inside.visible else 0.40)
	_inside.visible = true
	var k := clampf(float(prep.k + 1) / parts, 0.3, 1.0)
	_inside.position.y = lerpf(0.030, 0.094, k)
	_inside.scale = Vector3.ONE * lerpf(0.60, 1.02, k)
	(_inside.material_override as ShaderMaterial).set_shader_parameter("teinte_a", _tint)


func _done_step() -> void:
	prep.k = int(prep.k) + 1
	prep.n = 0.0
	_lay_next()


func _stir(part: float) -> void:
	## Mélanger : on garde le doigt dessus, ou l'on tape ; les deux marchent.
	_busy = GESTE
	var was := float(prep.n)
	prep.n = was + part
	_swirl += part * 11.0
	if floorf(was * 5.0) != floorf(float(prep.n) * 5.0):
		Son.play("bulle", -13.0, randf_range(1.2, 1.5))
	if float(prep.n) < 1.0:
		return
	_holding = false
	var d: String = prep.d
	prep = {}
	_inside.visible = false
	_hand = 0.2
	Son.play("carillon", -12.0, 1.5)
	_cares.get_or_add(d, []).append(1.0)
	if fire(d) == "":
		said.emit("C'est prêt !", Interieur.ORIGIN + (_spots.bol.tr as Transform3D).origin + Vector3(0, 0.35, 0), Color("#a8f0d6"))
		main.fx.burst("etincelle", Interieur.ORIGIN + (_spots.bol.tr as Transform3D).origin + Vector3(0, 0.2, 0), 8)
		if tray.size() < room_on_tray():
			_take(d)
		else:
			passe.append(d)
			_show_passe()
	else:
		raw = d
		(_load_in.material_override as ShaderMaterial).set_shader_parameter("teinte_a", _tint)


func _wanted_from_passe() -> bool:
	## Un plat posé là que quelqu'un attend : on le reprend.
	var have := tray.duplicate()
	for c: Dictionary in waiting():
		if c.plat in have:
			have.remove_at(have.find(c.plat))
		elif c.plat in passe:
			passe.remove_at(passe.find(c.plat))
			_show_passe()
			_take(c.plat)
			return true
	return false


func _fill() -> void:
	pass                                 ## ici, rien n'attend au bar : on le cuisine


func _show_passe() -> void:
	for m in _posed:
		m.queue_free()
	_posed.clear()
	for k in passe.size():
		var mi := _plate(passe[k], 0.17)
		_board.add_child(mi)
		mi.position = (_spots.passe.tr as Transform3D) * Vector3(-0.10 + 0.19 * (k % 2), -mi.mesh.get_aabb().position.y * mi.scale.y, 0.10 - 0.20 * (k / 2))
		_posed.append(mi)


# --- le feu ----------------------------------------------------------------------------------------------------------------------------

func _at_fires() -> bool:
	var p := main.player.pos2()
	var near := fires.filter(func(f: Dictionary) -> bool: return p.distance_to(f.la) < AU_FEU + (0.25 if raw != "" else 0.0))
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return p.distance_to(a.la) < p.distance_to(b.la))
	for f: Dictionary in near:
		if raw != "" and f.etat == "":
			_set_on(f)
			return true
		if raw == "" and f.etat == "pret" and tray.size() < room_on_tray():
			_take_off(f)
			return true
		if raw == "" and f.etat == "brule":
			_scrape(f)
			return true
	return false


func _set_on(f: Dictionary) -> void:
	f.d = raw
	raw = ""
	f.etat = "cuit"
	f.t = 0.0
	_hand = 0.35
	var kind := fire(f.d)
	var n := Node3D.new()
	room.add_child(n)
	n.position = f.pot
	n.rotation.y = f.yaw
	_mesh(kind, n)
	var s := _mesh("contenu", n, {"teinte_a": _tint})
	s.position.y = {"cocotte": 0.128, "poele": 0.014, "plat_four": 0.046}[kind]
	s.scale = {"cocotte": Vector3(0.98, 1.0, 0.98), "poele": Vector3(0.92, 1.0, 0.92), "plat_four": Vector3(1.06, 1.0, 0.76)}[kind]
	n.scale = Vector3.ONE * 0.3
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	f.n = n
	f.dans = s
	main.player.face_toward(Interieur.ORIGIN + f.pot)
	Son.play("plouf", -8.0, 1.25)
	Settings.vibrate(14)


func _take_off(f: Dictionary) -> void:
	var d: String = f.d
	var gold: bool = float(f.t) <= DORE
	var l: Array = _cares.get_or_add(d, [1.0])
	if not l.is_empty():
		l[-1] = 1.0 if gold else 0.86
	_clear_fire(f)
	_take(d)
	main.player.face_toward(Interieur.ORIGIN + f.pot)
	said.emit("Parfait !" if gold else "Bien cuit", Interieur.ORIGIN + f.pot + Vector3(0, 0.5, 0), Color("#a8f0d6") if gold else Color("#ffe08a"))


func _scrape(f: Dictionary) -> void:
	_cares.get_or_add(f.d, []).pop_back()
	_clear_fire(f)
	_hand = 0.4
	Son.play("ui_fermer", -8.0)
	main.fx.burst("poussiere", Interieur.ORIGIN + f.pot + Vector3(0, 0.2, 0), 5)
	said.emit("On recommence", Interieur.ORIGIN + f.pot + Vector3(0, 0.5, 0), Color("#d9d3ff"))


func _clear_fire(f: Dictionary) -> void:
	if is_instance_valid(f.n):
		f.n.queue_free()
	f.n = null
	f.dans = null
	f.etat = ""
	f.d = ""
	f.t = 0.0


func _simmer(delta: float) -> void:
	for f: Dictionary in fires:
		if f.etat == "":
			continue
		f.t = float(f.t) + delta
		var at: Vector3 = Interieur.ORIGIN + f.pot + Vector3(0, 0.20, 0)
		match f.etat:
			"cuit":
				if randf() < delta * 3.5:
					main.fx.burst("coton", at, 1)
				if is_instance_valid(f.dans):
					(f.dans as Node3D).rotation.y += delta * 0.9
				if float(f.t) >= CUIT:
					f.etat = "pret"
					f.t = 0.0
					Son.play("carillon", -6.0, 1.25)
					main.fx.burst("etincelle", at + Vector3(0, 0.1, 0), 8)
					said.emit("C'est prêt !", at + Vector3(0, 0.35, 0), Color("#a8f0d6"))
			"pret":
				if float(f.t) >= BRULE:
					f.etat = "brule"
					burnt += 1
					(f.dans.material_override as ShaderMaterial).set_shader_parameter("teinte_a", Color("#2e2a32"))
					Son.play("chute", -7.0, 0.7)
					said.emit("Oh non, c'est brûlé !", at + Vector3(0, 0.35, 0), Color("#ffb0a0"))
			"brule":
				if randf() < delta * 5.0:
					main.fx.burst("poussiere", at, 1)


func _care(d: String) -> float:
	var l: Array = _cares.get(d, [])
	return float(l.pop_front()) if not l.is_empty() else 1.0


# --- les mains au travail ---------------------------------------------------------------------------------------------------------------

func still() -> bool:
	## Les mains travaillent : les pieds ne bougent pas, sauf si l'on pousse franchement le manche.
	return _busy > 0.0 or _holding


func _gesture(delta: float) -> void:
	var pl := main.player
	var s := step()
	if _holding and (s.is_empty() or s[0] != "melanger" or not at_board()):
		_holding = false
	if _holding:
		_stir(delta / TOURNE)
		s = step()
	_chop = minf(1.0, _chop + delta / 0.20)
	var on := still() and not s.is_empty() and at_board()
	_lean = move_toward(_lean, 0.19 if on else 0.0, delta * 1.6)
	pl.avatar.position = Vector3(0, 0, _lean)
	if not on:
		if s.is_empty() or s[0] != "couper" or not at_board():
			_tidy_board()
		return
	var where: Dictionary = _spots.planche if s[0] == "couper" else _spots.bol
	pl.place(pl.pos2().lerp(where.pieds, 1.0 - exp(-delta * 16.0)))
	var tr: Transform3D = where.tr
	pl.face_toward(Interieur.ORIGIN + tr.origin)
	pl.rotation.y = lerp_angle(pl.rotation.y, atan2(pl.dir.x, pl.dir.y), 1.0 - exp(-delta * 16.0))
	var world := Transform3D(Basis.IDENTITY, Interieur.ORIGIN) * tr
	match s[0]:
		"couper":
			var x := -_item.blade() if is_instance_valid(_item) else 0.0
			var up := 0.105 * (1.0 - sin(clampf(_chop * 1.15, 0.0, 1.0) * PI))
			_knife.transform = tr * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, -up * 1.6), Vector3(x, 0.040 + up, -0.095))
			_mains.hold(world * Vector3(-x * 0.2 + 0.085, 0.10, -0.06), world * Vector3(x, 0.085 + up, -0.150))
		"verser":
			_mains.hold(world * Vector3(0.05, 0.19, -0.14), world * Vector3(-0.05, 0.19, -0.14))
		"melanger":
			_put_spoon(_swirl)
			if _inside.visible:
				_inside.rotation.y = -_swirl * 0.6
			_mains.hold(world * Vector3(0.150, 0.12, -0.10), (Transform3D(Basis.IDENTITY, Interieur.ORIGIN) * _spoon.transform) * Vector3(0.082, 0.225, 0))


func _at_work() -> bool:
	return running and still() and not step().is_empty() and at_board()


func _carry(delta: float) -> void:
	## Le plateau, ou le saladier que l'on porte au feu ; pendant un geste de cuisine, les mains sont prises (voir _gesture).
	_load.visible = raw != "" and not _at_work()
	if _at_work():
		_dish.visible = false
		return
	if raw == "":
		super(delta)
		return
	_dish.visible = false
	_load.position = Vector3(0, 0.44 + sin(Time.get_ticks_msec() * 0.012) * 0.006 * clampf(main.player.speed, 0.0, 1.0), 0.245)
	var f := main.player.global_transform
	_mains.hold(f * Vector3(0.125, _load.position.y + 0.05, 0.165), f * Vector3(-0.125, _load.position.y + 0.05, 0.165))


func lines() -> Array:
	var l := super()
	if burnt > 0:
		l.append(["braise", "%d plat%s brûlé%s" % [burnt, "s" if burnt > 1 else "", "s" if burnt > 1 else ""]])
	return l
