"""Les cités des images du site et du store : des parties jouées par le bot sur les vraies règles (Thomas, Sophie),
prises à un jour donné, sans les étiquettes de l'interface.

1. Écrire les parties (depuis app/) :
   CITES_DAYS=2,3,4,5,7,10,14,21,30,45,60,90,120,180,270,365 WRITE_CITIES=<RENDUS_DIR>/cites \
     npx vitest run src/city/__tests__/cites.test.ts
2. python tools/rendus/cites.py
"""
from lib import clean

# nom, partie, ce qu'on change
CITES = [
    ('debut', 'thomas-j003', {}),                                            # le village de l'étage 3
    ('rise', 'thomas-j010', dict(floors=8, embellish=2, floorSite=0.5)),     # la jeune cité, tour basse pour tenir dans l'image
    ('jour', 'sophie-j030', {}),                                             # la cité moyenne (26 étages, villas)
    ('nuit', 'sophie-j030', {}),                                             # la même, pour la nuit et la frappe
    ('haut', 'thomas-j120', {}),                                             # une haute tour, son sommet en chantier
]

if __name__ == '__main__':
    for nom, partie, over in CITES:
        print(nom, clean(partie, out=nom, **over))
