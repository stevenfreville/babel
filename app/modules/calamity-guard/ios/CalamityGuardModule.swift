// La partie iPhone de calamity-guard, avec les mêmes noms que celle d'Android (src/guard/index.ts).
// Temps d'écran (Family Controls) à la place de l'accès à l'usage ; le sélecteur d'Apple à la place de la liste
// des applis (iOS ne la donne pas) ; l'écran de blocage d'Apple à la place du retour forcé dans Calamity.
// Pas encore ici : le compteur du jour et l'orage (les seuils), les widgets.

import AVFAudio
import DeviceActivity
import ExpoModulesCore
import FamilyControls
import ManagedSettings
import SwiftUI
import UIKit
import UserNotifications

public final class CalamityGuardModule: Module {
  public func definition() -> ModuleDefinition {
    Name("CalamityGuard")

    Events("onBlocked")

    // iOS ne donne pas la liste des applis : on passe par le sélecteur d'Apple (pickApps).
    AsyncFunction("installedApps") { () -> [[String: Any]] in [] }
    AsyncFunction("appsInfo") { (_: [String]) -> [[String: Any]] in [] }

    AsyncFunction("permissions") { () async -> [String: Bool] in
      let notifs = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
      return [
        "usage": AuthorizationCenter.shared.authorizationStatus == .approved,
        // Rien à accorder sur iPhone : l'écran de blocage est celui d'Apple.
        "overlay": true,
        "notifications": notifs == .authorized || notifs == .provisional || notifs == .ephemeral,
      ]
    }

    // Temps d'écran : la fenêtre d'Apple (Face ID ou code). Refusé, on ne dit rien : `permissions` le relira.
    AsyncFunction("openUsageAccess") { () async in
      await Self.authorize()
    }

    Function("openOverlay") {}

    // La fenêtre des notifications si elle n'a jamais été montrée, sinon les réglages de Calamity.
    AsyncFunction("openNotificationSettings") { () async in
      let center = UNUserNotificationCenter.current()
      if await center.notificationSettings().authorizationStatus == .notDetermined {
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
      } else {
        await Self.openSettings()
      }
    }

    // Le sélecteur d'Apple, ouvert sur les applis suivies (`ids`). Rend le nouveau choix (le même si on annule).
    AsyncFunction("pickApps") { (ids: [String], promise: Promise) in
      DispatchQueue.main.async {
        guard let top = self.appContext?.utilities?.currentViewController() else {
          promise.resolve(ids)
          return
        }
        Picker.present(from: top, ids: ids.filter(Guard.isToken)) { promise.resolve($0) }
      }
    }

    AsyncFunction("setTracked") { (ids: [String]) in
      Guard.defaults.set(ids.filter(Guard.isToken), forKey: Guard.Key.tracked)
      // Pendant un focus, le blocage suit le nouveau choix (la mise en place change tout de suite).
      if !Guard.focusOver() { Guard.block(Guard.selection(Guard.tracked())) }
    }

    AsyncFunction("setTrackedNext") { (ids: [String], from: Double) in
      if from > 0 {
        Guard.defaults.set(ids.filter(Guard.isToken), forKey: Guard.Key.trackedNext)
        Guard.defaults.set(from, forKey: Guard.Key.trackedFrom)
      } else {
        Guard.defaults.removeObject(forKey: Guard.Key.trackedNext)
        Guard.defaults.removeObject(forKey: Guard.Key.trackedFrom)
      }
    }

    // Le compteur du jour viendra avec les seuils (DeviceActivity) : pour l'instant, rien de compté.
    AsyncFunction("usageToday") { () -> [String: Any] in
      let f = DateFormatter()
      f.calendar = Calendar(identifier: .gregorian)
      f.dateFormat = "yyyy-MM-dd"
      return [
        "granted": AuthorizationCenter.shared.authorizationStatus == .approved,
        "seconds": 0,
        "date": f.string(from: Date()),
        "perApp": [String: Double](),
      ]
    }

    // Bloque les applis suivies jusqu'à `end`, même appli fermée : l'extension ActivityMonitor lève le
    // blocage à la fin de l'activité « focus ». Rappelé à chaque retour dans l'appli : on recommence à neuf.
    AsyncFunction("startFocusGuard") { (_: Double, end: Double) in
      Guard.defaults.set(end, forKey: Guard.Key.focusEnd)
      Guard.block(Guard.selection(Guard.tracked()))
      let center = DeviceActivityCenter()
      center.stopMonitoring([Guard.focusActivity])
      // iOS refuse une activité de moins de 15 min : on avance son début, seule la fin compte.
      let endDate = Date(timeIntervalSince1970: end / 1000)
      let startDate = min(Date(), endDate.addingTimeInterval(-16 * 60))
      let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
      let cal = Calendar.current
      try center.startMonitoring(Guard.focusActivity, during: DeviceActivitySchedule(
        intervalStart: cal.dateComponents(parts, from: startDate),
        intervalEnd: cal.dateComponents(parts, from: endDate),
        repeats: false
      ))
    }

    AsyncFunction("stopFocusGuard") {
      Guard.endFocus()
      DeviceActivityCenter().stopMonitoring([Guard.focusActivity])
      UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Guard.focusDoneId])
    }

    // « Ta maison est debout » à la fin du focus, appli fermée : programmée maintenant, retirée si on arrête.
    AsyncFunction("setFocusDone") { (end: Double, title: String, text: String) in
      let center = UNUserNotificationCenter.current()
      center.removePendingNotificationRequests(withIdentifiers: [Guard.focusDoneId])
      let wait = end / 1000 - Date().timeIntervalSince1970
      guard wait > 1 else { return }
      let content = UNMutableNotificationContent()
      content.title = title
      content.body = text
      content.sound = .default
      let trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)
      try await center.add(UNNotificationRequest(identifier: Guard.focusDoneId, content: content, trigger: trigger))
    }

    // Les mots de l'écran de blocage, dans la langue de l'appli (ShieldConfiguration les lit).
    AsyncFunction("setShieldWords") { (json: String) in
      Guard.defaults.set(json, forKey: Guard.Key.shieldWords)
    }

    // « Arrêter le chantier » touché sur l'écran de blocage : l'heure, ou 0. Lue une fois.
    AsyncFunction("takeStopped") { () -> Double in
      let at = Guard.defaults.double(forKey: Guard.Key.focusStopped)
      Guard.defaults.removeObject(forKey: Guard.Key.focusStopped)
      return at
    }

    // Une autre appli joue de la musique ou un podcast : la musique de la cité se tait.
    AsyncFunction("otherMusic") { () -> Bool in AVAudioSession.sharedInstance().isOtherAudioPlaying }

    // Sur iPhone, l'appli bloquée s'affiche sur l'écran d'Apple, pas dans Calamity.
    AsyncFunction("takeBlocked") { () -> [String: Any]? in nil }
  }

  @MainActor
  private static func authorize() async {
    do {
      try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    } catch {
      NSLog("[CalamityGuard] Temps d'écran refusé : \(error)")
    }
  }

  @MainActor
  private static func openSettings() {
    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
  }
}

/// Le sélecteur d'Apple, posé sur une vue transparente : il apporte ses propres boutons (Annuler, OK),
/// dans la langue du téléphone.
private struct Picker: View {
  @State var selection: FamilyActivitySelection
  @State private var shown = false
  let done: (FamilyActivitySelection) -> Void

  var body: some View {
    Color.clear
      .familyActivityPicker(isPresented: $shown, selection: $selection)
      .task {
        try? await Task.sleep(nanoseconds: 150_000_000)
        shown = true
      }
      .onChange(of: shown) { open in
        if !open { done(selection) }
      }
  }

  @MainActor
  static func present(from top: UIViewController, ids: [String], resolve: @escaping ([String]) -> Void) {
    weak var host: UIViewController?
    let view = Picker(selection: Guard.selection(ids)) { picked in
      host?.dismiss(animated: false)
      resolve(Guard.ids(picked))
    }
    let controller = UIHostingController(rootView: view)
    controller.modalPresentationStyle = .overFullScreen
    controller.view.backgroundColor = .clear
    host = controller
    top.present(controller, animated: false)
  }
}
