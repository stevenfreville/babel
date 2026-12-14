# La partie iPhone de calamity-guard : Temps d'écran (Family Controls), blocage, fin du focus.
# GuardShared.swift est un lien vers targets/_shared, le code commun avec les trois extensions.
Pod::Spec.new do |s|
  s.name           = 'CalamityGuard'
  s.version        = '1.0.0'
  s.summary        = "Calamity : Temps d'écran et blocage"
  s.description    = "Calamity : Temps d'écran et blocage sur iPhone"
  s.license        = 'UNLICENSED'
  s.author         = 'Calamity'
  s.homepage       = 'https://calamityapp.com'
  s.platforms      = { :ios => '16.4' }
  s.swift_version  = '5.9'
  s.source         = { git: '' }
  s.static_framework = true
  s.dependency 'ExpoModulesCore'
  s.frameworks     = 'FamilyControls', 'DeviceActivity', 'ManagedSettings', 'UserNotifications', 'SwiftUI'
  s.source_files   = '**/*.swift'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end
