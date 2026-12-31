--!strict
-- m6-16 Race 체크포인트 (docs/specs/m6-16-race-checkpoints.md): 순수 로직 + 맵을 진짜로 지어서 자리 검사 + 서버 연결

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Shims = require("../tools/render/Shims")
local Test = require("./lib/Test")

local Shared = Shims.root("src/shared")
local Checkpoints = Shims.require(Shared.maps.Checkpoints)
local Maps = Shims.require(Shared.maps)

local SPAWN_LIFT = 3

-- (x, z)를 덮는 충돌 파츠의 월드 상자 (기울어진 파츠는 바깥 상자로 넉넉히)
local function boxOf(part: any): (any, any)
	local cf, size = part.CFrame, part.Size
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local half = roblox.Vector3.new(
		(math.abs(r.X) * size.X + math.abs(u.X) * size.Y + math.abs(l.X) * size.Z) / 2,
		(math.abs(r.Y) * size.X + math.abs(u.Y) * size.Y + math.abs(l.Y) * size.Z) / 2,
		(math.abs(r.Z) * size.X + math.abs(u.Z) * size.Y + math.abs(l.Z) * size.Z) / 2
	)
	return cf.Position - half, cf.Position + half
end

return function(t: Test.Test)
	t.test("AC1: 모든 Race 맵에 체크포인트가 있고, 다른 종류 맵에는 없어요", function()
		local races = {}
		for _, info in Maps.allInfos() do
			local list = Checkpoints.of(info.id)
			if info.kind == "Race" then
				table.insert(races, info.id)
				t.ok(#list >= 2, `{info.id} has {#list}`)
				for i = 2, #list do
					t.ok(list[i].z < list[i - 1].z, `{info.id} in course order`)
				end
			else
				t.eq(#list, 0, info.id)
			end
		end
		table.sort(races)
		t.eq(races, Checkpoints.ids())
	end)

	t.test("AC2: reached는 앞으로만 늘고, 건너뛰어도 마지막으로 지난 곳", function()
		local list = Checkpoints.of("lantern-bridge")
		t.eq(Checkpoints.reached(list, 0, -50), 0)
		t.eq(Checkpoints.reached(list, 0, -103), 1)
		t.eq(Checkpoints.reached(list, 0, -340), 3)
		t.eq(Checkpoints.reached(list, 2, -10), 2)
		t.eq(Checkpoints.reached({}, 0, -500), 0)
	end)

	t.test("AC3: 여러 명이 서로 다른 자리에, 모두 바닥 폭 안에 서요", function()
		for _, id in Checkpoints.ids() do
			for _, point in Checkpoints.of(id) do
				local seen = {}
				for order = 1, Checkpoints.slotCount(point) do
					local x = Checkpoints.slot(point, order)
					t.ok(not seen[x], `{id} slot {order} unique`)
					seen[x] = true
					t.ok(math.abs(x - point.x) <= point.width / 2 - 1.49, `{id} slot {order} inside: {x}`)
				end
			end
		end
	end)

	for _, id in Checkpoints.ids() do
		t.test(`AC4: {id} — 자리마다 고정 바닥 위이고 몸이 설 자리가 비어 있어요`, function()
			local map = Maps.get(id)
			local model = map.build(roblox.CFrame.new(0, 0, 0))
			local solids = {}
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") and d.CanCollide then
					local lo, hi = boxOf(d)
					table.insert(solids, { part = d, lo = lo, hi = hi })
				end
			end
			for i, point in Checkpoints.of(id) do
				for order = 1, Checkpoints.slotCount(point) do
					local x = Checkpoints.slot(point, order)
					local floor = nil
					for _, s in solids do
						if x >= s.lo.X and x <= s.hi.X and point.z >= s.lo.Z and point.z <= s.hi.Z then
							if math.abs(s.hi.Y - point.y) < 0.15 then
								floor = s.part
							end
						end
						local blocked = x + 1.2 > s.lo.X
							and x - 1.2 < s.hi.X
							and point.z + 1.2 > s.lo.Z
							and point.z - 1.2 < s.hi.Z
							and point.y + 5 > s.lo.Y
							and point.y + 0.3 < s.hi.Y
						t.ok(not blocked, `{id} #{i} slot {order} (x {x}) blocked by {s.part:GetFullName()}`)
					end
					t.ok(floor ~= nil, `{id} #{i} slot {order} (x {x}) has floor at y {point.y}`)
					if floor then
						for _, tag in floor:GetTags() do
							-- 이음매 원판은 표시용 태그만 있고 밀지 않는 고정 바닥이에요 (m5-35)
							t.eq(tag, "SpaceRailHub", `{id} #{i} floor {floor.Name} must not move or push`)
						end
						t.ok(floor.Anchored, "anchored floor")
					end
				end
			end
			t.ok(SPAWN_LIFT > 0)
		end)
	end

	t.test("AC5: 서버 연결 — 다이너마이트는 출발점, 낙하는 체크포인트", function()
		local src = fs.readFile("src/server/RoundService.luau")
		t.ok(string.find(src, "setCheckpoint(userId, nil)", 1, true) ~= nil, "sendHome clears the checkpoint")
		t.ok(string.find(src, "Config.Race.Checkpoints", 1, true) ~= nil, "switch in Config")
		t.ok(string.find(src, "Checkpoints.reached(", 1, true) ~= nil, "progress is recorded")
	end)
end
