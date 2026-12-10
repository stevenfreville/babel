// Les durées du mouvement, en millisecondes (docs/ui-guidelines.md, « Le mouvement »). Un fichier à part, sans rien
// d'autre : le pont de la cité s'en sert aussi, pour que la caméra parte et se pose avec l'anneau.
// La cité a les mêmes : GLIDE et GLIDE_FAR (game/scripts/kingdom/kingdom_city.gd).

export const MS = {
  /** l'anneau va d'une place à l'autre ; vers le chrono du focus, ou en en revenant, il prend un peu plus */
  ring: 540,
  ringFar: 780,
  /** la caméra de la cité, avec lui */
  camera: 560,
  /** un anneau que rien n'amène : il apparaît sur place, après un temps */
  appear: 300,
  appearAfter: 220,
  /** un panneau : son voile, puis ce qu'il contient, de l'anneau vers le bas */
  veil: 380,
  veilOut: 280,
  row: 320,
  rowAfter: 150,
  /** ce qui s'en va */
  out: 140,
  /** un écran entier (l'accueil, le focus) */
  layer: 360,
  layerOut: 160,
  /** une bulle, une pilule */
  bubble: 420,
  /** un trait qui se dessine : le contour d'un choix, une jauge, un fil */
  draw: 460,
  bar: 620,
  /** combien de temps un écran reste là pour finir de s'en aller (le voile, et son retard) */
  stay: 420,
} as const;
