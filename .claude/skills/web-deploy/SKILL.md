---
name: web-deploy
description: Export the Godot web build, copy it into build/web, make sure the local server (http 8060, https 8443) is running, and give the user the PC and phone URLs. Use when the user asks to build, deploy, "웹으로", or check the game on their phone.
---

# 웹 빌드 배포

## 1. 내보내기 (오류 먼저)
1. `test-copy` 스킬로 오류 0 확인.
2. OneDrive가 `build/web/index.pck`를 잠그므로 **스크래치로 내보낸 뒤 복사**한다. 실제 프로젝트에서 `--export-release`를 돌리면 import만 하고 세이브는 안 건드린다.
```powershell
$godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
$out = "$env:TEMP\cs_webout"; New-Item -ItemType Directory -Force $out | Out-Null
& $godot --headless --path . --export-release "Web" "$out/index.html" 2>&1 | Select-String "ERROR|SCRIPT"
Copy-Item "$out\*" "build\web\" -Force
```
- 프리셋은 `export_presets.cfg`의 "Web", 스레드 끔(`variant/thread_support=false`). 켜지 않는다(휴대폰에서 교차 출처 헤더 필요).

## 2. 서버
- 미리보기 이름 `web` (`.claude/launch.json` → `node build/serve.js`). `preview_start name=web`으로 켠다(이미 켜져 있으면 재사용).
- 서버가 꺼져 있으면 휴대폰은 "접근 불가"가 된다. 먼저 `Get-NetTCPConnection -LocalPort 8060 -State Listen`로 확인.
- serve.js는 http 8060과, `build/cert/*.pem`이 있으면 https 8443도 연다.

## 3. 주소 안내 (v=N은 캐시 무효용, 배포마다 1 올린다)
- PC: `http://localhost:8060/?v=N`
- 휴대폰: `https://<PC IP>:8443/?v=N` (IP는 `Get-NetIPAddress -AddressFamily IPv4`의 이더넷 주소, 지금 222.112.247.249).
  - 반드시 **https**. http로 IP 접속하면 Godot가 "Secure Context" / "addModule" 오류로 멈춘다(AudioWorklet).
  - 처음 한 번 인증서 경고 → 고급 → 계속.
- IP가 바뀌면 인증서를 다시 만든다(Git Bash):
  `MSYS_NO_PATHCONV=1 openssl req -x509 -newkey rsa:2048 -nodes -keyout build/cert/key.pem -out build/cert/cert.pem -days 3650 -subj "/CN=guild" -addext "subjectAltName=IP:<새 IP>,DNS:localhost"`
- 방화벽 규칙은 Node.js 허용(Public)이 있다. 새 규칙이 필요하면 **먼저 물어보고**, 관리자 권한이 없으니 사용자에게 명령을 준다.

## 4. 확인
- `curl -sk -o /dev/null -w "%{http_code}" https://localhost:8443/index.html` → 200.
- 브라우저 창에서 `http://localhost:8060/?v=N`을 열어 게임이 뜨는지 본다.
