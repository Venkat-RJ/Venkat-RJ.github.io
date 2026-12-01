import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync, mkdtempSync, existsSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {publicPapers, publishedPapers, renderPaper, renderIndex, renderBibtex, safeResource, build} from '../scripts/build-papers.mjs';
import {mergePublications} from '../scripts/import-publications.mjs';

const data = JSON.parse(readFileSync(new URL('../data/papers.json',import.meta.url),'utf8'));
const sample = data.papers[0];
const reviewed = data.papers.find(p=>p.id==='heisenberg-distances');
const manuscriptSample = {...reviewed,kind:'Manuscript',publication:{status:'public_manuscript',date:reviewed.publication.date,pdf_url:'/papers/heisenberg-distances/paper.pdf',pdf_sha256:reviewed.publication.pdf_sha256}};

test('public manifest contains distinct public records and preserves verified existing publications', () => {
  assert.equal(publicPapers(data).length,data.papers.length);
  assert.ok(publishedPapers(data).length>=2);
});
test('reserved or pending records never render as published rows', () => {
  const pending = {...sample,id:'pending',slug:'pending',publication:{status:'draft',doi:sample.publication.doi}};
  assert.equal(publishedPapers({papers:[sample,pending]}).length,1);
  assert.throws(()=>renderPaper(pending),/No public publication state/);
  assert.throws(()=>renderIndex([pending]),/No public publication state/);
});
test('private staging metadata cannot be used directly for public rendering', () => {
  assert.throws(()=>publishedPapers({private_staging_only:true,papers:[sample]}),/Private staging/);
});
test('publication receipt must match the reviewed PDF', () => {
  const staging={private_staging_only:true,papers:[{...sample,reviewed_artifacts:{pdf_sha256:'reviewed'}}]};
  const receipt={id:sample.id,status:'published',verified:true,pdf_sha256:'different'};
  assert.throws(()=>mergePublications(data,staging,{papers:[receipt]}),/differs from reviewed/);
});
test('draft receipts leave current public data unchanged', () => {
  const staging={private_staging_only:true,papers:[{...sample,reviewed_artifacts:{pdf_sha256:'reviewed'}}]};
  const result=mergePublications(data,staging,{papers:[{id:sample.id,status:'draft'}]});
  assert.deepEqual(result.output,data);
  assert.equal(result.unpublished,1);
});
test('verified receipt imports only the public metadata whitelist', () => {
  const staging={private_staging_only:true,papers:[{...sample,reviewed_artifacts:{pdf_sha256:'reviewed'},private_notes:'not public'}]};
  const p=sample.publication;
  const receipt={id:sample.id,status:'published',verified:true,pdf_sha256:'reviewed',doi:p.doi,publication_date:p.date,record_url:p.record_url,pdf_url:p.pdf_url,source_url:p.source_url};
  const result=mergePublications({papers:[]},staging,{papers:[receipt]});
  assert.equal(result.imported,1);
  assert.equal(result.output.papers[0].publication.doi,p.doi);
  assert.ok(!('reviewed_artifacts' in result.output.papers[0]));
  assert.ok(!('private_notes' in result.output.papers[0]));
  assert.ok(!('preserve_existing_page' in result.output.papers[0]));
});
test('resource URLs exclude local files, scripts and private repository links', () => {
  for(const url of ['javascript:alert(1)','file:///tmp/paper.pdf','https://github.com/private/repo','https://zenodo.org.evil.example/file.pdf']) assert.throws(()=>safeResource(url));
});
test('title and scope text cannot inject markup into pages', () => {
  const row={...sample,title:'A <script>alert(1)</script>',scope:'Text <img src=x onerror=alert(1)>'};
  const html=renderPaper(row);
  assert.ok(html.includes('A &lt;script&gt;alert(1)&lt;/script&gt;'));
  assert.ok(!html.includes('<img src=x'));
  assert.ok(renderIndex([row]).includes('&lt;script&gt;'));
});
test('existing Zenodo identifiers and detailed pages remain represented', () => {
  assert.equal(data.papers.find(p=>p.id==='a235146').publication.doi,'10.5281/zenodo.24686755');
  assert.equal(data.papers.find(p=>p.id==='forced-elements').publication.doi,'10.5281/zenodo.24710370');
  assert.equal(data.papers.find(p=>p.id==='a235146').preserve_existing_page,true);
});
test('public manuscripts have local PDFs and explicit pending labels without DOI metadata', () => {
  const rows=data.papers.filter(p=>p.publication.status==='public_manuscript');
  for(const paper of rows) {
    const html=renderPaper(paper);
    assert.ok(html.includes('DOI registration pending.'));
    assert.ok(html.includes('Formalization and computation'));
    assert.ok(!html.includes('name="citation_doi"'));
    assert.ok(!html.includes('https://doi.org/'));
    assert.ok(!renderBibtex(paper).includes('  doi ='));
    assert.ok(['Manuscript','Technical note'].includes(paper.kind));
  }
});
test('a reserved DOI cannot be attached to a public manuscript record', () => {
  const source=manuscriptSample;
  const row={...source,publication:{...source.publication,doi:sample.publication.doi}};
  assert.throws(()=>renderPaper(row),/Unregistered manuscript has publication links/);
});
test('the build checks reviewed local PDFs before writing any pages', () => {
  const source=manuscriptSample;
  const folder=mkdtempSync(join(tmpdir(),'papers-missing-pdf-'));
  try {
    assert.throws(()=>build({papers:[source]},folder),/Reviewed PDF hash mismatch/);
    assert.ok(!existsSync(join(folder,'papers/index.html')));
  } finally {rmSync(folder,{recursive:true,force:true});}
});
