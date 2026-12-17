// Calamity sur le téléphone branché en USB, avec les modifications en direct.
// Toujours dans un Expo Development Build (expo-dev-client), jamais dans Expo Go : la cité Godot,
// Firebase et modules/ sont du code natif qu'Expo Go n'a pas.
//
//   npm run phone:install   une fois, puis après un changement natif (paquet, app.json, plugins, modules/) :
//                           compile le development build dans C:\dev\calamity et l'installe.
//   node scripts/phone.mjs build   la même compilation, sans toucher au téléphone (il est à quelqu'un d'autre).
//   node scripts/phone.mjs release la version du Play Store (lot 7) : la cité exportée et le code embarqués,
//                           signée avec la clé d'envoi (~/.gradle/gradle.properties), en .aab pour le
//                           store et en .apk pour un essai. `release --dev-tools` garde les outils de test
//                           (EXPO_PUBLIC_DEV_TOOLS=1), pour essayer sur un téléphone, jamais pour le store.
//   npm run phone           lance Metro et surveille ../game. Le code de l'appli (src/) se recharge
//                           à chaque sauvegarde ; la cité Godot est réexportée, poussée et l'appli
//                           relancée (une quinzaine de secondes).
//
// La version dev lit la cité poussée dans files/dev-main.pck avant celle de l'APK (src/city/godot.ts).
// Metro prend le port 8081, ou le premier libre après lui (une autre appli, un Metro resté ouvert).
// Variables utiles : ANDROID_SERIAL (quel appareil), PHONE_PORT (le port voulu), BUILD_DIR, GODOT_EDITOR, GAME_DIR.

import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import net from 'node:net';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const APP = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const GAME = path.resolve(process.env.GAME_DIR ?? path.join(APP, '..', 'game'));
// La compilation se fait dans une copie hors du dépôt : les chemins du dépôt sont trop longs pour CMake.
const BUILD = path.resolve(process.env.BUILD_DIR ?? 'C:/dev/calamity');
// La version de dev, à côté de celle du Play Store (app.calamity) : plugins/withDevSuffix.js.
const PKG = 'app.calamity.dev';
const DEV_PACK = 'dev-main.pck'; // le même nom que dans src/city/godot.ts
const FIRST_PORT = Number(process.env.PHONE_PORT) || 8081;
let port = FIRST_PORT; // celui de ce Metro, choisi par freePort() au lancement
// Ouvre le development build droit sur ce Metro, sans son écran d'accueil ni le menu de dev par-dessus la cité.
// Le menu reste là : touche m dans Metro, ou secouer le téléphone.
const devUrl = () => `calamity://?__expo_url=${encodeURIComponent(`http://localhost:${port}`)}`
  + '&__expo_disable_onboarding=1&__expo_disable_fab=1&__expo_disable_auto_launch=1';
const WIN = process.platform === 'win32';
const LOCAL = process.env.LOCALAPPDATA ?? '';
const SDK = process.env.ANDROID_HOME ?? process.env.ANDROID_SDK_ROOT ?? path.join(LOCAL, 'Android', 'Sdk');
const ADB = path.join(SDK, 'platform-tools', WIN ? 'adb.exe' : 'adb');
const GODOT = process.env.GODOT_EDITOR ?? path.join(LOCAL,
  'Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe');
const OUT = path.join(APP, 'godot-export');
// Ce que l'export Godot et les autres outils écrivent dans ../game : on ne le surveille pas.
const IGNORED = new Set(['.godot', 'build', 'android']);

let serial = process.env.ANDROID_SERIAL;

const log = (msg) => console.log(`\x1b[36m[phone]\x1b[0m ${msg}`);
const warn = (msg) => console.log(`\x1b[33m[phone]\x1b[0m ${msg}`);
function fail(msg) {
  console.error(`\x1b[31m[phone]\x1b[0m ${msg}`);
  process.exit(1);
}

function adb(args) {
  const r = spawnSync(ADB, serial ? ['-s', serial, ...args] : args, { encoding: 'utf8' });
  if (r.error) fail(`adb ne répond pas (${ADB}) : ${r.error.message}`);
  return r;
}

/** Le téléphone branché ; un vrai téléphone passe avant un émulateur. */
function pickDevice() {
  if (serial) return;
  const rows = adb(['devices']).stdout.split(/\r?\n/).slice(1).map((l) => l.trim().split(/\s+/));
  if (rows.some((r) => r[1] === 'unauthorized')) warn('Un appareil attend : accepte le débogage USB sur le téléphone.');
  const ready = rows.filter((r) => r[1] === 'device').map((r) => r[0]);
  if (!ready.length) fail('Aucun téléphone : branche-le en USB, déverrouille-le et accepte le débogage USB.');
  serial = ready.find((s) => !s.startsWith('emulator-')) ?? ready[0];
  log(`Appareil : ${serial}`);
}

/** run-as ne marche que sur une appli compilée en dev. */
function devInstalled() {
  return adb(['shell', 'run-as', PKG, 'true']).status === 0;
}

/** Le development build répond au lien expo-dev-launcher:// ; une ancienne version dev, sans expo-dev-client, non. */
function devClientInstalled() {
  const r = adb(['shell', 'cmd', 'package', 'resolve-activity', '--brief',
    '-a', 'android.intent.action.VIEW', '-d', 'expo-dev-launcher://', PKG]);
  return r.stdout.includes(`${PKG}/`);
}

function run(cmd, args, cwd, env = process.env) {
  // Sous Windows, npx et gradlew sont des .cmd/.bat : il faut passer par le shell.
  const r = WIN
    ? spawnSync([cmd, ...args].join(' '), { cwd, stdio: 'inherit', shell: true, env })
    : spawnSync(cmd, args, { cwd, stdio: 'inherit', env });
  if (r.status !== 0) fail(`Échec : ${cmd} ${args.join(' ')}`);
}

// ---------------------------------------------------------------- installation

/** Les fichiers d'un dossier, chemins relatifs, récursivement (sans les sorties de compilation). */
function listFiles(dir, base = dir) {
  if (!fs.existsSync(dir)) return [];
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) return e.name === 'build' || e.name === '.gradle' ? [] : listFiles(p, base);
    return [path.relative(base, p)];
  });
}

/** Recopie les modules natifs de l'appli (modules/) s'ils ont changé. Pas besoin de prebuild : Gradle les trouve seul. */
function syncModules() {
  const src = path.join(APP, 'modules');
  const dst = path.join(BUILD, 'modules');
  const read = (p) => (fs.existsSync(p) ? fs.readFileSync(p, 'utf8').replace(/\r\n/g, '\n') : null);
  const files = new Set([...listFiles(src), ...listFiles(dst)]);
  const changed = [...files].filter((f) => read(path.join(src, f)) !== read(path.join(dst, f)));
  if (!changed.length) return;
  log(`Modules natifs changés (${changed.length} fichier${changed.length > 1 ? 's' : ''}) : copie dans ${BUILD}.`);
  fs.rmSync(dst, { recursive: true, force: true });
  if (fs.existsSync(src)) fs.cpSync(src, dst, { recursive: true });
}

/** La config de Firebase (Crashlytics), recopiée avec le reste si elle est là. */
const FIREBASE = ['google-services.json', 'firebase.json'];

/** Recopie la config native dans la copie de compilation si elle a changé, puis refait prebuild. */
function syncNative() {
  syncModules();
  const read = (p) => (fs.existsSync(p) ? fs.readFileSync(p, 'utf8').replace(/\r\n/g, '\n') : '');
  const deps = (dir) => JSON.stringify(JSON.parse(read(path.join(dir, 'package.json')) || '{}').dependencies ?? {});
  const changed = [];
  if (deps(APP) !== deps(BUILD)) changed.push('package.json');
  if (read(path.join(APP, 'app.json')) !== read(path.join(BUILD, 'app.json'))) changed.push('app.json');
  for (const f of fs.readdirSync(path.join(APP, 'plugins'))) {
    if (read(path.join(APP, 'plugins', f)) !== read(path.join(BUILD, 'plugins', f))) changed.push(`plugins/${f}`);
  }
  // Firebase (Crashlytics) : sa config, hors de git, suit l'appli dans la copie de compilation.
  for (const f of FIREBASE) {
    if (read(path.join(APP, f)) !== read(path.join(BUILD, f))) changed.push(f);
  }
  if (!changed.length) return;
  log(`Config native changée (${changed.join(', ')}) : copie dans ${BUILD}, npm install, expo prebuild.`);
  for (const f of ['package.json', 'package-lock.json', 'app.json']) fs.copyFileSync(path.join(APP, f), path.join(BUILD, f));
  for (const f of FIREBASE) if (fs.existsSync(path.join(APP, f))) fs.copyFileSync(path.join(APP, f), path.join(BUILD, f));
  fs.cpSync(path.join(APP, 'plugins'), path.join(BUILD, 'plugins'), { recursive: true });
  fs.cpSync(path.join(APP, 'assets'), path.join(BUILD, 'assets'), { recursive: true });
  run('npm', ['install'], BUILD);
  run('npx', ['expo', 'prebuild', '--platform', 'android', '--no-install'], BUILD);
}

/** Compile le development build dans la copie de compilation, sans toucher au téléphone. Rend le chemin de l'APK. */
function build() {
  if (!fs.existsSync(path.join(BUILD, 'android'))) fail(`Pas de projet Android dans ${BUILD} (variable BUILD_DIR).`);
  syncNative();
  log('Compilation du development build (plusieurs minutes la première fois)...');
  const android = path.join(BUILD, 'android');
  run(`"${path.join(android, WIN ? 'gradlew.bat' : 'gradlew')}"`, ['assembleDebug', '-PreactNativeArchitectures=arm64-v8a'], android);
  return path.join(BUILD, 'android', 'app', 'build', 'outputs', 'apk', 'debug', 'app-debug.apk');
}

/** La cité Godot exportée en entier dans les assets de la copie de compilation (version de sortie). */
function exportMain() {
  fs.mkdirSync(OUT, { recursive: true });
  const zip = path.join(OUT, 'main.zip');
  fs.rmSync(zip, { force: true });
  const r = spawnSync(GODOT, ['--headless', '--path', GAME, '--export-pack', 'Android', zip], { encoding: 'utf8' });
  fs.writeFileSync(path.join(OUT, 'export.log'), `${r.stdout ?? ''}${r.stderr ?? ''}`);
  if (!fs.existsSync(zip) || fs.statSync(zip).size === 0) fail('Export Godot raté, voir app/godot-export/export.log');
  // Le tar de Windows lit les .zip ; celui de Git Bash non.
  const tar = WIN ? path.join(process.env.SystemRoot ?? 'C:/Windows', 'System32', 'tar.exe') : 'tar';
  for (const dir of [path.join(OUT, 'main'), path.join(BUILD, 'android', 'app', 'src', 'main', 'assets', 'main')]) {
    fs.rmSync(dir, { recursive: true, force: true });
    fs.mkdirSync(dir, { recursive: true });
    const x = spawnSync(tar, ['-xf', zip, '-C', dir], { encoding: 'utf8' });
    if (x.status !== 0) fail(`Cité non décompressée dans ${dir} : ${x.stderr}`);
  }
}

/** Le code de l'appli et ses clés publiques (.env : PostHog) dans la copie de compilation, pour l'embarquer. */
function syncSources() {
  const dst = path.join(BUILD, 'src');
  fs.rmSync(dst, { recursive: true, force: true });
  fs.cpSync(path.join(APP, 'src'), dst, { recursive: true });
  for (const f of ['.env', 'tsconfig.json', 'expo-env.d.ts']) {
    if (fs.existsSync(path.join(APP, f))) fs.copyFileSync(path.join(APP, f), path.join(BUILD, f));
  }
}

/** La version du Play Store : .aab pour l'envoi, .apk pour un essai. Rend leurs chemins. */
function release(devTools) {
  if (!fs.existsSync(path.join(BUILD, 'android'))) fail(`Pas de projet Android dans ${BUILD} (variable BUILD_DIR).`);
  syncNative();
  log('Export de la cité Godot...');
  exportMain();
  syncSources();
  log(`Compilation de la version de sortie${devTools ? ', avec les outils de test' : ''} (plusieurs minutes)...`);
  const android = path.join(BUILD, 'android');
  const env = { ...process.env, NODE_ENV: 'production' };
  if (devTools) env.EXPO_PUBLIC_DEV_TOOLS = '1';
  else delete env.EXPO_PUBLIC_DEV_TOOLS;
  run(`"${path.join(android, WIN ? 'gradlew.bat' : 'gradlew')}"`,
    ['bundleRelease', 'assembleRelease', '-PreactNativeArchitectures=arm64-v8a,armeabi-v7a'], android, env);
  const out = path.join(android, 'app', 'build', 'outputs');
  return { aab: path.join(out, 'bundle', 'release', 'app-release.aab'), apk: path.join(out, 'apk', 'release', 'app-release.apk') };
}

function install() {
  pickDevice();
  const apk = build();
  log('Installation sur le téléphone...');
  const r = adb(['install', '-r', apk]);
  const out = `${r.stdout}${r.stderr}`;
  if (r.status !== 0 || !out.includes('Success')) {
    if (out.includes('UPDATE_INCOMPATIBLE')) {
      fail('Signature différente de l\'appli déjà installée. Désinstalle-la (le royaume sera perdu) puis relance.');
    }
    fail(`Installation ratée :\n${out}`);
  }
  log('Development build installé. Lance maintenant : npm run phone');
}

// ---------------------------------------------------------------- cité Godot

/** Exporte ../game en .pck. Renvoie son chemin, ou null si l'export rate. */
function exportCity() {
  fs.mkdirSync(OUT, { recursive: true });
  const pack = path.join(OUT, DEV_PACK);
  fs.rmSync(pack, { force: true });
  const r = spawnSync(GODOT, ['--headless', '--path', GAME, '--export-pack', 'Android', pack], { encoding: 'utf8' });
  fs.writeFileSync(path.join(OUT, 'dev-export.log'), `${r.stdout ?? ''}${r.stderr ?? ''}`);
  if (r.error) {
    warn(`Godot introuvable (${GODOT}, variable GODOT_EDITOR) : ${r.error.message}`);
    return null;
  }
  if (!fs.existsSync(pack) || fs.statSync(pack).size === 0) {
    warn('Export Godot raté, voir app/godot-export/dev-export.log');
    return null;
  }
  return pack;
}

/** Pose le .pck dans files/ de l'appli (dossier privé : on passe par /data/local/tmp et run-as). */
function pushCity(pack) {
  const tmp = `/data/local/tmp/${DEV_PACK}`;
  let r = adb(['push', pack, tmp]);
  if (r.status !== 0) {
    warn(`adb push raté : ${r.stderr || r.stdout}`);
    return false;
  }
  const dest = `files/${DEV_PACK}`;
  r = adb(['shell', `cat ${tmp} | run-as ${PKG} sh -c 'mkdir -p files && cat > ${dest}.tmp && mv ${dest}.tmp ${dest}' && rm -f ${tmp}`]);
  if (r.status !== 0) {
    warn(`Copie dans l'appli ratée : ${r.stderr || r.stdout}`);
    return false;
  }
  return true;
}

function restartApp() {
  adb(['reverse', `tcp:${port}`, `tcp:${port}`]);
  adb(['shell', 'am', 'force-stop', PKG]);
  const r = adb(['shell', `am start -a android.intent.action.VIEW -d '${devUrl()}' ${PKG}`]);
  if (r.status !== 0 || /Error/.test(`${r.stdout}${r.stderr}`)) warn(`L'appli ne s'ouvre pas : ${r.stderr || r.stdout}`);
}

function updateCity(restart) {
  const t = Date.now();
  log('Export de la cité Godot...');
  const pack = exportCity();
  if (!pack || !pushCity(pack)) return;
  if (restart) restartApp();
  log(`Cité à jour sur le téléphone (${Math.round((Date.now() - t) / 1000)} s).`);
}

function watchGame() {
  let timer = null;
  let quietUntil = 0;
  fs.watch(GAME, { recursive: true }, (_event, name) => {
    if (!name || Date.now() < quietUntil) return;
    const parts = name.split(/[\\/]/);
    if (IGNORED.has(parts[0]) || /(~|\.tmp)$/i.test(name)) return;
    clearTimeout(timer);
    timer = setTimeout(() => {
      log(`Changement dans game/${parts.join('/')}`);
      updateCity(true);
      quietUntil = Date.now() + 1000;
    }, 800);
  });
}

// ---------------------------------------------------------------- en direct

/** Quelqu'un répond sur ce port ? Sous Windows, pouvoir l'ouvrir ne suffit pas à dire qu'il est libre. */
function answers(p, host) {
  return new Promise((done) => {
    const s = net.connect({ port: p, host, timeout: 1000 });
    const end = (yes) => { s.destroy(); done(yes); };
    s.once('connect', () => end(true));
    s.once('error', () => end(false));
    s.once('timeout', () => end(false));
  });
}

/** Le port s'ouvre ? Non s'il est pris, ou réservé par Windows. */
function opens(p) {
  return new Promise((done) => {
    const s = net.createServer();
    s.once('error', () => done(false));
    s.listen(p, () => s.close(() => done(true)));
  });
}

/** Le premier port libre à partir de celui voulu. */
async function freePort() {
  for (let p = FIRST_PORT; p < FIRST_PORT + 20; p++) {
    if (!(await answers(p, '127.0.0.1')) && !(await answers(p, '::1')) && (await opens(p))) return p;
  }
  return fail(`Aucun port libre entre ${FIRST_PORT} et ${FIRST_PORT + 19}.`);
}

async function metroStatus() {
  try {
    const res = await fetch(`http://localhost:${port}/status`);
    return await res.text();
  } catch {
    return null;
  }
}

async function live() {
  pickDevice();
  if (!devInstalled() || !devClientInstalled()) {
    fail(`Le development build (${PKG}) n'est pas sur le téléphone : lance d'abord npm run phone:install`);
  }
  port = await freePort();
  if (port !== FIRST_PORT) warn(`Le port ${FIRST_PORT} est déjà pris : Metro tourne sur le ${port}.`);

  updateCity(false);
  const metro = spawn(`npx expo start --dev-client --port ${port}`, { cwd: APP, stdio: 'inherit', shell: true });
  metro.on('exit', (code) => process.exit(code ?? 0));

  for (let i = 0; i < 120 && !(await metroStatus())?.includes('running'); i++) {
    await new Promise((r) => setTimeout(r, 500));
  }
  restartApp();
  // Un autre outil peut relancer le serveur adb, ce qui coupe le lien vers Metro : on le remet souvent.
  setInterval(() => adb(['reverse', `tcp:${port}`, `tcp:${port}`]), 10000);
  watchGame();
  log('En direct. Sauvegarder dans src/ recharge l\'appli ; dans game/, la cité est renvoyée.');
  log('Touche r ici pour recharger l\'appli à la main, Ctrl+C pour arrêter.');
}

const cmd = process.argv[2];
if (cmd === 'install') install();
else if (cmd === 'build') log(`APK prête : ${build()} (le téléphone n'a pas été touché)`);
else if (cmd === 'release') {
  const { aab, apk } = release(process.argv.includes('--dev-tools'));
  log(`Pour le Play Store : ${aab}`);
  log(`Pour un essai : ${apk}`);
}
else if (!cmd) await live();
else fail(`Commande inconnue : ${cmd} (rien, build, install ou release)`);
