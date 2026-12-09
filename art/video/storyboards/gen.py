# T6 : les trois storyboards de la vidéo promo (scripts.md), une planche par script, plan par plan.
# A et B sont posés ici à partir des vraies sources (rendus Godot de cités simulées, captures de l'appli en
# anglais sur l'émulateur) ; C reprend les images de l'animatique rendue (../animatic-c-etage-par-etage.mp4).
# Aucun texte d'interface n'est redessiné : les morceaux d'appli sont découpés dans les captures.
# Usage : python art/video/storyboards/gen.py
import pathlib
import subprocess
import textwrap

from PIL import Image, ImageDraw, ImageFont

ICI = pathlib.Path(__file__).parent
VIDEO = ICI.parent
AS = VIDEO / 'animatic' / 'assets'
SC = pathlib.Path('C:/Users/Steven-PC/AppData/Local/Temp/claude/s/814774549718/scratchpad')
R6 = SC / 't6' / 'renders'      # rendus 16:9 (thomas-proche)
RP = SC / 'renders'             # rendus 9:16 de T3 (lea-proche-j030)
EMU = SC / 'emu'
I18N = VIDEO.parent / 'i18n' / 'en'
FONTS = VIDEO.parent / 'store' / 'final' / 'fonts'
W, H = 1920, 1080


def font(size, w=300):
    return ImageFont.truetype(str(FONTS / ('Jost_300Light.ttf' if w == 300 else 'Jost_400Regular.ttf')), size)


def full(path):
    return Image.open(path).convert('RGB').resize((W, H), Image.LANCZOS)


def half(path, top):
    """Une moitié d'écran 960 x 1080 prise dans un rendu ou une capture 1080 x 1920 / 2400."""
    im = Image.open(path).convert('RGB')
    return im.crop((60, top, 1020, top + 1080))


def veil(im, kind):
    """Les voiles de l'appli : crème, nuit, orage ; à gauche, en bas, ou partout."""
    rgb = {'cream': (250, 242, 228), 'night': (10, 13, 32), 'storm': (79, 70, 71)}[kind[0]]
    side = kind[1]
    v = Image.new('L', (W, H), 0)
    d = ImageDraw.Draw(v)
    for i in range(W if side == 'left' else H):
        if side == 'left':
            a = max(0.0, min(1.0, 1.0 - (i - 420) / 520)) * 0.93
            d.line([(i, 0), (i, H)], fill=int(a * 255))
        elif side == 'bottom':
            a = max(0.0, min(1.0, (i - 560) / 300)) * 0.88
            d.line([(0, i), (W, i)], fill=int(a * 255))
        else:  # top band
            a = max(0.0, min(1.0, 1.0 - (i - 120) / 160)) * 0.95
            d.line([(0, i), (W, i)], fill=int(a * 255))
    return Image.composite(Image.new('RGB', (W, H), rgb), im, v)


def text(im, s, xy, size=84, ink='#2E2216', anchor='la', w=300):
    ImageDraw.Draw(im).multiline_text(xy, s, font=font(size, w), fill=ink, anchor=anchor, spacing=size * 0.12,
                                      align='center' if anchor[0] == 'm' else 'left')
    return im


def ui(im, name, x, y, scale=1.0, src=None):
    p = Image.open(src or AS / f'{name}.png').convert('RGBA')
    if scale != 1.0:
        p = p.resize((round(p.width * scale), round(p.height * scale)), Image.LANCZOS)
    im.paste(p, (x, y), p)
    return im


def crop_ui(cap, box):
    from importlib import util
    spec = util.spec_from_file_location('prep', VIDEO / 'prep_assets.py')
    prep = util.module_from_spec(spec)
    spec.loader.exec_module(prep)
    out = SC / 't6' / f'board-{pathlib.Path(cap).stem}.png'
    prep.feather(Image.open(cap).convert('RGB').crop(box), 28).save(out)
    return out


def end_card():
    """La fin commune aux trois scripts : l'image finale de l'animatique."""
    return frame_at(29.5)


def frame_at(t):
    out = SC / 't6' / f'anim-{t:.2f}.png'
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', str(t), '-i', str(VIDEO / 'animatic-c-etage-par-etage.mp4'),
                    '-frames:v', '1', str(out)], check=True)
    return Image.open(out).convert('RGB')


# ---- A « Elle approche » : sous-titres en bas, centrés, sur le voile d'orage puis de nuit ----------------
def board_a():
    sub = lambda im, s, k=('storm', 'bottom'), ink='#F4EDE2': text(veil(im, k), s, (W // 2, 900), 76, ink, 'mm')
    p = []
    p.append(sub(full(R6 / 'phases-j030/jour-1-ombre.png'), 'Something is walking toward your city.'))
    p.append(ui(sub(full(R6 / 'phases-j030/jour-2-approche.png'), 'Every minute on your apps\nbrings it closer.'),
                'ui-threat75', 1640, 60))
    im = sub(full(R6 / 'phases-j030/jour-3-presage.png'), 'Past your limit, it strikes.')
    p.append(ui(ui(im, 'ui-threat100', 1640, 60), 'ui-coming', 1180, 290))
    p.append(full(R6 / 'strikes-j030/nuit-fire-4.4.png'))
    im = sub(full(AS / 'morning.jpg'), 'Nothing is lost for good.', ('cream', 'bottom'), '#2E2216')
    p.append(ui(im, 'ui-card', 560, 60, 0.8))
    im = sub(full(R6 / 'crew-j030/etage-jour-1.png'), 'Start a focus. Your apps wait.', ('cream', 'bottom'), '#2E2216')
    p.append(ui(im, 'ui-focus', 540, 40))
    im = veil(full(R6 / 'sim-j030/jour.png'), ('cream', 'bottom'))
    p.append(text(im, 'Focus builds your city.\nScrolling destroys it.', (W // 2, 880), 72, '#2E2216', 'mm'))
    p.append(end_card())
    return p


# ---- B « Deux journées » : écran partagé, filet doré, horloge en haut, étiquettes en petites capitales -----
def split(left, right, clock, ltxt='', rtxt=''):
    im = Image.new('RGB', (W, H))
    im.paste(left, (0, 0))
    im.paste(right, (960, 0))
    im = veil(im, ('cream', 'top'))
    d = ImageDraw.Draw(im)
    d.line([(960, 120), (960, H)], fill='#d6b36a', width=3)
    text(im, clock, (W // 2, 70), 52, '#2E2216', 'mm', 400)
    for x, s, lab in ((480, ltxt, 'P H O N E   D O W N'), (1440, rtxt, 'S C R O L L I N G')):
        text(im, lab, (x, 160), 26, '#5E4E3B', 'mm', 400)
        if s:
            d.rounded_rectangle((x - 400, 880, x + 400, 1010), 40, fill=(250, 242, 228))
            text(im, s, (x, 945), 54, '#2E2216', 'mm')
    return im


def board_b():
    day = half(RP / 'hero-l030/jour.png', 700)
    p = []
    p.append(split(day, day, 'Same city. Two days.'))
    p.append(ui(split(half(RP / 'crew-l030/etage-jour-0.png', 640), half(RP / 'phases-l030-band/jour-1-ombre.png', 700),
                      '9:00 AM', 'Focus builds.', 'Threat 75'), 'ui-threat75', 1700, 230, 0.8))
    p.append(split(half(RP / 'hero-l030/nuit.png', 700), half(RP / 'phases-l030-band/nuit-3-presage.png', 700),
                   '6:00 PM', 'A new floor.', 'A calamity is coming.'))
    p.append(split(half(RP / 'hero-l030/nuit.png', 700), half(RP / 'fire-l030-band/nuit-fire-4.4.png', 700),
                   '10:00 PM', '', 'Past your limit, it strikes.'))
    recap = crop_ui(I18N / '15-recap.png', (30, 270, 1050, 940))
    im = split(half(RP / 'hero-l030/jour.png', 700), half(EMU / 'morn-6.png', 1250), '7:30 AM', 'Time pays.', 'Repair with focus.')
    p.append(ui(im, None, 20, 260, 0.9, recap))
    im = veil(full(R6 / 'sim-j030/jour.png'), ('cream', 'top'))
    p.append(text(im, 'Time pays. Focus builds. Scrolling destroys.', (W // 2, 90), 60, '#2E2216', 'mm'))
    im = veil(full(R6 / 'sim-j365/jour.png'), ('cream', 'top'))
    p.append(text(im, 'From village to empire.', (W // 2, 90), 60, '#2E2216', 'mm'))
    p.append(end_card())
    return p


# ---- C « Étage par étage » : l'animatique elle-même --------------------------------------------------
def board_c():
    return [frame_at(t) for t in (1.6, 6.6, 9.0, 13.9, 16.9, 18.9, 23.6, 28.5)]


SHOTS = {
    'a': ('A · Elle approche', 'Suspense : la Menace est l\'horloge. Une seule poussée vers la cité, coupes franches sur la frappe. Voile d\'orage, sous-titres en bas. Musique : nappe grave qui se resserre, silence sur la frappe, cordes chaudes au matin.', [
        ('0,0-3,0 s', 'Something is walking toward your city.', 'Rendu --kphases (ombre), poussée lente, la masse monte à l\'horizon.'),
        ('3,0-6,5 s', 'Every minute on your apps brings it closer.', 'Approche ; la vraie pastille de Menace passe à 75.'),
        ('6,5-10,0 s', 'Past your limit, it strikes.', 'Présage ; Menace 100 et « A calamity is coming » (captures).'),
        ('10,0-13,5 s', '(aucun texte)', 'Pluie de feu de nuit, coupes sur les impacts, éclair blanc.'),
        ('13,5-17,5 s', 'Nothing is lost for good.', 'Le matin : la vraie carte « Rain of fire », REBUILD pressé.'),
        ('17,5-22,5 s', 'Start a focus. Your apps wait.', 'Bâtisseurs au sommet + pilule « Focus in progress ».'),
        ('22,5-25,5 s', 'Focus builds your city. Scrolling destroys it.', 'Cité au clair, ciel dégagé, recul lent.'),
        ('25,5-30,0 s', 'Tagline B · Coming soon to Google Play · calamityapp.com', 'Fin commune (bannière du store en mouvement).'),
    ]),
    'b': ('B · Deux journées', 'Avant / après en parallèle : la même cité, deux journées côte à côte, puis l\'écran se referme sur une seule. Filet doré, horloge en haut, petites capitales. Musique : groove dulcimer à 86 BPM, coupes sur la mesure ; la moitié droite perd sa musique à la frappe.', [
        ('0,0-3,0 s', 'Same city. Two days. / PHONE DOWN · SCROLLING', 'Deux fois la même cité au matin (rendu 9:16 coupé en deux).'),
        ('3,0-8,0 s', 'Focus builds. / Threat 75', 'Gauche : bâtisseurs. Droite : la vraie Menace monte, ombre à l\'horizon.'),
        ('8,0-11,0 s', 'A new floor. / A calamity is coming.', 'Gauche : le soir, torches. Droite : la masse sur la cité.'),
        ('11,0-14,0 s', 'Past your limit, it strikes.', 'Droite : pluie de feu. Gauche reste calme (le contraste fait le récit).'),
        ('14,0-18,0 s', 'Time pays. / Repair with focus.', 'Lendemain : vrai récap « Your city » à gauche, vraie carte du matin à droite.'),
        ('18,0-22,0 s', 'Time pays. Focus builds. Scrolling destroys.', 'Le filet glisse, une seule cité plein cadre ; les trois règles une à une.'),
        ('22,0-25,5 s', 'From village to empire.', 'Montée rapide j030, j090, j365.'),
        ('25,5-30,0 s', 'Tagline B · Coming soon to Google Play · calamityapp.com', 'Fin commune.'),
    ]),
    'c': ('C · Étage par étage (choisi, animatique)', 'Le résultat d\'abord, puis la montée : un compteur d\'étages qui roule, coupes raccord sur la tour, le retournement au milieu. Voile crème à gauche comme la bannière du store. Musique : montée chaude, coupée net quand la Menace arrive, reprise à la réparation.', [
        ('0,0-3,2 s', 'This tower grows while your phone is down.', 'Rendu j365 (45 étages), la caméra monte puis plonge au sommet.'),
        ('3,2-8,0 s', 'Start a focus. Your apps wait.', 'Bâtisseurs au sommet ; vraie feuille START FOCUS puis pilule du focus.'),
        ('8,0-14,5 s', '0 · 4 · 14 · 29 · 45 floors', 'Même cité, jours 1 à 365, coupes franches, compteur qui roule.'),
        ('12,6-14,5 s', 'From village to empire.', 'Fin de la montée : 45 étages, Empire (rayon 11).'),
        ('14,5-17,6 s', 'Scroll past your limit', 'La masse avance (voile d\'orage) ; Menace 75 puis 100, « A calamity is coming ».'),
        ('17,6-21,0 s', 'and a calamity comes your way.', 'Pluie de feu de nuit, impacts, éclair ; musique coupée.'),
        ('21,0-25,0 s', 'Repair with focus. Go again.', 'Vrai rejeu du matin (la tour perd un étage) puis carte et REBUILD.'),
        ('25,0-30,0 s', 'The city builder you play by putting your phone down. · Coming soon to Google Play · calamityapp.com', 'Icône, nom, slogan B sur la scène de la bannière.'),
    ]),
}


def board(key, panels):
    title, idea, shots = SHOTS[key]
    pw, ph, tw, gap, cols = 640, 360, 200, 26, 4
    rows = (len(panels) + cols - 1) // cols
    bw = cols * pw + (cols + 1) * gap
    head = 190
    bh = head + rows * (ph + tw + gap) + gap
    b = Image.new('RGB', (bw, bh), (250, 246, 238))
    d = ImageDraw.Draw(b)
    d.text((gap, 30), f'Calamity · promo 30 s · {title}', font=font(46, 400), fill='#2E2216')
    d.multiline_text((gap, 96), textwrap.fill(idea, 150), font=font(22), fill='#5E4E3B', spacing=6)
    for k, (im, (t, words, img)) in enumerate(zip(panels, shots)):
        x = gap + (k % cols) * (pw + gap)
        y = head + (k // cols) * (ph + tw + gap)
        b.paste(im.resize((pw, ph), Image.LANCZOS), (x, y))
        d.text((x, y + ph + 12), f'{k + 1:02d}   {t}', font=font(24, 400), fill='#8A5A22')
        d.multiline_text((x, y + ph + 48), textwrap.fill(words, 52), font=font(22, 400), fill='#2E2216', spacing=4)
        d.multiline_text((x, y + ph + 48 + 30 * min(3, len(textwrap.wrap(words, 52)))), textwrap.fill(img, 62),
                         font=font(19), fill='#6f5f4c', spacing=3)
    out = ICI / f'storyboard-{key}.jpg'
    b.save(out, quality=88)
    print(out.name, b.size)


if __name__ == '__main__':
    board('a', board_a())
    board('b', board_b())
    board('c', board_c())
