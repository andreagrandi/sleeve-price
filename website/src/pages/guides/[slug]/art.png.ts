import type { APIRoute } from 'astro';
import sharp from 'sharp';
import { guides } from '../../../guides/guides';

export function getStaticPaths() {
  return guides.map(({ slug }) => ({ params: { slug } }));
}

// Keep the source illustrations out of public so only visible guides get a share image.
const artwork = import.meta.glob<string>('../../../guides/artwork/*.svg', {
  query: '?raw',
  import: 'default',
  eager: true,
});

export const GET: APIRoute = async ({ params }) => {
  const svg = artwork[`../../../guides/artwork/${params.slug}.svg`];
  if (!svg) throw new Error(`Missing guide illustration for ${params.slug}`);

  const png = await sharp(Buffer.from(svg)).png().toBuffer();
  return new Response(new Uint8Array(png), { headers: { 'Content-Type': 'image/png' } });
};
