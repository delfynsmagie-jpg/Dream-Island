class_name Cadres
extends RefCounted
## Les photos que l'on encadre : quel cadre montre quelle photo de l'album. Tout reste sur ce téléphone. Une photo ne part jamais chez les
## autres : chez un ami, son cadre montre l'image d'origine, et il en est de même chez nous pour lui.

const PRIX := {"cadre_photo": 350, "cadre_pied": 600}
const SOUVENIR := "res://assets/textures/photo_souvenir.png"


static func store() -> Dictionary:
	return Jeu.state.get_or_add("cadres", {"m": {}, "file": [], "derniere": ""})


static func photo_of(pose: String) -> String:
	## La photo de ce cadre, ou « » pour l'image d'origine. Un cadre que l'on vient de poser prend la photo choisie au studio.
	if Jeu.guest() or pose == "":
		return ""
	var s := store()
	if not s.m.has(pose):
		tidy()
		if not s.file.is_empty():
			s.m[pose] = s.file.pop_front()
	var n := String(s.m.get(pose, ""))
	return n if n != "" and FileAccess.file_exists("%s/%s" % [Album.DOSSIER, n]) else ""


static func set_photo(pose: String, n: String) -> void:
	store().m[pose] = n


static func order(id: String, n: String) -> void:
	## Au studio : cette photo, dans ce cadre. Il part dans la réserve, avec les meubles.
	store().file.append(n)
	Jeu.add_item(id, 1, true)
	Jeu.stat("cadres")


static func tidy() -> void:
	## Un cadre repris dans le sac garde sa photo : elle attend le prochain que l'on posera.
	if Jeu.guest() or not Jeu.state.has("cadres"):
		return
	var s := store()
	for pose: String in s.m.keys():
		if Jeu.monde.poses.has(pose) or Jeu.monde.maison.pieces.values().any(func(p: Dictionary) -> bool: return p.get("poses", {}).has(pose)) or Jeu.state.get("appart", {}).get("poses", {}).has(pose):
			continue
		if s.m[pose] != "" and s.m[pose] not in s.file and s.file.size() < 30:
			s.file.append(s.m[pose])
		s.m.erase(pose)


static func quad(item: String, pose: String) -> MeshInstance3D:
	## La photo, tendue dans la fenêtre du cadre, recadrée pour la remplir.
	var d: Dictionary = Db.items[item].photo
	var n := photo_of(pose)
	var t: Texture2D = Album.texture(n, true) if n != "" else null
	if t == null:
		t = load(SOUVENIR)
	var mi := MeshInstance3D.new()
	mi.name = "Photo"
	mi.set_meta("photo", n)
	var w: float = d.t[0]
	var h: float = d.t[1]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := (float(t.get_width()) / t.get_height()) / (w / h)
	var u := 0.5 * minf(1.0, 1.0 / k)
	var v := 0.5 * minf(1.0, k)
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		st.set_normal(Vector3.BACK)
		st.set_uv(Vector2(0.5 + c.x * u, 0.5 - c.y * v))
		st.add_vertex(Vector3(c.x * w * 0.5, c.y * h * 0.5, 0))
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.add_index(i)
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.emission_enabled = true            # une photo se regarde même le soir
	m.emission_texture = t
	m.emission_energy_multiplier = 0.22
	mi.material_override = m
	mi.position = Vector3(d.o[0], d.o[1], d.o[2])
	mi.rotation.x = deg_to_rad(float(d.get("inc", 0.0)))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | 2
	mi.visibility_range_end = 40.0
	return mi
