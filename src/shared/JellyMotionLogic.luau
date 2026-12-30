--!strict
-- "쫀득쫀득" 캐릭터 움직임 (m6-15, 순수 계산). 스팀판 JellyMotion(감쇠 스프링)을 로블록스 단위(studs)로 옮겼어요.
-- 화면 연출만: 판정·히트박스·이동과 무관하고, 파츠 크기도 바꾸지 않아요 (m5-25 결정). 결과는 CharacterFxController가
-- SushiJoint.Transform에 넣어요.
--   몸 높이(bodyY)  착지하면 눌렸다가 위로 지나치고 몇 번 출렁이다 멈춰요. 공중에서는 살짝 떠요 (발은 CharacterAnimLogic.pose).
--   기울기(lean)    출발·방향 전환이면 가는 쪽으로 숙이고, 급정거하면 뒤로 젖혀졌다가 앞으로 출렁여요 (발바닥이 축).
-- 스프링은 해석해라 프레임이 느려도 터지지 않고 프레임레이트가 달라도 같은 모양이에요 (Ryan Juckett, "Damped Springs").

local JellyMotionLogic = {}

-- 몸 높이 스프링 (studs)
JellyMotionLogic.BODY_HZ = 3.2
JellyMotionLogic.BODY_DAMPING = 0.3 -- 낮을수록 더 출렁 (0.2~0.45 권장)
JellyMotionLogic.BODY_MIN = -0.4 -- 이보다 내려가면 발이 몸 속으로 들어가요 (CharacterAnimLogic.FOOT_MAX 0.45)
JellyMotionLogic.BODY_MAX = 0.3 -- 이보다 올라가면 발이 몸에서 떨어져 보여요 (CharacterAnimLogic.FOOT_MIN -0.35)
JellyMotionLogic.BODY_REBOUND = 0.35 -- 한계에 닿으면 이 비율로 되튕겨요
JellyMotionLogic.AIR_RISE_PER_SPEED = 0.004 -- 위아래 속도 1 stud/s당 떠오름
JellyMotionLogic.AIR_RISE_MAX = 0.16
JellyMotionLogic.LAND_KICK_PER_SPEED = 0.24 -- 떨어지던 속도 1 stud/s당 아래로 넣는 속도
JellyMotionLogic.LAND_KICK_MAX = 13
JellyMotionLogic.LAND_MIN_FALL = 8 -- 계단처럼 살짝 내려오면 출렁이지 않아요 (CharacterAnimLogic.SQUASH_MIN_FALL과 같게)
JellyMotionLogic.JUMP_KICK = 3
JellyMotionLogic.JUMP_MIN_RISE = 20 -- 이 속도보다 빨리 떠오르기 시작하면 점프로 봐요
JellyMotionLogic.DIVE_KICK = 3
JellyMotionLogic.GET_UP_KICK = 4

-- 기울기 스프링 (rad)
JellyMotionLogic.LEAN_HZ = 2.6
JellyMotionLogic.LEAN_DAMPING = 0.42
JellyMotionLogic.LEAN_PER_ACCEL = math.rad(0.45) -- 가속도 1 stud/s²당
JellyMotionLogic.LEAN_TARGET_MAX = math.rad(12)
JellyMotionLogic.LEAN_MAX = math.rad(15)

-- 가속도 추정 (위치 변화만 보니까 떨림을 걸러요)
JellyMotionLogic.VELOCITY_SMOOTHING = 14
JellyMotionLogic.MAX_ACCEL = 160 -- studs/s², 넉백·벨트에서 튀는 값 자르기
JellyMotionLogic.ACCEL_DEADZONE = 25 -- 이보다 약한 가속도(위치 떨림·도는 접시)에는 기울지 않아요

export type State = {
	body: number,
	bodyVel: number,
	pitch: number, -- 앞으로 숙임 +
	pitchVel: number,
	roll: number, -- 오른쪽으로 기움 +
	rollVel: number,
	velX: number, -- 부드럽게 만든 수평 속도 (월드)
	velZ: number,
	hasVel: boolean,
}

function JellyMotionLogic.newState(): State
	return {
		body = 0,
		bodyVel = 0,
		pitch = 0,
		pitchVel = 0,
		roll = 0,
		rollVel = 0,
		velX = 0,
		velZ = 0,
		hasVel = false,
	}
end

-- 순간이동·숨김·멀어짐 뒤에는 쉬는 자세에서 다시 시작해요
function JellyMotionLogic.reset(state: State)
	state.body, state.bodyVel = 0, 0
	state.pitch, state.pitchVel = 0, 0
	state.roll, state.rollVel = 0, 0
	state.velX, state.velZ = 0, 0
	state.hasVel = false
end

local function clamp(x: number, lo: number, hi: number): number
	return math.max(lo, math.min(hi, x))
end

-- 감쇠 스프링 한 걸음 (0 < damping < 1). 새 값과 새 속도
function JellyMotionLogic.spring(
	value: number,
	velocity: number,
	target: number,
	hz: number,
	damping: number,
	dt: number
): (number, number)
	if dt <= 0 then
		return value, velocity
	end
	local omega = 2 * math.pi * hz
	local decay = omega * damping
	local alpha = omega * math.sqrt(1 - damping * damping)
	local e = math.exp(-decay * dt)
	local c, s = math.cos(alpha * dt), math.sin(alpha * dt)
	local offset = value - target
	local b = (velocity + decay * offset) / alpha
	local newOffset = e * (offset * c + b * s)
	local newVelocity = e * ((b * alpha - decay * offset) * c - (offset * alpha + decay * b) * s)
	return target + newOffset, newVelocity
end

-- 착지: fallSpeed = 떨어지던 속도 (아래로 양수, studs/s)
function JellyMotionLogic.land(state: State, fallSpeed: number)
	if fallSpeed < JellyMotionLogic.LAND_MIN_FALL then
		return
	end
	state.bodyVel -= math.min(fallSpeed * JellyMotionLogic.LAND_KICK_PER_SPEED, JellyMotionLogic.LAND_KICK_MAX)
end

function JellyMotionLogic.jump(state: State)
	state.bodyVel += JellyMotionLogic.JUMP_KICK
end

function JellyMotionLogic.dive(state: State)
	state.bodyVel += JellyMotionLogic.DIVE_KICK
end

-- 넘어졌다 일어남: 누운 동안의 움직임은 버리고 새로 통 튀어요
function JellyMotionLogic.getUp(state: State)
	JellyMotionLogic.reset(state)
	state.bodyVel = JellyMotionLogic.GET_UP_KICK
end

export type Input = {
	velX: number, -- 월드 수평 속도 (studs/s)
	velZ: number,
	lookX: number, -- 캐릭터가 보는 방향 (월드 수평, 단위 벡터)
	lookZ: number,
	vy: number, -- 세로 속도
	airborne: boolean,
	upright: boolean, -- false면 (다이브로 엎드림·넘어짐) 기울기를 0으로 돌려요
}

-- 한 프레임. state를 고치고, 그릴 값은 state.body(studs)·state.pitch·state.roll(rad)에서 읽어요
function JellyMotionLogic.step(state: State, input: Input, dt: number)
	if dt <= 0 then
		return
	end
	local J = JellyMotionLogic

	local rise = if input.airborne then math.min(math.abs(input.vy) * J.AIR_RISE_PER_SPEED, J.AIR_RISE_MAX) else 0
	local body, bodyVel = J.spring(state.body, state.bodyVel, rise, J.BODY_HZ, J.BODY_DAMPING, dt)
	local limited = clamp(body, J.BODY_MIN, J.BODY_MAX)
	if limited ~= body then
		-- 바깥으로 나가던 속도만 되튕겨요 (이미 돌아오는 중이면 그대로)
		if (body > limited) == (bodyVel > 0) then
			bodyVel = -bodyVel * J.BODY_REBOUND
		end
		body = limited
	end
	state.body, state.bodyVel = body, bodyVel

	-- 가속도: 속도를 부드럽게 따라가게 하고 그 변화를 봐요
	local accelX, accelZ = 0, 0
	if state.hasVel then
		local a = 1 - math.exp(-J.VELOCITY_SMOOTHING * dt)
		local dx, dz = (input.velX - state.velX) * a, (input.velZ - state.velZ) * a
		state.velX += dx
		state.velZ += dz
		accelX, accelZ = dx / dt, dz / dt
		local size = math.sqrt(accelX * accelX + accelZ * accelZ)
		-- 떨림은 0으로, 그 위는 끊김 없이 이어지게 빼고, 너무 큰 값은 잘라요
		local k = if size > J.ACCEL_DEADZONE then math.min(size - J.ACCEL_DEADZONE, J.MAX_ACCEL) / size else 0
		accelX, accelZ = accelX * k, accelZ * k
	else
		state.velX, state.velZ = input.velX, input.velZ
		state.hasVel = true
	end

	local pitchTarget, rollTarget = 0, 0
	if input.upright then
		local forward = accelX * input.lookX + accelZ * input.lookZ
		local right = -accelX * input.lookZ + accelZ * input.lookX -- 오른쪽 = look × up
		pitchTarget = clamp(forward * J.LEAN_PER_ACCEL, -J.LEAN_TARGET_MAX, J.LEAN_TARGET_MAX)
		rollTarget = clamp(right * J.LEAN_PER_ACCEL, -J.LEAN_TARGET_MAX, J.LEAN_TARGET_MAX)
	end
	local pitch, pitchVel = J.spring(state.pitch, state.pitchVel, pitchTarget, J.LEAN_HZ, J.LEAN_DAMPING, dt)
	local roll, rollVel = J.spring(state.roll, state.rollVel, rollTarget, J.LEAN_HZ, J.LEAN_DAMPING, dt)
	state.pitch, state.pitchVel = clamp(pitch, -J.LEAN_MAX, J.LEAN_MAX), pitchVel
	state.roll, state.rollVel = clamp(roll, -J.LEAN_MAX, J.LEAN_MAX), rollVel
end

return JellyMotionLogic
