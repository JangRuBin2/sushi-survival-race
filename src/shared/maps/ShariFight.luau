--!strict
-- Survival 맵 "샤리싸움" (shari-fight, m6-19, 스팀판 ShariFightLevel을 옮김). 거대 주먹밥 위에서 밥풀을 던져요.
--   이 맵에서는 공격 버튼 = 밥풀 던지기 (MapModule.attack 훅 → AttackService가 보통 공격 대신 불러요). 모두 같은 규칙, 스킨 무관.
--   체력 0(샤리 KO) 또는 간장 호수로 떨어지면 ctx.eliminate. 시간이 끝나면 버틴 사람 전원 통과 (Survival 공통).
-- 공·체력·왕은 전부 서버. 상태는 states[ctx] (여러 방이 같은 맵을 동시에 돌려도 안 섞여요, 라운드 끝에 지워요).
-- 머리 위 막대(체력 + 남은 밥풀)와 왕관은 서버가 캐릭터에 붙여 모두에게 보여요. Roblox API는 함수 안에서만 써요.

local Art = require(script.Parent.ShariFightArt)
local Attributes = require(script.Parent.Parent.Attributes)
local Layout = require(script.Parent.ShariFightLayout)
local Logic = require(script.Parent.ShariFightLogic)
local MapKit = require(script.Parent.MapKit)
local MapKnock = require(script.Parent.MapKnock)
local MapSfx = require(script.Parent.MapSfx)
local MapTypes = require(script.Parent.MapTypes)

local ID = Layout.ID
local SUBSTEP = 1 / 60

type Fighter = {
	hp: number,
	ammo: Logic.Ammo,
	safeUntil: number,
	character: Model?,
	gui: BillboardGui?,
	hpFill: Frame?,
	dots: { Frame },
	shown: string, -- 마지막으로 그린 값
}

type Ball = {
	owner: Player,
	part: BasePart,
	p: Logic.Vec3,
	v: Logic.Vec3,
	bornAt: number,
}

type State = {
	startedAt: number,
	fighters: { [Player]: Fighter },
	balls: { Ball },
	folder: Folder,
	king: Player?,
	kingUntil: number,
	crown: Model?,
	nextRoll: number,
}

local states: { [MapTypes.RoundContext]: State } = {}

local function rgb(c: { r: number, g: number, b: number }): Color3
	return Color3.fromRGB(c.r, c.g, c.b)
end

local function makePart(props: { [string]: any }): BasePart
	local parent = props.Parent
	props.Parent = nil
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.Sand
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

local function build(origin: CFrame): Model
	local C = Art.COLORS
	local model = Instance.new("Model")
	model.Name = ID
	local depth = Layout.INNER + Layout.CORNER_RADIUS
	for i = 1, 3 do
		makePart({
			Name = `Stage{i}`,
			Size = Vector3.new(Layout.EDGE, Layout.THICKNESS, depth),
			-- 겹친 윗면이 깜빡이지 않게 아주 조금씩 낮춰요
			CFrame = origin
				* CFrame.Angles(0, Layout.edgeAngle(i), 0)
				* CFrame.new(0, -Layout.THICKNESS / 2 - (i - 1) * 0.02, -depth / 2),
			Color = rgb(C.rice),
			Parent = model,
		})
		local x, z = Layout.polar(Layout.CORNER_R, Layout.cornerAngle(i))
		makePart({
			Name = `StageCorner{i}`,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(Layout.THICKNESS, Layout.CORNER_RADIUS * 2, Layout.CORNER_RADIUS * 2),
			CFrame = origin * CFrame.new(x, -Layout.THICKNESS / 2 - 0.06, z) * CFrame.Angles(0, 0, math.pi / 2),
			Color = rgb(C.rice),
			Parent = model,
		})
	end
	for _, cover in Layout.COVERS do
		makePart({
			Name = cover.name,
			Size = Vector3.new(cover.width, cover.height, cover.depth),
			CFrame = origin * CFrame.new(cover.x, cover.height / 2, cover.z) * CFrame.Angles(0, cover.yaw, 0),
			Color = rgb(C.riceSide),
			-- 눈사람은 장식 공이 보이고 부딪히는 상자는 숨겨요
			Transparency = if string.sub(cover.name, 1, 4) == "Fort" then 0 else 1,
			Parent = model,
		})
	end
	local spawns = Instance.new("Folder")
	spawns.Name = "Spawns"
	spawns.Parent = model
	for i, pos in Layout.spawnPositions() do
		local at = origin:PointToWorldSpace(Vector3.new(pos.x, 0.1, pos.z))
		local center = origin:PointToWorldSpace(Vector3.new(0, 0.1, 0))
		makePart({
			Name = string.format("Spawn%02d", i),
			Size = Vector3.new(3, 0.2, 3),
			CFrame = CFrame.lookAt(at, center),
			Color = Color3.fromRGB(246, 196, 70),
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.4,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			Parent = spawns,
		})
	end
	MapKit.buildDecor(Art.decor(), origin, MapKit.decorFolder(model))
	MapKit.introCamera(model, Art.introCamera(), origin)
	MapKit.attachStudioArt(model, ID, origin)
	return model
end

-- ── 머리 위 막대 (체력 + 밥풀) ───────────────────────────────────────
local function makeGui(fighter: Fighter, root: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = "ShariBar"
	gui.Size = UDim2.fromScale(4.4, 1.1)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 6.2, 0)
	gui.MaxDistance = 140
	gui.LightInfluence = 0
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 0.42)
	back.BackgroundColor3 = Color3.fromRGB(40, 36, 34)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = back
	fighter.dots = {}
	for i = 1, Logic.AMMO do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0)
		dot.Position = UDim2.fromScale((i - 0.5) / Logic.AMMO, 0.56)
		dot.Size = UDim2.fromScale(0.1, 0.4)
		dot.BorderSizePixel = 0
		dot.BackgroundColor3 = Color3.fromRGB(255, 252, 240)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = dot
		dot.Parent = gui
		table.insert(fighter.dots, dot)
	end
	fighter.gui = gui
	fighter.hpFill = fill
	fighter.shown = ""
	gui.Parent = root
end

local function refreshGui(fighter: Fighter, king: boolean)
	local key = `{fighter.hp}/{fighter.ammo.count}/{king}`
	local fill = fighter.hpFill
	if fill == nil or key == fighter.shown then
		return
	end
	fighter.shown = key
	fill.Size = UDim2.fromScale(math.clamp(fighter.hp / Logic.maxHp(king), 0, 1), 1)
	fill.BackgroundColor3 =
		rgb(if king then Art.COLORS.gold elseif fighter.hp <= 40 then Art.COLORS.ume else Art.COLORS.hp)
	for i, dot in fighter.dots do
		dot.BackgroundTransparency = if king or i <= fighter.ammo.count then 0 else 0.75
	end
end

-- ── 왕 오니기리 ──────────────────────────────────────────────────────
local function makeCrown(root: BasePart): Model
	local crown = Instance.new("Model")
	crown.Name = "OnigiriCrown"
	local function piece(size: Vector3, offset: CFrame, color: Color3)
		local p = Instance.new("Part")
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CFrame = root.CFrame * offset
		p:SetAttribute(Attributes.KeepVisible, true)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
		p.Parent = crown
	end
	local gold = rgb(Art.COLORS.gold)
	piece(Vector3.new(2.4, 0.6, 2.4), CFrame.new(0, 3.6, 0), gold)
	for _, x in { -0.9, 0.9 } do
		for _, z in { -0.9, 0.9 } do
			piece(Vector3.new(0.5, 1, 0.5), CFrame.new(x, 4.3, z), gold)
		end
	end
	local glow = Instance.new("Highlight")
	glow.FillColor = gold
	glow.FillTransparency = 0.7
	glow.OutlineColor = gold
	glow.Adornee = root.Parent
	glow.Parent = crown
	crown.Parent = root.Parent
	return crown
end

local function endKing(state: State)
	local king = state.king
	state.king = nil
	if state.crown then
		state.crown:Destroy()
		state.crown = nil
	end
	local fighter = king and state.fighters[king]
	if fighter then
		fighter.hp = Logic.onKingEnd(fighter.hp)
	end
end

local function toLocal(origin: CFrame, position: Vector3): Logic.Vec3
	local rel = origin:PointToObjectSpace(position)
	return { x = rel.X, y = rel.Y, z = rel.Z }
end

local function newFighter(): Fighter
	return {
		hp = Logic.MAX_HP,
		ammo = Logic.newAmmo(),
		safeUntil = 0,
		character = nil,
		gui = nil,
		hpFill = nil,
		dots = {},
		shown = "",
	}
end

local function start(ctx: MapTypes.RoundContext)
	local RunService = game:GetService("RunService")
	local origin = ctx.origin
	local folder = Instance.new("Folder")
	folder.Name = "RiceBalls"
	folder.Parent = ctx.model
	local state: State = {
		startedAt = os.clock(),
		fighters = {},
		balls = {},
		folder = folder,
		king = nil,
		kingUntil = 0,
		crown = nil,
		nextRoll = Logic.START_HOLD + Logic.KING_EVERY,
	}
	states[ctx] = state
	ctx.cleanup:add(function()
		states[ctx] = nil
		endKing(state)
		for _, fighter in state.fighters do
			if fighter.gui then
				fighter.gui:Destroy()
			end
		end
	end)

	local function hitBy(ball: Ball, target: Player, root: BasePart, humanoid: Humanoid, t: number)
		local fighter = state.fighters[target]
		fighter.hp = Logic.afterHit(fighter.hp)
		fighter.safeUntil = t + Logic.HIT_GRACE
		MapSfx.play(root, "RiceBubble")
		if fighter.hp <= 0 then
			ctx.eliminate(target)
			return
		end
		local flat = math.max(1e-3, math.sqrt(ball.v.x ^ 2 + ball.v.z ^ 2))
		local push = Vector3.new(ball.v.x / flat * Logic.KNOCK, Logic.KNOCK_UP, ball.v.z / flat * Logic.KNOCK)
		MapKnock.apply(ctx, target, root, humanoid, origin:VectorToWorldSpace(push), Logic.STUN)
	end

	-- 공 하나를 dt만큼 움직여요. 없어지면 true
	local function stepBall(ball: Ball, dt: number, t: number): boolean
		local steps = math.max(1, math.ceil(dt / SUBSTEP))
		local h = dt / steps
		for _ = 1, steps do
			local from = ball.p
			ball.v.y -= Logic.BALL_GRAVITY * h
			ball.p = { x = from.x + ball.v.x * h, y = from.y + ball.v.y * h, z = from.z + ball.v.z * h }
			if Logic.blocked(ball.p) then
				return true
			end
			for _, player in ctx.getRacers() do
				local fighter = state.fighters[player]
				if player == ball.owner or fighter == nil or t < fighter.safeUntil then
					continue
				end
				local root, humanoid = MapKnock.bodyOf(player)
				if root and humanoid then
					local center = toLocal(origin, root.Position)
					if Logic.segmentHits(from, ball.p, center, Logic.hurtRadius(player == state.king)) then
						hitBy(ball, player, root, humanoid, t)
						return true
					end
				end
			end
		end
		return t - ball.bornAt > Logic.BALL_LIFE
	end

	ctx.cleanup:add(RunService.Heartbeat:Connect(function(dt: number)
		if not ctx.isActive() then
			return
		end
		local t = os.clock() - state.startedAt

		-- 낙하
		for _, player in ctx.getRacers() do
			local root = MapKnock.bodyOf(player)
			if root and origin:PointToObjectSpace(root.Position).Y < Layout.FALL_Y then
				ctx.eliminate(player)
				if not ctx.isActive() then
					return
				end
			end
		end

		-- 머리 위 막대·재장전
		local racers = ctx.getRacers()
		for _, player in racers do
			local fighter = state.fighters[player]
			if fighter == nil then
				fighter = newFighter()
				state.fighters[player] = fighter
			end
			Logic.tickAmmo(fighter.ammo, t)
			local root = MapKnock.bodyOf(player)
			if root and fighter.character ~= player.Character then
				fighter.character = player.Character
				if fighter.gui then
					fighter.gui:Destroy()
				end
				makeGui(fighter, root)
			end
			refreshGui(fighter, player == state.king)
		end
		for player, fighter in state.fighters do
			if fighter.gui and table.find(racers, player) == nil then
				fighter.gui:Destroy()
				fighter.gui = nil
				fighter.hpFill = nil
			end
		end

		-- 왕 오니기리
		local king = state.king
		if king and (t >= state.kingUntil or table.find(racers, king) == nil) then
			endKing(state)
		end
		if t >= state.nextRoll then
			state.nextRoll = t + Logic.KING_EVERY
			local index = Logic.rollKing(#racers, state.king ~= nil, ctx.rng:NextNumber(0, 1), ctx.rng:NextNumber(0, 1))
			local chosen = index and racers[index]
			local root = chosen and MapKnock.bodyOf(chosen)
			if chosen and root then
				state.king = chosen
				state.kingUntil = t + Logic.KING_SECONDS
				local fighter = state.fighters[chosen]
				fighter.hp = Logic.onKingStart(fighter.hp)
				state.crown = makeCrown(root)
				chosen:SetAttribute(Attributes.AttackReadyAt, nil)
				MapSfx.play(root, "SteamWhistle")
			end
		end

		-- 밥풀
		for i = #state.balls, 1, -1 do
			local ball = state.balls[i]
			if stepBall(ball, dt, t) then
				ball.part:Destroy()
				table.remove(state.balls, i)
			else
				ball.part.CFrame = origin * CFrame.new(ball.p.x, ball.p.y, ball.p.z)
			end
			if not ctx.isActive() then
				return
			end
		end
	end))
end

-- 공격 버튼 = 밥풀 던지기. 늘 true (이 맵에서는 보통 공격이 나가지 않아요)
local function attack(ctx: MapTypes.RoundContext, player: Player): boolean
	local state = states[ctx]
	local fighter = state and state.fighters[player]
	if state == nil or fighter == nil or not ctx.isActive() then
		return true
	end
	local root, humanoid = MapKnock.bodyOf(player)
	if root == nil or humanoid == nil or humanoid.PlatformStand or root.Anchored then
		return true
	end
	local t = os.clock() - state.startedAt
	if t < Logic.START_HOLD or not Logic.tryThrow(fighter.ammo, t, player == state.king) then
		return true
	end
	if fighter.ammo.count <= 0 and player ~= state.king then
		-- 공격 버튼에 재장전 남은 시간 표시
		player:SetAttribute(Attributes.AttackReadyAt, workspace:GetServerTimeNow() + Logic.RELOAD)
	end
	local from = toLocal(ctx.origin, root.Position)
	local look = ctx.origin:VectorToObjectSpace(root.CFrame.LookVector)
	local targets: { Logic.Vec3 } = {}
	for _, other in ctx.getRacers() do
		local otherRoot = MapKnock.bodyOf(other)
		if other ~= player and otherRoot then
			table.insert(targets, toLocal(ctx.origin, otherRoot.Position))
		end
	end
	local dx, dz = Logic.aim(from, look.X, look.Z, targets)
	local p = { x = from.x + dx * 2, y = from.y + 0.6, z = from.z + dz * 2 }
	local part = makePart({
		Name = "RiceBall",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * Logic.BALL_RADIUS * 2,
		CFrame = ctx.origin * CFrame.new(p.x, p.y, p.z),
		Color = rgb(Art.COLORS.rice),
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Parent = state.folder,
	})
	table.insert(state.balls, {
		owner = player,
		part = part,
		p = p,
		v = { x = dx * Logic.BALL_SPEED, y = Logic.BALL_LIFT, z = dz * Logic.BALL_SPEED },
		bornAt = t,
	})
	MapSfx.play(root, "CatToyBounce")
	return true
end

local map: MapTypes.MapModule = {
	id = ID,
	kind = "Survival",
	displayName = "샤리싸움",
	rule = "공격 버튼으로 밥풀을 던져요! 체력이 0이 되거나 떨어지면 탈락!",
	timeLimit = Logic.TIME_LIMIT,
	capacity = 24,
	lighting = Art.LIGHTING,
	build = build,
	start = start,
	attack = attack,
}

return map
