class_name Ronde
extends RefCounted
## Une promenade que tous les téléphones calculent pareil, sans rien s'envoyer : elle ne dépend que d'une graine, d'un départ et de
## l'heure partagée (Clock.live). La bête se repose, choisit un endroit, y va, se repose…
## « pick » : (hasard, d'où elle part) -> où elle va, ou Vector2.INF pour rester là. Il ne doit regarder que l'île, jamais le joueur.

const PAS := 240                     ## au plus autant d'étapes écrites d'un coup : au-delà, on finit à l'image suivante

var born := 0.0
var leg := 0                         ## combien de fois elle est repartie : change au moment où elle se remet en route

var _rng := RandomNumberGenerator.new()
var _pick: Callable
var _speed := Vector2.ONE
var _rest := Vector2.ONE
var _t := 0.0                        ## jusqu'où la promenade est écrite, en secondes depuis son début
var _legs: Array = []                ## [quand elle part, quand elle arrive, d'où, où]
var _from := Vector2.ZERO
var _dir := Vector2.DOWN


func _init(seed_: int, when: float, from: Vector2, pick: Callable, speed: Vector2, rest: Vector2) -> void:
	_rng.seed = seed_
	born = when
	_from = from
	_pick = pick
	_speed = speed
	_rest = rest
	_dir = Vector2.from_angle(_rng.randf() * TAU)


func at(now: float) -> Array:
	## À cet instant : [où elle est, vers où elle regarde, avance-t-elle ?].
	var t := maxf(0.0, now - born)
	var guard := 0
	while _t <= t and guard < PAS:
		guard += 1
		_t += _rng.randf_range(_rest.x, _rest.y)
		var v := _rng.randf_range(_speed.x, _speed.y)
		var q: Vector2 = _pick.call(_rng, _from)
		if q == Vector2.INF or q.distance_to(_from) < 0.05:
			continue
		var d := _from.distance_to(q) / maxf(v, 0.01)
		_legs.append([_t, _t + d, _from, q])
		_t += d
		_from = q
	while _legs.size() > 1 and float(_legs[1][0]) <= t:
		_legs.pop_front()
		leg += 1
	if _legs.is_empty():
		return [_from, _dir, false]
	var l: Array = _legs[0]
	if t < float(l[0]):
		return [l[2], _dir, false]
	_dir = ((l[3] as Vector2) - (l[2] as Vector2)).normalized()
	if t >= float(l[1]):
		return [l[3], _dir, false]
	return [(l[2] as Vector2).lerp(l[3], (t - float(l[0])) / (float(l[1]) - float(l[0]))), _dir, true]
