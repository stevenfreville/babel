// Firebase (Crashlytics) sur iPhone seulement une fois son GoogleService-Info.plist là.
//
// Le projet Firebase calamity-cite n'a pas encore d'appli iOS (14 décembre). Sans `ios.googleServicesFile`,
// le plugin de @react-native-firebase/app arrête le prebuild iOS. Ici, sans ce champ, on ne passe que ses
// trois étapes Android : Android reste exactement comme avec "@react-native-firebase/app" seul.
// Les pods Firebase restent hors d'iOS au même moment (react-native.config.js).
//
// Pour brancher Firebase sur iPhone : poser le plist dans app/, puis mettre
// "googleServicesFile": "./GoogleService-Info.plist" dans le bloc ios d'app.json.
const path = require('node:path');
const { withPlugins } = require('expo/config-plugins');
const withFirebaseApp = require('@react-native-firebase/app/app.plugin.js');
// Les étapes Android ne sont pas exportées par le paquet : on les prend par leur chemin.
const android = require(path.join(path.dirname(require.resolve('@react-native-firebase/app/package.json')), 'plugin/build/android'));

module.exports = function withFirebaseIfConfigured(config) {
  if (config.ios?.googleServicesFile) return withFirebaseApp(config);
  return withPlugins(config, [
    android.withBuildscriptDependency,
    android.withApplyGoogleServicesPlugin,
    android.withCopyAndroidGoogleServices,
  ]);
};
