--!strict
-- Race 맵 "파도타기" (surf-race, m6-18, 스팀판 SurfRaceLevel을 옮김). 모두 서핑보드를 타고 바다 위를 달려요.
--   너울(오르내리는 물판) → 거꾸로 밀려오는 파도(점프) → 범고래 만(쫓아와 꿀꺽) → 청새치 해협(번갈아 가로지름) → 고래 소용돌이 → 결승
-- 범고래에게 먹히거나 바다·고래 입에 빠지면 ctx.eliminate = Race 부활 (체크포인트는 Checkpoints["surf-race"]).
-- 물길·소용돌이는 고정 파츠의 AssemblyLinearVelocity(컨베이어)라 서버가 매 틱 밀지 않아요.
-- 움직이는 것(SurfSwell·SurfWave·SurfOrca·SurfMarlin 태그)은 ctx.model 하위만 써요. 상태는 start 지역 변수.
-- 보드는 보이기만 해요 (충돌 없음, 스킨과 무관). Roblox API는 build/start 안에서만 써요.

local Art = require(script.Parent.SurfRaceArt)
local Layout = require(script.Parent.SurfRaceLayout)
local Logic = require(script.Parent.SurfRaceLogic)
local MapKit = require(script.Parent.MapKit)
local MapKnock = require(script.Parent.MapKnock)
local MapSfx = require(script.Parent.MapSfx)
local MapTypes = require(script.Parent.MapTypes)

local ID = Layout.ID
local TAG_SWELL = "SurfSwell"
local TAG_WAVE = "SurfWave"
local TAG_ORCA = "SurfOrca"
local TAG_MARLIN = "SurfMarlin"
local BOARD_CHECK = 0.5

local function rgb(c: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(c.r, c.g, c.b)
end

local function makePart(props: { [string]: any }): BasePart
	local parent = props.Parent
	props.Parent = nil
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	if parent then
		p.Parent = parent
	end
	return p
end

-- 움직이는 장애물 하나: 원점에 놓은 모양 목록을 Model로 (PrimaryPart = 투명 Core)
local function buildMover(name: string, tag: string, index: number, at: CFrame, shapes: { Art.Shape }, parent: Instance)
	local CollectionService = game:GetService("CollectionService")
	local model = Instance.new("Model")
	model.Name = `{name}{index}`
	local core = makePart({ Name = "Core", Size = Vector3.new(1, 1, 1), CFrame = at, Transparency = 1, Parent = model })
	MapKit.applyDecorRules(core)
	for _, shape in shapes do
		local part: BasePart
		if shape.kind == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local block = Instance.new("Part")
			block.Shape = (Enum.PartType :: any)[shape.kind]
			part = block
		end
		part.Name = shape.name
		part.Size = Vector3.new(shape.size[1], shape.size[2], shape.size[3])
		part.Color = rgb(shape.color)
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		local r = shape.rotation or { 0, 0, 0 }
		part.CFrame = at
			* CFrame.new(shape.at[1], shape.at[2], shape.at[3])
			* CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
		MapKit.applyDecorRules(part)
		part.Parent = model
	end
	model.PrimaryPart = core
	model:SetAttribute("Index", index)
	CollectionService:AddTag(model, tag)
	model.Parent = parent
end

local function build(origin: CFrame): Model
	local CollectionService = game:GetService("CollectionService")
	local C = Art.COLORS
	local model = Instance.new("Model")
	model.Name = ID

	local function floor(zone: Layout.Zone, color: Color3, material: Enum.Material): BasePart
		local depth = zone.front - zone.back
		return makePart({
			Name = zone.name,
			Size = Vector3.new(zone.width, Layout.THICKNESS, depth),
			CFrame = origin * CFrame.new(0, -Layout.THICKNESS / 2, zone.front - depth / 2),
			Color = color,
			Material = material,
			Parent = model,
		})
	end
	for _, zone in Layout.SAND do
		floor(zone, rgb(C.sand), Enum.Material.Sand)
	end
	for _, water in Layout.WATER do
		local part = floor(water.zone, rgb(C.lane), Enum.Material.SmoothPlastic)
		part.AssemblyLinearVelocity = origin.LookVector * water.flow
	end

	local spawns = Instance.new("Folder")
	spawns.Name = "Spawns"
	spawns.Parent = model
	for i, pos in Layout.spawnPositions() do
		makePart({
			Name = string.format("Spawn%02d", i),
			Size = Vector3.new(3, 0.2, 3),
			CFrame = origin * CFrame.new(pos.x, 0.1, pos.z),
			Color = Color3.fromRGB(246, 196, 70),
			Transparency = 0.4,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			Parent = spawns,
		})
	end

	for i = 1, Layout.SWELL_COUNT do
		local swell = makePart({
			Name = `Swell{i}`,
			Size = Vector3.new(Layout.SWELL_WIDTH, Layout.THICKNESS, Layout.SWELL_DEPTH),
			CFrame = origin * CFrame.new(0, Logic.swellOffset(i, 0) - Layout.THICKNESS / 2, Layout.swellZ(i)),
			Color = rgb(if i % 2 == 1 then C.swell else C.lane),
			Parent = model,
		})
		swell:SetAttribute("Index", i)
		CollectionService:AddTag(swell, TAG_SWELL)
	end

	-- 소용돌이: 조각마다 안쪽 + 도는 방향으로 흐르는 컨베이어
	local center = origin * CFrame.new(0, 0, Layout.POOL_Z)
	for i, segment in Layout.poolSegments() do
		local frame = center * CFrame.Angles(0, segment.angle, 0) -- 로컬 -Z = 바깥쪽
		local part = makePart({
			Name = `Whirl{i}`,
			Size = Vector3.new(segment.width, Layout.THICKNESS, segment.depth),
			-- 겹친 윗면이 깜빡이지 않게 번갈아 아주 조금 낮춰요
			CFrame = frame * CFrame.new(0, -Layout.THICKNESS / 2 - (i % 2) * 0.03, -segment.radius),
			Color = rgb(if i % 2 == 1 then C.whirl else C.lane),
			Parent = model,
		})
		part.AssemblyLinearVelocity = frame:VectorToWorldSpace(Vector3.new(Layout.POOL_SWIRL, 0, Layout.POOL_INWARD))
	end
	local head = Layout.WHALE_HEAD
	makePart({
		Name = "WhaleHead",
		Size = Vector3.new(head.width, head.height, head.depth),
		CFrame = origin * CFrame.new(head.x, head.height / 2 - 1, head.z),
		Color = rgb(C.whale),
		Parent = model,
	})

	makePart({
		Name = "FinishLine",
		Size = Vector3.new(Layout.FINISH.width, 0.4, 1),
		CFrame = origin * CFrame.new(0, 0.2, Layout.FINISH_LINE_Z),
		Color = Color3.fromRGB(255, 196, 40),
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
		Parent = model,
	})

	local hazards = Instance.new("Folder")
	hazards.Name = "Hazards"
	hazards.Parent = model
	for i = 1, Logic.WAVE_COUNT do
		buildMover("Wave", TAG_WAVE, i, origin * CFrame.new(0, 0, Logic.waveZ(i, 0)), Art.wave(), hazards)
	end
	for i, home in Logic.ORCA_HOMES do
		buildMover("Orca", TAG_ORCA, i, origin * CFrame.new(home.x, 0, home.z), Art.orca(), hazards)
	end
	for i, z in Logic.marlinZs() do
		local hidden = origin * CFrame.new(-Logic.marlinDirection(i) * Logic.MARLIN_REACH, -6, z)
		buildMover("Marlin", TAG_MARLIN, i, hidden, Art.marlin(), hazards)
		makePart({
			Name = `MarlinWarn{i}`,
			Size = Vector3.new(Layout.STRAIT.width, 0.1, 2 * Logic.MARLIN_HALF_WIDTH),
			CFrame = origin * CFrame.new(0, 0.08, z),
			Color = Color3.fromRGB(255, 90, 60),
			Material = Enum.Material.Neon,
			Transparency = 1,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			CastShadow = false,
			Parent = hazards,
		})
	end

	MapKit.buildDecor(Art.decor(), origin, MapKit.decorFolder(model))
	MapKit.introCamera(model, Art.introCamera(), origin)
	MapKit.attachStudioArt(model, ID, origin)
	return model
end

local function tagged(ctx: MapTypes.RoundContext, tag: string): { [number]: Instance }
	local CollectionService = game:GetService("CollectionService")
	local list: { [number]: Instance } = {}
	for _, instance in CollectionService:GetTagged(tag) do
		local index = instance:GetAttribute("Index")
		if type(index) == "number" and ctx.model:IsAncestorOf(instance) then
			list[index] = instance
		end
	end
	return list
end

-- 발밑 보드 (보이기만). 외형 숨김에서 빠지게 KeepVisible을 달아요.
local function attachBoard(root: BasePart, index: number): BasePart
	local colors = Art.BOARD_COLORS
	local board = Instance.new("Part")
	board.Name = "SurfBoard"
	board.Size = Vector3.new(2.2, 0.35, 6)
	board.Color = rgb(colors[(index - 1) % #colors + 1])
	board.Material = Enum.Material.SmoothPlastic
	board.CanCollide = false
	board.CanQuery = false
	board.CanTouch = false
	board.Massless = true
	board.CFrame = root.CFrame * CFrame.new(0, -Layout.ROOT + 0.1, 0)
	board:SetAttribute("KeepVisible", true)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere -- 앞뒤가 뾰족한 타원
	mesh.Parent = board
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = board
	weld.Parent = board
	board.Parent = root.Parent
	return board
end

local function start(ctx: MapTypes.RoundContext)
	local RunService = game:GetService("RunService")
	local origin = ctx.origin
	local startedAt = os.clock()
	local swells = tagged(ctx, TAG_SWELL)
	local waves = tagged(ctx, TAG_WAVE)
	local orcas = tagged(ctx, TAG_ORCA)
	local marlins = tagged(ctx, TAG_MARLIN)
	local laneZs = Logic.marlinZs()
	local warnParts: { [number]: BasePart } = {}
	local hazards = ctx.model:FindFirstChild("Hazards")
	if hazards then
		for i in laneZs do
			local part = hazards:FindFirstChild(`MarlinWarn{i}`)
			if part and part:IsA("BasePart") then
				warnParts[i] = part
			end
		end
	end
	local orcaStates: { [number]: Logic.Orca } = {}
	for i in Logic.ORCA_HOMES do
		orcaStates[i] = Logic.newOrca(i)
	end
	local lastX: { [number]: number } = {}
	local hitUntil: { [Player]: number } = {}
	local boards: { [Player]: BasePart } = {}
	local nextBoardCheck = 0

	ctx.cleanup:add(function()
		for _, board in boards do
			board:Destroy()
		end
	end)

	local function hit(
		player: Player,
		root: BasePart,
		humanoid: Humanoid,
		x: number,
		y: number,
		z: number,
		stun: number,
		t: number
	)
		hitUntil[player] = t + stun + 0.6
		MapKnock.apply(ctx, player, root, humanoid, origin:VectorToWorldSpace(Vector3.new(x, y, z)), stun)
	end

	ctx.cleanup:add(RunService.Heartbeat:Connect(function(dt: number)
		if not ctx.isActive() then
			return
		end
		local t = os.clock() - startedAt

		for i, swell in swells do
			(swell :: BasePart).CFrame = origin
				* CFrame.new(0, Logic.swellOffset(i, t) - Layout.THICKNESS / 2, Layout.swellZ(i))
		end
		for i, wave in waves do
			(wave :: Model):PivotTo(origin * CFrame.new(0, 0, Logic.waveZ(i, t)))
		end

		-- 통과 / 바다에 빠짐
		for _, player in ctx.getRacers() do
			local root = MapKnock.bodyOf(player)
			if root then
				local rel = origin:PointToObjectSpace(root.Position)
				if rel.Z <= Layout.FINISH_LINE_Z and rel.Y > Layout.FALL_Y then
					ctx.pass(player)
				elseif rel.Y < Layout.FALL_Y then
					ctx.eliminate(player)
				end
				if not ctx.isActive() then
					return
				end
			end
		end

		-- 남은 사람 위치 (부활 대기 중인 사람은 getRacers에 없거나 고정돼 있어요)
		local players: { Player } = {}
		local swimmers: { Logic.Swimmer } = {}
		for _, player in ctx.getRacers() do
			local root, humanoid = MapKnock.bodyOf(player)
			if root and humanoid and not root.Anchored then
				local rel = origin:PointToObjectSpace(root.Position)
				table.insert(players, player)
				table.insert(swimmers, { x = rel.X, y = rel.Y, z = rel.Z })
			end
		end

		-- 청새치: 경고 띠 → 가로지르기
		local crossing: { [number]: { from: number, to: number } } = {}
		for lane, z in laneZs do
			local warn, x = Logic.marlin(lane, t)
			local strip = warnParts[lane]
			if strip then
				local value = if warn then (if t % 0.3 < 0.15 then 0.35 else 0.65) else 1
				if strip.Transparency ~= value then
					strip.Transparency = value
				end
			end
			local fish = marlins[lane] :: Model?
			local direction = Logic.marlinDirection(lane)
			if x then
				if lastX[lane] == nil then
					MapSfx.play(strip, "SkewerWhoosh")
				end
				crossing[lane] = { from = lastX[lane] or x, to = x }
				lastX[lane] = x
				if fish then
					fish:PivotTo(
						origin * CFrame.new(x, Logic.MARLIN_Y, z) * CFrame.Angles(0, -direction * math.pi / 2, 0)
					)
				end
			elseif lastX[lane] then
				lastX[lane] = nil
				if fish then
					fish:PivotTo(origin * CFrame.new(-direction * Logic.MARLIN_REACH, -6, z))
				end
			end
		end

		for i, player in players do
			if t < (hitUntil[player] or 0) then
				continue
			end
			local s = swimmers[i]
			local root, humanoid = MapKnock.bodyOf(player)
			if root == nil or humanoid == nil then
				continue
			end
			local done = false
			for k in waves do
				if Logic.waveHit(k, t, s.x, s.y, s.z) then
					hit(player, root, humanoid, 0, Logic.WAVE_UP, Logic.WAVE_KNOCK, Logic.WAVE_STUN, t)
					MapSfx.play(root, "OilSplash")
					done = true
					break
				end
			end
			if done then
				continue
			end
			for lane, pass in crossing do
				if Logic.marlinHit(laneZs[lane], pass.from, pass.to, s.x, s.y, s.z) then
					local side = Logic.marlinDirection(lane) * Logic.MARLIN_KNOCK
					hit(player, root, humanoid, side, Logic.MARLIN_UP, 0, Logic.MARLIN_STUN, t)
					break
				end
			end
		end

		-- 범고래: 쫓아가서 꿀꺽
		for i, state in orcaStates do
			local eaten = Logic.stepOrca(state, i, swimmers, t, dt)
			local fish = orcas[i] :: Model?
			if fish then
				local depth = if t < state.restUntil then -5 else math.sin(t * 3 + i) * 0.3
				fish:PivotTo(origin * CFrame.new(state.x, depth, state.z) * CFrame.Angles(0, state.yaw, 0))
			end
			if eaten then
				local root = MapKnock.bodyOf(players[eaten])
				MapSfx.play(root, "MarketFishSlam")
				ctx.eliminate(players[eaten])
				table.remove(players, eaten)
				table.remove(swimmers, eaten)
				if not ctx.isActive() then
					return
				end
			end
		end

		-- 보드 (캐릭터가 새로 생기면 다시 붙여요)
		if t >= nextBoardCheck then
			nextBoardCheck = t + BOARD_CHECK
			for _, player in ctx.getRacers() do
				local root = MapKnock.bodyOf(player)
				local board = boards[player]
				if root and (board == nil or board.Parent ~= root.Parent) then
					if board then
						board:Destroy()
					end
					boards[player] = attachBoard(root, player.UserId)
				end
			end
		end
	end))
end

local map: MapTypes.MapModule = {
	id = ID,
	kind = "Race",
	displayName = "파도타기",
	rule = "서핑보드를 타고 범고래와 청새치를 피해 결승 해변까지!",
	capacity = 24,
	lighting = Art.LIGHTING,
	build = build,
	start = start,
}

return map
