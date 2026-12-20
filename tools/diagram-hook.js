// UserPromptSubmit hook: the user says "만들자" → a reminder to show a diagram first (12-20 사용자: "훅은 걸어줘야겠는데", "다 할 필욘 없는데").
// A reminder only, never a block; messages from other sessions and long texts are skipped.
let raw = '';
process.stdin.on('data', d => raw += d).on('end', () => {
  let p = '';
  try { p = String(JSON.parse(raw).prompt || ''); } catch { return; }
  if (/cross-session|side-sessions-event|task-notification/.test(p)) return;
  p = p.replace(/<!--[\s\S]*?-->/g, '').split('\n').filter(l => !/^\s*>/.test(l)).join('\n').trim(); // the user's own words, not what they quote
  if (p.length > 200 || !/만들(자|어|기|까|게)|구현|시작(하자|해|$)|진행(하자|해)|추천대로|이대로\s*(하|가|해)/.test(p)) return;
  process.stdout.write(JSON.stringify({ hookSpecificOutput: { hookEventName: 'UserPromptSubmit', additionalContext:
    '만들기 전에 확인: 인터뷰로 정한 기획이거나 여러 물건·화면·단계가 이어지는 변경인데 다이어그램(visualize 도구)을 아직 안 보여 줬으면, 만들지 말고 다이어그램부터 보여 주고 고칠 곳을 묻는다(표로 대신하지 않는다). 숫자·글자·버튼·버그처럼 작은 수정이거나 이미 보여 줬으면 그냥 만든다.' } }));
});
