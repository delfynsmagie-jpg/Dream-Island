class_name Enseigne
extends Node3D
## L'enseigne d'un bâtiment : une planche peinte avec un dessin et un mot, en façade seulement, pour savoir d'un coup d'œil
## ce que c'est. Les maisons des villageois et celle du joueur n'en ont pas.

const HIGH := 0.62                   ## hauteur de la planche
const LETTER := 0.0044               ## mètres par pixel de police
const FONT := 88
const FAR := 52.0
## bâtiment -> [mot, dessin, hauteur, avancée, décalage de côté s'il y en a un]
const TOUT := {
	"boutique": ["Boutique", "boutique", 2.60, 2.90], "jardinerie": ["Jardinerie", "graine", 2.62, 3.05],
	"port": ["Port", "ancre", 2.62, 2.80], "atelier": ["Atelier", "marteau", 2.62, 2.84],
	"musee": ["Musée", "musee", 3.42, 3.24], "cafe": ["Café", "manger", 2.78, 2.86],
	"couture": ["Vêtements", "cintre", 2.74, 3.22], "mairie": ["Mairie", "mairie", 2.56, 3.44],
	"salle_fetes": ["Salle des fêtes", "joie", 2.62, 2.96], "loisirs": ["Jeux", "jeu", 2.72, 2.74],
	"bibliotheque": ["Bibliothèque", "livre", 2.66, 2.62], "gare": ["Gare des nuages", "gare", 2.92, 2.74],
	"kiosque": ["Kiosque", "note", 2.56, 3.16], "garage": ["Vélos et rollers", "velo", 2.70, 2.80],
	"mille_tiroirs": ["Mille Tiroirs", "meuble", 2.72, 3.33], "paillette": ["Haute couture", "cintre", 2.72, 3.08], "coiffeur": ["Coiffeur", "cheveux", 2.72, 2.98],
	"casserole": ["Restaurant", "manger", 2.72, 3.13], "octave": ["Musique et jouets", "note", 2.72, 3.03], "verriere": ["Fleuriste", "fleur", 2.72, 3.13],
	"palais_jeux": ["Palais des Jeux", "jeu", 2.72, 3.23], "voisins": ["Maison des Voisins", "tete", 2.72, 3.03], "grand_port": ["Grand Port", "ancre", 2.90, 3.01],
	"arene": ["L'Arène", "gant", 2.72, 3.13], "stade": ["Le Stade", "foot", 2.72, 3.13], "manoir": ["Manoir", "fantome", 2.72, 3.06], "parcours": ["Le Parcours", "sauter", 2.72, 3.13],
	"bowling": ["Bowling", "quille", 2.72, 3.08], "hauts_forme": ["Appartements", "cle", 2.72, 2.93], "boule_neige": ["La Boule à Neige", "globe_neige", 2.72, 3.08], "piste_danse": ["Piste de danse", "danse", 2.72, 3.03],
	"cuisine_folle": ["Cuisine en Folie", "toque", 2.72, 3.03], "patinoire": ["Patinoire", "patin_glace", 2.72, 3.13], "cafe_jeux": ["Café des Jeux", "tasse", 2.72, 3.08], "studio_photo": ["Studio Photo", "camera", 2.72, 3.03],
	"minigolf": ["Mini-Golf", "golf", 2.72, 3.13], "podium_mode": ["Le Podium", "podium", 2.72, 3.03], "chaises": ["Chaises Musicales", "chaise", 2.72, 3.08], "mystere": ["Salle Mystère", "cadenas", 2.72, 3.03],
	"chapeau_vole": ["Le chapeau volé", "melon", 2.72, 3.03], "grand_chantier": ["Grand Chantier", "casque", 2.72, 3.03],
	"etoffes": ["Étoffes du Ciel", "cintre", 2.46, 3.16],
	"aeroport": ["Aéroport", "avion", 2.66, 2.88, -5.6], "quai_cargo": ["Marchandises", "cargo", 1.98, 1.98, 3.1],
	"remise": ["Garage", "voiture", 2.80, 3.20], "restaurant": ["Mon restaurant", "restaurant", 2.86, 3.24], "ecurie": ["Écurie", "fer", 2.92, 2.62],
	"galerie": ["Merveilles", "eclat", 2.74, 3.02], "pension": ["Maison des marchands", "lit", 2.74, 3.30],
	"labyrinthe": ["Labyrinthe", "labyrinthe", 2.62, 0.60],      # sur l'arche de verdure, dans les jardins (voir Defis)
	"recre": ["Cache-cache et jeux", "jeu", 2.16, 1.96],          # le kiosque de la récré, sur la place de Belle-Étoile (voir Recre)
}

static var _wood: StandardMaterial3D
static var _boards := {}

var _of := ""
var _said := ""                      ## le mot peint, dans la langue du moment


static func word(b: String) -> String:
	return TOUT[b][0] if TOUT.has(b) else ""


static func make(b: String) -> Enseigne:
	if not TOUT.has(b):
		return null
	var e := Enseigne.new()
	e.name = "Enseigne"
	e._of = b
	e._front(TOUT[b])
	return e


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _of != "" and _said != Langue.t(TOUT[_of][0]):
		_again.call_deferred()       # pendant l'annonce, rien ne peut entrer ni sortir : on repeint juste après


func _again() -> void:
	## Une autre langue : la planche se retaille à la longueur du mot.
	if _said == Langue.t(TOUT[_of][0]):
		return
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_front(TOUT[_of])


func _front(t: Array) -> void:
	_said = Langue.t(t[0])
	var wide := Style.F_TITRE.get_string_size(_said, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x * LETTER
	var pic := 0.44
	var all := wide + pic + 0.12
	var root := Node3D.new()
	root.basis = Basis(Vector3.RIGHT, -0.16)      # un peu penchée vers le ciel : la caméra regarde d'en haut
	root.position = Vector3(float(t[4]) if t.size() > 4 else 0.0, float(t[2]), float(t[3]))
	add_child(root)
	var board := MeshInstance3D.new()
	board.mesh = _board(snappedf(all + 0.42, 0.05))
	board.material_override = _paint()
	board.visibility_range_end = FAR
	root.add_child(board)
	var l := Label3D.new()
	l.text = t[0]
	l.font = Style.F_TITRE
	l.font_size = FONT
	l.outline_size = 0
	l.pixel_size = LETTER
	l.modulate = Color("#4a3a6b")
	l.shaded = false
	l.double_sided = false
	l.position = Vector3(pic * 0.5 + 0.06, 0.0, 0.062)
	l.visibility_range_end = FAR
	root.add_child(l)
	var s := Sprite3D.new()
	s.texture = Style.icon(t[1])
	s.pixel_size = pic / float(s.texture.get_width())
	s.modulate = Color("#e8735c")
	s.shaded = false
	s.double_sided = false
	s.position = Vector3(-all * 0.5 + pic * 0.5, 0.0, 0.062)
	s.visibility_range_end = FAR
	root.add_child(s)


static func _paint() -> StandardMaterial3D:
	if _wood == null:
		_wood = StandardMaterial3D.new()
		_wood.vertex_color_use_as_albedo = true
		_wood.vertex_color_is_srgb = true
		_wood.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED      # lisible même à l'ombre du toit
	return _wood


static func dim(night: float) -> void:
	## La lumière du moment : pleine le jour, dorée et plus douce la nuit, comme sous une petite lampe.
	_paint().albedo_color = Color.WHITE.lerp(Color("#c9a578"), clampf(night, 0.0, 1.0))


static func _outline(w: float, h: float, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for c: Array in [[w * 0.5 - r, h * 0.5 - r, 0.0], [-w * 0.5 + r, h * 0.5 - r, PI * 0.5], [-w * 0.5 + r, -h * 0.5 + r, PI], [w * 0.5 - r, -h * 0.5 + r, PI * 1.5]]:
		for k in 6:
			p.append(Vector2(c[0], c[1]) + Vector2.from_angle(c[2] + k * PI * 0.1) * r)
	return p


static func _board(w: float) -> ArrayMesh:
	## Planche aux coins ronds : un cadre de bois, une face claire en léger relief.
	if _boards.has(w):
		return _boards[w]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_slab(st, _outline(w, HIGH, 0.20), -0.05, 0.035, Color("#a8744c"))
	_back(st, _outline(w, HIGH, 0.20), -0.05, Color("#8f6240"))
	_slab(st, _outline(w - 0.13, HIGH - 0.13, 0.145), 0.035, 0.055, Color("#fff4dd"))
	_boards[w] = st.commit()
	return _boards[w]


static func _back(st: SurfaceTool, o: PackedVector2Array, z: float, col: Color) -> void:
	## Le dos de la planche : d'en haut, derrière la maison, on voit du bois, pas un cadre vide qui flotte.
	st.set_color(col)
	st.set_normal(Vector3(0, 0, -1))
	for i in o.size():
		for v: Vector2 in [Vector2.ZERO, o[i], o[(i + 1) % o.size()]]:
			st.add_vertex(Vector3(v.x, v.y, z))


static func _slab(st: SurfaceTool, o: PackedVector2Array, back: float, front: float, col: Color) -> void:
	var n := o.size()
	st.set_color(col)
	for i in n:
		var a := o[i]
		var b := o[(i + 1) % n]
		st.set_normal(Vector3(0, 0, 1))
		for v: Vector2 in [Vector2.ZERO, b, a]:
			st.add_vertex(Vector3(v.x, v.y, front))
		var m := (b - a).orthogonal().normalized() * -1.0
		if m.dot(a) < 0.0:
			m = -m
		st.set_normal(Vector3(m.x, m.y, 0))
		for v: Vector3 in [Vector3(a.x, a.y, front), Vector3(b.x, b.y, front), Vector3(b.x, b.y, back), Vector3(a.x, a.y, front), Vector3(b.x, b.y, back), Vector3(a.x, a.y, back)]:
			st.add_vertex(v)
