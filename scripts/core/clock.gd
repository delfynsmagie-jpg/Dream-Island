extends Node
## Temps du jeu : toujours l'heure du téléphone (28 décembre : « je veux que le jeu soit tout le temps en temps réel »). L'heure, la
## date, la saison, les magasins, les fêtes et la lumière de minuit suivent la vraie vie, sans aucun réglage. Un jour commence à 5 h.
## À côté, l'île a son propre souffle, le tour : toutes les trente minutes, à l'heure pile et à la demie, que l'on joue ou non, les
## arbres se regarnissent, le potager pousse, les poules pondent. Dormir offre un tour tout de suite.

signal renewed(tour: int, quiet: bool)       ## l'île vient de se renouveler ; « quiet » : un tour rattrapé au retour, que l'on n'annonce pas
signal dated(n: int)                 ## un nouveau jour vient de commencer

const TOUR := 30                     ## minutes entre deux renouvellements
const MORNING := 5                   ## le jour commence à cette heure-là
const CATCH := 8                     ## au retour, on rattrape au plus autant de tours : quatre heures, de quoi mûrir presque tout

var tour := 1                        ## tours vécus par cette île depuis son premier matin : c'est l'âge de tout ce qui y pousse
var beat := 0                        ## la dernière demi-heure du monde que cette île a comptée (0 : jamais)
var running := false                 ## faux pendant une page ou une petite scène : le tour attend qu'elle soit finie
var shared := false                  ## des amis sont là : rien n'attend
var guided := false                  ## chez un ami : c'est son téléphone qui compte les tours
var town := false                    ## dans la grande ville
var shift := 0.0                     ## écart avec l'horloge du téléphone, en secondes : celui de l'hôte, ou celui d'un essai
var base := 0.0                      ## pour les essais : une montre que l'on a réglée le reste en rentrant chez soi. Zéro dans le jeu
var skew := 0.0                      ## chez quelqu'un : le petit écart entre sa montre et la nôtre, pour ce qui bouge en même temps sur les deux écrans

## l'heure qu'il est, de 0 à 24. Dans le jeu, personne ne la règle : l'écrire ne sert qu'aux essais, qui reculent ou avancent la montre.
var hour: float:
	get:
		return _hour
	set(v):
		_wind(v)

var _hour := 8.0
var _bias := 0.0
var _look := 0.0


func _enter_tree() -> void:
	_read_zone()
	_hour = fposmod(now() / 3600.0, 24.0)


func _read_zone() -> void:
	_bias = Time.get_time_zone_from_system().bias * 60.0


# --- l'heure et la date -----------------------------------------------------------------------------------------------------------

func now() -> float:
	## Secondes écoulées depuis 1970, à l'heure d'ici.
	return Time.get_unix_time_from_system() + _bias + shift


func live() -> float:
	## L'instant partagé : le même, à une fraction de seconde près, sur tous les téléphones réunis ici (voir Ronde).
	return now() + skew


func tune(host: float) -> void:
	## Sa montre à lui, telle qu'elle nous arrive : toujours un peu en retard, du temps du voyage. La nouvelle la plus rapide est la plus juste.
	var d := host - now()
	if absf(d - skew) > 1.5:
		skew = d
	else:
		skew = lerpf(skew, d, 0.5 if d > skew else 0.004)


func world() -> float:
	## La même chose, mais pareille pour tout le monde : le souffle de l'île ne connaît ni les pays, ni l'heure d'été.
	return Time.get_unix_time_from_system() + shift


func today() -> int:
	## Numéro du jour, compté depuis 1970. Il change à 5 h : à deux heures du matin, on est encore la veille au soir.
	return floori((now() - MORNING * 3600.0) / 86400.0)


func civil() -> int:
	## Le jour écrit sur les calendriers : lui change à minuit, comme partout.
	return floori(now() / 86400.0)


func day_of(unix: int) -> int:
	## Numéro du jour d'un instant donné par l'horloge du téléphone.
	return floori((unix + _bias - MORNING * 3600.0) / 86400.0)


func date(n := -1) -> Dictionary:
	## {year, month, day, weekday} de ce jour-là ; aujourd'hui, si l'on ne dit rien.
	return Time.get_datetime_dict_from_unix_time((n if n >= 0 else today()) * 86400 + 43200)


func weekday(n := -1) -> int:
	## 1 pour lundi, 7 pour dimanche.
	return posmod((n if n >= 0 else today()) + 3, 7) + 1


func week(n := -1) -> int:
	## Numéro de la semaine, qui commence le lundi.
	return floori(((n if n >= 0 else today()) + 3) / 7.0)


func is_between(a: float, b: float) -> bool:
	return (_hour >= a and _hour < b) if a <= b else (_hour >= a or _hour < b)


func moment() -> String:
	if is_between(5.0, 7.5):
		return "aube"
	if is_between(7.5, 12.0):
		return "matin"
	if is_between(12.0, 18.0):
		return "apres_midi"
	if is_between(18.0, 21.0):
		return "soir"
	return "nuit"


func label() -> String:
	return "%d:%02d" % [int(_hour), int((_hour - int(_hour)) * 60.0)]


# --- le souffle de l'île -------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 30.0
		_read_zone()
	_hour = fposmod(now() / 3600.0, 24.0)
	if not guided and (running or shared):
		settle()


func settle() -> void:
	## Compte les demi-heures passées depuis la dernière fois, puis le jour, s'il a changé.
	var b := floori(world() / (TOUR * 60.0))
	if b != beat:
		var n := clampi(b - beat, 0, CATCH) if beat > 0 else 0
		beat = b
		for k in n:
			_renew(k < n - 1)
	var d := today()
	if d != int(Jeu.state.real_day):
		Jeu.state.real_day = d
		dated.emit(d)


func count() -> void:
	## La demi-heure en cours est déjà comptée : chez un ami, c'est lui qui l'a fait.
	beat = floori(world() / (TOUR * 60.0))


func rest() -> void:
	## Dormir : l'île en profite pour se renouveler. L'heure, elle, ne bouge pas.
	_renew(false)


func _renew(quiet: bool) -> void:
	tour += 1
	renewed.emit(tour, quiet)


func next_in(n := 1) -> int:
	## Minutes avant le n-ième renouvellement à venir.
	var left := TOUR - fposmod(world() / 60.0, TOUR)
	return maxi(1, ceili(left)) + (maxi(n, 1) - 1) * TOUR


func after(n := 1) -> String:
	## La même chose, en mots : « 12 minutes », « 1 h 12 ».
	return lasts(next_in(n))


static func lasts(minutes: int) -> String:
	if minutes < 60:
		return "%d minute%s" % [minutes, "s" if minutes > 1 else ""]
	return "%d h" % (minutes / 60) if minutes % 60 == 0 else "%d h %02d" % [minutes / 60, minutes % 60]


# --- à plusieurs, et pour les essais ------------------------------------------------------------------------------------------------------

const ECART := 3.5e7                   ## secondes : un peu plus d'un an

func follow(host: float) -> void:
	## Chez quelqu'un, tout le monde vit à la même heure : la sienne. « host » est son now() à lui.
	## Une montre peut être très en avance ou en retard sur l'autre : on se cale d'un seul coup, dans la limite d'un an.
	var d := host - now()
	if absf(d) > 2.0:
		shift = clampf(shift + d, -ECART, ECART)
		_hour = fposmod(now() / 3600.0, 24.0)
		skew = 0.0
	tune(host)


func home() -> void:
	## De retour chez soi, à l'heure de son téléphone.
	shift = base
	skew = 0.0
	_hour = fposmod(now() / 3600.0, 24.0)


func _wind(v: float) -> void:
	## Remonte la montre à cette heure-là, sans changer de jour : après minuit et avant 5 h, c'est encore la nuit d'aujourd'hui.
	var h := fposmod(v, 24.0)
	shift += today() * 86400.0 + (MORNING + fposmod(h - MORNING, 24.0)) * 3600.0 - now()
	_hour = h
	if not guided and not town:
		base = shift
	if beat > 0:
		count()                          # déplacer les aiguilles n'est pas laisser passer le temps
