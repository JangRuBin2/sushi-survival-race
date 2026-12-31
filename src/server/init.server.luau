--!strict
-- 서버 부트스트랩. 서비스는 모두 init() → start() 순서로 불러요.
--   init():  서로 의존하지 않는 준비 (상태 만들기, 리모트 연결)
--   start(): 다른 서비스를 써도 되는 시작 단계
-- DataService가 맨 앞(접속한 사람의 프로필을 가장 먼저 로드), PlaceService 다음, 그 뒤 기존 서비스,
-- 마지막에 M4 서비스 (m4-01). 껍데기 서비스는 각 스펙이 채워요.
-- m5-03: OfferService·CodeService 껍데기를 AdminService 앞에.

local SERVICES = {
	require(script.DataService),
	require(script.PlaceService),
	require(script.RoomService),
	require(script.MatchService),
	require(script.RoundService),
	require(script.EliminationService),
	require(script.AppearanceService),
	require(script.GrabService),
	require(script.AttackService), -- m6-08 공격 (모두 같은 공격, 스킨은 연출만)
	require(script.SkillService), -- m6-20 스킬 모드 (미사일·간장 브레스)
	require(script.DynamiteService), -- m6-12 다이너마이트 맵 아이템 (공격 버튼으로 점화)
	require(script.LobbyService), -- m4-06
	require(script.RewardService), -- m4-08
	require(script.MovementGuardService), -- m4-10
	require(script.ShopService), -- m4-13
	require(script.RobuxShopService), -- m4-14 (ProcessReceipt)
	require(script.OfferService), -- m5-03 껍데기 → m5-08 (RequestOfferPurchase·EquipFx)
	require(script.CodeService), -- m5-03 껍데기 → m5-10 (RedeemCode)
	require(script.AdminService), -- m5-02 (ShopService 다음: 미리보기 슬롯)
}

for _, service in SERVICES do
	service.init()
end
for _, service in SERVICES do
	service.start()
end
