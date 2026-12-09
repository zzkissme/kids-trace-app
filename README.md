# 따라쓰기 놀이터 — 5살 국어 · 영어 · 수학 획순 놀이터

**웹 데모(바로 열기): https://zzkissme.github.io/kids-trace-app/** — 태블릿·폰 브라우저에서 열면 앱처럼 쓸 수 있습니다. 진도는 그 기기의 브라우저에 저장됩니다.

> 위쪽에서 **국어 | 영어 | 수학** 과목을 고르고, 과목마다 여섯 개(영어는 둘)의 놀이를 골라 쓰는
> 5살용 따라쓰기 앱입니다. 획순 따라쓰기, 자모 조립, 낱말 익히기, 소리 퀴즈, 수 세기, 많고 적음,
> 규칙 찾기, 도형 그리기, 가르기·모으기까지 한 화면에서 이어집니다.
> 여기에 **연습장**을 더했습니다 — 아이 이름이나 배운 낱말을 직접 적으면, 글자마다
> **획 가이드 칸 + 혼자 쓰는 빈칸**이 만들어집니다.
> 그림 파일·음원 파일·폰트 파일을 하나도 쓰지 않고, 화면의 모든 그래픽을 Flutter `CustomPainter`
> 벡터로 직접 그렸습니다. 글자 읽기는 기기에 들어 있는 음성(웹은 브라우저 Web Speech API)으로 들려줍니다.

![태블릿 메인 화면](tool/screenshots/goldens/01-tablet-main.png)

| 따라쓰는 중 | 글자 완성 |
| --- | --- |
| ![따라쓰기](tool/screenshots/goldens/02-tracing-in-progress.png) | ![축하](tool/screenshots/goldens/03-letter-complete.png) |

| 영어 알파벳 A | 영어 낱말 Apple | 자모 조립 (ㄴ+ㅓ=너) |
| --- | --- | --- |
| ![알파벳](tool/screenshots/goldens/13-english-alphabet-a.png) | ![영어 낱말](tool/screenshots/goldens/14-english-word-apple.png) | ![자모 조립](tool/screenshots/goldens/15-jamo-assembly.png) |

| 국어 낱말 사과 | 소리 퀴즈 | 수 세기 |
| --- | --- | --- |
| ![낱말](tool/screenshots/goldens/16-korean-word-apple.png) | ![소리 퀴즈](tool/screenshots/goldens/17-sound-quiz.png) | ![수 세기](tool/screenshots/goldens/18-counting.png) |

| 많고 적음 | 규칙 찾기 | 가르기·모으기 |
| --- | --- | --- |
| ![비교](tool/screenshots/goldens/19-compare.png) | ![규칙](tool/screenshots/goldens/20-pattern.png) | ![더하기](tool/screenshots/goldens/22-arithmetic.png) |

| 여러 획(ㄹ) | 숫자(7) | 모음(ㅏ) |
| --- | --- | --- |
| ![ㄹ](tool/screenshots/goldens/04-multi-stroke-rieul.png) | ![숫자](tool/screenshots/goldens/05-numbers-seven.png) | ![모음](tool/screenshots/goldens/08-vowel-a.png) |

| 숫자 1~99 | 가나다 | 진도 별 |
| --- | --- | --- |
| ![숫자 99](tool/screenshots/goldens/11-number-99.png) | ![가나다](tool/screenshots/goldens/10-syllables-ga.png) | ![별](tool/screenshots/goldens/07-progress-stars.png) |

| 연습장 (태블릿) | 연습장 (폰, 사과) | 낱말 바탕글자 크게 |
| --- | --- | --- |
| ![연습장](tool/screenshots/goldens/26-practice-pad.png) | ![연습장 폰](tool/screenshots/goldens/27-practice-pad-phone.png) | ![바탕글자 크게](tool/screenshots/goldens/28-word-guide-large.png) |

---

## 1. 지금 되는 것

### 과목 메뉴 — 가 국어 · A 영어 · 123 수학

- 상단 가운데에 세 칸짜리 과목 탭. 5살이 한눈에 누를 수 있게 큰 글자 배지(`가` · `A` · `123`)와 이름을 함께 둠
- 태블릿 가로(3단 패널), 태블릿 세로·폰(위쪽 메뉴 칩 + 큰 놀이판) 모두에서 넘침 없이 배치
- 과목을 바꾸면 그 과목의 첫 놀이로, 놀이를 바꾸면 그 놀이의 첫 글자로 이동

### ✏️ 연습장 — 내가 적은 글자로 칸 만들기

- 위쪽 **`연습장` 버튼** 한 번으로 열립니다. (태블릿은 과목 탭 오른쪽, 폰은 과목 줄 오른쪽)
- 연습할 글자를 적으면 **글자마다 칸이 만들어집니다**: 주황 테두리 **따라쓰기 칸**(점선 획 + 획 시작 번호)과
  그 옆의 **빈칸**(십자 점선)이에요. 빈칸 오른쪽 아래에는 아주 작은 글자로 무엇을 쓰는 칸인지 표시합니다.
- **한글은 받침·겹모음(ㄲ·ㅘ·ㄳ …)까지, 영어는 대문자, 숫자도** 됩니다. 최대 12글자.
  (초성 19 × 중성 21 × 종성 28 전체를 획으로 조합합니다 — 아래 '저작권' 절 참고)
- 예시 칩: `가나다` · `사과` · `고양이` · `지우` · `ABC` · `123`
- **칸 구성**: `따라 1 · 빈칸 1` / `따라 1 · 빈칸 2` / `따라 2 · 빈칸 2`
- **칸 크기**: 작게 · 보통 · 크게 — 글자마다 **한 줄**을 쓰고, 칸이 그 줄 너비를 채웁니다
- **글자가 많으면** 위아래로 넘겨서 씁니다 (칸이 넓어 손가락으로 쓰기 편합니다)
- **크레파스 색** 5가지, **획순 점선·번호 보기** 켜고 끄기, **모두 지우기**, 칸마다 `X` 로 그 칸만 지우기
- 칸 안에서 그을 때는 연습장이 스크롤되지 않게 해서 획이 끊기지 않습니다. (칸 사이 여백을 밀면 스크롤)
- 획을 채점하지 않는 자유 연습장입니다. 글자마다 스피커를 눌러 소리를 들을 수 있습니다.
- **`이미지 저장` · `공유하기`** — 연습장 전체를 한 장의 PNG 그림으로 만듭니다. 화면에 보이는 부분만
  잘라 담지 않고, 글자마다 칸과 그은 획을 처음부터 다시 그려서 스크롤 밖으로 밀린 칸까지 담깁니다
  (12글자·`따라 2 · 빈칸 2` 구성도 한 장). `이미지 저장`은 `practice-YYYYMMDD-HHmm.png` 로
  내려받고, `공유하기`는 브라우저 공유 창(사진 저장 · 카카오톡 등)을 엽니다. 파일 공유를 지원하지
  않는 브라우저에서는 자동으로 내려받기로 바뀝니다. 아직 아무것도 쓰지 않은 연습장도 저장할 수 있어
  출력해서 쓰는 연습지로도 좋습니다.

### 🇰🇷 국어 (6가지)

- **한글 자음 14자** `ㄱ ㄴ ㄷ ㄹ ㅁ ㅂ ㅅ ㅇ ㅈ ㅊ ㅋ ㅌ ㅍ ㅎ`
- **한글 모음 10자** `ㅏ ㅑ ㅓ ㅕ ㅗ ㅛ ㅜ ㅠ ㅡ ㅣ` (읽기 이름: 아·야·어·여·오·요·우·유·으·이)
- **가나다 14자** `가 나 다 라 마 바 사 아 자 차 카 타 파 하` (자음 획을 다 쓴 뒤 ㅏ 세로 → ㅏ 가로)
- **자모 조립** — 자음 14개와 모음 10개를 골라 140가지 글자를 만든다. 고른 자음·모음으로 완성 글자의
  **획을 그 자리에서 계산**해 따라쓰기 판에 바로 올리고, 만든 글자를 한국어 음성으로 읽어 준다.
  세로 모음(ㅏㅑㅓㅕㅣ)은 자음 오른쪽, 가로 모음(ㅗㅛㅜㅠㅡ)은 자음 아래에 놓는다.
- **단어 익히기** — 사과 · 공룡 · 자동차 · 별 · 달 · 바다 · 우유 · 고양이 8개. `CustomPainter` 벡터 그림과
  낱말을 함께 보며 읽고, 연한 안내 글씨 위에 손가락으로 따라 쓴 뒤 `다 썼어요`로 마무리.
  바탕글자를 전보다 크게 깔고, 글자 옆 **작게 · 보통 · 크게** 버튼으로 크기를 바꿀 수 있음
- **소리 퀴즈** — 들려주는 글자(기역)·모음(아)·글자(가·사)·낱말(사과·공룡·우유·별·고양이·바다)을
  그림·글자 카드 4장 중에서 고르는 10문제. 맞히면 별과 칭찬 축하 화면

### 🔤 영어 (2가지)

- **알파벳 A~Z 26자** — 5살이 쓰는 인쇄체(블록체) 획순. 영어 음성(`en-US`, 0.8배속)으로 `A` `B` … 를 읽어 줌
- **기초 단어** — Apple · Ball · Cat · Dog · Star · Car 6개. 벡터 그림 + 영어 발음 듣기 + 따라쓰기
  (따라쓰기 판에는 대문자 `APPLE` 로 깔림)

### 🔢 수학 (6가지)

- **숫자 1~99** — 한 자리는 그대로, 두 자리는 십의 자리를 왼쪽·일의 자리를 오른쪽에 나란히.
  `1~10`, `11~20` … `91~99` **구간 칩**으로 10개씩 골라 넘김
- **수 세기** — 화면에 나온 별·사과·하트 개수를 세어 네 개의 숫자 카드 중에서 고르는 8문제
- **많고 적음** — 두 묶음 중 어느 쪽이 더 많은지 큰 패널을 눌러 고르는 6문제
- **규칙 찾기** — `● ▲ ● ▲ ?` 처럼 반복되는 모양의 빈칸에 올 모양을 고르는 6문제
- **도형 그리기** — ○ 동그라미 · △ 세모 · □ 네모 · ☆ 별 획순 (네모는 시계 방향 네 획, 세모·별은 한 획)
- **가르기·모으기** — 그림을 보며 `2 + 3 = ?`, `5 − 2 = ?` (10 이하) 8문제. 뺄셈은 가져간 그림에 X 표시

### 공통

- 획마다 **① ② ③ 시작 번호 뱃지 + 화살표**, 지금 그을 획만 반짝이는 점선으로 안내
- 손가락이 획의 **시작점 근처(관용 오차 24%)** 에서 출발했는지, **점선을 따라(오차 15% 안)** **끝까지** 그었는지,
  **방향이 맞는지**를 실시간 판정
- 맞게 그으면 **무지개 크레파스 선**, 손가락이 획 끝에 닿으면 손을 떼기 전이라도 다음 획으로
- 틀리면 다정한 말풍선(`반짝이는 점에서 시작해 볼까?` 등)과 함께 획이 지워짐
- 한 글자를 완성하면 **별 3개 + 트로피 + 색종이 축하**, `다음 글자` / `한 번 더` / `X`
- 퀴즈는 정답이면 칭찬 축하(`정답이에요!` · `3개를 정확히 세었어요!`), 틀리면 다시 고를 수 있음
- 글자 제목 옆 **스피커 버튼**: 한국어 글자는 `ko-KR` 0.88배속, 영어는 `en-US` 0.8배속으로 읽음
- 글자·낱말·문제를 바꾸면 **새 내용을 한 번 자동으로 읽어 줌**
- 퀴즈(소리·수 세기·많고 적음·규칙·가르기)는 **열 때마다, 한 바퀴 다 돌 때마다, 같은 놀이를 다시 누를 때마다**
  문제를 풀에서 새로 뽑고 순서와 보기 순서도 새로 섞어서, 같은 문제가 같은 차례로 반복되지 않음
  (손으로 고른 문제 + 같은 규칙으로 만들어 낸 문제 — 수 세기 38 · 비교 66 · 규칙 66 · 연산 66 · 소리 34문제 풀)
- **아이별 진도**: 아이를 여러 명 등록하고, 글자·낱말·문제별 별·연습 횟수·마지막 연습 시각을 따로 저장
- 기기를 다시 열어도 진도 유지 (웹은 localStorage, 그 외는 임시 폴더 JSON)

## 2. 저작권 100% 안심 설계 (요청하신 부분)

| 구분 | 처리 |
| --- | --- |
| **획순 데이터** | 국립국어원 표준 획순 지침과 초등 쓰기 지도 기준을 **사실 정보로만** 참고해, 획의 순서·방향·좌표를 코드 안에서 직접 수학적으로 정의했습니다. 어떤 교재·폰트·이미지의 윤곽선도 복사하지 않았습니다. |
| **한글 조합** | 받침·겹모음 글자의 획도 외부 글꼴 윤곽선을 쓰지 않고, 초성 19 × 중성 21 × 종성 28의 자모 획을 우리 좌표로 조합해 그 자리에서 계산합니다. |
| **그래픽** | 외부 이미지 파일 0개. 점선 가이드, 시작 번호 뱃지, 화살표, 무지개 크레파스 선, 별·색종이·트로피, 사과·공룡·자동차·달·바다·우유·고양이·강아지·공 그림까지 전부 `CustomPainter` 벡터로 그립니다. |
| **소리** | 외부 음원 파일 0개. 기기에 내장된 음성 합성(웹: Web Speech API, 한국어 `ko-KR` 0.88 / 영어 `en-US` 0.8)으로 읽습니다. 서버 요청·유료 API·녹음 파일이 없습니다. |
| **폰트** | 폰트 파일을 동봉하지 않고 **단말의 기본 글꼴**을 그대로 사용합니다. |
| **아이콘** | 외부 이미지 파일 0개. 과목 탭은 `가·A·123`, 놀이 메뉴는 `ㄱ·ㅏ·가·123·○·?` 글자를 코드로 그린 배지이고, 나머지는 Flutter에 기본 포함된 Material Icons만 사용합니다. |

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
- 모음 10자는 기본 모음 순서대로 **세로획은 위에서 아래로, 가로획은 왼쪽에서 오른쪽으로** 긋습니다.
  `ㅏ2 · ㅑ3 · ㅓ2 · ㅕ3 · ㅗ2 · ㅛ3 · ㅜ2 · ㅠ3 · ㅡ1 · ㅣ1`
- 자음의 곧은 가로획은 모두 **왼쪽에서 오른쪽으로** 긋습니다. 특히 `ㄹ` 2획(가운데 가로)은
  1획(ㄱ)의 오른쪽 아래에서 시작해 오른쪽으로 이어 긋고(ㄱ → 가운데 가로 → ㄴ), `ㅁ` 3획(아래 가로)도
  왼쪽 세로획 끝에서 오른쪽으로 그어 닫습니다. 숫자 `5`의 맨 위 가로획만 오른쪽 위에서 왼쪽으로 긋는 예외입니다.
- **영어 알파벳**은 5살이 쓰는 인쇄체 기준으로, 위에서 아래로·왼쪽에서 오른쪽으로 긋습니다.
  `A3 B3 C1 D2 E4 F3 G2 H3 I1 J1 K3 L1 M1 N1 O1 P2 Q2 R3 S1 T2 U1 V1 W1 X2 Y2 Z1`
  (A는 두 비스듬한 선 + 가운데 가로, E는 세로 + 가로 세 번, M·N·W·Z는 한 번에 잇는 지그재그)
- **도형**은 네모를 윗변 → 오른변 → 아랫변 → 왼변(시계 방향 네 획)으로, 세모는 꼭짓점에서 시작해
  왼쪽 아래 → 오른쪽 아래 → 제자리로 돌아오는 한 획, 별은 꼭짓점 열 개를 한 번에 잇는 한 획으로 그립니다.

## 3. 프로젝트 구조

```
lib/
  main.dart                     앱 시작, 진도 로드, 화면 연결
  models/
    glyph.dart                  획(PathCommand) · 글자 정의 모델 (읽을 말·언어 포함)
    learning.dart               과목(국어·영어·수학)과 14개 세부 메뉴 정의
    celebration.dart            축하 팝업에 넘기는 내용
    child_profile.dart          ChildProfile(id, name, avatar, createdAt)
    tracing_progress.dart       TracingProgress(childId, letterId, completedStrokes, starsEarned, lastPracticedAt ...)
  data/
    glyph_data.dart             자음 14자 + 모음 10자 + 가나다 14자 + 숫자 1~99 획순 좌표
    alphabet_data.dart          영어 대문자 A~Z 26자 획순
    shape_data.dart             도형 4가지 획순
    syllable_composer.dart      자음 + 모음 → 완성 글자(획 좌표 계산)
    hangul_composer.dart        완성형 한글 한 글자 전체(받침·겹모음) → 획 좌표 계산
    practice_input.dart         연습장 입력 글자 → 연습 카드(획·읽을 말) 변환
    word_data.dart              국어 낱말 8개 · 영어 낱말 6개
    quiz_data.dart              소리 퀴즈 10 · 수 세기 8 · 비교 6 · 규칙 6 · 연산 8 (손으로 고른 기본 문제)
    quiz_variants.dart          기본 문제 + 만들어 낸 문제 풀, 판마다 문제 뽑기
    stroke_builders.dart        폴리라인·곡선·호·원 획 생성 도우미
  engine/
    tracing_engine.dart         획 판정 엔진 (시작점·경로·방향·도달률)
  services/
    progress_manager.dart       아이별 진도 상태 관리 (ChangeNotifier)
    progress_store*.dart        저장소 선택 (웹 localStorage / 파일 / 메모리)
    speech/
      letter_speaker.dart       글자 → 읽을 말·언어, 한국어/영어 음성으로 읽기 (엔진 주입 가능)
      speech_engine_web.dart    웹: Web Speech API (dart:js_interop, 음원 파일 0)
      speech_engine_stub.dart   그 외 플랫폼(테스트·안드로이드 자리) — flutter_tts 로 교체
    practice_ink_book.dart      연습장 칸마다 그은 획 모음 (그림 저장·공유에 씀)
    practice_sheet_image.dart   연습장 전체 → 한 장의 PNG (dart:ui 로 직접 그림, 외부 패키지 0)
    export/
      practice_image_export.dart  이미지 저장·공유 구현 고르기 (웹 / 그 외)
      image_export_web.dart       웹: 내려받기 + Web Share API (dart:js_interop)
      image_export_stub.dart      테스트·안드로이드 자리 — 아직 지원하지 않음
  widgets/
    glyph_practice_view.dart    글자판 머리말·따라쓰기 판·버튼·획 안내 패널·글자 카드
    tracing_board.dart          손가락 입력 · 획 진행 · 축하 연결
    tracing_painter.dart        점선·뱃지·화살표·무지개 선 렌더링
    guide_trace_board.dart      낱말용 안내 글씨 따라쓰기 판 (자유 필기)
    pictures.dart               사물 그림 14종 벡터 페인터
    assembly_view.dart          자모 조립 (자음·모음 고르기 + 조합식 카드)
    korean_word_view.dart       낱말 익히기 화면·낱말 카드·바탕글자 크기 버튼
    practice_pad.dart           연습장 화면 (입력·칸 구성·크기·색·연습 칸 배치)
    practice_cell.dart          연습장 한 칸 (따라쓰기 칸·빈칸 그리기와 펜 입력)
    quiz_shared.dart            문제 화면 공통 상태(정답·별·넘김)와 보기 카드
    sound_quiz_view.dart        소리 퀴즈
    counting_view.dart          수 세기 · 많고 적음
    pattern_view.dart           규칙 찾기 · 가르기·모으기
    celebration_overlay.dart    별·색종이·트로피 축하 화면
  screens/
    tracing_screen.dart         과목 탭 · 놀이 메뉴 · 연습장 버튼 · 화면 라우팅 · 아이 관리
  theme/app_theme.dart
test/
  glyph_data_test.dart          자음·모음·숫자 획수/획순/좌표/안내말 검증
  alphabet_test.dart            A~Z 26자 획수·좌표·영어 음성 읽기
  syllable_composer_test.dart   자모 조립 140가지·자리 배치·도형 획 검증
  tracing_engine_test.dart      판정 로직 (정확/흔들림/역방향/부분/이탈/짧은 획)
  progress_test.dart            진도 모델·아이별 분리·저장/복원
  tracing_flow_test.dart        실제 드래그로 ㅂ 4획·모음 ㅏ·ㅠ 완성 → 별 3개·축하 화면
  celebration_popup_test.dart   축하 팝업의 '다음 글자·한 번 더' 클릭, 폰 폭에서도 버튼이 눌리는지
  letter_speech_test.dart       스피커 버튼·글자 읽기·과목/메뉴 전환 자동 읽기·세로 레이아웃
  stroke_direction_test.dart    모든 곧은 가로획 왼→오·세로획 위→아래, 137자 획순 방향 서명 회귀
  numbers_and_syllables_test.dart  숫자 1~99 구간 칩·99 완주, 가나다·가 완주·폰 폭 레이아웃
  assembly_test.dart            자모 조립 화면·글자 바뀜·만든 글자 완주·음성 읽기
  word_test.dart                국어/영어 낱말 화면·따라 쓰고 완료·영어 발음
  quiz_test.dart                문제 데이터 검증 + 수 세기·비교·규칙·연산·소리 퀴즈 흐름, 14개 메뉴 × 3크기 스모크
  widget_test.dart              과목 탭·메뉴 전환·메뉴 아이콘·레이아웃(가로/세로/폰) 스모크 테스트
  practice_pad_test.dart        연습장 입력(받침·겹모음·영문·숫자·길이 제한)·칸 구성·크기·한 줄에 한 글자·넘기기·그리기·지우기·폰/넓은 화면
  practice_export_test.dart     연습장 그림(PNG 머리말·크기·획 포함·12글자)·칸 획 기록·저장·공유 단추·폰 폭
tool/screenshots/
  screenshot_test.dart          골든 이미지(스크린샷) 생성 스크립트
  practice_shots_test.dart      연습장·낱말 크기 화면 스크린샷 생성 스크립트
  goldens/*.png                 생성된 스크린샷 28장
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

### 태블릿 브라우저에서 바로 써 보기 (웹 빌드)

```bash
flutter build web --release
# build/web 폴더를 아무 정적 서버에 올리면 태블릿 Chrome 에서 실행됩니다.
```

웹에서는 주소를 열고 **홈 화면에 추가**하면 앱처럼 전체 화면으로 쓸 수 있습니다.

## 5. 검증 결과

| 항목 | 결과 |
| --- | --- |
| `dart analyze` | **오류 0 · 경고 0 · 정보 0** (`No issues found!`) |
| `flutter test` | **160개 전부 통과** |
| `flutter build web --release` | **성공** (`build/web`) |
| 스크린샷 | `tool/screenshots/goldens/` 28장 (1280×800 / 800×1280 / 390×844) |

테스트가 확인하는 것:

- 자음 14자·모음 10자·숫자 99개의 획수가 기준표와 같은지, 모든 좌표가 0~1 안에 있는지
- 137자 전체에서 곧은 가로획이 모두 왼→오, 세로획이 모두 위→아래인지
- 영어 A~Z 26자의 획수·좌표·안내말, `en-US` 0.8배속 읽기
- 자모 조립 140가지가 모두 다른 글자이고, 세로 모음은 자음 오른쪽·가로 모음은 자음 아래에 오는지
- 도형 4가지 획수와 좌표
- 실제 화면 드래그로 ㅂ·ㅏ·ㅠ·ㄱ을 완성해 별 3개와 축하 화면이 나오는지, 자모 조립에서 만든 `나`를 완주하는지
- 수 세기·많고 적음·규칙 찾기·가르기·모으기·소리 퀴즈에서 정답이면 별, 오답이면 별이 없고 다시 고를 수 있는지
- 낱말 화면에서 선을 그은 뒤 `다 썼어요`로 별을 받고 다음 낱말로 넘어가는지, 영어 발음이 `en-US`인지
- 14개 세부 메뉴가 폰(390×844)·태블릿 세로(800×1280)·태블릿 가로(1280×800)에서 넘치지 않는지
- 아이를 추가하면 진도·별이 아이별로 분리되고, 다시 열어도 남아 있는지
- 연습장에 받침·겹모음·영문·숫자를 적으면 글자마다 칸이 만들어지고, 칸 구성·크기를 바꾸면 칸 수와 크기가 바뀌는지,
  **글자마다 한 줄에 놓이고 칸이 줄 너비를 채우는지**, 글자가 많으면 **넘겨서 맨 아래 글자까지 쓰고 넘겨도 획이 남는지**,
  칸 안에 **여러 획을 그어도 앞획이 지워지지 않고 모두 남는지**, X 로 지워지는지, 폰·넓은 화면에서도 넘치지 않는지
- 퀴즈를 다시 열면 문제와 순서가 새로 섞이고, 한 바퀴 다 돌거나 같은 놀이를 다시 누르면 새 판으로 문제가 바뀌는지,
  문제 풀의 문제(만들어 낸 문제 포함)에 정답이 보기 안에 있는지
- 낱말 화면에서 바탕글자 크기(작게·보통·크게)가 실제로 바뀌는지

스크린샷을 다시 만들려면:

```bash
flutter test tool/screenshots/screenshot_test.dart --update-goldens
flutter test tool/screenshots/practice_shots_test.dart --update-goldens
```

## 6. 진도 저장 → 로그인·클라우드로 확장하기

지금은 기기 로컬에 저장합니다.

- 웹: `localStorage` 키 `kids_trace_app.progress.v1`
- 안드로이드/데스크톱: 임시 폴더 `kids_trace_app/progress.json`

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

퀴즈·낱말 진도도 같은 `TracingProgress` 구조를 씁니다.
진도 id 규칙: 글자 `c_giyeok` · 숫자 `n_42` · 알파벳 `en_a` · 도형 `sh_star` · 조립 `syl_nieun_eo` ·
낱말 `w_apple` · 퀴즈 `{놀이 id}_{문제 id}` (예: `m_counting_ct_3`)
