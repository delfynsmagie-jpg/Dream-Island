"""Animations du squelette DreamRig, ecrites comme des fonctions du temps.

Axes : +X = gauche du personnage, +Y = haut, +Z = avant.
Rx(+) penche vers l'avant (dos, tete) ; pour une jambe ou un bras, l'avant est Rx(-).
Les memes fonctions servent a l'avatar et aux habitants (queue et oreilles ajoutees si elles existent).
"""
import numpy as np

PI2 = 2 * np.pi


def sm(a, b, t):
    x = np.clip((t - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def bump(a, b, c, d, t):
    """Monte entre a et b, tient, redescend entre c et d."""
    return sm(a, b, t) * (1 - sm(c, d, t))


class Pose(dict):
    """Aide a ecrire une pose symetrique et lisible."""

    def __init__(self):
        super().__init__()
        self["_hips"] = (0.0, 0.0, 0.0)
        self.arm("Left"); self.arm("Right")

    def add(self, bone, x=0.0, y=0.0, z=0.0):
        a = self.get(bone, (0, 0, 0)); self[bone] = (a[0] + x, a[1] + y, a[2] + z); return self

    def hips(self, x=0.0, y=0.0, z=0.0):
        a = self["_hips"]; self["_hips"] = (a[0] + x, a[1] + y, a[2] + z); return self

    def arm(self, side, swing=0.0, lift=-26.0, twist=0.0, elbow=14.0, hand=0.0, fold=0.0):
        """swing : vers l'avant ; lift : ecart lateral ; elbow : flexion ; fold : avant-bras vers l'interieur."""
        s = 1 if side == "Left" else -1
        self[side + "UpperArm"] = (-swing, twist * s, lift * s)
        self[side + "LowerArm"] = (-elbow, -fold * s, 0.0)
        self[side + "Hand"] = (-hand, 0.0, 0.0)
        return self

    def leg(self, side, thigh=0.0, knee=0.0, foot=0.0, spread=0.0, yaw=0.0):
        s = 1 if side == "Left" else -1
        self[side + "UpperLeg"] = (-thigh, yaw * s, spread * s)
        self[side + "LowerLeg"] = (knee, 0, 0)
        self[side + "Foot"] = (-foot, 0, 0)
        return self

    def tail(self, up=0.0, side=0.0, curl=0.0):
        for i, k in enumerate((1.0, 0.8, 0.7, 0.6)):
            self.add("Tail%d" % (i + 1), up * k + curl * i, side * k, 0)
        return self

    def ears(self, back=0.0, out=0.0):
        self.add("LeftEar", -back, 0, -out); self.add("RightEar", -back, 0, out); return self


def breathe(p, t, T, amp=1.0):
    b = np.sin(PI2 * t / T)
    p.add("Spine", 0.8 * b * amp); p.add("Chest", -1.6 * b * amp); p.add("Head", 0.9 * b * amp)
    p.hips(0, 0.0022 * b * amp - 0.002)
    p.add("LeftUpperArm", 0, 0, 1.4 * b * amp); p.add("RightUpperArm", 0, 0, -1.4 * b * amp)
    p.tail(2 * b, 7 * np.sin(PI2 * t / T + 0.6)); p.ears(1.5 * b)
    return p


# --------------------------------------------------------------------------- boucles
def idle(t, T):
    p = Pose(); breathe(p, t, T)
    s = np.sin(PI2 * t / T * 0.5 * 2)
    p.hips(0.004 * s); p.add("Hips", 0, 0, 0.9 * s); p.add("Chest", 0, 0, -1.1 * s); p.add("Head", 0, 2.0 * s, 1.2 * s)
    p.leg("Left", 0, 0, 0, 1.5 - 0.9 * s, 6); p.leg("Right", 0, 0, 0, 1.5 + 0.9 * s, 6)
    return p


def _leg_cycle(ph, A, K, off=0.0):
    ph = ph % 1.0
    th = off + A * np.cos(PI2 * ph)
    sw = np.sin(np.pi * np.clip((ph - 0.46) / 0.54, 0, 1)) ** 1.15
    kn = K * sw + 7 * np.sin(np.pi * np.clip(ph / 0.35, 0, 1))
    push = bump(0.38, 0.52, 0.56, 0.74, ph)
    ft = -(th - kn) * 0.55 * (1 - sw) - 26 * push + 14 * bump(0.86, 0.97, 0.99, 1.0, ph)
    return th, kn, ft


def walk(t, T):
    p = Pose(); ph = t / T
    for side, o in (("Left", 0.0), ("Right", 0.5)):
        th, kn, ft = _leg_cycle(ph + o, 31, 52, 3)
        p.leg(side, th, kn, ft, 1.0, 3)
    c, s = np.cos(PI2 * ph), np.sin(PI2 * ph)
    p.arm("Left", -30 * c, -27, 0, 20 - 10 * c); p.arm("Right", 30 * c, -27, 0, 20 + 10 * c)
    p.hips(0.006 * s, -0.012 - 0.011 * np.cos(2 * PI2 * ph + 0.35), 0)
    p.add("Hips", 3, -5 * c, -3.2 * s); p.add("Spine", 1.5, 3 * c, 2.0 * s); p.add("Chest", 0.5, 6 * c, 1.8 * s)
    p.add("Head", -3 + 1.2 * np.cos(2 * PI2 * ph), -4 * c, -1.6 * s)
    p.tail(5 + 4 * np.cos(2 * PI2 * ph), 13 * s); p.ears(6 + 4 * np.cos(2 * PI2 * ph))
    return p


def run(t, T):
    p = Pose(); ph = t / T
    for side, o in (("Left", 0.0), ("Right", 0.5)):
        th, kn, ft = _leg_cycle(ph + o, 46, 96, 8)
        p.leg(side, th, kn, ft, 0.5, 2)
    c, s = np.cos(PI2 * ph), np.sin(PI2 * ph)
    p.arm("Left", -46 * c, -20, 0, 74 - 14 * c, fold=14); p.arm("Right", 46 * c, -20, 0, 74 + 14 * c, fold=14)
    p.hips(0.004 * s, -0.004 + 0.022 * np.cos(2 * PI2 * ph - 2.35), 0)
    p.add("Hips", 9, -7 * c, -3 * s); p.add("Spine", 5, 5 * c, 2 * s); p.add("Chest", 3, 8 * c, 1.5 * s)
    p.add("Head", -12 + 2 * np.cos(2 * PI2 * ph), -6 * c, -1.5 * s)
    p.tail(-16 + 6 * np.cos(2 * PI2 * ph), 9 * s); p.ears(20 + 6 * np.cos(2 * PI2 * ph))
    return p


def sit(t, T):
    """Assis sur un banc : assise a 0,26 m du sol."""
    p = Pose(); breathe(p, t, T, 0.9); s = np.sin(PI2 * t / T)
    p.hips(0, -0.028, 0)
    p.leg("Left", 86, 72 + 6 * s, -4, 3, 4); p.leg("Right", 86, 72 - 6 * s, -4, 3, 4)
    p.arm("Left", 30, -24, 0, 38, fold=14); p.arm("Right", 30, -24, 0, 38, fold=14)
    p.add("Hips", -4); p.add("Spine", 5); p.add("Head", -1, 7 * np.sin(PI2 * t / T + 1), 2 * s)
    p.tail(34, 6 * s)
    return p


def sit_ground(t, T):
    p = Pose(); breathe(p, t, T, 0.9); s = np.sin(PI2 * t / T)
    p.hips(0, -0.262, 0)
    p.leg("Left", 80, 18, 22, 8, 10); p.leg("Right", 80, 18, 22, 8, 10)
    p.arm("Left", -34, -12, 0, 6); p.arm("Right", -34, -12, 0, 6)
    p.add("Hips", -14); p.add("Spine", 5); p.add("Chest", 4); p.add("Head", 2, 8 * np.sin(PI2 * t / T), 3 * s)
    p.tail(62, 10 * s, -8)
    return p


def dance(t, T):
    p = Pose(); b = t / 0.5; ph = b % 1.0; k = int(b) % 4
    beat = np.sin(np.pi * ph); s = np.sin(np.pi * b); s2 = np.sin(np.pi * b / 2)
    p.hips(0.020 * s, -0.022 + 0.020 * beat)
    p.leg("Left", 9 + 10 * max(0, s), 18 + 26 * max(0, s) - 8 * beat, -8, 6, 10); p.leg("Right", 9 + 10 * max(0, -s), 18 + 26 * max(0, -s) - 8 * beat, -8, 6, 10)
    up = 0.5 + 0.5 * s2
    p.arm("Left", 20 + 20 * s, 30 + 72 * up, 0, 58 - 20 * beat); p.arm("Right", 20 - 20 * s, 30 + 72 * (1 - up), 0, 58 - 20 * beat)
    p.add("Hips", 0, 10 * s, 7 * s); p.add("Spine", 2, -6 * s, -5 * s); p.add("Chest", 0, -8 * s, -5 * s)
    p.add("Head", 4 - 9 * beat, 8 * s, 9 * s2)
    p.tail(20 * beat, 26 * s); p.ears(8 * beat)
    return p


def talk(t, T):
    p = Pose(); breathe(p, t, T / 2); a = PI2 * t / T
    g1 = 0.5 + 0.5 * np.sin(a); g2 = 0.5 + 0.5 * np.sin(a + 2.2)
    p.arm("Left", 24 * g1, -22 + 8 * g1, 0, 34 + 42 * g1, fold=10); p.arm("Right", 24 * g2, -22 + 8 * g2, 0, 34 + 42 * g2, fold=10)
    p.add("Head", 3 * np.sin(2 * a), 5 * np.sin(a), 3 * np.sin(a + 1)); p.add("Chest", 0, 3 * np.sin(a), 0)
    p.leg("Left", 0, 0, 0, 1.5, 6); p.leg("Right", 0, 0, 0, 1.5, 6); p.tail(4, 12 * np.sin(a)); p.ears(4 * np.sin(2 * a))
    return p


def think(t, T):
    p = Pose(); breathe(p, t, T); s = np.sin(PI2 * t / T)
    p.arm("Right", 62, -30, 0, 112, fold=26); p.arm("Left", 26, -28, 0, 74, fold=44)
    p.add("Head", -5 + 2 * s, -10, -9 + 2 * s); p.add("Spine", 2)
    p.leg("Left", 0, 0, 0, 1.5, 6); p.leg("Right", 0, 0, 0, 1.5, 6); p.tail(6, 9 * s); p.ears(-4 + 3 * s, 4)
    return p


def sad(t, T):
    p = Pose(); breathe(p, t, T, 1.2); s = np.sin(PI2 * t / T)
    p.add("Spine", 8); p.add("Chest", 8); p.add("Head", 20 + 2 * s, 3 * s, 0); p.hips(0, -0.006)
    p.arm("Left", 6, -31, 0, 8); p.arm("Right", 6, -31, 0, 8); p.tail(-26, 4 * s); p.ears(36, 14)
    return p


def sleep(t, T):
    """Allonge sur le dos, tete vers -Z (lit) ; la hauteur du lit est geree par la scene."""
    p = Pose(); b = np.sin(PI2 * t / T)
    p.hips(0, -0.245, 0); p.add("Hips", -90); p.add("Spine", 2 + 1.2 * b); p.add("Chest", 2 - 2 * b); p.add("Head", 14, 10, 0)
    p.arm("Left", 16, -22, 0, 62, fold=40); p.arm("Right", 16, -22, 0, 62, fold=40)
    p.leg("Left", 3, 4, 20, 2, 6); p.leg("Right", 5, 7, 20, 2, 6); p.tail(30, 20)
    return p


def lookout(t, T):
    """Main en visiere : regarde l'horizon."""
    p = Pose(); breathe(p, t, T / 2); a = PI2 * t / T; y = 24 * np.sin(a)
    p.arm("Right", 74, 26, 0, 118, fold=36); p.arm("Left", -10, -14, 0, 40, fold=30)
    p.add("Head", -6, y, 0); p.add("Chest", -2, y * 0.35, 0); p.leg("Left", 0, 0, 0, 2, 8); p.leg("Right", 0, 0, 0, 2, 8)
    p.tail(10, 14 * np.sin(a * 2)); p.ears(-4)
    return p


def water(t, T):
    p = Pose(); breathe(p, t, T); s = np.sin(PI2 * t / T)
    p.arm("Right", 58 + 4 * s, -18, 0, 30, 24 + 8 * s, fold=4); p.arm("Left", 44, -24, 0, 48, fold=26)
    p.add("Spine", 6); p.add("Chest", 4, 4 * s); p.add("Head", 12, 3 * s, 4); p.leg("Left", 6, 4, 2, 2, 8); p.leg("Right", -6, 4, 2, 2, 8)
    p.tail(8, 14 * s)
    return p


def play_flute(t, T):
    """Joue d'un petit ocarina pres du feu."""
    p = Pose(); breathe(p, t, T / 2); a = PI2 * t / T
    p.arm("Left", 60, -26, 0, 104 + 3 * np.sin(4 * a), fold=46); p.arm("Right", 60, -26, 0, 104 - 3 * np.sin(4 * a), fold=46)
    p.add("Hips", 0, 0, 3 * np.sin(a)); p.add("Chest", 2, 5 * np.sin(a), 3 * np.sin(a)); p.add("Head", 6 + 3 * np.sin(2 * a), 4 * np.sin(a), 6 * np.sin(a))
    p.leg("Left", 0, 0, 0, 1.5, 6); p.leg("Right", 0, 6 + 6 * np.sin(4 * a), 0, 1.5, 6); p.tail(6, 18 * np.sin(a)); p.ears(3 * np.sin(2 * a))
    return p


# --------------------------------------------------------------------------- actions uniques
def _base(p, t):
    p.leg("Left", 0, 0, 0, 1.5, 6); p.leg("Right", 0, 0, 0, 1.5, 6); return p


def up(p, side, k, lift, bend, front=26.0):
    """Leve un bras a cote de la tete et non derriere : la tete est large, une main levee droit devient invisible."""
    s = 1 if side == "Left" else -1
    p.arm(side, 0, -26 + lift * k, -front * k, 14 - 10 * k)
    p.add(side + "LowerArm", 0, 0, bend * k * s)
    return p


def wave(t, T):
    p = _base(Pose(), t); breathe(p, t, 3.2); k = bump(0.0, 0.22, T - 0.35, T, t); w = np.sin(PI2 * t * 2.6)
    up(p, "Right", k, 90, 28 + 25 * w); p.add("RightHand", 0, 0, -14 * w * k)
    p.add("Head", -3 * k, -4 * k, -9 * k - 1.5 * k * w); p.add("Chest", 0, 0, -4 * k); p.hips(0.006 * k, 0.003 * k * w)
    p.tail(10 * k, 24 * k * w); p.ears(-4 * k)
    return p


def pickup(t, T):
    p = _base(Pose(), t); d = bump(0.0, 0.28, 0.42, 0.72, t); h = bump(0.46, 0.66, T - 0.22, T, t)
    p.hips(0, -0.115 * d, -0.02 * d); p.add("Hips", 26 * d); p.add("Spine", 20 * d); p.add("Chest", 14 * d); p.add("Head", -10 * d + 8 * h)
    p.leg("Left", 62 * d, 92 * d, 8 * d, 3, 8); p.leg("Right", 40 * d, 92 * d, -24 * d, 3, 8)
    p.arm("Right", 66 * d + 48 * h, -26, 0, 14 + 4 * d + 62 * h, fold=22 * h); p.arm("Left", 30 * d + 10 * h, -20, 0, 26 + 20 * d + 14 * h)
    p.tail(24 * d, 0)
    return p


def shake(t, T):
    p = _base(Pose(), t); k = bump(0.0, 0.18, T - 0.24, T, t); w = np.sin(PI2 * t * 5.2) * k
    p.arm("Left", 80 * k, -26 + 6 * k, 0, 14 + 8 * k + 16 * w); p.arm("Right", 80 * k, -26 + 6 * k, 0, 14 + 8 * k + 16 * w)
    p.add("Hips", 5 * k + 4 * w); p.add("Spine", 5 * k + 4 * w); p.add("Head", -4 * k - 6 * w); p.hips(0, -0.018 * k, 0.012 * w)
    p.leg("Left", 20 * k, 18 * k, 0, 3, 6); p.leg("Right", -14 * k, 16 * k, 6 * k, 3, 6); p.tail(12 * k + 8 * w, 0)
    return p


def jump(t, T):
    p = _base(Pose(), t); c = bump(0, 0.09, 0.12, 0.20, t); a = bump(0.12, 0.24, 0.42, 0.56, t); l = bump(0.50, 0.57, 0.60, T, t)
    q = c + l
    p.hips(0, -0.055 * q); p.add("Spine", 10 * q - 4 * a); p.add("Head", 4 * q - 8 * a)
    p.leg("Left", 30 * q + 34 * a, 56 * q + 52 * a, 4 * q - 14 * a, 2, 5); p.leg("Right", 30 * q + 10 * a, 56 * q + 34 * a, 4 * q - 20 * a, 2, 5)
    p.arm("Left", -24 * q + 34 * a, -26 + 84 * a, 0, 20 + 26 * a); p.arm("Right", -24 * q + 34 * a, -26 + 84 * a, 0, 20 + 26 * a)
    p.tail(-20 * q + 34 * a, 0); p.ears(18 * a)
    return p


def happy(t, T):
    p = _base(Pose(), t); k = bump(0, 0.16, T - 0.3, T, t); h = np.abs(np.sin(PI2 * t * 1.25)) * k
    p.hips(0, 0.085 * h - 0.02 * k * (1 - h)); up(p, "Left", k, 88 + 10 * h, 22 + 14 * h, 18); up(p, "Right", k, 88 + 10 * h, 22 + 14 * h, 18)
    p.leg("Left", 8 * k + 20 * h, 14 * k + 40 * h, -14 * h, 4, 6); p.leg("Right", 8 * k + 10 * h, 14 * k + 26 * h, -14 * h, 4, 6)
    p.add("Head", -10 * k, 0, 5 * np.sin(PI2 * t * 1.25) * k); p.add("Chest", -5 * k); p.tail(24 * k, 34 * np.sin(PI2 * t * 4) * k); p.ears(-6 * k)
    return p


def surprise(t, T):
    p = _base(Pose(), t); k = bump(0, 0.10, T - 0.32, T, t); o = np.exp(-t * 5) * np.sin(t * 28)
    p.arm("Left", 34 * k, -26 + 62 * k, 0, 14 + 58 * k); p.arm("Right", 34 * k, -26 + 62 * k, 0, 14 + 58 * k)
    p.add("Spine", -7 * k); p.add("Chest", -6 * k); p.add("Head", -5 * k + 3 * o); p.hips(0, 0.030 * bump(0, 0.08, 0.10, 0.22, t), -0.012 * k)
    p.leg("Left", -5 * k, 8 * k, 0, 4, 6); p.leg("Right", 5 * k, 8 * k, 0, 4, 6); p.tail(40 * k, 0); p.ears(-12 * k, -6 * k)
    return p


def give(t, T):
    p = _base(Pose(), t); breathe(p, t, 3.0); k = bump(0, 0.28, T - 0.35, T, t)
    p.arm("Left", 64 * k, -26 + 2 * k, 0, 14 + 34 * k, 16 * k, fold=16 * k); p.arm("Right", 64 * k, -26 + 2 * k, 0, 14 + 34 * k, 16 * k, fold=16 * k)
    p.add("Spine", 6 * k); p.add("Head", 6 * k, 0, 5 * k); p.tail(6, 16 * np.sin(PI2 * t * 1.6) * k)
    return p


def show(t, T):
    """Brandit fierement un objet au-dessus de la tete."""
    p = _base(Pose(), t); breathe(p, t, 3.0); k = bump(0, 0.26, T - 0.35, T, t)
    up(p, "Right", k, 100, 30, 34); p.arm("Left", 0, -26 + 26 * k, 0, 14 + 72 * k, fold=-30 * k)
    p.add("Head", -12 * k, -6 * k, -9 * k); p.add("Chest", -6 * k, 0, -3 * k); p.hips(0, 0.004 * k); p.leg("Left", 0, 0, 0, 1.5 + 4 * k, 6); p.leg("Right", 0, 0, 0, 1.5 + 4 * k, 6)
    p.tail(20 * k, 20 * np.sin(PI2 * t * 2) * k)
    return p


def nod(t, T):
    p = _base(Pose(), t); breathe(p, t, 3.0); k = bump(0, 0.12, T - 0.2, T, t)
    p.add("Head", 11 * k * np.sin(PI2 * t * 2.0), 0, 0); p.add("Chest", 2 * k * np.sin(PI2 * t * 2.0)); p.tail(4, 12 * np.sin(PI2 * t * 2)); p.ears(6 * k)
    return p


def turn_pose(t, T):
    """Pose d'essayage : les mains ecartees pour regarder sa tenue."""
    p = _base(Pose(), t); breathe(p, t, 3.0); k = bump(0, 0.22, T - 0.4, T, t); s = np.sin(PI2 * t * 0.9)
    p.arm("Left", 4, -26 + 34 * k, 0, 18 + 8 * k); p.arm("Right", 4, -26 + 34 * k, 0, 18 + 8 * k)
    p.add("Head", 13 * k, 16 * s * k, 0); p.add("Chest", 2 * k, 12 * s * k, 0); p.add("Hips", 0, 10 * s * k, 0); p.tail(6, -14 * s * k)
    return p


# --------------------------------------------------------------------------- outils
def _two(p, swing, elbow, lift=-22, fold=20, hand=0.0, off=10):
    """Deux mains sur un manche : la droite devant, la gauche un peu en retrait."""
    p.arm("Right", swing, lift, 0, elbow, hand, fold=fold); p.arm("Left", swing - off, lift, 0, elbow + 12, hand, fold=fold + 14); return p


def hack(t, T):
    """Coup de hache ou de pioche : on arme haut, on frappe devant."""
    p = _base(Pose(), t); u = bump(0.0, 0.24, 0.27, 0.40, t); d = bump(0.28, 0.38, 0.50, T, t); r = np.exp(-max(0, t - 0.38) * 14) * np.sin(max(0, t - 0.38) * 46) * (t > 0.38)
    _two(p, 128 * u + 46 * d + 4 * r, 14 + 62 * u + 6 * d, -26 + 6 * (u + d), 22 * (u + d), -16 * u + 10 * d)
    p.add("Hips", -5 * u + 15 * d); p.add("Spine", -9 * u + 15 * d + 2 * r); p.add("Chest", -9 * u + 10 * d, 10 * u - 4 * d); p.add("Head", 4 * u - 14 * d); p.hips(0, 0.010 * u - 0.040 * d, -0.010 * u + 0.018 * d)
    p.leg("Left", 24 * d + 6 * u, 26 * d, 0, 4, 8); p.leg("Right", -16 * d - 6 * u, 18 * d, 8 * d, 4, 8); p.tail(14 * u - 10 * d, 0); p.ears(8 * d); return p


def dig(t, T):
    """Pelletee : on plante, on appuie, on souleve sur le cote."""
    p = _base(Pose(), t); a = bump(0.0, 0.20, 0.34, 0.50, t); b = bump(0.36, 0.56, 0.72, T, t)
    _two(p, 52 * a + 66 * b, 14 + 6 * a + 30 * b, -22, 26 * (a + b), 14 * a - 18 * b, 16)
    p.add("Hips", 24 * a + 6 * b, 0, 0); p.add("Spine", 18 * a + 2 * b, -16 * b); p.add("Chest", 10 * a, -20 * b); p.add("Head", -6 * a, 14 * b); p.hips(0, -0.060 * a - 0.014 * b, 0.010 * a)
    p.leg("Left", 34 * a + 6 * b, 48 * a + 8 * b, 0, 4, 8); p.leg("Right", 6 * a, 34 * a + 8 * b, -20 * a, 4, 8); p.tail(16 * a, 12 * b); return p


def net(t, T):
    """Grand coup de filet, par-dessus puis devant."""
    p = _base(Pose(), t); u = bump(0.0, 0.16, 0.18, 0.32, t); d = bump(0.20, 0.32, 0.56, T, t)
    _two(p, 142 * u + 50 * d, 14 + 44 * u + 8 * d, -26 + 4 * u, 20 * (u + d), -22 * u + 16 * d)
    p.add("Hips", -4 * u + 14 * d); p.add("Spine", -10 * u + 14 * d); p.add("Chest", -8 * u + 8 * d, 14 * u - 8 * d); p.add("Head", -4 * u - 8 * d); p.hips(0, 0.020 * u - 0.045 * d, 0.030 * d)
    p.leg("Left", 34 * d, 34 * d, 0, 4, 8); p.leg("Right", -18 * d - 8 * u, 16 * d, 12 * d, 4, 8); p.tail(20 * u, 0); p.ears(12 * d); return p


def cast(t, T):
    """Lancer de ligne : on arme par-dessus l'epaule, puis coup de fouet."""
    p = _base(Pose(), t); u = bump(0.0, 0.26, 0.32, 0.44, t); d = sm(0.34, 0.48, t)
    p.arm("Right", 136 * u + 54 * d, -26, 0, 14 + 74 * u + 22 * d, -20 * u + 4 * d, fold=8 * d); p.arm("Left", 30 * u + 46 * d, -22, 0, 30 + 36 * d, fold=30 * d)
    p.add("Spine", -9 * u + 5 * d); p.add("Chest", -6 * u, 16 * u - 4 * d); p.add("Head", -5 * u + 2 * d); p.hips(0, 0.004 * u - 0.010 * d, -0.012 * u); p.leg("Left", 10 * d, 8 * d, 0, 3, 8); p.leg("Right", -8 * d, 6 * d, 4 * d, 3, 8); p.tail(12 * u, 0); return p


def fish(t, T):
    """Attente, la canne tenue a deux mains."""
    p = Pose(); breathe(p, t, T); s = np.sin(PI2 * t / T)
    p.arm("Right", 54 + 2 * s, -26, 0, 36 + 2 * s, 4, fold=8); p.arm("Left", 46 + 2 * s, -22, 0, 66, fold=30)
    p.add("Spine", 5); p.add("Head", 6, 5 * np.sin(PI2 * t / T * 0.5 * 2), 2 * s); p.leg("Left", 10, 8, 0, 3, 8); p.leg("Right", -8, 6, 4, 3, 8); p.tail(8, 14 * s); p.ears(3 * s); return p


def reel(t, T):
    """Ca mord : on tire vers l'arriere et on mouline."""
    p = Pose(); a = PI2 * t / T; breathe(p, t, T, 0.5); w = np.sin(a * 2)
    p.arm("Right", 72 + 5 * w, -26, 0, 52 + 4 * w, -8, fold=8); p.arm("Left", 48 + 10 * np.sin(a * 3), -22, 0, 70 + 12 * np.cos(a * 3), fold=32)
    p.add("Hips", -6); p.add("Spine", -8 + 2 * w); p.add("Chest", -4, 5 * np.sin(a)); p.add("Head", 10, 4 * np.sin(a)); p.hips(0.006 * np.sin(a), -0.028, -0.020)
    p.leg("Left", 34, 34, 0, 5, 8); p.leg("Right", 4, 36, -10, 5, 8); p.tail(20, 24 * w); p.ears(8 + 4 * w); return p


def hammer(t, T):
    """Trois petits coups de marteau sur l'etabli."""
    p = _base(Pose(), t); k = bump(0, 0.14, T - 0.2, T, t); w = 0.5 - 0.5 * np.cos(PI2 * np.clip((t - 0.10) / (T - 0.30), 0, 1) * 3)
    p.arm("Right", (44 + 44 * w) * k, -26, 0, 14 + (16 + 52 * w) * k, (12 - 20 * w) * k, fold=16 * k); p.arm("Left", 54 * k, -24, 0, 14 + 22 * k, fold=26 * k)
    p.add("Spine", (10 - 5 * w) * k); p.add("Chest", 4 * k, 5 * w * k); p.add("Head", (12 - 4 * w) * k, 0, 3 * k); p.tail(6, 16 * np.sin(PI2 * t * 2) * k); return p


def pour(t, T):
    """Arroser une fois, l'arrosoir tenu devant soi."""
    p = _base(Pose(), t); breathe(p, t, 3.0); k = bump(0, 0.24, T - 0.28, T, t); s = np.sin(PI2 * t * 1.4)
    p.arm("Right", (56 + 3 * s) * k, -20, 0, 14 + 14 * k, (26 + 6 * s) * k, fold=6 * k); p.arm("Left", 40 * k, -24, 0, 14 + 32 * k, fold=26 * k); p.add("Spine", 8 * k); p.add("Chest", 5 * k, 6 * s * k); p.add("Head", 12 * k, 3 * s * k, 3 * k); p.tail(8, 14 * s * k); return p


def clap(t, T):
    p = Pose(); breathe(p, t, T); w = np.abs(np.sin(PI2 * t / T * 2)); s = np.sin(PI2 * t / T)
    for sd in ("Left", "Right"): p.arm(sd, 62, -26, 0, 62, fold=22 + 26 * w)
    p.add("Head", -3, 4 * s, 4 * s); p.hips(0, 0.010 * w); p.leg("Left", 0, 5 * w, 0, 2, 6); p.leg("Right", 0, 5 * (1 - w), 0, 2, 6); p.tail(14, 26 * s); p.ears(-4 * w); return p


def eat(t, T):
    p = _base(Pose(), t); breathe(p, t, 3.0); k = bump(0, 0.24, T - 0.3, T, t); w = np.sin(PI2 * t * 3.2) * k
    p.arm("Right", 58 * k, -26, 0, 14 + (104 + 6 * w) * k, fold=30 * k); p.arm("Left", 58 * k, -26, 0, 14 + (104 + 6 * w) * k, fold=30 * k); p.add("Head", (6 + 5 * w) * k, 0, 4 * np.sin(PI2 * t * 0.8) * k); p.tail(10, 26 * np.sin(PI2 * t * 1.6) * k); return p


def swim(t, T):
    """Crawl : le corps a plat sur l'eau, la tete relevee."""
    p = Pose(); ph = t / T; c, s = np.cos(PI2 * ph), np.sin(PI2 * ph)
    p.add("Hips", 74, 0, 7 * s); p.add("Spine", -4); p.add("Chest", -6, 10 * s, 0); p.add("Head", -46, 6 * s, 0)
    p.arm("Left", 96 + 78 * c, -26 + 34 * np.maximum(0, s), 0, 14 + 26 * np.maximum(0, s)); p.arm("Right", 96 - 78 * c, -26 + 34 * np.maximum(0, -s), 0, 14 + 26 * np.maximum(0, -s))
    k = np.sin(3 * PI2 * ph); p.leg("Left", 4 + 15 * k, 8 + 8 * k, 34, 2, 3); p.leg("Right", 4 - 15 * k, 8 - 8 * k, 34, 2, 3)
    p.hips(0, 0.010 * np.sin(2 * PI2 * ph), 0); p.tail(10, 14 * s); p.ears(10)
    return p


def floating(t, T):
    """Sur place, debout dans l'eau : les bras balaient, les jambes pedalent."""
    p = Pose(); ph = t / T; c, s = np.cos(PI2 * ph), np.sin(PI2 * ph)
    p.add("Spine", 6); p.add("Head", -6, 5 * s, 0); p.hips(0, 0.016 * np.sin(2 * PI2 * ph), 0)
    p.arm("Left", 34 + 10 * c, 22 + 6 * s, 0, 30 + 12 * c); p.arm("Right", 34 + 10 * c, 22 + 6 * s, 0, 30 + 12 * c)
    p.leg("Left", 22 + 24 * c, 40 + 18 * s, 14, 4, 4); p.leg("Right", 22 - 24 * c, 40 - 18 * s, 14, 4, 4); p.tail(8, 10 * s)
    return p


CLIPS = {
    # nom : (fonction, duree, images/s)
    "idle-loop": (idle, 3.2, 12), "walk-loop": (walk, 0.60, 30), "run-loop": (run, 0.44, 36), "sit-loop": (sit, 3.6, 12), "sit_ground-loop": (sit_ground, 3.6, 12),
    "dance-loop": (dance, 2.0, 24), "talk-loop": (talk, 2.4, 15), "think-loop": (think, 3.0, 12), "sad-loop": (sad, 3.2, 12), "sleep-loop": (sleep, 4.0, 10),
    "lookout-loop": (lookout, 5.0, 12), "water-loop": (water, 2.2, 12), "flute-loop": (play_flute, 2.4, 18), "swim-loop": (swim, 1.5, 24), "float-loop": (floating, 2.4, 15),
    "wave": (wave, 1.7, 30), "pickup": (pickup, 1.0, 30), "shake": (shake, 1.0, 30), "jump": (jump, 0.72, 30), "happy": (happy, 1.6, 30), "surprise": (surprise, 1.1, 30),
    "give": (give, 1.5, 24), "show": (show, 1.9, 24), "nod": (nod, 1.1, 24), "turn_pose": (turn_pose, 2.4, 24),
    "hack": (hack, 0.80, 30), "dig": (dig, 0.95, 30), "net": (net, 0.75, 30), "cast": (cast, 0.90, 30), "fish-loop": (fish, 3.2, 10), "reel-loop": (reel, 1.2, 20),
    "hammer": (hammer, 1.30, 24), "pour": (pour, 1.30, 20), "clap-loop": (clap, 0.90, 20), "eat": (eat, 1.40, 20),
}


def build_animations(g, rig, base, scale=1.0, only=None):
    for name, (fn, T, fps) in CLIPS.items():
        if only and name not in only:
            continue
        n = max(2, int(round(T * fps)))
        frames = []
        for i in range(n + 1):
            p = fn(T * i / n, T)
            h = p["_hips"]; p["_hips"] = tuple(x * scale for x in h)
            frames.append({k: v for k, v in p.items() if k == "_hips" or k in rig.idx})
        g.animation(name, rig, base, n / T, frames)
