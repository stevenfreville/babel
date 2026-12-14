"""Lancer des vues du jeu (option --kvues, voir patch_kvues.py) et en faire des planches.
Le dossier de travail (copie du jeu dans g/game, cités dans cites/, vues dans vues/) : RENDUS_DIR."""
import json
import math
import os
import subprocess

D = os.environ.get('RENDUS_DIR', 'C:/Users/Steven-PC/AppData/Local/Temp/claude/s/208393172344/scratchpad/rendus')
GODOT = (os.environ['LOCALAPPDATA'] + '/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/'
         'Godot_v4.7.2-stable_win64_console.exe')
Y = 0.62      # KingdomView.HOME_YAW
T = 0.34      # le matin
NUIT = 0.93


def show(n):
    return f'{D}/cites/{n}.json'


def at(off=0.0, fwd=0.0, y=0.0):
    """off : décale la cible vers la droite de l'image (la tour part à gauche) ; fwd : vers le joueur."""
    return {'x': math.cos(Y) * off + math.sin(Y) * fwd, 'z': -math.sin(Y) * off + math.cos(Y) * fwd, 'y': y}


def run(name, size, shots, **kw):
    f = f'{D}/{name}.json'
    json.dump({'out': f'{D}/vues/{name}', 'size': size, 'shots': shots, **kw}, open(f, 'w'))
    r = subprocess.run([GODOT, '--path', f'{D}/g/game', '--resolution', '1280x720', 'res://kingdom.tscn', '--', f'--kvues={f}'],
                       capture_output=True, text=True, errors='replace', timeout=900)
    for line in r.stdout.splitlines() + r.stderr.splitlines():
        if line.startswith(('vue', 'proj')) or 'SCRIPT ERROR' in line or 'Parse Error' in line or line.strip().startswith('at:'):
            print(line)


def sheet(d, names, cols=3, w=820, out='s.jpg'):
    from PIL import Image, ImageDraw
    ims = [Image.open(f'{D}/vues/{d}/{n}.png').convert('RGB') for n in names]
    ims = [i.resize((w, int(i.height * w / i.width))) for i in ims]
    h = max(i.height for i in ims)
    rows = -(-len(ims) // cols)
    s = Image.new('RGB', (w * cols, h * rows), (255, 255, 255))
    d2 = ImageDraw.Draw(s)
    for k, i in enumerate(ims):
        s.paste(i, (k % cols * w, k // cols * h))
        d2.text((k % cols * w + 8, k // cols * h + 8), names[k], fill='black')
    s.save(f'{D}/{out}', quality=86)
    return f'{D}/{out}'


def clean(n, out=None, **over):
    """La même cité sans les étiquettes de l'interface (sabliers), avec d'autres valeurs si on en donne."""
    c = json.load(open(show(n), encoding='utf-8'))
    c['floorTag'] = None
    for b in c['buildings']:
        b.pop('tag', None)
    c.update(over)
    out = out or n + '-c'
    json.dump(c, open(show(out), 'w', encoding='utf-8'))
    return show(out)
