--!strict
-- 클라이언트 부트스트랩. 클라이언트는 입력·UI·연출만 담당하고 판정은 하지 않아요.
-- 컨트롤러는 모두 start(gui)를 가져요. 카메라는 직접 바꾸지 않고 CameraDirector에 요청해요.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- 서버가 리모트를 만들 때까지 기다려요
require(ReplicatedStorage.Shared.Remotes)

-- 맨 먼저: 화면 문구는 모두 Loc을 거쳐요 (m5-26). 번역기를 최대 3초 기다리고, 못 받으면 내장 카탈로그로
require(script.Loc).init()

local gui = require(script.ui.LobbyController).start()

local CONTROLLERS = {
	require(script.ProfileStore), -- 맨 먼저: 다른 컨트롤러가 ProfileStore.get/changed를 읽어요 (m4-01)
	require(script.Sfx), -- 그다음: 다른 컨트롤러가 Sfx.play를 불러요
	require(script.input.TouchLayoutController), -- m5-41 터치 버튼 배치 (다이브·잡기·관전보다 먼저)
	require(script.ui.HudController),
	require(script.ui.SpectateController),
	require(script.fx.CharacterFxController),
	require(script.fx.EliminationCutsceneController),
	require(script.fx.IntroController),
	require(script.fx.VictoryCutsceneController),
	require(script.input.DiveController),
	require(script.input.GrabController),
	require(script.input.AttackController), -- m6-08 공격 입력 (F·L2·모바일 버튼)
	require(script.fx.AttackFxController), -- m6-08 공격 연출 (스킨별)
	require(script.input.SkillController), -- m6-20 스킬 모드 입력·내 스킬 표시 (Q·R1·모바일 버튼)
	require(script.fx.SkillFxController), -- m6-20 스킬 연출 (미사일·간장 브레스)
	require(script.fx.DynamiteFxController), -- m6-12 다이너마이트 (들고 있음·카운트다운·폭발)
	require(script.ui.UiScaleController), -- m4-09
	require(script.ui.CoinController), -- m4-08
	require(script.fx.LobbyFxController), -- m4-06
	require(script.fx.WorldTextController), -- m5-26 서버가 키만 단 월드 글씨 (와사비 "매워!!")
	require(script.ui.ShopController), -- m4-13
	require(script.ui.AdminController), -- m5-02 (관리자에게만 패널을 만들어요)
	-- m5-03 껍데기 (각 스펙이 채워요)
	require(script.ui.OfferController), -- m5-08 "🎁 상점"
	require(script.ui.CodeController), -- m5-10 "🎟 코드"
	require(script.ui.ChatTagController), -- m5-08 [VIP] 채팅 태그
	require(script.input.IceController), -- m5-06 얼음 관성
	require(script.fx.MapDecorFxController), -- m5-20 맵 장식 로컬 애니메이션
	require(script.fx.MapLightingController), -- m5-23 맵 조명 분위기
	require(script.ui.SettingsButton), -- m5-41 ⚙ (터치 기기만) → 버튼 위치 편집
	require(script.ui.GamepadNav), -- m5-12 게임패드 UI 내비게이션 (화면들이 만들 때 등록해 둔 창을 다뤄요)
}

for _, controller in CONTROLLERS do
	controller.start(gui)
end
