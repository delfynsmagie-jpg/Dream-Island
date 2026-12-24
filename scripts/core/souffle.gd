class_name Souffle
extends RefCounted
## Le chargement respire : les longs travaux rendent la main entre deux éléments, et l'écran reste animé au lieu de se figer.
## Dans une boucle : « if Souffle.due(): await Souffle.wait() ». En dehors d'un chargement, rien n'attend jamais : la fonction
## se termine d'une traite, comme avant.

const BUDGET := 9000                 ## microsecondes de travail avant de laisser passer une image

static var on := false
static var _t := 0


static func start() -> void:
	on = true
	_t = Time.get_ticks_usec()


static func stop() -> void:
	on = false


static func due() -> bool:
	return on and Time.get_ticks_usec() - _t > BUDGET


static func wait() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	_t = Time.get_ticks_usec()
