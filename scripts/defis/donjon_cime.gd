class_name DonjonCime
extends DonjonMarin
## La Forge du volcan et le Palais de glace. Mêmes règles qu'au temple : cinq salles, un roi, un coffre à ouvrir soi-même, et trois chutes
## avant de devoir recommencer.

const TEXTES := {
	"forge": {
		"porte": "La porte grince et s'ouvre…", "libre": "Salle vidée ! La porte s'ouvre", "quitter": "Tu gardes tes %d piécettes. Le coffre, lui, reste à Sire Fournaise.",
		"victoire": "Sire Fournaise te laisse son coffre !", "coeurs": "De l'eau fraîche : tous tes cœurs sont revenus !", "colere": ["", "« Pas mon armure ! Je l'ai cirée ce matin ! »", "« Là, je fume pour de bon ! »"],
		"assis": "Assis %d fois : un peu moins de piécettes en chemin",
		"chef": "Sire Fournaise", "vaincu": "Sire Fournaise est vaincu !", "compte": "%d braises en étoiles", "icone": "braise", "fini": "Forge libérée !",
	},
	"glacier": {
		"porte": "La porte de glace s'ouvre…", "libre": "Salle vidée ! La porte s'ouvre", "quitter": "Tu gardes tes %d piécettes. Le coffre, lui, reste au Roi Glaglagla.",
		"victoire": "Le Roi Glaglagla te laisse son coffre !", "coeurs": "Un chocolat chaud : tous tes cœurs sont revenus !", "colere": ["", "« Tu m'as coupé en plein refrain ! »", "« Je vais chanter PLUS FORT ! »"],
		"assis": "Assis %d fois : un peu moins de piécettes en chemin",
		"chef": "Le Roi Glaglagla", "vaincu": "Le Roi Glaglagla est vaincu !", "compte": "%d monstres de glace en étoiles", "icone": "neige", "fini": "Palais libéré !",
	},
}


func _army() -> OmbresManoir:
	var a := BetesCimes.new()
	a.ice = kind == "glacier"
	return a


func mots() -> Dictionary:
	return TEXTES[kind]


func first() -> bool:
	return Cimes.first_time(Cimes.isle_of(kind))


func pal() -> String:
	return Cimes.ILES[Cimes.isle_of(kind)].bete


func air() -> String:
	return "grotte"


func sparks() -> String:
	return "neige" if kind == "glacier" else "etincelle"
