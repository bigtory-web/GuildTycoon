---
name: fx-parts
description: 연출 세션: 팝·말풍선·축하·동전·효과음 같은 연출을 새로 넣거나 바꾸기 전에 읽는다. 이미 있는 같은 연출(함수)을 찾아 그대로 쓰게 하는 표.
---

# 연출: 반복되는 연출

같은 게임 안에서 비슷한 것은 **이미 있는 것을 그대로** 쓴다(2026-12-21 사용자: "최대한 통일성 때문에 비슷한 것들은 이전 것 참고해서 동일하게"). 새로 만들기 전에 이 표에서 찾는다.

## 쓰는 법
- 만들 것과 비슷한 줄이 있으면 그 줄의 것을 그대로 쓴다. 색·크기·모양을 새로 정하지 않는다.
- 표에 없어서 새로 만들었으면 표에 한 줄 더한다(사용자 확인을 받은 것만).
- 자리(어디에 두나)는 이 표가 아니라 `문서/UI_화면규칙.md`.

## 반복되는 것
| 만들 것 | 이미 있는 것 (함수·파일) | 쓰는 곳 예 |
|---|---|---|
| 숫자·기호 팝(떠오름) | `main._pop(icon, text, pos, t)` · icon은 props 키(`item_`/`mat_`/`mon_`/`ui_`) · 글자는 숫자·`+ - × ! ✗`만 | 골드 `_pop("ui_gold","+%dG"%g,pos,2.5)`, 소비 `"-%dG"`, 입고 `_pop("item_"+k,"+%d")`, 재료 `"×n"`, 실패 `"✗"`, 레벨 `_pop("ui_up","Lv%d")` |
| 집은 물건 "띵" 팝 | `main.popups.append({text:"", icon, pos, t:0.9, "ding":true})` (커지는 연출+띵 소리가 따라옴) | 손님이 상품·장비 집을 때(main.gd 5647) |
| 손님 말풍선 | `main._emote(c, key, t)` · key: happy love sad money question drunk music sparkle · 기본 1.6초, 짧은 반응 1.0 | 구매 `"happy"/"love"/"money"`, 못 찾음 `"question"`, 호프 만석 `"sad",2.0` |
| 축하·알림(큰 소식) | `main._celebrate(text, "", icon, hero)` = 오른쪽 작은 토스트(최대 3개, 전체 화면 안 덮음) | 등급 `"ui_star"`, 길드 랭크 `"ui_rank_"+이름`, 멤버 `"ui_member"`, 몬스터 `"mon_"+키` |
| 동전 날아 골드 수에 들어감+숫자 | `panel._fx_gain(g, src)`: 지갑·매출 증가를 `_fx_tick`이 보고 자동 호출(직접 부르지 않음). 100G↑는 big | 판매·수입 전부 |
| 효과음 | `panel._fx_play(key, pitch)` · key: coin tick big fanfare ding place sparkle knell thud · 음높이 `randf_range(0.97,1.05)` 흔들기 · 새 소리는 `fx_sounds`에 `_fx_bells` 한 줄 | 큰 이득 `"big"`, 랭크·등급 `"fanfare"`, 멤버 손실 `"knell"`, 실패 `"thud"` |
| 놓음/설치 반짝임+톡 | `panel._fx_place(rect, big)`: 새 진열·가구·게시판 의뢰는 `_fx_milestones`가 변화를 감지해 자동 | 진열 칸 추가, 업그레이드, 멤버가 데스크에 |
| 반짝임 파티클 | `panel._fx_sparkle(at, n, col)` · 금빛 `FX_GOLD[1]`, 보라 `(0.75,0.65,1.0)`, 따뜻한 흰색 `(1,0.95,0.7)` | 큰 수입 14개, 새 멤버 22개 |
| 불꽃놀이·엠블럼 | `_fx_fireworks(n, gap)` · `_fx_crest()` · 시트는 `FX_SHEETS`(firework-burst, soul-rise, power-star), 쓰기는 `fx_anims.append({key,p,t,col})` | 랭크업 4발, 엔딩 14발, 멤버 사망 `soul-rise` |
| 방이 통통 튐 | `main._bump(key)` (0.5초) | 여관 가구 놓기 |
| 버튼 눌림 튐(소리 없음) | `panel._fx_press_hook`이 패널 안 모든 `BaseButton`의 `button_down`에 자동 연결 → `_fx_press`(scale 0.94→1.0, 0.12초, 가운데 기준). 직접 부르지 않음 | 상세 창의 버튼·칩·토글·카드 |
| 새 연출을 붙이는 법 | 로직 쪽은 `_pop/_emote/_celebrate`만 부르고, 소리·반짝임은 `_fx_milestones`에서 snapshot 변화로 잡는다(main에서 직접 안 부름) | |

## 고칠 거리 (손대지 않음)
- 직접 그리는 판(진열판·여관판·메뉴판 등)을 누를 때는 튐이 없다. 소리는 넣지 않기로(12-21 사용자).
- 같은 일 두 방식: 보상 알림이 `_pop`(제자리 팝)과 `_celebrate`(토스트)로 갈림. 기준: 숫자·작은 변화는 `_pop`, 이름이 있는 큰 소식(등급·랭크·멤버·몬스터 도감)은 `_celebrate`.
- 소리 켜기는 `user://fx.cfg`, 기본 꺼짐.
