--!strict
-- 맵 풀. 새 맵은 이 폴더에 모듈을 만들고 ALL에 추가하면 라운드 구성에 바로 들어가요.
-- 모듈이 inPool = false면 랜덤 판(Maps.infos)에서 빠지고 Maps.get·강제 플랜(Maps.allInfos)으로만 돌아요 (m5-03).

local Config = require(script.Parent.Config)
local MapTypes = require(script.MapTypes)
local Rules = require(script.Parent.Rules)

local ALL: { MapTypes.MapModule } = {
	require(script.RotatingBelt),
	require(script.SoySwamp),
	require(script.RamenRapids), -- m4-01 stub → m4-04
	require(script.HotPlate),
	require(script.ChefBoard), -- m4-01 stub → m4-05
	require(script.SkewerShowdown),
	require(script.IkuraBombs), -- m5-03 껍데기 → m5-04
	require(script.TempuraPot), -- m5-03 껍데기 → m5-05
	require(script.DessertFridge), -- m5-03 껍데기 → m5-06
	require(script.BouncyCastleMaze), -- m5-13 껍데기 → m5-14
	require(script.LanternBridge), -- m5-13 껍데기 → m5-15
	require(script.GiantJenga), -- m5-13 껍데기 → m5-16
	require(script.CatCafeShelves), -- m5-13 껍데기 → m5-17
	require(script.TugOfWarPlatform), -- m5-13 껍데기 → m5-18
	require(script.ClawMachinePrize), -- m5-13 껍데기 → m5-19
	require(script.DishSink), -- m5-33 껍데기 → m5-34
	require(script.SpaceConveyor), -- m5-33 껍데기 → m5-35
	require(script.RiceCooker), -- m5-33 껍데기 → m5-36
	require(script.FishMarket), -- m5-33 껍데기 → m5-37
	require(script.TeaGarden), -- m5-33 껍데기 → m5-38
	require(script.OnsenClaw), -- m5-33 껍데기 → m5-39
	require(script.SushiCounterCrossing), -- m6-03 대형 Race (capacity 40)
	require(script.BentoDoorDash), -- m6-04 대형 Race (capacity 40)
	require(script.PantryShelfDash), -- m6-05 대형 Race (capacity 40)
	require(script.LazySusan), -- m6-06 대형 Survival (capacity 40)
	require(script.BanquetSweep), -- m6-07 대형 Survival (capacity 40)
	require(script.SurfRace), -- m6-18 스팀판 파도타기
	require(script.ShariFight), -- m6-19 스팀판 샤리싸움
}

local byId: { [string]: MapTypes.MapModule } = {}
local infos: { Rules.MapInfo } = {} -- 랜덤 판 풀 (inPool ~= false)
local allInfos: { Rules.MapInfo } = {} -- 모든 맵 (강제 플랜용)
for _, map in ALL do
	local problem = MapTypes.validate(map)
	assert(problem == nil, problem)
	assert(not byId[map.id], `duplicate map id {map.id}`)
	byId[map.id] = map
	local info: Rules.MapInfo = { id = map.id, kind = map.kind, capacity = map.capacity, minPlayers = map.minPlayers }
	table.insert(allInfos, info)
	if map.inPool ~= false then
		table.insert(infos, info)
	end
end

local Maps = {}

function Maps.get(id: string): MapTypes.MapModule
	return assert(byId[id], `unknown map {id}`)
end

-- Rules.buildRoundPlan에 넘길 맵 풀 (inPool = false인 껍데기는 빠져요)
function Maps.infos(): { Rules.MapInfo }
	return infos
end

-- 모든 맵 (껍데기 포함). Rules.resolveForcedPlan(Config.DEBUG.forceMapPlan)에 넘겨요
function Maps.allInfos(): { Rules.MapInfo }
	return allInfos
end

function Maps.timeLimit(map: MapTypes.MapModule): number
	return map.timeLimit or (Config.TimeLimit :: { [string]: number })[map.kind]
end

return Maps
