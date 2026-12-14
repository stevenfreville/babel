// Le seul endroit qui parle à Godot. Si on change de lib (le fork n'a qu'un mainteneur),
// c'est ce fichier qu'on réécrit, le reste de l'appli ne bouge pas.
//
// Les fonctions marquées 'worklet' tournent sur le fil de Godot : elles ne voient pas les
// variables du fil JavaScript, sauf celles qu'on leur passe.

import { Dimensions, Platform } from 'react-native';
import { RTNGodot, runOnGodotThread } from '@preeternal/react-native-godot';
import { scheduleOnRN } from 'react-native-worklets';
import { File, Paths } from 'expo-file-system';
import {
  BUILDINGS, Building, BuildingType, CalamityResult, Done, Kingdom, MenacePhase, building, calamityOfDay, cellsNearFirst, placeContext,
  placeError,
} from '@/rules';
import { MS } from '@/ui/kit/ms';
import { citySnapshot } from './snapshot';

/** La scène de l'appli est kingdom.tscn ; la scène principale du projet reste l'ancien jeu (captures, démo). */
const OPTIONS = [
  '--scene', 'res://kingdom.tscn',
  '--display-driver', 'embedded',
  '--rendering-driver', 'opengl3',
  '--rendering-method', 'gl_compatibility',
];

/** Où `npm run phone` pose la cité du dépôt sur le téléphone (version dev seulement). */
const DEV_PACK = 'dev-main.pck';

/**
 * Android : la cité exportée est dans les assets, sous /main (plugins/withGodotAssets.js).
 * En dev, celle poussée par `npm run phone` (scripts/phone.mjs) passe avant : pas besoin de recompiler.
 * iPhone : main.pck dans l'appli (`npm run sync-godot:ios`, option iosPacks d'app.json).
 */
function cityArgs(): string[] {
  if (__DEV__) {
    const dev = new File(Paths.document, DEV_PACK);
    if (dev.exists) return ['--main-pack', decodeURI(dev.uri.replace(/^file:\/\//, '')), ...OPTIONS];
  }
  if (Platform.OS === 'ios') {
    return ['--main-pack', decodeURI(new File(Paths.bundle, 'main.pck').uri.replace(/^file:\/\//, '')), ...OPTIONS];
  }
  return ['--path', '/main', ...OPTIONS];
}

/** Le nœud « Game » de la cité, ou null tant que la scène n'est pas chargée. */
function gameNode() {
  'worklet';
  if (RTNGodot.getInstance() == null) return null;
  const tree = RTNGodot.API().Engine.get_main_loop();
  if (!tree) return null;
  return tree.get_root().find_child('Game', true, false);
}

export function startCity(): Promise<boolean> {
  const args = cityArgs();
  return runOnGodotThread(() => {
    'worklet';
    if (RTNGodot.getInstance() != null) return true;
    return RTNGodot.createInstance(args) != null;
  });
}

/** L'état de la cité côté Godot (JSON), ou null si elle n'est pas prête. */
export function cityState(): Promise<string | null> {
  return runOnGodotThread(() => {
    'worklet';
    const game = gameNode();
    return game ? String(game.rn_state()) : null;
  });
}

/** Appelle `name` sur le nœud Game avec des arguments simples. false si la cité n'est pas prête. */
function call(name: string, args: (string | number | boolean)[]): Promise<boolean> {
  return runOnGodotThread(() => {
    'worklet';
    const game = gameNode();
    if (!game) return false;
    // Même appel que game.rn_show(...) : la lib résout les méthodes par leur nom.
    game[name](...args);
    return true;
  });
}

/**
 * Dessine le royaume. À rappeler à chaque changement ; pendant un focus, passer previewFocus(...).kingdom.
 * `lift` : le bâtiment qu'on déplace, retiré de la cité le temps de choisir sa nouvelle place.
 * `late`, `palms` : ce qui attend sa dernière brique, et les toits à la palme (voir citySnapshot).
 */
export function showKingdom(
  k: Kingdom, tags = true, lift?: number, late: readonly Done[] = [], palms: readonly number[] = [],
): Promise<boolean> {
  return call('rn_show', [JSON.stringify(citySnapshot(k, tags, lift, late, palms))]);
}

/** Ce que l'interface cache de la cité pendant la pose, en dp : la barre du haut et le panneau du bas. */
export interface Band {
  top: number;
  bottom: number;
}

/**
 * Montre où poser un bâtiment : de fins pointillés dorés sur les cases où il tient (règle placeError), rien ailleurs.
 * La caméra se rapproche et cadre la zone dans la bande que l'interface laisse visible.
 * null (ou 'floor') cache la grille et le curseur, sans bouger la caméra : cityHome, showBuilding ou citySite dit
 * ensuite où aller, d'une seule glisse.
 * `moving` : le bâtiment qu'on déplace ; ses propres cases comptent comme libres, et la vue se cadre sur lui.
 */
export function showPlacement(
  type: BuildingType | 'floor' | null, k: Kingdom, band: Band = { top: 70, bottom: 350 }, moving?: number,
): Promise<boolean> {
  if (type === null || type === 'floor') return call('rn_place', [0, 0, '', 0, 0]);
  const h = Math.max(1, Dimensions.get('window').height);
  const ctx = placeContext(k, moving);
  const { w, d } = BUILDINGS[type];
  const r = ctx.radius;
  const n = 2 * r + 1;
  // Une lettre par case de la zone : 'o' fait partie d'un emplacement possible, 'x' non, '.' hors zone.
  const cells = new Array<string>(n * n).fill('.');
  for (const [i, j] of cellsNearFirst(r)) {
    const at = (j + r) * n + (i + r);
    if (cells[at] === '.') cells[at] = 'x';
    if (placeError(k, type, i, j, ctx) !== null) continue;
    for (let dj = 0; dj < d; dj++) {
      for (let di = 0; di < w; di++) {
        const ci = i + di + r, cj = j + dj + r;
        if (ci < n && cj < n) cells[cj * n + ci] = 'o';
      }
    }
  }
  const lifted = moving == null ? undefined : building(k, moving);
  const aim = lifted ? [true, lifted.i, lifted.j] : [];
  return call('rn_place', [w, r, cells.join(''), band.top / h, band.bottom / h, d, ...aim]);
}

/** L'emprise du bâtiment posé en (i, j) : ses cases en losanges dorés et le bâtiment fantôme s'il tient, braise sinon. */
export function showCursor(type: BuildingType, i: number, j: number, ok: boolean): Promise<boolean> {
  const { w, d } = BUILDINGS[type];
  return call('rn_cursor', [i, j, w, ok, type, d]);
}

/**
 * Les touchers sur la cité remontent à l'appli, en case de la grille : la case d'origine pour la taille
 * du bâtiment en cours de pose, sinon la case touchée. `x`, `y` : le doigt à l'écran, de 0 à 1 (l'anneau de la
 * fiche part de là). Renvoie false si la cité n'est pas encore prête.
 */
export function listenTaps(onTap: (i: number, j: number, x?: number, y?: number) => void): Promise<boolean> {
  return runOnGodotThread(() => {
    'worklet';
    const game = gameNode();
    if (!game) return false;
    game.rn_on_tap((i: number, j: number, x?: number, y?: number) => {
      'worklet';
      scheduleOnRN(onTap, i, j, x, y);
    });
    return true;
  });
}

/**
 * La vue d'accueil déplacée au doigt (true), ou revenue sur la tour (false) : l'accueil montre alors le
 * bouton « recentrer ». Renvoie false si la cité n'est pas encore prête.
 */
export function listenCamera(onMoved: (moved: boolean) => void): Promise<boolean> {
  return runOnGodotThread(() => {
    'worklet';
    const game = gameNode();
    if (!game) return false;
    game.rn_on_moved((moved: boolean) => {
      'worklet';
      scheduleOnRN(onMoved, moved);
    });
    return true;
  });
}

/**
 * Les flèches dorées au-dessus des bâtiments qu'on peut améliorer (rules : upgradable).
 * Toucher une flèche renvoie la case de son bâtiment par listenTaps. [] les cache.
 */
export function showMarks(list: readonly Building[]): Promise<boolean> {
  const marks = list.map((b) => ({ id: b.id, i: b.i, j: b.j, w: BUILDINGS[b.type].w, d: BUILDINGS[b.type].d }));
  return call('rn_marks', [JSON.stringify(marks)]);
}

/**
 * La caméra glisse vers un bâtiment et le cadre dans la bande que l'interface laisse visible, son emprise
 * cerclée d'or et, avec `ghost`, ce qu'il va devenir en transparence. null enlève le cadre ; cityHome
 * ramène ensuite la vue d'accueil.
 */
export function showBuilding(b: Building | null, band: Band = { top: 80, bottom: 420 }, ghost?: BuildingType): Promise<boolean> {
  if (!b) return call('rn_focus', [0, 0, 0]);
  const h = Math.max(1, Dimensions.get('window').height);
  const { w, d } = BUILDINGS[b.type];
  return call('rn_focus', [b.i, b.j, w, band.top / h, band.bottom / h, ghost ?? '', d]);
}

/**
 * La calamité sur la cité : celle du soir (calamityOfDay) se dévoile et frappe les bâtiments touchés (pluie de
 * feu, séisme, tempête de sable ou crue, game/scripts/strike.gd), puis la foudre tombe sur la tour quand elle
 * perd un étage. Godot joue la scène seul, en 3 à 6 s.
 */
export function playCalamity(r: CalamityResult): Promise<boolean> {
  const hit = [...r.ruined, ...r.damaged].map((b) => b.id);
  return call('rn_calamity', [calamityOfDay(r.at), JSON.stringify(hit), r.floorLost]);
}

/**
 * Un palier atteint : la cité fait la fête (lanternes qui montent des toits, fusées au-dessus de la tour),
 * le miroir des calamités. Godot la joue seul, en quelques secondes.
 */
export function playFete(): Promise<boolean> {
  return call('rn_fete', []);
}

/**
 * La dernière brique d'un chantier fini (docs/derniere-brique.md) : la caméra vient dessus, cadrée dans la bande que
 * l'interface laisse visible, les maçons s'écartent et la brique attend au-dessus. `small` : un jardin, une
 * réparation, une scène courte. `auto` : pas de brique à tenir, elle tombe dès que layBrick arrive (les chantiers
 * suivants quand le focus en a fini plusieurs).
 */
export function stageFinish(k: Kingdom, d: Done, small: boolean, auto: boolean, band: Band): Promise<boolean> {
  const h = Dimensions.get('window').height;
  const b = d.kind === 'building' ? building(k, d.id) : undefined;
  const dims = b ? BUILDINGS[b.type] : { w: 0, d: 0 };
  return call('rn_finish', [b ? b.id : -1, b?.i ?? 0, b?.j ?? 0, dims.w, dims.d, small, auto, band.top / h, band.bottom / h]);
}

/** Le doigt tient l'anneau (la brique descend, en HOLD_MS) ou le lâche (elle remonte). */
export function holdBrick(on: boolean): Promise<boolean> {
  return call('rn_hold', [on]);
}

/** La brique est posée : l'échafaudage tombe, et la cité devient celle-ci (les mêmes arguments que showKingdom). */
export function layBrick(k: Kingdom, late: readonly Done[], palms: readonly number[]): Promise<boolean> {
  return call('rn_lay', [JSON.stringify(citySnapshot(k, false, undefined, late, palms))]);
}

/** « Passer » : les maçons, la brique et les pans s'en vont tout de suite. */
export function endFinish(): Promise<boolean> {
  return call('rn_finish_end', []);
}

/** Un séisme tout de suite (test du pont, garde pour le panneau Dev). */
export function quake(): Promise<boolean> {
  return call('rn_calamity', ['quake', '[]', false]);
}

/**
 * Revient sur la tour, vue d'accueil : la cité remplit la bande entre l'interface du haut et celle du
 * bas (en px, comme pour showPlacement). Sans bande : la dernière reçue (au départ, celle de l'accueil).
 * La caméra y glisse en `ms` : le temps de l'anneau (ui/kit/motion.ts) ; 0, tout de suite, sous l'écran de
 * chargement seulement.
 */
export function cityHome(band?: Band, ms: number = MS.camera): Promise<boolean> {
  if (!band) return call('rn_home', [-1, -1, ms / 1000]);
  const h = Dimensions.get('window').height;
  return call('rn_home', [band.top / h, band.bottom / h, ms / 1000]);
}

/** Le bouton « recentrer » : la caméra revient en glissant sur la vue d'accueil (la dernière bande reçue). */
export function cityRecenter(): Promise<boolean> {
  return cityHome();
}

/** La caméra recule lentement du chantier fini jusqu'à la vue d'accueil, en `ms`. */
export function cityFlyHome(band: Band, ms: number): Promise<boolean> {
  return cityHome(band, ms);
}

/**
 * Pendant le focus : gros plan sur le chantier en tête de file, `'floor'` pour l'étage de la tour,
 * centré dans la bande que l'interface laisse visible (en px). cityHome ramène la vue d'accueil.
 */
export function citySite(site: 'floor' | { i: number; j: number; w: number; d: number }, band: Band): Promise<boolean> {
  const h = Dimensions.get('window').height;
  const b = site === 'floor' ? { i: 0, j: 0, w: 0, d: 0 } : site;
  return call('rn_site', [site === 'floor', b.i, b.j, b.w, band.top / h, band.bottom / h, b.d]);
}

/**
 * Menu dev : impose l'heure de la cité, en fraction de journée (0 minuit, 0.5 midi, 0.93 pleine nuit),
 * pour voir la nuit en plein jour. `null` rend l'heure du téléphone.
 */
export function cityHour(t: number | null): Promise<boolean> {
  return call('rn_hour', [t ?? -1]);
}

/**
 * La calamité qui vient, sur la cité : `sky` assombrit le ciel (0 normal, 1 au plus sombre, menaceLevel), et la
 * masse sombre est à `approach` de l'horizon (0 absente, 1 au-dessus de la cité), dans la phase `phase`
 * (menacePhase, docs/calamites.md). Le ciel y glisse en 3 s. Après une frappe, la masse garde l'allure de la
 * calamité du soir : on ne la voit qu'une fois qu'elle a frappé.
 */
export function cityMenace(sky: number, approach: number, phase: MenacePhase): Promise<boolean> {
  return call('rn_menace', [sky, approach, phase, phase === 'frappe' ? calamityOfDay(Date.now()) : '']);
}

/**
 * Le verre de l'interface (ui/frost.ts) : les rectangles où Godot floute la cité, en JSON
 * [[x, y, largeur, hauteur, rayon], ...], en fraction de l'écran (le rayon, de sa hauteur). Un sixième nombre :
 * le rectangle se découvre de haut en bas en tant de secondes.
 */
export function cityGlass(json: string): Promise<boolean> {
  return call('rn_glass', [json]);
}

/** Photographie la cité telle qu'elle est à l'écran, sans étiquettes ni flèches, en JPEG à `path` (city/photo.ts). */
export function cityPhoto(path: string): Promise<boolean> {
  return call('rn_photo', [path]);
}

export function pauseCity(): void {
  RTNGodot.pause();
}

export function resumeCity(): void {
  RTNGodot.resume();
}

export function cityPaused(): boolean {
  return RTNGodot.is_paused();
}
