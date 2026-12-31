--!strict
-- m6-17 맵 바닥 텍스처 (docs/specs/m6-17-map-textures.md)

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Shims = require("../tools/render/Shims")
local Test = require("./lib/Test")

local Shared = Shims.root("src/shared")
local MapTextures = Shims.require(Shared.maps.MapTextures)
local Maps = Shims.require(Shared.maps)

return function(t: Test.Test)
	t.test("AC1: 규칙의 그림은 모두 IDS와 파일에 있어요", function()
		for id, rules in MapTextures.RULES do
			t.ok(Maps.get(id) ~= nil, `{id} is a map`)
			for _, rule in rules do
				t.ok(MapTextures.IDS[rule.texture] ~= nil, `{rule.texture} has an id slot`)
				t.ok(rule.studs > 0, "studs")
			end
		end
		for key, id in MapTextures.IDS do
			t.ok(fs.isFile(`assets/map-textures/{key}.jpg`), `{key}.jpg exists`)
			t.ok(id == "" or string.match(id, "^rbxassetid://%d+$") ~= nil, `{key} id shape`)
		end
	end)

	t.test(
		"AC2: 규칙마다 실제 맵에 맞는 파츠가 있고, id가 있을 때만 윗면에 붙어요",
		function()
			local saved = table.clone(MapTextures.IDS)
			for id, rules in MapTextures.RULES do
				local model = Maps.get(id).build(roblox.CFrame.new(0, 0, 0))
				local before = #model:GetDescendants()
				for key in MapTextures.IDS do
					MapTextures.IDS[key] = ""
				end
				t.eq(MapTextures.apply(model, id), 0, `{id}: nothing without ids`)
				t.eq(#model:GetDescendants(), before)
				for key in MapTextures.IDS do
					MapTextures.IDS[key] = `rbxassetid://1{#key}`
				end
				local count = MapTextures.apply(model, id)
				t.ok(count > 0, `{id}: {count}`)
				t.eq(#model:GetDescendants(), before + count)
				for _, rule in rules do
					local hit = false
					for _, d in model:GetDescendants() do
						if
							d:IsA("Texture")
							and d.Name == "FloorTexture"
							and MapTextures.ruleFor(id, d.Parent.Name) == rule
						then
							hit = true
							t.ok(d.Parent.CFrame.UpVector.Y > 0.7, `{id} {d.Parent.Name}: Top face is up`)
						end
					end
					t.ok(hit, `{id}: {rule.pattern} matches a part`)
				end
			end
			for key, value in saved do
				MapTextures.IDS[key] = value
			end
		end
	)

	t.test("AC3: 서버가 맵을 지은 직후 붙여요", function()
		local src = fs.readFile("src/server/RoundService.luau")
		t.ok(string.find(src, "MapTextures.apply(model, map.id)", 1, true) ~= nil)
	end)
end
