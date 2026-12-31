--!strict
-- "파도타기"(surf-race, m6-18) 계산 (Roblox API 없음). 좌표는 origin 로컬.
--   swellOffset(i, t)            너울 i의 높이
--   waveZ(k, t) / waveHit(...)   거꾸로 밀려오는 파도 (점프로 넘어요)
--   orca*                        범고래 2마리: 만 안에서 가장 가까운 사람을 쫓아 먹어요
--   marlin*                      청새치 7줄: 홀수·짝수 줄이 번갈아 가로질러요

local Layout = require(script.Parent.SurfRaceLayout)

local Logic = {}

function Logic.progress(z: number): number
	return -z
end

function Logic.swellOffset(index: number, t: number): number
	local phase = t / Layout.SWELL_PERIOD - (index - 1) * Layout.SWELL_LAG
	return math.sin(phase * 2 * math.pi) * Layout.SWELL_AMPLITUDE
end

-- ── 파도 ─────────────────────────────────────────────────────────────
Logic.WAVE_COUNT = 2
Logic.WAVE_PERIOD = 4.5
Logic.WAVE_HALF_DEPTH = 1.6
Logic.WAVE_HEIGHT = 2 -- 발이 이보다 높으면 넘어요
Logic.WAVE_KNOCK = 26
Logic.WAVE_UP = 14
Logic.WAVE_STUN = 0.8
Logic.WAVE_MARGIN = 2

function Logic.waveZ(index: number, t: number): number
	local travel = Layout.SURF.front - Layout.SURF.back - 2 * Logic.WAVE_MARGIN
	local u = (t / Logic.WAVE_PERIOD + (index - 1) / Logic.WAVE_COUNT) % 1
	return Layout.SURF.back + Logic.WAVE_MARGIN + u * travel
end

function Logic.waveHit(index: number, t: number, x: number, rootY: number, z: number): boolean
	return math.abs(x) <= Layout.SURF.width / 2 + 1
		and rootY - Layout.ROOT < Logic.WAVE_HEIGHT
		and rootY > -2
		and math.abs(z - Logic.waveZ(index, t)) <= Logic.WAVE_HALF_DEPTH
end

-- ── 범고래 ───────────────────────────────────────────────────────────
Logic.ORCA_SPEED = 12 -- 걷기 16보다 느려서 계속 움직이면 도망칠 수 있어요
Logic.ORCA_BITE = 4.5
Logic.ORCA_REST = 3 -- 먹은 뒤 잠수
Logic.ORCA_JUMP = 4.5 -- 발이 이보다 높으면 못 물어요
Logic.ORCA_START = 4 -- 라운드 시작 뒤 이만큼은 가만히
Logic.ORCA_HOMES = { { x = -9, z = -195 }, { x = 9, z = -238 } }

export type Orca = { x: number, z: number, yaw: number, restUntil: number }
export type Swimmer = { x: number, y: number, z: number } -- y = 루트 높이

function Logic.newOrca(index: number): Orca
	local home = Logic.ORCA_HOMES[index]
	return { x = home.x, z = home.z, yaw = 0, restUntil = Logic.ORCA_START }
end

function Logic.inBay(x: number, z: number): boolean
	return math.abs(x) <= Layout.BAY.width / 2 + 1 and z <= Layout.BAY.front - 3 and z >= Layout.BAY.back + 3
end

-- 한 틱: 쫓을 사람 쪽으로 움직이고, 물었으면 그 사람 번호를 돌려줘요
function Logic.stepOrca(orca: Orca, index: number, swimmers: { Swimmer }, t: number, dt: number): number?
	if t < orca.restUntil then
		return nil
	end
	local best: number? = nil
	local bestD = math.huge
	for i, s in swimmers do
		if Logic.inBay(s.x, s.z) and s.y > -3 then
			local d = math.sqrt((s.x - orca.x) ^ 2 + (s.z - orca.z) ^ 2)
			if d < bestD then
				best, bestD = i, d
			end
		end
	end
	local home = Logic.ORCA_HOMES[index]
	local tx, tz = home.x, home.z
	if best then
		tx, tz = swimmers[best].x, swimmers[best].z
	end
	local dx, dz = tx - orca.x, tz - orca.z
	local length = math.sqrt(dx * dx + dz * dz)
	if length > 0.05 then
		local step = math.min(length, Logic.ORCA_SPEED * dt)
		local limit = Layout.BAY.width / 2 - 2
		orca.x = math.clamp(orca.x + dx / length * step, -limit, limit)
		orca.z = math.clamp(orca.z + dz / length * step, Layout.BAY.back + 5, Layout.BAY.front - 5)
		orca.yaw = math.atan2(-dx, -dz)
	end
	if best then
		local s = swimmers[best]
		local d = math.sqrt((s.x - orca.x) ^ 2 + (s.z - orca.z) ^ 2)
		if d <= Logic.ORCA_BITE and s.y - Layout.ROOT < Logic.ORCA_JUMP then
			orca.restUntil = t + Logic.ORCA_REST
			return best
		end
	end
	return nil
end

-- ── 청새치 ───────────────────────────────────────────────────────────
Logic.MARLIN_PERIOD = 6
Logic.MARLIN_WARN = 1.2
Logic.MARLIN_CROSS = 0.9
Logic.MARLIN_REACH = 34 -- 양옆 이만큼에서 이만큼까지
Logic.MARLIN_HALF_LENGTH = 4
Logic.MARLIN_HALF_WIDTH = 1.8
Logic.MARLIN_Y = 3
Logic.MARLIN_HALF_HEIGHT = 2.2
Logic.MARLIN_KNOCK = 36
Logic.MARLIN_UP = 16
Logic.MARLIN_STUN = 1

function Logic.marlinZs(): { number }
	local list = {}
	for i = 1, 7 do
		table.insert(list, Layout.STRAIT.front - 7 - (i - 1) * 12.6)
	end
	return list
end

function Logic.marlinDirection(lane: number): number
	return if lane % 2 == 1 then 1 else -1
end

-- 상태: 경고 중인지, 지금 x (물 밖이면 nil)
function Logic.marlin(lane: number, t: number): (boolean, number?)
	local offset = if lane % 2 == 1 then 0 else Logic.MARLIN_PERIOD / 2
	local u = (t - offset) % Logic.MARLIN_PERIOD
	if t < offset then
		return false, nil
	end
	if u < Logic.MARLIN_WARN then
		return true, nil
	end
	local k = (u - Logic.MARLIN_WARN) / Logic.MARLIN_CROSS
	if k > 1 then
		return false, nil
	end
	return false, Logic.marlinDirection(lane) * Logic.MARLIN_REACH * (2 * k - 1)
end

-- 이번 틱에 fromX → toX로 지나간 청새치에 맞았나
function Logic.marlinHit(laneZ: number, fromX: number, toX: number, x: number, rootY: number, z: number): boolean
	local lo, hi = math.min(fromX, toX) - Logic.MARLIN_HALF_LENGTH, math.max(fromX, toX) + Logic.MARLIN_HALF_LENGTH
	return x >= lo
		and x <= hi
		and math.abs(z - laneZ) <= Logic.MARLIN_HALF_WIDTH
		and math.abs(rootY - Logic.MARLIN_Y) <= Logic.MARLIN_HALF_HEIGHT
end

return Logic
