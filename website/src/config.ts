const appStoreId = '6848826272';
export const APP_STORE_URL = appStoreId ? `https://apps.apple.com/app/id${appStoreId}` : '';

const appStoreProviderToken = '128697439';
const appStoreCampaigns: Record<string, string> = {
  '/': 'web_home_en',
  '/it/': 'web_home_it',
  '/guides/': 'web_guides',
  '/guides/identify-a-pressing/': 'web_pressing',
  '/guides/no-barcode/': 'web_no_barcode',
  '/guides/vinyl-value/': 'web_value',
  '/guides/vinyl-grading/': 'web_grading',
};

export function appStoreUrlForPage(pathname: string) {
  const campaign = appStoreCampaigns[pathname];
  if (!APP_STORE_URL || !campaign) return APP_STORE_URL;

  const url = new URL(`https://apps.apple.com/app/apple-store/id${appStoreId}`);
  url.searchParams.set('pt', appStoreProviderToken);
  url.searchParams.set('ct', campaign);
  url.searchParams.set('mt', '8');
  return url.href;
}

export const SOURCE_CODE_URL = 'https://github.com/andreagrandi/sleeve-price';

export const DISCOGS_DISCLAIMER = {
  en: 'Sleeve Price uses the Discogs API but is not affiliated with, sponsored or endorsed by Discogs.',
  it: "Sleeve Price usa l'API di Discogs. Discogs non è affiliata a Sleeve Price e non sponsorizza né approva l'app.",
};
