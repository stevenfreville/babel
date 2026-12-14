// L'écran de blocage d'Apple, aux couleurs de Calamity : « Instagram attendra. Elle rouvre à 14 h 45, à la fin
// du chantier. », avec « Retour » et « Arrêter le chantier » (ShieldAction). Les mots viennent de l'appli,
// dans la langue du téléphone (Guard.Key.shieldWords) ; l'anglais sert si elle ne les a pas encore poussés.
// Si iOS a manqué la fin du focus, le blocage reste : n'importe quel bouton le lève (ShieldAction).

import ManagedSettings
import ManagedSettingsUI
import UIKit

private struct Words: Decodable {
  /// « {app} attendra »
  var title = "{app} can wait"
  /// sans nom d'appli connu
  var titleAny = "This app can wait"
  var sub = "It opens again when the build ends."
  var back = "Back"
  var stop = "Stop building"
}

private let night = UIColor(red: 0x14 / 255, green: 0x1A / 255, blue: 0x33 / 255, alpha: 1)
private let cream = UIColor(red: 0xF4 / 255, green: 0xED / 255, blue: 0xE2 / 255, alpha: 1)
private let gold = UIColor(red: 0xEA / 255, green: 0xB9 / 255, blue: 0x7A / 255, alpha: 1)

class ShieldConfigurationExtension: ShieldConfigurationDataSource {
  private func words() -> Words {
    guard let json = Guard.defaults.string(forKey: Guard.Key.shieldWords),
          let w = try? JSONDecoder().decode(Words.self, from: Data(json.utf8)) else { return Words() }
    return w
  }

  private func make(_ name: String?) -> ShieldConfiguration {
    let w = words()
    let title = name.map { w.title.replacingOccurrences(of: "{app}", with: $0) } ?? w.titleAny
    return ShieldConfiguration(
      backgroundBlurStyle: .systemUltraThinMaterialDark,
      backgroundColor: night.withAlphaComponent(0.92),
      icon: UIImage(named: "tower"),
      title: .init(text: title, color: cream),
      subtitle: .init(text: w.sub, color: cream.withAlphaComponent(0.8)),
      primaryButtonLabel: .init(text: w.back, color: night),
      primaryButtonBackgroundColor: gold,
      secondaryButtonLabel: .init(text: w.stop, color: gold)
    )
  }

  override func configuration(shielding application: Application) -> ShieldConfiguration {
    make(application.localizedDisplayName)
  }

  override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
    make(application.localizedDisplayName)
  }

  override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
    make(webDomain.domain)
  }

  override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
    make(webDomain.domain)
  }
}
