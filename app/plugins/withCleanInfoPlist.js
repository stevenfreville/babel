// iPhone seulement. Repris d'Unfried (plugins/withCleanInfoPlist.js).
//
// La version de dev (expo-dev-client) ajoute NSLocalNetworkUsageDescription et NSBonjourServices pour trouver
// Metro sur le Wi-Fi. Apple les refuse sans raison dans une version du store. Les retirer au prebuild les ôterait
// aussi de la version de dev, qui ne trouverait plus Metro : on les retire donc à la compilation, hors Debug.
//
// La phase lit l'Info.plist déjà traité (déclaré en entrée) et se place en fin de cible, après les extensions.
// Elle fait échouer la compilation si le plist manque, plutôt que de laisser partir les clés.
// scripts/verify-ios-archive.sh vérifie l'archive.
const fs = require('node:fs');
const xcode = require('xcode');
const { withFinalizedMod, IOSConfig } = require('expo/config-plugins');

const PHASE_NAME = '[Calamity] Strip local network keys for Release';

const SCRIPT = `if [ "\${CONFIGURATION}" != "Debug" ]; then
  PLIST="\${BUILT_PRODUCTS_DIR}/\${INFOPLIST_PATH}"
  if [ ! -f "$PLIST" ]; then
    echo "error: $PLIST not found, can't strip the local network keys"
    exit 1
  fi
  /usr/libexec/PlistBuddy -c "Delete :NSLocalNetworkUsageDescription" "$PLIST" 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Delete :NSBonjourServices" "$PLIST" 2>/dev/null || true
fi
`;

module.exports = function withCleanInfoPlist(config) {
  return withFinalizedMod(config, [
    'ios',
    (cfg) => {
      const pbxprojPath = IOSConfig.Paths.getPBXProjectPath(cfg.modRequest.projectRoot);
      const project = xcode.project(pbxprojPath);
      project.parseSync();
      const { uuid, target } = IOSConfig.XcodeUtils.getApplicationNativeTarget({
        project,
        projectName: cfg.modRequest.projectName,
      });

      // Un prebuild sans --clean garde l'ancienne phase : on la remet à la fin au lieu d'en ajouter une seconde.
      const phases = target.buildPhases;
      const idx = phases.findIndex((p) => p.comment === PHASE_NAME);
      if (idx === -1) {
        project.addBuildPhase([], 'PBXShellScriptBuildPhase', PHASE_NAME, uuid, {
          shellPath: '/bin/sh',
          shellScript: SCRIPT,
          inputPaths: ['"$(BUILT_PRODUCTS_DIR)/$(INFOPLIST_PATH)"'],
        });
      } else {
        phases.push(phases.splice(idx, 1)[0]);
      }

      fs.writeFileSync(pbxprojPath, project.writeSync());
      return cfg;
    },
  ]);
};
