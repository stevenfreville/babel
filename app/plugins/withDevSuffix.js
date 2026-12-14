const fs = require('fs');
const path = require('path');
const { withAppBuildGradle, withDangerousMod } = require('expo/config-plugins');

// La version de dev s'installe à côté de celle du Play Store : `app.calamity.dev`, « Calamity Dev » sur
// l'écran d'accueil. Les deux ont leur propre cité, leurs propres autorisations, et la version du Play Store
// (signée par Google) ne bute plus sur la signature de debug.
//
// Firebase (Crashlytics) ne sert qu'à la version de sortie : en dev, la tâche Google Services est coupée,
// sinon elle cherche `app.calamity.dev` dans google-services.json et la compilation échoue. Sans Firebase,
// Crashlytics s'éteint tout seul au lancement (son init attrape l'erreur) et src/stats.ts ne l'appelle pas.

const SUFFIX = '.dev';
const NAME = 'Calamity Dev';
const MARKER = 'applicationIdSuffix';

const DEBUG_TYPE = `    buildTypes {
        debug {
            signingConfig signingConfigs.debug`;

const SKIP_FIREBASE = `
// Firebase seulement pour la version de sortie (plugins/withDevSuffix.js).
tasks.configureEach { task ->
    if (task.name == 'processDebugGoogleServices') task.enabled = false
}
`;

function withSuffix(config) {
  return withAppBuildGradle(config, (cfg) => {
    if (cfg.modResults.language !== 'groovy') {
      throw new Error('[withDevSuffix] expected a groovy app/build.gradle');
    }
    if (cfg.modResults.contents.includes(MARKER)) return cfg; // prebuild sans --clean : déjà fait
    if (!cfg.modResults.contents.includes(DEBUG_TYPE)) {
      throw new Error(`[withDevSuffix] bloc introuvable dans app/build.gradle, le modèle d'Expo a changé :\n${DEBUG_TYPE}`);
    }
    cfg.modResults.contents = cfg.modResults.contents.replace(
      DEBUG_TYPE,
      `${DEBUG_TYPE}\n            applicationIdSuffix '${SUFFIX}'`,
    ) + SKIP_FIREBASE;
    return cfg;
  });
}

/** Le nom sous l'icône, dans les ressources propres au debug (elles passent devant celles de main). */
function withName(config) {
  return withDangerousMod(config, ['android', (cfg) => {
    const dir = path.join(cfg.modRequest.platformProjectRoot, 'app', 'src', 'debug', 'res', 'values');
    fs.mkdirSync(dir, { recursive: true });
    fs.writeFileSync(path.join(dir, 'strings.xml'),
      `<resources>\n  <string name="app_name">${NAME}</string>\n</resources>\n`);
    return cfg;
  }]);
}

module.exports = function withDevSuffix(config) {
  return withName(withSuffix(config));
};
