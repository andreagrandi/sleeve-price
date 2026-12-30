import { guides } from './guides/guides';

export const pagePaths = {
  home: { en: '/', it: '/it/' },
  about: { en: '/about/', it: '/it/info/' },
  resources: { en: '/resources/', it: '/it/risorse/' },
  privacy: { en: '/privacy/', it: '/it/privacy/' },
};

export type Locale = keyof typeof pagePaths.home;

export function navigationLinks(locale: Locale) {
  return [
    ...(guides.length ? [{ href: '/guides/', label: locale === 'it' ? 'Guide in inglese' : 'Guides' }] : []),
    { href: pagePaths.about[locale], label: locale === 'it' ? 'Info' : 'About' },
    { href: pagePaths.resources[locale], label: locale === 'it' ? 'Risorse' : 'Resources' },
    { href: pagePaths.privacy[locale], label: 'Privacy' },
  ];
}
