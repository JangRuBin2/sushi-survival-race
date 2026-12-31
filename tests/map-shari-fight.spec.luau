--!strict
-- m6-19 샤리싸움 (docs/specs/m6-19-map-shari-fight.md)

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Harness = require("./lib/LargeMapHarness")
local Shims = require("../tools/render/Shims")
local Test = require("./lib/Test")

local Shared = Shims.root("src/shared")
local maps = Shared.maps
local Art = Shims.require(maps.ShariFightArt)
local Layout = Shims.require(maps.ShariFightLayout)
local Logic = Shims.require(maps.ShariFightLogic)
local MapKitLogic = Shims.require(maps.MapKitLogic)
local Map = Shims.require(maps.ShariFight)

local V3: any = roblox.Vector3
local DT = 1 / 30

-- 맵 소스를 가짜 시계·Instance로 불러 start와 attack을 진짜로 돌려요
local function newGame(positions: { { number } })
	local clock = 0
	local handler: any = nil
	local knocks: { any } = {}
	local function fakeInstance(className: string): any
		local inst: any = { ClassName = className, attrs = {}, dead = false }
		function inst:Destroy()
			self.dead = true
		end
		function inst:SetAttribute(k: string, v: any)
			self.attrs[k] = v
		end
		return inst
	end
	local modules: { [string]: any } = {
		ShariFightArt = Art,
		ShariFightLayout = Layout,
		ShariFightLogic = Logic,
		MapTypes = {},
		MapKit = {},
		MapSfx = { play = function() end },
		Attributes = { KeepVisible = "KeepVisible", AttackReadyAt = "AttackReadyAt" },
		MapKnock = {
			bodyOf = function(player: any)
				return player.root, player.humanoid
			end,
			apply = function(_c: any, player: any, _r: any, _h: any, velocity: any)
				table.insert(knocks, { player = player, velocity = velocity })
			end,
		},
	}
	local function named(parent: any): any
		return setmetatable({ Parent = parent }, {
			__index = function(_, name: string)
				return { __module = name }
			end,
		})
	end
	local udim = setmetatable({}, {
		__index = function()
			return function()
				return {}
			end
		end,
	})
	local env: any = {
		script = { Parent = named(named(nil)) },
		require = function(target: any): any
			return assert(modules[target.__module], target.__module)
		end,
		game = {
			GetService = function()
				return {
					Heartbeat = {
						Connect = function(_, fn: any)
							handler = fn
						end,
					},
				}
			end,
		},
		workspace = {
			GetServerTimeNow = function()
				return 1000 + clock
			end,
		},
		os = {
			clock = function()
				return clock
			end,
		},
		CFrame = roblox.CFrame,
		Vector3 = V3,
		Vector2 = roblox.Vector2,
		Color3 = roblox.Color3,
		Enum = roblox.Enum,
		UDim2 = udim,
		UDim = udim,
		Instance = { new = fakeInstance },
	}
	for _, name in { "table", "math", "string" } do
		env[name] = ({ table = table, math = math, string = string } :: any)[name]
	end
	env.type, env.assert, env.setmetatable, env.tostring = type, assert, setmetatable, tostring
	local map =
		luau.load(fs.readFile("src/shared/maps/ShariFight.luau"), { debugName = "ShariFight", environment = env })()

	local origin = roblox.CFrame.new(50, 300, 20)
	local players = {}
	for i, pos in positions do
		local racer = Harness.fakeRacer(origin, pos[1], pos[2], pos[3])
		racer.UserId = i
		racer.attrs = {}
		function racer:SetAttribute(k: string, v: any)
			self.attrs[k] = v
		end
		racer.root.Anchored = false
		racer.root.Parent = racer.Character
		racer.root.CFrame = roblox.CFrame.lookAt(racer.root.Position, racer.root.Position + V3.new(1, 0, 0))
		table.insert(players, racer)
	end
	local ctx = Harness.newCtx({}, origin, players)
	map.start(ctx)
	local g = { map = map, ctx = ctx, players = players, knocks = knocks }
	function g.advance(seconds: number, each: (() -> ())?)
		local stop = clock + seconds
		while clock < stop do
			clock += DT
			if each then
				each()
			end
			handler(DT)
		end
	end
	return g
end

return function(t: Test.Test)
	t.test("AC1: 맵 모양 — Survival 75초 24명, 스폰·가림막이 무대 위, 장식 예산", function()
		t.eq(Map.kind, "Survival")
		t.eq(Map.timeLimit, 75)
		t.eq(#Layout.spawnPositions(), 24)
		for _, pos in Layout.spawnPositions() do
			t.ok(Layout.onStage(pos.x, pos.z, 4), "spawn on stage")
			t.ok(not Logic.blocked({ x = pos.x, y = 2, z = pos.z }), "spawn not inside a cover")
		end
		for _, cover in Layout.COVERS do
			t.ok(Layout.onStage(cover.x, cover.z, 5), cover.name)
			t.ok(Logic.blocked({ x = cover.x, y = 2, z = cover.z }), `{cover.name} blocks`)
		end
		t.eq(MapKitLogic.validate(Art.decor()), nil)
		t.eq(MapKitLogic.checkBudget(Art.decor(), Art.BUDGET), nil)
	end)

	t.test("AC2: 무대 판정(onStage)이 실제 충돌 파츠와 같아요", function()
		local model = Map.build(roblox.CFrame.new(0, 0, 0))
		local parts = {}
		for i = 1, 3 do
			table.insert(parts, model:FindFirstChild(`Stage{i}`))
			table.insert(parts, model:FindFirstChild(`StageCorner{i}`))
		end
		for x = -60, 60, 4 do
			for z = -60, 60, 4 do
				local solid = false
				for _, part in parts do
					local l = part.CFrame:PointToObjectSpace(V3.new(x, -3, z))
					if string.find(part.Name, "Corner") then
						solid = solid or l.Y * l.Y + l.Z * l.Z <= Layout.CORNER_RADIUS ^ 2
					else
						solid = solid or (math.abs(l.X) <= part.Size.X / 2 and math.abs(l.Z) <= part.Size.Z / 2)
					end
				end
				if Layout.onStage(x, z, 0.5) then
					t.ok(solid, `({x}, {z}) should be solid`)
				elseif not Layout.onStage(x, z, -0.5) then
					t.ok(not solid, `({x}, {z}) should be empty`)
				end
			end
		end
	end)

	t.test("AC3: 탄창 — 6발 뒤 1.5초 재장전, 연사 간격, 왕은 무한", function()
		local ammo = Logic.newAmmo()
		local now, thrown = 0, 0
		while now < 2.05 do
			if Logic.tryThrow(ammo, now, false) then
				thrown += 1
			end
			now += 0.05
		end
		t.eq(thrown, 6)
		t.ok(not Logic.tryThrow(ammo, ammo.reloadUntil - 0.01, false))
		t.ok(Logic.tryThrow(ammo, ammo.reloadUntil + 0.01, false))
		local king = Logic.newAmmo()
		for i = 1, 30 do
			t.ok(Logic.tryThrow(king, i, true))
		end
		t.eq(king.count, 6)
	end)

	t.test("AC4: 왕 추첨과 체력", function()
		t.eq(Logic.rollKing(5, false, 0.6, 0), nil)
		t.eq(Logic.rollKing(5, true, 0.1, 0), nil)
		t.eq(Logic.rollKing(0, false, 0.1, 0), nil)
		t.eq(Logic.rollKing(5, false, 0.1, 0), 1)
		t.eq(Logic.rollKing(5, false, 0.1, 1), 5)
		t.eq(Logic.onKingStart(100), 130)
		t.eq(Logic.onKingEnd(130), 100)
		t.eq(Logic.onKingEnd(10), 10)
		t.eq(Logic.hurtRadius(true) / Logic.hurtRadius(false), 1.8)
	end)

	t.test(
		"AC5: 실제 진행 — 시작 2.5초는 못 던지고, 맞으면 밀리고, 5대면 탈락해요",
		function()
			local g = newGame({ { -8, Layout.ROOT, 0 }, { 4, Layout.ROOT, 0 } })
			local a, b = g.players[1], g.players[2]
			g.advance(1, function()
				t.ok(g.map.attack(g.ctx, a), "always handled")
			end)
			t.eq(#g.knocks, 0, "no throws during the hold")
			g.advance(2)
			g.map.attack(g.ctx, a)
			g.advance(0.6)
			t.eq(#g.knocks, 1)
			t.eq(g.knocks[1].player, b)
			t.ok(g.knocks[1].velocity.X > 20, "pushed along the throw")
			local seconds = 0
			while not g.ctx.eliminated[b] and seconds < 12 do
				g.advance(0.5, function()
					g.map.attack(g.ctx, a)
				end)
				seconds += 0.5
			end
			t.ok(g.ctx.eliminated[b], "KO")
			t.ok(not g.ctx.eliminated[a], "thrower unhurt")
			t.ok(#g.knocks >= 4 and #g.knocks <= 6, `{#g.knocks} knocks before the KO`)
		end
	)

	t.test("AC6: 가림막 뒤는 안 맞고, 떨어지면 탈락해요", function()
		local fort = Layout.COVERS[1]
		-- 요새(앞 -Z)를 사이에 두고 마주 봐요
		local g = newGame({ { fort.x, Layout.ROOT, fort.z + 6 }, { fort.x, Layout.ROOT, fort.z - 6 }, { 200, -20, 0 } })
		local a = g.players[1]
		a.root.CFrame = roblox.CFrame.lookAt(a.root.Position, a.root.Position - V3.new(0, 0, 1))
		g.advance(6, function()
			g.map.attack(g.ctx, a)
		end)
		t.eq(#g.knocks, 0)
		t.ok(g.ctx.eliminated[g.players[3]])
		t.ok(a.attrs.AttackReadyAt ~= nil, "reload time shown on the attack button")
	end)

	t.test(
		"AC7: 서버 연결 — 맵 공격 훅이 보통 공격보다 먼저, 라운드가 끝나면 지워져요",
		function()
			local attack = fs.readFile("src/server/AttackService.luau")
			local hook = string.find(attack, "RoundService.mapAttack(player)", 1, true)
			t.ok(hook ~= nil and hook < (string.find(attack, "\tattack(player)\n", 1, true) :: number))
			local round = fs.readFile("src/server/RoundService.luau")
			t.ok(string.find(round, "mapAttacks[roomId] = nil", 1, true) ~= nil)
		end
	)
end
