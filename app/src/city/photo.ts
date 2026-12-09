// La photo de la cité pour l'écran verrouillé et le widget d'accueil (lot 6, choix C de Steven). Godot la
// prend à l'accueil, sans panneau, caméra au repos (rn_photo) : quand ce qui se voit a changé (un chantier
// fini, une calamité, le ciel que la Menace assombrit), et au plus tard toutes les 20 min appli ouverte (le
// jour qui tombe). Le natif la pose ensuite dans le widget et, si le réglage est allumé, sur l'écran
// verrouillé (CityPhoto.kt). Appli fermée, la photo ne change pas : c'est une image, pas une cité vivante.

import { useEffect } from 'react';
import { AppState } from 'react-native';
import { File, Paths } from 'expo-file-system';
import { cityPhotoChanged, photoAvailable } from '@/guard';
import { cityPhoto } from './godot';

/** la caméra a fini de glisser et la cité est dessinée */
const SETTLE_MS = 2500;
/** une photo plus vieille que ça est reprise même si rien n'a bougé : la lumière du jour change */
const STALE_MS = 20 * 60_000;
/** le temps que Godot écrive la photo avant que le natif la lise */
const WRITE_MS = 1500;

let lastKey = '';
let lastAt = 0;

const warn = (e: unknown) => console.warn('Photo de la cité non prise', e);

/** Là où Godot pose la photo : les fichiers de l'appli, là où le natif la cherche. */
function photoPath(): string {
  return decodeURI(new File(Paths.document, 'city.jpg').uri.replace(/^file:\/\//, ''));
}

/** Prend la photo maintenant (outils de test), puis la passe au natif. */
export function takeCityPhoto(): void {
  lastAt = Date.now();
  // Ratée (la cité pas encore chargée), elle sera reprise à la minute suivante.
  const retry = (e?: unknown) => {
    lastKey = '';
    if (e) warn(e);
  };
  cityPhoto(photoPath())
    .then((ok) => {
      if (ok) setTimeout(() => { cityPhotoChanged().catch(warn); }, WRITE_MS);
      else retry();
    })
    .catch(retry);
}

/**
 * `ready` : l'accueil est à l'écran, sans panneau, caméra au repos. `look` : ce qui se voit sur la cité
 * (son dessin et le ciel de la Menace) ; une photo est prise quand il change.
 */
export function useCityPhoto(ready: boolean, look: string): void {
  useEffect(() => {
    if (!photoAvailable || !ready) return;
    const shoot = () => {
      if (AppState.currentState !== 'active') return;
      if (look === lastKey && Date.now() - lastAt < STALE_MS) return;
      lastKey = look;
      takeCityPhoto();
    };
    const settle = setTimeout(shoot, SETTLE_MS);
    const every = setInterval(shoot, 60_000);
    return () => {
      clearTimeout(settle);
      clearInterval(every);
    };
  }, [ready, look]);
}
