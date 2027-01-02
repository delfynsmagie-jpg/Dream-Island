class_name PisteDeDanse
extends JeuMaison
## La piste de danse : les flèches montent, on touche la bonne quand elle arrive en haut. Le morceau et ses notes sont ceux du groupe (voir Concert).
## Chaque téléphone joue sa musique et compte ses propres pas ; le meneur réunit les points. Plus il y a de monde qui tombe juste, plus le sol s'allume.

const AIRS := ["petit_nuage", "danse_lampions", "minuit"]
const VOIX := ["flute", "clavier", "flute"]      ## la partie que l'on danse
const NX := 10
const NZ := 7
const C := Vector2(0, -0.9)
const PAS := ["fleche_g", "monter", "fleche_d"]
const TEINTE := [Color("#ff7fb0"), Color("#ffd35c"), Color("#5fd3f0")]
const CLES := ["gauche", "haut", "droite"]
const MONTE := 1.75                  ## secondes qu'une flèche met à monter
const DON := [[0.62, 0.30], [0.72, 0.38], [0.80, 0.46]]      ## un habitant : part de pas justes, et de pas parfaits parmi eux

var concert: Concert
var floor_: MultiMesh
var heat := 0.0                      ## 0 à 1 : combien le sol s'allume
var mine_ := 0
var combo := 0
var best := 0
var _beat := -1
var _flash := [0.0, 0.0, 0.0]
var _pop := []                       ## [mot, couleur, âge]
var _tell_t := 0.0
var _crowd := {}                     ## clé -> sa série en cours, telle qu'il l'a dite
var _style := 0
var _bot_next := 0


func _prepare(d: Dictionary) -> void:
	full = maxi(6, crew.size())
	limit = 3600.0
	word_y = 190.0
	unit = "point"
	add_pad("")
	pad.stick_off = true
	for k in 3:
		pad.add_key(CLES[k], PAS[k], TEINTE[k], 82, Vector2(130, 130))
	pad.hit.connect(func(id: String) -> void: press(CLES.find(id)))
	_fill(d, _spot, Vector2(0, 1))
	rings(0.44)
	_tiles()
	concert = Concert.new()
	add_child(concert)
	concert.setup(AIRS[rank], VOIX[rank], 2 if rank == 0 else 3)
	concert.touched.connect(_on_touched)
	concert.missed.connect(_on_missed)
	concert.ended.connect(_song_over)
	Son.music("", 0.6)
	place.joy = 0.5


func _spot(k: int) -> Vector2:
	## Une dalle chacun : devant d'abord, au milieu, puis en quinconce.
	const L := [[0, 1.5], [-2, 0.5], [2, 0.5], [-4, 1.5], [4, 1.5], [0, -0.9], [-3, -1.1], [3, -1.1], [-1.4, -2.3], [1.4, -2.3], [-4.3, -2.3], [4.3, -2.3]]
	var p: Array = L[k % L.size()]
	return C + Vector2(p[0], p[1])


func start_at() -> Array:
	return [place.to_world(_spot(seat_of(my_key()))), Vector2(0, 1)]


func _tiles() -> void:
	floor_ = MultiMesh.new()
	floor_.transform_format = MultiMesh.TRANSFORM_3D
	floor_.use_colors = true
	floor_.mesh = Modeles.mesh("maison_piste_danse", "dalle")
	floor_.instance_count = NX * NZ
	for k in NX * NZ:
		floor_.set_instance_transform(k, Transform3D(Basis.IDENTITY, Vector3((k % NX) - NX * 0.5 + 0.5 + C.x, 0.03, (k / NX) - NZ * 0.5 + 0.5 + C.y)))
		floor_.set_instance_color(k, Color("#4a3f86"))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = floor_
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	place.add_child(mi)
	marks.append(mi)


func go() -> void:
	super()
	concert.go()
	_pace(float(concert.song.bpm) / 110.0)


func _pace(k: float) -> void:
	main.player.avatar.play_loop("dance", 0.25, k)
	main.player.emote_loop = "dance"
	main.player.emote_pace = k
	for c in pals:
		c.rig.play_loop("dance", 0.25, k * (1.0 if c.job.k % 2 else 1.02))


func may_move() -> bool:
	return false


func hold(on: bool) -> void:
	super(on)
	if alone():
		concert.hold(on)


# --- mes pas ------------------------------------------------------------------------------------------------------------------------------

func press(lane: int) -> void:
	if lane < 0 or not running:
		return
	_flash[lane] = 1.0
	if concert.press(lane) == 0:
		combo = 0                        # un pas de trop casse la série, sans rien enlever


func _times() -> int:
	return 1 + mini(3, combo / 8)


func _on_touched(lane: int, how: int) -> void:
	combo += 1
	best = maxi(best, combo)
	mine_ += (3 if how == 2 else 1) * _times()
	_pop = ["Parfait !" if how == 2 else "Bien !", TEINTE[lane].lightened(0.25), 0.0]
	Settings.vibrate(8)
	var at := me_at()
	burst("etoile" if how == 2 else "etincelle", Vector3(at.x, 1.3, at.y), 4 if how == 2 else 2)
	if combo > 0 and combo % 16 == 0:
		say("Série de %d !" % combo, 1.0, Color("#ffe08a"))
		main.player.jump()
		place.joy = 1.0


func _on_missed(_lane: int) -> void:
	combo = 0
	_pop = ["Raté", Color("#c9bfe8"), 0.0]


func _did(key: String, d: Dictionary) -> void:
	if Protocole.text(d.get("a"), 8) != "pas":
		return
	_crowd[key] = Protocole.num(d.get("c"), 0, 200)
	if not boss and key != my_key():
		return
	# personne ne gagne plus vite que les notes ne passent
	var most := int(maxf(0.0, concert.t + 1.0) * 5.0) * 12 + 24
	var n := mini(Protocole.num(d.get("n"), 0, 9999), most)
	if n > int(points.get(key, 0)):
		points[key] = n
		_fresh[key] = _clock


# --- le temps qui passe -------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	for k in 3:
		_flash[k] = maxf(0.0, _flash[k] - delta * 5.0)
	if not _pop.is_empty():
		_pop[2] += delta
	if robot.is_valid():
		robot.call()
	_tell_t -= delta
	if _tell_t <= 0.0:
		_tell_t = 0.8
		act({"a": "pas", "n": mine_, "c": combo})
		score_all()
	if boss:
		_bots()
	var b := int(floorf(concert.t / concert.beat()))
	var up := 0.0
	for key: String in keys():
		up += clampf(float(_crowd.get(key, 0)) / 14.0, 0.0, 1.0)
	heat = lerpf(heat, clampf(0.22 + 0.10 * keys().size() * 0.5 + up / maxf(1.0, keys().size()) * 0.7, 0.0, 1.0), 1.0 - exp(-delta * 1.4))
	if b != _beat and running:
		_beat = b
		_light(b)
		if b % 2 == 0:
			for c in pals:
				if randf() < 0.22:
					c.hop(0.32)
		place.joy = maxf(place.joy, 0.25 + heat * 0.6)
	for c in pals:
		c.at = c.at
		var y := 0.06
		if c.hopping():
			c.step(delta)
		c.global_position.y = maxf(c.global_position.y, y)


func _bots() -> void:
	## Les habitants dansent les mêmes notes, chacun avec son oreille.
	while _bot_next < concert.notes.size() and concert.t > float(concert.notes[_bot_next][0]):
		_bot_next += 1
		for k in pals.size():
			var key := "b%d" % k
			var c: Array = DON[rank]
			var gift := 0.92 + 0.12 * ((k * 7) % 5) / 4.0
			if randf() < float(c[0]) * gift:
				var s := int(_crowd.get(key, 0)) + 1
				_crowd[key] = s
				points[key] = int(points.get(key, 0)) + (3 if randf() < float(c[1]) else 1) * (1 + mini(3, s / 8))
			else:
				_crowd[key] = 0


func _light(b: int) -> void:
	## Le sol change de dessin à chaque temps : damier, vagues, croix, anneaux.
	if b % 16 == 0:
		_style = (_style + 1) % 4
	var cols := [Color("#ff7fb0"), Color("#ffd35c"), Color("#5fd3f0"), Color("#b69cf5"), Color("#7ff0b8")]
	var off := Color("#3a2f66")
	for k in NX * NZ:
		var x := k % NX
		var z := k / NX
		var on := false
		var c := 0
		match _style:
			0:
				on = (x + z + b) % 2 == 0
				c = (x + b) % 5
			1:
				on = (x + b) % 4 < 2
				c = (z + b) % 5
			2:
				on = absi(x - 4) + absi(z - 3) == posmod(b, 7) or absi(x - 5) + absi(z - 3) == posmod(b + 3, 7)
				c = b % 5
			_:
				var r := maxi(absi(x * 2 - 9) / 2, absi(z - 3))
				on = (r + b) % 3 == 0
				c = (r + b) % 5
		floor_.set_instance_color(k, off.lerp(cols[c], heat) if on else off.lerp(cols[(c + 2) % 5], heat * 0.16))


func _song_over() -> void:
	act({"a": "pas", "n": mine_, "c": best})
	score_all()
	if boss:
		await get_tree().create_timer(0.9).timeout      # les derniers points des autres arrivent
		if running and boss:
			order("fini")


func _begin_step(n: String, _d: Dictionary) -> void:
	if n == "fini":
		over()


func lead() -> void:
	super()
	if not concert.running:
		order("fini")


func camera(delta: float) -> Array:
	var sw := sin(_clock * 0.35) * 0.9
	return glide(Vector3(sw, 4.3, 7.6), Vector3(sw * 0.3, 1.0, -1.1), 46.0, delta, 2.0)


func tune() -> String:
	return "-"


func _extra(pts: float, l: Array) -> float:
	var all := float(concert.perfect + concert.good) / maxf(1.0, concert.notes.size())
	l.append(["note", "%d pas sur %d, dont %d parfaits. Plus longue série : %d" % [concert.perfect + concert.good, concert.notes.size(), concert.perfect, best]])
	if heat > 0.72:
		pts += 5.0
		l.append(["ampoule", "Toute la piste était allumée : +5 points"])
	return pts * lerpf(0.6, 1.25, all) * [0.85, 1.0, 1.2][rank]


func finish_scene(res: Dictionary) -> void:
	main.player.emote_loop = ""
	concert.stop()
	super(res)


func _exit_tree() -> void:
	if is_instance_valid(main) and is_instance_valid(main.player):
		main.player.emote_loop = ""
		main.player.emote_pace = 1.0
	super()


# --- affichage ----------------------------------------------------------------------------------------------------------------------------

func _place_keys() -> void:
	## Trois grosses touches : une sous le pouce gauche, deux sous le pouce droit.
	var m := Style.safe_margins(self)
	var far := size.x - m.x - m.z - 130.0
	var lefty: bool = Settings.get_v("left_handed")
	pad.keys[CLES[0]].at = Vector2(130.0 if lefty else far, 130.0)
	pad.keys[CLES[1]].at = Vector2(far - 190.0 if lefty else 320.0, 130.0)
	pad.keys[CLES[2]].at = Vector2(far if lefty else 130.0, 130.0)


func _paint() -> void:
	_place_keys()
	var m := Style.safe_margins(self)
	var c := _plate(470.0)
	_text_in(Style.F_TITRE, "%d" % mine_, Vector2(c.x - 150.0, c.y), 40, Style.CORAIL)
	_text_in(Style.F_FORT, concert.song.nom, Vector2(c.x + 30.0, c.y - 15.0), 23, Style.NUIT)
	var bar := Rect2(c.x - 70.0, c.y + 14.0, 220.0, 12.0)
	draw_style_box(Style.box(Color(Style.NUIT, 0.14), 6, 0, 0), bar)
	draw_style_box(Style.box(Style.LAVANDE, 6, 0, 0), Rect2(bar.position, Vector2(maxf(12.0, bar.size.x * clampf(concert.t / float(concert.song.long), 0.0, 1.0)), 12.0)))
	# les trois couloirs, au milieu : les flèches montent vers la ligne
	var w := 104.0
	var top := m.y + 190.0
	var tall := minf(size.y - top - 60.0, 400.0)
	var x0 := size.x * 0.5 - w * 1.5
	draw_style_box(Style.box(Color(0.10, 0.07, 0.25, 0.46), 28, 0, 0), Rect2(x0 - 14.0, top - 62.0, w * 3.0 + 28.0, tall + 90.0))
	for k in 3:
		var p := Vector2(x0 + w * (k + 0.5), top)
		var r: float = 40.0 + 7.0 * float(_flash[k])
		draw_circle(p, r, Color(TEINTE[k], 0.25 + 0.5 * _flash[k]), true, -1.0, true)
		draw_arc(p, r, 0, TAU, 40, Color(1, 1, 1, 0.85), 4.0, true)
		draw_texture_rect(Style.icon(PAS[k]), Rect2(p - Vector2(24, 24), Vector2(48, 48)), false, Color(1, 1, 1, 0.7))
	for n: Array in concert.notes:
		var wait_ := float(n[0]) - (concert.t - concert.lag())
		if wait_ > MONTE:
			break
		if int(n[2]) != 0 or wait_ < -0.25:
			continue
		var k := int(n[1])
		var p := Vector2(x0 + w * (k + 0.5), top + tall * wait_ / MONTE)
		var a := clampf((MONTE - wait_) * 4.0, 0.0, 1.0)
		draw_circle(p + Vector2(0, 4), 35.0, Color(0.1, 0.07, 0.25, 0.35 * a), true, -1.0, true)
		draw_circle(p, 35.0, Color(TEINTE[k], a), true, -1.0, true)
		draw_texture_rect(Style.icon(PAS[k]), Rect2(p - Vector2(23, 23), Vector2(46, 46)), false, Color(1, 1, 1, a))
	if not _pop.is_empty() and _pop[2] < 0.6:
		_text(Style.F_TITRE, _pop[0], Vector2(size.x * 0.5, top - 74.0 - _pop[2] * 20.0), 32, Color(_pop[1], clampf((0.6 - _pop[2]) * 4.0, 0.0, 1.0)))
	if combo >= 4:
		_text(Style.F_TITRE, "%d de suite" % combo + ("  ×%d" % _times() if _times() > 1 else ""), Vector2(size.x * 0.5, top + tall + 50.0), 26, Color("#ffe08a"))
	_board("", 6)


func _tags() -> void:
	_names()
