// Le kit de l'interface : tous les écrans se construisent avec ces pièces, et rien d'autre.
// Les règles : docs/ui-guidelines.md. La vitrine : panneau de test, « Voir le kit ».

export { Icon, ICON_PATHS } from './Icon';
export type { IconName } from './Icon';
export { T } from './Text';
export type { Tone } from './Text';
export { Pill, Panel, Sheet, Scrim, Card, Layer, useOnSheet } from './Surface';
export { Badge, Stat } from './Badge';
export { useCountUp } from './useCountUp';
export type { BadgeTone } from './Badge';
export { PrimaryButton, SecondaryButton, IconButton, Ring, RingButton, Dial, Gauge, Choices, UpMark, StepDisc, STEP, Progress, Check } from './Button';
export type { RingTone } from './Button';
export { HoldRing, HOLD_MS } from './HoldRing';
export {
  SheetHead, SectionLabel, BadgeRow, Bubble, TopBar, ActionRow, CalamityPill, Amount, CostLine, GainLine, ListRow, SearchField, TextField, Tip,
} from './Parts';
export { Press } from './Press';
// Le mouvement (docs/ui-guidelines.md, « Le mouvement ») : ce qui arrive et s'en va, et l'anneau qui voyage.
export { Fade, Stay, useLeaving } from './motion';
export { RingRoot, RingsOff, useRings, useStage } from './Travel';
export { MS } from './ms';
