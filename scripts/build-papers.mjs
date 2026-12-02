import {readFileSync, writeFileSync, mkdirSync, existsSync} from 'node:fs';
import {dirname, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const origin = 'https://venkat-rj.github.io';
const author = 'Venkateshwar Reddy Jambula';
export const escapeHtml = value => String(value).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const jsonHtml = value => JSON.stringify(value, null, 2).replace(/</g, '\\u003c');
const cleanText = (value, name) => {
  if (typeof value !== 'string' || !value.trim()) throw new Error(`Missing ${name}`);
  return value;
};

export function safeResource(value) {
  const url = new URL(value, origin);
  const pinnedSources = new Set([
    "https://raw.githubusercontent.com/Venkat-RJ/Venkat-RJ.github.io/f1d2f28d87df952c4ac7b163d57d65215d9735f2/release-artifacts/balanced-grids-v2/Balanced_Grids_Source_v2.zip",
    "https://raw.githubusercontent.com/Venkat-RJ/Venkat-RJ.github.io/99e79f05a292f6694c9897fa5d4023a775db2ec6/release-artifacts/restricted-swaps-v2/Restricted_Swaps_Source_v2.zip",
    "https://raw.githubusercontent.com/Venkat-RJ/Venkat-RJ.github.io/99e79f05a292f6694c9897fa5d4023a775db2ec6/release-artifacts/hypergraph-cycle-bases-v2/Hypergraph_Cycle_Bases_Source_v2.zip",
    "https://raw.githubusercontent.com/Venkat-RJ/Venkat-RJ.github.io/4414bc17cff9004b8ecc5eacab9c32557561e3b4/release-artifacts/carmichael-divisor-bounds-v2/Carmichael_Divisor_Bounds_Source_v2.zip",
  ]);
  if (url.protocol !== 'https:' || (!['venkat-rj.github.io', 'zenodo.org', 'doi.org'].includes(url.hostname) && !pinnedSources.has(url.href)) || url.username || url.password) {
    throw new Error(`Unsupported publication resource: ${value}`);
  }
  return url.href;
}

export function validatePaper(paper) {
  for (const key of ['id', 'slug', 'title', 'category', 'kind', 'summary', 'scope']) cleanText(paper[key], key);
  if (!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(paper.slug)) throw new Error(`Invalid slug: ${paper.slug}`);
  if (!Number.isInteger(paper.pages) || paper.pages < 1) throw new Error(`Invalid page count: ${paper.slug}`);
  const p = paper.publication;
  if (!p || !['published','public_manuscript'].includes(p.status)) throw new Error(`No public publication state: ${paper.slug}`);
  if (!/^\d{4}-\d{2}-\d{2}$/.test(p.date) || !Number.isFinite(Date.parse(p.date))) throw new Error(`Invalid publication date: ${paper.slug}`);
  safeResource(p.pdf_url);
  if (p.status === 'published') {
    if (p.verified !== true) throw new Error(`No verified publication: ${paper.slug}`);
    if (!/^10\.5281\/zenodo\.\d+$/.test(p.doi)) throw new Error(`Invalid Zenodo DOI: ${paper.slug}`);
    safeResource(p.record_url);
    if (p.source_url) safeResource(p.source_url);
    const record = new URL(p.record_url);
    if (record.hostname !== 'zenodo.org' || record.pathname !== `/records/${p.doi.split('.').at(-1)}`) {
      throw new Error(`DOI and record do not match: ${paper.slug}`);
    }
  } else {
    if (p.doi || p.record_url || p.source_url) throw new Error(`Unregistered manuscript has publication links: ${paper.slug}`);
    if (p.pdf_url !== `/papers/${paper.slug}/paper.pdf` || !/^[a-f0-9]{64}$/.test(p.pdf_sha256)) throw new Error(`Missing reviewed local PDF: ${paper.slug}`);
    if (!['Manuscript','Technical note'].includes(paper.kind)) throw new Error(`Invalid manuscript label: ${paper.slug}`);
    cleanText(paper.formal_scope,'formal scope');
  }
  return paper;
}

export function publicPapers(data) {
  if (data.private_staging_only) throw new Error('Private staging metadata is not a public publication manifest.');
  if (!Array.isArray(data.papers)) throw new Error('Missing papers array');
  const rows = data.papers.filter(p => ['published','public_manuscript'].includes(p.publication?.status)).map(validatePaper);
  for (const key of ['id', 'slug']) {
    if (new Set(rows.map(p => p[key])).size !== rows.length) throw new Error(`Duplicate ${key}`);
  }
  const dois = rows.filter(p => p.publication.status === 'published').map(p => p.publication.doi);
  if (new Set(dois).size !== dois.length) throw new Error('Duplicate DOI');
  return rows.sort((a, b) => b.publication.date.localeCompare(a.publication.date) || a.title.localeCompare(b.title));
}
export const publishedPapers = data => publicPapers(data).filter(p => p.publication.status === 'published');

function documentHead(title, description, path, extra = '') {
  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${escapeHtml(title)} | ${author}</title>
  <meta name="description" content="${escapeHtml(description)}">
  <meta name="author" content="${author}">
  <meta property="og:title" content="${escapeHtml(title)}">
  <meta property="og:description" content="${escapeHtml(description)}">
  <meta property="og:url" content="${origin}${path}">
  <meta name="twitter:card" content="summary">
  <link rel="canonical" href="${origin}${path}">
  <link rel="icon" href="/favicon.ico">
  <link rel="stylesheet" href="/style.css?v=20261130-mobile-grid">
  <link rel="stylesheet" href="/papers/papers.css">
${extra}
</head>`;
}

const footer = `<footer><span>${author}</span><a href="https://orcid.org/0009-0007-6740-2150">ORCID</a><a href="/#writing">All writing</a></footer>`;
const formatDate = date => new Intl.DateTimeFormat('en-GB', {day:'numeric',month:'long',year:'numeric',timeZone:'UTC'}).format(new Date(`${date}T00:00:00Z`));

export function renderIndex(rows, {preview = false} = {}) {
  if (!preview) rows.forEach(validatePaper);
  const categories = [...new Set(rows.map(p => p.category))].sort();
  const cards = rows.map(p => `<article class="paper-card" data-paper-card data-category="${escapeHtml(p.category)}" data-search="${escapeHtml(`${p.title} ${p.category} ${p.summary} ${p.scope}`.toLowerCase())}">
          <p class="paper-card-label">${escapeHtml(p.category)} · ${escapeHtml(p.kind)}</p>
          <h2><a href="./${p.slug}/">${escapeHtml(p.title)}</a></h2>
          <p class="paper-card-summary">${escapeHtml(p.summary)}</p>
          <p class="paper-card-meta">${preview ? 'Manuscript preview' : `<time datetime="${p.publication.date}">${formatDate(p.publication.date)}</time>`} · ${p.pages} pages</p>${!preview && p.publication.status === 'public_manuscript' ? '\n          <p class="paper-card-status">DOI registration pending</p>' : ''}
          <div class="paper-card-links"><a href="./${p.slug}/">Read more</a>${preview ? '' : `<a href="${escapeHtml(safeResource(p.publication.pdf_url))}">PDF</a>${p.publication.status === 'published' ? `<a href="https://doi.org/${p.publication.doi}" aria-label="DOI for ${escapeHtml(p.title)}">DOI</a>` : ''}`}</div>
        </article>`).join('\n');
  return `${documentHead(preview ? 'Manuscript previews' : 'Mathematics papers', 'Mathematics preprints and proof notes by Venkateshwar Reddy Jambula, with PDFs, citations and supporting material.', '/papers/', preview ? '  <meta name="robots" content="noindex,nofollow">' : '')}
<body class="papers-page">
  <a class="skip" href="#main">Skip to papers</a>
  <div class="page">
    <header class="site-header"><a class="home-link" href="/">Venkat Reddy</a><nav aria-label="Paper navigation"><a href="/">Home</a><a href="/#writing">All writing</a><a href="./" aria-current="page">Mathematics papers</a></nav></header>
    <main id="main">
      <header class="papers-heading"><p class="paper-kicker">Mathematics</p><h1>${preview ? 'Manuscript previews' : 'Papers &amp; proof notes'}</h1><p>${preview ? 'Private layout preview. These entries are not included in the published papers index.' : 'Manuscripts, technical notes and preprints. Each paper states its assumptions and the scope of its supporting evidence.'}</p><p class="papers-byline">${author} · <a href="https://orcid.org/0009-0007-6740-2150">ORCID</a></p></header>
      <form class="papers-filters" role="search" data-papers-filters hidden>
        <div><label for="paper-search">Search papers</label><input id="paper-search" name="q" type="search" placeholder="Title, topic or result" autocomplete="off"></div>
        <div><label for="paper-category">Topic</label><select id="paper-category" name="topic"><option value="">All topics</option>${categories.map(c=>`<option>${escapeHtml(c)}</option>`).join('')}</select></div>
      </form>
      <p class="papers-count" role="status" aria-live="polite" data-papers-count>${rows.length} ${rows.length === 1 ? 'paper' : 'papers'}</p>
      <div class="papers-grid">${cards}</div>
      <p class="papers-empty" data-papers-empty hidden>No papers match that search. Try another word or choose all topics.</p>
    </main>
    ${footer}
  </div>
  <script src="./papers.js" defer></script>
</body>
</html>
`;
}

export function renderPaper(paper, {preview = false} = {}) {
  if (!preview) validatePaper(paper);
  const p = preview ? null : paper.publication;
  const registered = p?.status === 'published';
  const doiUrl = registered ? `https://doi.org/${p.doi}` : '';
  const path = `/papers/${paper.slug}/`;
  const scholarly = p ? {
    '@context':'https://schema.org','@type':'ScholarlyArticle',headline:paper.title,
    author:{'@type':'Person',name:author,url:origin+'/',sameAs:'https://orcid.org/0009-0007-6740-2150'},
    datePublished:p.date,url:origin+path,...(registered ? {sameAs:doiUrl,identifier:p.doi} : {}),inLanguage:'en',creativeWorkStatus:paper.kind,
    ...(p.license === 'CC BY 4.0' ? {license:'https://creativecommons.org/licenses/by/4.0/'} : {}),
    encoding:{'@type':'MediaObject',encodingFormat:'application/pdf',contentUrl:safeResource(p.pdf_url)}
  } : null;
  const extra = p ? `  <meta name="citation_title" content="${escapeHtml(paper.title)}">
  <meta name="citation_author" content="Jambula, Venkateshwar Reddy">
  <meta name="citation_publication_date" content="${p.date.replaceAll('-', '/')}">
${registered ? `  <meta name="citation_doi" content="${p.doi}">` : ''}
  <meta name="citation_pdf_url" content="${escapeHtml(safeResource(p.pdf_url))}">
  <meta name="citation_abstract_html_url" content="${origin}${path}">
  <meta property="og:type" content="article">
  <script type="application/ld+json">${jsonHtml(scholarly)}</script>` : '  <meta name="robots" content="noindex,nofollow">';
  const resources = p ? `<div class="paper-links" aria-label="Paper resources"><a href="${escapeHtml(safeResource(p.pdf_url))}">Read the PDF</a>${registered ? `<a href="${doiUrl}">Zenodo record</a>` : ''}${p.source_url ? `<a href="${escapeHtml(safeResource(p.source_url))}">Supporting material</a>` : ''}<a href="./citation.bib" download>BibTeX</a></div>` : '';
  return `${documentHead(paper.title, paper.summary, path, extra)}
<body class="paper-page">
  <a class="skip" href="#main">Skip to paper</a>
  <div class="page">
    <header class="site-header"><a class="home-link" href="/">Venkat Reddy</a><nav aria-label="Paper navigation"><a href="../">All papers</a><a href="/#writing">All writing</a>${p ? `<a href="${escapeHtml(safeResource(p.pdf_url))}">PDF</a>` : ''}</nav></header>
    <main id="main"><article>
      <header class="paper-header"><p class="paper-kicker">${escapeHtml(paper.category)} · ${preview ? 'Manuscript preview' : escapeHtml(paper.kind)}</p><h1>${escapeHtml(paper.title)}</h1><p class="paper-author">${author}</p><p class="paper-affiliation">Independent researcher · <a href="https://orcid.org/0009-0007-6740-2150">ORCID</a></p>${p ? `<p class="paper-version"><time datetime="${p.date}">${formatDate(p.date)}</time> · ${paper.pages} pages</p>${registered ? '' : '<p class="paper-status">DOI registration pending.</p>'}` : `<p class="paper-version">${paper.pages} pages</p>`}${resources}</header>
      <section class="paper-abstract" aria-labelledby="result-title"><h2 id="result-title">The result</h2><p>${escapeHtml(paper.abstract || paper.summary)}</p></section>
      <section class="section" aria-labelledby="scope-title"><h2 id="scope-title">Scope and proof</h2><p>${escapeHtml(paper.scope)}</p><p>The manuscript gives the precise statements, proofs, references and verification scope.</p></section>
      ${paper.formal_scope ? `<section class="section" aria-labelledby="formal-title"><h2 id="formal-title">Formalization and computation</h2><p>${escapeHtml(paper.formal_scope)}</p></section>` : ''}
      ${p ? `<section class="section" aria-labelledby="citation-title"><h2 id="citation-title">Citation</h2><p class="paper-citation">Jambula, Venkateshwar Reddy. <cite>${escapeHtml(paper.title)}.</cite> ${escapeHtml(paper.kind)}, ${p.date.slice(0,4)}. ${registered ? `<a href="${doiUrl}">doi:${p.doi}</a>.` : 'DOI registration pending.'} <a href="./citation.bib" download>Download BibTeX</a>.</p>${p.license === 'CC BY 4.0' ? '<p class="paper-license">Original manuscript and author-owned exposition: <a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a>.</p>' : ''}</section>` : ''}
    </article></main>
    ${footer}
  </div>
</body>
</html>
`;
}

export function renderBibtex(paper) {
  validatePaper(paper);
  const title = paper.title.replace(/[{}]/g, '').replace(/[%&#_$]/g, c=>'\\'+c).replace(/\^/g,'\\textasciicircum{}').replace(/~/g,'\\textasciitilde{}');
  const p = paper.publication;
  const registered = p.status === 'published';
  return `@misc{jambula${p.date.slice(0,4)}${paper.slug.replaceAll('-', '')},\n  author = {Jambula, Venkateshwar Reddy},\n  title = {{${title}}},\n  year = {${p.date.slice(0,4)}},\n${registered ? `  doi = {${p.doi}},\n` : ''}  url = {${registered ? `https://doi.org/${p.doi}` : `${origin}/papers/${paper.slug}/`}},\n  note = {${paper.kind}${registered ? '' : '; DOI registration pending'}}\n}\n`;
}

export function build(data, output = resolve(root, 'site')) {
  const rows = publicPapers(data);
  for (const paper of rows) {
    if (paper.preserve_existing_page && !existsSync(resolve(output, `papers/${paper.slug}/index.html`))) throw new Error(`Missing existing page: ${paper.slug}`);
    if (paper.publication.status === 'public_manuscript') {
      const pdf = resolve(output,`papers/${paper.slug}/paper.pdf`);
      if (!existsSync(pdf) || createHash('sha256').update(readFileSync(pdf)).digest('hex') !== paper.publication.pdf_sha256) throw new Error(`Reviewed PDF hash mismatch: ${paper.slug}`);
    }
  }
  mkdirSync(resolve(output, 'papers'), {recursive:true});
  writeFileSync(resolve(output, 'papers/index.html'), renderIndex(rows));
  for (const paper of rows) {
    if (paper.preserve_existing_page) {
      continue;
    }
    mkdirSync(resolve(output, `papers/${paper.slug}`), {recursive:true});
    writeFileSync(resolve(output, `papers/${paper.slug}/index.html`), renderPaper(paper));
    writeFileSync(resolve(output, `papers/${paper.slug}/citation.bib`), renderBibtex(paper));
  }
  return rows;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const data = JSON.parse(readFileSync(resolve(root, 'data/papers.json'), 'utf8'));
  const rows = build(data);
  console.log(`Built papers index for ${rows.length} public papers (${rows.filter(p=>p.publication.status === 'published').length} with verified Zenodo records); preserved existing detailed pages.`);
}
