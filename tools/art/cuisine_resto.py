"""Les ustensiles de « Mon restaurant » (0.27) : on y cuisine pour de vrai, etape par etape, derriere le bar.

python3 tools/art/cuisine_resto.py    -> assets/models/cuisine_resto.glb
Zone 1 : ce que l'on teinte (le contenu d'un plat, l'email d'un saladier). Tout est pose a y = 0.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, La, OUT, WHITE, GOLD, H, finish, save_static, PI  # noqa: E402
from recre import CREME, BOIS, BOIS_C, BOIS_F, CORAIL_  # noqa: E402

sin, cos = np.sin, np.cos
ACIER = H("#DDE3EC"); ACIER_F = H("#AEB6C6"); FONTE = H("#4B4A60"); FONTE_C = H("#66647E"); MANCHE = H("#6B4A3A")


def planche():
    """La planche a decouper, son trou et sa rainure. 0,50 x 0,32."""
    ms = [B(0.50, 0.032, 0.32, 0, 0, 0, 0, BOIS_C, r=0.035, seg=3), B(0.44, 0.006, 0.26, 0, 0.030, 0, 0, np.array(BOIS_C) * 1.06, r=0.02, seg=2)]
    ms += [B(0.014, 0.0045, 0.25, x, 0.0345, 0, 0, np.array(BOIS) * 1.02, r=0.002) for x in (-0.15, -0.05, 0.05, 0.15)]
    return ms + [B(0.05, 0.036, 0.12, -0.262, 0, 0, 0, BOIS_F, r=0.018, seg=2), B(0.05, 0.036, 0.12, 0.262, 0, 0, 0, BOIS_F, r=0.018, seg=2)]


def couteau():
    """Le couteau du chef, debout sur sa lame, la pointe vers -x. Long de 0,34."""
    lame = [(-0.235, 0.0), (0.0, 0.0), (0.0, 0.062), (-0.10, 0.060), (-0.185, 0.040)]
    return [Ex(lame, 0.012, 0, 0, -0.006, 0, ACIER, 0.003), Ex([(-0.235, 0.0), (0.0, 0.0), (0.0, 0.012), (-0.20, 0.012)], 0.013, 0, 0, -0.0065, 0, WHITE, 0.002), B(0.016, 0.058, 0.024, 0.006, 0.004, 0, 0, ACIER_F, r=0.004), B(0.115, 0.034, 0.026, 0.072, 0.024, 0, 0, MANCHE, r=0.012, seg=3)] + [Sp(0.006, 0.006, 0.015, x, 0.041, 0, 0, GOLD, 8, 6) for x in (0.045, 0.095)]


def saladier():
    """Un grand saladier d'email, son lisere. Rayon 0,19, haut 0,135."""
    ms = [La([(0, 0), (0.075, 0), (0.085, 0.012), (0.150, 0.060), (0.186, 0.118), (0.192, 0.132), (0.180, 0.134), (0.172, 0.120), (0.138, 0.066), (0.075, 0.026), (0, 0.022)], 0, 0, 0, 1, seg=40)]
    return ms + [Tu([(0.187 * cos(a), 0.132, 0.187 * sin(a)) for a in np.linspace(0, 2 * PI, 41)], 0.0075, 0, WHITE, 8, caps=False)]


def cuillere():
    """La cuillere en bois, plantee dans ce que l'on tourne : le manche penche vers +x. Le pied est a l'origine."""
    return [Sp(0.032, 0.046, 0.016, 0, 0.035, 0, 0, BOIS_C, 16, 10), Tu([(0.005, 0.06, 0), (0.075, 0.20, 0), (0.125, 0.32, 0)], [0.010, 0.012], 0, BOIS, 9, n=9), Sp(0.015, 0.018, 0.015, 0.128, 0.327, 0, 0, BOIS_F, 10, 7)]


def cocotte():
    """Pour les soupes, les confitures et les tisanes. Rayon 0,165, haut 0,16."""
    ms = [La([(0, 0), (0.145, 0), (0.160, 0.015), (0.165, 0.145), (0.174, 0.155), (0.172, 0.165), (0.156, 0.165), (0.150, 0.145), (0.146, 0.025), (0, 0.018)], 0, 0, 0, 0, CORAIL_, 38), Tu([(0.168 * cos(a), 0.161, 0.168 * sin(a)) for a in np.linspace(0, 2 * PI, 37)], 0.006, 0, CREME, 7, caps=False)]
    return ms + [Tu([(s * 0.158, 0.115, -0.045), (s * 0.205, 0.120, -0.030), (s * 0.205, 0.120, 0.030), (s * 0.158, 0.115, 0.045)], 0.012, 0, CREME, 8, n=14) for s in (-1, 1)]


def poele():
    """Pour ce qui grille : rayon 0,17, le manche vers +z."""
    return [La([(0, 0), (0.140, 0), (0.172, 0.036), (0.176, 0.044), (0.166, 0.046), (0.136, 0.012), (0, 0.010)], 0, 0, 0, 0, FONTE, 36), Tu([(0, 0.036, 0.165), (0, 0.060, 0.245), (0, 0.072, 0.365)], [0.016, 0.013], 0, MANCHE, 9, n=9), B(0.040, 0.016, 0.040, 0, 0.030, 0.175, 0, ACIER_F, r=0.006)]


def plat_four():
    """Pour ce qui dore : un plat ovale et ses deux poignees. 0,40 x 0,28, haut 0,07."""
    V = lambda k, y: [(0.175 * k * cos(a), y, 0.120 * k * sin(a)) for a in np.linspace(0, 2 * PI, 41)]
    m = La([(0, 0), (0.118, 0), (0.132, 0.012), (0.142, 0.058), (0.149, 0.066), (0.143, 0.071), (0.131, 0.064), (0.120, 0.020), (0, 0.016)], 0, 0, 0, 0, CREME, 40, rz=0.72)
    m.v[:, 0] *= 1.28; m.v[:, 2] *= 1.28
    return [m, Tu([(1.045 * x, 0.067, 1.045 * z) for x, y, z in V(1.0, 0)], 0.007, 0, H("#E8A04F"), 7, caps=False)] + [Tu([(s * 0.178, 0.052, -0.042), (s * 0.222, 0.056, -0.028), (s * 0.222, 0.056, 0.028), (s * 0.178, 0.052, 0.042)], 0.011, 0, CREME, 8, n=12) for s in (-1, 1)]


def contenu():
    """Ce qu'il y a dedans : un disque bombe, teintable, avec deux reflets. Rayon 0,15."""
    return [La([(0.150, 0), (0.149, 0.006), (0.10, 0.014), (0, 0.018)], 0, 0, 0, 1, seg=36)] + [Tu([(r * cos(a), 0.0155 - r * 0.02, r * sin(a)) for a in np.linspace(a0, a0 + 1.5, 9)], 0.005, 0, WHITE, 6) for r, a0 in ((0.105, 2.3), (0.068, 5.2))]


def plateau():
    """Le plateau du serveur : rond, argente, un bord qui retient les plats. Rayon 0,23."""
    return [La([(0, 0), (0.20, 0), (0.222, 0.010), (0.232, 0.026), (0.226, 0.030), (0.212, 0.016), (0.196, 0.011), (0, 0.011)], 0, 0, 0, 0, ACIER, 44), La([(0.150, 0.0115), (0.156, 0.0135), (0.162, 0.0115)], 0, 0, 0, 0, ACIER_F, 40)]


ROUGE = H("#E4655A"); ROUGE_F = H("#C24E49"); BLANC_C = H("#F7F1E6"); VERRE = H("#FFC46B"); TOILE = H("#F3EDE0"); BLEU = H("#8CC4F4")


def caisse(x, y, z):
    """La caisse enregistreuse, tournee vers le client."""
    ms = [B(0.26, 0.10, 0.24, x, y, z, 1, r=0.025, seg=3), B(0.23, 0.13, 0.05, x, y + 0.085, z - 0.06, 1, r=0.018, seg=3), B(0.18, 0.065, 0.016, x, y + 0.125, z - 0.030, 0, H("#BFE6D0"), r=0.006, glow=0.5), B(0.245, 0.032, 0.012, x, y + 0.014, z + 0.118, 0, GOLD, r=0.005)]
    return ms + [Cy(0.013, 0.013, 0.012, x - 0.066 + 0.044 * (k % 4), y + 0.098, z + 0.015 + 0.038 * (k // 4), 3, seg=8) for k in range(8)]


def panier(x, y, z):
    """Le panier du marche : des carottes, des tomates, une salade."""
    ms = [La([(0, 0), (0.10, 0), (0.135, 0.09), (0.142, 0.095), (0.130, 0.095), (0.10, 0.012), (0, 0.010)], x, y, z, 0, BOIS_C, 24, rz=0.78)] + [Tu([(x + 0.137 * cos(a), y + 0.092, z + 0.107 * sin(a)) for a in np.linspace(0, 2 * PI, 25)], 0.010, 0, BOIS, 6, caps=False)]
    ms += [Sp(0.048, 0.044, 0.048, x + dx, y + 0.098, z + dz, 0, H("#EA5A45"), 14, 9) for dx, dz in ((0.055, 0.035), (0.075, -0.030))] + [Sp(0.012, 0.006, 0.012, x + dx, y + 0.141, z + dz, 0, H("#5FA04E"), 8, 5) for dx, dz in ((0.055, 0.035), (0.075, -0.030))]
    for k, a in enumerate((-0.5, 0.0, 0.5)):
        x0, z0 = x - 0.055 + 0.018 * k, z + 0.03 - 0.028 * k
        ms += [Tu([(x0, y + 0.06, z0), (x0 - 0.03 + 0.02 * a, y + 0.155, z0 + 0.02 * a)], [0.022, 0.016], 0, H("#FF9440"), 9, n=5), Sp(0.020, 0.036, 0.020, x0 - 0.036 + 0.02 * a, y + 0.185, z0 + 0.022 * a, 0, H("#6DB657"), 8, 6)]
    return ms + [Sp(0.055, 0.042, 0.055, x + 0.005, y + 0.105, z - 0.055, 0, H("#8FD06A"), 14, 9)]


def bocal(x, y, z, r, h, c):
    return [Cy(r, r, h, x, y, z, 0, c, 16, b=0.010), Cy(r * 0.86, r * 0.86, 0.026, x, y + h, z, 0, BOIS, 14, b=0.005), B(r * 1.05, h * 0.42, 0.006, x, y + h * 0.28, z + r * 0.97, 0, BLANC_C, r=0.003)]


HT = 0.44                              # le plan de travail, a la taille de nos petits cuisiniers


def ilot():
    """Le plan de travail de la cuisine, ouvert sur la salle. 2,50 x 0,60, haut 0,44. Devant (la salle) : +Z ; on cuisine cote -Z."""
    L = 2.50; n = 5; w = L / n
    ms = [B(L - 0.10, 0.05, 0.50, 0, 0, 0, 0, BOIS_F, r=0.012), B(L - 0.04, HT - 0.085, 0.54, 0, 0.04, 0, 2, r=0.025, seg=3), B(L + 0.06, 0.050, 0.62, 0, HT - 0.050, 0, 0, BOIS_C, r=0.018, seg=3)]
    ms += [B(0.012, 0.0035, 0.60, -L / 2 + 0.125 * k, HT - 0.0015, 0, 0, np.array(BOIS) * 1.0, r=0.001) for k in range(1, 20)]
    for s in (-1, 1):
        ms += [B(w - 0.075, 0.245, 0.018, -L / 2 + (k + 0.5) * w, 0.085, s * 0.271, 1, r=0.014, seg=2) for k in range(n)]
        ms += [B(w - 0.145, 0.175, 0.010, -L / 2 + (k + 0.5) * w, 0.120, s * 0.283, 0, BLANC_C if (k + (s > 0)) % 2 else ROUGE_F, r=0.010, seg=2) for k in range(n)]
    ms += [Cy(0.014, 0.014, 0.018, 0, 0, 0, 0, GOLD, 10, M=T(-L / 2 + (k + 0.5) * w, 0.205, -0.290) @ Rx(-90)) for k in range(n)]
    # la barre ou pend le torchon, cote salle
    ms += [Tu([(-0.42, 0.345, 0.272), (-0.42, 0.345, 0.325), (0.42, 0.345, 0.325), (0.42, 0.345, 0.272)], 0.010, 0, GOLD, 8, n=26), B(0.26, 0.20, 0.014, 0.10, 0.150, 0.328, 0, TOILE, r=0.006), B(0.26, 0.022, 0.016, 0.10, 0.180, 0.328, 0, ROUGE, r=0.004), B(0.26, 0.022, 0.016, 0.10, 0.215, 0.328, 0, BLEU, r=0.004)]
    ms += panier(-1.03, HT, 0.05) + bocal(-0.78, HT, 0.17, 0.045, 0.13, H("#FFF4DC")) + bocal(-0.67, HT, 0.19, 0.038, 0.10, H("#E9B872")) + bocal(-0.585, HT, 0.18, 0.030, 0.085, H("#C9684E"))
    return ms + caisse(0.98, HT, 0.04)


def piano():
    """Le piano de cuisson : deux feux, deux fours, une credence et sa hotte. 1,50 x 0,60 ; le feu est a 0,44. Devant : +Z."""
    L = 1.50; INOX = H("#CBD3DF"); NOIR_ = H("#3E3C50")
    ms = [B(L - 0.08, 0.05, 0.50, 0, 0, 0, 0, NOIR_, r=0.01), B(L, HT - 0.075, 0.56, 0, 0.04, 0, 2, r=0.025, seg=3), B(L + 0.04, 0.036, 0.60, 0, HT - 0.036, 0, 0, NOIR_, r=0.012, seg=2)]
    for s in (-1, 1):
        x = s * 0.36
        ms += [B(0.56, 0.235, 0.02, x, 0.065, 0.281, 0, INOX, r=0.02, seg=2), B(0.40, 0.125, 0.014, x, 0.095, 0.293, 0, VERRE, r=0.016, seg=2, glow=0.9), Tu([(x - 0.20, 0.258, 0.292), (x - 0.20, 0.258, 0.322), (x + 0.20, 0.258, 0.322), (x + 0.20, 0.258, 0.292)], 0.010, 0, GOLD, 8, n=20)]
        ms += [Tu([(x + r * cos(a), HT + 0.006, r * sin(a) + 0.03) for a in np.linspace(0, 2 * PI, 31)], 0.0065, 0, c, 7, caps=False, glow=g) for r, c, g in ((0.150, FONTE_C, 0.0), (0.095, H("#FF8A4A"), 0.75), (0.045, H("#FFB25F"), 0.75))]
        ms += [B(0.34, 0.010, 0.012, x, HT + 0.006, 0.03, 0, FONTE_C, r=0.003), B(0.012, 0.010, 0.34, x, HT + 0.006, 0.03, 0, FONTE_C, r=0.003)]
    ms += [Cy(0.020, 0.017, 0.022, 0, 0, 0, 3, seg=12, M=T(-0.63 + 0.18 * k, 0.345, 0.292) @ Rx(90)) for k in range(8)]
    # la credence, son etagere, ses bocaux, ses ustensiles
    ms += [B(L, 0.50, 0.035, 0, HT, -0.275, 0, BLANC_C, r=0.012)] + [B(0.142, 0.092, 0.010, -L / 2 + 0.15 * (k + 0.5), HT + 0.03 + 0.10 * j, -0.255, 0, np.array(ROUGE if (k + j) % 2 else BLANC_C) * (0.97 + 0.05 * ((k * 3 + j) % 3)), r=0.008) for k in range(10) for j in range(3)]
    ms += [B(L - 0.06, 0.032, 0.17, 0, HT + 0.47, -0.195, 3, r=0.010)]
    for x, r, h, c in ((-0.60, 0.042, 0.12, H("#FFD166")), (-0.49, 0.036, 0.095, H("#E0674F")), (-0.395, 0.032, 0.085, H("#7FB96A")), (0.42, 0.040, 0.11, H("#F4E3C1")), (0.53, 0.036, 0.13, H("#B98CF2")), (0.625, 0.030, 0.085, H("#8CC4F4"))): ms += bocal(x, HT + 0.502, -0.19, r, h, c)
    ms += [Tu([(-0.26, HT + 0.415, -0.235), (0.26, HT + 0.415, -0.235)], 0.008, 0, GOLD, 7, n=2)]
    for k, x in enumerate((-0.20, -0.07, 0.07, 0.20)):
        ms += [Tu([(x, HT + 0.41, -0.228), (x, HT + 0.27, -0.226)], 0.007, 0, BOIS if k % 2 else INOX, 6, n=2), (Sp(0.030, 0.040, 0.012, x, HT + 0.245, -0.226, 0, BOIS_C, 12, 8) if k % 2 else Sp(0.034, 0.034, 0.016, x, HT + 0.245, -0.226, 0, INOX, 12, 8))]
    # la hotte
    trap = [(-0.50, 0), (0.50, 0), (0.50, 0.07), (0.22, 0.34), (-0.22, 0.34), (-0.50, 0.07)]
    ms += [Ex(trap, 0.40, 0, 1.34, -0.28, 2, bevel=0.02), B(1.04, 0.05, 0.44, 0, 1.325, -0.085, 0, GOLD, r=0.014, seg=2), B(0.36, 0.42, 0.28, 0, 1.66, -0.14, 2, r=0.02, seg=2)]
    return ms


PIECES = dict(planche=planche, couteau=couteau, saladier=saladier, cuillere=cuillere, cocotte=cocotte, poele=poele, plat_four=plat_four, contenu=contenu, plateau=plateau, ilot=ilot, piano=piano)

if __name__ == "__main__":
    F_ = {k: finish(f()) for k, f in PIECES.items()}
    print("cuisine_resto", save_static(os.path.join(OUT, "cuisine_resto.glb"), F_), {k: len(m.f) for k, m in F_.items()})
