# Itération 5 : la synthèse autour de A (gen4.py), avec les trois matières et la Menace.
# Steven, 8 décembre : il adore Bâtir de jour de A et son bouton Bâtir ; il aime les ressources groupées sur une
# ligne avec le fil du bourg dessous et les réglages à droite, et aussi les ressources en colonne à droite ; D pas mal.
# Bois, briques et marbre restent, la Menace en plus : quatre chiffres, c'est bon.
# 1 Ligne et cadran : la Menace dans le petit cadran, les trois matières sur la ligne, réglages à droite.
# 2 Ligne simple : la Menace sur la ligne avec les matières (la ligne de D), réglages à droite.
# 3 Colonne : cadran à gauche, palier au milieu, matières en colonne à droite ; réglages en bas à droite.
import json, os
from maquette import ic, bg, veil
from gen4 import OUT, write, made, cadran, hair_palier, palier_capsule, reglages, center_ring, m_orb, site_tag, tray_focus

MAT = [('bois', 85), ('briques', 67), ('marbre', 12)]

def line(x, y, menace):
    items = ([f'<span class="r" style="gap: 6px">{ic("menace", 20)}34</span>'] if menace else []) + \
            [f'<span class="r" style="gap: 6px">{ic(n, 18)}{v}</span>' for n, v in MAT]
    label = ('Menace 34, ' if menace else '') + 'bois 85, briques 67, marbre 12. Voir ce que rapporte ta cité'
    return (f'<button class="h r" aria-label="{label}" style="position: absolute; left: {x}px; top: {y}px; gap: 17px; font-size: 18px; line-height: 24px">'
            + ''.join(items) + '</button>')

def column():
    rows = ''.join(f'<span class="r" style="gap: 8px">{v}{ic(n, 18)}</span>' for n, v in MAT)
    return (f'<button class="h" aria-label="Bois 85, briques 67, marbre 12. Voir ce que rapporte ta cité" style="position: absolute; right: 24px; top: 48px; '
            f'display: flex; flex-direction: column; align-items: flex-end; gap: 7px; font-size: 18px; line-height: 22px">{rows}</button>')

def reglages_bas():
    # Même ligne de base que le nom « Bâtir », l'anneau centré sur celui de Bâtir.
    return f'''<div style="position: absolute; right: 30px; bottom: 34px; width: 64px; display: flex; flex-direction: column; align-items: center; gap: 22px">
<button class="ring h" aria-label="Réglages" style="width: 52px; height: 52px">{ic('reglages', 22)}</button>
<span class="cap h dim">Réglages</span>
</div>'''

def top1(t):
    return '\n'.join([cadran(t, 20, 46, 64, 22, False), line(98, 66, False), reglages(right=20, top=56), hair_palier(124)])

def top2(t):
    return '\n'.join([line(24, 58, True), reglages(right=20, top=48), hair_palier(106)])

def top3(t):
    return '\n'.join([cadran(t, 20, 46, 76, 26, True), palier_capsule(t), column()])

ROWS = [
    ('1', 'Ligne et cadran', top1, lambda t: center_ring()),
    ('2', 'Ligne simple', top2, lambda t: center_ring()),
    ('3', 'Colonne', top3, lambda t: center_ring() + '\n' + reglages_bas()),
]

if __name__ == '__main__':
    for k, nom, top, bottom in ROWS:
        for th in ('jour', 'nuit'):
            write(f'R{k}-{th.capitalize()}.dc.html', f'{k}, accueil de {th}', th,
                  '\n'.join([bg(th), veil(th, .68, .55), top(th), bottom(th)]))
        write(f'R{k}-Batir.dc.html', f'{k}, Bâtir de jour', 'jour',
              '\n'.join([bg('jour', -170), veil('jour', .68, 0), top('jour'), m_orb('jour'), site_tag(), tray_focus('jour')]))

    path = os.path.join(OUT, 'canvas.json')
    canvas = json.load(open(path, encoding='utf-8'))
    # L'itération 4 (QA à QE) laisse la place ; la rangée du haut reste comme référence.
    old = [f for f in canvas['boards'] if f.startswith('Q') or f.startswith('R')]
    for f in old:
        del canvas['boards'][f]
    canvas['order'] = [f for f in canvas['order'] if f not in old]
    for n in [n for n in canvas['notes'] if n.startswith('titre-q') or n.startswith('titre-r')]:
        del canvas['notes'][n]
    for i, (k, nom, *_r) in enumerate(ROWS, 1):
        y = 1300 * i
        for j, f in enumerate((f'R{k}-Jour.dc.html', f'R{k}-Nuit.dc.html', f'R{k}-Batir.dc.html')):
            canvas['boards'][f] = {'x': 470 * j, 'y': y, 'w': 390, 'h': 844, 'title': made[f]}
            canvas['order'].append(f)
        canvas['notes'][f'titre-r{k}'] = {'x': 0, 'y': y - 300, 'text': f'{k} · {nom}', 'kind': 'title1', 'maxW': 1330}
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(canvas, f, ensure_ascii=False, indent=2)
    print(sorted(canvas['boards']))
