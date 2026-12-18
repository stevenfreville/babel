import { describe, expect, it } from 'vitest';
import {
  CALAMITY_KINDS, MENACE, applyCalamity, applyFocus, building, calamityOfDay, menacePercent, menacePhase, nearestFree,
  newKingdom, startBuild, startRebuild,
} from '..';

describe('les phases de la calamité (limite 1 h)', () => {
  const L = 60;

  it('suit les seuils : calme, ombre, approche, présage, frappe', () => {
    expect(menacePhase(29, L).phase).toBe('calme');
    expect(menacePhase(30, L).phase).toBe('ombre');
    expect(menacePhase(45, L).phase).toBe('approche');
    expect(menacePhase(60, L).phase).toBe('presage');
    expect(menacePhase(70, L).phase).toBe('frappe');
  });

  it('fait avancer la masse de l’horizon jusqu’au-dessus de la cité, sans jamais reculer', () => {
    expect(menacePhase(10, L).approach).toBe(0);
    expect(menacePhase(30, L).approach).toBeCloseTo(0.05);
    expect(menacePhase(45, L).approach).toBeCloseTo(0.4);
    expect(menacePhase(60, L).approach).toBeCloseTo(0.8);
    expect(menacePhase(70, L).approach).toBe(1);
    let last = 0;
    for (let m = 0; m <= 200; m += 0.5) {
      const a = menacePhase(m, L).approach;
      expect(a).toBeGreaterThanOrEqual(last);
      last = a;
    }
  });

  it('compte les minutes avant la prochaine frappe, dès qu’elle est en vue', () => {
    expect(menacePhase(20, L).strikeIn).toBeNull();
    expect(menacePhase(50, L).strikeIn).toBe(20);
    expect(menacePhase(60, L).strikeIn).toBe(MENACE.firstCalamityAfter);
    expect(menacePhase(72, L)).toMatchObject({ level: 1, strikeIn: 28 });
    expect(menacePhase(100, L)).toMatchObject({ level: 2, strikeIn: 30 });
    expect(menacePhase(130, L).level).toBe(3);
  });

  it('reste calme sans limite', () => {
    expect(menacePhase(500, 0)).toMatchObject({ phase: 'calme', approach: 0 });
  });

  it('un présage vu en retard laisse quand même ses 10 minutes : toutes les frappes attendent autant', () => {
    expect(menacePhase(95, L, 35)).toMatchObject({ phase: 'presage', strikeIn: 10, approach: 0.8 });
    expect(menacePhase(104, L, 35).phase).toBe('presage');
    expect(menacePhase(105, L, 35)).toMatchObject({ phase: 'frappe', level: 1, strikeIn: 30 });
    expect(menacePhase(50, L, 35).phase).toBe('approche');
  });

  it('éloignée par « Bloquer 1 h », il n’y a plus rien en vue', () => {
    for (const m of [50, 65, 75, 140]) expect(menacePhase(m, L, 0, true)).toEqual({ phase: 'calme', approach: 0, level: 0, strikeIn: null });
  });
});

describe('la calamité du soir', () => {
  const DAY = 86_400_000;
  const start = new Date(2026, 11, 8, 21, 0).getTime();

  it('reste la même toute la journée', () => {
    const evening = calamityOfDay(start);
    expect(calamityOfDay(new Date(2026, 11, 8, 0, 5).getTime())).toBe(evening);
    expect(calamityOfDay(new Date(2026, 11, 8, 23, 55).getTime())).toBe(evening);
  });

  it('change chaque soir, et passe par toutes les calamités', () => {
    const seen = new Set<string>();
    let yesterday = calamityOfDay(start - DAY);
    for (let d = 0; d < 120; d++) {
      const today = calamityOfDay(start + d * DAY);
      expect(today).not.toBe(yesterday);
      seen.add(today);
      yesterday = today;
    }
    expect([...seen].sort()).toEqual([...CALAMITY_KINDS].sort());
  });
});

describe('la Menace affichée, de 0 à 100', () => {
  it('suit la part de la limite, sans arrondir vers le haut', () => {
    expect(menacePercent(0, 60)).toBe(0);
    expect(menacePercent(30, 60)).toBe(50);
    expect(menacePercent(45, 60)).toBe(75);
    expect(menacePercent(59.9, 60)).toBe(99);
    expect(menacePercent(60, 60)).toBe(100);
  });
  it('reste à 100 au-delà de la limite', () => {
    expect(menacePercent(60 + MENACE.firstCalamityAfter + 90, 60)).toBe(100);
  });
  it('vaut 0 sans limite ou avec un compteur négatif', () => {
    expect(menacePercent(40, 0)).toBe(0);
    expect(menacePercent(-5, 60)).toBe(0);
  });
});

describe('la trace sur les ruines', () => {
  it('une ruine garde la calamité du soir qui l’a abattue, jusqu’à ce qu’elle soit relevée', () => {
    const T0 = Date.UTC(2026, 11, 8, 20);
    const k = newKingdom(T0, 7);
    k.res = { wood: 10_000, brick: 10_000, marble: 10_000 };
    for (let n = 0; n < 6; n++) {
      const at = nearestFree(k, 'house')!;
      startBuild(k, 'house', at.i, at.j);
      applyFocus(k, 25);
    }
    let r = applyCalamity(k, 3, 't0', T0);
    for (let n = 1; r.ruined.length === 0 && n < 30; n++) r = applyCalamity(k, 3, `t${n}`, T0);
    const fell = r.ruined[0]!;
    expect(building(k, fell.id)?.struck).toBe(calamityOfDay(T0));
    for (const d of r.damaged) expect(building(k, d.id)?.struck).toBeUndefined();
    expect(startRebuild(k, fell.id).ok).toBe(true);
    applyFocus(k, 600);
    expect(building(k, fell.id)?.state).toBe('built');
    expect(building(k, fell.id)?.struck).toBeUndefined();
  });
});
