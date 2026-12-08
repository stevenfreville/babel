// La hauteur du clavier quand il est ouvert (0 sinon). L'appli est bord à bord : Android ne rétrécit pas la fenêtre
// sous le clavier, il passe par-dessus. Le panneau (Sheet) se pose dessus en remontant d'autant, pour qu'on voie
// toujours le champ où l'on écrit (Ton avis, la recherche de Mes applis).

import { useEffect, useState } from 'react';
import { Keyboard } from 'react-native';

export function useKeyboardHeight(): number {
  const [h, setH] = useState(0);
  useEffect(() => {
    const show = Keyboard.addListener('keyboardDidShow', (e) => setH(e.endCoordinates.height));
    const hide = Keyboard.addListener('keyboardDidHide', () => setH(0));
    return () => {
      show.remove();
      hide.remove();
    };
  }, []);
  return h;
}
