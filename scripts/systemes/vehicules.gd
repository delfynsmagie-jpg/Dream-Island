class_name Vehicules
extends Systeme
## Trottinette, vélo, rollers et skateboard : achat chez Ventôse, couleurs, mise en selle, sonnette. Et ceux qui ne se vendent pas : le
## nuage, la voiture et la moto de course, que l'on gagne au Circuit Étincelle.
## Un véhicule tient dans la poche : on en descend tout seul dès que l'on a besoin de ses mains.

const REPAINT := 30
const ICONS := {"trottinette": "trottinette", "velo": "velo", "roller": "roller", "skateboard": "skateboard", "nuage": "nuage", "voiture": "voiture", "moto": "moto", "tandem": "tandem", "poney": "poney", "dragon": "dragon"}

var _shown: Array[Node3D] = []
var _spots: Array = []
var _m := 0.0                        ## mètres roulés, pas encore comptés
var _bell := 0.0
var _puff := 0.0
var _edge := 0.0
var _look := 0.0
var _roll: AudioStreamPlayer
var _step := 0.0                     ## prochain coup de sabot, ou d'aile
var _tune := ""                      ## ce qu'il joue : les roues, ou un moteur


# --- règles (sans affichage) ---------------------------------------------------------------------------------

static func store() -> Dictionary:
	return Jeu.state.get_or_add("vehicules", {"a": {}, "choix": ""})


static func sold() -> Array:
	## Ce que vend Ventôse, et ce que conduisent les villageois : tout, sauf le nuage et le petit bateau (voir Navigation).
	return Db.vehicules.keys().filter(func(id: String) -> bool: return not Db.vehicules[id].get("exclu", false))


static func owned() -> Array:
	return Db.vehicules.keys().filter(func(id: String) -> bool: return store().a.has(id) and not Db.vehicules[id].get("mer", false) and not Db.vehicules[id].get("air", false))


static func wheels() -> Array:
	## Ceux que l'on range au garage. Un poney et un dragon n'y tiendraient pas longtemps.
	return owned().filter(func(id: String) -> bool: return not Monture.alive(id))


static func earned() -> Array:
	## Ceux qui se méritent, une fois à nous.
	return Db.vehicules.keys().filter(func(id: String) -> bool: return store().a.has(id) and (id == "nuage" or Db.vehicules[id].get("gagne", false)))


static func color_of(id: String) -> int:
	return int(store().a.get(id, 0))


static func current() -> String:
	## Celui du bouton : le dernier choisi, ou le premier que l'on possède. Le bateau et les avions ont leur port : jamais eux.
	var mine := owned()
	var c: String = store().choix
	if c in mine:
		return c
	return "" if mine.is_empty() else String(mine[0])


static func locked(id: String) -> int:
	## Niveau à atteindre avant de pouvoir l'acheter, 0 s'il est déjà ouvert.
	var n := int(Db.vehicules[id].niv)
	return n if Jeu.level() < n and not Jeu.state.get("vitrine", false) else 0


static func buy(id: String, color: int) -> String:
	## Achète, ou repeint celui que l'on a déjà. « » si c'est fait, sinon la raison.
	if Db.vehicules[id].get("exclu", false) and not store().a.has(id):
		return "Il ne se vend pas : il se mérite"
	if store().a.has(id):
		if color_of(id) == color:
			return "C'est déjà sa couleur"
		if int(Jeu.state.songes) < REPAINT:
			return "Il manque %d piécettes" % (REPAINT - int(Jeu.state.songes))
		Jeu.spend(REPAINT)
		store().a[id] = color
		return ""
	if locked(id) > 0:
		return "Disponible au niveau %d" % locked(id)
	var price := int(Db.vehicules[id].prix)
	if int(Jeu.state.songes) < price:
		return "Il manque %d piécettes" % (price - int(Jeu.state.songes))
	Jeu.spend(price)
	store().a[id] = color
	store().choix = id
	Jeu.exploit.emit("v", id, color)
	Jeu.gain(20)
	Jeu.stat("vehicules")
	return ""


# --- sur l'île -----------------------------------------------------------------------------------------------

func _setup() -> void:
	_roll = AudioStreamPlayer.new()
	_roll.bus = "Effets" if AudioServer.get_bus_index("Effets") >= 0 else "Master"
	add_child(_roll)


func world_ready() -> void:
	step_off()
	refresh_button()


func clear() -> void:
	if main.player.ride != null and main.player.floats():
		main.player.dismount()           # l'île change : le bateau l'attendra au ponton
	step_off()


func riding() -> bool:
	return main.player.ride.id != ""


static func riding_now(m: Main) -> String:
	## Celui que l'on conduit en ce moment, « » à pied.
	return m.player.ride.id if m.player and m.player.ride else ""


func refresh_button() -> void:
	main.hud.set_ride("" if main.inside or main.player.floats() or main.pair.carried() else current(), riding())
	main.hud.show_jump(not main.pair.carried())                 # à terre, on saute ; du bateau, on saute à l'eau (voir Navigation.overboard)


func why_not() -> String:
	if main.inside:
		return "On roule dehors"
	if main.race and main.race.running and not main.race.wheels:
		return "La course se fait à pied"
	if main.recess and main.recess.step != "" and main.recess.step != "attente":
		return "À la récré, on joue à pied"
	return ""


func toggle(id := "") -> void:
	## Bouton de l'écran : monte sur le véhicule choisi, ou en descend.
	if riding() and (id == "" or id == main.player.ride.id):
		if main.player.over_water():
			Son.play("refus", -8.0)
			main.hud.toast("Pas au milieu de l'eau : rejoins d'abord la rive", Style.icon("goutte"))
		step_off()
		return
	if main.mode != Main.Mode.JEU or main._busy:
		return
	var no := why_not()
	if no != "":
		Son.play("refus", -6.0)
		main.hud.toast(no, Style.icon("verrou"))
		return
	if id != "":
		store().choix = id
	var k := current()
	if k == "":
		return
	if main.player.sitting:
		main._stand_up()
	main.player.ride.coat = []
	if k == "dragon":
		var who := Compagnons.mount_of()
		if who.is_empty():
			return                       # il a repris sa liberté : on ne monte pas le dragon de personne
		store().a["dragon"] = Compagnons.saddle(who)
		main.player.ride.coat = Compagnons.colors_of(who)
	main.player.mount(k, color_of(k))
	main.fx.burst("poussiere", main.player.global_position + Vector3(0, 0.1, 0), 5)
	Son.play({"velo": "sonnette", "tandem": "sonnette", "trottinette": "sonnette", "nuage": "rebond", "voiture": "elan", "moto": "elan", "poney": "hennit", "dragon": "dragon"}.get(k, "poser"), -7.0)
	Settings.vibrate(20)
	refresh_button()


func step_off() -> void:
	if main.player == null or main.player.ride == null or not riding():
		return
	if not main.player.over.is_empty() or main.player.over_water() or main.player.floats():
		return                           # pas au milieu de la rivière, et du bateau on débarque (voir Navigation)
	main.player.dismount()
	_roll.stop()
	refresh_button()


func tick(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		if main.hud._ride.visible != (current() != "" and not main.inside and not main.player.floats()):
			refresh_button()
	_edge -= delta
	if _edge <= 0.0:
		_edge = 0.12
		main.player.outside_ = not main.inside
		var l := main.player.ahead() if main.mode == Main.Mode.JEU else {}
		main.hud.show_leap(not l.is_empty())
		var hint := "saut_falaise" if l.has("chute") else "saut_montre"
		var deck: bool = l.has("chute") and main.walk.floor_at(main.player.pos2().x, main.player.pos2().y) > -100.0      # une rampe, une terrasse : ce n'est pas la falaise
		if not l.is_empty() and not deck and not l.has("marche") and not l.has("elan") and not Jeu.flag(hint):
			Jeu.set_flag(hint)
			main.hud.toast("De l'élan, une rivière : saute !" if hint == "saut_montre" else "Au bord de la falaise : saute, tu retomberas en douceur !", Style.icon("saut"))
	if not riding():
		return
	if main.inside:
		step_off()
		return
	if main.player.floats():
		return                           # en mer, c'est Navigation qui compte, et le moteur qui chante
	var v: float = main.player.speed
	# distance parcourue, comptée tous les dix mètres
	_m += v * delta
	if _m >= 10.0:
		_m -= 10.0
		Jeu.stat("roule", 10)
	if main.player.ride.id == "nuage":
		_puff -= delta
		if v > 1.2 and _puff <= 0.0:
			_puff = 0.22
			main.fx.burst("coton", main.player.global_position + Vector3(-main.player.dir.x * 0.4, 0.22, -main.player.dir.y * 0.4), 2)
	elif Monture.alive(main.player.ride.id):
		_living_sound(v, delta)
	else:
		_rolling_sound(v, delta)
	_bell -= delta
	if v > 2.6 and _bell <= 0.0:
		var who := main.folk.nearest(main.player.pos2() + main.player.dir * 2.0, 2.4)
		if who and (who.pos2() - main.player.pos2()).dot(main.player.dir) > 0.4:
			# un petit coup de sonnette à l'approche, et l'on se salue
			_bell = 7.0
			if main.player.ride.id in ["velo", "tandem", "trottinette"]:
				Son.play("sonnette", -6.0)
			who.react("wave")


func _living_sound(v: float, delta: float) -> void:
	## Des sabots, ou de grandes ailes : un son à chaque foulée, et rien à l'arrêt.
	if _roll.playing:
		_roll.stop()
		_tune = ""
	_step -= delta * clampf(v / 6.0, 0.0, 1.3)
	if v < 0.6 or _step > 0.0 or main.player.jump_t >= 0.0:
		return
	if main.player.ride.id == "poney":
		_step = 0.34
		Son.play("sabots", -13.0, randf_range(0.94, 1.08))
	else:
		_step = 0.72
		Son.play("ailes", -12.0, randf_range(0.92, 1.04))


func _rolling_sound(v: float, delta: float) -> void:
	## Des roues qui roulent, ou un moteur qui ronronne, même à l'arrêt.
	var id := main.player.ride.id
	var engine: bool = Db.vehicules[id].get("gagne", false)
	var what := "moteur_" + id if engine else "roule"
	if _tune != what:
		_tune = what
		_roll.stop()
		_roll.stream = Son.stream(what, true)
	if not _roll.playing and (v > 0.3 or engine):
		_roll.volume_db = -60.0
		_roll.play()
	var hard: bool = main.walk.surface(main.player.global_position.x, main.player.global_position.z) in ["terre", "bois", "pierre"]
	var want := -60.0 if v < 0.3 or main.player.jump_t >= 0.0 or not main.player.over.is_empty() else lerpf(-32.0, -17.0, clampf(v / 6.0, 0.0, 1.0)) + (3.0 if hard else 0.0)
	if engine:
		want = lerpf(-33.0, -21.0, clampf(v / 9.0, 0.0, 1.0))
	_roll.volume_db = lerpf(_roll.volume_db, want, 1.0 - exp(-delta * 9.0))
	_roll.pitch_scale = clampf(0.72 + v * 0.075, 0.7, 1.4) if not engine else lerpf(_roll.pitch_scale, clampf(0.56 + v * 0.072, 0.55, 1.35), 1.0 - exp(-delta * 8.0))
	if _roll.volume_db < -52.0 and v < 0.3 and not engine:
		_roll.stop()


# --- La Tortue pressée ---------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	return [{"t": "Voir les véhicules", "vers": "action:vehicules"}] if who == "ventose" and Habitants.state(who) == "installe" else []


func dialogue(n: String) -> bool:
	if n != "vehicules":
		return false
	main.dialogue_panel(VehiculesPanel.new(), "Regarde loin devant, plie les genoux, et souris. Le reste, c'est du vent.")
	return true


func act(i: Interactable) -> bool:
	if i.kind != "vehicule":
		return false
	Son.play("ui_ouvrir", -6.0)
	var p := VehiculesPanel.new(i.data.id)
	p.closed.connect(func() -> void:
		if main.inside and main.room:
			room_ready(main.room))
	main._open_panel(p)
	return true


func room_ready(r: Interieur) -> void:
	room_left()
	if r == null or r.lieu != "garage":
		return
	var stands: Array = r.plan.props.filter(func(p: Array) -> bool: return p[0] == "podium")
	var ids := sold()
	for k in mini(stands.size(), ids.size()):
		var p: Array = stands[k]
		var at := Interieur.ORIGIN + Vector3(p[1], 0.17, p[2])
		var n := model(ids[k], color_of(ids[k]))
		n.position = at
		n.scale = Vector3.ONE * 1.3
		n.rotation.y = 0.8 * k
		main.add_child(n)
		_shown.append(n)
		var f: Dictionary = Db.vehicules[ids[k]]
		var i := Interactable.make("vehicule", Vector3(at.x, 0.4, at.z), 1.45, "%s : %d piécettes" % [f.nom, int(f.prix)] if not store().a.has(ids[k]) else "%s, à toi" % f.nom, "songe", {"id": ids[k]}, 1)
		r.inter.add(i)
		_spots.append([r, i])


func room_left() -> void:
	for n in _shown:
		if is_instance_valid(n):
			n.queue_free()
	_shown.clear()
	for s: Array in _spots:
		if is_instance_valid(s[0]):
			s[0].inter.remove(s[1])
	_spots.clear()


func _process(delta: float) -> void:
	for n in _shown:
		n.rotation.y += delta * 0.45


static func model(id: String, color: int) -> Node3D:
	## Le véhicule seul, pour les présentoirs et les vignettes.
	var root := Node3D.new()
	var spec: Dictionary = Db.vehicules[id]
	var c: Array = spec["var"][posmod(color, spec["var"].size())]
	var mat := Modeles.objet({"teinte_a": Color(c[0]), "teinte_b": Color(c[1]), "teinte_c": Color(c[2]), "lueur_jour": 0.35})
	var add := func(n: String, p: Vector3, turn := 0.0) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh(String(spec.get("fichier", "vehicules")), n)
		mi.material_override = mat
		mi.position = p
		mi.rotation.y = turn
		root.add_child(mi)
	if id == "roller":
		add.call("roller", Vector3(0.075, 0, -0.03), 0.12)
		add.call("roller", Vector3(-0.075, 0, 0.04), -0.20)
		return root
	add.call(id, Vector3.ZERO)
	if spec.get("mer", false):
		add.call("cale", Vector3.ZERO)
		(root.get_child(-1) as MeshInstance3D).material_override = Modeles.masque_eau()
	for w: Array in spec.roues:
		add.call(id + "_roue", Vector3(w[2] if w.size() > 2 else 0.0, w[0], w[1]))
	for p: Array in spec.get("pieces", []):
		add.call(p[0], Vector3(p[1], p[2], p[3]))
	if spec.has("pedalier"):
		add.call(id + "_pedalier", Vector3(0, spec.pedalier[0], spec.pedalier[1]))
	if spec.has("pedalier2"):
		add.call(id + "_pedalier", Vector3(0, spec.pedalier2[0], spec.pedalier2[1]))
	return root
