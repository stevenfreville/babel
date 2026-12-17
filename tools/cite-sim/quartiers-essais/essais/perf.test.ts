import { it } from 'vitest';
import { Session } from 'node:inspector/promises';
import { run } from '../src/rules/__tests__/bot';
it('profil', async () => {
  const s = new Session(); s.connect();
  await s.post('Profiler.enable'); await s.post('Profiler.start');
  const t = performance.now();
  run(3, 'typique', 365);
  console.log('une année', Math.round(performance.now() - t), 'ms');
  const { profile } = await s.post('Profiler.stop') as any;
  const self = new Map<string, number>(); const dt = profile.timeDeltas; const by = new Map(profile.nodes.map((n: any) => [n.id, n]));
  profile.samples.forEach((id: number, i: number) => { const f = (by.get(id) as any).callFrame; const key = `${f.functionName || '?'} ${f.url.split('/').pop()}:${f.lineNumber}`; self.set(key, (self.get(key) ?? 0) + dt[i] / 1000); });
  console.log([...self].sort((a, b) => b[1] - a[1]).slice(0, 14).map(([k, v]) => `${Math.round(v)} ms ${k}`).join('\n'));
});
