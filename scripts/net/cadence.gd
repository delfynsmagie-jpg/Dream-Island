class_name Cadence
extends RefCounted
## Par internet, les états d'un joueur arrivent par à-coups. Chacun porte l'heure de son départ : on en déduit de combien il est
## en retard sur les plus rapides, et on le range à sa vraie place dans le temps. Les deux horloges n'ont pas à être d'accord.

const LOST := 1.5                    ## au-delà, ce n'est plus un à-coup : on repart de maintenant

var _last := -1
var _sent := 0.0                     ## temps écoulé chez l'autre depuis son premier état
var _trip := 0.0                     ## plus court trajet vu récemment, écart entre les deux horloges compris


static func stamp() -> int:
	return Time.get_ticks_msec() & 0xFFFF


func late(at: int, now: float) -> float:
	## Retard de cet état, en secondes ; -1 si c'est le même que le précédent, ou un plus vieux.
	if _last < 0:
		_last = at
		_trip = now
		return 0.0
	var d := (at - _last) & 0xFFFF
	if d == 0 or d > 0x7FFF:
		return -1.0
	_last = at
	_sent += d / 1000.0
	_trip = minf(_trip + d * 0.000004, now - _sent)     # un trajet qui s'allonge pour de bon finit par compter
	var out := now - _sent - _trip
	if out > LOST:
		_trip = now - _sent
		return 0.0
	return out
