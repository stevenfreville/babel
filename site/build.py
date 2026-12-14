# Le site de Calamity : construit public/ à partir de src/ (pages, styles, images) et de content/blog/ (articles).
#   python site/build.py         construit tout, puis vérifie chaque lien interne
#   python site/build.py --og    refait aussi les images de partage (Chrome sans fenêtre)
# public/ est entièrement produit ici : ne rien y changer à la main.
# Dépendances : Pillow (images), fontTools + brotli (polices WOFF2), markdown (articles).
import datetime
import html
import json
import pathlib
import re
import shutil
import subprocess
import sys

import markdown
from fontTools import subset
from PIL import Image

# L'état du badge Google Play, partout sur le site : la seule ligne à changer le jour de la sortie.
#   soon         « Coming soon to Google Play », sans logo ni lien (aujourd'hui)
#   preregister  le badge officiel « Pre-register on Google Play » (src/img/google-play-preregister.svg ou .png)
#   live         le badge officiel « Get it on Google Play » (src/img/google-play-badge.svg ou .png)
PLAY = 'soon'

ICI = pathlib.Path(__file__).resolve().parent
SRC = ICI / 'src'
OUT = ICI / 'public'
BLOG = ICI / 'content' / 'blog'
RACINE = ICI.parent
SITE = 'https://calamityapp.com'
PLAY_URL = 'https://play.google.com/store/apps/details?id=app.calamity'
# La Search Console valide le site par cette balise sur l'accueil, et par src/static/googlebecc31bd201b3e18.html.
# Les deux doivent rester en ligne, sinon Google retire l'accès.
GOOGLE_VERIF = '8flPBYD8kAmepnN2l0sQbzy5N2y0a-TMFA8-AJ0G-f8'
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
AUJOURDHUI = datetime.date.today().isoformat()
# Le kit presse (T8), fait par art/press/gen.py : recopié dans public/press/ pour la page /press.
KIT = RACINE / 'art' / 'press' / 'kit'
KIT_ZIP = RACINE / 'art' / 'press' / 'calamity-press-kit.zip'

# Les emplacements d'images : src/img/<nom>.webp (ou .jpg, .png), et les largeurs produites en AVIF et WebP.
# Pour changer une image, remplacer le fichier en gardant son nom (portrait 1080 x 2340 pour le téléphone,
# 1920 x 1080 pour les « -wide », qui servent sur ordinateur).
PORTRAIT = (540, 828, 1080)
LARGE = (1280, 1920)
ETAGES = (3, 5, 7, 9, 11, 13, 15, 17, 19, 22)  # la ville qui pousse en haut de l'accueil, étage par étage
SLOTS = {
    **{f'floor-{f:02d}': (540, 828) for f in ETAGES},
    **{f'floor-{f:02d}-wide': LARGE for f in ETAGES},
    'floor-22': PORTRAIT,      # la dernière reste à l'écran (la large sert aussi de fond aux images de partage)
    'focus': PORTRAIT,         # « Block your apps. Add a floor. »
    'focus-wide': LARGE,
    'scroll': PORTRAIT,        # « Scroll too much, lose a floor. »
    'scroll-wide': LARGE,
    'tier-003': (480, 880),    # « Higher tower, prettier city. » : les paliers 3, 30 et 100, carrés
    'tier-030': (480, 880),
    'tier-100': (480, 880),
    'night': PORTRAIT,         # « Put your phone down. Build. »
    'night-wide': LARGE,
    'tower-gold': (128, 192),  # la tour d'or du pied de page et de la 404
}

# Les pages hors blog : src/<fichier>, son adresse, son titre, sa description.
PAGES = [
    dict(src='home.html', out='index.html', path='/', css=['home'], og='home',
         title='Calamity: the city builder that blocks your apps',
         description='Calamity is a city builder for Android. Focus blocks the apps you pick and builds your city. '
                     'Scroll past your daily limit and a calamity strikes. No account, no ads.'),
    dict(src='faq.html', out='faq.html', path='/faq', css=['faq'], actuel='FAQ',
         title='Questions · Calamity',
         description='How Calamity works, what a focus blocks, what a calamity does to your city, and what happens '
                     'to your data.'),
    dict(src='privacy.html', out='privacy.html', path='/privacy', css=['texte'],
         title='Privacy · Calamity', alternates={'en': '/privacy', 'fr': '/confidentialite'},
         description='What Calamity keeps on your phone, the little that leaves it, and how to turn that off.'),
    dict(src='confidentialite.html', out='confidentialite.html', path='/confidentialite', css=['texte'], lang='fr',
         title='Confidentialité · Calamity', alternates={'en': '/privacy', 'fr': '/confidentialite'},
         description="Ce que Calamity garde sur ton téléphone, le peu qui en sort, et comment le couper."),
    dict(src='terms.html', out='terms.html', path='/terms', css=['texte'],
         title='Terms of Use · Calamity',
         description='The terms for using Calamity, the city builder you play by putting your phone down.'),
    # histoire confirmée par Steven le 9 décembre 2026 (docs/marketing/press.md) : la page entre dans le sitemap
    dict(src='press.html', out='press.html', path='/press', css=['texte', 'presse'],
         title='Press kit · Calamity',
         description='Facts, descriptions, screenshots, logo and contact for Calamity, the city builder you play '
                     'by putting your phone down. Made by Steven Freville (Unfried).'),
    dict(src='404.html', out='404.html', path='/404', css=['texte'], noindex=True, sitemap=False,
         title="This page isn't here · Calamity", description='This page does not exist on calamityapp.com.'),
]

ORGANISATION = {'@type': 'Organization', '@id': f'{SITE}/#unfried', 'name': 'Unfried', 'url': f'{SITE}/',
                'email': 'support@calamityapp.com', 'logo': f'{SITE}/icone.png'}


def esc(s):
    return html.escape(s, quote=True)


# ---------------------------------------------------------------- images

def source(nom):
    for ext in ('.jpg', '.png', '.webp'):
        f = SRC / 'img' / (nom + ext)
        if f.exists():
            return f
    sys.exit(f'Il manque src/img/{nom}.jpg')


def largeurs(nom):
    w = Image.open(source(nom)).width
    return sorted({min(x, w) for x in SLOTS[nom]})


def encoder():
    """Chaque emplacement en AVIF et WebP à ses largeurs ; seulement ce qui manque ou a changé."""
    dossier = OUT / 'img'
    dossier.mkdir(parents=True, exist_ok=True)
    attendus = set()
    for nom in SLOTS:
        src = source(nom)
        im = None
        for w in largeurs(nom):
            for fmt, ext, q in (('AVIF', 'avif', 58), ('WEBP', 'webp', 80)):
                f = dossier / f'{nom}-{w}.{ext}'
                attendus.add(f.name)
                if f.exists() and f.stat().st_mtime >= src.stat().st_mtime:
                    continue
                if im is None:
                    im = Image.open(src)
                    im = im.convert('RGBA' if im.mode in ('RGBA', 'LA', 'P') else 'RGB')
                h = round(im.height * w / im.width)
                im.resize((w, h), Image.LANCZOS).save(f, fmt, quality=q)
    return attendus


def picture(attrs):
    """<img data-slot="night" data-wide="night-wide" sizes=… alt=…> devient une <picture> AVIF + WebP."""
    a = dict(re.findall(r'([\w-]+)="([^"]*)"', attrs))
    nom, large = a.pop('data-slot'), a.pop('data-wide', None)
    sizes = a.pop('sizes', '100vw')

    def jeu(n, ext):
        return ', '.join(f'/img/{n}-{w}.{ext} {w}w' for w in largeurs(n))

    def dims(n):
        im = Image.open(source(n))
        return im.width, im.height

    out = ['<picture>']
    if large:
        lw, lh = dims(large)
        for ext in ('avif', 'webp'):
            out.append(f'<source media="(min-width: 900px)" type="image/{ext}" srcset="{jeu(large, ext)}" '
                       f'sizes="100vw" width="{lw}" height="{lh}">')
    out.append(f'<source type="image/avif" srcset="{jeu(nom, "avif")}" sizes="{sizes}">')
    w, h = dims(nom)
    ws = largeurs(nom)
    defaut = ws[min(1, len(ws) - 1)]
    extra = ''.join(f' {k}="{v}"' for k, v in a.items() if k != 'alt')
    out.append(f'<img src="/img/{nom}-{defaut}.webp" srcset="{jeu(nom, "webp")}" sizes="{sizes}" width="{w}" '
               f'height="{h}"{extra} decoding="async" alt="{a.get("alt", "")}">')
    out.append('</picture>')
    return ''.join(out)


def images(page):
    return re.sub(r'<img\s+([^>]*data-slot="[^"]+"[^>]*)>', lambda m: picture(m.group(1)), page)


# ---------------------------------------------------------------- le badge Google Play

def badge():
    """Le bloc du badge selon PLAY. Les fichiers viennent de Google, sans retouche (règles : site/README.md)."""
    if PLAY == 'soon':
        return '<p class="statut">Coming soon to Google Play</p>', ''
    nom, alt = (('google-play-preregister', 'Pre-register on Google Play') if PLAY == 'preregister'
                else ('google-play-badge', 'Get it on Google Play'))
    f = next((SRC / 'img' / (nom + e) for e in ('.svg', '.png') if (SRC / 'img' / (nom + e)).exists()), None)
    if not f:
        sys.exit(f'PLAY = {PLAY!r} : il manque src/img/{nom}.svg, le badge officiel de Google')
    shutil.copy(f, OUT / 'img' / f.name)
    if f.suffix == '.svg':
        vb = re.search(r'viewBox="[\d.]+ [\d.]+ ([\d.]+) ([\d.]+)"', f.read_text(encoding='utf-8'))
        w, h = float(vb.group(1)), float(vb.group(2))
    else:
        w, h = Image.open(f).size
    tm = ' · Google Play and the Google Play logo are trademarks of Google LLC.'
    return (f'<a class="play" href="{PLAY_URL}"><img src="/img/{f.name}" width="{round(48 * w / h)}" height="48" '
            f'alt="{alt}"></a>', tm)


# ---------------------------------------------------------------- icônes, en-tête, pied

def icones():
    """Les icônes au trait de l'appli (app/src/ui/kit/Icon.tsx), avec sa lueur : deux traits pâles sous le net."""
    src = (RACINE / 'app/src/ui/kit/Icon.tsx').read_text(encoding='utf-8')
    corps = src.split('export const ICON_PATHS = {')[1].split('} as const;')[0]

    def cercle(cx, cy, r):
        cx, cy, r = float(cx), float(cy), float(r)
        return f'M{cx - r:g} {cy:g}a{r:g} {r:g} 0 1 0 {2 * r:g} 0a{r:g} {r:g} 0 1 0 {-2 * r:g} 0'

    chemins = {}
    for m in re.finditer(r"^\s*(\w+):\s*(['`])(.*?)\2,\s*$", corps, re.M):
        chemins[m.group(1)] = re.sub(r'\$\{O\(([\d.]+), ([\d.]+), ([\d.]+)\)\}', lambda c: cercle(*c.groups()),
                                     m.group(3))
    chemins['plus'] = 'M12 5v14M5 12h14'
    chemins['moins'] = 'M5 12h14'
    chemins['telecharger'] = 'M12 4v11M7.5 10.5 12 15l4.5-4.5M5 19.5h14'  # la page presse
    return chemins


ICONES = icones()


def sprite(page):
    """Seulement les icônes dont la page se sert."""
    noms = sorted(set(re.findall(r'href="#i-(\w+)"', page)))
    out = ['<svg width="0" height="0" style="position:absolute" aria-hidden="true" focusable="false">']
    for n in noms:
        if n not in ICONES:
            sys.exit(f'Icône inconnue : {n}')
        d = ICONES[n]
        out.append(f'<symbol id="i-{n}" viewBox="-1 -1 26 26"><g fill="none" stroke="currentColor" '
                   f'stroke-linecap="round" stroke-linejoin="round"><path d="{d}" stroke-width="3.4" '
                   f'stroke-opacity=".16"/><path d="{d}" stroke-width="2.3" stroke-opacity=".28"/>'
                   f'<path d="{d}" stroke-width="1.3"/></g></symbol>')
    out.append('</svg>')
    return ''.join(out)


def barre(accueil=False, actuel=None, lang='en'):
    """Le nom, et sur les autres pages deux liens ; l'accueil ne montre que le nom (ses liens sont dans le pied)."""
    nav = ''
    for titre, href in () if accueil else (('FAQ', '/faq'), ('Blog', '/blog')):
        actif = ' aria-current="page"' if actuel == titre else ''
        nav += f'<a href="{href}"{actif}>{titre}</a>'
    nav = f'<nav aria-label="Main">{nav}</nav>' if nav else ''
    cls = 'barre accueil-barre' if accueil else 'barre'
    attr_lang = ' lang="en"' if lang != 'en' else ''
    return (f'<header class="{cls}"{attr_lang}><a class="marque" href="/" aria-label="Calamity, home">'
            f'<svg class="ic" aria-hidden="true"><use href="#i-tour"/></svg><span>Calamity</span></a>'
            f'{nav}</header>')


def pied(tm, lang='en', accueil=False):
    attr_lang = ' lang="en"' if lang != 'en' else ''
    liens = ('<a href="/faq">FAQ</a><a href="/blog">Blog</a><a href="/press">Press</a><a href="/privacy">Privacy</a>'
             '<a href="/terms">Terms</a><a href="/confidentialite" hreflang="fr" lang="fr">Confidentialité</a>')
    if accueil:  # une ligne de liens, sous le dernier écran
        return (f'<footer class="pied"><nav aria-label="Footer">{liens}'
                '<a href="mailto:support@calamityapp.com">Contact</a></nav>'
                f'<p class="petit">© 2026 Unfried{tm}</p></footer>')
    tour = picture('data-slot="tower-gold" class="tour" sizes="64px" alt=""')
    return (f'<footer class="pied"{attr_lang}>{tour}<p class="nom">Calamity</p><p class="par">Made by Unfried.</p>'
            f'<nav aria-label="Footer">{liens}</nav>'
            '<p><a class="mail" href="mailto:support@calamityapp.com">support@calamityapp.com</a></p>'
            f'<p class="petit">© 2026 Unfried{tm}</p></footer>')


# ---------------------------------------------------------------- la page entière

def css(noms):
    """Les feuilles de la page, sans leurs commentaires (elles sont mises en ligne dans chaque page)."""
    texte = '\n'.join((SRC / 'css' / f'{n}.css').read_text(encoding='utf-8') for n in ['base', *noms])
    return re.sub(r'\n\s*\n', '\n', re.sub(r'/\*.*?\*/', '', texte, flags=re.S)).strip()


def tete(p):
    """<head> : titre, description, canonical, hreflang, partage, données structurées, styles en ligne."""
    url = SITE + p['path']
    og = f"{SITE}/img/og/{p.get('og', 'home')}.jpg"
    lignes = [
        '<meta charset="utf-8">',
        '<meta name="viewport" content="width=device-width, initial-scale=1">',
        f'<title>{esc(p["title"])}</title>',
        f'<meta name="description" content="{esc(p["description"])}">',
    ]
    if p.get('noindex'):
        lignes.append('<meta name="robots" content="noindex">')
    else:
        lignes.append(f'<link rel="canonical" href="{url}">')
    if p['path'] == '/':
        lignes.append(f'<meta name="google-site-verification" content="{GOOGLE_VERIF}">')
    for lg, chemin in p.get('alternates', {}).items():
        lignes.append(f'<link rel="alternate" hreflang="{lg}" href="{SITE}{chemin}">')
    if p.get('alternates'):
        lignes.append(f'<link rel="alternate" hreflang="x-default" href="{SITE}{p["alternates"]["en"]}">')
    lignes += [
        '<meta name="theme-color" content="#faf2e4">',
        '<link rel="icon" href="/favicon.png" sizes="48x48" type="image/png">',
        '<link rel="apple-touch-icon" href="/icone.png">',
        '<link rel="preload" href="/fonts/jost-300.woff2" as="font" type="font/woff2" crossorigin>',
        '<link rel="preload" href="/fonts/jost-400.woff2" as="font" type="font/woff2" crossorigin>',
        f'<meta property="og:type" content="{p.get("og_type", "website")}">',
        '<meta property="og:site_name" content="Calamity">',
        f'<meta property="og:title" content="{esc(p.get("og_title", p["title"]))}">',
        f'<meta property="og:description" content="{esc(p["description"])}">',
        f'<meta property="og:url" content="{url}">',
        f'<meta property="og:image" content="{og}">',
        '<meta property="og:image:width" content="1200">',
        '<meta property="og:image:height" content="630">',
        f'<meta property="og:image:alt" content="{esc(p.get("og_alt", "Calamity: scroll less, build higher."))}">',
        f'<meta property="og:locale" content="{"fr_FR" if p.get("lang") == "fr" else "en_US"}">',
        '<meta name="twitter:card" content="summary_large_image">',
    ]
    if p.get('jsonld'):
        lignes.append('<script type="application/ld+json">'
                      + json.dumps(p['jsonld'], ensure_ascii=False, separators=(',', ':')) + '</script>')
    lignes.append('<style>' + css(p['css']) + '</style>')
    return '\n'.join(lignes)


def assembler(p, corps, play, tm):
    lang = p.get('lang', 'en')
    accueil = p['path'] == '/'
    corps = images(corps.replace('{{play}}', play).replace(
        '{{bouton}}', '<span class="bouton" aria-hidden="true"><svg class="ic plus"><use href="#i-plus"/></svg>'
                      '<svg class="ic moins"><use href="#i-moins"/></svg></span>'))
    corps = re.sub(r'<!--.*?-->\s*', '', corps, flags=re.S)
    contenu = (barre(accueil, p.get('actuel'), lang) + '\n' + corps.strip() + '\n' + pied(tm, lang, accueil))
    saut_lang = ' lang="en"' if lang != 'en' else ''
    page = (f'<!DOCTYPE html>\n<html lang="{lang}">\n<head>\n{tete(p)}\n</head>\n<body>\n'
            f'<a class="saut" href="#contenu"{saut_lang}>Skip to content</a>\n'
            f'<div class="page">\n{contenu}\n</div>\n</body>\n</html>\n')
    return page.replace('<body>\n', '<body>\n' + sprite(page) + '\n', 1)


# ---------------------------------------------------------------- la page presse et son kit

def kit_presse(corps):
    """{{kit_zip}}, {{play_fiche}}, et chaque <img data-kit="dossier/fichier" data-largeur="360"> en vignette WebP
    (public/img/press/, refaite seulement si le fichier du kit a changé). Les fichiers eux-mêmes : copier_kit()."""
    if not KIT_ZIP.exists():
        sys.exit("Il manque le kit presse : python art/press/gen.py")
    if (SRC / 'press.html').stat().st_mtime > KIT_ZIP.stat().st_mtime:
        print('  attention : src/press.html est plus récent que le kit (about-calamity.txt) : python art/press/gen.py')
    dossier = OUT / 'img' / 'press'
    dossier.mkdir(parents=True, exist_ok=True)
    faites = set()

    def vignette(m):
        a = dict(re.findall(r'([\w-]+)="([^"]*)"', m.group(1)))
        src = KIT / a['data-kit']
        if not src.exists():
            sys.exit(f'press.html : {a["data-kit"]} absent du kit')
        im = Image.open(src)
        w = min(int(a.get('data-largeur', 360)), im.width)
        h = round(im.height * w / im.width)
        f = dossier / f'{src.stem}-{w}.webp'
        faites.add(f.name)
        if not f.exists() or f.stat().st_mtime < src.stat().st_mtime:
            im = im.convert('RGBA' if im.mode in ('RGBA', 'LA', 'P') else 'RGB')
            im.resize((w, h), Image.LANCZOS).save(f, 'WEBP', quality=82)
        return (f'<img src="/img/press/{f.name}" width="{w}" height="{h}" loading="lazy" decoding="async" '
                f'alt="{a.get("alt", "")}">')

    corps = re.sub(r'<!--.*?-->\s*', '', corps, flags=re.S)  # les notes en tête citent la balise
    corps = re.sub(r'<img\s+([^>]*data-kit="[^"]+"[^>]*)>', vignette, corps)
    for f in dossier.iterdir():
        if f.name not in faites:
            f.unlink()
    if PLAY == 'soon':
        fiche = 'Coming soon'
    else:
        fiche = f'<a href="{PLAY_URL}">{"Pre-register" if PLAY == "preregister" else "Calamity on Google Play"}</a>'
    return (corps.replace('{{kit_zip}}', f'{KIT_ZIP.stat().st_size / 1e6:.1f} MB')
            .replace('{{play_fiche}}', fiche))


def copier_kit():
    """Le kit en entier sous public/press/ (chaque fichier, à télécharger seul), et le zip."""
    shutil.copytree(KIT, OUT / 'press')
    shutil.copy(KIT_ZIP, OUT / 'press' / KIT_ZIP.name)


# ---------------------------------------------------------------- le blog

def lire_article(f):
    texte = f.read_text(encoding='utf-8')
    _, entete, corps = texte.split('---\n', 2)
    meta, cle = {}, None
    for ligne in entete.splitlines():
        if m := re.match(r'^(\w+):\s*(.*)$', ligne):
            cle, val = m.group(1), m.group(2).strip()
            meta[cle] = [] if val == '' else val.strip('"')
        elif m := re.match(r'^\s+-\s+(.*)$', ligne):
            meta[cle].append(m.group(1).strip().strip('"'))
    meta['corps'] = corps
    return meta


def date_us(iso):
    d = datetime.date.fromisoformat(iso)
    return f'{d.strftime("%B")} {d.day}, {d.year}'


def article_html(a, tous):
    # Les listes imbriquées des articles sont indentées de 2 ou 3 espaces ; Markdown en veut 4.
    md = re.sub(r'^ {2,3}(?=([-*]|\d+\.) )', '    ', a['corps'], flags=re.M)
    corps = markdown.markdown(md, extensions=['tables', 'sane_lists', 'toc', 'smarty'],
                              extension_configs={'smarty': {'smart_dashes': False}, 'toc': {'permalink': False}})
    corps = corps.replace('href="https://calamityapp.com/', 'href="/').replace('href="https://calamityapp.com"', 'href="/"')
    corps = re.sub(r'<table>', '<div class="tableau" tabindex="0" role="region" aria-label="Comparison table"><table>', corps)
    corps = corps.replace('</table>', '</table></div>')
    corps = re.sub(r'<h2 id="([^"]*)">Sources</h2>', r'<h2 class="sources" id="\1">Sources</h2>', corps)
    suite = ''.join(f'<li><a href="/blog/{s}">{esc(tous[s]["title"])}</a></li>' for s in a.get('related', []) if s in tous)
    return (f'<main id="contenu" class="texte article">\n<p class="surtitre"><a href="/blog">Blog</a></p>\n'
            f'<h1>{esc(a["title"])}</h1>\n'
            f'<p class="meta">{a["author"]} · <time datetime="{a["date"]}">{date_us(a["date"])}</time> · '
            f'{a["reading_time"]}</p>\n{corps}\n'
            + (f'<nav class="suite" aria-label="Related articles"><h2>Keep reading</h2><ul>{suite}</ul></nav>\n' if suite else '')
            + '</main>')


def blog(play, tm):
    """Les articles de content/blog, et leur index."""
    tous = {}
    for f in sorted(BLOG.glob('*.md')):
        a = lire_article(f)
        tous[a['slug']] = a
    ordre = sorted(tous.values(), key=lambda a: (a['date'], a['title']), reverse=True)
    pages = {}
    for a in ordre:
        url = f"{SITE}/blog/{a['slug']}"
        p = dict(path=f"/blog/{a['slug']}", css=['texte'], title=f"{a['title']} · Calamity", og_title=a['title'],
                 description=a['description'], og=f"blog-{a['slug']}", og_type='article', og_alt=a['title'],
                 actuel='Blog', lastmod=a.get('last_reviewed', a['date']),
                 jsonld={'@context': 'https://schema.org', '@type': 'Article', 'headline': a['title'],
                         'description': a['description'], 'datePublished': a['date'],
                         'dateModified': a.get('last_reviewed', a['date']), 'inLanguage': 'en',
                         'image': f"{SITE}/img/og/blog-{a['slug']}.jpg", 'mainEntityOfPage': url, 'url': url,
                         'author': {'@type': 'Organization', 'name': a['author'], 'url': f'{SITE}/'},
                         'publisher': ORGANISATION})
        pages[f"blog/{a['slug']}.html"] = (p, assembler(p, article_html(a, tous), play, tm))
    liste = ''.join(
        f'<li><a href="/blog/{a["slug"]}"><h2>{esc(a["title"])}</h2><p>{esc(a["description"])}</p>'
        f'<p class="meta"><time datetime="{a["date"]}">{date_us(a["date"])}</time> · {a["reading_time"]}</p></a></li>'
        for a in ordre)
    corps = ('<main id="contenu" class="texte">\n<h1>Blog</h1>\n'
             '<p class="chapo">Notes on screen time, focus and phones, from the team that makes Calamity.</p>\n'
             f'<ul class="articles">{liste}</ul>\n</main>')
    p = dict(path='/blog', css=['texte'], title='Blog · Calamity', og='blog', actuel='Blog',
             description='Notes on screen time, focus and phones, from the team that makes Calamity.',
             jsonld={'@context': 'https://schema.org', '@type': 'Blog', 'name': 'Calamity blog', 'url': f'{SITE}/blog',
                     'inLanguage': 'en', 'publisher': ORGANISATION,
                     'blogPost': [{'@type': 'BlogPosting', 'headline': a['title'], 'url': f"{SITE}/blog/{a['slug']}",
                                   'datePublished': a['date']} for a in ordre]})
    pages['blog.html'] = (p, assembler(p, corps, play, tm))
    return pages, ordre


# ---------------------------------------------------------------- les images de partage

def images_partage(ordre, forcer):
    """1200 x 630, rendues une fois dans src/og/ (gardées), puis copiées dans public/img/og/."""
    cache = SRC / 'og'
    cache.mkdir(exist_ok=True)
    gabarit = (SRC / 'og.html').read_text(encoding='utf-8')
    a_faire = [('home', 'Calamity', 'Scroll less. Build higher.'),
               ('blog', 'Calamity', 'Notes on screen time, focus and phones.')]
    a_faire += [(f"blog-{a['slug']}", 'Calamity · Blog', a['title']) for a in ordre]
    for nom, surtitre, titre in a_faire:
        cible = cache / f'{nom}.jpg'
        if cible.exists() and not forcer:
            continue
        taille = 64 if len(titre) < 48 else 54 if len(titre) < 70 else 46
        tmp = SRC / '_og.html'
        tmp.write_text(gabarit.replace('{{titre}}', esc(titre)).replace('{{surtitre}}', esc(surtitre))
                       .replace('{{taille}}', str(taille)), encoding='utf-8')
        png = SRC / '_og.png'
        # l'image de fond est l'image source (le gabarit la lit à côté de lui)
        try:
            subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run',
                            '--force-device-scale-factor=1', '--window-size=1200,630', '--virtual-time-budget=4000',
                            f'--screenshot={png}', tmp.as_uri()], check=True, capture_output=True, timeout=120)
            Image.open(png).convert('RGB').crop((0, 0, 1200, 630)).save(cible, 'JPEG', quality=86, optimize=True)
        finally:
            tmp.unlink(missing_ok=True)
            png.unlink(missing_ok=True)
        print('  partage', cible.name)
    (OUT / 'img' / 'og').mkdir(parents=True, exist_ok=True)
    for f in cache.glob('*.jpg'):
        shutil.copy(f, OUT / 'img' / 'og' / f.name)


# ---------------------------------------------------------------- polices

def polices(pages):
    """Jost en WOFF2, réduite aux caractères dont les pages se servent (plus tout l'ASCII et le Latin-1)."""
    texte = ''.join(html.unescape(re.sub(r'<[^>]+>', ' ', h)) for h in pages)
    codes = {ord(c) for c in texte} | set(range(0x20, 0x7F)) | set(range(0xA0, 0x100)) | {0x2019, 0x201C, 0x201D, 0x2026}
    (OUT / 'fonts').mkdir(parents=True, exist_ok=True)
    for poids, fichier in ((300, 'Jost_300Light.ttf'), (400, 'Jost_400Regular.ttf'), (500, 'Jost_500Medium.ttf')):
        opts = subset.Options()
        opts.flavor = 'woff2'
        opts.layout_features = ['kern', 'liga', 'calt', 'locl']
        opts.notdef_outline = True
        font = subset.load_font(str(SRC / 'fonts' / fichier), opts)
        s = subset.Subsetter(opts)
        s.populate(unicodes=codes)
        s.subset(font)
        subset.save_font(font, str(OUT / 'fonts' / f'jost-{poids}.woff2'), opts)


# ---------------------------------------------------------------- sitemap, robots, vérification

def sitemap(entrees):
    urls = ''.join(f'<url><loc>{SITE}{chemin}</loc><lastmod>{mod}</lastmod></url>' for chemin, mod in entrees)
    (OUT / 'sitemap.xml').write_text('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/'
                                     f'schemas/sitemap/0.9">{urls}</urlset>\n', encoding='utf-8')
    (OUT / 'robots.txt').write_text(f'User-agent: *\nAllow: /\n\nSitemap: {SITE}/sitemap.xml\n', encoding='utf-8')


def verifier():
    """Chaque lien, image et ancre interne de public/ mène quelque part (comme Firebase avec cleanUrls)."""
    pages = {f.relative_to(OUT).as_posix(): f.read_text(encoding='utf-8') for f in OUT.rglob('*.html')}
    ids = {k: set(re.findall(r'\sid="([^"]+)"', v)) for k, v in pages.items()}

    def cible(chemin):
        chemin = chemin.lstrip('/')
        if chemin == '':
            return 'index.html'
        for c in (chemin, chemin + '.html', chemin.rstrip('/') + '/index.html'):
            if (OUT / c).is_file():
                return c
        return None

    erreurs = []
    for nom, h in pages.items():
        refs = re.findall(r'\s(?:href|src)="([^"]+)"', h) + re.findall(r'\scontent="(https://[^"]+)"', h)
        for jeu in re.findall(r'\ssrcset="([^"]+)"', h):
            refs += [x.strip().split(' ')[0] for x in jeu.split(',')]
        for r in refs:
            if r.startswith(SITE):
                r = r[len(SITE):] or '/'
            elif not (r.startswith('/') or r.startswith('#')):
                continue
            chemin, _, ancre = r.partition('#')
            t = nom if chemin == '' else cible(chemin)
            if t is None:
                erreurs.append(f'{nom} : {r} ne mène nulle part')
            elif ancre and t.endswith('.html') and ancre not in ids[t]:
                erreurs.append(f'{nom} : ancre #{ancre} absente de {t}')
    return len(pages), erreurs


# ---------------------------------------------------------------- tout

def main():
    forcer_og = '--og' in sys.argv
    # public/ : on garde les images déjà encodées (longues à refaire), le reste est refait à chaque fois.
    OUT.mkdir(exist_ok=True)
    for f in OUT.iterdir():
        if f.name != 'img':
            shutil.rmtree(f) if f.is_dir() else f.unlink()
    attendus = encoder()
    for f in (OUT / 'img').iterdir():
        if f.is_file() and f.name not in attendus:
            f.unlink()
    for f in (SRC / 'static').iterdir():
        shutil.copy(f, OUT / f.name)

    play, tm = badge()
    sorties = {}
    for p in PAGES:
        p = dict(p)
        if p['path'] == '/':
            app = {'@type': 'SoftwareApplication', 'name': 'Calamity', 'operatingSystem': 'Android',
                   'applicationCategory': 'GameApplication', 'description': p['description'], 'url': f'{SITE}/',
                   'image': f'{SITE}/img/og/home.jpg', 'inLanguage': ['en', 'fr'], 'publisher': {'@id': ORGANISATION['@id']}}
            if PLAY == 'live':
                app.update(downloadUrl=PLAY_URL, installUrl=PLAY_URL)
            p['jsonld'] = {'@context': 'https://schema.org', '@graph': [
                ORGANISATION, {'@type': 'WebSite', 'name': 'Calamity', 'url': f'{SITE}/', 'inLanguage': 'en',
                               'publisher': {'@id': ORGANISATION['@id']}}, app]}
        corps = (SRC / p['src']).read_text(encoding='utf-8')
        if p['src'] == 'press.html':
            corps = kit_presse(corps)
        sorties[p['out']] = (p, assembler(p, corps, play, tm))
    articles, ordre = blog(play, tm)
    sorties.update(articles)

    images_partage(ordre, forcer_og)
    copier_kit()
    polices([h for _, h in sorties.values()])
    for nom, (_, h) in sorties.items():
        f = OUT / nom
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(h, encoding='utf-8')
    sitemap([(p['path'], p.get('lastmod', AUJOURDHUI)) for p, _ in sorties.values()
             if not p.get('noindex') and p.get('sitemap', True)])

    n, erreurs = verifier()
    print(f'{n} pages, PLAY = {PLAY}, {len(erreurs)} lien(s) cassé(s)')
    for e in erreurs:
        print('  ', e)
    if erreurs:
        sys.exit(1)


if __name__ == '__main__':
    main()
