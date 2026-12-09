# Les écrans de vente de Calamity+ (9 décembre) : trois propositions, chacune aux deux moments de vente.
#   A Le chemin des paliers : un panneau du kit, le chemin Village > Bourg > Ville > Empire dit où commence Calamity+.
#   B La cité en grand : presque pas d'interface, la cité plein écran et ce qu'elle peut devenir dessiné en or.
#   C Tout est clair : gratuit et Calamity+ côte à côte, puis le bilan et le calendrier de l'essai.
# Moment 1, la maison debout (de jour, la vraie cité du Pixel) : achat direct, pas d'essai, « Continuer gratuitement ».
# Moment 2, le seuil de la Ville (de nuit) : bilan, 7 jours offerts sur l'annuel.
# Couleurs recopiées de app/src/ui/theme.ts, police Jost, pièces de docs/ui-guidelines.md.
# python art/ui/ecrans-vente/gen.py écrit project/*.dc.html et project/canvas.json.
import json, os, sys
from string import Template
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'ui-raffinee'))
from maquette import P as P0  # noqa: E402

OUT = os.path.join(HERE, 'project')
BG = {'jour': '/_blob/6e10fc9ced4aa2273b86ef8110f9c5a7', 'nuit': '/_blob/9f851c19ca42165aab3b16aef3932e75'}
SRC = {'jour': 'fonds/cite-jour-780.jpg', 'nuit': 'fonds/cite-nuit-780.jpg'}
# hauteur de l'image à 390 de large, centre de la cité et horizon (en part de la hauteur)
GEO = {'jour': dict(h=870, fy=.53, hz=.47), 'nuit': dict(h=845, fy=.58, hz=.52)}

P = dict(P0)
P.update({
    'coche': 'M5 12.5l4.5 4.5L19 7.5',
    'cadenas': 'M7.5 11V8.5a4.5 4.5 0 0 1 9 0V11M5.5 11h13v9.5h-13zM12 14.5v2.5',
    'plus': 'M12 5v14M5 12h14',
    'cloche': 'M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 2h-15zM10 20.5a2 2 0 0 0 4 0',
    'carte': 'M3 6.5h18v11H3zM3 10.5h18M6.5 14.5h4',
    'villa': 'M2.5 12l6-4.5 6 4.5M4.5 11v8.5h15V12.5M14.5 12l3-2.2 3 2.2M8 19.5v-4h3v4M15 15h2.5',
    'palais': 'M3.5 9L12 4l8.5 5zM5 9h14M6.5 9.5v8M10 9.5v8M14 9.5v8M17.5 9.5v8M4 17.5h16M3 20.5h18',
    'joyau': 'M7 4.5h10l4 5-9 10.5L3 9.5zM3 9.5h18M10 4.5l-1.8 5L12 20l3.8-10.5-1.8-5',
})

PAL = {
    'nuit': dict(text='#F4EDE2', dim='#BDB6C9', gain='#7FE3BC', gainBg='rgba(127,227,188,.12)', gainB='rgba(127,227,188,.32)',
                 card='rgba(255,245,225,.06)', cardB='rgba(240,225,200,.14)', cardOn='rgba(234,185,122,.15)', cardOnB='#EAB97A',
                 icon='#EAB97A', glow='#F2BE6E', ring='rgba(244,237,226,.42)', ringFill='rgba(8,10,26,.34)',
                 accFill='rgba(234,185,122,.15)', primary='#EAB97A', onPrimary='#2A1D10', track='rgba(244,237,226,.3)',
                 shade='rgba(6,8,22,.92)', veil='8,10,26'),
    'jour': dict(text='#2E2216', dim='#5E4E3B', gain='#1B7455', gainBg='rgba(27,116,85,.08)', gainB='rgba(27,116,85,.28)',
                 card='rgba(255,250,240,.5)', cardB='rgba(176,122,52,.24)', cardOn='rgba(168,105,30,.13)', cardOnB='#A8691E',
                 icon='#A8691E', glow='#FFBE64', ring='rgba(46,34,22,.38)', ringFill='rgba(255,243,224,.34)',
                 accFill='rgba(168,105,30,.13)', primary='#A8691E', onPrimary='#FFF7EA', track='rgba(46,34,22,.3)',
                 shade='rgba(255,246,228,.95)', veil='255,243,224'),
}

CSS = Template('''body{margin:0;font-family:Jost,system-ui,sans-serif}
button{font:inherit;color:inherit;padding:0;margin:0;border:0;background:none;cursor:pointer;box-sizing:border-box}
.ph{position:relative;width:390px;height:844px;overflow:hidden;color:$text}
.h{text-shadow:0 0 10px $shade,0 0 3px $shade}
.ic{fill:none;stroke:$icon;stroke-width:1.5;stroke-linecap:round;stroke-linejoin:round;filter:drop-shadow(0 0 2px $glow);flex:none}
.ic.g{stroke:$gain;filter:none}.ic.on{stroke:$onPrimary;filter:none}.ic.dm{stroke:$dim;filter:none}
.lab{margin:0;font-size:11px;line-height:14px;letter-spacing:.28em;padding-left:.28em;text-transform:uppercase;font-weight:500}
.ttl{margin:0;font-size:21px;line-height:28px;font-weight:400}.hd{font-size:15px;line-height:20px;font-weight:500}
.bd{margin:0;font-size:15px;line-height:21px}.cp{margin:0;font-size:13px;line-height:18px}.val{font-size:18px;line-height:24px}
.big{margin:0;font-size:64px;line-height:70px;font-weight:300}
.dim{color:$dim}.acc{color:$icon}.gn{color:$gain}
.card{background:$card;border:1px solid $cardB;border-radius:22px;box-sizing:border-box}
.card.on{background:$cardOn;border:1.5px solid $cardOnB}
.ring{border-radius:50%;border:1px solid $ring;background:$ringFill;display:flex;align-items:center;justify-content:center;flex:none;box-sizing:border-box}
.ring.p{border:1.5px solid $icon;background:$accFill}.ring.d{border:1.5px dashed $icon;background:none}
.ring.full{background:$primary;border:1.5px solid $primary}.ring.k{background:$card;border-color:$cardB}
.prim{display:flex;flex-direction:column;align-items:center;justify-content:center;width:100%;height:56px;border-radius:28px;background:$primary;color:$onPrimary}
.prim b{font-size:13px;line-height:16px;letter-spacing:.2em;padding-left:.2em;text-transform:uppercase;font-weight:500}
.prim i{font-style:normal;font-size:12px;line-height:15px;margin-top:2px}
.sec{display:flex;align-items:center;justify-content:center;width:100%;height:52px;border-radius:26px;background:$card;border:1px solid $cardB;font-size:15px;font-weight:500}
.badge{display:inline-flex;align-items:center;gap:4px;height:22px;padding:0 9px 0 10px;border-radius:11px;background:$gainBg;border:1px solid $gainB;color:$gain;font-size:10px;letter-spacing:.16em;text-transform:uppercase;font-weight:500;box-sizing:border-box}
.legal{margin:0;font-size:11px;line-height:15px;color:$dim;text-align:center}
.sheet{position:absolute;left:0;right:0;bottom:0;padding:52px 20px 26px;display:flex;flex-direction:column;align-items:stretch;gap:14px;background:linear-gradient(rgba($veil,0) 0px,rgba($veil,.9) 52px,rgba($veil,.96) 100%)}
.rowc{display:flex;align-items:center;justify-content:center}''')


def ic(name, size, cls='ic', style=''):
    st = f' style="{style}"' if style else ''
    return f'<svg class="{cls}" width="{size}" height="{size}" viewBox="-1 -1 26 26" aria-hidden="true"{st}><path d="{P[name]}"></path></svg>'


def tones(t):
    """Ciel, brume de l'horizon et sable, mesurés sur l'image de fond (pour prolonger la cité réduite)."""
    im = Image.open(os.path.join(HERE, SRC[t])).convert('RGB')
    w, h = im.size
    hz = GEO[t]['hz']

    def avg(y0, y1):
        px = im.crop((int(w * .3), int(h * y0), int(w * .7), int(h * y1))).resize((1, 1), Image.LANCZOS).getpixel((0, 0))
        return '#%02x%02x%02x' % px
    return avg(.03, .1), avg(hz - .04, hz - .01), avg(.9, .98)


def city(t, s=1.0, cy=None, top=None):
    """La cité : plein écran (s=1, décalée de top), ou réduite et centrée sur cy, prolongée par le ciel et le sable."""
    g = GEO[t]
    alt = 'Ta cité : la tour et ses maisons dans le désert, ' + ('de jour' if t == 'jour' else 'la nuit')
    if s >= 1:
        img = f'<img src="{BG[t]}" alt="{alt}" style="position: absolute; left: 0; top: {top or 0}px; width: 390px; height: {g["h"]}px">'
        if (top or 0) < 0:  # la cité remontée : le sable continue en miroir sous l'image
            img += f'\n<img src="{BG[t]}" alt="" style="position: absolute; left: 0; top: {top + g["h"]}px; width: 390px; height: {g["h"]}px; transform: scaleY(-1)">'
        return img
    w, hh = 390 * s, g['h'] * s
    y = cy - g['fy'] * hh
    hz = y + g['hz'] * hh
    sky, haze, sand = tones(t)
    mask = f'radial-gradient(ellipse 50% 50% at 50% {g["fy"] * 100:.0f}%, #000 58%, transparent 100%)'
    return (f'<div aria-hidden="true" style="position: absolute; inset: 0; background: linear-gradient({sky} 0px, {haze} {hz - 12:.0f}px, '
            f'{sand} {hz + 40:.0f}px, {sand} 100%)"></div>\n'
            f'<img src="{BG[t]}" alt="{alt}" style="position: absolute; left: {(390 - w) / 2:.0f}px; top: {y:.0f}px; width: {w:.0f}px; '
            f'height: {hh:.0f}px; -webkit-mask-image: {mask}; mask-image: {mask}">')


def scrim(t, a_top, a_bot, top_end=24, bot_start=60):
    v = PAL[t]['veil']
    return (f'<div aria-hidden="true" style="position: absolute; inset: 0; background: linear-gradient(rgba({v},{a_top}) 0%, '
            f'rgba({v},0) {top_end}%, rgba({v},0) {bot_start}%, rgba({v},{a_bot}) 100%)"></div>')


def close(top=22, right=18, on_city=False):
    cls = 'ring' if on_city else 'ring k'
    return (f'<button class="{cls}" aria-label="Fermer" style="position: absolute; top: {top}px; right: {right}px; width: 44px; height: 44px">'
            f'{ic("fermer", 18)}</button>')


def head(icon, title, line, ring='p'):
    return f'''<div style="display: flex; flex-direction: column; align-items: center; gap: 6px; text-align: center">
<div class="ring {ring}" style="width: 56px; height: 56px; margin-bottom: 4px">{ic(icon, 26)}</div>
<h1 class="ttl">{title}</h1>
<p class="cp dim">{line}</p>
</div>'''


def plan_row(name, price, per, on=False, badge=None):
    chk = (f'<span class="ring full" style="width: 24px; height: 24px">{ic("coche", 14, "ic on")}</span>' if on
           else '<span class="ring" style="width: 24px; height: 24px"></span>')
    b = f'<span class="badge">{badge}</span>' if badge else ''
    return f'''<button class="card{' on' if on else ''}" aria-pressed="{'true' if on else 'false'}" style="display: flex; align-items: center; gap: 12px; min-height: 58px; padding: 9px 18px 9px 14px; text-align: left">
{chk}
<span style="display: flex; flex-direction: column; align-items: flex-start; gap: 3px; flex: 1"><span class="hd">{name}</span>{b}</span>
<span style="display: flex; flex-direction: column; align-items: flex-end"><span class="hd">{price}</span><span class="cp dim">{per}</span></span>
</button>'''


def page(title, t, body, w=390, h=844):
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
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@300;400;500&amp;display=swap" rel="stylesheet">
<style>
{CSS.substitute(PAL[t])}
</style>
</helmet>
<div class="ph" style="width: {w}px; height: {h}px; background: {'#1b2142' if t == 'nuit' else '#efe3cf'}">
{body}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
'''

# ---------- A. Le chemin des paliers ----------


def path(states, here_badge=None):
    """Les quatre paliers en ligne : done (coché), here (or plein), free (anneau), lock (pointillés, cadenas)."""
    names = ['Village', 'Bourg', 'Ville', 'Empire']
    icons = ['maison', 'maisonBrique', 'villa', 'palais']
    cells = []
    for n, i, s in zip(names, icons, states):
        if s == 'here':
            disc = f'<span class="ring full" style="width: 48px; height: 48px">{ic(i, 22, "ic on")}</span>'
        elif s == 'done':
            disc = f'<span class="ring p" style="width: 40px; height: 40px">{ic("coche", 18)}</span>'
        elif s == 'free':
            disc = f'<span class="ring k" style="width: 40px; height: 40px">{ic(i, 19)}</span>'
        else:
            disc = f'<span class="ring d" style="width: 40px; height: 40px">{ic("cadenas", 17)}</span>'
        cells.append(f'<div style="display: flex; flex-direction: column; align-items: center; gap: 7px"><span style="height: 48px; display: flex; align-items: center">{disc}</span>'
                     f'<span class="lab{"" if s == "here" else " dim"}">{n}</span></div>')
    return f'''<div style="position: relative; padding-top: 26px">
<div style="position: absolute; left: 0; top: 0; width: 50%; display: flex; flex-direction: column; align-items: center; gap: 5px"><span class="lab dim">Gratuit</span><span style="display: block; width: 72%; height: 1px; background: currentColor; opacity: .35"></span></div>
<div style="position: absolute; right: 0; top: 0; width: 50%; display: flex; flex-direction: column; align-items: center; gap: 5px"><span class="lab acc">Calamity+</span><span class="acc" style="display: block; width: 72%; height: 1px; background: currentColor; opacity: .7"></span></div>
<div aria-hidden="true" class="acc" style="position: absolute; left: 12.5%; width: 25%; top: 50px; border-top: 1.5px solid currentColor"></div>
<div aria-hidden="true" class="acc" style="position: absolute; left: 37.5%; width: 50%; top: 50px; border-top: 1.5px dashed currentColor"></div>
<div style="position: relative; display: grid; grid-template-columns: repeat(4, minmax(0, 1fr))">
{''.join(cells)}
</div>
</div>'''


def a_maison():
    t = 'jour'
    sheet = f'''<section class="sheet" aria-label="Calamity+">
{close(top=52)}
{head('maison', 'Ta première maison est debout', 'Le village est à toi, gratuit, pour toujours.')}
{path(['here', 'free', 'lock', 'lock'])}
<p class="cp" style="text-align: center">Calamity+ ouvre la Ville et l’Empire : villas, marbre et palais.</p>
<div style="display: flex; flex-direction: column; gap: 8px">
{plan_row('Annuel', '29,99 €', 'par an', on=True)}
{plan_row('À vie', '69,99 €', 'une seule fois')}
</div>
<button class="prim"><b>Prendre Calamity+</b></button>
<button class="sec">Continuer gratuitement</button>
<p class="legal">L’annuel se renouvelle chaque année. Résiliable à tout moment dans Google Play.</p>
</section>'''
    return page('A. Maison debout', t, '\n'.join([city(t, .44, 112), sheet]))


def a_ville():
    t = 'nuit'
    sheet = f'''<section class="sheet" aria-label="Calamity+, 7 jours offerts">
{close(top=52)}
{head('palier', 'Ta cité devient une Ville', '−1 h 10 de scroll par jour depuis ton arrivée.')}
{path(['done', 'done', 'here', 'lock'])}
<div style="display: flex; flex-direction: column; gap: 8px">
{plan_row('Annuel', '29,99 €', 'par an', on=True, badge='7 jours offerts')}
{plan_row('Mensuel', '4,99 €', 'par mois')}
{plan_row('À vie', '69,99 €', 'une seule fois')}
</div>
<button class="prim"><b>Essayer 7 jours</b><i>Puis 29,99 € par an</i></button>
<button class="sec">Plus tard</button>
<p class="legal">Gratuit jusqu’au 16 décembre, on te prévient 2 jours avant.<br>Résiliable à tout moment dans Google Play.</p>
</section>'''
    return page('A. Seuil de la Ville', t, '\n'.join([city(t, .44, 106), sheet]))

# ---------- B. La cité en grand ----------


def ghost(x, y, w, h, label, roof=False):
    """Un bâtiment à venir, dessiné en pointillés dorés sur le sable (vue isométrique), et son nom dessous."""
    q = w / 4
    top = f'M{x - w / 2:.0f} {y - h:.0f}L{x:.0f} {y - h - q:.0f}L{x + w / 2:.0f} {y - h:.0f}L{x:.0f} {y - h + q:.0f}Z'
    walls = (f'M{x - w / 2:.0f} {y - h:.0f}V{y:.0f}L{x:.0f} {y + q:.0f}L{x + w / 2:.0f} {y:.0f}V{y - h:.0f}'
             f'M{x:.0f} {y - h + q:.0f}V{y + q:.0f}')
    r = (f'M{x - w / 2:.0f} {y - h:.0f}L{x - w / 4:.0f} {y - h - q * 1.9:.0f}L{x + w / 4:.0f} {y - h - q * 2.4:.0f}L{x + w / 2:.0f} {y - h:.0f}'
         if roof else '')
    return f'''<svg aria-hidden="true" width="390" height="844" viewBox="0 0 390 844" style="position: absolute; left: 0; top: 0; overflow: visible">
<path d="{top}{walls}{r}" fill="rgba(234,185,122,.10)" stroke="#E8B56E" stroke-width="1.4" stroke-dasharray="4 3" stroke-linejoin="round"></path>
</svg>
<span class="lab h acc" style="position: absolute; left: {x - 60:.0f}px; top: {y + q + 6:.0f}px; width: 120px; text-align: center">{label}</span>'''


def b_maison():
    t = 'jour'
    top = f'''<div style="position: absolute; left: 24px; right: 24px; top: 70px; display: flex; flex-direction: column; align-items: center; gap: 8px; text-align: center">
<p class="lab h acc">Ta première maison est debout</p>
<h1 class="ttl h">Voici ce qu’elle peut devenir.</h1>
</div>'''
    bottom = f'''<div style="position: absolute; left: 20px; right: 20px; bottom: 26px; display: flex; flex-direction: column; gap: 12px">
<p class="cp h" style="text-align: center">Le village reste gratuit. Calamity+ ouvre la Ville et l’Empire.</p>
<button class="prim"><b>Prendre Calamity+</b><i>29,99 € par an, ou 69,99 € à vie</i></button>
<button class="sec">Continuer gratuitement</button>
<p class="legal h">L’annuel se renouvelle chaque année. Résiliable à tout moment dans Google Play.</p>
</div>'''
    return page('B. Maison debout', t, '\n'.join([
        city(t, top=-120), scrim(t, .7, .96, 26, 66),
        ghost(330, 520, 58, 26, 'Villa', roof=True), ghost(52, 520, 62, 34, 'Palais'),
        top, close(top=48, right=20, on_city=True), bottom]))


def b_ville():
    t = 'nuit'
    top = f'''<div style="position: absolute; left: 24px; right: 24px; top: 76px; display: flex; flex-direction: column; align-items: center; gap: 2px; text-align: center">
<p class="lab h acc">Ta cité devient une Ville</p>
<p class="big h" style="margin-top: 8px">−1 h 10</p>
<p class="cp h">de scroll par jour depuis ton arrivée</p>
</div>'''
    bottom = f'''<div style="position: absolute; left: 20px; right: 20px; bottom: 26px; display: flex; flex-direction: column; align-items: center; gap: 12px">
<span class="badge">7 jours offerts</span>
<div style="display: flex; gap: 10px; width: 100%">
<button class="sec" style="width: 120px; height: 56px; border-radius: 28px; flex: none">Plus tard</button>
<button class="prim" style="flex: 1"><b>Essayer 7 jours</b><i>Puis 29,99 € par an</i></button>
</div>
<button class="card" style="height: 36px; padding: 0 16px; border-radius: 18px; font-size: 13px">Autres formules : 4,99 € par mois, 69,99 € à vie</button>
<p class="legal h">Gratuit jusqu’au 16 décembre, on te prévient 2 jours avant. Résiliable à tout moment dans Google Play.</p>
</div>'''
    return page('B. Seuil de la Ville', t, '\n'.join([
        city(t, top=-90), scrim(t, .6, .97, 30, 62),
        ghost(345, 575, 56, 26, 'Villa', roof=True), ghost(50, 585, 60, 30, 'Palais'),
        top, close(top=48, right=20, on_city=True), bottom]))

# ---------- C. Tout est clair ----------


def c_maison():
    t = 'jour'
    free = ['Tes applis, ta limite', 'Le focus qui bloque', 'Les réparations', 'La tour, sans fin', 'Village et Bourg']
    plus = [('La Ville', ''), ('L’Empire', ''), ('Villas et palais', ''), ('Les joyaux', 'bientôt'), ('Les thèmes', 'bientôt')]
    lf = ''.join(f'<li class="cp" style="display: flex; gap: 7px; align-items: center">{ic("coche", 14, "ic g")}{x}</li>' for x in free)
    lp = ''.join(f'<li class="cp" style="display: flex; gap: 7px; align-items: center">{ic("plus", 14)}{x}'
                 + (f'<span class="dim" style="font-size: 11px; margin-left: 4px">{b}</span>' if b else '') + '</li>' for x, b in plus)
    ul = 'style="list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; gap: 6px"'
    sheet = f'''<section class="sheet" aria-label="Calamity+">
{close(top=52)}
<div style="display: flex; flex-direction: column; align-items: center; gap: 4px; text-align: center; padding: 0 44px">
<p class="lab acc">Calamity+</p>
<h1 class="ttl">Ta maison est debout. La suite ?</h1>
</div>
<div class="card" style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px; padding: 16px 14px">
<div style="display: flex; flex-direction: column; gap: 10px"><p class="lab dim" style="padding-left: 0">Gratuit</p><ul {ul}>{lf}</ul></div>
<div style="display: flex; flex-direction: column; gap: 10px"><p class="lab acc" style="padding-left: 0">Calamity+</p><ul {ul}>{lp}</ul></div>
</div>
<div style="display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 10px">
<button class="card on" aria-pressed="true" style="display: flex; flex-direction: column; align-items: center; gap: 2px; padding: 12px 8px"><span class="lab acc">Annuel</span><span class="val">29,99 €</span><span class="cp dim">par an</span></button>
<button class="card" aria-pressed="false" style="display: flex; flex-direction: column; align-items: center; gap: 2px; padding: 12px 8px"><span class="lab dim">À vie</span><span class="val">69,99 €</span><span class="cp dim">une seule fois</span></button>
</div>
<button class="prim"><b>Prendre Calamity+</b></button>
<button class="sec">Continuer gratuitement</button>
<p class="legal">L’annuel se renouvelle chaque année. Résiliable à tout moment dans Google Play.</p>
</section>'''
    return page('C. Maison debout', t, '\n'.join([city(t, .42, 110), sheet]))


def c_ville():
    t = 'nuit'
    stats = [('temps', '−1 h 10', 'de scroll par jour'), ('maison', '9', 'bâtiments'), ('menace', '4', 'calamités surmontées')]
    st = ''.join(f'<div style="display: flex; flex-direction: column; align-items: center; gap: 3px; text-align: center">{ic(i, 20)}'
                 f'<span class="ttl">{v}</span><span class="cp dim" style="font-size: 12px; line-height: 15px">{l}</span></div>' for i, v, l in stats)
    steps = [('full', 'coche', 'Aujourd’hui', 'La Ville et tout Calamity+ s’ouvrent'),
             ('p', 'cloche', '14 décembre', 'Une notification te prévient'),
             ('p', 'carte', '16 décembre', '29,99 € pour un an, sauf résiliation')]
    tl = ''.join(f'''<li style="position: relative; display: flex; gap: 12px; align-items: flex-start; padding-bottom: {0 if k == 2 else 12}px">
{'' if k == 2 else '<span aria-hidden="true" class="acc" style="position: absolute; left: 14px; top: 30px; bottom: 0; border-left: 1.5px solid currentColor; opacity: .5"></span>'}
<span class="ring {r}" style="width: 30px; height: 30px">{ic(i, 15, "ic on" if r == "full" else "ic")}</span>
<span style="display: flex; flex-direction: column; padding-top: 1px"><span class="hd">{d}</span><span class="cp dim">{x}</span></span></li>''' for k, (r, i, d, x) in enumerate(steps))
    ch = [('Annuel', '29,99 €', True), ('Mensuel', '4,99 €', False), ('À vie', '69,99 €', False)]
    cho = ''.join(f'<button class="card{" on" if on else ""}" aria-pressed="{"true" if on else "false"}" style="display: flex; flex-direction: column; align-items: center; justify-content: center; height: 56px; border-radius: 22px">'
                  f'<span class="hd">{n}</span><span class="cp dim">{p}</span></button>' for n, p, on in ch)
    sheet = f'''<section class="sheet" aria-label="Ton bilan et Calamity+">
{close(top=52)}
<div style="display: flex; flex-direction: column; align-items: center; gap: 4px; text-align: center; padding: 0 40px">
<p class="lab acc">Ton bilan</p>
<h1 class="ttl">Ta cité devient une Ville</h1>
</div>
<div class="card" style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 6px; padding: 14px 8px">{st}</div>
<div class="card" style="padding: 14px 16px"><p class="lab acc" style="padding-left: 0; margin-bottom: 12px">7 jours offerts, sans surprise</p><ol style="list-style: none; margin: 0; padding: 0">{tl}</ol></div>
<div style="display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 8px">{cho}</div>
<button class="prim"><b>Essayer 7 jours</b></button>
<button class="sec">Plus tard</button>
<p class="legal">Résiliable à tout moment dans Google Play.</p>
</section>'''
    return page('C. Seuil de la Ville', t, '\n'.join([city(t, .36, 80), sheet]))

# ---------- Les titres ----------


VARIANTES = [
    ('La maison debout', [
        ('Ta première maison est debout.', 'Le village est à toi, gratuit, pour toujours.', True),
        ('Ta cité commence ici.', 'Gratuite jusqu’au Bourg. Calamity+ ouvre la suite.', False),
        ('Jusqu’où ira ta tour ?', 'Elle monte gratuitement. La Ville et l’Empire viennent avec Calamity+.', False)]),
    ('Le seuil de la Ville', [
        ('Ta cité devient une Ville.', 'Essaie Calamity+ 7 jours pour la bâtir.', False),
        ('−1 h 10 de scroll par jour.', 'Ta cité le montre : elle devient une Ville.', True),
        ('La Ville t’attend.', 'Villas, marbre, palais : 7 jours offerts pour commencer.', False)]),
]


def textes():
    blocks = []
    for moment, vs in VARIANTES:
        rows = ''.join(f'''<div style="display: flex; gap: 16px; align-items: flex-start; padding: 16px 18px; border-radius: 16px; background: {'#F6E9D2' if pick else '#FFFFFF'}; border: 1px solid {'#A8691E' if pick else '#E4D8C6'}">
<span style="font-size: 15px; line-height: 22px; color: #8A6A44; width: 18px; flex: none">{k}</span>
<div style="display: flex; flex-direction: column; gap: 4px; flex: 1"><p style="margin: 0; font-size: 21px; line-height: 28px; color: #2E2216">{a}</p><p style="margin: 0; font-size: 14px; line-height: 20px; color: #5E4E3B">{b}</p></div>
{'<span style="font-size: 11px; line-height: 22px; letter-spacing: .16em; text-transform: uppercase; color: #8A5A22; font-weight: 500; flex: none">Mon choix</span>' if pick else ''}
</div>''' for k, (a, b, pick) in enumerate(vs, 1))
        blocks.append(f'<section style="display: flex; flex-direction: column; gap: 10px"><h2 style="margin: 0; font-size: 13px; letter-spacing: .2em; text-transform: uppercase; color: #8A5A22; font-weight: 500">{moment}</h2>{rows}</section>')
    body = f'''<div style="width: 760px; box-sizing: border-box; padding: 40px; display: flex; flex-direction: column; gap: 28px; background: #F3EFE9; color: #2E2216; font-family: Jost, system-ui, sans-serif">
<header style="display: flex; flex-direction: column; gap: 6px"><h1 style="margin: 0; font-size: 30px; line-height: 38px; font-weight: 500">Les titres, trois variantes par moment</h1>
<p style="margin: 0; font-size: 15px; line-height: 22px; color: #5E4E3B">Le titre et la ligne dessous, à poser dans la proposition choisie. Au seuil de la Ville, le chiffre vient du vrai historique de la personne.</p></header>
{''.join(blocks)}
</div>'''
    return f'''<!doctype html>
<html lang="fr">
<head>
<meta charset="utf-8">
<title>Les titres</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link href="https://fonts.googleapis.com/css2?family=Jost:wght@300;400;500&amp;display=swap" rel="stylesheet">
<style>
body{{margin:0}}
</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":760,"height":900}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
'''


ROWS = [
    ('a', 'A · Le chemin des paliers', [('Main.dc.html', 'A · Maison debout (jour)', a_maison), ('A-Ville.dc.html', 'A · Seuil de la Ville (nuit)', a_ville)]),
    ('b', 'B · La cité en grand', [('B-Maison.dc.html', 'B · Maison debout (jour)', b_maison), ('B-Ville.dc.html', 'B · Seuil de la Ville (nuit)', b_ville)]),
    ('c', 'C · Tout est clair', [('C-Maison.dc.html', 'C · Maison debout (jour)', c_maison), ('C-Ville.dc.html', 'C · Seuil de la Ville (nuit)', c_ville)]),
]

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    boards, order, notes = {}, [], {}
    for i, (k, nom, items) in enumerate(ROWS):
        y = 300 + 1300 * i
        notes[f'titre-{k}'] = {'x': 0, 'y': y - 270, 'text': nom, 'kind': 'title1', 'maxW': 860}
        for j, (f, titre, fn) in enumerate(items):
            with open(os.path.join(OUT, f), 'w', encoding='utf-8', newline='\n') as fh:
                fh.write(fn())
            boards[f] = {'x': 470 * j, 'y': y, 'w': 390, 'h': 844, 'title': titre}
            order.append(f)
    with open(os.path.join(OUT, 'Textes.dc.html'), 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(textes())
    boards['Textes.dc.html'] = {'x': 1000, 'y': 300, 'w': 760, 'h': 900, 'title': 'Les titres'}
    order.append('Textes.dc.html')
    notes['contexte'] = {'x': 1000, 'y': 1320, 'w': 520, 'size': 'm', 'fill': 'orange',
                         'text': 'Deux moments de vente. La maison debout (jour) : achat direct, pas d’essai, « Continuer gratuitement » aussi visible que l’offre. '
                                 'Le seuil de la Ville (nuit) : 7 jours offerts sur l’annuel. Les trois propositions restent dans le kit « Ligne et cadran » : '
                                 'elles changent l’idée et la mise en page, pas le style. Chiffres du bilan et dates : exemples.'}
    canvas = {'v': 3, 'createdOnFiles': {'v': 1, 'at': '2026-12-09T12:00:00Z'}, 'title': 'Calamity : écrans de vente, 3 propositions',
              'launch': {'view': 'canvas'}, 'pages': [], 'boards': boards, 'order': order, 'notes': notes, 'designSystems': []}
    with open(os.path.join(OUT, 'canvas.json'), 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(canvas, fh, ensure_ascii=False, indent=2)
    print(order)
