// Les tailles du plan en anneaux d'avant le 16 décembre, en parcelles. Le marché, la fontaine et la statue n'existaient pas.
export { RAMPART_FLOORS, type BuildingType } from '../../../../app/src/rules/defs';
export const ZONE_MAX_FILL = 0.85;
export const BUILDINGS = {
  house: { w: 1, d: 1 }, sawmill: { w: 2, d: 1 }, brickworks: { w: 2, d: 1 }, garden: { w: 1, d: 1 }, market: { w: 1, d: 1 },
  fountain: { w: 1, d: 1 }, statue: { w: 1, d: 1 }, quarry: { w: 3, d: 2 },
} as const;
