// Calamity, appli fermée : iOS réveille cette extension au début et à la fin des activités surveillées.
// Pour l'instant, une seule : « focus », dont la fin lève le blocage même si personne n'ouvre l'appli.
// Les seuils du temps d'applis (Menace, présage, calamités) viendront ici.

import DeviceActivity
import Foundation

class DeviceActivityMonitorExtension: DeviceActivityMonitor {
  override func intervalDidEnd(for activity: DeviceActivityName) {
    super.intervalDidEnd(for: activity)
    guard activity == Guard.focusActivity else { return }
    // Relancer le suivi d'une activité déjà suivie appelle aussi cette fin : on ne lève le blocage que si le
    // focus enregistré est vraiment fini.
    if Guard.focusOver() { Guard.endFocus() }
  }
}
