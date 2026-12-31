--!strict
-- 스킬 모드 순수 로직 (m6-20, 스팀판 SkillLogic에서 옮김). Roblox API 없이 숫자 표만 다뤄요 (tests/m6-20-skill-mode.spec.luau).
-- 스킬은 라운드마다 무작위로 하나 — 스킨과 무관해요 (GDD 9.1).
--   assign(userIds, rng) -> { [userId]: Kind }      라운드 스킬 나눠 주기 (같은 스킬이 겹쳐도 돼요)
--   missileHit(ownerId, from, to, candidates, r)    이번 틱에 지나간 선분에 처음 닿은 사람 (없으면 nil)
--   inBreath(origin, look, target, config)          간장 브레스 부채꼴 안인가 (수평)
--   knockAlong(dir, horizontal, up) -> Vec3         그 방향으로 튕기는 속도

local AttackLogic = require(script.Parent.AttackLogic)

type Vec3 = AttackLogic.Vec3
type Candidate = AttackLogic.Candidate

local SkillLogic = {}

export type Kind = "Missile" | "SoyBreath"

export type BreathConfig = { BreathRange: number, BreathHalfAngle: number, BreathHeight: number }

export type Rng = { NextInteger: (self: any, min: number, max: number) -> number }

SkillLogic.POOL = { "Missile", "SoyBreath" } :: { Kind }

function SkillLogic.assign(userIds: { number }, rng: Rng): { [number]: Kind }
	local result: { [number]: Kind } = {}
	for _, userId in userIds do
		result[userId] = SkillLogic.POOL[rng:NextInteger(1, #SkillLogic.POOL)]
	end
	return result
end

function SkillLogic.isKind(value: unknown): boolean
	return value == "Missile" or value == "SoyBreath"
end

function SkillLogic.cooldownOf(kind: Kind, config: { MissileCooldown: number, BreathCooldown: number }): number
	return if kind == "Missile" then config.MissileCooldown else config.BreathCooldown
end

-- 쏜 사람·죽음·넘어짐·면역은 안 맞아요. 선분 위에서 가장 먼저 닿은 사람 (같으면 userId가 작은 쪽)
function SkillLogic.missileHit(
	ownerId: number,
	from: Vec3,
	to: Vec3,
	candidates: { Candidate },
	hitRadius: number
): number?
	local sx, sy, sz = to.x - from.x, to.y - from.y, to.z - from.z
	local length2 = sx * sx + sy * sy + sz * sz
	local best: number? = nil
	local bestT = math.huge
	for _, c in candidates do
		if c.userId == ownerId or not c.alive or c.down or c.immune then
			continue
		end
		local t = 0
		if length2 > 1e-9 then
			local dot = (c.position.x - from.x) * sx + (c.position.y - from.y) * sy + (c.position.z - from.z) * sz
			t = math.clamp(dot / length2, 0, 1)
		end
		local closest = { x = from.x + sx * t, y = from.y + sy * t, z = from.z + sz * t }
		if AttackLogic.distance(closest, c.position) > hitRadius then
			continue
		end
		if best == nil or t < bestT or (t == bestT and c.userId < best) then
			best = c.userId
			bestT = t
		end
	end
	return best
end

function SkillLogic.inBreath(origin: Vec3, look: Vec3, target: Vec3, config: BreathConfig): boolean
	local dx, dz = target.x - origin.x, target.z - origin.z
	if math.abs(target.y - origin.y) > config.BreathHeight then
		return false
	end
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > config.BreathRange then
		return false
	end
	if distance < 1e-4 then
		return true -- 딱 붙어 있으면 맞아요
	end
	local lookLength = math.sqrt(look.x * look.x + look.z * look.z)
	if lookLength < 1e-6 then
		return false
	end
	local cos = (dx * look.x + dz * look.z) / (distance * lookLength)
	return cos >= math.cos(math.rad(config.BreathHalfAngle))
end

-- 수평 방향이 없으면 -Z (코스 앞쪽)
function SkillLogic.knockAlong(dir: Vec3, horizontal: number, up: number): Vec3
	local length = math.sqrt(dir.x * dir.x + dir.z * dir.z)
	if length < 1e-6 then
		return { x = 0, y = up, z = -horizontal }
	end
	return { x = dir.x / length * horizontal, y = up, z = dir.z / length * horizontal }
end

return SkillLogic
