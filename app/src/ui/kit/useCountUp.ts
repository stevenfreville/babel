// Un chiffre qui défile jusqu'à sa nouvelle valeur (Stat, Gauge).

import { useEffect, useRef, useState } from 'react';

/** Le temps que met un chiffre à monter jusqu'à sa nouvelle valeur. */
const COUNT_MS = 700;

/**
 * Un nombre entier qui monte (une ressource qui arrive) défile jusqu'à sa nouvelle valeur et ralentit en arrivant
 * (lot 5). Un nombre qui baisse, ou un texte, change tout de suite : une dépense n'a pas à se voir défiler.
 */
export function useCountUp(value: string | number): string | number {
  const [shown, setShown] = useState(value);
  const at = useRef(value);
  useEffect(() => {
    const from = at.current;
    if (typeof value !== 'number' || typeof from !== 'number' || !Number.isInteger(value) || !Number.isInteger(from)
      || value <= from) {
      at.current = value;
      setShown(value);
      return;
    }
    const t0 = Date.now();
    let frame = 0;
    const step = () => {
      const k = Math.min(1, (Date.now() - t0) / COUNT_MS);
      const n = Math.round(from + (value - from) * (1 - (1 - k) ** 3));
      at.current = n;
      setShown(n);
      if (k < 1) frame = requestAnimationFrame(step);
    };
    frame = requestAnimationFrame(step);
    return () => cancelAnimationFrame(frame);
  }, [value]);
  return shown;
}
