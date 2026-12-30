export const pagePaths = {
  home: { en: '/', it: '/it/' },
  about: { en: '/about/', it: '/it/info/' },
  resources: { en: '/resources/', it: '/it/risorse/' },
  privacy: { en: '/privacy/', it: '/it/privacy/' },
};

export type Locale = keyof typeof pagePaths.home;

export function navigationLinks(locale: Locale) {
  return [
    { href: pagePaths.about[locale], label: locale === 'it' ? 'Info' : 'About' },
    { href: pagePaths.resources[locale], label: locale === 'it' ? 'Risorse' : 'Resources' },
    { href: pagePaths.privacy[locale], label: 'Privacy' },
  ];
}
