class_name Musee
extends Systeme
## Musée : on y donne un exemplaire de chaque trouvaille. Les poissons nagent, les insectes brillent,
## et le grand Rêveur retrouve ses os un à un.

const KINDS := {"poisson": ["Poissons", "poisson"], "insecte": ["Insectes", "insecte"], "fossile": ["Fossiles", "fossile"]}
const BONES := ["f_crane_reveur", "f_vertebre", "f_griffe", "f_os_long"]
const STEPS := [
	[5, 300, "", "Cinq pièces ! J'ai imprimé des billets d'entrée. Ils sont gratuits, mais ils ont un joli bruit."],
	[15, 500, "telescope", "Quinze pièces ! Une famille de mouettes est venue visiter. Elles ont tout regardé de travers."],
	[30, 800, "terrarium", "Trente pièces ! Je commence à manquer d'étiquettes. Quel délicieux problème."],
	[50, 1200, "tableau_ciel", "Cinquante pièces ! J'ai dû m'asseoir. Puis me relever, parce que j'étais assis sur un trilobite."],
	[94, 3000, "aquarium", "Tout. Il ne manque plus rien. J'ai éteint les lumières et je suis resté là, à écouter. Merci."],
]
## pièces exposées pour gagner le trophée de bronze, d'argent et d'or de chaque salle
const TROPHIES := {"poisson": [8, 18, 42], "insecte": [6, 18, 40], "fossile": [4, 8, 12]}
const PER_CASE := 10
const METALS := ["bronze", "argent", "or"]
const WATER := Rect2(-1.38, 0.92, 2.76, 1.16)      ## espace de nage dans le grand aquarium

var _nodes: Array = []
var _fish: Array = []                ## [{n, a, w, c, y, z, sol}]
var _t := 0.0
var _t2 := 0.0


static func shown() -> Dictionary:
	## Pièces exposées dans le musée où l'on se trouve : le sien, ou celui de l'ami que l'on visite.
	return Jeu.visite.get("musee", {}) if Jeu.guest() else Jeu.state.musee


static func has(id: String) -> bool:
	return shown().has(id)


static func count(kind: String) -> int:
	return members(kind).filter(has).size()


static func rank(kind: String) -> int:
	## Trophée le plus haut déjà mérité : 0 (aucun) à 3 (or). Ce qui est gagné le reste, même si la collection s'agrandit.
	var n := count(kind)
	var best: int = TROPHIES[kind].filter(func(t: int) -> bool: return n >= t).size()
	for r in ([] if Jeu.guest() else [3, 2, 1]):
		if (Jeu.state.get("trophees", {}) as Dictionary).has("trophee_%s_%d" % [kind, r]):
			return maxi(best, r)
	return best


static func claim() -> Array:
	## Trophées gagnés depuis la dernière fois : ils arrivent dans la réserve, prêts à être posés.
	var won: Dictionary = Jeu.state.get_or_add("trophees", {})
	var out := []
	for kind: String in TROPHIES:
		for r in rank(kind):
			out.append("trophee_%s_%d" % [kind, r + 1])
	if Jeu.state.musee.size() >= members("poisson").size() + members("insecte").size() + members("fossile").size():
		out.append("trophee_musee")
	out = out.filter(func(id: String) -> bool: return not won.has(id))
	for id: String in out:
		won[id] = Clock.today()
		Jeu._put_away(id, 1)
		Jeu.gain(25)
	return out


static func members(kind: String) -> Array:
	return Db.items.keys().filter(func(id: String) -> bool: return Db.items[id].type == kind)


static func wanted() -> Array:
	## Trouvailles possédées que le musée n'a pas encore.
	var out := []
	for s: Array in Jeu.state.bag:
		if _good(s[0]) and not out.has(s[0]):
			out.append(s[0])
	for id: String in Jeu.pantry:
		if _good(id) and not out.has(id):
			out.append(id)
	return out


static func _good(id: String) -> bool:
	return Db.items.has(id) and KINDS.has(Db.items[id].type) and not has(id)


static func give(id: String) -> bool:
	## Donne un exemplaire au musée. Les paliers envoient une lettre de Quasar.
	if not _good(id) or not Jeu.use(id, 1):
		return false
	if Jeu.guest():
		Jeu.visite.get_or_add("musee", {})[id] = Clock.today()
		Jeu.exploit.emit("d", id, 1)
	else:
		Jeu.state.musee[id] = Clock.today()
	Jeu.stat("dons")
	Jeu.gain(6)
	Jeu.add_friendship("quasar", 1)
	var n: int = shown().size()
	for s: Array in STEPS:
		if int(s[0]) == n:
			Jeu.earn(int(s[1]))
			var plan := Jeu.learn_from("musee:%d" % n)
			var more := "\n\nJ'ajoute un vieux plan retrouvé dans les réserves : %s." % Db.item_name(plan).to_lower() if plan != "" else ""
			Courrier.deliver("quasar", "%d pièces au musée" % n, "{nom},\n\n%s\n\nCi-joint, %d piécettes de la caisse aux curiosités.%s\n\nQuasar" % [s[3], int(s[1]), more], s[2])
	return true


static func bones() -> int:
	return BONES.filter(func(id: String) -> bool: return has(id)).size()


# --- avec Quasar ----------------------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	if who != "quasar" or Habitants.state(who) != "installe" or not main.batiments.opened("musee") or Jeu.right() < Protocole.Droit.RAMASSER:
		return []
	var n := wanted().size()
	return [{"t": "Donner mes trouvailles (%d)" % n, "vers": "action:donner"}] if n > 0 else []


func dialogue(n: String) -> bool:
	if n != "donner":
		return false
	var given := []
	for id: String in wanted():
		if give(id):
			given.append(id)
	if given.is_empty():
		return false
	Son.play("succes", -4.0)
	var l := []
	for id: String in given.slice(0, 3):
		l.append([Db.icon(id), Db.item_name(id)])
	if given.size() > 3:
		l.append([Style.icon("plus"), "et %d autre%s" % [given.size() - 3, "s" if given.size() > 4 else ""]])
	main.news.push("%d don%s au musée" % [given.size(), "s" if given.size() > 1 else ""], Style.icon("musee"), l, Color("#6b56b8"))
	if main.inside and main.room.lieu == "musee":
		show_all(main.room)
	var best: String = given[0]
	for id: String in given:
		if int(Db.items[id].get("rarete", 0)) > int(Db.items[best].get("rarete", 0)):
			best = id
	var words := ["%s ! Je n'ose pas respirer." % Db.item_name(best), "Bienvenue à %s dans la famille." % Db.with_article(best)]
	main.dlg.say_once(words[randi() % words.size()] if bones() < 4 or not BONES.any(func(b: String) -> bool: return given.has(b)) else "Le Rêveur est entier. Regarde-le. Il sourit pour de vrai, maintenant.", "surpris", "clap")
	return true


func act(i: Interactable) -> bool:
	if i.kind != "musee":
		return false
	Son.play("ui_ouvrir", -5.0)
	var p := MuseePanel.new(i.data.quoi)
	p.closed.connect(func() -> void:
		if main.inside and main.room and main.room.lieu == "musee":
			show_all(main.room))
	main._open_panel(p)
	return true


# --- salles --------------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_t2 -= delta
	if _t2 > 0.0 or Jeu.away() or Jeu.creative() or Jeu.state.get("vitrine", false):
		return
	_t2 = 0.7
	for id: String in claim():
		Son.play("succes", -3.0)
		main.news.push("%s !" % Db.item_name(id), Db.icon(id), [[Style.icon("coffre"), "Il t'attend dans la réserve, pour l'exposer chez toi"], [Style.icon("musee"), "Quasar en garde un double au musée"]], Color.WHITE, 6.0)
		main.save()


func room_ready(r: Interieur) -> void:
	room_left()
	if r.lieu == "musee":
		show_all(r)


func room_left() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	_fish.clear()


func show_all(r: Interieur) -> void:
	## (Ré)installe tout ce que le musée possède.
	room_left()
	var cases := []
	var stands := []
	for p: Array in r.plan.props:
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])), Interieur.ORIGIN + Vector3(p[1], 0, p[2]))
		match p[0]:
			"grand_aquarium":
				_tank(t)
			"vitrine_papillons":
				cases.append(t)
			"socle":
				stands.append(t)
	var bugs := members("insecte")
	for k in bugs.size():
		if has(bugs[k]) and k / PER_CASE < cases.size():
			_pin(bugs[k], cases[k / PER_CASE], k % PER_CASE)
	var old := members("fossile").filter(func(id: String) -> bool: return not id in BONES)
	for k in old.size():
		if has(old[k]) and k < stands.size():
			_stand(old[k], stands[k])
	_dreamer(r)
	_trophies(r)


func _trophies(r: Interieur) -> void:
	## Sur le buffet de l'entrée : le plus beau trophée de chaque salle.
	var t: Array = r.plan.get("trophees", [])
	if t.is_empty():
		return
	var base := Transform3D(Basis(Vector3.UP, deg_to_rad(t[3])), Interieur.ORIGIN + Vector3(t[0], t[1], t[2]))
	var kinds := TROPHIES.keys()
	for k in kinds.size():
		if rank(kinds[k]) > 0:
			_add("trophee_%s_%d" % [kinds[k], rank(kinds[k])], base * Transform3D(Basis.IDENTITY, Vector3((k - 1) * 0.42, 0, 0)), 0.92)


func _add(id: String, at: Transform3D, s: float) -> MeshInstance3D:
	var mi := Modeles.show(id)
	mi.transform = at.scaled_local(Vector3.ONE * s)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(mi)
	_nodes.append(mi)
	return mi


func _tank(t: Transform3D) -> void:
	var rng := RandomNumberGenerator.new()
	var k := 0
	for id: String in members("poisson"):
		if not has(id):
			continue
		k += 1
		rng.seed = hash(id)
		var it: Dictionary = Db.items[id]
		var bb := Modeles.item(id).get_aabb()
		var long := maxf(bb.size.x, bb.size.y)
		var s := (0.17 + 0.045 * int(it.get("ombre", 2))) / maxf(long, 0.05)
		var floor_ := id in ["p_crabe", "p_homard", "p_ecrevisse", "p_sole", "p_pieuvre", "p_raie", "p_axolotl"]
		var holder := Node3D.new()
		main.add_child(holder)
		_nodes.append(holder)
		var mi := Modeles.show(id)
		mi.scale = Vector3.ONE * s
		mi.position = -bb.get_center() * s if not floor_ else Vector3(-bb.get_center().x * s, -bb.position.y * s, -bb.get_center().z * s)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
		_fish.append({"n": holder, "t": t, "a": rng.randf() * TAU, "w": rng.randf_range(0.10, 0.24) * (0.35 if floor_ else 1.0), "y": 0.54 if floor_ else rng.randf_range(WATER.position.y, WATER.end.y), "z": rng.randf_range(0.02, 0.33), "sol": floor_, "k": 1.0, "r": rng.randf_range(0.55, 1.0)})


func _pin(id: String, t: Transform3D, k: int) -> void:
	## Dix insectes par vitrine, posés la tête vers le fond.
	var bb := Modeles.item(id).get_aabb()
	var s := 0.25 / maxf(maxf(bb.size.x, bb.size.z), 0.05)
	var at := t * Transform3D(Basis(Vector3.UP, PI), Vector3(-0.58 + (k % 5) * 0.29, 0.725 - bb.position.y * s, -0.15 + (k / 5) * 0.30))
	_add(id, at, s)


func _stand(id: String, t: Transform3D) -> void:
	var bb := Modeles.item(id).get_aabb()
	var s := 0.62 / maxf(bb.size.length(), 0.05)
	_add(id, t * Transform3D(Basis(Vector3.UP, 0.25), Vector3(-bb.get_center().x * s, 0.565 - bb.position.y * s, -bb.get_center().z * s)), s)


func _dreamer(r: Interieur) -> void:
	## Le grand squelette n'est qu'un souvenir bleuté tant que ses os n'ont pas été retrouvés.
	var mi: MeshInstance3D = r.get_node_or_null("baleine")
	if mi == null:
		return
	var n := bones()
	if n >= BONES.size():
		mi.material_override = Modeles.objet()
		mi.transparency = 0.0
		return
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.albedo_color = Color(Color("#b7c6ff").lerp(Color("#fff3dd"), n / 4.0), 0.14 + 0.16 * n)
	mi.material_override = m


func _process(delta: float) -> void:
	if _fish.is_empty():
		return
	_t += delta
	for f in _fish:
		var u: float = f.a + _t * f.w * TAU * 0.5
		var x: float = cos(u) * WATER.size.x * 0.5 * f.r
		var way: float = -1.0 if sin(u) > 0.0 else 1.0
		f.k = lerpf(f.k, way, 1.0 - exp(-delta * 3.0))
		var y: float = f.y + (0.0 if f.sol else sin(_t * 0.8 + f.a) * 0.05)
		var n: Node3D = f.n
		var yaw: float = (1.0 - f.k) * 0.5 * PI
		n.transform = f.t * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.UP, sin(_t * 6.0 + f.a) * (0.0 if f.sol else 0.10)), Vector3(x, y, f.z))
