class_name VoleurDeChapeau
extends JeuMaison
## Qui a volé le chapeau ? Trois manches, trois voleurs. Une carte secrète dit à chacun qui il est. Les invités font leurs petites missions et
## gardent l'œil ouvert ; le voleur prend un chapeau quand personne ne regarde. Puis l'on se réunit, chacun dit où il était, et l'on vote.
## Les phrases sont toutes prêtes : on ne peut rien écrire soi-même.

const MANCHES := 3
const CARTE := 5.0
const SOIREE := 55.0
const ALARME := 2.6
const PAROLE := 26.0
const VOTE := 17.0
const VERDICT := 7.0
const PRES := 1.35                   ## pour faire une mission, ou prendre un chapeau
const VOIT := 6.5                    ## d'où l'on remarque quelqu'un
const COLLE := 4.2                   ## « près du chapeau »
const FAIRE := 2.0                   ## secondes, le doigt appuyé
const MISSIONS := 3
const LIEUX := {"cheminee": "de la cheminée", "biblio": "de la bibliothèque", "piano": "du piano", "horloge": "de l'horloge", "plante": "de la plante", "the": "de la table à thé", "echecs": "de l'échiquier", "gramophone": "du gramophone"}

var round_ := 0
var thief := ""
var todo := {}                       ## clé -> [mission, …]
var done := {}                       ## clé -> combien
var stands: Array = []               ## [pied, chapeau]
var gone_hat := -1                   ## le chapeau volé
var gone_t := 0.0
var places := {}                     ## clé -> [lieu où il était, près du chapeau ?], au moment du vol
var said: Array = []                 ## [clé, phrase]
var accused := {}                    ## clé -> soupçons des habitants
var votes := {}                      ## clé -> clé
var verdict := {}
var thieves: Array = []
var _hold := 0.0
var _signs: Array[Node3D] = []       ## les repères de mes missions
var _ui: Control
var _spoke := 0
var _last := {}                      ## clé -> sa dernière mission : on n'en fait pas deux à la fois
var _turns := {}                     ## habitant -> quand il parlera, et quand il votera
var _busy := {}
var _alarm_in := -1.0


func _prepare(d: Dictionary) -> void:
	full = clampi(maxi(7, crew.size()), 7, 12)
	limit = 3600.0
	word_y = 190.0
	unit = "point"
	add_pad("Glisse pour te promener")
	pad.add_key("faire", "main", Style.MENTHE, 92, Vector2(140, 142), "")
	_fill(d, func(k: int) -> Vector2: return _seat(k))
	rings(0.44)
	for c: Array in place.info.chapeaux:
		var i := stands.size()
		stands.append([put("socle", Vector3(c[0], 0, c[1]), deg_to_rad(20.0 * i)), put("chapeau_%d" % i, Vector3(c[0], 1.06, c[1]), deg_to_rad(20.0 * i))])
	place.joy = 0.0
	place.calm = 0.0


func _seat(k: int) -> Vector2:
	## Le cercle, sur le tapis : tout le monde se voit.
	var c: Array = place.info.cercle
	return Vector2(c[0], c[1]) + Vector2.from_angle(PI * 0.5 + TAU * k / maxf(1.0, full)) * float(c[2])


func start_at() -> Array:
	return [place.to_world(_seat(seat_of(my_key()))), Vector2(0, -1)]


func station(i: int) -> Vector2:
	var m: Array = place.info.missions[i]
	return Vector2(m[1], m[2])


func hat_at(i: int) -> Vector2:
	var c: Array = place.info.chapeaux[i]
	return Vector2(c[0], c[1])


func nearest_station(p: Vector2) -> int:
	var best := 0
	for i in place.info.missions.size():
		if station(i).distance_to(p) < station(best).distance_to(p):
			best = i
	return best


func i_steal() -> bool:
	return thief == my_key()


func may_move() -> bool:
	return step_ == "soiree" and not _holding()


func drive() -> Vector2:
	if robot.is_valid():
		return robot.call("manche") if running and not held and may_move() else Vector2.ZERO
	return super()


func _holding() -> bool:
	return _hold > 0.0


# --- les étapes ------------------------------------------------------------------------------------------------------------------------------------

func go() -> void:
	super()
	if boss:
		_cast()
		_open_round(0)


func _cast() -> void:
	## Trois voleurs différents. Entre vrais joueurs, chacun a bien plus de chances de l'être qu'un habitant.
	var real := crew.map(func(id: int) -> String: return str(id))
	real.shuffle()
	var others := keys().filter(func(key: String) -> bool: return key.begins_with("b"))
	others.shuffle()
	thieves = real.slice(0, 2 if real.size() > 1 and others.size() > 0 else (1 if real.size() == 1 else 3))
	for key: String in others:
		if thieves.size() < MANCHES:
			thieves.append(key)
	thieves.shuffle()
	if real.size() == 1 and thieves[0] == real[0]:
		thieves.reverse()                # seul, on commence par comprendre le jeu du côté des invités
	thieves = thieves.slice(0, MANCHES)


func _open_round(n: int) -> void:
	var l := {}
	for key: String in keys():
		var all := range(place.info.missions.size())
		all.shuffle()
		l[key] = all.slice(0, MISSIONS)
	if thieves[n] not in keys() and not keys().is_empty():
		thieves[n] = keys().pick_random()      # celui qui devait l'être est parti
	order("carte", {"n": n, "v": thieves[n], "m": l})


func _begin_step(n: String, d: Dictionary) -> void:
	_clear_ui()
	_hold = 0.0
	pad.frozen = n != "soiree"
	pad.visible = n == "soiree"
	match n:
		"carte":
			round_ = Protocole.num(d.get("n"), 0, MANCHES - 1)
			thief = Protocole.text(d.get("v"), 12)
			todo.clear()
			for key: String in Protocole.dict(d.get("m")):
				todo[key] = Protocole.list(d.m[key], MISSIONS).map(func(x: Variant) -> int: return Protocole.num(x, 0, place.info.missions.size() - 1))
			done.clear()
			votes.clear()
			accused.clear()
			said.clear()
			places.clear()
			verdict.clear()
			_last.clear()
			_busy.clear()
			gone_hat = -1
			_alarm_in = -1.0
			for s: Array in stands:
				(s[1] as Node3D).visible = true
			_gather()
			_show_card()
			Son.play("magie", -8.0, 0.8 if i_steal() else 1.1)
		"soiree":
			if not i_steal():
				_mark_missions()
			say("Prends un chapeau sans te faire voir" if i_steal() else "Fais tes missions, et garde l'œil ouvert", 2.6, Color("#ffb0c0") if i_steal() else Color("#ffe08a"))
		"alarme":
			_drop_signs()
			if gone_hat < 0:
				gone_hat = Protocole.num(d.get("h"), 0, stands.size() - 1)
			(stands[gone_hat][1] as Node3D).visible = false
			say("UN CHAPEAU A DISPARU !", 2.4, Color("#ff9aa8"))
			Son.play("gong", -5.0)
			Settings.vibrate(60)
		"parole":
			_gather()
			for key: String in Protocole.dict(d.get("l")):
				var x: Array = Protocole.list(d.l[key], 2)
				if x.size() == 2:
					places[key] = [Protocole.num(x[0], 0, place.info.missions.size() - 1), Protocole.yes(x[1])]
			_spoke = 0
			_plan_talk()
			_talk_ui()
		"vote":
			_plan_vote()
			_vote_ui()
			Son.play("carillon", -8.0)
		"verdict":
			_drop_signs()
			verdict = d
			_reveal()
		"fini":
			over()


func _gather() -> void:
	## Tout le monde revient sur le tapis, face aux autres.
	var l := keys()
	for key: String in l:
		var p := _seat(l.find(key))
		var c: Array = place.info.cercle
		var f := (Vector2(c[0], c[1]) - p).normalized()
		if key == my_key():
			main.player.place(place.to_world(p))
			main.player.dir = f
			main.player.stop_path()
		elif key.begins_with("b"):
			bot(key).stop()
			bot(key).put(place.to_world(p), f)
			bot(key).job["p"] = place.to_world(p)


# --- ce que l'on voit de sa carte et de ses missions --------------------------------------------------------------------------------------------

func _panel(w: float, h: float, y := 0.5) -> PanelContainer:
	## Une fiche au milieu de l'écran ; rangée à l'étape suivante.
	_clear_ui()
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ui.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_ui)
	move_child(_close, -1)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Style.CREME, 36, 24, 14))
	p.custom_minimum_size = Vector2(w, h)
	_ui.add_child(p)
	_centred.call_deferred(p, y)
	return p


func _centred(p: PanelContainer, y: float) -> void:
	## Une fois remplie, la fiche se place au milieu.
	if is_instance_valid(p):
		p.reset_size()
		p.position = Vector2((size.x - p.size.x) * 0.5, clampf(size.y * y - p.size.y * 0.5, 104.0, maxf(104.0, size.y - p.size.y - 10.0)))
		p.pivot_offset = p.size * 0.5


func _clear_ui() -> void:
	if is_instance_valid(_ui):
		_ui.queue_free()
	_ui = null


func _show_card() -> void:
	var p := _panel(620.0, 300.0, 0.56)
	var bad := i_steal()
	p.add_theme_stylebox_override("panel", Style.box(Color("#43305c") if bad else Style.CREME, 36, 24, 14, 6, Style.CORAIL if bad else Style.MENTHE))
	var ink := Color.WHITE if bad else Style.NUIT
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var i := TextureRect.new()
	i.texture = Style.icon("melon" if bad else "recherche")
	i.modulate = Color.WHITE if bad else Style.MENTHE.darkened(0.15)
	i.custom_minimum_size = Vector2(96, 96)
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	v.add_child(i)
	for x: Array in [["Manche %d sur %d" % [round_ + 1, MANCHES], 24, Style.F_FORT, 0.75], ["Tu es LE VOLEUR !" if bad else "Tu es un invité", 44, Style.F_TITRE, 1.0], ["Chut… Prends un chapeau quand personne ne regarde, puis fais l'innocent." if bad else "Fais tes trois petites missions. Et surveille les chapeaux !", 25, Style.F_TEXTE, 0.9]]:
		var l := Style.label(x[0], x[1], Color(ink, x[3]), x[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 560
		v.add_child(l)
	p.scale = Vector2(0.1, 1.0)
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _mark_missions() -> void:
	_drop_signs()
	for i: int in todo.get(my_key(), []):
		var m: Array = place.info.missions[i]
		var s := Sprite3D.new()
		s.texture = Style.icon(m[4])
		s.pixel_size = 0.0044
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.no_depth_test = true
		s.render_priority = 4
		place.add_child(s)
		s.position = Vector3(m[1], 2.0, m[2] - 0.5)
		s.set_meta("i", i)
		_signs.append(s)
		marks.append(s)


func _drop_signs() -> void:
	for s in _signs:
		if is_instance_valid(s):
			marks.erase(s)
			s.queue_free()
	_signs.clear()


# --- chaque image ------------------------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	for s in _signs:
		if is_instance_valid(s):
			s.position.y = 2.0 + sin(_clock * 3.0 + float(s.get_meta("i"))) * 0.10
	if step_ == "soiree":
		_my_hands(delta)
	if boss:
		_lead(delta)
		_spread(delta)
	for c in pals:
		if boss:
			c.step(delta)
		else:
			c.follow(c.job.get("p", c.at), delta)
	if boss:
		_apart(delta)


func _my_hands(delta: float) -> void:
	## Le gros bouton : une mission, le chapeau, ou l'alerte.
	var key := my_key()
	var p := me_at()
	var what := ""
	var which := -1
	if i_steal():
		if gone_hat < 0:
			for i in stands.size():
				if hat_at(i).distance_to(p) < PRES:
					what = "vol"
					which = i
	else:
		for i: int in todo.get(key, []):
			if station(i).distance_to(p) < PRES:
				what = "mission"
				which = i
		if gone_hat >= 0 and hat_at(gone_hat).distance_to(p) < 2.6:
			what = "alerte"
			which = gone_hat
	var k: Dictionary = pad.keys.faire
	k.on = what != ""
	k.cap = {"": "", "vol": "Prendre !", "mission": String(place.info.missions[which][3]) if what == "mission" else "", "alerte": "Donner l'alerte !"}[what]
	k.tex = Style.icon({"": "main", "vol": "melon", "mission": String(place.info.missions[which][4]) if what == "mission" else "main", "alerte": "cloche"}[what])
	k.col = {"vol": Style.CORAIL, "alerte": Style.SOLEIL}.get(what, Style.MENTHE)
	var down := pad.held("faire") or robot.is_valid() and bool(robot.call("main"))
	if not down or what == "":
		_hold = 0.0
		k.gauge = 1.0
		return
	var need := FAIRE if what == "mission" else (0.55 if what == "vol" else 0.05)
	if _hold == 0.0:
		main.player.stop_path()
		main.player.avatar.play_action("pickup", 0.1, 0.7)
	_hold += delta
	k.gauge = clampf(_hold / need, 0.02, 0.98)
	if _hold < need:
		return
	_hold = 0.0
	pad.release()
	act({"a": what, "i": which})
	if what == "mission":
		todo[key].erase(which)
		for s in _signs:
			if is_instance_valid(s) and int(s.get_meta("i")) == which:
				s.visible = false
		say("Bien fait ! %d / %d" % [MISSIONS - todo[key].size(), MISSIONS], 1.3, Color("#b8f0c0"))
		Son.play("prendre", -5.0, 1.2)
	elif what == "vol":
		say("Chut…", 1.3, Color("#ffb0c0"))
		Son.play("pas_bois_1", -10.0, 1.4)


func _did(key: String, d: Dictionary) -> void:
	var i := Protocole.num(d.get("i"), 0, 15)
	match Protocole.text(d.get("a"), 8):
		"mission":
			# celui qui mène vérifie : la bonne place, et pas deux missions en même temps
			if boss and step_ == "soiree" and i < place.info.missions.size() and key != thief and int(done.get(key, 0)) < MISSIONS and station(i).distance_to(at_of(key)) < PRES + 1.0 and step_t - float(_last.get(key, -9.0)) > FAIRE * 0.8:
				_last[key] = step_t
				done[key] = int(done.get(key, 0)) + 1
				give(key, 2)
				score_all()
		"vol":
			if boss and step_ == "soiree" and key == thief and gone_hat < 0 and i < stands.size() and hat_at(i).distance_to(at_of(key)) < PRES + 1.0:
				_steal(i)
		"alerte":
			if boss and step_ == "soiree" and gone_hat >= 0 and key != thief and hat_at(gone_hat).distance_to(at_of(key)) < 3.6:
				_alarm()
		"dit":
			if step_ == "parole":
				_hear(key, Protocole.num(d.get("t"), 0, 4), Protocole.text(d.get("q"), 12), i)
		"vote":
			var q := Protocole.text(d.get("q"), 12)
			if step_ == "vote" and q in keys() and q != key and not votes.has(key):
				votes[key] = q
				if key != my_key():
					Son.play("ui_clic", -16.0, 1.2)


func _more(_from: int, chief: bool, d: Dictionary) -> void:
	if not chief or boss:
		return
	match Protocole.text(d.get("e"), 12):
		"disparu":
			_vanish(Protocole.num(d.get("h"), 0, stands.size() - 1))
		"habitant":
			var key := Protocole.text(d.get("b"), 4)
			if bot(key):
				_did(key, d)


func _vanish(i: int) -> void:
	gone_hat = i
	(stands[i][1] as Node3D).visible = false


# --- celui qui mène ------------------------------------------------------------------------------------------------------------------------------------

func _steal(i: int) -> void:
	## Le chapeau n'est plus là. On retient où était chacun : c'est ce que les témoins pourront dire.
	_vanish(i)
	gone_t = step_t
	for key: String in keys():
		var p := at_of(key)
		places[key] = [nearest_station(p), p.distance_to(hat_at(i)) < COLLE]
	_alarm_in = 7.0
	if not alone():
		recess.tell({"e": "disparu", "h": i})
	give(thief, 2)


func _alarm() -> void:
	order("alarme", {"h": gone_hat})


func _lead(delta: float) -> void:
	match step_:
		"carte":
			if step_t > CARTE:
				order("soiree")
		"soiree":
			for c in pals:
				_mingle(c, delta)
			if gone_hat >= 0:
				_alarm_in -= delta
				if _alarm_in <= 0.0:
					_alarm()
			elif step_t > SOIREE:
				# personne n'a rien pris : le voleur a eu trop peur
				for key: String in keys():
					if key != thief:
						give(key, 2)
				order("verdict", {"v": thief, "q": "", "n": {}, "vol": false})
		"alarme":
			if step_t > ALARME:
				order("parole", {"l": places})
		"parole":
			for key: String in _turns.keys():
				if step_t > float(_turns[key][0]):
					_bot_talks(key)
			if step_t > PAROLE:
				order("vote")
		"vote":
			for key: String in _turns.keys():
				if step_t > float(_turns[key][0]):
					_turns.erase(key)
					_bot_votes(key)
			if step_t > VOTE or step_t > 3.0 and keys().all(func(key: String) -> bool: return votes.has(key)):
				_count_votes()
		"verdict":
			if step_t > VERDICT:
				if round_ + 1 < MANCHES:
					_open_round(round_ + 1)
				else:
					order("fini")


func _count_votes() -> void:
	var n := {}
	for key: String in votes:
		n[votes[key]] = int(n.get(votes[key], 0)) + 1
	var best := ""
	var tie := false
	for key: String in n:
		if best == "" or int(n[key]) > int(n[best]):
			best = key
			tie = false
		elif n[key] == n[best]:
			tie = true
	if tie:
		best = ""                        # à égalité, on ne désigne personne
	var found := best == thief
	for key: String in keys():
		if key == thief:
			give(key, 0 if found else 8)
		else:
			give(key, (3 if found else 0) + (4 if votes.get(key, "") == thief else 0))
	order("verdict", {"v": thief, "q": best, "n": n, "vol": true})


func _mingle(c: Copain, delta: float) -> void:
	## Un habitant à la soirée : il va d'une mission à l'autre. Si c'est lui le voleur, il guette son moment.
	var key := "b%d" % pals.find(c)
	var j: Dictionary = _busy.get_or_add(key, {"wait": randf_range(0.2, 2.5), "to": -1, "do": false, "hat": -1})
	j.wait = float(j.wait) - delta
	var steals: bool = key == thief and gone_hat < 0
	if steals and step_t > 9.0 and int(j.hat) < 0 and randf() < delta * (0.10 + step_t * 0.006):
		j.hat = randi() % stands.size()
		c.go(place.to_world(hat_at(j.hat) + Vector2(0.55, 0.55).rotated(randf() * TAU)))
		return
	if steals and int(j.hat) >= 0:
		if c.arrived() and hat_at(j.hat).distance_to(place.to_room(c.at)) < PRES + 0.4:
			# personne tout près ? plus la soirée avance, moins il est prudent
			var shy := 3.6 if step_t < 28.0 else (2.5 if step_t < 42.0 else 0.0)
			var alone_ := keys().all(func(o: String) -> bool: return o == key or at_of(o).distance_to(hat_at(j.hat)) > shy)
			if alone_:
				c.rig.play_action("pickup", 0.1, 1.0)
				_steal(j.hat)
				j.hat = -1
				j.wait = 0.1
				j.to = -1
			elif randf() < delta * 0.5:
				j.hat = -1
		elif c.arrived():
			j.hat = -1
		return
	if int(j.to) < 0:
		if float(j.wait) <= 0.0:
			var l: Array = todo.get(key, [])
			j.to = l.pick_random() if not l.is_empty() else randi() % place.info.missions.size()
			c.go(place.to_world(station(j.to) + Vector2(randf_range(-0.5, 0.5), randf_range(-0.1, 0.5))))
			j["sert"] = not l.is_empty()
			j.do = false
		return
	if c.arrived():
		if not j.do:
			j.do = true
			j.wait = randf_range(2.2, 4.0)
			c.face = Vector2(0, -1)
			c.rig.play_action("pickup", 0.1, 0.7)
		elif float(j.wait) <= 0.0:
			if j.sert and key != thief:
				done[key] = int(done.get(key, 0)) + 1
				give(key, 2)
				score_all()
			todo[key].erase(j.to)
			j.to = -1
			j.wait = randf_range(0.2, 1.4)
			# il passe à côté d'un pied vide ? il crie
	if gone_hat >= 0 and key != thief and step_t - gone_t > 2.0 and place.to_room(c.at).distance_to(hat_at(gone_hat)) < 2.2:
		c.say("Oh ! Le chapeau !", 1.6)
		_alarm()


# --- la parole --------------------------------------------------------------------------------------------------------------------------------------------

func _witnessed(key: String) -> Array:
	## Ceux que ce joueur a vus près du chapeau, au moment du vol. Il fallait être assez près, ou dans ce coin-là.
	if not places.has(key) or gone_hat < 0:
		return []
	var here := station(places[key][0])
	if not places[key][1] and here.distance_to(hat_at(gone_hat)) > VOIT:
		return []
	return places.keys().filter(func(o: String) -> bool: return o != key and places[o][1] and o in keys())


func _plan_talk() -> void:
	_turns.clear()
	if not boss:
		return
	var t := 1.4
	var l := pals.map(func(c: Copain) -> String: return "b%d" % pals.find(c))
	l.shuffle()
	# ceux qui ont vu quelque chose parlent d'abord
	l.sort_custom(func(a: String, b: String) -> bool: return not _witnessed(a).is_empty() and _witnessed(b).is_empty())
	for key: String in l:
		_turns[key] = [t, 0]
		t += randf_range(1.5, 2.6)


func _bot_talks(key: String) -> void:
	var n := int(_turns[key][1])
	_turns[key] = [step_t + randf_range(5.0, 9.0), n + 1]
	if n >= 2:
		_turns.erase(key)
		return
	var saw := _witnessed(key)
	var t := 0
	var q := ""
	var i := int(places.get(key, [0, false])[0])
	if key == thief:
		if n == 0:
			# il ment : il était ailleurs
			var all := range(place.info.missions.size()).filter(func(x: int) -> bool: return x != i)
			i = all.pick_random()
		else:
			t = 2 if randf() < 0.6 else 3
			q = _most_suspect(key)
	elif not saw.is_empty() and n == 0:
		t = 1
		q = saw.pick_random()
	elif n == 1:
		q = _most_suspect(key)
		t = 2 if float(accused.get(q, 0.0)) > 1.0 else 0
		if t == 0:
			return
	_say_it(key, t, q, i)


func _say_it(key: String, t: int, q: String, i: int) -> void:
	if not alone():
		recess.tell({"e": "habitant", "b": key, "a": "dit", "t": t, "q": q, "i": i})
	_hear(key, t, q, i)


func _phrase(t: int, q: String, i: int) -> String:
	match t:
		0:
			return "J'étais près %s." % LIEUX[place.info.missions[i % place.info.missions.size()][0]]
		1:
			return "J'ai vu %s près du chapeau !" % name_key(q)
		2:
			return "Je soupçonne %s." % name_key(q)
		4:
			return "C'est faux ! J'y étais, et je n'ai pas vu %s." % name_key(q)
	return "Ce n'est pas moi !"


func _hear(key: String, t: int, q: String, i: int) -> void:
	## Une phrase de plus. Les habitants écoutent, eux aussi.
	if t in [1, 2, 4] and (q not in keys() or q == key) or key not in keys():
		return
	if said.filter(func(s: Array) -> bool: return s[0] == key).size() >= 4:
		return
	var w := _phrase(t, q, i)
	said.append([key, w])
	var b := body(key)
	if b is Copain:
		(b as Copain).say(w, 3.2)
		(b as Copain).hop(0.18)
	elif b is Ami and (b as Ami).has_method("say"):
		(b as Ami).call("say", w)
	Son.play("ui_ouvrir", -12.0, randf_range(0.9, 1.2))
	if not boss:
		return
	match t:
		0:
			# quelqu'un était vraiment là-bas, et ne l'y a pas vu
			var lie: bool = places.has(key) and int(places[key][0]) != i
			if lie:
				for c in pals:
					var o := "b%d" % pals.find(c)
					if o != key and o != thief and places.has(o) and int(places[o][0]) == i:
						accused[key] = float(accused.get(key, 0.0)) + 2.2
						if randf() < 0.75:
							get_tree().create_timer(1.1).timeout.connect(func() -> void:
								if step_ == "parole" and is_inside_tree():
									_say_it(o, 4, key, 0))
						break
		1:
			accused[q] = float(accused.get(q, 0.0)) + 1.5
		2:
			accused[q] = float(accused.get(q, 0.0)) + 0.6
		4:
			accused[q] = float(accused.get(q, 0.0)) + 1.0


func _most_suspect(but: String) -> String:
	var l := keys().filter(func(o: String) -> bool: return o != but)
	l.shuffle()
	l.sort_custom(func(a: String, b: String) -> bool: return float(accused.get(a, 0.0)) > float(accused.get(b, 0.0)))
	return l[0]


func _talk_ui() -> void:
	## Mes phrases toutes prêtes, à droite ; ce que je sais, en bas.
	_clear_ui()
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ui.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_ui)
	move_child(_close, -1)
	var m := Style.safe_margins(self)
	var v := VBoxContainer.new()
	v.name = "Phrases"
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_END
	_ui.add_child(v)
	v.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	v.offset_left = -440.0 - m.z
	v.offset_right = -14.0 - m.z
	v.offset_top = 120.0
	v.offset_bottom = -14.0 - m.w
	var me: Array = places.get(my_key(), [nearest_station(me_at()), false])
	var l: Array = []
	if i_steal():
		var all := range(place.info.missions.size()).filter(func(x: int) -> bool: return x != int(me[0]))
		all.shuffle()
		for x: int in all.slice(0, 2):
			l.append([_phrase(0, "", x), 0, "", x, Style.LAVANDE])
	else:
		l.append([_phrase(0, "", me[0]), 0, "", me[0], Style.MENTHE])
		for o: String in _witnessed(my_key()).slice(0, 3):
			l.append([_phrase(1, o, 0), 1, o, 0, Style.CORAIL])
	l.append(["Je soupçonne…", 2, "", 0, Style.SOLEIL])
	l.append([_phrase(3, "", 0), 3, "", 0, Style.CIEL])
	for x: Array in l:
		var b := Bouton.pill(x[0], x[4], "", 23)
		b.size_flags_horizontal = SIZE_FILL
		b.pressed.connect(func() -> void:
			if x[1] == 2:
				_pick_ui("Qui soupçonnes-tu ?", func(q: String) -> void:
					_talk_ui()
					_i_say(2, q, 0))
			else:
				_i_say(x[1], x[2], x[3])
				b.enabled = false)
		v.add_child(b)


func _i_say(t: int, q: String, i: int) -> void:
	if step_ != "parole":
		return
	if _spoke >= 4:
		say("Laisse parler les autres", 1.4)
		return
	_spoke += 1
	act({"a": "dit", "t": t, "q": q, "i": i})


func _pick_ui(title: String, cb: Callable) -> void:
	## Une carte par personne : son portrait, sa couleur, son nom.
	var l := keys().filter(func(o: String) -> bool: return o != my_key())
	var cols := 4 if l.size() <= 8 else 6
	var p := _panel(cols * 168.0 + 40.0, 100.0 + ceilf(l.size() / float(cols)) * 150.0, 0.56)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var t_ := Style.label(title, 32, Style.NUIT, Style.F_TITRE)
	t_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t_)
	var g := GridContainer.new()
	g.name = "Cartes"
	g.columns = cols
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for key: String in l:
		var c := CarteJoueur.make(self, key)
		c.picked.connect(cb.bind(key))
		g.add_child(c)


# --- le vote ------------------------------------------------------------------------------------------------------------------------------------------------

func _plan_vote() -> void:
	_turns.clear()
	if boss:
		for n in pals.size():
			_turns["b%d" % n] = [randf_range(2.0, 9.0), 0]


func _bot_votes(key: String) -> void:
	if votes.has(key):
		return
	var q := ""
	if key == thief:
		q = _most_suspect(key)
	else:
		var saw := _witnessed(key)
		var best := -1.0
		for o: String in keys():
			if o == key:
				continue
			var s := float(accused.get(o, 0.0)) + (1.3 if o in saw else 0.0) + randf() * 1.4
			if s > best:
				best = s
				q = o
	if not alone():
		recess.tell({"e": "habitant", "b": key, "a": "vote", "q": q})
	_did(key, {"a": "vote", "q": q})


func _vote_ui() -> void:
	_pick_ui("Qui a volé le chapeau ?", func(q: String) -> void:
		_clear_ui()
		act({"a": "vote", "q": q})
		say("Tu as voté pour %s" % name_key(q), 1.8, Color("#ffe08a")))


func _reveal() -> void:
	## Le moment de vérité.
	thief = Protocole.text(verdict.get("v"), 12)
	var q := Protocole.text(verdict.get("q"), 12)
	var found := q == thief
	var b := body(thief)
	if not Protocole.yes(verdict.get("vol")):
		say("Aucun chapeau volé ! C'était %s, et il n'a pas osé" % name_key(thief), 3.6, Color("#b8f0c0"))
	elif found:
		say("Trouvé ! C'était %s" % name_key(thief), 3.6, Color("#ffe08a"))
		Son.play("bravo", -4.0)
	else:
		say(("Ce n'était pas %s… " % name_key(q) if q != "" else "Personne n'est désigné… ") + "C'était %s !" % name_key(thief), 3.8, Color("#ffb0c0"))
		Son.play("refus", -6.0)
	for s: Array in stands:
		(s[1] as Node3D).visible = true
	if b is Copain:
		(b as Copain).mood("triste" if found else "rieur", 5.0)
		(b as Copain).hop(0.4)
	if thief == my_key():
		main.player.avatar.play_action("surprise" if found else "happy")
	elif found:
		main.player.avatar.play_action("hourra")
	if b:
		burst("etincelle", Vector3(at_of(thief).x, 1.0, at_of(thief).y), 12)


# --- le regard et l'affichage --------------------------------------------------------------------------------------------------------------------------------

func camera(delta: float) -> Array:
	if step_ == "soiree" or step_ == "alarme":
		return follow_me(delta, 6.2, 6.0, Vector2(4.4, 3.6), 48.0)
	if step_ == "verdict" and step_t > 0.4:
		var p := at_of(thief)
		if p.x < 900.0:
			return glide(Vector3(p.x * 0.5, 2.6, p.y + 4.4), Vector3(p.x, 0.9, p.y), 42.0, delta, 3.0)
	return glide(Vector3(0.9, 4.5, 4.6), Vector3(0.9, 0.6, -1.7), 46.0, delta, 3.0)


func tune() -> String:
	return "musee"


func left_by(id: int) -> void:
	votes.erase(str(id))
	places.erase(str(id))
	super(id)
	if boss and str(id) == thief and step_ in ["soiree", "alarme", "parole", "vote"]:
		# le voleur est parti : la manche s'arrête là
		_open_round(round_)


func lead() -> void:
	super()
	if thieves.size() < MANCHES:
		var l := keys()
		l.shuffle()
		while thieves.size() < MANCHES:
			thieves.append(l[thieves.size() % l.size()])
	_turns.clear()
	if step_ == "parole":
		_plan_talk()
	elif step_ == "vote":
		_plan_vote()


func _extra(pts: float, _l: Array) -> float:
	return pts


func _tags() -> void:
	if step_ in ["soiree", "parole", "verdict"]:
		_names(1.62)


func _paint() -> void:
	match step_:
		"soiree":
			_clock_plate(SOIREE - step_t, SOIREE, "Manche %d : vole un chapeau" % (round_ + 1) if i_steal() else "Missions : %d / %d" % [MISSIONS - todo.get(my_key(), []).size(), MISSIONS], 470.0)
			_hints()
		"parole":
			_clock_plate(PAROLE - step_t, PAROLE, "Qui était où ?", 430.0)
			_log()
		"vote":
			_clock_plate(VOTE - step_t, VOTE, "On vote ! %d / %d" % [votes.size(), keys().size()], 430.0)
		"verdict":
			_tally()
		"carte":
			pass
	if step_ in ["soiree", "verdict"]:
		_board("", 5)


func _hints() -> void:
	## Une flèche au bord de l'écran vers ma mission la plus proche.
	if i_steal():
		return
	var best := -1
	for i: int in todo.get(my_key(), []):
		if best < 0 or station(i).distance_to(me_at()) < station(best).distance_to(me_at()):
			best = i
	if best < 0 or station(best).distance_to(me_at()) < PRES:
		return
	var a := over_head(main.player.global_position + Vector3(0, 0.1, 0))
	var b := over_head(Interieur.ORIGIN + Vector3(station(best).x, 0.1, station(best).y))
	if a.x < -9000.0 or b.x < -9000.0:
		return
	var d := (b - a).normalized()
	var c := a + d * 92.0
	draw_colored_polygon(PackedVector2Array([c + d * 20.0, c + d.orthogonal() * 13.0, c - d.orthogonal() * 13.0]), Color(Style.SOLEIL, 0.92))


func _log() -> void:
	## Les dernières phrases, à gauche.
	var m := Style.safe_margins(self)
	var l := said.slice(-7)
	var px := Style.ts(20)
	var w := 470.0
	var h := px + 15.0
	var at := Vector2(m.x + 10.0, size.y - m.w - 16.0 - h * l.size())
	var me: Array = places.get(my_key(), [])
	if not l.is_empty():
		draw_style_box(Style.box(Color(Style.CREME, 0.90), 22, 0, 4), Rect2(at - Vector2(4, 8), Vector2(w, h * l.size() + 14.0)))
	for k in l.size():
		var c := Vector2(at.x + 20.0, at.y + h * (k + 0.5))
		draw_circle(c, 9.0, tint(l[k][0]), true, -1, true)
		draw_string(Style.F_TEXTE, Vector2(at.x + 38.0, c.y + px * 0.36), Langue.t(l[k][1]), HORIZONTAL_ALIGNMENT_LEFT, w - 54.0, px, Style.NUIT)
	if me.size() == 2 and not i_steal():
		var saw := _witnessed(my_key()).map(func(o: String) -> String: return name_key(o))
		_text(Style.F_FORT, "Tu as vu près du chapeau : %s" % ", ".join(saw) if not saw.is_empty() else "Tu n'as rien vu : écoute bien les autres", Vector2(size.x * 0.5 + 16.0, size.y - m.w - 20.0), 22, Color("#ffe08a"))


func _tally() -> void:
	## Combien de voix pour chacun.
	var n := Protocole.dict(verdict.get("n"))
	for key: String in n:
		var b := body(key)
		if b:
			_text(Style.F_TITRE, "%d voix" % Protocole.num(n[key], 0, 12), over_head(b.global_position + Vector3(0, 1.95, 0)), 26, Color("#ffe08a"))
