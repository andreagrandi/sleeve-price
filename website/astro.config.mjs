import { defineConfig } from 'astro/config';
import tailwindcss from '@tailwindcss/vite';
import sitemap from './src/integrations/sitemap.mjs';

export default defineConfig({
  site: 'https://sleeveprice.app',
  output: 'static',
  outDir: './dist',
  integrations: [sitemap()],
  vite: {
    plugins: [tailwindcss()],
  },
});
