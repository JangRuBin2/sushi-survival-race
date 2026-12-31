--!strict
-- "파도타기"(surf-race, m6-18) 장식·색 (순수 데이터). 판정과 무관해요.
--   decor() 바다·야자수 섬·부표·구름·물가 거품·고래 얼굴 / wave()·orca()·marlin() 움직이는 장애물 모양 (앞 = -Z)

local Layout = require(script.Parent.SurfRaceLayout)
local MapKitLogic = require(script.Parent.MapKitLogic)
local MapLighting = require(script.Parent.MapLighting)

type DecorSpec = MapKitLogic.DecorSpec
type Vec3 = MapKitLogic.Vec3
type RGB = MapKitLogic.RGB

export type Shape = {
	name: string,
	kind: string, -- Block | Ball | Cylinder | Wedge
	size: { number },
	at: { number },
	rotation: { number }?,
	color: RGB,
}

local Art = {}

Art.BUDGET = "Extended" :: MapKitLogic.BudgetTier

local function c(r: number, g: number, b: number): RGB
	return { r = r, g = g, b = b }
end

local function v(x: number, y: number, z: number): Vec3
	return { x = x, y = y, z = z }
end

Art.COLORS = {
	sand = c(244, 212, 150),
	lane = c(120, 220, 232),
	swell = c(92, 200, 222),
	whirl = c(70, 176, 212),
	sea = c(34, 126, 176),
	foam = c(246, 254, 255),
	whale = c(44, 74, 140),
	wave = c(60, 170, 214),
	orca = c(26, 28, 36),
	white = c(248, 248, 244),
	marlin = c(46, 74, 150),
	silver = c(220, 230, 240),
	pink = c(236, 120, 140),
	throat = c(120, 28, 44),
}
Art.BOARD_COLORS =
	{ c(250, 128, 82), c(248, 208, 72), c(196, 40, 52), c(120, 200, 90), c(86, 156, 236), c(240, 140, 190) }

Art.LIGHTING = {
	ClockTime = 13.5,
	Brightness = 2.6,
	Ambient = c(120, 140, 150),
	OutdoorAmbient = c(150, 172, 184),
	EnvironmentDiffuseScale = 0.7,
	EnvironmentSpecularScale = 0.7,
	Atmosphere = {
		Density = 0.24,
		Offset = 0.2,
		Color = c(190, 226, 246),
		Decay = c(120, 180, 214),
		Glare = 0.2,
		Haze = 1.2,
	},
	ColorCorrection = { Brightness = 0.02, Contrast = 0.1, Saturation = 0.16, TintColor = c(255, 252, 244) },
	Bloom = { Intensity = 0.35, Size = 24, Threshold = 1.2 },
	SunRays = { Intensity = 0.05, Spread = 0.6 },
} :: MapLighting.LightingPreset

function Art.wave(): { Shape }
	local C = Art.COLORS
	local width = Layout.SURF.width
	local list: { Shape } = {
		{ name = "Water", kind = "Cylinder", size = { width, 3, 3 }, at = { 0, 0.4, 0 }, color = C.wave },
	}
	for i = 1, 9 do
		local x = -width / 2 + (i - 0.5) * width / 9
		table.insert(
			list,
			{ name = "Crest", kind = "Ball", size = { 1.9, 1.9, 1.9 }, at = { x, 1.5, 0.7 }, color = C.foam }
		)
	end
	return list
end

function Art.orca(): { Shape }
	local C = Art.COLORS
	return {
		{ name = "Body", kind = "Ball", size = { 5.4, 5.4, 5.4 }, at = { 0, -0.4, 0 }, color = C.orca },
		{ name = "Head", kind = "Ball", size = { 4.6, 4.6, 4.6 }, at = { 0, -0.2, -2.6 }, color = C.orca },
		{ name = "Rear", kind = "Ball", size = { 3.8, 3.8, 3.8 }, at = { 0, -0.3, 3 }, color = C.orca },
		{ name = "Tail", kind = "Block", size = { 4.6, 0.4, 1.6 }, at = { 0, 0.5, 5.6 }, color = C.orca },
		{ name = "Fin", kind = "Wedge", size = { 0.5, 3, 2.4 }, at = { 0, 3.3, 0.6 }, color = C.orca },
		{ name = "Mouth", kind = "Block", size = { 3, 0.7, 1.6 }, at = { 0, 0.1, -4.2 }, color = C.pink },
		{ name = "PatchL", kind = "Ball", size = { 1.3, 1.3, 1.3 }, at = { -1.6, 1.1, -3.4 }, color = C.white },
		{ name = "PatchR", kind = "Ball", size = { 1.3, 1.3, 1.3 }, at = { 1.6, 1.1, -3.4 }, color = C.white },
		{ name = "FoamL", kind = "Ball", size = { 1.6, 1.6, 1.6 }, at = { -2.6, 0, 1.6 }, color = C.foam },
		{ name = "FoamR", kind = "Ball", size = { 1.6, 1.6, 1.6 }, at = { 2.6, 0, 1.6 }, color = C.foam },
	}
end

function Art.marlin(): { Shape }
	local C = Art.COLORS
	return {
		{
			name = "Body",
			kind = "Cylinder",
			size = { 6, 2, 2 },
			at = { 0, 0, 0 },
			rotation = { 0, 90, 0 },
			color = C.marlin,
		},
		{
			name = "Belly",
			kind = "Cylinder",
			size = { 5.4, 1.6, 1.6 },
			at = { 0, -0.35, 0 },
			rotation = { 0, 90, 0 },
			color = C.silver,
		},
		{ name = "Head", kind = "Ball", size = { 2, 2, 2 }, at = { 0, 0, -3 }, color = C.marlin },
		{
			name = "Bill",
			kind = "Cylinder",
			size = { 3.4, 0.35, 0.35 },
			at = { 0, 0.1, -5.4 },
			rotation = { 0, 90, 0 },
			color = C.silver,
		},
		{ name = "Sail", kind = "Wedge", size = { 0.25, 1.8, 3.6 }, at = { 0, 1.7, -0.4 }, color = C.marlin },
		{ name = "Tail", kind = "Block", size = { 0.25, 3, 0.9 }, at = { 0, 0, 3.6 }, color = C.marlin },
	}
end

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

	-- 바다: 소용돌이 구멍을 덮지 않게 네 장으로
	local sea = { minX = -240, maxX = 240, front = 120, back = -640 }
	local hole = { half = 30, front = Layout.POOL_Z + 30, back = Layout.POOL_Z - 30 }
	local function seaRect(x0: number, x1: number, z0: number, z1: number)
		add(
			"Sea",
			"Block",
			v(x1 - x0, 1, z1 - z0),
			C.sea,
			"SmoothPlastic",
			v((x0 + x1) / 2, Layout.SEA_Y - 0.5, (z0 + z1) / 2),
			{
				reflectance = 0.12,
				castShadow = false,
			}
		)
	end
	seaRect(sea.minX, sea.maxX, hole.front, sea.front)
	seaRect(sea.minX, sea.maxX, sea.back, hole.back)
	seaRect(sea.minX, -hole.half, hole.back, hole.front)
	seaRect(hole.half, sea.maxX, hole.back, hole.front)

	-- 물가 거품
	local function foamLine(front: number, back: number, width: number)
		local count = math.floor((front - back) / 5)
		for i = 1, count do
			local z = front - (i - 0.5) * (front - back) / count
			for _, side in { -1, 1 } do
				local size = 1.5 + 0.7 * math.abs(math.sin(i * 1.7 + side))
				add(
					"Foam",
					"Ball",
					v(size, size, size),
					C.foam,
					"SmoothPlastic",
					v(side * (width / 2 + 0.3), -0.7, z),
					{
						castShadow = false,
					}
				)
			end
		end
	end
	for _, water in Layout.WATER do
		foamLine(water.zone.front, water.zone.back, water.zone.width)
	end
	for i = 1, 40 do
		local a = i / 40 * 2 * math.pi
		local r = Layout.POOL_RADIUS + 0.8
		add(
			"RimFoam",
			"Ball",
			v(2.2, 2.2, 2.2),
			C.foam,
			"SmoothPlastic",
			v(math.cos(a) * r, -0.9, Layout.POOL_Z + math.sin(a) * r),
			{
				castShadow = false,
			}
		)
	end
	-- 소용돌이 나선 거품 (얇은 판)
	for arm = 0, 3 do
		for i = 0, 11 do
			local u = i / 11
			local r = 37 - u * 26
			local a = arm * math.pi / 2 + u * 2.4
			add(
				"SwirlFoam",
				"Block",
				v(3.2 - u * 1.4, 0.06, 0.9),
				C.foam,
				"SmoothPlastic",
				v(math.cos(a) * r, 0.05, Layout.POOL_Z + math.sin(a) * r),
				{
					rotation = v(0, -math.deg(a) + 70, 0),
					castShadow = false,
				}
			)
		end
	end

	-- 고래: 입속(구멍 아래)과 얼굴 장식 (부딪히는 머리는 판정 파츠 WhaleHead)
	add(
		"Throat",
		"Cylinder",
		v(2, 26, 26),
		C.throat,
		"SmoothPlastic",
		v(0, -13, Layout.POOL_Z),
		{ rotation = v(0, 0, 90) }
	)
	add("Tongue", "Ball", v(9, 9, 9), C.pink, "SmoothPlastic", v(0, -14, Layout.POOL_Z - 3))
	for i = 1, 12 do
		local a = i / 12 * 2 * math.pi
		add(
			"Lip",
			"Ball",
			v(4.4, 4.4, 4.4),
			C.whale,
			"SmoothPlastic",
			v(math.cos(a) * 9.6, -2.6, Layout.POOL_Z + math.sin(a) * 9.6)
		)
	end
	local head = Layout.WHALE_HEAD
	add("Skull", "Ball", v(17, 17, 17), C.whale, "SmoothPlastic", v(0, head.height - 5, head.z - 1))
	for i = 1, 8 do
		local x = -8 + (i - 0.5) * 2
		add(
			"Baleen",
			"Block",
			v(1.2, 4.5, 0.4),
			c(246, 238, 214),
			"SmoothPlastic",
			v(x, 3.4, head.z + head.depth / 2 + 0.3)
		)
	end
	for _, side in { -1, 1 } do
		add("WhaleEye", "Ball", v(3.2, 3.2, 3.2), C.white, "SmoothPlastic", v(side * 9.4, 8.6, head.z + 3.6))
		add("WhalePupil", "Ball", v(1.8, 1.8, 1.8), C.orca, "SmoothPlastic", v(side * 10, 8.6, head.z + 4.8))
	end
	for i = 1, 5 do
		local size = 1.6 + i * 0.7
		add("Spout", "Ball", v(size, size, size), C.foam, "SmoothPlastic", v(0, head.height + 2 + i * 2, head.z - 1), {
			anim = { kind = "Bob", period = 2 + i * 0.2, amount = 0.5 },
		})
	end

	-- 출발·결승 아치
	for _, z in { Layout.START.front - 1, Layout.FINISH_LINE_Z } do
		for _, side in { -1, 1 } do
			add(
				"ArchPole",
				"Cylinder",
				v(14, 1.2, 1.2),
				c(150, 104, 64),
				"Wood",
				v(side * 14, 7, z),
				{ rotation = v(0, 0, 90) }
			)
		end
		add("ArchBoard", "Block", v(30, 3.2, 1), c(250, 128, 82), "SmoothPlastic", v(0, 13.4, z))
	end

	-- 야자수 섬
	local trunk, leaf = c(158, 112, 70), c(78, 178, 84)
	for i = 0, 8 do
		local side = if i % 2 == 0 then -1 else 1
		local x = side * (72 + (i * 37) % 40)
		local z = 0 - i * 60
		add("Island", "Cylinder", v(4, 44, 44), C.sand, "Sand", v(x, Layout.SEA_Y, z), { rotation = v(0, 0, 90) })
		for k = 0, 3 do
			add(
				"Trunk",
				"Cylinder",
				v(5, 1.8 - k * 0.2, 1.8 - k * 0.2),
				trunk,
				"Wood",
				v(x + k * 0.8, k * 4.4 + 1.5, z),
				{
					rotation = v(0, 0, 80),
				}
			)
		end
		for k = 0, 5 do
			local a = k * 60
			local rad = math.rad(a)
			add(
				"Leaf",
				"Block",
				v(9, 0.4, 2.6),
				leaf,
				"SmoothPlastic",
				v(x + 3 + math.cos(rad) * 4, 17.4, z - math.sin(rad) * 4),
				{
					rotation = v(0, a, -18),
					anim = { kind = "Sway", period = 4 + i * 0.2, amount = 3 },
				}
			)
		end
	end
	-- 부표
	for i = 0, 13 do
		local side = if i % 2 == 0 then -1 else 1
		local x = side * (48 + (i * 13) % 9)
		local z = -20 - i * 34
		add("Buoy", "Ball", v(3, 3, 3), c(230, 64, 52), "SmoothPlastic", v(x, Layout.SEA_Y + 0.6, z), {
			anim = { kind = "Bob", period = 3 + (i % 4) * 0.3, amount = 0.6 },
		})
		add(
			"BuoyRing",
			"Cylinder",
			v(0.7, 3.8, 3.8),
			C.foam,
			"SmoothPlastic",
			v(x, Layout.SEA_Y + 0.3, z),
			{ rotation = v(0, 0, 90) }
		)
	end
	-- 구름
	for i = 0, 11 do
		local x = ((i * 83) % 300) - 150
		local z = 40 - i * 52
		local y = 88 + (i * 17) % 30
		for k = -1, 1 do
			local size = 22 - math.abs(k) * 7
			add(
				"Cloud",
				"Ball",
				v(size, size, size),
				C.white,
				"SmoothPlastic",
				v(x + k * 14, y, z),
				{ castShadow = false }
			)
		end
	end
	return list
end

function Art.introCamera(): { { pos: Vec3, lookAt: Vec3 } }
	return {
		{ pos = v(-34, 44, 46), lookAt = v(0, 0, -120) },
		{ pos = v(30, 18, -160), lookAt = v(0, 0, -215) },
		{ pos = v(-34, 30, -384), lookAt = v(0, 0, -440) },
		{ pos = v(0, 9, 16), lookAt = v(0, 3, -26) },
	}
end

return Art
