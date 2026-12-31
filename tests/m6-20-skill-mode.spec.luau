--!strict
-- m6-20 스킬 모드 (docs/specs/m6-20-skill-mode.md): 순수 규칙, 방 설정 전달, 버튼 자리, 서버 SkillService 진행

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local RobloxRequire = require("./lib/RobloxRequire")
local Test = require("./lib/Test")

local Shared = RobloxRequire.root("src/shared")
local AttackLogic = RobloxRequire.require(Shared.AttackLogic)
local Config = RobloxRequire.require(Shared.Config)
local PlacePayload = RobloxRequire.require(Shared.PlacePayload)
local RoomDirectoryLogic = RobloxRequire.require(Shared.RoomDirectoryLogic)
local RoomLogic = RobloxRequire.require(Shared.RoomLogic)
local SkillLogic = RobloxRequire.require(Shared.SkillLogic)
local UiLayout = RobloxRequire.require(Shared.UiLayout)

local V3: any = roblox.Vector3
local cfg = Config.Skill
local DT = 1 / 30

local function v(x: number, y: number, z: number)
	return { x = x, y = y, z = z }
end

local function candidate(userId: number, x: number, z: number, extra: { [string]: any }?): any
	local c: { [string]: any } = { userId = userId, position = v(x, 0, z), alive = true, down = false }
	for k, value in extra or {} do
		c[k] = value
	end
	return c
end

-- SkillService 소스를 가짜 서비스로 불러 입력과 시간을 진짜로 돌려요
local function newGame(skills: { [number]: string }, positions: { [number]: any })
	local g: any = { clock = 0, knocks = {}, fx = {}, wall = nil, players = {}, active = true }
	local handlers: any = {}
	for id, position in positions do
		local player: any = { UserId = id, attrs = {} }
		player.body = {
			character = {},
			humanoid = { Health = 100, PlatformStand = false, WalkSpeed = 16 },
			root = { Anchored = false, Position = position, CFrame = { LookVector = V3.new(0, 0, -1) } },
		}
		function player:SetAttribute(k: string, value: any)
			self.attrs[k] = value
		end
		g.players[id] = player
	end
	local playersService: any = {
		PlayerRemoving = {
			Connect = function(_, fn: any)
				handlers.removing = fn
			end,
		},
	}
	function playersService:GetPlayers()
		local list = {}
		for _, p in g.players do
			p.Parent = playersService
			table.insert(list, p)
		end
		return list
	end
	local book = AttackLogic.newBook()
	local modules: any = {
		AttackLogic = AttackLogic,
		Attributes = RobloxRequire.require(Shared.Attributes),
		Config = Config,
		SkillLogic = SkillLogic,
		Types = {},
		Remotes = {
			event = function(name: string)
				return {
					OnServerEvent = {
						Connect = function(_, fn: any)
							handlers.input = fn
						end,
					},
					FireClient = function(_, player: any, info: any)
						if player.UserId == 1 then
							table.insert(g.fx, info)
						end
					end,
					name = name,
				}
			end,
		},
		AttackService = {
			bodyOf = function(p: any)
				return p.body
			end,
			isDown = function(body: any)
				return body.humanoid.PlatformStand
			end,
			isImmune = function(id: number, now: number)
				return AttackLogic.isImmune(book, id, now)
			end,
			markHit = function(id: number, now: number)
				AttackLogic.markHit(book, id, now, Config.Attack)
			end,
		},
		Knockback = {
			apply = function(_c: any, humanoid: any, root: any, velocity: any, options: any)
				table.insert(g.knocks, { root = root, humanoid = humanoid, velocity = velocity, options = options })
			end,
		},
		RoomService = {
			getPlayers = function()
				return playersService:GetPlayers()
			end,
		},
		RoundService = {
			activeRoomOf = function(p: any)
				return if g.active then p.room or "A" else nil
			end,
			skillOf = function(p: any)
				return skills[p.UserId]
			end,
			onSkillAssigned = function(fn: any)
				handlers.assigned = fn
			end,
		},
	}
	local function named(): any
		return setmetatable({}, {
			__index = function(_, name: string)
				if name == "Shared" or name == "Parent" then
					return named()
				end
				return { __module = name }
			end,
		})
	end
	local env: any = {
		script = named(),
		require = function(target: any): any
			return assert(modules[target.__module], target.__module)
		end,
		game = {
			GetService = function(_, name: string): any
				if name == "Players" then
					return playersService
				elseif name == "RunService" then
					return {
						Heartbeat = {
							Connect = function(_, fn: any)
								handlers.step = fn
							end,
						},
					}
				end
				return named()
			end,
		},
		workspace = {
			GetServerTimeNow = function()
				return 1000 + g.clock
			end,
			Raycast = function(_, from: any, delta: any)
				if g.wall and from.Z > g.wall and from.Z + delta.Z <= g.wall then
					return { Position = V3.new(from.X, from.Y, g.wall) }
				end
				return nil
			end,
		},
		os = {
			clock = function()
				return g.clock
			end,
		},
		RaycastParams = {
			new = function()
				return {}
			end,
		},
		Vector3 = V3,
		Enum = roblox.Enum,
		table = table,
		math = math,
		select = select,
	}
	local service =
		luau.load(fs.readFile("src/server/SkillService.luau"), { debugName = "SkillService", environment = env })()
	service.init()
	service.start()
	function g.press(id: number, ...: any)
		handlers.input(g.players[id], ...)
	end
	function g.advance(seconds: number)
		local stop = g.clock + seconds
		while g.clock < stop do
			g.clock += DT
			handlers.step(DT)
		end
	end
	g.handlers = handlers
	return g
end

return function(t: Test.Test)
	t.test("AC1: 스킬 나눠 주기 — 모두 하나씩, 두 가지 다 나와요", function()
		local n = 0
		local rng = {
			NextInteger = function(_: any, _min: number, max: number)
				n += 1
				return n % max + 1
			end,
		}
		local result = SkillLogic.assign({ 5, 6, 7 }, rng)
		t.eq(result, { [5] = "SoyBreath", [6] = "Missile", [7] = "SoyBreath" })
	end)

	t.test("AC2: 미사일 — 선분에 처음 닿은 사람, 빨라도 안 빠지고 예외는 건너뜀", function()
		local list = {
			candidate(2, 0, -30),
			candidate(3, 1, -10),
			candidate(4, 0, -5, { immune = true }),
			candidate(5, 0, -4, { down = true }),
			candidate(6, 0, -3, { alive = false }),
			candidate(1, 0, 0),
		}
		t.eq(SkillLogic.missileHit(1, v(0, 0, 0), v(0, 0, -50), list, cfg.MissileHitRadius), 3)
		t.eq(SkillLogic.missileHit(1, v(0, 0, 0), v(0, 0, -5), list, cfg.MissileHitRadius), nil)
		t.eq(SkillLogic.missileHit(1, v(10, 0, 0), v(10, 0, -50), list, cfg.MissileHitRadius), nil)
	end)

	t.test("AC3: 브레스 부채꼴 — 거리·각도·높이", function()
		local o, look = v(0, 0, 0), v(0, 0, -1)
		t.ok(SkillLogic.inBreath(o, look, v(0, 0, -cfg.BreathRange), cfg))
		t.ok(not SkillLogic.inBreath(o, look, v(0, 0, -cfg.BreathRange - 0.1), cfg))
		t.ok(not SkillLogic.inBreath(o, look, v(0, 0, 5), cfg), "behind")
		t.ok(not SkillLogic.inBreath(o, look, v(0, cfg.BreathHeight + 0.1, -5), cfg), "height")
		for _, case in { { 34, true }, { 36, false } } do
			local a = math.rad(case[1] :: number)
			t.eq(SkillLogic.inBreath(o, look, v(math.sin(a) * 10, 0, -math.cos(a) * 10), cfg), case[2])
		end
	end)

	t.test("AC4: 방 설정 — 없으면 일반, 이상한 값은 거절, 다른 서버까지 전달", function()
		local base = { maxPlayers = 8, isPrivate = false }
		t.eq((RoomLogic.validateSettings(base) :: any).skillMode, nil)
		local on = RoomLogic.validateSettings({ maxPlayers = 8, isPrivate = false, skillMode = true })
		t.eq((on :: any).skillMode, true)
		t.eq(RoomLogic.validateSettings({ maxPlayers = 8, isPrivate = false, skillMode = "yes" }), nil)
		local room = RoomLogic.newRoom(
			{
				id = "1",
				name = "a",
				maxPlayers = 8,
				isPrivate = false,
				slot = 1,
				skillMode = true,
			} :: any,
			{ userId = 1, name = "a" }
		)
		t.eq(RoomLogic.snapshot(room).skillMode, true)
		t.eq(RoomLogic.listPublic({ room })[1].skillMode, true)
		local settings = PlacePayload.validateSettings(PlacePayload.settingsOf(room))
		t.eq((settings :: any).skillMode, true)
		t.eq(PlacePayload.validateSettings({ maxPlayers = 8, isPrivate = false, name = "a", skillMode = 1 }), nil)
		-- 예전 서버가 보낸 값(칸 없음)은 일반 모드
		local old = PlacePayload.validateSettings({ maxPlayers = 8, isPrivate = false, name = "a" })
		t.eq((old :: any).skillMode, nil)
		local entry = RoomDirectoryLogic.entryFor(room, "job", 10)
		local merged = RoomDirectoryLogic.merge({}, { RoomDirectoryLogic.readEntry(entry) :: any }, "me", 10, 60)
		t.eq(merged[1].skillMode, true)
	end)

	t.test(
		"AC5: 스킬 버튼 자리 — 다른 버튼과 안 겹치고 조이스틱·위쪽 띠를 피해요",
		function()
			for _, s in
				{ { 844, 390 }, { 667, 375 }, { 568, 320 }, { 640, 360 }, { 932, 430 }, { 1024, 768 }, { 1366, 1024 } }
			do
				local w, h = s[1], s[2]
				local buttons = UiLayout.touchButtons(w, h)
				local r = UiLayout.skillButton(w, h, buttons)
				local tag = `{w}x{h}`
				t.ok(r.size >= Config.Ui.MinTouchSize, tag)
				t.ok(UiLayout.inside(r, w, h) and r.x >= w * 0.4, tag .. " place")
				t.ok(r.y >= h * UiLayout.TOUCH_TOP_FORBIDDEN, tag .. " top")
				for _, other in { buttons.jump, buttons.dive, buttons.grab, buttons.attack } do
					t.ok(UiLayout.gapBetween(r, other) >= UiLayout.MIN_TOUCH_GAP, tag .. " gap")
				end
			end
		end
	)

	t.test("AC6: 서버 미사일 — 맞으면 튕기고 끝, 쿨다운·인자·일반 모드는 무시", function()
		local g = newGame({ [1] = "Missile" }, { V3.new(0, 3, 0), V3.new(0, 3, -40), V3.new(0, 3, -60) })
		g.press(2) -- 스킬 없음
		g.press(1, "hack")
		t.eq(#g.fx, 0)
		g.press(1)
		t.eq(g.fx[1].kind, "Missile")
		g.advance(1)
		t.eq(#g.knocks, 1, "only the first racer in line")
		t.eq(g.knocks[1].root, g.players[2].body.root)
		t.eq(g.knocks[1].velocity.Z, -cfg.MissileKnockHorizontal)
		t.eq(g.knocks[1].options.stun, cfg.MissileStun)
		t.eq(g.fx[2].kind, "MissileEnd")
		t.eq(g.fx[2].id, g.fx[1].id)
		g.press(1)
		t.eq(#g.fx, 2, "cooling down")
		t.eq(g.players[1].attrs.SkillReadyAt, 1000 + cfg.MissileCooldown)
		g.advance(cfg.MissileCooldown)
		g.press(1)
		t.eq(#g.fx, 3)
		-- 새 라운드에서 스킬을 받으면 바로 다시 쓸 수 있어요
		g.advance(1)
		g.handlers.assigned(g.players[1])
		g.press(1)
		t.eq(g.fx[#g.fx].kind, "Missile")
	end)

	t.test(
		"AC7: 서버 미사일 — 벽에 막히고, 사거리 끝에서 사라지고, 다른 방은 안 맞아요",
		function()
			local g = newGame({ [1] = "Missile" }, { V3.new(0, 3, 0), V3.new(0, 3, -40) })
			g.wall = -20
			g.press(1)
			g.advance(2)
			t.eq(#g.knocks, 0)
			t.eq(g.fx[2].position.Z, -20)

			local far = newGame({ [1] = "Missile" }, { V3.new(0, 3, 0), V3.new(0, 3, -40) })
			far.players[2].room = "B"
			far.press(1)
			far.advance(cfg.MissileRange / cfg.MissileSpeed + 0.2)
			t.eq(#far.knocks, 0)
			t.ok(math.abs(far.fx[2].position.Z + cfg.MissileRange) < 0.01)
		end
	)

	t.test(
		"AC8: 서버 브레스 — 앞쪽만 한 번씩, 넘어지면 끊기고, 맞은 뒤 면역은 공격과 공유",
		function()
			local positions = { V3.new(0, 3, 0), V3.new(0, 3, -10), V3.new(0, 3, 10), V3.new(0, 3, -30) }
			local g = newGame({ [1] = "SoyBreath", [3] = "Missile" }, positions)
			g.press(1)
			g.advance(cfg.BreathDuration + 0.5)
			t.eq(#g.knocks, 1)
			t.eq(g.knocks[1].root, g.players[2].body.root)
			t.eq(g.knocks[1].options.stun, cfg.BreathStun)
			-- 3번(뒤)이 -Z로 미사일: 1번이 먼저 맞아요
			g.press(3)
			g.advance(0.5)
			t.eq(g.knocks[2].root, g.players[1].body.root)

			local cut = newGame({ [1] = "SoyBreath" }, { V3.new(0, 3, 0), V3.new(0, 3, -30) })
			cut.press(1)
			cut.advance(0.2)
			cut.players[1].body.humanoid.PlatformStand = true
			cut.advance(0.1)
			cut.players[1].body.humanoid.PlatformStand = false
			cut.players[2].body.root.Position = V3.new(0, 3, -10)
			cut.advance(1)
			t.eq(#cut.knocks, 0, "interrupted breath does not resume")
		end
	)

	t.test(
		"AC9: 연결 — 스킬 모드 방에서만 나눠 주고 연습은 빼며, 라운드가 끝나면 지워요",
		function()
			local round = fs.readFile("src/server/RoundService.luau")
			t.ok(string.find(round, "room.skillMode and not args.practice", 1, true) ~= nil)
			t.ok(string.find(round, "player:SetAttribute(Attributes.Skill, nil)", 1, true) ~= nil)
			local dialog = fs.readFile("src/client/ui/CreateRoomDialog.luau")
			t.ok(string.find(dialog, "skillMode = if selectedSkill then true else nil", 1, true) ~= nil)
		end
	)
end
