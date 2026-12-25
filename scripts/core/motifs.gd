class_name Motifs
extends RefCounted
## Les dessins du joueur : seize cases sur seize, une palette de quinze couleurs, et du vide. Un dessin tient en 257 lettres :
## la palette, puis les cases, ligne par ligne. Il se peint dans le carnet à dessin, se porte sur le tee-shirt à dessin, et se
## pose sur un tapis, un tableau, un drapeau, un chevalet ou un mur. Les amis d'une île les voient, si leurs parents le
## veulent bien ; en ville, jamais.

const N := 16
const LEN := 1 + N * N
const TEE := "tee_motif"
const NAME_MAX := 16
const KEEP := 60                     ## images gardées en mémoire
const WALL := 0.46                   ## côté du dessin répété sur un mur, en mètres

static var _tex := {}
static var _form: RegEx


# --- le carnet ------------------------------------------------------------------------------------------------------------

static func store() -> Dictionary:
	return Jeu.state.get_or_add("motifs", {"liste": [], "choix": 0})


static func all() -> Array:
	return store().liste


static func reached() -> bool:
	return Jeu.open("motifs") or not all().is_empty()


static func places() -> int:
	## Dessins que l'on peut garder, selon le niveau.
	if Jeu.creative():
		return int(Db.motifs.places[-1][1])
	var n := 0
	for p: Array in Db.motifs.places:
		if Jeu.level() >= int(p[0]):
			n = int(p[1])
	return maxi(n, all().size())


static func next_place() -> Array:
	## [niveau, places] du prochain agrandissement du carnet, ou [].
	for p: Array in Db.motifs.places:
		if Jeu.level() < int(p[0]) and not Jeu.creative():
			return p
	return []


static func palette_open(k: int) -> bool:
	return k >= 0 and k < Db.motifs.palettes.size() and (Jeu.creative() or Jeu.level() >= int(Db.motifs.palettes[k].niv))


static func colors(k: int) -> Array:
	return Db.motifs.palettes[clampi(k, 0, Db.motifs.palettes.size() - 1)].c


static func current() -> Dictionary:
	## Le dessin choisi dans le carnet, {} s'il est vide.
	var l := all()
	return l[clampi(int(store().choix), 0, l.size() - 1)] if not l.is_empty() else {}


static func code_now() -> String:
	return String(current().get("d", Db.motifs.modeles[0].d))


static func keep(rank: int, name_: String, code: String) -> int:
	## Enregistre un dessin : nouveau si « rank » vaut -1. Rend son rang, -1 s'il n'y a plus de place ou s'il est abîmé.
	if not valid(code):
		return -1
	var l := all()
	var r := {"n": name_.strip_edges().left(NAME_MAX), "d": code}
	if rank >= 0 and rank < l.size():
		l[rank] = r
	else:
		if l.size() >= places():
			return -1
		l.append(r)
		rank = l.size() - 1
	store()["choix"] = rank
	return rank


static func forget(rank: int) -> void:
	if rank >= 0 and rank < all().size():
		all().remove_at(rank)
		store()["choix"] = clampi(int(store().choix), 0, maxi(0, all().size() - 1))


static func free_name() -> String:
	## « Dessin 3 » : un nom tout prêt, qui n'existe pas encore.
	var k := all().size() + 1
	while all().any(func(m: Dictionary) -> bool: return m.n == "Dessin %d" % k):
		k += 1
	return "Dessin %d" % k


static func name_error(t: String) -> String:
	if t.strip_edges() == "":
		return "Il lui faut un nom."
	if t.strip_edges().length() > NAME_MAX:
		return "C'est un peu long : %d lettres au plus." % NAME_MAX
	return "Ce nom-là ne passe pas. Essaies-en un autre." if Filtre.refuse(t) != "" else ""


# --- le code d'un dessin ------------------------------------------------------------------------------------------------------

static func valid(code: String) -> bool:
	if _form == null:
		_form = RegEx.create_from_string("^[0-9a-f]{%d}$" % LEN)
	return code.length() == LEN and _form.search(code) != null and code.left(1).hex_to_int() < Db.motifs.palettes.size()


static func clean(v: Variant) -> String:
	## Un dessin reçu d'un autre téléphone : exactement la bonne forme, ou rien.
	return v if v is String and (v as String).length() == LEN and valid(v) else ""


static func blank(palette := 0) -> String:
	return "%x" % palette + "0".repeat(N * N)


static func palette_of(code: String) -> int:
	return code.left(1).hex_to_int()


static func cell(code: String, x: int, y: int) -> int:
	return code.substr(1 + y * N + x, 1).hex_to_int()


static func is_empty(code: String) -> bool:
	return code.substr(1).count("0") == N * N


static func shown() -> bool:
	## Voit-on ici les dessins des autres ? Jamais en ville ; ailleurs, seulement si le réglage des parents le permet.
	return not Jeu.in_town() and Settings.get_v("dessins")


# --- affichage -------------------------------------------------------------------------------------------------------------------

static func texture(code: String) -> ImageTexture:
	## Une petite image de seize cases sur seize ; les cases vides prennent la couleur de leurs voisines, en transparent.
	if _tex.has(code):
		return _tex[code]
	if _tex.size() >= KEEP:
		_tex.erase(_tex.keys()[0])
	var im := Image.create(N, N, false, Image.FORMAT_RGBA8)
	if valid(code):
		var cols := colors(palette_of(code)).map(func(c: String) -> Color: return Color(c))
		var sum := Color(0, 0, 0, 0)
		var n := 0
		for y in N:
			for x in N:
				var k := cell(code, x, y)
				if k > 0:
					im.set_pixel(x, y, cols[k - 1])
					sum += cols[k - 1]
					n += 1
		var mid := Color(sum.r / n, sum.g / n, sum.b / n, 0.0) if n > 0 else Color(1, 1, 1, 0)
		for y in N:
			for x in N:
				if cell(code, x, y) == 0:
					im.set_pixel(x, y, mid)
	im.generate_mipmaps()
	var t := ImageTexture.create_from_image(im)
	_tex[code] = t
	return t


static func flat(code: String, tiles := 1.0) -> ShaderMaterial:
	## Matière pour montrer un dessin dans une fenêtre.
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/dessin_plat.gdshader")
	m.set_shader_parameter("dessin", texture(code))
	m.set_shader_parameter("repete", tiles)
	return m


static func picture(code: String, side := 96.0, tiles := 1.0) -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(side, side)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = flat(code, tiles)
	return r


static var _cloth: ArrayMesh


static func _flag_mesh() -> ArrayMesh:
	## Un carré de tissu assez finement découpé pour onduler, attaché par son côté gauche.
	if _cloth == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 5:
			for i in 13:
				var u := Vector2(i / 12.0, j / 4.0)
				st.set_normal(Vector3.BACK)
				st.set_uv(u)
				st.add_vertex(Vector3(u.x - 0.5, 0.5 - u.y, 0.0))
		for j in 4:
			for i in 12:
				var a := j * 13 + i
				for k: int in [a, a + 1, a + 13, a + 1, a + 14, a + 13]:
					st.add_index(k)
		_cloth = st.commit()
		_cloth.custom_aabb = AABB(Vector3(-0.55, -0.62, -0.25), Vector3(1.1, 1.2, 0.5))
	return _cloth


static func quad(item: String, v: int, code: String) -> MeshInstance3D:
	## Le dessin tendu sur un objet, dans le repère de cet objet.
	var d: Dictionary = Db.items[item].dessin
	var mi := MeshInstance3D.new()
	mi.name = "Dessin"
	mi.set_meta("dessin", code)
	var flag: bool = d.sens == "drapeau"
	if flag:
		mi.mesh = _flag_mesh()
	else:
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/dessin.gdshader")
	m.set_shader_parameter("dessin", texture(code))
	m.set_shader_parameter("toile", Modeles.colors(item, v)[1] if not flag else Color("#fff6e4"))
	m.set_shader_parameter("vent", 1.0 if flag else 0.0)
	m.set_shader_parameter("perce", 0.0 if d.sens == "sol" else 1.0)
	mi.material_override = m
	mi.position = Vector3(d.o[0], d.o[1], d.o[2])
	mi.rotation.x = -PI * 0.5 if d.sens == "sol" else deg_to_rad(float(d.get("inc", 0.0)))
	mi.scale = Vector3(d.t[0], d.t[1], 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if flag else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | 2
	mi.visibility_range_end = 70.0
	return mi


static func wear(m: ShaderMaterial, look: Dictionary) -> void:
	## Peint le dessin d'une tenue sur la matière de son tee-shirt.
	var code := clean(look.get("motif"))
	if code == "":
		return
	m.set_shader_parameter("dessin", texture(code))
	m.set_shader_parameter("dessin_on", 2.0 if int(look.get("motif_p", 0)) == 1 else 1.0)
