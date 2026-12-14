"""La boîte à outils des sons de Calamity : tout est calculé, rien n'est enregistré, donc tout nous appartient.

Un son est un tableau numpy, mono (n,) pendant qu'on le fabrique, stéréo (n, 2) une fois posé avec `put`.
Chaque fonction qui tire au hasard prend une graine : le même script redonne les mêmes fichiers.
"""

import numpy as np
from scipy import signal

SR = 44100
TAU = 2 * np.pi


def n_(dur):
    return max(1, int(round(dur * SR)))


def tt(dur):
    return np.arange(n_(dur)) / SR


def buf(dur):
    return np.zeros((n_(dur), 2))


def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def fit(x, n):
    """Coupe ou prolonge (par la dernière valeur) pour faire exactement n échantillons."""
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.full(n - len(x), x[-1])])


def _freq(freq, dur):
    """Une fréquence fixe sur `dur`, ou une courbe déjà faite (sa longueur fait foi)."""
    if np.ndim(freq) == 1:
        return np.asarray(freq, dtype=float)
    return np.full(n_(dur), float(freq))


# ---------------------------------------------------------------- filtres

def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, min(f, SR * 0.45), "low", fs=SR, output="sos"), x, axis=0)


def hp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, "high", fs=SR, output="sos"), x, axis=0)


def bp(x, f, q=1.0):
    """Passe-bande résonant, gain 1 au sommet."""
    w0 = TAU * f / SR
    alpha = np.sin(w0) / (2 * q)
    return signal.lfilter([alpha, 0, -alpha], [1 + alpha, -2 * np.cos(w0), 1 - alpha], x, axis=0)


def sweep_lp(x, cutoff, steps=10, order=4):
    """Passe-bas dont la coupure bouge : on fond entre des versions filtrées à coupure fixe."""
    lo, hi = float(np.min(cutoff)), float(np.max(cutoff))
    if hi / lo < 1.02:
        return lp(x, lo, order)
    fs = np.geomspace(lo, hi, steps)
    pos = np.log(cutoff / lo) / np.log(hi / lo) * (steps - 1)
    i0 = np.clip(np.floor(pos).astype(int), 0, steps - 2)
    frac = pos - i0
    out = np.zeros_like(x)
    for k, f in enumerate(fs):
        w = np.where(i0 == k, 1 - frac, 0.0) + np.where(i0 == k - 1, frac, 0.0)
        if w.any():
            out += lp(x, f, order) * w
    return out


def svf_bp(x, fcurve, q):
    """Passe-bande très étroit dont la fréquence glisse (le sifflement du vent). Boucle lente, à garder pour de rares sons."""
    out = np.zeros(len(x))
    low = band = 0.0
    damp = 1.0 / q
    fc = 2 * np.sin(np.pi * np.asarray(fcurve) / SR)
    for i in range(len(x)):
        f = fc[i]
        low += f * band
        high = x[i] - low - damp * band
        band += f * high
        out[i] = band
    return out * damp


# ---------------------------------------------------------------- bruits

def white(dur, seed):
    return np.random.default_rng(seed).standard_normal(n_(dur))


def colored(dur, seed, slope=-3.0):
    """Bruit coloré. slope en dB par octave : -3 rose, -6 brun."""
    n = n_(dur)
    spec = np.fft.rfft(np.random.default_rng(seed).standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    f[0] = f[1]
    spec *= (f / 1000.0) ** (slope / 6.0)
    spec[f < 25] = 0
    x = np.fft.irfft(spec, n)
    return x / np.max(np.abs(x))


def wander(dur, seed, rate=0.3, lo=0.0, hi=1.0):
    """Une valeur qui flâne entre lo et hi, à peu près `rate` fois par seconde."""
    n = n_(dur)
    x = np.random.default_rng(seed).standard_normal(n + SR * 4)
    x = lp(x, rate, 2)[SR * 4:]
    x = (x - x.min()) / (x.max() - x.min() + 1e-12)
    return lo + (hi - lo) * x


# ---------------------------------------------------------------- enveloppes

def perc(dur, tau, attack=0.001):
    t = tt(dur)
    return np.minimum(1.0, t / attack) * np.exp(-t / tau)


def swell(dur, attack, release, hold=0.0):
    """Monte, tient, redescend (demi-cosinus)."""
    t = tt(dur)
    e = np.ones(len(t))
    a = t < attack
    e[a] = 0.5 - 0.5 * np.cos(np.pi * t[a] / attack)
    r = t > attack + hold
    e[r] = 0.5 + 0.5 * np.cos(np.pi * np.clip((t[r] - attack - hold) / release, 0, 1))
    return e


def ring_out(y, part=0.3, most=0.5):
    """Étouffe la fin d'une note qui sonnerait encore : sans ça, elle s'arrête net et ça claque."""
    k = min(len(y), n_(min(len(y) / SR * part, most)))
    y[len(y) - k:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k))
    return y


def fade(x, fin=0.003, fout=0.02):
    x = x.copy()
    a, b = min(n_(fin), len(x)), min(n_(fout), len(x))
    ra, rb = np.linspace(0, 1, a), np.linspace(1, 0, b)
    if x.ndim == 2:
        ra, rb = ra[:, None], rb[:, None]
    x[:a] *= ra
    x[-b:] *= rb
    return x


# ---------------------------------------------------------------- pose et mélange

def stereo(x, pan=0.0):
    if x.ndim == 2:
        return x
    a = (pan + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], axis=1) * np.sqrt(2)


def put(dest, x, at=0.0, gain=1.0, pan=0.0, wrap=False):
    """Pose x dans dest à l'instant `at`. wrap : ce qui dépasse la fin revient au début (boucles sans couture)."""
    x = stereo(x, pan) * gain
    i = int(round(at * SR))
    n = len(dest)
    if wrap:
        np.add.at(dest, (i + np.arange(len(x))) % n, x)
    else:
        j = min(n, i + len(x))
        if j > i >= 0:
            dest[i:j] += x[: j - i]
    return dest


def loopify(x, cross=1.5):
    """Rend un son continu bouclable : la fin fond dans le début. Rend len(x) - cross."""
    c = n_(cross)
    w = np.linspace(0, 1, c)
    a, b = np.sqrt(1 - w), np.sqrt(w)
    if x.ndim == 2:
        a, b = a[:, None], b[:, None]
    out = x[: len(x) - c].copy()
    out[:c] = x[:c] * b + x[len(x) - c:] * a
    return out


def delay(x, time, feedback=0.4, taps=6, ping=True, damp=3500):
    """Écho. ping : il rebondit de gauche à droite."""
    x = stereo(x)
    d = n_(time)
    out = np.zeros((len(x) + d * taps, 2))
    out[: len(x)] += x
    echo = x
    for k in range(1, taps + 1):
        echo = lp(echo, damp, 1) * feedback
        e = echo
        if ping:
            m = e.mean(axis=1)
            e = np.stack([m * (1.6 if k % 2 else 0.4), m * (0.4 if k % 2 else 1.6)], axis=1)
        out[d * k: d * k + len(x)] += e
    return out


# ---------------------------------------------------------------- réverbération

def make_ir(rt60, seed, predelay=0.012, bright=7000.0, damp=0.45):
    """Une salle (ou une cour) tirée au hasard : du bruit qui s'éteint, les aigus plus vite que les graves."""
    rng = np.random.default_rng(seed)
    n = n_(rt60 * 1.25)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for ch in range(2):
        nz = rng.standard_normal(n)
        lo = lp(nz, bright * 0.2)
        hi = lp(nz, bright) - lo
        ir = hi * 10 ** (-3 * t / (rt60 * damp)) + lo * 10 ** (-3 * t / rt60)
        out[:, ch] = hp(ir, 160)
    out[: n_(0.004)] *= np.linspace(0, 1, n_(0.004))[:, None]
    out = np.concatenate([np.zeros((n_(predelay), 2)), out])
    return out / np.sqrt(np.sum(out ** 2, axis=0)).mean()


def reverb(x, ir, wet=0.25, wrap=False):
    x = stereo(x)
    n = len(x) + len(ir) - 1
    out = np.zeros((n, 2))
    out[: len(x)] += x
    feed = np.stack([0.75 * x[:, 0] + 0.25 * x[:, 1], 0.25 * x[:, 0] + 0.75 * x[:, 1]], axis=1)
    for ch in range(2):
        out[:, ch] += signal.fftconvolve(feed[:, ch], ir[:, ch]) * wet
    if wrap:
        folded = np.zeros((len(x), 2))
        np.add.at(folded, np.arange(n) % len(x), out)
        return folded
    return out


# ---------------------------------------------------------------- instruments

def modal(dur, partials, seed=0, attack=0.0004):
    """Un objet frappé : une somme de sinus qui s'éteignent. partials : (fréquence, durée de vie, force)."""
    rng = np.random.default_rng(seed)
    t = tt(dur)
    y = np.zeros(len(t))
    for f, tau, a in partials:
        if f < SR * 0.45:
            y += a * np.exp(-t / tau) * np.sin(TAU * f * t + rng.uniform(0, 0.6))
    return ring_out(y * np.minimum(1.0, t / attack), 0.1, 0.03)


def click(dur, seed, f_lo=1500, f_hi=6000, tau=0.003):
    """Le petit choc du début d'un coup."""
    x = white(dur, seed) * perc(dur, tau, 0.0003)
    return lp(hp(x, f_lo), f_hi)


def pluck(freq, dur, seed, bright=0.5, t60=2.5, pos=0.2, hard=0.6):
    """Corde pincée (Karplus-Strong accordé). bright : 0 sombre, 1 clair. hard : dureté du doigt ou du plectre."""
    rng = np.random.default_rng(seed)
    n = n_(dur)
    period = SR / freq
    s = 0.5 - 0.42 * np.clip(bright, 0, 1)
    g = 10 ** (-3 / (freq * t60))
    N = int(np.floor(period - s - 0.1))
    d = period - s - N
    C = (1 - d) / (1 + d)
    a = np.zeros(N + 3)
    a[0] = 1.0
    a[1] += C
    a[N: N + 3] -= g * np.array([(1 - s) * C, (1 - s) + s * C, s])
    exc = np.zeros(n)
    burst = rng.uniform(-1, 1, N)
    burst = lp(np.concatenate([burst, burst]), 800 + 9000 * hard, 1)[N:]
    burst -= burst.mean()
    exc[:N] = burst
    k = max(1, int(N * pos))
    exc[k: k + N] -= burst * 0.9
    y = signal.lfilter([1.0, C], a, exc)
    y = hp(y, 45)
    return ring_out(y / (np.max(np.abs(y)) + 1e-12))


def bell(freq, dur, ratios, taus, amps, seed=0, beat=0.0, attack=0.0015):
    """Bronze frappé. beat : battement lent (Hz) qui fait vivre la note."""
    rng = np.random.default_rng(seed)
    t = tt(dur)
    y = np.zeros(len(t))
    for r, tau, a in zip(ratios, taus, amps):
        f = freq * r
        if f < SR * 0.45:
            y += a * np.exp(-t / tau) * np.sin(TAU * f * t + rng.uniform(0, TAU))
            if beat:
                y += 0.6 * a * np.exp(-t / tau) * np.sin(TAU * (f + beat * rng.uniform(0.6, 1.4)) * t + rng.uniform(0, TAU))
    return ring_out(y * np.minimum(1.0, t / attack))


def saw(freq, dur=None, seed=0, voices=1, detune=0.0):
    """Dent de scie, seule ou en chœur désaccordé (detune en cents). freq peut être une courbe."""
    rng = np.random.default_rng(seed)
    f = _freq(freq, dur)
    y = np.zeros(len(f))
    for v in range(voices):
        cents = 0.0 if voices == 1 else detune * (2 * v / (voices - 1) - 1)
        ph = np.cumsum(f * 2 ** (cents / 1200)) / SR + rng.uniform(0, 1)
        y += 2 * (ph % 1.0) - 1
    return y / voices


def sine(freq, dur=None, phase=0.0):
    return np.sin(TAU * np.cumsum(_freq(freq, dur)) / SR + phase)


def glide(f0, f1, dur, curve=1.0):
    """Une fréquence qui glisse de f0 à f1 (en hauteur, pas en hertz)."""
    k = np.linspace(0, 1, n_(dur)) ** curve
    return f0 * (f1 / f0) ** k


def curve(*parts, dur=None):
    """Plusieurs glissés bout à bout : (f0, f1, durée). dur : la longueur exacte voulue."""
    y = np.concatenate([glide(a, b, d) for a, b, d in parts])
    return fit(y, n_(dur)) if dur else y


def horn(freqs, seed=0, harmonics=18):
    """Corne : plus elle souffle fort, plus elle brille. freqs : la courbe de hauteur."""
    f = np.asarray(freqs, dtype=float)
    n = len(f)
    dur = n / SR
    t = np.arange(n) / SR
    f = f * (1 + 0.004 * np.sin(TAU * 5.2 * t) * np.clip((t - 0.5) / 0.6, 0, 1))
    ph = TAU * np.cumsum(f) / SR
    e = fit(swell(dur, 0.09, 0.35, dur - 0.09 - 0.35), n)
    y = np.zeros(n)
    for k in range(1, harmonics + 1):
        roll = k ** -(2.3 - 1.25 * e)
        formant = 0.35 + np.exp(-((k * f - 950) / 600) ** 2)
        y += roll * formant * np.sin(k * ph)
    breath = fit(bp(white(dur, seed), 1400, 0.8), n) * 0.02
    return (y + breath) * e


def wind(dur, seed, bands, gust=0.25, floor=0.25, roof=3500.0):
    """Vent : des bandes de bruit qui enflent chacune à leur rythme. bands : (fréquence, force). roof : au-dessus, plus rien."""
    y = np.zeros(n_(dur))
    for i, (f, a) in enumerate(bands):
        band = bp(bp(colored(dur, seed + i * 7, -3), f, 1.1), f, 1.1)
        y += band / np.abs(band).max() * wander(dur, seed + 100 + i * 13, gust, floor, 1.0) * a
    return lp(y, roof, 2) * wander(dur, seed + 999, gust * 0.6, 0.55, 1.0)


# ---------------------------------------------------------------- niveaux

def _kweight(x):
    out = x
    for kind, f0, q, gdb in (("shelf", 1681.974450955533, 0.7071752369554196, 3.999843853973347),
                             ("hp", 38.13547087602444, 0.5003270373238773, 0.0)):
        w0 = TAU * f0 / SR
        alpha = np.sin(w0) / (2 * q)
        c = np.cos(w0)
        if kind == "shelf":
            A = 10 ** (gdb / 40)
            b = [A * ((A + 1) + (A - 1) * c + 2 * np.sqrt(A) * alpha), -2 * A * ((A - 1) + (A + 1) * c),
                 A * ((A + 1) + (A - 1) * c - 2 * np.sqrt(A) * alpha)]
            a = [(A + 1) - (A - 1) * c + 2 * np.sqrt(A) * alpha, 2 * ((A - 1) - (A + 1) * c),
                 (A + 1) - (A - 1) * c - 2 * np.sqrt(A) * alpha]
        else:
            b = [(1 + c) / 2, -(1 + c), (1 + c) / 2]
            a = [1 + alpha, -2 * c, 1 - alpha]
        out = signal.lfilter(np.array(b) / a[0], np.array(a) / a[0], out, axis=0)
    return out


def loudness(x, momentary=False):
    """Volume ressenti en LUFS (BS.1770, sans porte). momentary : la fenêtre de 0,4 s la plus forte, pour les sons courts."""
    k = _kweight(stereo(x)) ** 2
    if momentary:
        w = n_(0.4)
        if len(k) < w:
            k = np.concatenate([k, np.zeros((w - len(k), 2))])
        c = np.cumsum(np.concatenate([np.zeros((1, 2)), k]), axis=0)
        ms = ((c[w:] - c[:-w]) / w).sum(axis=1).max()
    else:
        ms = k.mean(axis=0).sum()
    return -0.691 + 10 * np.log10(ms + 1e-12)


def soften(x, ceiling=0.89):
    """Arrondit ce qui dépasse le plafond, sans toucher au reste."""
    knee = ceiling * 0.7
    a = np.abs(x)
    over = a > knee
    y = x.copy()
    y[over] = np.sign(x[over]) * (knee + (ceiling - knee) * np.tanh((a[over] - knee) / (ceiling - knee)))
    return y
