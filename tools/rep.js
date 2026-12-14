// Exact-text replacements across files, all or nothing. Each old text must occur exactly once (checked in order,
// against the text as earlier edits left it); if any check fails, no file is written.
// Usage (from the project folder): node tools/rep.js <edits.txt>     |  node tools/rep.js --test
// edits.txt (no escaping needed, so GDScript and Korean go in as they are):
//   @@ main.gd
//   <<<
//   old text
//   ===
//   new text
//   >>>
// "@@ file" sets the file for the blocks below it; any number of files and blocks.
const fs = require('fs');

function parse(src) {
  const edits = [];
  let file = null;
  const lines = src.replace(/\r\n/g, '\n').split('\n');
  for (let i = 0; i < lines.length; i++) {
    const l = lines[i];
    if (l.startsWith('@@ ')) { file = l.slice(3).trim(); continue; }
    if (l !== '<<<') continue;
    if (!file) throw new Error(`line ${i + 1}: <<< before any "@@ file"`);
    const a = [], b = [];
    let cur = a;
    for (i++; i < lines.length && lines[i] !== '>>>'; i++) {
      if (lines[i] === '===' && cur === a) { cur = b; continue; }
      cur.push(lines[i]);
    }
    if (cur !== b) throw new Error(`block for ${file} has no ===`);
    if (i >= lines.length) throw new Error(`block for ${file} has no >>>`);
    edits.push({ file, a: a.join('\n'), b: b.join('\n') });
  }
  return edits;
}

function apply(edits, read) {
  const texts = {}, errs = [];
  for (const e of edits) {
    if (!(e.file in texts)) texts[e.file] = read(e.file);
    const s = texts[e.file];
    const crlf = s.includes('\r\n'); // keep the file's own line endings
    const a = crlf ? e.a.replace(/\n/g, '\r\n') : e.a, b = crlf ? e.b.replace(/\n/g, '\r\n') : e.b;
    const n = s.split(a).length - 1;
    if (n !== 1) { errs.push(`${e.file}: found ${n}x: ${e.a.split('\n')[0].slice(0, 70)}`); continue; }
    texts[e.file] = s.replace(a, () => b);
  }
  return { texts, errs };
}

if (process.argv[2] === '--test') {
  const src = '@@ x.gd\n<<<\nfoo\n===\nbar\nbaz\n>>>\n<<<\nbaz\n===\n>>>\n';
  const r = apply(parse(src), () => 'a\r\nfoo\r\nz');
  console.assert(r.errs.length === 0 && r.texts['x.gd'] === 'a\r\nbar\r\n\r\nz', 'apply', r);
  console.assert(apply(parse('@@ x\n<<<\nq\n===\nw\n>>>'), () => 'q q').errs.length === 1, 'twice must fail');
  console.log('rep.js self-test ok');
} else {
  const edits = parse(fs.readFileSync(process.argv[2], 'utf8'));
  const { texts, errs } = apply(edits, f => fs.readFileSync(f, 'utf8'));
  if (errs.length) { console.error('NOT applied, nothing written:\n' + errs.join('\n')); process.exit(1); }
  for (const f in texts) fs.writeFileSync(f, texts[f]);
  console.log(`ok: ${edits.length} edit(s) in ${Object.keys(texts).join(', ')}`);
}
