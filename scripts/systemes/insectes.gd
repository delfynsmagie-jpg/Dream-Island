class_name Insectes
extends Systeme
## Insectes : chacun vit quelque part (fleurs, troncs, herbe, bord de l'eau, nuit, pluie). On s'approche en marchant :
## courir les fait partir. Un coup de filet, et la fiche rejoint la collection. Il y en a toujours autour du joueur, en
## toute saison, et un petit éclat aide à les repérer sur l'écorce et dans l'herbe.

## combien on en veut autour du joueur, dans chaque milieu
const QUOTA := {"tronc": 6, "sol": 6, "fleur": 4, "eau": 2, "nuit": 3, "pluie": 3}
const NEAR := 5.0
const FAR := 20.0
const WEIGHT := [60.0, 24.0, 8.0, 2.2]
## un peu plus grands que nature : on les voit de loin
const SIZES := {"tronc": 2.9, "sol": 2.7, "fleur": 1.6, "eau": 1.6, "nuit": 1.6, "pluie": 1.8}
const GLINT := 3.4                   ## secondes entre deux éclats
const MOTS := 7                      ## nombres pour décrire un insecte à un ami : numéro, sorte, x, z, hauteur, sur un tronc ?, naissance
const FOULE := 34                    ## jamais plus que cela, ceux que voient les amis compris
## comment chacun s'échappe ; les autres ont des ailes et s'envolent
const WAYS := {"i_escargot": "coquille", "i_cloporte": "coquille", "i_phasme": "grimpe", "i_charancon": "grimpe", "i_punaise": "grimpe", "i_mante": "file", "i_gendarme": "file",
	"i_fourmi": "file", "i_bousier": "file", "i_millepattes": "file", "i_carabe": "file", "i_perce_oreille": "file", "i_sauterelle": "bond", "i_grillon": "bond", "i_boree": "bond"}

const GLOW := preload("res://assets/textures/p_etoile.png")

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
	## Insectes possibles dans ce milieu : [[identifiant, poids], …]. La pluie et la neige ne gardent que leurs amis.
	var wet := weather in ["pluie", "orage", "neige"]
	if vie == "pluie" and not wet or weather == "vent" and vie in ["fleur", "eau"]:
		return []
	var luck := 1.9 if Effets.on("bonne_etoile") else 1.0
	var out := []
	for id: String in Db.items:
		var it: Dictionary = Db.items[id]
		if it.type == "insecte" and it.vie == vie and (not wet or vie == "pluie" or it.has("pluie")) and Saison.suits(it.saisons, season) and Peche.awake(it.heures, hour):
			out.append([id, WEIGHT[int(it.rarete)] * (luck if int(it.rarete) >= 2 else 1.0)])
	return out


func tick(delta: float) -> void:
	_t += delta
	if main.inside:
		return
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn = 0.12 if live.size() < 8 else 0.5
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
	if not Jeu.open("insectes") or live.size() >= FOULE:
		return
	if lucky != "":
		if live.size() < 4:
			var at := _home(Db.items[lucky].vie, p)
			if not at.is_empty():
				add(lucky, at)
		return
	# le milieu qui en manque le plus d'abord
	var n := {}
	for b: Dictionary in live:
		if b.at2.distance_to(p) < FAR + 2.0:
			n[b.vie] = int(n.get(b.vie, 0)) + 1
	var ways: Array = QUOTA.keys().filter(func(v: String) -> bool: return int(n.get(v, 0)) < int(QUOTA[v]))
	ways.sort_custom(func(a: String, b: String) -> bool: return float(n.get(a, 0)) / QUOTA[a] < float(n.get(b, 0)) / QUOTA[b])
	for vie: String in ways:
		var id := Peche.pick(_rng, pool(vie, season, Clock.hour, w))
		var home := _home(vie, p) if id != "" else {}
		if not home.is_empty():
			add(id, home)
			return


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
				if _range(q, p) and not Jeu.monde.pris.fleurs.has(f) and Saison.suits(Db.fleurs[o.t].saisons):
					return {"p": q, "y": D.height(q.x, q.y) + 0.50}
		"tronc":
			var ids: Array = Jeu.monde.arbres.keys()
			for n in 24:
				var o: Dictionary = Jeu.monde.arbres[ids[_rng.randi_range(0, ids.size() - 1)]] if not ids.is_empty() else {}
				if o.is_empty() or not _range(Vector2(o.x, o.z), p) or Monde.taille_arbre(o, Clock.tour) < 1.0 or o.t == "sapin":
					continue
				# du côté du joueur, pour qu'on ait une chance de le voir
				var d := (p - Vector2(o.x, o.z)).normalized().rotated(_rng.randf_range(-0.7, 0.7))
				var r := (0.17 if o.t != "palmier" else 0.14) * float(o.s)
				var q := Vector2(o.x, o.z) + d * r
				if main.walk.blocked(Vector2(o.x, o.z) + d * 0.85, 0.22) or _taken(q, 0.5):
					continue
				return {"p": q, "y": D.height(o.x, o.z) + _rng.randf_range(0.72, 1.02), "mur": atan2(d.x, d.y), "stand": Vector2(o.x, o.z) + d * 0.85}
		"sol", "nuit":
			for n in 14:
				var q := p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(NEAR, FAR - 4.0)
				if D.zone(q.x, q.y) in ([IslandData.Zone.HERBE, IslandData.Zone.CHEMIN] if vie == "sol" else [IslandData.Zone.HERBE]) and not _taken(q, 1.6) and not main.walk.blocked(q, 0.25) and D.height(q.x, q.y) > 0.2 and not main.batiments.covers(q.x, q.y, 0.5):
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


func _taken(q: Vector2, r: float) -> bool:
	## Un autre insecte est déjà là.
	return live.any(func(b: Dictionary) -> bool: return b.at2.distance_to(q) < r)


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


func _roam(rng: RandomNumberGenerator, from: Vector2, vie: String, home: Dictionary) -> Vector2:
	## Où va-t-il ensuite ? Ne regarde que l'île : tous les téléphones répondent pareil (voir Ronde).
	var c: Vector2 = home.p
	match vie:
		"fleur":
			# il visite une autre fleur de son massif
			var l: Array = home.fleurs
			var k := rng.randi_range(0, l.size() * 2)
			return l[k] if k < l.size() else c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.3, 1.2)
		"nuit":
			return c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 2.0)
		"eau":
			for n in 6:
				var q := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.4, 2.4)
				if main.fishing.water.kind(q) != "" and _bank(q) != Vector2.INF:
					return q
		"sol", "pluie":
			var q := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.2, 0.9)
			if not main.walk.blocked(q, 0.12):
				return q
	return Vector2.INF


func _bed(c: Vector2) -> Array:
	## Les fleurs du massif, toujours dans le même ordre.
	var ids: Array = Jeu.monde.fleurs.keys().filter(func(f: String) -> bool:
		var o: Dictionary = Jeu.monde.fleurs[f]
		return Vector2(o.x, o.z).distance_to(c) < 4.5 and Saison.suits(Db.fleurs[o.t].saisons))
	ids.sort()
	return ids.map(func(f: String) -> Vector2: return Vector2(Jeu.monde.fleurs[f].x, Jeu.monde.fleurs[f].z))


func _high(b: Dictionary, q: Vector2) -> float:
	## À quelle hauteur il se tient, là.
	var D := main.world.data
	match b.vie:
		"fleur":
			return D.height(q.x, q.y) + 0.50
		"nuit":
			return D.height(q.x, q.y) + 0.80 + 0.25 * sin(float(b.s) + q.x * 1.7 + q.y)
		"eau":
			return main.fishing.water.level(q) + 0.55
		"tronc":
			return float(b.home.y)
	return D.height(q.x, q.y)            # au ras du sol, même en pente


# --- les mêmes pour tous (voir Vivants) ---

func pack() -> PackedInt32Array:
	var out := PackedInt32Array()
	for b: Dictionary in live:
		if b.gone > 0.0 or out.size() >= 34 * MOTS:
			continue
		out.append_array([int(b.cle), Vivants.number(b.id), roundi(b.home.p.x * 100.0), roundi(b.home.p.y * 100.0), roundi(float(b.home.y) * 100.0), roundi(float(b.home.mur) * 1000.0) if b.home.has("mur") else 99999, Vivants.clock_in(b.ne0)])
	return out


func _known(cle: int) -> Dictionary:
	for b: Dictionary in live:
		if int(b.cle) == cle:
			return b
	return {}


func meet(l: PackedInt32Array) -> void:
	## Ceux que voit un ami : on les voit aussi, au même endroit.
	for at in range(0, l.size() - MOTS + 1, MOTS):
		var id := Vivants.named(l[at + 1])
		if l[at] <= 0 or id == "" or Db.items[id].type != "insecte" or main.alive.is_lost(l[at]) or live.size() >= FOULE or not _known(l[at]).is_empty():
			continue
		var home := {"p": Vector2(l[at + 2], l[at + 3]) / 100.0, "y": clampf(l[at + 4] / 100.0, -2.0, 60.0)}
		if (home.p as Vector2).distance_to(main.player.pos2()) > FAR + 6.0:
			continue
		if l[at + 5] != 99999:
			home["mur"] = l[at + 5] / 1000.0
			home["stand"] = (home.p as Vector2) + Vector2(sin(home.mur), cos(home.mur)) * 0.69
		add(id, home, l[at], Vivants.clock_out(l[at + 6]))


func _share(b: Dictionary, what: String) -> void:
	if main.alive.company():
		main.alive.tell({"e": "i", "k": int(b.cle), "f": what})


func hears(_from: int, d: Dictionary) -> void:
	var k := Protocole.num(d.get("k"), 0, 1 << 30)
	var b := _known(k)
	match Protocole.text(d.get("f"), 6):
		"peur":
			if b.is_empty() or b.gone > 0.0 or b.has("cache"):
				return
			scare(b, false)
		"pris":
			main.alive.lost(k)
			if not b.is_empty() and b.gone == 0.0:
				b.node.visible = false
				b.gone = 9.0
				main.fx.burst("etoile", b.at, 9)


func add(id: String, home: Dictionary, cle := 0, born := -1.0) -> Dictionary:
	if cle == 0:
		cle = Vivants.fresh()
	if born < 0.0:
		born = Clock.live()
	var it: Dictionary = Db.items[id]
	if it.vie == "fleur":
		home["fleurs"] = _bed(home.p)
	var node := Node3D.new()
	var mi := Modeles.show(id, main.world.objet_mat)
	var size: float = SIZES[it.vie]
	mi.scale = Vector3.ONE * size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 30.0
	node.add_child(mi)
	node.scale = Vector3.ONE * 0.01
	main.world.add_child(node)
	var star := Sprite3D.new()
	star.texture = GLOW
	star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	star.shaded = false
	star.pixel_size = 0.0034
	star.modulate = Color(1.0, 0.96, 0.72, 0.0)
	star.position = Vector3(0, 0.16, 0.10) if home.has("mur") else Vector3(0, 0.24, 0)
	star.visibility_range_end = 16.0
	star.visible = false
	node.add_child(star)
	var b := {"id": id, "vie": it.vie, "node": node, "mesh": mi, "home": home, "at": Vector3(home.p.x, home.y, home.p.y), "at2": home.p, "to": Vector3(home.p.x, home.y, home.p.y),
		"yaw": float(cle % 628) / 100.0, "gone": 0.0, "peur": 0.0, "s": float(cle % 2000) / 100.0, "hop": 0.0, "ne": 0.0, "k": size, "star": star, "cle": cle, "ne0": born}
	b["ronde"] = Ronde.new(cle, born, home.p, _roam.bind(it.vie, home), Vector2.ONE * (0.75 if _flying(b) else (0.05 if it.vie == "pluie" else 0.30)), Vector2(1.0, 3.8))
	if not home.has("mur"):
		var now: Array = b.ronde.at(Clock.live())
		b.at = Vector3(now[0].x, _high(b, now[0]), now[0].y)
		b.at2 = now[0]
	if home.has("mur"):
		# collé au tronc, la tête vers le haut
		mi.rotation = Vector3(-PI * 0.5, 0, 0)
		b.yaw = home.mur
	b["inter"] = main.inter.add(Interactable.make("insecte", b.at, 1.65, "", "filet", {"b": b}, 2), true)
	if home.has("stand"):
		b.inter.stand = home.stand
	_name(b)
	live.append(b)
	return b


func _flying(b: Dictionary) -> bool:
	return b.vie in ["fleur", "eau", "nuit"] and b.id not in ["i_coccinelle", "i_mante"]


func _move(b: Dictionary, delta: float) -> void:
	var i: Interactable = b.inter
	if b.gone > 0.0:
		_escape(b, delta)
		b.node.scale = Vector3.ONE * clampf(1.7 - b.gone, 0.0, 1.0)
		i.enabled = false
		return
	if b.has("cache"):
		# rentré dans sa coquille : il attend que ça passe, puis pointe de nouveau le nez
		b.cache -= delta
		var k := clampf(minf(b.cache, 5.0 - b.cache) * 4.0, 0.0, 1.0)
		b.mesh.scale = Vector3.ONE * b.k * (Vector3(1.0, 1.0 - 0.10 * k, 1.0 - 0.34 * k) if b.id == "i_escargot" else Vector3(1.0 - 0.12 * k, 1.0 + 0.55 * k, 1.0 - 0.52 * k))
		if b.cache <= 0.0:
			b.erase("cache")
			b.mesh.scale = Vector3.ONE * b.k
			b.peur = 0.0
	if b.ne < 1.0:
		b.ne = minf(1.0, b.ne + delta * 2.5)       # il apparaît en douceur
		b.node.scale = Vector3.ONE * smoothstep(0.0, 1.0, b.ne)
	var pl := main.player
	var d: float = b.at2.distance_to(pl.pos2())
	_shine(b, d)
	var calm := 0.55 if Effets.on("patience") or Settings.get_v("easy") else 1.0
	if d < 2.9 and pl.speed > 2.5:
		b.peur += delta * 3.2 * calm
	elif d < 1.3 and pl.speed > 0.5:
		b.peur += delta * 0.42 * calm
	else:
		b.peur = maxf(0.0, b.peur - delta * 0.35)
	if b.peur >= 1.0:
		if not b.has("cache"):
			scare(b)
		if b.gone > 0.0:
			return
	var fly := _flying(b)
	if not b.home.has("mur") and not b.has("cache"):
		# sa promenade à lui, la même sur tous les téléphones
		var leg: int = b.ronde.leg
		var w: Array = b.ronde.at(Clock.live())
		var gap: Vector2 = (w[0] as Vector2) - b.at2
		b.at2 += gap.limit_length(maxf(1.2, gap.length() * 2.0) * delta) if gap.length() > 0.3 else gap * (1.0 - exp(-delta * 10.0))
		b.at = Vector3(b.at2.x, lerpf(b.at.y, _high(b, b.at2), 1.0 - exp(-delta * 7.0)) if fly else _high(b, b.at2), b.at2.y)
		if w[2]:
			b.yaw = lerp_angle(b.yaw, atan2(w[1].x, w[1].y), 1.0 - exp(-delta * 5.0))
			if b.ronde.leg != leg and WAYS.get(b.id, "") == "bond":
				b.hop = 1.0
				if d < 7.0 and b.id == "i_grillon":
					Son.play("tic", -20.0, 2.0)
	var lift := 0.0
	if fly:
		lift = sin(_t * 2.6 + b.s) * 0.07 + sin(_t * 6.1 + b.s * 2.0) * 0.025
	elif b.hop > 0.0:
		b.hop = maxf(0.0, b.hop - delta * 2.2)
		lift = sin(b.hop * PI) * 0.22
	b.node.position = b.at + Vector3(0, lift, 0)
	b.node.rotation.y = b.yaw
	i.pos = Vector3(b.at.x, pl.global_position.y if absf(b.at.y - pl.global_position.y) < 2.4 else b.at.y, b.at.z)
	_name(b)


func _shine(b: Dictionary, d: float) -> void:
	## Un petit éclat de temps en temps, sur ceux que l'écorce ou l'herbe cachent.
	if b.vie in ["fleur", "eau", "nuit"]:
		return
	var u := fmod(_t + b.s, GLINT) / 0.7
	var on: bool = u < 1.0 and d > 1.6 and d < 15.0
	var s: Sprite3D = b.star
	if s.visible != on:
		s.visible = on
	if on:
		var k := sin(u * PI)
		s.modulate.a = k * 0.95
		s.scale = Vector3.ONE * (0.55 + 0.75 * k)


func _name(b: Dictionary) -> void:
	## Ce que propose le bouton, dès la première image.
	var i: Interactable = b.inter
	var known: bool = Jeu.state.collection.has(b.id)
	i.label = "Attraper" if Jeu.has_tool("filet") else "Observer"
	i.icon = "filet" if Jeu.has_tool("filet") else "oeil"
	i.enabled = Jeu.right() >= Protocole.Droit.RAMASSER      # en simple visite, on les voit, sans pouvoir les prendre
	if known and Jeu.has_tool("filet"):
		i.label = "Attraper : %s" % Db.items[b.id].nom.to_lower()


func _escape(b: Dictionary, delta: float) -> void:
	## Il s'en va, à sa façon : les ailes en spirale, les pattes au sol ou le long du tronc.
	b.gone += delta
	var way: String = WAYS.get(b.id, "vol")
	if way == "vol":
		b.at += Vector3(sin(_t * 5.0 + b.s) * 1.3, 2.6, cos(_t * 5.0 + b.s) * 1.3) * delta
		b.node.position = b.at
		b.node.rotation.y += delta * 6.0
		return
	if way == "grimpe":
		b.at.y += 0.55 * delta
		b.node.position = b.at
		return
	if not b.has("fuite"):
		var a: Vector2 = b.at2 - main.player.pos2()
		b["fuite"] = a.normalized() if a.length() > 0.05 else Vector2.from_angle(b.s)
	var q: Vector2 = b.at2 + b.fuite * delta * (2.6 if way == "bond" else 1.5)
	if main.walk.blocked(q, 0.05) or not main.walk.ground_ok(q.x, q.y):
		b.fuite = (b.fuite as Vector2).rotated(0.9)
	else:
		b.at2 = q
	b.at = Vector3(b.at2.x, main.world.data.height(b.at2.x, b.at2.y), b.at2.y)
	b.node.position = b.at + Vector3(0, absf(sin(b.gone * PI * 1.9)) * 0.34 if way == "bond" else 0.0, 0)
	b.node.rotation.y = atan2(b.fuite.x, b.fuite.y)


func scare(b: Dictionary, say := true) -> void:
	if say:
		_share(b, "peur")
	if WAYS.get(b.id, "vol") == "coquille":
		b["cache"] = 5.0                 # un escargot ne s'enfuit pas : il ferme la porte
		return
	b.gone = 0.01
	main.alive.lost(int(b.cle))
	main.fx.burst("feuille" if b.vie == "tronc" else "poussiere", b.at, 4)


func _tree() -> Interactable:
	## L'arbre à portée de main, quand un insecte lui a pris le bouton.
	var i := main.inter.closest(main.player.global_position, "arbre")
	return i if i != null and not i.data.get("jeune", false) else null


func _under() -> Interactable:
	## Ce que l'on ferait ici si l'insecte n'y était pas : boire, s'asseoir, ouvrir, parler…
	return main.inter.best(main.player.global_position, main.player.dir, null, "insecte")


func extras(i: Interactable) -> Array:
	## Un insecte a pris le bouton : tout ce que l'on fait d'ordinaire à cet endroit reste proposé à côté.
	if i.kind != "insecte" or main.inside:
		return []
	var a := _tree()
	var out := main._extras(a) + [["secouer", "Secouer l'arbre", "arbre"]] if a != null else []
	var o := _under()
	if o != null and o.kind != "arbre":
		out.append(["dessous", o.label, o.icon])
	return out


func second(i: Interactable, kind: String) -> bool:
	if i.kind != "insecte" or kind not in ["secouer", "bois", "abattre", "dessous"]:
		return false
	if kind == "dessous":
		var o := _under()
		if o != null:
			main._act(o)
		return true
	var a := _tree()
	if a != null and kind == "secouer":
		main._act(a)
	elif a != null:
		main.second_on(a, kind)
	return true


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
		main.alive.lost(int(b.cle))
		_share(b, "pris")
		main.fx.burst("etoile", b.at, 9)
		var first := Jeu.discover(id)
		Jeu.stat("insectes")
		Jeu.wear("filet")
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
