// Ce qui reste hors du projet iOS. Android garde tout.
//
// Firebase n'y entre qu'avec son GoogleService-Info.plist (plugins/withFirebaseIfConfigured.js). Sans lui, ses
// pods restent dehors : Firebase 13 passe par Swift Package Manager et demande des frameworks dynamiques, un
// chantier à part.
//
// RevenueCat : rien à vendre sur iPhone (plusReady vaut faux hors Android, src/plus.ts). Son pod demande en
// plus PurchasesHybridCommon 21.3.0, introuvable sur CocoaPods (vérifié le 14 décembre 2026).
const ios = require('./app.json').expo.ios ?? {};
const firebase = ios.googleServicesFile ? {} : { platforms: { ios: null } };

module.exports = {
  dependencies: {
    '@react-native-firebase/app': firebase,
    '@react-native-firebase/crashlytics': firebase,
    'react-native-purchases': { platforms: { ios: null } },
  },
};
