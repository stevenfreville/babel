// L'écran de Calamity+ (lot 7, docs/pret-a-sortir.md « Les moments de vente ») : un panneau du kit, comme les autres.
// Calamity+ n'enlève rien au jeu : il ouvre l'atelier à joyaux, et les joyaux paient le style de la cité. Il s'ouvre à deux
// moments, une fois chacun : la première maison debout (achat direct, l'annuel ou à vie, pas d'essai) et le seuil de la
// Ville (un bilan, puis l'essai de 7 jours sur l'annuel, le mensuel et l'achat à vie à côté). Réglages l'ouvre aussi.
// En sommeil tant que l'atelier n'existe pas (PLUS_FOR_SALE, src/plus.ts).
// Les règles tenues : une sortie bien visible (la flèche du coin), « Continuer gratuitement » aussi visible que l'offre, le prix annuel
// écrit en entier, le renouvellement, la date de fin d'essai, et où résilier (Google Play).

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { type Kingdom, population, standingCount } from '@/rules';
import { type Offer, type Plan, buyPlus, loadOffers, openPlusManage, plusReady, restorePlus, usePlus } from '@/plus';
import { track } from '@/stats';
import { type TextKey, dayMonth as date, t } from '@/i18n';
import { Choices, ListRow, PrimaryButton, SecondaryButton, Sheet, SheetHead, Stat, T } from './kit';
import { space } from './theme';

/** D'où vient l'écran : il change son titre et les offres montrées. */
export type PlusFrom = 'house' | 'ville' | 'settings';

const DAY = 86_400_000;

/** Le titre et la ligne de l'écran, selon d'où il vient (« ville » : le titre suit le palier). */
const HEAD: Record<PlusFrom, { title: TextKey; sub: TextKey }> = {
  house: { title: 'plus.houseTitle', sub: 'plus.houseSub' },
  ville: { title: 'plus.houseTitle', sub: 'plus.villeSub' }, // titre selon le palier (tier.cardTitle)
  settings: { title: 'plus.settingsTitle', sub: 'plus.settingsSub' },
};

const LABEL: Record<Plan, (price: string) => string> = {
  annual: (p) => t('plus.perYear', p),
  monthly: (p) => t('plus.perMonth', p),
  lifetime: (p) => t('plus.forLife', p),
};

/** Ce qu'on paie, écrit en entier sous le bouton (prix, renouvellement, fin d'essai, où résilier). */
function terms(o: Offer, trialEnd: number | null): string {
  if (o.plan === 'lifetime') return t('plus.termsLifetime', o.price);
  const every = o.plan === 'annual' ? t('plus.everyYear') : t('plus.everyMonth');
  const cancel = t('plus.cancel');
  if (trialEnd != null) return t('plus.termsTrial', date(trialEnd), o.price, every, cancel);
  return t('plus.terms', o.price, every, cancel);
}

function Status({ onClose }: { onClose: () => void }) {
  const { cache } = usePlus();
  let sub = t('plus.active');
  if (cache?.plan === 'lifetime') sub = t('plus.lifetimeThanks');
  else if (cache?.trialEnd) sub = t('plus.trialUntil', date(cache.trialEnd));
  else if (cache?.until) sub = cache.renews ? t('plus.renews', date(cache.until)) : t('plus.until', date(cache.until));
  return (
    <>
      <T v="title" center>{t('plus.isOn')}</T>
      <T v="body" tone="dim" center>{sub}</T>
      {cache?.plan !== 'lifetime' && cache?.product && (
        <SecondaryButton label={t('plus.manage')} onPress={openPlusManage} />
      )}
      <PrimaryButton label={t('action.close')} onPress={onClose} />
    </>
  );
}

export function PlusSheet({ from, kingdom, onClose, onHeight }: {
  from: PlusFrom;
  kingdom: Kingdom;
  onClose: () => void;
  onHeight?: (h: number) => void;
}) {
  const { on } = usePlus();
  const [offers, setOffers] = useState<Offer[] | null>(null);
  const [live, setLive] = useState(false);
  const [plan, setPlan] = useState<Plan>('annual');
  const [state, setState] = useState<'idle' | 'busy' | 'failed' | 'none'>('idle');
  // L'heure d'ouverture : la fin d'essai écrite à l'écran en part.
  const [openedAt] = useState(() => Date.now());

  useEffect(() => {
    track('plus_shown', { from });
    let gone = false;
    loadOffers().then((r) => {
      if (gone) return;
      setOffers(r.offers);
      setLive(r.live);
    });
    return () => { gone = true; };
  }, [from]);

  // La première maison : achat direct, l'annuel ou à vie (un essai n'ouvrirait rien de visible avant la Ville).
  const shown = (offers ?? []).filter((o) => from !== 'house' || o.plan !== 'monthly');
  const offer = shown.find((o) => o.plan === plan) ?? shown[0];
  const trial = from !== 'house' && offer?.plan === 'annual' && offer.trialDays != null;
  const trialEnd = trial && offer ? openedAt + offer.trialDays! * DAY : null;

  const buy = () => {
    if (!offer) return;
    setState('busy');
    buyPlus(offer, trial).then(
      () => setState('idle'),
      (e) => {
        console.warn('Achat de Calamity+ raté', e);
        setState('failed');
      },
    );
  };
  const restore = () => {
    setState('busy');
    restorePlus().then(
      (found) => setState(found ? 'idle' : 'none'),
      (e) => {
        console.warn('Achats non restaurés', e);
        setState('failed');
      },
    );
  };

  const k = standingCount(kingdom);
  const houses = k.house + k.brickHouse;
  let label = t('plus.subscribe');
  if (trial) label = t('plus.try', offer!.trialDays!);
  else if (offer?.plan === 'lifetime') label = t('plus.buy');

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead label="Calamity+" onBack={onClose} backLabel={t('plus.close')} />
        {on ? (
          <Status onClose={onClose} />
        ) : (
          <>
            <T v="title" center>{from === 'ville' ? t('tier.cardTitle', kingdom.tier) : t(HEAD[from].title)}</T>
            <T v="body" tone="dim" center>{t(HEAD[from].sub)}</T>
            {from === 'ville' && (
              <View style={s.bilan} accessible accessibilityLabel={t('plus.bilanSaid', houses, kingdom.floors, population(kingdom))}>
                <Stat icon="maison" value={houses} />
                <Stat icon="etage" value={kingdom.floors} />
                <Stat icon="population" value={population(kingdom)} />
              </View>
            )}
            <ListRow icon="palais" title={t('plus.workshop')} sub={t('plus.workshopSub')} />
            <ListRow icon="tour" title={t('plus.tower')} sub={t('plus.towerSub')} />
            <ListRow icon="maison" title={t('plus.cachet')} sub={t('plus.cachetSub')} />
            {offers && offer ? (
              <>
                <Choices options={shown.map((o) => ({ value: o.plan, label: LABEL[o.plan](o.price) }))} value={offer.plan} onChange={setPlan} />
                <PrimaryButton
                  label={state === 'busy' ? t('plus.wait') : label}
                  sub={trial ? t('plus.thenPerYear', offer.price) : undefined}
                  disabled={!live || state === 'busy'}
                  onPress={buy}
                />
                <T v="caption" tone="dim" center>{terms(offer, trialEnd)}</T>
              </>
            ) : (
              <T v="caption" tone="dim" center>{t('plus.loading')}</T>
            )}
            {!live && offers && <T v="caption" tone="loss" center>{t('plus.closed')}</T>}
            {state === 'failed' && <T v="caption" tone="loss" center>{t('plus.failed')}</T>}
            {state === 'none' && <T v="caption" tone="dim" center>{t('plus.none')}</T>}
            <SecondaryButton label={t('plus.free')} onPress={onClose} />
            {from === 'settings' && plusReady && <SecondaryButton label={t('plus.restore')} onPress={restore} />}
          </>
        )}
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  bilan: { flexDirection: 'row', justifyContent: 'center', gap: space.xxl },
});
