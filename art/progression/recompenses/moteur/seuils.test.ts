// Les conditions d'étage (jardins, maisons) jouées par le robot sur les vraies règles. Hors du dépôt : rien n'est changé.
import { it } from 'vitest';
const R = 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/rules';
import * as G from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/rules/index';
import { Bot, SCROLL, ACCEPT, calamityLevels, median } from 'C:/Users/Steven-PC/WebstormProjects/calamities/app/src/rules/__tests__/bot';
const { BUILDINGS, MATERIALS, UPGRADE, WORKSHOP, rng } = G as any;
const g = G as any;
const HOUR = 3_600_000;
type Need = { jardins?: number; maisons?: number; brique?: number; palais?: number };
const GREEN: Record<number, Need> = { 3: { jardins: 1 }, 12: { jardins: 2 }, 16: { jardins: 3 }, 30: { jardins: 5 }, 45: { jardins: 7 }, 80: { jardins: 10 }, 100: { jardins: 14 } };
const AGES: Record<number, Need> = { 7: { maisons: 8 }, 22: { brique: 6 }, 60: { palais: 4 } };
const SETS: Record<string, Record<number, Need>> = { aucune: {}, 'jardins+ages': { ...GREEN, ...AGES } };
const STEPS = [1, 2, 3, 5, 6, 7, 10, 12, 15, 16, 18, 20, 22, 24, 30, 32, 45, 60, 80, 100];

class B2 extends Bot {
  waived: number[] = []; levels = 0; need: Record<number, Need> = {}; style = 'alterne'; gardenMin = 0;
  count(t: string) {
    const b = this.k.buildings.filter((x: any) => x.state === 'built' || x.state === 'ruin' ) as any[];
    if (t === 'jardins') return this.k.buildings.filter((x: any) => x.type === 'garden').reduce((s: number, x: any) => s + (x.state === 'built' ? (x.lvl ?? 1) : (x.lvl ?? 1) - 1), 0);
    if (t === 'maisons') return b.filter((x) => x.type === 'house' || x.type === 'brickHouse').length;
    if (t === 'brique') return b.filter((x) => x.type === 'brickHouse').length;
    return b.filter((x) => x.type === 'palace').length;
  }
  /** lance ce qui manque ; 'ok' rien ne manque, 'fait' un chantier lancé, 'attend', 'dispense' impossible pour de bon */
  serve(n: number): string {
    const want = this.need[n]; if (!want) return 'ok';
    const k = this.k as any;
    for (const [t, v] of Object.entries(want)) {
      if (this.count(t) >= v!) continue;
      const pay = (type: string, f: () => boolean) => {
        const cost = BUILDINGS[type].cost;
        if (g.canPay(k, cost)) return f() ? 'fait' : 'attend';
        const m = MATERIALS.find((x: string) => k.res[x] < (cost[x] ?? 0)); return (this as any).produce(WORKSHOP[m]) ? 'fait' : 'attend';
      };
      const up = (from: string) => {
        const b = k.buildings.filter((x: any) => x.type === from && x.state === 'built').sort((a: any, c: any) => Number(!!a.base) - Number(!!c.base))[0];
        if (!b) return null;
        const r = g.startUpgrade(k, b.id); if (r.ok) return 'fait';
        if (r.error === 'cost') { const c = g.upgradeSpec(from).cost; const m = MATERIALS.find((x: string) => k.res[x] < (c[x] ?? 0)); return (this as any).produce(WORKSHOP[m]) ? 'fait' : 'attend'; }
        return r.error === 'locked' ? 'verrou' : 'attend';
      };
      const busy = (ty: string[]) => k.buildings.some((x: any) => ty.includes(x.type) && x.state === 'site');
      if (t === 'jardins') {
        if (busy(['garden'])) return 'attend';
        if (g.nearestFree(k, 'garden')) { this.gardenMin += 15; return pay('garden', () => (this as any).build('garden')); }
        const b = k.buildings.filter((x: any) => x.type === 'garden' && x.state === 'built').sort((a: any, c: any) => (a.lvl ?? 1) - (c.lvl ?? 1))[0];
        if (!b) { this.waived.push(n); return 'dispense'; }
        if (!g.canPay(k, { wood: 40 })) return 'attend';
        k.res.wood -= 40; b.lvl = (b.lvl ?? 1) + 1; b.state = 'site'; this.levels++; this.gardenMin += 30;
        k.queue.push({ kind: 'building', id: b.id, minutesLeft: 30, minutesTotal: 30, rebuild: false, upgrade: true });
        return 'fait';
      }
      if (t === 'maisons') { if (g.nearestFree(k, 'house')) return pay('house', () => (this as any).build('house')); this.waived.push(n); return 'dispense'; }
      if (t === 'brique') { const r = up('house'); if (r && r !== 'verrou') return r; if (g.nearestFree(k, 'house')) return pay('house', () => (this as any).build('house')); if (r === 'verrou') return 'attend'; this.waived.push(n); return 'dispense'; }
      if (t === 'palais') { const r = up('villa'); if (r && r !== 'verrou') return r; if (g.isUnlocked(k, 'villa') && g.nearestFree(k, 'villa')) return pay('villa', () => (this as any).build('villa')); if (g.nearestFree(k, 'house')) return pay('house', () => (this as any).build('house')); this.waived.push(n); return 'dispense'; }
    }
    return 'ok';
  }
  constructor(k: any, rand: () => number) {
    super(k, rand);
    const self = this as any;
    const base = self.chooseAndStart.bind(this);
    self.chooseAndStart = () => {
      const n = g.nextFloor(k).n;
      if (this.style === 'cite') {
        // la cité d'abord : la tour seulement quand il n'y a plus rien à bâtir ni à améliorer en ville
        const ruin = g.ruins(k)[0]; if (ruin) return g.startRebuild(k, ruin.id).ok;
        const types = ['villa', 'house'].filter((t) => BUILDINGS[t].tier <= k.tier && g.nearestFree(k, t));
        const upg = k.buildings.find((b: any) => b.state === 'built' && UPGRADE[b.type] && BUILDINGS[UPGRADE[b.type]].tier <= k.tier);
        const cost = upg ? g.upgradeSpec(upg.type).cost : types[0] ? BUILDINGS[types[0]].cost : null;
        if (cost) {
          if (g.canPay(k, cost)) return upg ? g.startUpgrade(k, upg.id).ok : self.build(types[0]);
          const m = MATERIALS.find((x: string) => k.res[x] < (cost[x] ?? 0));
          if (self.produce(WORKSHOP[m])) return true;
          if (k.queue.length) return false;
        }
        const s = this.serve(n); if (s === 'fait') return true; if (s === 'attend' || s === 'verrou') return false;
        const f = g.nextFloor(k).cost; if (g.canPay(k, f)) return g.startFloor(k).ok; return self.produce('brickworks');
      }
      const s = this.serve(n);
      if (this.style === 'tour') {
        const ruin = g.ruins(k)[0]; if (ruin) return g.startRebuild(k, ruin.id).ok;
        if (s === 'fait') return true; if (s === 'attend' || s === 'verrou') return k.queue.length ? false : self.produce('brickworks');
        const f = g.nextFloor(k).cost; if (g.canPay(k, f)) return g.startFloor(k).ok; return self.produce('brickworks');
      }
      if (s === 'fait') return true;
      if (s === 'attend' || s === 'verrou') {
        // la tour attend : la ville continue
        const real = g.startFloor; const before = k.queue.length;
        self.flip = false; const floors = k.queue.filter((q: any) => q.kind === 'floor').length;
        const ok = base();
        if (ok && k.queue.filter((q: any) => q.kind === 'floor').length > floors) { // il a lancé l'étage interdit : on annule
          const q = k.queue.pop(); const c = g.floorSpec(n).cost; for (const m of MATERIALS) k.res[m] += c[m] ?? 0; return false;
        }
        return ok;
      }
      return base();
    };
  }
}

function play(seed: number, focus: [number, number][], profile: keyof typeof SCROLL, style: string, need: Record<number, Need>, days = 365) {
  const rand = rng(seed * 7919 + 1); const k = g.newKingdom(0, seed); const bot = new B2(k, rand); bot.need = need; bot.style = style;
  const [bad, over] = SCROLL[profile]; let wb = new Set<number>(); const day1: Record<number, number> = {}; const tier: Record<number, number> = {};
  for (let d = 0; d < days; d++) {
    if (d % 7 === 0) wb = new Set([0, 1, 2, 3, 4, 5, 6].sort(() => rand() - 0.5).slice(0, bad));
    for (let h = 0; h < 24; h++) {
      const t = (d * 24 + h + 1) * HOUR; g.collect(k, t);
      for (const [fh, m] of focus) if (fh === h) bot.focus(m);
      if (h === 22 && wb.has(d % 7)) { const l = calamityLevels(over); if (rand() < ACCEPT[0]) bot.focus(60); else for (const x of l) g.applyCalamity(k, x, `d${d}-${x}`, t); }
    }
    for (const s of STEPS) if (day1[s] === undefined && g.floorRecord(k) >= s) day1[s] = d + 1;
    for (let q = 1; q < 4; q++) if (tier[q] === undefined && k.tier >= q) tier[q] = d + 1;
  }
  const c: Record<string, number> = {}; for (const b of k.buildings) c[b.type] = (c[b.type] ?? 0) + 1;
  return { day1, tier, floors: k.floors, pop: g.population(k), waste: bot.wasted / days, waived: bot.waived.length ? [...new Set(bot.waived)] : [], levels: bot.levels, gmin: bot.gardenMin, c };
}
const P: [string, [number, number][], keyof typeof SCROLL][] = [['lea', [[14, 30]], 'accro'], ['thomas', [[8, 45], [20, 45]], 'typique'], ['sophie', [[8, 60], [13, 45], [20, 60]], 'sage']];
it('seuils', () => {
  for (const [name, focus, prof] of P) for (const style of ['alterne', 'tour']) for (const [set, need] of Object.entries(SETS)) {
    const r = [1, 2, 3, 4, 5, 6].map((s) => play(s, focus, prof, style, need));
    const m = (f: (x: any) => any) => median(r.map(f));
    console.log(`${name.padEnd(7)}${style.padEnd(8)}${set.padEnd(13)} étages ${m((x) => x.floors)} hab ${m((x) => x.pop)} perdu/j ${(m((x) => x.waste) ?? 0).toFixed(1)} jardins ${m((x) => x.c.garden ?? 0)} (niv+ ${m((x) => x.levels)}, ${m((x) => x.gmin)} min) dispenses ${JSON.stringify([...new Set(r.flatMap((x) => x.waived))])} | ` + STEPS.map((s) => `${s}:${m((x) => x.day1[s]) ?? '-'}`).join(' ') + ` | paliers ${[1, 2, 3].map((q) => m((x) => x.tier[q]) ?? '-').join('/')}`);
  }
});
