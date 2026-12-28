class_name MiseAJour
extends Node
## Une version plus récente est-elle sortie ? Une question à GitHub, sur l'écran titre, quelques fois par jour au plus.
## Rien n'est envoyé sur le joueur, et rien ne s'installe tout seul d'ici : le bouton ouvre le navigateur, et la nouvelle
## version s'installe par-dessus l'ancienne, avec la partie en cours.

signal answered(ok: bool)            ## la réponse est là (faux : pas de réseau, ou réponse incompréhensible)

const DEPOT := "delfynsmagie-jpg/Dream-Island"
const FICHIER := "island-crossing.apk"      ## ancien nom du jeu : les versions déjà installées cherchent ce fichier-là, il ne change pas
const EVERY := 6 * 3600              ## secondes entre deux questions
const PATIENCE := 10.0

static var source := "https://github.com/%s/releases/latest" % DEPOT      ## les essais mettent la leur
static var forced := false           ## essais : comme sur un téléphone Android

var busy := false
var _http: HTTPRequest


static func possible() -> bool:
	## Sur l'APK donnée de la main à la main. Avec Google Play, c'est le magasin qui met à jour.
	return (OS.get_name() == "Android" or forced) and not OS.has_feature("magasin")


static func mine() -> String:
	return String(ProjectSettings.get_setting("application/config/version"))


static func newer(a: String, b: String) -> bool:
	## Vrai si la version a est plus récente que b, nombre par nombre : 0.8.0.9 vient avant 0.8.0.10.
	var x := a.split(".")
	var y := b.split(".")
	for k in 4:
		var m := int(x[k]) if k < x.size() else 0
		var n := int(y[k]) if k < y.size() else 0
		if m != n:
			return m > n
	return false


static func known() -> String:
	## Version plus récente que la nôtre déjà repérée, ou « ».
	var v: String = Settings.get_v("version_vue")
	return v if possible() and Settings.get_v("nouveautes") and v != "" and newer(v, mine()) else ""


static func short(v: String) -> String:
	## Le quatrième nombre n'intéresse que les curieux, sauf s'il est le seul à changer.
	var p := v.split(".")
	return ".".join(p.slice(0, 3)) if p.slice(0, 3) != mine().split(".").slice(0, 3) else v


static func address(v: String) -> String:
	## Toujours notre dépôt, jamais une adresse reçue du réseau.
	return "https://github.com/%s/releases/download/v%s/%s" % [DEPOT, v, FICHIER]


static func read(headers: PackedStringArray) -> String:
	## Numéro de version dans la réponse de GitHub (« Location: …/releases/tag/v0.8.0.31 »), ou « » si ce n'en est pas une.
	var re := RegEx.create_from_string("^/releases/tag/v([0-9]{1,4}(?:\\.[0-9]{1,6}){2,3})$")
	for h: String in headers:
		if not h.to_lower().begins_with("location:"):
			continue
		var to := h.substr(9).strip_edges()
		var home := source.trim_suffix("/releases/latest")
		if to.to_lower().begins_with(home.to_lower() + "/"):
			var m := re.search(to.substr(home.length()))
			return m.get_string(1) if m else ""
	return ""


func due() -> bool:
	return possible() and Settings.get_v("nouveautes") and absf(Time.get_unix_time_from_system() - float(Settings.get_v("version_quand"))) > EVERY


func ask() -> void:
	## Pose la question ; la réponse arrive par « answered », et « known » dit ce qu'il faut en faire.
	if busy or not possible():
		return
	busy = true
	if _http == null:
		_http = HTTPRequest.new()
		_http.timeout = PATIENCE
		_http.max_redirects = 0          # l'adresse de renvoi suffit : elle porte le numéro
		_http.body_size_limit = 65536
		_http.request_completed.connect(_heard)
		add_child(_http)
	if _http.request(source, ["User-Agent: WorldOfLivingLands/%s" % mine()], HTTPClient.METHOD_HEAD) != OK:
		busy = false
		answered.emit.call_deferred(false)


func _heard(_result: int, code: int, headers: PackedStringArray, _body: PackedByteArray) -> void:
	busy = false
	var v := read(headers) if code in [301, 302, 303, 307, 308] else ""
	if v == "":
		answered.emit(false)
		return
	Settings.set_v("version_quand", Time.get_unix_time_from_system())
	Settings.set_v("version_vue", v)
	answered.emit(true)


static func open_download() -> void:
	OS.shell_open(address(known()))
