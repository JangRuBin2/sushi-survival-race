--!strict
-- 모바일 스킬 버튼 (m6-20). 스킬 모드 라운드에서 내가 달리는 동안만 보여요 (RaceActionState).
-- 자리는 순수 UiLayout.skillButton: 다른 네 버튼(편집한 배치 포함) 옆 빈 자리. 버튼 위치 편집에는 나오지 않아요.
--   SkillButton.create(onPress) -> { update(text?, seconds?, fraction) }?    터치 기기가 아니면 nil
--     text = nil이면 스킬 없음(숨김). seconds가 있으면 덮개(fraction) + 남은 초

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local UiLayout = require(ReplicatedStorage.Shared.UiLayout)
local Loc = require(script.Parent.Parent.Loc)
local RaceActionState = require(script.Parent.RaceActionState)
local TouchButtonFace = require(script.Parent.TouchButtonFace)
local TouchLayoutController = require(script.Parent.TouchLayoutController)

export type SkillButton = {
	update: (text: string?, seconds: number?, fraction: number) -> (),
}

local PLACE_INTERVAL = 0.5 -- 점프 버튼이 늦게 생기거나 옮겨질 수 있어 가끔 다시 재요

local SkillButton = {}

function SkillButton.create(onPress: () -> ()): SkillButton?
	if not UserInputService.TouchEnabled then
		return nil
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "SkillGui"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 1
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen:SetAttribute(Attributes.NoClickSfx, true) -- 조작 버튼이라 클릭음 없음
	local face = TouchButtonFace.create("SkillButton", screen)
	local button = face.button
	button.Visible = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local placedAt = -math.huge
	local shownText: string? = nil

	local function place()
		local view = TouchLayoutController.screen()
		if view == nil then
			return
		end
		local buttons = TouchLayoutController.current() or TouchLayoutController.defaultButtons()
		local rect = UiLayout.skillButton(view.width, view.height, buttons)
		button.Position, button.Size = TouchLayoutController.place(screen, rect)
	end
	TouchLayoutController.changed(place)

	button.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if button.Visible and (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1) then
			onPress()
		end
	end)

	return {
		update = function(text: string?, seconds: number?, fraction: number)
			local visible = text ~= nil and RaceActionState.get() and not TouchLayoutController.isEditing()
			if visible and os.clock() - placedAt > PLACE_INTERVAL then
				placedAt = os.clock()
				place()
			end
			button.Visible = visible
			if text == nil then
				return
			end
			if text ~= shownText then
				shownText = text
				face.setIcon("skill", text)
			end
			if seconds then
				face.setCooldown(fraction, Loc.t("input.skill.cooldown", { seconds = seconds }))
			else
				face.setCooldown(0, nil)
			end
		end,
	}
end

return SkillButton
