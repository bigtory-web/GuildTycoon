// 40-day bot runs (tools/runtest.ps1) in a few lines each: guild rank-up days, region open / grade-up days, the end.
// node tools/sum.js [1 2 3]   (reads %TEMP%\cs_runtest\out<i>.txt / err<i>.txt)
const fs = require('fs'), path = require('path');
const dir = path.join(process.env.TEMP || '.', 'cs_runtest');
const runs = process.argv.slice(2).length ? process.argv.slice(2) : ['1', '2', '3'];
for (const i of runs) {
  const f = path.join(dir, 'out' + i + '.txt');
  if (!fs.existsSync(f)) { console.log(`run ${i}: no ${f}`); continue; }
  const rank = [], region = {}, order = [];
  let end = '', last = '';
  for (const l of fs.readFileSync(f, 'utf8').split(/\r?\n/)) {
    if (l.startsWith('END')) { end = l; continue; }
    const m = l.match(/^D(\d+) .*?rep=\d+\((\w)\).*?\|.*?\| (.*?) \| mercs (\w*)/);
    if (!m) continue;
    const day = +m[1];
    if (rank.at(-1)?.[0] !== m[2]) rank.push([m[2], day]);
    for (const r of m[3].split(' ').filter(Boolean)) { // "mea:S84" or "mea:S+184"
      const [k, v] = r.split(':'); const g = v.replace(/\d+$/, '');
      if (!region[k]) { region[k] = []; order.push(k); }
      if (region[k].at(-1)?.[0] !== g) region[k].push([g, day]);
    }
    last = m[4];
  }
  console.log(`=== run ${i} ===`);
  console.log('guild  ' + rank.map(([g, d]) => `${g}@${d}`).join(' '));
  for (const k of order) console.log(`${k}    ` + region[k].map(([g, d]) => `${g}@${d}`).join(' '));
  console.log('mercs  ' + last);
  console.log(end || 'END missing (timeout or crash?)');
  const ef = path.join(dir, 'err' + i + '.txt');
  const e = fs.existsSync(ef) ? fs.readFileSync(ef, 'utf8').split(/\r?\n/).filter(l => /SCRIPT ERROR|^ERROR:/.test(l)).slice(0, 6) : [];
  if (e.length) console.log('ERRORS\n' + e.join('\n'));
}
