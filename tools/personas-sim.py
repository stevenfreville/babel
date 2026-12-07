"""Trois utilisateurs types de Scroll Kingdom, simulés sur un an (docs/temps-ecran.md, section « Trois joueurs »).

Lancer depuis la racine du dépôt : python tools/personas-sim.py
Reprend les règles de tools/rythme-sim.py (bâtiments, paliers, dégâts), mais chaque profil a ses propres
horaires de focus, ses sessions interrompues, sa limite et son usage des applis suivies, qui peut baisser
avec le temps. Ce sont des estimations, pas des mesures.
"""
import importlib.util
import math
import os
import random
import statistics
import sys

_spec = importlib.util.spec_from_file_location("rs", os.path.join(os.path.dirname(__file__), "rythme-sim.py"))
rs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rs)


def glide(start, end, day, tau):
    """Passe de start à end en douceur : environ les deux tiers du chemin au bout de tau jours."""
    return end + (start - end) * math.exp(-day / tau)


PERSONAS = {
    "lea": {
        "nom": "Léa, 22 ans, étudiante",
        "resume": "Scrolle beaucoup (environ 3 h par jour avant l'appli), veut décrocher. Peu de focus, souvent interrompu au début.",
        "limite": 90,  # minutes par jour sur les applis suivies
        # sessions : (heure, minutes, probabilité de la faire), par jour de semaine (0 = lundi)
        "focus": {d: [(14, 30, 0.7)] for d in range(5)} | {5: [(11, 25, 0.4)], 6: [(11, 25, 0.4)]},
        "interruption": (0.30, 0.10, 45),  # part des sessions coupées : au début, au bout, vitesse (jours)
        "jours_depasse": (5.0, 2.0, 45),  # jours par semaine au-dessus de la limite
        "depassement": (55, 20, 45),  # minutes au-dessus, en moyenne
    },
    "thomas": {
        "nom": "Thomas, 34 ans, salarié",
        "resume": "Usage moyen, limite d'1 h qu'il dépasse deux soirs par semaine. Focus le matin au bureau et un peu le soir.",
        "limite": 60,
        "focus": {d: [(9, 45, 0.85), (21, 25, 0.5)] for d in range(5)} | {5: [(10, 25, 0.5)], 6: []},
        "interruption": (0.10, 0.08, 60),
        "jours_depasse": (2.0, 2.0, 60),
        "depassement": (25, 25, 60),
    },
    "sophie": {
        "nom": "Sophie, 41 ans, freelance",
        "resume": "Très concentrée : longs blocs de travail en focus, limite stricte de 45 min, dépasse rarement.",
        "limite": 45,
        "focus": {d: [(9, 120, 0.9), (14, 60, 0.7)] for d in range(5)} | {5: [(10, 60, 0.5)], 6: [(10, 60, 0.3)]},
        "interruption": (0.03, 0.02, 60),
        "jours_depasse": (0.5, 0.5, 60),
        "depassement": (15, 15, 60),
    },
}
SNAP_DAYS = (7, 30, 365)
def run(seed, p, days=365):
    rng = random.Random(seed)
    k = rs.Kingdom(rng)
    snaps, focus_min, apps_min, calamites, blocages, apps_window = {}, 0, 0, 0, 0, []
    for day in range(days):
        wd = day % 7
        p_int = glide(*p["interruption"][:2], day, p["interruption"][2])
        over_days = glide(*p["jours_depasse"][:2], day, p["jours_depasse"][2])
        over_mean = glide(*p["depassement"][:2], day, p["depassement"][2])
        sessions = {h: (m, prob) for h, m, prob in p["focus"].get(wd, [])}
        for hour in range(24):
            k.income(1)
            if hour in sessions:
                mins, prob = sessions[hour]
                if rng.random() < prob:
                    if rng.random() < p_int:
                        mins = int(mins * rng.uniform(0.3, 0.7))  # appli bloquée ouverte : la session s'arrête
                    k.focus(mins)
                    focus_min += mins
            if hour == 22:
                if rng.random() < over_days / 7:
                    over = max(0, rng.gauss(over_mean, over_mean * 0.4))
                    n, over, blocked = rs.bad_evening(k, rng, int(over))
                    calamites += n
                    blocages += blocked
                    focus_min += rs.BLOCK_MIN if blocked else 0
                    used = p["limite"] + over
                else:
                    used = p["limite"] * rng.uniform(0.6, 0.98)
                apps_min += used
                apps_window.append(used)
        if day + 1 in SNAP_DAYS:
            last = apps_window[-7:] if day + 1 == 7 else apps_window[-30:]
            snaps[day + 1] = {
                "pop": k.pop(), "tier": rs.TIER_NAMES[k.tier], "floors": k.floors,
                "built": {b: n for b, n in k.built.items() if n}, "ruins": sum(k.ruins.values()),
                "focus_h": focus_min / 60, "focus_jour": focus_min / (day + 1),
                "apps_jour": sum(last) / len(last), "calamites": calamites, "blocages": blocages, "etages_perdus": k.floors_lost,
            }
    return snaps


def fmt_min(m):
    m = int(round(m))
    return f"{m // 60} h {m % 60:02d}" if m >= 60 else f"{m} min"


def main():
    for key, p in PERSONAS.items():
        runs = [run(s, p) for s in range(1, 41)]
        print(f"\n== {p['nom']} : {p['resume']}")
        for d in SNAP_DAYS:
            snaps = [r[d] for r in runs]
            mid = sorted(snaps, key=lambda s: s["pop"])[len(snaps) // 2]
            med = lambda f: statistics.median(s[f] for s in snaps)
            print(f"  jour {d:3d} : {med('pop'):5.0f} habitants ({mid['tier']}), tour {med('floors'):3.0f} étages, "
                  f"{med('ruins'):2.0f} ruines | focus {fmt_min(med('focus_jour'))}/jour ({med('focus_h'):.0f} h en tout), "
                  f"applis {fmt_min(med('apps_jour'))}/jour, {med('calamites'):.0f} calamités, {med('blocages'):.0f} blocages, "
                  f"{med('etages_perdus'):.0f} étages perdus")
            print(f"            bâtiments (partie médiane) : {mid['built']}")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
