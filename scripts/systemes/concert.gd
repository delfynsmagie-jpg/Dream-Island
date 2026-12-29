class_name Concert
extends Node
## Un morceau que l'on joue sur scène : la musique, le temps, les notes touchées ou manquées.
## Cinq pistes partent ensemble ; la sienne s'éteint un instant quand on manque une note, et revient dès que l'on retombe juste.

signal touched(lane: int, how: int)  ## 2 : parfait, 1 : bien
signal missed(lane: int)
signal ended

const PARFAIT := 0.10                ## secondes d'écart
const BIEN := 0.22
const DECOMPTE := 4                  ## temps battus avant la première note
const VOL := -5.0
const VISEES := [0.35, 0.65, 0.88]   ## part du morceau réussie pour une, deux ou trois étoiles

var song := {}
var part := ""
var hard := 1                        ## 1 facile, 2 normal, 3 difficile
var easy := false                    ## jeu simplifié (réglages) : plus de marge, et n'importe quelle touche convient
var notes: Array = []                ## [seconde, touche, état] : 0 à venir, 2 parfait, 1 bien, -1 manquée
var t := 0.0                         ## où l'on en est du morceau ; négatif pendant le décompte
var running := false
var combo := 0
var top := 0                         ## la plus longue suite sans faute
var perfect := 0
var good := 0
var gone := 0
var alone := false                   ## sans la musique, le temps passe tout seul (essais, téléphone sans son)

var _players := {}
var _next := 0                       ## première note encore à venir
var _sung := false                   ## la musique est partie
var _heard := -1.0
var _deaf := 0.0
var _hush := 0.0
var _lag := 0.0                      ## retard habituel du joueur et de son téléphone, appris en jouant
var _beat := -99


static func songs() -> Array:
	return book().morceaux


static var _book := {}


static func book() -> Dictionary:
	if _book.is_empty():
		_book = Db.read_json("res://data/groupe.json")
	return _book


static func song_of(id: String) -> Dictionary:
	for s: Dictionary in songs():
		if s.id == id:
			return s
	return {}


static func chart(id: String, p: String, h: int) -> Array:
	## Les notes à jouer : [seconde, touche].
	return song_of(id).notes[p].filter(func(n: Array) -> bool: return int(n[2]) <= h).map(func(n: Array) -> Array: return [float(n[0]), int(n[1])])


func setup(id: String, p: String, h: int, lag := 0.0) -> void:
	song = song_of(id)
	part = p
	hard = h
	_lag = lag
	easy = Settings.get_v("easy")
	notes = chart(id, p, h).map(func(n: Array) -> Array: return [n[0], n[1], 0])
	var bus := "Musique" if float(Settings.get_v("vol_music")) > 0.02 else "Effets"
	for k: String in Musicien.PISTES:
		var a := AudioStreamPlayer.new()
		a.stream = Son.stream("groupe_%s_%s" % [id, k])
		a.bus = bus
		a.volume_db = VOL
		add_child(a)
		_players[k] = a
	t = -beat() * DECOMPTE


func beat() -> float:
	return 60.0 / float(song.bpm)


func go() -> void:
	running = true
	_beat = -DECOMPTE - 1


func hold(on: bool) -> void:
	## Une question s'affiche : tout attend la réponse.
	running = not on
	for a: AudioStreamPlayer in _players.values():
		a.stream_paused = on


func stop() -> void:
	running = false
	for a: AudioStreamPlayer in _players.values():
		a.stop()


func skip_to(at: float) -> void:
	## Essais : aller droit à un passage. Les notes d'avant ne comptent plus.
	notes = notes.filter(func(n: Array) -> bool: return n[0] >= at)
	_next = 0
	t = at
	_sing(at)


func lag() -> float:
	return _lag


func _sing(from := 0.0) -> void:
	_sung = true
	_heard = -1.0
	AudioServer.lock()                   # les cinq pistes partent dans le même souffle
	for a: AudioStreamPlayer in _players.values():
		a.play(from)
	AudioServer.unlock()


func _process(delta: float) -> void:
	if not running:
		return
	t += delta
	if t < 0.0:
		var b := int(floorf(t / beat()))
		if b != _beat:
			_beat = b
			Son.play("tic", -1.0, 1.35 if b == -DECOMPTE else 1.0)
	elif not _sung:
		_sing()
		t = 0.0
	_follow(delta)
	_hush = move_toward(_hush, 0.0, delta)
	var mine: AudioStreamPlayer = _players[part]
	mine.volume_db = move_toward(mine.volume_db, VOL - 22.0 if _hush > 0.0 else VOL + 1.5, delta * 160.0)
	# les notes que l'on a laissé passer
	var wide := BIEN * (1.5 if easy else 1.0)
	while _next < notes.size() and (int(notes[_next][2]) != 0 or t - _lag - float(notes[_next][0]) > wide):
		var n: Array = notes[_next]
		if int(n[2]) == 0:
			n[2] = -1
			gone += 1
			combo = 0
			_hush = 0.55
			missed.emit(int(n[1]))
		_next += 1
	if t > float(song.long) + 0.4:
		running = false
		ended.emit()


func _follow(delta: float) -> void:
	## Le temps suit la musique que l'on entend, pas l'horloge du téléphone : même après un à-coup, les notes tombent juste.
	if not _sung or alone:
		return
	var a: AudioStreamPlayer = _players[part]
	if not a.playing:
		return
	var h := a.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	if h <= _heard + 0.0001:
		_deaf += delta
		return
	if _heard < 0.0 and h > 0.0 or _deaf < 0.5:
		var gap := h - t
		t = h if absf(gap) > 0.18 else t + gap * minf(1.0, delta * 5.0)
	_heard = h
	_deaf = 0.0


func press(lane: int) -> int:
	## Une touche vient d'être frappée. Rend 2 (parfait), 1 (bien) ou 0 (rien à cet instant).
	if not running:
		return 0
	var wide := BIEN * (1.5 if easy else 1.0)
	var now := t - _lag
	for k in range(_next, notes.size()):
		var n: Array = notes[k]
		var d := now - float(n[0])
		if d < -wide:
			break
		if int(n[2]) != 0 or d > wide or int(n[1]) != lane and not easy:
			continue
		var how := 2 if absf(d) <= PARFAIT * (1.5 if easy else 1.0) else 1
		n[2] = how
		combo += 1
		top = maxi(top, combo)
		if how == 2:
			perfect += 1
		else:
			good += 1
		_hush = 0.0
		_lag = clampf(_lag + d * 0.06, -0.06, 0.16)
		touched.emit(int(n[1]), how)
		return how
	combo = 0
	return 0


func score() -> float:
	## De 0 à 1. Une note parfaite compte entière, une bonne note pour deux tiers.
	return (perfect + good * 0.66) / maxf(1.0, maxi(notes.size(), perfect + good + gone))


func so_far() -> float:
	return (perfect + good * 0.66) / maxf(1.0, perfect + good + gone)


static func stars_for(s: float) -> int:
	return VISEES.filter(func(v: float) -> bool: return s >= v).size()


func _exit_tree() -> void:
	stop()
