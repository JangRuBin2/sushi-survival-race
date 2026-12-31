--!strict
-- 여러 기능이 같이 쓰는 Instance 속성 이름 (상수만). 이름을 바꾸려면 여기만 바꿔요.

local Attributes = {
	-- 캐릭터 Model
	AppearanceId = "AppearanceId", -- string: 입은 스킨 id (AppearanceService.applyAppearance, m3-02)
	GrabbedBy = "GrabbedBy", -- number: 나를 잡은 사람의 userId (m3-07)
	GrabbingUserId = "GrabbingUserId", -- number: 내가 잡고 있는 사람의 userId (m3-07)
	-- boolean: 캐릭터 아래에 붙이는 보이는 파츠·Decal(또는 그 조상)에 true로 달면 외형 숨김에서 빠져요 (m3-09).
	-- AppearanceService는 SushiBody 밖의 BasePart·Decal을 전부 숨겨요 — 보여야 하는 걸 붙일 때 이걸 달아요.
	KeepVisible = "KeepVisible",
	Title = "Title", -- number: 머리 위 이름표에 붙는 우승 칭호의 기준 승수 (1/10/100, Config.Titles. 서버가 달아요, m4-08).
	-- m5-26: 서버는 칭호 문장 대신 숫자만 달고 클라이언트가 Loc.titleName으로 그 사람 언어로 써요 (옛 서버의 한국어 이름 문자열도 읽어요)
	-- number (workspace:GetServerTimeNow() 기준): 서버가 캐릭터를 옮기거나 튕긴 뒤 이동 감시(m4-10)가
	-- 검사하지 않는 시각. MoveExempt.mark로만 달아요 (m4-01).
	MoveExemptUntil = "MoveExemptUntil",

	-- GuiButton 또는 그 조상 GuiObject·ScreenGui (m3-09)
	NoClickSfx = "NoClickSfx", -- boolean: true면 누를 때 Sfx "ButtonClick"을 내지 않아요 (조작 버튼)

	-- Workspace (서버가 PlaceService.init에서 달아요, m4-11)
	PlaceRole = "PlaceRole", -- string: "Single" | "Lobby" | "Match" — 클라이언트가 매치 서버에서 로비 UI를 숨겨요

	-- Player (서버만 달아요, m5-02 테스트용 관리자)
	-- boolean: 관리자면 true (아니면 없음). 클라이언트는 관리자 패널을 만들지만 정해요 — 권한은 서버 관리자 표로만 판단해요.
	IsAdmin = "IsAdmin",
	AdminPreview = "AdminPreview", -- string: 미리보기로 입은 스킨 id (끄면 없음). 관리자 패널 강조용 (ShopService.setPreview)

	-- Player (서버 RoundService만 달아요, m6-01 Race 부활). number (workspace:GetServerTimeNow() 기준):
	-- 출발점에서 다시 달리기 시작하는 시각. 부활을 기다리는 동안만 있고 다시 출발하거나 라운드가 끝나면 지워요.
	-- 클라이언트 RespawnCountdown이 화면 가운데 카운트다운으로만 써요 — 권한·판정에는 쓰지 않아요.
	RespawnAt = "RespawnAt",
	-- number (서버 RoundService만, m6-16): 이번 라운드에서 지나온 마지막 체크포인트 번호. 없으면 출발점에서 부활해요.
	-- 화면 알림·카운트다운 문구에만 써요 — 부활 자리는 서버 표로 정해요.
	Checkpoint = "Checkpoint",

	-- Player (서버 AttackService와 맵 공격 훅(m6-19)만 달아요, m6-08). number (workspace:GetServerTimeNow() 기준): 다음 공격을 쓸 수 있는 시각.
	-- 클라이언트 공격 버튼의 남은 초 표시에만 써요 — 쿨다운 판단은 서버 AttackLogic 북으로만 해요.
	AttackReadyAt = "AttackReadyAt",
	-- Player (서버만, m6-20 스킬 모드). 표시용 — 판단은 서버 표로만 해요.
	Skill = "Skill", -- string: 이번 라운드에 받은 스킬 ("Missile"·"SoyBreath"), 일반 모드·라운드 밖이면 없음 (RoundService)
	SkillReadyAt = "SkillReadyAt", -- number (서버 시각): 스킬을 다시 쓸 수 있는 시각 (SkillService)
	-- Player (서버 DynamiteService만 달아요, m6-12). 표시용 — 판단은 서버 표로만 해요.
	HeldItem = "HeldItem", -- string: 들고 있는 아이템 ("Dynamite"), 없으면 없음. 공격 버튼이 🧨 점화로 바뀌어요
	DynamiteFuseAt = "DynamiteFuseAt", -- number (서버 시각): 불붙인 다이너마이트가 터지는 시각. 머리 위 카운트다운

	-- Player (서버만 달아요, m5-03). 화면 표시용이에요 — 권한·소유 판단에는 쓰지 않아요 (그건 서버 프로필·게임 패스 확인).
	Vip = "Vip", -- boolean: VIP 게임 패스가 있으면 true (아니면 없음). 이름표 👑·채팅 태그 (m5-08)
	EliminationFx = "EliminationFx", -- string: 입은 탈락 연출 id (없으면 기본). 모든 클라이언트가 연출을 고를 때 읽어요 (m5-09)
	VictoryFx = "VictoryFx", -- string: 입은 우승 연출 id (없으면 기본) (m5-09)

	-- Workspace.Lobby.Podium 폴더 (서버 LobbyService가 달아요, m5-26 2단계). 서버는 문장을 만들지 않고 값만 둬요 —
	-- 클라이언트 LobbyFxController가 PodiumLogic.view → Loc으로 이름표를 채워요. (인형 속성은 LobbyLayout.WINNER_ATTRS)
	WinnerName = "WinnerName", -- string: 가장 최근 우승자 DisplayName (아직 없으면 없음)
	WinnerWins = "WinnerWins", -- number: 그 사람 승수 (프로필을 못 읽었으면 없음 — 이름만 보여요)

	-- 서버가 만든 월드 글씨 TextLabel (WorldText.mark, m5-26 2단계)
	LocKey = "LocKey", -- string: Strings.csv 키. 클라이언트 WorldTextController가 Loc.t(키)로 채워요

	-- 라운드 맵 Model (RoundService.prepareRound가 Workspace에 넣기 전에 달아요)
	RoomId = "RoomId", -- string: 이 맵을 쓰는 방
	RoundIndex = "RoundIndex", -- number: 몇 번째 라운드인지 (1부터)
	MapId = "MapId", -- string: 맵 모듈 id
	-- string: 유니크 라운드 ("Dynamite", m6-12). 보통 라운드면 없음. 클라이언트 표시용 — 판정은 RoundService.modifierOf
	RoundModifier = "RoundModifier",
}

return Attributes
