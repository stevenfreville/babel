// Depuis app/ : LOGIS_OUT=<dossier> npx vitest run --config ../tools/logis/vitest.config.mjs
import { fileURLToPath } from 'node:url';
const app = fileURLToPath(new URL('../../app/', import.meta.url));
export default {
  root: fileURLToPath(new URL('../..', import.meta.url)),
  resolve: { alias: { '@': `${app}src`, vitest: `${app}node_modules/vitest` } },
  test: { include: ['tools/logis/**/*.test.ts'], testTimeout: 600000 },
};
