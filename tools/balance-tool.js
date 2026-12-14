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
  fac_shop: '매대 등급', fac_board: '게시판 등급', fac_forge: '대장간 등급',
  fac_pub: '호프 세트 등급', fac_inn: '여관 등급', gold: '최고 일매출', dragon: '용의 둥지 S급'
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
    const dm = l.match(/^D(\d+) sales=(\d+)\/(\d+) in=(\d+) clean=(\d+) rep=(\d+)\((\w)\) wallet=(\d+) lo=(\d+) served=(\d+) missed=(\d+) stolen=(\d+) \| (.*?) \| (.*?) \| mercs (\w*) \| buy (.*)$/);
    if (dm) {
      const d = Number(dm[1]);
      const parts = {};
      for (const p of dm[13].split(', ')) {
        const q = p.match(/^(.+?) (-?\d+)$/);
        if (q) parts[q[1]] = Number(q[2]);
      }
      const events = [];
      if (dm[7] !== prevRank) {
        if (!rankUp[dm[7]]) rankUp[dm[7]] = d;
        if (prevRank) events.push(`길드 ${dm[7]}급`);
        prevRank = dm[7];
      }
      for (const r of dm[14].split(' ').filter(Boolean)) {
        const [k, v] = r.split(':');
        const g = v.replace(/\d+$/, '');
        if (!regUp[k]) regUp[k] = {};
        if (!regUp[k][g]) regUp[k][g] = d;
        if (prevReg[k] && prevReg[k] !== g) events.push(`${regKo(k)} ${g}급`);
        if (!prevReg[k] && k !== 'mea') events.push(`${regKo(k)} 해금`);
        prevReg[k] = g;
      }
      const buyStr = dm[16].trim();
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
      curDayObj = {
        d, sales: +dm[2], goal: +dm[3], in: +dm[4], clean: +dm[5], rep: +dm[6], rank: dm[7],
        w: +dm[8], lo: +dm[9], srv: +dm[10], miss: +dm[11], stolen: +dm[12],
        shop: parts['shop'] || 0, pub: parts['호프 매출'] || 0, cook: parts['요리 매출'] || 0,
        bounty: parts['의뢰비'] || 0, pot: parts['보급 물약'] || 0, revive: parts['부활'] || 0,
        tip: parts['팁'] || 0, inn: parts['여관'] || 0, forge: parts['대장간'] || 0,
        reg: dm[14], mercs: dm[15], buy: buyStr,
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
  const setMatches = [...dishesRaw.matchAll(/"set_sold"\s*:\s*(\d+)/g)];
  const setSold = setMatches.reduce((s, m) => s + Number(m[1]), 0);
  const bountyTotal = days.reduce((s, d) => s + (d.bounty < 0 ? Math.abs(d.bounty) : 0), 0);
  const aliveJobsSum = aliveDays.reduce((s, d) => s + (d.alive.jobs || 0), 0);
  const jobsDone = aliveDays.some(d => d.alive.jobs != null) ? aliveJobsSum : (lastAudit?.jobs || 0);

  // 승급 병목 요약 (PROMO 우선, 구버전 로그는 AUDIT 최고 일매출로 보완)
  const nextLv = Math.min(GUILD_RANKS_KO.length - 1, (lastAuditLv || 1) + 1);
  const nextRank = lastAuditLv >= GUILD_RANKS_KO.length - 1 ? null : GUILD_RANKS_KO[nextLv];
  const goldNeed = nextRank ? (AUDIT_GOLD_NEED[nextLv] || 0) : 0;
  const goldHave = lastAudit?.gold || (days.length ? Math.max(...days.map(d => d.sales)) : 0);
  const promoItems = [];
  if (lastPromo && Object.keys(lastPromo).length) {
    for (const [k, pct] of Object.entries(lastPromo)) {
      promoItems.push({ key: k, label: PROMO_KO[k] || k, pct });
    }
  } else if (nextRank && goldNeed > 0) {
    promoItems.push({ key: 'gold', label: `최고 일매출 (${goldHave}/${goldNeed}G)`, pct: Math.min(100, Math.round(goldHave / goldNeed * 100)) });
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
      emptyAvg, visAvg, stayAvg, actAvg, missRate,
      totalVisits, totalMissed, totalServed,
      deathsTotal, staleMax, staleRanges,
      minLoD3, lowCashDays, bountyTotal, jobsDone,
      lastSales: lastDay ? lastDay.sales : 0,
      lastWallet: lastDay ? lastDay.w : 0,
      lastRank: lastDay ? lastDay.rank : '-',
      lastReg: lastDay ? lastDay.reg : '-',
      gearSold, setSold, promo, checkpoints,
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
  const errs = runs.filter(r => r.errors.length > 0 || !r.end);
  if (errs.length) {
    alerts.push({ level: 'err', title: '실행/스크립트 오류', text: errs.map(r => `${styleKo(r.style)}(${r.errors.length ? r.errors[0].slice(0, 60) : 'END 누락'})`).join(' · ') });
  }
  const sp = runs.find(r => r.style === 'spender');
  const lz = runs.find(r => r.style === 'lazy');
  if (sp && lz && lz.metrics.lastSales > sp.metrics.lastSales * 1.15) {
    const pct = Math.round((lz.metrics.lastSales / Math.max(1, sp.metrics.lastSales) - 1) * 100);
    alerts.push({ level: 'err', title: '전략 역전 의심', text: `느긋함이 적극 투자보다 마지막 날 매출 +${pct}% (${lz.metrics.lastSales}G vs ${sp.metrics.lastSales}G) — 봇 조건 또는 현상금 효율 확인` });
  }
  const staleBad = runs.filter(r => r.metrics.staleMax >= 3);
  if (staleBad.length) {
    alerts.push({ level: 'warn', title: '정체 구간(3일+)', text: staleBad.map(r => `${styleKo(r.style)} 최대 ${r.metrics.staleMax}일(${r.metrics.staleRanges.join(', ')})`).join(' / ') });
  }
  const deadList = [];
  if (runs.every(r => r.metrics.gearSold === 0)) deadList.push('장비 판매 0건');
  if (runs.every(r => r.metrics.setSold === 0)) deadList.push('요리 세트 0건');
  if (runs.every(r => (r.metrics.rec.inn || 0) === 0)) deadList.push('여관 숙박 0건');
  if (deadList.length) {
    alerts.push({ level: 'warn', title: '죽은 콘텐츠(전 성향 0건)', text: deadList.join(' · ') });
  }
  const spamRuns = runs.filter(r => r.days.some(d => d.maxRepeat >= 5));
  if (spamRuns.length) {
    alerts.push({
      level: 'err',
      title: '봇 중복 반복 이상',
      text: spamRuns.map(r => {
        const worst = r.days.reduce((a, b) => (b.maxRepeat > a.maxRepeat ? b : a), r.days[0]);
        const top = worst.eventGroups.find(g => g.count === worst.maxRepeat);
        return `${styleKo(r.style)} ${worst.d}일차 "${tokKo(top.key)}" ×${top.count}`;
      }).join(' · ') + ' (구매 실패 무한 반복)'
    });
  }
  const tight = runs.filter(r => r.metrics.lowCashDays >= 4);
  if (tight.length) {
    alerts.push({ level: 'warn', title: '자금 경색 반복', text: tight.map(r => `${styleKo(r.style)} 3일차 이후 최저 10G 이하 ${r.metrics.lowCashDays}일`).join(' · ') });
  }
  return alerts;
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
