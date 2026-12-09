import { Stack } from 'expo-router';
import * as SplashScreen from 'expo-splash-screen';
import { StatusBar } from 'expo-status-bar';
import { Jost_300Light, Jost_400Regular, Jost_500Medium, Jost_600SemiBold, useFonts } from '@expo-google-fonts/jost';
import { ThemeContext, colors, useDayNight } from '@/ui/theme';
import { startLang } from '@/i18n/device';

// Le splash natif (la tour dorée sur la nuit, app.json) reste jusqu'à ce que l'écran de chargement, identique,
// soit à l'écran : c'est lui qui le retire (ui/LoadingView.tsx).
void SplashScreen.preventAutoHideAsync();
// La langue du téléphone, avant le premier écran : français s'il est en français, anglais sinon (src/i18n).
startLang();

export default function RootLayout() {
  // Jost, la police de la maquette retenue. Si elle ne se charge pas, on continue avec celle du système.
  const [loaded, failed] = useFonts({ Jost_300Light, Jost_400Regular, Jost_500Medium, Jost_600SemiBold });
  // Jour ou nuit, comme le ciel de la cité.
  const palette = useDayNight();
  if (!loaded && !failed) return null;
  return (
    <ThemeContext.Provider value={palette}>
      <StatusBar style={palette.dark ? 'light' : 'dark'} />
      <Stack screenOptions={{ headerShown: false, contentStyle: { backgroundColor: colors.night } }} />
    </ThemeContext.Provider>
  );
}
