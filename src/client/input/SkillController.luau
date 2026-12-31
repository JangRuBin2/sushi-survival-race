--!strict
-- 스킬 모드 입력과 "내 스킬" 표시 (m6-20). 맞았는지·쿨다운은 서버(SkillService)가 정해요.
--   입력: Q / 게임패드 ButtonR1 / 모바일 SkillButton. 누르는 순간 SkillInput 한 번.
--     관전 중 Q·R1은 관전 대상 바꾸기(SpectateController)라 보내지 않아요.
--   표시: 서버가 단 Player 속성 Skill이 있는 동안(소개부터) 화면 아래 가운데에 스킬 이름·키·남은 초.
--     휴대폰은 소개 때만 띄우고 달리는 동안에는 버튼이 대신해요. 통과·탈락하면 숨겨요.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SkillLogic = require(ReplicatedStorage.Shared.SkillLogic)
local TouchButtonFaceLogic = require(ReplicatedStorage.Shared.TouchButtonFaceLogic)
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)
local Loc = require(script.Parent.Parent.Loc)
local GamepadNav = require(script.Parent.Parent.ui.GamepadNav)
local Kit = require(script.Parent.Parent.ui.RoomUiKit)
local UiScaleController = require(script.Parent.Parent.ui.UiScaleController)
local RaceActionState = require(script.Parent.RaceActionState)
local SkillButton = require(script.Parent.SkillButton)

local SKILL_KEYS: { [Enum.KeyCode]: boolean } = {
	[Enum.KeyCode.Q] = true,
	[Enum.KeyCode.ButtonR1] = true,
}

local SkillController = {}

local localPlayer = Players.LocalPlayer
local skillInputEvent: RemoteEvent
local lastSent = -math.huge

local function mySkill(): SkillLogic.Kind?
	local value = localPlayer:GetAttribute(Attributes.Skill)
	return if SkillLogic.isKind(value) then value :: SkillLogic.Kind else nil
end

-- 남은 쿨다운(초, 0이면 준비됨)
local function remaining(): number
	local readyAt = localPlayer:GetAttribute(Attributes.SkillReadyAt)
	if type(readyAt) ~= "number" then
		return 0
	end
	return math.max(0, readyAt - Workspace:GetServerTimeNow())
end

local function nameOf(kind: SkillLogic.Kind): string
	return if kind == "Missile" then Loc.t("input.skill.missile.btn") else Loc.t("input.skill.soyBreath.btn")
end

local function press()
	-- 달리는 중(관전·부활 대기 아님)에만. 서버가 다시 봐요
	if mySkill() == nil or not RaceActionState.get() or remaining() > 0 then
		return
	end
	local now = os.clock()
	if now - lastSent < Config.Skill.InputMinInterval then
		return
	end
	lastSent = now
	skillInputEvent:FireServer()
end

function SkillController.start(gui: Instance)
	skillInputEvent = Remotes.event("SkillInput")

	UserInputService.InputBegan:Connect(function(inputObject: InputObject, gameProcessed: boolean)
		if gameProcessed or not SKILL_KEYS[inputObject.KeyCode] then
			return
		end
		press()
	end)

	local label = Kit.label({
		Name = "SkillLabel",
		Parent = gui,
		Visible = false,
		Text = "",
		TextSize = 18,
		TextColor3 = Kit.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(280, 38),
		BackgroundColor3 = Kit.Color.Panel,
		BackgroundTransparency = 0.1,
		ZIndex = 5,
	})
	Kit.corner(12).Parent = label
	UiScaleController.onChanged(function(m: UiLayout.Metrics)
		local size = UiLayout.textSize(18, m)
		label.TextSize = size
		label.Size = UDim2.fromOffset(size * 16, size + 20)
	end)

	local button = SkillButton.create(press)
	local ran = false -- 이번 라운드에 달린 적이 있음 (그 뒤 안 달리면 통과·탈락·부활 대기라 숨겨요)
	localPlayer:GetAttributeChangedSignal(Attributes.Skill):Connect(function()
		ran = false
	end)

	RunService.Heartbeat:Connect(function()
		local kind = mySkill()
		if kind == nil then
			label.Visible = false
			if button then
				button.update(nil, nil, 0)
			end
			return
		end
		local running = RaceActionState.get()
		ran = ran or running
		local name = nameOf(kind)
		local left = remaining()
		local seconds = TouchButtonFaceLogic.cooldownLabel(left)
		if button then
			local fraction = math.clamp(left / SkillLogic.cooldownOf(kind, Config.Skill), 0, 1)
			button.update(name, seconds, math.ceil(fraction * 50) / 50)
		end
		label.Visible = if button then not ran else (running or not ran)
		if not label.Visible then
			return
		end
		local text: string
		if seconds then
			text = Loc.t("hud.skill.cooldown", { skill = name, seconds = seconds })
		elseif button then
			text = Loc.t("hud.skill.mine", { skill = name })
		else
			text = Loc.t("hud.skill.readyKey", { skill = name, key = if GamepadNav.isGamepad() then "RB" else "Q" })
		end
		if label.Text ~= text then
			label.Text = text
		end
	end)
end

return SkillController
