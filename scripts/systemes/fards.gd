class_name Fards
extends Systeme
## Les peintures de visage. Boréal les fait à la couture ; une fois apprises, on les remet quand on veut, chez soi, devant l'armoire.
## Elles vont sous les yeux, sur la peau de tout le monde, et les amis les voient aussi (look.fard).
##
## Jeu.state.fards = {id: 1} : celles que l'on connaît.

## id -> [nom, prix, ce qu'il faut (« », « ile:volcan », « ile:froid » ou « fete:… »), le mot de Boréal]
const TOUS := {
	"chat": ["Chat", 120, "", "Des moustaches. Ne te frotte pas aux meubles."],
	"fleurs": ["Couronne de fleurs", 120, "", "Elles ne fanent pas. C'est le seul avantage sur les vraies."],
	"tigre": ["Tigre", 160, "", "Rugis, si tu veux. Moi, je me bouche les oreilles."],
	"papillon": ["Papillon", 180, "", "Ne cligne pas trop vite des yeux. Il s'envolerait."],
	"etoiles": ["Nuit étoilée", 180, "", "J'ai compté les étoiles. Il y en a assez."],
	"arcenciel": ["Arc-en-ciel", 180, "", "De nuage en nuage, en passant par le nez."],
	"panda": ["Panda", 200, "", "Noir et blanc. Enfin quelqu'un qui a du goût."],
	"pirate": ["Pirate", 220, "", "La moustache est peinte. Le caractère, c'est à toi de le fournir."],
	"heros": ["Super-héros", 220, "", "Je n'ai pas demandé ton vrai nom. Je sais garder un secret."],
	"licorne": ["Licorne", 280, "", "La corne est peinte aussi. Tu peux passer les portes."],
	"dragon": ["Dragon", 300, "", "Trente et une écailles. J'ai la main sûre."],
	"braise": ["Braise", 300, "ile:volcan", "J'ai pris modèle sur un volcan. Il a posé sans bouger."],
	"givre": ["Givre", 300, "ile:froid", "Ça ne fond pas. J'ai vérifié sur mon propre front."],
	"coeurs": ["Petits cœurs", 100, "fete:valentin", "C'est la saison. Je n'ai rien dit, et je ne rougis pas."],
	"arlequin": ["Arlequin", 100, "fete:carnaval", "Quarante losanges. Pas un de travers."],
	"tricolore": ["Tricolore", 100, "fete:juillet", "Pour le feu d'artifice. On te verra de loin."],
	"citrouille": ["Citrouille", 100, "fete:halloween", "Effrayant. Enfin, orange."],
}

static var _tex := {}


static func image(id: String) -> Texture2D:
	if not TOUS.has(id):
		return null
	if not _tex.has(id):
		_tex[id] = load("res://assets/textures/fards/%s.png" % id)
	return _tex[id]


static func icon(id: String) -> Texture2D:
	return load("res://assets/icons/tenue/fard_%s.png" % id)


static func store() -> Dictionary:
	return Jeu.state.get_or_add("fards", {})


static func known(id: String) -> bool:
	return store().has(id) or Jeu.creative()


static func offered(id: String) -> bool:
	## Peut-on l'apprendre aujourd'hui ?
	var need: String = TOUS[id][2]
	if need == "":
		return true
	if need.begins_with("ile:"):
		return Jeu.state.calendrier.get("iles", {}).has(need.trim_prefix("ile:")) or Jeu.creative()
	return Themes.really() == need.trim_prefix("fete:")


static func price(id: String) -> int:
	## Pendant le Carnaval, c'est offert.
	return 0 if Themes.really() == "carnaval" else int(TOUS[id][1])


static func when(id: String) -> String:
	## Ce qu'il manque pour l'avoir, dit simplement.
	var need: String = TOUS[id][2]
	match need:
		"ile:volcan":
			return "Va voir l'île du Volcan"
		"ile:froid":
			return "Va voir l'île du Grand Froid"
	return "Pendant : %s" % Themes.TOUS[need.trim_prefix("fete:")].nom if Themes.TOUS.has(need.trim_prefix("fete:")) else ""


static func clean(v: Variant) -> String:
	## Reçu d'un autre joueur : un nom que l'on connaît, ou rien.
	return String(v) if v is String and TOUS.has(v) else ""


func menu(who: String) -> Array:
	if who != "boreal" or Habitants.state(who) != "installe" or not (Jeu.open("maquillage") or Jeu.loose()):
		return []
	return [{"t": "Peins-moi le visage", "vers": "action:fards"}]


func dialogue(n: String) -> bool:
	if n != "fards":
		return false
	var p := FardsPanel.new(self)
	p.set_meta("suite", func() -> void:
		if p.done != "":
			_paint(p.done)
		else:
			main.dlg._open(Residents._word("Comme tu veux. Ton visage est très bien au naturel. Presque trop.")))
	main.dialogue_panel(p, "")
	return true


func learn(id: String) -> bool:
	## Paie et apprend. Rend faux si ce n'est pas possible.
	if known(id):
		return true
	if not offered(id) or int(Jeu.state.songes) < price(id):
		return false
	Jeu.spend(price(id))
	store()[id] = 1
	Jeu.stat("maquillages")
	return true


func _paint(id: String) -> void:
	## Trois coups de pinceau, et c'est fait.
	Jeu.state.look["fard"] = id if id != "rien" else ""
	main.dlg._open(Residents._word("Un peu d'eau, un peu de savon… Voilà. Te revoilà." if id == "rien" else "Ne bouge plus. … Voilà. " + String(TOUS[id][3])))
	var a := main.player.avatar
	a.look["fard"] = Jeu.state.look.fard
	a.paint(Jeu.state.look.fard, 1.5)
	for k in 3:
		Son.play("pinceau", -5.0, 0.9 + k * 0.12)
		await get_tree().create_timer(0.42).timeout
	if id != "rien":
		main.fx.burst("etincelle", main.player.global_position + Vector3(0, 1.05, 0), 9)
		Son.play("magie", -8.0)
	Jeu.look_changed.emit()
	main.save()
