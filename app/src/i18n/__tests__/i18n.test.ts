// Les deux langues : mêmes clés, le français inchangé, l'anglais sans tiret long ni mot interdit
// (docs/marketing/fondations.md, sections 5 et 6).

import { afterAll, describe, expect, it } from 'vitest';
import { BUILDINGS, BuildingType, EMBELLISH, TIERS } from '../../rules';
import { aName, amount, atTier, buildGain, calamityName, minutes, minutesShort, ownName, perHour, price, struckWhen, theName } from '../../ui/words';
import { en } from '../en';
import { fr } from '../fr';
import { hour, pickLang, setLang, t } from '..';

afterAll(() => setLang('en'));

/** 14 h 45 et 9 h 05, heure locale. */
const at = (h: number, m: number) => new Date(2026, 11, 9, h, m).getTime();

describe('les deux tables', () => {
  it('ont les mêmes clés', () => {
    expect(Object.keys(en).sort()).toEqual(Object.keys(fr).sort());
  });

  it('choisissent la langue du téléphone, l’anglais par défaut', () => {
    expect(pickLang(['fr'])).toBe('fr');
    expect(pickLang(['en', 'fr'])).toBe('en');
    expect(pickLang(['de', 'fr'])).toBe('fr');
    expect(pickLang(['de', 'en', 'fr'])).toBe('en');
    expect(pickLang(['de'])).toBe('en');
    expect(pickLang([null, undefined])).toBe('en');
  });
});

describe('le français, inchangé', () => {
  it('écrit les durées, les gains et les heures comme avant', () => {
    setLang('fr');
    expect(minutes(25)).toBe('25 min');
    expect(minutes(60)).toBe('1 h');
    expect(minutes(65)).toBe('1 h 05');
    expect(minutesShort(90)).toBe('1 h 30');
    expect(perHour(1.5)).toBe('+1,5/h');
    expect(perHour(0)).toBe('0/h');
    expect(buildGain('sawmill').said).toMatch(/^\+\d+ bois par heure$/);
    expect(hour(at(14, 45))).toBe('14 h 45');
    expect(hour(at(9, 5))).toBe('9 h 05');
  });

  it('écrit les matières en court dès 1 000', () => {
    setLang('fr');
    expect(amount(0)).toBe('0');
    expect(amount(999)).toBe('999');
    expect(amount(1000)).toBe('1K');
    expect(amount(1290)).toBe('1,2K');
    expect(amount(9999)).toBe('9,9K');
    expect(amount(12_345)).toBe('12K');
    expect(amount(999_999)).toBe('999K');
    expect(amount(1_000_000)).toBe('1M');
    expect(amount(1_250_000)).toBe('1,2M');
    expect(amount(3_400_000_000)).toBe('3,4Md');
    // Un prix ne s'écrit jamais moins cher qu'il n'est.
    expect(price(1000)).toBe('1K');
    expect(price(1010)).toBe('1,1K');
    expect(price(9950)).toBe('10K');
    expect(price(999_950)).toBe('1M');
    expect(price(40)).toBe('40');
  });

  it('accorde les noms et les phrases', () => {
    setLang('fr');
    expect(ownName('house')).toBe('ta maison');
    expect(ownName('floor', 6)).toBe('l\'étage 6');
    expect(theName('market')).toBe('Le marché');
    expect(theName('fountain')).toBe('La fontaine');
    expect(aName('garden')).toBe('un jardin');
    expect(aName('statue')).toBe('une statue');
    expect(atTier(1)).toBe('Au Bourg');
    expect(atTier(2)).toBe('À la Ville');
    expect(atTier(3)).toBe('À l\'Empire');
    expect(t('tier.becomes', 1)).toBe('Le village devient un bourg');
    expect(t('tier.cardTitle', 2)).toBe('Ta cité devient une ville');
    expect(t('will.finish', 'Le marché', 'market', 'finished')).toBe('Le marché sera fini pendant ce blocage.');
    expect(t('done.building', 'Ton jardin', 'garden', 'ready')).toBe('Ton jardin est prêt');
    expect(t('need.what', 'fineHome', 10)).toBe('10 maisons de niveau 3');
    expect(t('will.finish', 'La fontaine', 'fountain', 'repaired')).toBe('La fontaine sera réparée pendant ce blocage.');
    expect(t('done.building', 'Ta maison', 'house', 'built')).toBe('Ta maison est debout');
    expect(t('omen.sub', '10 min', true)).toBe('Encore 10 min d\'applis et elle frappe encore.');
    expect(t('apps.count', 0, false)).toBe('Aucune appli suivie pour l’instant');
    expect(calamityName('fire')).toBe('La pluie de feu');
    expect(struckWhen(at(10, 0), at(20, 0))).toBe('Aujourd’hui');
    expect(struckWhen(at(10, 0) - 3 * 86_400_000, at(20, 0))).toBe('Il y a 3 jours');
    expect(t('name.building', 'brickworks')).toBe(BUILDINGS.brickworks.name);
    expect(t('name.tier', 1)).toBe(TIERS[1]!.name);
  });
});

describe('l’anglais', () => {
  it('écrit les formats américains', () => {
    setLang('en', false);
    expect(minutes(25)).toBe('25 min');
    expect(minutes(60)).toBe('1 hr');
    expect(minutes(65)).toBe('1 hr 5 min');
    expect(minutesShort(90)).toBe('1h 30m');
    expect(perHour(1.5)).toBe('+1.5/hr');
    expect(amount(1290)).toBe('1.2K');
    expect(amount(1_250_000)).toBe('1.2M');
    expect(amount(3_400_000_000)).toBe('3.4B');
    expect(hour(at(14, 45))).toBe('2:45 PM');
    expect(hour(at(0, 5))).toBe('12:05 AM');
    setLang('en', true);
    expect(hour(at(14, 45))).toBe('14:45');
    expect(hour(at(9, 5))).toBe('09:05');
  });

  it('suit le glossaire', () => {
    setLang('en');
    expect(t('intro.rule1')).toBe('Block your apps to build.');
    expect(t('intro.rule2')).toBe('Scrolling summons the calamity.');
    expect(t('tier.becomes', 1)).toBe('Your village is now a town');
    expect(theName('house')).toBe('Your house');
    expect(t('name.building', 'brickworks')).toBe('Brickyard');
    expect(t('name.tier', 2)).toBe('City');
    expect(calamityName('fire')).toBe('Rain of fire');
    expect(t('gain.residents', 1)).toBe('+1 resident');
    expect(t('gain.residents', 5)).toBe('+5 residents');
    expect(struckWhen(at(10, 0) - 86_400_000, at(20, 0))).toBe('Yesterday');
  });

  it('nomme chaque bâtiment et chaque embellissement', () => {
    setLang('en');
    for (const type of Object.keys(BUILDINGS) as BuildingType[]) expect(t('name.building', type)).toMatch(/^[A-Z][a-z ]+$/);
    for (const e of EMBELLISH) expect(t('name.embellish', e.name)).not.toBe(e.name);
  });

  it('n’a ni tiret long ni mot interdit', async () => {
    // Sans les types de Node dans l'appli : un import par nom, comme dans snapshot.test.ts. Chemins depuis app/.
    const fsName = 'node:fs';
    const fs = (await import(/* @vite-ignore */ fsName)) as { readFileSync(path: string, enc: 'utf8'): string };
    const files = ['src/i18n/en.ts', 'modules/calamity-guard/android/src/main/res/values/calamity_strings.xml'];
    const banned = /\b(unlock|elevate|seamless|journey|empower|game-changer|dive in|delve|harness|revolutioni[sz]e|reclaim your time|take back control|mindful|addict|detox)/i;
    for (const f of files) {
      const text = fs.readFileSync(f, 'utf8');
      expect(text).not.toContain('—');
      expect(text).not.toMatch(banned);
    }
  });
});
