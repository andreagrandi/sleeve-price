import assert from "node:assert/strict";
import { mkdtemp, readFile, readdir, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import test, { after, before } from "node:test";
import { build } from "astro";
import { parse } from "ultrahtml";
import { querySelector, querySelectorAll } from "ultrahtml/selector";

const websiteRoot = resolve(fileURLToPath(new URL("../..", import.meta.url)));
const siteUrl = "https://sleeveprice.app";
const approvedSlug = "identify-a-pressing";
const gradingSlug = "vinyl-grading";
const pendingSlugs = ["no-barcode", "vinyl-value", gradingSlug];
const buildOutputs = new Map();

async function buildSite({ approval, preview } = {}) {
  const output = await mkdtemp(join(tmpdir(), "sleeve-price-guides-"));

  try {
    await build({
      root: websiteRoot,
      outDir: output,
      logLevel: "silent",
      vite: {
        define: {
          __SLEEVEPRICE_APPROVED_GUIDES__: JSON.stringify(approval ? [approval] : []),
          __SLEEVEPRICE_GUIDE_PREVIEW__: JSON.stringify(preview ?? ""),
        },
      },
    });
  } catch (error) {
    await rm(output, { recursive: true, force: true });
    throw error;
  }

  return output;
}

async function outputPaths(directory) {
  const entries = await readdir(directory, { recursive: true });
  return entries.map((path) => path.replaceAll("\\", "/"));
}

async function readOutput(directory, pathname) {
  try {
    return await readFile(join(directory, pathname), "utf8");
  } catch (error) {
    if (error.code === "ENOENT") return null;
    throw error;
  }
}

async function pagePaths(directory) {
  const files = await outputPaths(directory);
  return files.filter((path) => path.endsWith(".html"));
}

before(async () => {
  buildOutputs.set("empty", await buildSite());
  buildOutputs.set("approved", await buildSite({ approval: approvedSlug }));
  buildOutputs.set("preview", await buildSite({ preview: "all" }));
});

after(async () => {
  await Promise.all([...buildOutputs.values()].map((directory) => rm(directory, { recursive: true, force: true })));
});

test("keeps drafts out of the build, navigation and sitemap when no guide is approved", async () => {
  const directory = buildOutputs.get("empty");
  const files = await pagePaths(directory);
  const sitemap = await readOutput(directory, "sitemap.xml");
  const filesInOutput = await outputPaths(directory);

  assert.equal(filesInOutput.some((path) => path.startsWith("guides/")), false);
  assert.equal(sitemap.includes("/guides/"), false);

  for (const path of files) {
    const html = await readOutput(directory, path);
    assert.equal(html.includes('href="/guides/"'), false, path);
  }
});

test("publishes only the approved guide and exposes it in navigation and sitemap", async () => {
  const directory = buildOutputs.get("approved");
  const files = await pagePaths(directory);
  const guideFiles = files.filter((path) => path.startsWith("guides/"));
  const sitemap = await readOutput(directory, "sitemap.xml");

  assert.deepEqual(guideFiles.sort(), ["guides/identify-a-pressing/index.html", "guides/index.html"]);
  assert.match(sitemap, new RegExp(`${siteUrl}/guides/`));
  assert.match(sitemap, new RegExp(`${siteUrl}/guides/${approvedSlug}/`));

  const filesInOutput = await outputPaths(directory);
  assert.equal(filesInOutput.includes(`guides/${approvedSlug}/art.png`), true);

  for (const slug of pendingSlugs) {
    assert.equal(filesInOutput.some((path) => path.startsWith(`guides/${slug}/`)), false, slug);
    assert.equal(sitemap.includes(`/guides/${slug}/`), false, slug);
  }

  const index = await readOutput(directory, "guides/index.html");
  assert.match(index, /href="\/guides\/identify-a-pressing\/"/);
  for (const slug of pendingSlugs) assert.equal(index.includes(slug), false, slug);

  const homepage = await readOutput(directory, "index.html");
  assert.match(homepage, /href="\/guides\/"/);
  assert.match(await readOutput(directory, "it/index.html"), /href="\/guides\/"/);
});

test("keeps a private preview noindex and out of the sitemap", async () => {
  const directory = buildOutputs.get("preview");
  const sitemap = await readOutput(directory, "sitemap.xml");

  for (const slug of pendingSlugs) {
    const preview = await readOutput(directory, `guides/${slug}/index.html`);
    assert.ok(preview, slug);
    const robots = querySelector(parse(preview), 'meta[name="robots"]');
    assert.match(robots.attributes.content, /\bnoindex\b/);
    assert.equal(sitemap.includes(`/guides/${slug}/`), false, slug);
  }
});

test("all App Store badges and footer links use the campaign for their page", async () => {
  const app = "https://apps.apple.com/app/id6848826272";
  for (const [build, path, count, campaign] of [
    ["empty", "", 4, "web_home_en"],
    ["approved", "about/", 2, null],
    ["approved", "", 4, "web_home_en"],
    ["approved", "it/", 4, "web_home_it"],
    ["approved", "guides/", 2, "web_guides"],
    ["approved", "guides/identify-a-pressing/", 3, "web_pressing"],
    ["preview", "guides/no-barcode/", 3, "web_no_barcode"],
    ["preview", "guides/vinyl-value/", 3, "web_value"],
    ["preview", `guides/${gradingSlug}/`, 3, "web_grading"],
  ]) {
    const document = parse(await readOutput(buildOutputs.get(build), `${path}index.html`));
    const links = querySelectorAll(document, "a")
      .map((node) => node.attributes.href?.replaceAll("&amp;", "&"))
      .filter((href) => href?.startsWith("https://apps.apple.com/"));
    const expected = campaign
      ? `https://apps.apple.com/app/apple-store/id6848826272?pt=128697439&ct=${campaign}&mt=8`
      : app;
    assert.deepEqual(links, Array(count).fill(expected), `${build} /${path}`);
  }
});

function text(node) {
  return node?.children?.map((child) => child.value ?? text(child)).join("") ?? "";
}

test("renders article metadata and structured content for the approved guide", async () => {
  const directory = buildOutputs.get("approved");
  const html = await readOutput(directory, `guides/${approvedSlug}/index.html`);
  const document = parse(html);
  const titleNode = querySelector(document, "title");
  const descriptionNode = querySelectorAll(document, "meta").find(
    (node) => node.attributes?.name === "description",
  );
  const canonicalNode = querySelectorAll(document, "link").find(
    (node) => node.attributes?.rel === "canonical",
  );
  const meta = (name, value) => querySelectorAll(document, "meta").find(
    (node) => node.attributes?.[name] === value,
  )?.attributes?.content;
  const jsonLd = querySelectorAll(document, 'script[type="application/ld+json"]').map(text).join(" ");

  assert.equal(text(titleNode), "How to identify a vinyl pressing | Sleeve Price");
  assert.equal(
    descriptionNode?.attributes?.content,
    "Compare the label, catalogue number and runout to tell which vinyl pressing you have, even when similar releases share a cover and barcode.",
  );
  assert.equal(canonicalNode?.attributes?.href, `${siteUrl}/guides/${approvedSlug}/`);
  assert.equal(meta("property", "og:title"), text(titleNode));
  assert.equal(meta("property", "og:description"), descriptionNode?.attributes?.content);
  assert.equal(meta("property", "og:url"), `${siteUrl}/guides/${approvedSlug}/`);
  assert.equal(meta("property", "og:image"), `${siteUrl}/guides/${approvedSlug}/art.png`);
  assert.equal(meta("name", "twitter:title"), text(titleNode));
  assert.equal(meta("name", "twitter:description"), descriptionNode?.attributes?.content);
  assert.equal(querySelectorAll(document, "h1").length, 1);
  assert.match(jsonLd, /BreadcrumbList/);
  assert.match(jsonLd, /Article/);

  const indexDocument = parse(await readOutput(directory, "guides/index.html"));
  const indexTitle = querySelector(indexDocument, "title");
  const indexJsonLd = querySelectorAll(indexDocument, 'script[type="application/ld+json"]').map(text).join(" ");
  const indexCanonical = querySelectorAll(indexDocument, "link").find(
    (node) => node.attributes?.rel === "canonical",
  );
  assert.notEqual(text(indexTitle), text(titleNode));
  assert.equal(indexCanonical?.attributes?.href, `${siteUrl}/guides/`);
  assert.equal(querySelectorAll(indexDocument, "h1").length, 1);
  assert.doesNotMatch(indexJsonLd, /Article/);
});

test("compares record, sound and sleeve grades between the opening answer and the article", async () => {
  const directory = buildOutputs.get("preview");
  const html = await readOutput(directory, `guides/${gradingSlug}/index.html`);
  assert.ok(html);

  const document = parse(html);
  const intro = querySelector(document, ".guide-article-intro");
  const grades = querySelector(document, "#grades");
  const reading = querySelector(document, ".guide-reading");
  assert.match(text(intro), /Media: VG\+, Sleeve: VG/);
  assert.match(text(reading), /Media: VG, Sleeve: VG\+/);
  assert.ok(intro.loc[0].start < grades.loc[0].start);
  assert.ok(grades.loc[0].start < reading.loc[0].start);

  const table = querySelector(grades, "table");
  assert.ok(text(querySelector(table, "caption")).trim());
  assert.match(querySelector(table, "a").attributes.href, /support\.discogs\.com\/hc\/en-us\/articles\/360001566193/);
  const columns = querySelectorAll(table, 'th[scope="col"]').map(text);
  assert.equal(columns.length, 4);
  assert.match(columns.join(" "), /grade.*record.*listen.*sleeve/i);
  assert.deepEqual(querySelectorAll(table, 'th[scope="row"] .guide-grade-name').map(text), [
    "M, Mint", "NM or M-, Near Mint", "VG+, Very Good Plus", "VG, Very Good",
    "G+ or G, Good Plus or Good", "F or P, Fair or Poor",
  ]);
  for (const row of querySelectorAll(table, "tbody tr")) {
    assert.equal(querySelectorAll(row, "td").length, 3);
  }
});
