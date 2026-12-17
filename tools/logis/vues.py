"""Les vues des prototypes de logements. Travaille dans RENDUS_DIR (voir tools/rendus/lib.py) : g/game = une copie du
jeu passée par patch_kvues.py et patch_logis.py, cites/ = les cités de cites.test.ts, vues/ = les images.

RENDUS_DIR=<dossier> python tools/logis/vues.py page
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "rendus"))
from lib import run, show, at, sheet
Y = 0.62
def row(off, far, y=0.0):
    return {'x': math.cos(Y)*off + math.sin(Y)*far, 'z': -math.sin(Y)*off + math.cos(Y)*far, 'y': y}
what = sys.argv[1]
if what == 'rang':
    run('rang', [1800, 760], [
        dict(name='tout', show=show('rang'), dist=30, fov=40, pitch=20, yaw=0, nomist=1, **row(0, 24, 1.4)),
        dict(name='gauche', show=show('rang'), dist=15, fov=40, pitch=22, yaw=0, nomist=1, **row(-9.5, 24, 1.0)),
        dict(name='droite', show=show('rang'), dist=20, fov=40, pitch=22, yaw=0, nomist=1, **row(7.5, 24, 1.3)),
        dict(name='cabanons', show=show('rang-cabanons'), dist=11, fov=40, pitch=22, yaw=0, nomist=1, **row(0, 24, 0.6)),
    ], ss=1.5, nolife=1)
if what == 'cites':
    run('cites', [900, 1200], [dict(name=n, show=show('cite-'+n), home=[0.1, 0.16]) for n in ('1-cabanons','2-maisons','3-villas','4-domaines')], ss=1.5, nolife=1)
if what == 'pres':
    R = dict(dist=9.5, fov=40, pitch=26, nomist=1, yaw=-14)
    # rang : centres des bâtiments sur la ligne (largeurs 2, 2, 2, 4.6, 4.7, 9.5 ; écart 1.5)
    w=[2,2,2,4.6,4.7,9.5]; L=sum(w)+1.5*5; u=-L/2; c=[]
    for a in w: c.append(u+a/2); u+=a+1.5
    run('pres', [900, 700], [
        dict(name='cabanon', show=show('rang-cabanons'), **{**R,'dist':10,'yaw':0}, **row(0, 24, 0.6)),
        dict(name='maison', show=show('rang'), **{**R,'dist':7}, **row(c[1], 24, 0.8)),
        dict(name='brique', show=show('rang'), **{**R,'dist':7}, **row(c[2], 24, 0.8)),
        dict(name='villa', show=show('rang'), **{**R,'dist':10.5}, **row(c[3], 24.5, 1.0)),
        dict(name='palais', show=show('rang'), **{**R,'dist':11.5}, **row(c[4], 24.5, 1.2)),
        dict(name='domaine', show=show('rang'), **{**R,'dist':15.5}, **row(c[5], 24.5, 1.2)),
        dict(name='domaine-nuit', show=show('rang'), t=0.93, **{**R,'dist':15.5}, **row(c[5], 24.5, 1.2)),
    ], ss=2, nolife=1)
if what == 'page':
    R = dict(fov=40, pitch=26, nomist=1, yaw=-14)
    w=[2,2,2,4.6,4.7,9.5]; L=sum(w)+1.5*5; u=-L/2; c=[]
    for a in w: c.append(u+a/2); u+=a+1.5
    run('hero', [2200, 860], [dict(name='hero', show=show('rang'), dist=25, fov=40, pitch=19, yaw=0, nomist=1, **row(-0.2, 24, 2.2))], ss=1.5, nolife=1)
    run('pres', [1400, 1090], [
        dict(name='cabanon', show=show('rang-cabanons'), dist=10, **{**R,'yaw':0}, **row(0, 24, 0.6)),
        dict(name='maison', show=show('rang'), dist=10, **R, **row(c[1], 24, 0.7)),
        dict(name='brique', show=show('rang'), dist=10, **R, **row(c[2], 24, 0.7)),
        dict(name='villa', show=show('rang'), dist=10.5, **R, **row(c[3], 24.5, 1.0)),
        dict(name='palais', show=show('rang'), dist=11.5, **R, **row(c[4], 24.5, 1.2)),
        dict(name='domaine', show=show('rang'), dist=15.5, **R, **row(c[5], 24.5, 1.2)),
    ], ss=1.5, nolife=1)
    run('cites', [1200, 1500], [dict(name=n, show=show('cite-'+n), home=[0.1, 0.16]) for n in ('1-cabanons','2-maisons','3-villas','4-domaines')], ss=1.5, nolife=1)


def ligne(nom, skins, far=24, ecart=1.1):
    """Des modèles d'uniques.py côte à côte, face à la vue ; leurs fiches sont dans RENDUS_DIR/fiches."""
    d = json.load(open(show('rang')))
    d['buildings'] = []
    f = []
    for s in skins:
        p = f"{os.environ['RENDUS_DIR']}/fiches/{s}.json"
        f.append(json.load(open(p)) if os.path.exists(p) else dict(nom='logis-' + s, w=2.0, d=2.1, palms=[]))
    u = -(sum(q['w'] for q in f) + ecart * (len(f) - 1)) / 2
    for k, q in enumerate(f):
        # Les façades sur une même ligne : les grandes s'étendent vers l'arrière.
        p = row(u + q['w'] / 2, far - q['d'] / 2)
        u += q['w'] + ecart
        d['buildings'].append(dict(id=900 + k * 10, type='house', i=50 + k * 6, j=50, w=1, d=1, state='built', pol=[p['x'], p['z'], Y, 30, 0, 1],
                                   box=[p['x'] - 3, p['z'] - 3, p['x'] + 3, p['z'] + 3], skin=q['nom'], m=0, palms=q['palms']))
    json.dump(d, open(show(nom), 'w'))


if what == 'uniques':
    ligne('grandit', ['cabanon-a', 'u-2-2', 'u-2-5', 'u-2-10', 'u-2-17'])
    ligne('grandit2', ['cabanon-c', 'u-3-3', 'u-3-6', 'u-3-11', 'u-3-18'])
    ligne('voisins', ['u-4-6', 'u-4-6-v', 'u-4-6-e', 'u-4-6-m'], ecart=1.6)
    run('lignes', [2000, 800], [dict(name=n, show=show(n), dist=d, fov=40, pitch=24, yaw=0, nomist=1, **row(0, 22, 1.2)) for n, d in (('grandit', 19), ('grandit2', 18), ('voisins', 19.5))], ss=1.5, nolife=1)
if what == 'villes':
    N = ('jeune', 'ville', 'grande', 'quartiers')
    run('org', [1200, 1500], [dict(name=n, show=show('org-' + n), home=[0.1, 0.16]) for n in N], ss=1.5)
    run('orgp', [2000, 1200], [dict(name=n, show=show('org-' + n), dist=30, fov=40, pitch=31, yaw=0, nomist=1, **at(0, 13, 1.5)) for n in N], ss=1.5)
if what == 'quartier':
    N = sys.argv[2].split(',') if len(sys.argv) > 2 else ['verrou'] + [format(k, '04b') for k in range(16)]
    run('quartier', [1500, 1000], [dict(name=n, show=show('q-' + n), dist=23.5, fov=40, pitch=34, yaw=0, nomist=1, **at(0.2, 20.6, 0.8)) for n in N], ss=1.5, nolife=1)
if what == 'niveaux':
    for g in (33, 38, 41):
        ligne('niveaux-%d' % g, ['u-%d-%d-p' % (g, n) for n in (2, 4, 7, 10, 14)], ecart=1.2)
    run('niveaux', [2000, 800], [dict(name='n%d' % g, show=show('niveaux-%d' % g), dist=19, fov=40, pitch=24, yaw=0, nomist=1, **row(0, 22, 1.2)) for g in (33, 38, 41)], ss=1.5, nolife=1)
