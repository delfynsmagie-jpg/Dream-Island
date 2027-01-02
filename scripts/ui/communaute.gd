class_name Communaute
extends RefCounted
## Le serveur Discord du jeu. Il s'ouvre à part, après une question claire ; les parents peuvent retirer le bouton (Réglages, Famille).

const DISCORD := "https://discord.gg/GR2xmjbvZ5"


static func shown() -> bool:
	return bool(Settings.get_v("discord"))


static func button(host: Node, size := 25) -> Bouton:
	var b := Bouton.pill("Discord", Style.LAVANDE, "message", size)
	b.name = "Discord"
	b.sound = "ui_ouvrir"
	b.pressed.connect(func() -> void: ask(host))
	return b


static func ask(host: Node) -> void:
	## On quitte le jeu pour un autre endroit : cela se dit avant, avec l'âge qu'il faut.
	var q := Question.new("Ouvrir le Discord ?", "C'est le lieu où se retrouvent les joueurs. Il s'ouvre en dehors du jeu, et il faut avoir 13 ans. Plus jeune ? Demande à un parent.", "Ouvrir", "Pas maintenant")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			ReglagesPanel.with_code(host, go))
	host.add_child(q)


static func go() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.open('%s', '_blank') || (location.href = '%s')" % [DISCORD, DISCORD], true)
	else:
		OS.shell_open(DISCORD)
