--!strict
-- Race 체크포인트 (m6-16): 여기를 지나 땅을 밟으면, 떨어졌을 때 출발점 대신 여기서 다시 달려요.
-- 좌표는 맵 origin 로컬 (앞 = -Z), y는 바닥 윗면. 움직이거나 튕기거나 미는 바닥, 장애물이 지나가는 자리에는 두지 않아요
-- (tests/m6-16-checkpoints.spec.luau가 맵을 진짜로 지어서 자리마다 검사해요).
--   Checkpoints.of(mapId)                    출발 → 결승 순서 목록 (없는 맵은 빈 목록)
--   Checkpoints.reached(list, current, z)    땅을 밟은 자리의 로컬 z로 새 체크포인트 번호 (뒤로 가도 줄지 않아요)
--   Checkpoints.slot(point, order)           order번째 사람이 설 x (폭 안에서 가운데부터 번갈아 벌려요)
--   Checkpoints.buildMarkers(model, id, origin)  바닥 띠 + 양옆 깃대 (보이기만, 충돌·쿼리·터치 없음)

local Checkpoints = {}

export type Point = {
	x: number, -- 가운데
	y: number, -- 바닥 윗면
	z: number,
	width: number, -- 바닥 폭 (x 방향)
}

local SLOT_SPACING = 3
local EDGE = 1.5 -- 가장자리에서 이만큼 안쪽에만 세워요

local LIST: { [string]: { Point } } = {
	["rotating-belt"] = {
		{ x = 0, y = 0, z = -113, width = 18 },
		{ x = 0, y = 0, z = -215, width = 18 },
	},
	["soy-swamp"] = {
		{ x = 0, y = 12, z = -108, width = 22 },
		{ x = 0, y = 32, z = -303, width = 22 },
	},
	["ramen-rapids"] = {
		{ x = 0, y = -30, z = -134, width = 22 },
		{ x = 0, y = -30, z = -280, width = 22 },
	},
	["dessert-fridge"] = {
		{ x = 0, y = 12, z = -130, width = 24 },
		{ x = 0, y = 24, z = -382, width = 22 },
	},
	["bouncy-castle-maze"] = {
		{ x = 0, y = 0, z = -115, width = 24 },
		{ x = 0, y = 0, z = -179, width = 24 },
	},
	["lantern-bridge"] = {
		{ x = 0, y = 0, z = -103, width = 9 },
		{ x = 0, y = 0, z = -202, width = 11 },
		{ x = 0, y = 0, z = -333, width = 11 },
	},
	["dish-sink"] = {
		{ x = 0, y = 0, z = -113, width = 26 },
		{ x = 0, y = 4, z = -291, width = 9 },
	},
	["space-conveyor"] = {
		{ x = 0, y = 0, z = -96.5, width = 9 },
		{ x = 0, y = 10, z = -275, width = 14 },
	},
	["surf-race"] = {
		{ x = 0, y = 0, z = -155, width = 26 },
		{ x = 0, y = 0, z = -275, width = 26 },
		{ x = 0, y = 0, z = -385, width = 26 },
	},
	["sushi-counter-crossing"] = {
		{ x = 0, y = 0, z = -220, width = 60 },
		{ x = 0, y = 0, z = -377, width = 60 },
	},
	["bento-door-dash"] = {
		{ x = 0, y = 0, z = -165, width = 60 },
		{ x = 0, y = 0, z = -325, width = 60 },
	},
	["pantry-shelf-dash"] = {
		{ x = 0, y = 0, z = -198, width = 28 },
		{ x = 6, y = 0, z = -350, width = 28 },
	},
}

local NONE: { Point } = {}

function Checkpoints.of(mapId: string): { Point }
	return LIST[mapId] or NONE
end

function Checkpoints.ids(): { string }
	local ids = {}
	for id in LIST do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

function Checkpoints.reached(list: { Point }, current: number, z: number): number
	local best = current
	for i = current + 1, #list do
		if z <= list[i].z then
			best = i
		end
	end
	return best
end

function Checkpoints.slotCount(point: Point): number
	return math.max(1, math.floor((point.width - 2 * EDGE) / SLOT_SPACING) + 1)
end

function Checkpoints.slot(point: Point, order: number): number
	local count = Checkpoints.slotCount(point)
	local index = (order - 1) % count -- 0, 1, 2 … → 가운데, 오른쪽 1, 왼쪽 1, 오른쪽 2 …
	local step = math.ceil(index / 2) * (if index % 2 == 1 then 1 else -1)
	-- 짝수 자리면 한쪽 끝이 폭을 넘지 않게 반 칸 옮겨요
	local shift = if count % 2 == 0 then -SLOT_SPACING / 2 else 0
	return point.x + step * SLOT_SPACING + shift
end

function Checkpoints.buildMarkers(model: Model, mapId: string, origin: CFrame)
	local list = Checkpoints.of(mapId)
	if #list == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Checkpoints"
	local function part(name: string, size: Vector3, x: number, y: number, z: number, color: Color3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = origin * CFrame.new(x, y, z)
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = folder
		return p
	end
	local green = Color3.fromRGB(120, 200, 90)
	local wood = Color3.fromRGB(236, 214, 170)
	for i, point in list do
		part(`Stripe{i}`, Vector3.new(point.width, 0.1, 1), point.x, point.y + 0.06, point.z, green)
		for _, side in { -1, 1 } do
			local x = point.x + side * (point.width / 2 - 0.3)
			part(`Pole{i}`, Vector3.new(0.4, 7, 0.4), x, point.y + 3.5, point.z, wood)
			part(`Flag{i}`, Vector3.new(0.15, 1.6, 2.4), x, point.y + 6, point.z - 1.4, green)
		end
	end
	folder.Parent = model
end

return Checkpoints
