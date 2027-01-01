class_name Avatar
extends CharacterRig
## Avatar du joueur : assemble corps, visage, coiffure et tenue à partir d'un « look » (dictionnaire).

const BODY_SCENE := preload("res://assets/models/avatar_body.glb")
const HEAD_SCENE := preload("res://assets/models/avatar_head.glb")
const PLUS_SCENE := preload("res://assets/models/avatar_plus.glb")      ## chapeaux et ailes de la maison Boréal
const HAIR_SCENE := preload("res://assets/models/coiffures.glb")     ## toutes les coupes, mèche par mèche
const GALERIE_SCENE := preload("res://assets/models/avatar_galerie.glb")      ## ce qui vient de la Galerie des Merveilles
const PLONGEE_SCENE := preload("res://assets/models/avatar_plongee.glb")      ## le casque et les bouteilles du plongeur
const HOMME_SCENE := preload("res://assets/models/avatar_homme.glb")          ## chapeaux d'homme et barbes
const BIJOUX_SCENE := preload("res://assets/models/avatar_bijoux.glb")        ## lunettes, oreilles, casques de course, parure Comète
const MAISONS_SCENE := preload("res://assets/models/avatar_maisons.glb")      ## les chapeaux gagnés dans les maisons de jeux de la ville
const COUPES := {"h": preload("res://assets/models/avatar_h.glb"), "f": preload("res://assets/models/avatar_f.glb")}      ## les mêmes habits, coupés pour un homme ou pour une femme
const SH_SKIN := preload("res://shaders/skin.gdshader")
const SH_FACE := preload("res://shaders/face_human.gdshader")
const SH_HAIR := preload("res://shaders/hair.gdshader")
const SH_CLOTH := preload("res://shaders/cloth.gdshader")
const SH_MAGIE := preload("res://shaders/cloth_magie.gdshader")
const SLOTS := ["top", "bottom", "shoes", "hat", "glasses", "jewel", "neck", "bag", "effet"]      ## tout ce qui se choisit au dressing
const HEADWEAR := ["hat", "glasses", "jewel"]
const CORPS := ["h", "f"]            ## homme, femme : choisi au début du jeu. « » : pas encore demandé (partie d'avant la 0.23)

static var _head_meshes := {}
static var _cuts := {}               ## « h:top_tee » -> maillage

var look := {}

var _skinned := {}      # nom -> MeshInstance3D du squelette
var _plain := {}        # nom -> maillage d'origine, ni homme ni femme
var _on_head := {}      # emplacement -> MeshInstance3D
var _skin_mat: ShaderMaterial
var _no_shoes := false
var _eye := {}


static func default_look() -> Dictionary:
	return {
		"name": "", "corps": "", "barbe": 0, "skin": 1, "eyes": 0, "eye_color": 5, "brows": 0, "mouth": 0, "cheeks": 0,
		"hair": 0, "hair_color": 2,
		"top": ["pyjama", 0], "bottom": ["jogging", 0], "shoes": ["chaussons", 0],
		"hat": ["bonnet_nuit", 0], "glasses": [], "jewel": [], "neck": [], "bag": [], "effet": [], "fard": "",
	}


static func first_look(corps: String) -> Dictionary:
	## L'allure proposée quand on choisit « Homme » ou « Femme » : la même nuit de rêve, chacun à sa façon.
	var l := default_look()
	l.merge(Db.wardrobe.depart[corps].duplicate(true), true)
	l["corps"] = corps
	return l


static func fits(it: Dictionary, corps: String) -> bool:
	## Ce vêtement est-il pour lui, ou pour elle ? Beaucoup vont aux deux, chacun dans sa coupe.
	return corps == "" or not it.has("pour") or it.pour == corps


static func _load_cuts() -> void:
	if not _cuts.is_empty():
		return
	for c: String in COUPES:
		var inst: Node = (COUPES[c] as PackedScene).instantiate()
		for m: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			_cuts["%s:%s" % [c, m.name]] = m.mesh
		inst.free()


func _garment(n: String) -> MeshInstance3D:
	## L'habit de ce nom, dans la coupe de ce personnage. Ceux qui n'existent que pour l'un ou l'autre s'ajoutent au squelette à ce moment-là.
	_load_cuts()
	var cut: Mesh = _cuts.get("%s:%s" % [look.get("corps", ""), n])
	if not _skinned.has(n):
		if cut == null:
			cut = _cuts.get("h:" + n, _cuts.get("f:" + n))
		if cut == null:
			return null
		var add := MeshInstance3D.new()
		add.name = n
		add.layers = 1 | 4
		add.skin = _skinned["body"].skin
		skeleton.add_child(add)
		add.skeleton = NodePath("..")
		_skinned[n] = add
		_plain[n] = cut
	var mi: MeshInstance3D = _skinned[n]
	mi.mesh = cut if cut else _plain[n]
	return mi


func _ready() -> void:
	if skeleton == null:
		setup_from(BODY_SCENE)
		for c in skeleton.get_children():
			if c is MeshInstance3D:
				_skinned[String(c.name)] = c
				_plain[String(c.name)] = c.mesh
				c.visible = false
				c.layers = 1 | 4
		_load_head_meshes()
		_skin_mat = ShaderMaterial.new()
		_skin_mat.shader = SH_SKIN
		face_mat = ShaderMaterial.new()
		face_mat.shader = SH_FACE
		_skinned["body"].visible = true
		_skinned["body"].material_override = _skin_mat
		var head := MeshInstance3D.new()
		head.name = "Tete"
		head.mesh = _head_meshes["head"]
		head.material_override = face_mat
		head.layers = 1 | 4
		head_pivot.add_child(head)
		if look.is_empty():
			look = default_look()
		apply_look(look)


static func _load_head_meshes() -> void:
	if not _head_meshes.is_empty():
		return
	for scene: PackedScene in [HEAD_SCENE, PLUS_SCENE, HAIR_SCENE, GALERIE_SCENE, HOMME_SCENE, PLONGEE_SCENE, BIJOUX_SCENE, MAISONS_SCENE]:
		var inst := scene.instantiate()
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			_head_meshes[String(m.name)] = m.mesh
		inst.free()


func apply_look(l: Dictionary) -> void:
	look = l.duplicate(true)
	if skeleton == null:
		return
	var w := Db.wardrobe
	var skin := Color(w.skins[clampi(int(look.skin), 0, w.skins.size() - 1)])
	_skin_mat.set_shader_parameter("skin_color", skin)
	face_mat.set_shader_parameter("skin_color", skin)
	_garment("body")
	_apply_face(w, skin)
	_apply_hair(w)
	_apply_beard(w)
	for slot in ["top", "bottom", "shoes", "neck", "bag"]:
		_apply_skinned_slot(slot)
	for slot in HEADWEAR:
		_apply_head_slot(slot)
	_tuck_skin()
	_apply_magic()


func porcelain() -> void:
	## Un mannequin de vitrine : porcelaine, cheveux de nacre, paupières closes. Personne ne le prend pour quelqu'un.
	var c := Color("#f6ece4")
	_skin_mat.set_shader_parameter("skin_color", c)
	face_mat.set_shader_parameter("skin_color", c)
	face_mat.set_shader_parameter("blush_color", Color("#f7cfd2"))
	face_mat.set_shader_parameter("brow_color", Color("#d9c4bb"))
	face_mat.set_shader_parameter("mouth_color", Color("#c98f92"))
	set_expression("dort", 1.0e9)
	var h := _head_instance("hair")
	for k in h.mesh.get_surface_count():
		var m := h.get_surface_override_material(k) as ShaderMaterial
		if m and m.shader == SH_HAIR:
			m.set_shader_parameter("hair_color", Color("#efe2ea"))
			m.set_shader_parameter("tip_color", Color("#ffffff"))


func _apply_face(w: Dictionary, skin: Color) -> void:
	var e: Dictionary = w.eyes[clampi(int(look.eyes), 0, w.eyes.size() - 1)]
	_eye = e
	face_mat.set_shader_parameter("eye_size", Vector2(e.size[0], e.size[1]))
	face_mat.set_shader_parameter("eye_shape", Vector2(e.shape[0], e.shape[1]))
	face_mat.set_shader_parameter("eye_tilt", e.tilt)
	face_mat.set_shader_parameter("lash_style", int(e.lashes))
	face_mat.set_shader_parameter("eye_white", float(e.get("white", 1.0)))
	base_lid = float(e.get("lid", 1.2))
	face_mat.set_shader_parameter("iris_color", Color(w.eye_colors[clampi(int(look.eye_color), 0, w.eye_colors.size() - 1)]))
	var hair := Color(w.hair_colors[clampi(int(look.hair_color), 0, w.hair_colors.size() - 1)])
	var dark := skin.get_luminance() < 0.35
	face_mat.set_shader_parameter("brow_color", hair.darkened(0.28).lerp(Color("#3a2420"), 0.35))
	face_mat.set_shader_parameter("mouth_color", Color("#8e3b3f") if not dark else Color("#5e2328"))
	face_mat.set_shader_parameter("blush_color", Color("#fa7a72") if not dark else Color("#d2553f"))
	var b: Dictionary = w.brows[clampi(int(look.brows), 0, w.brows.size() - 1)]
	base_brow = Vector4(b.v[0], b.v[1], b.v[2], b.v[3])
	base_brow_y = b.y
	var m: Dictionary = w.mouths[clampi(int(look.mouth), 0, w.mouths.size() - 1)]
	face_mat.set_shader_parameter("mouth_style", int(m.style))
	face_mat.set_shader_parameter("mouth_pos", Vector3(0.0, 0.100, m.w))
	base_smile = m.smile
	var c: Dictionary = w.cheeks[clampi(int(look.cheeks), 0, w.cheeks.size() - 1)]
	face_mat.set_shader_parameter("blush_style", int(c.style))
	base_blush = c.amount
	paint(String(look.get("fard", "")))


func paint(id: String, seconds := 0.0) -> void:
	## Peint le visage : d'un coup, ou en quelques passages de pinceau. « » : visage nu.
	var tex := Fards.image(id)
	if _paint_tw:
		_paint_tw.kill()
	if tex == null:
		face_mat.set_shader_parameter("fard_on", 0.0)
		return
	face_mat.set_shader_parameter("fard", tex)
	if seconds <= 0.0 or not is_inside_tree():
		face_mat.set_shader_parameter("fard_on", 1.0)
		return
	_paint_tw = create_tween()
	_paint_tw.tween_method(func(k: float) -> void: face_mat.set_shader_parameter("fard_on", k), 0.0, 1.0, seconds)


var _paint_tw: Tween


func _iris_base() -> float:
	return float(_eye.get("iris", 1.0))


func _apply_hair(w: Dictionary) -> void:
	var cut: Dictionary = w.hair[clampi(int(look.hair), 0, w.hair.size() - 1)]
	var id: String = cut.id
	var mi := _head_instance("hair")
	mi.mesh = _head_meshes["hair_" + id]
	var hc := Color(w.hair_colors[clampi(int(look.hair_color), 0, w.hair_colors.size() - 1)])
	var mat := ShaderMaterial.new()
	mat.shader = SH_HAIR
	mat.set_shader_parameter("hair_color", hc)
	mat.set_shader_parameter("tip_color", hair_tip(hc))
	if cut.has("eclat"):                     # une coiffure de lumière : les pointes tirent sur la couleur de l'étoile
		mat.set_shader_parameter("tip_color", hair_tip(hc).lerp(Color(cut.pointe), 0.62))
		mat.set_shader_parameter("eclat", float(cut.eclat))
	var hat: Array = look.hat
	if hat.size() == 2:
		var it := Db.wardrobe_item(hat[0])
		if it.has("plane"):
			var p: Array = it.plane
			mat.set_shader_parameter("hat_plane", Vector4(p[0], p[1], p[2], p[3]))
		elif it.has("plongeur") and it.has("verre"):
			mat.set_shader_parameter("bocal", Vector4(0.0, float(it.verre[0]), 0.0, float(it.verre[1])))      # tout tient dans le casque
	for i in mi.mesh.get_surface_count():
		var sm: Material = mi.mesh.surface_get_material(i)
		if sm and sm.resource_name == "accent":
			var am := ShaderMaterial.new()
			am.shader = SH_CLOTH
			am.set_shader_parameter("color_a", Color("#ffcf5c"))
			am.set_shader_parameter("color_b", Color("#ffcf5c"))
			am.set_shader_parameter("color_c", Color("#ffcf5c"))
			am.set_shader_parameter("color_d", Color("#ffcf5c"))
			if hat.size() == 2 and (Db.wardrobe_item(hat[0]).has("plane") or Db.wardrobe_item(hat[0]).has("plongeur")):
				# sous un chapeau, la barrette se cache comme les cheveux
				am = mat.duplicate()
				am.set_shader_parameter("hair_color", Color("#ffcf5c"))
				am.set_shader_parameter("tip_color", Color("#ffe39a"))
			mi.set_surface_override_material(i, am)
		else:
			mi.set_surface_override_material(i, mat)


func _apply_beard(w: Dictionary) -> void:
	## Seulement pour un homme : la barbe se teint comme les cheveux, un peu plus foncée.
	var id: String = w.beards[clampi(int(look.get("barbe", 0)), 0, w.beards.size() - 1)].id
	var mi := _head_instance("barbe")
	mi.visible = id != "sans" and look.get("corps", "") == "h"
	if not mi.visible:
		return
	mi.mesh = _head_meshes["barbe_" + id]
	var hc := Color(w.hair_colors[clampi(int(look.hair_color), 0, w.hair_colors.size() - 1)]).darkened(0.10)
	var mat := ShaderMaterial.new()
	mat.shader = SH_HAIR
	mat.set_shader_parameter("hair_color", hc)
	mat.set_shader_parameter("tip_color", hair_tip(hc))
	mi.material_override = mat


static func hair_tip(c: Color) -> Color:
	## Pointes plus claires et légèrement plus chaudes que les racines.
	var t := c.lightened(0.20)
	t.h = fposmod(t.h + (0.02 if c.h < 0.5 else -0.03), 1.0)
	t.s = minf(1.0, t.s * 1.06)
	return t


func _head_instance(slot: String) -> MeshInstance3D:
	if not _on_head.has(slot):
		var mi := MeshInstance3D.new()
		mi.name = slot
		mi.layers = 1 | 4
		head_pivot.add_child(mi)
		_on_head[slot] = mi
	return _on_head[slot]


func _apply_head_slot(slot: String) -> void:
	var v: Array = look.get(slot, [])
	var mi := _head_instance(slot)
	mi.visible = v.size() == 2
	if slot == "jewel":
		for p in _pads:
			p.visible = false
	if mi.visible:
		var it := Db.wardrobe_item(v[0])
		if String(it.get("mesh", "")).begins_with("pads_"):
			mi.visible = false                 # genouillères et coudières : sur les jambes et les bras
			_put_pads(it, int(v[1]))
			return
		mi.mesh = _head_meshes[it.mesh]
		var m := cloth_material(it, int(v[1]))
		if it.get("peau", false):                # des oreilles d'elfe : la couleur de sa peau
			m.set_shader_parameter("color_a", Color(Db.wardrobe.skins[clampi(int(look.skin), 0, Db.wardrobe.skins.size() - 1)]))
		mi.material_override = m
	if slot == "hat":
		_glass_hat(Db.wardrobe_item(v[0]).get("verre", []) if mi.visible else [])


static var _cover := {}


func _tuck_skin() -> void:
	## Dit au corps ce que la tenue couvre, pour que la peau ne perce pas le tissu.
	if _cover.is_empty():
		_cover = Db.read_json("res://data/couvertures.json")
	var c := Vector3(0.0, 0.0, 9.0)
	for n: String in _skinned:
		if _skinned[n].visible and _cover.has(n):
			var v: Array = _cover[n]
			if n.begins_with("shoes_"):
				c.z = minf(c.z, v[2])
			else:
				c.x = maxf(c.x, v[0])
				c.y = maxf(c.y, v[1])
	if _no_shoes:
		c.z = 0.66                       # la tige du roller
	_skin_mat.set_shader_parameter("couvert", c)


func show_shoes(on: bool) -> void:
	## Les rollers remplacent les chaussures le temps d'une balade.
	_no_shoes = not on
	_apply_skinned_slot("shoes")
	_apply_skinned_slot("bottom")
	_tuck_skin()


func _apply_skinned_slot(slot: String) -> void:
	if slot == "bag" and _back:
		_back.visible = false
	for n in _skinned:
		if n.begins_with(slot + "_") or (n.begins_with("acc_") and _slot_of(n) == slot):
			_skinned[n].visible = false
	var v: Array = look.get(slot, [])
	if v.size() != 2 or slot == "shoes" and _no_shoes:
		return
	if slot == "bottom" and look.top.size() == 2 and Db.wardrobe_item(look.top[0]).get("covers_bottom", false):
		return
	var it := Db.wardrobe_item(v[0])
	if not it.is_empty() and String(it.mesh).begins_with("dos_"):
		_put_on_back(it, int(v[1]))
		return
	var mi := _garment(it.mesh) if not it.is_empty() else null
	if mi == null:
		return
	mi.visible = true
	var m := cloth_material(it, int(v[1]))
	if v[0] == Motifs.TEE:
		Motifs.wear(m, look)
	if slot == "bottom" and not _no_shoes and look.shoes.size() == 2 and Db.wardrobe_item(look.shoes[0]).mesh in ["shoes_bottes", "shoes_etoile"]:
		m.set_shader_parameter("rentre", 0.150)          # dans les bottes, pas par-dessus
	mi.material_override = m


var _back: MeshInstance3D           ## accessoire rigide porté dans le dos (ailes)


func _put_on_back(it: Dictionary, color: int) -> void:
	if _back == null:
		var b := BoneAttachment3D.new()
		b.name = "Dos"
		skeleton.add_child(b)
		b.bone_name = "Chest"
		_back = MeshInstance3D.new()
		_back.layers = 1 | 4
		b.add_child(_back)
		# le modèle est dessiné dans le repère du corps au repos : on le ramène dans celui de l'os
		_back.transform = skeleton.get_bone_global_rest(skeleton.find_bone("Chest")).affine_inverse()
	_back.mesh = _head_meshes[it.mesh]
	_back.material_override = cloth_material(it, color)
	_back.visible = true


var _pads: Array[MeshInstance3D] = []       ## genouillères et coudières


func _put_pads(it: Dictionary, color: int) -> void:
	if _pads.is_empty():
		for b: Array in [["LeftLowerLeg", 1.0, 0.0], ["RightLowerLeg", 1.0, 0.0], ["LeftLowerArm", 0.72, PI], ["RightLowerArm", 0.72, PI]]:
			if skeleton.find_bone(b[0]) < 0:
				continue
			var at := BoneAttachment3D.new()
			at.name = "Coque" + String(b[0])
			skeleton.add_child(at)
			at.bone_name = b[0]
			var mi := MeshInstance3D.new()
			mi.layers = 1 | 4
			mi.scale = Vector3.ONE * float(b[1])
			mi.rotation.y = b[2]             # le coude est derrière, le genou devant
			at.add_child(mi)
			_pads.append(mi)
	for p in _pads:
		p.mesh = _head_meshes[it.mesh]
		p.material_override = cloth_material(it, color)
		p.visible = true


func _slot_of(mesh_name: String) -> String:
	for it in Db.wardrobe["items"]:
		if it.mesh == mesh_name:
			return it.slot
	return ""


var atours: Atours                   ## lumières et petites formes d'une tenue de la Galerie
var lit := false                     ## sa tenue éclaire vraiment autour d'elle : seulement pour le joueur de ce téléphone
var _bowl: MeshInstance3D


func _glass_hat(v: Array) -> void:
	## Le verre du chapeau-bocal : il suit la tête.
	if v.is_empty():
		if _bowl:
			_bowl.visible = false
		return
	if _bowl == null:
		_bowl = Eclat.make("bocal", float(v[1]), Color("#d8f2ff"), Color.WHITE) as MeshInstance3D
		_bowl.layers = 1 | 4
		head_pivot.add_child(_bowl)
	_bowl.position = Vector3(0, float(v[0]), 0)
	_bowl.visible = true


func magic() -> Array:
	## Les effets de ce que l'on porte, dans l'ordre : la tenue d'abord, puis l'objet spécial.
	var out := []
	for slot: String in SLOTS:
		var v: Array = look.get(slot, [])
		if v.size() == 2:
			var f: String = Db.wardrobe_item(v[0]).get("fx", "")
			if f != "" and not out.has(f):
				out.append(f)
	return out


var _lift: Tween


func wonder() -> bool:
	## Le geste des tenues légendaires : on s'élève en tournant dans sa propre lumière, et l'on retombe tout doucement. Faux si ce que
	## l'on porte n'en a pas le pouvoir.
	if atours == null or not atours.legend():
		return false
	atours.burst()
	set_expression("rieur", 2.6)
	play_action("show")
	var m: Node3D = skeleton.get_parent()
	if _lift:
		_lift.kill()
	m.position.y = 0.0
	m.rotation.y = 0.0
	_lift = create_tween()
	_lift.tween_property(m, "position:y", 0.40, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_lift.parallel().tween_property(m, "rotation:y", TAU, 1.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lift.tween_property(m, "position:y", 0.0, 0.50).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_lift.tween_callback(func() -> void: m.rotation.y = 0.0)
	return true


func _apply_magic() -> void:
	var l := magic()
	if atours == null:
		if l.is_empty():
			return
		atours = Atours.new()
		atours.name = "Atours"
		atours.body = self
		atours.lit = lit
		add_child(atours)
	atours.wear(l)


static func don(l: Dictionary, id: String, color := 0) -> void:
	## Mettre un article dans une allure. Une coiffure de la Galerie (« coiffe ») se porte à la place des cheveux.
	var it := Db.wardrobe_item(id)
	if it.is_empty():
		return
	if it.slot != "coiffe":
		l[it.slot] = [id, color]
		return
	for k in Db.wardrobe.hair.size():
		if Db.wardrobe.hair[k].id == it.coiffure:
			l["hair"] = k


static func cloth_material(it: Dictionary, color_index: int) -> ShaderMaterial:
	var c: Dictionary = it.colors[clampi(color_index, 0, it.colors.size() - 1)]
	var m := ShaderMaterial.new()
	m.shader = SH_CLOTH
	if it.has("magie") or it.has("bat"):
		m.shader = SH_MAGIE
		var g: Array = it.get("magie", [0, "#ffffff", "#ffffff", 0.0])
		var t: Array = c.get("m", [g[1], g[2]])
		m.set_shader_parameter("magie", int(g[0]))
		m.set_shader_parameter("magie_a", Color(t[0]))
		m.set_shader_parameter("magie_b", Color(t[1]))
		m.set_shader_parameter("force", float(g[3]))
		m.set_shader_parameter("bruit", Eclat.BRUIT)
		if it.has("bat"):
			m.set_shader_parameter("battement", float(it.bat[0]))
			m.set_shader_parameter("bat_vite", float(it.bat[1]))
			m.set_shader_parameter("bat_axe", float(it.bat[2]))
	m.set_shader_parameter("color_a", Color(c.a))
	m.set_shader_parameter("color_b", Color(c.b))
	m.set_shader_parameter("color_c", Color(c.c))
	m.set_shader_parameter("color_d", Color(c.get("d", "#6fa65e")))
	if c.has("p"):
		m.set_shader_parameter("pattern", load("res://assets/textures/patterns/%s.png" % c.p))
		m.set_shader_parameter("pattern_color", Color(c.pc))
		m.set_shader_parameter("pattern_on", 1.0)
		m.set_shader_parameter("pattern_scale", float(it.get("scale", 7.0)))
	return m
