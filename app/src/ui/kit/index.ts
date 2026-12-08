// Le kit de l'interface : tous les écrans se construisent avec ces pièces, et rien d'autre.
// Les règles : docs/ui-guidelines.md. La vitrine : panneau de test, « Voir le kit ».

export { Icon, ICON_PATHS } from './Icon';
export type { IconName } from './Icon';
export { T } from './Text';
export type { Tone } from './Text';
export { Pill, Panel, Sheet, Card, useOnSheet } from './Surface';
export { Badge, Stat } from './Badge';
export type { BadgeTone } from './Badge';
export { PrimaryButton, SecondaryButton, IconButton, RingButton, Gauge, Choices, UpMark, StepDisc, Progress, Check } from './Button';
export {
  SheetHead, SectionLabel, BadgeRow, TopBar, ActionRow, CalamityPill, Amount, CostLine, GainLine, ListRow, SearchField, Tip,
} from './Parts';
