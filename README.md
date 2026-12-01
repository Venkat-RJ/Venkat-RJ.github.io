# Venkat Reddy’s portfolio

Live site: https://venkat-rj.github.io/

The current site is plain HTML and CSS in `site/`. It presents selected work, professional experience, writing, and a GitHub contribution calendar. Projects and upstream contributions are linked directly from the Work section.

## Preview and deploy

Run `python3 -m http.server 4173 --directory site` from this repository.

Pushes to `main` deploy only `site/` through GitHub Actions. No package installation or build is needed. The previous Astro implementation remains in `src/` and `public/` for reference and is not deployed. Older page URLs redirect to matching sections.

## GitHub contribution calendar

The GitHub Actions workflow runs `node scripts/update-contributions.mjs` using the workflow token to generate `site/assets/github-contributions.svg` from GitHub's official contribution data. The schedule refreshes the image every six hours. Run `node --test tests/contributions.test.mjs` to check the renderer. The token is never included in the published site. The portfolio does not automatically list repositories or pull requests.

## Content

Use grounded descriptions from the owner’s supplied career history. Exploratory research, draft contributions, patent application status, closed products, and prototypes remain explicitly identified. Keep the writing factual and preserve asset attribution in the page.

## Mathematics papers

`data/papers.json` contains the public publication metadata. Run `node scripts/build-papers.mjs` after editing it, then `node --test tests/papers.test.mjs`. The build writes the papers index and each new paper's HTML page and BibTeX citation into `site/papers/`. Existing detailed pages marked `preserve_existing_page` stay intact. Commit the generated pages with the metadata; GitHub Pages serves these static files without an additional build step.

The index supports two explicit states. `public_manuscript` makes an approved manuscript PDF available on this site with a Manuscript or Technical note label and DOI registration pending. The build checks the local PDF against its recorded SHA-256 hash. `published` adds a Zenodo DOI only after `publication.verified` is true and the live record and uploaded PDF have been checked. A saved Zenodo draft or a reserved DOI is never shown as a registered DOI. The index works without JavaScript; JavaScript adds title/topic search and category filtering.

For a batch of reviewed manuscripts, keep staging metadata and publication receipts outside this repository. Run `node scripts/import-publications.mjs /path/to/reviewed-staging.json /path/to/publication-receipts.json`, then the build and tests above. The importer copies only the public title, abstract, summary, scope, formalization coverage, category, page count and publication links. It skips unpublished receipts, preserving any current public manuscript page, and rejects a published PDF hash that differs from the reviewed file. Do not commit staging metadata, review reports or source-history records.

A receipt has `id`, `status`, `verified`, `doi`, `publication_date`, `record_url`, `pdf_url`, `pdf_sha256` and, when applicable, `source_url`. The `id` must match a staged manuscript. The DOI and record URL must identify the same Zenodo record; PDF and supporting-material links must point to public files on Zenodo or this site. The importer validates this receipt structure, while the person preparing the receipt verifies the live publication.
