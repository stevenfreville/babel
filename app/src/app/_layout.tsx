import { Stack } from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import { Nunito_400Regular, Nunito_600SemiBold, Nunito_700Bold, Nunito_800ExtraBold, useFonts } from '@expo-google-fonts/nunito';
import { colors } from '@/ui/theme';

export default function RootLayout() {
  // Nunito, la police de la maquette. Si elle ne se charge pas, on continue avec celle du système.
  const [loaded, failed] = useFonts({ Nunito_400Regular, Nunito_600SemiBold, Nunito_700Bold, Nunito_800ExtraBold });
  if (!loaded && !failed) return null;
  return (
    <>
      <StatusBar style="light" />
      <Stack screenOptions={{ headerShown: false, contentStyle: { backgroundColor: colors.night } }} />
    </>
  );
}
