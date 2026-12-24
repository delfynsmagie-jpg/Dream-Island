"""Les villageois de passage : neuf visiteurs qui peuvent rester sur l'ile (cinq au plus), et Ventose, la tortue
qui tient le magasin de vehicules. Meme atelier que animaux.py, avec de nouvelles especes.

Usage : python tools/art/villageois.py [noms]
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import animaux as an  # noqa: E402
from animaux import *  # noqa: E402,F403
from meshlib import *  # noqa: E402,F403

VILLAGEOIS = {
    "caramel": dict(                                                          # chien
        dos="#DDA45C", sombre="#A5683A", creme="#FFF3DC", r=(0.216, 0.188, 0.190), joues3d=(0.110, 0.772, 0.042, 0.104, 0.084, 0.100), museau=(0, 0.772, 0.178, 0.072, 0.050, 0.064, 0.045), nez=(0, 0.806, 0.2420, 0.0260, 0.0185, 0.0170), nez_couleur="#3a2a28",
        epi=[((0, 1.02, 0.05), (0.012, 1.066, 0.062), (0.040, 1.080, 0.085), 0.026)], meches=[((0.168, 0.764, 0.010), (0.212, 0.744, 0.002), (0.242, 0.712, -0.010), 0.032)],
        oreille=dict(genre="longue", base=(0.158, 0.985, -0.005), pointe=(0.272, 0.800, 0.020), large=0.066, plat=2.2, dedans="#C98A52"), gants=0.17, chaussettes=0.07,
        queue=dict(pts=[(0, 0.350, -0.075), (0.0, 0.330, -0.190), (0.02, 0.440, -0.300), (0.03, 0.580, -0.300), (0.02, 0.660, -0.230)], r=[0.036, 0.058, 0.070, 0.060, 0.014], tris=1200), os_queue=[(0, 0.350, -0.080), (0, 0.340, -0.190), (0.018, 0.440, -0.290), (0.026, 0.560, -0.290)],
        ciel=["#FFE7A3", "#FFC46A", "#FF9A76", "#F2779B"], masque=[("e", 0, 0.758, 0.088, 0.060, 0, "#FFF3DC", False), ("p", "#FFF3DC", [(-0.020, 1.03), (0.020, 1.03), (0.030, 0.90), (0.022, 0.80), (-0.022, 0.80), (-0.030, 0.90)], False), ("e", 0.088, 0.960, 0.022, 0.013, 14, "#FFF3DC", True)],
        visage=dict(iris="#7A5A2E", cil="#38241c", sourcil="#8a5a30", bouche="#7a3a34", joue="#f29a80", oeil_taille=[0.0370, 0.0465], bouche_pos=[0, 0.116, 0.040], sourire=1.4, paupiere=1.05), echelle=1.02, voix=(1.02, 0.26), chapeau="", tenue="tee+short+foulard"),
    "praline": dict(                                                          # souris
        dos="#C3B1C2", sombre="#8D7A92", creme="#FFF8F6", r=(0.206, 0.182, 0.186), joues3d=(0.104, 0.768, 0.048, 0.100, 0.080, 0.096), museau=(0, 0.770, 0.180, 0.050, 0.038, 0.060, 0.045), nez=(0, 0.788, 0.2410, 0.0150, 0.0125, 0.0120), nez_couleur="#EE8FA2",
        oreille=dict(genre="ronde", base=(0.142, 0.985, -0.018), pointe=(0.262, 1.128, -0.030), large=0.104, plat=2.6, dedans="#F6BBC6"), gants=9, chaussettes=0.045,
        queue=dict(pts=[(0, 0.345, -0.085), (0.0, 0.240, -0.210), (0.080, 0.250, -0.330), (0.120, 0.380, -0.380), (0.060, 0.480, -0.360)], r=[0.018, 0.017, 0.015, 0.013, 0.007], tris=700), os_queue=[(0, 0.350, -0.080), (0.01, 0.262, -0.200), (0.070, 0.262, -0.310), (0.110, 0.360, -0.365)],
        ciel=["#FFF3F6", "#F6C6D8", "#C9B8EE", "#9CC3F0"], masque=[("e", 0, 0.752, 0.072, 0.052, 0, "#FFF8F6", False), ("e", 0.095, 0.955, 0.020, 0.011, 12, "#FFF8F6", True)],
        visage=dict(iris="#B0567A", cil="#4a3650", sourcil="#8D7A92", bouche="#8a4058", joue="#f59ab2", cils=2, oeil_taille=[0.0370, 0.0480], joues=0.62, sourcils=[0.018, 0.005, 0.006, 0.06]), echelle=0.88, voix=(1.52, 0.14), chapeau="noeud", tenue="robe+tablier"),
    "nimbus": dict(                                                           # mouton
        dos="#F7E6D6", sombre="#7D6A7E", creme="#F7E6D6", r=(0.200, 0.180, 0.186), joues3d=(0.100, 0.770, 0.050, 0.098, 0.080, 0.094), museau=(0, 0.772, 0.168, 0.062, 0.042, 0.050, 0.045), nez=(0, 0.796, 0.2150, 0.0175, 0.0110, 0.0100), nez_couleur="#D98A92", laine=True, habille=False, rond=1.10, ventre=0.0, gants=0.165, chaussettes=0.075,
        oreille=dict(genre="longue", base=(0.168, 0.905, -0.002), pointe=(0.292, 0.852, 0.016), large=0.044, plat=2.0, dedans="#F3B9BE"), pompon=0.044, ciel=["#FFFFFF", "#F4F0FC", "#DCE3FA", "#B9CDF3"], masque=[],
        visage=dict(iris="#7F8FD6", cil="#5a4a66", sourcil="#a896b4", bouche="#8a5060", joue="#f7a6b2", cils=2, oeil_taille=[0.0370, 0.0450], paupiere=0.70, sourire=0.8, joues=0.66, sourcils=[0.018, 0.005, 0.006, -0.10]), echelle=0.98, voix=(1.18, 0.10), chapeau="", tenue="noeud"),
    "sorbier": dict(                                                          # cerf
        dos="#BE8150", sombre="#5F3D30", creme="#FCEBD3", r=(0.206, 0.188, 0.188), joues3d=(0.104, 0.772, 0.045, 0.100, 0.082, 0.096), museau=(0, 0.772, 0.178, 0.058, 0.044, 0.060, 0.045), nez=(0, 0.800, 0.2380, 0.0225, 0.0155, 0.0145), nez_couleur="#3c2a2a", bois="#8A5F42",
        oreille=dict(genre="longue", base=(0.162, 0.948, -0.012), pointe=(0.300, 0.990, -0.030), large=0.054, plat=1.8, dedans="#F2C6B0"), gants=0.185, chaussettes=0.070, pompon=0.036, ciel=["#FFF0C2", "#F5C07A", "#D98A6B", "#8C6BA8"],
        masque=[("e", 0, 0.750, 0.070, 0.052, 0, "#FCEBD3", False), ("e", 0.100, 0.866, 0.052, 0.060, 0, "#FCEBD3", True, 0.55), ("e", 0.150, 0.985, 0.011, 0.011, 0, "#FCEBD3", True), ("e", 0.112, 1.000, 0.009, 0.009, 0, "#FCEBD3", True), ("e", 0.176, 0.945, 0.009, 0.009, 0, "#FCEBD3", True)],
        visage=dict(iris="#5E7F4E", cil="#3b2620", sourcil="#7a4e34", bouche="#74403a", joue="#f0a080", oeil_taille=[0.0360, 0.0470], paupiere=0.80, sourcils=[0.022, 0.006, 0.007, -0.06], sourire=0.8), echelle=1.06, voix=(0.94, 0.12), chapeau="", tenue="pull+jean+echarpe"),
    "colvert": dict(                                                          # canard
        dos="#2F7F63", sombre="#F2A63C", creme="#EBDCC6", habille=False, rond=1.14, r=(0.208, 0.186, 0.190), joues3d=(0.106, 0.774, 0.040, 0.102, 0.084, 0.098), museau=None, bec="#F6B73E", ailes=True, ventre=0.112, ventre_bas=0.185, chaussettes=0.052, gants=9, pieds=(0.054, 0.024, 0.080), manteau=112, manteau_bas=0.205, manteau_pointe=True, capuche=False,
        epi=[((0, 1.01, -0.05), (0.004, 1.070, -0.070), (0.010, 1.080, -0.125), 0.026), ((0, 1.00, -0.09), (-0.004, 1.040, -0.130), (-0.010, 1.030, -0.180), 0.024)], pompon=0.034, ciel=["#3A6FB0", "#5FB3C9", "#A6D98A", "#FFE38A"],
        masque=[("e", 0.066, 0.770, 0.080, 0.058, 0, "#2A7058", True), ("p", "#FFFFFF", [(-0.26, 0.690), (0.26, 0.690), (0.26, 0.655), (-0.26, 0.655)], False)],
        visage=dict(iris="#C97B2E", cil="#1f3a33", sourcil="#1f5a47", bouche="#f6b73e", joue="#f2a08a", oeil_taille=[0.0330, 0.0430], paupiere=0.78, bouche_pos=[0, 0.095, 0.004], bouche_style=0, sourcils=[0.026, 0.008, 0.010, 0.26], sourire=0.4), echelle=0.96, voix=(0.86, 0.16), chapeau="marin", tenue="noeud"),
    "eucalypte": dict(                                                        # koala
        dos="#A3ABBE", sombre="#5D657C", creme="#F4F1F5", r=(0.220, 0.188, 0.190), joues3d=(0.114, 0.772, 0.042, 0.108, 0.084, 0.100), museau=(0, 0.780, 0.160, 0.060, 0.046, 0.046, 0.045), nez=(0, 0.822, 0.2080, 0.0300, 0.0420, 0.0210), nez_couleur="#3b3a4c", rond=1.08, habille=True, ventre=0.0, gants=9, chaussettes=0.045,
        meches=[((0.176, 0.770, 0.008), (0.222, 0.754, 0.000), (0.254, 0.726, -0.012), 0.032)], oreille=dict(genre="ronde", base=(0.158, 0.958, -0.010), pointe=(0.300, 1.046, -0.016), large=0.098, plat=1.7, dedans="#FBEFF4"), pompon=0.034, ciel=["#D7F0E4", "#A9D8D0", "#8FB4DE", "#6E78BE"],
        masque=[("e", 0, 0.745, 0.070, 0.040, 0, "#F4F1F5", False)], visage=dict(iris="#5B8F86", cil="#33354a", sourcil="#6a7186", bouche="#5e4250", joue="#efa3b0", oeil_taille=[0.0300, 0.0380], oeil_pos=[0.108, 0.250], paupiere=0.58, bouche_pos=[0, 0.106, 0.022], sourcils=[0.020, 0.006, 0.007, -0.08], sourire=0.9), echelle=1.02, voix=(0.80, 0.06), chapeau="", tenue="salopette"),
    "truffe": dict(                                                           # cochon
        dos="#F6BDB8", sombre="#D98C92", creme="#FDE3DE", r=(0.218, 0.186, 0.190), joues3d=(0.116, 0.770, 0.044, 0.110, 0.086, 0.102), museau=(0, 0.788, 0.172, 0.052, 0.040, 0.050, 0.040), groin="#EE9BA0", rond=1.16, habille=True, ventre=0.0, gants=9, chaussettes=0.050,
        oreille=dict(genre="pointue", base=(0.136, 0.985, 0.005), pointe=(0.232, 1.086, 0.040), large=0.072, dedans="#EE9AA2"),
        queue=dict(pts=[(0, 0.360, -0.090), (0.045, 0.385, -0.150), (0.0, 0.420, -0.175), (-0.040, 0.385, -0.190), (0.005, 0.350, -0.215)], r=[0.016, 0.015, 0.014, 0.012, 0.007], tris=520), os_queue=[(0, 0.360, -0.090), (0.030, 0.385, -0.140), (0.0, 0.410, -0.170), (-0.030, 0.385, -0.190)],
        ciel=["#FFE3EC", "#FFB3CB", "#E08AD0", "#9C7BE0"], masque=[("e", 0.120, 0.930, 0.050, 0.040, 20, "#F0A8A6", True, 0.55)],
        visage=dict(iris="#6E4FA0", cil="#5a3440", sourcil="#c97a82", bouche="#9a4858", joue="#f58a9a", cils=2, oeil_taille=[0.0350, 0.0450], bouche_pos=[0, 0.098, 0.030], sourire=1.2, joues=0.70, sourcils=[0.018, 0.005, 0.006, 0.12]), echelle=1.0, voix=(1.16, 0.22), chapeau="capeline", tenue="chic+jupe"),
    "sirius": dict(                                                           # loup
        dos="#606B90", sombre="#383F5E", creme="#EEF1F8", r=(0.216, 0.188, 0.190), joues3d=(0.112, 0.774, 0.040, 0.106, 0.084, 0.100), museau=(0, 0.772, 0.184, 0.058, 0.044, 0.070, 0.045), nez=(0, 0.802, 0.2520, 0.0215, 0.0155, 0.0150), nez_couleur="#25273a",
        meches=[((0.172, 0.800, 0.004), (0.236, 0.792, -0.006), (0.290, 0.774, -0.026), 0.038), ((0.164, 0.756, 0.012), (0.218, 0.730, 0.002), (0.262, 0.696, -0.014), 0.036)], epi=[((0, 1.01, 0.04), (0.006, 1.066, 0.040), (0.022, 1.094, 0.062), 0.028), ((0, 1.01, 0.0), (-0.012, 1.062, -0.010), (-0.034, 1.082, -0.004), 0.024)],
        oreille=dict(genre="pointue", base=(0.124, 0.985, -0.015), pointe=(0.166, 1.180, -0.030), large=0.078, dedans="#C9A9C0", bout=0.70), gants=0.17, chaussettes=0.09,
        queue=dict(pts=[(0, 0.345, -0.080), (0.0, 0.250, -0.230), (0.020, 0.200, -0.380), (0.030, 0.260, -0.500), (0.030, 0.330, -0.560)], r=[0.040, 0.076, 0.094, 0.074, 0.014], tris=1500), os_queue=[(0, 0.350, -0.080), (0, 0.270, -0.220), (0.016, 0.225, -0.350), (0.026, 0.255, -0.460)],
        ciel=["#2A3160", "#4B5AA0", "#8FB7E8", "#F0F7FF"], masque=[("e", 0.056, 0.760, 0.074, 0.056, 0, "#EEF1F8", True), ("e", 0, 0.745, 0.060, 0.045, 0, "#EEF1F8", False), ("e", 0.090, 0.950, 0.030, 0.015, 22, "#EEF1F8", True), ("p", "#383F5E", [(-0.016, 1.05), (0.016, 1.05), (0.010, 0.95), (0, 0.90), (-0.010, 0.95)], False)],
        visage=dict(iris="#7FC4E8", cil="#23263c", sourcil="#383F5E", bouche="#4a3548", joue="#c99ab8", oeil_incline=0.12, oeil_forme=[2.4, 0.48], paupiere=0.76, sourcils=[0.024, 0.007, 0.009, 0.14], sourire=0.7), echelle=1.09, voix=(0.76, 0.10), chapeau="", tenue="pull+jean+echarpe"),
    "biscotte": dict(                                                         # vache
        dos="#FBF4EA", sombre="#8A5B45", creme="#FFFAF2", r=(0.214, 0.190, 0.190), joues3d=(0.110, 0.772, 0.044, 0.104, 0.084, 0.098), museau=(0, 0.768, 0.176, 0.084, 0.052, 0.054, 0.045), nez=None, naseaux="#F2B6AE", cornes="#F0DDBB", rond=1.08, gants=0.175, chaussettes=0.075,
        oreille=dict(genre="longue", base=(0.172, 0.932, -0.008), pointe=(0.300, 0.890, 0.004), large=0.050, plat=1.9, dedans="#F4BDB6"),
        queue=dict(pts=[(0, 0.360, -0.085), (0.0, 0.330, -0.170), (0.010, 0.230, -0.215), (0.020, 0.160, -0.225), (0.022, 0.110, -0.222)], r=[0.013, 0.012, 0.012, 0.034, 0.012], tris=560), os_queue=[(0, 0.360, -0.085), (0.0, 0.325, -0.165), (0.010, 0.240, -0.210), (0.018, 0.175, -0.222)],
        ciel=["#FFF6D8", "#FFD9A0", "#F7A98C", "#A6D3F2"], masque=[("e", 0.120, 0.880, 0.078, 0.086, -10, "#8A5B45", True), ("e", 0.030, 1.010, 0.060, 0.036, 0, "#8A5B45", False), ("p", "#FBF4EA", [(-0.028, 1.06), (0.028, 1.06), (0.034, 0.86), (-0.034, 0.86)], False)],
        visage=dict(iris="#4F9A8C", cil="#3a2822", sourcil="#6a4434", bouche="#8a4842", joue="#f5a09a", cils=2, oeil_taille=[0.0370, 0.0460], bouche_pos=[0, 0.090, 0.034], sourire=1.3, joues=0.6), echelle=1.05, voix=(1.04, 0.16), chapeau="fleur", tenue="salopette"),
    "ventose": dict(                                                          # tortue
        dos="#9CCB78", sombre="#6A9A55", creme="#FBF3CF", r=(0.216, 0.180, 0.190), joues3d=(0.114, 0.772, 0.046, 0.108, 0.082, 0.100), museau=(0, 0.780, 0.170, 0.070, 0.042, 0.050, 0.050), nez=None, carapace=True, rond=1.06, habille=False, ventre=0.095, ventre_bas=0.205, gants=9, chaussettes=0.045, pieds=(0.052, 0.030, 0.068),
        queue=dict(pts=[(0, 0.330, -0.080), (0, 0.300, -0.130), (0, 0.285, -0.165), (0, 0.280, -0.190), (0, 0.278, -0.205)], r=[0.034, 0.026, 0.018, 0.012, 0.005], tris=300), os_queue=[(0, 0.330, -0.080), (0, 0.302, -0.125), (0, 0.288, -0.155), (0, 0.282, -0.180)],
        ciel=["#2F6E63", "#58B09A", "#BDE6A2", "#FFF0A8"], masque=[("e", 0, 0.748, 0.120, 0.052, 0, "#FBF3CF", False), ("e", 0.020, 0.812, 0.0048, 0.0036, 0, "#5C8A4A", True), ("e", 0.160, 0.880, 0.020, 0.014, 0, "#84B563", True), ("e", 0.185, 0.840, 0.013, 0.010, 0, "#84B563", True)],
        visage=dict(iris="#D0643C", cil="#2f4a2c", sourcil="#6A9A55", bouche="#6a4a34", joue="#f3a586", oeil_taille=[0.0360, 0.0450], bouche_pos=[0, 0.132, 0.044], sourire=1.4, paupiere=1.0, sourcils=[0.022, 0.006, 0.008, 0.18]), echelle=0.94, voix=(0.98, 0.30), chapeau="casque", tenue="gilet_seul+foulard"),
}

_hat = an.hat
PIECES = []


def hat2(kind):
    if kind in ("", None): return []
    if kind == "noeud":
        ms = [cl(ellipsoid((0.060, 0.040, 0.022), (s * 0.052, 0, 0), 12, 8), MAIN).transform(Rz(s * 18)) for s in (1, -1)] + [cl(ellipsoid((0.020, 0.022, 0.022), (0, 0, 0.004), 10, 7), TRIM)]
        for m in ms: m.transform(T(0.090, 1.052, 0.050) @ Rz(-26) @ Rx(-18))
        return ms
    if kind == "fleur":
        ms = [cl(ellipsoid((0.026, 0.026, 0.010), (np.cos(k * 1.2566) * 0.032, np.sin(k * 1.2566) * 0.032, 0), 9, 6), MAIN) for k in range(5)] + [cl(ellipsoid((0.018, 0.018, 0.013), (0, 0, 0.006), 9, 6), TRIM)]
        for m in ms: m.transform(T(-0.140, 1.010, 0.092) @ Ry(-34) @ Rx(-20))
        return ms
    if kind == "casque":
        d = dome(0.186, 0.150, 0.956, MAIN, prof=[(0.180, -0.020), (0.196, 0.020), (0.186, 0.082), (0.138, 0.134), (0.070, 0.156), (0, 0.162)]); a = np.linspace(-1, 1, 15)
        st = [sweep(np.stack([np.full(15, x), 0.956 + 0.166 * np.cos(a * 1.30), np.sin(a * 1.30) * 0.196], 1), 0.012, 6, "cloth", TRIM) for x in (-0.030, 0.030)]
        return place([d, band(0.966, 0.194, 0.026, TRIM)] + st + [cl(av.star_mesh(0.030, 0.015, 0.012), LIGHT).transform(T(0, 1.020, 0.194) @ Rx(-20))], (-4, 0, 0), (0, -0.004, -0.010))
    return _hat(kind)


def antlers(A, RIG):
    """Bois du cerf : deux branches fourchues, un peu irregulieres."""
    ms = []
    for s in (1, -1):
        b = lambda *P, r: sweep(np.array([(x * s, y, z) for x, y, z in P]), r, 7, "soft", hexc(A["bois"]))
        ms += [b((0.078, 1.005, -0.010), (0.100, 1.075, -0.020), (0.148, 1.140, -0.026), (0.160, 1.215, -0.010), r=0.0135), b((0.104, 1.080, -0.020), (0.078, 1.130, 0.004), (0.070, 1.165, 0.022), r=0.0100), b((0.142, 1.132, -0.025), (0.190, 1.160, -0.016), (0.212, 1.198, 0.004), r=0.0095)]
        ms += [cl(ellipsoid((r, r, r), (x * s, y, z), 8, 6), MAIN) for x, y, z, r in ((0.160, 1.215, -0.010, 0.0135), (0.070, 1.165, 0.022, 0.0100), (0.212, 1.198, 0.004, 0.0095))]
    return solid(ms, A["bois"])


def horns(A, RIG):
    ms = [sweep(np.array([(0.098 * s, 1.000, 0.004), (0.128 * s, 1.040, 0.008), (0.140 * s, 1.082, 0.022)]), np.array([0.022, 0.017, 0.006]), 8, "soft", hexc(A["cornes"])) for s in (1, -1)]
    return solid(ms, A["cornes"])


def solid(ms, col):
    """Matiere unie (corne, bois, groin) : le shader de pelage lit la couleur des sommets quand uv.x vaut -1."""
    for m in ms: m.mat = "soft"; m.color(hexc(col)); m.uv = np.tile((-1.0, 1.0), (len(m.v), 1)).astype(F32); m.c[:, 3] = 1; m.uv2 = np.zeros((len(m.v), 2), F32)
    return ms


def snout(A):
    if A.get("groin"):
        g = sdf_mesh(lambda p: smax(sd_ellipsoid(p, (0, 0.796, 0.212), (0.048, 0.035, 0.034)), -np.minimum(sd_ellipsoid(p, (0.017, 0.797, 0.250), (0.0085, 0.012, 0.020)), sd_ellipsoid(p, (-0.017, 0.797, 0.250), (0.0085, 0.012, 0.020))), 0.004), (-0.07, 0.74, 0.15), (0.07, 0.85, 0.27), 0.0052, 620, "soft", hexc(A["groin"]))
        return solid([g], A["groin"])
    if A.get("naseaux"):
        g = sdf_mesh(lambda p: smax(sd_ellipsoid(p, (0, 0.792, 0.202), (0.066, 0.034, 0.034)), -np.minimum(sd_ellipsoid(p, (0.028, 0.802, 0.236), (0.009, 0.0075, 0.018)), sd_ellipsoid(p, (-0.028, 0.802, 0.236), (0.009, 0.0075, 0.018))), 0.004), (-0.09, 0.74, 0.14), (0.09, 0.85, 0.26), 0.0055, 620, "soft", hexc(A["naseaux"]))
        return solid([g], A["naseaux"])
    return []


def wool(A, RIG):
    """Laine de nuage : une coiffe de bouclettes sur la tete, une toison sur le corps."""
    rng = np.random.default_rng(5); H = []; r = A["r"]
    for i in range(46):
        y = 1 - (i + 0.5) / 46 * 1.25; th = i * 2.39996; k = np.sqrt(max(0, 1 - y * y)); d = np.array([k * np.sin(th), y, k * np.cos(th)])
        if d[2] > 0.30 + 0.42 * max(0, d[1] - 0.35) or d[1] < -0.25 + 0.55 * max(0, d[2]): continue
        H.append((np.array([0, 0.858, -0.008]) + d * [r[0] * 1.02, r[1] * 1.04, r[2] * 1.03], 0.050 + 0.014 * rng.uniform()))
    def fh(p):
        d = smax(sd_ellipsoid(p, (0, 0.862, -0.026), (r[0] + 0.012, r[1] + 0.012, r[2] + 0.004)), p[:, 2] - F32(0.055) + np.clip(0.985 - p[:, 1], 0, 1) * F32(0.55), 0.02)
        for c, q in H: d = smin(d, sd_sphere(p, tuple(c), q), 0.016)
        return d
    h = sdf_mesh(fh, (-0.31, 0.66, -0.29), (0.31, 1.18, 0.22), 0.0105, 2300, "sky_fur", (1, 1, 1), ao=0.06); an.sky_uv(h, 0.62 - (h.v[:, 1] - 0.74) * 1.5, np.arctan2(h.v[:, 0], h.v[:, 2])); skin_rigid(h, RIG, "Head"); h.v = (h.v + SHIFT).astype(F32)
    B = []
    for i in range(60):
        y = 0.300 + 0.245 * ((i + 0.5) / 60); th = i * 2.39996; R = 0.118 - 0.10 * max(0, y - 0.46) ; B.append(((np.sin(th) * R, y, np.cos(th) * R * 0.92 + 0.004), 0.034 + 0.008 * rng.uniform()))
    def fb(p):
        d = sd_ellipsoid(p, (0, 0.415, 0.006), (0.122, 0.150, 0.114))
        for c, q in B: d = smin(d, sd_sphere(p, c, q), 0.014)
        return d
    b = sdf_mesh(fb, (-0.20, 0.22, -0.20), (0.20, 0.62, 0.20), 0.0098, 1900, "sky_fur", (1, 1, 1), ao=0.06); an.sky_uv(b, 0.95 - (b.v[:, 1] - 0.26) * 2.2, np.arctan2(b.v[:, 0], b.v[:, 2])); skin(b, RIG, av.SEG_TORSO, 4)
    return [h, b]


def shell(A, RIG):
    """Carapace : un petit ciel bombe sur le dos, ses ecailles et son bord clair."""
    C = np.array([0, 0.415, -0.075]); R = np.array([0.150, 0.168, 0.110]); pts = [(0, 0)] + [(np.cos(k * 1.0472 + 0.5236) * 0.60, np.sin(k * 1.0472 + 0.5236) * 0.60) for k in range(6)]
    def scale_of(p):
        u, v = (p[:, 0] - C[0]) / R[0], (p[:, 1] - C[1]) / R[1]; D = np.sort(np.stack([np.hypot(u - a, v - b) for a, b in pts], 0), 0); return D[1] - D[0]
    def fn(p):
        d = smax(sd_ellipsoid(p, tuple(C), tuple(R)), p[:, 2] - F32(C[2] + 0.030), 0.010); g = scale_of(p); d = d + 0.007 * np.exp(-(g / 0.07) ** 2).astype(F32) * (p[:, 2] < C[2])
        return d
    m = sdf_mesh(fn, C - R - 0.03, C + R * [1, 1, 0.6] + 0.03, 0.0085, 1700, "sky_fur", (1, 1, 1), ao=0.05); q = (m.v - C) / R; an.sky_uv(m, 0.12 + 0.80 * np.clip(-(m.v[:, 2] - C[2]) / R[2], 0, 1), np.arctan2(q[:, 0], q[:, 1])); skin(m, RIG, av.SEG_TORSO, 4)
    a = np.linspace(0, 2 * np.pi, 33); rim = sweep(np.stack([np.sin(a) * R[0] * 1.00, C[1] + np.cos(a) * R[1] * 1.00, np.full(33, C[2] + 0.026)], 1), 0.0165, 8, "soft", hexc("#F3E3A8")); solid([rim], "#F3E3A8"); skin(rim, RIG, av.SEG_TORSO, 4)
    return [m, rim]


def outfit2(kind, RIG, TOPS, BOTS, SHOES):
    o = {}
    for k in kind.split("+"):
        if k in TOPS: o["haut"] = TOPS[k]
        elif k in BOTS: o["bas"] = BOTS[k]
        elif k in SHOES: o["chaussures"] = SHOES[k]
        elif k == "foulard": o["foulard"] = scarf(RIG)
        elif k == "echarpe": o["foulard"] = scarf(RIG, False)
        elif k == "noeud": o["noeud"] = bowtie(RIG, 0.572, 0.108, 1.2)
        elif k == "tablier": o["tablier"] = apron(RIG, 0.268, 0.480)
        elif k == "gilet_seul": o["gilet"] = vest(RIG)
    return o


def build2(name):
    """Comme animaux.build, avec bois, cornes, laine, groin et carapace en plus."""
    A = VILLAGEOIS[name]; tail = A.get("os_queue", TAIL0); e = A.get("oreille", dict(base=(0.118, 0.972, -0.02)))["base"]; RIG = rig_for(tail, e); g = GLB(); sk, base = g.skeleton(RIG); st = {}

    def add(n, ms, bone=None):
        ms = [m for m in (ms if isinstance(ms, list) else [ms]) if m is not None]
        if not ms: return
        if bone:
            for m in ms: m.translate(*SHIFT); skin_rigid(m, RIG, bone)
        ms = av.join(ms); st[n] = int(sum(m.tris() for m in ms)); g.node(n, g.mesh(n, ms), skin=sk)
    add("corps", body_mesh(A, RIG)); add("tete", head_mesh(A) + snout(A), "Head")
    if A.get("oreille"): add("oreille_g", ear_mesh(A, 1), "LeftEar"); add("oreille_d", ear_mesh(A, -1), "RightEar")
    if A.get("bois"): add("bois", antlers(A, RIG), "Head")
    if A.get("cornes"): add("cornes", horns(A, RIG), "Head")
    add("queue", tail_mesh(A, RIG))
    if A.get("pompon"): add("pompon", pompon(A, RIG))
    if A.get("laine"): add("laine", wool(A, RIG))
    if A.get("carapace"): add("carapace", shell(A, RIG))
    if A.get("manteau"): add("manteau", mantle(A, RIG))
    for cle, fait, os_ in PIECES:                                             # pieces propres a la grande ville (citadins.py)
        if A.get(cle): add(cle, fait(A, RIG), os_)
    global _T
    if "_T" not in globals(): _T = (av.tops(), av.bottoms(), av.shoes())
    for n, ms in outfit2(A["tenue"], RIG, *_T).items(): add(n, [m.copy() for m in (ms if isinstance(ms, list) else [ms])])
    add("chapeau", hat2(A["chapeau"]), "Head")
    add("echarpe_hiver", scarf(RIG)); add("collier_ete", necklace(RIG)); build_animations(g, RIG, base, 1.0); g.save(os.path.join(ROOT, "assets", "models", name + ".glb")); face_texture(name, A); print(name, sum(st.values()), st)


def fiches2():
    p = os.path.join(ROOT, "data", "habitants_apparence.json"); out = json.load(open(p))
    for n, A in VILLAGEOIS.items(): v = {**BRIDE, **A["visage"], "texture": "res://assets/textures/habitants/%s_visage.png" % n, "dos": A["dos"], "sombre": A["sombre"]}; out[n] = dict(modele="res://assets/models/%s.glb" % n, echelle=A["echelle"], visage=v, ciel_couleurs=A["ciel"], voix=dict(hauteur=A["voix"][0], variation=A["voix"][1]))
    json.dump(out, open(p, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    for n in (sys.argv[1:] or VILLAGEOIS): build2(n)
    fiches2()
