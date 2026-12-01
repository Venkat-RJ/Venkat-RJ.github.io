import {readFileSync, writeFileSync} from 'node:fs';
import {dirname, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';
import {validatePaper, publicPapers} from './build-papers.mjs';

export function mergePublications(current, staging, receipts) {
  if (staging.private_staging_only !== true || !Array.isArray(staging.papers)) throw new Error('Expected the private reviewed staging manifest.');
  if (!Array.isArray(receipts.papers)) throw new Error('Missing publication receipts.');
  const pending = new Map(staging.papers.map(p => [p.id, p]));
  if (pending.size !== staging.papers.length) throw new Error('Duplicate staging identifier.');
  const result = new Map(current.papers.map(p => [p.id, p]));
  const seen = new Set();
  let imported = 0;
  let unpublished = 0;
  for (const receipt of receipts.papers) {
    if (seen.has(receipt.id)) throw new Error(`Duplicate receipt: ${receipt.id}`);
    seen.add(receipt.id);
    const source = pending.get(receipt.id);
    if (!source) throw new Error(`Unknown reviewed paper: ${receipt.id}`);
    // A saved draft or reserved DOI is deliberately excluded from public output.
    if (receipt.status !== 'published') {unpublished++; continue;}
    if (receipt.verified !== true) throw new Error(`Publication not verified: ${receipt.id}`);
    if (receipt.pdf_sha256 !== source.reviewed_artifacts.pdf_sha256) throw new Error(`Published PDF differs from reviewed PDF: ${receipt.id}`);
    const paper = {
      id:source.id, slug:source.slug, title:source.title, category:source.category,
      kind:source.kind, summary:source.summary, scope:source.scope, pages:source.pages,
      publication:{status:'published',verified:true,doi:receipt.doi,date:receipt.publication_date,
        record_url:receipt.record_url,pdf_url:receipt.pdf_url,pdf_sha256:receipt.pdf_sha256,license:'CC BY 4.0'}
    };
    if (source.abstract) paper.abstract = source.abstract;
    if (source.formal_scope) paper.formal_scope = source.formal_scope;
    if (receipt.source_url) paper.publication.source_url = receipt.source_url;
    validatePaper(paper);
    result.set(paper.id, paper);
    imported++;
  }
  const output = {schema_version:2,papers:[...result.values()]};
  publicPapers(output);
  return {output,imported,unpublished};
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const [stagingPath, receiptPath] = process.argv.slice(2);
  if (!stagingPath || !receiptPath) throw new Error('Usage: node scripts/import-publications.mjs /private/reviewed-staging.json /private/verified-publication-receipts.json');
  const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
  const outputPath = resolve(root, 'data/papers.json');
  const read = path => JSON.parse(readFileSync(path,'utf8'));
  const result = mergePublications(read(outputPath), read(stagingPath), read(receiptPath));
  writeFileSync(outputPath, JSON.stringify(result.output,null,2)+'\n');
  console.log(`Imported ${result.imported} verified publications; skipped ${result.unpublished} unpublished receipts.`);
}
