--!strict
-- "파도타기"(surf-race, m6-18) 치수. origin 로컬, 앞 = -Z, 길 높이 y = 0. 1칸 = 1 stud.
-- 출발 해변 → 너울 5개 → 파도 구간 → 모래섬 1 → 범고래 만 → 모래섬 2 → 청새치 해협 → 모래섬 3 → 고래 소용돌이 → 결승 해변

local Config = require(script.Parent.Parent.Config)

export type Zone = { name: string, front: number, back: number, width: number }

local Layout = {}

Layout.ID = "surf-race"
Layout.THICKNESS = 2
Layout.SEA_Y = -2.5 -- 바다 표면 (보이기만)
Layout.FALL_Y = -7 -- 루트가 이보다 낮으면 바다에 빠진 것
Layout.ROOT = 2.25 -- 발 → HumanoidRootPart

Layout.START = { name = "StartBeach", front = 6, back = -26, width = 30 } :: Zone

-- 너울: 물판 5개가 차례로 오르내려요
Layout.SWELL_COUNT = 5
Layout.SWELL_FRONT = -26
Layout.SWELL_PITCH = 13
Layout.SWELL_DEPTH = 12.4
Layout.SWELL_WIDTH = 26
Layout.SWELL_AMPLITUDE = 1.1
Layout.SWELL_PERIOD = 3
Layout.SWELL_LAG = 0.18 -- 다음 판이 이만큼(주기 비율) 늦게

-- 물길: 앞으로 밀어 주는 바닥 (컨베이어)
Layout.SURF = { name = "SurfLane", front = -91, back = -145, width = 26 } :: Zone
Layout.SURF_FLOW = 6
Layout.ISLAND1 = { name = "SandIsland1", front = -145, back = -165, width = 28 } :: Zone
Layout.BAY = { name = "OrcaBay", front = -165, back = -265, width = 36 } :: Zone
Layout.BAY_FLOW = 3
Layout.ISLAND2 = { name = "SandIsland2", front = -265, back = -285, width = 28 } :: Zone
Layout.STRAIT = { name = "MarlinStrait", front = -285, back = -375, width = 24 } :: Zone
Layout.STRAIT_FLOW = 3
Layout.ISLAND3 = { name = "SandIsland3", front = -375, back = -395, width = 28 } :: Zone

-- 고래 소용돌이: 16조각 고리 (가운데 구멍 = 고래 입)
Layout.POOL_Z = -435
Layout.POOL_RADIUS = 40
Layout.POOL_HOLE = 9
Layout.POOL_SEGMENTS = 16
Layout.POOL_INWARD = 5
Layout.POOL_SWIRL = 7
Layout.WHALE_HEAD = { x = 0, z = -452, width = 20, height = 14, depth = 10 }

Layout.FINISH = { name = "FinishBeach", front = -475, back = -512, width = 30 } :: Zone
Layout.FINISH_LINE_Z = -496

Layout.SAND = { Layout.START, Layout.ISLAND1, Layout.ISLAND2, Layout.ISLAND3, Layout.FINISH }
Layout.WATER = {
	{ zone = Layout.SURF, flow = Layout.SURF_FLOW },
	{ zone = Layout.BAY, flow = Layout.BAY_FLOW },
	{ zone = Layout.STRAIT, flow = Layout.STRAIT_FLOW },
}

function Layout.swellZ(index: number): number
	return Layout.SWELL_FRONT - (index - 0.5) * Layout.SWELL_PITCH
end

-- 소용돌이 조각 하나: 가운데 각도(라디안)와 접선 폭. 안쪽 변이 구멍 가장자리에 닿아요
function Layout.poolSegments(): { { angle: number, radius: number, depth: number, width: number } }
	local list = {}
	local step = 2 * math.pi / Layout.POOL_SEGMENTS
	local depth = Layout.POOL_RADIUS - Layout.POOL_HOLE
	for i = 1, Layout.POOL_SEGMENTS do
		table.insert(list, {
			angle = (i - 1) * step,
			radius = Layout.POOL_HOLE + depth / 2,
			depth = depth,
			width = 2 * Layout.POOL_RADIUS * math.tan(step / 2),
		})
	end
	return list
end

function Layout.spawnPositions(): { { x: number, z: number } }
	local list = {}
	for row = 0, 3 do
		for col = 0, 5 do
			table.insert(list, { x = (col - 2.5) * 4, z = -(row * 4) })
		end
	end
	assert(#list == Config.Maps.StandardCapacity, "24 spawns")
	return list
end

return Layout
