// Range la cité Godot exportée (godot-export/main, créé par scripts/sync-godot.sh) dans les assets Android,
// là où LibGodot la lit au démarrage (--path /main). Ainsi `expo prebuild --clean` ne la perd pas.
const fs = require('node:fs');
const path = require('node:path');
const { withDangerousMod } = require('expo/config-plugins');

module.exports = function withGodotAssets(config) {
  return withDangerousMod(config, [
    'android',
    (cfg) => {
      const src = path.join(cfg.modRequest.projectRoot, 'godot-export', 'main');
      const dest = path.join(cfg.modRequest.platformProjectRoot, 'app', 'src', 'main', 'assets', 'main');
      if (!fs.existsSync(src)) {
        console.warn('[withGodotAssets] godot-export/main manque : lancer `npm run sync-godot` avant de compiler.');
        return cfg;
      }
      fs.rmSync(dest, { recursive: true, force: true });
      fs.mkdirSync(dest, { recursive: true });
      fs.cpSync(src, dest, { recursive: true });
      return cfg;
    },
  ]);
};
