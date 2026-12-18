// Ce que le joueur décide : lancer un chantier (bâtiment, amélioration, étage de la tour), tout réparer.
// Un seul chantier à la fois, et il ne vit que pendant son blocage (Steven, 17 décembre) : rien n'attend, rien ne se
// reprend. Il se paie en le lançant ; si on arrête, il est annulé et ses matériaux reviennent (closeSites).
// La file (k.queue) ne tient donc que lui, en tête, et les réparations, qui la rejoignent aussi d'elles-mêmes (time.ts).
// Déplacer un bâtiment ou le démolir, lui, est gratuit et immédiat.

import {
  BUILDINGS, BuildingType, Cost, LEVEL_PRICE, MATERIALS, Material, REBUILD_FOCUS, STORE, floorSpec, hasLevels,
} from './defs';
import {
  Building, Kingdom, PlaceError, QueueItem, building, floorNeed, isDamaged, levelOf, placeContext, placeError, population,
  storeCap, tierForPop,
} from './kingdom';

/** notBuilt : rien de debout à améliorer ; top : ce bâtiment ne prend pas de niveau. */
export type UpgradeError = 'notBuilt' | 'top';
/**
 * need : l'étage demande encore quelque chose à la cité (floorNeed) ; base : un bâtiment du socle, qu'on ne démolit pas ;
 * busy : un chantier en cours.
 */
export type BuildError = 'locked' | 'cost' | 'need' | PlaceError | 'notRuin' | 'base' | 'busy' | UpgradeError;
export type BuildResult = { ok: true; id?: number } | { ok: false; error: BuildError };

export function canPay(k: Kingdom, cost: Cost): boolean {
  return MATERIALS.every((m) => k.res[m] >= (cost[m] ?? 0));
}

/** Ce qui manque pour payer (vide si on peut). */
export function missing(k: Kingdom, cost: Cost): Cost {
  const out: Cost = {};
  for (const m of MATERIALS) {
    const need = (cost[m] ?? 0) - k.res[m];
    if (need > 0) out[m] = Math.ceil(need);
  }
  return out;
}

/**
 * Les ateliers qu'il faut en plus pour pouvoir payer ce prix un jour (ou autant de niveaux sur ceux qu'on a) : ceux
 * dont la matière coûte plus que ce que les ateliers debout peuvent garder (et que le stock n'a pas déjà). Vide si
 * attendre suffit.
 */
export function workshopsNeeded(k: Kingdom, cost: Cost): Partial<Record<Material, number>> {
  const cap = storeCap(k);
  const out: Partial<Record<Material, number>> = {};
  for (const m of MATERIALS) {
    const need = cost[m] ?? 0;
    if (need > Math.max(cap[m], k.res[m])) out[m] = Math.ceil(need / STORE[m]) - cap[m] / STORE[m];
  }
  return out;
}

function pay(k: Kingdom, cost: Cost): void {
  for (const m of MATERIALS) k.res[m] -= cost[m] ?? 0;
}

function refund(k: Kingdom, cost: Cost): void {
  for (const m of MATERIALS) k.res[m] += cost[m] ?? 0;
}

export function isUnlocked(k: Kingdom, type: BuildingType): boolean {
  return BUILDINGS[type].tier <= k.tier;
}

/** Relever une ruine ou réparer un bâtiment abîmé : aucun matériau payé. */
function isFix(q: QueueItem): boolean {
  return q.kind === 'building' && (q.rebuild || q.repair === true);
}

/** Un chantier payé est là : celui du blocage en cours, ou un reste d'une sauvegarde d'avant. */
export function hasSite(k: Kingdom): boolean {
  return k.queue.some((q) => !isFix(q));
}

/**
 * Annule le chantier payé (et ceux qui attendaient derrière, dans une sauvegarde d'avant) : ses matériaux reviennent, et
 * la cité est comme avant de l'avoir lancé. Sa place est libre ; un atelier qui prenait un niveau retrouve le sien, avec
 * ses dégâts. Les réparations restent. Vrai si quelque chose a été annulé.
 */
export function closeSites(k: Kingdom): boolean {
  const open = k.queue.filter((q) => !isFix(q));
  if (!open.length) return false;
  k.queue = k.queue.filter(isFix);
  let floor = k.floors;
  for (const q of open) {
    if (q.kind === 'floor') {
      refund(k, floorSpec(++floor).cost);
      continue;
    }
    const b = building(k, q.id);
    if (!b) continue;
    if (!q.upgrade) {
      refund(k, q.old?.cost ?? BUILDINGS[b.type].cost);
      k.buildings = k.buildings.filter((x) => x !== b);
      continue;
    }
    refund(k, q.old?.cost ?? upgradeSpec(b.type)?.cost ?? {});
    b.state = 'built';
    const level = q.old ? (q.old.lvl ?? 1) : levelOf(b) - 1;
    if (level > 1) b.lvl = level;
    else delete b.lvl;
    if (q.damage) b.damage = q.damage;
  }
  return true;
}

/**
 * Le blocage dure le temps du chantier : plus de durée à choisir, et pas de plafond, un étage haut demande des
 * heures (Steven, 14 décembre). En minutes entières, arrondies vers le haut ; ce qui dépasse va aux réparations.
 */
export function sessionMinutes(left: number): number {
  return Math.max(1, Math.ceil(left - 1e-6));
}

/** Le prochain étage à lancer (celui d'après, pendant qu'un étage se bâtit). */
export function nextFloor(k: Kingdom): { n: number; cost: Cost; focusMin: number } {
  const n = k.floors + k.queue.filter((q) => q.kind === 'floor').length + 1;
  return { n, ...floorSpec(n) };
}

/** Le palier suit la population : acquis pour de bon, il ne redescend jamais. Rend les paliers gagnés. */
export function raiseTier(k: Kingdom): number[] {
  const up: number[] = [];
  const t = tierForPop(population(k));
  while (k.tier < t) up.push(++k.tier);
  return up;
}

/** Lance un nouveau bâtiment en (i, j) : il passe devant les réparations, comme tout chantier qu'on lance. */
export function startBuild(k: Kingdom, type: BuildingType, i: number, j: number): BuildResult {
  closeSites(k);
  const def = BUILDINGS[type];
  if (!isUnlocked(k, type)) return { ok: false, error: 'locked' };
  if (!canPay(k, def.cost)) return { ok: false, error: 'cost' };
  const place = placeError(k, type, i, j);
  if (place) return { ok: false, error: place };
  pay(k, def.cost);
  const id = k.nextId++;
  k.buildings.push({ id, type, i, j, state: 'site' });
  k.queue.unshift({ kind: 'building', id, minutesLeft: def.focusMin, minutesTotal: def.focusMin, rebuild: false });
  return { ok: true, id };
}

/** Pourquoi ce bâtiment ne peut pas aller en (i, j), ou null s'il le peut. Sa propre place compte comme libre. */
export function moveError(k: Kingdom, id: number, i: number, j: number): PlaceError | 'notBuilt' | null {
  const b = building(k, id);
  if (!b) return 'notBuilt';
  return placeError(k, b.type, i, j, placeContext(k, id));
}

/**
 * Déplace un bâtiment en (i, j) : gratuit, et il garde tout (son état, ses dégâts, son chantier en file et son
 * avancée). Ruines, chantiers et socle compris. Les maisons autour de lui évoluent tout de suite, dans un sens ou dans
 * l'autre : la cité peut passer un palier.
 */
export function moveBuilding(k: Kingdom, id: number, i: number, j: number): BuildResult {
  const error = moveError(k, id, i, j);
  if (error) return { ok: false, error };
  const b = building(k, id)!;
  b.i = i;
  b.j = j;
  raiseTier(k);
  return { ok: true, id };
}

/**
 * Pourquoi ce bâtiment ne peut pas être démoli, ou null s'il le peut (Steven, 16 décembre : la place devient une
 * contrainte, il faut pouvoir en refaire). Le socle reste, et un chantier se finit d'abord (une ruine qu'on relève, non).
 */
export function demolishError(k: Kingdom, id: number): BuildError | null {
  const b = building(k, id);
  if (!b) return 'notBuilt';
  if (b.base) return 'base';
  return b.state === 'site' && !k.queue.some((q) => q.kind === 'building' && q.id === id && q.rebuild) ? 'busy' : null;
}

/** Démolit un bâtiment debout ou en ruines : la place est libre, rien n'est rendu. Sa réparation en file part avec lui. */
export function demolish(k: Kingdom, id: number): BuildResult {
  const error = demolishError(k, id);
  if (error) return { ok: false, error };
  k.buildings = k.buildings.filter((b) => b.id !== id);
  k.queue = k.queue.filter((q) => q.kind !== 'building' || q.id !== id);
  return { ok: true, id };
}

/**
 * Un niveau de plus pour un atelier ou un jardin : il reste le même, au prix de LEVEL_PRICE neufs, autant de fois qu'on
 * veut. null pour ce qui ne s'améliore pas : une maison évolue toute seule (homeLevel), une belle chose est ce qu'elle est.
 */
export function upgradeSpec(type: BuildingType): { cost: Cost; focusMin: number } | null {
  if (!hasLevels(type)) return null;
  const def = BUILDINGS[type];
  const cost: Cost = {};
  for (const m of MATERIALS) if (def.cost[m]) cost[m] = def.cost[m]! * LEVEL_PRICE;
  return { cost, focusMin: def.focusMin * LEVEL_PRICE };
}

/** Pourquoi ce bâtiment ne peut pas être amélioré maintenant, ou null s'il le peut. */
export function upgradeError(k: Kingdom, id: number): BuildError | null {
  const b = building(k, id);
  if (!b || b.state !== 'built') return 'notBuilt';
  const up = upgradeSpec(b.type);
  if (!up) return 'top';
  if (!isUnlocked(k, b.type)) return 'locked';
  if (!canPay(k, up.cost)) return 'cost';
  return null;
}

/**
 * L'atelier (ou le jardin) de ce type qui prend le prochain niveau quand la place manque pour en bâtir un autre : debout, le plus
 * petit niveau d'abord (le plus ancien à égalité). Rien si aucun n'est debout.
 */
export function workshopToLevel(k: Kingdom, type: BuildingType): Building | undefined {
  if (!hasLevels(type)) return undefined;
  return k.buildings
    .filter((b) => b.type === type && b.state === 'built')
    .sort((a, b) => levelOf(a) - levelOf(b) || a.id - b.id)[0];
}

/**
 * Donne un niveau à un atelier ou à un jardin, sur place : il paie et passe en chantier. Pendant les travaux il ne loge personne, ne produit et ne garde rien, mais aucune calamité
 * ne le touche. Un bâtiment du socle le reste. Abîmé, il sort des travaux neuf : sa réparation en file est retirée.
 */
export function startUpgrade(k: Kingdom, id: number): BuildResult {
  closeSites(k);
  const error = upgradeError(k, id);
  if (error) return { ok: false, error };
  const b = building(k, id)!;
  const up = upgradeSpec(b.type)!;
  pay(k, up.cost);
  const repair = k.queue.findIndex((q) => q.kind === 'building' && q.id === id);
  if (repair >= 0) k.queue.splice(repair, 1);
  const was = b.damage ? { damage: b.damage } : {};
  delete b.damage;
  b.lvl = levelOf(b) + 1;
  b.state = 'site';
  k.queue.unshift({ kind: 'building', id, minutesLeft: up.focusMin, minutesTotal: up.focusMin, rebuild: false, upgrade: true, ...was });
  return { ok: true, id };
}

/** Lance l'étage suivant de la tour. */
export function startFloor(k: Kingdom): BuildResult {
  closeSites(k);
  const f = nextFloor(k);
  const need = floorNeed(k, f.n);
  if (need && !need.met) return { ok: false, error: 'need' };
  if (!canPay(k, f.cost)) return { ok: false, error: 'cost' };
  pay(k, f.cost);
  k.queue.unshift({ kind: 'floor', minutesLeft: f.focusMin, minutesTotal: f.focusMin });
  return { ok: true };
}

/** Minutes de focus pour relever une ruine de ce type. */
export function rebuildMinutes(type: BuildingType): number {
  return BUILDINGS[type].focusMin * REBUILD_FOCUS;
}

/** Minutes de focus pour réparer `lost` points de solidité : la part d'une reconstruction. */
export function repairMinutes(type: BuildingType, lost: number): number {
  return (rebuildMinutes(type) * Math.min(lost, BUILDINGS[type].hp)) / BUILDINGS[type].hp;
}

/** Met en file la reconstruction d'une ruine, ou la réparation d'un bâtiment abîmé : aucun matériau. */
function queueFix(k: Kingdom, b: Building): void {
  if (b.state === 'ruin') {
    const minutes = rebuildMinutes(b.type);
    b.state = 'site';
    k.queue.push({ kind: 'building', id: b.id, minutesLeft: minutes, minutesTotal: minutes, rebuild: true });
  } else {
    const minutes = repairMinutes(b.type, b.damage ?? 0);
    k.queue.push({ kind: 'building', id: b.id, minutesLeft: minutes, minutesTotal: minutes, rebuild: false, repair: true });
  }
}

/** Relève une ruine sur place : aucun matériau, la moitié du focus. */
export function startRebuild(k: Kingdom, id: number): BuildResult {
  const b = building(k, id);
  if (!b || b.state !== 'ruin') return { ok: false, error: 'notRuin' };
  queueFix(k, b);
  return { ok: true, id };
}

/** Les ruines, dans l'ordre où elles rejoignent d'elles-mêmes la file de chantiers. */
export function ruins(k: Kingdom) {
  return k.buildings.filter((b) => b.state === 'ruin');
}

/** Est-il déjà en file (chantier, reconstruction ou réparation) ? */
export function inQueue(k: Kingdom, id: number): boolean {
  return k.queue.some((q) => q.kind === 'building' && q.id === id);
}

/** Les bâtiments abîmés pas encore en réparation, les plus touchés d'abord : ils rejoignent la file après les ruines. */
export function toRepair(k: Kingdom): Building[] {
  return k.buildings
    .filter((b) => isDamaged(b) && !inQueue(k, b.id))
    .sort((a, b) => (b.damage ?? 0) / BUILDINGS[b.type].hp - (a.damage ?? 0) / BUILDINGS[a.type].hp);
}

// --- Les réparations -------------------------------------------------------------------------------
// Elles se font toutes d'un coup (Steven, 14 décembre) ; un blocage qui n'a pas suffi garde son avancée.

/** Ce qu'il reste à relever et à réparer dans toute la cité, en file ou pas encore : les minutes, et combien de bâtiments. */
export function repairsWork(k: Kingdom): { left: number; total: number; count: number } {
  const out = { left: 0, total: 0, count: 0 };
  for (const q of k.queue) {
    if (!isFix(q)) continue;
    out.left += q.minutesLeft;
    out.total += q.minutesTotal;
    out.count++;
  }
  for (const b of k.buildings) {
    if (inQueue(k, b.id)) continue;
    const minutes = b.state === 'ruin' ? rebuildMinutes(b.type) : isDamaged(b) ? repairMinutes(b.type, b.damage ?? 0) : 0;
    if (minutes <= 0) continue;
    out.left += minutes;
    out.total += minutes;
    out.count++;
  }
  return out;
}

/** Ces bâtiments-là, les plus urgents d'abord : la cité pose une pastille au-dessus de chacun. */
export function toFix(k: Kingdom): Building[] {
  const queued = k.queue.flatMap((q) => (q.kind === 'building' && isFix(q) ? building(k, q.id) ?? [] : []));
  return [...queued, ...ruins(k), ...toRepair(k)];
}

/**
 * Tout réparer d'un coup : chaque ruine et chaque bâtiment abîmé rejoint la file, les ruines d'abord ; `first`, s'il est
 * donné, passe tout devant. Rend ce qu'il reste en tout, en minutes : le temps du blocage qui répare toute la cité.
 */
export function repairAll(k: Kingdom, first?: number): number {
  closeSites(k);
  for (const b of ruins(k)) queueFix(k, b);
  for (const b of toRepair(k)) queueFix(k, b);
  const rank = (q: QueueItem) => (q.kind === 'building' && q.id === first ? 0 : q.kind === 'building' && q.rebuild ? 1 : 2);
  k.queue.sort((a, b) => rank(a) - rank(b));
  return repairsWork(k).left;
}
