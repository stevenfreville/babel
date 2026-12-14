"""Simule une année de Scroll Kingdom pour vérifier le rythme (docs/temps-ecran.md, section Rythme).

Lancer depuis la racine du dépôt : python tools/rythme-sim.py
Un bot fait ses sessions de focus chaque jour, choisit quoi construire, et subit des calamités
selon son profil de scroll. On mesure quand il atteint chaque palier, quand il bâtit chaque monument,
et la hauteur de la tour.
"""
import random
import statistics
import sys

# --- Réglages (copiés du doc, à modifier ici pour tester) ---
START = {"bois": 160, "brique": 30, "marbre": 0, "maison": 2, "scierie": 1, "briqueterie": 1}
RATE = {"scierie": ("bois", 3), "briqueterie": ("brique", 2), "carriere": ("marbre", 1)}  # par heure
PRODUCER = {"bois": "scierie", "brique": "briqueterie", "marbre": "carriere"}
BUILDINGS = {
    # nom: (coût, minutes de focus, habitants, palier minimum)
    "maison": ({"bois": 40}, 25, 5, 0),
    "scierie": ({"bois": 40}, 25, 0, 0),
    "briqueterie": ({"bois": 60}, 45, 0, 0),
    "maison_brique": ({"bois": 40, "brique": 30}, 45, 12, 1),
    "villa": ({"bois": 100, "brique": 80}, 90, 30, 2),
    "carriere": ({"bois": 80, "brique": 60}, 60, 0, 3),
    "palais": ({"brique": 100, "marbre": 60}, 120, 60, 3),
}
# Améliorer sur place (Steven, 8 déc.) : la maison de brique et le palais ne se construisent pas,
# on les obtient en améliorant une maison ou une villa, pour la différence de prix et de focus.
UPGRADE_OF = {"maison_brique": "maison", "palais": "villa"}


def upgrade_spec(frm, to):
    """(coût, minutes) pour améliorer frm en to : la différence entre les deux."""
    a, b = BUILDINGS[frm], BUILDINGS[to]
    cost = {r: v - a[0].get(r, 0) for r, v in b[0].items() if v - a[0].get(r, 0) > 0}
    return cost, max(0, b[1] - a[1])

# Monuments : mis de côté par Steven (7 décembre), pas pour l'instant. Le code les gère encore,
# pour les tester : python tools/rythme-sim.py "MONUMENTS=MONUMENTS_TEST"
# Uniques, débloqués un par un quand la population atteint leur seuil (acquis pour de bon).
# nom: (seuil d'habitants, coût, minutes de focus, habitants)
MONUMENTS_TEST = {
    "porte_ishtar": (600, {"brique": 200, "marbre": 100}, 300, 40),
    "jardins_suspendus": (900, {"bois": 200, "marbre": 150}, 360, 50),
    "grand_temple": (1150, {"brique": 300, "marbre": 200}, 420, 60),
    "lion_babylone": (1400, {"marbre": 250}, 420, 60),
    "voie_processionnelle": (1650, {"brique": 400, "marbre": 250}, 480, 70),
    "observatoire": (1900, {"brique": 300, "marbre": 300}, 480, 70),
    "palais_royal": (2150, {"brique": 500, "marbre": 400}, 600, 90),
    "bibliotheque": (2400, {"bois": 300, "marbre": 400}, 600, 90),
}
MONUMENTS = {}
TIERS = [0, 100, 250, 500]  # Village, Bourg, Ville, Empire
TIER_NAMES = ["Village", "Bourg", "Ville", "Empire"]
FLOOR_POP = 5
FOCUS_PER_DAY = [(8, 45), (20, 45)]  # (heure, minutes)
QUEUE_MAX = 3
REBUILD_COST = 0  # part du prix pour reconstruire : rien, pour que personne ne reste bloqué
REBUILD_FOCUS = 0.5  # part du focus pour reconstruire
DAMAGE_PER = 150  # 1 bâtiment en ruines par tranche de N habitants, multiplié par le niveau (100 avant l'amélioration sur place)
DAMAGE_CAP = 4  # au plus N bâtiments en ruines par niveau : sans ça, un grand royaume passe tout son focus à reconstruire
SOCLE = {"maison": 2, "scierie": 1, "briqueterie": 1}  # le royaume de départ ne tombe jamais (Steven, 7 déc.)
BLOCK_MIN = 60  # bouton « Bloquer 1 h » au présage et à la calamité (Steven, 7 déc.) : c'est une session de focus
ACCEPT = (0.3, 0.4)  # part des soirs où le joueur l'accepte, au présage puis à la 1re calamité (supposé)


def floor_cost(n):
    return {"brique": 20 + 10 * n}, 30 + 5 * n


# Profils de scroll : (jours par semaine au-dessus de la limite, minutes de dépassement)
SCROLL = {"sage": (0, 0), "typique": (2, 20), "accro": (4, 50)}


def calamity_levels(over):
    """Limite + 10 min : niveau 1, puis une calamité de plus toutes les 30 min."""
    if over < 10:
        return []
    return list(range(1, 2 + (over - 10) // 30))


def bad_evening(k, rng, over):
    """Un soir au-dessus de la limite. Renvoie (calamités subies, minutes au-dessus, a bloqué)."""
    levels = calamity_levels(over)
    if rng.random() < ACCEPT[0]:  # bloque au présage : l'orage se dissipe
        k.focus(BLOCK_MIN)
        return 0, 0, True
    if levels and rng.random() < ACCEPT[1]:  # bloque à la 1re calamité : l'escalade s'arrête
        k.calamity(levels[0])
        k.focus(BLOCK_MIN)
        return 1, 10, True
    for lvl in levels:
        k.calamity(lvl)
    return len(levels), over, False


class Kingdom:
    def __init__(self, rng):
        self.rng = rng
        self.res = {r: START[r] for r in ("bois", "brique", "marbre")}
        self.built = {"maison": START["maison"], "scierie": START["scierie"], "briqueterie": START["briqueterie"]}
        self.ruins = {}
        self.floors = 0
        self.tier = 0
        self.queue = []  # [nom, minutes restantes, est_une_reconstruction, reste_du_socle]
        self.socle = dict(SOCLE)  # un bâtiment du socle amélioré reste du socle
        self.wasted = 0
        self.ruined_total = 0
        self.floors_lost = 0
        self.flip = False
        self.max_pop = 0

    @staticmethod
    def spec(b):
        """(coût, minutes, habitants) d'un bâtiment ou d'un monument."""
        if b in MONUMENTS:
            return MONUMENTS[b][1], MONUMENTS[b][2], MONUMENTS[b][3]
        return BUILDINGS[b][:3]

    def pop(self):
        p = sum(self.spec(b)[2] * n for b, n in self.built.items())
        return p + FLOOR_POP * self.floors

    def next_monument(self):
        """Le premier monument débloqué qui n'est ni bâti, ni en ruines, ni en chantier."""
        queued = {q[0] for q in self.queue}
        for m, (seuil, cost, mins, _) in MONUMENTS.items():
            if self.max_pop >= seuil and not self.built.get(m) and not self.ruins.get(m) and m not in queued:
                return m, cost, mins
        return None

    def income(self, hours):
        for b, (r, per_h) in RATE.items():
            self.res[r] += per_h * hours * self.built.get(b, 0)

    def can_pay(self, cost):
        return all(self.res[r] >= v for r, v in cost.items())

    def pay(self, cost):
        for r, v in cost.items():
            self.res[r] -= v

    def queued_floors(self):
        return sum(1 for q in self.queue if q[0] == "etage")

    def choose(self):
        """Le bot équilibré : reconstruit d'abord, puis alterne tour et cité, et ajoute de la production si une ressource manque."""
        for b, n in self.ruins.items():
            if n > 0:
                b_cost, b_min, _ = self.spec(b)
                cost = {r: v * REBUILD_COST for r, v in b_cost.items()}
                if self.can_pay(cost):
                    return b, cost, b_min * REBUILD_FOCUS, True
        n = self.floors + self.queued_floors() + 1
        f_cost, f_min = floor_cost(n)
        house = max((b for b in BUILDINGS if BUILDINGS[b][2] > 0 and BUILDINGS[b][3] <= self.tier),
                    key=lambda b: BUILDINGS[b][2])
        frm = UPGRADE_OF.get(house)
        if frm and self.built.get(frm, 0) > 0:
            h_cost, h_min = upgrade_spec(frm, house)  # on améliore un bâtiment debout
        else:
            house = frm or house  # sinon on bâtit d'abord celui d'avant
            h_cost, h_min = BUILDINGS[house][0], BUILDINGS[house][1]
        self.flip = not self.flip
        order = [("etage", f_cost, f_min), (house, h_cost, h_min)]
        if self.flip:
            order.reverse()
        monument = self.next_monument()
        if monument:
            order.insert(0, monument)  # un monument débloqué passe devant
        queued = {q[0] for q in self.queue}
        for name, cost, mins in order:
            if self.can_pay(cost):
                return name, cost, mins, False
            # Ce qu'on voulait manque d'une ressource : on construit d'abord ce qui la produit.
            missing = next(r for r, v in cost.items() if self.res[r] < v)
            prod = PRODUCER[missing]
            if prod not in queued and self.can_pay(BUILDINGS[prod][0]):
                return prod, BUILDINGS[prod][0], BUILDINGS[prod][1], False
        return None

    def fill_queue(self):
        while len(self.queue) < QUEUE_MAX:
            pick = self.choose()
            if not pick:
                return
            name, cost, mins, rebuild = pick
            self.pay(cost)
            if rebuild:
                self.ruins[name] -= 1
            socle = False
            frm = UPGRADE_OF.get(name)
            if frm and not rebuild:
                # Le bâtiment amélioré passe en chantier : on prend d'abord un bâtiment hors socle.
                self.built[frm] -= 1
                if self.built[frm] < self.socle.get(frm, 0):
                    self.socle[frm] -= 1
                    socle = True
            self.queue.append([name, mins, rebuild, socle])

    def focus(self, minutes):
        self.fill_queue()
        while minutes > 0:
            if not self.queue:
                self.fill_queue()
                if not self.queue:
                    self.wasted += minutes
                    return
            q = self.queue[0]
            step = min(minutes, q[1])
            q[1] -= step
            minutes -= step
            if q[1] <= 0:
                self.queue.pop(0)
                if q[0] == "etage":
                    self.floors += 1
                else:
                    self.built[q[0]] = self.built.get(q[0], 0) + 1
                    if q[3]:
                        self.socle[q[0]] = self.socle.get(q[0], 0) + 1
                self.update_tier()

    def update_tier(self):
        self.max_pop = max(self.max_pop, self.pop())
        while self.tier + 1 < len(TIERS) and self.pop() >= TIERS[self.tier + 1]:
            self.tier += 1

    def calamity(self, level):
        k = min(DAMAGE_CAP, max(1, self.pop() // DAMAGE_PER)) * level
        for _ in range(k):
            pool = [b for b, n in self.built.items() for _ in range(max(0, n - self.socle.get(b, 0)))]
            if not pool:
                break
            b = self.rng.choice(pool)
            self.built[b] -= 1
            self.ruins[b] = self.ruins.get(b, 0) + 1
            self.ruined_total += 1
        if level >= 3 and self.floors > 0:
            self.floors -= 1
            self.floors_lost += 1


SNAP_DAYS = (7, 21, 42, 60, 90, 180, 365)


def run(seed, scroll, days=365):
    rng = random.Random(seed)
    k = Kingdom(rng)
    bad_days, over = SCROLL[scroll]
    log = {"first_house_min": None, "tier_day": {}, "floors": {}, "pop": {}, "monument_day": {}, "ruins": {}}
    first_house_target = k.built["maison"] + 1
    week_bad = set()
    for day in range(days):
        if day % 7 == 0:
            week_bad = set(rng.sample(range(7), bad_days))
        for hour in range(24):
            k.income(1)
            for h, mins in FOCUS_PER_DAY:
                if h == hour:
                    if log["first_house_min"] is None:
                        # première session : la première maison tient-elle dans 25 min ?
                        k.focus(25)
                        log["first_house_min"] = k.built["maison"] >= first_house_target
                        k.focus(mins - 25)
                    else:
                        k.focus(mins)
            if hour == 22 and day % 7 in week_bad:
                bad_evening(k, rng, over)
            for t in range(1, len(TIERS)):
                if k.tier >= t and t not in log["tier_day"]:
                    log["tier_day"][t] = day + hour / 24
        for m in MONUMENTS:
            if k.built.get(m) and m not in log["monument_day"]:
                log["monument_day"][m] = day + 1
        if day + 1 in SNAP_DAYS:
            log["floors"][day + 1] = k.floors
            log["pop"][day + 1] = k.pop()
            log["ruins"][day + 1] = sum(k.ruins.values())
    log["wasted_per_day"] = k.wasted / days
    log["ruined"] = k.ruined_total
    log["floors_lost"] = k.floors_lost
    log["stock"] = {r: int(v) for r, v in k.res.items()}
    log["built"] = dict(k.built)
    return log


def med(vals):
    vals = [v for v in vals if v is not None]
    return statistics.median(vals) if vals else None


def main():
    seeds = range(1, 41)
    for scroll in SCROLL:
        logs = [run(s, scroll) for s in seeds]
        print(f"\n== Profil {scroll} ({SCROLL[scroll][0]} j/sem, +{SCROLL[scroll][1]} min) ==")
        print("Première maison dans la 1re session :", sum(1 for l in logs if l["first_house_min"]), "/", len(logs))
        for t in range(1, len(TIERS)):
            d = med([l["tier_day"].get(t) for l in logs])
            reached = sum(1 for l in logs if t in l["tier_day"])
            print(f"  {TIER_NAMES[t]:8s} jour {d:5.1f}" if d is not None else f"  {TIER_NAMES[t]:8s} jamais",
                  f"({reached}/{len(logs)})")
        for m in MONUMENTS:
            got = [l["monument_day"][m] for l in logs if m in l["monument_day"]]
            # médiane sur toutes les parties : une partie qui ne l'a pas compte comme « après un an »
            d = statistics.median(got + [999] * (len(logs) - len(got)))
            print(f"  {m:21s} " + (f"jour {d:5.0f}" if d < 999 else "pas dans l'année"), f"({len(got)}/{len(logs)})")
        for d in SNAP_DAYS:
            print(f"  jour {d:3d} : tour {med([l['floors'][d] for l in logs]):4.0f} étages, "
                  f"{med([l['pop'][d] for l in logs]):5.0f} habitants, {med([l['ruins'][d] for l in logs]):3.0f} ruines")
        print(f"  focus perdu faute de ressources : {med([l['wasted_per_day'] for l in logs]):.0f} min/jour")
        print(f"  bâtiments mis en ruines (1 an) : {med([l['ruined'] for l in logs]):.0f}, "
              f"étages perdus : {med([l['floors_lost'] for l in logs]):.0f}")
        ex = logs[0]
        print("  exemple fin :", ex["built"], "stock", ex["stock"])


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    # Réglages à tester sans toucher au fichier : python tools/rythme-sim.py "DAMAGE_PER=100" "TIERS=[0,80,250,600]"
    for arg in sys.argv[1:]:
        name, value = arg.split("=", 1)
        globals()[name] = eval(value)
    main()
