"""La vitrine des variantes : chaque modèle une fois, en rang sur une rue du plan carré, pour les juger côte à côte.

python tools/cite-sim/vitrine.py <dossier_sortie>   ->  vitrine-maisons.json, vitrine-grandes.json, vitrine-jardins.json
Les champs « v » (variante) et « m » (miroir) forcent ce que la copie du jeu tire sinon de l'id.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import plans  # noqa: E402

SAMPLE = json.load(open(os.path.join(HERE, "..", "..", "game", "kingdom_sample.json"), encoding="utf-8"))


def city(rows, floors=20, emb=5, radius=11):
    plan = plans.make("carre")
    b = []
    for (t, i, j, w, d, v, m) in rows:
        b.append({"id": len(b) + 1, "type": t, "i": i, "j": j, "w": w, "d": d, "state": "built", "door": [0, 1], "v": v, "m": m})
    occ = set((o["i"] + a, o["j"] + c) for o in b for a in range(o["w"]) for c in range(o["d"]))
    return {"seed": SAMPLE["seed"], "radius": radius, "creek": SAMPLE["creek"], "floors": floors, "floorSite": None,
            "floorTag": None, "buildings": b, "embellish": emb, "plan": plan.data(occ, radius)}


out = sys.argv[1]
maisons = [("house", 1, 5, 1, 1, 0, 0), ("house", 2, 5, 1, 1, 1, 0), ("house", 3, 5, 1, 1, 2, 0), ("house", 4, 5, 1, 1, 0, 1), ("house", 5, 5, 1, 1, 2, 1),
           ("brickHouse", -1, 5, 1, 1, 0, 0), ("brickHouse", -2, 5, 1, 1, 1, 0), ("brickHouse", -3, 5, 1, 1, 0, 1), ("brickHouse", -4, 5, 1, 1, 1, 1),
           ("house", -5, 5, 1, 1, 1, 1)]
grandes = [("villa", 1, 7, 2, 2, 0, 0), ("villa", 3, 7, 2, 2, 1, 0), ("villa", 6, 7, 2, 2, 1, 1),
           ("palace", -2, 7, 2, 2, 0, 0), ("palace", -4, 7, 2, 2, 1, 0), ("palace", -7, 7, 2, 2, 2, 0)]
jardins = [("garden", 1, 5, 1, 1, 0, 0), ("garden", 2, 5, 1, 1, 1, 0), ("garden", 3, 5, 1, 1, 2, 0), ("garden", 4, 5, 1, 1, 3, 0)]
for name, rows in [("vitrine-maisons", maisons), ("vitrine-grandes", grandes), ("vitrine-jardins", jardins), ("vitrine-tout", maisons + grandes)]:
    json.dump(city(rows), open(os.path.join(out, name + ".json"), "w", encoding="utf-8"))
print("ok")
