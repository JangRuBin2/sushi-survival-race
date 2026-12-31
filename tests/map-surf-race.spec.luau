--!strict
-- m6-18 파도타기 (docs/specs/m6-18-map-surf-race.md)

local roblox = require("@lune/roblox")
local Harness = require("./lib/LargeMapHarness")
local Shims = require("../tools/render/Shims")
local Test = require("./lib/Test")

local Shared = Shims.root("src/shared")
local maps = Shared.maps
local Art = Shims.require(maps.SurfRaceArt)
local Layout = Shims.require(maps.SurfRaceLayout)
local Logic = Shims.require(maps.SurfRaceLogic)
local MapKitLogic = Shims.require(maps.MapKitLogic)
local Map = Shims.require(maps.SurfRace)

local DT = 1 / 30
local ORIGIN = roblox.CFrame.new(100, 300, -50)

local function setup(racers: { any })
	local model = Map.build(ORIGIN)
	local knocks: { any } = {}
	local h = Harness.new("src/shared/maps/SurfRace.luau", {
		SurfRaceArt = Art,
		SurfRaceLayout = Layout,
		SurfRaceLogic = Logic,
		MapTypes = {},
		MapKnock = {
			bodyOf = function(player: any)
				return player.root, player.humanoid
			end,
			apply = function(_ctx: any, player: any, _root: any, _humanoid: any, velocity: any, stun: number)
				table.insert(knocks, { player = player, velocity = velocity, stun = stun })
			end,
		},
	}, model)
	for i, racer in racers do
		racer.UserId = i
		racer.root.Anchored = false
		racer.root.Parent = racer.Character
		racer.root.CFrame = roblox.CFrame.new(racer.root.Position)
	end
	local ctx = Harness.newCtx(model, ORIGIN, racers)
	return model, h, ctx, knocks
end

-- start를 부르고 from~to초를 한 틱씩 돌려요
local function run(h: any, ctx: any, from: number, to: number)
	h.setClock(0)
	local ok, err = pcall(h.map.start, ctx)
	assert(ok, err)
	local t = from
	while t <= to do
		h.setClock(t)
		h.fire(DT)
		t += DT
	end
end

return function(t: Test.Test)
	t.test(
		"AC1: 맵 모양 — Race 24명, 스폰은 해변 위, 바닥이 출발부터 결승까지 이어져요",
		function()
			t.eq(Map.kind, "Race")
			t.eq(Map.capacity, 24)
			local model = Map.build(ORIGIN)
			t.eq(#model:FindFirstChild("Spawns"):GetChildren(), 24)
			for _, pos in Layout.spawnPositions() do
				t.ok(
					math.abs(pos.x) < Layout.START.width / 2
						and pos.z < Layout.START.front
						and pos.z > Layout.START.back
				)
			end
			-- 가운데 줄(소용돌이는 옆으로 돌아서) 틈이 점프로 넘을 만큼 작아요
			local edge = Layout.START.back
			for i = 1, Layout.SWELL_COUNT do
				local front = Layout.swellZ(i) + Layout.SWELL_DEPTH / 2
				t.ok(edge - front < 1.5, `swell {i} gap {edge - front}`)
				edge = Layout.swellZ(i) - Layout.SWELL_DEPTH / 2
			end
			for _, zone in { Layout.SURF, Layout.ISLAND1, Layout.BAY, Layout.ISLAND2, Layout.STRAIT, Layout.ISLAND3 } do
				t.ok(math.abs(edge - zone.front) < 1.5, `{zone.name} gap`)
				edge = zone.back
			end
			t.eq(edge, Layout.POOL_Z + Layout.POOL_RADIUS)
			t.eq(Layout.POOL_Z - Layout.POOL_RADIUS, Layout.FINISH.front)
			t.eq(MapKitLogic.validate(Art.decor()), nil)
			t.eq(MapKitLogic.checkBudget(Art.decor(), Art.BUDGET), nil)
		end
	)

	t.test("AC2: 물길은 앞으로, 소용돌이는 안쪽 + 한 방향으로 흘러요", function()
		local model = Map.build(ORIGIN)
		t.ok(model:FindFirstChild("SurfLane").AssemblyLinearVelocity.Z < -5)
		local center = ORIGIN:PointToWorldSpace(roblox.Vector3.new(0, 0, Layout.POOL_Z))
		local turn = 0
		for i = 1, Layout.POOL_SEGMENTS do
			local part = model:FindFirstChild(`Whirl{i}`)
			local out = part.CFrame.Position - center
			local v = part.AssemblyLinearVelocity
			t.ok(out.X * v.X + out.Z * v.Z < 0, `segment {i} flows inward`)
			local sign = math.sign(out.X * v.Z - out.Z * v.X)
			t.ok(turn == 0 or turn == sign, "same swirl direction")
			turn = sign
			t.ok(v.Magnitude < 12, "slower than walking 16")
		end
	end)

	t.test("AC3: 파도 — 서 있으면 뒤로 밀려 넘어지고, 뛰면 넘어요", function()
		local z = Logic.waveZ(1, 1)
		t.ok(Logic.waveHit(1, 1, 0, Layout.ROOT, z))
		t.ok(not Logic.waveHit(1, 1, 0, Layout.ROOT + 4, z))
		t.ok(Logic.waveZ(1, 1.1) > z, "rolls back toward the start")
		local racer = Harness.fakeRacer(ORIGIN, 0, Layout.ROOT, -120)
		local _, h, ctx, knocks = setup({ racer })
		run(h, ctx, 0.01, 4.4)
		t.ok(#knocks >= 1, "hit within one period")
		t.ok(knocks[1].velocity.Z > 0, "pushed back")
	end)

	t.test(
		"AC4: 범고래 — 만 안에서만 쫓고, 걷기보다 느리고, 물면 탈락 처리 후 잠수해요",
		function()
			t.ok(Logic.ORCA_SPEED < 16)
			local orca = Logic.newOrca(1)
			local swimmer = { x = 0, y = Layout.ROOT, z = -200 }
			t.eq(Logic.stepOrca(orca, 1, { swimmer }, 1, DT), nil, "waits at the start")
			local eaten, at = nil, 0
			for i = 1, 200 do
				at = Logic.ORCA_START + i * DT
				eaten = Logic.stepOrca(orca, 1, { swimmer }, at, DT)
				if eaten then
					break
				end
			end
			t.eq(eaten, 1)
			t.eq(Logic.stepOrca(orca, 1, { swimmer }, at + 1, DT), nil, "resting")
			local safe = Logic.newOrca(1)
			for i = 1, 300 do
				local hit = Logic.stepOrca(safe, 1, { { x = 0, y = Layout.ROOT, z = -155 } }, 4 + i * DT, DT)
				t.eq(hit, nil, "checkpoint island is safe")
			end
			local racer = Harness.fakeRacer(ORIGIN, -9, Layout.ROOT, -200)
			local _, h, ctx = setup({ racer })
			racer.root.Anchored = false
			run(h, ctx, 0.01, 0.02)
			h.setClock(5)
			for _ = 1, 10 do
				h.fire(DT)
			end
			t.eq(ctx.eliminated[racer], true)
		end
	)

	t.test(
		"AC5: 청새치 — 경고 뒤 가로지르고, 홀수·짝수 줄이 엇갈려 늘 지나갈 틈이 있어요",
		function()
			for lane = 1, 7 do
				local seenWarn = false
				for i = 0, 400 do
					local time = i * 0.05
					local warn, x = Logic.marlin(lane, time)
					if x then
						t.ok(seenWarn, "warned first")
					end
					seenWarn = seenWarn or warn
				end
			end
			for i = 0, 300 do
				local _, a = Logic.marlin(1, i * 0.05)
				local _, b = Logic.marlin(2, i * 0.05)
				t.ok(a == nil or b == nil, "neighbours never cross together")
			end
			t.ok(Logic.marlinHit(-300, -5, 5, 0, Layout.ROOT, -300))
			t.ok(not Logic.marlinHit(-300, -5, 5, 0, Layout.ROOT, -306), "between lanes is safe")
			t.ok(not Logic.marlinHit(-300, -5, 5, 0, Layout.ROOT + 5, -300), "jump clears it")
			for _, z in Logic.marlinZs() do
				t.ok(z < Layout.STRAIT.front and z > Layout.STRAIT.back)
			end
		end
	)

	t.test("AC6: 바다·고래 입에 빠지면 eliminate(=체크포인트 부활), 결승선은 pass", function()
		local sunk = Harness.fakeRacer(ORIGIN, 0, Layout.FALL_Y - 1, Layout.POOL_Z)
		local done = Harness.fakeRacer(ORIGIN, 0, Layout.ROOT, Layout.FINISH_LINE_Z - 1)
		local _, h, ctx = setup({ sunk, done })
		run(h, ctx, 0.01, 0.02)
		t.eq(ctx.eliminated[sunk], true)
		t.eq(ctx.passed[done], true)
	end)
end
