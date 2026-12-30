class_name Caisse
extends Node
## Le paiement, d'un bout à l'autre. Ce téléphone ne décide de rien : Google encaisse, le serveur du jeu demande à Google si c'est
## vrai, il signe un reçu, et ce reçu seul donne l'article (voir Galerie et serveur/src/galerie.js).
##
## Le module de paiement de Google n'est que dans la version du Google Play. Ailleurs (APK de GitHub, iPhone), la Galerie se visite et
## s'essaie, et le bouton dit « Bientôt ». Rien n'est jamais acheté pour de faux.

signal changed                       ## la caisse s'ouvre ou se ferme, un prix ou un reçu est arrivé
signal said(text: String, good: bool)      ## quelque chose à dire au joueur
signal bought(article: String)       ## payé, vérifié, à nous

enum Etat { ABSENTE, FERMEE, HORS_LIGNE, OUVRE, PRETE }

const MODULE := "GodotGooglePlayBilling"
const PATIENCE := 15.0
const REPRISES := [20.0, 60.0, 180.0, 600.0]      ## secondes avant de redemander au serveur, quand il n'a pas pu répondre
const MOTS := {                      ## ce que Google répond, en clair
	1: "Achat annulé. Rien n'a été payé.",
	2: "Pas de réseau : rien n'a été payé. Réessaie un peu plus tard.",
	3: "Google Play ne permet pas d'acheter sur ce téléphone. Rien n'a été payé.",
	4: "Cet article n'est pas encore en vente. Rien n'a été payé.",
	12: "Pas de réseau : rien n'a été payé. Réessaie un peu plus tard.",
	-1: "Google Play s'est endormi : rien n'a été payé. Réessaie.",
}
const PAYE := 1
const ATTENTE := 2

static var store: Object = null      ## essais seulement : un faux magasin, qui parle comme le vrai
static var server := ""              ## essais seulement : l'adresse d'un serveur sur cet ordinateur

var state := Etat.ABSENTE
var busy := ""                       ## l'article que l'on est en train d'acheter
var waiting := {}                    ## article -> paiement commencé chez Google, pas encore fini (carte en espèces, accord d'un parent)
var _play: Object
var _todo: Array = []                ## achats à montrer au serveur : [article, jeton]
var _seen := {}                      ## jetons déjà réglés depuis le lancement
var _http: HTTPRequest
var _asking := ""                    ## ce que l'on demande au serveur en ce moment
var _again := 0.0
var _tries := 0
var _want := ""                      ## l'article dont on attend le prix avant d'ouvrir la fenêtre de Google
var _restoring := false
var _fresh := false                  ## le reçu a été redemandé depuis le lancement


static func possible() -> bool:
	return store != null or Engine.has_singleton(MODULE)


static func base() -> String:
	return server if server != "" else Relais.base().replace("wss://", "https://").replace("ws://", "http://")


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = PATIENCE
	_http.max_redirects = 0
	_http.body_size_limit = 262144
	_http.request_completed.connect(_heard)
	add_child(_http)


func start() -> void:
	## Ouvre la caisse : en entrant dans la Galerie, et au lancement s'il reste un achat à finir.
	if not possible():
		_state(Etat.ABSENTE)
		return
	if Galerie.server_key() == "" or base() == "":
		_state(Etat.FERMEE)
		return
	if state in [Etat.PRETE, Etat.OUVRE]:
		return
	_state(Etat.OUVRE)
	_ask("etat", "/galerie", null)


func _state(e: Etat) -> void:
	if state != e:
		state = e
		changed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and state == Etat.PRETE and _play != null:
		_play.queryPurchases("inapp", false)      # un paiement a pu finir pendant que le jeu dormait


# --- Google Play ---------------------------------------------------------------------------------------------------------------

func _connect_store() -> void:
	if _play == null:
		_play = store if store != null else Engine.get_singleton(MODULE)
		_play.initPlugin()
		_play.connect("connected", _on_connected)
		_play.connect("disconnected", _on_lost.bind(-1, ""))
		_play.connect("connect_error", _on_lost)
		_play.connect("query_product_details_response", _on_prices)
		_play.connect("query_purchases_response", _on_purchases)
		_play.connect("on_purchase_updated", _on_updated)
	if _play.isReady():
		_on_connected()
	else:
		_play.startConnection()


func _on_connected() -> void:
	_play.setObfuscatedAccountId(Galerie.number())
	_state(Etat.PRETE)
	_play.queryProductDetails(PackedStringArray(Galerie.all().map(func(a: Dictionary) -> String: return a.id)), "inapp")
	_play.queryPurchases("inapp", false)


func _on_lost(_code: int, _why: String) -> void:
	_state(Etat.HORS_LIGNE)
	if busy != "":
		_stop(MOTS[-1])


func _on_prices(r: Dictionary) -> void:
	if int(r.get("response_code", 6)) == 0:
		for d: Dictionary in r.get("product_details", []):
			var offers: Variant = d.get("one_time_purchase_offer_details_list")
			if offers is Array and not offers.is_empty():
				Galerie.prices[String(d.product_id)] = String(offers[0].formatted_price)
		changed.emit()
	if _want == "":
		return
	var id := _want
	_want = ""
	if int(r.get("response_code", 6)) != 0 or not r.get("product_details", []).any(func(d: Dictionary) -> bool: return d.product_id == id):
		_stop(MOTS.get(int(r.get("response_code", 6)), MOTS[4]))
		return
	var a: Dictionary = _play.purchase(id, "", "", false)
	var code := int(a.get("response_code", 0))
	if code != 0:
		_refused(code)


func on_sale(id: String) -> bool:
	return state == Etat.PRETE and Galerie.prices.has(id)


func buy(id: String) -> void:
	## Ouvre la fenêtre de paiement de Google. À n'appeler qu'après l'accord du joueur, et du parent s'il y a un code.
	if state != Etat.PRETE or busy != "" or Galerie.fiche(id).is_empty() or Galerie.paid(id):
		return
	busy = id
	changed.emit()
	_want = id                           # le prix se redemande juste avant : c'est ce que Google attend, et c'est le bon
	_play.queryProductDetails(PackedStringArray([id]), "inapp")


func _refused(code: int) -> void:
	if code == 7:
		_play.queryPurchases("inapp", false)      # déjà payé, mais pas encore livré : on finit le travail
		_stop("Tu l'as déjà payé : il arrive.")
		return
	_stop(MOTS.get(code, "Google Play n'a pas pu finir. Rien n'a été payé."))


func _stop(text: String) -> void:
	busy = ""
	_want = ""
	said.emit(text, false)
	changed.emit()


func _on_updated(r: Dictionary) -> void:
	var code := int(r.get("response_code", 6))
	if code != 0:
		_refused(code)
		return
	_sort(r.get("purchases", []))


func _on_purchases(r: Dictionary) -> void:
	if int(r.get("response_code", 6)) != 0:
		if _restoring:
			_restoring = false
			said.emit("Google Play ne répond pas. Réessaie un peu plus tard.", false)
		return
	waiting.clear()
	_sort(r.get("purchases", []))
	if _todo.is_empty() and (_restoring or not _fresh and not Galerie.history().is_empty()):
		_fresh = _ask("recu", "/galerie/recu", {"secret": Galerie.secret()})      # un remboursement se voit là


func _sort(list: Array) -> void:
	## Payé : au serveur de vérifier. En attente chez Google : on ne donne rien, et on le dit.
	for p: Dictionary in list:
		var token := String(p.get("purchase_token", ""))
		for id: String in p.get("product_ids", []):
			if Galerie.fiche(id).is_empty() or token == "":
				continue
			match int(p.get("purchase_state", 0)):
				PAYE:
					waiting.erase(id)
					if not _seen.has(token) and not _todo.any(func(t: Array) -> bool: return t[1] == token):
						_todo.append([id, token])
				ATTENTE:
					waiting[id] = true
					if busy == id:
						busy = ""
						said.emit("Ton paiement n'est pas encore fini. Dès qu'il l'est, l'article arrive tout seul.", true)
	changed.emit()
	_next()


# --- le serveur du jeu -----------------------------------------------------------------------------------------------------------

func _ask(what: String, path: String, body: Variant) -> bool:
	if _asking != "":
		return false
	_asking = what
	var e := OK
	if body == null:
		e = _http.request(base() + path)
	else:
		e = _http.request(base() + path, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if e != OK:
		_heard.call_deferred(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	return true


func _next() -> void:
	if _todo.is_empty() or _asking != "" or _again > 0.0:
		return
	_ask("valider", "/galerie/valider", {"secret": Galerie.secret(), "article": _todo[0][0], "jeton": _todo[0][1]})


func _heard(result: int, code: int, _headers: PackedStringArray, raw: PackedByteArray) -> void:
	var what := _asking
	_asking = ""
	var d: Variant = Galerie._json(raw.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
	if not d is Dictionary:
		d = {"refus": "plus_tard"}
	match what:
		"etat":
			if not d.has("ouverte"):
				_state(Etat.HORS_LIGNE)
			elif not d.ouverte or String(d.get("cle", "")).strip_edges() != Galerie.server_key().strip_edges():
				_state(Etat.FERMEE)       # une autre clé que la nôtre : ce n'est pas notre serveur, ou il n'est pas prêt
			else:
				_connect_store()
		"valider":
			_judged(d, code)
		"recu":
			var good: bool = d.has("recu") and Galerie.accept(String(d.recu), String(d.get("signature", "")))
			if _restoring:
				_restoring = false
				said.emit(_found() if good else "Le serveur du jeu ne répond pas. Tes achats ne sont pas perdus : réessaie plus tard.", good)
			changed.emit()


func _judged(d: Dictionary, _code: int) -> void:
	## Le verdict du serveur sur le premier achat de la file.
	if _todo.is_empty():
		return
	var id: String = _todo[0][0]
	var token: String = _todo[0][1]
	if d.has("recu") and Galerie.accept(String(d.recu), String(d.get("signature", ""))):
		_todo.pop_front()
		_seen[token] = true
		_tries = 0
		if Galerie.fiche(id).has("piecettes"):
			_play.consumePurchase(token)      # le serveur l'a déjà dit à Google ; ceci prévient le téléphone, et le pack se rachète
		if busy == id:
			busy = ""
		bought.emit(id)
	elif String(d.get("refus", "plus_tard")) in ["plus_tard", "fermee"] or d.has("recu"):
		# pas de réponse, ou une réponse qui ne vient pas de lui : l'achat reste chez Google, on redemandera
		_again = REPRISES[mini(_tries, REPRISES.size() - 1)]
		_tries += 1
		if busy == id:
			busy = ""
			said.emit("C'est payé. Le serveur du jeu ne répond pas encore : l'article arrivera tout seul, même si tu fermes le jeu.", true)
	elif d.get("attente", false):
		_todo.pop_front()
		waiting[id] = true
		if busy == id:
			busy = ""
			said.emit("Ton paiement n'est pas encore fini. Dès qu'il l'est, l'article arrive tout seul.", true)
	else:
		_todo.pop_front()
		_seen[token] = true
		if busy == id:
			busy = ""
			said.emit({"annule": "Cet achat a été annulé ou remboursé.", "autre": "Ce pack a déjà été versé sur un autre téléphone."}.get(String(d.refus), "Google ne reconnaît pas cet achat."), false)
	if _todo.is_empty() and _restoring:
		_ask("recu", "/galerie/recu", {"secret": Galerie.secret()})
	changed.emit()
	_next()


func restore() -> void:
	## « Retrouver mes achats » : nouveau téléphone, jeu réinstallé.
	if state != Etat.PRETE or _restoring:
		return
	_restoring = true
	_again = 0.0
	_seen.clear()
	_play.queryPurchases("inapp", false)


func _found() -> String:
	var n := Galerie.history().filter(func(h: Array) -> bool: return h[3] == "paye" and not Galerie.fiche(h[1]).has("piecettes")).size()
	return "Aucun achat à retrouver." if n == 0 else "Un article retrouvé." if n == 1 else "%d articles retrouvés." % n


func _process(delta: float) -> void:
	if _again > 0.0:
		_again -= delta
		if _again <= 0.0:
			_next()
