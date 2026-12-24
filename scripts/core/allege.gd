class_name Allege
extends RefCounted
## Quand l'image ralentit (pluie, foule, fête), on allège tout de suite et un peu à la fois : l'image 3D devient
## légèrement moins fine, la pluie moins dense. Dès que ça va mieux, tout revient. La qualité choisie, elle, ne bouge pas.

const MAX := 4
const WINDOW := 0.6                  ## secondes par mesure

var level := 0
var _time := 0.0
var _n := 0
var _low := 0
var _high := 0
var _wait := 8                       ## mesures correctes demandées avant de remonter ; double si c'était trop tôt
var _since := 99


func frame(delta: float, target: float) -> bool:
	## À chaque image. Vrai quand le niveau vient de changer.
	if delta > 0.4:
		return false                     # retour dans le jeu, chargement : ce n'est pas une lenteur
	_time += delta
	_n += 1
	if _time < WINDOW:
		return false
	var fps := _n / _time
	_time = 0.0
	_n = 0
	return measure(fps, target)


func measure(fps: float, target: float) -> bool:
	_since += 1
	if fps < target * 0.86:
		_high = 0
		_low += 1
		# deux mesures basses de suite, ou une seule si c'est franchement lent
		if level < MAX and (_low >= 2 or fps < target * 0.6):
			if _since < 12:
				_wait = mini(_wait * 2, 120)      # on était remonté trop vite
			_low = 0
			_since = 99
			level += 1
			return true
		return false
	_low = 0
	_high = _high + 1 if fps > target * 0.95 else 0
	if level > 0 and _high >= _wait:
		_high = 0
		_since = 0
		level -= 1
		return true
	return false


func reset() -> void:
	level = 0
	_low = 0
	_high = 0
	_wait = 8
	_since = 99


func scale() -> float:
	return 1.0 - 0.09 * level


func effects() -> float:
	return 1.0 - 0.18 * level
