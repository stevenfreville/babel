"""Les vitrines de Babylone émaillée : les bâtiments en rang près de la tour, pour les juger côte à côte.

python tools/da-batiments/vitrine_babylone.py <dossier_sortie>
  ->  babylone-logis.json (toute la gamme ; -petits et -grands : ses deux moitiés), babylone-ateliers.json,
      babylone-ruines.json,
      babylone-maisons.json et babylone-palais.json (le pilote : trois fois le même, voir babylone.py --noms)
Le champ « v » force le modèle, « m » le miroir.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "cite-sim"))
import plans  # noqa: E402

SAMPLE = json.load(open(os.path.join(HERE, "..", "..", "game", "kingdom_sample.json"), encoding="utf-8"))


def city(rows, floors=20, emb=5, radius=11):
    plan = plans.make("carre")
    b = []
    for k, (t, i, j, w, d, v, etat) in enumerate(rows):
        o = {"id": k + 1, "type": t, "i": i, "j": j, "w": w, "d": d, "state": etat, "door": [0, 1], "v": v, "m": 0}
        if etat == "ruin":
            o["struck"] = "quake"
        b.append(o)
    occ = set((o["i"] + a, o["j"] + c) for o in b for a in range(o["w"]) for c in range(o["d"]))
    return {"seed": SAMPLE["seed"], "radius": radius, "creek": SAMPLE["creek"], "floors": floors, "floorSite": None,
            "floorTag": None, "buildings": b, "embellish": emb, "plan": plan.data(occ, radius)}


out = sys.argv[1]
os.makedirs(out, exist_ok=True)
B = "built"
maisons = [("house", i, 5, 1, 1, v, B) for i, v in ((-1, 0), (0, 1), (1, 2))]
palais = [("palace", i, 7, 2, 2, v, B) for i, v in ((-4, 0), (-1, 1), (2, 2))]
# Toute la gamme, du plus humble au plus riche : trois maisons, deux maisons de brique, deux villas, trois palais.
logis = [("house", 1, 5, 1, 1, 0, B), ("house", 2, 5, 1, 1, 1, B), ("house", 3, 5, 1, 1, 2, B),
         ("brickHouse", -1, 5, 1, 1, 0, B), ("brickHouse", -2, 5, 1, 1, 1, B),
         ("villa", 1, 7, 2, 2, 0, B), ("villa", 3, 7, 2, 2, 1, B),
         ("palace", -2, 7, 2, 2, 0, B), ("palace", -4, 7, 2, 2, 1, B), ("palace", -7, 7, 2, 2, 2, B)]
ateliers = [("sawmill", 1, 5, 2, 1, 0, B), ("brickworks", -2, 5, 2, 1, 0, B), ("garden", 4, 5, 1, 1, 0, B), ("garden", -4, 5, 1, 1, 2, B),
            ("quarry", -1, 7, 3, 2, 0, B)]
ruines = [("house", 1, 5, 1, 1, 0, "ruin"), ("brickHouse", -1, 5, 1, 1, 0, "ruin"), ("villa", 1, 7, 2, 2, 0, "ruin"),
          ("palace", -2, 7, 2, 2, 0, "ruin"), ("garden", 3, 5, 1, 1, 0, "ruin"), ("sawmill", -3, 5, 2, 1, 0, "ruin")]
petits = [q for q in logis if q[0] in ("house", "brickHouse")]
grands = [q for q in logis if q[0] in ("villa", "palace")]
for name, rows in (("babylone-maisons", maisons), ("babylone-palais", palais), ("babylone-logis", logis),
                   ("babylone-petits", petits), ("babylone-grands", grands),
                   ("babylone-ateliers", ateliers), ("babylone-ruines", ruines)):
    json.dump(city(rows), open(os.path.join(out, name + ".json"), "w", encoding="utf-8"))
print("ok")
