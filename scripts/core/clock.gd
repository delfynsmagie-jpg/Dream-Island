extends Node
## Temps du jeu : horloge accélérée (1 heure = 1 minute) ou synchronisée avec l'heure réelle.

signal new_day(day: int)

const SECONDS_PER_HOUR := 60.0

var hour := 8.0
var day := 1
var running := false
var shared := false                  ## des amis sont là : le temps ne s'arrête plus quand on ouvre un menu
var guided := false                  ## chez un ami : c'est son téléphone qui donne l'heure
## dans la grande ville, l'heure est la même pour tous les joueurs : elle se lit sur l'horloge du téléphone
var town := false
var own := 8.0                       ## pendant ce temps-là, l'heure de son île continue de son côté
var skew := 0.0                      ## écart avec l'horloge de l'hôte, en heures de jeu
var fixed := -1.0                    ## pour les essais : heure imposée en ville


static func world_hours() -> float:
	## Heures de jeu écoulées depuis toujours : tous les téléphones à l'heure comptent la même chose.
	return Time.get_unix_time_from_system() / SECONDS_PER_HOUR


func town_day() -> int:
	return int((world_hours() + skew - 5.0) / 24.0)


func enter_town() -> void:
	own = hour
	town = true
	skew = 0.0
	hour = fposmod(world_hours(), 24.0) if fixed < 0.0 else fixed


func leave_town() -> void:
	if town:
		town = false
		hour = own


func _process(delta: float) -> void:
	if town:
		if running or shared:
			var seen := hour
			hour = own                   # le temps de l'île passe aussi : son jour peut se lever pendant la visite
			_pass(delta)
			own = hour
			hour = seen
		hour = fposmod(world_hours() + skew, 24.0) if fixed < 0.0 else fixed
		return
	if guided or not running and not shared:
		return
	_pass(delta)


func _pass(delta: float) -> void:
	if Settings.get_v("clock_real"):
		var t := Time.get_datetime_dict_from_system()
		hour = t.hour + t.minute / 60.0 + t.second / 3600.0
		var d := _real_day()
		if d != int(Jeu.state.real_day):
			var first: bool = int(Jeu.state.real_day) == 0
			Jeu.state.real_day = d
			if not first:
				_next_day()
	else:
		advance(delta / SECONDS_PER_HOUR)


func advance(hours: float) -> void:
	var before := hour
	hour += hours
	while hour >= 24.0:
		hour -= 24.0
	# la journée du jeu commence à 5 h du matin : c'est là que l'île se renouvelle
	if (before < 5.0 and before + hours >= 5.0) or (before >= 5.0 and before + hours >= 29.0):
		_next_day()


func sleep_until(target: float) -> void:
	var d := fposmod(target - hour, 24.0)
	advance(d)
	hour = target


func _next_day() -> void:
	day += 1
	new_day.emit(day)


func _real_day() -> int:
	return int((Time.get_unix_time_from_system() + Time.get_time_zone_from_system().bias * 60 - 5 * 3600) / 86400.0)


func is_between(a: float, b: float) -> bool:
	return (hour >= a and hour < b) if a <= b else (hour >= a or hour < b)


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
	var h := int(hour)
	var m := int((hour - h) * 60.0)
	if not Settings.get_v("clock_real") or town:
		m -= m % 10
	return "%d:%02d" % [h, m]
