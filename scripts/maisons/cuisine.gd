class_name CuisineEnFolie
extends JeuMaison
## La Cuisine en Folie : deux équipes, deux marmites chacune, et des clients qui ont faim. On prend, on coupe, on jette dans la marmite, ça
## mijote, on sert. Trop tard, et c'est brûlé. Chaque marmite a sa commande, affichée au-dessus. Un seul gros bouton : il dit ce qu'il va faire.
## Chaque téléphone joue les mêmes règles ; celui qui mène redit l'état des marmites deux fois par seconde.

const TEMPS := 150.0
const PRES := 1.25
const COUPE := 1.2                   ## secondes sur la planche
const MIJOTE := 3.5
const BRULE := 13.0                  ## et après ce temps-là, c'est trop tard
const COULS := {"tomate": Color("#e8503f"), "carotte": Color("#ff9a3d"), "champignon": Color("#d9b48a"), "fromage": Color("#ffd35c"), "poisson": Color("#6fb6de")}
const RECETTES := [
	["Soupe de tomates", ["tomate", "tomate"], Color("#e8664f")],
	["Velouté de champignons", ["champignon", "champignon"], Color("#d9b48a")],
	["Purée de carottes", ["carotte", "carotte"], Color("#ffa04a")],
	["Fondue", ["fromage", "fromage"], Color("#ffd866")],
	["Gratin de poisson", ["poisson", "fromage"], Color("#f2c07a")],
	["Poêlée du jardin", ["tomate", "carotte", "champignon"], Color("#e88a4f")],
	["Soupe du port", ["poisson", "tomate", "carotte"], Color("#f08a5e")],
	["Pizza de la mer", ["tomate", "fromage", "poisson"], Color("#f0a05a")],
]
const EQUIPES_ := [["Les Rouges", Color("#e8664f")], ["Les Bleus", Color("#4f8fe0")]]
const VITE := [2.8, 3.4, 3.9]        ## les habitants d'en face, selon la difficulté
const LENT := [0.7, 0.35, 0.1]      ## et le temps qu'ils mettent à se décider

var sides := {}
var side := 0
var hands := {}                      ## clé -> « », tomate, tomate*, plat:3, charbon
var score := [0, 0]
var menu: Array = []                 ## la suite des commandes, la même pour les deux équipes
var pots: Array = []                 ## {eq, r (rang dans le menu), dans: [], t, etat, n, soupe}
var served := {}                     ## clé -> plats servis
var _next := [0, 0]
var _held := {}                      ## clé -> ce que l'on voit dans ses mains
var _cut := 0.0                      ## je coupe depuis ce temps-là
var _plans := {}                     ## habitant -> ce qu'il va faire
var _said := 0.0
var _pics := {}


func _prepare(d: Dictionary) -> void:
	full = maxi(4, crew.size() + crew.size() % 2)
	limit = 3600.0
	word_y = 200.0
	unit = "plat"
	add_pad("Glisse pour te déplacer")
	pad.add_key("main", "main", Style.CORAIL, 98, Vector2(144, 146), "")
	pad.hit.connect(func(_id: String) -> void: _press())
	# à deux ou trois amis, on est ensemble ; à partir de quatre, on se partage
	var n := [0, 0]
	for k in crew.size():
		var s := 0 if crew.size() <= 3 else k % 2
		sides[str(crew[k])] = s
		n[s] += 1
	full = maxi(full, maxi(n[0], n[1]) * 2 if crew.size() > 1 else 4)
	for k in maxi(0, full - crew.size()):
		var s := 0 if n[0] < n[1] else (1 if n[1] < n[0] else k % 2)
		sides["b%d" % k] = s
		n[s] += 1
	side = sides[my_key()]
	_fill(d, func(k: int) -> Vector2: return _spot(_key_of(k)))
	for key: String in keys():
		hands[key] = ""
		served[key] = 0
		var b := body(key)
		if b:
			var x := ring(EQUIPES_[sides[key]][1], 0.46)
			b.add_child(x)
			marks.append(x)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.get("gr", 0)) + 11
	var last := -1
	for k in 60:
		# les premières commandes sont courtes ; jamais deux fois la même de suite
		var r := rng.randi_range(0, 4 if k < 3 else RECETTES.size() - 1)
		if r == last:
			r = (r + 1) % RECETTES.size()
		last = r
		menu.append(r)
	for f: Array in place.info.feux:
		pots.append({"eq": int(f[4]), "r": 0, "dans": [], "t": 0.0, "etat": "vide", "la": Vector2(f[0], f[1]), "n": put("marmite", Vector3(f[2], 0.93, f[3])), "soupe": put("soupe", Vector3(f[2], 1.26, f[3]), 0.0, {}, false)})
	for p: Dictionary in pots:
		_order_for(p)
	place.joy = 0.3


func _key_of(k: int) -> String:
	return str(crew[k]) if k < crew.size() else "b%d" % (k - crew.size())


func tint(key: String) -> Color:
	return EQUIPES_[int(sides.get(key, 0))][1]


func _spot(key: String) -> Vector2:
	var s: int = sides[key]
	var k := sides.keys().filter(func(o: String) -> bool: return sides[o] == s).find(key)
	return Vector2((3.2 + 1.35 * k) * (-1 if s == 0 else 1), 0.4)


func start_at() -> Array:
	return [place.to_world(_spot(my_key())), Vector2(0, -1)]


func may_go_on() -> bool:
	return true


func may_move() -> bool:
	return _cut <= 0.0


func drive() -> Vector2:
	if robot.is_valid():
		return robot.call("manche") if running and not held and may_move() else Vector2.ZERO
	return super()


func _order_for(p: Dictionary) -> void:
	## La commande suivante, pour cette marmite.
	p.r = _next[p.eq]
	_next[p.eq] += 1
	p.dans = []
	p.t = 0.0
	p.etat = "vide"
	_pot_look(p)


func recipe(p: Dictionary) -> Array:
	return RECETTES[menu[int(p.r) % menu.size()]]


func missing(p: Dictionary) -> Array:
	## Ce qu'il manque encore dans cette marmite.
	if p.etat != "vide":
		return []
	var l: Array = recipe(p)[1].duplicate()
	for i: String in p.dans:
		l.erase(i)
	return l


func _pot_look(p: Dictionary) -> void:
	var s: MeshInstance3D = p.soupe
	s.visible = not p.dans.is_empty()
	s.position.y = 1.16 + 0.05 * minf(3.0, p.dans.size())
	var c: Color = Color("#2e2a32") if p.etat == "brule" else recipe(p)[2]
	(s.material_override as ShaderMaterial).set_shader_parameter("teinte_a", c)


# --- les postes ------------------------------------------------------------------------------------------------------------------------------------

func _stations(s: int) -> Array:
	## [genre, rang, où se mettre] pour une équipe.
	var i := place.info
	var out := []
	for k in i.caisses.size():
		if int(i.caisses[k][3]) == s:
			out.append(["caisse", k, Vector2(i.caisses[k][0], i.caisses[k][1])])
	for k in i.planches.size():
		if int(i.planches[k][4]) == s:
			out.append(["planche", k, Vector2(i.planches[k][0], i.planches[k][1])])
	for k in pots.size():
		if pots[k].eq == s:
			out.append(["feu", k, pots[k].la])
	out.append(["passe", s, Vector2(i.passe[s][0], i.passe[s][1])])
	out.append(["poubelle", s, Vector2(i.poubelles[s][0], i.poubelles[s][1])])
	return out


func can(key: String, kind: String, k: int) -> String:
	## Ce que ce joueur peut faire à ce poste, avec ce qu'il a dans les mains : « » s'il n'y a rien à faire.
	var h: String = hands.get(key, "")
	match kind:
		"caisse":
			return "prend" if h == "" else ""
		"planche":
			return "coupe" if COULS.has(h) else ""
		"feu":
			var p: Dictionary = pots[k]
			if h.ends_with("*") and h.trim_suffix("*") in missing(p):
				return "met"
			if h == "" and p.etat == "pret":
				return "sert"
			if h == "" and p.etat == "brule":
				return "vide"
		"passe":
			return "livre" if h.begins_with("plat:") else ""
		"poubelle":
			return "jette" if h != "" else ""
	return ""


func _near(key: String, p: Vector2, slack := 0.0) -> Array:
	## Le poste le plus proche où il y a quelque chose à faire : [geste, rang, place].
	var best := []
	var bd := PRES + slack
	for s: Array in _stations(sides[key]):
		var d := p.distance_to(s[2])
		if d < bd:
			var a := can(key, s[0], s[1])
			if a != "":
				bd = d
				best = [a, s[1], s[2]]
	return best


func _press() -> void:
	if not running or held or _cut > 0.0:
		return
	var n := _near(my_key(), me_at())
	if n.is_empty():
		return
	if n[0] == "coupe":
		_cut = 0.001
		main.player.stop_path()
		main.player.dir = Vector2(0, -1)
		main.player.avatar.play_action("craft" if main.player.avatar.has_anim("craft") else "pickup", 0.1, 1.0)
		Son.play("hachoir", -5.0)
		return
	act({"a": n[0], "i": n[1]})
	Settings.vibrate(14)


func _did(key: String, d: Dictionary) -> void:
	## La même règle partout : le geste n'est fait que s'il est possible, et si le joueur est bien devant le poste.
	var a := Protocole.text(d.get("a"), 8)
	var i := Protocole.num(d.get("i"), 0, 15)
	var kind: String = {"prend": "caisse", "coupe": "planche", "met": "feu", "sert": "feu", "vide": "feu", "livre": "passe", "jette": "poubelle"}.get(a, "")
	if kind == "" or not hands.has(key):
		return
	var here := _stations(sides[key]).filter(func(s: Array) -> bool: return s[0] == kind and s[1] == i)
	if here.is_empty() or can(key, kind, i) != a or key != my_key() and not key.begins_with("b") and at_of(key).distance_to(here[0][2]) > PRES + 1.3:
		return
	var h: String = hands[key]
	var loud := -4.0 if key == my_key() else -16.0
	match a:
		"prend":
			hands[key] = String(place.info.caisses[i][2])
			Son.play("cueillir", loud, 1.1)
		"coupe":
			hands[key] = h + "*"
			Son.play("prendre", loud - 3.0, 1.3)
		"met":
			var p: Dictionary = pots[i]
			p.dans.append(h.trim_suffix("*"))
			hands[key] = ""
			Son.play("plouf", loud - 4.0, 1.4)
			burst("eau", Vector3(p.soupe.position.x, 1.5, p.soupe.position.z), 5)
			if missing(p).is_empty():
				p.etat = "cuit"
				p.t = 0.0
				Son.play("bulle", loud)
			_pot_look(p)
		"sert":
			hands[key] = "plat:%d" % (int(pots[i].r) % menu.size())
			Son.play("prendre", loud)
			_order_for(pots[i])
		"vide":
			hands[key] = "charbon"
			_order_for(pots[i])
		"livre":
			var r: Array = RECETTES[menu[clampi(int(h.get_slice(":", 1)), 0, menu.size() - 1)]]
			hands[key] = ""
			score[sides[key]] += 1
			served[key] = int(served[key]) + 1
			points[key] = int(points.get(key, 0)) + 1
			_fresh[key] = _clock
			place.joy = 1.0
			Son.play("sonnette", loud + 1.0)
			burst("coeur", Vector3(0, 1.9, -4.2), 6)
			if sides[key] == side:
				say("%s, servi !" % r[0], 1.6, Color("#ffe08a"))
		"jette":
			hands[key] = ""
			Son.play("chute", loud - 6.0, 1.4)
	_show_hand(key)


func _show_hand(key: String) -> void:
	## Ce que chacun porte, devant lui.
	var old: Array = _held.get(key, [])
	for n: Node3D in old:
		marks.erase(n)
		n.queue_free()
	_held[key] = []
	var h: String = hands[key]
	if h == "":
		return
	var l: Array = []
	if h.begins_with("plat:"):
		var r: Array = RECETTES[menu[clampi(int(h.get_slice(":", 1)), 0, menu.size() - 1)]]
		l.append(put("assiette", Vector3.ZERO))
		var s := put("soupe", Vector3.ZERO, 0.0, {"teinte_a": r[2]}, false)
		s.scale = Vector3(0.48, 0.9, 0.48)
		l.append(s)
	else:
		l.append(put("coupe_" + h.trim_suffix("*") if h.ends_with("*") else h, Vector3.ZERO))
	_held[key] = l


# --- chaque image ------------------------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	_my_button(delta)
	for p: Dictionary in pots:
		_simmer(p, delta)
	if boss:
		for k in pals.size():
			_cook("b%d" % k, delta)
		_apart(delta)
		if _spread(delta):
			_said -= 0.17
			if _said <= 0.0:
				_said = 0.5
				recess.tell({"e": "cuisine", "s": score, "p": pots.map(func(p: Dictionary) -> Array: return [p.r, p.dans, p.etat, snappedf(p.t, 0.1)]), "n": _next, "h": hands, "v": served})
		if step_ != "fini" and t >= TEMPS:
			order("fini", {"s": score, "v": served})
	for c in pals:
		if boss:
			c.step(delta)
		else:
			c.follow(c.job.get("p", c.at), delta)
	for key: String in _held:
		var b := body(key)
		if b == null:
			continue
		var f := Vector2(sin(b.rotation.y), cos(b.rotation.y))
		for n: Node3D in _held[key]:
			n.global_position = b.global_position + Vector3(f.x * 0.36, 0.62 if n.scale.x > 0.9 else 0.66, f.y * 0.36)
			n.rotation.y = b.rotation.y


func _my_button(delta: float) -> void:
	var k: Dictionary = pad.keys.main
	if _cut > 0.0:
		_cut += delta
		k.gauge = clampf(_cut / COUPE, 0.02, 0.98)
		k.on = true
		if fmod(_cut, 0.75) < delta:
			Son.play("hachoir", -5.0, randf_range(0.95, 1.05))
		if _cut >= COUPE:
			_cut = 0.0
			k.gauge = 1.0
			var n := _near(my_key(), me_at(), 0.5)
			if not n.is_empty() and n[0] == "coupe":
				act({"a": "coupe", "i": n[1]})
		return
	var n := _near(my_key(), me_at())
	k.on = not n.is_empty()
	k.gauge = 1.0
	var a: String = n[0] if k.on else ""
	k.cap = {"": "", "prend": "Prendre", "coupe": "Couper", "met": "Dans la marmite", "sert": "Prendre le plat", "vide": "Vider", "livre": "Servir !", "jette": "Jeter"}[a]
	k.tex = Style.icon({"": "main", "prend": "main", "coupe": "ciseaux", "met": "pot", "sert": "toque", "vide": "fermer", "livre": "cloche", "jette": "fermer"}[a]) if a != "prend" else _ingredient_icon(place.info.caisses[n[1]][2])
	k.col = {"livre": Style.SOLEIL, "sert": Style.SOLEIL, "jette": Color("#8a84a6"), "vide": Color("#8a84a6"), "met": Style.MENTHE}.get(a, Style.CORAIL)
	if robot.is_valid() and bool(robot.call("main")):
		_press()


func _ingredient_icon(i: String) -> Texture2D:
	## Gardée sous la main : rechargée à chaque image, elle resterait blanche.
	if not _pics.has(i):
		_pics[i] = load("res://assets/icons/cuisine/%s.png" % i)
	return _pics[i]


func _simmer(p: Dictionary, delta: float) -> void:
	match p.etat:
		"cuit":
			p.t = float(p.t) + delta
			if randf() < delta * 5.0:
				burst("coton", Vector3(p.soupe.position.x, 1.5, p.soupe.position.z), 1)
			if float(p.t) >= MIJOTE:
				p.etat = "pret"
				p.t = 0.0
				Son.play("carillon", -8.0 if p.eq == side else -20.0, 1.3)
				burst("etincelle", Vector3(p.soupe.position.x, 1.6, p.soupe.position.z), 9)
				if p.eq == side:
					say("C'est prêt !", 1.1, Color("#ffe08a"))
		"pret":
			p.t = float(p.t) + delta
			if float(p.t) >= BRULE:
				p.etat = "brule"
				p.t = 0.0
				_pot_look(p)
				Son.play("chute", -6.0 if p.eq == side else -20.0, 0.7)
				if p.eq == side:
					say("Oh non, c'est brûlé !", 1.5, Color("#c9d2ff"))
		"brule":
			if randf() < delta * 4.0:
				burst("poussiere", Vector3(p.soupe.position.x, 1.5, p.soupe.position.z), 2)


func _more(_from: int, chief: bool, d: Dictionary) -> void:
	if not chief or boss:
		return
	match Protocole.text(d.get("e"), 12):
		"habitant":
			var key := Protocole.text(d.get("b"), 4)
			if bot(key):
				_did(key, d)
		"cuisine":
			_catch_up(d)


func _catch_up(d: Dictionary) -> void:
	## L'état des marmites et des mains, chez celui qui mène : le nôtre s'y range s'il s'en est écarté.
	var s := Protocole.list(d.get("s"), 2)
	if s.size() == 2:
		score = [Protocole.num(s[0], 0, 999), Protocole.num(s[1], 0, 999)]
	var n := Protocole.list(d.get("n"), 2)
	if n.size() == 2:
		_next = [Protocole.num(n[0], 0, 9999), Protocole.num(n[1], 0, 9999)]
	var l := Protocole.list(d.get("p"), pots.size())
	for k in l.size():
		var v := Protocole.list(l[k], 4)
		if v.size() != 4:
			continue
		var p: Dictionary = pots[k]
		var into := Protocole.list(v[1], 3).filter(func(x: Variant) -> bool: return x is String and COULS.has(x))
		var state := Protocole.text(v[2], 6)
		if int(p.r) != Protocole.num(v[0], 0, 9999) or p.dans != into or p.etat != state:
			p.r = Protocole.num(v[0], 0, 9999)
			p.dans = into
			p.etat = state if state in ["vide", "cuit", "pret", "brule"] else "vide"
			p.t = Protocole.real(v[3], 0.0, 99.0)
			_pot_look(p)
	var h := Protocole.dict(d.get("h"))
	for key: String in hands:
		if key != my_key() and h.has(key):
			var w := Protocole.text(h[key], 14)
			if w != hands[key] and (w in ["", "charbon"] or COULS.has(w.trim_suffix("*")) or w.begins_with("plat:")):
				hands[key] = w
				_show_hand(key)
	var g := Protocole.dict(d.get("v"))
	for key: String in served:
		if g.has(key):
			served[key] = Protocole.num(g[key], 0, 999)
			points[key] = served[key]


func hear_points(_v: Variant) -> void:
	pass                                 # les plats servis arrivent avec l'état de la cuisine


# --- les habitants -----------------------------------------------------------------------------------------------------------------------------------

func _wants(s: int) -> Array:
	## Ce que l'équipe doit encore aller chercher, sans compter ce que quelqu'un apporte déjà.
	var l := []
	for p: Dictionary in pots:
		if p.eq == s:
			l.append_array(missing(p))
	for key: String in hands:
		if sides[key] == s:
			l.erase(String(hands[key]).trim_suffix("*"))
	for key: String in _plans:
		if sides[key] == s and hands[key] == "" and _plans[key].has("quoi"):
			l.erase(_plans[key].quoi)
	return l


func _cook(key: String, delta: float) -> void:
	var c := bot(key)
	var s: int = sides[key]
	var foe := s != side or crew.size() > 3
	c.pace = VITE[rank] if foe else 3.4
	var j: Dictionary = _plans.get_or_add(key, {"wait": randf_range(0.3, 1.4)})
	j.wait = float(j.wait) - delta
	if float(j.wait) > 0.0:
		return
	if j.has("faire"):
		# arrivé devant le poste : il fait son geste
		if not c.arrived():
			return
		var goal: Vector2 = j.ou
		if place.to_room(c.at).distance_to(goal) > PRES:
			_plans[key] = {"wait": 0.2}
			return
		if j.faire == "coupe" and not j.has("fait"):
			j["fait"] = true
			j.wait = COUPE * (1.25 if not foe else [1.7, 1.25, 1.0][rank])
			c.face = Vector2(0, -1)
			c.rig.play_action("craft" if c.rig.has_anim("craft") else "pickup", 0.1, 1.0)
			return
		c.face = (goal + Vector2(0, -1) - place.to_room(c.at)).normalized()
		var d := {"a": j.faire, "i": j.i}
		if not alone():
			recess.tell({"e": "habitant", "b": key}.merged(d))
		_did(key, d)
		_plans[key] = {"wait": randf_range(0.1, 0.35) + (float(LENT[rank]) * randf() if foe else 0.35 * randf())}
		return
	# que faire maintenant ?
	var best := []
	var bd := 1e9
	var want := _wants(s)
	for q: Array in _stations(s):
		var a := can(key, q[0], q[1])
		if a == "" or a == "jette" and hands[key] != "charbon" and not (String(hands[key]).ends_with("*") and _useless(key)):
			continue
		if a == "prend" and place.info.caisses[q[1]][2] not in want:
			continue
		if a in ["sert", "vide"] and _plans.keys().any(func(o: String) -> bool: return o != key and sides[o] == s and _plans[o].get("faire", "") in ["sert", "vide"] and _plans[o].get("i", -1) == q[1]):
			continue
		var cost: float = place.to_room(c.at).distance_to(q[2]) - (6.0 if a in ["sert", "livre"] else 0.0) + (3.0 if a == "vide" else 0.0)
		if cost < bd:
			bd = cost
			best = [a, q[1], q[2]]
	if best.is_empty():
		if COULS.has(hands[key]):
			return
		j.wait = 0.6
		if c.arrived() and randf() < 0.3:
			c.go(place.to_world(Vector2((3.0 + randf() * 3.0) * (-1 if s == 0 else 1), randf_range(-0.6, 0.9))))
		return
	var plan := {"wait": 0.0, "faire": best[0], "i": best[1], "ou": best[2]}
	if best[0] == "prend":
		plan["quoi"] = place.info.caisses[best[1]][2]
	_plans[key] = plan
	c.go(place.to_world(best[2] + Vector2(randf_range(-0.25, 0.25), randf_range(-0.05, 0.2))))


func _useless(key: String) -> bool:
	## Ce qu'il a coupé ne sert plus à personne.
	var h := String(hands[key]).trim_suffix("*")
	return not pots.any(func(p: Dictionary) -> bool: return p.eq == sides[key] and h in missing(p))


# --- la fin ------------------------------------------------------------------------------------------------------------------------------------------------

func _begin_step(n: String, d: Dictionary) -> void:
	if n == "fini":
		if not boss:
			_catch_up(d)
		over()


func cheers(c: Copain, _res: Dictionary) -> bool:
	var s: int = sides.get("b%d" % pals.find(c), 0)
	return score[s] >= score[1 - s]


func result() -> Dictionary:
	var us: int = score[side]
	var them: int = score[1 - side]
	var won := us > them
	var tie := us == them
	var pts := float(PAIE[rank]) * (1.0 if won else (0.7 if tie else 0.45)) + minf(10.0, us) * 0.4 + minf(10.0, int(served[my_key()])) * 0.5
	var l := [["toque", "%s : %d plat%s. %s : %d plat%s" % [EQUIPES_[side][0], us, "s" if us > 1 else "", EQUIPES_[1 - side][0], them, "s" if them > 1 else ""]], ["cloche", "Servis par toi : %d" % int(served[my_key()])]]
	if not alone():
		pts *= 1.3
		l.append(["amis", "Avec de vrais joueurs : un tiers de points en plus"])
	return {"etoiles": 3 if won else (2 if tie or us >= 3 else 1), "part": 1.0, "mot": "Votre cuisine gagne !" if won else ("Égalité, et tout le monde a bien mangé" if tie else "Les autres ont servi plus vite"), "lignes": l, "gagne": won, "points": roundi(pts)}


func left_by(id: int) -> void:
	var key := str(id)
	for n: Node3D in _held.get(key, []):
		n.queue_free()
		marks.erase(n)
	_held.erase(key)
	super(id)
	sides.erase(key)
	hands.erase(key)
	served.erase(key)


# --- le regard et l'affichage ------------------------------------------------------------------------------------------------------------------------------

func camera(delta: float) -> Array:
	var x := -4.9 if side == 0 else 4.9
	var q := me_at()
	return glide(Vector3(x + (q.x - x) * 0.12, 7.6, 5.0), Vector3(x + (q.x - x) * 0.12, 0.3, -2.5), 46.0, delta, 2.6)


func tune() -> String:
	return "cafe"


func _paint() -> void:
	# la pastille : les deux équipes et le temps
	var c := _plate(560.0)
	var left := TEMPS - t
	draw_arc(c, 32, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / TEMPS, 0.0, 1.0), 48, Style.CORAIL if left < 15.0 else Style.LAVANDE, 8.0, true)
	_text_in(Style.F_TITRE, str(maxi(0, ceili(left))), c, 24, Style.CORAIL if left < 15.0 else Style.NUIT)
	for s in 2:
		var x := c.x + (-168.0 if s == 0 else 168.0)
		draw_style_box(Style.box(Color(EQUIPES_[s][1], 0.22 if s != side else 0.42), 20, 0, 0), Rect2(x - 96.0, c.y - 33.0, 192.0, 66.0))
		_text_in(Style.F_FORT, EQUIPES_[s][0], Vector2(x, c.y - 15.0), 19, Style.NUIT)
		_text_in(Style.F_TITRE, str(score[s]), Vector2(x, c.y + 14.0), 30, (EQUIPES_[s][1] as Color).darkened(0.25))
	for p: Dictionary in pots:
		if p.eq == side:
			_order_card(p)
	for key: String in hands:
		_carried(key)
	_hand_hint()


func _carried(key: String) -> void:
	## Ce que chacun porte, dans une bulle au-dessus de sa tête : de dos, on ne verrait rien.
	var h: String = hands[key]
	var b := body(key)
	if h == "" or b == null or not b.visible:
		return
	var p := over_head(b.global_position + Vector3(0, 1.62, 0))
	if p.x < -9000.0:
		return
	var r := 27.0 if key == my_key() else 20.0
	draw_circle(p, r, Color(Style.CREME, 0.96), true, -1, true)
	draw_arc(p, r, 0, TAU, 40, tint(key), 4.0, true)
	var n := "assiette" if h.begins_with("plat:") else ("coupe_" + h.trim_suffix("*") if h.ends_with("*") else h)
	draw_texture_rect(_ingredient_icon(n), Rect2(p - Vector2(r, r) * 0.82, Vector2(r, r) * 1.64), false)


func _order_card(p: Dictionary) -> void:
	## La commande, au-dessus de sa marmite.
	var at := over_head(Interieur.ORIGIN + Vector3(p.soupe.position.x, 1.9, p.soupe.position.z))
	if at.x < -9000.0:
		return
	var l: Array = recipe(p)[1]
	var w := 54.0 * l.size() + 20.0
	var m := Style.safe_margins(self)
	at.x = clampf(at.x, m.x + w * 0.5 + 6.0, size.x - m.z - w * 0.5 - 6.0)
	at.y = maxf(at.y, 158.0)
	var r := Rect2(at.x - w * 0.5, at.y - 62.0, w, 62.0)
	var hot: bool = p.etat == "pret"
	draw_style_box(Style.box(Color(Style.SOLEIL if hot else Style.CREME, 0.95), 18, 0, 4, 3 if p.etat == "brule" else 0, Style.CORAIL), r)
	if p.etat in ["vide"]:
		var done: Array = p.dans.duplicate()
		for k in l.size():
			var q := Vector2(r.position.x + 37.0 + 54.0 * k, r.get_center().y)
			var ok: bool = l[k] in done
			if ok:
				done.erase(l[k])
			draw_texture_rect(_ingredient_icon(l[k]), Rect2(q - Vector2(24, 24), Vector2(48, 48)), false, Color(1, 1, 1, 0.35 if ok else 1.0))
			if ok:
				draw_texture_rect(Style.icon("valider"), Rect2(q - Vector2(17, 17), Vector2(34, 34)), false, Style.MENTHE.darkened(0.15))
	elif p.etat == "cuit":
		var q := r.get_center()
		draw_arc(q, 21, -PI * 0.5, -PI * 0.5 + TAU * clampf(float(p.t) / MIJOTE, 0.0, 1.0), 36, Style.MENTHE, 9.0, true)
	elif hot:
		_text_in(Style.F_TITRE, "Prêt !", r.get_center(), 26, Style.NUIT)
		var k := 1.0 - float(p.t) / BRULE
		draw_style_box(Style.box(Style.MENTHE.lerp(Style.CORAIL, 1.0 - k), 4, 0, 0), Rect2(r.position.x + 10.0, r.end.y - 11.0, maxf(8.0, (w - 20.0) * k), 7.0))
	else:
		_text_in(Style.F_TITRE, "Brûlé", r.get_center(), 24, Style.CORAIL)


func _hand_hint() -> void:
	## Ce qu'il faut faire maintenant, en quelques mots.
	var h: String = hands[my_key()]
	var w := "Prends ce qu'il manque dans une marmite"
	if pots.any(func(p: Dictionary) -> bool: return p.eq == side and p.etat == "pret") and h == "":
		w = "C'est prêt : prends le plat !"
	elif COULS.has(h):
		w = "Va le couper sur la planche"
	elif h.ends_with("*"):
		w = "Jette-le dans la marmite"
	elif h.begins_with("plat:"):
		w = "Porte le plat au comptoir, au milieu"
	elif h == "charbon":
		w = "À la poubelle !"
	_text(Style.F_FORT, w, Vector2(size.x * 0.5, size.y - Style.safe_margins(self).w - 26.0), 24, Color("#ffe08a"))
