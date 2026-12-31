--!strict
-- 화면 크기 대응 (m4-09). Roblox API 없는 순수 계산이에요.
--   scaleFor(w, h)       ScreenGui UIScale 배율: 짧은 변 / Config.Ui.BaseShortSide, MinScale~MaxScale
--   isCompact(w, h)      짧은 변 ≤ Config.Ui.CompactShortSide (휴대폰 가로) → 화면들이 compact 배치를 써요
--   metrics(w, h)        위 둘을 한 번에 (UiScaleController가 화면들에 나눠 줘요)
--   px / touchSize / textSize   "배율 적용 뒤 실제 픽셀이 최소 몇"을 UIScale 안 좌표(가상 픽셀)로 바꿔요
--   gridRows             버튼 n개를 폭에 맞춰 몇 줄로 놓을지 (방 만들기 인원 버튼)
--   touchButtons(w, h)   점프·다이브·잡기·공격(m6-08) 버튼 자리 (화면 픽셀, UIScale 없음)
--   spectateArrows(w, h, buttons?) compact 관전 ◀ ▶ 자리 (화면 픽셀, 터치 버튼 위쪽).
--                        buttons = 편집한 배치(m5-41, 전체 화면 픽셀). 없으면 기본 배치 (지금과 같음)
-- UIScale이 붙은 ScreenGui 안에서 Offset 값 v는 실제로 v × scale 픽셀로 그려져요.

local Config = require(script.Parent.Config)

local UiLayout = {}

UiLayout.MIN_TEXT_PX = 14 -- compact에서 글씨 최소 크기 (실제 픽셀)
UiLayout.MIN_SCROLLBAR_PX = 8 -- 스크롤바 최소 두께 (실제 픽셀)
UiLayout.TOUCH_BUTTON_RATIO = 0.85 -- 다이브·잡기 버튼 크기 = 점프 버튼 × 이 값
UiLayout.TOUCH_GAP_RATIO = 0.15 -- 버튼 사이 간격 = 점프 버튼 × 이 값 (최소 MIN_TOUCH_GAP)
UiLayout.MIN_TOUCH_GAP = 8
UiLayout.ARROW_SIZE = 52 -- compact 관전 ◀ ▶ 크기 (실제 픽셀)
UiLayout.ARROW_MARGIN = 12
UiLayout.TOUCH_TOP_FORBIDDEN = 0.2 -- 화면 높이의 위쪽 이만큼은 터치 버튼·화살표가 못 가요 (m5-41, 위쪽 바·채팅·HUD)

-- Roblox 기본 점프 버튼 (PlayerModule TouchJump): 짧은 변 ≤ 500이면 작은 버튼
UiLayout.JUMP_SMALL = { size = 70, right = 95, bottom = 90 }
UiLayout.JUMP_LARGE = { size = 120, right = 170, bottom = 210 } -- 1.5 × 120 - 10 (m4-09 QA B3)
UiLayout.JUMP_SMALL_SHORT_SIDE = 500

export type Metrics = {
	width: number,
	height: number,
	scale: number,
	compact: boolean,
}

export type Rect = { x: number, y: number, size: number }

export type TouchButtons = { jump: Rect, dive: Rect, grab: Rect, attack: Rect }

export type Arrows = { left: Rect, right: Rect }

local function shortSide(width: number, height: number): number
	return math.min(width, height)
end

function UiLayout.scaleFor(width: number, height: number): number
	local ui = Config.Ui
	if width <= 0 or height <= 0 then
		return 1
	end
	return math.clamp(shortSide(width, height) / ui.BaseShortSide, ui.MinScale, ui.MaxScale)
end

function UiLayout.isCompact(width: number, height: number): boolean
	return shortSide(width, height) <= Config.Ui.CompactShortSide
end

function UiLayout.metrics(width: number, height: number): Metrics
	return {
		width = width,
		height = height,
		scale = UiLayout.scaleFor(width, height),
		compact = width > 0 and height > 0 and UiLayout.isCompact(width, height),
	}
end

-- 실제 픽셀 real을 UIScale 안 좌표로 (올림)
function UiLayout.px(real: number, scale: number): number
	return math.ceil(real / math.max(scale, 1e-3) - 1e-9)
end

-- 버튼 높이·크기: 기본값 base, 배율 적용 뒤 Config.Ui.MinTouchSize 이상
function UiLayout.touchSize(base: number, m: Metrics): number
	return math.max(base, UiLayout.px(Config.Ui.MinTouchSize, m.scale))
end

-- 글씨 크기: compact에서만 배율 적용 뒤 MIN_TEXT_PX 이상 (PC 큰 화면은 그대로)
function UiLayout.textSize(base: number, m: Metrics): number
	if not m.compact then
		return base
	end
	return math.max(base, UiLayout.px(UiLayout.MIN_TEXT_PX, m.scale))
end

-- 한 줄 높이: 글씨 크기에 맞춰 늘어나요 (기본 높이 base)
function UiLayout.lineHeight(base: number, m: Metrics, textBase: number): number
	return math.max(base, UiLayout.textSize(textBase, m) + 6)
end

function UiLayout.scrollBarThickness(m: Metrics): number
	return math.max(UiLayout.MIN_SCROLLBAR_PX, UiLayout.px(UiLayout.MIN_SCROLLBAR_PX, m.scale))
end

-- 폭 available에 최소 폭 minCell 버튼 count개를 gap 간격으로: (한 줄 개수, 줄 수)
function UiLayout.gridRows(count: number, available: number, minCell: number, gap: number): (number, number)
	if count <= 0 then
		return 0, 0
	end
	local perRow = math.floor((available + gap) / (minCell + gap))
	perRow = math.clamp(perRow, 1, count)
	return perRow, math.ceil(count / perRow)
end

-- 기본 점프 버튼 자리 (화면 픽셀, 왼쪽 위 기준)
function UiLayout.defaultJump(width: number, height: number): Rect
	local spec = if shortSide(width, height) <= UiLayout.JUMP_SMALL_SHORT_SIDE
		then UiLayout.JUMP_SMALL
		else UiLayout.JUMP_LARGE
	return { x = width - spec.right, y = height - spec.bottom, size = spec.size }
end

-- 점프 버튼(실제 위치를 알면 jump, 모르면 기본 위치) 기준 다이브(왼쪽)·잡기(위쪽)·공격(왼쪽 위 대각선, m6-08).
-- 셋 다 점프의 85% 크기, 점프와 가운데 줄을 맞추고 간격은 점프 × 0.15(최소 8px). 공격은 다이브 위·잡기 왼쪽.
function UiLayout.touchButtons(width: number, height: number, jump: Rect?): TouchButtons
	local j = jump or UiLayout.defaultJump(width, height)
	local size = math.floor(j.size * UiLayout.TOUCH_BUTTON_RATIO + 0.5)
	local gap = math.max(UiLayout.MIN_TOUCH_GAP, math.ceil(j.size * UiLayout.TOUCH_GAP_RATIO))
	local inset = (j.size - size) / 2
	local dive = { x = math.max(0, j.x - gap - size), y = j.y + inset, size = size }
	local grab = { x = j.x + inset, y = math.max(0, j.y - gap - size), size = size }
	local attack = { x = dive.x, y = grab.y, size = size }
	return { jump = j, dive = dive, grab = grab, attack = attack }
end

-- 스킬 버튼 (m6-20, 스킬 모드 라운드에만 보여요): 다이브 왼쪽 → 공격 왼쪽 → 공격 위 → 잡기 위 순으로,
-- 다른 버튼과 안 겹치고 이동 조이스틱 자리(왼쪽 40%)·위쪽 금지 띠를 피하는 첫 자리. 버튼 위치 편집에는 없고 편집한 배치를 따라가요.
function UiLayout.skillButton(width: number, height: number, buttons: TouchButtons): Rect
	local list = { buttons.jump, buttons.dive, buttons.grab, buttons.attack }
	local gap = UiLayout.MIN_TOUCH_GAP
	local function spots(size: number): { Rect }
		local dive, attack, grab, jump = buttons.dive, buttons.attack, buttons.grab, buttons.jump
		return {
			{ x = dive.x - gap - size, y = dive.y + (dive.size - size) / 2, size = size },
			{ x = attack.x - gap - size, y = attack.y + (attack.size - size) / 2, size = size },
			{ x = attack.x + (attack.size - size) / 2, y = attack.y - gap - size, size = size },
			{ x = grab.x + (grab.size - size) / 2, y = grab.y - gap - size, size = size },
			{ x = jump.x - gap - size, y = jump.y + (jump.size - size) / 2, size = size },
		}
	end
	local top = height * UiLayout.TOUCH_TOP_FORBIDDEN
	for _, scale in { 1, 0.75 } do
		local size = math.max(Config.Ui.MinTouchSize, math.floor(buttons.attack.size * scale + 0.5))
		for _, spot in spots(size) do
			local ok = spot.x >= width * 0.4 and spot.y >= top and UiLayout.inside(spot, width, height)
			for _, other in list do
				ok = ok and UiLayout.gapBetween(spot, other) >= gap
			end
			if ok then
				return spot
			end
		end
	end
	return spots(Config.Ui.MinTouchSize)[1]
end

-- compact 관전 ◀ ▶: 아래쪽 양 끝, 오른쪽 터치 버튼 묶음(가장 위 버튼) 바로 위 높이 (화면 픽셀)
-- buttons(m5-41 편집한 배치)가 높아 위에 자리가 없으면 위쪽 금지 띠 바로 아래로, 거기서 버튼과 겹치면
-- 오른쪽 화살표를 버튼 묶음 왼쪽으로 옮겨요.
function UiLayout.spectateArrows(width: number, height: number, buttons: TouchButtons?): Arrows
	local size = UiLayout.ARROW_SIZE
	local margin = UiLayout.ARROW_MARGIN
	if buttons == nil then
		local default = UiLayout.touchButtons(width, height)
		local y = math.max(margin, default.grab.y - margin - size)
		return {
			left = { x = margin, y = y, size = size },
			right = { x = width - margin - size, y = y, size = size },
		}
	end
	local list = { buttons.jump, buttons.dive, buttons.grab, buttons.attack }
	local top, groupLeft = math.huge, math.huge
	for _, r in list do
		top = math.min(top, r.y)
		groupLeft = math.min(groupLeft, r.x)
	end
	local band = math.max(margin, math.ceil(height * UiLayout.TOUCH_TOP_FORBIDDEN))
	local y = top - margin - size
	local right = { x = width - margin - size, y = y, size = size }
	if y < band then
		right.y = band
		local hits = false
		for _, r in list do
			if UiLayout.gapBetween(right, r) < UiLayout.MIN_TOUCH_GAP then
				hits = true
			end
		end
		if hits then
			right.x = math.max(margin, groupLeft - margin - size)
		end
	end
	return {
		left = { x = margin, y = right.y, size = size },
		right = right,
	}
end

-- 두 정사각형 사이 거리 (겹치면 음수)
function UiLayout.gapBetween(a: Rect, b: Rect): number
	local dx = math.max(b.x - (a.x + a.size), a.x - (b.x + b.size))
	local dy = math.max(b.y - (a.y + a.size), a.y - (b.y + b.size))
	return math.max(dx, dy)
end

function UiLayout.inside(r: Rect, width: number, height: number): boolean
	return r.x >= 0 and r.y >= 0 and r.x + r.size <= width and r.y + r.size <= height
end

-- 3D 미리보기 인형 카메라 거리 (m5-32): 기본 10 studs. 도는 인형의 가로 반지름이 2.4보다 크면(고등어처럼 밥 양옆으로
-- 길게 나온 스킨) 그만큼 뒤로 물러나 돌 때 머리·꼬리가 화면 밖으로 안 나가요. 다른 스킨(반지름 ≤ 2.4)은 그대로 10
function UiLayout.previewDistance(radius: number): number
	return math.max(10, 10 + (radius - 2.4) * 4)
end

return UiLayout
