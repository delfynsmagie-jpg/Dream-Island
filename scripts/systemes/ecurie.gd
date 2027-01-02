class_name Ecurie
extends Systeme
## L'écurie : un poney que l'on soigne, et qui finit par nous porter ; des petits que l'on élève au biberon, et qui rejoignent la ferme une fois
## grands. Personne n'a jamais faim ni froid : un poney que l'on oublie boude un peu, et c'est tout.

const NOMS := ["Paprika", "Réglisse", "Caramel", "Biscuit", "Guimauve", "Tornade", "Praline", "Ficelle", "Domino", "Cannelle", "Muscade", "Pépin"]
const ROBES := ["Caramel", "Chocolat", "Crème", "Nuit", "Sable", "Brume"]
const COEURS := [6, 16, 32, 56, 90]
const MANGE := ["carotte", "pomme", "ble", "salade"]
const BROSSE := 2
## les petits : nom, prix, biberons avant d'être grand, ce qu'il devient
const PETITS := {
	"poussin": {"nom": "Poussin", "prix": 250, "repas": 2, "grand": "poule", "taille": 1.45, "cri": "piou", "desc": "Deux biberons de graines, et c'est une poule"},
	"agneau": {"nom": "Agneau", "prix": 700, "repas": 3, "grand": "mouton", "taille": 1.0, "cri": "bele", "desc": "Trois biberons, et c'est un mouton"},
	"poulain": {"nom": "Poulain", "prix": 2600, "repas": 5, "grand": "poney", "taille": 1.75, "cri": "hennit", "desc": "Cinq biberons, et c'est un poney que tu pourras monter"},
}
const NOMS_PETITS := ["Pompon", "Plume", "Bouton", "Miette", "Coton", "Pistache", "Câline", "Tartine", "Grelot", "Pâquerette", "Zébulon", "Mimosa"]

var _r := {}                         ## l'écurie affichée
var _shown := {}                     ## clé -> Bete
var _look := 0.0
var _whim := 3.0
var _hay := 0.0


# --- règles ------------------------------------------------------------------------------------------------------------------------

static func ponies() -> Array:
	return Annexes.keys_of("poney:")


static func kids() -> Array:
	return Annexes.keys_of("petit:")


static func row(k: String) -> Dictionary:
	return Annexes.store().get(k, {})


static func hearts(p: Dictionary) -> int:
	return COEURS.filter(func(n: int) -> bool: return int(p.get("a", 0)) >= n).size()


static func chosen() -> String:
	## Le poney que l'on monte : le dernier choisi, ou le premier.
	var k: String = Jeu.state.get("poney", "")
	return k if Annexes.store().has(k) else ("" if ponies().is_empty() else String(ponies()[0]))


static func rideable() -> bool:
	return chosen() != "" and hearts(row(chosen())) >= 1


static func coat(c: int) -> Array:
	var l: Array = Db.vehicules.poney["var"]
	return l[posmod(c, l.size())]


static func colors_of(k: String) -> Array:
	var r := row(k)
	match String(r.get("e", "poney")):
		"poussin":
			return ["#FFD85C", "#FFE58A", ""]
		"agneau":
			var l: Array = Ferme.fiche("mouton").robes
			return (l[posmod(int(r.c), l.size())] as Array).slice(1)
	var c := coat(int(r.get("c", 0)))
	return [c[0], c[1], c[2] if not r.has("e") else ""]


static func meal() -> String:
	## Ce que l'on a de moins cher et qu'il aime.
	for id: String in MANGE:
		if Jeu.total(id) > 0:
			return id
	return ""


static func take_in(k: String, c: int, name_: String) -> String:
	## Le premier poney arrive tout seul, avec l'écurie. « » si tout va bien, sinon la raison.
	var why := Compagnons.name_error(name_)
	if why == "":
		Annexes.store()[k] = {"c": c, "n": name_.strip_edges(), "a": 0, "m": -9, "b": -9, "k": -9}
		Jeu.stat("poneys")
		Jeu.set_flag("poney")
	return why


static func feed(k: String) -> int:
	## Un repas. Rend les points d'amitié gagnés : trois pour le premier du moment, un pour le second, puis il n'a plus faim (-1).
	var r := row(k)
	if int(r.get("m", -9)) != Clock.tour:
		r["m"] = Clock.tour
		r["r"] = 0
	if int(r.get("r", 0)) >= 2:
		return -1
	r["r"] = int(r.get("r", 0)) + 1
	var n := 3 if int(r.r) == 1 else 1
	r["a"] = int(r.get("a", 0)) + n
	Jeu.stat("repas_poney")
	return n


static func brush(k: String) -> int:
	var r := row(k)
	if int(r.get("b", -9)) == Clock.tour:
		return 0
	r["b"] = Clock.tour
	r["a"] = int(r.get("a", 0)) + BROSSE
	Jeu.stat("brossages")
	return BROSSE


static func pat(k: String) -> int:
	var r := row(k)
	if int(r.get("k", -9)) == Clock.tour:
		return 0
	r["k"] = Clock.tour
	r["a"] = int(r.get("a", 0)) + 1
	return 1


static func why_no_kid(e: String) -> String:
	## Pourquoi ne peut-on pas accueillir ce petit ? « » si l'on peut.
	if Annexes.free_key("petit:", Annexes.PETITS) == "":
		return "Deux petits à la fois, pas plus : ils ont besoin de toi"
	if e == "poulain" and ponies().size() + kids().filter(func(k: String) -> bool: return row(k).e == "poulain").size() >= Annexes.PONEYS:
		return "Il y a déjà trois poneys, c'est le maximum"
	if not Jeu.creative() and int(Jeu.state.songes) < int(PETITS[e].prix):
		return "Il te manque %s" % Besoins.coins(int(PETITS[e].prix) - int(Jeu.state.songes))
	return ""


static func adopt_kid(e: String, c: int, name_: String) -> String:
	var why := why_no_kid(e)
	if why == "":
		why = Compagnons.name_error(name_)
	if why != "":
		return why
	if not Jeu.creative():
		Jeu.spend(int(PETITS[e].prix))
	Annexes.store()[Annexes.free_key("petit:", Annexes.PETITS)] = {"e": e, "c": c, "n": name_.strip_edges(), "r": 0, "m": -9}
	Jeu.stat("petits")
	return ""


static func bottle(k: String) -> bool:
	## Un biberon par demi-heure : le temps de digérer.
	var r := row(k)
	if r.is_empty() or int(r.get("m", -9)) == Clock.tour or grown(k):
		return false
	r["m"] = Clock.tour
	r["r"] = int(r.get("r", 0)) + 1
	Jeu.stat("biberons")
	return true


static func grown(k: String) -> bool:
	var r := row(k)
	return not r.is_empty() and int(r.get("r", 0)) >= int(PETITS[r.e].repas)


static func new_home(k: String) -> String:
	## Où peut aller un petit devenu grand ? Un numéro de bâtiment de la ferme, une place de poney, ou « ».
	var r := row(k)
	if r.e == "poulain":
		return Annexes.free_key("poney:", Annexes.PONEYS)
	for id: String in Ferme.homes(PETITS[r.e].grand):
		if Ferme.room_left_in(id) > 0 and Ferme.count(PETITS[r.e].grand) < int(Ferme.LIMIT[PETITS[r.e].grand]):
			return id
	return ""


static func move_out(k: String) -> String:
	## Le petit est grand : il part vivre avec les siens. Rend sa nouvelle clé, « » s'il n'a pas encore de place.
	var r := row(k)
	var home := new_home(k) if grown(k) else ""
	if home == "":
		return ""
	Annexes.store().erase(k)
	Jeu.stat("grands")
	if r.e == "poulain":
		Annexes.store()[home] = {"c": int(r.c), "n": r.n, "a": COEURS[0], "m": -9, "b": -9, "k": -9}
		return home
	var kind: String = PETITS[r.e].grand
	var key := "%s:%d" % [home, Ferme.free_rank(home)]
	Ferme.store()[key] = {"e": kind, "c": int(r.c), "n": r.n, "a": Ferme.HEARTS[1], "j": Clock.tour, "p": 1}
	return key


# --- l'écurie posée sur l'île ------------------------------------------------------------------------------------------------------

func clear() -> void:
	_forget()


func _forget() -> void:
	for k: String in _shown:
		if is_instance_valid(_shown[k]):
			_shown[k].queue_free()
	_shown.clear()
	_r = {}


func refresh(k := "") -> void:
	## Quelque chose a changé, ici ou chez un ami.
	if k == "" or k.begins_with("poney:") or k.begins_with("petit:"):
		if is_instance_valid(_shown.get(k)):
			_shown[k].queue_free()
			_shown.erase(k)
		_look = 0.0


func world_ready() -> void:
	_look = 0.0
	if rideable() and Vehicules.store().a.has("poney"):
		Vehicules.store().a["poney"] = int(row(chosen()).c)


func tick(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.8
		var r := main.batiments.ready_node("ecurie") if not main.inside else _r
		if r.get("node") != _r.get("node"):
			_forget()
			_r = r
		if not _r.is_empty() and is_instance_valid(_r.get("node")):
			_settle()
	if _r.is_empty() or main.inside:
		return
	_whim -= delta
	_hay = maxf(0.0, _hay - delta)
	if _whim <= 0.0 and not _shown.is_empty():
		_whim = randf_range(2.5, 6.0)
		var any: Variant = _shown.values().pick_random()
		var b: Bete = any if is_instance_valid(any) else null      # une bête partie entre-temps ne se range plus dans une variable
		if is_instance_valid(b) and _hay <= 0.0:
			match randi() % 4:
				0:
					b.hop(1)
				1:
					b.joy = 0.7
				2:
					b.eating = not b.eating
				_:
					b.eating = false
	var near := main.player.pos2().distance_to(Vector2(_r.at.x, _r.at.z)) < 6.5
	for b: Bete in _shown.values().filter(func(x: Variant) -> bool: return is_instance_valid(x)):
		if near and not b.eating:
			b.look_at_point(main.player.global_position + Vector3(0, 1.0, 0))
		else:
			b.look_away()


func _settle() -> void:
	## Les poneys dans leurs stalles, la tête au-dessus de la porte ; les petits devant, au soleil.
	var riding: bool = main.player.ride.id == "poney"
	var want := {}
	var n := 0
	for k: String in ponies():
		if n < 3 and not (riding and k == chosen()):
			want[k] = [Vector3([-2.08, 0.0, 2.08][n], 0.06, 1.42), 0.0, "poney", 2.7]
		n += 1
	var i := 0
	for k: String in kids():
		want[k] = [[Vector3(0.95, 0.03, 2.95), Vector3(-0.85, 0.03, 3.05)][i % 2], [0.5, -0.45][i % 2], {"agneau": "mouton"}.get(row(k).e, row(k).e), float(PETITS[row(k).e].taille) * (1.0 + 0.10 * int(row(k).get("r", 0)))]
		i += 1
	for k: String in _shown.keys():
		if not want.has(k) or not is_instance_valid(_shown[k]) or _shown[k].espece != want[k][2]:
			if is_instance_valid(_shown[k]):
				_shown[k].queue_free()
			_shown.erase(k)
	for k: String in want:
		var w: Array = want[k]
		if not _shown.has(k):
			var b := Bete.make(w[2], colors_of(k), 1.0)
			b.wool = 0.35
			(_r.node as Node3D).add_child(b)
			_shown[k] = b
		var b: Bete = _shown[k]
		b.position = w[0]
		b.rotation.y = w[1]
		b.scale = Vector3.ONE * float(w[3])
		var asleep: bool = not Clock.is_between(6.5, 22.0) and k.begins_with("petit:")
		b.pose = Bete.Pose.DORT if asleep else Bete.Pose.DEBOUT


# --- ce que l'on y fait ------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"poney":
			_open_pony()
		"bebes":
			_open_kids()
		_:
			return false
	return true


func _may() -> bool:
	## Chez un ami, on caresse. Le reste lui appartient.
	return Jeu.right() >= Protocole.Droit.CONSTRUIRE


func _open_pony() -> void:
	var k := chosen()
	if k == "":
		if not _may():
			main.hud.toast("La stalle est encore vide", Style.icon("patte"))
			return
		main._narrate(["Un poney passe la tête par-dessus la porte. Il n'était pas là ce matin.", "Il a trouvé l'écurie tout seul. Il a l'air de la trouver à son goût. Comment s'appelle-t-il ?"], func(_k: int) -> void: _name_pony("poney:0"))
		return
	if not _may():
		await _pat(k)
		return
	var r := row(k)
	var h := hearts(r)
	var p := ChoixPanel.new(String(r.n), "%d cœur%s sur 5. %s" % [h, "s" if h > 1 else "", "Il te laisse monter sur son dos." if h > 0 else "Soigne-le un peu : à un cœur, il te laissera monter."], Vector2(1060, 600))
	p.options.append(["Monter", "Il galope plus vite qu'une trottinette" if h > 0 else "Il n'a pas encore assez confiance", "poney", func() -> void: _mount(k), h > 0, Style.MENTHE])
	var food := meal()
	var full: bool = int(r.get("m", -9)) == Clock.tour and int(r.get("r", 0)) >= 2
	var what: String = "Une friandise" if food == "" else Db.item_name(food)
	p.options.append(["Lui donner à manger", "Il n'a plus faim. Il aura de nouveau un creux dans %s" % Clock.after() if full else ("%s, il adore" % what if food != "" or Jeu.creative() else "Il faut une carotte, une pomme, du blé ou de la salade"), Db.icon(food) if food != "" else Style.icon("manger"), func() -> void: _feed(k), not full and (food != "" or Jeu.creative()), Style.PECHE])
	var brushed: bool = int(r.get("b", -9)) == Clock.tour
	p.options.append(["Le brosser", "Il brille déjà" if brushed else "Il ferme les yeux quand on passe derrière les oreilles", "brosse", func() -> void: _brush(k), not brushed, Style.CIEL])
	p.options.append(["Le caresser", "Entre les deux yeux, c'est là qu'il préfère", "coeur", func() -> void: _pat(k), true, Style.CORAIL])
	p.options.append(["Son nom et sa robe", "Six robes, et des rênes assorties", "palette", func() -> void: _name_pony(k), true, Style.LAVANDE])
	if ponies().size() > 1:
		p.options.append(["Un autre poney", "Ils sont %d à t'attendre" % ponies().size(), "echange", _choose_pony, true, Style.SOLEIL])
	main._open_panel(p)


func _choose_pony() -> void:
	var p := ChoixPanel.new("Avec qui ?", "Celui que tu choisis est celui que tu montes.")
	for k: String in ponies():
		var r := row(k)
		p.options.append([String(r.n), "%d cœur%s sur 5" % [hearts(r), "s" if hearts(r) > 1 else ""], "poney", func() -> void:
			Jeu.state["poney"] = k
			if Vehicules.store().a.has("poney"):
				Vehicules.store().a["poney"] = int(r.c)
			main.save()
			_open_pony(), true, Style.MENTHE if k == chosen() else Style.LAVANDE])
	main._open_panel(p)


func _name_pony(k: String) -> void:
	Son.play("ui_ouvrir", -6.0)
	var p := PoneyPanel.new(k)
	p.adopted.connect(func() -> void:
		refresh(k)
		_look = 0.0
		if Vehicules.store().a.has("poney") and k == chosen():
			Vehicules.store().a["poney"] = int(row(k).c)
		Son.play("hennit", -4.0)
		main.fx.burst("coeur", _front(Vector3(-1.4, 1.3, 2.4)), 9)
		main.share.hurry()
		main.save()
		main.goals.check_all()
		main._refresh_goal())
	main._open_panel(p)


func _front(p: Vector3) -> Vector3:
	if _r.is_empty():
		return main.player.global_position
	var q := main.batiments.spot("ecurie", p.x, p.z)
	return Vector3(q.x, float(_r.at.y) + p.y, q.y)


func _begin(k: String) -> Bete:
	main._busy = true
	main.player.locked = true
	var b: Bete = _shown.get(k) if is_instance_valid(_shown.get(k)) else null
	if is_instance_valid(b):
		main.player.face_toward(b.global_position)
	return b


func _finish(k: String, points: int, before: int) -> void:
	## Les cœurs s'envolent ; au premier, il nous laisse monter.
	var r := row(k)
	var b: Bete = _shown.get(k) if is_instance_valid(_shown.get(k)) else null
	if is_instance_valid(b):
		main.fx.burst("coeur", b.global_position + Vector3(0, 1.5, 0), 3 + points * 2)
		b.joy = 1.0
	if hearts(r) > before:
		Son.play("coeur", -4.0)
		if before == 0:
			_first_ride(r)
		else:
			main.news.push("%s t'aime encore plus" % r.n, Style.icon("coeur"), [[Style.icon("coeur"), "%d cœurs sur 5" % hearts(r)]], Style.PECHE)
	main.share.hurry()
	main.save()
	main.goals.check_all()
	await main._wait(0.45)
	main._free()


func _first_ride(r: Dictionary) -> void:
	Vehicules.store().a["poney"] = int(r.c)
	Jeu.exploit.emit("v", "poney", int(r.c))
	Jeu.gain(Jeu.share(0.06, 30))
	Son.play("bravo", -3.0)
	main.news.push("%s te laisse monter !" % r.n, Style.icon("poney"), [[Style.icon("poney"), "Touche « Monter », ou le bouton des véhicules, partout sur l'île"], [Style.icon("saut"), "Au galop, il saute les rivières"]], Style.MENTHE, 6.0)
	main.wheels.refresh_button()


func _feed(k: String) -> void:
	var food := meal()
	if food == "" and not Jeu.creative():
		return
	var b := _begin(k)
	main.player.avatar.play_action("give")
	await main._wait(0.45)
	var before := hearts(row(k))
	if not Jeu.creative():
		Jeu.use(food, 1)
		main._float_icon(Db.icon(food), main.player.global_position + Vector3(0, 1.2, 0))
	var n := feed(k)
	if is_instance_valid(b):
		b.eating = true
		_hay = 2.4
	Son.play("manger", -5.0)
	await main._wait(0.9)
	if is_instance_valid(b):
		b.eating = false
	Son.play("hennit", -7.0, 1.06)
	await _finish(k, maxi(n, 0), before)


func _brush(k: String) -> void:
	var b := _begin(k)
	var before := hearts(row(k))
	for n in 2:
		main.player.avatar.play_action("pickup")
		Son.play("semer", -7.0, 1.25 + 0.12 * n)
		await main._wait(0.38)
		if is_instance_valid(b):
			main.fx.burst("etincelle", b.global_position + Vector3(0, 1.2, 0.4), 5)
	await _finish(k, brush(k), before)


func _pat(k: String) -> void:
	var b := _begin(k)
	main.player.avatar.play_action("pickup")
	main.player.avatar.set_expression("content", 2.0)
	await main._wait(0.42)
	var before := hearts(row(k))
	if is_instance_valid(b):
		b.hop(1)
	Son.play("hennit", -8.0, 1.12)
	await _finish(k, pat(k) if _may() else 0, before)


func _mount(k: String) -> void:
	Jeu.state["poney"] = k
	if not Vehicules.store().a.has("poney"):
		_first_ride(row(k))
	Vehicules.store().a["poney"] = int(row(k).c)
	main.wheels.step_off()
	main.wheels.toggle("poney")
	_look = 0.0


# --- les petits --------------------------------------------------------------------------------------------------------------------

func _open_kids() -> void:
	if not _may():
		var k0 := "" if kids().is_empty() else String(kids()[0])
		if k0 == "":
			main.hud.toast("Pas de petit en ce moment", Style.icon("patte"))
		else:
			main.hud.toast("%s te regarde avec de grands yeux" % row(k0).n, Style.icon("patte"))
			_shown[k0].hop(1) if is_instance_valid(_shown.get(k0)) else null
		return
	var p := ChoixPanel.new("Les petits", "Un biberon par demi-heure, beaucoup de patience, et ils deviennent grands.", Vector2(1060, 600))
	for k: String in kids():
		var r := row(k)
		var f: Dictionary = PETITS[r.e]
		if grown(k):
			var ready := new_home(k) != ""
			p.options.append(["%s est grand !" % r.n, _where_to(r, ready), "etoile", func() -> void: _leave(k), ready, Style.SOLEIL])
		else:
			var fed: bool = int(r.get("m", -9)) == Clock.tour
			p.options.append(["Le biberon de %s" % r.n, "%s, %d sur %d. %s" % [f.nom, int(r.r), int(f.repas), "Il digère : le prochain dans %s" % Clock.after() if fed else "Il a faim !"], "biberon", func() -> void: _bottle(k), not fed, Style.PECHE])
	if kids().size() < Annexes.PETITS:
		p.options.append(["Accueillir un petit", "Un poussin, un agneau ou un poulain", "patte", _choose_kid, true, Style.MENTHE])
	main._open_panel(p)


static func _where_to(r: Dictionary, ready: bool) -> String:
	if r.e == "poulain":
		return "Il prend sa stalle, à côté des autres" if ready else "Il attend qu'une stalle se libère"
	if ready:
		return "Il rejoint %s de l'île" % ("le poulailler" if r.e == "poussin" else "la bergerie")
	return "Il lui faut une place dans %s" % ("un poulailler" if r.e == "poussin" else "une bergerie")


func _choose_kid() -> void:
	var p := ChoixPanel.new("Qui vient vivre ici ?", "Ils viennent d'une ferme tout au bout de la mer. Ils ont fait un long voyage, et ils ont faim.")
	for e: String in PETITS:
		var why := why_no_kid(e)
		var f: Dictionary = PETITS[e]
		p.options.append([f.nom if Jeu.creative() else "%s : %s" % [f.nom, Besoins.coins(int(f.prix))], f.desc if why == "" else why, Db.icon("bete_" + e), func() -> void: _name_kid(e), why == "", Style.LAVANDE])
	main._open_panel(p)


func _name_kid(e: String) -> void:
	Son.play("ui_ouvrir", -6.0)
	var p := PoneyPanel.new("", e)
	p.adopted.connect(func() -> void:
		_look = 0.0
		Son.play(PETITS[e].cri, -4.0)
		main.fx.burst("coeur", _front(Vector3(0.4, 0.8, 3.0)), 8)
		main.share.hurry()
		main.save()
		main.goals.check_all()
		main._refresh_goal())
	main._open_panel(p)


func _bottle(k: String) -> void:
	var b := _begin(k)
	main.player.avatar.play_action("give")
	await main._wait(0.45)
	if not bottle(k):
		main._free()
		return
	Son.play("boire", -5.0)
	if is_instance_valid(b):
		b.eating = true
		_hay = 2.2
	await main._wait(1.0)
	var r := row(k)
	if is_instance_valid(b):
		b.eating = false
		b.hop(2)
		main.fx.burst("coeur", b.global_position + Vector3(0, 0.7, 0), 6)
	Son.play(PETITS[r.e].cri, -5.0)
	if grown(k):
		main.news.push("%s est grand !" % r.n, Style.icon("etoile"), [[Style.icon("patte"), _where_to(r, new_home(k) != "")]], Style.SOLEIL, 5.0)
	else:
		main.hud.toast("%s a tout bu : %d sur %d" % [r.n, int(r.r), int(PETITS[r.e].repas)], Style.icon("biberon"))
	main.share.hurry()
	main.save()
	main.goals.check_all()
	_look = 0.0
	await main._wait(0.4)
	main._free()


func _leave(k: String) -> void:
	var r := row(k).duplicate()
	var at: Vector3 = _shown[k].global_position if is_instance_valid(_shown.get(k)) else main.player.global_position
	var to := move_out(k)
	if to == "":
		Son.play("refus", -8.0)
		return
	main.fx.burst("etoile", at + Vector3(0, 0.6, 0), 16)
	Son.play("bravo", -4.0)
	refresh(k)
	if r.e == "poulain":
		refresh(to)
	else:
		main.farm.refresh(to)
		main.farm.refresh_all()
	Jeu.gain(Jeu.share(0.05, 24))
	main.news.push("%s rejoint %s" % [r.n, {"poussin": "le poulailler", "agneau": "la bergerie", "poulain": "les poneys"}[r.e]], Style.icon("coeur"), [[Style.icon("patte"), "Il viendra te voir quand tu passeras"]], Style.PECHE, 5.0)
	main.share.hurry()
	main.save()
	main.goals.check_all()
	main._refresh_goal()
