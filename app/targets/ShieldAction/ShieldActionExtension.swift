// Les deux boutons de l'écran de blocage. « Retour » ferme l'appli bloquée, le chantier continue.
// « Arrêter le chantier » lève le blocage tout de suite et note l'heure : Calamity arrête le focus à sa
// prochaine ouverture (takeStorm, `stopped`). Une extension ne peut pas ouvrir Calamity.

import DeviceActivity
import ManagedSettings
import UserNotifications

class ShieldActionExtension: ShieldActionDelegate {
  private func handle(_ action: ShieldAction, _ done: @escaping (ShieldActionResponse) -> Void) {
    // Le focus est fini mais le blocage est resté (iOS a manqué la fin) : n'importe quel bouton rouvre.
    if Guard.focusOver() {
      Guard.endFocus()
      done(.defer)
      return
    }
    switch action {
    case .secondaryButtonPressed:
      Guard.endFocus(stoppedAt: Guard.now())
      DeviceActivityCenter().stopMonitoring([Guard.focusActivity])
      UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Guard.focusDoneId])
      // .defer : iOS revoit l'appli, qui n'est plus bloquée, et l'ouvre.
      done(.defer)
    default:
      done(.close)
    }
  }

  override func handle(action: ShieldAction, for application: ApplicationToken,
                       completionHandler: @escaping (ShieldActionResponse) -> Void) {
    handle(action, completionHandler)
  }

  override func handle(action: ShieldAction, for webDomain: WebDomainToken,
                       completionHandler: @escaping (ShieldActionResponse) -> Void) {
    handle(action, completionHandler)
  }

  override func handle(action: ShieldAction, for category: ActivityCategoryToken,
                       completionHandler: @escaping (ShieldActionResponse) -> Void) {
    handle(action, completionHandler)
  }
}
