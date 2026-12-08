import { Stack } from 'expo-router';
import * as SplashScreen from 'expo-splash-screen';
import { StatusBar } from 'expo-status-bar';
import {
  Quicksand_300Light, Quicksand_400Regular, Quicksand_500Medium, Quicksand_600SemiBold, Quicksand_700Bold, useFonts,
} from '@expo-google-fonts/quicksand';
import { ThemeContext, colors, useDayNight } from '@/ui/theme';

// Le splash natif (la tour dorée sur la nuit, app.json) reste jusqu'à ce que l'écran de chargement, identique,
// soit à l'écran : c'est lui qui le retire (ui/LoadingView.tsx).
void SplashScreen.preventAutoHideAsync();

export default function RootLayout() {
  // Quicksand, la police de la maquette. Si elle ne se charge pas, on continue avec celle du système.
  const [loaded, failed] = useFonts({
    Quicksand_300Light, Quicksand_400Regular, Quicksand_500Medium, Quicksand_600SemiBold, Quicksand_700Bold,
  });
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
