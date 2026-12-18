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
  Building, BuildingType, CHARMS, CalamityResult, Done, Kingdom, MenacePhase, building, calamityOfDay, charmsNear, homeLevelAt,
  homesRaised, placeContext, townCenter, townLot, townOutline, townPose,
} from '@/rules';
import { MS } from '@/ui/kit/ms';
import { charmBits, cityModel, citySnapshot } from './snapshot';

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
 * `embellish` : l'aperçu de la fiche de la tour, la cité à cette marche d'embellissement (rien : la vraie).
 */
export function showKingdom(
  k: Kingdom, tags = true, lift?: number, late: readonly Done[] = [], palms: readonly number[] = [], embellish?: number,
): Promise<boolean> {
  return call('rn_show', [JSON.stringify(citySnapshot(k, tags, lift, late, palms, embellish))]);
}

/**
 * Une petite pastille dorée au marteau au-dessus des bâtiments à réparer (toFix), les plus urgents d'abord : si deux se
 * touchent à l'écran, la première reste. La toucher, c'est toucher son bâtiment. Une liste vide les efface.
 */
export function cityMarks(list: readonly Building[]): Promise<boolean> {
  return call('rn_marks', [JSON.stringify(list.map(({ id, i, j }) => ({ id, i, j })))]);
}

/** Ce que l'interface cache de la cité pendant la pose, en dp : la barre du haut et le panneau du bas. */
export interface Band {
  top: number;
  bottom: number;
}

/**
 * Montre où poser un bâtiment : de fins pointillés dorés autour de chaque parcelle libre (townOutline), rien ailleurs. La
 * caméra se rapproche et cadre les parcelles libres les plus proches de la tour dans la bande que l'interface laisse
 * visible.
 * null (ou 'floor') cache les pointillés et le curseur, sans bouger la caméra : cityHome, showBuilding ou citySite dit
 * ensuite où aller, d'une seule glisse.
 * `moving` : le bâtiment qu'on déplace ; sa propre place compte comme libre, et la vue se cadre sur lui.
 */
export function showPlacement(
  type: BuildingType | 'floor' | null, k: Kingdom, band: Band = { top: 70, bottom: 350 }, moving?: number,
): Promise<boolean> {
  if (type === null || type === 'floor') return call('rn_place_free', ['', 0, 0]);
  const h = Math.max(1, Dimensions.get('window').height);
  const lines = JSON.stringify(townOutline(type, placeContext(k, moving)));
  const lifted = moving == null ? undefined : building(k, moving);
  const center = lifted && townCenter(k.seed, lifted.type, lifted.i, lifted.j);
  return call('rn_place_free', [lines, band.top / h, band.bottom / h, ...(center ? [true, ...center] : [])]);
}

/**
 * La parcelle (i, j) : en doré et avec le fantôme du bâtiment s'il peut y aller, braise sinon. Rien quand le doigt ne
 * désigne aucun emplacement (la place de la tour, une rue, le dehors). Le fantôme montre le bâtiment tel qu'il sera :
 * une maison, au niveau que lui donnent les belles choses d'à côté. `moving` : celle qu'on déplace.
 * Une belle chose qui peut y aller : les maisons qu'elle embellirait là sont bordées d'un fil d'or (le liseré, choisi par
 * Steven le 18 décembre).
 */
export function showCursor(k: Kingdom, type: BuildingType, i: number, j: number, ok: boolean, moving?: number): Promise<boolean> {
  const at = i < 0 ? undefined : townCenter(k.seed, type, i, j);
  if (!at) return call('rn_cursor_free', ['', false]);
  const { pol } = townPose(k.seed, type, i, j);
  // La forme d'une maison vient de son id : le fantôme a déjà celui qu'elle aura.
  const home = type === 'house' ? [moving ?? k.nextId, homeLevelAt(k, i, j, moving), charmBits(charmsNear(k, at[0], at[1]))] : [-1, 0, 0];
  const raised = ok && CHARMS.includes(type) ? homesRaised(k, type, i, j, moving).map((b) => b.id) : [];
  return call('rn_cursor_free', [
    JSON.stringify(townLot(k.seed, type, i, j)), ok, type, pol[0], pol[1], pol[2], cityModel(type).fit, ...home, JSON.stringify(raised),
  ]);
}

/**
 * Les touchers sur la cité remontent à l'appli. Sur un bâtiment ou la tour : son emplacement (i, j), la tour étant
 * (-1, -1). Sur le sol : le point touché, `gx` et `gz` en mètres, que les règles traduisent en emplacement (pickAt,
 * buildingOn) ; i et j ne veulent alors rien dire. `x`, `y` : le doigt à l'écran, de 0 à 1
 * (l'anneau de la fiche part de là). Renvoie false si la cité n'est pas encore prête.
 */
export function listenTaps(
  onTap: (i: number, j: number, x?: number, y?: number, gx?: number, gz?: number) => void,
): Promise<boolean> {
  return runOnGodotThread(() => {
    'worklet';
    const game = gameNode();
    if (!game) return false;
    game.rn_on_tap((i: number, j: number, x?: number, y?: number, gx?: number, gz?: number) => {
      'worklet';
      scheduleOnRN(onTap, i, j, x, y, gx, gz);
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
 * La caméra glisse vers un bâtiment et le cadre dans la bande que l'interface laisse visible, son emprise cerclée d'or.
 * null enlève le cadre ; cityHome ramène ensuite la vue d'accueil.
 */
export function showBuilding(b: Building | null, band: Band = { top: 80, bottom: 420 }): Promise<boolean> {
  if (!b) return call('rn_focus', [0, 0, 0]);
  const h = Math.max(1, Dimensions.get('window').height);
  const { w, d } = cityModel(b.type);
  return call('rn_focus', [b.i, b.j, w, band.top / h, band.bottom / h, '', d]);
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
 * Un palier atteint : la cité fait la fête (fontaines d'étincelles sur les toits, fusées et gerbes au-dessus de la tour),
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
  const dims = b ? cityModel(b.type) : { w: 0, d: 0 };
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
export function citySite(site: 'floor' | Pick<Building, 'type' | 'i' | 'j'>, band: Band): Promise<boolean> {
  const h = Dimensions.get('window').height;
  const b = site === 'floor' ? { i: 0, j: 0, w: 0, d: 0 } : { i: site.i, j: site.j, ...cityModel(site.type) };
  return call('rn_site', [site === 'floor', b.i, b.j, b.w, band.top / h, band.bottom / h, b.d]);
}

/**
 * La fiche de la tour est ouverte : la caméra monte jusqu'au sommet et s'en approche un peu, cadré dans la bande que
 * la fiche laisse visible (en px). Elle prend le temps qu'il faut pour sa hauteur (_climb_time, kingdom_city.gd), et
 * autant pour redescendre quand cityHome la rappelle.
 */
export function cityTower(band: Band): Promise<boolean> {
  const h = Math.max(1, Dimensions.get('window').height);
  return call('rn_tower', [band.top / h, band.bottom / h]);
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

/** Les gestes qui s'entendent : un chantier posé, un blocage lancé, l'anneau d'or qui se pose. */
export type CitySound = 'pose' | 'blocage' | 'anneau';

/**
 * Joue un son dans la cité (game/scripts/sound.gd, les fichiers de game/audio). Les scènes (frappe, fête, dernière
 * brique) posent leurs sons elles-mêmes : ici, seulement les gestes de l'appli. `db` : plus fort ou plus doux.
 */
export function citySound(name: CitySound, db = 0): Promise<boolean> {
  return call('rn_sound', [name, db]);
}

/**
 * Les sons de la cité, allumés ou coupés (Réglages). À dire à chaque démarrage : la cité se tait tant qu'on ne lui
 * a rien dit. Allumés, un vent passe aussi de temps en temps.
 */
export function citySounds(on: boolean): Promise<boolean> {
  return call('rn_sound_set', [!on]);
}

/**
 * La musique de fond, des tambours (MUSIC, dans game/scripts/sound.gd), allumée ou non. Elle s'efface toute seule
 * quand la calamité approche. Coupée tant qu'on n'a rien dit, comme les sons.
 */
export function cityMusic(on: boolean): Promise<boolean> {
  return call('rn_music_set', [on]);
}

const hushed = () => {};

export function pauseCity(): void {
  // RTNGodot.pause arrête les images, pas le son : on fait taire la cité d'abord, pour que rien ne joue derrière.
  call('rn_sound_live', [false]).catch(hushed);
  RTNGodot.pause();
}

export function resumeCity(): void {
  RTNGodot.resume();
  call('rn_sound_live', [true]).catch(hushed);
}

export function cityPaused(): boolean {
  return RTNGodot.is_paused();
}
