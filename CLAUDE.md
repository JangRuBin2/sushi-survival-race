# CLAUDE.md — Sushi Survival Race

로블록스 라운드제 서바이벌 레이스 게임. 플레이어는 초밥이 되어 젓가락을 피해 달리고, 3~4라운드 뒤 1명만 우승한다.

- 한눈에 보는 게임 소개·맵 도감(캡처): **`docs/GAME-GUIDE.md`** (맵 시트 `docs/overview/maps-all.jpg` ← `tools/make-map-sheet.py`). 맵·기능을 바꾸면 같이 고친다.
- **기획서(단일 진실 공급원): `docs/GDD.md`** — 작업 전에 관련 섹션을 먼저 읽는다. 기획과 다르게 구현해야 하면 사용자에게 먼저 묻는다.
- 사용자와는 **한국어**로 대화한다. 코드 식별자·커밋 메시지는 영어.
- **개선은 스팀판(별도 레포)을 참고한다.** 새 기능·맵·연출을 고칠 때 스팀판에 이미 만든 것이 있는지 먼저 보고, 로블록스에 맞게 옮긴다. 스팀판 레포는 읽기만 한다.

## 현재 상태
- 기획서 **v0.10**(모두의 공격·전설 스킨 4종, 2026-11-10; v0.9 대형 맵·40명 방, 2026-11-08; v0.8 Race 부활, 2026-11-07; v0.7 무료 뽑기·고등어 전설·맵 3차 배치·맵 길이·버튼 위치 편집, 2026-10-14). M0~M4 개발 완료. 마일스톤별 내역·알려진 한계는 **`docs/CHANGELOG.md`**, 진행 상황은 `grep -H "^status:" docs/specs/*.md`.
- **M5 (운영 업데이트) — 개발 스펙 모두 `done`, 사용자 확인 대기** (`ready`·개발 중인 스펙 없음)
  - `done`: m5-01 결승 연장전, m5-02 관리자 스킨 미리보기, m5-03 기반(프로필 v2·시즌·상품·코드 틀), m5-04~06 새 맵 3개, m5-07 시즌 이벤트, m5-08 특별 상품·VIP, m5-09 연출 팩, m5-10 코드 보상, m5-11 관리자 명령, m5-13~19 맵 확장 6개, m5-20 기존 맵 장식 다듬기, m5-21 스킨 기반 v2, m5-22 스킨 10종, m5-24 맵 12개 아트 패스 v2, m5-25 캐릭터 퀄리티(새 기준 몸·얼굴·움직임), m5-28·m5-29 콘셉트 몸 스킨 8종(+ m5-27 견본 연어), m5-30 콘셉트 토핑 퀄리티(상한 70), m5-31 우승자 뽑기권(🎫, 프로필 v3), m5-32 고등어 초밥 [신선](전설·팔딱), **m5-33~39 맵 3차 배치 6개**(기반 + 새 맵, 풀 21개), **m5-40 맵 길이**(Race 6개 코스 연장, Survival 75초 + 60초 서든데스), m5-41 터치 버튼 위치·크기 편집.
  - `done`(추가): m5-23 맵 비주얼 키트·미리보기 렌더러(재QA 통과, 2026-10-15 — 예산이 거의 찬 맵: 튀김 냄비 장식 1495·회전 벨트 1492·등불 다리 조명 24/24), **m5-26 현지화**(키 기반 한국어 + 영어, 그 밖 언어는 자동 번역 → 영어 폴백, 2026-10-15 main 병합. 아래 "현지화 규칙"), **m5-12 콘솔(게임패드) UI**(2026-10-15 main 병합, 아래 "게임패드 UI 규칙").
- **M6 (플레이테스트 반영)** — `in-qa`: **m6-01 Race 부활**(GDD v0.8 — 결승이 아닌 Race에서 정원이 차기 전 낙하·리셋은 탈락 대신 `Config.Race.RespawnDelay` 3초 뒤 출발점 부활, Player 속성 `Attributes.RespawnAt` → 클라이언트 `RespawnCountdown` 가운데 3·2·1. Survival·결승 그대로, 나간 사람은 부활 없음). Studio 확인 DEV-SETUP 3-16.
  - `in-qa`(2026-11-09 main 병합): **m6-02 대형 맵 기반**(방 인원 32·40, 25~40명 통과 0.60·0.45·0.40, 맵 `capacity`/`minPlayers` + 인원 맞춤 판 계획 `Rules.buildRoundPlan`, `PlacePayload.MAX_MEMBERS` 40, 장식 예산 `Large`), **m6-03~07 대형 맵 5개**(아래 표). 제안서 Q1~Q5는 답 없이 권장안. Studio 확인 DEV-SETUP 3-17.
  - `in-qa`(2026-11-15, 브랜치 `claude/practice-mode`): **m6-13 🏃 1인 연습 모드** — 로비 "연습" → 맵 고르기(`ui/PracticeDialog`) → 리모트 `StartPractice` → 비공개 1인 방(`room.practiceMapId`, 텔레포트 없이 이 서버) → `MatchService.runPractice` 한 라운드(결승 아님·구제 없음 `round.noRescue`, **MatchEvents 없음 = 보상·뽑기권·단상 없음**) → 방 닫힘. Studio 확인 DEV-SETUP 3-19.
  - `in-qa`(2026-11-10, 같은 브랜치): **m6-12 🧨 다이너마이트 라운드**(결승 아닌 Race 10% 유니크 라운드, 맵 아이템 → 10초 뒤 폭발 → 출발점). m6-11 다이너마이트 스시(스킨, 연출 `Kaboom`).
  - `in-qa`(2026-11-10, 같은 브랜치): **m6-10 천사·악마 스시**(고등어와 같은 등급 — 전설 R$ 199 + 뽑기, 연출 `HolyHalo`·`DemonFlame`).
  - `in-qa`(2026-11-10, 같은 브랜치): **m6-09 마법소녀 스시**(전설 R$ 199 + 뽑기, 오리지널 디자인, 공격 연출 `StarRibbon`).
  - `in-qa`(2026-11-10, 브랜치 `claude/gracious-curie-tl82em`): **m6-08 모두의 공격 + 전설 스킨 4종**(main PR 리뷰 대기, GDD v0.10 — F·L2·모바일 💥 버튼, 반지름 10 튕김 + 1초 넘어짐, 쿨다운 8·면역 2, 스킨은 연출만. 드래곤·용·제트기·섀도 제트 스시 R$ 199 + 뽑기 전설). 아래 "공격 · 연출 규칙". Studio 확인 DEV-SETUP 3-18.
  - `in-qa`(2026-12-31, 쌓인 브랜치 `claude/m6-15-jelly-motion` → `m6-16-race-checkpoints` → `m6-17-map-textures` → `m6-18-surf-race` → `m6-19-shari-fight` → `m6-20-skill-mode`): 스팀판에서 가져온 말랑한 움직임·Race 체크포인트·바닥 텍스처(id는 사용자가 적음)·새 맵 2개·스킬 모드(GDD v0.11). Studio 확인 DEV-SETUP 3-23.
- **사용자 차례**: Studio 확인(`docs/DEV-SETUP.md` 3-7~3-18), Future 조명·R15 고정 확인, 기본값 결정, 소리 고르기, Race 완주·한 판 시간 실측(m5-40 AC9·AC12), 코드 목록, 퍼블리시·Match 플레이스·상품 만들기(고등어 R$ 199 포함)·현지화 CSV 업로드, 비공개 테스트. 전체는 **[`docs/USER-TODO.md`](docs/USER-TODO.md)**(결정은 그 파일 "답변 기록").
- **다음 단계**: 사용자 Studio 확인·플레이테스트 결과 반영(planner가 스펙·GDD, developer가 Config·코드, 영어 뽑기 등급 이름 결정 m5-26 B7 포함) → 비공개 테스트 → 공개. 콘솔 출시는 3-15 확인 뒤 사용자가 켬(USER-TODO C4).
- 들어간 것: 방 시스템, 한 판 흐름, 관전, 계란초밥 캐릭터(새 기준 몸·작은 움직임), 탈락·우승·소개 연출, 다이브·잡기, 소리(대부분 무음 — 사용자가 id를 고름), 회전초밥집 로비·우승자 단상, DataStore 저장(세션 잠금, 프로필 v3), 밥알 코인·승수·칭호, 휴대폰 UI(터치 버튼 위치 편집), 서버 이동 감시, 로비/매치 플레이스 분리, 스킨 49종·탈의실, 💥 모두의 공격(스킨별 연출, m6-08), 🎫 우승자 뽑기(무료), 로벅스 결제, 결승 연장전, 맵 26개(기존 12개 아트 패스 v2, Race 45~55초 길이, 대형 맵 5개·40명 방), 맵별 조명(Future), 시즌 이벤트·이벤트 재화, 🎁 특별 상품·VIP 패스, 연출 팩 2종, 🎟 코드 보상, 관리자 "🛠" 패널(미리보기·명령), 한국어·영어 현지화(관리자 패널 제외), 게임패드·콘솔 UI(방향키·A·B로 모든 창, TV 안전 여백).
- 검토 대기 제안서는 `docs/proposals/`(사용자 승인 전, GDD 미반영). 참고 자료 `docs/REFERENCE-*.md` — 맵 아트는 **`docs/REFERENCE-map-art-direction.md`(필수)**, 그 밖에 large-maps(대형 맵·40명, 제안서 `docs/proposals/large-maps.md` — 권장안으로 m6-02~07 구현)·map-production·m5-maps·party-royale·roblox-monetization·final-overtime·console-ui·emotes.

## 맵 풀 (28개, 전부 랜덤 판 풀 — 대형 5개는 예상 인원 12명 이상 라운드만)
| 종류 | id |
|---|---|
| Race (9) | `rotating-belt` 회전 벨트 · `soy-swamp` 간장 늪 & 와사비 산 · `ramen-rapids` 라멘 국물 급류 · `dessert-fridge` 디저트 냉장고 · `bouncy-castle-maze` 방방 미로 · `lantern-bridge` 등불 다리 건너기 · `dish-sink` 깨끗하게! 설거지통 · `space-conveyor` 우주 회전초밥 · `surf-race` 파도타기 |
| Survival (8) | `hot-plate` 뜨거운 철판 · `chef-board` 셰프의 도마 · `tempura-pot` 튀김 냄비 탈출 · `giant-jenga` 와르르 나무 블록 · `cat-cafe-shelves` 고양이 카페 캣타워 · `rice-cooker` 초대형 밥솥 · `fish-market` 수산시장 · `shari-fight` 샤리싸움(공격 버튼 = 밥풀 던지기) |
| 대형 Race (3, m6) | `sushi-counter-crossing` 초밥집 카운터 대횡단 · `bento-door-dash` 도시락 뚜껑 대탈출 · `pantry-shelf-dash` 팬트리 선반 대질주 |
| 대형 Survival (2, m6) | `lazy-susan` 중식당 회전 원판 · `banquet-sweep` 연회상 쟁반 쓸기 |
| Final (6) | `skewer-showdown` 회전 꼬치 쇼다운 · `ikura-bombs` 연어알 폭탄 접시 · `tug-of-war-platform` 줄다리기 발판 · `claw-machine-prize` 인형뽑기 기계 속 · `tea-garden` 찻잎 정원 · `onsen-claw` 온천탕 인형뽑기 |

- **대형 맵**(m6-02): 맵 모듈 `capacity = 40`·`minPlayers = 12`(`Config.Maps.LargeCapacity`/`LargeMinPlayers`, 기존 맵은 `StandardCapacity` 24), 스폰 40(전부 판정 바닥 위), 폭 72~96, `Art.BUDGET = "Large"`. 판 계획은 라운드 예상 인원에 맞는 맵만 고른다(`Rules.fitsCount`·`roundCounts`). 서버 start 테스트는 공용 하네스 `tests/lib/LargeMapHarness.luau`.
- 시간 제한(m5-40): Race 90초·Final 90초(+연장전)는 `Config.TimeLimit` 그대로. **Survival 9개(대형 2 포함)는 맵 모듈의 `timeLimit = 75`**(보통 `Logic.TIME_LIMIT`, 수산시장은 숫자 그대로. 기존 5개는 `Logic.SUDDEN_DEATH_AT = 60`부터 서든데스, 새 2개는 자기 일정) — `Config.TimeLimit.Survival` 60은 바꾸지 않았고 지금 그 값을 쓰는 Survival 맵은 없다. 새 Survival 맵도 `timeLimit`을 직접 둔다. Race는 빠른 사람 45~55초 목표(코스 약 240~470 studs, 맵별 `Logic.estimateClearTime`).

## 스킨 · 상점 규칙
- 스킨은 **겉모습만** 바꾼다. 크기·히트박스·속도는 모두 같다(히트박스·발바닥 `SushiBody.GROUND_OFFSET` 하나). 능력치 판매 없음. 초밥이 아닌 음식·캐릭터도 세계관에 맞으면 된다(v0.6).
- **유료 뽑기 없음, 무료 뽑기만**(GDD v0.7 9.1·9.6, m5-31): 🎫 우승자 뽑기권은 **우승(`Won`)으로만** 얻고(1장, 상한 99) Robux·코인·이벤트 재화·코드·특별 상품·VIP로 **팔거나 주지 않는다**. 뽑기 자체를 돈·재화로 할 수 없고, 확률을 올리는 상품·보장권·천장도 없다. 꽝 없음 — 등급 확률 전설 1 / 영웅 5 / 희귀 15 / 고급 30 / 일반 49%(`Config.Draw.GradeWeights`, 등급 안에서 균등), 이미 가진 스킨이면 등급별 🍚 20/40/80/150/300. 확률은 뽑기 화면에 공개(화면 = 서버 `DrawLogic.grades`, 빈 등급은 나머지에 비율대로). 판단은 순수 `DrawLogic`, 지급은 `ShopService`의 `DrawTicket`이 `DataService.update` 한 번(`saveNow` 안 함 — 무료 보상).
- **등급별 한도**(m5-21, `SushiBody.EFFECT_BUDGET`·`BOUNDS_TOLERANCE`, `Skins.validate`가 서버 시작 때 검사): 효과 일반·레어 1개 / 에픽·전설 2개(종류 Fire·Sparkles·Smoke·Glow), 외곽 상자 일반·레어 ±15% / 에픽·전설 ±25%. 몸 파츠 모양에 Wedge 허용. 일반 스킨은 기준 몸(`SushiBody.BASE_NAMES` 22개, m5-25)을 그대로 쓰고 파츠 ≤ `SushiBody.PART_BUDGET`(40).
- **콘셉트 몸 예외**(`Skin.conceptBody`, `Skins.CONCEPT_BODY_IDS` = `SushiBody.CONCEPT_BODY` 18종): 넓은 밥 + 작은 눈·팔·다리 몸(`SushiConceptSample`, 표정 6종 Default·Happy·Flustered·Hurt·Angry·Sad). 파츠 상한 **70**(m5-30), **`fresh-mackerel`·`dragon-sushi`·`sky-dragon-sushi`·`magical-girl-sushi`·`angel-sushi`·`dynamite-sushi`는 80**(제트기 2종·`devil-sushi`는 70, m6-08~11 `LEGEND_RULES`). **`faceHidden`**(`dynamite-sushi`만, 사용자 요청 "얼굴 없이 다이너마이트만"): 얼굴 가림 검사에서 빠지고 대신 얼굴이 정말 가려졌는지 테스트 — 게임 코드는 이 칸을 읽지 않는다·외곽은 concept-salmon 기준 ±25%·이름표 높이 **4.8**(`SushiBody.nameTagHeight(id)`, 나머지 3.6 — Body `NameTagHeight` 속성은 클라이언트 이름표 위치에만 쓰고 권한 판단에 안 씀). 스킨 id 분기 없이 이 표로만 다르게 한다.
- **특 스킨**(뽑기 전용 9종 `concept-*`, 이름 "○○ (특)"): `drawGrade`가 있고 다른 얻는 길(robux·coins·tokens·season·vipOnly·productId)이 없다(`Skins.isDrawOnly`), 내부 `tier = "Basic"`, **무료 아님**(`Skins.isFree`는 계란초밥만). 뽑기 풀 = `drawGrade`가 있는 스킨(`Skins.DRAW_IDS` 18). **"`drawGrade` + `robux`" 스킨은 전설 9종** — 고등어 초밥 [신선](`fresh-mackerel`, m5-32), m6-08 드래곤·용·제트기·섀도 제트 스시(`ConceptDragon`·`ConceptJet`), m6-09 마법소녀 스시(`ConceptMagicalGirl`), m6-10 천사·악마 스시(`ConceptAngelDevil`), m6-11 다이너마이트 스시(`ConceptDynamite`). 전설 R$ 199 판매와 뽑기 전설(등급 1%, 스킨마다 약 0.11%)이 같이 있고 보통 판매 규칙(`Skins.TIER_ROBUX`)을 따른다. 뽑기 등급(일반·고급·희귀·영웅·전설)은 상점 등급과 다른 말이다.
- 캐릭터 외형은 **`AppearanceService.applyAppearance` 한 곳**에서만 입힌다. `Attributes.AppearanceId`를 쓰는 곳도 여기뿐. 인형(탈락·우승 연출·단상·탈의실·뽑기 화면)은 `SushiBody.build`로 따로 만든다. 캐릭터 움직임(숨쉬기·깜빡임·걸음·고등어 팔딱 `CharacterAnimLogic.fishPose`)은 클라이언트 로컬(`CharacterFxController`, 인형은 `DollAnimator`)이고 판정과 무관.
- 카탈로그 `shared/Skins.luau` **49종**: 기본 1(계란초밥) + 판매 34(일반 8·레어 7·에픽 5·전설 14 — 고등어·m6-08 전설 4·m6-09 마법소녀·m6-10 천사·악마·m6-11 다이너마이트 포함) + 시즌 4(`season`, 기간에만 — 호박 초밥·산타 새우 R$ 99, 유령 계란초밥·트리 마키 이벤트 재화 80) + VIP 전용 1(`vip-gold-tamago`, `vipOnly`) + 특 9(뽑기 전용). **가격 A안**: 로벅스 29/59/99/199, 코인 일반 300 / 레어 900, 에픽·전설은 로벅스만. 코인을 로벅스로 파는 상품은 만들지 않는다.
- **Studio 전부 입기**(`Config.DEBUG.unlockAllSkinsInStudio`, 커밋 값 `true`): Studio에서 보유와 상관없이 모든 스킨을 입을 수 있다. `ownedSkins`에는 아무것도 넣지 않고 뽑기·구매 판단은 저장된 보유만 본다. 실서버에서는 무시, `persistDataInStudio = true`면 꺼짐(경고 한 줄).
- 로벅스 결제는 `RobuxShopService`의 `ProcessReceipt` **하나**(특별 상품도 `OfferService`가 `setOfferPort`로 "무엇을 주는지"만 등록). 프로필 `saveNow` 성공 → 구매 기록(`Purchases_v1`, 키 PurchaseId) 성공일 때만 `PurchaseGranted`. 판단은 순수 `ReceiptLogic`·`OfferLogic`. 상품 id는 사용자가 만든 뒤 `Skins.luau`·`Offers.luau`에.
- **특별 상품**(m5-08, `shared/Offers.luau`): 스타터 팩·에픽/전설 세트·연출 2종(개발자 상품), VIP 패스(게임 패스). **VIP 영구 스킨은 `UserOwnsGamePassAsync`가 true일 때만** 지급(구매 이벤트만 믿지 않음). VIP 혜택은 겉모습뿐(👑·[VIP]·금박 스킨, 코인 배수 없음). `Attributes.Vip`·`EliminationFx`·`VictoryFx`는 서버만 달고 권한 판단에 쓰지 않는다.
- 이벤트 재화(🍬/⭐)는 `Shared.Seasons` 기간에만 서버가 지급·차감(`BuyWithTokens`). "지금 시각"은 서버 `Seasons.now` — `DEBUG.eventNow`는 Studio에서만.
- 달리는 중(소개 포함)·탈락 연출·우승 연출 중에는 장착·해금·연출 장착·뽑기를 거절한다(`ShopService.isLocked`). 터치 버튼 위치 편집(m5-41)도 레이서로 배치된 동안은 클라이언트가 막는다.
- Studio 가짜 결제(`fakeRobuxInStudio`)·가짜 VIP(`fakeVipInStudio`)는 `persistDataInStudio`와 같이 켜면 꺼진다(운영 저장소에 가짜 기록 금지).

## 공격 · 연출 규칙 (m6-08)
- **공격은 모두 같다**(`Config.Attack`). 판정은 서버 `AttackService` + 순수 `AttackLogic`(대상·튕김·쿨다운·면역), 입력 `AttackInput()`(인자 없음) → 같은 방에 `AttackFx`. 판정 코드에 스킨 id·`AppearanceId` 금지(테스트가 막음) — 스킨별 수치는 GDD 9.1을 바꾸는 결정이라 사용자에게 먼저 묻는다.
- **특정 작품 캐릭터를 닮은 요청**(메가트론 → 오리지널 제트기 m6-08, 세일러문을 닮은 그림 → 오리지널 마법소녀 m6-09)은 장르만 쓰고 이름·상징·배색을 바꾼 오리지널로 만든다. 그런 그림은 저장소에 넣지 않고, 작품 이름이 없음을 테스트로 고정한다.
- **스킨은 연출만**: 스킨 → 연출은 `AttackFxLogic.STYLE_BY_SKIN` 표 하나, 그리기는 클라이언트 `AttackFxController`(이 클라이언트 전용 Anchored 파츠, 연출마다 폴더째 정리, 동시 6·거리 150). 넘어짐 "@_@"는 기존 `PlatformStand` 처리가 한다. 캐릭터 실제 비행은 넣지 않는다(판정 붕괴).
- **🧨 다이너마이트 라운드**(m6-12): 결승 아닌 Race의 `Config.Dynamite.UniqueChance`(10%)만 유니크 라운드(`RoundService.modifierOf`, 맵 속성 `RoundModifier`) → `DynamiteService`가 아이템을 떨어뜨리고, 들고 있으면 `AttackInput`이 점화(`tryLight`가 공격보다 먼저). 폭발은 `RoundService.sendToStart`(Race 부활 흐름) 또는 공용 `Knockback`. 누구나 쓰는 아이템이라 스킨 id는 연출(`DynamiteFxController`)에만. 스펙 `docs/specs/m6-12-dynamite-round.md`.
- **스킬 모드**(m6-20, 방 설정 `skillMode`): `RoundService.prepareRound`가 라운드마다 스킬을 나눠 주고(`skillOf`) 판정은 `SkillService` + 순수 `SkillLogic`. 맞은 뒤 면역은 공격과 공유(`AttackService.markHit`). 판정에 스킨 id 금지는 공격과 같다.
- 터치 버튼은 4개(`TouchLayoutLogic.NAMES`에 `attack`, 저장 모양 v1 + 선택 칸 — 예전 3버튼 저장값 호환).
- 자세한 구조·새 연출 더하는 법: **`docs/REFERENCE-attack-fx.md`**.

## 코드 보상 규칙 (m5-10)
- **진짜 코드는 커밋하지 않는다**(저장소 공개). 서버 전용 로더 `src/server/CodeConfig.luau`(커밋)가 로컬 `src/server/CodeList.luau`(`.gitignore`, 형식은 `CodeList.example.luau`)를 읽는다. 없으면 빈 목록 + 경고. 문서·테스트의 예시 코드(`SUSHI2026`, `SPOOKYSUSHI`, `EXAMPLE2026` 등)는 실제 코드로 쓰지 않는다.
- 판단은 순수 `CodeLogic`, 지급은 `CodeService`가 `DataService.update` 한 번. 남용 방지: 요청 간격 2초, 10분 안 실패 8번이면 잠금(`Config.Codes`).

## 관리자 (테스트 도구) 규칙 (m5-02, m5-11)
- 관리자 판단은 **서버만**, 접속할 때 `AdminLogic.isAdmin`으로 한 번 계산해 `AdminService`의 표(`admins[UserId]`)에 두고 리모트마다 다시 본다. 입력은 `player.UserId`, `RunService:IsStudio()`, `game.CreatorType/CreatorId`, 서버 전용 `src/server/AdminConfig.luau`뿐. 이름·클라이언트 속성으로는 판단하지 않는다. 규칙: Studio + `StudioAllAdmins`면 누구나, 실서버는 `LiveEnabled`이고 `UserId > 0`이고 (`UserIds` 목록 또는 `IncludeOwner` + 개인 계정 소유자). 지금 목록 `{ 11402290839 }`.
- **비밀번호·PIN·키 입력 방식은 금지**(계정 탈취 위험, Roblox 커뮤니티 기준 위반). 관리자 목록은 `Shared.Config`에 두지 않는다. `Attributes.IsAdmin`은 패널을 만들지 말지만 정하고 권한이 아니다.
- 미리보기(스킨·연출)는 **경제에 기록하지 않는다**: `ShopService`의 메모리 슬롯(`setPreview`/`getPreview`)과 Player 속성만. 외형 순서는 `AdminLogic.pickAppearance`(미리보기 > 장착 > 계란초밥). 서버 간 유지는 MemoryStore `AdminPreview_v1`(키 `u_<UserId>`, 1시간). `AdminService` 소스에는 `DataService`·`ShopLogic`·`ReceiptLogic`·`PurchaseLog`·`RewardService`가 없어야 한다(테스트가 고정) — 경제를 건드리는 명령은 `AdminCommands`(첫 명령 때 lazy require).
- **명령 등급**(`AdminLogic.commandTier`/`canRun`): `Info`(`info`, `fx` 미리보기) = 실서버에서도 됨 / `Test`(`start`, `plan`) = Studio만 / `StudioOnly`(`coins`, `tokens`, `tickets`, `resetprofile`) = Studio만이고 **`persistDataInStudio = true`면 거절**("저장을 켠 Studio에서는 쓸 수 없어요"). 실서버에서 Test·StudioOnly를 켜는 설정은 없다(사용자 결정). 명령은 부른 사람 본인에게만. 로그 `[Admin] 이름(UserId) <명령> <값> -> ok|<이유>`.

## 현지화 규칙 (m5-26)
- 플레이어에게 보이는 문구는 **전부 `src/shared/Localization/Strings.csv`의 키**로 쓴다(열 `Key,Source,Context,Example,en` — Source = 한국어 원문, en = 우리 영어). 클라이언트는 `Loc.t(key, args)`(등수는 `Loc.tPlace`, 서버 값은 `Loc.text`), 순수 로직·서버는 `LocalizeLogic.text(key, args)`로 `LocText`를 만든다. 키는 바꾸지 않는다(클라우드 번역이 키에 붙음) — 문구를 고치면 같은 키의 Source/en만. 폴백: 번역기(`GetTranslatorForPlayerAsync`) → 카탈로그 en → Source(`LocalizeLogic.choose`). 관리자 "🛠" 패널·명령·`AdminLogic` 문구와 `warn`/`print` 로그는 제외(한국어 유지).
- **src에 한국어 문자열 리터럴 금지**(관리자 파일·주석·`warn`/`print`/`error`/`assert` 줄 제외). 허용은 `tests/localization.spec.luau` 맨 위 `KOREAN_ALLOWLIST`(지금 `PlaceService` "Studio 매치" 1줄)와 `DATA_SOURCES`(Skins·Offers·Seasons·FxCatalog·`Config.Titles`·`EliminationCutsceneLogic` 대사·맵 `displayName`/`rule` — CSV Source와 같아야 함)뿐이고 테스트가 고정한다. 새 맵·스킨·상품·시즌·문구는 CSV 행도 같이 넣는다(빠진 키·안 쓰는 키·원문 불일치는 `localization.spec` AC4·AC5가 막음).
- **서버는 문장이 아니라 `LocText`/숫자**를 보낸다: 리모트 오류 `err: LocText?`, `RedeemCode`의 `message`, `Notice(message: LocText, kind)`(kind 항상), 순수 로직 `message(reason)`(모르는 이유는 `common.err.retry`). 서버 판단은 문자열·`LocText`에 의존하지 않는다(서버에 `isLocText` 사용 없음). 기본 방 이름은 `nameIsDefault` + 방장 DisplayName, 칭호 속성 `Attributes.Title`은 기준 승수 숫자. `Kick` 문구만 서버 `ServerLoc.render`가 고른다.
- **숫자 + 단위는 한 키**(사용자 규칙): "{wins}승" / "Wins: {wins}"처럼 단위까지 자리표시자를 가진 한 키로, 코드가 숫자에 한국어 단위를 붙이지 않는다(`m5-26-phase2` "규칙" 테스트). 원문은 인자 뒤에 바뀌는 조사를 쓰지 않는다("🍚 {price} · 해금"), `.btn` 키 en 16자·`.tab` 10자 이하(`long-ok` 예외).
- **동적 키**는 `LocalizeLogic.DYNAMIC_KEY_PATTERNS` 모양만, `Loc` 도우미로만 만든다: `map.<mapId>.name|rule`, `skin.<skinId>.name`, `skin.<skinId>.speech.<n>`, `tier.<Tier>`, `shop.drawGrade.<Grade>`(뽑기 등급, `Loc.drawGradeName`), `offer.<offerId>.name|blurb|perk.<n>`, `fx.<fxId>.name`, `season.<eventId>.name|token`, `title.w<wins>`, `reward.reason.<RewardReason>`, `date.month.<n>`, `cutscene.line.<group>.<n>`.
- **월드 글씨**(서버가 만드는 BillboardGui·SurfaceGui 글씨)는 `WorldText.mark(label, key)` — 빈 글씨 + `Attributes.LocKey` + 태그 `LocalizedWorldText`, 클라이언트 `WorldTextController`가 채운다. 인자가 있으면 단상처럼 숫자·이름 속성(`WinnerName`·`WinnerWins`)을 따로 달고 클라이언트가 조합. 사람 이름·방 이름·숫자 타이머 같은 글씨는 `AutoLocalize = false`(`RoomUiKit` label·button·textBox는 기본 false).

## 게임패드 UI 규칙 (m5-12)
- **패드 모드** = 마지막 입력이 `Gamepad1~8`(`GamepadNavLogic.isGamepadInput`/`modeFor` — 마우스·터치·키보드면 끔, 글자 칸 입력 중 키보드는 유지). 기기가 아니라 입력으로 정해서 PC에 꽂은 패드도 같다. 10피트 기기(`GuiService:IsTenFootInterface()`)에서만 추가로 `UiScaleController.attach`가 화면 ScreenGui마다(위쪽 바 gui 제외) 5% `UIPadding`(`TvSafePadding`)·채팅 창 끄기(`ChatTagController`). 패드 모드가 아니면 `GamepadNav`는 아무것도 하지 않는다.
- **잠금 기준은 탈의실 버튼(`ShopController.canShow`)과 같다**(`GamepadNavLogic.navAllowed`, 테스트가 모든 조합을 고정): 카운트다운·소개·달리는 중(내 레이서)·우승 연출이면 선택 지움 + `GuiNavigationEnabled = false` + (패드면) 열린 창 닫기 → A·B·X·R2는 게임 조작만. 관전·대기석·라운드 결과는 풀림. 클라이언트 UI 편의일 뿐 권한이 아니다(서버 `ShopService.isLocked` 그대로).
- 패드 모드에서는 **⚙ 버튼·터치 버튼 편집을 숨긴다**(`SettingsButton`, `TouchLayoutEditor.open()` 거절, 편집 중 패드를 쓰면 저장 없이 취소 — GDD 6 "게임패드 해당 없음").
- **새 화면·창은 `GamepadNav`에 등록**: 만들 때 한 번 `GamepadNav.window`(B로 닫히는 창)·`page`(로비·대기실 같은 기본 화면)·`anchor`(Select로 고를 버튼), 탭이 있으면 LB/RB(`GamepadNavLogic.nextTab`, 끝에서 멈춤). render·루프 안에서 부르지 않는다. 창 열림은 "조상까지 보이는가"로 판단하고 B = 맨 위 창 닫기 → 연 버튼으로 선택 복귀. 힌트 문구는 `gamepad.hint.*` 키.

## 브랜치 전략 (2026-11-10)
- **`develop`**(개발 통합 — 기능 브랜치 PR은 여기로) → **`main`**(개발 완료·퍼블리시 가능) → **`release`**(지금 Roblox에 퍼블리시된 것, 퍼블리시마다 태그 `live-YYYY-MM-DD`). 핫픽스는 `release`에서 따서 세 곳에 모두 반영. 에이전트는 `main`·`release`에 직접 push하지 않는다. 자세한 건 `docs/WORKFLOW.md` "브랜치 전략".

## 역할 분담 (에이전트 협업)
기획 `planner` · 개발 `developer` · QA `qa` · 문서화 `docs-writer` 서브에이전트가 `.claude/agents/`에 있다.
작업은 **스펙 파일(`docs/specs/`) → 구현 → QA 리포트(`docs/qa/`) → 문서 반영** 순서로 파일을 통해 넘긴다.
흐름, 상태값, 파일 소유권, 실행 방법은 **`docs/WORKFLOW.md`**를 따른다. 역할별 작업 기록은 `docs/<역할>/`.
- **세션이 끝날 수 있으니 커밋할 때마다 자기 브랜치를 push하고 인계 메모를 남긴다.** 로컬 세션이 끝나면 클라우드 세션(`claude --cloud`)이 이어받는다 — `docs/WORKFLOW.md` "클라우드 세션으로 인계".

## 확정된 기획 요약 (자세한 건 GDD)
- **방 시스템**: 방장이 최대 인원(4/8/12/16/24/32/40), 공개/비공개(4자리 코드)를 설정. 최소 4명이면 방장이 시작, 정원이 차면 자동 시작.
- **라운드 수**: 시작 인원 4~8명 → 3라운드, 9~40명 → 4라운드(25~40명은 통과 비율 0.60·0.45·0.40, v0.9). 한 판 4~5분.
- **통과 인원**: `clamp(round(시작 × 비율), 2, 시작 - 1)`. 비율 3라운드 [0.60, 0.50, 결승], 4라운드 [0.65, 0.55, 0.50, 결승]. 결승 전 남은 인원 ≤ 2면 바로 결승. 코드(`Rules.qualifyCount`)는 "시작"을 **그 라운드를 시작할 때 살아 있는 인원**으로 계산한다.
- **맵**: 라운드마다 맵이 바뀐다. 첫 라운드는 항상 Race, 마지막은 항상 Final, 한 판에 같은 맵 중복 없음, 4라운드면 Survival 최소 1번.
- **결승**: 생존형. 1명이 남는 순간 우승, 같은 순간 다 떨어지면 더 높이 버틴 사람(리셋·퇴장이 섞이면 그쪽이 더 나쁜 등수). **연장전**(결승 = 마지막 라운드에서만): 90초에 맵의 `overtime` 훅 → `Config.Final.CollapseDuration`(20초) 안에 설 곳이 모두 사라짐 → 늦게 떨어진 사람 우승. 안전 상한 150초(+`HardCapMargin` 40)에 가장 높이 있는 1명 우승. **Survival** 시간 종료(75초)면 버틴 사람 전원 통과. Race 통과자는 대기석(로비 스폰)으로.
- **Race 부활**(m6-01, v0.8): 결승이 아닌 Race 라운드는 정원이 차기 전 낙하·리셋·사망이 탈락이 아니라 3초 뒤 처음 스폰에서 다시 달림(`RoundLogic.respawns`, `RoundService.startRespawn`). 기다리는 동안 맵·잡기·이동 감시에는 레이서로 안 보이고, 정원 마감·시간 종료면 부활 대기자도 남은 사람으로 탈락(출발점 진행도). 방을 나가거나 캐릭터가 안 생기면 `queueFall(..., force = true)`로 바로 탈락.
- **결승 진출 2명 보장**: 결승 전 라운드에서 낙하로 살아남을 사람이 2명 아래가 되면 더 멀리/높이 간 사람부터 구제. 리셋·퇴장은 구제 없음. 혼자 남으면 바로 부전승. 우승자는 항상 `Won`을 받은 사람이다.
- **보상**: 라운드 통과 +10, 결승 출발 +30, 우승 +100 + 🎫 뽑기권 1장(`Config.Draw`), 하루 첫 판 +50(UTC). 이벤트 기간에는 재화도(`Config.Events.Tokens`). 칭호 1승 "탈출 초밥", 10승 "전설의 참치", 100승 "바다의 왕".
- **판정은 전부 서버**(결승선, 탈락, 순위, 코인, 구매, 코드, 이동 감시). 클라이언트는 입력·UI·연출만(얼음 관성 이동처럼 판정 없는 이동 보정 포함).

## 기술 스택과 구조
- Roblox Studio + **Rojo**, 언어 **Luau** (`src/`는 전부 `--!strict`, 타입 검사는 luau-lsp 새 검사기). 조명은 **Future**(`default.project.json` Lighting, Studio에서 한 번 확인 — USER-TODO B1-1).
- 맵 판정은 **코드로 생성한 지오메트리**, 아트도 코드 장식(`MapKit`) + 선택적인 사용자 Studio 장식(`assets/map-art/<id>.rbxm`).
- **플레이스**: `PlaceService.role()` = `"Single"`(Studio 또는 `Config.Places` 비어 있음) / `"Lobby"` / `"Match"`. 한 플레이스 모드에서는 방마다 아레나를 좌표를 띄워 따로 생성(`Config.Arena`: 높이 300, 슬롯 간격 2000). 분리 모드는 MemoryStore 매니페스트(키 PrivateServerId)를 믿는다.

```
default.project.json     # Rojo 트리, Lighting(Future), Baseplate·LobbySpawn, ServerStorage.MapArt ← assets/map-art
rokit.toml               # rojo 7.7.1, stylua 2.5.2, selene 0.32.0, lune 0.10.5, luau-lsp 1.70.1
types/                   # luau-lsp Roblox 정의(커밋), README.md
assets/map-art/          # 사용자 Studio 장식 <맵 id>.rbxm (장식 전용)
tools/                   # render-map.luau(맵, m5-23) · render-character.luau(캐릭터, m5-25 — --sample·--pose·sheet-compare)
                         # + render/(Shims, Scene, Raster, Materials, Png, Sheet, LayoutCheck)
src/
  server/            -> ServerScriptService.Server
    init.server.luau     # 모든 서비스 init() 다음 start()
    DataService          # 프로필 DataStore(PlayerData_v1), 세션 잠금, update/saveNow/onLoaded/setViewExtra, SaveSettings(칸별 간격)
    PlaceService  PlaceBackend  RoomDirectory  RoomService(forceStart)  MatchService(setNextPlan)  MatchEvents
    RoundService         # prepareRound → run/cancel. 맵 Model에 Arena 태그, 결승 연장전 루프
    EliminationService  CharacterUtil  AppearanceService  GrabService  AttackService(m6-08)  SkillService(스킬 모드, m6-20)  DynamiteService  Knockback(m6-12)  MovementGuardService
    LobbyService         # 로비 건물·조명·단상·시즌 장식 (Match 역할이면 안 지음)
    RewardService        # 코인·승수·칭호·이벤트 재화 (MatchEvents 구독)
    ShopService          # EquipSkin, BuyWithCoins, BuyWithTokens, DrawTicket(🎫 뽑기, m5-31), 장착 resolver, 미리보기 슬롯, isLocked, Studio 전부 입기
    RobuxShopService  PurchaseLog          # ProcessReceipt(유일), 구매 기록 Purchases_v1
    OfferService         # RequestOfferPurchase, EquipFx, VIP 확인 (m5-08)
    CodeService  CodeConfig  CodeList.example   # RedeemCode, 코드 로더 (CodeList.luau는 .gitignore)
    AdminConfig  AdminService  AdminCommands    # 관리자 목록(서버 전용)·판단 표·리모트, 명령 실행
    ServerLoc            # Kick 문구만 서버에서 고름 (m5-26)
  client/            -> StarterPlayerScripts.Client
    init.client.luau  CameraDirector  ProfileStore  PriceCache(지역 가격 캐시)  Sfx
    Loc                  # 화면 문구의 유일한 출입구(t·tPlace·text·도우미, 번역기 + 폴백, m5-26). init에서 맨 먼저
    ui/                  # Lobby*, Room*, Hud*, Spectate*, Coin*, Shop*(탈의실·이벤트·🎫 특 탭), DrawScreen(🎫 뽑기 화면, m5-31),
                         # Offer*(🎁 상점), Code*(🎟 코드), Admin*(🛠 미리보기·명령 탭), ChatTagController([VIP]), UiScaleController,
                         # SettingsButton(⚙ 메뉴)·TouchLayoutEditor(버튼 위치 편집, m5-41), GamepadNav(게임패드 내비·힌트 줄, m5-12)
    fx/                  # CharacterFxController(캐릭터 움직임·이름표), FishRig·DollAnimator(고등어 관절·인형 움직임, m5-32),
                         # EliminationCutscene*, Intro*, VictoryCutscene*, CutsceneProps, VictoryProps,
                         # LobbyFxController(단상 이름표), MapLightingController(맵별 조명), MapDecorFxController(장식 움직임),
                         # WorldTextController(서버 월드 글씨 → Loc, m5-26), AttackFxController(스킨별 공격 연출·전투 가면, m6-08), DynamiteFxController(🧨 표시·폭발, m6-12)
    input/               # Dive*, Grab*, Attack*(m6-08), IceController(얼음 관성, m5-06), TouchLayoutController(점프·다이브·잡기·공격 배치, m5-41)
  shared/            -> ReplicatedStorage.Shared
    Config  Remotes(RemoteFunction 17 + RemoteEvent 16 = 33)  Types  Attributes   # 공용 파일
    Rules  RoundLogic  RoomLogic  SpectateLogic  Cleanup  CameraPriority
    SushiBody  SushiConceptSample(콘셉트 몸)  ConceptMackerel  SushiPose  PartMath  CharacterAnimLogic   # 캐릭터 몸·움직임
    Skins  ShopLogic  DrawLogic  DrawScreenLayout  ReceiptLogic  Seasons  Offers  OfferLogic  FxCatalog  CodeLogic  AdminLogic
    ProfileSchema(v3)  ProfileLogic  RewardLogic  PlaceRole  PlacePayload  RoomDirectoryLogic  MoveExempt  MovementGuardLogic
    LobbyLayout  UiLayout  TouchLayoutLogic  GamepadNavLogic(m5-12)  IntroLayout  EliminationCutsceneLogic  IntroCameraLogic  VictoryCutsceneLogic
    DiveLogic  GrabLogic  GrabInputLogic  AttackLogic  AttackFxLogic(m6-08)  DynamiteLogic(m6-12)  IceLogic  SfxCues  SfxLibrary
    LocalizeLogic(순수: 키·CSV·format·choose·동적 키)  WorldText(월드 글씨 키 표시)  PodiumLogic(단상 이름표)
    Localization/Strings.csv   # 문구 카탈로그 → LocalizationTable (클라우드 표에도 같은 파일 업로드)
    maps/
      init.luau  MapTypes.luau                     # 맵 풀(ALL), 공통 인터페이스 + validate
      MapKit  MapKitLogic(Standard·Extended·Large 예산)  MapKitShapes  MapFxPresets  MapDecorAnimLogic  MapDecorTags  MapLighting  MapLightingLogic  MapSfx  MapSfxLogic
      <Map>.luau (+ <Map>Layout / <Map>Logic / <Map>Art)   # 맵 28개 (위 표). 판정 상수는 Layout, 순수 계산은 Logic, 장식은 Art
tests/               # 순수 로직·가짜 Roblox 테스트 (177개 파일 2563개, 2026-11-10 m6-08~12 브랜치). spec 하나: `lune run tests/run-one <이름>.spec`. init.luau 실행기, lib/, fixtures/
docs/
  GDD.md  WORKFLOW.md  CHANGELOG.md  DEV-SETUP.md  USER-TODO.md  REFERENCE-*.md
  specs/  qa/  proposals/  renders/<mapId>/·renders/characters/(커밋한 before/after PNG)
  planner/  developer/  docs-writer/  playtest/
```

### 맵 모듈 공통 인터페이스 (`shared/maps/MapTypes.luau`)
```lua
export type MapModule = {
  id: string, kind: "Race" | "Survival" | "Final", displayName: string,
  rule: string,                              -- 라운드 소개 한 줄 규칙
  timeLimit: number?,                        -- 없으면 Config.TimeLimit[kind]
  build: (origin: CFrame) -> Model,          -- 판정 지오메트리 + 장식 (Spawns 폴더 필수)
  start: (ctx: RoundContext) -> (),          -- 장애물 가동, 판정 → ctx.pass / ctx.eliminate
  cleanup: ((ctx: RoundContext) -> ())?,     -- ctx.cleanup에 안 넣은 것만
  overtime: ((ctx: RoundContext, info: OvertimeInfo) -> ())?,  -- 결승 연장전. kind == "Final"이면 필수
  attack: ((ctx: RoundContext, player: Player) -> boolean)?,  -- 이 맵만의 공격 (m6-19). true면 보통 공격 안 나감
  inPool: boolean?,                          -- false면 랜덤 판에서 빠짐(강제 플랜·Maps.get만). 지금 28개 모두 풀
  lighting: MapLighting.MapLighting?,        -- 맵 조명 분위기 (m5-23). 보통 Art.LIGHTING
  capacity: number?, minPlayers: number?,    -- 받을 인원(없으면 24)·최소 예상 인원(m6-02, 대형 맵 40·12)
}
export type OvertimeInfo = { collapseDuration: number }
export type RoundContext = {
  model: Model, origin: CFrame, rng: Random, targetCount: number,
  cleanup: Cleanup.Cleanup, isActive: () -> boolean,
  getRacers: () -> { Player },               -- 스폰에 배치된, 아직 통과/탈락하지 않은 플레이어
  pass: (player: Player) -> (), eliminate: (player: Player) -> (),
}
```
- `Spawns` 폴더에 `capacity`개(기존 24·대형 40) BasePart, **모두 판정 바닥 위**(테스트로 확인). 코스는 `origin`의 앞쪽(로컬 -Z)으로 — 시간 종료 때 Race 순위 축.
- 라운드 종료 판정은 `RoundLogic`(순수). 맵은 `ctx.pass`/`ctx.eliminate`만 부르고, 한 판정 틱의 탈락은 한 묶음. 결승 여부는 "마지막 라운드인가"로 정한다. 점수: Race 진행도(로컬 -Z), Survival·Final 높이.
- 맵 상태는 모듈이 아니라 `ctx`/`start` 지역 변수(또는 `ctx` 키 표)에 둔다 — 한 서버에서 여러 방이 같은 맵을 동시에 돌린다. 장애물은 `CollectionService` 태그로, `start`에서 **`ctx.model` 하위의 태그 파츠만** 동작시킨다. 태그 이름은 각 맵 모듈 상단(예: `Conveyor`, `HotTile`, `IkuraTile`, `Ice`·`Jelly`·`ColdFan`, `BounceFloor`, `TugOfWarPlatform` …).
- **이동 감시 면제**: 서버가 캐릭터를 순간적으로 튕기거나 옮기면(넉백, 와사비·젤리·방방 바닥 튕김, 폭탄·기름·고양이·수세미·운석·밥솥 끓어오름·증기·얼음 블록·생선·찻잔·충격파 넉백, 젓가락 집기·놓기) `MoveExempt.mark(character, seconds?)`. 벨트·급류·기울기·바람(송풍구)·접시 회전·우주 레일 같은 **연속 밀기에는 달지 않는다**.
- **연장전 훅**: 결승에서 시간 제한이 되면 `RoundService`가 별도 스레드로 **한 번** 부른다. 맵은 `collapseDuration`초 안에 **어떤 레이서도 안전하게 설 수 없게**(바닥 제거·충돌 끄기 — 매달리기·턱·높은 곳 버티기 자리도 없게, m5-18 B1 교훈) 만든다. 훅 안에서 `task.wait` 금지, 일정은 `task.delay`/`task.spawn`을 `ctx.cleanup`에. 훅이 실패해도 안전 상한이 마무리한다.
- GDD 11절의 인터페이스 표기는 개요이고, 실제 계약은 `MapTypes.luau`다.

### 맵 장식 · 아트 규칙 (m4-01, m5-23)
- 아트 작업 전 **`docs/REFERENCE-map-art-direction.md`**(세계 컨셉 "작은 초밥, 거대한 주방", 색·재질·조명·밀도·가독성, 11절 체크리스트 18개)를 읽는다. **렌더 → 글로 비평 → 고침 → 다시 렌더를 최소 3회**(12절), 첫/마지막 렌더는 `docs/renders/<mapId>/before-*.png`·`after-*.png`로 커밋.
- 장식은 `<Map>Art.luau`의 `DecorSpec` 목록(순수 데이터) → `MapKit.buildDecor`(Anchored, 충돌·쿼리·터치 없음). 판정 파츠의 크기·위치·CanCollide는 아트 때문에 바꾸지 않는다. 목록에 하나라도 틀린 항목이 있으면 **그 맵 장식 전체를 건너뛴다**.
- 조명·파티클·움직임은 **선언형**: `light = { kind = "Point"|"Spot"|"Surface", … }`, `particle = "<MapFxPresets 이름>"`(+`particleRate`), `anim = { kind = "Spin"|"Bob"|"Sway"|"Pulse", period, amount?, axis? }`(클라이언트 로컬 — 판정 파츠·판정 파츠와 같이 움직이는 장식에는 금지). 모양은 `MapKitShapes`(roundedBox·bevelBox·rimDisc·ring·capsule·lipTrim·scatter·transform), 색은 `MapKitLogic.PALETTE`·`shades`.
- **SurfaceLight range ≤ 16**(Roblox가 자름, Point·Spot ≤ 60). 그림자 조명은 좁은 SpotLight에만. 빛은 보이는 원인 파츠(등·램프)에 붙인다.
- **예산** `MapKitLogic.BUDGETS`: Standard 파츠 600·파티클 8·조명 12·그림자 조명 1·움직임 40(기본), **Extended 1500·16·24·2·80**(아트 패스 맵이 `Art.BUDGET = "Extended"`로 고르고 맵 테스트가 `checkBudget(Art.decor(), "Extended")`), **Large 2200·20·32·2·120**(대형 맵, m6-02). 런타임 경고는 Large 기준.
- **맵별 조명**: 맵 모듈의 `lighting`(보통 `Art.LIGHTING`, 기존 맵은 `MapLighting.PRESETS[id]`) → 클라이언트 `MapLightingController`가 카메라가 있는 아레나(판정 파츠 상자 + 40, `IntroCamera` 점 포함) 조명으로 1.2초 섞어 바꾸고, 나오면 로비 조명. 서버 `Lighting`은 로비 값만. **소개 카메라 점은 아레나 상자 + 40 안**에 두고 지오메트리를 뚫지 않게.
- 새 맵은 안개 패널(큰 반투명 판)을 쓰지 않는다 — Atmosphere는 `lighting`으로. `build` 끝에서 `MapKit.introCamera`와 `MapKit.attachStudioArt(model, id, origin)`.

## 규칙
- **공용 파일**(`shared/Config.luau`, `shared/Remotes.luau`, `shared/Types.luau`, `shared/Attributes.luau`, `shared/maps/init.luau`, `shared/maps/MapTypes.luau`, `default.project.json`, `src/server/init.server.luau`, `src/client/init.client.luau`, `rokit.toml`)은 **병렬 작업 중에는 스펙에 지정된 한 에이전트만 수정**한다.
- 순수 로직은 Roblox API에 의존하지 않게 분리하고 `tests/`에 테스트를 둔다.
- 클라이언트에서 온 리모트 인자는 서버에서 항상 검증한다 (타입, 범위, 길이, 방 소속, 방장 여부, 요청 간격). 서버 → 클라이언트 이벤트는 서버가 `OnServerEvent`를 듣지 않는다.
- 데이터 변경은 `DataService.update`(동기) 안에서만. 결제처럼 "저장된 뒤에만" 끝나야 하는 일은 `saveNow`의 결과를 본다. Studio는 기본으로 메모리 저장이다.
- **디버그 설정** (`Config.DEBUG`, 서버는 `RunService:IsStudio()`일 때만 적용). **커밋할 때는 아래 기본값** — 테스트가 커밋 값을 고정한다. 사용법은 `docs/DEV-SETUP.md` 3-9·3-10.
  - `minPlayersToStart = 1`, `forceMapPlan = nil`, `forceMapPlans = nil`, `persistDataInStudio = false`, `simulateMatchServer = false`, `logArenaStats = false`, `fakeRobuxInStudio = false`, `overtimeAt = nil`, `eventNow = nil`(UTC 초, 시즌 확인), `fakeVipInStudio = false`, **`unlockAllSkinsInStudio = true`**(Studio 전부 입기 — 구매·뽑기 흐름을 볼 때만 false).
  - 관리자 설정 `src/server/AdminConfig.luau`: 커밋 값 `StudioAllAdmins = true`(비관리자 화면 확인 때만 false), `LiveEnabled = true`(사용자 확정, 공개 출시 전 재확인).

## 검증 (작업 끝내기 전에 반드시, 5단계)
도구는 `rokit.toml`에 버전이 고정돼 있다. 처음 한 번(그리고 도구가 추가되면) `rokit install` (Windows: `~/.rokit/bin`이 PATH에 있어야 함).
```bash
rojo build -o build.rbxl       # 1. 프로젝트 구조 확인 (build.rbxl은 커밋하지 않음)
stylua --check src tests tools # 2. 포맷/문법 (고칠 때는 stylua src tests tools)
selene src                     # 3. 린트
lune run tests                 # 4. 테스트 — 마지막 줄 "N passed, 0 failed"를 읽는다 (실패가 있으면 끝 코드 1)
rojo sourcemap default.project.json -o sourcemap.json
luau-lsp analyze --platform roblox --sourcemap sourcemap.json --definitions "@roblox=types/globalTypes.None.d.luau" --flag:LuauSolverV2=true src   # 5. 타입 검사 (끝 코드 0)
```
- `lune run tests`는 실패가 하나라도 있으면(또는 spec 파일이 없으면) 끝 코드 1이다(`tests/init.luau`). 끝 코드만 믿지 말고 마지막 요약 줄의 `0 failed`도 확인한다(예전 문서의 "실패가 있어도 끝 코드 0"은 틀린 설명이었음).
- 캐릭터 모습 확인(Studio 없이): `lune run tools/render-character <skinId|all> [--view …] [--light studio|lobby|both]` → `build/renders/characters/`(DEV-SETUP 2-2).
- 맵 모습 확인(Studio 없이): `lune run tools/render-map <mapId|all> [--view intro|overview|eye|top|mobile|all] [--quality fast|high]` → `build/renders/<mapId>/*.png` + `stats.txt`(예산·`void%`). 근사 렌더러라 최종 판단은 Studio. 사용법·한계는 `docs/DEV-SETUP.md` 2-1.
- **도구를 받을 수 없는 환경(클라우드 세션 등)에서는 돌리지 못한 단계를 "타입 검사 못 함"처럼 보고에 분명히 적는다.** 돌려 보지 않은 것을 통과로 적지 않는다.
- **클라우드 세션**: `bash tools/cloud/install-tools.sh`로 같은 버전 도구를 받는다. 프록시 인증서 때문에 `selene src`가 Roblox API 덤프를 못 받으니(`error when getting API dump`) `(cd tools/cloud && selene --config selene.toml ../../src)` 근사 std로 돌리고 보고에 "근사 std(Roblox API 검사 없음)"라고 적는다. 프록시 해제·TLS 검증 끄기 금지. 자세한 건 **`docs/DEV-SETUP.md` 6절**. spec 하나만: `lune run tests/run-one <이름>.spec`.
- 스튜디오에서 직접 확인이 필요한 부분은 **사용자에게 무엇을 어떻게 테스트하면 되는지** 구체적으로 알려준다. 마일스톤별 확인 목록은 `docs/DEV-SETUP.md`, 사용자가 손으로 할 일은 `docs/USER-TODO.md`.

## 병렬 개발
서로 다른 파일을 건드리는 스펙은 worktree를 나눠 동시에 개발한다 (`claude --worktree <이름>`, Rojo 포트는 worktree마다 34872, 34873, ...). 자세한 건 `docs/WORKFLOW.md`.
공용 파일을 바꾸는 기반 스펙(m4-01, m5-03, m5-13 등)은 `main`에서 먼저 하고, 맵·기능 스펙은 worktree로 나눈다. 따로 QA를 통과한 브랜치가 병합에서 처음 만나 깨질 수 있으니(m4-09 B1, m5-08 병합 뒤 m5-03-qa) 병합 뒤에도 검증을 다시 돌린다.
