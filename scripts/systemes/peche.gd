class_name Peche
extends Systeme
## Pêche : des ombres nagent dans chaque eau ; on lance, on attend la touche, on ferre, puis on remonte la ligne
## en surveillant sa tension. Ce qui mord dépend de l'eau, de la saison, de l'heure et du temps.

signal finished(id: String)          ## « » si le poisson s'est sauvé

const WEIGHT := [60.0, 24.0, 8.0, 2.2]      ## chances selon la rareté
const SHADOWS := 7
const NEAR := 4.5
const FAR := 17.0
const AU_BORD := 1.4                ## sur un quai ou un ponton, on pêche à moins de cette distance du bord
const LENGTH := [0.55, 0.75, 1.0, 1.3, 1.7, 2.2]

## Les géants des eaux sombres : modèle, longueur, balancement, ondes le long du corps, salut des nageoires, profondeur de nage.
const GEANTS := {
	"p_requin_baleine": ["requin_baleine", 9.4, 0.42, 4.2, 0.0, -0.66],
	"p_lune_geante": ["lune_geante", 4.3, 0.05, 1.0, 0.62, -0.42],
	"p_regalec_geant": ["regalec_geant", 12.8, 0.90, 9.5, 0.0, -0.30],
}
const RARE := 7                      ## il en passe un une demi-heure sur sept…
const PATIENCE := 4                  ## … et jamais plus de quatre demi-heures en mer sans en voir un
const VISITE := 170.0                ## secondes qu'il reste près du bateau

enum Etape { RIEN, LANCE, ATTENTE, TOUCHE, REMONTE, FIN }

var water: Eaux:                     ## l'inventaire des eaux, dressé sur un autre cœur ; on ne l'attend que si on le demande trop tôt
	get:
		if _water == null:
			_water = _brewed()
		return _water
var _water: Eaux
var _box := []
var _job := -1
var _of: IslandData                  ## l'île que décrit cet inventaire
var _dug := false                    ## des eaux ont été creusées sur l'île affichée
var step := Etape.RIEN
var spot := Vector2.INF              ## où flotte le bouchon
var fish := {}                       ## poisson qui a mordu : ombre
var tension := 0.0
var progress := 0.0
var ui: PecheUI
var held := false
var lucky := ""                      ## poisson imposé (essais)

var _shadows: Array = []             ## [{node, id, p, dir, to, kind, k, t}]
var _place: Interactable
var _t := 0.0
var _spawn := 0.0
var _bob: MeshInstance3D
var _line: MeshInstance3D
var _lure := {}
var _nibbles := 0
var _wait := 0.0
var _bite := 0.0
var _pull := 0.0
var _pull_in := 1.0
var _over := 0.0
var _rng := RandomNumberGenerator.new()
var _shake := 0.0
var _shader: Shader = preload("res://shaders/ombre_poisson.gdshader")
var _deep := 0.0                     ## secondes passées dans les eaux sombres, ce tour-ci
var _deep_turn := -1
var _met := -1                       ## tour où un géant est déjà venu


func _setup() -> void:
	_rng.randomize()
	_brew()
	_place = Interactable.make("eau_peche", Vector3.ZERO, 1.3, "Pêcher", "canne", {}, -1)
	_place.enabled = false
	main.inter.add(_place, true)
	_bob = MeshInstance3D.new()
	_bob.mesh = Modeles.mesh("outils", "bouchon")
	_bob.material_override = Modeles.objet()
	_bob.visible = false
	main.world.add_child(_bob)
	_line = MeshInstance3D.new()
	_line.mesh = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 1, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_line.material_override = m
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line.visible = false
	main.world.add_child(_line)


func load_world() -> void:
	_place.enabled = false
	if _of != main.data or not Jeu.monde.eau.is_empty() or _dug:
		_brew()
	_dug = not Jeu.monde.eau.is_empty()


func _brew() -> void:
	## Regarde chaque point d'eau de l'île. Le calcul travaille sur une copie figée, pendant que le jeu continue.
	_finish()
	_water = null
	_of = main.data
	var d := main.data.frozen()
	var b := [null]
	_box = b
	_job = WorkerThreadPool.add_task(func() -> void: b[0] = Eaux.new(d), false, "Eaux de l'île")


func _finish() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1


func _brewed() -> Eaux:
	_finish()
	var e: Eaux = _box[0]
	e.cover = _covered
	return e


func _covered(p: Vector2) -> bool:
	## Le grand quai, un ponton, un pont ou le paquebot sont au-dessus : on ne pêche pas à travers les planches.
	var y := water.level(p)
	if main.walk.floor_at(p.x, p.y) > y + 0.05:
		return true
	return main.batiments.others.any(func(s: Dictionary) -> bool: return not s.is_empty() and Batiments.holds(s, Vector3(p.x, y + 0.35, p.y), 0.35))


func _exit_tree() -> void:
	_finish()


func water_changed() -> void:
	## Le joueur a creusé ou rebouché : les poissons découvrent les nouvelles eaux.
	_dug = true
	clear()
	_brew()


func clear() -> void:
	for s in _shadows:
		s.node.queue_free()
	_shadows.clear()


func room_ready(_r: Interieur) -> void:
	_place.enabled = false               # on ne pêche pas dans le salon, même en arrivant du bord de l'eau


# --- qui nage là ? (sans affichage, vérifié par les tests) ----------------------------------------------------

static func pool(kind: String, season: String, hour: float, weather: String) -> Array:
	## Poissons possibles et leur poids : [[identifiant, poids], …].
	var out := []
	var luck := 1.9 if Effets.on("bonne_etoile") else 1.0
	for id: String in Db.items:
		var it: Dictionary = Db.items[id]
		if it.type != "poisson" or not kind in it.eaux or not Saison.suits(it.saisons, season) or not awake(it.heures, hour):
			continue
		if not it.meteo.is_empty() and not weather in it.meteo:
			continue
		var r := int(it.rarete)
		out.append([id, WEIGHT[r] * (luck if r >= 2 else 1.0) * (2.5 if not it.meteo.is_empty() else 1.0)])
	return out


static func awake(hours: Array, h: float) -> bool:
	var a := float(hours[0])
	var b := float(hours[1])
	return (h >= a and h < b) if a < b else (h >= a or h < b)


static func pick(rng: RandomNumberGenerator, list: Array) -> String:
	var total := 0.0
	for x: Array in list:
		total += float(x[1])
	var r := rng.randf() * total
	for x: Array in list:
		r -= float(x[1])
		if r <= 0.0:
			return x[0]
	return list[-1][0] if not list.is_empty() else ""


static func size_of(rng: RandomNumberGenerator, id: String) -> float:
	## Taille en centimètres : les géants sont rares.
	var t: Array = Db.items[id].taille_cm
	var k := clampf((rng.randf() + rng.randf() + rng.randf()) / 3.0 + (0.22 if rng.randf() < 0.06 else 0.0), 0.0, 1.0)
	return snappedf(lerpf(float(t[0]), float(t[1]), k), 0.1)


# --- ombres -------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_t += delta
	if main.inside or Nuages.here():         # au bord d'un nuage, il n'y a que du vide
		return
	water.afloat = main.player.floats() or main.sea.at_sea()      # on monte à bord, on en descend : les poissons d'à côté restent là, ceux du large viennent plus loin
	_spawn -= delta
	if _spawn <= 0.0:
		_spawn = 0.8
		_populate()
		_look_for_giant(0.8)
		_offer()


func _process(delta: float) -> void:
	if main == null or main.inside:
		return
	for s: Dictionary in _shadows:
		_swim(s, minf(delta, 0.05))
	if step != Etape.RIEN:
		_step(minf(delta, 0.05))
		_draw_line()


func _populate() -> void:
	var p := main.player.pos2()
	for k in range(_shadows.size() - 1, -1, -1):
		var s: Dictionary = _shadows[k]
		if s != fish and s != _lure and (s.p.distance_to(p) > (FAR + 7.0 if not s.has("geant") else 48.0) or s.k <= 0.0 and s.gone):
			s.node.queue_free()
			_shadows.remove_at(k)
	if _shadows.size() >= SHADOWS or not Jeu.open("peche"):
		return
	if water.afloat and water.high_sea(p):
		# au large, il y en a partout sous la coque
		var at := p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(NEAR + 0.6, FAR - 4.0)
		var who := pick(_rng, pool("large", Saison.of(), Clock.hour, Saison.weather()))
		if who != "" and water.kind(at) == "large":
			_add(who, "large", at)
		return
	var near := []
	for kind: String in water.points:
		for q: Vector2 in water.points[kind]:
			var d := q.distance_squared_to(p)
			if d > NEAR * NEAR and d < FAR * FAR:
				near.append([kind, q])
	if near.is_empty():
		return
	var c: Array = near[_rng.randi_range(0, near.size() - 1)]
	for k in 4:
		if water.open_sky(c[1]):
			break                        # une ombre sous le quai ne se verrait pas : on en cherche une ailleurs
		c = near[_rng.randi_range(0, near.size() - 1)]
	var id := pick(_rng, pool(c[0], Saison.of(), Clock.hour, Saison.weather()))
	if id != "":
		_add(id, c[0], c[1])


func _add(id: String, kind: String, p: Vector2) -> Dictionary:
	var node := MeshInstance3D.new()
	var q := PlaneMesh.new()
	var l: float = LENGTH[clampi(int(Db.items[id].ombre) - 1, 0, LENGTH.size() - 1)]
	q.size = Vector2(l, l * 0.5)
	node.mesh = q
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("force", 0.0)
	m.set_shader_parameter("graine", _rng.randf() * 9.0)
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.world.add_child(node)
	var s := {"node": node, "mat": m, "id": id, "kind": kind, "p": p, "dir": Vector2.from_angle(_rng.randf() * TAU), "to": p, "k": 0.0, "t": 0.0, "gone": false, "vite": 0.45}
	_shadows.append(s)
	return s


# --- les géants des eaux sombres ---

static func sighted() -> Array:
	## Ceux que l'on a déjà vus passer.
	return Navigation.store().get_or_add("geants", [])


static func giant_now() -> String:
	## Celui qui passe pendant cette demi-heure, « » s'il n'y en a pas. D'abord ceux que l'on n'a jamais vus.
	var l: Array = GEANTS.keys()
	if Jeu.state.get("vitrine", false):
		return l[posmod(Clock.tour, l.size())]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%d|geant" % [int(Jeu.monde.graine), Clock.tour])
	if rng.randi_range(1, RARE) > 1 and int(Navigation.store().get("sans", 0)) < PATIENCE:
		return ""
	var new := l.filter(func(id: String) -> bool: return not id in sighted())
	var from := new if not new.is_empty() else l
	return from[rng.randi_range(0, from.size() - 1)]


func giant() -> Dictionary:
	## Le géant qui nage ici en ce moment.
	for s: Dictionary in _shadows:
		if s.has("geant") and not s.gone:
			return s
	return {}


func _dark(p: Vector2, r := 0.0) -> bool:
	## Assez de fond pour un géant, ici et tout autour.
	for k in (1 if r <= 0.0 else 7):
		var q := p if k == 0 else p + Vector2.from_angle(k * TAU / 6.0) * r
		if not water.high_sea(q) or water.depth(q) < 2.4 or Large.islet_at(q, 5.0) != "":
			return false
	return true


func _look_for_giant(delta: float) -> void:
	var pl := main.player
	if not (main.player.floats() or main.sea.at_sea()) or main.data.id() != "" or step != Etape.RIEN or not Jeu.open("peche") or not _dark(pl.pos2()):
		return
	if _deep_turn != Clock.tour:
		_deep_turn = Clock.tour
		_deep = 0.0
	_deep += delta
	if _met == Clock.tour or not giant().is_empty():
		return
	var who := giant_now()
	var st := Navigation.store()
	if who == "":
		if _deep > 60.0 and int(st.get("compte", -1)) != Clock.tour:
			st["compte"] = Clock.tour            # une demi-heure en mer sans en voir : la suivante a plus de chances
			st["sans"] = int(st.get("sans", 0)) + 1
		return
	if _deep < (4.0 if Jeu.state.get("vitrine", false) else 14.0):
		return
	for n in 30:
		var see := -main.cam.cam.global_transform.basis.z
		var d := Vector2(see.x, see.z).normalized().rotated(_rng.randf_range(-0.8, 0.8))
		var q := pl.pos2() + d * _rng.randf_range(11.0, 15.0)
		if _dark(q, 5.0):
			_met = Clock.tour
			st["sans"] = 0
			_add_giant(who, q)
			return


func _add_giant(id: String, p: Vector2) -> Dictionary:
	## Il monte du fond, un peu plus loin, et vient tourner lentement autour du bateau.
	var g: Array = GEANTS[id]
	var node := MeshInstance3D.new()
	node.name = "Geant"
	node.mesh = Modeles.mesh("geants", g[0])
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/geant.gdshader")
	m.render_priority = 3
	for k: Array in [["force", 0.0], ["longueur", g[1]], ["ondule", g[2]], ["ondes", g[3]], ["battement", g[4]], ["graine", _rng.randf() * 9.0]]:
		m.set_shader_parameter(k[0], k[1])
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 2.0
	node.lod_bias = 3.0
	main.world.add_child(node)
	var d := (main.player.pos2() - p).normalized().rotated(0.55 if _rng.randf() < 0.5 else -0.55)
	var s := {"node": node, "mat": m, "id": id, "kind": "large", "geant": float(g[1]), "y": float(g[5]), "p": p, "dir": d, "to": p + d * 9.0, "k": 0.0, "t": VISITE, "gone": false, "vite": 0.0, "essais": 3}
	_shadows.append(s)
	_welcome_giant.call_deferred(id)
	return s


func _welcome_giant(id: String) -> void:
	var first := not id in sighted()
	Son.play("tortue", -4.0, 0.62)
	Settings.vibrate(60)
	if first:
		sighted().append(id)
		Jeu.stat("geants")
		var it: Dictionary = Db.items[id]
		main.news.push("Un géant sous ton bateau !", Db.icon(id), [[null, "%s %s passe juste sous l'eau. Il n'en vient presque jamais." % ["Une" if it.genre == "f" else "Un", String(it.nom).to_lower()]], [Style.icon("canne"), "Tu peux tenter ta chance : arrête-toi et lance ta ligne près de lui"]], Color.WHITE, 6.5)
	else:
		main.hud.toast("Une ombre immense passe sous l'eau…", Db.icon(id))


func _cruise(s: Dictionary, delta: float) -> void:
	## Un géant ne se presse pas : il tourne large, sans jamais quitter les eaux sombres.
	var half: float = s.geant * 0.5
	if s == fish and step == Etape.REMONTE:
		var back := (main.player.pos2() - spot).normalized().rotated(sin(_t * 2.6) * 0.45 * (0.35 + _pull))
		s.dir = s.dir.slerp(back, 1.0 - exp(-delta * 5.0)) if absf(s.dir.angle_to(back)) < 3.0 else s.dir.rotated(0.3)
		s.p = spot - s.dir * half * 0.92
	else:
		s.t -= delta
		if s.t <= 0.0 and s != _lure and s != fish:
			s.gone = true
		if s != _lure and (s.p.distance_to(s.to) < 3.0 or not _dark(s.p + s.dir * 4.0)):
			# il reste devant la caméra, de l'autre côté du bateau : c'est là qu'on le voit le mieux
			var c := main.player.pos2()
			var see := -main.cam.cam.global_transform.basis.z
			var fw := Vector2(see.x, see.z).normalized()
			for n in 14:
				var q: Vector2 = c + fw * _rng.randf_range(2.5, 9.0) + fw.orthogonal() * _rng.randf_range(4.0, 9.0) * (1.0 if s.dir.dot(fw.orthogonal()) > 0.0 else -1.0) * (1.0 if n < 7 else -1.0)
				if _dark(q, 3.0) and q.distance_to(s.p) > 6.0 and (n > 9 or absf(s.dir.angle_to(q - s.p)) < 1.5):
					s.to = q
					break
		var d: Vector2 = s.to - s.p
		if d.length() > 0.2:
			s.dir = s.dir.rotated(clampf(s.dir.angle_to(d), -1.0, 1.0) * delta * (0.62 if s != _lure else 1.7))
		var want := (2.6 if s.gone else 1.15) if s != _lure else clampf(d.length() * 0.9, 0.0, 2.6)
		s.vite = move_toward(float(s.vite), want, delta * 1.6)
		s.p += s.dir * float(s.vite) * delta
	var node: MeshInstance3D = s.node
	var up := smoothstep(0.0, 1.0, float(s.k))
	node.position = Vector3(s.p.x, lerpf(-3.4, float(s.y), up) + sin(_t * 0.55) * 0.06, s.p.y)
	node.rotation = Vector3(sin(_t * 0.4) * 0.05, atan2(-s.dir.y, s.dir.x), (1.0 - up) * 0.35 * (-1.0 if s.gone else 1.0))
	s.mat.set_shader_parameter("force", up)


func _swim(s: Dictionary, delta: float) -> void:
	s.k = move_toward(float(s.k), 0.0 if s.gone else 1.0, delta * ((1.4 if s.gone else 0.7) if not s.has("geant") else 0.36))
	if s.has("geant"):
		_cruise(s, delta)
		return
	var d: Vector2 = s.to - s.p
	if s == fish and step == Etape.REMONTE:
		s.p = spot
		d = (main.player.pos2() - spot).rotated(PI + sin(_t * 9.0) * 0.7 * (0.3 + _pull))
		s.dir = s.dir.slerp(d.normalized(), 1.0 - exp(-delta * 10.0)) if absf(s.dir.angle_to(d)) < 3.0 else s.dir.rotated(0.4)
	elif d.length() < 0.15:
		s.t -= delta
		if s.t <= 0.0 and s != _lure:
			s.t = _rng.randf_range(0.6, 3.0)
			s.vite = _rng.randf_range(0.28, 0.65)
			for n in 6:
				var q: Vector2 = s.p + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.8, 3.0)
				if _same_water(q, s.kind) and water.depth(q) > 0.24 and _same_water(s.p.lerp(q, 0.5), s.kind):
					s.to = q
					break
	else:
		s.dir = s.dir.slerp(d.normalized(), 1.0 - exp(-delta * 4.5)) if absf(s.dir.angle_to(d)) < 3.0 else s.dir.rotated(0.2)
		s.p += s.dir * minf(float(s.vite) * (3.2 if s.gone else 1.0) * delta, d.length())
	var node: MeshInstance3D = s.node
	node.position = Vector3(s.p.x, water.level(s.p) + (0.075 if s.kind in ["mer", "large"] else 0.03), s.p.y)
	node.rotation.y = atan2(-s.dir.y, s.dir.x)
	s.mat.set_shader_parameter("force", s.k)


func _same_water(p: Vector2, kind: String) -> bool:
	## La mer et le large, c'est la même eau : seuls les poissons changent.
	var k := water.kind(p)
	return k == kind or k in ["mer", "large"] and kind in ["mer", "large"]


func _offer() -> void:
	## Près de l'eau, canne en poche : l'action « Pêcher » apparaît.
	var was := _place.enabled
	_place.enabled = false
	if step == Etape.RIEN and _water_ahead():
		_place.enabled = true
	if was != _place.enabled:
		main.refresh_action()


func _water_ahead() -> bool:
	if main.inside or main.player.swimming or not Jeu.has_tool("canne") or Jeu.right() < Protocole.Droit.RAMASSER:
		return false
	var p := main.player.pos2()
	if main.player.floats():
		return main.player.speed < 0.8 and _overboard(p)
	var deck := main.walk.floor_at(p.x, p.y) > main.walk.data.height(p.x, p.y) + 0.1
	var q := water.shore(p, main.player.dir, AU_BORD if deck else 2.2)
	if q == Vector2.INF:
		return false
	var at := p + (q - p).limit_length(1.0)
	_place.pos = Vector3(at.x, main.player.global_position.y, at.y)
	_place.data["eau"] = q
	return true


func _overboard(p: Vector2) -> bool:
	## Du bateau presque arrêté, on pêche devant soi, par-dessus bord.
	for a: float in [0.0, 0.5, -0.5, 1.1, -1.1]:
		var d := main.player.dir.rotated(a)
		var q := p + d * 4.0
		if water.kind(q) != "" and water.depth(q) > 0.4 and water.open_sky(q):
			_place.pos = Vector3(p.x + d.x, 0.35, p.y + d.y)
			_place.data["eau"] = q
			return true
	return false


func extras(i: Interactable) -> Array:
	## Au bout du ponton, on peut s'asseoir ou pêcher : les deux sont proposés.
	return [["pecher", "Pêcher", "canne"]] if i != _place and _place.enabled else []


func second(_i: Interactable, k: String) -> bool:
	if k != "pecher":
		return false
	cast(_place.data.eau)
	return true


# --- déroulé --------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	if i.kind != "eau_peche":
		return false
	cast(i.data.eau)
	return true


func world_tap(_screen: Vector2, g: Vector3) -> bool:
	## Toucher l'eau depuis la rive lance la ligne à cet endroit.
	var p := Vector2(g.x, g.z)
	if not Jeu.has_tool("canne") or not _place.enabled or main.player.sitting or water.kind(p) == "" or not water.open_sky(p):
		return false
	var d := p - main.player.pos2()
	if d.length() > 7.5 or water.shore(main.player.pos2(), d.normalized(), 2.4) == Vector2.INF:
		return false
	cast(main.player.pos2() + d.limit_length(5.2))
	return true


func cast(target: Vector2) -> void:
	## Lance la ligne vers un point d'eau ; vise l'ombre la plus proche s'il y en a une devant.
	if step != Etape.RIEN:
		return
	var p := main.player.pos2()
	var best := 5.6
	for s: Dictionary in _shadows:
		var d: Vector2 = s.p - p
		if not s.gone and d.length() < best and d.length() > 1.2 and absf(d.angle_to(target - p)) < 0.85 and water.open_sky(s.p + s.dir * 0.75):
			best = d.length()
			target = s.p + s.dir * 0.75
	if water.kind(target) == "" or not water.open_sky(target):
		target = water.shore(p, (target - p).normalized(), 4.0)
		if target == Vector2.INF:
			return
	step = Etape.LANCE
	spot = target
	main.player.ride.busy = main.player.floats()      # à bord, on se lève pour lancer
	fish = {}
	_lure = {}
	main.mode = Main.Mode.CINEMATIQUE
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.player.face_toward(Vector3(target.x, 0, target.y))
	main.hud.set_visible_hud(false)
	_shot()
	ui = PecheUI.new()
	ui.game = self
	main.layer.add_child(ui)
	ui.say("")
	var av := main.player.avatar
	av.hold_tool("canne")
	av.play_loop("fish", 0.2)
	av.play_action("cast")
	await main._wait(0.48)
	if step != Etape.LANCE:
		return
	Son.play("lancer", -4.0)
	_bob.visible = true
	_line.visible = true
	var from := _tip()
	var to := Vector3(spot.x, water.level(spot), spot.y)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _bob.global_position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.9, 0), 0.0, 1.0, 0.42)
	await tw.finished
	if step != Etape.LANCE:
		return
	Son.play("bouchon", -5.0)
	main.fx.burst("eau", to + Vector3(0, 0.05, 0), 9)
	step = Etape.ATTENTE
	_attract()
	ui.say("Attends que le bouchon plonge…")


func _shot() -> void:
	## Caméra de côté : on voit le joueur, le bouchon et l'ombre qui approche.
	var p := main.player.global_position
	var d := Vector3(spot.x - p.x, 0, spot.y - p.z).normalized()
	var side := Vector3(-d.z, 0, d.x)
	if side.dot(main.cam.cam.global_position - p) < 0.0:
		side = -side
	var mid := p.lerp(Vector3(spot.x, water.level(spot), spot.y), 0.55)
	var at := mid + side * 4.2 - d * 2.1
	at.y = maxf(p.y, 0.0) + 2.7
	if main.player.floats():
		at = mid + side * 5.6 - d * 2.3          # la coque tient dans l'image
		at.y = 3.5
	at.y = maxf(at.y, main.walk.height(at.x, at.z) + 0.9)
	main.cam.set_shot(at, mid + Vector3(0, 0.25, 0), 40.0)
	main.cam.stage([p, Vector3(spot.x, 0, spot.y)], [main.player])


func _tip() -> Vector3:
	## Bout de la canne.
	var t := main.player.avatar._tool
	if t == null or t.mesh == null:
		return main.player.global_position + Vector3(0, 1.4, 0)
	var bb := t.mesh.get_aabb()
	return t.global_transform * Vector3(bb.get_center().x, bb.end.y, bb.get_center().z)


func _attract() -> void:
	## Une ombre remarque le bouchon ; s'il n'y en a pas, il en vient une.
	var best := 5.0
	for s: Dictionary in _shadows:
		if not s.gone and s.p.distance_to(spot) < best and _same_water(spot, s.kind):
			best = s.p.distance_to(spot)
			_lure = s
	var big := giant()
	if not big.is_empty() and lucky == "" and big.p.distance_to(spot) < 11.0:
		_lure = big                      # il a vu le bouchon. Tout le monde s'écarte
	if lucky != "" or _lure.is_empty():
		var kind := water.kind(spot)
		var id := lucky if lucky != "" else pick(_rng, pool(kind, Saison.of(), Clock.hour, Saison.weather()))
		if id == "":
			return
		var from := spot
		for n in 20:
			var q := spot + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.6, 3.2)
			if water.kind(q) == kind and water.depth(q) > 0.2:
				from = q
				break
		_lure = _add(id, kind, from)
	_nibbles = _rng.randi_range(0, 3)
	_wait = _rng.randf_range(0.6, 1.8)
	if not _lure.has("geant"):
		_lure.vite = 0.62
	_approach(0.42)


func _approach(gap: float) -> void:
	var d: Vector2 = (_lure.p - spot)
	if _lure.has("geant"):
		gap += float(_lure.geant) * 0.46       # c'est sa bouche qui vient au bouchon, pas son milieu
	_lure.to = spot + (d.normalized() if d.length() > 0.05 else Vector2.RIGHT) * gap


func press(on: bool) -> void:
	## Le doigt se pose ou se lève.
	held = on
	if not on:
		return
	match step:
		Etape.ATTENTE:
			if _bob.visible and not _lure.is_empty() and _lure.p.distance_to(spot) < 1.2 + float(_lure.get("geant", 0.0)) * 0.5:
				_flee("Trop tôt ! Attends que le bouchon plonge.")
		Etape.TOUCHE:
			_hook()


func _step(delta: float) -> void:
	match step:
		Etape.ATTENTE:
			var y := water.level(spot)
			_shake = move_toward(_shake, 0.0, delta * 2.6)
			_bob.global_position = Vector3(spot.x, y + sin(_t * 2.1) * 0.012 - _shake * 0.06, spot.y)
			_t += delta
			if _lure.is_empty():
				_wait -= delta
				if _wait <= 0.0:
					_wait = 1.0
					_attract()
				return
			_wait -= delta
			if _wait <= 0.0 and _lure.p.distance_to(spot) < 0.75 + float(_lure.get("geant", 0.0)) * 0.5:
				if _nibbles > 0:
					# le poisson goûte : petite secousse, ce n'est pas encore la bonne
					_nibbles -= 1
					_wait = _rng.randf_range(0.7, 1.6)
					_shake = 1.0
					if not _lure.has("geant"):
						_lure.p += (spot - _lure.p) * 0.35
					_approach(0.42)
					Son.play("tic", -8.0, 0.8)
					main.fx.burst("eau", _bob.global_position, 2)
				else:
					step = Etape.TOUCHE
					fish = _lure
					var r := int(Db.items[fish.id].rarete)
					_bite = [1.35, 1.15, 0.95, 0.85][r] + (0.5 if Effets.on("patience") else 0.0) + (1.6 if Settings.get_v("easy") else 0.0)
					if fish.has("geant"):
						_bite += 1.0                # si rare : on lui laisse le temps
					else:
						fish.p = spot
						fish.to = spot
					Son.play("plouf", -2.0)
					Settings.vibrate(70)
					main.fx.burst("eau", _bob.global_position, 14)
					ui.bite()
		Etape.TOUCHE:
			_t += delta
			_bob.global_position = Vector3(spot.x, water.level(spot) - 0.09 + sin(_t * 26.0) * 0.012, spot.y)
			_bite -= delta
			if _bite <= 0.0:
				_flee("Il a filé avec l'appât. Il te remercie.")
		Etape.REMONTE:
			_t += delta
			_reel(delta)


func _hook() -> void:
	step = Etape.REMONTE
	tension = 0.18
	progress = 0.18
	_pull = 0.0
	_pull_in = 0.8
	_over = 0.0
	Son.play("moulinet", -6.0)
	main.player.avatar.play_loop("reel", 0.15)
	main.player.avatar.set_expression("surpris", 1.0)
	ui.say("Garde le doigt posé pour remonter. Relâche si la ligne rougit !")


var _reel_snd := 0.0
var _idle := 0.0


static func soft(id: String) -> float:
	## De 0 à 1, ce que la ligne pardonne. Les géants, et un peu les plus gros des poissons rares, se débattent si longtemps que, sans
	## cela, ils reprenaient tout le fil que l'on avait remonté.
	if id in GEANTS:
		return 1.0
	var it: Dictionary = Db.items[id]
	return 0.55 * clampf((float(it.ombre) - 1.0) / 5.0, 0.0, 1.0) if int(it.rarete) >= 3 else 0.0


static func pace(id: String, held_: bool, pulling: bool, easy: bool) -> Vector2:
	## Par seconde : ce que l'on remonte, et ce que la ligne se tend. Négatif : ce que l'on perd, et ce qu'elle se détend.
	var it: Dictionary = Db.items[id]
	var r := int(it.rarete)
	var big := clampf((float(it.ombre) - 1.0) / 5.0, 0.0, 1.0)
	var s := soft(id)
	if held_ or easy:
		var up := (0.40 - 0.13 * big - 0.03 * r) * (0.40 if pulling else 1.0) * (0.74 if id in GEANTS else 1.0)      # un géant, ça se mérite
		return Vector2(up, (0.34 + 0.06 * r + 0.06 * big) * (2.1 if pulling else 1.0) * (1.0 - 0.15 * s) if not easy else 0.0)
	return Vector2(-(0.05 if not pulling else 0.10) * (1.0 - 0.5 * s), -(0.95 if not pulling else 0.45))


static func calm(id: String, rng: RandomNumberGenerator) -> float:
	## Le temps qu'il reste tranquille entre deux à-coups.
	return rng.randf_range(1.0, 2.0) - 0.16 * int(Db.items[id].rarete) + 0.40 * soft(id)


static func snaps(id: String) -> float:
	## Combien de temps la ligne tient quand elle est toute rouge.
	return 0.45 + 0.35 * soft(id)


func _reel(delta: float) -> void:
	## Combat : tirer fait avancer et tend la ligne ; le poisson se débat par à-coups. Réglé pour un joueur ordinaire (essai
	## t_combat_peche) : quatre secondes pour une sardine, une douzaine pour un espadon, une vingtaine pour les géants très rares.
	var easy: bool = Settings.get_v("easy")
	_pull_in -= delta
	if _pull_in <= 0.0:
		if _pull > 0.0:
			_pull = 0.0
			_pull_in = calm(fish.id, _rng)
		else:
			_pull = 1.0
			_pull_in = _rng.randf_range(0.45, 0.85)
			main.fx.burst("eau", _bob.global_position, 6)
			Settings.vibrate(25)
	var pulling := _pull > 0.0 and not easy
	var go := pace(fish.id, held, pulling, easy)
	if held or easy:
		_reel_snd -= delta
		if _reel_snd <= 0.0:
			_reel_snd = 0.34
			Son.play("moulinet", -12.0, 1.0 + tension * 0.35)
	progress = clampf(progress + go.x * delta, 0.0, 1.0)
	tension = clampf(tension + go.y * delta, 0.0, 1.0)
	var p := main.player.pos2()
	var near := water.shore(p, (spot - p).normalized(), 3.4)
	if near == Vector2.INF:
		near = spot
	var far: Vector2 = _lure.get("loin", spot)
	if not _lure.has("loin"):
		_lure["loin"] = spot
	var side := (far - p).normalized().orthogonal() * sin(_t * 3.1) * 0.35 * (1.0 if pulling else 0.35)
	var want := far.lerp(near, progress) + side
	if water.kind(want) != "" and water.open_sky(want):
		spot = spot.lerp(want, 1.0 - exp(-delta * 7.0))
	_bob.global_position = Vector3(spot.x, water.level(spot) - 0.05 + sin(_t * 19.0) * 0.02 * (1.0 + _pull), spot.y)
	if tension >= 1.0:
		_over += delta
		if _over > snaps(fish.id):
			_flee("La ligne était trop tendue. Il s'est décroché.")
			return
	else:
		_over = 0.0
	if progress <= 0.0 and not held and not easy:
		_idle += delta
		if _idle > 1.6:
			_flee("La ligne s'est détendue. Il en a profité.")
			return
	else:
		_idle = 0.0
	if progress >= 1.0:
		_catch()


func _flee(text: String) -> void:
	step = Etape.FIN
	var s := fish if not fish.is_empty() else _lure
	if s.has("geant") and int(s.essais) > 1:
		s.essais = int(s.essais) - 1      # si rare que l'on a droit à trois essais
		s.to = s.p + s.dir.rotated(PI * 0.6) * 8.0
		s.t = maxf(float(s.t), 60.0)
		text = "Trop fort ! Mais il tourne encore autour de toi."
	elif not s.is_empty():
		s.gone = true
		s.to = s.p + (s.p - main.player.pos2()).normalized() * 3.0
	Son.play("rate", -6.0)
	main.fx.burst("eau", _bob.global_position, 5)
	main.player.avatar.set_expression("gene", 2.0)
	ui.say(text)
	Jeu.stat("rates")
	await main._wait(1.1)
	_end("")


func _catch() -> void:
	step = Etape.FIN
	var id: String = fish.id
	var cm := size_of(_rng, id)
	Son.play("plouf", -3.0, 1.15)
	main.fx.burst("eau", _bob.global_position, 16)
	_bob.visible = false
	_line.visible = false
	fish.gone = true
	fish.k = 0.0
	ui.leave()
	var old := float(Jeu.state.collection.get(id, {}).get("max", 0.0))
	var first := Jeu.discover(id, cm)
	Jeu.stat("poissons")
	Jeu.wear("canne")
	if fish.get("kind", "") == "large":
		Jeu.stat("peche_large")
	if fish.has("geant"):
		Jeu.stat("geants_peches")
		if not id in sighted():
			sighted().append(id)
	Jeu.gain(3 + int(Db.items[id].rarete) * 4 + (10 if first else 0) + (40 if fish.has("geant") else 0))
	await main.celebrate(id, "%s cm" % _cm(cm) if not fish.has("geant") else ("%.2f mètres" % (cm / 100.0)).replace(".", ","), first, not first and cm > old)
	Jeu.add_item(id, 1, true)
	_end(id)


static func _cm(v: float) -> String:
	return ("%d" % int(v) if absf(v - roundf(v)) < 0.05 else "%.1f" % v).replace(".", ",")


func cancel() -> void:
	## Range la ligne.
	if step in [Etape.ATTENTE, Etape.TOUCHE, Etape.LANCE]:
		step = Etape.FIN
		if not _lure.is_empty():
			_lure.to = _lure.p
		_end("")


func _end(id: String) -> void:
	step = Etape.RIEN
	held = false
	fish = {}
	_lure = {}
	_bob.visible = false
	_line.visible = false
	if ui:
		ui.leave()
		ui = null
	main.player.avatar.hold_tool("")
	main.player.avatar.stop_action()
	main.player.ride.busy = false
	main.player.avatar.play_loop("idle" if not main.player.floats() else "sit", 0.25)
	main.cam.clear_shot()
	main._busy = false
	main.refresh_action()
	main._start_controls()
	_spawn = 0.5
	finished.emit(id)


func _draw_line() -> void:
	## Fil entre le bout de la canne et le bouchon, un peu mou tant que rien ne tire.
	if not _line.visible:
		return
	var a := _tip()
	var b := _bob.global_position + Vector3(0, 0.05, 0)
	var sag := 0.28 if step != Etape.REMONTE else lerpf(0.14, 0.0, tension)
	var im: ImmediateMesh = _line.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for k in 13:
		var f := k / 12.0
		im.surface_add_vertex(a.lerp(b, f) - Vector3(0, sin(f * PI) * sag, 0))
	im.surface_end()
	_line.global_transform = Transform3D()
