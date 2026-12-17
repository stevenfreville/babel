"""Construit la page du simulateur : python page.py <dossier des plans (PLANS_OUT)> <dossier des images>."""
import json, os, subprocess, sys
from PIL import Image
ICI = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(ICI + '/../../../..'); P = R + '/art/progression/chemins/page'
plans, vues = sys.argv[1], sys.argv[2]
out = []
for who in ('thomas', 'sophie'):
    seed = json.load(open(f'{plans}/../suites/{who}.json'))['seed']
    for i in ('anneaux', 'quartiers', 'branches', 'rondes'):
        d = json.load(open(f'{plans}/{who}-{i}.json')); d['seed'] = seed; out.append(d)
open(P + '/data.json', 'w').write('[' + ',\n'.join(json.dumps(d, separators=(',', ':')) for d in out) + ']')
for i in ('quartiers', 'branches', 'rondes'):
    for j in (14, 60, 365): Image.open(f'{vues}/vues/{i}-{j}/thomas-j{j:03d}-{i}.png').convert('RGB').resize((1300, 867), Image.LANCZOS).save(f'{P}/img/{i}-{j}.jpg', quality=84)
subprocess.run(['node', R + '/app/node_modules/rolldown/bin/cli.mjs', ICI + '/page.ts', '--format', 'iife', '--minify', '--file', P + '/sim.js'], check=True, cwd=R + '/app')
print({f: os.path.getsize(P + '/' + f) // 1024 for f in ('data.json', 'sim.js', 'index.html')})
