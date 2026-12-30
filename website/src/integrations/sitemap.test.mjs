import assert from 'node:assert/strict';
import test from 'node:test';
import { getIndexableCanonical, renderSitemap } from './sitemap.mjs';

const siteUrl = 'https://sleeveprice.app';
const page = (head) => `<html><head>${head}</head><body>Page</body></html>`;
const canonical = (href, extra = '') => page(`${extra}<link rel='canonical' href='${href}'>`);

test('includes a public page with an absolute self-canonical URL', () => {
  assert.equal(
    getIndexableCanonical({ html: canonical(`${siteUrl}/resources/`), expectedPath: '/resources/', siteUrl }),
    `${siteUrl}/resources/`,
  );
});

test('excludes an alias whose canonical URL points at another route', () => {
  assert.equal(
    getIndexableCanonical({ html: canonical(`${siteUrl}/resources/`), expectedPath: '/alias/', siteUrl }),
    null,
  );
});

test('excludes relative canonicals and noindex drafts', () => {
  assert.equal(getIndexableCanonical({ html: canonical('/draft/'), expectedPath: '/draft/', siteUrl }), null);
  assert.equal(
    getIndexableCanonical({
      html: canonical(`${siteUrl}/draft/`, "<meta name='robots' content='noindex'>"),
      expectedPath: '/draft/',
      siteUrl,
    }),
    null,
  );
});

test('excludes none directives and HTML redirects', () => {
  assert.equal(
    getIndexableCanonical({
      html: canonical(`${siteUrl}/draft/`, "<meta name='robots' content='none'>"),
      expectedPath: '/draft/',
      siteUrl,
    }),
    null,
  );
  assert.equal(
    getIndexableCanonical({
      html: canonical(`${siteUrl}/old/`, "<meta http-equiv='refresh' content='0;url=/new/'>"),
      expectedPath: '/old/',
      siteUrl,
    }),
    null,
  );
});

test('escapes XML sitemap locations', () => {
  assert.match(renderSitemap([`${siteUrl}/?ref=one&source=two`]), /ref=one&amp;source=two/);
});
