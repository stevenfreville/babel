// La page du simulateur (art/progression/chemins/page) : les cités simulées étape par étape, et la pose à la main avec
// les vrais plans. Construite par `python page.py`.
import { BUILDINGS, type BuildingType } from '../../../../app/src/rules/defs';
import { axes, corners, type Edge, type P, type Plan, type Pose, sizeOf } from './geo';
import { anneaux, quartiers } from './existants';
import { rondes } from './rondes';
import { branches } from './branches';

interface Data { who: string; id: string; seed: number; steps: { day: number; type: BuildingType; floors: number }[]; idx: number[]; wall: number[]; poses: Pose[]; edges: [number, Edge][] }
const MAKE: Record<string, (seed: number) => Plan> = { anneaux: () => anneaux(), quartiers, branches, rondes: (s) => rondes(s) };
const SAY: Record<string, string> = {
  anneaux: 'Les anneaux d’avant. Bien rangé, mais tout est aligné et toutes les parcelles se ressemblent.',
  quartiers: 'Le jeu d’aujourd’hui. Les chemins font le tour de quartiers et les maisons ne les regardent pas.',
  branches: 'Ma préférée d’hier. Vivante au début, mais un vrai dédale quand la ville est grande.',
  rondes: 'Les rues tournent autour de la tour, un peu de travers. Chaque maison a sa porte sur la rue.',
};
const NAMES: Partial<Record<BuildingType, string>> = { quarry: 'Carrière' };
const name = (t: BuildingType) => NAMES[t] ?? BUILDINGS[t].name;
const FEM = new Set(['house', 'sawmill', 'brickworks', 'fountain', 'quarry', 'statue']);
const m = (v: number) => v.toFixed(1).replace('.', ',').replace(',0', '');
const $ = <T extends HTMLElement>(id: string) => document.getElementById(id) as T;
const C = Math.cos(0.62), S = Math.sin(0.62);

const cv = $<HTMLCanvasElement>('ville'), g = cv.getContext('2d')!;
const data = new Map<string, Data>();
let who = 'thomas', id = 'rondes', n = 0, tool: BuildingType | null = null, live: Plan | null = null, extra: Pose[] = [], ghost: { pose: Pose; edges: Edge[] } | null = null;
let scale = 8, want = 8, playing = 0, undoTo: (() => void)[] = [];
const now = () => data.get(`${who}-${id}`)!;
const wall = () => now().wall[Math.max(0, n - 1)]!;
const count = () => now().idx.slice(0, n).reduce((a, b) => a + b, 0);

// --- Le dessin ---
const ROOF: Record<string, [string, string]> = {
  house: ['#b9603c', '#d17f55'], sawmill: ['#7d5636', '#9b7048'], brickworks: ['#7c3524', '#97452f'], garden: ['#c98558', '#6f9152'],
  market: ['#e7cf9c', '#c9584a'], fountain: ['#d9b98c', '#7fa9bd'], statue: ['#e2cda2', '#2c3c97'], quarry: ['#b9ab93', '#857a68'],
};
const at = (x: number, z: number): P => [(C * x - S * z) * scale, (S * x + C * z) * scale];
const back = (px: number, py: number): P => { const a = px / scale, b = py / scale; return [C * a + S * b, -S * a + C * b]; };
function poly(pts: P[], fill: string, dx = 0, dy = 0) {
  g.beginPath();
  pts.forEach(([x, z], k) => { const [a, b] = at(x, z); if (k) g.lineTo(a + dx, b + dy); else g.moveTo(a + dx, b + dy); });
  g.closePath(); g.fillStyle = fill; g.fill();
}
const disc = (r: number, fill: string) => { g.beginPath(); g.arc(0, 0, r * scale, 0, 7); g.fillStyle = fill; g.fill(); };
function roads(edges: Edge[], color: string, grow: number) {
  g.strokeStyle = color; g.lineCap = 'round'; g.lineJoin = 'round';
  for (const cls of [1, 2]) for (const e of edges) {
    if ((e[5] === 2) !== (cls === 2)) continue;
    g.lineWidth = (e[4] * 2 + grow) * scale; g.beginPath(); g.moveTo(...at(e[0], e[1])); g.lineTo(...at(e[2], e[3])); g.stroke();
  }
}
/** Un rectangle dans le repère d'un bâtiment : u le long de la façade, v vers la rue. */
function part(r: number[], u0: number, u1: number, v0: number, v1: number): P[] {
  const [[ax, az], [bx, bz]] = axes(r[2]!);
  return [[u0, v0], [u1, v0], [u1, v1], [u0, v1]].map(([u, v]) => [r[0]! + ax * u! + bx * v!, r[1]! + az * u! + bz * v!]);
}
function building(p: Pose, alpha = 1) {
  const r = p.rect, [w, d] = [r[3] / 2, r[4] / 2], [a, b] = ROOF[p.type]!;
  g.globalAlpha = alpha;
  const body = p.yard ? [p.pol[0]!, p.pol[1]!, r[2], r[3] - p.yard[3], r[4]] as typeof r : r, W = body[3] / 2, D = body[4] / 2;
  if (p.yard) poly(corners(p.yard), p.type === 'quarry' ? '#a79b84' : '#c79a64');
  if (!['garden', 'market', 'fountain'].includes(p.type)) poly(corners(body), 'rgba(60,40,10,.28)', 0.9 * scale, 0.35 * scale);
  if (p.type === 'fountain') {
    const [x, y] = at(r[0], r[1]);
    for (const [k, c] of [[1, a], [0.78, b], [0.3, a]] as const) { g.beginPath(); g.arc(x, y, w * k * scale, 0, 7); g.fillStyle = c; g.fill(); }
  } else if (p.type === 'market') {
    ['#c9584a', '#efdcb0', '#6f86a8'].forEach((c, k) => poly(part(r, -w + (k * 2 * w) / 3 + 0.12, -w + ((k + 1) * 2 * w) / 3 - 0.12, -d * 0.7, d * 0.7), c));
  } else {
    poly(corners(body), a); poly(part(body, -W + 0.28, W - 0.28, -D + 0.28, D - 0.28), b);
    if (p.type === 'house') poly(part(body, -W + 0.28, W * 0.05, -D + 0.28, D - 0.28), '#bf6a44');
    if (p.type === 'garden') { for (const [u, v] of [[-0.45, -0.4], [0.42, -0.45], [-0.4, 0.4], [0.5, 0.35]]) { const [x, y] = at(...part(r, u! * w, u! * w, v! * d, v! * d)[0]!); g.beginPath(); g.arc(x, y, 0.46 * scale, 0, 7); g.fillStyle = '#45693c'; g.fill(); } }
    if (p.type === 'quarry') poly(part(body, -W * 0.55, W * 0.55, -D * 0.55, D * 0.55), '#5f5648');
    if (p.type === 'statue') { const [x, y] = at(r[0], r[1]); g.beginPath(); g.arc(x, y, 0.55 * scale, 0, 7); g.fillStyle = '#f3e3bd'; g.fill(); }
  }
  // La porte, vers la rue.
  if (p.type === 'house' || p.yard) poly(part(body, -0.42, 0.42, D - 0.22, D + 0.16), '#2c3c97');
  g.globalAlpha = 1;
}
function draw() {
  const px = cv.clientWidth, py = cv.clientHeight, dpr = Math.min(3, devicePixelRatio || 1), dt = now(), R = wall();
  if (cv.width !== Math.round(px * dpr) || cv.height !== Math.round(py * dpr)) { cv.width = Math.round(px * dpr); cv.height = Math.round(py * dpr); }
  const shown = [...dt.poses.slice(0, count()), ...extra], reach = Math.max(17, ...shown.map((p) => Math.hypot(p.rect[0], p.rect[1])));
  want = (Math.min(px, py) / 2) / Math.min(R + 2.4, reach + 7);
  scale += (want - scale) * (still || Math.abs(want - scale) < 0.01 ? 1 : 0.14);
  g.setTransform(dpr, 0, 0, dpr, (px * dpr) / 2, (py * dpr) / 2);
  g.fillStyle = '#dca869'; g.fillRect(-px, -py, 2 * px, 2 * py);
  disc(R + 3.4, '#9fb3bd'); disc(R + 0.9, '#a3623c'); disc(R - 0.2, '#c08050'); disc(R - 0.7, '#a7a452');
  const edges = live ? live.edges(R) : dt.edges.filter((e) => e[0] < n && Math.max(Math.hypot(e[1][0], e[1][1]), Math.hypot(e[1][2], e[1][3])) < R + 2.6).map((e) => e[1]);
  if (ghost) roads(ghost.edges, 'rgba(255,255,255,.55)', 0.5);
  roads(edges, '#cfa878', 0.34); roads(edges, '#f3dcb8', 0);
  disc(9.5, '#cfa878'); disc(9.2, '#e6c59a'); disc(7.6, '#b8603a'); disc(7, '#e0b98a');
  shown.forEach((p) => building(p));
  if (ghost) { poly(corners(ghost.pose.rect, 0.35), 'rgba(255,255,255,.85)'); building(ghost.pose, 0.75); }
  for (const [r, c] of [[5.2, 'rgba(60,40,10,.25)'], [4.8, '#a5532f'], [4.3, '#c9774c'], [3.3, '#a5532f'], [2.8, '#c9774c'], [1.9, '#a5532f'], [1.4, '#d9935f']] as const) disc(r, c);
  if (Math.abs(want - scale) > 0.01) requestAnimationFrame(redraw);
}
let queued = false;
const still = matchMedia('(prefers-reduced-motion:reduce)').matches;
const redraw = () => { if (!queued) { queued = true; requestAnimationFrame(() => { queued = false; draw(); }); } };

// --- L'état ---
function ready(): Plan {
  if (live) return live;
  const d = now();
  live = MAKE[id]!(d.seed);
  d.poses.slice(0, count()).forEach((p) => live!.add(p));
  extra.forEach((p) => live!.add(p));
  return live;
}
function say(t: string) { $('dit').textContent = t; }
function head() {
  const d = now(), s = d.steps[Math.max(0, n - 1)]!, t = count() + extra.length;
  $('jour').textContent = s.day ? `Jour ${s.day}` : 'Premier jour';
  $('compte').textContent = `${t} bâtiments, tour à l’étage ${s.floors}`;
  $<HTMLInputElement>('temps').value = String(n);
  $<HTMLButtonElement>('annuler').disabled = !extra.length;
}
function reset() { live = null; extra = []; ghost = null; }
function go(k: number) { n = Math.max(4, Math.min(now().steps.length, k)); reset(); head(); redraw(); }
function stop() { clearInterval(playing); playing = 0; $('jouer').textContent = 'Lecture'; }
function choose(next: string) {
  id = next; reset(); head(); redraw();
  document.querySelectorAll<HTMLButtonElement>('#plans button').forEach((b) => b.setAttribute('aria-pressed', String(b.dataset.id === id)));
  $('plan').textContent = SAY[id]!;
  say(tool ? hint(tool) : REST);
}
const REST = 'Choisis un bâtiment, puis touche la ville pour le poser.';
const hint = (t: BuildingType) => { const [w, d] = sizeOf(t); return `${name(t)} : ${m(w)} m de façade, ${m(d)} m de fond. Touche la ville, ${FEM.has(t) ? 'elle' : 'il'} se range ${FEM.has(t) ? 'toute seule' : 'tout seul'}.`; };
function aim(e: PointerEvent): P { const b = cv.getBoundingClientRect(); return back(e.clientX - b.left - b.width / 2, e.clientY - b.top - b.height / 2); }
function find(x: number, z: number): Pose | null {
  const plan = ready(), R = wall();
  for (let k = 0; k < 4; k++) {
    const p = plan.near(tool!, x + k * 0.7, z - k * 0.4, R, 9);
    if (!p) return null;
    if (!plan.ready || plan.ready(p, R)) return p;
  }
  return null;
}
let moving = 0;
cv.addEventListener('pointermove', (e) => {
  if (!tool || e.pointerType === 'touch' || moving) return;
  moving = requestAnimationFrame(() => {
    moving = 0;
    if (!tool) return;
    const p = find(...aim(e));
    ghost = p && { pose: p, edges: ((p as { path?: P[] }).path ?? []).slice(1).map((b, i, l): Edge => { const a = i ? l[i - 1]! : (p as { path?: P[] }).path![0]!; return [a[0], a[1], b[0], b[1], 0.46, 1]; }) };
    redraw();
  });
});
cv.addEventListener('pointerleave', () => { ghost = null; redraw(); });
cv.addEventListener('click', (e) => {
  stop();
  if (!tool) { say(REST); return; }
  const p = find(...aim(e as PointerEvent));
  if (!p) { say(`Pas de place ici pour ${FEM.has(tool) ? 'une' : 'un'} ${name(tool).toLowerCase()}. Essaie un peu plus loin.`); return; }
  const before = ready().edges(wall()).length;
  ready().add(p); extra.push(p); ghost = null;
  const grown = ready().edges(wall()).length - before;
  say(`${name(tool)} ${FEM.has(tool) ? 'posée' : 'posé'}${grown > 0 ? `, et le chemin s’allonge jusqu’à ${FEM.has(tool) ? 'elle' : 'lui'}.` : '. Le chemin était déjà là.'}`);
  head(); redraw();
});
$('annuler').onclick = () => { const keep = extra.slice(0, -1); reset(); extra = keep; say(tool ? hint(tool) : REST); head(); redraw(); };
$('temps').oninput = (e) => { stop(); go(+(e.target as HTMLInputElement).value); };
$('jouer').onclick = () => {
  if (playing) { stop(); return; }
  if (n >= now().steps.length) go(4);
  $('jouer').textContent = 'Pause';
  playing = window.setInterval(() => { if (n >= now().steps.length) stop(); else go(n + 1); }, 140);
};
$('autre').onclick = () => { stop(); const d = now().steps[Math.max(0, n - 1)]!.day; who = who === 'thomas' ? 'sophie' : 'thomas'; $<HTMLInputElement>('temps').max = String(now().steps.length); go(now().steps.filter((s) => s.day <= d).length); };
// Les huit bâtiments, dessinés à la même échelle.
for (const t of ['statue', 'fountain', 'garden', 'market', 'house', 'sawmill', 'brickworks', 'quarry'] as BuildingType[]) {
  const b = document.createElement('button'), [w, d] = sizeOf(t), i = document.createElement('i'), s = document.createElement('span');
  i.style.cssText = `width:${w * 6.6}px;height:${d * 6.6}px;background:${ROOF[t]![t === 'market' ? 1 : t === 'garden' || t === 'fountain' || t === 'statue' ? 1 : 0]};border-radius:${t === 'fountain' ? '50%' : '3px'}`;
  s.textContent = name(t);
  b.append(i, s); b.id = `b-${t}`; b.setAttribute('aria-pressed', 'false');
  b.onclick = () => { stop(); tool = tool === t ? null : t; ghost = null; document.querySelectorAll('#tailles button').forEach((x) => x.setAttribute('aria-pressed', String(x === b && !!tool))); cv.style.cursor = tool ? 'crosshair' : ''; say(tool ? hint(t) : REST); redraw(); };
  $('tailles').append(b);
}
document.querySelectorAll<HTMLButtonElement>('#plans button').forEach((b) => { b.onclick = () => { stop(); choose(b.dataset.id!); }; });
document.querySelectorAll<HTMLButtonElement>('#dates button').forEach((b) => {
  b.onclick = () => {
    document.querySelectorAll('#dates button').forEach((x) => x.setAttribute('aria-pressed', String(x === b)));
    document.querySelectorAll<HTMLImageElement>('#vues img').forEach((im) => { im.src = `img/${im.dataset.p}-${b.dataset.j}.jpg`; });
  };
});
fetch('data.json').then((r) => r.json()).then((all: Data[]) => {
  for (const d of all) data.set(`${d.who}-${d.id}`, d);
  $<HTMLInputElement>('temps').max = String(now().steps.length);
  n = now().steps.filter((s) => s.day <= 60).length;
  choose('rondes');
  scale = 6;
  new ResizeObserver(redraw).observe(cv);
}).catch(() => say('La simulation n’a pas chargé. Recharge la page.'));
(globalThis as unknown as { essai: unknown }).essai = { find: (t: BuildingType, x: number, z: number) => { tool = t; return find(x, z); }, go, choose, at: (x: number, z: number) => at(x, z) };
