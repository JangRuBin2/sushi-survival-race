--!strict
-- 스킬 연출 (m6-20). 서버 SkillFx를 받아 그려요 — 판정은 이미 서버(SkillService)가 해요.
--   Missile     김말이 롤이 서버와 같은 속도로 곧게 날아가요. MissileEnd가 오거나 사거리만큼 날면 터져요.
--   SoyBreath   쓴 사람 앞으로 간장 방울을 부채꼴로 뿜어요. 넘어지면 끊겨요.
-- 파츠는 모두 이 클라이언트에만 있는 Anchored·충돌 없음이에요.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local Sfx = require(script.Parent.Parent.Sfx)

local NORI = Color3.fromRGB(34, 44, 36)
local RICE = Color3.fromRGB(246, 244, 236)
local SALMON = Color3.fromRGB(255, 140, 100)
local SOY = Color3.fromRGB(84, 40, 16)
local SMOKE = Color3.fromRGB(235, 235, 235)

type Flying = {
	folder: Folder,
	parts: { { part: BasePart, offset: CFrame } },
	from: Vector3,
	direction: Vector3,
	startedAt: number,
}

local SkillFxController = {}

local root: Folder
local flying: { [number]: Flying } = {}

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

local function emitter(parent: Instance, color: Color3, size: number, lifetime: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(1, size) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(lifetime * 0.7, lifetime)
	e.Parent = parent
	return e
end

local function burst(at: Vector3)
	local holder = part(root, { Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(at) })
	for _, color in { RICE, SMOKE, SALMON } do
		local e = emitter(holder, color, 1.6, 0.6)
		e.Speed = NumberRange.new(10, 18)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Drag = 4
		e.Rate = 0
		e:Emit(10)
	end
	task.delay(1, function()
		holder:Destroy()
	end)
end

local function finish(id: number, at: Vector3)
	local f = flying[id]
	if f == nil then
		return
	end
	flying[id] = nil
	f.folder:Destroy()
	burst(at)
end

local function launch(info: Types.SkillFxInfo)
	local folder = Instance.new("Folder")
	folder.Name = "Missile"
	folder.Parent = root
	-- 원기둥 축은 X라서 진행 방향(-Z)으로 돌려요: 김 → 밥 → 연어 심
	local turn = CFrame.Angles(0, math.rad(90), 0)
	local parts: { { part: BasePart, offset: CFrame } } = {}
	local function roll(length: number, diameter: number, color: Color3)
		local p: BasePart = part(folder, {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(length, diameter, diameter),
			Color = color,
		})
		table.insert(parts, { part = p, offset = turn })
	end
	roll(3, 1.8, NORI)
	roll(3.1, 1.5, RICE)
	roll(3.2, 0.7, SALMON)
	local smoke = emitter(parts[1].part, SMOKE, 1.4, 0.5)
	smoke.Rate = 40
	smoke.Speed = NumberRange.new(0, 1)
	flying[info.id] = {
		folder = folder,
		parts = parts,
		from = info.position,
		direction = info.direction,
		startedAt = os.clock(),
	}
end

local function breathe(info: Types.SkillFxInfo)
	local holder = part(root, { Size = Vector3.one * 0.2, Transparency = 1 })
	local cfg = Config.Skill
	local lifetime = 0.45
	local soy = emitter(holder, SOY, 2.4, lifetime)
	soy.EmissionDirection = Enum.NormalId.Front
	soy.SpreadAngle = Vector2.new(cfg.BreathHalfAngle, 8)
	soy.Speed = NumberRange.new(cfg.BreathRange / lifetime * 0.8, cfg.BreathRange / lifetime)
	soy.Rate = 140
	local startedAt = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local player = Players:GetPlayerByUserId(info.owner)
		local character = player and player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local body = character and character:FindFirstChild("HumanoidRootPart")
		if
			os.clock() - startedAt >= cfg.BreathDuration
			or humanoid == nil
			or humanoid.PlatformStand
			or body == nil
			or not body:IsA("BasePart")
		then
			connection:Disconnect()
			soy.Enabled = false
			task.delay(lifetime, function()
				holder:Destroy()
			end)
			return
		end
		holder.CFrame = body.CFrame * CFrame.new(0, 0, -1.5)
	end)
end

local function play(info: Types.SkillFxInfo)
	if type(info) ~= "table" or typeof(info.position) ~= "Vector3" or typeof(info.direction) ~= "Vector3" then
		return
	end
	if info.kind == "MissileEnd" then
		finish(info.id, info.position)
		return
	end
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - info.position).Magnitude > Config.Skill.FxMaxDistance then
		return
	end
	Sfx.play("Attack", info.position)
	if info.kind == "Missile" then
		launch(info)
	elseif info.kind == "SoyBreath" then
		breathe(info)
	end
end

function SkillFxController.start(_gui: Instance)
	root = Instance.new("Folder")
	root.Name = "SkillFx"
	root.Parent = Workspace
	Remotes.event("SkillFx").OnClientEvent:Connect(play)
	RunService.RenderStepped:Connect(function()
		for id, f in table.clone(flying) do
			local travelled = (os.clock() - f.startedAt) * Config.Skill.MissileSpeed
			local at = f.from + f.direction * math.min(travelled, Config.Skill.MissileRange)
			-- 서버가 끝을 알려 주지 않으면(끊김) 사거리 끝에서 스스로 끝내요
			if travelled > Config.Skill.MissileRange * 1.2 then
				finish(id, at)
				continue
			end
			local frame = CFrame.lookAt(at, at + f.direction)
			for _, item in f.parts do
				item.part.CFrame = frame * item.offset
			end
		end
	end)
end

return SkillFxController
