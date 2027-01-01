class_name Marche
extends Systeme
## Le marché des joueurs, dans la rue de l'ouest à Belle-Étoile. Chacun a son étal : on y pose ses récoltes et sa cuisine, et les autres
## joueurs les achètent, même quand on n'est pas là. Les prix sont tenus : jamais moins que ce que donne la boutique, jamais plus du double.
##
## Le petit serveur (serveur/src/marche.js) garde les étals. Rien ne se perd en route : ce que l'on pose quitte le sac avec un jeton, et y
## revient si l'envoi n'est pas arrivé ; ce que l'on achète ou gagne voyage dans un colis, que le serveur garde jusqu'à ce qu'on l'ait reçu.
## Sans internet, ou si un parent ne le permet pas, le marché existe quand même : ce sont les habitants qui vendent et qui achètent.

signal changed                       ## des nouvelles du marché, ou un empêchement

const TYPES := ["legume", "fruit", "plante", "produit", "plat"]      ## ce qui s'y vend (voir tools/contenu/denrees.py)
const LOTS := 6                      ## sur mon étal
const PIECES := 20                   ## dans un lot
const PATIENCE := 14.0
const RYTHME := 240.0                ## secondes entre deux nouvelles, quand j'ai quelque chose en vente
const DEMI := 43200.0                ## une demi-journée : ensuite, les habitants achètent ce qui n'est pas trop cher
const RAISON := 1.5
const PRIX := [1.0, 1.2, 1.4, 1.7, 2.0]
const CADEAU := [25, "tirelire"]     ## à la vingt-cinquième vente
const GARDE := 432000.0              ## cinq jours : ce qui n'est pas vendu revient
## la place du marché : le mien d'abord, à l'entrée ; les autres de part et d'autre de la rue. Place, et vers où il regarde
const PLACES := [[Vector2(-28.6, 4.9), -1.0], [Vector2(-34.7, 4.9), 1.0], [Vector2(-28.6, 0.9), -1.0], [Vector2(-34.7, 0.9), 1.0], [Vector2(-28.6, -3.1), -1.0], [Vector2(-34.7, -3.1), 1.0]]
const ENTREES := [Vector2(-31.6, 11.4), Vector2(-31.6, -6.6)]
const TOILES := [[Color("#f0705e"), Color("#fff6e8")], [Color("#5b9be8"), Color("#fff6e8")], [Color("#52bd92"), Color("#fff9e0")], [Color("#9a7bea"), Color("#fff2fa")], [Color("#ffc23d"), Color("#fff6e8")], [Color("#ff86b0"), Color("#fff6e8")]]
const HABITANTS := 5                 ## habitants qui vendent aussi, chaque jour : le marché n'est jamais vide
const HEURES := [9.0, 19.0]          ## à ces heures-là, deux d'entre eux se tiennent derrière leur étal
const REFUS := {
	"nom": "Ton prénom ne peut pas s'écrire sur une enseigne. Change-le, et reviens.", "plus_tard": "Trop de monde au marché d'un coup. Réessaie dans une minute.", "parti": "Trop tard : quelqu'un vient de l'acheter.",
	"prix": "Le prix a changé entre-temps. Regarde à nouveau.", "a_toi": "C'est ton propre étal !", "assez": "C'est assez pour aujourd'hui. Reviens demain !", "plein": "Ton étal est plein : six lots au plus.",
}

var stalls: Array = []               ## les étals des autres joueurs : {id, nom, lots: [[lot, objet, combien, prix], …]}
var mine_: Array = []                ## mes lots au serveur : [[lot, objet, combien, prix, minutes], …]
var left := {"poses": 24, "achats": 40}
var trouble := ""
var busy := false
var told := false                    ## le serveur a répondu au moins une fois

var _http: HTTPRequest
var _what := []
var _queue: Array = []
var _look := 12.0
var _seen := -999999                 ## quand on a demandé des nouvelles pour la dernière fois
var _nodes: Array[Node3D] = []
var _acts: Array[Interactable] = []
var _shown := ""

static var _goods := {}
static var _holders := ["", []]


func _setup() -> void:
	_http = HTTPRequest.new()
	_http.timeout = PATIENCE
	_http.max_redirects = 0
	_http.body_size_limit = 262144
	_http.request_completed.connect(_heard)
	add_child(_http)
	changed.connect(_dress)


# --- ce qui se vend, et à quel prix ----------------------------------------------------------------------------------------------------

static func goods() -> Dictionary:
	## objet -> sa valeur : la même table que le serveur.
	if _goods.is_empty():
		for id: String in Db.items:
			var it: Dictionary = Db.items[id]
			if it.type in TYPES and int(it.get("valeur", 0)) > 0:
				_goods[id] = int(it.valeur)
	return _goods


static func least(id: String) -> int:
	return int(goods().get(id, 0))


static func most(id: String) -> int:
	return least(id) * 2


static func prices(id: String) -> Array:
	## Les cinq prix possibles, du plus doux au plus cher. Les trois premiers plaisent aussi aux habitants.
	return PRIX.map(func(k: float) -> int: return clampi(roundi(least(id) * k), least(id), most(id)))


static func wanted(id: String, prix: int) -> bool:
	## Les habitants l'achètent à ce prix, au bout d'une demi-journée.
	return prix <= least(id) * RAISON


static func open_to_me() -> bool:
	return Jeu.open("marche_joueurs") or Jeu.loose()


func dealing() -> bool:
	## Un achat ou une reprise est en route : on attend la réponse avant d'en demander un autre.
	return busy and not _what.is_empty() and _what[0] in ["acheter", "retirer", "poser"]


static func online() -> bool:
	return Palmares.possible() and not Jeu.creative() and not Jeu.state.get("vitrine", false)


static func mine() -> Dictionary:
	return Ville.store().get_or_add("marche", {"envois": {}, "recus": [], "ici": [], "jour": "", "pris": {}, "vendus": 0, "gagne": 0, "n": 0})


static func key() -> String:
	## Une clé secrète par partie, tirée de celle du téléphone : ce que vend l'île solo ne revient pas dans une partie à plusieurs.
	if not known():
		Settings.set_v("cle_marche", Crypto.new().generate_random_bytes(32).hex_encode())
	return ("%s|%s" % [Settings.get_v("cle_marche"), Jeu.slot]).sha256_text()


static func known() -> bool:
	return String(Settings.get_v("cle_marche")).length() == 64


# --- demander au serveur -------------------------------------------------------------------------------------------------------------------

func ask(q: Array) -> void:
	if not online():
		trouble = ""
		changed.emit()
		return
	if q not in _queue and q != _what:
		_queue.append(q)
	_next()


func _next() -> void:
	if busy or _queue.is_empty():
		return
	_what = _queue.pop_front()
	var url := Caisse.base() + "/marche"
	var body := {}
	match _what[0]:
		"voir":
			if known():
				url += "/voir"
				body = {"cle": key()}
		"poser":
			url += "/poser"
			var e: Array = mine().envois.get(_what[1], [])
			if e.size() != 3:
				_what = []
				_next()
				return
			body = {"cle": key(), "nom": _name(), "objet": e[0], "n": int(e[1]), "prix": int(e[2]), "jeton": _what[1]}
		"retirer":
			url += "/retirer"
			body = {"cle": key(), "lot": int(_what[1])}
		"acheter":
			url += "/acheter"
			body = {"cle": key(), "nom": _name(), "lot": int(_what[1]), "n": int(_what[2]), "prix": int(_what[3])}
		"recu":
			url += "/recu"
			body = {"cle": key(), "colis": _what[1]}
		"signaler":
			url += "/signaler"
			body = {"cle": key(), "numero": _what[1]}
		"oublier":
			url += "/oublier"
			body = {"cle": key()}
	busy = true
	changed.emit()
	var e := _http.request(url) if body.is_empty() else _http.request(url, ["Content-Type: text/plain"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if e != OK:
		_heard(HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray())


static func _name() -> String:
	return String(Jeu.state.name).strip_edges().left(24)


func _heard(result: int, code: int, _headers: PackedStringArray, raw: PackedByteArray) -> void:
	busy = false
	var q := _what
	_what = []
	var d: Variant = JSON.parse_string(raw.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
	if d is not Dictionary:
		trouble = "Pas de réponse du marché. Vérifie internet, puis réessaie."
	elif d.has("refus"):
		trouble = REFUS.get(String(d.refus), "Le marché n'a pas compris. Réessaie un peu plus tard.")
		if not q.is_empty() and q[0] == "poser":
			_give_back(q[1])             # refusé pour de bon : tout revient dans le sac
		if String(d.refus) in ["parti", "prix"]:
			_queue.append(["voir"])
	elif not q.is_empty():
		trouble = ""
		match q[0]:
			"voir":
				_read(d)
			"poser":
				mine().envois.erase(q[1])
				main.save()
				_queue.append(["voir"])
			"retirer", "acheter", "signaler", "oublier":
				_queue.append(["voir"])
	if code == 429:
		_queue.clear()
	changed.emit()
	_next()


func _read(d: Dictionary) -> void:
	## Tout ce qui vient d'internet est remis au propre : des objets du jeu, des prix dans leurs bornes, des noms qui conviennent.
	told = true
	stalls = []
	for x: Variant in Protocole.list(d.get("etals"), 24):
		var e := Protocole.list(x, 3)
		if e.size() != 3 or not e[0] is String:
			continue
		var n := Protocole.text(e[1], 24)
		var lots := clean_lots(e[2])
		if not lots.is_empty():
			stalls.append({"id": String(e[0]).left(24), "nom": n if n != "" and Filtre.refuse(n) == "" else "Un joueur", "lots": lots})
	var moi := Protocole.dict(d.get("moi"))
	if moi.is_empty():
		return
	mine_ = clean_lots(moi.get("lots"))
	left = {"poses": Protocole.num(moi.get("poses"), 0, 99), "achats": Protocole.num(moi.get("achats"), 0, 99)}
	# un envoi dont la réponse s'était perdue : est-il arrivé ?
	var here := Protocole.list(moi.get("jetons"), 60)
	for j: String in mine().envois.keys():
		if j in here:
			mine().envois.erase(j)
		elif not _queue.any(func(q: Array) -> bool: return q[0] == "poser" and q[1] == j):
			_give_back(j)
	_unpack(Protocole.list(moi.get("colis"), 200))


static func clean_lots(v: Variant) -> Array:
	var out := []
	for x: Variant in Protocole.list(v, LOTS * 2):
		var l := Protocole.list(x, 5)
		if l.size() < 4 or not l[1] is String or not goods().has(l[1]):
			continue
		var id: String = l[1]
		out.append([Protocole.num(l[0], 1, 1 << 52), id, Protocole.num(l[2], 1, PIECES), Protocole.num(l[3], least(id), most(id)), Protocole.num(l[4], 0, 99999) if l.size() > 4 else 0])
	return out


func _unpack(l: Array) -> void:
	## Ouvre les colis : achats, ventes, retours. Chacun une seule fois, même si le jeu s'est fermé au mauvais moment.
	var done := []
	var sold := []
	var coins := 0
	for x: Variant in l:
		var c := Protocole.list(x, 6)
		if c.size() != 6 or not c[2] is String or not goods().has(c[2]):
			continue
		var no := Protocole.num(c[0], 1, 1 << 52)
		done.append(no)
		if no in mine().recus:
			continue
		mine().recus.append(no)
		var id: String = c[2]
		var n := Protocole.num(c[3], 1, PIECES)
		var prix := Protocole.num(c[4], 0, most(id))
		var who := Protocole.text(c[5], 24)
		match Protocole.text(c[1], 8):
			"achat":
				if not Jeu.spend(n * prix):
					Jeu.spend(int(Jeu.state.songes))
				Jeu.add_item(id, n)
				Jeu.stat("achats_bazar", n)
				main.hud.toast("%s × %d : dans ton sac" % [Db.items[id].nom, n], Db.icon(id))
				Son.play("prendre", -4.0)
			"vente":
				coins += n * prix
				sold.append([Db.icon(id), "%s a acheté %d × %s" % [who if who != "" and Filtre.refuse(who) == "" else "Un habitant", n, String(Db.items[id].nom).to_lower()]])
				Jeu.stat("ventes_bazar", n)
				mine()["vendus"] = int(mine().vendus) + n
			"retour":
				Jeu.add_item(id, n)
				main.hud.toast("%s × %d : de retour dans ton sac" % [Db.items[id].nom, n], Db.icon(id))
	if coins > 0:
		_earned(coins, sold)
	while mine().recus.size() > 260:
		mine().recus.pop_front()
	if not done.is_empty():
		main.save()
		_queue.append(["recu", done])


func _earned(coins: int, sold: Array) -> void:
	Jeu.earn(coins)
	mine()["gagne"] = int(mine().gagne) + coins
	var l := sold.slice(0, 3)
	if sold.size() > 3:
		l.append([Style.icon("etal"), "Et encore %d vente%s" % [sold.size() - 3, "s" if sold.size() > 4 else ""]])
	l.append([Style.icon("songe"), "%d piécettes pour toi" % coins, true, Besoins.OR])
	if int(mine().vendus) >= CADEAU[0] and not mine().get("cadeau", false):
		mine()["cadeau"] = true
		Jeu.add_item(CADEAU[1], 1, true)
		l.append([Db.icon(CADEAU[1]), "%s : un cadeau de la ville" % Db.items[CADEAU[1]].nom])
	main.news.push("Ton étal a vendu !", Style.icon("etal"), l, Style.CORAIL)
	Son.play("songes", -4.0)


func _give_back(j: String) -> void:
	var e: Array = mine().envois.get(j, [])
	mine().envois.erase(j)
	if e.size() == 3:
		Jeu.add_item(e[0], int(e[1]), true)
	main.save()


# --- vendre ----------------------------------------------------------------------------------------------------------------------------------

func my_lots() -> Array:
	## Tout ce qui est sur mon étal : [[lot, objet, combien, prix, où, secondes]], « où » : « serveur », « ici » (les habitants) ou « envoi ».
	var out := mine_.map(func(l: Array) -> Array: return [l[0], l[1], l[2], l[3], "serveur", int(l[4]) * 60])
	for e: Array in mine().envois.values():
		out.append([0, e[0], int(e[1]), int(e[2]), "envoi", 0])
	for l: Array in mine().ici:
		out.append([int(l[0]), l[1], int(l[2]), int(l[3]), "ici", maxi(0, roundi(Clock.now() - float(l[4])))])
	return out


func sellable() -> Array:
	## Ce que j'ai et qui se vend ici : [[objet, combien], …], les plus nombreux d'abord.
	var out := []
	for id: String in goods():
		var n := Jeu.total(id)
		if n > 0:
			out.append([id, n])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1] if a[1] != b[1] else String(a[0]) < String(b[0]))
	return out


func sell(id: String, n: int, prix: int) -> bool:
	## Pose un lot sur mon étal. Les objets quittent le sac tout de suite.
	if not goods().has(id) or n < 1 or n > PIECES or Jeu.total(id) < n or my_lots().size() >= LOTS:
		return false
	prix = clampi(prix, least(id), most(id))
	if not Jeu.use(id, n):
		return false
	Jeu.stat("lots_bazar")
	if online():
		var j := Crypto.new().generate_random_bytes(8).hex_encode()
		mine().envois[j] = [id, n, prix]
		main.save()
		ask(["poser", j])
	else:
		mine()["n"] = int(mine().n) + 1
		mine().ici.append([int(mine().n), id, n, prix, roundi(Clock.now())])
		main.save()
		changed.emit()
	Son.play("poser", -3.0)
	return true


func take_back(l: Array) -> void:
	if l[4] == "serveur":
		ask(["retirer", l[0]])
	elif l[4] == "ici":
		for k in mine().ici.size():
			if int(mine().ici[k][0]) == int(l[0]):
				Jeu.add_item(mine().ici[k][1], int(mine().ici[k][2]), true)
				mine().ici.remove_at(k)
				break
		main.save()
		changed.emit()


func _locals() -> void:
	## Mon étal sans internet : une demi-journée plus tard, les habitants achètent ce qui n'est pas trop cher. Au bout de cinq jours, le reste revient.
	var sold := []
	var coins := 0
	for l: Array in mine().ici.duplicate():
		var age := Clock.now() - float(l[4])
		if age < DEMI and age > -3600.0:
			continue
		if wanted(l[1], int(l[3])):
			coins += int(l[2]) * int(l[3])
			sold.append([Db.icon(l[1]), "Un habitant a acheté %d × %s" % [int(l[2]), String(Db.items[l[1]].nom).to_lower()]])
			Jeu.stat("ventes_bazar", int(l[2]))
			mine()["vendus"] = int(mine().vendus) + int(l[2])
		elif age > GARDE:
			Jeu.add_item(l[1], int(l[2]), true)
		else:
			continue
		mine().ici.erase(l)
	if coins > 0:
		_earned(coins, sold)
		main.save()
		changed.emit()


# --- acheter ---------------------------------------------------------------------------------------------------------------------------------

static func holders(day: String) -> Array:
	## Les habitants qui tiennent un étal ce jour-là, les mêmes sur tous les téléphones. Les deux premiers se tiennent derrière.
	if _holders[0] == day:
		return _holders[1]
	var g := RandomNumberGenerator.new()
	g.seed = ("etals|" + day).hash()
	var who: Array = Db.habitants.keys().filter(func(w: String) -> bool: return Citadins.townie(w) and not Citadins.keeper(w) and not Citadins.SCENE.has(w))
	who.sort()
	var out := []
	for k in mini(HABITANTS, who.size()):
		out.append(who.pop_at(g.randi_range(0, who.size() - 1)))
	_holders = [day, out]
	return out


static func post(who: String) -> Dictionary:
	## Sa place derrière son étal, s'il en tient un aujourd'hui et que c'est l'heure : {p, face}.
	var k := holders(Plaisirs.today()).find(who)
	if k < 0 or k >= 2 or not Clock.is_between(HEURES[0], HEURES[1]) or Saison.weather() == "orage":
		return {}
	var at: Array = PLACES[PLACES.size() - 2 + k]
	return {"p": at[0] + Vector2(-at[1] * 0.98, 0), "face": Vector2(at[1], 0)}


func townsfolk() -> Array:
	## Les étals des habitants : les mêmes pour tout le monde, renouvelés chaque jour. Le marché n'est jamais vide.
	var day := Plaisirs.today()
	if mine().jour != day:
		mine()["jour"] = day
		mine()["pris"] = {}
	var g := RandomNumberGenerator.new()
	g.seed = ("marche|" + day).hash()
	var who := holders(day)
	var all: Array = goods().keys()
	all.sort()
	var out := []
	for k in who.size():
		var w: String = who[k]
		var lots := []
		for j in 4:
			var id: String = all[g.randi_range(0, all.size() - 1)]
			var n := g.randi_range(1, 2) if Db.items[id].type == "plat" else g.randi_range(2, 5)
			var prix := clampi(roundi(least(id) * g.randf_range(1.3, 1.9)), least(id), most(id))
			n -= int(mine().pris.get("%d:%d" % [k, j], 0))
			if n > 0 and not lots.any(func(l: Array) -> bool: return l[1] == id):
				lots.append([j + 1, id, n, prix, 0])
		out.append({"id": "h%d" % k, "nom": Db.habitants[w].nom, "lots": lots, "habitant": w})
	return out


func others() -> Array:
	## Tous les étals à visiter : les joueurs d'abord, puis les habitants.
	return stalls + townsfolk()


func buy(stall: Dictionary, lot: Array, n: int) -> String:
	## Achète n pièces de ce lot. Rend ce qui l'empêche, ou « ».
	n = clampi(n, 1, int(lot[2]))
	if int(Jeu.state.songes) < n * int(lot[3]):
		return "Il te manque %d piécettes" % (n * int(lot[3]) - int(Jeu.state.songes))
	if not stall.has("habitant"):
		if not online():
			return "Le marché des joueurs passe par internet."
		if int(left.achats) < n:
			return String(REFUS.assez)
		ask(["acheter", lot[0], n, lot[3]])
		return ""
	if not Jeu.spend(n * int(lot[3])):
		return "Il te manque des piécettes"
	var k := "%s:%d" % [String(stall.id).trim_prefix("h"), int(lot[0]) - 1]
	mine().pris[k] = int(mine().pris.get(k, 0)) + n
	Jeu.add_item(lot[1], n)
	Jeu.stat("achats_bazar", n)
	Son.play("songes", -4.0)
	main.save()
	changed.emit()
	return ""


# --- dans la rue -------------------------------------------------------------------------------------------------------------------------------

func load_world() -> void:
	if not Jeu.in_town():
		return
	for p: Vector2 in ENTREES:
		var g := Node3D.new()
		main.world.add_child(g)
		g.position = main.world.ground_pos(p.x, p.y)
		_mesh("portique", g, {"teinte_a": Color("#f0705e")})
		for s: int in [-1, 1]:
			main.walk.add_circle(p.x + s * 2.85, p.y, 0.20)
			var l := _words("Le marché des joueurs", 0.0042, Color("#fff6e8"))
			l.position = Vector3(0, 4.02, 0.05 * s)
			l.rotation.y = 0.0 if s > 0 else PI
			g.add_child(l)
		_nodes.append(g)
	for k in PLACES.size():
		var p: Vector2 = PLACES[k][0]
		var side: float = PLACES[k][1]
		var n := Node3D.new()
		n.name = "Etal%d" % k
		main.world.add_child(n)
		n.position = main.world.ground_pos(p.x, p.y)
		n.rotation.y = side * PI * 0.5
		_mesh("etal", n, {"teinte_a": TOILES[k][0], "teinte_b": TOILES[k][1]})
		main.walk.add_box(p.x, p.y, 0.46, 1.06)
		var sign_ := _words("", 0.0021, Color("#4a3f6b"))
		sign_.name = "Nom"
		sign_.position = Vector3(0, 2.45, 0.146)
		n.add_child(sign_)
		_nodes.append(n)
		var i := Interactable.make("etal_joueur", n.position + Vector3(side * 0.95, 0.8, 0), 1.75, "Mon étal" if k == 0 else "Regarder cet étal", "etal", {"n": k}, 2)
		i.stand = p + Vector2(side * 1.35, 0)
		main.inter.add(i)
		_acts.append(i)
	_shown = ""
	_dress()
	if open_to_me():
		ask(["voir"])


func _mesh(n: String, home: Node3D, tints: Dictionary) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("ville_jeux", n)
	m.material_override = Modeles.objet(tints.merged({"lueur_jour": 0.3}))
	m.layers = 1 | 4
	m.visibility_range_end = 75.0
	home.add_child(m)


func _words(t: String, px: float, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Style.F_TITRE
	l.font_size = 72
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = col
	l.shaded = false
	l.visibility_range_end = 40.0
	return l


func clear() -> void:
	for i in _acts:
		main.inter.remove(i)
	_acts.clear()
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	_shown = ""


func at_stall(k: int) -> Dictionary:
	## L'étal que l'on voit à cette place de la rue : le mien, trois joueurs (ou des habitants s'il en manque), et les deux habitants du jour.
	var folk := townsfolk()
	var last := PLACES.size() - 2
	if k >= last:
		return folk[k - last] if k - last < folk.size() else {}
	var l := stalls + folk.slice(2)
	return l[k - 1] if k > 0 and k - 1 < l.size() else {}


func _dress() -> void:
	## Sur chaque étal : le nom de son marchand, et ses marchandises dans les casiers.
	if _nodes.size() < PLACES.size() + ENTREES.size() or not Jeu.in_town():
		return
	var all := [[_name(), my_lots()]]
	for k in range(1, PLACES.size()):
		var s := at_stall(k)
		all.append([s.get("nom", ""), s.get("lots", [])])
	var said := str(all.map(func(a: Array) -> Array: return [a[0], a[1].map(func(l: Array) -> String: return l[1])]))
	if said == _shown:
		return
	_shown = said
	for k in PLACES.size():
		var n := _nodes[ENTREES.size() + k]
		Langue.keep([all[k][0]])
		(n.get_node("Nom") as Label3D).text = String(all[k][0]) if all[k][0] != "" else "À prendre"
		if k > 0:
			_acts[k].label = "L'étal de %s" % all[k][0] if all[k][0] != "" else "Regarder cet étal"
		var old := n.get_node_or_null("Casiers")
		if old:
			n.remove_child(old)
			old.queue_free()
		var c := Node3D.new()
		c.name = "Casiers"
		n.add_child(c)
		var l: Array = all[k][1]
		for j in mini(6, l.size()):
			var s := MeshInstance3D.new()
			s.mesh = _pile(clampi(int(l[j][2]), 1, 3))
			s.material_override = _goods_look(Db.icon(l[j][1]))
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			s.visibility_range_end = 24.0
			s.position = Vector3(-0.645 + 0.645 * (j % 3), 0.80 if j < 3 else 0.94, 0.15 if j < 3 else -0.21)
			c.add_child(s)


static var _piles := {}
static var _looks := {}


static func _pile(n: int) -> Mesh:
	## Une, deux ou trois images de la marchandise, penchées dans leur casier : un seul dessin par lot, l'écran n'en souffre pas.
	if not _piles.has(n):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tilt := Basis(Vector3.RIGHT, deg_to_rad(-24))
		for q in n:
			var at := Vector3((q - (n - 1) * 0.5) * 0.15, 0.03 * (q % 2), 0.02 * q)
			st.set_normal(tilt * Vector3(0, 0.5, 0.87))
			for k: int in [0, 1, 2, 0, 2, 3]:
				var u := Vector2([0, 1, 1, 0][k], [0, 0, 1, 1][k])
				st.set_uv(u)
				st.add_vertex(at + tilt * Vector3((u.x - 0.5) * 0.27, (0.5 - u.y) * 0.27, 0))
		_piles[n] = st.commit()
	return _piles[n]


static func _goods_look(tex: Texture2D) -> Material:
	if not _looks.has(tex):
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		m.emission_enabled = true        # la nuit, on voit encore ce qui est à vendre
		m.emission_texture = tex
		m.emission_energy_multiplier = 0.45
		_looks[tex] = m
	return _looks[tex]


func act(i: Interactable) -> bool:
	if i.kind != "etal_joueur":
		return false
	if not open_to_me():
		Son.play("refus", -8.0)
		main.hud.toast("Au niveau %d, tu auras ton étal au marché" % int(Db.cles.marche_joueurs), Style.icon("etal"))
		return true
	open(int(i.data.n))
	return true


func open(k := 0) -> void:
	trouble = ""
	main._open_panel(MarchePanel.new(self, at_stall(k).get("id", ""), "etal" if k == 0 and not my_lots().is_empty() else ("vendre" if k == 0 else "acheter")))
	ask(["voir"])


func tick(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 20.0
	if main.mode == Main.Mode.TITRE or main.at_play() or not Jeu.state.has("ville"):
		return
	_locals()
	if not online() or not known() and not Jeu.in_town():
		return
	# des nouvelles de mon étal : en ville, souvent ; ailleurs, seulement si j'ai quelque chose en vente ou en route
	var wait := 60.0 if Jeu.in_town() else RYTHME
	if Time.get_ticks_msec() - _seen > wait * 1000.0 and (Jeu.in_town() or not mine_.is_empty() or not mine().envois.is_empty() or not told):
		_seen = Time.get_ticks_msec()
		ask(["voir"])
