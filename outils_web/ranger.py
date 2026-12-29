#!/usr/bin/env python3
"""ranger.py dossier version : met en ordre ce que Godot vient d'exporter pour le navigateur.

- le jeu (index.pck) est coupé en morceaux de 24 Mo, qui portent leur empreinte dans leur nom ;
- le moteur (index.js, index.wasm…) prend aussi un nom à empreinte : une mise à jour ne se mélange jamais avec l'ancienne ;
- la page reçoit la liste des morceaux, le logo, les icônes et les polices.
"""
import hashlib, json, os, re, shutil, sys

ici = os.path.dirname(os.path.abspath(__file__))
jeu = os.path.dirname(ici)
d, version = sys.argv[1], sys.argv[2]
MORCEAU = 24 * 1024 * 1024


def empreinte(chemin):
	h = hashlib.sha256()
	with open(chemin, "rb") as f:
		while b := f.read(1 << 20):
			h.update(b)
	return h.hexdigest()[:12]


pck = os.path.join(d, "index.pck")
nom, morceaux = "jeu-" + empreinte(pck), []
with open(pck, "rb") as f:
	while b := f.read(MORCEAU):
		m = f"{nom}.{len(morceaux):02d}"
		with open(os.path.join(d, m), "wb") as g:
			g.write(b)
		morceaux.append([m, len(b)])
os.remove(pck)

moteur = "moteur-" + empreinte(os.path.join(d, "index.wasm"))
for s in [".js", ".wasm", ".audio.worklet.js", ".audio.position.worklet.js"]:
	os.rename(os.path.join(d, "index" + s), os.path.join(d, moteur + s))

p = os.path.join(d, "index.html")
t = open(p, encoding="utf-8").read()
t = t.replace('src="index.js"', f'src="{moteur}.js"').replace('"executable":"index"', f'"executable":"{moteur}"')
t = t.replace("/*MORCEAUX*/null/**/", json.dumps(morceaux)).replace("/*VERSION*/'essai'/**/", json.dumps(version))
assert moteur + ".js" in t and f'"executable":"{moteur}"' in t and nom in t
open(p, "w", encoding="utf-8").write(t)

for x in os.listdir(d):           # ce que Godot ajoute et qui ne sert plus
	if re.match(r"index\.(?!html$)", x):
		os.remove(os.path.join(d, x))
shutil.copy(os.path.join(ici, "garde.js"), d)
for x in ["icone_180.png", "logo.png"]:
	shutil.copy(os.path.join(ici, x), d)
shutil.copy(os.path.join(jeu, "assets/identite/icone_192.png"), d)
shutil.copy(os.path.join(jeu, "assets/identite/icone.png"), os.path.join(d, "icone_512.png"))
shutil.copy(os.path.join(jeu, "assets/identite/icone_magasin.png"), os.path.join(d, "icone_pleine.png"))
for x in ["Fredoka-SemiBold.ttf", "Nunito-Bold.ttf"]:
	shutil.copy(os.path.join(jeu, "assets/fonts", x), d)
json.dump({
	"name": "World of Living Lands", "short_name": "Living Lands", "lang": "fr", "id": "./", "start_url": "./", "scope": "./", "display": "fullscreen", "orientation": "landscape",
	"background_color": "#231e41", "theme_color": "#231e41", "categories": ["games"],
	"icons": [{"src": "icone_192.png", "sizes": "192x192", "type": "image/png"}, {"src": "icone_512.png", "sizes": "512x512", "type": "image/png"},
		{"src": "icone_pleine.png", "sizes": "512x512", "type": "image/png", "purpose": "maskable"}],
}, open(os.path.join(d, "manifeste.json"), "w"))
open(os.path.join(d, ".nojekyll"), "w").close()
print(nom, len(morceaux), "morceaux,", moteur, sum(os.path.getsize(os.path.join(d, x)) for x in os.listdir(d)) // 1000000, "Mo en tout")
