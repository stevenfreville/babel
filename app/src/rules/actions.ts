// Ce que le joueur décide : lancer un chantier (bâtiment, amélioration, étage de la tour, reconstruction).
// Les réparations, elles, se lancent d'elles-mêmes (time.ts).
// Le chantier se paie tout de suite, puis n'avance que pendant le focus (time.ts).
// Déplacer un bâtiment, lui, est gratuit et immédiat.

import { BUILDINGS, BuildingType, Cost, MATERIALS, Material, QUEUE_MAX, REBUILD_FOCUS, STORE, UPGRADE, floorSpec } from './defs';
import { Building, Kingdom, PlaceError, building, isDamaged, placeContext, placeError, storeCap } from './kingdom';

/** upgradeOnly : ce bâtiment s'obtient en améliorant ; notBuilt : rien de debout à améliorer ; top : déjà au plus haut. */
export type UpgradeError = 'notBuilt' | 'top';
/** intact : debout et en bon état, rien à faire passer en tête de file. */
export type BuildError = 'queueFull' | 'locked' | 'cost' | PlaceError | 'notRuin' | 'upgradeOnly' | 'intact' | UpgradeError;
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
 * Les ateliers qu'il faut en plus pour pouvoir payer ce prix un jour : ceux dont la matière coûte plus que ce que
 * les ateliers debout peuvent garder (et que le stock n'a pas déjà). Vide si attendre suffit.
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

export function isUnlocked(k: Kingdom, type: BuildingType): boolean {
  return BUILDINGS[type].tier <= k.tier;
}

export function queueFull(k: Kingdom): boolean {
  return k.queue.length >= QUEUE_MAX;
}

/** Le prochain étage à lancer (en comptant ceux déjà en file). */
export function nextFloor(k: Kingdom): { n: number; cost: Cost; focusMin: number } {
  const n = k.floors + k.queue.filter((q) => q.kind === 'floor').length + 1;
  return { n, ...floorSpec(n) };
}

/** Lance un nouveau bâtiment sur la case (i, j). */
export function startBuild(k: Kingdom, type: BuildingType, i: number, j: number): BuildResult {
  const def = BUILDINGS[type];
  if (def.upgradeOf) return { ok: false, error: 'upgradeOnly' };
  if (queueFull(k)) return { ok: false, error: 'queueFull' };
  if (!isUnlocked(k, type)) return { ok: false, error: 'locked' };
  if (!canPay(k, def.cost)) return { ok: false, error: 'cost' };
  const place = placeError(k, type, i, j);
  if (place) return { ok: false, error: place };
  pay(k, def.cost);
  const id = k.nextId++;
  k.buildings.push({ id, type, i, j, state: 'site' });
  k.queue.push({ kind: 'building', id, minutesLeft: def.focusMin, minutesTotal: def.focusMin, rebuild: false });
  return { ok: true, id };
}

/** Pourquoi ce bâtiment ne peut pas aller en (i, j), ou null s'il le peut. Ses propres cases comptent comme libres. */
export function moveError(k: Kingdom, id: number, i: number, j: number): PlaceError | 'notBuilt' | null {
  const b = building(k, id);
  if (!b) return 'notBuilt';
  return placeError(k, b.type, i, j, placeContext(k, id));
}

/**
 * Déplace un bâtiment sur la case (i, j), son nouveau coin : gratuit, et il garde tout (son état, ses dégâts,
 * son chantier en file et son avancée). Ruines, chantiers et socle compris.
 */
export function moveBuilding(k: Kingdom, id: number, i: number, j: number): BuildResult {
  const error = moveError(k, id, i, j);
  if (error) return { ok: false, error };
  const b = building(k, id)!;
  b.i = i;
  b.j = j;
  return { ok: true, id };
}

/** L'amélioration d'un type : ce qu'il devient, et la différence de prix et de focus. null s'il est au plus haut. */
export function upgradeSpec(from: BuildingType): { to: BuildingType; cost: Cost; focusMin: number } | null {
  const to = UPGRADE[from];
  if (!to) return null;
  const a = BUILDINGS[from];
  const b = BUILDINGS[to];
  const cost: Cost = {};
  for (const m of MATERIALS) {
    const d = (b.cost[m] ?? 0) - (a.cost[m] ?? 0);
    if (d > 0) cost[m] = d;
  }
  return { to, cost, focusMin: Math.max(0, b.focusMin - a.focusMin) };
}

/** Pourquoi ce bâtiment ne peut pas être amélioré maintenant, ou null s'il le peut. */
export function upgradeError(k: Kingdom, id: number): BuildError | null {
  const b = building(k, id);
  if (!b || b.state !== 'built') return 'notBuilt';
  const up = upgradeSpec(b.type);
  if (!up) return 'top';
  if (!isUnlocked(k, up.to)) return 'locked';
  if (queueFull(k)) return 'queueFull';
  if (!canPay(k, up.cost)) return 'cost';
  return null;
}

/** Les bâtiments qu'on peut améliorer tout de suite (débloqués, payables, file pas pleine) : ceux qui ont une flèche. */
export function upgradable(k: Kingdom): Building[] {
  return k.buildings.filter((b) => b.state === 'built' && upgradeError(k, b.id) === null);
}

/**
 * Améliore un bâtiment sur place : il paie la différence et passe en chantier sous sa nouvelle forme.
 * Pendant les travaux il ne loge personne et ne produit rien, mais aucune calamité ne le touche.
 * Un bâtiment du socle le reste. Abîmé, il sort des travaux neuf : sa réparation en file est retirée.
 */
export function startUpgrade(k: Kingdom, id: number): BuildResult {
  const error = upgradeError(k, id);
  if (error) return { ok: false, error };
  const b = building(k, id)!;
  const up = upgradeSpec(b.type)!;
  pay(k, up.cost);
  const repair = k.queue.findIndex((q) => q.kind === 'building' && q.id === id);
  if (repair >= 0) k.queue.splice(repair, 1);
  delete b.damage;
  b.type = up.to;
  b.state = 'site';
  k.queue.push({ kind: 'building', id, minutesLeft: up.focusMin, minutesTotal: up.focusMin, rebuild: false, upgrade: true });
  return { ok: true, id };
}

/** Lance l'étage suivant de la tour. */
export function startFloor(k: Kingdom): BuildResult {
  if (queueFull(k)) return { ok: false, error: 'queueFull' };
  const f = nextFloor(k);
  if (!canPay(k, f.cost)) return { ok: false, error: 'cost' };
  pay(k, f.cost);
  k.queue.push({ kind: 'floor', minutesLeft: f.focusMin, minutesTotal: f.focusMin });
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

/** Relève une ruine sur place : aucun matériau, la moitié du focus. */
export function startRebuild(k: Kingdom, id: number): BuildResult {
  const b = building(k, id);
  if (!b || b.state !== 'ruin') return { ok: false, error: 'notRuin' };
  if (queueFull(k)) return { ok: false, error: 'queueFull' };
  const minutes = rebuildMinutes(b.type);
  b.state = 'site';
  k.queue.push({ kind: 'building', id, minutesLeft: minutes, minutesTotal: minutes, rebuild: true });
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

/**
 * Fait libérer une place dans la file pleine : la dernière réparation ou reconstruction pas encore entamée
 * en sort (aucun matériau payé, aucune minute faite : rien n'est perdu, elle reviendra d'elle-même).
 * Un chantier payé n'en sort jamais. false s'il n'y a rien à sortir.
 */
function makeRoom(k: Kingdom, keep: number): boolean {
  for (let n = k.queue.length - 1; n >= 0; n--) {
    const q = k.queue[n]!;
    if (q.kind !== 'building' || q.id === keep || !(q.rebuild || q.repair) || q.minutesLeft < q.minutesTotal - 1e-9) continue;
    k.queue.splice(n, 1);
    const b = building(k, q.id);
    if (b && q.rebuild) b.state = 'ruin';
    return true;
  }
  return false;
}

/**
 * Ce bâtiment d'abord : son chantier passe en tête de file, ou sa réparation, ou la reconstruction de sa
 * ruine (mises en file si elles n'y sont pas encore). Le chantier doublé garde son avancée.
 * C'est ce que fait « Réparer » ou « Relever » dans la fiche d'un bâtiment, juste avant le focus.
 */
export function putFirst(k: Kingdom, id: number): BuildResult {
  const b = building(k, id);
  if (!b) return { ok: false, error: 'notBuilt' };
  let at = k.queue.findIndex((q) => q.kind === 'building' && q.id === id);
  if (at < 0) {
    if (b.state !== 'ruin' && !isDamaged(b)) return { ok: false, error: 'intact' };
    if (queueFull(k) && !makeRoom(k, id)) return { ok: false, error: 'queueFull' };
    if (b.state === 'ruin') {
      const minutes = rebuildMinutes(b.type);
      b.state = 'site';
      k.queue.push({ kind: 'building', id, minutesLeft: minutes, minutesTotal: minutes, rebuild: true });
    } else {
      const minutes = repairMinutes(b.type, b.damage ?? 0);
      k.queue.push({ kind: 'building', id, minutesLeft: minutes, minutesTotal: minutes, rebuild: false, repair: true });
    }
    at = k.queue.length - 1;
  }
  const [item] = k.queue.splice(at, 1);
  k.queue.unshift(item!);
  return { ok: true, id };
}
