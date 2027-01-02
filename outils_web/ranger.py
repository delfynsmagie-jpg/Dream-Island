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

# Les sons déjà joués restent dépliés dans la mémoire du navigateur, et le moteur n'en rend jamais un seul : après quelques heures, un iPhone
# fermait la page. Ici, chaque son n'existe plus qu'une fois au lieu d'être recopié à chaque lecture, et au-delà de 140 Mo les musiques
# les plus anciennes s'en vont. Le moteur les redemande tout seul quand on les rejoue. Si une version de Godot change ce code, on s'arrête
# ici plutôt que de publier autre chose.
# Et le moteur recopiait tout le jeu (350 Mo) avant de démarrer : la page gardait les deux copies pendant près d'une minute, au moment même où
# l'île se construit. Il prend maintenant celle que la page a téléchargée.
MEMOIRE = 140 * 1000 * 1000
pj = os.path.join(d, "index.js")
js = open(pj, encoding="utf-8").read()
for avant, apres in [
	("getAudioBuffer(){return this._duplicateAudioBuffer()}", "getAudioBuffer(){this._vu=performance.now();return this._audioBuffer}"),
	("GodotAudio.samples.set(params.id,sample);return sample}static delete(id){GodotAudio.samples.delete(id)}",
		"GodotAudio.samples.set(params.id,sample);GodotAudio.Sample.ranger(sample);return sample}static delete(id){GodotAudio.samples.delete(id)}"
		"static poids(s){return s._audioBuffer?s._audioBuffer.length*s._audioBuffer.numberOfChannels*4:0}"
		"static ranger(neuf){neuf._vu=performance.now();let total=0;for(const s of GodotAudio.samples.values())total+=GodotAudio.Sample.poids(s);"
		"if(total>%d){const pris=new Set;for(const n of GodotAudio.sampleNodes.values())pris.add(n.streamObjectId);"
		"const vieux=[...GodotAudio.samples.values()].filter(s=>s!==neuf&&!pris.has(s.id)&&s._audioBuffer&&s._audioBuffer.duration>6).sort((a,b)=>(a._vu??0)-(b._vu??0));"
		"for(const s of vieux){if(total<=%d)break;total-=GodotAudio.Sample.poids(s);s.clear()}}globalThis.memoire_sons=total}" % (MEMOIRE, MEMOIRE)),
	("FS.writeFile(path,new Uint8Array(buffer))", "FS.writeFile(path,new Uint8Array(buffer),{canOwn:true})"),
]:
	assert js.count(avant) == 1, "le moteur a changé : revoir la mémoire (%s…)" % avant[:60]
	js = js.replace(avant, apres)
open(pj, "w", encoding="utf-8").write(js)

# son nom change dès que l'un des deux fichiers change : un téléphone ne garde jamais l'ancien
moteur = "moteur-" + hashlib.sha256((empreinte(os.path.join(d, "index.wasm")) + empreinte(pj)).encode()).hexdigest()[:12]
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
