// Le bot de tools/rythme-sim.py, porté sur les vraies règles de l'appli.
// Il vérifie que l'appli suit le rythme validé par la simulation (docs/temps-ecran.md, « Rythme »).

import {
  BUILDINGS, BuildingType, Cost, Kingdom, MATERIALS, Material, MENACE, TIERS, UPGRADE,
  applyCalamity, applyFocus, canPay, collect, nearestFree, newKingdom, nextFloor, population, rng,
  ruins, startBuild, startFloor, startRebuild, startUpgrade, upgradeSpec, workshopToLevel,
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

  private build(type: BuildingType): boolean {
    const at = nearestFree(this.k, type);
    return !!at && startBuild(this.k, type, at.i, at.j).ok;
  }

  /** Un atelier de plus ; faute de place, un niveau de plus sur un atelier debout (on ne démolit jamais). */
  private produce(type: BuildingType): boolean {
    if (nearestFree(this.k, type)) return canPay(this.k, BUILDINGS[type].cost) && this.build(type);
    const b = workshopToLevel(this.k, type);
    return !!b && startUpgrade(this.k, b.id).ok;
  }

  /** Reconstruit d'abord, puis alterne tour et cité, et ajoute de la production si une ressource manque. */
  private chooseAndStart(): boolean {
    const k = this.k;
    const ruin = ruins(k)[0];
    if (ruin) return startRebuild(k, ruin.id).ok;
    const floor = nextFloor(k);
    const house = (Object.keys(BUILDINGS) as BuildingType[])
      .filter((t) => BUILDINGS[t].pop > 0 && BUILDINGS[t].tier <= k.tier)
      .reduce((a, b) => (BUILDINGS[b].pop > BUILDINGS[a].pop ? b : a));
    // Maison de brique, palais : on améliore un bâtiment debout (hors socle d'abord), sinon on bâtit celui d'avant.
    const from = BUILDINGS[house].upgradeOf;
    const target = from
      ? k.buildings.filter((b) => b.type === from && b.state === 'built').sort((a, b) => Number(!!a.base) - Number(!!b.base))[0]
      : undefined;
    const first = from ?? house;
    const room = !!nearestFree(k, first);
    // Cité pleine jusqu'au rempart : il améliore ce qui peut l'être (une maison en maison de brique), sinon il ne
    // reste que la tour, qui repoussera le rempart.
    const up = target ?? (room ? undefined : k.buildings.find((b) => {
      const to = UPGRADE[b.type];
      return b.state === 'built' && to != null && BUILDINGS[to].tier <= k.tier;
    }));
    const city: { cost: Cost; start: () => boolean } | null = up
      ? { cost: upgradeSpec(up.type)!.cost, start: () => startUpgrade(k, up.id).ok }
      : room ? { cost: BUILDINGS[first].cost, start: () => this.build(first) } : null;
    const tower = { cost: floor.cost, start: () => startFloor(k).ok };
    this.flip = !this.flip;
    const order = this.flip ? [city, tower] : [tower, city];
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

  fillQueue(): void {
    while (this.k.queue.length < 3 && this.chooseAndStart()) {
      // on remplit la file
    }
  }

  focus(minutes: number): void {
    this.fillQueue();
    let left = minutes;
    while (left > 0) {
      if (this.k.queue.length === 0) this.fillQueue();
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
