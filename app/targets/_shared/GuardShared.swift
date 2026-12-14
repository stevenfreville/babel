// Partagé par l'appli et ses trois extensions Temps d'écran (targets/). @bacons/apple-targets lie ce dossier
// à chaque extension ; le module calamity-guard le reçoit par un lien (modules/calamity-guard/ios/GuardShared.swift).
//
// Tout passe par le groupe d'applis group.app.calamity : les extensions ne voient ni l'appli ni ses fichiers.
// Les applis suivies sont des jetons d'Apple, opaques : on les garde en texte (« a: », « c: », « w: » puis le
// jeton encodé), et le TypeScript les manie comme des applis Android (settings.apps, pkg).

import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

enum Guard {
  static let group = "group.app.calamity"
  static let defaults = UserDefaults(suiteName: group) ?? .standard
  /// Le même nom dans l'appli et les extensions : c'est le même blocage.
  static let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("calamity"))
  /// L'activité qui lève le blocage à la fin d'un focus, même appli fermée.
  static let focusActivity = DeviceActivityName("focus")
  /// L'identifiant de la notification de fin de focus (« Ta maison est debout »).
  static let focusDoneId = "focus-done"

  enum Key {
    /// [String] les jetons suivis aujourd'hui
    static let tracked = "tracked"
    /// [String] ceux de demain, et l'heure où ils comptent (ms depuis 1970)
    static let trackedNext = "trackedNext"
    static let trackedFrom = "trackedFrom"
    /// Double, la fin du focus en cours (ms) ; 0 sans focus
    static let focusEnd = "focusEnd"
    /// Double, l'heure où « Arrêter le chantier » a été touché sur l'écran de blocage (ms) ; l'appli le lit et l'efface
    static let focusStopped = "focusStopped"
    /// JSON, les mots de l'écran de blocage, poussés par l'appli dans la langue du téléphone
    static let shieldWords = "shieldWords"
  }

  static func now() -> Double { Date().timeIntervalSince1970 * 1000 }

  // MARK: - Les jetons en texte

  private static func text<T: Encodable>(_ prefix: String, _ token: T) -> String? {
    guard let data = try? JSONEncoder().encode(token) else { return nil }
    return prefix + data.base64EncodedString()
  }

  private static func token<T: Decodable>(_ type: T.Type, _ id: String) -> T? {
    guard let data = Data(base64Encoded: String(id.dropFirst(2))) else { return nil }
    return try? JSONDecoder().decode(type, from: data)
  }

  static func ids(_ s: FamilyActivitySelection) -> [String] {
    s.applicationTokens.compactMap { text("a:", $0) }
      + s.categoryTokens.compactMap { text("c:", $0) }
      + s.webDomainTokens.compactMap { text("w:", $0) }
  }

  static func selection(_ ids: [String]) -> FamilyActivitySelection {
    var s = FamilyActivitySelection()
    for id in ids {
      if id.hasPrefix("a:"), let t = token(ApplicationToken.self, id) { s.applicationTokens.insert(t) }
      if id.hasPrefix("c:"), let t = token(ActivityCategoryToken.self, id) { s.categoryTokens.insert(t) }
      if id.hasPrefix("w:"), let t = token(WebDomainToken.self, id) { s.webDomainTokens.insert(t) }
    }
    return s
  }

  /// Seuls les jetons d'Apple comptent : un nom de paquet Android venu d'une sauvegarde est ignoré.
  static func isToken(_ id: String) -> Bool {
    id.hasPrefix("a:") || id.hasPrefix("c:") || id.hasPrefix("w:")
  }

  // MARK: - Les applis suivies

  /// Les jetons du jour. Minuit passé, ceux de demain prennent leur place (même appli fermée).
  static func tracked(now: Double = now()) -> [String] {
    let from = defaults.double(forKey: Key.trackedFrom)
    if from > 0, from <= now {
      defaults.set(defaults.stringArray(forKey: Key.trackedNext) ?? [], forKey: Key.tracked)
      defaults.removeObject(forKey: Key.trackedNext)
      defaults.removeObject(forKey: Key.trackedFrom)
    }
    return defaults.stringArray(forKey: Key.tracked) ?? []
  }

  // MARK: - Le blocage

  static func block(_ s: FamilyActivitySelection) {
    store.shield.applications = s.applicationTokens.isEmpty ? nil : s.applicationTokens
    store.shield.applicationCategories = s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
    store.shield.webDomains = s.webDomainTokens.isEmpty ? nil : s.webDomainTokens
  }

  static func unblock() {
    store.clearAllSettings()
  }

  /// Vrai si le focus est fini (ou absent) : plus rien ne doit rester bloqué. Une minute de marge, l'heure
  /// d'iOS pour la fin d'une activité n'est pas exacte à la seconde.
  static func focusOver(now: Double = now()) -> Bool {
    defaults.double(forKey: Key.focusEnd) <= now + 60_000
  }

  /// La fin du focus atteinte, ou « Arrêter le chantier » : on lève tout.
  static func endFocus(stoppedAt: Double? = nil) {
    unblock()
    defaults.set(0.0, forKey: Key.focusEnd)
    if let t = stoppedAt { defaults.set(t, forKey: Key.focusStopped) }
  }
}
