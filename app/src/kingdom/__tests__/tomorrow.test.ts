import { describe, expect, it } from 'vitest';
import type { Settings } from '../settings';
import { applyDue, changeRules, nextMidnight } from '../tomorrow';

const insta = { pkg: 'com.instagram', name: 'Instagram' };
const tiktok = { pkg: 'com.tiktok', name: 'TikTok' };
// le 9 décembre 2026 à 21 h, heure du téléphone
const NOW = new Date(2026, 11, 9, 21).getTime();
const MIDNIGHT = new Date(2026, 11, 10).getTime();
const base: Settings = { v: 1, apps: [insta], limit: 60, introDone: true };

describe('la limite et les applis ne changent qu’à minuit', () => {
  it('prend le prochain minuit', () => {
    expect(nextMidnight(NOW)).toBe(MIDNIGHT);
  });

  it('monter la limite attend demain', () => {
    const s = changeRules(base, { limit: 120 }, NOW);
    expect(s.limit).toBe(60);
    expect(s.next).toEqual({ from: MIDNIGHT, limit: 120 });
  });

  it('baisser la limite attend demain aussi', () => {
    const s = changeRules(base, { limit: 30 }, NOW);
    expect(s.limit).toBe(60);
    expect(s.next?.limit).toBe(30);
  });

  it('retirer une appli attend demain', () => {
    const s = changeRules(base, { apps: [] }, NOW);
    expect(s.apps).toEqual([insta]);
    expect(s.next).toEqual({ from: MIDNIGHT, apps: [] });
  });

  it('revenir à la valeur du jour annule le changement', () => {
    const s = changeRules(changeRules(base, { limit: 120 }, NOW), { limit: 60 }, NOW);
    expect(s.next).toBeUndefined();
    const a = changeRules(changeRules(base, { apps: [] }, NOW), { apps: [insta] }, NOW);
    expect(a.next).toBeUndefined();
  });

  it('garde la limite et les applis de demain ensemble', () => {
    const s = changeRules(changeRules(base, { limit: 90 }, NOW), { apps: [insta, tiktok] }, NOW);
    expect(s.next).toEqual({ from: MIDNIGHT, limit: 90, apps: [insta, tiktok] });
  });

  it('à minuit, le choix de demain devient celui du jour', () => {
    const s = changeRules(changeRules(base, { limit: 90 }, NOW), { apps: [tiktok] }, NOW);
    expect(applyDue(s, MIDNIGHT - 1)).toBe(s);
    const d = applyDue(s, MIDNIGHT);
    expect(d.limit).toBe(90);
    expect(d.apps).toEqual([tiktok]);
    expect(d.next).toBeUndefined();
  });

  it('un nouveau changement le lendemain compte pour le surlendemain', () => {
    const s = changeRules(base, { limit: 90 }, NOW);
    const later = MIDNIGHT + 10 * 3_600_000;
    const t = changeRules(s, { limit: 120 }, later);
    expect(t.limit).toBe(90);
    expect(t.next).toEqual({ from: nextMidnight(later), limit: 120 });
  });

  it('pendant le premier lancement, tout compte tout de suite', () => {
    const s = changeRules({ ...base, introDone: false }, { limit: 120 }, NOW);
    expect(s.limit).toBe(120);
    expect(s.next).toBeUndefined();
  });

  it('tant qu’aucune appli n’est suivie, tout compte tout de suite', () => {
    const s = changeRules({ ...base, apps: [] }, { apps: [tiktok] }, NOW);
    expect(s.apps).toEqual([tiktok]);
    expect(s.next).toBeUndefined();
  });
});
