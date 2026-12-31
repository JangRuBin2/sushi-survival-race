--!strict
-- 맵 바닥 텍스처 (m6-17): 스팀판 그림(assets/map-textures/*.jpg)을 이름으로 고른 바닥 윗면에 깔아요. 보이기만 해요.
-- 켜는 법: 그림을 Roblox에 올리고(Creator Hub → 개발 아이템 → 이미지) 받은 id를 아래 IDS에 "rbxassetid://숫자"로 넣어요.
--          비어 있는 그림은 건너뛰어요 = 지금 모습 그대로.
--   MapTextures.apply(model, mapId)   RoundService가 맵을 지은 직후 불러요. 붙인 개수를 돌려줘요
--   MapTextures.ruleFor(mapId, name)  파츠 이름 → 규칙 (없으면 nil)
-- 윗면이 평평한 상자(Block)만 써요. 쐐기·원통은 윗면이 다른 면이라 뺐어요.

local MapTextures = {}

export type Rule = {
	pattern: string, -- 파츠 이름 전체와 맞는 Lua 패턴
	texture: string, -- IDS의 키 = 그림 파일 이름
	studs: number, -- 그림 한 장이 덮는 크기
	tint: Color3?, -- 곱하는 색 (없으면 그대로)
}

local IDS: { [string]: string } = {
	asteroid_rock = "",
	bridge_planks = "",
	celadon_glaze = "",
	counter_top = "",
	foam = "",
	frosted_glass = "",
	macaron_shell = "",
	menma_wood = "",
	mossy_stone = "",
	nori_sheet = "",
	rice_cracker = "",
	rice_snow = "",
	rice_surface = "",
	sand = "",
	station_panel = "",
	steel_brushed = "",
	stone_path = "",
	tobiko = "",
	vinyl_stars = "",
	vinyl_white = "",
	wasabi_paste = "",
	whipped_cream = "",
	wood_crate = "",
	wood_deck = "",
}
MapTextures.IDS = IDS

local RULES: { [string]: { Rule } } = {
	["soy-swamp"] = {
		{ pattern = "Floor", texture = "rice_cracker", studs = 14 },
		{ pattern = "TobikoSlope%d+", texture = "tobiko", studs = 10 },
		{ pattern = "SlopeBase", texture = "nori_sheet", studs = 14 },
		{ pattern = "Slope2Base", texture = "nori_sheet", studs = 14 },
		{ pattern = "Mountain2?Base", texture = "nori_sheet", studs = 14 },
		{ pattern = "MountainBody%d*", texture = "wasabi_paste", studs = 14 },
	},
	["ramen-rapids"] = {
		{ pattern = "LandingRaft", texture = "nori_sheet", studs = 12 },
		{ pattern = "ChopRaft", texture = "menma_wood", studs = 12 },
	},
	["dessert-fridge"] = {
		{ pattern = "FreezerFloor%d*", texture = "frosted_glass", studs = 16 },
		{ pattern = "IceTray%d*", texture = "frosted_glass", studs = 16 },
		{ pattern = "FanShelf", texture = "frosted_glass", studs = 16 },
		{ pattern = "ScoopFloor", texture = "whipped_cream", studs = 16 },
		{ pattern = "ScoopLanding", texture = "macaron_shell", studs = 12 },
		{ pattern = "Landing", texture = "macaron_shell", studs = 12 },
	},
	["bouncy-castle-maze"] = {
		{ pattern = "FloorBounce%a*%d*", texture = "vinyl_stars", studs = 14 },
		{ pattern = "FloorStart", texture = "vinyl_white", studs = 10 },
		{ pattern = "FloorExit", texture = "vinyl_white", studs = 10 },
		{ pattern = "FloorFinish", texture = "vinyl_white", studs = 10 },
	},
	["lantern-bridge"] = {
		{ pattern = "Rest%dFloor", texture = "mossy_stone", studs = 10 },
		{ pattern = "StreamBank%a+", texture = "mossy_stone", studs = 10 },
		{ pattern = "FinishFloor", texture = "bridge_planks", studs = 10 },
	},
	["dish-sink"] = {
		{ pattern = "Partition", texture = "steel_brushed", studs = 12 },
		{ pattern = "Corridor", texture = "steel_brushed", studs = 12 },
		{ pattern = "StartCounter", texture = "counter_top", studs = 12 },
	},
	["space-conveyor"] = {
		{ pattern = "MeteorField", texture = "asteroid_rock", studs = 20 },
		{ pattern = "LandingPad", texture = "station_panel", studs = 14 },
		{ pattern = "LaunchPad", texture = "station_panel", studs = 14 },
	},
	["rice-cooker"] = {
		{ pattern = "Rice%d_%d+", texture = "rice_surface", studs = 10 },
	},
	["fish-market"] = {
		{ pattern = "R%dC%d+", texture = "wood_crate", studs = 12 },
	},
	["tea-garden"] = {
		{ pattern = "Slab", texture = "stone_path", studs = 14 },
	},
	["shari-fight"] = {
		{ pattern = "Stage%d", texture = "rice_snow", studs = 12 },
	},
	["surf-race"] = {
		{ pattern = "StartBeach", texture = "sand", studs = 16 },
		{ pattern = "SandIsland%d", texture = "sand", studs = 16 },
		{ pattern = "FinishBeach", texture = "sand", studs = 16 },
		{ pattern = "SurfLane", texture = "foam", studs = 18 },
		{ pattern = "OrcaBay", texture = "foam", studs = 18 },
		{ pattern = "MarlinStrait", texture = "foam", studs = 18 },
		{ pattern = "Swell%d", texture = "foam", studs = 18 },
		{ pattern = "Whirl%d+", texture = "foam", studs = 18 },
	},
	["onsen-claw"] = {
		{ pattern = "Plank%d+", texture = "wood_deck", studs = 12 },
	},
}
MapTextures.RULES = RULES

function MapTextures.ruleFor(mapId: string, name: string): Rule?
	local rules = RULES[mapId]
	if rules then
		for _, rule in rules do
			if string.match(name, `^{rule.pattern}$`) then
				return rule
			end
		end
	end
	return nil
end

local function isFlatBox(part: Instance): boolean
	return part:IsA("Part") and part.Shape == Enum.PartType.Block
end

function MapTextures.apply(model: Instance, mapId: string): number
	if RULES[mapId] == nil then
		return 0
	end
	local count = 0
	for _, part in model:GetDescendants() do
		if not isFlatBox(part) then
			continue
		end
		local rule = MapTextures.ruleFor(mapId, part.Name)
		local id = if rule then IDS[rule.texture] else nil
		if rule and id and id ~= "" then
			local texture = Instance.new("Texture")
			texture.Name = "FloorTexture"
			texture.Texture = id
			texture.Face = Enum.NormalId.Top
			texture.StudsPerTileU = rule.studs
			texture.StudsPerTileV = rule.studs
			if rule.tint then
				texture.Color3 = rule.tint
			end
			texture.Parent = part
			count += 1
		end
	end
	return count
end

return MapTextures
