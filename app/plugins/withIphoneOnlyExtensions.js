// iPhone seulement. Repris d'Unfried (plugins/withIphoneOnlyExtensions.js).
//
// Toutes les cibles (l'appli et chaque extension de targets/) en TARGETED_DEVICE_FAMILY=1. Les extensions
// créées par @bacons/apple-targets visent aussi l'iPad par défaut : une extension pour iPad dans une appli
// iPhone seulement, et la vérification d'Apple refuse (règle 2.3, sous un message trompeur sur
// UIRequiredDeviceCapabilities). withFinalizedMod passe après tous les autres, extensions comprises.
const fs = require('node:fs');
const xcode = require('xcode');
const { withFinalizedMod, IOSConfig } = require('expo/config-plugins');

const TYPES = new Set([
  'com.apple.product-type.application',
  'com.apple.product-type.app-extension',
  'com.apple.product-type.extensionkit-extension',
]);

module.exports = function withIphoneOnlyExtensions(config) {
  return withFinalizedMod(config, [
    'ios',
    (cfg) => {
      const pbxprojPath = IOSConfig.Paths.getPBXProjectPath(cfg.modRequest.projectRoot);
      const project = xcode.project(pbxprojPath);
      project.parseSync();
      const objects = project.hash.project.objects;
      const targets = objects.PBXNativeTarget || {};
      const lists = objects.XCConfigurationList || {};
      const configs = objects.XCBuildConfiguration || {};

      let updated = 0;
      for (const [uuid, target] of Object.entries(targets)) {
        if (uuid.endsWith('_comment') || typeof target !== 'object') continue;
        if (!TYPES.has(String(target.productType || '').replace(/"/g, ''))) continue;
        for (const entry of lists[target.buildConfigurationList]?.buildConfigurations ?? []) {
          const settings = configs[entry.value]?.buildSettings;
          if (!settings) continue;
          settings.TARGETED_DEVICE_FAMILY = '1';
          updated += 1;
        }
      }
      if (updated === 0) throw new Error('[withIphoneOnlyExtensions] aucune cible trouvée dans le projet Xcode.');

      fs.writeFileSync(pbxprojPath, project.writeSync());
      return cfg;
    },
  ]);
};
