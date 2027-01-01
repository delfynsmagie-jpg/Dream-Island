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


def estrade():
    """Le caillebotis derriere le bar : sans lui, on ne verrait que le chapeau du cuisinier. 3,90 x 1,09, haut 0,24."""
    L, P, Ht = 3.90, 1.09, 0.24
    ms = [B(L, 0.05, 0.06, 0, 0.145, s * (P / 2 - 0.03), 0, BOIS_F, r=0.012) for s in (-1, 1)] + [B(0.06, 0.05, P, s * (L / 2 - 0.03), 0.145, 0, 0, BOIS_F, r=0.012) for s in (-1, 1)]
    ms += [B(L - 0.02, 0.15, 0.035, 0, 0, s * (P / 2 - 0.02), 0, np.array(BOIS_F) * 0.94, r=0.006) for s in (-1, 1)] + [B(0.035, 0.15, P - 0.02, s * (L / 2 - 0.02), 0, 0, 0, np.array(BOIS_F) * 0.94, r=0.006) for s in (-1, 1)]
    n = 21; w = L / n
    return ms + [B(w - 0.022, 0.05, P - 0.01, -L / 2 + w * (k + 0.5), Ht - 0.05, 0, 0, np.array(BOIS_C if k % 2 else BOIS) * (0.98 + 0.05 * ((k * 7) % 3)), r=0.012, seg=2) for k in range(n)]


PIECES = dict(planche=planche, couteau=couteau, saladier=saladier, cuillere=cuillere, cocotte=cocotte, poele=poele, plat_four=plat_four, contenu=contenu, plateau=plateau, estrade=estrade)

if __name__ == "__main__":
    F_ = {k: finish(f()) for k, f in PIECES.items()}
    print("cuisine_resto", save_static(os.path.join(OUT, "cuisine_resto.glb"), F_), {k: len(m.f) for k, m in F_.items()})
