class_name Abysses
extends Systeme
## Plonger depuis son bateau : on descend dans les abysses, on y nage, on ramasse ce qui ne pousse que là. L'air est compté : un casque et
## des bouteilles, chez Boréal, permettent de rester plus longtemps. Quand il n'y en a plus, on remonte tout seul, sans rien perdre.
## Tout au fond attend un temple où l'on respire, avec son donjon (voir LieuTemple et DonjonMarin).

const SOUFFLE := 30.0                ## secondes, sans aucun équipement
const FAIBLE := 10.0                 ## en dessous, la barre rougit
const REPRISE := 14.0                ## secondes d'air reprises chaque seconde dans les bulles d'une cheminée
const PROFOND := 1.7                 ## il faut cette hauteur d'eau pour plonger
const PRISES := 16                   ## trouvailles posées au fond, à chaque demi-heure
const PERLES := 3                    ## huîtres pleines, à chaque demi-heure
const CASQUE := "casque_plongee"
const BOUTEILLES := ["bouteille_petite", "bouteille_moyenne", "bouteille_grande"]
const ALLURE := 1.34                 ## avec des palmes, on nage mieux au fond qu'à la surface
const ELAN := 4.6
const MONTE := 5.5                   ## en battant des pieds, on s'élève au plus de cela au-dessus du fond
const CLAIR := -9.0                  ## là où le fond n'est pas plus bas, on nage jusqu'à la surface
const AFFLEURE := LieuAbysses.SURFACE - 2.0      ## à cette hauteur, la tête sort de l'eau
const INSISTE := 3                   ## plus bas, il faut autant de battements de pieds tout en haut pour remonter

var ui: RespirationUi
var air := SOUFFLE
var _place: LieuAbysses
var _temple := false                 ## dans le temple, on respire
var _dive: Interactable
var _lift := 0.0
var _vy := 0.0
var _zone := -1
var _look := 0.0
var _puff := 0.0
var _beat := 0.0
var _busy := false
var _deepest := 0.0
var _ups := 0                        ## battements de pieds donnés alors que l'on ne peut pas monter plus haut


# --- l'équipement -----------------------------------------------------------------------------------------------------------------------

static func store() -> Dictionary:
	var s: Dictionary = Jeu.state.get_or_add("abysses", {})
	s.get_or_add("vues", {})
	s.get_or_add("fond", 0)
	s.get_or_add("coffre", 0)            # le dernier jour où l'on a ouvert celui de l'épave
	s.get_or_add("pris", {"t": 0, "l": [], "p": []})
	return s


static func tank() -> String:
	## La plus grande bouteille que l'on possède, ou « ».
	for k in range(BOUTEILLES.size() - 1, -1, -1):
		if Jeu.state.outfits.has(BOUTEILLES[k]):
			return BOUTEILLES[k]
	return ""


static func equipped() -> bool:
	return tank() != "" or Jeu.state.outfits.has(CASQUE)


static func capacity() -> float:
	## Combien de temps on respire au fond : le casque et la bouteille s'ajoutent.
	var s := SOUFFLE
	if Jeu.state.outfits.has(CASQUE):
		s += float(Db.wardrobe_item(CASQUE).plongeur)
	var b := tank()
	return s + (float(Db.wardrobe_item(b).plongeur) if b != "" else 0.0)


static func gear(look: Dictionary, lent := false) -> Dictionary:
	## La même personne, avec tout son équipement. « lent » : quelqu'un d'autre, dont on ne sait pas ce qu'il possède.
	var l := Plongee.suit(look)
	var put := func(slot: String, id: String) -> void:
		var worn: Array = look.get(slot, [])
		l[slot] = worn.duplicate() if worn.size() == 2 and worn[0] == id else [id, int(Jeu.state.get("abysses", {}).get("teintes", {}).get(id, 0)) if not lent else 0]
	if lent or Jeu.state.outfits.has(CASQUE):
		put.call("hat", CASQUE)
	var b := tank() if not lent else BOUTEILLES[0]
	if b != "":
		put.call("bag", b)
	return l


# --- où en est-on ? -------------------------------------------------------------------------------------------------------------------------

func below() -> bool:
	## Sous la mer : dans les abysses, ou dans leur temple.
	return main.inside and (main.room is LieuAbysses or main.room is LieuTemple)


func swimming() -> bool:
	return main.inside and main.room is LieuAbysses


func above() -> Vector2:
	## L'endroit de la mer où l'on a plongé.
	return main._gate[0] if not main._gate.is_empty() else main.sea.shore_pos()


static func finds_of(seed_: int, tour: int) -> Array:
	## Ce qui a poussé au fond pendant cette demi-heure : [[numéro, objet, x, z], …], les mêmes à chaque plongée du même tour.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("abysses|%d|%d" % [seed_, tour])
	var all := []
	var P: Dictionary = LieuAbysses.data().prises
	for id: String in P:
		for q: Array in P[id]:
			all.append([all.size(), id, float(q[0]), float(q[1])])
	var out := []
	var kinds := P.keys()
	for k in PRISES:                     # d'abord un peu de tout, puis au hasard
		var of := all.filter(func(q: Array) -> bool: return q[1] == kinds[k % kinds.size()]) if k < kinds.size() * 2 else all
		if of.is_empty():
			of = all
		var one: Array = of[rng.randi_range(0, of.size() - 1)]
		all.erase(one)
		out.append(one)
	return out


static func pearls_of(seed_: int, tour: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("perles|%d|%d" % [seed_, tour])
	var l := range(LieuAbysses.data().huitres.size())
	var out := []
	while out.size() < PERLES and not l.is_empty():
		out.append(l.pop_at(rng.randi_range(0, l.size() - 1)))
	return out


static func taken() -> Dictionary:
	## Ce que l'on a déjà pris pendant cette demi-heure.
	var p: Dictionary = store().pris
	if int(p.t) != Clock.tour:
		store().pris = {"t": Clock.tour, "l": [], "p": []}
	return store().pris


# --- à la surface ------------------------------------------------------------------------------------------------------------------------------

func _setup() -> void:
	_dive = Interactable.make("abysse_plonger", Vector3.ZERO, 1.0, "Plonger", "descendre", {}, 1)
	_dive.enabled = false
	main.inter.add(_dive, true)


func may_dive() -> bool:
	## Dans l'eau, au large, avec assez de fond sous les pieds.
	if main.inside or main.data.id() != "" or not main.player.swimming or _busy or main._busy:
		return false
	var p := main.player.pos2()
	return main.walk.by_boat(p.x, p.y) and main.walk.depth(p.x, p.y) > PROFOND


func extras(i: Interactable) -> Array:
	return [["plonger_abysse", "Plonger", "descendre"]] if i != _dive and i.kind == "bateau" and may_dive() else []


func second(_i: Interactable, k: String) -> bool:
	if k != "plonger_abysse":
		return false
	dive()
	return true


func act(i: Interactable) -> bool:
	match i.kind:
		"abysse_plonger":
			dive()
		"abysse_ancre":
			surface()
		"abysse_prise":
			_pick(i)
		"abysse_huitre":
			_pearl(i)
		"abysse_epave":
			_wreck()
		"abysse_temple":
			_enter_temple()
		_:
			return false
	return true


func dive() -> void:
	if not may_dive():
		return
	_busy = true
	main._busy = true
	var pl := main.player
	pl.locked = true
	pl.stop_path()
	pl.diving = true
	pl.avatar.apply_look(gear(Jeu.state.look))
	main.hud.clear_hint()
	pl.avatar.play_loop("swim", 0.15, 1.6)
	main.fx.burst("eau", pl.global_position + Vector3(0, 0.45, 0), 20)
	Son.play("plouf", -2.0, 0.85)
	var tw := create_tween()
	tw.tween_property(pl.avatar, "position:y", -1.7, 0.75).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	for k in 3:
		await main._wait(0.22)
		main.fx.burst("bulle", pl.global_position + Vector3(randf_range(-0.3, 0.3), 0.42, randf_range(-0.3, 0.3)), 8)
	tw.kill()                            # sinon il finirait de l'enfoncer après coup
	pl.diving = false
	pl.avatar.position.y = 0.0
	main._busy = false
	_busy = false
	Jeu.stat("abysses")
	await main._go_in("abysses")


# --- au fond -----------------------------------------------------------------------------------------------------------------------------------------

func room_ready(r: Interieur) -> void:
	if r is LieuAbysses:
		_place = r
		_temple = false
		_begin()
	elif r is LieuTemple:
		_place = null
		_temple = true
		_dry_land()
		main.player.avatar.apply_look(gear(Jeu.state.look))


func room_left() -> void:
	if _place == null and not _temple:
		return
	_place = null
	_temple = false
	_dry_land()
	if not main.player.swimming:
		main.player.avatar.apply_look(Jeu.state.look)


func _dry_land() -> void:
	## Fini de nager : on rend au personnage ses pieds et son allure.
	var pl := main.player
	pl.swimming = false
	pl.aloft = false
	pl.sway = 1.0
	pl.avatar.rotation.x = 0.0
	pl.avatar.play_loop("idle", 0.0)
	if is_instance_valid(ui):
		ui.queue_free()
	ui = null


func _begin() -> void:
	var pl := main.player
	pl.swimming = true                   # sans éclaboussures : on est déjà sous l'eau
	pl.aloft = true
	pl.sway = ALLURE
	pl.avatar.apply_look(gear(Jeu.state.look))
	pl.avatar.play_loop("float", 0.0)
	_lift = 1.6
	_vy = 0.0
	_zone = -1
	_deepest = 0.0
	air = capacity()
	_height(1.0)
	refill()
	if int(store().coffre) == Clock.today():
		_place.open_chest(true)
		_chest_i().enabled = false
	ui = RespirationUi.new()
	ui.rise.connect(func() -> void: surface())
	main.layer.add_child(ui)
	main.layer.move_child(ui, main.hud.get_index() + 1)      # devant l'écran de jeu : derrière, il prenait tous les doigts, et « Remonter » ne répondait pas
	_ups = 0
	_show()
	main.cam.snap()


func _chest_i() -> Interactable:
	for i: Interactable in _place.inter.all():
		if i.kind == "abysse_epave":
			return i
	return null


func refill() -> void:
	## Pose ce qui reste à prendre pendant cette demi-heure.
	var got := taken()
	var seed_ := int(Jeu.monde.graine)
	_place.fill(finds_of(seed_, Clock.tour).filter(func(q: Array) -> bool: return not (got.l as Array).has(int(q[0]))))
	_place.pearls(pearls_of(seed_, Clock.tour).filter(func(k: int) -> bool: return not (got.p as Array).has(k)))


func renew(_quiet := false) -> void:
	if _place != null:
		refill()


func kick() -> void:
	## Le bouton de saut, au fond de la mer : un battement de pieds, et l'on monte. Arrivé à la surface, on sort de l'eau. Dans les grands
	## fonds, il suffit d'insister : on ne reste jamais coincé en bas.
	if _place == null or main.player.locked:
		return
	Son.play("bulle", -7.0, randf_range(0.8, 1.0))
	main.fx.burst("bulle", main.player.global_position + Vector3(0, -0.1, 0), 7)
	if _lift < _most() - 0.5:
		_ups = 0
		_vy = ELAN
		return
	_vy = maxf(_vy, ELAN * 0.6)
	_ups += 1
	if _ups >= INSISTE:
		surface()
	elif _ups == 1:
		main.hud.hint("Continue de monter : tu vas sortir de l'eau", 3.0)


func tick(delta: float) -> void:
	if not main.inside:
		_look -= delta
		if _look <= 0.0:
			_look = 0.15
			var on := may_dive()
			if on != _dive.enabled:
				_dive.enabled = on
				main.refresh_action()
		if _dive.enabled:
			_dive.pos = main.player.global_position + Vector3(main.player.dir.x, 0, main.player.dir.y) * 0.3
		return
	if _dive.enabled:
		_dive.enabled = false
	if _place == null or _busy:
		return
	_breathe(delta)


func _process(delta: float) -> void:
	if main == null or _place == null or not is_instance_valid(_place):
		return
	_height(minf(delta, 0.06))
	main.day.mood = _place.mood()
	main.day.refresh()
	if _vy > 0.0 and main.player.global_position.y > AFFLEURE and main.mode == Main.Mode.JEU:
		surface()                        # la tête hors de l'eau : on y est
		return
	_puff -= delta
	if _puff <= 0.0:
		_puff = randf_range(1.6, 2.8)
		main.fx.burst("bulle", main.player.global_position + Vector3(main.player.dir.x * 0.4, 0.55, main.player.dir.y * 0.4), 4)


func _most() -> float:
	## Jusqu'où l'on s'élève : un peu au-dessus de ce qui se dresse là, même du fronton du temple.
	var p := main.player.pos2()
	var h := _place.sol.height(p.x, p.y)
	return maxf(MONTE, maxf(_place.sol.crest(p) + 1.2, LieuAbysses.SURFACE - 1.6 if h > CLAIR else -INF) - h - LieuAbysses.NAGE)


func _height(delta: float) -> void:
	## On nage à bonne hauteur au-dessus du fond ; un battement de pieds élève, puis l'eau nous laisse redescendre. Un rocher sous le ventre
	## nous porte : on passe par-dessus, et l'on redescend doucement de l'autre côté.
	var pl := main.player
	if not pl.aloft:
		return
	var p := pl.pos2()
	var was := pl.global_position.y
	_vy = move_toward(_vy, -0.85 if _lift > 0.0 else 0.0, delta * 4.6)
	_lift = clampf(_lift + _vy * delta, 0.0, _most() + 0.6)
	var y := _place.sol.height(p.x, p.y) + LieuAbysses.NAGE + _lift
	if delta < 1.0:
		var at := _place.sol.hold_at(p, was, _lift)
		y = at.x
		_lift = at.y
		_vy = maxf(_vy, 0.0) if at.z < 0.0 else (minf(_vy, 0.0) if at.z > 0.0 else _vy)
	y = minf(y, LieuAbysses.SURFACE - 1.6)
	pl.global_position.y = y if delta >= 1.0 else lerpf(was, y, 1.0 - exp(-delta * 5.5)) + sin(Time.get_ticks_msec() * 0.0016) * 0.0022
	_place.sol.alt = pl.global_position.y
	var climb := (pl.global_position.y - was) / maxf(delta, 0.001) if delta < 1.0 else 0.0
	pl.avatar.rotation.x = lerp_angle(pl.avatar.rotation.x, clampf(-climb * 0.16, -0.45, 0.45) if pl.speed > 0.3 else 0.0, 1.0 - exp(-delta * 4.0))


func _breathe(delta: float) -> void:
	var full := capacity()
	var was := air
	var fresh := _place.bubbles(main.player.global_position)
	air = minf(full, air + REPRISE * delta) if fresh else air - delta
	if fresh and was < full and int(was * 2.0) != int(air * 2.0):
		Son.play("bulle", -10.0, 0.8 + 0.5 * air / full)
	if fresh and not Jeu.flag("air_des_bulles"):
		Jeu.set_flag("air_des_bulles")
		main.hud.toast("Les bulles des cheminées redonnent de l'air", Style.icon("bulles"))
	if air < FAIBLE and not fresh:
		_beat -= delta
		if _beat <= 0.0:
			_beat = lerpf(0.55, 1.05, clampf(air / FAIBLE, 0.0, 1.0))
			Son.play("coeur_bat", -5.0)
			Settings.vibrate(18)
	if was >= FAIBLE and air < FAIBLE and not fresh:
		main.hud.toast("Plus beaucoup d'air ! Remonte, ou trouve des bulles", Style.icon("bulles"))
	_travel()
	_show(fresh)
	if air <= 0.0:
		surface(true)


func _travel() -> void:
	## L'endroit où l'on est, et jusqu'où l'on est descendu.
	var p := main.player.pos2() - Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)
	var z := _place.zone_at(p)
	if z != _zone:
		_zone = z
		var id: String = LieuAbysses.ZONES[z][0]
		if not store().vues.has(id):
			store().vues[id] = Clock.today()
			Jeu.gain(25)
			Son.play("decouverte", -4.0)
			main.player.avatar.set_expression("surpris", 1.6)
			main.hud.toast(LieuAbysses.ZONES[z][1], Style.icon("descendre"))
			if id == "temple":
				Jeu.stat("abysses_fond")
	var m := metres()
	if m > int(store().fond):
		store().fond = m


func metres() -> int:
	## La profondeur affichée : dix mètres d'eau au-dessus du jardin de corail, puis on descend.
	return maxi(1, roundi((LieuAbysses.SURFACE - main.player.global_position.y) * 1.6))


func _show(fresh := false) -> void:
	if not is_instance_valid(ui):
		return
	ui.air = air
	ui.total = capacity()
	ui.filling = fresh
	ui.depth = metres()
	ui.zone = LieuAbysses.ZONES[maxi(_zone, 0)][1]
	ui.visible = main.mode == Main.Mode.JEU
	ui.set_band(main.hud.free_band())


# --- ce que l'on trouve --------------------------------------------------------------------------------------------------------------------------------

func _got(id: String, n := 1) -> void:
	Jeu.discover(id, 0.0, n)
	Jeu.add_item(id, n)


func _pick(i: Interactable) -> void:
	var n := int(i.data.n)
	if not _place.finds.has(n) or (taken().l as Array).has(n):
		return
	(taken().l as Array).append(n)
	main.player.face_toward(i.pos)
	_place.take(n, main.player)
	main.fx.burst("bulle", i.pos, 8)
	Son.play("recolter", -4.0, 0.9)
	Jeu.stat("abysse_prises")
	Jeu.gain(5)
	_got(i.data.id)
	main.refresh_action()


func _pearl(i: Interactable) -> void:
	var k := int(i.data.n)
	if (taken().p as Array).has(k) or not i.enabled:
		return
	(taken().p as Array).append(k)
	(_place.clams[k][1] as Node3D).visible = false
	i.enabled = false
	main.player.face_toward(i.pos)
	main.player.avatar.set_expression("surpris", 1.6)
	main.fx.burst("etincelle", i.pos + Vector3(0, -0.3, 0), 14)
	Son.play("quete", -4.0, 1.1)
	Settings.vibrate(25)
	Jeu.stat("perles_noires")
	Jeu.gain(12)
	_got("perle_noire")
	main.refresh_action()


func _wreck() -> void:
	## Le coffre de l'épave : une fois par jour.
	if int(store().coffre) == Clock.today():
		return
	store().coffre = Clock.today()
	_chest_i().enabled = false
	_place.open_chest()
	Son.play("prendre", -2.0)
	Settings.vibrate(30)
	main.player.avatar.set_expression("rieur", 2.0)
	main.fx.burst("etoile", _chest_i().pos, 18)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("epave|%d|%d" % [int(Jeu.monde.graine), Clock.today()])
	var coins := rng.randi_range(16, 28) * 10
	var gift: String = ["cristal_marin", "encre_etoile", "or", "ecaille_abysse", "cristal"][rng.randi_range(0, 4)]
	Jeu.earn(coins)
	Jeu.stat("coffres_epave")
	Jeu.gain(15)
	_got(gift, 2)
	main.hud.toast("Le coffre de l'épave : %s et %s" % [Besoins.coins(coins), Besoins.some(gift, 2)], Style.icon("coffre"))
	main.hud.toast("La mer le remplit chaque nuit", Style.icon("lune"))
	main.save()
	main.refresh_action()


# --- le coffre du Roi Bernard ---------------------------------------------------------------------------------------------------------------------------

const CHESTS := [700, 1200]          ## piécettes, selon la marée
const PREMIER := 5000                ## la toute première fois
const RARES := [["perle_noire", 1], ["cristal_marin", 2], ["encre_etoile", 2], ["ecaille_abysse", 2], ["or", 2], ["poussiere_etoile", 1]]
var _friend := false                 ## le petit poulpe attend que l'on fasse connaissance


static func first_time() -> bool:
	return int(Defis.mine().temple.vaincus) == 0


func reward(n: Donjon, tired: bool) -> Dictionary:
	## Ce que l'on rapporte du temple : les piécettes ramassées en chemin, et, si le Roi Bernard est vaincu, son coffre.
	var coins := float(n.share())
	var l := []
	Jeu.stat("temples")
	if n.won:
		var first := first_time()
		var chest := float(PREMIER if first else CHESTS[n.rank]) * (1.0 if first or not tired else 0.35)
		coins += chest
		l.append(["coffre", "Le coffre du Roi Bernard : %d piécettes" % roundi(chest)])
		if first:
			_friend = true
			_got("perle_noire", 3)
			_got("cristal_marin", 3)
			Jeu.add_item("couronne_bernard", 1, true)
			l.append(["cadeau", "Sa couronne, 3 perles noires et 3 cristaux marins"])
			l.append(["patte", "Et un petit poulpe, qui ne veut plus te quitter"])
		else:
			var bag := RARES.duplicate(true)
			var won := []
			for k in (3 if n.rank == 1 else 2) if not tired else 1:
				var g: Array = bag.pop_at(randi() % bag.size())
				_got(g[0], int(g[1]))
				won.append(Besoins.some(g[0], int(g[1])))
			l.append(["cadeau", "Et aussi : %s" % ", ".join(won)])
		Jeu.stat("bernards")
		Jeu.stat("bernards_%d" % n.rank)
	Jeu.earn(roundi(coins))
	Jeu.gain(Jeu.share(0.006 + (0.012 + 0.004 * n.rank if n.won else 0.0), 3))
	if tired and n.won:
		l.append(["chrono", "Déjà trois visites aujourd'hui : le coffre se remplit moins vite"])
	return {"piecettes": roundi(coins), "lignes": l}


func waiting() -> bool:
	return _friend


func meet_octopus() -> void:
	## Il était endormi dans le coffre. On lui choisit un nom, et il nous suit partout, même hors de l'eau.
	_friend = false
	Jeu.set_flag("poulpe")
	main.pets.open_gift("poulpe", func() -> void: pass)


func world_ready() -> void:
	# le jeu s'est fermé juste avant de lui donner un nom : il n'est pas oublié
	if not first_time() and not Jeu.flag("poulpe") and not Jeu.guest() and not Jeu.state.get("vitrine", false):
		_friend = true


# --- le temple, et le retour ----------------------------------------------------------------------------------------------------------------------------------

func _enter_temple() -> void:
	if _busy or main._busy:
		return
	_busy = true
	main.player.locked = true
	Son.play("eboulis", -8.0, 0.6)
	Settings.vibrate(30)
	var tw := create_tween()
	tw.tween_property(_place, "ouverture", 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	main.fx.burst("bulle", Interieur.ORIGIN + _place.porte.position, 20)
	await main._wait(0.95)
	_busy = false
	if _place != null:
		await main._go_in("temple")


func surface(out_of_air := false) -> void:
	## Remonter : quand on veut, ou tout seul quand il n'y a plus d'air. On garde tout ce que l'on a ramassé.
	if _busy or main._busy or _place == null:
		return
	_busy = true
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.pending = null
	main.hud.set_visible_hud(false)
	Son.play("plouf", -8.0, 0.6)
	if out_of_air:
		main.player.avatar.set_expression("surpris", 1.5)
	_vy = 5.0
	_lift = maxf(_lift, 0.4)
	main.fx.burst("bulle", main.player.global_position, 22)
	await main._wait(0.35)
	main.voile.aim(Vector2(0.5, 0.35))
	await main.voile.close(0.5)
	var at := above()
	main._leave_room_now()
	var face: Vector2 = main._gate[1] if not main._gate.is_empty() else Vector2(0, 1)
	if main.walk.by_boat(at.x, at.y) and Plongee.owned():
		main.player.can_swim = true
		main.player.afloat(at, face)
		main.player.avatar.apply_look(gear(Jeu.state.look))
		main.player.avatar.play_loop("float", 0.0)
	else:                                # le bateau n'est plus là : on se retrouve sur le ponton
		main.player.teleport(main.sea.shore_pos(), face)
		main.player.avatar.apply_look(Jeu.state.look)
	main.cam.yaw = atan2(face.x, face.y) + PI
	main.cam.snap()
	await main._frames(2)
	await main.voile.open(0.55)
	main.fx.burst("eau", main.player.global_position + Vector3(0, 0.45, 0), 18)
	Son.play("plouf", -4.0, 1.15)
	_busy = false
	main._after_door()
	if out_of_air:
		main.hud.toast("Plus d'air : tu es remonté. Tu gardes tout ce que tu as trouvé", Style.icon("bulles"))
		if not equipped():
			main.hud.hint("Pour rester plus longtemps au fond : un casque et des bouteilles, chez Boréal", 8.0)
