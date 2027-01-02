#!/usr/bin/env python3
"""safari_perte.py dossier nom=adresse… : le jeu garde-t-il son image dans Safari ? Un relevé toutes les cinq secondes."""
import base64, json, subprocess, sys, time, urllib.request, urllib.error

dossier = sys.argv[1]


def dis(genre, chemin, quoi=None):
	r = urllib.request.Request("http://127.0.0.1:4444" + chemin, method=genre, headers={"Content-Type": "application/json"},
		data=None if quoi is None else json.dumps(quoi).encode())
	try:
		return json.load(urllib.request.urlopen(r, timeout=180))["value"]
	except urllib.error.HTTPError as e:
		return "refus : " + e.read().decode()[:300]


POSE = """window.__j = []; window.__gl = null; window.__n = 0;
const avant = HTMLCanvasElement.prototype.getContext;
HTMLCanvasElement.prototype.getContext = function (t, a) { const r = avant.call(this, t, a); if (r && /webgl/.test(t) && this.id === 'canvas') { window.__gl = r; window.__j.push(['image', Math.round(performance.now()), JSON.stringify(a)]); } return r; };
const c = document.getElementById('canvas');
for (const n of ['webglcontextlost', 'webglcontextrestored', 'webglcontextcreationerror']) c.addEventListener(n, (e) => window.__j.push([n, Math.round(performance.now()), e.statusMessage || '']));
for (const n of ['error', 'warn']) { const v = console[n].bind(console); console[n] = (...a) => { window.__j.push([n, Math.round(performance.now()), a.map(String).join(' ').slice(0, 200)]); v(...a); }; }
addEventListener('error', (e) => window.__j.push(['erreur', Math.round(performance.now()), e.message]));
document.addEventListener('visibilitychange', () => window.__j.push(['page', Math.round(performance.now()), document.visibilityState]));
const tic = () => { window.__n++; requestAnimationFrame(tic); }; requestAnimationFrame(tic);
return 'pose';"""
LIT = """const g = window.__gl, j = window.__j.splice(0); const n = window.__n; window.__n = 0;
return JSON.stringify({perdu: g && g.isContextLost(), err: g && g.getError(), images: n, accueil: document.getElementById('accueil').hidden, fenetre: !document.getElementById('fenetre').hidden, page: document.visibilityState, dit: j})"""

for x in sys.argv[2:]:
	nom, adresse = x.split("=", 1)
	pilote = subprocess.Popen(["safaridriver", "-p", "4444"])
	time.sleep(3)
	s = dis("POST", "/session", {"capabilities": {"alwaysMatch": {"browserName": "safari"}}})["sessionId"]
	dis("POST", f"/session/{s}/window/rect", {"x": 0, "y": 0, "width": 1000, "height": 560})
	t0 = time.time()
	dis("POST", f"/session/{s}/url", {"url": adresse})
	print("==", nom, adresse, dis("POST", f"/session/{s}/execute/sync", {"script": POSE, "args": []}), flush=True)
	for k in range(26):
		time.sleep(5)
		m = subprocess.run("ps axo rss,args | grep -E 'WebKit.(WebContent|GPU)' | grep -v grep | sort -rn | awk '{n=split($2,a,\"/\"); sub(/com.apple.WebKit./,\"\",a[n]); printf \"%s %d  \", a[n], $1/1024}' | cut -c1-60; memory_pressure -Q 2>/dev/null | tail -1", shell=True, capture_output=True, text=True).stdout.replace("\n", " ")
		print(f"{time.time() - t0:5.0f} s", dis("POST", f"/session/{s}/execute/sync", {"script": LIT, "args": []}), m, flush=True)
	dis("DELETE", f"/session/{s}")
	pilote.kill()
	subprocess.run(["pkill", "-x", "Safari"])
	time.sleep(4)
