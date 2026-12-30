import type { MarkdownInstance } from 'astro';

interface GuideFrontmatter {
  title: string;
  description: string;
  heading: string;
  summary: string;
  answer: string;
  category: string;
  topic: string;
  task: string;
  readingMinutes: number;
  tipHeading: string;
  tip: string;
  screenshot: string;
  screenshotAlt: string;
  imageAlt: string;
  related: string[];
}

declare const __SLEEVEPRICE_APPROVED_GUIDES__: readonly string[];
declare const __SLEEVEPRICE_GUIDE_PREVIEW__: string;

const preview = __SLEEVEPRICE_GUIDE_PREVIEW__;
export const isGuidePreview = Boolean(preview);

const articles = import.meta.glob<MarkdownInstance<GuideFrontmatter>>('./articles/*.md', { eager: true });

export const guides = Object.entries(articles).flatMap(([path, { frontmatter, Content }]) => {
  const slug = path.slice('./articles/'.length, -'.md'.length);
  if (preview !== 'all' && preview !== slug && !__SLEEVEPRICE_APPROVED_GUIDES__.includes(slug)) return [];

  const href = `/guides/${slug}/`;
  return [{ ...frontmatter, slug, href, art: `${href}art.png`, Content }];
});

export type Guide = (typeof guides)[number];
