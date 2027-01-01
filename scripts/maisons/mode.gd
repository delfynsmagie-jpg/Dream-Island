class_name DefileDeMode
extends JeuMaison
## Le podium de Madame Satin : un thème, une minute et demie pour s'habiller avec des vêtements prêtés, puis chacun défile et les autres
## donnent des étoiles. Les habitants, eux, ne défilent pas : chacun habille un mannequin. Nos vrais vêtements nous attendent au vestiaire.

const TITRE := 4.4
const HABILLE := 85.0
const PASSE := 8.6                   ## un passage sur le podium
const MARCHE := 3.5                  ## le temps d'arriver au bout
const FIN := 4.6
const POSES := [["saluer", "wave"], ["surprise", "turn_pose"], ["joie", "happy"], ["bravo", "clap"], ["coeur", "hourra"]]
## nom, catégories de vêtements, mots qu'on y retrouve, couleur (teinte de 0 à 1, ou -1)
const THEMES := [
	{"id": "plage", "nom": "Une journée à la plage", "cats": ["Été"], "mots": ["vague", "poisson", "bulle", "ancre", "marin", "paille", "bob"]},
	{"id": "neige", "nom": "Vacances à la neige", "cats": ["Hiver"], "mots": ["neige", "flocon", "nordique", "echarpe", "bonnet"]},
	{"id": "gala", "nom": "Le grand gala", "cats": ["Élégant"], "mots": ["costume", "robe", "papillon", "couronne", "perle", "gala"]},
	{"id": "sport", "nom": "Les champions du stade", "cats": ["Sport"], "mots": ["jogging", "baskets", "casquette", "maillot", "stade"]},
	{"id": "jardin", "nom": "La fête du jardin", "cats": ["Nature"], "mots": ["fleur", "feuille", "tournesol", "fraise", "salopette", "cerise"]},
	{"id": "etoiles", "nom": "La nuit des étoiles", "cats": ["Parure Comète"], "mots": ["etoile", "lune", "nuit", "comete", "nuage", "star", "minuit"]},
	{"id": "reve", "nom": "Un drôle de rêve", "cats": ["Fantaisie"], "mots": ["pyjama", "oreilles", "ailes", "sorcier", "chat", "nuages"]},
	{"id": "metier", "nom": "Quand je serai grand", "cats": ["Métier"], "mots": ["toque", "detective", "chantier", "marin", "pilote", "casque", "chef", "aviateur"]},
	{"id": "rouge", "nom": "Tout en rouge", "cats": [], "mots": [], "teinte": 0.0},
	{"id": "bleu", "nom": "Le grand bleu", "cats": [], "mots": [], "teinte": 0.58},
	{"id": "jaune", "nom": "Un rayon de soleil", "cats": [], "mots": ["soleil"], "teinte": 0.13},
	{"id": "vert", "nom": "Vert comme une grenouille", "cats": [], "mots": [], "teinte": 0.36},
	{"id": "rose", "nom": "La vie en rose", "cats": [], "mots": [], "teinte": 0.93},
]
const POIDS := {"top": 1.6, "bottom": 1.2, "hat": 1.0, "shoes": 0.7, "neck": 0.5, "glasses": 0.5, "bag": 0.5, "jewel": 0.3}

var theme_ := 0
var looks := {}                      ## clé -> tenue
var stars := {}                      ## clé -> {votant: étoiles}
var line: Array = []                 ## l'ordre de passage
var who := ""                        ## qui défile
var before := {}                     ## ma vraie tenue
var model: Avatar
var _dress: Createur
var _turn_y := 0.0
var _ui: Control
var _mine := 0                       ## les étoiles que je donne à ce passage
var _sent := false
var _plan := {}                      ## habitant -> quand il vote
var _posed := ""


func _prepare(d: Dictionary) -> void:
	full = clampi(maxi(6, crew.size()), 6, 12)
	limit = 3600.0
	word_y = 190.0
	unit = "point"
	add_pad("")
	pad.stick_off = true
	pad.visible = false
	_fill(d, _stand, Vector2(1, 0))
	for key: String in keys():
		var b := bot(key)
		if b:
			b.face = Vector2(-signf(_stand(seat_of(key)).x), 0)
			b.put(b.at, b.face)
	before = Jeu.state.look.duplicate(true)
	model = Avatar.new()
	model.look = before.duplicate(true)
	place.add_child(model)
	marks.append(model)
	model.visible = false
	place.calm = 0.25


func _stand(i: int) -> Vector2:
	## Au premier rang, debout de chaque côté du podium.
	return Vector2(2.15 if i % 2 else -2.15, 0.2 - 1.02 * (i / 2))


func start_at() -> Array:
	var p := _stand(seat_of(my_key()))
	return [place.to_world(p), Vector2(-signf(p.x), 0)]


func may_move() -> bool:
	return false


# --- le goût ------------------------------------------------------------------------------------------------------------------------------------------------------

static func suits_theme(it: Dictionary, c: int, th: Dictionary) -> float:
	## De 0 à 1 : ce vêtement, dans cette couleur, va-t-il avec le thème ?
	if it.is_empty():
		return 0.0
	var s := 0.0
	if it.get("cat", "") in th.cats:
		s += 0.7
	if (th.mots as Array).any(func(m: String) -> bool: return String(it.id).contains(m)):
		s += 0.6
	if th.has("teinte"):
		var col := Color(it.colors[clampi(c, 0, it.colors.size() - 1)].a)
		var far := absf(wrapf(col.h - float(th.teinte), -0.5, 0.5))
		s += clampf(1.25 - far * 9.0, 0.0, 1.0) * clampf(col.s * 2.2, 0.0, 1.0) * clampf(col.v * 1.3, 0.0, 1.0)
	return clampf(s, 0.0, 1.0)


static func taste(look: Dictionary, th: Dictionary) -> float:
	## La note d'une tenue entière : ce qui va avec le thème, et le soin de ne rien oublier.
	var s := 0.0
	var w := 0.0
	var n := 0
	for slot: String in POIDS:
		var v: Array = look.get(slot, [])
		if v.size() == 2:
			n += 1
			s += suits_theme(Db.wardrobe_item(v[0]), int(v[1]), th) * float(POIDS[slot])
		w += float(POIDS[slot]) * (1.0 if slot in ["top", "bottom", "hat", "shoes"] else 0.35)
	return clampf(s / w, 0.0, 1.0) * 0.8 + clampf(n / 7.0, 0.0, 1.0) * 0.2


static func compose(th: Dictionary, skill: float, rng: RandomNumberGenerator) -> Dictionary:
	## La tenue qu'un habitant invente pour son mannequin.
	var body: String = Avatar.CORPS[rng.randi() % 2]
	var l := Avatar.first_look(body)
	var w: Dictionary = Db.wardrobe
	for k: Array in [["skin", "skins"], ["eyes", "eyes"], ["eye_color", "eye_colors"], ["brows", "brows"], ["mouth", "mouths"], ["hair_color", "hair_colors"]]:
		l[k[0]] = rng.randi() % w[k[1]].size()
	var cuts: Array = range(w.hair.size()).filter(func(i: int) -> bool: return Avatar.fits(w.hair[i], body) and not w.hair[i].has("galerie"))
	l.hair = cuts[rng.randi() % cuts.size()]
	for slot: String in POIDS:
		var need := slot in ["top", "bottom", "shoes"]
		if not need and rng.randf() > 0.35 + skill * 0.5:
			l[slot] = []
			continue
		var all := Db.wardrobe_slot(slot).filter(func(x: Dictionary) -> bool: return Avatar.fits(x, body) and not x.has("galerie") and not x.has("covers_bottom"))
		var best: Array = []
		var bv := -1.0
		for k in maxi(1, int(skill * 16.0)):
			var it: Dictionary = all[rng.randi() % all.size()]
			var c := rng.randi() % int(it.colors.size())
			var v := suits_theme(it, c, th) + rng.randf() * 0.05
			if v > bv:
				bv = v
				best = [it.id, c]
		l[slot] = best
	return l


# --- les étapes ----------------------------------------------------------------------------------------------------------------------------------------------------

func go() -> void:
	super()
	if boss:
		var last := int(Ville.store().get("theme", -1))
		var n := randi() % (THEMES.size() - 1)
		if n >= last and last >= 0:
			n += 1
		Ville.store()["theme"] = n
		order("theme", {"t": n})


func _begin_step(n: String, d: Dictionary) -> void:
	_clear_ui()
	match n:
		"theme":
			theme_ = Protocole.num(d.get("t"), 0, THEMES.size() - 1)
			looks.clear()
			stars.clear()
			_theme_card()
			Son.play("magie", -6.0)
		"habille":
			_open_dressing()
			if boss:
				for k in pals.size():
					var key := "b%d" % k
					looks[key] = compose(THEMES[theme_], randf_range(0.35, 0.95), _dice())
					if not alone():
						recess.tell({"e": "habitant", "b": key, "l": looks[key]})
		"passe":
			_close_dressing()
			who = Protocole.text(d.get("q"), 12)
			_walk_on(Protocole.num(d.get("i"), 0, 20))
		"palmares":
			for key: String in Protocole.dict(d.get("n")):
				if key in keys():
					points[key] = Protocole.num(d.n[key], 0, 100)
					_fresh[key] = _clock
			_bow()
		"fini":
			over()


func _dice() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.randomize()
	return r


func _clear_ui() -> void:
	if is_instance_valid(_ui):
		_ui.queue_free()
	_ui = null


func _theme_card() -> void:
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ui.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_ui)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Style.CREME, 40, 30, 16, 6, Color("#e85a96")))
	_ui.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	for x: Array in [["Le thème de Madame Satin", 26, Style.F_FORT, Style.NUIT_DOUX], [THEMES[theme_].nom, 48, Style.F_TITRE, Color("#c8407c")], ["Tous les vêtements sont prêtés. Amuse-toi !", 25, Style.F_TEXTE, Style.NUIT]]:
		var l := Style.label(x[0], x[1], x[3], x[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	p.reset_size()
	p.position = (size - p.size) * Vector2(0.5, 0.44)
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2.ONE * 0.4
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- s'habiller --------------------------------------------------------------------------------------------------------------------------------------------------------

func _open_dressing() -> void:
	_sent = false
	_turn_y = 0.0
	looks[my_key()] = before.duplicate(true)
	model.visible = true
	model.apply_look(before.duplicate(true))
	model.position = Vector3(0, place.info.haut, place.info.defile[1])
	model.rotation.y = 0.0
	model.play_loop("idle", 0.1)
	main.player.visible = false
	_dress = Createur.new(before.duplicate(true), false)
	_dress.pret = THEMES[theme_].nom
	_dress.turned.connect(func(dx: float) -> void: _turn_y += dx * 0.011)
	_dress.look_edited.connect(func(l: Dictionary, slot: String) -> void:
		looks[my_key()] = l.duplicate(true)
		model.apply_look(l.duplicate(true))
		if slot in ["top", "bottom", "shoes", "bag", "neck", "all"]:
			model.play_action("turn_pose" if model.has_anim("turn_pose") else "show")
		model.set_expression("content", 2.0))
	_dress.done.connect(func(l: Dictionary) -> void:
		looks[my_key()] = l.duplicate(true)
		_ready_to_go())
	add_child(_dress)
	move_child(_close, -1)


func _close_dressing() -> void:
	if step_ != "theme" and not _sent and looks.has(my_key()):
		_send_look()
	if is_instance_valid(_dress):
		_dress.queue_free()
	_dress = null


func _ready_to_go() -> void:
	_send_look()
	_dress = null
	model.play_action("happy")
	say("Magnifique ! On attend les autres", 2.4, Color("#ffd0e4"))


func _send_look() -> void:
	_sent = true
	var l: Dictionary = looks[my_key()].duplicate(true)
	l.erase("compagnon")
	act({"a": "pret", "l": l})


func _did(key: String, d: Dictionary) -> void:
	match Protocole.text(d.get("a"), 8):
		"pret":
			if step_ in ["habille", "passe"] and (key == my_key() or not looks.has(key) or step_ == "habille"):
				looks[key] = Protocole.look(d.get("l"))
		"etoiles":
			var q := Protocole.text(d.get("q"), 12)
			if q == who and q != key and step_ == "passe":
				stars.get_or_add(q, {})[key] = Protocole.num(d.get("n"), 1, 5)
		"pose":
			if key == who and step_ == "passe":
				_pose(Protocole.num(d.get("n"), 0, POSES.size() - 1))


func _more(_from: int, chief: bool, d: Dictionary) -> void:
	if not chief or boss or Protocole.text(d.get("e"), 12) != "habitant":
		return
	var key := Protocole.text(d.get("b"), 4)
	if bot(key) == null:
		return
	if d.has("l"):
		looks[key] = Protocole.look(d.l)
	else:
		_did(key, d)


# --- défiler -------------------------------------------------------------------------------------------------------------------------------------------------------------

func _walk_on(i: int) -> void:
	_mine = 0
	_posed = ""
	if not looks.has(who):
		looks[who] = Avatar.default_look()
	model.apply_look(looks[who].duplicate(true))
	model.visible = true
	model.stop_action()
	model.position = Vector3(0, place.info.haut, place.info.defile[0])
	model.rotation.y = 0.0
	model.play_loop("walk", 0.0, 1.0)
	for id: int in crew:
		var b := body(str(id))
		if b:
			b.visible = str(id) != who       # celui qui défile n'est pas aussi dans le public
	_plan.clear()
	if boss:
		for k in pals.size():
			if "b%d" % k != who:
				_plan["b%d" % k] = randf_range(MARCHE + 0.6, PASSE - 1.0)
	var mine_ := who == my_key()
	say("C'est ton tour !" if mine_ else ("%s défile" % name_key(who) if not who.begins_with("b") else "Habillé par %s" % name_key(who)), 2.0, Color("#ffd0e4"))
	Son.play("ui_ouvrir" if i > 0 else "carillon", -7.0)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ui.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_ui)
	move_child(_close, -1)
	var h := HBoxContainer.new()
	h.name = "Etoiles" if not mine_ else "Poses"
	h.add_theme_constant_override("separation", 14)
	_ui.add_child(h)
	for n in 5:
		var b := Bouton.disc("etoile" if not mine_ else ["emote", "tourner", "joie", "main", "coeur"][n], 96.0, Color("#efe6f4") if not mine_ else Style.LAVANDE, Style.NUIT if not mine_ else Color.WHITE)
		b.silent = true
		b.pressed.connect(func() -> void: _rate(n + 1) if not mine_ else _strike_pose(n))
		h.add_child(b)
	h.reset_size()
	var m := Style.safe_margins(self)
	h.position = Vector2(size.x * 0.5 - h.size.x * 0.5, size.y - m.w - 116.0)


func _rate(n: int) -> void:
	_mine = n
	act({"a": "etoiles", "q": who, "n": n})
	Son.play("prendre", -6.0, 0.8 + n * 0.12)
	Settings.vibrate(12)
	var h := _ui.find_child("Etoiles", true, false) if is_instance_valid(_ui) else null
	if h:
		for k in h.get_child_count():
			(h.get_child(k) as Bouton).color = Style.SOLEIL if k < n else Color("#efe6f4")
			(h.get_child(k) as Bouton).queue_redraw()


func _strike_pose(n: int) -> void:
	act({"a": "pose", "n": n})


func _pose(n: int) -> void:
	if step_t < MARCHE - 0.3:
		return
	_posed = POSES[n][1]
	model.play_action(POSES[n][1] if model.has_anim(POSES[n][1]) else "wave")
	model.set_expression("rieur", 2.0)
	place.joy = 1.0
	burst("etincelle", model.position + Vector3(0, 1.0, 0), 6)
	Son.play("ui_valider", -10.0, 1.2)


func _bow() -> void:
	## Le meilleur revient saluer.
	var l := ranking()
	model.apply_look(looks.get(l[0], Avatar.default_look()).duplicate(true))
	model.visible = true
	model.position = Vector3(0, place.info.haut, place.info.defile[1])
	model.rotation.y = 0.0
	model.play_loop("idle", 0.1)
	model.play_action("hourra" if model.has_anim("hourra") else "happy")
	model.set_expression("rieur", 4.0)
	place.joy = 1.0
	burst("confettis", model.position + Vector3(0, 2.0, 0), 26)
	Son.play("bravo", -2.0)
	say("Le plus beau : %s !" % name_key(l[0]), 3.6, Color("#ffe08a"))


# --- chaque image ---------------------------------------------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	match step_:
		"habille":
			model.rotation.y = lerp_angle(model.rotation.y, _turn_y, minf(1.0, delta * 12.0))
			if step_t > HABILLE and not _sent:
				if is_instance_valid(_dress):
					looks[my_key()] = _dress.look.duplicate(true)
					_dress.queue_free()
				_dress = null
				_send_look()
		"passe":
			_parade(delta)
	if boss:
		_lead()
	for c in pals:
		c.step(delta)


func _parade(_delta: float) -> void:
	var z0: float = place.info.defile[0]
	var z1: float = place.info.defile[1]
	var k := clampf(step_t / MARCHE, 0.0, 1.0)
	model.position.z = lerpf(z0, z1, k)
	model.position.y = float(place.info.haut)
	if k >= 1.0 and model.base_loop == "walk":
		model.play_loop("idle", 0.15)
		if who.begins_with("b") or _posed == "":
			model.play_action("turn_pose" if model.has_anim("turn_pose") else "show")
		place.joy = maxf(place.joy, 0.8)


func _lead() -> void:
	match step_:
		"theme":
			if step_t > TITRE:
				order("habille")
		"habille":
			var all := crew.all(func(id: int) -> bool: return str(id) == my_key() and _sent or str(id) != my_key() and looks.has(str(id)))
			if all and step_t > 4.0 or step_t > HABILLE + 2.5:
				line = keys()
				line.shuffle()
				_call_next(0)
		"passe":
			for key: String in _plan.keys():
				if step_t > float(_plan[key]):
					_plan.erase(key)
					var n := clampi(roundi(1.0 + taste(looks.get(who, {}), THEMES[theme_]) * 4.6 + randf_range(-0.7, 0.7)), 1, 5)
					var d := {"a": "etoiles", "q": who, "n": n}
					_did(key, d)
					if not alone():
						recess.tell({"e": "habitant", "b": key}.merged(d))
			if step_t > PASSE:
				_call_next(line.find(who) + 1)
		"palmares":
			if step_t > FIN:
				order("fini")


func _call_next(i: int) -> void:
	while i < line.size() and line[i] not in keys():
		i += 1
	if i < line.size():
		order("passe", {"q": line[i], "i": i})
		return
	var n := {}
	for key: String in keys():
		n[key] = note_of(key)
	order("palmares", {"n": n})


func note_of(key: String) -> int:
	## La moyenne de ses étoiles, sur cent. L'avis d'un vrai joueur compte deux fois.
	var s := 0.0
	var w := 0.0
	var l: Dictionary = stars.get(key, {})
	for v: String in l:
		var k := 1.0 if v.begins_with("b") else 2.0
		s += float(l[v]) * k
		w += k
	return roundi(s / w * 20.0) if w > 0.0 else 0


func hear_points(_v: Variant) -> void:
	pass                                 # les notes n'arrivent qu'à la fin, d'un coup


func lead() -> void:
	super()
	if line.is_empty() or step_ != "passe":
		line = keys()
	elif who not in line:
		line.push_front(who)
	# ceux dont j'ai déjà vu les étoiles sont passés
	line.sort_custom(func(a: String, b: String) -> bool: return (stars.has(a) and a != who) and not (stars.has(b) and b != who))
	for k in pals.size():
		if not looks.has("b%d" % k):
			looks["b%d" % k] = compose(THEMES[theme_], 0.6, _dice())


func left_by(id: int) -> void:
	looks.erase(str(id))
	line.erase(str(id)) if str(id) != who else null
	super(id)


# --- le regard et l'affichage ------------------------------------------------------------------------------------------------------------------------------------------------

func camera(delta: float) -> Array:
	var z1: float = place.info.defile[1]
	var h: float = place.info.haut
	match step_:
		"habille":
			# le mannequin est cadré à gauche, le panneau occupe la droite
			var d := 4.1
			var left := _dress.panel_left() if is_instance_valid(_dress) else 1.0
			var x := d * tan(deg_to_rad(17.0)) * (size.x / maxf(size.y, 1.0)) * (1.0 - left) * 1.06
			return glide(Vector3(x, h + 0.92, z1 + d), Vector3(x, h + 0.48, z1), 34.0, delta, 5.0)
		"passe":
			if step_t < MARCHE:
				return glide(Vector3(1.5, h + 1.15, z1 + 4.6), Vector3(0.0, h + 0.72, model.position.z + 0.6), 40.0, delta, 2.6)
			return glide(Vector3(0.7, h + 0.72, z1 + 3.5), Vector3(0.0, h + 0.56, z1), 38.0, delta, 2.4)
		"palmares", "fini":
			return glide(Vector3(0.0, h + 1.0, z1 + 5.0), Vector3(0.0, h + 0.75, z1 - 0.5), 42.0, delta, 2.2)
	return glide(Vector3(2.4, 4.0, 8.4), Vector3(0, 1.1, -2.6), 46.0, delta, 2.2)


func tune() -> String:
	return "boutique"


func finish_scene(res: Dictionary) -> void:
	super(res)
	main.player.visible = true


func _exit_tree() -> void:
	if is_instance_valid(main) and is_instance_valid(main.player):
		main.player.visible = true
	for id: int in crew:
		var a := friend(id)
		if a:
			a.visible = true
	super()


func _show_points(key: String) -> String:
	return "%.1f" % (int(points.get(key, 0)) / 20.0)


func podium(_unit := "point") -> Array:
	var out := []
	var l := ranking()
	for k in mini(3, l.size()):
		out.append([["coupe", "medaille", "medaille"][k], "%d. %s, %s étoiles sur 5" % [rank_of(l[k]), name_key(l[k]), ("%.1f" % (int(points.get(l[k], 0)) / 20.0)).replace(".", ",")]])
	return out


func _paint() -> void:
	match step_:
		"habille":
			var left := HABILLE - step_t
			var m := Style.safe_margins(self)
			var c := Vector2(m.x + 54.0, size.y * 0.30)
			draw_circle(c, 46, Color(Style.CREME, 0.95), true, -1, true)
			draw_arc(c, 38, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / HABILLE, 0.0, 1.0), 48, Style.CORAIL if left < 12.0 else Style.LAVANDE, 8.0, true)
			_text_in(Style.F_TITRE, str(maxi(0, ceili(left))), c, 27, Style.CORAIL if left < 12.0 else Style.NUIT)
			if _sent:
				_say_plate("On attend les autres…", 430.0)
		"passe":
			_say_plate(THEMES[theme_].nom, 560.0)
			if who != my_key():
				_text(Style.F_FORT, "Combien d'étoiles ?" if _mine == 0 else "%d étoile%s" % [_mine, "s" if _mine > 1 else ""], Vector2(size.x * 0.5, size.y - Style.safe_margins(self).w - 138.0), 26, Color("#ffe08a"))
			else:
				_text(Style.F_FORT, "Prends la pose !", Vector2(size.x * 0.5, size.y - Style.safe_margins(self).w - 138.0), 26, Color("#ffe08a"))
		"palmares":
			_board("", 6)
