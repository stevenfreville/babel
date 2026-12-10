// Le verre de l'interface : chaque pilule, disque, badge ou panneau posé sur la cité donne son rectangle,
// et Godot floute la cité dessous (verre dépoli, tiltshift.gdshader). L'appli ne peut pas flouter la cité
// elle-même : sur Android, Godot dessine dans une surface à part que React Native ne voit pas.
// Les pièces du kit s'en servent toutes seules (useGlass) ; un écran n'a rien à faire, sauf couper le verre
// de ce qu'il cache sans le démonter (GlassOff).

import { createContext, createElement, type ReactNode, useCallback, useContext, useEffect, useId, useRef } from 'react';
import { Dimensions, type LayoutChangeEvent } from 'react-native';
import { cityGlass } from '@/city/godot';

/** Ce que l'évènement de mise en page donne de la vue : de quoi la situer dans la fenêtre. */
interface Measurable {
  measureInWindow: (cb: (x: number, y: number, w: number, h: number) => void) => void;
}

/** x, y, largeur, hauteur, rayon des coins, en dp dans la fenêtre ; puis le temps qu'il met à se dérouler (0 : en fondu). */
type Rect = [number, number, number, number, number, number];

/** Godot en prend 16 au plus (tiltshift.gdshader). */
const MAX = 16;
const rects = new Map<string, Rect>();
let timer: ReturnType<typeof setTimeout> | null = null;
let sent = '';

function flush(): void {
  timer = null;
  const { width, height } = Dimensions.get('window');
  if (width <= 0 || height <= 0) return;
  const round = (v: number) => Math.round(v * 10000) / 10000;
  const list = [...rects.values()].slice(0, MAX)
    .map(([x, y, w, h, r, roll]) => [
      round(x / width), round(y / height), round(w / width), round(h / height), round(r / height), ...(roll > 0 ? [roll] : []),
    ]);
  const json = JSON.stringify(list);
  if (json === sent) return;
  sent = json;
  // La cité pas encore prête : on réessaie un peu plus tard.
  cityGlass(json).then((ok) => {
    if (!ok) {
      sent = '';
      timer ??= setTimeout(flush, 500);
    }
  }).catch(() => { sent = ''; });
}

function schedule(): void {
  timer ??= setTimeout(flush, 16);
}

/**
 * La cité dit combien de rectangles elle a (rn_state, chaque seconde). Si ce n'est pas le compte, elle a
 * redémarré ou raté un envoi : on renvoie tout.
 */
export function checkGlass(cityCount: number | undefined): void {
  if (cityCount === undefined || cityCount === Math.min(rects.size, MAX)) return;
  sent = '';
  schedule();
}

/** Coupe le verre de ce qu'il contient : un bas d'écran caché sans être démonté, une fenêtre par-dessus. */
const Off = createContext(false);
export function GlassOff({ off = true, children }: { off?: boolean; children?: ReactNode }) {
  const parent = useContext(Off);
  return createElement(Off.Provider, { value: parent || off }, children);
}

/**
 * Pour une pièce posée sur la cité : à brancher sur le `onLayout` de sa vue. `radius` : le rayon
 * de ses coins en dp (une pilule : la moitié de sa hauteur, avec `pill`). `bleed` : le verre descend sous
 * le bas de l'écran (un panneau du bas n'a que ses coins du haut arrondis). `on` false : pas de verre (dans
 * un panneau, qui a déjà le sien). Le flou arrive et s'en va en fondu. `roll` : il se déroule vers le bas, en tant
 * de secondes, avec l'encart qui le porte.
 */
export function useGlass({ radius = 0, pill = false, bleed = false, on = true, roll = 0 }: {
  radius?: number; pill?: boolean; bleed?: boolean; on?: boolean; roll?: number;
}) {
  const id = useId();
  const node = useRef<Measurable | null>(null);
  const off = useContext(Off);
  const active = on && !off;

  const measure = useCallback((e?: LayoutChangeEvent) => {
    if (e) node.current = e.currentTarget as unknown as Measurable;
    if (!active) return;
    node.current?.measureInWindow((x, y, w, h) => {
      if (!(w > 0 && h > 0)) return;
      const r = pill ? h / 2 : radius;
      rects.set(id, [x, y, w, bleed ? h + r : h, r, roll]);
      schedule();
    });
  }, [active, id, pill, radius, bleed, roll]);

  useEffect(() => {
    if (active) measure();
    return () => {
      if (rects.delete(id)) schedule();
    };
  }, [active, id, measure]);

  return { onLayout: measure };
}
