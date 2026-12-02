# 할머니의 장독대 — 시험판

Godot 4로 만드는 복원 + 이야기 게임 「할머니의 장독대」의 첫 시험판입니다.
PC(Windows)와 안드로이드에서 같은 프로젝트로 돌아가도록 세로 화면(720×1280)으로 만들었습니다.

- 시나리오 원본: Claude Docs 「할머니의 장독대 — 전체 시나리오」 3판
- 엔진: Godot 4.3 이상 (Compatibility 렌더러, 저사양 안드로이드 고려)
- 그림: 외부 이미지 없이 코드로 그린 수채화풍 일러스트(`scripts/art/art.gd`)와 종이 질감 셰이더(`shaders/paper_overlay.gdshader`)
- 소리: 외부 음원 없이 코드로 합성한 빗소리와 효과음(`scripts/audio/sfx.gd`)

## 시험판에 들어 있는 것 (0.4)

| 장면 | 플레이 |
|---|---|
| 프롤로그 P-1 「소나기」 | 2001년, 할머니 옆에서 작은 장독 뚜껑 닫기 |
| 프롤로그 P-2~4 | 권고사직, 부고, 유언 카드와 편지 #1 |
| 1장 머지 홈 | 위: 고쳐지는 집 / 가운데: 이야기 할 일 + 주민 부탁 / 아래: 7×7 머지 보드 |

**핵심 루프**: 헛간·우물·텃밭을 눌러 재료를 꺼낸다 → 같은 재료 둘을 겹쳐 합친다 → 할 일 재료가 모이면 완료
→ 직접 고치기 미니게임 → 고친 곳을 크게 확대한 '전 → 후' 연출 → 이야기 한 토막.

**0.4에서 더한 것**
- 덮인 보드: 위쪽 23칸이 잡초(1번)와 깨진 기와(2번)로 덮여 있다. 바로 옆에서 합칠 때마다 걷히고 숨은 재료나 상자가 나온다
- 할머니의 낡은 상자: 열면 재료와 엽전이 쏟아지고 '할머니의 기억' 조각이 하나씩 나온다(1장 8조각, 다 모으면 보상)
- 주민 부탁: 순자·이장·하람이 얼굴과 함께 부탁한다. 들어주면 엽전과 마음(♥), 마음 3·6·10에 선물 상자와 한마디
- 장터와 꾸미기: 엽전으로 생산 건물 업그레이드(최대 충전 증가, 한 단계 위 재료 확률), 대문 색·장독대 꽃·툇마루 방석·처마 풍경
- 미니게임 다섯 종: 잡초 베기·장독 닦기·가마솥 닦기(문지르기), 대문 못 박기(타이밍), 빗자루 쓸기, 마루판 끼우기
- 콤보(연속 합치기), 합친 결과 미리보기, 매일 아침 선물 상자, 대화창 인물 얼굴

저장은 자동입니다(`user://save.json`). 아이템·할 일·부탁·상점 데이터는 `data/merge_data.gd`, 대사는 `data/story_ko.gd`에 있습니다.

## F 드라이브에서 여는 방법

**방법 1: ZIP으로 받기 (간단)**

1. GitHub 저장소 페이지에서 브랜치를 `claude/beautiful-johnson-9ymn1b`로 바꿉니다.
2. **Code → Download ZIP**을 눌러 받습니다.
3. 압축을 `F:\Games\grandma-jars` 처럼 F 드라이브 아래에 풉니다.
4. Godot을 실행 → **가져오기(Import)** → `F:\Games\grandma-jars\project.godot` 선택 → **가져오기 및 편집**.
5. 처음 열 때 폰트와 아이콘을 가져오느라 몇 초 걸립니다. 끝나면 **F5**(실행)를 누르세요.

**방법 2: git으로 받기 (이후 업데이트 받기 편함)**

```bat
F:
mkdir F:\Games
cd F:\Games
git clone -b claude/beautiful-johnson-9ymn1b https://github.com/jhyang13245/Anything.git grandma-jars
```

이후 새 버전은 `F:\Games\grandma-jars` 안에서 `git pull`로 받습니다.

> Godot이 내보내기 템플릿이나 안드로이드 SDK를 받을 때도 기본 위치가 C 드라이브입니다.
> 아래 경로들을 F 드라이브로 지정하세요.

## PC(Windows)용 실행 파일 만들기

1. Godot 메뉴 **편집기 → 내보내기 템플릿 관리** → 사용 중인 버전 템플릿 다운로드.
2. **프로젝트 → 내보내기** → **추가 → Windows Desktop**.
3. 내보내기 경로를 `F:\Games\grandma-jars-build\grandma-jars.exe` 처럼 F 드라이브로 지정 → **프로젝트 내보내기**.

## 안드로이드 APK 만들기

1. 안드로이드 빌드 도구 준비 (한 번만)
   - JDK 17 설치 (예: `F:\Dev\jdk-17`)
   - Android SDK 커맨드라인 도구 설치 (예: `F:\Dev\android-sdk`)
     `sdkmanager "platform-tools" "build-tools;34.0.0" "platforms;android-34"`
2. Godot **편집기 → 편집기 설정 → 내보내기 → Android**
   - Java SDK Path: `F:\Dev\jdk-17`
   - Android SDK Path: `F:\Dev\android-sdk`
3. 디버그 키스토어가 없으면 만듭니다.
   ```bat
   keytool -genkey -v -keystore F:\Dev\keys\debug.keystore -storepass android -alias androiddebugkey -keypass android -keyalg RSA -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
   ```
   편집기 설정의 **Debug Keystore**에 이 파일을 지정합니다.
4. **프로젝트 → 내보내기 → 추가 → Android** → 내보내기 경로를 `F:\Games\grandma-jars-build\grandma-jars.apk`로 지정 → **프로젝트 내보내기**.
5. 휴대폰을 USB로 연결하고 USB 디버깅을 켜면, 편집기 오른쪽 위 안드로이드 아이콘으로 바로 실행해 볼 수도 있습니다.

> 출시용 키스토어(`*.keystore`, `*.jks`)는 저장소에 올리지 마세요. `.gitignore`에 막아 두었습니다.

## 폴더 구조

```
project.godot          프로젝트 설정 (세로 720×1280, Compatibility 렌더러)
scenes/main.tscn       시작 장면 (장면 전환만 담당)
scripts/main.gd        장면 전환
scripts/game_state.gd  저장, 하루 작업제, 플래그, 편지 (Autoload: GameState)
scripts/scenes/        장면별 스크립트 (타이틀, P-1, P-2~4, 머지 홈, 시험판 끝)
scripts/minigames/     직접 고치기 미니게임 (문지르기, 못 박기, 빗자루, 마루판)
scripts/art/house_view.gd  집 전경(홈 화면과 완료 연출이 같이 씀)
scripts/art/portraits.gd   인물 얼굴
scripts/ui/            대화창, 편지, 완료 연출, 장터, 기억 책 등
scripts/art/icons.gd   머지 아이템과 생산 건물 아이콘
data/merge_data.gd     아이템 체인, 생산 건물, 할 일
scripts/ui/            대화창, 편지 화면, 하루 작업 표시, 저녁 화면
data/story_ko.gd       대사와 편지 원문
fonts/                 나눔고딕·나눔명조·나눔손글씨 펜/붓 (SIL Open Font License, fonts/OFL.txt)
scripts/art/art.gd     색, 글꼴, 그림 함수(옹기, 하늘, 산, 기와, 감나무, 할머니)
scripts/audio/sfx.gd   합성 효과음과 빗소리 (Autoload: Sfx)
shaders/               종이 질감과 비네트
tests/smoke_test.gd    봇이 프롤로그부터 1장 끝까지 실제 입력으로 플레이하는 테스트
                       (godot --headless --fixed-fps 60 --path . res://tests/smoke_test.tscn)
docs/prototype.md      시험판 범위와 다음 단계
```

## 라이선스 메모

- 나눔고딕, 나눔명조, 나눔손글씨 펜, 나눔손글씨 붓: SIL Open Font License 1.1 (`fonts/OFL.txt`). 게임에 넣어 배포할 수 있습니다.
