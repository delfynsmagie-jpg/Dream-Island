class_name Interactable
extends RefCounted
## Quelque chose avec quoi le joueur peut agir : personnage, objet, arbre, porte, siège…

var kind := ""
var pos := Vector3.ZERO
var radius := 1.0          ## distance d'action
var label := ""
var icon := "main"
var priority := 0
var enabled := true
var stand := Vector2.INF   ## endroit conseillé où se placer (facultatif)
var data := {}
var extra: Array = []      ## actions secondaires proposées à côté du bouton : [[genre, texte, icône], …]


static func make(k: String, p: Vector3, r: float, text: String, ic: String, d := {}, prio := 0) -> Interactable:
	var i := Interactable.new()
	i.kind = k
	i.pos = p
	i.radius = r
	i.label = text
	i.icon = ic
	i.data = d
	i.priority = prio
	return i
