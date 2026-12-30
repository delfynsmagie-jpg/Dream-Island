class_name Etalage
extends RefCounted
## Montrer un article de la Galerie en vrai : sur un socle, dans l'aperçu de la vitrine, ou pour en faire une petite image.


static func outfit(article: String, on := {}) -> Dictionary:
	## Une allure qui porte cet article, par-dessus « on » (notre propre allure pour l'essayer sur soi).
	var l := Avatar.default_look()
	l.merge({"hat": [], "top": ["tee", 1], "bottom": ["jean", 0], "shoes": ["baskets", 0], "corps": Jeu.corps()}, true)
	if Jeu.corps() != "":
		l["hair"] = Db.wardrobe.depart[Jeu.corps()].hair
	l.merge(on.duplicate(true), true)
	for id: String in Galerie.fiche(article).get("tenue", []):
		Avatar.don(l, id)
	return l


static func piece(a: Dictionary, room_: float) -> Node3D:
	## L'article en vrai, réduit s'il le faut pour tenir dans « room_ » mètres. Un effet se montre dans une boule de verre.
	if a.has("objet"):
		var it: Dictionary = Db.items[a.objet]
		var n := Poses.display(a.objet)
		n.scale = Vector3.ONE * minf(minf(1.0, room_ / maxf(float(it.taille[0]), float(it.taille[1]))), room_ * 1.30 / tall(it))
		return n
	var orb := Node3D.new()
	var glass := Eclat.make("bocal", room_ * 0.34, Color("#d8f2ff"), Color(Galerie.rarity(a.id)[1]))
	glass.position.y = room_ * 0.40
	orb.add_child(glass)
	var fx: Dictionary = Atours.EFFETS.get(Db.wardrobe_item(a.tenue[0]).get("fx", ""), {})
	var list: Array = fx.get("e", [])
	if list.is_empty():
		list = [["petales", 0.0, 0.0, "#ffc0d8", "#fff0f5", 8]]
	for q: Array in list.slice(0, 2):
		var kind := String(q[0])
		var e := Eclat.make(kind, room_ * (0.16 if kind in ["bulles", "notes", "petales", "braises", "neige", "spirale"] else 0.24), Color(q[3]), Color(q[4]), mini(int(q[5]), 9))
		e.position.y = room_ * (0.16 if kind in ["bulles", "notes", "braises", "spirale"] else 0.10 if kind in ["petales", "neige"] else 0.40)
		orb.add_child(e)
	return orb


## les packs de piécettes, du plus petit au plus grand : [pièce, x, y, z, angle, taille, velours]
const PACKS := [
	{"h": 0.30, "w": 0.95, "p": [["tas", 0, 0, 0, 0, 1.0]]},
	{"h": 0.60, "w": 0.95, "p": [["bourse", 0, 0, 0, 0.1, 1.0, "#5B6FD8"]]},
	{"h": 0.62, "w": 1.30, "p": [["bourse", -0.24, 0, -0.12, 0.25, 1.05, "#2F9A8C"], ["tas", 0.34, 0, 0.12, 0.4, 1.0]]},
	{"h": 0.66, "w": 1.55, "p": [["bourse", -0.42, 0, -0.10, 0.3, 1.0, "#5B6FD8"], ["bourse", 0.36, 0, -0.22, -0.35, 1.12, "#C73E6B"], ["tas", 0.02, 0, 0.30, 0.2, 1.05]]},
	{"h": 1.18, "w": 1.75, "p": [["coffre_pieces", 0, 0, 0, 0, 1.0]]},
	{"h": 1.24, "w": 2.35, "p": [["coffre_pieces", -0.12, 0, -0.20, 0.12, 1.06, "#7A55B8"], ["bourse", 0.98, 0, 0.12, -0.3, 1.15, "#5B6FD8"], ["bourse", -1.00, 0, 0.18, 0.4, 1.0, "#2F9A8C"], ["tas", 0.30, 0, 0.62, 0.8, 1.15]]},
	{"h": 1.55, "w": 2.90, "p": [["coffre_pieces", -0.80, 0, -0.18, 0.34, 1.0, "#5B6FD8"], ["coffre_pieces", 0.80, 0, -0.18, -0.34, 1.0, "#2F9A8C"], ["coffre_pieces", 0.0, 0.36, -0.62, 0, 1.12], ["tas", 0.0, 0, 0.55, 0.3, 1.6], ["bourse", -1.30, 0, 0.62, 0.5, 1.0, "#7A55B8"], ["bourse", 1.30, 0, 0.62, -0.5, 1.0, "#C73E6B"]]},
]


static func whole(a: Dictionary, look: Dictionary) -> Dictionary:
	## L'article en grand : {n: nœud, h: hauteur, w: largeur, avatar, bete}. « look » : sur qui l'on essaie une tenue ou un effet.
	if a.has("piecettes"):
		var n := Node3D.new()
		var rank := Galerie.shelf("pieces").find(a)
		var pack: Dictionary = PACKS[rank]
		for q: Array in pack.p:
			var m := MeshInstance3D.new()
			m.mesh = Modeles.mesh("galerie_salle", q[0])
			m.material_override = LieuSpecial.neon({"teinte_a": Color(String(q[6]) if q.size() > 6 else "#C73E6B"), "teinte_b": Color("#FFF3EC"), "teinte_c": Color("#7A55B8")})
			m.position = Vector3(q[1], q[2], q[3])
			m.rotation.y = q[4]
			m.scale = Vector3.ONE * float(q[5])
			n.add_child(m)
		var e := Eclat.make("etincelles", float(pack.w) * 0.42, Color("#ffe08a"), Color.WHITE, 5 + 2 * rank)
		e.position.y = float(pack.h) * 0.62
		n.add_child(e)
		return {"n": n, "h": pack.h, "w": pack.w}
	if a.has("tenue"):
		var v := Avatar.new()
		v.look = outfit(a.id, look)
		return {"n": v, "h": 1.10, "w": 0.95, "avatar": v, "marche": walks(a)}
	if a.has("bete"):
		var f: Dictionary = Db.betes.especes[a.bete]
		var b := Bete.make(a.bete, Compagnons.colors_of({"p": f.robe[0], "v": f.robe[1], "c": f.robe[2]}), 1.0)
		b.shine()
		return {"n": b, "h": b.height(), "w": float(b.infos.long), "bete": b}
	var it: Dictionary = Db.items[a.objet]
	return {"n": Poses.display(a.objet), "h": tall(it), "w": maxf(float(it.taille[0]), float(it.taille[1]))}


static func tall(it: Dictionary) -> float:
	## Hauteur d'un objet avec ce qui tourne dessus et sa boule de verre : sa fiche ne compte que le corps.
	var h := float(it.h)
	if it.has("tourne"):
		h = maxf(h, float(it.tourne[2]) + Modeles.mesh(it.glb, it.tourne[0]).get_aabb().end.y)
	for q: Array in it.get("magie", []):
		if q[0] == "bocal":
			h = maxf(h, float(q[2]) + float(q[4]))
	return h


static func podium(w: float, hue: Color) -> Node3D:
	## Le socle sous l'article : marbre, filet d'or, et l'anneau de la couleur de la rareté.
	var n := Node3D.new()
	n.name = "Podium"
	var k := maxf(1.0, w * 0.62 / 0.55)
	for q: Array in [["socle", -0.60, {"teinte_a": Color("#C73E6B"), "teinte_b": Color("#FFF3EC"), "teinte_c": Color("#7A55B8")}], ["anneau", 0.004, {"teinte_a": hue}]]:
		var m := MeshInstance3D.new()
		m.mesh = Modeles.mesh("galerie_salle", q[0])
		m.material_override = LieuSpecial.neon(q[2])
		m.position.y = q[1]
		m.scale = Vector3(k, 1.0, k)
		n.add_child(m)
	return n


static func backdrop(cam: Camera3D, hue: Color, ratio: float) -> MeshInstance3D:
	## La nuit de velours derrière l'article, accrochée à la caméra : elle remplit toujours l'image.
	var m := MeshInstance3D.new()
	m.name = "Fond"
	m.mesh = QuadMesh.new()
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/fond_vitrine.gdshader")
	s.render_priority = -10
	s.set_shader_parameter("ratio", ratio)
	s.set_shader_parameter("teinte", hue)
	m.material_override = s
	m.position.z = -30.0
	var h := 60.0 * tan(deg_to_rad(cam.fov * 0.5)) * 1.02
	(m.mesh as QuadMesh).size = Vector2(h * ratio, h)
	cam.add_child(m)
	return m


static func frame(shown: Dictionary, a: Dictionary, cam: Camera3D, close := false) -> void:
	## Cadre l'article. « close » : pour une petite image, une pièce de vêtement se regarde de près.
	var h := float(shown.h)
	var w := float(shown.w)
	var mid := h * 0.5
	var span := maxf(h * 1.20, w * 0.92) + (0.05 if shown.has("bete") else 0.0)
	if shown.get("marche", false):
		span = 2.05
		mid = 0.52
	elif close and shown.has("avatar") and a.tenue.size() == 1:
		var it := Db.wardrobe_item(a.tenue[0])
		match String(it.slot):
			"hat":
				span = 0.80
				mid = 0.86
			"shoes":
				span = 0.42
				mid = 0.12
			"bottom":
				span = 0.60
				mid = 0.24
			"top", "neck":
				span = 0.76
				mid = 0.48
			"bag":
				span = 0.96
				mid = 0.56
			"glasses", "jewel", "coiffe":
				span = 0.70
				mid = 0.86
	var far := span * 0.5 / tan(deg_to_rad(cam.fov * 0.5)) + w * 0.30
	cam.look_at_from_position(Vector3(0, mid + far * 0.27, far * 0.96), Vector3(0, mid, 0))


static func facing(a: Dictionary) -> float:
	## Ce qui se porte dans le dos se montre de dos.
	return PI - 0.55 if a.has("tenue") and a.tenue.size() == 1 and Db.wardrobe_item(a.tenue[0]).slot == "bag" else 0.30


static func walks(a: Dictionary) -> bool:
	## Un effet que l'on sème en marchant ne se voit qu'en marchant.
	return a.has("tenue") and a.tenue.any(func(w: String) -> bool:
		var f: Dictionary = Atours.EFFETS.get(Db.wardrobe_item(w).get("fx", ""), {})
		return f.has("pas") and not f.has("aura") or f.has("ruban"))
