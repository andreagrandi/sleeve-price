import { defineConfig } from 'astro/config';
import tailwindcss from '@tailwindcss/vite';
import sitemap from './src/integrations/sitemap.mjs';

const guidePreview = process.env.GUIDE_PREVIEW?.trim() || '';
// Add each filename without its extension after the maintainer approves that guide.
const approvedGuideSlugs = ['identify-a-pressing', 'no-barcode', 'vinyl-value', 'vinyl-grading'];

export default defineConfig({
  site: 'https://sleeveprice.app',
  output: 'static',
  outDir: guidePreview ? './.guide-preview' : './dist',
  integrations: [sitemap()],
  vite: {
    define: {
      __SLEEVEPRICE_APPROVED_GUIDES__: JSON.stringify(approvedGuideSlugs),
      __SLEEVEPRICE_GUIDE_PREVIEW__: JSON.stringify(guidePreview),
    },
    plugins: [tailwindcss()],
  },
});
