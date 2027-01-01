extends Node
## Musique en fondu enchaîné, ambiances de l'île, bruitages et voix des habitants.

const DIR := "res://assets/audio/%s.ogg"
const TRACKS := [
	["musique_titre", "Le rêve flottant"], ["musique_matin", "La rosée"], ["musique_jour", "Matin sur l'île"], ["musique_ete", "Sieste au soleil"], ["musique_automne", "Valse des feuilles"], ["musique_hiver", "Premiers flocons"],
	["musique_soir", "Dernier rayon"], ["musique_nuit", "Lampions du soir"], ["musique_pluie", "Gouttes au carreau"], ["musique_boutique", "Clochette à la porte"], ["musique_musee", "Pas feutrés"], ["musique_cafe", "Le goûter"],
	["musique_fete", "Ronde sur la place"], ["musique_course", "À toutes jambes"], ["musique_reve", "Harpe de brume"], ["musique_grotte", "Gouttes et échos"],
	["musique_ville", "Le boulevard des chapeaux"], ["musique_ville_nuit", "Fenêtres allumées"], ["musique_ville_fete", "La nuit danse"],
	["musique_nuages", "Marcher sur du coton"], ["musique_nuages_nuit", "Veilleuse"], ["musique_combat", "La grande cage"], ["musique_finale", "La plus belle nuit"],
	["musique_abysses", "Trente mètres sous le bateau"], ["musique_volcan", "Sur l'enclume"], ["musique_froid", "Verre et vent"],
]
## airs joués sans pause ; les autres laissent respirer l'île entre deux passages
const SANS_PAUSE := ["ocarina", "musique_titre", "musique_boutique", "musique_musee", "musique_cafe", "musique_fete", "musique_course", "musique_ville", "musique_ville_nuit", "musique_ville_fete"]
const PISTES := ["Musique", "Ambiance", "Effets"]
const AMB := ["vagues", "oiseaux", "grillons", "riviere", "cascade", "feu", "pluie", "vent", "sous_leau", "lave"]

var chosen := ""                     ## air choisi au gramophone : il remplace la musique du lieu

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _pi := 0
var _music: Array[AudioStreamPlayer] = []
var _mi := 0
var _fades: Array[Tween] = []
var _track := ""
var _amb := {}
var _amb_target := {}
var _talk_left := 0
var _talk_t := 0.0
var _voice := {}
var _rng := RandomNumberGenerator.new()
var _duck := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# D'un seul coup, et surtout pas avec « add_bus » : dans un navigateur, il range chaque nouvelle piste devant la piste
	# principale. Elles se renvoient alors le son en rond, et plus rien ne s'entend (vérifié dans la version iPhone).
	AudioServer.bus_count = PISTES.size() + 1
	for i in PISTES.size():
		AudioServer.set_bus_name(i + 1, PISTES[i])
		AudioServer.set_bus_send(i + 1, "Master")
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Effets"
		add_child(p)
		_pool.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Musique"
		p.volume_db = -60.0
		add_child(p)
		p.finished.connect(_music_done.bind(p))
		_music.append(p)
	for a in AMB:
		var p := AudioStreamPlayer.new()
		p.bus = "Ambiance"
		p.volume_db = -60.0
		p.stream = stream(a, true)
		add_child(p)
		_amb[a] = p
		_amb_target[a] = 0.0
	_rng.randomize()
	apply_volumes()
	Settings.changed.connect(func(k: String) -> void:
		if k.begins_with("vol_"):
			apply_volumes())


func apply_volumes() -> void:
	for pair in [["Master", "vol_master"], ["Musique", "vol_music"], ["Ambiance", "vol_amb"], ["Effets", "vol_sfx"]]:
		var v := float(Settings.get_v(pair[1]))
		var i := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)))


static func path_of(n: String) -> String:
	return DIR % n


func stream(n: String, loop := false) -> AudioStream:
	if not _streams.has(n):
		var s: AudioStream = load(DIR % n)
		if s is AudioStreamOggVorbis and (loop or n in SANS_PAUSE):
			s.loop = true
		_streams[n] = s
	return _streams[n]


func play(n: String, db := 0.0, pitch := 1.0) -> void:
	var p := _pool[_pi]
	_pi = (_pi + 1) % _pool.size()
	p.stream = stream(n)
	p.volume_db = db - 4.0
	p.pitch_scale = pitch
	p.play()


func ui(n := "ui_clic") -> void:
	play(n, -7.0)


func step(surface: String, running: bool) -> void:
	var s: String = {"herbe": "herbe", "sable": "sable", "terre": "terre", "bois": "bois", "pierre": "pierre", "eau": "eau"}.get(surface, "herbe")
	play("pas_%s_%d" % [s, _rng.randi_range(1, 3)], (-9.0 if running else -14.0) + (-3.0 if s == "pierre" else 0.0), _rng.randf_range(0.92, 1.10))


func choose(n: String) -> void:
	## Choisit un air (ou « » pour revenir à la musique de l'île).
	chosen = n
	music(n, 0.8)


func music(n: String, seconds := 2.5) -> void:
	if chosen != "" and n != "":
		n = chosen
	if n == _track:
		return
	_track = n
	_mi = 1 - _mi
	var a := _music[_mi]
	var b := _music[1 - _mi]
	# un fondu encore en cours couperait le nouvel air en arrivant au bout
	for t: Tween in _fades:
		t.kill()
	_fades.clear()
	if n != "":
		a.stream = stream(n)
		a.volume_db = -40.0
		a.play()
		var up := create_tween()
		up.tween_property(a, "volume_db", -9.0, seconds)
		_fades.append(up)
	else:
		a.stop()
	var down := create_tween()
	down.tween_property(b, "volume_db", -60.0, seconds)
	down.tween_callback(b.stop)
	_fades.append(down)


func playing() -> String:
	return _track


func _music_done(p: AudioStreamPlayer) -> void:
	## Laisse respirer l'île entre deux passages : seulement les vagues et les oiseaux.
	if p != _music[_mi] or _track == "":
		return
	var t := _track
	await get_tree().create_timer(_rng.randf_range(9.0, 20.0)).timeout
	if _track == t and p == _music[_mi] and not p.playing:
		p.volume_db = -9.0
		p.play()


func ambience(levels: Dictionary) -> void:
	for a in AMB:
		_amb_target[a] = clampf(float(levels.get(a, 0.0)), 0.0, 1.0)


func babble(voice: Dictionary, syllables: int) -> void:
	_voice = voice
	_talk_left = maxi(_talk_left, syllables)


func hush() -> void:
	_talk_left = 0


func _process(delta: float) -> void:
	for a in AMB:
		var p: AudioStreamPlayer = _amb[a]
		var cur := db_to_linear(p.volume_db)
		cur = move_toward(cur, _amb_target[a] * 0.5, delta * 0.35)
		p.volume_db = linear_to_db(maxf(cur, 0.0005))
		if cur > 0.002 and not p.playing:
			p.play(_rng.randf() * 5.0)
		elif cur <= 0.002 and p.playing:
			p.stop()
	if _talk_left > 0:
		_talk_t -= delta
		if _talk_t <= 0.0:
			_talk_left -= 1
			_talk_t = _rng.randf_range(0.075, 0.115)
			var h := float(_voice.get("hauteur", 1.0)) + _rng.randf_range(-1.0, 1.0) * float(_voice.get("variation", 0.12))
			play("voix_%d" % _rng.randi_range(1, 8), -9.0, h)
