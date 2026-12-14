# -*- coding: utf-8 -*-
"""Maquettes « Retour dans les panneaux » (14 décembre) : la fiche d'un bâtiment et les réglages, aujourd'hui
puis en 3 propositions pour la flèche retour. Écrit une planche Design : project/canvas.json et un .dc.html
par écran, aux couleurs et aux tailles du kit (app/src/ui/theme.ts, de jour).

    python gen.py <dossier de sortie>

Le fond (fond-cite.jpg, une capture du Pixel) est déjà envoyé sur la planche : BG est son adresse.
"""
import json
import math
import os
import sys

BG = '/_blob/44f6a2073343992146b61b0771f2b84b'
W, H = 390, 844

TEXT, DIM, GAIN, LOSS = '#2E2216', '#5E4E3B', '#1B7455', '#B8471B'
LOSS_BG = 'rgba(184, 71, 27, 0.08)'
CARD, CARD_BORDER, CARD_ON = 'rgba(255, 250, 240, 0.5)', 'rgba(176, 122, 52, 0.24)', 'rgba(168, 105, 30, 0.13)'
GOLD, GLOW, ON_GOLD = '#A8691E', '#FFBE64', '#FFF7EA'
RING, RING_FILL, TRACK = 'rgba(46, 34, 22, 0.38)', 'rgba(255, 243, 224, 0.34)', 'rgba(46, 34, 22, 0.3)'
VEIL = '255, 243, 224'

T = {
    'title': 'font-size: 21px; line-height: 27px; font-weight: 400',
    'heading': 'font-size: 15px; line-height: 20px; font-weight: 500',
    'button': 'font-size: 13px; line-height: 17px; font-weight: 500; letter-spacing: 3.6px; text-transform: uppercase',
    'value': 'font-size: 18px; line-height: 24px; font-weight: 400',
    'caption': 'font-size: 13px; line-height: 18px; font-weight: 400',
    'label': 'font-size: 11px; line-height: 15px; font-weight: 500; letter-spacing: 3.3px; text-transform: uppercase',
}


def O(cx, cy, r):
    return f'M{cx - r} {cy}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0'


# Les tracés du kit (app/src/ui/kit/Icon.tsx). « deplacer » n'y est pas encore : quatre flèches, même trait.
P = {
    'temps': 'M6 3h12M6 21h12M7 3c0 5 4 6 5 9-1 3-5 4-5 9M17 3c0 5-4 6-5 9 1 3 5 4 5 9M9.5 18.5h5',
    'bois': f'{O(7.5, 15.5, 3.5)}{O(7.5, 15.5, 1.2)}M5.4 12.7L14.2 6.1A3.5 3.5 0 0 1 18.4 11.7L9.6 18.3',
    'briques': 'M3 13.5h8.5v5.5H3zM12.5 13.5H21v5.5h-8.5zM7.5 7.5H16v6H7.5z',
    'population': f'{O(9, 8, 3)}M3.5 19c0-3 2.5-5 5.5-5s5.5 2 5.5 5{O(17, 9, 2.4)}M15.5 14.2c2.8-.3 5 1.6 5 4.8',
    'maison': 'M4 11l8-6 8 6M6 10v9h12v-9M10 19v-5h4v5',
    'scierie': 'M5.2 16.5L3.7 14.1L5.9 13.5L5.6 10.8L7.8 11.2L8.7 8.6L10.5 9.9L12.5 7.9L13.5 9.9L16.1 9L16.2 11.2L19 11.5L18.1 13.5L20.5 15L18.8 16.5M10.2 16.5a1.8 1.8 0 0 1 3.6 0M2.5 16.5h19M5 16.5v4.5M19 16.5v4.5',
    'briqueterie': 'M4 19a8 8 0 0 1 16 0zM10 19v-3a2 2 0 0 1 4 0v3M13 8c1-1.2 0-2.3 1-3.5',
    'tour': 'M3.5 20h17M5.5 20L5.9 15.5H18.1L18.5 20M7.3 15.5L7.6 11.5H16.4L16.7 15.5M8.9 11.5L9.1 8H14.9L15.1 11.5M10.7 8V5h2.6v3M8.6 20v-1.6a1 1 0 0 1 2 0V20M13.4 20v-1.6a1 1 0 0 1 2 0V20',
    'solidite': 'M12 3l7 2.8v5.4c0 4.4-2.9 7.9-7 9.8-4.1-1.9-7-5.4-7-9.8V5.8zM12 7.5v9',
    'cadenas': 'M7 11h10a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2zM8 11V8a4 4 0 0 1 8 0v3',
    'fermer': 'M6 6l12 12M18 6L6 18',
    'retour': 'M15 5l-7 7 7 7',
    'fleche': 'M5 12h13M13 6l6 6-6 6',
    'chevron': 'M7 9.5l5 5 5-5',
    'applis': 'M8 2.5h8a2 2 0 0 1 2 2v15a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2v-15a2 2 0 0 1 2-2zM10.5 18.5h3',
    'cloche': 'M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 2h-15zM10 20.5a2 2 0 0 0 4 0',
    'deplacer': 'M12 3.5v17M3.5 12h17M9.5 6l2.5-2.5L14.5 6M9.5 18l2.5 2.5 2.5-2.5M6 9.5L3.5 12 6 14.5M18 9.5l2.5 2.5-2.5 2.5',
}


def icon(name, size, color=None):
    w = 1.2 if size >= 40 else 1.35 if size >= 28 else 1.5
    unit = 26 / size
    glow_px = 2.2 if size < 20 else 3
    glow = color or GLOW
    d = P[name]
    return (
        f'<svg aria-hidden="true" width="{size}" height="{size}" viewBox="-1 -1 26 26" fill="none" stroke-linecap="round" '
        f'stroke-linejoin="round" style="flex: none; display: block">'
        f'<path d="{d}" stroke="{glow}" stroke-opacity="0.2" stroke-width="{w + glow_px * unit:.2f}"></path>'
        f'<path d="{d}" stroke="{glow}" stroke-opacity="0.3" stroke-width="{w + glow_px / 2 * unit:.2f}"></path>'
        f'<path d="{d}" stroke="{color or GOLD}" stroke-width="{w}"></path></svg>'
    )


BTN = 'box-sizing: border-box; margin: 0; font-family: inherit; cursor: pointer; white-space: nowrap'


def disc(glyph, label, on='sheet', d=48):
    """IconButton : un anneau et son icône. Dans un panneau, la teinte des cartes ; sur la cité, le filet fin."""
    bg, bd = (CARD, CARD_BORDER) if on == 'sheet' else (RING_FILL, RING)
    return (
        f'<button aria-label="{label}" style="{BTN}; flex: none; width: {d}px; height: {d}px; border-radius: 50%; '
        f'border: 1px solid {bd}; background: {bg}; padding: 0; display: flex; align-items: center; justify-content: center">'
        f'{icon(glyph, 22)}</button>'
    )


def secondary(label, tall=False, grow=False):
    h, pad = (56, 20) if tall else (52, 24)
    flex = 'flex: 1 1 0; min-width: 0' if grow else 'flex: none'
    return (
        f'<button style="{BTN}; {flex}; height: {h}px; border-radius: {h // 2}px; border: 1px solid {CARD_BORDER}; '
        f'background: {CARD}; padding: 0 {pad}px; {T["heading"]}; color: {TEXT}">{label}</button>'
    )


def primary(label, sub=None, grow=True):
    flex, pad = ('flex: 1 1 0; min-width: 0', 12) if grow else ('flex: none', 24)
    inner = f'<span style="display: block; {T["button"]}; padding-left: 3.6px">{label}</span>'
    if sub:
        inner += f'<span style="display: block; {T["caption"]}; opacity: 0.8">{sub}</span>'
    return (
        f'<button style="{BTN}; {flex}; height: 56px; border-radius: 28px; border: 0; background: {GOLD}; '
        f'color: {ON_GOLD}; padding: 0 {pad}px; text-align: center">{inner}</button>'
    )


def row(*kids):
    return '<div style="display: flex; gap: 10px">' + ''.join(kids) + '</div>'


def amount(ic, text, tone=DIM):
    return (
        f'<span style="display: flex; align-items: center; gap: 4px">{icon(ic, 18, None if tone == DIM else tone)}'
        f'<span style="{T["caption"]}; color: {tone}">{text}</span></span>'
    )


def word(text, tone=DIM):
    return f'<span style="{T["caption"]}; color: {tone}">{text}</span>'


def head(ic, title, sub, loss=False, left='', right=''):
    """SheetHead d'un bâtiment : son icône dans un anneau de 56, son nom, une ligne. `left`, `right` : les coins."""
    look, col = (f'background: {LOSS_BG}; border: 1.5px solid {LOSS}', LOSS) if loss else (f'background: {RING_FILL}; border: 1px solid {RING}', None)
    corners = ''
    if left:
        corners += f'<div style="position: absolute; left: -4px; top: 4px">{left}</div>'
    if right:
        corners += f'<div style="position: absolute; right: -4px; top: 4px">{right}</div>'
    return (
        f'<div style="position: relative; display: flex; flex-direction: column; align-items: center; gap: 3px">{corners}'
        f'<div style="width: 56px; height: 56px; box-sizing: border-box; border-radius: 50%; {look}; display: flex; '
        f'align-items: center; justify-content: center">{icon(ic, 26, col)}</div>'
        f'<h1 style="margin: 4px 0 0; {T["title"]}; color: {TEXT}; text-align: center">{title}</h1>'
        f'<div style="display: flex; flex-wrap: wrap; align-items: center; justify-content: center; column-gap: 12px; row-gap: 2px">{sub}</div>'
        f'</div>'
    )


def head_label(label, left='', right=''):
    """SheetHead d'un panneau à nom : « RÉGLAGES » au milieu, un anneau dans un coin."""
    corners = ''
    if left:
        corners += f'<div style="position: absolute; left: -4px; top: 0">{left}</div>'
    if right:
        corners += f'<div style="position: absolute; right: -4px; top: 0">{right}</div>'
    return (
        f'<div style="position: relative; min-height: 48px; display: flex; align-items: center; justify-content: center">{corners}'
        f'<h1 style="margin: 0; {T["label"]}; color: {TEXT}; padding-left: 3.3px">{label}</h1></div>'
    )


def section(label):
    return f'<div style="margin-top: 4px; padding-left: 3.3px; {T["label"]}; color: {DIM}; text-align: center">{label}</div>'


def hint(text):
    return f'<p style="margin: 0; {T["caption"]}; color: {DIM}; text-align: center">{text}</p>'


def choices(opts, on):
    out = ''
    for i, o in enumerate(opts):
        look = f'border: 1.5px solid {GOLD}; background: {CARD_ON}' if i == on else f'border: 1px solid {CARD_BORDER}; background: {CARD}'
        out += (
            f'<button aria-pressed="{"true" if i == on else "false"}" style="{BTN}; flex: 1 1 0; min-width: 0; height: 52px; '
            f'border-radius: 26px; {look}; padding: 0; {T["heading"]}; color: {TEXT}">{o}</button>'
        )
    return f'<div style="display: flex; gap: 8px">{out}</div>'


def progress(value, left):
    return (
        f'<div style="display: flex; align-items: center; gap: 12px"><div style="flex: 1; height: 4px; border-radius: 2px; '
        f'background: {TRACK}; overflow: hidden"><div style="width: {value}%; height: 4px; border-radius: 2px; background: {GOLD}"></div></div>'
        f'{amount("temps", left)}</div>'
    )


def list_row(ic, title, sub):
    return (
        f'<div style="min-height: 64px; box-sizing: border-box; border-radius: 22px; padding: 8px 12px; background: {CARD}; '
        f'border: 1px solid {CARD_BORDER}; display: flex; align-items: center; gap: 12px">{icon(ic, 30)}'
        f'<div style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 1px">'
        f'<span style="{T["heading"]}; color: {TEXT}">{title}</span><span style="{T["caption"]}; color: {DIM}">{sub}</span></div>'
        f'{icon("fleche", 18)}</div>'
    )


def sheet(*rows):
    """Sheet : le voile qui monte du bas (transparent 90 au-dessus, presque plein dessous), 24 sur les côtés, 12 entre les rangées."""
    return (
        f'<div style="position: absolute; left: 0; right: 0; bottom: 0; box-sizing: border-box; padding: 90px 24px 44px; '
        f'display: flex; flex-direction: column; gap: 12px; background: linear-gradient(to bottom, rgba({VEIL}, 0) 0px, '
        f'rgba({VEIL}, 0.86) 114px, rgba({VEIL}, 0.95) 100%)">' + ''.join(rows) + '</div>'
    )


def top_disc():
    """Le disque retour de TopBar, en haut à gauche de l'écran, sur la cité."""
    return f'<div style="position: absolute; left: 16px; top: 48px">{disc("retour", "Retour", on="city")}</div>'


HALO = 'text-shadow: 0 0 6px rgba(255, 246, 228, 0.95)'


def hud():
    """Le haut de l'accueil, qui reste sous Réglages : le cadran de la Menace, les matières, le fil du palier."""
    r = 28
    length = 2 * math.pi * r

    def stat(ic, value):
        return f'<span style="display: flex; align-items: center; gap: 5px">{icon(ic, 18)}<span style="{T["value"]}; color: {TEXT}; {HALO}">{value}</span></span>'

    return (
        f'<div style="position: absolute; left: 0; right: 0; top: 0; height: 220px; background: linear-gradient(to bottom, rgba({VEIL}, 0.6), rgba({VEIL}, 0))"></div>'
        f'<div style="position: absolute; left: 16px; right: 16px; top: 48px">'
        f'<div style="display: flex; align-items: center; gap: 14px">'
        f'<div style="position: relative; flex: none; width: 64px; height: 64px; border-radius: 50%; background: {RING_FILL}; display: flex; align-items: center; justify-content: center">'
        f'<svg aria-hidden="true" width="64" height="64" viewBox="0 0 64 64" fill="none" style="position: absolute; left: 0; top: 0">'
        f'<circle cx="32" cy="32" r="{r}" stroke="{RING}" stroke-width="1"></circle>'
        f'<circle cx="32" cy="32" r="{r}" stroke="{GOLD}" stroke-width="2" stroke-linecap="round" stroke-dasharray="{0.42 * length:.1f} {length:.1f}" transform="rotate(-90 32 32)"></circle></svg>'
        f'<span style="position: relative; {T["title"]}; color: {TEXT}; {HALO}">42</span></div>'
        f'<div style="display: flex; align-items: center; gap: 16px">{stat("bois", 120)}{stat("briques", 45)}{icon("chevron", 18)}</div></div>'
        f'<div style="min-height: 48px; padding: 0 4px; display: flex; flex-direction: column; justify-content: center; gap: 7px">'
        f'<div style="height: 1px; background: {RING}"><div style="width: 62%; height: 1px; background: {GOLD}; box-shadow: 0 0 6px {GOLD}"></div></div>'
        f'<div style="display: flex; align-items: center; justify-content: space-between">'
        f'<span style="{T["label"]}; color: {TEXT}; {HALO}">Bourg</span>'
        f'<span style="display: flex; align-items: center; gap: 5px">{icon("population", 13)}<span style="{T["label"]}; letter-spacing: 1.5px; color: {DIM}; {HALO}">37 / 60</span></span>'
        f'</div></div></div>'
    )


def page(title, view, body):
    """Un écran : le fond cadré sur ce qu'on regarde (échelle, point de l'image, hauteur où il se pose), puis l'interface."""
    s, fx, fy, cy = view
    return f'''<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@400;500&display=swap" rel="stylesheet">
<style>
body{{margin:0}}
</style>
</helmet>
<div style="position: relative; width: {W}px; height: {H}px; overflow: hidden; background: #E9C98B; font-family: Jost, system-ui, sans-serif; color: {TEXT}">
<img src="{BG}" alt="" style="position: absolute; left: {195 - fx * s:.0f}px; top: {cy - fy * s:.0f}px; width: {1080 * s:.0f}px; max-width: none">
{body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{W},"height":{H}}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
'''


# ---- Ce que chaque écran montre ----------------------------------------------------------------------------------

BACK = lambda on='sheet', d=48: disc('retour', 'Retour', on, d)
MOVE = lambda: disc('deplacer', 'Déplacer')
CLOSE = lambda: disc('fermer', 'Fermer les réglages')

SAWMILL = dict(ic='scierie', title='Scierie', sub=word('En bon état') + amount('solidite', '2/2') + amount('bois', '+3/h', GAIN))
HOUSE = dict(ic='maison', title='Maison', sub=word('En bon état') + amount('solidite', '2/2') + amount('population', '+5', GAIN))
KILN = dict(ic='briqueterie', title='Briqueterie', loss=True,
            sub=word('Abîmée', LOSS) + amount('solidite', '2/3', LOSS) + amount('briques', '+1/h', LOSS))

UPGRADE = dict(label='Améliorer', sub='Maison de brique')
REPAIR = dict(label='Réparer', sub='Tes applis se bloquent')


def repair_rows():
    return (progress(0, '15') + section('Durée du blocage') + choices(['25 min', '1 h', '2 h'], 0)
            + hint('La briqueterie sera réparée pendant ce blocage.'))


def settings_rows():
    return (
        list_row('applis', 'Mes applis', '4 applis suivies') + section('Limite du jour')
        + choices(['30 min', '1 h', '1 h 30', '2 h'], 1) + hint('Au-delà, une calamité approche de ta cité.')
        + list_row('cadenas', 'Autorisations', '3 sur 3 accordées') + list_row('cloche', 'Notifications', 'Toutes allumées')
        + list_row('tour', 'Comment ça marche', 'Le temps, le blocage, le scroll')
    )


# Le cadrage de la cité : (échelle, x et y du bâtiment dans l'image, hauteur où il se pose à l'écran).
V_SAWMILL = (0.72, 340, 1575, 330)
V_HOUSE = (0.80, 265, 1465, 300)
V_KILN = (0.76, 775, 1425, 215)
V_HOME = (0.42, 540, 1330, 470)

SCREENS = {
    # Aujourd'hui
    'Main': ('Aujourd’hui, scierie', V_SAWMILL, sheet(head(**SAWMILL), secondary('Déplacer'), secondary('Retour'))),
    'Auj-maison': ('Aujourd’hui, maison', V_HOUSE, sheet(
        head(**HOUSE), secondary('Déplacer'), row(secondary('Retour', tall=True), primary(**UPGRADE)))),
    'Auj-abimee': ('Aujourd’hui, briqueterie abîmée', V_KILN, sheet(
        head(**KILN), repair_rows(), secondary('Déplacer'), row(secondary('Retour', tall=True), primary(**REPAIR)))),
    'Auj-reglages': ('Aujourd’hui, réglages', V_HOME, hud() + sheet(head_label('Réglages', right=CLOSE()), settings_rows())),

    # A : la flèche en haut à gauche de l'écran (le disque de Placer et d'Améliorer)
    'A-scierie': ('A, scierie', V_SAWMILL, top_disc() + sheet(head(**SAWMILL), secondary('Déplacer'))),
    'A-maison': ('A, maison', V_HOUSE, top_disc() + sheet(
        head(**HOUSE), row(secondary('Déplacer', tall=True), primary(**UPGRADE)))),
    'A-abimee': ('A, briqueterie abîmée', V_KILN, top_disc() + sheet(
        head(**KILN), repair_rows(), row(secondary('Déplacer', tall=True), primary(**REPAIR)))),
    'A-reglages': ('A, réglages', V_HOME, hud() + sheet(head_label('Réglages', right=CLOSE()), settings_rows())),

    # B : la flèche dans le coin gauche du panneau, Déplacer en anneau dans le coin droit
    'B-scierie': ('B, scierie', V_SAWMILL, sheet(head(**SAWMILL, left=BACK(), right=MOVE()))),
    'B-maison': ('B, maison', V_HOUSE, sheet(head(**HOUSE, left=BACK(), right=MOVE()), primary(**UPGRADE, grow=False))),
    'B-abimee': ('B, briqueterie abîmée', V_KILN, sheet(
        head(**KILN, left=BACK(), right=MOVE()), repair_rows(), primary(**REPAIR, grow=False))),
    'B-reglages': ('B, réglages', V_HOME, hud() + sheet(head_label('Réglages', left=BACK()), settings_rows())),

    # C : la flèche en anneau à gauche du bouton du bas
    'C-scierie': ('C, scierie', V_SAWMILL, sheet(head(**SAWMILL), row(BACK(d=56), secondary('Déplacer', tall=True, grow=True)))),
    'C-maison': ('C, maison', V_HOUSE, sheet(
        head(**HOUSE), row(BACK(d=56), secondary('Déplacer', tall=True), primary(**UPGRADE)))),
    'C-abimee': ('C, briqueterie abîmée', V_KILN, sheet(
        head(**KILN), repair_rows(), row(BACK(d=56), secondary('Déplacer', tall=True), primary(**REPAIR)))),
    'C-reglages': ('C, réglages', V_HOME, hud() + sheet(head_label('Réglages', right=CLOSE()), settings_rows())),
}

COLS = ['Scierie, rien à améliorer', 'Maison à améliorer', 'Briqueterie abîmée', 'Réglages']
ROWS = [
    ('Aujourd’hui', ['Main', 'Auj-maison', 'Auj-abimee', 'Auj-reglages'],
     'La fiche d’un bâtiment, quand on le touche dans la cité. « Retour » est un gros bouton sous « Déplacer ». '
     'Ailleurs on sort autrement : une croix en haut à droite du panneau (Réglages), un disque en haut à gauche de '
     'l’écran (Placer, Améliorer).'),
    ('A · En haut à gauche de l’écran', ['A-scierie', 'A-maison', 'A-abimee', 'A-reglages'],
     'La flèche est là où elle est déjà pour Placer et Améliorer. « Déplacer » prend la place de « Retour ».\n\n'
     'Limite : c’est le coin le plus loin du pouce. Et sur Réglages, le cadran occupe la place : la croix reste.'),
    ('B · Dans le coin du panneau', ['B-scierie', 'B-maison', 'B-abimee', 'B-reglages'],
     'La flèche est dans le coin gauche du panneau, sur tous les panneaux : une seule règle. « Déplacer » devient '
     'un anneau en face. En bas, il ne reste que le bouton doré, quand il y en a un.\n\n'
     'Limite : « Déplacer » n’a plus son mot.'),
    ('C · Sur la ligne du bouton', ['C-scierie', 'C-maison', 'C-abimee', 'C-reglages'],
     'La flèche est un anneau à gauche du bouton du bas. Tout se fait au pouce, sur une ligne.\n\n'
     'Limite : les panneaux sans bouton en bas (Réglages) gardent leur croix. Et « Bloquer mes applis » est trop '
     'long pour tenir à trois sur la ligne.'),
]

GAP_X, PITCH_Y = 80, 844 + 420


def main(out):
    project = os.path.join(out, 'project')
    os.makedirs(project, exist_ok=True)
    boards, order, notes = {}, [], {}
    row_w = 4 * W + 3 * GAP_X
    for r, (name, keys, note) in enumerate(ROWS):
        y = r * PITCH_Y
        notes[f'titre{r}'] = {'x': 0, 'y': y - 300, 'text': name, 'kind': 'title1', 'maxW': row_w}
        notes[f'note{r}'] = {'x': row_w + GAP_X, 'y': y, 'w': 400, 'text': note, 'size': 'l', 'fill': 'gray' if r == 0 else 'orange'}
        for c, key in enumerate(keys):
            title, view, body = SCREENS[key]
            path = f'{key}.dc.html'
            with open(os.path.join(project, path), 'w', encoding='utf-8', newline='\n') as f:
                f.write(page(title, view, body))
            same = c == 3 and key.startswith(('A-', 'C-'))  # A et C ne changent rien aux panneaux sans bouton en bas
            boards[path] = {'x': c * (W + GAP_X), 'y': y, 'w': W, 'h': H, 'title': 'Réglages : la croix reste' if same else COLS[c], 'radius': 28}
            order.append(path)
    index = {
        'v': 3, 'createdOnFiles': {'v': 1, 'at': '2026-12-14T12:00:00Z'},
        'title': 'Retour dans les panneaux : 3 propositions', 'launch': {'view': 'canvas'}, 'pages': [],
        'boards': boards, 'order': order, 'notes': notes, 'designSystems': [],
    }
    with open(os.path.join(project, 'canvas.json'), 'w', encoding='utf-8', newline='\n') as f:
        json.dump(index, f, ensure_ascii=False, indent=1)
    print(len(order), 'écrans dans', project)


if __name__ == '__main__':
    main(sys.argv[1])
