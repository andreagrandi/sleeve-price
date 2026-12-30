import { readFile, writeFile } from 'node:fs/promises';
import { parse } from 'ultrahtml';
import { querySelector, querySelectorAll } from 'ultrahtml/selector';

const attribute = (node, name) => node.attributes?.[name] ?? '';
const decode = (value) => value.replaceAll('&amp;', '&').replaceAll('&quot;', '"').replaceAll('&#39;', "'");
const routePath = (pathname) => {
  const route = pathname || '/';
  return route.startsWith('/') ? route : `/${route}`;
};

function isExcluded(document) {
  return querySelectorAll(document, 'meta').some((node) => {
    const name = attribute(node, 'name').toLowerCase();
    const content = attribute(node, 'content');
    return (
      attribute(node, 'http-equiv').toLowerCase() === 'refresh' ||
      ((name === 'robots' || name.includes('bot')) && /\b(?:noindex|none)\b/i.test(content))
    );
  });
}

function getCanonical(document, expected) {
  const link = querySelector(document, 'link[rel=canonical]');
  if (!link) return null;

  const href = decode(attribute(link, 'href'));
  if (!/^https?:\/\//i.test(href)) return null;

  let url;
  try {
    url = new URL(href);
  } catch {
    return null;
  }

  url.hash = '';
  if (url.origin !== expected.origin || url.href !== expected.href) return null;
  return url.toString();
}

export function getIndexableCanonical({ html, expectedPath, siteUrl }) {
  const site = new URL(siteUrl);
  const expected = new URL(routePath(expectedPath), site);
  const document = parse(html);
  if (isExcluded(document)) return null;
  return getCanonical(document, expected);
}

export async function collectSitemapUrls({ dir, pages, siteUrl }) {
  const urls = new Set();

  for (const page of pages) {
    const route = routePath(page.pathname);
    const file = route.endsWith('/') ? `${route}index.html` : `${route}.html`;
    const html = await readFile(new URL(`.${file}`, dir), 'utf8');
    const canonical = getIndexableCanonical({ html, expectedPath: route, siteUrl });
    if (canonical) urls.add(canonical);
  }

  return [...urls].sort();
}

const escapeXml = (value) => value.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

export function renderSitemap(urls) {
  const entries = urls.map((url) => `  <url><loc>${escapeXml(url)}</loc></url>`).join('\n');
  return `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${entries}\n</urlset>\n`;
}

export default function sitemapIntegration() {
  let siteUrl;
  return {
    name: 'sleeve-price-sitemap',
    hooks: {
      'astro:config:done': ({ config }) => {
        siteUrl = config.site;
      },
      'astro:build:done': async ({ dir, pages }) => {
        if (!siteUrl) throw new Error('The sitemap integration requires astro.config.mjs to set site.');
        const urls = await collectSitemapUrls({ dir, pages, siteUrl });
        await writeFile(new URL('./sitemap.xml', dir), renderSitemap(urls), 'utf8');
      },
    },
  };
}
