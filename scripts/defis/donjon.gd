class_name Donjon
extends PartieDefi
## La visite du manoir : on entre dans une salle, on la vide, la porte suivante s'ouvre, jusqu'au Baron. Seul, à deux ou à trois.
## Les points tombent dans un pot commun, partagé à la fin. On ne perd jamais : sans cœurs, on s'assoit un instant, et le pot baisse un peu.

const VUE := Vector3(0, 7.0, 6.7)
const HEART := Color("#ff4d74")
const DERNIERE := 5
const COFFRE := 15
const TRESOR := 40
const MOTS := {
	"porte": "La porte s'ouvre…", "libre": "Salle vidée ! La porte s'ouvre", "quitter": "Tu gardes tes points déjà gagnés : %d. Le Baron, lui, garde ses tapis.",
	"victoire": "Le Baron a filé par la cheminée !", "coeurs": "Tous tes cœurs sont revenus !", "colere": ["", "« Mes tapis ! Mes beaux tapis ! »", "« Là, je suis TRÈS mal élevé ! »"],
	"assis": "Assis %d fois : un peu moins de points",
	"chef": "Le Baron Courant-d'Air", "vaincu": "Le Baron Courant-d'Air est vaincu !", "compte": "%d ombres en étoiles", "icone": "fantome", "fini": "Manoir vidé !",
}

var home: LieuManoir
var war: OmbresManoir
var room := 0                        ## la salle où l'on se bat, ou que l'on vient de vider
var pool := 0                        ## le pot commun
var phase := "libre"                 ## « libre » : la porte est ouverte ; « combat » ; « fin »
var won := false
var robot := Callable()

var _down := {}                      ## joueurs assis
var _pops: Array = []
var _beat := 0.0
var _had := Nuee.COEURS
var _tell := 0.0
var _late := 0.0
var _was_down := false
var _end := 0.0
var _shown := 0.0
var _up := 0.0                       ## la caméra lève les yeux vers le Baron, au fond de sa salle
var _row := Vector2.ZERO             ## où sont dessinés les cœurs


func _prepare(_d: Dictionary) -> void:
	home = place as LieuManoir
	home.reset()
	word_y = 186.0
	limit = 7200.0
	add_pad("Glisse pour bouger")
	pad.add_key("tir", "etoile", Style.SOLEIL.darkened(0.04), 84, Vector2(124, 128), "Garde appuyé")
	pad.add_key("nova", "eclat", Style.LAVANDE, 56, Vector2(288, 88), "Étoile géante")
	pad.add_key("saut", "saut", Style.CIEL, 52, Vector2(102, 280), "Saut")
	pad.hit.connect(func(id: String) -> void:
		if not running:
			return
		if id == "nova" and not war.nova():
			Son.play("refus", -14.0)
		elif id == "saut" and war.down <= 0.0:
			main.player.jump())
	war = _army()
	war.home = home
	war.donjon = self
	war.boss = boss
	war.crew = crew.size()
	war.hard = 1.0 if rank == 1 else 0.0
	home.add_child(war)
	war.setup(main, home)
	war.cleared.connect(_on_cleared)
	war.say_wave.connect(func(s: String) -> void:
		if s != "":
			say(s, 1.8, Color("#ffe08a")))
	war.scored.connect(func(n: int, at: Vector3) -> void:
		_gain(n)
		_pops.append(["+%d" % n, at, 0.0])
		if _pops.size() > 14:
			_pops.pop_front())
	war.hurt.connect(func(_n: int) -> void: _beat = 1.0)


func _army() -> OmbresManoir:
	return OmbresManoir.new()


func mots() -> Dictionary:
	## Ce qui se dit ici. Le temple englouti a ses propres mots.
	return MOTS


func start_at() -> Array:
	var d := home.door_at(0)
	var k := maxi(0, crew.find(recess.me()))
	return [Vector2(Interieur.ORIGIN.x + d.x + [0.0, -1.1, 1.1][k % 3], Interieur.ORIGIN.z + d.y + 2.7 + (0.7 if k > 0 else 0.0)), Vector2(0, -1)]


func go() -> void:
	super()
	war.running = true
	war.time = 0.0
	home.open(0)
	say(mots().porte, 1.6, Color("#e2c8ff"))


func over() -> void:
	war.stop_all()
	super()


func _exit_tree() -> void:
	if is_instance_valid(war):
		war.leave()
	if is_instance_valid(home):
		home.reset()
	super()


func may_move() -> bool:
	return war.down <= 0.0 and phase != "fin"


func drive() -> Vector2:
	if robot.is_valid() and running and may_move():
		return robot.call()
	return super()


func hold(on: bool) -> void:
	super(on)
	if alone():
		war.set_process(not on)


func keeps() -> bool:
	return true


func quit_text() -> String:
	return mots().quitter % share()


func share() -> int:
	## Ma part du pot : partagé, un peu plus gros à plusieurs, un peu plus petit à chaque fois que l'on s'assoit.
	var p := float(pool) / crew.size() * (1.3 if crew.size() > 1 else 1.0) * (1.7 if rank == 1 else 1.0)
	return roundi(p * (1.0 - minf(0.40, 0.08 * war.lost)))


func _gain(n: int) -> void:
	if boss:
		pool += n


# --- où est tout le monde -----------------------------------------------------------------------------------------------------------------

func spot_rel(id: int) -> Vector2:
	return spot_of(id) - Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z)


func all_spots() -> Array:
	return crew.map(spot_rel).filter(func(p: Vector2) -> bool: return p.length() < 400.0)


func standing() -> Array:
	## Ceux qui sont debout : ce sont eux que les ombres poursuivent.
	var l := []
	for id: int in crew:
		if not _down.get(id, false) and spot_rel(id).length() < 400.0:
			l.append(spot_rel(id))
	return l


# --- salle après salle ---------------------------------------------------------------------------------------------------------------------

func _inside(p: Vector2, k: int) -> bool:
	var r := home.sol.salles[k]
	return r.has_point(p) and p.y < r.end.y - 1.1


func _turn(delta: float) -> void:
	_beat = move_toward(_beat, 0.0, delta * 2.2)
	_shown = lerpf(_shown, pool, 1.0 - exp(-delta * 9.0))
	for k in range(_pops.size() - 1, -1, -1):
		_pops[k][2] += delta
		if _pops[k][2] > 0.8:
			_pops.remove_at(k)
	war.firing = pad.held("tir") or Input.is_key_pressed(KEY_SPACE)
	pad.keys.nova.gauge = war.charge
	pad.keys.nova.on = war.charge >= 1.0
	pad.keys.saut.on = war.down <= 0.0
	if pad.held("tir"):
		pad.keys.tir.cap = ""
	var p := rel()
	var k := home.sol.room_of(p)
	if k >= 0 and k != home.here:
		home.enter(k)
	var sat := war.down > 0.0
	if sat != _was_down:
		_was_down = sat
		_down[recess.me()] = sat
		recess.tell({"e": "assis", "a": 1 if sat else 0})
	_around(p)
	if phase == "fin":
		_end -= delta
		if _end <= 0.0:
			over()
		return
	if phase == "libre" and boss:
		var next := room + 1
		var there := all_spots().filter(func(q: Vector2) -> bool: return _inside(q, next)).size()
		_late = _late + delta if there > 0 else 0.0
		if there >= all_spots().size() or _late > 9.0:
			recess.tell({"e": "salle", "n": next})
			_begin_room(next)
	if boss:
		_spread(delta)


func _begin_room(n: int) -> void:
	room = n
	phase = "combat"
	_late = 0.0
	if not _inside(rel(), n):
		# les retardataires arrivent avec les autres
		var d := home.door_at(n - 1)
		main.player.teleport(Vector2(Interieur.ORIGIN.x + d.x, Interieur.ORIGIN.z + d.y - 1.6), Vector2(0, -1))
		home.enter(n)
	home.shut(n - 1)
	Son.play("porte", -3.0, 0.7)
	if n == DERNIERE:
		Son.music("musique_finale", 1.0)
	war.wake(n)


func _on_cleared() -> void:
	if not boss:
		return
	recess.tell({"e": "libre", "n": room, "p": pool})
	_free_room()


func _free_room() -> void:
	if room >= DERNIERE:
		_victory()
		return
	phase = "libre"
	home.open(room)
	Son.play("carillon", -4.0)
	say(mots().libre, 1.9, Color("#a8ffd0"))


func _victory() -> void:
	phase = "fin"
	won = true
	_end = 3.4
	if boss:
		pool += TRESOR * crew.size()
	home.show_prize(main.player)
	home.open_box(home.tresor)
	Son.play("bravo", -2.0)
	say(mots().victoire, 3.0, Color("#ffe08a"))
	var at := Interieur.ORIGIN + home.tresor.position
	for k in 5:
		main.fx.burst("etoile", at + Vector3(randf_range(-1, 1), 0.9, randf_range(-1, 1)), 14)


func _around(p: Vector2) -> void:
	## Le coffre, la fontaine, les flammes : ce que l'on trouve en chemin.
	if phase == "libre" and room == 2 and not home.coffre.get_meta("ouvert") and p.distance_to(Vector2(home.coffre.position.x, home.coffre.position.z)) < 1.5:
		recess.tell({"e": "coffre"})
		_chest()
	if home.here == 4 and not home.bue and phase == "libre" and room == 4 and p.distance_to(Vector2(home.fontaine.position.x, home.fontaine.position.z)) < 1.35 and war.hearts < Nuee.COEURS:
		home.bue = true
		war.hearts = Nuee.COEURS
		war.hurt.emit(war.hearts)
		Son.play("coeur", -2.0)
		say(mots().coeurs, 1.7, Color("#ffc2d6"))
		main.fx.burst("coeur", main.player.global_position + Vector3(0, 1.0, 0), 16)
	if home.here == 3 and room == 3 and phase == "combat":
		for b: Array in home.buses:
			var at := Vector2(b[0].x, b[0].z)
			if LieuManoir.flame(b[2], home.time()) > 0.45 and p.distance_to(at) < 0.50 and not war.aloft():
				war.jet(at)


func _chest() -> void:
	if home.coffre.get_meta("ouvert"):
		return
	home.open_box(home.coffre)
	Son.play("prendre", -2.0)
	if boss:
		pool += COFFRE * crew.size()
	_pops.append(["+%d" % (COFFRE * crew.size()), Interieur.ORIGIN + home.coffre.position + Vector3(0, 0.8, 0), 0.0])
	main.fx.burst("etoile", Interieur.ORIGIN + home.coffre.position + Vector3(0, 0.7, 0), 16)


# --- à plusieurs --------------------------------------------------------------------------------------------------------------------------------

func _spread(delta: float) -> void:
	if alone():
		return
	_tell -= delta
	if _tell > 0.0:
		return
	_tell = 0.15
	recess.tell({"e": "suite", "b": war.pack(), "p": pool, "n": room, "f": phase})


func tell_wave(n: int) -> void:
	recess.tell({"e": "vague", "n": n})


func tell_word(k: int) -> void:
	recess.tell({"e": "baron", "n": k})


func tell_shock(p: Vector2, r: float) -> void:
	if boss:
		recess.tell({"e": "choc", "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)], "r": snappedf(r, 0.1)})


func tell_ring(p: Vector2, r: float, s: float) -> void:
	recess.tell({"e": "rond", "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)], "r": snappedf(r, 0.1), "s": snappedf(s, 0.01)})


func tell_ball(f: Dictionary, way: Vector2) -> void:
	recess.tell({"e": "boule", "p": [snappedf(f.p.x, 0.01), snappedf(f.p.y, 0.01)], "v": [snappedf(way.x, 0.01), snappedf(way.y, 0.01)], "h": snappedf(f.s.h, 0.1)})


func tell_gone(_f: Dictionary) -> void:
	pass                                 # elle ne sera plus dans la prochaine liste : les autres la font éclater


func tell_hit(id: int, n: int) -> void:
	recess.tell({"e": "pan", "i": id, "n": n})


func tell_shot(p: Vector3, d: Vector3) -> void:
	## Mon tir, pour que les autres le voient.
	if not alone():
		recess.tell({"e": "tir", "p": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)], "d": [snappedf(d.x, 0.01), snappedf(d.y, 0.01), snappedf(d.z, 0.01)]})


func tell_nova() -> void:
	if not alone():
		recess.tell({"e": "nova"})


static func _point(v: Variant) -> Vector2:
	var l := Protocole.list(v, 2)
	return Vector2(Protocole.real(l[0], -60, 60), Protocole.real(l[1], -80, 20)) if l.size() == 2 else Vector2.INF


func hears(from: int, d: Dictionary) -> void:
	var chief: bool = from == crew[0] and not boss
	match Protocole.text(d.get("e"), 12):
		"assis":
			_down[from] = Protocole.num(d.get("a"), 0, 1) == 1
		"pan":
			if boss:
				var f := war.by_id(Protocole.num(d.get("i"), 0, 0xffff))
				if not f.is_empty():
					war._hit(f, Protocole.num(d.get("n"), 1, 5))
		"coffre":
			_chest()
		"tir":
			var p := Protocole.list(d.get("p"), 3)
			var v := Protocole.list(d.get("d"), 3)
			if p.size() == 3 and v.size() == 3:
				var way := Vector3(Protocole.real(v[0], -1, 1), Protocole.real(v[1], -1, 1), Protocole.real(v[2], -1, 1))
				if way.length() > 0.5:
					war.shot_of(from, Vector3(Protocole.real(p[0], -60, 60), Protocole.real(p[1], 0, 4), Protocole.real(p[2], -80, 20)), way.normalized())
		"nova":
			war.nova_of(spot_rel(from))
		"suite":
			if chief:
				pool = Protocole.num(d.get("p"), 0, 100000)
				if d.get("b") is PackedByteArray:
					war.unpack(d.b)
		"salle":
			var n := Protocole.num(d.get("n"), 1, DERNIERE)
			if chief and n == room + 1:
				_begin_room(n)
		"vague":
			if chief:
				war._call_wave()
		"baron":
			if chief:
				say(mots().colere[Protocole.num(d.get("n"), 0, 2)], 1.8, Color("#ffe08a"))
				Son.play("ombre_grogne", 0.0, 0.62)
		"libre":
			if chief and phase == "combat":
				pool = Protocole.num(d.get("p"), 0, 100000)
				room = Protocole.num(d.get("n"), 1, DERNIERE)
				war.unpack(PackedByteArray())
				_free_room()
				if won:
					pool += TRESOR * crew.size()
		"choc":
			var p := _point(d.get("p"))
			if chief and p != Vector2.INF:
				main.fx.burst("poussiere", Interieur.ORIGIN + Vector3(p.x, 0.2, p.y), 16)
				Son.play("eboulis", -5.0, 0.8)
				if war.me().distance_to(p) < Protocole.real(d.get("r"), 0.0, 5.0):
					war._wound(p)
		"rond":
			var p := _point(d.get("p"))
			if chief and p != Vector2.INF:
				war.ring_from(p, Protocole.real(d.get("r"), 0.5, 5.0), Protocole.real(d.get("s"), 0.2, 2.0))
		"boule":
			var p := _point(d.get("p"))
			var v := Protocole.list(d.get("v"), 2)
			if chief and p != Vector2.INF and v.size() == 2:
				war.ball_from(p, Vector2(Protocole.real(v[0], -1, 1), Protocole.real(v[1], -1, 1)), Protocole.real(d.get("h"), 0.2, 2.0))


func left_by(id: int) -> void:
	super(id)
	_down.erase(id)
	war.drop_wand(id)


# --- la fin -------------------------------------------------------------------------------------------------------------------------------------------

func result() -> Dictionary:
	var l := [[mots().icone, mots().compte % war.kills]]
	if won:
		l.push_front(["coupe", mots().vaincu])
	else:
		l.push_front(["porte", "Tu es allé jusqu'à : %s" % String(home.salles[clampi(room, 0, DERNIERE)][0]).to_lower()])
	if crew.size() > 1:
		l.append(["amis", "Le pot de %d points est partagé entre vous, avec un tiers en plus" % pool])
	if war.lost > 0:
		l.append(["coeur", mots().assis % war.lost])
	return {"etoiles": (3 if war.lost == 0 else (2 if war.lost < 3 else 1)) if won else 0, "part": 1.0, "mot": mots().fini if won else "À bientôt", "lignes": l, "gagne": won, "points": share()}


func finish_scene(res: Dictionary) -> void:
	main.player.avatar.visible = true
	Son.music("", 1.0)
	super(res)


func camera(delta: float) -> Array:
	var p := main.player.global_position
	p.y = 0.0
	var o := Interieur.ORIGIN
	var c := home.sol.salles[clampi(home.here, 0, DERNIERE)].get_center()
	var q := Vector3(lerpf(p.x, o.x + c.x, 0.22), 0, lerpf(p.z, o.z + c.y, 0.10))
	var v := VUE * (1.16 if home.here == DERNIERE else 1.0)      # le Baron est grand : on recule un peu
	if _eye == Vector3.INF:
		_eye = q + v
	_eye = _eye.lerp(q + v, 1.0 - exp(-delta * 5.0))
	# le Baron, au fond de sa salle : on lève un peu les yeux, sinon le titre lui cache la figure
	var far := 0.0
	if home.here == DERNIERE and not war.baron.is_empty() and not war.baron.dead:
		far = clampf((p.z - o.z - float(war.baron.p.y) - 3.0) / 4.0, 0.0, 1.0)
	_up = lerpf(_up, far, 1.0 - exp(-delta * 2.0))
	return [_eye, _eye + Vector3(0, 0.5 - VUE.y + 2.0 * _up, -VUE.z - 0.9), 46.0]


# --- affichage ---------------------------------------------------------------------------------------------------------------------------------------------

func _paint() -> void:
	var c := _plate(560.0)
	var nom: String = home.salles[clampi(home.here, 0, DERNIERE)][0]
	draw_string(Style.F_FORT, Vector2(c.x - 250.0, c.y - 8.0), Langue.t("Salle %d sur %d" % [clampi(home.here, 1, DERNIERE), DERNIERE]), HORIZONTAL_ALIGNMENT_LEFT, 300, 21, Style.NUIT_DOUX)
	draw_string(Style.F_TITRE, Vector2(c.x - 250.0, c.y + 24.0), Langue.t(nom), HORIZONTAL_ALIGNMENT_LEFT, 330, 26, Style.NUIT)
	draw_texture_rect(_gem()[0], Rect2(c.x + 128.0, c.y - 22.0, 44, 44), false, _gem()[1])
	draw_string(Style.F_TITRE, Vector2(c.x + 182.0, c.y + 13.0), str(roundi(_shown)), HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Style.NUIT)
	var m := Style.safe_margins(self)
	# les cœurs à droite de la croix ; sur un écran étroit, en dessous
	var row := Vector2(m.x + 8.0 + _close.size.x + 42.0, m.y + 46.0)
	if row.x + 60.0 * (Nuee.COEURS - 1) + 40.0 > c.x - 280.0:
		row = Vector2(m.x + 48.0, m.y + _close.size.y + 46.0)
	_row = row
	for i in Nuee.COEURS:
		var full := i < war.hearts
		var z := 62.0 * (1.0 + (0.4 * _beat if i == war.hearts or i == war.hearts - 1 else 0.0))
		var o := Vector2(row.x + 60.0 * i, row.y)
		_heart(o, z * 1.16, Color(1, 1, 1, 1.0 if full else 0.42))
		_heart(o, z * (0.92 if full else 0.80), HEART if full else Color(0.13, 0.09, 0.30, 0.95))
	if not war.baron.is_empty() and not war.baron.dead and phase == "combat" and room == DERNIERE:
		var part: float = float(war.baron.pv) / float(war.baron.max) if boss else float(war.baron.get("part", 1.0))
		var r := Rect2(size.x * 0.5 - 260.0, m.y + 118.0, 520.0, 20.0)
		draw_style_box(Style.box(Color(0.10, 0.07, 0.26, 0.72), 12, 0, 0), r.grow(5))
		draw_style_box(Style.box(Color("#e58a3c") if part > 0.33 else Style.CORAIL, 10, 0, 0), Rect2(r.position, Vector2(maxf(20.0, r.size.x * part), r.size.y)))
		_text(Style.F_FORT, mots().chef, Vector2(size.x * 0.5, m.y + 135.0), 19, Color.WHITE)
	for q: Array in _pops:
		var at := over_head(q[1])
		_text(Style.F_TITRE, q[0], at - Vector2(0, 60.0 * float(q[2])), 30, Color("#ffe58a", clampf((0.8 - float(q[2])) * 4.0, 0.0, 1.0)))
	if phase == "libre" and running:
		var d := home.door_at(room)
		_pointer(d + Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z) + Vector2(0, -1.5), Color("#ffe08a"))


func _gem() -> Array:
	## Ce que l'on gagne ici : des points du manoir.
	return [Style.icon("etoile"), Style.LAVANDE]


func _heart(o: Vector2, z: float, col: Color) -> void:
	draw_texture_rect(Style.icon("coeur"), Rect2(o - Vector2(z, z) * 0.5, Vector2(z, z)), false, col)


func tune() -> String:
	return "finale" if room == DERNIERE and phase != "fin" else "combat" if phase == "combat" else "grotte"
