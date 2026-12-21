---
name: ui-parts
description: UI 세션: 화면에 아이콘 칸·카드·칩·버튼·토글·판·목록 줄 같은 것을 새로 넣거나 바꾸기 전에 읽는다. 게임 안에 이미 있는 같은 모양(함수)을 찾아 그대로 쓰게 하는 표.
---

# UI: 반복되는 화면 요소

같은 게임 안에서 비슷한 것은 **이미 있는 것을 그대로** 쓴다(2026-12-21 사용자: "최대한 통일성 때문에 비슷한 것들은 이전 것 참고해서 동일하게"). 새로 만들기 전에 이 표에서 찾는다.

## 쓰는 법
- 만들 것과 비슷한 줄이 있으면 그 줄의 것을 그대로 쓴다. 색·크기·모양을 새로 정하지 않는다.
- 표에 없어서 새로 만들었으면 표에 한 줄 더한다(사용자 확인을 받은 것만).
- 자리(어디에 두나)는 이 표가 아니라 `docs/UI규칙.md`.

## 반복되는 것
| 만들 것 | 이미 있는 것 (함수·파일) | 쓰는 곳 예 |
|---|---|---|
| 아이콘 칸(컨트롤) | `_frame_cell(parent, tex, _item_edge(k), tip, px)` · 밑에 숫자 `_cell_under(parent, tex, edge, tip)` | 의뢰 보상·재료 칸 |
| 아이콘 칸(직접 그릴 때) | `b.draw_style_box(_edge_box(edge), rect)` + 그림 `_item_size(tex, room)`. 카드·줄 `_draw` 안에서는 늘 이쪽 | 카드 `_card_icon`, 세트 줄 |
| 등급(테두리) 색 | `S.RARITY_COLORS[등급]` · 가구·상품 `_item_edge(key)` · 요리 카드 황갈색 `Color(0.75,0.55,0.3)` | 의뢰 줄, 메뉴 카드 |
| 목록 카드(그림·이름·값) | `_card_button(parent, draw_fn, on_pick)` 안에서 `_card_icon` → `_draw_price` → `_draw_name` → `_draw_segs` | 상점·여관·훈련장·메뉴 카드 |
| 카드 값(골드·상자) | `_draw_price(b, ["gold", "%d", GOLD_COL], right)` (넓이를 돌려줌, 이름은 그 앞에서 끊김) | 상점 카드 |
| 카드 둘째 줄(하트·검·×n) | `_draw_segs(b, Vector2(40, 33), [[아이콘, 글자, 색]...], b.size.x - 4)` | 기구·길드원 카드 |
| 카드 오른쪽 위 칸 모양 | `_draw_shape_mark(b, shape)` | 가구·기구 카드 |
| 칩 줄(분류) | `_sub_button(text)` 토글을 `inv["bar"]`에, `set_pressed_no_signal` | 상점·훈련장·메뉴판 |
| 1열 상세·2열 목록 틀 | `_std_tab(parent, left)` → info·bar·grid·trash | 상점·훈련장·여관 |
| 상세 머리(그림·이름·태그) | `_pane_head(p, tex, title, tag, hidden, edge)` | 길드원·상점 |
| 판 머리줄 `< 이름 >` | `_left_switch(pic, key)` (안에서 `_switch_head`) | 매대·메뉴판·훈련장 |
| 5×5 판 | `_draw_frame(c, "room", S.INN_GRID)` + `_inn_slot`·`_inn_cell_at` + 놓인 것 `_draw_piece_box(c, rect, edge, picked)` | 여관, 훈련장 |
| 빈 칸 | 판 `_draw_cell_line(c, rect)` · 컨트롤 `_slot_box()` | 판 빈 칸 |
| 우선순위 1~5 | `_auto_foot(inv, "글자", on_auto, on_prio)` + `_prio_paint(p, n)` · 카드 안 숫자 `_draw_prio(b, n, on, spin)` | 제작, 훈련장 길드원 |
| 켜기·끄기 토글 | `_foot_button(foot, "", true)` + `_button_face(b, "auto", "판매", true)` | 제작 [자동 제작], 세트 [판매] |
| 아래 버튼(사기 등) | `_foot_button(foot, text)` (너비·높이 같음) | 상점 [사기] |
| 목록 줄(층·들여쓰기) | `_list_row(level, kind, picked, on_pick, off)` | 의뢰·연구 목록 |
| 숫자 줄(하트·검) | `_chip(parent, "hp"/"atk", tip)` | 길드원·상점 상세 |
| 못 쓰는 것 흐리게 | `modulate.a = 0.5` | 메뉴 카드, 상한 닿은 길드원 |
| 뒤로 버튼(금색) | 메뉴판 `menu_back`: `_flat(금색 12%, Color(0.85,0.66,0.34), 3, 1)` 세 상태 | 메뉴판 편집 |
| 세로 구분선 | `VSeparator.new()` | 칩 줄 |
| 가운데 제목 머리 | `_header(text)` | 상세 창 제목 |
| 다른 탭 바로가기 | **넣지 않는다**(12-21 사용자) | — |

## 고칠 거리 (아직 안 고침)
- 판 위 놓인 것 상자: `_draw_piece_box`(기준)와 `_draw_shape_box`(매대) 두 가지.
- 흐림: 세트 빈 줄만 0.6(나머지 0.5).
- 뒤로 버튼 금색 스타일이 `_menu_tab` 안에 그대로 있음. 다른 곳에 쓰면 함수로 뺀다.
