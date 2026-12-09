// La langue et l'heure du téléphone (expo-localization), lues au démarrage et à chaque retour dans l'appli :
// Android ne redémarre pas l'appli quand on change de langue. Appelé une fois, par src/app/_layout.tsx.

import { AppState } from 'react-native';
import { getCalendars, getLocales } from 'expo-localization';
import { pickLang, setLang } from './index';

function read(): void {
  try {
    setLang(pickLang(getLocales().map((l) => l.languageCode)), getCalendars()[0]?.uses24hourClock ?? false);
  } catch (e) {
    console.warn('Langue du téléphone illisible', e);
  }
}

let started = false;

export function startLang(): void {
  if (started) return;
  started = true;
  read();
  AppState.addEventListener('change', (s) => {
    if (s === 'active') read();
  });
}
