--!strict
-- 튜닝 값 모음 (GDD 3, 4, 5). 밸런스 조정은 여기서만 해요.
-- Roblox API를 쓰지 않아서 tests/에서도 그대로 불러올 수 있어요.

local Config = {}

-- 방 (GDD 3.2)
Config.Room = {
	MaxPlayerOptions = { 4, 8, 12, 16, 24, 32, 40 }, -- 32·40은 m6-02(GDD v0.9): 대형 맵이 1라운드를 받아요
	DefaultMaxPlayers = 12,
	MinPlayersToStart = 4,
	AutoStartDelay = 10, -- 정원이 다 차면 이 시간(초) 뒤 자동 시작
	CodeLength = 4, -- 비공개 방 코드 자릿수
	NameMaxLength = 24,
}

-- 라운드 수와 통과 비율 (GDD 3.3, 4.1)
Config.Rules = {
	FourRoundMinPlayers = 9, -- 시작 인원이 이 이상이면 4라운드, 미만이면 3라운드
	MinQualifiers = 2, -- 결승 전 라운드는 최소 이만큼 통과
	SkipToFinalAt = 2, -- 결승 전에 남은 인원이 이하이면 바로 결승
	-- 라운드 수 → 라운드별 통과 비율. 마지막(결승)은 1명 우승이라 비율이 없어요.
	PassRatios = {
		[3] = { 0.60, 0.50 },
		[4] = { 0.65, 0.55, 0.50 },
	} :: { [number]: { number } },
	-- 대형 방 (m6-02, GDD v0.9 4.1): 시작 인원이 이 이상이면 4라운드 그대로 비율만 이걸 써요.
	-- 40 → 24 → 11 → 결승 4, 32 → 19 → 9 → 4, 25 → 15 → 7 → 3. 1라운드만 지나면 24명 이하라 2라운드부터 기존 맵이 받아요.
	LargeMinPlayers = 25,
	LargePassRatios = { 0.60, 0.45, 0.40 },
}

-- 맵이 받을 수 있는 인원 (m6-02, GDD v0.9 5.4). 맵 모듈의 capacity(스폰 수)·minPlayers가 없으면 이 기본값이에요.
-- 판 계획(Rules.buildRoundPlan)은 그 라운드 예상 인원이 minPlayers ~ capacity 안인 맵만 골라요.
Config.Maps = {
	StandardCapacity = 24, -- 기존 맵 21개 (스폰 24개)
	LargeCapacity = 40, -- 대형 맵 (스폰 40개)
	LargeMinPlayers = 12, -- 대형 맵은 그 라운드 예상 인원이 이 이상일 때만 (너무 휑하지 않게)
}

-- 매치 진행 시간(초) (GDD 4)
Config.Match = {
	StartCountdown = 3,
	IntroDuration = 3, -- 맵 플라이스루 + 이름/규칙
	ResultsDuration = 5,
	VictoryDuration = 10, -- 우승 연출(VictoryCutscene) + 순위표
	VictoryCutscene = 6, -- 우승 연출 길이 (VictoryDuration 안에서)
	EliminationCutscene = 3,
}

-- 맵 종류별 시간 제한(초) (GDD 5.2). 맵 모듈이 timeLimit을 따로 정하지 않으면 이 값을 써요.
Config.TimeLimit = {
	Race = 90,
	Survival = 60,
	Final = 90, -- 결승은 끝나는 시각이 아니라 연장전 시작 시각 (Config.Final, m5-01)
}

-- Race 라운드 부활 (m6-01, GDD 4). 통과 정원이 차기 전에 떨어지거나 리셋하면 탈락 대신
-- RespawnDelay초 뒤 출발점에서 다시 달려요. 정원이 차는 순간(또는 시간 종료) 아직 못 넘은 사람이 탈락이에요.
-- Survival·결승에는 부활이 없어요.
Config.Race = {
	Respawn = true,
	RespawnDelay = 3, -- 떨어진 뒤 다시 출발할 때까지(초). 화면 가운데 카운트다운
	-- 체크포인트 (m6-16): 지나온 체크포인트가 있으면 출발점 대신 거기서 다시 달려요. false면 늘 출발점 (m6-01 규칙)
	Checkpoints = true,
	CheckpointConfirm = 0.5, -- 지난 뒤 이만큼 이동 감시에 안 걸려야 인정해요(초)
}

-- 결승 연장전 (m5-01, GDD 5.2). 연장전 시작 = 결승 맵의 시간 제한(Config.TimeLimit.Final 또는 map.timeLimit)
Config.Final = {
	CollapseDuration = 20, -- 연장전 시작부터 맵이 설 곳을 다 없앨 때까지(초)
	HardCapMargin = 40, -- 바닥이 다 사라진 뒤에도 안 끝나면 이만큼 더 기다렸다가 높이 순 판정(안전 상한)
}

-- 매치 맵이 지어지는 위치. 로비(원점)와 겹치지 않게 띄우고,
-- 한 서버에서 여러 방이 동시에 돌 수 있게 방마다 슬롯을 나눠요.
Config.Arena = {
	BaseHeight = 300,
	SlotSpacing = 2000,
}

-- 캐릭터 이동 기본값. 서버가 이동 잠금(장애물, 출발 대기 등)을 풀 때 이 값으로 되돌려요.
Config.Character = {
	WalkSpeed = 16,
	JumpPower = 50,
}

-- 캐릭터 외형 (스킨은 가장 마지막에 개발). 외형은 AppearanceService.applyAppearance 한 곳에서만 입혀요.
Config.Appearance = {
	Default = "tamago", -- 기본 스킨 id (계란초밥)
}

-- 다이브 (GDD 6). 클라이언트 물리로 처리해요 (m3-06).
Config.Dive = {
	Cooldown = 1.5, -- 다이브 사이 최소 간격(초)
	LandingStun = 0.5, -- 착지 뒤 경직(초)
	ForwardSpeed = 40, -- 다이브 순간 수평 속도 (studs/s)
	UpSpeed = 16, -- 바닥에서 다이브할 때 위로 튀는 속도
	MaxFlightTime = 1.0, -- 이 시간 안에 착지하지 않아도 엎드린 자세를 끝내요
	ProneAngle = 80, -- 엎드린 자세 기울기 (도, 앞으로)
	-- 공중 다이브의 위쪽 속도는 이 값까지만 남겨요 (점프 직후 다이브 연타가 걷기보다 빠르지 않게, m3-06 QA B1).
	-- 꼭대기·내려가는 중 다이브(체공 늘리기)는 그대로예요.
	AirMaxUpSpeed = 16,
}

-- 잡기 (GDD 6). 서버가 판정하고, 감속은 클라이언트 입력 배수로 처리해요 (m3-07).
Config.Grab = {
	Range = 5, -- 잡을 수 있는 거리 (HumanoidRootPart 사이)
	FrontDot = 0.5, -- 앞쪽 판정 (바라보는 방향과 대상 방향의 내적, 약 60도 안)
	BreakRange = 9, -- 잡은 뒤 이보다 멀어지면 놓쳐요
	MaxHold = 2, -- 최대 잡는 시간(초)
	TargetSpeedMultiplier = 0.5, -- 잡힌 사람 이동 속도 배수
	GrabberSpeedMultiplier = 0.7, -- 잡는 사람도 느려져요
	Cooldown = 1.5, -- 잡기가 끝난 뒤 다시 잡을 수 있을 때까지(초)
	Immunity = 1.0, -- 풀려난 사람을 다시 잡을 수 없는 시간(초)
	InputMinInterval = 0.1, -- GrabInput 요청 간격 제한(초)
}

-- 공격 (GDD 6, m6-08). 모든 플레이어가 같은 공격이에요 — 스킨은 연출만 바꿔요(AttackFxLogic, GDD 9.1).
-- 판정은 서버 AttackService + 순수 AttackLogic. 수치는 기본값, 플레이테스트 후 조정.
Config.Attack = {
	Radius = 10, -- 내 주변 이 거리(HumanoidRootPart 사이, 구) 안의 레이서가 맞아요
	KnockHorizontal = 30, -- 바깥쪽으로 튕기는 수평 속도 (studs/s)
	KnockUp = 14, -- 위로 튕기는 속도
	KnockHold = 0.12, -- LinearVelocity를 거는 시간(초)
	Stun = 1.0, -- 넘어짐(PlatformStand) 시간(초) — 머리 위 "@_@"
	Cooldown = 8, -- 공격 사이 간격(초)
	Immunity = 2.0, -- 맞은 뒤 다시 안 맞는 시간(초)
	InputMinInterval = 0.2, -- AttackInput 요청 간격 제한(초)
	MoveExempt = 1.5, -- 맞은 사람 이동 감시 면제(초)
	FxMaxConcurrent = 6, -- 한 화면에서 동시에 그리는 공격 연출 수
	FxMaxDistance = 150, -- 이보다 먼 공격 연출은 그리지 않아요
}

-- 스킬 모드 (GDD 6, m6-20). 방 설정이 스킬 모드일 때만 라운드마다 무작위 스킬 하나 — 스킨과 무관.
-- 수치는 스팀판(미터)을 공격과 같은 비율(×3.57)로 옮긴 기본값, 플레이테스트 후 조정.
Config.Skill = {
	MissileSpeed = 64, -- 미사일 속도 (studs/s)
	MissileRange = 107, -- 날아가는 거리
	MissileHitRadius = 2.5, -- 미사일이 지나간 선과 HumanoidRootPart 사이가 이 안이면 맞아요
	MissileKnockHorizontal = 36,
	MissileKnockUp = 16,
	MissileStun = 1.5, -- 넘어짐(초)
	MissileCooldown = 10, -- 다시 쓰기까지(초)
	BreathRange = 20, -- 간장 브레스 거리
	BreathHalfAngle = 35, -- 부채꼴 반각(도)
	BreathHeight = 7, -- 높이 차가 이보다 크면 안 맞아요
	BreathDuration = 1.2, -- 뿜는 시간(초)
	BreathKnockHorizontal = 27,
	BreathKnockUp = 11,
	BreathStun = 1.0,
	BreathCooldown = 12,
	KnockHold = 0.12, -- LinearVelocity를 거는 시간(초)
	MoveExemptExtra = 0.5, -- 이동 감시 면제 = 넘어짐 + 이만큼(초)
	InputMinInterval = 0.2, -- SkillInput 요청 간격 제한(초)
	FxMaxDistance = 220, -- 이보다 먼 연출은 그리지 않아요
}

-- 다이너마이트 맵 아이템 (GDD 6, m6-12). 누구나 줍는 아이템 — 스킨과 무관(다이너마이트 스시는 연출만).
-- 들고 있으면 공격 버튼이 점화 버튼이 돼요. 수치는 기본값, 플레이테스트 후 조정.
Config.Dynamite = {
	Enabled = true,
	-- 유니크 라운드 (사용자 결정 2026-11-10 "매판 폭탄은 짜증나니까"): 결승이 아닌 Race 라운드에서 이 확률로만
	-- "🧨 다이너마이트 라운드"가 되고, 그 라운드에서만 아이템이 떨어져요. Studio에서 보려면 잠깐 1로.
	UniqueChance = 0.10,
	FirstDelay = 12, -- 라운드 시작 뒤 첫 아이템까지(초)
	Interval = 18, -- 그 뒤 아이템 사이(초)
	MaxPerRoom = 2, -- 방 하나에 동시에 있는 다이너마이트(바닥·들고 있음·불붙음 합)
	MinRacers = 2, -- 레이서가 이보다 적으면 안 떨어뜨려요
	PickupRadius = 4.5, -- 이 거리(HumanoidRootPart ↔ 아이템) 안이면 자동으로 주워요
	Lifetime = 25, -- 아무도 안 주우면 사라지는 시간(초)
	DropMinDist = 6, -- 레이서 둘레 이 거리 ~
	DropMaxDist = 12, -- ~ 이 거리에 떨어뜨려요
	-- 떨어뜨릴 자리 바닥 검사 (m6-12 QA P3-2): 위에서 아래로 쏴 처음 닿은 충돌 바닥이 레이서 발 높이 ± 이 값 안이어야 해요.
	-- 허공(틈·코스 밖)·벽 위·벽 속이면 그 자리는 버리고 다른 자리를 DropTries번까지 골라요. 다 안 되면 다음 틱에 다시.
	DropFloorTolerance = 3,
	DropTries = 6,
	Fuse = 10, -- 점화 뒤 폭발까지(초) — 사용자 결정 2026-11-10
	Radius = 12, -- 폭발 반지름 (들고 있던 사람은 늘 포함)
	KnockHorizontal = 60, -- Survival·결승: 바깥으로 튕기는 수평 속도
	KnockUp = 35, -- 위로 튕기는 속도
	KnockHold = 0.15, -- LinearVelocity를 거는 시간(초)
	Stun = 1.5, -- Survival·결승 넘어짐(초)
	MoveExempt = 2.5, -- 이동 감시 면제(초)
	FxMaxDistance = 220, -- 폭발 연출을 그리는 거리
}

-- 연출·소리 튜닝 (m3-09). 친구 테스트 뒤 바꿀 만한 값을 여기 모아요.
Config.Fx = {
	EliminationMaxConcurrent = 6, -- 한 화면에서 동시에 재생하는 남의 탈락 연출 수 (본인 연출은 세지 않아요)
	-- 관전 중 탈락한 사람을 비추는 시간 = Match.EliminationCutscene - 이 값 (서버의 로비 이동보다 먼저 끝나게)
	SpectateHoldMargin = 0.3,
	SfxVolume = 0.7, -- 효과음 SoundGroup 볼륨
	MusicVolume = 0.3, -- 배경음 SoundGroup 볼륨
	SfxMaxDistance = 120, -- 3D 효과음이 들리는 최대 거리 (studs)
	SfxMaxActive = 16, -- 한 클라이언트에서 동시에 울리는 효과음 수 한도
	MapSfxMinInterval = 0.2, -- 같은 장애물 파트·같은 cue가 다시 울리기까지 최소 간격(초)
	NarrowScreenWidth = 900, -- 화면 폭(px)이 이보다 좁으면 음소거 버튼을 아이콘만으로 줄여요
}

-- 플레이스 분리 (m4-11). 사용자가 Match 플레이스를 만들고 id를 넣기 전까지 nil → 한 플레이스 모드(지금과 같음)
Config.Places = {
	LobbyPlaceId = nil :: number?,
	MatchPlaceId = nil :: number?,
}

Config.Teleport = {
	ArrivalTimeout = 20, -- 매치 서버가 멤버 도착을 기다리는 최대 시간(초)
	RestoreWindow = 30, -- 로비로 돌아온 멤버가 같은 방으로 다시 묶이는 시간(초)
	DirectoryRefresh = 5, -- 방 목록을 MemoryStore에 다시 올리는 간격(초)
	DirectoryTtl = 30, -- MemoryStore 방 항목 만료(초)
	MaxRetries = 3, -- 텔레포트 실패(TeleportInitFailed) 때 그 사람만 다시 보내는 횟수
	ManifestTtl = 600, -- MemoryStore 매치 매니페스트 만료(초)
	ResultTtl = 120, -- MemoryStore 매치 결과(로비 단상·복귀 방 정보) 만료(초)
	LaunchTimeout = 60, -- 로비에서 텔레포트를 시작한 뒤 이 시간이 지나도 남아 있는 멤버는 방에서 빼요(초)
	SaveBeforeTeleport = 5, -- 텔레포트 전에 프로필 저장을 기다리는 최대 시간(초)
	SimulateSettle = 5, -- Studio 흉내 모드: 이 시간 동안 새로 들어오는 사람이 없으면 매니페스트를 만들어요(초)
}

-- 저장 (GDD 9.5, m4-07)
Config.Data = {
	StoreName = "PlayerData_v1",
	AutosaveInterval = 60, -- 바뀐 프로필 자동 저장 간격(초)
	SessionLockExpiry = 1800, -- 다른 서버의 세션 잠금을 무시해도 되는 시간(초)
	LoadRetries = 5, -- 잠금이 걸려 있을 때 다시 읽는 횟수 (텔레포트 직후 대비)
	RetryDelay = 2,
	SettingsMinInterval = 0.5, -- SaveSettings 요청 간격 제한(초)
}

-- 밥알 코인 (GDD 9.4, m4-08)
Config.Rewards = {
	RoundPass = 10,
	FinalQualify = 30,
	Win = 100,
	DailyFirstMatch = 50,
}

-- 우승 칭호 (GDD 8). 승수 오름차순
Config.Titles = {
	{ wins = 1, name = "탈출 초밥" },
	{ wins = 10, name = "전설의 참치" },
	{ wins = 100, name = "바다의 왕" },
} :: { { wins: number, name: string } }

-- 화면 크기 대응 (m4-09)
Config.Ui = {
	BaseShortSide = 720, -- 이 짧은 변(px)에서 UIScale 1
	MinScale = 0.6,
	MaxScale = 1.25,
	CompactShortSide = 500, -- 짧은 변이 이하면 휴대폰 배치
	MinTouchSize = 44, -- 터치 버튼 최소 크기(px, 스케일 적용 뒤)
}

-- 스킨 탈의실 (m4-13). 가격·목록은 Shared.Skins
Config.Shop = {
	RequestCooldown = 0.3, -- EquipSkin·BuyWithCoins·BuyWithTokens 요청 간격 제한(초, 세 요청이 같이 써요)
	PurchaseRequestCooldown = 1, -- RequestRobuxPurchase 요청 간격 제한(초, m4-14)
	PurchasePromptHold = 120, -- 결제 창을 띄운 스킨의 코인 해금을 막는 최대 시간(초). 취소·지급되면 바로 풀려요 (m4-14 QA R2)
	ReceiptHistoryMax = 50, -- 프로필에 기억하는 처리한 결제 id 수 (오래된 것부터 지워요, m4-14)
	PurchaseLogStore = "Purchases_v1", -- 구매 기록 DataStore (키 = PurchaseId, m4-14)
}

-- 이벤트 재화 (m5-07, GDD 9.2 시즌 한정). 이벤트 기간(Shared.Seasons)에만 지급
Config.Events = {
	Tokens = { MatchPlayed = 1, RoundPass = 1, FinalQualify = 2, Win = 5, DailyFirstMatch = 3 },
}

-- 우승자 뽑기 티켓 (m5-31, GDD 9.6). 티켓은 우승(Won)으로만 받고 Robux·코인·재화·코드·상품으로 팔거나 주지 않아요.
-- 판단은 Shared.DrawLogic, 뽑기는 ShopService의 DrawTicket. 수치는 기본값 (플레이테스트 후 조정)
Config.Draw = {
	TicketsPerWin = 1, -- 우승 1번에 받는 티켓 (이벤트·VIP여도 같아요)
	MaxTickets = 99, -- 가질 수 있는 최대 장수 (가득이면 우승해도 안 늘어요)
	-- 뽑기 등급별 확률 (합 1, 사용자 결정 2026-10-14). 꽝 없음: 등급을 먼저 뽑고 그 등급 스킨 중 하나(균등).
	-- 스킨이 하나도 없는 등급의 확률은 나머지 등급에 비율대로 나눠요 (DrawLogic.grades — 화면 확률표도 같은 값)
	GradeWeights = {
		Legendary = 0.01,
		Epic = 0.05,
		Rare = 0.15,
		Uncommon = 0.30,
		Common = 0.49,
	} :: { [string]: number },
	-- 이미 가진 스킨이 나오면 그 등급만큼 밥알 코인으로 바꿔 줘요
	DuplicateCoins = {
		Common = 20,
		Uncommon = 40,
		Rare = 80,
		Epic = 150,
		Legendary = 300,
	} :: { [string]: number },
	RequestCooldown = 1, -- DrawTicket 요청 간격(초, Config.Shop.RequestCooldown과 따로 세요)
}

-- 코드 보상 (m5-10). 코드 목록은 서버 전용 CodeConfig가 읽는 로컬 파일 CodeList.luau
-- (저장소가 공개라서 커밋하지 않아요 — src/server/CodeList.example.luau 참고)
Config.Codes = {
	RequestCooldown = 2, -- RedeemCode 요청 간격(초)
	MaxFailures = 8, -- FailureWindow 동안 틀린 코드를 이만큼 넣으면
	FailureWindow = 600, -- (초) 잠시 막아요
	MaxLength = 20,
}

-- 서버 이동 감시 (m4-10)
Config.MovementGuard = {
	SampleInterval = 0.2,
	MaxHorizontalSpeed = 80, -- 다이브·와사비·벨트 밀기를 합친 여유 상한 (studs/s)
	MaxRiseSpeed = 140, -- 와사비 튕김 포함 위로 가는 속도 상한
	Slack = 6, -- 샘플마다 더 허용하는 거리 (studs)
	ExemptAfterServerMove = 1.0, -- 서버가 옮긴/튕긴 뒤 검사하지 않는 시간(초)
	PassBlockAfterViolation = 2, -- 위반 뒤 이 시간 동안 결승선 통과를 받지 않음(초)
	StrikesToLog = 3,
}

-- 혼자 테스트용 설정. 서버 코드는 RunService:IsStudio()일 때만 이 값을 적용해요.
Config.DEBUG = {
	minPlayersToStart = 1,
	-- 맵 id 3~4개를 넣으면 라운드 구성을 그 순서 그대로 써요 (라운드 수 = 목록 길이).
	-- 이때는 2명 이하여도 결승으로 건너뛰지 않고, 혼자여도 모든 라운드를 끝까지 돌아요.
	-- 예: { "soy-swamp", "hot-plate", "rotating-belt", "skewer-showdown" }. 커밋할 때는 nil로.
	forceMapPlan = nil :: { string }?,
	-- forceMapPlan이 nil일 때 플랜(맵 id 3~4개) 목록을 넣으면, 한 서버에서 매치를 시작할 때마다 다음 플랜을 써요.
	-- 혼자 연속 5판으로 6개 맵을 다 돌려 볼 때 (m4-12 AC4). 커밋할 때는 nil로.
	forceMapPlans = nil :: { { string } }?,
	-- true면 Studio에서도 진짜 DataStore에 저장해요 (게임 설정에서 API 접근 허용 필요, m4-07).
	-- false면 Studio에서는 메모리 프로필만 써요 (나가면 사라짐).
	persistDataInStudio = false,
	-- true면 Studio를 매치 서버처럼 돌려요 (m4-11): 접속한 사람 전원을 매니페스트 멤버로 보고 대기실 없이 바로
	-- 매치를 시작하고, 끝나면 텔레포트 대신 로그 + 로비 스폰. 커밋할 때는 false로.
	simulateMatchServer = false,
	-- true면 매치가 끝날 때마다 서버 Output에 한 줄: Workspace 자식 수, 남은 아레나(맵) Model 수, 진행 중 매치 수,
	-- 정리 안 된 라운드 훅 수, 서버 메모리(MB). 연속 매치 안정성 확인용 (m4-12). 커밋할 때는 false로.
	logArenaStats = false,
	-- true면 Studio에서 로벅스 버튼이 상품 id 없이도 켜지고, 누르면 결제 창 없이 가짜 영수증으로 결제 처리 흐름을
	-- 그대로 타요 (m4-14). 저장이 메모리 모드면 메모리에. 실제 서버에서는 무시. 커밋할 때는 false로.
	-- persistDataInStudio와 같이 켜면 운영 저장소에 가짜 기록이 써지니 가짜 결제는 꺼지고 경고만 남겨요 (m4-14 QA R4).
	fakeRobuxInStudio = false,
	-- 결승 연장전 시작을 이 초로 당겨요 (Studio 전용, 혼자·2명 테스트용, m5-01). 커밋할 때는 nil로.
	overtimeAt = nil :: number?,
	-- 이벤트 기간 확인용 "지금 시각"(UTC unix 초, Studio 전용, m5-03). 예: 1792108800 = 할로윈 시작. 커밋할 때는 nil로.
	eventNow = nil :: number?,
	-- true면 Studio에서 게임 패스 없이 VIP로 봐요 (m5-08). 실제 서버에서는 무시. 커밋할 때는 false로.
	fakeVipInStudio = false,
	-- true면 Studio에서 보유와 상관없이 카탈로그의 모든 스킨(판매·시즌·VIP·특)을 입을 수 있어요 (m5-31). 저장된
	-- ownedSkins에는 아무것도 넣지 않고, 뽑기·구매 판단은 저장된 보유만 봐요. 실제 서버에서는 무시하고,
	-- persistDataInStudio와 같이 켜면 꺼져요(경고 한 줄). 구매·뽑기 흐름을 확인할 때만 false로. **커밋 값 true**.
	unlockAllSkinsInStudio = true,
}

return Config
