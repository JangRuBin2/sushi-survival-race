status: in-qa
<!-- draft | ready | in-dev | in-qa | qa-passed | done -->

# m6-17 — 맵 바닥 텍스처

- 마일스톤: M6
- GDD 근거: `docs/GDD.md` §5 (맵 테마, 규칙 변화 없음)
- 공용 파일 수정 담당: 없음 (`RoundService`에서 한 줄 호출)

## 목표
스팀판에서 쓰던 그림을 Roblox 맵 11개 바닥에 깔아 재질을 살린다. 판정은 바뀌지 않는다.

## 범위
- 그림 24장 `assets/map-textures/` (512px), 표 `Shared.maps.MapTextures` (id 칸 + 맵별 파츠 규칙).
- id가 빈 칸이면 아무것도 붙이지 않는다 → **지금은 모두 비어 있어서 화면이 그대로다.**
- 쐐기(경사로)·원통(접시·기둥)은 제외.

## 수용 기준
- [x] AC1: 규칙의 그림마다 id 칸과 파일이 있다.
- [x] AC2: 규칙마다 실제 맵 파츠와 맞고, id가 있을 때만 윗면에 한 장 붙는다.
- [x] AC3: 라운드 맵을 지은 직후 적용된다.
### 사용자
- [ ] AC4: 그림을 Roblox에 올리고 id를 넣는다 (`assets/map-textures/README.md`).
- [ ] AC5: Studio에서 무늬 크기와 색이 어울리고, 경고 표시(운석·찻잔·물고기 그림자)가 잘 보인다.

## 결정 기록
- 2026-12-31 · 파츠별 그림·무늬 크기는 **기본값** · developer
