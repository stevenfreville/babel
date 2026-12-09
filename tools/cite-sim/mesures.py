"""Mesures d'harmonie des cités simulées (sims/*.json) : python mesures.py sims"""
import json
import math
import os
import sys

HOME_YAW = 0.62
T = (math.sin(HOME_YAW), math.cos(HOME_YAW))
R = (math.cos(HOME_YAW), -math.sin(HOME_YAW))
FAM = {"house": "logis", "brickHouse": "logis", "villa": "riche", "palace": "riche",
       "sawmill": "prod", "brickworks": "prod", "quarry": "prod"}
CELL = 2.5


def measure(d):
    bs = d["buildings"]
    occ = {}
    for b in bs:
        for a in range(b["w"]):
            for c in range(b["d"]):
                occ[(b["i"] + a, b["j"] + c)] = b
    tower = {(i, j) for i in range(-2, 3) for j in range(-2, 3)}
    rmax = max(math.hypot(i, j) for i, j in occ)
    ring = [(i, j) for i in range(-20, 21) for j in range(-20, 21)
            if math.hypot(i, j) <= rmax and (i, j) not in tower]
    zone = [(i, j) for i in range(-20, 21) for j in range(-20, 21)
            if i * i + j * j <= d["radius"] ** 2 and (i, j) not in tower]
    holes = 0
    for c in ring:
        if c in occ:
            continue
        n = sum((c[0] + a, c[1] + b) in occ for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b)
        if n >= 3:
            holes += 1
    types = {}
    for b in bs:
        if b["state"] == "built":
            types[b["type"]] = types.get(b["type"], 0) + 1
    nb = sum(types.values())
    h = -sum(v / nb * math.log(v / nb) for v in types.values()) if nb else 0
    even = h / math.log(len(types)) if len(types) > 1 else 0
    # Caché derrière la tour, vu de l'accueil : derrière (vers -T) et dans sa largeur.
    hidden = 0
    for b in bs:
        x = b["i"] + (b["w"] - 1) / 2
        z = b["j"] + (b["d"] - 1) / 2
        if x * T[0] + z * T[1] < -1 and abs(x * R[0] + z * R[1]) < 2.6:
            hidden += 1
    # Voisins de la même famille (cohésion des quartiers).
    same = tot = 0
    for b in bs:
        for o in bs:
            if o is b:
                continue
            if abs(o["i"] - b["i"]) <= 2 and abs(o["j"] - b["j"]) <= 2:
                tot += 1
                same += FAM[o["type"]] == FAM[b["type"]]
    tower_h = d["floors"] * 1.7 + 4.0
    city_w = (rmax + 0.5) * 2 * CELL
    return {
        "batiments": len(bs),
        "remplissage_zone": round(len(occ) / len(zone), 2),
        "densite_anneau": round(len(occ) / max(1, len(ring)), 2),
        "trous": holes,
        "types": len(types),
        "regularite_types": round(even, 2),
        "type_dominant": max(types.items(), key=lambda kv: kv[1])[0] if types else "",
        "part_dominant": round(max(types.values()) / nb, 2) if nb else 0,
        "caches_derriere_tour": hidden,
        "meme_famille_voisins": round(same / tot, 2) if tot else 0,
        "tour_sur_ville": round(tower_h / city_w, 2),
        "rayon_ville_cases": round(rmax, 1),
    }


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    folder = sys.argv[1]
    idx = json.load(open(os.path.join(folder, "index.json"), encoding="utf-8"))
    for e in idx:
        d = json.load(open(os.path.join(folder, e["name"] + ".json"), encoding="utf-8"))
        e["mesures"] = measure(d)
        m = e["mesures"]
        print(f'{e["name"]:24s} pop {e["pop"]:5d} {e["tier"]:7s} et.{e["floors"]:3d} | '
              + " ".join(f"{k}={v}" for k, v in m.items()))
    json.dump(idx, open(os.path.join(folder, "index.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
