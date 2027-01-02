#!/usr/bin/env python3
"""safari_cherche.py adresse dossier : pourquoi Safari montre-t-il un fond vide ? De petites pages d'abord, puis le jeu, lu de l'intérieur."""
import base64, json, subprocess, sys, time, urllib.request

adresse, dossier = sys.argv[1], sys.argv[2]


def dis(genre, chemin, quoi=None):
	r = urllib.request.Request("http://127.0.0.1:4444" + chemin, method=genre, headers={"Content-Type": "application/json"},
		data=None if quoi is None else json.dumps(quoi).encode())
	try:
		return json.load(urllib.request.urlopen(r, timeout=180))["value"]
	except urllib.error.HTTPError as e:
		return "refus : " + e.read().decode()[:300]


pilote = subprocess.Popen(["safaridriver", "-p", "4444"])
time.sleep(3)
s = dis("POST", "/session", {"capabilities": {"alwaysMatch": {"browserName": "safari"}}})["sessionId"]
dis("POST", f"/session/{s}/window/rect", {"x": 0, "y": 0, "width": 1000, "height": 560})
n = 0


def photo(nom):
	global n
	n += 1
	x = dis("GET", f"/session/{s}/screenshot")
	with open(f"{dossier}/c{n:02d}_{nom}.png", "wb") as f:
		f.write(base64.b64decode(x))
	subprocess.run(["screencapture", "-x", "-t", "jpg", f"{dossier}/c{n:02d}_{nom}_ecran.jpg"])


def js(code, attend=False):
	return dis("POST", f"/session/{s}/execute/{'async' if attend else 'sync'}", {"script": code, "args": []})


for nom in ["deux_d", "gl_simple", "gl_godot", "gl_trois"]:
	dis("POST", f"/session/{s}/url", {"url": adresse + "essai_" + nom + ".html"})
	time.sleep(4)
	photo(nom)
	print(nom, js("return window.dit ? window.dit() : 'rien'"), flush=True)

LIRE = """const fini = arguments[arguments.length - 1], c = document.getElementById('canvas');
requestAnimationFrame(() => { const u = c.toDataURL('image/jpeg', 0.7), g = c.getContext('webgl2'), p = new Uint8Array(4);
	g.readPixels(c.width >> 1, c.height >> 1, 1, 1, g.RGBA, g.UNSIGNED_BYTE, p);
	fini(JSON.stringify({u, milieu: [...p], err: g.getError(), perdu: g.isContextLost(), attr: g.getContextAttributes(), cadre: g.getParameter(g.FRAMEBUFFER_BINDING) === null})); });"""
dis("POST", f"/session/{s}/url", {"url": adresse})
time.sleep(60)
photo("jeu")
r = js(LIRE, True)
try:
	d = json.loads(r)
	with open(f"{dossier}/c_dedans.jpg", "wb") as f:
		f.write(base64.b64decode(d.pop("u").split(",", 1)[1]))
	print("jeu, lu de l'intérieur :", d, flush=True)
except Exception as e:
	print("lecture impossible", e, str(r)[:300], flush=True)
for nom, code in [
	("transforme", "document.getElementById('canvas').style.transform = 'translateZ(0)'"),
	("presque_opaque", "document.getElementById('canvas').style.opacity = '0.999'"),
	("corps_libre", "document.body.style.position = 'static'; document.documentElement.style.position = 'static'"),
	("sans_fond", "document.body.style.background = document.documentElement.style.background = 'transparent'"),
	("sans_accueil", "document.getElementById('accueil').remove()"),
	("devant", "document.getElementById('canvas').style.zIndex = 9"),
]:
	js(code)
	time.sleep(3)
	photo(nom)
dis("POST", f"/session/{s}/window/rect", {"x": 0, "y": 0, "width": 900, "height": 520})
time.sleep(4)
photo("autre_taille")
r = js("const g = document.getElementById('canvas').getContext('webgl2'); const e = g.getExtension('WEBGL_debug_renderer_info'); return JSON.stringify({carte: e && g.getParameter(e.UNMASKED_RENDERER_WEBGL), couleur: g.drawingBufferColorSpace, format: g.drawingBufferFormat})")
print(r, flush=True)
dis("DELETE", f"/session/{s}")
pilote.kill()
