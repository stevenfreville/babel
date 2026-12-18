"""Trois musiques de fond pour la cité, à écouter sur la page art/son/musique (17 décembre 2026).

    python art/son/musique.py              les trois, et les sons posés par-dessus
    python art/son/musique.py tambours     une seule
    python art/son/musique.py jeu          les quatre morceaux de la cité : game/audio/musique_1 à 4.ogg

Steven, le 17 décembre : les bruits de chantier seuls sont pénibles, il veut « une petite musique, avec des drums »,
pas forte. Trois directions qui ne se ressemblent pas :
- « tambours » : les ouvriers battent le rythme. Tambours sur cadre, darbouka, le bois et la brique du chantier
  joués EN RYTHME, et un oud qui passe. 92 à la noire.
- « veillee » : le soir, autour du feu. Une lyre, une flûte, un tambour qui respire à peine. Lent, à trois temps.
- « lofi » : un beat lo-fi, piano électrique et oud découpé, comme une playlist pour se concentrer. 76, un peu traînant.

Tout est calculé (synth.py) : rien d'enregistré, rien à créditer. SON_WAV=dossier garde aussi les .wav et les pistes.
"""

import os
import sys

import numpy as np
from scipy.io import wavfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen  # noqa: E402
from gen import brick_clack, encode, stone_tink, wood_knock  # noqa: E402
from synth import *  # noqa: E402,F403

PAGE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "musique", "audio")
LUFS = -20.0   # le volume des extraits ; dans la cité, la musique passera bien dessous les gestes

IR_PIECE = make_ir(0.9, 61, 0.010, 5200, 0.5)
IR_PLACE = make_ir(1.7, 62, 0.022, 4800, 0.42)
IR_NUIT = make_ir(3.0, 63, 0.030, 5000, 0.42)


# ================================================================ les instruments

def soft(x, vel, dark=1400.0, clear=9000.0):
    """Frappé moins fort, un instrument est plus doux ET plus sombre : c'est ce qui fait croire à une main."""
    return lp(x, dark * (clear / dark) ** np.clip(vel, 0, 1), 1) * (0.25 + 0.75 * vel)


def corde(m, dur, seed, t60, clair, part):
    """Une corde pincée qui a du corps. La corde calculée seule (`pluck`) est maigre : son attaque est tirée au
    hasard, et la note elle-même peut y être plus faible que ses harmoniques. On lui rend sa fondamentale, et on
    use les aigus. clair : jusqu'à quelle harmonique on entend net. part : la place de la corde brute."""
    f = midi(m)
    t = tt(dur)
    y = lp(pluck(f, dur, seed, 0.30, t60, 0.28, 0.35), f * clair, 1)
    y /= np.abs(y).max() + 1e-12
    life = t60 / 6.9 * 1.3
    body = sum(a * np.exp(-t * k ** 0.6 / life) * np.sin(TAU * f * k * t) for k, a in ((1, 1.0), (2, 0.5), (3, 0.24), (4, 0.10)))
    return ring_out((y * part + body * (1 - part)) * np.minimum(1, t / 0.0025))


def oud(m, dur, seed):
    """Deux cordes à l'unisson, un rien désaccordées, et la caisse qui répond."""
    a = corde(m - 0.025, dur, seed, 2.0, 5.0, 0.5)
    b = corde(m + 0.025, dur, seed + 1, 2.0, 5.0, 0.5)
    y = a + np.concatenate([np.zeros(n_(0.005)), b])[: len(a)] * 0.8
    return y + bp(y, 210, 2.0) * 0.4 + bp(white(dur, seed + 2), 900, 1.0) * perc(dur, 0.006) * 0.12


def lyre(m, dur, seed):
    """La lyre : une seule corde, plus longue et plus claire."""
    return corde(m, dur, seed, 3.2, 7.0, 0.45)


def daf(seed, f=78.0, ring=1.0):
    """Le grand tambour sur cadre : une peau large, plus longue et plus ronde que `dum`."""
    dur = 1.3
    body = np.tanh(sine(curve((f * 1.35, f, 0.09), (f, f * 0.985, dur), dur=dur)) * 1.5) * perc(dur, 0.26 * ring, 0.004) * 0.7
    skin = modal(dur, [(f * 1.59, 0.16 * ring, 0.6), (f * 2.14, 0.12 * ring, 0.5), (f * 2.3, 0.11, 0.3),
                       (f * 2.92, 0.07, 0.35), (f * 3.6, 0.05, 0.25), (f * 4.9, 0.035, 0.14)], seed)
    hand = lp(white(dur, seed + 1), 1500) * perc(dur, 0.010, 0.0015) * 0.5
    return body + skin + hand


def doum(seed, f=148.0):
    """La darbouka, au centre : un coup rond qui tombe vite."""
    dur = 0.55
    body = np.tanh(sine(curve((f * 1.5, f, 0.035), (f, f * 0.97, dur), dur=dur)) * 1.8) * perc(dur, 0.11, 0.0015)
    over = modal(dur, [(f * 2.3, 0.05, 0.35), (f * 3.5, 0.03, 0.22)], seed)
    return body * 0.8 + over + bp(white(dur, seed + 1), 900, 0.9) * perc(dur, 0.008) * 0.5


def tak(seed, f=560.0):
    """La darbouka, au bord : sec, clair, un peu métallique."""
    rng = np.random.default_rng(seed)
    f *= rng.uniform(0.985, 1.015)
    y = modal(0.3, [(f, 0.030, 0.8), (f * 1.73, 0.036, 1.0), (f * 2.61, 0.024, 0.6), (f * 3.9, 0.014, 0.35)], seed)
    return y + click(0.3, seed + 1, 1800, 8500, 0.005) * 0.9


def ka(seed):
    """Le même, du bout du doigt."""
    return lp(tak(seed, 500.0), 3200) * 0.6


def shaker(seed, long=0.05):
    """Des graines dans une calebasse."""
    x = bp(hp(white(0.16, seed), 3000), 6200, 0.8)
    return x * swell(0.16, 0.018, 0.10, long * 0.3)


def riq(seed):
    """Les cymbalettes du tambourin."""
    rng = np.random.default_rng(seed)
    parts = [(rng.uniform(3800, 9500), rng.uniform(0.03, 0.09), rng.uniform(0.3, 1)) for _ in range(9)]
    return modal(0.35, parts, seed, 0.002) * 0.35 + click(0.35, seed + 1, 4000, 10000, 0.012) * 0.4


def claps(seed):
    """Quelques mains, jamais tout à fait ensemble."""
    rng = np.random.default_rng(seed)
    b = buf(0.4)
    for k in range(5):
        x = bp(white(0.12, seed * 31 + k), rng.uniform(950, 1700), 1.1) * perc(0.12, rng.uniform(0.012, 0.022), 0.0008)
        put(b, x, 0.012 + rng.uniform(0, 0.020), rng.uniform(0.5, 1), rng.uniform(-0.7, 0.7))
    return b


def ney(notes, beat, seed, breath=0.16):
    """La flûte de roseau, d'un seul souffle par phrase : (hauteur, temps). Elle glisse d'une note à l'autre, vibre
    quand elle tient, et on entend l'air."""
    total = sum(d for _, d in notes) * beat
    n = n_(total + 0.5)
    target = np.zeros(n)
    at = 0.0
    starts = []
    for m, d in notes:
        i, j = n_(at) if at else 0, min(n, n_(at + d * beat))
        target[i:j] = m
        starts.append((i, j))
        at += d * beat
    target[starts[-1][1]:] = notes[-1][0]
    pitch = lp(np.concatenate([np.full(SR, target[0]), target]), 7.0, 1)[SR:]   # le glissé
    vib = np.zeros(n)
    level_ = np.zeros(n)
    rng = np.random.default_rng(seed)
    for (i, j) in starts:
        s = np.arange(j - i) / SR
        vib[i:j] = np.clip((s - 0.35) / 0.8, 0, 1)
        level_[i:j] = rng.uniform(0.82, 1.0) * (1 - 0.30 * np.exp(-s / 0.05))      # un petit coup de langue
    t = np.arange(n) / SR
    level_ = lp(level_, 9.0, 1)
    pitch = pitch + vib * 0.16 * np.sin(TAU * 4.7 * t + rng.uniform(0, 6)) + 0.05 * (2 * wander(n / SR, seed + 1, 1.2)[:n] - 1)
    ph = TAU * np.cumsum(midi(pitch)) / SR
    env = level_ * fit(swell(total + 0.5, 0.16, 0.5, max(0.01, total - 0.16)), n)
    y = np.sin(ph) + 0.34 * env * np.sin(2 * ph + 0.4) + 0.20 * env ** 2 * np.sin(3 * ph) + 0.05 * np.sin(4 * ph)
    air = white(n / SR, seed + 2)[:n]
    f0 = float(midi(np.mean([m for m, _ in notes])))
    air = bp(air, f0 * 2, 1.2) * 0.8 + bp(air, 3000, 0.6) * 0.35
    return y * env * 0.5 + air * env * breath


def rhodes(m, dur, seed, vel=0.7):
    """Le piano électrique : une lame qui sonne, plus mordante quand on la frappe."""
    f = midi(m)
    t = tt(dur)
    idx = (0.9 + 1.3 * vel) * np.exp(-t / 0.30) + 0.25
    tone = np.sin(TAU * f * t + idx * np.sin(TAU * f * t))
    tine = np.sin(TAU * f * t + 0.5 * vel * np.exp(-t / 0.045) * np.sin(TAU * f * 13.98 * t))
    y = (tone * 0.75 + tine * 0.45) * np.exp(-t / (1.9 * (220 / f) ** 0.35)) * np.minimum(1, t / 0.004)
    return ring_out(y, 0.2, 0.12) * vel


def basse(m, dur, seed):
    """Une basse ronde, un peu saturée : sans ces harmoniques, un téléphone n'en rendrait rien."""
    f = midi(m)
    t = tt(dur)
    y = np.tanh(1.7 * (np.sin(TAU * f * t) + 0.35 * np.sin(TAU * 2 * f * t) + 0.12 * np.sin(TAU * 3 * f * t)))
    return lp(y * np.minimum(1, t / 0.008) * np.exp(-t / 0.9) * np.clip((dur - t) / 0.05, 0, 1), 900)


def grosse_caisse(seed, f=56.0):
    dur = 0.45
    y = np.tanh(sine(curve((f * 2.8, f, 0.045), (f, f * 0.92, dur), dur=dur)) * 1.9) * perc(dur, 0.12, 0.001)
    return lp(y + click(dur, seed, 800, 3500, 0.004) * 0.35, 4200)


def caisse_claire(seed):
    """Moitié tambour sur cadre, moitié mains : elle reste de la même famille que la cité."""
    b = stereo(tak(seed, 330.0)) * 0.5
    x = lp(hp(white(0.3, seed + 3), 900), 5200) * perc(0.3, 0.055, 0.001)
    return b + stereo(x) * 0.55 + claps(seed + 5)[: len(b)] * 0.6


# ================================================================ le séquenceur

class Morceau:
    """Des pistes, une grille (des pas par mesure), un balancement, et des mains qui ne tombent jamais pile."""

    def __init__(self, beat, beats, steps, bars, tail, seed, swing=0.0, loose=0.006):
        self.beat, self.beats, self.steps, self.bars = beat, beats, steps, bars
        self.bar = beat * beats
        self.step = self.bar / steps
        self.swing, self.loose = swing, loose
        self.len = bars * self.bar + tail
        self.rng = np.random.default_rng(seed)
        self.pistes = {}
        self.tirages = {}

    def quand(self, bar, step):
        off = self.swing * self.step if int(step) % 2 == 1 and self.steps == 16 else 0.0
        return bar * self.bar + step * self.step + off

    def voix(self, fn, n=6, *a, **k):
        """n prises du même coup : deux coups de suite ne sont jamais le même fichier."""
        key = (fn.__name__, a, tuple(sorted(k.items())))
        if key not in self.tirages:
            self.tirages[key] = ([fn(1000 + 37 * i, *a, **k) for i in range(n)], [-1])
        takes, last = self.tirages[key]
        i = int(self.rng.integers(len(takes)))
        if i == last[0]:
            i = (i + 1) % len(takes)
        last[0] = i
        return takes[i]

    def pose(self, piste, x, bar, step, gain=1.0, pan=0.0, loose=None):
        if piste not in self.pistes:
            self.pistes[piste] = buf(self.len)
        j = self.loose if loose is None else loose
        put(self.pistes[piste], x, max(0.0, self.quand(bar, step) + self.rng.normal(0, j)), gain, pan)

    def coup(self, piste, fn, bar, step, vel, pan=0.0, *a, **k):
        vel = float(np.clip(vel * self.rng.uniform(0.88, 1.08), 0.05, 1))
        x = self.voix(fn, 6, *a, **k)
        self.pose(piste, np.stack([soft(x[:, c], vel) for c in (0, 1)], axis=1) if x.ndim == 2 else soft(x, vel),
                  bar, step, 1.0, pan)

    def mixe(self, reglages, duck=None):
        """reglages : piste -> (volume visé en LUFS, salle, part de salle). Le volume de chaque piste se mesure."""
        out = buf(self.len + 4.0)
        for nom, (cible, ir, wet) in reglages.items():
            x = hp(self.pistes[nom], 40)
            # Mesuré là où la piste joue, pas sur ses silences.
            c = np.concatenate([[0.0], np.cumsum((x ** 2).sum(axis=1))])
            k = (c[n_(0.4):: n_(0.1)] - c[:-n_(0.4): n_(0.1)]) / n_(0.4)
            actif = k[k > k.max() * 0.01].mean()
            x = x * 10 ** ((cible - 10 * np.log10(actif + 1e-12)) / 20)
            if duck is not None and nom not in ("caisse",):
                x = x * duck[: len(x), None]
            y = reverb(x, ir, wet)
            out[: min(len(out), len(y))] += y[: len(out)]
            if os.environ.get("SON_WAV"):
                garde(f"piste-{nom}", y / max(1.0, np.abs(y).max()))
        return out


def garde(nom, x):
    d = os.environ.get("SON_WAV")
    if d:
        os.makedirs(d, exist_ok=True)
        wavfile.write(os.path.join(d, nom + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))


# ================================================================ 1. LES TAMBOURS DU CHANTIER

# Un pas = une double croche. Majuscule : appuyé. D/d doum, T/t tak, k du bout du doigt, . rien.
BALADI = ["D.D.k.T.D.k.T.kk", "D.Dkk.T.D.tkT.k.", "D.D.k.TkD.k.T.tk", "D.Dk..T.Dk.kT.k."]
MAQSUM = ["D.T.k.T.D.k.T.kk", "D.Tkk.T.Dk.kT.k.", "D.T.kkT.D.k.Tkkk", "D.Tk..TkD.t.T.k."]
RELANCE = ["D.D.T.D.TtktTktT", "D..kT..kT.TtTkTk"]
DAF_A = ["D.......D.....d.", "D.....d.D......."]
DAF_B = ["D.....D.D...d...", "D..d....D.....d."]


def joue(m, bar, ligne, piste_g, piste_a, force=1.0, pan=0.1, daf_=False, peau=()):
    for s, c in enumerate(ligne):
        if c == ".":
            continue
        v = (0.95 if c.isupper() else 0.45) * force * (1.06 if s == 0 else 1.0)
        if c in "Dd":
            m.coup(piste_g, daf if daf_ else doum, bar, s, v, -0.12 if daf_ else pan, *peau)
        elif c in "Tt":
            m.coup(piste_a, tak, bar, s, v * 0.9, pan + 0.08)
        else:
            m.coup(piste_a, ka, bar, s, 0.42 * force, pan + 0.14)


# L'oud, en mode hijaz (ré, mi bémol, fa dièse, sol, la, si bémol, do). Une mesure : (pas, note, vélocité).
Q1 = [(0, 62, 1), (3, 62, .7), (6, 63, .8), (8, 66, 1), (11, 63, .7), (12, 62, .9)]
R1 = [(0, 67, .9), (2, 66, .7), (4, 63, .8), (6, 66, .9), (8, 62, 1)]
Q2 = [(0, 69, 1), (3, 70, .8), (4, 69, .8), (6, 67, .8), (8, 66, .9), (10, 67, .8), (12, 69, 1)]
R2 = [(0, 67, .9), (3, 66, .8), (6, 63, .8), (8, 66, .8), (10, 63, .7), (12, 62, 1)]
Q3 = [(0, 74, 1), (3, 72, .8), (6, 70, .8), (8, 69, 1), (12, 67, .8), (14, 66, .7)]

# Les quatre morceaux de la cité. Les mêmes musiciens, pas la même danse : la vitesse, la frappe, la mélodie, l'endroit
# où tout s'arrête pour laisser le bois et les mains. Le premier est celui que Steven a choisi, à la note près.
# `creux` : les mesures sans darbouka ni oud. `darbouka` : où elle joue. `change` : entre les deux, la deuxième frappe.
# `sortie` : la mesure où l'on commence à partir. `bas` : l'oud, tant de demi-tons plus bas. `peau` : la
# note du grand tambour. `plus` : ce morceau mixé autrement, en dB par piste.
PREMIER = dict(
    tempo=92, graine=7, swing=0.10, mesures=32, creux=(16, 20), darbouka=((4, 16), (20, 30)), change=(12, 24), sortie=28,
    frappes=(BALADI, MAQSUM), oud=(8, 28), mains=((24, 28),), bas=0, peau=78.0, maillet=(4, 12),
    chant={8: Q1, 9: R1, 12: Q2, 13: R2, 20: Q1, 21: R1, 22: Q2, 23: R2, 24: Q3, 25: R2, 26: Q1, 27: R1})

# La procession : plus lente, un pas de marche, l'oud dans le grave avec de longues notes.
AYYUB = ["D..kD.T.D..kD.T.", "D..kD.T.D.kkD.T.", "D..kD.TkD..kD.Tk", "D..kD.T.D.t.D.T."]
MALFUF = ["D..T..T.D..T..T.", "D..T..TkD..T..T.", "D.kT..T.D.kT..Tk", "D..Tk.T.D..T.kT."]
PROCESSION = dict(
    tempo=82, graine=31, swing=0.06, mesures=28, creux=(14, 16), darbouka=((4, 14), (16, 26)), change=(10, 20), sortie=24,
    frappes=(AYYUB, MALFUF), oud=(6, 24), mains=(), bas=5, peau=70.0, maillet=(12,),
    plus={"daf": -3.0, "darbouka": -2.0, "oud": -2.5, "bord": 1.0},
    chant={6: [(0, 69, 1), (6, 70, .8), (8, 69, .9)], 7: [(0, 67, .9), (4, 66, .8), (8, 67, .8), (12, 69, .9)],
           8: [(0, 70, 1), (6, 69, .8), (8, 67, .8)], 9: [(0, 66, .9), (4, 63, .8), (8, 62, 1)],
           12: [(0, 74, 1), (6, 72, .8), (8, 70, .8), (12, 69, .8)], 13: [(0, 70, .9), (4, 69, .8), (8, 69, 1)],
           16: [(0, 69, 1), (6, 70, .8), (8, 69, .9)], 17: [(0, 67, .9), (4, 66, .8), (8, 67, .8), (12, 69, .9)],
           18: [(0, 70, 1), (6, 69, .8), (8, 67, .8)], 19: [(0, 66, .9), (4, 63, .8), (8, 62, 1)],
           22: [(0, 67, 1), (6, 66, .8), (8, 63, .9), (12, 66, .7)], 23: [(0, 62, 1)]})

# La fête qui se prépare : plus vive, beaucoup de mains, un oud qui sautille.
SAIDI = ["D.T.k.D.D.k.T.kk", "D.Tkk.D.Dk.kT.k.", "D.T.kkD.D.k.T.tk", "D.Tk..DkD.k.Tkk."]
FETE = dict(
    tempo=100, graine=53, swing=0.12, mesures=36, creux=(20, 24), darbouka=((2, 20), (24, 34)), change=(12, 28), sortie=32,
    frappes=(SAIDI, MAQSUM), oud=(8, 32), mains=((12, 16), (28, 32)), bas=0, peau=82.0, maillet=(4, 12),
    chant={8: [(0, 62, 1), (2, 66, .8), (4, 67, .8), (6, 69, 1), (10, 69, .7), (12, 70, .8), (14, 69, .8)],
           9: [(0, 67, 1), (3, 66, .7), (6, 67, .8), (8, 69, 1)],
           12: [(0, 69, 1), (2, 70, .8), (4, 72, .9), (6, 70, .8), (8, 69, .9), (10, 67, .8), (12, 66, .9)],
           13: [(0, 67, .9), (2, 66, .8), (4, 63, .8), (6, 62, 1), (10, 62, .7), (12, 62, .9)],
           16: [(0, 62, 1), (2, 66, .8), (4, 67, .8), (6, 69, 1), (10, 69, .7), (12, 70, .8), (14, 69, .8)],
           17: [(0, 67, 1), (3, 66, .7), (6, 63, .8), (8, 62, 1)],
           24: [(0, 74, 1), (2, 74, .7), (4, 72, .8), (6, 70, .8), (8, 72, .9), (12, 69, .9)],
           25: [(0, 70, .9), (2, 69, .8), (4, 67, .8), (6, 66, .8), (8, 69, 1)],
           28: [(0, 69, 1), (2, 70, .8), (4, 72, .9), (6, 70, .8), (8, 69, .9), (10, 67, .8), (12, 66, .9)],
           29: [(0, 67, .9), (2, 66, .8), (4, 63, .8), (6, 62, 1), (10, 62, .7), (12, 62, .9)]})

# L'ombre de midi : le plus calme. Le grand tambour, peu de darbouka, et de la place entre les phrases.
WAHDA = ["D.....k.T.....k.", "D...k...T...k.k.", "D.....k.T..k....", "D..k....T.....kk"]
MIDI = dict(
    tempo=74, graine=71, swing=0.14, mesures=26, creux=(12, 14), darbouka=((4, 12), (14, 23)), change=(99, 99), sortie=22,
    frappes=(WAHDA, WAHDA), oud=(4, 22), mains=(), bas=3, peau=74.0, maillet=(12,),
    plus={"daf": -3.0, "darbouka": -2.0, "oud": -4.0},
    chant={4: [(0, 62, 1), (4, 63, .7), (6, 66, .9), (12, 67, .8)], 5: [(0, 69, 1)],
           8: [(0, 70, .9), (3, 69, .8), (6, 67, .8), (8, 66, .9)], 9: [(0, 63, .8), (4, 66, .7), (6, 62, 1)],
           14: [(0, 69, 1), (4, 70, .7), (6, 72, .9), (12, 70, .8)], 15: [(0, 69, 1)],
           18: [(0, 67, .9), (3, 66, .8), (6, 63, .8), (8, 66, .9)], 19: [(0, 63, .8), (4, 62, 1)]})


def danse(d):
    m = Morceau(60 / d["tempo"], 4, 16, d["mesures"], 2.5, d["graine"], swing=d["swing"])
    r = m.rng
    vide, (joue_1, joue_2), (ch_1, ch_2), fini = d["creux"], d["darbouka"], d["change"], d["sortie"]
    peau = (d["peau"],) if d["peau"] != 78.0 else ()
    for bar in range(d["mesures"]):
        fin = bar % 4 == 3
        entree = min(1.0, 0.72 + 0.07 * bar) if bar < 4 else 1.0
        creux = vide[0] <= bar < vide[1]
        sortie = bar >= fini
        joue(m, bar, (DAF_A if bar < 8 or sortie else DAF_B)[int(r.integers(2))], "daf", "bord", entree * (0.8 if sortie else 1),
             daf_=True, peau=peau)
        # Les graines, en croches avec les doubles à peine là.
        for s in range(0, 16):
            if s % 2 and (bar < 2 or sortie or r.random() < 0.35):
                continue
            m.coup("graines", shaker, bar, s, (0.75 if s % 4 == 2 else 0.5 if s % 2 == 0 else 0.22) * entree, 0.45)
        if joue_1[0] <= bar < joue_1[1] or joue_2[0] <= bar < joue_2[1]:
            if fin and bar not in (fini - 1, fini + 1) and d["tempo"] > 80:
                joue(m, bar, RELANCE[int(r.integers(2))], "darbouka", "bord", 0.95)
            else:
                joue(m, bar, d["frappes"][0 if bar < ch_1 or bar >= ch_2 else 1][int(r.integers(4))], "darbouka", "bord", 0.8 if bar < 8 else 0.92)
        # Le maillet, la brique, la pierre : des percussions comme les autres, toujours dans le rythme.
        if bar >= 6 and not sortie:
            for s in (d["maillet"] if not creux else (4, 7, 12)):
                m.coup("chantier", wood_knock_, bar, s, 0.7, -0.5)
            if creux or bar % 2 == 1:
                for s in ((2, 10, 14) if creux else (10,)):
                    m.coup("chantier", stone_, bar, s, 0.5, 0.55)
            if creux and bar >= vide[1] - 2:
                m.coup("chantier", brick_, bar, 0, 0.6, 0.2)
                m.coup("chantier", brick_, bar, 8, 0.5, 0.2)
        if creux or any(i <= bar < j for i, j in d["mains"]):
            m.coup("mains", claps, bar, 4, 0.8)
            m.coup("mains", claps, bar, 12, 0.9)
            if fin:
                m.coup("mains", claps, bar, 14, 0.7)
        if bar >= 8 and bar % 2 == 0 and not creux and not sortie:
            m.coup("riq", riq, bar, 4, 0.5, 0.3)
            m.coup("riq", riq, bar, 12, 0.6, 0.3)
        if bar in d["chant"]:
            notes = d["chant"][bar]
            for k, (s, note, v) in enumerate(notes):
                # Une note qu'on laisse sonner jusqu'à la suivante, quand elle est longue.
                tient = max(1.5, min(3.0, ((notes[k + 1][0] if k + 1 < len(notes) else 16) - s) * m.step + 0.5)) if d is not PREMIER else 1.5
                m.pose("oud", soft(oud(note - d["bas"], tient, 9000 + bar * 40 + k * 2), v, 2200), bar, s, 1.0, 0.18, 0.008)
        if d["oud"][0] <= bar < d["oud"][1] and not creux and bar % 2 == 0:
            # Le bourdon de l'oud : la tonique dans le grave, jamais plus bas que sa corde la plus grosse.
            bas = 38 - d["bas"] + (12 if d["bas"] else 0)
            m.pose("oud", soft(oud(bas, 2.6, 700 + bar), 0.7, 1600), bar, 0, 0.8, 0.05)
            m.pose("oud", soft(oud(bas + 12, 2.2, 800 + bar), 0.5, 1600), bar, 0.1, 0.5, 0.05)
    m.coup("daf", daf, d["mesures"], 0, 1.0, -0.12, *peau)
    m.coup("darbouka", doum, d["mesures"], 0, 0.9, 0.1)
    m.pose("oud", oud(50 - d["bas"], 2.6, 999), d["mesures"], 0, 0.8, 0.1)
    plus = d.get("plus", {})
    reglages = {"daf": (-24.5, IR_PLACE, 0.16), "darbouka": (-25, IR_PLACE, 0.14), "bord": (-25, IR_PLACE, 0.17),
                "graines": (-36, IR_PIECE, 0.12), "chantier": (-30, IR_PLACE, 0.24), "mains": (-28, IR_PLACE, 0.25),
                "riq": (-34, IR_PLACE, 0.2), "oud": (-22.5, IR_PLACE, 0.2)}
    return m.mixe({nom: (v + plus.get(nom, 0.0), ir, wet) for nom, (v, ir, wet) in reglages.items()})


def tambours():
    return danse(PREMIER)


def wood_knock_(seed):
    return wood_knock(430 * (1 + 0.02 * np.sin(seed)), seed)


def stone_(seed):
    return stone_tink(seed, 2100.0)


def brick_(seed):
    return brick_clack(seed)


# ================================================================ 2. LA VEILLÉE

def veillee():
    beat = 60 / 63   # une mesure = quatre temps, chacun en trois
    m = Morceau(beat, 4, 12, 22, 4.0, 11, loose=0.010)
    r = m.rng
    # Ré mineur ancien : ré, do, si bémol, la ; puis sol, ré, si bémol, do.
    DM, DO, SIB, LAM, SOL = [50, 57, 62, 65, 69], [48, 55, 60, 64, 67], [46, 53, 58, 62, 65], [45, 52, 57, 60, 64], [43, 50, 55, 58, 62]
    suite = [DM, DM, DM, DO, SIB, LAM, DM, DO, SIB, LAM, SOL, DM, SIB, DO, SOL, DM, SIB, LAM, DM, DO, DM, DM]
    vagues = [[0, 1, 2, 3, 4, 3, 2, 3, 4, 3, 2, 1], [0, 2, 1, 3, 2, 4, 3, 4, 2, 3, 1, 2], [0, 1, 3, 2, 4, 3, 1, 2, 4, 3, 2, 1]]
    for bar, accord in enumerate(suite):
        v = vagues[int(r.integers(3))]
        dense = 0.55 if bar < 2 or bar >= 20 else 0.8 if bar < 6 else 0.9
        for s, i in enumerate(v):
            if s % 3 and r.random() > dense:
                continue
            vel = (0.8 if s == 0 else 0.6 if s % 3 == 0 else 0.42) * (0.8 if bar >= 20 else 1)
            m.pose("lyre", soft(lyre(accord[i], 2.6, 3000 + bar * 20 + s), vel, 1500, 7000), bar, s, 1.0, -0.3 + 0.12 * i)
        m.pose("basse", soft(oud(accord[0], 3.4, 5000 + bar * 2), 0.6, 900, 4000), bar, 0, 1.0, 0.0)
        if 2 <= bar < 21:   # le tambour : un pas lent, et la paume qui frotte
            m.coup("daf", daf, bar, 0, 0.75, 0.05, 74.0, 1.3)
            m.coup("daf", daf, bar, 6, 0.5, 0.05, 74.0, 1.3)
            if bar >= 6:
                if bar % 2:
                    m.coup("daf", daf, bar, 5, 0.3, 0.05, 74.0, 1.3)
                for s in (3, 9):
                    m.coup("bord", ka, bar, s, 0.6, 0.2)
                for s in (8, 11) if bar % 2 else (11,):
                    m.coup("bord", ka, bar, s, 0.3, 0.2)
            if bar >= 4:
                for s in (0, 3, 6, 9):
                    m.coup("graines", shaker, bar, s + (2 if bar % 2 and s == 9 else 0), 0.4, -0.45)
    # La flûte : elle entre à la sixième mesure, et se tait entre ses phrases.
    for bar, phrase in ((6, [(69, 2.5), (72, .5), (69, 1), (67, 3)]), (8, [(65, 1.5), (67, .5), (65, 1), (62, 1), (64, 3)]),
                        (11, [(69, 1), (74, 3), (72, .5), (70, .5), (69, 1), (70, 1)]), (14, [(70, 1), (69, 1), (67, 1), (65, 1), (62, 3.2)]),
                        (17, [(64, 1), (67, 1), (64, 1), (60, 1), (62, 3.6)])):
        m.pose("ney", ney(phrase, beat, 600 + bar), bar, 0, 1.0, 0.22, 0.012)
    # Un bourdon qui ne fait que passer sous la flûte, jamais d'un bout à l'autre.
    for bar, n in ((6, 4), (11, 5), (17, 4)):
        d = n * m.bar
        t = tt(d)
        x = sum(a * np.sin(TAU * midi(k) * (1 + e) * t) for k, a, e in ((50, 1, 0), (50, .8, .0011), (57, .55, -.0008), (62, .25, .0006)))
        m.pose("bourdon", lp(np.tanh(x * 0.8), 700) * swell(d, d * 0.35, d * 0.45, d * 0.2), bar, 0)
    return m.mixe({"lyre": (-24, IR_NUIT, 0.26), "basse": (-28, IR_NUIT, 0.16), "daf": (-25, IR_NUIT, 0.20),
                   "bord": (-34, IR_NUIT, 0.28), "graines": (-39, IR_NUIT, 0.2), "ney": (-24.5, IR_NUIT, 0.34),
                   "bourdon": (-36, IR_NUIT, 0.2)})


# ================================================================ 3. LE LO-FI DU DÉSERT

def bande(x, seed, depth=0.0016):
    """Une vieille bande : la hauteur flotte à peine, et les aigus se sont usés."""
    n = len(x)
    t = np.arange(n) / SR
    d = depth * SR * (1 + 0.7 * np.sin(TAU * 0.55 * t) + 0.18 * np.sin(TAU * 5.3 * t + 1) + 0.5 * (2 * wander(n / SR, seed, 0.4)[:n] - 1))
    i = np.clip(np.arange(n) - d, 0, n - 1)
    return lp(np.stack([np.interp(i, np.arange(n), x[:, c]) for c in (0, 1)], axis=1), 4200, 1)


def lofi():
    m = Morceau(60 / 76, 4, 16, 28, 3.5, 23, swing=0.30, loose=0.007)
    r = m.rng
    # Rém9, Solm9, Sibmaj9, La7b9 : le la7 a la même seconde augmentée que l'oud, les deux mondes se touchent.
    suite = [([53, 57, 60, 64], 38), ([53, 58, 62, 69], 43), ([57, 60, 62, 65], 34), ([55, 58, 61, 64], 33)]
    caisse = []
    for bar in range(28):
        accord, fond = suite[bar % 4]
        plein = 4 <= bar < 26
        creux = 16 <= bar < 18
        for k, note in enumerate(accord):   # plaqué presque ensemble, puis une réponse à contretemps
            m.pose("piano", rhodes(note, 2.6, bar * 8 + k, 0.62 - 0.04 * k), bar, 0, 1.0, -0.25 + 0.13 * k, 0.010)
            if bar % 2 == 0 or r.random() < 0.4:
                m.pose("piano", rhodes(note, 1.3, bar * 8 + k, 0.42), bar, 10 if bar % 4 != 3 else 11, 1.0, -0.25 + 0.13 * k, 0.010)
        if bar % 4 == 3:
            for s, note in ((12, 69), (14, 67)):
                m.pose("piano", rhodes(note, 1.2, bar * 8 + s, 0.4), bar, s, 1.0, 0.25)
        if bar >= 4 and not creux:
            for s, note, d in ((0, fond, 1.1), (7, fond, .35), (10, fond + (7 if bar % 2 else 12), .6)):
                m.pose("basse", basse(note, d, 1), bar, s, 0.95 if s == 0 else 0.7)
        if plein and not creux:
            pas = [0, 7, 10] if bar % 2 else [0, 10]
            for s in pas + ([15] if r.random() < 0.25 else []):
                m.coup("caisse", grosse_caisse, bar, s, 0.95 if s == 0 else 0.7)
                caisse.append(m.quand(bar, s))
            for s in (4, 12):
                m.coup("claire", caisse_claire, bar, s, 0.85)
            if bar % 4 == 3:
                m.coup("claire", ka_, bar, 14, 0.5)
                m.coup("claire", ka_, bar, 15, 0.6)
            elif r.random() < 0.6:
                m.coup("claire", ka_, bar, 9, 0.35)
        if bar >= 2 and bar < 27:
            for s in range(0, 16, 2):
                m.coup("graines", shaker, bar, s, 0.7 if s % 4 == 2 else 0.4, 0.3)
            for s in (3, 11) if r.random() < 0.6 else (7,):
                m.coup("graines", shaker, bar, s, 0.22, 0.3)
        # L'oud, découpé comme un vieux disque : trois bouts, posés de temps en temps.
        bouts = {"a": [(0, 69), (3, 70), (4, 69), (7, 65), (10, 62)], "b": [(2, 67), (4, 65), (6, 64), (8, 65), (11, 62)],
                 "c": [(0, 74), (4, 72), (6, 69), (10, 70), (12, 69)], "d": [(0, 61), (2, 64), (4, 67), (7, 64), (10, 61), (12, 62)]}
        ou = {8: "a", 9: "b", 12: "c", 14: "a", 15: "d", 16: "a", 17: "b", 20: "c", 21: "b", 23: "d", 24: "a"}
        if bar in ou:
            for k, (s, note) in enumerate(bouts[ou[bar]]):
                m.pose("oud", soft(oud(note, 1.1, 9500 + k * 2 + ord(ou[bar]) * 20), 0.8 - 0.08 * (k % 2), 1800, 6000), bar, s, 1.0, 0.3, 0.008)
    for k, note in enumerate([53, 57, 60, 64]):
        m.pose("piano", rhodes(note, 3.4, 900 + k, 0.5), 28, 0, 1.0, -0.25 + 0.13 * k, 0.012)
    m.pistes["piano"] = bande(m.pistes["piano"] * (1 + 0.10 * np.sin(TAU * 3.1 * np.arange(len(m.pistes["piano"])) / SR))[:, None], 41)
    echo = delay(bande(m.pistes["oud"], 42), m.beat * 0.75, 0.32, 4, True, 2600)
    m.pistes["oud"] = echo[: len(m.pistes["oud"])]
    # La caisse pousse un peu tout le reste : le balancement de ce genre de musique vient de là.
    duck = np.ones(n_(m.len) + SR)
    creux_ = 1 - 0.26 * np.exp(-tt(0.5) / 0.11)
    for at in caisse:
        i = n_(at) if at else 0
        duck[i: i + len(creux_)] = np.minimum(duck[i: i + len(creux_)], creux_[: len(duck[i: i + len(creux_)])])
    return m.mixe({"piano": (-24, IR_PIECE, 0.16), "basse": (-26.5, IR_PIECE, 0.0), "caisse": (-23.5, IR_PIECE, 0.05),
                   "claire": (-27, IR_PIECE, 0.14), "graines": (-37, IR_PIECE, 0.08), "oud": (-27, IR_PLACE, 0.22)}, duck)


def ka_(seed):
    return ka(seed + 77)


# ================================================================ la page

MUSIQUES = {"tambours": tambours, "veillee": veillee, "lofi": lofi}

# Ce qui joue dans la cité (game/audio/musique_N.ogg, MUSIC dans game/scripts/sound.gd) : les tambours, choisis par
# Steven le 17 décembre 2026.
CITE = {"musique_1": PREMIER, "musique_2": PROCESSION, "musique_3": FETE, "musique_4": MIDI}
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "audio")


def finir(x):
    """Coupe le silence de la fin, met au volume, arrondit les crêtes."""
    lvl = np.abs(x).max(axis=1)
    last = np.nonzero(lvl > lvl.max() * 0.002)[0][-1]
    x = fade(x[: last + 1], 0.004, 1.2)
    for _ in range(4):
        x = soften(x * 10 ** ((LUFS - loudness(x)) / 20))
    return x


def artisans(dur=96.0):
    """Les artisans d'aujourd'hui, sans le vent : pour entendre si on en garde quelques-uns derrière la musique."""
    bricks = {}
    for name in gen.LE_FOND:
        fn, kind, target = gen.BRICKS[name]
        group, _ = gen.level({name: gen.tidy(fn(), kind)}, kind, target)
        bricks[name] = group[name]
    full = gen.prise(bricks, 0.0, dur, 7)
    wind_, _ = gen.prise(bricks, 0.0, dur, 7, life=False)
    return full - wind_


def dit(nom, x):
    band = np.abs(np.fft.rfft(x.mean(axis=1))) ** 2
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    print(f"{nom:10s} {len(x) / SR:6.1f} s  {loudness(x):6.1f} LUFS, au plus fort {loudness(x, True):6.1f}, "
          f"crête {np.abs(x).max():.2f}, téléphone {band[(fr > 250) & (fr < 8000)].sum() / band.sum() * 100:3.0f} %")
    garde(nom, x)


def main(args):
    if args and args[0] == "jeu":
        for nom, d in CITE.items():
            if args[1:] and nom not in args[1:]:
                continue
            x = finir(danse(d))
            dit(nom, x)
            # ESSAI=1 : seulement les .wav de SON_WAV, rien dans le jeu.
            if not os.environ.get("ESSAI"):
                encode(x, os.path.join(GAME, nom + ".ogg"), "ogg")
        return
    for nom in [a for a in (args or MUSIQUES) if a in MUSIQUES]:
        x = finir(MUSIQUES[nom]())
        dit(nom, x)
        encode(x, os.path.join(PAGE, nom + ".mp3"), "mp3")
    if args and args != ["artisans"]:
        return
    x = artisans()
    print(f"artisans   {len(x) / SR:6.1f} s  {loudness(x):6.1f} LUFS")
    encode(soften(fade(x, 0.5, 1.5)), os.path.join(PAGE, "artisans.mp3"), "mp3")


if __name__ == "__main__":
    main(sys.argv[1:])
