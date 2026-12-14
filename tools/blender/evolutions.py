"""Les niveaux d'atelier (Steven, 14 décembre) : un atelier amélioré change de modèle, comme la maison devient
maison de brique. Niveau 1 : le modèle de la famille (famille.py, babylone.py). Niveau 2 : la brique monte du sol.
Niveau 3 et les suivants : la pierre ivoire. Même emprise, la silhouette grandit. Ni porte bleue, ni émail, ni
toit en terrasse : ce sont toujours des ateliers. Les pièces sont celles de famille.py, les arêtes nettes celles
de babylone.py. Le jeu choisit le modèle dans KingdomView._level_mesh ; docs/da-batiments.md, « Les niveaux d'atelier ».

  blender -b --factory-startup -P tools/blender/evolutions.py [-- --only scierie-2,carriere-3] [--out <dossier>]

Sorties, dans game/models : famille-scierie-2/3 et famille-briqueterie-2/3 (posés comme le modèle du niveau 1, au
cœur du lot), famille-carriere-2/3 (nœuds fosse, tout d'un bloc pour la carrière abîmée, et fosse_fixe, sans la
flèche, la corde ni le bloc, que le jeu anime avec ceux de famille-carriere).
"""
import math
import os
import sys

import bmesh
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import babylone as B  # noqa: E402
import carriere as C  # noqa: E402
import famille as F  # noqa: E402
import models as T  # noqa: E402

ONLY = [n for n in T.arg("--only", "").split(",") if n]
T.BAKE_DIR = os.path.join(os.path.dirname(T.BAKE_DIR), "evolutions")     # babylone.py a déjà rangé les siennes à part


# --- Les pièces en plus du kit -----------------------------------------------------------------------

def planches(x, haut, bas, n, M, ep=0.045):
    """Un toit de n planches côte à côte de x[0] à x[1], du haut (y, z) au bas (y, z), un peu inégales."""
    pente = math.atan2(haut[1] - bas[1], haut[0] - bas[0])
    long = math.hypot(haut[1] - bas[1], haut[0] - bas[0])
    out = []
    for k in range(n):
        u = x[0] + (x[1] - x[0]) * (k + 0.5) / n
        d = 0.035 * math.sin(k * 2.3)
        ob = T.box("planche", (u, (haut[0] + bas[0]) / 2 - d / 2, (haut[1] + bas[1]) / 2 + 0.006 * math.sin(k * 4.1)),
                   ((x[1] - x[0]) / n - 0.006, long + d, ep), M["bois"])
        ob.rotation_euler = (pente, 0, 0.012 * math.sin(k * 3.7))
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        T.bevel(ob, 0.012, 1, 50.0)
        T.apply_all(ob)
        out.append(ob)
    return out


def fente(M):
    """La fente de la lame entre ses deux madriers (KingdomView.SAW_CENTER), comme dans F.scierie."""
    f = F.SCIE_Y
    p = [F.planche((-0.62, 0.62), (f + s * 0.085 - 0.05, f + s * 0.085 + 0.05), (-0.03, 0.05), M, "bois") for s in (-1, 1)]
    p.append(F.planche((-0.6, 0.6), (f - 0.04, f + 0.04), (-0.03, 0.012), M, "suie", rond=0))
    return p


def couronne(x, y, z, mat, k=1.0, e=0.2):
    """Le bord de toit d'un bâtiment sans terrasse : le rebord qui dépasse et le boudin, en anneau sur des murs
    épais de e (F.toit suppose un toit plein). z : le haut."""
    haut, corniche = F.BORD * k, F.CORNICHE * k
    out = []
    for nom, d, zz, rond in (("rebord", 0.055 * k, (z - haut - corniche, z - haut + 0.03), 0.048 * k),
                             ("boudin", 0.015, (z - haut - 0.05, z), 0.06 * k)):
        ob = F.bloc(nom, (x[0] - d, x[1] + d), (y[0] - d, y[1] + d), zz, mat, rond=0, cuts=3)
        i = e - 0.012       # un rien en dedans du mur : jamais deux faces confondues
        T.cut(ob, F.bloc("c_" + nom, (x[0] + i, x[1] - i), (y[0] + i, y[1] - i), (zz[0] - 0.5, zz[1] + 0.5), mat, rond=0, cuts=0, amp=0))
        T.bevel(ob, rond, 2, 50.0)
        T.apply_all(ob)
        out.append(ob)
    return out


def enclos(d, e, z, mat, ouverture, rond, cuts=2):
    """F.enclos, l'épaisseur et les hauteurs libres : un muret carré de demi-côté d, ouvert au milieu du devant."""
    g = ouverture / 2
    pts = [(-g, -d), (-g, -d + e), (-d + e, -d + e), (-d + e, d - e), (d - e, d - e), (d - e, -d + e), (g, -d + e), (g, -d),
           (d, -d), (d, d), (-d, d), (-d, -d)]
    return F.prisme("muret", pts[::-1], z, mat, rond, 2, cuts)


def pilier(c, cote, haut, mat, chapeau=None, bas=-0.08):
    """Un pilier carré et sa dalle de couverture."""
    h = cote / 2
    p = [F.bloc("pilier", (c[0] - h, c[0] + h), (c[1] - h, c[1] + h), (bas, haut), mat, rond=0.04, seg=2, cuts=1, amp=0.004)]
    o = 0.035
    p.append(F.bloc("chapeau", (c[0] - h - o, c[0] + h + o), (c[1] - h - o, c[1] + h + o), (haut - 0.03, haut + 0.07), chapeau or mat,
                    rond=0.03, seg=2, cuts=0, amp=0))
    return p


# --- La scierie --------------------------------------------------------------------------------------
# Niveau 1 (F.scierie) : un mur d'argile, un auvent sur deux poteaux. La lame, le scieur et le tas de grumes sont
# posés par le jeu devant, à y = -0,6 : rien ne les couvre, à aucun niveau.

def scierie_2(nom):
    """La scierie de brique : le mur du fond monte, deux ailes le rejoignent, six rangs de brique au pied (ceux
    de la maison de brique), et le toit de planches descend entre les trois murs."""
    M = F.matieres()
    w, y, e, o = 1.12, 0.9, 0.22, 0.018
    hb = F.RANG * 6
    H, ha, ya = 2.02, 1.72, 0.15
    xa = w - 0.03                   # le dehors des ailes, un rien en retrait du mur du fond
    p = [F.bloc("corps", (-w, w), (y, y + e), (-0.12, H), M["argile"], rond=0.055, seg=2, fruit=0.012),
         F.sans_dessus(F.bloc("bas", (-w - o, w + o), (y - o, y + e + o), (-0.12, hb), M["brique"], rond=0.035, amp=0.008), 0.03),
         F.bloc("boudin", (-w - 0.055, w + 0.055), (y - 0.05, y + e + 0.05), (H - 0.07, H + 0.16), M["argile"], rond=0.08, seg=3, cuts=3)]
    for s in (-1, 1):
        x = sorted((s * (xa - e), s * xa))
        aile = F.bloc("aile", x, (ya, y + 0.05), (-0.12, ha), M["argile"], rond=0.055, seg=2)
        F.fenetre(aile, 0.52, 1.0, (s * xa, s), 0, larg=0.2, haut=0.34, cintre=True, mat="door", M=M)
        p.append(aile)
        p.append(F.sans_dessus(F.bloc("bas", (x[0] - o, x[1] + o), (ya - o, y + 0.03), (-0.12, hb - 0.006), M["brique"], rond=0.035, amp=0.008), 0.03))
        p.append(F.bloc("boudin", (x[0] - 0.04, x[1] + 0.04), (ya - 0.04, y + 0.03), (ha - 0.06, ha + 0.1), M["argile"], rond=0.06, seg=2, cuts=2))
    p += F.poutres(-0.78, 0.78, y, H - 0.24, 5, M["bois"], 0.064)
    # Le toit de planches, du mur du fond à la poutre de devant : il dépasse des ailes.
    haut, bas = (y + 0.03, 1.58), (-0.26, 1.2)
    p += planches((-xa + e + 0.01, xa - e - 0.01), haut, bas, 9, M)
    yp = bas[0] + 0.13
    p.append(T.beam("poutre", (-xa + e - 0.02, yp, bas[1] - 0.02), (xa - e + 0.02, yp, bas[1] - 0.02), 0.085, M["bois"]))
    for x in (-0.74, 0.74):
        p.append(T.beam("poteau", (x, yp, -0.05), (x, yp, bas[1] - 0.05), 0.105, M["bois"]))
    p += fente(M)
    p.append(B.crete([(0, (-w - 0.045, w + 0.045), y + 0.04, y + 0.18)], H + 0.16, M["argile"], 0.25, 0.22, graine=4))
    F.finir(p, nom)


def scierie_3(nom):
    """La grande scierie de pierre : une halle d'ivoire à trois arches (celles du palais), ses créneaux sur les
    quatre murs, un toit de planches en creux et un auvent de bois au-dessus des arches."""
    M = F.matieres()
    iv = M["ivoire"]
    w, ya, yb, e, k = 1.15, 0.15, 1.15, 0.2, 1.2
    Z = 2.5                         # le haut du bord de toit
    corps = F.bloc("corps", (-w, w), (ya, yb), (-0.12, Z - F.BORD * k), iv, rond=0.06, fruit=0.0)
    T.cut(corps, F.bloc("c_halle", (-w + e, w - e), (ya + e, yb - e), (-0.4, Z + 1.0), iv, rond=0, cuts=0, amp=0))
    arches = [(-0.7, 0.52), (0.0, 0.52), (0.7, 0.52)]
    ha = 1.2
    p = []
    for x, larg in arches:
        T.cut(corps, F.profil("c_arche", F.arche(x, -0.3, larg, ha + 0.3, True, 10), 1, ya - 0.3, ya + e + 0.08, iv))
        p.append(F.encadre(x, -0.05, larg, ha + 0.05, ya, iv, e=0.07, out=0.045))
    for s in (-1, 1):
        F.fenetre(corps, (ya + yb) / 2, 1.2, (s * w, s), 0, larg=0.24, haut=0.44, cintre=True, mat="door", M=M)
    p = [corps] + p + couronne((-w, w), (ya, yb), Z, iv, k, e)
    p.append(B.creneaux((-w, w), (ya, yb), Z, iv, 0.28, 0.25, 0.13, k=k, graine=6))
    # Le toit de planches, en creux entre les quatre murs, un peu penché vers la rue.
    p += planches((-w + e - 0.03, w - e + 0.03), (yb - e + 0.03, Z - 0.4), (ya + e - 0.03, Z - 0.56), 9, M)
    p += F.poutres(-0.84, 0.84, ya, Z - (F.BORD + F.CORNICHE) * k - 0.11, 6, M["bois"], 0.066)
    # L'auvent : des planches sur quatre consoles de bois, au-dessus des arches.
    haut, bas = (ya + 0.02, 1.74), (ya - 0.4, 1.54)
    p += planches((-w + 0.06, w - 0.06), haut, bas, 10, M, ep=0.04)
    p.append(T.beam("poutre", (-w + 0.05, bas[0] + 0.07, bas[1] - 0.035), (w - 0.05, bas[0] + 0.07, bas[1] - 0.035), 0.07, M["bois"]))
    for x in (-1.03, -0.35, 0.35, 1.03):
        p.append(T.beam("console", (x, ya - 0.01, 1.3), (x, bas[0] + 0.07, bas[1] - 0.06), 0.07, M["bois"]))
    p += fente(M)
    F.finir(p, nom)


# --- La briqueterie ----------------------------------------------------------------------------------
# Niveau 1 (F.briqueterie) : un four en ruche de 1,2 m dans un enclos d'argile.

def cheminee(z, r, haut, M, nom):
    """Le col de brique du four et son fond de suie. z : où il sort du dôme."""
    br = F.matiere(nom, F.TEINTES["brique"], briques=True, rond=r)
    return [F.tourne("col", [(r, z - 0.1), (r, z + haut - 0.035), (r - 0.03, z + haut), (r - 0.085, z + haut), (r - 0.085, z + haut - 0.12)],
                     (0, 0), br, 16),
            F.tourne("fond", [(r - 0.085, z + haut - 0.1), (0.0, z + haut - 0.1)], (0, 0), M["suie"], 16)]


def dome(r, d, z, M):
    """Le dôme d'argile du four, à peine bosselé. Rend la pièce et la hauteur de son sommet."""
    ob = F.tourne("dome", [(r * math.cos(a) ** 0.8, z + d * math.sin(a)) for a in [1.4 * q / 8 for q in range(9)]]
                  + [(0.0, z + d * math.sin(1.4))], (0, 0), M["argile"], 24)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    F._bouge(bm, 0.022)
    bm.to_mesh(ob.data)
    bm.free()
    return ob, z + d * math.sin(1.4)


def briqueterie_2(nom):
    """La briqueterie de brique : le four monte sur sept rangs de brique et prend une cheminée, l'enclos passe à
    la brique coiffée d'argile (le muret de la villa)."""
    M = F.matieres()
    R, h = 0.76, F.RANG * 7
    socle = F.tourne("socle", [(0, -0.1), (R, -0.1), (R, h - 0.05), (R - 0.035, h), (0, h)], (0, 0),
                     F.matiere("brique_four", F.TEINTES["brique"], briques=True, rond=R), 28)
    T.cut(socle, F.profil("c_bouche", F.arche(0.0, -0.06, 0.4, 0.66, True, 8), 1, -R - 0.2, -R + 0.32, M["braise"]))
    d, top = dome(0.69, 0.74, h - 0.02, M)
    p = [enclos(1.1, F.MUR, (-0.08, 0.5), M["brique"], 0.84, 0.03),
         enclos(1.125, F.MUR + 0.05, (0.45, 0.6), M["argile"], 0.79, 0.045, cuts=1),
         socle, d] + cheminee(top - 0.02, 0.2, 0.34, M, "brique_col")
    p += F.pile_briques((0.73, 0.76), 2, 3, (6, 4), M)
    p += F.pile_briques((-0.78, 0.74), 1, 3, (4,), M)
    p += F.pile_briques((0.8, -0.72), 1, 2, (2,), M)
    F.finir(p, nom)


def briqueterie_3(nom):
    """La grande briqueterie de pierre : un four à deux étages, le pied en ivoire, le tambour en brique, le dôme
    et sa cheminée ; un enclos d'ivoire crénelé, deux piliers à sa porte."""
    M = F.matieres()
    iv = M["ivoire"]
    R1, h1, R2, h2 = 0.8, 0.62, 0.66, 1.3
    pied = F.tourne("pied", [(0, -0.1), (R1, -0.1), (R1, h1 - 0.06), (R1 - 0.04, h1), (R2 - 0.05, h1)], (0, 0), iv, 28)
    T.cut(pied, F.profil("c_bouche", F.arche(0.0, -0.06, 0.42, 0.54, True, 8), 1, -R1 - 0.2, -R1 + 0.34, M["braise"]))
    socle = F.tourne("socle", [(R2, h1 - 0.03), (R2, h2 - 0.05), (R2 - 0.035, h2), (0, h2)], (0, 0),
                     F.matiere("brique_four", F.TEINTES["brique"], briques=True, rond=R2), 28)
    T.cut(socle, F.profil("c_regard", F.arche(0.0, h1 + 0.14, 0.26, 0.36, True, 6), 1, -R2 - 0.2, -R2 + 0.24, M["braise"]))
    d, top = dome(0.6, 0.7, h2 - 0.02, M)
    D, e, hm = 1.1, F.MUR, 0.5
    g = 0.42 + 0.22                 # la porte et ses piliers
    p = [enclos(D, e, (-0.08, hm), iv, 0.84, 0.045), pied, socle, d] + cheminee(top - 0.02, 0.2, 0.38, M, "brique_col")
    for s in (-1, 1):
        p += pilier((s * (0.42 + 0.11), -D + e / 2), 0.22, 0.9, iv)
    m0, m1 = 0.03, e - 0.03
    p.append(B.crete([(0, (-D + 0.02, D - 0.02), D - m1, D - m0),
                      (1, (-D + e + 0.02, D - e - 0.02), -D + m0, -D + m1), (1, (-D + e + 0.02, D - e - 0.02), D - m1, D - m0),
                      (0, (-D + 0.02, -g - 0.03), -D + m0, -D + m1), (0, (g + 0.03, D - 0.02), -D + m0, -D + m1)],
                     hm, iv, 0.2, 0.17, graine=7))
    p += F.pile_briques((0.74, 0.76), 2, 3, (6, 5), M)
    p += F.pile_briques((-0.76, 0.76), 2, 3, (4, 6), M)
    F.finir(p, nom)


# --- La carrière -------------------------------------------------------------------------------------
# Niveau 1 (F.carriere) : la fosse nue dans le sable et sa grue. Aux niveaux suivants, une margelle la borde sur
# trois côtés (le quatrième est celui de la grue et de la cour), ouverte en haut de l'échelle.

def margelle(n, M):
    a = C.OPEN + 0.04
    e = 0.18
    b = a + e
    t0, t1 = 0.3, 0.95               # la trouée, en haut de l'échelle (y = 0,62)
    brique = n == 2
    mat = M["brique"] if brique else M["ivoire"]
    h = 0.42 if brique else 0.5
    plans = lambda i, q: [  # noqa: E731
        [(-b - q, -b - q), (b + q, -b - q), (b + q, -a + q), (-a + q, -a + q), (-a + q, t0 + i), (-b - q, t0 + i)],
        [(-b - q, t1 - i), (-a + q, t1 - i), (-a + q, a - q), (b + q, a - q), (b + q, b + q), (-b - q, b + q)]]
    p = [F.prisme("margelle", pts, (-0.08, h), mat, 0.03 if brique else 0.045, 2, 3, 0.008) for pts in plans(0.0, 0.0)]
    m = (a + b) / 2
    if brique:
        p += [F.prisme("chaperon", pts, (h - 0.05, h + 0.08), M["argile"], 0.045, 2, 2, 0.006) for pts in plans(0.02, 0.025)]
        for c in ((b - 0.11, -m), (b - 0.11, m), (-m, t0 - 0.11), (-m, t1 + 0.11)):
            p += pilier(c, 0.3, 0.72, mat, M["argile"])
        return p
    coins = [(-m, -m), (m, -m), (m, m), (-m, m)]
    for c in coins:
        p += pilier(c, 0.34, 0.98, mat)
    for c in ((-m, t0 - 0.13), (-m, t1 + 0.13)):
        p += pilier(c, 0.3, 0.86, mat)
    c0, c1 = a + 0.035, b - 0.035
    r = m - 0.19
    p.append(B.crete([(0, (-r, r), -c1, -c0), (0, (-r, r), c0, c1), (1, (-r, t0 - 0.3), -c1, -c0), (1, (t1 + 0.3, r), -c1, -c0)],
                     h, mat, 0.26, 0.2, graine=8))
    return p


def carriere(n, nom):
    """F.carriere sans son mur en équerre, avec la margelle. Deux nœuds, la même texture : fosse (tout, pour la
    carrière abîmée, dont la grue ne bouge plus) et fosse_fixe (sans ce que le jeu anime)."""
    C.STEP_H, C.LEDGE, C.STEPS, C.DEPTH = F.GRADIN, F.MARCHE, 3, F.GRADIN * 3
    C.ground()
    M = F.matieres()
    iv = "#ecd2a4"
    G = {"face": C.pit_material("face", "", marble=(iv, iv, "#cfa873"), grain=0.05, ao_dist=0.9, ao_min=0.55),
         "terrace": C.pit_material("terrace", iv, grain=0.06, scale=5.0, ao_dist=0.9, ao_min=0.55),
         "marble": C.pit_material("marble", iv, grain=0.04, ao_dist=0.6, ao_min=0.5),
         "wood": M["bois"], "plank_light": M["bois"], "rope": M["bois"], "iron": M["suie"],
         "stone": M["argile"] if n == 2 else M["ivoire"], "torch": T.material("torch", "#ffb15a", grain=0.0, ao_min=1.0)}
    G["marble2"] = G["marble"]
    for m in (G["face"], G["terrace"], G["marble"]):
        for q in m.node_tree.nodes:
            if q.type != "MAP_RANGE":
                continue
            if abs(q.inputs["From Min"].default_value + C.DEPTH) < 1e-4:
                q.inputs["To Min"].default_value = 0.88
            elif abs(q.inputs["From Min"].default_value + 0.4) < 1e-4:
                q.inputs["From Min"].default_value, q.inputs["From Max"].default_value = -0.12, 0.02
    fosse = C.pit(G)
    grue = C.crane(G)
    fond, l1 = -C.DEPTH, -F.GRADIN
    p = [fosse] + grue
    bas = C.OPEN - 2 * F.MARCHE
    p += C.ladder(G, (-bas + 0.3, -0.4, fond), (-bas + 0.03, -0.4, l1 * 2 + 0.12))
    p += C.ladder(G, (-C.OPEN + 0.26, 0.62, l1), (-C.OPEN + 0.04, 0.62, 0.16))
    p.append(C.block(G, "bloc", (0.72, -0.88, fond + 0.26), (0.72, 0.56, 0.52), 0.12))
    p.append(C.block(G, "bloc", (-0.7, 0.86, fond + 0.2), (0.5, 0.44, 0.4), -0.3))
    p.append(C.block(G, "bloc", (0.5, C.OPEN - F.MARCHE * 0.5, l1 + 0.17), (0.5, 0.33, 0.34), 0.05))
    bouge = ("fleche", "hauban", "poulie", "corde", "bloc_leve", "crochet")     # celles-là, le jeu les a déjà
    for o in grue:
        if o.name.split(".")[0] in bouge:
            o.vertex_groups.new(name="bouge").add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    ob = T.join(p + margelle(n, M), "tout", origin=(0, 0, 0))
    F.lisser(ob)
    T.bake(ob, T.TEX)
    out = [C.variant(ob, "fosse"), C.variant(ob, "fosse_fixe", drop=("bouge",))]
    for o in out:
        o.vertex_groups.clear()
        o.data.calc_loop_triangles()
        print(f"[famille] {nom}/{o.name} : {len(o.data.loop_triangles)} triangles")
    T.export(out, nom)


TOUS = {
    "scierie-2": scierie_2, "scierie-3": scierie_3,
    "briqueterie-2": briqueterie_2, "briqueterie-3": briqueterie_3,
    "carriere-2": lambda nom: carriere(2, nom), "carriere-3": lambda nom: carriere(3, nom),
}

if __name__ == "__main__":
    for cle, f in TOUS.items():
        if not ONLY or cle in ONLY:
            T.reset()
            F._graine[0] = 0.0
            F._vitre[0] = 0
            T.bevel = B._biseau_net
            f("famille-" + cle)
            print("[evolutions] fait :", cle)
