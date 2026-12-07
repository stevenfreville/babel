// Transforme des images en modèles 3D avec l'API Meshy (image vers 3D, v2).
// Usage : node tools/meshy.mjs <image.png ...> [--out art/ia-3d/meshy] [--poly 10000] [--sans-texture]
// La clé est lue dans MESHY_API_KEY (variable d'environnement, ou fichier .env à la racine du dépôt).
// Chaque image donne <nom>.glb, <nom>.png (aperçu), <nom>-face/droite/dos/gauche.png et <nom>.json (la tâche).
// Prix : 30 crédits par image avec texture, 20 sans. Meshy efface les fichiers 3 jours après : on les garde ici.
import { readFile, writeFile, mkdir } from 'node:fs/promises';
import { basename, dirname, extname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
let key = process.env.MESHY_API_KEY;
if (!key) {
  try {
    const env = await readFile(resolve(root, '.env'), 'utf8');
    key = env.match(/^\s*MESHY_API_KEY\s*=\s*"?([^"\r\n]+)"?/m)?.[1]?.trim();
  } catch {}
}
if (!key) { console.error('MESHY_API_KEY manquante (variable d\'environnement ou .env à la racine).'); process.exit(1); }

const args = process.argv.slice(2);
const opt = (name, def) => { const i = args.indexOf(name); if (i < 0) return def; const v = args[i + 1]; args.splice(i, 2); return v; };
const flag = (name) => { const i = args.indexOf(name); if (i < 0) return false; args.splice(i, 1); return true; };
const outDir = resolve(opt('--out', resolve(root, 'art/ia-3d/meshy')));
const poly = Number(opt('--poly', '10000'));
const texture = !flag('--sans-texture');
if (args.length === 0) { console.error('Usage : node tools/meshy.mjs <image.png ...> [--out dossier] [--poly 10000] [--sans-texture]'); process.exit(1); }
await mkdir(outDir, { recursive: true });

const API = 'https://api.meshy.ai/openapi/v2';
const headers = { Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' };
const mime = { '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp' };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function save(url, path) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(`téléchargement ${res.status} : ${path}`);
  await writeFile(path, Buffer.from(await res.arrayBuffer()));
}

async function run(image) {
  const name = basename(image, extname(image));
  const data = (await readFile(image)).toString('base64');
  const body = {
    image_url: `data:${mime[extname(image).toLowerCase()] || 'image/png'};base64,${data}`,
    ai_model: 'latest',
    should_texture: texture,
    ...(texture ? { texture_model: 'meshy-7' } : {}),
    should_remesh: true,
    target_polycount: poly,
    target_formats: ['glb'],
    multi_view_thumbnails: true,
  };
  const t0 = Date.now();
  const res = await fetch(`${API}/image-to-3d`, { method: 'POST', headers, body: JSON.stringify(body) });
  const created = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`${name} : création refusée ${res.status} ${JSON.stringify(created)}`);
  const id = created.id;
  console.log(`${name} : tâche ${id}`);

  let task = created, last = -1;
  while (!['SUCCEEDED', 'FAILED', 'CANCELED'].includes(task.status)) {
    await sleep(5000);
    const r = await fetch(`${API}/tasks/${id}`, { headers });
    if (!r.ok) { console.log(`${name} : lecture ${r.status}, on réessaie`); continue; }
    task = await r.json();
    if (task.progress !== last) { last = task.progress; console.log(`${name} : ${task.status} ${task.progress ?? 0} %`); }
  }
  await writeFile(resolve(outDir, `${name}.json`), JSON.stringify(task, null, 2));
  if (task.status !== 'SUCCEEDED') throw new Error(`${name} : ${task.status} ${JSON.stringify(task.task_error)}`);

  const out = task.output;
  await save(out.model_urls.glb, resolve(outDir, `${name}.glb`));
  if (out.thumbnail_url) await save(out.thumbnail_url, resolve(outDir, `${name}.png`));
  const vues = { front: 'face', right: 'droite', back: 'dos', left: 'gauche' };
  for (const [k, fr] of Object.entries(vues)) {
    if (out.thumbnail_urls?.[k]) await save(out.thumbnail_urls[k], resolve(outDir, `${name}-${fr}.png`));
  }
  console.log(`${name} : fini en ${Math.round((Date.now() - t0) / 1000)} s, ${task.consumed_credits} crédits`);
}

// Les tâches tournent en parallèle chez Meshy.
const results = await Promise.allSettled(args.map((a) => run(resolve(a))));
let failed = 0;
for (const r of results) if (r.status === 'rejected') { failed++; console.error(r.reason.message); }
process.exit(failed ? 1 : 0);
