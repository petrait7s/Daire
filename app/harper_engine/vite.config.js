import { defineConfig } from 'vite';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';

const here = dirname(fileURLToPath(import.meta.url));

export default defineConfig({
  base: './',
  build: {
    outDir: resolve(here, '../assets/harper'),
    emptyOutDir: true,
    target: 'es2022',
  },
});
