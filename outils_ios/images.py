"""Icône de l'application iPhone (1024), de l'écran d'accueil (180) et logo du chargement : tout vient de tools/art/logo.py.

python3 outils_ios/images.py
"""
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, "..", "tools", "art"))
import logo  # noqa: E402

logo.tout()
print("icone_1024.png, icone_180.png, logo.png")
