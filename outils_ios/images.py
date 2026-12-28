"""Icône de l'application iPhone (1024) et de l'écran d'accueil (180), dessinées comme celle d'Android.

python3 outils_ios/images.py
"""
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ICI, "..", "tools", "art"))
import identite as I  # noqa: E402
from PIL import Image  # noqa: E402

S = 1024
s, c = I.surf(S, S)
I.sky(c, S)
I.scene(c, S, 1.12)
im = I.to_pil(s).convert("RGB")          # l'iPhone arrondit les coins lui-même : l'image doit être pleine
im.save(os.path.join(ICI, "icone_1024.png"))
im.resize((180, 180), Image.LANCZOS).save(os.path.join(ICI, "..", "outils_web", "icone_180.png"))
logo = Image.open(os.path.join(ICI, "..", "assets", "identite", "logo.png")).convert("RGBA")
logo.resize((760, round(logo.size[1] * 760 / logo.size[0])), Image.LANCZOS).save(os.path.join(ICI, "..", "outils_web", "logo.png"))
print("icone_1024.png, icone_180.png, logo.png")
