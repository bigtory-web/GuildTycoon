---
name: balance-test
description: Run the 40-day bot playthroughs (3 copies in parallel, ~5 min) and summarize them: guild rank-up days, each region's open and grade-up days, members, clear or not. Use after a balance change (unlock conditions, rewards, job odds, harness bot behavior) or when the user asks how long the game takes.
---

# 40일 밸런스 테스트

1. 프로젝트 폴더에서 백그라운드로 실행(약 4~5분, 끝나면 알림이 온다. 기다리며 폴링하지 않는다):
   ```powershell
   & .\tools\runtest.ps1 -Runs 3 *> "$env:TEMP\cs_runtest\summary.txt"
   ```
   - 종료 코드 1은 Select-String 때문이라 실패가 아니다.
   - 실행할 때 프로젝트를 복사해 가므로, 돌아가는 중에 main.gd를 고쳐도 이번 판에는 안 들어간다.
2. 요약:
   ```powershell
   node tools/sum.js
   ```
   - `guild E@1 D@12 …` = 길드 등급이 오른 날, `mea/for/min/sno/dra` = 지역(초원·숲·광산·설산·용)이 열린 날(첫 항목)과 등급이 오른 날, `mercs` = 40일째 길드원 등급, `END … cleared=` = 클리어 여부.
   - 3번 판은 150초마다만 들르는 느긋한 봇이다.
3. 더 자세히 볼 때:
   - 하루 한 줄 원본: `%TEMP%\cs_runtest\out<i>.txt` (`D01 … | 지역 | mercs … | buy …`, `JOBS`, `AUDIT`, `RELIC` 줄).
   - 끝난 판의 세이브: `%APPDATA%\Godot\app_userdata\CS Test <i>\save.json` (길드원 state·post, fallen, jobs, region_progress). node로 JSON을 읽어 본다.
4. 봇 동작은 `tools/harness.gd`(의뢰 게시, 지역 해금, 업그레이드 순서 `H_BUY`, 지부 파견). 봇이 사람보다 이상하게 굴어서 생긴 결과인지 먼저 의심한다.
5. 사용자에게는 판별로 표 하나(지역 열린 날, 길드 등급, 클리어)와 원인 짐작을 짧게 보고한다.
