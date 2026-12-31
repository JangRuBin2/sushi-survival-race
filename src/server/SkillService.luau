--!strict
-- 스킬 모드 판정 (m6-20, GDD 6). 스킬 모드 방의 라운드에서 받은 스킬 하나를 써요 — 누가 맞았는지는 서버만 정해요.
--   SkillInput(): 인자 없음. 간격·레이서 여부·넘어짐·쿨다운을 서버가 봐요. 스킬은 RoundService.skillOf(라운드마다 무작위).
--   Missile    앞으로 곧게 날아가 처음 닿은 레이서를 넘어뜨려요. 벽·바닥(충돌 파츠)에 막혀요.
--   SoyBreath  앞 부채꼴에 Config.Skill.BreathDuration초 동안 뿜어요. 한 번에 한 사람은 한 번만, 넘어지면 끊겨요.
-- 맞은 뒤 면역은 공격과 같은 기록을 써요(AttackService) — 공격과 스킬을 이어 맞아 계속 누워 있지 않게.
-- 스킨은 보지 않아요. SkillReadyAt 속성은 버튼 표시용이고 판단은 여기 표로만 해요.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AttackLogic = require(ReplicatedStorage.Shared.AttackLogic)
local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SkillLogic = require(ReplicatedStorage.Shared.SkillLogic)
local Types = require(ReplicatedStorage.Shared.Types)
local AttackService = require(script.Parent.AttackService)
local Knockback = require(script.Parent.Knockback)
local RoomService = require(script.Parent.RoomService)
local RoundService = require(script.Parent.RoundService)

type Missile = {
	id: number,
	owner: number,
	roomId: string,
	position: Vector3,
	direction: Vector3,
	travelled: number,
}

type Breath = {
	player: Player,
	roomId: string,
	endsAt: number,
	hit: { [number]: boolean },
}

local SkillService = {}

local skillInputEvent: RemoteEvent
local skillFxEvent: RemoteEvent
local lastPress: { [Player]: number } = {}
local readyAt: { [Player]: number } = {}
local missiles: { Missile } = {}
local breaths: { [Player]: Breath } = {}
local nextId = 0

local function toVec(v: Vector3): AttackLogic.Vec3
	return { x = v.X, y = v.Y, z = v.Z }
end

local function flatLook(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
end

local function sendFx(roomId: string, info: Types.SkillFxInfo)
	for _, member in RoomService.getPlayers(roomId) do
		if member.Parent == Players then
			skillFxEvent:FireClient(member, info)
		end
	end
end

-- 같은 방에서 달리는 레이서들 (맞을 수 있는지 상태 포함)
local function candidatesIn(roomId: string, now: number): ({ AttackLogic.Candidate }, { [number]: Player })
	local list: { AttackLogic.Candidate } = {}
	local byId: { [number]: Player } = {}
	for _, other in Players:GetPlayers() do
		if RoundService.activeRoomOf(other) ~= roomId then
			continue
		end
		local body = AttackService.bodyOf(other)
		if body == nil then
			continue
		end
		byId[other.UserId] = other
		table.insert(list, {
			userId = other.UserId,
			position = toVec(body.root.Position),
			alive = body.humanoid.Health > 0,
			down = AttackService.isDown(body),
			immune = AttackService.isImmune(other.UserId, now),
		})
	end
	return list, byId
end

local function knock(target: Player, velocity: AttackLogic.Vec3, stun: number, now: number)
	local body = AttackService.bodyOf(target)
	if body == nil then
		return
	end
	AttackService.markHit(target.UserId, now)
	Knockback.apply(body.character, body.humanoid, body.root, Vector3.new(velocity.x, velocity.y, velocity.z), {
		hold = Config.Skill.KnockHold,
		stun = stun,
		exempt = stun + Config.Skill.MoveExemptExtra,
	})
end

local function use(player: Player)
	local now = os.clock()
	if now < (readyAt[player] or 0) then
		return
	end
	local roomId = RoundService.activeRoomOf(player)
	local kind = RoundService.skillOf(player)
	if roomId == nil or kind == nil then
		return
	end
	local body = AttackService.bodyOf(player)
	if body == nil or AttackService.isDown(body) then
		return
	end
	local cooldown = SkillLogic.cooldownOf(kind, Config.Skill)
	readyAt[player] = now + cooldown
	player:SetAttribute(Attributes.SkillReadyAt, workspace:GetServerTimeNow() + cooldown)

	nextId += 1
	local direction = flatLook(body.root)
	if kind == "Missile" then
		table.insert(missiles, {
			id = nextId,
			owner = player.UserId,
			roomId = roomId,
			position = body.root.Position,
			direction = direction,
			travelled = 0,
		})
	else
		breaths[player] = { player = player, roomId = roomId, endsAt = now + Config.Skill.BreathDuration, hit = {} }
	end
	sendFx(roomId, {
		kind = kind,
		id = nextId,
		owner = player.UserId,
		position = body.root.Position,
		direction = direction,
	})
end

-- 미사일을 dt만큼 옮겨요. 끝났으면 true
local function stepMissile(m: Missile, dt: number, now: number): boolean
	local step = math.min(Config.Skill.MissileSpeed * dt, Config.Skill.MissileRange - m.travelled)
	local from = m.position
	local to = from + m.direction * step
	local candidates, byId = candidatesIn(m.roomId, now)

	-- 벽·바닥: 캐릭터는 빼고 충돌 파츠만
	local characters: { Instance } = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(characters, other.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = characters
	params.RespectCanCollide = true
	local wall = workspace:Raycast(from, to - from, params)
	if wall then
		to = wall.Position
	end

	local hitId = SkillLogic.missileHit(m.owner, toVec(from), toVec(to), candidates, Config.Skill.MissileHitRadius)
	local target = if hitId then byId[hitId] else nil
	if target then
		local velocity =
			SkillLogic.knockAlong(toVec(m.direction), Config.Skill.MissileKnockHorizontal, Config.Skill.MissileKnockUp)
		knock(target, velocity, Config.Skill.MissileStun, now)
	end
	m.position = to
	m.travelled += step
	if target == nil and wall == nil and m.travelled < Config.Skill.MissileRange - 1e-3 then
		return false
	end
	sendFx(m.roomId, { kind = "MissileEnd", id = m.id, owner = m.owner, position = to, direction = m.direction })
	return true
end

-- 부채꼴 안의 레이서를 한 번씩 밀어요. 끝났으면 true
local function stepBreath(b: Breath, now: number): boolean
	local body = AttackService.bodyOf(b.player)
	if
		now >= b.endsAt
		or body == nil
		or AttackService.isDown(body)
		or RoundService.activeRoomOf(b.player) ~= b.roomId
	then
		return true
	end
	local origin = toVec(body.root.Position)
	local look = toVec(flatLook(body.root))
	local candidates, byId = candidatesIn(b.roomId, now)
	for _, c in candidates do
		if c.userId == b.player.UserId or b.hit[c.userId] or not c.alive or c.down or c.immune then
			continue
		end
		if not SkillLogic.inBreath(origin, look, c.position, Config.Skill) then
			continue
		end
		b.hit[c.userId] = true
		local away = { x = c.position.x - origin.x, y = 0, z = c.position.z - origin.z }
		local velocity = SkillLogic.knockAlong(away, Config.Skill.BreathKnockHorizontal, Config.Skill.BreathKnockUp)
		knock(byId[c.userId], velocity, Config.Skill.BreathStun, now)
	end
	return false
end

local function step(dt: number)
	local now = os.clock()
	for i = #missiles, 1, -1 do
		if stepMissile(missiles[i], dt, now) then
			table.remove(missiles, i)
		end
	end
	for player, breath in table.clone(breaths) do
		if stepBreath(breath, now) then
			breaths[player] = nil
		end
	end
end

local function onInput(player: Player, ...: unknown)
	if select("#", ...) > 0 then
		return -- 인자 없는 요청만
	end
	local now = os.clock()
	local last = lastPress[player]
	if last ~= nil and now - last < Config.Skill.InputMinInterval then
		return
	end
	lastPress[player] = now
	use(player)
end

function SkillService.init()
	skillInputEvent = Remotes.event("SkillInput")
	skillFxEvent = Remotes.event("SkillFx")
end

function SkillService.start()
	skillInputEvent.OnServerEvent:Connect(onInput)
	RunService.Heartbeat:Connect(step)
	-- 새 라운드에서 스킬을 받으면 바로 쓸 수 있어요 (RoundService가 새 스킬과 함께 불러요)
	RoundService.onSkillAssigned(function(player: Player)
		readyAt[player] = nil
		breaths[player] = nil
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastPress[player] = nil
		readyAt[player] = nil
		breaths[player] = nil
	end)
end

return SkillService
