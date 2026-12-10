// Le kit de l'interface : tous les écrans se construisent avec ces pièces, et rien d'autre.
// Les règles : docs/ui-guidelines.md. La vitrine : panneau de test, « Voir le kit ».

export { Icon, ICON_PATHS } from './Icon';
export type { IconName } from './Icon';
export { T } from './Text';
export type { Tone } from './Text';
export { Pill, Panel, Sheet, Scrim, Card, Layer, useOnSheet } from './Surface';
export { Badge, Stat, useCountUp } from './Badge';
export type { BadgeTone } from './Badge';
export { PrimaryButton, SecondaryButton, IconButton, Ring, RingButton, Gauge, Choices, UpMark, StepDisc, Progress, Check } from './Button';
export type { RingTone } from './Button';
export { HoldRing, HOLD_MS } from './HoldRing';
export {
  SheetHead, SectionLabel, BadgeRow, Bubble, TopBar, ActionRow, CalamityPill, Amount, CostLine, GainLine, ListRow, SearchField, TextField, Tip,
} from './Parts';
