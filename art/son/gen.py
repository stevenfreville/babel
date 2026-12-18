"""Fabrique les sons des trois directions de la page d'écoute, dans page/audio/.

    python art/son/gen.py            tout
    python art/son/gen.py lyre       une direction
    python art/son/gen.py frappe     un moment
    python art/son/gen.py jeu        les sons du jeu, en argile : game/audio/*.ogg et la page art/son/argile

Trois langues : « matiere » (argile et bois, on entend le chantier), « lyre » (lyre et bronze, chaque geste est une
note), « neon » (synthétique, le son de l'appli). Les mêmes neuf moments dans chacune.
"""

import os
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from scipy.io import wavfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from synth import *  # noqa: E402,F403

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "page", "audio")

# Les lieux : une cour, une vallée, une salle de temple, un espace immense, et la salle sans murs du néon.
IR_COUR = make_ir(0.6, 11, 0.006, 5000, 0.5)
IR_VALLEE = make_ir(1.8, 12, 0.03, 4200, 0.4)
IR_SALLE = make_ir(2.6, 13, 0.015, 6500, 0.5)
IR_VASTE = make_ir(4.2, 14, 0.025, 5200, 0.45)
IR_NEON = make_ir(2.8, 15, 0.02, 9000, 0.6)

# Le moment, sa nature, et son volume visé (LUFS). Un geste discret reste discret, la frappe est le son le plus fort.
MOMENTS = [
    ("pose", "shot", -19), ("blocage", "shot", -17), ("anneau", "shot", -23), ("brique", "shot", -16),
    ("palier", "shot", -14), ("frappe", "shot", -11),
    ("cite", "loop", -22), ("menace", "loop", -17), ("theme", "music", -16),
]
PRE = 0.3  # ce qu'on colle avant et après une boucle, pour que le mp3 boucle sans couture


# ================================================================ 1. MATIÈRE : argile et bois

def wood_knock(f0, seed, damp=1.0):
    y = modal(0.3, [(f0, 0.050 * damp, 1.0), (f0 * 2.76, 0.030 * damp, 0.5), (f0 * 5.4, 0.018 * damp, 0.28),
                    (f0 * 8.9, 0.010 * damp, 0.12)], seed)
    return y + click(0.3, seed + 1, 1200, 5000, 0.002) * 0.5


def stone_tink(seed, f=2300.0):
    rng = np.random.default_rng(seed)
    parts = [(f * r * rng.uniform(0.97, 1.03), tau, a)
             for r, tau, a in ((1, 0.030, 1.0), (1.63, 0.022, 0.6), (2.31, 0.015, 0.45), (3.4, 0.009, 0.25))]
    parts.append((620 * rng.uniform(0.9, 1.1), 0.02, 0.5))
    return modal(0.2, parts, seed) + click(0.2, seed + 1, 2500, 9000, 0.0015) * 0.6


def brick_clack(seed):
    rng = np.random.default_rng(seed)
    parts = [(f * rng.uniform(0.94, 1.06), tau, a) for f, tau, a in
             ((760, 0.022, 1.0), (1180, 0.018, 0.8), (1720, 0.013, 0.6), (2550, 0.009, 0.4), (3600, 0.006, 0.25))]
    parts.append((190, 0.035, 0.9))
    return lp(modal(0.3, parts, seed) + click(0.3, seed + 1, 500, 4500, 0.006) * 0.9, 5000)


def clay_tick(seed, f=1750.0):
    return modal(0.3, [(f, 0.06, 1.0), (f * 1.68, 0.035, 0.5), (f * 2.47, 0.018, 0.3)], seed) \
        + click(0.3, seed + 1, 3000, 9000, 0.001) * 0.3


def sand(dur, seed, f=5000.0, grain=60.0):
    x = bp(hp(white(dur, seed), 2200), f, 0.7)
    return x * (0.35 + 0.65 * wander(dur, seed + 1, grain) ** 2)


def dum(seed, f=92.0):
    """Le coup grave du tambour sur cadre."""
    dur = 0.9
    body = np.tanh(sine(curve((f * 1.45, f, 0.07), (f, f, dur), dur=dur)) * 1.6) * perc(dur, 0.2, 0.002) * 0.6
    over = modal(dur, [(f * 1.59, 0.12, 0.6), (f * 2.14, 0.1, 0.55), (f * 2.65, 0.08, 0.45), (f * 3.16, 0.06, 0.4),
                       (f * 4.2, 0.045, 0.3), (f * 5.5, 0.035, 0.2)], seed)
    slap = bp(white(dur, seed + 1), 1100, 0.9) * perc(dur, 0.014) * 0.8
    return body + over + slap


def tek(seed):
    """Le coup sec, au bord."""
    return modal(0.3, [(430, 0.045, 1.0), (810, 0.035, 0.7), (1370, 0.025, 0.5), (2250, 0.015, 0.3)], seed) \
        + click(0.3, seed + 1, 2000, 8000, 0.004) * 0.8


def sistrum(dur, seed, rate=9.0):
    """Le sistre : de petites rondelles de métal secouées."""
    rng = np.random.default_rng(seed)
    y = np.zeros(n_(dur))
    t = 0.02
    while t < dur - 0.16:
        for _ in range(int(rng.integers(2, 5))):
            f = rng.uniform(4200, 9500)
            j = modal(0.14, [(f, rng.uniform(0.02, 0.05), 1.0), (f * 1.47, 0.02, 0.6), (f * 2.09, 0.012, 0.4)],
                      int(rng.integers(1_000_000)))
            i = n_(t + rng.uniform(0, 0.02))
            y[i: i + len(j)] += j[: len(y) - i] * rng.uniform(0.4, 1.0)
        t += rng.uniform(0.85, 1.15) / rate
    return y


def saw_stroke(dur, seed, f):
    t = tt(dur)
    x = bp(white(dur, seed), f, 1.6) + 0.4 * bp(white(dur, seed + 1), f * 2.2, 1.2)
    return x * (0.45 + 0.55 * (0.5 + 0.5 * np.sin(TAU * 82 * t))) * swell(dur, dur * 0.25, dur * 0.45, dur * 0.3)


def thunder(dur, seed):
    x = lp(colored(dur, seed, -6), 420) * 0.45 + bp(colored(dur, seed + 1, -3), 450, 0.8) * 1.1
    env = perc(dur, dur * 0.3, 0.04) * (0.35 + 0.65 * wander(dur, seed + 2, 6.0))
    return np.tanh(x * env * 3)


def wind2(dur, seed, bands, gust, floor, roof=3500.0):
    a, b = wind(dur, seed, bands, gust, floor, roof), wind(dur, seed + 5000, bands, gust, floor, roof)
    y = np.stack([a + 0.45 * b, b + 0.45 * a], axis=1)
    return y / np.abs(y).max()


def oud(m, dur, seed, vel=1.0):
    """Deux cordes à l'unisson, un rien désaccordées, et la caisse qui répond."""
    f = midi(m)
    a = pluck(f * 2 ** (-2.5 / 1200), dur, seed, 0.38, 1.6, 0.13, 0.75)
    b = pluck(f * 2 ** (2.5 / 1200), dur, seed + 1, 0.38, 1.6, 0.13, 0.75)
    y = a + np.roll(b, n_(0.004)) * 0.9
    return (y + bp(y, 210, 2.5) * 0.35 + bp(y, 520, 3) * 0.2) * vel


def m_pose():
    b = buf(0.75)
    put(b, wood_knock(330, 1, 0.7), 0.00, 0.75, -0.1)
    put(b, wood_knock(348, 2, 0.6), 0.17, 1.0, 0.05)
    put(b, lp(sand(0.3, 3), 7000) * perc(0.3, 0.07, 0.01), 0.18, 0.35, 0.1)
    return reverb(b, IR_COUR, 0.12)


def m_blocage():
    b = buf(1.3)
    put(b, wood_knock(640, 4), 0.00, 0.7, -0.15)
    put(b, wood_knock(640, 5), 0.16, 0.85, -0.15)
    put(b, dum(6, 98), 0.36, 1.0)
    return reverb(b, IR_COUR, 0.15)


def m_anneau():
    b = buf(0.3)
    put(b, clay_tick(8), 0.0, 1.0)
    return reverb(b, IR_COUR, 0.1)


def m_brique():
    b = buf(0.6)
    put(b, sand(0.11, 9, 2600, 120) * swell(0.11, 0.03, 0.06), 0.0, 0.3, -0.05)
    put(b, brick_clack(10), 0.10, 1.0)
    put(b, sand(0.25, 11, 4500) * perc(0.25, 0.05, 0.01), 0.12, 0.15)
    return reverb(b, IR_COUR, 0.12)


def m_palier():
    b = buf(3.2)
    for at, s, g, p in ((0.0, dum(20), 1.0, 0), (0.26, tek(21), 0.6, 0.2), (0.39, tek(22), 0.7, -0.2),
                        (0.52, dum(23, 104), 1.0, 0), (0.78, tek(24), 0.55, 0.2), (0.91, tek(25), 0.65, -0.2),
                        (1.04, dum(26), 1.0, 0)):
        put(b, s, at, g, p)
    put(b, sistrum(1.5, 27) * swell(1.5, 0.1, 0.9, 0.3), 0.5, 0.22, 0.25)
    call = curve((207, 220, 0.08), (220, 220, 0.42), (220, 329.6, 0.07), (329.6, 329.6, 1.35))
    put(b, horn(call, 28), 0.5, 0.5, -0.1)
    return reverb(b, IR_VALLEE, 0.22)


def m_frappe():
    b = buf(3.8)
    rng = np.random.default_rng(32)
    put(b, np.tanh(sine(glide(170, 55, 0.5, 0.5)) * 3) * perc(0.5, 0.14, 0.002), 0.0, 0.55)
    put(b, lp(hp(white(0.6, 30), 300), 4200) * perc(0.6, 0.07, 0.001), 0.0, 1.2)
    for i, (f, at, p) in enumerate(((620, 0.0, 0.0), (900, 0.07, -0.3), (1300, 0.13, 0.3), (480, 0.2, 0.1))):
        put(b, bp(white(0.6, 310 + i), f, 1.2) * perc(0.6, 0.11, 0.001), at, 0.8, p)  # la roche qui se déchire
    for i in range(46):  # les gravats qui retombent
        at = 0.15 + rng.exponential(0.7)
        if at > 3.0:
            continue
        s = brick_clack(400 + i) if rng.random() < 0.5 else stone_tink(400 + i, rng.uniform(1500, 3200))
        put(b, s, at, 0.8 * np.exp(-at / 0.9) * rng.uniform(0.4, 1), rng.uniform(-0.8, 0.8))
    put(b, sand(3.0, 33, 3800) * swell(3.0, 0.25, 2.5), 0.1, 0.3)
    roll = np.tanh(lp(colored(2.5, 34, -6), 260) * perc(2.5, 0.8, 0.05) * 3)
    put(b, roll * 0.5 + bp(roll, 380, 1.2), 0.05, 0.3)
    return reverb(b, IR_VALLEE, 0.3)


def m_cite():
    L = 16.0
    air = loopify(wind2(L + 2, 40, [(260, .5), (480, 1), (850, .8), (1500, .45), (2700, .2)], 0.2, 0.3), 2.0)
    ev = buf(L)
    rng = np.random.default_rng(41)
    for i in range(5):  # le tailleur de pierre
        put(ev, stone_tink(50 + i, 2250 * rng.uniform(.97, 1.03)), 1.0 + i * 0.46 + rng.uniform(-.015, .015),
            rng.uniform(.55, .8), -0.55, True)
    for i in range(4):  # le charpentier
        put(ev, wood_knock(480 * rng.uniform(.98, 1.02), 60 + i), 6.2 + i * 0.55 + rng.uniform(-.02, .02),
            rng.uniform(.6, .85), 0.5, True)
    for i in range(5):  # la scie
        put(ev, saw_stroke(0.36, 70 + i, 1500), 10.0 + i * 0.68, 0.32, -0.15, True)
        put(ev, saw_stroke(0.28, 80 + i, 2100), 10.37 + i * 0.68, 0.2, -0.15, True)
    put(ev, clay_tick(90, 1500), 5.2, 0.4, 0.7, True)
    put(ev, clay_tick(91, 1900), 14.6, 0.3, 0.6, True)
    for i in range(3):
        put(ev, stone_tink(95 + i, 2600), 13.0 + i * 0.5, 0.3, 0.25, True)
    ev = reverb(ev, IR_VALLEE, 0.35, wrap=True)
    return air * 0.4 + lp(ev, 6000) * 0.45


def m_menace():
    L = 16.0
    D = L + 2
    air = wind2(D, 100, [(180, .9), (330, 1), (600, 1), (1100, .75), (2000, .5), (3600, .3)], 0.45, 0.12, 6000.0)
    whistle = svf_bp(white(D, 101), 780 + 300 * (2 * wander(D, 102, 0.35) - 1), 28) * wander(D, 103, 0.4) ** 2
    whistle /= np.abs(whistle).max()
    rumble = np.tanh(lp(colored(D, 104, -6), 170) * 3) * wander(D, 105, 0.5, 0.45, 1.0)
    rumble = rumble + bp(rumble, 240, 1.5) * 0.8
    lash = sand(D, 106, 4200, 40) * wander(D, 107, 0.6) ** 3
    bed = air * 0.8 + stereo(whistle, -0.2) * 0.3 + stereo(rumble) * 0.16 + stereo(lash, 0.3) * 0.35
    bed = loopify(bed, 2.0)
    ev = buf(L)
    put(ev, thunder(3.8, 110), 5.0, 0.8, -0.4, True)
    put(ev, thunder(3.2, 111), 11.8, 0.6, 0.5, True)
    return bed + reverb(ev, IR_VASTE, 0.5, wrap=True) * 0.6


def m_theme():
    """Les musiciens du chantier : un oud et un tambour, mode hijaz, 84 à la noire."""
    beat = 60 / 84
    bar = 4 * beat
    b = buf(8 * bar + 4.0)
    rng = np.random.default_rng(200)
    for k in range(2, 8):
        for i, c in enumerate("DT.TD.T."):
            at = k * bar + i * beat / 2 + rng.uniform(-.006, .006)
            if c == "D":
                put(b, dum(300 + k * 8 + i, 92), at, 0.5 if i == 0 else 0.42, -0.1)
            elif c == "T":
                put(b, tek(300 + k * 8 + i), at, 0.2 * rng.uniform(.8, 1), 0.15)
    mel = [
        [(62, 1), (None, 1), (69, .5), (70, .5), (69, 1)],
        [(67, .5), (66, .5), (63, .5), (66, .5), (62, 2)],
        [(62, .5), (66, .5), (67, .5), (69, .5), (70, 1), (69, 1)],
        [(72, .5), (70, .5), (69, .5), (67, .5), (69, 2)],
        [(74, 1), (72, .5), (70, .5), (69, 1), (67, 1)],
        [(66, .5), (67, .5), (69, 1), (67, .5), (66, .5), (63, 1)],
        [(62, .5), (63, .5), (66, .5), (67, .5), (66, .5), (63, .5), (62, 1)],
        [(62, 4)],
    ]
    seed = 500
    for k, notes in enumerate(mel):
        put(b, oud(38, 3.0, 480 + k * 2), k * bar, 0.45, -0.05)
        put(b, oud(50, 2.5, 481 + k * 2), k * bar + 0.012, 0.3, -0.05)
        at = k * bar
        for m, d in notes:
            if m is not None:
                seed += 2
                put(b, oud(m, min(d * beat + 0.7, 2.6), seed), at + rng.uniform(-.008, .008), rng.uniform(.8, 1), 0.12)
            at += d * beat
    put(b, dum(399, 92), 8 * bar, 0.5, -0.1)
    return reverb(b, IR_VALLEE, 0.18)


# ================================================================ 2. LYRE : lyre et bronze, tout en ré

def lyre(m, dur, seed, bright=0.75):
    y = pluck(midi(m), dur, seed, bright, 3.0, 0.25, 0.5)
    return y + bp(y, 300, 3) * 0.15


def ting(f, dur=1.2, seed=0):
    return bell(f, dur, [1, 2.76, 5.40, 8.93], [0.55, 0.28, 0.12, 0.05], [1, 0.45, 0.22, 0.1], seed)


def bowl(f, dur, seed=0):
    return bell(f, dur, [1, 2.71, 5.15, 8.4], [3.0, 1.8, 0.9, 0.4], [1, 0.5, 0.25, 0.1], seed, beat=1.2, attack=0.004)


def toll(f, dur, seed=0):
    """La grosse cloche, avec sa tierce mineure."""
    return bell(f, dur, [0.5, 1, 1.2, 1.5, 2, 2.67, 3.0, 4.0], [4, 3, 2.2, 1.6, 1.2, 0.8, 0.6, 0.4],
                [0.6, 1, 0.7, 0.4, 0.6, 0.3, 0.25, 0.15], seed, beat=0.7, attack=0.003)


def gong(seed, dur=5.0):
    rng = np.random.default_rng(seed)
    t = tt(dur)
    y = np.zeros(len(t))
    for _ in range(46):
        f = 85 * 2 ** rng.uniform(0, 5.2)
        tau = 2.6 * (150 / max(f, 150)) ** 0.55 * rng.uniform(0.6, 1.3)
        bloom = 1 - np.exp(-t / (0.02 + 0.5 * np.clip((f - 200) / 2500, 0, 1)))
        y += rng.uniform(0.3, 1.0) * (220 / max(f, 220)) ** 0.5 * bloom * np.exp(-t / tau) * np.sin(TAU * f * t + rng.uniform(0, TAU))
    return y / np.abs(y).max()


def drone(L, notes, seed, harmonics=6, roll=1.5):
    """Un bourdon qui respire, et qui boucle exactement sur L secondes."""
    rng = np.random.default_rng(seed)
    t = tt(L)
    y = np.zeros((len(t), 2))
    for m, amp in notes:
        for k in range(1, harmonics + 1):
            for side in (0, 1):
                f = round(midi(m) * k * (1 + rng.uniform(-0.0012, 0.0012)) * L) / L
                lfo = 0.5 + 0.5 * np.sin(TAU * rng.integers(1, 5) / L * t + rng.uniform(0, TAU))
                y[:, side] += amp / k ** roll * (0.35 + 0.65 * lfo) * np.sin(TAU * f * t + rng.uniform(0, TAU))
    return y / np.abs(y).max()


def shepard(L, center=420.0, width=1.2, octaves=8, base=20.0):
    """Une montée sans fin : chaque voix grimpe d'une octave par tour, et la suivante prend le relais."""
    t = tt(L)
    y = np.zeros(len(t))
    phi = 0.0
    for k in range(octaves):
        span = base * 2 ** k * L / np.log(2)
        f = base * 2 ** (k + t / L)
        y += np.exp(-0.5 * (np.log2(f / center) / width) ** 2) * np.sin(TAU * span * (2 ** (t / L) - 1) + phi)
        phi = (phi + TAU * span) % TAU
    return y / np.abs(y).max()


def l_pose():
    b = buf(1.6)
    put(b, lyre(62, 1.6, 1), 0.0, 1.0)
    put(b, lyre(74, 1.2, 2, 0.85), 0.004, 0.22, 0.2)
    return reverb(b, IR_SALLE, 0.22)


def l_blocage():
    b = buf(2.6)
    put(b, bowl(midi(62), 2.6, 3), 0.0, 0.28)
    put(b, lyre(62, 2.0, 4), 0.0, 0.9, -0.1)
    put(b, lyre(69, 2.0, 5, 0.8), 0.15, 1.0, 0.1)
    return reverb(b, IR_SALLE, 0.25)


def l_anneau():
    b = buf(0.8)
    put(b, ting(midi(81), 0.8, 6), 0.0, 1.0)
    return reverb(b, IR_COUR, 0.2)


def l_brique():
    b = buf(1.9)
    for i, m in enumerate((50, 57, 62)):
        put(b, pluck(midi(m), 1.8, 10 + i, 0.7, 2.4, 0.2, 0.85), i * 0.018, 0.9, -0.15 + 0.15 * i)
    put(b, ting(midi(74), 1.4, 13), 0.04, 0.3, 0.2)
    return reverb(b, IR_SALLE, 0.2)


def l_palier():
    b = buf(3.8)
    for i, m in enumerate((62, 66, 69, 74, 78, 81)):
        put(b, lyre(m, 3.0, 20 + i, 0.8), i * 0.1, 0.7 + 0.05 * i, -0.4 + 0.16 * i)
    for m, g, p in ((74, 0.3, -0.3), (81, 0.3, 0.3), (86, 0.25, 0.0)):
        put(b, ting(midi(m), 2.6, 30 + m), 0.62, g, p)
    put(b, bowl(midi(62), 3.1, 33), 0.62, 0.3)
    return reverb(b, IR_VASTE, 0.32)


def l_frappe():
    b = buf(4.6)
    put(b, gong(40, 4.6), 0.0, 1.0)
    put(b, sine(glide(110, 55, 0.4, 0.6)) * perc(0.4, 0.12, 0.002), 0.0, 0.6)
    for i, m in enumerate((38, 39, 44)):
        put(b, np.tanh(pluck(midi(m), 4.0, 41 + i, 0.25, 3.0, 0.1, 0.9) * 2.5), 0.01 * i, 0.4, -0.4 + 0.4 * i)
    return reverb(b, IR_VASTE, 0.3)


def l_cite():
    L = 16.0
    rng = np.random.default_rng(50)
    base = drone(L, [(38, .22), (45, .22), (50, .5), (57, .5), (62, .5), (66, .32), (69, .22)], 51, 6, 1.3)
    ev = buf(L)
    scale = [62, 64, 66, 69, 71, 74, 76, 78, 81]
    for i in range(9):
        at = i * L / 9 + rng.uniform(0, 1.2)
        m = int(rng.choice(scale))
        if i % 2:
            put(ev, ting(midi(m + 12), 1.6, 60 + i), at, rng.uniform(.18, .3), rng.uniform(-.7, .7), True)
        else:
            put(ev, lyre(m, 3.0, 60 + i, 0.8), at, rng.uniform(.4, .6), rng.uniform(-.6, .6), True)
    air = loopify(wind2(L + 2, 52, [(600, .6), (1200, .5), (2400, .25)], 0.2, 0.4), 2.0)
    return base * 0.4 + reverb(ev, IR_VASTE, 0.4, wrap=True) * 0.6 + air * 0.035


def l_menace():
    L = 16.0
    t = tt(L)
    base = drone(L, [(38, .35), (50, .7), (51, .55), (56, .45), (62, .45), (63, .3), (68, .22)], 70, 8, 1.1)
    base = base * (0.7 + 0.3 * np.sin(TAU * 8 / L * t))[:, None]
    ev = buf(L)
    for i in range(8):  # un cœur qui bat
        put(ev, dum(71 + i, 80), i * 2.0, 0.9, 0.0, True)
        put(ev, dum(81 + i, 76), i * 2.0 + 0.32, 0.55, 0.0, True)
    put(ev, toll(midi(50), 6.0, 90), 4.0, 0.55, -0.3, True)
    put(ev, toll(midi(62), 6.0, 91), 12.0, 0.4, 0.3, True)
    rise = shepard(L, 520.0)
    return base * 0.5 + reverb(ev, IR_VASTE, 0.3, wrap=True) * 0.5 + stereo(rise) * 0.3


def l_theme():
    """Une lyre en arpèges, des cloches qui doublent le chant, un bourdon : ré majeur, six croches par mesure."""
    E = 0.36
    bar = 6 * E
    bars = [
        ([50, 57, 62, 66, 69, 66], [(0, 78)]),
        ([47, 54, 59, 62, 66, 62], [(0, 76), (3, 74)]),
        ([43, 50, 55, 59, 62, 59], [(0, 71), (3, 74)]),
        ([45, 52, 57, 62, 64, 62], [(0, 76)]),
        ([50, 57, 62, 66, 69, 66], [(0, 81)]),
        ([47, 54, 59, 62, 66, 62], [(0, 78), (3, 76)]),
        ([43, 50, 55, 59, 62, 59], [(0, 74), (3, 71)]),
        ([45, 52, 57, 61, 64, 61], [(0, 73), (3, 76)]),
        ([50, 57, 62, 66, 69, 74], [(0, 74)]),
    ]
    total = 9 * bar + 5.0
    b = buf(total)
    rng = np.random.default_rng(400)
    for k, (arp, mel) in enumerate(bars):
        dyn = 0.6 + 0.4 * min(1.0, k / 5)
        for i, m in enumerate(arp):
            vel = (1.0 if i in (0, 3) else 0.7) * dyn
            put(b, lyre(m, 2.6, 410 + k * 10 + i), k * bar + i * E + rng.uniform(-.006, .006), 0.5 * vel, -0.3 + 0.12 * i)
        for i, m in mel:
            put(b, lyre(m, 3.0, 600 + k * 10 + i, 0.85), k * bar + i * E, 0.8 * dyn, 0.2)
            if k >= 4:
                put(b, ting(midi(m + 12), 1.6, 700 + k * 10 + i), k * bar + i * E, 0.14, 0.35)
        if k in (0, 4, 8):
            put(b, bowl(midi(50), 5.0, 800 + k), k * bar, 0.3)
    out = reverb(b, IR_SALLE, 0.3)
    pad = drone(total, [(38, .5), (45, .4), (50, .45), (57, .3)], 420, 5) * swell(total, 4.0, 5.0, total - 9.0)[:, None]
    out[: len(pad)] += pad * 0.1
    return out


# ================================================================ 3. NÉON : synthétique, le son de l'appli

def splk(m, dur, seed, cut=3200.0):
    f = midi(m)
    return lp(saw(f, dur, seed, 2, 7), cut, 2) * perc(dur, 0.12, 0.003) + sine(f * 2, dur) * perc(dur, 0.05, 0.002) * 0.15


def pad_chord(notes, dur, seed, voices=5, det=14.0):
    y = np.zeros(n_(dur))
    for i, m in enumerate(notes):
        y += saw(midi(m), dur, seed + i, voices, det)
    return y / len(notes)


def kick(seed, f=48.0):
    dur = 0.4
    return np.tanh(sine(curve((190, f, 0.09), (f, f, dur), dur=dur)) * 2.5) * perc(dur, 0.12, 0.001) \
        + click(dur, seed, 1500, 6000, 0.002) * 0.45


def loop_pad(L, notes, seed, cuts):
    """Nappe de dents de scie qui boucle exactement sur L. cuts : (sombre, claire), elle passe de l'une à l'autre."""
    t = tt(L)

    def side(sd):
        rng = np.random.default_rng(sd)
        y = np.zeros(len(t))
        for m, a in notes:
            for v in range(5):
                f = round(midi(m) * 2 ** ((v - 2) * 5 / 1200) * L) / L
                breath = 0.75 + 0.25 * np.sin(TAU * rng.integers(1, 4) / L * t + rng.uniform(0, TAU))
                y += a * (2 * ((f * t + rng.uniform(0, 1)) % 1) - 1) * breath
        yy = np.concatenate([y, y])
        lo, hi = lp(yy, cuts[0], 4)[len(y):], lp(yy, cuts[1], 4)[len(y):]
        k = 0.5 - 0.5 * np.cos(TAU * t / L)
        return lo * (1 - k) + hi * k

    y = np.stack([side(seed), side(seed + 1)], axis=1)
    return y / np.abs(y).max()


def n_pose():
    dur = 0.32
    f = curve((990, 660, 0.09), (660, 660, dur), dur=dur)
    y = sine(f) * perc(dur, 0.07, 0.002) + 0.3 * sine(f * 2) * perc(dur, 0.04, 0.002)
    return reverb(delay(y, 0.11, 0.25, 2), IR_COUR, 0.15)


def n_blocage():
    dur = 1.0
    y = pad_chord((57, 62, 69, 76), dur, 1, 5, 14)
    y = sweep_lp(y, curve((300, 4200, 0.55), (4200, 2500, dur), dur=dur)) * swell(dur, 0.5, 0.35, 0.08)
    b = buf(1.2)
    put(b, y, 0.0, 0.8)
    put(b, sine(1320.0, 0.25) * perc(0.25, 0.05, 0.002), 0.55, 0.35, 0.15)
    put(b, np.tanh(sine(glide(260, 110, 0.3, 0.5)) * 2.5) * perc(0.3, 0.09, 0.002), 0.55, 0.4)
    return reverb(b, IR_NEON, 0.18)


def n_anneau():
    dur = 0.16
    y = sine(2093.0, dur) * perc(dur, 0.03, 0.001) + 0.5 * sine(3136.0, dur) * perc(dur, 0.02, 0.001)
    return reverb(stereo(y), IR_COUR, 0.15)


def n_brique():
    b = buf(0.7)
    t = tt(0.18)
    put(b, bp(white(0.18, 2), 3000, 1.0) * (t / 0.18) ** 3, 0.0, 0.25)
    put(b, np.tanh(sine(glide(330, 130, 0.3, 0.5)) * 3) * perc(0.3, 0.08, 0.001), 0.18, 0.7)
    put(b, sine(660.0, 0.15) * perc(0.15, 0.03, 0.001), 0.18, 0.6)
    put(b, click(0.1, 3, 2000, 9000, 0.002), 0.18, 0.7)
    put(b, sine(1760.0, 0.2) * perc(0.2, 0.05, 0.001), 0.18, 0.35, 0.1)
    return reverb(b, IR_COUR, 0.18)


def n_palier():
    b = buf(3.4)
    arp = buf(1.2)
    for i, m in enumerate((62, 66, 69, 73, 76, 81)):
        put(arp, splk(m, 0.5, 10 + i, 4200), i * 0.085, 0.8, -0.5 + 0.2 * i)
    put(b, delay(arp, 0.17, 0.45, 5), 0.0, 0.8)
    dur = 3.0
    bloom = pad_chord((50, 57, 66, 76), dur, 20, 7, 16)
    bloom = sweep_lp(bloom, curve((400, 5000, 1.0), (5000, 700, dur), dur=dur)) * swell(dur, 0.6, 2.2, 0.1)
    bloom2 = pad_chord((50, 57, 66, 76), dur, 30, 7, 16)
    bloom2 = sweep_lp(bloom2, curve((400, 5000, 1.0), (5000, 700, dur), dur=dur)) * swell(dur, 0.6, 2.2, 0.1)
    put(b, np.stack([bloom, bloom2], axis=1), 0.3, 0.45)
    return reverb(b, IR_NEON, 0.25)


def n_frappe():
    dur = 3.6
    stack = saw(36.71, dur, 1, 5, 18) * 0.4 + saw(73.42, dur, 2, 7, 22) + saw(110.0, dur, 3, 5, 16) * 0.7 \
        + saw(77.78, dur, 4, 5, 14) * 0.5 + saw(146.83, dur, 6, 7, 20) * 0.7 + saw(220.0, dur, 7, 5, 16) * 0.4
    env = fit(np.concatenate([np.linspace(0, 1, n_(0.02)), np.ones(n_(1.0)), swell(2.6, 0.001, 2.5)]), n_(dur))
    y = np.tanh(sweep_lp(stack, curve((300, 4200, 0.25), (4200, 800, dur), dur=dur)) * env * 3.5)
    b = buf(dur)
    put(b, y * 0.45 + hp(y, 280) * 1.1, 0.0, 0.8)  # le grave pour un casque, le médium pour un téléphone
    put(b, np.tanh(sine(glide(160, 50, 0.9, 0.5)) * 3) * perc(0.9, 0.25, 0.002), 0.0, 0.3)
    put(b, hp(white(0.5, 5), 800) * perc(0.5, 0.12, 0.001), 0.0, 0.7)
    return reverb(b, IR_VASTE, 0.3)


def n_cite():
    L = 16.0
    pad = loop_pad(L, ((50, .6), (57, .8), (62, .8), (64, .8), (66, .7), (69, .6)), 800, (800, 2400))
    ev = buf(L)
    for at, m in ((1.5, 81), (5.0, 76), (8.5, 78), (11.0, 86), (13.5, 73)):
        put(ev, delay(sine(midi(m), 1.6) * perc(1.6, 0.45, 0.004), 0.375, 0.5, 5), at, 0.5, 0, True)
    air = loopify(stereo(hp(colored(L + 2, 810, -3), 1500)), 2.0)
    return reverb(pad * 0.5 + ev * 0.22, IR_NEON, 0.3, wrap=True) + air * 0.02


def n_menace():
    beat, bar, L = 0.625, 2.5, 15.0
    t = tt(L)
    b = buf(L)
    for k in range(6):  # la basse s'ouvre mesure après mesure, puis retombe
        cut = 600 * (2800 / 600) ** (k / 5)
        for i in range(8):
            f = midi(39 if k in (2, 5) and i >= 6 else 38)
            y = saw(f, 0.3, 900 + k * 8 + i, 2, 8) * 0.6 + saw(f * 2, 0.3, 990 + k * 8 + i, 2, 8) + 0.3 * np.tanh(sine(f, 0.3) * 4)
            y = np.tanh(lp(y, cut, 4) * 2.0) * perc(0.3, 0.12 + 0.01 * k, 0.004)
            y = y * 0.5 + hp(y, 250) * 0.9
            put(b, y, k * bar + i * beat / 2, 0.5 if i % 2 == 0 else 0.4, 0, True)
        put(b, kick(950 + k, 62), k * bar, 0.5, 0, True)
        put(b, kick(960 + k, 62), k * bar + 2 * beat, 0.4, 0, True)
    pad = loop_pad(L, ((50, .8), (53, .8), (57, .8), (62, .7), (63, .4), (65, .5)), 970, (900, 2200))
    pad = pad * (1 - 0.7 * np.exp(-(t % beat) / 0.16))[:, None]
    f = 660 * 2 ** (0.25 * np.sin(TAU * t / 7.5))
    cycles = f.sum() / SR
    siren = sine(f * round(cycles) / cycles) * (0.5 - 0.5 * np.cos(TAU * t / 7.5))
    put(b, delay(siren, 0.47, 0.4, 3)[: len(b)], 0.0, 0.13)
    riser = hp(white(2.5, 980), 1500) * np.linspace(0, 1, n_(2.5)) ** 2
    put(b, riser, L - 2.5, 0.2)
    return reverb(b + pad * 0.5, IR_NEON, 0.18, wrap=True)


def n_theme():
    """Ré mineur, 92 à la noire : une nappe, un arpège qui rebondit, puis la basse, le pied et un chant."""
    beat = 60 / 92
    bar = 4 * beat
    six = beat / 4
    chords = [[50, 57, 60, 64, 65], [46, 53, 57, 62, 65], [53, 57, 60, 64, 69], [48, 55, 60, 62, 64]]
    roots = [38, 34, 41, 36]
    total = 8 * bar + 4.5
    n = n_(total)
    t = np.arange(n) / SR
    cut = fit(curve((500, 1300, 4 * bar), (1300, 2800, 4 * bar), (2800, 900, 4.5)), n)
    pump = np.where((t >= 4 * bar) & (t < 8 * bar), 1 - 0.55 * np.exp(-(t % beat) / 0.14), 1.0)
    sides = []
    for sd in (0, 1):
        pad = np.zeros(n)
        for k in range(9):
            dur = 4.2 if k == 8 else bar + 0.9
            rel = 3.2 if k == 8 else 0.8
            y = pad_chord(chords[k % 4], dur, 500 + k * 10 + sd * 100) * swell(dur, 0.45, rel, dur - 0.45 - rel)
            i = n_(k * bar) - 1
            pad[i: i + len(y)] += y[: n - i]
        sides.append(sweep_lp(pad, cut) * pump)
    b = buf(total)
    put(b, np.stack(sides, axis=1), 0.0, 0.55)
    arp = buf(8 * bar + 0.5)
    for k in range(8):
        for i in range(16):
            m = chords[k % 4][[0, 2, 3, 4, 3, 2, 1, 2][i % 8]] + 12
            g = (0.45 if k < 4 else 0.7) * (1.0 if i % 4 == 0 else 0.7)
            put(arp, splk(m, 0.4, 600 + k * 16 + i, 1800 + 300 * k), k * bar + i * six, g, 0.25 * (-1) ** i)
    put(b, delay(arp, beat * 0.75, 0.35, 4)[: len(b)], 0.0, 0.5)
    for k in range(2, 8):
        f = midi(roots[k % 4])
        for i in range(8):
            y = saw(f, 0.3, 700 + i) * 0.6 + sine(f, 0.3) + sine(f * 2, 0.3) * 0.4
            put(b, np.tanh(lp(y, 520, 2) * 1.5) * perc(0.3, 0.16, 0.004), k * bar + i * beat / 2, 0.4)
    for k in range(4, 8):
        for i in range(4):
            put(b, kick(750 + k * 4 + i), k * bar + i * beat, 0.6)
            put(b, hp(white(0.12, 760 + k * 4 + i), 7000) * perc(0.12, 0.025, 0.001), k * bar + (i + 0.5) * beat, 0.1, 0.3)
    lead = buf(4 * bar + 1.0)
    for at, m, d in ((0, 69, 3), (3, 72, 1), (4, 74, 2.5), (6.5, 72, 1.5), (8, 69, 2), (10, 65, 1), (11, 67, 1), (12, 64, 4)):
        dur = d * beat + 0.25
        f = midi(m) * (1 + 0.004 * np.sin(TAU * 5 * tt(dur)))
        y = (sine(f) + 0.25 * lp(saw(f, seed=780 + m), 2500)) * swell(dur, 0.04, 0.25, dur - 0.29)
        put(lead, y, at * beat, 0.3, 0.1)
    put(b, delay(lead, beat * 0.75, 0.3, 3)[: n - n_(4 * bar)], 4 * bar, 1.0)
    put(b, kick(799), 8 * bar, 0.6)
    return reverb(b, IR_NEON, 0.22)


# ================================================================ la sortie

SOUNDS = {
    "matiere": dict(pose=m_pose, blocage=m_blocage, anneau=m_anneau, brique=m_brique, palier=m_palier, frappe=m_frappe,
                    cite=m_cite, menace=m_menace, theme=m_theme),
    "lyre": dict(pose=l_pose, blocage=l_blocage, anneau=l_anneau, brique=l_brique, palier=l_palier, frappe=l_frappe,
                 cite=l_cite, menace=l_menace, theme=l_theme),
    "neon": dict(pose=n_pose, blocage=n_blocage, anneau=n_anneau, brique=n_brique, palier=n_palier, frappe=n_frappe,
                 cite=n_cite, menace=n_menace, theme=n_theme),
}


def tidy(x, kind):
    """Enlève le continu, coupe le silence de la fin, adoucit l'entrée et la sortie."""
    x = stereo(x)
    x = x - x.mean(axis=0)
    if kind == "loop":
        return x
    loud = np.where(np.abs(x).max(axis=1) > np.abs(x).max() * 10 ** (-50 / 20))[0]
    x = x[: min(len(x), loud[-1] + n_(0.05))]
    return fade(x, 0.002, 0.25 if kind == "music" else 0.04)


def level(group, kind, target):
    """Met les trois directions au même volume ressenti, pour que la plus forte ne gagne pas d'office."""
    gains = {}
    for d, x in group.items():
        g = 10 ** ((target - loudness(x, kind == "shot")) / 20)
        peak = np.abs(x).max() * g
        gains[d] = g * min(1.0, 1.25 / peak)
    reached = {d: loudness(x * gains[d], kind == "shot") for d, x in group.items()}
    common = min(reached.values())
    return {d: soften(x * gains[d] * 10 ** ((common - reached[d]) / 20)) for d, x in group.items()}, common


def export(name, x, kind):
    os.makedirs(OUT, exist_ok=True)
    if kind == "loop":
        p = n_(PRE)
        x = np.concatenate([x[-p:], x, x[:p]])
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, name + ".wav")
        wavfile.write(wav, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
        rate = "128k" if kind == "shot" else "160k"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-codec:a", "libmp3lame", "-b:a", rate,
                        os.path.join(OUT, name + ".mp3")], check=True)
        if os.environ.get("SON_WAV"):
            os.makedirs(os.environ["SON_WAV"], exist_ok=True)
            wavfile.write(os.path.join(os.environ["SON_WAV"], name + ".wav"), SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))


# ================================================================ LE JEU : l'argile, un son par événement
#
# Steven a choisi « Argile et bois », sans thème ni musique de fond : des gestes, des événements, et le vent de la
# cité en fond. La cité Godot joue ces sons elle-même (game/scripts/sound.gd), calés sur ses scènes : chaque son est
# donc une brique courte, que la scène pose à son instant (un météore, une fissure, une fusée), et non une piste
# entière par calamité. Les « scènes » plus bas rejouent ces briques au minutage du jeu, pour la page d'écoute.

METEOR_LEAD = 0.5   # le sifflement d'un météore commence tant de secondes avant l'impact
HERO_LEAD = 0.8     # pareil pour le gros
BOLT_LEAD = 0.8     # le grésillement avant la foudre (comme _lightning_omen dans strike.gd)


def sstep(a, b, t):
    x = np.clip((t - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def crackle(dur, seed, rate0, rate1, f_lo=2500.0, f_hi=11000.0, tau=0.002):
    """Des étincelles : de petits éclats au hasard, `rate0` par seconde au début, `rate1` à la fin."""
    rng = np.random.default_rng(seed)
    n = n_(dur)
    imp = np.zeros(n)
    t = 0.0
    while True:
        t += rng.exponential(1 / (rate0 * (rate1 / rate0) ** min(t / dur, 1.0)))
        if t >= dur - 0.01:
            break
        imp[min(n - 1, int(t * SR))] += rng.uniform(0.25, 1.0)
    env = signal.lfilter([1.0], [1.0, -np.exp(-1 / (tau * SR))], imp)
    return lp(hp(rng.standard_normal(n) * env, f_lo), f_hi)


def bubbles(dur, seed, rate, f0=(250.0, 700.0)):
    """L'eau qui bouillonne : de petites notes qui montent."""
    rng = np.random.default_rng(seed)
    y = np.zeros(n_(dur))
    t = 0.0
    while True:
        t += rng.exponential(1 / rate)
        if t > dur - 0.09:
            break
        d = rng.uniform(0.025, 0.07)
        f = rng.uniform(*f0)
        blip = sine(glide(f, f * rng.uniform(1.5, 2.4), d))
        blip *= np.hanning(len(blip))
        i = int(t * SR)
        y[i: i + len(blip)] += blip * rng.uniform(0.3, 1.0)
    return y


def rattle(dur, seed, rate):
    """Ce qui s'entrechoque dans les maisons : pots, bois, pierres. rate : tant de chocs par seconde, au fil du temps."""
    rng = np.random.default_rng(seed)
    b = buf(dur)
    t = 0.0
    while True:
        t += rng.exponential(1 / max(float(rate[min(len(rate) - 1, int(t * SR))]), 0.5))
        if t > dur - 0.35:
            break
        kind, sd = rng.random(), int(rng.integers(1_000_000))
        if kind < 0.4:
            hit = clay_tick(sd, rng.uniform(1300, 2400))
        elif kind < 0.8:
            hit = wood_knock(rng.uniform(350, 800), sd, 0.6)
        else:
            hit = stone_tink(sd, rng.uniform(1800, 3000))
        put(b, hit, t, rng.uniform(0.3, 1.0), rng.uniform(-0.8, 0.8))
    return b


def b_echafaudage():
    b = buf(1.5)
    rng = np.random.default_rng(700)
    times = np.sort(rng.uniform(0.0, 0.7, 8))
    times[0] = 0.0
    for i, at in enumerate(times):  # les planches tombent
        plank = wood_knock(rng.uniform(190, 430), 700 + i, 1.3) + bp(white(0.3, 720 + i), 900, 0.8) * perc(0.3, 0.02) * 0.6
        put(b, plank, at, rng.uniform(0.5, 1.0) * (1.0 - 0.4 * at), rng.uniform(-0.6, 0.6))
    put(b, lp(sand(0.9, 740, 3000), 5000) * swell(0.9, 0.15, 0.7), 0.25, 0.25)
    return reverb(b, IR_COUR, 0.15)


def b_gerbe():
    dur = 1.4
    decay = np.exp(-tt(dur) / 0.6)
    y = np.stack([crackle(dur, 750, 140, 8) * decay, crackle(dur, 751, 140, 8) * decay], axis=1)
    y += stereo(hp(white(dur, 752), 5000) * perc(dur, 0.25, 0.005)) * 0.15
    return reverb(y, IR_COUR, 0.15)


def b_fontaine(dur=4.6):
    e = swell(dur, 0.35, 0.8, dur - 1.15)
    y = np.stack([crackle(dur, 760, 150, 150), crackle(dur, 761, 150, 150)], axis=1) * 0.9
    y += stereo(bp(hp(white(dur, 762), 3500), 6500, 0.8) * (0.6 + 0.4 * wander(dur, 763, 9))) * 0.12
    return reverb(y * e[:, None], IR_COUR, 0.12)


def b_fontaine_courte():
    return b_fontaine(3.4)


def b_fusee():
    dur = 0.75
    whoosh = svf_bp(white(dur, 770), glide(600, 3200, dur, 0.8), 2.5)
    whistle = sine(glide(900, 2600, dur, 0.8) * (1 + 0.01 * np.sin(TAU * 38 * tt(dur)))) * 0.12
    y = (whoosh / np.abs(whoosh).max() + whistle) * swell(dur, 0.08, 0.2, dur - 0.28)
    return reverb(stereo(y), IR_VALLEE, 0.2)


def b_eclat():
    b = buf(2.4)
    put(b, np.tanh(sine(glide(170, 65, 0.3, 0.5)) * 3) * perc(0.3, 0.07, 0.001), 0.0, 0.45)
    put(b, lp(hp(white(0.4, 780), 300), 6500) * perc(0.4, 0.05, 0.0005), 0.0, 1.2)
    for sd, p in ((781, -0.6), (782, 0.6)):
        put(b, crackle(2.1, sd, 110, 6, 1800, 9000) * np.exp(-tt(2.1) / 0.9), 0.07, 0.8, p)
    return reverb(b, IR_VALLEE, 0.3)


def b_meteore():
    lead = METEOR_LEAD
    b = buf(1.8)
    fall = svf_bp(white(lead, 790), glide(2600, 650, lead, 1.2), 3.0)
    put(b, fall / np.abs(fall).max() * np.linspace(0, 1, n_(lead)) ** 2, 0.0, 0.7)
    put(b, np.tanh(sine(glide(190, 70, 0.35, 0.5)) * 3) * perc(0.35, 0.08, 0.001), lead, 0.45)
    put(b, lp(hp(white(0.4, 791), 300), 4500) * perc(0.4, 0.06, 0.0005), lead, 1.3)
    put(b, crackle(1.0, 792, 70, 5, 1500, 8000, 0.003) * np.exp(-tt(1.0) / 0.4), lead + 0.03, 0.8, 0.2)
    return reverb(b, IR_VALLEE, 0.25)


def b_meteore_gros():
    lead = HERO_LEAD
    b = buf(4.2)
    rng = np.random.default_rng(800)
    ramp = np.linspace(0, 1, n_(lead)) ** 2.5
    fall = svf_bp(white(lead, 802), glide(1800, 400, lead, 1.3), 2.0)
    put(b, (lp(colored(lead, 801, -3), 1800) * 0.5 + fall / np.abs(fall).max() * 0.6) * ramp, 0.0, 0.6)
    put(b, np.tanh(sine(glide(170, 50, 0.6, 0.5)) * 3) * perc(0.6, 0.18, 0.002), lead, 0.6)
    put(b, lp(hp(white(0.6, 803), 300), 4200) * perc(0.6, 0.07, 0.001), lead, 1.2)
    for i, (f, at, p) in enumerate(((620, 0.0, 0.0), (900, 0.07, -0.3), (1300, 0.13, 0.3), (480, 0.2, 0.1))):
        put(b, bp(white(0.6, 810 + i), f, 1.2) * perc(0.6, 0.11, 0.001), lead + at, 0.8, p)
    for i in range(40):  # les cailloux retombent
        at = 0.15 + rng.exponential(0.7)
        if at > 2.8:
            continue
        s = brick_clack(820 + i) if rng.random() < 0.5 else stone_tink(820 + i, rng.uniform(1500, 3200))
        put(b, s, lead + at, 0.7 * np.exp(-at / 0.9) * rng.uniform(0.4, 1), rng.uniform(-0.8, 0.8))
    put(b, sand(2.8, 804, 3800) * swell(2.8, 0.25, 2.4), lead + 0.1, 0.3)
    roll = np.tanh(lp(colored(2.5, 805, -6), 260) * perc(2.5, 0.8, 0.05) * 3)
    put(b, roll * 0.5 + bp(roll, 380, 1.2), lead + 0.05, 0.3)
    put(b, crackle(2.0, 806, 60, 6, 1500, 8000, 0.003) * np.exp(-tt(2.0) / 0.8), lead + 0.05, 0.35, -0.2)
    return reverb(b, IR_VALLEE, 0.3)


def b_brasier():
    dur = 5.5
    e = swell(dur, 0.5, 2.0, dur - 2.5)
    roar = lp(colored(dur, 830, -6), 600) * (0.5 + 0.5 * wander(dur, 831, 7))
    roar = roar + bp(colored(dur, 832, -3), 450, 0.7) * (0.4 + 0.6 * wander(dur, 833, 5)) * 0.8
    cr = np.stack([crackle(dur, 834, 28, 28, 900, 7000, 0.004), crackle(dur, 835, 28, 28, 900, 7000, 0.004)], axis=1)
    y = stereo(hp(roar / np.abs(roar).max(), 220)) * 0.3 + cr / np.abs(cr).max() * 0.9
    return reverb(y * e[:, None], IR_COUR, 0.1)


def b_seisme_coup():
    b = buf(1.2)
    put(b, np.tanh(sine(glide(120, 45, 0.4, 0.5)) * 3) * perc(0.4, 0.12, 0.002), 0.0, 0.8)
    put(b, lp(hp(white(0.3, 840), 200), 2500) * perc(0.3, 0.04, 0.001), 0.0, 0.7)
    put(b, rattle(1.0, 841, 30 * np.exp(-tt(1.0) / 0.2)), 0.02, 0.6)
    put(b, lp(sand(0.9, 842, 3500), 6000) * swell(0.9, 0.1, 0.75), 0.1, 0.2)
    return reverb(b, IR_VALLEE, 0.2)


def b_seisme():
    """La grande secousse : elle enfle en un quart de seconde, roule, retombe, et une réplique à 1,6 s (strike.gd)."""
    dur = 3.9
    t = tt(dur)
    e = sstep(0, 0.25, t) * (1 - 0.85 * sstep(1.2, 2.8, t)) + 0.55 * sstep(1.5, 1.65, t) * (1 - sstep(1.7, 2.7, t))
    e *= 1 - sstep(3.2, 3.9, t)
    rumble = np.tanh(lp(colored(dur, 850, -6), 190) * 4)
    rumble = rumble * 0.28 + bp(rumble, 300, 1.2) + bp(colored(dur, 851, -3), 520, 0.8) * 0.7
    rumble *= (0.6 + 0.4 * wander(dur, 852, 9)) * e
    b = buf(dur)
    put(b, rumble / np.abs(rumble).max(), 0.0, 0.9)
    put(b, rattle(dur, 853, 22 * e + 0.5), 0.0, 0.55)
    put(b, lp(sand(dur, 854, 3200), 6000) * e, 0.0, 0.18)
    return reverb(b, IR_VALLEE, 0.22)


def b_fissure():
    dur = 1.1
    b = buf(dur)
    rng = np.random.default_rng(860)
    for i, at in enumerate(0.9 * np.linspace(0, 1, 9) ** 0.7):  # la pierre craque, de plus en plus vite
        crack = bp(white(0.25, 861 + i), rng.uniform(500, 1700), 1.5) * perc(0.25, rng.uniform(0.015, 0.05), 0.0005)
        put(b, crack, at * 0.95, rng.uniform(0.5, 1.0), rng.uniform(-0.5, 0.5))
    tear = bp(white(0.9, 875), 850, 0.9) * (0.2 + 0.8 * wander(0.9, 876, 45) ** 2) * swell(0.9, 0.15, 0.4, 0.35)
    put(b, tear, 0.0, 0.45)
    put(b, np.tanh(lp(colored(0.9, 877, -6), 240) * 3) * swell(0.9, 0.1, 0.6, 0.2), 0.0, 0.12)
    return reverb(b, IR_VALLEE, 0.2)


def b_debris():
    b = buf(2.0)
    rng = np.random.default_rng(880)
    put(b, lp(hp(white(0.4, 881), 300), 4000) * perc(0.4, 0.06, 0.001), 0.0, 0.9)
    put(b, np.tanh(sine(glide(140, 60, 0.3, 0.5)) * 2) * perc(0.3, 0.08, 0.002), 0.0, 0.45)
    for i in range(26):
        at = 0.05 + rng.exponential(0.35)
        if at > 1.5:
            continue
        s = brick_clack(882 + i) if rng.random() < 0.65 else stone_tink(882 + i, rng.uniform(1500, 2800))
        put(b, s, at, 0.8 * np.exp(-at / 0.6) * rng.uniform(0.4, 1), rng.uniform(-0.7, 0.7))
    put(b, lp(sand(1.6, 910, 3500), 6000) * swell(1.6, 0.15, 1.3), 0.05, 0.22)
    return reverb(b, IR_VALLEE, 0.22)


def b_sable():
    """Toute la tempête, au minutage de strike.gd (_sand) : elle arrive de 0,2 à 1,4 s, tient, retombe de 4,6 à 6,2 s."""
    dur = 6.5
    t = tt(dur)
    e = sstep(0.2, 1.4, t) * (1 - sstep(4.6, 6.2, t))
    air = wind2(dur, 920, [(180, .9), (330, 1), (600, 1), (1100, .8), (2000, .55), (3600, .3)], 0.6, 0.3, 6500.0)
    whistle = svf_bp(white(dur, 921), 820 + 320 * (2 * wander(dur, 922, 0.5) - 1), 26) * wander(dur, 923, 0.6) ** 2
    whistle /= np.abs(whistle).max()
    hiss = sand(dur, 924, 4300, 40) * (0.4 + 0.6 * wander(dur, 925, 0.8))
    rumble = np.tanh(lp(colored(dur, 926, -6), 170) * 3)
    y = air * 0.8 + stereo(whistle, -0.2) * 0.3 + stereo(hiss, 0.3) * 0.4 + stereo(rumble + bp(rumble, 240, 1.5) * 0.8) * 0.15
    b = buf(dur)
    put(b, y * e[:, None], 0.0)
    put(b, np.tanh(sine(glide(110, 50, 0.5, 0.5)) * 2.5) * perc(0.5, 0.15, 0.01), 0.4, 0.35)  # le front touche la cité
    put(b, bp(white(0.8, 927), 700, 0.8) * swell(0.8, 0.1, 0.6, 0.1), 0.35, 0.3)
    return reverb(b, IR_VALLEE, 0.15)


def b_rafale():
    dur = 1.0
    gust = svf_bp(white(dur, 930), curve((500, 1900, 0.35), (1900, 650, 0.65), dur=dur), 1.8)
    y = gust / np.abs(gust).max() * swell(dur, 0.3, 0.6, 0.05) + sand(dur, 931, 4500, 50) * swell(dur, 0.35, 0.5, 0.05) * 0.5
    return reverb(stereo(y), IR_VALLEE, 0.15)


def b_crue():
    """Toute la crue, au minutage de strike.gd (_flood_t) : l'eau monte de 1,0 à 2,4 s, tient, se retire de 4,0 à 5,6 s."""
    dur = 6.0
    t = tt(dur)
    e = (0.15 * sstep(0.1, 1.0, t) + 0.85 * sstep(1.0, 2.4, t)) * (1 - sstep(4.0, 5.6, t))

    def water(seed):
        x = lp(hp(colored(dur, seed, -3), 150), 3200)
        return x / np.abs(x).max() * (0.5 + 0.5 * wander(dur, seed + 1, 12))

    y = np.stack([water(940), water(942)], axis=1) * 0.8
    y += stereo(bubbles(dur, 944, 30), -0.3) * 0.25 + stereo(bubbles(dur, 945, 30), 0.3) * 0.25
    low = np.tanh(lp(colored(dur, 946, -6), 180) * 3)
    y += stereo(low * 0.5 + bp(low, 260, 1.3)) * 0.2
    b = buf(dur)
    put(b, y * e[:, None], 0.0)
    put(b, sweep_lp(white(1.0, 947), glide(7000, 900, 1.0, 0.6)) * perc(1.0, 0.3, 0.03), 1.15, 0.5)  # la vague entre
    return reverb(b, IR_VALLEE, 0.15)


def b_vague():
    b = buf(1.2)
    put(b, sweep_lp(white(1.0, 950), glide(6500, 800, 1.0, 0.6)) * perc(1.0, 0.25, 0.015), 0.0, 1.0)
    put(b, np.tanh(sine(glide(130, 60, 0.3, 0.5)) * 2) * perc(0.3, 0.09, 0.003), 0.0, 0.4)
    put(b, bubbles(0.9, 951, 35) * np.exp(-tt(0.9) / 0.35), 0.15, 0.3, 0.2)
    put(b, hp(white(0.6, 952), 4000) * swell(0.6, 0.05, 0.5), 0.02, 0.15, -0.2)
    return reverb(b, IR_VALLEE, 0.2)


def b_foudre():
    lead = BOLT_LEAD
    b = buf(3.6)
    ramp = np.linspace(0, 1, n_(lead))
    put(b, crackle(lead, 960, 12, 90, 3500, 12000, 0.0012) * (0.2 + 0.8 * ramp) + hp(saw(100.0, lead, 961), 2500) * ramp ** 2 * 0.15,
        0.0, 0.35)
    for i, (dt, g, p) in enumerate(((0.0, 1.0, -0.3), (0.07, 0.6, 0.3), (0.17, 0.7, 0.0))):  # les trois éclairs
        put(b, hp(white(0.3, 962 + i), 400) * perc(0.3, 0.045, 0.0003), lead + dt, g * 1.5, p)
    put(b, np.tanh(sine(glide(160, 45, 0.5, 0.5)) * 3) * perc(0.5, 0.15, 0.001), lead, 0.35)
    put(b, thunder(2.7, 966), lead + 0.03, 1.0)
    put(b, thunder(2.2, 968), lead + 0.25, 0.6, 0.4)
    return reverb(b, IR_VASTE, 0.35)


def b_presage():
    """Elle apparaît au loin : un tonnerre sans aigus et une bouffée de vent."""
    dur = 3.6
    b = buf(dur)
    put(b, thunder(3.0, 970), 0.2, 0.6, -0.3)
    put(b, wind2(dur, 972, [(260, .8), (500, 1), (900, .8), (1600, .4)], 0.6, 0.3) * swell(dur, 1.2, 2.0, 0.2)[:, None], 0.0, 0.6)
    return lp(reverb(b, IR_VASTE, 0.4), 3000)


# ---- le fond de la cité : rien qui tourne en boucle à l'oreille
#
# Steven, à l'écoute sur le Pixel : « c'est le même qui tourne en boucle ». Le fond était une boucle de 16 s avec ses
# bruits dedans (m_cite, m_menace) : on reconnaît le tailleur de pierre au troisième tour. Il est maintenant fait de
# trois vents sans relief, de longueurs différentes (23, 31 et 29 s : ils ne se recalent jamais au même endroit), et
# de sons très courts que la cité tire au hasard (sound.gd) : un seul coup d'outil, un souffle, un grondement au loin.
# Le nombre de coups, leur écart, leur hauteur et leur distance changent à chaque fois. `prise` rejoue ce tirage,
# pour la page d'écoute et pour mesurer l'équilibre.

def a_vent(L, seed, bands, roof=3500.0):
    """Un vent presque plat, bouclable : c'est la cité qui le fait enfler, pas le fichier."""
    return loopify(wind2(L + 2, seed, bands, 0.1, 0.6, roof), 2.0)


def b_vent_1():
    return a_vent(23.0, 1000, [(260, .5), (480, 1), (850, .8), (1500, .45), (2700, .2)])


def b_vent_2():
    return a_vent(31.0, 1040, [(200, .6), (380, .9), (700, 1), (1250, .55), (2300, .25)], 3000.0)


def b_vent_dur():
    """Le vent quand la calamité approche : plus large, il siffle, il gronde, il porte du sable. Sans tonnerre dedans."""
    D = 29.0 + 2
    air = wind2(D, 1100, [(180, .9), (330, 1), (600, 1), (1100, .75), (2000, .5), (3600, .3)], 0.3, 0.25, 6000.0)
    whistle = svf_bp(white(D, 1101), 780 + 300 * (2 * wander(D, 1102, 0.25) - 1), 28) * wander(D, 1103, 0.3, 0.15, 1.0) ** 2
    whistle /= np.abs(whistle).max()
    rumble = np.tanh(lp(colored(D, 1104, -6), 170) * 3) * wander(D, 1105, 0.4, 0.55, 1.0)
    rumble = rumble + bp(rumble, 240, 1.5) * 0.8
    lash = sand(D, 1106, 4200, 40) * wander(D, 1107, 0.5, 0.1, 1.0) ** 3
    return loopify(air * 0.8 + stereo(whistle, -0.2) * 0.3 + stereo(rumble) * 0.16 + stereo(lash, 0.3) * 0.35, 2.0)


def a_coup(x, pan, gain=1.0):
    """Un seul coup d'outil, à sa place dans la cité, avec l'écho de la vallée."""
    b = buf(len(x) / SR + 0.1)
    put(b, x, 0.0, gain, pan)
    return lp(reverb(b, IR_VALLEE, 0.35), 6000)


def a_scie(seed):
    b = buf(0.7)
    put(b, saw_stroke(0.36, seed, 1500), 0.0, 0.32)
    put(b, saw_stroke(0.28, seed + 10, 2100), 0.37, 0.2)
    return b.mean(axis=1)


def a_souffle(dur, seed, bands, grain=0.0):
    y = wind2(dur, seed, bands, 0.5, 0.45) * swell(dur, dur * 0.45, dur * 0.5, dur * 0.05)[:, None]
    if grain:
        y = y + stereo(sand(dur, seed + 50, 4200, 40) * swell(dur, dur * 0.5, dur * 0.45), 0.2) * grain
    return y


def a_gronde(dur, seed, pan):
    b = buf(dur + 0.3)
    put(b, thunder(dur, seed), 0.1, 0.8, pan)
    return lp(reverb(b, IR_VASTE, 0.5), 2600)


# Le tirage du fond, les mêmes nombres que dans game/scripts/sound.gd (_blow et _growl). Les artisans ne sont plus dans
# le jeu depuis le 17 décembre 2026 : la musique les remplace (musique.py). On les garde ici pour les pages d'écoute.
FOND = {
    # métier : (ses coups, combien au moins, au plus, secondes entre deux coups, jeu sur cet écart)
    "metiers": [(("vie_pierre_1", "vie_pierre_2"), 3, 6, 0.46, 0.03), (("vie_bois_1", "vie_bois_2"), 2, 5, 0.55, 0.04),
                (("vie_scie_1", "vie_scie_2"), 3, 6, 0.68, 0.02), (("vie_brique_1", "vie_brique_2"), 2, 4, 0.8, 0.25),
                (("vie_argile_1", "vie_argile_2"), 1, 3, 1.1, 0.4)],
    "pause": (1.2, 4.5), "repos": (0.15, 8.0, 15.0),      # entre deux artisans ; de temps en temps, un long silence
    "loin": (-7.0, 0.0), "hauteur": (0.93, 1.07),         # sa distance (dB) et sa hauteur, tirées à chaque fois
    # Le vent ne souffle pas tout le temps (Steven, 14 décembre 2026 : « le vent tout le temps, c'est un peu gênant »).
    # Il passe, puis plus de vent pendant `vent` secondes (multipliées par `vent_proche` quand la calamité est là).
    "vent_debut": (4.0, 12.0), "vent": (25.0, 60.0), "vent_proche": 0.4,
    # un vent qui passe : il se lève, reste, retombe (secondes), sa force au plus fort, sa hauteur
    "passage": ((3.0, 6.0), (3.0, 9.0), (4.0, 8.0), (0.6, 1.0), (0.94, 1.06)),
    "souffle_part": 0.4, "souffle_db": (-8.0, -2.0), "souffle_hauteur": (0.85, 1.15),   # ou ce n'est qu'un souffle
    "gronde": (7.0, 16.0), "gronde_hauteur": (0.88, 1.08),
}

# La brique, sa nature, son volume visé (LUFS). Les mêmes noms que dans game/scripts/sound.gd.
BRICKS = {
    "pose": (m_pose, "shot", -19), "blocage": (m_blocage, "shot", -17), "anneau": (m_anneau, "shot", -23),
    "brique": (m_brique, "shot", -16), "echafaudage": (b_echafaudage, "shot", -17), "gerbe": (b_gerbe, "shot", -22),
    "fete": (m_palier, "shot", -14), "fontaine": (b_fontaine, "shot", -24), "fontaine_courte": (b_fontaine_courte, "shot", -24),
    "fusee": (b_fusee, "shot", -22), "eclat": (b_eclat, "shot", -16),
    "meteore": (b_meteore, "shot", -17), "meteore_gros": (b_meteore_gros, "shot", -11), "brasier": (b_brasier, "shot", -21),
    "seisme_coup": (b_seisme_coup, "shot", -14), "seisme": (b_seisme, "shot", -12), "fissure": (b_fissure, "shot", -17),
    "debris": (b_debris, "shot", -16), "sable": (b_sable, "shot", -13), "rafale": (b_rafale, "shot", -19),
    "crue": (b_crue, "shot", -13), "vague": (b_vague, "shot", -16), "foudre": (b_foudre, "shot", -10),
    "presage": (b_presage, "shot", -19),
    # Le vent baissé deux fois le 14 décembre 2026, à l'écoute de Steven : de 3 dB (« un peu fort »), puis de 8 dB
    # encore au calme et de 6 dB quand elle approche (« encore beaucoup trop fort »). Les artisans n'ont pas bougé :
    # le vent est un fond qu'on devine, pas ce qu'on entend d'abord.
    "vent_1": (b_vent_1, "loop", -34.5), "vent_2": (b_vent_2, "loop", -34.5), "vent_dur": (b_vent_dur, "loop", -26.3),
    "vie_pierre_1": (lambda: a_coup(stone_tink(50, 2250), -0.55), "shot", -21),
    "vie_pierre_2": (lambda: a_coup(stone_tink(53, 2330), -0.55), "shot", -21),
    "vie_bois_1": (lambda: a_coup(wood_knock(480, 60), 0.5), "shot", -20),
    "vie_bois_2": (lambda: a_coup(wood_knock(466, 62), 0.5), "shot", -20),
    "vie_scie_1": (lambda: a_coup(a_scie(70), -0.15), "shot", -24),
    "vie_scie_2": (lambda: a_coup(a_scie(72), -0.15), "shot", -24),
    "vie_brique_1": (lambda: a_coup(brick_clack(200), 0.2), "shot", -21),
    "vie_brique_2": (lambda: a_coup(brick_clack(203), 0.2), "shot", -21),
    "vie_argile_1": (lambda: a_coup(clay_tick(90, 1500), 0.7), "shot", -23),
    "vie_argile_2": (lambda: a_coup(clay_tick(91, 1900), 0.7), "shot", -23),
    "souffle_1": (lambda: a_souffle(4.5, 1200, [(300, .6), (560, 1), (1000, .7), (1800, .35)]), "shot", -29),
    "souffle_2": (lambda: a_souffle(3.2, 1230, [(450, .6), (800, 1), (1400, .8), (2500, .4)], 0.2), "shot", -29),
    "gronde_1": (lambda: a_gronde(3.8, 110, -0.4), "shot", -19), "gronde_2": (lambda: a_gronde(3.2, 111, 0.5), "shot", -19),
}
FOND_GRAINE = (7, 7)   # les tirages des deux extraits de la page d'écoute (calme, menace)
HORS_JEU = tuple(n for n in BRICKS if n.startswith("vie_"))   # pour les pages d'écoute seulement
LE_FOND = [n for n in BRICKS if n.startswith(("vent_", "vie_", "souffle_", "gronde_"))] + ["rafale"]

# Les scènes du jeu, rejouées pour la page d'écoute : (brique, instant, volume en dB, vitesse). Les instants sont
# ceux de strike.gd, fx.gd et finish.gd pour une petite cité à trois bâtiments touchés.
SCENES = {
    "chantier": [("brique", 0.0, 0, 1), ("echafaudage", 0.05, -2, 1), ("gerbe", 0.0, -2, 1)],
    "etage": [("brique", 0.0, 0, 1), ("echafaudage", 0.05, -2, 0.85), ("fontaine_courte", 0.9, -4, 1),
              ("fusee", 1.1, -8, 1.1), ("eclat", 1.8, -6, 1.15)],
    "palier": [("fete", 0.0, 0, 1), ("fontaine", 0.1, -2, 1)]
    + [("fusee", 0.5 + 0.55 * k, -3, (1.0, 1.1, 0.92, 1.05, 0.97)[k]) for k in range(5)]
    + [("eclat", 1.2 + 0.55 * k, -1, (1.0, 1.12, 0.9, 1.06, 0.95)[k]) for k in range(5)],
    "feu": [("meteore", h - METEOR_LEAD, 0, 1) for h in (2.7, 3.85, 5.0)]
    + [("debris", h + 0.05, -5, s) for h, s in ((2.7, 1.0), (3.85, 1.1), (5.0, 0.92))]
    + [("meteore", h - METEOR_LEAD, -9, s) for h, s in ((1.9, 1.2), (2.2, 0.9), (2.5, 1.1), (3.2, 1.25), (3.5, 0.85),
                                                        (4.1, 1.15), (4.4, 0.95), (4.8, 1.2), (5.3, 1.0), (5.7, 1.1))]
    + [("meteore_gros", 3.0 - HERO_LEAD, 0, 1), ("brasier", 2.7, 0, 1)],
    "seisme": [("seisme_coup", 0.0, 0, 1), ("seisme", 1.4, 0, 1)]
    + [("fissure", 1.4 + 0.08 * k, -4, (1.0, 1.1, 0.9, 0.85)[k]) for k in range(4)]
    + [("debris", 1.5 + 0.12 * k, -3, (1.0, 0.9, 1.1)[k]) for k in range(3)],
    "sable": [("sable", 0.0, 0, 1)] + [("rafale", 4.2 + 0.1 * k, -4, (1.0, 0.9, 1.1)[k]) for k in range(3)],
    "crue": [("crue", 0.0, 0, 1)] + [("vague", 1.0 + 0.7 * k, -3, (1.0, 0.9, 1.1)[k]) for k in range(3)],
    "foudre": [("foudre", 0.0, 0, 1), ("debris", BOLT_LEAD + 0.05, 0, 0.8)],
}
ALONE = ["pose", "blocage", "anneau", "presage"]  # les briques que la page joue telles quelles


def repitch(x, speed):
    """Joue plus vite ou plus lentement (et donc plus aigu ou plus grave), comme pitch_scale dans Godot."""
    if speed == 1:
        return x
    i = np.arange(0, len(x) - 1, speed)
    return np.stack([np.interp(i, np.arange(len(x)), x[:, c]) for c in range(2)], axis=1)


def prise(bricks, menace, dur, seed, life=True):
    """Le fond tel que sound.gd le tire, pendant `dur` secondes, à cette menace (0 à 1). Pour l'écoute et la mesure."""
    rng = np.random.default_rng(seed)
    n = n_(dur)
    out = np.zeros((n, 2))

    def shot(name, at, db, speed):
        if at < dur - 0.2:
            put(out, repitch(bricks[name], speed), at, 10 ** (db / 20))

    def smooth(x):
        x = np.clip(x, 0, 1)
        return x * x * (3 - 2 * x)

    quiet = float(smooth((menace - 0.3) / 0.4))
    winds = []
    t = rng.uniform(*FOND["vent_debut"])
    while t < dur:  # le vent : il passe, puis plus rien jusqu'au prochain
        gap = rng.uniform(*FOND["vent"]) * (1.0 + (FOND["vent_proche"] - 1.0) * menace)
        if rng.random() < FOND["souffle_part"]:
            name = "souffle_1" if rng.random() < 0.5 else "souffle_2"
            if menace > 0.5 and rng.random() < 0.5:
                name = "rafale"
            shot(name, t, rng.uniform(*FOND["souffle_db"]) + 4 * menace, rng.uniform(*FOND["souffle_hauteur"]))
            winds.append((t, len(bricks[name]) / SR, name))
            t += gap
            continue
        name = "vent_dur" if rng.random() < quiet else ("vent_1", "vent_2")[int(rng.integers(2))]
        rise, stay, fall, peak, speed = (rng.uniform(*r) for r in FOND["passage"])
        x = bricks[name]
        off, m = int(rng.integers(len(x))), n_((rise + stay + fall) * speed) + 2
        x = repitch(np.tile(x, (int(np.ceil((off + m) / len(x))) + 1, 1))[off: off + m], speed)
        s_ = np.arange(len(x)) / SR
        put(out, x * (smooth(s_ / rise) * (1 - smooth((s_ - rise - stay) / fall)) * peak)[:, None], t)
        winds.append((t, rise + stay + fall, name))
        t += rise + stay + fall + gap
    if not life:
        return out, winds

    t, last = 2.0, -1
    while t < dur:  # les artisans
        if rng.random() >= quiet:
            k = int(rng.integers(len(FOND["metiers"])))
            if k == last:
                k = (k + 1 + int(rng.integers(len(FOND["metiers"]) - 1))) % len(FOND["metiers"])
            last = k
            hits, lo, hi, gap, jit = FOND["metiers"][k]
            db, speed, at = rng.uniform(*FOND["loin"]), rng.uniform(*FOND["hauteur"]), t
            for _ in range(int(rng.integers(lo, hi + 1))):
                shot(hits[int(rng.integers(len(hits)))], at, db + rng.uniform(-2.5, 0.5), speed * rng.uniform(0.985, 1.015))
                at += gap + rng.uniform(-jit, jit)
        chance, r0, r1 = FOND["repos"]
        t += rng.uniform(r0, r1) if rng.random() < chance else rng.uniform(*FOND["pause"])
    t = 4.0
    while menace > 0.3 and t < dur:  # le tonnerre au loin
        shot("gronde_1" if rng.random() < 0.5 else "gronde_2", t, -12 + 10 * menace + rng.uniform(-3, 0),
             rng.uniform(*FOND["gronde_hauteur"]))
        t += rng.uniform(*FOND["gronde"]) * (1.3 + (0.6 - 1.3) * menace)
    return out


def encode(x, path, codec):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, "x.wav")
        wavfile.write(wav, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
        opts = ["-codec:a", "libvorbis", "-q:a", "4"] if codec == "ogg" else ["-codec:a", "libmp3lame", "-b:a", "160k"]
        # On écrit à côté, puis on remplace d'un coup, et seulement si le son a changé : `npm run phone` surveille
        # game/ et Godot importe tout fichier qui bouge. Un fichier lu à moitié écrit reste marqué « invalide ».
        new = os.path.join(tmp, "x." + codec)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, *opts, new], check=True)
        # « Changé » se juge au son décodé : deux encodages du même son n'ont pas les mêmes octets (numéro de flux).
        def pcm(f):
            return subprocess.run(["ffmpeg", "-loglevel", "error", "-i", f, "-f", "s16le", "-"], capture_output=True).stdout
        if os.path.exists(path) and pcm(path) == pcm(new):
            return
        shutil.move(new, path + ".part")
        os.replace(path + ".part", path)


def jeu(only):
    game = os.path.join(HERE, "..", "..", "game", "audio")
    page = os.path.join(HERE, "argile", "audio")
    bricks = {}
    if only == ["fond"]:
        only = list(LE_FOND)
    for name, (fn, kind, target) in BRICKS.items():
        if only and name not in only:
            continue
        x = tidy(fn(), kind)
        group, reached = level({name: x}, kind, target)
        bricks[name] = group[name]
        x = bricks[name]
        band = np.abs(np.fft.rfft(x.mean(axis=1))) ** 2
        fr = np.fft.rfftfreq(len(x), 1 / SR)
        print(f"{name:16s} {len(x) / SR:6.2f} s  {reached:6.1f} LUFS  crête {np.abs(x).max():.2f}  "
              f"téléphone {band[(fr > 250) & (fr < 8000)].sum() / band.sum() * 100:3.0f} %")
        if not only or name in only:
            if name not in HORS_JEU:
                encode(x, os.path.join(game, name + ".ogg"), "ogg")
            if name in ALONE:
                p = n_(PRE)
                encode(np.concatenate([x[-p:], x, x[:p]]) if kind == "loop" else x, os.path.join(page, name + ".mp3"), "mp3")
    if all(n in bricks for n in LE_FOND):
        # Le fond, tiré comme dans la cité : une minute et demie au calme, une minute quand la calamité approche.
        for name, menace, dur, seed in (("calme", 0.0, 90.0, FOND_GRAINE[0]), ("menace", 0.8, 60.0, FOND_GRAINE[1])):
            take = prise(bricks, menace, dur, seed)
            bare, winds = prise(bricks, menace, dur, seed, life=False)
            there = sum(min(at + d, dur) - at for at, d, _ in winds) / dur
            print(f"fond {name:8s} {dur:5.0f} s  {loudness(take):6.1f} LUFS, au plus fort {loudness(take, True):6.1f}, "
                  f"crête {np.abs(take).max():.2f} ; du vent {there * 100:.0f} % du temps : "
                  + ", ".join(f"{w} à {at:.0f} s ({d:.0f} s)" for at, d, w in winds))
            encode(soften(fade(take, 0.8, 1.5)), os.path.join(page, "fond-" + name + ".mp3"), "mp3")
            if os.environ.get("SON_WAV"):
                os.makedirs(os.environ["SON_WAV"], exist_ok=True)
                wavfile.write(os.path.join(os.environ["SON_WAV"], "fond-" + name + ".wav"), SR, (np.clip(take, -1, 1) * 32767).astype(np.int16))
    if only:
        return
    for name, parts in SCENES.items():
        end = max(at + len(bricks[b]) / SR / speed for b, at, _, speed in parts)
        mix = buf(end + 0.05)
        for b, at, db, speed in parts:
            put(mix, repitch(bricks[b], speed), max(at, 0.0), 10 ** (db / 20))
        mix = soften(mix * min(1.0, 1.25 / np.abs(mix).max()))
        print(f"scène {name:10s} {len(mix) / SR:6.2f} s  {loudness(mix, True):6.1f} LUFS  crête {np.abs(mix).max():.2f}")
        if os.environ.get("SON_WAV"):
            os.makedirs(os.environ["SON_WAV"], exist_ok=True)
            wavfile.write(os.path.join(os.environ["SON_WAV"], "scene-" + name + ".wav"), SR, (mix * 32767).astype(np.int16))
        encode(mix, os.path.join(page, "scene-" + name + ".mp3"), "mp3")


def main(args):
    if args and args[0] == "jeu":
        return jeu(args[1:])
    dirs = [a for a in args if a in SOUNDS] or list(SOUNDS)
    wanted = [a for a in args if a not in SOUNDS]
    for moment, kind, target in MOMENTS:
        if wanted and moment not in wanted:
            continue
        group = {d: tidy(SOUNDS[d][moment](), kind) for d in SOUNDS}
        group, common = level(group, kind, target)
        for d in dirs:
            x = group[d]
            band = np.abs(np.fft.rfft(x.mean(axis=1))) ** 2
            fr = np.fft.rfftfreq(len(x), 1 / SR)
            phone = band[(fr > 250) & (fr < 8000)].sum() / band.sum()
            print(f"{d + '-' + moment:18s} {len(x) / SR:6.2f} s  {common:6.1f} LUFS  crête {np.abs(x).max():.2f}  "
                  f"audible sur téléphone {phone * 100:3.0f} %")
            export(f"{d}-{moment}", x, kind)


if __name__ == "__main__":
    main(sys.argv[1:])
