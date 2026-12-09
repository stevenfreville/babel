// « Ton avis », ouvert depuis Réglages (lot 4, choix A de Steven) : une note de 1 à 5 et quelques mots, envoyés
// à PostHog avec la version et la limite du jour (stats.ts, `sendFeedback`). Il part même statistiques coupées,
// puisque le joueur le demande. Sans réseau, le panneau le dit et garde le texte pour réessayer.

import { useState } from 'react';
import { StyleSheet, View } from 'react-native';
import { sendFeedback, statsReady } from '@/stats';
import { t } from '@/i18n';
import { Choices, PrimaryButton, SectionLabel, Sheet, SheetHead, T, TextField } from './kit';

const NOTES = [1, 2, 3, 4, 5].map((n) => ({ value: n, label: String(n) }));

type State = 'idle' | 'sending' | 'sent' | 'failed';

export function FeedbackSheet({ onClose, onHeight }: { onClose: () => void; onHeight?: (h: number) => void }) {
  const [rating, setRating] = useState(0);
  const [text, setText] = useState('');
  const [state, setState] = useState<State>('idle');
  const empty = rating === 0 && text.trim() === '';

  const send = () => {
    setState('sending');
    sendFeedback(rating, text.trim()).then(
      () => setState('sent'),
      (e) => {
        console.warn('Avis non envoyé', e);
        setState('failed');
      },
    );
  };

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Sheet onHeight={onHeight}>
        <SheetHead label={t('feedback.title')} onClose={onClose} closeLabel={t('action.backToSettings')} />
        {state === 'sent' ? (
          <T v="body" center>{t('feedback.thanks')}</T>
        ) : (
          <>
            <SectionLabel>{t('feedback.rating')}</SectionLabel>
            <Choices options={NOTES} value={rating} onChange={setRating} />
            <T v="caption" tone="dim" center>{t('feedback.scale')}</T>
            <SectionLabel>{t('feedback.words')}</SectionLabel>
            <TextField value={text} onChange={setText} placeholder={t('feedback.placeholder')} />
            {state === 'failed' && <T v="caption" tone="loss" center>{t('feedback.failed')}</T>}
            {!statsReady && <T v="caption" tone="dim" center>{t('feedback.later')}</T>}
            <PrimaryButton
              label={state === 'sending' ? t('feedback.sending') : t('feedback.send')}
              onPress={send}
              disabled={empty || state === 'sending' || !statsReady}
            />
          </>
        )}
      </Sheet>
    </View>
  );
}
