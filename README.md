# 따라쓰기 놀이터 — 5살 가나다·자음·모음·숫자 획순 태블릿 앱

**웹 데모(바로 열기): https://zzkissme.github.io/kids-trace-app/** — 태블릿·폰 브라우저에서 열면 앱처럼 쓸 수 있습니다. 진도는 그 기기의 브라우저에 저장됩니다.

> 안드로이드 태블릿용 **가나다 14자 + 한글 자음 14자 + 모음 10자 + 숫자 1~99** 획순 따라쓰기 앱입니다.
> 그림 파일을 하나도 쓰지 않고, 화면의 모든 그래픽 요소를 Flutter `CustomPainter` 벡터로 직접 그렸습니다.
> 글자 읽기는 음원 파일 대신 기기에 들어 있는 음성(웹은 브라우저 Web Speech API)으로 들려줍니다.
> 아이가 손가락으로 점선을 따라 그으면 무지개 크레파스 선이 그어지고, 획을 마칠 때마다 다음 획으로,
> 한 글자를 다 쓰면 별·트로피 축하 화면으로 넘어갑니다.

![태블릿 메인 화면](tool/screenshots/goldens/01-tablet-main.png)

| 따라쓰는 중 | 글자 완성 |
| --- | --- |
| ![따라쓰기](tool/screenshots/goldens/02-tracing-in-progress.png) | ![축하](tool/screenshots/goldens/03-letter-complete.png) |

| 여러 획(ㄹ) | 숫자(7) | 모음(ㅏ) |
| --- | --- | --- |
| ![ㄹ](tool/screenshots/goldens/04-multi-stroke-rieul.png) | ![숫자](tool/screenshots/goldens/05-numbers-seven.png) | ![모음](tool/screenshots/goldens/08-vowel-a.png) |

| 숫자 1~99 | 가나다 |
| --- | --- |
| ![숫자 99](tool/screenshots/goldens/11-number-99.png) | ![가나다](tool/screenshots/goldens/10-syllables-ga.png) |

| 진도 | 세로 화면 |
| --- | --- |
| ![별](tool/screenshots/goldens/07-progress-stars.png) | ![세로](tool/screenshots/goldens/06-portrait.png) |

---

## 1. 지금 되는 것

- **가나다 14자** `가 나 다 라 마 바 사 아 자 차 카 타 파 하` (자음 획을 다 쓴 뒤 ㅏ 세로 → ㅏ 가로)
- **한글 자음 14자** `ㄱ ㄴ ㄷ ㄹ ㅁ ㅂ ㅅ ㅇ ㅈ ㅊ ㅋ ㅌ ㅍ ㅎ`
- **한글 모음 10자** `ㅏ ㅑ ㅓ ㅕ ㅗ ㅛ ㅜ ㅠ ㅡ ㅣ` (읽기 이름: 아·야·어·여·오·요·우·유·으·이)
- **숫자 1~99** — 한 자리는 그대로, 두 자리는 십의 자리를 왼쪽·일의 자리를 오른쪽에 나란히
- 글자 고르기 영역을 **자음 · 모음 · 가나다 · 숫자** 네 탭으로 나눠 원하는 차례부터 연습
- 탭 아이콘은 영문 Material 아이콘 대신 그 탭의 글자 **`ㄱ` · `ㅏ` · `가` · `123`** 을 작은 둥근 배지에 담아 표시
  (왼쪽 패널처럼 폭이 좁은 곳에서는 아이콘 아래에 `자음 · 모음 · 가나다 · 숫자` 이름이 함께 보임)
- 숫자 탭은 `1~10`, `11~20` … `91~99` **구간 칩**으로 10개씩 골라 넘김
- 획마다 **① ② ③ 시작 번호 뱃지 + 화살표**, 지금 그을 획만 반짝이는 점선으로 안내
- 손가락이 획의 **시작점 근처(관용 오차 24%)** 에서 출발했는지, **점선을 따라(오차 15% 안)** **끝까지** 그었는지,
  **방향이 맞는지**를 실시간 판정
- 맞게 그으면 **무지개 크레파스 선**이 그어지고, 손가락이 획 끝에 닿으면 손을 떼기 전이라도 다음 획으로
- 틀리면 다정한 말풍선(`반짝이는 점에서 시작해 볼까?` 등)과 함께 획이 지워짐
- 한 글자를 완성하면 **별 3개 + 트로피 + 색종이 축하** 화면, `다음 글자` / `한 번 더` / `X`
  (X 또는 카드 바깥 여백을 누르면 글자를 그대로 둔 채 팝업만 닫힘)
- **다시 쓰기**, 이전/다음 글자, 지금 몇 번째 획인지 표시
- 글자 제목 옆 **스피커 버튼**(🔊): 누르면 그 글자를 한국어 음성으로 읽어 줌 (기역·아·일 …)
- 글자 카드·이전·다음·탭으로 글자를 바꾸면 **새 글자를 한 번 자동으로 읽어 줌**
  (브라우저 자동재생 정책으로 첫 로딩 때 막혀도 앱은 조용히 넘어감 — 스피커 버튼은 언제나 누를 수 있음)
- **아이별 진도**: 아이를 여러 명 등록하고, 글자별 별·연습 횟수·마지막 연습 시각을 따로 저장
- 기기를 다시 열어도 진도 유지 (웹은 localStorage, 그 외는 임시 폴더 JSON)

## 2. 저작권 100% 안심 설계 (요청하신 부분)

| 구분 | 처리 |
| --- | --- |
| **획순 데이터** | 국립국어원 표준 획순 지침과 초등 쓰기 지도 기준을 **사실 정보로만** 참고해, 획의 순서·방향·좌표를 코드 안에서 직접 수학적으로 정의했습니다. 어떤 교재·폰트·이미지의 윤곽선도 복사하지 않았습니다. |
| **그래픽** | 외부 이미지 파일 0개. 점선 가이드, 시작 번호 뱃지, 화살표, 무지개 크레파스 선, 별·색종이·트로피까지 전부 `CustomPainter` 벡터로 그립니다. |
| **소리** | 외부 음원 파일 0개. 기기에 내장된 음성 합성(웹: Web Speech API `ko-KR`, 속도 0.88)으로 글자를 읽습니다. 서버 요청·유료 API·녹음 파일이 없습니다. |
| **폰트** | 폰트 파일을 동봉하지 않고 **단말의 기본 한글 폰트**(안드로이드 시스템 폰트)를 그대로 사용합니다. |
| **아이콘** | 외부 이미지 파일 0개. 탭 아이콘은 `ㄱ·ㅏ·가·123` 글자를 코드로 그린 배지이고, 나머지 별·화살표·스피커 등은 Flutter에 기본 포함된 Material Icons만 사용합니다. |

### 획순 기준에 대한 정확한 설명

- **국립국어원은 "자음의 획수는 어문 규범에서 정하는 사항이 아니다"라고 답변하고 있습니다.**
  (온라인가나다, 2025-08-05 — `ㄱ`은 1획, `ㅈ`은 자형에 따라 2획 또는 3획으로 볼 수 있다는 답변)
  따라서 "국립국어원 표준 획수표"라는 공식 표는 존재하지 않습니다.
- 이 앱은 **초등 국어 쓰기 지도에서 쓰는 필획(한 번에 이어 긋는 선) 기준**을 채택했습니다.
  `ㄱ1 · ㄴ1 · ㄷ2 · ㄹ3 · ㅁ3 · ㅂ4 · ㅅ2 · ㅇ1 · ㅈ3 · ㅊ4 · ㅋ2 · ㅌ3 · ㅍ4 · ㅎ3`
- `ㅈ·ㅊ`은 교재에 따라 2획·3획(ㅊ은 3획·4획)으로 갈립니다. 이 앱은 아이가 모양을 이해하기 쉬운
  **'가로 + 왼쪽 삐침 + 오른쪽 삐침'** 방식(ㅈ 3획, ㅊ 4획)을 썼고, 아이에게 보이는 획 이름도 그에 맞춥니다.
  학교 교재와 순서가 다르면 `lib/data/glyph_data.dart`의 좌표만 바꾸면 됩니다.
- 숫자는 초1 수학 '9까지의 수' 쓰기 지도 관행을 따랐습니다.
  (`0·6·8·9`는 위에서 왼쪽으로 한 번에, `4·5`는 두 획, `7`은 가로 + 삐침)
- 가나다 14자는 **자음 획을 순서대로 다 쓴 뒤 ㅏ 세로획 → ㅏ 가로획**을 긋습니다.
  자음은 왼쪽(x 0.14~0.50), ㅏ는 오른쪽(x 0.72~0.98)에 놓아 글자 비율을 지킵니다. (`s_ga` ~ `s_ha`)
- 숫자 1~99는 한 자리 숫자 모양을 그대로 씁니다. 두 자리는 한 자리 모양을 가로로 0.44배 줄여
  십의 자리를 왼쪽(x 0.02~0.40), 일의 자리를 오른쪽(x 0.54~0.92)에 놓고, 읽는 이름은 `십일`·`이십일`·`구십구`처럼 붙입니다.
- 모음 10자는 기본 모음 순서대로 **세로획은 위에서 아래로, 가로획은 왼쪽에서 오른쪽으로** 긋습니다.
  `ㅏ2 · ㅑ3 · ㅓ2 · ㅕ3 · ㅗ2 · ㅛ3 · ㅜ2 · ㅠ3 · ㅡ1 · ㅣ1`
  — ㅗ·ㅛ은 세로획을 먼저, ㅜ·ㅠ은 가로획을 먼저 긋고, ㅓ·ㅕ는 가로획을 먼저 그은 뒤 세로획을 긋습니다.
- 자음의 곧은 가로획은 모두 **왼쪽에서 오른쪽으로** 긋습니다. 특히 `ㄹ` 2획(가운데 가로)은
  1획(ㄱ)의 오른쪽 아래에서 시작해 오른쪽으로 이어 긋고(ㄱ → 가운데 가로 → ㄴ), `ㅁ` 3획(아래 가로)도
  왼쪽 세로획 끝에서 오른쪽으로 그어 닫습니다. (2026-12-03 이 두 획의 방향이 거꾸로 되어 있던 것을 바로잡았습니다.)
  숫자 `5`의 맨 위 가로획만 오른쪽 위에서 왼쪽으로 긋는 예외입니다.

## 3. 프로젝트 구조

```
lib/
  main.dart                     앱 시작, 진도 로드, 화면 연결
  models/
    glyph.dart                  획(PathCommand) · 글자 정의 모델
    child_profile.dart          ChildProfile(id, name, avatar, createdAt)
    tracing_progress.dart       TracingProgress(childId, letterId, completedStrokes, starsEarned, lastPracticedAt ...)
  data/
    glyph_data.dart             자음 14자 + 모음 10자 + 숫자 1~10 획순 좌표 (직접 계산)
  engine/
    tracing_engine.dart         획 판정 엔진 (시작점·경로·방향·도달률)
  services/
    progress_manager.dart       아이별 진도 상태 관리 (ChangeNotifier)
    progress_store.dart         저장소 선택 (웹 localStorage / 파일 / 메모리)
    progress_store_*.dart       플랫폼별 구현
    speech/
      letter_speaker.dart       글자 → 읽을 말, 한국어·0.88 속도로 읽기 (엔진 주입 가능)
      speech_engine.dart        SpeechEngine 인터페이스 + 조용한 기본 엔진
      speech_engine_web.dart    웹: Web Speech API (dart:js_interop, 음원 파일 0)
      speech_engine_stub.dart   그 외 플랫폼(테스트·안드로이드 자리) — flutter_tts 로 교체
  widgets/
    tracing_board.dart          손가락 입력 · 획 진행 · 축하 연결
    tracing_painter.dart        점선·뱃지·화살표·무지개 선 렌더링
    celebration_overlay.dart    별·색종이·트로피 축하 화면
  screens/
    tracing_screen.dart         태블릿 가로/세로 레이아웃, 글자 선택, 아이 관리
  theme/app_theme.dart
test/
  glyph_data_test.dart          자음·모음·숫자 획수/획순/좌표/안내말 검증
  tracing_engine_test.dart      판정 로직 (정확/흔들림/역방향/부분/이탈/짧은 획)
  progress_test.dart            진도 모델·아이별 분리·저장/복원
  tracing_flow_test.dart        실제 드래그로 ㅂ 4획·모음 ㅏ·ㅠ 완성 → 별 3개·축하 화면
  celebration_popup_test.dart   축하 팝업의 '다음 글자·한 번 더' 클릭, 폰 폭에서도 버튼이 눌리는지
  letter_speech_test.dart       스피커 버튼 렌더링·탭 읽기·카드/탭 전환 자동 읽기·세로 레이아웃
  stroke_direction_test.dart    모든 곧은 가로획 왼→오·세로획 위→아래, 137자 획순 방향 서명 회귀
  numbers_and_syllables_test.dart  숫자 1~99 구간 칩·99 완주, 가나다 탭·가 완주·폰 폭 레이아웃
  widget_test.dart              화면 전환(자음·모음·숫자 탭)·탭 아이콘(ㄱ·ㅏ·가·123)·레이아웃(가로/세로) 스모크 테스트
tool/screenshots/
  screenshot_test.dart          골든 이미지(스크린샷) 생성 스크립트
  goldens/*.png                 생성된 스크린샷 12장
```

## 4. 실행 방법

Flutter 3.50.1 / Dart 3.14 기준입니다. (이 작업 환경의 SDK: `/workspace/sdk/flutter/bin`)

```bash
cd kids_trace_app
export PATH=/workspace/sdk/flutter/bin:$PATH   # 이 환경에서만 필요

flutter pub get

# 안드로이드 태블릿에 연결해 실행
flutter devices
flutter run -d <기기 id>

# 설치 파일(APK) 만들기 — Android SDK/Java 가 설치된 PC 에서
flutter build apk --release
#   결과: build/app/outputs/flutter-apk/app-release.apk
```

> 이 작업 환경에는 **Android SDK와 Java가 없어 APK를 직접 빌드하지 못했습니다.**
> 위 `flutter build apk` 명령은 Android Studio(또는 SDK + JDK)가 있는 PC에서 한 번 실행하면 됩니다.
> 프로젝트에는 `android/` 플랫폼 폴더가 이미 들어 있어 바로 빌드됩니다.

### 태블릿 브라우저에서 바로 써 보기 (웹 빌드)

```bash
flutter build web --release
# build/web 폴더를 아무 정적 서버에 올리면 태블릿 Chrome 에서 실행됩니다.
# 예) cd build/web && python3 -m http.server 8080
```

웹에서는 주소를 열고 **홈 화면에 추가**하면 앱처럼 전체 화면으로 쓸 수 있습니다.
(웹은 첫 로딩 때 한국어 글꼴을 자동으로 내려받으므로 인터넷이 필요합니다. 안드로이드 앱은 단말 글꼴을 써서 오프라인에서도 됩니다.)

## 5. 검증 결과

| 항목 | 결과 |
| --- | --- |
| `dart analyze` | **오류 0 · 경고 0 · 정보 0** (`No issues found!`) |
| `flutter test` | **83개 전부 통과** (데이터·획 방향·숫자 1~99·가나다·판정·진도·드래그 흐름·레이아웃·음성 읽기·축하 팝업 클릭·닫기·탭 아이콘) |
| `flutter build web --release` | **성공** (`build/web`) |
| 스크린샷 | `tool/screenshots/goldens/` 12장 생성 (1280×800 / 800×1280 / 390×844) |

테스트가 확인하는 것:

- 자음 14자·모음 10자·숫자 10개의 획수가 기준표와 같은지, 모든 좌표가 0~1 안에 있는지
- 모음 10자의 획순이 ㅏ·ㅑ·ㅓ·ㅕ·ㅗ·ㅛ·ㅜ·ㅠ·ㅡ·ㅣ 순서와 세로획·가로획 차례대로인지
- 137자 전체에서 곧은 가로획이 모두 왼→오, 세로획이 모두 위→아래인지, 획마다 긋는 방향이 표준 획순과 같은지
- 숫자 두 자리의 십의 자리·일의 자리가 겹치지 않는지, 가나다가 자음 → ㅏ 순서이고 좌우가 겹치지 않는지
- 숫자 구간 칩으로 91~99를 열어 99를 끝까지 쓰고, 팝업을 X·바깥 여백으로 닫아도 글자가 남는지
  (ㄹ = ㄱ → 가운데 가로 → ㄴ, ㅁ = 왼쪽 세로 → ㄱ → 아래 가로, 숫자 5의 위 가로만 오른쪽→왼쪽 예외)
- 34개 글자의 **모든 획**을 점선대로 그으면 완성 판정되는지
- 흔들려도(±6%) 통과, 반대로 그으면 실패, 절반만 그으면 실패, 시작점이 멀면 실패, 콕 찍기 실패
- 실제 화면 드래그로 **ㅂ 4획**, **모음 ㅏ 2획**, **ㅠ 3획**을 차례로 그어 별 3개와 축하 화면이 나오는지
- 자음·모음·숫자 탭을 오가도 각 탭의 첫 글자로 돌아오고, 세로 화면에서도 넘치지 않는지
- 네 탭 아이콘이 `ㄱ·ㅏ·가·123` 글자로 그려지고, 폰 폭·왼쪽 패널에서도 아이콘과 탭 이름이 잘리지 않는지
- 아이를 추가하면 진도·별이 아이별로 분리되고, 다시 열어도 남아 있는지

스크린샷을 다시 만들려면:

```bash
flutter test tool/screenshots/screenshot_test.dart --update-goldens
```

## 6. 진도 저장 → 로그인·클라우드로 확장하기

지금은 기기 로컬에 저장합니다.

- 웹: `localStorage` 키 `kids_trace_app.progress.v1`
- 안드로이드/데스크톱: 임시 폴더 `kids_trace_app/progress.json`
  (플러그인 없이 동작하도록 만든 1차 버전이라, 안드로이드에서 앱 데이터를 지우면 함께 지워질 수 있습니다)

로그인을 붙일 때는 **저장소 구현만 바꾸면** 화면 코드는 그대로입니다.

```dart
// 현재
final manager = ProgressManager(store: createProgressStore());

// Firebase 를 붙일 때 (예정)
final manager = ProgressManager(store: FirestoreProgressStore(uid: user.uid));
```

필드 이름은 Firestore 문서 구조에 그대로 대응되게 맞춰 두었습니다.

| 앱 | Firestore |
| --- | --- |
| `ChildProfile` | `children/{childId}` |
| `TracingProgress` | `children/{childId}/progress/{letterId}` |
| `activeChildId` | 로그인 사용자 문서의 `activeChildId` |

`ProgressManager`는 `ChangeNotifier`라서 화면은 지금처럼 `AnimatedBuilder`로 그대로 쓸 수 있고,
Firestore 실시간 구독으로 바꾸면 아이가 다른 기기에서 해도 별이 따라옵니다.
(로그인 UI는 아직 없습니다 — 지금은 기기 안에서 '아이 추가'로 여러 아이를 씁니다.)

## 7. 아이 손가락에 맞춘 판정 값

`lib/engine/tracing_engine.dart`의 `TracingTolerance`에서 조절합니다.

| 값 | 기본값 | 뜻 |
| --- | --- | --- |
| `startRadius` | 0.24 | 시작점에서 이만큼 안에서 손을 대면 출발 인정 (글자 칸의 24%) |
| `pathTolerance` | 0.15 | 점선에서 15% 안쪽이면 따라 그은 것으로 인정 |
| `endCoverage` | 0.74 | 획의 74% 이상 진행해야 완성 |
| `minOnPathRatio` | 0.68 | 그은 점의 68% 이상이 점선 위에 있어야 함 |
| `backtrackSlack` | 0.15 | 뒤로 조금 돌아간 것은 봐줌 |

판정은 단순히 "점선 근처를 지나갔는지"가 아니라 **진행 거리(호 길이)** 를 앞뒤로 누적해 계산합니다.
그래서 동그라미(ㅇ·0)처럼 시작점과 끝점이 같은 획도 방향을 정확히 판정합니다.

## 8. 요청하신 "추후 로그인" 준비 상태

- `ChildProfile`, `TracingProgress`, `ProgressManager`, `ProgressStore` 인터페이스까지 완료
- 아이 추가/전환 UI 동작 (아바타 선택 포함)
- 로그인 화면, Firebase 프로젝트 연결(`firebase_options.dart`), Firestore 보안 규칙은 **다음 단계**로 남겨 두었습니다.
  (Firebase 를 붙이려면 `firebase_core`, `firebase_auth`, `cloud_firestore` 패키지와 Firebase 프로젝트 설정이 필요합니다)

## 9. 아직 넣지 않은 것 (다음 단계 후보)

- **소리로 읽어주기(웹)**: 이미 들어가 있습니다 — 글자 제목 옆 스피커 버튼 + 글자를 바꿀 때 자동 1회.
  웹은 `lib/services/speech/speech_engine_web.dart`(Web Speech API),
  그 외 플랫폼은 `speech_engine_stub.dart`(조용한 기본값)로 `conditional import` 되어 있습니다.
  **안드로이드 앱**에서도 읽어 주려면 `flutter_tts` 를 넣고 `speech_engine_stub.dart` 자리에
  `SpeechEngine` 구현을 하나 더 만들어 연결하면 화면 코드는 그대로 둘 수 있습니다.
- **받침 있는 글자(가·나·고…)**: 지금은 자음·모음 낱자와 숫자만. 글자 조합은 자모 획 데이터를 이어 붙이면 됩니다.
- **학부모 통계 화면**: 아이별 별·연습 시간 그래프.
- **APK 빌드/배포**: Android Studio 가 있는 PC에서 `flutter build apk --release`.

---

### 만든 방식 요약

- Flutter 3.50.1 / Dart 3.14, 앱 런타임 외부 패키지 **0개** (Flutter SDK만 사용)
- 모든 좌표는 0~1 정규화 공간에 3차 베지어로 직접 계산, 화면 크기에 맞춰 확대
- 판정 엔진은 순수 Dart라 단위 테스트로 34개 글자의 모든 획을 검증
- 화면은 태블릿 가로(3단: 글자 선택 · 캔버스 · 획 안내)와 세로(2단)에 맞춰 자동 전환
