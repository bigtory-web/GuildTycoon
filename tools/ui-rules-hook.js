// PostToolUse hook: when panel.gd is edited, put CLAUDE.md "UI 규칙" in front of the session
// (whole list the first time in a session, a one-line reminder after). The rules live only in CLAUDE.md.
const fs = require('fs'), path = require('path'), os = require('os');
let raw = '';
process.stdin.on('data', d => raw += d).on('end', () => {
  let input = {};
  try { input = JSON.parse(raw); } catch { return; }
  const file = String(input.tool_input?.file_path || '');
  if (!/panel\.gd$/i.test(file)) return;
  const dir = input.cwd || process.env.CLAUDE_PROJECT_DIR || '.';
  let rules = '';
  try {
    const md = fs.readFileSync(path.join(dir, 'CLAUDE.md'), 'utf8');
    const i = md.indexOf('## UI 규칙');
    if (i >= 0) { const j = md.indexOf('\n## ', i + 5); rules = md.slice(i, j < 0 ? undefined : j).trim(); }
  } catch { return; }
  if (!rules) return;
  const mark = path.join(os.tmpdir(), 'ui-rules-' + String(input.session_id || 'x').replace(/\W/g, ''));
  const first = !fs.existsSync(mark);
  if (first) fs.writeFileSync(mark, '1');
  const text = first
    ? 'panel.gd를 고쳤다. 사용자가 여러 번 말한 UI 통일 규칙이다. 이번 변경이 아래 규칙을 모두 지키는지(다른 탭과 같은 공용 함수·같은 모양인지) 확인하고, 보고 전에 ui-check 스킬로 스크린샷을 본다.\n\n' + rules
    : 'panel.gd 변경: CLAUDE.md "UI 규칙"(진열 탭 기준 통일, 공용 함수, 아이콘 칸 테두리, 호버팁, 배치판 X·선택 유지 등)을 지키는지 확인.';
  process.stdout.write(JSON.stringify({ hookSpecificOutput: { hookEventName: 'PostToolUse', additionalContext: text } }));
});
