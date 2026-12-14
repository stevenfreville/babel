"""Les écrans de l'appli pour le store, pris sur l'émulateur : python tools/rendus/ecrans.py fr|en [étapes]

Étapes (toutes par défaut) : lancer tour blocage presage matin
Sorties : <EMU_OUT>/<langue>-tour.png, -blocage.png, -presage.png, -matin.png (1080 x 2400).

La cité : la sauvegarde EMU_SAVE (une cité jouée par le robot, voir cites.py), remise à l'heure et posée dans
l'appli avant de lancer. Les positions des touches sont celles d'un écran 1080 x 2400 ; le robot d'Android ne
sait pas lire l'écran de l'appli (la cité bouge sans arrêt), donc on touche à l'aveugle et on regarde les vignettes.
Les outils de test de l'appli (Réglages > Outils de test) donnent le présage et le retour après une frappe.
"""
import json
import sys
import time

from emu import OUT, PKG, back, put, sh, shot, start, stop, swipe, tap

SAVE = f'{OUT}/kingdom.json'
LOCALE = {'fr': 'fr-FR', 'en': 'en-US'}


def lancer(lang):
    """La langue de l'appli, la cité remise à neuf et à l'heure, puis l'appli sur Metro."""
    k = json.load(open(SAVE, encoding='utf-8'))
    d = int(time.time() * 1000) - k['clock']
    k['clock'] += d
    k['createdAt'] += d
    json.dump(k, open(f'{OUT}/kingdom-now.json', 'w', encoding='utf-8'))
    stop()
    sh(f'cmd locale set-app-locales {PKG} --locales {LOCALE[lang]}')
    put(f'{OUT}/kingdom-now.json', 'kingdom.json')
    start(wait=110)


def outils():
    """Ouvre Réglages > Outils de test, onglet Calamités (les deux positions possibles des onglets)."""
    tap(972, 172, wait=2)
    swipe(540, 2000, 540, 700, 400, wait=1.2)     # deux fois : la liste est plus longue qu'un geste
    swipe(540, 2000, 540, 700, 400, wait=1.2)
    tap(540, 2136, wait=2.5)                      # « Outils de test », tout en bas
    tap(666, 868, wait=1.2)
    tap(666, 722, wait=1.2)


def tour(lang):
    tap(540, 1000, wait=4)
    shot(f'{lang}-tour')
    tap(114, 176, wait=2.5)


def blocage(lang):
    tap(540, 2110, wait=3.5)      # Bâtir
    tap(540, 2210, wait=3)        # Reprendre
    shot(f'{lang}-duree')
    tap(540, 2210, wait=7)        # Bloquer mes applis
    shot(f'{lang}-blocage')
    tap(540, 2205, wait=9)        # Arrêter le chantier, puis le mot qui s'efface


def presage(lang):
    outils()
    tap(338, 1036, wait=.8)       # Feu
    tap(200, 1812, wait=1)        # Présage
    tap(978, 438, wait=32)        # ferme les outils ; la masse met une demi-minute à couvrir le ciel
    shot(f'{lang}-presage')
    back(wait=2.5)                # ferme la feuille


def matin(lang):
    """Le retour après une frappe : la frappe se rejoue derrière la carte. Une rafale, on garde la meilleure vue."""
    outils()
    tap(796, 2022, wait=1)        # Hier soir ×3
    tap(978, 438, wait=6)         # ferme les outils
    for k in range(12):
        shot(f'{lang}-matin-{k:02d}')
        time.sleep(2)


if __name__ == '__main__':
    lang = sys.argv[1]
    for etape in sys.argv[2:] or ['lancer', 'tour', 'blocage', 'presage', 'matin']:
        globals()[etape](lang)
        print(etape, 'fait')
