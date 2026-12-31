class_name Atifer
extends RefCounted
## Les chapeaux et les capes des compagnons. Où chacun se pose, espèce par espèce, a été mesuré sur les modèles (tools/art/atifer.py).

## nom, prix, clé de niveau
const CHAPEAUX := {
	"beret": ["Béret rouge", 220], "paille": ["Chapeau de paille", 260], "fete": ["Chapeau de fête", 180], "bonnet": ["Bonnet à pompon", 240],
	"fleurs": ["Couronne de fleurs", 320], "explorateur": ["Casque d'explorateur", 380], "haut": ["Haut-de-forme", 520], "couronne": ["Couronne royale", 1200],
}
const CAPES := {
	"heros": ["Cape de héros", 420], "etoiles": ["Cape étoilée", 480], "arc": ["Cape arc-en-ciel", 480], "feuille": ["Cape de feuilles", 300],
	"laine": ["Petite couverture", 260], "roi": ["Cape royale", 1200],
}
const TOUS := ["beret", "paille", "fete", "bonnet", "fleurs", "explorateur", "haut", "couronne", "heros", "etoiles", "arc", "feuille", "laine", "roi"]

static var _places := {}
static var _drapes := {}
static var _mats := {}


static func places() -> Dictionary:
	if _places.is_empty():
		_places = Db.read_json("res://data/atifer.json")
	return _places


static func rank(id: String) -> int:
	return TOUS.find(id) + 1


static func name_of(k: int) -> String:
	return TOUS[k - 1] if k > 0 and k <= TOUS.size() else ""


static func is_cape(id: String) -> bool:
	return CAPES.has(id)


static func label(id: String) -> String:
	return String((CAPES if is_cape(id) else CHAPEAUX)[id][0])


static func price(id: String) -> int:
	return 0 if Jeu.creative() else int((CAPES if is_cape(id) else CHAPEAUX)[id][1])


static func store() -> Array:
	return Jeu.state.get_or_add("atifer", [])


static func owns(id: String) -> bool:
	return id in store() or Jeu.creative()


static func buy(id: String) -> String:
	## « » si c'est fait, sinon la raison.
	if owns(id):
		return ""
	if int(Jeu.state.songes) < price(id):
		return "Il te manque %s" % Besoins.coins(price(id) - int(Jeu.state.songes))
	Jeu.spend(price(id))
	store().append(id)
	Jeu.stat("atours_compagnons")
	return ""


static func fits(kind: String, id: String) -> bool:
	## Une cape demande un dos ; un grand dragon garde sa selle.
	return not is_cape(id) or places().get(kind, {}).has("dos") and not Bete.points()[kind].has("grand")


static func dress(b: Bete, wears: Array) -> void:
	## Pose le chapeau et la cape. À refaire quand on change la bête elle-même, jamais à chaque image.
	for n: String in ["Chapeau", "Cape"]:
		var old := b.skeleton.get_node_or_null(n)
		if old:
			b.skeleton.remove_child(old)
			old.queue_free()
	var p: Dictionary = places().get(b.espece, {})
	if wears.size() > 0 and CHAPEAUX.has(wears[0]) and p.has("tete"):
		var at := _bone(b, "Chapeau", "Tete")
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh("atifer", wears[0])
		mi.material_override = Modeles.objet({"lueur_jour": 0.35})
		mi.layers = 1 | 4
		var t: Array = p.tete
		var k := clampf(float(p.l) / 0.062, 0.72, 1.45) * (0.92 if wears[0] != "paille" else 0.84)
		mi.position = Vector3(t[0], float(t[1]) - 0.004, t[2])
		mi.rotation.x = -0.10
		mi.scale = Vector3.ONE * k
		at.add_child(mi)
	if wears.size() > 1 and CAPES.has(wears[1]) and fits(b.espece, wears[1]):
		var at := _bone(b, "Cape", "Racine")
		var mi := MeshInstance3D.new()
		mi.mesh = drape(b.espece)
		mi.material_override = cloth(wears[1])
		mi.layers = 1 | 4
		at.add_child(mi)


static func _bone(b: Bete, n: String, bone: String) -> BoneAttachment3D:
	var at := BoneAttachment3D.new()
	at.name = n
	b.skeleton.add_child(at)
	at.bone_name = bone
	return at


static func cloth(id: String) -> ShaderMaterial:
	if not _mats.has(id):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/cape.gdshader")
		m.set_shader_parameter("motif", load("res://assets/textures/capes/%s.png" % id))
		_mats[id] = m
	return _mats[id]


static func drape(kind: String) -> ArrayMesh:
	## Un tissu posé sur ce dos-là : il part du cou, suit l'échine, tombe sur les flancs et flotte un peu derrière.
	if _drapes.has(kind):
		return _drapes[kind]
	var back: Array = places()[kind].dos
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 14
	var rows := 12
	var pts := []
	for r in rows + 1:
		var u := float(r) / rows
		var f := u * (back.size() - 1) * 1.0
		var i := mini(int(f), back.size() - 2)
		var a: Array = back[i]
		var b: Array = back[i + 1]
		var t := f - i
		var z := lerpf(a[0], b[0], t)
		var y := lerpf(a[1], b[1], t)
		var w := lerpf(a[2], b[2], t)
		if u > 0.72:
			# au-delà de la croupe, le tissu ne suit plus le corps : il tombe tout droit
			@warning_ignore("integer_division")
			y = maxf(y, lerpf(float(pts[int(rows * 0.72)][cols / 2].y) - 0.010, float(back[-1][1]), (u - 0.72) / 0.28 * 0.62))
		var spread := lerpf(1.05, 1.62, smoothstep(0.0, 0.6, u))      # serré au cou, large au bout
		var line := []
		for c in cols + 1:
			var v := float(c) / cols * 2.0 - 1.0
			var ang := v * spread
			var drop := 1.0 - cos(ang)
			line.append(Vector3(sin(ang) * w * 1.20 + v * 0.022 * u, y + 0.011 - drop * w * 1.42, z + 0.016 * (1.0 - u) - 0.030 * u - 0.012 * u * absf(v)))
		pts.append(line)
	for r in rows + 1:
		for c in cols + 1:
			st.set_uv(Vector2(float(c) / cols, float(r) / rows))
			st.add_vertex(pts[r][c])
	for r in rows:
		for c in cols:
			var k := r * (cols + 1) + c
			for q: int in [k, k + cols + 1, k + 1, k + 1, k + cols + 1, k + cols + 2]:
				st.add_index(q)
	st.generate_normals()
	_drapes[kind] = st.commit()
	return _drapes[kind]
