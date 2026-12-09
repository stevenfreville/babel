# Posts réseaux (T7, ligne B « Pose ton téléphone ») : 4 carrousels et 2 posts image en 1080 x 1350.
# Style de la direction A du store (art/store/propositions/a) : la cité en plein cadre, Jost Light centré sur le
# voile crème (ou bleu nuit), plus le tampon de journal de la ligne B en bas à gauche.
# Écrit un gabarit HTML par planche dans art/social/<post>/, le rend en PNG avec Chrome sans fenêtre, vérifie
# la taille et le format, puis met une planche de vignettes à 25 % par post dans art/social/verif/.
# Les captures anglaises de l'appli (art/i18n/en/social/, 1080 x 2400) passent sans retouche, seulement recadrées
# sous le texte. Les planches qui attendent les photos de Steven portent un cadre « À FINIR » bien visible :
# elles ne se publient pas telles quelles.
# Usage : python art/social/gen.py
import html as h
import pathlib
import re
import subprocess

from PIL import Image

ICI = pathlib.Path(__file__).parent
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
W, H = 1080, 1350
IMG = '../../store/propositions/img/'     # rendus Godot de la cité de démonstration (1080 x 1920), sans interface
FONTS = ''.join(
    f'@font-face{{font-family:Jost;font-weight:{w};src:url(../../store/propositions/fonts/Jost_{f}.ttf) format("truetype")}}'
    for w, f in [(300, '300Light'), (400, '400Regular'), (500, '500Medium')])

# Couleurs mesurées (captures du store, app/src/ui/theme.ts).
CSS = FONTS + '''
*{box-sizing:border-box}
html,body{margin:0;width:1080px;height:1350px;overflow:hidden}
body{font-family:Jost,sans-serif;-webkit-font-smoothing:antialiased;position:relative;background:#e9dcc6}
.scene{position:absolute}
.voile{position:absolute;left:0;right:0;top:0}
.jour .voile{background:linear-gradient(to bottom,rgba(250,242,228,.95) 0,rgba(250,242,228,.88) calc(var(--v) * .5),
  rgba(250,242,228,.45) calc(var(--v) * .78),rgba(250,242,228,0) var(--v))}
.nuit .voile{background:linear-gradient(to bottom,rgba(10,13,32,.94) 0,rgba(10,13,32,.86) calc(var(--v) * .5),
  rgba(10,13,32,.42) calc(var(--v) * .78),rgba(10,13,32,0) var(--v))}
.bas{position:absolute;left:0;right:0;bottom:0;height:300px;
  background:linear-gradient(to top,rgba(26,18,10,.42) 0,rgba(26,18,10,.18) 120px,rgba(26,18,10,0) 300px)}
.txt{position:absolute;left:70px;right:70px;top:92px;text-align:center}
.kick{font-weight:400;font-size:25px;letter-spacing:.42em;margin:0 0 30px;padding-left:.42em}
.jour .kick{color:#5E4E3B}.nuit .kick{color:#C9BFAE}
h1{margin:0;font-weight:300;font-size:84px;line-height:1.08;letter-spacing:-.005em}
.jour h1{color:#2E2216}.nuit h1{color:#F4EDE2}
p{margin:30px auto 0;max-width:860px;font-weight:300;font-size:42px;line-height:1.3}
.jour p{color:#3B2D1E}.nuit p{color:#E6DDCF}
.tampon{position:absolute;left:58px;bottom:54px;font-weight:400;font-size:29px;letter-spacing:.02em;color:#F4EDE2;
  text-shadow:0 1px 10px rgba(0,0,0,.5);padding-bottom:9px;border-bottom:2px solid #EAB97A}
.ph{position:absolute;left:0;right:0;bottom:0;border:6px dashed #B8471B;
  background:repeating-linear-gradient(135deg,rgba(250,242,228,.92) 0 26px,rgba(236,222,200,.92) 26px 52px);
  display:flex;flex-direction:column;justify-content:center;align-items:center;text-align:center;padding:40px 70px 150px}
.ph b{font-weight:500;font-size:40px;letter-spacing:.12em;color:#B8471B;margin-bottom:24px}
.ph span{font-weight:400;font-size:31px;line-height:1.35;color:#2E2216;max-width:860px}
.ph code{margin-top:22px;font:24px/1.3 Consolas,monospace;color:#5E4E3B}
.plat{background:#FAF2E4}
.shot{position:absolute;left:0;width:1080px;height:2400px}
.fondu{position:absolute;left:0;right:0;top:0}
.bandes{position:absolute;left:0;right:0;display:flex;justify-content:space-between}
.bandes div{width:352px;text-align:center}
.bandes span{display:block;font-weight:400;font-size:27px;letter-spacing:.24em;padding-left:.24em;color:#5E4E3B;margin-bottom:22px}
.bandes i{display:block;width:352px;height:768px;background-repeat:no-repeat}
.n{color:#B8471B;background:rgba(184,71,27,.12);padding:0 .12em;border-radius:6px;font-weight:400}
'''


def planche(post, i, s):
    """Une planche : rendu recadré (sans mise à l'échelle), voile, textes, tampon, cadre « À FINIR » s'il le faut."""
    mode = s.get('mode', 'jour')
    parts = [f'<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><style>{CSS}</style></head>'
             f'<body class="{mode}{" plat" if s.get("shot") or s.get("bandes") else ""}">']
    if s.get('img'):
        # Recadrage : les rendus verticaux font 1080 x 1920 (pas de mise à l'échelle) ; wide-day.jpg fait
        # 2048 x 1000 et s'agrandit de 1,35 pour couvrir 1350 de haut (un peu de douceur, cachée par le flou du jeu).
        k = s.get('k', 1)
        w0, h0 = (2048, 1000) if s['img'] == 'wide-day.jpg' else (1080, 1920)
        parts.append(f'<img class="scene" style="left:-{s.get("x", 0)}px;top:-{s.get("y", 0)}px;'
                     f'width:{w0 * k:.0f}px;height:{h0 * k:.0f}px" src="{IMG}{s["img"]}">')
    if s.get('shot'):
        # Capture d'écran réelle : sa ligne sy arrive en haut de la fenêtre (top), le crème plein au-dessus
        # puis un fondu de 40 px, pour que la barre d'état reste cachée et que le texte reste sur du crème.
        src, sy, top = s['shot']
        parts.append(f'<img class="shot" style="top:{top - sy}px" src="{src}">')
        parts.append(f'<div class="fondu" style="height:{top + 40}px;background:linear-gradient(to bottom,'
                     f'#FAF2E4 0,#FAF2E4 {top}px,rgba(250,242,228,0) {top + 40}px)"></div>')
    if s.get('bandes'):
        # Les bandes du rendu --kphases (5 bandes de 432 px séparées de 12 px) : on en garde trois, recadrées à 352.
        src, top, garde = s['bandes']
        cols = ''.join(f'<div><span>{h.escape(nom)}</span><i style="background-image:url({src});'
                       f'background-position:-{444 * k + 70}px 0"></i></div>' for k, nom in garde)
        parts.append(f'<div class="bandes" style="top:{top}px">{cols}</div>')
    if s.get('photo'):
        # Pour finir une planche « À FINIR » : remplacer sa clé 'ph' par 'photo' (chemin relatif au dossier du post,
        # par exemple '../../i18n/en/presage.png' ou '../photos/p1-face-down.jpg'), et 'pos' pour le cadrage.
        top = s.get('phtop', 520)
        parts.append(f'<img style="position:absolute;left:0;top:{top}px;width:{W}px;height:{H - top}px;'
                     f'object-fit:cover;object-position:{s.get("pos", "50% 0%")}" src="{s["photo"]}">')
    if s.get('ph'):
        quand, quoi, fichier = s['ph']
        parts.append(f'<div class="ph" style="top:{s.get("phtop", 520)}px"><b>{h.escape(quand)}</b>'
                     f'<span>{h.escape(quoi)}</span><code>{h.escape(fichier)}</code></div>')
    if not s.get('shot'):
        parts.append(f'<div class="voile" style="--v:{s.get("v", 760)}px;height:{s.get("v", 760)}px"></div>')
    tampon = s.get('tampon', post['tampon'])
    if tampon:
        parts.append('<div class="bas"></div>')
    txt = '<div class="txt">'
    if s.get('kick'):
        txt += f'<div class="kick">{s["kick"]}</div>'
    txt += f'<h1>{trous(s["t"])}</h1>'
    if s.get('p'):
        txt += f'<p>{trous(s["p"])}</p>'
    parts.append(txt + '</div>')
    parts.append((f'<div class="tampon">{tampon}</div>' if tampon else '') + '</body></html>')
    d = ICI / post['id']
    d.mkdir(exist_ok=True)
    f = d / f'{i:02d}.html'
    f.write_text(''.join(parts), encoding='utf-8')
    return f


def trous(texte):
    """Les valeurs à remplir (entre crochets) ressortent en braise : elles viennent du carnet du soir."""
    return re.sub(r'\[([^\]]+)\]', r'<span class="n">[\1]</span>', texte)


def rendre(html, sortie):
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
                    '--allow-file-access-from-files', '--virtual-time-budget=4000',
                    f'--window-size={W},{H}', f'--screenshot={sortie}', html.resolve().as_uri()],
                   check=True, capture_output=True)
    im = Image.open(sortie)
    if im.size != (W, H):
        raise SystemExit(f'{sortie} : {im.size} au lieu de {(W, H)}')
    im.convert('RGB').save(sortie)


SEMAINE = 'À FINIR APRÈS LA SEMAINE'
FIN = 'CALAMITY'

POSTS = [
    # Post image 1 : l'annonce de la saison.
    {'id': 'i1-week-1', 'tampon': 'Calamity · Week 1', 'slides': [
        {'img': 'focus-day.jpg', 'y': 0, 'v': 700,
         't': 'A week with<br>my own game.',
         'p': 'My real phone. A real daily limit.<br>The good evenings and the bad ones.'},
    ]},
    # Post image 2 : l'invitation, seulement une fois l'appli sur Google Play.
    {'id': 'i2-your-turn', 'tampon': 'Calamity · on Android', 'slides': [
        {'img': 'city-day.jpg', 'y': 0, 'v': 640,
         't': 'Your turn.',
         'p': 'If you try a week, tell me<br>your daily limit in the comments.'},
    ]},
    # Carrousel 1 : les règles avant la semaine (rendus seulement : fini).
    {'id': 'c1-rules', 'tampon': 'Calamity · the rules', 'slides': [
        {'img': 'city-day.jpg', 'y': 0, 'v': 640, 'kick': 'WEEK 1',
         't': 'Before my week:<br>the rules I signed up for.'},
        {'img': 'city-day.jpg', 'y': 330, 'v': 620,
         't': 'Time pays.', 'p': 'My city earns, even with the app closed.'},
        {'img': 'focus-day.jpg', 'y': 0, 'v': 720,
         't': 'Focus builds.', 'p': 'I start a focus: 25 min, 1 hr or 2 hr.<br>My chosen apps are blocked,<br>and the build moves forward.'},
        {'img': 'calamity-night.jpg', 'y': 0, 'mode': 'nuit', 'v': 620,
         't': 'Scrolling destroys.', 'p': 'Past my daily limit,<br>a calamity comes my way.'},
        {'img': 'calamity-night.jpg', 'y': 470, 'mode': 'nuit', 'v': 760,
         't': 'Nothing is lost for good.', 'p': 'Repairs cost focus. The first four buildings<br>never fall. At midnight, the Threat<br>starts again from zero.'},
        {'img': 'wide-day.jpg', 'k': 1.35, 'x': 1685, 'v': 660, 'kick': FIN, 'tampon': 'Calamity · on Android',
         't': 'No moving<br>the goalposts.', 'p': 'If I change my limit or my apps,<br>it only counts from tomorrow.'},
    ]},
    # Carrousel 2 : ce qui arrive après la limite (rendus et captures anglaises de la cité de démonstration).
    {'id': 'c2-past-my-limit', 'tampon': 'Calamity · how it works', 'slides': [
        {'img': 'calamity-night.jpg', 'y': 0, 'mode': 'nuit', 'v': 620, 'kick': 'HOW IT WORKS',
         't': 'What happens when<br>I go past my limit.'},
        {'shot': ('../../i18n/en/social/threat-75.png', 56, 410), 'tampon': None,
         't': 'Threat 75.', 'p': 'One silent note:<br>something stirs on the horizon.'},
        {'bandes': ('../../i18n/en/social/phases.png', 560, [(1, 'THREAT 50'), (2, 'THREAT 75'), (3, 'THREAT 100')]), 'tampon': None,
         't': 'I can see it coming.', 'p': 'Halfway to my limit, a shadow on the horizon.<br>At 75, it crosses the desert.<br>At 100, it reaches the first houses.'},
        {'shot': ('../../i18n/en/social/omen.png', 1280, 300), 'tampon': None,
         't': 'At my limit.', 'p': 'Ten more minutes and it strikes.'},
        {'img': 'calamity-night.jpg', 'y': 300, 'mode': 'nuit', 'v': 720,
         't': 'If I keep going, it strikes.', 'p': 'Then every 30 minutes on my apps, harder.<br>At the third strike, lightning takes<br>the top floor of my tower.'},
        {'shot': ('../../i18n/en/social/morning-card.png', 1275, 300), 'tampon': None,
         't': 'The next morning.', 'p': 'Repairs cost focus, nothing else.'},
        {'img': 'city-day.jpg', 'y': 0, 'v': 620, 'kick': FIN, 'tampon': 'Calamity · on Android',
         't': 'Midnight resets the Threat.', 'p': 'Every day starts from zero.'},
    ]},
    # Carrousel 3 : le bilan de la semaine (photos et chiffres de Steven, après la semaine de tournage).
    {'id': 'c3-week-in-numbers', 'tampon': 'Week 1 · Day 7', 'slides': [
        {'ph': (SEMAINE, 'Photo de Steven : son téléphone posé face contre la table, lumière du jour (plan P1 du guide).',
                'art/social/photos/p1-face-down.jpg'), 'phtop': 0, 'v': 620, 'kick': 'WEEK 1',
         't': 'My first week<br>with my own game,<br>in numbers.'},
        {'ph': (SEMAINE, "Capture de son téléphone : l'accueil un soir sous la limite, le cadran de la Menace lisible.",
                'art/social/photos/menace-soir.png'), 'phtop': 470, 'v': 600,
         't': 'Evenings under my limit:<br>[N] of 7.'},
        {'ph': (SEMAINE, "Capture de son téléphone : sa vraie carte du matin. Si aucune calamité n'a frappé, cette planche devient « Calamities: 0 » avec la bulle « While you were away ».",
                'art/social/photos/carte-du-matin.png'), 'phtop': 520, 'v': 640,
         't': 'Calamities that struck: [N].', 'p': 'Strikes in all: [N].'},
        {'ph': (SEMAINE, 'Capture de son téléphone : la notification du présage avec son bouton « Block 1 hr » (dans le volet des notifications).',
                'art/social/photos/notif-presage.png'), 'phtop': 470, 'v': 600,
         't': 'Times I pressed<br>Block 1 hr: [N].'},
        {'ph': (SEMAINE, 'Capture de son téléphone : sa tour en fin de semaine, cadrée serré.',
                'art/social/photos/tour-jour-7.png'), 'phtop': 600, 'v': 720,
         't': 'Focus: [N hr N min].', 'p': 'Floors built: [N]. Floors lost: [N].'},
        {'ph': (SEMAINE, 'Photo de Steven, au choix dans la semaine (P2 à P5 du guide), sans visage ni écran privé.',
                'art/social/photos/p-au-choix.jpg'), 'phtop': 560, 'v': 680,
         't': 'What surprised me.', 'p': '[One honest sentence from the log.]'},
        {'img': 'focus-day.jpg', 'y': 100, 'v': 700, 'kick': FIN, 'tampon': 'Calamity · on Android',
         't': 'The city builder<br>you play by putting<br>your phone down.'},
    ]},
    # Carrousel 4 : ce qui reste sur le téléphone (rendus seulement : fini).
    {'id': 'c4-what-stays', 'tampon': 'Calamity · privacy', 'slides': [
        {'img': 'city-day.jpg', 'y': 0, 'v': 660,
         't': 'What my game keeps<br>on my phone, and<br>what leaves it.'},
        {'img': 'focus-day.jpg', 'y': 100, 'v': 600,
         't': 'No account. No ads.', 'p': 'Nothing to sign up for.'},
        {'img': 'city-day.jpg', 'y': 330, 'v': 680,
         't': 'My screen time stays<br>on my phone.', 'p': 'Calamity reads time per app from Android,<br>on the phone, and never sends it.'},
        {'img': 'wide-day.jpg', 'k': 1.35, 'x': 200, 'v': 840,
         't': 'What does leave.', 'p': 'Anonymous game stats, my phone model<br>and crash reports, under a random ID.<br>Never the names of my apps.<br>Settings › Privacy turns them off.'},
        {'img': 'wide-day.jpg', 'k': 1.35, 'x': 1440, 'v': 680,
         't': 'No accessibility<br>permission.', 'p': 'It asks for Usage access and Display over<br>other apps. Android lets me turn both off.'},
        {'img': 'calamity-night.jpg', 'y': 0, 'mode': 'nuit', 'v': 620, 'kick': FIN, 'tampon': 'Calamity · on Android',
         't': 'The city builder<br>you play by putting<br>your phone down.'},
    ]},
]


def main():
    verif = ICI / 'verif'
    verif.mkdir(exist_ok=True)
    for post in POSTS:
        pngs = []
        for i, s in enumerate(post['slides'], 1):
            f = planche(post, i, s)
            out = f.with_suffix('.png')
            rendre(f, out)
            im = Image.open(out)
            assert im.size == (W, H) and im.mode == 'RGB', (out, im.size, im.mode)
            pngs.append(out)
        # Vignettes à 25 %, côte à côte : la lisibilité dans un fil.
        tw, th = W // 4, H // 4
        sheet = Image.new('RGB', (len(pngs) * (tw + 12) + 12, th + 24), (243, 239, 232))
        for k, p in enumerate(pngs):
            sheet.paste(Image.open(p).resize((tw, th), Image.LANCZOS), (12 + k * (tw + 12), 12))
        sheet.save(verif / f'{post["id"]}.png')
        print(post['id'], len(pngs), 'planches')


if __name__ == '__main__':
    main()
