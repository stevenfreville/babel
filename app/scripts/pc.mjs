// La cité Godot sur l'ordinateur, dans une fenêtre, avec un royaume d'exemple (sans l'appli).
//
//   npm run pc              le royaume d'exemple (game/kingdom_sample.json : tour de 7 étages, maisons...)
//   npm run pc -- start     le royaume du premier lancement (game/kingdom_start.json)
//
// Les autres mots sont passés à Godot. Variable utile : GODOT_EDITOR (le Godot à lancer).

import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const APP = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const GAME = path.resolve(process.env.GAME_DIR ?? path.join(APP, '..', 'game'));
const LOCAL = process.env.LOCALAPPDATA ?? '';
const GODOT = process.env.GODOT_EDITOR ?? path.join(LOCAL,
  'Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe');

if (!fs.existsSync(GODOT)) {
  console.error(`\x1b[31m[pc]\x1b[0m Godot introuvable : ${GODOT} (variable GODOT_EDITOR)`);
  process.exit(1);
}

const words = process.argv.slice(2);
const start = words.includes('start');
const extra = words.filter((w) => w !== 'start');
const args = ['--path', GAME, ...extra, 'res://kingdom.tscn'];
if (start) args.push('--', '--sample=res://kingdom_start.json');

console.log(`\x1b[36m[pc]\x1b[0m La cité ${start ? 'du premier lancement' : "d'exemple"} dans une fenêtre (fermer la fenêtre pour arrêter).`);
const godot = spawn(GODOT, args, { stdio: 'inherit' });
godot.on('error', (e) => {
  console.error(`\x1b[31m[pc]\x1b[0m Godot ne démarre pas : ${e.message}`);
  process.exit(1);
});
godot.on('exit', (code) => process.exit(code ?? 0));
