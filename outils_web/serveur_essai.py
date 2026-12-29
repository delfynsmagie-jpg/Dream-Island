#!/usr/bin/env python3
"""serveur_essai.py dossier porte journal : sert le site sur cette machine, et note ce que la page en essai raconte."""
import http.server, os, sys

d, porte, journal = sys.argv[1], int(sys.argv[2]), os.path.abspath(sys.argv[3])
os.chdir(d)


class Site(http.server.SimpleHTTPRequestHandler):
	extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm", ".js": "text/javascript"}

	def log_message(self, *a):
		pass

	def do_POST(self):
		t = self.rfile.read(int(self.headers.get("Content-Length", 0)))
		with open(journal, "ab") as f:
			f.write(t + b"\n")
		self.send_response(204)
		self.end_headers()


http.server.ThreadingHTTPServer(("0.0.0.0", porte), Site).serve_forever()
