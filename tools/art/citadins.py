"""Les habitants de Belle-Etoile : huit commercants, six futurs voisins et huit passants. Meme atelier que villageois.py,
avec de nouvelles pieces : criniere, trompe, eventail de plumes, branchies, ailes, crete, petites cornes.

Usage : python tools/art/citadins.py [noms]
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import animaux as an  # noqa: E402
import villageois as vi  # noqa: E402
from animaux import *  # noqa: E402,F403
from meshlib import *  # noqa: E402,F403
from villageois import solid  # noqa: E402

PI = np.pi
QUEUE_FINE = dict(pts=[(0, 0.360, -0.085), (0.0, 0.330, -0.170), (0.010, 0.230, -0.215), (0.020, 0.160, -0.225), (0.022, 0.110, -0.222)], r=[0.013, 0.012, 0.012, 0.036, 0.012], tris=560)
OS_FINE = [(0, 0.360, -0.085), (0.0, 0.325, -0.165), (0.010, 0.240, -0.210), (0.018, 0.175, -0.222)]

CITADINS = {
    # ------------------------------------------------------------------------------------------- commercants
    "cannelle": dict(                                                         # girafe
        dos="#F3C573", sombre="#9A5A34", creme="#FFF3DC", r=(0.202, 0.196, 0.186), joues3d=(0.100, 0.772, 0.046, 0.098, 0.082, 0.096), museau=(0, 0.766, 0.180, 0.072, 0.050, 0.060, 0.045), nez=None, naseaux="#F0D2A6", ossicones="#8A4E2C", gants=0.175, chaussettes=0.075,
        oreille=dict(genre="longue", base=(0.172, 0.938, -0.010), pointe=(0.300, 0.948, 0.002), large=0.046, plat=1.9, dedans="#F6C9B0"), queue=QUEUE_FINE, os_queue=OS_FINE, ciel=["#FFE9A8", "#FFC069", "#F0825A", "#B0507A"],
        masque=[("p", "#C27C42", [(-0.050, 1.010), (0.0, 1.030), (0.052, 1.008), (0.040, 0.955), (0.0, 0.940), (-0.040, 0.955)], False), ("p", "#C27C42", [(0.085, 1.000), (0.135, 0.975), (0.140, 0.935), (0.100, 0.940)], True), ("p", "#C27C42", [(0.172, 0.900), (0.215, 0.905), (0.230, 0.850), (0.180, 0.845)], True), ("p", "#C27C42", [(0.165, 0.815), (0.225, 0.820), (0.215, 0.765), (0.160, 0.775)], True), ("e", 0, 0.755, 0.080, 0.058, 0, "#FFF3DC", False)],
        visage=dict(iris="#7A4E2A", cil="#3a241a", sourcil="#8A4E2C", bouche="#8a4238", joue="#f5a08a", cils=2, oeil_taille=[0.0370, 0.0480], bouche_pos=[0, 0.092, 0.034], sourire=1.2, sourcils=[0.022, 0.006, 0.007, 0.10]), echelle=1.12, voix=(1.10, 0.20), chapeau="", tenue="chic+jupe+lunettes"),
    "garance": dict(                                                          # paonne
        dos="#2F78B0", sombre="#D9A441", creme="#D6EEE6", habille=False, rond=1.04, r=(0.200, 0.186, 0.186), joues3d=(0.100, 0.774, 0.040, 0.096, 0.082, 0.094), museau=None, bec="#F0BE5A", ailes=True, ventre=0.0, chaussettes=0.052, gants=9, pieds=(0.046, 0.024, 0.070), eventail=True, aigrette="#2F78B0", ciel=["#1F8A8A", "#3FBF9B", "#F2C14E", "#7A4FB0"],
        masque=[("e", 0.098, 0.868, 0.074, 0.070, -8, "#EAF7F4", True), ("e", 0.130, 0.800, 0.052, 0.030, 0, "#1F5F92", True, 0.6)],
        visage=dict(iris="#3FA58C", cil="#16304a", sourcil="#1F5F92", bouche="#f0be5a", joue="#f49ab0", cils=2, oeil_taille=[0.0340, 0.0450], paupiere=0.72, bouche_pos=[0, 0.095, 0.004], bouche_style=0, sourcils=[0.020, 0.005, 0.006, 0.18], sourire=0.4), echelle=1.02, voix=(1.20, 0.26), chapeau="", tenue="tutu+echarpe"),
    "basile": dict(                                                           # lion
        dos="#EDB866", sombre="#9A5630", creme="#FFF0D6", r=(0.212, 0.186, 0.190), joues3d=(0.108, 0.772, 0.046, 0.102, 0.084, 0.098), museau=(0, 0.772, 0.176, 0.068, 0.048, 0.056, 0.045), nez=(0, 0.804, 0.2300, 0.0260, 0.0170, 0.0150), nez_couleur="#6a3a34", criniere=True, gants=9, chaussettes=0.045,
        oreille=dict(genre="ronde", base=(0.150, 1.000, 0.020), pointe=(0.205, 1.090, 0.016), large=0.058, dedans="#F6C7A8"), queue=QUEUE_FINE, os_queue=OS_FINE, ciel=["#FFB84A", "#F0743E", "#C23B57", "#6B2D6B"],
        masque=[("e", 0, 0.752, 0.084, 0.056, 0, "#FFF0D6", False), ("e", 0.092, 0.948, 0.024, 0.013, 10, "#FFF0D6", True)],
        visage=dict(iris="#4F8F6A", cil="#3a241c", sourcil="#9A5630", bouche="#7a3a34", joue="#f29a80", oeil_taille=[0.0350, 0.0440], sourire=1.3, paupiere=0.90, sourcils=[0.024, 0.008, 0.009, 0.12]), echelle=1.06, voix=(0.90, 0.22), chapeau="", tenue="chic+jean+noeud"),
    "cumin": dict(                                                            # hamster
        dos="#EBAE68", sombre="#BC7A42", creme="#FFF8EC", r=(0.216, 0.180, 0.190), joues3d=(0.130, 0.756, 0.050, 0.122, 0.098, 0.108), museau=(0, 0.776, 0.172, 0.052, 0.040, 0.050, 0.045), nez=(0, 0.798, 0.2210, 0.0140, 0.0110, 0.0100), nez_couleur="#EE8F98", rond=1.16, ventre=0.0, gants=9, chaussettes=0.045,
        oreille=dict(genre="ronde", base=(0.138, 0.985, -0.012), pointe=(0.206, 1.080, -0.020), large=0.066, dedans="#F9CBC2"), pompon=0.026, ciel=["#FFE9C2", "#FFC27A", "#F08A5C", "#D05A78"],
        masque=[("e", 0.112, 0.752, 0.098, 0.074, 0, "#FFF8EC", True), ("e", 0, 0.752, 0.070, 0.056, 0, "#FFF8EC", False), ("p", "#FFF8EC", [(-0.018, 1.04), (0.018, 1.04), (0.026, 0.92), (0.014, 0.84), (-0.014, 0.84), (-0.026, 0.92)], False)],
        visage=dict(iris="#3E6A9A", cil="#38241c", sourcil="#9A5E30", bouche="#8a3e38", joue="#f58a78", oeil_taille=[0.0340, 0.0430], sourire=1.5, bouche_pos=[0, 0.116, 0.030], joues=0.70, sourcils=[0.020, 0.006, 0.008, 0.10]), echelle=0.93, voix=(1.26, 0.26), chapeau="casserole", tenue="tee+tablier"),
    "octave": dict(                                                           # elephant
        dos="#A3B4D2", sombre="#7486A8", creme="#EDF2FB", r=(0.214, 0.192, 0.190), joues3d=(0.110, 0.772, 0.040, 0.104, 0.086, 0.098), museau=None, trompe=True, rond=1.10, gants=9, chaussettes=0.045,
        oreille=dict(genre="ronde", base=(0.178, 0.890, -0.016), pointe=(0.372, 0.930, -0.040), large=0.150, plat=4.2, dedans="#F5BECB"), queue=QUEUE_FINE, os_queue=OS_FINE, ciel=["#DDE8FF", "#A9C1F2", "#7B86D9", "#5A4FA8"],
        masque=[("e", 0.100, 0.952, 0.024, 0.012, 10, "#C6D3EA", True)],
        visage=dict(iris="#7A5CC0", cil="#2c3448", sourcil="#6a7a9c", bouche="#6a4a68", joue="#f3a5b8", oeil_taille=[0.0330, 0.0420], oeil_pos=[0.108, 0.250], bouche_pos=[0, 0.078, 0.034], sourire=1.2, paupiere=0.88), echelle=1.12, voix=(0.70, 0.18), chapeau="helice", tenue="tee+gilet_seul+noeud+short"),
    "eglantine": dict(                                                        # chevre
        dos="#FCF6EE", sombre="#A8846C", creme="#FFFFFF", r=(0.200, 0.186, 0.186), joues3d=(0.100, 0.772, 0.045, 0.096, 0.080, 0.094), museau=(0, 0.768, 0.180, 0.056, 0.044, 0.062, 0.045), nez=(0, 0.794, 0.2400, 0.0180, 0.0110, 0.0110), nez_couleur="#E9A0A8", cornes2=("#CDB48E", 1.0), barbiche="#FFFFFF", gants=0.185, chaussettes=0.062,
        oreille=dict(genre="longue", base=(0.170, 0.922, 0.000), pointe=(0.302, 0.842, 0.022), large=0.046, plat=2.0, dedans="#F6BFC4"), pompon=0.034, ciel=["#FFF3F6", "#FFC2D4", "#F58FB0", "#A3D977"],
        masque=[("e", 0.112, 0.880, 0.066, 0.070, -12, "#EBD8C6", True, 0.8)],
        visage=dict(iris="#7FA84A", cil="#4a3630", sourcil="#A8846C", bouche="#8a4a52", joue="#f797a8", cils=2, oeil_taille=[0.0360, 0.0470], sourire=1.2, joues=0.66, sourcils=[0.018, 0.005, 0.006, -0.06]), echelle=0.99, voix=(1.32, 0.20), chapeau="fleur", tenue="robe+tablier"),
    "pistache": dict(                                                         # cameleon
        dos="#97D477", sombre="#5A9E52", creme="#F7F8CF", r=(0.214, 0.172, 0.194), joues3d=(0.112, 0.772, 0.048, 0.104, 0.080, 0.100), museau=(0, 0.772, 0.164, 0.094, 0.044, 0.054, 0.05), bosses=[((0.128, 0.900, 0.092), (0.064, 0.062, 0.062), 0.03)], nez=None, crete=[(0, 1.020, 0.070), (0, 1.075, -0.020), (0, 1.060, -0.120), (0, 0.960, -0.185)], crete_h=0.075, chaussettes=0.045, gants=0.19, ventre=0.0,
        queue=dict(pts=[(0, 0.345, -0.080), (0.0, 0.290, -0.220), (0.0, 0.330, -0.370), (0.0, 0.470, -0.400), (0.0, 0.540, -0.310), (0.0, 0.470, -0.250), (0.0, 0.420, -0.310)], r=[0.044, 0.042, 0.036, 0.032, 0.026, 0.020, 0.012], tris=1100), os_queue=[(0, 0.350, -0.080), (0, 0.295, -0.210), (0, 0.330, -0.355), (0, 0.470, -0.385)], ciel=["#6BD0A0", "#F7D95A", "#F08A5B", "#B56BD6"],
        masque=[("p", "#F7F8CF", [(0, 0.795), (0.100, 0.800), (0.190, 0.822), (0.26, 0.79), (0.26, 0.62), (0, 0.60), (-0.26, 0.62), (-0.26, 0.79), (-0.190, 0.822), (-0.100, 0.800)], False), ("e", 0.022, 0.846, 0.0050, 0.0036, 0, "#5A9E52", True), ("e", 0.050, 0.985, 0.026, 0.016, 0, "#7CC062", True), ("e", 0.200, 0.850, 0.020, 0.014, 0, "#7CC062", True)],
        visage=dict(iris="#E8743C", cil="#2c4a2c", sourcil="#5A9E52", bouche="#8a3f3f", joue="#ffa58a", oeil_pos=[0.126, 0.282], oeil_taille=[0.0370, 0.0410], sourcils_pos=[0.126, 0.352], sourcils=[0.016, 0.004, 0.005, 0.1], bouche_pos=[0, 0.158, 0.056], sourire=1.5, joues=0.62), echelle=0.95, voix=(1.40, 0.34), chapeau="grelots", tenue="tee+short+noeud"),
    "tamaris": dict(                                                          # panda
        dos="#FFFFFF", sombre="#3C3D50", creme="#FFFFFF", r=(0.224, 0.190, 0.192), joues3d=(0.116, 0.772, 0.044, 0.108, 0.086, 0.100), museau=(0, 0.774, 0.166, 0.056, 0.042, 0.048, 0.045), nez=(0, 0.802, 0.2150, 0.0200, 0.0140, 0.0120), nez_couleur="#33333f", rond=1.12, gants=0.045, chaussettes=0.235, ventre=0.0,
        oreille=dict(genre="ronde", base=(0.150, 0.985, -0.012), pointe=(0.222, 1.090, -0.020), large=0.070, dedans="#5A5B70", bout=-1.0), pompon=0.040, ciel=["#FFFFFF", "#E3E9FF", "#B9A7F2", "#6E5BB8"],
        masque=[("e", 0.106, 0.862, 0.058, 0.070, 28, "#3C3D50", True)],
        visage=dict(iris="#8A6A4A", cil="#26263a", sourcil="#8a8aa0", bouche="#5a3a48", joue="#f7a9b8", oeil_taille=[0.0330, 0.0420], paupiere=0.86, sourire=1.1, sourcils=[0.018, 0.005, 0.006, -0.10], joues=0.60), echelle=1.05, voix=(1.02, 0.10), chapeau="fleur", tenue="pull+jupe+foulard"),
    # ------------------------------------------------------------------------------------------- futurs voisins
    "zephyr": dict(                                                           # zebre
        dos="#FCFAF7", sombre="#33344A", creme="#FFFFFF", r=(0.204, 0.190, 0.186), joues3d=(0.102, 0.772, 0.046, 0.098, 0.082, 0.096), museau=(0, 0.766, 0.180, 0.070, 0.050, 0.060, 0.045), nez=None, naseaux="#6A6A82", crete=[(0, 1.030, 0.110), (0, 1.105, 0.010), (0, 1.060, -0.130), (0, 0.930, -0.200), (0, 0.760, -0.190)], crete_h=0.085, gants=0.175, chaussettes=0.075,
        oreille=dict(genre="pointue", base=(0.132, 0.978, -0.020), pointe=(0.182, 1.128, -0.030), large=0.054, dedans="#F3B9C0", bout=0.70), queue=QUEUE_FINE, os_queue=OS_FINE, ciel=["#3BC9DB", "#7A66F2", "#F06595", "#FFD43B"],
        masque=[("p", "#33344A", [(0.060, 1.045), (0.085, 1.040), (0.052, 0.955), (0.040, 0.960)], True), ("p", "#33344A", [(0.118, 1.020), (0.142, 1.008), (0.086, 0.935), (0.076, 0.945)], True), ("p", "#33344A", [(0.215, 0.905), (0.222, 0.878), (0.160, 0.876), (0.160, 0.886)], True), ("p", "#33344A", [(0.225, 0.850), (0.226, 0.822), (0.150, 0.812), (0.150, 0.822)], True), ("p", "#33344A", [(0.215, 0.795), (0.208, 0.768), (0.130, 0.766), (0.132, 0.776)], True), ("p", "#33344A", [(-0.012, 0.970), (0.012, 0.970), (0.006, 0.880), (-0.006, 0.880)], False), ("e", 0, 0.752, 0.078, 0.052, 0, "#55566E", False)],
        visage=dict(iris="#3FA0C8", cil="#23243a", sourcil="#33344A", bouche="#3a2a3a", joue="#f59aa8", oeil_taille=[0.0350, 0.0450], paupiere=0.84, bouche_pos=[0, 0.092, 0.034], sourire=1.1, sourcils=[0.024, 0.007, 0.009, 0.20]), echelle=1.05, voix=(0.98, 0.22), chapeau="", tenue="sweat+jean"),
    "pepin": dict(                                                            # poussin
        dos="#FFDD55", sombre="#F2923E", creme="#FFEFA0", habille=False, rond=1.20, r=(0.210, 0.190, 0.192), joues3d=(0.108, 0.774, 0.040, 0.104, 0.086, 0.098), museau=None, bec="#F59A3C", ailes=True, ventre=0.0, chaussettes=0.052, gants=9, pieds=(0.046, 0.022, 0.068),
        epi=[((0, 1.01, -0.01), (0.006, 1.075, -0.015), (0.030, 1.115, 0.010), 0.024), ((0, 1.01, -0.05), (-0.010, 1.065, -0.065), (-0.036, 1.095, -0.055), 0.022)], pompon=0.034, ciel=["#FFF7C2", "#FFE066", "#FFB84A", "#FF8A5C"],
        masque=[("e", 0.112, 0.800, 0.050, 0.036, 0, "#FFC83D", True, 0.5)],
        visage=dict(iris="#5A4A3A", cil="#4a3420", sourcil="#D99A2C", bouche="#f59a3c", joue="#ff9a7a", oeil_taille=[0.0340, 0.0430], bouche_pos=[0, 0.095, 0.004], bouche_style=0, sourcils=[0.018, 0.006, 0.007, 0.16], sourire=0.4, joues=0.70), echelle=0.80, voix=(1.62, 0.22), chapeau="explorateur", tenue="echarpe"),
    "ondine": dict(                                                           # axolotl
        dos="#FFB9CB", sombre="#E8799B", creme="#FFE9EF", r=(0.232, 0.170, 0.192), joues3d=(0.126, 0.774, 0.046, 0.112, 0.080, 0.102), museau=(0, 0.772, 0.158, 0.108, 0.042, 0.050, 0.05), nez=None, branchies=True, chaussettes=0.045, gants=9, ventre=0.0,
        queue=dict(pts=[(0, 0.345, -0.080), (0.0, 0.270, -0.200), (0.010, 0.230, -0.330), (0.030, 0.260, -0.450), (0.050, 0.330, -0.530)], r=[0.044, 0.056, 0.062, 0.048, 0.010], tris=900), os_queue=[(0, 0.350, -0.080), (0, 0.280, -0.190), (0.010, 0.240, -0.310), (0.026, 0.262, -0.430)], ciel=["#FF8FB1", "#F0559A", "#A94FD0", "#5A5AE0"],
        masque=[("p", "#FFE9EF", [(0, 0.790), (0.110, 0.795), (0.200, 0.815), (0.27, 0.79), (0.27, 0.62), (0, 0.60), (-0.27, 0.62), (-0.27, 0.79), (-0.200, 0.815), (-0.110, 0.795)], False), ("e", 0.022, 0.846, 0.0046, 0.0034, 0, "#E8799B", True), ("e", 0.080, 0.985, 0.012, 0.009, 0, "#F598B2", True), ("e", 0.052, 0.965, 0.008, 0.006, 0, "#F598B2", True)],
        visage=dict(iris="#7A4FC0", cil="#5a2a48", sourcil="#E8799B", bouche="#a04468", joue="#ff8fa8", cils=2, oeil_pos=[0.124, 0.236], oeil_taille=[0.0330, 0.0410], bouche_pos=[0, 0.156, 0.058], sourire=1.4, joues=0.72, sourcils_pos=[0.120, 0.306], sourcils=[0.016, 0.004, 0.005, 0.0]), echelle=0.94, voix=(1.46, 0.24), chapeau="", tenue="robe"),
    "safran": dict(                                                           # tigresse
        dos="#F5A24E", sombre="#5A3230", creme="#FFF6E8", r=(0.218, 0.188, 0.190), joues3d=(0.112, 0.772, 0.044, 0.106, 0.084, 0.100), museau=(0, 0.772, 0.172, 0.064, 0.044, 0.050, 0.045), nez=(0, 0.798, 0.2200, 0.0190, 0.0125, 0.0120), nez_couleur="#E07A7E",
        meches=[((0.176, 0.790, 0.004), (0.234, 0.780, -0.006), (0.280, 0.760, -0.022), 0.036), ((0.168, 0.750, 0.010), (0.220, 0.726, 0.002), (0.260, 0.696, -0.012), 0.034)], oreille=dict(genre="ronde", base=(0.146, 0.985, -0.014), pointe=(0.206, 1.078, -0.022), large=0.060, dedans="#FBE0CC", bout=0.75), gants=0.18, chaussettes=0.075, ventre=0.0,
        queue=dict(pts=[(0, 0.350, -0.075), (0.0, 0.250, -0.200), (-0.040, 0.300, -0.350), (-0.080, 0.480, -0.370), (-0.040, 0.620, -0.300)], r=[0.032, 0.036, 0.038, 0.040, 0.026], tris=1000), os_queue=[(0, 0.350, -0.080), (-0.008, 0.270, -0.210), (-0.044, 0.320, -0.335), (-0.070, 0.460, -0.350)], ciel=["#FFB24A", "#F2703E", "#B23A6B", "#4A2C6B"],
        masque=[("e", 0.048, 0.752, 0.072, 0.054, 0, "#FFF6E8", True), ("e", 0.094, 0.952, 0.034, 0.018, 14, "#FFF6E8", True), ("p", "#5A3230", [(-0.014, 1.055), (0.014, 1.055), (0.007, 0.975), (-0.007, 0.975)], False), ("p", "#5A3230", [(0.040, 1.045), (0.062, 1.036), (0.046, 0.978), (0.036, 0.982)], True), ("p", "#5A3230", [(0.24, 0.880), (0.24, 0.856), (0.172, 0.850), (0.174, 0.858)], True), ("p", "#5A3230", [(0.24, 0.832), (0.24, 0.808), (0.168, 0.812), (0.170, 0.820)], True)],
        visage=dict(iris="#5FA85A", cil="#38201f", sourcil="#5A3230", bouche="#8a3a3e", joue="#f58a78", cils=2, oeil_incline=0.12, oeil_taille=[0.0360, 0.0460], sourire=1.3, sourcils=[0.022, 0.006, 0.008, 0.14]), echelle=1.03, voix=(1.14, 0.20), chapeau="", tenue="tee+jogging+baskets"),
    "bergamote": dict(                                                        # chauve-souris
        dos="#8A79BC", sombre="#4B3F78", creme="#EFE6FA", r=(0.206, 0.182, 0.186), joues3d=(0.104, 0.772, 0.045, 0.100, 0.080, 0.096), museau=(0, 0.774, 0.170, 0.050, 0.038, 0.048, 0.045), nez=(0, 0.796, 0.2150, 0.0150, 0.0105, 0.0100), nez_couleur="#D9789A", ailerons=("chauve", 1.0), gants=9, chaussettes=0.045,
        meches=[((0.160, 0.764, 0.012), (0.202, 0.746, 0.004), (0.232, 0.716, -0.008), 0.030)], epi=[((0, 1.01, 0.04), (0.006, 1.056, 0.05), (0.024, 1.076, 0.07), 0.024)], oreille=dict(genre="pointue", base=(0.124, 0.975, -0.012), pointe=(0.240, 1.232, -0.028), large=0.092, dedans="#F3B3D2", bout=0.86), pompon=0.026, ciel=["#4A3A8A", "#7A55C8", "#C27AE0", "#FFD0E8"],
        masque=[("e", 0, 0.756, 0.086, 0.060, 0, "#EFE6FA", False), ("e", 0.096, 0.866, 0.066, 0.070, 0, "#A899D6", True, 0.8)],
        visage=dict(iris="#E0A33C", cil="#2a2348", sourcil="#4B3F78", bouche="#6b3a5c", joue="#f59ac0", cils=2, oeil_taille=[0.0390, 0.0500], paupiere=0.80, sourire=1.0, sourcils=[0.018, 0.005, 0.006, 0.06], joues=0.62), echelle=0.95, voix=(1.36, 0.12), chapeau="", tenue="pull+jupe"),
    "braise": dict(                                                           # petite dragonne
        dos="#F0705A", sombre="#A33A54", creme="#FFE9C4", r=(0.212, 0.184, 0.192), joues3d=(0.110, 0.772, 0.046, 0.104, 0.084, 0.100), museau=(0, 0.772, 0.178, 0.078, 0.050, 0.060, 0.045), nez=None, naseaux="#F58A72", cornes2=("#FFE0A0", 0.82), crete=[(0, 1.045, 0.060), (0, 1.085, -0.050), (0, 1.020, -0.160), (0, 0.880, -0.205)], crete_h=0.060, ailerons=("dragon", 1.0), habille=False, rond=1.10, ventre=0.088, ventre_bas=0.200, gants=9, chaussettes=0.045,
        oreille=dict(genre="pointue", base=(0.176, 0.930, -0.010), pointe=(0.286, 0.985, -0.040), large=0.050, dedans="#FFD0A0"), queue=dict(pts=[(0, 0.345, -0.080), (0.0, 0.230, -0.220), (0.020, 0.200, -0.370), (0.050, 0.290, -0.490), (0.060, 0.400, -0.530)], r=[0.066, 0.060, 0.044, 0.030, 0.040], tris=1000), os_queue=[(0, 0.350, -0.080), (0, 0.250, -0.210), (0.018, 0.215, -0.345), (0.042, 0.280, -0.460)], ciel=["#FFE45C", "#FF9A3C", "#F0487A", "#7A4FE0"],
        masque=[("e", 0, 0.752, 0.088, 0.054, 0, "#FFE9C4", False), ("e", 0.150, 0.925, 0.016, 0.012, 0, "#D9546A", True), ("e", 0.176, 0.895, 0.012, 0.009, 0, "#D9546A", True), ("e", 0.120, 0.950, 0.011, 0.008, 0, "#D9546A", True)],
        visage=dict(iris="#F2B33C", cil="#4a1f30", sourcil="#A33A54", bouche="#7a2a3c", joue="#ffb08a", oeil_taille=[0.0370, 0.0470], bouche_pos=[0, 0.090, 0.034], sourire=1.5, sourcils=[0.022, 0.007, 0.008, 0.22], joues=0.62), echelle=0.90, voix=(1.44, 0.32), chapeau="", tenue="foulard"),
}

## les passants : un modele deja la, un autre pelage, un autre ciel, une autre garde-robe
VARIANTES = {
    "nougat": dict(base="caramel", dos="#F8F2E8", sombre="#C49A72", ciel=["#FFF8E8", "#FFDFB0", "#F6B48A", "#C98AB0"], masque=[("e", 0.112, 0.872, 0.074, 0.082, -8, "#C98F5E", False), ("e", 0, 0.758, 0.088, 0.060, 0, "#FFFFFF", False)], visage=dict(iris="#5A8FBF", sourcil="#C49A72"), echelle=0.98, voix=(1.12, 0.24)),
    "myrtille": dict(base="praline", dos="#8FA0CF", sombre="#5F6EA0", ciel=["#DCE6FF", "#A9B9F2", "#7F86DB", "#5B4FA8"], masque=[("e", 0, 0.752, 0.072, 0.052, 0, "#F2F5FF", False), ("e", 0.095, 0.955, 0.020, 0.011, 12, "#F2F5FF", True)], visage=dict(iris="#6A4FB0", sourcil="#5F6EA0"), echelle=0.86, voix=(1.58, 0.18)),
    "reglisse": dict(base="brume", dos="#57536A", sombre="#37344A", ciel=["#8A86A8", "#6A7FC0", "#9A6BC8", "#F0A0C8"], masque=[("e", 0, 0.752, 0.075, 0.052, 0, "#CFCBE0", False), ("e", 0.10, 0.955, 0.030, 0.016, 12, "#CFCBE0", True, 0.8)], visage=dict(iris="#9FD06A", cil="#22202f", sourcil="#2e2b3c"), echelle=0.98, voix=(1.22, 0.10)),
    "grenadine": dict(base="grisou", dos="#F2A864", sombre="#C96F42", ciel=["#FFD9A0", "#FF9A7A", "#E85A7A", "#8A3F8A"], masque=[("e", 0, 0.752, 0.092, 0.062, 0, "#FFF7EC", False), ("e", 0.050, 0.745, 0.070, 0.056, 0, "#FFF7EC", True), ("p", "#D07A48", [(-0.014, 1.06), (0.014, 1.06), (0.008, 0.985), (-0.008, 0.985)], False), ("p", "#D07A48", [(0.040, 1.05), (0.064, 1.04), (0.048, 0.978), (0.036, 0.982)], True), ("p", "#D07A48", [(0.24, 0.862), (0.175, 0.850), (0.172, 0.838), (0.24, 0.838)], True)], visage=dict(iris="#5FA88A", sourcil="#B8623A", cils=2), echelle=0.98, voix=(1.30, 0.20)),
    "igloo": dict(base="honore", dos="#F5F7FB", sombre="#C3CFE2", ciel=["#FFFFFF", "#DDEBFF", "#A9CDF2", "#7FA8E0"], masque=[("e", 0, 0.772, 0.092, 0.066, 0, "#FFFFFF", False), ("e", 0.088, 0.950, 0.020, 0.012, 8, "#D5DEEC", True)], visage=dict(iris="#4F8FC8", cil="#2a3448", sourcil="#A9B7CF", bouche="#6a4a5a"), echelle=1.18, voix=(0.66, 0.12)),
    "mistral": dict(base="sirius", dos="#EDF1F8", sombre="#A9B7D0", ciel=["#E9F6FF", "#B9DCF5", "#8FB0E8", "#6A6FC8"], masque=[("e", 0.056, 0.760, 0.074, 0.056, 0, "#FFFFFF", True), ("e", 0, 0.745, 0.060, 0.045, 0, "#FFFFFF", False), ("p", "#A9B7D0", [(-0.016, 1.05), (0.016, 1.05), (0.010, 0.95), (0, 0.90), (-0.010, 0.95)], False)], visage=dict(iris="#4FA8B8", sourcil="#8A99B8", sourire=1.1), echelle=1.06, voix=(0.86, 0.16)),
    "mimosa": dict(base="colvert", dos="#FFF3D0", sombre="#F2923E", ciel=["#FFF6C8", "#FFE07A", "#FFC04A", "#F59A5A"], masque=[("e", 0.110, 0.800, 0.052, 0.036, 0, "#FFD9A0", True, 0.6)], visage=dict(iris="#7A5A3A", cil="#4a3a2a", sourcil="#D9A84A", cils=2, paupiere=0.95, sourcils=[0.018, 0.006, 0.007, 0.05]), echelle=0.92, voix=(1.36, 0.24)),
    "galet": dict(base="ventose", dos="#D2C09A", sombre="#A08C68", ciel=["#4A4A7A", "#7A6FB8", "#B9A0DC", "#F0D8E8"], masque=[("e", 0, 0.748, 0.120, 0.052, 0, "#F6EED8", False), ("e", 0.020, 0.812, 0.0048, 0.0036, 0, "#8A7856", True), ("e", 0.160, 0.880, 0.020, 0.014, 0, "#BCA880", True)], visage=dict(iris="#6A7A4A", sourcil="#A08C68", paupiere=0.70), echelle=0.98, voix=(0.74, 0.08)),
}


# ----------------------------------------------------------------------------------------- pieces nouvelles
def ossicones(A, RIG):
    ms = []
    for s in (1, -1):
        ms += [sweep(np.array([(0.070 * s, 1.010, -0.010), (0.080 * s, 1.070, -0.014), (0.084 * s, 1.125, -0.012)]), np.array([0.018, 0.014, 0.013]), 8, "soft", hexc(A["dos"])), ellipsoid((0.024, 0.026, 0.024), (0.085 * s, 1.140, -0.012), 10, 8)]
    a, b = solid([ms[0], ms[2]], A["dos"]), solid([ms[1], ms[3]], A["ossicones"]); return a + b


def horns2(A, RIG):
    """Petites cornes recourbees vers l'arriere."""
    c, k = A["cornes2"]; ms = [sweep(np.array([(0.072 * s, 1.005, 0.010), (0.086 * s, 1.005 + 0.085 * k, -0.015), (0.112 * s, 1.005 + 0.125 * k, -0.080 * k - 0.010), (0.130 * s, 1.005 + 0.100 * k, -0.150 * k)]), np.array([0.023, 0.020, 0.014, 0.005]), 9, "soft", hexc(c), n=14) for s in (1, -1)]; return solid(ms, c)


def goatee(A, RIG):
    m = sdf_mesh(lambda p: np.minimum.reduce([sd_tube(p, [(x, 0.735, 0.196), (x * 1.3, 0.690, 0.208), (x * 0.6, 0.640, 0.200)], [0.024, 0.017, 0.004], 7) for x in (-0.014, 0.014)]), (-0.06, 0.62, 0.14), (0.06, 0.78, 0.25), 0.006, 360, "soft", hexc(A["barbiche"])); return solid([m], A["barbiche"])


def trunk(A, RIG):
    """La trompe : un cor de chasse souple, sans grand detail, avec son bout clair."""
    pts = np.array([(0, 0.812, 0.150), (0, 0.792, 0.225), (0, 0.735, 0.268), (0, 0.690, 0.285), (0, 0.676, 0.325), (0, 0.700, 0.350)])
    m = sdf_mesh(lambda p: sd_tube(p, pts, [0.056, 0.050, 0.041, 0.035, 0.031, 0.030], 16) + 0.0022 * np.cos((p[:, 1] - p[:, 2] * 0.7) * F32(230.0)).astype(F32), (-0.09, 0.62, 0.08), (0.09, 0.90, 0.41), 0.0068, 1000, "soft", hexc(A["dos"]), ao=0.04)
    e = ellipsoid((0.024, 0.010, 0.022), (0, 0.720, 0.360), 10, 6); return solid([m], A["dos"]) + solid([e], "#F5BECB")


def mane(A, RIG):
    """Criniere : trois rangs de meches qui rayonnent autour du visage."""
    rng = np.random.default_rng(8); L = []
    for rang, (n, r0, r1, z0, z1, q) in enumerate(((15, 0.180, 0.302, 0.045, 0.010, 0.050), (14, 0.165, 0.318, -0.040, -0.080, 0.056), (11, 0.120, 0.260, -0.120, -0.190, 0.058))):
        for k in range(n):
            a = (k + 0.5 * (rang % 2)) / n * 2 * PI; c, s = np.sin(a), np.cos(a)
            if s < -0.86 and rang == 0: continue                              # le menton reste libre
            w = 0.92 if s < 0 else 1.0; j = rng.uniform(-0.12, 0.12); c2, s2 = np.sin(a + j), np.cos(a + j)
            L.append([(c * r0, 0.858 + s * r0 * 0.94, z0), (c * (r0 + r1) / 2, 0.858 + s * (r0 + r1) / 2 * 0.94 * w, (z0 + z1) / 2 + 0.012), (c2 * r1, 0.858 + s2 * r1 * 0.96 * w, z1), q])

    def fn(p):
        d = smax(sd_ellipsoid(p, (0, 0.858, -0.040), (0.236, 0.216, 0.176)), p[:, 2] - F32(0.050), 0.02)
        for a, b, c, q in L: d = smin(d, sd_tube(p, [a, b, c], [q, q * 0.80, 0.008], 7), 0.016)
        return smax(d, -sd_ellipsoid(p, (0, 0.835, 0.120), (0.178, 0.168, 0.110)), 0.016)
    m = sdf_mesh(fn, (-0.36, 0.52, -0.27), (0.36, 1.22, 0.14), 0.0112, 2600, "sky_fur", (1, 1, 1), ao=0.06); q = m.v - np.array([0, 0.858, 0]); r = np.hypot(q[:, 0], q[:, 1]); an.sky_uv(m, (r - 0.15) / 0.20 + np.clip(-q[:, 2], 0, 0.2) * 1.2, np.arctan2(q[:, 0], q[:, 1])); return [m]


def crest(A, RIG):
    """Crete : une rangee de pointes qui suit la ligne du dos de la tete."""
    C = bezier(np.array(A["crete"], float), 40); n = 7; ms = []; h = A.get("crete_h", 0.07); mid = np.array([0, 0.858, -0.02])
    for k in range(n):
        t = (k + 0.35) / n; i = int(t * 38); c = C[i]; o = c - mid; o = o / np.linalg.norm(o); b = C[min(i + 3, 39)] - C[max(i - 3, 0)]; b /= np.linalg.norm(b); L = h * (0.75 + 0.55 * np.sin(t * PI))
        ms.append(([tuple(c - o * 0.030), tuple(c + o * L * 0.45 + b * 0.012), tuple(c + o * L + b * 0.045)], [0.034, 0.024, 0.005]))
    m = sdf_mesh(lambda p: np.minimum.reduce([sd_tube(p * P_((1.5, 1, 1)), a, r, 7) / 1.5 for a, r in ms]), C.min(0) - 0.13, C.max(0) + 0.13, 0.0088, 900, "sky_fur", (1, 1, 1), ao=0.04); k = np.linalg.norm(m.v[:, None] - C[None], axis=2).argmin(1); an.sky_uv(m, k / 39.0, m.v[:, 0] * 9); return [m]


def gills(A, RIG):
    """Branchies de l'axolotl : trois plumes de chaque cote."""
    T_ = []
    for s in (1, -1):
        for y, tip, L in ((0.945, (0.320, 1.085, -0.045), 1.0), (0.890, (0.372, 0.935, -0.050), 1.0), (0.830, (0.338, 0.790, -0.040), 0.9)):
            a = np.array([0.190 * s, y, -0.020]); b = np.array([tip[0] * s, tip[1], tip[2]]); m = (a + b) / 2 + np.array([0, 0.018, 0.014]); C = bezier(np.array([a, m, b]), 12); T_.append(([tuple(a), tuple(m), tuple(b)], [0.024, 0.019, 0.010])); d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, [0, 0, 1.0])
            for k in range(3, 12, 2):
                for q in (1, -1): e = C[k] + u * q * 0.040 * (1.15 - k / 14) + d * 0.022; T_.append(([tuple(C[k]), tuple(e)], [0.0135, 0.0060]))
    m = sdf_mesh(lambda p: np.minimum.reduce([sd_tube(p, a, r, 6) if len(a) > 2 else sd_capsule(p, a[0], a[1], r[0], r[1]) for a, r in T_]), (-0.42, 0.72, -0.12), (0.42, 1.15, 0.06), 0.0082, 1700, "sky_fur", (1, 1, 1), ao=0.03); an.sky_uv(m, (np.abs(m.v[:, 0]) - 0.17) / 0.20, m.v[:, 1] * 6); return [m]


def tuft(A, RIG):
    """Aigrette de la paonne : quatre brins, quatre perles."""
    ms, b = [], []
    for k in range(4):
        x = (k - 1.5) * 0.040; ms.append(sweep(np.array([(x * 0.3, 1.020, 0.0), (x * 0.8, 1.080, -0.010), (x * 1.5, 1.130, -0.030)]), 0.0050, 5, "soft", hexc(A["aigrette"]), n=7)); b.append(ellipsoid((0.0160,) * 3, (x * 1.55, 1.142, -0.034), 9, 7))
    s = b[0]
    for q in b[1:]: s = merge([s, q])
    an.sky_uv(s, np.full(len(s.v), 0.55), s.v[:, 0] * 9); s.c[:, :3] = 1; return solid(ms, A["aigrette"]) + [s]


def fan(A, RIG):
    """L'eventail de la paonne, ouvert dans son dos."""
    ms = []; O = np.array([0, 0.350, -0.115])
    for rang, (n, L, w, dz) in enumerate(((11, 0.470, 0.056, -0.052), (10, 0.360, 0.050, -0.022))):
        for k in range(n):
            a = np.radians(np.linspace(-80, 80, n)[k]); d = np.array([np.sin(a), np.cos(a), 0]); u = np.array([np.cos(a), -np.sin(a), 0]); t = np.linspace(0, 1, 9); half = np.interp(t, [0, 0.45, 0.78, 0.92, 1.0], [0.012, 0.030, w, w * 0.80, 0.004]); V, U = [], []
            for i, q in enumerate(t):
                for j in (-1, 0, 1): V.append(O + d * L * q + u * half[i] * j + np.array([0, 0, dz - 0.055 * q * q + (0.010 if j == 0 else 0) + 0.004 * (k % 2)])); U.append((0.5 + j * 0.02 + k * 0.07, 0.12 + 0.80 * q))
            m = Mesh(np.array(V), grid_faces(9, 3), uv=np.array(U), mat="sky_fur"); m.smooth_normals_by_position()
            if m.n[:, 2].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; b.c[:, :3] = 1; m.c[:, :3] = 1; ms += [m, b]
            e = ellipsoid((0.019, 0.024, 0.006), (0, 0, 0), 9, 6); e.transform(T(*(O + d * L * 0.80 + np.array([0, 0, dz - 0.028]))) @ Rz(-np.degrees(a))); an.sky_uv(e, np.full(len(e.v), 0.02), e.v[:, 0] * 3); e.c[:, :3] = 1; ms.append(e)
    m = merge(ms); m.mat = "sky_fur"; return skin_rigid_(m, RIG, "Hips")


def wings(A, RIG):
    """Deux petites ailes dans le dos, qui suivent la poitrine."""
    kind, k = A["ailerons"]; ms = []
    P = [(0.0, 0.0), (0.050, 0.105), (0.155, 0.165), (0.290, 0.150), (0.255, 0.075), (0.268, 0.005), (0.190, 0.022), (0.150, -0.050), (0.090, -0.005), (0.040, -0.045)] if kind == "chauve" else [(0.0, 0.0), (0.040, 0.110), (0.120, 0.190), (0.250, 0.215), (0.225, 0.130), (0.250, 0.060), (0.175, 0.060), (0.165, -0.010), (0.100, 0.015), (0.050, -0.040)]
    for s in (1, -1):
        m = extrude([(x * k, y * k) for x, y in P], 0.012, "sky_fur", (1, 1, 1), bevel=0.004); q = m.v.copy(); an.sky_uv(m, np.hypot(q[:, 0], q[:, 1]) / 0.34, q[:, 1] * 4)
        if s < 0: m.v = m.v * np.array([-1, 1, 1], m.v.dtype); m.n = m.n * np.array([-1, 1, 1], m.n.dtype); m.f = m.f[:, ::-1]
        m.transform(T(0.030 * s, 0.480, -0.112) @ Ry(24 * s) @ Rz(8 * s)); ms.append(m)
        rib = sweep(np.array([(0, 0, 0), (0.055 * s, 0.110, 0), (0.165 * s, 0.178 if kind == "chauve" else 0.205, 0), (0.292 * s, 0.152 if kind == "chauve" else 0.218, 0)]) * k, np.array([0.013, 0.012, 0.010, 0.005]), 6, "sky_fur", (1, 1, 1), n=14); an.sky_uv(rib, np.full(len(rib.v), 0.05), rib.v[:, 0]); rib.c[:, :3] = 1; rib.transform(T(0.030 * s, 0.480, -0.112) @ Ry(24 * s) @ Rz(8 * s)); ms.append(rib)
    return skin_rigid_(merge(ms), RIG, "Chest")


def hat3(kind):
    if kind == "casserole":                                                   # une petite casserole retournee
        c = lathe([(0.128, 0), (0.132, 0.008), (0.126, 0.030), (0.122, 0.105), (0.108, 0.118), (0, 0.120)], 28, "cloth", MAIN); c.translate(0, 1.010, 0); h = sweep(np.array([(0.115, 1.040, 0.0), (0.190, 1.050, 0.0), (0.280, 1.040, 0.0)]), np.array([0.014, 0.013, 0.016]), 7, "cloth", TRIM, n=8)
        return place([c, band(1.030, 0.127, 0.016, LIGHT), cl(h, TRIM), cl(ellipsoid((0.018, 0.014, 0.018), (0, 1.136, 0), 9, 6), TRIM)], (-6, 0, 9), (0.0, 0.0, -0.010))
    if kind == "grelots":                                                     # bonnet a trois cornes et trois grelots
        ms = [band(1.004, 0.166, 0.030, LIGHT)]
        for a, m in ((-90, MAIN), (90, TRIM), (180, MAIN)):
            d = np.array([np.sin(np.radians(a)), 0, np.cos(np.radians(a))]); P = [d * 0.060 + [0, 1.020, -0.010], d * 0.130 + [0, 1.110, -0.010], d * 0.235 + [0, 1.115, -0.010], d * 0.290 + [0, 1.030, -0.010]]; ms.append(cl(sweep(np.array(P), np.array([0.088, 0.066, 0.040, 0.018]), 10, "cloth", m, n=16), m)); ms.append(cl(ellipsoid((0.024,) * 3, tuple(P[3] + np.array([0, -0.022, 0])), 9, 7), LIGHT))
        d = dome(0.156, 0.090, 1.004, TRIM); return [d] + ms
    return _hat2(kind)


_hat2 = vi.hat2
_outfit2 = vi.outfit2


def outfit3(kind, RIG, TOPS, BOTS, SHOES):
    o = _outfit2(kind, RIG, TOPS, BOTS, SHOES)
    for k in kind.split("+"):
        if k == "lunettes": o["lunettes"] = glasses(RIG)
        elif k == "tutu": o["tutu"] = tutu(RIG)
    return o


PIECES = [("ossicones", ossicones, "Head"), ("cornes2", horns2, "Head"), ("barbiche", goatee, "Head"), ("trompe", trunk, "Head"), ("criniere", mane, "Head"), ("crete", crest, "Head"), ("branchies", gills, "Head"), ("aigrette", tuft, "Head"), ("eventail", fan, None), ("ailerons", wings, None)]
vi.hat2, vi.outfit2 = hat3, outfit3
vi.PIECES = PIECES
vi.VILLAGEOIS.update(CITADINS)


def fiches3():
    p = os.path.join(ROOT, "data", "habitants_apparence.json"); out = json.load(open(p))
    for n, V in VARIANTES.items():
        A = {**vi.VILLAGEOIS, **an.ANIMAUX}[V["base"]]; B = {**A, "dos": V["dos"], "sombre": V["sombre"], "masque": V["masque"]}; face_texture(n, B)
        v = {**BRIDE, **A["visage"], **V["visage"], "texture": "res://assets/textures/habitants/%s_visage.png" % n, "dos": V["dos"], "sombre": V["sombre"]}
        out[n] = dict(modele="res://assets/models/%s.glb" % V["base"], echelle=V["echelle"], visage=v, ciel_couleurs=V["ciel"], voix=dict(hauteur=V["voix"][0], variation=V["voix"][1]))
    json.dump(out, open(p, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    for n in (sys.argv[1:] or CITADINS):
        if n in CITADINS: vi.build2(n)
    vi.fiches2(); fiches3()
