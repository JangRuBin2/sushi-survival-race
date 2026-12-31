--!strict
-- "체크포인트!" 알림 (m6-16): 새 체크포인트가 인정되면 화면 위쪽에 잠깐 떴다 사라져요. 내 화면에만 보여요.
-- 서버 RoundService가 다는 Player 속성 Attributes.Checkpoint만 봐요 (표시용, 판정에는 안 씀).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)
local Loc = require(script.Parent.Parent.Loc)
local Kit = require(script.Parent.RoomUiKit)
local UiScaleController = require(script.Parent.UiScaleController)

local CheckpointBanner = {}

local SHOW_TIME = 1.5

function CheckpointBanner.start(parent: Instance)
	local player = Players.LocalPlayer
	local label = Kit.label({
		Name = "CheckpointBanner",
		Parent = parent,
		Visible = false,
		Text = "",
		TextSize = 24,
		TextColor3 = Kit.Color.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.24),
		Size = UDim2.fromOffset(240, 44),
		BackgroundColor3 = Kit.Color.Panel,
		BackgroundTransparency = 0.1,
		ZIndex = 20,
	})
	Kit.corner(14).Parent = label

	local function applyLayout(m: UiLayout.Metrics)
		local size = UiLayout.textSize(24, m)
		label.TextSize = size
		label.Size = UDim2.fromOffset(size * 10, size + 20)
	end
	applyLayout(UiScaleController.metrics())
	UiScaleController.onChanged(applyLayout)

	local shownAt = 0
	player:GetAttributeChangedSignal(Attributes.Checkpoint):Connect(function()
		if player:GetAttribute(Attributes.Checkpoint) == nil then
			label.Visible = false
			return
		end
		local now = os.clock()
		shownAt = now
		label.Text = Loc.t("hud.checkpoint")
		label.Visible = true
		task.delay(SHOW_TIME, function()
			if shownAt == now then
				label.Visible = false
			end
		end)
	end)
end

return CheckpointBanner
