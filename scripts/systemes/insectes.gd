class_name Insectes
extends Systeme
## Insectes : chacun vit quelque part (fleurs, troncs, herbe, bord de l'eau, nuit, pluie). On s'approche en marchant :
## courir les fait partir. Un coup de filet, et la fiche rejoint la collection.

const MAX := 7
const NEAR := 6.0
const FAR := 19.0
const WEIGHT := [60.0, 24.0, 8.0, 2.2]
const SIZE := 1.35

var live: Array = []                 ## [{id, vie, node, at, to, home, inter, peur, t, …}]
var lucky := ""                      ## insecte imposé (essais)

var _t := 0.0
var _spawn := 0.0
var _rng := RandomNumberGenerator.new()


func _setup() -> void:
	_rng.randomize()


func clear() -> void:
	for b in live:
		_forget(b)
	live.clear()


func _forget(b: Dictionary) -> void:
	main.inter.remove(b.inter)
	b.node.queue_free()


static func pool(vie: String, season: String, hour: float, weather: String) -> Array:
	## Insectes possibles dans ce milieu : [[identifiant, poids], …]. La pluie ne garde que ses amis.
	var wet := weather in ["pluie", "orage", "neige"]
	if wet != (vie == "pluie") or weather == "vent" and vie in ["fleur", "eau"]:
		return []
	var luck := 1.9 if Effets.on("bonne_etoile") else 1.0
	var out := []
	for id: String in Db.items:
		var it: Dictionary = Db.items[id]
		if it.type == "insecte" and it.vie == vie and season in it.saisons and Peche.awake(it.heures, hour):
			out.append([id, WEIGHT[int(it.rarete)] * (luck if int(it.rarete) >= 2 else 1.0)])
	return out


func tick(delta: float) -> void:
	_t += delta
	if main.inside:
		return
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn = 0.9
		_populate()


func _process(delta: float) -> void:
	if main == null or main.inside:
		return
	delta = minf(delta, 0.05)
	for k in range(live.size() - 1, -1, -1):
		var b: Dictionary = live[k]
		_move(b, delta)
		if b.gone > 1.6:
			_forget(b)
			live.remove_at(k)


func _populate() -> void:
	var p := main.player.pos2()
	var season := Saison.of()
	var w := Saison.weather()
	for k in range(live.size() - 1, -1, -1):
		var b: Dictionary = live[k]
		var it: Dictionary = Db.items[b.id]
		if b.at2.distance_to(p) > FAR + 8.0 or not Peche.awake(it.heures, Clock.hour) and b.at2.distance_to(p) > 9.0:
			_forget(b)
			live.remove_at(k)
	if not Jeu.open("insectes") or live.size() >= MAX or Jeu.right() < Protocole.Droit.RAMASSER:
		return
	var ways := ["fleur", "fleur", "tronc", "sol", "eau", "nuit", "pluie", "pluie"]
	var vie: String = ways[_rng.randi_range(0, ways.size() - 1)]
	var id := Peche.pick(_rng, pool(vie, season, Clock.hour, w))
	if lucky != "":
		id = lucky
		vie = Db.items[id].vie
	if id == "":
		return
	var home := _home(vie, p)
	if home.is_empty():
		return
	add(id, home)


func _home(vie: String, p: Vector2) -> Dictionary:
	## Endroit où se poser : {p, y, ry, rx}.
	var D := main.world.data
	match vie:
		"fleur":
			var ids: Array = Jeu.monde.fleurs.keys()
			for n in 24:
				if ids.is_empty():
					return {}
				var f: String = ids[_rng.randi_range(0, ids.size() - 1)]
				var o: Dictionary = Jeu.monde.fleurs[f]
				var q := Vector2(o.x, o.z)
				if _range(q, p) and not Jeu.monde.pris.fleurs.has(f) and Saison.of() in Db.fleurs[o.t].saisons:
					return {"p": q, "y": D.height(q.x, q.y) + 0.50}
		"tronc":
			var ids: Array = Jeu.monde.arbres.keys()
			for n in 16:
				var o: Dictionary = Jeu.monde.arbres[ids[_rng.randi_range(0, ids.size() - 1)]] if not ids.is_empty() else {}
				if o.is_empty() or not _range(Vector2(o.x, o.z), p) or Monde.taille_arbre(o, Clock.day) < 1.0 or o.t == "sapin":
					continue
				# du côté du joueur, pour qu'on ait une chance de le voir
				var d := (p - Vector2(o.x, o.z)).normalized().rotated(_rng.randf_range(-0.7, 0.7))
				var r := (0.17 if o.t != "palmier" else 0.14) * float(o.s)
				var q := Vector2(o.x, o.z) + d * r
				if main.walk.blocked(Vector2(o.x, o.z) + d * 0.85, 0.22):
					continue
				return {"p": q, "y": D.height(o.x, o.z) + 0.92, "mur": atan2(d.x, d.y), "stand": Vector2(o.x, o.z) + d * 0.85}
		"sol", "nuit":
			for n in 14:
				var q := p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(NEAR, FAR - 4.0)
				if D.zone(q.x, q.y) == IslandData.Zone.HERBE and not main.walk.blocked(q, 0.25) and D.height(q.x, q.y) > 0.2 and not main.batiments.covers(q.x, q.y, 0.5):
					return {"p": q, "y": D.height(q.x, q.y) + (0.0 if vie == "sol" else 0.75)}
		"eau":
			var W := main.fishing.water
			for n in 26:
				var q := p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(NEAR, FAR - 3.0)
				if W.kind(q) in ["riviere", "lac", "etang"] and _bank(q) != Vector2.INF:
					return {"p": q, "y": W.level(q) + 0.55}
		"pluie":
			for n in 14:
				var q := p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(4.0, 12.0)
				if D.zone(q.x, q.y) in [IslandData.Zone.HERBE, IslandData.Zone.CHEMIN] and not main.walk.blocked(q, 0.25) and D.height(q.x, q.y) > 0.2:
					return {"p": q, "y": D.height(q.x, q.y)}
	return {}


func _range(q: Vector2, p: Vector2) -> bool:
	var d := q.distance_to(p)
	return d > NEAR and d < FAR


func _bank(q: Vector2) -> Vector2:
	## Berge accessible tout près d'un point d'eau.
	for k in 8:
		var b := q + Vector2.from_angle(k * TAU / 8.0) * 1.0
		if main.fishing.water.kind(b) == "" and not main.walk.blocked(b, 0.22) and main.walk.ground_ok(b.x, b.y):
			return b
	return Vector2.INF


func add(id: String, home: Dictionary) -> Dictionary:
	var it: Dictionary = Db.items[id]
	var node := Node3D.new()
	var mi := Modeles.show(id, main.world.objet_mat)
	mi.scale = Vector3.ONE * SIZE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 24.0
	node.add_child(mi)
	main.world.add_child(node)
	var b := {"id": id, "vie": it.vie, "node": node, "mesh": mi, "home": home, "at": Vector3(home.p.x, home.y, home.p.y), "at2": home.p, "to": Vector3(home.p.x, home.y, home.p.y),
		"yaw": _rng.randf() * TAU, "t": _rng.randf_range(1.0, 4.0), "gone": 0.0, "peur": 0.0, "s": _rng.randf() * 20.0, "hop": 0.0}
	if home.has("mur"):
		# collé au tronc, la tête vers le haut
		mi.rotation = Vector3(-PI * 0.5, 0, 0)
		b.yaw = home.mur
	b["inter"] = main.inter.add(Interactable.make("insecte", b.at, 1.65, "", "filet", {"b": b}, 2), true)
	if home.has("stand"):
		b.inter.stand = home.stand
	live.append(b)
	return b


func _flying(b: Dictionary) -> bool:
	return b.vie in ["fleur", "eau", "nuit"] and b.id not in ["i_coccinelle", "i_mante"]


func _move(b: Dictionary, delta: float) -> void:
	var i: Interactable = b.inter
	if b.gone > 0.0:
		# envolé : il monte en spirale et disparaît
		b.gone += delta
		b.at += Vector3(sin(_t * 5.0 + b.s) * 1.3, 2.6, cos(_t * 5.0 + b.s) * 1.3) * delta
		b.node.position = b.at
		b.node.rotation.y += delta * 6.0
		b.node.scale = Vector3.ONE * clampf(1.7 - b.gone, 0.0, 1.0)
		i.enabled = false
		return
	var pl := main.player
	var d: float = b.at2.distance_to(pl.pos2())
	var calm := 0.55 if Effets.on("patience") or Settings.get_v("easy") else 1.0
	if d < 2.9 and pl.speed > 2.5:
		b.peur += delta * 3.2 * calm
	elif d < 1.3 and pl.speed > 0.5:
		b.peur += delta * 0.42 * calm
	else:
		b.peur = maxf(0.0, b.peur - delta * 0.35)
	if b.peur >= 1.0:
		scare(b)
		return
	b.t -= delta
	var fly := _flying(b)
	if b.t <= 0.0:
		b.t = _rng.randf_range(1.6, 5.0)
		_wander(b)
	var to: Vector3 = b.to
	var g: Vector3 = to - b.at
	if g.length() > 0.03:
		var v := (0.75 if fly else (0.05 if b.vie == "pluie" else 0.30)) * delta
		b.at += g.normalized() * minf(v, g.length())
		if not b.home.has("mur"):
			b.yaw = lerp_angle(b.yaw, atan2(g.x, g.z), 1.0 - exp(-delta * 5.0))
	b.at2 = Vector2(b.at.x, b.at.z)
	var lift := 0.0
	if fly:
		lift = sin(_t * 2.6 + b.s) * 0.07 + sin(_t * 6.1 + b.s * 2.0) * 0.025
	elif b.hop > 0.0:
		b.hop = maxf(0.0, b.hop - delta * 2.2)
		lift = sin(b.hop * PI) * 0.22
	b.node.position = b.at + Vector3(0, lift, 0)
	b.node.rotation.y = b.yaw
	i.pos = Vector3(b.at.x, pl.global_position.y if absf(b.at.y - pl.global_position.y) < 2.4 else b.at.y, b.at.z)
	var known: bool = Jeu.state.collection.has(b.id)
	i.label = "Attraper" if Jeu.has_tool("filet") else "Observer"
	i.icon = "filet" if Jeu.has_tool("filet") else "oeil"
	if known and Jeu.has_tool("filet"):
		i.label = "Attraper : %s" % Db.items[b.id].nom.to_lower()


func _wander(b: Dictionary) -> void:
	match b.vie:
		"fleur":
			# il visite une autre fleur, pas trop loin de son massif
			var ids: Array = Jeu.monde.fleurs.keys()
			for n in 8:
				if ids.is_empty():
					break
				var o: Dictionary = Jeu.monde.fleurs[ids[_rng.randi_range(0, ids.size() - 1)]]
				var q := Vector2(o.x, o.z)
				if q.distance_to(b.home.p) < 4.5 and Saison.of() in Db.fleurs[o.t].saisons:
					b.to = Vector3(q.x, main.world.data.height(q.x, q.y) + 0.50, q.y)
					return
			var a := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.3, 1.2)
			b.to = Vector3(b.home.p.x + a.x, b.home.y, b.home.p.y + a.y)
		"nuit":
			var a := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.5, 2.0)
			var q: Vector2 = b.home.p + a
			b.to = Vector3(q.x, main.world.data.height(q.x, q.y) + _rng.randf_range(0.55, 1.05), q.y)
		"eau":
			for n in 6:
				var q: Vector2 = b.home.p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.4, 2.4)
				if main.fishing.water.kind(q) != "" and _bank(q) != Vector2.INF:
					b.to = Vector3(q.x, main.fishing.water.level(q) + _rng.randf_range(0.42, 0.70), q.y)
					return
		"sol", "pluie":
			var q: Vector2 = b.home.p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.2, 0.9)
			if not main.walk.blocked(q, 0.12):
				b.to = Vector3(q.x, main.world.data.height(q.x, q.y), q.y)
				if b.vie == "sol":
					b.hop = 1.0
					if b.at2.distance_to(main.player.pos2()) < 7.0 and b.id == "i_grillon":
						Son.play("tic", -20.0, 2.0)


func scare(b: Dictionary) -> void:
	b.gone = 0.01
	main.fx.burst("feuille" if b.vie == "tronc" else "poussiere", b.at, 4)


func act(i: Interactable) -> bool:
	if i.kind != "insecte":
		return false
	var b: Dictionary = i.data.b
	if not Jeu.has_tool("filet"):
		main.hud.toast("%s. Un filet permettrait de lui dire bonjour de plus près." % Db.items[b.id].nom, Db.icon(b.id))
		return true
	_swing(b)
	return true


func _swing(b: Dictionary) -> void:
	main._busy = true
	var pl := main.player
	pl.locked = true
	pl.stop_path()
	pl.face_toward(b.at)
	pl.avatar.hold_tool("filet")
	pl.avatar.play_action("net")
	await main._wait(0.34)
	Son.play("filet", -4.0, randf_range(0.95, 1.08))
	var hit: bool = b.gone == 0.0 and b.at2.distance_to(pl.pos2()) < 2.0
	if hit:
		var id: String = b.id
		b.node.visible = false
		b.gone = 9.0
		main.fx.burst("etoile", b.at, 9)
		var first := Jeu.discover(id)
		Jeu.stat("insectes")
		Jeu.gain(3 + int(Db.items[id].rarete) * 4 + (10 if first else 0))
		await main._wait(0.35)
		main.mode = Main.Mode.CINEMATIQUE
		main.hud.set_visible_hud(false)
		await main.celebrate(id, "", first, false)
		Jeu.add_item(id, 1, true)
		main.refresh_action()
		main._busy = false
		main._start_controls()
		return
	scare(b)
	Son.play("rate", -8.0)
	pl.avatar.set_expression("gene", 1.6)
	await main._wait(0.4)
	pl.avatar.hold_tool("")
	main._free()
