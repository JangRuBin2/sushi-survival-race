--!strict
-- "샤리싸움"(shari-fight, m6-19) 규칙 (Roblox API 없음, 스팀판 ShariLogic을 옮김). 길이 단위 stud, 시간 초.
--   탄창 6발, 다 쓰면 몸을 뭉쳐 재장전. 맞으면 체력 -20 + 밀림. 체력 0 또는 낙하 = 탈락.
--   왕 오니기리: 8초마다 50%로 한 명 — 12초 동안 탄창 무한 · 맞는 범위 1.8배 · 체력 +30.

local Layout = require(script.Parent.ShariFightLayout)

local Logic = {}

export type Vec3 = { x: number, y: number, z: number }
export type Ammo = { count: number, reloadUntil: number, nextThrowAt: number }

Logic.TIME_LIMIT = 75
Logic.START_HOLD = 2.5 -- 시작 직후엔 못 던지고 안 맞아요

Logic.AMMO = 6
Logic.THROW_INTERVAL = 0.35
Logic.RELOAD = 1.5

Logic.BALL_SPEED = 60
Logic.BALL_LIFT = 8
Logic.BALL_GRAVITY = 25
Logic.BALL_LIFE = 1.3
Logic.BALL_RADIUS = 0.7

Logic.MAX_HP = 100
Logic.DAMAGE = 20
Logic.KNOCK = 26
Logic.KNOCK_UP = 12
Logic.STUN = 0.55
Logic.HIT_GRACE = 0.9 -- 맞은 뒤 이만큼은 또 안 맞아요 (여럿이 한 명을 못 일어나게 하지 않게)
Logic.HURT_RADIUS = 2

Logic.KING_EVERY = 8
Logic.KING_CHANCE = 0.5
Logic.KING_SECONDS = 12
Logic.KING_HURT_SCALE = 1.8
Logic.KING_HP = 30

Logic.AIM_DEG = 20
Logic.AIM_RANGE = 55

function Logic.newAmmo(): Ammo
	return { count = Logic.AMMO, reloadUntil = 0, nextThrowAt = 0 }
end

function Logic.tickAmmo(ammo: Ammo, now: number)
	if ammo.count <= 0 and now >= ammo.reloadUntil then
		ammo.count = Logic.AMMO
	end
end

-- 던질 수 있으면 한 발 쓰고 true. 왕은 줄지 않아요. 마지막 발이면 재장전 시작
function Logic.tryThrow(ammo: Ammo, now: number, king: boolean): boolean
	Logic.tickAmmo(ammo, now)
	if now < ammo.nextThrowAt or (not king and ammo.count <= 0) then
		return false
	end
	ammo.nextThrowAt = now + Logic.THROW_INTERVAL
	if not king then
		ammo.count -= 1
		if ammo.count <= 0 then
			ammo.reloadUntil = now + Logic.RELOAD
		end
	end
	return true
end

function Logic.maxHp(king: boolean): number
	return if king then Logic.MAX_HP + Logic.KING_HP else Logic.MAX_HP
end

function Logic.hurtRadius(king: boolean): number
	return if king then Logic.HURT_RADIUS * Logic.KING_HURT_SCALE else Logic.HURT_RADIUS
end

function Logic.afterHit(hp: number): number
	return math.max(0, hp - Logic.DAMAGE)
end

function Logic.onKingStart(hp: number): number
	return math.min(hp + Logic.KING_HP, Logic.maxHp(true))
end

function Logic.onKingEnd(hp: number): number
	return math.clamp(hp, 1, Logic.MAX_HP)
end

-- 공이 이번 틱에 지나간 선분 a→b가 몸(center)에 닿나
function Logic.segmentHits(a: Vec3, b: Vec3, center: Vec3, radius: number): boolean
	local abx, aby, abz = b.x - a.x, b.y - a.y, b.z - a.z
	local len2 = abx * abx + aby * aby + abz * abz
	local k = 0
	if len2 > 1e-9 then
		k = math.clamp(((center.x - a.x) * abx + (center.y - a.y) * aby + (center.z - a.z) * abz) / len2, 0, 1)
	end
	local dx, dy, dz = a.x + abx * k - center.x, a.y + aby * k - center.y, a.z + abz * k - center.z
	local reach = radius + Logic.BALL_RADIUS
	return dx * dx + dy * dy + dz * dz <= reach * reach
end

-- 공이 바닥이나 가림막에 막혔나
function Logic.blocked(p: Vec3): boolean
	if p.y < 0 and p.y > -Layout.THICKNESS and Layout.onStage(p.x, p.z, 0) then
		return true
	end
	for _, cover in Layout.COVERS do
		if p.y <= cover.height then
			local dx, dz = p.x - cover.x, p.z - cover.z
			local c, s = math.cos(cover.yaw), math.sin(cover.yaw)
			-- CFrame.Angles(0, yaw, 0)의 로컬 x·z
			local lx, lz = dx * c - dz * s, dx * s + dz * c
			if math.abs(lx) <= cover.width / 2 and math.abs(lz) <= cover.depth / 2 and p.y > -1 then
				return true
			end
		end
	end
	return false
end

-- 던지는 방향을 앞 AIM_DEG 안의 상대 쪽으로 살짝 맞춰요 (수평 단위벡터)
function Logic.aim(from: Vec3, lookX: number, lookZ: number, targets: { Vec3 }): (number, number)
	local length = math.sqrt(lookX * lookX + lookZ * lookZ)
	if length < 1e-6 then
		return 0, -1
	end
	local fx, fz = lookX / length, lookZ / length
	local bestCos = math.cos(math.rad(Logic.AIM_DEG))
	local bx, bz = fx, fz
	for _, target in targets do
		local tx, tz = target.x - from.x, target.z - from.z
		local d = math.sqrt(tx * tx + tz * tz)
		if d > 1e-4 and d <= Logic.AIM_RANGE then
			local cos = (tx * fx + tz * fz) / d
			if cos > bestCos then
				bestCos, bx, bz = cos, tx / d, tz / d
			end
		end
	end
	return bx, bz
end

-- 왕 추첨: roll·pick은 0~1. 뽑힌 번호, 없으면 nil
function Logic.rollKing(count: number, hasKing: boolean, roll: number, pick: number): number?
	if hasKing or count == 0 or roll >= Logic.KING_CHANCE then
		return nil
	end
	return math.min(count, math.floor(pick * count) + 1)
end

return Logic
