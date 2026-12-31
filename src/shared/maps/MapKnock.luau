--!strict
-- 맵 장애물 넉백 한 번 (m6-18·m6-19가 같이 써요): 이동 감시 면제 → LinearVelocity 잠깐 → 넘어짐(PlatformStand).
-- 캐릭터 물리는 클라이언트가 맡아서 속도만 바꾸면 덮어써져요 → LinearVelocity를 붙여 그 클라이언트가 직접 계산하게 해요.
-- Roblox API는 함수 안에서만 써요 (Lune에서 require해도 안전).

local MapTypes = require(script.Parent.MapTypes)
local MoveExempt = require(script.Parent.Parent.MoveExempt)

local MapKnock = {}

local HOLD = 0.12

function MapKnock.bodyOf(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	if character == nil then
		return nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") then
		return root, humanoid
	end
	return nil, humanoid
end

-- velocity는 월드 방향
function MapKnock.apply(
	ctx: MapTypes.RoundContext,
	player: Player,
	root: BasePart,
	humanoid: Humanoid,
	velocity: Vector3,
	stun: number
)
	MoveExempt.mark(player.Character, stun + 0.7)
	humanoid.PlatformStand = true
	local attachment = root:FindFirstChild("RootAttachment") or root:FindFirstChildOfClass("Attachment")
	if attachment == nil then
		local created = Instance.new("Attachment")
		created.Name = "MapKnockAttachment"
		created.Parent = root
		ctx.cleanup:add(created)
		attachment = created
	end
	local push = Instance.new("LinearVelocity")
	push.Name = "MapKnockPush"
	push.Attachment0 = attachment :: Attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	push.VectorVelocity = velocity
	push.MaxForce = math.huge
	push.Parent = root
	root.AssemblyLinearVelocity = velocity
	ctx.cleanup:add(push)
	ctx.cleanup:add(task.delay(HOLD, function()
		push:Destroy()
	end))
	ctx.cleanup:add(task.delay(stun, function()
		-- 그 사이 통과·탈락했으면(탈락 고정은 PlatformStand를 켜 둬요) 손대지 않아요
		if ctx.isActive() and humanoid.Parent and table.find(ctx.getRacers(), player) and not root.Anchored then
			humanoid.PlatformStand = false
		end
	end))
end

return MapKnock
