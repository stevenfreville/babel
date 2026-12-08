"""Accorde la texture d'un modèle (game/models/*.png) à la palette de la cité, dans l'espace Lab.

Steven, 8 décembre : « il faut revoir l'harmonie des couleurs entre les maisons, le bois... des choses trop
saturées, d'autres pas assez ». Il a choisi de retoucher les textures elles-mêmes. Ce script le fait sans
repasser par Blender ni Meshy, et chaque réglage est écrit dans PALETTE ci-dessous pour qu'on puisse le
refaire ou le défaire (les originaux restent dans git).

  python tools/harmonize_texture.py              tout ce qui est dans PALETTE
  python tools/harmonize_texture.py villa_villa  une seule texture

Réglages par texture :
  chroma  : multiplie la saturation (Lab a, b) ; < 1 éteint, > 1 ravive.
  light   : multiplie la clarté L.
  warm    : (da, db) ajoutés à a et b, pondérés par la clarté : réchauffe un blanc froid (le marbre).
  hues    : [(de, à, chroma)] : n'éteint que les teintes dans cet intervalle (degrés), pour un accent
            (les portes bleues, les palmes) sans toucher au reste ; passage doux sur 15°.
Le script part de la texture d'origine, telle que Meshy l'a livrée, gardée dans git au commit BASE (juste avant
la première retouche) : on peut changer un réglage et le relancer, les retouches ne s'additionnent pas.
Une texture arrivée après BASE part du fichier du disque : l'ajouter à PALETTE une seule fois.
Ensuite : Godot --headless --path game --import, puis une capture (res://kingdom.tscn -- --kshots=<dossier>).
"""
import io
import os
import subprocess
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODELS = os.path.join(ROOT, "game", "models")
# Le dernier commit avant la première retouche (8 décembre) : les textures telles que Meshy les a livrées.
BASE = "991ace9"

# Mesures sur la capture de jour (Lab, saturation C) avant retouche : murs de terre 27 à 32, sable 40,
# piles de planches et de briques 43 à 52, portes bleues 20 (mais seules teintes froides), marbre 12.
# Cible : terre et bois autour de 28 à 32, briques un peu plus vives mais pas rouges, marbre ivoire chaud.
PALETTE = {
    # La maison de brique ressortait rouge vif à côté des maisons de terre.
    "maison-brique_maison_brique": {"chroma": 0.72, "light": 1.04},
    # Sa ruine : déjà accordée au commit BASE (991ace9 : chroma 0,72, clarté 1,04), rien de plus.
    "ruine-brique_ruine_brique": {},
    # Les cages et échafaudages de bois tiraient sur le rouge saturé.
    "chantier_chantier": {"chroma": 0.7, "light": 1.05},
    "echafaudage_echafaudage": {"chroma": 0.7, "light": 1.05},
    "tower_chantier": {"chroma": 0.75},
    # Portes et volets bleus : un accent, pas une tache. Le reste de la villa ne bouge pas.
    "villa_villa": {"hues": [(190, 300, 0.5)]},
    "maison-desert_maison_desert": {"hues": [(190, 300, 0.5)]},
    # Les palmes plus vertes que les buissons : vers le vert olive du décor.
    "palmier_palmier": {"hues": [(95, 170, 0.75)]},
    # Les planches de la scierie et les briques rouges du four : les piles les plus criardes de la cité.
    "scierie_scierie": {"chroma": 0.72},
    "four_four": {"hues": [(15, 60, 0.6)]},
    # Le marbre blanc froid jurait avec le sable : ivoire, un peu moins éclatant.
    "carriere_carriere": {"warm": (1.5, 6.0), "light": 0.97},
    # La bande bleue du toit tombé et la coupe dorée criaient encore à 0,5 : bleu à 0,3, or à 0,6.
    "ruine-marbre_ruine_marbre": {"warm": (1.5, 6.0), "light": 0.97, "hues": [(190, 300, 0.3), (80, 110, 0.6)]},
    "palais_palais": {"warm": (1.2, 5.0), "light": 0.98, "hues": [(190, 300, 0.3)]},  # bandeau bleu éteint comme sur sa ruine
}

_M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
_W = np.array([0.95047, 1.0, 1.08883])


def to_lab(rgb):
    c = np.where(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055) ** 2.4)
    xyz = c @ _M.T / _W
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def to_rgb(lab):
    fy = (lab[..., 0] + 16) / 116
    fx = fy + lab[..., 1] / 500
    fz = fy - lab[..., 2] / 200
    f = np.stack([fx, fy, fz], -1)
    xyz = np.where(f ** 3 > 0.008856, f ** 3, (f - 16 / 116) / 7.787) * _W
    c = xyz @ np.linalg.inv(_M).T
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def original(name):
    """La texture d'origine au commit BASE ; le fichier du disque si elle n'y était pas encore."""
    r = subprocess.run(["git", "show", f"{BASE}:game/models/{name}.png"], cwd=ROOT, capture_output=True)
    return io.BytesIO(r.stdout) if r.returncode == 0 else os.path.join(MODELS, name + ".png")


def harmonize(name, chroma=1.0, light=1.0, warm=(0.0, 0.0), hues=()):
    path = os.path.join(MODELS, name + ".png")
    im = Image.open(original(name))
    mode = im.mode
    rgb = np.asarray(im.convert("RGB")).astype(np.float64) / 255.0
    lab = to_lab(rgb)
    k = np.full(lab.shape[:2], chroma)
    h = np.degrees(np.arctan2(lab[..., 2], lab[..., 1])) % 360
    for lo, hi, c in hues:
        # 1 dans l'intervalle, 0 à 15° au-delà de ses bords.
        inside = np.clip(np.minimum(h - (lo - 15), (hi + 15) - h) / 15, 0, 1)
        k = k * (1 + (c - 1) * inside)
    lab[..., 1] *= k
    lab[..., 2] *= k
    lab[..., 0] = np.clip(lab[..., 0] * light, 0, 100)
    lit = np.clip(lab[..., 0] / 100, 0, 1)
    lab[..., 1] += warm[0] * lit
    lab[..., 2] += warm[1] * lit
    out = Image.fromarray((to_rgb(lab) * 255 + 0.5).astype(np.uint8))
    if mode == "RGBA":
        out.putalpha(im.getchannel("A"))
    out.save(path)
    print(f"{name:32s} chroma {chroma} light {light} warm {warm} hues {list(hues)}")


def main():
    names = sys.argv[1:] or list(PALETTE)
    for n in names:
        harmonize(n, **PALETTE[n])


if __name__ == "__main__":
    main()
