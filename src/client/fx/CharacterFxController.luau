--!strict
-- 캐릭터 움직임 연출 (클라이언트 로컬, 판정과 무관): 걷기 통통, 넘어짐 버둥.
-- 보이는 모든 초밥 캐릭터(AppearanceService가 붙인 `SushiBody` Model)의 `SushiJoint`(Motor6D).Transform만 바꿔요.
--   걷기: 땅 위에서 움직이면 위아래로 튀고 좌우로 기우뚱 (속도에 비례, 서 있으면 멈춤)
--   넘어짐: Humanoid.PlatformStand인 동안 옆으로 누워 떨고 머리 위에 "@_@". 시작할 때 Sfx "Knockdown" 한 번.
--   탈락 고정(서버가 HumanoidRootPart를 Anchored + PlatformStand)은 넘어짐이 아니에요 — 연출·소리 없음 (m3-02 QA B1).
--   이름표: 다른 사람의 초밥 Body 위에 이름(DisplayName)을 직접 띄워요. Head가 투명해도 보이게 기본 이름표 대신 (m3-02 QA B2).
--   칭호: 캐릭터 Model의 Attributes.Title(서버 RewardService가 달아요, m4-08)이 있으면 이름 위에 작은 금색 글씨로.
--   VIP: Player 속성 Attributes.Vip(서버 OfferService, m5-08)이면 이름 앞에 "👑 ". 칭호 줄은 그대로.
--   탈락 연출로 숨겨진 캐릭터(LocalTransparencyModifier = 1, m3-03)에는 아무것도 하지 않고 이름표도 숨겨요.
--   작은 움직임(m5-25, CharacterAnimLogic): 숨쉬기·깜빡임·점프 늘어남·착지 찌그러짐·걸음. 눈·감은 눈·발은
--   SushiBody가 Motor6D(PART_JOINT_NAME)로 붙여 둬서 그 Transform만 바꿔요. 카메라에서 DETAIL_DISTANCE보다 멀면 꺼요.
--   쫀득 움직임(m6-15, JellyMotionLogic): 착지 출렁임·출발/정지 기울기 스프링. SushiJoint.Transform에 더하고 파츠 크기는
--   안 바꿔요. DETAIL_DISTANCE보다 멀거나 숨겨지면 쉬는 자세로 되돌려요.
--   팔(m5-27): ArmLeft/ArmRight 관절이 있는 스킨(실험 스킨 concept-salmon)만 걸을 때 어깨를 축으로 앞뒤로 흔들어요.
--   관절이 없는 파츠 이름은 그냥 건너뛰어요 (어떤 스킨이든 오류 없음).
--   물고기 팔딱(m5-32): 고등어 관절(FishRoot 등, FishRig)이 있는 Model만 — 살랑·가끔 팔딱·달리기 꼬리·점프 아치·
--   착지 팔딱·넘어짐 퍼덕(CharacterAnimLogic.fishPose). 관절은 Model이 바뀔 때 한 번 찾고(프레임마다 찾지 않음),
--   카메라에서 DETAIL_DISTANCE보다 멀면 기본 자세. 팔딱·첨벙 소리(FishFlop·FishSplash)는 캐릭터 위치 3D, 캐릭터당
--   SOUND_GAP에 한 번 이하. 관절 이름으로만 움직이고 스킨 id는 보지 않아요.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local CharacterAnimLogic = require(ReplicatedStorage.Shared.CharacterAnimLogic)
local JellyMotionLogic = require(ReplicatedStorage.Shared.JellyMotionLogic)
local ProfileSchema = require(ReplicatedStorage.Shared.ProfileSchema)
local SushiBody = require(ReplicatedStorage.Shared.SushiBody)
local Loc = require(script.Parent.Parent.Loc)
local Sfx = require(script.Parent.Parent.Sfx)
local FishRig = require(script.Parent.FishRig)

local CharacterFxController = {}

local MODEL_NAME = SushiBody.MODEL_NAME
local JOINT_NAME = SushiBody.JOINT_NAME

local WALK_SPEED_REF = 16 -- 이 속도에서 흔들림 1배
local MAX_WALK_FACTOR = 1.3
local MIN_MOVE_SPEED = 1 -- 이보다 느리면 서 있는 것
local MAX_AIR_SPEED_Y = 4 -- 위아래로 이보다 빠르면 공중(점프·낙하) — 튀지 않아요
local TELEPORT_SPEED = 120 -- 한 프레임 이동이 이보다 빠르면 순간이동으로 보고 무시
local BOUNCE_HEIGHT = 0.3 -- m5-25: 발이 걸음을 걸어서 몸 통통은 줄였어요 (예전 0.45)
local BOUNCE_TILT = math.rad(10)
local BOUNCE_RATE_MIN = 9 -- rad/s (|sin|이라 튀는 횟수는 두 배)
local BOUNCE_RATE_PER_FACTOR = 5
local WALK_BLEND = 10
local LIE_BLEND = 14
local LIE_HEIGHT = 1.8 -- 누웠을 때 Body 중심 높이 (토핑 폭 3.8의 절반, m5-25)
local SHAKE_RATE = 45
local SHAKE_ANGLE = math.rad(7)
local GROUND_RAY = 8
local UPRIGHT_DOT = 0.7 -- 루트가 이보다 기울면 (다이브로 엎드림) 서 있지 않은 것
local SOLE_OFFSET = SushiBody.GROUND_OFFSET -- 쫀득 기울기의 축 (발바닥)
local DEFAULT_GROUND_BELOW_ROOT = 3
local DIZZY_TEXT = "@_@"
local DIZZY_SPIN = 360 -- 도/초
local HIDDEN_THRESHOLD = 0.99
local NAME_TAG_HEIGHT = SushiBody.NAME_TAG_HEIGHT -- Body 중심에서 이름표까지 (기본)

-- 이 Body의 이름표 높이: 기본과 다른 스킨(m5-32 고등어)은 build가 Body에 높이 속성을 달아요 (스킨 id는 몰라요)
local function nameTagHeightOf(body: BasePart): number
	local value = body:GetAttribute(SushiBody.NAME_TAG_ATTRIBUTE)
	return if type(value) == "number" and value > 0 then value else NAME_TAG_HEIGHT
end
local NAME_TAG_DISTANCE = 100 -- Roblox 기본 이름표 거리와 같아요
local NAME_HEIGHT = 24 -- 이름 줄 높이(px)
local TITLE_HEIGHT = 16 -- 칭호 줄 높이(px, 이름 위)

-- 움직이는 파츠의 관절 (눈 테두리·감은 눈 선·발). 스킨이 바뀌면 Model이 바뀌어 다시 찾아요.
type Joints = {
	model: Instance,
	eyes: { Motor6D },
	lids: { Motor6D },
	footLeft: Motor6D?,
	footRight: Motor6D?,
	armLeft: Motor6D?, -- m5-27 (팔이 있는 스킨만)
	armRight: Motor6D?,
	fish: FishRig.Rig?, -- m5-32 (고등어 관절이 있는 스킨만)
}

type State = {
	lastPos: Vector3?,
	vy: number, -- 세로 속도 (위 +)
	airborne: boolean,
	fallSpeed: number, -- 공중에서 가장 빨리 떨어진 속도 (아래 +)
	landTime: number?,
	landStrength: number,
	blinkWait: number,
	blinkElapsed: number?,
	clock: number,
	idle: number,
	joints: Joints?,
	jelly: JellyMotionLogic.State, -- m6-15
	upright: boolean,
	walk: number, -- 0~MAX_WALK_FACTOR, 부드럽게 따라가요
	phase: number,
	lie: number, -- 0(서 있음) ~ 1(누움)
	knocked: boolean,
	knockTime: number,
	dizzy: BillboardGui?,
	nameTag: BillboardGui?,
	-- 물고기 팔딱 (m5-32)
	fishBlend: CharacterAnimLogic.FishBlend?,
	flopWait: number,
	flopTime: number?,
	fishLandTime: number?,
	fishLandStrength: number,
	fishSoundAt: { [string]: number }, -- 소리 이름 → 마지막으로 울린 시각
}

local states: { [Model]: State } = {}
local updateFish: (rig: FishRig.Rig, state: State, dt: number, knocked: boolean, inAir: boolean, root: BasePart) -> ()
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function newState(): State
	return {
		lastPos = nil,
		vy = 0,
		airborne = false,
		fallSpeed = 0,
		landTime = nil,
		landStrength = 0,
		blinkWait = CharacterAnimLogic.nextBlinkDelay(math.random()),
		blinkElapsed = nil,
		clock = math.random() * 10,
		idle = 1,
		joints = nil,
		jelly = JellyMotionLogic.newState(),
		upright = true,
		walk = 0,
		phase = 0,
		lie = 0,
		knocked = false,
		knockTime = 0,
		dizzy = nil,
		nameTag = nil,
		fishBlend = nil,
		flopWait = CharacterAnimLogic.nextFlopDelay(math.random(), "Character"),
		flopTime = nil,
		fishLandTime = nil,
		fishLandStrength = 0,
		fishSoundAt = {},
	}
end

local function removeDizzy(state: State)
	if state.dizzy then
		state.dizzy:Destroy()
		state.dizzy = nil
	end
end

local function removeNameTag(state: State)
	if state.nameTag then
		state.nameTag:Destroy()
		state.nameTag = nil
	end
end

local function makeNameTag(body: BasePart, displayName: string): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "SushiNameTag"
	gui.Adornee = body
	-- 칭호 줄만큼 키우고 그만큼 위로 밀어 이름 줄은 예전 자리 그대로예요
	gui.Size = UDim2.fromOffset(200, NAME_HEIGHT + TITLE_HEIGHT)
	gui.SizeOffset = Vector2.new(0, TITLE_HEIGHT / 2 / (NAME_HEIGHT + TITLE_HEIGHT))
	gui.StudsOffsetWorldSpace = Vector3.new(0, nameTagHeightOf(body), 0) -- 👑·칭호 줄도 이 이름표 안이에요
	gui.LightInfluence = 0
	gui.MaxDistance = NAME_TAG_DISTANCE
	local label = Instance.new("TextLabel")
	label.Name = "Name"
	label.AutoLocalize = false -- 플레이어 이름은 번역하지 않아요 (m5-26)
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(0, TITLE_HEIGHT)
	label.Size = UDim2.new(1, 0, 0, NAME_HEIGHT)
	label.Font = Enum.Font.GothamBold
	label.Text = displayName
	label.TextSize = 18
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.4
	label.Parent = gui
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.AutoLocalize = false -- Loc으로 이미 번역 (m5-26)
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, TITLE_HEIGHT)
	title.Font = Enum.Font.GothamBold
	title.Text = ""
	title.Visible = false
	title.TextSize = 13
	title.TextColor3 = Color3.fromRGB(255, 210, 80)
	title.TextStrokeTransparency = 0.4
	title.Parent = gui
	gui.Parent = body
	return gui
end

-- 칭호 줄을 캐릭터 Model의 Title 속성에 맞춰요 (없거나 빈 값이면 숨김)
local function updateTitle(tag: BillboardGui, character: Model)
	local label = tag:FindFirstChild("Title")
	if label == nil or not label:IsA("TextLabel") then
		return
	end
	local value = character:GetAttribute(Attributes.Title)
	-- 속성은 칭호 기준 승수(숫자) → 그 사람 언어로 (m5-26). 옛 서버의 한국어 칭호 이름 문자열도 읽어요
	local text = ""
	local threshold = if type(value) == "number" then ProfileSchema.titleWinsFor(value) else nil
	if threshold then
		text = Loc.titleName(threshold)
	elseif type(value) == "string" and value ~= "" then
		text = Loc.titleFromName(value)
	end
	if label.Text ~= text then
		label.Text = text
	end
	label.Visible = text ~= ""
end

-- 이름 줄: VIP면 앞에 👑 (m5-08)
local function updateName(tag: BillboardGui, player: Player)
	local label = tag:FindFirstChild("Name")
	if label == nil or not label:IsA("TextLabel") then
		return
	end
	local text = if player:GetAttribute(Attributes.Vip) == true then `👑 {player.DisplayName}` else player.DisplayName
	if label.Text ~= text then
		label.Text = text
	end
end

-- 다른 사람 캐릭터의 이름표: 기본 휴머노이드 이름표는 끄고(로컬) 우리 이름표를 Body에 붙여요.
local function updateNameTag(character: Model, state: State, body: BasePart, humanoid: Humanoid, player: Player)
	if humanoid.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local hidden = body.LocalTransparencyModifier >= HIDDEN_THRESHOLD
	if state.nameTag == nil or state.nameTag.Parent ~= body then
		removeNameTag(state)
		state.nameTag = makeNameTag(body, player.DisplayName)
	end
	local tag = state.nameTag :: BillboardGui
	tag.Enabled = not hidden and character.Parent ~= nil
	updateName(tag, player)
	updateTitle(tag, character)
end

local function makeDizzy(body: BasePart): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Dizzy"
	gui.Adornee = body
	gui.Size = UDim2.fromOffset(90, 44)
	-- 이름표 0.6 아래 (기본 스킨 3, 이름표가 높은 스킨은 같이 올라가요 — m5-32 QA B3: 고등어 몸 속에 가려졌어요)
	gui.StudsOffsetWorldSpace = Vector3.new(0, nameTagHeightOf(body) - (NAME_TAG_HEIGHT - 3), 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 120
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.AutoLocalize = false
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.Text = DIZZY_TEXT
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0
	label.Parent = gui
	gui.Parent = body
	return gui
end

local function partJoint(model: Instance, name: string): Motor6D?
	local part = model:FindFirstChild(name)
	local joint = part and part:FindFirstChild(SushiBody.PART_JOINT_NAME)
	return if joint and joint:IsA("Motor6D") then joint else nil
end

local function findJoints(model: Instance): Joints
	local eyes, lids = {}, {}
	for _, side in { "Left", "Right" } do
		local eye = partJoint(model, `Eye{side}`)
		if eye then
			table.insert(eyes, eye)
		end
		local lid = partJoint(model, `Lid{side}`)
		if lid then
			table.insert(lids, lid)
		end
	end
	return {
		model = model,
		eyes = eyes,
		lids = lids,
		footLeft = partJoint(model, "FootLeft"),
		footRight = partJoint(model, "FootRight"),
		armLeft = partJoint(model, "ArmLeft"),
		armRight = partJoint(model, "ArmRight"),
		fish = FishRig.find(model),
	}
end

-- 팔을 어깨(파츠 위끝)를 축으로 앞뒤로 돌려요. angle > 0이면 손이 앞(-Z)으로 (m5-27)
local function swingArm(joint: Motor6D?, angle: number)
	if joint == nil then
		return
	end
	if angle == 0 then
		joint.Transform = CFrame.identity
		return
	end
	local part = joint.Part1
	local half = if part then part.Size.Y / 2 else 0
	joint.Transform = CFrame.new(0, half, 0) * CFrame.Angles(angle, 0, 0) * CFrame.new(0, -half, 0)
end

-- Body 축 이동을 관절 Transform으로 (C0에 회전이 있는 눈 테두리도 Body 축으로 움직이게)
local function moveJoint(joint: Motor6D?, x: number, y: number, z: number)
	if joint == nil then
		return
	end
	if x == 0 and y == 0 and z == 0 then
		joint.Transform = CFrame.identity
	else
		local localOffset: Vector3 = joint.C0:VectorToObjectSpace(Vector3.new(x, y, z))
		joint.Transform = CFrame.new(localOffset.X, localOffset.Y, localOffset.Z)
	end
end

local function resetJoints(joints: Joints?)
	if joints == nil then
		return
	end
	for _, joint in joints.eyes do
		joint.Transform = CFrame.identity
	end
	for _, joint in joints.lids do
		joint.Transform = CFrame.identity
	end
	moveJoint(joints.footLeft, 0, 0, 0)
	moveJoint(joints.footRight, 0, 0, 0)
	swingArm(joints.armLeft, 0)
	swingArm(joints.armRight, 0)
	FishRig.reset(joints.fish)
end

-- 물고기 팔딱 (m5-32): 가끔 팔딱·착지 팔딱 시계를 돌리고 fishPose → 관절 Transform, 소리 (캐릭터당 SOUND_GAP)
local function fishSound(state: State, cues: { string }, root: BasePart)
	-- 같은 소리는 캐릭터당 SOUND_GAP에 한 번 이하 (팔딱·첨벙은 짝이라 서로 막지 않아요)
	for _, cue in CharacterAnimLogic.fishSoundFilter(state.fishSoundAt, cues, os.clock()) do
		Sfx.play(cue, root)
	end
end

updateFish = function(rig: FishRig.Rig, state: State, dt: number, knocked: boolean, inAir: boolean, root: BasePart)
	local F = CharacterAnimLogic.FISH
	-- 착지 팔딱
	local landTime = state.fishLandTime
	if landTime ~= nil then
		local nextTime = landTime + dt
		local prev = if landTime > 0 then landTime else nil
		fishSound(state, CharacterAnimLogic.fishCues("Land", "Character", prev, nextTime), root)
		state.fishLandTime = if nextTime < F.LAND_DELAY + F.LAND_TIME then nextTime else nil
	end
	-- 가끔 팔딱 (달리기·공중·넘어짐·착지 팔딱 중에는 새로 시작하지 않아요)
	local flopTime = state.flopTime
	if flopTime ~= nil then
		local nextTime = flopTime + dt
		fishSound(state, CharacterAnimLogic.fishCues("Flop", "Character", flopTime, nextTime), root)
		state.flopTime = if nextTime < F.FLOP_TIME then nextTime else nil
	elseif state.fishLandTime == nil and CharacterAnimLogic.canStartFlop(state.walk, inAir, knocked) then
		state.flopWait -= dt
		if state.flopWait <= 0 then
			state.flopTime = 0
			state.flopWait = CharacterAnimLogic.nextFlopDelay(math.random(), "Character")
			fishSound(state, CharacterAnimLogic.fishCues("Flop", "Character", nil, 0), root)
		end
	end
	local input: CharacterAnimLogic.FishInput = {
		time = state.clock,
		walk = state.walk,
		phase = state.phase,
		riseSpeed = if inAir and state.vy > 0 then state.vy else 0,
		airborne = inAir,
		landTime = state.fishLandTime,
		landStrength = state.fishLandStrength,
		knocked = knocked,
		flopTime = state.flopTime,
		mode = "Character",
	}
	state.fishBlend = CharacterAnimLogic.fishBlend(state.fishBlend, input, dt)
	input.blend = state.fishBlend
	FishRig.applyTransforms(rig, CharacterAnimLogic.fishMotion(CharacterAnimLogic.fishPose(input)))
end

local function approach(current: number, target: number, rate: number, dt: number): number
	return current + (target - current) * math.min(1, rate * dt)
end

-- 땅 높이 (못 찾으면 서 있는 휴머노이드 기준)
local function groundY(character: Model, root: BasePart): number
	rayParams.FilterDescendantsInstances = { character }
	local hit = Workspace:Raycast(root.Position, Vector3.new(0, -GROUND_RAY, 0), rayParams)
	if hit then
		return hit.Position.Y
	end
	return root.Position.Y - DEFAULT_GROUND_BELOW_ROOT
end

-- root의 방향에서 좌우 회전(yaw)만 남겨요 (넘어져서 root가 기울어도 바닥에 눕게)
local function yawOnly(cf: CFrame): CFrame
	local look = cf.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.new(cf.UpVector.X, 0, cf.UpVector.Z)
		if flat.Magnitude < 1e-3 then
			return CFrame.identity
		end
	end
	flat = flat.Unit
	return CFrame.lookAt(Vector3.zero, flat)
end

local function update(character: Model, state: State, dt: number, localCharacter: Model?, player: Player)
	local sushi = character:FindFirstChild(MODEL_NAME)
	local body = sushi and (sushi :: Model).PrimaryPart
	local joint = body and body:FindFirstChild(JOINT_NAME)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if body == nil or joint == nil or not joint:IsA("Motor6D") or root == nil or not root:IsA("BasePart") then
		return
	end
	if humanoid == nil then
		return
	end
	if character ~= localCharacter then
		updateNameTag(character, state, body, humanoid, player)
	end

	-- 탈락 연출이 숨긴 캐릭터는 건드리지 않아요 (내 캐릭터의 1인칭 숨김은 소리만 계속)
	local hidden = body.LocalTransparencyModifier >= HIDDEN_THRESHOLD
	if hidden and character ~= localCharacter then
		joint.Transform = CFrame.identity
		resetJoints(state.joints)
		JellyMotionLogic.reset(state.jelly)
		removeDizzy(state)
		state.knocked = humanoid.PlatformStand and not root.Anchored
		state.lastPos = nil
		state.walk = 0
		state.lie = 0
		return
	end

	-- 속도 (다른 사람 캐릭터도 같은 방식으로: 위치 변화)
	local pos = root.Position
	local speed, speedY = 0, 0
	local velX, velZ = 0, 0
	if state.lastPos and dt > 0 then
		local delta = (pos - (state.lastPos :: Vector3)) / dt
		if delta.Magnitude < TELEPORT_SPEED then
			speed = Vector3.new(delta.X, 0, delta.Z).Magnitude
			speedY = math.abs(delta.Y)
			state.vy = delta.Y
			velX, velZ = delta.X, delta.Z
		else
			JellyMotionLogic.reset(state.jelly)
		end
	end
	state.lastPos = pos

	-- 넘어짐 (탈락 고정 = Anchored는 넘어짐이 아니에요)
	local knocked = humanoid.PlatformStand and humanoid.Health > 0 and not root.Anchored
	if knocked and not state.knocked then
		state.knockTime = 0
		Sfx.play("Knockdown", root)
	elseif state.knocked and not knocked then
		JellyMotionLogic.getUp(state.jelly)
	end
	state.knocked = knocked
	if knocked then
		state.knockTime += dt
	end

	-- 걷기
	local walkTarget = 0
	if not knocked and speed > MIN_MOVE_SPEED and speedY < MAX_AIR_SPEED_Y then
		walkTarget = math.min(speed / WALK_SPEED_REF, MAX_WALK_FACTOR)
	end
	state.walk = approach(state.walk, walkTarget, WALK_BLEND, dt)
	if state.walk < 0.01 then
		state.walk = 0
		state.phase = 0
	else
		state.phase = (state.phase + dt * (BOUNCE_RATE_MIN + BOUNCE_RATE_PER_FACTOR * state.walk)) % (2 * math.pi)
	end
	local walkCf = CFrame.new(0, math.abs(math.sin(state.phase)) * BOUNCE_HEIGHT * state.walk, 0)
		* CFrame.Angles(0, 0, math.sin(state.phase) * BOUNCE_TILT * state.walk)

	state.lie = approach(state.lie, if knocked then 1 else 0, LIE_BLEND, dt)
	if state.lie < 0.01 then
		state.lie = 0
	end

	if hidden then
		-- 내 캐릭터 1인칭: 보이지 않으니 자세는 그대로 두고 표시만 정리
		joint.Transform = CFrame.identity
		resetJoints(state.joints)
		JellyMotionLogic.reset(state.jelly)
		removeDizzy(state)
		return
	end

	-- 작은 움직임 (m5-25): 공중·착지·깜빡임 상태를 갱신하고 CharacterAnimLogic.pose로
	local sushiModel = sushi :: Instance
	if state.joints == nil or (state.joints :: Joints).model ~= sushiModel then
		state.joints = findJoints(sushiModel)
	end
	local joints = state.joints :: Joints
	state.clock += dt
	local inAir = not knocked and speedY > MAX_AIR_SPEED_Y
	local jelly = state.jelly
	if inAir then
		if not state.airborne and state.vy > JellyMotionLogic.JUMP_MIN_RISE then
			JellyMotionLogic.jump(jelly)
		end
		if state.vy < 0 then
			state.fallSpeed = math.max(state.fallSpeed, -state.vy)
		end
	elseif state.airborne then
		state.landStrength = CharacterAnimLogic.landStrength(state.fallSpeed)
		if not knocked then
			JellyMotionLogic.land(jelly, state.fallSpeed)
		end
		state.landTime = if state.landStrength > 0 then 0 else nil
		state.fallSpeed = 0
		-- 물고기 착지 팔딱 (m5-32): 찌그러짐과 같은 세기, 더 길게 따로 세요
		if state.landStrength > 0 then
			state.fishLandTime = 0
			state.fishLandStrength = state.landStrength
			-- 진행 중인 가끔 팔딱은 끊지 않아요 (QA B2 — 끊으면 꼬리가 한 프레임에 튀어요). fishPose가 착지 팔딱과
			-- 섞고 한도로 묶어요
		end
	end
	state.airborne = inAir
	local landTime = state.landTime
	if landTime then
		landTime += dt
		state.landTime = if landTime < CharacterAnimLogic.SQUASH_TIME then landTime else nil
	end
	state.idle = approach(state.idle, if speed > MIN_MOVE_SPEED or inAir then 0 else 1, 4, dt)
	local blinkElapsed = state.blinkElapsed
	if blinkElapsed then
		blinkElapsed += dt
		if CharacterAnimLogic.blinkClosed(blinkElapsed) then
			state.blinkElapsed = blinkElapsed
		else
			state.blinkElapsed = nil
			state.blinkWait = CharacterAnimLogic.nextBlinkDelay(math.random())
		end
	else
		state.blinkWait -= dt
		if state.blinkWait <= 0 then
			state.blinkElapsed = 0
		end
	end

	local camera = Workspace.CurrentCamera
	local near = camera == nil or (camera.CFrame.Position - pos).Magnitude <= CharacterAnimLogic.DETAIL_DISTANCE
	local bodyY = 0
	local leanCf = CFrame.identity
	if near then
		-- 쫀득 움직임 (m6-15): 다이브로 엎드리는 순간 한 번 늘어나고, 엎드리거나 넘어진 동안은 기울기를 꺼요
		local upright = root.CFrame.UpVector.Y >= UPRIGHT_DOT
		if state.upright and not upright and not knocked then
			JellyMotionLogic.dive(jelly)
		end
		state.upright = upright
		local look = yawOnly(root.CFrame).LookVector
		JellyMotionLogic.step(jelly, {
			velX = velX,
			velZ = velZ,
			lookX = look.X,
			lookZ = look.Z,
			vy = state.vy,
			airborne = inAir,
			upright = upright and not knocked,
		}, dt)
		-- 앞은 -Z라 앞으로 숙이면 X축 -, 오른쪽으로 기울면 Z축 -
		leanCf = CFrame.new(0, -SOLE_OFFSET, 0)
			* CFrame.Angles(-jelly.pitch, 0, -jelly.roll)
			* CFrame.new(0, SOLE_OFFSET, 0)
		local pose = CharacterAnimLogic.pose({
			time = state.clock,
			idle = state.idle,
			walk = state.walk,
			phase = state.phase,
			bounce = math.abs(math.sin(state.phase)) * BOUNCE_HEIGHT * state.walk,
			blinking = state.blinkElapsed ~= nil,
			knocked = knocked,
			riseSpeed = if inAir and state.vy > 0 then state.vy else 0,
			landTime = state.landTime,
			landStrength = state.landStrength,
			jellyY = jelly.body,
		})
		bodyY = pose.bodyY
		for _, eye in joints.eyes do
			moveJoint(eye, 0, 0, pose.eyesBack)
		end
		for _, lid in joints.lids do
			moveJoint(lid, 0, 0, -pose.lidForward)
		end
		moveJoint(joints.footLeft, 0, pose.footLeft.y, pose.footLeft.z)
		moveJoint(joints.footRight, 0, pose.footRight.y, pose.footRight.z)
		swingArm(joints.armLeft, -pose.armSwing)
		swingArm(joints.armRight, pose.armSwing)
		if joints.fish then
			updateFish(joints.fish, state, dt, knocked, inAir, root)
		end
	else
		resetJoints(joints)
		JellyMotionLogic.reset(jelly)
	end

	local transform = leanCf * CFrame.new(0, bodyY, 0) * walkCf
	if state.lie > 0 then
		-- 바닥에 옆으로 누워 바르르: 월드 기준 목표 자세를 관절 공간으로 바꿔요
		local shake = math.sin(state.knockTime * SHAKE_RATE) * SHAKE_ANGLE
		local wobble = math.sin(state.knockTime * SHAKE_RATE * 0.7) * SHAKE_ANGLE * 0.5
		local worldTarget = CFrame.new(pos.X, groundY(character, root) + LIE_HEIGHT, pos.Z)
			* yawOnly(root.CFrame)
			* CFrame.Angles(wobble, 0, math.rad(90) + shake)
		local base = root.CFrame * joint.C0
		local lieCf = base:Inverse() * worldTarget
		transform = transform:Lerp(lieCf, state.lie)
	end
	joint.Transform = transform

	if knocked then
		if state.dizzy == nil or state.dizzy.Parent == nil then
			state.dizzy = makeDizzy(body)
		end
		local label = (state.dizzy :: BillboardGui):FindFirstChild("Text")
		if label and label:IsA("TextLabel") then
			label.Rotation = (state.knockTime * DIZZY_SPIN) % 360
		end
	else
		removeDizzy(state)
	end
end

local function step(dt: number)
	local localCharacter = Players.LocalPlayer and Players.LocalPlayer.Character
	local seen: { [Model]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and character.Parent then
			seen[character] = true
			local state = states[character]
			if state == nil then
				state = newState()
				states[character] = state
			end
			update(character, state, dt, localCharacter, player)
		end
	end
	for character, state in states do
		if not seen[character] then
			removeDizzy(state)
			removeNameTag(state)
			states[character] = nil
		end
	end
end

function CharacterFxController.start(_gui: Instance)
	RunService.RenderStepped:Connect(step)
end

return CharacterFxController
