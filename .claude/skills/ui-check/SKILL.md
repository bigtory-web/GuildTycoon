---
name: ui-check
description: Screenshot the detail panel tabs of the Godot game and check them against the 진열 tab layout and the CLAUDE.md "UI 규칙" before reporting UI work as done. Use after any panel.gd or on-screen UI change, or when the user reports something looks wrong.
---

# UI 스크린샷 검증

UI를 고쳤다고 보고하기 전에 **반드시 직접 찍어서 본다.** 다른 세션이 "했다"고 해도 찍어서 확인한다.

## 1. 찍기 (프로젝트 폴더에서, PowerShell)
```powershell
& .\tools\shot.ps1 -Tabs "진열,지도,연구" -Start 100
```
- 탭은 **탭 제목**으로 고른다(순서가 바뀌어도 됨). `제목:블록번호:팔레트키:스크롤` 형식으로 선택 상태까지 줄 수 있다. 예: `"진열:0"`, `"연구:-1::300"`.
- `-Hour 22`면 밤 장면. 상태 준비는 `tools/shot.gd`의 `_s_f == 2` 블록(돈·업그레이드·레시피·진열). 새 기능을 보려면 여기에 상태를 더한다.
- 결과: `%TEMP%\cs_shot\shot_0.png`, `shot_1.png` … (탭 순서대로). Read로 연다.
- 오류 줄이 출력되면 그것부터 고친다.
- 게임 화면(건물·캐릭터)은 `test-copy` 스킬로 `-Window` + 하네스에서 save_png, 필요하면 Image.get_region으로 잘라 확대해 본다.

## 2. 볼 것
규칙은 **CLAUDE.md "UI 규칙" 한 곳에만** 있다(여기에 따로 베끼지 않는다: 베낀 요약은 낡는다). 그 목록을 위에서부터 한 줄씩 스크린샷과 대조하고, 어긴 항목은 보고 전에 고친다.
- 바꾼 화면만 보지 말고 **같은 공용 함수를 쓰는 다른 탭도 같이 찍어** 모양이 같은지 본다(진열 탭이 기준).
- 그 밖에: 글자 잘림·겹침, 칸 밖으로 넘침, 잠긴 것·없는 것은 숨김.
- 호버팁은 `CS_HOVER`, 여러 번 누르기는 `CS_CLICK='x,y;x,y'`(tools/shot.gd)로 찍는다.
- panel.gd를 고치면 훅(`tools/ui-rules-hook.js`)이 이 규칙 목록을 세션에 띄워 준다.

## 3. 보고
- 어긋난 게 있으면 보고 대신 고친다(panel.gd는 UI 세션 담당이면 그쪽에 정확한 위치와 기대 모양을 보낸다).
- 사용자에게는 확인한 스크린샷을 SendUserFile로 보여 줄 수 있다.
