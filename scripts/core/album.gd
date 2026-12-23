class_name Album
extends RefCounted
## Photos prises dans le jeu. Elles restent sur le téléphone ; le joueur peut en copier une où il veut.

const DOSSIER := "user://photos"
const MINI := "user://photos/mini"
const PLACE := 80                    ## au-delà, on demande de faire un peu de tri
const COTE := 1920                   ## plus grand côté d'une photo gardée


static func all() -> PackedStringArray:
	## Noms des photos, la plus récente d'abord.
	var out := PackedStringArray()
	if DirAccess.dir_exists_absolute(DOSSIER):
		for f in DirAccess.get_files_at(DOSSIER):
			if f.ends_with(".jpg"):
				out.append(f)
	out.sort()
	out.reverse()
	return out


static func full() -> bool:
	return all().size() >= PLACE


static func add(im: Image) -> String:
	## Garde une photo et sa vignette. Rend son nom, ou « » si le téléphone n'a plus de place.
	DirAccess.make_dir_recursive_absolute(MINI)
	var t := Time.get_datetime_dict_from_system()
	var n := "ile_%04d%02d%02d_%02d%02d%02d" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	var k := 1
	while FileAccess.file_exists("%s/%s.jpg" % [DOSSIER, n]):
		k += 1
		n = n.get_slice("-", 0) + "-%d" % k
	im.convert(Image.FORMAT_RGB8)
	var big := maxi(im.get_width(), im.get_height())
	if big > COTE:
		im.resize(im.get_width() * COTE / big, im.get_height() * COTE / big, Image.INTERPOLATE_LANCZOS)
	if im.save_jpg("%s/%s.jpg" % [DOSSIER, n], 0.92) != OK:
		return ""
	var small := im.duplicate() as Image
	small.resize(360, maxi(1, 360 * im.get_height() / im.get_width()), Image.INTERPOLATE_LANCZOS)
	small.save_jpg("%s/%s.jpg" % [MINI, n], 0.85)
	return n + ".jpg"


static func remove(n: String) -> void:
	for d in [DOSSIER, MINI]:
		if FileAccess.file_exists("%s/%s" % [d, n]):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%s" % [d, n]))


static func texture(n: String, small: bool) -> Texture2D:
	var p := "%s/%s" % [MINI if small else DOSSIER, n]
	if small and not FileAccess.file_exists(p):
		p = "%s/%s" % [DOSSIER, n]
	var im := Image.new()
	if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(p)) != OK:
		return null
	return ImageTexture.create_from_image(im)


static func when(n: String) -> String:
	## « 23/12/2026, 14:05 », d'après le nom de la photo.
	var a := n.trim_suffix(".jpg").get_slice("-", 0).split("_")
	if a.size() != 3 or a[1].length() != 8 or a[2].length() != 6:
		return ""
	return "%s/%s/%s, %s:%s" % [a[1].substr(6, 2), a[1].substr(4, 2), a[1].left(4), a[2].left(2), a[2].substr(2, 2)]


static func copy_out(n: String, done: Callable) -> void:
	## Copie la photo hors du jeu, à l'endroit choisi par le joueur. Aucune autorisation n'est nécessaire.
	Fichiers.save_as(n, FileAccess.get_file_as_bytes("%s/%s" % [DOSSIER, n]), "*.jpg;Photo;image/jpeg", done)
