class_name Palmares
extends Systeme
## Le classement mondial : les joueurs les plus avancés, et les îles à plusieurs. Tout le monde peut le regarder. Pour y être, il faut le
## demander une fois, et l'on peut en sortir quand on veut : la ligne s'efface alors du serveur.
##
## On n'envoie que le nom du personnage (ou de l'île), les éclats et ce que l'on a fait. C'est le serveur qui compte les points
## (serveur/src/classement.js), avec la même table que le jeu (Avancement).

signal changed                       ## une liste est arrivée, ou n'est pas arrivée

const PATIENCE := 12.0
const RYTHME := 240.0                ## secondes entre deux envois, quand il y a du nouveau
const SORTES := {"solo": ["Joueurs", "profil"], "ile": ["Îles à plusieurs", "ile"]}

var lists := {}                      ## sorte -> {joueurs, tete, moi, autour}
var trouble := ""                    ## ce qui empêche de voir le classement, en clair
var busy := false

var _http: HTTPRequest
var _what := []                      ## ce que l'on attend : [« voir », sorte], [« noter », sorte], [« oublie »] ou [« signale »]
var _queue: Array = []
var _wait := 25.0
var _told := {}                      ## sorte -> derniers points envoyés


func _setup() -> void:
	_http = HTTPRequest.new()
	_http.timeout = PATIENCE
	_http.max_redirects = 0
	_http.body_size_limit = 262144
	_http.request_completed.connect(_heard)
	add_child(_http)


# --- qui l'on est là-bas -------------------------------------------------------------------------------------------------------------

static func joined() -> bool:
	return int(Settings.get_v("classement")) > 0


static func possible() -> bool:
	## Internet est permis (Réglages, Famille), et le serveur est connu.
	return Porte.web_allowed() and Caisse.base() != ""


static func kind() -> String:
	## Dans quelle liste compte la partie en cours ; « » si elle ne compte pas.
	if not Avancement.ready():
		return ""
	return "ile" if Jeu.multi() else "solo"


static func key(sort: String) -> String:
	## La clé secrète de notre ligne. Celle d'une île à plusieurs vient de l'île elle-même : tous ses joueurs tiennent la même ligne.
	if sort == "ile":
		return ("ile|" + String(Salon.card().get("id", ""))).sha256_text() if Salon.on() else ""
	if String(Settings.get_v("cle_classement")).length() != 64:
		Settings.set_v("cle_classement", Crypto.new().generate_random_bytes(32).hex_encode())
	return Settings.get_v("cle_classement")


static func number(sort: String) -> String:
	## Notre numéro sur la liste : l'empreinte de la clé. Il ne permet pas de la retrouver.
	var k := key(sort)
	return ("classement|" + k).sha256_text().left(24) if k != "" else ""


# --- demander ---------------------------------------------------------------------------------------------------------------------------

func look(sort: String) -> void:
	_ask(["voir", sort])


func tell(sort := "") -> void:
	## Met notre ligne à jour, si l'on participe et si la partie compte.
	var k := sort if sort != "" else kind()
	if joined() and k != "" and k == kind():
		_ask(["noter", k])


func join(on: bool) -> void:
	Settings.set_v("classement", 1 if on else -1)
	if on:
		tell()
	else:
		_told.clear()
		_ask(["oublie", key("solo")])
		if Salon.on() and Jeu.multi() and not Jeu.guest():
			_ask(["oublie", key("ile")])


func report(who: String) -> void:
	_ask(["signale", who])


func _ask(q: Array) -> void:
	if not possible():
		trouble = "Le classement passe par internet. Un parent peut l'autoriser dans Réglages, Famille."
		changed.emit()
		return
	if q not in _queue and q != _what:
		_queue.append(q)
	_next()


func _next() -> void:
	if busy or _queue.is_empty():
		return
	_what = _queue.pop_front()
	var url := Caisse.base() + "/classement"
	var body := {}
	match _what[0]:
		"voir":
			var me := number(_what[1]) if joined() else ""
			url += "?sorte=%s%s" % [_what[1], "&moi=" + me if me != "" else ""]
		"noter":
			var c := Avancement.counts()
			body = {"cle": key(_what[1]), "sorte": _what[1], "nom": name_of(_what[1]), "eclats": int(Jeu.state.eclats), "comptes": c}
			_told[_what[1]] = Avancement.points(c)
		"oublie":
			url += "/oublie"
			body = {"cle": _what[1]}
		"signale":
			url += "/signale"
			body = {"cle": key("solo"), "numero": _what[1]}
	busy = true
	# du texte tout simple : une page web n'a alors pas besoin de demander la permission deux fois
	var e := _http.request(url) if body.is_empty() else _http.request(url, ["Content-Type: text/plain"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if e != OK:
		_heard(HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray())


static func name_of(sort: String) -> String:
	var n: String = Jeu.state.name if sort == "solo" else Mairie.island_name()
	return n.strip_edges().left(24)


func _heard(result: int, code: int, _headers: PackedStringArray, raw: PackedByteArray) -> void:
	busy = false
	var q := _what
	_what = []
	var d: Variant = JSON.parse_string(raw.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
	if d is not Dictionary:
		trouble = "Pas de réponse du classement. Vérifie internet, puis réessaie."
	elif d.has("refus"):
		trouble = {"nom": "Ce nom ne peut pas aller dans le classement. Change-le, et reviens.", "plus_tard": "Trop de demandes d'un coup : réessaie dans une minute."}.get(String(d.refus), "Le classement ne répond pas pour l'instant.")
	elif q.is_empty():
		pass
	elif q[0] in ["voir", "noter"]:
		trouble = ""
		lists[q[1]] = clean(d)
	elif q[0] == "oublie":
		lists.clear()
		if _queue.is_empty():
			_queue.append(["voir", "solo"])
	changed.emit()
	if code == 429:
		_queue.clear()
	_next()


static func clean(d: Dictionary) -> Dictionary:
	## Ce qui vient d'internet ne passe jamais tel quel : bons genres, bonnes tailles, et un nom qui convient.
	var one := func(l: Variant) -> Array:
		if l is not Array or l.size() != 6 or l[0] is not String or l[2] is not String:
			return []
		for k: int in [1, 3, 4, 5]:
			if l[k] is not float and l[k] is not int:
				return []
		var n := Protocole.text(l[2], 24)
		return [String(l[0]).left(24), clampi(int(l[1]), 1, 9999999), n if n != "" and Filtre.refuse(n) == "" else "Joueur", clampi(int(l[3]), 1, 9999), clampi(int(l[4]), 0, 100), clampi(int(l[5]), 0, 99999999)]
	var many := func(v: Variant, most: int) -> Array:
		return (v as Array).slice(0, most).map(one).filter(func(x: Array) -> bool: return not x.is_empty()) if v is Array else []
	var all: Variant = d.get("joueurs", 0)
	return {"joueurs": clampi(int(all), 0, 9999999) if all is float or all is int else 0, "tete": many.call(d.get("tete"), 100), "moi": one.call(d.get("moi")), "autour": many.call(d.get("autour"), 9)}


# --- au fil du jeu ----------------------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = RYTHME
	var k := kind()
	if not joined() or k == "" or not possible() or Jeu.guest():
		return
	if Avancement.points(Avancement.counts()) != int(_told.get(k, -1)):
		_ask(["noter", k])
