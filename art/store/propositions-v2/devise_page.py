# La page de l'écran d'ouverture : des maquettes de téléphone aux tailles et couleurs de l'appli
# (app/src/ui/IntroView.tsx, theme.ts), puis les mots de l'appli avant et après « focus » -> « blocage ».
# Les textes « après » sont lus dans app/src/i18n/fr.ts, les « avant » dans le dernier commit.
# Usage : python art/store/propositions-v2/devise_page.py   -> compare-devise/index.html + img/, verif/devise*.png
import html
import pathlib
import re
import subprocess

from PIL import Image

ICI = pathlib.Path(__file__).parent
RACINE = ICI.parents[2]
OUT = ICI / 'compare-devise'
IMG = OUT / 'img'
IMG.mkdir(parents=True, exist_ok=True)
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
e = html.escape


def textes(source):
    """Les textes simples d'un fichier de langue : 'clé': 'texte' (les fonctions ne sont pas lues)."""
    d = {}
    for cle, _, txt in re.findall(r"^\s*'([\w.]+)':\s*(['\"])(.*)\2,\s*$", source, flags=re.M):
        d[cle] = txt.replace('\\n', '\n').replace("\\'", "'")
    return d


APRES = textes((RACINE / 'app/src/i18n/fr.ts').read_text(encoding='utf-8'))
AVANT = textes(subprocess.run(['git', 'show', 'HEAD:app/src/i18n/fr.ts'], cwd=RACINE, capture_output=True, check=True)
               .stdout.decode('utf-8'))
EN = textes((RACINE / 'app/src/i18n/en.ts').read_text(encoding='utf-8'))


def fond(src, nom):
    im = Image.open(RACINE / 'site/public/img' / src).convert('RGB')
    im = im.resize((720, round(im.height * 720 / im.width)), Image.LANCZOS)
    im.save(IMG / nom, quality=84, optimize=True, progressive=True)


fond('floor-03-828.webp', 'jour.jpg')
fond('night-828.webp', 'nuit.jpg')

# Le premier écran de l'appli (PromiseView, vu une seule fois à l'installation). À gauche les deux phrases entières
# de Steven, puis les trois versions plus courtes qu'il a demandées le 14 décembre : il a choisi la 1, lue dans fr.ts.
# (étiquette, marques, ligne 1, ligne 2, légende, en anglais)
ECRANS = [
    ('Avant', [], 'Bloque tes applis\npour bâtir ta cité.', 'Le scroll provoque\nla calamité.',
     'Tes deux phrases entières : 12 mots, 4 lignes.',
     'Block your apps to build your city. Scrolling summons the calamity.'),
    ('1', ['Choisie', 'Dans l’appli'], APRES['intro.rule1'], APRES['intro.rule2'],
     'Tes mots, sans « ta cité » : elle est à l’écran, juste derrière. 2 lignes au lieu de 4, et on comprend toujours tout de suite.',
     EN['intro.rule1'] + ' ' + EN['intro.rule2']),
    ('2', [], 'Bloque pour bâtir.', 'Le scroll provoque la calamité.',
     'La plus courte avec ta deuxième phrase. Trois mots qui claquent, mais on ne sait plus ce qu’on bloque avant l’écran suivant.',
     'Block to build. Scrolling summons the calamity.'),
    ('3', [], 'Tu bloques, tu bâtis.', 'Tu scrolles, calamité.',
     'La règle du jeu dite par un pote, 7 mots. Plus familière, et elle perd « provoque ».',
     'You block, you build. You scroll, calamity.'),
]

phones = ''
assert APRES['intro.rule1'] == 'Bloque tes applis pour bâtir.'
for nom, marques, l1, l2, legende, en in ECRANS:
    lu = e((l1 + ' ' + l2).replace('\n', ' '))
    tags = ''.join(f'<span class="marque">{e(m)}</span>' for m in marques)
    phones += f'''<figure class="version">
<div class="tete"><span class="num{' rond' if nom.isdigit() else ''}">{e(nom)}</span>{tags}</div>
<div class="phone" data-heure="jour" role="img" aria-label="Premier écran de l’appli : Calamity. {lu} Bouton {e(APRES['intro.start'])}."><div class="ecran">
<img src="img/jour.jpg" alt="" loading="lazy">
<div class="voile"></div>
<div class="haut"><div class="nom">Calamity</div><div class="regles"><div class="regle">{e(l1)}</div><div class="regle">{e(l2)}</div></div></div>
<div class="bouton">{e(APRES['intro.start'])}</div></div></div>
<figcaption><p>{e(legende)}</p><p class="en">En anglais : {e(en)}</p></figcaption></figure>'''


def mot(cle):
    return AVANT[cle], APRES[cle]


JUSQUA = ' · jusqu’à 21 h'   # focus.until est une fonction : l'heure d'exemple est posée ici
LIGNES = [
    ('Pendant', AVANT['focus.live'] + JUSQUA, APRES['focus.live'] + JUSQUA),
    ('Le choix de la durée', *mot('focus.length')),
    ('À la fin', *mot('home.focusDone')),
    ('La notification', *mot('done.focus')),
    ('Comment ça marche', *mot('how.focus')),
    ('Le conseil du chantier', *mot('place.tip')),
    ('La file pleine', *mot('queue.full')),
    ('Le chantier en attente', *mot('home.buildWaits')),
    ('Mes applis', *mot('apps.sub')),
    ('Réglages', *mot('settings.howSub')),
]
for _, a, b in LIGNES:
    assert a != b and 'focus' in a.lower() and 'focus' not in b.lower(), (a, b)
lignes = ''.join(f'<div class="ligne"><div class="ou">{e(o)}</div><div class="av">{e(a)}</div><div class="ap">{e(b)}</div></div>'
                 for o, a, b in LIGNES)


def pilule(label, sub):
    return (f'<div class="pilule"><span class="lab">{e(label)}</span><span class="sub">{e(sub)}</span></div>')


boutons = (f'<div><p class="petit">Avant</p>{pilule(AVANT["action.startFocus"], AVANT["action.blocksApps"])}</div>'
           f'<div><p class="petit">Après</p>{pilule(APRES["action.startFocus"], APRES["action.siteMoves"])}</div>')

CSS = '''
:root{color-scheme:light dark;--bg:light-dark(#FAF2E4,#0E1229);--ink:light-dark(#2E2216,#F4EDE2);--dim:light-dark(#6B5A45,#B9AE9C);
--or:light-dark(#A8681E,#F2C46B);--line:light-dark(#E2D3B8,#2A3156);--plein:light-dark(#A8691E,#EAB97A);--surplein:light-dark(#FFF7EA,#2A1D10)}
:root[data-theme=light]{color-scheme:light}:root[data-theme=dark]{color-scheme:dark}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.55 Jost,system-ui,sans-serif;overflow-x:clip}
main{max-width:1240px;margin:0 auto;padding:40px 20px 80px}
h1{font-weight:300;font-size:clamp(32px,5vw,48px);line-height:1.05;margin:0 0 14px;text-wrap:balance}
h2{font-weight:300;font-size:32px;line-height:1.1;margin:0 0 10px}
.intro{max-width:70ch;margin:0 0 8px;font-size:18px}.intro b{color:var(--or);font-weight:500}
.note{color:var(--dim);font-size:14px;max-width:80ch;margin:0}
.phones{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:22px;align-items:start;margin-top:30px}
figure{margin:0}
.tete{display:flex;align-items:center;gap:10px;min-height:40px;margin-bottom:10px}
.num{font-size:13px;font-weight:500;letter-spacing:.2em;text-transform:uppercase;color:var(--or)}
.num.rond{width:40px;height:40px;border-radius:50%;border:1.5px solid var(--or);display:grid;place-items:center;font-size:21px;font-weight:300;letter-spacing:0;flex:none}
.marque{font-size:12px;font-weight:500;letter-spacing:.08em;text-transform:uppercase;border:1px solid var(--or);color:var(--or);border-radius:999px;padding:3px 10px;white-space:nowrap}
.phone{container-type:inline-size;position:relative;aspect-ratio:412/892;border-radius:8.5%/3.9%;overflow:hidden;border:1px solid var(--line);background:#0E1229}
.ecran{--u:calc(100cqw/412);position:absolute;inset:0;color:var(--t);font-family:Jost,system-ui,sans-serif}
.ecran img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}
.phone[data-heure=jour] .ecran{--t:#2E2216;--sh:rgba(255,246,228,.95);--st:rgba(255,243,224,.6);--sb:rgba(255,243,224,.5);--p:#A8691E;--op:#FFF7EA}
.phone[data-heure=nuit] .ecran{--t:#F4EDE2;--sh:rgba(6,8,22,.92);--st:rgba(8,10,26,.55);--sb:rgba(8,10,26,.5);--p:#EAB97A;--op:#2A1D10}
.voile{position:absolute;inset:0;background:linear-gradient(to bottom,var(--st) 0%,transparent 40%,transparent 60%,var(--sb) 100%)}
.haut{position:absolute;left:calc(20*var(--u));right:calc(20*var(--u));top:calc(68*var(--u));display:grid;gap:calc(12*var(--u));text-align:center;text-shadow:0 0 calc(9*var(--u)) var(--sh)}
.nom{font-weight:300;font-size:calc(64*var(--u));line-height:calc(72*var(--u))}
.version .regles{display:grid;gap:calc(8*var(--u))}
.regle{font-weight:400;font-size:calc(21*var(--u));line-height:calc(27*var(--u));white-space:pre-line}
.bouton{position:absolute;left:calc(20*var(--u));right:calc(20*var(--u));bottom:calc(44*var(--u));height:calc(64*var(--u));border-radius:calc(32*var(--u));background:var(--p);color:var(--op);display:grid;place-items:center;font-weight:500;font-size:calc(13*var(--u));letter-spacing:calc(3.6*var(--u));text-indent:calc(3.6*var(--u));text-transform:uppercase}
figcaption{margin-top:12px}figcaption p{margin:0;max-width:38ch}
figcaption .en{color:var(--dim);font-size:14px;margin-top:6px}
section{padding:44px 0 0;margin-top:44px;border-top:1px solid var(--line)}
.boutons{display:grid;grid-template-columns:repeat(2,minmax(0,340px));gap:22px;margin:22px 0 30px}
.petit{font-size:13px;font-weight:500;letter-spacing:.2em;text-transform:uppercase;color:var(--dim);margin:0 0 8px}
.pilule{height:56px;border-radius:28px;background:var(--plein);color:var(--surplein);display:flex;flex-direction:column;align-items:center;justify-content:center;padding:0 20px}
.boutons>div:first-child .pilule{opacity:.6}
.lab{font-weight:500;font-size:13px;line-height:17px;letter-spacing:3.6px;text-transform:uppercase;white-space:nowrap}
.sub{font-size:13px;line-height:18px;white-space:nowrap}
.ligne{display:grid;grid-template-columns:200px minmax(0,1fr) minmax(0,1fr);gap:8px 28px;padding:13px 0;border-top:1px solid var(--line)}
.ligne.titres{border-top:0;padding-bottom:6px}
.ligne.titres div{font-size:13px;font-weight:500;letter-spacing:.2em;text-transform:uppercase;color:var(--dim)}
.ou{color:var(--dim)}.av{color:var(--dim)}.ap{color:var(--ink)}
.fin{margin-top:34px}
@media(max-width:1000px){.phones{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:640px){.ligne{grid-template-columns:1fr;gap:2px}.ligne.titres{display:none}.ou{font-size:13px;font-weight:500;letter-spacing:.14em;text-transform:uppercase}
.av::before{content:"Avant : "}.ap::before{content:"Après : ";color:var(--or)}.boutons{grid-template-columns:1fr}}
@media(max-width:520px){.phones{grid-template-columns:1fr;max-width:340px;margin:0 auto}.lab{letter-spacing:2.4px}}
'''

page = f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Calamity : la phrase du premier écran</title>
<meta name="claude:search" content="Le premier écran d’une application mobile où l’on bâtit une cité en bloquant ses applis, en maquettes de téléphone : les deux phrases d’avant et trois versions plus courtes, dont celle qui a été choisie, en français avec leur anglais. Plus bas, les mots de l’appli avant et après le remplacement de « focus » par « blocage ». Ressemble à une planche de propositions de copywriting.">
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@300;400;500&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body><main>
<h1>Le premier écran de l’appli</h1>
<p class="intro">C’est l’écran qu’un nouveau joueur voit une seule fois, juste après l’installation : le nom, deux phrases, le bouton « Commencer ». Ensuite il choisit ses applis et sa limite.</p>
<p class="intro">À gauche, tes deux phrases entières. À côté, trois versions plus courtes : <b>tu as choisi la 1, elle est dans l’appli</b>.</p>
<p class="note">Ce sont des maquettes, pas des captures du téléphone : les tailles, la police et les couleurs sont celles de l’appli, le fond est un rendu du site.</p>
<div class="phones">{phones}</div>
<section><h2>Les mots de l’appli, avant et après</h2>
<p class="note">« Focus » est remplacé par « blocage » partout où le joueur le lit. Le bouton dit le geste, et la ligne du dessous ce qu’il rapporte.</p>
<div class="boutons">{boutons}</div>
<div class="ligne titres"><div>Où</div><div>Avant</div><div>Après</div></div>
{lignes}
<p class="note fin">L’accueil du site et la description courte de la fiche gardent les deux phrases entières, dans le dépôt : là, la cité n’est pas derrière le texte. Rien n’est encore en ligne, et les captures du store restent à refaire.</p></section>
</main>
</body></html>'''
# Espaces insécables du français : un guillemet ou un deux-points ne reste jamais seul en bout de ligne.
page = page.replace('« ', '«\u00a0').replace(' »', '\u00a0»').replace(' :', '\u00a0:')
(OUT / 'index.html').write_text(page, encoding='utf-8', newline='\n')


def capture(nom, largeur, hauteur, suffixe=''):
    png = ICI / 'verif' / nom
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
                    '--allow-file-access-from-files', '--virtual-time-budget=5000', f'--window-size={largeur},{hauteur}',
                    f'--screenshot={png}', (OUT / 'index.html').resolve().as_uri() + suffixe], check=True, capture_output=True)


capture('devise-large.png', 1400, 2300)
capture('devise-etroit.png', 500, 5200)
print('ok', len(LIGNES), 'lignes')
