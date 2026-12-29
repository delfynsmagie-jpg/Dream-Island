class_name Musee
extends Systeme
## Musée : on y donne un exemplaire de chaque trouvaille. Le hall garde les fossiles, et le grand Rêveur y retrouve ses os un à un.
## Les poissons et les insectes ont chacun leur galerie (SalleMusee).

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
const METALS := ["bronze", "argent", "or"]

var _nodes: Array = []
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
	show_again()
	var best: String = given[0]
	for id: String in given:
		if int(Db.items[id].get("rarete", 0)) > int(Db.items[best].get("rarete", 0)):
			best = id
	var words := ["%s ! Je n'ose pas respirer." % Db.item_name(best), "Bienvenue à %s dans la famille." % Db.with_article(best)]
	main.dlg.say_once(words[randi() % words.size()] if bones() < 4 or not BONES.any(func(b: String) -> bool: return given.has(b)) else "Le Rêveur est entier. Regarde-le. Il sourit pour de vrai, maintenant.", "surpris", "clap")
	return true


func act(i: Interactable) -> bool:
	if i.kind not in ["musee", "insecte_musee"]:
		return false
	Son.play("ui_ouvrir", -5.0)
	var p := MuseePanel.new(i.data.get("quoi", "insecte"))
	if i.data.has("id"):
		p.first = i.data.id
	p.closed.connect(show_again)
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


func show_again() -> void:
	## Quelque chose vient d'être donné : la salle où l'on est le montre tout de suite.
	if not main.inside or main.room == null:
		return
	if main.room is SalleMusee:
		(main.room as SalleMusee).refresh()
	elif main.room.lieu == "musee":
		show_all(main.room)


func show_all(r: Interieur) -> void:
	## (Ré)installe tout ce que le musée possède.
	room_left()
	var stands := []
	for p: Array in r.plan.props:
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])), Interieur.ORIGIN + Vector3(p[1], 0, p[2]))
		if p[0] == "socle":
			stands.append(t)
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


func _process(_delta: float) -> void:
	if main and main.inside and main.room is SalleMusee:
		(main.room as SalleMusee).tell_names(main.player.pos2() - Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z))
