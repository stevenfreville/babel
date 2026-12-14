// Un nombre en court, pour les matières (Steven, 14 décembre) : « 950 », « 1,2K », « 12K », « 1,2M ».
// Sous 1 000, le nombre entier. Au-dessus, une décimale sous 10 et aucune ensuite : quatre caractères au plus,
// pour que la ligne du haut de l'accueil garde sa largeur.
// Coupé vers le bas (un stock de 1 290 s'écrit « 1,2K » : jamais plus que ce qu'on a) ; `up` arrondit vers le
// haut, pour un prix (1 010 s'écrit « 1,1K » : jamais moins que ce qu'il coûte).

export function shortNum(n: number, mark: string, units: readonly string[], up = false): string {
  const round = up ? Math.ceil : Math.floor;
  const whole = round(n);
  if (whole < 1000) return String(whole);
  let unit = 1000;
  let i = 0;
  for (;;) {
    const step = whole < unit * 10 ? unit / 10 : unit;
    const v = round(whole / step) * step;
    // 999 950 arrondi vers le haut fait 1 000K : il passe à l'unité suivante, « 1M ».
    if (v < unit * 1000 || i === units.length - 1) return `${String(v / unit).replace('.', mark)}${units[i]}`;
    unit *= 1000;
    i++;
  }
}
