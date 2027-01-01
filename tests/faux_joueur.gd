extends RefCounted
## Un joueur sans image ni manette : il entre à Belle-Étoile comme les autres, s'y promène et fait coucou. Vingt téléphones tiennent ainsi dans un
## seul essai : une ville pleine, une foule à l'écran, une place qui se libère.

const M := Protocole.M
var web := Relais.new()
var nom := ""
var moi := ""
var me := 0
var inside := false
var cut := -1                        ## pourquoi le fil est tombé
var at := Vector3(0, 0, 24)
var yaw := 0.0
var heard := 0                       ## messages reçus
var _t := 0.0
var _way := 0.0
var _home := Vector2(0, 24)


func _init(n: String, where := Vector2(0, 24)) -> void:
	nom = n
	moi = ("faux " + n).sha256_text().left(16)
	_home = where
	at = Vector3(where.x, 0.0, where.y)
	_way = hash(n) % 628 / 100.0
	web.message.connect(_hears)
	web.cut.connect(func(code: int) -> void:
		cut = code
		inside = false)


func enter(more := {}) -> void:
	cut = -1
	web.knock([], more)


func _hears(_from: int, kind: int, data: Variant) -> void:
	heard += 1
	var d := Protocole.dict(data)
	match kind:
		M.QUI:
			web.send(1, M.BONJOUR, {"p": Protocole.NUMERO, "v": Protocole.version(), "sig": Protocole.common(), "preuve": Protocole.proof(Assemblee.CODE, Protocole.text(d.get("n"), 40), moi), "moi": moi, "nom": nom,
				"look": Avatar.default_look().merged({"skin": hash(nom) % 8, "hair": hash(nom) % 12, "hair_color": hash(nom) % 6}, true), "libre": false, "jeton": moi.left(12)})
		M.ILE:
			me = int(d.get("toi", 0))
			inside = true
			web.send(1, M.PRET, {})


func step(delta: float) -> void:
	web.sweep()
	web.poll()
	if not inside:
		return
	# il tourne en rond autour de son coin
	_way += delta * 0.45
	var p := _home + Vector2(cos(_way), sin(_way)) * 2.6
	yaw = atan2(p.x - at.x, p.y - at.z)
	at = Vector3(p.x, 0.35, p.y)
	_t -= delta
	if _t <= 0.0:
		_t = 0.36
		web.send(1, M.MOI, Partage._dated(Protocole.write_state({"lieu": "", "p": at, "a": fposmod(yaw, TAU), "v": 1.2, "pose": "walk"})), Protocole.Voie.VIVE)


func wave() -> void:
	web.send(1, M.GESTE, {"n": "wave"})


func leave() -> void:
	web.close()
	inside = false
