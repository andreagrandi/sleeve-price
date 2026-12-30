export const homePaths = { en: '/', it: '/it/' };
export type Locale = keyof typeof homePaths;

export function navigationLinks(locale: Locale) {
  return [
    { href: '/about/', label: locale === 'it' ? 'Info' : 'About' },
    { href: '/resources/', label: locale === 'it' ? 'Risorse' : 'Resources' },
    { href: '/privacy/', label: 'Privacy' },
  ];
}
