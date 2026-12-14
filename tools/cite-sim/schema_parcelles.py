"""Les parcelles vues de haut, en SVG, pour comparer les plans (essai du 14 décembre) : python schema_parcelles.py <sims> <sortie>

Tourné comme la vue d'accueil (le joueur en bas). En rouge : là où l'emprise d'un bâtiment mord sur une rue.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import plans  # noqa: E402
import eventail as ev  # noqa: E402

CELL = plans.CELL
Y = plans.HOME_YAW
T = (math.sin(Y), math.cos(Y))
R = (math.cos(Y), -math.sin(Y))
S = 11.0      # pixels par mètre : recalculé pour chaque schéma (draw), la ville remplit le cadre
SIZE = 640
FILLS = {"house": "#c98a62", "brickHouse": "#b0623f", "villa": "#e6d2ae", "palace": "#f4ecdc", "sawmill": "#8a6a4c",
         "brickworks": "#9a7257", "quarry": "#b9b3a6", "garden": "#9ea67c"}
WIDTH = {2: plans.W_AVENUE, 1: plans.W_STREET, 0: plans.W_LANE}


def px(x, z):
    return (SIZE / 2 + (x * R[0] + z * R[1]) * S, SIZE / 2 + (x * T[0] + z * T[1]) * S)


def poly(points, **kw):
    pts = " ".join(f"{a:.1f},{b:.1f}" for a, b in (px(x, z) for x, z in points))
    attrs = " ".join(f'{k.replace("_", "-")}="{v}"' for k, v in kw.items())
    return f'<polygon points="{pts}" {attrs}/>'


def sector(r0, r1, a0, a1, n=6):
    out = [(r0 * math.cos(a0 + (a1 - a0) * k / n), r0 * math.sin(a0 + (a1 - a0) * k / n)) for k in range(n + 1)]
    out += [(r1 * math.cos(a1 - (a1 - a0) * k / n), r1 * math.sin(a1 - (a1 - a0) * k / n)) for k in range(n + 1)]
    return out


def dist_seg(p, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    L2 = dx * dx + dz * dz
    t = 0.0 if L2 == 0 else max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / L2))
    return math.hypot(p[0] - a[0] - dx * t, p[1] - a[1] - dz * t)


def draw(name, wall, square, streets, lots, buildings, out):
    """streets : [(a, b, classe)] en mètres ; lots : polygones libres ; buildings : [(polygone, type, état)]."""
    global S
    S = (SIZE / 2 - 10) / (wall * ((math.cos(Y) + math.sin(Y)) if square else 1.0))
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {SIZE} {SIZE}" width="{SIZE}" height="{SIZE}">',
         f'<rect width="{SIZE}" height="{SIZE}" fill="#1b2236"/>']
    c = px(0, 0)
    if square:
        s.append(poly([(wall, wall), (-wall, wall), (-wall, -wall), (wall, -wall)], fill="#dcbd88", stroke="#8b6a45", stroke_width=4))
    else:
        s.append(f'<circle cx="{c[0]}" cy="{c[1]}" r="{wall * S:.1f}" fill="#dcbd88" stroke="#8b6a45" stroke-width="4"/>')
    for lot in lots:
        s.append(poly(lot, fill="#e7cfa0", stroke="#b89a66", stroke_width=0.8))
    for (a, b, cls) in streets:
        pa, pb = px(*a), px(*b)
        s.append(f'<line x1="{pa[0]:.1f}" y1="{pa[1]:.1f}" x2="{pb[0]:.1f}" y2="{pb[1]:.1f}" stroke="#f6ead2" '
                 f'stroke-width="{2 * WIDTH[cls] * S:.1f}" stroke-linecap="round"/>')
    s.append(f'<circle cx="{c[0]}" cy="{c[1]}" r="{9.0 * S:.1f}" fill="#f1e2c6"/>')
    s.append(f'<circle cx="{c[0]}" cy="{c[1]}" r="{4.8 * S:.1f}" fill="#b9794f"/>')
    bites = []
    for (pts, t, state) in buildings:
        fill = FILLS.get(t, "#c98a62")
        if state == "ruin":
            s.append(poly(pts, fill="#8d8478", stroke="#5e554b", stroke_width=1))
        elif state == "site":
            s.append(poly(pts, fill="none", stroke="#6f5234", stroke_width=1.6, stroke_dasharray="4 3"))
        else:
            s.append(poly(pts, fill=fill, stroke="#5e4630", stroke_width=1))
        # Où l'emprise mord sur une rue : on échantillonne le polygone.
        xs = [p[0] for p in pts]
        zs = [p[1] for p in pts]
        step = 0.25
        x = min(xs)
        while x <= max(xs):
            z = min(zs)
            while z <= max(zs):
                if inside((x, z), pts) and any(dist_seg((x, z), a, b) < WIDTH[cls] for (a, b, cls) in streets
                                               if abs(a[0] - x) < 6 and abs(a[1] - z) < 6):
                    bites.append((x, z))
                z += step
            x += step
    for (x, z) in bites:
        p = px(x, z)
        s.append(f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="3.4" fill="#e8402c"/>')
    s.append("</svg>")
    open(out, "w", encoding="utf-8").write("\n".join(s))
    return len(bites)


def inside(p, pts):
    n = len(pts)
    odd = False
    for k in range(n):
        a, b = pts[k], pts[(k + 1) % n]
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < a[0] + (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]):
            odd = not odd
    return odd


def shrink(pts, k=0.9):
    cx = sum(p[0] for p in pts) / len(pts)
    cz = sum(p[1] for p in pts) / len(pts)
    return [(cx + (p[0] - cx) * k, cz + (p[1] - cz) * k) for p in pts]


def grid_city(d, plan_name, square):
    r = d["radius"]
    p = plans.make(plan_name, 1, 24)
    wall = (r + 0.78) * CELL
    far = (lambda x, z: max(abs(x), abs(z))) if square else math.hypot
    streets = [(p.nodes[a], p.nodes[b], cls) for (a, b, cls) in p.edges
               if far(*p.nodes[a]) <= wall - 0.3 and far(*p.nodes[b]) <= wall - 0.3]
    occ = set((b["i"] + a, b["j"] + c) for b in d["buildings"] for a in range(b["w"]) for c in range(b["d"]))
    inz = (lambda i, j: max(abs(i), abs(j)) <= r) if square else (lambda i, j: i * i + j * j <= r * r)
    cell = lambda i, j, w=1, dd=1: [((i - 0.5) * CELL, (j - 0.5) * CELL), ((i + w - 0.5) * CELL, (j - 0.5) * CELL),
                                     ((i + w - 0.5) * CELL, (j + dd - 0.5) * CELL), ((i - 0.5) * CELL, (j + dd - 0.5) * CELL)]
    lots = [cell(i, j) for i in range(-r, r + 1) for j in range(-r, r + 1)
            if inz(i, j) and p.buildable(i, j) and (i, j) not in occ]
    blds = [(shrink(cell(b["i"], b["j"], b["w"], b["d"]), 0.92), b["type"], b["state"]) for b in d["buildings"]]
    return wall, streets, lots, blds


def fan_city(d):
    fan = ev.Fan(int(d.get("seed", 1)) % 100000)
    for b in sorted(d["buildings"], key=lambda v: v["id"]):
        fan.place(b)
    keep = plans.Plan.active_edges
    plans.Plan.active_edges = lambda self, occ, r_wall: range(len(self.edges))
    try:
        plan = fan.plan()
    finally:
        plans.Plan.active_edges = keep
    wall = plan["wall"]
    streets = [((e[0], e[1]), (e[2], e[3]), e[5]) for e in plan["edges"] if math.hypot(e[0], e[1]) <= wall and math.hypot(e[2], e[3]) <= wall]
    lots, blds, seen = [], [], set()
    for band in fan.bands:
        for s, (a0, da, n) in enumerate(band.blocks):
            for row in (0, 1):
                r0 = band.rows[row] - ev.ROW / 2
                for k in range(n):
                    if (band.q, s, row, k) not in fan.occ:
                        lots.append(sector(r0, r0 + ev.ROW, a0 + k * da, a0 + (k + 1) * da, 3))
    for o in fan.out:
        q, s, row, k = o["lot"]
        band = fan.bands[q]
        a0, da, _ = band.blocks[s]
        r0 = band.r_in if row < 0 else band.rows[row] - ev.ROW / 2
        r1 = band.r_in + 2 * ev.ROW if row < 0 else r0 + ev.ROW
        pad = 0.1
        blds.append((sector(r0 + pad, r1 - pad, a0 + k * da + pad / band.r_mid, a0 + (k + o["w"]) * da - pad / band.r_mid, 6), o["type"], o["state"]))
    return wall, streets, lots, blds


if __name__ == "__main__":
    sims, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    for who in sys.argv[3:] or ["thomas-j365"]:
        load = lambda n: json.load(open(os.path.join(sims, f"{n}-{who}.json"), encoding="utf-8"))
        for name, plan_name, square in [("rond", "rond", False), ("carre-rond", "carre-rond", False), ("enceinte", "carre-rond", True)]:
            wall, streets, lots, blds = grid_city(load(name), plan_name, square)
            n = draw(name, wall, square, streets, lots, blds, os.path.join(out, f"schema-{name}-{who}.svg"))
            print(name, who, "morsures", n)
        wall, streets, lots, blds = fan_city(load("rond"))
        n = draw("eventail", wall, False, streets, lots, blds, os.path.join(out, f"schema-eventail-{who}.svg"))
        print("eventail", who, "morsures", n)
