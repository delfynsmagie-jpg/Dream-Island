class_name BallonOr
extends Systeme
## Le ballon d'or : il se gagne avec cinquante matchs, et il tient dans la poche. Sur son île, on le fait apparaître, on court dedans, on tire
## dedans ; il roule dans les pentes, rebondit contre les murs et les arbres, et marque dans les buts que l'on a posés. À côté de lui, un bouton
## le remet dans la poche. S'il tombe à l'eau ou part trop loin, il revient tout seul : on ne peut pas le perdre.
## À plusieurs, chacun voit le ballon des autres, le pousse et tire dedans. Son propriétaire le fait rouler ; les autres le font rouler aussi,
## pour que rien n'attende le réseau, et se recalent sur lui.

const ID := "ballon_or"
const MATCHS := 50
const TIR := 9.6
const ELAN := 0.45                   ## ce que la course ajoute au tir
const LOIN := 36.0                   ## au-delà, il rentre dans la poche
const MOUILLE := 2.2                 ## secondes dans l'eau avant de revenir

var mine: Balle
var others := {}                     ## numéro d'un ami -> son ballon
var _i: Interactable
var _say := 0.0
var _rest := 0.0
var _far := 0.0
var _cool := 0.0
var _push_t := 0.0
var _mute := {}                      ## ballon -> je viens d'y toucher : je crois mes yeux plutôt que le réseau
var _kick_by := {}                   ## habitant -> quand il pourra renvoyer le ballon


# --- règles (sans affichage) ---------------------------------------------------------------------------------------------------------

static func owned() -> bool:
	return Jeu.has_tool(ID)


static func won() -> int:
	## Matchs gagnés au stade, depuis le début.
	return int(Defis.mine().stade.gagnes)


static func give() -> bool:
	## Vrai si l'on vient de le mériter.
	if owned() or won() < MATCHS:
		return false
	Jeu.state.outils.append(ID)
	Jeu.stat("ballons_or")
	return true


static func line() -> Array:
	## Où l'on en est, pour la fin d'un match.
	return ["foot", "Ballon d'or : %d match%s gagné%s sur %d" % [won(), "s" if won() > 1 else "", "s" if won() > 1 else "", MATCHS]]


func announce() -> void:
	main.news.push("Le Ballon d'or est à toi !", Db.icon(ID), [[Style.icon("foot"), "Cinquante matchs gagnés"], [Style.icon("sac_dos"), "Sur ton île : Mes affaires, Outils, « Faire apparaître »"]], Color("#ffc93c"), 6.0)
	Son.play("succes", -3.0)


func why_not() -> String:
	if main.inside:
		return "Le ballon se sort dehors"
	if Jeu.in_town() or Nuages.here():
		return "Le ballon d'or se sort sur une île"
	if main.player.swimming or main.player.floats():
		return "Pas dans l'eau : reviens sur la terre ferme"
	return ""


# --- le sortir, le ranger --------------------------------------------------------------------------------------------------------------

func take_out() -> bool:
	var no := why_not()
	if no != "":
		Son.play("refus", -8.0)
		main.hud.toast(no, Db.icon(ID))
		return false
	main.wheels.step_off()
	if main.player.sitting:
		main._stand_up()
	var p := main.player.pos2() + main.player.dir * 1.0
	if main.walk.blocked(p, Balle.R):
		p = main.player.pos2() + Vector2(0.5, 0)
	_drop_mine()
	mine = Balle.new(main)
	main.world.add_child(mine)
	mine.put(p, 1.5)
	mine.v = Vector3(main.player.dir.x * 0.3, 1.2, main.player.dir.y * 0.3)
	_i = main.inter.add(Interactable.make(ID, mine.global_position, 1.45, "Tirer", "foot", {"ballon": 0}, 3), true)
	_i.extra = [["lob", "En cloche", "monter"], ["poche", "Ramasser", "sac_dos"]]
	Son.play("magie", -6.0, 1.2)
	main.fx.burst("etoile", mine.global_position, 12)
	_tell(true)
	return true


func pocket(quiet := false) -> void:
	## Dans la poche.
	if mine == null:
		return
	if not quiet:
		main.fx.burst("etoile", mine.global_position, 9)
		Son.play("ranger", -4.0)
		main.player.avatar.play_action("pickup")
	_drop_mine()
	main.share.live_say({"m": "ballon", "e": "non"})
	main.refresh_action()


func _drop_mine() -> void:
	if _i:
		main.inter.remove(_i)
		_i = null
	if is_instance_valid(mine):
		mine.queue_free()
	mine = null
	_far = 0.0


func clear() -> void:
	_drop_mine()
	for b: Balle in others.values():
		_forget(b)
	others.clear()


func _forget(b: Balle) -> void:
	if is_instance_valid(b):
		if b.act:
			main.inter.remove(b.act)
		b.queue_free()


func world_ready() -> void:
	if not Jeu.away() and not Jeu.state.get("vitrine", false) and Jeu.state.started and give():
		announce()                       # une partie qui avait déjà ses cinquante victoires


# --- le bouton -----------------------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	if i.kind != ID:
		return false
	shoot(_of(i), false)
	return true


func second(i: Interactable, kind: String) -> bool:
	if i.kind != ID:
		return false
	match kind:
		"lob":
			shoot(_of(i), true)
		"poche":
			pocket()
		_:
			return false
	return true


func _of(i: Interactable) -> Balle:
	var who := int(i.data.ballon)
	return mine if who == 0 else others.get(who)


func shoot(b: Balle, high: bool) -> void:
	if not is_instance_valid(b) or _cool > 0.0:
		return
	_cool = 0.35
	var pl := main.player
	var way := pl.stick.normalized() if pl.stick.length() > 0.3 else (b.at2() - pl.pos2()).normalized()
	if way == Vector2.ZERO:
		way = pl.dir
	pl.dir = way
	pl.avatar.play_action("tir", 0.06, 1.35)
	b.kick(way, (TIR if not high else TIR * 0.58) + pl.speed * ELAN, 3.0 if not high else 7.6)
	Son.play("frappe", -4.0, randf_range(0.98, 1.12))
	main.fx.burst("etincelle", b.global_position, 8)
	Settings.vibrate(20)
	_mute[b] = 0.35
	Jeu.stat("tirs_or")
	if b == mine:
		_tell(true)
	else:
		_touch(b, true)


# --- le temps qui passe -----------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if main == null or mine == null and others.is_empty():
		return
	delta = minf(delta, 0.1)
	_cool = maxf(0.0, _cool - delta)
	_push_t = maxf(0.0, _push_t - delta)
	for k: Variant in _mute.keys():
		_mute[k] = float(_mute[k]) - delta
		if not is_instance_valid(k) or float(_mute[k]) <= 0.0:
			_mute.erase(k)
	if mine and (main.inside or Jeu.in_town() or main.player.floats() or main.chantier.active):
		pocket(true)
	for who: int in others.keys():
		if not main.share.pals().has(who) or main.inside:
			_forget(others[who])
			others.erase(who)
	if mine:
		_roll_mine(delta)
	for b: Balle in others.values():
		_contact(b, delta)
		b.advance(delta)
		b.act.pos = b.global_position


func _roll_mine(delta: float) -> void:
	_contact(mine, delta)
	_friends_push()
	_villagers()
	mine.advance(delta)
	_i.pos = mine.global_position
	if mine.goal:
		mine.goal = false
		_scored(mine)
	var d := mine.at2().distance_to(main.player.pos2())
	if mine.wet > MOUILLE:
		_come_back()
	_far = _far + delta if d > LOIN else 0.0
	if _far > 1.2:
		pocket(true)
		main.hud.toast("Ton ballon d'or est revenu dans ta poche", Db.icon(ID))
		return
	_say -= delta
	_rest -= delta
	if _say <= 0.0 and mine.v.length() > 0.25 or _rest <= 0.0:
		_tell()


func _come_back() -> void:
	## Il a flotté assez longtemps : d'un bond, il revient aux pieds de son joueur.
	main.fx.burst("eau", mine.global_position, 14)
	Son.play("plouf", -8.0, 1.3)
	var p := main.player.pos2() + main.player.dir * 1.1
	if main.walk.blocked(p, Balle.R):
		p = Vector2(main.walk.nearest_free(main.player.pos2()))
	mine.put(p, 2.0)
	main.fx.burst("etoile", mine.global_position, 10)
	_tell(true)


func _contact(b: Balle, _delta: float) -> void:
	## Je cours dedans : il part devant moi.
	var pl := main.player
	if pl.sitting or pl.swimming or pl.aloft or b.base() > pl.global_position.y + 0.85 or b.base() < pl.global_position.y - 0.6:
		return
	var d := b.at2() - pl.pos2()
	var l := d.length()
	if l > Balle.R + 0.26 or l < 0.001:
		return
	var way := (d / l).lerp(pl.dir, 0.45).normalized() if pl.speed > 0.4 else d / l
	b.push(pl.pos2(), way, pl.speed, 0.26)
	_mute[b] = 0.25
	if b != mine and _push_t <= 0.0:
		_push_t = 0.12
		_touch(b, false)


func _friends_push() -> void:
	## Un ami marche dans mon ballon : chez moi aussi, il part.
	for f: Dictionary in main.share.pals().values():
		var a := f.get("noeud") as Ami
		if a == null or not a.visible or a.lieu != "":
			continue
		var d := mine.at2() - a.pos2()
		if d.length() < Balle.R + 0.24 and d.length() > 0.001 and absf(a.global_position.y - mine.base()) < 0.8 and not _mute.has(mine):
			mine.push(a.pos2(), d.normalized(), a.speed, 0.24)


func _villagers() -> void:
	## Un habitant qui a le ballon dans les pieds nous le renvoie.
	var now := Clock.live()
	for who: String in main.folk.all:
		var v: Villager = main.folk.all[who]
		if not v.visible or v.rig == null or v.rig.in_action() or now < float(_kick_by.get(who, 0.0)):
			continue
		var d := mine.at2() - v.pos2()
		if d.length() > 0.75 or absf(v.global_position.y - mine.base()) > 0.6:
			continue
		var to := main.player.pos2() - mine.at2()
		if to.length() < 1.2 or to.length() > 16.0 or mine.v.length() > 6.0:
			continue
		_kick_by[who] = now + 4.0
		v.rig.play_action("tir", 0.08, 1.2)
		mine.kick(to.normalized().rotated(randf_range(-0.16, 0.16)), clampf(to.length() * 1.05, 3.0, 9.0), 3.2)
		Son.play("frappe", -9.0, 1.1)
		_tell(true)


func _scored(b: Balle) -> void:
	main.hud.toast("BUT !", Style.icon("foot"), Color("#ffc93c"))
	Son.play("bravo", -5.0)
	for k: String in ["confettis", "etoile"]:
		main.fx.burst(k, b.global_position + Vector3(0, 0.6, 0), 16)
	main.player.avatar.play_action("hourra")
	main.player.avatar.set_expression("rieur", 2.0)
	if b == mine:
		Jeu.stat("buts_or")
		main.share.live_say({"m": "ballon", "e": "but"})


# --- à plusieurs -------------------------------------------------------------------------------------------------------------------------------

static func _pack(b: Balle) -> Dictionary:
	return {"p": [snappedf(b.p.x, 0.01), snappedf(b.p.y, 0.01), snappedf(b.p.z, 0.01)], "v": [snappedf(b.v.x, 0.01), snappedf(b.v.y, 0.01), snappedf(b.v.z, 0.01)]}


func _tell(now := false) -> void:
	_say = 0.11
	_rest = 1.6
	if main.share.together() or main.share.trip.on or now and not main.share.pals().is_empty():
		main.share.live_say({"m": "ballon", "e": "la"}.merged(_pack(mine)))


func _touch(b: Balle, shot: bool) -> void:
	## J'ai touché le ballon d'un ami : je lui dis ce que j'ai vu.
	main.share.live_say({"m": "ballon", "e": "pied", "a": b.owner_id, "f": shot}.merged(_pack(b)))


func hears(from: int, d: Dictionary) -> void:
	## Rien n'est cru sur parole : les nombres sont bornés, et l'on ne touche que le ballon que l'on a dans les pieds.
	if main.inside or not main.share.pals().has(from) or Jeu.in_town():
		return
	match Protocole.text(d.get("e"), 4):
		"la":
			var s := _state(d)
			if s.is_empty():
				return
			if not others.has(from):
				var n := Balle.new(main)
				n.owner_id = from
				main.world.add_child(n)
				n.p = s[0]
				n.act = main.inter.add(Interactable.make(ID, s[0], 1.45, "Tirer", "foot", {"ballon": from}, 3), true)
				n.act.extra = [["lob", "En cloche", "monter"]]
				others[from] = n
			var b: Balle = others[from]
			if _mute.has(b):
				return
			b.v = s[1]
			b.p = s[0] if b.p.distance_to(s[0]) > 2.6 else b.p.lerp(s[0] + s[1] * 0.05, 0.40)
		"non":
			if others.has(from):
				_forget(others[from])
				others.erase(from)
		"pied":
			var s := _state(d)
			var a := (main.share.pals()[from] as Dictionary).get("noeud") as Ami
			if mine == null or s.is_empty() or a == null or Protocole.num(d.get("a"), 0, 1 << 30) != main.share.me or _mute.has(mine):
				return
			if a.pos2().distance_to(Vector2(s[0].x, s[0].z)) > 3.2 or mine.p.distance_to(s[0]) > 4.0:
				return
			mine.p = mine.p.lerp(s[0], 0.7)
			mine.v = s[1]
			if Protocole.yes(d.get("f")):
				a.avatar.play_action("tir", 0.06, 1.35)
				Son.play("frappe", -8.0)
			_tell(true)
		"but":
			if others.has(from):
				_scored(others[from])


static func _state(d: Dictionary) -> Array:
	var p := Protocole.list(d.get("p"), 3)
	var v := Protocole.list(d.get("v"), 3)
	if p.size() != 3 or v.size() != 3:
		return []
	return [Vector3(Protocole.real(p[0], -240, 240), Protocole.real(p[1], -6, 40), Protocole.real(p[2], -240, 240)), Vector3(Protocole.real(v[0], -16, 16), Protocole.real(v[1], -12, 12), Protocole.real(v[2], -16, 16))]


# --- le ballon lui-même --------------------------------------------------------------------------------------------------------------------------

class Balle:
	extends Node3D
	## Il roule sur l'herbe, descend les pentes, tombe des falaises, rebondit contre ce qui dépasse, et flotte.

	const R := 0.27
	const PESE := 13.0
	const VMAX := 15.0
	const MARCHE := 0.34             ## plus haut que cela, c'est un mur

	var p := Vector3.ZERO            ## son milieu
	var v := Vector3.ZERO
	var wet := 0.0                   ## depuis combien de temps il flotte
	var goal := false
	var owner_id := 0
	var act: Interactable
	var ball: MeshInstance3D
	var main: Main
	var _bang := 0.0
	var _spark := 0.0
	var _in := false                 ## déjà dans ce but-là

	func _init(m: Main) -> void:
		main = m
		ball = MeshInstance3D.new()
		ball.mesh = Modeles.mesh("ballon_or", "ballon_or")
		ball.material_override = Modeles.objet({"brillance": 1.5})
		ball.layers = 1 | 4
		add_child(ball)

	func at2() -> Vector2:
		return Vector2(p.x, p.z)

	func base() -> float:
		return p.y - R

	func put(at: Vector2, up := 0.0) -> void:
		p = Vector3(at.x, _ground(at.x, at.y) + R + up, at.y)
		v = Vector3.ZERO
		wet = 0.0
		position = p

	func kick(way: Vector2, force: float, up: float) -> void:
		v = Vector3(way.x * force, maxf(v.y, 0.0) * 0.3 + up, way.y * force)
		p.y += 0.02

	func push(from: Vector2, n: Vector2, speed: float, r: float) -> void:
		var d := R + r - at2().distance_to(from)
		p.x += n.x * maxf(d, 0.0)
		p.z += n.y * maxf(d, 0.0)
		var k := v.x * n.x + v.z * n.y
		var want := speed * 1.06 + 0.9
		if k < want:
			v.x += n.x * (want - k)
			v.z += n.y * (want - k)

	func _ground(x: float, z: float) -> float:
		return main.walk.height(x, z)

	func advance(delta: float) -> void:
		_bang = maxf(0.0, _bang - delta)
		var n := maxi(1, ceili(delta / 0.014))
		for k in n:
			_step(delta / n)
		position = p
		var flat := Vector2(v.x, v.z)
		if flat.length() > 0.02:
			ball.global_rotate(Vector3(flat.y, 0, -flat.x).normalized(), flat.length() / R * delta)
		if flat.length() > 7.0:
			_spark -= delta
			if _spark <= 0.0:
				_spark = 0.07
				main.fx.burst("etincelle", p, 2)

	func _step(dt: float) -> void:
		v.y -= PESE * dt
		var flat := Vector2(v.x, v.z)
		if flat.length() > VMAX:
			flat = flat.normalized() * VMAX
			v.x = flat.x
			v.z = flat.y
		var q := at2() + flat * dt
		# ce qui dépasse du sol : meubles, arbres, murs, clôtures
		var away := main.walk.push_out(q, R)
		if away.distance_squared_to(q) > 0.000001 and base() < _ground(q.x, q.y) + 1.7:
			_bounce((away - q).normalized(), 0.62)
			q = away
		# le relief : une marche trop haute est un mur, une petite se monte
		var g := _ground(q.x, q.y)
		if g > base() + MARCHE:
			var e := 0.25
			var up := Vector2(_ground(q.x - e, q.y) - _ground(q.x + e, q.y), _ground(q.x, q.y - e) - _ground(q.x, q.y + e))
			_bounce(up.normalized() if up.length() > 0.001 else -flat.normalized(), 0.55)
			q = at2()
			g = _ground(q.x, q.y)
		p.x = q.x
		p.z = q.y
		p.y += v.y * dt
		# l'eau porte
		var deep := main.walk.depth(q.x, q.y)
		var w := main.walk.water_y(q.x, q.y)
		if deep > 0.14 and main.walk.floor_at(q.x, q.y) < w and p.y < w + R * 0.5:
			if wet == 0.0 and v.y < -1.0:
				main.fx.burst("eau", Vector3(p.x, w, p.z), 10)
				Son.play("plouf", -10.0, 1.35)
			wet += dt
			p.y = lerpf(p.y, w + R * 0.25, 1.0 - exp(-dt * 9.0))
			v.y *= exp(-dt * 8.0)
			v.x *= exp(-dt * 1.7)
			v.z *= exp(-dt * 1.7)
			return
		wet = 0.0
		if base() < g:
			p.y = g + R
			if v.y < -1.5:
				_thud(-v.y)
				v.y = -v.y * 0.58
				v.x *= 0.90
				v.z *= 0.90
			else:
				v.y = 0.0
			# il roule : il descend les pentes, et chaque sol le freine à sa façon
			var e := 0.22
			v.x += clampf(_ground(q.x - e, q.y) - _ground(q.x + e, q.y), -0.4, 0.4) / (2.0 * e) * 4.6 * dt
			v.z += clampf(_ground(q.x, q.y - e) - _ground(q.x, q.y + e), -0.4, 0.4) / (2.0 * e) * 4.6 * dt
			var brake: float = {"sable": 2.1, "herbe": 0.85, "bois": 0.55, "pierre": 0.5, "terre": 0.6}.get(main.walk.surface(q.x, q.y), 0.8)
			v.x *= exp(-dt * brake)
			v.z *= exp(-dt * brake)
			if Vector2(v.x, v.z).length() < 0.12:
				v.x = 0.0
				v.z = 0.0
		_nets()

	func _bounce(n: Vector2, k: float) -> void:
		var s := v.x * n.x + v.z * n.y
		if s < 0.0:
			v.x -= (1.0 + k) * s * n.x
			v.z -= (1.0 + k) * s * n.y
			_thud(-s)

	func _thud(force: float) -> void:
		if force > 2.0 and _bang <= 0.0:
			_bang = 0.13
			var near := clampf(1.0 - position.distance_to(main.player.global_position) / 24.0, 0.0, 1.0)
			if near > 0.0:
				Son.play("rebond", lerpf(-26.0, -6.0, near) + minf(force, 6.0) * 0.5, randf_range(0.95, 1.1))

	func _nets() -> void:
		## Les buts posés sur l'île : entrer par l'ouverture, c'est marquer.
		var inside := false
		for id: String in main.outside.store:
			var o: Dictionary = main.outside.store[id]
			if o.i != "but_ile" or absf(float(o.x) - p.x) > 2.0 or absf(float(o.z) - p.z) > 2.0:
				continue
			var l := (at2() - Vector2(o.x, o.z)).rotated(deg_to_rad(o.r))
			if absf(l.x) < 1.25 and l.y < 0.20 and l.y > -0.40 and p.y < main.walk.height(o.x, o.z) + 1.40:
				inside = true
				if not _in and v.length() > 0.8:
					goal = true
				v.x *= 0.90                  # le filet l'arrête
				v.z *= 0.90
		_in = inside
