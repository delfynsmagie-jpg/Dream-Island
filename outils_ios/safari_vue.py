#!/usr/bin/env python3
"""safari_vue.py adresse dossier tours : ouvre le site dans le Safari d'un Mac et photographie ce que voit vraiment le joueur.

screencapture ne montre pas toujours une image en trois dimensions sur une machine virtuelle : ici, c'est Safari lui-même qui prend la photo.
"""
import base64, json, subprocess, sys, time, urllib.request

adresse, dossier, tours = sys.argv[1], sys.argv[2], int(sys.argv[3])


def dis(genre, chemin, quoi=None):
	r = urllib.request.Request("http://127.0.0.1:4444" + chemin, method=genre, headers={"Content-Type": "application/json"},
		data=None if quoi is None else json.dumps(quoi).encode())
	return json.load(urllib.request.urlopen(r, timeout=180))["value"]


QUOI = """const c = document.getElementById('canvas'), r = c.getBoundingClientRect(), a = document.getElementById('accueil');
const e = document.elementFromPoint(innerWidth / 2, innerHeight / 2);
return JSON.stringify({dessin: [c.width, c.height], place: [r.width, r.height], dessus: e && (e.id || e.tagName), accueil: a.hidden, voile: getComputedStyle(a).opacity,
	page: document.visibilityState, etat: document.getElementById('etat').textContent, son: globalThis.memoire_sons || 0})"""

pilote = subprocess.Popen(["safaridriver", "-p", "4444"])
time.sleep(3)
s = dis("POST", "/session", {"capabilities": {"alwaysMatch": {"browserName": "safari"}}})["sessionId"]
dis("POST", f"/session/{s}/window/rect", {"x": 0, "y": 0, "width": 1000, "height": 560})
dis("POST", f"/session/{s}/url", {"url": adresse})
for k in range(1, tours + 1):
	time.sleep(12)
	with open(f"{dossier}/vue{k * 12:03d}.png", "wb") as f:
		f.write(base64.b64decode(dis("GET", f"/session/{s}/screenshot")))
	m = subprocess.run("ps axo rss,args | grep -E 'WebKit.(WebContent|GPU)' | grep -v grep | awk '{n=split($2,a,\"/\"); printf \"%s %d Mo  \", a[n], $1/1024}'", shell=True, capture_output=True, text=True).stdout
	print(k * 12, "s", dis("POST", f"/session/{s}/execute/sync", {"script": QUOI, "args": []}), m, flush=True)
dis("DELETE", f"/session/{s}")
pilote.kill()
