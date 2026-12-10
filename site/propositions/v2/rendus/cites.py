"""Une même cité, dessinée à la main, à cinq moments de sa tour. Tout respecte les règles du jeu (emprises,
zone ronde, améliorations sur place) : un joueur pourrait poser exactement celle-ci.

python cites.py <sortie>
Le plan : des îlots de 2 x 2 cases, une rue d'une case entre eux, deux grandes avenues sur les axes.
"""
import json, math, os, sys

OUT = sys.argv[1]
REPO = "C:/Users/Steven-PC/WebstormProjects/calamities"
S = json.load(open(f"{REPO}/game/kingdom_sample.json", encoding="utf-8"))
EMB = [3, 6, 10, 15, 20, 30, 45, 60, 80, 100]
W = {"sawmill": (2, 1), "brickworks": (2, 1), "villa": (2, 2), "palace": (2, 2), "quarry": (3, 2)}

# Un îlot : son coin, puis ce qu'il contient à chaque étape (0 village, 1 bourg, 2 ville, 3 empire, 4 cent étages).
# V villa, P palais ; sinon quatre lettres pour (0,0) (1,0) (0,1) (1,1) : h maison, b maison de brique, g jardin, . vide
# S scieries, B briqueteries, Q carrière (3 x 2)
PLAN = {
    # devant, face au joueur
    (1, 4):   ["h..g", "bg.b", "V", "P", "P"],
    (4, 1):   ["...h", "b.gb", "V", "P", "P"],
    (4, 4):   ["....", "hg.h", "gbbg", "gbbg", "gggg"],
    (1, 7):   ["....", "hggh", "bhgb", "V", "P"],
    (7, 1):   ["....", "hgg.", "bghb", "V", "P"],
    (4, 7):   ["....", "....", "h.gh", "bbgb", "bgbb"],
    (7, 4):   ["....", "....", "hgh.", "bgbb", "bbgb"],
    (7, 7):   ["....", "....", "....", "hgbh", "bgbb"],
    (1, 10):  ["....", "....", "....", "ghbg", "gbbg"],
    (10, 1):  ["....", "....", "....", "gbhg", "gbbg"],
    (4, 10):  ["....", "....", "....", "h.g.", "bhg."],
    (10, 4):  ["....", "....", "....", "hg..", "bgh."],
    # à gauche de la tour (i < 0, j > 0)
    (-5, 1):  ["h.hg", "hghb", "gbbb", "V", "P"],
    (-2, 4):  ["....", "g..h", "V", "V", "P"],
    (-5, 4):  ["....", "hg.h", "bbgb", "bgbb", "bgbb"],
    (-8, 1):  ["....", "h..g", "hghb", "bbgb", "V"],
    (-2, 7):  ["....", "....", "hg.h", "bghb", "V"],
    (-8, 4):  ["....", "....", "gh.h", "hbgh", "bbgb"],
    (-5, 7):  ["....", "....", "h.hg", "hgbb", "bgbb"],
    (-11, 1): ["....", "....", "....", "g.h.", "hbg."],
    (-2, 10): ["....", "....", "....", "hg.g", "bggb"],
    (-8, 7):  ["....", "....", "....", "g.h.", "hgb."],
    # à droite (i > 0, j < 0)
    (1, -5):  ["h..g", "bh.g", "gbbb", "V", "P"],
    (4, -2):  ["....", "h.g.", "V", "V", "P"],
    (4, -5):  ["....", "gh.h", "bgbb", "bbgb", "bbgb"],
    (1, -8):  ["....", "g.h.", "bhgh", "bgbb", "V"],
    (7, -2):  ["....", "....", "gh.h", "hgbb", "V"],
    (7, -5):  ["....", "....", "h.hg", "bhgb", "bgbb"],
    (4, -8):  ["....", "....", "hgh.", "bbhg", "bbgb"],
    (10, -2): ["....", "....", "....", "g.h.", "bghg"],
    (1, -11): ["....", "....", "....", ".hg.", "gb.h"],
    # derrière : les ateliers
    (-2, -5): ["B", "B", "BB", "BB", "BB"],
    (-5, -2): ["S", "SS", "SS", "SS", "SS"],
    (-5, -5): ["....", "S", "BB", "BB", "BB"],
    (-8, -2): ["....", "....", "SS", "SS", "SS"],
    (-2, -8): ["....", "....", "B", "BB", "BB"],
    (-9, -5): ["....", "....", "....", "Q", "Q"],
    (-5, -8): ["....", "....", "....", "Q", "Q"],
}
KEY = {"h": "house", "b": "brickHouse", "g": "garden"}
VILLAGE = [("house", -3, -1), ("house", -3, 1), ("sawmill", -2, 3), ("brickworks", 1, -3), ("house", 1, 4), ("garden", 2, 4),
           ("house", 4, 1), ("garden", 4, 2), ("house", 3, 3), ("garden", -1, 4), ("house", -4, 2), ("garden", -4, 1),
           ("house", 4, -2), ("garden", 4, -1), ("house", 1, -4), ("garden", 2, -4), ("house", 0, 4), ("garden", -4, -2)]
STAGES = [("village", 3, 5, 0.6), ("bourg", 12, 7, 0.5), ("ville", 32, 10, 0.5), ("empire", 62, 12, 0.5), ("cent", 100, 12, 0.5)]


def build(k):
    name, floors, radius, site = STAGES[k]
    out, occ, n = [], set(), [0]

    def add(t, i, j):
        w, d = W.get(t, (1, 1))
        cells = {(i + a, j + b) for a in range(w) for b in range(d)}
        assert not cells & occ, (t, i, j)
        assert not any(abs(a) <= 2 and abs(b) <= 2 for a, b in cells), (t, i, j)
        if any(a * a + b * b > radius * radius for a, b in cells):
            return
        occ.update(cells)
        n[0] += 1
        out.append({"id": n[0], "type": t, "i": i, "j": j, "w": w, "d": d, "state": "built"})

    if k == 0:
        for t, i, j in VILLAGE: add(t, i, j)
    for (i, j), st in PLAN.items() if k else ():
        s = st[k]
        if s == "V": add("villa", i, j)
        elif s == "P": add("palace", i, j)
        elif s == "Q": add("quarry", i, j)
        elif s[0] in "SB":
            for m, c in enumerate(s):
                add("sawmill" if c == "S" else "brickworks", i, j + m)
        else:
            for m, c in enumerate(s):
                if c != ".": add(KEY[c], i + m % 2, j + m // 2)
    if k >= 2:
        FILL = {2: "g.h.g..", 3: "gbg.hgb", 4: "gbggbgb"}[k]
        kind = {"g": "garden", "h": "house", "b": "brickHouse"}
        m = 0
        for j in range(-11, 12):
            for i in range(-11, 12):
                if i in (0, 6, -6) or j in (0, 6, -6) or math.hypot(i, j) < 4.4 or (i, j) in occ:
                    continue
                if (i < 0 and j < 0) or not (abs(i) in (3, 9) or abs(j) in (3, 9)) or i * i + j * j > (radius - 1) ** 2:
                    continue
                m += 1
                c = FILL[(i * 3 + j * 5) % len(FILL)]
                if c in kind: add(kind[c], i, j)
    pop = {"house": 5, "brickHouse": 12, "villa": 30, "palace": 60}
    p = 5 * floors + sum(pop.get(b["type"], 0) for b in out)
    snap = {"seed": S["seed"], "radius": radius, "creek": S["creek"], "floors": floors, "floorSite": site, "floorTag": None,
            "embellish": sum(floors >= e for e in EMB), "buildings": out}
    print(name, floors, "étages", len(out), "bâtiments", p, "habitants, rempli à", round(len(occ) / (math.pi * radius ** 2 - 25), 2))
    return name, snap


os.makedirs(OUT, exist_ok=True)
for k in range(5):
    name, snap = build(k)
    json.dump(snap, open(f"{OUT}/{name}.json", "w", encoding="utf-8"))
    for f in (3, 7, 10, 15, 20, 30, 45, 60, 80, 100):   # la même, à d'autres hauteurs
        s2 = dict(snap, floors=f, embellish=sum(f >= e for e in EMB))
        json.dump(s2, open(f"{OUT}/{name}-{f}.json", "w", encoding="utf-8"))
