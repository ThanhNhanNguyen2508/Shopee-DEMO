// Refreshes the self-contained build scripts in shared/sql/ from the member module fragments.
// Each build script is a concatenation of sections that start with "-- ===== <name> =====".
// A section whose name maps to a module fragment is replaced by that fragment's current text; other sections
// (database creation of scratch builds, O2 transaction header, acceptance checks) are kept as they are.
// Usage (from the repository root): node shared/tools/build_sql.mjs [--check]
import {existsSync, readFileSync, writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import path from 'node:path';

export const ROOT = fileURLToPath(new URL('../../', import.meta.url));
const MEMBERS = ['TV1_Accounts_Nam', 'TV2_Catalogue_Minh', 'TV3_Purchasing_Nhan', 'TV4_Payment_Delivery_Asif', 'TV5_AfterSales_Kien', 'shared'];
export const BUILD_FILES = [
  'shared/sql/build_all.sql', 'shared/sql/build_o1_o2.sql', 'shared/sql/build_o1_o2_o3.sql',
  'shared/sql/install_o3.sql', 'shared/sql/seed_all.sql',
  'shared/sql/06_tests/00_build_scratch.sql', 'shared/sql/08_seed_tests/00_build_o1_o2_scratch.sql',
  'shared/sql/10_graded_tests/00_build_o3_scratch.sql', 'shared/sql/10_graded_tests/run_o3_tests.sql'
];
const MARKER = /^-- ===== (.+?) =====\n/gm;

const read = rel => readFileSync(path.join(ROOT, rel), 'utf8').replace(/\r\n/g, '\n');

function only(candidates, name) {
  const found = candidates.filter(rel => existsSync(path.join(ROOT, rel)));
  if (found.length > 1) throw new Error(`Section ${name} matches several fragments: ${found.join(', ')}`);
  return found[0];
}

// Returns the fragment path for a section name, or undefined when the section is not a module fragment.
export function fragmentFor(buildFile, name) {
  if (name.startsWith('sql/')) {
    const rel = name.slice(4);
    // Scratch builds create their own test database; keep their database section.
    if (rel === '00_database.sql' && buildFile.includes('_scratch')) return undefined;
    return only([...MEMBERS.map(m => `${m}/sql/${rel}`)], name);
  }
  if (/^\d\d_[a-z_]+\.sql$/.test(name)) {
    const dirs = buildFile.endsWith('run_o3_tests.sql') ? ['10_graded_tests'] : ['07_seed', '09_graded'];
    return only(MEMBERS.flatMap(m => dirs.map(d => `${m}/sql/${d}/${name}`)), name);
  }
  return undefined;
}

function fragmentText(rel) {
  let text = read(rel);
  if (rel.includes('/07_seed/')) text = text.replace(/^-- Module fragment:.*\n/, '');
  return text.trimEnd();
}

export function render(buildFile) {
  const text = read(buildFile);
  const marks = [...text.matchAll(MARKER)];
  let out = text.slice(0, marks.length ? marks[0].index : text.length);
  marks.forEach((m, i) => {
    const start = m.index + m[0].length;
    const end = i + 1 < marks.length ? marks[i + 1].index : text.length;
    const body = text.slice(start, end);
    const rel = fragmentFor(buildFile, m[1]);
    const tail = body.slice(body.trimEnd().length);
    out += m[0] + (rel ? fragmentText(rel) + (tail || '\n') : body);
  });
  return out;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const check = process.argv.includes('--check');
  let stale = 0;
  for (const file of BUILD_FILES) {
    const raw = readFileSync(path.join(ROOT, file), 'utf8');
    const next = raw.includes('\r\n') ? render(file).replace(/\n/g, '\r\n') : render(file);  // keep the file's line endings
    if (next === raw) continue;
    stale++;
    if (check) console.error(`${file} is stale.`);
    else { writeFileSync(path.join(ROOT, file), next); console.log('Updated', file); }
  }
  if (check && stale) { console.error('Run: node shared/tools/build_sql.mjs'); process.exit(1); }
  console.log(check ? 'Build scripts are in sync with the module fragments.' : `Done (${stale} file(s) updated).`);
}
