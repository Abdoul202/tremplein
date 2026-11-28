const { defineConfig } = require('vitest/config');

module.exports = defineConfig({
  test: {
    globals: false,
    environment: 'node',
    exclude: ['**/node_modules/**', '**/dist/**', '**/.cache/**'],
    setupFiles: ['./test/setup.ts'],
    fileParallelism: false,
    hookTimeout: 120000,
    testTimeout: 60000,
  },
});
