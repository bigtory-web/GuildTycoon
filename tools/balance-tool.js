// Local Balance Tool Server for Adventurer Guild (Node v24 built-in modules only)
// Usage: node tools/balance-tool.js  (opens http://127.0.0.1:8070)
// Self-check: node tools/balance-tool.js --self-test
const http = require('http');
const fs = require('fs');
const path = require('path');
const os = require('os');
const { spawn } = require('child_process');
const assert = require('assert');

const HOST = '127.0.0.1';
const PORT = Number(process.env.BALANCE_PORT || 8070);
const ROOT = path.resolve(__dirname, '..');
const RUNS_DIR = path.join(__dirname, 'balance-runs');
const HTML_PATH = path.join(__dirname, 'balance-tool.html');
const SCRATCH = path.join(os.tmpdir(), 'cs_runtest');
const LOCK_FILE = path.join(SCRATCH, 'run.lock');
const STYLE_KO = { spender: '적극 투자', saver: '절약형', jobs: '의뢰 집중', lazy: '느긋함' };
const REG_SHORT_KO = { mea: '초원', for: '숲', min: '광산', sno: '설산', dra: '용' };
const TROPHY_KO = { shop: '판매', pub: '호프', dish: '요리', craft: '제작', inn: '여관' };
const TROPHY_TIER = ['', '동', '은', '금'];
const GUILD_RANKS_KO = ['F', 'E', 'D', 'C', 'B', 'A'];
const AUDIT_GOLD_NEED = [0, 0, 600, 1500, 3000, 4500];
const PROMO_KO = {
  fac_shop: '매대', fac_board: '게시판', fac_forge: '대장간',
  fac_pub: '호프 세트', fac_inn: '여관', gold: '최고 일매출',
  meadow: '초원', forest: '숲', mine: '광산', snow: '설산', dragon: '용의 둥지'
};

function loadLabelsFromMainGd() {
  const out = { products: {}, materials: {}, research: {}, regions: { ...REG_SHORT_KO }, upgrades: {}, furniture: {}, styles: STYLE_KO, trophies: {} };
  const mainPath = path.join(ROOT, 'main.gd');
  if (!fs.existsSync(mainPath)) return out;
  const src = fs.readFileSync(mainPath, 'utf8');
  const extract = (headerRe, target, field = 'name') => {
    const hm = src.match(headerRe);
    if (!hm) return;
    const start = hm.index + hm[0].length;
    const chunk = src.slice(start);
    const endIdx = chunk.search(/\n\}/);
    const body = endIdx >= 0 ? chunk.slice(0, endIdx) : chunk.slice(0, 12000);
    const re = new RegExp(`"([a-z0-9_]+)"\\s*:\\s*\\{[^\\n]*?"${field}"\\s*:\\s*"([^"]+)"`, 'g');
    let m;
    while ((m = re.exec(body))) target[m[1]] = m[2];
  };
  extract(/^const PRODUCTS := \{/m, out.products, 'name');
  extract(/^const MATERIALS := \{/m, out.materials, 'name');
  extract(/^const RESEARCH := \{/m, out.research, 'name');
  extract(/^const REGIONS := \{/m, out.regions, 'name');
  extract(/^var upgrades := \{/m, out.upgrades, 'label');
  extract(/^const FURNITURE := \{/m, out.furniture, 'name');
  // Legacy upgrade labels kept so older archived logs stay readable
  const legacyUpg = {
    ad: '게시판 홍보', appraiser: '감정사', board_appeal: '게시판 매력도',
    pub_tap: '맥주통 꼭지', pub_snack: '안주 메뉴', sets: '지역 세트 진열',
    craftsman: '장인의 손길', signature: '길드 명물'
  };
  for (const [k, v] of Object.entries(legacyUpg)) if (!out.upgrades[k]) out.upgrades[k] = v;
  for (const [k, name] of Object.entries(TROPHY_KO)) {
    for (let i = 1; i <= 3; i++) out.trophies[`${k}_${i}`] = `${name} 트로피(${TROPHY_TIER[i]})`;
  }
  for (let i = 1; i <= 5; i++) out.trophies[`rank_${i}`] = `길드 ${GUILD_RANKS_KO[i]}급 트로피`;
  return out;
}

const LABELS = loadLabelsFromMainGd();
const styleKo = s => STYLE_KO[s] || s;
const regKo = k => LABELS.regions[k] || REG_SHORT_KO[k] || k;
function tokKo(tok) {
  if (!tok) return '';
  if (tok === 'REVIVE') return '용병 부활';
  if (tok === 'style') return '매대 꾸미기';
  if (tok.startsWith('REGION:')) return `지역 해금: ${regKo(tok.slice(7))}`;
  if (tok.startsWith('res:')) return `연구: ${LABELS.research[tok.slice(4)] || tok.slice(4)}`;
  if (tok.startsWith('furn:')) return `가구: ${LABELS.furniture[tok.slice(5)] || tok.slice(5)}`;
  if (tok.startsWith('트로피:')) return LABELS.trophies[tok.slice(4)] || tok;
  const um = tok.match(/^([a-z_]+)(\d+)$/);
  if (um && LABELS.upgrades[um[1]]) return `${LABELS.upgrades[um[1]]} Lv${um[2]}`;
  return tok;
}

let activeJob = null; // { startedAt, cond, child, error }

function pad2(n) { return String(n).padStart(2, '0'); }
function makeRunId(d = new Date()) {
  return `${d.getFullYear()}${pad2(d.getMonth() + 1)}${pad2(d.getDate())}-${pad2(d.getHours())}${pad2(d.getMinutes())}${pad2(d.getSeconds())}`;
}

function parseGodotDict(str) {
  const out = {};
  const re = /"([^"]+)"\s*:\s*(-?\d+(?:\.\d+)?)/g;
  let m;
  while ((m = re.exec(str))) out[m[1]] = Number(m[2]);
  return out;
}

function parseGodotList(str) {
  const out = [];
  const re = /"([^"]+)"/g;
  let m;
  while ((m = re.exec(str))) out.push(m[1]);
  return out;
}

function parseOutText(text, errText = '', runIndex = 1) {
  const lines = text.split(/\r?\n/);
  let style = '';
  let cond = null;
  let end = '';
  const days = [];
  const rankUp = {};
  const regUp = {};
  let prevRank = '';
  const prevReg = {};
  let prevRec = null;
  let prevTrophyCount = 0;
  let lastAudit = null;
  let lastAuditLv = 0;
  let lastPromo = null;
  let sold = {};
  const mercs = [];
  let upg = '';
  let mats = {};
  let dishesRaw = '';
  let curDayObj = null;

  for (const l of lines) {
    if (l.startsWith('STYLE ')) { style = l.slice(6).trim(); continue; }
    if (l.startsWith('COND ')) {
      cond = {};
      for (const tok of l.slice(5).trim().split(/\s+/)) {
        const [k, v] = tok.split('=');
        if (k) cond[k] = isNaN(Number(v)) ? v : Number(v);
      }
      if (!style && cond.style) style = String(cond.style);
      continue;
    }
    if (l.startsWith('END ')) { end = l; continue; }
    if (l.startsWith('UPG ')) { upg = l.slice(4).trim(); continue; }
    if (l.startsWith('MATS ')) { mats = parseGodotDict(l.slice(5)); continue; }
    if (l.startsWith('LEARNED ')) { dishesRaw = l; continue; }
    if (l.startsWith('SOLD ')) {
      for (const s of l.slice(5).trim().split(/\s+/).filter(Boolean)) {
        const q = s.match(/^(.+):(\d+)\/(\d+)G$/);
        if (q) sold[q[1]] = [Number(q[2]), Number(q[3])];
      }
      continue;
    }
    if (l.startsWith('MERC ')) {
      const m = l.match(/^MERC (\S+) rank=(\w+) hp=(\d+) atk=(\d+) pw=(\d+) wins=(\d+) fails=(\d+) spent=(\d+)/);
      if (m) mercs.push({ name: m[1], rank: m[2], hp: +m[3], atk: +m[4], pw: +m[5], w: +m[6], f: +m[7], sp: +m[8] });
      continue;
    }
    const dm = l.match(/^D(\d+) sales=(\d+)\/(\d+) in=(\d+)(?: out=(\d+))? clean=(\d+) rep=(\d+)\((\w)\) wallet=(\d+) lo=(\d+) served=(\d+) missed=(\d+) stolen=(\d+) \| (.*?) \| (.*?) \| mercs (\w*) \| buy (.*)$/);
    if (dm) {
      const d = Number(dm[1]);
      const parts = {};
      for (const p of dm[14].split(', ')) {
        const q = p.match(/^(.+?) (-?\d+)$/);
        if (q) parts[q[1]] = Number(q[2]);
      }
      const events = [];
      if (dm[8] !== prevRank) {
        if (!rankUp[dm[8]]) rankUp[dm[8]] = d;
        if (prevRank) events.push(`길드 ${dm[8]}급`);
        prevRank = dm[8];
      }
      for (const r of dm[15].split(' ').filter(Boolean)) {
        const [k, v] = r.split(':');
        const g = v.replace(/\d+$/, '');
        if (!regUp[k]) regUp[k] = {};
        if (!regUp[k][g]) regUp[k][g] = d;
        if (prevReg[k] && prevReg[k] !== g) events.push(`${regKo(k)} ${g}급`);
        if (!prevReg[k] && k !== 'mea') events.push(`${regKo(k)} 해금`);
        prevReg[k] = g;
      }
      const buyStr = dm[17].trim();
      const seenRegionUnlock = new Set(events.filter(e => e.endsWith(' 해금')).map(e => e.slice(0, -3)));
      if (buyStr) {
        for (const tok of buyStr.split(/\s+/)) {
          if (tok.startsWith('REGION:')) {
            const rn = regKo(tok.slice(7));
            if (!seenRegionUnlock.has(rn) && !seenRegionUnlock.has(regKo(tok.slice(7, 10)))) events.push(tok);
          } else if (tok.startsWith('res:') || (/^[a-z_]+\d+$/.test(tok) && !tok.startsWith('ad'))) {
            events.push(tok);
          }
        }
      }
      const spendVal = dm[5] != null ? Number(dm[5]) : null;
      const equipCost = Math.abs(Math.min(0, parts['장비 지급'] || 0));
      const enhanceCost = Math.abs(Math.min(0, parts['장비 강화'] || 0));
      const recipeCost = Math.abs(Math.min(0, parts['레시피'] || 0));
      const reviveCost = Math.abs(Math.min(0, parts['부활'] || 0));
      const wageCost = Math.abs(Math.min(0, parts['주급'] || 0));
      const knownOut = equipCost + enhanceCost + recipeCost + reviveCost + wageCost;
      const otherCost = spendVal != null ? Math.max(0, spendVal - knownOut) : 0;
      curDayObj = {
        d, sales: +dm[2], goal: +dm[3], in: +dm[4], out: spendVal, clean: +dm[6], rep: +dm[7], rank: dm[8],
        w: +dm[9], lo: +dm[10], srv: +dm[11], miss: +dm[12], stolen: +dm[13],
        shop: parts['shop'] || 0, pub: parts['호프 매출'] || 0, cook: parts['요리 매출'] || 0,
        bounty: parts['의뢰비'] || 0, pot: parts['보급 물약'] || 0, revive: parts['부활'] || 0,
        tip: parts['팁'] || 0, inn: parts['여관'] || 0, forge: parts['대장간'] || 0,
        forgeCost: equipCost + enhanceCost,
        equipCost, enhanceCost, recipeCost, reviveCost, wageCost, otherCost,
        reg: dm[15], mercs: dm[16], buy: buyStr,
        alive: null, rec: null, dRec: null, events
      };
      days.push(curDayObj);
      continue;
    }
    if (l.startsWith('ALIVE ') && curDayObj) {
      const a = {};
      for (const tok of l.slice(6).trim().split(/\s+/)) {
        const [k, v] = tok.split('=');
        if (k) a[k] = Number(v);
      }
      curDayObj.alive = a;
      continue;
    }
    if (l.startsWith('AUDIT ') && curDayObj) {
      const lvM = l.match(/\blv=(\d+)/);
      const aDict = parseGodotDict(l);
      lastAudit = aDict;
      if (lvM) lastAuditLv = Number(lvM[1]);
      curDayObj.audit = { ...aDict, lv: lastAuditLv };
      continue;
    }
    if (l.startsWith('PROMO ') && curDayObj) {
      const pr = {};
      for (const tok of l.slice(6).trim().split(/\s+/).filter(Boolean)) {
        const [k, v] = tok.split('=');
        if (k) pr[k] = Number(v);
      }
      lastPromo = pr;
      curDayObj.promo = pr;
      continue;
    }
    if (l.startsWith('REC ') && curDayObj) {
      const tm = l.indexOf(' TROPHY ');
      const recStr = tm >= 0 ? l.slice(4, tm) : l.slice(4);
      const rec = parseGodotDict(recStr);
      curDayObj.rec = rec;
      if (prevRec) {
        curDayObj.dRec = {};
        for (const k of Object.keys(rec)) curDayObj.dRec[k] = Math.max(0, (rec[k] || 0) - (prevRec[k] || 0));
      } else {
        curDayObj.dRec = { ...rec };
      }
      prevRec = rec;
      if (tm >= 0) {
        const tr = parseGodotList(l.slice(tm + 8));
        if (tr.length > prevTrophyCount) {
          for (const t of tr.slice(prevTrophyCount)) curDayObj.events.push(`트로피:${t}`);
          prevTrophyCount = tr.length;
        }
      }
      continue;
    }
  }

  // 사건 중복 묶음 (스팸·반복 버그 감지용)
  for (const day of days) {
    const map = new Map();
    for (const ev of day.events) map.set(ev, (map.get(ev) || 0) + 1);
    day.eventGroups = [...map.entries()].map(([key, count]) => ({ key, count }));
    day.maxRepeat = day.eventGroups.reduce((m, g) => Math.max(m, g.count), 0);
  }

  // 정체 일수(새 사건 없이 지난 연속 일수, D2부터 집계)
  let staleCur = 0, staleMax = 0, staleStart = 0;
  const staleRanges = [];
  for (const day of days) {
    if (day.d === 1) continue;
    if (day.events.length === 0) {
      if (staleCur === 0) staleStart = day.d;
      staleCur++;
      if (staleCur > staleMax) staleMax = staleCur;
    } else {
      if (staleCur >= 3) staleRanges.push(`D${staleStart}~D${day.d - 1}(${staleCur}일)`);
      staleCur = 0;
    }
  }
  if (staleCur >= 3 && days.length) staleRanges.push(`D${staleStart}~D${days[days.length - 1].d}(${staleCur}일)`);

  // 활기 통계 집계
  const aliveDays = days.filter(d => d.alive);
  const avg = arr => arr.length ? arr.reduce((a, b) => a + b, 0) / arr.length : null;
  const emptyAvg = aliveDays.length ? Math.round(avg(aliveDays.map(d => d.alive.empty)) * 10) / 10 : null;
  const visAvg = aliveDays.length ? Math.round(avg(aliveDays.map(d => d.alive.avg)) * 100) / 100 : null;
  const stayAvg = aliveDays.length ? Math.round(avg(aliveDays.map(d => d.alive.stay)) * 10) / 10 : null;
  const actAvg = aliveDays.length ? {
    shop: Math.round(avg(aliveDays.map(d => d.alive.shop))),
    pub: Math.round(avg(aliveDays.map(d => d.alive.pub))),
    board: Math.round(avg(aliveDays.map(d => d.alive.board))),
    sell: Math.round(avg(aliveDays.map(d => d.alive.sell))),
    leave: Math.round(avg(aliveDays.map(d => d.alive.leave)))
  } : null;

  const totalVisits = aliveDays.reduce((s, d) => s + (d.alive.visits || 0), 0);
  const totalMissed = days.reduce((s, d) => s + d.miss, 0);
  const totalServed = days.reduce((s, d) => s + d.srv, 0);
  const missRate = totalVisits > 0
    ? Math.round((totalMissed / totalVisits) * 1000) / 10
    : (totalServed + totalMissed > 0 ? Math.round((totalMissed / (totalServed + totalMissed)) * 1000) / 10 : 0);

  const deathsTotal = aliveDays.length
    ? aliveDays.reduce((s, d) => s + (d.alive.deaths || 0), 0)
    : days.filter(d => d.revive < 0).length;

  const d3 = days.filter(d => d.d >= 3);
  const minLoD3 = d3.length ? Math.min(...d3.map(d => d.lo)) : (days.length ? Math.min(...days.map(d => d.lo)) : 0);
  const lowCashDays = d3.filter(d => d.lo <= 10).length;
  const lastDay = days[days.length - 1] || null;
  const lastRec = lastDay && lastDay.rec ? lastDay.rec : {};
  const gearSold = Object.entries(sold).filter(([k]) => /^(wpn|arm|ring)_/.test(k)).reduce((s, [, v]) => s + v[0], 0);
  const forgeRevenue = days.reduce((s, d) => s + (d.forge || 0), 0);
  const setMatches = [...dishesRaw.matchAll(/"set_sold"\s*:\s*(\d+)/g)];
  const setSold = setMatches.reduce((s, m) => s + Number(m[1]), 0);
  const bountyTotal = days.reduce((s, d) => s + (d.bounty < 0 ? Math.abs(d.bounty) : 0), 0);
  const aliveJobsSum = aliveDays.reduce((s, d) => s + (d.alive.jobs || 0), 0);
  const jobsDone = aliveDays.some(d => d.alive.jobs != null) ? aliveJobsSum : (lastAudit?.jobs || 0);

  const totalSales = days.reduce((s, d) => s + d.sales, 0);
  const avgSales = days.length ? Math.round(totalSales / days.length) : 0;
  const visitsAvg = aliveDays.length
    ? Math.round((totalVisits / aliveDays.length) * 10) / 10
    : (days.length ? Math.round(((totalServed + totalMissed) / days.length) * 10) / 10 : 0);

  // 승급 병목 요약 (PROMO 우선, 구버전 로그는 AUDIT 최고 일매출로 보완)
  const nextLv = Math.min(GUILD_RANKS_KO.length - 1, (lastAuditLv || 1) + 1);
  const nextRank = lastAuditLv >= GUILD_RANKS_KO.length - 1 ? null : GUILD_RANKS_KO[nextLv];
  const goldNeed = nextRank ? (AUDIT_GOLD_NEED[nextLv] || 0) : 0;
  const goldHave = lastAudit?.gold || (days.length ? Math.max(...days.map(d => d.sales)) : 0);
  const regGrades = {};
  if (lastDay && lastDay.reg) {
    for (const tok of lastDay.reg.split(/\s+/)) {
      const m = tok.match(/^([a-z]+):([A-Z])/);
      if (m) regGrades[m[1]] = m[2];
    }
  }
  const REG_PRE = { meadow: 'mea', forest: 'for', mine: 'min', snow: 'sno', dragon: 'dra' };
  const promoItems = [];
  if (lastPromo && Object.keys(lastPromo).length) {
    for (const [k, pct] of Object.entries(lastPromo)) {
      let label = PROMO_KO[k] || k;
      let detail = null;
      if (k === 'gold' && goldNeed > 0) {
        detail = `${goldHave.toLocaleString()} / ${goldNeed.toLocaleString()}G`;
      } else if (REG_PRE[k]) {
        label = `${PROMO_KO[k] || k} 등급`;
        const haveG = regGrades[REG_PRE[k]] || '-';
        const needG = k === 'dragon' ? 'S' : 'B';
        detail = `${haveG} / ${needG}`;
      }
      promoItems.push({ key: k, label, pct, detail });
    }
  } else if (nextRank && goldNeed > 0) {
    promoItems.push({
      key: 'gold', label: '최고 일매출',
      pct: Math.min(100, Math.round(goldHave / goldNeed * 100)),
      detail: `${goldHave.toLocaleString()} / ${goldNeed.toLocaleString()}G`
    });
  }
  const promo = {
    nextRank, goldHave, goldNeed,
    hasFacData: Boolean(lastPromo && Object.keys(lastPromo).some(k => k.startsWith('fac_'))),
    items: promoItems,
    blockers: promoItems.filter(it => it.pct < 100)
  };

  // 주요 시점 스냅샷 (D7, D10, D14, D28, D40)
  const checkpoints = [7, 10, 14, 28, 40]
    .map(target => days.find(d => d.d === target))
    .filter(Boolean)
    .map(d => ({
      d: d.d, sales: d.sales, w: d.w, lo: d.lo, rank: d.rank, reg: d.reg,
      empty: d.alive ? d.alive.empty : null, vis: d.alive ? d.alive.avg : null, stay: d.alive ? d.alive.stay : null
    }));

  const errors = errText ? errText.split(/\r?\n/).filter(l => /SCRIPT ERROR|^ERROR:/.test(l)).slice(0, 10) : [];
  const endCleared = /cleared=true/.test(end);
  const endOver = /over=true/.test(end);

  return {
    id: runIndex,
    style: style || `run${runIndex}`,
    cond,
    end,
    cleared: endCleared,
    gameOver: endOver,
    daysCount: days.length,
    rankUp,
    regUp,
    metrics: {
      emptyAvg, visAvg, stayAvg, actAvg, missRate, visitsAvg,
      totalVisits, totalMissed, totalServed,
      deathsTotal, staleMax, staleRanges,
      minLoD3, lowCashDays, bountyTotal, jobsDone,
      totalSales, avgSales,
      lastSales: lastDay ? lastDay.sales : 0,
      lastWallet: lastDay ? lastDay.w : 0,
      lastRank: lastDay ? lastDay.rank : '-',
      lastReg: lastDay ? lastDay.reg : '-',
      gearSold, forgeRevenue, setSold, promo, checkpoints,
      rec: lastRec
    },
    days,
    sold,
    mercs,
    upg,
    mats,
    errors
  };
}

function buildAlerts(runs) {
  const alerts = [];
  const scErrs = runs.filter(r => r.errors.length > 0);
  if (scErrs.length) {
    alerts.push({ level: 'err', title: '오류', text: scErrs.map(r => `${styleKo(r.style)}: ${r.errors[0].slice(0, 60)}`).join(' · ') });
  }
  const inc = runs.filter(r => !r.end && r.errors.length === 0);
  if (inc.length) {
    alerts.push({ level: 'warn', title: '미완료', text: inc.map(r => `${styleKo(r.style)}(${r.daysCount}일)`).join(' · ') + ' — 시간 초과' });
  }
  const sp = runs.find(r => r.style === 'spender');
  const lz = runs.find(r => r.style === 'lazy');
  if (sp && lz && sp.end && lz.end && lz.metrics.lastSales > sp.metrics.lastSales * 1.15) {
    const pct = Math.round((lz.metrics.lastSales / Math.max(1, sp.metrics.lastSales) - 1) * 100);
    alerts.push({ level: 'err', title: '역전', text: `느긋함이 적극 투자보다 매출 +${pct}% (${lz.metrics.lastSales}G vs ${sp.metrics.lastSales}G)` });
  }
  const staleBad = runs.filter(r => r.metrics.staleMax >= 3);
  if (staleBad.length) {
    alerts.push({ level: 'warn', title: '정체', text: staleBad.map(r => `${styleKo(r.style)} ${r.metrics.staleMax}일(${r.metrics.staleRanges.join(', ')})`).join(' · ') });
  }
  const deadList = [];
  if (runs.every(r => r.metrics.gearSold === 0 && (r.metrics.forgeRevenue || 0) === 0 && r.days.every(d => (d.forgeCost || 0) === 0))) deadList.push('대장간·장비');
  if (runs.every(r => (r.metrics.rec.inn || 0) === 0)) deadList.push('여관');
  if (deadList.length) {
    alerts.push({ level: 'warn', title: '미사용', text: deadList.join(' · ') + ' (0건)' });
  }
  const spamRuns = runs.filter(r => r.days.some(d => d.maxRepeat >= 5));
  if (spamRuns.length) {
    alerts.push({
      level: 'err',
      title: '봇 반복',
      text: spamRuns.map(r => {
        const worst = r.days.reduce((a, b) => (b.maxRepeat > a.maxRepeat ? b : a), r.days[0]);
        const top = worst.eventGroups.find(g => g.count === worst.maxRepeat);
        return `${styleKo(r.style)} ${worst.d}일 "${tokKo(top.key)}" ×${top.count}`;
      }).join(' · ')
    });
  }
  const tight = runs.filter(r => r.metrics.lowCashDays >= 4);
  if (tight.length) {
    alerts.push({ level: 'warn', title: '자금 바닥', text: tight.map(r => `${styleKo(r.style)} ${r.metrics.lowCashDays}일`).join(' · ') });
  }
  return alerts;
}

function buildAnalysis(runs) {
  if (!runs.length) return [];
  const items = [];
  const avg = arr => arr.length ? arr.reduce((a, b) => a + b, 0) / arr.length : 0;

  // 1. 골드 수지 (계속 돈이 남는지 vs 부족한지)
  const dailySales = runs.map(r => r.metrics.avgSales || 0);
  const dailySpend = runs.map(r => {
    const sp = r.days.reduce((s, d) => s + (d.out != null ? Math.abs(d.out) : Math.abs((d.bounty || 0) + (d.revive || 0))), 0);
    return r.days.length ? sp / r.days.length : 0;
  });
  const avgIn = Math.round(avg(dailySales));
  const avgOut = Math.round(avg(dailySpend));
  const avgNet = avgIn - avgOut;
  const avgWallet = Math.round(avg(runs.map(r => r.metrics.lastWallet || 0)));
  const avgLowDays = Math.round(avg(runs.map(r => r.metrics.lowCashDays || 0)) * 10) / 10;
  const avgEquip = Math.round(avg(runs.map(r => r.days.reduce((s, d) => s + (d.equipCost || 0) + (d.enhanceCost || 0), 0))));
  const avgRevive = Math.round(avg(runs.map(r => r.days.reduce((s, d) => s + (d.reviveCost || 0), 0))));
  const avgOther = Math.round(avg(runs.map(r => r.days.reduce((s, d) => s + (d.otherCost || 0), 0))));
  const avgDays = Math.max(1, Math.round(avg(runs.map(r => r.daysCount || 1))));
  const spendPct = avgIn > 0 ? Math.round((avgOut / avgIn) * 100) : 0;

  if (avgNet > avgIn * 0.45 && avgWallet >= 500) {
    const addCraftDay = Math.round((avgOther / avgDays) * 0.35);
    const addEquipDay = Math.round((avgEquip / avgDays) * 0.5) || Math.round(avgIn * 0.15);
    items.push({
      level: 'warn', topic: '골드 과잉 (계속 남음)',
      finding: `일평균 매출 ${avgIn.toLocaleString()}G 대비 지출 ${avgOut.toLocaleString()}G(${spendPct}%)로 하루 +${avgNet.toLocaleString()}G씩 쌓여 평균 잔액 ${avgWallet.toLocaleString()}G입니다.`,
      action: '고정 운영비를 올리거나 중반 이후 선택형 골드 소비처를 늘려 지출률을 75~90% 선으로 맞추세요.',
      options: [
        { name: '방안 A · 제작비율(CRAFT_RATE) +10%p 상향', predict: `일 지출 약 +${addCraftDay}G → 지출률 ${spendPct}% → ${Math.min(99, Math.round((avgOut + addCraftDay) / Math.max(1, avgIn) * 100))}%`, tradeoff: '강제 지출이라 초반 잔고가 얇을 때 제작이 막힐 수 있음' },
        { name: '방안 B · 장비 지급·강화 비용 +50% 상향', predict: `일 지출 약 +${addEquipDay}G → 중후반 잔액 증가 폭 완화`, tradeoff: '사망 시 장비 손실 부담이 커져 생존률 밸런스와 같이 봐야 함' },
        { name: '방안 C · 레시피·지역 해금에 골드 추가', predict: '구간별 목돈 소비로 중반 적체 해소, 평소 운영은 멈추지 않음', tradeoff: '해금이 다 끝난 후반부에는 다시 골드가 쌓일 수 있음' }
      ]
    });
  } else if (avgLowDays >= 4) {
    const equipSave = Math.round((avgEquip / avgDays) * 0.3);
    const revSave = Math.round((avgRevive / avgDays) * 0.5);
    items.push({
      level: 'warn', topic: '자금 압박 과다 (0G 데드락 위험)',
      finding: `3일차 이후 잔액 10G 이하로 막힌 날이 평균 ${avgLowDays}일입니다 (평균 잔액 ${avgWallet.toLocaleString()}G · 장비 ${avgEquip.toLocaleString()}G · 부활 ${avgRevive.toLocaleString()}G).`,
      action: '자동 지출(장비 지급·부활)이 지갑 마지막 1G까지 쓰지 않도록 안전선을 두거나 핵심 지출처를 낮추세요.',
      options: [
        { name: '방안 A · 자동 장비 지급·강화에 최소 운영자금 50G 안전선', predict: `0G 정체 일수 ${avgLowDays}일 → 0~1일로 즉시 해소 (매출 흐름 복구)`, tradeoff: '잔고가 50~90G일 때 저가 장비 교체가 잠깐 미뤄짐' },
        { name: '방안 B · 장비 제작비 100% → 70% 완화', predict: `일 지출 약 -${equipSave}G 절감 (지출률 ${spendPct}% → ${Math.max(0, Math.round((avgOut - equipSave) / Math.max(1, avgIn) * 100))}%)`, tradeoff: '장비 손실에 대한 긴장감이 소폭 줄어듦' },
        { name: '방안 C · 부활비 50% 완화 또는 무료 대기 7일 → 3~4일', predict: `부활 지출 약 -${revSave}G/일 절감 → 레시피·장비 투자 여력 확보`, tradeoff: '사망 페널티 체감이 약해질 수 있음' }
      ]
    });
  } else {
    items.push({
      level: 'ok', topic: '골드 수지 균형',
      finding: `일평균 매출 ${avgIn.toLocaleString()}G · 지출 ${avgOut.toLocaleString()}G(${spendPct}%) · 마감 잔액 평균 ${avgWallet.toLocaleString()}G로 급격한 적체나 파산이 없습니다.`,
      action: '현재 수입·지출 비율은 무난합니다. 28~40일 후반부에도 잔액이 폭증하지 않는지만 확인하세요.',
      options: [
        { name: '검증 A · 28일 장기 테스트 실행', predict: '설산·용의 둥지 구간에서 지출률 유지 여부 확인', tradeoff: '실행 시간 약 10~12분 소요' }
      ]
    });
  }

  // 2. 성향 간 변별력 (어떤 전략을 써도 비슷한지)
  const sp = runs.find(r => r.style === 'spender');
  const lz = runs.find(r => r.style === 'lazy');
  const maxAvg = Math.max(...dailySales);
  const minAvg = Math.min(...dailySales);
  const spreadPct = avgIn > 0 ? Math.round(((maxAvg - minAvg) / avgIn) * 100) : 0;
  if (sp && lz && sp.end && lz.end && lz.metrics.avgSales > sp.metrics.avgSales * 1.1) {
    const gap = lz.metrics.avgSales - sp.metrics.avgSales;
    items.push({
      level: 'err', topic: '전략 역전 (방치가 적극을 이김)',
      finding: `느긋함(일평균 ${lz.metrics.avgSales.toLocaleString()}G)이 적극 투자(${sp.metrics.avgSales.toLocaleString()}G)보다 +${gap.toLocaleString()}G 더 잘 벌고 있습니다.`,
      action: '적극 투자가 빠른 지출 때문에 0G에 걸리지 않도록 안전선을 두고, 자주 관리할 때의 보상을 키우세요.',
      options: [
        { name: '방안 A · 자동 지출(장비·부활) 최소 운영자금 안전선 추가', predict: `적극 투자의 0G 정체 해소 → 일매출 ${sp.metrics.avgSales.toLocaleString()}G → ${Math.round(lz.metrics.avgSales * 1.05).toLocaleString()}G 이상 회복 예상`, tradeoff: '적극/절약 간 지출 리스크 차이는 별도로 조절 필요' },
        { name: '방안 B · 상위 제작 상품(UPGRADED) 마진 +20% 상향', predict: '레시피를 빨리 여는 적극 투자의 중반 매출이 느긋함 대비 +15~20% 우위', tradeoff: '전체 일매출이 올라 승급 기준(AUDIT_NEED)과 함께 점검 필요' }
      ]
    });
  } else if (spreadPct < 20) {
    items.push({
      level: 'warn', topic: '성향별 차이 미미',
      finding: `4성향 일평균 매출 범위가 ${minAvg.toLocaleString()}~${maxAvg.toLocaleString()}G(격차 ${spreadPct}%)로, 어떤 전략을 선택해도 결과가 거의 비슷합니다.`,
      action: '플레이 스타일(절약 vs 적극 투자 vs 의뢰 집중)에 따라 뚜렷한 장단점이 갈리도록 효율·리스크 차이를 키우세요.',
      options: [
        { name: '방안 A · 상위 상품/레시피 수익 격차 확대', predict: `적극 투자 매출 +10~20% → 성향 격차 ${spreadPct}% → 25~35% 확대`, tradeoff: '방치형(느긋함) 플레이어의 초반 체감 속도가 상대적으로 느려질 수 있음' },
        { name: '방안 B · 의뢰 보상(전리품 묶음·명예) +20% 상향', predict: '의뢰 집중 성향의 지역 해금·상위 상품 전환 속도 가속', tradeoff: '재료 과잉으로 창고가 남을 수 있음' }
      ]
    });
  } else {
    items.push({
      level: 'ok', topic: '성향 변별력 양호',
      finding: `4성향 일평균 매출이 ${minAvg.toLocaleString()}~${maxAvg.toLocaleString()}G(격차 ${spreadPct}%)로 플레이 방식에 따른 차이가 드러납니다.`,
      action: '현재 격차를 유지하면서 각 성향이 의도한 강점(절약=안정, 의뢰=빠른 해금)대로 나오는지 점검하세요.'
    });
  }

  // 3. 수입원 비중 (상점 · 호프·요리 · 대장간 · 보급 물약 · 여관)
  const rev = { shop: 0, pubCook: 0, forge: 0, pot: 0, inn: 0 };
  for (const r of runs) {
    for (const d of r.days) {
      rev.shop += d.shop || 0;
      rev.pubCook += (d.pub || 0) + (d.cook || 0);
      rev.forge += d.forge || 0;
      rev.pot += d.pot || 0;
      rev.inn += (d.inn || 0) + (d.tip || 0);
    }
  }
  const revTot = Math.max(1, rev.shop + rev.pubCook + rev.forge + rev.pot + rev.inn);
  const pct = k => Math.round((rev[k] / revTot) * 100);
  const partsDesc = `상점 ${pct('shop')}% · 호프·요리 ${pct('pubCook')}% · 대장간 ${pct('forge')}% · 보급 물약 ${pct('pot')}% · 여관 ${pct('inn')}%`;
  if (pct('shop') >= 70) {
    const pubAdd = Math.round(rev.pubCook * 0.4);
    const pubPctA = Math.round(((rev.pubCook + pubAdd) / (revTot + pubAdd)) * 100);
    const shopPctA = Math.round((rev.shop / (revTot + pubAdd)) * 100);
    const dayAddA = Math.round(pubAdd / (runs.length * avgDays));
    const pubShift = Math.round(rev.pubCook * 0.5);
    const shopShift = Math.round(rev.shop * 0.08);
    const pubPctB = Math.round(((rev.pubCook + pubShift) / Math.max(1, revTot + pubShift - shopShift)) * 100);
    const shopPctB = Math.round(((rev.shop - shopShift) / Math.max(1, revTot + pubShift - shopShift)) * 100);
    items.push({
      level: 'warn', topic: '수입원 상점 편중',
      finding: `전체 수입의 ${pct('shop')}%가 상점에 몰려 있습니다 (${partsDesc}).`,
      action: '호프·요리·여관의 단가나 회전율을 올려 후반 시설 해금의 체감 보상을 키우세요.',
      options: [
        { name: '방안 A · 호프·요리 단가 +40% (DISH_PRICE_RATE 0.8→1.1)', predict: `호프·요리 ${pct('pubCook')}% → ${pubPctA}%, 상점 ${pct('shop')}% → ${shopPctA}% (일매출 약 +${dayAddA}G)`, tradeoff: '호프가 주 수입원보다 커지지 않게 상한 확인 필요' },
        { name: '방안 B · 호프 입장률 30% → 45% (PUB_CHANCE)', predict: `호프·요리 ${pct('pubCook')}% → ${pubPctB}%, 상점 ${pct('shop')}% → ${shopPctB}%`, tradeoff: '1층 상점 방문 손님이 일부 줄어 매대 회전율 소폭 감소' },
        { name: '방안 C · 여관 해금 앞당김(D급→E급) 또는 침대 숙박비 +50%', predict: `여관 ${pct('inn')}% → 5~10% 구간 형성 (고정 일매출 확보)`, tradeoff: '초반 골드 수급이 빨라져 지출 균형 재확인 필요' }
      ]
    });
  } else if (pct('forge') >= 35) {
    items.push({
      level: 'warn', topic: '대장간 수입 비중 과대',
      finding: `대장간이 전체 매출의 ${pct('forge')}%를 차지합니다 (${partsDesc}).`,
      action: '장비 판매/강화 수익이 상점·요리를 압도하면 운영 밸런스가 무너질 수 있으니 장비 가격·강화 삯 비중을 점검하세요.'
    });
  } else {
    items.push({
      level: 'ok', topic: '수입원 분포',
      finding: partsDesc,
      action: pct('inn') === 0 ? '여관 수입이 0%입니다. 여관 해금 시점이나 침대 숙박비를 확인해 보세요.' : '주 수입원이 고르게 분산되어 있습니다.'
    });
  }

  // 4. 용병 사망 · 생존 밸런스
  const deathsPerDay = avg(runs.map(r => r.daysCount ? r.metrics.deathsTotal / r.daysCount : 0));
  const dpd = Math.round(deathsPerDay * 10) / 10;
  const totDeaths = runs.reduce((s, r) => s + r.metrics.deathsTotal, 0);
  const totJobs = Math.max(1, runs.reduce((s, r) => s + (r.metrics.jobsDone || 0), 0));
  const deathRate = Math.round((totDeaths / totJobs) * 100);
  if (dpd >= 2.0) {
    const revDropA = Math.round(avgRevive * 0.3);
    const revDropB = Math.round(avgRevive * 0.4);
    items.push({
      level: 'err', topic: '용병 사망 과다',
      finding: `하루 평균 ${dpd}명(4성향 합 ${totDeaths}회 · 의뢰당 사망률 약 ${deathRate}%)이 사망하며 부활비 평균 ${avgRevive.toLocaleString()}G가 빠집니다.`,
      action: '기본 생존률 또는 대비 페널티를 완화하거나, 봇/플레이어의 세트·보석 매칭을 개선하세요.',
      options: [
        { name: '방안 A · 지역 기본 생존률 +10%p (REGION_SURVIVE)', predict: `의뢰당 사망률 ${deathRate}% → 약 ${Math.max(5, deathRate - 10)}% · 부활비 약 -${revDropA.toLocaleString()}G 절감`, tradeoff: '초반~중반 전체가 쉬워져 물약·보석 세팅 체감이 다소 완화' },
        { name: '방안 B · 대비·보석 미충족 페널티(GUARD_LOSS/TRAIT_LOSS) 30% 완화', predict: `세팅 미완 구간 사망률 약 -${Math.round(deathRate * 0.35)}%p · 부활비 약 -${revDropB.toLocaleString()}G 절감`, tradeoff: '맞춤 세트를 안 챙겨도 버틸 수 있어 세트 교체 동기 약화 우려' },
        { name: '방안 C · 봇 세트 2~3개 분리(지역별 위험 맞춤 + 맞는 보석)', predict: '게임 수치 변경 없이 실제 숙련 플레이어 기준 사망률(15~20%대) 확인', tradeoff: '초보 플레이어(세트 1개만 쓰는 경우)의 체감 난이도는 그대로 남음' }
      ]
    });
  } else if (dpd === 0) {
    items.push({
      level: 'warn', topic: '사망 0회 (긴장감 부족)',
      finding: '전 기간 동안 용병 사망이 한 번도 발생하지 않았습니다.',
      action: '체력 물약·장비 대비·부활 시스템의 존재감이 약해지므로 상위 지역 난이도나 위험 패널티를 소폭 올리는 것을 검토하세요.'
    });
  } else {
    items.push({
      level: 'ok', topic: '용병 사망 적정',
      finding: `하루 평균 ${dpd}명 사망(의뢰당 약 ${deathRate}%)으로 위기감과 회복 순환이 유지됩니다.`,
      action: '특정 지역에서 사망이 몰리는지만 일별 원본 탭에서 확인하세요.'
    });
  }

  // 5. 승급·콘텐츠 가동
  const maxStale = Math.max(...runs.map(r => r.metrics.staleMax || 0));
  const blockers = runs.flatMap(r => (r.metrics.promo?.blockers || []).map(b => b.label));
  const topBlocker = blockers.length ? [...new Set(blockers)].slice(0, 3).join(', ') : '없음';
  const unused = [];
  if (runs.every(r => (r.metrics.rec.inn || 0) === 0)) unused.push('여관');
  if (runs.every(r => (r.metrics.forgeRevenue || 0) === 0 && r.metrics.gearSold === 0 && r.days.every(d => (d.forgeCost || 0) === 0))) unused.push('대장간');
  if (maxStale >= 3 || unused.length) {
    items.push({
      level: 'warn', topic: '진행 정체 / 미사용 콘텐츠',
      finding: `최대 변화 없는 날 ${maxStale}일 · 다음 승급 주요 병목: ${topBlocker}${unused.length ? ` · 미사용: ${unused.join(', ')}` : ''}.`,
      action: unused.length ? `${unused.join(', ')}의 해금 시점(등급·명예 비용)을 앞당기거나 조건을 낮춰 테스트 기간 내 체험되게 조정하세요.` : '정체 구간에 중간 목표(연구·지역 해금)가 닿도록 명예 획득량 또는 해금 비용을 조정하세요.',
      options: unused.length ? [
        { name: `방안 A · ${unused.join(', ')} 해금 등급 1단계 앞당기기`, predict: `14일 테스트 구간 내 ${unused.join(', ')} 가동 시작`, tradeoff: '초반에 열린 콘텐츠가 많아져 UI 학습 부담 증가 가능' },
        { name: '방안 B · 테스트 기간 14일 → 28일로 확장 확인', predict: '게임 수치 변경 없이 후반 콘텐츠 자연 해금 시점 검증', tradeoff: '14일 플레이 기준 체험 누락은 그대로 남음' }
      ] : [
        { name: '방안 A · 승급 최고 일매출 조건(AUDIT_NEED) 15~20% 하향', predict: `${topBlocker} 병목 해소 → 승급 시점 2~4일 단축`, tradeoff: '전체 게임 클리어(A급) 속도가 빨라질 수 있음' }
      ]
    });
  }

  return items;
}

function parseRunDir(dirPath, id) {
  const condPath = path.join(dirPath, 'cond.json');
  const condMeta = fs.existsSync(condPath) ? JSON.parse(fs.readFileSync(condPath, 'utf8')) : {};
  const runs = [];
  for (let i = 1; i <= 4; i++) {
    const f = path.join(dirPath, `out${i}.txt`);
    if (!fs.existsSync(f)) continue;
    const ef = path.join(dirPath, `err${i}.txt`);
    const errText = fs.existsSync(ef) ? fs.readFileSync(ef, 'utf8') : '';
    runs.push(parseOutText(fs.readFileSync(f, 'utf8'), errText, i));
  }
  const firstCond = runs.find(r => r.cond)?.cond || {};
  const days = condMeta.days || firstCond.days || (runs[0]?.daysCount || 0);
  const seed = condMeta.seed ?? firstCond.seed ?? 0;
  const minSucc = condMeta.minSucc ?? firstCond.min_succ ?? 0.35;
  const avgNum = arr => {
    const v = arr.filter(x => x != null);
    return v.length ? Math.round((v.reduce((a, b) => a + b, 0) / v.length) * 10) / 10 : null;
  };
  const overview = {
    emptyAvg: avgNum(runs.map(r => r.metrics.emptyAvg)),
    visAvg: avgNum(runs.map(r => r.metrics.visAvg)),
    visitsAvg: avgNum(runs.map(r => r.metrics.visitsAvg)),
    stayAvg: avgNum(runs.map(r => r.metrics.stayAvg)),
    missRate: avgNum(runs.map(r => r.metrics.missRate)),
    staleMax: runs.length ? Math.max(...runs.map(r => r.metrics.staleMax)) : 0,
    deathsTotal: runs.reduce((s, r) => s + r.metrics.deathsTotal, 0),
    gearSold: runs.reduce((s, r) => s + r.metrics.gearSold, 0),
    setSold: runs.reduce((s, r) => s + r.metrics.setSold, 0),
    innTotal: runs.reduce((s, r) => s + (r.metrics.rec.inn || 0), 0),
    errCount: runs.reduce((s, r) => s + r.errors.length, 0)
  };
  return {
    id,
    createdAt: condMeta.createdAt || id,
    memo: condMeta.memo || '',
    cond: { days, seed, minSucc, styles: runs.map(r => r.style), runs: runs.length },
    labels: LABELS,
    overview,
    alerts: buildAlerts(runs),
    analysis: buildAnalysis(runs),
    runs
  };
}

function aggregateBatch(ids) {
  const valid = ids.filter(id => /^[a-zA-Z0-9_-]+$/.test(id) && fs.existsSync(path.join(RUNS_DIR, id)));
  const parsed = valid.map(id => parseRunDir(path.join(RUNS_DIR, id), id));
  const styles = ['spender', 'saver', 'jobs', 'lazy'];
  const mm = (arr) => {
    const v = arr.filter(x => x != null && !isNaN(x));
    if (!v.length) return null;
    return {
      avg: Math.round((v.reduce((a, b) => a + b, 0) / v.length) * 100) / 100,
      min: Math.min(...v),
      max: Math.max(...v),
      n: v.length
    };
  };
  const byStyle = {};
  for (const st of styles) {
    const rs = parsed.map(p => p.runs.find(r => r.style === st)).filter(Boolean);
    const forestOpen = rs.filter(r => /\bfor:/.test(r.metrics.lastReg)).length;
    const rankD = rs.filter(r => r.metrics.lastRank !== 'F' && r.metrics.lastRank !== 'E').length;
    byStyle[st] = {
      n: rs.length,
      errCount: rs.filter(r => r.errors.length > 0 || !r.end).length,
      spamCount: rs.filter(r => r.days.some(d => d.maxRepeat >= 5)).length,
      forestOpen,
      rankD,
      empty: mm(rs.map(r => r.metrics.emptyAvg)),
      vis: mm(rs.map(r => r.metrics.visAvg)),
      stay: mm(rs.map(r => r.metrics.stayAvg)),
      miss: mm(rs.map(r => r.metrics.missRate)),
      stale: mm(rs.map(r => r.metrics.staleMax)),
      deaths: mm(rs.map(r => r.metrics.deathsTotal)),
      sales: mm(rs.map(r => r.metrics.lastSales)),
      totalSales: mm(rs.map(r => r.metrics.totalSales)),
      avgSales: mm(rs.map(r => r.metrics.avgSales)),
      wallet: mm(rs.map(r => r.metrics.lastWallet)),
      lowCash: mm(rs.map(r => r.metrics.lowCashDays)),
      bountyTotal: mm(rs.map(r => r.metrics.bountyTotal)),
      jobsDone: mm(rs.map(r => r.metrics.jobsDone)),
      goldHave: mm(rs.map(r => r.metrics.promo?.goldHave)),
      sold: mm(rs.map(r => r.metrics.rec.sold || 0)),
      pub: mm(rs.map(r => r.metrics.rec.pub || 0)),
      dish: mm(rs.map(r => r.metrics.rec.dish || 0)),
      craft: mm(rs.map(r => r.metrics.rec.craft || 0)),
      inn: mm(rs.map(r => r.metrics.rec.inn || 0)),
      gear: mm(rs.map(r => r.metrics.gearSold)),
      sets: mm(rs.map(r => r.metrics.setSold))
    };
  }
  const reversalCount = parsed.filter(p => {
    const sp = p.runs.find(r => r.style === 'spender');
    const lz = p.runs.find(r => r.style === 'lazy');
    return sp && lz && lz.metrics.lastSales > sp.metrics.lastSales * 1.15;
  }).length;
  return { count: parsed.length, ids: valid, reversalCount, byStyle };
}

function listSavedRuns() {
  if (!fs.existsSync(RUNS_DIR)) return [];
  const dirs = fs.readdirSync(RUNS_DIR, { withFileTypes: true })
    .filter(d => d.isDirectory())
    .map(d => d.name)
    .sort()
    .reverse();
  return dirs.map(id => {
    const p = parseRunDir(path.join(RUNS_DIR, id), id);
    return { id: p.id, createdAt: p.createdAt, memo: p.memo, cond: p.cond, overview: p.overview, alertCount: p.alerts.length };
  });
}

function archiveFromScratch(meta = {}) {
  const id = makeRunId();
  const dst = path.join(RUNS_DIR, id);
  fs.mkdirSync(dst, { recursive: true });
  let copied = 0;
  for (let i = 1; i <= 4; i++) {
    const srcOut = path.join(SCRATCH, `out${i}.txt`);
    const srcErr = path.join(SCRATCH, `err${i}.txt`);
    if (fs.existsSync(srcOut)) {
      fs.copyFileSync(srcOut, path.join(dst, `out${i}.txt`));
      copied++;
    }
    if (fs.existsSync(srcErr)) fs.copyFileSync(srcErr, path.join(dst, `err${i}.txt`));
  }
  if (copied === 0) {
    fs.rmSync(dst, { recursive: true, force: true });
    throw new Error('복사할 out*.txt 로그가 없습니다.');
  }
  const condObj = { ...meta, createdAt: new Date().toISOString() };
  fs.writeFileSync(path.join(dst, 'cond.json'), JSON.stringify(condObj, null, 2), 'utf8');
  return id;
}

function readProgress() {
  const prog = [];
  for (let i = 1; i <= 4; i++) {
    const f = path.join(SCRATCH, `out${i}.txt`);
    if (!fs.existsSync(f)) { prog.push({ i, day: 0, done: false }); continue; }
    const txt = fs.readFileSync(f, 'utf8');
    const ds = [...txt.matchAll(/^D(\d+) /gm)];
    const day = ds.length ? Number(ds[ds.length - 1][1]) : 0;
    const done = /^END /m.test(txt);
    prog.push({ i, day, done });
  }
  return prog;
}

function isLockActive() {
  if (!fs.existsSync(LOCK_FILE)) return false;
  const pid = Number(fs.readFileSync(LOCK_FILE, 'utf8').trim());
  if (!pid) return false;
  try { process.kill(pid, 0); return true; } catch { return false; }
}

function startRun({ days, seed, minSucc, memo }) {
  if (activeJob || isLockActive()) throw new Error('이미 테스트가 실행 중입니다.');
  const d = Math.max(2, Math.min(60, Math.round(Number(days) || 28)));
  const s = Math.max(0, Math.min(999999, Math.round(Number(seed) || 0)));
  const ms = Math.max(0.1, Math.min(0.9, Number(minSucc) || 0.35));
  const cleanMemo = String(memo || '').slice(0, 120);
  // clear old out files so progress starts from 0
  if (fs.existsSync(SCRATCH)) {
    for (let i = 1; i <= 4; i++) {
      for (const p of [`out${i}.txt`, `err${i}.txt`]) {
        const fp = path.join(SCRATCH, p);
        if (fs.existsSync(fp)) fs.unlinkSync(fp);
      }
    }
  }
  const args = [
    '-ExecutionPolicy', 'Bypass', '-File', path.join(ROOT, 'tools', 'runtest.ps1'),
    '-Runs', '4', '-Days', String(d), '-Seed', String(s), '-MinSucc', ms.toFixed(2)
  ];
  const child = spawn('powershell', args, { cwd: ROOT, windowsHide: true });
  const cond = { days: d, seed: s, minSucc: ms, memo: cleanMemo };
  activeJob = { startedAt: Date.now(), cond, child, lastId: null, error: null };
  let stderr = '';
  child.stderr.on('data', c => { stderr += c.toString(); });
  child.on('close', code => {
    const job = activeJob;
    activeJob = null;
    if (code === 0) {
      try { archiveFromScratch(job.cond); } catch (e) { console.error('[balance-tool] archive failed:', e.message); }
    } else {
      console.error('[balance-tool] runtest failed code=', code, stderr.slice(0, 300));
    }
  });
  return cond;
}

function sendJson(res, status, obj) {
  const body = JSON.stringify(obj);
  res.writeHead(status, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(body);
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let buf = '';
    req.on('data', c => { buf += c; if (buf.length > 65536) reject(new Error('Body too large')); });
    req.on('end', () => {
      try { resolve(buf ? JSON.parse(buf) : {}); } catch (e) { reject(e); }
    });
    req.on('error', reject);
  });
}

function runSelfTest() {
  const sample = [
    'STYLE spender',
    'COND days=4 every=0 style=spender seed=42 min_succ=0.35',
    'D01 sales=100/80 in=100 clean=95 rep=10(E) wallet=20 lo=5 served=5 missed=1 stolen=0 | shop 70, 호프 매출 30 | mea:D0 | mercs FFE | buy pub1',
    'ALIVE empty=40 avg=1.20 stay=18.5 visits=6 missed=1 deaths=0 shop=60 pub=20 board=10 sell=0 leave=10',
    'REC { "sold": 10, "pub": 3, "dish": 0, "craft": 0, "inn": 0 } TROPHY []',
    'D02 sales=120/80 in=120 clean=95 rep=10(E) wallet=50 lo=20 served=6 missed=0 stolen=0 | shop 90, 호프 매출 30 | mea:D0 | mercs FFE | buy ',
    'ALIVE empty=30 avg=1.50 stay=20.0 visits=6 missed=0 deaths=1 shop=50 pub=30 board=10 sell=0 leave=10',
    'REC { "sold": 22, "pub": 7, "dish": 1, "craft": 0, "inn": 0 } TROPHY []',
    'D03 sales=140/80 in=140 clean=95 rep=10(E) wallet=80 lo=40 served=7 missed=1 stolen=0 | shop 100, 호프 매출 40 | mea:D0 | mercs FFE | buy ',
    'ALIVE empty=20 avg=1.80 stay=22.0 visits=8 missed=1 deaths=0 shop=55 pub=25 board=10 sell=0 leave=10',
    'REC { "sold": 35, "pub": 11, "dish": 2, "craft": 0, "inn": 0 } TROPHY []',
    'D04 sales=160/80 in=160 clean=95 rep=10(E) wallet=90 lo=40 served=8 missed=0 stolen=0 | shop 110, 호프 매출 50 | mea:D0 | mercs FFE | buy ',
    'ALIVE empty=25 avg=1.70 stay=21.0 visits=8 missed=0 deaths=0 jobs=9 shop=55 pub=25 board=10 sell=0 leave=10',
    'AUDIT { "sold": 45, "jobs": 9, "pub": 15, "gold": 160, "days": 4 } lv=1 last=-',
    'PROMO fac_shop=100 fac_board=50 gold=27',
    'REC { "sold": 45, "pub": 15, "dish": 2, "craft": 0, "inn": 0 } TROPHY []',
    'END day=5 over=false wallet=90 cleared=false rep=10',
    'SOLD bread:20/60G wpn_meadow:2/80G'
  ].join('\n');
  const p = parseOutText(sample, '', 1);
  assert.strictEqual(p.cond.seed, 42);
  assert.strictEqual(p.daysCount, 4);
  assert.strictEqual(p.metrics.deathsTotal, 1);
  assert.strictEqual(p.metrics.staleMax, 3); // D2, D3, D4 no events
  assert.strictEqual(p.metrics.gearSold, 2);
  assert.strictEqual(p.days[1].dRec.sold, 12);
  assert.strictEqual(p.metrics.emptyAvg, 28.8);
  assert.strictEqual(p.metrics.missRate, 7.1); // 2 / 28
  assert.strictEqual(p.metrics.jobsDone, 9);
  assert.strictEqual(p.metrics.totalSales, 520);
  assert.strictEqual(p.metrics.avgSales, 130);
  assert.strictEqual(p.metrics.promo.nextRank, 'D');
  assert.strictEqual(p.metrics.promo.blockers.length, 2);
  assert.strictEqual(LABELS.products.herb, '약초');
  assert.strictEqual(LABELS.materials.wildherb, '야생 약초');
  assert.strictEqual(LABELS.upgrades.pub, '호프 개장');
  console.log('SELF-TEST OK', {
    products: Object.keys(LABELS.products).length,
    materials: Object.keys(LABELS.materials).length,
    upgrades: Object.keys(LABELS.upgrades).length,
    research: Object.keys(LABELS.research).length,
    furniture: Object.keys(LABELS.furniture).length
  });
}

if (process.argv.includes('--self-test')) {
  runSelfTest();
  process.exit(0);
}

const server = http.createServer(async (req, res) => {
  try {
    const url = new URL(req.url, `http://${HOST}:${PORT}`);
    if (req.method === 'GET' && url.pathname === '/') {
      res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
      res.end(fs.readFileSync(HTML_PATH, 'utf8'));
      return;
    }
    if (req.method === 'GET' && url.pathname === '/api/runs') {
      sendJson(res, 200, { runs: listSavedRuns(), hasScratch: fs.existsSync(path.join(SCRATCH, 'out1.txt')) });
      return;
    }
    if (req.method === 'GET' && url.pathname === '/api/batch') {
      const rawIds = (url.searchParams.get('ids') || '').split(',').map(s => s.trim()).filter(Boolean);
      sendJson(res, 200, aggregateBatch(rawIds));
      return;
    }
    if (req.method === 'GET' && url.pathname.startsWith('/api/runs/')) {
      const id = decodeURIComponent(url.pathname.slice('/api/runs/'.length));
      if (!/^[a-zA-Z0-9_-]+$/.test(id)) return sendJson(res, 400, { error: '잘못된 기록 ID' });
      const dir = path.join(RUNS_DIR, id);
      if (!fs.existsSync(dir)) return sendJson(res, 404, { error: '기록 없음' });
      sendJson(res, 200, parseRunDir(dir, id));
      return;
    }
    if (req.method === 'GET' && url.pathname === '/api/status') {
      sendJson(res, 200, {
        running: Boolean(activeJob) || isLockActive(),
        cond: activeJob ? activeJob.cond : null,
        elapsedSec: activeJob ? Math.round((Date.now() - activeJob.startedAt) / 1000) : 0,
        progress: (activeJob || isLockActive()) ? readProgress() : []
      });
      return;
    }
    if (req.method === 'POST' && url.pathname === '/api/import-latest') {
      const body = await readBody(req);
      const id = archiveFromScratch({ memo: String(body.memo || '기존 로그 가져오기').slice(0, 120) });
      sendJson(res, 200, { id });
      return;
    }
    if (req.method === 'POST' && url.pathname === '/api/run') {
      const body = await readBody(req);
      const cond = startRun(body);
      sendJson(res, 200, { ok: true, cond });
      return;
    }
    sendJson(res, 404, { error: 'Not found' });
  } catch (e) {
    sendJson(res, 400, { error: e.message || String(e) });
  }
});

server.listen(PORT, HOST, () => {
  console.log(`Balance Tool listening at http://${HOST}:${PORT}`);
});
