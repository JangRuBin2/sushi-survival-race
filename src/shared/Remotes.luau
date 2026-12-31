--!strict
-- 리모트 목록. 이름은 여기서만 정의해요 (병렬 작업 중에는 한 에이전트만 수정).
-- 서버가 처음 require할 때 만들고, 클라이언트는 만들어질 때까지 기다려요.
-- 데이터 모양은 Types.luau 참고. 클라이언트가 보낸 인자는 서버에서 항상 검증해요.
--
-- 화면 문구는 문장이 아니라 LocText { key, args }로 보내요 (m5-26, 클라이언트가 Loc.text로 그 사람 언어로 만들어요).
-- 예외: AdminPreviewSkin·AdminCommand는 관리자 전용이라 한국어 문자열 그대로예요.
--
-- 클라이언트 → 서버 요청 (RemoteFunction, 반환: ok: boolean, err: LocText?)
--   CreateRoom(settings: RoomSettings)
--   JoinRoom(roomId: string)
--   JoinByCode(code: string)
--   QuickJoin()
--   LeaveRoom()            방 대기실에서 나가기, 탈락 후 "로비로"
--   StartRoom()            방장만
--   StartPractice(mapId: string)  1인 연습 (m6-13, RoomService: 방 없음·맵 풀 검증). 비공개 1인 방을 만들고 바로 출발
--   EquipSkin(skinId: string)     보유한 스킨 입기 (m4-13, ShopService: 라운드·연출 중 거절, Config.Shop.RequestCooldown)
--   BuyWithCoins(skinId: string)  일반·레어 스킨 코인 해금 + 자동 장착 (m4-13, ShopService)
--   RequestRobuxPurchase(skinId: string)  로벅스 결제 창 열기 (m4-14, RobuxShopService: 상품·미보유·저장 가능 검증,
--                                 Config.Shop.PurchaseRequestCooldown). 지급은 ProcessReceipt가 해요
--   AdminPreviewSkin(skinId: string?)  테스트용 관리자 스킨 미리보기 (m5-02, AdminService: 서버 관리자 표·간격·카탈로그·잠금 검증,
--                                 nil·""면 끄기). 프로필·코인·결제 기록에 쓰지 않아요
--   BuyWithTokens(skinId: string)          이벤트 재화로 시즌 무료 스킨 교환 (m5-07, ShopService)
--   RequestOfferPurchase(offerId: string)  상품(묶음·연출) 결제 창 열기 (m5-08, OfferService)
--   EquipFx(slot: string, fxId: string?)   연출 입기 — slot "Elimination"|"Victory", nil·""면 벗기 (m5-08, OfferService)
--   RedeemCode(code: string)               코드 보상 받기 (m5-10, CodeService. 목록은 서버 전용). 반환 (ok, message: LocText)
--   AdminCommand(command: string, args: { any }?)  관리자 명령 (m5-11, AdminService: 관리자·등급 검증). 반환 문구는 한국어 문자열
--   DrawTicket()                           🎫 우승자 티켓 1장으로 뽑기 (m5-31, ShopService: 요청 간격
--                                 Config.Draw.RequestCooldown·잠금·저장 가능 검증, 인자는 받지 않아요). 반환
--                                 (ok, err: LocText?, result: DrawResult?) — 확률·결과는 서버만 정해요
--
-- 서버 → 클라이언트 알림 (RemoteEvent)
--   RoomList(rooms: { RoomListing })         로비에 있는 플레이어에게 공개 방 목록
--   RoomUpdated(room: RoomSnapshot?)         내 방 상태 (nil이면 방에서 나감)
--   MatchPhase(phase: MatchPhaseInfo)        매치 상태 머신 단계가 바뀔 때 (mapName·rule은 한국어 폴백, 클라이언트는 mapId로 Loc.mapName/mapRule)
--   RoundProgress(progress: RoundProgress)   통과 인원 / 목표 인원 바
--   PlayerResult(result: PlayerResult)       누군가 통과/탈락/우승했을 때
--   MapSfx(cue: string, part: BasePart?, position: Vector3)  장애물 소리 (m3-09, 그 방 사람에게만 — 방을 모르면 모든 클라이언트. 소리는 클라이언트 Sfx가 내요)
--   ProfileUpdated(view: ProfileView)        내 프로필이 로드되거나 바뀔 때, 본인에게만 (m4-01, DataService)
--   RewardGranted(grant: RewardGrant)        코인을 받을 때, 본인에게만 (m4-08, RewardService)
--   Notice(message: LocText, kind: NoticeKind)  짧은 안내 한 줄, 본인에게만 (m4-11: 텔레포트 실패·서버 이동 중 등).
--                                            kind는 항상 보내요 (m5-26, 문구로 색 고르기 폐지)
--   AttackFx(info: AttackFxInfo)             누군가 공격했을 때 그 방 사람에게 (m6-08, AttackService). 연출만 — 판정은 이미 서버가 했어요.
--                                            스킨은 보내지 않아요 — 클라이언트가 공격자 캐릭터의 AppearanceId로 연출을 골라요
--   DynamiteFx(info: DynamiteFxInfo)         다이너마이트 폭발 (m6-12, DynamiteService) — 그 방 사람에게. 연출만(판정은 서버가 끝냄)
--   SkillFx(info: SkillFxInfo)               스킬 사용·미사일 끝 (m6-20, SkillService) — 그 방 사람에게. 연출만
--
-- 클라이언트 → 서버 알림 (RemoteEvent, 반환 없음. 서버가 타입·요청 간격을 검증해요)
--   GrabInput(holding: boolean)              잡기 버튼 누름(true)/뗌(false) (m3-07, Config.Grab.InputMinInterval)
--   AttackInput()                            공격 버튼 누름 (m6-08, 인자 없음. 서버가 간격 Config.Attack.InputMinInterval·쿨다운·레이서 여부 검증)
--   SkillInput()                             스킬 버튼 누름 (m6-20, 인자 없음. 서버가 간격 Config.Skill.InputMinInterval·쿨다운·레이서·받은 스킬 검증)
--   SaveSettings(patch: SettingsPatch)       설정 부분 저장 { muteLevel?: 1~3 정수, touchLayout?: { bucket, layout | reset } } (m4-01, m5-41: 틀리면 전체 무시, 칸마다 Config.Data.SettingsMinInterval)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FUNCTIONS = {
	"CreateRoom",
	"JoinRoom",
	"JoinByCode",
	"QuickJoin",
	"LeaveRoom",
	"StartRoom",
	"EquipSkin",
	"BuyWithCoins",
	"RequestRobuxPurchase",
	"AdminPreviewSkin",
	"BuyWithTokens",
	"RequestOfferPurchase",
	"EquipFx",
	"RedeemCode",
	"AdminCommand",
	"DrawTicket",
	"StartPractice",
}
local EVENTS = {
	"RoomList",
	"RoomUpdated",
	"MatchPhase",
	"RoundProgress",
	"PlayerResult",
	"GrabInput",
	"MapSfx",
	"ProfileUpdated",
	"RewardGranted",
	"SaveSettings",
	"Notice",
	"AttackInput", -- m6-08
	"AttackFx", -- m6-08
	"DynamiteFx", -- m6-12
	"SkillInput", -- m6-20
	"SkillFx", -- m6-20
}

local FOLDER_NAME = "Remotes"

local folder: Folder
if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for _, name in FUNCTIONS do
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in EVENTS do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

local Remotes = {}

function Remotes.fn(name: string): RemoteFunction
	assert(table.find(FUNCTIONS, name), `unknown remote function {name}`)
	return folder:WaitForChild(name) :: RemoteFunction
end

function Remotes.event(name: string): RemoteEvent
	assert(table.find(EVENTS, name), `unknown remote event {name}`)
	return folder:WaitForChild(name) :: RemoteEvent
end

return Remotes
