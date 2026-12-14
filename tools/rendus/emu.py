"""Piloter l'appli sur l'émulateur pour les captures du store : toucher un texte, attendre, capturer.

from emu import *      (ou : python -i tools/rendus/emu.py)
tap('Bâtir') ; shot('accueil') ; texts()

Toujours avec le numéro de série de l'émulateur : un vrai téléphone peut être branché en même temps, à une autre
session. Le paquet : celui du development build installé sur l'AVD (EMU_PKG).
"""
import os
import re
import subprocess
import time
import xml.etree.ElementTree as ET

SERIAL = os.environ.get('ANDROID_SERIAL', 'emulator-5554')
PKG = os.environ.get('EMU_PKG', 'app.calamity')
OUT = os.environ.get('EMU_OUT', 'C:/Users/Steven-PC/AppData/Local/Temp/claude/s/208393172344/scratchpad/emu')
ENV = dict(os.environ, MSYS_NO_PATHCONV='1')


def adb(*args, binary=False):
    r = subprocess.run(['adb', '-s', SERIAL, *args], capture_output=True, env=ENV)
    return r.stdout if binary else r.stdout.decode('utf-8', 'replace')


def sh(cmd):
    return adb('shell', cmd)


def nodes():
    """Les éléments à l'écran qui portent un texte : (texte, centre x, centre y, rectangle)."""
    sh('uiautomator dump /sdcard/ui.xml >/dev/null 2>&1')
    xml = adb('exec-out', 'cat', '/sdcard/ui.xml', binary=True)
    out = []
    try:
        root = ET.fromstring(xml)
    except ET.ParseError:
        return out
    for n in root.iter('node'):
        txt = n.get('text') or n.get('content-desc') or ''
        m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', n.get('bounds', ''))
        if txt and m:
            x0, y0, x1, y1 = map(int, m.groups())
            out.append((txt, (x0 + x1) // 2, (y0 + y1) // 2, (x0, y0, x1, y1)))
    return out


def texts():
    for t, x, y, _ in nodes():
        print(f'{x:5d} {y:5d}  {t[:90]}')


def find(text, nth=0, exact=False):
    hits = [n for n in nodes() if (n[0] == text if exact else text.lower() in n[0].lower())]
    return hits[nth] if len(hits) > nth else None


def tap(target, y=None, nth=0, exact=False, wait=0.8):
    """tap('Texte') ou tap(x, y)."""
    if isinstance(target, str):
        n = find(target, nth, exact)
        if not n:
            print('introuvable :', target)
            return False
        x, y = n[1], n[2]
    else:
        x = target
    sh(f'input tap {x} {y}')
    time.sleep(wait)
    return True


def swipe(x0, y0, x1, y1, ms=300, wait=0.6):
    sh(f'input swipe {x0} {y0} {x1} {y1} {ms}')
    time.sleep(wait)


def back(wait=0.6):
    sh('input keyevent 4')
    time.sleep(wait)


def shot(name, small=True):
    """Capture l'écran dans OUT/<name>.png (et une vignette .jpg à regarder)."""
    from PIL import Image
    os.makedirs(OUT, exist_ok=True)
    png = f'{OUT}/{name}.png'
    for essai in range(4):
        # La capture arrive parfois vide ou coupée (émulateur chargé) : on la reprend.
        open(png, 'wb').write(adb('exec-out', 'screencap', '-p', binary=True))
        try:
            im = Image.open(png).convert('RGB')
            break
        except OSError:
            time.sleep(2)
    else:
        raise SystemExit(f'capture impossible : {name}')
    if small:
        im.resize((im.width // 2, im.height // 2)).save(f'{OUT}/{name}.jpg', quality=85)
    return png


def put(local, name):
    """Pose un fichier dans files/ de l'appli (dossier privé : par /data/local/tmp et run-as)."""
    adb('push', local, f'/data/local/tmp/{name}')
    sh(f"cat /data/local/tmp/{name} | run-as {PKG} sh -c 'cat > files/{name}.tmp && mv files/{name}.tmp files/{name}'; rm -f /data/local/tmp/{name}")


def stop():
    sh(f'am force-stop {PKG}')


def start(wait=75):
    """Ouvre le development build droit sur Metro (port 8081 de l'ordinateur). La cité met environ une minute."""
    adb('reverse', 'tcp:8081', 'tcp:8081')
    url = 'calamity://?__expo_url=http%3A%2F%2Flocalhost%3A8081&__expo_disable_onboarding=1&__expo_disable_fab=1&__expo_disable_auto_launch=1'
    sh(f"am start -a android.intent.action.VIEW -d '{url}' {PKG}")
    time.sleep(wait)


def lang(code):
    """La langue de l'appli seule (Android 13+), sans toucher à celle du téléphone : 'en-US', 'fr-FR'."""
    sh(f'cmd locale set-app-locales {PKG} --locales {code}')
