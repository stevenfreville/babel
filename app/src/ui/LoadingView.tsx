// L'écran de chargement : la nuit, la tour au trait doré, « Calamity ». Il couvre la cité et l'interface
// tant que Godot démarre et dessine le royaume, puis s'efface en fondu sur la cité.
// Il prend la suite du splash natif (app.json) : même fond, même image de la tour (assets/splash-tour.png),
// à la même taille et au même endroit, pour que le passage ne se voie pas. La tour ne change pas : seule sa
// lueur (assets/splash-tour-glow.png) s'allume doucement, puis le nom apparaît dessous.
// Les deux images sortent de scripts/splash-tour.py.

import { useEffect, useState } from 'react';
import { Animated, Easing, Image, StyleSheet } from 'react-native';
import * as SplashScreen from 'expo-splash-screen';
import { StatusBar } from 'expo-status-bar';
import { T } from './kit';
import { NIGHT, ThemeContext, colors, space } from './theme';

/** La taille de la tour, en dp : celle du splash natif (imageWidth dans app.json). */
const TOWER = 150;

/** La durée du fondu vers la cité. */
const FADE_MS = 700;

const towerImage = require('../../assets/splash-tour.png');
const glowImage = require('../../assets/splash-tour-glow.png');

/**
 * `done` : la cité est prête, l'écran s'efface. `onGone` : il a fini de s'effacer (on peut le retirer).
 * Toujours de nuit, comme le splash natif, quelle que soit l'heure.
 */
export function LoadingView({ done, onGone }: { done: boolean; onGone: () => void }) {
  const [fade] = useState(() => new Animated.Value(1));
  const [glow] = useState(() => new Animated.Value(0));
  const [name] = useState(() => new Animated.Value(0));

  // La lueur respire, le nom vient après un temps.
  useEffect(() => {
    const breathe = Animated.loop(Animated.sequence([
      Animated.timing(glow, { toValue: 1, duration: 1600, easing: Easing.inOut(Easing.sin), useNativeDriver: true }),
      Animated.timing(glow, { toValue: 0.2, duration: 1600, easing: Easing.inOut(Easing.sin), useNativeDriver: true }),
    ]));
    breathe.start();
    Animated.timing(name, { toValue: 1, duration: 900, delay: 350, easing: Easing.out(Easing.quad), useNativeDriver: true }).start();
    return () => breathe.stop();
  }, [glow, name]);

  useEffect(() => {
    if (!done) return;
    Animated.timing(fade, { toValue: 0, duration: FADE_MS, easing: Easing.inOut(Easing.quad), useNativeDriver: true })
      .start(({ finished }) => { if (finished) onGone(); });
  }, [done, fade, onGone]);

  // En s'effaçant, la tour grandit un peu : on passe à travers, vers la cité.
  const scale = fade.interpolate({ inputRange: [0, 1], outputRange: [1.12, 1] });
  return (
    <ThemeContext.Provider value={NIGHT}>
      {!done && <StatusBar style="light" />}
      {/* Posé à l'écran, il prend la place du splash natif, qui lui ressemble trait pour trait. */}
      <Animated.View
        style={[styles.root, { opacity: fade }]} pointerEvents={done ? 'none' : 'auto'} onLayout={() => SplashScreen.hide()}
      >
        <Animated.View style={[styles.tower, { transform: [{ scale }] }]}>
          {/* La lueur qui s'allume : un halo large et flou sous la tour, qui respire. */}
          <Animated.Image source={glowImage} style={[styles.image, { opacity: glow }]} />
          <Image source={towerImage} style={styles.image} />
        </Animated.View>
        <Animated.View style={[styles.name, { opacity: name }]}>
          <T v="title" center style={styles.nameText}>CALAMITY</T>
        </Animated.View>
      </Animated.View>
    </ThemeContext.Provider>
  );
}

const styles = StyleSheet.create({
  // Au centre exact de l'écran, comme l'icône du splash natif.
  root: { ...StyleSheet.absoluteFill, backgroundColor: colors.night, alignItems: 'center', justifyContent: 'center' },
  tower: { width: TOWER, height: TOWER },
  image: { position: 'absolute', width: TOWER, height: TOWER },
  // Sous la tour sans la décaler : posé en absolu, le centre de l'écran reste celui de la tour.
  name: { position: 'absolute', left: 0, right: 0, top: '50%', marginTop: TOWER / 2 + space.lg },
  nameText: { letterSpacing: 6, paddingLeft: 6 },
});
