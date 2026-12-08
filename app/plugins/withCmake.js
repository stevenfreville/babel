// La compilation Android passe par la CMake récente du SDK (3.31, avec ninja 1.12) :
// celle par défaut (3.22, ninja 1.10) échoue sous Windows (« failed recompaction: Permission denied »).
// Écrit cmake.dir dans android/local.properties si cette version est installée sur la machine.
//
// Et des noms de fichiers objets courts (CMAKE_OBJECT_PATH_MAX) : sans ça, un fichier de
// react-native-gesture-handler dépasse les 260 caractères de Windows (331), même depuis C:\dev.
// Au-delà de cette longueur, CMake remplace le dossier source par une empreinte.
const fs = require('node:fs');
const path = require('node:path');
const { withAppBuildGradle, withDangerousMod } = require('expo/config-plugins');

const VERSION = '3.31.6';

const OBJECT_PATH_MAX = 240;
const MARK = '-DCMAKE_OBJECT_PATH_MAX';

function withShortObjectPaths(config) {
  return withAppBuildGradle(config, (cfg) => {
    if (!cfg.modResults.contents.includes(MARK)) {
      cfg.modResults.contents = cfg.modResults.contents.replace(
        /defaultConfig \{/,
        `defaultConfig {
        externalNativeBuild { cmake { arguments "${MARK}=${OBJECT_PATH_MAX}" } }`,
      );
    }
    return cfg;
  });
}

module.exports = function withCmake(config) {
  config = withShortObjectPaths(config);
  return withDangerousMod(config, [
    'android',
    (cfg) => {
      const sdk = process.env.ANDROID_HOME || process.env.ANDROID_SDK_ROOT;
      const dir = sdk && path.join(sdk, 'cmake', VERSION);
      if (!dir || !fs.existsSync(dir)) {
        console.warn(`[withCmake] CMake ${VERSION} absente du SDK : sdkmanager "cmake;${VERSION}"`);
        return cfg;
      }
      const file = path.join(cfg.modRequest.platformProjectRoot, 'local.properties');
      const lines = fs.existsSync(file) ? fs.readFileSync(file, 'utf8').split(/\r?\n/).filter((l) => l && !l.startsWith('cmake.dir=')) : [];
      lines.push(`cmake.dir=${dir.split(path.sep).join('/')}`);
      fs.writeFileSync(file, lines.join('\n') + '\n');
      return cfg;
    },
  ]);
};
