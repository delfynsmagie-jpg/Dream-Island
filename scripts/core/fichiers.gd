class_name Fichiers
extends RefCounted
## Enregistrer ou ouvrir un fichier avec la fenêtre du téléphone : le joueur choisit l'endroit, et le jeu
## n'a accès qu'à ce fichier-là. Sans cette fenêtre (certains ordinateurs), le fichier va dans les documents
## ou, à défaut, dans le dossier du jeu.


static func ready_() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)


static func save_as(name_: String, data: PackedByteArray, filter: String, done: Callable) -> void:
	## « done » reçoit un texte : « » si le joueur a renoncé, sinon ce qui s'est passé.
	if data.is_empty():
		done.call("Impossible de lire ce fichier")
		return
	if not ready_():
		for d: String in [OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), ProjectSettings.globalize_path("user://")]:
			if d != "" and write(d.path_join(name_), data):
				done.call("Enregistré dans " + d)
				return
		done.call("Impossible d'enregistrer ici")
		return
	DisplayServer.file_dialog_show("Enregistrer", "", name_, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray([filter]), func(ok: bool, paths: PackedStringArray, _k: int) -> void:
		if not ok or paths.is_empty():
			done.call("")
		else:
			done.call("Enregistré" if write(paths[0], data) else "Impossible d'enregistrer ici"))


static func write(p: String, data: PackedByteArray) -> bool:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(data)
	var ok := f.get_error() == OK
	f.close()
	return ok


static func open_one(filter: String, done: Callable) -> void:
	## « done » reçoit le contenu du fichier choisi, vide si le joueur a renoncé.
	if not ready_():
		done.call(PackedByteArray())
		return
	DisplayServer.file_dialog_show("Ouvrir", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray([filter]), func(ok: bool, paths: PackedStringArray, _k: int) -> void:
		var out := PackedByteArray()
		if ok and not paths.is_empty():
			var f := FileAccess.open(paths[0], FileAccess.READ)
			if f:
				out = f.get_buffer(mini(f.get_length(), 40_000_000))
				f.close()
		done.call(out))
