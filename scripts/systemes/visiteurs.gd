class_name Visiteurs
extends Systeme
## La cabane des visiteurs, au bord de l'eau, et la barque qui les amène : on les voit venir du large, accoster, débarquer, puis repartir.
## La cabane reste là toute l'année ; sa lanterne brille quand quelqu'un y loge.

const PLACE := [Vector2(9.4, 36.3), 270.0]          ## au bord de la crique, la porte vers la mer
const DEMI := Vector2(1.44, 1.72)                   ## ce qu'elle occupe au sol, perron compris
const PERRON := 0.40                                ## le perron déborde devant : le milieu de l'emprise n'est pas celui des murs
const PLAGE := Vector2(3.6, 37.4)                   ## là où la barque touche le sable
const CAP := 92.0                                   ## son cap, une fois échouée : l'avant vers la plage
const ROUTE := [Vector2(-16.0, 82.0), Vector2(2.0, 60.0), Vector2(-4.0, 37.6)]      ## d'où elle vient, et comment elle tourne
const TRAJET := 15.0                                ## secondes entre le large et le sable
const BANC := Vector3(0, -0.10, -0.62)              ## la place assise, dans la barque
const QUILLE := 0.20                                ## ce que la coque enfonce dans l'eau, ou dans le sable

static var film := true                             ## les essais s'en passent : une petite scène leur prendrait la main

var boat: Node3D
var _door := Vector2.INF
var _act: Interactable
var _trip := {}                                     ## traversée en cours : t, v (qui est à bord), aller, film
var _t := 0.0
var _look := 0.0


static func lodger() -> String:
	## Celui qui loge à la cabane en ce moment, « » si elle est vide.
	for w: String in Habitants.everyone():
		if Residents.is_one(w) and Habitants.state(w) == "tente":
			return w
	return ""


func here() -> bool:
	return not Jeu.away() and not Jeu.creative()


# --- la cabane ----------------------------------------------------------------------------------------------------------

func load_world() -> void:
	if here():
		build()


func clear() -> void:
	_stop()
	_door = Vector2.INF
	if _act:
		main.inter.remove(_act)
		_act = null
	main.batiments.put_cabin(Vector2.INF)


func build() -> void:
	## Pose la cabane, une fois pour toutes, au plus près de l'eau, là où rien ne gêne. Les amis la voient au même endroit.
	if _door != Vector2.INF:
		return
	var o: Dictionary = Jeu.monde.get_or_add("reperes", {}).get("cabane", {})
	var at := [o.x, o.z, o.r] if not o.is_empty() else []
	if at.size() != 3 or not Jeu.guest() and not _fits(Vector2(at[0], at[1]), at[2]):
		var c := _spot()
		at = [snappedf(c.x, 0.01), snappedf(c.y, 0.01), PLACE[1]]
		if not Jeu.guest():
			Jeu.monde.reperes["cabane"] = {"x": at[0], "z": at[1], "r": at[2]}
	var p := Vector2(at[0], at[1])
	var who := lodger()
	main.batiments.put_cabin(p, at[2], maxi(Habitants.everyone().find(who), 0), DEMI, PERRON, who != "")
	_door = p + _front(at[2]) * 2.95
	_act = main.inter.add(Interactable.make("cabane", Vector3(_door.x, main.data.height(_door.x, _door.y) + 0.8, _door.y) - Vector3(_front(at[2]).x, 0, _front(at[2]).y) * 0.8, 1.35, "La cabane des visiteurs", "tente", {}, -1))


func rebuild() -> void:
	## Elle vient d'être déplacée.
	_door = Vector2.INF
	if _act:
		main.inter.remove(_act)
		_act = null
	main.batiments.put_cabin(Vector2.INF)
	build()


static func _front(r: float) -> Vector2:
	return Vector2(sin(deg_to_rad(r)), cos(deg_to_rad(r)))


func door() -> Vector2:
	## Au pied des marches : c'est là que l'on trouve le visiteur.
	build()
	return _door


func _fits(c: Vector2, r: float) -> bool:
	var f := _front(r)
	var step := c + f * 2.95
	for q: Vector2 in [c - f * 1.3, c, c + f * 1.6, step, c + f.orthogonal() * 1.4, c - f.orthogonal() * 1.4]:
		if not main.data.zone(q.x, q.y) in [IslandData.Zone.HERBE, IslandData.Zone.SABLE] or main.data.height(q.x, q.y) < 0.10 or main.data.slope(q.x, q.y) > 0.55:
			return false
	return main.walk.hit(c + f * PERRON, DEMI, deg_to_rad(r)) == WalkMap.NONE and not main.walk.blocked(step, 0.3)


func _spot() -> Vector2:
	var best: Vector2 = PLACE[0]
	for ring in 14:
		for k in (1 if ring == 0 else 14):
			var c: Vector2 = PLACE[0] + Vector2.from_angle(k * TAU / 14.0) * ring * 0.7
			if _fits(c, PLACE[1]) and not _claimed(c):
				return c
	return best


func _claimed(c: Vector2) -> bool:
	for z: Array in main.batiments.reserved() + main.places.keep_clear():
		if c.distance_to(z[0]) < float(z[1]) + 2.0:
			return true
	return false


func keep_clear() -> Array:
	## Ce qu'il faut laisser libre autour d'elle : [centre, rayon].
	return [[main.batiments.cabin_at(), 2.7], [_door, 1.3]] if _door != Vector2.INF else []


func on_map() -> Array:
	return [["La cabane des visiteurs", main.batiments.cabin_at(), "tente"]] if _door != Vector2.INF else []


func act(i: Interactable) -> bool:
	if i.kind != "cabane":
		return false
	var who := lodger()
	Son.play("declic", -6.0, 0.8)
	if who == "":
		main.hud.toast("Personne pour l'instant. Prochain bateau : %s" % Saison.ahead(int(Residents.store().prochain)), Style.icon("ancre"))
	elif not Jeu.flag("rencontre_" + who):
		main.hud.toast("Quelqu'un loge ici. Va faire connaissance !", Style.icon("tente"))
	elif Residents.invited(who):
		main.hud.toast("%s attend sa maison ici" % Db.habitants[who].nom, Style.icon("tente"))
	else:
		var n := Residents.days_left()
		main.hud.toast("%s loge ici encore %s" % [Db.habitants[who].nom, "aujourd'hui" if n <= 1 else "%d jours" % n], Style.icon("tente"))
	return true


# --- la barque -------------------------------------------------------------------------------------------------------------

func world_ready() -> void:
	if here() and lodger() != "":
		_put_boat(lodger())


func _put_boat(who: String) -> void:
	if not is_instance_valid(boat):
		boat = Vehicules.model("bateau", maxi(Habitants.everyone().find(who), 0) + 1)
		main.world.add_child(boat)
	_steer(1.0, deg_to_rad(CAP))


func _steer(u: float, yaw: float) -> void:
	var p := (ROUTE[0] as Vector2).bezier_interpolate(ROUTE[1], ROUTE[2], PLAGE, u)
	# elle flotte, puis sa quille glisse sur le sable et l'avant monte : le sable ne rentre jamais dedans
	var ahead := Vector2(sin(yaw), cos(yaw))
	var bow := p + ahead
	var back := p - ahead
	var swell := sin(_t * 1.3) * 0.028
	var y1 := maxf(swell, main.data.height(bow.x, bow.y) + QUILLE)
	var y0 := maxf(swell, main.data.height(back.x, back.y) + QUILLE)
	var still := clampf((y1 - swell) * 8.0, 0.0, 1.0)
	boat.position = Vector3(p.x, (y0 + y1) * 0.5, p.y)
	boat.rotation = Vector3(sin(_t * 1.4 + 0.6) * 0.018 * (1.0 - still) - atan2(y1 - y0, 2.0), yaw, sin(_t * 1.05) * 0.032 * (1.0 - still))


func _yaw(u: float) -> float:
	var a := (ROUTE[0] as Vector2).bezier_interpolate(ROUTE[1], ROUTE[2], PLAGE, maxf(u - 0.01, 0.0))
	var b := (ROUTE[0] as Vector2).bezier_interpolate(ROUTE[1], ROUTE[2], PLAGE, minf(u + 0.01, 1.0))
	return atan2(b.x - a.x, b.y - a.y)


func _can_show() -> bool:
	## Dehors, sur l'île, l'écran ouvert : on peut voir la mer.
	return here() and not main.inside and main.voile.is_open() and main.mode not in [Main.Mode.CHARGEMENT, Main.Mode.TITRE]


func arrive(who: String, v: Voisin) -> void:
	## Il débarque. Si l'on est dehors, la barque arrive vraiment du large ; sinon, elle est déjà là.
	_stop()
	main.batiments.light_cabin(true)
	_put_boat(who)
	if not _can_show():
		v.force_near(door(), Vector2(0.2, 1.0))
		return
	_sit(v)
	_trip = {"t": 0.0, "v": v, "aller": true, "film": false}
	_steer(0.0, _yaw(0.0))
	_carry()


func leave(v: Voisin) -> void:
	## Il reprend la mer, et sa barque l'emmène.
	_stop()
	main.batiments.light_cabin(false)
	if not _can_show() or not is_instance_valid(boat):
		v.queue_free()
		_sink()
		return
	_sit(v)
	_trip = {"t": 0.0, "v": v, "aller": false, "film": true}
	_carry()


func _sit(v: Voisin) -> void:
	v.set_process(false)
	v.inter.enabled = false
	v.visible = true
	v.rig.play_loop("sit", 0.0)


func _carry() -> void:
	var v: Voisin = _trip.v if is_instance_valid(_trip.v) else null
	if is_instance_valid(v):
		v.global_transform = Transform3D(boat.global_transform.basis.orthonormalized(), boat.global_transform * BANC)


func _stop() -> void:
	## Coupe court : on entre quelque part, on quitte l'île… Chacun se retrouve là où il allait.
	if _trip.is_empty():
		return
	var trip := _trip
	_trip = {}
	if trip.aller:
		if is_instance_valid(trip.v):
			_ashore(trip.v, door())
		if is_instance_valid(boat):
			_steer(1.0, deg_to_rad(CAP))
	else:
		if is_instance_valid(trip.v):
			trip.v.queue_free()
		_sink()


func _sink() -> void:
	if is_instance_valid(boat):
		boat.queue_free()
	boat = null


func _ashore(v: Voisin, p: Vector2) -> void:
	v.rotation = Vector3.ZERO
	v.set_process(true)
	v.inter.enabled = true
	v.force_near(p, Vector2(0.2, 1.0))


func _process(delta: float) -> void:
	## Pas dans « tick » : pendant la petite scène de l'arrivée, le jeu se fige, mais la barque, elle, avance.
	if main == null or not is_instance_valid(boat):
		return
	delta = minf(delta, 0.1)
	_t += delta
	if _trip.is_empty():
		_steer(1.0, deg_to_rad(CAP))
		_look -= delta
		if _look <= 0.0:
			_look = 2.0
			if lodger() == "" and boat.global_position.distance_to(main.player.global_position) > 26.0:
				main.batiments.light_cabin(false)
				_sink()                     # il a sa maison maintenant : la barque est rentrée sans que l'on y pense
		return
	if not _can_show() or not is_instance_valid(_trip.v):
		_stop()
		return
	_trip.t += delta / TRAJET
	var k := clampf(_trip.t, 0.0, 1.0)
	if _trip.aller:
		var u := 1.0 - pow(1.0 - k, 1.7)                      # elle ralentit en approchant
		_steer(u, lerp_angle(_yaw(u), deg_to_rad(CAP), smoothstep(0.86, 1.0, u)))
	else:
		var u := 1.0 - pow(maxf(k - 0.10, 0.0) / 0.90, 1.7)      # elle vire d'abord sur place, puis prend de la vitesse
		_steer(u, lerp_angle(deg_to_rad(CAP), _yaw(u) + PI, smoothstep(0.0, 0.13, k)))
	_carry()
	_look -= delta
	if _look <= 0.0:
		_look = 0.22
		var back := boat.global_transform * Vector3(0, 0.0, -1.35)
		if boat.global_position.distance_to(main.player.global_position) < 46.0 and (k < 0.94 or not _trip.aller):
			main.fx.burst("eau", Vector3(back.x, 0.06, back.z), 3)
	if _trip.aller and not _trip.film and k > 0.50:
		_trip.film = true
		_film()
	if k >= 1.0:
		var v: Voisin = _trip.v
		if _trip.aller:
			_trip = {}
			Son.play("poser", -6.0, 0.8)
			_ashore(v, Vector2(main.walk.nearest_free(PLAGE + Vector2(2.6, 0.2))))
			v.rig.play_action("wave")
			main.get_tree().create_timer(2.4).timeout.connect(func() -> void:
				if is_instance_valid(v) and v.pos2().distance_to(PLAGE) < 5.0 and not main.talk_with:
					v.walk_to(door()))
		else:
			_stop()


func _film() -> void:
	## La caméra va voir la barque accoster, si le joueur a les mains libres et ne bouge pas. Près de la plage, il la voit de ses yeux.
	if not film or main.player.pos2().distance_to(PLAGE) < 24.0 or main.player.speed > 0.1:
		return
	if main.mode != Main.Mode.JEU or main._busy or main.panel != null or main.player.locked or main.player.path.size() > 0 or main.hud.stick != Vector2.ZERO or main.sea.aboard() or main.inter.only.size() > 0:
		return
	main._busy = true
	main.mode = Main.Mode.CINEMATIQUE
	main.player.locked = true
	main.hud.set_visible_hud(false)
	main.cam.set_shot(Vector3(0.6, 2.9, 46.6), Vector3(4.9, 0.9, 36.9), 40.0)
	Son.play("corne", -12.0, 1.25)
	var t0 := Time.get_ticks_msec()
	while not _trip.is_empty() and Time.get_ticks_msec() - t0 < 25000:      # sur un téléphone lent, la barque met plus longtemps
		await main.get_tree().process_frame
	await main._wait(1.6)
	main._busy = false
	if main.mode == Main.Mode.CINEMATIQUE:
		main.cam.clear_shot()
		main._start_controls()
