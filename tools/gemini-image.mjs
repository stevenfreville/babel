// Génère des images avec Gemini à partir d'un fichier de tâches JSON.
// Usage : node tools/gemini-image.mjs <taches.json> [id ...]
// La clé est lue dans la variable d'environnement GEMINI_API_KEY.
//
// Format du fichier :
// {
//   "outDir": "art/bible/exploration",        (relatif au fichier JSON)
//   "model": "gemini-3-pro-image",
//   "aspect": "9:16", "size": "2K",
//   "style": "texte ajouté à la fin de chaque prompt (optionnel)",
//   "jobs": [ { "id": "hero-a", "prompt": "...", "refs": ["chemin.png"], "aspect": "1:1", "size": "1K" } ]
// }
import { readFile, writeFile, mkdir } from 'node:fs/promises';
import { dirname, resolve, extname } from 'node:path';

const key = process.env.GEMINI_API_KEY;
if (!key) { console.error('GEMINI_API_KEY manquante.'); process.exit(1); }

const [specPath, ...only] = process.argv.slice(2);
if (!specPath) { console.error('Usage : node tools/gemini-image.mjs <taches.json> [id ...]'); process.exit(1); }

const base = dirname(resolve(specPath));
const spec = JSON.parse(await readFile(specPath, 'utf8'));
const outDir = resolve(base, spec.outDir || '.');
await mkdir(outDir, { recursive: true });

const mime = { '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.webp': 'image/webp' };
const jobs = spec.jobs.filter((j) => only.length === 0 || only.includes(j.id));

async function run(job) {
  const model = job.model || spec.model || 'gemini-3-pro-image';
  const text = [job.prompt, job.style ?? spec.style].filter(Boolean).join('\n\n');
  const parts = [{ text }];
  for (const ref of job.refs || []) {
    const p = resolve(base, ref);
    parts.push({ inlineData: { mimeType: mime[extname(p).toLowerCase()] || 'image/png', data: (await readFile(p)).toString('base64') } });
  }
  const body = {
    contents: [{ role: 'user', parts }],
    generationConfig: {
      responseModalities: ['TEXT', 'IMAGE'],
      imageConfig: { aspectRatio: job.aspect || spec.aspect || '1:1', imageSize: job.size || spec.size || '1K' },
    },
  };
  const t0 = Date.now();
  let res, json;
  // Le modèle est parfois saturé (503 UNAVAILABLE, 429) : on réessaie quelques fois.
  for (let essai = 1; ; essai++) {
    res = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-goog-api-key': key },
      body: JSON.stringify(body),
    });
    json = await res.json();
    if (res.ok || ![429, 500, 503].includes(res.status) || essai >= 5) break;
    console.log(`… ${job.id} : ${json.error?.status || res.status}, nouvel essai dans ${essai * 15} s`);
    await new Promise((r) => setTimeout(r, essai * 15000));
  }
  if (!res.ok) throw new Error(`${job.id} : ${json.error?.status || res.status} ${json.error?.message || ''}`);
  const out = json.candidates?.[0]?.content?.parts || [];
  const img = out.find((p) => p.inlineData?.data);
  if (!img) throw new Error(`${job.id} : pas d'image (${json.candidates?.[0]?.finishReason || 'raison inconnue'}) ${out.map((p) => p.text || '').join(' ')}`);
  const ext = img.inlineData.mimeType === 'image/jpeg' ? '.jpg' : '.png';
  const file = resolve(outDir, job.id + ext);
  await writeFile(file, Buffer.from(img.inlineData.data, 'base64'));
  await writeFile(resolve(outDir, job.id + '.prompt.txt'), text + '\n');
  console.log(`ok ${job.id} -> ${file} (${((Date.now() - t0) / 1000).toFixed(0)} s)`);
}

const queue = [...jobs];
let failed = 0;
await Promise.all(Array.from({ length: Math.min(3, queue.length) }, async () => {
  while (queue.length) {
    const job = queue.shift();
    try { await run(job); } catch (e) { failed++; console.error('ÉCHEC', e.message); }
  }
}));
process.exit(failed ? 1 : 0);
