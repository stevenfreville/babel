"""Une cité en éventail de test avec tous les états : chantiers aux trois étapes, ruines de chaque calamité,
bâtiments abîmés. Part d'une cité déjà rangée par les règles (sims/adresse-*.json)."""
import json, sys
src, out = sys.argv[1], sys.argv[2]
d = json.load(open(src, encoding="utf-8"))
by = {b["id"]: b for b in d["buildings"]}
def site(i, p):
    by[i].update(state="site", progress=p); by[i].pop("struck", None)
def ruin(i, kind):
    by[i].update(state="ruin", struck=kind); by[i].pop("progress", None)
def hurt(i, hp, mx):
    by[i].update(state="built", hp=hp, hpMax=mx)
site(9, 0.1); site(12, 0.5); site(19, 0.9); site(17, 0.5); site(14, 0.5)
ruin(6, "sand"); ruin(7, "fire"); ruin(32, "quake"); ruin(18, "flood")
hurt(24, 1, 3); hurt(11, 1, 2); hurt(29, 1, 4); hurt(23, 2, 3); hurt(3, 1, 3)
# Le premier chantier de la liste est celui que montrent --kcrew et --kfinish : la maison aux murs.
d["buildings"].sort(key=lambda b: (b["id"] != 12, b["id"]))
json.dump(d, open(out, "w", encoding="utf-8"), ensure_ascii=False)
print(out, len(d["buildings"]))
