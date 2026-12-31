class_name Vivants
extends Systeme
## Ce qui vit autour de nous est le même pour tous ceux qui sont là : les poissons dans l'eau, du bord comme du bateau, les insectes sur les
## fleurs et les troncs, les géants des eaux sombres. Chaque bête a un numéro et une promenade que tous les téléphones calculent pareil
## (voir Ronde) : ils ne se disent que « voilà ceux que je vois », et les départs : « celui-là, je l'ai pêché », « celui-ci s'est envolé ».

const PRES := 64.0                   ## mètres : au-delà, un ami ne voit pas les mêmes bêtes que nous
const DIT := 2.5                     ## secondes entre deux « voilà ceux que je vois »
const OUBLI := 150.0                 ## secondes pendant lesquelles on se souvient d'une bête partie, pour ne pas la revoir

static var _names: Array = []        ## les objets, dans l'ordre du fichier : un numéro suffit pour dire lequel

var _t := 0.0
var _gone := {}                      ## numéro d'une bête partie -> quand


static func number(id: String) -> int:
	if _names.is_empty():
		_names = Db.items.keys()
	return _names.find(id)


static func named(n: int) -> String:
	if _names.is_empty():
		_names = Db.items.keys()
	return _names[n] if n >= 0 and n < _names.size() else ""


static func fresh() -> int:
	return randi_range(1, (1 << 30) - 1)


static func point(v: Variant) -> Vector2:
	## Un endroit de l'île ou de la mer, reçu d'un autre téléphone ; INF s'il n'y en a pas.
	var l := Protocole.list(v, 2)
	return Vector2(Protocole.real(l[0], -240.0, 240.0), Protocole.real(l[1], -240.0, 240.0)) if l.size() == 2 else Vector2.INF


static func clock_in(t: float) -> int:
	## Un instant tout proche, en centièmes de seconde, dans un nombre court.
	return int(fposmod(t, 100000.0) * 100.0)


static func clock_out(v: int) -> float:
	var now := Clock.live()
	var t := now - fposmod(now, 100000.0) + clampi(v, 0, 10000000) / 100.0
	return t - 100000.0 if t > now + 50000.0 else (t + 100000.0 if t < now - 50000.0 else t)


func company(r := PRES) -> bool:
	## Un ami est-il assez près pour voir les mêmes bêtes que nous ?
	if main.inside:
		return false
	for f: Dictionary in main.share.pals().values():
		var a := f.get("noeud") as Ami
		if a != null and a.visible and a.lieu == "" and a.pos2().distance_to(main.player.pos2()) < r:
			return true
	return false


func tell(d: Dictionary) -> void:
	main.share.live_say(d.merged({"m": "vif"}))


func lost(k: int) -> void:
	_gone[k] = Clock.live()


func is_lost(k: int) -> bool:
	return _gone.has(k)


func clear() -> void:
	_gone.clear()


func tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = DIT
	var now := Clock.live()
	for k: int in _gone.keys():
		if absf(now - float(_gone[k])) > OUBLI:
			_gone.erase(k)
	if company():
		var p := main.fishing.pack()
		var i := main.bugs.pack()
		if not p.is_empty() or not i.is_empty():
			tell({"e": "la", "p": p, "i": i})


func hears(from: int, d: Dictionary) -> void:
	## Rien n'est cru sur parole : chaque nombre est borné, chaque nom vérifié (voir « meet » de chacun).
	if main.inside or not main.share.pals().has(from):
		return
	match Protocole.text(d.get("e"), 4):
		"la":
			if d.get("p") is PackedInt32Array and (d.p as PackedInt32Array).size() <= 24 * Peche.MOTS:
				main.fishing.meet(d.p)
			if d.get("i") is PackedInt32Array and (d.i as PackedInt32Array).size() <= 40 * Insectes.MOTS:
				main.bugs.meet(d.i)
		"p":
			main.fishing.hears(from, d)
		"i":
			main.bugs.hears(from, d)
