// Income share by day from the 40-day bot logs: node tools/share.js [every=5]
// Reads %TEMP%/cs_runtest/out{1,2,3}.txt, the "D<n> ... | shop 423, 호프 매출 446, 의뢰비 -260 |" lines,
// and prints each income source's % of that day's income (spending left out), averaged over the runs.
const fs = require("fs"), path = require("path");
const every = parseInt(process.argv[2] || "5");
const dir = path.join(process.env.TEMP || "/tmp", "cs_runtest");
const days = {}; // day -> {src: [sum, runs]}
const cats = new Set();
for (const n of [1, 2, 3]) {
  const f = path.join(dir, `out${n}.txt`);
  if (!fs.existsSync(f)) continue;
  for (const line of fs.readFileSync(f, "utf8").split("\n")) {
    const m = line.match(/^D(\d+) .*?\| (.*?) \|/);
    if (!m) continue;
    const d = +m[1], parts = {};
    for (const p of m[2].split(", ")) {
      const q = p.match(/^(.+?) (-?\d+)$/);
      if (q && +q[2] > 0) parts[q[1]] = (parts[q[1]] || 0) + +q[2];
    }
    const total = Object.values(parts).reduce((a, b) => a + b, 0);
    if (!total) continue;
    days[d] = days[d] || { _n: 0, _total: 0 };
    days[d]._n++; days[d]._total += total;
    for (const k in parts) { cats.add(k); days[d][k] = (days[d][k] || 0) + parts[k] / total * 100; }
  }
}
const cols = [...cats];
console.log(["day", "income", ...cols].join("\t"));
for (const d of Object.keys(days).map(Number).sort((a, b) => a - b)) {
  if (d % every !== 0 && d !== 1) continue;
  const r = days[d];
  console.log([d, Math.round(r._total / r._n), ...cols.map(c => r[c] ? Math.round(r[c] / r._n) + "%" : "-")].join("\t"));
}
