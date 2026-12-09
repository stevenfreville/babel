# T6 : prépare les images de l'animatique (art/video/animatic/assets/) à partir des vraies sources :
# rendus Godot 16:9 de la cité simulée thomas-proche (tools/cite-sim, jamais la cité de Steven), rendus avec la
# copie de game/ du scratchpad (voir scripts.md, « Les images ») et captures de l'appli en anglais sur l'émulateur.
# Les morceaux d'interface sont découpés tels quels dans les captures (aucun texte redessiné), bords fondus.
# Usage : python art/video/prep_assets.py
import pathlib
from PIL import Image, ImageDraw, ImageFilter

ICI = pathlib.Path(__file__).parent
OUT = ICI / 'animatic' / 'assets'
SC = pathlib.Path('C:/Users/Steven-PC/AppData/Local/Temp/claude/s/814774549718/scratchpad')
R = SC / 't6' / 'renders'   # rendus Godot 1920x1080 (t6/render_video.sh)
EMU = SC / 'emu'            # captures de l'émulateur 1080x2400 (T3)
STORE = ICI.parent / 'store' / 'final' / 'src'

SCENES = {
    'hook': R / 'sim-j365/jour.png',
    'crew-a': R / 'crew-j030/etage-jour-0.png',
    'crew-b': R / 'crew-j030/etage-jour-1.png',
    'climb-1': R / 'sim-j001/jour.png',
    'climb-2': R / 'sim-j007/jour.png',
    'climb-3': R / 'sim-j030/jour.png',
    'climb-4': R / 'sim-j090/jour.png',
    'climb-5': R / 'sim-j365/jour.png',
    'mass-1': R / 'phases-j030/jour-1-ombre.png',
    'mass-2': R / 'phases-j030/jour-2-approche.png',
    'mass-3': R / 'phases-j030/jour-3-presage.png',
    'fire-1': R / 'strikes-j030/nuit-fire-3.0.png',
    'fire-2': R / 'strikes-j030/nuit-fire-4.4.png',
    'fire-3': R / 'strikes-j030/nuit-fire-4.8.png',
    'fire-4': R / 'strikes-j030/nuit-fire-5.8.png',
    'morning': R / 'sim-j030/pres.png',
    'night': R / 'sim-j365/nuit.png',
}

# Morceaux d'interface : (capture, boîte gauche-haut-droite-bas en pixels de la capture 1080 x 2400)
UI = {
    'ui-focus': ('focus1.png', (120, 70, 960, 430)),        # Focus in progress · until 7:19 PM / Floor 11 / 3 apps blocked
    'ui-start': ('build2.png', (0, 1700, 1080, 2330)),      # Floor 11, durée du focus, START FOCUS · Blocks your apps
    'ui-threat75': ('t75a.png', (20, 70, 240, 270)),        # la Menace à 75
    'ui-threat100': ('omen10.png', (20, 70, 240, 270)),     # la Menace à 100
    'ui-coming': ('omen10.png', (250, 395, 885, 545)),      # A calamity is coming · 10
    'ui-card': ('morn-6.png', (40, 1400, 1040, 2140)),      # Rain of fire, Yesterday, 3 strikes, REBUILD
    'ui-replay': ('morn-6.png', (140, 330, 990, 1300)),     # la tour perd son étage dans le rejeu du matin
}


def feather(im, r):
    """Bords fondus sur r pixels (masque arrondi flouté), pour poser un morceau d'écran sur le voile."""
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((r, r, im.width - r, im.height - r), radius=r * 2, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(r / 2))
    out = im.convert('RGBA')
    out.putalpha(m)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, src in SCENES.items():
        im = Image.open(src).convert('RGB')
        assert im.size == (1920, 1080), (src, im.size)
        im.save(OUT / f'{name}.jpg', quality=86)
    # La fin : la scène de la bannière du store (même cité, même lumière), recadrée en 16:9.
    wide = Image.open(STORE / 'wide-day.jpg').convert('RGB')
    w = round(wide.height * 16 / 9)
    x = (wide.width - w) // 2 + 60
    wide.crop((x, 0, x + w, wide.height)).resize((1920, 1080), Image.LANCZOS).save(OUT / 'end.jpg', quality=86)
    for name, (cap, box) in UI.items():
        im = Image.open(EMU / cap).convert('RGB').crop(box)
        feather(im, 28 if name != 'ui-replay' else 60).save(OUT / f'{name}.png')
    print('ok', len(list(OUT.iterdir())), 'fichiers')


if __name__ == '__main__':
    main()
