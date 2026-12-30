class_name FauxMagasin
extends Node
## Essais seulement (ce dossier ne part pas dans le jeu) : un faux magasin qui parle comme le module de Google Play. Il ne vend rien et
## n'encaisse rien. Avec un faux Google (serveur/essai/galerie.mjs --garder), il permet d'essayer toute la chaîne.

signal connected
signal disconnected
signal connect_error(code: int, why: String)
signal query_product_details_response(r: Dictionary)
signal query_purchases_response(r: Dictionary)
signal on_purchase_updated(r: Dictionary)
signal consume_purchase_response(r: Dictionary)
signal acknowledge_purchase_response(r: Dictionary)

var google := ""                     ## adresse du faux Google, ou « » : les achats ne s'inscrivent nulle part
var next := "paye"                   ## ce que fera le prochain achat : paye, attente, annule, refuse
var missing := []                    ## articles que ce magasin ne connaît pas
var delay := 0.05
var list := {}                       ## jeton -> achat encore chez Google (un pack consommé n'y est plus)
var account := ""
var asked: PackedStringArray = []
var _ready_ := false
var _known: PackedStringArray = []


func initPlugin() -> void:
	pass


func startConnection() -> void:
	await get_tree().create_timer(delay).timeout
	_ready_ = true
	connected.emit()


func endConnection() -> void:
	_ready_ = false


func isReady() -> bool:
	return _ready_


func setObfuscatedAccountId(id: String) -> void:
	account = id


func queryProductDetails(ids: PackedStringArray, _type: String) -> void:
	asked = ids
	await get_tree().create_timer(delay).timeout
	var out := []
	_known = []
	for id in ids:
		if id not in missing:
			_known.append(id)            # comme le vrai : seule la dernière question compte
			out.append({"product_id": id, "title": id, "one_time_purchase_offer_details_list": [{"formatted_price": Galerie.euros(int(Galerie.fiche(id).cents)), "price_amount_micros": int(Galerie.fiche(id).cents) * 10000, "price_currency_code": "EUR"}]})
	query_product_details_response.emit({"response_code": 0, "debug_message": "", "product_details": out, "unfetched_products": []})


func queryPurchases(_type: String, _all: bool) -> void:
	await get_tree().create_timer(delay).timeout
	query_purchases_response.emit({"response_code": 0, "debug_message": "", "purchases": list.values()})


func purchase(id: String, _option: String, _offer: String, _personal: bool) -> Dictionary:
	if id not in _known:
		return {"response_code": 5, "debug_message": "productId not found!"}
	if next == "refuse":
		return {"response_code": 3, "debug_message": ""}
	_pay(id)
	return {"response_code": 0, "debug_message": ""}


func _pay(id: String) -> void:
	await get_tree().create_timer(delay).timeout
	if next == "annule":
		on_purchase_updated.emit({"response_code": 1, "debug_message": ""})
		return
	var token := "essai.AO-%s" % Crypto.new().generate_random_bytes(40).hex_encode()
	await tell({"article": id, "jeton": token, "compte": account, "etat": 2 if next == "attente" else 0})
	list[token] = {"order_id": "GPA.%d" % randi(), "purchase_token": token, "package_name": "com.delfynsmagie.ile", "purchase_state": 2 if next == "attente" else 1, "purchase_time": int(Time.get_unix_time_from_system() * 1000.0),
		"product_ids": PackedStringArray([id]), "quantity": 1, "is_acknowledged": false, "signature": "", "original_json": ""}
	on_purchase_updated.emit({"response_code": 0, "debug_message": "", "purchases": [list[token]]})


func finish() -> void:
	## Le paiement en attente se termine : quelqu'un a payé à la caisse d'un magasin.
	for t: String in list:
		if int(list[t].purchase_state) == 2:
			await tell({"article": list[t].product_ids[0], "jeton": t, "etat": 0})
			list[t].purchase_state = 1


func tell(d: Dictionary) -> Dictionary:
	if google == "":
		return {}
	var h := HTTPRequest.new()
	add_child(h)
	h.request(google + "/essai/achat", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(d))
	var r: Array = await h.request_completed
	h.queue_free()
	var v: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	return v if v is Dictionary else {}


func consumePurchase(token: String) -> void:
	await get_tree().create_timer(delay).timeout
	list.erase(token)
	consume_purchase_response.emit({"response_code": 0, "debug_message": "", "token": token})


func acknowledgePurchase(token: String) -> void:
	acknowledge_purchase_response.emit({"response_code": 0, "debug_message": "", "token": token})
