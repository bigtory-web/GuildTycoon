---
name: test-copy
description: Run the Godot game from a scratch copy with a test harness appended to main.gd (checks script errors, asserts, quick gameplay scenarios) without touching the user's real save. Use after editing main.gd/panel.gd, or whenever you need to run the game to check behavior.
---

# 테스트 사본 실행

실제 프로젝트 폴더에서 `--headless --path .`를 돌리지 않는다(사용자 세이브를 덮어쓴다). 항상 `tools/run.ps1`로 사본에서 돌린다.

## 1. 하네스 쓰기
스크래치패드에 `.gd` 파일 하나. main.gd 끝에 그대로 붙으므로 main.gd의 변수·함수를 직접 쓴다.

```gdscript
var _h := 0
func _physics_process(_d: float) -> void:
	_h += 1
	if _h == 2:
		wallet = 5000.0            # 상태 준비
		Engine.time_scale = 20.0   # 빨리 돌리기(필요할 때)
	if _h == 600:
		print("RESULT ", wallet, " ", day)   # 확인할 값을 print
		get_tree().quit()
```
- 이미 `_physics_process`가 main.gd에 있으면 이름이 겹치니 먼저 grep으로 확인한다.
- 반드시 `get_tree().quit()`로 끝낸다(안 끝나면 타임아웃까지 기다린다).
- 람다 매개변수가 바깥 변수를 가리지 않게, `load`·`trait` 이름 금지(`문서/공통_코드.md` GDScript 주의).

## 2. 실행 (프로젝트 폴더에서, PowerShell)
```powershell
& .\tools\run.ps1 -Harness "<scratch>\h.gd" -TimeoutSec 120
```
- 창이 필요하면(스크린샷) `-Window`. 스크린샷은 하네스에서 `get_viewport().get_texture().get_image().save_png("<scratch>/x.png")`.
- 출력: 마지막 40줄 + `SCRIPT|ERROR|at:` 줄. 전체는 `%TEMP%\cs_run\out.txt`, `err.txt`.
- `art/`가 바뀌면 사본에 새 그림이 import되도록 `Remove-Item -Recurse "$env:TEMP\cs_run\copy\.godot"` 후 다시 실행.

## 3. 판단
- errors 칸이 비어 있어야 통과. `TIMEOUT`이면 quit에 못 닿은 것.
- 오류만 볼 때는 하네스를 새로 쓰지 말고 `& .\tools\run.ps1 -Harness tools\check.gd` (60프레임 돌고 상세 창도 한 번 띄운 뒤 `CHECK_OK`).
- 40일 밸런스는 이 스킬이 아니라 `balance-test` 스킬.
