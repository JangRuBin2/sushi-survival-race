--!strict
-- "샤리싸움"(shari-fight, m6-19) 치수. origin = 거대 주먹밥 윗면 가운데, y = 0이 바닥.
-- 무대는 모서리가 둥근 세모 = 상자 3개 + 모서리 원기둥 3개 (합치면 정확히 둥근 세모예요).

local Config = require(script.Parent.Parent.Config)

export type Cover = { name: string, x: number, z: number, yaw: number, width: number, height: number, depth: number }

local Layout = {}

Layout.ID = "shari-fight"
Layout.CORNER_R = 40 -- 가운데 → 모서리 원 중심
Layout.CORNER_RADIUS = 14
Layout.THICKNESS = 26
Layout.INNER = Layout.CORNER_R / 2 -- 가운데 → 모서리 원 중심들을 이은 변
Layout.EDGE = Layout.CORNER_R * math.sqrt(3) -- 그 변의 길이
Layout.LAKE_Y = -30
Layout.FALL_Y = -10 -- 루트가 이보다 낮으면 탈락
Layout.ROOT = 2.25

-- 모서리 방향 각도 (라디안): 앞(-Z) 하나, 뒤 양옆 둘
function Layout.cornerAngle(index: number): number
	return (index - 1) * 2 * math.pi / 3
end

function Layout.polar(radius: number, angle: number): (number, number)
	return -math.sin(angle) * radius, -math.cos(angle) * radius
end

-- 변(모서리 사이) 방향 각도
function Layout.edgeAngle(index: number): number
	return Layout.cornerAngle(index) + math.pi / 3
end

-- 무대 위인가 (가장자리에서 margin만큼 안쪽)
function Layout.onStage(x: number, z: number, margin: number): boolean
	-- 둥근 세모 = 안쪽 세모에서 CORNER_RADIUS 안
	local worst = -math.huge
	for i = 1, 3 do
		local nx, nz = Layout.polar(1, Layout.edgeAngle(i))
		worst = math.max(worst, x * nx + z * nz - Layout.INNER)
	end
	if worst <= 0 then
		return Layout.CORNER_RADIUS >= margin
	end
	local best = math.huge
	for i = 1, 3 do
		local ax, az = Layout.polar(Layout.CORNER_R, Layout.cornerAngle(i))
		local bx, bz = Layout.polar(Layout.CORNER_R, Layout.cornerAngle(i % 3 + 1))
		local dx, dz = bx - ax, bz - az
		local k = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, math.sqrt((x - ax - dx * k) ^ 2 + (z - az - dz * k) ^ 2))
	end
	return best <= Layout.CORNER_RADIUS - margin
end

-- 가림막: 모서리 쪽 밥알 요새 3개, 변 쪽 밥 눈사람 3개 (밥풀을 막아요)
Layout.COVERS = {} :: { Cover }
for i = 1, 3 do
	local a = Layout.cornerAngle(i)
	local x, z = Layout.polar(27, a)
	table.insert(Layout.COVERS, { name = `Fort{i}`, x = x, z = z, yaw = a, width = 14, height = 5, depth = 3 })
	local b = Layout.edgeAngle(i)
	local sx, sz = Layout.polar(23, b)
	table.insert(Layout.COVERS, { name = `Snowman{i}`, x = sx, z = sz, yaw = b, width = 5, height = 8, depth = 5 })
end

-- 스폰: 안쪽 8 + 바깥 16
function Layout.spawnPositions(): { { x: number, z: number } }
	local list = {}
	for i = 1, 8 do
		local x, z = Layout.polar(8, (i - 0.5) / 8 * 2 * math.pi)
		table.insert(list, { x = x, z = z })
	end
	for i = 1, 16 do
		local x, z = Layout.polar(16, (i - 0.5) / 16 * 2 * math.pi)
		table.insert(list, { x = x, z = z })
	end
	assert(#list == Config.Maps.StandardCapacity, "24 spawns")
	return list
end

return Layout
