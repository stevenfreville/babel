// L'écran de Calamity+ (lot 7, docs/pret-a-sortir.md « Les moments de vente ») : un panneau du kit, comme les autres.
// Calamity+ n'enlève rien au jeu : il ouvre l'atelier à joyaux, et les joyaux paient le style de la cité. Il s'ouvre à deux
// moments, une fois chacun : la première maison debout (achat direct, l'annuel ou à vie, pas d'essai) et le seuil de la
// Ville (un bilan, puis l'essai de 7 jours sur l'annuel, le mensuel et l'achat à vie à côté). Réglages l'ouvre aussi.
// En sommeil tant que l'atelier n'existe pas (PLUS_FOR_SALE, src/plus.ts).
// Les règles tenues : une croix bien visible, « Continuer gratuitement » aussi visible que l'offre, le prix annuel
// écrit en entier, le renouvellement, la date de fin d'essai, et où résilier (Google Play).

import { useEffect, useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { type Kingdom, population, standingCount } from '@/rules';
import { type Offer, type Plan, buyPlus, loadOffers, openPlusManage, plusReady, restorePlus, usePlus } from '@/plus';
import { track } from '@/stats';
import { Choices, ListRow, PrimaryButton, SecondaryButton, Sheet, SheetHead, Stat, T } from './kit';
import { space } from './theme';
import { tierName } from './words';

/** D'où vient l'écran : il change son titre et les offres montrées. */
export type PlusFrom = 'house' | 'ville' | 'settings';

const DAY = 86_400_000;
const date = (ms: number) => new Date(ms).toLocaleDateString('fr-FR', { day: 'numeric', month: 'long' });

const HEAD: Record<PlusFrom, { title: string; sub: string }> = {
  house: { title: 'Ta première maison est debout', sub: 'Avec Calamity+, donne à ta cité ton propre style.' },
  ville: { title: 'Ta cité devient une Ville', sub: 'Donne-lui son cachet avec Calamity+.' }, // titre selon le palier
  settings: { title: 'Le style de ta cité', sub: 'Tout le jeu reste gratuit. Calamity+ ajoute les joyaux.' },
};

const LABEL: Record<Plan, (price: string) => string> = {
  annual: (p) => `${p} / an`,
  monthly: (p) => `${p} / mois`,
  lifetime: (p) => `${p} à vie`,
};

/** Ce qu'on paie, écrit en entier sous le bouton (prix, renouvellement, fin d'essai, où résilier). */
function terms(o: Offer, trialEnd: number | null): string {
  if (o.plan === 'lifetime') return `${o.price} une seule fois, pour toujours. Pas d’abonnement.`;
  const every = o.plan === 'annual' ? 'par an, renouvelé chaque année' : 'par mois, renouvelé chaque mois';
  const cancel = 'Résilie quand tu veux dans Google Play';
  if (trialEnd != null) return `Gratuit jusqu’au ${date(trialEnd)}, puis ${o.price} ${every}. ${cancel}, même pendant l’essai.`;
  return `${o.price} ${every}. ${cancel}.`;
}

function Status({ onClose }: { onClose: () => void }) {
  const { cache } = usePlus();
  let sub = 'Actif, merci de soutenir Calamity.';
  if (cache?.plan === 'lifetime') sub = 'À vie, merci de soutenir Calamity.';
  else if (cache?.trialEnd) sub = `Essai gratuit jusqu’au ${date(cache.trialEnd)}.`;
  else if (cache?.until) sub = cache.renews ? `Renouvelé le ${date(cache.until)}.` : `Jusqu’au ${date(cache.until)}, sans renouvellement.`;
  return (
    <>
      <T v="title" center>Calamity+ est ouvert</T>
      <T v="body" tone="dim" center>{sub}</T>
      {cache?.plan !== 'lifetime' && cache?.product && (
        <SecondaryButton label="Gérer mon abonnement" onPress={openPlusManage} />
      )}
      <PrimaryButton label="Fermer" onPress={onClose} />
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
  let label = 'S’abonner';
  if (trial) label = `Essayer ${offer!.trialDays} jours`;
  else if (offer?.plan === 'lifetime') label = 'Acheter';

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead label="Calamity+" onClose={onClose} closeLabel="Fermer Calamity+" />
        {on ? (
          <Status onClose={onClose} />
        ) : (
          <>
            <T v="title" center>{from === 'ville' ? `Ta cité devient ${tierName(kingdom.tier, 'un')}` : HEAD[from].title}</T>
            <T v="body" tone="dim" center>{HEAD[from].sub}</T>
            {from === 'ville' && (
              <View style={s.bilan} accessible accessibilityLabel={`Ta cité : ${houses} maisons, ${kingdom.floors} étages, ${population(kingdom)} habitants`}>
                <Stat icon="maison" value={houses} />
                <Stat icon="etage" value={kingdom.floors} />
                <Stat icon="population" value={population(kingdom)} />
              </View>
            )}
            <ListRow icon="palais" title="L’atelier à joyaux" sub="Un bâtiment de plus, qui produit des joyaux" />
            <ListRow icon="tour" title="Le style de ta tour" sub="D’autres tours, payées en joyaux" />
            <ListRow icon="maison" title="Le cachet de ta cité" sub="Bâtiments, jardins, routes et remparts à ton goût" />
            {offers && offer ? (
              <>
                <Choices options={shown.map((o) => ({ value: o.plan, label: LABEL[o.plan](o.price) }))} value={offer.plan} onChange={setPlan} />
                <PrimaryButton
                  label={state === 'busy' ? 'Un instant…' : label}
                  sub={trial ? `puis ${offer.price} par an` : undefined}
                  disabled={!live || state === 'busy'}
                  onPress={buy}
                />
                <T v="caption" tone="dim" center>{terms(offer, trialEnd)}</T>
              </>
            ) : (
              <T v="caption" tone="dim" center>Chargement des offres…</T>
            )}
            {!live && offers && <T v="caption" tone="loss" center>Les achats ne sont pas encore ouverts.</T>}
            {state === 'failed' && <T v="caption" tone="loss" center>Ça n’a pas marché. Vérifie ta connexion et réessaie.</T>}
            {state === 'none' && <T v="caption" tone="dim" center>Aucun achat de Calamity+ sur ce compte Google.</T>}
            <SecondaryButton label="Continuer gratuitement" onPress={onClose} />
            {from === 'settings' && plusReady && <SecondaryButton label="Restaurer mes achats" onPress={restore} />}
          </>
        )}
      </Sheet>
    </View>
  );
}

const s = StyleSheet.create({
  bilan: { flexDirection: 'row', justifyContent: 'center', gap: space.xxl },
});
