// 40-day bot runs (tools/runtest.ps1) in a few lines each: guild rank-up days, region open / grade-up days, the end.
// node tools/sum.js [1 2 3]   (reads %TEMP%\cs_runtest\out<i>.txt / err<i>.txt)
const fs = require('fs'), path = require('path');
const dir = path.join(process.env.TEMP || '.', 'cs_runtest');
const runs = process.argv.slice(2).length ? process.argv.slice(2) : ['1', '2', '3', '4'];
for (const i of runs) {
  const f = path.join(dir, 'out' + i + '.txt');
  if (!fs.existsSync(f)) { console.log(`run ${i}: no ${f}`); continue; }
  const rank = [], region = {}, order = [];
  let end = '', last = '', style = ''; const pay = [], exam = [];
  for (const l of fs.readFileSync(f, 'utf8').split(/\r?\n/)) {
    if (l.startsWith('END')) { end = l; continue; }
    if (l.startsWith('STYLE')) { style = l.slice(6); continue; }
    const x = l.match(/^EXAM D(\d+) exam_(\w+) medal=(\d)/); if (x) { exam.push('D' + x[1] + ' ' + x[2] + ' ' + ['-', '동', '은', '금'][+x[3]]); continue; }
    const w = l.match(/^D(\d+) .*?wallet=(\d+)/); if (w && +w[1] % 7 === 0) pay.push('D' + w[1] + ':' + w[2] + 'G');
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
  console.log(`=== run ${i} ${style} ===`);
  console.log('wage-day wallet  ' + pay.join(' ') + '   exam  ' + exam.join(' '));
  console.log('guild  ' + rank.map(([g, d]) => `${g}@${d}`).join(' '));
  for (const k of order) console.log(`${k}    ` + region[k].map(([g, d]) => `${g}@${d}`).join(' '));
  console.log('mercs  ' + last);
  console.log(end || 'END missing (timeout or crash?)');
  const ef = path.join(dir, 'err' + i + '.txt');
  const e = fs.existsSync(ef) ? fs.readFileSync(ef, 'utf8').split(/\r?\n/).filter(l => /SCRIPT ERROR|^ERROR:/.test(l)).slice(0, 6) : [];
  if (e.length) console.log('ERRORS\n' + e.join('\n'));
}
