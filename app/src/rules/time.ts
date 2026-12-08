// Ce qui fait avancer le royaume : le temps (revenu passif), le focus (chantiers), le scroll (calamités).
// Le natif note des faits pendant que l'appli est fermée ; advance() les rejoue dans l'ordre à l'ouverture.

import { DAMAGE_CAP, DAMAGE_PER, FLOOR_LOSS_LEVEL, MATERIALS, QUEUE_MAX } from './defs';
import { Building, Kingdom, building, damageable, population, ratesPerHour, tierForPop } from './kingdom';
import { rebuildMinutes, ruins } from './actions';
import { hash, rng } from './rng';

const HOUR = 3_600_000;
const KEEP_FACTS = 500;

/** Un fait venu du natif (ou de l'appli elle-même). */
export type Fact =
  /** une session de focus, finie ou arrêtée ; « Bloquer 1 h » en est une aussi */
  | { kind: 'focus'; id: string; start: number; end: number; stopped: boolean }
  /** une calamité, déclenchée par le scroll */
  | { kind: 'calamity'; id: string; at: number; level: number };

export function factTime(f: Fact): number {
  return f.kind === 'focus' ? f.end : f.at;
}

/** Ce qui s'est terminé pendant une session de focus. */
export type Done = { kind: 'building'; id: number; rebuild: boolean; upgrade: boolean } | { kind: 'floor'; floors: number };

export interface CalamityResult {
  factId: string;
  at: number;
  level: number;
  ruined: { id: number; type: Building['type'] }[];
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
}

export function emptyReport(): Report {
  return { done: [], calamities: [], tierUps: [], wasted: 0 };
}

/** Compte le revenu passif jusqu'à `now`. */
export function collect(k: Kingdom, now: number): void {
  if (now <= k.clock) return;
  const hours = (now - k.clock) / HOUR;
  const rates = ratesPerHour(k);
  for (const m of MATERIALS) k.res[m] += rates[m] * hours;
  k.clock = now;
}

function updateTier(k: Kingdom, report: Report): void {
  const t = tierForPop(population(k));
  while (k.tier < t) {
    k.tier++;
    report.tierUps.push(k.tier);
  }
}

/** Les ruines rejoignent d'elles-mêmes la file s'il y a de la place : le focus les relève, même sans les avoir choisies. */
function queueRuins(k: Kingdom): void {
  for (const b of ruins(k)) {
    if (k.queue.length >= QUEUE_MAX) return;
    const minutes = rebuildMinutes(b.type);
    b.state = 'site';
    k.queue.push({ kind: 'building', id: b.id, minutesLeft: minutes, minutesTotal: minutes, rebuild: true });
  }
}

/** Fait avancer la file de chantiers de `minutes` minutes de focus. */
export function applyFocus(k: Kingdom, minutes: number, report = emptyReport()): Report {
  queueRuins(k);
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
    if (q.minutesLeft <= 1e-9) {
      k.queue.shift();
      if (q.kind === 'floor') {
        k.floors++;
        report.done.push({ kind: 'floor', floors: k.floors });
      } else {
        const b = building(k, q.id);
        if (b) b.state = 'built';
        report.done.push({ kind: 'building', id: q.id, rebuild: q.rebuild, upgrade: q.upgrade === true });
      }
      updateTier(k, report);
      queueRuins(k);
    }
  }
  return report;
}

/** Une calamité : des bâtiments tirés au sort tombent en ruines ; dès le niveau 3, la tour perd un étage. */
export function applyCalamity(k: Kingdom, level: number, factId: string, at: number, report = emptyReport()): CalamityResult {
  const per = Math.min(DAMAGE_CAP, Math.max(1, Math.floor(population(k) / DAMAGE_PER)));
  const pool = damageable(k);
  const rand = rng(hash(`${k.seed}:${factId}`));
  const result: CalamityResult = { factId, at, level, ruined: [], floorLost: false };
  for (let n = per * level; n > 0 && pool.length > 0; n--) {
    const [b] = pool.splice(Math.floor(rand() * pool.length), 1);
    b!.state = 'ruin';
    result.ruined.push({ id: b!.id, type: b!.type });
  }
  if (level >= FLOOR_LOSS_LEVEL && k.floors > 0) {
    k.floors--;
    result.floorLost = true;
  }
  report.calamities.push(result);
  return result;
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
    if (f.kind === 'focus') applyFocus(k, Math.max(0, (f.end - f.start) / 60_000), report);
    else applyCalamity(k, f.level, f.id, f.at, report);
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
