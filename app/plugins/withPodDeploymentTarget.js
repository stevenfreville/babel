// iPhone seulement. Repris d'Unfried (plugins/withPodDeploymentTarget.js).
//
// Depuis Xcode 27, un pod qui annonce une version d'iOS trop ancienne (« IPHONEOS_DEPLOYMENT_TARGET is set to
// 9.0, but the range of supported deployment target versions is 15.0 to 27.0 ») n'est plus un avertissement
// mais une erreur : la compilation s'arrête avant le premier fichier. L'appli demande déjà iOS 16.4, le minimum d'Expo 58
// (ios.deploymentTarget dans app.json), donc aucun pod ne tourne plus bas : on remonte chaque pod à ce plancher.
// Ceux qui demandent plus gardent leur valeur.
const fs = require('node:fs');
const path = require('node:path');
const { withDangerousMod } = require('expo/config-plugins');

const MARKER = 'calamity:pod-deployment-target';

function patch(target) {
  return `
    # ${MARKER} : voir plugins/withPodDeploymentTarget.js
    installer.pods_project.targets.each do |target|
      target.build_configurations.each do |build_config|
        current = build_config.build_settings['IPHONEOS_DEPLOYMENT_TARGET']
        if current.nil? || Gem::Version.new(current) < Gem::Version.new('${target}')
          build_config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '${target}'
        end
      end
    end
`;
}

module.exports = function withPodDeploymentTarget(config) {
  return withDangerousMod(config, [
    'ios',
    (cfg) => {
      const target = cfg.ios?.deploymentTarget;
      if (!target) throw new Error('[withPodDeploymentTarget] ios.deploymentTarget manque dans app.json');
      const podfilePath = path.join(cfg.modRequest.platformProjectRoot, 'Podfile');
      const podfile = fs.readFileSync(podfilePath, 'utf8');
      if (podfile.includes(MARKER)) return cfg;

      // Dans le post_install qui existe, juste après react_native_post_install : un second post_install
      // remplacerait le premier et perdrait les réglages de React Native.
      const anchor = /^([ \t]*)react_native_post_install\([\s\S]*?\n\1\)[ \t]*\n/m;
      if (!anchor.test(podfile)) {
        throw new Error('[withPodDeploymentTarget] react_native_post_install introuvable dans ios/Podfile : le modèle a changé.');
      }
      fs.writeFileSync(podfilePath, podfile.replace(anchor, (match) => match + patch(target)));
      return cfg;
    },
  ]);
};
