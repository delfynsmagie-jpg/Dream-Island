class_name Navigateur
extends RefCounted
## Le jeu ouvert dans un navigateur, sur iPhone par exemple. Ce qu'un téléphone fait tout seul pour une application passe ici par
## la page qui contient le jeu (outils_web/page.html) : le clavier, les fichiers, l'enregistrement quand on change d'appli.
##
## Une partie est gardée deux fois : dans le dossier du jeu, que le navigateur n'écrit qu'un peu plus tard, et dans une petite
## réserve qui s'écrit aussitôt, même quand la page se ferme.

static var _keep := {}               ## rappels donnés à la page : oubliés d'ici, ils ne sonneraient plus


static func on() -> bool:
	return OS.has_feature("web")


static func _js() -> Object:
	return Engine.get_singleton("JavaScriptBridge") if on() else null


static func page() -> Object:
	## Ce que la page sait faire pour nous, ou rien hors d'un navigateur.
	var js := _js()
	return js.call("get_interface", "ile") if js else null


static func _callback(key: String, f: Callable) -> Object:
	_keep[key] = _js().call("create_callback", f)
	return _keep[key]


static func start(main: Node) -> void:
	## Le jeu est prêt : la page efface son écran d'attente et nous préviendra quand elle se cache.
	var p := page()
	if p == null:
		return
	p.set("cachee", _callback("cachee", func(_a: Array) -> void: main.call("save")))
	if DisplayServer.is_touchscreen_available():
		main.get_viewport().gui_focus_changed.connect(_on_focus)
	p.call("prete")
	speak(String(Settings.get_v("langue")))


static func speak(code: String) -> void:
	## La page parlera la même langue que le jeu, la prochaine fois qu'elle s'ouvrira.
	var p := page()
	if p != null:
		p.call("garde", "langue", code)


# --- écrire ----------------------------------------------------------------------------------------------------------------------

static func _on_focus(c: Control) -> void:
	if c is LineEdit and (c as LineEdit).editable:
		_write.call_deferred(c)


static func _write(l: LineEdit) -> void:
	## Un navigateur n'ouvre le clavier du téléphone que dans sa propre fenêtre : on y écrit, puis le texte revient dans le jeu.
	if not is_instance_valid(l) or not l.has_focus():
		return
	var cb := _callback("texte", func(a: Array) -> void:
		if not is_instance_valid(l):
			return
		if a.size() > 0 and a[0] is String:
			l.text = String(a[0]).left(l.max_length) if l.max_length > 0 else String(a[0])
			l.text_changed.emit(l.text)
		l.release_focus())
	page().call("demande", Langue.t(l.placeholder_text if l.placeholder_text != "" else "Écris ici"), l.text, l.max_length, cb)


# --- fichiers ---------------------------------------------------------------------------------------------------------------------

static func save_file(nom: String, data: PackedByteArray, mime: String) -> void:
	## Le navigateur propose lui-même où garder le fichier.
	page().call("remets", nom, Marshalls.raw_to_base64(data), mime)


static func open_file(titre: String, done: Callable) -> void:
	## « done » reçoit le contenu du fichier choisi, vide si le joueur a renoncé.
	page().call("fichier", Langue.t(titre), _callback("fichier", func(a: Array) -> void:
		var js := _js()
		var b := PackedByteArray()
		if a.size() > 0 and a[0] is Object and js.call("is_js_buffer", a[0]):
			b = js.call("js_buffer_to_packed_byte_array", a[0])
		if done.is_valid():
			done.call(b)))


# --- réserve qui s'écrit tout de suite ------------------------------------------------------------------------------------------------

static func keep(nom: String, text: String) -> void:
	var p := page()
	if p:
		p.call("garde", nom, text)


static func kept(nom: String) -> String:
	var p := page()
	var r: Variant = p.call("gardee", nom) if p else null
	return r if r is String else ""


static func forget(nom: String) -> void:
	var p := page()
	if p:
		p.call("oublie", nom)
