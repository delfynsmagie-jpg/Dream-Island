class_name Habitants
extends Systeme
## Les habitants : visiteurs sous la tente, emménagements, journées inventées, présence derrière le comptoir.
## Ceux qui tiennent un magasin y restent toute la journée ; dehors, on ne croise que les villageois et le visiteur.

## Les trois premières places sont pour les commerçants, la dernière pour le visiteur de la semaine.
const TENTS := [[Vector2(-13.6, 25.4), 160.0], [Vector2(-3.2, 26.2), 195.0], [Vector2(-18.4, 21.8), 140.0], [Vector2(4.6, 25.2), 180.0]]

var all := {}                        ## identifiant -> Villager (Aubin compris)
var inside_who: Voisin
var guests: Array[Voisin] = []       ## clients présents dans le lieu où se trouve le joueur
var _t := 0.0
var _tents := {}                     ## habitant -> endroit devant sa tente


func _setup() -> void:
	all["aubin"] = main.aubin
	main.aubin.desk_door = func() -> Vector2: return main.batiments.threshold("mairie")


static func stays_in(who: String) -> bool:
	## Qui tient un magasin n'en sort pas. Aubin, lui, reste dehors tant que l'histoire de la Pierre d'aube n'est pas finie.
	if not Db.habitants.has(who) or Residents.is_one(who):
		return false
	if Citadins.is_one(who):
		return Citadins.keeper(who)
	return state(who) == "installe" and (who != "aubin" or Jeu.quest("pierre") == "finie")


static func order() -> Array:
	## Commerçants dans l'ordre d'arrivée. Les villageois de passage sont gérés à part (Residents).
	var l := Db.habitants.keys().filter(func(w: String) -> bool: return w != "aubin" and not Residents.is_one(w) and not Citadins.is_one(w))
	l.sort_custom(func(a: String, b: String) -> bool: return level_of(a) < level_of(b))
	return l


static func level_of(who: String) -> int:
	## Rang dans la liste : l'ordre où l'aventure les fait rencontrer.
	return Quetes.ORDRE.find(Db.habitants[who].lieu)


static func book() -> Dictionary:
	## Registre des habitants de l'île affichée : la sienne, ou celle de l'ami que l'on visite.
	if Jeu.abroad():
		return Citadins.book()
	return Jeu.visite.get("habitants", {}) if Jeu.guest() else Jeu.state.habitants


static func state(who: String) -> String:
	## « » (pas encore là), « tente » ou « installe ».
	if who == "aubin":
		return book().get("aubin", {}).get("etat", "tente")
	return book().get(who, {}).get("etat", "")


static func everyone() -> Array:
	return Citadins.book().keys() if Jeu.abroad() else order() + Residents.ids()


static func present() -> Array:
	return ([] if Jeu.abroad() else ["aubin"]) + everyone().filter(func(w: String) -> bool: return state(w) != "")


static func keeper(building: String) -> String:
	for w: String in Db.habitants:
		if Db.habitants[w].lieu == building:
			return w
	return ""


func load_world() -> void:
	## Les tentes d'abord : elles comptent dans le calcul des chemins.
	for who: String in everyone():
		if state(who) == "tente" and Jeu.visite.is_empty():
			_tent(who, int(Jeu.state.habitants[who].get("tente", 0)) % TENTS.size())
	if Jeu.guest():
		for who: String in book():
			_guest_tent(who)


func world_ready() -> void:
	if follows():
		for who: String in book():
			_guest_spawn(who)            # en ville à plusieurs, un seul téléphone fait vivre les habitants
		main.aubin.visible = false
		main.aubin.inter.enabled = false
		dress()
		return
	for who: String in everyone():
		if state(who) != "" and (Jeu.visite.is_empty() or Jeu.abroad()) and not all.has(who):
			_spawn(who)
			if Souffle.due():
				await Souffle.wait()
	main.aubin.gone = false
	main.aubin.visible = Jeu.visite.is_empty()
	main.aubin.inter.enabled = main.aubin.visible
	if main.aubin.visible:
		main.aubin.place_for_hour()
	if Jeu.guest():
		for who: String in book():
			_guest_spawn(who)
	dress()


# --- chez un ami ---------------------------------------------------------------------------------------------

func _guest_tent(who: String) -> void:
	## La tente est exactement là où l'hôte la voit.
	if Residents.is_one(who) and state(who) == "tente":
		_tents[who] = main.welcome.door()
		return
	var t: Array = book()[who].get("place", [])
	if state(who) != "tente" or t.size() != 3 or who == "aubin":
		return
	main.batiments.put_tent(who, Vector2(t[0], t[1]), t[2], everyone().find(who))
	var a := deg_to_rad(t[2])
	_tents[who] = Vector2(t[0], t[1]) + Vector2(sin(a), cos(a)) * 1.75


func follows() -> bool:
	## Vrai quand un autre téléphone décide de ce que font les habitants de la ville.
	return Jeu.in_town() and main.share != null and main.share.role == "ami" and main.share.stage == "joue"


var _stale := false                  ## quelqu'un derrière un comptoir n'a pas encore changé de mains : on le fera en sortant


func recast() -> void:
	## En ville : c'est désormais un autre téléphone qui fait vivre les habitants, ou de nouveau le nôtre. Chacun reste où il est.
	if not Jeu.in_town():
		return
	var led := follows()
	_stale = false
	var was := {}
	for who: String in all.keys():
		var v: Villager = all[who]
		if v == main.aubin:
			continue
		if v == inside_who or v in guests or v == main.talk_with:
			_stale = _stale or (v is Figurant) != led
			continue
		if (v is Figurant) == led and book().has(who):
			continue
		was[who] = [v.pos2(), v.dir, v.visible and not (v as Voisin).away]
		_remove(who)
	var n := 0
	for who: String in book().keys():
		if all.has(who):
			continue
		if follows() != led or not Jeu.in_town():
			return                       # la situation a encore changé entre-temps : un autre passage s'en charge
		if led:
			_guest_spawn(who)
		else:
			var v := _spawn(who)
			v.place_for_hour()
			if was.has(who) and was[who][2] and not v.away:
				v.force_near(was[who][0], was[who][1])
		n += 1
		if n % 2 == 0 and main.voile.is_open():
			await get_tree().process_frame       # deux par image : la ville ne saccade pas
	dress()


func _guest_spawn(who: String) -> void:
	if not Db.habitants.has(who) or all.get(who) is Figurant:
		return
	var v := Figurant.new()
	v.chief = self
	main.world.add_child(v)
	all[who] = v
	v.home = Citadins.home_of(who) if Jeu.in_town() else (Db.habitants[who].lieu if state(who) == "installe" else "")
	v.tent = _tents.get(who, Vector2.INF)
	v.setup(who, main.walk, main.player, main.fx)
	v.visible = false
	v.inter.enabled = false
	main.inter.add(v.inter, true)
	v.rig.dress(Themes.look(Saison.of(), main.deco.theme))


func guest_change(who: String) -> void:
	## L'hôte annonce une arrivée, un emménagement ou un départ.
	if inside_who and inside_who.id == who or guests.any(func(g: Voisin) -> bool: return g.id == who):
		return                           # il est avec nous dans la pièce : on verra en sortant
	if all.get(who) is Figurant:
		_remove(who)
	_tents.erase(who)
	if state(who) != "":
		_guest_tent(who)
		_guest_spawn(who)
	main.outside.reserved = main.batiments.reserved()


func places() -> Dictionary:
	## Registre à envoyer aux amis : qui est là, dans quel état, et où est sa tente.
	var out := {}
	for who: String in present():
		var r := {"etat": state(who)}
		if main.batiments.tents.has(who):
			var t: Dictionary = main.batiments.tents[who]
			r["place"] = t.place
		out[who] = r
	return out


func place_all() -> void:
	## Saut dans le temps ou retour en jeu : chacun est déjà là où il devrait être.
	for w in all:
		all[w].place_for_hour()


func party() -> bool:
	return main != null and main.events != null and not main.events.here.is_empty()


func gather() -> void:
	## Prévient tout le monde : chacun choisit une nouvelle occupation tout de suite.
	for w in all:
		var v: Villager = all[w]
		if v.visible and v.mode == Villager.Mode.BUSY:
			v._timer = randf_range(0.0, 2.5)


func react(gesture: String) -> Array:
	## Les habitants tout proches répondent aux gestes du joueur. Renvoie qui a répondu.
	var out := []
	if main.inside:
		if inside_who and inside_who.mode == Villager.Mode.BUSY:
			inside_who.greet_back(gesture)
			out.append(inside_who.id)
		return out
	for w in all:
		if all[w].visible:
			all[w].react(gesture)
			if all[w].mode == Villager.Mode.REACTING:
				out.append(w)
	return out


func on_map() -> Array:
	## Ceux que l'on peut croiser dehors en ce moment : [[nom, position, portrait], …].
	var out := []
	for w: String in all:
		var v: Villager = all[w]
		if Jeu.flag("rencontre_" + w) and (v.visible if not main.inside else v.get("away") != true) and v.global_position.x < 300.0:
			out.append([v.fiche.nom, v.pos2(), CourrierPanel.face(w)])
	return out


func clear() -> void:
	inside_who = null
	for who in all.keys():
		if all[who] != main.aubin:
			_remove(who)
	all["aubin"] = main.aubin
	_tents.clear()


func _remove(who: String) -> void:
	var v: Voisin = all[who]
	v._leave_seat()
	main.inter.remove(v.inter)
	v.queue_free()
	all.erase(who)
	main.batiments.remove_tent(who)


func let_go(who: String) -> Voisin:
	## Il s'en va, mais on le voit encore partir : rend son personnage, que plus personne ne dirige.
	var v: Voisin = all[who]
	v._leave_seat()
	v.step_off()
	main.inter.remove(v.inter)
	all.erase(who)
	_tents.erase(who)
	return v


func _spawn(who: String) -> Voisin:
	var v := Voisin.new()
	v.chief = self
	main.world.add_child(v)
	all[who] = v
	if state(who) == "tente":
		if not _tents.has(who):
			_tent(who, int(Jeu.state.habitants[who].get("tente", 0)) % TENTS.size())
			main.walk.rebuild_area(_tents[who], 4.0)
			var was := Souffle.on
			Souffle.on = false
			main.pickups.refresh()       # rien ne reste coincé sous la toile
			Souffle.on = was
		v.tent = _tents[who]
	else:
		v.home = Citadins.home_of(who) if Jeu.abroad() else String(Db.habitants[who].lieu)
		if Jeu.abroad() and v.home == "":
			v.tent = Ermites.nook(who) if Ermites.is_one(who) else Celestes.nook(who)
	v.setup(who, main.walk, main.player, main.fx)
	main.inter.add(v.inter, true)
	v.rig.dress(Themes.look(Saison.of(), main.deco.theme))
	return v


func _tent(who: String, k: int) -> void:
	if Residents.is_one(who):
		_tents[who] = main.welcome.door()    # le visiteur loge à la cabane, au bord de l'eau
		return
	var t: Array = TENTS[k]
	var c := _free_tent(t[0], t[1])
	main.batiments.put_tent(who, c, t[1], everyone().find(who))
	var a := deg_to_rad(t[1])
	_tents[who] = c + Vector2(sin(a), cos(a)) * 1.75


func _free_tent(p: Vector2, r: float) -> Vector2:
	## La tente se pose au plus près de l'endroit prévu, là où rien ne gêne.
	for ring in 9:
		for k in (1 if ring == 0 else 12):
			var c := p + Vector2.from_angle(k * TAU / 12.0) * ring * 0.8
			if main.walk.hit(c, Vector2(1.35, 1.2), deg_to_rad(r)) == WalkMap.NONE and not _reserved(c, 1.6) and main.world.data.zone(c.x, c.y) in [IslandData.Zone.HERBE, IslandData.Zone.SABLE] and main.world.data.slope(c.x, c.y) < 0.45:
				return c
	return p


func _reserved(c: Vector2, r: float) -> bool:
	## Devant une porte ou autour d'un repère, on ne plante pas sa tente.
	for z: Array in main.reserved_spots():
		if c.distance_to(z[0]) < float(z[1]) + r:
			return true
	return false


func hold(who: String, by: Node3D) -> void:
	## Un ami vient lui parler (ou s'en va, si « by » est vide) : il s'arrête et se tourne vers lui.
	var v: Villager = all.get(who)
	if v == null or v.is_sleeping() or v == main.talk_with or v.get("in_room") == true or v.get("away") == true:
		return
	if by == null:
		if v.partner != null or v.mode == Villager.Mode.TALKING:
			v.end_talk()
	elif v.mode in [Villager.Mode.BUSY, Villager.Mode.WALKING, Villager.Mode.CHOOSING]:
		v.partner = by
		v.begin_talk()


func dress() -> void:
	for w in all:
		all[w].rig.dress(Themes.look(Saison.of(), main.deco.theme))


func renew(_quiet := false) -> void:
	welcome()


func new_date() -> void:
	dress()
	welcome()
	_t = 1.0


func welcome() -> void:
	## Un bâtiment terminé accueille son habitant.
	for who: String in present():
		var b: String = Db.habitants[who].lieu
		if state(who) == "tente" and main.batiments.opened(b):
			_move_in(who, b)


func _move_in(who: String, b: String) -> void:
	var h: Dictionary = Jeu.state.habitants.get_or_add(who, {})
	h["etat"] = "installe"
	h["emmenage"] = Clock.today()
	Jeu.gain(30)
	main.news.push("%s emménage !" % Db.habitants[who].nom, Style.icon("maison"), [[Style.icon("cle"), "%s : passe lui rendre visite" % Db.batiments[b].nom]], Style.CORAIL)
	if who == "aubin":
		return
	main.batiments.remove_tent(who)
	_tents.erase(who)
	var v: Voisin = all[who]
	main.walk.rebuild_area(v.tent, 4.0)
	v.home = b
	v.place_for_hour()


# --- derrière le comptoir ------------------------------------------------------------------------------------

func room_ready(r: Interieur) -> void:
	room_left()
	if not r.plan.has("tenancier"):
		return
	_guests(r)
	var who := keeper(r.lieu)
	if who == "" or state(who) != "installe":
		return
	var t: Array = r.plan.tenancier
	# une petite marche derrière le comptoir : on voit bien le visage du tenancier
	var at := Interieur.ORIGIN + Vector3(t[0], float(r.plan.get("marche", 0.0)), t[1])
	if who == "aubin" and not Jeu.guest():
		_desk(r, at, deg_to_rad(t[2]))
		return
	main.stalls.hurry(who)
	inside_who = all[who]
	if main.stalls.at_stall(who):
		inside_who = null
		main.hud.toast("%s tient son étal, dehors, jusqu'à midi" % Db.habitants[who].nom, CourrierPanel.face(who))
		return
	if Residents.is_one(who) and not inside_who.away:
		inside_who = null                # il se promène : on peut entrer, mais il n'y a personne
		main.hud.toast("%s est en balade" % Db.habitants[who].nom, CourrierPanel.face(who))
		return
	_bring(inside_who, r, at, deg_to_rad(t[2]), 2.35, _front(r, at, deg_to_rad(t[2])))
	main.player.neighbour = null


func _bring(v: Voisin, r: Interieur, at: Vector3, yaw: float, reach: float, stand: Vector2) -> void:
	v.reparent(main)                     # l'île est masquée tant qu'on est à l'intérieur
	v.enter_room(at, yaw)
	main.inter.remove(v.inter)
	v.inter.enabled = true
	v.inter.radius = reach
	v.inter.stand = stand
	v.inter.priority = 3 if v == inside_who else 1      # face au comptoir, on parle au marchand, même si un client est plus près
	r.inter.add(v.inter, true)


func _take_back(v: Voisin) -> void:
	var was := v.chez
	var left := v._stay
	v.inter.radius = 1.75
	v.inter.stand = Vector2.INF
	v.inter.priority = 1
	main.inter.add(v.inter, true)
	v.reparent(main.world)
	v.leave_room()
	if was != "" and left > 3.0 and v._slot_for(Clock.hour) == Voisin.Moment.DEHORS and not (v is Figurant):
		# il n'avait pas fini sa visite : il y retourne
		v._leave_seat()
		v.chez = was
		v._stay = left
		v._vanish()
		v.chez = was


func _guests(r: Interieur) -> void:
	## Des habitants en temps libre passent dans les magasins, au café, à la bibliothèque.
	var there: Array = all.values().filter(func(v: Villager) -> bool: return v is Voisin and not (v is Figurant) and (v as Voisin).away and (v as Voisin).chez == r.lieu)
	var places: Array = r.plan.get("clients", []).duplicate()
	for v: Voisin in there:
		var c: Array = places.pop_front() if not places.is_empty() else []
		if c.is_empty():
			for a in 14:
				var q := Vector2.from_angle(a * 0.9) * (0.7 + a * 0.12)
				if not r.walk.blocked(Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z) + q, 0.3) and q.distance_to(r.door - Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)) > 1.2:
					c = [q.x, q.y, 20.0 * (a % 3 - 1)]
					break
		if c.is_empty():
			continue
		_bring(v, r, Interieur.ORIGIN + Vector3(c[0], 0, c[1]), deg_to_rad(c[2]), 1.6, Vector2.INF)
		r.walk.add_circle(Interieur.ORIGIN.x + c[0], Interieur.ORIGIN.z + c[1], 0.30)
		guests.append(v)
	if not there.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|%s|clients" % [Clock.tour, int(Clock.now() / 600.0), r.lieu])      # d'autres clients toutes les dix minutes
	var free: Array = everyone().filter(func(w: String) -> bool:
		return all.has(w) and state(w) == "installe" and not stays_in(w) and w != keeper(r.lieu) and all[w].duty.is_empty() and (all[w] as Voisin).chez == "" and (all[w] as Voisin)._slot_for(Clock.hour) == Voisin.Moment.DEHORS)
	for c: Array in r.plan.get("clients", []):
		if free.is_empty() or rng.randf() > (0.85 if r.lieu in ["cafe", "salle_fetes", "loisirs"] else 0.45):
			continue
		var v: Voisin = all[free.pop_at(rng.randi_range(0, free.size() - 1))]
		_bring(v, r, Interieur.ORIGIN + Vector3(c[0], 0, c[1]), deg_to_rad(c[2]), 1.6, Vector2.INF)
		v.rig.play_loop(["idle", "talk", "idle"][rng.randi_range(0, 2)], 0.0)
		r.walk.add_circle(Interieur.ORIGIN.x + c[0], Interieur.ORIGIN.z + c[1], 0.30)
		guests.append(v)


func _desk(r: Interieur, at: Vector3, yaw: float) -> void:
	## Aubin garde sa routine ; dans sa mairie, on le retrouve à son bureau.
	var v := main.aubin
	v.reparent(main)
	v.set_meta("bureau", true)
	v.set_process(false)
	v._stop_effects()
	v.global_position = at
	v.dir = Vector2(sin(yaw), cos(yaw))
	v.rotation.y = yaw
	v.mode = Villager.Mode.BUSY
	v._spot = {"p": [at.x, at.z], "face": [sin(yaw), cos(yaw)], "anim": "idle", "expr": "content", "duree": [9999, 9999]}
	v.rig.set_expression("content")
	v.rig.play_loop("idle", 0.0)
	v.visible = true
	main.inter.remove(v.inter)
	v.inter.pos = at
	v.inter.enabled = true
	v.inter.radius = 2.35
	v.inter.priority = 3
	v.inter.stand = _front(r, at, yaw)
	r.inter.add(v.inter, true)
	# son bureau porte aussi les dossiers : devant lui, on lui parle d'abord (toucher les dossiers les ouvre toujours)
	for i: Interactable in r.inter.all():
		if i.kind == "mairie":
			i.priority = -3


static func _front(r: Interieur, at: Vector3, yaw: float) -> Vector2:
	## Place du visiteur, de l'autre côté du comptoir.
	for d: float in [1.45, 1.7, 1.2, 1.95]:
		var p := Vector2(at.x, at.z) + Vector2(sin(yaw), cos(yaw)) * d
		if not r.walk.blocked(p, 0.2):
			return p
	return Vector2(at.x, at.z) + Vector2(sin(yaw), cos(yaw)) * 1.5


func room_left() -> void:
	var a := main.aubin
	if a.has_meta("bureau"):
		a.reparent(main.world)
		a.remove_meta("bureau")
		a.set_process(true)
		a.inter.radius = 1.75
		a.inter.priority = 1
		a.inter.stand = Vector2.INF
		main.inter.add(a.inter, true)
		a.inter.enabled = true
		a.gone = false
		a.place_for_hour()
	for k in guests.size():
		if is_instance_valid(guests[k]):      # une autre partie s'ouvre : ceux de l'ancienne sont déjà partis
			_take_back(guests[k])
	guests.clear()
	if _stale:
		recast.call_deferred()
	if is_instance_valid(inside_who):
		_take_back(inside_who)
	inside_who = null


# --- journées ---------------------------------------------------------------------------------------------------

func nearest(p: Vector2, reach := 3.6) -> Villager:
	var best: Villager = null
	for w in all:
		var v: Villager = all[w]
		if not v.visible or v.mode == Villager.Mode.SLEEPING:
			continue
		var d := v.pos2().distance_to(p)
		if d < reach:
			reach = d
			best = v
	return best


func _spot_at(p: Vector2, face: Vector2, anim := "idle", expr := "content", secs := [8, 18], more := {}) -> Dictionary:
	var d := {"p": [p.x, p.y], "face": [face.x, face.y] if face != Vector2.ZERO else [0.0, 1.0], "anim": anim, "expr": expr, "duree": secs}
	d.merge(more)
	return d


func free_spot(v: Voisin, around: Vector2, rmin: float, rmax: float) -> Vector2:
	## Point libre et accessible autour d'un endroit, ou INF.
	var from := v.pos2() if not v.away else v.door()
	for k in 10:
		var p := around + Vector2.from_angle(v._rng.randf() * TAU) * v._rng.randf_range(rmin, rmax)
		if main.walk.ground_ok(p.x, p.y) and not main.walk.blocked(p, 0.24) and main.walk.connected(from, p) and not _crowded(v, p):
			return p
	return Vector2.INF


func _crowded(v: Voisin, p: Vector2) -> bool:
	for w in all:
		var o: Villager = all[w]
		if o != v and o.visible and not o._spot.is_empty() and Vector2(o._spot.p[0], o._spot.p[1]).distance_to(p) < 0.9:
			return true
	return false


func activity(v: Voisin) -> Dictionary:
	## Choisit l'occupation suivante selon le caractère, la météo, l'heure et la fête du jour.
	if Nuages.here():
		return Celestes.activity(self, v)
	if Cimes.here() != "":
		return Ermites.activity(self, v)
	if Jeu.in_town():
		return Citadins.activity(self, v)
	if party() and v._rng.randf() < 0.85:
		var c := main.events.center
		var q := free_spot(v, c, 1.4, 4.2)
		if q != Vector2.INF:
			var kinds: Array = [["dance", "rieur"], ["clap", "rieur"], ["idle", "content"], ["talk", "content"]]
			var k: Array = kinds[v._rng.randi_range(0, 3 if main.events.here.id != "musique" else 1)]
			return _spot_at(q, (c - q).normalized(), k[0], k[1], [12, 26])
	var taste := {}
	for k: String in v.fiche.get("vie", {"flaner": 1}):
		taste[k] = float(v.fiche.vie[k])
	for k: String in Esprit.POUR_TOUS:
		taste[k] = maxf(float(taste.get(k, 0.0)), float(Esprit.POUR_TOUS[k]))
	if Saison.raining() and v.id not in ["clapotine", "neree", "brume"]:
		taste = {"abri": 4.0, "flaner": 0.6, "visite": 3.0, "courses": 2.5, "cafe": 3.0}
	if Clock.is_between(19.5, 5.0):
		taste["feu"] = 4.0
		taste["vue"] = float(taste.get("vue", 0.0)) + 2.0
		for k in ["insectes", "fleurs", "potager", "peindre", "courses", "aider", "balade"]:
			taste.erase(k)
	return choose_among(v, taste, _make)


func choose_among(v: Voisin, taste: Dictionary, maker: Callable) -> Dictionary:
	## Tire une occupation selon ses goûts et ses envies du moment. Impossible ? Il pense à autre chose.
	var w := {}
	for k: String in taste:
		w[k] = v.mind.pull(k, taste[k])
	for tries in 6:
		var total := 0.0
		for k in w:
			total += w[k]
		var r := v._rng.randf() * total
		for k: String in w:
			r -= w[k]
			if r <= 0.0:
				var s: Dictionary = maker.call(v, k)
				if not s.is_empty():
					v.mind.did(k)
					s["genre"] = k
					return s
				w.erase(k)               # impossible maintenant : on pense à autre chose
				break
		if w.is_empty():
			break
	var here := v.door() if v.away else v.pos2()
	return _spot_at(here, v.dir, "idle", "content", [4, 8])


func _make(v: Voisin, kind: String) -> Dictionary:
	var rng := v._rng
	var L: Dictionary = main.data.layout
	match kind:
		"flaner", "explorer", "courir":
			var hubs := _hubs()
			var c: Vector2 = hubs[rng.randi_range(0, hubs.size() - 1)]
			var p := free_spot(v, c, 2.0, 7.0 if kind != "explorer" else 14.0)
			if p == Vector2.INF:
				return {}
			var a: Array = [["idle", "content"], ["lookout", "reveur"], ["stretch", "content"], ["think", "pensif"]][rng.randi_range(0, 3)]
			if kind == "courir":
				return _spot_at(p, Vector2.from_angle(rng.randf() * TAU), "idle", "rieur", [3, 6], {"court": true, "geste": "stretch", "rythme": 1.2})
			if a[0] == "stretch":
				return _spot_at(p, Vector2.from_angle(rng.randf() * TAU), "idle", a[1], [6, 14], {"geste": "stretch", "rythme": 3.5})
			return _spot_at(p, Vector2.from_angle(rng.randf() * TAU), a[0], a[1], [7, 18])
		"banc", "lire", "feu", "sieste":
			if kind == "feu":
				var f := main.outside.closest("feu", v.pos2() if not v.away else v.door())
				if f.x > 900.0:
					return {}                # plus aucun feu de camp sur l'île
				var q := free_spot(v, f, 1.5, 2.4)
				return _spot_at(q, (f - q).normalized(), "clap" if rng.randf() < 0.4 else "idle", "content", [14, 30]) if q != Vector2.INF else {}
			if kind == "sieste" and not Clock.is_between(12.5, 16.5):
				return {}
			if kind == "sieste":
				var t := _near_thing(v, "arbres", 0.95, 1.5)
				return _spot_at(t[0], -t[1], "sleep", "dort", [25, 45], {"dodo": true}) if not t.is_empty() else {}
			var seats: Array[Interactable] = []
			for l: Array in main.outside._acts.values():
				for i: Interactable in l:
					if i.kind == "assise" and i.enabled and not i.data.has("pris"):
						seats.append(i)
			for k in 4:
				if seats.is_empty():
					return {}
				var i: Interactable = seats[rng.randi_range(0, seats.size() - 1)]
				var at: Vector2 = i.data.at + i.data.face * 0.55
				if not main.walk.blocked(at, 0.2) and main.walk.connected(v.door(), at):
					return _spot_at(at, i.data.face, "sit", "pensif" if kind == "lire" else "content", [18, 40], {"siege": i})
			return {}
		"plage", "vue", "observer":
			if kind == "vue" and rng.randf() < 0.4:
				var b := Places.at("pierre", Vector2(1.4, 2.2))
				var p := free_spot(v, b, 0.2, 1.4)
				return _spot_at(p, Vector2(-0.6, -0.8), "lookout", "reveur", [14, 28]) if p != Vector2.INF else {}
			if kind == "observer" and Clock.is_between(19.0, 5.0):
				var p := free_spot(v, _hubs()[0], 3.0, 8.0)
				return _spot_at(p, Vector2(0.4, -1).normalized(), "lookout", "reveur", [16, 34]) if p != Vector2.INF else {}
			var s: Array = L.rivage[rng.randi_range(0, L.rivage.size() - 1)]
			var q := free_spot(v, Vector2(s[0], s[1]), 0.3, 1.8)
			return _spot_at(q, q.normalized(), "lookout" if rng.randf() < 0.5 else "idle", "content", [10, 22]) if q != Vector2.INF else {}
		"bavarder", "blague":
			var others: Array[Voisin] = []
			for w in all:
				var o := all[w] as Voisin
				if o and o != v and o.visible and not o.away and o.mode == Villager.Mode.BUSY and not o._is_seated() and o.friend == null:
					others.append(o)
			if others.is_empty():
				return {}
			var o: Voisin = others[rng.randi_range(0, others.size() - 1)]
			var d := (v.pos2() - o.pos2()).normalized()
			for a in [0.0, 0.6, -0.6, 1.4, -1.4]:
				var p := o.pos2() + d.rotated(a) * 1.15
				if not main.walk.blocked(p, 0.22):
					var s := _spot_at(p, -d.rotated(a), "idle", "rieur" if kind == "blague" else "content", [12, 22], {"ami": o.id})
					var a_ := v.id
					var b_ := o.id
					get_tree().create_timer(0.1).timeout.connect(func() -> void:
						if all.has(a_) and all.has(b_):          # l'île a pu changer entre-temps
							_pair(all[a_], all[b_]))
					return s
			return {}
		"fleurs", "insectes":
			var t := _near_thing(v, "fleurs", 0.55, 0.8)
			if t.is_empty():
				return {}
			if kind == "insectes":
				return _spot_at(t[0], t[1], "idle", "surpris", [8, 16], {"outil": "filet", "geste": "net", "rythme": 3.0})
			return _spot_at(t[0], t[1], "water", "content", [8, 16], {"outil": "arrosoir"})
		"potager":
			if Jeu.monde.champs.is_empty():
				return _make(v, "fleurs")
			var ks: Array = Jeu.monde.champs.keys()
			var k: String = ks[rng.randi_range(0, ks.size() - 1)]
			var c := main.garden.pos_of(k)
			if c == Vector2.INF:
				return {}
			var p := free_spot(v, c, 0.9, 1.5)
			return _spot_at(p, (c - p).normalized(), "water", "content", [8, 16], {"outil": "arrosoir"}) if p != Vector2.INF else {}
		"peche":
			var w := _shore(v)
			return _spot_at(w[0], w[1], "fish", "content", [24, 50], {"outil": "canne"}) if not w.is_empty() else {}
		"rocher", "cueillir":
			var t := _near_thing(v, "rochers" if kind == "rocher" else "arbres", 0.95, 1.25)
			if t.is_empty():
				return {}
			if kind == "rocher":
				return _spot_at(t[0], t[1], "idle", "content", [7, 14], {"outil": "pioche", "geste": "hack", "rythme": 1.9, "eclat": "etincelle"})
			return _spot_at(t[0], t[1], "idle", "content", [6, 12], {"geste": "pickup", "rythme": 3.2})
		"danse", "musique", "peindre", "sport":
			var hubs := _hubs()
			var p := free_spot(v, hubs[rng.randi_range(0, hubs.size() - 1)], 2.0, 6.0)
			if p == Vector2.INF:
				return {}
			var f := (main.player.pos2() - p).normalized()
			match kind:
				"danse":
					return _spot_at(p, f, "dance", "rieur", [12, 24])
				"musique":
					return _spot_at(p, f, "clap", "rieur", [10, 20])
				"peindre":
					return _spot_at(p, f, "think", "pensif", [10, 20], {"geste": "show", "rythme": 4.5})
			return _spot_at(p, f, "idle", "rieur", [9, 18], {"geste": ["stretch", "happy"][rng.randi_range(0, 1)], "rythme": 2.0})
		"visite":
			# chez un ami qui est chez lui en ce moment ; on préfère ceux que l'on aime bien
			var hosts := []
			var sum := 0.0
			for o: String in all:
				var h := all[o] as Voisin
				if h and h != v and h.away and h.chez == "" and h.home != "" and h._slot_for(Clock.hour) == Voisin.Moment.DEDANS and main.batiments.opened(h.home):
					var n := 6.0 + Esprit.bond(v.id, o)
					sum += n
					hosts.append([h, n])
			if hosts.is_empty() or not Clock.is_between(8.0, 21.0):
				return {}
			var r := rng.randf() * sum
			var host: Voisin = hosts[-1][0]
			for x: Array in hosts:
				r -= x[1]
				if r <= 0.0:
					host = x[0]
					break
			Esprit.befriend(v.id, host.id, 2)
			Esprit.remember(v.id, "chez", host.id)
			return _door_spot(v, host.home, [35, 60])
		"courses", "cafe":
			var shops: Array = ["cafe"] if kind == "cafe" else ["boutique", "jardinerie", "couture", "port", "atelier", "bibliotheque", "musee"]
			shops = shops.filter(func(b: String) -> bool:
				var h: Array = Db.batiments[b].get("heures", [0, 24])
				return b != v.home and main.batiments.opened(b) and Clock.is_between(float(h[0]), minf(float(h[1]), 24.0) - 0.5))
			if shops.is_empty():
				return {}
			var b: String = shops[rng.randi_range(0, shops.size() - 1)]
			if kind == "courses" and Commerce.SHOPS.has(b):
				var goods := Commerce.stock(b, Clock.today(), 10, Saison.of(), int(Jeu.home.graine)).filter(func(g: Dictionary) -> bool: return Db.items.has(g.id))
				if not goods.is_empty():
					Esprit.remember(v.id, "courses", "", Db.item_name(goods[rng.randi_range(0, goods.size() - 1)].id).to_lower())
			return _door_spot(v, b, [25, 45])
		"balade":
			var route := tour(v, 3)
			if route.size() < 2:
				return {}
			v.travel(route, "balade")
			var first := v._next
			v._next = {}
			Esprit.remember(v.id, "balade")
			return first
		"regarder":
			var pl := main.player
			if main.inside or not pl.visible or v.pos2().distance_to(pl.pos2()) > 26.0 or main.mode != Main.Mode.JEU:
				return {}
			var what := "nage" if pl.swimming else ("peche" if main.fishing.step != Peche.Etape.RIEN else ("roule" if pl.ride.id != "" else ("potager" if main.garden.covers(pl.pos2().x, pl.pos2().y) else "rien")))
			var p := free_spot(v, pl.pos2(), 1.9, 3.2)
			if p == Vector2.INF:
				return {}
			var l: Array = Causettes.book().regarde[what]
			Esprit.remember(v.id, "regarde")
			return _spot_at(p, (pl.pos2() - p).normalized(), "clap" if rng.randf() < 0.3 else "idle", "content", [8, 14], {"dit": Style.fill(String(l[rng.randi_range(0, l.size() - 1)]), {"j": Jeu.state.name})})
		"aider":
			# un coup de main au potager, si l'on s'entend bien : deux plants arrosés
			if Jeu.hearts(v.id) < 2 or Jeu.away():
				return {}
			var dry: Array = Jeu.monde.champs.keys().filter(func(k: String) -> bool: return Potager.thirsty(k))
			if dry.is_empty():
				return {}
			var c := main.garden.pos_of(dry[0])
			var p := free_spot(v, c, 0.8, 1.6) if c != Vector2.INF else Vector2.INF
			if p == Vector2.INF:
				return {}
			for k: String in dry.slice(0, 2):
				Jeu.monde.champs[k]["e"] = Clock.tour
				main.garden.refresh(k)
			Esprit.remember(v.id, "aide")
			return _spot_at(p, (c - p).normalized(), "water", "content", [9, 14], {"outil": "arrosoir"})
		"jouer":
			var toys := []
			for id: String in main.outside.store:
				var o: Dictionary = main.outside.store[id]
				if Db.items[o.i].get("cat", "") == "jeux" and Vector2(o.x, o.z).distance_to(v.pos2()) < 45.0:
					toys.append(Vector2(o.x, o.z))
			if toys.is_empty():
				return {}
			var c: Vector2 = toys[rng.randi_range(0, toys.size() - 1)]
			var p := free_spot(v, c, 0.9, 1.9)
			return _spot_at(p, (c - p).normalized(), "idle", "rieur", [12, 22], {"geste": ["jump", "happy", "clap"][rng.randi_range(0, 2)], "rythme": 2.0}) if p != Vector2.INF else {}
		"abri":
			var d := v.door()
			var p := free_spot(v, d, 0.2, 1.6)
			return _spot_at(p, Vector2(0, 1), "idle", "pensif", [12, 26]) if p != Vector2.INF else {}
	return {}


func _door_spot(v: Voisin, b: String, secs: Array) -> Dictionary:
	## Devant une porte, pour entrer.
	var d := main.batiments.threshold(b)
	var p := free_spot(v, d, 0.0, 0.7)
	return _spot_at(p if p != Vector2.INF else d, Vector2(0, -1), "idle", "content", secs, {"entre": b})


func tour(v: Voisin, n: int) -> Array:
	## Une promenade : quelques lieux de l'île, à la suite.
	var hubs := _hubs()
	var out := []
	for k in 12:
		if out.size() >= n:
			break
		var h: Vector2 = hubs[v._rng.randi_range(0, hubs.size() - 1)]
		var from: Vector2 = out[-1] if not out.is_empty() else v.pos2()
		if h == Vector2.INF or h.distance_to(from) < 8.0:
			continue
		var p := free_spot(v, h, 1.6, 5.0)
		if p != Vector2.INF:
			out.append(p)
	return out


func _pair(a: Voisin, b: Voisin) -> void:
	## Les deux bavards se retrouvent face à face une fois le premier arrivé.
	for k in 60:
		await get_tree().create_timer(0.3).timeout
		if not is_instance_valid(a) or not is_instance_valid(b) or b.mode != Villager.Mode.BUSY or a._spot.get("ami", "") != b.id:
			return
		if a.mode == Villager.Mode.BUSY and a.pos2().distance_to(b.pos2()) < 1.7:
			a.friend = b
			b.dir = (a.pos2() - b.pos2()).normalized()
			b._timer = maxf(b._timer, a._timer)
			return


func between() -> bool:
	## Vrai quand on a quitté un lieu et que l'autre n'est pas encore monté, derrière le voile : personne ne bouge en attendant.
	return main.data.id() != String(Jeu.visite.get("reve", ""))


func _hubs() -> Array:
	## Lieux de passage : maison, camp, ponton, bâtiments ouverts.
	if Nuages.here():
		return [Celestes.nook("celestine"), Vector2(0, 19)]
	if Cimes.here() != "":
		return [Ermites.nook(Ermites.of(Cimes.here())), Vector2(main.data.layout.depart[0], main.data.layout.depart[1])]
	if Jeu.in_town():
		return Citadins.HUBS
	var L: Dictionary = main.data.layout
	var h := [main.batiments.threshold("maison"), Vector2(L.camp.x, L.camp.z), Places.at("ponton", Vector2(0, -3.0)), Vector2(8.0, 14.0)]
	for id in Jeu.monde.batiments:
		var b: String = Jeu.monde.batiments[id].b
		if b != "maison" and Db.points.has(b):
			h.append(main.batiments.threshold(b))
	return h


func _near_thing(v: Voisin, list: String, rmin: float, rmax: float) -> Array:
	## Place libre à côté d'une plante ou d'un rocher : [position, direction].
	var ids: Array = Jeu.monde[list].keys()
	for k in 6:
		if ids.is_empty():
			return []
		var o: Dictionary = Jeu.monde[list][ids[v._rng.randi_range(0, ids.size() - 1)]]
		var c := Vector2(o.x, o.z)
		if c.distance_to(v.pos2()) > 38.0:
			continue
		var p := free_spot(v, c, rmin, rmax)
		if p != Vector2.INF:
			return [p, (c - p).normalized()]
	return []


func _shore(v: Voisin) -> Array:
	## Bord de l'eau accessible : [position, direction de l'eau].
	if Nuages.here():
		return []
	if Jeu.in_town():
		var q := Citadins.make(v, "quai", self)
		return [Vector2(q.p[0], q.p[1]), Vector2(0, 1)] if not q.is_empty() else []
	var L: Dictionary = main.data.layout
	for k in 12:
		var c := Places.at("ponton", Vector2(0, 8.0)) if k == 0 else Vector2.from_angle(v._rng.randf() * TAU) * v._rng.randf_range(20.0, 36.0)
		var p := free_spot(v, c, 0.1, 2.2)
		if p == Vector2.INF:
			continue
		for a in 12:
			var d := Vector2.from_angle(a * TAU / 12.0)
			var q := p + d * 2.4
			if main.world.data.height(q.x, q.y) < -0.25:
				return [p, d]
	return []


func place_of(fest: Dictionary) -> Vector2:
	## Centre de la fête : place du village (devant la maison), ponton ou belvédère.
	var L: Dictionary = main.data.layout
	match fest.lieu:
		"ponton":
			return Places.at("ponton", Vector2(0, -2.5))
		"belvedere":
			return Places.at("pierre", Vector2(1.8, 3.0))
	return main.batiments.door + main.batiments.facing * 6.0
