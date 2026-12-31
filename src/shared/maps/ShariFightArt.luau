--!strict
-- "샤리싸움"(shari-fight, m6-19) 장식·색 (순수 데이터). 눈밭인 줄 알았는데 전부 밥이에요.

local Layout = require(script.Parent.ShariFightLayout)
local MapKitLogic = require(script.Parent.MapKitLogic)
local MapLighting = require(script.Parent.MapLighting)

type DecorSpec = MapKitLogic.DecorSpec
type Vec3 = MapKitLogic.Vec3
type RGB = MapKitLogic.RGB

local Art = {}

Art.BUDGET = "Extended" :: MapKitLogic.BudgetTier

local function c(r: number, g: number, b: number): RGB
	return { r = r, g = g, b = b }
end

local function v(x: number, y: number, z: number): Vec3
	return { x = x, y = y, z = z }
end

Art.COLORS = {
	rice = c(246, 244, 236),
	riceSide = c(230, 228, 220),
	riceShade = c(214, 216, 222),
	nori = c(34, 44, 36),
	soy = c(74, 36, 16),
	ume = c(206, 52, 62),
	gold = c(255, 200, 60),
	sesame = c(40, 34, 30),
	hp = c(110, 210, 90),
}

Art.LIGHTING = {
	ClockTime = 10.5,
	Brightness = 2.2,
	Ambient = c(120, 126, 144),
	OutdoorAmbient = c(150, 160, 182),
	EnvironmentDiffuseScale = 0.6,
	EnvironmentSpecularScale = 0.5,
	Atmosphere = {
		Density = 0.28,
		Offset = 0.15,
		Color = c(206, 218, 238),
		Decay = c(150, 164, 196),
		Glare = 0,
		Haze = 1.4,
	},
	ColorCorrection = { Brightness = 0, Contrast = 0.12, Saturation = 0.08, TintColor = c(250, 252, 255) },
	Bloom = { Intensity = 0.25, Size = 20, Threshold = 1.4 },
	SunRays = { Intensity = 0.02, Spread = 0.5 },
} :: MapLighting.LightingPreset

function Art.decor(): { DecorSpec }
	local C = Art.COLORS
	local list: { DecorSpec } = {}
	local function add(
		name: string,
		shape: MapKitLogic.Shape,
		size: Vec3,
		color: RGB,
		material: string,
		offset: Vec3,
		more: any?
	)
		local spec: any =
			{ name = name, shape = shape, size = size, color = color, material = material, offset = offset }
		if more then
			for key, value in more do
				spec[key] = value
			end
		end
		table.insert(list, spec)
	end
	-- 간장 호수
	add("SoyLake", "Cylinder", v(2, 460, 460), C.soy, "SmoothPlastic", v(0, Layout.LAKE_Y - 1, 0), {
		rotation = v(0, 0, 90),
		reflectance = 0.15,
		castShadow = false,
	})
	-- 옆면 아래쪽 김: 변마다 큰 한 장 + 모서리 한 장
	for i = 1, 3 do
		local edge = Layout.edgeAngle(i)
		local x, z = Layout.polar(Layout.INNER + Layout.CORNER_RADIUS + 0.1, edge)
		add("NoriSheet", "Block", v(Layout.EDGE * 0.62, 15, 0.5), C.nori, "Fabric", v(x, -17, z), {
			rotation = v(0, math.deg(edge), 0),
		})
		local corner = Layout.cornerAngle(i)
		local cx, cz = Layout.polar(Layout.CORNER_R, corner)
		add("NoriCorner", "Cylinder", v(9, 28.6, 28.6), C.nori, "Fabric", v(cx, -21, cz), { rotation = v(0, 0, 90) })
	end
	-- 요새 위 밥알 벽돌, 눈사람 얼굴
	for _, cover in Layout.COVERS do
		local s, k = math.sin(cover.yaw), math.cos(cover.yaw)
		local function at(lx: number, y: number, lz: number): Vec3
			return v(cover.x + lx * k + lz * s, y, cover.z - lx * s + lz * k)
		end
		if string.sub(cover.name, 1, 4) == "Fort" then
			for i = 1, 6 do
				local lx = -cover.width / 2 + (i - 0.5) * cover.width / 6
				add(
					"FortBrick",
					"Ball",
					v(2.5, 2.5, 2.5),
					if i % 2 == 0 then C.rice else C.riceShade,
					"Sand",
					at(lx, cover.height + 0.2, 0)
				)
			end
		else
			-- 가운데를 보는 얼굴 (로컬 +Z = 무대 가운데)
			add("Belly", "Ball", v(6, 6, 6), C.rice, "Sand", at(0, 2.4, 0))
			add("SnowHead", "Ball", v(4.4, 4.4, 4.4), C.rice, "Sand", at(0, 6.6, 0))
			for _, side in { -1, 1 } do
				add("SesameEye", "Ball", v(0.6, 0.6, 0.6), C.sesame, "SmoothPlastic", at(side * 0.8, 7.2, 2))
			end
			add("UmeNose", "Ball", v(0.9, 0.9, 0.9), C.ume, "SmoothPlastic", at(0, 6.6, 2.3))
			add("NoriScarf", "Cylinder", v(0.9, 4.2, 4.2), C.nori, "Fabric", at(0, 4.7, 0), { rotation = v(0, 0, 90) })
		end
	end
	-- 바닥에 흩어진 밥알 (납작, 걸려 보이지 않게)
	for i = 1, 90 do
		local a = i * 2.39996
		local r = 4 + math.sqrt(i / 90) * 40
		local x, z = Layout.polar(r, a)
		if Layout.onStage(x, z, 2) then
			add(
				"Grain",
				"Block",
				v(1.5, 0.14, 0.7),
				if i % 3 == 0 then C.riceShade else C.riceSide,
				"SmoothPlastic",
				v(x, 0.05, z),
				{
					rotation = v(0, (i * 47) % 180, 0),
					castShadow = false,
				}
			)
		end
	end
	-- 멀리 있는 주먹밥 산 (아래 김)
	for i = 0, 8 do
		local a = i / 9 * 2 * math.pi + 0.2
		local r = 130 + (i * 29) % 40
		local x, z = Layout.polar(r, a)
		local size = 58 + (i * 17) % 26
		add(
			"Mountain",
			"Ball",
			v(size, size, size),
			C.rice,
			"Sand",
			v(x, Layout.LAKE_Y + size * 0.22, z),
			{ castShadow = false }
		)
		add(
			"MountainTop",
			"Ball",
			v(size * 0.62, size * 0.62, size * 0.62),
			C.rice,
			"Sand",
			v(x, Layout.LAKE_Y + size * 0.58, z),
			{
				castShadow = false,
			}
		)
		-- 김은 둥근 면을 따라 좁은 세 장으로 (한 장이면 모서리가 떠 보여요)
		for k = -1, 1 do
			local turn = a + math.pi + k * math.rad(17)
			local ox, oz = Layout.polar(size * 0.485, turn)
			add(
				"MountainNori",
				"Block",
				v(size * 0.16, size * 0.36, 1.5),
				C.nori,
				"Fabric",
				v(x + ox, Layout.LAKE_Y + size * 0.16, z + oz),
				{
					rotation = v(0, math.deg(turn), 0),
					castShadow = false,
				}
			)
		end
	end
	-- 천천히 떠 있는 밥알 눈
	for i = 1, 60 do
		local a = i * 2.39996
		local x, z = Layout.polar(10 + math.sqrt(i / 60) * 60, a)
		add("RiceFlake", "Block", v(0.9, 0.5, 0.5), C.rice, "SmoothPlastic", v(x, 14 + (i * 7) % 26, z), {
			rotation = v((i * 31) % 90, (i * 53) % 180, 0),
			anim = { kind = "Bob", period = 4 + (i % 5) * 0.5, amount = 2.5 },
			castShadow = false,
		})
	end
	return list
end

function Art.introCamera(): { { pos: Vec3, lookAt: Vec3 } }
	return {
		{ pos = v(-60, 46, 70), lookAt = v(0, -6, 0) },
		{ pos = v(52, 6, 52), lookAt = v(0, -8, 0) },
		{ pos = v(0, 24, 44), lookAt = v(0, 0, -6) },
	}
end

return Art
