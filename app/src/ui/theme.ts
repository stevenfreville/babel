// Verre fumé et filet doré : la cité reste visible derrière l'interface (maquette art/ui/maquette-ecrans).
// Jade pour les gains, braise pour les pertes, or pour l'action principale.

export const colors = {
  night: '#1B1A2E',
  /** verre fumé chaud, comme la maquette */
  glass: 'rgba(23, 17, 11, 0.72)',
  glassSheet: 'rgba(23, 17, 11, 0.66)',
  /** fond des boutons secondaires et des cartes, sur le verre */
  glassLight: 'rgba(246, 238, 223, 0.1)',
  glassLighter: 'rgba(246, 238, 223, 0.16)',
  /** filet doré autour du verre, et son reflet sur le bord du haut */
  gold: 'rgba(242, 199, 122, 0.55)',
  goldSoft: 'rgba(242, 199, 122, 0.3)',
  goldGlow: 'rgba(255, 226, 160, 0.6)',
  goldBright: '#F2C46B',
  goldLight: '#F7D488',
  goldDeep: '#E9B452',
  goldText: '#3A2210',
  jade: '#6FE3B4',
  ember: '#FF8048',
  emberText: '#FFB08A',
  text: '#F6EEDF',
  textDim: '#D9CCB6',
  hairline: 'rgba(246, 238, 223, 0.2)',
  track: 'rgba(246, 238, 223, 0.16)',
};

/** Nunito, chargée dans _layout.tsx. Sur Android, ne pas mettre de fontWeight avec ces polices. */
export const font = {
  regular: 'Nunito_400Regular',
  semi: 'Nunito_600SemiBold',
  bold: 'Nunito_700Bold',
  heavy: 'Nunito_800ExtraBold',
};

/** Taille minimale d'une zone qu'on touche. */
export const TAP = 48;
