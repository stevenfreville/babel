// Extension Temps d'écran « ShieldAction » (bundle app.calamity.ShieldAction, créé chez Apple avec Family Controls et le groupe
// group.app.calamity). Le nom du dossier fixe l'identifiant : ne pas le renommer.
/** @type {import('@bacons/apple-targets/app.plugin').ConfigFunction} */
module.exports = (config) => ({
  type: 'shield-action',
  name: 'ShieldAction',
  bundleIdentifier: '.ShieldAction',
  deploymentTarget: config.ios.deploymentTarget,
  entitlements: {
    'com.apple.developer.family-controls': true,
    'com.apple.security.application-groups': config.ios.entitlements['com.apple.security.application-groups'],
  },
});
