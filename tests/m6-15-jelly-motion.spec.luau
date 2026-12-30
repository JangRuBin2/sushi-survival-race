--!strict
-- m6-15 쫀득 움직임 (docs/specs/m6-15-jelly-motion.md): 스프링·착지 출렁임·기울기 순수 로직 + 연결 소스 검사

local fs = require("@lune/fs")
local RobloxRequire = require("./lib/RobloxRequire")
local Test = require("./lib/Test")

local Shared = RobloxRequire.root("src/shared")
local Jelly = RobloxRequire.require(Shared.JellyMotionLogic)
local Anim = RobloxRequire.require(Shared.CharacterAnimLogic)

local REST = { velX = 0, velZ = 0, lookX = 0, lookZ = -1, vy = 0, airborne = false, upright = true }

local function input(over: { [string]: any }): any
	local copy = table.clone(REST) :: any
	for key, value in over do
		copy[key] = value
	end
	return copy
end

-- seconds 동안 돌리며 몸 높이의 최저·최고
local function run(state: any, seconds: number, dt: number, over: { [string]: any }): (number, number)
	local lo, hi = state.body, state.body
	for _ = 1, math.floor(seconds / dt + 0.5) do
		Jelly.step(state, input(over), dt)
		lo, hi = math.min(lo, state.body), math.max(hi, state.body)
	end
	return lo, hi
end

return function(t: Test.Context)
	t.test("AC1: 점프 착지(50 studs/s)는 눌렸다가 위로 지나치고 1.5초 안에 멈춰요", function()
		local state = Jelly.newState()
		Jelly.land(state, 50)
		local lo, hi = run(state, 0.5, 1 / 60, {})
		t.ok(lo <= -0.3 and lo >= Jelly.BODY_MIN, `squash {lo}`)
		t.ok(hi >= 0.05 and hi <= Jelly.BODY_MAX, `overshoot {hi}`)
		run(state, 1, 1 / 60, {})
		t.ok(math.abs(state.body) < 0.01, `settled {state.body}`)
	end)

	t.test("AC1: 살짝 내려오면(8 미만) 출렁이지 않고, 높을수록 더 눌려요", function()
		local soft = Jelly.newState()
		Jelly.land(soft, 7.9)
		t.eq(soft.bodyVel, 0)
		local low, high = Jelly.newState(), Jelly.newState()
		Jelly.land(low, 15)
		Jelly.land(high, 40)
		t.ok((run(low, 0.5, 1 / 60, {})) > (run(high, 0.5, 1 / 60, {})), "higher fall squashes more")
	end)

	t.test("AC2: 아무리 세게 떨어져도, 프레임이 끊겨도 발이 닿는 범위 안이에요", function()
		t.ok(-Jelly.BODY_MIN <= Anim.FOOT_MAX and Jelly.BODY_MAX <= -Anim.FOOT_MIN, "limits fit the feet")
		for _, dt in { 1 / 240, 1 / 60, 1 / 15, 0.5 } do
			local state = Jelly.newState()
			for _ = 1, 5 do
				Jelly.jump(state)
				Jelly.land(state, 500)
				local lo, hi = run(state, 1, dt, { airborne = true, vy = -300, velX = 100 })
				t.ok(lo >= Jelly.BODY_MIN and hi <= Jelly.BODY_MAX, `dt {dt}: {lo}~{hi}`)
				t.ok(math.abs(state.pitch) <= Jelly.LEAN_MAX and math.abs(state.roll) <= Jelly.LEAN_MAX, "lean")
				t.ok(state.body == state.body and state.bodyVel == state.bodyVel, "no NaN")
			end
		end
	end)

	t.test("AC3: 프레임레이트가 달라도 같은 모양이에요 (30·60·240 fps)", function()
		local bodies = {}
		for _, fps in { 30, 60, 240 } do
			local state = Jelly.newState()
			Jelly.land(state, 30)
			run(state, 0.2, 1 / fps, {})
			table.insert(bodies, state.body)
		end
		t.ok(math.abs(bodies[1] - bodies[3]) < 1e-6, "30 = 240")
		t.ok(math.abs(bodies[2] - bodies[3]) < 1e-6, "60 = 240")
	end)

	t.test(
		"AC4: 출발하면 가는 쪽으로 숙이고, 멈추면 반대로 젖혀지고, 일정하게 달리면 서요",
		function()
			-- 네 방향을 보면서 앞으로 출발: 보는 방향과 무관하게 앞으로 숙여요
			for _, look in { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } } do
				local state = Jelly.newState()
				local face = { lookX = look[1], lookZ = look[2] }
				run(state, 0.1, 1 / 60, face)
				local go = { lookX = look[1], lookZ = look[2], velX = look[1] * 16, velZ = look[2] * 16 }
				run(state, 0.12, 1 / 60, go)
				t.ok(state.pitch > math.rad(3), `start pitch {math.deg(state.pitch)}`)
				t.ok(math.abs(state.roll) < 1e-6, "no roll")
				run(state, 2, 1 / 60, go)
				t.ok(math.abs(state.pitch) < math.rad(0.5), "steady run stands up")
				run(state, 0.12, 1 / 60, face)
				t.ok(state.pitch < -math.rad(3), `stop pitch {math.deg(state.pitch)}`)
			end
		end
	)

	t.test("AC4: 앞(-Z)을 보고 오른쪽(+X)으로 꺾으면 오른쪽으로 기울어요", function()
		local state = Jelly.newState()
		run(state, 0.1, 1 / 60, {})
		run(state, 0.12, 1 / 60, { velX = 16 })
		t.ok(state.roll > math.rad(3), `roll {math.deg(state.roll)}`)
		t.ok(math.abs(state.pitch) < 1e-6, "no pitch")
	end)

	t.test("AC4: 엎드리거나 넘어지면 기울기가 0으로 돌아가요", function()
		local state = Jelly.newState()
		run(state, 0.1, 1 / 60, {})
		run(state, 0.12, 1 / 60, { velX = 16 })
		run(state, 1, 1 / 60, { velX = -16, upright = false })
		t.ok(math.abs(state.roll) < math.rad(0.5), `roll {math.deg(state.roll)}`)
	end)

	t.test("AC4: 위치가 프레임마다 5% 떨려도 눈에 띄게 흔들리지 않아요 (1도 미만)", function()
		local state = Jelly.newState()
		local rng = 1
		local worst = 0
		for i = 1, 600 do
			rng = (rng * 16807) % 2147483647
			local noise = 1 + (rng / 2147483647 - 0.5) * 0.1
			Jelly.step(state, input({ velZ = -16 * noise }), 1 / 60)
			if i > 60 then
				worst = math.max(worst, math.abs(state.pitch))
			end
		end
		t.ok(worst < math.rad(1), `jitter {math.deg(worst)}`)
	end)

	t.test("AC5: reset은 쉬는 자세로, getUp은 위로 통", function()
		local state = Jelly.newState()
		Jelly.land(state, 50)
		run(state, 0.1, 1 / 60, { velX = 16 })
		Jelly.reset(state)
		t.eq(state.body, 0)
		t.eq(state.pitch, 0)
		t.eq(state.hasVel, false)
		Jelly.getUp(state)
		local _, hi = run(state, 0.2, 1 / 60, {})
		t.ok(hi > 0.05, `get up {hi}`)
	end)

	t.test("AC2: 눌린 동안 발은 땅에 그대로예요 (pose의 jellyY)", function()
		local function pose(jellyY: number?): any
			return Anim.pose({
				time = 0,
				idle = 0,
				walk = 0,
				phase = 0,
				bounce = 0,
				blinking = false,
				knocked = false,
				riseSpeed = 0,
				landTime = 0.05,
				landStrength = 1,
				jellyY = jellyY,
			})
		end
		for _, y in { Jelly.BODY_MIN, -0.2, 0, 0.2, Jelly.BODY_MAX } do
			local p = pose(y)
			t.ok(math.abs(p.bodyY - y) < 1e-9, "jelly replaces the old curve")
			t.ok(math.abs(p.bodyY + p.footLeft.y) < 1e-9, `foot stays at {y}`)
		end
		t.ok(pose(nil).bodyY < 0, "without jellyY the old curve still works")
	end)

	t.test(
		"AC6: 컨트롤러가 이벤트를 연결하고, 숨김(2)·순간이동·멀어짐에서 되돌려요",
		function()
			local fx = fs.readFile("src/client/fx/CharacterFxController.luau")
			for _, name in { "land(jelly", "jump(jelly", "dive(jelly", "getUp(state.jelly", "step(jelly" } do
				t.ok(string.find(fx, `JellyMotionLogic.{name}`, 1, true) ~= nil, name)
			end
			local _, resets = string.gsub(fx, "JellyMotionLogic%.reset%(", "")
			t.eq(resets, 4)
		end
	)
end
