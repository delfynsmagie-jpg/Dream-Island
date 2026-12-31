class_name Compagnons
extends Systeme
## Compagnons : de petits rêves que l'on adopte chez Brume. On choisit leur nom et leurs couleurs ; l'un d'eux nous suit
## partout, les autres vivent à la maison. Ils jouent, dorment, grandissent en amitié et flairent parfois quelque chose.
## Rien ne se perd si on les oublie : un compagnon n'a jamais faim ni de la peine, il est simplement content de nous revoir.
##
## Jeu.state.compagnons = {liste: [{e espèce, p pelage, v ventre, c collier, n nom, j jour d'arrivée, a amitié,
## jour, k caresses, b balles, r repas, t trouvailles (du jour)}], avec: rang de celui qui nous suit, ou -1}

const NAME_MAX := 12
const PER_DAY := {"k": 3, "b": 2, "r": 2}      ## ce qui compte pour l'amitié, à chaque tour : caresses, balles, repas
const HEARTS := 5
const SHOP := "jardinerie"
const NEST := Vector2(-1.62, 0.72)             ## le coin des compagnons, chez Brume
const CROISSANCE := [2, 4]                     ## cœurs qu'il faut à un dragon pour devenir jeune, puis grand
const SNIFF := [95.0, 210.0]                   ## secondes de promenade avant un flair : la première fois du jour, puis ensuite

static var kinds := []                         ## espèces, dans l'ordre du fichier : le réseau n'envoie que leur rang

var pet: Compagnon                             ## celui qui nous suit
var at_home: Array[Compagnon] = []             ## ceux qui sont restés à la maison, quand on y est
var pals := {}                                 ## numéro d'un ami -> son compagnon

var _inter: Interactable
var _pen: Node3D
var _pups: Array[Bete] = []
var _pup_t := 2.0
var _walked := 0.0
var _next := 95.0
var _find := {}                                ## flair en cours : {p, id, t, i}
var _carried := false                          ## notre dragon nous porte : il n'est plus derrière, il est dessous
var _game := false                             ## une balle est en l'air
var _look := []
var _grown_t := -1.0                           ## dans combien de temps on montre qu'il a grandi


# --- règles (sans affichage) -----------------------------------------------------------------------------------

static func store() -> Dictionary:
	return Jeu.state.get_or_add("compagnons", {"liste": [], "avec": -1})


static func all() -> Array:
	return store().liste


static func current() -> Dictionary:
	var k := int(store().get("avec", -1))
	return all()[k] if k >= 0 and k < all().size() else {}


static func fiche(kind: String) -> Dictionary:
	return Db.betes.especes.get(kind, {})


static func open_kinds() -> Array:
	## Espèces que Brume accueille à ce niveau.
	return Db.betes.especes.keys().filter(func(k: String) -> bool: return Jeu.open(Db.betes.especes[k].cle) and not Db.betes.especes[k].get("cadeau", false))


static func places() -> int:
	## Combien de compagnons peut-on avoir à ce niveau ?
	return Db.betes.places.filter(func(p: Array) -> bool: return Jeu.open(p[0])).size()


static func adopted_here() -> int:
	## Combien viennent du refuge ? Celui qui sort d'un œuf ne prend la place de personne.
	return all().filter(func(p: Dictionary) -> bool: return not fiche(p.e).get("cadeau", false)).size()


static func price() -> int:
	## Don demandé pour le prochain. Le premier est offert.
	if Jeu.creative():
		return 0
	return int(Db.betes.places[mini(adopted_here(), Db.betes.places.size() - 1)][1])


static func why_not() -> String:
	## Pourquoi ne peut-on pas adopter maintenant ? « » si l'on peut.
	var n := adopted_here()
	if n >= Db.betes.places.size():
		return "Ta maison est pleine de poils : %d compagnons, c'est le maximum." % n
	if n >= places():
		return "%s au niveau %d." % ["Les compagnons arrivent" if n == 0 else "Une nouvelle place s'ouvrira", int(Db.cles[Db.betes.places[n][0]])]
	if int(Jeu.state.songes) < price():
		return "Il te manque %s pour le refuge." % Besoins.coins(price() - int(Jeu.state.songes))
	return ""


static func name_error(n: String) -> String:
	n = n.strip_edges()
	if n == "":
		return "Il lui faut un nom"
	if n.length() > NAME_MAX:
		return "%d lettres au plus" % NAME_MAX
	return Filtre.refuse(n)


static func adopt(kind: String, fur: int, belly: int, collar: int, name_: String) -> String:
	## Accueille un compagnon. « » si c'est fait, sinon la raison.
	var why := why_not()
	if why == "" and kind not in open_kinds():
		why = "Ce compagnon n'est pas encore arrivé chez Brume."
	if why == "":
		why = name_error(name_)
	if why != "":
		return why
	var cost := price()
	if cost > 0:
		Jeu.spend(cost)
	_add(kind, fur, belly, collar, name_)
	return ""


static func welcome_gift(kind: String, fur: int, belly: int, collar: int, name_: String) -> String:
	## Un compagnon offert par l'histoire (l'œuf de la grotte) : pas de don, pas de place à trouver.
	var why := name_error(name_)
	if why == "":
		_add(kind, fur, belly, collar, name_)
	return why


static func _add(kind: String, fur: int, belly: int, collar: int, name_: String) -> void:
	all().append({"e": kind, "p": clampi(fur, 0, Db.betes.pelages.size() - 1), "v": clampi(belly, 0, Db.betes.ventres.size() - 1), "c": clampi(collar, 0, Db.betes.colliers.size() - 1), "n": name_.strip_edges(), "j": Clock.today(), "a": 0})
	store()["avec"] = all().size() - 1
	Jeu.stat("compagnons")
	Jeu.gain(Jeu.share(0.05, 20))


static func colors_of(p: Dictionary) -> Array:
	## Pelage, ventre, puis collier (« » : sans collier).
	return [Db.betes.pelages[clampi(int(p.get("p", 0)), 0, Db.betes.pelages.size() - 1)][1], Db.betes.ventres[clampi(int(p.get("v", 0)), 0, Db.betes.ventres.size() - 1)][1], Db.betes.colliers[clampi(int(p.get("c", 0)), 0, Db.betes.colliers.size() - 1)][1]]


static func grows(p: Dictionary) -> bool:
	## Les dragons grandissent. Les autres sont déjà grands dans leur tête.
	return fiche(p.get("e", "")).has("grandit")


static func stage(p: Dictionary) -> int:
	## 0 tout petit, 1 jeune, 2 grand : il porte son ami sur son dos. L'affection fait grandir, pas l'horloge.
	return 0 if not grows(p) else CROISSANCE.filter(func(n: int) -> bool: return hearts(p) >= n).size()


static func kind_of(p: Dictionary) -> String:
	return fiche(p.e).grandit if stage(p) == 2 else String(p.e)


static func size_of(st: int) -> float:
	return [1.0, 1.4, 1.75][clampi(st, 0, 2)]


static func mount_of() -> Dictionary:
	## Le grand dragon qui nous porte : celui qui nous suit, sinon le premier à avoir grandi.
	if stage(current()) == 2:
		return current()
	for p: Dictionary in all():
		if stage(p) == 2:
			return p
	return {}


static func saddle(p: Dictionary) -> int:
	## Sa ligne dans la fiche du dragon (data/vehicules.json).
	return maxi(0, (Db.vehicules.dragon.bete as Array).find(fiche(p.e).get("grandit", "")))


static func wears(p: Dictionary) -> Array:
	## Son chapeau et sa cape, « » s'il n'en porte pas.
	return [String(p.get("h", "")), String(p.get("k2", ""))]


static func hearts_of(points: int) -> int:
	return Db.betes.coeurs.filter(func(n) -> bool: return points >= int(n)).size()


static func hearts(p: Dictionary) -> int:
	return hearts_of(int(p.get("a", 0)))


static func best_hearts() -> int:
	return all().reduce(func(m: int, p: Dictionary) -> int: return maxi(m, hearts(p)), 0)


static func today(p: Dictionary) -> Dictionary:
	## Les compteurs repartent de zéro à chaque tour.
	if int(p.get("jour", -1)) != Clock.tour:
		p["jour"] = Clock.tour
		for k: String in ["k", "b", "r", "t"]:
			p[k] = 0
	return p


static func care(p: Dictionary, what: String, points: int) -> int:
	## Un moment passé ensemble : points gagnés, zéro quand le compte du jour y est.
	today(p)
	p[what] = int(p[what]) + 1
	if int(p[what]) > int(PER_DAY[what]):
		return 0
	p["a"] = int(p.get("a", 0)) + points
	return points


static func eats(kind: String, item: String) -> int:
	## 2 : il adore, 1 : il veut bien, 0 : non merci.
	var f := fiche(kind)
	var it: Dictionary = Db.items.get(item, {})
	if f.is_empty() or it.is_empty():
		return 0
	if item in f.aime:
		return 2
	return 1 if it.type in f.mange and (it.type in ["fleur", "poisson"] or it.get("mangeable", true)) and int(it.get("valeur", 0)) < 500 else 0


static func finds_left(p: Dictionary) -> int:
	## Flairs encore possibles aujourd'hui : un, puis un de plus tous les deux cœurs.
	@warning_ignore("integer_division")
	return 1 + hearts(p) / 2 - int(today(p).t)


static func sniff_out(p: Dictionary, r: RandomNumberGenerator) -> String:
	## Ce qu'il déniche, selon son espèce et son amitié.
	var pool := []
	var sum := 0
	for t: Array in fiche(p.e).trouve:
		if hearts(p) >= int(t[2]) and Db.items.has(t[0]):
			pool.append(t)
			sum += int(t[1])
	var k := r.randi_range(1, maxi(1, sum))
	for t: Array in pool:
		k -= int(t[1])
		if k <= 0:
			return t[0]
	return "branche"


# --- allure envoyée aux amis -------------------------------------------------------------------------------------

static func _ranks() -> Array:
	if kinds.is_empty():
		kinds = Db.betes.especes.keys()
	return kinds


static func dressed(l: Dictionary) -> Dictionary:
	## La tenue, et le compagnon qui suit : [espèce, pelage, ventre, collier]. Son nom reste sur ce téléphone.
	var out := l.duplicate()
	if Jeu.in_town() or l.get("top", []).is_empty() or l.top[0] != Motifs.TEE:
		out.erase("motif")                   # en ville, un dessin reste sur ce téléphone
		out.erase("motif_p")
	var p := current()
	if not p.is_empty():
		out["compagnon"] = [_ranks().find(p.e), int(p.p), int(p.v), int(p.c), stage(p), Atifer.rank(wears(p)[0]), Atifer.rank(wears(p)[1])]
	return out


static func clean_look(v: Variant) -> Array:
	var a := Protocole.list(v, 7)
	if a.size() < 4:
		return []
	while a.size() < 7:
		a.append(0)
	var k := Protocole.num(a[0], -1, 99, -1)
	if k < 0 or k >= _ranks().size():
		return []
	return [k, Protocole.num(a[1], 0, Db.betes.pelages.size() - 1), Protocole.num(a[2], 0, Db.betes.ventres.size() - 1), Protocole.num(a[3], 0, Db.betes.colliers.size() - 1),
		Protocole.num(a[4], 0, 2) if Db.betes.especes[_ranks()[k]].has("grandit") else 0, Protocole.num(a[5], 0, Atifer.TOUS.size()), Protocole.num(a[6], 0, Atifer.TOUS.size())]


# --- sur l'île et dans les pièces ----------------------------------------------------------------------------------

func _setup() -> void:
	_inter = Interactable.make("compagnon", Vector3.ZERO, 0.01, "Câliner", "patte", {}, -3)
	_inter.enabled = false
	Jeu.level_up.connect(func(_l: int) -> void: _welcome())


func clear() -> void:
	_drop_find()
	for c in at_home:
		c.queue_free()
	at_home.clear()
	if pet:
		_listen(false)
		pet.queue_free()
		pet = null
	for id in pals.keys():
		_forget_pal(id)
	_drop_pen()


func world_ready() -> void:
	_welcome()
	bring()


func room_ready(r: Interieur) -> void:
	_drop_find()
	bring()
	_drop_pen()
	if r.lieu == SHOP:
		_build_pen(r)
	if r.lieu.begins_with("maison:") and Jeu.own():
		_settle_home(r)


func room_left() -> void:
	for c in at_home:
		c.queue_free()
	at_home.clear()
	_drop_pen()
	if not main.inside:
		bring()


func _welcome() -> void:
	## Au niveau qui ouvre les compagnons, Brume écrit : trois petits dorment dans son panier.
	if not Jeu.state.started or not Jeu.own() or Jeu.loose() or Jeu.flag("lettre_compagnon") or not Jeu.open("compagnon") or not Jeu.flag("rencontre_aubin"):
		return
	Jeu.set_flag("lettre_compagnon")
	if all().is_empty():
		Courrier.deliver("brume", "Trois petits dans un panier", "Bonjour,\n\nCe matin, il y avait un panier devant ma porte. Dedans, trois petits rêves, tout ronds, tout endormis : un chiot, un chaton et un lapin. Ils ne sont à personne, et ils cherchent quelqu'un.\n\nViens les voir à la jardinerie quand tu veux. Ils n'ont pas l'air pressés.\n\nBrume", "biscuit_os", 3)


func bring() -> void:
	## Montre le compagnon qui nous suit, là où l'on est.
	if pet:
		_listen(false)
		pet.queue_free()
		pet = null
	var p := current()
	if p.is_empty() or main.mode in [Main.Mode.TITRE, Main.Mode.CREATION] and not Jeu.state.started or main.inside and main.room is LieuSpecial:
		return                           # ni sur une piste de rollers, ni au milieu des ombres : il attend dehors
	var k := size_of(stage(p))
	pet = Compagnon.make(kind_of(p), colors_of(p), main.player, main.room.walk if main.inside else main.walk, main.fx, true, minf(k, 1.15) if main.inside else k)
	Atifer.dress(pet.bete, wears(p))
	main.add_child(pet)
	pet.rejoin(false)
	_listen(true)


func _listen(on: bool) -> void:
	## Le compagnon se caresse : une action discrète, seulement quand on s'est arrêté.
	main.inter.remove(_inter)
	if main.room:
		main.room.inter.remove(_inter)
	if on:
		_inter.enabled = true
		(main.room.inter if main.inside else main.inter).add(_inter, true)
		_inter.label = "Câliner %s" % current().get("n", "")


func refresh() -> void:
	## Nom, collier ou choix du compagnon changés : tout le monde le voit.
	bring()
	if main.inside and main.room.lieu.begins_with("maison:") and Jeu.own():
		_settle_home(main.room)
	main.share.show_look()


func _settle_home(r: Interieur) -> void:
	## Ceux qui ne nous suivent pas vivent dans le salon : ils s'y promènent, et dorment la nuit dans leurs paniers.
	for c in at_home:
		c.queue_free()
	at_home.clear()
	if r.lieu != "maison:salon":
		return
	var beds := []
	for id: String in r.poses.store:
		if Db.items.has(r.poses.store[id].i) and Db.items[r.poses.store[id].i].has("dodo"):
			beds.append(r.poses.store[id])
	var here := int(store().get("avec", -1))
	var o := Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	for k in all().size():
		if k == here:
			continue
		var p: Dictionary = all()[k]
		var c := Compagnon.make(kind_of(p), colors_of(p), main.player, r.walk, main.fx, false, minf(size_of(stage(p)), 1.15))
		Atifer.dress(c.bete, wears(p))
		main.add_child(c)
		var at := o
		for t in 24:
			var q := o + Vector2.from_angle(hash(p.n) % 628 * 0.01 + t * 2.4) * (0.5 + 0.07 * t)
			if not r.walk.blocked(q, 0.2):
				at = q
				break
		c.live_at(at)
		c.place(at, Vector2.from_angle(k * 1.7))
		if not beds.is_empty():
			var b: Dictionary = beds.pop_front()
			c.bed = o + Vector2(b.x, b.z)
			c.bed_y = 0.12
			if not Clock.is_between(7.0, 21.0):
				c.global_position = Vector3(c.bed.x, c.bed_y, c.bed.y)
				c.bete.pose = Bete.Pose.DORT
				c.bete.settle()
		c.set_meta("rang", k)
		at_home.append(c)


func _process(delta: float) -> void:
	_follow_pals()
	_pen_life(delta)
	if pet == null:
		return
	# caché quand son maître l'est (écran d'accueil, scène, dialogue où il gênerait la caméra)
	var carried: bool = main.player.ride.id == "dragon" and mount_of() == current()      # c'est lui, sous la selle
	if carried != _carried:
		_carried = carried
		pet.process_mode = Node.PROCESS_MODE_DISABLED if carried else Node.PROCESS_MODE_INHERIT
		if not carried:
			pet.rejoin(false)
	pet.visible = not carried and main.player.visible and main.mode not in [Main.Mode.TITRE, Main.Mode.CREATION, Main.Mode.CHARGEMENT]
	if main.mode == Main.Mode.DIALOGUE and pet.state == Compagnon.Etat.SUIT:
		pet.hold = 0.3
		pet.bete.pose = Bete.Pose.ASSIS


func tick(delta: float) -> void:
	if pet == null:
		return
	var pl := main.player
	_inter.pos = pet.global_position
	var called: bool = main.pending == _inter
	if _grown_t >= 0.0:
		_grown_t -= delta
		if _grown_t < 0.0:
			_grow_up()
	var calm: bool = pet._still > 0.7 and not pl.sitting and pl.ride.id == "" and not pl.swimming
	_inter.radius = 1.35 if called or calm and not _game and _find.is_empty() else 0.01
	if called:
		pet.hold = 0.5
	_track(delta)


# --- compagnons des amis ----------------------------------------------------------------------------------------------

func _follow_pals() -> void:
	var seen := {}
	for id in main.share.friends:
		var a: Ami = main.share.friends[id].get("noeud")
		if a == null or not a.visible or main.mode == Main.Mode.TITRE:
			continue
		var l: Array = a.look.get("compagnon", [])
		if l.size() != 7 or a.ride.id == "dragon" and int(l[4]) == 2 or a.global_position.distance_to(main.player.global_position) > 34.0:
			continue
		seen[id] = true
		var where: WalkMap = main.room.walk if main.inside else main.walk
		var c: Compagnon = pals.get(id)
		if c and (c.get_meta("allure") != l or c.walk != where):
			_forget_pal(id)
			c = null
		if c == null:
			var kind: String = _ranks()[int(l[0])]
			c = Compagnon.make(kind if int(l[4]) < 2 else String(fiche(kind).get("grandit", kind)), colors_of({"p": l[1], "v": l[2], "c": l[3]}), a, where, main.fx, false, minf(size_of(int(l[4])), 1.15) if main.inside else size_of(int(l[4])))
			Atifer.dress(c.bete, [Atifer.name_of(int(l[5])), Atifer.name_of(int(l[6]))])
			c.set_meta("allure", l.duplicate())
			main.add_child(c)
			c.rejoin(false)
			pals[id] = c
	for id in pals.keys():
		if not seen.has(id):
			_forget_pal(id)


func _forget_pal(id: int) -> void:
	if pals.has(id):
		pals[id].queue_free()
		pals.erase(id)


# --- câlins, repas et balle ---------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"compagnon":
			_cuddle()
		"flair":
			_dig_up()
		"refuge":
			_open_nest()
		_:
			return false
	return true


func extras(i: Interactable) -> Array:
	if i.kind != "compagnon":
		return []
	var out := [["repas_ami", "Donner à manger", "manger"]]
	if not main.inside:
		out.push_front(["balle_ami", "Lancer la balle", "balle"])
	return out


func second(_i: Interactable, kind: String) -> bool:
	match kind:
		"balle_ami":
			_throw()
		"repas_ami":
			_choose_meal()
		_:
			return false
	return true


func _cry(db := -5.0) -> void:
	var p := current()
	if not p.is_empty():
		Son.play(fiche(p.e).cri, db, float(fiche(p.e).get("ton", 1.0)) * (1.0 + (hash(p.n) % 15 - 7) * 0.012))


func _more(points: int) -> void:
	## Cœurs qui s'envolent, et bonne nouvelle quand un cœur se remplit.
	if pet == null:
		return
	var p := current()
	main.fx.burst("coeur", pet.global_position + Vector3(0, pet.bete.height() + 0.1, 0), 4 + points * 2)
	var h := hearts(p)
	if points > 0 and h > hearts_of(int(p.a) - points):
		Son.play("coeur", -4.0)
		main.news.push("%s t'aime encore plus fort" % p.n, Style.icon("coeur"), [[Style.icon("coeur"), "%d cœur%s sur %d" % [h, "s" if h > 1 else "", HEARTS]]] + ([[Style.icon("patte"), "Il peut flairer plus souvent"]] if h % 2 == 0 else [[Style.icon("etoile"), "Il connaît de nouvelles cachettes"]]), Style.PECHE)
		Jeu.gain(Jeu.share(0.03, 12))
	if stage(p) > int(p.get("s", 0)):
		_grown_t = 3.2                   # la bonne nouvelle du cœur d'abord, puis la grande surprise
	main.save()


func _grow_up() -> void:
	## Il a grandi : une lumière, un nuage d'étincelles, et le voilà plus grand. La deuxième fois, il nous porte.
	var p := current()
	if p.is_empty() or stage(p) <= int(p.get("s", 0)) or pet == null:
		return
	if main.mode != Main.Mode.JEU or main._busy or main.inside:
		_grown_t = 1.5                   # dehors, quand on a le temps de le regarder
		return
	p["s"] = stage(p)
	if stage(p) == 2:
		give_wings(p)                    # tout de suite : quoi qu'il arrive pendant la surprise, le dragon est bien à nous
	pet.hold = 2.0
	main.fx.burst("etoile", pet.global_position + Vector3(0, 0.6, 0), 26)
	Son.play("magie", -3.0)
	Settings.vibrate(60)
	await main._wait(0.35)
	if pet == null or current().is_empty():
		return
	refresh()
	if pet:
		pet.bete.hop(3)
		main.fx.burst("etincelle", pet.global_position + Vector3(0, 1.0, 0), 20)
	Jeu.stat("dragons_grandis")
	Jeu.gain(Jeu.share(0.08, 40))
	if stage(p) == 2:
		Son.play("bravo", -2.0)
		_shout("%s a grandi !" % p.n, "Maintenant, c'est lui qui te porte.")
		await main._wait(3.2)
		main.news.push("Un dragon à monter !", Style.icon("dragon"), [[Style.icon("dragon"), "Touche le bouton des véhicules, puis le dragon"], [Style.icon("goutte"), "Il vole au-dessus de l'eau, et galope sur l'herbe"]], Style.MENTHE, 8.0)
		main.wheels.refresh_button()
	else:
		main.news.push("%s grandit !" % p.n, Style.icon("dragon"), [[Style.icon("coeur"), "Plus tu l'aimes, plus il grandit"], [Style.icon("dragon"), "À %d cœurs, il pourra te porter" % CROISSANCE[1]]], Style.MENTHE, 6.0)
	main.nouvelles.write("%s a grandi" % p.n, "Il te porte sur son dos, partout sur l'île." if stage(p) == 2 else "Encore un peu d'affection, et il pourra te porter.", "dragon", "")
	main.goals.check_all()
	main.save()


func _shout(title: String, line: String) -> void:
	var f := Fanfare.new(title, line)
	main.layer.add_child(f)
	await main._wait(3.0)
	if is_instance_valid(f):
		f.leave()


static func give_wings(p: Dictionary) -> void:
	## Le dragon rejoint les montures. Il ne se vend pas, il ne se prête pas : c'est lui qui choisit.
	Vehicules.store().a["dragon"] = saddle(p)
	Jeu.exploit.emit("v", "dragon", saddle(p))


func _lost(mine: Compagnon) -> bool:
	## Plus de compagnon : la partie ou le lieu a changé pendant le geste. On s'arrête là, et le joueur reprend la main.
	if is_instance_valid(mine) and mine == pet and not current().is_empty():
		return false
	main._free()
	return true


func _cuddle() -> void:
	if pet == null:
		return
	var mine := pet
	main._busy = true
	main.player.locked = true
	pet.hold = 2.6
	pet.bete.pose = Bete.Pose.DEBOUT
	pet.bete.look_at_point(main.player.global_position + Vector3(0, 0.6, 0))
	pet.dir = (main.player.pos2() - pet.pos2()).normalized()
	main.player.face_toward(pet.global_position)
	main.player.avatar.play_action("pickup")
	main.player.avatar.set_expression("content", 2.0)
	await main._wait(0.42)
	if _lost(mine):
		return
	_cry()
	pet.bete.hop(2)
	var got := care(current(), "k", 1)
	Jeu.stat("caresses")
	_more(got)
	await main._wait(0.75)
	main._free()


func _choose_meal() -> void:
	## Ce que l'on a dans le sac et qu'il accepte, ses gourmandises d'abord.
	var p := current()
	var l := []
	for id: String in Db.items:
		var e := eats(p.e, id)
		if e > 0 and Jeu.total(id) > 0:
			l.append([id, e])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] if a[1] != b[1] else int(Db.items[a[0]].valeur) < int(Db.items[b[0]].valeur))
	if l.is_empty():
		Son.play("refus", -8.0)
		main.hud.toast("Rien dans ton sac pour %s. Il aime %s." % [p.n, _tastes(p.e)], Style.icon("manger"))
		return
	var panel := ChoixPanel.new("Le repas de %s" % p.n, "Il aime %s. Deux repas, et il a besoin de digérer une demi-heure." % _tastes(p.e))
	for x: Array in l.slice(0, 24):
		panel.options.append([Db.item_name(x[0]), "Il adore !" if x[1] == 2 else "Il veut bien goûter.", Db.icon(x[0]), func() -> void: _feed(x[0]), true, Style.PECHE if x[1] == 2 else Style.MENTHE])
	main._open_panel(panel)


static func _tastes(kind: String) -> String:
	var names: Array = fiche(kind).aime.slice(0, 3).map(func(id: String) -> String: return Db.with_article(id))
	return ", ".join(names.slice(0, -1)) + " et " + names[-1] if names.size() > 1 else names[0]


func _feed(item: String) -> void:
	var p := current()
	if pet == null or not Jeu.use(item, 1):
		return
	var mine := pet
	main._busy = true
	main.player.locked = true
	pet.busy(true)
	pet.bete.pose = Bete.Pose.DEBOUT
	pet.dir = (main.player.pos2() - pet.pos2()).normalized()
	main.player.face_toward(pet.global_position)
	main.player.avatar.play_action("give")
	await main._wait(0.5)
	if _lost(mine):
		return
	main._float_icon(Db.icon(item), pet.global_position + Vector3(0, 0.55, 0))
	pet.bete.eating = true
	Son.play("manger", -6.0)
	await main._wait(1.5)
	if _lost(mine):
		return
	pet.bete.eating = false
	var love := eats(p.e, item)
	var got := care(p, "r", 5 if love == 2 else 2)
	Jeu.stat("gateries")
	pet.bete.hop(3 if love == 2 else 1)
	_cry()
	_more(got)
	if got == 0:
		main.hud.toast("%s n'a plus faim, mais il a mangé quand même" % p.n, Style.icon("manger"))
	pet.busy(false)
	pet.hold = 0.8
	main._free()


func _throw() -> void:
	## La balle file, il court, il la rapporte. On reste libre de bouger pendant ce temps.
	if _game or pet == null:
		return
	var pl := main.player
	var to := Vector2.INF
	for r: float in [5.4, 4.6, 3.8, 3.0, 2.2]:
		for a: float in [0.0, 0.35, -0.35, 0.8, -0.8]:
			var q := pl.pos2() + pl.dir.rotated(a) * r
			if not main.walk.blocked(q, 0.22) and absf(main.walk.height(q.x, q.y) - pl.global_position.y) < 0.7 and main.walk.find_path(pet.pos2(), q).size() > 0:
				to = q
				break
		if to != Vector2.INF:
			break
	if to == Vector2.INF:
		Son.play("refus", -8.0)
		main.hud.toast("Pas assez de place ici pour lancer la balle", Style.icon("balle"))
		return
	_game = true
	main._busy = true
	pl.locked = true
	pl.dir = (to - pl.pos2()).normalized()
	pet.busy(true)
	pet.bete.pose = Bete.Pose.DEBOUT
	pet.bete.joy = 1.0
	pl.avatar.play_action("cast")
	await main._wait(0.42)
	var mine := pet
	var ball := MeshInstance3D.new()
	ball.mesh = Modeles.mesh("compagnie", "balle")
	ball.material_override = main.world.objet_mat
	main.add_child(ball)
	Son.play("lancer", -7.0)
	var a := pl.global_position + Vector3(0, 1.0, 0)
	var b := Vector3(to.x, main.walk.height(to.x, to.y) + 0.06, to.y)
	var fly := create_tween()
	fly.tween_method(func(k: float) -> void:
		if is_instance_valid(ball):
			ball.global_position = a.lerp(b, k) + Vector3(0, sin(k * PI) * 1.15, 0)
			ball.rotation.x = k * 9.0, 0.0, 1.0, 0.75)
	fly.tween_method(func(k: float) -> void:
		if is_instance_valid(ball):
			ball.global_position = b + Vector3(0, absf(sin(k * TAU)) * 0.16 * (1.0 - k), 0), 0.0, 1.0, 0.45)
	main._free()
	await main._wait(0.18)
	if not is_instance_valid(mine) or mine != pet:
		_end_game(ball)
		return
	_cry(-7.0)
	mine.go_to(to)
	mine.run_at(4.6)
	if not await _wait_pet(mine, to, 0.45, 5.0):
		_end_game(ball)
		return
	await main._wait(0.15)
	if not is_instance_valid(mine) or not is_instance_valid(ball):
		_end_game(ball)
		return
	ball.reparent(mine)
	ball.position = Vector3(0, mine.bete.height() * 0.60, float(mine.bete.infos.long) * mine.bete.scale.z * 0.62)
	Son.play("prise", -10.0)
	var back := pl.pos2() + (mine.pos2() - pl.pos2()).normalized() * 0.85
	mine.go_to(back)
	mine.run_at(3.6)
	await _wait_pet(mine, back, 0.5, 6.0)
	if is_instance_valid(mine) and mine == pet:
		var got := care(current(), "b", 2)
		Jeu.stat("balles")
		mine.bete.hop(2)
		_cry()
		_more(got)
		pl.avatar.set_expression("rieur", 2.5)
	_end_game(ball)


func _wait_pet(c: Compagnon, to: Vector2, near: float, longest: float) -> bool:
	## Attend que ce compagnon arrive ; faux s'il disparaît (on change de lieu) ou s'il traîne trop.
	var t := 0.0
	while is_instance_valid(c) and c == pet and t < longest:
		if c.pos2().distance_to(to) < near:
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return is_instance_valid(c) and c == pet


func _end_game(ball: Node3D) -> void:
	if is_instance_valid(ball):
		ball.queue_free()
	if pet:
		pet.busy(false)
	_game = false


# --- le flair : il a senti quelque chose --------------------------------------------------------------------------------------

func _track(delta: float) -> void:
	if not _find.is_empty():
		_find.t -= delta
		if _find.stage == "va" and pet.state != Compagnon.Etat.VA:
			_find.stage = "la"
			pet.busy(true)
			pet.bete.eating = true
			_find.i.enabled = true
		if _find.t <= 0.0 or main.player.pos2().distance_to(_find.p) > 13.0:
			_drop_find()                 # il laisse tomber : ce sera pour une autre fois
		elif _find.stage == "la" and fmod(_find.t, 3.0) < delta:
			pet.bubble.show_icon(Style.icon("surprise"), Style.CORAIL, 1.8)
			Son.play("renifle", -12.0)
		return
	if main.inside or Jeu.loose() or Jeu.in_town() or _game or main._busy or pet.state != Compagnon.Etat.SUIT or Jeu.guest() and Jeu.right() < Protocole.Droit.RAMASSER:
		return
	if main.player.speed > 0.5 and main.player.ride.id == "" and not main.player.swimming:
		_walked += delta
	if _walked < _next:
		return
	var p := current()
	if finds_left(p) <= 0:
		_walked = 0.0
		return
	var at := _spot()
	if at == Vector2.INF:
		_walked = _next - 6.0            # rien de convenable ici : il réessaiera un peu plus loin
		return
	_walked = 0.0
	_next = SNIFF[1] * randf_range(0.8, 1.3)
	var i := Interactable.make("flair", Vector3(at.x, main.walk.height(at.x, at.y), at.y), 1.5, "Regarder ce que %s a trouvé" % p.n, "patte", {}, 2)
	i.enabled = false
	main.inter.add(i, true)
	_find = {"p": at, "t": 45.0, "i": i, "stage": "va"}
	pet.bubble.show_icon(Style.icon("surprise"), Style.CORAIL, 2.6)
	_cry(-3.0)
	pet.go_to(at)
	pet.run_at(3.2)
	main.hud.toast("%s a senti quelque chose !" % p.n, Style.icon("patte"))


func _spot() -> Vector2:
	## Un coin de terre libre, à quelques pas, où l'on peut aller tous les deux.
	var o := main.player.pos2()
	for k in 14:
		var q := o + main.player.dir.rotated(randf_range(-1.5, 1.5)) * randf_range(2.0, 4.4)
		if main.walk.blocked(q, 0.45) or main.walk.floor_at(q.x, q.y) > -100.0 or absf(main.walk.height(q.x, q.y) - main.player.global_position.y) > 0.8:
			continue
		if main.walk.data.zone(q.x, q.y) == IslandData.Zone.CHEMIN or main.garden.covers(q.x, q.y):
			continue
		if main.walk.find_path(pet.pos2(), q).size() > 0:
			return q
	return Vector2.INF


func _drop_find() -> void:
	if _find.is_empty():
		return
	main.inter.remove(_find.i)
	_find = {}
	if pet:
		pet.bete.eating = false
		pet.bubble.hide_icon()
		pet.busy(false)


func _dig_up() -> void:
	## On regarde ensemble : la trouvaille sort de terre.
	if _find.is_empty() or pet == null:
		return
	var p := current()
	var at: Vector3 = _find.i.pos
	main._busy = true
	main.player.locked = true
	main.inter.remove(_find.i)
	main.player.face_toward(at)
	pet.bete.eating = true
	Son.play("creuser", -6.0)
	main.fx.burst("terre", at + Vector3(0, 0.1, 0), 9)
	await main._wait(0.5)
	main.fx.burst("terre", at + Vector3(0, 0.1, 0), 9)
	main.player.avatar.play_action("pickup")
	await main._wait(0.45)
	_find = {}
	if pet == null:
		main._free()
		return
	pet.bete.eating = false
	today(p)
	p["t"] = int(p.t) + 1
	p["a"] = int(p.a) + 1
	var r := RandomNumberGenerator.new()
	r.randomize()
	var id := sniff_out(p, r)
	var n := 1
	if Db.items[id].type in ["matiere", "plante"] and Db.rarity(id) == 0 or Db.items[id].type == "graine":
		n = r.randi_range(1, 3)
	var got := Jeu.add_item(id, n, true)
	Jeu.stat("flair")
	Jeu.discover(id)
	pet.busy(false)
	pet.hold = 1.6
	pet.bete.hop(2)
	_cry()
	main.fx.burst("etoile", at + Vector3(0, 0.3, 0), 10)
	Son.play("prise" if Db.rarity(id) < 2 else "bravo", -4.0)
	main._float_icon(Db.icon(id), at + Vector3(0, 0.5, 0))
	if got > 0:
		main.hud.toast("%s a déniché %s" % [p.n, Db.with_article(id) if n == 1 else "%s, %d fois" % [Db.item_name(id).to_lower(), n]], Db.icon(id))
	else:
		main.hud.toast("Ton sac est plein : %s a tout remis en terre" % p.n, Style.icon("sac_dos"))
	main.save()
	await main._wait(0.5)
	main._free()


func renew(_quiet := false) -> void:
	_walked = 0.0
	_next = SNIFF[0] * randf_range(0.7, 1.2)


# --- chez Brume : le coin des compagnons -----------------------------------------------------------------------------------------

func _build_pen(r: Interieur) -> void:
	_pen = Node3D.new()
	main.add_child(_pen)
	_pen.position = Interieur.ORIGIN + Vector3(NEST.x, 0, NEST.y)
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("compagnie", "parc")
	m.material_override = Modeles.objet()
	_pen.add_child(m)
	var at := Vector2(_pen.position.x, _pen.position.z)
	r.walk.add_circle(at.x, at.y, 0.98)
	r.walk.build_grid()
	var spots := [Vector3(-0.38, 0.105, -0.30), Vector3(0.36, 0.105, -0.34), Vector3(0.02, 0.105, 0.05), Vector3(0.48, 0.02, 0.36)]
	var list := open_kinds()
	if list.is_empty():
		list = Db.betes.especes.keys().slice(0, 3)
	for k in mini(list.size(), spots.size()):
		var f := fiche(list[k])
		var b := Bete.make(list[k], colors_of({"p": f.robe[0], "v": f.robe[1], "c": 0}), 0.86)
		_pen.add_child(b)
		b.position = spots[k]
		b.rotation.y = randf_range(-0.6, 0.6)
		b.pose = [Bete.Pose.DORT, Bete.Pose.ASSIS, Bete.Pose.COUCHE, Bete.Pose.ASSIS][k]
		b.settle()
		_pups.append(b)
	var i := Interactable.make("refuge", _pen.position + Vector3(0, 0.3, 0), 1.95, "Voir les compagnons", "patte", {}, 1)
	r.inter.add(i)


func _drop_pen() -> void:
	_pups.clear()
	if _pen:
		_pen.queue_free()
		_pen = null


func _pen_life(delta: float) -> void:
	if _pups.is_empty():
		return
	_pup_t -= delta
	var pl := main.player.global_position + Vector3(0, 0.7, 0)
	for b in _pups:
		if b.pose != Bete.Pose.DORT and pl.distance_to(b.global_position) < 3.2:
			b.look_at_point(pl)
		else:
			b.look_away()
	if _pup_t > 0.0:
		return
	_pup_t = randf_range(2.0, 4.5)
	var b: Bete = _pups.pick_random()
	b.pose = [Bete.Pose.ASSIS, Bete.Pose.COUCHE, Bete.Pose.DORT, Bete.Pose.DEBOUT].pick_random()
	if b.pose == Bete.Pose.DEBOUT:
		b.hop(2)


func menu(who: String) -> Array:
	if who != Habitants.keeper(SHOP) or Jeu.in_town() or not Jeu.open("compagnon"):
		return []
	var out := [{"t": "Je voudrais un compagnon", "vers": "action:compagnon"}]
	if Jeu.open("atours") and not all().is_empty():
		out.append({"t": "Je voudrais l'habiller", "vers": "action:atifer"})
	return out


func wardrobe(k := -1) -> void:
	## Chapeaux et capes. Sans compagnon, rien à habiller.
	if all().is_empty():
		return
	Son.play("ui_ouvrir", -6.0)
	var p := AtiferPanel.new(k)
	p.main_ = main
	main._open_panel(p)


func dialogue(n: String) -> bool:
	if n == "atifer":
		var p := AtiferPanel.new()
		p.main_ = main
		main.dialogue_panel(p, "Un chapeau, c'est comme une niche, mais pour les idées. Essaie-les, il ne mord pas.")
		return true
	if n != "compagnon":
		return false
	var why := why_not()
	if why != "":
		main.dlg.say_once(why, "content", "nod")
		main._show_node()
		return true
	main.dialogue_panel(_editor(), "Il a posé sa tête sur ta chaussure. C'est décidé, je crois.")
	return true


func _open_nest() -> void:
	var why := why_not()
	if why != "":
		Son.play("refus", -8.0)
		main.hud.toast(why, Style.icon("patte"))
		return
	Son.play("ui_ouvrir", -6.0)
	main._open_panel(_editor())


func open_gift(kind: String, done: Callable) -> void:
	## Un petit vient de naître : on lui choisit un nom et des couleurs. Fermer la fenêtre lui laisse les siennes.
	var p := CompagnonPanel.new(-1, kind)
	var had := all().size()
	p.closed.connect(func() -> void:
		if all().size() == had:
			var d := p.draft
			if Compagnons.welcome_gift(kind, int(d.p), int(d.v), int(d.c), String(d.n)) != "":
				Compagnons.welcome_gift(kind, int(d.p), int(d.v), int(d.c), {"baleineau": "Écume", "dragonnet": "Braise", "poulpe": "Ventouse"}.get(kind, "Merveille"))
		done.call()
		refresh()
		main.save()
		_introduce())
	main._open_panel(p)


func _editor() -> CompagnonPanel:
	var p := CompagnonPanel.new()
	p.adopted.connect(func() -> void:
		refresh()
		main.save()
		main._refresh_goal()
		_introduce.call_deferred())
	return p


func _introduce() -> void:
	## Première rencontre : il saute de joie à nos pieds.
	if pet == null:
		return
	var p := current()
	pet.bete.hop(3)
	pet.hold = 2.0
	_cry(-2.0)
	Son.play("bravo", -6.0)
	main.fx.burst("coeur", pet.global_position + Vector3(0, 0.6, 0), 12)
	main.news.push("%s est à toi, et tu es à lui" % p.n, picture(p), [[Style.icon("patte"), "Il te suit partout. Arrête-toi près de lui pour le câliner."], [Style.icon("balle"), "Dehors, tu peux lui lancer la balle."]], Style.PECHE, 4.4)


static func picture(p: Dictionary) -> Texture2D:
	## Sans couleurs, l'image habituelle de l'espèce ; avec, son vrai portrait.
	if p.is_empty():
		return Style.icon("patte")
	return Portraits.of(p) if p.has("p") else load("res://assets/icons/objets/bete_%s.png" % p.e)


func edit(k: int) -> void:
	## Changer son nom, ses couleurs ou son collier : quand on veut, gratuitement.
	if k < 0 or k >= all().size():
		return
	var p := CompagnonPanel.new(k)
	p.adopted.connect(func() -> void:
		refresh()
		main.save())
	main._open_panel(p)


static func choose(k: int) -> void:
	## Celui-ci nous accompagne ; -1 : tout le monde reste à la maison.
	store()["avec"] = clampi(k, -1, all().size() - 1)
