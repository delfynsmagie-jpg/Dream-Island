class_name Navigation
extends Systeme
## Le petit bateau : acheté chez Nérée, il attend au bout du ponton. On fait le tour de l'île, on pêche au large, on accoste où l'on
## veut, et l'on découvre six îlots. Rien ne presse : il n'y a ni chrono obligatoire, ni naufrage.

const ID := "bateau"
const BOUT := 0.80                   ## rayon du bateau, pour ne rien heurter
const FOND := -0.42                  ## il lui faut au moins cette profondeur
const LOIN := 10.6                   ## distance de la caméra, à bord
const LOIN_DU_BATEAU := 14.0         ## au-delà, le bouton du sifflet apparaît
const AUTOUR := 12.0                 ## au large, on nage jusqu'à cette distance de son bateau
const NOTES := [0, 2, 4, 5, 7, 9, 11, 12]                 ## huit bouées, huit notes : le tour de l'île joue la gamme
const PRES := 6.0                    ## passer à cette distance d'une bouée la fait sonner
const PAUSE := 300.0                 ## secondes entre deux bouées avant que le tour ne recommence de zéro
const BOUTEILLES := 3                ## bouteilles à la mer, à chaque tour de l'île (une demi-heure)
const VERRES := 6                    ## verres polis pour réparer la lampe du phare
const PRIME := 80                    ## piécettes pour un tour complet, une fois par demi-heure
const DECOUVERTE := 150
const A_BORD := ["debarquer", "eau_peche", "ami"]          ## les seules actions qui répondent, une fois en mer
const ESPECES := ["p_volant", "p_bonite", "p_calmar", "p_coryphene", "p_espadon", "p_marteau", "p_manta", "p_ruban"]
## ce que la mer dépose sur chaque îlot : objet -> poids
const EPAVES := {
	"palmiers": {"coquillage_eventail": 3, "bois_flotte": 3, "coquillage_spirale": 2, "coquillage_nacre": 1},
	"phare": {"verre_poli": 6, "bois_flotte": 2}, "tortue": {"corail": 3, "algue": 2, "coquillage_nacre": 2},
	"epave": {"bois_flotte": 5, "coquillage_spirale": 2, "perle_mer": 1}, "macareux": {"plume_macareux": 5, "coquillage_eventail": 1},
	"enigmes": {"verre_poli": 2, "coquillage_spirale": 3, "coquillage_nacre": 1, "bois_flotte": 1},
}
const PAR_ILOT := 5
const MESSAGES := [
	"« Si tu lis ceci, c'est que la bouteille flotte. Je suis content pour elle. »", "« Recette du bonheur : une rame, un quignon de pain, et personne pour demander l'heure. »",
	"« J'ai perdu une chaussette bleue. Si la mer te la rend, garde-la : j'ai jeté l'autre. »", "« Vu ce matin : trois dauphins. Ils ont dit bonjour en premier. »",
	"« Je cherche un trésor depuis trente ans. J'ai trouvé trente ans de promenades. »", "« Celui qui trouve cette bouteille me doit un sourire. Payable tout de suite. »",
	"« Ne crois pas les mouettes. »", "« Il y a une île, quelque part, où quelqu'un range ses cailloux par couleur. Si c'est la tienne, bravo. »",
	"« Mon capitaine dit que la Terre est ronde. Moi, je trouve qu'elle est surtout mouillée. »", "« J'ai compté les étoiles depuis le pont. Il en manque une. C'est toi qui l'as ? »",
	"« Message pour le vieux phare : tu nous manques. Signé : tous les bateaux. »", "« Le bouchon était coincé. J'ai donc mis plus de temps à fermer cette bouteille qu'à écrire ce mot. »",
	"« Quand le vent tourne, tourne avec lui. Quand il s'arrête, mange quelque chose. »", "« À la tortue qui ronfle au nord-est : pardon pour l'ancre. »",
	"« Ce mot a fait le tour du monde. Il est un peu fatigué. Pose-le au sec, s'il te plaît. »", "« Je rentre bientôt. Garde-moi une place sur le ponton. »",
]
const MAMIE := "Mamie Écaille"
const CONFIDENCES := [
	["Tu sais, petit, je ne suis pas un îlot. Je suis juste très bien installée.", "La dernière fois que j'ai bougé, il n'y avait pas encore d'île en face. Elle a poussé pendant ma sieste."],
	["Le phare, là-bas, au sud ? Je dormais mieux quand il était allumé. On se sent moins seul, avec une lumière qui passe.", "Il lui manque sa lampe. La mer en a gardé les morceaux, tout polis."],
	["Les macareux du nord font les fiers. Offre-leur un poisson. Ils changeront d'avis sur toi.", "Moi, c'est le chant des baleines. Chacun son péché mignon."],
	["Une épave ? Oui, je me souviens. La Belle-Aurore. Son capitaine n'a pas coulé : il s'est arrêté.", "Il disait qu'il avait trouvé l'endroit où il voulait être en retard."],
	["Sur mon dos, il y a eu un pommier. Puis un pique-nique. Puis un orage. Puis toi.", "De tout ça, c'est le pique-nique que je préfère. Reviens avec une nappe."],
	["Tu entends ? Non ? C'est justement ce que j'aime, ici.", "…", "Voilà. On l'a bien écouté."],
	["Une tortue ne se perd jamais. Elle porte sa maison, et elle oublie où elle allait.", "C'est une méthode. Je te la prête."],
	["Quand tu seras vieux comme moi, tu diras « tout à l'heure » pour parler d'il y a cent ans.", "En attendant, dépêche-toi d'être lent."],
]

var decor: Large

var _boat: Node3D                    ## le bateau, quand personne n'est à bord
var _east := false                   ## un ami est à notre place, au ponton : le nôtre attend de l'autre côté
var _boat_i: Interactable
var _sign: Node3D
var _land: Interactable
var _spot := Vector2.INF             ## où l'on poserait le pied d'ici
var _acts: Array[Interactable] = []
var _finds := {}                     ## « palmiers:2 » -> [nœud, interaction]
var _bottles := {}                   ## numéro -> Vector2
var _rung := {}                      ## bouées sonnées pendant ce tour
var _run := 0.0                      ## durée du tour en cours
var _rest := 0.0                     ## depuis la dernière bouée
var _m := 0.0
var _look := 0.0
var _escort := 60.0
var _near := ""
var _said := 0.0
var _shown := []                     ## ce que montre le bateau à quai : à qui il est, sa couleur, l'endroit
var _engine: AudioStreamPlayer
var _busy := false
var _coming := false                 ## on nage vers lui pour y remonter
var _way := PackedVector2Array()     ## on l'a sifflé : le chemin qu'il suit tout seul
var _gone := 0.0                     ## ce qu'il en a déjà fait, en mètres
var _pace := 9.0


# --- questions simples (sans affichage) ---------------------------------------------------------------------------------------

static func store() -> Dictionary:
	## Ce que le joueur a vécu en mer. ou : où attend son bateau, [] s'il est au ponton.
	return Jeu.state.get_or_add("mer", {"vus": {}, "ou": [], "record": 0.0, "coffre": 0, "nourris": 0, "mot": 0, "pris": {"t": 0, "l": []}})


static func fiche() -> Dictionary:
	return Db.vehicules[ID]


static func owned() -> bool:
	return Vehicules.store().a.has(ID)


static func level() -> int:
	return int(Db.cles.get("bateau", 14))


static func open() -> bool:
	return Jeu.level() >= level() or Jeu.loose()


static func why_not() -> String:
	## Pourquoi l'on ne peut pas encore l'acheter, ou « ».
	if not open():
		return "Nérée le garde pour un vrai marin : niveau %d" % level()
	for id: String in fiche().mat:
		var left := int(fiche().mat[id]) - Jeu.total(id)
		if left > 0:
			return "Il manque %s" % Besoins.some(id, left)
	var short := int(fiche().prix) - int(Jeu.state.songes)
	return "Il manque %d piécettes" % short if short > 0 else ""


static func buy(color: int) -> String:
	## Achète le bateau, ou le repeint. « » si c'est fait, sinon la raison.
	if owned():
		if Vehicules.color_of(ID) == color:
			return "C'est déjà sa couleur"
		if int(Jeu.state.songes) < Vehicules.REPAINT:
			return "Il manque %d piécettes" % (Vehicules.REPAINT - int(Jeu.state.songes))
		Jeu.spend(Vehicules.REPAINT)
		Vehicules.store().a[ID] = color
		return ""
	var no := why_not()
	if no != "":
		return no
	for id: String in fiche().mat:
		Jeu.use(id, int(fiche().mat[id]))
	Jeu.spend(int(fiche().prix))
	Vehicules.store().a[ID] = color
	Jeu.exploit.emit("v", ID, color)
	Jeu.gain(40)
	return ""


static func deep(w: WalkMap, p: Vector2, r := BOUT) -> bool:
	## Assez d'eau, et rien qui dépasse, tout autour de ce point ? Au-delà de la carte, c'est le large, jusqu'à une certaine distance.
	if w == null or w.data == null:
		return false
	var lim: Dictionary = Large.plan().large
	if absf(p.x) > float(lim.x) or absf(p.y) > float(lim.z) or w.touches(p, r):
		return false
	var half := w.data.size * 0.5 - 0.6
	for k in 9:
		var q := p + (Vector2.from_angle(k * TAU / 8.0) * r if k < 8 else Vector2.ZERO)
		if absf(q.x) > half or absf(q.y) > half:
			continue
		if w.data.level(q.x, q.y) > IslandData.SEC or w.data.height(q.x, q.y) > FOND or w.floor_at(q.x, q.y) > -100.0:
			return false
	return true


static func offshore(w: WalkMap, p: Vector2) -> bool:
	## Est-on au large ? Là où l'on n'a plus pied depuis longtemps.
	return deep(w, p, 5.5) and w.data.height(p.x, p.y) < -2.3 or absf(p.x) > w.data.size * 0.5 or absf(p.y) > w.data.size * 0.5


static func bottles_of(w: WalkMap, seed_: int, tour: int) -> Dictionary:
	## Les bouteilles de ce tour-ci : numéro -> endroit. Au large, jamais l'une près de l'autre.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("bouteilles|%d|%d" % [seed_, tour])
	var out := {}
	for t in 400:
		if out.size() >= BOUTEILLES:
			break
		var p := Vector2(rng.randf_range(-112.0, 112.0), rng.randf_range(-106.0, 84.0))
		if deep(w, p, 3.0) and out.values().all(func(q: Vector2) -> bool: return q.distance_to(p) > 34.0):
			out[out.size()] = p
	return out


static func finds_of(islet: String, seed_: int, tour: int) -> Array:
	## Ce que la mer a déposé là : un objet par endroit.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%d|%d" % [islet, seed_, tour])
	var pool: Array = EPAVES[islet].keys().map(func(id: String) -> Array: return [id, float(EPAVES[islet][id])])
	var out := []
	for k in PAR_ILOT:
		out.append(Peche.pick(rng, pool))
	return out


static func shore_spots(w: WalkMap, islet: String) -> Array:
	## Les endroits de la grève où l'on ramasse, toujours les mêmes.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("greve|" + islet)
	var c := Large.center(islet)
	var out: Array[Vector2] = []
	for t in 900:
		if out.size() >= PAR_ILOT:
			break
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.5, 8.5)
		var h := w.data.height(p.x, p.y)
		if h < 0.10 or h > (0.62 if islet != "macareux" else 1.6) or w.blocked(p, 0.35) or out.any(func(q: Vector2) -> bool: return q.distance_to(p) < 2.6):
			continue
		out.append(p)
	return out


func aboard() -> bool:
	return main.player.floats()


func islet() -> String:
	## L'îlot où l'on a les pieds posés, ou « ».
	return "" if main.inside or aboard() or main.data.id() != "" else Large.islet_at(main.player.pos2())


func at_sea() -> bool:
	## Dans l'eau, au large : seulement là où l'on n'irait pas sans son bateau.
	var p := main.player.pos2()
	return not main.inside and main.data.id() == "" and main.player.swimming and main.walk.by_boat(p.x, p.y) and not main.walk.by_shore(p.x, p.y)


func shore_pos() -> Vector2:
	## En mer, la partie s'enregistre comme si l'on était resté sur le ponton.
	return Places.at("ponton", Vector2(0, 8.4))


# --- mise en place ---------------------------------------------------------------------------------------------------------------

func _setup() -> void:
	_engine = AudioStreamPlayer.new()
	_engine.bus = "Effets" if AudioServer.get_bus_index("Effets") >= 0 else "Master"
	add_child(_engine)
	main.player.sail = _sail
	main.hud.call_pressed.connect(whistle)
	_land = Interactable.make("debarquer", Vector3.ZERO, 1.2, "Débarquer", "ancre", {}, 1)
	_land.enabled = false
	main.inter.add(_land, true)


func clear() -> void:
	if main.inter.only == A_BORD:
		main.inter.only = []             # on change d'île ou de partie sans être descendu du bateau
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()
	_finds.clear()
	_bottles.clear()
	_rung.clear()
	_near = ""
	_land.enabled = false
	_boat = null
	_boat_i = null
	_sign = null
	_engine.stop()
	_way = PackedVector2Array()
	if is_instance_valid(decor):
		decor.queue_free()
	decor = null


func load_world() -> void:
	if main.data.id() != "":
		return
	decor = Large.new()
	main.world.add_child(decor)
	decor.build(main)
	decor.shine(lit(), true)
	var P := Large.plan()
	var at := func(id: String, x: float, z: float, up := 0.0) -> Vector3:
		var o := Large.center(id)
		return main.world.ground_pos(o.x + x, o.y + z) + Vector3(0, up, 0)
	for k: String in decor.palms:
		_put(Interactable.make("cocotier", decor.palms[k].position, 1.25, "Secouer", "main", {"id": k}, 0))
	var d: Array = P.ilots.phare.porte
	_put(Interactable.make("phare", at.call("phare", d[0], d[1]), 1.5, "Le vieux phare", "cle", {}, 1))
	var t: Array = P.ilots.tortue.tete
	_put(Interactable.make("mamie", at.call("tortue", 0.0, float(t[1]) + 3.7), 2.3, "Écouter", "coeur", {}, 1))
	var c: Array = P.ilots.epave.coffre
	_put(Interactable.make("coffre_epave", at.call("epave", c[0], c[1]), 1.5, "Ouvrir le coffre", "cle", {}, 1))
	var chest := MeshInstance3D.new()
	chest.mesh = Modeles.item("coffre_tresor")
	chest.material_override = Modeles.tinted("coffre_tresor", 0)
	chest.position = at.call("epave", c[0], c[1])
	chest.rotation.y = 0.5
	chest.layers = 1 | 2
	chest.visibility_range_end = Large.SEEN
	decor.add_child(chest)
	main.walk.add_circle(chest.position.x, chest.position.z, 0.42)
	var m := Large.center("macareux")
	_put(Interactable.make("macareux", main.world.ground_pos(m.x + 0.2, m.y + 0.4), 3.0, "Leur parler", "patte", {}, -1))
	_wash_up()
	_scatter()
	_moor()


func world_ready() -> void:
	# le bateau attend toujours là où on l'a laissé. S'il s'est retrouvé au sec, ou loin de l'îlot où l'on ouvre les yeux, il se rapproche
	if main.data.id() == "":
		var here := Large.islet_at(main.player.pos2())
		var w := where()
		if not store().ou.is_empty() and not deep(main.walk, w[0], 0.4):
			store().ou = []
		if here != "" and Vector2(w[0].x, w[0].y).distance_to(Large.center(here)) > 18.0:
			store().ou = _berth(here)
		_moor()


func _put(i: Interactable) -> Interactable:
	_acts.append(main.inter.add(i))
	return i


func _berth(id: String) -> Array:
	## Un mouillage sûr au bord de cet îlot.
	var c := Large.center(id)
	for r: float in [9.0, 10.0, 11.0, 12.0, 13.0]:
		for k in 16:
			var p := c + Vector2.from_angle(k * TAU / 16.0) * r
			if deep(main.walk, p):
				return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(k * TAU / 16.0, 0.01)]
	return []


func where() -> Array:
	## [endroit, cap] du bateau à quai : là où on l'a laissé, sinon au bout du ponton.
	var o: Array = store().ou
	if o.size() == 3:
		return [Vector2(o[0], o[1]), float(o[2])]
	return [_berth_at(_east), Places.yaw("ponton")]


func _berth_at(east: bool) -> Vector2:
	## Les deux places du bout du ponton : à l'ouest, la nôtre, et en face. Plus près de la plage, c'est la barque des voyages.
	return Places.at("ponton", Vector2(1.90 if east else -1.90, 10.8))


func _crowded(east: bool) -> bool:
	## Un ami est arrêté là, assis dans son bateau.
	return main.share.friends.values().any(func(f: Dictionary) -> bool:
		var a := f.get("noeud") as Ami
		return a != null and a.ride.id == ID and a.speed < 1.0 and a.pos2().distance_to(_berth_at(east)) < 1.9)


func _choose_berth() -> void:
	## La place est prise : le nôtre se range de l'autre côté, et chacun peut monter où il veut. Il ne revient que loin de nos yeux.
	if _crowded(_east) and not _crowded(not _east):
		_east = not _east
	elif _east and not aboard() and main.player.pos2().distance_to(shore_pos()) > 16.0 and not _crowded(false):
		_east = false


func _state() -> Array:
	return [aboard(), owned(), Vehicules.color_of(ID), store().ou.duplicate(), _east]


func _moor() -> void:
	## Pose le bateau là où il attend. Tant qu'il n'est à personne, il porte une pancarte.
	if decor == null:
		return
	if is_instance_valid(_boat):
		_boat.queue_free()
	if is_instance_valid(_sign):
		_sign.queue_free()
	_boat = null
	_sign = null
	main.walk.raft = Vector3.ZERO
	_shown = _state()
	if _boat_i:
		_acts.erase(_boat_i)
		main.inter.remove(_boat_i)
		_boat_i = null
	if aboard() or not owned() and not Jeu.own():
		return
	var w := where()
	_boat = Vehicules.model(ID, Vehicules.color_of(ID))
	decor.add_child(_boat)
	_boat.position = Vector3(w[0].x, 0, w[0].y)
	_boat.rotation.y = w[1]
	if owned() and not store().ou.is_empty():
		main.walk.raft = Vector3(w[0].x, w[0].y, AUTOUR)
	var beside := Places.at("ponton", Vector2(0.70 if _east else -0.70, 10.8))
	var y := main.walk.height(beside.x, beside.y) if store().ou.is_empty() else 0.5
	_boat_i = Interactable.make("bateau", Vector3(w[0].x, clampf(y, 0.0, 1.2), w[0].y), 2.6 if store().ou.is_empty() else 4.4, "Prendre la mer" if owned() else "Le petit bateau", "ancre", {}, 3 if store().ou.is_empty() else 1)
	_acts.append(main.inter.add(_boat_i, true))
	if not owned():
		_sign = decor.piece("pancarte")
		var q := Places.at("ponton", Vector2(-0.80, 9.6))
		_sign.position = Vector3(q.x, Places.JETTY, q.y)
		_sign.rotation.y = Places.yaw("ponton") + 0.5


# --- à chaque image ---------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if is_instance_valid(_boat):
		if not _way.is_empty():
			_follow(delta)
		var t := Time.get_ticks_msec() * 0.001
		_boat.position.y = sin(t * 1.3) * 0.030
		_boat.rotation.z = sin(t * 1.05) * 0.035
		_boat.rotation.x = sin(t * 1.4 + 0.6) * 0.020
	if main == null or main.player == null:
		return
	var v := main.player.speed if aboard() else 0.0
	if aboard() and not _engine.playing:
		_engine.stream = Son.stream("moteur", true)
		_engine.volume_db = -60.0
		_engine.play()
	if _engine.playing:
		_engine.volume_db = lerpf(_engine.volume_db, lerpf(-27.0, -17.0, clampf(v / 6.0, 0.0, 1.0)) if aboard() else -64.0, 1.0 - exp(-delta * 4.0))
		_engine.pitch_scale = lerpf(_engine.pitch_scale, 0.78 + v * 0.085, 1.0 - exp(-delta * 3.0))
		if not aboard() and _engine.volume_db < -54.0:
			_engine.stop()


func tick(delta: float) -> void:
	if decor == null or main.inside:
		return
	_look -= delta
	_said = maxf(0.0, _said - delta)
	_reach()
	if _look <= 0.0:
		_look = 0.2
		if decor.lit != lit():
			decor.shine(lit())           # un ami l'a rallumé
		_choose_berth()
		if _shown != _state() and _way.is_empty():
			_moor()                      # acheté, repeint, ou revenu tout seul
		main.hud.show_call(may_call())
		_offer()
		if not aboard():
			_ashore()
	if not aboard():
		return
	_m += main.player.speed * delta
	if _m >= 10.0:
		_m -= 10.0
		Jeu.stat("mer", 10)
	_round(delta)
	_fish_out()
	_escort -= delta * (1.0 if main.player.speed > 3.0 else 0.0)
	if _escort <= 0.0 and offshore(main.walk, main.player.pos2()):
		_escort = randf_range(110.0, 220.0)
		decor.dolphins(main.player.pos2(), main.player.dir)
		if int(Jeu.state.stats.get("dauphins", 0)) == 0:
			main.hud.toast("Des dauphins ! Ils t'accompagnent un moment", Style.icon("goutte"))
		Jeu.stat("dauphins")


func _reach() -> void:
	## Échoué sur une grève, le bateau se prend par n'importe quel bout : ce qui compte, c'est le point de la coque le plus proche.
	## Sans cela, « Pêcher » et « Prendre la mer » se disputaient le bouton.
	if _boat_i == null:
		return
	if owned():
		var text := "Remonter à bord" if main.player.swimming else "Prendre la mer"
		if _boat_i.label != text:
			_boat_i.label = text
			main.refresh_action()
	if store().ou.is_empty():
		return
	_boat_i.radius = 4.4 if not main.player.swimming else 3.2
	var q := _hull()
	var p := main.player.pos2()
	if main.player.swimming and p.distance_to(q) > 2.6 and at_sea():
		q = p + (q - p).normalized() * 2.4      # dans l'eau, on peut toujours remonter à bord : on nagera jusqu'à lui
	_boat_i.pos.x = q.x
	_boat_i.pos.z = q.y
	_boat_i.priority = 3 if p.distance_to(q) < 1.9 else 1      # tout contre la coque, c'est le bateau que l'on veut, pas la canne à pêche


func _hull() -> Vector2:
	## Le point de la coque le plus proche de nous.
	var w := where()
	var ax := Vector2(sin(w[1]), cos(w[1]))
	return w[0] + ax * clampf((main.player.pos2() - w[0]).dot(ax), -1.3, 1.3)


func _offer() -> void:
	## À bord : le bouton « Débarquer » n'apparaît que s'il y a où poser le pied, et une fois le bateau presque arrêté.
	var was := _land.enabled
	_spot = Vector2.INF
	if aboard() and main.player.speed < 3.2 and not _busy:
		_spot = landing()
	_land.enabled = _spot != Vector2.INF
	if _land.enabled:
		_land.pos = main.player.global_position + Vector3(main.player.dir.x, 0, main.player.dir.y) * 0.4
		_land.label = "Débarquer" if _spot.distance_to(shore_pos()) > 6.0 else "Amarrer au ponton"
	if was != _land.enabled:
		main.refresh_action()


func landing() -> Vector2:
	## Le sol le plus proche où l'on peut sauter du bateau, de préférence devant soi.
	var p := main.player.pos2()
	var best := Vector2.INF
	var bs := 1e9
	for r: float in [1.5, 2.0, 2.5, 3.0, 3.5]:
		for k in 16:
			var d := Vector2.from_angle(k * TAU / 16.0)
			var q := p + d * r
			if main.walk.blocked(q, 0.24):
				continue
			var h := main.walk.height(q.x, q.y)
			var s := r + (1.0 - main.player.dir.dot(d)) * 0.5
			if h > 0.05 and h < 1.25 and s < bs:
				bs = s
				best = q
	return best


func _sail(from: Vector2, motion: Vector2) -> Vector2:
	## Le bateau glisse le long de ce qui dépasse, sans jamais s'échouer.
	for a: float in [0.0, 0.35, -0.35, 0.8, -0.8, 1.25, -1.25]:
		var t := from + motion.rotated(a) * cos(a)
		if deep(main.walk, t) and not _ship(t):
			return t
	if not deep(main.walk, from):        # mal garé : on le laisse s'écarter du bord
		var out := from + motion
		if deep(main.walk, from + motion.normalized() * 1.2):
			return out
	var lim: Dictionary = Large.plan().large
	if (absf(from.x) > float(lim.x) - 1.5 or absf(from.y) > float(lim.z) - 1.5) and _said <= 0.0:
		_said = 14.0
		main.hud.toast("Plus loin, c'est l'océan. Nérée dit qu'il ne rend pas les petits bateaux", Style.icon("ancre"))
	return from


func _ship(p: Vector2) -> bool:
	return main.batiments.others.any(func(s: Dictionary) -> bool: return not s.is_empty() and Batiments.holds(s, Vector3(p.x, 1.2, p.y), 1.1))


# --- monter, descendre ------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"bateau":
			if owned():
				board()
			else:
				_for_sale()
		"debarquer":
			land(_spot)
		"cocotier":
			_shake(i)
		"greve":
			_pick(i)
		"phare":
			_lighthouse()
		"mamie":
			_mamie()
		"coffre_epave":
			_chest(i)
		"macareux":
			_puffins()
		_:
			return false
	return true


func _at_hand(i: Interactable) -> bool:
	return i != null and i.enabled and Vector2(i.pos.x, i.pos.z).distance_to(main.player.pos2()) < i.radius


func _bench() -> Interactable:
	## La place où l'on s'assoit, au bout du ponton, tout contre le bateau.
	for i: Interactable in main.inter.all():
		if i.kind == "assise" and i.data.get("bord", false) and _at_hand(i):
			return i
	return null


func extras(i: Interactable) -> Array:
	## Au bout du ponton, tout se touche : quoi que propose le gros bouton, le reste est juste à côté.
	if aboard() or not is_instance_valid(_boat) or _boat_i == null:
		return []
	if i != _boat_i:
		return [["bateau", _boat_i.label, "ancre"]] if _at_hand(_boat_i) and i.kind != "ami" else []
	var out := [["carnet", "Carnet de bord", "carnet"]] if owned() else []
	if _bench() != null:
		out.append(["banc_mer", "S'asseoir", "assis"])
	return out


func second(i: Interactable, k: String) -> bool:
	match k:
		"bateau":
			return act(_boat_i)
		"carnet":
			main._open_panel(BateauPanel.new("carnet"))
			return true
		"banc_mer":
			var b := _bench()
			if b != null:
				main._sit(b)
			return true
	return false


static func toward(id: String) -> String:
	## De quel côté de l'île se trouve cet îlot : « au sud-ouest ».
	var c := Large.center(id)
	var k := posmod(roundi(atan2(c.x, -c.y) / (TAU / 8.0)), 8)
	return ["au nord", "au nord-est", "à l'est", "au sud-est", "au sud", "au sud-ouest", "à l'ouest", "au nord-ouest"][k]


func _for_sale() -> void:
	if not open():
		main._narrate(["Un petit bateau tout neuf. Sur la pancarte : « À vendre. Voir Nérée, au port. »", "Et, dessous, en plus petit : « À un vrai marin. Niveau %d. »" % level()])
		return
	main._open_panel(BateauPanel.new())


func _beside() -> Vector2:
	## De l'eau libre juste à côté du bateau, de préférence sur le côté ; INF s'il n'y en a pas assez.
	var p := main.player.pos2()
	var was := main.walk.raft
	main.walk.raft = Vector3(p.x, p.y, AUTOUR)
	var out := Vector2.INF
	for r: float in [2.3, 2.7, 3.2]:
		for a: float in [PI * 0.5, -PI * 0.5, 0.9, -0.9, 0.0, 2.3, -2.3]:
			var q := p + main.player.dir.rotated(a) * r
			if out == Vector2.INF and main.walk.depth(q.x, q.y) > 0.7 and main.walk.swimmable(q.x, q.y) and not main.walk.touches(q, 0.4):
				out = q
	main.walk.raft = was
	return out


func overboard() -> void:
	## Sauter à l'eau : le bateau reste là, on nage tout autour, et l'on remonte quand on veut.
	if _busy or main._busy or not aboard() or main.riddles.regatta != null:
		return
	if not Plongee.owned():
		Son.play("refus", -8.0)
		main.hud.toast("Pour sauter à l'eau, il te faut une combinaison. Boréal en a toujours une en vitrine", Style.icon("nager"))
		return
	var q := _beside()
	if q == Vector2.INF:
		main.hud.toast("Il n'y a pas assez d'eau ici", Style.icon("goutte"))
		return
	_busy = true
	main._busy = true
	main.player.locked = true
	var at := main.player.pos2()
	store().ou = [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(main.player.rotation.y, 0.01)]
	main.player.face_toward(Vector3(q.x, 0, q.y))
	main.player.dismount()
	main.inter.only = []
	_moor()
	_land.enabled = false
	Son.play("saut", -4.0, 1.1)
	Settings.vibrate(20)
	Jeu.stat("sauts_mer")
	await main.player.hop(q, -0.44, 1.25, 0.66)
	main.player.aloft = false
	main.player.can_swim = true
	main.player._wet(true)
	main.fx.burst("eau", Vector3(q.x, 0.05, q.y), 22)
	main.wheels.refresh_button()
	main._busy = false
	main.player.locked = false
	_busy = false
	_zoom(CameraRig.WALK)
	main.refresh_action()
	if not Jeu.flag("saut_du_bateau"):
		Jeu.set_flag("saut_du_bateau")
		main.hud.hint("Ton bateau t'attend. Touche « Plonger » pour descendre dans les abysses", 7.0)


func _swim_back() -> bool:
	## Le bateau est à quelques brasses : on nage jusqu'à lui. Bouger la manette arrête tout.
	var pl := main.player
	if _coming:
		return false
	_coming = true
	var boat := _boat
	var t := 0.0
	var way := (pl.pos2() - _hull()).normalized()
	pl.follow(PackedVector2Array([_hull() + way * 1.5]))
	while t < 12.0 and is_instance_valid(boat) and boat == _boat and pl.swimming and not main._busy and pl.pos2().distance_to(_hull()) > 2.4 and not pl.path.is_empty():
		await main.get_tree().process_frame
		t += main.get_process_delta_time()
	pl.stop_path()
	_coming = false
	return is_instance_valid(boat) and boat == _boat and pl.swimming and not main._busy and pl.pos2().distance_to(_hull()) < 3.4


func board() -> void:
	if _busy or main._busy or _boat == null:
		return
	if main.player.swimming and main.player.pos2().distance_to(_hull()) > 3.2 and not await _swim_back():
		return
	_busy = true
	main._busy = true
	main.player.locked = true
	if main.player.swimming:
		main.player._wet(false)          # on se hisse à bord
	main.wheels.step_off()
	if main.player.sitting:
		main._stand_up()
	var at := Vector2(_boat.position.x, _boat.position.z)
	var yaw := _boat.rotation.y
	main.player.face_toward(_boat.position)
	Son.play("saut", -6.0)
	await main.player.hop(at, 0.12, 0.55, 0.46)
	main.player.aloft = false
	store().ou = []
	main.player.dir = Vector2(sin(yaw), cos(yaw))
	main.player.rotation.y = yaw
	main.player.mount(ID, Vehicules.color_of(ID))
	main.inter.only = A_BORD
	_moor()
	Son.play("plouf", -9.0, 1.2)
	main.fx.burst("eau", Vector3(at.x, 0.1, at.y), 12)
	main.wheels.refresh_button()
	main._busy = false
	main.player.locked = false
	_busy = false
	_zoom(LOIN)
	main.refresh_action()
	if not Jeu.flag("en_mer"):
		Jeu.set_flag("en_mer")
		main.hud.hint("Dirige-toi comme quand tu marches. Pour descendre, approche-toi d'un rivage", 7.0)
	elif not Jeu.flag("peche_a_bord") and Jeu.has_tool("canne"):
		Jeu.set_flag("peche_a_bord")
		main.hud.hint("Pour pêcher depuis ton bateau : lâche la manette, et touche « Pêcher »", 8.0)


func land(q: Vector2) -> void:
	if _busy or main._busy or q == Vector2.INF or not aboard():
		return
	_busy = true
	main._busy = true
	main.player.locked = true
	var at := main.player.pos2()
	var home := q.distance_to(shore_pos()) < 6.0
	store().ou = [] if home else [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(main.player.rotation.y, 0.01)]
	main.player.face_toward(Vector3(q.x, 0, q.y))
	main.player.dismount()
	main.inter.only = []
	_moor()
	Son.play("saut", -6.0)
	await main.player.hop(q, main.walk.height(q.x, q.y), 0.5, 0.46)
	main.player.aloft = false
	main.player.teleport(q, (q - at).normalized())
	Son.play("poser", -7.0)
	main.wheels.refresh_button()
	main._busy = false
	main.player.locked = false
	_busy = false
	_land.enabled = false
	_zoom(CameraRig.WALK)
	main.refresh_action()
	if Large.islet_at(q) != "":
		Jeu.stat("accostages")
	main.save()


func _zoom(to: float) -> void:
	var tw := create_tween()
	tw.tween_property(main.cam, "dist", to, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _ashore() -> void:
	## À terre : le nom de l'îlot où l'on arrive. Le bateau, lui, attend sagement là où on l'a laissé.
	var id := islet()
	if id != _near:
		_near = id
		if id != "":
			_welcome(id)


# --- siffler son bateau -------------------------------------------------------------------------------------------------------------

func may_call() -> bool:
	## Le bateau est-il resté quelque part, trop loin pour y monter ? Alors le bouton du sifflet apparaît.
	return owned() and main.data.id() == "" and not main.inside and not aboard() and _way.is_empty() and not _busy and not store().ou.is_empty() and is_instance_valid(_boat) \
		and main.player.pos2().distance_to(where()[0]) > LOIN_DU_BATEAU


func whistle() -> void:
	## Deux doigts dans la bouche : il répond d'un coup de corne et vient tout seul, au port, ou au bord de l'îlot où l'on se trouve.
	if not may_call():
		return
	main.player.avatar.play_action("wave")
	main.player.avatar.set_expression("surpris", 0.9)
	Son.play("sifflet", -3.0)
	Settings.vibrate(20)
	var from: Vector2 = where()[0]
	var here := islet()
	var goal := _berth(here) if here != "" else []
	store().ou = goal
	var to: Array = where()
	var way := await _route(from, to[0])
	if not is_instance_valid(_boat) or aboard():
		return
	if _boat_i:
		_boat_i.enabled = false
	_way = way
	_gone = 0.0
	var l := 0.0
	for k in range(1, way.size()):
		l += way[k].distance_to(way[k - 1])
	_pace = clampf(l / 9.0, 7.0, 26.0)
	main.hud.show_call(false)
	main.hud.toast("Ton bateau arrive au port" if here == "" else "Ton bateau te rejoint", Style.icon("ancre"))
	main.save()
	await main._wait(0.75)
	Son.play("corne", -14.0, 1.5)


func _follow(delta: float) -> void:
	## Il suit son chemin, ralentit en arrivant, puis se range à sa place.
	var l := 0.0
	for k in range(1, _way.size()):
		l += _way[k].distance_to(_way[k - 1])
	var left := l - _gone
	_gone += _pace * clampf(left / 7.0, 0.14, 1.0) * minf(delta, 0.1)
	var at := _gone
	for k in range(1, _way.size()):
		var d := _way[k].distance_to(_way[k - 1])
		if at <= d or k == _way.size() - 1:
			var p := _way[k - 1].lerp(_way[k], clampf(at / maxf(d, 0.01), 0.0, 1.0))
			var way := _way[k] - _way[k - 1]
			_boat.position.x = p.x
			_boat.position.z = p.y
			if way.length() > 0.05:
				_boat.rotation.y = lerp_angle(_boat.rotation.y, atan2(way.x, way.y), 1.0 - exp(-delta * 4.0))
			break
		at -= d
	if left <= 0.15:
		_way = PackedVector2Array()
		_moor()
		Son.play("cloche_bouee", -8.0, 1.2)
		main.refresh_action()


func _route(from: Vector2, to: Vector2) -> PackedVector2Array:
	## Un chemin sur l'eau, qui contourne l'île et les îlots : on cherche de proche en proche, sur une grille de quatre mètres.
	var w := main.walk
	const PAS := 4.0
	var goal := Vector2i((to / PAS).round())
	var start := Vector2i((from / PAS).round())
	var open_ := [[0.0, start]]
	var cost := {start: 0.0}
	var back := {}
	var ok := {start: true, goal: true}
	var seen := 0
	while not open_.is_empty():
		var best := 0
		for k in range(1, open_.size()):
			if open_[k][0] < open_[best][0]:
				best = k
		var c: Vector2i = open_[best][1]
		open_[best] = open_[-1]
		open_.pop_back()
		if c == goal:
			break
		seen += 1
		if seen % 60 == 0:
			await main.get_tree().process_frame
			if main.walk != w or seen > 5000:
				break
		for i in range(-1, 2):
			for j in range(-1, 2):
				var q := c + Vector2i(i, j)
				if q == c:
					continue
				if not ok.has(q):
					ok[q] = deep(w, Vector2(q) * PAS, 1.1)
				if not ok[q]:
					continue
				var g: float = cost[c] + Vector2(i, j).length()
				if g < float(cost.get(q, INF)):
					cost[q] = g
					back[q] = c
					open_.append([g + Vector2(goal - q).length(), q])
	var out := PackedVector2Array([to])
	var at := goal
	while back.has(at) and at != start:
		at = back[at]
		if at != start:
			out.append(Vector2(at) * PAS)
	out.append(from)
	out.reverse()
	for turn in 3:                       # les angles de la grille s'arrondissent
		var s := out.duplicate()
		for k in range(1, out.size() - 1):
			s[k] = (out[k - 1] + out[k] * 2.0 + out[k + 1]) * 0.25
		out = s
	return out


func _welcome(id: String) -> void:
	var c: Dictionary = Large.plan().ilots[id]
	if store().vus.has(id):
		main.hud.toast(c.nom, Style.icon("ile"))
		return
	store().vus[id] = Clock.today()
	Jeu.stat("ilot_" + id)
	Jeu.gain(40)
	Jeu.earn(DECOUVERTE)
	Son.play("decouverte", -3.0)
	main.player.avatar.set_expression("surpris", 2.0)
	var n: int = found()
	main.news.push(c.nom, Style.icon("ile"), [[null, c.mot], [Style.icon("songe"), Besoins.coins(DECOUVERTE)], [Style.icon("carte"), "%d îlot%s sur %d" % [n, "s" if n > 1 else "", Large.plan().ilots.size()]]], Style.CIEL)
	main.save()


static func found() -> int:
	## Îlots découverts, par soi ou, dans une partie privée, par quelqu'un de l'équipage.
	return Large.plan().ilots.keys().filter(func(id: String) -> bool: return int(Jeu.state.stats.get("ilot_" + id, 0)) > 0).size()


static func species() -> int:
	return ESPECES.filter(func(id: String) -> bool: return Jeu.state.collection.has(id)).size()


# --- le tour de l'île ----------------------------------------------------------------------------------------------------------------

func _round(delta: float) -> void:
	## Passer près des huit bouées, dans l'ordre que l'on veut : chacune a sa note.
	if not _rung.is_empty():
		_run += delta
		_rest += delta
		if _rest > PAUSE:
			_rung.clear()
	var p := main.player.pos2()
	for k in decor.buoys.size():
		if _rung.has(k) or Vector2(decor.buoys[k].position.x, decor.buoys[k].position.z).distance_to(p) > PRES:
			continue
		if _rung.is_empty():
			_run = 0.0
		_rung[k] = true
		_rest = 0.0
		decor.ring(k)
		Son.play("cloche_bouee", -5.0, pow(2.0, NOTES[k] / 12.0))
		Settings.vibrate(15)
		if _rung.size() < decor.buoys.size():
			main.hud.toast("Bouée %d sur %d" % [_rung.size(), decor.buoys.size()], Style.icon("ancre"))
		else:
			_whole()


func _whole() -> void:
	_rung.clear()
	var best := float(store().record)
	var rec := best <= 0.0 or _run < best
	if rec:
		store().record = snappedf(_run, 0.1)
	Jeu.stat("tours_mer")
	var pay := int(store().get("prime", 0)) != Clock.tour
	if pay:
		store()["prime"] = Clock.tour
		Jeu.earn(PRIME)
	Jeu.gain(12)
	Son.play("carillon", -4.0)
	main.fx.burst("etoile", main.player.global_position + Vector3(0, 0.8, 0), 16)
	main.player.avatar.set_expression("rieur", 3.0)
	main.news.push("Le tour de l'île !", Style.icon("ancre"), [[Style.icon("chrono"), "%s%s" % [Course.text_time(_run), "  ·  ton record !" if rec else "  ·  record : " + Course.text_time(best)]]] + ([[Style.icon("songe"), Besoins.coins(PRIME)]] if pay else []), Style.CIEL)


# --- les bouteilles à la mer ---------------------------------------------------------------------------------------------------------

func _taken() -> Dictionary:
	## Ce qui a déjà été ramassé en mer depuis le dernier tour.
	var p: Dictionary = store().pris
	if int(p.t) != Clock.tour:
		p.t = Clock.tour
		p.l = []
	return p


func _scatter() -> void:
	var all_ := bottles_of(main.walk, int(Jeu.monde.graine), Clock.tour)
	_bottles.clear()
	for k: int in all_:
		if not "b%d" % k in _taken().l:
			_bottles[k] = all_[k]
	decor.float_bottles(_bottles)


func _fish_out() -> void:
	var p := main.player.pos2()
	for k: int in _bottles:
		if p.distance_to(_bottles[k]) > 2.1:
			continue
		_taken().l.append("b%d" % k)
		var at: Vector2 = _bottles[k]
		_bottles.erase(k)
		decor.float_bottles(_bottles)
		main.fx.burst("eau", Vector3(at.x, 0.1, at.y), 10)
		Son.play("bouchon", -3.0)
		Jeu.stat("bouteilles")
		Jeu.gain(6)
		_message()
		return


func _message() -> void:
	## Un mot, et un petit quelque chose.
	var n: int = int(store().mot)
	store().mot = n + 1
	var r := randi_range(0, 9)
	var gift: Array = [["perle_mer", 1], ["verre_poli", 2], ["verre_poli", 2], ["coquillage_nacre", 1]][randi() % 4] if r < 5 else []
	var coins := randi_range(3, 9) * 10 if gift.is_empty() else 0
	if gift.is_empty():
		Jeu.earn(coins)
	else:
		Jeu.add_item(gift[0], gift[1], true)
	main.news.push("Une bouteille à la mer", Db.icon("verre_poli"), [[null, MESSAGES[n % MESSAGES.size()]], [Style.icon("songe"), Besoins.coins(coins)] if gift.is_empty() else [Db.icon(gift[0]), Besoins.some(gift[0], gift[1])]], Style.CIEL)


# --- sur les îlots ---------------------------------------------------------------------------------------------------------------------

func renew(_quiet := false) -> void:
	if decor == null:
		return
	_wash_up()
	_scatter()


func regrow() -> void:
	renew()


func _wash_up() -> void:
	## La mer dépose de nouvelles choses sur chaque grève.
	for k: String in _finds:
		_finds[k][0].queue_free()
		_acts.erase(_finds[k][1])
		main.inter.remove(_finds[k][1])
	_finds.clear()
	for id: String in EPAVES:
		var spots := shore_spots(main.walk, id)
		var l := finds_of(id, int(Jeu.monde.graine), Clock.tour)
		for n in spots.size():
			var key := "%s:%d" % [id, n]
			if key in _taken().l:
				continue
			var mi := main.pickups.mesh_node(l[n])
			decor.add_child(mi)
			mi.position = main.world.ground_pos(spots[n].x, spots[n].y) + Vector3(0, 0.02, 0)
			mi.rotation.y = n * 2.2
			mi.visibility_range_end = 34.0
			var i := _put(Interactable.make("greve", mi.position, 1.0, "Ramasser", "main", {"id": key, "objet": l[n]}, 0))
			_finds[key] = [mi, i]


func _may_take() -> bool:
	if Jeu.right() >= Protocole.Droit.RAMASSER:
		return true
	Son.play("refus", -6.0)
	main.hud.toast("Demande d'abord la permission de ramasser ici", Style.icon("verrou"))
	return false


func _pick(i: Interactable) -> void:
	if not _may_take():
		return
	var id: String = i.data.objet
	if not Jeu.can_add(id):
		Son.play("refus", -6.0)
		main.hud.toast("Ton sac est plein", Style.icon("sac"))
		return
	var key: String = i.data.id
	_taken().l.append(key)
	main.player.face_toward(i.pos)
	main.player.avatar.play_action("pickup")
	Son.play("prendre", -4.0)
	var n: Node3D = _finds[key][0]
	_finds.erase(key)
	_acts.erase(i)
	main.inter.remove(i)
	n.queue_free()
	Jeu.add_item(id, 1)
	Jeu.stat("picked")
	Jeu.gain(1)
	main.refresh_action()


func _shake(i: Interactable) -> void:
	if not _may_take():
		return
	var t: Node3D = decor.palms[i.data.id]
	main.player.face_toward(t.position)
	main.player.avatar.play_action("shake")
	Son.play("arbre", -5.0)
	Settings.vibrate(25)
	var tw := decor.create_tween()
	for a: float in [0.06, -0.05, 0.03, -0.015, 0.0]:
		tw.tween_property(t, "rotation:z", a, 0.09)
	main.fx.burst("feuille", t.position + Vector3(0, 3.0 * t.scale.y, 0), 7)
	var key := "p" + String(i.data.id)
	if key in _taken().l:
		main.hud.toast("Plus de noix pour l'instant : reviens dans %s" % Clock.after(), Style.icon("chrono"))
		return
	_taken().l.append(key)
	for k in 2:
		main.pickups.let_fall("noix_coco", t.position + Vector3(cos(k * 2.6) * 0.5, 2.7 * t.scale.y, sin(k * 2.6) * 0.5), t.position, main.player.global_position, k, 2)
	Jeu.gain(1)


# --- le vieux phare --------------------------------------------------------------------------------------------------------------------

static func lit() -> bool:
	return int(Jeu.monde.get("phare", 0)) > 0


func light_up() -> bool:
	## La lampe est réparée : pour toute l'île, et pour toujours.
	if lit():
		return false
	Jeu.monde["phare"] = 1
	return true


func _lighthouse() -> void:
	if lit():
		main._ask("La lampe ronronne. Monter tout en haut ?", [{"t": "Monter"}, {"t": "Une autre fois"}], func(k: int) -> void:
			if k == 0:
				_climb())
		return
	var have := Jeu.total("verre_poli")      # sac et réserve, comme à l'établi
	if have < VERRES:
		main._narrate(["La porte n'est pas fermée. Là-haut, la grosse lampe est en miettes : la mer en a emporté les morceaux.", "Avec %d verres polis, on pourrait la refaire. Tu en as %d. La mer en dépose sur les grèves, et parfois dans les bouteilles." % [VERRES, have]])
		return
	if Jeu.right() < Protocole.Droit.CONSTRUIRE:
		main._narrate(["La lampe est en miettes. C'est à ceux de cette île de décider s'ils veulent la refaire."])
		return
	main._ask("Tu as de quoi refaire la lampe : %d verres polis. On s'y met ?" % VERRES, [{"t": "Réparer la lampe"}, {"t": "Pas encore"}], func(k: int) -> void:
		if k == 0:
			_repair())


func _repair() -> void:
	if not await main.share.orders.ask("phare"):
		return
	Jeu.use("verre_poli", VERRES)
	main._busy = true
	main.mode = Main.Mode.CINEMATIQUE
	main.player.locked = true
	main.hud.set_visible_hud(false)
	main.player.avatar.play_action("craft")
	Son.play("cristal", -5.0)
	await main._wait(1.3)
	var p := decor._beam.position
	main.cam.set_shot(p + Vector3(-9.0, -1.2, 11.0), p + Vector3(0, 0.5, 0), 44.0)      # la lampe au milieu : une bonne nouvelle qui arrive ne la cache pas
	await main._wait(1.1)
	decor.shine(true)
	Son.play("phare", -3.0)
	main.fx.burst("etoile", p, 20)
	await main._wait(3.2)
	main.cam.clear_shot()
	main._busy = false
	main._start_controls()
	Jeu.stat("phare")
	Jeu.gain(120)
	Jeu.add_stock("veilleuse_phare", 1)
	main.news.push("Le phare s'est rallumé !", Db.icon("veilleuse_phare"), [[null, "La nuit, on le voit de toute l'île."], [Db.icon("veilleuse_phare"), "La même en tout petit, pour ta table de nuit"]], Style.SOLEIL)
	main.save()


func _climb() -> void:
	## Une vue de là-haut : l'île tout entière, puis le large.
	main._busy = true
	main.mode = Main.Mode.CINEMATIQUE
	main.player.locked = true
	main.hud.set_visible_hud(false)
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.5)
	main.player.visible = false
	var eye := decor._beam.position + Vector3(0, 0.5, 0)
	var a0 := atan2(-eye.x, -eye.z)          # d'abord vers l'île
	var turn := func(k: float) -> void:
		var a := a0 + k * TAU
		var d := Vector3(sin(a), 0, cos(a))
		main.cam.set_shot(eye + d * 1.35, eye + d * 30.0 + Vector3(0, -5.2, 0), 56.0)
		main.cam.shot_now()
	turn.call(0.0)
	await main.voile.open(0.6)
	Son.play("vent", -14.0)
	await main._wait(1.2)
	var tw := create_tween()
	tw.tween_method(turn, 0.0, 1.0, 13.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	await main.voile.close(0.5)
	main.player.visible = true
	main.cam.clear_shot(true)
	await main.voile.open(0.5)
	main._busy = false
	main._start_controls()


# --- Mamie Écaille, le coffre, les macareux ------------------------------------------------------------------------------------------------

func _mamie() -> void:
	decor.watching = 14.0
	Son.play("tortue", -5.0)
	var o := decor.head.global_position
	main.player.face_toward(o)
	main.cam.set_shot(o + Vector3(-3.3, 1.9, -6.7), o + Vector3(0.1, 0.35, -0.8), 42.0)      # sa tête au-dessus du texte, qui lui cachait le sourire
	var first := int(Jeu.state.stats.get("mamie", 0)) == 0
	var n := int(store().get("mamie", 0))
	var lines: Array = CONFIDENCES[n % CONFIDENCES.size()]
	if first:
		lines = ["…", "Mmmh. Tu marches sur mon dos, petit. Ce n'est rien : ça chatouille.", "On m'appelle Mamie Écaille. J'ai fermé les yeux une minute. C'était il y a deux cents ans, je crois.",
			"Tiens. Un cadeau. Je l'avais sous la patte, il est à ta taille."]
	else:
		store()["mamie"] = n + 1
	main._narrate(lines, func(_k: int) -> void:
		Jeu.stat("mamie")
		if first:
			Jeu.gain(80)
			Jeu.add_stock("tabouret_tortue", 1)
			main.news.push("Un îlot qui parle", Db.icon("tabouret_tortue"), [[Style.icon("coeur"), "Mamie Écaille t'aime bien"], [Db.icon("tabouret_tortue"), "Un tabouret-tortue rejoint ta réserve"]], Style.MENTHE)
			main.save(), MAMIE, Style.MENTHE)


func _chest(i: Interactable) -> void:
	if int(store().coffre) == Clock.today():
		main._narrate(["Le coffre est vide. La marée le remplit la nuit : personne ne sait comment elle fait."])
		return
	if not _may_take():
		return
	var first := int(store().coffre) == 0
	store().coffre = Clock.today()
	main.player.face_toward(i.pos)
	main.player.avatar.play_action("pickup")
	Son.play("decouverte", -4.0)
	main.fx.burst("etincelle", i.pos + Vector3(0, 0.5, 0), 16)
	var coins := randi_range(12, 26) * 10
	Jeu.earn(coins)
	var gift: Array = [["perle_mer", 2], ["minerai", 4], ["cristal", 1], ["coquillage_nacre", 3], ["corail", 4]][randi() % 5]
	Jeu.add_item(gift[0], gift[1], true)
	Jeu.stat("coffres_mer")
	Jeu.gain(15)
	var l := [[Style.icon("songe"), Besoins.coins(coins)], [Db.icon(gift[0]), Besoins.some(gift[0], gift[1])]]
	if first:
		Jeu.add_stock("maquette_bateau", 1)
		l.append([Db.icon("maquette_bateau"), "La Belle-Aurore, en tout petit"])
	main.news.push("Le coffre de la Belle-Aurore", Db.icon("coffre_tresor"), l, Style.SOLEIL)
	main.save()


func _puffins() -> void:
	if int(store().nourris) == Clock.tour:
		main._narrate([["Ils digèrent. L'un d'eux s'est endormi debout.", "Ils discutent entre eux. Tu crois reconnaître ton prénom.", "Ils te saluent d'un hochement de bec. C'est rare."][randi() % 3]])
		return
	var l: Array = Jeu.state.bag.map(func(b: Array) -> String: return b[0]).filter(func(id: String) -> bool: return Db.items.has(id) and Db.items[id].type == "poisson")
	if l.is_empty():
		main._narrate(["Cinq macareux. Ils regardent ton sac, puis toi, puis ton sac.", "Un poisson leur ferait plaisir. N'importe lequel : ils ne sont difficiles qu'en public."])
		return
	l.sort_custom(func(a: String, b: String) -> bool: return int(Db.items[a].valeur) < int(Db.items[b].valeur))
	var id: String = l[0]
	main._ask("Leur donner %s ?" % Db.with_article(id), [{"t": "Bon appétit !"}, {"t": "Pas celui-là"}], func(k: int) -> void:
		if k != 0:
			return
		Jeu.remove_item(id, 1)
		store().nourris = Clock.tour
		Jeu.stat("macareux")
		Jeu.gain(10)
		Son.play("macareux", -5.0)
		for b in decor.birds:
			b.wait = 0.0
			main.fx.burst("coeur", (b.n as Node3D).position + Vector3(0, 0.6, 0), 2)
		Jeu.add_item("plume_macareux", 3, true)
		main.hud.toast("Ils te laissent trois plumes en échange", Db.icon("plume_macareux")))


# --- au port ----------------------------------------------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	return [{"t": "Le petit bateau", "vers": "action:bateau"}] if who == "neree" and Jeu.own() and Habitants.state(who) == "installe" else []


func dialogue(n: String) -> bool:
	if n != "bateau":
		return false
	main.dialogue_panel(BateauPanel.new(), "Il attend au bout du ponton. Et il a hâte, ça se voit à sa façon de flotter !" if owned() else "Je l'ai construit moi-même. Deux fois : la première, il est parti sans moi !")
	return true


func known() -> bool:
	## A-t-on une raison de regarder la carte marine ?
	return main.data.id() == "" and (open() or owned() or aboard() or islet() != "")


func spot_of(what: String) -> Vector2:
	## Où mène la flèche des quêtes : le bateau, le phare, ou l'îlot inconnu le plus proche.
	if main.data == null or main.data.id() != "":
		return Vector2.INF
	match what:
		"phare":
			var d: Array = Large.plan().ilots.phare.porte
			return Large.center("phare") + Vector2(d[0], d[1])
		"enigmes":
			var d: Array = Large.plan().ilots.enigmes.porte
			if aboard() or islet() == "enigmes":
				return Large.center("enigmes") + Vector2(d[0], d[1])
		"ilot":
			var best := Vector2.INF
			for id: String in Large.plan().ilots:
				var c := Large.center(id)
				if int(Jeu.state.stats.get("ilot_" + id, 0)) == 0 and (best == Vector2.INF or main.player.pos2().distance_to(c) < main.player.pos2().distance_to(best)):
					best = c
			if aboard() or best == Vector2.INF:
				return best
	return Vector2.INF if aboard() else where()[0]


func on_map() -> Array:
	## Les repères de la mer, sur la carte : on ne nomme un îlot qu'après y avoir posé le pied.
	var out := []
	for id: String in Large.plan().ilots:
		var known := int(Jeu.state.stats.get("ilot_" + id, 0)) > 0
		out.append([Large.plan().ilots[id].nom if known else "Un îlot inconnu", Large.center(id), "ile" if known else "recherche"])
	if owned() and not aboard():
		out.append(["Mon bateau", where()[0], "ancre"])
	return out
