const { withAppBuildGradle } = require('expo/config-plugins');

// Signe les versions de sortie avec la clé d'envoi de Calamity au lieu de la clé de debug (repris de
// Scrolless). Pas de dossier android/ dans le dépôt : `expo prebuild` refait build.gradle, ce plugin y
// remet la signature à chaque fois.
//
// Le fichier de la clé et ses mots de passe sont dans ~/.gradle/gradle.properties de la machine qui
// compile (CALAMITY_UPLOAD_*), jamais dans le dépôt. Sans eux, la version de sortie est signée en debug :
// elle s'installe pour un essai, et le Play Store la refuse, ce qui est voulu.

const PROP = 'CALAMITY_UPLOAD_STORE_FILE';
const MARKER = PROP; // presence of the property name in the file means we already ran

const DEBUG_SIGNING_CONFIG = `    signingConfigs {
        debug {
            storeFile file('debug.keystore')
            storePassword 'android'
            keyAlias 'androiddebugkey'
            keyPassword 'android'
        }
    }`;

const SIGNING_CONFIGS = `    signingConfigs {
        debug {
            storeFile file('debug.keystore')
            storePassword 'android'
            keyAlias 'androiddebugkey'
            keyPassword 'android'
        }
        if (project.hasProperty('${PROP}')) {
            release {
                storeFile file(${PROP})
                storePassword CALAMITY_UPLOAD_STORE_PASSWORD
                keyAlias CALAMITY_UPLOAD_KEY_ALIAS
                keyPassword CALAMITY_UPLOAD_KEY_PASSWORD
            }
        }
    }`;

// The stock release buildType hardcodes the debug config (with a comment telling you to fix it).
const DEBUG_RELEASE_SIGNING = `        release {
            // Caution! In production, you need to generate your own keystore file.
            // see https://reactnative.dev/docs/signed-apk-android.
            signingConfig signingConfigs.debug`;

const RELEASE_SIGNING = `        release {
            signingConfig project.hasProperty('${PROP}') ? signingConfigs.release : signingConfigs.debug`;

module.exports = function withReleaseSigning(config) {
  return withAppBuildGradle(config, (cfg) => {
    if (cfg.modResults.language !== 'groovy') {
      throw new Error('[withReleaseSigning] expected a groovy app/build.gradle');
    }
    if (cfg.modResults.contents.includes(MARKER)) {
      return cfg; // prebuild without --clean: already applied
    }
    for (const [from, to] of [
      [DEBUG_SIGNING_CONFIG, SIGNING_CONFIGS],
      [DEBUG_RELEASE_SIGNING, RELEASE_SIGNING],
    ]) {
      if (!cfg.modResults.contents.includes(from)) {
        throw new Error(
          `[withReleaseSigning] could not find the expected block in app/build.gradle — the Expo ` +
            `template changed, update the plugin:\n${from}`,
        );
      }
      cfg.modResults.contents = cfg.modResults.contents.replace(from, to);
    }
    return cfg;
  });
};
