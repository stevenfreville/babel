// Les autorisations, relues à l'ouverture et à chaque retour dans l'appli (on revient des réglages d'Android).

import { useCallback, useEffect, useState } from 'react';
import { AppState } from 'react-native';
import { Permissions, permissions } from './index';

export function usePermissions(): { perms: Permissions | null; refresh: () => void } {
  const [perms, setPerms] = useState<Permissions | null>(null);
  const refresh = useCallback(() => {
    permissions().then(setPerms).catch((e) => console.warn('Autorisations illisibles', e));
  }, []);
  useEffect(() => {
    refresh();
    const sub = AppState.addEventListener('change', (s) => {
      if (s === 'active') refresh();
    });
    return () => sub.remove();
  }, [refresh]);
  return { perms, refresh };
}

/** Combien d'autorisations sont accordées, sur les trois. */
export function grantedCount(p: Permissions | null): number {
  return p ? [p.usage, p.overlay, p.notifications].filter(Boolean).length : 0;
}
