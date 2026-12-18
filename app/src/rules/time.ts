// Ce qui fait avancer le royaume : le temps (revenu passif), le focus (chantiers), le scroll (calamités).
// Le natif note des faits pendant que l'appli est fermée ; advance() les rejoue dans l'ordre à l'ouverture.

import { BUILDINGS, CalamityKind, FLOOR_LOSS_LEVEL, HIT_MAX, MATERIALS, REPAIRS_AHEAD } from './defs';
import { calamityOfDay, localDay } from './phases';
import {
  Building, Kingdom, building, damageable, floorRecord, hitsPerLevel, hpLeft, nightCap, ratesPerHour, storeCap,
} from './kingdom';
import { closeSites, raiseTier, rebuildMinutes, repairMinutes, ruins, toRepair } from './actions';
import { hash, rng } from './rng';

const HOUR = 3_600_000;
const KEEP_FACTS = 500;

/** Un fait venu du natif (ou de l'appli elle-même). */
export type Fact =
  /** une session de focus, finie ou arrêtée (le chantier en cours est alors annulé) ; « Bloquer 1 h » en est une aussi */
  | { kind: 'focus'; id: string; start: number; end: number; stopped: boolean }
  /** une calamité, déclenchée par le scroll */
  | { kind: 'calamity'; id: string; at: number; level: number };

export function factTime(f: Fact): number {
  return f.kind === 'focus' ? f.end : f.at;
}

/** Ce qui s'est terminé pendant une session de focus. */
export type Done =
  | { kind: 'building'; id: number; rebuild: boolean; upgrade: boolean; repair: boolean }
  | { kind: 'floor'; floors: number };

export interface CalamityResult {
  factId: string;
  at: number;
  level: number;
  /** tombés en ruines sous ce coup */
  ruined: { id: number; type: Building['type'] }[];
  /** abîmés mais encore debout, avec les points qu'il leur reste */
  damaged: { id: number; type: Building['type']; hpLeft: number }[];
  floorLost: boolean;
}

/** Ce qu'advance() a fait, pour la mise en scène et la carte de retour. */
export interface Report {
  done: Done[];
  calamities: CalamityResult[];
  /** paliers atteints pendant ce temps */
  tierUps: number[];
  /** minutes de focus qui n'ont servi à rien (file vide) */
  wasted: number;
  /** minutes perdues en arrêtant un focus en route (dropWork) */
  lost?: number;
  /** un chantier payé a été annulé, ses matériaux sont revenus (closeSites) */
  refunded?: true;
}

export function emptyReport(): Report {
  return { done: [], calamities: [], tierUps: [], wasted: 0 };
}

/**
 * Compte le revenu passif jusqu'à `now`. Les ateliers s'arrêtent quand ils sont pleins (storeCap) ; ce qui est
 * déjà en stock au-dessus reste là.
 */
export function collect(k: Kingdom, now: number): void {
  if (now <= k.clock) return;
  const hours = (now - k.clock) / HOUR;
  const rates = ratesPerHour(k);
  const cap = storeCap(k);
  for (const m of MATERIALS) k.res[m] += Math.min(rates[m] * hours, Math.max(0, cap[m] - k.res[m]));
  k.clock = now;
}

/**
 * Les ruines, puis les bâtiments abîmés, rejoignent d'eux-mêmes la file s'il y a de la place :
 * le focus les relève et les répare, même sans les avoir choisis.
 */
function queueRepairs(k: Kingdom): void {
  const full = () => k.queue.filter((q) => q.kind === 'building' && (q.rebuild || q.repair)).length >= REPAIRS_AHEAD;
  for (const b of ruins(k)) {
    if (full()) return;
    const minutes = rebuildMinutes(b.type);
    b.state = 'site';
    k.queue.push({ kind: 'building', id: b.id, minutesLeft: minutes, minutesTotal: minutes, rebuild: true });
  }
  for (const b of toRepair(k)) {
    if (full()) return;
    const minutes = repairMinutes(b.type, b.damage ?? 0);
    k.queue.push({ kind: 'building', id: b.id, minutesLeft: minutes, minutesTotal: minutes, rebuild: false, repair: true });
  }
}

/** Fait avancer la file de chantiers de `minutes` minutes de focus. */
export function applyFocus(k: Kingdom, minutes: number, report = emptyReport()): Report {
  queueRepairs(k);
  let left = minutes;
  while (left > 0) {
    const q = k.queue[0];
    if (!q) {
      report.wasted += left;
      break;
    }
    const step = Math.min(left, q.minutesLeft);
    q.minutesLeft -= step;
    left -= step;
    if (q.minutesLeft <= 1e-6) {
      k.queue.shift();
      if (q.kind === 'floor') {
        k.floors++;
        k.floorsBest = floorRecord(k);
        report.done.push({ kind: 'floor', floors: k.floors });
      } else {
        const b = building(k, q.id);
        if (b) {
          b.state = 'built';
          delete b.damage;
          delete b.struck;
        }
        report.done.push({ kind: 'building', id: q.id, rebuild: q.rebuild, upgrade: q.upgrade === true, repair: q.repair === true });
      }
      report.tierUps.push(...raiseTier(k));
      queueRepairs(k);
    }
  }
  return report;
}

/**
 * Un focus arrêté en route : le travail en cours repart de zéro (Steven, 16 décembre), réparation comprise. Ce que la
 * session a fini reste fini. Rend les minutes perdues.
 */
function dropWork(k: Kingdom): number {
  const q = k.queue[0];
  if (!q) return 0;
  const lost = q.minutesTotal - q.minutesLeft;
  q.minutesLeft = q.minutesTotal;
  return lost;
}

/**
 * Un coup de la calamité `kind` sur un bâtiment debout : il perd `lost` points de solidité, et tombe en ruines
 * à 0, en gardant la trace de ce qui l'a abattu. Sa réparation déjà en file s'allonge d'autant (le travail fait
 * reste fait) et devient une reconstruction s'il tombe. Rend vrai s'il est tombé.
 */
function strike(k: Kingdom, b: Building, lost: number, kind: CalamityKind): boolean {
  const hp = BUILDINGS[b.type].hp;
  b.damage = Math.min(hp, (b.damage ?? 0) + lost);
  const fell = b.damage >= hp;
  const q = k.queue.find((x) => x.kind === 'building' && x.id === b.id);
  if (q?.kind === 'building') {
    const done = q.minutesTotal - q.minutesLeft;
    q.minutesTotal = repairMinutes(b.type, b.damage);
    q.minutesLeft = Math.max(0, q.minutesTotal - done);
    if (fell) {
      delete q.repair;
      q.rebuild = true;
    }
  }
  if (fell) {
    b.state = q ? 'site' : 'ruin';
    b.struck = kind;
  }
  return fell;
}

/**
 * Une calamité : des bâtiments tirés au sort perdent des points de solidité (plus elle est forte, plus
 * un coup peut en retirer), ceux qui n'en ont plus tombent en ruines ; dès le niveau 3, la tour perd un étage.
 * Toutes les frappes d'un même soir ne touchent pas plus d'un tiers de la cité (nightCap) : ensuite, elles ne reprennent
 * que des bâtiments déjà touchés ce soir-là.
 */
export function applyCalamity(k: Kingdom, level: number, factId: string, at: number, report = emptyReport()): CalamityResult {
  const hits = hitsPerLevel(k) * level;
  const most = Math.min(Math.max(1, level), HIT_MAX);
  const day = localDay(at);
  const touched = new Set(k.night?.day === day ? k.night.ids : []);
  const cap = nightCap(k);
  let pool = damageable(k);
  const rand = rng(hash(`${k.seed}:${factId}`));
  const result: CalamityResult = { factId, at, level, ruined: [], damaged: [], floorLost: false };
  const kind = calamityOfDay(at);
  for (let n = hits; n > 0; n--) {
    if (touched.size >= cap) pool = pool.filter((x) => touched.has(x.id));
    if (!pool.length) break;
    const [b] = pool.splice(Math.floor(rand() * pool.length), 1);
    touched.add(b!.id);
    const lost = 1 + Math.floor(rand() * most);
    if (strike(k, b!, lost, kind)) result.ruined.push({ id: b!.id, type: b!.type });
    else result.damaged.push({ id: b!.id, type: b!.type, hpLeft: hpLeft(b!) });
  }
  if (touched.size) k.night = { day, ids: [...touched] };
  if (level >= FLOOR_LOSS_LEVEL && k.floors > 0) {
    // Le record d'abord (une sauvegarde d'avant les embellissements n'en a pas) : l'étage perdu le garde.
    k.floorsBest = floorRecord(k);
    k.floors--;
    result.floorLost = true;
  }
  report.calamities.push(result);
  return result;
}

/**
 * Combien de bâtiments toucheront les prochaines frappes de ces niveaux, l'une après l'autre, si rien ne change d'ici là :
 * pour le texte des notifications, écrites avant que l'appli ne se rouvre. Le tirage est celui des règles (`id` : le fait que
 * notera le natif), donc le compte est juste. 0 pour une frappe déjà passée.
 */
export function strikesAhead(k: Kingdom, levels: readonly number[], at: number, id: (level: number) => string): number[] {
  const copy = structuredClone(k);
  const done = new Set(k.doneFacts);
  return levels.map((level) => {
    if (done.has(id(level))) return 0;
    const r = applyCalamity(copy, level, id(level), at);
    return r.ruined.length + r.damaged.length;
  });
}

/**
 * Rejoue les faits pas encore appliqués, dans l'ordre, en comptant le revenu entre chacun, puis jusqu'à `now`.
 * On peut l'appeler autant de fois qu'on veut avec les mêmes faits : chacun ne compte qu'une fois.
 */
export function advance(k: Kingdom, facts: readonly Fact[], now: number): Report {
  const report = emptyReport();
  const done = new Set(k.doneFacts);
  const todo = facts
    .filter((f) => !done.has(f.id) && factTime(f) <= now)
    .sort((a, b) => factTime(a) - factTime(b) || a.id.localeCompare(b.id));
  for (const f of todo) {
    collect(k, factTime(f));
    if (f.kind === 'focus') {
      applyFocus(k, Math.max(0, (f.end - f.start) / 60_000), report);
      if (f.stopped) report.lost = (report.lost ?? 0) + dropWork(k);
      // Un chantier ne vit que pendant son blocage : fini, il est bâti ; arrêté, il est annulé et remboursé.
      if (closeSites(k)) report.refunded = true;
    } else applyCalamity(k, f.level, f.id, f.at, report);
    k.doneFacts.push(f.id);
  }
  if (k.doneFacts.length > KEEP_FACTS) k.doneFacts.splice(0, k.doneFacts.length - KEEP_FACTS);
  collect(k, now);
  return report;
}

/** Ce que donnerait `minutes` de focus, sans rien changer : pour montrer l'avancée pendant une session en cours. */
export function previewFocus(k: Kingdom, minutes: number): { kingdom: Kingdom; report: Report } {
  const copy = structuredClone(k);
  const report = applyFocus(copy, minutes);
  return { kingdom: copy, report };
}
