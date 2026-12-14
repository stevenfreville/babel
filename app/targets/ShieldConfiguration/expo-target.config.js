// Extension Temps d'écran « ShieldConfiguration » (bundle app.calamity.ShieldConfiguration, créé chez Apple avec Family Controls et le groupe
// group.app.calamity). Le nom du dossier fixe l'identifiant : ne pas le renommer.
/** @type {import('@bacons/apple-targets/app.plugin').ConfigFunction} */
module.exports = (config) => ({
  type: 'shield-config',
  name: 'ShieldConfiguration',
  bundleIdentifier: '.ShieldConfiguration',
  deploymentTarget: config.ios.deploymentTarget,
  // La tour de l'écran de démarrage, en icône de l'écran de blocage.
  images: { tower: '../../assets/splash-tour.png' },
  entitlements: {
    'com.apple.developer.family-controls': true,
    'com.apple.security.application-groups': config.ios.entitlements['com.apple.security.application-groups'],
  },
});
