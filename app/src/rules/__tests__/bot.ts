// Le bot de tools/rythme-sim.py, porté sur les vraies règles de l'appli.
// Il vérifie que l'appli suit le rythme validé par la simulation (docs/temps-ecran.md, « Rythme »).

import {
  BUILDINGS, Building, BuildingType, CHARMS, Cost, HOME_POP, Kingdom, MATERIALS, Material, MENACE, TIERS,
  applyCalamity, applyFocus, canPay, collect, floorNeed, homeLevel, homeLevelAt, homesRaised, isUnlocked, nearestFree,
  needHelp, newKingdom, nextFloor, placeContext, population, rng, ruins, startBuild, startFloor, startRebuild,
  startUpgrade, townCenter, townFreeNear, upgradeSpec, workshopToLevel,
} from '../index';

const HOUR = 3_600_000;
const PRODUCER: Record<Material, BuildingType> = { wood: 'sawmill', brick: 'brickworks', marble: 'quarry' };
export const FOCUS_PER_DAY: [number, number][] = [[8, 45], [20, 45]];
/** Profils de scroll : jours par semaine au-dessus de la limite, minutes de dépassement. */
export const SCROLL = { sage: [0, 0], typique: [2, 20], accro: [4, 50] } as const;
/** Part des soirs où le joueur accepte « Bloquer 1 h », au présage puis à la 1re calamité (supposé). */
export const ACCEPT = [0.3, 0.4] as const;

export function calamityLevels(over: number): number[] {
  if (over < MENACE.firstCalamityAfter) return [];
  const n = 1 + Math.floor((over - MENACE.firstCalamityAfter) / MENACE.calamityEvery);
  return Array.from({ length: n }, (_, i) => i + 1);
}

/** Ce que demande l'étage est déjà en chantier : la tour attend, la ville continue. */
const WAIT = { cost: {} as Cost, start: () => false };

export class Bot {
  flip = false;
  wasted = 0;
  constructor(public k: Kingdom, public rand: () => number) {}

  private queuedTypes(): Set<BuildingType> {
    const out = new Set<BuildingType>();
    for (const q of this.k.queue) {
      if (q.kind === 'building') {
        const b = this.k.buildings.find((x) => x.id === q.id);
        if (b) out.add(b.type);
      }
    }
    return out;
  }

  private build(type: BuildingType, at = this.spotFor(type)?.at ?? nearestFree(this.k, type)): boolean {
    return !!at && startBuild(this.k, type, at.i, at.j).ok;
  }

  /**
   * Le meilleur endroit pour une maison ou une belle chose, et les habitants qu'il donne : il essaie à côté de chaque
   * maison (pour une belle chose), à côté de chaque belle chose (pour une maison).
   */
  private spotFor(type: BuildingType): { at: { i: number; j: number }; pop: number } | null {
    const k = this.k;
    if (type !== 'house' && !CHARMS.includes(type)) return null;
    const ctx = placeContext(k);
    const around = k.buildings.filter((b: Building) => (type === 'house' ? CHARMS.includes(b.type) : b.type === 'house'));
    let best: { at: { i: number; j: number }; pop: number } | null = null;
    for (const b of around) {
      const c = townCenter(k.seed, b.type, b.i, b.j)!;
      const at = townFreeNear(type, c[0], c[1], ctx, 9);
      if (!at) continue;
      const pop = type === 'house' ? HOME_POP[homeLevelAt(k, at.i, at.j) - 1]!
        : homesRaised(k, type, at.i, at.j).reduce((sum, h) => {
          const l = homeLevel(k, h);
          return sum + HOME_POP[l]! - HOME_POP[l - 1]!;
        }, 0);
      if (!best || pop > best.pop) best = { at, pop };
    }
    if (type === 'house') {
      const at = nearestFree(k, type);
      if (at && (!best || best.pop <= HOME_POP[0]!)) best = { at, pop: HOME_POP[0]! };
    }
    return best && best.pop > 0 ? best : null;
  }

  /** Un atelier de plus ; faute de place, un niveau de plus sur un atelier debout (ce bot ne démolit jamais). */
  private produce(type: BuildingType): boolean {
    if (nearestFree(this.k, type)) return canPay(this.k, BUILDINGS[type].cost) && this.build(type);
    const b = workshopToLevel(this.k, type);
    return !!b && startUpgrade(this.k, b.id).ok;
  }

  /**
   * Ce que le prochain étage demande encore à la cité (floorNeed), à la place de l'étage : un jardin, une maison. WAIT
   * quand c'est déjà en chantier ; rien quand l'étage est libre.
   */
  private served(): { cost: Cost; start: () => boolean } | undefined {
    const k = this.k;
    const need = floorNeed(k, nextFloor(k).n);
    if (!need || need.met) return undefined;
    const help = need.have + need.soon < need.count ? needHelp(k, need.kind) : null;
    if (!help) return WAIT;
    if (help.id == null) return { cost: BUILDINGS[help.type].cost, start: () => this.build(help.type) };
    const b = k.buildings.find((x) => x.id === help.id)!;
    return { cost: upgradeSpec(b.type)!.cost, start: () => startUpgrade(k, b.id).ok };
  }

  /** Reconstruit d'abord, puis alterne tour et cité, et ajoute de la production si une ressource manque. */
  private chooseAndStart(): boolean {
    const k = this.k;
    const ruin = ruins(k)[0];
    if (ruin) return startRebuild(k, ruin.id).ok;
    const floor = nextFloor(k);
    // Pour la ville : d'abord une maison (c'est ce que demande l'accueil), puis ce qui loge le plus de monde par minute de
    // blocage, une maison bien placée ou une belle chose.
    const menu: readonly BuildingType[] = k.buildings.length === 4 ? ['house'] : ['house', ...CHARMS];
    const pick = menu
      .filter((type) => isUnlocked(k, type))
      .map((type) => ({ type, spot: this.spotFor(type) }))
      .filter((c) => c.spot)
      .sort((a, b) => b.spot!.pop / BUILDINGS[b.type].focusMin - a.spot!.pop / BUILDINGS[a.type].focusMin)[0];
    const city: { cost: Cost; start: () => boolean } | null = pick
      ? { cost: BUILDINGS[pick.type].cost, start: () => this.build(pick.type, pick.spot!.at) } : null;
    const tower = this.served() ?? { cost: floor.cost, start: () => startFloor(k).ok };
    this.flip = !this.flip;
    const order = (this.flip ? [city, tower] : [tower, city]).filter((what) => what !== WAIT);
    const queued = this.queuedTypes();
    for (const what of order) {
      if (!what) continue;
      const cost = what.cost;
      if (canPay(k, cost)) return what.start();
      const lacking = MATERIALS.find((m) => k.res[m] < (cost[m] ?? 0))!;
      const prod = PRODUCER[lacking];
      if (!queued.has(prod) && this.produce(prod)) return true;
    }
    return false;
  }

  /**
   * Un chantier à la fois, une fois les réparations faites. Le bot compte en minutes de blocage, pas en sessions : un
   * chantier plus long que sa session y garde son avancée, comme s'il le bâtissait d'un trait un jour où il a le temps.
   */
  startNext(): void {
    if (this.k.queue.length === 0) this.chooseAndStart();
  }

  focus(minutes: number): void {
    this.startNext();
    let left = minutes;
    while (left > 0) {
      this.startNext();
      const q = this.k.queue[0];
      if (!q) {
        this.wasted += left;
        return;
      }
      const step = Math.min(left, q.minutesLeft);
      applyFocus(this.k, step);
      left -= step;
    }
  }
}

export interface RunLog {
  firstHouseInFirstSession: boolean;
  tierDay: Record<number, number>;
  floors: Record<number, number>;
  pop: Record<number, number>;
  ruins: Record<number, number>;
  /** bâtiments abîmés, encore debout */
  damaged: Record<number, number>;
  wastedPerDay: number;
}

export const SNAP_DAYS = [7, 21, 42, 60, 90, 180, 365];

/** Une année de jeu pour un profil de scroll. */
export function run(seed: number, profile: keyof typeof SCROLL, days = 365): RunLog {
  const rand = rng(seed * 7919 + 1);
  const k = newKingdom(0, seed);
  const bot = new Bot(k, rand);
  const [badDays, over] = SCROLL[profile];
  const log: RunLog = { firstHouseInFirstSession: false, tierDay: {}, floors: {}, pop: {}, ruins: {}, damaged: {}, wastedPerDay: 0 };
  let firstSession = true;
  let weekBad = new Set<number>();
  const houses = () => k.buildings.filter((b) => b.type === 'house' && b.state === 'built').length;

  const badEvening = (day: number, t: number) => {
    const levels = calamityLevels(over);
    if (rand() < ACCEPT[0]) {
      bot.focus(MENACE.blockMinutes);
      return;
    }
    if (levels.length && rand() < ACCEPT[1]) {
      applyCalamity(k, levels[0]!, `d${day}-1`, t);
      bot.focus(MENACE.blockMinutes);
      return;
    }
    for (const lvl of levels) applyCalamity(k, lvl, `d${day}-${lvl}`, t);
  };

  for (let day = 0; day < days; day++) {
    if (day % 7 === 0) {
      const week = [0, 1, 2, 3, 4, 5, 6];
      for (let i = week.length - 1; i > 0; i--) {
        const j = Math.floor(rand() * (i + 1));
        [week[i], week[j]] = [week[j]!, week[i]!];
      }
      weekBad = new Set(week.slice(0, badDays));
    }
    for (let hour = 0; hour < 24; hour++) {
      const t = (day * 24 + hour + 1) * HOUR;
      collect(k, t);
      for (const [h, mins] of FOCUS_PER_DAY) {
        if (h !== hour) continue;
        if (firstSession) {
          const before = houses();
          bot.focus(25);
          log.firstHouseInFirstSession = houses() > before;
          bot.focus(mins - 25);
          firstSession = false;
        } else bot.focus(mins);
      }
      if (hour === 22 && weekBad.has(day % 7)) badEvening(day, t);
      for (let tier = 1; tier < TIERS.length; tier++) {
        if (k.tier >= tier && log.tierDay[tier] === undefined) log.tierDay[tier] = day + hour / 24;
      }
    }
    if (SNAP_DAYS.includes(day + 1)) {
      log.floors[day + 1] = k.floors;
      log.pop[day + 1] = population(k);
      log.ruins[day + 1] = ruins(k).length;
      log.damaged[day + 1] = k.buildings.filter((b) => b.state === 'built' && b.damage).length;
    }
  }
  log.wastedPerDay = bot.wasted / days;
  return log;
}

export function median(values: (number | undefined)[]): number | undefined {
  const v = values.filter((x): x is number => x !== undefined).sort((a, b) => a - b);
  if (v.length === 0) return undefined;
  const m = Math.floor(v.length / 2);
  return v.length % 2 ? v[m] : (v[m - 1]! + v[m]!) / 2;
}
