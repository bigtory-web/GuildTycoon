# 모험가 길드 (Desktop Convenience Store)

Godot 4.7.2 데스크톱 컴패니언 방치형 게임. 화면 아래쪽 띠에 모험가 길드가 있고, 손님(모험가)이 와서 물건을 사고 호프에서 마시고 의뢰를 받아 던전에 간다.

## 문서 (먼저 볼 곳)
- **[docs/기획.md](docs/기획.md)**: 지금 게임이 어떻게 되어 있는지(최신 값만). 기획을 바꾸면 그 줄을 **고쳐 쓴다**(날짜별로 덧붙이지 않는다).
- **[docs/UI규칙.md](docs/UI규칙.md)**: 화면 규칙. panel.gd를 고치면 훅(`tools/ui-rules-hook.js`)이 보여 주고, `ui-check` 스킬이 대조한다. 사용자가 같은 UI 요청을 두세 번 하면 여기에 규칙으로 더한다.
- **[docs/없앤것.md](docs/없앤것.md)**: 없앤 기능과 이유. 뭔가 뺄 때 기획.md에서 지우고 여기에 한 줄 옮긴다.
- 최근 작업은 `devlog/` 마지막 파일의 "다음에 이어서".

## 사용자와 일하는 방식
- 대답은 **한글로, 짧게**.
- 큰 기능은 **`plan-feature` 스킬 순서**로 만든다: 인터뷰 → 그림 → 기획안 → 만들기 → 정리(2026-12-16). 뜻이 분명한 작은 수정은 바로 만든다.
- **의심할 만한 내용(해석이 갈리는 요청)이 있으면 무조건 `interview-me` 스킬로 물어본 뒤** 만들거나 다른 세션에 넘긴다. 추측한 해석을 넘기지 않는다(2026-12-11).
- **타이밍 요소는 넣지 않는다.** 장르상 화면을 계속 볼 수 없다. 놓치면 손해 보는 제한 시간이나 반응 속도 같은 것은 빼고, 켜 두면 알아서 돌아가는 방식으로 만든다.
- **슬라이더나 스크롤 입력 대신 버튼식**으로 만든다(예: 의뢰 물약은 탭하면 오른쪽 목록).
- 용병 대사는 넣지 않는다. 사연은 도감·기록에서만 보여 준다.
- 파일을 내려받을 때와 방화벽·보안 설정을 바꿀 때는 먼저 물어본다. Godot 프로세스를 한꺼번에 종료하지 않는다.

## 새 대화 시작 (메인 세션)
사용자 지시(2026-12-10): "내가 말걸면 ui랑 연출 섹션도 자동으로 만들어줘". 새 대화의 **첫 답에서**, 사용자 메시지를 처리하기 전에:
1. **작업하기 전에 파트별 세션(UI·연출)을 먼저 새로 만든다**(사용자 지시 2026-12-11: "작업하기 전에 파트별로 세션을 먼저 생성해"). 이전 대화의 세션을 이어 쓰지 않는다.
2. `start_session`(initiation "user_asked", context "fresh", 같은 폴더, 워크트리 없음)으로 만든다. 모델·추론은 사용자가 정한 대로(2026-12-11): 메인(기획) Opus high · UI Sonnet medium · 연출 Sonnet medium 브리프:
   - **UI 세션**: panel.gd의 탭·화면 담당(연출 섹션 제외). docs/UI규칙.md를 지키고 `ui-check` 스킬로 확인한 뒤 보고. 웹 빌드는 `web-deploy` 스킬. main.gd·art는 건드리지 않고 필요하면 메인에 요청.
   - **연출 세션**: panel.gd 끝 "연출" 섹션(fx_*: 동전, 효과음, 파티클)과 main.gd의 `_pop`/`_emote`/`_celebrate` 표현 담당(로직은 메인에 요청). 글자 대신 아이콘·이모티콘, 타이밍 요소 금지. panel.gd는 UI 세션과 같이 쓰므로 Edit(부분 치환)만 쓰고 파일 전체를 다시 쓰지 않는다. `test-copy`로 확인.
   - 이미지 세션은 만들지 않는다(아래 "그림").
3. 세 세션을 사이드바 이 프로젝트 섹션(없으면 "모험가 길드" 섹션을 만들어)에 넣는다.
4. 그다음 사용자 메시지를 처리한다.

## 파일과 담당
- `main.gd` (~6000줄): 게임 로직, 그리기, 세이브 전부. **메인 세션 담당.**
- `panel.gd` (~6000줄): 상세 창 UI(탭: 진열·제작·의뢰·관리·연구·영수증·남은 작업, 아직 안 열린 탭은 숨김). **UI 세션 담당.** 끝의 "연출" 섹션(fx_*)은 연출 세션 담당. `main.popups` 항목의 "fx" 키는 이미 처리한 팝업 표시(popups는 세이브 안 됨), 효과음 끄기는 `user://fx.cfg`.
- `art/`: 그림 전부. `art/building/` 타일·배경은 왼쪽 위 광원.
- `실행.bat`: PC 실행. `build/web` + `build/serve.js`: 웹 빌드(포트 8060, 미리보기 이름 "web", http://localhost:8060/?v=N).
- `tools/`(`.gdignore`로 Godot는 무시), `docs/`(`.gdignore`).
- 실제 세이브: `%APPDATA%\Godot\app_userdata\Desktop Convenience Store\save.json`. 초기화는 남은 작업 탭 맨 아래 [게임 초기화]를 3초 안에 두 번(`main.restart()`).

## 그림
- **그림은 나노바나나로**(2026-12-13 사용자: "이미지는 나노바나나로해 뭐든지"). **한도(429)에 걸리면 코덱스에 맡긴다**(2026-12-15 사용자). 화풍·얼굴 규칙은 타이니 프로젝트(`방치형RPG_테스트베드`)의 `game-art-*` 스킬과 `face-check.ps1`을 따른다.
- 예전 도구도 남아 있다: 코덱스 `tools\codex.ps1 -Dir <폴더>`, Gemini(Antigravity CLI `agy`) `tools\gemini.ps1 -Dir <폴더>`. 둘 다 스크래치 폴더의 `PROMPT.md` + `ref/`(화풍 기준 그림) → `out/`, 기존 그림과 나란히 둔 비교 그림을 꼭 요구한다.
- **도트 색은 부위마다 하이라이트 포함 3색까지**(2026-12-12 사용자): 한 부위는 밝음·기본·그림자 3색 이하 + 외곽선 1색, 디더링·중간색 금지. **픽셀 크기는 용병과 같게**(아이콘·초상은 용병 초상 26×26과 같은 픽셀 단위).
- 캐릭터·직원 그림은 64×64 8프레임 가로 띠(0~3 걷기, 4~7 작업). 넣은 뒤 `--headless --import`.

## GDScript 주의 (4.7)
- `class_name`을 쓰지 않는다. panel은 `S = main.get_script()`로 정적 함수를 쓴다.
- null을 반환할 수 있는 함수는 `-> Variant`로 선언한다.
- Variant 첨자 값은 타입 추론이 안 되므로 `var x: float = d["k"]`처럼 명시한다.
- `trait`은 예약어다(`quirk`을 쓴다). 변수 이름으로 `load`를 쓰지 않는다.
- 람다 매개변수 이름이 바깥 변수를 가리면 안 된다.
- 딕셔너리 한 줄 안에 `#` 주석을 넣으면 그 뒤가 다 주석이 된다(2026-12-13 panel.gd 파싱 오류).

## 작업 방법
- **스킬**(`.claude/skills/`): `plan-feature`(기획 순서), `test-copy`(사본 실행), `ui-check`(탭 스크린샷 검증), `web-deploy`(웹 빌드·서버·휴대폰 https 8443), `balance-test`(40일 봇. **사용자가 다시 말할 때만** 돌린다, 2026-12-12 "이제 테스트하지마").
- Godot는 `%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\`에 있다(GUI exe와 `_console.exe`). Python은 없고 Node v24는 있다.
- **코드 편집**: 여러 군데를 한 번에 고칠 때는 `node tools/rep.js <edits.txt>`. 형식은 `@@ 파일` 다음에 `<<<` 옛 글 `===` 새 글 `>>>` 블록을 이어 쓴다(이스케이프 없음). 옛 글은 정확히 한 번 나와야 하고, 하나라도 안 맞으면 아무 파일도 안 바뀐다.
- **확인**(실제 프로젝트 폴더에서 `--headless --path .`를 돌리면 사용자 세이브를 건드리므로 늘 사본에서):
  - 오류만: `& .\tools\run.ps1 -Harness tools\check.gd`(60프레임 + 상세 창 한 번, `CHECK_OK`).
  - **퀘스트 흐름**: `& .\tools\run.ps1 -Harness tools\quest.gd -TimeoutSec 240` → `QUEST_OK`. 새 게임 1~3일차의 잠금(손님·의뢰·연구 탭·2층)과 퀘스트 10개를 따라간다. 초반 흐름·탭 숨김·세이브 시작값을 건드렸으면 돌린다.
  - 직접 시나리오: 스크래치패드에 하네스 `.gd`를 써서 `tools\run.ps1 -Harness <파일>`(main.gd 끝에 붙음, `get_tree().quit()`로 끝냄). 스크린샷은 `-Window` + `get_viewport().get_texture().get_image().save_png(...)`.
  - 탭 스크린샷: `tools/shot.ps1 -Tabs "연구,의뢰" -Start 400`.
- 주의: ps1 파일 안에 한글을 쓰지 않는다(ANSI로 읽힌다). Bash heredoc 안의 JS에서 `\`+백틱, `\`+줄바꿈은 깨진다. 오류가 없으면 Select-String 때문에 종료 코드 1·3이 나오는데 실패가 아니다.
- **예전 세이브**: 기능을 바꾸면 불러오기(`load_game`)에서 예전 값을 맞춘다. 한 번만 할 변환은 세이브에 `*_v` 표시(`sets_v`·`gift_v`·`shelf_v`·`stat_v`·`day_gold_v`·`fee_v`)를 두고, 없앤 연구·업그레이드에 쓴 명예는 돌려준다.
- **git**: 프로젝트 폴더가 git 저장소다(`main`, 원격 https://github.com/bigtory-web/GuildTycoon, 공개). 사용자가 "깃에 올려"라고 하면 커밋 후 push. `.gitignore`가 `.godot/`, `build/web/`, `build/cert/`, exe를 뺀다.
- **개발일지 페이지**: claude.ai 아티팩트 "빅토리 스튜디오"(slug `f0828ff5-8575-42e3-b78c-18b3b3daa4d4`)의 개발일지 탭 [모험가 길드]. 글은 `POSTS`에 `proj:'guild'`로 넣고 번호는 길드 안에서 EP.01부터(지금 EP.04까지). 대표 그림 `img/guild_key.png`.
- 웹 빌드: 스크래치 폴더로 `--export-release "Web" "<scratch>/webout/index.html"`을 한 뒤 `build/web`에 복사한다. OneDrive가 index.pck를 잠가서 직접 내보내면 실패한다.
