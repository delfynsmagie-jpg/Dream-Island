class_name ConcoursPeche
extends JeuChacun
## Le concours de pêche : cinq minutes au bout du quai, le plus gros poisson gagne. On pêche pour de vrai, avec la même ligne qu'ailleurs, et l'on
## garde tout ce que l'on prend. Les habitants ont leur chance aussi : leurs prises sont tirées des mêmes eaux que les nôtres.

const DUREE := 300.0
const FIN := 14.0                    ## pour finir de remonter une prise quand la cloche sonne
const QUAI := 45.15                  ## tout au bord, face à la mer
const OUEST := -31.0                 ## où commence la rangée de pêcheurs, passé les parasols
const PAS := 1.5
## facile, normal, difficile : secondes entre deux prises d'un habitant ; jusqu'où montent leurs prises, dans l'ordre des tailles (1 : le record)
const RANGS := [
	{"eux": [36.0, 64.0], "haut": 0.82},
	{"eux": [30.0, 54.0], "haut": 0.92},
	{"eux": [24.0, 46.0], "haut": 0.97},
]

var best := {}                       ## clé -> [poisson, centimètres]
var catches := 0
var stop := false                    ## la cloche a sonné : on ne lance plus

var _all := []                       ## un tirage de la mer d'aujourd'hui, du plus petit au plus gros : [centimètres, poisson]
var _ready_ := {}                    ## qui a rangé sa ligne
var _scale: Node3D
var _lead := ""
var _own := []                       ## ma plus grosse prise, telle que je l'ai sortie : [poisson, centimètres]
var _again := 0.0


func _prepare(d: Dictionary) -> void:
	full = 6 if crew.size() <= 6 else 12
	limit = DUREE
	acts = ["eau_peche"]
	word_y = 176.0
	_fill(d, _spot, Vector2(0, 1))
	var g := RandomNumberGenerator.new()
	g.seed = int(d.get("graine", 0))
	_all = sea(g)
	for c in pals:
		c.rig.hold_tool("canne")
		c.job.next = randf_range(12.0, float(RANGS[rank].eux[1]))
	_scale = Node3D.new()
	main.world.add_child(_scale)
	var at := Vector2(OUEST + PAS * 5.5, 41.9)
	_scale.position = Vector3(at.x, main.walk.height(at.x, at.y), at.y)
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("ville_jeux", "balance")
	m.material_override = Modeles.objet({"lueur_jour": 0.4})
	m.layers = 1 | 4
	_scale.add_child(m)
	marks.append(_scale)
	main.fishing.lent = true
	main.fishing.landed.connect(_landed)


static func sea(g: RandomNumberGenerator) -> Array:
	## Deux cents poissons comme il en passe en ce moment devant le quai, rangés par taille.
	var l := Peche.pool("mer", Saison.of(), Clock.hour, Saison.weather())
	var out := []
	if l.is_empty():
		return out
	for k in 200:
		var id := Peche.pick(g, l)
		out.append([Peche.size_of(g, id), id])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


func _spot(k: int) -> Vector2:
	return Vector2(OUEST + PAS * k, QUAI)


func my_start() -> Array:
	return [_spot(maxi(0, crew.find(recess.me()))), Vector2(0, 1)]


func covers(p: Vector2) -> bool:
	return p.y > 42.6 and p.x > OUEST - 2.0 and p.x < OUEST + PAS * 12.0


func paused() -> bool:
	## La ligne à l'eau, le temps du concours passe. Seul, une fenêtre ouverte arrête tout.
	return alone() and main.mode != Main.Mode.JEU and main.fishing.step == Peche.Etape.RIEN


func veiled() -> bool:
	return paused()


func go() -> void:
	super()
	say("Cinq minutes : le plus gros gagne !", 2.6, Color("#cfeaff"))
	main.refresh_action()


func _exit_tree() -> void:
	main.fishing.lent = false
	if main.fishing.landed.is_connected(_landed):
		main.fishing.landed.disconnect(_landed)
	super()


# --- pendant le concours ---------------------------------------------------------------------------------------------------------------------------

func _turn(delta: float) -> void:
	if t >= DUREE and not stop:
		_bell()
	if stop:
		if main.fishing.step == Peche.Etape.RIEN or t > DUREE + FIN:
			if main.fishing.step != Peche.Etape.RIEN:
				main.fishing.let_go()
			_put_away()
	if boss:
		for c in pals:
			_think(c, delta)
		_spread(delta, 1.0)
		if stop and (t > DUREE + FIN + 1.0 or crew.all(func(id: int) -> bool: return _ready_.has(str(id)))):
			if not alone():
				recess.tell({"e": "fini", "p": points, "b": best})
			over()
	else:
		_drift(delta)
		# ma plus grosse prise n'est toujours pas au tableau (celui qui menait est parti à cet instant) : je la montre à nouveau
		_again -= delta
		if _again <= 0.0 and not _own.is_empty() and roundi(float(_own[1]) * 10.0) > int(points.get(my_key(), 0)):
			_again = 3.0
			recess.tell({"e": "poisson", "i": _own[0], "cm": _own[1]})


func lead() -> void:
	super()
	if not _own.is_empty() and roundi(float(_own[1]) * 10.0) > int(points.get(my_key(), 0)):
		_weigh(my_key(), _own[0], _own[1])


func _bell() -> void:
	## La cloche : plus de lancer. Qui remonte une prise a le temps de la finir.
	stop = true
	main.inter.only = ["rien"]
	main.refresh_action()
	Son.play("cloches", -4.0)
	Settings.vibrate(40)
	if main.fishing.step in [Peche.Etape.ATTENTE, Peche.Etape.TOUCHE, Peche.Etape.LANCE]:
		main.fishing.cancel()
	say("La cloche ! On range les cannes" if main.fishing.step != Peche.Etape.REMONTE else "La cloche ! Finis de remonter celui-là", 2.6, SOLEIL)


func _put_away() -> void:
	if _ready_.has(my_key()):
		return
	_ready_[my_key()] = true
	if not boss:
		recess.tell({"e": "pret"})


func _landed(id: String, cm: float) -> void:
	## Ma prise passe sur la balance.
	if not running:
		return
	catches += 1
	if _own.is_empty() or cm > float(_own[1]):
		_own = [id, cm]
		_again = 3.0
	if boss:
		_weigh(my_key(), id, cm)
	else:
		recess.tell({"e": "poisson", "i": id, "cm": cm})


func _weigh(key: String, id: String, cm: float) -> void:
	var n := roundi(cm * 10.0)
	var more := n > int(points.get(key, 0))
	if more:
		best[key] = [id, cm]
		points[key] = n
		_fresh[key] = _clock
	_shown(key, id, cm, more)
	if not alone():
		recess.tell({"e": "prise", "q": key, "i": id, "cm": cm})


func _shown(key: String, id: String, cm: float, more: bool) -> void:
	## Tout le monde voit ce qui sort de l'eau.
	var c := bot(key)
	if c:
		c.mood("rieur" if more else "content", 2.4)
		c.rig.play_action("show" if more else "happy")
		c.say("%s cm !" % Peche._cm(cm), 2.6)
	var first: String = ranking()[0]
	if more and first == key and first != _lead:
		_lead = first
		if key == my_key():
			say("Tu prends la tête !", 2.2, SOLEIL)
		else:
			say("%s prend la tête : %s, %s cm" % [name_key(key), Db.items[id].nom, Peche._cm(cm)], 2.4, Color("#cfeaff"))
		Son.play("succes" if key == my_key() else "tic", -6.0)
		main.fx.burst("etoile", _scale.position + Vector3(0, 2.6, 0), 12)
	elif key == my_key():
		say("Ton plus gros !" if more else "Tu en as pris un plus gros", 1.8, SOLEIL if more else Color.WHITE)


func _think(c: Copain, delta: float) -> void:
	## Un habitant : il attend, il remonte, il montre.
	c.step(delta)
	if c.arrived() and not c.rig.in_action():
		c.rig.play_loop("fish", 0.25)
	if stop or _all.is_empty():
		return
	c.job.next = float(c.job.next) - delta
	if float(c.job.next) <= 0.0:
		c.job.next = randf_range(float(RANGS[rank].eux[0]), float(RANGS[rank].eux[1]))
		var f: Array = _all[randi() % maxi(1, int(_all.size() * float(RANGS[rank].haut)))]
		_weigh("b%d" % int(c.job.k), f[1], f[0])


func _drift(delta: float) -> void:
	super(delta)
	for c in pals:
		if c.speed < 0.2 and not c.rig.in_action():
			c.rig.play_loop("fish", 0.25)


# --- à plusieurs ----------------------------------------------------------------------------------------------------------------------------------

static func plausible(id: String, cm: float) -> bool:
	## Un vrai poisson de mer, d'une vraie taille.
	if not Db.items.has(id) or Db.items[id].type != "poisson" or not "mer" in Db.items[id].eaux:
		return false
	var s: Array = Db.items[id].taille_cm
	return cm >= float(s[0]) - 0.1 and cm <= float(s[1]) + 0.1


func hears(from: int, d: Dictionary) -> void:
	var id := Protocole.text(d.get("i"), 32)
	var cm := Protocole.real(d.get("cm"), 0.0, 900.0)
	match Protocole.text(d.get("e"), 12):
		"suite":
			if not boss:
				_follow_boss(d)
		"poisson":
			if boss and running and plausible(id, cm):
				_weigh(str(from), id, cm)
		"prise":
			var key := Protocole.text(d.get("q"), 12)
			if not boss and running and key in keys() and plausible(id, cm):
				var more := roundi(cm * 10.0) > int(points.get(key, 0))
				if more:
					best[key] = [id, cm]
					points[key] = roundi(cm * 10.0)
					_fresh[key] = _clock
				_shown(key, id, cm, more)
		"pret":
			if boss:
				_ready_[str(from)] = true
		"fini":
			if not boss and running:
				hear_points(d.get("p"))
				over()


# --- le résultat -------------------------------------------------------------------------------------------------------------------------------------

func _show_points(key: String) -> String:
	var n := int(points.get(key, 0))
	return "%s cm" % Peche._cm(n / 10.0) if n > 0 else "…"


func podium(_unit := "") -> Array:
	var out := []
	var l := ranking().filter(func(key: String) -> bool: return best.has(key))
	for k in mini(3, l.size()):
		var b: Array = best[l[k]]
		out.append([["coupe", "medaille", "medaille"][k], "%d. %s : %s, %s cm" % [rank_of(l[k]), name_key(l[k]), Db.items[b[0]].nom, Peche._cm(b[1])]])
	return out


func result() -> Dictionary:
	var k := rank_of(my_key())
	var n := keys().size()
	var has := best.has(my_key())
	var s := 0 if not has else 3 if k == 1 else 2 if k <= maxi(2, ceili(n / 3.0)) else 1
	var l := podium()
	l.append(["poisson", "%d prise%s en cinq minutes, toutes dans ton sac" % [catches, "s" if catches > 1 else ""]])
	return {"etoiles": s, "part": 0.0, "mot": "", "gros": "Ton plus gros : %s cm" % Peche._cm(best[my_key()][1]) if has else "Rien au bout de la ligne", "lignes": l, "gagne": k == 1 and has}


# --- affichage -----------------------------------------------------------------------------------------------------------------------------------------

func _paint() -> void:
	var w := minf(560.0, size.x * 0.40)
	var c := _plate(w)
	var left_ := maxf(0.0, DUREE - t)
	var hurry := left_ < 20.0
	var at := Vector2(c.x - w * 0.5 + 58, c.y)
	draw_arc(at, 32, 0, TAU, 48, Color(Style.NUIT, 0.10), 8.0, true)
	if left_ > 0.0:
		draw_arc(at, 32, -PI * 0.5, -PI * 0.5 + TAU * left_ / DUREE, 48, Style.CORAIL if hurry else Style.CIEL, 8.0, true)
	draw_texture_rect(Style.icon("chrono"), Rect2(at - Vector2(17, 17), Vector2(34, 34)), false, Style.CORAIL if hurry else Style.NUIT)
	@warning_ignore("integer_division")
	draw_string(Style.F_TITRE, at + Vector2(46, 12), "%d:%02d" % [ceili(left_) / 60, ceili(left_) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Style.CORAIL if hurry else Style.NUIT)
	var mine: Array = best.get(my_key(), [])
	var x := c.x - 10.0
	if mine.is_empty():
		_text_in(Style.F_FORT, "Rien encore", Vector2(x + 128.0, c.y), Style.ts(26), Style.NUIT_DOUX)
	else:
		draw_texture_rect(Db.icon(mine[0]), Rect2(x - 4, c.y - 34, 68, 68), false)
		draw_string(Style.F_TITRE, Vector2(x + 74, c.y + 12), "%s cm" % Peche._cm(mine[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Style.NUIT)
		var k := rank_of(my_key())
		draw_texture_rect(Style.icon("coupe" if k == 1 else "medaille"), Rect2(c.x + w * 0.5 - 62, c.y - 20, 40, 40), false, Color("#ffc53d") if k == 1 else Color("#9fb0cc") if k == 2 else Color("#d79a63") if k == 3 else Color(Style.NUIT, 0.16))
	_board()
