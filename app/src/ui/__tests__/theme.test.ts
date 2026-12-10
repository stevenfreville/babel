// Le passage du jour à la nuit : les palettes intermédiaires restent des couleurs lisibles par React Native.

import { describe, expect, it } from 'vitest';
import { DAY, NIGHT, mixPalette } from '../theme';

describe('mixPalette', () => {
  it('commence au jour et finit à la nuit', () => {
    expect(mixPalette(0)).toBe(DAY);
    expect(mixPalette(1)).toBe(NIGHT);
  });

  it('donne une couleur valide à chaque clé', () => {
    for (let k = 0.1; k < 1; k += 0.1) {
      for (const [key, v] of Object.entries(mixPalette(k))) {
        if (typeof v !== 'string') continue;
        expect(v, key).toMatch(key === 'veilRgb' ? /^\d+, \d+, \d+$/ : /^rgba\(\d+, \d+, \d+, [\d.]+\)$/);
      }
    }
  });

  it('passe par le milieu', () => {
    const mid = mixPalette(0.5);
    const red = (c: string) => parseInt(c.slice(1, 3), 16);
    expect(mid.text).toContain(`rgba(${Math.round((red(DAY.text) + red(NIGHT.text)) / 2)},`);
  });
});
