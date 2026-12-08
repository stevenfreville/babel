// La bande de cité que l'interface laisse visible : du bas du bloc du haut au haut du bloc du bas.
// Godot y cadre la tour (cityHome) ou la zone de pose (showPlacement).

import { useEffect, useState } from 'react';
import type { LayoutChangeEvent } from 'react-native';
import type { Band } from '@/city/godot';

/** Les trois onLayout à poser : l'écran entier, le bloc du haut et le bloc du bas (enfants directs de l'écran). */
export function useBand(onBand?: (band: Band) => void) {
  const [rootH, setRootH] = useState(0);
  const [top, setTop] = useState(0);
  const [bottomTop, setBottomTop] = useState(0);
  useEffect(() => {
    if (onBand && rootH > 0 && top > 0 && bottomTop > 0) onBand({ top, bottom: rootH - bottomTop });
  }, [rootH, top, bottomTop, onBand]);
  return {
    onRoot: (e: LayoutChangeEvent) => setRootH(e.nativeEvent.layout.height),
    onTop: (e: LayoutChangeEvent) => setTop(e.nativeEvent.layout.y + e.nativeEvent.layout.height),
    onBottom: (e: LayoutChangeEvent) => setBottomTop(e.nativeEvent.layout.y),
  };
}
