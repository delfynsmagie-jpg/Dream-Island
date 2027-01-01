class_name Cargo
extends Accueil
## Le bateau de marchandises. Une fois le quai bâti (niveau 25), il arrive du large chaque matin, se range à huit heures, ne bouge plus
## pendant deux heures, vend tout à moitié prix, et repart à dix heures. Personne n'a besoin de l'attendre : il revient demain.

const QUAI := "quai_cargo"
const DE := 8.0
const A := 10.0
const VENUE := 48.0                  ## secondes pour arriver du large, et pour y repartir
const LARGE := 5.12                  ## du milieu du quai au milieu du bateau
const CAPITAINE := Vector2(-0.55, -1.55)      ## sa place, au bout de la planche
const MOTS := ["Tout ce qui flotte est à vendre ! Enfin, sauf le bateau.", "Moitié prix ce matin. Demain aussi, mais ce ne sera pas la même chose.", "J'ai de l'or, du bois, des robes et des navets. Pas dans la même caisse, promis.",
	"On lève l'ancre à dix heures. Pas à dix heures une.", "La mer était bonne, cette nuit. Elle m'a même rendu un gant."]
const HISTOIRES := [
	["La Bonne Affaire, c'est elle. Quinze mètres, un chapeau melon, et pas une seule vraie ligne droite.", "Je l'ai gagnée aux dominos. L'autre joueur pleurait. De joie, m'a-t-il dit."],
	["Je fais douze ports par jour. Ici, c'est le seul où l'on me dit bonjour avant de me demander le prix.", "Alors je reste deux heures. Ailleurs, c'est vingt minutes."],
	["Tu as vu la grue ? Elle s'appelle Colette. Elle n'aime pas la pluie, et moi non plus.", "Quand elle grince, je lui chante quelque chose. Ça ne sert à rien, mais on se sent moins seuls."],
	["Un jour, une caisse est tombée à l'eau. Deux mille savonnettes.", "Il y a des poissons, par là-bas, qui sentent encore la lavande."],
]

var ship: Node3D                     ## la coque, quand elle est en vue
var state := ""                      ## « », « vient », « quai » ou « part »
var _t := 0.0                        ## avancée de la traversée, de 0 à 1
var _way := []                       ## la courbe qu'il suit : quatre points
var _look := 0.0
var _cap: HabitantRig
var _acts: Array[Interactable] = []
var _shapes := []
var _solid := {}
var _plank: Node3D
var _mood := 0.0


# --- règles --------------------------------------------------------------------------------------------------------------------

static func here(hour := -1.0) -> bool:
	var h := hour if hour >= 0.0 else Clock.hour
	return h >= DE and h < A


func built() -> bool:
	return main.data != null and main.data.id() == "" and main.batiments.opened(QUAI)


func _dock() -> Array:
	## [milieu du quai, angle]
	var o: Dictionary = Jeu.monde.batiments[main.batiments.find(QUAI)]
	return [Vector2(o.x, o.z), deg_to_rad(float(o.r))]


# --- mise en place ----------------------------------------------------------------------------------------------------------------

func clear() -> void:
	_leave()
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()


func world_ready() -> void:
	_look = 0.0
	refresh()


func refresh() -> void:
	## Au chargement, ou quand le quai vient d'être bâti ou déplacé : tout de suite à sa place, sans traversée.
	clear()
	if not built():
		return
	var d := _dock()
	var p := Batiments.local2(d[0], d[1], 1.02, 1.30)
	var board := Interactable.make("cargo_heures", Vector3(p.x, float(Db.points[QUAI].eau) + 0.7, p.y), 1.5, "Lire l'ardoise", "chrono", {}, 0)
	_acts.append(main.inter.add(board))
	if here():
		_come(true)


func tick(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	if not built():
		if state != "" or not _acts.is_empty():
			clear()
		return
	if _acts.is_empty():
		refresh()                        # le quai vient d'ouvrir
	var early := DE - VENUE / 3600.0
	match state:
		"":
			if Clock.hour >= early and Clock.hour < A:
				_come(Clock.hour > DE + 0.01 or main.inside or Clock.hour < early - 0.01)
		"quai":
			if not here() and Clock.hour >= A:
				_go()
			elif not here() and Clock.hour < early:
				_leave()


func _process(delta: float) -> void:
	if ship == null or not is_instance_valid(ship):
		return
	if state in ["vient", "part"]:
		_t = minf(1.0, _t + delta / VENUE)
		var k := 1.0 - pow(1.0 - _t, 2.4) if state == "vient" else 1.0 - pow(_t, 1.9)
		_steer(k)
		if _t >= 1.0:
			if state == "vient":
				_tie()
			else:
				_leave()
	elif _cap:
		var p := main.player.global_position
		if _cap.global_position.distance_to(p) < 5.0:
			_cap.look_toward(p + Vector3(0, 0.85, 0))
		else:
			_cap.look_forward()
			_mood -= delta


# --- la traversée ------------------------------------------------------------------------------------------------------------------

func _curve(side: float, out := 62.0) -> Array:
	var d := _dock()
	var c: Vector2 = d[0]
	var yaw: float = d[1]
	var at := func(x: float, z: float) -> Vector2: return Batiments.local2(c, yaw, x, z)
	return [at.call(-side * 46.0, -out), at.call(-side * 40.0, -out * 0.55), at.call(-side * 21.0, -LARGE - 1.2), at.call(0.0, -LARGE)]


func _point(k: float) -> Vector2:
	return (_way[0] as Vector2).bezier_interpolate(_way[1], _way[2], _way[3], k)


func _steer(k: float) -> void:
	var p := _point(k)
	var a := _point(clampf(k - 0.012, 0.0, 1.0))
	var b := _point(clampf(k + 0.012, 0.0, 1.0))
	var h := (b - a).normalized()
	ship.position = Vector3(p.x, sin(_t * 40.0) * 0.03 * (1.0 - k), p.y)
	ship.rotation.y = atan2(-h.y, h.x)      # sa proue regarde +x


func _clear_way(w: Array) -> int:
	## Combien de points de cette route passent sur une terre.
	_way = w
	var n := 0
	for i in 22:
		var p := _point(i / 21.0)
		if maxf(absf(p.x), absf(p.y)) < main.data.size * 0.5 - 1.0 and main.data.height(p.x, p.y) > -0.9 and i < 19 or Large.islet_at(p, 3.0) != "":
			n += 1
	return n


func _choose() -> void:
	## Le bateau vient du côté où rien ne gêne.
	var best := []
	var bad := 999
	for side: float in [1.0, -1.0]:
		for out: float in [62.0, 44.0, 80.0]:
			var w := _curve(side, out)
			var n := _clear_way(w)
			if n < bad:
				bad = n
				best = w
	_way = best


func _come(now := false) -> void:
	_choose()
	ship = Node3D.new()
	ship.name = "LaBonneAffaire"
	main.world.add_child(ship)
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh("ouvrages", "cargo")
	mi.material_override = Modeles.objet()
	mi.layers = 1 | 2
	ship.add_child(mi)
	main.lights.put("cargo", Vector3.ZERO, Color("#ffd9a0"), 0.0, 7.0)
	if now:
		_t = 1.0
		_steer(1.0)
		_tie(true)
		return
	state = "vient"
	_t = 0.0
	_steer(0.0)
	Son.play("corne", -10.0, 0.86)


func _tie(quiet := false) -> void:
	## À quai : on jette la planche, le capitaine descend, et l'on ne bouge plus.
	state = "quai"
	_steer(1.0)
	ship.position.y = 0.0
	var d := _dock()
	var c: Vector2 = d[0]
	var yaw: float = d[1]
	ship.rotation.y = yaw + (PI if absf(angle_difference(ship.rotation.y, yaw)) > PI * 0.5 else 0.0)
	var y0 := float(Db.points[QUAI].eau)
	var m := Batiments.local2(c, yaw, 0.0, -LARGE)
	_shapes.append(main.walk.add_box(m.x, m.y, 7.4, 2.35, yaw))
	_solid = Batiments.solid("cargo", ship.position, ship.rotation.y, ship)
	if not _solid.is_empty():
		main.batiments.others.append(_solid)
	# la planche, du pont au quai
	_plank = Node3D.new()
	main.world.add_child(_plank)
	var plank := MeshInstance3D.new()
	plank.mesh = Modeles.mesh("ouvrages", "planche")
	plank.material_override = Modeles.objet()
	var a := Batiments.local2(c, yaw, CAPITAINE.x, -3.55)
	var b := Batiments.local2(c, yaw, CAPITAINE.x, -2.05)
	var pa := Vector3(a.x, 1.46, a.y)
	var pb := Vector3(b.x, y0 + 0.03, b.y)
	plank.position = (pa + pb) * 0.5
	plank.basis = Basis.looking_at(pa - pb, Vector3.UP).scaled_local(Vector3(1, 1, pa.distance_to(pb)))
	_plank.add_child(plank)
	# le capitaine
	_cap = HabitantRig.new()
	_plank.add_child(_cap)
	_cap.build(Db.hotes.bourlingue)
	var q := Batiments.local2(c, yaw, CAPITAINE.x, CAPITAINE.y)
	_cap.position = Vector3(q.x, y0, q.y)
	_cap.rotation.y = yaw
	_cap.play_loop("idle", 0.0)
	_shapes.append(main.walk.add_circle(q.x, q.y, 0.36))
	main.walk.rebuild_area(q, 5.0)
	var i := Interactable.make("cargo", _cap.position + Vector3(0, 0.7, 0), 2.3, "Voir la cargaison", "cargo", {}, 3)
	i.stand = Batiments.local2(c, yaw, CAPITAINE.x, CAPITAINE.y + 1.25)
	_acts.append(main.inter.add(i))
	if quiet or int(Jeu.state.calendrier.get("cargo", -1)) == Clock.civil():
		return
	Jeu.state.calendrier["cargo"] = Clock.civil()
	Son.play("corne", -4.0, 0.92)
	main.news.push("Le bateau de marchandises est à quai !", Style.icon("cargo"), [[Style.icon("chrono"), "Jusqu'à 10 heures, tout est à moitié prix"]], Style.CORAIL)


func _go() -> void:
	## Dix heures : le capitaine remonte, et La Bonne Affaire reprend le large.
	_strip()
	state = "part"
	_t = 0.0
	Son.play("corne", -5.0, 0.92)
	if not main.inside and ship.position.distance_to(main.player.global_position) < 40.0:
		main.hud.toast("La Bonne Affaire lève l'ancre. À demain, 8 heures", Style.icon("cargo"))
	if main.inside:
		_leave()


func _strip() -> void:
	for s in _shapes:
		main.walk.remove_shape(s)
	_shapes.clear()
	if not _solid.is_empty():
		main.batiments.others.erase(_solid)
		_solid = {}
	if is_instance_valid(_plank):
		_plank.queue_free()
	_plank = null
	_cap = null
	for i: Interactable in _acts.duplicate():
		if i.kind == "cargo":
			main.inter.remove(i)
			_acts.erase(i)


func _leave() -> void:
	if state == "":
		return
	_strip()
	if is_instance_valid(ship):
		ship.queue_free()
	ship = null
	state = ""


# --- parler, acheter --------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"cargo_heures":
			var left := fposmod(DE - Clock.hour, 24.0)
			main._narrate(["« La Bonne Affaire. Tous les jours, de 8 h à 10 h. Ressources, meubles, vêtements, vivres : moitié prix. »",
				"Le bateau est là. Il repart à 10 heures pile." if here() else "Prochain bateau : dans %s." % Affiche.wait_text(left)])
			return true
		"cargo":
			_talk()
			return true
	return false


func rig_of(id: String) -> HabitantRig:
	return _cap if id == "bourlingue" and is_instance_valid(_cap) else null


func _talk() -> void:
	var first := not Jeu.flag("rencontre_bourlingue")
	var lines := ["Capitaine Bourlingue, à ton service. Et voici La Bonne Affaire : mon bateau, mon magasin, et ma chambre.", "Je passe tous les matins. À huit heures je suis là, à dix heures je ne suis plus là. Tout est à moitié prix, ou presque."] if first else [MOTS[randi() % MOTS.size()]]
	Jeu.set_flag("rencontre_bourlingue")
	var k := await ask("bourlingue", lines, ["Voir la cargaison", "Raconte-moi une histoire", "Bonne route !"])
	if k == 0:
		_sell()
	elif k == 1:
		await ask("bourlingue", HISTOIRES[randi() % HISTOIRES.size()])


func _sell() -> void:
	Son.play("ui_ouvrir", -6.0)
	main._open_panel(BoutiquePanel.new("cargo"))


func on_map() -> Array:
	if not built():
		return []
	return [["Le bateau de marchandises" if state == "quai" else "Le quai des marchandises", _dock()[0], "cargo"]]
